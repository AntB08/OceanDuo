extends "res://scripts/game.gd"

# The base game captures script variables in _fresh when resetting a slot.
# Keep session data exclusively in the autoload, outside that reset.
func can_switch_slots() -> bool:
	return not has_meta("duo") and super.can_switch_slots()

func delete_slot_result(n: int) -> SlotDeleteResult:
	if has_meta("duo"):
		return SlotDeleteResult.DELETE_FAILED
	return super.delete_slot_result(n)

func reset_progress() -> bool:
	return false if has_meta("duo") else super.reset_progress()

func save_game() -> bool:
	if has_meta("duo_guest"):
		return true
	var ok = super.save_game()
	if not ok and has_meta("duo"):
		Duo.api.note("Failed to write the co-op save slot")
	return ok

func autosave_game() -> void:
	if not has_meta("duo_guest"):
		super.autosave_game()

func save_dict() -> Dictionary:
	var data = super.save_dict()
	if has_meta("duo") and not has_meta("duo_guest"):
		Duo.api.sim.extend_save(data)
	return data

# Use the game's own accounting for money, drained volume, quests and caps.
func _helper_base(speeds: Array[float] = []) -> float:
	var base = super._helper_base(speeds)
	if not has_meta("duo") or Duo.api.beyond.levels[0] == 0:
		return base
	return base+Duo.api.beyond.extra_base()*income_mult()*up_value("training")

func shown_rate() -> float:
	var rate = super.shown_rate()
	if not has_meta("duo") or finished or Duo.api.beyond.levels[0] == 0:
		return rate
	return rate+Duo.api.beyond.extra_base()*income_mult()*up_value("training")*crew_boost()

func _straw_base(k := tool) -> float:
	var base = super._straw_base(k)
	return base*Duo.api.beyond.power() if k == 16 and has_meta("duo") else base

func tick_helpers(dt: float) -> void:
	if not has_meta("duo_guest"):
		super.tick_helpers(dt)

func sip(mult := 1.0) -> float:
	if not has_meta("duo_guest"):
		return super.sip(mult)
	if not has_meta("duo_slick") and not Duo.api.request("sip"):
		return 0.0
	return super.sip(mult)

func slick_sip() -> float:
	if not has_meta("duo_guest"):
		return super.slick_sip()
	if not Duo.api.request("slick"):
		return 0.0
	set_meta("duo_slick", true)
	var got = super.slick_sip()
	remove_meta("duo_slick")
	return got

func _take_water(litres: float) -> float:
	if has_meta("duo_guest"):
		# Predict the stomach and local animation only, never finish the ocean here.
		return clampf(litres, 0.0, water_left())
	return super._take_water(litres)

func deliver() -> float:
	if has_meta("duo_guest") and not Duo.api.request("flush"):
		return 0.0
	return super.deliver()

func flush_prize_pay(litres: float, tier: FlushPrize = FlushPrize.NORMAL) -> float:
	if has_meta("duo_guest"):
		return 0.0
	return super.flush_prize_pay(litres, tier)

func quest_note(type: String, amount := 1.0) -> void:
	if not has_meta("duo_guest"):
		super.quest_note(type, amount)
	elif type in ["walk", "swim"] and quest.get("type") == type:
		Duo.api.sim.travel[type] += amount

func buy_up(k: String, quoted := -1.0) -> bool:
	if not has_meta("duo_guest"):
		var paid = super.buy_up(k,quoted)
		if paid and has_meta("duo"):
			Duo.api.purchase("up",k,int(up[k]))
		return paid
	if k not in up:
		return false
	var level_before = up[k]
	if not super.buy_up(k,quoted):
		return false
	Duo.api.request("up", k, level_before)
	return true

func buy_gen(i: int, amount, quoted := -1.0) -> bool:
	if not has_meta("duo"):
		return super.buy_gen(i, amount,quoted)
	if i < 0 or i >= owned.size():
		return false
	var before = owned[i]
	if not super.buy_gen(i, amount,quoted):
		return false
	var quantity = int(owned[i] - before)
	if has_meta("duo_guest"):
		Duo.api.request("gen", i, [quantity, before])
	else:
		Duo.api.purchase("gen",i,quantity)
	return true

func buy_tool(quoted := -1.0) -> bool:
	if not has_meta("duo_guest"):
		var paid = super.buy_tool(quoted)
		if paid and has_meta("duo"):
			Duo.api.purchase("tool",int(tool),1)
		return paid
	var previous = tool
	if not super.buy_tool(quoted):
		return false
	Duo.api.request("tool", previous)
	return true

func do_prestige() -> int:
	if has_meta("duo_guest"):
		if melt_open() and melt_gain() > 0:
			Duo.api.request("melt", gold_bars)
		return 0
	return super.do_prestige()

func next_ocean() -> int:
	if has_meta("duo_guest"):
		if not finished:
			return -1
		Duo.api.request("next", gold_bars)
		return 0
	return super.next_ocean()

func _restart_run(gain: int) -> bool:
	if not has_meta("duo") or has_meta("duo_guest"):
		return super._restart_run(gain)
	# The new game writes the slot before emitting prestiged, even for zero bars.
	var previous = Duo.api.sim.profiles
	var prior_levels = Duo.api.beyond.levels.duplicate()
	Duo.api.beyond.restore([0,0])
	Duo.api.sim.profiles = {}
	var done = super._restart_run(gain)
	if not done:
		Duo.api.sim.profiles = previous
		Duo.api.beyond.restore(prior_levels)
	return done

func recruit_beach_crab(index: int) -> bool:
	if has_meta("duo_guest"):
		return Duo.api.request("crab", index)
	return super.recruit_beach_crab(index)

func pop_bubble(size: float) -> Dictionary:
	if has_meta("duo_guest"):
		Duo.api.request("bubble", size)
		return {"litres":0.0, "money":0.0}
	return super.pop_bubble(size)

func take_flotsam(kind: String, sid := "") -> Dictionary:
	if has_meta("duo_guest"):
		Duo.api.request("pickup", kind, sid)
		return {"kind":kind, "money":0.0, "boost":"", "quest":false, "first":false}
	return super.take_flotsam(kind, sid)

func take_duck() -> Dictionary:
	if has_meta("duo_guest"):
		# The original collector sets the island bit immediately after this call.
		Duo.api.sim.island_pending = int(extra["isle_ducks"])
		return {"kind":"duck", "money":0.0, "boost":"", "quest":false}
	return super.take_duck()

func take_bubble_scrap(sid: String) -> Dictionary:
	if has_meta("duo_guest"):
		Duo.api.request("scrap", sid)
		return {"kind":"junk","scrap_id":sid,"scrap":0.0,"money":0.0,"boost":"","quest":false}
	return super.take_bubble_scrap(sid)

func sell_scrap() -> float:
	if has_meta("duo_guest"):
		Duo.api.request("sell", scrap)
		return 0.0
	return super.sell_scrap()

func take_log(spot: int) -> bool:
	if has_meta("duo_guest"):
		return Duo.api.request("log", spot)
	return super.take_log(spot)

func take_sea_log() -> void:
	if has_meta("duo_guest"):
		Duo.api.request("sea_log")
	else:
		super.take_sea_log()

func wc_deliver(id: int) -> int:
	if has_meta("duo_guest"):
		Duo.api.request("repair", id)
		return 0
	return super.wc_deliver(id)

func unlock_furnace() -> bool:
	if has_meta("duo_guest"):
		return Duo.api.request("furnace")
	return super.unlock_furnace()

func use_horn() -> bool:
	if has_meta("duo_guest"):
		return horns() > 0 and Duo.api.request("horn", Duo.api.pose())
	return super.use_horn()

func collect_artifact(id: String, world: Node = null) -> Dictionary:
	if has_meta("duo_guest"):
		if not Duo.api.request("artifact", id):
			return {"ok":false,"reason":"not_ready"}
		# Local inspection may begin immediately. Host checks access and saves it.
	return super.collect_artifact(id, world)

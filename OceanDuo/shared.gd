extends RefCounted

# Only these fields cross the wire. Player settings, save files and Steam IDs stay local.
const FIELDS = [
	"wallet","drunk","tool","up","owned","play_time","goal","goal_time","finished",
	"gold_bars","run_earned","past_earned","ingot_offset","run_helpers","ever_tools",
	"extra","boosts","quest","arch_owned","_caught_beach_crabs","_crab_ready_at",
	"scrap","scrap_items","scrap_value","trader_xp","wc_fixed","wc_given",
	"logs","logs_taken","hats_owned","stats","ocean_start","ever_flushed","delegated_goal"
]
const FLAGS = ["arch_tool","melt_key","horn","keeper_met","helper_at"]
const LOOT = ["junk","gold","duck","bottle","crate","key","dig","horn","chest"]
var travel = {"walk":0.0, "swim":0.0}
var island_pending := -1
var epoch := 1
var profiles := {}
var identities := {}
var rates := {}
var personal_fx := {}
var active_slot := -1
var original := []
var last_buy := 0
var last_body := 0
var _quest_done := false
var _quest_pay := 0.0

func setup() -> void:
	Game.prestiged.connect(_prestige)
	Game.flush_prize.connect(_flush)
	Game.quest_ended.connect(_quest_ended)

func _prestige(_gain) -> void:
	if Duo.api.is_host:
		epoch += 1
		profiles.clear()
		for slot in personal_fx:
			personal_fx[slot] = [0.0,0,0.0]
		Duo.api.sync_due = 0
		Game.autosave_game()

func _flush(amount, tier) -> void:
	if not original.is_empty():
		personal_fx[active_slot][0] = amount
		personal_fx[active_slot][1] = tier

func _quest_ended(done, paid) -> void:
	_quest_done = done
	_quest_pay = paid

func folder() -> String:
	var profile = "local"
	if SteamBridge.ready_ok and Duo.api.link.steam != null:
		profile = str(Duo.api.link.steam.getSteamID())
	return "user://OceanDuo/" + profile + "/"

func slot_file(n: int) -> String:
	return folder() + "voyage" + str(n) + ".dat"

func open_slot(n: int, from_solo: bool) -> String:
	if not Game.save_enabled:
		return "Игра отключила запись сохранений"
	var path = slot_file(n)
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder())) != OK:
		return "Не удалось создать каталог для кооператива"
	var data = Game.read_save(path)
	if not (data is Dictionary):
		if FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak") or FileAccess.file_exists(path+".tmp"):
			return "Не читается кооперативный слот. Выберите другой"
		data = Game.save_dict().duplicate(true) if from_solo and Game.has_save else {}
	if not Game.write_save(folder()+"probe.tmp", {"check":1}):
		return "Нет доступа к папке сохранений"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder()+"probe.tmp"))
	prepare(data, path)
	profiles = {}
	if data.get("duo_party") is Dictionary:
		profiles = data.duo_party.duplicate(true)
	elif data.get("duo_peer") is Dictionary:
		# 1.x had only one unnamed guest. Migrate once on the first join.
		profiles["legacy"] = data.duo_peer.duplicate(true)
	return ""

func join(slot: int, identity: String) -> void:
	identities[slot] = identity
	rates[slot] = [0,0]
	personal_fx[slot] = [0.0,0,0.0]
	if not profiles.has(identity) and profiles.has("legacy"):
		profiles[identity] = profiles.legacy
		profiles.erase("legacy")
	_profile(slot)

func leave(slot: int) -> void:
	identities.erase(slot)
	personal_fx.erase(slot)
	rates.erase(slot)

func _profile(slot: int) -> Dictionary:
	var key = identities[slot]
	if not profiles.get(key) is Dictionary:
		profiles[key] = {}
	return profiles[key]

func record(slot: int, motion: Array) -> void:
	var profile = _profile(slot)
	var pos = motion[0]
	profile.pos = [pos.x,pos.y,pos.z]
	profile.yaw = motion[1]
	profile.pitch = motion[2]

func _pose(slot: int) -> Array:
	var profile = _profile(slot)
	var pos = profile.get("pos",[])
	var xyz = Vector3.ZERO
	if pos is Array and pos.size() == 3:
		xyz = Vector3(pos[0],pos[1],pos[2])
	return [xyz,float(profile.get("yaw",0)),float(profile.get("pitch",0))]

func _body(slot: int) -> Array:
	var profile = _profile(slot)
	var cap = Game.belly_cap()
	return [clampf(float(profile.get("fill",0.0)),0,cap),clampf(float(profile.get("peak",0.0)),0,cap),
		clampi(int(profile.get("jack",0)),0,8),bool(profile.get("bowl",false))]

func _remember(slot: int) -> void:
	var body = _get_body()
	_profile(slot).merge({"fill":body[0],"peak":body[1],"jack":body[2],"bowl":body[3]},true)

func prepare(data: Dictionary, path: String) -> void:
	Game._wait_for_autosave()
	var prefs = Game.prefs_dict()
	prefs["stats"] = data.get("stats",{})
	prefs["unlocked"] = []
	Game.set_meta("duo",true)
	if not Duo.api.is_host:
		Game.set_meta("duo_guest",true)
	Game.ach_enabled = false
	Game.SAVE_PATH = path
	Game._save_dir = folder()
	Game._saved_preview = Game.SavedPreview.new()
	Game._reset_slot_state()
	Game._load_player(prefs)
	Game._load_run(data)
	Duo.api.beyond.restore(data.get("duo_levels",[0,0]))
	Game.has_save = true
	Game.auto_pause = false
	Game.check_tabs(true)
	Game.hints["tut_start"] = 1.0

func extend_save(d: Dictionary) -> void:
	d["duo_levels"] = Duo.api.beyond.levels.duplicate()
	if not original.is_empty():
		_remember(active_slot)
		d["belly"] = original[0]
		d["belly_peak"] = original[1]
		d["jackpots_until_ultra"] = original[2]
		d["bowl_water"] = original[3]
	d["duo_party"] = profiles.duplicate(true)

func _get_body() -> Array:
	return [Game.belly,Game._belly_peak,Game._jackpots_until_ultra,Game.bowl_water]

func _put_body(a: Array) -> void:
	Game.belly = a[0]
	Game._belly_peak = a[1]
	Game._jackpots_until_ultra = a[2]
	Game.bowl_water = a[3]

func _drink(kind: String, slot: int) -> void:
	active_slot = slot
	original = _get_body()
	var prev = Game.sip_crit
	_put_body(_body(slot))
	if kind == "flush":
		Game.deliver()
	elif kind == "slick":
		Game.slick_sip()
	else:
		Game.sip()
	_remember(slot)
	active_slot = -1
	_put_body(original)
	original = []
	Game.sip_crit = prev

func on_request(seq: int, kind: String) -> void:
	if kind in ["beyond","up","tool","gen","artifact","pickup","duck","crab","repair","log","sell"]:
		last_buy = seq
	if kind in ["sip","slick","flush"]:
		last_body = seq

func before_receive() -> void:
	if island_pending >= 0:
		var gained = int(Game.extra["isle_ducks"]) & ~island_pending
		island_pending = -1
		for i in 16:
			if gained & (1 << i):
				Duo.api.request("duck",i)
	for kind in travel:
		if travel[kind] >= 0.75:
			Duo.api.request("travel",kind,travel[kind])
			travel[kind] = 0.0

func _remove_ducks(main) -> void:
	if not main or not is_instance_valid(main.flotsam):
		return
	for it in main.flotsam._items.duplicate():
		if it.has("spot") and it.state != "taken" and (int(Game.extra.isle_ducks) & (1 << int(it.spot))):
			main.flotsam._remove(it)

# The sender supplies actions, never a price, payout or balance.
func command(kind: String, a, b, main, slot: int) -> void:
	var now = Time.get_ticks_msec()
	var rate = rates[slot]
	if now >= rate[0]:
		rate[0] = now + 1000
		rate[1] = 0
	rate[1] += 1
	if rate[1] > 95 or main == null:
		return
	var feedback = {}
	match kind:
		"sip","slick","flush":
			_drink(kind,slot)
		"beyond":
			if a is int and b is int:
				Duo.api.beyond.pay(a,b)
		"up":
			if a is String and a in Game.UPS and b is int and b == Game.up[a]:
				Game.buy_up(a)
		"tool":
			if a is int and a == Game.tool:
				Game.buy_tool()
		"gen":
			if a is int and a >= 0 and a < Game.owned.size() and b is Array and b.size()==2 and b[0] is int and b[0] > 0 and b[0] <= 100000 and b[1] == Game.owned[a]:
				Game.buy_gen(a,b[0])
		"crab":
			if a is int:
				Game.recruit_beach_crab(a)
		"bubble":
			if a is float and is_finite(a):
				personal_fx[slot][2] += Game.pop_bubble(clampf(a,0,1)).money
		"pickup":
			if a is String and a in LOOT and b is String and (b.is_empty() or Scrap.CATALOG.has(b)):
				if a == "dig" and Game.has_dig_tool() or a == "key" and (Game.has_melt_key() or Game.melt_open()):
					return
				feedback = Game.take_flotsam(a,b)
				if a == "chest":
					Items.open_chest()
		"duck":
			if a is int and a >= 0 and a < main.flotsam.duck_spots().size() and Game.ducks_open() and not (int(Game.extra.isle_ducks) & (1 << a)):
				feedback = Game.take_duck()
				Game.extra.isle_ducks = int(Game.extra.isle_ducks) | (1 << a)
				_remove_ducks(main)
		"sell":
			if a is int and a > 0 and a == Game.scrap:
				var paid = Game.sell_scrap()
				Duo.api.link.send_to(slot,["sale",a,paid])
		"scrap":
			if a is String and Scrap.CATALOG.has(a):
				feedback = Game.take_bubble_scrap(a)
		"log":
			if a is int:
				Game.take_log(a)
		"sea_log":
			Game.take_sea_log()
		"repair":
			if a is int and a >= 1 and a <= Game.WC_COUNT:
				Game.wc_deliver(a)
		"furnace":
			Game.unlock_furnace()
		"next":
			if Game.finished and a is int and a == Game.gold_bars:
				main._next_ocean(false)
		"melt":
			if not Game.finished and a is int and a == Game.gold_bars and Game.melt_open() and Game.melt_gain() > 0:
				if Game.do_prestige() > 0:
					main.world.helpers.clear_all()
					main.sync_ocean()
					main.ui.apply_lang()
					Duo.api.note("Общая переплавка завершена")
		"artifact":
			if a is String and Archaeology.is_known(a):
				Game.collect_artifact(a,main.world)
		"horn":
			if Duo.api.valid_pose(a) and Game.horn_open() and Game.use_horn():
				var direction = -Basis.from_euler(Vector3(a[2],a[1],0)).z
				main.world.helpers.rush.blow(a[0],a[0]+Vector3.UP*1.52,direction,Game.WAVE_SPEED)
		"travel":
			if a is String and a in travel and b is float and is_finite(b):
				Game.quest_note(a,clampf(b,0,5))
		"keeper":
			Game.hints["keeper_met"] = 1.0
		_:
			return
	if not feedback.is_empty():
		Duo.api.link.send_to(slot,["loot",feedback])
	if kind not in ["sip","slick","flush","travel"]:
		Duo.api.sync_due = 0

func clear_fx() -> void:
	_quest_done = false
	_quest_pay = 0.0

func snapshot(slot: int) -> Dictionary:
	var d = {}
	for key in FIELDS:
		d[key] = Game.get(key)
	var flags = {}
	for key in Game.hints:
		if key in FLAGS or str(key).begins_with("tab_"):
			flags[key] = Game.hints[key]
	d["flags"] = flags
	d["duo_levels"] = Duo.api.beyond.levels.duplicate()
	d["room"] = Duo.api.room
	d["members"] = Duo.api.members.duplicate()
	d["peer"] = _body(slot)
	d["pose"] = _pose(slot)
	d["fx"] = personal_fx[slot] + [_quest_done,_quest_pay]
	personal_fx[slot] = [0.0,0,0.0]
	if "_tool_record" in Game:
		d["record"] = Game.get("_tool_record")
	return d

func install_state(d: Dictionary, ack: int, generation: int, first: bool, main) -> void:
	var melt = generation != epoch and not first
	if not first and not melt and ack < last_buy:
		return
	epoch = generation
	var notify = not first and main != null
	var before = [Game.drunk, Game.goal, Game.tool, Game.finished, Game.gold_bars]
	var old_arch = Game.arch_owned.duplicate()
	var old_hats = Game.hats_owned.duplicate()
	var wc = [Game.logs,Game.wc_fixed,Game.wc_given,Game.logs_taken]
	var crab = Game._caught_beach_crabs
	var was_dig = Game.has_dig_tool()
	var old_quest = Game.quest
	var old_flags = Game.hints.duplicate()
	var old_ducks = Game.extra.isle_ducks
	var old_boosts = Game.boosts
	for k in FIELDS:
		if Game.get(k) is Array:
			var dest = Game.get(k).duplicate()
			dest.assign(d[k])
			Game.set(k,dest)
		else:
			Game.set(k,d[k])
	if "_tool_record" in Game and d.get("record") is int:
		Game.set("_tool_record",d.record)
	Duo.api.beyond.restore(d.get("duo_levels",[0,0]))
	if melt or first or ack >= Duo.api.beyond.pending:
		Duo.api.beyond.pending = 0
	Game.hints.merge(d.flags,true)
	if first or melt or ack >= last_body:
		_put_body(d.peer)
	if first:
		Game.saved_pos = d.pose[0]
		Game.saved_yaw = d.pose[1]
		Game.saved_pitch = d.pose[2]
		Game.saved_layout = 0
		Game.hats_from_save = true
		Game.manual_catch_up()
		Game.hints["tut_start"] = 1.0
	if not notify:
		return
	if melt:
		Game.run_closed.emit()
		main.world.helpers.clear_all()
		main.sync_ocean()
		main.ui.apply_lang()
		Game.prestiged.emit(maxi(0,Game.gold_bars-int(before[4])))
		if before[3]:
			main.fireworks.stop()
		if main.state in [2,3]:
			main._set_state(1)
		Duo.api.note("Начался следующий океан" if before[3] else "Переплавка завершена у всех")
	if before[0] != Game.drunk:
		Game.drunk_changed.emit()
	if before[2] != Game.tool:
		Game.tool_changed.emit(Game.tool)
	if Game.goal > int(before[1]):
		Game.goal_reached.emit(Game.goal-1)
	if old_arch != Game.arch_owned or was_dig != Game.has_dig_tool():
		Game.arch_changed.emit()
	if old_hats != Game.hats_owned:
		for id in Game.hats_owned:
			if not id in old_hats:
				Items.dropped.emit(id)
		Items.changed.emit()
	if wc != [Game.logs,Game.wc_fixed,Game.wc_given,Game.logs_taken]:
		Game.wc_changed.emit()
	if crab != Game._caught_beach_crabs:
		Game.beach_crabs_changed.emit()
	if old_ducks != Game.extra.isle_ducks:
		_remove_ducks(main)
	for key in d.flags:
		if key.begins_with("tab_") and not old_flags.has(key):
			Game.tab_opened.emit(key.substr(4))
	for key in Game.boosts:
		if key not in old_boosts:
			Game.boost_started.emit(key)
	if old_quest.is_empty() and not Game.quest.is_empty():
		Game.quest_started.emit()
	elif not old_quest.is_empty() and Game.quest.is_empty():
		Game.quest_ended.emit(d.fx[3],d.fx[4])
	if d.fx[0] > 0:
		Game.flush_prize.emit(d.fx[0],d.fx[1])
	if d.fx[2] > 0:
		Game.gained.emit(d.fx[2])
	Game.wallet_changed.emit()
	if Game.finished and not before[3]:
		Game.run_closed.emit()
		Game.ocean_finished.emit()

func valid_state(d: Dictionary) -> bool:
	if not d.get("room") is String or not d.get("members") is Dictionary or d.members.size()>4:
		return false
	if not d.members.has(0) or not d.members.has(Duo.api.link.local_id):
		return false
	for id in d.members:
		if not id is int or id<0 or id>3 or not d.members[id] is String or d.members[id].length()>24:
			return false
	if not d.get("pose") is Array or d.pose.size()!=3 or not d.pose[0] is Vector3 or not d.pose[0].is_finite():
		return false
	if not d.get("peer") is Array or d.peer.size()!=4 or not d.peer[2] is int or not d.peer[3] is bool:
		return false
	for value in [d.pose[1],d.pose[2],d.peer[0],d.peer[1]]:
		if not value is float or not is_finite(value):
			return false
	if not d.get("fx") is Array or d.fx.size()!=5 or not d.fx[1] is int or not d.fx[3] is bool:
		return false
	for i in [0,2,4]:
		if not (d.fx[i] is float or d.fx[i] is int) or not is_finite(d.fx[i]):
			return false
	if not Duo.api.beyond.valid(d.get("duo_levels",[0,0])):
		return false
	for k in FIELDS:
		if not d.has(k) or typeof(d[k]) != typeof(Game.get(k)):
			return false
		if d[k] is float and not is_finite(d[k]):
			return false
	if d.tool < 0 or d.tool >= Game.TOOLS.size() or d.goal < 0 or d.goal >= Game.GOALS.size() or d.owned.size()!=Game.GENS.size():
		return false
	for k in Game.UPS:
		if not (d.up.get(k) is int) or d.up[k] < 0 or d.up[k] > Game.UPS[k].max:
			return false
	for k in Game.extra:
		if not d.extra.has(k):
			return false
	for k in Game.STATS0:
		if not d.stats.has(k):
			return false
	for id in d.hats_owned:
		if not Items.CATALOG.has(id):
			return false
	return d.get("flags") is Dictionary

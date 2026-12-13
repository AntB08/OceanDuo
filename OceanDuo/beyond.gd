extends RefCounted

# Extension tracks are not appended to the fixed-size game arrays. The vanilla
# slots keep their exact layout and both tracks belong to the co-op run.
const TITLES = [
	["Сифон квазара","Разлом времени","Большой глоток"],
	["Чашка Сатурна","Кружка галактик","Кубок бесконечности"]
]
const GLYPHS = [["☀","◷","✹"],["♄","✧","∞"]]
const HELPER_POWER = [32.0,384.0,4608.0]
const HELPER_COST = [10.0,100.0,1000.0]
const SIP_POWER = [1.0,4.0,16.0,64.0]
const LAST_HELPER = 12
const LAKE = 16
var levels = [0,0]
var hud
var compact := false
var rows = [[],[]]
var next_ui = 0
var pending = 0

func ready_for(branch: int) -> bool:
	if branch == 0:
		return Game.owned.size() > LAST_HELPER and Game.owned[LAST_HELPER] > 0
	return Game.tool == LAKE

func valid(value) -> bool:
	if not value is Array or value.size() != 2:
		return false
	for rank in value:
		if not (rank is int or rank is float) or not is_finite(float(rank)) or rank < 0 or rank > 3 or int(rank) != rank:
			return false
	return true

func restore(value) -> void:
	var fresh = [0,0]
	if valid(value):
		for b in 2:
			if ready_for(b):
				fresh[b] = int(value[b])
	if fresh != levels:
		next_ui = 0
	levels = fresh

func price(branch: int, rank: int) -> float:
	if branch == 1:
		# Extend the game's cost curve beyond Lake without indexing TOOLS.
		return Game.tool_cost(LAKE+rank)*Game.sale_mult()
	return Game.gen_cost0(LAST_HELPER)*Game.LATE_GEN_COST_MULT*Game.up_value("discount")*Game.sale_mult()*HELPER_COST[rank-1]

func extra_base() -> float:
	var units = 0.0
	for i in levels[0]:
		units += HELPER_POWER[i]
	return units*Game.gen_base(LAST_HELPER)

func power() -> float:
	return SIP_POWER[levels[1]]

func available(branch: int, rank: int) -> bool:
	if branch < 0 or branch > 1 or rank < 1 or rank > 3:
		return false
	if not Duo.api.entered or Game.finished or not ready_for(branch) or levels[branch]+1 != rank:
		return false
	if not Game.tab_open("helpers" if branch == 0 else "straw"):
		return false
	var cost = price(branch,rank)
	return cost > 0.0 and is_finite(cost) and Game.wallet >= cost

# Server processes an exact requested rank. A delayed second click cannot buy
# the next one or charge for the same upgrade twice.
func pay(branch: int, rank: int) -> void:
	if not Duo.api.is_host or not available(branch,rank):
		return
	var cost = price(branch,rank)
	levels[branch] = rank
	if Game.has_method("_change_wallet"):
		Game.call("_change_wallet",-cost)
	else:
		Game.wallet -= cost
	Game.quest_note("spend",cost)
	Game.wallet_changed.emit()
	Game.bought.emit("gen" if branch == 0 else "tool")
	Duo.api.purchase("beyond",branch,rank)
	Duo.api.sync_due = 0
	next_ui = 0
	Game.autosave_game()

func _click(branch: int, rank: int) -> void:
	if not available(branch,rank):
		return
	if Duo.api.is_host:
		pay(branch,rank)
	elif pending == 0 and Duo.api.request("beyond",branch,rank):
		pending = Duo.api.seq
	next_ui = 0

func _bind(ui) -> void:
	hud = ui
	rows = [[],[]]
	compact = false
	for b in 2:
		var parent = hud.grid_help
		if b == 1:
			if "grid_straw" in hud:
				parent = hud.get("grid_straw")
			elif "drinkware" in hud and is_instance_valid(hud.get("drinkware")) and "_end" in hud.get("drinkware"):
				parent = hud.get("drinkware").get("_end")
				compact = is_instance_valid(parent)
				if not compact:
					parent = hud.grid_help
		for i in 3:
			var card = hud._row(GLYPHS[b][i])
			var button = card.get_meta("buy")
			button.pressed.connect(_click.bind(b,i+1))
			var icon = card.get_meta("ic")
			icon.add_theme_color_override("font_color",[Color("cc640e"),Color("7535c1"),Color("087aa2")][i])
			var picture = _art(b*3+i)
			if picture != null:
				var cache_key = "duo_extra_%d_%d" % [b,i]
				hud._icon_cache[cache_key] = picture
				hud._set_icon(icon,cache_key,GLYPHS[b][i])
			if b == 1 and compact:
				card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			parent.add_child(card)
			rows[b].append(card)
			card.hide()
	next_ui = 0

func tick(m, now: int) -> void:
	if not is_instance_valid(m.ui) or not is_instance_valid(m.ui.grid_help):
		return
	if not is_instance_valid(hud) or hud != m.ui:
		_bind(m.ui)
	if now < next_ui or not hud.shop.visible:
		return
	next_ui = now+100
	for b in 2:
		var unlocked = ready_for(b)
		var stage = levels[b]
		if b == 1 and compact:
			var pane = hud.get("drinkware")
			if "_complete" in pane:
				pane.get("_complete").visible = not unlocked
			if "_trophy" in pane and unlocked:
				pane.get("_trophy").hide()
		for i in 3:
			var card = rows[b][i]
			card.visible = unlocked and (b == 0 or not compact or i == mini(stage,2))
			if not card.visible:
				continue
			var rank = i+1
			var owned = rank <= stage
			var locked = rank > stage+1
			var rate = ""
			var desc = ""
			var mark = ""
			if b == 0:
				desc = "Мощность %d трубочек мультивселенной" % int(HELPER_POWER[i])
				var litres = Game.gen_base(LAST_HELPER)*HELPER_POWER[i]*Game.income_mult()*Game.up_value("training")*Game.crew_boost()
				rate = "+"+Game.fmt_money(litres*Game.WATER_INCOME_PER_LITRE)+"/с"
				mark = "Работает" if owned else ""
			else:
				var sip = Game.tool_sip(LAKE)*Game.up_value("power")*Game.income_mult()*SIP_POWER[rank]
				desc = I18n.tf("per_sip",[Game.fmt(sip)])
				rate = "×%d от озера" % int(SIP_POWER[rank])
				mark = "В руках" if rank == stage else ("Куплено" if owned else "")
			var hint = ("Сначала «"+TITLES[b][i-1]+"»") if locked else ""
			var cost = Game.fmt_money(price(b,rank))
			var can = pending == 0 and not Duo.api.interrupted and available(b,rank)
			hud._set_card(card,TITLES[b][i],desc,hint,mark,cost,can,locked,owned,rate,"equipped" if owned else "")
			card.get_meta("buy").visible = not owned
		if b == 1 and stage > 0:
			if "_swap_pic" in hud and "_swap_tool" in hud and is_instance_valid(hud.get("_swap_pic")) and hud.get("_swap_tool") == LAKE:
				var picture = hud._icon_cache.get("duo_extra_1_%d" % (stage-1))
				if picture:
					hud.get("_swap_pic").texture = picture
			if not ("tool_head" in hud and "tool_cards" in hud):
				continue
			hud.get("tool_head").text = I18n.tf("tool_now",[TITLES[1][stage-1],Game.fmt(Game.CLICK_SIP*Game.straw_rate())])
			var lake = hud.get("tool_cards")[LAKE]
			lake.get_meta("o").text = I18n.t("had")
			hud._style_card(lake,"muted")
			lake.modulate = Color(1,1,1,0.65)
# Small native shop icons. Keep the text glyph as a fallback on builds without SVG.
const PICTURES = [
	'<circle cx="32" cy="32" r="15" fill="#ffad20"/><path d="M5 45L60 18M25 5L39 59" stroke="#dc4f25" fill="none"/><ellipse cx="32" cy="32" rx="29" ry="9" transform="rotate(-25 32 32)" fill="none" stroke="#d05c1d"/><circle cx="29" cy="29" r="6" fill="#fff3b1" stroke="none"/>',
	'<circle cx="32" cy="32" r="25" fill="#5537b9"/><circle cx="32" cy="32" r="19" fill="none" stroke="#49f2e7"/><path fill="none" stroke="#fff4b1" d="M32 17V32L44 39M9 10L18 17M47 48L56 55"/><circle cx="32" cy="32" r="4" fill="white" stroke="none"/>',
	'<ellipse cx="32" cy="35" rx="27" ry="23" fill="#532474"/><ellipse cx="32" cy="39" rx="22" ry="16" fill="#1e1532"/><path d="M15 30L23 43L29 29L34 42L42 30L45 40L51 27" fill="white" stroke="none"/><ellipse cx="32" cy="50" rx="12" ry="4" fill="#ff758d" stroke="none"/><g fill="white"><ellipse cx="22" cy="14" rx="8" ry="10"/><ellipse cx="42" cy="14" rx="8" ry="10"/></g><path d="M22 15V18M42 15V18"/>',
	'<path d="M47 22C68 12 60 43 47 39" fill="none"/><path d="M11 16H51Q49 50 31 50Q14 50 11 16Z" fill="#21c9cb"/><ellipse cx="31" cy="16" rx="20" ry="6" fill="#26649f"/><ellipse cx="32" cy="32" rx="30" ry="8" transform="rotate(-20 32 32)" stroke="#ff9e21" fill="none"/><path d="M18 53H44"/>',
	'<path d="M43 19C69 10 62 47 43 41" fill="none"/><rect x="10" rx="6" y="11" width="36" height="43" fill="#583594"/><ellipse cx="28" cy="13" rx="18" ry="6" fill="#ce82ff"/><path d="M14 36Q35 36 42 21M17 46Q31 46 41 35" stroke="#71fff7" fill="none"/><path d="M24 18L26 25L33 27L26 29L24 36L22 29L15 27L22 25Z" stroke="none" fill="#fff9bd"/>',
	'<path d="M17 14C-8 9 10 35 21 32M47 14C72 9 54 35 43 32" stroke="#bc650b" fill="none"/><path d="M14 10H50Q50 40 32 42Q14 40 14 10Z" fill="#ffb225"/><path d="M32 42V53M19 54H45"/><path d="M32 26C17 8 17 43 32 26C47 8 47 43 32 26Z" stroke="#7b1d55" fill="none"/>'
]

func _art(index: int):
	var bytes = Image.new()
	var text = '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 64 64"><g stroke-width="3.6" stroke="#172842" stroke-linejoin="round" stroke-linecap="round">'+PICTURES[index]+'</g></svg>'
	if bytes.load_svg_from_string(text) != OK:
		return null
	bytes.generate_mipmaps()
	return ImageTexture.create_from_image(bytes)

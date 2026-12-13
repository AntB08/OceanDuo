extends CanvasLayer

const INK = Color("092c43")
const DEEP = Color("0d3a50")
const MID = Color("18546b")
const MINT = Color("60edcf")
const SUN = Color("ffda63")
const WHITE = Color("f5fcf7")
const SOFT = Color("c2dfe5")
var root: Control
var shade: ColorRect
var launcher: Button
var purchases := []
var alert: Label
var actions: VBoxContainer
var current: VBoxContainer
var friends_box: VBoxContainer
var lan_box: VBoxContainer
var switcher: HBoxContainer
var tabs = []
var filter: LineEdit
var friends: OptionButton
var people := []
var invitees := []
var chips: HBoxContainer
var add_friend: Button
var network: OptionButton
var code: LineEdit
var slots: OptionButton
var copy: CheckButton
var create: Button
var join: Button
var report: Label
var details: Label
var title: Label
var copy_code: Button
var leave: Button
var back: Button
var caption: Label
var use_steam = true
var resume = false
var next_ui = 0
var font
var strong
var switch_text: Label
var _ready_ui = false

func _box(fill: Color, radius := 14, line := Color.TRANSPARENT, border := 0, pad := 0) -> StyleBoxFlat:
	var st = StyleBoxFlat.new()
	st.bg_color = fill
	st.set_corner_radius_all(radius)
	st.border_color = line
	st.set_border_width_all(border)
	st.set_content_margin_all(pad)
	return st

func _text(c, size: int, color: Color, bold := false) -> void:
	c.add_theme_font_size_override("font_size",size)
	c.add_theme_color_override("font_color",color)
	c.add_theme_font_override("font",strong if bold else font)

func _label(parent, txt: String, size := 22, col := WHITE, bold := false) -> Label:
	var l = Label.new()
	l.text = txt
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text(l,size,col,bold)
	parent.add_child(l)
	return l

func _row(p) -> HBoxContainer:
	var r = HBoxContainer.new()
	r.add_theme_constant_override("separation",14)
	p.add_child(r)
	return r

func _col(p, gap := 10) -> VBoxContainer:
	var r = VBoxContainer.new()
	r.add_theme_constant_override("separation",gap)
	p.add_child(r)
	return r

func _paint(b, c: Color, txt: Color) -> void:
	b.add_theme_stylebox_override("normal",_box(c,15,INK,2,12))
	b.add_theme_stylebox_override("hover",_box(c.lightened(0.1),15,WHITE,2,12))
	b.add_theme_stylebox_override("pressed",_box(c.darkened(0.1),15,INK,2,12))
	b.add_theme_stylebox_override("disabled",_box(MID.darkened(0.2),15,INK,2,12))
	b.add_theme_stylebox_override("focus",_box(Color.TRANSPARENT,15,WHITE,2))
	for state in ["font_color","font_pressed_color","font_hover_color","font_focus_color"]:
		b.add_theme_color_override(state,txt)

func _btn(p, txt: String, color: Color, callback: Callable, size := 22) -> Button:
	var b = Button.new()
	b.text = txt
	b.custom_minimum_size.y = 56
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text(b,size,INK,true)
	_paint(b,color,WHITE if color == MID else INK)
	b.pressed.connect(callback)
	p.add_child(b)
	return b

func _option(p) -> OptionButton:
	var b = OptionButton.new()
	p.add_child(b)
	b.fit_to_longest_item = false
	b.clip_text = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(260,56)
	_text(b,22,WHITE)
	_paint(b,MID,WHITE)
	var pop = b.get_popup()
	pop.max_size = Vector2i(850,460)
	_text(pop,22,WHITE)
	pop.add_theme_stylebox_override("panel",_box(INK,12,MINT,2,10))
	pop.add_theme_constant_override("v_separation",15)
	return b

func _field(p, hint) -> LineEdit:
	var field = LineEdit.new()
	field.placeholder_text = hint
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.custom_minimum_size.y = 54
	field.max_length = 96
	field.clear_button_enabled = true
	_text(field,21,WHITE)
	field.add_theme_color_override("font_placeholder_color",SOFT)
	field.add_theme_stylebox_override("normal",_box(INK,12,MID,2,10))
	field.add_theme_stylebox_override("focus",_box(Color.TRANSPARENT,12,MINT,2))
	p.add_child(field)
	return field

func setup() -> void:
	layer = 124
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Segoe UI","Arial"])
	strong = load("res://assets/fonts/DelaGothicOne.ttf")
	if strong == null:
		strong = font
	root = Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	launcher = _btn(root," F8   •   Co-op 2–4 ",MINT,open,20)
	launcher.position = Vector2(30,28)
	launcher.hide()
	alert = _label(root,"",20,SUN,true)
	alert.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	alert.add_theme_constant_override("line_spacing",6)
	alert.add_theme_stylebox_override("normal",_box(INK,15,MINT,2,14))
	alert.hide()
	shade = ColorRect.new()
	shade.color = Color("031a2dc9")
	root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center = CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel = PanelContainer.new()
	var bg = _box(DEEP,32,MINT,4,22)
	bg.shadow_color = Color("000e2288")
	bg.shadow_size = 24
	panel.add_theme_stylebox_override("panel",bg)
	center.add_child(panel)
	var col = _col(panel,9)
	col.custom_minimum_size.x = 768
	var top = _row(col)
	var tag = _label(top,"OCEAN  DUO     /     2.0    •    2–4 PLAYERS",18,MINT,true)
	tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(top,"F8   •   Close",19,SOFT)
	title = _label(col,"An Ocean for Four",38,WHITE,true)
	caption = _label(col,"One wallet, shared upgrades. Everyone drinks at their own pace.",22,SOFT)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	actions = _col(col,8)
	switcher = _row(actions)
	tabs.append(_btn(switcher,"Steam Friends",MID,func(): _mode(true),20))
	tabs.append(_btn(switcher,"Local Network",MID,func(): _mode(false),20))
	friends_box = _col(actions)
	_label(friends_box,"The host adds up to 3 friends. Guests pick the host.",21,MINT,true)
	var r = _row(friends_box)
	filter = _field(r,"Search by name")
	filter.size_flags_stretch_ratio = 0.62
	friends = _option(r)
	filter.text_changed.connect(_filter_list)
	add_friend = _btn(r,"+ Guest",MINT,_add_friend,18)
	add_friend.size_flags_horizontal = Control.SIZE_SHRINK_END
	chips = _row(friends_box)
	chips.hide()
	lan_box = _col(actions)
	_label(lan_box,"The host picks their address; guests paste the host's code",20,MINT)
	network = _option(lan_box)
	code = _field(lan_box,"Guests: paste IP, port and key here as one line")
	switch_text = _label(actions,"Host's world",21,MINT,true)
	slots = _option(actions)
	slots.item_selected.connect(_slot_changed)
	copy = CheckButton.new()
	_text(copy,21,WHITE)
	copy.text = "Start from a copy of my single-player slot"
	actions.add_child(copy)
	var buttons = _row(actions)
	create = _btn(buttons,"Create world",SUN,_start.bind(true))
	join = _btn(buttons,"Join",MINT,_start.bind(false))
	current = _col(col,14)
	details = _label(current,"",23,WHITE)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy_code = _btn(current,"Copy connection code",SUN,_copy_code)
	back = _btn(current,"Back to game",MINT,_back)
	leave = _btn(current,"Save and quit",MID,_leave,20)
	report = _label(col,"",20,SUN)
	report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	report.custom_minimum_size.y = 38
	var exit = _btn(col,"Close panel",MID,hide_panel,18)
	exit.custom_minimum_size.y = 46
	shade.hide()
	_ready_ui = true

func shown() -> bool:
	return shade != null and shade.visible

func open() -> void:
	var m = Duo.api.main()
	if not m or shown():
		return
	if m.state not in [0,1] and not Duo.api.interrupted:
		Duo.api.note("Close the shop or tooltip, then press F8")
		return
	resume = m.state == 1
	if resume:
		m._set_state(0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	shade.show()
	report.text = ""
	if not Duo.api.entered and not Duo.api.link.busy:
		_load_slots()
		_load_network()
		_mode(Duo.api.link.steam != null)
	refresh()

func close_for_load() -> void:
	resume = false
	shade.hide()

func hide_panel() -> void:
	if Duo.api.interrupted:
		return
	if not Duo.api.entered and Duo.api.link.busy:
		Duo.api.cancel()
	shade.hide()
	var m = Duo.api.main()
	if m and resume and m.state == 0:
		m._set_state(1)
	resume = false

func _back() -> void:
	if Duo.api.interrupted:
		Duo.api.reconnect()
	elif not Duo.api.entered:
		Duo.api.cancel()
	else:
		resume = true
		hide_panel()

func _leave() -> void:
	if Duo.api.entered:
		Duo.api.quit_duo()
	else:
		Duo.api.cancel()

func _add_friend() -> void:
	if friends.selected < 0:
		status("Pick a friend from the list")
		return
	var id = friends.get_item_metadata(friends.selected)
	if invitees.has(id) or invitees.size()>=3:
		status("Pick up to three different friends")
		return
	invitees.append(id)
	_list_invited()
	filter.clear()
	_filter_list("")

func _remove_friend(id: int) -> void:
	invitees.erase(id)
	_list_invited()

func _list_invited() -> void:
	for child in chips.get_children():
		chips.remove_child(child)
		child.queue_free()
	for id in invitees:
		var nick = str(Duo.api.link.steam.getFriendPersonaName(id)).replace("\n"," ").left(14)
		var chip = _btn(chips,nick+"   ×",MID,_remove_friend.bind(id),16)
		chip.clip_text = true
		chip.custom_minimum_size.y = 40
	chips.visible = not invitees.is_empty()
	add_friend.disabled = invitees.size()>=3
	join.disabled = not invitees.is_empty()
	status("Guest list %d/3. Click a name to remove it." % invitees.size() if chips.visible else "Pick a friend")

func _start(server: bool) -> void:
	var players = []
	if use_steam:
		if server and not invitees.is_empty():
			players = invitees.duplicate()
		elif friends.selected >= 0:
			players.append(friends.get_item_metadata(friends.selected))
		else:
			status("Pick a Steam friend or switch to Local Network")
			return
	var addr = network.get_item_text(network.selected) if server and network.selected >= 0 else code.text
	var err = Duo.api.start(server,use_steam,players,addr,slots.selected+1,copy.visible and copy.button_pressed)
	if err != "":
		status(err)

func _copy_code() -> void:
	if not Duo.api.link.endpoint.is_empty():
		DisplayServer.clipboard_set(Duo.api.link.endpoint)
		status("Code copied. Share it only with your guests")

func _load_network() -> void:
	network.clear()
	for ip in IP.get_local_addresses():
		if ":" not in ip and not ip.begins_with("127.") and not ip.begins_with("169.254.") and ip.is_valid_ip_address():
			network.add_item(ip)
	network.add_item("127.0.0.1")

func _load_slots() -> void:
	slots.clear()
	for n in range(1,4):
		var path = Duo.api.sim.slot_file(n)
		var d = Game.read_save(path,false)
		var text = "Slot %d     •     " % n
		if d is Dictionary:
			text += "Continue     " + Game.clock(d.get("play_time",0.0)) + "     " + Game.fmt_money(d.get("wallet",0.0))
		else:
			text += "New world"
		slots.add_item(text)
		slots.set_item_metadata(n-1,d is Dictionary)
	slots.select(0)
	_slot_changed(0)

func _slot_changed(i) -> void:
	var exists = slots.get_item_metadata(i)
	copy.visible = not exists and Game.has_save
	copy.button_pressed = false
	copy.text = "Start from a copy of single-player slot #%d" % Game.slot
	create.text = "Continue world" if exists else "Create world"

func _mode(s: bool) -> void:
	use_steam = s
	for i in 2:
		var active = (i == 0) == s
		_paint(tabs[i],MINT if active else MID,INK if active else WHITE)
	friends_box.visible = s
	lan_box.visible = not s
	join.disabled = s and not invitees.is_empty()
	if s:
		var api = Duo.api.link.steam
		people.clear()
		if api:
			for i in api.getFriendCount(4):
				var id = api.getFriendByIndex(i,4)
				var nm = str(api.getFriendPersonaName(id)).replace("\n"," ").left(32)
				var online = api.getFriendPersonaState(id) != 0
				people.append([nm,id,online])
			people.sort_custom(func(a,b): return a[2] if a[2] != b[2] else a[0].naturalnocasecmp_to(b[0]) < 0)
		filter.text = ""
		_filter_list("")
		status("The host opens the world first. Guests then press “Join”." if api else "Steam is unavailable. Launch the game from your Steam library.")
	else:
		status("After creating the world, the host opens F8 and copies the code for guests.")

func _filter_list(term: String) -> void:
	friends.clear()
	for p in people:
		if term.is_empty() or p[0].to_lower().contains(term.to_lower()):
			friends.add_item(("●  " if p[2] else "○  ") + p[0] + "  ·  " + str(p[1]).right(4))
			friends.set_item_metadata(friends.item_count-1,p[1])
	friends.select(0 if friends.item_count == 1 else -1)
	if friends.selected < 0:
		friends.text = "Pick a friend" if friends.item_count else "No matches"

func refresh() -> void:
	if not _ready_ui:
		return
	var started = Duo.api.entered
	var pending = not started and Duo.api.link.busy
	actions.visible = not started and not pending
	current.visible = not actions.visible
	copy_code.visible = started and Duo.api.is_host and not Duo.api.link.endpoint.is_empty()
	leave.visible = started
	back.visible = not Duo.api.interrupted
	back.text = "Cancel connection" if pending else "Back to game"
	leave.text = "Save world and quit game" if Duo.api.is_host else "Quit game"
	title.text = "An Ocean for Four"
	caption.text = "One wallet, shared upgrades. Everyone drinks at their own pace."
	if pending:
		details.text = "Connecting to host…"
		status("The game will load the shared world automatically.")
	elif started:
		title.text = "Your shared world" if Duo.api.link.live else "Waiting for guests"
		var side = "You are the host. The world is saved on your PC." if Duo.api.is_host else "You are a guest. The world is saved on the host's PC."
		details.text = side + "\n" + Duo.api.roster_text()
		if Duo.api.interrupted:
			title.text = "Connection lost"
			details.text = "If the host is still in the world, reconnect. If the host restarted the game, reopen the game and press F8."
			back.text = "Reconnect"
		status("Shared balance  •  " + Game.fmt_money(Game.wallet))
	if Duo.api.interrupted:
		back.visible = not Duo.api.link.busy

func status(msg: String) -> void:
	if report:
		report.text = msg

# Only accept catalog IDs, never peer-supplied display strings. Keep the latest
# level or batch count visible through rapid clicks, even while the shop is open.
func purchased(kind: String, key, count: int) -> void:
	if count < 1 or count > 100000:
		return
	var title = ""
	match kind:
		"beyond":
			if not (key is int) or key < 0 or key > 1 or count > 3:
				return
			title = "Upgrade bought: “%s”" % Duo.api.beyond.TITLES[key][count-1]
			key = 3*key+count
		"up":
			if not (key is String) or not Game.UPS.has(key):
				return
			title = "Upgrade bought: “%s”" % I18n.t("up_" + key)
		"tool":
			if not (key is int) or key < 0 or key >= Game.TOOLS.size():
				return
			title = "Tool bought: “%s”" % I18n.t("t_" + str(Game.TOOLS[key]["id"]))
		"gen":
			if not (key is int) or key < 0 or key >= Game.GENS.size():
				return
			title = "Helper bought: “%s”" % I18n.t("g_" + str(Game.GENS[key]["id"]))
		_:
			return
	var now = Time.get_ticks_msec()
	for j in range(purchases.size()-1,-1,-1):
		var prev = purchases[j]
		if prev.kind == kind and prev.key == key:
			if kind == "gen" and prev.until_ms > now:
				count += prev.count
			purchases.remove_at(j)
	if kind == "up":
		title += "  •  lv. %d" % count
	elif kind == "gen" and count > 1:
		title += "  ×%d" % count
	purchases.append({"kind":kind, "key":key, "count":count, "title":title, "until_ms":now+2900})
	while purchases.size() > 3:
		purchases.pop_front()
	next_ui = 0

func tick(m, now, msg) -> void:
	if not _ready_ui or now < next_ui:
		return
	next_ui = now+100
	launcher.visible = m != null and m.state==0 and not shown()
	launcher.text = " F8   •   Shared world " if Duo.api.entered else " F8   •   Co-op 2–4 "
	while not purchases.is_empty() and purchases[0].until_ms <= now:
		purchases.pop_front()
	var lines = PackedStringArray()
	if not msg.is_empty():
		lines.append(msg)
	for receipt in purchases:
		lines.append(receipt.title)
	alert.visible = not shown() and not lines.is_empty() and m != null
	if alert.visible:
		var message = "\n".join(lines)
		if alert.text != message or alert.get_meta("last_width",0.0) != root.size.x:
			alert.text = message
			alert.set_meta("last_width",root.size.x)
			alert.autowrap_mode = TextServer.AUTOWRAP_OFF
			alert.reset_size()
			if alert.size.x > root.size.x*0.9:
				alert.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				alert.size = Vector2(root.size.x*0.9,0)
		alert.position = Vector2((root.size.x-alert.size.x)*0.5,root.size.y*0.135)

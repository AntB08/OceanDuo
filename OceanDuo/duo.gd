extends Node

var link
var sim
var ui
var is_host := false
var entered := false
var awaiting_state := false
var interrupted := false
var actors := {}
var crew
var beyond
var effects
var members := {}
var poses := {}
var pose_times := {}
var seq := 0
var acks := {}
var sync_due := 0
var pose_due := 0
var beat_due := 0
var save_due := 0
var sip_until := 0
var last_motion := {}
var motion_seq := 0
var hint_sent := false
var _ready_session := false
var _warning := ""
var _warn_end := 0
var _begin_at := 0
var _rejoin := []
var _spawn_guest := false
var room := ""

var _modules = {}

func attach_before_ready(modules: Dictionary) -> bool:
	# Autoloads exist, but their _ready, save loading and Steam initialization
	# have not run yet. Verify every parent before changing any of them.
	var original = [Game,SteamBridge,Items]
	var hooks = [modules.game,modules.steam,modules.items]
	if Game == null or Game.demo or Game.playtest:
		return false
	if "second_copy" in Game and Game.get("second_copy"):
		return false
	for key in modules.shared.FIELDS + ["SAVE_PATH","_save_dir","_saved_preview","ach_enabled","auto_pause",
		"belly","_belly_peak","_jackpots_until_ultra","bowl_water","sip_crit","saved_pos","saved_yaw",
		"saved_pitch","saved_layout","hats_from_save","hints","has_save","save_enabled"]:
		if not key in Game:
			return false
	for key in ["sipped","bought","prestiged","flush_prize","quest_ended","wallet_changed","drunk_changed","tool_changed","run_closed"]:
		if not Game.has_signal(key):
			return false
	if Game.GENS.size() <= 12 or Game.TOOLS.size() <= 16 or Game.GENS[12].get("id") != "multistraw" or Game.TOOLS[16].get("id") != "lake":
		return false
	for i in original.size():
		if original[i] == null or original[i].is_inside_tree() or original[i].get_script() != hooks[i].get_base_script():
			return false
	for i in original.size():
		original[i].set_script(hooks[i])
		if original[i].get_script() != hooks[i]:
			for j in range(i,-1,-1):
				original[j].set_script(hooks[j].get_base_script())
			return false
	_modules = modules
	return true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	link = _modules.link.new()
	beyond = _modules.beyond.new()
	sim = _modules.shared.new()
	ui = _modules.panel.new()
	add_child(ui)
	link.setup()
	link.joined.connect(_joined)
	link.dropped.connect(_lost)
	link.received.connect(_receive)
	sim.setup()
	Game.sipped.connect(_sip)
	Game.bought.connect(_bought)
	ui.setup()
	_ready_session = true
	print("[Ocean Duo] 2.0 ready. Steam: ",link.steam != null)

func main():
	var scene = get_tree().current_scene
	if is_instance_valid(scene) and scene.has_method("_rebuild_world") and scene.process_mode != Node.PROCESS_MODE_DISABLED:
		return scene
	return null

func _sip(_amount, _crit) -> void:
	if entered and sim.original.is_empty():
		sip_until = Time.get_ticks_msec()+380

func _bought(_kind) -> void:
	if entered and is_host:
		sync_due = 0

# Both local purchases and guest requests go through the same host transaction.
# A guest's predicted purchase must not generate a second receipt.
func purchase(kind: String, key, count: int) -> void:
	if not entered or not is_host:
		return
	ui.purchased(kind,key,count)
	link.send(["purchase",kind,key,count])

func _input(e: InputEvent) -> void:
	if not _ready_session or not e is InputEventKey or not e.pressed or e.echo:
		return
	if e.keycode == KEY_F8 or (e.keycode == KEY_ESCAPE and ui.shown()):
		get_viewport().set_input_as_handled()
		if ui.shown():
			ui.hide_panel()
		else:
			ui.open()

func start(server: bool, use_steam: bool, players: Array, address: String, slot: int, copy_solo: bool) -> String:
	var m = main()
	if m == null or m.state != 0:
		return "Откройте меню игры через Esc"
	if entered:
		return "Чтобы сменить мир, перезапустите игру"
	if link.busy:
		return "Отмените текущее подключение"
	var reason = link.start_steam(server,players) if use_steam else (link.start_host(address) if server else link.start_guest(address))
	if reason != "":
		return reason
	is_host = server
	if not server:
		_rejoin = [use_steam,players.duplicate(),address]
	_begin_at = Time.get_ticks_msec()
	if is_host:
		room = Crypto.new().generate_random_bytes(12).hex_encode()
		reason = sim.open_slot(slot,copy_solo)
		if reason != "":
			link.stop()
			is_host = false
			return reason
		members = {0:link.label(0)}
		entered = true
		if not Game.save_game():
			note("Не удалось сохранить мир. Проверьте свободное место")
		save_due = _begin_at+15000
		ui.close_for_load()
		m._rebuild_world(true)
		print("[Ocean Duo] host slot ",slot)
	else:
		ui.refresh()
	return ""

func reconnect() -> void:
	if not interrupted or link.busy or _rejoin.is_empty():
		return
	var why = link.start_steam(false,_rejoin[1]) if _rejoin[0] else link.start_guest(_rejoin[2])
	ui.refresh()
	note(why if why != "" else "Восстанавливаем соединение…")

func cancel() -> void:
	if not entered:
		link.stop()
		awaiting_state = false
		ui.refresh()

func note(msg: String) -> void:
	_warning = msg
	_warn_end = Time.get_ticks_msec()+3800
	if ui != null:
		ui.status(msg)

func roster_text() -> String:
	var names = PackedStringArray()
	for slot in 4:
		if members.has(slot):
			var tag = "★ " if slot == 0 else ""
			names.append(tag+str(members[slot]).left(15)+(" (вы)" if slot == link.local_id else ""))
	return "%d/4  •  " % names.size() + "   ·   ".join(names)

func _forget(slot: int) -> void:
	if is_instance_valid(actors.get(slot)):
		actors[slot].queue_free()
	for table in [actors,members,poses,pose_times,acks,last_motion]:
		table.erase(slot)

func _joined(slot: int) -> void:
	sync_due = 0
	beat_due = 0
	if is_host:
		sim.join(slot,link.peers[slot].profile)
		acks[slot] = 0
		members[slot] = link.label(slot)
		note(members[slot]+" в игре  •  %d/4" % members.size())
	else:
		seq = 0
		motion_seq = 0
		sim.last_buy = 0
		sim.last_body = 0
		beyond.pending = 0
		hint_sent = false
		awaiting_state = true
		_begin_at = Time.get_ticks_msec()
	ui.refresh()

func _lost(slot: int, msg: String) -> void:
	if is_host:
		var name_left = members.get(slot,"Гость")
		save_now()
		sim.leave(slot)
		_forget(slot)
		sync_due = 0
		note(name_left+" покинул игру  •  %d/4" % members.size())
	else:
		for id in members.keys():
			_forget(id)
		last_motion.clear()
		beyond.pending = 0
		ui.purchases.clear()
		awaiting_state = false
		if entered:
			interrupted = true
			var m = main()
			if m:
				m._set_state(0)
		note(msg)
	ui.refresh()
	if not is_host and main():
		ui.open()

func pose() -> Array:
	var m = main()
	if not m:
		return []
	var p = m.player
	return [p.global_position, p.yaw, p.pitch, p._swimming,
		Time.get_ticks_msec() < sip_until, clampf(Game.belly / maxf(Game.belly_cap(),0.001),0,1), int(m.state)]

func valid_pose(a) -> bool:
	return a is Array and a.size()==7 and a[0] is Vector3 and a[0].is_finite() and a[0].length()<50000.0 and a[1] is float and is_finite(a[1]) and a[2] is float and is_finite(a[2]) and a[3] is bool and a[4] is bool and a[5] is float and is_finite(a[5]) and a[6] is int

func request(kind: String, a = null, b = null) -> bool:
	if not entered or is_host or not link.live or awaiting_state or interrupted:
		return false
	seq += 1
	sim.on_request(seq,kind)
	link.send(["act",seq,sim.epoch,kind,a,b])
	return true

func _receive(slot: int, p: Array) -> void:
	if p.is_empty() or not p[0] is String:
		return
	var m = main()
	match p[0]:
		"move","group":
			if p.size()!=3 or not p[1] is int or p[1] <= last_motion.get(slot,0) or not entered:
				return
			var now = Time.get_ticks_msec()
			if is_host and p[0]=="move" and valid_pose(p[2]):
				poses[slot] = p[2]
				pose_times[slot] = now
				sim.record(slot,p[2])
			elif not is_host and p[0]=="group" and p[2] is Dictionary and p[2].size()<=4:
				for id in p[2]:
					if id != link.local_id and members.has(id) and valid_pose(p[2][id]):
						poses[id] = p[2][id]
						pose_times[id] = now
			else:
				return
			last_motion[slot] = p[1]
		"act":
			if not is_host or not entered or p.size()!=6 or not (p[1] is int) or p[1]!=acks.get(slot,0)+1 or not (p[3] is String):
				return
			acks[slot] = p[1]
			if p[2] == sim.epoch and m:
				sim.command(p[3],p[4],p[5],m,slot)
			else:
				sync_due = 0
		"world":
			if is_host or p.size()!=4 or not p[1] is int or not p[2] is int or not p[3] is Dictionary or not sim.valid_state(p[3]):
				return
			if members != p[3].members:
				for id in members.keys():
					if not p[3].members.has(id):
						_forget(id)
				members = p[3].members.duplicate()
				ui.refresh()
			if awaiting_state:
				if not m:
					return
				var same_room = entered and room == p[3].get("room","")
				room = p[3].get("room","")
				if not same_room:
					sim.prepare({},sim.folder()+"guest-disabled.dat")
				entered = true
				awaiting_state = false
				interrupted = false
				ui.close_for_load()
				if same_room:
					sim.install_state(p[3],p[1],p[2],false,m)
					if not Game.finished:
						m._set_state(1)
					note("Связь восстановлена")
				else:
					sim.install_state(p[3],p[1],p[2],true,null)
					_spawn_guest = Game.saved_pos.length()<1.0
					m._rebuild_world(true)
				print("[Ocean Duo] shared world received")
			elif entered and m:
				sim.install_state(p[3],p[1],p[2],false,m)
		"purchase":
			if not is_host and entered and not awaiting_state and p.size()==4 and p[1] is String and p[3] is int:
				ui.purchased(p[1],p[2],p[3])
		"loot":
			if not is_host and entered and m and p.size()==2 and p[1] is Dictionary and p[1].get("kind") in sim.LOOT:
				Game.flotsam_taken.emit(p[1])
		"sale":
			if not is_host and entered and m and p.size()==3 and p[1] is int and p[2] is float:
				Game.scrap_sold.emit(p[1],p[2])
		"bye":
			link.drop(slot,"Сеанс завершён")

func _process(dt: float) -> void:
	if not _ready_session:
		return
	var now = Time.get_ticks_msec()
	if entered and not is_host and link.live:
		sim.before_receive()
	link.poll(now)
	var m = main()
	if entered and m and not is_instance_valid(crew) and is_instance_valid(m.world) and is_instance_valid(m.world.helpers):
		crew = _modules.crew.new()
		crew.setup(m.world.helpers,m.ui,_modules.buddy)
	if entered and m:
		beyond.tick(m,now)
		if not is_instance_valid(effects) and is_instance_valid(m.world) and m.world.built and is_instance_valid(m.flotsam):
			effects = _modules.spectacle.new()
			effects.setup(m,_modules.buddy,beyond,_modules.storm)
	if _spawn_guest and m:
		_spawn_guest = false
		var p = m.player
		var offsets = [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK]
		for i in 3:
			var side = offsets[(link.local_id-1+i)%3]
			var pos = p.global_position + p.global_basis*side*2.35 + Vector3.UP*0.65
			if p.fits_at(pos):
				p.global_position = pos
				p._snap_camera()
				break
	if link.live:
		if m and entered and is_host and m.state in [0,4]:
			Game.tick_helpers(minf(dt,0.25))
		if now >= beat_due:
			beat_due = now + 2200
			link.send(["ping"])
		if awaiting_state and now - _begin_at > 60000:
			link.drop(0,"Хост не передал мир. Проверьте версию мода")
		if entered and m and not interrupted:
			if now >= pose_due:
				pose_due = now + 55
				motion_seq += 1
				if is_host:
					var group = {0:pose()}
					for id in poses:
						if now-pose_times[id]<1600:
							group[id] = poses[id]
					link.send(["group",motion_seq,group],motion_seq%7 == 0)
				else:
					link.send(["move",motion_seq,pose()],motion_seq%7 == 0)
			if is_host and now >= sync_due:
				sync_due = now + 155
				for id in link.ids():
					link.send_to(id,["world",acks[id],sim.epoch,sim.snapshot(id)])
				sim.clear_fx()
			elif not is_host and not hint_sent and Game.hints.has("keeper_met"):
				hint_sent = true
				request("keeper")
			for id in poses:
				if not is_instance_valid(actors.get(id)):
					var avatar = _modules.buddy.new()
					actors[id] = avatar
					m.add_child(avatar)
					avatar.build(members[id],id)
				actors[id].follow(poses[id],m.player,dt,now-pose_times[id])
	if entered and m and is_host and now >= save_due:
		save_due = now+15000
		save_now()
	if interrupted and m and not ui.shown():
		m._set_state(0)
		ui.open()
	ui.tick(m,now, _warning if now < _warn_end else "")

func save_now() -> bool:
	if not entered or not is_host:
		return true
	var m = main()
	if m:
		m.player.save_transform()
	return Game.save_game()

func quit_duo() -> void:
	if not save_now():
		note("Не удалось сохранить игру. Проверьте доступ к диску")
		return
	link.send(["bye"])
	get_tree().quit()

func _exit_tree() -> void:
	if link != null:
		link.stop()

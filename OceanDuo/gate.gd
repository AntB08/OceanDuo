extends Node

# No inheritance from game scripts in this boot module. Probe the installed API
# on every launch and compile the complete hook set before swapping any script.
var api
var reason := ""
var methods := {}
var chest_returns_bool := false

func _inspect() -> bool:
	for singleton in ["Game","SteamBridge","Items"]:
		if not ProjectSettings.has_setting("autoload/"+singleton):
			reason = "Missing module "+singleton
			return false
	for part in ["game","items","steam_bridge","main","player","hud"]:
		var path = "res://scripts/"+part+".gd"
		if not ResourceLoader.exists(path):
			reason = "The game structure has changed ("+part+")"
			return false
		var base = load(path)
		if not base is Script or not base.can_instantiate():
			reason = "Could not read module "+part
			return false
		var info = {}
		for method in base.get_script_method_list():
			info[str(method.name)] = method
		var required = {
			"game":["save_game","save_dict","autosave_game","read_save","write_save","_wait_for_autosave",
				"_reset_slot_state","_load_player","_load_run","prefs_dict","_restart_run","buy_up",
				"buy_gen","buy_tool","_helper_base","_straw_base","sip","deliver","tick_helpers",
				"check_tabs","manual_catch_up","belly_cap","tab_open","take_flotsam","tool_cost","gen_cost0"],
			"items":["open_chest"],
			"steam_bridge":["push_stats","sync_achievements","unlock","_upload","_pump_uploads"],
			"main":["_rebuild_world","_set_state","_next_ocean","sync_ocean"],
			"player":["fits_at","_snap_camera","save_transform"],
			"hud":["_row","_set_card","_set_icon","apply_lang"]
		}
		for key in required[part]:
			if not info.has(key):
				reason = "Method changed: "+part+"."+key
				return false
		if part == "game":
			methods = info
		if part == "items":
			var ret = info["open_chest"].get("return",{}).get("type",TYPE_NIL)
			chest_returns_bool = ret == TYPE_BOOL or (ret == TYPE_NIL and info.has("_store"))
	return true

# Adapt just the changed signatures, never patch files in the game package.
# Today's defaults are the quoted-price shop and a boolean chest result.
func _module(part: String, path: String):
	if part != "game" and part != "items":
		return load(path)
	var source = FileAccess.get_file_as_string(path)
	var adapted = source
	if part == "game":
		# Some export builds omit argument metadata. In that case the
		# precision wallet helper distinguishes the quoted-price API.
		if methods["buy_gen"].get("args",[]).is_empty():
			if methods.has("_change_wallet"):
				return load(path)
			for key in ["_helper_base","_straw_base","buy_tool","buy_gen","buy_up"]:
				methods[key]["args"] = [0,0] if key=="buy_gen" else ([0] if key=="buy_up" else [])
		if methods["_helper_base"].args.size() == 0:
			adapted = adapted.replace("speeds: Array[float] = []","").replace("super._helper_base(speeds)","super._helper_base()")
		if methods["_straw_base"].args.size() == 0:
			adapted = adapted.replace("k := tool","").replace("super._straw_base(k)","super._straw_base()").replace("if k == 16","if tool == 16")
		if methods["buy_up"].args.size() == 1:
			adapted = adapted.replace("buy_up(k: String, quoted := -1.0)","buy_up(k: String)").replace("super.buy_up(k,quoted)","super.buy_up(k)")
		if methods["buy_gen"].args.size() == 2:
			adapted = adapted.replace("buy_gen(i: int, amount, quoted := -1.0)","buy_gen(i: int, amount)").replace("super.buy_gen(i, amount,quoted)","super.buy_gen(i, amount)")
		if methods["buy_tool"].args.size() == 0:
			adapted = adapted.replace("buy_tool(quoted := -1.0)","buy_tool()").replace("super.buy_tool(quoted)","super.buy_tool()")
	elif not chest_returns_bool:
		adapted = "extends \"res://scripts/items.gd\"\n\nfunc open_chest() -> void:\n\tif not Game.has_meta(\"duo_guest\"):\n\t\tsuper.open_chest()\n"
	if adapted == source:
		return load(path)
	var adapter = GDScript.new()
	adapter.source_code = adapted
	if adapter.reload() != OK:
		return null
	return adapter

func _init() -> void:
	var folder = OS.get_executable_path().get_base_dir().path_join("OceanDuo/")
	if not _inspect():
		return
	var modules := {}
	for name_part in ["duo","game","steam","items","shared","link","panel","buddy","crew","beyond","storm","spectacle"]:
		var path = folder + name_part + ".gd"
		if not FileAccess.file_exists(path):
			reason = "Ocean Duo files are missing"
			return
		var script = _module(name_part,path)
		if script == null or not script.can_instantiate():
			reason = "Incompatible Ocean Duo module — " + name_part
			return
		modules[name_part] = script
	api = modules.duo.new()
	if not api.attach_before_ready(modules):
		api.free()
		api = null
		reason = "The game loaded other mods. Ocean Duo is disabled"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if api != null:
		add_child(api)
		set_process_input(false)
	else:
		push_warning("[Ocean Duo] " + reason + ". Single-player remains available.")

func _input(event: InputEvent) -> void:
	if api == null and event is InputEventKey and event.keycode == KEY_F8 and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		var pane = AcceptDialog.new()
		pane.title = "Ocean Duo"
		pane.dialog_text = reason + ".\nSingle-player is still available."
		add_child(pane)
		pane.confirmed.connect(pane.queue_free)
		pane.canceled.connect(pane.queue_free)
		pane.popup_centered()

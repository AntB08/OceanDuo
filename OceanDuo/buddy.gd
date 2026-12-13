extends Node3D
# A remote visual, never a second controller or a source of inputs.
var body: Node3D
var joints := {}
var tag: Label3D
var mixer: AnimationPlayer
var clips := {}
var action := ""
var started := false
var phase := 0.0
var pace := 0.0
var last := Vector3.ZERO
var swim := 0.0
var drink := 0.0
var first_blink := 0.0
var custom := false
var palette := 0
const LIGHT = Color("fff3bc")
const OUTLINE = Color("103247")

# Read a single GLB 2.0 with embedded buffers. All file names are local constants.
func _open_model(path: String) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var handle = FileAccess.open(path,FileAccess.READ)
	if not handle or handle.get_length() < 32 or handle.get_length() > 33554432:
		return []
	var data = handle.get_buffer(handle.get_length())
	if data.decode_u32(0) != 0x46546c67 or data.decode_u32(4) != 2 or data.decode_u32(8) != data.size():
		return []
	var stop = 20 + data.decode_u32(12)
	if stop < 22 or stop+8 > data.size() or data.decode_u32(16) != 0x4e4f534a:
		return []
	if data.decode_u32(stop+4) != 0x004e4942 or stop+8+data.decode_u32(stop) > data.size():
		return []
	var doc = JSON.parse_string(data.slice(20,stop).get_string_from_utf8())
	if not doc is Dictionary:
		return []
	return [doc,data,stop+8]

# The two shipped figures use a small, fixed GLB layout, so they also work
# in game exports where the optional glTF importer has been stripped.
func _chunk(file: Array, accessor: int) -> PackedByteArray:
	var doc = file[0]
	var view = doc.bufferViews[int(doc.accessors[accessor].bufferView)]
	var pos = file[2] + int(view.byteOffset)
	return file[1].slice(pos,pos+int(view.byteLength))

func _vectors(bytes: PackedByteArray) -> PackedVector3Array:
	var f = bytes.to_float32_array()
	var result = PackedVector3Array()
	result.resize(f.size()/3)
	for i in result.size():
		var a = 3*i
		result[i] = Vector3(f[a],f[a+1],f[a+2])
	return result

func _surface(file: Array, primitive: Dictionary, material: StandardMaterial3D) -> ArrayMesh:
	var a = primitive.attributes
	var vertices = _vectors(_chunk(file,int(a.POSITION)))
	var normals = _vectors(_chunk(file,int(a.NORMAL)))
	var rgba = _chunk(file,int(a.COLOR_0)).to_float32_array()
	var colors = PackedColorArray()
	colors.resize(vertices.size())
	for i in colors.size():
		var offset = i*4
		colors[i] = Color(rgba[offset],rgba[offset+1],rgba[offset+2],rgba[offset+3])
		if palette == 2:
			colors[i] = Color(rgba[offset+1],rgba[offset+2],rgba[offset],rgba[offset+3])
		elif palette == 3:
			colors[i] = Color(rgba[offset+2],rgba[offset],rgba[offset+1],rgba[offset+3])
		elif palette == 4:
			colors[i] = Color(rgba[offset+2],rgba[offset+1],rgba[offset],rgba[offset+3])
	var index = _chunk(file,int(primitive.indices)).to_int32_array()
	# glTF uses counterclockwise front faces. Godot uses clockwise.
	for i in range(0,index.size(),3):
		var tmp = index[i+1]
		index[i+1] = index[i+2]
		index[i+2] = tmp
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var shape = ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	shape.surface_set_material(0,material)
	return shape

func _original(path: String) -> bool:
	var file = _open_model(path)
	if file.is_empty():
		return false
	var doc = file[0]
	if doc.get("asset",{}).get("generator","") != "Ocean Duo original figure maker 1.2":
		return false
	var material = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.69
	var nodes = []
	for row in doc.nodes:
		var obj = MeshInstance3D.new()
		obj.name = row.name
		var point = row.translation
		obj.position = Vector3(point[0],point[1],point[2])
		obj.mesh = _surface(file,doc.meshes[int(row.mesh)].primitives[0],material)
		nodes.append(obj)
		joints[row.name] = obj
	for i in nodes.size():
		for kid in doc.nodes[i].get("children",[]):
			nodes[i].add_child(nodes[int(kid)])
	body = nodes[0]
	add_child(body)
	return true

# Optional custom models are local-only. Import data, never scripts or external
# references. A bad or unsupported skin leaves the built-in character available.
func _custom_model(path: String) -> bool:
	if not FileAccess.file_exists(path) or not ClassDB.can_instantiate("GLTFDocument") or not ClassDB.can_instantiate("GLTFState"):
		return false
	var file = _open_model(path)
	if file.is_empty():
		return false
	var doc = file[0]
	for section in ["images","buffers"]:
		if not doc.get(section,[]) is Array:
			return false
		for entry in doc.get(section,[]):
			if not entry is Dictionary or entry.has("uri"):
				return false
	for extension in doc.get("extensionsUsed",[]):
		if extension not in ["KHR_materials_unlit","KHR_texture_transform","KHR_materials_emissive_strength","KHR_materials_specular","KHR_materials_clearcoat","KHR_mesh_quantization","KHR_materials_ior"]:
			return false
	var importer = ClassDB.instantiate("GLTFDocument")
	var state = ClassDB.instantiate("GLTFState")
	if importer.append_from_buffer(file[1],"",state) != OK:
		return false
	var scene = importer.generate_scene(state)
	if scene == null:
		return false
	var all_nodes = scene.find_children("*","",true,false)
	all_nodes.push_front(scene)
	var bounds = AABB()
	var have_bounds = false
	var player = null
	for obj in all_nodes:
		if obj.get_script() != null or obj.get_class() not in ["Node","Node3D","MeshInstance3D","Skeleton3D","BoneAttachment3D","AnimationPlayer","ImporterMeshInstance3D"]:
			scene.free()
			return false
		if obj is AnimationPlayer:
			player = obj
		if obj is MeshInstance3D and obj.mesh != null:
			var box = obj.get_aabb()
			var parent = obj
			while parent != null:
				if parent is Node3D:
					box = parent.transform * box
				parent = parent.get_parent()
			bounds = bounds.merge(box) if have_bounds else box
			have_bounds = true
	if not have_bounds or not bounds.is_finite() or bounds.size.y < 0.0001:
		scene.free()
		return false
	body = Node3D.new()
	add_child(body)
	var fit = Node3D.new()
	body.add_child(fit)
	var factor = 1.92/bounds.size.y
	fit.scale = Vector3.ONE*factor
	var center = bounds.get_center()
	fit.position = Vector3(-center.x*factor,-0.95-bounds.position.y*factor,-center.z*factor)
	fit.add_child(scene)
	if player:
		mixer = player
		for clip in mixer.get_animation_list():
			var key = str(clip).to_lower()
			if key in ["idle","walk","swim","drink"]:
				clips[key] = clip
				mixer.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	return true

func build(nickname: String, slot: int) -> void:
	palette = slot
	var remote_is_host = slot == 0
	name = "OceanDuoPlayer%d" % slot
	var folder = OS.get_executable_path().get_base_dir().path_join("OceanDuo")
	var local_file = folder.path_join(["skins/host.glb","skins/guest.glb","skins/guest2.glb","skins/guest3.glb","skins/guest4.glb"][slot])
	custom = _custom_model(local_file)
	if not custom:
		if FileAccess.file_exists(local_file):
			push_warning("[Ocean Duo] Could not open model " + local_file)
		if not _original(folder.path_join("captain.glb" if remote_is_host else "coral.glb")):
			push_warning("[Ocean Duo] Reinstall the mod to restore the models")
	first_blink = 1.18 if remote_is_host else 1.81+0.66*slot
	tag = Label3D.new()
	tag.text = nickname
	tag.font_size = 44
	tag.outline_size = 13
	tag.pixel_size = 0.0038
	tag.modulate = [LIGHT,Color("ffbbdb"),Color("b6dfff"),Color("a1ffd6"),Color("ffd59e")][slot]
	tag.outline_modulate = OUTLINE
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y = 2.22
	add_child(tag)
	visible = false

func _animate_custom() -> void:
	var target = "idle"
	if swim > 0.4 and clips.has("swim"):
		target = "swim"
	elif pace > 0.14 and clips.has("walk"):
		target = "walk"
	if drink > 0.3 and clips.has("drink"):
		target = "drink"
	if target != action:
		action = target
		if clips.has(target):
			mixer.play(clips[target],0.13)
		elif mixer:
			mixer.stop()
	if clips.has("swim"):
		body.rotation.x = -0.035*pace

func _animate_default(now: float, pitch: float) -> void:
	var stride = sin(phase)
	var flex = cos(phase)
	var motion = maxf(pace,swim*0.52)
	var blink = absf(fposmod(now+first_blink,3.74)-1.87)
	joints.Eyes.scale.y = clampf(blink*14.5,0.07,1.0)
	joints.Head.rotation = Vector3(clampf(pitch,-0.86,0.86)*0.63+swim*0.75-drink*0.135,0.035*sin(now*1.72),-0.032*stride*motion)
	joints.Straw.visible = drink > 0.025
	joints.Straw.rotation.x = 1.08+drink*0.14
	joints.Straw.scale.y = 0.12+drink*1.07
	if joints.has("Tail"):
		joints.Tail.rotation = Vector3(0.13*sin(phase),(0.2+motion*0.46)*cos(phase*0.75),0)
	else:
		joints.Tie.rotation.z = 0.08*sin(now*2.9)+0.26*stride*motion
	for suffix in ["L","R"]:
		var side = -1.0 if suffix == "L" else 1.0
		var step = side*stride*motion
		var sweep = maxf(-side*flex,0.0)*motion
		joints["Leg"+suffix].rotation.x = 0.62*step+0.12*sweep
		joints["Knee"+suffix].rotation.x = -0.72*sweep
		joints["Arm"+suffix].rotation.x = -0.58*step+swim*1.65+drink*(0.78-0.68*swim)
		joints["Arm"+suffix].rotation.z = side*(0.19+swim*0.43-drink*0.23+0.015*sin(now*2.9))
		joints["Elbow"+suffix].rotation.x = 0.16+0.24*sweep+0.78*drink
		if joints.has("Gill"+suffix):
			joints["Gill"+suffix].rotation = Vector3(0,side*(0.09+0.24*motion)*sin(phase),side*0.072*flex)

func follow(data: Array, player, dt: float, age: int) -> void:
	var target = data[0]
	var dist = target.distance_to(player.global_position)
	visible = dist > 0.83 and age < 4200
	if not started or global_position.distance_to(target)>9.0:
		global_position = target
		last = target
		rotation.y = data[1]
		started = true
	var alpha = 1.0-exp(-15.0*dt)
	global_position = global_position.lerp(target,alpha)
	rotation.y = lerp_angle(rotation.y,data[1],alpha)
	var speed = global_position.distance_to(last)/maxf(0.001,dt)
	last = global_position
	if not visible:
		return
	tag.visible = dist < 75.0
	tag.pixel_size = clampf(dist*0.00047,0.0032,0.027)
	if body == null:
		return
	var now = Time.get_ticks_msec()*0.001
	pace = lerpf(pace,clampf(speed/3.5,0,1),alpha)
	swim = lerpf(swim,1.0 if data[3] else 0.0,alpha)
	drink = lerpf(drink,1.0 if data[4] else 0.0,alpha)
	phase = fposmod(phase+dt*(3.3+pace*6.0),TAU*4.0)
	body.rotation = Vector3(-swim*1.12-0.075*pace,0,0.027*pace*sin(phase))
	body.position.y = 0.95+0.014*sin(now*2.9)+0.04*pace*abs(sin(phase))
	if custom:
		_animate_custom()
	else:
		_animate_default(now,data[2])

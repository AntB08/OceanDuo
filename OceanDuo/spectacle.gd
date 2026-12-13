extends Node3D
# Cosmetic scene layer. Let the game create, move and award the actual cargo.
var scene
var world
var drops
var upgrades
var weather
var folder
var clock_s = 0.0
var frame = 0
var aircraft = {}
var rotor_origins = []
var fuselage
var propellers
var air_count = 0
var flyer_slots = 0
var falls = {}
var boom
var motor
var embers = []
var motes
var flash
var ring_mesh
var sky = {}
var beacons = []
var vessels = {}
var active_cup
var trim
var held_inner
var tier_in_hand = -1
var source_script

func setup(m, reader, levels, storm_script) -> void:
	name = "OceanDuoSpectacle"
	scene = m
	world = m.world
	drops = m.flotsam
	upgrades = levels
	source_script = reader
	weather = storm_script.new()
	folder = OS.get_executable_path().get_base_dir().path_join("OceanDuo")
	process_priority = maxi(120,drops.process_priority+1)
	world.add_child(self)
	top_level = true
	global_transform = Transform3D.IDENTITY
	aircraft = _read("drone")
	if aircraft.has("Body") and aircraft.has("Fan0") and rotor_origins.size()==4:
		fuselage = _pool(aircraft.Body,24,false)
		propellers = _pool(aircraft.Fan0,96,false)
		flyer_slots = 24
		boom = _wav("arrival",false)
		motor = _wav("hover",true)
		_effect_pools()

func _read(asset: String) -> Dictionary:
	var source = source_script.new()
	var result = {}
	if source._original(folder.path_join(asset+".glb")):
		for key in source.joints:
			result[key] = source.joints[key].mesh
		if asset == "drone":
			for i in 4:
				var rotor_key = "Fan"+str(i)
				if source.joints.has(rotor_key):
					rotor_origins.append(source.joints[rotor_key].position)
	source.free()
	return result

func _pool(shape: Mesh, count: int, colored: bool) -> MultiMesh:
	var pool = MultiMesh.new()
	pool.transform_format = MultiMesh.TRANSFORM_3D
	pool.use_colors = colored
	pool.mesh = shape
	pool.instance_count = count
	pool.visible_instance_count = 0
	var painter = MultiMeshInstance3D.new()
	painter.multimesh = pool
	painter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(painter)
	return pool

func _wav(key: String, looped: bool):
	# The supplied clips are mono 24 kHz signed 16-bit PCM.
	var path = folder.path_join(key+".wav")
	if not FileAccess.file_exists(path):
		return null
	var bytes = FileAccess.get_file_as_bytes(path)
	if bytes.size()<46 or bytes.decode_u32(36) != 0x61746164:
		return null
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 24000
	stream.stereo = false
	stream.data = bytes.slice(44)
	if looped:
		stream.loop_begin = 0
		stream.loop_end = (bytes.size()-44)/2
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return stream

func _sound(parent, at: Vector3, looped: bool):
	var stream = motor if looped else boom
	if stream == null:
		return null
	var audio = AudioStreamPlayer3D.new()
	audio.name = "DuoWhirr" if looped else "DuoBurst"
	audio.stream = stream
	audio.bus = &"SFX" if AudioServer.get_bus_index("SFX") >= 0 else &"Master"
	audio.volume_db = -12.0 if looped else -4.0
	audio.unit_size = 8.0 if looped else 16.0
	audio.max_distance = 85.0 if looped else 155.0
	parent.add_child(audio)
	audio.global_position = at
	if not looped:
		audio.finished.connect(audio.queue_free)
	audio.play()
	return audio

func _draw_drone(xf: Transform3D, size: float, spin: float) -> void:
	if air_count >= flyer_slots:
		flyer_slots *= 2
		fuselage.instance_count = flyer_slots
		propellers.instance_count = flyer_slots*4
	xf.basis = xf.basis.orthonormalized().scaled(Vector3.ONE*size)
	fuselage.set_instance_transform(air_count,xf)
	for i in 4:
		var rot = Basis(Vector3.UP,(spin+i*0.741)*(-1.0 if i==0 or i==3 else 1.0))
		propellers.set_instance_transform(air_count*4+i,xf*Transform3D(rot,rotor_origins[i]))
	air_count += 1

func _air() -> void:
	air_count = 0
	# These nodes feed the game's instancer. Hiding them also mutes gull calls.
	for gull in world._gulls:
		if gull.visible:
			gull.hide()
		_draw_drone(gull.global_transform,1.08,clock_s*21.0+air_count)
	for flight in drops._birds:
		var bird = flight["node"]
		var inbound = bird.visible and not flight["dropped"]
		bird.hide()
		if inbound:
			var xf = bird.global_transform
			xf.basis = Basis(Vector3.UP,bird.rotation.y)*Basis(Vector3.BACK,-0.139)
			xf.origin.y += 0.138*sin(clock_s*4.85+float(flight["ph"]))
			_draw_drone(xf,1.42,clock_s*28.0)
			if not bird.has_meta("duo_flying"):
				bird.set_meta("duo_flying",true)
				_sound(bird,xf.origin,true)
		elif flight["dropped"]:
			if not bird.has_meta("duo_gone"):
				for child in bird.get_children():
					if child is AudioStreamPlayer3D:
						child.stop()
				bird.set_meta("duo_gone",true)
			for puff in drops._flight_smoke:
				if puff.global_position.distance_squared_to(flight["to"]) < 1.0:
					puff.hide()
	# Only courier items enter "fall". The same node reappears when the base
	# game changes its state on impact. No duplicate rolls or extra pickups.
	for item in drops._items:
		var obj = item["node"]
		var id = obj.get_instance_id()
		if item["state"] == "fall":
			var age = float(item["age"])
			if not falls.has(id):
				var yaw = atan2(-item["vel"].z,item["vel"].x)
				for flight in drops._birds:
					if flight["variant"] == item["variant"]:
						yaw = flight["node"].rotation.y
						break
				falls[id] = {"yaw":yaw,"next":0.0,"frame":frame,"last":obj.global_position}
			var fall = falls[id]
			fall.frame = frame
			var at = obj.global_position+Vector3.UP*(1.17*(1.0-smoothstep(0.0,0.73,age)))
			fall.last = at
			var angle = Basis(Vector3.UP,fall.yaw+0.5*age)*Basis(Vector3.BACK,-0.15-1.11*smoothstep(0.0,0.9,age))*Basis(Vector3.RIGHT,age*age*6.7)
			_draw_drone(Transform3D(angle,at),1.42,clock_s*28.0-age*age*5.0)
			obj.hide()
			if age >= fall.next:
				fall.next = age+0.039
				_puff(at+Vector3.UP*0.19,Vector3(0,1.22,0),0.64,0.49,Color("596476"),0.54,1)
				_puff(at,Vector3(sin(clock_s*25.0),2.1,cos(clock_s*25.0)),0.34,0.16,Color(1.7,0.6,0.06),0.25,2)
		elif falls.has(id):
			obj.show()
			falls.erase(id)
			if item["state"] != "taken":
				_impact(obj.global_position)
	for id in falls.keys():
		if falls[id].frame != frame:
			falls.erase(id)
	fuselage.visible_instance_count = air_count
	propellers.visible_instance_count = air_count*4

func _lit(blend: bool) -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if blend:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.render_priority = 2
	return mat

func _effect_pools() -> void:
	var shape = SphereMesh.new()
	shape.radial_segments = 8
	shape.rings = 4
	shape.material = _lit(false)
	motes = _pool(shape,384,true)
	var sparks = shape.duplicate()
	sparks.material = _lit(true)
	flash = _pool(sparks,384,true)
	ring_mesh = TorusMesh.new()
	ring_mesh.inner_radius = 0.93
	ring_mesh.outer_radius = 1.0
	ring_mesh.rings = 48
	ring_mesh.ring_segments = 6

func _puff(pos: Vector3, velocity: Vector3, life: float, radius: float, color: Color, gravity: float, kind: int) -> void:
	if embers.size()<640:
		embers.append([pos,velocity,life,radius,color,gravity,kind,0.0])

func _ripple(at: Vector3, color: Color, distance: float, life: float) -> void:
	var node = MeshInstance3D.new()
	node.mesh = ring_mesh
	var mat = _lit(false)
	mat.albedo_color = color
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.global_position = at
	node.scale = Vector3(0.7,1.6,0.7)
	var tween = node.create_tween()
	tween.set_parallel(true)
	tween.tween_property(node,"scale",Vector3(distance,0.66,distance),life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(mat,"albedo_color:a",0.0,life)
	tween.chain().tween_callback(node.queue_free)

func _impact(hit: Vector3) -> void:
	var wet = world.water.visible and absf(world.surface_y(hit.x,hit.z)-hit.y)<0.14
	var center = hit+Vector3.UP*0.52
	_sound(self,center,false)
	_ripple(hit+Vector3.UP*0.16,Color("fff0ba"),6.2,0.59)
	_ripple(hit+Vector3.UP*0.11,Color("83f7ff") if wet else Color("ffc57e"),8.65,0.97)
	_puff(center,Vector3.UP,0.229,3.8,Color(2.0,1.39,0.45),0.0,3)
	for j in 14:
		var dir = Vector3(cos(j*2.4),0,sin(j*2.4))
		_puff(center+dir*0.24,dir*(3.15+j%3)+Vector3.UP*(1.1+j%4),0.29+0.052*(j%5),1.53,Color("ff722b") if j%2 else Color("ffce45"),2.85,3)
		_puff(center+dir*0.54,dir*3.86+Vector3.UP*(1.8+j%3),0.74+0.074*(j%4),1.77,Color("b1e4ec") if wet else Color("b89576"),1.8,1)
	for j in 37:
		var dir = Vector3(cos(j*2.4),0,sin(j*2.4))
		var spray = (Color("a7faff") if j%2 else Color.WHITE) if wet else Color("ffcc80")
		_puff(hit+dir*0.74,dir*(2.0+j%5)+Vector3.UP*(4.4+j%9),0.63+0.073*(j%8),0.212,spray,17.4,0)
		if j%2:
			_puff(center,dir*(6.0+j%7)+Vector3.UP*(2.65+j%7),0.42+0.038*(j%6),0.134,Color(1.6,0.83,0.2),11.5,2)
	for j in 12:
		var dir = Vector3(cos(j*2.4),0,sin(j*2.4))
		_puff(hit+dir*0.82,dir*0.66+Vector3.UP*(2.7+j%4),1.22+0.058*(j%5),0.266,Color(1.6,1.02,0.31),3.7,2)

func _particles(dt: float) -> void:
	var a = 0
	var b = 0
	for i in range(embers.size()-1,-1,-1):
		var e = embers[i]
		var t = e[7]+dt
		e[7] = t
		if t >= e[2]:
			embers.remove_at(i)
			continue
		var f = t/e[2]
		var pos = e[0]+e[1]*t-Vector3.UP*(0.5*e[5]*t*t)
		var radius = e[3]
		var color = e[4]
		var kind = e[6]
		var stretch = Vector3.ONE
		if kind == 1:
			radius *= 0.38+0.99*f
			color.a = 0.61*sin(PI*f)
		elif kind == 3:
			radius *= 0.56+sin(f*PI)*0.84
			color.a = (1.0-f)*(1.0-f)
		else:
			stretch.y = 2.4 if kind==2 else 1.75
			radius *= 1.0-0.8*f*f
			color.a = minf(1.0,(1.0-f)*3.0)
		var xf = Transform3D(Basis.IDENTITY.scaled(stretch*radius),pos)
		if kind >= 2 and b < flash.instance_count:
			flash.set_instance_transform(b,xf)
			flash.set_instance_color(b,color)
			b += 1
		elif a < motes.instance_count:
			motes.set_instance_transform(a,xf)
			motes.set_instance_color(a,color)
			a += 1
	motes.visible_instance_count = a
	flash.visible_instance_count = b

func _piece(parent, mesh: Mesh) -> MeshInstance3D:
	var piece = MeshInstance3D.new()
	piece.mesh = mesh
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece

func _cup() -> void:
	var player = scene.player
	if not is_instance_valid(player) or not is_instance_valid(player._held) or player._held_tool != 16:
		return
	var inner = player._held.get_node_or_null("Inner")
	if inner == null:
		return
	var tier = upgrades.levels[1] if Game.tool==16 else 0
	if held_inner != inner or tier_in_hand != tier:
		if is_instance_valid(active_cup):
			active_cup.hide()
			active_cup.queue_free()
		held_inner = inner
		tier_in_hand = tier
		trim = null
		if tier == 0:
			for old in inner.get_children():
				if old is Node3D and old.has_meta("duo_lake"):
					old.show()
			return
		if vessels.is_empty():
			vessels = _read("cups")
		var body_key = ["Body","Galaxy","Infinity"][tier-1]
		var trim_key = ["Saturn","Swirl","Crown"][tier-1]
		if not vessels.has(body_key) or not vessels.has(trim_key):
			return
		for old in inner.get_children():
			if old is Node3D and old.visible:
				old.set_meta("duo_lake",true)
				old.hide()
		active_cup = _piece(inner,vessels[body_key])
		active_cup.name = "DuoVessel"
		active_cup.scale = Vector3.ONE*[0.15,0.163,0.169][tier-1]
		trim = _piece(active_cup,vessels[trim_key])
	if is_instance_valid(trim):
		trim.rotation.y = clock_s*(1.14 if tier==1 else 2.45)
		trim.rotation.z = 0.21 if tier == 1 else 0.0
		trim.position.y = sin(clock_s*3.0)*0.041

func _glow(color: Color) -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.5
	return mat

func _beacon(i: int) -> void:
	var anchor = Node3D.new()
	add_child(anchor)
	var model = _piece(anchor,sky[["Body","Rift","Maw"][i]])
	var color = [Color("ffb64b"),Color("bb79ff"),Color("6cfff1")][i]
	var ray = CylinderMesh.new()
	ray.top_radius = 1.15+0.5*i
	ray.bottom_radius = 2.34+0.81*i
	ray.height = 1.0
	ray.radial_segments = 24
	ray.rings = 1
	var water = _glow(color)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color = Color(color,0.25)
	ray.material = water
	var stream = _piece(anchor,ray)
	var ring = TorusMesh.new()
	ring.inner_radius = 0.82
	ring.outer_radius = 1.0
	ring.rings = 32
	ring.ring_segments = 6
	ring.material = _glow(color.lerp(Color.WHITE,0.43))
	var flow = _pool(ring,12,false)
	flow.visible_instance_count = 0
	beacons.append([anchor,model,stream,flow])

func _sky() -> void:
	var n = upgrades.levels[0]
	if n == 0 and beacons.is_empty():
		return
	if sky.is_empty():
		sky = _read("cosmic")
	if not (sky.has("Body") and sky.has("Rift") and sky.has("Maw")):
		return
	while beacons.size()<n:
		_beacon(beacons.size())
	var radius = clampf(world.calm_r*0.58,15.0,106.0)
	var t = float(Game.play_time)
	for i in beacons.size():
		var anchor = beacons[i][0]
		var model = beacons[i][1]
		var stream = beacons[i][2]
		var flow = beacons[i][3]
		anchor.visible = i<n and not Game.finished and world.water.visible
		flow.visible_instance_count = 12 if anchor.visible else 0
		if not anchor.visible:
			continue
		var a = 1.24+2.0944*i+t*(0.017+0.003*i)
		var height = 49.0+25.0*i+3.0*sin(t*0.82+i)
		var center = Vector3(cos(a)*radius,world.water_y,sin(a)*radius)
		anchor.global_position = center
		model.position = Vector3.UP*height
		if i == 0:
			model.rotation = Vector3(0.47+0.16*sin(t),t,0.31)
		else:
			var dir = scene.player.global_position-model.global_position
			model.rotation = Vector3(-atan2(dir.y,Vector2(dir.x,dir.z).length()),atan2(dir.x,dir.z),-t*0.52 if i==1 else 0.12*sin(t))
			if i==2:
				model.scale.y = 1.0+0.067*sin(t*4.5)
		stream.scale = Vector3(1,height,1)
		stream.position.y = height*0.5
		for j in 12:
			var f = fposmod(t*(0.39-0.041*i)+j/12.0,1.0)
			var r = (2.7+0.83*i)*(1.0-0.49*f)+0.23*sin(f*PI*7.0-t*4.0)
			var p = center+Vector3(0.45*sin(t+11.0*f),f*height,0.45*cos(t+11.0*f))
			flow.set_instance_transform(j,Transform3D(Basis.IDENTITY.scaled(Vector3(r,1.0,r)),p))

func _process(dt: float) -> void:
	if not is_instance_valid(scene) or not is_instance_valid(drops) or not is_instance_valid(world):
		return
	frame += 1
	clock_s = fposmod(clock_s+dt,TAU*240.0)
	if fuselage != null:
		_air()
		_particles(dt)
	weather.tick(world.helpers)
	_cup()
	_sky()

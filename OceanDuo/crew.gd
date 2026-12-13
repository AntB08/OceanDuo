extends Node3D
# Cosmetic layer for a duo world. We consume the finished poses, without
# spawning controllers or changing generator IDs, population or yield.
const STOCK = {0:"crab",1:"pelican",2:"camel",5:"whale"}
const FILES = {0:"burger",1:"pigeon",2:"banana",5:"duck"}
const RU = {0:"Бургермобиль",1:"Голубь-курьер",2:"Диско-банан",5:"Мегаутка"}
const EN = {0:"Burger Buggy",1:"Courier Pigeon",2:"Disco Banana",5:"Mega Duck"}
const BILL = {0:Vector2(0.69,0.026),1:Vector2(1.663,1.42),2:Vector2(3.095,2.926)}
var helpers
var models = {}
var batches = {}
var last_frame = -1
var last_count = [0,0,0]
var time = 0.0

func setup(h, hud, model_script) -> void:
	name = "OceanDuoCrew"
	helpers = h
	# Run after the game's shoreline update, including on the host alone.
	process_priority = maxi(100,h.process_priority+1)
	var folder = OS.get_executable_path().get_base_dir().path_join("OceanDuo")
	for tier in STOCK:
		if tier >= Game.GENS.size() or Game.GENS[tier]["id"] != STOCK[tier]:
			continue
		var reader = model_script.new()
		var parts = {}
		if reader._original(folder.path_join(FILES[tier]+".glb")):
			for section in reader.joints:
				parts[section] = reader.joints[section].mesh
		reader.free()
		if not parts.has("Body") or (tier in [1,2] and not parts.has("Head")):
			continue
		if tier == 2 and (not parts.has("ArmL") or not parts.has("ArmR")):
			continue
		models[tier] = parts
		var key = "g_"+STOCK[tier]
		for language in I18n.STR:
			I18n.STR[language][key] = RU[tier] if str(language).begins_with("ru") else EN[tier]
		if hud != null:
			var texture = _icon(tier)
			if texture != null:
				hud._icon_cache[key] = texture
				if tier < hud.gen_cards.size():
					var card = hud.gen_cards[tier]
					var title = card.get_meta("t")
					if title.text != I18n.t("locked") and title.text != "":
						title.text = I18n.t(key)
						hud._set_icon(card.get_meta("ic"),key,"")
	h.add_child(self)

# Only the original body instances and stock pelican glasses are hidden.
# Straws, hats, footsteps, ripples and the robot each have separate batches.
func _bind_shore(tier: int) -> bool:
	var original = helpers._mm_body[tier]
	if original.is_empty():
		return false
	var old = []
	for obj in helpers.get_children():
		if obj is MultiMeshInstance3D:
			if obj.multimesh in original or (tier == 1 and obj.multimesh == helpers._mm_pelican_glasses):
				old.append(obj)
	if old.size() < original.size():
		return false
	var layer = {}
	for section in models[tier]:
		var pool = MultiMesh.new()
		pool.transform_format = MultiMesh.TRANSFORM_3D
		pool.mesh = models[tier][section]
		pool.instance_count = int(Game.GENS[tier]["cap"])
		pool.visible_instance_count = 0
		var drawer = MultiMeshInstance3D.new()
		drawer.name = FILES[tier]+"_"+section
		drawer.multimesh = pool
		drawer.extra_cull_margin = 1.8
		add_child(drawer)
		layer[section] = pool
	batches[tier] = layer
	for obj in old:
		obj.hide()
	return true

func _process(dt: float) -> void:
	if not is_instance_valid(helpers) or helpers._vis.size() < 6:
		return
	var frame_id = helpers._frame
	if frame_id == last_frame:
		return
	last_frame = frame_id
	time = fposmod(time+dt,TAU*100.0)
	if helpers._vis.size() > 9 and Game.GENS[9]["id"] == "sun":
		for star in helpers._vis[9]:
			_sun(star)
	for tier in models:
		var units = helpers._vis[tier]
		if tier == 5:
			for swimmer in units:
				_duck(swimmer)
			continue
		if not batches.has(tier):
			if units.is_empty() or not _bind_shore(tier):
				continue
		var layer = batches[tier]
		var count = mini(units.size(),layer.Body.instance_count)
		var changed = last_count[tier] != count
		if changed:
			for pool in layer.values():
				pool.visible_instance_count = count
			last_count[tier] = count
		for k in count:
			var unit = units[k]
			var fresh = not unit.has_meta("ocean_duo_skin")
			if fresh:
				unit.set_meta("ocean_duo_skin",true)
				unit.set_meta("mouth",BILL[tier])
			# Preserve the stock distance-based update cadence for crowds.
			if not fresh and not changed and int(unit.get_meta("sf",-1)) != frame_id:
				continue
			var pose = unit.get_meta("shore_pose")
			var xf = pose.body if pose.sent else unit.transform
			layer.Body.set_instance_transform(k,xf)
			if tier == 0:
				continue
			var anim = unit.get_meta("anim")
			layer.Head.set_instance_transform(k,xf*anim.head_xf)
			if tier == 2:
				var beat = sin(time*6.0+float(k)*1.67)
				layer.ArmL.set_instance_transform(k,xf*_wave(-1.0,beat))
				layer.ArmR.set_instance_transform(k,xf*_wave(1.0,-beat))

func _wave(side: float, beat: float) -> Transform3D:
	var pivot = Vector3(2.048,2.204,side*0.411)
	var bend = Basis(Vector3.BACK,beat*0.72)*Basis(Vector3.RIGHT,side*(0.14-0.21*beat))
	return Transform3D(bend,pivot-bend*pivot)

func _duck(unit) -> void:
	if not unit.has_meta("ocean_duo_skin"):
		var hat = unit.get_meta("hat_node") if unit.has_meta("hat_node") else null
		for part in unit.get_children():
			if part is MeshInstance3D and part != hat:
				part.hide()
		var duck = MeshInstance3D.new()
		duck.name = "OceanDuoDuck"
		duck.mesh = models[5].Body
		unit.add_child(duck)
		unit.set_meta("ocean_duo_skin",true)
	if unit.has_meta("hat_node"):
		var hat_node = unit.get_meta("hat_node")
		if is_instance_valid(hat_node) and not hat_node.has_meta("ocean_duo_fit"):
			hat_node.position = Vector3(5.15,10.38,0)
			hat_node.scale = Vector3.ONE*5.2
			hat_node.set_meta("ocean_duo_fit",true)

func _icon(tier: int) -> Texture2D:
	var art = '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 64 64">'
	art += ICONS[tier] + "</svg>"
	var img = Image.new()
	if img.load_svg_from_string(art) != OK:
		return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

const ICONS = {
	0:'<g stroke="#24233c" stroke-width="3" stroke-linejoin="round"><path fill="#f88528" d="M5 32C5 4 58 4 59 32L56 46Q32 54 8 46Z"/><path fill="#723034" d="M5 31h54v10H5z"/><path fill="#87d641" d="M4 28h56v7l-10-2-9 4-9-4-10 4-9-4-9 2z"/><circle cx="16" cy="48" r="9" fill="#43506e"/><circle cx="48" cy="48" r="9" fill="#43506e"/><circle cx="22" cy="20" r="6" fill="white"/><circle cx="42" cy="20" r="6" fill="white"/></g><g fill="#24233c"><circle cx="23" cy="21" r="3"/><circle cx="43" cy="21" r="3"/></g><g fill="#ffefbe"><circle cx="16" cy="48" r="4"/><circle cx="48" cy="48" r="4"/></g>',
	1:'<g stroke="#202643" stroke-width="3" stroke-linejoin="round"><path fill="#ffc451" d="M44 16l18 8-17 3z"/><path fill="#778caa" d="M4 41l18-6q6-5 5-15C26 1 54 0 52 21l-1 16Q48 57 23 54z"/><path fill="#33bfad" d="M26 27Q37 35 51 24v11Q40 44 24 34z"/><path fill="#ff9e28" d="M5 26h26v24H5z"/><path fill="#fff2d6" d="M8 32h20v13H8z"/><path fill="none" stroke="#f37328" stroke-width="2" d="M9 33l9 7 9-7"/><circle cx="42" cy="17" r="5" fill="#ff9d39"/></g><circle cx="43" cy="17" r="2.6" fill="#171831"/><path fill="none" stroke="#f3673b" stroke-width="4" d="M31 54v5h6m3-7v6h6"/>',
	2:'<g stroke="#222140" stroke-width="3.3" stroke-linejoin="round"><path fill="#ffda27" d="M4 45Q31 44 31 16l-3-7 10-4 5 9Q56 42 27 54 9 59 4 45Z"/><path fill="none" stroke="#58258e" stroke-width="5" d="M22 30C19 3 55 2 56 26"/><rect x="17" y="21" width="11" height="17" rx="5" fill="#d95bfc"/><rect x="49" y="21" width="11" height="17" rx="5" fill="#d95bfc"/><path d="M33 24v5m9-5v5m-10 4q5 7 10 0" fill="none"/></g><path fill="#25dec7" d="M10 6l3 6 6 3-6 2-3 7-2-7-7-2 7-3z"/>',
	5:'<g stroke="#252141" stroke-width="3" stroke-linejoin="round"><path fill="#ffce1c" d="M4 32q10 6 21 3C10 10 43-6 52 16q5 10-1 19 9 20-18 20Q7 56 4 32Z"/><path fill="#ff7638" d="M43 27l18-2q2 15-17 8Z"/><path fill="#ff457a" d="M36 17C26 6 17 20 35 29c13-9 10-18 1-12Zm14-2q-6-4-6 3l6 8q12-12 0-11Z"/><path stroke="#b17421" fill="#ffef72" d="M13 38q7 12 20 5Z"/><path stroke="#068790" stroke-width="5" d="M5 56Q32 65 58 54" fill="none"/></g>'
}

# Draw directly on the golden disc, preserving the original halo and rays.
const GRIN = """<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="8 -2 340 340">
<g stroke="#100f15" stroke-linejoin="round" stroke-linecap="round">
<path fill="#fffbed" stroke-width="8" d="M47 73C64 52 106 44 149 40C189 36 228 40 256 39C282 37 293 66 302 86C310 103 333 109 338 132C344 158 325 172 313 181C305 191 306 210 284 226C260 244 230 252 201 270C182 282 169 280 151 286C119 297 62 304 38 285C27 278 36 245 37 215C39 188 38 170 27 154C13 134 20 117 35 103C43 95 47 86 47 73Z"/>
<g fill="none">
<path stroke-width="2.6" d="M81 63Q84 54 100 56Q127 61 165 56C201 50 231 55 263 86M103 50C165 61 209 17 272 78"/>
<path stroke-width="3.1" d="M78 88Q84 64 131 73M127 79Q134 86 131 97M174 87Q172 78 179 72M182 67Q232 63 250 89"/>
<path stroke-width="3" d="M49 159C23 153 23 126 43 114Q57 103 75 107M40 143Q34 130 50 118M256 104L269 107L265 110M273 108C309 95 340 132 312 163M304 169Q333 151 316 120"/>
</g>
<path fill="#100f15" stroke="none" d="M78 109C82 87 121 96 133 109C137 106 151 106 146 113L135 120L135 136Q114 151 101 157L86 160Q106 149 128 133L128 120C113 111 92 114 78 109Z"/>
<path fill="#fffbed" stroke="none" d="M88 105Q94 100 107 104L106 106Z"/>
<path fill="#100f15" stroke="none" d="M169 115C165 104 184 90 207 88C232 84 247 97 251 108C253 116 242 113 235 112C218 107 197 112 180 121Z"/>
<path fill="#fffbed" stroke="none" d="M179 109Q185 98 203 95L206 103Q192 105 182 113ZM230 101Q240 101 242 106L232 105Z"/>
<path fill="none" stroke-width="6" d="M114 147L134 168L141 164M156 155Q166 152 176 157M175 142Q199 138 188 160L184 160"/>
<path fill="none" stroke-width="2.5" d="M198 140C195 151 210 142 221 147M96 155L111 151"/>
<path fill="#100f15" stroke="none" d="M46 133C50 114 80 119 89 132Q94 131 100 127C97 135 91 140 77 139C70 125 55 129 46 133ZM212 113C233 135 268 121 278 116C300 105 320 129 306 151C303 124 287 119 278 123C249 136 218 138 212 113Z"/>
<path fill="#100f15" stroke-width="3.4" d="M64 140Q67 137 69 151C74 167 105 178 140 176C190 173 244 153 278 134Q277 122 281 124C283 136 293 141 301 149L289 147C267 188 229 221 188 234C160 243 83 242 66 230C50 218 51 174 59 157Z"/>
<g fill="#fffbed" stroke="none">
<path d="M65 157L70 164L66 180L62 174ZM77 168L93 176L88 191Q76 187 75 182ZM99 177L124 181L122 194Q106 194 95 191ZM130 182L151 181L152 194L128 194ZM157 181Q177 179 193 174L196 189Q180 194 159 194ZM200 172Q225 166 245 157L239 173Q227 181 204 187ZM252 154L281 141Q281 156 249 169Z"/>
<path d="M61 194L69 218L65 215ZM70 207L77 211L84 228L77 226ZM84 212L96 214L104 232L94 230ZM103 215L123 215L128 234L111 233ZM130 215L157 213L160 233L135 234ZM164 212L198 204L205 224Q190 230 168 232ZM205 202L236 189L244 201Q229 214 213 220ZM245 184L266 171L252 195Z"/>
</g>
<g fill="none">
<path stroke-width="3" d="M54 241Q52 264 96 268C173 276 213 251 266 224M70 244Q85 260 121 258C169 259 202 250 240 226M93 242C110 251 142 245 160 249"/>
<path stroke-width="2" d="M213 248Q253 229 278 207M42 117Q59 103 77 109M249 112L258 115"/>
</g>
</g></svg>"""

var face_mesh: ArrayMesh
var sun_ready = false

func _make_face() -> void:
	sun_ready = true
	var img = Image.new()
	var path = OS.get_executable_path().get_base_dir().path_join("OceanDuo/skins/sun.png")
	var loaded = false
	if FileAccess.file_exists(path):
		loaded = img.load(path) == OK and not img.is_empty()
	if not loaded and img.load_svg_from_string(GRIN) != OK:
		return
	img.generate_mipmaps()
	var mat = StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.disable_fog = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.53
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var xyz = PackedVector3Array()
	var tex = PackedVector2Array()
	var idx = PackedInt32Array()
	# Conform the decal to a sphere of radius 26, with a small depth bias.
	for row in 25:
		for col in 25:
			var uv = Vector2(col,row)/24.0
			var x = (0.5-uv.x)*46.0
			var y = (0.5-uv.y)*46.0
			xyz.append(Vector3(x,y,-sqrt(maxf(1.0,26.6*26.6-x*x-y*y))))
			tex.append(uv)
			if row < 24 and col < 24:
				var k = row*25+col
				idx.append_array(PackedInt32Array([k,k+1,k+26,k,k+26,k+25]))
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = xyz
	arrays[Mesh.ARRAY_TEX_UV] = tex
	arrays[Mesh.ARRAY_INDEX] = idx
	face_mesh = ArrayMesh.new()
	face_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	face_mesh.surface_set_material(0,mat)

func _sun(unit) -> void:
	if unit.has_meta("ocean_duo_face") or not unit.has_meta("rays"):
		return
	if not sun_ready:
		_make_face()
	if face_mesh == null:
		return
	for part in unit.get_children():
		if part.get_class() != "Node3D" or part == unit.get_meta("rays") or part.get_child_count() < 7:
			continue
		var lens = part.get_child(0)
		if lens is MeshInstance3D and lens.position.z < -20:
			var smile = MeshInstance3D.new()
			smile.name = "OceanDuoGrin"
			smile.mesh = face_mesh
			smile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			unit.add_child(smile)
			part.hide()
			unit.set_meta("ocean_duo_face",true)
			return

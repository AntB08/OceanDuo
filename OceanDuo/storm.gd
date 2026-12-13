extends RefCounted

# A single shared array mesh for each effect. UV is the local strip grid.
# UV2 holds the strip type and number. Deformation happens on the GPU.
const FLOW = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float phase = 0.0;
varying vec4 tint;

float hashv(float n) {
	return fract(sin(n*43.157+11.7)*4375.235);
}

vec2 spin(float a) { return vec2(cos(a),sin(a)); }

vec2 bend(float h,float t) {
	return sin(h*3.14159265)*(vec2(sin(h*6.4+t*0.86),cos(h*5.7-t*1.1))*2.35
		+vec2(cos(h*12.3-t),sin(h*10.0+t))*0.72);
}

float waist(float h) {
	return 1.87 + 2.45*h + 8.6*h*h*h + 1.32*exp(-h*19.0);
}

void vertex() {
	float t = TIME + phase;
	float u = UV.x;
	float h = UV.y;
	float kind = UV2.x;
	float n = UV2.y;
	float seed = hashv(n);
	float a = 0.0;
	float r = 0.0;
	float life = 1.0;
	vec3 col = vec3(1.0);
	vec2 center = vec2(0.0);
	if (kind < 0.5) {
		// Twisting water column, wider at the cloud base.
		a = u*6.2831853;
		r = waist(h)*(1.0+0.045*sin(a*4.0-16.0*h+t*3.7)+0.026*sin(a*7.0+8.0*h-t*2.7));
		center = bend(h,t);
		col = mix(vec3(0.018,0.42,0.76),vec3(0.33,0.18,0.78),h*h);
		life = 0.77;
	} else if (kind < 1.5) {
		// Coiling foam spirals, tapering at their edges.
		a = n*1.04719755+t*(1.9+0.08*seed)-h*14.4+0.21*sin(h*10.0-t*2.0+n);
		a += (u-0.5)*(0.18+0.36*seed)*(0.76+0.24*sin(h*24.0+n+t*2.0));
		r = waist(h)*(1.09+0.16*seed)+0.2*sin(17.0*h+n-t*3.0);
		center = bend(h,t);
		col = mix(vec3(0.14,0.95,1.35),vec3(1.32,1.56,1.58),seed);
		life = 0.81*(0.6+0.4*sin(13.0*h-4.1*t+n));
	} else if (kind < 2.5) {
		// Flecks of spray with a helical ascent.
		float f = fract(t*(0.17+seed*0.21)+n*0.618);
		h = f+(UV.y-0.5)*(0.012+0.048*seed);
		a = n*2.4+t*4.8-9.3*h+(u-0.5)*(0.044+0.105*seed);
		r = waist(h)*(1.28+0.39*hashv(n+1.9))+0.6;
		center = bend(h,t);
		col = mix(vec3(0.24,0.91,1.4),vec3(1.76,1.96,2.1),seed);
		life = min(1.0,sin(3.14159*f)*3.0);
	} else if (kind < 3.5) {
		// Wide arms of foam converge at the waterline.
		a = n*0.8975979+t*1.68-5.0*UV.y+(u-0.5)*(0.41-0.24*UV.y);
		r = 2.25+UV.y*12.0+sin(UV.y*10.0+t*2.0+n)*0.63;
		h = 0.003+0.011*(1.0-UV.y)+0.002*sin(6.0*a+t*3.0);
		col = vec3(0.63,1.4,1.66);
		life = 0.89*(1.0-UV.y*UV.y);
	} else if (kind < 4.5) {
		// A short blue-white discharge travels inside a single column.
		float beat = (t+n*3.3)/6.6;
		float flash = 1.0-smoothstep(0.0,0.067,abs(fract(beat)-0.5));
		float jag = hashv(floor(h*52.0+0.5)+53.0*floor(beat));
		a = 3.14*n+floor(beat)*1.3+0.23*sin(12.0*h)+0.37*(jag-0.5);
		r = waist(h)*1.29+(jag-0.5)*0.94;
		a += (u-0.5)*0.61/r;
		center = bend(h,t);
		col = vec3(1.75,2.38,3.8);
		life = flash;
	} else if (kind < 5.5) {
		// Vortices under the rotating cloud crown.
		a = n*1.570796+t*1.21+UV.y*4.38;
		r = 10.1+9.4*UV.y+(u-0.5)*1.31;
		h = 0.896+0.106*UV.y+0.017*sin(a*2.0+t);
		col = vec3(0.61,0.76,1.5);
		life = 0.72*sin(3.14159*UV.y);
	} else if (kind < 6.5) {
		// Hot infalling arcs around the original gravitational lens.
		float v = UV.y;
		a = t*(1.02+0.58*seed)+n*2.49+v*(2.5+seed*3.1);
		r = 19.2+seed*20.8+8.5*v+(u-0.5)*(1.0+3.1*seed);
		h = 0.65+0.89*sin(a*3.0+seed)+seed*0.44;
		col = mix(vec3(2.0,1.51,0.62),vec3(0.65,0.15,1.7),seed);
		life = sin(3.14159*v)*0.93;
	} else {
		// Rising hoops in the saucer's beam.
		float f = fract(n/7.0+t*0.244);
		h = f-0.5+(UV.y-0.5)*0.014;
		r = 3.31-2.36*f;
		a = u*6.2831853;
		col = mix(vec3(0.31,1.58,0.87),vec3(0.58,1.25,1.85),f);
		life = sin(3.14159*f)*0.96;
	}
	vec2 p = center+spin(a)*r;
	VERTEX = vec3(p.x,h,p.y);
	tint = vec4(col,life);
}

void fragment() {
	float t = TIME+phase;
	vec3 c = tint.rgb;
	float opacity = tint.a;
	if (UV2.x < 0.5) {
		float angle = UV.x*6.2831853 - t*1.93 + 14.4*UV.y;
		float f = sin(angle*6.0+sin(angle*3.0+UV.y*7.0-t))*0.5+0.5;
		float thread = pow(max(0.0,0.5+0.5*cos(angle*15.0+1.63*f)),6.0);
		c = mix(c*0.56,c*1.35,f)+vec3(0.25,0.63,0.71)*thread;
		c += vec3(0.43,0.59,0.68)*exp(-UV.y*12.0);
	} else {
		float side = UV2.x > 6.5 ? UV.y : UV.x;
		opacity *= 0.24+0.76*smoothstep(0.0,0.29,min(side,1.0-side));
	}
	ALBEDO = c;
	ALPHA = clamp(opacity,0.0,1.0);
}
"""
var shader
var meshes = {}
var grid = []

func _sheet(kind: int, count: int, nx: int, ny: int) -> void:
	for strand in count:
		var base = grid[0].size()
		for y in range(ny+1):
			for x in range(nx+1):
				var uv = Vector2(float(x)/nx,float(y)/ny)
				grid[0].append(Vector3(uv.x,uv.y,0))
				grid[1].append(uv)
				grid[2].append(Vector2(kind,strand))
				if x < nx and y < ny:
					var v = base+y*(nx+1)+x
					grid[3].append_array(PackedInt32Array([v,v+nx+1,v+1,v+1,v+nx+1,v+nx+2]))

func _geometry(tier: int) -> ArrayMesh:
	if meshes.has(tier):
		return meshes[tier]
	grid = [PackedVector3Array(),PackedVector2Array(),PackedVector2Array(),PackedInt32Array()]
	if tier == 8:
		_sheet(0,1,36,52)
		_sheet(1,6,2,68)
		_sheet(2,54,1,4)
		_sheet(3,7,2,31)
		_sheet(4,2,1,52)
		_sheet(5,4,2,32)
	elif tier == 10:
		_sheet(6,23,2,54)
	else:
		_sheet(7,7,40,2)
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = grid[0]
	arrays[Mesh.ARRAY_TEX_UV] = grid[1]
	arrays[Mesh.ARRAY_TEX_UV2] = grid[2]
	arrays[Mesh.ARRAY_INDEX] = grid[3]
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	grid = []
	mesh.custom_aabb = AABB(Vector3(-24,-0.1,-24),Vector3(48,1.3,48))
	if tier == 10:
		mesh.custom_aabb = AABB(Vector3(-56,-6,-56),Vector3(112,12,112))
	elif tier == 11:
		mesh.custom_aabb = AABB(Vector3(-5,-0.6,-5),Vector3(10,1.2,10))
	meshes[tier] = mesh
	return mesh

func _spawn(unit, tier: int, k: int):
	if shader == null:
		shader = Shader.new()
		shader.code = FLOW
	var mat = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("phase",float(k)*1.815)
	mat.render_priority = 2
	var node = MeshInstance3D.new()
	node.mesh = _geometry(tier)
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.name = "OceanDuoFlow"
	unit.add_child(node)
	if tier == 8:
		for ring in unit.get_meta("rings"):
			ring.hide()
		unit.get_meta("veil").hide()
	elif tier == 10:
		node.rotation.x = 0.55
	else:
		node.top_level = true
	unit.set_meta("duo_flow",node)
	return node

func tick(h) -> void:
	if not is_instance_valid(h) or h._vis.size() < 12:
		return
	for tier in [8,10,11]:
		var units = h._vis[tier]
		for k in units.size():
			var unit = units[k]
			if tier == 8 and not (unit.has_meta("cone") and unit.has_meta("veil") and unit.has_meta("rings")):
				continue
			if tier == 10 and not unit.has_meta("disks"):
				continue
			if tier == 11 and not unit.has_meta("col"):
				continue
			var node = unit.get_meta("duo_flow") if unit.has_meta("duo_flow") else _spawn(unit,tier,k)
			if tier == 8:
				var core = unit.get_meta("cone")
				var top = maxf(0.01,core.scale.y)
				node.scale.y = top
				core.scale = Vector3(0.54,top,0.54)
			elif tier == 11:
				var beam = unit.get_meta("col")
				if is_instance_valid(beam):
					node.visible = beam.visible and unit.visible
					node.global_transform = beam.global_transform

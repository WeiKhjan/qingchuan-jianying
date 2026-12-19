class_name Kit
extends RefCounted
## Materials and mesh-building helpers for the town.
## Geometry is merged per material (Batch) to keep draw calls low on phones.

const PH := "res://assets/polyhaven/"

# key: [poly haven texture id or "", metres per texture repeat, tint, roughness override]
const MATS := {
	"floor": ["cobblestone_large_01", 3.2, Color(0.92, 0.9, 0.88), -1.0],
	"plaster": ["beige_wall_001", 2.6, Color(1.0, 0.98, 0.94), -1.0],
	"plaster_old": ["damaged_plaster", 2.8, Color(0.98, 0.95, 0.9), -1.0],
	"wood": ["dark_wood", 1.6, Color(0.55, 0.42, 0.33), -1.0],
	"wood_old": ["weathered_brown_planks", 2.0, Color(0.6, 0.5, 0.42), -1.0],
	"planks": ["dark_planks", 2.0, Color(0.7, 0.6, 0.52), -1.0],
	"roof": ["grey_roof_tiles", 1.4, Color(0.62, 0.62, 0.64), -1.0],
	"stone": ["stone_wall", 2.4, Color(0.85, 0.85, 0.85), -1.0],
	"stone_blocks": ["medieval_blocks_02", 2.0, Color(0.8, 0.8, 0.78), -1.0],
	"bark": ["sakura_bark", 1.2, Color(0.75, 0.68, 0.66), -1.0],
	"ground": ["forrest_ground_01", 3.0, Color(0.6, 0.76, 0.48), -1.0],
	"hills": ["", 1.0, Color(0.14, 0.25, 0.12), 1.0],
	"hills_far": ["", 1.0, Color(0.24, 0.34, 0.36), 1.0],
	"lacquer": ["", 1.0, Color(0.55, 0.06, 0.04), 0.32],
	"gold": ["", 1.0, Color(0.78, 0.6, 0.25), 0.35],
	"iron": ["", 1.0, Color(0.12, 0.12, 0.13), 0.45],
	"paper": ["", 1.0, Color(1.0, 0.82, 0.55), 0.8],
	"porcelain": ["", 1.0, Color("ffecd2"), 0.29],
	"lotus": ["", 1.0, Color("f578a8"), 0.46],
	"gourd": ["", 1.0, Color("eba63b"), 0.33],
	"paper_red": ["", 1.0, Color(0.95, 0.25, 0.12), 0.8],
	"cloth": ["", 1.0, Color(0.86, 0.8, 0.66), 0.95],
	"cloth_yellow": ["", 1.0, Color(0.84, 0.64, 0.25), 0.95],
	"cloth_blue": ["", 1.0, Color(0.2, 0.26, 0.38), 0.95],
	"bamboo": ["", 1.0, Color(0.56, 0.58, 0.3), 0.55],
	"dark": ["", 1.0, Color(0.05, 0.045, 0.04), 0.9],
	"indigo": ["", 1.0, Color("162c46"), 0.69],
	"edge": ["", 1.0, Color("d2e6ee"), 0.16],
	"steel": ["", 1.0, Color(0.75, 0.76, 0.78), 0.22],
	# The wild areas: tinted earth, water, rock and plants.
	"g_bamboo": ["forrest_ground_01", 3.0, Color(0.5, 0.7, 0.36), -1.0],
	"g_mountain": ["forrest_ground_01", 3.0, Color(0.62, 0.68, 0.52), -1.0],
	"g_marsh": ["forrest_ground_01", 3.0, Color(0.32, 0.37, 0.27), -1.0],
	"g_valley": ["forrest_ground_01", 3.0, Color(0.46, 0.44, 0.5), -1.0],
	"g_dock": ["forrest_ground_01", 3.0, Color(0.56, 0.68, 0.42), -1.0],
	"g_temple": ["forrest_ground_01", 3.0, Color(0.62, 0.66, 0.5), -1.0],
	"g_firefly": ["forrest_ground_01", 3.0, Color(0.22, 0.34, 0.27), -1.0],
	"g_huashan": ["forrest_ground_01", 3.0, Color(0.6, 0.62, 0.58), -1.0],
	"g_beggar": ["forrest_ground_01", 3.0, Color(0.6, 0.58, 0.4), -1.0],
	"g_tang": ["forrest_ground_01", 3.0, Color(0.36, 0.48, 0.34), -1.0],
	"g_kunlun": ["forrest_ground_01", 3.0, Color(1.5, 1.55, 1.65), 0.7],
	"snow": ["", 1.0, Color(0.93, 0.95, 0.98), 0.8],
	"snow_pine": ["", 1.0, Color(0.72, 0.8, 0.82), 0.9],
	"ice": ["", 1.0, Color(0.66, 0.84, 0.95), 0.15],
	"dirt": ["forrest_ground_01", 2.2, Color(0.95, 0.82, 0.6), -1.0],
	"dirt_dark": ["forrest_ground_01", 2.2, Color(0.42, 0.42, 0.36), -1.0],
	"rock": ["stone_wall", 2.0, Color(0.62, 0.62, 0.64), -1.0],
	"rock_dark": ["stone_wall", 2.0, Color(0.32, 0.32, 0.36), -1.0],
	"valley_slate": ["damaged_plaster", 3.0, Color(0.41, 0.47, 0.56), 0.74],
	"stele": ["stone_wall", 2.4, Color(0.6, 0.58, 0.68), -1.0],
	"water": ["", 1.0, Color(0.08, 0.2, 0.25), 0.04],
	"water_dark": ["", 1.0, Color(0.05, 0.1, 0.12), 0.04],
	"pine": ["", 1.0, Color(0.1, 0.24, 0.15), 0.9],
	"teal": ["", 1.0, Color(0.1, 0.27, 0.25), 0.9],
	"autumn": ["", 1.0, Color(0.75, 0.33, 0.14), 0.9],
	"deadwood": ["", 1.0, Color(0.2, 0.17, 0.19), 0.95],
	"grove": ["", 1.0, Color(0.12, 0.32, 0.18), 0.73],
	"bamboo_g": ["", 1.0, Color(0.36, 0.55, 0.25), 0.5],
	"reed": ["", 1.0, Color(0.62, 0.6, 0.36), 0.9],
	"tent": ["", 1.0, Color(0.52, 0.4, 0.27), 0.95],
	"flag_red": ["", 1.0, Color(0.68, 0.16, 0.13), 0.95],
	"flag_blue": ["", 1.0, Color(0.14, 0.31, 0.48), 0.95],
	"bronze": ["", 1.0, Color(0.72, 0.54, 0.23), 0.4],
	"statue": ["stone_wall", 2.0, Color(0.8, 0.79, 0.76), -1.0],
	"glow_fire": ["", 1.0, Color(1.0, 0.5, 0.16), 1.0],
	"glow_purple": ["", 1.0, Color(0.75, 0.3, 1.0), 1.0],
	"glow_blue": ["", 1.0, Color(0.62, 0.95, 1.0), 1.0],
	"glow_warm": ["", 1.0, Color(1.0, 0.72, 0.38), 1.0],
	"glow_cyan": ["", 1.0, Color(0.5, 0.9, 1.0), 1.0],
	"glow_green": ["", 1.0, Color(0.62, 1.0, 0.75), 1.0],
}

static var _cache := {}

static func has_tex(id: String) -> bool:
	return ResourceLoader.exists(PH + "textures/" + id + "/diff.jpg")

static func tile(key: String) -> float:
	return MATS[key][1] if MATS.has(key) else 1.0

static func mat(key: String) -> Material:
	var cache_key := key
	if key in ["water", "water_dark"] and Q.level == 0:
		cache_key += "_still"
	if _cache.has(cache_key):
		return _cache[cache_key]
	var m: BaseMaterial3D
	var d: Array = MATS.get(key, ["", 1.0, Color.MAGENTA, 0.8])
	if key in ["water", "water_dark"] and Q.level > 0:
		var water := ShaderMaterial.new()
		water.shader = preload("res://shaders/water.gdshader")
		water.set_shader_parameter("deep", d[2])
		water.set_shader_parameter("jade", Color("458d91") if key == "water" else Color("245053"))
		water.set_shader_parameter("strength", 1.0 if key == "water" else 0.5)
		_cache[key] = water
		return water
	var id: String = d[0]
	if id != "" and has_tex(id):
		var o := ORMMaterial3D.new()
		o.albedo_texture = load(PH + "textures/" + id + "/diff.jpg")
		o.normal_enabled = true
		o.normal_texture = load(PH + "textures/" + id + "/nor.jpg")
		o.normal_scale = 0.55 if key == "floor" else 0.82 if key in ["ground","dirt","g_bamboo"] else 1.0
		o.orm_texture = load(PH + "textures/" + id + "/arm.jpg")
		o.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m = o
	else:
		m = StandardMaterial3D.new()
		m.roughness = 0.8
	m.albedo_color = d[2]
	if d[3] >= 0.0:
		m.roughness = d[3]
	match key:
		"lacquer":
			m.clearcoat_enabled = true
			m.clearcoat = 0.6
		"gold", "steel":
			m.metallic = 1.0
		"edge":
			m.metallic = 0.65
			m.rim_enabled = true
			m.rim = 0.32
		"iron":
			m.metallic = 0.8
		"porcelain", "lotus":
			m.emission_enabled = true
			m.emission = d[2]
			m.emission_energy_multiplier = 0.22
		"paper", "paper_red":
			m.emission_enabled = true
			m.emission = Color(1.0, 0.62, 0.3) if key == "paper" else Color(1.0, 0.3, 0.12)
			m.emission_energy_multiplier = 0.54 if key == "paper_red" else 0.72
			m.backlight_enabled = true
			m.backlight = Color(1, 0.6, 0.3)
		"bronze":
			m.metallic = 0.8
		"water", "water_dark":
			m.metallic = 0.25
			m.metallic_specular = 0.8
		"glow_fire", "glow_purple", "glow_blue", "glow_warm", "glow_cyan", "glow_green":
			m.emission_enabled = true
			m.emission = d[2]
			m.emission_energy_multiplier = 2.6
		"cloth", "cloth_yellow", "cloth_blue", "tent", "flag_red", "flag_blue", "reed":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.backlight_enabled = true
			m.backlight = d[2] * 0.5
	_cache[cache_key] = m
	return m


## Collects quads per material and turns them into one ArrayMesh.
class Batch:
	var tools := {}   # key -> SurfaceTool
	var xf := Transform3D.IDENTITY   # applied to everything added

	func _st(key: String) -> SurfaceTool:
		if not tools.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[key] = st
		return tools[key]

	## Adds a quad; picks the winding so the face points along n.
	func quad(key: String, p: Array, n: Array, uv: Array) -> void:
		var st := _st(key)
		var w := [p[0], p[1], p[2], p[3]]
		var nn := [n[0], n[1], n[2], n[3]]
		for i in 4:
			w[i] = xf * w[i]
			nn[i] = (xf.basis * nn[i]).normalized()
		var avg: Vector3 = nn[0] + nn[1] + nn[2] + nn[3]
		var tris := [0, 2, 1, 0, 3, 2]
		if (w[2] - w[0]).cross(w[1] - w[0]).dot(avg) > 0.0:
			tris = [0, 1, 2, 0, 2, 3]
		for i in tris:
			st.set_normal(nn[i])
			st.set_uv(uv[i])
			st.add_vertex(w[i])

	## Axis-aligned (in local basis b) box with world-scaled UVs.
	func box(key: String, c: Vector3, s: Vector3, b := Basis.IDENTITY) -> void:
		var t := Kit.tile(key)
		var X := b.x.normalized() * s.x * 0.5
		var Y := b.y.normalized() * s.y * 0.5
		var Z := b.z.normalized() * s.z * 0.5
		# [normal axis, u axis, v axis]
		var faces := [[X, -Z, Y], [-X, Z, Y], [Z, X, Y], [-Z, -X, Y], [Y, X, -Z], [-Y, X, Z]]
		for f in faces:
			var nv: Vector3 = f[0]
			var u: Vector3 = f[1]
			var v: Vector3 = f[2]
			var cc: Vector3 = c + nv
			var pts := [cc - u - v, cc + u - v, cc + u + v, cc - u + v]
			var un := u.normalized()
			var vn := v.normalized()
			var uvs := []
			for q in pts:
				uvs.append(Vector2(q.dot(un), -q.dot(vn)) / t)
			var nn := nv.normalized()
			quad(key, pts, [nn, nn, nn, nn], uvs)

	## Surface of revolution around local Y at c; profile = [Vector2(radius, y)].
	func lathe(key: String, c: Vector3, profile: Array, seg := 12, uv_scale := 1.0) -> void:
		var t := Kit.tile(key) * uv_scale
		var lens := [0.0]
		for j in range(1, profile.size()):
			lens.append(lens[j - 1] + (profile[j] - profile[j - 1]).length())
		for j in profile.size() - 1:
			var a: Vector2 = profile[j]
			var bb: Vector2 = profile[j + 1]
			var d := bb - a
			var n2 := Vector2(d.y, -d.x).normalized()   # outward in (r, y)
			for i in seg:
				var a0 := TAU * i / seg
				var a1 := TAU * (i + 1) / seg
				var dir0 := Vector3(cos(a0), 0, sin(a0))
				var dir1 := Vector3(cos(a1), 0, sin(a1))
				var p := [c + dir0 * a.x + Vector3.UP * a.y, c + dir1 * a.x + Vector3.UP * a.y,
					c + dir1 * bb.x + Vector3.UP * bb.y, c + dir0 * bb.x + Vector3.UP * bb.y]
				var n0 := (dir0 * n2.x + Vector3.UP * n2.y).normalized()
				var n1 := (dir1 * n2.x + Vector3.UP * n2.y).normalized()
				var circ := TAU * maxf(maxf(a.x, bb.x), 0.05)
				var uv := [Vector2(circ * i / seg, -lens[j]) / t, Vector2(circ * (i + 1) / seg, -lens[j]) / t,
					Vector2(circ * (i + 1) / seg, -lens[j + 1]) / t, Vector2(circ * i / seg, -lens[j + 1]) / t]
				quad(key, p, [n0, n1, n1, n0], uv)

	## Cylinder helper.
	func cyl(key: String, c: Vector3, r: float, h: float, seg := 10) -> void:
		lathe(key, c, [Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r, h), Vector2(0.0, h)], seg)

	func build() -> ArrayMesh:
		var mesh := ArrayMesh.new()
		for key in tools:
			var st: SurfaceTool = tools[key]
			st.generate_tangents()
			st.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, Kit.mat(key))
		return mesh

	func instance(parent: Node, name := "Batch") -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.name = name
		mi.mesh = build()
		parent.add_child(mi)
		return mi


static func solid(parent: Node, c: Vector3, s: Vector3, rot_y := 0.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = s
	cs.shape = sh
	sb.add_child(cs)
	sb.collision_layer = Game.L_WORLD
	sb.position = c
	sb.rotation.y = rot_y
	parent.add_child(sb)
	return sb

static func solid_cyl(parent: Node, c: Vector3, r: float, h: float) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = h
	cs.shape = sh
	cs.position.y = h * 0.5
	sb.add_child(cs)
	sb.collision_layer = Game.L_WORLD
	sb.position = c
	parent.add_child(sb)

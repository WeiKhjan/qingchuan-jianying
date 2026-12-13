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
	"paper_red": ["", 1.0, Color(0.95, 0.25, 0.12), 0.8],
	"cloth": ["", 1.0, Color(0.86, 0.8, 0.66), 0.95],
	"cloth_yellow": ["", 1.0, Color(0.84, 0.64, 0.25), 0.95],
	"cloth_blue": ["", 1.0, Color(0.2, 0.26, 0.38), 0.95],
	"bamboo": ["", 1.0, Color(0.56, 0.58, 0.3), 0.55],
	"dark": ["", 1.0, Color(0.05, 0.045, 0.04), 0.9],
	"steel": ["", 1.0, Color(0.75, 0.76, 0.78), 0.22],
}

static var _cache := {}

static func has_tex(id: String) -> bool:
	return ResourceLoader.exists(PH + "textures/" + id + "/diff.jpg")

static func tile(key: String) -> float:
	return MATS[key][1] if MATS.has(key) else 1.0

static func mat(key: String) -> Material:
	if _cache.has(key):
		return _cache[key]
	var m: BaseMaterial3D
	var d: Array = MATS.get(key, ["", 1.0, Color.MAGENTA, 0.8])
	var id: String = d[0]
	if id != "" and has_tex(id):
		var o := ORMMaterial3D.new()
		o.albedo_texture = load(PH + "textures/" + id + "/diff.jpg")
		o.normal_enabled = true
		o.normal_texture = load(PH + "textures/" + id + "/nor.jpg")
		o.normal_scale = 1.1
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
		"iron":
			m.metallic = 0.8
		"paper", "paper_red":
			m.emission_enabled = true
			m.emission = Color(1.0, 0.62, 0.3) if key == "paper" else Color(1.0, 0.3, 0.12)
			m.emission_energy_multiplier = 1.35
			m.backlight_enabled = true
			m.backlight = Color(1, 0.6, 0.3)
		"cloth", "cloth_yellow", "cloth_blue":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.backlight_enabled = true
			m.backlight = d[2] * 0.5
	_cache[key] = m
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

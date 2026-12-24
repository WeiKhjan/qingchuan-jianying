class_name Meadow
extends RefCounted
## Ground dressing for the wild areas, so the ground reads as a place and not
## a flat sheet:
## - wind-blown grass tufts, thick in clumps and thin between, lining paths
## - wild flowers in small drifts
## - ragged earth and pebbles along the edges of paths, so they sit in the ground
## - a few bare earth patches
## Grass and flowers are two MultiMeshes (two draw calls); edges and patches
## are merged into one batch.

const GRASS := preload("res://shaders/grass.gdshader")
# Average colour of the forest ground texture every wild area uses.
const GROUND_AVG := Color(0.569, 0.529, 0.365)

static var _tuft: ArrayMesh
static var _bloom: ArrayMesh

## Petal colours per area; an empty list means no flowers there.
const FLOWERS := {
	"mountain": [Color(0.96, 0.95, 0.9), Color(0.98, 0.84, 0.3), Color(0.86, 0.6, 0.85)],
	"bamboo": [Color(0.96, 0.95, 0.9), Color(0.98, 0.84, 0.3)],
	"marsh": [Color(0.92, 0.92, 0.8), Color(0.85, 0.82, 0.45)],
	"valley": [Color(0.75, 0.66, 0.95), Color(0.96, 0.95, 0.9)],
	"dock": [Color(0.98, 0.84, 0.3), Color(0.96, 0.95, 0.9), Color(0.95, 0.55, 0.5)],
	"temple": [Color(0.98, 0.8, 0.3), Color(0.96, 0.95, 0.9)],
	"firefly": [Color(0.7, 0.85, 1.0), Color(0.9, 0.95, 1.0)],
	"huashan": [Color(0.96, 0.95, 0.9), Color(0.86, 0.6, 0.85)],
	"beggar": [Color(0.98, 0.84, 0.3), Color(0.92, 0.6, 0.35)],
	"tang": [Color(0.95, 0.5, 0.6), Color(0.98, 0.84, 0.3), Color(0.96, 0.95, 0.9)],
}

## area: the wild area (for its rng, radius, roads and free test); key: its ground material.
static func dress(area: Node3D, key: String) -> void:
	if not Kit.MATS.has(key) or not key.begins_with("g_") or key == "g_kunlun":
		return
	var tint: Color = Kit.MATS[key][2]
	var look: Dictionary = Terrain.LOOKS.get(area.get("area_id"), {})
	if not look.is_empty():
		tint = (look["g"][0] as Color).lerp(look["g"][1], 0.45).lightened(0.12)
	var ground := Color(GROUND_AVG.r * tint.r, GROUND_AVG.g * tint.g, GROUND_AVG.b * tint.b)
	var rng: RandomNumberGenerator = area.rng
	var radius: float = area.radius
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.09
	_edges(area, key, rng)
	# Grass: far more on a PC than on a phone.
	var want := int([900, 1500, 2300][clampi(Q.level, 0, 2)] * (0.4 if Q.is_mobile else 1.0))
	var spots: Array = []
	var tries := 0
	while spots.size() < want and tries < want * 6:
		tries += 1
		var a := rng.randf_range(0, TAU)
		var d := sqrt(rng.randf()) * (radius + 6.0)
		var x := cos(a) * d
		var z := sin(a) * d
		var n := noise.get_noise_2d(x, z)
		if rng.randf() > smoothstep(-0.35, 0.45, n) * 0.9 + 0.08:
			continue   # clumps, with thin grass between
		if not area.call("_meadow_free", x, z, 0.15):
			continue
		spots.append(Vector3(x, n, z))
	# Line the paths: tufts tucked just outside each edge.
	for r in area.get("_roads"):
		var a3: Vector3 = r[0]
		var c3: Vector3 = r[1]
		var w: float = r[2]
		var dv := c3 - a3
		var L := dv.length()
		if L < 0.5:
			continue
		var side := Vector3(-dv.z, 0, dv.x) / L
		var step := 0.9 if not Q.is_mobile else 1.8
		var t := 0.0
		while t < L:
			for s in [-1.0, 1.0]:
				var p: Vector3 = a3 + dv * (t / L) + side * s * (w * 0.5 + rng.randf_range(0.2, 0.8))
				if area.call("_meadow_free", p.x, p.z, 0.0, true):
					spots.append(Vector3(p.x, 0.6, p.z))
			t += step * rng.randf_range(0.7, 1.3)
	if spots.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _tuft_mesh()
	mm.instance_count = spots.size()
	for i in spots.size():
		var p: Vector3 = spots[i]
		var s := lerpf(0.7, 1.25, clampf(p.y * 0.8 + 0.5, 0.0, 1.0)) * rng.randf_range(0.85, 1.15)
		var bs := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(s * 1.3, s * rng.randf_range(0.8, 1.15), s * 1.3))
		mm.set_instance_transform(i, Transform3D(bs, Vector3(p.x, 0.0, p.z)))
	var root := ground.lerp(Color(0.3, 0.38, 0.16), 0.2)
	var tip := ground.lightened(0.1).lerp(Color(0.5, 0.64, 0.3), 0.3)
	_add(area, mm, root, tip, "Grass", [])
	# Flowers in small drifts where the grass is thickest.
	var cols: Array = FLOWERS.get(area.get("area_id"), [])
	if cols.is_empty():
		return
	var fl: Array = []
	var fwant := int([90, 200, 340][clampi(Q.level, 0, 2)] * (0.4 if Q.is_mobile else 1.0))
	var drift := 0
	while fl.size() < fwant and drift < 200:
		drift += 1
		var c: Vector3 = spots[rng.randi() % spots.size()]
		if c.y < 0.15:
			continue
		for k in rng.randi_range(4, 9):
			var p := Vector3(c.x + rng.randf_range(-1.2, 1.2), 0, c.z + rng.randf_range(-1.2, 1.2))
			if area.call("_meadow_free", p.x, p.z, 0.2):
				fl.append([p])
	var fm := MultiMesh.new()
	fm.transform_format = MultiMesh.TRANSFORM_3D
	fm.mesh = _bloom_mesh()
	fm.instance_count = fl.size()
	for i in fl.size():
		var s := rng.randf_range(0.8, 1.25)
		fm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * s), fl[i][0]))
	_add(area, fm, root, tip, "Flowers", cols)

static func _add(area: Node3D, mm: MultiMesh, root: Color, tip: Color, nm: String, petals: Array) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = GRASS
	mat.render_priority = -3
	mat.set_shader_parameter("root_col", root)
	mat.set_shader_parameter("tip_col", tip)
	mat.set_shader_parameter("far", 30.0 if Q.is_mobile else 40.0)
	for i in petals.size():
		mat.set_shader_parameter(["petal_a", "petal_b", "petal_c"][mini(i, 2)], petals[i])
	if petals.size() == 2:
		mat.set_shader_parameter("petal_c", petals[0])
	var mi := MultiMeshInstance3D.new()
	mi.name = nm
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	area.add_child(mi)

## Ragged earth and pebbles along both edges of every path, and a few bare patches.
static func _edges(area: Node3D, key: String, rng: RandomNumberGenerator) -> void:
	var b := Kit.Batch.new()
	var blended: bool = area.splat()      # the painted ground already has soft edges and bare earth
	for r in area.get("_roads"):
		var a3: Vector3 = r[0]
		var c3: Vector3 = r[1]
		var w: float = r[2]
		var dv := c3 - a3
		var L := dv.length()
		if L < 0.5:
			continue
		var side := Vector3(-dv.z, 0, dv.x) / L
		var t := 0.0
		while t < L:
			for s in [-1.0, 1.0]:
				var p: Vector3 = a3 + dv * (t / L) + side * s * (w * 0.5 + rng.randf_range(-0.1, 0.25))
				var rr := rng.randf_range(0.3, 0.75)
				if not blended:
					b.lathe("dirt", Vector3(p.x, 0.012 + rng.randf() * 0.004, p.z), [Vector2(0.02, 0), Vector2(rr, 0)], 7)
				if rng.randf() < 0.45:
					var q: Vector3 = p + side * s * rng.randf_range(0.2, 0.7) + dv / L * rng.randf_range(-0.4, 0.4)
					_pebble(b, q, rng.randf_range(0.06, 0.17), rng)
			t += rng.randf_range(0.6, 1.1)
	# Bare earth patches: a few overlapping discs make one ragged blob.
	var radius: float = area.radius
	for i in 7:
		var a := rng.randf_range(0, TAU)
		var d := rng.randf_range(6.0, radius)
		var c := Vector3(cos(a) * d, 0, sin(a) * d)
		if not area.call("_meadow_free", c.x, c.z, 1.5):
			continue
		for k in (0 if blended else rng.randi_range(3, 5)):
			var o := c + Vector3(rng.randf_range(-1.4, 1.4), 0, rng.randf_range(-1.0, 1.0))
			b.lathe("dirt", Vector3(o.x, 0.008 + k * 0.002, o.z), [Vector2(0.02, 0), Vector2(rng.randf_range(0.8, 1.8), 0)], 9)
		for k in rng.randi_range(2, 4):
			_pebble(b, c + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.2, 1.2)), rng.randf_range(0.08, 0.2), rng)
	var mi := b.instance(area, "PathEdges")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _pebble(b: Kit.Batch, p: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	var old := b.xf
	b.xf = Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(1, rng.randf_range(0.45, 0.8), rng.randf_range(0.7, 1.0))), p)
	b.lathe("rock", Vector3(0, -0.15 * s, 0), [Vector2(0.02, 0), Vector2(0.9 * s, 0.1 * s), Vector2(1.0 * s, 0.5 * s), Vector2(0.6 * s, 0.95 * s), Vector2(0.02, 1.05 * s)], 5)
	b.xf = old

## Nine short curved blades fanning out from one root.
static func _tuft_mesh() -> ArrayMesh:
	if _tuft != null:
		return _tuft
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var ang := TAU * i / 9.0 + r.randf_range(-0.3, 0.3)
		var out := Vector3(cos(ang), 0, sin(ang))
		var base := out * r.randf_range(0.0, 0.08)
		var h := r.randf_range(0.13, 0.27)
		var lean := r.randf_range(0.5, 1.0)
		var w := r.randf_range(0.022, 0.032)
		var shade := r.randf()
		var side := out.cross(Vector3.UP).normalized()
		var pts: Array = []
		for k in 4:
			var f := k / 3.0
			pts.append(base + out * lean * h * f * f + Vector3(0, h * f, 0))
		for k in 3:
			var f0 := k / 3.0
			var f1 := (k + 1) / 3.0
			var w0 := w * (1.0 - f0 * 0.85)
			var w1 := w * (1.0 - f1 * 0.85)
			var p0: Vector3 = pts[k]
			var p1: Vector3 = pts[k + 1]
			var q := [[p0 - side * w0, f0], [p0 + side * w0, f0], [p1 + side * w1, f1], [p1 - side * w1, f1]]
			for j in [0, 1, 2, 0, 2, 3]:
				st.set_color(Color(q[j][1], shade, 0.0))
				st.set_normal(Vector3.UP)
				st.add_vertex(q[j][0])
	_tuft = st.commit()
	return _tuft

## A stem and a flat five-petal head.
static func _bloom_mesh() -> ArrayMesh:
	if _bloom != null:
		return _bloom
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := Vector3(0.02, 0.2, 0.0)
	var w := 0.012
	var q := [[Vector3(-w, 0, 0), 0.0], [Vector3(w, 0, 0), 0.0], [top + Vector3(w * 0.5, 0, 0), 1.0], [top - Vector3(w * 0.5, 0, 0), 1.0]]
	for j in [0, 1, 2, 0, 2, 3]:
		st.set_color(Color(q[j][1], 0.5, 0.0))
		st.set_normal(Vector3.UP)
		st.add_vertex(q[j][0])
	for k in 5:
		var a0 := TAU * k / 5.0
		var a1 := a0 + TAU / 10.0
		var a2 := a0 - TAU / 10.0
		for v in [top + Vector3(0, 0.01, 0), top + Vector3(cos(a2) * 0.055, 0.0, sin(a2) * 0.055), top + Vector3(cos(a0) * 0.085, 0.02, sin(a0) * 0.085),
				top + Vector3(0, 0.01, 0), top + Vector3(cos(a0) * 0.085, 0.02, sin(a0) * 0.085), top + Vector3(cos(a1) * 0.055, 0.0, sin(a1) * 0.055)]:
			st.set_color(Color(1.0, 1.0, 1.0))
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	_bloom = st.commit()
	return _bloom

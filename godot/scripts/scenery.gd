extends RefCounted
## Decorative meshes only. Each generator owns its seed, so a change to the
## amount of detail cannot move a spawn, a tree or a collision shape.

static func shore(b: Kit.Batch, center: Vector3, radius: float, key: String) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(center)
	var n := 32 if Q.fine_detail() else 20
	var phase := dice.randf_range(0.0, TAU)
	var edge := []
	for i in n:
		var a := TAU * i / n
		var r := radius * (0.91 + 0.054 * sin(3*a + phase) + 0.033 * sin(7*a))
		edge.append(Vector3(cos(a), 0, sin(a)) * r)
	for i in n:
		var v: Vector3 = edge[i]
		var w: Vector3 = edge[(i + 1) % n]
		var up := [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]
		var uv := [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]
		b._facet(key, center, center + v, center + w, 1.0)
		# Damp, low lip with a partially submerged edge.
		var lip := [center + v * 0.96 - Vector3.UP * 0.02, center + w * 0.96 - Vector3.UP * 0.02,
			center + w * 1.045 + Vector3.UP * 0.025, center + v * 1.045 + Vector3.UP * 0.025]
		b.quad("moss", lip, up, uv)
		b.quad("moss", [lip[3], lip[2], center+w*1.12-Vector3.UP*0.045, center+v*1.12-Vector3.UP*0.045], up, uv)
		if i % 4 != 0 or sin(i + phase) < -0.52:
			continue
		var start := center + v * 1.02
		b.crag("rock_dark", start-Vector3.UP*0.08, dice.randf_range(0.19, 0.42), 0.24, dice, 5, 2, 0.58)
		for j in (6 if Q.fine_detail() else 3):
			var base := start.lerp(center+w, dice.randf()) - Vector3.UP*0.035
			var tip := base + Vector3(dice.randf_range(-0.15, 0.15), dice.randf_range(0.28, 0.76), 0.07)
			b.rod("reed", base, tip, 0.019, 0.003, 3)

static func censer(b: Kit.Batch, p: Vector3) -> void:
	# A footed vessel, curled handles, concentric lips and a recessed ash bed.
	b.lathe("patina", p, [Vector2(0.83, 0.01), Vector2(0.85, 0.08), Vector2(0.54, 0.15),
		Vector2(0.45, 0.31), Vector2(0.82, 0.44), Vector2(0.98, 0.67), Vector2(0.98, 0.83),
		Vector2(0.85, 1.03), Vector2(0.87, 1.13), Vector2(1.0, 1.16), Vector2(1.01, 1.22),
		Vector2(0.82, 1.22), Vector2(0.79, 1.1)], 28)
	b.cyl("granite", p+Vector3.UP*1.065, 0.8, 0.05, 24)
	for hoop in [[0.085, 0.82], [0.68, 0.99], [0.814, 0.99], [1.19, 1.017]]:
		b.cyl("bronze", p+Vector3.UP*hoop[0], hoop[1], 0.026, 28)
	for i in 16:
		var a := TAU*i/16
		b.box("bronze", p+Vector3(sin(a)*0.984, 0.761, cos(a)*0.984), Vector3(0.061, 0.061, 0.021),
			Basis(Vector3.UP, a)*Basis(Vector3.BACK, PI/4))
	for side in [-1, 1]:
		var last := p+Vector3(0.91*side, 0.75, 0)
		for v in [Vector2(1.12, 0.84), Vector2(1.21, 1.25), Vector2(1.17, 1.42), Vector2(1.03, 1.45), Vector2(0.99, 1.33)]:
			var at := p+Vector3(v.x*side, v.y, 0)
			b.rod("patina", last, at, 0.058, 0.06, 8)
			last = at

static func incense(area: Node3D) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Incense"
	var sheet := QuadMesh.new()
	sheet.size = Vector2(1.6, 2.4)
	var smoke := ShaderMaterial.new()
	smoke.shader = preload("res://shaders/incense.gdshader")
	sheet.material = smoke
	mi.mesh = sheet
	mi.position = Vector3(0, 3.31, -6)
	mi.visibility_range_end = 27
	mi.visibility_range_end_margin = 3
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	area.add_child(mi)
	mi.visible = Q.level > 0

# Bound canvas strips. Model both the fall to the eaves and the sag between
# the uprights. Reuse the same edge for the hanging cloth and its runoff.
static func _canvas(x: float, f: float) -> Vector3:
	var sag := 0.15 * maxf(0.0, 1.0 - x*x / 3.24)
	var y := 2.96 - 0.34 * absf(f) - sag * (0.55 + 0.45 * absf(f))
	y -= 0.045 * sin(PI * absf(f)) + 0.022 * cos(TAU * x / 0.4)
	return Vector3(x, y, 5.8 + f * 1.2)

static func _panel(b: Kit.Batch, key: String, a: Vector3, c: Vector3, d: Vector3, e: Vector3) -> void:
	var n := (c-a).cross(e-a).normalized()
	if n.y < 0:
		n = -n
	b.quad(key, [a, c, d, e], [n, n, n, n], [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])

static func valance(b: Kit.Batch, cloth: String, a: Vector3, c: Vector3, trim: String, mid := Vector3.INF) -> void:
	if mid == Vector3.INF:
		mid = a.lerp(c, 0.5)
	for j in 4:
		var u := j * 0.25
		var l := a.lerp(mid, u * 2) if j < 2 else mid.lerp(c, u * 2 - 1)
		var r := a.lerp(mid, u * 2 + 0.5) if j < 2 else mid.lerp(c, u * 2 - 0.5)
		var p := l - Vector3.UP * (0.13 + 0.09 * sin(PI * u))
		var q := r - Vector3.UP * (0.13 + 0.09 * sin(PI * (u + 0.25)))
		_panel(b, cloth, l, r, q, p)
		_panel(b, trim, p, q, q - Vector3.UP * 0.026, p - Vector3.UP * 0.026)

static func awning(b: Kit.Batch, area: Node3D) -> void:
	b.box("planks", Vector3(0, 0.9, 5.2), Vector3(3.48, 0.1, 1.16))
	b.box("wood_old", Vector3(0, 0.46, 5.2), Vector3(3.18, 0.78, 1.0))
	for side: float in [-1.0, 1.0]:
		var x := side * 1.76
		b.cyl("wood", Vector3(x, 0, 5.8), 0.065, 2.93, 8)
		b.rod("wood", _canvas(x, -1.0), _canvas(x, 0), 0.052, 0.052, 6)
		b.rod("wood", _canvas(x, 1.0), _canvas(x, 0), 0.052, 0.052, 6)
		for j in 4:
			b.cyl("hemp", Vector3(x, 2.69+j*0.035, 5.8), 0.078, 0.032, 8)
		for i in 10:
			var key := "tent" if i % 2 else "flag_red"
			var a := -2.0 + i * 0.4
			for k in 2:
				var l := a + k * 0.2
				for j in 3:
					var f := side * j / 3.0
					var g := side * (j+1) / 3.0
					_panel(b, key, _canvas(l, f), _canvas(l+0.2, f), _canvas(l+0.2, g), _canvas(l, g))
			valance(b, key, _canvas(a, side), _canvas(a+0.4, side), "hemp", _canvas(a+0.2, side))
	# Coils of rope and rolled bolts on the outfitter's table.
	for j in 5:
		b.lathe("hemp", Vector3(-0.93, 0.95+j*0.055, 5.2), [
			Vector2(0.24, 0), Vector2(0.28, 0.025), Vector2(0.24, 0.058), Vector2(0.12, 0.058), Vector2(0.12, 0)], 12)
	for j in 3:
		var p := Vector3(0.63, 1.045 + (0.17 if j == 2 else 0.0), 5.2 + [0.11, -0.11, 0.0][j])
		b.rod(["cloth_blue", "flag_red", "tent"][j], p - Vector3.RIGHT*0.54, p + Vector3.RIGHT*0.54, 0.1, 0.1, 10)
		for x: float in [-0.31, 0.31]:
			b.rod("hemp", p+Vector3.RIGHT*x, p+Vector3.RIGHT*(x+0.04), 0.104, 0.104, 10)
	var drops := CPUParticles3D.new()
	drops.name = "Runoff"
	drops.amount = 12
	drops.lifetime = 0.68
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	var points := PackedVector3Array()
	for x: float in [-1.0, -0.6, -0.2, 0.2, 0.6, 1.0]:
		for side: float in [-1.0, 1.0]:
			points.append(_canvas(x, side) - Vector3.UP*0.245)
	drops.emission_points = points
	drops.gravity = Vector3(0, -9.8, 0)
	drops.randomness = 0.8
	var drop := BoxMesh.new()
	drop.size = Vector3(0.009, 0.063, 0.009)
	drop.material = Kit.mat("edge")
	drops.mesh = drop
	drops.visibility_range_end = 16
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops.emitting = Q.fine_detail()
	area.add_child(drops)

# One surface for the whole flock. The first UV picks the bird and the
# second weights the wing tip, so no per-frame CPU transforms are needed.
static func swallows(area: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var plan := [
		Vector2(0, 0.22), Vector2(0.066, 0.06), Vector2(0, -0.18),
		Vector2(0, 0.1), Vector2(0.25, 0.09), Vector2(0, -0.09),
		Vector2(0.25, 0.09), Vector2(0.46, -0.12), Vector2(0, -0.09),
		Vector2(0.055, 0.0), Vector2(0.115, -0.32), Vector2(0, -0.14)]
	for i in 5:
		for side: float in [-1.0, 1.0]:
			for p: Vector2 in plan:
				st.set_uv(Vector2(i, smoothstep(0.09, 0.46, p.x)))
				st.add_vertex(Vector3(side * p.x, 0, p.y))
	var mi := MeshInstance3D.new()
	mi.name = "Swallows"
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/swallows.gdshader")
	mi.material_override = mat
	mi.custom_aabb = AABB(Vector3(-31, 8, -31), Vector3(62, 8, 62))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	area.add_child(mi)

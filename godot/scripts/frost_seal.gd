extends Node3D
## Broken Stele Valley. The combat floor stays below the ground warnings.
const COURT := Vector3(0, 0, 7)
const STELE := Vector3(0, 0, 15)
var blade: MeshInstance3D
var sigil: MeshInstance3D
var letters: Array[Label3D] = []
var light: OmniLight3D
var _fading := 0.0
var _released := false

func build(area) -> void:
	name = "FrostSeal"
	area.add_child(self)
	var b := Kit.Batch.new()
	_court(b)
	_monument(b)
	# Keep the two approaches and the boss's spawn unobstructed.
	for side in [-1.0, 1.0]:
		var end := Vector3(side * 6.6, 0.0, 14.7)
		_pillar(b, end)
		_chain(b, STELE + Vector3(side * 1.6, 5.3, -0.26), end + Vector3(0, 3.4, 0))
		Kit.solid_cyl(self, end, 0.78, 4.5)
		area._avoid.append([end.x, end.z, 1.2])
		for xz in [Vector2(8.8, 5.2), Vector2(5.8, -0.2), Vector2(3.2, -4.6)]:
			var p := Vector3(side * xz.x, 0, xz.y)
			area._stone_lantern(p)
			area._avoid.append([p.x, p.z, 0.9])
	b.instance(self, "BronzeCourt")
	Kit.solid(self, STELE + Vector3.UP * 3.45, Vector3(4.15, 6.9, 2.3))
	_blade()
	_inscription()
	light = OmniLight3D.new()
	light.name = "SealLight"
	light.position = STELE + Vector3(0, 4.0, -2.8)
	light.light_color = Color("89e3ff")
	light.omni_range = 9.0
	light.omni_attenuation = 1.18
	light.light_volumetric_fog_energy = 0.18
	add_child(light)
	_fading = 1.0 if Saga.dusk() else 0.0
	tick(0.0, 0.0)

func tick(dt: float, now: float) -> void:
	# Match the story beat in which the eight characters go dark at sunset.
	var released: bool = Game.state.f.get("vboss", 0) != 0
	if released != _released:
		_released = released
		blade.visible = not released
		sigil.visible = not released
	_fading = move_toward(_fading, 1.0 if Saga.dusk() or released else 0.0, dt * 0.48)
	for i in letters.size():
		var lit := 1.0 - smoothstep(i * 0.1, i * 0.1 + 0.3, _fading)
		letters[i].modulate = Color("5f5651").lerp(Color("ffe5ac"), lit)
	var pulse := sin(now * 1.7) if Game.state.get("flashes", true) else 0.0
	light.light_energy = 0.0 if released else 2.1 + _fading * 1.35 + pulse * 0.27
	sigil.rotation.z = now * 0.10

func _court(b: Kit.Batch) -> void:
	# Concentric courses of slate separated by recessed joints. Each course
	# is offset half a stone to keep radial seams from running edge to edge.
	b.cyl("rock_dark", COURT, 7.8, 0.012, 96)
	var radii := [0.05, 1.22, 2.5, 3.86, 5.18, 6.7, 7.8]
	for band in radii.size() - 1:
		var inner: float = radii[band] + 0.015
		var outer: float = radii[band + 1] - 0.015
		var n := 8 * (band + 1)
		for i in n:
			var a := TAU * (i + 0.5 * (band % 2)) / n
			var points := []
			var uv := []
			for j in 4:
				var r := inner if j in [0, 3] else outer
				var theta := a + (0.013 / r if j < 2 else TAU / n - 0.013 / r)
				var p := Vector3(sin(theta) * r, 0.025, cos(theta) * r)
				points.append(COURT + p)
				uv.append(Vector2(p.x, p.z) * 0.32 + Vector2(i * 0.13, band * 0.15))
			b.quad("valley_slate", points, [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], uv)
	for r in [1.24, 5.2, 5.31, 6.66, 7.67]:
		b.lathe("bronze", COURT, [Vector2(r + 0.03, 0.032), Vector2(r - 0.03, 0.032)], 96)
	for i in 8:
		var rot := Basis(Vector3.UP, i * PI * 0.25)
		for j in 3:
			var p := COURT + rot * Vector3(0, 0.034, 5.67 + 0.29 * j)
			if (i & (1 << j)) == 0:
				b.box("bronze", p, Vector3(1.65, 0.009, 0.105), rot)
			else:
				for side in [-1.0, 1.0]:
					b.box("bronze", p + rot.x * side * 0.49, Vector3(0.67, 0.009, 0.105), rot)
		for side in [-1.0, 1.0]:
			var petal := rot * Basis(Vector3.UP, side * 0.17)
			b.box("bronze", COURT + petal * Vector3(0, 0.034, 2.25), Vector3(0.054, 0.008, 1.99), petal)

func _monument(b: Kit.Batch) -> void:
	b.xf = Transform3D(Basis.IDENTITY, STELE)
	b.box("stele", Vector3(0, 3.2, 0), Vector3(3.6, 6.4, 1.3))
	b.box("rock_dark", Vector3(0, 3.44, -0.65), Vector3(3.17, 5.1, 0.09))
	for side in [-1.0, 1.0]:
		b.box("bronze", Vector3(side * 1.47, 3.4, -0.71), Vector3(0.043, 5.1, 0.06))
		b.box("iron", Vector3(side * 1.7, 3.4, -0.62), Vector3(0.16, 4.95, 0.24))
		for y in [1.33, 5.49]:
			b.box("bronze", Vector3(side * 1.7, y, -0.71), Vector3(0.35, 0.35, 0.16), Basis(Vector3.BACK, PI * 0.25))
		for j in 3:
			b.box("stele", Vector3(side * (1.84 + j * 0.23), 0.67, 0), Vector3(0.32, 3.1 - 0.62 * j, 1.23))
	for tier in [[0.18, 5.25, 0.36, 2.28], [0.52, 4.72, 0.32, 1.96], [0.83, 4.35, 0.3, 1.67],
			[6.02, 4.03, 0.36, 1.71], [6.36, 4.55, 0.24, 2.0], [6.65, 3.58, 0.34, 1.51]]:
		b.box("stone_blocks", Vector3(0, tier[0], 0), Vector3(tier[1], tier[2], tier[3]))
	for y in [0.37, 6.2]:
		b.box("bronze", Vector3(0, y, 0), Vector3(4.74, 0.09, 2.04))
	b.xf = Transform3D.IDENTITY

func _pillar(b: Kit.Batch, p: Vector3) -> void:
	b.lathe("stele", p, [Vector2(1, 0), Vector2(1, 0.33), Vector2(0.62, 0.54), Vector2(0.53, 3.58),
		Vector2(0.79, 3.76), Vector2(0.69, 3.98), Vector2(0, 3.98)], 8)
	for y in [0.56, 3.19, 3.45]:
		b.cyl("bronze", p + Vector3.UP * y, 0.64, 0.11, 8)
	b.cyl("glow_warm", p + Vector3.UP * 3.97, 0.32, 0.76, 8)
	for x in [-0.32, 0.32]:
		for z in [-0.32, 0.32]:
			b.box("iron", p + Vector3(x, 4.35, z), Vector3(0.1, 0.86, 0.1))
	b.lathe("rock_dark", p, [Vector2(0, 4.71), Vector2(1.12, 4.73), Vector2(1.12, 4.87),
		Vector2(0.48, 5.01), Vector2(0.13, 5.4), Vector2(0, 5.65)], 4)

func _chain(b: Kit.Batch, start: Vector3, end: Vector3) -> void:
	# Alternating links follow a sagging cable, with no bodies in the arena.
	for i in 20:
		var u := (i + 0.5) / 20.0
		var p := start.lerp(end, u) - Vector3.UP * (3.8 * u * (1.0 - u))
		var tangent := (end - start) - Vector3.UP * (3.8 * (1.0 - 2.0 * u))
		var basis := Basis(Vector3.BACK, atan2(tangent.y, tangent.x)) * Basis(Vector3.RIGHT, PI * 0.5 * (i % 2) + 0.4)
		for sign_x in [-1.0, 1.0]:
			b.box("iron", p + basis.y * sign_x * 0.085, Vector3(0.35, 0.057, 0.06), basis)
			b.box("iron", p + basis.x * sign_x * 0.147, Vector3(0.062, 0.17, 0.06), basis)

func _blade() -> void:
	var b := Kit.Batch.new()
	# Reuse the polished bevel of the playable blades. The point is buried
	# in the altar, the hilt and swept guard stand above the skyline.
	b.xf = Transform3D(Basis(Vector3.FORWARD, PI), Vector3(0, 6.32, 0))
	Looks._blade(b, [Vector4(0, 0, 0.36, 0.16), Vector4(0.52, 0, 0.43, 0.18),
		Vector4(0.87, 0, 0.3, 0.15), Vector4(4.38, 0, 0.24, 0.11), Vector4(5.58, 0, 0.012, 0.01)])
	b.xf = Transform3D.IDENTITY
	b.box("glow_blue", Vector3(0, 3.74, -0.165), Vector3(0.068, 4.16, 0.04))
	b.cyl("lacquer", Vector3(0, 6.36, 0), 0.17, 2.18, 12)
	for i in 9:
		b.cyl("bronze", Vector3(0, 6.51 + i * 0.22, 0), 0.185, 0.055, 12)
	b.lathe("gold", Vector3.ZERO, [Vector2(0.15, 8.28), Vector2(0.33, 8.49), Vector2(0.34, 8.72), Vector2(0.0, 9.15)], 8)
	for side in [-1.0, 1.0]:
		b.box("bronze", Vector3(side * 0.86, 6.47, 0), Vector3(1.9, 0.24, 0.36), Basis(Vector3.BACK, side * 0.24))
		b.box("gold", Vector3(side * 1.94, 6.99, 0), Vector3(0.86, 0.16, 0.25), Basis(Vector3.BACK, side * 0.85))
		b.box("gold", Vector3(side * 0.65, 6.14, 0), Vector3(1.52, 0.14, 0.25), Basis(Vector3.BACK, -side * 0.25))
	b.box("gold", Vector3(0, 6.3, -0.04), Vector3(0.8, 0.8, 0.47), Basis(Vector3.BACK, PI / 4))
	b.box("glow_blue", Vector3(0, 6.3, -0.27), Vector3(0.39, 0.39, 0.08), Basis(Vector3.BACK, PI / 4))
	blade = b.instance(self, "FrostBlade")
	blade.position = STELE + Vector3.FORWARD * 1.17
	var dial := Kit.Batch.new()
	dial.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
	for radius in [1.63, 2.17]:
		dial.lathe("bronze", Vector3.ZERO, [Vector2(radius - 0.04, 0), Vector2(radius - 0.04, 0.06),
			Vector2(radius + 0.04, 0.06), Vector2(radius + 0.04, 0), Vector2(radius - 0.04, 0)], 64)
	for i in 32:
		var rot := Basis(Vector3.UP, i * TAU / 32.0)
		var major := i % 4 == 0
		dial.box("glow_blue" if major else "gold", rot.z * 1.9, Vector3(0.057, 0.076, 0.52 if major else 0.14), rot)
	sigil = dial.instance(self, "JadeWheel")
	sigil.position = STELE + Vector3(0, 6.3, -0.95)
	sigil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _inscription() -> void:
	for i in 8:
		var glyph := Label3D.new()
		glyph.font = preload("res://assets/fonts/MaShanZheng-Regular.ttf")
		glyph.font_size = 112
		glyph.pixel_size = 0.0048
		glyph.outline_size = 7
		glyph.outline_modulate = Color("161922")
		glyph.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		glyph.text = "双玉合璧方启碑心"[i]
		glyph.position = STELE + Vector3(-0.98 if i < 4 else 0.98, 4.3 - (i % 4) * 0.78, -0.74)
		glyph.rotation.y = PI
		add_child(glyph)
		letters.append(glyph)

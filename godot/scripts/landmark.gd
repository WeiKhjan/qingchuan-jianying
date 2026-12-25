extends Node3D
## Each ornament is mounted on existing scenery. No extra collision shapes,
## random draws or dynamic lights. Local +Z faces the main approach.
var b := Kit.Batch.new()
var rotor: MeshInstance3D

func build(area) -> void:
	name = "Landmark"
	area.add_child(self)
	match area.area_id:
		"town":
			position = Vector3(2, 2.8, 1.5)
			_lanterns()
		"bamboo":
			transform = area.camp_gate.translated_local(Vector3.UP * 5.7)
			# The carved mask has a timber saddle spanning the ridge cap.
			b.box("wood", Vector3(0,0.17,0), Vector3(2.22,0.26,0.66))
			b.box("gold", Vector3(0,0.315,0), Vector3(2.28,0.055,0.7))
			for s: float in [-1.0,1.0]:
				_rod("iron",Vector3(s,0.23,0),Vector3(s*0.56,1.2,0),0.095,0.08)
			_mask(true)
		"mountain":
			position = Vector3(0, 4.8, -9)
			_taiji()
		"marsh":
			position = Vector3(-16, 0, -16.5)
			_stinger()
		"dock":
			reparent(area.flagship, false)
			position = Vector3(0.44, 0.55, 0)
			_sail()
		"temple":
			position = Vector3(-15, 0, -11)
			_pagoda()
		"firefly":
			position = Vector3(-2, 0.08, 9)
			_lotus()
		"cave":
			position = Vector3(0, 0, 4)
			_geode()
		"cliff":
			position = Vector3(0, 6, -13)
			rotation.y = PI
			_mask(false)
		"huashan":
			position = Vector3(-10.5, 4.8, 0)
			rotation.y = -PI / 2
			_swords()
		"beggar":
			position = Vector3(0, 0, 10.5)
			rotation.y = PI
			_gourd()
		"tang":
			position = Vector3(0, 4.8, 4.5)
			_clockwork()
		"kunlun":
			position = Vector3(7, 3.3, -5)
			rotation.y = 1.25
			_snowflake()
		_:
			push_error("Missing area landmark for " + area.area_id)
			return
	b.instance(self, "Carving")
	b = null

# A hoop in the vertical plane, with its bevel and inner wall.
func _ring(p: Vector3, r: float, width: float, key := "gold") -> void:
	var keep := b.xf
	b.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2), p)
	var w := width * 0.5
	b.lathe(key, Vector3.ZERO, [Vector2(r + w, -w), Vector2(r + w, w), Vector2(r - w, w),
		Vector2(r - w, -w), Vector2(r + w, -w)], 48)
	b.xf = keep

func _rod(key: String, a: Vector3, end: Vector3, r: float, tip: float) -> void:
	var keep := b.xf
	b.xf = Transform3D(Basis(Quaternion(Vector3.UP, (end - a).normalized())), a)
	b.lathe(key, Vector3.ZERO, [Vector2(0, 0), Vector2(r, 0), Vector2(tip, a.distance_to(end)),
		Vector2(0, a.distance_to(end))], 8 if maxf(r, tip) < 0.5 else 40)
	b.xf = keep

func _lanterns() -> void:
	b.cyl("lacquer", Vector3.ZERO, 0.13, 3.2)
	for i in 7:
		var a := TAU * i / 6
		var r := 0.81 if i == 6 else 0.32
		var p := Vector3(0, 2.72, 0) if i == 6 else Vector3(sin(a) * 1.54, 0.23 + (i % 2) * 0.44, cos(a) * 1.54)
		if i < 6:
			_rod("gold", Vector3(0, 2, 0), p + Vector3.UP * 1.35, 0.055, 0.036)
			b.cyl("gold", p + Vector3.UP * r, 0.022, 1.35 - r)
		# A ribbed silk drum: round in the belly, gathered at the hoops.
		var belly := []
		for j in 13:
			var f := j / 12.0 * 2.0 - 1.0
			belly.append(Vector2(r * (0.66 + 0.36 * sqrt(maxf(0.0, 1.0 - f * f))) * (1.0 if j % 2 else 0.965), f * r))
		b.lathe("silk_red", p, belly, 24)
		for sign_y in [-1, 1]:
			b.cyl("gold", p + Vector3.UP * (sign_y * r - 0.065), r * 0.73, 0.13)
		for s in [-0.5, 0.0, 0.5]:
			b.cyl("gold", p + Vector3.UP * (s * r - 0.014), r * (1.03 if s == 0.0 else 0.985), 0.028, 22)
		var foot := p - Vector3.UP * (r + 0.06)
		b.cyl("gold", foot - Vector3.UP * 0.105, 0.025, 0.11, 8)
		b.lathe("lacquer", foot, [Vector2(0.082, -0.45), Vector2(0.038, -0.18),
			Vector2(0.066, -0.15), Vector2(0.032, -0.09)], 10)
	b.lathe("gold", Vector3.UP * 3.55, [Vector2(0.41, 0), Vector2(0.16, 0.21), Vector2(0.01, 0.7)], 8)

func _mask(wolf: bool) -> void:
	var p := Vector3(0, 1.58, 0)
	var ivory := "edge" if wolf else "porcelain"
	b.xf = Transform3D(Basis.from_scale(Vector3(1, 1, 0.52)), p)
	b.lathe(ivory, Vector3.ZERO, [Vector2(0.32, -1.5), Vector2(1.19, -0.54),
		Vector2(1.53, 0.48), Vector2(1.14, 1.2), Vector2(0.05, 1.42)], 8)
	b.xf = Transform3D.IDENTITY
	for s: float in [-1.0, 1.0]:
		var cheek := p + Vector3(s, 0.61, 0)
		var elbow := p + Vector3(s * 1.82, 1.3, 0)
		if wolf:
			_rod("iron", cheek, p + Vector3(s * 1.69, 2.05, 0.08), 0.63, 0.02)
			_rod("gold", cheek + Vector3.BACK * 0.39, p + Vector3(s * 1.6, 1.85, 0.23), 0.33, 0.02)
			for i in 3:
				_rod(ivory, cheek - Vector3.UP * (0.48 + i * 0.37), p + Vector3(s * (2 - 0.25 * i), -0.33 - i * 0.54, 0), 0.44, 0.01)
		else:
			_rod("lacquer", cheek, elbow, 0.5, 0.31)
			_rod("gold", elbow, p + Vector3(s * 2.21, 2.98, -0.2), 0.33, 0.01)
			_rod("lacquer", p + Vector3(s * 0.84, -0.35, 0.54), p + Vector3(s * 0.33, -1.32, 0.32), 0.13, 0.01)
		var tilt := Basis(Vector3.BACK, s * 0.37)
		b.box("dark", p + Vector3(s * 0.67, 0.12, 0.65), Vector3(1.17, 0.39, 0.22), tilt)
		b.box("glow_warm" if wolf else "glow_purple", p + Vector3(s * 0.62, 0.07, 0.77), Vector3(0.68, 0.12, 0.055), tilt)
	_rod("dark" if wolf else "gold", p + Vector3(0, -0.81, 0.64), p + Vector3(0, 0.64, 0.75), 0.29, 0.03)
	b.box("lacquer", p + Vector3(0, 0.87, 0.72), Vector3(0.34, 0.34, 0.12), Basis(Vector3.BACK, PI / 4))

func _taiji() -> void:
	var p := Vector3.UP * 3.65
	_ring(p, 2.51, 0.15)
	_ring(p, 1.66, 0.14)
	_rod("iron", p - Vector3.BACK * 0.1, p + Vector3.BACK * 0.1, 1.6, 1.6)
	# Two semicircles and the opposing eyes on both faces.
	for s: float in [-1.0, 1.0]:
		var face := p + Vector3.BACK * s * 0.12
		for i in 24:
			var a := PI * i / 24
			var start := face + Vector3(s * sin(a), cos(a), 0) * 1.59
			var end := face + Vector3(s * sin(a + PI / 24), cos(a + PI / 24), 0) * 1.59
			var normal := Vector3.BACK * s
			b.quad("cloth", [face, start, end, face], [normal, normal, normal, normal],
				[Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.UP])
		for j: float in [-1.0, 1.0]:
			var c := face + Vector3.UP * 0.79 * j
			var out := Vector3.BACK * s * 0.028
			_rod("cloth" if j > 0 else "iron", c, c + out, 0.79, 0.79)
			_rod("iron" if j > 0 else "cloth", c + out, c + out * 2, 0.225, 0.225)
		_rod("bronze", Vector3(1.41 * s, 0, 0), p + Vector3(s * 1.81, -1.74, 0), 0.19, 0.08)
	for i in 8:
		var rot := Basis(Vector3.BACK, i * TAU / 8)
		for j in 3:
			var c := p + rot.y * (1.86 + 0.2 * j)
			if i & (1 << j):
				b.box("gold", c, Vector3(0.94, 0.12, 0.09), rot)
			else:
				for s in [-1, 1]:
					b.box("gold", c + rot.x * 0.28 * s, Vector3(0.38, 0.12, 0.09), rot)

func _stinger() -> void:
	# Arched, articulated tail rises behind the scorpion idol.
	var p := Vector3(0, 3.85, -0.88)
	for i in 12:
		var a := -1.85 + i * 0.41
		var start := p + Vector3(cos(a), sin(a), 0) * 2.6
		var end := p + Vector3(cos(a + 0.41), sin(a + 0.41), 0) * 2.6
		var r := 0.63 - i * 0.028
		_rod("iron", start, end, r * 1.05, r * 0.7)
		_rod("gold", start, start.lerp(end, 0.14), r * 1.07, r)
		if i == 11:
			_rod("glow_purple", end, p + Vector3(-1.5, -0.89, 0.14), 0.33, 0.01)
	b.lathe("glow_green", p, [Vector2(0, -1.36), Vector2(0.63, -0.08), Vector2(0, 1.22)], 6)
	_ring(p, 1.45, 0.085, "bronze")

func _sail() -> void:
	b.cyl("wood", Vector3.ZERO, 0.105, 8.7)
	# Bow the cloth between the split bamboo battens.
	var a := Vector3(-1.3, 1.15, 0)
	var end := Vector3(2.6, 1.15, 0)
	for i in 7:
		var left := Vector3(-1.3 - i * 0.095, 1.15 + i * 0.81, 0)
		var right := Vector3(2.6 - i * i * 0.049, 1.15 + i * 1.12, 0)
		_rod("gold", left - Vector3.RIGHT * 0.12, right + Vector3.RIGHT * 0.12, 0.051, 0.041)
		if i > 0:
			var m := a.lerp(left, 0.5) + Vector3.BACK * 0.21
			var n := end.lerp(right, 0.5) + Vector3.BACK * 0.21
			for pts in [[a, end, n, m], [m, n, right, left]]:
				b.quad("flag_red", pts, [Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK], [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.UP])
		a = left
		end = right
	b.box("cloth_yellow", Vector3(0.94, 8.29, 0), Vector3(1.92, 0.39, 0.047))
	_rod("wood", Vector3(0, 8.1, 0), Vector3(-3.35, 0.1, 0), 0.024, 0.024)

func _pagoda() -> void:
	for i in 5:
		var k := 1.0 - i * 0.131
		var y := 1.98 * i
		var p := Vector3.UP * y
		b.box("plaster", p + Vector3.UP * 0.78, Vector3(3.3 * k, 1.56, 3.3 * k))
		for j in 4:
			var axes := Basis(Vector3.UP, j * PI * 0.5)
			var c := p + axes.z * 1.66 * k
			b.box("lacquer", c + Vector3.UP * 0.77, Vector3(1.2 * k, 1.52, 0.1), axes)
			b.box("glow_warm", c + Vector3.UP * 0.83 + axes.z * 0.065, Vector3(0.74 * k, 0.91, 0.07), axes)
			b.box("wood", c + Vector3.UP * 0.84 + axes.z * 0.11, Vector3(0.073, 0.96, 0.06), axes)
			var corner := c + axes.x * 1.63 * k
			b.cyl("lacquer", corner, 0.11, 1.56, 8)
			var tip := p + (axes.x + axes.z).normalized() * (3.62 * k + 0.24) + Vector3.UP * 1.98
			b.cyl("gold", tip - Vector3.UP * 0.43, 0.021, 0.43)
			b.lathe("bronze", tip, [Vector2(0.13, -0.58), Vector2(0.074, -0.45), Vector2(0, -0.39)], 8)
		b.eaves("roof", p, 4, 1.5 * k, 3.62 * k, 2.3, 1.5, 0.55, PI / 4, "roof", 8, 4)
	b.lathe("gold", Vector3.UP * 9.84, [Vector2(0.91, 0), Vector2(0.28, 0.57), Vector2(0.05, 2.52)], 8)
	for i in 6:
		b.cyl("gold", Vector3.UP * (10.49 + 0.22 * i), 0.49 - 0.057 * i, 0.085)

func _lotus() -> void:
	for i in 16:
		var outer := i % 2 == 0
		var rot := Basis(Vector3.UP, TAU * i / 16)
		b.xf = Transform3D(rot * Basis(Vector3.RIGHT, 0.97 if outer else 0.45), rot.z * 0.39)
		b.xf.basis = b.xf.basis.scaled_local(Vector3(1, 1, 0.38))
		b.lathe("lotus" if outer else "paper", Vector3.ZERO,
			[Vector2(0, 0), Vector2(0.81, 1.23), Vector2(0.54, 2.09), Vector2(0, 3.0)], 8)
	b.xf = Transform3D.IDENTITY
	b.lathe("glow_warm", Vector3.ZERO, [Vector2(0, 1.6), Vector2(0.58, 2.65), Vector2(0, 3.86)], 8)
	for i in 12:
		var p := Vector3(0, 0.05, 3.06).rotated(Vector3.UP, i * TAU / 12)
		b.cyl("glow_cyan", p, 0.094, 0.06, 6)

## A cut crystal from a along dir, h tall and r wide.
func _shard(key: String, a: Vector3, dir: Vector3, h: float, r: float, turn := 0.0) -> void:
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	b.xf = Transform3D(Basis(x, y, x.cross(y)) * Basis(Vector3.UP, turn), a)
	b.lathe(key, Vector3.ZERO, [Vector2(r * 0.7, 0), Vector2(r, h * 0.28), Vector2(r * 0.84, h * 0.74), Vector2(0.01, h)], 6, 1.0, true)
	b.xf = Transform3D.IDENTITY

func _geode() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 41
	b.crag("rock_dark", Vector3(0, -0.2, 0), 2.3, 2.6, dice, 9, 4, 0.55, 0.2)
	for i in 9:
		var a := TAU * i / 9
		var dir := Vector3(sin(a), 0, cos(a))
		var h := 3.6 + (i * 5 % 9) * 0.34
		_shard("crys_purple" if i % 3 == 1 else "crys_blue", dir * 0.8 + Vector3.UP * 0.7, dir * (0.42 + 0.16 * (i % 2)) + Vector3.UP, h, 0.46, i * 0.4)
		_shard("crys_blue", dir.rotated(Vector3.UP, 0.33) * 1.55 + Vector3.UP * 0.4, dir.rotated(Vector3.UP, 0.33) * 1.1 + Vector3.UP, 1.5 + i % 2 * 0.5, 0.25, i)
	_shard("crys_blue", Vector3.UP * 1.2, Vector3.UP, 7.9, 1.02)
	_shard("crys_purple", Vector3(0.7, 1.6, 0.5), Vector3(0.16, 1, 0.12), 5.1, 0.56, 0.5)
	_shard("crys_purple", Vector3(-0.6, 1.6, -0.6), Vector3(-0.14, 1, -0.16), 5.6, 0.52, 0.9)

func _swords() -> void:
	for s: float in [-1.0, 1.0]:
		b.xf = Transform3D(Basis(Vector3.BACK, s * 0.67), Vector3(2.16 * s, 0, 0.2 * s))
		b.cyl("indigo", Vector3.ZERO, 0.15, 1.59)
		for i in 4:
			b.cyl("gold", Vector3.UP * (0.28 * i + 0.27), 0.18, 0.08)
		b.box("gold", Vector3.UP * 1.64, Vector3(2.33, 0.19, 0.39))
		b.box("glow_cyan", Vector3(0, 1.64, 0.17), Vector3(0.45, 0.45, 0.1), Basis(Vector3.BACK, PI / 4))
		Looks._blade(b, [Vector4(1.73, 0, 0.39, 0.15), Vector4(6.14, 0, 0.25, 0.09), Vector4(7.36, 0, 0.01, 0.01)])
	b.xf = Transform3D.IDENTITY
	_ring(Vector3(0, 2.75, -0.67), 1.71, 0.14)

func _gourd() -> void:
	# Wine flask strapped to the staff above the earth-god shrine.
	b.cyl("bamboo", Vector3(1.56, 0, 0), 0.21, 11.76)
	for j in 7:
		b.cyl("bronze", Vector3(1.56, 5.8 + j * 0.9, 0), 0.27, 0.13)
	b.xf = Transform3D(Basis(Vector3.BACK, -0.21), Vector3(-0.7, 5.65, 0))
	b.lathe("gourd", Vector3.ZERO, [Vector2(0.61, 0), Vector2(1.37, 0.51), Vector2(1.61, 1.54),
		Vector2(1.37, 2.34), Vector2(0.66, 3.1), Vector2(1.03, 3.86), Vector2(0.84, 4.64),
		Vector2(0.33, 5.09), Vector2(0.31, 5.43)], 16)
	b.cyl("wood", Vector3.UP * 5.42, 0.39, 0.36)
	b.cyl("lacquer", Vector3.UP * 2.83, 0.93, 0.39)
	b.box("lacquer", Vector3(0, 1.49, 1.56), Vector3(1.21, 1.21, 0.14), Basis(Vector3.BACK, PI / 4))
	b.xf = Transform3D.IDENTITY
	for j in 2:
		_rod("lacquer", Vector3(0, 8.7, 0), Vector3(1.62, 9.14 + j * 0.38, 0), 0.12, 0.13)
		_rod("flag_red", Vector3(1.62, 9.14, 0), Vector3(2.21 + j * 0.43, 6.96 + j * 0.55, 0), 0.14, 0.24)

func _clockwork() -> void:
	var p := Vector3.UP * 3.44
	_ring(Vector3.ZERO, 2.23, 0.32, "bronze")
	_ring(Vector3.ZERO, 1.74, 0.08, "gold")
	for i in 18:
		var rot := Basis(Vector3.BACK, TAU * i / 18)
		b.box("bronze", rot.y * 2.54, Vector3(0.43, 0.51, 0.36), rot)
		if i % 3 == 0:
			b.box("iron", rot.y * 1.19, Vector3(0.32, 2.11, 0.24), rot)
			b.box("glow_purple", rot.y * 1.19, Vector3(0.081, 1.66, 0.29), rot)
	rotor = b.instance(self, "Escapement")
	rotor.position = p
	b = Kit.Batch.new()
	for s in [-1, 1]:
		_rod("iron", Vector3(s * 2.54, 0, -0.47), p - Vector3.BACK * 0.47, 0.28, 0.22)
	_rod("gold", p - Vector3.BACK * 0.71, p + Vector3.BACK * 0.38, 0.56, 0.56)
	_rod("glow_purple", p + Vector3.BACK * 0.38, p + Vector3.BACK * 0.54, 0.32, 0.23)

func _snowflake() -> void:
	var p := Vector3.UP * 3.4
	_ring(p, 1.19, 0.19, "ice")
	for i in 6:
		var rot := Basis(Vector3.BACK, i * TAU / 6)
		var tip := p + rot.y * 3.64
		_rod("ice", p, tip, 0.29, 0.06)
		_rod("glow_cyan", tip, tip + rot.y * 0.55, 0.07, 0.01)
		for s: float in [-1.0, 1.0]:
			for j in 2:
				_rod("ice", p + rot.y * (1.56 + j * 0.68), p + rot.y * (2.52 + j * 0.68) + rot.x * s * (1.05 - j * 0.34), 0.19, 0.016)
	b.lathe("glow_cyan", p, [Vector2(0, -0.91), Vector2(0.68, 0), Vector2(0, 0.91)], 6)

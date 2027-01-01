extends GameArea
## 青川镇: the town square, built in code from CC0 Poly Haven materials and props.

const PROPS := "res://assets/polyhaven/models/"
## Scattered plants stop being drawn past this distance (metres), fading out.
const GREEN_RANGE := 60.0

var rng := RandomNumberGenerator.new()
var blossom_mat: ShaderMaterial
var leaf_mat: ShaderMaterial
var willow_mat: ShaderMaterial

func build() -> void:
	area_id = "town"
	display_name = "青川镇"
	subtitle = "南来北往，江湖人歇脚之地"
	spawn = Vector3(0.5, 0.1, 9.0)
	spawn_yaw = PI
	# The town is walled; the four roads to the rest of the world start outside the south gate.
	centre = Vector3(0, 0, 25)
	bounds = Rect2(-31, -21.5, 62, 61.5)
	mood = {"mode": "gong", "root": 293.7}
	exits = [
		{"pos": Vector3(21, 0, 27), "to": "bamboo", "label": "竹海 →"},
		{"pos": Vector3(-21, 0, 27), "to": "marsh", "label": "← 黑水泽"},
		{"pos": Vector3(-8, 0, 37), "to": "mountain", "label": "武当山"},
		{"pos": Vector3(8, 0, 37), "to": "valley", "label": "断碑谷",
			"cond": func(): return Game.clue_n() >= 2 or Saga.dusk(),
			"msg": func(): return "谷口剑气森然。你需要至少两条线索才能破开封印（已有 %d/3）" % Game.clue_n()},
	]
	trig_defs = [{"pos": Vector3(0, 0, 25), "r": 4.0, "key": "shen",
		"cond": func(): return Game.ev_n() >= 2 and not Game.flag("shen")}]
	rng.seed = 2026
	blossom_mat = _foliage_mat("res://assets/gen/blossom.png", Color(1.0, 0.75, 0.82))
	leaf_mat = _foliage_mat("res://assets/gen/leaves.png", Color(0.6, 0.8, 0.4))
	willow_mat = _foliage_mat("res://assets/gen/willow.png", Color(0.7, 0.85, 0.45))
	# Houses around the square (front faces +Z in local space).
	_house(Vector3(4.5, 0, -12.5), 0.0, 12.0, 7.0, 2, "plaster")
	_house(Vector3(-9.5, 0, -12.0), deg_to_rad(6), 9.0, 6.5, 1, "plaster_old")
	_house(Vector3(-16.5, 0, 0.5), deg_to_rad(90), 10.0, 6.5, 2, "plaster_old")
	_house(Vector3(17.0, 0, -3.0), deg_to_rad(-90), 9.0, 6.0, 1, "plaster")
	_house(Vector3(15.5, 0, 9.0), deg_to_rad(-120), 8.0, 6.0, 1, "plaster")
	_walls()
	# Lanterns, stalls and the well.
	_lamp_post(Vector3(-3.6, 0, -7.2))
	_lamp_post(Vector3(10.6, 0, -7.6))
	_lamp_post(Vector3(-11.6, 0, -4.0))
	_lamp_post(Vector3(11.8, 0, 3.2))
	_stone_lantern(Vector3(1.2, 0, -7.6))
	_stone_lantern(Vector3(13.6, 0, -8.6))
	_stone_lantern(Vector3(-12.0, 0, 6.5))
	_stall(Vector3(-6.4, 0, -7.6), 0.05, "cloth_yellow")
	_stall(Vector3(7.8, 0, -7.0), -0.08, "cloth")
	_well(Vector3(2.0, 0, 1.5))
	_dummy(Vector3(-3.2, 0, -3.0))      # open ground in the middle of town: nobody to talk to within reach of it, nor so near the gate that it draws the aim of who arrives
	_rack(Vector3(14.6, 0, 0.2), deg_to_rad(-90))
	# Cherry trees and green trees.
	for p in [Vector3(-19.5, 0, -14.5), Vector3(12.5, 0, -17.5), Vector3(20.0, 0, -11.5),
			Vector3(-21.0, 0, 9.5), Vector3(19.5, 0, 14.0), Vector3(-1.5, 0, -18.5), Vector3(-6.5, 0, 13.0)]:
		_tree(p, true)
	for p in [Vector3(-26, 0, -22), Vector3(-12, 0, -24), Vector3(2, 0, -25), Vector3(16, 0, -24),
			Vector3(27, 0, -16), Vector3(28, 0, 2), Vector3(-28, 0, -4), Vector3(-27, 0, 16), Vector3(26, 0, 20)]:
		_tree(p, "broad")
	for p in [Vector3(-8.5, 0, 22.0), Vector3(8.5, 0, 22.5), Vector3(-30, 0, 6), Vector3(31, 0, -6)]:
		_tree(p, "willow")
	_scatter_props()
	_clutter()
	_townsfolk()
	_petals()
	_hills()
	# The fork is visible from the south gate, even without the HUD.
	for side in [-1,1]:
		_stone_lantern(Vector3(3.5*side,0,24))
		_lamp_post(Vector3(15.8*side,0,24.1))
		_bamboo_bundle(Vector3(17.2*side,0,24.1),0.32*side)
		_stone_lantern(Vector3(8.1*side,0,33))
	_lantern_string(Vector3(-3.9,4.25,-8.9),Vector3(4.5,4.05,-8.9),7)
	_ground()  # Static foundations are now in place.

# ---------------------------------------------------------------- ground
func _ground() -> void:
	var b := Kit.Batch.new()
	# One continuous walkable surface. The fork uses the same exits as the map.
	var junction := Vector3(0, 0, 27)
	var paths := [[Vector3(0, 0, 15.5), junction, 4.0, false]]
	for gate in exits:
		paths.append([junction, gate.pos, 3.1, false])
	_plane(b, "ground", Rect2(-80, -80, 160, 160), 0.0)
	# Kerb stones around the paving.
	for e in [[Vector3(0, 0.08, 16.1), Vector3(42.4, 0.16, 0.35)], [Vector3(-21.1, 0.08, -0.5), Vector3(0.35, 0.16, 33.2)],
			[Vector3(21.1, 0.08, -0.5), Vector3(0.35, 0.16, 33.2)]]:
		b.box("stone_blocks", e[0], e[1])
	var mi := b.instance(self, "Ground")
	var sheet := Terrain.material("town", paths, [Rect2(-21, -17, 42, 33)], [], self)
	for i in mi.mesh.get_surface_count():
		if mi.mesh.surface_get_material(i) == Kit.mat("ground"):
			mi.set_surface_override_material(i, sheet)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	sb.add_child(cs)
	add_child(sb)

func _plane(b: Kit.Batch, key: String, r: Rect2, y: float) -> void:
	# Split into tiles so the depth buffer and vertex lighting stay fine.
	var step := 6.0
	var t := Kit.tile(key)
	var x := r.position.x
	while x < r.end.x - 0.01:
		var z := r.position.y
		var x1 := minf(x + step, r.end.x)
		while z < r.end.y - 0.01:
			var z1 := minf(z + step, r.end.y)
			var p := [Vector3(x, y, z), Vector3(x1, y, z), Vector3(x1, y, z1), Vector3(x, y, z1)]
			var uv := []
			for q in p:
				uv.append(Vector2(q.x, q.z) / t)
			b.quad(key, p, [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], uv)
			z = z1
		x = x1

# ---------------------------------------------------------------- houses
func _house(pos: Vector3, rot: float, w: float, d: float, floors: int, wall_key: String) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot
	add_child(root)
	var b := Kit.Batch.new()
	var base := 0.45
	b.box("stone", Vector3(0, base * 0.5, 0), Vector3(w + 0.5, base, d + 0.5))
	var heights := [3.3, 2.7]
	var y := base
	for f in floors:
		var h: float = heights[f]
		_storey(b, y, h, w, d, f == 0, wall_key)
		y += h
		if f < floors - 1:
			# Waist eave between storeys, front and back.
			_roof_side(b, 1, y + 0.05, 0.55, d * 0.5 - 0.02, 0.95, w + 0.9, 0.22, false, root)
			_roof_side(b, -1, y + 0.05, 0.55, d * 0.5 - 0.02, 0.95, w + 0.9, 0.22, false, root)
			b.box("wood", Vector3(0, y, 0), Vector3(w + 0.15, 0.24, d + 0.15))
	# Main roof.
	var over := 1.15
	var H := d * 0.42
	_roof_side(b, 1, y + 0.08, H, 0.0, d * 0.5 + over, w + over * 2.0, 0.55, true, root)
	_roof_side(b, -1, y + 0.08, H, 0.0, d * 0.5 + over, w + over * 2.0, 0.55, true, root)
	_gable(b, w * 0.5, y + 0.08, H, d * 0.5 + over, d * 0.5, wall_key)
	_gable(b, -w * 0.5, y + 0.08, H, d * 0.5 + over, d * 0.5, wall_key)
	_ridge(b, y + 0.08 + H, w + over * 1.7, 1.0)
	_roof_jobs[root].append(_brackets.bind(w, d, y))
	b.instance(root, "House")
	# Red paper lanterns under the front eave.
	for sx in [-1.0, 1.0]:
		var lp := Vector3(sx * (w * 0.5 - 0.6), base + 2.55, d * 0.5 + 0.55)
		_paper_lantern(root, lp, 0.32, true)
	Kit.solid(root, Vector3(0, 2.0, 0), Vector3(w + 0.5, 4.0, d + 0.5))

func _brackets(b: Kit.Batch, w: float, d: float, y: float) -> void:
	b.xf = Transform3D.IDENTITY
	var nb := maxi(2, int(round(w / 2.3)))
	for i in nb + 1:
		for side in [-1.0, 1.0]:
			_bracket(b, Vector3(-w * 0.5 + i * w / nb, y - 0.2, side * (d * 0.5 + 0.2)), 0.55)

func _storey(b: Kit.Batch, y0: float, h: float, w: float, d: float, ground: bool, wall_key: String) -> void:
	b.box(wall_key, Vector3(0, y0 + h * 0.5, 0), Vector3(w - 0.06, h, d - 0.06))
	var nb := maxi(2, int(round(w / 2.3)))   # bays along the front
	var bay := w / nb
	var ns := maxi(2, int(round(d / 2.4)))
	# Posts.
	for i in nb + 1:
		var x := -w * 0.5 + i * bay
		for sz in [-1.0, 1.0]:
			b.box("wood", Vector3(x, y0 + h * 0.5, sz * d * 0.5), Vector3(0.26, h, 0.26))
	for j in range(1, ns):
		var z := -d * 0.5 + j * d / ns
		for sx in [-1.0, 1.0]:
			b.box("wood", Vector3(sx * w * 0.5, y0 + h * 0.5, z), Vector3(0.26, h, 0.26))
	# Sill, rails and top beam on all four sides.
	for r in [[0.12, 0.24, 0.3], [h - 0.16, 0.32, 0.32], [h * 0.36, 0.1, 0.18], [h * 0.8, 0.1, 0.18]]:
		var ry: float = y0 + r[0]
		b.box("wood", Vector3(0, ry, d * 0.5), Vector3(w + 0.12, r[1], r[2]))
		b.box("wood", Vector3(0, ry, -d * 0.5), Vector3(w + 0.12, r[1], r[2]))
		b.box("wood", Vector3(w * 0.5, ry, 0), Vector3(r[2], r[1], d + 0.12))
		b.box("wood", Vector3(-w * 0.5, ry, 0), Vector3(r[2], r[1], d + 0.12))
	# Front bays: a door in the middle on the ground floor, lattice windows elsewhere.
	var door_bay := nb / 2 if ground else -1
	for i in nb:
		var cx := -w * 0.5 + (i + 0.5) * bay
		if i == door_bay:
			_door(b, Vector3(cx, y0, d * 0.5), bay)
		else:
			_lattice(b, Vector3(cx, y0 + h * 0.58, d * 0.5 + 0.02), bay * 0.72, h * 0.4)
	# Back and side windows (fewer).
	for i in nb:
		if i % 2 == 1:
			var cx2 := -w * 0.5 + (i + 0.5) * bay
			_lattice(b, Vector3(cx2, y0 + h * 0.58, -d * 0.5 - 0.02), bay * 0.6, h * 0.36, PI)
	_lattice(b, Vector3(w * 0.5 + 0.02, y0 + h * 0.58, 0), d / ns * 0.6, h * 0.36, PI * 0.5)
	_lattice(b, Vector3(-w * 0.5 - 0.02, y0 + h * 0.58, 0), d / ns * 0.6, h * 0.36, -PI * 0.5)

func _lattice(b: Kit.Batch, c: Vector3, ww: float, hh: float, rot := 0.0) -> void:
	var bs := Basis(Vector3.UP, rot)
	var o := func(v: Vector3) -> Vector3: return c + bs * v
	b.box("dark", o.call(Vector3(0, 0, -0.03)), Vector3(ww, hh, 0.04), bs)
	b.box("wood", o.call(Vector3(0, hh * 0.5, 0.02)), Vector3(ww + 0.16, 0.09, 0.1), bs)
	b.box("wood", o.call(Vector3(0, -hh * 0.5, 0.02)), Vector3(ww + 0.16, 0.09, 0.1), bs)
	b.box("wood", o.call(Vector3(ww * 0.5, 0, 0.02)), Vector3(0.09, hh, 0.1), bs)
	b.box("wood", o.call(Vector3(-ww * 0.5, 0, 0.02)), Vector3(0.09, hh, 0.1), bs)
	var nx := maxi(3, int(ww / 0.13))
	for i in range(1, nx):
		b.box("wood", o.call(Vector3(-ww * 0.5 + ww * i / nx, 0, 0.0)), Vector3(0.028, hh, 0.04), bs)
	var ny := maxi(2, int(hh / 0.24))
	for j in range(1, ny):
		b.box("wood", o.call(Vector3(0, -hh * 0.5 + hh * j / ny, 0.005)), Vector3(ww, 0.028, 0.04), bs)

func _door(b: Kit.Batch, c: Vector3, bay: float) -> void:
	var dw := minf(bay * 0.74, 1.9)
	var dh := 2.35
	b.box("dark", c + Vector3(0, dh * 0.5, -0.02), Vector3(dw, dh, 0.06))
	for sx in [-1.0, 1.0]:
		b.box("planks", c + Vector3(sx * dw * 0.25, dh * 0.5, 0.0), Vector3(dw * 0.48, dh - 0.06, 0.07))
		b.box("gold", c + Vector3(sx * 0.12, dh * 0.5, 0.06), Vector3(0.09, 0.09, 0.04))
	b.box("wood", c + Vector3(0, dh + 0.08, 0.04), Vector3(dw + 0.3, 0.18, 0.16))
	b.box("wood", c + Vector3(dw * 0.5 + 0.06, dh * 0.5, 0.04), Vector3(0.14, dh, 0.16))
	b.box("wood", c + Vector3(-dw * 0.5 - 0.06, dh * 0.5, 0.04), Vector3(0.14, dh, 0.16))
	# New-year couplets on either side and a pair of drum stones at the sill.
	for sx in [-1.0, 1.0]:
		b.box("flag_red", c + Vector3(sx * (dw * 0.5 + 0.24), 1.35, 0.15), Vector3(0.2, 1.5, 0.02))
		b.box("gold", c + Vector3(sx * (dw * 0.5 + 0.24), 1.35, 0.146), Vector3(0.235, 1.54, 0.015))
		b.box("stone_blocks", c + Vector3(sx * (dw * 0.5 + 0.3), 0.0, 0.42), Vector3(0.26, 0.24, 0.5))
		b.rod("stone_blocks", c + Vector3(sx * (dw * 0.5 + 0.21), 0.33, 0.42), c + Vector3(sx * (dw * 0.5 + 0.39), 0.33, 0.42), 0.22, 0.22, 12)
	# Step down to the street.
	b.box("stone_blocks", c + Vector3(0, -0.22, 0.55), Vector3(dw + 0.6, 0.22, 0.7))

## The ridge of a roof: a banded crest, a jewel in the middle and at each end a 鸱吻,
## the fish-tailed beast that swallows the ridge and curls its tail to the sky.
func _ridge(b: Kit.Batch, y: float, L: float, k: float) -> void:
	b.box("roof", Vector3(0, y + 0.1 * k, 0), Vector3(L, 0.3 * k, 0.36 * k))
	b.box("stone", Vector3(0, y + 0.28 * k, 0), Vector3(L, 0.07 * k, 0.26 * k))
	b.box("roof", Vector3(0, y + 0.37 * k, 0), Vector3(L, 0.13 * k, 0.17 * k))
	for sx in [-1.0, 1.0]:
		var at := Vector3(sx * L * 0.5, y + 0.1 * k, 0)
		var line := [Vector2(-0.42, 0.12), Vector2(-0.05, 0.3), Vector2(0.14, 0.62), Vector2(0.08, 0.98), Vector2(-0.16, 1.16), Vector2(-0.34, 1.02)]
		var fat := [0.2, 0.25, 0.2, 0.14, 0.09, 0.03]
		for i in 5:
			b.rod("roof", at + Vector3(line[i].x * sx, line[i].y, 0) * k, at + Vector3(line[i + 1].x * sx, line[i + 1].y, 0) * k, fat[i] * k, fat[i + 1] * k, 6)
		# fins along its back
		for i in 3:
			var q: Vector2 = line[i + 1]
			b.rod("roof", at + Vector3(q.x * sx, q.y, 0) * k, at + Vector3((q.x + 0.34 - i * 0.05) * sx, q.y + 0.12 + i * 0.1, 0) * k, 0.07 * k, 0.01, 4)
	b.lathe("roof", Vector3(0, y + 0.4 * k, 0), [Vector2(0.16, 0), Vector2(0.09, 0.12), Vector2(0.17, 0.27), Vector2(0.1, 0.42), Vector2(0.01, 0.62)], 8)

## 斗拱: a block, two crossed arms and three small blocks that carry the eave.
func _bracket(b: Kit.Batch, p: Vector3, s: float) -> void:
	b.box("lacquer", p + Vector3(0, 0.05 * s, 0), Vector3(0.26, 0.14, 0.26) * s)
	b.box("wood", p + Vector3(0, 0.18 * s, 0), Vector3(0.86, 0.13, 0.15) * s)
	b.box("wood", p + Vector3(0, 0.18 * s, 0), Vector3(0.15, 0.13, 0.95) * s)
	for q in [Vector3(-0.36, 0, 0), Vector3(0.36, 0, 0), Vector3(0, 0, 0.4), Vector3(0, 0, -0.4)]:
		b.box("lacquer", p + (q + Vector3(0, 0.3, 0)) * s, Vector3(0.17, 0.12, 0.17) * s)

## One slope of a curved Chinese roof. side = +1 front, -1 back.
## The slope starts at z0 (ridge or wall) and runs zlen outwards, dropping H.
func _roof_side(b: Kit.Batch, side: int, y_eave: float, H: float, z0: float, zlen: float, L: float, lift: float, main: bool, parent: Node3D = null) -> void:
	var nx := 18
	var nz := 9
	var t_ := Kit.tile("roof")
	var top := []
	for i in nx + 1:
		var row := []
		var x := -L * 0.5 + L * i / nx
		var e := pow(absf(x) / (L * 0.5), 5.0)
		for j in nz + 1:
			var t := float(j) / nz
			var y := y_eave + H * pow(1.0 - t, 1.55) + lift * e * pow(t, 1.6)
			var z := side * (z0 + zlen * t + 0.2 * lift * e * t)
			row.append(Vector3(x, y, z))
		top.append(row)
	var thick := 0.16 if main else 0.1
	# One normal a grid point, so the sweep of the roof shades as a curve.
	var bent := []
	for i in nx + 1:
		var row := []
		for j in nz + 1:
			var n: Vector3 = ((top[mini(i + 1, nx)][j] as Vector3) - top[maxi(i - 1, 0)][j]).cross((top[i][mini(j + 1, nz)] as Vector3) - top[i][maxi(j - 1, 0)]).normalized()
			row.append(n if n.y > 0.0 else -n)
		bent.append(row)
	# Arc length along the slope for UVs.
	for i in nx:
		var acc := 0.0
		for j in nz:
			var p00: Vector3 = top[i][j]
			var p10: Vector3 = top[i + 1][j]
			var p11: Vector3 = top[i + 1][j + 1]
			var p01: Vector3 = top[i][j + 1]
			var seg := p00.distance_to(p01)
			var n := (p10 - p00).cross(p01 - p00).normalized()
			if n.y < 0.0:
				n = -n
			var uv := [Vector2(p00.x, acc) / t_, Vector2(p10.x, acc) / t_, Vector2(p11.x, acc + seg) / t_, Vector2(p01.x, acc + seg) / t_]
			b.quad("roof", [p00, p10, p11, p01], [bent[i][j], bent[i + 1][j], bent[i + 1][j + 1], bent[i][j + 1]], uv)
			var dn := Vector3(0, -thick, 0)
			b.quad("planks", [p00 + dn, p10 + dn, p11 + dn, p01 + dn], [-n, -n, -n, -n], uv)
			acc += seg
		# Fascia board along the eave.
		var a: Vector3 = top[i][nz]
		var c: Vector3 = top[i + 1][nz]
		var fn := Vector3(0, 0, side)
		b.quad("wood", [a, c, c + Vector3(0, -thick - 0.08, 0), a + Vector3(0, -thick - 0.08, 0)], [fn, fn, fn, fn],
			[Vector2(a.x, 0), Vector2(c.x, 0), Vector2(c.x, 0.2), Vector2(a.x, 0.2)])
	# Store the original roof grid until fine geometry is requested.
	if not parent:
		parent = self
	if not _roof_jobs.has(parent):
		_roof_jobs[parent] = []
	_roof_jobs[parent].append(_tiles.bind(b.xf, top, L, main))
	# Rafter ends under the eave.
	if main:
		var k := int(L / 0.45)
		for i in k:
			var x := -L * 0.5 + 0.2 + i * (L - 0.4) / maxf(1.0, k - 1)
			# Each rafter lies along the underside, so it climbs with the corner of the eave.
			var e := pow(absf(x) / (L * 0.5), 5.0)
			var ends := []
			for f in [0.76, 0.985]:
				ends.append(Vector3(x, y_eave + H * pow(1.0 - f, 1.55) + lift * e * pow(f, 1.6) - thick - 0.05, side * (z0 + zlen * f + 0.2 * lift * e * f)))
			var run: Vector3 = ends[1] - ends[0]
			var zb := run.normalized()
			b.box("wood", (ends[0] + ends[1]) * 0.5, Vector3(0.09, 0.09, run.length()), Basis(Vector3.RIGHT, zb.cross(Vector3.RIGHT).normalized(), zb))
		# Boards along the two verges, meeting under the ridge.
		for i in [0, nx]:
			for j in nz:
				var pa: Vector3 = top[i][j]
				var pb: Vector3 = top[i][j + 1]
				var zb := (pb - pa).normalized()
				b.box("wood", (pa + pb) * 0.5 - Vector3(0, 0.17, 0), Vector3(0.09, 0.32, pa.distance_to(pb) + 0.04), Basis(Vector3.RIGHT, zb.cross(Vector3.RIGHT).normalized(), zb))

func _tiles(b: Kit.Batch, xf: Transform3D, top: Array, L: float, main: bool) -> void:
	b.xf = xf
	var nx := top.size() - 1
	var nz: int = top[0].size() - 1
	var step := 0.36
	var cnt := int(L / step)
	for r in cnt + 1:
		var x := -L * 0.5 + (L - cnt * step) * 0.5 + r * step
		var fi := clampf((x + L * 0.5) / L * nx, 0.0, nx - 0.001)
		var i0 := int(fi)
		var ft := fi - i0
		for j in nz:
			var pa: Vector3 = (top[i0][j] as Vector3).lerp(top[i0 + 1][j], ft)
			var pb: Vector3 = (top[i0][j + 1] as Vector3).lerp(top[i0 + 1][j + 1], ft)
			var d := pb - pa
			var zb := d.normalized()
			var xb := Vector3.RIGHT
			var yb := zb.cross(xb).normalized()
			if yb.y < 0.0:
				yb = -yb
			b.box("roof", (pa + pb) * 0.5 + yb * 0.02, Vector3(0.11, 0.07, d.length() + 0.02), Basis(xb, yb, zb))
			if j == nz - 1:     # 瓦当, the round tile that ends each row
				b.rod("stone", pb - zb * 0.03, pb + zb * 0.045, 0.075 if main else 0.055, 0.075 if main else 0.055, 6)

func _gable(b: Kit.Batch, x: float, y_eave: float, H: float, hz: float, wall_half: float, wall_key: String) -> void:
	var nz := 8
	var tw := wall_half / hz
	var n := Vector3(signf(x), 0, 0)
	for side in [-1.0, 1.0]:
		for j in nz:
			var t0 := tw * j / nz
			var t1 := tw * (j + 1) / nz
			var ya := y_eave + H * pow(1.0 - t0, 1.55) - 0.18
			var yb := y_eave + H * pow(1.0 - t1, 1.55) - 0.18
			var za: float = side * hz * t0
			var zb: float = side * hz * t1
			var p := [Vector3(x, y_eave - 0.05, za), Vector3(x, y_eave - 0.05, zb), Vector3(x, yb, zb), Vector3(x, ya, za)]
			var t := Kit.tile(wall_key)
			var uv := []
			for q in p:
				uv.append(Vector2(q.z, -q.y) / t)
			b.quad(wall_key, p, [n, n, n, n], uv)
	# Timber king post and tie beam on the gable.
	b.box("wood", Vector3(x, y_eave + H * 0.45, 0), Vector3(0.2, H * 0.9, 0.2))
	b.box("wood", Vector3(x, y_eave + 0.05, 0), Vector3(0.22, 0.22, wall_half * 2.0 + 0.2))
	# 悬鱼: the carved fish that hangs from the peak against fire.
	var peak := Vector3(x + signf(x) * 1.15, y_eave + H - 0.5, 0)
	b.box("wood", peak, Vector3(0.07, 0.3, 0.3), Basis(Vector3.RIGHT, PI * 0.25))
	b.box("wood", peak - Vector3(0, 0.36, 0), Vector3(0.06, 0.34, 0.16))

# ---------------------------------------------------------------- walls
func _walls() -> void:
	var b := Kit.Batch.new()
	var segs := [
		[Vector3(-24, 0, -20.5), Vector3(24, 0, -20.5)],
		[Vector3(-24, 0, -20.5), Vector3(-24, 0, 19)],
		[Vector3(24, 0, -20.5), Vector3(24, 0, 19)],
		[Vector3(-24, 0, 19), Vector3(-5, 0, 19)],
		[Vector3(5, 0, 19), Vector3(24, 0, 19)],
	]
	for s in segs:
		var a: Vector3 = s[0]
		var c: Vector3 = s[1]
		var mid := (a + c) * 0.5
		var length := a.distance_to(c)
		var bs := Basis(Vector3.UP, atan2(-(c - a).z, (c - a).x))
		b.box("stone_blocks", mid + Vector3(0, 1.1, 0), Vector3(length, 2.2, 0.6), bs)
		b.box("roof", mid + Vector3(0, 2.32, 0), Vector3(length + 0.3, 0.16, 1.0), bs)
		b.box("roof", mid + Vector3(0, 2.46, 0), Vector3(length + 0.3, 0.16, 0.5), bs)
		Kit.solid(self, mid + Vector3(0, 1.2, 0), Vector3(length, 2.4, 0.7), atan2(-(c - a).z, (c - a).x))
	# Gate posts at the front opening.
	for sx in [-1.0, 1.0]:
		b.box("lacquer", Vector3(sx * 5.3, 1.9, 19), Vector3(0.5, 3.8, 0.5))
		b.box("stone", Vector3(sx * 5.3, 0.2, 19), Vector3(0.9, 0.4, 0.9))
	b.box("wood", Vector3(0, 3.95, 19), Vector3(12.0, 0.4, 0.5))
	b.box("gold", Vector3(0, 3.95, 19), Vector3(11.4, 0.07, 0.53))
	b.xf = Transform3D(Basis.IDENTITY, Vector3(0, 0, 19))
	for i in 9:
		_bracket(b, Vector3(-5.3 + i * 1.325, 4.15, 0), 0.75)
	for side in [-1, 1]:
		_roof_side(b, side, 4.5, 0.85, 0.0, 1.55, 13.6, 0.6, false)
	_ridge(b, 5.38, 13.0, 0.85)
	b.xf = Transform3D.IDENTITY
	b.box("gold", Vector3(0, 3.35, 19.1), Vector3(2.56, 0.86, 0.08))
	b.box("lacquer", Vector3(0, 3.35, 19.1), Vector3(2.4, 0.7, 0.1))
	b.instance(self, "Walls")
	var sign := Label3D.new()
	sign.text = "青川镇"
	sign.font = load("res://assets/fonts/MaShanZheng-Regular.ttf")
	sign.font_size = 96
	sign.pixel_size = 0.0045
	sign.modulate = Color(0.95, 0.78, 0.4)
	sign.outline_size = 0
	sign.position = Vector3(0, 3.35, 19.17)
	sign.rotation.y = 0.0
	add_child(sign)
	var sign2 := sign.duplicate()
	sign2.position = Vector3(0, 3.35, 19.03)
	sign2.rotation.y = PI
	add_child(sign2)

# ---------------------------------------------------------------- lights and lanterns
func _paper_lantern(parent: Node3D, p: Vector3, r: float, red: bool, lit := true) -> void:
	var b := Kit.Batch.new()
	var prof := []
	for i in 9:
		var a := -PI * 0.5 + PI * i / 8.0
		prof.append(Vector2(maxf(0.02, cos(a) * r), (sin(a) + 1.0) * r * 1.15))
	b.lathe("silk_red" if red else "silk_ivory", p + Vector3(0, -r * 2.3, 0), prof, 14)
	b.cyl("gold", p + Vector3(0, -r * 2.3 - 0.04, 0), r * 0.5, 0.08, 10)
	b.cyl("gold", p + Vector3(0, -0.08, 0), r * 0.45, 0.08, 10)
	b.cyl("iron", p + Vector3(0, -0.02, 0), 0.015, 0.3, 4)
	if r > 0.2:
		# Painted hoops and a hanging silk tassel, batched with the lantern.
		for i in [2, 4, 6]:
			var y := p.y - r * 2.3
			var band: Vector2 = prof[i]
			b.lathe("lacquer", Vector3(p.x, y + band.y, p.z), [Vector2(band.x + 0.004, -0.009), Vector2(band.x + 0.004, 0.009)], 14)
		b.cyl("gold", p - Vector3.UP * (r * 2.3 + 0.13), 0.024, 0.1, 6)
		b.lathe("lacquer", p - Vector3.UP * (r * 2.3 + 0.36), [Vector2(0.06, 0), Vector2(0.025, 0.24)], 8)
	var mi := b.instance(parent, "Lantern")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not lit:
		return
	var l := OmniLight3D.new()
	l.position = p + Vector3(0, -r * 1.2, 0)
	l.light_color = Color(1.0, 0.55, 0.28) if red else Color(1.0, 0.68, 0.38)
	l.light_energy = 0.8
	l.omni_range = 6.5
	l.omni_attenuation = 1.4
	l.light_volumetric_fog_energy = 0.6
	parent.add_child(l)
	lamp_lights.append(l)

func _lamp_post(p: Vector3) -> void:
	var b := Kit.Batch.new()
	b.box("stone", p + Vector3(0, 0.15, 0), Vector3(0.7, 0.3, 0.7))
	b.box("lacquer", p + Vector3(0, 1.55, 0), Vector3(0.24, 2.5, 0.24))
	b.box("wood", p + Vector3(0, 2.86, 0), Vector3(0.34, 0.12, 0.34))
	b.box("lacquer", p + Vector3(0.36, 2.7, 0), Vector3(0.8, 0.09, 0.09))
	b.instance(self, "Post")
	_paper_lantern(self, p + Vector3(0.68, 2.62, 0), 0.26, false)
	Kit.solid(self, p + Vector3(0, 1.4, 0), Vector3(0.6, 2.8, 0.6))

func _stone_lantern(p: Vector3) -> void:
	var b := Kit.Batch.new()
	b.lathe("stone", p, [Vector2(0, 0), Vector2(0.55, 0), Vector2(0.55, 0.18), Vector2(0.38, 0.3), Vector2(0.18, 0.36),
		Vector2(0.15, 1.05), Vector2(0.38, 1.12), Vector2(0.4, 1.2), Vector2(0, 1.2)], 8)
	# Fire box with openings.
	for k in 4:
		var bs := Basis(Vector3.UP, k * PI * 0.5)
		b.box("stone", p + bs * Vector3(0.26, 1.5, 0.26), Vector3(0.1, 0.6, 0.1), bs)
	b.box("paper", p + Vector3(0, 1.5, 0), Vector3(0.36, 0.48, 0.36))
	# Four-sided roof with upturned tips.
	b.eaves("stone", p + Vector3(0, 1.82, 0), 6, 0.07, 0.72, 0.44, 0.02, 0.15, 0.0, "", 4, 3, "stone")
	b.lathe("stone", p + Vector3(0, 2.24, 0), [Vector2(0, 0), Vector2(0.09, 0.02), Vector2(0.12, 0.12), Vector2(0.0, 0.3)], 8)
	b.instance(self, "StoneLantern")
	var l := OmniLight3D.new()
	l.position = p + Vector3(0, 1.5, 0)
	l.light_color = Color(1.0, 0.62, 0.32)
	l.light_energy = 0.85
	l.omni_range = 5.0
	add_child(l)
	lamp_lights.append(l)
	Kit.solid_cyl(self, p, 0.5, 2.4)

# ---------------------------------------------------------------- market
## Woven lip, low tray and loose fruit share the stall's material batches.
func _produce(b: Kit.Batch, center: Vector3, rotation: float, full: bool) -> void:
	b.xf = Transform3D(Basis(Vector3.UP,rotation).scaled(Vector3(1.0,1.0,0.67)),center)
	b.lathe("hemp",Vector3.ZERO,[Vector2(0.0,0),Vector2(0.27,0),Vector2(0.345,0.092),
		Vector2(0.326,0.092),Vector2(0.265,0.022),Vector2(0,0.022)],18)
	for row in 3:
		var y := 0.025 + row*0.033
		var r := 0.295 + row*0.027
		b.lathe("wood_old" if row < 2 else "hemp",Vector3.ZERO,[Vector2(r-0.01,y-0.011),
			Vector2(r+0.006,y),Vector2(r,y+0.011),Vector2(r-0.025,y+0.01)],18)
	for i in 18:
		var dir := Vector3(sin(TAU*i/18),0,cos(TAU*i/18))
		b.rod("hemp",dir*0.281,dir*0.348+Vector3.UP*0.1,0.009,0.009,4)
	b.xf = Transform3D.IDENTITY
	var places := [Vector3.ZERO]
	for i in 7:
		var angle := TAU*i/7.0 + rotation
		if not full and cos(angle) > 0.55:
			continue
		places.append(Vector3(sin(angle)*0.218,0,cos(angle)*0.127))
	if full:
		places.append_array([Vector3(-0.084,0.115,0.041),Vector3(0.085,0.111,-0.047)])
	for i in places.size():
		var r := 0.072 + 0.009*sin(23*i + center.x)
		var pos: Vector3 = center + places[i] + Vector3.UP * 0.022
		var fruit := "gourd" if full != (i in [1,5]) else "lacquer"
		b.lathe(fruit,pos,[Vector2(0.4*r,0),Vector2(r,r*0.85),Vector2(0.86*r,r*1.61),
			Vector2(r*0.45,r*1.95),Vector2(0,r*1.84)],9)
		b.rod("pine",pos+Vector3.UP*r*1.82,pos+Vector3(sin(i*3.7)*0.036,r*2.32,0.019),0.011,0.003,4)

func _stall(p: Vector3, rot: float, cloth: String) -> void:
	var root := Node3D.new()
	root.position = p
	root.rotation.y = rot
	add_child(root)
	var b := Kit.Batch.new()
	var w := 3.2
	var d := 1.8
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var hgt := 2.55 if sz < 0 else 2.25
			b.box("wood_old", Vector3(sx * w * 0.5, hgt * 0.5, sz * d * 0.5), Vector3(0.1, hgt, 0.1))
	b.box("planks", Vector3(0, 0.88, 0), Vector3(w - 0.1, 0.08, d * 0.7))
	b.box("wood_old", Vector3(0, 0.45, 0.25), Vector3(w - 0.2, 0.06, 0.06))
	# Sagging cloth canopy.
	var nx := 10
	var nz := 6
	var grid := []
	for i in nx + 1:
		var row := []
		for j in nz + 1:
			var u := float(i) / nx
			var v := float(j) / nz
			var x := (u - 0.5) * (w + 0.5)
			var z := (v - 0.5) * (d + 0.6)
			var y := lerpf(2.6, 2.28, v) - 0.14 * sin(u * PI) * sin(v * PI)
			row.append(Vector3(x, y, z))
		grid.append(row)
	for i in nx:
		for j in nz:
			var a: Vector3 = grid[i][j]
			var c: Vector3 = grid[i + 1][j]
			var e: Vector3 = grid[i + 1][j + 1]
			var f: Vector3 = grid[i][j + 1]
			var n := (c - a).cross(f - a).normalized()
			if n.y < 0:
				n = -n
			b.quad(cloth, [a, c, e, f], [n, n, n, n], [Vector2(i, j) / 4.0, Vector2(i + 1, j) / 4.0, Vector2(i + 1, j + 1) / 4.0, Vector2(i, j + 1) / 4.0])
	# Front valance.
	for i in nx:
		var a2: Vector3 = grid[i][nz]
		var c2: Vector3 = grid[i + 1][nz]
		preload("res://scripts/scenery.gd").valance(b, cloth, a2, c2, "flag_red" if cloth == "cloth_yellow" else "cloth_blue")
	# The tea house and fruit seller share the frame, with different displays.
	var tea := cloth == "cloth"
	for x: float in [-1.6,1.6]:
		for j in 4:
			b.cyl("hemp", Vector3(x,1.7+j*0.032,0.9), 0.082,0.029,8)
	if tea:
		b.box("wood", Vector3(-0.42,0.94,0.43), Vector3(1.86,0.04,0.33))
		for i in 6:
			var pos := Vector3(-1.15 + i * 0.29,0.96,0.43)
			b.lathe("porcelain", pos, [Vector2(0.052,0),Vector2(0.084,0.11),Vector2(0.072,0.11),
				Vector2(0.055,0.025),Vector2(0.0,0.025)],10)
			b.cyl("indigo", pos + Vector3.UP*0.085,0.08,0.012,10)
	else:
		_produce(b, Vector3(-0.89,0.92,0.367), 0.12, true)
		_produce(b, Vector3(-0.096,0.92,0.388), -0.18, false)
	b.instance(root, "Stall")
	# Wares on the table.
	_prop(root, "ceramic_vase_02", Vector3(-1.1, 0.92, 0), 0.4, 1.0)
	_prop(root, "ceramic_vase_04", Vector3(-0.6, 0.92, -0.1), 1.2, 1.0)
	_prop(root, "ceramic_vase_04" if tea else "food_pears_asian_01", Vector3(0.2, 0.92, 0.05), 0.0, 0.73 if tea else 1.0)
	_prop(root, "wicker_basket_01", Vector3(0.95, 0.92, 0.0), 0.3, 0.8)
	_prop(root, "wooden_bowl_01", Vector3(0.45, 0.92, -0.25), 0.0, 1.0)
	_prop(root, "chinese_stool", Vector3(0.6, 0, -1.4), 0.3, 1.0)
	Kit.solid(root, Vector3(0, 0.6, 0), Vector3(w, 1.2, d * 0.75))

# The well has a recessed mortar bed. Each course of facing stones overlaps
# the joints below. Their bevels catch sunlight without changing collision.
func _well_stones(b: Kit.Batch, p: Vector3) -> void:
	b.lathe("dark", p, [Vector2(1.045, 0), Vector2(1.045, 0.89), Vector2(0.865, 0.89),
		Vector2(0.865, 0.3), Vector2(0, 0.3)], 32)
	var count := 16
	for row in 4:
		var cap := row == 3
		var key := "coping" if cap else "granite"
		var y := 0.236 * row + 0.008
		var top := y + 0.224
		var cut := 0.027 if cap else 0.017
		for i in count:
			var a := (i + 0.5 * (row % 2)) * TAU / count
			var gap := 0.008
			var l := Vector3(cos(a + gap), 0, sin(a + gap))
			var r := Vector3(cos(a + TAU / count - gap), 0, sin(a + TAU / count - gap))
			var out := (l + r).normalized()
			var outer := 1.17 if cap else 1.1 + 0.014 * sin(7.0 * i + 2.0 * row)
			var inner := 0.81 if cap else 0.84
			var section := [Vector2(outer - cut, y), Vector2(outer, y + cut),
				Vector2(outer, top - cut), Vector2(outer - cut, top),
				Vector2(inner + cut, top), Vector2(inner, top - cut), Vector2(inner, y)]
			var offset := Vector2(i * 0.39, row * 0.37)
			var along := (r - l).normalized()
			var length := 0.0
			for j in section.size() - 1:
				var u: Vector2 = section[j]
				var v: Vector2 = section[j + 1]
				var n := (out * (v.y - u.y) - Vector3.UP * (v.x - u.x)).normalized()
				var q := [p + l * u.x + Vector3.UP * u.y, p + r * u.x + Vector3.UP * u.y,
					p + r * v.x + Vector3.UP * v.y, p + l * v.x + Vector3.UP * v.y]
				# Wrap the stone texture over the bevels at constant scale.
				var uv := []
				var next := length + u.distance_to(v)
				for k in 4:
					var rel: Vector3 = q[k] - p
					uv.append(offset + Vector2(rel.dot(along), -length if k < 2 else -next) / Kit.tile(key))
				length = next
				b.quad(key, q, [n, n, n, n], uv)

func _well(p: Vector3) -> void:
	var b := Kit.Batch.new()
	_well_stones(b, p)
	b.cyl("water_dark", p + Vector3.UP * 0.31, 0.85, 0.012, 24)
	for sx in [-1.0, 1.0]:
		b.box("wood_old", p + Vector3(sx * 1.0, 1.4, 0), Vector3(0.16, 2.0, 0.16))
	b.xf = Transform3D(Basis.IDENTITY, p)
	for side in [-1, 1]:
		_roof_side(b, side, 2.36, 0.42, 0.0, 0.88, 2.9, 0.2, false)
	_ridge(b, 2.8, 2.6, 0.42)
	b.xf = Transform3D.IDENTITY
	# Axle, iron collars, hemp winding, hanging line and crank.
	var hub := p + Vector3.UP * 1.82
	b.rod("wood", hub + Vector3.LEFT * 1.13, hub + Vector3.RIGHT * 1.29, 0.092, 0.092, 14)
	for side in [-1.0, 1.0]:
		b.rod("iron", hub + Vector3.RIGHT * side * 0.78, hub + Vector3.RIGHT * side * 0.9, 0.12, 0.12, 12)
		b.box("iron", p + Vector3(side, 1.12, 0), Vector3(0.185, 0.08, 0.185))
	for i in 9:
		var a := hub + Vector3.RIGHT * (i - 4.5) * 0.036
		b.rod("hemp", a, a + Vector3.RIGHT * 0.034, 0.122, 0.122, 12)
	b.rod("hemp", hub + Vector3.BACK * 0.108, p + Vector3(0, 0.29, 0.108), 0.016, 0.016)
	var lever := hub + Vector3.RIGHT * 1.23
	b.rod("iron", lever, lever + Vector3.DOWN * 0.37, 0.046, 0.036)
	b.rod("wood", lever + Vector3.DOWN * 0.37, lever + Vector3(0.26, -0.37, 0), 0.046, 0.044)
	b.instance(self, "Well")
	Kit.solid_cyl(self, p, 1.2, 1.0)
	_prop(self, "wooden_bucket_01", p + Vector3(1.4, 0, 0.6), 0.5, 1.0)

func _dummy(p: Vector3) -> void:
	var d := TrainingDummy.new()
	d.name = "TrainingDummy"
	d.position = p
	add_child(d)

func _rack(p: Vector3, rot: float) -> void:
	var root := Node3D.new()
	root.position = p
	root.rotation.y = rot
	add_child(root)
	var b := Kit.Batch.new()
	for sx in [-1.0, 1.0]:
		b.box("wood", Vector3(sx * 1.0, 0.9, 0), Vector3(0.12, 1.8, 0.12))
	b.box("wood", Vector3(0, 1.75, 0), Vector3(2.2, 0.12, 0.14))
	b.box("wood", Vector3(0, 0.35, 0), Vector3(2.2, 0.1, 0.3))
	for i in 5:
		var x := -0.8 + i * 0.4
		b.cyl("wood_old", Vector3(x, 0.4, 0.05), 0.025, 1.8, 6)
		b.lathe("steel", Vector3(x, 2.2, 0.05), [Vector2(0.0, 0.0), Vector2(0.045, 0.02), Vector2(0.03, 0.22), Vector2(0.0, 0.3)], 4)
		b.box("paper_red", Vector3(x, 2.15, 0.05), Vector3(0.1, 0.08, 0.1))
	b.instance(root, "Rack")
	Kit.solid(root, Vector3(0, 0.9, 0), Vector3(2.2, 1.8, 0.4))

# ---------------------------------------------------------------- trees
func _foliage_mat(tex: String, backlight: Color) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://scripts/foliage.gdshader")
	sm.set_shader_parameter("albedo_tex", load(tex))
	sm.set_shader_parameter("backlight", backlight)
	return sm

func _tree(p: Vector3, kind) -> void:
	# kind: true/"blossom" cherry, false/"broad" broadleaf, "willow" weeping willow.
	if typeof(kind) == TYPE_BOOL:
		kind = "blossom" if kind else "broad"
	var b := Kit.Batch.new()
	var tips: Array = []
	var trunk_h: float = {"blossom": rng.randf_range(1.6, 2.2), "broad": rng.randf_range(2.6, 3.6), "willow": rng.randf_range(2.4, 3.0)}[kind]
	var r0: float = {"blossom": 0.3, "broad": 0.36, "willow": 0.34}[kind]
	var dir := (Vector3.UP + Vector3(rng.randf_range(-0.18, 0.18), 0, rng.randf_range(-0.18, 0.18))).normalized()
	_grow(b, tips, p, dir, trunk_h, r0, 0, kind)
	b.instance(self, "Tree")
	var centre := Vector3.ZERO
	for t in tips:
		centre += t[0]
	centre /= max(1, tips.size())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var crown_r := 0.0
	for t in tips:
		crown_r = maxf(crown_r, (t[0] - centre).length())
	for t in tips:
		var tp: Vector3 = t[0]
		if kind == "willow":
			for k in 2:
				var ang := rng.randf_range(0, TAU)
				var L := rng.randf_range(2.2, 3.6)
				_strand(st, tp + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)), ang, L, rng.randf_range(0.6, 0.9), centre)
		else:
			var cnt := 4 if kind == "blossom" else 5
			for k in cnt:
				var c: Vector3 = tp + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.25, 0.45), rng.randf_range(-0.5, 0.5))
				var sz := rng.randf_range(0.9, 1.45) * (1.0 if kind == "blossom" else 1.15)
				_card(st, c, sz, centre, crown_r)
	st.generate_tangents()
	var fm := MeshInstance3D.new()
	fm.mesh = st.commit()
	fm.material_override = {"blossom": blossom_mat, "broad": leaf_mat, "willow": willow_mat}[kind]
	fm.name = "Foliage"
	add_child(fm)
	Kit.solid_cyl(self, p, 0.35, 2.5)

func _grow(b: Kit.Batch, tips: Array, a: Vector3, dir: Vector3, length: float, r: float, depth: int, kind: String) -> void:
	# A gently bending limb made of a few segments, then 2 to 4 children.
	var segs := 3 if depth < 2 else 2
	var pos := a
	var d := dir
	var rr := r
	var r_end := r * 0.62
	for i in segs:
		var bend := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 0.3), rng.randf_range(-1, 1)) * (0.22 if depth > 0 else 0.1)
		if kind == "willow" and depth >= 1:
			bend += Vector3.DOWN * 0.25 * (depth)      # arching limbs
		d = (d + bend).normalized()
		var nxt := pos + d * length / segs
		var r1 := lerpf(r, r_end, float(i + 1) / segs)
		_branch(b, pos, nxt, rr, r1)
		if depth >= 2 and i > 0:
			tips.append([nxt])
		pos = nxt
		rr = r1
	var max_depth := 3 if kind != "willow" else 3
	if depth >= max_depth:
		tips.append([pos])
		return
	var n := rng.randi_range(2, 3) if depth > 0 else rng.randi_range(3, 4)
	var spread: float = {"blossom": 0.95, "broad": 0.6, "willow": 0.8}[kind]
	var base_ang := rng.randf_range(0, TAU)
	for k in n:
		var az := base_ang + TAU * k / n + rng.randf_range(-0.4, 0.4)
		var side := Vector3(cos(az), 0, sin(az))
		var cd := (d * (1.0 - spread * 0.6) + side * spread + Vector3.UP * (0.25 if kind == "blossom" else 0.45)).normalized()
		var cl := length * rng.randf_range(0.62, 0.8) * (1.25 if depth == 0 and kind == "blossom" else 1.0)
		_grow(b, tips, pos, cd, cl, r_end * rng.randf_range(0.75, 0.95), depth + 1, kind)

func _branch(b: Kit.Batch, a: Vector3, c: Vector3, r0: float, r1: float) -> void:
	var dir := c - a
	var length := dir.length()
	var y := dir / length
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	var old := b.xf
	b.xf = Transform3D(Basis(x, y, z), a)
	b.lathe("bark", Vector3.ZERO, [Vector2(0, -0.05), Vector2(r0, -0.05), Vector2(r0 * 0.9, length * 0.3), Vector2(r1, length + 0.05), Vector2(0, length + 0.05)], 7)
	b.xf = old

func _card(st: SurfaceTool, c: Vector3, s: float, centre: Vector3, crown_r: float) -> void:
	# Two crossed quads facing roughly outward from the crown; normals bent
	# outward like a sphere so the crown shades softly. COLOR.r = ambient
	# occlusion (darker deep inside and underneath), COLOR.g = sway weight.
	var out := (c - centre)
	var depth := clampf(out.length() / maxf(crown_r, 0.5), 0.0, 1.0)
	out = out.normalized() if out.length() > 0.01 else Vector3.UP
	var occl := clampf(0.35 + 0.55 * depth + 0.15 * out.y, 0.25, 1.0)
	var bs := Basis.looking_at(-out + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5)), Vector3.UP)
	bs = bs * Basis(Vector3.FORWARD, rng.randf_range(0, TAU))
	for k in 2:
		var kb := bs * Basis(Vector3.UP, PI * 0.5 * k + rng.randf_range(-0.3, 0.3))
		var u := kb.x * s * 0.5
		var v := kb.y * s * 0.5
		var pts := [c - u - v, c + u - v, c + u + v, c - u + v]
		var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for i in [0, 1, 2, 0, 2, 3]:
			var vn: Vector3 = ((pts[i] - centre).normalized() * 0.75 + kb.z * 0.25).normalized()
			st.set_normal(vn)
			st.set_uv(uvs[i])
			st.set_color(Color(occl, 1.0, 0, 1))
			st.add_vertex(pts[i])

func _strand(st: SurfaceTool, top: Vector3, ang: float, L: float, w: float, centre: Vector3) -> void:
	# A hanging willow curtain: a tall quad that sways most at its tip.
	var side := Vector3(cos(ang), 0, sin(ang)) * w * 0.5
	var out := (top - centre)
	out.y = 0
	out = out.normalized() if out.length() > 0.01 else Vector3.FORWARD
	var bottom := top + Vector3.DOWN * L + out * 0.35
	var pts := [top - side, top + side, bottom + side, bottom - side]
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var sway := [0.0, 0.0, 1.0, 1.0]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_normal((out + Vector3.UP * 0.3).normalized())
		st.set_uv(uvs[i])
		st.set_color(Color(0.8 if i < 2 else 0.6, sway[i] * 3.0, 0, 1))
		st.add_vertex(pts[i])

# ---------------------------------------------------------------- town life
# One shared mesh for each cut, including the flared mouth and cord.
var _sack_meshes := {}

func _sack_mesh(tall: bool) -> ArrayMesh:
	if _sack_meshes.has(tall):
		return _sack_meshes[tall]
	var b := Kit.Batch.new()
	b.lathe("cloth", Vector3.ZERO, [Vector2(0.0,0), Vector2(0.21,0), Vector2(0.292,0.067),
		Vector2(0.305,0.18), Vector2(0.265,0.29), Vector2(0.078,0.369), Vector2(0.065,0.414),
		Vector2(0.116,0.471), Vector2(0.086,0.464), Vector2(0.0,0.428)], 14)
	for i in 3:
		b.cyl("hemp", Vector3(0,0.367 + i*0.016,0), 0.09-i*0.004,0.014,10)
	b.rod("hemp", Vector3(0.07,0.39,0), Vector3(0.225,0.316,0.08),0.012,0.008,5)
	var mesh := b.build()
	var fabric := StandardMaterial3D.new()
	fabric.albedo_color = Color("a99978") if tall else Color("8d7857")
	fabric.roughness = 0.95
	fabric.normal_enabled = true
	fabric.normal_texture = WuxiaBody._fabric_normal()
	fabric.normal_scale = 1.2
	fabric.uv1_scale = Vector3(4, 4, 4)
	mesh.surface_set_material(0, fabric)
	_sack_meshes[tall] = mesh
	return mesh

func _sack(parent: Node3D, p: Vector3, rot: float, s := 1.0, loaded := false) -> void:
	var mi := MeshInstance3D.new()
	var tall := sin(rot*2.0 + p.x*7.0) > 0.0
	mi.mesh = _sack_mesh(tall)
	mi.position = p
	mi.rotation = Vector3(rng.randf_range(-0.15,0.15), rot, rng.randf_range(-0.15,0.15))
	mi.scale = Vector3(1.04 if tall else 1.15, 1.11 if tall else 1.0, 0.84) * s
	if loaded:
		mi.scale *= Vector3(1.055,0.83,1.13)
	parent.add_child(mi)

func _sack_pile(p: Vector3, rot: float, n: int) -> void:
	var root := Node3D.new()
	root.position = p
	root.rotation.y = rot
	add_child(root)
	var spots := [Vector3(0, 0, 0), Vector3(0.55, 0, 0.05), Vector3(-0.5, 0, 0.1), Vector3(0.28, 0.4, 0.04), Vector3(-0.24, 0.4, 0.08), Vector3(0.02, 0.78, 0.06)]
	for i in mini(n, spots.size()):
		var loaded := (n >= 4 and i in [0,1]) or (n >= 5 and i == 2)
		var lift := Vector3.DOWN * (0.07 if i >= 3 else 0.0)
		_sack(root, spots[i] + lift, rng.randf_range(-0.4, 0.4), 1.0, loaded)
	Kit.solid(self, p + Vector3(0, 0.4, 0), Vector3(1.5, 0.8, 0.7), rot)

func _cart(p: Vector3, rot: float) -> void:
	var root := Node3D.new()
	root.position = p
	root.rotation.y = rot
	add_child(root)
	var b := Kit.Batch.new()
	b.box("wood_old", Vector3(0, 0.62, 0), Vector3(1.0, 0.06, 1.7))
	for sx in [-1.0, 1.0]:
		b.box("wood_old", Vector3(sx * 0.5, 0.78, 0), Vector3(0.05, 0.3, 1.7))
		b.box("wood", Vector3(sx * 0.36, 0.58, 1.7), Vector3(0.07, 0.07, 2.0), Basis(Vector3.RIGHT, -0.12))
	b.box("wood_old", Vector3(0, 0.78, -0.85), Vector3(1.0, 0.3, 0.05))
	b.box("wood", Vector3(0, 0.5, -0.1), Vector3(1.35, 0.06, 0.06))
	for sx in [-1.0, 1.0]:
		# Wheels: build upright around Y, then turn onto the axle with the batch transform.
		b.xf = Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(sx * 0.66, 0.5, -0.1))
		b.lathe("wood", Vector3.ZERO, [Vector2(0.0, -0.04), Vector2(0.44, -0.04), Vector2(0.5, -0.03), Vector2(0.5, 0.03), Vector2(0.44, 0.04), Vector2(0.0, 0.04)], 18)
		b.xf = Transform3D.IDENTITY
		for k in 6:
			b.box("wood_old", Vector3(sx * 0.69, 0.5, -0.1), Vector3(0.04, 0.9, 0.05), Basis(Vector3.RIGHT, PI * k / 6.0))
	b.instance(root, "Cart")
	_sack(root, Vector3(0.1, 0.65, 0.2), 0.3, 1.0, true)
	_sack(root, Vector3(-0.15, 0.65, -0.35), 1.2, 1.0, true)
	_sack(root, Vector3(0.0, 0.92, -0.05), 2.0)
	Kit.solid(self, p + Vector3(0, 0.6, 0), Vector3(1.4, 1.2, 1.9), rot)

func _banner(p: Vector3, rot: float, text: String, cloth: Color) -> void:
	# A shop sign: a pole with a hanging cloth panel bearing one character.
	var root := Node3D.new()
	root.position = p
	root.rotation.y = rot
	root.scale = Vector3.ONE * 1.25
	add_child(root)
	var b := Kit.Batch.new()
	b.cyl("wood", Vector3(0, 1.75, 0), 0.06, 3.5, 8)
	b.box("wood", Vector3(0.45, 3.35, 0), Vector3(0.95, 0.06, 0.06))
	b.cyl("iron", Vector3(0.45, 3.35, 0), 0.008, 0.02, 4)
	b.instance(root, "BannerPole")
	var m := StandardMaterial3D.new()
	m.albedo_color = cloth
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.normal_enabled = true
	m.normal_texture = WuxiaBody._fabric_normal()
	m.uv1_scale = Vector3(3, 6, 1)
	var panel := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.55, 1.5)
	pm.orientation = PlaneMesh.FACE_X
	pm.subdivide_depth = 6
	panel.mesh = pm
	panel.material_override = m
	panel.position = Vector3(0.62, 2.55, 0)
	panel.rotation.y = PI * 0.5
	root.add_child(panel)
	for side in [1.0, -1.0]:
		var lb := Label3D.new()
		lb.text = text
		lb.font = load("res://assets/fonts/MaShanZheng-Regular.ttf")
		lb.font_size = 140
		lb.pixel_size = 0.0026
		lb.modulate = Color(0.95, 0.9, 0.78) if cloth.get_luminance() < 0.4 else Color(0.12, 0.08, 0.06)
		lb.outline_size = 0
		lb.position = Vector3(0.62, 2.6, 0.012 * side)
		lb.rotation.y = 0.0 if side > 0 else PI
		lb.shaded = true
		root.add_child(lb)
	var trim := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.58, 0.05, 0.03)
	trim.mesh = bm
	trim.material_override = Kit.mat("gold")
	trim.position = Vector3(0.62, 3.3, 0)
	root.add_child(trim)

func _lantern_string(a: Vector3, c: Vector3, n: int) -> void:
	# A rope sagging between two points with small paper lanterns hung on it.
	var b := Kit.Batch.new()
	var prev := a
	var pts := []
	for i in 17:
		var t := float(i) / 16.0
		var p := a.lerp(c, t) + Vector3.DOWN * 0.55 * (1.0 - pow(2.0 * t - 1.0, 2.0))
		pts.append(p)
	for i in 16:
		_rope(b, pts[i], pts[i + 1])
	b.instance(self, "Rope")
	for k in n:
		var t := (k + 1.0) / (n + 1.0)
		var p := a.lerp(c, t) + Vector3.DOWN * 0.55 * (1.0 - pow(2.0 * t - 1.0, 2.0))
		_paper_lantern(self, p, 0.13, k % 2 == 0, k == n / 2)

func _rope(b: Kit.Batch, a: Vector3, c: Vector3) -> void:
	var d := c - a
	var y := d.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	b.box("dark", (a + c) * 0.5, Vector3(0.02, d.length() + 0.01, 0.02), Basis(x, y, z))

func _laundry(a: Vector3, c: Vector3) -> void:
	var b := Kit.Batch.new()
	for p in [a, c]:
		b.cyl("wood_old", p + Vector3(0, 1.1, 0), 0.05, 2.2, 6)
	_rope(b, a + Vector3(0, 2.1, 0), c + Vector3(0, 2.1, 0))
	b.instance(self, "LaundryLine")
	var cols := [Color(0.82, 0.8, 0.74), Color(0.32, 0.42, 0.55), Color(0.7, 0.36, 0.3), Color(0.86, 0.84, 0.78)]
	for k in 4:
		var t := (k + 0.6) / 4.6
		var p := a.lerp(c, t) + Vector3(0, 2.1 - 0.06 - 0.45, 0)
		var m := StandardMaterial3D.new()
		m.albedo_color = cols[k]
		m.roughness = 0.9
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.normal_enabled = true
		m.normal_texture = WuxiaBody._fabric_normal()
		var cl := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(rng.randf_range(0.6, 0.9), 0.9)
		pm.orientation = PlaneMesh.FACE_Z
		cl.mesh = pm
		cl.material_override = m
		cl.position = p
		cl.look_at_from_position(p, p + (c - a).normalized().cross(Vector3.UP), Vector3.UP)
		cl.rotate_object_local(Vector3.UP, PI * 0.5)
		add_child(cl)

func _bamboo_bundle(p: Vector3, rot: float) -> void:
	var b := Kit.Batch.new()
	var basis := Basis(Vector3.UP, rot) * Basis(Vector3.RIGHT, -0.22)
	for i in 9:
		var o := Vector3(rng.randf_range(-0.18, 0.18), 0, rng.randf_range(-0.08, 0.08))
		var h := rng.randf_range(2.6, 3.4)
		var old := b.xf
		b.xf = Transform3D(basis, p + Vector3(0, 0, 0))
		b.cyl("bamboo", o + Vector3(0, h * 0.5, 0), rng.randf_range(0.025, 0.04), h, 6)
		b.xf = old
	b.instance(self, "Bamboo")

func _ground_petals(c: Vector3, r: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	q.orientation = PlaneMesh.FACE_Y
	mm.mesh = q
	mm.instance_count = 260
	for i in mm.instance_count:
		var a := rng.randf_range(0, TAU)
		var d := r * sqrt(rng.randf())
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * rng.randf_range(0.7, 1.4)), c + Vector3(cos(a) * d, 0.012, sin(a) * d)))
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/gen/petal.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.albedo_color = Color(1.0, 0.86, 0.9)
	m.roughness = 0.8
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _clutter() -> void:
	_cart(Vector3(-11.5, 0, 9.8), 0.65)
	_sack_pile(Vector3(-9.3, 0, -7.2), 0.15, 5)
	_sack_pile(Vector3(10.4, 0, -7.6), -0.2, 4)
	_sack_pile(Vector3(-12.4, 0, -2.6), 1.5, 3)
	_banner(Vector3(-2.4, 0, -8.7), 0.0, "酒", Color(0.62, 0.12, 0.1))
	_banner(Vector3(5.4, 0, -8.7), 0.0, "茶", Color(0.2, 0.3, 0.42))
	_banner(Vector3(-12.9, 0, 3.0), -PI * 0.5, "药", Color(0.86, 0.82, 0.7))
	_banner(Vector3(13.9, 0, -1.4), PI * 0.5, "武", Color(0.14, 0.12, 0.1))
	_lantern_string(Vector3(-3.6, 3.35, -7.2), Vector3(10.6, 3.35, -7.6), 9)
	_lantern_string(Vector3(-11.6, 3.35, -4.0), Vector3(-3.6, 3.35, -7.2), 5)
	_laundry(Vector3(6.0, 0, 13.4), Vector3(10.6, 0, 11.6))
	_bamboo_bundle(Vector3(-13.0, 0, -5.4), PI * 0.5)
	_bamboo_bundle(Vector3(19.2, 0, 4.2), -PI * 0.5)
	for t in [Vector3(-19.5, 0, -14.5), Vector3(12.5, 0, -17.5), Vector3(20.0, 0, -11.5),
			Vector3(-21.0, 0, 9.5), Vector3(19.5, 0, 14.0), Vector3(-1.5, 0, -18.5), Vector3(-6.5, 0, 13.0)]:
		_ground_petals(t, 3.2)
	var items := [
		["ceramic_vase_02", Vector3(-12.7, 0, -0.6), 0.0], ["ceramic_vase_04", Vector3(-12.6, 0, 0.1), 0.4],
		["ceramic_pot", Vector3(-12.9, 0, -1.2), 1.0], ["antique_ceramic_vase_01", Vector3(13.2, 0, 7.4), 0.2],
		["cask", Vector3(12.3, 0, 7.0), 0.7], ["wooden_crate_02", Vector3(-17.6, 0, -8.2), 0.3],
		["wooden_crate_01", Vector3(-17.0, 0, -7.0), 1.2], ["cask", Vector3(-18.4, 0, -6.9), 0.0],
		["wooden_bucket_01", Vector3(3.3, 0, 2.6), 0.0], ["wooden_stool_01", Vector3(5.2, 0, 3.6), 0.6],
		["wooden_stool_02", Vector3(-7.0, 0, 2.5), 0.2], ["chinese_screen_panels", Vector3(-9.6, 0, -8.6), 0.0],
		["wicker_basket_01", Vector3(-10.4, 0, -7.0), 0.0], ["wicker_basket_01", Vector3(9.4, 0, -6.6), 1.0],
		["potted_plant_01", Vector3(-12.8, 0, 1.6), 0.0], ["ceramic_vase_03", Vector3(13.8, 0, -5.8), 2.0],
		["chinese_console_table", Vector3(-12.6, 0, 6.0), PI * 0.5],
		["brass_pot_01", Vector3(-6.0, 0.6, 3.25), 0.0], ["wooden_bowl_01", Vector3(-5.7, 0.6, 3.7), 0.0],
		["food_pears_asian_01", Vector3(-6.4, 0.93, -7.5), 0.0], ["food_pears_asian_01", Vector3(-5.6, 0.93, -7.6), 1.0],
		["wooden_bowl_01", Vector3(7.4, 0.93, -6.9), 0.0], ["ceramic_vase_01", Vector3(8.4, 0.93, -7.0), 0.0],
	]
	for it in items:
		_prop(self, it[0], it[1], it[2], 1.0)
		if it[1].y < 0.1 and not String(it[0]).begins_with("potted"):
			Kit.solid_cyl(self, it[1], 0.3, 0.9)
	# Grass and moss along the inside of the town wall.
	for i in 40:
		var side := i % 4
		var pos: Vector3
		match side:
			0: pos = Vector3(rng.randf_range(-22, 22), 0, -19.9)
			1: pos = Vector3(-23.4, 0, rng.randf_range(-19, 18))
			2: pos = Vector3(23.4, 0, rng.randf_range(-19, 18))
			_: pos = Vector3([-1, 1][i % 2] * rng.randf_range(6, 22), 0, 18.4)
		_green(["grass_medium_02", "grass_medium_02", "fern_02", "moss_01"][i % 4], pos, rng.randf_range(0, TAU), rng.randf_range(0.7, 1.2))
	# Meadow outside the south gate, leaving the road clear.
	for i in 90:
		var pos := Vector3(rng.randf_range(-38, 38), 0, rng.randf_range(20.5, 46))
		if absf(pos.x) < 3.2:
			pos.x += signf(pos.x + 0.01) * 3.5
		_green(["grass_medium_02", "fern_02", "shrub_02", "grass_medium_02", "fern_02", "grass_medium_02", "grass_medium_01", "shrub_04"][i % 8], pos, rng.randf_range(0, TAU), rng.randf_range(1.0, 1.8))

func _townsfolk() -> void:
	var S := func(): return Game.state
	# The people the story turns on.
	add_npc({"id": "qian", "n": "钱掌柜", "pos": Vector3(-6.4, 0, -8.35), "face": 0.05,
		"outfit": {"robe": Color(0.42, 0.3, 0.2), "inner": Color(0.8, 0.76, 0.66), "trim": Color(0.3, 0.22, 0.14), "apron": Color(0.7, 0.66, 0.56), "sleeve": 0.02},
		"mark": func(): return Game.flag("q_wine") and not Game.flag("wine") and not Game.has("arc")})
	add_npc({"id": "lei", "n": "雷捕头", "pos": Vector3(3.8, 0, 17.4), "face": PI, "clip": "Idle_FoldArms",
		"outfit": {"robe": Color(0.2, 0.18, 0.16), "trim": Color(0.55, 0.15, 0.1), "hat": true, "bun": false, "skirt": false},
		"mark": func(): return (not Game.flag("q_bandit") and not Game.flag("bandit")) or (str(Game.flag("bandit")) == "fought" and not Game.flag("reward"))})
	add_npc({"id": "hu", "n": "铁匠阿虎", "pos": Vector3(12.2, 0, 2.6), "face": -PI * 0.5,
		"look": {"robe": 0x3a3a40, "trim": 0x8a5a2a, "skin": 0xd8a070, "armSkin": true, "bare": true, "band": 0x2a2a2a, "hair": 0x1a1010, "bun": false, "wep": "hammer", "scale": 1.1},
		"mark": func(): return int(S.call()["sw"]) < 3 and int(S.call()["silver"]) >= [30, 70, 120][int(S.call()["sw"])]})
	add_npc({"id": "yue", "n": "岳惊弦", "pos": Vector3(10.4, 0, -6.6), "face": 0.9, "clip": "Idle_FoldArms",
		"look": {"robe": 0x2f5a3c, "trim": 0xd8c890, "sash": 0x8a5a2a, "hair": 0x3a3632, "band": 0xd6ea70, "beard": 0x3a3632, "build": 0.34, "scale": 1.04, "wep": "bow"},
		"mark": func(): return not Game.has("lianzhu") or Game.sect_ready("神箭山庄")})
	add_npc({"id": "xiu", "n": "绣娘阿秀", "pos": Vector3(-12.2, 0, 1.4), "face": PI * 0.5,
		"look": {"female": true, "robe": 0xb04a5a, "trim": 0xf2e2c8, "sash": 0x6a2a3a, "hair": 0x1a1210, "scarf": 0xe8c8a0},
		"mark": func(): return not Game.flag("xiu")})
	add_npc({"id": "dou", "n": "小乞丐豆子", "pos": Vector3(-2.6, 0, 6.4), "face": 0.6,
		"look": {"kid": true, "robe": 0x8d8778, "trim": 0x5a5448, "hair": 0x2a2420, "bun": false, "scale": 0.74},
		"mark": func(): return not Game.flag("dou")})
	# Townsfolk who pass the time of day: [id, name, position, facing, animation, outfit]
	var folk := [
		["tea", "茶摊伙计", Vector3(7.8, 0, -7.75), -0.1, "Idle_Talking", {"robe": Color(0.32, 0.38, 0.3), "trim": Color(0.5, 0.42, 0.28), "sleeve": 0.03}],
		["teller", "说书先生", Vector3(3.9, 0, 3.4), -2.2, "Idle_Talking", {"robe": Color(0.55, 0.2, 0.18), "inner": Color(0.9, 0.85, 0.78), "trim": Color(0.75, 0.6, 0.3), "sleeve": 0.08}],
		["listener", "镇民", Vector3(4.8, 0, 2.2), -0.9, "Idle", {"robe": Color(0.62, 0.6, 0.55), "trim": Color(0.2, 0.25, 0.3), "pants": Color(0.2, 0.22, 0.26), "skirt": false, "sleeve": 0.01}],
		["pedlar", "行脚商", Vector3(-7.4, 0, 4.4), 2.6, "Idle", {"robe": Color(0.24, 0.32, 0.36), "trim": Color(0.6, 0.55, 0.42), "sleeve": 0.07}],
		["coach", "武馆教头", Vector3(12.3, 0, -4.4), PI * 0.5, "Idle_FoldArms", {"robe": Color(0.85, 0.84, 0.8), "trim": Color(0.15, 0.15, 0.18), "sash": Color(0.15, 0.15, 0.18), "skirt": false, "sleeve": 0.0}],
	]
	for f in folk:
		add_npc({"id": f[0], "n": f[1], "pos": f[2], "face": f[3], "clip": f[4], "outfit": f[5]})
	# People with errands of their own. Each stop: [place, seconds there, what they do, facing].
	var east_west := [[Vector3(-8.6, 0, -5.7), 6.0, "Idle", PI], [Vector3(9.4, 0, -5.5), 7.0, "Idle_Talking", PI]]
	var north_south := [[Vector3(-0.9, 0, 16.4), 5.0, "Idle", 0.0], [Vector3(-0.7, 0, 8.0), 0.0, "Idle", 0.0],
		[Vector3(-0.5, 0, -4.6), 6.0, "Idle_FoldArms", PI], [Vector3(-0.7, 0, 8.0), 0.0, "Idle", 0.0]]
	strollers = [
		Stroller.create("shopper", Looks.outfit({"female": true, "robe": 0x5a7a8a, "trim": 0xe8e0d0, "sash": 0x3a4a5a, "hair": 0x1a1412}), east_west, 0.97, 0.95),
		Stroller.create("porter", {"robe": Color(0.5, 0.42, 0.3), "trim": Color(0.28, 0.22, 0.16), "pants": Color(0.24, 0.22, 0.2), "skirt": false, "sleeve": 0.01}, north_south, 1.03, 1.1),
	]
	for s in strollers:
		add_child(s)

# ---------------------------------------------------------------- props
# Keep collision and the buildings themselves independent of quality.
# A low entry pays for neither the fine tile meshes nor the extra plants.
var strollers: Array[Stroller] = []
var _roof_jobs := {}
var _roof_nodes: Array[MeshInstance3D] = []
var _green_slots: Array[Dictionary] = []

func apply_detail() -> void:
	super.apply_detail()
	var fine := Q.fine_detail()
	if fine and not _roof_jobs.is_empty():
		for parent in _roof_jobs:
			var b := Kit.Batch.new()
			for job in _roof_jobs[parent]:
				job.call(b)
			_roof_nodes.append(b.instance(parent, "RoofDetail"))
		_roof_jobs.clear()
	for roof in _roof_nodes:
		roof.visible = fine
	var keep := Q.density()
	for i in _green_slots.size():
		var plant := _green_slots[i]
		var show := floorf((i+1) * keep) != floorf(i * keep)
		if show and not plant.node:
			plant.node = _sprout(plant.id, plant.pos, plant.rot, plant.size_factor)
		if plant.node:
			plant.node.visible = show

func _green(id: String, pos: Vector3, rot: float, scale: float) -> void:
	_green_slots.append({"id":id, "pos":pos, "rot":rot, "size_factor":scale, "node":null})

func _sprout(id: String, pos: Vector3, rot: float, scale: float) -> Node3D:
	if Q.is_mobile and id.begins_with("shrub"):
		id = "fern_02"
	var n := _prop(self, id, pos, rot, scale)
	if n == null:
		return null
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = GREEN_RANGE
		mi.visibility_range_end_margin = 8.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	return n

func _prop(parent: Node3D, id: String, pos: Vector3, rot: float, scale: float) -> Node3D:
	if Q.is_mobile and id == "potted_plant_01":
		id = "ceramic_pot"   # the plant alone is over 100,000 triangles
	if id == "cask":
		return _cask(parent, pos, rot, scale)
	var path := PROPS + id + "/" + id + "_1k.gltf"
	if not ResourceLoader.exists(path):
		return null
	var n: Node3D = Stock.take(path).instantiate()
	n.position = pos
	n.rotation.y = rot
	n.scale = Vector3.ONE * scale
	# The potted plant carries 57,000 triangles of loose pebbles nobody sees.
	if id == "potted_plant_01":
		for m in n.find_children("*pebbles*", "MeshInstance3D", true, false):
			m.free()
	parent.add_child(n)
	return n

# A coopered wooden cask. The downloaded barrel props are a modern oil drum
# and a plastic drum, neither of which belongs in this town.
func _cask(parent: Node3D, pos: Vector3, rot: float, scale: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot
	n.scale = Vector3.ONE * scale
	var widths := [0.30, 0.36, 0.30]
	for i in 2:
		var stave := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.height = 0.45
		cm.radial_segments = 14
		cm.rings = 1
		cm.bottom_radius = widths[i]
		cm.top_radius = widths[i + 1]
		stave.mesh = cm
		stave.position.y = 0.225 + 0.45 * i
		stave.material_override = Kit.mat("wood")
		n.add_child(stave)
	for y in [0.1, 0.45, 0.8]:
		var hoop := MeshInstance3D.new()
		var hm := CylinderMesh.new()
		hm.height = 0.05
		hm.radial_segments = 14
		var r: float = 0.37 if y == 0.45 else 0.325
		hm.top_radius = r
		hm.bottom_radius = r
		hoop.mesh = hm
		hoop.position.y = y
		hoop.material_override = Kit.mat("iron")
		n.add_child(hoop)
	parent.add_child(n)
	return n

func _scatter_props() -> void:
	var items := [
		["cask", Vector3(-1.2, 0, -8.4), 0.3], ["cask", Vector3(-0.3, 0, -8.6), 1.1],
		["cask", Vector3(19.0, 0, -6.5), 0.0], ["wooden_crate_01", Vector3(18.6, 0, -8.3), 0.4],
		["wooden_crate_02", Vector3(-13.2, 0, -7.4), 0.2], ["wooden_crate_01", Vector3(-12.6, 0.6, -7.5), 0.9],
		["ceramic_pot", Vector3(3.0, 0, -8.3), 0.0], ["ceramic_vase_03", Vector3(3.6, 0, -8.5), 0.5],
		["antique_ceramic_vase_01", Vector3(8.0, 0, -8.6), 0.0], ["ceramic_vase_01", Vector3(-8.2, 0, -8.3), 0.0],
		["wooden_bucket_02", Vector3(-12.6, 0, 3.4), 0.0], ["wicker_basket_01", Vector3(-12.8, 0, 4.4), 0.0],
		["chinese_tea_table", Vector3(-6.0, 0, 3.5), 0.4], ["chinese_stool", Vector3(-6.9, 0, 3.3), 0.2],
		["chinese_stool", Vector3(-5.1, 0, 3.8), 2.0], ["painted_wooden_bench", Vector3(9.0, 0, 6.5), 1.4],
		["potted_plant_01", Vector3(0.8, 0, -8.3), 0.0], ["ceramic_pot", Vector3(8.6, 0, -8.5), 1.0],
		["wooden_lantern_01", Vector3(-6.0, 0.62, 3.5), 0.0],
		["rock_moss_set_01", Vector3(-20.0, 0, -12.0), 0.0], ["boulder_01", Vector3(20.5, 0, -14.0), 1.0],
		["rock_moss_set_02", Vector3(-19.5, 0, 12.0), 2.0],
	]
	for it in items:
		_prop(self, it[0], it[1], it[2], 1.0)
		if not String(it[0]).begins_with("rock") and not String(it[0]).begins_with("boulder") and it[1].y < 0.1:
			Kit.solid_cyl(self, it[1], 0.35, 0.9)
	for i in 26:
		var pos := Vector3(rng.randf_range(-23, 23), 0, rng.randf_range(-20, 18))
		if absf(pos.x) < 20.5 and pos.z > -16.5 and pos.z < 15.5:
			pos.x = signf(pos.x) * rng.randf_range(21.5, 23.3)
		_green(["grass_medium_02", "grass_medium_02", "fern_02", "shrub_02", "fern_02"][i % 5], pos, rng.randf_range(0, TAU), rng.randf_range(0.8, 1.3))

func _petals() -> void:
	var gp := GPUParticles3D.new()
	gp.amount = 180
	gp.lifetime = 12.0
	gp.preprocess = 10.0
	gp.visibility_aabb = AABB(Vector3(-30, -2, -30), Vector3(60, 16, 60))
	gp.position = Vector3(0, 4.5, -4)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22, 2, 18)
	pm.gravity = Vector3(0.25, -0.35, 0.1)
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.4
	pm.angular_velocity_min = -120
	pm.angular_velocity_max = 120
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 3.0
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	gp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/gen/petal.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.backlight_enabled = true
	m.backlight = Color(1, 0.7, 0.8)
	q.material = m
	gp.draw_pass_1 = q
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gp)

func _hills() -> void:
	preload("res://scripts/horizon.gd").build(self)
	# Rings of distant ridges, smooth and rounded, faded by fog and haze.
	var b := Kit.Batch.new()
	var n := 512
	var noise := FastNoiseLite.new()
	noise.seed = hash("ridges/" + area_id)
	noise.frequency = 0.67 if area_id in ["mountain", "huashan", "valley"] else 0.88
	noise.fractal_octaves = 4
	for ring in 3:
		var r := 88.0 + ring * 51.0
		var h0 := 20.0 + ring * 25.0
		var key: String = ["hills", "hills_far", "hills_far"][ring]
		var prof: Array = [[0.0, -2.0], [0.35, 0.46], [0.7, 0.82], [1.0, 1.0]]
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var hs := []
			for a in [a0, a1]:
				var t: float = noise.get_noise_2d(cos(a) * 4.0 + ring * 9.0, sin(a) * 4.0) * 0.5 + 0.5
				var ridge := noise.get_noise_2d(cos(a) * 30.0, sin(a) * 30.0 + ring)
				hs.append(h0 * (0.32 + t * t + 0.08 * ridge))
			for k in 3:
				var f0: float = prof[k][0]
				var f1: float = prof[k + 1][0]
				var pts := []
				for j in 2:
					var a: float = [a0, a1][j]
					var hy: float = hs[j]
					var d := Vector3(cos(a), 0, sin(a))
					pts.append([d * (r + f0 * 40.0) + Vector3.UP * (prof[k][1] if k == 0 else hy * prof[k][1]), d * (r + f1 * 40.0) + Vector3.UP * hy * prof[k + 1][1]])
				var nn := -Vector3(cos((a0 + a1) * 0.5), -1.2 + k * 0.5, sin((a0 + a1) * 0.5)).normalized()
				b.quad(key, [pts[0][0], pts[1][0], pts[1][1], pts[0][1]], [nn, nn, nn, nn], [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
	var mi := b.instance(self, "Hills")
	ridges = ShaderMaterial.new()
	ridges.shader = preload("res://shaders/ridges.gdshader")
	mi.material_override = ridges
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

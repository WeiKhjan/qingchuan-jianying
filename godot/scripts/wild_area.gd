extends "res://scripts/town.gd"
## Country beyond the town. main.gd sets area_id before calling build().

const FrostSeal := preload("res://scripts/frost_seal.gd")
var _seal: FrostSeal
const BambooCamp := preload("res://scripts/bamboo_camp.gd")

var _avoid: Array = []          # [x, z, radius]: keep scattered things out of here
var _roads: Array = []          # [a, b, width]
var _ground_key := ""           # the area's ground material
var _rects: Array = []          # paved floors (Rect2) that grass must not grow through
var camp_gate: Transform3D
var flagship: Node3D
var _boats: Array = []
var _bell: Node3D

static func F() -> Dictionary:
	return Game.state["f"]

static func S() -> Dictionary:
	return Game.state

func build() -> void:
	rng.seed = hash(area_id)
	leaf_mat = _foliage_mat("res://assets/gen/leaves.png", Color(0.6, 0.8, 0.4))
	blossom_mat = _foliage_mat("res://assets/gen/blossom.png", Color(1.0, 0.75, 0.82))
	willow_mat = _foliage_mat("res://assets/gen/willow.png", Color(0.7, 0.85, 0.45))
	radius = 34.0
	centre = Vector3.ZERO
	call("_build_" + area_id)
	for e in exits:
		_avoid.append([e["pos"].x, e["pos"].z, 5.0])
	_hills()
	Meadow.dress(self, _ground_key)

func tick(_dt: float, now: float) -> void:
	if _seal:
		_seal.tick(_dt, now)
	for b in _boats:
		var n: Node3D = b[0]
		n.position.y = 0.1 + sin(now * 1.3 + b[1]) * 0.06
		n.rotation.z = sin(now * 0.9 + b[1]) * 0.04
	if area_id == "tang" and landmark:
		landmark.rotor.rotation.z = now * 0.29
	if _bell:
		_bell.rotation.z = sin(now * 0.8) * 0.03

# ---------------------------------------------------------------- helpers
func _floor(key: String) -> Kit.Batch:
	_ground_key = key
	var b := Kit.Batch.new()
	_plane(b, key, Rect2(-90, -90, 180, 180), 0.0)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	sb.add_child(cs)
	add_child(sb)
	return b

func _plane(b: Kit.Batch, key: String, r: Rect2, y: float) -> void:
	super._plane(b, key, r, y)
	if key != _ground_key:
		_rects.append(r.grow(0.4))

## Whether grass or flowers may grow at (x, z): clear of things, paths and paved floors.
func _meadow_free(x: float, z: float, margin: float, _edge := false) -> bool:
	for r in _rects:
		if (r as Rect2).has_point(Vector2(x, z)):
			return false
	return _free(x, z, margin)

func _done(b: Kit.Batch, nm: String, shadows := true) -> MeshInstance3D:
	var mi := b.instance(self, nm)
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _ex(x: float, z: float, to: String, label: String, cond := Callable(), msg := Callable()) -> void:
	var e := {"pos": Vector3(x, 0, z), "to": to, "label": label}
	if cond.is_valid():
		e["cond"] = cond
		e["msg"] = msg
	exits.append(e)

func _sp(x: float, z: float, ks: Array, cond := Callable(), extra := {}) -> void:
	var s := {"pos": Vector3(x, 0, z), "ks": ks}
	s.merge(extra)
	if cond.is_valid():
		s["cond"] = cond
	spawn_defs.append(s)
	_avoid.append([x, z, 3.0])

func _tr(x: float, z: float, r: float, key: String, cond: Callable) -> void:
	trig_defs.append({"pos": Vector3(x, 0, z), "r": r, "key": key, "cond": cond})

func _who(id: String, n: String, x: float, z: float, look: Dictionary, o := {}) -> void:
	var d := {"id": id, "n": n, "pos": Vector3(x, 0, z), "look": look, "dlg": o.get("dlg", id), "face": o.get("face", 0.0)}
	for k in ["cond", "mark", "clip"]:
		if o.has(k):
			d[k] = o[k]
	_avoid.append([x, z, 2.5])
	add_npc(d)

func _look(id: String, extra := {}) -> Dictionary:
	var l: Dictionary = Game.enemy_looks.get(id, {}).duplicate()
	l.merge(extra, true)
	return l

func _path(b: Kit.Batch, x0: float, z0: float, x1: float, z1: float, w: float, key := "dirt") -> void:
	var a := Vector3(x0, 0, z0)
	var c := Vector3(x1, 0, z1)
	var d := c - a
	b.box(key, (a + c) * 0.5 + Vector3(0, 0.02, 0), Vector3(d.length() + w * 0.5, 0.04, w), Basis(Vector3.UP, atan2(-d.z, d.x)))
	_roads.append([a, c, w])

func _free(x: float, z: float, margin := 0.6) -> bool:
	if area_id == "dock" and z < -14.5 + margin:
		return false
	for a in _avoid:
		if Vector2(x - a[0], z - a[1]).length() < a[2] + margin:
			return false
	var p := Vector2(x, z)
	for r in _roads:
		var a2 := Vector2(r[0].x, r[0].z)
		var b2 := Vector2(r[1].x, r[1].z)
		var t := clampf((p - a2).dot(b2 - a2) / maxf(0.01, (b2 - a2).length_squared()), 0.0, 1.0)
		if p.distance_to(a2 + (b2 - a2) * t) < r[2] * 0.5 + margin:
			return false
	return true

## Calls f(x, z) for n free spots between two distances from the middle.
func _scatter(n: int, rmin: float, rmax: float, f: Callable, margin := 0.6) -> void:
	var placed := 0
	var tries := 0
	while placed < n and tries < n * 12:
		tries += 1
		var a := rng.randf_range(0, TAU)
		var d := sqrt(rng.randf_range(rmin * rmin, rmax * rmax))
		var x := cos(a) * d
		var z := sin(a) * d
		if _free(x, z, margin):
			placed += 1
			f.call(x, z)

func _trees(n: int, rmin: float, rmax: float, kinds: Array) -> void:
	n = int(n * (0.45 if Q.is_mobile else lerpf(0.6, 1.0, Q.level / 2.0)))
	_scatter(n, rmin, rmax, func(x, z):
		_tree(Vector3(x, 0, z), kinds[rng.randi() % kinds.size()])
		_avoid.append([x, z, 1.6]), 1.2)

## Simple conifers and bare trunks, merged into one mesh.
func _cones(n: int, rmin: float, rmax: float, leaf: String, bare := false) -> void:
	var b := Kit.Batch.new()
	_scatter(n, rmin, rmax, func(x, z):
		var h := rng.randf_range(4.5, 8.0)
		var p := Vector3(x, 0, z)
		if bare:
			var lean := Vector3(rng.randf_range(-0.2, 0.2), 1, rng.randf_range(-0.2, 0.2)).normalized()
			_stick(b, "deadwood", p, p + lean * h * 0.7, 0.22, 0.06)
			for k in 3:
				var at := p + lean * h * rng.randf_range(0.3, 0.6)
				var an := rng.randf_range(0, TAU)
				_stick(b, "deadwood", at, at + Vector3(cos(an), rng.randf_range(0.4, 0.9), sin(an)) * rng.randf_range(0.9, 1.8), 0.09, 0.02)
		else:
			# Not every tree the same: umbrella pines, tall tiered pines, and the odd
			# broadleaf near the paths (not on phones: each is its own mesh).
			var far := rmin >= radius
			var roll := rng.randf()
			if not far and not Q.is_mobile and leaf == "pine" and roll < 0.14 and Vector2(x, z).length() < radius:
				_tree(p, "broad")
			elif roll < 0.5:
				_tiered(b, p, h * rng.randf_range(1.05, 1.3), leaf, far)
			else:
				_pine(b, p, h, leaf, far)
		if Vector2(x, z).length() < radius + 2.0:
			Kit.solid_cyl(self, p, 0.3, 2.5)
		_avoid.append([x, z, 1.2]), 1.0)
	_done(b, "Conifers")

## A pine as Chinese landscape painters draw it: a crooked trunk with a few limbs
## reaching sideways, each ending in a flat, layered pad of needles.
func _pine(b: Kit.Batch, p: Vector3, h: float, leaf: String, far: bool) -> void:
	var snow := leaf == "snow_pine"
	var needles := "pine" if snow else leaf
	var lean := Vector3(rng.randf_range(-0.25, 0.25), 1, rng.randf_range(-0.25, 0.25)).normalized()
	var kink := lean + Vector3(rng.randf_range(-0.3, 0.3), 0.2, rng.randf_range(-0.3, 0.3))
	var mid := p + lean * h * 0.45
	var top := mid + kink.normalized() * h * 0.5
	_stick(b, "bark", p, mid, 0.26, 0.17, 6)
	_stick(b, "bark", mid - lean * 0.1, top, 0.18, 0.05, 6)
	var pads := [[top + Vector3(0, 0.15, 0), rng.randf_range(1.0, 1.4)]]
	var limbs := 2 if far else rng.randi_range(3, 4)
	var ang := rng.randf_range(0, TAU)
	for k in limbs:
		ang += TAU / limbs + rng.randf_range(-0.5, 0.5)
		var t := lerpf(0.45, 0.85, float(k) / maxf(1, limbs - 1)) + rng.randf_range(-0.05, 0.05)
		var at := p.lerp(mid, minf(t * 2.0, 1.0)) if t < 0.5 else mid.lerp(top, (t - 0.5) * 2.0)
		var reach := h * rng.randf_range(0.22, 0.34) * (1.15 - t * 0.5)
		var end := at + Vector3(cos(ang) * reach, rng.randf_range(0.2, 0.7), sin(ang) * reach)
		if not far:
			_stick(b, "bark", at, end, 0.09, 0.035, 4)
		pads.append([end, reach * rng.randf_range(0.75, 1.0) + 0.5])
	var old := b.xf
	for pd in pads:
		var c: Vector3 = pd[0]
		var r: float = pd[1]
		var th := r * rng.randf_range(0.34, 0.44)
		# Each pad is a clump of two or three soft lumps, flattened, turned and tipped a
		# little, so it reads as a cloud of needles and not as a plate.
		var lumps := 1 if far else (3 if r > 1.3 else 2)
		var spin := rng.randf_range(0, TAU)
		for j in lumps:
			var rr := r * (0.78 if j == 0 else rng.randf_range(0.5, 0.62))
			var tt := th * (1.0 if j == 0 else 0.8)
			var off := Vector3.ZERO if j == 0 else Vector3(cos(spin + j * 2.3), 0, sin(spin + j * 2.3)) * r * 0.5 + Vector3(0, rng.randf_range(-0.12, 0.2) * th, 0)
			var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12)) * Basis.from_scale(Vector3(1.0, 1.0, rng.randf_range(0.65, 0.85)))
			b.xf = old * Transform3D(basis, c + off - Vector3(0, tt * 0.35, 0))
			b.lathe(needles, Vector3.ZERO, [Vector2(0.02, 0), Vector2(rr * 0.8, 0.02), Vector2(rr, tt * 0.3), Vector2(rr * 0.72, tt * 0.78), Vector2(rr * 0.28, tt), Vector2(0.02, tt * 1.02)], 6 if far else 7)
			if snow:
				b.lathe("snow_pine", Vector3(0, tt * 0.66, 0), [Vector2(rr * 0.8, 0), Vector2(rr * 0.45, tt * 0.4), Vector2(0.02, tt * 0.48)], 6 if far else 7)
	b.xf = old

## A tall pine with tiers of needle pads, broad at the bottom and small at
## the top, for a different silhouette from the umbrella pine.
func _tiered(b: Kit.Batch, p: Vector3, h: float, leaf: String, far: bool) -> void:
	var snow := leaf == "snow_pine"
	var needles := "pine" if snow else leaf
	var lean := Vector3(rng.randf_range(-0.08, 0.08), 1, rng.randf_range(-0.08, 0.08)).normalized()
	var top := p + lean * h
	_stick(b, "bark", p, top, 0.22, 0.04, 6)
	var tiers := 3 if far else rng.randi_range(4, 5)
	var old := b.xf
	for k in tiers:
		var f := 0.28 + 0.64 * k / float(tiers - 1)
		var c := p.lerp(top, f)
		var r := lerpf(2.3, 0.7, float(k) / (tiers - 1)) * rng.randf_range(0.85, 1.1) * h / 8.0
		var th := r * 0.6
		var off := Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15)) * r
		b.xf = old * Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)) * Basis.from_scale(Vector3(1.0, 1.0, rng.randf_range(0.8, 1.0))), c + off - Vector3(0, th * 0.4, 0))
		b.lathe(needles, Vector3.ZERO, [Vector2(0.02, 0), Vector2(r * 0.85, 0.02), Vector2(r, th * 0.25), Vector2(r * 0.6, th * 0.7), Vector2(0.02, th)], 6 if far else 7)
		if snow:
			b.lathe("snow_pine", Vector3(0, th * 0.55, 0), [Vector2(r * 0.75, 0), Vector2(r * 0.4, th * 0.3), Vector2(0.02, th * 0.45)], 6 if far else 7)
	b.xf = old

func _stick(b: Kit.Batch, key: String, a: Vector3, c: Vector3, r0: float, r1: float, seg := 5) -> void:
	var dir := c - a
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var old := b.xf
	b.xf = Transform3D(Basis(x, y, x.cross(y)), a)
	b.lathe(key, Vector3.ZERO, [Vector2(r0, 0), Vector2(r1, dir.length()), Vector2(0, dir.length())], seg)
	b.xf = old

func _bamboo(n: int, rmin: float, rmax: float) -> void:
	var b := Kit.Batch.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	n = int(n * (0.6 if Q.is_mobile else 1.0))
	_scatter(n, rmin, rmax, func(x, z):
		var grove := area_id == "bamboo"
		var distant := rmin > radius
		var stalks := rng.randi_range(3, 5) if not distant else 3
		var c := Vector3.ZERO
		for k in stalks:
			var p := Vector3(x + rng.randf_range(-0.6, 0.6), 0, z + rng.randf_range(-0.6, 0.6))
			var h := rng.randf_range(8.0, 14.0) if grove else rng.randf_range(6.0, 10.0)
			var tip := p + Vector3(rng.randf_range(-0.7, 0.7), h, rng.randf_range(-0.7, 0.7))
			_stick(b, "grove" if grove else "bamboo_g", p, tip, 0.104 if grove else 0.07, 0.035 if grove else 0.03, 5)
			c += tip
			if grove and not distant and k == 0:
				for j in 3:
					var sprig := p.lerp(tip, rng.randf_range(0.32, 0.72))
					var end := sprig + Vector3(rng.randf_range(-1.3, 1.3), 0.5, rng.randf_range(-1.3, 1.3))
					_stick(b, "grove", sprig, end, 0.038, 0.01, 4)
					_card(st, end, 1.85, sprig, 1.8)
		c /= stalks
		var span := 2.8 if grove else 1.2
		for k in (4 if distant else 8 if grove else 5):
			var pos := c + Vector3(rng.randf_range(-span, span), rng.randf_range(-3.2 if grove else -2.6, 0.4), rng.randf_range(-span, span))
			_card(st, pos, rng.randf_range(3.1, 4.6) if grove else rng.randf_range(1.3, 2.0), c + Vector3(0, -1.5, 0), span + 1.0)
		if Vector2(x, z).length() < radius + 2.0:
			Kit.solid_cyl(self, Vector3(x, 0, z), 0.45, 2.5)
		_avoid.append([x, z, 1.4]), 1.0)
	_done(b, "Bamboo")
	st.generate_tangents()
	var fm := MeshInstance3D.new()
	fm.mesh = st.commit()
	if area_id == "bamboo":
		var green := leaf_mat.duplicate() as ShaderMaterial
		green.set_shader_parameter("tint", Color("588952"))
		green.set_shader_parameter("backlight", Color("486c34"))
		green.set_shader_parameter("sway", 0.16)
		fm.material_override = green
	else:
		fm.material_override = leaf_mat
	fm.name = "BambooLeaves"
	add_child(fm)

func _rocks(n: int, rmin: float, rmax: float, key := "rock") -> void:
	var b := Kit.Batch.new()
	_scatter(n, rmin, rmax, func(x, z):
		var s := rng.randf_range(0.5, 1.5)
		_rock(b, key, Vector3(x, 0, z), s)
		if Vector2(x, z).length() < radius + 2.0:
			Kit.solid_cyl(self, Vector3(x, 0, z), s * 0.7, 1.5)
		_avoid.append([x, z, s]))
	_done(b, "Rocks")

func _rock(b: Kit.Batch, key: String, p: Vector3, s: float) -> void:
	var old := b.xf
	b.xf = Transform3D(Basis(Vector3(rng.randf_range(-0.3, 0.3), 1, rng.randf_range(-0.3, 0.3)).normalized(), rng.randf_range(0, TAU)).scaled(Vector3(1, rng.randf_range(0.6, 1.1), rng.randf_range(0.7, 1.0))), p)
	b.lathe(key, Vector3(0, -0.2 * s, 0), [Vector2(0.02, 0), Vector2(0.85 * s, 0.1 * s), Vector2(1.0 * s, 0.55 * s), Vector2(0.7 * s, 1.0 * s), Vector2(0.02, 1.2 * s)], 6)
	b.xf = old

func _plants(n: int, ids: Array) -> void:
	_scatter(n, 4.0, 40.0, func(x, z):
		_green(ids[rng.randi() % ids.size()], Vector3(x, 0, z), rng.randf_range(0, TAU), rng.randf_range(0.8, 1.4)), 0.2)

func _pool(b: Kit.Batch, x: float, z: float, r: float, key := "water") -> void:
	b.lathe(key, Vector3(x, 0.03, z), [Vector2(0.02, 0), Vector2(r, 0)], 20)
	_avoid.append([x, z, r])

func _glow(b: Kit.Batch, key: String, p: Vector3, r: float) -> void:
	b.lathe(key, p - Vector3(0, r, 0), [Vector2(0.01, 0), Vector2(r * 0.8, r * 0.5), Vector2(r, r), Vector2(r * 0.8, r * 1.5), Vector2(0.01, r * 2.0)], 8)

func _lamp(p: Vector3, col: Color, energy := 1.6, rng_m := 7.0) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng_m
	l.omni_attenuation = 1.4
	add_child(l)
	lamp_lights.append(l)

func _fire(b: Kit.Batch, x: float, z: float) -> void:
	for i in 5:
		b.box("deadwood", Vector3(x, 0.1, z), Vector3(1.2, 0.16, 0.16), Basis(Vector3.UP, i * 1.2))
	for i in 8:
		var a := i / 8.0 * TAU
		_rock(b, "rock", Vector3(x + cos(a) * 0.75, 0, z + sin(a) * 0.75), 0.16)
	var flames := Kit.Batch.new()
	for i in 7:
		var a := i * TAU / 6
		var base := Vector3.ZERO if i == 6 else Vector3(cos(a), 0, sin(a)) * 0.285
		var h := 1.12 if i == 6 else 0.56 + 0.18 * sin(4.0 * i)
		var r := 0.28 if i == 6 else 0.165
		flames.lathe("glow_fire", base, [Vector2(r * 0.75, 0), Vector2(r, h * 0.23),
			Vector2(r * 0.61, h * 0.55), Vector2(r * 0.35, h * 0.77), Vector2(0.0, h)], 7)
	var f := flames.instance(self, "Hearth")
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/hearth.gdshader")
	f.material_override = mat
	f.position = Vector3(x, 0.13, z)
	f.extra_cull_margin = 0.4
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp(Vector3(x, 1.2, z), Color(1.0, 0.55, 0.25), 2.4, 9.0)
	Kit.solid_cyl(self, Vector3(x, 0, z), 0.8, 1.0)
	_avoid.append([x, z, 1.5])

func _tent(b: Kit.Batch, x: float, z: float) -> void:
	b.lathe("tent", Vector3(x, 0, z), [Vector2(1.8, 0), Vector2(0.03, 2.6)], 8)
	b.cyl("wood", Vector3(x, 0, z), 0.05, 3.0, 5)
	Kit.solid_cyl(self, Vector3(x, 0, z), 1.6, 2.0)
	_avoid.append([x, z, 2.4])

func _sign(text: String, p: Vector3, rot := 0.0, size := 110) -> void:
	for k in 2:
		var l := Label3D.new()
		# Painted crests are single calligraphic glyphs sized to their flags.
		if text.length() == 1:
			l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.text = text
		l.font = Fx.font()
		l.font_size = size
		l.pixel_size = 0.0045
		l.modulate = Color(1.0, 0.92, 0.7)
		l.outline_size = 10
		l.outline_modulate = Color(0.1, 0.05, 0.03)
		l.double_sided = false
		l.position = p + Basis(Vector3.UP, rot) * Vector3(0, 0, 0.04 if k == 0 else -0.04)
		l.rotation.y = rot + (0.0 if k == 0 else PI)
		add_child(l)

func _hall(x: float, z: float, w: float, d: float, wall: String, label := "", rot := 0.0, floors := 1) -> void:
	_house(Vector3(x, 0, z), rot, w, d, floors, wall)
	_avoid.append([x, z, maxf(w, d) * 0.5 + 1.5])
	if label != "":
		_sign(label, Vector3(x, 3.1, z) + Basis(Vector3.UP, rot) * Vector3(0, 0, d * 0.5 + 0.75), rot, 90)

func _gate(b: Kit.Batch, c: Vector3, along_x: bool, half: float, text: String) -> void:
	for s in [-1.0, 1.0]:
		var p: Vector3 = c + (Vector3(s * half, 0, 0) if along_x else Vector3(0, 0, s * half))
		b.cyl("lacquer", p, 0.34, 4.4, 12)
		Kit.solid_cyl(self, p, 0.45, 4.0)
	var sz := Vector3(half * 2.0 + 2.0, 0.5, 0.7) if along_x else Vector3(0.7, 0.5, half * 2.0 + 2.0)
	b.box("roof", c + Vector3(0, 4.55, 0), sz + Vector3(0.6, 0, 0.6) * 0.5)
	b.box("wood", c + Vector3(0, 4.2, 0), sz)
	b.box("lacquer", c + Vector3(0, 3.8, 0), sz * Vector3(0.82, 0.6, 0.82))
	_sign(text, c + Vector3(0, 5.3, 0), 0.0 if along_x else PI * 0.5, 150)

func _motes(col: Color, amount: int, h: float, glow := true, fall := 0.0) -> void:
	var gp := GPUParticles3D.new()
	gp.amount = int(amount * (0.5 if Q.is_mobile else 1.0))
	gp.lifetime = 9.0
	gp.preprocess = 8.0
	gp.visibility_aabb = AABB(Vector3(-40, -2, -40), Vector3(80, 16, 80))
	gp.position = Vector3(0, h * 0.5 + 0.4, 0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(34, h * 0.5, 34)
	pm.gravity = Vector3(0.1, -fall, 0.05)
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.3
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.8
	pm.turbulence_noise_scale = 2.5
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	gp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/gen/dot.png" if glow else "res://assets/gen/petal.png")
	m.albedo_color = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if glow else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	gp.draw_pass_1 = q
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gp)

func _crates(spots: Array) -> void:
	for s in spots:
		_prop(self, "wooden_crate_01" if rng.randf() < 0.5 else "wooden_crate_02", Vector3(s[0], 0, s[1]), rng.randf_range(0, TAU), 1.0)
		Kit.solid_cyl(self, Vector3(s[0], 0, s[1]), 0.5, 0.9)
		_avoid.append([s[0], s[1], 0.9])

func _statue(x: float, z: float, face: float) -> void:
	var b := Kit.Batch.new()
	b.cyl("stone", Vector3(x, 0, z), 0.55, 0.9, 10)
	b.xf = Transform3D(Basis(Vector3.UP, face), Vector3(x, 0.9, z))
	b.box("statue", Vector3(0, 0.55, 0), Vector3(0.5, 1.1, 0.3))
	b.lathe("statue", Vector3(0, 1.12, 0), [Vector2(0.02, 0), Vector2(0.17, 0.08), Vector2(0.18, 0.22), Vector2(0.02, 0.36)], 8)
	b.box("statue", Vector3(0, 0.75, 0.2), Vector3(0.62, 0.14, 0.14))
	b.xf = Transform3D.IDENTITY
	_done(b, "Statue")
	Kit.solid_cyl(self, Vector3(x, 0, z), 0.7, 2.0)
	_avoid.append([x, z, 1.2])

# ---------------------------------------------------------------- 竹海
func _build_bamboo() -> void:
	display_name = "竹海"
	subtitle = "风过竹梢，刀光藏在影里"
	spawn = Vector3(-26, 0.1, 0)
	spawn_yaw = PI * 0.5
	mood = {"top": Color(0.3, 0.55, 0.6), "horizon": Color(0.86, 0.92, 0.78), "sun": Color(0.95, 1.0, 0.8), "sun_e": 2.3, "fog": Color(0.78, 0.88, 0.76), "fog_d": 0.013, "mode": "gong", "root": 261.6}
	_ex(-31, 0, "town", "← 青川镇")
	_ex(31, 0, "dock", "临江渡 →")
	_ex(0, 31, "cave", "试剑洞")
	var b := _floor("g_bamboo")
	for p in [[4, 12, 0, 33, 3.0], [-32, 0, -8, 2, 3.4], [-8, 2, 8, -4, 3.4], [8, -4, 18, -10, 3.4], [-8, 2, -10, -15, 3.0], [8, -4, 22, 8, 3.0], [22, 8, 32, 0, 3.0]]:
		_roads.append([Vector3(p[0], 0, p[1]), Vector3(p[2], 0, p[3]), p[4]])
	_avoid.append_array([[18, -10, 10.7], [-10, -19, 4.5]])
	var floor_mesh := _done(b, "Ground", false)
	floor_mesh.material_override = BambooCamp.floor_material(_roads)
	BambooCamp.build(self)
	_hall(-10, -21, 4.5, 3.5, "plaster_old")
	_who("zhu", "竹翁", -10, -17, {"robe": 0x6f8a5a, "trim": 0x3a4a2a, "hair": 0xdddddd, "beard": 0xeeeeee, "hat": "straw", "hatC": 0xa88a4a, "scale": 0.95},
		{"face": 0.3, "mark": func(): return not Game.has("arc")})
	_who("zhaoN", "赵铁背", 18, -12, _look("zhao", {"scale": 1.5}), {"cond": func(): return str(F().get("bandit", "")) == "joined"})
	_who("lansha", "星宿派 蓝砂", -22, -6, {"robe": 0x2a2a4a, "trim": 0x8aff4a, "hair": 0x1a1420, "long": true, "band": 0x4a3a8a, "scarf": 0x3a6a2a},
		{"face": 0.9, "mark": func(): return int(S()["al"]) < 40 and ((not Game.flag("xx") and int(S()["silver"]) >= 80) or (Game.flag("xx") and not Game.flag("xx2") and int(S()["lv"]) >= 7))})
	_tr(18, -10, 7, "zhao", func(): return not Game.flag("bandit"))
	var free := func(): return str(F().get("bandit", "")) != "joined"
	# Leave space to learn the gold counter before the first group.
	_sp(-13, 4, ["bandit"], free, {"elite": 0.0})
	_sp(4, 12, ["bandit", "bandit", "brute"], free)
	_sp(6, -3, ["bandit", "bandit", "bandit"], free)
	_sp(24, 6, ["bandit", "brute", "bandit"], free)
	_sp(-2, -20, ["bandit", "bandit"], free)
	_bamboo(176, 4, 46)
	# Fill the distant tree line without adding colliders to the play space.
	_bamboo(215, 46, 59)
	_rocks(10, 6, 30)
	_plants(40, ["grass_medium_01", "grass_medium_02", "fern_02"])
	_motes(Color(0.6, 0.8, 0.4), 120, 9.0, false, 0.3)

# ---------------------------------------------------------------- 试剑洞
## A training cave under the bamboo sea. Its enemies come back a few seconds
## after each group is beaten, grow with the hero's level, and drop manual
## pages far more often than enemies outside. Three chambers, each harder.
func _build_cave() -> void:
	display_name = "试剑洞"
	subtitle = "洞中敌人杀之不尽 · 越往深处越凶，残页也越多"
	radius = 31.0
	spawn = Vector3(0, 0.1, 24)
	spawn_yaw = PI
	mood = {"top": Color(0.02, 0.02, 0.05), "horizon": Color(0.06, 0.07, 0.12), "sun": Color(0.5, 0.6, 1.0), "sun_e": 0.35, "amb": 1.5,
		"fog": Color(0.05, 0.06, 0.1), "fog_d": 0.006, "mode": "yu", "root": 174.6, "dark": false, "night": true}
	_ex(0, 29, "bamboo", "竹海")
	var b := _floor("rock_dark")
	for p in [[0, 30, 0, 14, 3.2], [0, 14, -11, -3, 3.0], [0, 14, 11, -3, 3.0], [-11, -3, 0, -19, 3.0], [11, -3, 0, -19, 3.0]]:
		_path(b, p[0], p[1], p[2], p[3], p[4], "dirt_dark")
	# The cave wall: a ring of great stone teeth, and pillars between the chambers.
	for i in 44:
		var a := i / 44.0 * TAU
		var r := 30.0 + rng.randf_range(-1.0, 1.5)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var h := rng.randf_range(7.0, 13.0)
		b.lathe("rock_dark", p, [Vector2(0.02, -0.5), Vector2(3.4, 0.0), Vector2(2.8, h * 0.5), Vector2(1.2, h * 0.85), Vector2(0.02, h)], 7)
	for q in [[0, 4, 2.2], [-19, 8, 1.8], [19, 8, 1.8], [-20, -14, 2.0], [20, -14, 2.0], [0, -8, 1.6], [-6, 22, 1.4], [6, 22, 1.4]]:
		var p2 := Vector3(q[0], 0, q[1])
		var h2 := rng.randf_range(8.0, 12.0)
		if p2.z != 4: # The central pillar carries the crystal crown.
			b.lathe("rock_dark", p2, [Vector2(0.02, -0.3), Vector2(q[2], 0.0), Vector2(q[2] * 0.6, h2 * 0.5), Vector2(q[2] * 0.9, h2)], 7)
		Kit.solid_cyl(self, p2, q[2] * 0.9, 4.0)
		_avoid.append([q[0], q[1], q[2] + 1.0])
	# Glowing crystals mark each chamber: blue outside, green in the middle, purple at the heart.
	for c in [[0, 14, "glow_blue", Color(0.5, 0.8, 1.0)], [-11, -3, "glow_green", Color(0.5, 1.0, 0.6)], [11, -3, "glow_green", Color(0.5, 1.0, 0.6)], [0, -19, "glow_purple", Color(0.8, 0.45, 1.0)]]:
		for i in 5:
			var a2 := i / 5.0 * TAU + rng.randf()
			var cp := Vector3(c[0] + cos(a2) * 8.5, 0, c[1] + sin(a2) * 8.5)
			var ch := rng.randf_range(0.8, 1.8)
			var lean := Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.1, 0.4))
			var old := b.xf
			b.xf = Transform3D(lean, cp)
			b.lathe(c[2], Vector3.ZERO, [Vector2(0.02, 0), Vector2(0.22, 0.15), Vector2(0.18, ch * 0.8), Vector2(0.02, ch)], 5)
			b.xf = old
		_lamp(Vector3(c[0], 3.2, c[1]), c[3], 3.4, 18.0)
	_lamp(Vector3(0, 3.0, 25), Color(1.0, 0.8, 0.55), 2.0, 11.0)
	_fire(b, 3.5, 24.5)
	_done(b, "Ground", false)
	_sign("外洞", Vector3(0, 3.6, 20), PI, 90)
	_sign("中洞", Vector3(-6, 3.6, 5), PI * 0.75, 90)
	_sign("中洞", Vector3(6, 3.6, 5), -PI * 0.75, 90)
	_sign("深洞", Vector3(0, 3.6, -12), PI, 90)
	# Outer chamber: about as strong as the hero. Middle: stronger. Heart: strongest, often an elite.
	# Groups return within a few seconds of being beaten, so there is always something to fight.
	var outer := {"again": 2.5, "mul": 1.0, "pages": 0.5, "elite": 0.1}
	var mid := {"again": 3.0, "mul": 1.45, "pages": 0.65, "elite": 0.2}
	var deep := {"again": 3.5, "mul": 2.0, "pages": 0.85, "elite": 0.45}
	_sp(-4, 9, ["shade", "shade", "scorpion"], Callable(), outer)
	_sp(5, 6, ["scorpion", "shade", "scorpion"], Callable(), outer)
	_sp(-13, -1, ["shade", "assassin", "shade"], Callable(), mid)
	_sp(-9, -7, ["cultist", "shade", "cultist"], Callable(), mid)
	_sp(13, -1, ["bronze", "shade", "cultist"], Callable(), mid)
	_sp(9, -7, ["assassin", "shade", "assassin"], Callable(), mid)
	_sp(-3, -18, ["shade", "assassin", "bronze", "shade"], Callable(), deep)
	_sp(4, -22, ["bronze", "assassin", "shade", "assassin"], Callable(), deep)
	# The old swordsman at the very bottom of the cave.
	var b2 := Kit.Batch.new()
	b2.cyl("rock_dark", Vector3(0, 0, -27), 2.2, 0.5, 12)
	_done(b2, "Dais", false)
	_lamp(Vector3(0, 3.0, -26), Color(1.0, 0.85, 0.6), 2.2, 9.0)
	_who("jianchi", "独孤残", 0, -26.2, _look("jianchi"), {"face": 0.0, "mark": func(): return not Game.flag("jianchi")})
	_rocks(26, 5, 28, "rock_dark")
	_motes(Color(0.5, 0.7, 1.0), 90, 6.0, true)

# ---------------------------------------------------------------- 鬼哭崖
func _build_cliff() -> void:
	display_name = "鬼哭崖"
	subtitle = "无面堂总舵 · 上崖的人，都要留下一张脸"
	spawn = Vector3(0, 0.1, -26)
	spawn_yaw = 0.0
	mood = {"top": Color(0.1, 0.06, 0.12), "horizon": Color(0.62, 0.22, 0.2), "sun": Color(1.0, 0.55, 0.45), "sun_e": 1.9, "amb": 1.3,
		"fog": Color(0.3, 0.16, 0.2), "fog_d": 0.012, "mode": "yu", "root": 164.8, "dark": true}
	_ex(0, -31, "marsh", "黑水泽")
	var b := _floor("rock_dark")
	_path(b, 0, -32, 0, -12, 3.2, "dirt_dark")
	_path(b, 0, -12, -5, 0, 3.0, "dirt_dark")
	_path(b, -5, 0, 0, 12, 3.0, "dirt_dark")
	_path(b, 0, 12, 0, 20, 3.4, "dirt_dark")
	# Jagged cliffs on both sides of the way up.
	for i in 30:
		var z := -30.0 + i * 2.1
		for sd in [-1.0, 1.0]:
			var x: float = sd * (17.0 + rng.randf_range(-2.0, 3.0) - maxf(0.0, z) * 0.12)
			var h := rng.randf_range(6.0, 14.0)
			b.lathe("rock_dark", Vector3(x, 0, z), [Vector2(0.02, -0.5), Vector2(3.6, 0.0), Vector2(2.6, h * 0.5), Vector2(1.0, h * 0.85), Vector2(0.02, h)], 6)
			Kit.solid_cyl(self, Vector3(x, 0, z), 3.0, 5.0)
			_avoid.append([x, z, 4.0])
	# The gate: two posts, a beam, torches, and white masks hung on the beam.
	for sd in [-1.0, 1.0]:
		b.cyl("deadwood", Vector3(sd * 3.4, 0, -13), 0.4, 6.0, 8)
		Kit.solid_cyl(self, Vector3(sd * 3.4, 0, -13), 0.5, 4.0)
		_fire(b, sd * 5.2, -12.0)
		_avoid.append([sd * 3.4, -13, 1.5])
	b.box("deadwood", Vector3(0, 5.8, -13), Vector3(8.2, 0.5, 0.5))
	for i in 5:
		b.box("plaster", Vector3(-2.4 + i * 1.2, 5.0 - (i % 2) * 0.25, -13), Vector3(0.36, 0.46, 0.08))
	# Banners along the path.
	for q in [[-8.5, -5], [3.0, 5], [-3.2, 9]]:
		b.cyl("deadwood", Vector3(q[0], 0, q[1]), 0.12, 5.0, 6)
		b.box("flag_red", Vector3(q[0] + 0.7, 3.9, q[1]), Vector3(1.3, 2.0, 0.06))
		_avoid.append([q[0], q[1], 1.2])
	# The stone hall at the top, and the iron cage behind it.
	b.box("stele", Vector3(0, 0.02, 23), Vector3(20, 0.12, 9))
	for sd in [-1.0, 1.0]:
		for zz in [20.0, 26.0]:
			b.cyl("rock_dark", Vector3(sd * 6.5, 0.0, zz), 0.55, 6.6, 10)
			Kit.solid_cyl(self, Vector3(sd * 6.5, 0, zz), 0.65, 5.0)
		_fire(b, sd * 4.0, 19.0)
	b.box("roof", Vector3(0, 6.9, 23), Vector3(16.5, 0.7, 9.5))
	b.box("rock_dark", Vector3(0, 3.5, 27.6), Vector3(15, 6.5, 0.8))
	Kit.solid(self, Vector3(0, 3.0, 27.6), Vector3(15, 6.0, 1.0))
	b.box("glow_purple", Vector3(0, 4.2, 27.1), Vector3(1.6, 2.2, 0.1))
	_lamp(Vector3(0, 4.5, 24), Color(0.85, 0.45, 1.0), 2.6, 14.0)
	for i in 8:
		b.cyl("iron", Vector3(8.0 + (i % 4) * 0.8, 0.0, 21.0 if i < 4 else 23.6), 0.05, 2.8, 5)
	_avoid.append([0, 23, 12])
	_lamp(Vector3(0, 4.0, -11), Color(1.0, 0.55, 0.3), 2.2, 12.0)
	_lamp(Vector3(-4, 4.0, 2), Color(1.0, 0.45, 0.35), 2.0, 12.0)
	_lamp(Vector3(0, 4.0, 12), Color(1.0, 0.5, 0.35), 2.2, 13.0)
	_lamp(Vector3(0, 4.0, -22), Color(1.0, 0.55, 0.4), 1.8, 12.0)
	_done(b, "Ground")
	_sign("无面堂", Vector3(0, 5.83, -13.27), PI, 105)
	# The left envoy holds the middle of the path, the master waits at the hall.
	_who("zuoshi", "阴九", -4.5, 1.0, _look("zuoshi"), {"face": PI, "cond": func(): return not Game.flag("zuoshi")})
	_tr(-4.5, 0, 5.5, "zuoshi", func(): return not Game.flag("zuoshi"))
	_who("wuxiang", "阎无相", 0, 20.5, _look("wuxiang"), {"face": PI, "cond": func(): return str(F().get("hall", "")) != "done"})
	_tr(0, 16.5, 5.0, "wuxiang", func(): return Game.flag("zuoshi") != null and str(F().get("hall", "")) != "done")
	_who("aheng", "阿蘅", 9.2, 22.3, {"female": true, "robe": 0xd8dce8, "trim": 0x6a7a9a, "hair": 0x15110e, "scale": 0.86}, {"face": -1.2,
		"cond": func(): return str(F().get("hall", "")) == "done", "mark": func(): return not Game.flag("aheng")})
	var hall := func(): return str(F().get("hall", "")) != "done"
	var grp := {"mul": 0.85}
	_sp(-5, -19, ["assassin", "assassin", "cultist"], hall, grp)
	_sp(5, -8, ["assassin", "brute", "assassin"], hall, grp)
	_sp(4, 7, ["assassin", "assassin", "assassin"], hall, grp)
	_sp(-6, 13, ["assassin", "bronze", "assassin"], hall, grp)
	_rocks(30, 6, 30, "rock_dark")
	_cones(26, 8, 40, "", true)
	_motes(Color(1.0, 0.4, 0.3), 90, 7.0)

# ---------------------------------------------------------------- 武当山
func _build_mountain() -> void:
	display_name = "武当山"
	subtitle = "武当道观，太极之源"
	spawn = Vector3(0, 0.1, 26)
	spawn_yaw = PI
	mood = {"top": Color(0.35, 0.5, 0.75), "horizon": Color(0.97, 0.9, 0.88), "sun": Color(1.0, 0.92, 0.8), "sun_e": 2.6, "fog": Color(0.92, 0.9, 0.92), "fog_d": 0.007, "mode": "gong", "root": 329.6}
	_ex(0, 31, "town", "青川镇")
	_ex(31, -4, "temple", "少林寺 →")
	_ex(-31, -4, "kunlun", "← 昆仑雪岭")
	var b := _floor("g_mountain")
	for i in 9:
		b.box("stone", Vector3(0, 0.06, 30 - i * 4.2), Vector3(4, 0.12, 3.6))
	_roads.append([Vector3(0, 0, 32), Vector3(0, 0, -14), 3.6])
	_path(b, 3, -4, 32, -4, 3.0)
	_plane(b, "floor", Rect2(-8, -25, 16, 12), 0.05)
	_avoid.append([0, -19, 10])
	_gate(b, Vector3(0, 0, -9), true, 3.2, "武当")
	_done(b, "Ground", false)
	_hall(0, -28.5, 12, 6, "plaster", "真武殿")
	_statue(-6, -15, 0.4)
	_statue(6, -15, -0.4)
	var ok := func(): return str(F().get("elder", "")) != "enemy"
	var dis := func(): return str(F().get("elder", "")) != "enemy" and int(S()["al"]) > -25 and int(F().get("spar", 0)) != 1
	_who("he", "鹤松真人", 0, -19, _look("he", {"scale": 1.15}), {"cond": ok,
		"mark": func(): return (not Game.has("palm") and int(F().get("spar", 0)) != 1) or Game.sect_ready("武当")})
	_who("d1", "武当弟子", -4, -15.5, _look("disciple"), {"face": 0.4, "cond": dis, "dlg": "dis"})
	_who("d2", "武当弟子", 4, -15.5, _look("disciple"), {"face": -0.4, "cond": dis, "dlg": "dis"})
	_tr(0, -16, 6, "he", func(): return int(S()["al"]) <= -25 and not Game.flag("elder") and not Game.has("palm"))
	var cult := func(): return str(F().get("cult", "")) != "joined"
	var foe := func(): return int(S()["al"]) <= -25 or str(F().get("elder", "")) == "enemy"
	_sp(13, 6, ["cultist", "cultist", "cultist"], cult)
	_sp(-13, 2, ["cultist", "cultist"], cult)
	_sp(-8, 16, ["disciple", "disciple"], foe)
	_sp(9, -6, ["disciple", "disciple", "disciple"], foe)
	_cones(70, 12, 48, "pine")
	_rocks(22, 8, 46)
	_plants(36, ["grass_medium_01", "grass_medium_02", "fern_02"])
	_motes(Color(1.0, 0.9, 0.65), 90, 7.0)

# ---------------------------------------------------------------- 争锋台 (门派争锋, see pvp.gd)
## One lane from west to east: each side's spring, hall and two towers. Rock walls part
## the lane from the woods, which hold four camps and, in the north, the steles of 守碑剑魄.
func _build_pvlane() -> void:
	display_name = "争锋台"
	subtitle = "两派对垒 · 破其大殿者胜"
	landmark = Node3D.new()         # the stele over the 剑魄's ground
	landmark.position = Vector3(Pvp.LORD[0], 0, Pvp.LORD[1] - 4.5)
	add_child(landmark)
	var sm := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.0, 2.6, 0.4)
	bm.material = Kit.mat("stele")
	sm.mesh = bm
	sm.position.y = 1.3
	landmark.add_child(sm)
	spawn = Vector3(-Pvp.X_HOME, 0.1, 0)
	spawn_yaw = PI * 0.5
	mood = {"top": Color(0.35, 0.5, 0.75), "horizon": Color(0.97, 0.9, 0.88), "sun": Color(1.0, 0.92, 0.8), "sun_e": 2.6, "fog": Color(0.92, 0.9, 0.92), "fog_d": 0.004, "amb": 1.25, "mode": "gong", "root": 261.6}
	var b := _floor("g_mountain")
	_path(b, -31, 0, 31, 0, 6.5)
	_path(b, 0, -7, 0, -22, 3.0)
	_path(b, 0, 7, 0, 20, 3.0)
	for s in [-1.0, 1.0]:
		_plane(b, "floor", Rect2(s * Pvp.X_BASE - 4.6, -4.0, 9.2, 8.0), 0.05)
		b.cyl("glow_cyan" if s < 0 else "glow_fire", Vector3(s * Pvp.X_HOME, 0.03, 0), 3.2, 0.04, 20)
		b.cyl("stone", Vector3(s * Pvp.X_HOME, 0.0, 0), 3.6, 0.05, 20)
		_avoid.append([s * Pvp.X_BASE, 0, 8.0])
		_avoid.append([s * Pvp.X_HOME, 0, 6.0])
		for x in [Pvp.X_OUT, Pvp.X_IN]:
			b.cyl("stone", Vector3(s * x, 0.0, Pvp.TOWER_Z), 2.1, 0.06, 14)
			_avoid.append([s * x, Pvp.TOWER_Z, 3.0])
		for z in [-7.5, 7.5]:
			var x := 5.5
			while x <= 21.5:
				_rock(b, "rock", Vector3(s * x, 0, z + rng.randf_range(-0.4, 0.4)), rng.randf_range(1.1, 1.5))
				Kit.solid_cyl(self, Vector3(s * x, 0, z), 1.05, 2.0)
				_avoid.append([s * x, z, 1.6])
				x += 1.9
	for c in Pvp.CAMPS:
		b.cyl("dirt_dark", Vector3(c[0], 0.0, c[1]), 3.4, 0.05, 16)
		_fire(b, c[0], c[1] - 2.6)
		_avoid.append([c[0], c[1], 5.0])
	b.cyl("valley_slate", Vector3(Pvp.LORD[0], 0.0, Pvp.LORD[1]), 4.8, 0.06, 18)
	for q in [[-4.5, -27.0, 0.3], [4.5, -27.0, -0.3]]:
		b.box("stele", Vector3(q[0], 1.3, q[1]), Vector3(1.0, 2.6, 0.4), Basis(Vector3.UP, q[2]))
	_avoid.append([Pvp.LORD[0], Pvp.LORD[1], 7.0])
	_avoid.append([0, 0, 9.0])
	_done(b, "Ground", false)
	# tall grass a hero can hide in
	var g := Kit.Batch.new()
	for bu in Pvp.BUSH:
		_avoid.append([bu[0], bu[1], bu[2] + 0.6])
		for i in 22:
			var an := i * 2.4
			var rr: float = sqrt(i / 22.0) * bu[2]
			var hh := rng.randf_range(1.0, 1.5)
			g.lathe("bamboo_g" if i % 3 else "pine", Vector3(bu[0] + cos(an) * rr, 0, bu[1] + sin(an) * rr * 0.85),
				[Vector2(0.02, 0), Vector2(0.55, 0.12 * hh), Vector2(0.42, 0.7 * hh), Vector2(0.03, hh)], 6)
	_done(g, "Bushes", false)
	_cones(64, 12, 48, "pine")
	_rocks(8, 24, 46)
	_plants(30, ["grass_medium_01", "grass_medium_02", "fern_02"])
	_motes(Color(1.0, 0.9, 0.65), 60, 7.0)

# ---------------------------------------------------------------- 黑水泽
func _build_marsh() -> void:
	display_name = "黑水泽"
	subtitle = "毒雾弥漫，血蝎教出没"
	spawn = Vector3(26, 0.1, 0)
	spawn_yaw = -PI * 0.5
	mood = {"top": Color(0.16, 0.12, 0.24), "horizon": Color(0.48, 0.42, 0.5), "sun": Color(0.8, 0.7, 0.95), "sun_e": 1.6, "amb": 0.9, "fog": Color(0.36, 0.3, 0.42), "fog_d": 0.016, "mode": "yu", "root": 220.0, "dark": true}
	_ex(31, 0, "town", "青川镇 →")
	_ex(-31, 0, "firefly", "← 峨眉后山")
	_ex(0, 31, "cliff", "鬼哭崖", func(): return Game.flag("shen") != null,
		func(): return "泽南雾瘴深重，辨不清路。（先查清无面堂的底细）")
	var b := _floor("g_marsh")
	_path(b, 0, 2, 0, 32, 2.6, "dirt_dark")
	for w in [[8, 14, 4], [-12, 18, 5], [18, -4, 3.5], [-4, -18, 4.5], [-24, -18, 3], [2, 22, 3]]:
		_pool(b, w[0], w[1], w[2], "water_dark")
	_path(b, 32, 0, -14, -8, 3.0, "dirt_dark")
	_path(b, -14, -8, -32, 0, 3.0, "dirt_dark")
	_avoid.append([-16, -14, 7])
	# The scorpion altar.
	b.cyl("rock_dark", Vector3(-16, 0, -14), 5.2, 0.5, 24)
	for p in [[-20, -18], [-12, -18], [-20, -10.5], [-12, -10.5]]:
		b.cyl("deadwood", Vector3(p[0], 0, p[1]), 0.36, 3.7, 8)
		_glow(b, "glow_purple", Vector3(p[0], 4.1, p[1]), 0.3)
		_lamp(Vector3(p[0], 4.0, p[1]), Color(0.75, 0.3, 1.0), 1.8, 8.0)
		Kit.solid_cyl(self, Vector3(p[0], 0, p[1]), 0.45, 3.5)
	_scatter(40, 4, 40, func(x, z): _glow(b, ["glow_cyan", "glow_purple", "glow_green"][rng.randi() % 3], Vector3(x, 0.2, z), rng.randf_range(0.1, 0.2)))
	_done(b, "Ground", false)
	var idol := Looks.scorpion(2.4)
	idol.position = Vector3(-16, 0.5, -16.5)
	add_child(idol)
	Kit.solid_cyl(self, Vector3(-16, 0, -16.5), 1.6, 2.0)
	_who("liu", "柳青萝", -16, -10.5, _look("liu"), {"cond": func(): return str(F().get("cult", "")) != "fought",
		"mark": func(): return not Game.flag("cult") or Game.sect_ready("血蝎教")})
	var cult := func(): return str(F().get("cult", "")) != "joined"
	_sp(12, 8, ["scorpion", "scorpion", "scorpion"])
	_sp(4, -10, ["scorpion", "scorpion"])
	_sp(-6, 12, ["scorpion", "scorpion", "scorpion"])
	_sp(16, -12, ["cultist", "cultist"], cult)
	_sp(-2, 2, ["cultist", "cultist", "scorpion"], cult)
	_sp(-22, 6, ["cultist", "cultist", "cultist"], cult)
	_cones(70, 6, 48, "", true)
	_rocks(14, 6, 44, "rock_dark")
	_plants(30, ["grass_medium_01", "fern_02"])
	_motes(Color(0.7, 1.0, 0.6), 110, 4.0)

# ---------------------------------------------------------------- 断碑谷
func _build_valley() -> void:
	display_name = "断碑谷"
	subtitle = "百年前，断霜刀封于此"
	spawn = Vector3(0, 0.1, -26)
	spawn_yaw = 0.0
	mood = {"top": Color(0.2, 0.16, 0.36), "horizon": Color(0.9, 0.58, 0.46), "sun": Color(1.0, 0.6, 0.42), "sun_e": 1.9, "amb": 0.85, "fog": Color(0.6, 0.47, 0.53), "fog_d": 0.011, "mode": "yu", "root": 196.0, "dark": true}
	_ex(0, -31, "town", "青川镇")
	var b := _floor("g_valley")
	_avoid.append([0, 12, 9])
	_roads.append([Vector3(0, 0, -32), Vector3(0, 0, 8), 3.0])
	_avoid.append([0, 7, 8.4])
	_seal = FrostSeal.new()
	_seal.build(self)
	landmark = _seal
	_scatter(26, 6, 30, func(x, z):
		var h := rng.randf_range(1.2, 3.6)
		b.box("stele", Vector3(x, h * 0.5 - 0.1, z), Vector3(1.4, h, 0.45), Basis(Vector3.UP, rng.randf_range(0, TAU)) * Basis(Vector3.FORWARD, rng.randf_range(-0.25, 0.25)))
		Kit.solid_cyl(self, Vector3(x, 0, z), 0.7, 2.0)
		_avoid.append([x, z, 1.5]), 1.5)
	_done(b, "Ground")
	# The stele speaks once on the first visit, then stays silent until both halves of the jade are in hand,
	# or until sunset, when the seal weakens and 剑魄 comes out to meet the hero anyway.
	_tr(0, 9, 7, "jian", func(): return not Game.flag("vboss") and (not Game.flag("stele") or str(F().get("hall", "")) == "done" or Saga.dusk()))
	var seal := func(): return not Game.flag("vboss")
	_sp(-10, -8, ["shade", "shade"], seal)
	_sp(10, -2, ["shade", "shade", "shade"], seal)
	_sp(-8, 6, ["shade", "shade", "shade"], func(): return Game.flag("stele") != null and not Game.flag("vboss"), {"mul": 0.9})
	_rocks(40, 26, 48, "rock_dark")
	_plants(16, ["grass_medium_01"])
	_motes(Color(1.0, 0.65, 0.4), 100, 8.0)

# ---------------------------------------------------------------- 临江渡
func _build_dock() -> void:
	display_name = "临江渡"
	subtitle = "大江东去，刀枪两家隔岸相望"
	spawn = Vector3(-26, 0.1, 0)
	spawn_yaw = PI * 0.5
	bounds = Rect2(-33, -13.6, 66, 47.0)
	mood = {"top": Color(0.3, 0.5, 0.72), "horizon": Color(0.94, 0.88, 0.78), "sun": Color(1.0, 0.86, 0.68), "sun_e": 2.5, "fog": Color(0.86, 0.88, 0.85), "fog_d": 0.006, "mode": "gong", "root": 246.9}
	_ex(-31, 0, "bamboo", "← 竹海")
	_ex(0, 31, "beggar", "破庙")
	var b := _floor("g_dock")
	_avoid.append_array([[-16, -6, 8], [14, -6, 8], [0, 6, 4], [22, 10, 6], [-14, 8, 3]])
	# The river, the stone bank and the jetty.
	_plane(b, "water", Rect2(-90, -80, 180, 65.5), 0.05)
	b.box("stone_blocks", Vector3(0, 0.12, -14.3), Vector3(130, 0.45, 0.9))
	b.box("wood_old", Vector3(0, 0.32, -21.5), Vector3(3.2, 0.22, 15))
	for z in [-15.5, -19.5, -23.5, -27.5]:
		for sd in [-1.0, 1.0]:
			b.cyl("wood", Vector3(sd * 1.45, -0.4, z), 0.14, 1.8, 6)
	# Weapon racks: spears for the escorts, sabres for the blade hall.
	for i in 4:
		b.cyl("bamboo", Vector3(-11.4 + i * 0.35, 0, -2.6), 0.028, 3.1, 5)
		b.lathe("steel", Vector3(-11.4 + i * 0.35, 3.1, -2.6), [Vector2(0.06, 0), Vector2(0.01, 0.28)], 5)
	b.box("wood", Vector3(-10.9, 1.0, -2.6), Vector3(1.7, 0.12, 0.12))
	for i in 3:
		b.cyl("iron", Vector3(18.4 + i * 0.5, 0, -2.6), 0.04, 2.9, 5)
		b.box("steel", Vector3(18.4 + i * 0.5, 3.1, -2.5), Vector3(0.12, 0.75, 0.3))
	b.box("wood", Vector3(18.9, 1.0, -2.6), Vector3(1.9, 0.12, 0.12))
	Kit.solid_cyl(self, Vector3(-10.9, 0, -2.6), 0.8, 1.5)
	Kit.solid_cyl(self, Vector3(18.9, 0, -2.6), 0.9, 1.5)
	# 孙掌柜's stall.
	b.box("wood_old", Vector3(0, 0.48, 5.2), Vector3(3.4, 0.95, 1.1))
	for sd in [-1.0, 1.0]:
		b.cyl("wood", Vector3(sd * 1.7, 0, 6.2), 0.07, 2.6, 6)
	# Pitched fabric awning with a scalloped, bound edge.
	for side in [-1.0, 1.0]:
		b.box("flag_red", Vector3(0, 2.78, 5.8 + 0.6 * side), Vector3(4.0, 0.06, 1.28), Basis(Vector3.RIGHT, side * 0.29))
		for i in 10:
			var h := 0.19 if i % 2 else 0.23
			var x := -1.8 + i * 0.4
			b.box("flag_red", Vector3(x, 2.6 - h * 0.5, 5.8 + 1.2 * side), Vector3(0.395, h, 0.04))
			b.box("cloth_yellow", Vector3(x, 2.62 - h, 5.8 + 1.2 * side), Vector3(0.395, 0.035, 0.05))
	b.box("iron", Vector3(-0.9, 1.1, 5.2), Vector3(0.5, 0.3, 0.4))
	b.box("steel", Vector3(0.6, 1.02, 5.2), Vector3(0.9, 0.12, 0.25), Basis(Vector3.UP, 0.3))
	Kit.solid(self, Vector3(0, 0.6, 5.2), Vector3(3.6, 1.2, 1.2))
	# Flags.
	for f in [[-21.5, -1.5, "flag_red", "镖"], [9.0, -1.5, "flag_blue", "刀"]]:
		b.cyl("wood", Vector3(f[0], 0, f[1]), 0.08, 5.2, 6)
		b.box(f[2], Vector3(f[0] + 0.7, 4.0, f[1]), Vector3(1.3, 1.9, 0.05))
		_sign(f[3], Vector3(f[0] + 0.7, 4.0, f[1]), 0.0, 180)
		Kit.solid_cyl(self, Vector3(f[0], 0, f[1]), 0.3, 3.0)
	# Reed beds to the east, where the pirates hide.
	var reeds := 420 if not Q.is_mobile else 220
	for i in reeds:
		var x := rng.randf_range(14.5, 31.0)
		var z := rng.randf_range(1.0, 22.0)
		if Vector2(x - 22, z - 10).length() < 3.4 or (absf(z - (x - 22) * 0.8 - 8) < 1.4 and x < 26):
			continue
		var top := Vector3(x + rng.randf_range(-0.25, 0.25), rng.randf_range(1.4, 2.5), z + rng.randf_range(-0.25, 0.25))
		_stick(b, "reed", Vector3(x, 0, z), top, 0.035, 0.01, 3)
	_done(b, "Ground", false)
	# Boats moored on the river.
	for bt in [[-10, -21, 0.12], [11, -23, -0.18], [23, -19, 0.32], [-24, -26, -0.4]]:
		var g := Node3D.new()
		g.position = Vector3(bt[0], 0.1, bt[1])
		g.rotation.y = bt[2]
		add_child(g)
		var bb := Kit.Batch.new()
		bb.box("wood_old", Vector3(0, 0.3, 0), Vector3(5.2, 0.5, 1.5))
		bb.box("wood", Vector3(2.8, 0.45, 0), Vector3(0.9, 0.5, 1.0), Basis(Vector3.FORWARD, 0.5))
		bb.box("wood", Vector3(-2.8, 0.45, 0), Vector3(0.9, 0.5, 1.0), Basis(Vector3.FORWARD, -0.5))
		bb.box("wood", Vector3(0, 0.62, 0.72), Vector3(5.0, 0.3, 0.08))
		bb.box("wood", Vector3(0, 0.62, -0.72), Vector3(5.0, 0.3, 0.08))
		var old := bb.xf
		bb.xf = Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-1.2, 0.6, 0))
		bb.lathe("tent", Vector3.ZERO, [Vector2(0.75, -0.01), Vector2(0.75, 1.9)], 10)
		bb.xf = old
		_stick(bb, "bamboo", Vector3(1.6, 0.5, 0.3), Vector3(2.9, 3.2, 0.3), 0.04, 0.03)
		bb.instance(g, "Boat")
		if bt[0] == -10:
			flagship = g
		_boats.append([g, bt[0] * 0.7])
	_hall(-16, -6, 9, 6, "plaster", "长缨镖局")
	_hall(14, -6, 9, 6, "plaster_old", "怒涛刀堂")
	_crates([[-5, -12], [-5.9, -12.3], [5.5, -12], [6.3, -12.4], [25, -11], [-26, -11.5]])
	for c in [[4, -11.5], [4.7, -11], [-27, -10], [-3.5, -11.2]]:
		_cask(self, Vector3(c[0], 0, c[1]), rng.randf_range(0, TAU), 1.0)
		Kit.solid_cyl(self, Vector3(c[0], 0, c[1]), 0.45, 1.0)
	for x in [-26.0, -8.0, 8.0, 26.0]:
		_stone_lantern(Vector3(x, 0, -12.4))
	_stone_lantern(Vector3(-4, 0, 3))
	_stone_lantern(Vector3(4, 0, 3))
	_who("yang", "杨红缨", -16, -1.5, _look("yang"), {"cond": func(): return str(F().get("dock", "")) != "huo",
		"mark": func(): return not Game.flag("dock") or (Game.flag("reed") and not Game.flag("yangZ")) or Game.sect_ready("杨家枪")})
	_who("huo", "霍沉舟", 14, -1.5, _look("huo", {"scale": 1.2}), {"cond": func(): return str(F().get("dock", "")) != "yang",
		"mark": func(): return not Game.flag("dock") or (Game.flag("reed") and not Game.flag("huoZ")) or Game.sect_ready("怒涛刀堂")})
	_who("yu", "老鱼", 0.6, -12.4, {"robe": 0x6a6a58, "trim": 0x3a3a2e, "hair": 0xcccccc, "beard": 0xdddddd, "hat": "straw", "hatC": 0xa88a4a, "scale": 0.92},
		{"face": PI, "mark": func(): return str(F().get("dock", "")) == "q" and not Game.flag("yu")})
	_who("jinglan", "恒山派 静岚师太", -14, 8, {"female": true, "robe": 0x8a8a90, "trim": 0xe8e4da, "hat": "cap", "hatC": 0x5a5a62, "hair": 0x2a2a2e, "bun": false, "scale": 0.96},
		{"face": 2.4, "mark": func(): return int(S()["al"]) > -30 and ((not Game.flag("hua") and int(S()["silver"]) >= 30) or (Game.flag("hua") and not Game.flag("hs2") and (Game.flag("reed") or int(S()["lv"]) >= 7)))})
	_who("sun", "孙掌柜", 0, 6.6, {"robe": 0x7a5a3a, "trim": 0xe8dcc0, "hair": 0x2a1e14, "beard": 0x2a1e14, "hat": "cap", "hatC": 0x3a2a1a}, {"face": PI})
	_tr(22, 10, 6, "reeds", func(): return Game.flag("yu") and not Game.flag("reed"))
	var pir := func(): return not Game.flag("reed")
	_sp(22, -6, ["pirate", "pirate"], pir)
	_sp(8, 18, ["pirate", "pirate", "pirate"], pir)
	_sp(-6, 16, ["pirate", "pirate"], pir)
	_trees(40, 18, 48, ["broad", "broad", "willow"])
	_rocks(10, 10, 40)
	_plants(40, ["grass_medium_01", "grass_medium_02", "fern_02"])
	_motes(Color(1, 1, 0.95), 80, 8.0, false, 0.08)

# ---------------------------------------------------------------- 少林寺
func _build_temple() -> void:
	display_name = "少林寺"
	subtitle = "天下武功出少林"
	spawn = Vector3(-26, 0.1, 0)
	spawn_yaw = PI * 0.5
	mood = {"top": Color(0.34, 0.48, 0.72), "horizon": Color(0.96, 0.89, 0.82), "sun": Color(1.0, 0.84, 0.62), "sun_e": 2.6, "fog": Color(0.92, 0.88, 0.85), "fog_d": 0.006, "mode": "gong", "root": 293.7}
	_ex(-31, 0, "mountain", "← 武当山")
	_ex(31, 0, "huashan", "华山 →")
	var b := _floor("g_temple")
	_plane(b, "floor", Rect2(-14, -19, 28, 22), 0.05)
	_avoid.append([0, -8, 15.5])
	_path(b, -32, 0, -13, 0, 3.6)
	_gate(b, Vector3(-12, 0, 0), false, 2.8, "少林寺")
	# Incense burner.
	b.lathe("bronze", Vector3(0, 0, -6), [Vector2(0.75, 0), Vector2(0.95, 1.1), Vector2(1.05, 1.1), Vector2(1.05, 1.22), Vector2(0.02, 1.22)], 12)
	for i in 3:
		b.cyl("bamboo", Vector3(-0.25 + i * 0.25, 1.2, -6), 0.02, 0.9, 4)
		_glow(b, "glow_fire", Vector3(-0.25 + i * 0.25, 2.12, -6), 0.045)
	Kit.solid_cyl(self, Vector3(0, 0, -6), 1.2, 1.3)
	# Bell tower.
	var bx := 14.0
	var bz := -6.0
	for o in [[-1.7, -1.7], [1.7, -1.7], [-1.7, 1.7], [1.7, 1.7]]:
		b.cyl("lacquer", Vector3(bx + o[0], 0, bz + o[1]), 0.19, 4.4, 8)
		Kit.solid_cyl(self, Vector3(bx + o[0], 0, bz + o[1]), 0.3, 4.0)
	b.box("wood", Vector3(bx, 4.45, bz), Vector3(4.6, 0.3, 4.6))
	b.lathe("roof", Vector3(bx, 4.6, bz), [Vector2(3.6, 0), Vector2(0.05, 1.7)], 4)
	b.box("wood", Vector3(bx, 3.05, bz), Vector3(0.1, 0.1, 2.8))
	# Footprint of the five-storey pagoda.
	Kit.solid(self, Vector3(-15, 2.0, -11), Vector3(3.6, 4.0, 3.6))
	# Practice posts.
	for i in 6:
		var p := Vector3(8 + (i % 3) * 1.6, 0, 3 + floorf(i / 3.0) * 1.6)
		b.cyl("wood_old", p, 0.22, 1.8, 8)
		Kit.solid_cyl(self, p, 0.3, 1.8)
	_done(b, "Ground")
	var bell := Kit.Batch.new()
	bell.lathe("bronze", Vector3(0, -1.25, 0), [Vector2(0.86, 0), Vector2(0.72, 0.12), Vector2(0.62, 0.5), Vector2(0.55, 1.0), Vector2(0.42, 1.2), Vector2(0.02, 1.25)], 16)
	_bell = bell.instance(self, "Bell")
	_bell.position = Vector3(bx, 2.95, bz)
	Kit.solid_cyl(self, Vector3(bx, 0, bz), 1.0, 2.5)
	for p in [[-5, -1.5], [5, -1.5], [-5, -12], [5, -12]]:
		_stone_lantern(Vector3(p[0], 0, p[1]))
	_hall(0, -19.5, 15, 7, "plaster", "大雄宝殿")
	var ok := func(): return str(F().get("temple", "")) != "enemy"
	_who("liao", "了尘", 0, -12.6, _look("liaochen", {"scale": 1.15}), {"cond": ok,
		"mark": func(): return not Game.flag("temple") or str(F().get("temple", "")) == "trial" or Game.sect_ready("少林")})
	_who("jing", "知客僧净心", -7, -3, _look("monk"), {"face": 0.6, "cond": ok})
	_who("shami", "小沙弥", 6.5, -2.5, _look("monk", {"kid": true, "scale": 0.72}), {"face": -0.7, "cond": ok})
	_sp(-6, 8, ["monk", "monk"], func(): return (int(S()["al"]) <= -30 and not Game.flag("atone")) or str(F().get("temple", "")) == "enemy")
	_sp(10, 6, ["monk", "monk", "monk"], func(): return str(F().get("temple", "")) == "enemy")
	_trees(14, 17, 27, ["blossom", "broad"])
	_cones(56, 18, 48, "pine")
	_rocks(16, 10, 44)
	_plants(36, ["grass_medium_01", "grass_medium_02", "fern_02"])
	_motes(Color(0.9, 0.5, 0.2), 110, 9.0, false, 0.4)

# ---------------------------------------------------------------- 峨眉后山
func _build_firefly() -> void:
	display_name = "峨眉后山"
	subtitle = "萤火漫山，峨眉女侠夜巡于此"
	spawn = Vector3(26, 0.1, 0)
	spawn_yaw = -PI * 0.5
	mood = {"top": Color(0.02, 0.04, 0.1), "horizon": Color(0.12, 0.18, 0.28), "sun": Color(0.55, 0.7, 1.0), "sun_e": 0.9, "amb": 0.85, "fog": Color(0.08, 0.13, 0.2), "fog_d": 0.014, "mode": "yu", "root": 207.7, "dark": true, "night": true}
	_ex(31, 0, "marsh", "黑水泽 →")
	_ex(0, -31, "tang", "唐家堡")
	var b := _floor("g_firefly")
	_path(b, 32, 0, 6, -2, 3.0, "dirt_dark")
	_path(b, 6, -2, -12, -9, 3.0, "dirt_dark")
	_path(b, 6, -2, 14, 14, 2.6, "dirt_dark")
	_avoid.append_array([[-12, -14, 7], [14, 14, 5]])
	_pool(b, -2, 9, 3.6, "water_dark")
	Kit.solid_cyl(self, Vector3(-2, 0, 9), 3.0, 1.0)
	for i in 9:
		var a := rng.randf_range(0, TAU)
		var d := rng.randf_range(0.5, 3.0)
		b.lathe("teal", Vector3(-2 + cos(a) * d, 0.06, 9 + sin(a) * d * 0.85), [Vector2(0.02, 0), Vector2(rng.randf_range(0.22, 0.34), 0)], 8)
	for i in 9:
		var a2 := i / 9.0 * TAU
		_rock(b, "rock_dark", Vector3(14 + cos(a2) * 4.2, 0, 14 + sin(a2) * 4.2), rng.randf_range(0.45, 0.7))
	for p in [[0, -4], [8, -1], [-6, -10], [4, 6], [12, 9]]:
		b.cyl("deadwood", Vector3(p[0], 0, p[1]), 0.06, 2.4, 6)
		_glow(b, "glow_warm", Vector3(p[0], 2.5, p[1]), 0.28)
		_lamp(Vector3(p[0], 2.5, p[1]), Color(1.0, 0.7, 0.38), 2.2, 9.0)
		Kit.solid_cyl(self, Vector3(p[0], 0, p[1]), 0.2, 2.4)
	_scatter(70, 4, 40, func(x, z): _glow(b, ["glow_cyan", "glow_green", "glow_green"][rng.randi() % 3], Vector3(x, 0.18, z), rng.randf_range(0.08, 0.18)))
	_done(b, "Ground", false)
	_hall(-12, -14, 9, 6, "plaster_old", "峨眉派")
	_who("su", "苏晚萤", -12, -9.5, {"female": true, "robe": 0xe8eef0, "trim": 0x3a7a6a, "hair": 0x120e10, "long": true, "pin": 0x9affd0, "wep": "twin", "scarf": 0x9fd8c8},
		{"mark": func(): return (not Game.flag("grove") and str(F().get("face", "")) != "joined" and not Game.flag("q_grove")) or (Game.flag("grove") and not Game.flag("suZ")) or Game.sect_ready("峨眉")})
	_who("aluo", "阿萝", -3.5, -6, {"female": true, "robe": 0x3a7a6a, "trim": 0xc8f0d8, "hair": 0x161012, "long": true, "scale": 0.9}, {"face": 0.4})
	_who("die", "小蝶", -8.6, -8.8, {"female": true, "kid": true, "robe": 0xf0d8e8, "trim": 0x9a5a8a, "hair": 0x161012, "scale": 0.72}, {"face": -0.5, "cond": func(): return Game.flag("grove")})
	var cap := func(): return not Game.flag("grove") and str(F().get("face", "")) != "joined"
	_tr(14, 14, 6, "grove", cap)
	_sp(6, -2, ["assassin", "assassin"], cap)
	_sp(-4, 16, ["assassin", "assassin", "assassin"], cap)
	_cones(50, 13, 46, "teal")
	_bamboo(18, 22, 46)
	_rocks(12, 8, 40, "rock_dark")
	_plants(30, ["grass_medium_01", "fern_02"])
	_motes(Color(0.85, 1.0, 0.5), 220, 4.5)

# ---------------------------------------------------------------- 华山
func _build_huashan() -> void:
	display_name = "华山"
	subtitle = "论剑台上，剑气凌云"
	spawn = Vector3(-26, 0.1, 0)
	spawn_yaw = PI * 0.5
	mood = {"top": Color(0.3, 0.46, 0.74), "horizon": Color(0.92, 0.9, 0.9), "sun": Color(1.0, 0.94, 0.86), "sun_e": 2.8, "fog": Color(0.9, 0.92, 0.95), "fog_d": 0.009, "mode": "gong", "root": 349.2}
	_ex(-31, 0, "temple", "← 少林寺")
	var b := _floor("g_huashan")
	_path(b, -32, 0, -10, 0, 3.4, "stone")
	# The duelling terrace: a raised ring of stone with sword steles around it.
	_plane(b, "floor", Rect2(-10, -20, 20, 22), 0.05)
	_avoid.append([0, -10, 13])
	for i in 8:
		var a := i / 8.0 * TAU + 0.39
		var p := Vector3(cos(a) * 10.5, 0, -10 + sin(a) * 10.5)
		b.box("stele", p + Vector3(0, 1.5, 0), Vector3(0.7, 3.0, 0.35), Basis(Vector3.UP, -a + PI * 0.5))
		b.box("steel", p + Vector3(0, 3.4, 0), Vector3(0.07, 1.4, 0.02), Basis(Vector3.UP, -a))
		Kit.solid_cyl(self, p, 0.5, 3.0)
	_gate(b, Vector3(-10.5, 0, 0), false, 2.8, "论剑台")
	# Cliff walls of piled rock to the north, with lone pines.
	for i in 16:
		var x := -28.0 + i * 3.7
		_rock(b, "rock", Vector3(x, 0, -27 + sin(i * 1.7) * 2.0), rng.randf_range(2.4, 4.2))
	_avoid.append_array([[-14, -27, 16], [14, -27, 16]])
	_done(b, "Ground")
	_hall(0, -24.5, 11, 5, "plaster", "剑气堂")
	for q in [[-6, -1.5], [6, -1.5]]:
		_stone_lantern(Vector3(q[0], 0, q[1]))
	var ok := func(): return int(F().get("hua", 0)) != 9
	var calm := func(): return int(F().get("hua", 0)) != 9 and int(S()["al"]) > -25 and int(F().get("hua", 0)) != 1
	_who("gu", "顾长风", 0, -17, _look("gu"), {"cond": ok, "mark": func(): return not Game.has("guajian") or Game.sect_ready("华山")})
	_who("hs1", "华山弟子", -4.5, -13, _look("hsdis"), {"face": 0.5, "cond": calm, "dlg": "hsd"})
	_who("hs2", "华山弟子", 4.5, -13, _look("hsdis"), {"face": -0.5, "cond": calm, "dlg": "hsd"})
	_tr(0, -12, 7, "gu", func(): return int(S()["al"]) <= -25 and not Game.flag("hua"))
	var foe := func(): return int(F().get("hua", 0)) == 9
	_sp(-8, 10, ["hsdis", "hsdis"], foe)
	_sp(12, 4, ["hsdis", "hsdis", "hsdis"], foe)
	# Robbers on the mountain road, whoever you are.
	_sp(-16, 12, ["assassin", "assassin", "bandit"])
	_sp(16, 16, ["bandit", "bandit", "brute"])
	_cones(46, 13, 46, "pine")
	_rocks(40, 12, 46)
	_plants(26, ["grass_medium_01", "fern_02"])
	_motes(Color(1.0, 1.0, 1.0), 120, 10.0, false, 0.25)

# ---------------------------------------------------------------- 丐帮破庙
func _build_beggar() -> void:
	display_name = "破庙"
	subtitle = "丐帮总舵，天下叫花是一家"
	spawn = Vector3(0, 0.1, -26)
	spawn_yaw = 0.0
	mood = {"top": Color(0.3, 0.36, 0.5), "horizon": Color(0.95, 0.7, 0.45), "sun": Color(1.0, 0.72, 0.45), "sun_e": 2.3, "fog": Color(0.8, 0.7, 0.58), "fog_d": 0.008, "mode": "yu", "root": 220.0}
	_ex(0, -31, "dock", "临江渡")
	var b := _floor("g_beggar")
	_path(b, 0, -32, 0, -6, 3.0)
	_plane(b, "floor", Rect2(-9, -8, 18, 14), 0.05)
	_avoid.append([0, 0, 12])
	# Broken walls around the temple yard.
	for w in [[-9, -1, 0.6, 10], [9, 2, 0.6, 8], [-4, 6, 8, 0.6], [6, 6, 4, 0.6]]:
		b.box("plaster_old", Vector3(w[0], 1.1, w[1]), Vector3(w[2], 2.2 + sin(w[0]) * 0.4, w[3]))
		Kit.solid(self, Vector3(w[0], 1.1, w[1]), Vector3(maxf(w[2], 0.8), 2.2, maxf(w[3], 0.8)))
	# A cooking fire, straw beds and cracked jars.
	_fire(b, 3, -3)
	for q in [[-5, -4], [-6, -1], [-4.5, 2], [5.5, 1]]:
		b.box("reed", Vector3(q[0], 0.09, q[1]), Vector3(1.9, 0.14, 0.9), Basis(Vector3.UP, q[0] * 0.3))
	for q in [[6.5, -5], [7.2, -4.2], [-7, 4]]:
		b.lathe("wood_old", Vector3(q[0], 0, q[1]), [Vector2(0.3, 0), Vector2(0.5, 0.5), Vector2(0.32, 0.95), Vector2(0.02, 0.95)], 10)
		Kit.solid_cyl(self, Vector3(q[0], 0, q[1]), 0.5, 1.0)
	_tent(b, -14, -6)
	_tent(b, 14, -10)
	_done(b, "Ground")
	_hall(0, 10.5, 12, 6, "plaster_old", "土地庙")
	_lamp(Vector3(3, 1.2, -3), Color(1.0, 0.6, 0.3), 2.4, 10.0)
	var ok := func(): return int(F().get("gb", 0)) != 9
	var calm := func(): return int(F().get("gb", 0)) != 9 and int(S()["al"]) > -25
	_who("ge", "葛三碗", 0, 4.2, _look("ge"), {"face": PI, "cond": ok, "mark": func(): return not Game.has("lianhua") or Game.sect_ready("丐帮")})
	_who("gb1", "丐帮弟子", -3.5, -2.5, _look("gaidi"), {"face": 0.9, "cond": calm, "dlg": "gbd"})
	_who("gb2", "丐帮弟子", 5, -1, _look("gaidi", {"scale": 0.8}), {"face": -1.2, "cond": calm, "dlg": "gbd"})
	_tr(0, -2, 6, "ge", func(): return int(S()["al"]) <= -25 and not Game.flag("gb"))
	var foe := func(): return int(F().get("gb", 0)) == 9
	_sp(-12, -14, ["gaidi", "gaidi", "gaidi"], foe)
	_sp(12, -16, ["gaidi", "gaidi"], foe)
	_sp(16, 10, ["brute", "bandit", "bandit"], func(): return not Game.flag("gb"))
	_sp(-18, 12, ["bandit", "bandit", "brute"])
	_trees(16, 14, 30, ["broad"])
	_cones(40, 16, 46, "autumn")
	_cones(16, 12, 40, "deadwood", true)
	_rocks(14, 10, 42)
	_plants(40, ["grass_medium_01", "grass_medium_02"])
	_motes(Color(1.0, 0.7, 0.35), 90, 6.0, false, 0.3)

# ---------------------------------------------------------------- 唐家堡
func _build_tang() -> void:
	display_name = "唐家堡"
	subtitle = "暗器机关，天下无双"
	spawn = Vector3(0, 0.1, 26)
	spawn_yaw = PI
	mood = {"top": Color(0.05, 0.06, 0.14), "horizon": Color(0.2, 0.16, 0.32), "sun": Color(0.7, 0.6, 1.0), "sun_e": 1.1, "amb": 0.9, "fog": Color(0.12, 0.1, 0.2), "fog_d": 0.012, "mode": "yu", "root": 233.1, "dark": true, "night": true}
	_ex(0, 31, "firefly", "峨眉后山")
	var b := _floor("g_tang")
	_path(b, 0, 32, 0, 6, 3.2, "dirt_dark")
	_plane(b, "floor", Rect2(-12, -20, 24, 24), 0.05)
	_avoid.append([0, -8, 16])
	# The fortress wall with its gate, and lanterns of purple fire.
	for sx in [-1.0, 1.0]:
		b.box("stone", Vector3(sx * 9.5, 1.8, 4.5), Vector3(11, 3.6, 1.2))
		Kit.solid(self, Vector3(sx * 9.5, 1.8, 4.5), Vector3(11, 3.6, 1.2))
		b.box("roof", Vector3(sx * 9.5, 3.75, 4.5), Vector3(11.4, 0.3, 1.8))
	_gate(b, Vector3(0, 0, 4.5), true, 3.2, "唐家堡")
	for q in [[-5, 0], [5, 0], [-9, -9], [9, -9], [-5, -16], [5, -16]]:
		b.cyl("dark", Vector3(q[0], 0, q[1]), 0.09, 2.6, 6)
		_glow(b, "glow_purple", Vector3(q[0], 2.75, q[1]), 0.26)
		_lamp(Vector3(q[0], 2.75, q[1]), Color(0.75, 0.5, 1.0), 2.4, 9.0)
		Kit.solid_cyl(self, Vector3(q[0], 0, q[1]), 0.2, 2.6)
	# Clockwork: dart racks and cog wheels standing in the yard.
	for q in [[-9, -3], [9, -3]]:
		b.box("wood", Vector3(q[0], 1.0, q[1]), Vector3(0.3, 2.0, 2.6))
		for i in 5:
			b.box("steel", Vector3(q[0], 0.5 + i * 0.3, q[1]), Vector3(0.5, 0.04, 2.2))
		Kit.solid(self, Vector3(q[0], 1.0, q[1]), Vector3(0.6, 2.0, 2.6))
	for q in [[-7.5, -14, 1.3], [7.5, -14, 1.0]]:
		b.cyl("wood", Vector3(q[0], 0, q[1]), 0.16, 2.0, 8)
		b.lathe("bronze", Vector3(q[0], 2.0, q[1]), [Vector2(0.2, 0), Vector2(q[2], 0), Vector2(q[2], 0.18), Vector2(0.2, 0.18)], 12)
		for i in 8:
			var ca := i / 8.0 * TAU
			b.box("bronze", Vector3(q[0] + cos(ca) * (q[2] + 0.1), 2.09, q[1] + sin(ca) * (q[2] + 0.1)), Vector3(0.3, 0.18, 0.22), Basis(Vector3.UP, -ca))
		Kit.solid_cyl(self, Vector3(q[0], 0, q[1]), 1.0, 2.4)
	_done(b, "Ground")
	_hall(0, -23, 13, 6, "plaster_old", "千机阁")
	var ok := func(): return int(F().get("tm", 0)) != 9
	_who("tangqi", "唐七娘", 0, -15.5, _look("tangqi"), {"cond": ok, "mark": func(): return not Game.has("xingyu") or Game.sect_ready("唐门")})
	var tl := _look("tangdi")
	tl.erase("mask")
	_who("tm1", "唐门弟子", -4, -11, tl, {"face": 0.5, "cond": ok, "dlg": "tmd"})
	_who("tm2", "唐门弟子", 4, -11, tl, {"face": -0.5, "cond": ok, "dlg": "tmd"})
	var foe := func(): return int(F().get("tm", 0)) == 9
	_sp(-6, -4, ["tangdi", "tangdi", "puppet"], foe)
	_sp(6, 10, ["tangdi", "tangdi"], foe)
	# Outside the wall the old trial puppets still walk, and robbers lie in wait.
	_sp(-16, 14, ["puppet", "puppet"])
	_sp(17, 16, ["assassin", "assassin", "assassin"])
	_bamboo(40, 14, 46)
	_cones(30, 16, 46, "teal")
	_rocks(14, 10, 42, "rock_dark")
	_plants(24, ["fern_02", "grass_medium_01"])
	_motes(Color(0.75, 0.55, 1.0), 150, 5.0)

# ---------------------------------------------------------------- 昆仑雪岭
func _build_kunlun() -> void:
	display_name = "昆仑雪岭"
	subtitle = "万年积雪，只问功夫"
	spawn = Vector3(26, 0.1, -4)
	spawn_yaw = -PI * 0.5
	mood = {"top": Color(0.42, 0.56, 0.78), "horizon": Color(0.95, 0.97, 1.0), "sun": Color(0.95, 0.97, 1.0), "sun_e": 2.4, "amb": 1.0, "fog": Color(0.93, 0.95, 0.98), "fog_d": 0.012, "mode": "yu", "root": 196.0}
	_ex(31, -4, "mountain", "武当山 →")
	var b := _floor("g_kunlun")
	_path(b, 32, -4, 8, -6, 3.0, "snow")
	_plane(b, "stone", Rect2(-9, -20, 18, 16), 0.05)
	_avoid.append([0, -12, 12])
	# A frozen tarn and pillars of ice.
	_pool(b, -12, 8, 5.0, "ice")
	_avoid.append([-12, 8, 6])
	for i in 9:
		var a := rng.randf_range(0, TAU)
		var d := rng.randf_range(6.5, 9.5)
		var p := Vector3(-12 + cos(a) * d, 0, 8 + sin(a) * d)
		var h := rng.randf_range(1.6, 3.8)
		b.lathe("ice", p, [Vector2(0.5, 0), Vector2(0.32, h * 0.6), Vector2(0.02, h)], 5)
		Kit.solid_cyl(self, p, 0.5, 2.0)
	for q in [[-7, -5], [7, -5], [-7, -19], [7, -19]]:
		b.lathe("ice", Vector3(q[0], 0, q[1]), [Vector2(0.7, 0), Vector2(0.45, 2.6), Vector2(0.02, 4.4)], 6)
		_glow(b, "glow_cyan", Vector3(q[0], 1.6, q[1]), 0.2)
		_lamp(Vector3(q[0], 2.0, q[1]), Color(0.6, 0.85, 1.0), 1.6, 8.0)
		Kit.solid_cyl(self, Vector3(q[0], 0, q[1]), 0.7, 3.0)
	# Snow banks.
	for i in 22:
		var a2 := rng.randf_range(0, TAU)
		var d2 := rng.randf_range(14, 40)
		b.lathe("snow", Vector3(cos(a2) * d2, 0, sin(a2) * d2), [Vector2(rng.randf_range(1.5, 3.2), 0), Vector2(1.0, 0.45), Vector2(0.02, 0.7)], 9)
	_done(b, "Ground")
	_hall(0, -24, 11, 5, "plaster", "寒川阁")
	var ok := func(): return int(F().get("kl", 0)) != 1
	_who("nie", "聂寒川", 0, -14, _look("nie"), {"cond": ok, "mark": func(): return not Game.has("hanfeng") or Game.sect_ready("昆仑")})
	_who("kl1", "昆仑弟子", -4.5, -9, _look("kldi"), {"face": 0.5, "dlg": "kld"})
	_who("kl2", "昆仑弟子", 4.5, -9, _look("kldi"), {"face": -0.5, "dlg": "kld"})
	# The snow road is thick with killers who use the storm for cover.
	_sp(14, 8, ["assassin", "assassin", "saber"])
	_sp(-16, -6, ["saber", "saber"])
	_sp(8, 18, ["assassin", "assassin", "assassin"])
	_cones(60, 13, 46, "snow_pine")
	_cones(14, 12, 40, "deadwood", true)
	_rocks(30, 10, 46)
	_motes(Color(1.0, 1.0, 1.0), 260, 9.0, false, 1.1)

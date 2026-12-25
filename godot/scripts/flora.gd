class_name Flora
extends RefCounted
## Trees for the wild maps, drawn as the old landscape painters saw them: pines with a
## crooked trunk and flat clouds of needles, tiered firs, bare and twisted deadwood.
## Every tree is grown from its own place, so a change here never moves anything else.
## Wood goes into the caller's batch and needles into one sheet of cards a forest.

var wood: Kit.Batch
var pads := SurfaceTool.new()      # pine.png
var boughs := SurfaceTool.new()    # fir.png
var has_pads := false
var has_boughs := false
var rnd := RandomNumberGenerator.new()

func _init(b: Kit.Batch) -> void:
	wood = b
	pads.begin(Mesh.PRIMITIVE_TRIANGLES)
	boughs.begin(Mesh.PRIMITIVE_TRIANGLES)

func _at(p: Vector3) -> void:
	rnd.seed = hash(Vector2i(roundi(p.x * 16.0), roundi(p.z * 16.0)))

func _r(a: float, b: float) -> float:
	return rnd.randf_range(a, b)

## A tapering piece of wood, open at both ends: the next piece hides them.
func _stem(key: String, a: Vector3, b: Vector3, r0: float, r1: float, seg: int) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	var st := wood._st(key)
	var t := Kit.tile(key)
	var h := a.distance_to(b) / t
	for i in seg:
		var u0 := TAU * i / seg
		var u1 := TAU * (i + 1) / seg
		var n0 := x * cos(u0) + z * sin(u0)
		var n1 := x * cos(u1) + z * sin(u1)
		var c := TAU * r0 / t / seg
		for v in [[a + n0 * r0, n0, i, 0.0], [a + n1 * r0, n1, i + 1, 0.0], [b + n1 * r1, n1, i + 1, h], [a + n0 * r0, n0, i, 0.0], [b + n1 * r1, n1, i + 1, h], [b + n0 * r1, n0, i, h]]:
			st.set_normal(v[1])
			st.set_uv(Vector2(v[2] * c, v[3]))
			st.add_vertex(v[0])

## Limb in short pieces that bend; returns the points along it.
func _limb(key: String, a: Vector3, dir: Vector3, length: float, r0: float, r1: float, pieces: int, bend: float, lift: float, seg: int) -> Array:
	var pts := [a]
	var d := dir.normalized()
	var p := a
	for i in pieces:
		d = (d + Vector3(_r(-bend, bend), _r(-bend, bend) * 0.5 + lift, _r(-bend, bend))).normalized()
		var q := p + d * length / pieces
		_stem(key, p, q + d * r0 * 0.3, lerpf(r0, r1, float(i) / pieces), lerpf(r0, r1, float(i + 1) / pieces), seg)
		p = q
		pts.append(p)
	return pts

func _quad(st: SurfaceTool, c: Vector3, u: Vector3, v: Vector3, mid: Vector3, ao_low: float, ao_top: float, sway: float) -> void:
	var pts := [c - u - v, c + u - v, c + u + v, c - u + v]
	var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for i in [0, 1, 2, 0, 2, 3]:
		var out: Vector3 = (pts[i] - mid)
		st.set_normal((out.normalized() * 0.8 + Vector3.UP * 0.6).normalized())
		st.set_uv(uvs[i])
		st.set_color(Color(ao_low if i < 2 else ao_top, sway, 0, 1))
		st.add_vertex(pts[i])

## A flat cloud of needles about r wide: a ring of upright fans round a lying one.
func _cloud(c: Vector3, r: float, far: bool) -> void:
	has_pads = true
	var mid := c - Vector3.UP * r * 0.55
	var turn := _r(0, TAU)
	var n := 3 if far else (5 if r > 1.2 else 4)
	for i in n:
		var a := turn + TAU * i / n + _r(-0.25, 0.25)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var s := r * _r(0.72, 0.9)
		var up := (Vector3.UP + out * _r(-0.75, -0.35)).normalized()
		_quad(pads, c + out * r * 0.42 + Vector3.UP * s * 0.05, side * s, up * s * 0.62, mid, 0.42, 1.0, 1.0)
	# The lying card closes the top, seen from the high co-op camera.
	var b := Basis(Vector3.UP, _r(0, TAU)) * Basis(Vector3.RIGHT, _r(-0.2, 0.2))
	_quad(pads, c + Vector3.UP * r * 0.2, b.x * r * 0.95, b.z * r * 0.95, mid, 0.85, 1.0, 1.0)

func pine(p: Vector3, h: float, far := false) -> void:
	_at(p)
	var lean := Vector3(_r(-0.3, 0.3), 1, _r(-0.3, 0.3))
	var trunk := _limb("bark", p - Vector3.UP * 0.1, lean, h, 0.05 * h * 0.9, 0.05, 3 if far else 5, 0.26, 0.12, 5 if far else 7)
	var n := trunk.size() - 1
	_cloud(trunk[n] + Vector3.UP * 0.1, h * _r(0.17, 0.22), far)
	var limbs := 3 if far else rnd.randi_range(5, 6)
	var ang := _r(0, TAU)
	for k in limbs:
		ang += 2.4 + _r(-0.35, 0.35)
		var t := lerpf(0.42, 0.9, float(k) / (limbs - 1))
		var i := mini(int(t * n), n - 1)
		var at: Vector3 = (trunk[i] as Vector3).lerp(trunk[i + 1], t * n - i)
		var reach := h * lerpf(0.36, 0.17, (t - 0.42) / 0.48) * _r(0.85, 1.15)
		var dir := Vector3(cos(ang), _r(-0.05, 0.3), sin(ang))
		var pts := _limb("bark", at, dir, reach, 0.018 * h * (1.2 - t * 0.6), 0.012, 1 if far else 2, 0.22, 0.1, 4)
		var end: Vector3 = pts[pts.size() - 1]
		_cloud(end + Vector3.UP * 0.12, reach * 0.42 + 0.42, far)
		if not far and reach > 1.5:
			_cloud(at.lerp(end, 0.58) + Vector3(_r(-0.4, 0.4), 0.22, _r(-0.4, 0.4)), reach * 0.3 + 0.3, true)

func fir(p: Vector3, h: float, far := false) -> void:
	_at(p)
	has_boughs = true
	var top := p + Vector3(_r(-0.05, 0.05), 1, _r(-0.05, 0.05)) * h
	wood.rod("bark", p - Vector3.UP * 0.1, top, 0.026 * h, 0.02, 5)
	var tiers := 6 if far else 11
	var wide := h * _r(0.26, 0.33)
	var spin := _r(0, TAU)
	for k in tiers:
		var f := float(k) / (tiers - 1)
		var c := p.lerp(top, lerpf(0.17, 0.92, f))
		var ln := wide * lerpf(1.0, 0.16, pow(f, 0.9)) * _r(0.9, 1.1)
		var n := (5 if far else 8) if f < 0.7 else (4 if far else 6)
		var droop := lerpf(-0.42, 0.25, f)
		spin += 0.7
		for i in n:
			var a := spin + TAU * i / n + _r(-0.18, 0.18)
			var out := Vector3(cos(a), droop + _r(-0.1, 0.1), sin(a)).normalized()
			var side := out.cross(Vector3.UP).normalized()
			side = side.rotated(out, _r(-0.5, 0.5))
			var w := ln * 0.4
			_quad(boughs, c + out * ln * 0.5, side * w, out * ln * 0.5, c - Vector3.UP * ln * 0.7, 0.45, 1.0, 0.6 + f * 0.6)
	_quad(boughs, top - Vector3.UP * h * 0.03, Vector3.RIGHT * h * 0.035, Vector3.UP * h * 0.09, top - Vector3.UP, 0.8, 1.0, 1.2)
	_quad(boughs, top - Vector3.UP * h * 0.03, Vector3.BACK * h * 0.035, Vector3.UP * h * 0.09, top - Vector3.UP, 0.8, 1.0, 1.2)

## A dead tree: roots gripping the ground, a twisted trunk, limbs that fork like fingers.
func dead(p: Vector3, h: float, key := "deadwood", far := false) -> void:
	_at(p)
	var r := 0.034 * h + 0.06
	var trunk := _limb(key, p - Vector3.UP * 0.15, Vector3(_r(-0.35, 0.35), 1, _r(-0.35, 0.35)), h * 0.62, r, r * 0.42, 4, 0.3, 0.1, 6)
	if not far:
		for i in 4:
			var a := TAU * i / 4.0 + _r(-0.4, 0.4)
			wood.rod(key, p + Vector3(0, r * 1.7, 0), p + Vector3(cos(a), 0, sin(a)) * r * _r(2.6, 4.2) - Vector3.UP * 0.08, r * 0.55, r * 0.12, 4)
	var n := trunk.size() - 1
	var ang := _r(0, TAU)
	var limbs := 3 if far else 5
	for k in limbs:
		ang += 2.3 + _r(-0.4, 0.4)
		var at: Vector3 = trunk[clampi(n - k / 2, 2, n)]
		var pts := _limb(key, at, Vector3(cos(ang), _r(0.35, 1.0), sin(ang)), h * _r(0.22, 0.4), r * 0.36, r * 0.1, 3, 0.4, 0.06, 4)
		if far:
			continue
		# A tapered shoulder around each junction meets the first bend.
		# No extra draws from the flora RNG, keeping the same tree silhouettes.
		if Q.fine_detail():
			wood.rod(key, at - Vector3.UP * r * 0.65, at.lerp(pts[1], 0.57), r * 0.51, r * 0.33, 6)
		for j in [1, 2, 3]:
			var b := ang + (1.0 if j % 2 else -1.0) * _r(0.5, 1.1)
			_limb(key, pts[j], Vector3(cos(b), _r(0.1, 0.9), sin(b)), h * _r(0.08, 0.17), r * 0.13, 0.008, 2, 0.45, 0.05, 3)

## tint for the needles; snow 0 to 1 lies on what faces the sky.
func leaves(area: Node3D, tint: Color, snow := 0.0, shadows := true) -> void:
	for q in [[has_pads, pads, "pine", "PineNeedles"], [has_boughs, boughs, "fir", "FirNeedles"]]:
		if not q[0]:
			continue
		var mi := MeshInstance3D.new()
		mi.name = q[3]
		mi.mesh = (q[1] as SurfaceTool).commit()
		mi.material_override = needles(q[2], tint, snow)
		if not shadows:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		area.add_child(mi)

static func needles(tex: String, tint: Color, snow := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/foliage.gdshader")
	m.set_shader_parameter("albedo_tex", load("res://assets/gen/" + tex + ".png"))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("backlight", tint * 0.35)
	m.set_shader_parameter("sway", 0.03)
	m.set_shader_parameter("snow", snow)
	return m

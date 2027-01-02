extends Node2D
## One piece of scenery, drawn in a soft cartoon style (rounded shapes with a
## thick dark outline) in a 3/4 top-down view. The node
## sits on the prop's base point so the y-sorted layer puts characters in
## front of or behind it correctly. `k` names the kind, `p` holds its numbers
## (sizes in world units, colours as 0xRRGGBB like the web version's tables).

const U := 16.0
const H := 0.62     # how much one unit of height rises on screen (a steep, looking-down view)
const OL := Color(0.17, 0.11, 0.08)
const OW := 1.5     # outline width, world pixels

var k := ""
var p: Dictionary = {}
var tall := 0.0     # px above the base; tall props fade when the hero walks behind
var t := 0.0
var animated := false

func setup(kind: String, params: Dictionary) -> void:
	k = kind
	p = params
	animated = k in ["boat", "fire", "bellp", "flag"]
	match k:
		"tree": tall = 4.6 * p.get("s", 1.0) * U * H
		"pine": tall = 5.6 * p.get("s", 1.0) * U * H
		"bamboo": tall = 70.0
		"dead": tall = 3.6 * p.get("s", 1.0) * U * H
		"spire": tall = p.get("h", 6.0) * U * H
		"house": tall = 5.0 * U * H + p.d * U * 0.5
		"bellp": tall = 6.0 * U * H
		"gate", "arch": tall = 4.0 * U * H
		"maskgate": tall = 6.2 * U * H
		"cage": tall = 3.0 * U * H
	set_process(animated or k in ["tree", "pine", "bamboo"])
	queue_redraw()

func _process(dt: float) -> void:
	t += dt
	if animated:
		queue_redraw()
	elif G.S.get("weather", true):
		# Sway the cached drawing about its base without rebuilding the canopy.
		skew = (0.034 if k == "bamboo" else 0.016) * sin(t * 1.35 + position.x * 0.028) * cos(t * 0.48 + position.y * 0.012)
	elif skew != 0:
		skew = 0

static func C(v) -> Color:
	return D.col(v)

func up(h: float) -> float:
	return -h * U * H

# ---- primitives with a dark outline --------------------------------------------------
func orect(r: Rect2, c: Color) -> void:
	var rad := minf(2.5, minf(r.size.x, r.size.y) * 0.3)
	var ol := rrect(r.grow(OW), rad + OW * 0.6)
	cpoly(ol, OL)
	aa(ol)
	cpoly(rrect(r, rad), c.darkened(0.2))
	var e := minf(1.6, minf(r.size.x, r.size.y) * 0.22)
	cpoly(rrect(Rect2(r.position, r.size - Vector2(e, e)), rad), c)
	if r.size.x > 4 and r.size.y > 4:
		draw_line(r.position + Vector2(rad, 0.6), Vector2(r.end.x - rad - e, r.position.y + 0.6), c.lightened(0.22), 0.8)

func ocirc(pos: Vector2, r: float, c: Color) -> void:
	draw_circle(pos, r + OW, OL)
	draw_arc(pos, r + OW - 0.2, 0, TAU, 32, OL, 0.6, true)
	draw_circle(pos, r, c.darkened(0.22))
	draw_circle(pos - Vector2(r, r) * 0.12, r * 0.86, c)
	draw_circle(pos - Vector2(r * 0.38, r * 0.42), r * 0.22, Color(c.lightened(0.35), 0.7))

func opoly(pts: PackedVector2Array, c: Color) -> void:
	var q := rnd(pts, 1.6)
	var o := Geometry2D.offset_polygon(q, OW, Geometry2D.JOIN_ROUND)
	if o.size() == 1:
		cpoly(o[0], OL)
		aa(o[0])
	cpoly(q, c.darkened(0.18))
	var ins := Geometry2D.offset_polygon(q, -1.3, Geometry2D.JOIN_ROUND)
	if ins.size() == 1:
		var lit := PackedVector2Array()
		for v in ins[0]:
			lit.append(v + Vector2(-0.6, -0.8))
		cpoly(lit, c)
	else:
		cpoly(q, c)

## a rectangle with rounded corners, as a polygon
func rrect(r: Rect2, rad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	rad = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	var cs := [Vector2(r.end.x - rad, r.position.y + rad), Vector2(r.end.x - rad, r.end.y - rad), Vector2(r.position.x + rad, r.end.y - rad), Vector2(r.position.x + rad, r.position.y + rad)]
	for i in 4:
		for j in 5:
			var a := -PI / 2 + i * PI / 2 + j * PI / 8
			pts.append(cs[i] + Vector2(cos(a), sin(a)) * rad)
	return pts

## the same polygon with its corners rounded off
func rnd(pts: PackedVector2Array, r: float) -> PackedVector2Array:
	var a := Geometry2D.offset_polygon(pts, -r, Geometry2D.JOIN_MITER)
	if a.size() != 1:
		return pts
	var b := Geometry2D.offset_polygon(a[0], r, Geometry2D.JOIN_ROUND)
	return b[0] if b.size() == 1 else pts

func ell(pos: Vector2, rx: float, ry: float, c: Color, n := 24) -> void:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(pos + Vector2(cos(a) * rx, sin(a) * ry))
	cpoly(pts, c)

## a soft edge along an outline, since the renderer does not antialias shapes
func aa(pts: PackedVector2Array) -> void:
	if pts.size() < 3:
		return
	var q := pts.duplicate()
	q.append(pts[0])
	draw_polyline(q, OL, 0.6, true)

func oell(pos: Vector2, rx: float, ry: float, c: Color) -> void:
	ell(pos, rx + OW, ry + OW, OL)
	draw_set_transform(pos, 0, Vector2(1, (ry + OW) / (rx + OW)))
	draw_arc(Vector2.ZERO, rx + OW - 0.2, 0, TAU, 32, OL, 0.6, true)
	draw_set_transform(Vector2.ZERO)
	ell(pos, rx, ry, c)

func shadow(rx: float, ry := -1.0) -> void:
	ell(Vector2(0, 0), rx, ry if ry > 0 else rx * 0.45, Color(0, 0, 0, 0.25))

# ---- many small coloured triangles, sent to the screen in one go ---------------------
var _tp := PackedVector2Array()
var _tc := PackedColorArray()

func tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	_tp.append(a); _tp.append(b); _tp.append(c)
	_tc.append(col); _tc.append(col); _tc.append(col)

## corners in order round the shape; `lo` colours the first two, `hi` the last two
func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, lo: Color, hi: Color) -> void:
	for v in [a, b, c, a, c, d]:
		_tp.append(v)
	for v in [lo, lo, hi, lo, hi, hi]:
		_tc.append(v)

## a slim leaf or blade from `a` along `v`
func blade(a: Vector2, v: Vector2, w: float, c: Color) -> void:
	var n := Vector2(-v.y, v.x).normalized() * w * 0.5
	var m := a + v * 0.38
	tri(a, m - n, m + n, c.darkened(0.12))
	tri(m - n, a + v, m + n, c)

func flush() -> void:
	if _tp.is_empty():
		return
	var idx := PackedInt32Array()
	idx.resize(_tp.size())
	for i in _tp.size():
		idx[i] = i
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, _tp, _tc)
	_tp = PackedVector2Array()
	_tc = PackedColorArray()

## snow and ice maps use very pale tints: what is underneath stays rock or needles
static func pale(c: Color) -> bool:
	return c.v > 0.7 and c.s < 0.22

## A tiled roof: the sides sweep in to the ridge, the eave turns up at its corners.
## `we`/`wr` are the half widths at the eave and the ridge, `ye`/`yt` their heights.
func roof(we: float, ye: float, wr: float, yt: float, c: Color, lift := 7.0, beasts := true) -> void:
	var at := func(u: float, f: float) -> Vector2:
		return Vector2(u * (wr + (we - wr) * pow(1.0 - f, 1.55)), lerpf(ye, yt, f) - lift * pow(absf(u), 3.5) * (1.0 - f) * (1.0 - f))
	var rim := PackedVector2Array()
	for i in 25:
		rim.append(at.call(-1.0 + i / 12.0, 0.0) + Vector2(0, 2.4))
	for i in 9:
		rim.append(at.call(1.0, i / 8.0))
	for i in 9:
		rim.append(at.call(-1.0, 1.0 - i / 8.0))
	var o := Geometry2D.offset_polygon(rim, OW, Geometry2D.JOIN_ROUND)
	if o.size() == 1:
		cpoly(o[0], OL)
		aa(o[0])
	# the painted board under the tiles, then the tiles in rolls and courses
	for i in 24:
		var a: Vector2 = at.call(-1.0 + i / 12.0, 0.0)
		var b: Vector2 = at.call(-1.0 + (i + 1) / 12.0, 0.0)
		quad(a + Vector2(0, 2.4), b + Vector2(0, 2.4), b, a, C(0x6a2a20), C(0x8e3a2a))
	var rolls := maxi(5, int(we * 2.0 / 4.6))
	var rows := maxi(3, int(absf(ye - yt) / 4.6))
	for i in rolls:
		for j in rows:
			var f0 := float(j) / rows
			var f1 := float(j + 1) / rows
			for part in [[0.0, 0.3, -0.3], [0.3, 0.52, 0.17], [0.52, 1.0, 0.0]]:
				var u0: float = -1.0 + 2.0 * (i + part[0]) / rolls
				var u1: float = -1.0 + 2.0 * (i + part[1]) / rolls
				var glow: float = part[2] + 0.1 - 0.22 * (float(i) / rolls) - 0.08 * f0
				var tone := c.lightened(glow) if glow > 0.0 else c.darkened(-glow)
				quad(at.call(u0, f0), at.call(u1, f0), at.call(u1, f1), at.call(u0, f1), tone.lightened(0.07), tone.darkened(0.2))
	for i in rolls:
		var q: Vector2 = at.call(-1.0 + 2.0 * (i + 0.41) / rolls, 0.0) + Vector2(0, 0.5)
		for j in 6:
			tri(q, q + Vector2.from_angle(j * TAU / 6) * 2.0, q + Vector2.from_angle((j + 1) * TAU / 6) * 2.0, c.darkened(0.45))
			tri(q, q + Vector2.from_angle(j * TAU / 6) * 1.2, q + Vector2.from_angle((j + 1) * TAU / 6) * 1.2, c.lightened(0.24))
	flush()
	var cap := c.darkened(0.22)
	for s in [-1.0, 1.0]:
		var hip := PackedVector2Array()
		for i in 9:
			hip.append(at.call(s * 0.985, 1.0 - i / 8.0))
		hip.append(hip[8] + Vector2(s * 3.2, -3.4))
		draw_polyline(hip, OL, 4.4, true)
		draw_polyline(hip, cap, 2.6, true)
		draw_polyline(hip, cap.lightened(0.22), 0.8, true)
		if beasts:
			for i in 3:
				draw_circle((hip[7] as Vector2).lerp(hip[4], i * 0.3) + Vector2(0, -2.2), 1.3, OL)
				draw_circle((hip[7] as Vector2).lerp(hip[4], i * 0.3) + Vector2(-0.2, -2.5), 0.8, c.lightened(0.3))
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	for i in 13:
		var u := -1.0 + i / 6.0
		var y := yt - 2.0 * pow(absf(u), 3.0)
		top.append(Vector2(u * (wr + 1.0), y - 4.0))
		low.append(Vector2(u * (wr + 1.0), y + 1.0))
	low.reverse()
	top.append_array(low)
	opoly(top, cap)
	if beasts:
		for s in [-1.0, 1.0]:
			var e := Vector2(s * wr, yt - 4.0)
			opoly(PackedVector2Array([e + Vector2(-3.0 * s, 1), e + Vector2(-2.6 * s, -4), e + Vector2(0.5 * s, -8.5), e + Vector2(5.0 * s, -9.0), e + Vector2(2.2 * s, -6.2), e + Vector2(3.4 * s, -2), e + Vector2(3.0 * s, 1)]), cap)

func h01(i: int) -> float:
	var s := sin(float(i) * 12.9898 + float(p.get("seed", 0)) * 78.233) * 43758.5453
	return s - floor(s)

func _draw() -> void:
	var ink: bool = G.S.get("ink", true) != false
	match k:
		"tree": _ink_tree(false) if ink else _tree()
		"pine": _ink_tree(true) if ink else _pine()
		"bamboo": _bamboo()
		"dead": _dead()
		"rock": _rock()
		"house": _house()
		"lantern": _lantern()
		"gate": _gate(false)
		"arch": _gate(true)
		"fire": _fire()
		"forge": _forge()
		"anvil": orect(Rect2(-7, up(0.7), 14, 7), C(0x3a3a40))
		"tent": _tent()
		"stele": _stele()
		"crate": _crate()
		"chest": _chest()
		"barrel": _barrel()
		"well": _well()
		"log": _log()
		"flag": _flag()
		"rack": _rack()
		"stall": _stall()
		"boat": _boat()
		"pillar": _pillar()
		"column": _column()
		"torch": _torch()
		"pedestal": _pedestal()
		"incense": _incense()
		"bellp": _bellp()
		"slantern": _slantern()
		"post": _post()
		"mush": _mush()
		"reeds": _reeds()
		"dummy": _dummy()
		"crystal": _crystal()
		"spire": _spire()
		"maskgate": _maskgate()
		"cage": _cage()

# ---- trees and plants -----------------------------------------------------------------
func _tree() -> void:
	var s: float = p.get("s", 1.0)
	var cc := C(p.get("c", 0x6faa52))
	var tc := C(p.get("trunk", 0x6a4a2a))
	shadow(18 * s, 7 * s)
	var th := up(2.4 * s)
	orect(Rect2(-3 * s, th, 6 * s, -th), tc)
	draw_rect(Rect2(1 * s, th + 1, 1.6 * s, -th - 2), tc.darkened(0.22))
	var cy := up(3.6 * s)
	var R := 15.0 * s
	var blobs := [Vector2(0, 0), Vector2(-0.6, 0.25), Vector2(0.6, 0.25), Vector2(-0.3, -0.45), Vector2(0.35, -0.4), Vector2(0, 0.45)]
	for b in blobs:
		draw_circle(Vector2(b.x * R, cy + b.y * R), R * 0.62 + OW, OL)
		draw_arc(Vector2(b.x * R, cy + b.y * R), R * 0.62 + OW - 0.2, 0, TAU, 32, OL, 0.6, true)
	for b in blobs:
		draw_circle(Vector2(b.x * R, cy + b.y * R), R * 0.62, cc.darkened(0.22))
	for b in blobs:
		draw_circle(Vector2(b.x * R - R * 0.08, cy + b.y * R - R * 0.12), R * 0.5, cc)
	for b in blobs:
		draw_circle(Vector2(b.x * R - R * 0.16, cy + b.y * R - R * 0.22), R * 0.3, cc.lightened(0.1))
	for i in 14:
		var q := Vector2((h01(i) - 0.5) * R * 1.5, cy + (h01(i + 7) - 0.55) * R * 1.2)
		var up_side := q.y < cy
		draw_set_transform(q, -0.5 + h01(i + 30), Vector2(1.0, 0.6))
		draw_circle(Vector2.ZERO, R * 0.1, cc.lightened(0.22) if up_side else cc.darkened(0.3))
		draw_set_transform(Vector2.ZERO)
	draw_arc(Vector2(R * 0.1, cy + R * 0.25), R * 0.75, 0.2, PI - 0.4, 14, Color(cc.darkened(0.4), 0.5), R * 0.12)
	if p.get("blossom", false):
		for i in 10:
			var q2 := Vector2((h01(i + 3) - 0.5) * R * 1.5, cy + (h01(i + 11) - 0.5) * R * 1.1)
			draw_circle(q2, 1.3, Color(1, 0.88, 0.92))

## The 山水 look's trees, as a painter brushes them: a dark trunk that leans and
## bends, branches drawn out to either side, and on each a flat pad of foliage,
## shaded beneath, with a few pale strokes of needles or leaves along its top.
const INKC := Color(0.14, 0.125, 0.11)

func _ink_tree(pine: bool) -> void:
	var s: float = p.get("s", 1.0)
	var cc := C(p.get("c", 0x3a6046 if pine else 0x6faa52))
	var snow := pale(cc)
	var leaf: Color
	if pine:
		leaf = Color(0.26, 0.39, 0.37).lerp(cc, 0.3)
		if snow:
			leaf = Color(0.33, 0.44, 0.46)
	else:
		leaf = Color(0.42, 0.53, 0.4).lerp(cc, 0.45)
	var hgt := (4.5 if pine else 3.8) * s
	shadow(15 * s, 6 * s)
	# the trunk: one stroke from a wide foot to a fine tip, leaning and bending
	var lean := (h01(1) - 0.5) * 12.0 * s
	var bend := (h01(2) - 0.5) * 5.0 * s
	var tx := func(f: float) -> float: return lean * pow(f, 1.4) + bend * sin(f * PI)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 9:
		var f := i / 8.0
		var w := lerpf(3.6, 0.9, f) * s
		var y := up(hgt * f)
		left.append(Vector2(tx.call(f) - w, y))
		right.append(Vector2(tx.call(f) + w, y))
	right.reverse()
	var trunk := left + right
	cpoly(trunk, INKC)
	aa(trunk)
	draw_polyline(PackedVector2Array([Vector2(tx.call(0.05) + 1.2 * s, up(hgt * 0.05)), Vector2(tx.call(0.5) + 0.8 * s, up(hgt * 0.5))]), Color(0.42, 0.36, 0.3, 0.8), 0.9 * s, true)
	# the boughs, from the lowest up, each with its pad
	var pads := []
	var n := 4 if pine else 3
	for i in n:
		var f := lerpf(0.42, 0.88, float(i) / maxf(1.0, n - 1.0)) + (h01(i + 5) - 0.5) * 0.06
		var x0: float = tx.call(f)
		var y0 := up(hgt * f)
		var side := (-1.0 if (i + int(h01(9) * 2.0)) % 2 == 0 else 1.0)
		var reach := (1.0 - f * 0.5) * (15.0 if pine else 11.0) * s * (0.75 + 0.35 * h01(i + 12))
		var c := Vector2(x0 + side * reach, y0 - 2.5 * s)
		draw_polyline(PackedVector2Array([Vector2(x0, y0), Vector2(x0 + side * reach * 0.55, y0 - 1.0 * s), c]), INKC, 1.5 * s, true)
		var rx := (1.15 - f * 0.45) * (14.0 if pine else 13.0) * s
		pads.append([c, rx, rx * (0.34 if pine else 0.5)])
	var top := Vector2(tx.call(1.0), up(hgt) - 1.0 * s)
	pads.append([top, (8.5 if pine else 12.0) * s, (8.5 if pine else 12.0) * s * (0.4 if pine else 0.55)])
	if not pine:
		# a leafy tree is fuller: a pad either side of the crown
		pads.append([top + Vector2(-9.0 * s, 6.0 * s), 10.0 * s, 5.5 * s])
		pads.append([top + Vector2(9.0 * s, 5.0 * s), 9.5 * s, 5.0 * s])
	for i in pads.size():
		_ink_pad(pads[i][0], pads[i][1], pads[i][2], leaf.darkened(0.05 * (pads.size() - i)), snow, pine, i)
	if p.get("blossom", false):
		for i in 12:
			var pd: Array = pads[i % pads.size()]
			var q: Vector2 = pd[0] + Vector2((h01(i + 3) - 0.5) * pd[1] * 1.5, (h01(i + 11) - 0.7) * pd[2] * 1.2)
			draw_circle(q, 1.5 * s, Color(0.93, 0.62, 0.68))
	flush()

func _ink_pad(c: Vector2, rx: float, ry: float, leaf: Color, snow: bool, pine: bool, i: int) -> void:
	var pts := PackedVector2Array()
	var und := PackedVector2Array()
	for j in 28:
		var a := TAU * j / 28.0
		# the edge wavers a little, as a brush's would
		var wob := 1.0 + (h01(j + i * 31) - 0.5) * (0.16 if pine else 0.24)
		pts.append(c + Vector2(cos(a) * rx * wob, sin(a) * ry * wob))
		und.append(c + Vector2(cos(a) * rx * wob * 0.97, sin(a) * ry * wob * 0.9 + ry * 0.28))
	var o := Geometry2D.offset_polygon(und, OW, Geometry2D.JOIN_ROUND)
	if o.size() == 1:
		cpoly(o[0], INKC)
		aa(o[0])
	cpoly(und, leaf.darkened(0.38))
	cpoly(pts, leaf)
	# pale strokes along the top: needles on a pine, leaves on a broadleaf
	var lit := Color(0.95, 0.97, 1.0) if snow else leaf.lightened(0.32)
	for j in (9 if pine else 7):
		var u := (h01(j * 7 + i * 13) - 0.5) * 1.6
		var q := c + Vector2(u * rx, -ry * 0.15 + absf(u) * ry * 0.3)
		if pine:
			blade(q, Vector2(1.5 + u * 2.0, -ry * 0.55), 1.4, lit)
		else:
			draw_circle(q, ry * 0.2, Color(lit, 0.85))
	if snow:
		var cap := PackedVector2Array()
		for j in 16:
			var a := PI + PI * j / 15.0
			cap.append(c + Vector2(cos(a) * rx * 0.86, sin(a) * ry * 0.75 - ry * 0.05))
		cpoly(cap, Color(0.95, 0.97, 1.0, 0.92))

func _pine() -> void:
	var s: float = p.get("s", 1.0)
	var cc := C(p.get("c", 0x3a6046))
	var snow := pale(cc)
	if snow:
		cc = C(0x55787c).lerp(cc, 0.18)
	shadow(14 * s, 6 * s)
	orect(Rect2(-2 * s, up(1.0 * s), 4 * s, -up(1.0 * s)), C(0x5a3a2a))
	var tiers := [[0.6, 1.75], [1.4, 1.45], [2.15, 1.12], [2.85, 0.76]]
	for i in tiers.size():
		var y0 := up(tiers[i][0] * s)
		var w: float = tiers[i][1] * s * U * 0.85
		var top := y0 + up(1.5 * s)
		var body := cc.darkened(0.09 * (3 - i))
		# boughs droop and curl at their tips, so the skirt is a row of points
		var n := 7 - i
		var rim := PackedVector2Array([Vector2(0, top)])
		for j in 4:
			var f := (j + 1) / 5.0
			rim.append(Vector2(w * pow(f, 1.35) * 0.96, lerpf(top, y0, f)))
		var hem := []
		for j in n + 1:
			var u := 1.0 - 2.0 * j / n
			hem.append(Vector2(u * w, y0 + 1.5 - 2.4 * u * u + (h01(j + i * 9) - 0.5) * 1.6))
		for j in n + 1:
			rim.append(hem[j])
			if j < n:
				rim.append((hem[j] as Vector2).lerp(hem[j + 1], 0.5) - Vector2(0, 3.2 * s))
		for j in 4:
			var f := 1.0 - (j + 1) / 5.0
			rim.append(Vector2(-w * pow(f, 1.35) * 0.96, lerpf(top, y0, f)))
		var o := Geometry2D.offset_polygon(rim, OW, Geometry2D.JOIN_ROUND)
		if o.size() == 1:
			cpoly(o[0], OL)
			aa(o[0])
		var heart := Vector2(0, lerpf(top, y0, 0.55))
		for j in rim.size():
			var e0 := rim[j]
			var e1 := rim[(j + 1) % rim.size()]
			var tone := body.darkened(0.08 if e0.x + e1.x < 0.0 else 0.26)
			quad(e0, e1, heart, heart, tone, body.darkened(0.2))
		# strokes of needles from the trunk out, bright on the side of the sun
		for j in 26 - i * 4:
			var u := h01(j * 3 + i * 31) * 2.0 - 1.0
			var f := 0.24 + 0.7 * h01(j * 5 + i * 17)
			var q := Vector2(u * w * pow(f, 1.35) * 0.72, lerpf(top, y0 - 3, f))
			var c := body.lightened(0.13 - 0.12 * u) if u < 0.35 else body.darkened(0.04)
			blade(q, Vector2(u * 6.5, 4.2) * s, 3.0 * s, c)
		if snow:
			for j in n:
				var a: Vector2 = Vector2(0, top).lerp(hem[j], 0.62)
				var b: Vector2 = Vector2(0, top).lerp(hem[j + 1], 0.62)
				var g := Color(0.97, 0.99, 1.0).darkened(0.02 + 0.15 * (1.0 - float(j) / n))
				tri(Vector2(0, top), a, b, g)
				tri(a, (hem[j] as Vector2).lerp(hem[j + 1], 0.5) - Vector2(0, 5.2 * s), b, g)
		flush()

func _bamboo() -> void:
	var n: int = p.get("n", 8)
	shadow(26, 9)
	var order := []
	for i in n:
		order.append([(h01(i + 20) - 0.5) * 14, i])
	order.sort()
	for row in order:
		var i: int = row[1]
		var hh: float = lerpf(p.get("h0", 3.2), p.get("h1", 4.8), h01(i + 40)) * U * H
		var c := C([0x6f9a48, 0x7aa656, 0x5f8a40, 0x8aa860][i % 4])
		var b := Vector2((h01(i) - 0.5) * 40, row[0])
		var bend := (h01(i + 60) - 0.5) * 12
		var cane := PackedVector2Array()
		for j in 7:
			var f := j / 6.0
			cane.append(b + Vector2(bend * f * f, -hh * f))
		draw_polyline(cane, OL, 4.6, true)
		draw_polyline(cane, c.darkened(0.12), 2.8, true)
		var side := PackedVector2Array()
		for q in cane:
			side.append(q + Vector2(-0.6, 0))
		draw_polyline(side, c.lightened(0.24), 1.0, true)
		for j in range(1, 6):
			draw_line(cane[j] - Vector2(1.9, 0), cane[j] + Vector2(1.9, 0), c.darkened(0.45), 0.9)
			draw_line(cane[j] + Vector2(-1.5, 0.9), cane[j] + Vector2(1.0, 0.9), c.lightened(0.35), 0.6)
		# sprays of long leaves hanging from the upper joints, dark ones behind
		for pass_ in 2:
			for j in 4:
				var q: Vector2 = cane[3 + j]
				var way := 1.0 if (i + j) % 2 else -1.0
				for l in 5:
					var a := (0.12 + l * 0.29 + h01(i * 7 + j * 3 + l) * 0.25) * (way if l < 4 else -way)
					var v := Vector2(sin(a) * 1.25, 0.35 + 0.65 * absf(cos(a)) - 0.55 * float(l == 4)) * (8.5 + 5.0 * h01(i + j * 5 + l * 11))
					var lc := C([0x5a9644, 0x6fae50, 0x4e8a3e][(i + j + l) % 3])
					if pass_ == 0:
						blade(q + Vector2(0.4, 1.0), v * 1.1, 4.0, OL.lerp(lc, 0.35))
					else:
						blade(q, v, 2.6, lc.lightened(0.1 if v.x < 0 else 0.0))
			flush()

func _dead() -> void:
	var s: float = p.get("s", 1.0)
	var c := C(0x4a3e3a)
	shadow(10 * s, 4 * s)
	var top := Vector2(p.get("lean", 0.0) * 9, up(3.4 * s))
	# [from, bend, to, width at the root, width at the tip]
	var limbs := [[Vector2(0, 1), Vector2(-top.x * 0.5 + 2, top.y * 0.45), top, 5.2 * s, 1.1 * s]]
	for i in 5:
		var f := 0.36 + i * 0.13
		var q := _on(limbs[0], f)
		var way := 1.0 if (i + int(p.get("lean", 0.0) > 0)) % 2 else -1.0
		var ln := (15.0 - i * 1.7 + h01(i) * 5) * s
		var e := q + Vector2(way * ln * 0.85, -ln * (0.45 + 0.4 * h01(i + 5)))
		var limb := [q, q + Vector2(way * ln * 0.55, -ln * 0.08), e, (2.7 - i * 0.3) * s, 0.7 * s]
		limbs.append(limb)
		for j in 2:
			var g := _on(limb, 0.5 + j * 0.28)
			limbs.append([g, g + Vector2(way * 2.0, -3.0) * s, g + Vector2(way * (3.5 - 6.0 * j), -7.5 + j) * s, 1.3 * s, 0.4 * s])
	for x in [-1.0, 1.0]:
		limbs.append([Vector2(x, -4 * s), Vector2(x * 3 * s, -1), Vector2(x * 6.5 * s, 1.5), 3.2 * s, 0.8 * s])
	for ink in [true, false]:
		for l in limbs:
			var a: Vector2 = l[0]
			for i in 7:
				var b := _on(l, (i + 1) / 7.0)
				var w0 := lerpf(l[3], l[4], i / 7.0) * 0.5
				var w1 := lerpf(l[3], l[4], (i + 1) / 7.0) * 0.5
				if ink:
					w0 += 1.1; w1 += 1.1
				var m := (b - a).normalized().orthogonal()
				if m.x > 0: m = -m
				quad(a + m * w0, a - m * w0, b - m * w1, b + m * w1, OL if ink else c, OL if ink else c)
				if not ink:
					quad(a + m * w0, a + m * w0 * 0.2, b + m * w1 * 0.2, b + m * w1, c.lightened(0.2), c.lightened(0.2))
				a = b
		flush()

func _on(l: Array, f: float) -> Vector2:
	return (l[0] as Vector2).lerp(l[1], f).lerp((l[1] as Vector2).lerp(l[2], f), f)

## Broken stone: the outline is fanned from a few inner points and every face
## takes its light from the way it leans, so it reads as cut planes.
func facets(rim: PackedVector2Array, core: Array, c: Color) -> void:
	var o := Geometry2D.offset_polygon(rim, OW, Geometry2D.JOIN_ROUND)
	if o.size() == 1:
		cpoly(o[0], OL)
		aa(o[0])
	cpoly(rim, c.darkened(0.12))
	var n := rim.size()
	for i in n:
		var a := rim[i]
		var b := rim[(i + 1) % n]
		var mid := (a + b) * 0.5
		var k0: Vector2 = core[0]
		for q in core:
			if mid.distance_squared_to(q) < mid.distance_squared_to(k0):
				k0 = q
		var way := (mid - k0).normalized()
		var glow := way.dot(Vector2(-0.6, -0.8)) * 0.2 + (h01(i + 50) - 0.5) * 0.07
		tri(a, b, k0, c.lightened(glow) if glow > 0 else c.darkened(-glow * 1.5))
	flush()

func _rock() -> void:
	var s: float = p.get("s", 1.0)
	var c := C(p.get("c", 0x8a9080))
	var snow := pale(c)
	if snow:
		c = C(0x8296aa)
	shadow(14 * s, 5.5 * s)
	var tall_: float = p.get("sy", 1.0) * 0.95
	var pts := PackedVector2Array()
	for i in 9:
		var a := PI + PI * i / 8.0
		var r := (10.5 + h01(i) * 4.5) * s
		pts.append(Vector2(cos(a) * r, sin(a) * r * tall_ + 1.5))
	pts.append(Vector2(6 * s, 3.4 * s))
	pts.append(Vector2(-5 * s, 3.8 * s))
	var hub := Vector2((h01(12) - 0.4) * 5 * s, -5.5 * s * tall_)
	facets(pts, [hub, hub + Vector2(-5.5, 1.5) * s], c)
	draw_polyline(PackedVector2Array([hub, hub + Vector2(1.6, 3.2) * s, hub + Vector2(0.6, 6.0) * s]), c.darkened(0.4), 0.8, true)
	# what has settled on top: snow in the cold, moss anywhere green
	var green := c.g > c.b and c.v > 0.42
	var cap := Color(0.96, 0.98, 1.0) if snow else (C(0x7d9a52) if green else c.lightened(0.25))
	if snow or green:
		for i in range(2, 6):
			var dip := Vector2(0, (2.4 + h01(i + 20) * 2.6) * s)
			quad(pts[i], pts[i + 1], pts[i + 1] + dip, pts[i] + dip * 0.8, cap, cap.darkened(0.12))
		flush()
	for i in 5:
		var q := Vector2((h01(i + 30) - 0.5) * 22 * s, (3.6 + h01(i + 40)) * s)
		blade(q, Vector2(h01(i + 33) * 3 - 1.5, -4.2 * s), 1.5, cap.darkened(0.28 if not snow else 0.02))
	flush()

## a cluster of glowing cave crystals (the light itself is a separate soft glow)
func _crystal() -> void:
	var c := C(p.get("c", 0x7ac8ff))
	var s: float = p.get("s", 1.0)
	shadow(8 * s, 3 * s)
	for j: int in [0, 2, 1]:
		var ox: float = (j - 1) * 4.2 * s
		var hh := (9.0 + h01(j) * 8.0) * s * (1.35 if j == 1 else 1.0)
		var w := (2.4 + h01(j + 7) * 1.3) * s
		var lean: float = (j - 1) * 2.6 * s
		var pts := PackedVector2Array([Vector2(ox - w, 0), Vector2(ox - w * 0.85 + lean * 0.7, -hh * 0.72), Vector2(ox + lean, -hh),
			Vector2(ox + w * 0.85 + lean * 0.7, -hh * 0.72), Vector2(ox + w, 0)])
		opoly(pts, c)
		cpoly(PackedVector2Array([Vector2(ox + w * 0.1, 0), Vector2(ox + lean * 0.95, -hh * 0.93), Vector2(ox + w * 0.8 + lean * 0.7, -hh * 0.72), Vector2(ox + w * 0.95, 0)]), c.darkened(0.25))
		draw_line(Vector2(ox - w * 0.45, -hh * 0.15), Vector2(ox - w * 0.4 + lean * 0.6, -hh * 0.68), Color(1, 1, 1, 0.6), 1.0)

## a stalagmite: a tall, worn stone tooth rising from the cave floor
func _spire() -> void:
	var c := C(p.get("c", 0x3e3c4a))
	var snow := pale(c)
	if snow:
		c = C(0x7f93ab).lerp(c, 0.15)
	var hh: float = p.get("h", 6.0) * U * H
	var w: float = p.get("w", 1.4) * U
	shadow(w * 1.15, w * 0.42)
	# both flanks step in with the height; a crooked spine parts light from shade
	var n := 6
	var lf := []
	var rt := []
	var sp := []
	for i in n + 1:
		var f := float(i) / n
		var half := w * pow(1.0 - f, 0.72)
		var drift := (h01(3) - 0.5) * w * 0.7 * f
		var y := -hh * f
		lf.append(Vector2(drift - half * (0.86 + 0.28 * h01(i + 10)), y))
		rt.append(Vector2(drift + half * (0.86 + 0.28 * h01(i + 20)), y + hh * 0.03 * float(i > 0 and i < n)))
		sp.append(Vector2(drift + half * (h01(i + 30) - 0.35) * 0.62, y + (w * 0.1 if i == 0 else 0.0)))
	var rim := PackedVector2Array([sp[0]])
	for i in n:
		rim.append(rt[i])
	rim.append(sp[n])
	for i in n:
		rim.append(lf[n - 1 - i])
	var o := Geometry2D.offset_polygon(rim, OW, Geometry2D.JOIN_ROUND)
	if o.size() == 1:
		cpoly(o[0], OL)
		aa(o[0])
	for i in n:
		var g := 0.06 + 0.1 * h01(i + 40) + 0.05 * i / n
		var d := 0.2 + 0.14 * h01(i + 50)
		# each flank is split once more, so no face is a plain slab
		var lm: Vector2 = (lf[i] as Vector2).lerp(sp[i], 0.35 + 0.3 * h01(i + 60))
		var ln: Vector2 = (lf[i + 1] as Vector2).lerp(sp[i + 1], 0.35 + 0.3 * h01(i + 61))
		var rm: Vector2 = (sp[i] as Vector2).lerp(rt[i], 0.35 + 0.3 * h01(i + 70))
		var rn: Vector2 = (sp[i + 1] as Vector2).lerp(rt[i + 1], 0.35 + 0.3 * h01(i + 71))
		quad(lf[i], lm, ln, lf[i + 1], c.lightened(g + 0.08), c.lightened(g + 0.14))
		quad(lm, sp[i], sp[i + 1], ln, c.lightened(g * 0.4), c.lightened(g * 0.7))
		quad(sp[i], rm, rn, sp[i + 1], c.darkened(d), c.darkened(d * 0.7))
		quad(rm, rt[i], rt[i + 1], rn, c.darkened(d + 0.12), c.darkened(d))
		if i > 0:
			tri(lf[i], sp[i], lm + Vector2(0, 2.4), c.darkened(0.16))
			if snow and i < 3:
				# drifts caught on the ledges
				tri(lf[i], (lf[i] as Vector2).lerp(sp[i], 0.8), lm + Vector2(0, -4.5), Color(0.95, 0.98, 1.0))
				tri(rm, rt[i], rm.lerp(rt[i], 0.6) + Vector2(0, -3.4), Color(0.72, 0.81, 0.92))
	if snow:
		var k0 := 3
		for i in range(k0, n):
			quad(lf[i], sp[i], sp[i + 1], lf[i + 1], Color(0.95, 0.98, 1.0), Color(1, 1, 1))
			quad(sp[i], rt[i], rt[i + 1], sp[i + 1], Color(0.7, 0.79, 0.9), Color(0.8, 0.87, 0.95))
		# the snow line runs down the gullies in tongues
		for i in 6:
			var a: Vector2 = (lf[k0] as Vector2).lerp(rt[k0], i / 6.0)
			var b: Vector2 = (lf[k0] as Vector2).lerp(rt[k0], (i + 1) / 6.0)
			tri(a, b, (a + b) * 0.5 + Vector2(0, hh * (0.05 + 0.13 * h01(i + 80))), Color(0.93, 0.97, 1.0) if i < 3 else Color(0.7, 0.79, 0.9))
	flush()

func _reeds() -> void:
	for i in int(p.get("n", 30)):
		var ox = (h01(i) - 0.5) * p.w * U
		var oz = (h01(i + 100) - 0.5) * p.h * U
		var hh := (1.0 + h01(i + 200) * 0.9) * U * H * 1.4
		var c := C([0x9a9a5a, 0xa8a060, 0x8a8a50, 0xb4a868][i % 4])
		var sw := sin(t * 1.5 + ox * 0.1) * 1.5
		var b := Vector2(ox, oz)
		draw_line(b, b + Vector2(sw, -hh), c.darkened(0.2), 1)
		draw_rect(Rect2(b + Vector2(sw - 1, -hh - 4), Vector2(2, 4)), C(0x8a6a3a))

# ---- buildings ----------------------------------------------------------------------------
func _house() -> void:
	var w: float = p.w * U
	var dd: float = p.d * U
	var wall := C(p.wall)
	var wd := C(0x4a3426)
	var hgt := 2.75 * U * H
	var face: int = p.face
	ell(Vector2(0, -4), w * 0.57, 12.0, Color(0, 0, 0, 0.25))
	# stone base
	orect(Rect2(-w / 2 - 3, -hgt, w + 6, hgt + 3), C(0x8a857a))
	for i in int(w / 13):
		draw_line(Vector2(-w / 2 + 6 + i * 13, 0), Vector2(-w / 2 + 6 + i * 13, 3), C(0x5e5a52), 0.8)
	# front wall
	var wr := Rect2(-w / 2, -hgt, w, hgt)
	orect(wr, wall)
	# damp rising from the ground, and one timber rail along the wall
	for i in 12:
		var x := -w / 2 + w * i / 12.0
		quad(Vector2(x, 0), Vector2(x + w / 12.0, 0), Vector2(x + w / 12.0, -3 - 5 * h01(i + 1)), Vector2(x, -3 - 5 * h01(i)), Color(wall.darkened(0.3), 0.55), Color(wall.darkened(0.3), 0.0))
	flush()
	draw_rect(Rect2(-w / 2, -hgt, w, 6), Color(0, 0, 0, 0.18))
	draw_rect(Rect2(-w / 2, -hgt, w, 3), wall.darkened(0.2))
	draw_rect(Rect2(w / 2 - 6, -hgt, 6, hgt), Color(0, 0, 0, 0.08))
	for sx in [-1, 1]:
		draw_rect(Rect2(sx * (w / 2 - 2) - 1.5, -hgt, 3, hgt), wd)
	draw_rect(Rect2(-w / 2, -hgt - 2, w, 3), wd)
	if face == 1:
		# door, windows and lacquered pillars
		orect(Rect2(-10, -hgt * 0.78, 20, hgt * 0.78), C(0x7a2e20))
		draw_line(Vector2(0, -hgt * 0.78), Vector2(0, 0), C(0x3a1a12), 1)
		for sx in [-1, 1]:
			# two leaves: a lattice above, a panel below, a brass ring between
			var dr := Rect2(sx * 5.0 - 3.4, -hgt * 0.7, 6.8, hgt * 0.32)
			draw_rect(dr, C(0xf2cf8a))
			for j in 3:
				draw_line(Vector2(dr.position.x + 1.7 * (j + 1), dr.position.y), Vector2(dr.position.x + 1.7 * (j + 1), dr.end.y), C(0x5a2418), 0.6)
			draw_line(Vector2(dr.position.x, dr.get_center().y), Vector2(dr.end.x, dr.get_center().y), C(0x5a2418), 0.6)
			draw_rect(dr, C(0x4a1c12), false, 0.8)
			draw_rect(Rect2(sx * 5.0 - 3.2, -hgt * 0.27, 6.4, hgt * 0.2), C(0x5e2217), false, 0.8)
			draw_circle(Vector2(sx * 1.7, -hgt * 0.33), 0.9, C(0xe8b84a))
			# the couplet beside the door
			draw_rect(Rect2(sx * 13.2 - 1.7, -hgt * 0.76, 3.4, hgt * 0.56), C(0xb8301f))
			for j in 4:
				draw_rect(Rect2(sx * 13.2 - 0.7, -hgt * 0.72 + j * hgt * 0.125, 1.4, 1.7), C(0x2a120c))
		for sx in [-1, 1]:
			var wx: float = sx * w * 0.3
			_window(Rect2(wx - 7.5, -hgt * 0.76, 15, 12))
			orect(Rect2(sx * (w / 2 - 4) - 2, -hgt, 4, hgt), C(0x8a2a22))
		orect(Rect2(-13, -2, 26, 4), C(0x8a857a))
		if p.get("sign", "") != "":
			orect(Rect2(-18, -hgt - 1, 36, 9), C(0x2a1e16))
	else:
		for sx in [-1, 1]:
			_window(Rect2(sx * w * 0.25 - 7, -hgt * 0.74, 14, 11))
	roof(w / 2 + 14.0, -hgt + 1.0, w * 0.31, -hgt - 27.0 - dd, C(p.roof), 8.0)

## a paper window behind a timber lattice, lit from inside
func _window(r: Rect2) -> void:
	orect(r, C(0x6b4630))
	var q := r.grow(-1.6)
	draw_rect(q, C(0xf4d79a))
	draw_rect(Rect2(q.position, Vector2(q.size.x, q.size.y * 0.4)), C(0xe2bd7c))
	for j in 4:
		var x := q.position.x + q.size.x * (j + 1) / 5.0
		draw_line(Vector2(x, q.position.y), Vector2(x, q.end.y), C(0x5a3a2a), 0.7)
	for j in 2:
		var y := q.position.y + q.size.y * (j + 1) / 3.0
		draw_line(Vector2(q.position.x, y), Vector2(q.end.x, y), C(0x5a3a2a), 0.7)
	draw_rect(Rect2(r.position.x - 1.5, r.end.y, r.size.x + 3, 1.6), C(0x4a3020))

func _bellp() -> void:
	shadow(36, 14)
	var b := C(0x8a3a2a)
	var hgt := 4.4 * U * H
	for sx in [-1, 1]:
		orect(Rect2(sx * 1.7 * U - 2, -hgt, 4, hgt), b)
	for sx in [-1, 1]:
		orect(Rect2(sx * 1.7 * U - 2, -hgt - 18, 4, hgt), b.darkened(0.2))
	var bell_c := C(0xb88a3a)
	var sw := sin(t * 0.8) * 2
	draw_line(Vector2(0, -hgt + 6), Vector2(sw, -hgt + 16), C(0x4a3422), 2)
	opoly(PackedVector2Array([Vector2(sw - 6, -hgt + 16), Vector2(sw + 6, -hgt + 16), Vector2(sw + 10, -hgt + 34), Vector2(sw - 10, -hgt + 34)]), bell_c)
	draw_line(Vector2(sw - 9, -hgt + 30), Vector2(sw + 9, -hgt + 30), bell_c.darkened(0.3), 1)
	roof(3.7 * U, -hgt + 2, 1.5 * U, -hgt - 1.7 * U * H - 14, C(0x4a4648), 8.0)

func _gate(arch: bool) -> void:
	# two red pillars across the path, a dark beam and a tiled roof
	var ang: float = p.get("ang", 0.0)
	var side := Vector2(cos(ang), sin(ang))
	if absf(side.y) > 0.7:
		# a gate across an east-west road is drawn turned towards the viewer, so both pillars show
		side = Vector2(0.62, 0.5 * signf(side.y))
	var half: float = p.get("half", 2.4) * U
	var hgt := (4.4 if arch else 3.7) * U * H
	var pc := C(0xa83a2a if arch else 0x8a2a22)
	for s in [-1, 1]:
		var b: Vector2 = side * half * s
		ell(b, 6, 3, Color(0, 0, 0, 0.3))
		orect(Rect2(b.x - 4, b.y - 4, 8, 5), C(0x8a857a))
		orect(Rect2(b.x - 2.5, b.y - hgt, 5, hgt), pc)
	var l := -side * (half + 10)
	var r := side * (half + 10)
	var by := Vector2(0, -hgt)
	# the beam and the roof have depth, so a gate seen side-on still reads as a gate
	var nrm := Vector2(-side.y, side.x)
	if nrm.x < 0:
		nrm = -nrm
	var dep := 3.0 + 3.5 * absf(side.y)
	var beam := C(0x2a2a30) if not arch else C(0x2a3a3a)
	opoly(PackedVector2Array([l + by + nrm * dep * 0.6, r + by + nrm * dep * 0.6, r + by - nrm * dep * 0.6, l + by - nrm * dep * 0.6]), beam)
	draw_line(l * 0.85 + by + Vector2(0, 7), r * 0.85 + by + Vector2(0, 7), C(0x8a2a22) if not arch else pc, 3)
	# brackets between beam and eave, then the tiled roof along the line of the gate
	draw_set_transform_matrix(Transform2D(side, Vector2(0, 1), by))
	var span := half + 15.0
	for i in 7:
		var x := (i - 3) * half * 0.36
		orect(Rect2(x - 1.6, -5.5, 3.2, 4), C(0x3f6f78) if i % 2 else C(0xb8862e))
	roof(span, -4.0, span * 0.74, -19.0, C(0x465058) if not arch else C(0x3c5a58), 5.0)
	orect(Rect2(-13, 0, 26, 9), C(0xc8963a))
	draw_rect(Rect2(-11, 1.8, 22, 5.4), C(0x1e2430))
	for i in 3:
		draw_rect(Rect2(-7.6 + i * 6, 3.0, 3.2, 3.0), C(0xf0c860))
	draw_set_transform(Vector2.ZERO)
	if p.has("glow"):
		var gc: Color = p.glow
		ell(Vector2(0, -2), half, half * 0.35, Color(gc, 0.12 + sin(Time.get_ticks_msec() / 333.0) * 0.04))

func _tent() -> void:
	var c := C(p.c)
	shadow(26, 10)
	opoly(PackedVector2Array([Vector2(-28, 0), Vector2(28, 0), Vector2(0, up(2.6))]), c)
	cpoly(PackedVector2Array([Vector2(0, 0), Vector2(28, 0), Vector2(0, up(2.6))]), c.darkened(0.18))
	cpoly(PackedVector2Array([Vector2(-5, 0), Vector2(5, 0), Vector2(0, -14)]), Color(0.1, 0.07, 0.05))
	draw_line(Vector2(0, up(2.6)), Vector2(0, up(2.6) - 6), C(0x4a3222), 2)

func _stele() -> void:
	var h: float = p.h
	var c := C(0x8a8696)
	shadow(12, 5)
	var hh := h * U * H
	var lean: float = p.get("rz", 0.0) * hh
	opoly(PackedVector2Array([Vector2(-10, 0), Vector2(10, 0), Vector2(10 + lean, -hh), Vector2(-10 + lean, -hh)]), c)
	cpoly(PackedVector2Array([Vector2(4, 0), Vector2(10, 0), Vector2(10 + lean, -hh), Vector2(4 + lean, -hh)]), c.darkened(0.2))
	if p.get("broken", false):
		cpoly(PackedVector2Array([Vector2(-10 + lean, -hh), Vector2(lean, -hh - 4), Vector2(10 + lean, -hh)]), c)
	for i in int(hh / 8):
		draw_line(Vector2(-6 + lean * (i * 8 + 4) / hh, -i * 8 - 4), Vector2(-1 + lean * (i * 8 + 4) / hh, -i * 8 - 4), c.darkened(0.35), 1)

func _pillar() -> void:
	var hh: float = p.get("h", 4.4) * U * H
	shadow(7, 3)
	orect(Rect2(-4, -hh, 8, hh), C(p.get("c", 0xa83a2a)))
	draw_rect(Rect2(1, -hh, 2, hh), C(p.get("c", 0xa83a2a)).darkened(0.25))
	if p.has("flame"):
		pass

## A stout stone column on a square foot: the three round a story boss's ground.
func _column() -> void:
	var hh := 2.9 * U * H
	var w := 0.62 * U
	var c := C(0xa29a8c)
	shadow(w * 1.7, w * 0.8)
	orect(Rect2(-w * 1.35, -5, w * 2.7, 6), c.darkened(0.12))
	orect(Rect2(-w, -hh, w * 2, hh - 4), c)
	draw_rect(Rect2(-w + 1.2, -hh + 1, 2.2, hh - 6), c.lightened(0.22))
	draw_rect(Rect2(w * 0.35, -hh, w * 0.65, hh - 4), c.darkened(0.22))
	for i in range(1, 4):
		var y := -hh + i * (hh - 5) / 4.0
		draw_line(Vector2(-w, y), Vector2(w, y), c.darkened(0.42), 1.0)
	orect(Rect2(-w * 1.25, -hh - 4, w * 2.5, 5), c.lightened(0.08))

func _torch() -> void:
	shadow(8, 3)
	var hh := 3.6 * U * H
	orect(Rect2(-4, -hh, 8, hh), C(0x2a2430))
	draw_rect(Rect2(1, -hh, 2, hh), C(0x1a1420))

func _pedestal() -> void:
	shadow(10, 4)
	orect(Rect2(-9, -9, 18, 9), C(0x9a9488))

func _lantern() -> void:
	shadow(5, 2)
	var hh := 2.7 * U * H
	orect(Rect2(-1.5, -hh, 3, hh), C(0x3a2a22))
	draw_line(Vector2(0, -hh), Vector2(8, -hh), C(0x3a2a22), 2)
	draw_line(Vector2(7, -hh), Vector2(7, -hh + 3), C(0x1a1414), 1)
	ocirc(Vector2(7, -hh + 7), 4.5, C(0xd8482a))
	draw_rect(Rect2(4, -hh + 2, 6, 1.5), C(0x1a1414))
	draw_rect(Rect2(4, -hh + 11, 6, 1.5), C(0x1a1414))
	draw_circle(Vector2(6, -hh + 6), 1.5, C(0xffb070))

func _slantern() -> void:
	shadow(7, 3)
	orect(Rect2(-3, -14, 6, 14), C(0xa8a49a))
	orect(Rect2(-6, -24, 12, 10), C(0xa8a49a))
	draw_rect(Rect2(-3, -21, 6, 5), C(0xffc070))
	opoly(PackedVector2Array([Vector2(-8, -24), Vector2(8, -24), Vector2(0, -30)]), C(0x8a8680))

func _fire() -> void:
	shadow(12, 5)
	for i in 5:
		var a := i * 1.2
		var d := Vector2(cos(a) * 9, sin(a) * 4)
		draw_line(-d, d, C(0x4a3222), 3)
	for i in 8:
		var a := TAU * i / 8
		ocirc(Vector2(cos(a) * 12, sin(a) * 5), 2, C(0x6a6660))
	var fl := 1.0 + sin(t * 14) * 0.12
	cpoly(PackedVector2Array([Vector2(-6, 0), Vector2(6, 0), Vector2(sin(t * 9) * 2, -18 * fl)]), C(0xff8a2a))
	cpoly(PackedVector2Array([Vector2(-3, 0), Vector2(3, 0), Vector2(sin(t * 11) * 1.5, -10 * fl)]), C(0xffe070))

func _forge() -> void:
	shadow(12, 5)
	orect(Rect2(-10, -12, 20, 12), C(0x5a4a40))
	draw_rect(Rect2(-7, -11, 14, 6), C(0xff6a2a))
	draw_rect(Rect2(-5, -10, 10, 3), C(0xffc060))

## the cave's chest: lacquered wood bound in brass, its lid thrown back once it is opened
func _chest() -> void:
	var wood := C(0x8a3a2a)
	var brass := C(0xe0b050)
	shadow(13, 5)
	if p.get("open", false):
		orect(Rect2(-11, -21, 22, 8), wood.darkened(0.3))
		orect(Rect2(-11, -13, 22, 13), wood)
		draw_rect(Rect2(-9, -14.5, 18, 4), Color(1.0, 0.88, 0.5))
		draw_rect(Rect2(-6, -15.5, 12, 2.5), Color(1.0, 0.97, 0.82))
	else:
		orect(Rect2(-11, -11, 22, 11), wood)
		orect(Rect2(-12, -18, 24, 8), wood.lightened(0.12))
	for x in [-8.0, 6.0]:
		draw_rect(Rect2(x, -10, 2, 9.5), brass)
	orect(Rect2(-2.5, -11, 5, 5), brass)
	draw_circle(Vector2(0, -8.4), 0.9, Color(0.15, 0.1, 0.08))

func _crate() -> void:
	var s: float = p.get("s", 0.8)
	var w := 16.0 * s
	var c := C(0x9a7448)
	shadow(w * 0.7, w * 0.3)
	var fh := w * 0.78
	var th := w * 0.55
	orect(Rect2(-w / 2, -fh, w, fh), c.darkened(0.08))
	orect(Rect2(-w / 2, -fh - th, w, th + 1), c.lightened(0.14))
	for j in 3:
		draw_line(Vector2(-w / 2 + 1, -fh - th + th * (j + 1) / 3.0), Vector2(w / 2 - 1.5, -fh - th + th * (j + 1) / 3.0), c.darkened(0.12), 0.6)
	draw_line(Vector2(-w / 2 + 1, -fh + 1), Vector2(w / 2 - 2, -1.5), c.darkened(0.32), 1.2)
	draw_line(Vector2(-w / 2 + 1, -fh / 2), Vector2(w / 2 - 2, -fh / 2), c.darkened(0.3), 0.8)

func _barrel() -> void:
	shadow(9, 4)
	var c := C(0x6a4a2e)
	orect(Rect2(-8, -12, 16, 12), c)
	for j in 4:
		draw_line(Vector2(-5 + j * 3.4, -11), Vector2(-5 + j * 3.4, -1), c.darkened(0.2), 0.6)
	for yy in [-3.5, -9.0]:
		draw_line(Vector2(-8, yy), Vector2(8, yy), C(0x3a3a3a), 1.2)
		draw_line(Vector2(-7, yy - 0.6), Vector2(-2, yy - 0.6), Color(1, 1, 1, 0.25), 0.5)
	oell(Vector2(0, -12), 8, 5, c.lightened(0.15))
	ell(Vector2(0.5, -11.8), 6, 3.6, c.lightened(0.05))
	draw_line(Vector2(-4, -12.5), Vector2(4, -12.5), c.darkened(0.1), 0.5)

func _well() -> void:
	shadow(20, 8)
	var r := 1.15 * U
	ell(Vector2(0, -6), r + OW, r * 0.5 + OW, OL)
	ell(Vector2(0, 2), r + OW, r * 0.5 + OW, OL)
	draw_rect(Rect2(-r - OW, -6, 2 * (r + OW), 8), OL)
	draw_rect(Rect2(-r, -6, r * 2, 8), C(0x8a8a88))
	ell(Vector2(0, 2), r, r * 0.5, C(0x7a7a78))
	ell(Vector2(0, -6), r, r * 0.5, C(0x9a9a96))
	ell(Vector2(0, -6), r * 0.78, r * 0.38, C(0x1e3036))
	draw_line(Vector2(-r * 0.4, -8), Vector2(r * 0.2, -7), Color(0.6, 0.75, 0.8, 0.6), 1)

func _log() -> void:
	var hh: float = p.get("h", 1.8) * U * H
	shadow(6, 3)
	orect(Rect2(-4, -hh, 8, hh), C(0x6a4a2a))
	draw_rect(Rect2(1, -hh, 2, hh), C(0x4a3220))
	cpoly(PackedVector2Array([Vector2(-4, -hh), Vector2(4, -hh), Vector2(0, -hh - 4)]), C(0x7a5a3a))

func _flag() -> void:
	var hh := 5.2 * U * H
	shadow(5, 2)
	orect(Rect2(-1.5, -hh, 3, hh), C(0x3a2a22))
	var c := C(p.c)
	var wv := sin(t * 3.0) * 2
	opoly(PackedVector2Array([Vector2(2, -hh + 2), Vector2(22, -hh + 2 + wv), Vector2(22, -hh + 26 + wv), Vector2(2, -hh + 24)]), c)

	if p.get("wolf"):
		var h := Vector2(12, -hh + 14 + wv * 0.5)
		var gold := C(0xffdb82)
		draw_line(h + Vector2(-9, -10), h + Vector2(9, -10 + wv), gold, 1)
		draw_line(h + Vector2(-9, 9), h + Vector2(9, 10 + wv), gold, 1)
		var crest := PackedVector2Array()
		for point in [Vector2(-7,-7), Vector2(-2,-4), Vector2(2,-4), Vector2(7,-7), Vector2(5,1), Vector2(0,7), Vector2(-5,1)]:
			crest.append(h + point)
		opoly(crest, gold)
		for side in [-1, 1]:
			draw_line(h + Vector2(side, 1), h + Vector2(4 * side, -1), c.darkened(0.6), 1.2)

func _rack() -> void:
	shadow(16, 5)
	var n: int = p.n
	var hh := 3.0 * U * H
	for i in n:
		var x := -10.0 + i * 20.0 / maxf(1, n - 1)
		draw_line(Vector2(x, 0), Vector2(x, -hh), C(p.pole), 1.5)
		if p.kind == "spear":
			cpoly(PackedVector2Array([Vector2(x - 1.5, -hh), Vector2(x + 1.5, -hh), Vector2(x, -hh - 5)]), C(0xd8dee4))
			draw_circle(Vector2(x, -hh + 3), 1.5, C(0xc8302a))
		else:
			draw_rect(Rect2(x - 1, -hh - 7, 3, 9), C(0xd8dee4))
	orect(Rect2(-14, -12, 28, 2), C(0x4a3422))

func _stall() -> void:
	shadow(30, 10)
	var hh := 2.6 * U * H
	for sx in [-1, 1]:
		draw_line(Vector2(sx * 27, 0), Vector2(sx * 27, -hh), C(0x4a3422), 2)
	orect(Rect2(-27, -12, 54, 12), C(0x7a5a3a))
	orect(Rect2(-14, -17, 8, 5), C(0x8a8a90))
	draw_line(Vector2(4, -14), Vector2(18, -16), C(0xc8ccd2), 2)
	opoly(PackedVector2Array([Vector2(-32, -hh), Vector2(32, -hh), Vector2(28, -hh - 14), Vector2(-28, -hh - 14)]), C(0xa83a2a))
	for i in 6:
		draw_line(Vector2(-30 + i * 12, -hh), Vector2(-27 + i * 11, -hh - 14), C(0xe8d8b0), 2)

func _boat() -> void:
	var c := C(p.c)
	var bob := sin(t * 1.3 + float(p.get("ph", 0.0))) * 1.0
	draw_set_transform(Vector2(0, bob), p.get("ry", 0.0) * 0.5, Vector2.ONE)
	ell(Vector2(0, 3), 44, 12, Color(0, 0, 0, 0.25))
	opoly(PackedVector2Array([Vector2(-42, -6), Vector2(42, -6), Vector2(34, 4), Vector2(-34, 4)]), c)
	draw_rect(Rect2(-40, -8, 80, 3), c.lightened(0.2))
	opoly(PackedVector2Array([Vector2(-20, -8), Vector2(10, -8), Vector2(6, -22), Vector2(-16, -22)]), C(0x3a3226))
	for i in 4:
		draw_line(Vector2(-17 + i * 7, -21), Vector2(-17 + i * 7.5, -9), C(0x2a2218), 1)
	draw_line(Vector2(30, -6), Vector2(46, -34), C(0x4a3422), 2)
	draw_set_transform(Vector2.ZERO)

func _incense() -> void:
	shadow(16, 6)
	opoly(PackedVector2Array([Vector2(-14, -16), Vector2(14, -16), Vector2(11, 0), Vector2(-11, 0)]), C(0xa8844a))
	oell(Vector2(0, -16), 16, 5, C(0x9a7a44))
	for i in 3:
		var x := -4 + i * 4
		draw_line(Vector2(x, -17), Vector2(x, -30), C(0xb88a5a), 1)

func _post() -> void:
	var hh := 1.8 * U * H
	shadow(5, 2)
	orect(Rect2(-2.5, -hh, 5, hh), C(0x7a5a3a))

var rebound: Tween

func struck(direction: float, heavy: bool) -> void:
	if rebound and rebound.is_valid():
		rebound.kill()
	var angle := (0.21 if heavy else 0.11) * (-1 if direction < 0 else 1)
	rebound = create_tween()
	rebound.tween_property(self, "rotation", angle, 0.045)
	rebound.tween_property(self, "rotation", -0.32 * angle, 0.08)
	rebound.tween_property(self, "rotation", 0.0, 0.12)

func _dummy() -> void:
	if not p.get("training"):
		_post()
		return
	var wood := C(0xa26438)
	var rope := C(0xeab76f)
	var red := C(0xb73624)
	shadow(10, 3.5)
	orect(Rect2(-6, -3, 12, 4), wood.darkened(0.26))
	orect(Rect2(-10, -17, 20, 3.2), wood)
	orect(Rect2(-3.4, -23, 6.8, 21), wood)
	oell(Vector2(0, -23), 3.4, 1.6, rope)
	for i in 3:
		draw_line(Vector2(-3.6, -9 + i), Vector2(3.6, -8 + i), rope, 0.7)
	for side in [-1, 1]:
		draw_rect(Rect2(7.4 * side - 1, -17, 2, 3.2), red)
	var center := Vector2(0, -15.3)
	oell(center, 5.9, 5.9, rope)
	draw_circle(center, 4.6, red)
	draw_circle(center, 3.2, C(0xffe6b2))
	draw_circle(center, 1.8, red)

func _mush() -> void:
	var c := C(p.c)
	var s: float = p.get("s", 0.2) * U
	orect(Rect2(-1, -s, 2, s), Color(0.85, 0.85, 0.8))
	oell(Vector2(0, -s), s * 0.9, s * 0.5, c)
	draw_circle(Vector2(-s * 0.3, -s * 1.15), s * 0.15, Color(1, 1, 1, 0.7))


## draws a filled polygon, skipping shapes Godot cannot triangulate
func cpoly(pts: PackedVector2Array, c: Color) -> void:
	if pts.size() < 3 or Geometry2D.triangulate_polygon(pts).is_empty():
		return
	draw_colored_polygon(pts, c)

## 无面堂's gate on 鬼哭崖: two dead-wood posts, a beam, and white masks hung from it
func _maskgate() -> void:
	var half: float = p.get("half", 3.4) * U
	var hh := 6.0 * U * H
	var wood := C(0x3a2e2a)
	for sx in [-1, 1]:
		ell(Vector2(sx * half, 0), 7, 3, Color(0, 0, 0, 0.3))
		orect(Rect2(sx * half - 3.5, -hh, 7, hh), wood)
		draw_line(Vector2(sx * half - 1, -hh + 4), Vector2(sx * half - 1, -6), wood.lightened(0.15), 1)
	orect(Rect2(-half - 14, -hh - 6, half * 2 + 28, 8), C(0x2a2224))
	draw_line(Vector2(-half - 12, -hh - 5), Vector2(half + 12, -hh - 5), C(0x4a3a3a), 1)
	for i in 5:
		var mx := (-2.4 + i * 1.2) * U
		var my := -hh + 4 + (i % 2) * 3.0
		draw_line(Vector2(mx, -hh + 2), Vector2(mx, my), C(0x1a1414), 1)
		var face := PackedVector2Array([Vector2(mx - 4.5, my), Vector2(mx + 4.5, my), Vector2(mx + 4, my + 7), Vector2(mx, my + 10), Vector2(mx - 4, my + 7)])
		opoly(face, C(0xe8e2d8))
		draw_rect(Rect2(mx - 3, my + 3, 2, 1.4), C(0x1a1414))
		draw_rect(Rect2(mx + 1, my + 3, 2, 1.4), C(0x1a1414))
		draw_line(Vector2(mx - 1.5, my + 7), Vector2(mx + 1.5, my + 7), C(0x8a2a22), 1)

## an iron cage: bars in front, dimmer bars behind and a barred roof between them
func _cage() -> void:
	var w: float = p.get("w", 3.0) * U
	var dd: float = p.get("d", 2.4) * U
	var hh := 2.8 * U * H
	var iron := C(0x3a3a42)
	shadow(w * 0.6, dd * 0.4)
	# back bars, dimmer, so the cage reads as a box
	for i in 7:
		var x := -w / 2 + w * i / 6.0
		draw_line(Vector2(x, -dd), Vector2(x, -dd - hh), iron.darkened(0.35), 1.5)
	orect(Rect2(-w / 2 - 2, -dd - hh - 4, w + 4, 4), iron)
	for i in 4:
		var x := -w / 2 + w * (i + 0.5) / 4.0
		draw_line(Vector2(x, -hh - 2), Vector2(x, -dd - hh - 2), iron.darkened(0.2), 2)
	for i in 9:
		var x := -w / 2 + w * i / 8.0
		draw_line(Vector2(x, 0), Vector2(x, -hh), OL, 3)
		draw_line(Vector2(x, 0), Vector2(x, -hh), iron.lightened(0.2), 1.5)
	orect(Rect2(-w / 2 - 2, -hh - 3, w + 4, 4), iron)
	orect(Rect2(-w / 2 - 2, -3, w + 4, 4), iron)
	for sx in [-1, 1]:
		draw_line(Vector2(sx * (w / 2 + 1), 0), Vector2(sx * (w / 2 + 1), -dd - hh), OL, 3)

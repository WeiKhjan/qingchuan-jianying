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
		"pagoda": tall = 9.0 * U * H
		"bellp": tall = 6.0 * U * H
		"gate", "arch": tall = 4.0 * U * H
		"maskgate": tall = 6.2 * U * H
		"cage": tall = 3.0 * U * H
		"bigstele": tall = 10.0 * U * H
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

func h01(i: int) -> float:
	var s := sin(float(i) * 12.9898 + float(p.get("seed", 0)) * 78.233) * 43758.5453
	return s - floor(s)

func _draw() -> void:
	match k:
		"tree": _tree()
		"pine": _pine()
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
		"barrel": _barrel()
		"well": _well()
		"log": _log()
		"flag": _flag()
		"rack": _rack()
		"stall": _stall()
		"boat": _boat()
		"bigstele": _bigstele()
		"pillar": _pillar()
		"torch": _torch()
		"pedestal": _pedestal()
		"incense": _incense()
		"bellp": _bellp()
		"pagoda": _pagoda()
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

func _pine() -> void:
	var s: float = p.get("s", 1.0)
	var cc := C(p.get("c", 0x3a6046))
	shadow(14 * s, 6 * s)
	orect(Rect2(-2 * s, up(1.0 * s), 4 * s, -up(1.0 * s)), C(0x5a3a2a))
	var tiers := [[0.6, 1.75], [1.5, 1.4], [2.3, 1.0], [3.0, 0.6]]
	for i in tiers.size():
		var tr: Array = tiers[i]
		var y0 := up(tr[0] * s)
		var w: float = tr[1] * s * U * 0.85
		var top := y0 + up(1.5 * s)
		opoly(PackedVector2Array([Vector2(-w, y0), Vector2(w, y0), Vector2(0, top)]), cc.darkened(0.1 * (3 - i)))
		cpoly(PackedVector2Array([Vector2(-w * 0.15, y0 - 1), Vector2(w * 0.85, y0 - 1), Vector2(0, top + 2)]), cc.lightened(0.12))

func _bamboo() -> void:
	var n: int = p.get("n", 8)
	shadow(26, 9)
	for i in n:
		var ox := (h01(i) - 0.5) * 40
		var oz := (h01(i + 20) - 0.5) * 14
		var hh: float = lerpf(p.get("h0", 3.2), p.get("h1", 4.8), h01(i + 40)) * U * H
		var c := C([0x6f9a48, 0x7aa656, 0x5f8a40, 0x8aa860][i % 4])
		var lean := (h01(i + 60) - 0.5) * 6
		var b := Vector2(ox, oz)
		var tp := b + Vector2(lean, -hh)
		draw_line(b, tp, OL, 2 + OW * 2, true)
		draw_line(b, tp, c, 2)
		draw_line(b + Vector2(-0.5, 0), tp + Vector2(-0.5, 0), c.lightened(0.25), 0.6)
		var seg := int(hh / 9)
		for j in seg:
			var q := b.lerp(tp, float(j + 1) / (seg + 1))
			draw_line(q - Vector2(1.5, 0), q + Vector2(1.5, 0), c.darkened(0.35), 1)
		for j in 2:
			var lq := b.lerp(tp, 0.7 + j * 0.25)
			var lc := C([0x5a9644, 0x6aa24e, 0x4e8a3e][(i + j) % 3])
			var dir := 1.0 if (i + j) % 2 else -1.0
			cpoly(PackedVector2Array([lq, lq + Vector2(dir * 9, 2), lq + Vector2(dir * 4, 4)]), lc)
			cpoly(PackedVector2Array([lq, lq + Vector2(-dir * 7, -1), lq + Vector2(-dir * 3, 3)]), lc.darkened(0.15))

func _dead() -> void:
	var s: float = p.get("s", 1.0)
	var c := C(0x3e3430)
	shadow(10 * s, 4 * s)
	var top := Vector2(p.get("lean", 0.0) * 6, up(3.2 * s))
	draw_line(Vector2.ZERO, top, OL, 4 * s + OW * 2, true)
	draw_line(Vector2.ZERO, top, c, 4 * s)
	for i in 4:
		var q: Vector2 = Vector2.ZERO.lerp(top, 0.45 + i * 0.15)
		var dir := 1.0 if i % 2 else -1.0
		var e := q + Vector2(dir * (8 + h01(i) * 6) * s, -(5 + h01(i + 5) * 6) * s)
		draw_line(q, e, OL, 1.5 + OW * 2, true)
		draw_line(q, e, c, 1.5)

func _rock() -> void:
	var s: float = p.get("s", 1.0)
	var c := C(p.get("c", 0x8a9080))
	shadow(13 * s, 5 * s)
	var pts := PackedVector2Array()
	for i in 9:
		var a := PI + PI * i / 8.0
		var r := (11 + h01(i) * 4) * s
		pts.append(Vector2(cos(a) * r, sin(a) * r * 0.85 * p.get("sy", 1.0) + 2))
	opoly(pts, c)
	cpoly(PackedVector2Array([pts[2] + Vector2(1, 1), pts[3] + Vector2(1, 2), pts[4] + Vector2(0, 3), pts[5] + Vector2(-2, 4), Vector2(0, -2 * s)]), c.lightened(0.15))
	draw_line(pts[0], pts[8], c.darkened(0.3), 1)
	draw_line(Vector2(2 * s, -6 * s), Vector2(5 * s, -2 * s), c.darkened(0.35), 0.8)
	draw_line(Vector2(5 * s, -2 * s), Vector2(4 * s, 1 * s), c.darkened(0.35), 0.8)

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
	var hh: float = p.get("h", 6.0) * U * H
	var w: float = p.get("w", 1.4) * U
	var k := (h01(3) - 0.5) * w * 0.5
	shadow(w * 1.1, w * 0.4)
	var pts := PackedVector2Array([Vector2(-w, 0), Vector2(-w * 0.82, -hh * 0.3), Vector2(-w * 0.45 + k * 0.5, -hh * 0.72), Vector2(k, -hh),
		Vector2(w * 0.32 + k * 0.6, -hh * 0.78), Vector2(w * 0.7, -hh * 0.35), Vector2(w, 0)])
	opoly(pts, c)
	cpoly(PackedVector2Array([Vector2(w * 0.15, 0), Vector2(w * 0.1 + k * 0.4, -hh * 0.6), Vector2(k, -hh * 0.97), Vector2(w * 0.32 + k * 0.6, -hh * 0.78), Vector2(w * 0.7, -hh * 0.35), Vector2(w * 0.95, 0)]), c.darkened(0.28))
	for i in 3:
		var y := -hh * (0.2 + 0.22 * i)
		draw_line(Vector2(-w * (0.7 - 0.15 * i), y), Vector2(-w * (0.35 - 0.1 * i), y - 2), c.lightened(0.18), 0.9)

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
	var roof := C(p.roof)
	var wd := C(0x4a3426)
	var hgt := 2.75 * U * H
	var face: int = p.face
	# the house's base point is its front edge; the footprint goes back by dd
	var back := -dd
	ell(Vector2(0, -dd * 0.4), w * 0.6, dd * 0.6, Color(0, 0, 0, 0.25))
	# stone base
	orect(Rect2(-w / 2 - 3, back - 2, w + 6, dd + 5), C(0x8a857a))
	# front wall
	var wr := Rect2(-w / 2, -hgt, w, hgt)
	orect(wr, wall)
	draw_rect(Rect2(-w / 2, -hgt, w, 6), Color(0, 0, 0, 0.18))
	draw_rect(Rect2(-w / 2, -hgt, w, 3), wall.darkened(0.2))
	draw_rect(Rect2(w / 2 - 6, -hgt, 6, hgt), Color(0, 0, 0, 0.08))
	for sx in [-1, 1]:
		draw_rect(Rect2(sx * (w / 2 - 2) - 1.5, -hgt, 3, hgt), wd)
	draw_rect(Rect2(-w / 2, -hgt - 2, w, 3), wd)
	if face == 1:
		# door, windows and lacquered pillars
		orect(Rect2(-10, -hgt * 0.78, 20, hgt * 0.78), C(0x6a2a1e))
		draw_line(Vector2(0, -hgt * 0.78), Vector2(0, 0), C(0x3a1a12), 1)
		for sx in [-1, 1]:
			var wx: float = sx * w * 0.3
			orect(Rect2(wx - 7, -hgt * 0.75, 14, 11), C(0x8a6a4a))
			for j in 3:
				draw_line(Vector2(wx - 7 + 3.5 * (j + 1), -hgt * 0.75), Vector2(wx - 7 + 3.5 * (j + 1), -hgt * 0.75 + 11), C(0x5a3a2a), 1)
			draw_line(Vector2(wx - 7, -hgt * 0.75 + 5.5), Vector2(wx + 7, -hgt * 0.75 + 5.5), C(0x5a3a2a), 1)
			orect(Rect2(sx * (w / 2 - 4) - 2, -hgt, 4, hgt), C(0x8a2a22))
		orect(Rect2(-13, -2, 26, 4), C(0x8a857a))
		if p.get("sign", "") != "":
			orect(Rect2(-18, -hgt - 1, 36, 9), C(0x2a1e16))
	else:
		for sx in [-1, 1]:
			orect(Rect2(sx * w * 0.25 - 6, -hgt * 0.72, 12, 9), C(0x8a6a4a))
	# the roof: a hipped roof seen from the front and above
	var ry := -hgt - 3
	var ov := 13.0
	var rh := dd * 1.0 + 24
	var top := ry - rh
	var rp := PackedVector2Array([Vector2(-w / 2 - ov, ry + 4), Vector2(w / 2 + ov, ry + 4), Vector2(w * 0.32, top), Vector2(-w * 0.32, top)])
	opoly(rp, roof)
	# rows of curved tiles, each lit on top with a shadow under its lip
	var rows := int(rh / 5.5)
	for i in rows:
		var f := float(i + 1) / (rows + 1)
		var y := lerpf(ry + 4, top, f)
		var hw := lerpf(w / 2 + ov, w * 0.32, f) - 2.5
		var x := -hw + 2.5
		var k := 0
		while x < hw - 1.0:
			var off := 2.3 if (i % 2) else 0.0
			var tx := x + off
			if tx < hw - 1.0:
				draw_arc(Vector2(tx, y - 1.0), 2.4, 0.15, PI - 0.15, 6, roof.darkened(0.32), 0.9)
				draw_line(Vector2(tx - 1.2, y - 2.6), Vector2(tx + 0.6, y - 2.9), roof.lightened(0.16), 0.6)
			x += 4.6
			k += 1
	cpoly(PackedVector2Array([Vector2(w * 0.32, top), Vector2(w / 2 + ov, ry + 4), Vector2(w / 2 + ov - 10, ry + 4), Vector2(w * 0.32 - 3, top)]), Color(0, 0, 0, 0.14))
	cpoly(PackedVector2Array([Vector2(-w / 2 - ov, ry + 4), Vector2(-w / 2 - ov + 6, ry + 4), Vector2(-w * 0.32 + 3, top), Vector2(-w * 0.32, top)]), roof.lightened(0.12))
	# ridge with upturned ends
	orect(Rect2(-w * 0.34, top - 3, w * 0.68, 4), roof.darkened(0.15))
	for sx in [-1, 1]:
		cpoly(PackedVector2Array([Vector2(sx * w * 0.34, top - 3), Vector2(sx * (w * 0.34 + 6), top - 8), Vector2(sx * w * 0.34, top + 1)]), roof.darkened(0.15))
		cpoly(PackedVector2Array([Vector2(sx * (w / 2 + ov), ry + 4), Vector2(sx * (w / 2 + ov + 4), ry - 3), Vector2(sx * (w / 2 + ov - 5), ry + 2)]), roof.darkened(0.1))

func _pagoda() -> void:
	shadow(30, 12)
	var y := 0.0
	for i in 5:
		var kk := 1.0 - i * 0.14
		var w := 3.3 * kk * U
		var hh := 1.15 * U * H
		orect(Rect2(-w / 2, y - hh, w, hh), C(0xe8dcc4))
		draw_rect(Rect2(-5, y - hh + 3, 10, hh - 3), C(0x6a2a1e))
		y -= hh
		var rw := 2.9 * kk * U
		opoly(PackedVector2Array([Vector2(-rw, y + 2), Vector2(rw, y + 2), Vector2(rw * 0.5, y - 8), Vector2(-rw * 0.5, y - 8)]), C(0x3a3434))
		y -= 6
	draw_line(Vector2(0, y), Vector2(0, y - 16), C(0xc89a3a), 2)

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
	opoly(PackedVector2Array([Vector2(-3.8 * U, -hgt), Vector2(3.8 * U, -hgt), Vector2(0, -hgt - 1.7 * U * H - 14)]), C(0x3a3434))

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
	var rl := l * 1.1 + by + Vector2(0, -4)
	var rr := r * 1.1 + by + Vector2(0, -4)
	var rd := dep + 3.0
	opoly(PackedVector2Array([rl + nrm * rd, rr + nrm * rd, rr - nrm * rd + Vector2(0, -6), rl - nrm * rd + Vector2(0, -6)]), C(0x34383c))
	cpoly(PackedVector2Array([rl - nrm * rd * 0.2 + Vector2(0, -5), rr - nrm * rd * 0.2 + Vector2(0, -5), rr - nrm * rd + Vector2(0, -6), rl - nrm * rd + Vector2(0, -6)]), C(0x4a5056))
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

func _bigstele() -> void:
	shadow(32, 12)
	var c := C(0x8a8696)
	var hh := 7.0 * U * H
	opoly(PackedVector2Array([Vector2(-26, 0), Vector2(26, 0), Vector2(24, -hh), Vector2(-24, -hh)]), c)
	draw_rect(Rect2(10, -hh, 14, hh), c.darkened(0.2))
	for i in 9:
		for j in 3:
			draw_rect(Rect2(-18 + j * 9, -hh + 10 + i * 8, 5, 4), c.darkened(0.35))
	orect(Rect2(-8, -hh - 4, 16, 3), C(0x2a3a5a))
	var gl := C(0x9ff4ff)
	draw_rect(Rect2(-2, -hh - 4 - 3.4 * U * H, 4, 3.4 * U * H), gl)
	draw_rect(Rect2(-1, -hh - 4 - 3.4 * U * H, 1, 3.4 * U * H), Color(1, 1, 1))

func _pillar() -> void:
	var hh: float = p.get("h", 4.4) * U * H
	shadow(7, 3)
	orect(Rect2(-4, -hh, 8, hh), C(p.get("c", 0xa83a2a)))
	draw_rect(Rect2(1, -hh, 2, hh), C(p.get("c", 0xa83a2a)).darkened(0.25))
	if p.has("flame"):
		pass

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

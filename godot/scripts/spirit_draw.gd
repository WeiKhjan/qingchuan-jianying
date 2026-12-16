class_name SpiritDraw
extends RefCounted
## The spirit beasts of the sect 奥义, drawn as glowing shapes on the effects layer.
## (Shared with the 2D game. Here they are painted into a small viewport that is shown
## on a quad: flat on the ground, or standing to face the camera when "bb" is set.)
## Each is built from a few parametric pieces (ribbons, fans, petals), so they
## animate smoothly at any frame rate. `it` is the effect item, `u` runs 0 -> 1.

const U := 16.0

static func _p(x: float, z: float, y := 0.0) -> Vector2:
	return Vector2(x * U, (z - y * 0.75) * U)

static func _fade(u: float) -> float:
	return clampf(u * 7.0, 0.0, 1.0) * clampf((1.0 - u) * 3.5, 0.0, 1.0)

static func _ease(u: float) -> float:
	return 1.0 - pow(1.0 - clampf(u, 0.0, 1.0), 3.0)

static func _poly(ci: CanvasItem, pts: PackedVector2Array, c: Color) -> void:
	if pts.size() >= 3 and not Geometry2D.triangulate_polygon(pts).is_empty():
		ci.draw_colored_polygon(pts, c)

## a band along a path, each point with its own half width
static func _ribbon(ci: CanvasItem, pts: Array, ws: Array, c: Color) -> void:
	var n := pts.size()
	if n < 2:
		return
	for i in n - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var d := (b - a)
		if d.length() < 0.01:
			continue
		var nrm := Vector2(-d.y, d.x).normalized()
		var q := PackedVector2Array([a + nrm * ws[i], b + nrm * ws[i + 1], b - nrm * ws[i + 1], a - nrm * ws[i]])
		_poly(ci, q, c)
		ci.draw_circle(b, ws[i + 1], c)

static func draw(ci: CanvasItem, it: Dictionary, k: float) -> void:
	var u := 1.0 - k
	var col: Color = it.col
	var f := Vector2(sin(it.face), cos(it.face))
	var s := Vector2(f.y, -f.x)
	var o := _p(it.x, it.z, 1.0)
	match it.kind:
		"crane": _bird(ci, o + f * (_ease(u) * 5.2 - 0.6) * U, f, s, u, col, 1.0, false)
		"phoenix": _bird(ci, o + Vector2(0, -1) * (_ease(u) * 3.4 - 0.8) * U, Vector2(0, -1), Vector2(1, 0), u, col, 1.0 + _ease(u) * 0.55, true)
		"tiger": _tiger(ci, o if it.get("bb", false) else o + f * (_ease(u * 1.4) * 5.6) * U, f, s, u, col)
		"wdragon": _dragon(ci, o, f, s, u, col, 10.0, 0.62, true)
		"sdragon": _dragon(ci, o, f, s, u, col, 12.0, 0.4, false)
		"serpent": _serpent(ci, _p(it.tx, it.tz, 0.6), u, col)
		"tail": _tail(ci, _p(it.tx, it.tz, 0.0), f, u, col)
		"lotus": _lotus(ci, _p(it.x, it.z, 0.1), u, col)
		"eagle": _bird(ci, o + f * (_ease(u * 1.3) * 9.5 - 1.0) * U, f, s, u, col, 1.3, false)
		"wolf": _tiger(ci, o + f * (_ease(u * 1.4) * 5.6) * U, f, s, u, col)
		"monkey": _monkey(ci, _p(it.tx, it.tz, 0.0), u, col)
		"wasps": _wasps(ci, _p(it.tx, it.tz, 0.6), u, col)

# ---- 仙鹤 / 冰凤 --------------------------------------------------------------------------
static func _wing(ci: CanvasItem, c: Vector2, f: Vector2, s: Vector2, side: float, flap: float, span: float, col: Color, a: float) -> void:
	# a fan of long feathers from the shoulder; the flap swings them forward and back
	var n := 7
	for i in n:
		var t := float(i) / (n - 1)
		var ang := deg_to_rad(lerpf(-28.0, 62.0, t) + flap * 26.0)
		var dir := (s * side * cos(ang) - f * sin(ang))
		var ln := span * lerpf(1.0, 0.5, t) * U
		var tip := c + dir * ln
		var w := lerpf(0.26, 0.2, t) * U
		var nrm := Vector2(-dir.y, dir.x)
		var mid := c + dir * ln * 0.55
		_poly(ci, PackedVector2Array([c, mid + nrm * w, tip, mid - nrm * w]), Color(col, a * lerpf(0.75, 0.5, t)))
		ci.draw_line(c, tip, Color(1, 1, 1, a * 0.55), 1.0)

static func _bird(ci: CanvasItem, c: Vector2, f: Vector2, s: Vector2, u: float, col: Color, sc: float, phoenix: bool) -> void:
	var a := _fade(u)
	var flap := sin(u * 16.0)
	var span := (3.2 if not phoenix else 3.6) * sc
	if phoenix:
		# three long tail plumes that wave behind
		for j in 3:
			var pts := []
			var ws := []
			for i in 12:
				var t := float(i) / 11.0
				pts.append(c - f * (0.6 + t * 4.2 * sc) * U + s * ((j - 1) * 0.9 * t + sin(t * 6.0 - u * 14.0 + j) * 0.45 * t) * U)
				ws.append(lerpf(0.3, 0.06, t) * U * sc)
			_ribbon(ci, pts, ws, Color(col, a * 0.6))
		ci.draw_arc(c + f * 1.5 * U, (1.0 + _ease(u) * 4.6) * U, 0, TAU, 40, Color(col, a * 0.7), 2.0, true)
	for side in [-1.0, 1.0]:
		_wing(ci, c + s * side * 0.25 * U, f, s, side, flap, span, col, a)
	# body, neck and head
	var body := PackedVector2Array()
	for i in 16:
		var an := TAU * i / 16.0
		body.append(c + f * cos(an) * 0.85 * sc * U + s * sin(an) * 0.36 * sc * U)
	_poly(ci, body, Color(col.lightened(0.35), a * 0.9))
	var neck := []
	var nw := []
	for i in 6:
		var t := float(i) / 5.0
		neck.append(c + f * (0.7 + t * 1.3) * sc * U + s * sin(t * PI) * 0.22 * sc * U * flap * 0.5)
		nw.append(lerpf(0.2, 0.11, t) * sc * U)
	_ribbon(ci, neck, nw, Color(col.lightened(0.35), a * 0.9))
	var hd: Vector2 = neck[5]
	ci.draw_circle(hd, 0.24 * sc * U, Color(1, 1, 1, a))
	_poly(ci, PackedVector2Array([hd + s * 0.1 * sc * U, hd + f * 0.8 * sc * U, hd - s * 0.1 * sc * U]), Color(1.0, 0.86, 0.45, a))
	if phoenix:
		for j in 3:
			var cd := (f * 0.2 - f.rotated((j - 1) * 0.5) * 0.9)
			ci.draw_line(hd, hd + cd * 0.6 * sc * U, Color(col.lightened(0.4), a), 1.5)
	else:
		ci.draw_circle(hd - f * 0.05 * U, 0.1 * sc * U, Color(1.0, 0.3, 0.25, a))   # the red crown
		for side in [-1.0, 1.0]:
			ci.draw_line(c - f * 0.7 * U, c - f * 2.3 * U + s * side * 0.12 * U, Color(col, a * 0.7), 1.0)

# ---- 猛虎 ----------------------------------------------------------------------------------
static func _tiger(ci: CanvasItem, c: Vector2, f: Vector2, s: Vector2, u: float, col: Color) -> void:
	var a := _fade(u)
	var sc := (1.5 + _ease(u * 1.5) * 1.6) * U
	var roar := clampf(u * 2.4, 0.0, 1.0)          # the jaw drops open
	var up := Vector2(0, -1)
	var rt := Vector2(1, 0)
	var hot := Color(1.0, 0.95, 0.7, a)
	# the face: a broad head with cheeks
	var face := PackedVector2Array()
	for i in 20:
		var an := TAU * i / 20.0
		var r := 1.0 + 0.16 * cos(an * 2.0)
		face.append(c + rt * cos(an) * r * sc * 0.95 + up * sin(an) * sc * 0.82)
	_poly(ci, face, Color(col, a * 0.55))
	for side in [-1.0, 1.0]:
		var e0: Vector2 = c + rt * side * 0.7 * sc + up * 0.62 * sc
		_poly(ci, PackedVector2Array([e0 - rt * side * 0.28 * sc, e0 + up * 0.5 * sc + rt * side * 0.12 * sc, e0 + rt * side * 0.3 * sc]), Color(col, a * 0.7))
		# eyes: slanted and burning
		var ey: Vector2 = c + rt * side * 0.42 * sc + up * 0.2 * sc
		_poly(ci, PackedVector2Array([ey - rt * side * 0.22 * sc - up * 0.06 * sc, ey + rt * side * 0.2 * sc + up * 0.16 * sc, ey + rt * side * 0.16 * sc - up * 0.02 * sc]), hot)
		# stripes on the cheeks and brow
		for j in 3:
			var st: Vector2 = c + rt * side * (0.72 + j * 0.1) * sc + up * (0.25 - j * 0.24) * sc
			ci.draw_line(st, st + rt * side * 0.3 * sc - up * 0.04 * sc, Color(1, 1, 1, a * 0.8), 1.6)
	for j in 3:
		var b0: Vector2 = c + up * 0.72 * sc + rt * (j - 1) * 0.16 * sc
		ci.draw_line(b0, b0 - up * 0.26 * sc, Color(1, 1, 1, a * 0.8), 1.6)
	# 王 on the brow, the nose, and the jaw with its fangs
	_poly(ci, PackedVector2Array([c - rt * 0.14 * sc - up * 0.02 * sc, c + rt * 0.14 * sc - up * 0.02 * sc, c - up * 0.2 * sc]), hot)
	var jaw := 0.25 + roar * 0.5
	var mouth := PackedVector2Array([c - rt * 0.5 * sc - up * 0.26 * sc, c + rt * 0.5 * sc - up * 0.26 * sc, c + rt * 0.36 * sc - up * (0.26 + jaw) * sc, c - rt * 0.36 * sc - up * (0.26 + jaw) * sc])
	_poly(ci, mouth, Color(1.0, 0.35, 0.15, a * 0.85))
	for side in [-1.0, 1.0]:
		var fg: Vector2 = c + rt * side * 0.34 * sc - up * 0.26 * sc
		_poly(ci, PackedVector2Array([fg - rt * 0.07 * sc, fg + rt * 0.07 * sc, fg - up * 0.3 * sc]), Color(1, 1, 1, a))
		var fg2: Vector2 = c + rt * side * 0.26 * sc - up * (0.26 + jaw) * sc
		_poly(ci, PackedVector2Array([fg2 - rt * 0.06 * sc, fg2 + rt * 0.06 * sc, fg2 + up * 0.2 * sc]), Color(1, 1, 1, a))
	# claw marks raking ahead of it
	var cl := clampf((u - 0.25) * 3.0, 0.0, 1.0)
	if cl > 0:
		for side in [-1.0, 1.0]:
			for j in 3:
				var c0: Vector2 = c + f * (0.6 + j * 0.3) * U + s * side * (1.2 + j * 0.45) * U
				var c1: Vector2 = c0 + (f * 2.6 - s * side * 1.5) * U * cl
				ci.draw_line(c0, c1, Color(col.lightened(0.4), a), 2.6)
				ci.draw_line(c0, c1, Color(1, 1, 1, a), 1.0)

# ---- 水龙 / 银龙 ---------------------------------------------------------------------------
static func _dragon(ci: CanvasItem, o: Vector2, f: Vector2, s: Vector2, u: float, col: Color, length: float, girth: float, water: bool) -> void:
	var a := _fade(u)
	var head := _ease(u * 1.25) * length
	var n := 22
	var seg := 0.42 if water else 0.5
	var pts := []
	var ws := []
	for i in n:
		var d := head - i * seg
		if d < 0.2:
			break
		var t := float(i) / (n - 1)
		var wob := sin(i * 0.62 - u * 20.0) * (0.75 if water else 0.3) * minf(1.0, i / 3.0)
		pts.append(o + f * d * U + s * wob * U)
		ws.append(girth * lerpf(1.0, 0.12, t * t) * U * (1.0 + 0.2 * sin(i * 1.3)))
	if pts.size() < 2:
		return
	_ribbon(ci, pts, ws, Color(col, a * 0.6))
	# a bright spine and fins along the back
	var core := []
	var cw := []
	for i in pts.size():
		core.append(pts[i])
		cw.append(ws[i] * 0.35)
	_ribbon(ci, core, cw, Color(1, 1, 1, a * 0.7))
	for i in range(2, pts.size() - 1, 2):
		var d2: Vector2 = (pts[i - 1] - pts[i]).normalized()
		var nr := Vector2(-d2.y, d2.x)
		for side in [-1.0, 1.0]:
			_poly(ci, PackedVector2Array([pts[i] + nr * side * ws[i] * 0.8, pts[i] + nr * side * ws[i] * 2.0 - d2 * ws[i] * 1.6, pts[i] - d2 * ws[i] * 0.9 + nr * side * ws[i] * 0.8]), Color(col.lightened(0.2), a * 0.6))
	# the head: a wedge snout, horns swept back, whiskers trailing
	var h: Vector2 = pts[0]
	var hd: Vector2 = (pts[0] - pts[1]).normalized()
	var hn := Vector2(-hd.y, hd.x)
	var hs := girth * U * 1.9
	_poly(ci, PackedVector2Array([h + hd * hs * 1.5, h + hn * hs * 0.75 + hd * hs * 0.2, h + hn * hs * 0.6 - hd * hs * 0.7, h - hn * hs * 0.6 - hd * hs * 0.7, h - hn * hs * 0.75 + hd * hs * 0.2]), Color(col.lightened(0.25), a * 0.9))
	for side in [-1.0, 1.0]:
		ci.draw_line(h + hn * side * hs * 0.5 - hd * hs * 0.5, h + hn * side * hs * 1.3 - hd * hs * 2.0, Color(1, 1, 1, a), 2.0)
		ci.draw_circle(h + hn * side * hs * 0.36 + hd * hs * 0.35, hs * 0.16, Color(1, 1, 1, a))
		var wp := []
		for j in 6:
			var t2 := j / 5.0
			wp.append(h + hd * hs * (1.2 - t2 * 2.6) + hn * side * hs * (0.5 + t2 * 1.4 + sin(t2 * 5.0 - u * 18.0) * 0.3))
		ci.draw_polyline(PackedVector2Array(wp), Color(col.lightened(0.5), a * 0.9), 1.2, true)
	if water:
		# the bow wave it pushes
		ci.draw_arc(h, hs * 1.9, atan2(hd.y, hd.x) - 1.1, atan2(hd.y, hd.x) + 1.1, 14, Color(col.lightened(0.5), a * 0.8), 2.0, true)
	else:
		ci.draw_line(h + hd * hs * 1.5, h + hd * hs * 4.5, Color(1, 1, 1, a), 2.0)   # the spear point it rides

# ---- 毒蟒 ----------------------------------------------------------------------------------
static func _serpent(ci: CanvasItem, c: Vector2, u: float, col: Color) -> void:
	var a := _fade(u)
	var turns := 2.6 * _ease(u * 1.6)
	var n := 44
	var pts := []
	var ws := []
	for i in n:
		var t := float(i) / (n - 1)
		var an := t * turns * TAU + u * 5.0
		var r := lerpf(4.4, 1.2, t) * U
		pts.append(c + Vector2(cos(an) * r, sin(an) * r * 0.62 - t * 1.6 * U))
		ws.append(lerpf(0.16, 0.44, sin(t * PI * 0.9)) * U)
	_ribbon(ci, pts, ws, Color(col, a * 0.6))
	# scales: bright bands across the body
	for i in range(2, n - 2, 3):
		ci.draw_circle(pts[i], ws[i] * 0.45, Color(1, 1, 1, a * 0.5))
	# the hooded head rears at the centre and strikes
	var h: Vector2 = pts[n - 1]
	var hd: Vector2 = (pts[n - 1] - pts[n - 2]).normalized()
	var hn := Vector2(-hd.y, hd.x)
	var hs := 0.7 * U
	_poly(ci, PackedVector2Array([h + hd * hs * 1.5, h + hn * hs * 1.0, h - hd * hs * 0.9, h - hn * hs * 1.0]), Color(col.lightened(0.2), a * 0.9))
	for side in [-1.0, 1.0]:
		ci.draw_circle(h + hn * side * hs * 0.35 + hd * hs * 0.5, hs * 0.14, Color(1.0, 0.95, 0.4, a))
		ci.draw_line(h + hd * hs * 1.5, h + hd * hs * 2.3 + hn * side * hs * 0.35, Color(1.0, 0.4, 0.5, a), 1.4)
	ci.draw_arc(c, 4.5 * U, 0, TAU, 40, Color(col, a * 0.5), 1.5, true)

# ---- 巨蝎尾 --------------------------------------------------------------------------------
static func _tail(ci: CanvasItem, c: Vector2, f: Vector2, u: float, col: Color) -> void:
	var a := _fade(u)
	var strike := _ease(clampf((u - 0.18) * 3.2, 0.0, 1.0))      # the tail whips over and down
	var base := c - f * 4.2 * U
	var n := 10
	var prev := base
	var ang := -PI * 0.5 - 0.25                                   # starts straight up
	var bend := lerpf(0.1, 0.42, strike) * (1.0 if f.x >= 0 else -1.0)
	for i in n:
		var t := float(i) / (n - 1)
		var ln := lerpf(1.55, 0.8, t) * U * (0.4 + 0.6 * clampf(u * 6.0, 0.0, 1.0))
		ang += bend * (0.6 + t)
		var nx := prev + Vector2(cos(ang), sin(ang)) * ln
		var r := lerpf(0.85, 0.42, t) * U
		ci.draw_circle(nx, r, Color(col, a * 0.8))
		ci.draw_arc(nx, r, 0, TAU, 14, Color(1, 1, 1, a * 0.6), 1.0, true)
		ci.draw_line(prev, nx, Color(col.darkened(0.2), a * 0.7), r * 0.9)
		prev = nx
	# the sting
	var d := Vector2(cos(ang + bend), sin(ang + bend))
	var nr := Vector2(-d.y, d.x)
	_poly(ci, PackedVector2Array([prev + nr * 0.5 * U, prev + d * 2.4 * U, prev - nr * 0.5 * U]), Color(1.0, 0.9, 0.85, a))
	ci.draw_circle(prev + d * 2.4 * U, 0.22 * U, Color(0.6, 1.0, 0.3, a))
	if strike > 0.9:
		ci.draw_arc(c, (1.0 + (u - 0.45) * 5.0) * U, 0, TAU, 30, Color(col, a), 2.0, true)

# ---- 金莲 ----------------------------------------------------------------------------------
static func _lotus(ci: CanvasItem, c: Vector2, u: float, col: Color) -> void:
	var a := _fade(u)
	var open := _ease(u * 1.5)
	for layer in 3:
		var n := 8
		var ln := (4.4 - layer * 1.25) * open * U
		var w := (1.05 - layer * 0.2) * U * open
		var rot := layer * PI / 8.0 + u * (0.5 - layer * 0.3)
		for i in n:
			var an := rot + TAU * i / n
			var d := Vector2(cos(an), sin(an) * 0.6)
			var nr := Vector2(-sin(an), cos(an) * 0.6)
			var lift := Vector2(0, -1) * layer * 0.7 * U * open
			var b := c + lift
			var pet := PackedVector2Array([b + d * ln * 0.12, b + d * ln * 0.55 + nr * w, b + d * ln, b + d * ln * 0.55 - nr * w])
			_poly(ci, pet, Color(col.lightened(layer * 0.18), a * (0.42 + layer * 0.14)))
			ci.draw_line(b + d * ln * 0.12, b + d * ln, Color(1, 1, 1, a * 0.6), 1.0)
	ci.draw_circle(c + Vector2(0, -1.4 * U * open), 0.55 * U, Color(1.0, 0.95, 0.7, a))
	ci.draw_arc(c, 4.6 * U * open, 0, TAU, 40, Color(col, a * 0.8), 2.0, true)

# ---- 金猴 ---------------------------------------------------------------------------------
## tumbles down onto the spot and brings its staff down with it
static func _monkey(ci: CanvasItem, c: Vector2, u: float, col: Color) -> void:
	var a := _fade(u)
	var fall := 1.0 - _ease(u * 2.4)                 # 1 high above -> 0 landed
	var turn := u * 26.0 * (0.25 + fall)
	var body := c + Vector2(0, -fall * 5.0 * U)
	var sz := U * (1.0 + 0.25 * sin(u * 20.0) * fall)
	var dark := Color(col.r * 0.75, col.g * 0.55, col.b * 0.3, a * 0.85)
	# the staff, whirling, then flat on the ground when it lands
	var sd := Vector2(cos(turn), sin(turn)) if fall > 0.02 else Vector2(1, 0)
	var sl := 3.6 * U
	ci.draw_line(body - sd * sl, body + sd * sl, Color(1.0, 0.95, 0.7, a), 5.0)
	ci.draw_line(body - sd * sl, body + sd * sl, Color(col, a * 0.5), 11.0)
	for e in [-1.0, 1.0]:
		ci.draw_circle(body + sd * sl * e, 0.22 * U, Color(1.0, 0.9, 0.5, a))
	# curled tail
	var pts := []
	var ws := []
	for i in 10:
		var t := float(i) / 9.0
		var ang := turn * 0.3 + 2.2 + t * 3.6
		pts.append(body + Vector2(cos(ang), sin(ang)) * (0.7 + t * 0.9) * sz)
		ws.append(lerpf(0.2, 0.07, t) * U)
	_ribbon(ci, pts, ws, dark)
	# body, limbs, head and ears
	ci.draw_circle(body, 0.85 * sz, Color(col, a * 0.8))
	for i in 4:
		var la := turn * 0.6 + i * TAU / 4.0 + 0.7
		ci.draw_line(body, body + Vector2(cos(la), sin(la)) * 1.5 * sz, dark, 6.0)
	var head := body + Vector2(cos(turn * 0.6 - 1.57), sin(turn * 0.6 - 1.57)) * 1.0 * sz
	for e in [-1.0, 1.0]:
		ci.draw_circle(head + Vector2(e * 0.55, -0.1) * sz, 0.26 * sz, dark)
	ci.draw_circle(head, 0.55 * sz, Color(col, a))
	ci.draw_circle(head + Vector2(0, 0.08) * sz, 0.32 * sz, Color(1.0, 0.92, 0.78, a))
	# the blow
	if fall <= 0.02:
		var w := clampf((u - 0.42) * 3.0, 0.0, 1.0)
		ci.draw_arc(c, (1.0 + w * 3.4) * U, 0, TAU, 40, Color(1.0, 0.95, 0.7, a * (1.0 - w)), 4.0, true)
		ci.draw_arc(c, (0.6 + w * 2.4) * U, 0, TAU, 40, Color(col, a * (1.0 - w) * 0.8), 2.0, true)

# ---- 蜂群 ---------------------------------------------------------------------------------
## a swarm of clockwork wasps that closes on the spot and stings
static func _wasps(ci: CanvasItem, c: Vector2, u: float, col: Color) -> void:
	var a := _fade(u)
	var close := _ease(u * 1.6)
	ci.draw_arc(c, 3.2 * U, 0, TAU, 40, Color(col, a * 0.35), 1.5, true)
	for i in 22:
		var ph := i * 2.399
		var r := (5.5 - close * (4.6 - 1.4 * fmod(i * 0.37, 1.0))) * U
		var ang := ph + u * (9.0 + fmod(i * 0.61, 1.0) * 6.0) * (1.0 if i % 2 == 0 else -1.0)
		var q := c + Vector2(cos(ang), sin(ang) * 0.8) * r + Vector2(0, sin(u * 40.0 + ph) * 0.2 * U)
		var d := Vector2(-sin(ang), cos(ang)) * (1.0 if i % 2 == 0 else -1.0)
		var nrm := Vector2(-d.y, d.x)
		# trail, wings, body, sting
		ci.draw_line(q - d * 0.9 * U, q, Color(col, a * 0.35), 2.0)
		var flap := 0.5 + 0.5 * sin(u * 90.0 + ph)
		for e in [-1.0, 1.0]:
			ci.draw_line(q, q + (nrm * e * (0.35 + 0.2 * flap) - d * 0.15) * U, Color(1, 1, 1, a * 0.7), 2.0)
		_poly(ci, PackedVector2Array([q + d * 0.32 * U, q + nrm * 0.13 * U, q - d * 0.3 * U, q - nrm * 0.13 * U]), Color(col, a))
		ci.draw_circle(q + d * 0.2 * U, 0.09 * U, Color(1.0, 0.9, 0.4, a))

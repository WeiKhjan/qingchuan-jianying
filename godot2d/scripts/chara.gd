extends Node2D
## A chibi cartoon character (round shapes, thick dark outline) drawn from a LOOK table (the same tables the
## web version used for its 3D figures): robe, trim, hair, hats, masks,
## beards and the ten weapon kinds. The world sets the fields below every
## frame; the node only draws.

const U := 16.0
const OLC := Color(0.16, 0.1, 0.08)
const OW := 1.15    # outline width
const HR := 7.0     # head radius: big chibi heads

var o: Dictionary = {}          # the look
var scorp := false
var face := 0.0                 # JS convention: direction (sin f, cos f)
var mv := 0.0                   # 0..1 how fast it is walking
var ph := 0.0                   # walk phase
var t := 0.0
var act = null                  # {ty, p, dir} attack pose
var roll := 0.0                 # 0..1 dodge tumble
var flash := 0.0
var alpha := 1.0
var dead := 0.0                 # 0..1 falling over
var stun := 0.0
var lift := 0.0                 # height above the ground, world units
var hp := -1.0                  # 0..1 shows a bar when >= 0
var hpc := Color(0.88, 0.29, 0.23)
var aura := Color(0, 0, 0, 0)   # elite / boss glow under the feet
var bob := 0.0                  # floating bosses
var still := false              # statues

var _ol := false
var _fl := 0.0

func setup(look: Dictionary, is_scorp := false, sc := 1.0) -> void:
	o = look
	scorp = is_scorp
	var s: float = float(o.get("scale", 1.0)) * sc if not is_scorp else sc
	scale = Vector2(s, s) * (1.06 if not is_scorp else 1.0)
	t = randf() * 9.0
	queue_redraw()

var _sig := []
var _idle_n := 0

## Redrawing every character every frame is the costliest part of a frame in
## the browser, so a character is redrawn only when something it shows has
## changed, or a few times a second while it stands breathing, and never
## while it is off screen.
func _process(dt: float) -> void:
	if still:
		return
	t += dt
	ph += dt * (2.0 + mv * 9.0) * (1.0 if mv > 0.05 else 0.0)
	var sp := get_global_transform_with_canvas().origin
	var vr := get_viewport_rect().grow(160.0)
	if not vr.has_point(sp):
		_sig = []
		return
	var busy := mv > 0.05 or act != null or roll > 0 or flash > 0 or stun > 0 or (dead > 0 and dead < 1) or aura.a > 0 or bob != 0.0
	var sig := [face, hp, alpha, lift, dead, o.get("wep"), scale.x]
	if busy or sig != _sig:
		_sig = sig
		_idle_n = 0
		queue_redraw()
		return
	_idle_n += 1
	if _idle_n % 4 == (get_instance_id() & 3):
		queue_redraw()

# ---- colour helpers --------------------------------------------------------------
func K(v, dflt := 0x808080) -> Color:
	var c: Color = D.col(dflt if v == null else v)
	if o.get("ghost", false):
		c = c.lerp(Color(0.62, 0.9, 1.0), 0.35)
	if _fl > 0:
		c = c.lerp(Color(1, 1, 1), _fl)
	return c

func _c(p: Vector2, r: float, c: Color) -> void:
	if _ol:
		draw_circle(p, r + OW, OLC)
		draw_arc(p, r + OW - 0.15, 0, TAU, 28, OLC, 0.45, true)
	else:
		draw_circle(p, r, c)

## a ball lit from the top left: a darker side, the lit face and a glint
func _sc(p: Vector2, r: float, c: Color, glint := 0.22) -> void:
	if _ol:
		draw_circle(p, r + OW, OLC)
		draw_arc(p, r + OW - 0.15, 0, TAU, 28, OLC, 0.45, true)
		return
	draw_circle(p, r, c.darkened(0.24))
	draw_circle(p + Vector2(-r, -r) * 0.13, r * 0.84, c)
	if glint > 0:
		draw_circle(p + Vector2(-r * 0.4, -r * 0.45), r * glint, Color(c.lightened(0.35), 0.75))

func _e(p: Vector2, rx: float, ry: float, c: Color) -> void:
	var pts := PackedVector2Array()
	var ex := OW if _ol else 0.0
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(p + Vector2(cos(a) * (rx + ex), sin(a) * (ry + ex)))
	cpoly(pts, OLC if _ol else c)
	if _ol:
		_aa(pts)

func _r(x: float, y: float, w: float, h: float, c: Color) -> void:
	var r := Rect2(x, y, w, h)
	var rad := minf(1.3, minf(w, h) * 0.5)
	if _ol:
		var ol := _rr(r.grow(OW), rad + OW * 0.7)
		cpoly(ol, OLC)
		_aa(ol)
	else:
		cpoly(_rr(r, rad), c)

func _rr(r: Rect2, rad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	rad = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	var cs := [Vector2(r.end.x - rad, r.position.y + rad), Vector2(r.end.x - rad, r.end.y - rad), Vector2(r.position.x + rad, r.end.y - rad), Vector2(r.position.x + rad, r.position.y + rad)]
	for i in 4:
		for j in 3:
			var a := -PI / 2 + i * PI / 2 + j * PI / 4
			pts.append(cs[i] + Vector2(cos(a), sin(a)) * rad)
	return pts

func _p(pts: PackedVector2Array, c: Color) -> void:
	if _ol:
		var q := pts.duplicate()
		q.append(pts[0])
		draw_polyline(q, OLC, OW * 2.0, true)
		for v in pts:
			draw_circle(v, OW, OLC)
		cpoly(pts, OLC)
	else:
		cpoly(pts, c)

func _aa(pts: PackedVector2Array) -> void:
	if pts.size() < 3:
		return
	var q := pts.duplicate()
	q.append(pts[0])
	draw_polyline(q, OLC, 0.45, true)

func _l(a: Vector2, b: Vector2, w: float, c: Color) -> void:
	if _ol:
		draw_line(a, b, OLC, w + OW * 2, true)
		draw_circle(a, w * 0.5 + OW, OLC)
		draw_circle(b, w * 0.5 + OW, OLC)
	else:
		draw_line(a, b, c, w)
		draw_circle(a, w * 0.5, c)
		draw_circle(b, w * 0.5, c)

# ---- the pose ----------------------------------------------------------------------
func _dir() -> int:
	# 0 down (towards the viewer), 1 up, 2 side
	var dx := sin(face)
	var dy := cos(face)
	if absf(dy) >= absf(dx) * 0.8:
		return 0 if dy > 0 else 1
	return 2

func _ease(x: float) -> float:
	return 1.0 - pow(1.0 - clampf(x, 0, 1), 3.0)

## the weapon's screen angle, how far it reaches (1 = normal) and whether it is
## behind the body
func _wpose(view: int, sx: float) -> Array:
	var fa := atan2(cos(face), sin(face))
	var w: String = str(o.get("wep", ""))
	var pole := w in ["spear", "glaive", "staff"]
	var ang: float
	var ext := 1.0
	if pole:
		ang = -PI / 2 - 0.35 * sx
	elif view == 2:
		ang = PI / 2 + 0.85 * sx
	else:
		ang = PI / 2 - 0.55 * sx
	if mv > 0.3 and not pole:
		ang += sin(ph) * 0.12
	if act != null:
		var p: float = act.p
		var dir: float = act.get("dir", 1.0)
		match act.ty:
			"slash":
				var k := 0.0 if p < 0.18 else _ease((p - 0.18) / 0.5)
				ang = fa + dir * lerpf(1.7, -1.7, k)
			"thrust":
				ang = fa
				ext = 0.75 if p < 0.22 else 1.3 - 0.3 * clampf((p - 0.6) / 0.4, 0, 1)
			"spin":
				ang = fa + dir * p * TAU * 1.2
			"heavy":
				var k2 := 0.0 if p < 0.3 else _ease((p - 0.3) / 0.35)
				ang = fa + dir * lerpf(PI * 0.9, -0.2, k2)
				ext = 1.0 + 0.15 * k2
			"wind":
				ang = fa + dir * 1.9 + sin(t * 40.0) * 0.05
			"cast", "palm":
				pass
	var behind := sin(ang) < -0.35 or (view == 1 and act == null)
	return [ang, ext, behind]

func _draw() -> void:
	var a := alpha * (0.8 if o.get("ghost", false) else 1.0)
	modulate.a = a
	var lo := -lift * U * 0.75 + bob
	# shadow and aura stay on the ground
	if aura.a > 0:
		draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.5))
		draw_circle(Vector2.ZERO, 11.0 + sin(t * 4.0), Color(aura, aura.a * 0.35))
		draw_arc(Vector2.ZERO, 11.0 + sin(t * 4.0), 0, TAU, 24, Color(aura, aura.a), 1.0)
	draw_set_transform(Vector2(1.2, 0.6), 0, Vector2(1, 0.42))
	draw_circle(Vector2.ZERO, 9.5 if not scorp else 12.0, Color(0.05, 0.08, 0.02, 0.2 * (1.0 - dead * 0.5)))
	draw_circle(Vector2(-0.5, 0), 7.0 if not scorp else 9.5, Color(0.05, 0.08, 0.02, 0.2 * (1.0 - dead * 0.5)))
	draw_set_transform(Vector2.ZERO)
	if scorp:
		for pass_i in 2:
			_ol = pass_i == 0
			_fl = 0.0 if _ol else flash
			_scorp(lo)
		_ol = false
		_stun_hp(lo)
		return
	var view := _dir()
	var sx := 1.0
	if view == 2 and sin(face) < 0:
		sx = -1.0
	var rot := 0.0
	var piv := Vector2(0, lo)
	if roll > 0:
		rot = roll * TAU * sx
		piv = Vector2(0, lo - 10)
	if dead > 0:
		rot = dead * PI * 0.5 * (1.0 if sx > 0 else -1.0)
	var bobw := -absf(sin(ph)) * 1.0 if mv > 0.05 else sin(t * 2.0) * 0.4
	for pass_i in 2:
		_ol = pass_i == 0
		_fl = 0.0 if _ol else flash
		if roll > 0:
			draw_set_transform(piv, rot, Vector2(0.85, 0.85))
			_body(view, Vector2(0, 10), sx, 0.0)
		elif dead > 0:
			draw_set_transform(Vector2(0, lo), rot, Vector2.ONE)
			_body(view, Vector2.ZERO, sx, 0.0)
		else:
			draw_set_transform(Vector2(0, lo), 0, Vector2.ONE)
			_body(view, Vector2.ZERO, sx, bobw)
	_ol = false
	draw_set_transform(Vector2.ZERO)
	_stun_hp(lo)

func _stun_hp(lo: float) -> void:
	var top := -34.0 + lo
	if scorp:
		top = -18.0 + lo
	if stun > 0 and dead <= 0:
		for i in 3:
			var a := t * 5.0 + i * TAU / 3.0
			var p := Vector2(cos(a) * 7.0, top + 2 + sin(a) * 2.5)
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), Color(1.0, 0.9, 0.3))
	if hp >= 0 and dead <= 0:
		var w := 18.0 / scale.x
		var y := top - 3.0
		draw_rect(Rect2(-w / 2 - 1, y - 1, w + 2, 3.0 / scale.x + 1), Color(0.1, 0.06, 0.09, 0.9))
		draw_rect(Rect2(-w / 2, y, w * clampf(hp, 0, 1), 2.0 / scale.x), hpc)

# ---- the human body ---------------------------------------------------------------
func _body(view: int, off: Vector2, sx: float, bobw: float) -> void:
	var robe := K(o.get("robe", 0x3d6fa8))
	var trim := K(o.get("trim", 0xe8d8b0))
	var skin := K(o.get("skin", 0xe6bd96))
	var hairv = o.get("hair", 0x17120f) if o.has("hair") else 0x17120f
	var hair := K(hairv) if hairv != null else skin
	var pants := K(o.get("pants", 0x2c2724))
	var boot := K(0x1c1816)
	var bare: bool = o.get("bare", false)
	var arm_skin: bool = o.get("armSkin", false)
	var hat = o.get("hat")
	var y0 := off.y
	var b := y0 + bobw
	var casting: bool = act != null and act.ty == "cast"
	var palm: bool = act != null and act.ty == "palm"
	var wp := _wpose(view, sx)
	var hand_side := -1.0 if view == 0 else 1.0
	if view == 2:
		hand_side = sx
	var hand := Vector2(6.0 * hand_side, b - 6.5)
	if view == 2:
		hand = Vector2(2.5 * sx, b - 7.5)
	if palm:
		var f := Vector2(sin(face), cos(face))
		hand += f * 4.0
	if casting:
		hand = Vector2(5.0 * hand_side, b - 22.0)
	# the weapon behind the body
	if wp[2]:
		_weapon(hand, wp[0], wp[1], hand_side, view)
	# long hair behind (front view)
	if o.get("long", false) and hairv != null and view == 0:
		_r(-6.6, b - 21, 13.2, 10, hair)
	# legs
	var la := sin(ph) * 1.6 if mv > 0.05 else 0.0
	if view == 2:
		_r(-2.5 + la * sx, y0 - 5, 2.5, 5, pants)
		_r(-0.5 - la * sx, y0 - 5, 2.5, 5, pants)
		_r(-2.5 + la * sx, y0 - 2, 3, 2, boot)
		_r(-0.5 - la * sx, y0 - 2, 3, 2, boot)
	else:
		_r(-3.5, y0 - 5 - maxf(0, la), 2.5, 5, pants)
		_r(1.0, y0 - 5 - maxf(0, -la), 2.5, 5, pants)
		_r(-3.5, y0 - 2 - maxf(0, la), 2.5, 2, boot)
		_r(1.0, y0 - 2 - maxf(0, -la), 2.5, 2, boot)
		if not _ol:
			draw_line(Vector2(-3.0, y0 - 1.6 - maxf(0, la)), Vector2(-2.0, y0 - 1.6 - maxf(0, la)), boot.lightened(0.35), 0.5)
			draw_line(Vector2(1.5, y0 - 1.6 - maxf(0, -la)), Vector2(2.5, y0 - 1.6 - maxf(0, -la)), boot.lightened(0.35), 0.5)
			draw_rect(Rect2(2.0, y0 - 5 - maxf(0, -la), 1.0, 3), pants.darkened(0.25))
	# robe and skirt
	var tw := 4.5 if view != 2 else 3.8
	var bw := 6.2 if view != 2 else 5.2
	var robe_pts := PackedVector2Array([Vector2(-tw, b - 15), Vector2(tw, b - 15), Vector2(bw, b - 4), Vector2(-bw, b - 4)])
	_p(robe_pts, robe)
	if not _ol:
		# shading on the far side and the hem
		cpoly(PackedVector2Array([Vector2(tw * 0.35 * (1 if view != 2 else -sx), b - 15), Vector2(tw, b - 15), Vector2(bw, b - 4), Vector2(bw * 0.4, b - 4)]) if view != 2 or sx < 0 else PackedVector2Array([Vector2(-tw, b - 15), Vector2(-tw * 0.3, b - 15), Vector2(-bw * 0.4, b - 4), Vector2(-bw, b - 4)]), robe.darkened(0.16))
		var lit := -1.0 if view != 2 else -sx
		cpoly(PackedVector2Array([Vector2(lit * tw * 0.85, b - 14.6), Vector2(lit * tw * 0.45, b - 14.6), Vector2(lit * bw * 0.6, b - 5), Vector2(lit * bw * 0.92, b - 5)]), robe.lightened(0.13))
		cpoly(PackedVector2Array([Vector2(-bw * 0.93, b - 7.5), Vector2(bw * 0.93, b - 7.5), Vector2(bw, b - 4), Vector2(-bw, b - 4)]), Color(robe.darkened(0.3), 0.35))
		for fx in [-2.2, 0.6, 3.0]:
			draw_line(Vector2(fx * 0.8, b - 9.5), Vector2(fx * 1.05, b - 4.6), robe.darkened(0.28), 0.5)
		draw_rect(Rect2(-bw, b - 5, bw * 2, 1), trim)
		draw_rect(Rect2(-bw, b - 4.2, bw * 2, 0.4), trim.darkened(0.3))
		cpoly(_arc_pts(Vector2(0, b - 15), tw * 0.9, 0, PI, 8), Color(0, 0, 0, 0.16))
	if bare and not _ol:
		cpoly(PackedVector2Array([Vector2(-tw, b - 15), Vector2(tw, b - 15), Vector2(tw + 0.4, b - 10), Vector2(-tw - 0.4, b - 10)]), skin)
		if view == 0:
			draw_line(Vector2(0, b - 14), Vector2(0, b - 11), skin.darkened(0.2), 1)
	if (o.get("armor") or o.get("plates")) and not _ol:
		var am := K(0x4a4e58 if o.get("armor") else 0x6b6f78)
		draw_rect(Rect2(-tw + 0.5, b - 15, tw * 2 - 1, 4), am)
		draw_rect(Rect2(-tw + 0.5, b - 15, tw * 2 - 1, 1), am.lightened(0.3))
	# sash
	if not _ol:
		draw_rect(Rect2(-tw - 0.3, b - 10, tw * 2 + 0.6, 1.5), K(o.get("sash", o.get("trim", 0xe8d8b0))))
		if view == 0 and not bare:
			draw_line(Vector2(-3, b - 15), Vector2(0, b - 11), trim, 1)
			draw_line(Vector2(3, b - 15), Vector2(0, b - 11), trim, 1)
		var acc = o.get("acc")
		if acc == "a2" and view == 0:
			draw_circle(Vector2(0, b - 13), 1.2, K(0xc8963c))
		if acc == "a0" and view != 1:
			draw_rect(Rect2(1.5 * (sx if view == 2 else 1.0), b - 9, 1.5, 2.5), K(0x7fc4a0))
	# arms
	var armc := skin if arm_skin else robe
	var fh := Vector2(-6.0 * hand_side, b - 6.5)  # the free hand
	if view == 2:
		fh = Vector2(-1.5 * sx + sin(ph) * 1.5 * sx, b - 7.0)
	if casting:
		fh = Vector2(-5.0 * hand_side, b - 22.0)
	if palm:
		fh = hand + Vector2(-2.0 * hand_side, 1)
	if view != 2:
		_l(Vector2(4.6 * hand_side, b - 13.5), hand, 2.6, armc)
		_l(Vector2(-4.6 * hand_side, b - 13.5), fh, 2.6, armc)
		if not _ol:
			for pr in [[Vector2(4.6 * hand_side, b - 13.5), hand], [Vector2(-4.6 * hand_side, b - 13.5), fh]]:
				var dd: Vector2 = (pr[1] - pr[0]).normalized()
				var nn := Vector2(-dd.y, dd.x)
				if nn.x < 0:
					nn = -nn
				draw_line(pr[0] + nn * 0.7, pr[1] + nn * 0.7 - dd * 0.8, armc.darkened(0.22), 0.9)
				if not arm_skin:
					draw_line(pr[1] - dd * 1.9 - nn * 1.2, pr[1] - dd * 1.9 + nn * 1.2, trim, 0.8)
		_sc(hand, 1.6, skin, 0.0)
		_sc(fh, 1.6, skin, 0.0)
	# the scarf
	if o.get("scarf") != null and not _ol:
		var scf := K(o.scarf)
		draw_rect(Rect2(-4, b - 16, 8, 1.6), scf)
		var tail := Vector2(-sin(face), -cos(face)) * 5.0 + Vector2(sin(t * 6.0) * 1.0, 0)
		draw_line(Vector2(2, b - 15), Vector2(2, b - 15) + tail + Vector2(2, 3), scf, 1.5)
	# head
	_head(view, sx, b, hair, hairv, skin, hat)
	if view == 2:
		_l(Vector2(0.5 * sx, b - 13.5), hand, 2.6, armc)
		if not _ol:
			draw_line(Vector2(0.5 * sx, b - 13.5) + Vector2(0.7, 0.3), hand + Vector2(0.7, -0.5), armc.darkened(0.22), 0.9)
		_sc(hand, 1.6, skin, 0.0)
		if casting or palm:
			_c(fh, 1.6, skin)
	if not wp[2]:
		_weapon(hand, wp[0], wp[1], hand_side, view)
	if o.get("wep") == "twin":
		var a2: float = wp[0] + (0.5 if act == null else 0.0)
		if act != null and act.get("left", false):
			a2 = wp[0]
		_weapon(fh, a2 + (PI * 0.15 if act == null else 0.35), wp[1], -hand_side, view, true)

func _head(view: int, sx: float, b: float, hair: Color, hairv, skin: Color, hat) -> void:
	var hc := Vector2(0, b - 21.5)
	if view == 2:
		hc.x = 0.5 * sx
	var bun: bool = o.get("bun", true) != false and hat != "straw" and hat != "veil" and hat != "cap" and hairv != null
	if bun and hat != "helm":
		_sc(hc + Vector2(-1.5 * sx if view == 2 else 0.0, -HR - 1.2), 2.6, hair)
	if o.get("pin") != null and not _ol:
		draw_circle(hc + Vector2(1.6, -HR - 1.6), 1.0, K(o.pin))
	# the head itself
	_sc(hc, HR, skin, 0.0)
	if _ol:
		_hat(view, sx, hc)
		if o.get("long", false) and hairv != null and view != 0:
			_r(-5 if view == 1 else (-6 if sx > 0 else 1), b - 21, 5 if view == 2 else 10, 11, hair)
		return
	if hairv != null:
		if view == 1:
			_sc(hc, HR, hair, 0.0)
			for i in 5:
				var xx := -4.0 + i * 2.0
				draw_line(hc + Vector2(xx * 0.6, -HR + 1.5), hc + Vector2(xx, HR - 1.8), hair.darkened(0.3), 0.5)
		elif view == 0:
			var fringe := PackedVector2Array([hc + Vector2(HR, 1.8), hc + Vector2(5.4, 0.1), hc + Vector2(4.0, -2.2), hc + Vector2(2.6, -0.2), hc + Vector2(0.9, -2.5), hc + Vector2(-0.9, -0.3), hc + Vector2(-2.6, -2.3), hc + Vector2(-4.3, 0.2), hc + Vector2(-5.6, -1.1), hc + Vector2(-HR, 1.8)])
			var shade := PackedVector2Array()
			for v in fringe:
				shade.append(v + Vector2(0.4, 1.1))
			cpoly(_arc_pts(hc, HR, PI, TAU, 12) + shade, skin.darkened(0.2))
			cpoly(_arc_pts(hc, HR, PI, TAU, 14) + fringe, hair)
			cpoly(_arc_pts(hc + Vector2(0.8, 0), HR - 0.2, PI * 1.62, TAU, 6) + PackedVector2Array([hc + Vector2(HR - 0.2, 1.2), hc + Vector2(4.0, -2.9)]), hair.darkened(0.25))
			for i in 3:
				draw_line(hc + Vector2(-3.8 + i * 1.6, -HR + 1.4), hc + Vector2(-2.6 + i * 1.7, -2.4), hair.darkened(0.3), 0.45)
		else:
			var pts := _arc_pts(hc, HR, PI * 0.95, TAU + 0.15, 12)
			pts.append(hc + Vector2(-1.0 * sx, 0))
			pts.append(hc + Vector2(-HR * sx, 2.5))
			if sx < 0:
				var q := PackedVector2Array()
				for v in pts:
					q.append(Vector2(2 * hc.x - v.x, v.y))
				pts = q
			cpoly(pts, hair)
			draw_circle(hc + Vector2(-3.5 * sx, 0), 3.2, hair)
		if view != 2:
			draw_arc(hc, HR - 1.6, PI * 1.18, PI * 1.42, 6, hair.lightened(0.3), 1.0)
			draw_arc(hc, HR - 3.0, PI * 1.25, PI * 1.38, 4, hair.lightened(0.22), 0.6)
		else:
			draw_arc(hc, HR - 1.6, PI * (1.6 if sx < 0 else 1.18), PI * (1.82 if sx < 0 else 1.4), 6, hair.lightened(0.28), 1.0)
	else:
		draw_circle(hc + Vector2(-1.5, -3), 1.6, skin.lightened(0.25))
	# the face
	var mask = o.get("mask")
	if view == 0:
		var ec := Color(0.07, 0.05, 0.05)
		if mask != null and int(mask) > 0xd00000 and (int(mask) & 0xff) > 0xc0:
			draw_circle(hc + Vector2(0, 1), 5.2, K(mask))
			draw_rect(Rect2(hc.x - 3.5, hc.y + 0, 2.5, 1), ec)
			draw_rect(Rect2(hc.x + 1, hc.y + 0, 2.5, 1), ec)
		else:
			_eye(hc + Vector2(-2.6, 1.3), ec)
			_eye(hc + Vector2(2.6, 1.3), ec)
			var bc2 := hair.darkened(0.2) if hairv != null else skin.darkened(0.45)
			var frown := 0.5 if o.get("boss", false) or o.get("mask") != null or o.get("bare", false) else 0.0
			draw_line(hc + Vector2(-3.6, -0.7 - frown * 0.3), hc + Vector2(-1.6, -0.4 + frown), bc2, 0.7)
			draw_line(hc + Vector2(3.6, -0.7 - frown * 0.3), hc + Vector2(1.6, -0.4 + frown), bc2, 0.7)
			if mask == null and o.get("beard") == null:
				draw_line(hc + Vector2(-0.7, 4.1), hc + Vector2(0.7, 4.0), skin.darkened(0.42), 0.55)
			if mask == null and not o.get("ghost", false):
				draw_circle(hc + Vector2(-4.3, 3.5), 1.1, Color(0.95, 0.45, 0.4, 0.28))
				draw_circle(hc + Vector2(4.3, 3.5), 1.1, Color(0.95, 0.45, 0.4, 0.28))
			if mask != null:
				draw_rect(Rect2(hc.x - 4.5, hc.y + 2, 9, 3.5), K(mask))
			if o.get("beard") != null:
				cpoly(PackedVector2Array([hc + Vector2(-3.5, 3), hc + Vector2(3.5, 3), hc + Vector2(0, 8.5)]), K(o.beard))
	elif view == 2:
		var ex := hc.x + 3.5 * sx
		var ec2 := Color(0.07, 0.05, 0.05)
		if mask != null and int(mask) > 0xd00000 and (int(mask) & 0xff) > 0xc0:
			draw_rect(Rect2(hc.x + 0.5 * sx - (5 if sx < 0 else 0), hc.y - 2, 5, 7), K(mask))
		_eye(Vector2(ex, hc.y + 1.3), ec2)
		draw_line(Vector2(ex - 1.1 * sx, hc.y - 0.6), Vector2(ex + 1.0 * sx, hc.y - 0.4), hair.darkened(0.2) if hairv != null else skin.darkened(0.45), 0.7)
		draw_circle(Vector2(hc.x + 4.4 * sx, hc.y + 3.2), 1.0, Color(0.95, 0.45, 0.4, 0.25))
		if mask != null and not (int(mask) > 0xd00000 and (int(mask) & 0xff) > 0xc0):
			draw_rect(Rect2(hc.x + (1 if sx > 0 else -6.5), hc.y + 2, 5.5, 3.5), K(mask))
		if o.get("beard") != null:
			cpoly(PackedVector2Array([hc + Vector2(1 * sx, 3), hc + Vector2(5.5 * sx, 3), hc + Vector2(3 * sx, 8)]), K(o.beard))
	if o.get("band") != null and view != 1:
		var bc := K(o.band)
		draw_rect(Rect2(hc.x - HR + 0.1, hc.y - 3.5, HR * 2 - 0.2, 1.6), bc)
		draw_line(hc + Vector2(-5.5 * (sx if view == 2 else 1.0), -3), hc + Vector2(-8.5 * (sx if view == 2 else 1.0), 1 + sin(t * 7.0)), bc, 1)
	if o.get("band") != null and view == 1:
		draw_rect(Rect2(hc.x - HR + 0.1, hc.y - 3.5, HR * 2 - 0.2, 1.6), K(o.band))
	if o.get("long", false) and hairv != null and view == 1:
		draw_rect(Rect2(-5, b - 21, 10, 11), hair)
	if o.get("long", false) and hairv != null and view == 2:
		draw_rect(Rect2(-6 if sx > 0 else 1, b - 21, 5, 11), hair)
	_hat(view, sx, hc)

func _eye(p: Vector2, ec: Color) -> void:
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		pts.append(p + Vector2(cos(a) * 0.95, sin(a) * 1.35))
	cpoly(pts, ec)
	draw_circle(p + Vector2(0.3, -0.55), 0.42, Color(1, 1, 1, 0.95))
	draw_circle(p + Vector2(-0.3, 0.6), 0.2, Color(1, 1, 1, 0.5))

func _arc_pts(c: Vector2, r: float, a0: float, a1: float, n: int) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		p.append(c + Vector2(cos(a), sin(a)) * r)
	return p

func _hat(view: int, sx: float, hc: Vector2) -> void:
	var hat = o.get("hat")
	if hat == null:
		return
	var hcol := K(o.get("hatC", 0xc9a660))
	match hat:
		"straw", "veil":
			_p(PackedVector2Array([hc + Vector2(-11, -3), hc + Vector2(11, -3), hc + Vector2(3.5, -8.5), hc + Vector2(0, -12), hc + Vector2(-3.5, -8.5)]), hcol)
			if not _ol:
				cpoly(PackedVector2Array([hc + Vector2(1, -3.2), hc + Vector2(11, -3.2), hc + Vector2(3.5, -8.5), hc + Vector2(0.5, -11.5)]), hcol.darkened(0.16))
				for i in 3:
					var yy := -4.6 - i * 2.2
					var hw := 9.5 - i * 2.6
					draw_line(hc + Vector2(-hw, yy), hc + Vector2(hw, yy), hcol.darkened(0.28), 0.45)
				draw_line(hc + Vector2(-10, -3.2), hc + Vector2(10, -3.2), hcol.darkened(0.3), 1)
				draw_line(hc + Vector2(-9, -2.2), hc + Vector2(9, -2.2), Color(0, 0, 0, 0.18), 1.2)
				draw_line(hc + Vector2(-5, -6.5), hc + Vector2(-1, -10), hcol.lightened(0.25), 1)
				if hat == "veil":
					draw_rect(Rect2(hc.x - 8, hc.y - 3, 16, 12), Color(0.95, 0.95, 1.0, 0.35))
		"cap":
			_p(PackedVector2Array([hc + Vector2(-HR + 0.2, -3), hc + Vector2(HR - 0.2, -3), hc + Vector2(5.5, -8.8), hc + Vector2(-5.5, -8.8)]), K(o.get("hatC", 0x1d1a22)))
		"band":
			if not _ol:
				draw_rect(Rect2(hc.x - HR + 0.1, hc.y - 3.5, HR * 2 - 0.2, 1.8), K(o.get("hatC", 0xb02a26)))
		"helm":
			var hm := K(o.get("hatC", 0x5a5e66))
			_p(_arc_pts(hc + Vector2(0, -1), HR + 0.6, PI, TAU, 10) + PackedVector2Array([hc + Vector2(HR + 0.6, 1), hc + Vector2(-HR - 0.6, 1)]), hm)
			if not _ol:
				draw_line(hc + Vector2(-6, -1), hc + Vector2(6, -1), hm.lightened(0.3), 1)
				cpoly(PackedVector2Array([hc + Vector2(-1, -8), hc + Vector2(1, -8), hc + Vector2(2 - 3 * sx * (1 if view == 2 else 0), -13), hc + Vector2(-2, -12)]), K(0xd02a26))
		"crown":
			if not _ol:
				var cc := K(o.get("hatC", 0xd8dce4))
				draw_rect(Rect2(hc.x - 2.5, hc.y - 10, 5, 2), cc)
				draw_line(hc + Vector2(-4, -9), hc + Vector2(4, -9), cc, 1)

# ---- weapons -------------------------------------------------------------------------
func _weapon(h: Vector2, ang: float, ext: float, side: float, view: int, second := false) -> void:
	var w: String = str(o.get("wep", ""))
	if w == "" or w == "null":
		return
	var d := Vector2(cos(ang), sin(ang))
	var n := Vector2(-d.y, d.x)
	var steel := K(o.get("blade", 0xdfe6ee))
	if o.get("ghost", false):
		steel = K(0x9fe8ff)
	if o.get("glow") != null:
		steel = K(o.glow).lightened(0.2)
	var L := 14.0 * float(o.get("wlen", 1.0)) * ext
	match w:
		"sword":
			_l(h - d * 3, h, 1.5, K(0x2a1e18))
			_l(h + d * 1, h + d * L, 2.0, steel)
			_l(h - n * 2, h + n * 2, 1.0, K(o.get("guard", 0xc8a040)))
			if not _ol:
				draw_line(h + d * 2, h + d * (L - 1), Color(1, 1, 1, 0.8), 1)
				if o.get("acc") == "a3":
					draw_line(h - d * 3, h - d * 3 + Vector2(0, 4), K(0xb0202e), 1)
		"twin":
			L = 11.0 * ext
			_l(h - d * 2.5, h, 1.5, K(0x2a1e18))
			_l(h + d * 1, h + d * L, 1.8, steel)
			_l(h - n * 1.5, h + n * 1.5, 1.0, K(o.get("guard", 0x8a5a3a)))
			if not _ol:
				draw_line(h + d * 2, h + d * (L - 1), Color(1, 1, 1, 0.7), 1)
		"blade":
			L = 13.0 * ext
			_l(h - d * 3, h, 1.6, K(0x3a2618))
			var bl := PackedVector2Array([h + d * 1 - n * 1.2, h + d * (L - 2) - n * 1.6, h + d * L, h + d * (L - 1) + n * 1.8, h + d * 1 + n * 1.8])
			_p(bl, K(o.get("blade", 0xcfd6dc)) if not o.get("ghost", false) else steel)
			_l(h - n * 2, h + n * 2, 1.0, K(o.get("guard", 0x5a3a22)))
			if not _ol:
				draw_line(h + d * 2 - n * 0.5, h + d * (L - 2) - n * 0.8, Color(1, 1, 1, 0.75), 1)
		"big":
			L = 24.0 * ext
			_l(h - d * 4, h, 2.0, K(0x2a3a5a))
			_l(h + d * 1, h + d * L, 4.0, K(0x8ff0ff))
			_l(h - n * 3, h + n * 3, 1.5, K(0x2a3a5a))
			if not _ol:
				draw_line(h + d * 2, h + d * (L - 1), Color(0.9, 1, 1), 1.5)
		"club":
			_l(h - d * 2, h + d * 11 * ext, 2.5, K(0x6a4424))
			_c(h + d * 10 * ext, 2.5, K(0x6a4424))
		"hammer":
			_l(h - d * 2, h + d * 12 * ext, 1.5, K(0x6a4424))
			var hp2 := h + d * 12 * ext
			_p(PackedVector2Array([hp2 - n * 3 - d * 2, hp2 + n * 3 - d * 2, hp2 + n * 3 + d * 2, hp2 - n * 3 + d * 2]), K(0x55555c))
		"claw":
			for i in [-1, 0, 1]:
				var b0: Vector2 = h + n * i * 1.3
				_l(b0, b0 + d * 4.5 * ext + n * i * 1.5, 1.0, K(0xb8b8c8))
		"spear":
			var tip := h + d * 22 * ext
			_l(h - d * 9, tip, 1.5, K(o.get("pole", 0xd8c49a)))
			_p(PackedVector2Array([tip - n * 1.8, tip + d * 5, tip + n * 1.8]), steel)
			_c(tip - d * 1.5, 1.6, K(o.get("tassel", 0xb8322a)))
		"glaive":
			var tip2 := h + d * 19 * ext
			_l(h - d * 7, tip2, 1.5, K(o.get("pole", 0x6a4424)))
			_p(PackedVector2Array([tip2 - d * 2 - n * 1.0, tip2 + d * 6 - n * 0.5, tip2 + d * 3 + n * 3.5, tip2 - d * 2 + n * 2.5]), steel)
			if o.get("tassel") != null:
				_c(tip2 - d * 2.5, 1.4, K(o.tassel))
			if o.get("rings") and not _ol:
				for i in 3:
					draw_arc(tip2 - d * (1 + i * 1.5) - n * 1.5, 1.0, 0, TAU, 6, K(0xc8963c), 1)
		"staff":
			_l(h - d * 12 * ext, h + d * 15 * ext, 1.6, K(o.get("pole", 0xb8925a)))
			_c(h + d * 15 * ext, 1.4, K(o.get("cap", 0x8a6a3a)))
			_c(h - d * 12 * ext, 1.4, K(o.get("cap", 0x8a6a3a)))

# ---- the scorpion ------------------------------------------------------------------
func _scorp(lo: float) -> void:
	var col := K(o.get("col", 0x9a2e2e))
	var leg := K(0x2a1414)
	draw_set_transform(Vector2(0, lo - 3), -face, Vector2.ONE)
	var wig := sin(ph * 1.5) * 1.5
	for i in 3:
		for s in [-1, 1]:
			var a := Vector2(s * 4, 2 - i * 3)
			_l(a, a + Vector2(s * 6, -1 + (wig if (i + (1 if s > 0 else 0)) % 2 == 0 else -wig)), 1.0, leg)
	# claws
	var cl := 1.0
	if act != null:
		cl = 1.0 + 0.6 * sin(clampf(act.p, 0, 1) * PI)
	for s in [-1, 1]:
		var b0 := Vector2(s * 3, 6)
		var c0 := b0 + Vector2(s * 3, 4 * cl)
		_l(b0, c0, 1.6, col)
		_p(PackedVector2Array([c0 + Vector2(-2, 0), c0 + Vector2(2, 0), c0 + Vector2(s * 1.5, 4)]), col)
	_e(Vector2(0, 0), 5.0, 6.5, col)
	# the tail curls up over the back
	var tp := Vector2(0, -6)
	var tail_pts: Array[Vector2] = []
	for i in 5:
		var a := -PI / 2 - (i * 0.55) * (1.0 + (0.3 * sin(clampf(act.p, 0, 1) * PI) if act != null else 0.0))
		tp += Vector2(cos(a) * 0.4, sin(a)) * 2.6
		tail_pts.append(tp)
	for i in tail_pts.size():
		_c(tail_pts[i], 2.2 - i * 0.25, col)
	var st := tail_pts[tail_pts.size() - 1]
	_p(PackedVector2Array([st + Vector2(-1.2, 0), st + Vector2(1.2, 0), st + Vector2(0, 4)]), K(0xf0e0a0))
	if not _ol:
		draw_circle(Vector2(-1.5, 5), 0.8, K(0xffe066))
		draw_circle(Vector2(1.5, 5), 0.8, K(0xffe066))
		draw_circle(Vector2(-1, -1), 2.0, col.lightened(0.18))
	draw_set_transform(Vector2.ZERO)


## draws a filled polygon, skipping shapes Godot cannot triangulate
func cpoly(pts: PackedVector2Array, c: Color) -> void:
	var n := pts.size()
	if n < 3:
		return
	if n > 4:
		# larger shapes can fold over while animating; those must be checked
		if Geometry2D.triangulate_polygon(pts).is_empty():
			return
	else:
		var a := (pts[1] - pts[0]).cross(pts[n - 1] - pts[0])
		if absf(a) < 0.001:
			return
	draw_colored_polygon(pts, c)

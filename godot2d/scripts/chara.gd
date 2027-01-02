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
var wound := 0      # a boss worn down: 1 cracked, 2 failing
var aura := Color(0, 0, 0, 0)   # elite / boss glow under the feet
var bob := 0.0                  # floating bosses
var still := false              # statues
var sg := 0.0                   # 气绝 bar, 0..1
var daze := false               # reeling: open to a 处决
var mark := 0                   # 梅花印 on it, 0..3
var fx: Dictionary = {}         # 属性异常 the world puts on it: kind -> state
var _ft := 0.0                  # clock for the status drawings (runs while frozen)

var _ol := false
var _sm := []                   # the smear behind a moving weapon: [from, to, strength]
var _posed := false             # standing (not rolling or fallen): the body takes poses
var _base := Vector2.ZERO
var _fl := 0.0
var _tint := Color(0, 0, 0, 0)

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
	_ft += dt
	if not (fx.has("freeze") or fx.has("seal")):   # held fast: the pose stops
		t += dt * (0.55 if fx.has("chill") else 1.0)
		ph += dt * (2.0 + mv * 9.0) * (1.0 if mv > 0.05 else 0.0)
	var sp := get_global_transform_with_canvas().origin
	var vr := get_viewport_rect().grow(160.0)
	if not vr.has_point(sp):
		_sig = []
		return
	var busy := mv > 0.05 or act != null or roll > 0 or flash > 0 or stun > 0 or (dead > 0 and dead < 1) or aura.a > 0 or bob != 0.0 or not fx.is_empty() or daze or sg > 0 or mark > 0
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
	if _tint.a > 0:
		c = c.lerp(Color(_tint, 1.0), _tint.a)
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
		# Rounded joins keep long miters off the brim and blade tips.
		for i in pts.size():
			draw_line(pts[i - 1], pts[i], OLC, OW * 2.0, true)
			draw_circle(pts[i], OW, OLC)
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
## Moves taken from the 3D game's animation clips (Quaternius Universal Animation
## Library 2, and spear thrusts captured from video), baked by
## godot/tools/bake_poses2d.gd. An act {ty: "clip", c: name, p, hp} plays clip c
## so that its blow lands at p = hp.
const POSES := preload("res://scripts/poses_gen.gd")
## when the blow lands in each clip, seconds
const CLIP_HIT := {
	"Sword_Regular_A": 0.267, "Sword_Regular_B": 0.267, "Sword_Regular_C": 0.667, "Sword_Heavy_A": 0.5,
	"Sword_Heavy_B": 0.4, "Sword_Heavy_C": 0.5, "Sword_Heavy_D": 1.0, "Sword_Light_A": 0.167, "Sword_Light_B": 0.1,
	"Sword_Light_C": 0.5, "Sword_Dash": 0.9, "Sword_GroundPound": 0.45, "Sword_UpperCut": 0.267,
	"Sword_Aerial_A": 0.267, "Sword_Aerial_B": 0.333, "Melee_Hook": 0.267, "Melee_Knee": 0.30, "Punch_Jab": 0.20, "Melee_Combo": 1.133,
	"Melee_Uppercut": 0.233, "OverhandThrow": 0.4, "Shield_OneShot": 0.1,
	"Spear_Thrust_A": 0.27, "Spear_Thrust_B": 0.24, "Spear_Lunge": 0.72,
}
const KA := 13.0           # arm: chibi units per metre
var _cf := PackedFloat32Array()   # the clip frame being drawn
var _cf0 := PackedFloat32Array()  # a moment earlier, for the smear
var _rw := 0.0                    # how far the clip has settled back to the guard

static func has_clip(c: String) -> bool:
	return POSES.CLIPS.has(c)

## the clip time for move progress p: the lead-in up to the blow over [0, hp], the
## follow-through over [hp, 1]
func _clip_t(c: String, p: float, hp: float) -> float:
	var L: float = POSES.CLIPS[c].len
	var imp: float = CLIP_HIT.get(c, L * 0.4)
	var t0 := maxf(0.0, imp - 0.5)
	var t1 := minf(L, imp + 0.5)
	if p < hp:
		return lerpf(t0, imp, p / maxf(0.01, hp))
	return lerpf(imp, t1, (p - hp) / maxf(0.01, 1.0 - hp))

func _clip_frame(c: String, ct: float) -> PackedFloat32Array:
	var F: Array = POSES.CLIPS[c].f
	var x := clampf(ct * 30.0, 0.0, F.size() - 1.0)
	var i := int(x)
	var j := mini(i + 1, F.size() - 1)
	var k := x - i
	var a: Array = F[i]
	var b: Array = F[j]
	var r := PackedFloat32Array()
	r.resize(a.size())
	for n in a.size():
		r[n] = lerpf(a[n], b[n], k)
	return r

## a body-frame vector (forward, right, up) on screen
func _pj(f: float, s: float, u: float) -> Vector2:
	var F := Vector2(sin(face), cos(face))
	var g := F * f + Vector2(-F.y, F.x) * s
	if _dir() == 2:
		# side on, cheat a three-quarter view so cuts across the body still sweep
		g.x -= signf(F.x) * 0.55 * s
	return Vector2(g.x, g.y * 0.8 - u)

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
## The bow in an act: [how far the string is drawn 0..1, an arrow is on it, how far the
## arms are raised 0..1]. A figure with a bow draws and looses where another would swing.
func _bow_state() -> Array:
	if act == null or str(o.get("wep", "")) != "bow":
		return [0.0, false, 0.0]
	var hpk := 0.4
	match str(act.ty):
		"draw": hpk = float(act.get("hp", 0.4))
		"wind": hpk = 1.01
		"slash", "thrust", "heavy", "spin": hpk = 0.4
		_: return [0.0, false, 0.0]
	var p: float = act.p
	if p < hpk:
		var u := p / hpk
		return [_ease(minf(1.0, u * 1.15)), true, minf(1.0, u * 4.0)]
	return [0.0, false, 1.0 - _ease(((p - hpk) / maxf(0.01, 1.0 - hpk) - 0.55) / 0.45)]

## the way a drawn bow points on screen: along the facing, or up at the sky for 箭雨
func _bow_dir() -> Vector2:
	var F := Vector2(sin(face), cos(face))
	if act != null and act.get("sky", false):
		return (F * 0.45 + Vector2(0, -1)).normalized()
	return F

var _pull := 0.0      # the bowstring, 0..1
var _nock := false    # an arrow on it

func _wpose(view: int, sx: float) -> Array:
	var fa := atan2(cos(face), sin(face))
	var w: String = str(o.get("wep", ""))
	var pole := w in ["spear", "glaive", "staff"]
	var ang: float
	var ext := 1.0
	_sm = []
	if w == "bow":
		var bs := _bow_state()
		_pull = bs[0]
		_nock = bs[1]
		if bs[2] > 0.0:
			var bd := _bow_dir()
			var aim := atan2(bd.y, bd.x)
			return [aim, 1.0, sin(aim) < -0.35 and view != 1]
		# at rest: the stave upright in the hand, its belly turned outward
		var hs0 := -1.0 if view == 0 else 1.0
		if view == 2:
			hs0 = sx
		var rest := (0.3 if hs0 > 0 else PI - 0.3) + (sin(ph) * 0.08 if mv > 0.3 else 0.0)
		if o.get("slung", false) and act == null:
			return [-PI * 0.5 + 0.75, 1.0, view != 1]      # across the back
		return [rest, 1.0, view == 1 and act == null]
	if pole:
		ang = -PI / 2 - 0.35 * sx
	elif view == 2:
		ang = PI / 2 + 0.85 * sx
	else:
		ang = PI / 2 - 0.55 * sx
	if mv > 0.3 and not pole:
		ang += sin(ph) * 0.12
	if act != null and act.ty == "clip" and has_clip(act.c):
		var c: String = act.c
		var hp: float = act.get("hp", 0.4)
		var ct := _clip_t(c, act.p, hp)
		_cf = _clip_frame(c, ct)
		_cf0 = _clip_frame(c, ct - 0.06)
		_rw = clampf((act.p - 0.8) / 0.2, 0.0, 1.0)
		_rw = _rw * _rw * (3.0 - 2.0 * _rw)
		var v := _pj(_cf[6], _cf[7], _cf[8])
		var v0 := _pj(_cf0[6], _cf0[7], _cf0[8])
		var a1 := atan2(v.y, v.x)
		var da := wrapf(a1 - atan2(v0.y, v0.x), -PI, PI)
		var g := Vector2(sin(face), cos(face)) * _cf[6] + Vector2(-cos(face), sin(face)) * _cf[7]
		var base_ang := ang
		ang = lerp_angle(a1, base_ang, _rw)
		ext = lerpf(lerpf(0.62, 1.08, clampf(v.length(), 0.0, 1.0)), 1.0, _rw)
		var hv := (_cf[0] - _cf0[0]) / 0.06       # the hand driving forward, m/s
		if absf(da) > 0.35 and _rw < 0.05:
			_sm = [ang - clampf(da * 2.2, -1.7, 1.7), ang, clampf(absf(da) / 1.1, 0.25, 0.85)]
		elif hv > 1.6 and _cf[6] > 0.6 and _rw < 0.05:
			_sm = [0.0, 0.0, -clampf(hv / 4.0, 0.3, 1.0)]
		var behind2 := g.y < -0.25 and _rw < 0.5
		if _rw >= 0.5:
			behind2 = sin(ang) < -0.35 or view == 1
		return [ang, ext, behind2]
	if act != null:
		var p: float = act.p
		var dir: float = act.get("dir", 1.0)
		match act.ty:
			"slash":
				# cock it a little further back, cut through, carry past, settle
				if p < 0.18:
					ang = fa + dir * (1.7 + 0.4 * sin(p / 0.18 * PI * 0.5))
				elif p < 0.68:
					var k := _ease((p - 0.18) / 0.5)
					ang = fa + dir * lerpf(2.1, -2.0, k)
					ext = 1.0 + 0.12 * sin(k * PI)
					_sm = [ang + dir * minf(1.5, 4.1 * k), ang, sin(k * PI) * 0.75 + 0.1]
				else:
					ang = fa + dir * lerpf(-2.0, -1.35, _ease((p - 0.68) / 0.32))
			"thrust":
				ang = fa
				if p < 0.22:
					ext = lerpf(1.0, 0.72, _ease(p / 0.22))
				elif p < 0.42:
					var k3 := _ease((p - 0.22) / 0.2)
					ext = lerpf(0.72, 1.32, k3)
					_sm = [0.0, 0.0, -(0.3 + 0.7 * k3)]      # negative: speed lines along a thrust
				else:
					ext = 1.32 - 0.32 * _ease((p - 0.6) / 0.4)
			"spin":
				ang = fa + dir * p * TAU * 1.2
				_sm = [ang - dir * 1.5, ang, 0.6]
			"heavy":
				if p < 0.3:
					ang = fa + dir * lerpf(1.9, PI * 0.95, _ease(p / 0.3))
				else:
					var k2 := _ease((p - 0.3) / 0.35)
					ang = fa + dir * lerpf(PI * 0.95, -0.35, k2)
					ext = 1.0 + 0.18 * sin(minf(1.0, k2) * PI * 0.5)
					if p < 0.7:
						_sm = [ang + dir * minf(1.6, 3.3 * k2), ang, sin(k2 * PI) * 0.8 + 0.1]
			"wind":
				ang = fa + dir * (1.9 + 0.25 * _ease(p)) + (0.0 if act.get("still", false) else sin(t * 40.0) * 0.05)
			"back", "brace":
				ang = fa + PI - 0.4 * sx
			_:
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
	_tint = _fx_tint()
	if scorp:
		_fx_under(lo)
		for pass_i in 2:
			_ol = pass_i == 0
			_fl = 0.0 if _ol or not G.S.get("flashes", true) else flash
			_scorp(lo)
		_ol = false
		_fx_over(lo)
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
	if fx.has("freeze") or fx.has("seal"):
		bobw = 0.0
	if dead <= 0:
		_fx_under(lo)
	for pass_i in 2:
		_ol = pass_i == 0
		_fl = 0.0 if _ol or not G.S.get("flashes", true) else flash
		if roll > 0:
			_posed = false
			draw_set_transform(piv, rot, Vector2(0.85, 0.85))
			_body(view, Vector2(0, 10), sx, 0.0)
		elif dead > 0:
			_posed = false
			draw_set_transform(Vector2(0, lo), rot, Vector2.ONE)
			_body(view, Vector2.ZERO, sx, 0.0)
		else:
			_posed = true
			_base = Vector2(0, lo)
			draw_set_transform(_base, 0, Vector2.ONE)
			_body(view, Vector2.ZERO, sx, bobw)
	_ol = false
	draw_set_transform(Vector2.ZERO)
	if dead <= 0:
		if wound > 0:
			_wounds(lo)
		_fx_over(lo)
	_stun_hp(lo)

func _stun_hp(lo: float) -> void:
	var top := -34.0 + lo
	if scorp:
		top = -18.0 + lo
	if stun > 0 and dead <= 0 and not (fx.has("stun") or fx.has("freeze") or fx.has("seal")):
		for i in 3:
			var a := t * 5.0 + i * TAU / 3.0
			var p := Vector2(cos(a) * 7.0, top + 2 + sin(a) * 2.5)
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), Color(1.0, 0.9, 0.3))
	if mark > 0 and dead <= 0:
		# 梅花印: one pink blossom for each mark
		for i in mark:
			var c := Vector2((i - (mark - 1) * 0.5) * 6.0, top - 8.0 + sin(_ft * 4.0 + i) * 0.6)
			for j in 5:
				draw_circle(c + Vector2.UP.rotated(j * TAU / 5.0 + _ft * 0.8) * 1.5, 1.1, Color(1.0, 0.6, 0.85))
			draw_circle(c, 0.8, Color(1.0, 0.95, 0.7))
	if hp >= 0 and dead <= 0:
		var w := 18.0 / scale.x
		var y := top - 3.0
		draw_rect(Rect2(-w / 2 - 1, y - 1, w + 2, 3.0 / scale.x + 1), Color(0.1, 0.06, 0.09, 0.9))
		draw_rect(Rect2(-w / 2, y, w * clampf(hp, 0, 1), 2.0 / scale.x), hpc)
		if sg > 0.01:
			var y2 := y + 3.4 / scale.x
			draw_rect(Rect2(-w / 2 - 1, y2 - 0.5, w + 2, 1.6 / scale.x + 1), Color(0.1, 0.06, 0.09, 0.9))
			var gc := Color(1.0, 0.86, 0.3) if not daze else Color(1.0, 1.0, 0.75 + 0.25 * sin(_ft * 18.0))
			draw_rect(Rect2(-w / 2, y2, w * clampf(sg, 0, 1), 1.2 / scale.x), gc)
		# one pip per status, in its colour, beside the bar
		var i := 0
		for k in fx.keys():
			if not FXC.has(k):
				continue
			var q := Vector2(w / 2 + 2.6 / scale.x + i * 3.2 / scale.x, y + 0.6 / scale.x)
			draw_circle(q, 1.6 / scale.x, Color(0.1, 0.06, 0.09, 0.9))
			draw_circle(q, 1.1 / scale.x, FXC[k])
			i += 1

# ---- 属性异常: what a status looks like on the body --------------------------------------
const FXC := {
	"freeze": Color(0.55, 0.9, 1.0), "seal": Color(1.0, 0.78, 0.29), "stun": Color(1.0, 0.88, 0.35),
	"burn": Color(1.0, 0.54, 0.18), "poison": Color(0.55, 1.0, 0.29), "bleed": Color(1.0, 0.29, 0.29),
	"chill": Color(0.66, 0.88, 1.0), "break": Color(0.94, 0.72, 0.56),
}

func _fx_tint() -> Color:
	if fx.is_empty() or dead > 0:
		return Color(0, 0, 0, 0)
	if fx.has("freeze"):
		return Color(0.62, 0.88, 1.0, 0.5)
	if fx.has("burn"):
		return Color(1.0, 0.45, 0.15, 0.12 + 0.08 * sin(_ft * 14.0))
	if fx.has("chill"):
		return Color(0.7, 0.9, 1.0, 0.14 * int(fx.chill.get("n", 1)))
	if fx.has("poison"):
		return Color(0.5, 0.95, 0.3, 0.18)
	if fx.has("seal"):
		return Color(1.0, 0.85, 0.4, 0.14)
	return Color(0, 0, 0, 0)

## the body's box: half width, top and bottom
func _box(lo: float) -> Array:
	if scorp:
		return [15.0, -16.0 + lo, 3.0 + lo]
	return [11.5, -33.0 + lo, 3.0 + lo]

func _h(i: int, salt := 0.0) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

## behind the body: frost and fire on the ground, the back half of the rings
func _fx_under(lo: float) -> void:
	if fx.is_empty() and not daze:
		return
	var b := _box(lo)
	var hw: float = b[0]
	if fx.has("freeze") or fx.has("chill"):
		draw_set_transform(Vector2(0, 1.5), 0, Vector2(1, 0.42))
		draw_circle(Vector2.ZERO, hw + 4.0, Color(0.85, 0.96, 1.0, 0.35))
		draw_arc(Vector2.ZERO, hw + 4.0, 0, TAU, 28, Color(1, 1, 1, 0.6), 1.0, true)
		draw_set_transform(Vector2.ZERO)
	if fx.has("burn"):
		for i in 3:
			_flame(Vector2((i - 1) * hw * 0.7, b[2] - 1.0), 8.0 + _h(i) * 3.5, i * 1.7)
	if fx.has("seal"):
		_rings(b, false)
	if fx.has("stun") or daze:
		_stars(b, false)

## in front of the body
## Cracks of light over a boss that has been worn down: a few dull ones, then more, and crimson.
func _wounds(lo: float) -> void:
	var b := _box(lo)
	var hw: float = b[0]
	var top: float = b[1]
	var high: float = b[2] - top
	var col := Color("ffb050") if wound == 1 else Color("ff3a2a")
	var glow := 0.65 + 0.3 * sin(t * (3.0 if wound == 1 else 6.0))
	for i in (3 if wound == 1 else 5):
		var p := Vector2((_h(i, 21) - 0.5) * hw * 0.85, top + high * (0.52 + 0.06 * (i % 5)))
		var pts := PackedVector2Array([p])
		var an := _h(i, 23) * TAU
		for j in 3:
			an += (_h(i * 3 + j, 24) - 0.5) * 1.5 + (0.7 if j % 2 else -0.7)
			p += Vector2(cos(an), sin(an)) * (1.1 + 0.9 * _h(i * 3 + j, 25))
			pts.append(p)
		draw_polyline(pts, Color(0.15, 0.03, 0.02, 0.6), 0.9)
		draw_polyline(pts, Color(col, glow), 0.5)

func _fx_over(lo: float) -> void:
	if fx.is_empty() and not daze:
		return
	var b := _box(lo)
	var hw: float = b[0]
	var top: float = b[1]
	var bot: float = b[2]
	var ft := _ft
	if fx.has("poison"):
		for i in 5:
			var u := fposmod(ft * 0.55 + _h(i), 1.0)
			var p := Vector2((_h(i, 1) - 0.5) * hw * 1.6 + sin(ft * 3.0 + i) * 1.5, bot - 4.0 - u * (bot - top + 6.0))
			var r := 1.1 + _h(i, 2) * 1.4
			var a := sin(u * PI)
			draw_circle(p, r + 0.5, Color(0.08, 0.25, 0.04, 0.7 * a))
			draw_circle(p, r, Color(0.55, 1.0, 0.3, 0.85 * a))
			draw_circle(p + Vector2(-r, -r) * 0.35, r * 0.35, Color(1, 1, 1, 0.8 * a))
	if fx.has("bleed"):
		var n := int(fx.bleed.get("n", 1))
		for i in 2 + n * 2:
			var u := fposmod(ft * 1.1 + _h(i, 3), 1.0)
			var p := Vector2((_h(i, 4) - 0.5) * hw * 1.4, top + 19.0 + _h(i, 5) * 6.0 + u * u * 13.0)
			var a := 1.0 - u
			draw_circle(p, 1.3, Color(0.75, 0.05, 0.08, a))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-1.25, 0), p + Vector2(0, -3.0), p + Vector2(1.25, 0)]), Color(0.75, 0.05, 0.08, a))
		draw_set_transform(Vector2(0, bot - 1.0), 0, Vector2(1, 0.4))
		draw_circle(Vector2(1.5, 0), 3.0 + n * 1.2, Color(0.55, 0.02, 0.05, 0.55))
		draw_set_transform(Vector2.ZERO)
	if fx.has("burn"):
		for i in 4:
			_flame(Vector2((_h(i, 6) - 0.5) * hw * 1.5, bot - 6.0 - _h(i, 7) * 14.0), 5.0 + _h(i, 8) * 3.0, i * 2.3 + 1.0)
		for i in 5:
			var u := fposmod(ft * 0.9 + _h(i, 9), 1.0)
			var p := Vector2((_h(i, 10) - 0.5) * hw * 1.6 + sin(ft * 5.0 + i) * 2.0, bot - 8.0 - u * (bot - top + 10.0))
			draw_circle(p, 0.8, Color(1.0, 0.75 - u * 0.4, 0.25, 1.0 - u))
	if fx.has("chill"):
		var n := int(fx.chill.get("n", 1))
		for i in 3 + n * 2:
			var u := fposmod(ft * 0.35 + _h(i, 11), 1.0)
			var p := Vector2((_h(i, 12) - 0.5) * hw * 2.2 + sin(ft * 2.0 + i * 1.3) * 2.0, top - 4.0 + u * (bot - top + 4.0))
			_flake(p, 1.6 + _h(i, 13), ft * 1.5 + i, Color(0.9, 0.98, 1.0, sin(u * PI)))
	if fx.has("break"):
		# a cracked shield by the shoulder, and bits of armour flaking off
		var c := Vector2(hw + 1.5, top + 9.0 + sin(ft * 3.0) * 0.8)
		var sh := PackedVector2Array([c + Vector2(-3.4, -3.6), c + Vector2(3.4, -3.6), c + Vector2(3.4, 0.4), c + Vector2(0, 4.2), c + Vector2(-3.4, 0.4)])
		var ol := PackedVector2Array()
		for v in sh:
			ol.append(c + (v - c) * 1.3)
		draw_colored_polygon(ol, OLC)
		draw_colored_polygon(sh, Color(0.82, 0.66, 0.5))
		draw_polyline(PackedVector2Array([c + Vector2(-0.6, -3.6), c + Vector2(0.8, -1.2), c + Vector2(-0.8, 0.6), c + Vector2(0.4, 3.2)]), OLC, 0.8, true)
		for i in 3:
			var u := fposmod(ft * 0.8 + _h(i, 14), 1.0)
			var p := Vector2((_h(i, 15) - 0.5) * hw * 1.6, top + 12.0 + u * 20.0)
			var s := 1.4
			var r := ft * 4.0 + i
			draw_colored_polygon(PackedVector2Array([p + Vector2(cos(r), sin(r)) * s, p + Vector2(cos(r + 2.2), sin(r + 2.2)) * s, p + Vector2(cos(r + 4.0), sin(r + 4.0)) * s * 0.7]), Color(0.72, 0.6, 0.5, 1.0 - u))
	if fx.has("seal"):
		_rings(b, true)
	if fx.has("freeze"):
		_ice(b)
	if fx.has("stun") or daze:
		_stars(b, true)
	if daze:
		# a pulsing ring at the feet: come and finish it
		var pr := 0.5 + 0.5 * sin(_ft * 9.0)
		draw_set_transform(Vector2(0, 1.5), 0, Vector2(1, 0.42))
		draw_arc(Vector2.ZERO, hw + 5.0 + pr * 2.0, 0, TAU, 28, Color(1.0, 0.9, 0.4, 0.5 + 0.4 * pr), 1.6, true)
		draw_set_transform(Vector2.ZERO)

## a block of ice round the whole body
func _ice(b: Array) -> void:
	var hw: float = b[0] + 1.5
	var top: float = b[1] - 3.0
	var bot: float = b[2] + 1.0
	var r := Rect2(-hw, top, hw * 2.0, bot - top)
	var body := _rr(r, 2.5)
	draw_colored_polygon(_rr(r.grow(1.1), 3.4), Color(0.12, 0.3, 0.45, 0.85))
	draw_colored_polygon(body, Color(0.72, 0.93, 1.0, 0.42))
	# the lit top face and a darker right side give it depth
	draw_colored_polygon(PackedVector2Array([Vector2(-hw, top + 2), Vector2(-hw + 3, top - 2.2), Vector2(hw + 2.5, top - 2.2), Vector2(hw, top + 2)]), Color(0.9, 0.98, 1.0, 0.7))
	draw_colored_polygon(PackedVector2Array([Vector2(hw, top + 2), Vector2(hw + 2.5, top - 2.2), Vector2(hw + 2.5, bot - 3.0), Vector2(hw, bot)]), Color(0.45, 0.75, 0.92, 0.6))
	# glints and cracks
	draw_colored_polygon(PackedVector2Array([Vector2(-hw + 2, top + 4), Vector2(-hw + 5, top + 4), Vector2(-hw + 2, top + 16)]), Color(1, 1, 1, 0.55))
	draw_line(Vector2(-hw + 3.5, top + 19), Vector2(-hw + 3.5, top + 23), Color(1, 1, 1, 0.5), 1.0)
	draw_polyline(PackedVector2Array([Vector2(hw - 3, top + 3), Vector2(hw - 6, top + 9), Vector2(hw - 3.5, top + 13), Vector2(hw - 7, top + 19)]), Color(1, 1, 1, 0.55), 0.6, true)
	# spikes of ice at the foot
	for i in 4:
		var x := -hw + 2.0 + i * (hw * 2.0 - 4.0) / 3.0
		var h := 4.0 + _h(i, 16) * 4.0
		var p := PackedVector2Array([Vector2(x - 2.2, bot), Vector2(x + _h(i, 17) * 2.0 - 1.0, bot - h), Vector2(x + 2.2, bot)])
		draw_colored_polygon(p, Color(0.85, 0.97, 1.0, 0.8))
		draw_polyline(PackedVector2Array([p[0], p[1], p[2]]), Color(0.12, 0.3, 0.45, 0.85), 0.6, true)
	# a sparkle that wanders over the ice
	var sp := Vector2((_h(int(_ft * 1.5), 18) - 0.5) * hw * 1.6, top + 4.0 + _h(int(_ft * 1.5), 19) * (bot - top - 8.0))
	var tw := sin(fposmod(_ft * 1.5, 1.0) * PI)
	draw_line(sp + Vector2(-2.5 * tw, 0), sp + Vector2(2.5 * tw, 0), Color(1, 1, 1, tw), 0.7)
	draw_line(sp + Vector2(0, -2.5 * tw), sp + Vector2(0, 2.5 * tw), Color(1, 1, 1, tw), 0.7)

## five-point stars circling the head; the far ones drawn behind
func _stars(b: Array, front: bool) -> void:
	var y: float = b[1] + 3.0
	var rx: float = b[0] * 0.9 + 3.0
	if not front:
		draw_set_transform(Vector2(0, y), 0, Vector2(1, 0.32))
		draw_arc(Vector2.ZERO, rx, 0, TAU, 28, Color(1.0, 0.92, 0.5, 0.45), 1.6, true)
		draw_set_transform(Vector2.ZERO)
	for i in 4:
		var a := _ft * 4.5 + i * TAU / 4.0
		var dep := sin(a)   # > 0: in front
		if (dep > 0) != front:
			continue
		var p := Vector2(cos(a) * rx, y + dep * rx * 0.32)
		var s := (3.6 if i % 2 == 0 else 2.9) * (1.0 + dep * 0.2)
		_star(p, s, _ft * 7.0 + i, Color(1.0, 0.88, 0.3, 1.0 if front else 0.75))

func _star(p: Vector2, s: float, rot: float, c: Color) -> void:
	var pts := PackedVector2Array()
	var ol := PackedVector2Array()
	for k in 10:
		var r := s if k % 2 == 0 else s * 0.45
		var a := rot + k * TAU / 10.0 - PI / 2
		pts.append(p + Vector2(cos(a), sin(a)) * r)
		ol.append(p + Vector2(cos(a), sin(a)) * (r + 0.9))
	draw_colored_polygon(ol, Color(0.35, 0.2, 0.02, c.a))
	draw_colored_polygon(pts, c)
	draw_circle(p + Vector2(-s, -s) * 0.15, s * 0.22, Color(1, 1, 0.9, c.a))

## two gold rings round the body that turn against each other
func _rings(b: Array, front: bool) -> void:
	var hw: float = b[0] + 3.0
	for j in 2:
		var y: float = lerpf(b[1], b[2], 0.38 + j * 0.3)
		var sp := 2.2 * (1.0 if j == 0 else -1.0)
		draw_set_transform(Vector2(0, y), 0, Vector2(1, 0.3))
		for k in 6:
			var a0 := _ft * sp + k * TAU / 6.0
			var mid := fposmod(a0 + 0.35, TAU)
			if (mid < PI) != front:   # y down: 0..PI is the near half
				continue
			draw_arc(Vector2.ZERO, hw, a0, a0 + 0.7, 6, Color(0.35, 0.2, 0.02, 0.9), 3.2, true)
			draw_arc(Vector2.ZERO, hw, a0, a0 + 0.7, 6, Color(1.0, 0.8, 0.3), 1.8, true)
		draw_set_transform(Vector2.ZERO)
	if front:
		for i in 3:
			var u := fposmod(_ft * 0.7 + _h(i, 20), 1.0)
			draw_circle(Vector2((_h(i, 21) - 0.5) * hw * 2.0, b[2] - u * (b[2] - b[1])), 0.8, Color(1.0, 0.9, 0.5, sin(u * PI)))

func _flame(p: Vector2, h: float, seed: float) -> void:
	var f := 0.8 + 0.25 * sin(_ft * 13.0 + seed * 3.0)
	var w := h * 0.42
	var tip := p + Vector2(sin(_ft * 9.0 + seed) * w * 0.6, -h * f)
	var outer := PackedVector2Array([p + Vector2(-w, 0), p + Vector2(-w * 0.8, -h * 0.4), tip, p + Vector2(w * 0.8, -h * 0.4), p + Vector2(w, 0), p + Vector2(0, w * 0.5)])
	draw_colored_polygon(outer, Color(1.0, 0.42, 0.1, 0.85))
	var inner := PackedVector2Array([p + Vector2(-w * 0.5, 0), p.lerp(tip, 0.55) + Vector2(-w * 0.1, 0), p + Vector2(w * 0.5, 0), p + Vector2(0, w * 0.3)])
	draw_colored_polygon(inner, Color(1.0, 0.88, 0.35, 0.95))

func _flake(p: Vector2, s: float, rot: float, c: Color) -> void:
	for k in 3:
		var a := rot + k * PI / 3.0
		var d := Vector2(cos(a), sin(a)) * s
		draw_line(p - d, p + d, c, 0.6)

# ---- the human body ---------------------------------------------------------------
## How the whole body sits in a move, as smooth functions of how far the move
## has run: a stance, a wind-up, the strike, a hold and the recovery.
##   ln lean (+ forward), cr crouch, sy stretch, st stance width, lg lunge,
##   hp / fp where the weapon hand and the free hand go, measured from the chest,
##   two both hands on the weapon, kick a leg thrown out, hd the head dipping.
func _pose(wang: float, hs: float) -> Dictionary:
	var q := {"ln": 0.0, "cr": 0.0, "sy": 1.0, "st": 0.0, "lg": 0.0, "kick": 0.0, "hd": 0.0, "two": false}
	if not _posed:
		return q
	var F := Vector2(sin(face), cos(face))
	var N := Vector2(-F.y, F.x) * hs
	var W := Vector2(cos(wang), sin(wang) * 0.85)
	if act == null:
		if daze:
			q.ln = sin(t * 3.2) * 2.4; q.cr = 1.6; q.hd = 1.2
		elif stun > 0:
			q.ln = sin(t * 7.0) * 1.1; q.cr = 0.8
		elif flash > 0 and G.S.get("flashes", true):
			q.ln = -2.8; q.cr = 0.7          # struck: thrown back on the heels
		elif mv > 0.05:
			q.ln = 1.7 * minf(1.0, mv)
		return q
	if act.ty == "clip" and _cf.size() >= 22:
		return _clip_pose(q, wang, hs)
	var bs := _bow_state()
	if bs[2] > 0.0:
		# the bow arm straight out along the aim, the string hand drawn back to the far shoulder
		var A := _bow_dir()
		var up: float = bs[2]
		var pl: float = bs[0]
		var loosed: bool = not bs[1]
		q.st = 1.5 * up; q.cr = 0.7 * up
		q.ln = (-1.5 * pl if not loosed else 1.2 * up) * (0.4 if act.get("sky", false) else 1.0)
		q.hp = (A * 6.5 + Vector2(0, -0.5)) * up + Vector2(5.0 * hs, 4.0) * (1.0 - up)
		q.fp = (A * ((3.3 - 5.5 * pl) if not loosed else -2.4) + Vector2(0, -0.5)) * up + Vector2(-5.0 * hs, 4.0) * (1.0 - up)
		return q
	var p: float = act.p
	var dir: float = act.get("dir", 1.0)
	match act.ty:
		"wind":
			var k := _ease(p * 1.6)
			q.ln = -2.4 * k; q.cr = 1.9 * k; q.st = 1.5 * k
			q.hp = W * 5.2
			q.fp = F * 4.5 + Vector2(0, -1)
		"slash":
			if p < 0.18:
				var a := p / 0.18
				q.ln = -2.3 * a; q.cr = 1.6 * a; q.st = 1.6 * a
				q.hp = W * 5.0
				q.fp = F * 4.5 * a + Vector2(0, 3.0 * (1.0 - a))
			elif p < 0.68:
				var k2 := _ease((p - 0.18) / 0.5)
				q.ln = lerpf(-2.3, 3.6, k2); q.cr = lerpf(1.6, 2.5, k2); q.lg = 3.2 * k2; q.st = 1.6
				q.hp = W * (5.0 + 1.6 * sin(k2 * PI))
				q.fp = (F * 4.5).rotated(-dir * 2.5 * k2) + Vector2(0, 1.5 * k2)
			else:
				var r := 1.0 - _ease((p - 0.68) / 0.32)
				q.ln = 3.6 * r; q.cr = 2.5 * r; q.lg = 3.2 * r; q.st = 1.6 * r
				q.hp = W * 5.0
				q.fp = (F * 4.5).rotated(-dir * 2.5) * r + Vector2(0, 1.5 + 2.0 * (1.0 - r))
		"thrust":
			var hf := 0.0
			if p < 0.22:
				var a2 := _ease(p / 0.22)
				q.ln = -2.7 * a2; q.cr = 1.3 * a2; q.lg = -1.6 * a2; q.st = 1.2 * a2
				hf = lerpf(2.0, -3.0, a2)
			elif p < 0.42:
				var k3 := _ease((p - 0.22) / 0.2)
				q.ln = lerpf(-2.7, 4.4, k3); q.lg = lerpf(-1.6, 5.0, k3); q.cr = lerpf(1.3, 2.2, k3); q.st = 1.2
				hf = lerpf(-3.0, 8.0, k3)
			else:
				var r2 := 1.0 - _ease((p - 0.6) / 0.4)
				q.ln = 4.4 * r2; q.lg = 5.0 * r2; q.cr = 2.2 * r2; q.st = 1.2 * r2
				hf = lerpf(2.5, 8.0, r2)
			q.hp = F * hf + Vector2(0, 1.0)
			q.fp = F * (-hf * 0.55) + N * -2.0 + Vector2(0, 1.5)
		"heavy":
			q.two = true
			if p < 0.3:
				var a3 := _ease(p / 0.3)
				q.sy = 1.0 + 0.09 * a3; q.ln = -2.3 * a3; q.cr = -1.0 * a3
			elif p < 0.65:
				var k4 := _ease((p - 0.3) / 0.35)
				q.sy = lerpf(1.09, 0.86, k4); q.ln = lerpf(-2.3, 4.0, k4); q.cr = lerpf(-1.0, 3.3, k4); q.st = 2.2 * k4; q.lg = 2.4 * k4
			else:
				var r3 := 1.0 - _ease((p - 0.65) / 0.35)
				q.sy = lerpf(1.0, 0.86, r3); q.ln = 4.0 * r3; q.cr = 3.3 * r3; q.st = 2.2 * r3; q.lg = 2.4 * r3
			q.hp = W * 5.6 + Vector2(0, -1.5)
		"spin":
			q.cr = 1.6; q.st = 2.0; q.ln = 1.4
			q.hp = W * 6.4
			q.fp = -W * 5.0
		"palm":
			var hf2 := 0.0
			if p < 0.3:
				var a4 := _ease(p / 0.3)
				q.cr = 2.3 * a4; q.st = 2.0 * a4; q.ln = -1.7 * a4
				hf2 = -1.5 * a4
			elif p < 0.55:
				var k5 := _ease((p - 0.3) / 0.25)
				q.cr = 2.3; q.st = 2.0; q.ln = lerpf(-1.7, 4.0, k5); q.lg = 3.6 * k5
				hf2 = lerpf(-1.5, 8.6, k5)
			else:
				var r4 := 1.0 - _ease((p - 0.8) / 0.2)
				q.cr = 2.3 * r4; q.st = 2.0 * r4; q.ln = 4.0 * r4; q.lg = 3.6 * r4
				hf2 = 8.6 * r4
			q.hp = F * hf2 + N * 1.6 + Vector2(0, 1.5 - 2.5 * clampf(hf2 / 8.6, 0, 1))
			q.fp = F * hf2 - N * 1.6 + Vector2(0, 1.5 - 2.5 * clampf(hf2 / 8.6, 0, 1))
		"cast":
			var up := _ease(p / 0.3) * (1.0 - _ease((p - 0.8) / 0.2))
			q.sy = 1.0 + 0.05 * up; q.st = 1.6 * up; q.cr = -0.5 * up
			q.hp = N * 5.0 + Vector2(0, lerpf(4.0, -11.5, up))
			q.fp = -N * 5.0 + Vector2(0, lerpf(4.0, -11.5, up))
		"cloud":
			# 云手: the hands turn a slow wheel in front of the chest, weight shifting under them
			var th := p * TAU * 1.5
			q.cr = 2.3; q.st = 2.3; q.ln = sin(th) * 1.5
			q.hp = F * 4.0 + N * sin(th) * 4.6 + Vector2(0, cos(th) * 3.2)
			q.fp = F * 4.0 - N * sin(th) * 4.6 + Vector2(0, -cos(th) * 3.2)
		"punch":
			var k6 := 0.0
			if p < 0.25:
				k6 = -0.3 * _ease(p / 0.25)
			elif p < 0.5:
				k6 = lerpf(-0.3, 1.0, _ease((p - 0.25) / 0.25))
			else:
				k6 = 1.0 - _ease((p - 0.7) / 0.3)
			var kk := maxf(0.0, k6)
			q.ln = 3.2 * k6; q.lg = 2.6 * kk; q.cr = 1.9; q.st = 1.8
			var jab := F * lerpf(0.0, 8.6, kk) + F * (k6 - kk) * 6.0 + Vector2(0, -0.5)
			var hip := -F * 2.2 + Vector2(0, 2.6)
			q.hp = (jab if dir < 0 else hip) + N * 1.5
			q.fp = (hip if dir < 0 else jab) - N * 1.5
		"point":
			var k7 := _ease((p - 0.25) / 0.22) * (1.0 - _ease((p - 0.8) / 0.2))
			q.ln = 1.6 * k7; q.st = 1.0; q.cr = 0.5; q.lg = 1.5 * k7
			q.hp = -F * 3.0 + Vector2(0, 3.0)                 # the sword hand rests behind the back
			q.fp = F * lerpf(1.0, 9.0, k7) + Vector2(0, -1.0 * k7)
		"throw":
			var k8 := _ease((p - 0.32) / 0.2)
			var r5 := 1.0 - _ease((p - 0.75) / 0.25)
			q.ln = lerpf(-1.2, 2.8, k8) * r5; q.lg = 1.6 * k8 * r5; q.cr = 1.2; q.st = 1.4
			q.hp = (F * lerpf(1.0, 6.5, k8) + N * lerpf(-2.2, 5.5, k8)) * r5 + Vector2(0, 2.5 * (1.0 - r5))
			q.fp = (F * lerpf(1.0, 6.5, k8) - N * lerpf(-2.2, 5.5, k8)) * r5 + Vector2(0, 2.5 * (1.0 - r5))
		"pray":
			var k9 := _ease(p / 0.25) * (1.0 - _ease((p - 0.85) / 0.15))
			q.sy = 1.0 + 0.03 * k9; q.cr = 0.4 * k9; q.hd = 0.8 * k9
			q.hp = (F * 2.2 + N * 0.5 + Vector2(0, -2.5)) * k9 + (N * 5.0 + Vector2(0, 4.0)) * (1.0 - k9)
			q.fp = (F * 2.2 - N * 0.5 + Vector2(0, -2.5)) * k9 + (-N * 5.0 + Vector2(0, 4.0)) * (1.0 - k9)
		"smash":
			# 裂石: a fist drawn high in the leap, then driven into the ground
			if p < 0.5:
				var a5 := _ease(p / 0.4)
				q.sy = 1.0 + 0.08 * a5; q.ln = -1.6 * a5
				q.fp = Vector2(0, lerpf(3.0, -13.0, a5)) + N * -2.0
			else:
				var k10 := _ease((p - 0.5) / 0.12)
				var r6 := 1.0 - _ease((p - 0.8) / 0.2)
				q.sy = lerpf(1.08, 0.84, k10) + 0.16 * (1.0 - r6); q.ln = lerpf(-1.6, 4.2, k10) * r6; q.cr = 4.0 * k10 * r6; q.st = 2.4 * k10 * r6
				q.fp = (F * 4.5 + Vector2(0, lerpf(-13.0, 9.0, k10))) * r6 + Vector2(0, 3.0 * (1.0 - r6))
			q.hp = -F * 2.5 + Vector2(0, 2.5)
		"brace":
			# 马步: sink, fists at the hips, then the arms burst outward
			var s1 := _ease(p / 0.3)
			var out := _ease((p - 0.45) / 0.12) * (1.0 - _ease((p - 0.85) / 0.15))
			q.cr = 2.8 * s1 * (1.0 - _ease((p - 0.85) / 0.15)); q.st = 3.0 * s1; q.sy = 1.0 - 0.05 * s1 + 0.08 * out
			q.hp = N * lerpf(4.5, 8.0, out) + Vector2(0, lerpf(3.5, -3.0, out))
			q.fp = -N * lerpf(4.5, 8.0, out) + Vector2(0, lerpf(3.5, -3.0, out))
		"kick":
			q.kick = 1.0; q.cr = -1.4; q.ln = -1.8
			q.hp = N * 6.0 + Vector2(0, -1.0)
			q.fp = -N * 6.0 + Vector2(0, -1.0)
		"back":
			# a feigned retreat: bent low, looking over the shoulder
			q.ln = -2.6; q.cr = 2.0; q.st = 1.4
			q.hp = -F * 4.0 + Vector2(0, 2.0)
			q.fp = F * 2.0 + Vector2(0, 2.0)
	return q

## The body in a baked clip frame: hands from the shoulders, lean, crouch and feet.
func _clip_pose(q: Dictionary, wang: float, hs: float) -> Dictionary:
	var f := _cf
	var view := _dir()
	var sx := 1.0 if sin(face) >= 0 else -1.0
	var side := view == 2
	# where the shoulders sit on the drawing, measured from the chest
	var hsd := hs if not side else 0.0
	var sh_w := Vector2(4.6 * hsd, -3.0) if not side else Vector2(0.0, -3.0)
	var sh_f := Vector2(-4.6 * hsd, -3.0) if not side else Vector2(-1.0 * sx, -3.0)
	# the big head fills the space above the shoulders, so hands rise less than they reach
	var aw := _pj(f[0], f[1], f[2] * (0.6 if f[2] > 0.0 else 0.85)) * KA
	var af := _pj(f[3], f[4], f[5] * (0.6 if f[5] > 0.0 else 0.85)) * KA
	var hp := sh_w + aw.limit_length(8.2)
	var fp := sh_f + af.limit_length(8.2)
	if str(o.get("wep", "")) in ["spear", "glaive", "staff", "big"]:
		# the other hand stays on the shaft
		var d := Vector2(cos(wang), sin(wang))
		fp = hp - d * 4.2
	# back to the guard as the move ends
	var r := _rw
	var hp0 := Vector2(6.0 * hs, 4.0) if not side else Vector2(2.0 * sx, 3.0)
	var fp0 := Vector2(-6.0 * hs, 4.0) if not side else Vector2(-2.0 * sx, 3.5)
	q.hp = hp.lerp(hp0, r)
	q.fp = fp.lerp(fp0, r)
	var k := 1.0 - r
	q.ln = clampf(f[9] * 11.0, -3.0, 3.5) * k
	var pel := f[21]
	q.cr = clampf((0.86 - pel) * 11.0, -1.2, 4.2) * k
	# the feet: how far apart sideways, and which is forward (+ the weapon hand's foot)
	var sep := absf(f[13] - f[16])
	q.st = clampf((sep - 0.45) * 6.0, -0.6, 3.0) * k
	q.lg = clampf((f[12] - f[15]) * 6.0, -4.0, 5.5) * k
	if maxf(f[14], f[17]) > 0.32 and r < 0.5:
		q.kick = 1.0
	return q

## an arm or leg in two parts: it bends at the middle when the end is drawn in
func _limb(a: Vector2, h: Vector2, seg: float, w: float, c: Color, flip := 1.0) -> Vector2:
	var d := h - a
	var l := d.length()
	var mid := (a + h) * 0.5
	if l > 0.01 and l < seg * 2.0 - 0.05:
		var n := Vector2(-d.y, d.x) / l
		if n.y < -0.05 or (absf(n.y) <= 0.05 and n.x * a.x < 0):
			n = -n
		mid += n * flip * sqrt(seg * seg - l * l * 0.25)
	_l(a, mid, w, c)
	_l(mid, h, w, c)
	return mid

func _wlen() -> float:
	match str(o.get("wep", "")):
		"sword": return 14.0 * float(o.get("wlen", 1.0))
		"twin": return 11.0
		"blade": return 13.0
		"big": return 24.0
		"spear": return 27.0
		"glaive": return 25.0
		"staff": return 15.0
		"club", "hammer": return 12.0
	return 0.0

## the pale crescent a fast blade leaves, or the lines along a thrust
func _smear(h: Vector2, ext: float) -> void:
	if _ol or _sm.is_empty():
		return
	var R := _wlen() * ext
	if R <= 0:
		return
	var col := K(o.get("blade", 0xdfe6ee)).lightened(0.5)
	var s: float = _sm[2]
	if s < 0:
		var d := Vector2(sin(face), cos(face))
		var n := Vector2(-d.y, d.x)
		for i in [-1.0, 0.0, 1.0]:
			var a0: Vector2 = h + d * R * (0.1 + 0.15 * absf(i)) + n * i * 2.2
			draw_line(a0 - d * R * 0.9 * -s, a0 + d * R * 0.55, Color(col, 0.5 * -s), 1.0)
		return
	var a1: float = _sm[0]
	var a2: float = _sm[1]
	var n2 := 7
	for i in n2:
		var u0 := float(i) / n2
		var u1 := float(i + 1) / n2
		var b0 := lerpf(a1, a2, u0)
		var b1 := lerpf(a1, a2, u1)
		var al := s * u1 * u1 * 0.6
		cpoly(PackedVector2Array([h + Vector2(cos(b0), sin(b0)) * R * 0.5, h + Vector2(cos(b0), sin(b0)) * R * 1.03,
			h + Vector2(cos(b1), sin(b1)) * R * 1.03, h + Vector2(cos(b1), sin(b1)) * R * 0.5]), Color(col, al))

## Each plate is carried on the back of the hand. Reserve enough space
## beside the head to keep both sets of blades readable when facing north.
func _talon_guard(q: Dictionary, view: int, sx: float, hs: float) -> void:
	var lead := Vector2(5.8 * hs, 0.5)
	var rear := Vector2(-6.1 * hs, -1.1)
	if view == 2:
		lead = Vector2(4.0 * sx, 1.8)
		rear = Vector2(6.6 * sx, -2.3)
	elif view == 1:
		lead.x *= 1.17
		rear.x *= 1.17
	var blend := 0.0
	if act and _posed:
		blend = smoothstep(0.0, 0.22, act.p) * (1.0 - smoothstep(0.75, 1.0, act.p))
	var front: Vector2 = q.get("hp", lead)
	var back: Vector2 = q.get("fp", rear)
	if act and act.ty == "clip":
		# Keep both wrists legible in projection, especially on the double rake.
		var hit := smoothstep(0.0, 1.0, 1.0 - absf(act.p - act.hp) / 0.28)
		if view == 2:
			var link := 0.5 * (front.y + back.y)
			front.y = maxf(front.y, link + 2.35)
			back.y = minf(back.y, link - 2.35)
			front.x = sx * maxf(2.6, front.x * sx)
			back.x = sx * maxf(3.7, back.x * sx)
			if act.c == "Melee_Combo":
				front = front.lerp(Vector2(sx * 8.8, 1.0), hit)
				back = back.lerp(Vector2(sx * 8.1, -4.0), hit)
			elif act.c == "Melee_Uppercut":
				back = back.lerp(Vector2(sx * 6.0, -6.3), hit)
		elif view == 1:
			front.x = maxf(6.4, front.x)
			back.x = minf(-6.4, back.x)
	q.hp = lead.lerp(front, blend)
	q.fp = rear.lerp(back, blend)

func claw_direction(side: float, view: int) -> Vector2:
	var f := Vector2(sin(face), cos(face))
	var turn := side * (signf(f.x) * 0.18 if view == 2 else 0.34)
	if act and act.ty == "clip":
		turn += 0.30 * sin((act.p - act.hp) * 5.5) * sin(PI * act.p)
	return f.rotated(turn)

func _talon(h: Vector2, side: float, view: int) -> void:
	var d := claw_direction(side, view)
	var n := d.orthogonal()
	var guard := K(o.get("guard", 0x503224))
	var metal := K(o.get("blade", 0xd6e5ee))
	var gold := K(0xe3ad56)
	var sweep := 0.0
	if act and act.ty == "clip":
		sweep = 1.0 - smoothstep(0.0, 0.18, absf(act.p - act.hp))
	_l(h - n * 1.6, h + n * 1.6, 2.7, guard)
	_l(h + d - n * 1.9, h + d + n * 1.9, 0.8, gold)
	for i in [-1, 0, 1]:
		var base: Vector2 = h + d * 1.4 + n * i * 1.5
		var tip: Vector2 = base + d * (6.6 - absf(i) * 0.9) + n * i * 0.48
		if not _ol and sweep > 0.0:
			var tail: Vector2 = tip - (d * 4.3 + n * side * 4.0) * sweep
			draw_line(tail, tip, Color(metal.lightened(0.4), sweep * 0.55), 0.72, true)
		_l(base, tip, 0.9, metal)
		if not _ol:
			draw_line(base - n * 0.24, tip, Color(1, 0.98, 0.91, 0.92), 0.38, true)
			_c(base, 0.48, gold)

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
	var wp := _wpose(view, sx)
	var hand_side := -1.0 if view == 0 else 1.0
	if view == 2:
		hand_side = sx
	var q := _pose(wp[0], hand_side)
	var claws: bool = o.get("wep") == "talon"
	if claws:
		_talon_guard(q, view, sx, hand_side)
	var b: float = y0 + bobw + q.cr
	var F := Vector2(sin(face), cos(face))
	var chest := Vector2(0.5 * sx if view == 2 else 0.0, b - 10.5)
	var la := sin(ph) * 1.6 if mv > 0.05 else 0.0
	var hand := Vector2(6.0 * hand_side, b - 6.5 + (la * 0.7 if act == null else 0.0))
	if view == 2:
		hand = Vector2(2.5 * sx - (la * 0.9 * sx if act == null else 0.0), b - 7.5)
	if q.has("hp"):
		hand = chest + q.hp
	# the upper body leans and stretches about the hem, so the feet stay planted
	var hem: float = b - 4.0
	var shx: float = q.ln * F.x / 11.0
	var syy: float = q.sy * (1.0 - q.ln * F.y * 0.012)
	var lean := Transform2D(Vector2(1, 0), Vector2(-shx, syy), Vector2(_base.x + shx * hem, _base.y + hem * (1.0 - syy)))
	if _posed:
		draw_set_transform_matrix(lean)
	var slung: bool = o.get("slung", false) and act == null and o.get("wep") == "bow"
	var wh := hand
	if slung:
		wh = Vector2(0.8 * hand_side, b - 11.0)
	# the weapon behind the body
	if wp[2] and not claws:
		_weapon(wh, wp[0], wp[1], hand_side, view)
	# long hair behind (front view)
	if o.get("long", false) and hairv != null and view == 0:
		_r(-6.6, b - 21, 13.2, 10, hair)
	if _posed:
		draw_set_transform(_base, 0, Vector2.ONE)
	# legs: hip to knee to foot, so they can bend, stride and kick
	var hipy: float = b - 5.5
	var gy := y0 - 2.0
	var lgv := Vector2(F.x * q.lg * 1.3, F.y * q.lg * 0.45)
	var feet := []
	if view == 2:
		var step := la * 1.3
		feet = [[Vector2(-0.6 * sx, hipy), Vector2(-1.2 * sx - (q.st + q.lg * 0.6) * sx - step * sx, gy - maxf(0.0, -cos(ph)) * 1.4 * (1.0 if mv > 0.05 else 0.0))],
			[Vector2(0.6 * sx, hipy), Vector2(0.8 * sx + (q.st + q.lg) * sx + step * sx, gy - maxf(0.0, cos(ph)) * 1.4 * (1.0 if mv > 0.05 else 0.0))]]
	else:
		var fl := Vector2(-2.25 - q.st, gy - maxf(0, la))
		var fr := Vector2(2.25 + q.st, gy - maxf(0, -la))
		if hand_side < 0:
			fl += lgv; fr -= lgv * 0.6
		else:
			fr += lgv; fl -= lgv * 0.6
		feet = [[Vector2(-2.25, hipy), fl], [Vector2(2.25, hipy), fr]]
	if q.kick > 0:
		# the leading leg thrown straight out
		var ki := 1 if (view == 2 or hand_side > 0) else 0
		feet[ki][1] = feet[ki][0] + Vector2(F.x, F.y * 0.6).normalized() * 9.5 + Vector2(0, -4.5)
	for lg in feet:
		var ft: Vector2 = lg[1]
		_limb(lg[0], ft, 2.9, 2.5, pants, -1.0 if view == 2 and sx < 0 else 1.0)
		_r(ft.x - 1.4, ft.y, 3.0 if view == 2 else 2.6, 2, boot)
		if not _ol and view != 2:
			draw_line(Vector2(ft.x - 0.6, ft.y + 0.4), Vector2(ft.x + 0.4, ft.y + 0.4), boot.lightened(0.35), 0.5)
	if _posed:
		draw_set_transform_matrix(lean)
	# robe and skirt
	# shoulders: narrower for a woman, broader for a monk's build
	var tw: float = (4.5 if view != 2 else 3.8) * float(o.get("wide", 0.86 if o.get("female", false) else 1.0))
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
		var flutter := sin(t * 3.0 + ph) * 0.36 + mv * sin(ph) * 0.7
		var hem_pts := PackedVector2Array([Vector2(-bw, b - 4.7 + flutter), Vector2(0, b - 4.3), Vector2(bw, b - 4.7 - flutter)])
		draw_polyline(hem_pts, trim, 1.0, true)
		if not bare:
			draw_polyline(hem_pts * Transform2D(0, Vector2(0, 1.2)), Color(trim, 0.78), 0.45, true)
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
		if acc != null and view != 1:
			var pin := Vector2(1.8 * (sx if view == 2 else 1.0), b - 9.4)
			var jewel := pin + Vector2(sin(t * 4.5) * 0.35 + sin(ph) * mv, 1.7)
			draw_line(pin, jewel, K(0x764628), 0.65)
			_c(pin, 0.8, K(0xffcb72))
			_c(jewel, 1.05, K(0x27796d))
			_c(jewel - Vector2(0.18, 0.24), 0.62, K(0x9df7c9))
	# arms
	var armc := skin if arm_skin else robe
	var fh := Vector2(-6.0 * hand_side, b - 6.5 - (la * 0.7 if act == null else 0.0))  # the free hand
	if view == 2:
		fh = Vector2(-1.5 * sx + sin(ph) * 1.5 * sx, b - 7.0)
	if q.has("fp"):
		fh = chest + q.fp
	if q.two:
		fh = hand - Vector2(cos(wp[0]), sin(wp[0])) * 2.4
	var busy_arm: bool = q.has("fp") or q.two
	if view == 2 and busy_arm:
		# side on, the far arm shows when it has work to do
		_limb(Vector2(-0.5 * sx, b - 13.5), fh, 3.8, 2.4, armc.darkened(0.12))
		_sc(fh, 1.5, skin, 0.0)
	if view != 2:
		var e1 := _limb(Vector2(4.6 * hand_side, b - 13.5), hand, 3.8, 2.6, armc)
		var e2 := _limb(Vector2(-4.6 * hand_side, b - 13.5), fh, 3.8, 2.6, armc)
		if not _ol:
			for pr in [[e1, hand], [e2, fh]]:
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
		# Two lengths of silk with a phase lag at the free ends.
		var start := Vector2(2, b - 15)
		var sway := sin(t * 4.5) + sin(ph) * mv
		var tail := Vector2(-sin(face), -cos(face) * 0.64) * (4.4 + mv * 3.2)
		var mid := start + tail * 0.62 + Vector2(1.8, 1.4 + sway)
		var tip := start + tail + Vector2(3.7 + sin(t * 4.5 - 0.8), 4.8 + sway * 1.9 - mv * 3.4)
		cpoly(PackedVector2Array([start, mid, tip, mid + Vector2(0, 1.9), start + Vector2(0, 1.4)]), scf)
		draw_line(start, mid, scf.lightened(0.24), 0.65)
		draw_line(mid, tip, scf.lightened(0.24), 0.55)
	# head
	_head(view, sx, b + q.hd, hair, hairv, skin, hat)
	if view == 2:
		var e3 := _limb(Vector2(0.5 * sx, b - 13.5), hand, 3.8, 2.6, armc)
		if not _ol:
			draw_line(e3 + Vector2(0.7, 0.3), hand + Vector2(0.7, -0.5), armc.darkened(0.22), 0.9)
		_sc(hand, 1.6, skin, 0.0)
	if claws:
		_talon(fh, -1.0, view)
		_talon(hand, 1.0, view)
		return
	if not wp[2]:
		_weapon(wh, wp[0], wp[1], hand_side, view)
	_smear(hand, wp[1])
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
				for i in range(-4, 5):
					var rib := hc + Vector2(i * 2.0, -3.4)
					draw_line(hc + Vector2(i * 0.36, -9.6), rib, hcol.darkened(0.21), 0.36)
				for i in 3:
					var yy := -4.6 - i * 2.2
					var hw := 9.5 - i * 2.6
					draw_line(hc + Vector2(-hw, yy), hc + Vector2(hw, yy), hcol.darkened(0.28), 0.45)
				draw_line(hc + Vector2(-10, -3.2), hc + Vector2(10, -3.2), hcol.darkened(0.3), 1)
				draw_line(hc + Vector2(-9, -2.2), hc + Vector2(9, -2.2), Color(0, 0, 0, 0.18), 1.2)
				draw_line(hc + Vector2(-5, -6.5), hc + Vector2(-1, -10), hcol.lightened(0.25), 1)
				draw_line(hc + Vector2(-3.4, -8.5), hc + Vector2(0, -7.9), K(0xb6321c), 1.05)
				draw_line(hc + Vector2(0, -7.9), hc + Vector2(3.4, -8.5), K(0x952916), 1.05)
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
	if int(o.get("temper", 0)) > 0 and not _ol and w != "bow":
		# 淬炼: the light a tempered weapon carries, wider with every mark
		var tm := int(o.temper)
		var far: float = {"spear": 26.0, "glaive": 23.0, "staff": 15.0, "claw": 7.0}.get(w, L / ext) * ext
		draw_line(h + d * (far * 0.45 if w in ["spear", "glaive"] else 1.0), h + d * far, Color(K(o.glow), 0.2 + 0.07 * tm), 3.0 + 1.5 * tm, true)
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
		"bow":
			# "ang" is the way the arrow points; the stave stands across it, bent back at the tips
			var wood := K(o.get("blade", 0x8a5a2a)) if o.get("glow") == null and not o.get("ghost", false) else steel
			var grip := K(o.get("guard", 0xd8c890))
			var R := 9.6
			var bend := 3.2 + 1.5 * _pull
			var tips := [h + n * R * (1.0 - 0.07 * _pull) - d * bend, h - n * R * (1.0 - 0.07 * _pull) - d * bend]
			for i in 2:
				var sg := 1.0 if i == 0 else -1.0
				var mid: Vector2 = h + n * sg * R * 0.56 + d * 0.9
				_l(h + n * sg * 1.2, mid, 1.8, wood)
				_l(mid, tips[i], 1.3, wood)
				_l(tips[i], tips[i] - d * 1.5 + n * sg * 0.9, 1.0, grip)       # the ears the string hooks on
			_l(h - n * 1.7, h + n * 1.7, 2.4, grip)
			var nock := h - d * (bend + 5.5 * _pull)
			if not _ol:
				var sc := Color(0.96, 0.94, 0.86, 0.95)
				draw_line(tips[0], nock, sc, 0.6)
				draw_line(nock, tips[1], sc, 0.6)
				if o.get("glow") != null:
					draw_line(h + n * 2.2, h + n * R * 0.5 + d * 0.9, Color(1, 1, 1, 0.55), 0.6)
			if _nock:
				var tip3 := nock + d * 14.5
				_l(nock, tip3, 0.9, K(0x4a3524))
				_p(PackedVector2Array([tip3 + d * 3.2, tip3 - d * 0.6 + n * 1.5, tip3 - d * 0.6 - n * 1.5]), K(0xe4ecf2))
				if not _ol:
					draw_line(nock + d * 0.6, nock + d * 3.4 + n * 1.5, K(0xf4f0e0), 0.9)
					draw_line(nock + d * 0.6, nock + d * 3.4 - n * 1.5, K(0xf4f0e0), 0.9)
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

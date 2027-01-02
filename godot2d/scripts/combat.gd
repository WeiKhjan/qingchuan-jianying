extends Node
## Combat, translated from the web version: the hero's combos and all 25
## martial arts, hits, poise and stagger, poison, loot, levelling, enemy AI,
## telegraphs and projectiles. The numbers are the original ones. main.gd
## extends this with areas, input, the camera and the main loop.

const Volley := preload("res://scripts/blade_volley.gd")
const Chara := preload("res://scripts/chara.gd")
const Arts := preload("res://scripts/arts.gd")
const Gear := preload("res://scripts/gear.gd")
const AR := 34.0
const U := 16.0

var P := {}
var EN: Array = []
var ALL: Array = EN        # every unit; EN holds the ones this hero can strike (门派争锋 has allies too)
var hurt_src = null         # the enemy whose blow is landing on the hero now
var PROJ: Array = []
var TELE: Array = []
var ORBS: Array = []
var LOOT: Array = []     # what the fallen leave: it springs out, lies a moment, then comes to the hero
var CLOUDS: Array = []
var HAZ: Array = []      # pools elites leave behind: {x, z, r, t, k, tk}
var DELAY: Array = []
var COL: Array = []
var NPCS: Array = []
var GATES: Array = []
var TRIG: Array = []
var SPAWNS: Array = []
var GHOSTS: Array = []
var fight = null
var CAMX = null          # a 处决 / 奥义 close-up: {x, z, t, d, zoom, rot}
var pending_dlg = null
var near := 0
var now := 0.0
var FXK := 0.0
var IN := {"jx": 0.0, "jy": 0.0, "keys": {}, "dodgeP": false, "skP": -1, "atkP": false, "atkHeld": false, "skHeld": {}}
var talk_target = null
var salve_cd := 0.0
var eng = null           # 战评: the engagement being counted {hurt, combo, kills, boss, big, silver, q0, done}
var _hp_seen := -1.0     # the hero's 气血 a frame ago, to count what a fight costs
var _calm_t := 0.0       # 赶路: how long no enemy has been near
var _travel := 1.0
var eid := 0
var pillars: Array = []  # 石柱 round a story boss's ground: {x, z, col, node}
var again = null         # the boss fight last begun, to take it up again at once after a fall
var _shock_in := false

# juice
var slowT := 0.0
var slowS := 1.0
var trauma := 0.0
var cam_punch := 0.0
var impact_v := 0.0

# nodes, set up by main.gd
var ents: Node2D        # y-sorted layer: characters and props
var fx_lo: Node         # ground effects
var fx_hi: Node         # glowing effects
var fx_cel: Node        # flat pigment under the glow (dust, cel shapes)
var fx_sp: Node         # 奥义 spirits
var player_ch: Node2D = null

func reset_player() -> void:
	eng = null
	_hp_seen = -1.0
	P = {"x": 0.0, "z": 6.0, "face": PI, "kx": 0.0, "kz": 0.0, "atk": -1, "at": 0.0, "ahit": 0, "aq": false, "lastI": -1, "lastT": 0.0,
		"roll": 0.0, "rdx": 0.0, "rdz": 1.0, "rcd": 0.0, "inv": 0.0, "perf": false, "dash": null, "cast": null, "cd": {}, "combo": 0, "ct": 0.0,
		"dead": false, "dt": 0.0, "stepT": 0.0, "shield": 0.0, "bellT": 0.0, "buf": null, "regen": null, "regT": 0.0, "orb": null, "fin": null,
		"bufA": 0.0, "bufD": 0.0, "hold": 0.0, "sip": 0.0, "mercy": true, "mvN": 0, "gw": 0.0, "ghT": 0.0,
		"swT": -9.0, "exe": null, "chain": null, "ao": null,
		"emp": null, "st2": null, "charge": null, "multi": null, "ward": 0.0, "wardT": 0.0, "bellAbs": 0.0, "lastDash": -9.0}

# ---- small helpers -----------------------------------------------------------------
static func hyp(a: float, b: float) -> float:
	return sqrt(a * a + b * b)

static func ang_d(a: float, b: float) -> float:
	var d := fmod(b - a + PI, TAU)
	if d < 0:
		d += TAU
	return d - PI

static func turn(a: float, b: float, k: float) -> float:
	var d := ang_d(a, b)
	return a + clampf(d, -k, k)

func rand(a: float, b: float) -> float:
	return a + randf() * (b - a)

func ri(a: int, b: int) -> int:
	return randi_range(a, b)

func sc_of(e: Dictionary) -> float:
	return float(e.d.get("scale", 1.0))

## The weight of a blow: the two who meet in it stand still for an instant, while the sparks
## fly and everyone else fights on.
func hitstop(t: float, e = null) -> void:
	t = minf(t, 0.05 if Coop.on else Tactics.STOP)
	P.hold = maxf(P.hold, t)
	if e != null and e.has("hold"):
		e.hold = maxf(e.hold, t)

## A mechanic is explained the first time it is met, and not again.
func teach(f: String, what: String) -> void:
	if not G.truthy(G.S.f.get(f)):
		G.S.f[f] = 1
		toast(what, 5)

func shake(v: float) -> void:
	if not G.S.get("shake", true): return
	trauma = minf(1.0, trauma + v)

func slowmo(t: float, s: float) -> void:
	if Coop.on and Coop.host:
		return                 # the host's game runs everyone's enemies: no slowing it
	slowT = t
	slowS = s

func punch(v: float) -> void:
	if not G.S.get("shake", true): return
	cam_punch = maxf(cam_punch, v)

func impact(v: float, _ink := 0.0) -> void:
	if not G.S.get("flashes", true): return
	impact_v = maxf(impact_v, v)

func flash(v: float) -> void:
	if G.U:
		G.U.flash(v)

func buzz(ms: int) -> void:
	if G.S.get("vib", true) != false:
		Input.vibrate_handheld(ms)

func num(x: float, y: float, z: float, t, cls := "") -> void:
	if G.U:
		G.U.num(x, y, z, str(t), cls)

func toast(t: String, d := 2.4) -> void:
	G.toast(t, d)

func sfx(n: String) -> void:
	A.sfx(n)

func later(t: float, f: Callable) -> void:
	DELAY.append({"t": t, "f": f})

# ---- effects ---------------------------------------------------------------------
func burst(x: float, y: float, z: float, n: int, col, spd: float, o := {}) -> void:
	fx_hi.burst(x, y, z, n, D.col(col), spd, o, FXK)

func sparks(x: float, y: float, z: float, n: int, col, spd: float, nx: float, nz: float) -> void:
	fx_hi.sparks(x, y, z, n, D.col(col), spd, nx, nz)

func slash(x: float, z: float, face: float, r0: float, r1: float, ang: float, col, y := 1.0, dur := 0.16, sweep := 0.0, _tilt := 0.0) -> void:
	var o := {"k": "slash", "x": x, "z": z, "y": y, "face": face, "r0": r0, "r1": r1, "ang": minf(ang, TAU), "col": D.col(col), "sweep": sweep, "l": dur * (1.0 + FXK * 0.3), "ga": 0.0}
	if FXK > 0.1:
		o.r2 = r1 * (1.0 + 0.14 * FXK)
		o.ga = 0.25 + 0.35 * FXK
		o.gc = D.col(D.FXGOLD) if FXK >= 0.99 else Color(1, 1, 1)
	fx_hi.add(o)

## The second impulse of a heavy blow: a pressure ring with speed lines, a moment after the flash.
func press(x: float, y: float, z: float, r: float, col) -> void:
	fx_hi.add({"k": "press", "x": x, "y": y, "z": z, "r": r, "col": D.col(col), "d": 0.05, "l": 0.22})

func shock(x: float, z: float, r: float, col, dur := 0.35, y := 0.15) -> void:
	if FXK > 0.3 and not _shock_in:
		_shock_in = true
		var k := FXK
		FXK = 0.0
		shock(x, z, r * (1.15 + k * 0.3), D.FXGOLD if k >= 0.99 else col, dur * 1.35, y + 0.02)
		FXK = k
		_shock_in = false
	shock_base(x, z, r, col, dur, y)

func shock_base(x: float, z: float, r: float, col, dur := 0.35, y := 0.15) -> void:
	fx_hi.add({"k": "shock", "x": x, "z": z, "y": y, "r": r, "col": D.col(col), "l": dur})

## 突破: what is seen when u (this hero, another player's, or one played by the game) rises a level.
func rise(u, big := 1.0) -> void:
	fx_hi.add({"k": "rise", "u": u, "g": big, "l": 1.6})
	burst(u.x, 1.0, u.z, int(50 * big), 0xfff0a0, 6, {"life": 1, "gr": -1, "up": 3})
	shock(u.x, u.z, 5.0 * big, 0xffe08a, 0.6)

func crack(x: float, z: float, r: float) -> void:
	var lines := []
	var n := 9
	for i in n:
		var a := float(i) / n * TAU + randf() * 0.4
		var rr := 0.12
		var ln := PackedVector2Array([Vector2(cos(a), sin(a) * 0.9) * rr * U])
		while rr < r * 0.9:
			rr += (0.15 + randf() * 0.25) * r * 0.5
			a += (randf() - 0.5) * 0.5
			ln.append(Vector2(cos(a), sin(a)) * rr * U)
		lines.append(ln)
	fx_lo.add({"k": "crack", "x": x, "z": z, "lines": lines, "l": 1.8})

func ghost(col = 0x9fe8ff) -> void:
	if not player_ch:
		return
	var g: Node2D = null
	for q in GHOSTS:
		if q.get_meta("l", 0.0) <= 0:
			g = q
			break
	if g == null:
		if GHOSTS.size() >= 6:
			g = GHOSTS[0]
		else:
			g = Node2D.new()
			g.set_script(Chara)
			var m := CanvasItemMaterial.new()
			m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			g.material = m
			g.still = true
			fx_hi.get_parent().add_child(g)
			GHOSTS.append(g)
	g.setup(player_ch.o)
	g.face = player_ch.face
	g.act = player_ch.act
	g.roll = player_ch.roll
	g.ph = player_ch.ph
	g.position = player_ch.position
	g.self_modulate = D.col(col)
	g.set_meta("l", 0.32)
	g.visible = true
	g.queue_redraw()

func upd_ghosts(dt: float) -> void:
	for g in GHOSTS:
		var l: float = g.get_meta("l", 0.0)
		if l <= 0:
			continue
		l -= dt
		g.set_meta("l", l)
		g.alpha = maxf(0, l / 0.32) * 0.45
		g.visible = l > 0
		g.queue_redraw()

# ---- the hero -------------------------------------------------------------------
func cur_combo() -> Array:
	return D.COMBOS.get(G.wc_cur(), D.COMBOS.sword)

## where the hero is sent: by hand, or by 自动寻路 while no hand is on him
func move_vec() -> Array:
	var h := hand_vec()
	if guide.on and h[2] < 0.01 and guide.dir != Vector2.ZERO:
		return [guide.dir.x, guide.dir.y, 1.0]
	return h

func hand_vec() -> Array:
	var x: float = IN.jx
	var z: float = IN.jy
	var k: Dictionary = IN.keys
	if k.get(KEY_A) or k.get(KEY_LEFT): x -= 1
	if k.get(KEY_D) or k.get(KEY_RIGHT): x += 1
	if k.get(KEY_W) or k.get(KEY_UP): z -= 1
	if k.get(KEY_S) or k.get(KEY_DOWN): z += 1
	var l := hyp(x, z)
	if l > 1:
		x /= l
		z /= l
	return [x, z, minf(1.0, l)]

var locked = null
var post = null
var ways := Ways.new(self)        # the way round what is solid on this map
var guide := Guide.new(self)      # 自动寻路

## The world is a flat x/z plane. Test the entire segment, including both
## endpoints, so fast projectiles cannot skip thin walls between frames.
func blocked(x: float, z: float, tx: float, tz: float) -> bool:
	var a := Vector2(x, z)
	var b := Vector2(tx, tz)
	var half := (b - a) * 0.5
	var mid := (a + b) * 0.5
	var h := half.abs()
	for c in COL:
		if c.get("actor", false):
			continue
		if c.get("st", false) and b.distance_squared_to(Vector2(c.x, c.z)) < 0.04:
			continue              # a tower does not stand in the way of a blow at itself
		var dx: float = c.x - mid.x
		var dz: float = c.z - mid.y
		if c.get("b", false):
			# Separating axes of a rectangle and a segment.
			if absf(dx) > h.x + c.hw or absf(dz) > h.y + c.hd:
				continue
			if absf(half.x * dz - half.y * dx) <= h.x * c.hd + h.y * c.hw:
				return true
		elif absf(dx) <= h.x + c.r and absf(dz) <= h.y + c.r:
			var center := Vector2(c.x, c.z)
			if center.distance_squared_to(Geometry2D.get_closest_point_to_segment(center, a, b)) <= c.r * c.r:
				return true
	return false

func in_view(e: Dictionary) -> bool:
	return not blocked(P.x, P.z, e.x, e.z)

func toggle_lock() -> void:
	if locked != null:
		locked = null
	else:
		locked = nearest_enemy(16.0 if G.wc_cur() == "bow" else 12.0)
		if locked == null:
			toast("附近没有可锁定的敌人", 1.2)

func nearest_enemy(r: float):
	var b = null
	var bd := r
	for e in EN:
		if e.dead or (e.get("uk", "") == "struct" and e.get("iv", 0.0) > 0.0):
			continue
		var d: float = hyp(e.x - P.x, e.z - P.z) - e.rad
		if d < bd and in_view(e):
			bd = d
			b = e
	return b

func auto_face(art := false) -> void:
	var e = locked if locked != null and not locked.dead and in_view(locked) else nearest_enemy(5.5)
	if e == null and art:
		# an art reaches further than a blade: to whoever stands that way, or anywhere near if he stands still
		var w := move_vec()
		e = pick_mark(atan2(w[0], w[1]) if w[2] > 0.2 else P.face, 12.0, w[2] > 0.2, 0.8 if w[2] > 0.2 else PI)
	if e:
		P.face = atan2(e.x - P.x, e.z - P.z)
		return
	var m := move_vec()
	if m[2] > 0.2:
		P.face = atan2(m[0], m[1])

## is that art's button (or key) still down?
func sk_held(i: int) -> bool:
	return i >= 0 and G.truthy(IN.skHeld.get(i, false))

## A kill with an art gives part of its rest back; 青萍掠影 comes back whole.
func refund(k: String) -> void:
	if float(P.cd.get(k, 0.0)) > 0:
		P.cd[k] = 0.0 if k == "qingying" else float(P.cd[k]) * 0.7

func busy() -> bool:
	return P.get("charge") != null or P.roll > 0 or P.dash != null or P.cast != null or P.dead or P.exe != null or P.sip > 0

## In the middle of a heavy blow of his own, and bound to see it through.
func committed() -> bool:
	var CB := cur_combo()
	if P.atk < 0 or P.atk >= CB.size() or not G.truthy(CB[P.atk].get("hv", 0)):
		return false
	var d: float = CB[P.atk].d
	var hits: Array = D.MOVES[CB[P.atk].mv].hits
	return Tactics.committed(P.at, float(hits[-1]) * d, d)

func start_atk(i: int) -> void:
	P.atk = i
	P.at = 0.0
	P.ahit = 0
	P.aq = false
	if G.wc_cur() == "bow":
		var CB := cur_combo()
		var m := move_vec()
		if locked == null and m[2] > 0.2:
			P.face = atan2(m[0], m[1])
		P.face = bow_aim(float(CB[clampi(i, 0, CB.size() - 1)].r))
		if i == CB.size() - 1:
			sfx("bow_draw")
	else:
		auto_face()

func press_atk() -> void:
	P.swT = now   # the moment of the swing, for 拼招
	if try_exec():
		return
	if P.cast != null and P.cast.k in Arts.TAPS and int(P.cast.get("tap", 0)) < 8:
		# 连点: every tap of 攻 feeds the art
		var Ct: Dictionary = P.cast
		Ct.tap = int(Ct.get("tap", 0)) + 1
		if Ct.k == "qianxing" and Ct.tap <= 6:
			Ct.nn += 1
			Ct.d += 0.07
		burst(P.x, 1.2, P.z, 4, 0xffe6a0, 4, {"life": 0.25, "gr": 0})
		return
	if busy():
		if P.cast != null or P.dash != null or P.roll > 0:
			P.bufA = 0.2
		return
	if P.atk >= 0:
		P.aq = true
		return
	var CB := cur_combo()
	if P.lastI >= 0 and P.lastI < CB.size() - 1 and now - P.lastT < 0.32:
		start_atk(P.lastI + 1)
	else:
		start_atk(0)

func do_melee(C: Dictionary) -> int:
	var fx := sin(P.face)
	var fz := cos(P.face)
	var half: float = C.ang * PI / 360.0
	var hit := 0
	var wc := G.wc_cur()
	var wm: float = G.sk_mul(wc)
	if Coop.on:
		Coop.I.swung(float(C.r), C.ang * PI / 180.0, G.truthy(C.get("hv", 0)))
	# 借势: the first blow after an art carries that art's sect
	var es := _emp_take()
	var em := _emp_open(es, wc, wm, float(C.r) + 0.8, half * 2.0 + 0.4)
	var dmul: float = em[0]
	var kmul: float = em[1]
	var heavy = true if em[2] else C.get("hv", 0)
	var tot := 0
	var got := []
	for e in EN.duplicate():
		if e.dead:
			continue
		var dx: float = e.x - P.x
		var dz: float = e.z - P.z
		var d := hyp(dx, dz)
		if d > C.r + e.rad or not in_view(e):
			continue
		if d > 0.6:
			var c := (dx * fx + dz * fz) / d
			if c < cos(half):
				continue
		var o := {"sk": wc, "pb": D.WC[wc].get("pb", 1.0), "col": D.WC[wc].col if C.has("fx") else null}
		if es == "华山" and bleeds(e):
			o.crit = true
		var di := hit_e(e, G.ATK() * C.dm * wm * dmul, C.kb * G.KBM() * kmul, dx / d if d > 0.01 else fx, dz / d if d > 0.01 else fz, heavy, o)
		hit += 1
		if di > 0 and is_post(e) and P.atk == cur_combo().size() - 1:
			G.practice("post")
		if di > 0:
			tot += di
			got.append([e, di])
	if es == "" or got.is_empty():
		return hit
	_emp_after(es, got, tot, G.ATK() * C.dm * wm * 0.7, wc, fx, fz, float(C.r) + 0.4)
	return hit

## 借势: the sect the first blow after an art carries ("" when there is none waiting)
func _emp_take() -> String:
	var es := ""
	if P.emp != null and P.ahit <= 1:
		if now < P.emp.until:
			es = str(P.emp.sect)
		P.emp = null
	return es

## The moment a 借势 blow goes out: its name over the hero, and what flies out with it.
## Returns [damage x, knockback x, it lands as a heavy blow]. A bow puts all of it into
## its arrows, so it draws no arc and sends nothing extra.
func _emp_open(es: String, wc: String, wm: float, reach: float, ang: float, bow := false) -> Array:
	if es == "":
		return [1.0, 1.0, false]
	var fx := sin(P.face)
	var fz := cos(P.face)
	var ecol: int = int(AO[es][2]) if AO.has(es) else 0xffd27a
	num(P.x, 2.7, P.z, str(Arts.EMP[es][0]), "t")
	if not bow:
		slash(P.x, P.z, P.face, 0.6, reach, ang, ecol, 1.15, 0.2, 0)
		match es:
			"唐门":
				proj({"x": P.x + fx, "z": P.z + fz, "dx": fx, "dz": fz, "sp": 30.0, "l": 0.5, "r": 0.8, "own": "p", "dmg": G.ATK() * 1.2 * wm, "col": ecol, "sk": wc, "once": true, "emp": "唐门", "vis": {"t": "needle"}})
			"杨家枪":
				fx_hi.add({"k": "beam", "x": P.x, "z": P.z, "face": P.face, "len": 7.5, "w": 0.35, "col": D.col(ecol), "l": 0.25})
				_line_hit(P.x, P.z, P.face, 7.5, 1.0, 1.1 * wm, 6, {"col": ecol, "hs": 0.04, "sk": wc})
			"怒涛刀堂":
				proj({"x": P.x + fx, "z": P.z + fz, "dx": fx, "dz": fz, "sp": 18.0, "l": 0.45, "r": 1.6, "own": "p", "dmg": G.ATK() * 1.1 * wm, "col": ecol, "sk": wc, "y": 0.6, "vis": {"t": "sector", "r0": 1.0, "r1": 1.8, "ang": 1.4}})
			"神箭山庄":
				# 回马箭 with a blade in hand: three arrows off the back of the swing
				sfx("bow")
				for da in [-0.2, 0.0, 0.2]:
					arrow(P.face + da, 0.6 * wm, {"col": ecol, "sk": wc})
	return [1.4 if es == "江湖" else (1.3 if es == "少林" else 1.2), 2.6 if es == "武当" else 1.0, es == "少林" or es == "丐帮"]

## What a 借势 blow leaves on those it struck (got: [[foe, damage]...]) and, when "me",
## what it gives the hero back. dm2 is 峨眉's second cut; reach <= 0 draws no arc for it.
func _emp_after(es: String, got: Array, tot: int, dm2: float, wc: String, fx: float, fz: float, reach: float, me := true) -> void:
	for r in got:
		var e2: Dictionary = r[0]
		if e2.dead:
			continue
		match es:
			"少林": _stagger(e2, int(r[1]), wc, true)
			"昆仑": afflict(e2, "chill", 4.0)
			"丐帮":
				if not major(e2):
					afflict(e2, "stun", 0.7)
			"星宿", "唐门":
				if es == "星宿" or wc == "bow":      # with a bow the 袖箭 is the arrow itself
					poison_e(e2, G.ATK() * 0.4, 4)
			"峨眉":
				later(0.1, func():
					if not e2.dead:
						if reach > 0.0:
							slash(P.x, P.z, P.face, 0.6, reach, 0.5, 0x9affd0, 1.1, 0.12, 0)
						hit_e(e2, dm2, 2, fx, fz, false, {"sk": wc, "hs": 0.03, "col": 0x9affd0}))
	if not me:
		return
	var S: Dictionary = G.S
	match es:
		"武当": S.qi = minf(S.mqi, S.qi + 8)
		"恒山", "血蝎教":
			var h := int(round(S.mhp * 0.04)) if es == "恒山" else int(round(tot * 0.3))
			S.hp = mini(S.mhp, S.hp + h)
			num(P.x, 2.2, P.z, "+" + str(h), "h")

# ---- the bow: every plain attack is an arrow ---------------------------------------------------
const ARROW_SP := 34.0          # how fast an arrow flies
const ARROW_TURN := 2.0         # how far it may lean after its mark, radians a second
const ARROW_R := 0.55           # and how near it must pass to strike

var mark = null                 # who the arrows are meant for
var _mark_t := 0.0

## Who a shot from here is meant for: near counts, and so does standing where the hero looks
## (more so where the stick points). In a match a hero comes before a 弟子, and a tower last.
func pick_mark(base: float, reach: float, steer := false, half := PI):
	var b = null
	var best := INF
	for e in EN:
		if e.dead or e.get("ally", false) or (e.get("uk", "") == "struct" and e.get("iv", 0.0) > 0.0):
			continue
		var d: float = hyp(e.x - P.x, e.z - P.z) - e.rad
		if d >= reach:
			continue
		var off := absf(ang_d(base, atan2(e.x - P.x, e.z - P.z)))
		if off > half:
			continue
		var s := d + off * (6.0 if steer else 5.0)
		match e.get("uk", ""):
			"hero", "bot": s -= 3.0
			"struct": s += 3.0
		if mark != null and is_same(e, mark):
			s -= 1.5                # he does not change his mind for a step
		if s < best and in_view(e):
			best = s
			b = e
	return b

func _mark_for(reach: float) -> void:
	if locked != null and not locked.dead and in_view(locked):
		mark = locked
		return
	var m := move_vec()
	mark = pick_mark(atan2(m[0], m[1]) if m[2] > 0.2 else P.face, reach, m[2] > 0.2)

## The archer's mark is shown before he shoots.
func _mark_tick(dt: float) -> void:
	_mark_t -= dt
	if mark != null and mark.dead:
		mark = null
	if _mark_t > 0.0:
		return
	_mark_t = 0.12
	if G.wc_cur() == "bow" and not P.dead:
		_mark_for(14.0)
	else:
		mark = null

## Where a shot goes: at the locked foe; else at the mark; else straight ahead.
func bow_aim(reach: float) -> float:
	_mark_for(reach)
	if mark != null:
		return atan2(mark.x - P.x, mark.z - P.z)
	return P.face

## One arrow off the hero's string, mul times the hero's attack.
## o: reach, kb, pierce (goes through every foe on its line), big, col, sk, crit,
## es + estok (借势 riding on it), aoe {r, k} (bursts on its first hit)
func arrow(face: float, mul: float, o := {}) -> void:
	var dx := sin(face)
	var dz := cos(face)
	var reach: float = o.get("reach", 14.0)
	var pierce: bool = o.get("pierce", false)
	var q := {"x": P.x + dx * 0.9, "z": P.z + dz * 0.9, "dx": dx, "dz": dz, "sp": ARROW_SP, "l": (reach - 0.9) / ARROW_SP, "r": ARROW_R, "own": "p",
		"dmg": G.ATK() * mul, "col": o.get("col", D.WC.bow.col), "sk": o.get("sk", "bow"), "y": 1.2, "kb": o.get("kb", 3.0),
		"hv": o.get("hv", pierce), "arrow": true, "vis": {"t": "shaft", "big": o.get("big", pierce)}}
	if not pierce:
		q.once = true
	if mark != null and not mark.dead and absf(ang_d(face, atan2(mark.x - P.x, mark.z - P.z))) < 0.12:
		q.mk = mark
	for k in ["crit", "es", "estok", "aoe", "dm2", "fin"]:
		if o.has(k):
			q[k] = o[k]
	proj(q)

## A plain attack with the bow in hand: step C of the chain looses its arrow (or arrows).
func bow_shot(C: Dictionary) -> void:
	var wm: float = G.sk_mul("bow")
	var reach: float = C.r
	P.face = bow_aim(reach)
	var fx := sin(P.face)
	var fz := cos(P.face)
	var pierce: bool = G.truthy(C.get("pierce", 0))
	var es := _emp_take()
	var em := _emp_open(es, "bow", wm, reach, 0.3, true)
	var faces: Array = [P.face]
	if int(C.get("n", 1)) == 2:
		faces = [P.face - deg_to_rad(5.0), P.face + deg_to_rad(5.0)]
	if es == "神箭山庄":
		faces = [P.face - 0.17, P.face, P.face + 0.17]       # 回马箭: three in a fan
	var col: int = D.WC.bow.col
	var o := {"reach": reach, "kb": float(C.kb) * G.KBM() * float(em[1]), "pierce": pierce, "hv": pierce or em[2], "big": pierce, "fin": P.atk == cur_combo().size() - 1}
	if es != "":
		col = int(AO[es][2]) if AO.has(es) else 0xffd27a
		o.merge({"es": es, "estok": {"n": 0}, "col": col, "dm2": G.ATK() * float(C.dm) * wm * 0.7})
	if pierce and G.slv("bow") >= 5:
		o.aoe = {"r": 2.2, "k": 0.5}
	for f in faces:
		arrow(f, float(C.dm) * wm * float(em[0]), o)
	sfx("bow_heavy" if pierce else "bow")
	burst(P.x + fx * 1.1, 1.25, P.z + fz * 1.1, 9 if pierce else 4, col, 5, {"life": 0.22, "gr": 0, "dx": fx * 12, "dz": fz * 12})
	if pierce:
		shake(0.28); punch(0.35); buzz(14)
		slash(P.x, P.z, P.face, 0.5, 1.7, 1.5, 0xffffff, 1.2, 0.12, 0)
	if Coop.on:
		Coop.I.shot(faces, reach, pierce)

## a flying slash or other projectile
func proj(o: Dictionary) -> void:
	var ox: float = P.x if o.own == "p" else o.x - o.dx
	var oz: float = P.z if o.own == "p" else o.z - o.dz
	if blocked(ox, oz, o.x, o.z):
		return
	if not o.has("hit"):
		o.hit = {}
	o.colc = D.col(o.get("col", 0xffffff))
	if not o.has("vis"):
		o.vis = {"t": "sector", "r0": 0.9, "r1": 1.35, "ang": 1.0}
	PROJ.append(o)

func sword_wave() -> void:
	var fx := sin(P.face)
	var fz := cos(P.face)
	proj({"x": P.x + fx * 1.5, "z": P.z + fz * 1.5, "dx": fx, "dz": fz, "sp": 22.0, "l": 0.45, "r": 1.1, "own": "p", "dmg": G.ATK() * 1.0 * G.sk_mul("sword"), "col": 0xfff6d8, "sk": "sword", "vis": {"t": "sector", "r0": 0.9, "r1": 1.35, "ang": 1.0}})

func strike_fx2(C: Dictionary, Mv: Dictionary, hi: int) -> void:
	var wc := G.wc_cur()
	var col = D.WC[wc].col
	var fx := sin(P.face)
	var fz := cos(P.face)
	var L := G.slv(wc)
	var tilt: float = C.get("tilt", Mv.get("tilt", 0.0))
	match C.fx:
		"rake":
			var side := -1 if P.atk % 2 else 1
			for i in [-1, 0, 1]:
				slash(P.x, P.z, P.face, 1.0, C.r, deg_to_rad(C.ang) * 0.84, col, 1.05 + i * 0.17, 0.14, side, 0.55 * side)
			if C.get("fin"):
				shake(0.32)
				punch(0.45)
		"slash":
			slash(P.x, P.z, P.face, 1.0, C.r + 0.15, C.ang * PI / 180.0 * 0.9, col, 1.05, 0.24 if wc == "glaive" else 0.17, C.get("sw", -1 if tilt else 1), tilt)
			if wc == "glaive":
				burst(P.x + fx * 2, 0.2, P.z + fz * 2, 10, 0xc8b898, 5, {"life": 0.5, "gr": -2, "flat": true})
				shake(0.25)
		"thrust":
			var L2: float = C.r + 0.3
			slash(P.x, P.z, P.face, 0.6, L2, 0.22, col, 1.15, 0.13, 0)
			var tx = P.x + fx * (L2 - 0.4)
			var tz = P.z + fz * (L2 - 0.4)
			var big: bool = C.get("big", 0) == 1
			sparks(tx, 1.1, tz, 20 if big else 8, col, 14 if big else 10, fx, fz)
			burst(tx, 1.1, tz, 18 if big else 6, 0xffffff, 8 if big else 5, {"life": 0.25, "dx": fx * 10, "dz": fz * 10, "gr": 0})
			if big:
				shock(tx, tz, 2.4, col, 0.3)
				crack(P.x + fx * 1.5, P.z + fz * 1.5, 1.8)
				shake(0.5); punch(0.6); impact(0.45); sfx("boom"); buzz(25)
		"spin":
			slash(P.x, P.z, P.face + hi * 2.2, 1.0, C.r + 0.1, 3.6, col, 0.95 + hi * 0.2, 0.2, 1.4)
			burst(P.x, 0.2, P.z, 10, 0xd8c8a8, 4, {"life": 0.45, "gr": 1, "flat": true})
		"whirl":
			slash(P.x, P.z, P.face + hi * 1.3, 0.8, C.r, 2.2, col, 1.6 - hi * 0.1, 0.14, 1)
			burst(P.x, 0.3, P.z, 6, 0xd8c8a8, 4, {"life": 0.4, "gr": 1, "flat": true})
		"cross":
			slash(P.x, P.z, P.face, 0.9, C.r + 0.1, 1.6, col, 1.25, 0.17, 1)
			slash(P.x, P.z, P.face, 0.9, C.r + 0.1, 1.6, col, 1.25, 0.17, -1)
			sparks(P.x + fx * 1.6, 1.2, P.z + fz * 1.6, 12, col, 11, fx, fz)
		"slam":
			var R := 2.3 if wc == "glaive" else (0.4 if wc == "staff" else 1.9)
			var ix = P.x + fx * R
			var iz = P.z + fz * R
			var big2 := wc == "glaive"
			slash(P.x, P.z, P.face, 0.5, C.r, 0.9, col, 1.0, 0.2, 0)
			shock(ix, iz, 5.4 if big2 else (4.6 if wc == "staff" else 4.0), col, 0.45)
			shock(ix, iz, 2.8 if big2 else 2.2, 0xffffff, 0.25)
			crack(ix, iz, 3.4 if big2 else 2.4)
			sparks(ix, 0.2, iz, 30 if big2 else 20, col, 13, fx, fz)
			burst(ix, 0.25, iz, 40 if big2 else 24, 0xb8a890, 6, {"life": 0.7, "gr": -3, "flat": true, "sx": 0.6})
			shake(0.8 if big2 else 0.55); punch(1.0 if big2 else 0.8); impact(0.7 if big2 else 0.55); flash(0.12); sfx("boom"); buzz(45 if big2 else 30)
	if C.get("fin", 0) and L >= 5:
		finisher(wc)

func finisher(wc: String) -> void:
	var fx := sin(P.face)
	var fz := cos(P.face)
	var m := G.sk_mul(wc)
	var col = D.WC[wc].col
	var wave := func(r0: float, r1: float, ang: float, sp: float, l: float, r: float, dm: float, da := 0.0):
		var fa: float = P.face + da
		var dx := sin(fa)
		var dz := cos(fa)
		proj({"x": P.x + dx * 1.5, "z": P.z + dz * 1.5, "dx": dx, "dz": dz, "sp": sp, "l": l, "r": r, "own": "p", "dmg": G.ATK() * dm * m, "col": col, "sk": wc, "vis": {"t": "sector", "r0": r0, "r1": r1, "ang": ang}})
	match wc:
		"sword":
			sword_wave()
		"blade":
			P.fin = {"t": 0.0, "k": "spin", "d": 0}
		"glaive":
			for i in range(1, 6):
				later(i * 0.07, func():
					var x: float = P.x + fx * (1.8 + i * 1.3)
					var z: float = P.z + fz * (1.8 + i * 1.3)
					if blocked(P.x, P.z, x, z): return
					shock(x, z, 1.8, col, 0.3); crack(x, z, 1.4); burst(x, 0.3, z, 10, 0xb8a890, 6, {"life": 0.5, "gr": -6, "up": 4})
					for e in EN.duplicate():
						if e.dead: continue
						if hyp(e.x - x, e.z - z) < 1.6 + e.rad and not blocked(x, z, e.x, e.z):
							hit_e(e, G.ATK() * 0.8 * m, 6, fx, fz, false, {"col": col, "hs": 0.03, "sk": wc, "pb": 1.6})
					shake(0.2))
		"spear":
			wave.call(0.3, 0.7, 0.5, 28.0, 0.5, 0.9, 1.3)
		"staff":
			shock(P.x, P.z, 6.5, col, 0.45)
			for e in EN.duplicate():
				if e.dead: continue
				var dx: float = e.x - P.x
				var dz: float = e.z - P.z
				var d := hyp(dx, dz)
				if d < 6 + e.rad and in_view(e):
					hit_e(e, G.ATK() * 0.9 * m, 16, dx / maxf(d, 0.001), dz / maxf(d, 0.001), false, {"col": col, "hs": 0.04, "sk": wc})
		"talon":
			var n := 0
			for e in EN.duplicate():
				if e.dead or not in_view(e):
					continue
				var v := Vector2(e.x - P.x, e.z - P.z)
				if v.length() < 3.2 + e.rad and v.normalized().dot(Vector2(fx, fz)) >= 0.2:
					if hit_e(e, 0.9 * m * G.ATK(), 7, fx, fz, false, {"sk": wc, "col": col}) > 0:
						n += 1
			if n > 0:
				var healed := mini(int(G.S.mhp * 0.03 * mini(3, n)), int(G.S.mhp - G.S.hp))
				if healed > 0:
					G.S.hp += healed
					num(P.x, 2.0, P.z, "+" + str(healed), "h")
		"twin":
			for da in [-0.35, 0.0, 0.35]:
				wave.call(0.5, 0.9, 0.7, 20.0, 0.55, 0.8, 0.7, da)

func strike_fx(C: Dictionary, Mv: Dictionary, hi: int) -> void:
	if C.has("fx"):
		strike_fx2(C, Mv, hi)
		return
	var fx := sin(P.face)
	var fz := cos(P.face)
	match C.mv:
		"c0":
			slash(P.x, P.z, P.face, 1.0, 2.95, 2.7, 0xfff2d0, 1.05, 0.17, 1)
		"c1":
			slash(P.x, P.z, P.face, 1.0, 2.95, 2.5, 0xfff2d0, 1.25, 0.17, -1)
		"c2":
			slash(P.x, P.z, P.face + hi * 2.2, 1.0, 3.1, 3.6, 0xfff2d0, 0.95 + hi * 0.2, 0.2, 1.4)
			burst(P.x, 0.2, P.z, 10, 0xd8c8a8, 4, {"life": 0.45, "gr": 1, "flat": true})
		_:
			var ix = P.x + fx * 1.9
			var iz = P.z + fz * 1.9
			slash(P.x, P.z, P.face, 0.5, 3.6, 0.9, 0xffe6a8, 1.0, 0.2, 0)
			shock(ix, iz, 4.2, 0xffe2a0, 0.4); shock(ix, iz, 2.2, 0xffffff, 0.25); crack(ix, iz, 2.4)
			sparks(ix, 0.2, iz, 22, 0xffd890, 13, fx, fz)
			burst(ix, 0.25, iz, 26, 0xb8a890, 6, {"life": 0.7, "gr": -3, "flat": true, "sx": 0.6})
			shake(0.55); punch(0.8); impact(0.55); flash(0.12); sfx("boom"); buzz(30)
			if G.slv("sword") >= 5:
				sword_wave()

func hit_e(e: Dictionary, dmg: float, kb: float, nx: float, nz: float, heavy, o := {}) -> int:
	if e.get("uk", "") == "struct" and not e.dead and not e.get("ally", false) and e.get("iv", 0.0) > 0.0 and not o.get("net", false) and now > float(e.get("told", 0.0)):
		e.told = now + 1.2          # say why nothing happens
		num(e.x, 4.2, e.z, "受护", "t")
		toast("先攻破外面的箭楼", 1.6)
	if e.dead or e.get("iv", 0.0) > 0 or (e.get("ally", false) and not o.get("net", false)):
		return 0
	heavy = G.truthy(heavy)
	var kb0 := kb
	var net: bool = o.get("net", false)          # another player's blow, as their game counted it
	var exact: bool = o.get("exact", false)      # a 处决 deals just what it means to
	var skn: String = str(o.get("sk", "")) if o.get("sk") != null else ""
	var art: bool = D.SK.has(skn)
	var crit: bool = (randf() < G.CRIT() or G.truthy(o.get("crit", false))) and not exact
	if art and skn != "zhi" and e.fx.has("seal") and not net:
		crit = true                    # 穿云指: a sealed foe takes the next art full on
	if net:
		crit = o.get("cr", false)
	elif crit:
		dmg *= 1.8
	match "" if net else skn:
		"fly":
			e.mark = mini(3, int(e.get("mark", 0)) + 1)
			e.markT = 7.0
		"qingying":
			if int(e.get("mark", 0)) > 0:
				dmg *= 1.0 + 0.4 * e.mark
				shock(e.x, e.z, 1.6 + 0.4 * e.mark, 0xff99d9, 0.3)
				num(e.x, 2.7 * sc_of(e), e.z, "梅花绽", "t")
				e.mark = 0
		"luoyan":
			if heavy and bleeds(e):
				dmg *= 1.5
		"binghe":
			if e.fx.has("freeze"):
				dmg *= 1.8
				num(e.x, 2.7 * sc_of(e), e.z, "碎冰", "t")
	if not net and ao_live(str(o.get("sk", "")) if o.get("sk") != null else ""):
		dmg *= AO_MUL + 0.2 * Saga.boon_n("tongming")
	if not net and Coop.pvp and e.get("uk", "") == "struct":
		dmg *= Coop.I.pv.siege_k(e)     # towers and halls give way slowly, slower still with no 弟子 beside the hero
	var mom0 := momentum_tier()
	if not net and not exact:
		dmg *= momentum_mul()           # 气势: a long combo hits harder
	var di := maxi(1, int(round(dmg * (1.0 if exact else rand(0.9, 1.1)))))
	var sc := sc_of(e)
	if e.fx.has("break") and not exact:
		di = int(round(di * 1.3))
	if e.get("shell", false) and not exact:
		di = maxi(1, int(round(di * 0.4)))     # 甲: most of it glances off until the armour breaks
	if e.fx.has("freeze") and heavy and not net:
		di = _shatter(e, di)
	e.hp -= di
	e.flash = 0.11
	num(e.x, 1.9 * sc, e.z, di, "c" if crit else ("hv" if heavy else ""))
	if e.d.get("armor", 0):
		if e.guard <= 0:
			e.poise += di * (1.6 if heavy else 1.0) * float(o.get("pb", 1.0) if o.get("pb") != null else 1.0) * (2.0 if e.fx.has("break") else 1.0)
		if e.poise >= e.grit and not e.ult:
			e.poise = 0.0
			if e.mvp:
				e.guard = GUARD + 1.1
			e.stun = 1.1
			e.st = "chase"
			e.a = null
			e.dash = null
			clear_tele(e)
			num(e.x, 2.6 * sc, e.z, "破防", "t")
			kb *= 1.4
			sfx("parry")
		else:
			kb *= 0.12
			sfx("clang")
	else:
		e.stun = maxf(e.stun, 0.55 if heavy else 0.32)
		if e.st == "wind":
			e.st = "chase"
			e.a = null
			clear_tele(e)
			e.cd = maxf(e.cd, 0.35)
		e.dash = null
	if e.fx.has("freeze"):
		kb *= 0.2
	e.kx += nx * kb
	e.kz += nz * kb
	e.flz = -1 if randf() < 0.5 else 1
	if is_post(e):
		e.mend = 0.0
		e.kx = 0.0
		e.kz = 0.0
		e.node.struck(nx, heavy)
		sfx("thud")
	if not o.get("exe"):
		_stagger(e, di, str(o.get("sk", "")) if o.get("sk") != null else "", heavy)
	var oc = o.get("col")
	sparks(e.x, 1.15 * sc, e.z, 18 if heavy else 9, 0xffd27a if crit else (oc if oc != null else 0xfff0c8), 15 if heavy else 10, nx, nz)
	if heavy or crit:
		press(e.x + nx * 0.2, 1.15 * sc, e.z + nz * 0.2, 1.5 if heavy else 1.1, 0xffd27a if crit else (oc if oc != null else 0xbfe4ff))
	if heavy and not net:
		punch(0.45); impact(0.3)
	if crit and not net:
		impact(0.22); punch(0.25)
	# every blow lands with a pause; a heavy one holds longer
	var hs: float = o.get("hs", 0.08 if heavy else 0.04)
	if not net:
		hitstop(hs, e)
		shake(0.42 if heavy else 0.2)
		if heavy:
			buzz(18)
	burst(e.x, 1.1 * sc, e.z, 18 if heavy else 10, oc if oc != null else (0xffe070 if crit else 0xfff2c0), 9 if heavy else 6, {"life": 0.32, "dx": nx * 4, "dz": nz * 4, "gr": -14})
	blood(e, nx, nz, heavy)
	e.hpshow = true
	if net:
		if e.hp <= 0:
			kill_enemy(e)      # the host counts it; a copy waits to hear it fall
		return di
	P.combo += 1
	P.ct = 2.2
	var mom1 := momentum_tier()
	if mom1 > mom0:
		_momentum_up(mom1)
	if not e.spar and not is_post(e):
		_eng_open()
		if eng != null:
			eng.combo = maxi(int(eng.combo), int(P.combo))
	G.S.qi = mini(G.S.mqi, G.S.qi + 3)
	A.hit(heavy or crit, str(o.get("sk", "")))
	if Coop.on:
		Coop.I.struck(e, di, kb0, nx, nz, heavy, float(o.get("pb", 1.0) if o.get("pb") != null else 1.0), skn, crit, G.truthy(o.get("exe", false)))
	if e.hp > 0:
		fx_from_hit(e, str(o.get("sk", "")) if o.get("sk") != null else "", heavy)
	if e.hp <= 0:
		kill_enemy(e)
		if art and e.dead:
			refund(skn)
	return di

func kill_enemy(e: Dictionary, quiet := false) -> void:
	if e.dead:
		return
	if is_post(e):
		_post_fresh(e)           # a practice post never stays down
		num(e.x, 2.6, e.z, "破", "t")
		return
	if Coop.on:
		if e.get("remote", false) and not Coop.fall:
			e.hp = maxi(1, e.hp)     # a copy: it falls when the host's does
			return
		Coop.I.fell(e)
		if G.U and is_same(G.U.boss_e, e):
			G.U.boss_bar(null)
	e.dead = true
	e.dt = 0.0
	e.a = null
	e.dash = null
	e.fx = {}
	clear_tele(e)
	if quiet:
		burst(e.x, 1, e.z, 12, 0xb48cff, 4, {"life": 0.5, "gr": 2})
		check_fight()
		return
	var boss: bool = G.truthy(e.d.get("boss", 0))
	var co := Coop.on           # 同道共战 gives nothing to keep
	if not e.spar and not co:
		Saga.count("kills")
		# Kill counts feed the bounty board.
		var kc: Dictionary = G.S.get("kc", {})
		kc[e.k] = int(kc.get(e.k, 0)) + 1
		G.S["kc"] = kc
		if boss and not e.has("depth"):
			Saga.boss_down(e.k)
		var lust := Saga.boon_n("shizhan")
		if lust > 0 and not P.dead:
			G.S.hp = minf(G.S.mhp, G.S.hp + G.S.mhp * 0.04 * lust)
		G.S.xp += int(e.d.xp)
		var s := 40 if boss else ri(1, 4)
		G.S.silver += s
		_eng_open()
		if eng != null:
			eng.kills += 1
			eng.silver += s
			eng.boss = eng.boss or boss
			eng.big = eng.big or boss or G.truthy(e.get("elite", false))
		num(e.x, 1.4, e.z, "+" + str(s) + "两", "g")
		burst(e.x, 1, e.z, 6, 0xffd040, 5, {"life": 0.6, "gr": -12, "up": 4})
		drop_coins(e.x, e.z, 7 if boss else ri(1, 3))
		drop_for(e)
	if not boss and not e.spar and not co and randf() < 0.24:
		spawn_orb(e.x, e.z)
	if not e.spar and not co:
		loot_books(e)
	if not co and not e.spar:
		cave_kill(e)
		if e.chief != "":
			chief_down(e)
	hitstop(0.08, e)
	shake(0.9 if boss else 0.45)
	sfx("kill")
	burst(e.x, 1, e.z, 60 if boss else 22, 0xffffff, 12 if boss else 8, {"life": 0.6, "gr": -6})
	if boss:
		if not quiet:
			cine(e.x, e.z, 1.3, "胜负已分", Color(1.0, 0.95, 0.8), str(e.d.n).split(" ")[-1], 1.7)
		slowmo(1.6, 0.22); flash(0.5); impact(1, 0.85); punch(1); sfx("boom"); shock(e.x, e.z, 9, 0xffffff, 0.6)
	else:
		punch(0.3)
	if co:
		return
	check_level()
	check_fight()
	G.save_soon()

# ---- poison --------------------------------------------------------------------------
func poison_e(e: Dictionary, dps: float, t: float, bod := false) -> void:
	if e.dead:
		return
	if e.get("uk", "") == "hero":
		e.pzn = now + minf(t, 4.0)       # their game keeps the poison; this is for 万蛊噬心
		Coop.I.pv.afflict_hero(e, "poison", t, dps)
		return
	if e.get("uk", "") == "struct":
		return
	if Coop.on:
		Coop.I.afflicted(e, "poison", t, dps, bod)
	var o = e.fx.get("poison")
	if o and o.dps > dps and o.t > t * 0.5:
		o.t = maxf(o.t, t)
		return
	e.fx["poison"] = {"t": t, "dps": dps, "tk": 0.5, "bd": bod or (o != null and o.bd)}
	if o == null:
		_fx_pop(e, "poison")

func add_cloud(x: float, z: float, r: float, t: float, dps: float) -> void:
	var c := {"k": "cloud", "x": x, "z": z, "r": r, "t": t, "m0": t, "dps": dps, "tk": 0.0, "pk": 0.0, "l": t}
	CLOUDS.append(c)
	fx_lo.add(c)
	shock_base(x, z, r, 0x9aff5a, 0.5)

func upd_poison(dt: float) -> void:
	for i in range(CLOUDS.size() - 1, -1, -1):
		var c: Dictionary = CLOUDS[i]
		c.t -= dt
		c.pk -= dt
		if c.pk <= 0:
			c.pk = 0.09
			var a := rand(0, TAU)
			var rr: float = sqrt(randf()) * c.r
			burst(c.x + cos(a) * rr, 0.3, c.z + sin(a) * rr, 2, 0x8aff4a, 1.2, {"life": 1.1, "gr": 1.2, "up": 0.8})
		c.tk -= dt
		if c.tk <= 0:
			c.tk = 0.5
			for e in EN:
				if e.dead or (e.spar and fight == null):
					continue
				if hyp(e.x - c.x, e.z - c.z) < c.r + e.rad:
					poison_e(e, c.dps, 2.5)
		if c.t <= 0:
			CLOUDS.remove_at(i)
	upd_status(dt)
	upd_hazards(dt)

# ---- 拳拳到肉: weight, 气绝 and 处决, 拼招 ------------------------------------------------------
const HP_MOB := 2.5
const HP_BOSS := 1.6            # a friendly bout with a master
## A boss met in earnest: [health, damage, wind-up, pace, rest], by difficulty. The warnings stay
## readable; what goes is the time to stand about between them.
const MVP := [[3.4, 1.15, 1.0, 1.05, 0.9], [5.4, 1.35, 0.95, 1.1, 0.75], [6.2, 1.45, 0.92, 1.15, 0.65]]
## A story boss met in earnest is an MVP: three to five minutes of fighting. [health by difficulty], and
## against so much of it, what breaks its guard, winds it, and what a 处决 takes, as shares of it.
const LONG_HP := [40.0, 36.0, 31.5]
const LONG_GRIT := 0.03
const LONG_SG := 0.09
const LONG_EXE := 0.05
const Tactics := preload("res://scripts/boss_tactics.gd")
## The same for a boss whose strength its wave or its floor of the cave already sets.
const SET_HP := [2.4, 3.2, 3.6]
## What a boss or a 头目 is measured against, so that neither melts before a hero who has outgrown it:
## the health of a 头目 at the first level, the share of a hero's life its heaviest blow is after,
## and how closely its health keeps up with the hero's power.
const CHIEF_HP := 250.0
const CHIEF_BLOW := 0.15
const BOSS_BLOW := 0.145
const KEEP_UP := 0.95
const GRIT := 0.07               # the share of its health that must go before its guard breaks (破防)
const GUARD := 6.0               # 霸体: seconds after that, or after 气绝, in which it cannot be broken again
const FLURRY := [1, 2, 3]        # how many blows a boss may string on to one, by stage
## blunt weapons and fist arts wind a foe faster
const SG_W := {"staff": 1.6, "glaive": 1.3, "palm": 1.5, "fuhu": 1.5, "lie": 1.6, "bell": 1.4, "fanyin": 1.4, "xuan": 1.4, "zhi": 1.3}
const EXE_T := 0.86          # how long a 处决 lasts (game time)

## a boss, or a map's 头目: it is not thrown about or kept off its feet
static func major(e: Dictionary) -> bool:
	return G.truthy(e.d.get("boss", 0)) or str(e.get("chief", "")) != ""

## How hard the hero hits: attack as worn (without what an art lends for a while), and how far the
## weapon in hand and the arts on the bar have been trained.
static func hero_power() -> float:
	var arts := 0.0
	var n := 0
	for k in G.S.sk:
		if D.SK.has(k):
			arts += G.sk_mul(k) / (1.0 - (G.slv(k) - 1) * 0.035)      # trained arts also come back sooner
			n += 1
	var hand: float = G.sk_mul(G.wc_cur())
	return maxf(10.0, (float(G.S.atk) + G.eq_sum("atk")) * (hand + (arts / n if n > 0 else hand)) * 0.5)

## The raw strength of a blow that would take all the life of a hero of this level in fitting gear.
static func hero_life() -> float:
	var lv := float(G.S.lv) - 1.0
	return (130.0 + 17.0 * lv) * (1.1 + 0.03 * lv)

static func top_blow(row: Dictionary) -> float:
	var top := 1.0
	for a in row.atks:
		top = maxf(top, float(a.get("d", 0)))
	return top

## [health, damage] a story boss gains against a hero stronger than the one it was made for.
static func match_hero(row: Dictionary) -> Vector2:
	return Vector2(maxf(1.0, pow(hero_power() / (float(row.hp) / 36.0), KEEP_UP)),
		maxf(1.0, BOSS_BLOW * hero_life() / top_blow(row)))

## 霸体: back on its feet, and not to be broken again for a while.
func steady(e: Dictionary) -> void:
	if not e.mvp or e.dead:
		return
	e.poise = 0.0
	e.guard = GUARD
	num(e.x, 2.9 * sc_of(e), e.z, "霸体", "t")
	if not G.truthy(G.S.f.get("t_grit")):
		G.S.f.t_grit = 1
		toast("霸体！刚破防或气绝过的强敌，几秒内打不断。先闪开红圈，掐准时机拼黄圈。", 5)
	shock(e.x, e.z, 2.4, 0xffb84d, 0.4)

func blood_on() -> bool:
	return G.S.get("blood", true) != false

func _splat(x: float, z: float, r: float) -> void:
	var pts := []
	for i in 4:
		pts.append([rand(-r, r), rand(-r, r) * 0.6, rand(0.12, 0.3) * (1.0 + r)])
	fx_lo.add({"k": "splat", "x": x, "z": z, "pts": pts, "l": 7.0})

## flesh bleeds along the cut; armour and spirits only throw sparks
func blood(e: Dictionary, nx: float, nz: float, heavy: bool) -> void:
	if not blood_on() or not bleeds(e):
		return
	var sc := sc_of(e)
	burst(e.x, 1.1 * sc, e.z, 14 if heavy else 6, 0xb01018, 7 if heavy else 4, {"life": 0.45, "gr": -16, "dx": nx * 5, "dz": nz * 5})
	if heavy or randf() < 0.35:
		_splat(e.x + nx * rand(0.4, 1.2), e.z + nz * rand(0.4, 1.2), 0.6 if heavy else 0.35)

func _attackers(me: Dictionary) -> int:
	var n := 0
	for x in EN:
		if not x.dead and x.id != me.id and (x.st == "wind" or x.dash != null):
			n += 1
	return n

## each blow fills the 气绝 bar; full, the foe reels and can be finished
func _stagger(e: Dictionary, di: int, sk: String, heavy: bool) -> void:
	if e.dead or e.daze > 0 or e.hp <= 0:
		return
	e.sgT = 0.0
	if e.guard > 0:
		di = ceili(di * 0.35)
	e.sg += di * float(SG_W.get(sk, 1.0)) * (1.5 if heavy else 1.0) * (1.0 + 0.25 * Saga.boon_n("poshi"))
	if e.sg >= e.sgm:
		daze(e)

## only elites and bosses get a 处决; the rank and file just reel
func can_exe(e: Dictionary) -> bool:
	return G.truthy(e.get("elite", false)) or G.truthy(e.d.get("boss", 0))

func daze(e: Dictionary, sec := 0.0) -> void:
	var boss := major(e)
	e.sg = e.sgm
	e.ult = false
	e.daze = sec if sec > 0.0 else 3.0 if boss else (4.5 if e.elite else 2.6)
	e.stun = maxf(e.stun, e.daze)
	e.st = "chase"; e.a = null; e.dash = null
	clear_tele(e)
	num(e.x, 2.7 * sc_of(e), e.z, "气绝", "fx_stun")
	if e.get("shell", false):
		e.shell = false
		num(e.x, 3.3 * sc_of(e), e.z, "甲碎", "fx_break")
		burst(e.x, 1.2, e.z, 26, 0xc8c8d0, 9, {"life": 0.6, "gr": -12})
		sfx("boom")
	shock(e.x, e.z, 2.2, 0xffe05a, 0.4)
	sfx("parry")
	if can_exe(e) and not G.truthy(G.S.f.get("t_exe")):
		G.S.f.t_exe = 1
		toast("敌人气绝了！趁他头晕眼花，靠近按攻击键处决。拳、棍打得人气绝最快。", 5)

func _stagger_tick(e: Dictionary, dt: float) -> void:
	if e.daze > 0:
		e.daze -= dt
		e.stun = maxf(e.stun, 0.08)
		if e.daze <= 0:
			e.sg = 0.0
			steady(e)
		return
	e.sgT += dt
	if e.sgT > 3.0 and e.sg > 0:
		e.sg = maxf(0.0, e.sg - e.sgm * 0.3 * dt)

## thrown hard into a wall, a tree, a rock
func _wall_slam(e: Dictionary) -> void:
	e.wallcd = 1.2
	e.kx *= -0.25
	e.kz *= -0.25
	e.stun = maxf(e.stun, 0.7)
	var sc := sc_of(e)
	burst(e.x, 0.9 * sc, e.z, 16, 0xd8c8a8, 6, {"life": 0.5, "gr": -8})
	shock(e.x, e.z, 1.4, 0xfff0c8, 0.25)
	num(e.x, 2.5 * sc, e.z, "撞！", "t")
	shake(0.4); hitstop(0.08, e); sfx("thump"); A.hit(true)
	e.sg += e.sgm * 0.25
	var d := maxi(1, int(round(G.ATK() * 0.7)))
	e.hp -= d
	e.flash = 0.11
	e.hpshow = true
	num(e.x, 1.9 * sc, e.z, d, "")
	if e.hp <= 0:
		kill_enemy(e)
	elif e.sg >= e.sgm and e.daze <= 0:
		daze(e)

const CLASH_MVP := 0.15          # a boss's or a 头目's blow must be met on time; swinging away will not turn it
## 拼招: a swing thrown as the foe's blow lands knocks it aside
func try_clash(e: Dictionary) -> bool:
	if e.get("ally", false):
		return false
	if P.dead or P.roll > 0 or now - P.swT > (CLASH_MVP if e.mvp else 0.26) or not in_view(e):
		return false
	var dx: float = e.x - P.x
	var dz: float = e.z - P.z
	var d := maxf(hyp(dx, dz), 0.001)
	if (dx * sin(P.face) + dz * cos(P.face)) / d < 0.1:
		return false          # it came from behind
	P.swT = -9.0
	G.practice("clash")
	var mx: float = (P.x + e.x) * 0.5
	var mz: float = (P.z + e.z) * 0.5
	sparks(mx, 1.2, mz, 30, 0xfff0a0, 18, -dx / d, -dz / d)
	sparks(mx, 1.2, mz, 30, 0xffffff, 14, dx / d, dz / d)
	shock(mx, mz, 2.0, 0xfff0a0, 0.3, 1.1)
	num(P.x, 2.5, P.z, "拼招！", "c")
	sfx("parry"); sfx("clang"); shake(0.5); hitstop(0.08, e); slowmo(0.3, 0.3); punch(0.6); flash(0.25); buzz(25)
	if not G.truthy(G.S.f.get("t_cl")):
		G.S.f.t_cl = 1
		toast("拼招！黄色范围的招，都可以这样迎着出手顶回去；红色范围的只能闪开。", 5)
	G.S.qi = mini(G.S.mqi, G.S.qi + 10)
	P.inv = maxf(P.inv, 0.35)
	clash_on(e, dx / d, dz / d)
	if Coop.on:
		Coop.I.clashed(e, dx / d, dz / d)
	return true

## the enemy's side of a 拼招: thrown back along (dx, dz), its 气绝 bar filling
func clash_on(e: Dictionary, dx: float, dz: float) -> void:
	var boss := major(e)
	e.st = "chase"; e.a = null
	clear_tele(e)
	e.cd = maxf(e.cd, 0.8)
	e.stun = maxf(e.stun, 0.5 if boss else 0.9)
	e.kx += dx * (3.0 if boss else 7.0)
	e.kz += dz * (3.0 if boss else 7.0)
	e.hpshow = true
	e.sg += e.sgm * (0.2 if e.mvp else 0.25 if boss else 0.45)
	if e.sg >= e.sgm and e.daze <= 0:
		daze(e)

# ---- 处决 ------------------------------------------------------------------------------------
func try_exec() -> bool:
	if busy() or fight_locked():
		return false
	var best = null
	var bd := 3.4
	for e in EN:
		if e.dead or e.daze <= 0 or not can_exe(e) or not in_view(e):
			continue
		var d: float = hyp(e.x - P.x, e.z - P.z) - e.rad
		if d < bd:
			bd = d
			best = e
	if best == null:
		return false
	var e: Dictionary = best
	var dx: float = e.x - P.x
	var dz: float = e.z - P.z
	var d := maxf(hyp(dx, dz), 0.001)
	P.face = atan2(dx, dz)
	P.atk = -1
	P.exe = {"e": e, "t": 0.0, "n": 0, "x0": P.x, "z0": P.z, "x1": e.x - dx / d * (1.25 + e.rad), "z1": e.z - dz / d * (1.25 + e.rad)}
	P.inv = EXE_T + 0.5
	e.daze = EXE_T + 0.6
	e.stun = e.daze
	if Coop.on:
		Coop.I.held(e, EXE_T + 0.6)
	sfx("skill")
	Saga.count("exe")
	cine(e.x, e.z, EXE_T + 0.25, "处决", D.col(D.WC[G.wc_cur()].col))
	return true

func fight_locked() -> bool:
	return false

func upd_exec(dt: float) -> void:
	var X: Dictionary = P.exe
	var e: Dictionary = X.e
	var ch := player_ch
	X.t += dt
	var t: float = X.t
	var k := clampf(t / 0.14, 0.0, 1.0)
	P.x = lerpf(X.x0, X.x1, k)
	P.z = lerpf(X.z0, X.z1, k)
	P.kx = 0.0; P.kz = 0.0
	var dx: float = e.x - P.x
	var dz: float = e.z - P.z
	var d := maxf(hyp(dx, dz), 0.001)
	var nx := dx / d
	var nz := dz / d
	if not e.dead:
		P.face = atan2(dx, dz)
	# three beats: cut, cut back, then the blow that ends it
	var beats := [0.16, 0.34, 0.6]
	if X.n < 3 and t >= beats[X.n]:
		X.n += 1
		if e.dead:
			pass
		elif X.n < 3:
			var side := 1.0 if X.n == 1 else -1.0
			slash(P.x, P.z, P.face, 0.5, 2.6, 2.2, D.WC[G.wc_cur()].trail, 1.1, 0.14, 2.6 * side)
			hit_e(e, G.ATK() * 0.7, 0.5, nx, nz, false, {"exe": true, "hs": 0.07, "sk": G.wc_cur()})
			sfx("cut")
		else:
			var boss := major(e)
			var dmg: float = e.mhp * (LONG_EXE if e.long else 0.12) if boss else (e.mhp * 0.35 if e.elite else float(e.hp))
			slash(P.x, P.z, P.face, 0.5, 2.7, 2.4, 0xfff4d8, 1.1, 0.16, 3.0)
			shock(e.x, e.z, 3.0, 0xffffff, 0.4)
			slowmo(0.35, 0.22); flash(0.35); punch(1.0); impact(0.8); shake(0.8); buzz(45)
			if blood_on() and bleeds(e):
				burst(e.x, 1.2 * sc_of(e), e.z, 34, 0xb01018, 10, {"life": 0.6, "gr": -14, "dx": nx * 7, "dz": nz * 7})
				_splat(e.x + nx, e.z + nz, 1.0)
			e.daze = 0.0
			e.sg = 0.0
			e.sgm *= 1.25          # harder to wind a second time
			e.stun = 0.6
			steady(e)
			if Coop.on:
				Coop.I.exe_done(e)
			hit_e(e, dmg, 18 if not boss else 6, nx, nz, true, {"exe": true, "exact": true, "hs": 0.16, "sk": G.wc_cur()})
			sfx("boom"); sfx("thump")
			G.S.qi = mini(G.S.mqi, G.S.qi + 15)
			G.S.hp = mini(G.S.mhp, int(G.S.hp + G.S.mhp * 0.04))
	# the pose for each beat
	if t < beats[0]:
		ch.act = {"ty": "wind", "p": t / beats[0], "dir": 1}
		ch.mv = 1.0
	elif t < beats[1]:
		ch.act = {"ty": "slash", "p": clampf((t - beats[0]) / 0.16, 0.0, 1.0), "dir": 1}
	elif t < beats[2]:
		var q: float = (t - beats[1]) / (beats[2] - beats[1])
		ch.act = {"ty": "slash", "p": clampf(q * 1.6, 0.0, 1.0), "dir": -1} if q < 0.55 else {"ty": "wind", "p": (q - 0.55) / 0.45, "dir": 1}
		ch.lift = sin(clampf((q - 0.4) / 0.6, 0.0, 1.0) * PI * 0.5) * 0.7
	else:
		var q2: float = clampf((t - beats[2]) / 0.2, 0.0, 1.0)
		ch.act = {"ty": "heavy", "p": 0.55 + q2 * 0.45, "dir": 1}
		ch.lift = maxf(0.0, 0.7 * (1.0 - q2 * 2.5))
	if t >= EXE_T:
		P.exe = null
		ch.lift = 0.0
		P.inv = maxf(P.inv, 0.4)
	_sync_p()

# ---- the ground a boss is fought on -----------------------------------------------------------
## Three stone pillars stand round it. They stop blades and arrows, and a boss that charges into
## one breaks it and is left reeling. None grows back before the fight is over.
func raise_pillars(cx: float, cz: float) -> void:
	drop_pillars()
	for an: float in Tactics.PILLARS:
		var x := cx + sin(an) * Tactics.PILLAR_OUT
		var z := cz + cos(an) * Tactics.PILLAR_OUT
		if hyp(x, z) > AR - 2.0 or ways.solid_at(x, z, Tactics.PILLAR_R + 0.9) or hyp(x - P.x, z - P.z) < 2.0:
			continue
		var col := {"x": x, "z": z, "r": Tactics.PILLAR_R}
		COL.append(col)
		pillars.append({"x": x, "z": z, "col": col, "node": call("prop", "column", x, z)})
		burst(x, 0.3, z, 14, 0xc8b898, 4, {"life": 0.5, "flat": true, "gr": 0})
	ways.forget()

func _fell_pillar(q: Dictionary, broken: bool) -> void:
	pillars.erase(q)
	COL.erase(q.col)
	ways.forget()
	if is_instance_valid(q.node):
		if get("TALL") is Array:
			get("TALL").erase(q.node)
		q.node.queue_free()
	burst(q.x, 0.8, q.z, 34 if broken else 12, 0xb8ac98, 8 if broken else 3, {"life": 0.7, "gr": -12})
	if broken:
		shock(q.x, q.z, 2.6, 0xd8c8a8, 0.35)
		crack(q.x, q.z, 1.6)

func drop_pillars() -> void:
	for q in pillars.duplicate():
		_fell_pillar(q, false)

func pillar_at(x: float, z: float, r: float):
	for q in pillars:
		if hyp(q.x - x, q.z - z) < Tactics.PILLAR_R + r:
			return q
	return null

func pillar_between(ax: float, az: float, bx: float, bz: float) -> bool:
	for q in pillars:
		var c := Vector2(q.x, q.z)
		if Geometry2D.get_closest_point_to_segment(c, Vector2(ax, az), Vector2(bx, bz)).distance_to(c) < Tactics.PILLAR_R + 0.1:
			return true
	return false

func _ran_into(e: Dictionary, q: Dictionary) -> void:
	_fell_pillar(q, true)
	e.dash = null
	e.a = null
	e.st = "chase"
	clear_tele(e)
	e.kx = -sin(e.face) * 5.0
	e.kz = -cos(e.face) * 5.0
	e.stun = maxf(e.stun, Tactics.DASHED)
	e.sg = minf(e.sgm * 0.95, e.sg + e.sgm * 0.2)
	num(e.x, 2.7 * sc_of(e), e.z, "撞柱！", "t")
	shake(0.8); sfx("boom"); sfx("thump")
	teach("t_post", "撞柱！引强敌突进撞上石柱，他会晕上一阵。石柱撞碎一根少一根。")

## 绝招: once, with little left, a story boss puts everything into one last display.
func _last_stand(e: Dictionary) -> void:
	e.hadUlt = true
	var top := 10
	for a in e.d.atks:
		top = maxi(top, int(a.get("d", 0)))
	e.dash = null
	clear_tele(e)
	e.ult = true
	e.iv = 1.2
	e.stun = 0.0
	e.sg = 0.0
	e.waitT = 0.0
	e.sumCd = 40.0
	shock(e.x, e.z, 7.0, 0xff4a3a, 0.6)
	shake(0.7); sfx("thump")
	cine(e.x, e.z, 0.9, "绝招", D.col(0xff4a3a), str(e.d.n).split(" ")[-1], 1.3)
	teach("t_ult", "绝招！先退出红圈，再冲进绿圈，最后再闪开一次。招一使完，他就力竭跪地。")
	begin_wind(e, Tactics.last_stand(top), e.face, e.x, e.z, null)

## What follows on this blow, if anything does. The host's game decides, and tells the others.
func _then(e: Dictionary, a: Dictionary) -> void:
	if a.get("spent", false):
		e.ult = false
		if not e.get("remote", false):
			daze(e, Tactics.KNEEL)
			num(e.x, 3.3 * sc_of(e), e.z, "力竭", "t")
		return
	if e.get("remote", false) or not a.has("then"):
		return
	begin_wind(e, a.then, e.face, e.x, e.z, null)

## Those it called are coming on: it springs back out of their way.
func _stand_back(e: Dictionary) -> void:
	e.waitT = Tactics.WAIT
	var F := foe_of(e)
	var away := Vector2(e.x - F.x, e.z - F.z)
	away = away.normalized() if away.length() > 0.1 else Vector2(-sin(e.face), -cos(e.face))
	var to: Vector2 = ways.open_spot(e.x + away.x * 6.0, e.z + away.y * 6.0)
	shock(e.x, e.z, 2.0, 0xff9a5a, 0.4)
	if to.length() < AR - 1.0:
		e.x = to.x
		e.z = to.y
	burst(e.x, 0.4, e.z, 14, 0xd8c8a8, 4, {"life": 0.4, "flat": true, "gr": 0})
	sfx("dodge")

## A heavy blow is over and the body has not recovered: the time to strike back.
func open(e: Dictionary) -> bool:
	return e.mvp and e.st == "rec" and e.a != null and e.echo <= 0.0 and Tactics.heavy(e.a)

## How a boss fares can be read off its body, without a look at the bar: cracks and sparks with
## two thirds of its health left, smoke and a limp with one third.
func _hurt_tick(e: Dictionary, dt: float) -> void:
	var n := 2 if e.hp <= e.mhp / 3.0 else 1 if e.hp <= e.mhp * 2.0 / 3.0 else 0
	if n > int(e.hurtN):
		e.hurtN = n
		e.ch.wound = n
		sparks(e.x, 1.2 * sc_of(e), e.z, 24, 0xffb050, 10, 0, 1)
		sfx("clang")
	if e.hurtN == 0:
		return
	e.hurtT -= dt
	if e.hurtT <= 0.0:
		e.hurtT = rand(0.5, 1.1) if e.hurtN == 1 else rand(0.25, 0.45)
		var sc := sc_of(e)
		burst(e.x + rand(-0.3, 0.3), rand(0.7, 1.6) * sc, e.z, 3, 0xffb850, 3, {"life": 0.35, "gr": -8})
		if e.hurtN == 2:
			burst(e.x + rand(-0.3, 0.3), 1.5 * sc, e.z, 3, 0x3a3034, 1, {"life": 0.9, "gr": 2, "up": 2, "flat": true})

# ---- 首领三重 and 精英 traits ---------------------------------------------------------------
## sect masters call their sect's spirit against you from the second stage on
const BOSS_SPIRIT := {
	"he": {"kind": "crane", "sect": "武当", "sh": "cone", "r": 7.0, "a": 130, "w": 1.0},
	"liu": {"kind": "tail", "sect": "血蝎教", "sh": "spot", "r": 2.7, "w": 0.9},
	"huo": {"kind": "wdragon", "sect": "怒涛刀堂", "sh": "line", "len": 12.0, "wd": 3.2, "w": 1.0},
	"yang": {"kind": "sdragon", "sect": "杨家枪", "sh": "line", "len": 14.0, "wd": 1.9, "w": 0.85},
	"liaochen": {"kind": "tiger", "sect": "少林", "sh": "spot", "r": 3.5, "w": 1.0},
	"gu": {"kind": "eagle", "sect": "华山", "sh": "line", "len": 13.0, "wd": 2.0, "w": 0.9},
	"ge": {"kind": "monkey", "sect": "丐帮", "sh": "spot", "r": 3.6, "w": 1.0},
	"tangqi": {"kind": "wasps", "sect": "唐门", "sh": "spot", "r": 3.2, "w": 0.95},
	"nie": {"kind": "wolf", "sect": "昆仑", "sh": "spot", "r": 3.6, "w": 1.0},
}

func _boss_stage(e: Dictionary) -> void:
	e.stage += 1
	e.strung = 0
	var n: int = e.stage
	var col = 0xffa040 if n == 2 else 0xff4a3a
	var nm: String = str(e.d.n).split(" ")[-1] if e.chief == "" else Wilds.chief_name(e.chief)
	e.iv = 1.2
	e.waitT = 0.0
	e.poise = 0.0
	e.guard = GUARD
	e.stun = 0.0; e.daze = 0.0; e.sg = 0.0
	e.dash = null; e.a = null
	e.st = "rec"; e.t = 1.0
	clear_tele(e)
	e.spk = 1.1 if n == 2 else 1.22
	e.cdk = 0.85 if n == 2 else 0.7
	if e.mvp:
		e.spk *= float(MVP[G.diff()][3])
		e.cdk *= float(MVP[G.diff()][4])
	var top := 10
	var arc = null
	for a in e.d.atks:
		if a.has("d"):
			top = maxi(top, int(a.d))
		if a.ty == "arc" and arc == null:
			arc = a
	var tip := ""
	var lesson := str(Tactics.LESSON.get(e.chief, "")) if e.chief != "" else ""
	if e.mvp and e.chief == "" and n == 2:
		# 回环: where the first stage's slam could be waited out, a second blow now falls
		var slams: Array = e.d.atks.filter(func(x): return x.ty == "slam")
		if slams.is_empty():
			slams = [{"ty": "slam", "r": 4.0, "w": 0.95, "rec": 0.9, "d": int(round(top * 1.05))}]
			e.d.atks.append(slams[0])
		for s in slams:
			s.then = Tactics.ring_after(s)
	if n == 2:
		if lesson == "ring":
			tip = nm + "杀性大起，剑雨漫天：看准地上的圈再走。"
		elif BOSS_SPIRIT.has(e.k):
			var sp: Dictionary = BOSS_SPIRIT[e.k].duplicate()
			sp.ty = "spirit"
			sp.rec = 0.9
			sp.d = int(round(top * 1.35))
			e.d.atks.append(sp)
			tip = nm + "唤出了" + AO[sp.sect][0] + "！地上的红圈拼不得，只能闪开。"
		elif arc != null:
			var fl: Dictionary = arc.duplicate()
			fl.ch = 2
			e.d.atks.append(fl)
			tip = nm + "使出连斩：一连三刀，黄圈可以一刀一刀拼回去。"
		if e.mvp:
			# 剑雨: the ground itself is no longer safe to stand on
			e.d.atks.push_front({"ty": "blast", "r": 2.1, "w": 1.05, "rec": 0.7, "n": 5, "d": int(round(top * 0.9)), "col": col})
	else:
		if e.mvp and not e.d.atks.any(func(x): return x.ty == "summon"):
			e.d.atks.append({"ty": "summon", "k": "scorpion" if e.k == "shen" else "bandit", "w": 0.7, "rec": 0.8})
		for a in e.d.atks:
			if a.has("d"):
				a.d = int(round(a.d * 1.15))
		e.d.atks.append({"ty": "nova", "r": 3.0, "w": 0.9, "rec": 1.0, "d": int(round(top * 0.9))})
		if e.mvp and arc != null and not e.d.atks.any(func(x): return x.has("ch")):
			var cuts: Dictionary = arc.duplicate()
			cuts.ch = 2
			e.d.atks.append(cuts)
		tip = nm + "背水一战：出手更快更重，还会向四面放出剑气。"
	e.ch.aura = D.col(col)
	shock(e.x, e.z, 7.0, col, 0.6); shock(e.x, e.z, 4.0, 0xffffff, 0.4)
	burst(e.x, 1.2, e.z, 60, col, 11, {"life": 0.8, "gr": 2, "up": 4})
	flash(0.3); shake(0.8); slowmo(0.6, 0.3); buzz(50)
	sfx("boom"); sfx("thump")
	# the surge throws you back, unhurt
	var dx: float = P.x - e.x
	var dz: float = P.z - e.z
	var d := maxf(hyp(dx, dz), 0.001)
	if d < 7.0:
		P.kx += dx / d * 16.0
		P.kz += dz / d * 16.0
	P.inv = maxf(P.inv, 1.0)
	if e.long and not P.dead:
		var back := int(G.S.mhp * float(Tactics.BREATH[e.intensity]))
		G.S.hp = mini(G.S.mhp, int(G.S.hp) + back)
		num(P.x, 2.4, P.z, "+%d" % back, "h")
	num(e.x, 3.2 * sc_of(e), e.z, "第二重" if n == 2 else "第三重", "t")
	cine(e.x, e.z, 0.9, "真气暴涨" if n == 2 else "背水一战", D.col(col), nm, 1.6)
	if tip != "":
		toast(tip, 4.5)
	if Coop.on:
		Coop.I.staged(e)

## A boss will not be worn down from afar: it crosses the ground in one bound, lands a step
## short of the hero, and only then winds up, so the blow can still be read.
func _boss_leap(e: Dictionary, x: float, z: float) -> void:
	e.farT = 0.0
	var back := Vector2(e.x - x, e.z - z).normalized()
	var to: Vector2 = ways.open_spot(x + back.x * 2.6 * sc_of(e), z + back.y * 2.6 * sc_of(e))
	shock(e.x, e.z, 2.0, 0xff9a5a, 0.4)
	burst(e.x, 1.0, e.z, 14, 0xffb070, 5, {"life": 0.4, "gr": 0})
	e.x = to.x
	e.z = to.y
	e.face = atan2(-back.x, -back.y)
	shock(e.x, e.z, 3.0, 0xff9a5a, 0.45)
	burst(e.x, 1.0, e.z, 18, 0xffb070, 6, {"life": 0.4, "gr": 0})
	sfx("dash")
	e.cd = 0.25
	e.way = null
	e.wayT = 0.0

## elite -> [mark, colour, what to expect]
const TRAIT := {
	"swift": ["迅", 0x7ae8ff, "【迅】身法极快，出手更密。"],
	"armor": ["甲", 0xc8c8d0, "【甲】一身硬甲，伤害大减；打到气绝，甲就碎了。"],
	"rage": ["狂", 0xff5a3a, "【狂】血量见底时发狂，更快更狠。"],
	"poison": ["毒", 0x8cff4a, "【毒】走过之处留下毒潭，别踩。"],
	"frost": ["寒", 0xa8e0ff, "【寒】走过之处结出寒冰，踩上去寸步难行。"],
	"fire": ["火", 0xff8a2e, "【火】走过之处燃起火焰，别踩。"],
}

func _elite_trait(e: Dictionary, want: String) -> void:
	var ks := TRAIT.keys()
	var k: String = want if TRAIT.has(want) else ks[ri(0, ks.size() - 1)]
	e.trait = k
	e.d.n = str(e.d.n).replace("精英·", "精英【" + TRAIT[k][0] + "】")
	match k:
		"swift":
			e.spk = 1.35
			e.cdk = minf(e.cdk, 0.65)
		"armor":
			e.shell = true
			e.sgm *= 0.7
		"rage":
			e.raged = false
		_:
			e.hzT = 1.0

func _trait_tick(e: Dictionary, dt: float) -> void:
	match e.trait:
		"rage":
			if not e.raged and e.hp < e.mhp * 0.4:
				e.raged = true
				e.spk = maxf(e.spk, 1.3)
				e.cdk = minf(e.cdk, 0.65)
				for a in e.d.atks:
					if a.has("d"):
						a.d = int(round(a.d * 1.3))
				e.ch.aura = D.col(0xff3a2a)
				num(e.x, 2.9 * sc_of(e), e.z, "发狂", "p")
				shock(e.x, e.z, 3.2, 0xff3a2a, 0.45)
				sfx("warn")
		"poison", "frost", "fire":
			e.hzT -= dt
			if e.hzT <= 0 and e.stun <= 0 and e.born <= 0:
				e.hzT = 1.2
				hazard(e.x, e.z, 1.5, 4.5, e.trait)

func hazard(x: float, z: float, r: float, t: float, k: String) -> void:
	HAZ.append({"x": x, "z": z, "r": r, "t": t, "k": k, "tk": 0.35})
	fx_lo.add({"k": "haz", "x": x, "z": z, "r": r, "col": D.col(TRAIT[k][1]), "l": t})

func upd_hazards(dt: float) -> void:
	P.slowT = maxf(0.0, float(P.get("slowT", 0.0)) - dt)
	for i in range(HAZ.size() - 1, -1, -1):
		var h: Dictionary = HAZ[i]
		h.t -= dt
		h.tk -= dt
		if h.t <= 0:
			HAZ.remove_at(i)
			continue
		if P.dead or hyp(P.x - h.x, P.z - h.z) > h.r:
			continue
		if h.k == "frost":
			P.slowT = 0.5
		if h.tk <= 0 and P.inv <= 0 and P.roll <= 0 and P.dash == null:
			h.tk = 0.6
			var S: Dictionary = G.S
			var dmg := maxi(1, int(round(S.mhp * (0.035 if h.k == "fire" else (0.015 if h.k == "frost" else 0.025)))))
			S.hp = maxi(1, int(S.hp) - dmg)        # a pool wears you down; it never lands the killing blow
			num(P.x, 2.4, P.z, "-" + str(dmg), "p")
			burst(P.x, 0.6, P.z, 6, TRAIT[h.k][1], 3, {"life": 0.4, "gr": 2})

# ---- 奥义: two arts of one sect in a row ----------------------------------------------------
## Cast a second, different art of the same sect within AO_GAP seconds and it becomes an
## 奥义: it hits half again as hard, its status always lands, and the sect's spirit beast
## comes out for one more blow. Sects with three arts can keep the chain going.
const AO_GAP := 4.0
const AO_MUL := 1.5
## sect -> [spirit, drawing, colour, what it does]
const AO := {
	"武当": ["仙鹤", "crane", 0xdff4ff, "仙鹤展翅横扫身前，扫中的敌人眩晕。"],
	"少林": ["猛虎", "tiger", 0xffb040, "猛虎向前扑出，扑中的敌人破甲。"],
	"峨眉": ["冰凤", "phoenix", 0x9fe8ff, "冰凤绕身腾起，四周敌人尽数冰冻。"],
	"血蝎教": ["巨蝎", "tail", 0xff4a5a, "巨蝎尾当头刺落一处，中者中毒又流血。"],
	"怒涛刀堂": ["水龙", "wdragon", 0x5ab8ff, "水龙沿一线奔涌而出，把敌人远远冲开。"],
	"杨家枪": ["银龙", "sdragon", 0xe8f0ff, "银龙随枪直贯一线，又远又狠。"],
	"恒山": ["金莲", "lotus", 0xffd870, "金莲在脚下盛开，回复气血并推开敌人。"],
	"星宿": ["毒蟒", "serpent", 0x9cff5a, "毒蟒盘住一片地方，圈中敌人身中剧毒。"],
	"华山": ["苍鹰", "eagle", 0xc7e0ff, "苍鹰沿一线俯冲而过，抓中的敌人流血、眩晕。"],
	"丐帮": ["金猴", "monkey", 0xffcc5c, "金猴翻着筋斗一棍砸落，一片敌人破甲、眩晕。"],
	"唐门": ["蜂群", "wasps", 0xcc99ff, "机关蜂群扑向一处，圈中的敌人中毒、封穴。"],
	"昆仑": ["雪狼", "wolf", 0xd1edff, "雪狼向前扑出，扑中的敌人尽数冰冻。"],
	"神箭山庄": ["白羽雕", "eagle", 0xd6ea70, "白羽雕沿一线俯冲而过，抓中的敌人破甲、迟缓。"],
}

## seconds left in which casting art k would be an 奥义 (0 when it would not)
func ao_ready(k: String) -> float:
	var c = P.get("chain")
	if c == null or c.k == k or str(D.SECT.get(k, "")) != c.sect:
		return 0.0
	return maxf(0.0, AO_GAP - (now - c.t))

func ao_live(sk: String) -> bool:
	var a = P.get("ao")
	return a != null and sk != "" and a.k == sk and now < a.t

## the other arts of k's sect that are on the bar now
func ao_partners(k: String) -> Array:
	var sect := str(D.SECT.get(k, ""))
	return G.S.sk.filter(func(o): return o != k and str(D.SECT.get(o, "")) == sect) if sect != "" else []

func _ao_tip(k: String, _sect: String) -> void:
	if G.truthy(G.S.f.get("t_ao")) or ao_partners(k).is_empty():
		return
	G.S.f.t_ao = 1
	toast("同门的两招在四秒内先后使出，后一招就化为奥义！看哪个招式按钮亮起光圈。", 5.5)

func start_ao(k: String, sect: String, d: float) -> void:
	var A: Array = AO[sect]
	var col: Color = D.col(A[2])
	G.S.f.t_ao = 1
	Saga.count("ao")
	P.ao = {"k": k, "t": now + d + 2.5}
	P.inv = maxf(P.inv, 0.6)
	var tx: float = P.x + sin(P.face) * 3.5
	var tz: float = P.z + cos(P.face) * 3.5
	var tg = nearest_enemy(7.0)
	if tg != null:
		tx = tg.x; tz = tg.z
	num(P.x, 3.3, P.z, "奥义", "t")
	shock_base(P.x, P.z, 3.6, A[2], 0.5, 0.1)
	burst(P.x, 0.4, P.z, 40, A[2], 8, {"life": 0.7, "gr": 2, "up": 5})
	flash(0.22); slowmo(0.5, 0.3); punch(0.7); buzz(35)
	sfx("boom")
	# a quick close-up as the art is named, then the view opens for the spirit
	cine(tx, tz, 0.55, "奥义·" + A[0], col, sect, 1.5)
	var f: float = P.face
	later(0.2, func(): _spirit(k, sect, tx, tz, f))

func _line_hit(x: float, z: float, face: float, ln: float, hw: float, mul: float, kb: float, o: Dictionary, each := Callable()) -> void:
	var fx_ := sin(face)
	var fz := cos(face)
	for e in EN.duplicate():
		if e.dead:
			continue
		var dx: float = e.x - x
		var dz: float = e.z - z
		var along := dx * fx_ + dz * fz
		var side := absf(dx * fz - dz * fx_)
		if along > -0.5 and along < ln + e.rad and side < hw + e.rad and not blocked(x, z, e.x, e.z):
			hit_e(e, G.ATK() * mul, kb, fx_, fz, true, o)
			if each.is_valid() and not e.dead:
				each.call(e)

## everyone inside a cone in front of the hero; returns those still standing
func _cone_hit(R: float, half: float, mul: float, kb: float, heavy: bool, o: Dictionary) -> Array:
	var out := []
	var fx_ := sin(P.face)
	var fz := cos(P.face)
	for e in EN.duplicate():
		if e.dead:
			continue
		var dx: float = e.x - P.x
		var dz: float = e.z - P.z
		var d := hyp(dx, dz)
		if d > R + e.rad or not in_view(e):
			continue
		if d > 1.2 and absf(ang_d(P.face, atan2(dx, dz))) > half:
			continue
		hit_e(e, G.ATK() * mul, kb, fx_, fz, heavy, o)
		if not e.dead:
			out.append(e)
	return out

func _area_hit(x: float, z: float, R: float, mul: float, kb: float, o: Dictionary, each := Callable(), cone := -1.0, face := 0.0) -> void:
	for e in EN.duplicate():
		if e.dead:
			continue
		var dx: float = e.x - x
		var dz: float = e.z - z
		var d := hyp(dx, dz)
		if d >= R + e.rad or blocked(x, z, e.x, e.z):
			continue
		if cone > 0 and d > 1.2 and absf(ang_d(atan2(dx, dz), face)) > cone:
			continue
		hit_e(e, G.ATK() * mul, kb, dx / maxf(d, 0.001), dz / maxf(d, 0.001), true, o)
		if each.is_valid() and not e.dead:
			each.call(e)

## the spirit beast itself: the picture, then its blow a beat later
func _spirit(k: String, sect: String, tx: float, tz: float, f: float) -> void:
	if P.dead:
		return
	var A: Array = AO[sect]
	var col = A[2]
	var px: float = P.x
	var pz: float = P.z
	var m: float = G.sk_mul(k)
	var o := {"col": col, "hs": 0.12}
	fx_sp.add({"k": "spirit", "kind": A[1], "x": px, "z": pz, "face": f, "tx": tx, "tz": tz, "col": D.col(col), "l": 1.15})
	sfx("skill")
	var at := 0.28
	match sect:
		"武当":
			later(at, func():
				slash(px, pz, f, 1.0, 6.5, 2.4, col, 1.2, 0.3, 1.2)
				_area_hit(px, pz, 6.5, 1.4 * m, 10, o, func(e): afflict(e, "stun", 1.6), 1.25, f))
		"少林":
			var cx := px + sin(f) * 4.6
			var cz := pz + cos(f) * 4.6
			later(at, func():
				shock(cx, cz, 4.0, col, 0.45); crack(cx, cz, 3.2); shake(0.7)
				burst(cx, 0.6, cz, 40, col, 10, {"life": 0.5, "gr": -8})
				_area_hit(cx, cz, 3.4, 1.6 * m, 14, o, func(e): afflict(e, "break", 8.0)))
		"峨眉":
			later(at, func():
				shock(px, pz, 5.6, col, 0.5); shock(px, pz, 3.4, 0xffffff, 0.35)
				burst(px, 1.0, pz, 50, col, 9, {"life": 0.8, "gr": 2, "up": 3})
				_area_hit(px, pz, 5.6, 1.3 * m, 4, o, func(e): afflict(e, "freeze", 2.4)))
		"血蝎教":
			at = 0.5
			later(at, func():
				shock(tx, tz, 2.8, col, 0.4); crack(tx, tz, 2.2); shake(0.8)
				burst(tx, 0.5, tz, 30, 0x8cff4a, 8, {"life": 0.6, "gr": -6})
				_area_hit(tx, tz, 2.5, 2.4 * m, 6, o, func(e):
					afflict(e, "poison", 5.0, G.ATK() * 0.4 * m)
					afflict(e, "bleed", 5.0, G.ATK() * 0.3 * m)))
		"怒涛刀堂":
			for i in 4:
				later(at + i * 0.09, func():
					var d := 2.0 + i * 2.6
					shock(px + sin(f) * d, pz + cos(f) * d, 2.2, col, 0.4)
					burst(px + sin(f) * d, 0.5, pz + cos(f) * d, 14, col, 7, {"life": 0.5, "gr": -9, "up": 5}))
			later(at + 0.1, func(): shake(0.6); _line_hit(px, pz, f, 10.5, 1.5, 1.5 * m, 24, o))
		"杨家枪":
			later(at, func():
				fx_hi.add({"k": "beam", "x": px, "z": pz, "face": f, "len": 12.5, "w": 0.5, "col": D.col(col), "l": 0.3})
				shake(0.5)
				_line_hit(px, pz, f, 12.5, 0.9, 2.0 * m, 6, o, func(e): afflict(e, "bleed", 4.0, G.ATK() * 0.3 * m)))
		"恒山":
			later(at, func():
				var S: Dictionary = G.S
				var h := int(S.mhp * 0.15)
				S.hp = mini(S.mhp, S.hp + h)
				num(P.x, 2.9, P.z, "+" + str(h), "h")
				shock(px, pz, 4.8, col, 0.5)
				_area_hit(px, pz, 4.8, 0.6 * m, 22, o))
		"星宿":
			later(at, func():
				add_cloud(tx, tz, 4.0, 4.0, G.ATK() * 0.3 * m)
				shock(tx, tz, 4.6, col, 0.5)
				_area_hit(tx, tz, 4.6, 0.9 * m, 2, o, func(e): afflict(e, "poison", 6.0, G.ATK() * 0.6 * m)))
		"华山":
			later(at, func():
				fx_hi.add({"k": "beam", "x": px, "z": pz, "face": f, "len": 11.0, "w": 0.7, "col": D.col(col), "l": 0.3})
				shake(0.5)
				_line_hit(px, pz, f, 11.0, 1.5, 1.8 * m, 8, o, func(e):
					afflict(e, "bleed", 4.0, G.ATK() * 0.3 * m)
					afflict(e, "stun", 1.2)))
		"丐帮":
			later(0.5, func():
				shock(tx, tz, 4.2, col, 0.45); crack(tx, tz, 3.0); shake(0.9); sfx("thump")
				burst(tx, 0.6, tz, 34, col, 10, {"life": 0.5, "gr": -8})
				_area_hit(tx, tz, 3.8, 2.0 * m, 12, o, func(e):
					afflict(e, "break", 8.0)
					afflict(e, "stun", 1.2)))
		"唐门":
			later(0.55, func():
				shock(tx, tz, 3.6, col, 0.45)
				burst(tx, 0.8, tz, 30, col, 7, {"life": 0.6, "gr": 0})
				_area_hit(tx, tz, 3.4, 1.4 * m, 2, o, func(e):
					afflict(e, "poison", 6.0, G.ATK() * 0.5 * m)
					afflict(e, "seal", 2.0)))
		"神箭山庄":
			later(at, func():
				fx_hi.add({"k": "beam", "x": px, "z": pz, "face": f, "len": 13.0, "w": 0.6, "col": D.col(col), "l": 0.3})
				shake(0.5)
				_line_hit(px, pz, f, 13.0, 1.5, 1.8 * m, 8, o, func(e):
					afflict(e, "break", 6.0)
					afflict(e, "chill", 3.0)))
		"昆仑":
			var kx := px + sin(f) * 4.6
			var kz := pz + cos(f) * 4.6
			later(at, func():
				shock(kx, kz, 4.2, col, 0.45); shock(kx, kz, 2.6, 0xffffff, 0.3); shake(0.6)
				burst(kx, 0.6, kz, 40, col, 9, {"life": 0.7, "gr": 2, "up": 2})
				_area_hit(kx, kz, 3.8, 1.5 * m, 6, o, func(e): afflict(e, "freeze", 2.6)))

## a short cinematic moment: the camera closes in, bars slide on, a panel names the move
func cine(x: float, z: float, d: float, title: String, col: Color, sub := "", zoom := 1.9) -> void:
	CAMX = {"x": (x + P.x) * 0.5, "z": (z + P.z) * 0.5, "t": 0.0, "d": d, "zoom": zoom, "rot": (0.05 if x >= P.x else -0.05)}
	if G.U:
		G.U.cutin(title, sub, col, d)

# ---- 属性异常: status effects --------------------------------------------------------------
## What arts (and heavy weapon blows) do besides damage. Mixing them:
## three 寒霜 freeze; a heavy blow on ice shatters it (碎冰); fire on ice or cold boils
## off as steam (冰火); fire on poison bursts it onto everyone near (毒爆); 破甲 adds 30%.
const FXK_ := {
	"freeze": ["冰冻", 0x8ce6ff], "seal": ["点穴", 0xffc84a], "stun": ["眩晕", 0xffe05a],
	"burn": ["灼烧", 0xff8a2e], "poison": ["中毒", 0x8cff4a], "bleed": ["流血", 0xff4a4a],
	"chill": ["寒霜", 0xa8e0ff], "break": ["破甲", 0xf0b890],
}
const CONTROL := ["freeze", "seal", "stun"]
## art or weapon -> [kind, seconds, damage per second (× attack), chance per hit]
const FX_ARTS := {
	"arc": ["chill", 4.0, 0.0, 1.0], "juanchao": ["chill", 4.0, 0.0, 0.5],
	"palm": ["stun", 1.4, 0.0, 1.0], "bell": ["stun", 0.9, 0.0, 1.0], "xuan": ["stun", 0.8, 0.0, 0.6],
	"zhi": ["seal", 1.6, 0.0, 1.0], "fly": ["seal", 1.2, 0.0, 0.3],
	"tide": ["burn", 4.0, 0.35, 1.0], "chunyang": ["burn", 5.0, 0.5, 1.0],
	"claw": ["bleed", 4.0, 0.3, 1.0], "star": ["bleed", 3.5, 0.3, 1.0], "qingying": ["bleed", 4.0, 0.3, 1.0],
	"liuyun": ["bleed", 3.0, 0.12, 0.5], "qianxing": ["bleed", 3.0, 0.15, 0.5],
	"lie": ["break", 6.0, 0.0, 1.0], "fuhu": ["break", 6.0, 0.0, 1.0],
	"blade": ["bleed", 3.5, 0.25, 0.35], "glaive": ["break", 5.0, 0.0, 0.35],
	"spear": ["break", 5.0, 0.0, 0.35], "staff": ["stun", 0.8, 0.0, 0.35],
	"guajian": ["bleed", 4.0, 0.3, 1.0], "luoyan": ["break", 5.0, 0.0, 0.5], "pofeng": ["break", 6.0, 0.0, 0.4],
	"xingyu": ["poison", 5.0, 0.3, 1.0], "jili": ["bleed", 3.0, 0.2, 1.0], "hanfeng": ["chill", 4.0, 0.0, 1.0],
	"duanlang": ["break", 6.0, 0.0, 1.0], "chuanlin": ["break", 4.0, 0.0, 1.0],
	"chuanyun": ["break", 4.0, 0.0, 1.0],
}
## arts whose own code applies their status
const FX_OWN := {"fanyin": "stun", "xiegou": "stun", "hanyue": "freeze", "dupalm": "poison", "duwu": "poison", "lianhua": "stun", "binghe": "freeze",
	"xiewei": "poison", "hengsao": "chill", "dubao": "stun", "zuibu": "stun", "binglao": "stun", "jianyu": "chill"}
const FX_TX := {
	"freeze": "冰冻：动弹不得；这时重击可以碎冰，伤害大增。",
	"seal": "点穴：被定在原地，动弹不得。",
	"stun": "眩晕：头昏眼花，一时出不了手。",
	"burn": "灼烧：持续掉血；烧到冰冻的敌人化作冰火，烧到中毒的敌人引发毒爆。",
	"poison": "中毒：持续掉血；再被火烧会毒爆，毒波及四周。",
	"bleed": "流血：持续掉血，最多叠三层，敌人走动时流得更快。",
	"chill": "寒霜：动作变慢，叠满三层就冻住。",
	"break": "破甲：受到的伤害多三成，重甲也更容易打破。",
}

## the status an art brings, "" when none (for the arts page)
static func fx_of(k: String) -> String:
	if FX_ARTS.has(k):
		return FX_ARTS[k][0]
	return FX_OWN.get(k, "")

func fx_from_hit(e: Dictionary, sk: String, heavy: bool) -> void:
	if not FX_ARTS.has(sk) or e.dead:
		return
	if D.WC.has(sk) and not heavy:
		return
	var a: Array = FX_ARTS[sk]
	if randf() > a[3] and not ao_live(sk):
		return
	afflict(e, a[0], a[1], G.ATK() * a[2] * G.sk_mul(sk))

func bleeds(e: Dictionary) -> bool:
	return not is_post(e) and not e.spar and not e.d.get("scorp") and not e.d.get("armor", 0) and not D.LOOK.get(e.k, {}).get("ghost", false)

func _fx_pop(e: Dictionary, k: String) -> void:
	var t: String = FXK_[k][0]
	if k == "chill":
		t += "×" + str(int(e.fx.get("chill", {}).get("n", 1)))
	num(e.x, 2.5 * sc_of(e), e.z, t, "fx_" + k)
	if not G.truthy(G.S.f.get("t_fx")):
		G.S.f.t_fx = 1
		toast("敌人中了属性异常！冰冻时重击可以碎冰，中毒的敌人再被火烧会毒爆。每门武学带什么属性，翻开「志」的武学页就能看到。", 5)

func afflict(e: Dictionary, k: String, sec: float, dps := 0.0) -> void:
	if e.dead or sec <= 0:
		return
	if e.get("uk", "") == "hero":
		Coop.I.pv.afflict_hero(e, k, sec, dps)
		return
	if e.get("uk", "") == "struct":
		return
	if k == "poison":
		poison_e(e, dps, sec)
		return
	if Coop.on:
		Coop.I.afflicted(e, k, sec, dps)
	Coop.depth += 1          # what this status sets off follows from it in every game
	_afflict(e, k, sec, dps)
	Coop.depth -= 1

func _afflict(e: Dictionary, k: String, sec: float, dps := 0.0) -> void:
	var sc := sc_of(e)
	if k == "bleed" and not bleeds(e):
		return
	if k == "poison":
		poison_e(e, dps, sec)
		return
	var boss := major(e)
	if k in CONTROL:
		if e.immune > 0:
			num(e.x, 2.5 * sc, e.z, "抵抗", "t")
			return
		sec *= 0.4 if boss else (0.7 if e.elite else 1.0)
	var had: bool = e.fx.has(k)
	match k:
		"chill":
			if e.fx.has("freeze"):
				return
			e.fx.erase("burn")
			var n := int(e.fx.get("chill", {}).get("n", 0)) + 1
			if n >= 3:
				e.fx.erase("chill")
				afflict(e, "freeze", 2.4)
				return
			e.fx["chill"] = {"t": sec, "n": n}
			burst(e.x, 1.1 * sc, e.z, 8, 0xd8f2ff, 3, {"life": 0.6, "gr": 2})
		"burn":
			if e.fx.has("freeze") or e.fx.has("chill"):
				_steam(e, dps)
				if e.dead:
					return
			if e.fx.has("poison"):
				_toxic_blast(e)
				if e.dead:
					return
			var b: Dictionary = e.fx.get("burn", {})
			e.fx["burn"] = {"t": maxf(sec, b.get("t", 0.0)), "dps": maxf(dps, b.get("dps", 0.0)), "tk": b.get("tk", 0.5)}
		"bleed":
			var b: Dictionary = e.fx.get("bleed", {})
			e.fx["bleed"] = {"t": sec, "n": mini(3, int(b.get("n", 0)) + 1), "dps": maxf(dps, b.get("dps", 0.0)), "tk": b.get("tk", 0.5)}
		"break":
			e.fx["break"] = {"t": maxf(sec, e.fx.get("break", {}).get("t", 0.0))}
			if not had:
				burst(e.x, 1.1 * sc, e.z, 12, 0xc8b8a8, 6, {"life": 0.5, "gr": -12})
				sfx("clang")
		"freeze", "seal", "stun":
			e.fx[k] = {"t": maxf(sec, e.fx.get(k, {}).get("t", 0.0))}
			e.stun = maxf(e.stun, sec)
			e.st = "chase"; e.a = null; e.dash = null
			clear_tele(e)
			if k == "freeze":
				e.fx.erase("burn"); e.fx.erase("chill")
				burst(e.x, 1.1 * sc, e.z, 22, 0xcff4ff, 6, {"life": 0.7, "gr": 2})
				sfx("parry")
			elif k == "seal":
				burst(e.x, 1.2 * sc, e.z, 10, 0xffd060, 4, {"life": 0.5, "gr": 1})
	if not had or k == "chill":
		_fx_pop(e, k)

## a heavy blow on ice: the ice breaks, and the foe with it
func _shatter(e: Dictionary, di: int) -> int:
	var sc := sc_of(e)
	e.fx.erase("freeze")
	e.stun = minf(e.stun, 0.3)
	burst(e.x, 1.1 * sc, e.z, 40, 0xdff6ff, 11, {"life": 0.7, "gr": -10})
	shock(e.x, e.z, 2.4, 0x8ce6ff, 0.4)
	num(e.x, 2.9 * sc, e.z, "碎冰", "fx_shatter")
	sfx("parry"); sfx("boom"); shake(0.5); hitstop(0.08)
	return int(round(di * 1.7)) + int(G.ATK() * 0.8)

## fire on ice or cold: a scalding burst of steam
func _steam(e: Dictionary, dps: float) -> void:
	var sc := sc_of(e)
	e.fx.erase("freeze"); e.fx.erase("chill")
	e.stun = minf(e.stun, 0.2)
	burst(e.x, 1.1 * sc, e.z, 30, 0xf4f4f4, 4, {"life": 1.0, "gr": 3, "up": 2})
	num(e.x, 2.9 * sc, e.z, "冰火", "fx_steam")
	sfx("boom")
	fx_dmg(e, dps * 3.0 + G.ATK() * 1.2, "fx_steam")

## fire on poison: the poison bursts out onto everyone near
func _toxic_blast(e: Dictionary) -> void:
	var o: Dictionary = e.fx.poison
	e.fx.erase("poison")
	var x: float = e.x
	var z: float = e.z
	shock(x, z, 3.4, 0x8cff4a, 0.5)
	burst(x, 0.8, z, 36, 0x8cff4a, 8, {"life": 0.7, "gr": 1})
	burst(x, 0.8, z, 18, 0xff8a2e, 7, {"life": 0.5, "gr": 2})
	num(x, 2.9 * sc_of(e), z, "毒爆", "fx_toxic")
	sfx("boom"); shake(0.45)
	var dmg: float = o.dps * 4.0 + G.ATK() * 0.8
	for f in EN.duplicate():
		if f.dead or (f.spar and fight == null):
			continue
		if hyp(f.x - x, f.z - z) < 3.4 + f.rad:
			if f.id != e.id:
				poison_e(f, o.dps, 4.0)
			fx_dmg(f, dmg * (1.0 if f.id == e.id else 0.6), "v")

## damage from a status (no stagger); true when it killed
func fx_dmg(e: Dictionary, amt: float, cls: String) -> bool:
	if e.dead:
		return true
	var d := maxi(1, int(round(amt * (1.3 if e.fx.has("break") else 1.0))))
	e.hp -= d
	e.flash = 0.06
	num(e.x, 1.7 * sc_of(e), e.z, d, cls)
	e.hpshow = true
	if e.hp <= 0:
		var o = e.fx.get("poison")
		var x: float = e.x
		var z: float = e.z
		kill_enemy(e)
		if o != null and o.bd:
			add_cloud(x, z, 2.4, 3, o.dps)
		return true
	return false

func upd_status(dt: float) -> void:
	for e in ALL.duplicate():
		if e.dead:
			continue
		if e.immune > 0:
			e.immune -= dt
		if int(e.get("mark", 0)) > 0:
			e.markT -= dt
			if e.markT <= 0:
				e.mark = 0
		if e.fx.is_empty():
			continue
		var sc := sc_of(e)
		for k in e.fx.keys():
			if e.dead or not e.fx.has(k):
				break
			var s: Dictionary = e.fx[k]
			s.t -= dt
			if s.has("tk"):
				s.tk -= dt
				if s.tk <= 0:
					s.tk = 0.5
					var per: float = s.dps * 0.5
					var cls := "v"
					match k:
						"bleed":
							per *= s.n
							if hyp(e.kx, e.kz) > 1.0 or (e.st == "chase" and e.stun <= 0):
								per *= 1.5   # moving opens the wounds
							cls = "fx_bleed"
							burst(e.x, 1.0 * sc, e.z, 5, 0x9a0a0a, 2, {"life": 0.6, "gr": -14})
						"burn":
							cls = "fx_burn"
							burst(e.x, 1.0 * sc, e.z, 8, 0xff8a2e, 2.5, {"life": 0.6, "gr": 4, "up": 2})
						"poison":
							burst(e.x, 1.2 * sc, e.z, 4, 0x8aff4a, 1.5, {"life": 0.6, "gr": 1, "up": 1})
					if fx_dmg(e, per, cls):
						break
			if s.t <= 0:
				e.fx.erase(k)
				if k in CONTROL:
					e.stun = minf(e.stun, 0.05)
					if major(e):
						e.immune = 6.0 if e.mvp else 4.0
				if k == "freeze":
					burst(e.x, 1.0 * sc, e.z, 14, 0xdff6ff, 4, {"life": 0.5, "gr": -8})

# ---- 流云剑阵 ---------------------------------------------------------------------------
func start_orbs(L: int) -> void:
	end_orbs(true)
	P.orb = {"t": 7.0 if L >= 10 else 5.0, "L": L, "a": 0.0, "n": 8 if L >= 5 else 6, "hit": {}, "pk": 0.0}

func end_orbs(quiet := false) -> void:
	var O = P.orb
	if O == null:
		return
	P.orb = null
	if not quiet and O.L >= 10:
		for i in O.n:
			var a: float = O.a + float(i) / O.n * TAU
			var fx := cos(a)
			var fz := sin(a)
			proj({"x": P.x + fx * 1.9, "z": P.z + fz * 1.9, "dx": fx, "dz": fz, "sp": 22.0, "l": 0.55, "r": 0.9, "own": "p", "dmg": G.ATK() * 1.3 * G.sk_mul("liuyun"), "col": 0xbff6ff, "sk": "liuyun", "vis": {"t": "blade"}})

func upd_orbs(dt: float) -> void:
	var O = P.orb
	if O == null:
		return
	O.t -= dt
	O.a += dt * (4.2 if O.L >= 7 else 3.4)
	var R := 1.9
	O.pk -= dt
	if O.pk <= 0:
		O.pk = 0.08
		var a: float = O.a + float(randi() % O.n) / O.n * TAU
		burst(P.x + cos(a) * R, 1.05, P.z + sin(a) * R, 1, 0xbff6ff, 1, {"life": 0.35, "gr": 0})
	for e in EN.duplicate():
		if e.dead or (e.spar and fight == null):
			continue
		var d := hyp(e.x - P.x, e.z - P.z)
		if d < R - 0.9 - e.rad or d > R + 0.7 + e.rad:
			continue
		var tk: float = O.hit.get(e.id, 0.0)
		if now < tk or not in_view(e):
			continue
		O.hit[e.id] = now + 0.35
		hit_e(e, G.ATK() * (0.6 if O.L >= 5 else 0.5) * G.sk_mul("liuyun"), 3, (e.x - P.x) / maxf(d, 0.001), (e.z - P.z) / maxf(d, 0.001), false, {"col": 0xbff6ff, "hs": 0.02, "sk": "liuyun"})
	if O.t <= 0 or P.dead:
		end_orbs(P.dead)

# ---- 纯阳剑罡 / 寒月凝霜 / 蝎尾钩 ------------------------------------------------------------
func fire_beam(L: int, mul: float, big := 1.0) -> void:
	var fx := sin(P.face)
	var fz := cos(P.face)
	var ln := (13.0 if L >= 10 else 11.0) * big
	var w := (1.7 if L >= 5 else 1.2) * big
	var ox: float = P.x
	var oz: float = P.z
	fx_hi.add({"k": "beam", "x": ox, "z": oz, "face": P.face, "len": ln, "w": w, "l": 0.45})
	sfx("thrust"); sfx("boom"); flash(0.22); shake(0.6); punch(0.7); impact(0.5); buzz(50); hitstop(0.06)
	for i in range(1, 7):
		var d := i * ln / 6.0
		burst(ox + fx * d, 1.15, oz + fz * d, 8, 0xfff0b0, 5, {"life": 0.4, "gr": 0, "dx": fx * 6, "dz": fz * 6})
	for e in EN.duplicate():
		if e.dead:
			continue
		var dx: float = e.x - ox
		var dz: float = e.z - oz
		var along := dx * fx + dz * fz
		var side := absf(dx * fz - dz * fx)
		if along < -0.5 or along > ln + 0.4 + e.rad or side > w / 2 + e.rad or blocked(ox, oz, e.x, e.z):
			continue
		hit_e(e, G.ATK() * 3.0 * mul * G.sk_mul("chunyang"), 14, fx, fz, true, {"col": 0xfff0b0, "hs": 0.08, "sk": "chunyang"})

func frost_ring(x: float, z: float, R: float, st: float, mul: float) -> void:
	var col := 0xcfeeff
	sfx("bell"); sfx("swing"); flash(0.15); shake(0.5); impact(0.4)
	fx_lo.add({"k": "frost", "x": x, "z": z, "r": R, "l": 1.2})
	shock(x, z, R, col, 0.5); shock(x, z, R * 0.6, 0xffffff, 0.35)
	burst(x, 0.3, z, 50, col, 9, {"life": 0.8, "gr": 2, "up": 2, "flat": true})
	burst(x, 1, z, 24, 0xffffff, 5, {"life": 0.6, "gr": 3})
	for e in EN.duplicate():
		if e.dead:
			continue
		var dx: float = e.x - x
		var dz: float = e.z - z
		var d := hyp(dx, dz)
		if d > R + e.rad or blocked(x, z, e.x, e.z):
			continue
		hit_e(e, G.ATK() * 1.3 * mul * G.sk_mul("hanyue"), 3, dx / maxf(d, 0.001), dz / maxf(d, 0.001), false, {"col": col, "hs": 0.05, "sk": "hanyue"})
		if not e.dead:
			var mk: bool = int(e.get("mark", 0)) > 0
			afflict(e, "freeze", st * (2.0 if mk else 1.0))      # 梅花印: frozen twice as long
			if mk:
				e.mark = 0
				num(e.x, 2.7 * sc_of(e), e.z, "借印", "t")

func hook_line(tx: float, tz: float) -> void:
	fx_hi.add({"k": "hook", "x0": P.x, "z0": P.z, "x1": tx, "z1": tz, "l": 0.4})

# ---- loot and levels ---------------------------------------------------------------
func loot_books(e: Dictionary) -> void:
	var boss: bool = G.truthy(e.d.get("boss", 0))
	var el: bool = e.get("elite", false)
	var pr: float = e.get("pages", -1.0)
	var n := 3 if boss else (2 if el else (1 if randf() < (pr if pr >= 0.0 else D.PAGE_RATE) else 0))
	var x: float = e.x
	var z: float = e.z
	for i in n:
		later(0.25 + i * 0.35, func(): give_page(x, z))
	var br: float = D.BOOK_ELITE if (el or e.has("depth")) else (D.BOOK_BOSS if boss else 0.0)      # a shade in the cave is no master
	if br > 0 and randf() < br:
		later(0.5 + n * 0.35, func(): give_book(x, z))

func page_targets() -> Dictionary:
	var cw := G.wc_cur()
	var ok := func(k): return G.slv(k) < 10
	var main: Array = (G.S.sk + [cw]).filter(ok)
	var extra: Array = D.WC.keys().filter(func(k): return k == cw or G.S.sl.has(k))
	var all: Array = (G.S.known + extra).filter(ok)
	return {"main": main, "all": all}

func give_page(x: float, z: float) -> void:
	var pt := page_targets()
	var pool: Array = pt.main if (pt.main.size() and randf() < 0.75) else pt.all
	if pool.is_empty():
		G.S.silver += 5
		num(x, 2.4, z, "+5两", "g")
		return
	var k: String = pool[ri(0, pool.size() - 1)]
	var nm := G.sk_name(k)
	sfx("coin")
	burst(x, 1.2, z, 14, 0xfff0b0, 4, {"life": 0.6, "gr": -4, "up": 4})
	num(x, 2.6, z, "《" + nm + "》残页", "t")
	var before := G.slv(k)
	G.sk_xp(k, D.PAGE_XP)
	if G.slv(k) == before:
		var o: Dictionary = G.S.sl[k]
		var left := int(ceil(float(G.sneed(o.lv) - o.xp) / D.PAGE_XP))
		toast("拾得《" + nm + "》残页　再集 " + str(left) + " 张可突破第" + D.CN[o.lv + 1] + "重", 2)
	if G.U and G.U.state == "menu":
		G.U.render_menu()
	G.save()

func give_book(x: float, z: float) -> void:
	var pool: Array = D.JH_BOOK.filter(func(k): return not G.has(k) and not G.BOOK_PEND.has(k))
	if pool.is_empty():
		for i in 3:
			later(i * 0.3, func(): give_page(x, z))
		toast("江湖秘籍都已学会，秘籍化作三张残页", 2.4)
		return
	var k: String = pool[ri(0, pool.size() - 1)]
	G.BOOK_PEND[k] = true
	burst(x, 1.4, z, 40, 0xffd060, 8, {"life": 0.9, "gr": -3, "up": 5})
	shock(x, z, 3.2, 0xffd060, 0.5)
	num(x, 3, z, "江湖秘籍！", "t")
	slowmo(0.4, 0.4)
	toast("获得江湖秘籍《" + D.SK[k].n + "》", 2.4)
	G.later(0.9, func():
		G.BOOK_PEND.erase(k)
		if not G.has(k):
			G.learn(k)
		G.save()
		if G.U and G.U.state == "menu":
			G.U.render_menu())

# ---- what the fallen leave on the ground ---------------------------------------------
## Silver and iron are counted the moment they fall (so nothing is lost by walking off); only
## the sight of them travels. A piece of gear is the hero's when it arrives.
func _toss(x: float, z: float, o: Dictionary) -> void:
	var a := randf() * TAU
	var v := rand(1.6, 4.2)
	o.merge({"x": x, "z": z, "y": 0.6, "vx": cos(a) * v, "vz": sin(a) * v, "vy": rand(5.0, 7.5), "t": 0.0, "hold": rand(0.55, 0.85), "sp": 0.0})
	LOOT.append(o)
	if LOOT.size() > 60:
		_got(LOOT.pop_front())

func drop_coins(x: float, z: float, n: int) -> void:
	for i in n:
		_toss(x, z, {"k": "coin"})

func drop_iron(x: float, z: float, n: int) -> void:
	if n <= 0:
		return
	Gear.add_iron(n)
	var seen := mini(n, 5)
	for i in seen:
		_toss(x, z, {"k": "iron", "n": n if i == 0 else 0})

## kind: "mob", "elite" or "boss" (how fine it is likely to be)
func drop_gear(x: float, z: float, kind: String, own := []) -> void:
	var id := Gear.pick(own)
	var g := Gear.roll_grade(kind)
	_toss(x, z, {"k": "gear", "id": id, "g": g, "r": Gear.roll(str(D.EQ[id].s), g, int(G.S.lv)), "S": G.S, "hold": 1.0})

func drop_for(e: Dictionary) -> void:
	var boss: bool = G.truthy(e.d.get("boss", 0))
	var el: bool = G.truthy(e.get("elite", false))
	drop_iron(e.x, e.z, ri(5, 7) if boss else (ri(2, 3) if el else (1 if randf() < 0.35 else 0)))
	var own: Array = D.DROPS.get(e.k, [])
	if boss or randf() < (0.5 if el else (0.16 if own.size() else 0.08)):
		drop_gear(e.x, e.z, "boss" if boss else ("elite" if el else "mob"), own)

func upd_loot(dt: float) -> void:
	for i in range(LOOT.size() - 1, -1, -1):
		var o: Dictionary = LOOT[i]
		o.t += dt
		if o.t < o.hold or P.dead:
			o.vy -= 22.0 * dt
			o.y += o.vy * dt
			if o.y < 0.12:
				o.y = 0.12
				o.vy = -o.vy * 0.4 if o.vy < -2.0 else 0.0
				o.vx *= 0.45; o.vz *= 0.45
			o.x += o.vx * dt
			o.z += o.vz * dt
			continue
		# then home, faster and faster, however far the hero has gone
		var dx: float = P.x - o.x
		var dz: float = P.z - o.z
		var d := maxf(hyp(dx, dz), 0.001)
		o.sp = minf(o.sp + 60.0 * dt, 45.0)
		o.y = lerpf(o.y, 0.9, minf(1.0, dt * 8.0))
		if d <= 0.6 + o.sp * dt:
			LOOT.remove_at(i)
			_got(o)
		else:
			o.x += dx / d * o.sp * dt
			o.z += dz / d * o.sp * dt

func _got(o: Dictionary) -> void:
	match str(o.k):
		"coin":
			if now - _coin_t > 0.09:
				_coin_t = now
				sfx("coin")
		"iron":
			if int(o.n) > 0:
				num(P.x, 2.3, P.z, "+%d 精铁" % int(o.n), "i")
				sfx("coin")
		"gear":
			# a piece still in the air when another save was opened belongs to nobody
			if not is_same(o.S, G.S):
				return
			_got_gear(o)

var _coin_t := -9.0

func _got_gear(o: Dictionary) -> void:
	var id: String = o.id
	var was := Gear.grade(id)
	var how := Gear.take(id, int(o.g), o.r)
	var nm: String = Gear.GRADE[o.g] + "·" + str(D.EQ[id].n)
	if how == "melted":
		num(P.x, 2.5, P.z, nm + " 熔作精铁 +%d" % int(o.g), "i")
		sfx("coin")
		return
	var c: int = Gear.COL[o.g]
	num(P.x, 2.6, P.z, nm, "t")
	burst(P.x, 1.1, P.z, 18 + 8 * int(o.g), c, 5, {"life": 0.7, "gr": -2})
	shock(P.x, P.z, 1.8 + 0.6 * int(o.g), c, 0.4)
	sfx("lvl" if int(o.g) == 3 else "coin")
	var tail := G.stat_txt(Gear.item(id))
	if how == "better":
		toast("「%s」换成了更好的一件：%s → %s（%s）" % [str(D.EQ[id].n), "原样" if was == 0 else Gear.GRADE[was], Gear.GRADE[o.g], tail], 3.2)
	else:
		toast("拾得「%s」（%s）· 在「志 → 装备」中换上" % [nm, tail], 3.4)
	if G.U:
		G.U.upd_wbtn()
		if G.U.state == "menu":
			G.U.render_menu()
	G.save_soon()

## Leaving a place: whatever is still on its way is the hero's at once.
func flush_loot() -> void:
	var left := LOOT
	LOOT = []
	for o in left:
		if str(o.k) == "gear" and is_same(o.S, G.S):
			_got_gear(o)

func spawn_orb(x: float, z: float) -> void:
	ORBS.append({"x": x, "z": z, "t": 0.0})

func check_level() -> void:
	var S: Dictionary = G.S
	var up := false
	while S.xp >= 30 + S.lv * 25:
		S.xp -= 30 + S.lv * 25
		S.lv += 1
		S.bhp += 15
		S.atk += 2
		G.recalc()
		up = true
	if up:
		G.later(1.6, func():
			if G.S.f.get("temple") == "enemy":
				var nx = G.sect_next("少林")
				while nx and G.S.lv >= nx.lv:
					G.learn(nx.k)
					toast("你翻看了尘留下的经卷，自行参悟出「" + D.SK[nx.k].n + "」", 3)
					nx = G.sect_next("少林")
			var rd: Array = D.SECT_ART.keys().filter(func(s): return G.sect_ready(s) and s != "恒山" and s != "星宿")
			if rd.size():
				toast("修为精进，可回去向" + "、".join(rd.map(func(s): return D.SECT_WHO[s])) + "请教新的门派武学", 3.2))
		G.heal_full()
		sfx("lvl")
		flash(0.4)
		num(P.x, 2.6, P.z, "突破！修为 " + str(S.lv), "t")
		rise(P)
		G.save()

func hurt_p(dmg: float, sx: float, sz: float) -> void:
	if P.dead:
		return
	if hurt_src != null and hurt_src.get("ally", false):
		return                  # 门派争锋: a blow from this hero's own side
	var S: Dictionary = G.S
	if P.inv > 0:
		if P.roll > 0 and not P.perf:
			P.perf = true
			G.practice("roll")
			slowmo(0.6, 0.25)
			sfx("parry")
			num(P.x, 2.4, P.z, "身法！", "t")
			S.qi = mini(S.mqi, S.qi + 18)
			for ck in P.cd:
				P.cd[ck] = float(P.cd[ck]) - 1.0     # a clean dodge takes a second off every art
			burst(P.x, 1, P.z, 24, 0x9fe8ff, 6, {"life": 0.5, "gr": 0})
		return
	if fight and fight.get("spar"):
		dmg = round(dmg * 0.5)
	dmg = maxf(1, round(dmg * 100.0 / (100.0 + G.DEF() * 5)))
	if P.regen and P.regen.half:
		dmg = maxf(1, round(dmg * 0.5))
	if P.buf:
		dmg = maxf(1, round(dmg * (1.0 - P.buf.def)))
	if P.shield > 0:
		P.bellAbs = float(P.bellAbs) + dmg * 0.7
		dmg = maxf(1, round(dmg * 0.3))
		S.hp -= int(dmg)
		P.inv = 0.3
		num(P.x, 2.1, P.z, int(dmg), "p")
		sfx("bell")
		shock(P.x, P.z, 1.8, 0xffd060, 0.25)
		shake(0.15)
		P.bellT = 0.15
		if S.hp <= 0:
			S.hp = 1
		return
	if float(P.ward) > 0:
		# 护体真气 takes the blow first
		var soak: float = minf(P.ward, dmg)
		P.ward -= soak
		dmg -= soak
		shock(P.x, P.z, 1.6, 0x8affc8, 0.25)
		if dmg < 1:
			P.inv = 0.3
			num(P.x, 2.1, P.z, "护", "t")
			sfx("bell")
			return
	var spared := false
	if P.mercy and not Coop.pvp and not (fight and fight.get("spar")) and int(dmg) >= S.hp and S.hp >= S.mhp * Tactics.MERCY:
		P.mercy = false
		spared = true
		dmg = maxi(1, int(S.hp) - 1)
	S.hp -= int(dmg)
	if spared:
		S.hp = maxf(1.0, S.hp)
		num(P.x, 2.9, P.z, "一线生机", "t")
		teach("t_mercy", "一线生机！气血充足时，一击打不死你；下次疗伤之后才会再有。")
	P.inv = 0.22 if Coop.pvp else 0.55
	if Coop.pvp:
		Coop.I.pv.was_hurt(hurt_src)
	num(P.x, 2.1, P.z, int(dmg), "p")
	if G.U:
		G.U.vig = 1.0
	shake(0.5); hitstop(0.07, hurt_src); sfx("hurt"); buzz(40)
	if blood_on():
		burst(P.x, 1.1, P.z, 10, 0xb01018, 5, {"life": 0.45, "gr": -14, "dx": (P.x - sx) * 1.5, "dz": (P.z - sz) * 1.5})
		_splat(P.x, P.z, 0.5)
	var dx: float = P.x - sx
	var dz: float = P.z - sz
	var d := maxf(hyp(dx, dz), 0.001)
	P.kx += dx / d * 9
	P.kz += dz / d * 9
	P.combo = 0
	P.atk = -1
	P.cast = null
	P.charge = null
	P.sip = 0.0
	if S.hp <= 0:
		if fight and fight.get("spar"):
			S.hp = maxi(1, int(round(S.mhp * 0.3)))
			var k = fight.get("onFail")
			for e in fight.list:
				if not e.dead:
					kill_enemy(e, true)
			fight = null
			pending_dlg = {"k": k, "t": 0.8}
			return
		S.hp = 0
		P.dead = true
		if Coop.pvp:
			Coop.I.pv.i_fell()
		if not Coop.on:
			Saga.count("deaths")
		P.dt = 0.0
		slowmo(1.2, 0.3)
		fight = null
		if G.U:
			G.U.boss_bar(null)

func use_salve() -> void:
	var S: Dictionary = G.S
	if not G.U or G.U.state != "play" or G.U.dl != null or P.dead:
		return
	if S.pot <= 0:
		toast("金创药用完了，回泉水可补满" if Coop.pvp else "金创药用完了，下一波开始时会补给" if Coop.on else "金创药用完了，青川镇茶馆有卖", 1.6)
		return
	if S.hp >= S.mhp:
		toast("气血充盈，不必用药", 1.2)
		return
	if salve_cd > 0 or P.sip > 0:
		return
	if (near > 0 or fight != null) and not Coop.pvp:
		# with a foe about it takes a moment, and that moment has to be found
		if busy() or committed():
			return
		P.atk = -1
		P.sip = Tactics.SIP
		teach("t_sip", "战中服药要站定片刻，闪身或挨打都会打断（药不会白费）。趁强敌收招时喝。")
		return
	_drink()

func _drink() -> void:
	var S: Dictionary = G.S
	P.mercy = true
	S.pot -= 1
	salve_cd = 1.2
	var h := int(round(S.mhp * 0.4))
	S.hp = mini(S.mhp, S.hp + h)
	num(P.x, 2.2, P.z, "+" + str(h), "h")
	sfx("coin")
	burst(P.x, 1, P.z, 18, 0x6aff9a, 4, {"life": 0.6, "gr": 2})
	G.save_soon()

# ---- the 25 arts -------------------------------------------------------------------
var _unfit_t := 0.0

func use_skill(i: int, pw := -1.0) -> void:
	var S: Dictionary = G.S
	if i < 0 or i >= S.sk.size():
		return
	var k: String = S.sk[i]
	if not Arts.fits(k):
		if now > _unfit_t:
			_unfit_t = now + 1.0
			sfx("ui")
			toast("「%s」需手持%s才能施展" % [G.sk_name(k), Arts.wield_txt(k)], 2.0)
		return
	# a second press of an art that is waiting for one
	if P.st2 != null and P.st2.k == k and now < P.st2.until and not P.dead and P.exe == null:
		if stage2(k):
			return
	# keeping time with a string of blows
	if P.cast != null and P.cast.k == k and k in Arts.BEAT:
		var ct: float = P.cast.t
		P.cast.bt = -9.0 if ct - float(P.cast.get("bp", -9.0)) < 0.14 else ct    # hammering the button is not keeping time
		P.cast.bp = ct
		return
	if busy():
		return
	if P.cd.get(k, 0.0) > 0:
		return
	var again: bool = k == "hanfeng" and P.multi != null and now < P.multi.until
	var cost: float = G.sk_q(k) * (0.5 if again else 1.0)
	if S.qi < cost:
		toast("内力不足", 1)
		return
	if pw < 0.0 and k in Arts.CHARGE and sk_held(i):
		# gather strength for as long as the button stays down
		P.charge = {"k": k, "i": i, "t": 0.0, "tk": 0.0}
		P.atk = -1
		auto_face(true)
		return
	var L := G.slv(k)
	S.qi -= cost
	P.cd[k] = G.sk_cd(k)
	if k == "hanfeng":
		# three sweeps before it has to rest
		var nsw: int = (int(P.multi.n) + 1) if again else 1
		if nsw < 3:
			P.multi = {"n": nsw, "until": now + 3.0, "rest": now + G.sk_cd(k)}
			P.cd[k] = 0.55
		else:
			P.multi = null
	P.atk = -1
	auto_face(k != "dash")
	if k == "lianzhu" or k == "chuanyun":
		P.face = bow_aim(22.0 if k == "chuanyun" else 14.0)     # an archer's art looks down its own line
	var m := move_vec()
	sfx("skill")
	var sect := str(D.SECT.get(k, ""))
	var ao := ao_ready(k) > 0
	var c := {"k": k, "L": L, "t": 0.0, "d": 0.5, "f": false, "n": 0, "i": i, "pw": maxf(1.0, pw), "ext": 0.0}
	match k:
		"dash":
			var dx := sin(P.face)
			var dz := cos(P.face)
			if m[2] > 0.2:
				dx = m[0] / m[2]
				dz = m[1] / m[2]
				P.face = atan2(dx, dz)
			P.dash = {"t": 0.28 if L >= 10 else 0.21, "dx": dx, "dz": dz, "hit": {}, "L": L}
			P.inv = 0.42 if L >= 10 else 0.3
			P.st2 = {"k": k, "until": now + 2.2, "fx": P.x, "fz": P.z}
			P.lastDash = now
			c = {}
		"arc": c.d = 0.46
		"palm":
			c.d = 1.05
			P.inv = 1.05
			fx_lo.add({"k": "yy", "x": P.x, "z": P.z, "r": 3.2 if L >= 5 else 2.7, "rot": 0.0, "l": 1.25, "follow": true})
			slowmo(0.35, 0.55)
		"tide": c.d = 0.85
		"star": c.d = 1.15
		"bell":
			c.d = 0.6
			P.inv = 0.6
		"fly": c.d = 0.5
		"claw": c.d = 0.64 if L >= 5 else 0.6
		"lie":
			c.d = 0.8
			P.inv = 0.55
		"xuan":
			c.d = 1.15 if L >= 5 else 0.9
			c.f0 = P.face
			c.tk = 0.05
		"zhi": c.d = 0.42
		"gui": c.d = 0.7
		"chun": c.d = 0.65
		"lian": c.d = 0.7
		"dupalm": c.d = 0.55
		"duwu": c.d = 0.5
		"liuyun": c.d = 0.7
		"chunyang":
			c.d = 0.95
			P.inv = 0.5
		"fuhu": c.d = 1.0
		"fanyin":
			c.d = 0.9
			P.inv = 0.55
		"qingying":
			var n := 5 if L >= 10 else (4 if L >= 5 else 3)
			var tg: Array = EN.filter(func(e): return not e.dead and not (e.spar and fight == null) and hyp(e.x - P.x, e.z - P.z) < 9 and in_view(e))
			tg.sort_custom(func(a, b): return hyp(a.x - P.x, a.z - P.z) < hyp(b.x - P.x, b.z - P.z))
			c.tg = tg.slice(0, n)
			c.d = 0.22 + maxi(1, c.tg.size()) * 0.17
			P.inv = c.d + 0.1
		"hanyue": c.d = 0.75
		"xiegou":
			c.d = 0.85
			c.tg = []
		"juanchao":
			c.d = 1.25 if L >= 5 else 0.95
			c.f0 = P.face
			c.tk = 0.12
		"qianxing":
			var n2 := 16 if L >= 10 else (12 if L >= 5 else 8)
			c.d = 0.25 + n2 * 0.07
			c.nn = n2
		"guajian":
			c.d = 0.55
			P.inv = 0.5
			c.ox = P.x
			c.oz = P.z
		"luoyan": c.d = 1.05
		"lianhua":
			c.d = 1.15 if L >= 5 else 0.9
			c.d0 = c.d
			c.f0 = P.face
		"pofeng":
			c.d = 1.1
			c.nn = 8 if L >= 5 else 6
		"xingyu": c.d = 0.45
		"jili": c.d = 0.5
		"hanfeng": c.d = 0.55
		"binghe": c.d = 0.8
		# ---- 神箭山庄
		"lianzhu":
			c.nn = 7 if L >= 5 else 5
			c.d = 0.18 + c.nn * 0.12 + 0.2
		"chuanyun": c.d = 0.6
		"jianyu":
			# the patch of ground the rain will fall on: ahead, or on the locked foe when near
			c.d = 0.7
			c.cx = P.x + sin(P.face) * 8.0
			c.cz = P.z + cos(P.face) * 8.0
			var on = locked if locked != null else pick_mark(P.face, 12.0, false, 0.5)
			if on != null and not on.dead and hyp(on.x - P.x, on.z - P.z) < 12.0:
				c.cx = on.x
				c.cz = on.z
			fx_lo.add({"k": "haz", "x": c.cx, "z": c.cz, "r": 3.4, "col": D.col(0xe8f0a0), "l": 0.7 * 0.4 + 0.3 + 6 * 0.25})
			shock_base(c.cx, c.cz, 3.4, 0xe8f0a0, 0.5)
		# ---- 门派争锋 third arts
		"xiewei": c.d = 0.5
		"duanlang": c.d = 0.7
		"hengsao": c.d = 0.7
		"yunxia": c.d = 0.6
		"dubao": c.d = 0.7
		"chuanlin":
			# a blink: the blade passes along the line and the hero is already at its end
			c.d = 0.3
			P.inv = maxf(P.inv, 0.3)
			var bx := sin(P.face)
			var bz := cos(P.face)
			var far := 0.0
			while far < 7.0 and not blocked(P.x, P.z, P.x + bx * (far + 0.5), P.z + bz * (far + 0.5)):
				far += 0.5
			var col9 := 0xc7e0ff
			ghost(col9)
			slash(P.x, P.z, P.face, 0.4, far + 0.6, 0.24, col9, 1.1, 0.22, 0)
			burst(P.x + bx * far * 0.5, 1.0, P.z + bz * far * 0.5, 24, col9, 6, {"life": 0.4, "gr": 0, "dx": bx * 10, "dz": bz * 10})
			sfx("swing"); sfx("thrust")
			_line_hit(P.x, P.z, P.face, far, 0.9, 2.2 * G.sk_mul("chuanlin") * _lv_mul(L), 3, {"col": col9, "hs": 0.04, "sk": "chuanlin"})
			P.x += bx * far
			P.z += bz * far
		"zuibu": c.d = 1.05
		"huixuan": c.d = 0.45
		"binglao":
			c.d = 0.9
			c.cx = P.x + sin(P.face) * 5.5
			c.cz = P.z + cos(P.face) * 5.5
			fx_lo.add({"k": "haz", "x": c.cx, "z": c.cz, "r": 3.0, "col": D.col(0xa8e0ff), "l": 0.7})
			shock_base(c.cx, c.cz, 3.0, 0xa8e0ff, 0.7)
	if not c.is_empty():
		P.cast = c
		if k in ["star", "tide", "xiegou"]:
			P.st2 = {"k": k, "until": now + float(c.d)}
	P.emp = {"sect": Arts.sect(k), "until": now + float(c.get("d", 0.3)) + Arts.EMP_T}
	sk_aura(k, L)
	if Coop.on:
		Coop.I.cast(k, L)
	if sect != "":
		# the window for the next art of the sect opens as this one gets going
		P.chain = {"sect": sect, "k": k, "t": now + float(c.get("d", 0.3)) * 0.5}
		if ao:
			start_ao(k, sect, float(c.get("d", 0.3)))
		else:
			_ao_tip(k, sect)

## 合拍: a press just before a blow of the art makes that blow land harder
func _beat(C: Dictionary) -> float:
	var since: float = C.t - float(C.get("bt", -9.0))
	if since < 0.0 or since > 0.17:
		return 1.0
	C.bt = -9.0
	num(P.x, 2.7, P.z, "合拍", "t")
	flash(0.08)
	return 1.5

## The second press of an art. Returns false when there is nothing for it to do.
func stage2(k: String) -> bool:
	var S: Dictionary = G.S
	var s2: Dictionary = P.st2
	var L := G.slv(k)
	var mm: float = G.sk_mul(k)
	var C = P.cast
	var mid: bool = C != null and C.k == k        # pressed while the art itself is still going
	match k:
		"star":
			# turn at once; turning in the middle of the feint is the true 回马枪
			if not mid or C.f or C.t / C.d >= 0.74:
				return false
			var pr: float = C.t / C.d
			if pr > 0.5 and pr < 0.7:
				C.pw = 1.8
				num(P.x, 2.8, P.z, "回马", "t")
				slowmo(0.25, 0.3)
			C.t = C.d * 0.76
			C.n = 3
		"tide":
			if not mid or C.f or C.t / C.d < 0.16:
				return false
			C.early = true
			C.t = C.d * 0.56
		"xiegou":
			if not mid or not C.f or C.get("f2") or C.tg.is_empty() or C.get("fly") != null:
				return false
			var tgt: Dictionary = C.tg[0]
			if tgt.dead:
				return false
			C.fly = tgt
			C.fx0 = P.x
			C.fz0 = P.z
			for e in C.tg:
				e.hk = null
			C.tg = [tgt]
			P.inv = maxf(P.inv, 0.4)
			num(P.x, 2.6, P.z, "扑", "t")
		_:
			if busy():
				return false
			match k:
				"dash":
					var dx: float = s2.fx - P.x
					var dz: float = s2.fz - P.z
					var d := hyp(dx, dz)
					if d < 0.8:
						return false
					P.face = atan2(dx, dz)
					P.dash = {"t": minf(0.32, d / 34.0), "dx": dx / d, "dz": dz / d, "hit": {}, "L": L}
					P.inv = maxf(P.inv, 0.3)
					sfx("skill")
				"liuyun":
					var O = P.orb
					if O == null:
						return false
					var foes: Array = EN.filter(func(e): return not e.dead and not (e.spar and fight == null) and hyp(e.x - P.x, e.z - P.z) < 13)
					for i in O.n:
						var a: float = O.a + float(i) / O.n * TAU
						var ox: float = P.x + cos(a) * 1.9
						var oz: float = P.z + sin(a) * 1.9
						var ax := cos(a)
						var az := sin(a)
						if foes.size():
							var e: Dictionary = foes[i % foes.size()]
							var dd := maxf(hyp(e.x - ox, e.z - oz), 0.001)
							ax = (e.x - ox) / dd
							az = (e.z - oz) / dd
						proj({"x": ox, "z": oz, "dx": ax, "dz": az, "sp": 26.0, "l": 0.7, "r": 0.9, "own": "p", "dmg": G.ATK() * 1.1 * mm, "col": 0xbff6ff, "sk": k, "home": true, "once": true, "vis": {"t": "blade"}})
					P.orb = null
					sfx("thrust"); shock(P.x, P.z, 3.0, 0xbff6ff, 0.35)
				"bell":
					if P.shield <= 0:
						return false
					var soak := clampf(float(P.bellAbs) / maxf(1.0, S.mhp), 0.0, 0.6)
					P.shield = 0.0
					sfx("bell"); sfx("boom"); shake(0.9); flash(0.25); impact(0.6)
					shock(P.x, P.z, 6.0, 0xffd060, 0.5); shock(P.x, P.z, 4.0, 0xffffff, 0.35)
					burst(P.x, 1.2, P.z, 44, 0xffd060, 12, {"life": 0.6, "gr": 0})
					num(P.x, 3.0, P.z, "震", "t")
					_ring_hit(P.x, P.z, 6.0, (1.5 + soak * 5.0) * mm, 18, true, {"col": 0xffd060, "hs": 0.1, "sk": k})
				"guajian":
					var bx: float = s2.fx - P.x
					var bz: float = s2.fz - P.z
					if hyp(bx, bz) < 1.5:
						return false
					P.face = atan2(bx, bz)
					P.cast = {"k": k, "L": L, "t": 0.0, "d": 0.55, "f": false, "n": 0, "i": -1, "pw": 1.0, "ext": 0.0, "ox": P.x, "oz": P.z, "s2": true, "ln": hyp(bx, bz)}
					P.inv = maxf(P.inv, 0.5)
					sfx("skill")
				"lian":
					if P.buf == null:
						return false
					var left := clampf(float(P.buf.t) / 8.0, 0.2, 1.2)
					P.buf = null
					sfx("bell"); sfx("boom"); shake(0.7); flash(0.2)
					var lx: float = P.x
					var lz: float = P.z
					for i in 3:
						later(i * 0.1, func(): shock(lx, lz, 3.0 + i * 1.6, 0xffd860 if i % 2 == 0 else 0xffffff, 0.45))
					burst(P.x, 0.5, P.z, 40, 0xffd860, 10, {"life": 0.8, "gr": 2, "flat": true})
					num(P.x, 3.0, P.z, "莲绽", "t")
					_ring_hit(P.x, P.z, 6.2, (1.4 + left) * mm, 20, true, {"col": 0xffd860, "hs": 0.08, "sk": k})
				"xingyu":
					P.cast = {"k": k, "L": L, "t": 0.0, "d": 0.45, "f": false, "n": 0, "i": -1, "pw": 1.0, "ext": 0.0, "s2": true}
					P.inv = maxf(P.inv, 0.3)
					burst(P.x, 0.3, P.z, 8, 0xd8c8a8, 3, {"life": 0.4, "gr": 1, "flat": true})
					sfx("dodge")
				"jili":
					if not s2.tok.live:
						return false
					s2.tok.live = false
					s2.hz.l = 0.0
					var cx: float = s2.x
					var cz: float = s2.z
					var R: float = s2.R
					sfx("boom"); shake(0.6); flash(0.15)
					shock(cx, cz, R + 1.4, 0xffffff, 0.4)
					burst(cx, 0.3, cz, 36, 0xb8b8cc, 11, {"life": 0.6, "gr": -6, "up": 5})
					for e in EN.duplicate():
						if e.dead or (e.spar and fight == null) or hyp(e.x - cx, e.z - cz) > R + 1.2 + e.rad: continue
						var dd2 := maxf(hyp(e.x - cx, e.z - cz), 0.001)
						hit_e(e, G.ATK() * 2.0 * mm, 10, (e.x - cx) / dd2, (e.z - cz) / dd2, true, {"col": 0x9e9eb3, "hs": 0.08, "sk": k})
						if not e.dead:
							afflict(e, "bleed", 4.0, G.ATK() * 0.3)
				"duwu":
					var cl = null
					for c in CLOUDS:
						if c.t > 0 and hyp(c.x - s2.x, c.z - s2.z) < 1.0:
							cl = c
					if cl == null:
						return false
					cl.t = 0.0
					cl.l = 0.0
					var R2: float = float(cl.r) + 0.8
					sfx("boom"); shake(0.6); flash(0.15)
					shock(cl.x, cl.z, R2, 0x9aff5a, 0.45)
					burst(cl.x, 0.6, cl.z, 40, 0x8aff4a, 10, {"life": 0.7, "gr": 1})
					num(cl.x, 2.6, cl.z, "毒爆", "t")
					for e in EN.duplicate():
						if e.dead or (e.spar and fight == null) or hyp(e.x - cl.x, e.z - cl.z) > R2 + e.rad: continue
						var dd3 := maxf(hyp(e.x - cl.x, e.z - cl.z), 0.001)
						hit_e(e, G.ATK() * (2.8 if e.fx.has("poison") else 1.6) * mm, 8, (e.x - cl.x) / dd3, (e.z - cl.z) / dd3, true, {"col": 0x9aff5a, "hs": 0.06, "sk": k})
				_:
					return false
	P.st2 = null
	P.emp = {"sect": Arts.sect(k), "until": now + Arts.EMP_T}
	return true

func sk_aura(k: String, L: int) -> void:
	if L < 4:
		return
	var col = D.FXGOLD if L >= 10 else D.SKCOL.get(k, 0xffffff)
	var k0 := FXK
	FXK = 0.0
	shock_base(P.x, P.z, 1.6 + L * 0.22, col, 0.45, 0.08)
	burst(P.x, 0.2, P.z, 8 + L * 3, col, 3 + L * 0.3, {"life": 0.7, "gr": 3, "up": 2 + L * 0.25, "sx": 0.8})
	if L >= 7:
		ghost(col)
		burst(P.x, 1.2, P.z, 10 + L * 2, 0xffffff, 4, {"life": 0.5, "gr": 1, "up": 4})
	if L >= 10:
		shock_base(P.x, P.z, 4.2, 0xffffff, 0.35, 0.1)
		flash(0.12)
		slowmo(0.12, 0.55)
		if randf() < 0.35:
			num(P.x, 3.1, P.z, "化境", "t")
	FXK = k0

## the third arts of 门派争锋 grow by steps: more at the fifth level, more again at the tenth
func _lv_mul(L: int) -> float:
	return 1.3 if L >= 10 else (1.15 if L >= 5 else 1.0)

## hit every enemy within R of (x, z)
## Heal the hero by h; healing past full becomes 护体真气.
func _heal_in(h: int) -> void:
	var over: int = int(G.S.hp) + h - int(G.S.mhp)
	G.S.hp = mini(G.S.mhp, G.S.hp + h)
	num(P.x, 2.6, P.z, "+" + str(h), "h")
	if over > 0:
		P.ward = maxf(P.ward, over)
		P.wardT = 8.0
		num(P.x, 3.1, P.z, "护体 %d" % over, "t")

## In co-op a healing or guarding art also reaches the allies around the caster.
func _aid(k: String, L: int, pw: float, col: int) -> void:
	if not Coop.on:
		return
	shock_base(P.x, P.z, Coop.AID_R, col, 0.7)
	Coop.I.aid(k, L, pw, P.x, P.z, col)

## Another player's healing or guarding art reached this hero: it works on us as on them.
func aided(k: String, L: int, pw: float, by: String) -> void:
	if P.dead:
		return
	var mhp := float(G.S.mhp)
	var col := 0x8affc8
	match k:
		"chun":
			var pct := (0.4 if L >= 10 else (0.3 if L >= 5 else 0.25)) * pw
			_heal_in(int(round(mhp * pct)))
		"gui":
			var pct2 := 0.5 if L >= 10 else (0.4 if L >= 5 else 0.3)
			var r2 := {"t": 3.0, "per": mhp * pct2 / 3.0, "half": L >= 10}
			if P.regen == null or float(P.regen.t) * float(P.regen.per) < 3.0 * float(r2.per):
				P.regen = r2
				P.regT = 0.0
			col = 0x8affb0
		"lian":
			var b := {"t": 12.0 if L >= 10 else (10.0 if L >= 5 else 8.0), "atk": 0.4 if L >= 10 else (0.3 if L >= 5 else 0.2), "def": 0.3 if L >= 10 else (0.25 if L >= 5 else 0.2), "heal": L >= 10, "tk": 0.0}
			if P.buf == null or float(P.buf.atk) <= float(b.atk):
				P.buf = b
			col = 0xffd860
		"yunxia":
			var r3 := {"t": 4.0, "per": mhp * 0.06, "half": false}
			if P.regen == null or float(P.regen.t) * float(P.regen.per) < 4.0 * float(r3.per):
				P.regen = r3
				P.regT = 0.0
			col = 0xffc8e0
		"bell":
			# the bell itself stays on its caster; allies get a skin of 真气 for as long
			var w := int(round(mhp * (0.3 if L >= 5 else 0.2)))
			P.ward = maxf(float(P.ward), w)
			P.wardT = maxf(float(P.wardT), 6.0 if L >= 5 else 4.0)
			num(P.x, 3.1, P.z, "护体 %d" % w, "t")
			col = 0xffd060
		_:
			return
	sfx("bell")
	shock_base(P.x, P.z, 2.4, col, 0.5)
	burst(P.x, 1.0, P.z, 24, col, 4, {"life": 0.8, "gr": 2, "up": 2})
	toast("%s 的%s护住了你" % [by, str(D.SK.get(k, {}).get("n", k))], 1.8)

func _ring_hit(x: float, z: float, R: float, mul: float, kb: float, heavy: bool, o: Dictionary) -> void:
	for e in EN.duplicate():
		if e.dead:
			continue
		var dx: float = e.x - x
		var dz: float = e.z - z
		var d := hyp(dx, dz)
		if d < R + e.rad and not blocked(x, z, e.x, e.z):
			hit_e(e, G.ATK() * mul, kb, dx / maxf(d, 0.001), dz / maxf(d, 0.001), heavy, o)

## the pose the figure shows for an art, as a chara act type
const CAST_POSE := {"arc": "slash", "palm": "palm", "tide": "heavy", "star": "thrust", "bell": "cast", "fly": "palm", "claw": "slash", "lie": "cast",
	"xuan": "spin", "zhi": "thrust", "gui": "cast", "chun": "cast", "lian": "cast", "dupalm": "palm", "duwu": "palm", "liuyun": "spin",
	"chunyang": "thrust", "fuhu": "palm", "fanyin": "cast", "qingying": "slash", "hanyue": "spin", "xiegou": "thrust", "juanchao": "spin", "qianxing": "thrust",
	"guajian": "thrust", "luoyan": "heavy", "lianhua": "spin", "pofeng": "thrust", "xingyu": "throw", "jili": "throw", "hanfeng": "heavy", "binghe": "smash",
	"xiewei": "thrust", "duanlang": "heavy", "hengsao": "spin", "yunxia": "cast", "dubao": "palm", "chuanlin": "thrust", "zuibu": "smash", "huixuan": "throw", "binglao": "cast"}

## An art as a string of body moves: [ends at (share of the cast), pose, side]. Each move
## runs its own stance, wind-up, strike and recovery, timed to when the art's blows land.
const ART_SEQ := {
	"palm": [[0.66, "cloud", 1], [1.0, "palm", 1]],
	"star": [[0.07, "wind", 1], [0.22, "thrust", 1], [0.37, "thrust", 1], [0.52, "thrust", 1], [0.72, "back", 1], [1.0, "thrust", 1]],
	"fuhu": [[0.06, "wind", 1], [0.22, "punch", 1], [0.38, "punch", -1], [0.54, "punch", 1], [0.64, "wind", 1], [1.0, "palm", 1]],
	"bell": [[1.0, "brace", 1]],
	"fanyin": [[1.0, "brace", 1]],
	"fly": [[1.0, "throw", 1]],
	"duwu": [[0.3, "wind", 1], [1.0, "throw", 1]],
	"lie": [[1.0, "smash", 1]],
	"xuan": [[1.0, "kick", 1]],
	"zhi": [[1.0, "point", 1]],
	"gui": [[1.0, "pray", 1]],
	"chun": [[1.0, "pray", 1]],
	"lian": [[1.0, "pray", 1]],
	"chunyang": [[0.4, "wind", 1], [1.0, "thrust", 1]],
	"xiegou": [[0.5, "thrust", 1], [0.7, "back", 1], [1.0, "slash", 1]],
	"hanyue": [[0.3, "wind", 1], [1.0, "spin", 1]],
	"guajian": [[0.2, "wind", 1], [1.0, "thrust", 1]],
	"luoyan": [[0.3, "slash", 1], [0.56, "slash", -1], [0.66, "wind", 1], [1.0, "heavy", 1]],
	"xingyu": [[0.25, "wind", 1], [1.0, "throw", 1]],
	"jili": [[0.3, "wind", 1], [1.0, "throw", 1]],
	"hanfeng": [[0.25, "wind", 1], [1.0, "heavy", 1]],
	"binghe": [[1.0, "smash", 1]],
	"xiewei": [[0.44, "wind", 1], [1.0, "thrust", 1]],
	"duanlang": [[0.25, "wind", 1], [1.0, "heavy", 1]],
	"hengsao": [[0.3, "wind", 1], [1.0, "spin", 1]],
	"yunxia": [[1.0, "pray", 1]],
	"dubao": [[0.4, "wind", 1], [1.0, "palm", 1]],
	"zuibu": [[0.33, "smash", 1], [0.66, "smash", -1], [1.0, "smash", 1]],
	"huixuan": [[0.3, "wind", 1], [1.0, "throw", 1]],
	"binglao": [[0.7, "pray", 1], [1.0, "smash", 1]],
}

func art_pose(k: String, p: float, c: Dictionary) -> Dictionary:
	var dir := 1.0 if (int(c.get("n", 0)) % 2 == 0) else -1.0
	if k == "qianxing":
		# a flurry: one full thrust for every stab
		var nn: int = maxi(1, int(c.get("nn", 8)))
		var u := clampf((p - 0.08) / 0.84, 0.0, 0.999) * nn
		return {"ty": "clip", "c": THRUSTS[int(u) % 2], "p": 0.1 + fmod(u, 1.0) * 0.75, "hp": 0.42, "dir": 1.0}
	if k == "pofeng":
		# a storm of staff blows, then the last one into the ground
		if p >= 0.7:
			return {"ty": "smash", "p": clampf((p - 0.7) / 0.3, 0.0, 1.0), "dir": 1.0}
		var nn2: int = maxi(1, int(c.get("nn", 6)))
		var u3 := clampf((p - 0.06) / 0.62, 0.0, 0.999) * nn2
		return {"ty": "thrust" if int(u3) % 2 == 0 else "slash", "p": 0.15 + fmod(u3, 1.0) * 0.6, "dir": 1.0 if int(u3) % 2 == 0 else -1.0}
	if k == "lianzhu":
		# one draw and loose for every arrow
		var na: int = maxi(1, int(c.get("nn", 5)))
		var d0: float = float(c.get("d", 1.0))
		var ua := (p * d0 - 0.18) / 0.12
		if ua < 0.0:
			return {"ty": "draw", "p": 0.5 * clampf(p * d0 / 0.18, 0.0, 0.99), "hp": 0.5, "dir": 1.0}
		if ua >= na - 1:
			return {"ty": "draw", "p": 0.5 + 0.5 * clampf((ua - (na - 1)) * 0.12 / 0.32, 0.0, 1.0), "hp": 0.5, "dir": 1.0}
		return {"ty": "draw", "p": 0.5 * (0.45 + 0.54 * fmod(ua, 1.0)), "hp": 0.5, "dir": 1.0}
	if k == "chuanyun":
		return {"ty": "draw", "p": 0.3 + 0.7 * p, "hp": 0.51, "dir": 1.0}       # it comes off the charge already drawn
	if k == "jianyu":
		return {"ty": "draw", "p": p, "hp": 0.4, "dir": 1.0, "sky": true}
	if k == "claw" or k == "qingying":
		# one cut each way for every blow
		var hits: float = 3.0 if k == "claw" else float(maxi(1, c.get("tg", []).size()))
		var u2 := clampf(p, 0.0, 0.999) * hits
		return {"ty": "slash", "p": 0.1 + fmod(u2, 1.0) * 0.75, "dir": 1.0 if int(u2) % 2 == 0 else -1.0}
	var seq = ART_SEQ.get(k)
	if seq == null:
		return {"ty": CAST_POSE.get(k, "cast"), "p": p, "dir": dir}
	var p0 := 0.0
	var n_th := 0
	for sg in seq:
		if p <= sg[0]:
			var sp := clampf((p - p0) / (sg[0] - p0), 0.0, 1.0)
			if k == "star" and sg[1] == "thrust":
				# 回马枪: three quick thrusts, then the lunge that turns back on the chaser
				var last: bool = sg == seq[-1]
				return {"ty": "clip", "c": "Spear_Lunge" if last else THRUSTS[n_th % 2], "p": sp, "hp": 0.45, "dir": 1.0}
			return {"ty": sg[1], "p": sp, "dir": float(sg[2])}
		if sg[1] == "thrust":
			n_th += 1
		p0 = sg[0]
	return {"ty": seq[-1][1], "p": 1.0, "dir": 1.0}

func upd_cast(dt: float, m: Array) -> void:
	var C: Dictionary = P.cast
	C.t += dt
	var pr: float = minf(1.0, C.t / C.d)
	var fx := sin(P.face)
	var fz := cos(P.face)
	var L: int = C.L
	var pw: float = C.get("pw", 1.0)
	var pwr := 1.0 + (pw - 1.0) * 0.6       # a charged art hits this much harder
	var wid := 1.0 + (pw - 1.0) * 0.3       # and reaches this much farther
	if Arts.HOLD.has(C.k) and sk_held(int(C.get("i", -1))) and float(C.ext) < float(Arts.HOLD[C.k]) and G.S.qi > Arts.HOLD_QI * dt:
		# 按住: the art goes on for as long as the button is down
		C.d += dt
		C.ext += dt
		G.S.qi -= Arts.HOLD_QI * dt
		if C.k == "gui" and P.regen:
			P.regen.t += dt
	match C.k:
		"arc":
			if not C.f and C.t > 0.21:
				C.f = true
				var big := L >= 10
				var link: bool = now - float(P.lastDash) < 1.3       # straight out of 燕回步
				if link:
					num(P.x, 2.7, P.z, "燕月", "t")
				var das: Array = [0.0, -0.3, 0.3] if (L >= 5 or link) else [0.0]
				if L >= 5 and link:
					das = [0.0, -0.3, 0.3, -0.6, 0.6]
				for da in das:
					var fa: float = P.face + da
					var ax := sin(fa)
					var az := cos(fa)
					proj({"x": P.x + ax, "z": P.z + az, "dx": ax, "dz": az, "sp": 26.0 if big else 20.0, "l": 0.75, "r": 2.4 if big else 1.9, "own": "p",
						"dmg": G.ATK() * 2.1 * G.sk_mul("arc") * (0.7 if da != 0.0 else 1.0), "col": 0xbff6ff, "sk": "arc",
						"vis": {"t": "sector", "r0": 1.3 if big else 1.1, "r1": 2.4 if big else 1.9, "ang": 2.1 if big else 1.9}})
				sfx("swing"); shake(0.15)
		"palm":
			if pr > 0.12 and pr < 0.62:
				P.ghT -= dt
				if P.ghT <= 0:
					P.ghT = 0.09
					ghost(0x9fdcff)
				var R := (7.0 if L >= 5 else 6.0) * wid
				for e in EN:
					if e.dead or not in_view(e): continue
					var dx: float = P.x - e.x
					var dz: float = P.z - e.z
					var d := hyp(dx, dz)
					if d < R + e.rad and d > 1.3:
						var tx := -dz / d
						var tz := dx / d
						var pull: float = (2.2 if major(e) else 5.5) * dt
						e.x += (dx / d * 0.8 + tx * 0.6) * pull
						e.z += (dz / d * 0.8 + tz * 0.6) * pull
				if randf() < 0.5:
					var a := rand(0, TAU)
					var rr := rand(2, R)
					burst(P.x + cos(a) * rr, 0.4, P.z + sin(a) * rr, 1, 0xbfe8ff, 2, {"life": 0.5, "gr": 0, "dx": -sin(a) * 3, "dz": cos(a) * 3})
			if not C.get("w") and pr > 0.3:
				C.w = 1; sfx("swing"); shock(P.x, P.z, 3, 0xbfe8ff, 0.5)
			if not C.get("w2") and pr > 0.48:
				C.w2 = 1; sfx("swing"); shock(P.x, P.z, 3.6, 0xbfe8ff, 0.5)
			if not C.f and pr >= 0.72:
				C.f = true
				shock(P.x, P.z, 7.6 if L >= 5 else 6.4, 0x9fdcff, 0.5)
				shock(P.x + fx * 1.2, P.z + fz * 1.2, 4, 0xffffff, 0.3)
				slash(P.x, P.z, P.face, 0.6, 5.2, 1.4, 0xbfe8ff, 1.1, 0.25, 0)
				burst(P.x + fx, 1.1, P.z + fz, 60, 0xbfe8ff, 13, {"life": 0.5, "gr": 0, "dx": fx * 10, "dz": fz * 10})
				burst(P.x, 0.2, P.z, 30, 0xa89a80, 7, {"life": 0.8, "gr": -2, "flat": true, "sx": 1})
				crack(P.x + fx * 1.4, P.z + fz * 1.4, 3.2)
				flash(0.3); shake(0.9); punch(1); impact(0.8); sfx("boom"); buzz(60); hitstop(0.09)
				for e in EN.duplicate():
					if e.dead or not in_view(e): continue
					var dx: float = e.x - P.x
					var dz: float = e.z - P.z
					var d := hyp(dx, dz)
					var front := (dx * fx + dz * fz) / maxf(d, 0.001)
					if d < (7.2 if L >= 5 else 6.0) * wid + e.rad:
						hit_e(e, G.ATK() * (2.8 if front > 0.2 else 2.0) * pwr * G.sk_mul("palm"), 24 if front > 0.2 else 16, dx / maxf(d, 0.001), dz / maxf(d, 0.001), true, {"col": 0xbfe8ff, "hs": 0.12, "sk": "palm"})
						if e.d.get("armor", 0):
							e.poise = e.grit if e.guard <= 0 else 0.0
			if L >= 10 and C.f and not C.get("f2") and pr > 0.86:
				C.f2 = true
				shock(P.x, P.z, 9, 0x9fdcff, 0.45); sfx("boom"); shake(0.4)
				_ring_hit(P.x, P.z, 8.5, 1.2 * G.sk_mul("palm"), 12, true, {"col": 0xbfe8ff, "hs": 0.06, "sk": "palm"})
		"tide":
			if pr > 0.16 and pr < 0.52:
				P.x += fx * 7 * dt
				P.z += fz * 7 * dt
			if not C.f and pr >= 0.56:
				C.f = true
				var ox: float = P.x
				var oz: float = P.z
				var n := 7 if L >= 5 else 5
				var col := 0xffa040
				if C.get("early"):
					# 二段: slam straight down where you stand
					num(ox, 2.8, oz, "砸", "t")
					shock(ox, oz, 4.2, col, 0.45); shock(ox, oz, 2.4, 0xffffff, 0.3); crack(ox, oz, 3.0)
					burst(ox, 0.3, oz, 30, 0xc8a070, 9, {"life": 0.6, "gr": -8, "up": 6})
					flash(0.25); shake(0.9); punch(0.9); impact(0.7); sfx("boom"); buzz(60); hitstop(0.08)
					_ring_hit(ox, oz, 4.0, 2.9 * G.sk_mul("tide"), 14, true, {"col": col, "hs": 0.1, "sk": "tide", "pb": 1.4})
					n = 0
				else:
					shock(ox + fx * 1.6, oz + fz * 1.6, 3.4, col, 0.4); crack(ox + fx * 1.6, oz + fz * 1.6, 2.6)
					flash(0.25); shake(0.8); punch(0.9); impact(0.7); sfx("boom"); buzz(60); hitstop(0.08)
					for e in EN.duplicate():
						if e.dead: continue
						if hyp(e.x - ox - fx * 1.6, e.z - oz - fz * 1.6) < 2.6 + e.rad and not blocked(ox, oz, e.x, e.z):
							hit_e(e, G.ATK() * 2.4 * G.sk_mul("tide"), 12, fx, fz, true, {"col": col, "hs": 0.1, "sk": "tide"})
				for i in range(1, n + 1):
					later(i * 0.075, func():
						var x: float = ox + fx * (2.2 + i * 1.5)
						var z: float = oz + fz * (2.2 + i * 1.5)
						if blocked(ox, oz, x, z): return
						shock(x, z, 2.2, col, 0.35); crack(x, z, 1.7)
						burst(x, 0.3, z, 16, 0xc8a070, 8, {"life": 0.6, "gr": -8, "up": 6}); burst(x, 0.6, z, 8, col, 5, {"life": 0.4, "gr": 0})
						for e in EN.duplicate():
							if e.dead: continue
							if hyp(e.x - x, e.z - z) < 2 + e.rad and not blocked(x, z, e.x, e.z):
								hit_e(e, G.ATK() * 1.1 * G.sk_mul("tide"), 8, fx, fz, i == n, {"col": col, "hs": 0.03, "sk": "tide", "pb": 1.4})
						shake(0.25)
						if i % 2:
							A.hit(true))
		"star":
			if pr > 0.52 and pr < 0.68:
				P.x -= fx * 9 * dt
				P.z -= fz * 9 * dt
				P.ghT -= dt
				if P.ghT <= 0:
					P.ghT = 0.05; ghost(0xff8a6a)
			if pr > 0.76 and pr < 0.86:
				P.x += fx * 26 * dt
				P.z += fz * 26 * dt
				P.ghT -= dt
				if P.ghT <= 0:
					P.ghT = 0.03; ghost(0xff8a6a)
			var hs := [0.16, 0.31, 0.46]
			if C.n < 3 and pr >= hs[C.n]:
				C.n += 1
				sfx("thrust")
				slash(P.x, P.z, P.face, 0.5, 3.8, 0.35, 0xff8a5a, 1.15, 0.12, 0)
				for e in EN.duplicate():
					if e.dead or not in_view(e): continue
					var dx: float = e.x - P.x
					var dz: float = e.z - P.z
					var d := hyp(dx, dz)
					if d > 4 + e.rad: continue
					if d > 0.6 and (dx * fx + dz * fz) / d < 0.6: continue
					hit_e(e, G.ATK() * 0.9 * G.sk_mul("star"), 5, fx, fz, false, {"col": 0xff8a5a, "hs": 0.04, "sk": "star"})
			if not C.f and pr >= 0.84:
				C.f = true
				sfx("thrust"); sfx("boom"); flash(0.2); shake(0.6); punch(0.8); impact(0.5); buzz(50); hitstop(0.06)
				slash(P.x, P.z, P.face, 0.4, 7, 0.3, 0xffc08a, 1.15, 0.2, 0)
				burst(P.x + fx * 2, 1.1, P.z + fz * 2, 40, 0xff8a5a, 12, {"life": 0.4, "gr": 0, "dx": fx * 14, "dz": fz * 14})
				proj({"x": P.x + fx, "z": P.z + fz, "dx": fx, "dz": fz, "sp": 30.0, "l": 0.5 if L >= 5 else 0.38, "r": 1.3, "own": "p", "dmg": G.ATK() * 2.6 * pw * G.sk_mul("star"), "col": 0xffa070, "sk": "star", "vis": {"t": "sector", "r0": 0.2, "r1": 3.2, "ang": 0.35}})
		"bell":
			if not C.f and pr >= 0.5:
				C.f = true
				P.shield = 6.0 if L >= 5 else 4.0
				P.bellT = 0.0
				P.bellAbs = 0.0
				P.st2 = {"k": "bell", "until": now + float(P.shield)}
				sfx("bell"); flash(0.25); shake(0.6); impact(0.4)
				shock(P.x, P.z, 5, 0xffd060, 0.5); shock(P.x, P.z, 3, 0xffffff, 0.3)
				burst(P.x, 1.2, P.z, 50, 0xffd060, 9, {"life": 0.6, "gr": 0})
				_ring_hit(P.x, P.z, 4.5, 1.3 * G.sk_mul("bell"), 16, true, {"col": 0xffd060, "hs": 0.08, "sk": "bell"})
				_aid("bell", L, 1.0, 0xffd060)
		"fly":
			if not C.f and pr >= 0.48:
				C.f = true
				sfx("swing"); sfx("thrust")
				var n := 8 if L >= 5 else 6
				for i in n:
					var a: float = P.face + (float(i) / (n - 1) - 0.5) * 1.5
					var ax := sin(a)
					var az := cos(a)
					proj({"x": P.x + ax * 0.6, "z": P.z + az * 0.6, "dx": ax, "dz": az, "sp": 17.0, "l": 1.1, "r": 0.5, "own": "p", "dmg": G.ATK() * 0.85 * G.sk_mul("fly"), "col": 0x9affd0, "sk": "fly", "home": true, "once": true, "vis": {"t": "needle"}})
		"claw":
			if C.t < 0.16:
				P.x += fx * 26 * dt
				P.z += fz * 26 * dt
			var al := 1 if C.n % 2 else -1
			var times := [0.18, 0.29, 0.4, 0.5]
			var nh := 4 if L >= 5 else 3
			if C.n < nh and C.t >= times[C.n]:
				C.n += 1
				var tot := 0
				for e in EN.filter(func(q): return not q.dead):
					var dx: float = e.x - P.x
					var dz: float = e.z - P.z
					var d := hyp(dx, dz)
					if d > 2.8 + e.rad or not in_view(e): continue
					if d > 0.6 and (dx * fx + dz * fz) / d < 0.3: continue
					tot += hit_e(e, G.ATK() * 0.95 * G.sk_mul("claw"), 4, dx / maxf(d, 0.001), dz / maxf(d, 0.001), C.n == nh, {"col": 0xff4a6a, "hs": 0.05, "sk": "claw"})
				slash(P.x, P.z, P.face + al * 0.3, 0.8, 2.6, 1.6, 0xff3a5a, 1.1, 0.14, al * 0.8)
				if tot > 0:
					# 嗜血: the lower your own blood, the more it drinks
					var h := int(round(tot * (0.4 if L >= 10 else 0.25) * (1.0 + 0.8 * (1.0 - float(G.S.hp) / maxf(1.0, G.S.mhp)))))
					G.S.hp = mini(G.S.mhp, G.S.hp + h)
					num(P.x, 2.2, P.z, "+" + str(h), "h")
					burst(P.x, 1, P.z, 6, 0xff4a6a, 2, {"life": 0.4, "gr": 2})
		"lie":
			if pr < 0.55:
				player_ch.lift = sin(pr / 0.55 * PI) * 0.9
			if not C.f and pr >= 0.55:
				C.f = true
				var R := (5.2 if L >= 5 else 4.4) * wid
				var col := 0xffb870
				shock(P.x, P.z, R, col, 0.5); shock(P.x, P.z, R * 0.55, 0xffffff, 0.3); crack(P.x, P.z, 2.8)
				burst(P.x, 0.3, P.z, 40, 0xb89a70, 10, {"life": 0.8, "gr": -12, "up": 7}); burst(P.x, 0.6, P.z, 24, col, 7, {"life": 0.4, "gr": 0})
				flash(0.25); shake(0.85); punch(0.9); impact(0.6); sfx("boom"); buzz(60); hitstop(0.08)
				_ring_hit(P.x, P.z, R, 2.2 * pwr * G.sk_mul("lie"), 14, true, {"col": col, "hs": 0.1, "sk": "lie"})
				if L >= 10:
					var ox: float = P.x
					var oz: float = P.z
					later(0.28, func():
						shock(ox, oz, R + 2.2, col, 0.45); crack(ox, oz, 3.6); sfx("boom"); shake(0.4)
						for e in EN.duplicate():
							if e.dead: continue
							var dx: float = e.x - ox
							var dz: float = e.z - oz
							var d := hyp(dx, dz)
							if d < R + 2.2 + e.rad and not blocked(ox, oz, e.x, e.z):
								hit_e(e, G.ATK() * 1.0 * G.sk_mul("lie"), 8, dx / maxf(d, 0.001), dz / maxf(d, 0.001), false, {"col": col, "hs": 0.04, "sk": "lie"})
								if not e.dead:
									afflict(e, "stun", 1.0))
		"xuan":
			P.face = C.f0 + C.t * 22
			if m[2] > 0.2:
				P.x += m[0] / m[2] * 6 * dt
				P.z += m[1] / m[2] * 6 * dt
			P.ghT -= dt
			if P.ghT <= 0:
				P.ghT = 0.07; ghost(0xffe0a0)
			C.tk -= dt
			if C.tk <= 0:
				C.tk = 0.15
				C.n += 1
				var R := 3.4 if L >= 10 else 2.8
				var last: bool = C.t + 0.15 >= C.d
				slash(P.x, P.z, P.face, 0.6, R, 2.4, 0xffe0a0, 0.9, 0.12, 1.2)
				sfx("swing")
				burst(P.x, 0.3, P.z, 6, 0xd8c8a8, 4, {"life": 0.4, "gr": 1, "flat": true})
				_ring_hit(P.x, P.z, R, 0.75 * G.sk_mul("xuan"), 12 if last else 5, last, {"col": 0xffe0a0, "hs": 0.03, "sk": "xuan"})
			if C.t >= C.d:
				P.face = C.f0
		"zhi":
			if not C.f and C.t > 0.16:
				C.f = true
				sfx("thrust"); shake(0.15)
				var ds: Array = [-0.12, 0.0, 0.12] if L >= 10 else ([-0.07, 0.07] if L >= 5 else [0.0])
				for da in ds:
					var a: float = P.face + da
					var ax := sin(a)
					var az := cos(a)
					proj({"x": P.x + ax, "z": P.z + az, "dx": ax, "dz": az, "sp": 38.0, "l": 0.6, "r": 0.9, "own": "p", "dmg": G.ATK() * 2.3 * G.sk_mul("zhi") * (0.8 if ds.size() > 1 else 1.0), "col": 0xd8c8ff, "sk": "zhi", "y": 1.2, "vis": {"t": "sector", "r0": 0.12, "r1": 2.4, "ang": 0.22}})
				burst(P.x + fx, 1.2, P.z + fz, 14, 0xe8dcff, 8, {"life": 0.3, "gr": 0, "dx": fx * 10, "dz": fz * 10})
		"gui":
			if not C.f and pr >= 0.5:
				C.f = true
				var pct := 0.5 if L >= 10 else (0.4 if L >= 5 else 0.3)
				P.regen = {"t": 3.0, "per": G.S.mhp * pct / 3.0, "half": L >= 10}
				P.regT = 0.0
				sfx("bell"); shock(P.x, P.z, 3.2, 0x8affb0, 0.6); shock(P.x, P.z, 1.8, 0xffffff, 0.3)
				burst(P.x, 1.1, P.z, 40, 0x8affb0, 5, {"life": 0.9, "gr": 2, "up": 2}); flash(0.15)
				_aid("gui", L, 1.0, 0x8affb0)
		"chun":
			if not C.f and pr >= 0.45:
				C.f = true
				var pct := (0.4 if L >= 10 else (0.3 if L >= 5 else 0.25)) * pwr
				_heal_in(int(round(G.S.mhp * pct)))
				if L >= 10:
					P.regen = {"t": 2.0, "per": G.S.mhp * 0.05, "half": false}
					P.regT = 0.0
				sfx("bell"); shock_base(P.x, P.z, 2.6, 0x8affc8, 0.55); shock_base(P.x, P.z, 1.4, 0xffffff, 0.3)
				burst(P.x, 0.4, P.z, 46, 0x8affc8, 4, {"life": 1.0, "gr": 3, "up": 3, "sx": 0.6}); burst(P.x, 1.6, P.z, 16, 0xffffff, 3, {"life": 0.6, "gr": 2, "up": 2}); flash(0.1)
				_aid("chun", L, pwr, 0x8affc8)
		"lian":
			if not C.f and pr >= 0.5:
				C.f = true
				P.buf = {"t": 12.0 if L >= 10 else (10.0 if L >= 5 else 8.0), "atk": 0.4 if L >= 10 else (0.3 if L >= 5 else 0.2), "def": 0.3 if L >= 10 else (0.25 if L >= 5 else 0.2), "heal": L >= 10, "tk": 0.0}
				sfx("bell"); shock_base(P.x, P.z, 3.4, 0xffd860, 0.6); shock_base(P.x, P.z, 2, 0xffffff, 0.35)
				burst(P.x, 0.2, P.z, 40, 0xffd860, 5, {"life": 0.9, "gr": 2, "up": 2, "flat": true}); flash(0.12)
				toast("金莲护法：攻击提升，受伤减少", 1.6)
				P.st2 = {"k": "lian", "until": now + float(P.buf.t)}
				_aid("lian", L, 1.0, 0xffd860)
		"dupalm":
			if not C.f and pr >= 0.4:
				C.f = true
				var R := 3.4 if L >= 5 else 2.9
				var Aa := 1.5 if L >= 5 else 1.1
				var dps := G.ATK() * (0.6 if L >= 5 else 0.45) * G.sk_mul("dupalm")
				sfx("swing")
				slash(P.x, P.z, P.face, 0.6, R, Aa * 2, 0x8aff4a, 1.1, 0.22, 0)
				burst(P.x + fx * 1.6, 1.1, P.z + fz * 1.6, 30, 0x8aff4a, 7, {"life": 0.6, "gr": 1, "dx": fx * 6, "dz": fz * 6})
				shake(0.2)
				for e in EN.duplicate():
					if e.dead or not in_view(e): continue
					var dx: float = e.x - P.x
					var dz: float = e.z - P.z
					var d := hyp(dx, dz)
					if d > R + e.rad: continue
					var da := ang_d(P.face, atan2(dx, dz))
					if absf(da) > Aa and d > 1.2: continue
					hit_e(e, G.ATK() * 1.3 * G.sk_mul("dupalm"), 7, dx / maxf(d, 0.001), dz / maxf(d, 0.001), false, {"col": 0x8aff4a, "hs": 0.05, "sk": "dupalm"})
					if not e.dead:
						var old = e.fx.get("poison")
						if old != null:
							# 叠毒: every palm deepens it
							poison_e(e, minf(dps * 3.0, float(old.dps) + dps * 0.6), 5, L >= 10)
							num(e.x, 2.6 * sc_of(e), e.z, "毒深", "t")
						else:
							poison_e(e, dps, 5, L >= 10)
		"duwu":
			if not C.f and pr >= 0.45:
				C.f = true
				sfx("thrust")
				burst(P.x + fx, 1.3, P.z + fz, 24, 0x9aff5a, 8, {"life": 0.4, "gr": 0, "dx": fx * 8, "dz": fz * 8})
				add_cloud(P.x + fx * 3.2, P.z + fz * 3.2, 3.8 if L >= 5 else 3.0, 6.0 if L >= 10 else 4.0, G.ATK() * (0.8 if L >= 10 else 0.4) * G.sk_mul("duwu"))
				P.st2 = {"k": "duwu", "until": now + (6.0 if L >= 10 else 4.0), "x": P.x + fx * 3.2, "z": P.z + fz * 3.2}
		"liuyun":
			if not C.f and pr >= 0.66:
				C.f = true
				sfx("swing"); sfx("bell"); shock(P.x, P.z, 2.6, 0xbff6ff, 0.4)
				burst(P.x, 1.2, P.z, 30, 0xbff6ff, 6, {"life": 0.5, "gr": 0})
				start_orbs(L)
				P.st2 = {"k": "liuyun", "until": now + float(P.orb.t)}
		"chunyang":
			if pr < 0.5 and randf() < 0.7:
				var a := rand(0, TAU)
				var r := rand(1.5, 3)
				burst(P.x + cos(a) * r, rand(0.5, 2), P.z + sin(a) * r, 1, 0xfff0b0, 2, {"life": 0.35, "gr": 0, "dx": -cos(a) * 7, "dz": -sin(a) * 7})
			if not C.f and pr >= 0.55:
				C.f = true
				fire_beam(L, pwr, wid)
				if L >= 10:
					later(0.3, func(): fire_beam(L, 0.8 * pwr, wid))
		"fuhu":
			if pr < 0.5:
				P.x += fx * 2.2 * dt
				P.z += fz * 2.2 * dt
			var hs := [0.16, 0.32, 0.48]
			if C.n < 3 and pr >= hs[C.n]:
				C.n += 1
				var R := 2.9 if L >= 5 else 2.5
				var bm := _beat(C)
				sfx("swing")
				slash(P.x, P.z, P.face + (0.25 if C.n % 2 else -0.25), 0.5, R, 0.9, 0xffc060, 1.25, 0.1, 0)
				burst(P.x + fx * 1.4, 1.25, P.z + fz * 1.4, 10, 0xffc060, 6, {"life": 0.3, "gr": 0, "dx": fx * 7, "dz": fz * 7})
				for e in EN.duplicate():
					if e.dead or not in_view(e): continue
					var dx: float = e.x - P.x
					var dz: float = e.z - P.z
					var d := hyp(dx, dz)
					if d > R + e.rad: continue
					if d > 0.6 and (dx * fx + dz * fz) / d < 0.45: continue
					hit_e(e, G.ATK() * (1.0 if L >= 5 else 0.85) * bm * G.sk_mul("fuhu"), 4, fx, fz, bm > 1.0, {"col": 0xffc060, "hs": 0.04, "sk": "fuhu"})
			if not C.f and pr >= 0.76:
				C.f = true
				var R := 3.6 if L >= 5 else 3.1
				var bm := _beat(C)
				sfx("boom"); flash(0.18); shake(0.6); punch(0.8); impact(0.5); buzz(40); hitstop(0.07)
				shock(P.x + fx * 1.5, P.z + fz * 1.5, 2.6, 0xffc060, 0.4)
				slash(P.x, P.z, P.face, 0.5, R + 0.6, 1.3, 0xffe0a0, 1.2, 0.2, 0)
				burst(P.x + fx * 1.8, 1.2, P.z + fz * 1.8, 40, 0xffc060, 12, {"life": 0.45, "gr": 0, "dx": fx * 12, "dz": fz * 12})
				for e in EN.duplicate():
					if e.dead or not in_view(e): continue
					var dx: float = e.x - P.x
					var dz: float = e.z - P.z
					var d := hyp(dx, dz)
					if d > R + e.rad: continue
					if d > 0.6 and (dx * fx + dz * fz) / d < 0.3: continue
					hit_e(e, G.ATK() * 2.2 * bm * G.sk_mul("fuhu"), 18, fx, fz, true, {"col": 0xffc060, "hs": 0.09, "sk": "fuhu"})
				if L >= 10:
					var ox: float = P.x + fx * 2
					var oz: float = P.z + fz * 2
					later(0.12, func():
						shock(ox, oz, 5, D.FXGOLD, 0.5); shock(ox, oz, 3, 0xffffff, 0.3)
						burst(ox, 1, oz, 50, D.FXGOLD, 10, {"life": 0.6, "gr": 0}); sfx("boom"); shake(0.5); num(ox, 2.8, oz, "虎啸", "t")
						_ring_hit(ox, oz, 5, 1.2 * G.sk_mul("fuhu"), 20, true, {"col": D.FXGOLD, "hs": 0.05, "sk": "fuhu"}))
		"fanyin":
			if pr < 0.45 and randf() < 0.6:
				burst(P.x, 1.6, P.z, 2, 0xffd860, 1.5, {"life": 0.4, "gr": -1, "up": 1})
			if not C.f and pr >= 0.48:
				C.f = true
				var R := (7.5 if L >= 10 else 6.0) * wid
				var st := (3.0 if L >= 10 else (2.2 if L >= 5 else 1.6)) * (1.0 + (pw - 1.0) * 0.5)
				var ox: float = P.x
				var oz: float = P.z
				sfx("bell"); sfx("boom"); flash(0.2); shake(0.7); impact(0.5); buzz(60)
				num(ox, 3, oz, "梵", "t")
				for i in (4 if L >= 10 else 3):
					later(i * 0.12, func():
						shock(ox, oz, R * (0.55 + i * 0.2), 0xffffff if i % 2 else 0xffd860, 0.5)
						burst(ox, 1.4, oz, 16, 0xffd860, 7 + i * 2, {"life": 0.45, "gr": 0}))
				for e in EN.duplicate():
					if e.dead: continue
					var dx: float = e.x - ox
					var dz: float = e.z - oz
					var d := hyp(dx, dz)
					if d > R + e.rad: continue
					hit_e(e, G.ATK() * 1.0 * G.sk_mul("fanyin"), 7, dx / maxf(d, 0.001), dz / maxf(d, 0.001), false, {"col": 0xffd860, "hs": 0.05, "sk": "fanyin"})
					if not e.dead:
						afflict(e, "stun", st)
		"qingying":
			var i := int(floor((C.t - 0.05) / 0.17))
			if C.t >= 0.05 and C.n <= i and C.n < maxi(1, C.tg.size()):
				var e = C.tg[C.n] if C.n < C.tg.size() else null
				C.n += 1
				ghost(0x9affd0)
				sfx("swing")
				if e and not e.dead and in_view(e):
					var dx: float = e.x - P.x
					var dz: float = e.z - P.z
					var d := maxf(hyp(dx, dz), 0.001)
					var ux := dx / d
					var uz := dz / d
					var back: float = e.rad + 0.75
					burst(P.x, 1, P.z, 10, 0x9affd0, 4, {"life": 0.4, "gr": 0})
					P.x = e.x - ux * back
					P.z = e.z - uz * back
					P.face = atan2(ux, uz)
					slash(P.x, P.z, P.face, 0.4, 2.4, 1.2, 0x9affd0, 1.1, 0.14, (1 if C.n % 2 else -1) * 0.7)
					burst(e.x, 1.2, e.z, 16, 0xe8fff4, 6, {"life": 0.35, "gr": 0})
					hit_e(e, G.ATK() * (1.9 if L >= 10 else 1.5) * G.sk_mul("qingying"), 6, ux, uz, C.n == C.tg.size(), {"col": 0x9affd0, "hs": 0.05, "sk": "qingying"})
				elif not blocked(P.x, P.z, P.x + sin(P.face) * 4, P.z + cos(P.face) * 4):
					P.x += sin(P.face) * 4
					P.z += cos(P.face) * 4
					slash(P.x, P.z, P.face, 0.4, 2.4, 1.2, 0x9affd0, 1.1, 0.14, 0.7)
				if L >= 7:
					burst(P.x, 0.2, P.z, 8, 0xe8fff4, 3, {"life": 0.5, "gr": 1, "flat": true})
		"hanyue":
			if not C.f and pr >= 0.5:
				C.f = true
				frost_ring(P.x, P.z, 5.5 if L >= 5 else 4.5, 2.5 if L >= 10 else (2.0 if L >= 5 else 1.5), 1)
				if L >= 10:
					var ox: float = P.x
					var oz: float = P.z
					later(0.3, func(): frost_ring(ox, oz, 7.5, 1.5, 0.7))
		"xiegou":
			if not C.f and pr >= 0.28:
				C.f = true
				sfx("thrust")
				var Aa := 0.8 if L >= 5 else 0.55
				var n := 5 if L >= 5 else 3
				var tg: Array = EN.filter(func(e):
					if e.dead or (e.spar and fight == null) or not in_view(e): return false
					var dx: float = e.x - P.x
					var dz: float = e.z - P.z
					var d := hyp(dx, dz)
					if d > 7.5 + e.rad: return false
					return absf(ang_d(P.face, atan2(dx, dz))) < Aa or d < 1.2)
				tg.sort_custom(func(a, b): return hyp(a.x - P.x, a.z - P.z) < hyp(b.x - P.x, b.z - P.z))
				C.tg = tg.slice(0, n)
				if C.tg.is_empty():
					hook_line(P.x + fx * 7, P.z + fz * 7)
				for e in C.tg:
					hook_line(e.x, e.z)
					e.hk = {"x": e.x, "z": e.z}
					burst(e.x, 1.2, e.z, 10, 0xff3a5a, 5, {"life": 0.35, "gr": 0})
			if C.get("fly") != null and pr > 0.42 and pr < 0.62:
				# 二段: go to the hooked foe along the line
				var k3 := (pr - 0.42) / 0.2
				var ft: Dictionary = C.fly
				var ud := maxf(hyp(ft.x - C.fx0, ft.z - C.fz0), 0.001)
				var stop: float = maxf(0.0, ud - 1.3 - ft.rad)
				P.x = C.fx0 + (ft.x - C.fx0) / ud * stop * k3
				P.z = C.fz0 + (ft.z - C.fz0) / ud * stop * k3
				P.ghT -= dt
				if P.ghT <= 0:
					P.ghT = 0.03; ghost(0xff4a6a)
			elif C.f and pr > 0.42 and pr < 0.62:
				var k2 := (pr - 0.42) / 0.2
				for e in C.tg:
					if e.dead or e.get("hk") == null or major(e): continue
					var tx: float = P.x + fx * (1.3 + e.rad)
					var tz: float = P.z + fz * (1.3 + e.rad)
					e.x = e.hk.x + (tx - e.hk.x) * k2
					e.z = e.hk.z + (tz - e.hk.z) * k2
			if not C.get("f2") and pr >= 0.62:
				C.f2 = true
				if C.tg.size():
					A.hit(true); shake(0.4); hitstop(0.05)
				for e in C.tg:
					if e.dead: continue
					e.hk = null
					if not in_view(e): continue
					hit_e(e, G.ATK() * (2.0 if C.get("fly") != null else 1.2) * G.sk_mul("xiegou"), 2, fx, fz, C.get("fly") != null, {"col": 0xff3a5a, "hs": 0.05, "sk": "xiegou"})
					if e.dead: continue
					afflict(e, "stun", 1.0)
					burst(e.x, 1.2, e.z, 12, 0xff3a5a, 5, {"life": 0.4, "gr": 0})
					if L >= 10:
						poison_e(e, G.ATK() * 0.5, 4)
		"juanchao":
			P.face = C.f0 + C.t * 17
			if m[2] > 0.2:
				P.x += m[0] / m[2] * 4 * dt
				P.z += m[1] / m[2] * 4 * dt
			P.ghT -= dt
			if P.ghT <= 0:
				P.ghT = 0.08; ghost(0x6ac8ff)
			C.tk -= dt
			if C.tk <= 0:
				C.tk = 0.36
				C.n += 1
				var R := 4.0 if L >= 5 else 3.6
				sfx("swing_heavy"); shock(P.x, P.z, R, 0x6ac8ff, 0.4)
				slash(P.x, P.z, P.face, 0.8, R, TAU * 0.9, 0x9adcff, 0.9, 0.22, 1.4)
				burst(P.x, 0.3, P.z, 26, 0x9adcff, 8, {"life": 0.5, "gr": -6, "up": 3, "flat": true}); shake(0.3)
				_ring_hit(P.x, P.z, R, 1.15 * G.sk_mul("juanchao"), 11, true, {"col": 0x6ac8ff, "hs": 0.04, "sk": "juanchao", "pb": 1.4})
			if C.t >= C.d:
				P.face = C.f0
				if float(C.ext) > 0.3 and L < 10:
					# let go: the spin throws one wave ahead
					sfx("boom")
					proj({"x": P.x + sin(C.f0), "z": P.z + cos(C.f0), "dx": sin(C.f0), "dz": cos(C.f0), "sp": 16.0, "l": 0.6, "r": 1.6, "own": "p", "dmg": G.ATK() * 1.3 * G.sk_mul("juanchao"), "col": 0x6ac8ff, "sk": "juanchao", "y": 0.6, "vis": {"t": "sector", "r0": 1.0, "r1": 1.8, "ang": 1.4}})
				if L >= 10:
					sfx("boom")
					for i in 8:
						var a := float(i) / 8 * TAU
						var ax := sin(a)
						var az := cos(a)
						proj({"x": P.x + ax, "z": P.z + az, "dx": ax, "dz": az, "sp": 16.0, "l": 0.6, "r": 1.6, "own": "p", "dmg": G.ATK() * 1.3 * G.sk_mul("juanchao"), "col": 0x6ac8ff, "sk": "juanchao", "y": 0.6, "vis": {"t": "sector", "r0": 1.0, "r1": 1.8, "ang": 1.4}})
		"qianxing":
			if m[2] > 0.2:
				var tf := atan2(m[0], m[1])
				P.face += ang_d(P.face, tf) * minf(1.0, dt * 5)
			var ax0 := sin(P.face)
			var az0 := cos(P.face)
			var due := int(floor((C.t - 0.12) / 0.07)) + 1
			while C.n < C.nn and C.n < due and C.t >= 0.12:
				C.n += 1
				var last: bool = C.n == C.nn
				var a: float = P.face + (0.0 if last else rand(-0.18, 0.18))
				var ax := sin(a)
				var az := cos(a)
				var R := 5.2 if last else 4.4
				if C.n % 2 or last:
					sfx("thrust")
				slash(P.x, P.z, a, 0.5, R, 0.4 if last else 0.22, 0xffc08a if last else 0xff8a5a, 1.15, 0.2 if last else 0.08, 0)
				burst(P.x + ax * R * 0.8, 1.15, P.z + az * R * 0.8, 24 if last else 4, 0xffa070, 10 if last else 4, {"life": 0.25, "gr": 0, "dx": ax * 6, "dz": az * 6})
				for e in EN.duplicate():
					if e.dead: continue
					var dx: float = e.x - P.x
					var dz: float = e.z - P.z
					var d := hyp(dx, dz)
					if d > R + e.rad or not in_view(e): continue
					if d > 0.6 and (dx * ax + dz * az) / d < (0.75 if last else 0.82): continue
					hit_e(e, G.ATK() * ((2.2 if L >= 10 else 1.6) if last else 0.42) * G.sk_mul("qianxing"), 14 if last else 1.5, ax, az, last, {"col": 0xff8a5a, "hs": 0.08 if last else 0.02, "sk": "qianxing"})
				if last:
					flash(0.15); shake(0.5); punch(0.6); impact(0.4); buzz(40)
			var _u := ax0 + az0
		# ---- 华山
		"guajian":
			var ln := 10.5 if L >= 5 else 8.5
			if C.get("s2"):
				ln = clampf(float(C.ln), 3.0, ln)       # 二段: back along the line to where it began
			var col := 0xb8dcff
			if pr > 0.18 and pr < 0.6:
				var sp: float = ln / (0.42 * C.d)
				P.x += fx * sp * dt
				P.z += fz * sp * dt
				P.ghT -= dt
				if P.ghT <= 0:
					P.ghT = 0.03; ghost(col)
			if not C.f and pr >= 0.3:
				C.f = true
				sfx("thrust"); shake(0.35); punch(0.5)
				fx_hi.add({"k": "beam", "x": C.ox, "z": C.oz, "face": P.face, "len": ln + 1.0, "w": 0.45, "col": D.col(col), "l": 0.3})
				_line_hit(C.ox, C.oz, P.face, ln + 1.2, 1.5, 2.3 * G.sk_mul("guajian"), 6, {"col": col, "hs": 0.07, "sk": "guajian"})
				if not C.get("s2"):
					P.st2 = {"k": "guajian", "until": now + 2.6, "fx": C.ox, "fz": C.oz}
			if L >= 10 and not C.get("f2") and pr >= 0.82:
				C.f2 = true
				sfx("swing")
				slash(P.x, P.z, P.face + PI, 0.6, 3.2, TAU * 0.6, col, 1.1, 0.2, 1.2)
				_ring_hit(P.x, P.z, 3.2, 1.2 * G.sk_mul("guajian"), 6, false, {"col": col, "hs": 0.04, "sk": "guajian"})
		"luoyan":
			var hs3 := [0.22, 0.48, 0.8]
			var col := 0xcce6ff
			var big := 1.25 if L >= 5 else 1.0
			player_ch.lift = sin(clampf(pr / 0.8, 0.0, 1.0) * PI) * 1.1 if pr < 0.8 else 0.0
			if C.n < 3 and pr >= hs3[C.n]:
				var i: int = C.n
				C.n += 1
				var last := i == 2
				var bm := _beat(C)
				sfx("swing_heavy" if last else "swing")
				var R: float = (3.0 + i * 0.7) * big
				slash(P.x, P.z, P.face, 0.6, R, 2.2 + i * 0.5, col, 1.2, 0.22, 1.2 if i % 2 == 0 else -1.2)
				_cone_hit(R, 1.2 + i * 0.15, (1.0 + i * 0.6) * bm * G.sk_mul("luoyan"), 4.0 + i * 5.0, last, {"col": col, "hs": 0.05 + i * 0.03, "sk": "luoyan"})
				if last:
					shake(0.7); sfx("boom"); punch(0.8); impact(0.5); buzz(45)
					shock(P.x + fx * 1.8, P.z + fz * 1.8, R, col, 0.4); crack(P.x + fx * 1.8, P.z + fz * 1.8, R * 0.7)
					if L >= 10:
						shock(P.x, P.z, R + 1.2, 0xffffff, 0.45)
						_ring_hit(P.x, P.z, R + 1.2, 1.0 * G.sk_mul("luoyan"), 9, false, {"col": col, "hs": 0.03, "sk": "luoyan"})
		# ---- 丐帮
		"lianhua":
			var col := 0xdbb86b
			var per: float = float(C.d0) / (4 if L >= 5 else 3)       # one sweep takes this long
			P.face = C.f0 + C.t / per * TAU
			if m[2] > 0.2:
				P.x += m[0] / m[2] * 3 * dt
				P.z += m[1] / m[2] * 3 * dt
			if C.t >= (float(C.n) + 0.5) * per:
				C.n += 1
				var last: bool = (float(C.n) + 0.5) * per > C.d
				sfx("swing_heavy" if last else "swing")
				slash(P.x, P.z, P.face, 0.8, 3.8, TAU * 0.95, col, 0.9, 0.22, 1.4)
				for e in EN.duplicate():
					if e.dead or hyp(e.x - P.x, e.z - P.z) > 3.8 + e.rad or not in_view(e): continue
					var dx: float = e.x - P.x
					var dz: float = e.z - P.z
					var d := maxf(hyp(dx, dz), 0.001)
					hit_e(e, G.ATK() * (1.3 if last else 0.75) * G.sk_mul("lianhua"), 9 if last else 2, dx / d, dz / d, last, {"col": col, "hs": 0.05 if last else 0.02, "sk": "lianhua"})
					if e.dead: continue
					if last:
						afflict(e, "stun", 1.2)
					elif L >= 10 and not major(e):
						e.x -= dx * 0.35
						e.z -= dz * 0.35
				if last:
					shake(0.5); shock(P.x, P.z, 4.0, col, 0.4)
			if C.t >= C.d:
				P.face = C.f0
		"pofeng":
			var col := 0xebbd66
			var tm: float = 1.0 + 0.07 * int(C.get("tap", 0))      # every tap of 攻 adds to it
			if C.n < C.nn and pr >= 0.08 + 0.6 * float(C.n) / C.nn:
				C.n += 1
				sfx("swing")
				var a: float = P.face + rand(-0.35, 0.35)
				slash(P.x, P.z, a, 0.5, 3.6, 0.3, col, 1.15, 0.1, 0)
				_cone_hit(3.6, 1.1, 0.42 * tm * G.sk_mul("pofeng"), 1.5, false, {"col": col, "hs": 0.02, "sk": "pofeng"})
			if not C.f and pr >= 0.82:
				C.f = true
				var cx: float = P.x + fx * 2.0
				var cz: float = P.z + fz * 2.0
				sfx("boom"); sfx("thump"); shake(0.8); punch(0.8); impact(0.5); buzz(50); hitstop(0.06)
				shock(cx, cz, 3.4, col, 0.45); crack(cx, cz, 2.6)
				burst(cx, 0.3, cz, 20, 0xc8a070, 8, {"life": 0.6, "gr": -8, "up": 6})
				_ring_hit(cx, cz, 3.0, 2.0 * tm * tm * G.sk_mul("pofeng"), 11, true, {"col": col, "hs": 0.1, "sk": "pofeng"})
				if L >= 10:
					proj({"x": P.x + fx, "z": P.z + fz, "dx": fx, "dz": fz, "sp": 18.0, "l": 0.5, "r": 1.6, "own": "p", "dmg": G.ATK() * 1.2 * G.sk_mul("pofeng"), "col": col, "sk": "pofeng", "y": 0.6, "vis": {"t": "sector", "r0": 1.0, "r1": 1.8, "ang": 1.4}})
		# ---- 唐门
		"xingyu":
			if C.get("s2") and pr < 0.36:
				# 二段: a leap back before the second fan
				P.x -= fx * 20 * dt
				P.z -= fz * 20 * dt
				player_ch.lift = sin(pr / 0.36 * PI) * 0.8
			if not C.f and pr >= 0.4:
				C.f = true
				if not C.get("s2"):
					P.st2 = {"k": "xingyu", "until": now + 1.8}
				sfx("thrust"); sfx("swing")
				var nd := 9 if L >= 5 else 7
				for i in nd:
					var a: float = P.face + (float(i) / (nd - 1) - 0.5) * 1.1
					var ax := sin(a)
					var az := cos(a)
					var o := {"x": P.x + ax * 0.6, "z": P.z + az * 0.6, "dx": ax, "dz": az, "sp": 24.0, "l": 0.42, "r": 0.6, "own": "p", "dmg": G.ATK() * 0.62 * G.sk_mul("xingyu"), "col": 0xb880ff, "sk": "xingyu", "vis": {"t": "needle"}}
					if L < 10:
						o.once = true
					proj(o)
		"jili":
			if not C.f and pr >= 0.45:
				C.f = true
				var R6 := 3.9 if L >= 5 else 3.2
				var cx: float = P.x + fx * 3.4
				var cz: float = P.z + fz * 3.4
				var col := 0x9e9eb3
				var mm: float = G.sk_mul("jili")
				sfx("thrust")
				shock(cx, cz, R6, col, 0.4)
				var hz := {"k": "haz", "x": cx, "z": cz, "r": R6, "col": D.col(0x8a7aa8), "l": 4.2}
				fx_lo.add(hz)
				var tok := {"live": true}
				P.st2 = {"k": "jili", "until": now + 4.2, "x": cx, "z": cz, "R": R6, "tok": tok, "hz": hz}
				for i in 7:
					later(0.15 + i * 0.6, func():
						if P.dead or not tok.live:
							return
						burst(cx + rand(-R6, R6) * 0.6, 0.2, cz + rand(-R6, R6) * 0.6, 8, col, 3, {"life": 0.35, "gr": -4, "up": 3})
						for e in EN.duplicate():
							if e.dead or (e.spar and fight == null) or hyp(e.x - cx, e.z - cz) > R6 + e.rad or blocked(cx, cz, e.x, e.z): continue
							hit_e(e, G.ATK() * 0.4 * mm, 0, 0, 0, false, {"col": col, "hs": 0.0, "sk": "jili"})
							if not e.dead:
								afflict(e, "chill", 2.0)
						if i == 6 and L >= 10:
							sfx("boom"); shock(cx, cz, R6 + 0.8, 0xffffff, 0.4)
							_ring_hit(cx, cz, R6 + 0.8, 1.6 * mm, 9, true, {"col": col, "hs": 0.05, "sk": "jili"}))
		# ---- 昆仑
		"hanfeng":
			if not C.f and pr >= 0.4:
				C.f = true
				var col := 0xb3e6ff
				sfx("swing_heavy"); shake(0.3)
				for da in ([-0.5, 0.5] if L >= 10 else [0.0]):
					slash(P.x, P.z, P.face + da, 0.6, 4.6, 2.6, col, 1.1, 0.28, 0)
				burst(P.x + fx * 2.2, 1.0, P.z + fz * 2.2, 24, col, 7, {"life": 0.6, "gr": 1, "dx": fx * 6, "dz": fz * 6})
				for e in _cone_hit(4.8, 1.37 if L < 10 else 1.67, 1.5 * G.sk_mul("hanfeng"), 6, false, {"col": col, "hs": 0.06, "sk": "hanfeng"}):
					if L >= 5:
						afflict(e, "chill", 4.0)
		"binghe":
			if not C.f and pr >= 0.5:
				C.f = true
				var n3 := (7 if L >= 5 else 5) + int(round((pw - 1.0) * 3.0))
				var col := 0xa8e0ff
				var ox: float = P.x
				var oz: float = P.z
				var mm: float = G.sk_mul("binghe")
				sfx("boom"); shake(0.6); punch(0.6); buzz(40)
				shock(ox, oz, 2.6, col, 0.4); crack(ox + fx, oz + fz, 1.6)
				for i in range(1, n3 + 1):
					later(i * 0.09, func():
						var x: float = ox + fx * (1.0 + i * 1.6)
						var z: float = oz + fz * (1.0 + i * 1.6)
						if blocked(ox, oz, x, z): return
						shock(x, z, 1.9, col, 0.35)
						fx_hi.add({"k": "spike", "x": x, "z": z, "h": rand(1.6, 2.4), "col": D.col(0xd8f4ff), "l": 0.7})
						burst(x, 0.4, z, 12, col, 6, {"life": 0.5, "gr": -6, "up": 5})
						sfx("hit"); shake(0.2)
						for e in EN.duplicate():
							if e.dead or hyp(e.x - x, e.z - z) > (1.9 if L < 10 else 2.6) + e.rad or blocked(x, z, e.x, e.z): continue
							hit_e(e, G.ATK() * 0.9 * mm, 2, fx, fz, i == n3, {"col": col, "hs": 0.02, "sk": "binghe"})
							if not e.dead:
								afflict(e, "freeze", 1.6))
		# ---- 门派争锋: the third art of the nine sects that had two
		"xiewei":
			var col := 0xff4a6a
			if C.t < 0.22:
				P.x += fx * 20.5 * dt
				P.z += fz * 20.5 * dt
				P.ghT -= dt
				if P.ghT <= 0:
					P.ghT = 0.04; ghost(col)
			elif not C.f:
				C.f = true
				var mm: float = G.sk_mul("xiewei") * _lv_mul(L)
				sfx("thrust"); shake(0.35); hitstop(0.05)
				slash(P.x, P.z, P.face, 0.5, 3.6, 0.5, col, 1.1, 0.16, 0)
				burst(P.x + fx * 2, 1.1, P.z + fz * 2, 18, 0x8aff4a, 8, {"life": 0.4, "gr": 0, "dx": fx * 9, "dz": fz * 9})
				var dps: float = G.ATK() * 0.45 * G.sk_mul("xiewei")
				_line_hit(P.x, P.z, P.face, 3.6, 0.8, 2.0 * mm, 5, {"col": col, "hs": 0.06, "sk": "xiewei"}, func(e):
					poison_e(e, dps, 4)
					afflict(e, "stun", 0.6))
		"duanlang":
			if not C.f and pr >= 0.45:
				C.f = true
				var col := 0x8ad8ff
				sfx("swing_heavy"); sfx("boom"); shake(0.5); punch(0.6)
				slash(P.x, P.z, P.face, 0.6, 4.2, 2.4, col, 1.0, 0.26, 0)
				burst(P.x + fx * 1.5, 0.6, P.z + fz * 1.5, 30, col, 9, {"life": 0.5, "gr": 0, "dx": fx * 12, "dz": fz * 12})
				proj({"x": P.x + fx, "z": P.z + fz, "dx": fx, "dz": fz, "sp": 16.0, "l": 11.0 / 16.0, "r": 1.6, "own": "p", "kb": 16, "hv": true,
					"dmg": G.ATK() * 2.4 * G.sk_mul("duanlang") * _lv_mul(L), "col": col, "sk": "duanlang", "y": 0.7,
					"vis": {"t": "sector", "r0": 1.2, "r1": 2.4, "ang": 2.0}})
		"hengsao":
			if not C.f and pr >= 0.4:
				C.f = true
				var col := 0xe8f0ff
				sfx("swing_heavy"); shake(0.45); punch(0.5); hitstop(0.05)
				slash(P.x, P.z, P.face, 0.8, 4.6, PI, col, 1.1, 0.26, 1.2)
				burst(P.x + fx * 2.2, 1.0, P.z + fz * 2.2, 26, col, 9, {"life": 0.45, "gr": 0, "dx": fx * 8, "dz": fz * 8})
				for e in _cone_hit(4.6, PI * 0.5, 2.2 * G.sk_mul("hengsao") * _lv_mul(L), 12, true, {"col": col, "hs": 0.06, "sk": "hengsao"}):
					afflict(e, "chill", 2.0)
		"yunxia":
			if not C.f and pr >= 0.5:
				C.f = true
				var col := 0xffc8e0
				var zx: float = P.x
				var zz: float = P.z
				var mm: float = 0.35 * G.sk_mul("yunxia") * _lv_mul(L)
				sfx("bell"); flash(0.1)
				shock_base(zx, zz, 3.6, col, 0.6); shock_base(zx, zz, 2.0, 0xffffff, 0.3)
				fx_lo.add({"k": "haz", "x": zx, "z": zz, "r": 3.6, "col": D.col(col), "l": 4.0})
				_aid("yunxia", L, 1.0, col)
				for i in 8:
					later(0.5 * (i + 1), func():
						if P.dead:
							return
						shock_base(zx, zz, 3.6, col, 0.3)
						burst(zx + rand(-2.5, 2.5), 0.3, zz + rand(-2.5, 2.5), 6, col, 3, {"life": 0.6, "gr": 2, "up": 3})
						if hyp(P.x - zx, P.z - zz) < 3.6:
							_heal_in(maxi(1, int(round(G.S.mhp * 0.03))))
						_ring_hit(zx, zz, 3.6, mm, 0, false, {"col": col, "hs": 0.0, "sk": "yunxia"}))
		"dubao":
			if not C.f and C.t >= 0.35:
				C.f = true
				var col := 0x9aff5a
				var mm: float = G.sk_mul("dubao") * _lv_mul(L)
				sfx("boom"); shake(0.6); punch(0.6); flash(0.15)
				shock(P.x, P.z, 4.2, col, 0.45); shock(P.x, P.z, 2.2, 0xffffff, 0.3)
				burst(P.x, 0.8, P.z, 46, col, 10, {"life": 0.6, "gr": 1})
				for e in EN.duplicate():
					if e.dead:
						continue
					var dx: float = e.x - P.x
					var dz: float = e.z - P.z
					var d := hyp(dx, dz)
					if d > 4.2 + e.rad or blocked(P.x, P.z, e.x, e.z):
						continue
					var sick: bool = e.fx.has("poison") or float(e.get("pzn", 0.0)) > now
					hit_e(e, G.ATK() * (3.0 if sick else 1.8) * mm, 9, dx / maxf(d, 0.001), dz / maxf(d, 0.001), sick, {"col": col, "hs": 0.06, "sk": "dubao"})
					if sick and not e.dead:
						num(e.x, 2.7 * sc_of(e), e.z, "毒发", "t")
						afflict(e, "stun", 0.8)
		"chuanlin":
			pass                      # done in one step as the art begins
		"zuibu":
			var col := 0xe0b860
			var seg := 0.35
			var st: float = C.t - float(C.n) * seg
			if C.n < 3:
				if st < 0.2:
					P.x += fx * 11 * dt
					P.z += fz * 11 * dt
					player_ch.lift = sin(st / 0.2 * PI) * 0.7
				elif st >= 0.22:
					player_ch.lift = 0.0
					C.n += 1
					var last: bool = C.n == 3
					var mm: float = (1.5 if last else 0.9) * G.sk_mul("zuibu") * _lv_mul(L)
					sfx("boom" if last else "thump"); shake(0.6 if last else 0.3)
					shock(P.x, P.z, 2.4, col, 0.35); crack(P.x, P.z, 1.8 if last else 1.2)
					burst(P.x, 0.3, P.z, 16, 0xc8a070, 7, {"life": 0.5, "gr": -8, "up": 5})
					for e in EN.duplicate():
						if e.dead:
							continue
						var dx: float = e.x - P.x
						var dz: float = e.z - P.z
						var d := hyp(dx, dz)
						if d > 2.4 + e.rad or blocked(P.x, P.z, e.x, e.z):
							continue
						hit_e(e, G.ATK() * mm, 10 if last else 3, dx / maxf(d, 0.001), dz / maxf(d, 0.001), last, {"col": col, "hs": 0.06 if last else 0.02, "sk": "zuibu"})
						if last and not e.dead:
							afflict(e, "stun", 0.8)
		# ---- 神箭山庄
		"lianzhu":
			# the arrows can be walked across the field while they go
			if locked != null and not locked.dead and in_view(locked):
				P.face = atan2(locked.x - P.x, locked.z - P.z)
			else:
				P.face = bow_aim(14.0)
			var nn4: int = C.nn
			while int(C.n) < nn4 and C.t >= 0.18 + int(C.n) * 0.12:
				C.n = int(C.n) + 1
				var o4 := {"reach": 14.0, "col": 0xd6ea70, "sk": "lianzhu"}
				if int(C.n) == nn4 and L >= 10:
					o4.merge({"pierce": true, "kb": 12.0})       # the last one goes through, and throws them back
				arrow(P.face, 0.55 * G.sk_mul("lianzhu"), o4)
				sfx("bow_heavy" if o4.has("pierce") else "bow")
				burst(P.x + sin(P.face) * 1.1, 1.25, P.z + cos(P.face) * 1.1, 4, 0xd6ea70, 5, {"life": 0.2, "gr": 0, "dx": sin(P.face) * 12, "dz": cos(P.face) * 12})
				if Coop.on:
					Coop.I.shot([P.face], 14.0, o4.has("pierce"))
		"chuanyun":
			if pr < 0.3 and randf() < 0.7:
				var a5 := rand(0, TAU)
				burst(P.x + cos(a5) * 2.0, rand(0.6, 1.8), P.z + sin(a5) * 2.0, 1, 0xbff0ff, 2, {"life": 0.3, "gr": 0, "dx": -cos(a5) * 7, "dz": -sin(a5) * 7})
			if not C.f and pr >= 0.3:
				C.f = true
				var col := 0xbff0ff
				var ln := 22.0 * wid
				var f5: float = P.face
				var ox: float = P.x
				var oz: float = P.z
				var mm5: float = 2.4 * G.sk_mul("chuanyun") * pwr
				var o5 := {"col": col, "hs": 0.07, "sk": "chuanyun"}
				if L >= 10 and pw >= 1.99:
					o5.crit = true                 # a full draw never misses the heart
				sfx("bow_heavy"); sfx("thrust"); shake(0.5); punch(0.6); impact(0.35); flash(0.1); buzz(30)
				fx_hi.add({"k": "beam", "x": ox, "z": oz, "face": f5, "len": ln, "w": 0.45, "col": D.col(col), "l": 0.28})
				PROJ.append({"x": ox + fx, "z": oz + fz, "dx": fx, "dz": fz, "sp": 80.0, "l": (ln - 1.0) / 80.0, "r": 0.0, "own": "v",
					"col": col, "colc": D.col(col), "y": 1.2, "hit": {}, "vis": {"t": "shaft", "big": true}})
				for i in range(1, 9):
					var d5 := i * ln / 8.0
					burst(ox + fx * d5, 1.15, oz + fz * d5, 5, col, 4, {"life": 0.35, "gr": 0, "dx": fx * 6, "dz": fz * 6})
				_line_hit(ox, oz, f5, ln, 0.5, mm5, 14, o5)        # 破甲 comes with the art (FX_ARTS)
				P.x -= fx * 0.35
				P.z -= fz * 0.35
				if Coop.on:
					Coop.I.shot([f5], ln, true)
				if L >= 5:
					# the line it cut stays in the air a moment, and cuts again
					fx_lo.add({"k": "haz", "x": ox + fx * ln * 0.5, "z": oz + fz * ln * 0.5, "r": 0.01, "col": D.col(col), "l": 0.4})
					later(0.14, func(): fx_hi.add({"k": "beam", "x": ox, "z": oz, "face": f5, "len": ln, "w": 0.22, "col": D.col(col), "l": 0.3}))
					later(0.4, func():
						if P.dead:
							return
						fx_hi.add({"k": "beam", "x": ox, "z": oz, "face": f5, "len": ln, "w": 0.35, "col": D.col(col), "l": 0.2})
						_line_hit(ox, oz, f5, ln, 0.5, mm5 * 0.4, 2, {"col": col, "hs": 0.03, "sk": "chuanyun"}))
		"jianyu":
			if not C.f and pr >= 0.4:
				C.f = true
				var col := 0xe8f0a0
				var cx: float = C.cx
				var cz: float = C.cz
				var mm6: float = 0.5 * G.sk_mul("jianyu") * _lv_mul(L)
				var slowed := {}
				sfx("bow_heavy")
				fx_hi.add({"k": "arise", "x": P.x, "z": P.z, "lean": signf(cx - P.x) * minf(1.0, absf(cx - P.x) / 8.0), "col": D.col(col), "l": 0.3})
				if Coop.on:
					Coop.I.rain(cx, cz, 3.4)
				for i in 6:
					later(0.3 + i * 0.25, func():
						if P.dead:
							return
						for j in 10:
							var a6 := rand(0, TAU)
							var r6 := 3.3 * sqrt(randf())
							fx_hi.add({"k": "afall", "x": cx + cos(a6) * r6, "z": cz + sin(a6) * r6, "col": D.col(col), "l": 0.7, "dl": rand(0.0, 0.14), "lean": rand(0.05, 0.2)})
						later(0.16, func():
							if P.dead:
								return
							sfx("thrust")
							burst(cx, 0.2, cz, 8, 0xb8a890, 4, {"life": 0.35, "gr": -4, "up": 3, "flat": true})
							for e in EN.duplicate():
								if e.dead or (e.spar and fight == null) or hyp(e.x - cx, e.z - cz) > 3.4 + e.rad or blocked(cx, cz, e.x, e.z):
									continue
								hit_e(e, G.ATK() * mm6, 0, 0, 0, false, {"col": col, "hs": 0.0, "sk": "jianyu"})
								# 迟缓 for a second and a half after every volley, without the cold building into ice
								if not e.dead and now - float(slowed.get(e.id, -9.0)) >= 1.2:
									slowed[e.id] = now
									afflict(e, "chill", 1.5)))
		"huixuan":
			if not C.f and pr >= 0.4:
				C.f = true
				var col := 0xb890ff
				sfx("thrust"); sfx("swing")
				proj({"x": P.x + fx * 0.8, "z": P.z + fz * 0.8, "dx": fx, "dz": fz, "sp": 20.0, "l": 9.0 / 20.0, "r": 0.9, "own": "p", "kb": 2, "ret": true,
					"dmg": G.ATK() * 1.3 * G.sk_mul("huixuan") * _lv_mul(L), "col": col, "sk": "huixuan", "y": 1.1,
					"vis": {"t": "sector", "r0": 0.2, "r1": 1.0, "ang": 5.6}})
		"binglao":
			if not C.f and C.t >= 0.7:
				C.f = true
				var col := 0xa8e0ff
				var cx: float = C.cx
				var cz: float = C.cz
				sfx("boom"); shake(0.6); punch(0.6); buzz(40)
				shock(cx, cz, 3.0, col, 0.45); crack(cx, cz, 2.2)
				for i in 7:
					var a := i * TAU / 6.0
					var rr := 0.0 if i == 6 else 1.9
					fx_hi.add({"k": "spike", "x": cx + cos(a) * rr, "z": cz + sin(a) * rr, "h": rand(1.8, 2.6), "col": D.col(0xd8f4ff), "l": 1.0})
				burst(cx, 0.4, cz, 30, col, 8, {"life": 0.6, "gr": -6, "up": 6})
				for e in EN.duplicate():
					if e.dead:
						continue
					var dx: float = e.x - cx
					var dz: float = e.z - cz
					var d := hyp(dx, dz)
					if d > 3.0 + e.rad or blocked(P.x, P.z, e.x, e.z):
						continue
					hit_e(e, G.ATK() * 2.0 * G.sk_mul("binglao") * _lv_mul(L), 2, dx / maxf(d, 0.001), dz / maxf(d, 0.001), true, {"col": col, "hs": 0.05, "sk": "binglao"})
					if not e.dead:
						afflict(e, "stun", 1.0)
						later(1.0, func():
							if not e.dead:
								afflict(e, "chill", 2.0))
	if P.cast != null and C.t >= C.d:
		P.cast = null
		player_ch.lift = 0.0
		if P.bufA > 0:
			P.bufA = 0.0
			start_atk(0)

## the figure's pose for the current combo move
## Combo steps that play a move baked from the 3D game's clips (the spear strikes
## were captured from video); the rest keep their drawn poses, which read better
## flat on screen.
const CLIP_COMBO := {"talon": {0: "Melee_Hook", 1: "Punch_Jab", 2: "Melee_Knee", 3: "Melee_Uppercut", 4: "Melee_Combo"},
	"spear": {0: "Spear_Thrust_A", 1: "Spear_Thrust_B", 3: "Spear_Lunge"}, "staff": {0: "Spear_Thrust_A"}}
const THRUSTS := ["Spear_Thrust_A", "Spear_Thrust_B"]

func combo_pose(C: Dictionary, i: int) -> Dictionary:
	var cc: Dictionary = CLIP_COMBO.get(G.wc_cur(), {})
	if cc.has(i):
		var hits: Array = D.MOVES.get(C.mv, {}).get("hits", [0.4])
		return {"ty": "clip", "c": cc[i], "hp": float(hits[0]), "dir": 1.0}
	var fxk: String = C.get("fx", "")
	var mv: String = C.mv
	if fxk == "shot":
		return {"ty": "draw", "hp": float(D.MOVES.get(mv, {}).get("hits", [0.4])[0]), "dir": 1.0}
	var ty := "slash"
	var dir := 1.0 if i % 2 == 0 else -1.0
	if fxk == "thrust":
		ty = "thrust"
	elif fxk == "spin" or fxk == "whirl" or mv == "c2":
		ty = "spin"
	elif fxk == "slam" or mv == "c3" or C.get("hv", 0) and fxk == "":
		ty = "heavy"
	if C.has("sw"):
		dir = C.sw
	return {"ty": ty, "dir": dir, "left": D.MOVES.get(mv, {}).get("left", false)}

func upd_player(dt: float) -> void:
	if P.hold > 0:
		P.hold -= dt
		if not Coop.on:
			return
	_mark_tick(dt)
	if locked != null:
		if locked.dead or P.dead or hyp(locked.x - P.x, locked.z - P.z) > (19.0 if G.wc_cur() == "bow" else 15.0) or not in_view(locked):
			locked = null
		elif P.atk < 0 and not busy():
			P.face = atan2(locked.x - P.x, locked.z - P.z)
	var S: Dictionary = G.S
	if P.cast != null:
		FXK = (P.cast.L - 1) / 9.0
	elif P.dash != null:
		FXK = (G.slv("dash") - 1) / 9.0
	elif P.atk >= 0 or P.fin != null:
		FXK = (G.slv(G.wc_cur()) - 1) / 9.0
	else:
		FXK = 0.0
	P.inv = maxf(0, P.inv - dt)
	P.rcd -= dt
	P.bufD -= dt
	if S.hp >= S.mhp:
		P.mercy = true
	if P.shield > 0:
		P.shield -= dt
		P.bellT = maxf(0, P.bellT - dt)
	for k in P.cd:
		P.cd[k] -= dt
	S.qi = minf(S.mqi, S.qi + 6 * dt)
	P.wardT -= dt
	if P.wardT <= 0:
		P.ward = 0.0
	if P.st2 != null and now >= P.st2.until:
		P.st2 = null
	if P.multi != null and now >= P.multi.until:
		# the sweeps not used are lost, and the art rests from its first one
		P.cd["hanfeng"] = maxf(float(P.cd.get("hanfeng", 0.0)), float(P.multi.rest) - now)
		P.multi = null
	P.ct -= dt
	if P.ct <= 0:
		P.combo = 0
	_flow_tick(dt)
	var ch := player_ch
	ch.act = null
	ch.roll = 0.0
	ch.mv = 0.0
	if P.dead:
		P.dt += dt
		ch.dead = minf(1.0, P.dt * 4)
		_sync_p()
		return
	ch.dead = 0.0
	if P.exe != null:
		upd_exec(dt)
		return
	if Coop.pvp and Coop.I.pv.held(dt):
		P.x += P.kx * dt
		P.z += P.kz * dt
		P.kx *= exp(-dt * 8)
		P.kz *= exp(-dt * 8)
		collide(P, 0.5)
		_sync_p()
		return
	var m := move_vec()
	if P.buf:
		P.buf.t -= dt
		P.buf.tk -= dt
		if P.buf.tk <= 0:
			P.buf.tk = 0.5
			var k0 := FXK
			FXK = 0.0
			shock_base(P.x, P.z, 1.5, 0xffd860, 0.5, 0.06)
			burst(P.x, 0.2, P.z, 5, 0xffd860, 2, {"life": 0.7, "gr": 2, "up": 1.5, "sx": 0.5})
			FXK = k0
			if P.buf.heal:
				S.hp = minf(S.mhp, S.hp + S.mhp * 0.025)
		if P.buf.t <= 0:
			P.buf = null
	if P.regen:
		var h: float = minf(P.regen.t, dt) * P.regen.per
		S.hp = minf(S.mhp, S.hp + h)
		P.regen.t -= dt
		P.regT -= dt
		if P.regT <= 0:
			P.regT = 0.6
			num(P.x, 2.2, P.z, "+" + str(int(round(P.regen.per * 0.6))), "h")
			burst(P.x, 1, P.z, 6, 0x8affb0, 2, {"life": 0.6, "gr": 2, "up": 2})
		if P.regen.t <= 0:
			P.regen = null
	if IN.dodgeP or P.bufD > 0:
		if IN.dodgeP:
			P.bufD = Tactics.BUFFER
		IN.dodgeP = false
		if committed():
			P.bufD = maxf(P.bufD, 0.05)      # not lost: it comes the moment the blow allows
		elif P.rcd <= 0 and P.dash == null:
			P.bufD = 0.0
			P.sip = 0.0
			P.atk = -1
			P.cast = null
			P.charge = null
			ch.lift = 0.0
			var dx := sin(P.face)
			var dz := cos(P.face)
			if m[2] > 0.2:
				dx = m[0] / m[2]
				dz = m[1] / m[2]
			P.rdx = dx
			P.rdz = dz
			P.face = atan2(dx, dz)
			P.roll = 0.36
			P.inv = maxf(P.inv, 0.36)
			P.rcd = 0.55
			P.perf = false
			sfx("dodge")
			burst(P.x, 0.3, P.z, 8, 0xd8c8a8, 3, {"life": 0.4, "gr": 1, "flat": true})
	if P.charge != null:
		# 蓄力: gathering an art while its button stays down
		var Cg: Dictionary = P.charge
		Cg.t += dt
		Cg.tk -= dt
		IN.atkP = false
		IN.skP = -1
		var full: bool = Cg.t >= Arts.CHARGE_T
		if Cg.tk <= 0:
			Cg.tk = 0.22
			shock_base(P.x, P.z, 2.4 - 1.6 * clampf(Cg.t / Arts.CHARGE_T, 0.0, 1.0), 0xffd27a if full else 0xcfe6ff, 0.22)
			burst(P.x, 0.4, P.z, 4, 0xffe6a0, 2, {"life": 0.4, "gr": 2, "up": 2})
		if not sk_held(int(Cg.i)) or Cg.t >= Arts.CHARGE_T + 0.6:
			var pw: float = 1.0 + clampf((Cg.t - 0.18) / (Arts.CHARGE_T - 0.18), 0.0, 1.0)
			P.charge = null
			if pw >= 1.99:
				num(P.x, 2.9, P.z, "蓄满", "t")
			use_skill(int(Cg.i), pw)
	if IN.skP >= 0:
		use_skill(IN.skP)
		IN.skP = -1
	var CB := cur_combo()
	if P.bufA > 0 and not busy():
		P.bufA = 0.0
		if P.atk < 0:
			IN.atkP = true
	if IN.atkP or (IN.atkHeld and not busy() and (P.atk < 0 or P.atk >= CB.size() or P.at > CB[P.atk].h)):
		IN.atkP = false
		if talk_target != null and near == 0 and P.atk < 0:
			try_talk()
		else:
			press_atk()
	if P.dash != null:
		var Dd: Dictionary = P.dash
		Dd.t -= dt
		P.x += Dd.dx * 34 * dt
		P.z += Dd.dz * 34 * dt
		ch.act = {"ty": "thrust", "p": 0.5, "dir": 1}
		P.ghT -= dt
		if P.ghT <= 0:
			P.ghT = 0.028
			ghost(0x9fe8ff)
		burst(P.x, 1, P.z, 2, 0x9fe8ff, 1, {"life": 0.35, "gr": 0, "sx": 0.3})
		for e in EN.duplicate():
			if e.dead or Dd.hit.has(e.id) or not in_view(e):
				continue
			if hyp(e.x - P.x, e.z - P.z) < 1.7 + e.rad:
				Dd.hit[e.id] = true
				hit_e(e, G.ATK() * 1.3 * G.sk_mul("dash"), 7, Dd.dx, Dd.dz, false, {"col": 0x9fe8ff, "hs": 0.04, "sk": "dash"})
		if Dd.t <= 0:
			P.dash = null
			slash(P.x, P.z, P.face, 1.0, 1.9, 2.2, 0x9fe8ff, 1, 0.15, 0)
			if Dd.L >= 5:
				shock(P.x, P.z, 2.6, 0x9fe8ff, 0.3)
				_ring_hit(P.x, P.z, 2.2, 0.9 * G.sk_mul("dash"), 8, false, {"col": 0x9fe8ff, "hs": 0.04, "sk": "dash"})
	elif P.roll > 0:
		P.roll -= dt
		var pr: float = 1.0 - P.roll / 0.36
		var sp := 16.0 * (1.0 - pr * 0.65)
		P.x += P.rdx * sp * dt
		P.z += P.rdz * sp * dt
		ch.roll = clampf(pr, 0, 1)
	elif P.sip > 0:
		P.sip -= dt
		ch.act = {"ty": "cast", "p": 1.0 - P.sip / Tactics.SIP, "dir": 1}
		if P.sip <= 0:
			_drink()
	elif P.charge != null:
		if P.charge.k == "chuanyun":
			# the bow bends further the longer the art is held
			ch.act = {"ty": "draw", "p": 0.5 * clampf(0.3 + 0.69 * float(P.charge.t) / Arts.CHARGE_T, 0.0, 0.99), "hp": 0.5, "dir": 1.0}
		else:
			ch.act = art_pose(P.charge.k, 0.08 + 0.04 * sin(now * 14.0), {})
	elif P.cast != null:
		var k: String = P.cast.k
		ch.act = art_pose(k, clampf(P.cast.t / P.cast.d, 0, 1), P.cast)
		upd_cast(dt, m)
	elif P.atk >= 0:
		if P.atk >= CB.size():
			P.atk = 0
		var C: Dictionary = CB[P.atk]
		var Mv: Dictionary = D.MOVES[C.mv]
		P.at += dt
		var t: float = minf(1.0, P.at / C.d)
		var pose := combo_pose(C, P.atk)
		pose.p = t
		ch.act = pose
		if t >= Mv.mv[0] and t <= Mv.mv[1]:
			P.x += sin(P.face) * Mv.mv[2] * dt
			P.z += cos(P.face) * Mv.mv[2] * dt
		if Mv.get("heavy") and C.get("fx") != "shot" and t >= Mv.tr[0] and t < 0.5:      # an archer stands still: the afterimages would only pile on top of him
			P.ghT -= dt
			if P.ghT <= 0:
				P.ghT = 0.04
				ghost(0xffe2a0)
		var wc := G.wc_cur()
		while P.ahit < Mv.hits.size() and t >= Mv.hits[P.ahit]:
			var hi: int = P.ahit
			P.ahit += 1
			if C.get("fx") == "shot":
				bow_shot(C)
				continue
			if C.get("fx") == "thrust":
				sfx("thrust")
			elif wc == "glaive" or wc == "staff" or C.get("hv"):
				sfx("swing_heavy")
			else:
				sfx("swing")
			strike_fx(C, Mv, hi)
			do_melee(C)
		if P.atk >= 0 and P.at >= C.d:
			P.lastI = P.atk
			P.lastT = now
			if P.aq and P.atk < CB.size() - 1:
				start_atk(P.atk + 1)
			else:
				P.atk = -1
				P.gw = 1.0
	elif m[2] > 0.05:
		if locked == null:
			P.face += ang_d(P.face, atan2(m[0], m[1])) * (1.0 - exp(-dt * 18))
		var wsp := 6.6 * travel_k() * (0.5 if float(P.get("slowT", 0.0)) > 0 else 1.0) * (Coop.I.pv.speed_k() if Coop.pvp else 1.0)
		P.x += m[0] * wsp * dt
		P.z += m[1] * wsp * dt
		ch.mv = m[2] * (1.0 + (travel_k() - 1.0) * 0.6)     # the legs keep up with the pace
		P.mvN = 1
		P.stepT -= dt * travel_k()
		if P.stepT <= 0:
			P.stepT = 0.28
			burst(P.x, 0.2, P.z, 1, 0xd8c8a8, 1, {"life": 0.3, "gr": 1})
	if P.fin != null:
		P.fin.t += dt
		if P.fin.t > 0.05 and not P.fin.d:
			var wc := G.wc_cur()
			var col = D.WC[wc].col
			slash(P.x, P.z, P.face, 1, 3.4, TAU, col, 1.0, 0.22, 1.5)
			shock(P.x, P.z, 3.6, col, 0.3)
			_ring_hit(P.x, P.z, 3.4, 1.0 * G.sk_mul(wc), 10, false, {"col": col, "hs": 0.04, "sk": wc})
			sfx("swing_heavy")
			P.fin = null
	P.mvN = 0
	P.bufA -= dt
	P.x += P.kx * dt
	P.z += P.kz * dt
	var kd := exp(-dt * 8)
	P.kx *= kd
	P.kz *= kd
	collide(P, 0.5)
	_sync_p()
	ch.visible = not (P.inv > 0 and P.roll <= 0 and P.dash == null and P.cast == null and int(floor(now * 20)) % 2 == 0)

func _sync_p() -> void:
	player_ch.position = Vector2(P.x * U, P.z * U)
	player_ch.face = P.face

func collide(o: Dictionary, rad: float) -> void:
	for c in COL:
		if c.get("b"):
			var nx := clampf(o.x, c.x - c.hw, c.x + c.hw)
			var nz := clampf(o.z, c.z - c.hd, c.z + c.hd)
			var dx: float = o.x - nx
			var dz: float = o.z - nz
			var d2 := dx * dx + dz * dz
			if d2 < rad * rad:
				if d2 > 1e-6:
					var d := sqrt(d2)
					o.x = nx + dx / d * rad
					o.z = nz + dz / d * rad
				else:
					var px: float = c.hw - absf(o.x - c.x)
					var pz: float = c.hd - absf(o.z - c.z)
					if px < pz:
						o.x = c.x + (signf(o.x - c.x) if o.x != c.x else 1.0) * (c.hw + rad)
					else:
						o.z = c.z + (signf(o.z - c.z) if o.z != c.z else 1.0) * (c.hd + rad)
		else:
			var dx: float = o.x - c.x
			var dz: float = o.z - c.z
			var r: float = c.r + rad
			var d2 := dx * dx + dz * dz
			if d2 < r * r:
				var d := maxf(sqrt(d2), 0.01)
				o.x = c.x + dx / d * r
				o.z = c.z + dz / d * r
	var dd := hyp(o.x, o.z)
	if dd > AR - rad:
		o.x *= (AR - rad) / dd
		o.z *= (AR - rad) / dd

# ---- enemies ---------------------------------------------------------------------------
func spawn_enemy(k: String, x: float, z: float, o := {}) -> Dictionary:
	var d: Dictionary = (Pvp.ED[k] if Pvp.ED.has(k) else D.ED[k]).duplicate(true)
	var look: Dictionary = o.get("look", D.LOOK.get(k, {}))
	if o.get("elite"):
		d.n = "精英·" + str(o.get("name", d.n))
		d.hp = int(round(d.hp * 3))
		d.xp = d.xp * 3
		d.scale = float(look.get("scale", d.get("scale", 1.0))) * 1.22
		d.armor = 1
		d.poise = d.get("poise", 30) + 35
		if o.has("kit"):
			d.atks = o.kit
		for a in d.atks:
			if a.has("d"):
				a.d = int(round(a.d * 1.3))
	# 难度 (the story only): 气血, damage and wind-up here; the rest between attacks in upd_enemy.
	var df: Array = diff_of(o)
	if df[0] != 1.0:
		d.hp = maxi(1, int(round(d.hp * float(df[0]))))
	for a in d.atks:
		if a.has("d") and df[1] != 1.0:
			a.d = maxi(1, int(round(a.d * float(df[1]))))
		if a.has("w") and df[2] != 1.0:
			a.w = float(a.w) * float(df[2])
	# 再入江湖 makes every foe of the journey stronger, and worth more.
	if G.ng() > 0 and not (Coop.on or G.truthy(o.get("spar")) or o.has("uk")):
		var again: Vector3 = G.ng_mul()
		d.hp = int(round(d.hp * again.x))
		d.xp = int(round(d.xp * again.z))
		for a in d.atks:
			if a.has("d"):
				a.d = int(round(a.d * again.y))
	# A story boss is never so weak that an outgrown hero walks over it.
	if G.truthy(d.get("boss", 0)) and not (Coop.on or G.truthy(o.get("spar")) or o.has("uk") or o.has("hp_mul")):
		var up := match_hero(D.ED[k])
		d.hp = int(round(d.hp * up.x))
		for a in d.atks:
			if a.has("d"):
				a.d = int(round(a.d * up.y))
	# Training-cave enemies: stronger than their kind outside, and growing with the hero.
	if o.has("hp_mul"):
		d.hp = int(round(d.hp * float(o.hp_mul)))
		d.xp = int(round(d.xp * float(o.get("xp_mul", 1.0))))
		for a in d.atks:
			if a.has("d"):
				a.d = int(round(a.d * float(o.get("dmg_mul", 1.0))))
	var ch := Node2D.new()
	ch.set_script(Pvp.Struct if d.has("struct") else Chara)
	ents.add_child(ch)
	if d.has("struct"):
		ch.setup(str(d.struct), int(o.get("tm", 0)))
	elif d.get("scorp"):
		ch.setup({"col": 0x9a2e2e}, true, float(o.get("scale", 1.0)))
	else:
		var lk := look.duplicate()
		if o.get("elite"):
			lk.scale = d.scale
		elif not lk.has("scale"):
			lk.scale = d.get("scale", 1.0)
		if o.get("minor"):
			lk.scale = float(lk.scale) * 0.92
		ch.setup(lk)
	eid += 1
	var e := {"id": eid, "k": k, "d": d, "ch": ch, "x": x, "z": z, "kx": 0.0, "kz": 0.0, "face": atan2(P.x - x, P.z - z), "hp": d.hp, "mhp": d.hp,
		"st": "chase", "t": 0.0, "tw": 1.0, "cd": rand(0.6, 1.4), "flash": 0.0, "stun": 0.0, "poise": 0.0, "rad": 0.55 * float(d.get("scale", 1.0)),
		"spar": o.get("spar", false) == true or G.truthy(o.get("spar")), "born": 0.35, "a": null, "dash": null, "dead": false, "dt": 0.0,
		"elite": o.get("elite", false), "pages": float(o.get("pages", -1.0)), "fx": {}, "immune": 0.0, "hk": null, "sumCd": 0.0, "tx": 0.0, "tz": 0.0, "extra": null, "flz": 1, "hpshow": false}
	# Foes take a real fight to bring down; the 气绝 bar is what opens them to a finisher.
	var isb: bool = G.truthy(d.get("boss", 0))
	var mv: Array = MVP[G.diff()]
	e.mvp = (isb or str(o.get("chief", "")) != "") and not e.spar
	e.long = e.mvp and isb and not (Coop.on or o.has("hp_mul"))     # an MVP: a story boss, minutes in the beating
	e.intensity = G.diff() if e.mvp and not Coop.on and not o.has("uk") and (e.long or str(o.get("chief", "")) != "") else 0
	e.last_pattern = ""
	e.opened_stage = 0
	e.strung = 0                    # blows strung on to the last one
	e.farT = 0.0                    # how long it has been kept at a distance
	e.hp = int(round(d.hp * (float(LONG_HP[G.diff()] if e.long else mv[0] if str(o.get("chief", "")) != "" else SET_HP[G.diff()]) if e.mvp else HP_BOSS if isb else HP_MOB)))
	if e.mvp:
		for a in d.atks:
			if a.has("d"):
				a.d = int(round(a.d * float(mv[1]) * float(Tactics.DAMAGE[e.intensity])))
			if a.has("w"):
				a.w = maxf(float(a.w) * float(mv[2]), Tactics.LEAST_WIND)
			if a.ty == "slam" and str(Tactics.LESSON.get(o.get("chief", ""), "")) == "ring":
				a.then = Tactics.ring_after(a)
		if str(o.get("chief", "")) == "":
			Tactics.fill(d.atks)
	e.hold = 0.0                    # a blow has just met: it stands still for that long
	e.ult = false                   # 绝招 under way: nothing stops it
	e.hadUlt = false
	e.glint = 0                     # the glint before the blow: 1 heard, 2 seen
	e.waitT = 0.0                   # standing back while those it called fight
	e.adds = []
	e.hurtN = 0                     # 0 whole, 1 cracked, 2 failing
	e.hurtT = 0.0
	if o.has("mhp"):
		e.hp = int(o.mhp)
	e.mhp = e.hp
	e.sg = 0.0
	e.grit = maxf(float(d.get("poise", 30)), e.mhp * (LONG_GRIT if e.long else GRIT)) if e.mvp else float(d.get("poise", 30))
	e.guard = 0.0                   # 霸体: seconds in which it cannot be broken again
	e.sgm = e.mhp * (LONG_SG if e.long else 0.2 if e.mvp else 0.22 if isb else (0.45 if e.elite else 0.6))
	e.sgT = 0.0
	e.daze = 0.0
	e.wallcd = 0.0
	e.flank = 1.0 if eid % 2 else -1.0
	e.circle = 0.0
	e.retreated = false
	e.retreat = 0.0
	e.stage = 1          # bosses: 1, then 2 at 60% health and 3 at 30%
	e.spk = float(mv[3]) if e.mvp else 1.0          # speed and attack-pace factors (stages, traits)
	e.cdk = float(mv[4]) if e.mvp else 1.0
	e.iv = 0.0
	e.spCd = 0.0
	e.echo = 0.0
	e.volley = null
	e.trait = ""
	e.chief = str(o.get("chief", ""))      # a map's 头目: the map he belongs to (wilds.gd)
	e.nid = int(o.get("nid", 0))   # 同道共战: the enemy's number in every game
	e.remote = e.nid != 0           # a copy of the host's enemy
	e.tg = -1                       # the player it is after
	e.dmm = float(o.get("dmg_mul", 1.0))
	e.dfk = float(df[3])            # 难度: how long it rests between attacks
	if e.elite:
		_elite_trait(e, str(o.get("trait", "")))
	if not d.get("boss"):
		ch.hpc = D.col(0x7fd0ff if e.spar else (0xffc040 if e.elite else 0xe04a3a))
	if e.elite:
		e.hpshow = true
		var tc = TRAIT[e.trait][1]
		ch.aura = D.col(tc)
		burst(x, 1.2, z, 30, tc, 6, {"life": 0.8, "gr": 0})
		shock(x, z, 2.6, tc, 0.5)
		toast("「" + d.n + "」现身 · " + TRAIT[e.trait][2], 4)
	if o.has("uk"):
		# 门派争锋: a lane unit, tower or hero of one side
		e.uk = str(o.uk)
		e.tm = int(o.get("tm", -1))
		e.pvo = o.get("pv", {})
		e.merge(e.pvo)
		e.ally = Coop.pvp and e.tm >= 0 and e.tm == Coop.I.pv.team
		e.hpshow = true
		if not d.has("struct"):
			ch.hpc = Color(0.42, 0.78, 1.0) if e.ally else Color(0.92, 0.3, 0.24)
	if not o.get("quiet", false):
		burst(x, 1, z, 14, 0xaee6ff if e.spar else 0xb48cff, 4, {"life": 0.5, "gr": 2})
	if not e.get("ally", false):
		EN.append(e)
	if not is_same(ALL, EN):
		ALL.append(e)
	_sync_e(e)
	if Coop.on:
		Coop.I.spawned(e)
	return e

## the hero an enemy is after: P, or in 同道共战 perhaps another player's
func foe_of(e: Dictionary) -> Dictionary:
	if Coop.on:
		return Coop.I.target_of(e)
	return P

## a copy of the host's enemy walks where the host's one is
func _follow(e: Dictionary, dt: float) -> void:
	if e.get("nx") == null:
		return
	var dx: float = e.nx - e.x
	var dz: float = e.nz - e.z
	var d := hyp(dx, dz)
	if d > 5.0:
		e.x = e.nx
		e.z = e.nz
	elif d > 0.05:
		var step := minf(d, maxf(float(e.d.sp) * e.spk, d * 6.0) * dt)
		e.x += dx / d * step
		e.z += dz / d * step
		e.ch.mv = minf(1.0, step / maxf(dt, 0.001) / 4.0)
	e.face = turn(e.face, float(e.get("nface", e.face)), dt * 8.0)

## an enemy starts winding up attack a, facing want, aimed at (tx, tz)
func begin_wind(e: Dictionary, a: Dictionary, want: float, tx: float, tz: float, extra, chained := false) -> void:
	var ch: Node2D = e.ch
	var boss: bool = G.truthy(e.d.get("boss", 0))
	clear_tele(e)
	e.a = a
	e.st = "wind"
	e.t = a.w
	e.tw = a.w
	e.glint = 0
	if e.intensity > 0:
		e.last_pattern = Tactics.pattern(a)
		if e.last_pattern == Tactics.opener(e.stage, BOSS_SPIRIT.has(e.k)):
			e.opened_stage = e.stage
	if not chained:
		e.clp = THRUSTS[randi() % 2] if str(ch.o.get("wep", "")) in ["spear", "staff"] else ""
	if a.ty == "spirit":
		# the beast rises as the warning shows, and lands as it ends
		fx_sp.add({"k": "spirit", "kind": a.kind, "x": e.x, "z": e.z, "face": want, "tx": tx, "tz": tz, "col": D.col(AO[a.sect][2]), "l": a.w / 0.55})
	if a.ty == "blast" or a.get("sh") == "spot":
		e.tx = tx
		e.tz = tz
		e.extra = extra if extra != null else []
	e.face = want
	if a.ty in ["nova", "wave"]:
		e.volley = Volley.new(a)
		e.volley.aim(self, e)
	tele(e, a)
	if e.extra and (a.ty == "blast" or a.get("sh") == "spot"):
		var ox: float = e.tx
		var oz: float = e.tz
		for p in e.extra:
			e.tx = p[0]
			e.tz = p[1]
			tele(e, a)
		e.tx = ox
		e.tz = oz
	if major(e):
		sfx(Tactics.CUE.get(Tactics.pattern(a), "warn"))
	if a.has("late"):
		teach("t_late", Tactics.LATE_TIP)
	elif a.ty == "ring":
		teach("t_ring", Tactics.RING_TIP)
	if Coop.on:
		Coop.I.wound(e, a, want)

func _sync_e(e: Dictionary) -> void:
	var ch: Node2D = e.ch
	ch.position = Vector2(e.x * U, e.z * U)
	ch.face = e.face
	ch.flash = 0.85 if e.flash > 0 else 0.0
	if not e.d.get("boss") and e.hpshow and not e.dead:
		ch.hp = maxf(0, e.hp / float(e.mhp))
	else:
		ch.hp = -1.0
	ch.stun = e.stun
	ch.fx = e.fx
	ch.sg = (e.sg / e.sgm) if (e.sgm > 0 and not e.dead and e.hpshow) else 0.0
	ch.daze = e.daze > 0 and not e.dead
	ch.mark = int(e.get("mark", 0))

func tele(e: Dictionary, a: Dictionary) -> void:
	TELE.append({"e": e, "a": a, "x": e.x, "z": e.z, "tx": e.tx, "tz": e.tz})

func clear_tele(e: Dictionary) -> void:
	e.echo = 0.0
	e.volley = null
	for i in range(TELE.size() - 1, -1, -1):
		if TELE[i].e.id == e.id:
			TELE.remove_at(i)

func pick_atk(e: Dictionary, d: float):
	var as_: Array = e.d.atks.filter(func(a):
		match a.ty:
			"arc": return d < a.r + 0.6
			"slam": return d < a.r * 0.9
			"charge": return d > 2.5 and d < a.get("len", 8) + 1
			"wave": return d > 3 and d < 16
			"blast": return d < 14
			"spirit": return e.spCd <= 0 and Tactics.spirit_in_range(a, d)
			"nova": return d < 9 and e.spCd <= 0
			"summon": return EN.filter(func(x): return not x.dead).size() < 5 and e.hp < e.mhp * 0.65 and not (e.sumCd > 0)
		return false)
	if as_.is_empty():
		return null
	if e.intensity > 0:
		var first := Tactics.opener(e.stage, BOSS_SPIRIT.has(e.k)) if e.opened_stage != e.stage else ""
		return Tactics.choose(as_, first, e.last_pattern, d > 6.0, d)
	return as_[ri(0, as_.size() - 1)]

# ---- the practice post ----------------------------------------------------------------
## 青川镇's practice post is one of EN, so every blow and art finds it as it finds a foe; but
## it stands still, strikes nobody, mends when left alone, and nothing that asks whether
## foes are about counts it.
static func is_post(e: Dictionary) -> bool:
	return e.get("uk", "") == "post"

func put_post(x: float, z: float) -> void:
	post = spawn_enemy("bandit", x, z, {"uk": "post", "quiet": true})
	post.k = "post"
	post.d = {"n": "木桩", "hp": 400, "xp": 0, "atks": []}
	post.rad = 0.53
	post.born = 0.0
	post.face = 0.0
	post.node = call("prop", "dummy", x, z, {"training": true})
	post.home = Vector2(x, z)
	post.ch.queue_free()
	post.ch = Node2D.new()
	post.ch.set_script(preload("res://scripts/post_body.gd"))
	post.ch.wood = post.node
	post.ch.hpc = Color(0.95, 0.75, 0.3)
	post.ch.z_index = 1
	ents.add_child(post.ch)
	_post_fresh(post)
	_sync_e(post)

func _post_fresh(e: Dictionary) -> void:
	e.mhp = maxi(400, int(G.ATK() * 25))
	e.hp = e.mhp
	e.sgm = 1e12
	e.mend = 0.0
	e.hpshow = false

func _post_tick(e: Dictionary, dt: float) -> void:
	e.x = e.home.x                # an art may pull or throw a foe, but not this
	e.z = e.home.y
	e.kx = 0.0
	e.kz = 0.0
	e.stun = 0.0
	e.sg = 0.0
	e.daze = 0.0
	e.hk = null
	e.flash -= dt
	if e.hpshow:
		e.mend += dt
		if e.mend > 4.0:
			_post_fresh(e)
	_sync_e(e)

## returns true when a dead enemy has finished falling and can be removed
func upd_enemy(e: Dictionary, dt: float) -> bool:
	if not is_instance_valid(e.ch):
		return true                 # another player's hero whose figure left with them
	var ch: Node2D = e.ch
	var sc := sc_of(e)
	if is_post(e):
		_post_tick(e, dt)
		return false
	if e.hold > 0.0:
		e.hold -= dt
		if not Coop.on:
			_sync_e(e)
			ch.position += Vector2(randf_range(-1.2, 1.2), randf_range(-0.8, 0.8))
			return false
	if e.has("uk") and Coop.pvp:
		var pr: int = Coop.I.pv.pre(e, dt)
		if pr >= 0:
			return pr == 1
	if e.echo > 0.0 and not e.dead:
		e.echo -= dt
		if e.echo <= 0.0:
			_boss_light(e, e.a, e.volley.origin.x, e.volley.origin.y)
			e.volley.release(self, e, e.a.d)
			clear_tele(e)
	if e.fx.has("freeze") or e.fx.has("seal"):
		# held fast: the pose stays as it was
		e.stun = maxf(e.stun, 0.05)
		e.x += e.kx * dt
		e.z += e.kz * dt
		e.kx *= exp(-dt * 9)
		e.kz *= exp(-dt * 9)
		e.flash -= dt
		_sync_e(e)
		return false
	if e.fx.has("chill"):
		dt *= 1.0 - 0.2 * int(e.fx.chill.n)   # 寒霜 slows steps, wind-ups and rests
	ch.act = null
	ch.mv = 0.0
	if e.dead:
		e.dt += dt
		ch.dead = minf(1.0, e.dt * 5)
		ch.alpha = 1.0 if e.dt < 0.9 else maxf(0, 1.0 - (e.dt - 0.9) / 0.6)
		e.x += e.kx * dt
		e.z += e.kz * dt
		e.kx *= exp(-dt * 5)
		e.kz *= exp(-dt * 5)
		_sync_e(e)
		return e.dt > 1.5
	if e.born > 0:
		e.born -= dt
		ch.alpha = 1.0 - maxf(0, e.born) / 0.35 * 0.7
	e.flash -= dt
	e.sumCd -= dt
	e.wallcd -= dt
	e.iv -= dt
	e.guard -= dt
	e.spCd -= dt
	if e.trait != "":
		_trait_tick(e, dt)
	_stagger_tick(e, dt)
	if major(e) and not e.spar:
		_hurt_tick(e, dt)
	var bx: float = e.x + e.kx * dt
	var bz: float = e.z + e.kz * dt
	e.x = bx
	e.z = bz
	if hyp(e.kx, e.kz) > 8.0:
		collide(e, e.rad)
		if hyp(e.x - bx, e.z - bz) > 0.02 and e.wallcd <= 0:
			_wall_slam(e)
			if e.dead:
				_sync_e(e)
				return false
	var kd := exp(-dt * 7)
	e.kx *= kd
	e.kz *= kd
	var F := foe_of(e)
	var dx: float = F.x - e.x
	var dz: float = F.z - e.z
	var d := hyp(dx, dz)
	var want := atan2(dx, dz)
	var boss := major(e)
	var remote: bool = e.get("remote", false)
	ch.bob = (-6.0 + sin(now * 2) * 2.0) if e.d.get("float") else 0.0
	# a boss has three stages, a 头目 two
	if boss and e.stage < (3 if e.chief == "" else 2) and not remote and P.exe == null and not F.dead and e.hp <= e.mhp * (0.5 if e.chief != "" else 0.6 if e.stage == 1 else 0.3):
		_boss_stage(e)
		_sync_e(e)
		return false
	if e.mvp and e.chief == "" and not e.hadUlt and e.stage >= 3 and not remote and e.iv <= 0 and e.daze <= 0 and e.dash == null and P.exe == null and not F.dead and e.hp <= e.mhp * Tactics.LAST:
		_last_stand(e)
		_sync_e(e)
		return false
	if e.stun > 0:
		e.stun -= dt
		_sync_e(e)
		return false
	if F.dead and not remote:
		_sync_e(e)
		return false
	if e.dash != null:
		var Dd: Dictionary = e.dash
		Dd.t -= dt
		var post_ = pillar_at(e.x + Dd.dx * 0.6, e.z + Dd.dz * 0.6, e.rad + 0.35) if boss and not pillars.is_empty() else null
		if post_ != null:
			_ran_into(e, post_)
			_sync_e(e)
			return false
		e.x += Dd.dx * Dd.sp * dt
		e.z += Dd.dz * Dd.sp * dt
		ch.act = {"ty": "thrust", "p": 0.6, "dir": 1}
		if not Dd.hit and hyp(P.x - e.x, P.z - e.z) < 1.1 + e.rad and in_view(e):
			Dd.hit = true
			if try_clash(e):
				e.dash = null
				_sync_e(e)
				return false
			hurt_src = e
			hurt_p(Dd.dmg, e.x, e.z)
			hurt_src = null
		burst(e.x, 0.4, e.z, 1, 0xd8c8a8, 2, {"life": 0.3, "gr": 1})
		if Dd.t <= 0:
			e.dash = null
			e.st = "rec"
			e.t = _rest(e, e.a) if e.a else 0.6
		collide(e, e.rad)
		_sync_e(e)
		return false
	if e.has("uk") and not remote and e.st == "chase" and Coop.pvp and Coop.I.pv.drive(e, dt):
		collide(e, e.rad)
		_sync_e(e)
		return false
	match e.st:
		"chase" when remote:
			_follow(e, dt)
			if float(e.get("ap", 0.0)) > 0.0:
				e.ap -= dt
				ch.act = {"ty": "slash", "p": clampf(1.0 - e.ap / 0.3, 0.0, 1.0), "dir": 1}
		"chase":
			e.cd -= dt
			e.wayT = float(e.get("wayT", 0.0)) - dt
			if e.wayT <= 0.0:
				e.wayT = rand(0.35, 0.45)
				if ways.solid_at(e.x, e.z, 0.05):
					# whatever put it inside a wall, it could never be reached there
					var out := ways.open_spot(e.x, e.z)
					e.x = out.x
					e.z = out.y
				e.way = ways.step(e.x, e.z, F.x, F.z)
			var way = e.get("way")        # a point to go round by, or null
			e.face = turn(e.face, want if way == null else atan2(way.x - e.x, way.y - e.z), dt * (5.0 if boss else 7.0))
			var agile: bool = not boss and not e.spar and not e.d.get("armor") and not ch.scorp
			e.retreat = maxf(0, e.retreat - dt)
			e.circle = maxf(0, e.circle - dt)
			if agile and not e.retreated and e.hp < e.mhp * 0.35 and d < 2.4:
				e.retreated = true
				e.retreat = 0.38
				e.cd = maxf(e.cd, 0.65)
			var waits := false
			if e.waitT > 0.0:
				# its men fight first: it stands back and watches, unless the hero comes to it
				e.waitT -= dt
				e.adds = e.adds.filter(func(x): return not x.dead)
				if e.adds.is_empty():
					e.waitT = 0.0
					e.cd = maxf(e.cd, 0.6)
				waits = e.waitT > 0.0 and d > 3.6
			if e.mvp and not waits:
				e.farT = e.farT + dt if d > 6.0 else maxf(0.0, e.farT - dt * 2.0)
				if e.farT > float(Tactics.PURSUIT[e.intensity]) * (1.0 if e.stage < 3 else 0.6) and e.cd < 0.5:
					_boss_leap(e, F.x, F.z)
					_sync_e(e)
					return false
			var a = pick_atk(e, d) if e.cd <= 0 and not waits else null
			if a and a.ty != "summon":
				var wait_turn := not in_view(e) or (not boss and _attackers(e) >= (1 if fight else 2))
				if agile and not wait_turn:
					for other in EN:
						if other.st == "wind" and not other.dead and other.tw - other.t < 0.24:
							wait_turn = true
							break
				if wait_turn and boss and pillar_between(e.x, e.z, F.x, F.z):
					# a pillar will not stop it, or so it thinks
					for run in e.d.atks:
						if run.ty == "charge" and d > 2.5 and d < float(run.get("len", 8)) + 3.0:
							a = run
							wait_turn = false
							break
				if wait_turn:
					a = null
					e.circle = 0.42
					e.cd = 0.44
			if a:
				var ex := []
				if a.ty == "blast" or a.get("sh") == "spot":
					var extra := int(a.get("n", 1)) - 1
					var spread := rand(-0.38, 0.38) if e.intensity > 0 and extra > 0 else 0.0
					for i in extra:
						var offset := Tactics.rain_offset(want, i, extra, spread) if e.intensity > 0 else Vector2.RIGHT.rotated(rand(0, TAU)) * rand(2.5, 4.5)
						ex.append([F.x + offset.x, F.z + offset.y])
				begin_wind(e, a, want, F.x, F.z, ex)
			else:
				var pref := 2.4 * sc if boss else 1.7
				if waits:
					pass
				elif way != null and e.retreat <= 0:
					# round the wall first; there is no fighting through it
					var ws: float = e.d.sp * e.spk
					e.x += sin(e.face) * ws * dt
					e.z += cos(e.face) * ws * dt
					ch.mv = ws / 4.0
				elif d > 0.02 and (e.retreat > 0 or (e.circle > 0 and d < 6.5)):
					var dir := Vector2(dx, dz).normalized()
					var motion := dir.orthogonal() * float(e.flank) * 2.4
					motion += dir * (-2.1 if e.retreat > 0 else clampf(d - 2.8, -1.1, 1.1))
					e.x += motion.x * dt
					e.z += motion.y * dt
					ch.mv = 0.53
				elif d > pref:
					var sp: float = e.d.sp * e.spk * (0.85 if near > 3 and not boss else 1.0)
					e.x += sin(e.face) * sp * dt
					e.z += cos(e.face) * sp * dt
					ch.mv = sp / 4.0
		"wind":
			e.t -= dt
			var a: Dictionary = e.a
			var pr: float = 1.0 - e.t / e.tw
			var pz := Tactics.pose(e.t, e.tw) if e.mvp else pr       # it draws back, holds quite still, and falls all at once
			if e.mvp and Tactics.held(e.tw):
				# heard, then seen, then struck
				if e.glint < 1 and e.t < Tactics.HOLD + Tactics.STRIKE + Tactics.CHIRP:
					e.glint = 1
					sfx("glint")
				if e.glint < 2 and e.t < Tactics.HOLD + Tactics.STRIKE:
					e.glint = 2
					if G.S.get("flashes", true):
						fx_hi.add({"k": "glint", "x": e.x + sin(e.face + 0.9) * 0.55 * sc, "y": 1.75 * sc, "z": e.z + cos(e.face + 0.9) * 0.55 * sc,
							"r": 1.25 if a.has("late") else 0.95, "col": Color("ffd766") if a.ty in ["arc", "charge"] else Color("ff7a52"), "l": 0.24})
			if pr < 0.55 + e.intensity * 0.05 and (a.ty == "arc" or a.ty == "charge" or a.ty == "wave"):
				e.face = turn(e.face, want, dt * (2.4 + e.intensity * 0.7 if boss else 2.0))
			if e.volley != null:
				e.volley.aim(self, e)
			if a.ty == "arc" and str(e.get("clp", "")) != "":
				ch.act = {"ty": "clip", "c": e.clp, "p": pz * 0.4, "hp": 0.4, "dir": 1}
			else:
				ch.act = {"ty": "wind" if a.ty in ["arc", "wave", "charge"] else "cast", "p": pz, "dir": 1, "still": e.glint == 2}
			if e.t <= 0:
				exec_atk(e, a)
		"rec":
			var a = e.a
			e.t -= dt / float(Tactics.RECOVERY[e.intensity]) if a != null and e.get("echo", 0.0) <= 0.0 else dt
			if a:
				var k := maxf(0, 1.0 - (a.rec - e.t) / 0.16)
				if a.ty == "arc" and str(e.get("clp", "")) != "":
					ch.act = {"ty": "clip", "c": e.clp, "p": minf(1.0, 0.4 + (a.rec - e.t) / 0.35 * 0.6), "hp": 0.4, "dir": 1}
				elif a.ty in ["arc", "wave"]:
					ch.act = {"ty": "slash", "p": 0.18 + (1.0 - k) * 0.6, "dir": 1}
				elif a.ty in ["slam", "blast", "ring"]:
					ch.act = {"ty": "heavy", "p": 0.9, "dir": 1}
				if open(e) and float(a.rec) - e.t > 0.3:
					ch.act = {"ty": "heavy", "p": 0.92 + 0.03 * sin(now * 6.0), "dir": 1}     # the weapon is down and the shoulders sag
			if e.t <= 0:
				var spent: bool = a != null and Tactics.heavy(a)
				e.st = "chase"
				e.cd = (rand(0.3, 0.9) if boss else rand(0.7, 1.6)) * e.cdk * float(e.get("dfk", 1.0))
				e.a = null
				if e.mvp:
					# a string of blows, then a real opening
					var most: int = FLURRY[e.stage - 1]
					if spent:
						e.strung = 0           # never straight on out of a heavy blow
						e.cd = maxf(e.cd, 0.3)
					elif e.strung < most and randf() < float(Tactics.FOLLOW_UP[e.intensity]):
						e.strung += 1
						e.cd = 0.08
					elif e.strung > 0:
						e.strung = 0
						e.cd = maxf(e.cd, 0.95)
	if remote and e.st != "chase" and e.get("nx") != null:
		var k := minf(1.0, dt * 1.5)     # drift back towards the host's copy
		e.x += (e.nx - e.x) * k
		e.z += (e.nz - e.z) * k
	collide(e, e.rad)
	_sync_e(e)
	return false

## The light belongs to the attack, even if the player is out of reach.
func _boss_light(e: Dictionary, a: Dictionary, x: float, z: float) -> void:
	if not e.mvp or not G.S.get("flashes", true):
		return
	var shape: String = a.get("sh", a.ty)
	var color: Color = D.col(AO[a.sect][2] if a.ty == "spirit" else a.get("col", 0xff6935))
	if shape == "ring":
		fx_hi.add({"k": "boss_light", "x": x, "z": z, "r": a.r2, "face": e.face, "col": color, "lane": false, "len": 8.0, "l": 0.32})
		return
	if shape in ["charge", "arc"]:
		color = Color("ffad40")
	elif shape == "summon":
		color = Color("be71ff")
	var lane := shape in ["charge", "line"]
	var radius: float = a.get("wd", 2.0 * (1.1 + e.rad)) if lane else a.get("r", 3.0)
	fx_hi.add({"k": "boss_light", "x": x, "z": z, "r": radius, "face": e.face,
		"col": color, "lane": lane, "len": a.get("len", 8.0), "l": 0.32})

func _rest(e: Dictionary, a: Dictionary) -> float:
	return Tactics.rest(a, e.intensity) if e.mvp else float(a.get("rec", 0.6))

func exec_atk(e: Dictionary, a: Dictionary) -> void:
	hurt_src = e
	_exec_atk(e, a)
	hurt_src = null

func _exec_atk(e: Dictionary, a: Dictionary) -> void:
	var volley: Volley = e.volley
	clear_tele(e)
	var fx := sin(e.face)
	var fz := cos(e.face)
	var sc := sc_of(e)
	var boss: bool = G.truthy(e.d.get("boss", 0))
	e.st = "rec"
	e.t = _rest(e, a)
	if a.ty != "blast":
		var spot: bool = a.get("sh") == "spot"
		_boss_light(e, a, e.tx if spot else e.x, e.tz if spot else e.z)
	match a.ty:
		"arc":
			slash(e.x, e.z, e.face, 0.6 * sc, a.r, a.a * PI / 180.0, 0xff8a5a if boss else 0xffb090, 1.1 * sc, 0.18, 1)
			var dx: float = P.x - e.x
			var dz: float = P.z - e.z
			var d := hyp(dx, dz)
			var met := false
			if d < a.r + 0.45 and in_view(e) and (d < 0.5 or (dx * fx + dz * fz) / d >= cos(a.a * PI / 360.0)):
				met = try_clash(e)
				if not met:
					hurt_p(a.d, e.x, e.z)
			var F := foe_of(e)
			if int(a.get("ch", 0)) > 0 and not met and not F.dead and not e.get("remote", false):
				# 连斩: straight into the next cut, a step closer
				var b := Tactics.next_cut(a)
				b.ai = int(a.ai) if a.has("ai") else e.d.atks.find(a)
				var f2 := atan2(F.x - e.x, F.z - e.z)
				if hyp(F.x - e.x, F.z - e.z) > a.r * 0.6:
					e.x += sin(f2) * 1.3
					e.z += cos(f2) * 1.3
				begin_wind(e, b, f2, e.tx, e.tz, null, true)
		"spirit":
			e.spCd = 7.0
			var col = AO[a.sect][2]
			var dx: float = P.x - e.x
			var dz: float = P.z - e.z
			var d := hyp(dx, dz)
			var got := false
			match a.sh:
				"cone":
					got = d < a.r + 0.3 and (d < 0.8 or (dx * fx + dz * fz) / d >= cos(a.a * PI / 360.0))
					slash(e.x, e.z, e.face, 1.0, a.r, a.a * PI / 180.0, col, 1.2, 0.3, 1.2)
				"line":
					var along := dx * fx + dz * fz
					got = along > -0.5 and along < a.len + 0.3 and absf(dx * fz - dz * fx) < a.wd * 0.5 + 0.3
					for i in 4:
						var q: float = a.len * (i + 0.5) / 4.0
						shock(e.x + fx * q, e.z + fz * q, a.wd, col, 0.4)
				"spot":
					got = hyp(P.x - e.tx, P.z - e.tz) < a.r + 0.3
					shock(e.tx, e.tz, a.r + 0.4, col, 0.45)
					crack(e.tx, e.tz, a.r)
					burst(e.tx, 0.5, e.tz, 30, col, 9, {"life": 0.5, "gr": -8})
			shake(0.7)
			sfx("boom")
			if got and (not blocked(e.tx, e.tz, P.x, P.z) if a.sh == "spot" else in_view(e)):
				hurt_p(a.d, e.tx if a.sh == "spot" else e.x, e.tz if a.sh == "spot" else e.z)
		"nova", "wave":
			if volley == null:
				volley = Volley.new(a)
			volley.aim(self, e)
			volley.release(self, e, a.d)
			if volley.radial:
				e.spCd = 6.0
				e.echo = Volley.SECOND_DELAY
				e.volley = Volley.new(a, true)
				e.volley.aim(self, e)
				tele(e, a)
				shake(0.5)
		"slam":
			shock(e.x, e.z, a.r, 0xffa060, 0.4)
			burst(e.x, 0.3, e.z, 30, 0xc8a878, 8, {"life": 0.5, "flat": true, "gr": -4})
			shake(0.6 if boss else 0.35)
			if hyp(P.x - e.x, P.z - e.z) < a.r + 0.4 and in_view(e):
				hurt_p(a.d, e.x, e.z)
			_then(e, a)
		"ring":
			shock(e.x, e.z, a.r2, 0xffa060, 0.45)
			shock(e.x, e.z, a.r, 0xffd0a0, 0.3)
			for i in 10:
				var q := TAU * i / 10.0
				var rr: float = (a.r + a.r2) * 0.5
				burst(e.x + sin(q) * rr, 0.3, e.z + cos(q) * rr, 6, 0xc8a878, 7, {"life": 0.5, "flat": true, "gr": -4})
			shake(0.6)
			sfx("boom")
			var away := hyp(P.x - e.x, P.z - e.z)
			if away > a.r and away < a.r2 + 0.3:
				hurt_p(a.d, e.x, e.z)
			_then(e, a)
		"charge":
			e.dash = {"t": 0.3, "dx": fx, "dz": fz, "sp": a.get("len", 8) / 0.3, "dmg": a.d, "hit": false}
			e.st = "dash"
		"blast":
			var pts := [[e.tx, e.tz]]
			if e.extra:
				pts += e.extra
			for p in pts:
				var x: float = p[0]
				var z: float = p[1]
				_boss_light(e, a, x, z)
				shock(x, z, a.r, a.get("col", 0xff6a3a), 0.4)
				burst(x, 0.4, z, 22, a.get("col", 0xff8a4a), 7, {"life": 0.5, "gr": -6})
				if hyp(P.x - x, P.z - z) < a.r + 0.3 and not blocked(x, z, P.x, P.z):
					hurt_p(a.d, x, z)
			shake(0.35)
			A.hit(true)
			e.extra = null
		"summon":
			e.sumCd = 28.0 if e.long else 8.0
			if e.get("remote", false):
				return             # the host calls them, and every game hears of it
			for i in 2:
				var an := rand(0, TAU)
				var mm := spawn_enemy(a.k, e.x + cos(an) * 3, e.z + sin(an) * 3)
				e.adds.append(mm)
				if fight:
					fight.list.append(mm)
			if e.mvp:
				_stand_back(e)
			shock(e.x, e.z, 4, 0xb48cff, 0.4)

func upd_proj(dt: float) -> void:
	for i in range(PROJ.size() - 1, -1, -1):
		var q: Dictionary = PROJ[i]
		q.l -= dt
		q.age = float(q.get("age", 0.0)) + dt
		if q.get("home"):
			var b = null
			var bd := 13.0
			for e in EN:
				if e.dead or q.hit.has(e.id):
					continue
				var d := hyp(e.x - q.x, e.z - q.z)
				if d < bd:
					bd = d
					b = e
			if b and bd > 0.001:
				var tx: float = (b.x - q.x) / bd
				var tz: float = (b.z - q.z) / bd
				var k := minf(1.0, 9 * dt)
				q.dx += (tx - q.dx) * k
				q.dz += (tz - q.dz) * k
				var n := maxf(hyp(q.dx, q.dz), 0.001)
				q.dx /= n
				q.dz /= n
			q.sp = minf(30, q.sp + 30 * dt)
		if q.get("back"):
			# 回旋镖 on its way home
			var hd := hyp(P.x - q.x, P.z - q.z)
			if hd < 0.9 or P.dead:
				PROJ.remove_at(i)
				continue
			q.dx = (P.x - q.x) / hd
			q.dz = (P.z - q.z) / hd
		if q.has("mk") and not q.mk.dead and not q.hit.has(q.mk.id):
			# an arrow leans after the one it was meant for, a little: he has to dodge, not just walk
			var off := ang_d(atan2(q.dx, q.dz), atan2(q.mk.x - q.x, q.mk.z - q.z))
			if absf(off) < 1.0:
				var a2 := atan2(q.dx, q.dz) + clampf(off, -ARROW_TURN * dt, ARROW_TURN * dt)
				q.dx = sin(a2)
				q.dz = cos(a2)
		var nx: float = q.x + q.dx * q.sp * dt
		var nz: float = q.z + q.dz * q.sp * dt
		if blocked(q.x, q.z, nx, nz):
			var wall = _tower_struck(q, nx, nz) if q.own == "p" else null
			if wall == null:
				PROJ.remove_at(i)
				continue
			# the wall is a tower's: the shot lands on it, and goes no further
			var back: float = (wall.rad + q.r * 0.5) / maxf(0.01, hyp(q.x - wall.x, q.z - wall.z))
			nx = lerpf(wall.x, q.x, minf(1.0, back))
			nz = lerpf(wall.z, q.z, minf(1.0, back))
			q.l = 0.0
			q.ret = false
		q.x = nx
		q.z = nz
		if q.own == "p":
			for e in EN.duplicate():
				if e.dead or q.hit.has(e.id) or e.get("ally", false):
					continue
				if hyp(e.x - q.x, e.z - q.z) < q.r + e.rad and not blocked(q.x, q.z, e.x, e.z):
					q.hit[e.id] = true
					var qo := {"col": q.col, "hs": 0.02 if q.get("once") else 0.05, "sk": q.get("sk")}
					if q.get("crit", false):
						qo.crit = true
					var qd := hit_e(e, q.dmg, q.get("kb", 3 if q.get("once") else 9), q.dx, q.dz, q.get("hv", false), qo)
					if qd > 0 and q.get("fin", false) and is_post(e):
						G.practice("post")
					if q.get("emp") == "唐门" and not e.dead:
						poison_e(e, G.ATK() * 0.4, 4)
					if q.has("es") and qd > 0:
						# 借势 riding on an arrow: what it gives the hero comes once, however many it strikes
						_emp_after(str(q.es), [[e, qd]], qd, float(q.get("dm2", 0.0)), str(q.get("sk", "bow")), q.dx, q.dz, 0.0, int(q.estok.n) == 0)
						q.estok.n = int(q.estok.n) + 1
					if q.has("aoe") and qd > 0:
						# 惊弦弓术 第五重: the fourth arrow bursts where it first strikes
						var ao5: Dictionary = q.aoe
						q.erase("aoe")
						shock(e.x, e.z, float(ao5.r), q.col, 0.3)
						burst(e.x, 1.0, e.z, 16, q.col, 7, {"life": 0.4, "gr": 1})
						for e5 in EN.duplicate():
							var d5 := hyp(e5.x - e.x, e5.z - e.z)
							if e5.dead or e5.id == e.id or d5 > float(ao5.r) + e5.rad or blocked(e.x, e.z, e5.x, e5.z):
								continue
							hit_e(e5, q.dmg * float(ao5.k), 4, (e5.x - e.x) / maxf(d5, 0.001), (e5.z - e.z) / maxf(d5, 0.001), false, {"col": q.col, "hs": 0.02, "sk": q.get("sk")})
					if q.get("once"):
						q.l = 0
						burst(q.x, 1.2, q.z, 8, q.col, 4, {"life": 0.3, "gr": 0})
						break
			if randf() < 0.6:
				burst(q.x, 1, q.z, 1, q.col, 1, {"life": 0.3, "gr": 0, "sx": 0.8})
		elif q.own == "v":
			pass                # only a picture: another player's arrow, or the bolt of 穿云箭
		elif hyp(P.x - q.x, P.z - q.z) < q.r + Volley.BODY_MARGIN and not blocked(q.x, q.z, P.x, P.z):
			hurt_src = q.get("src")
			hurt_p(q.dmg, q.x - q.dx, q.z - q.dz)
			hurt_src = null
			q.l = 0
		if q.l <= 0:
			if q.get("ret") and q.own == "p":
				q.ret = false
				q.back = true
				q.hit = {}
				q.l = 1.5
			else:
				PROJ.remove_at(i)

## The tower or hall of the other side that a shot runs into on its way to (nx, nz), or null.
func _tower_struck(q: Dictionary, nx: float, nz: float):
	for e in EN:
		if e.get("uk", "") == "struct" and not e.dead and not q.hit.has(e.id):
			var near := Geometry2D.get_closest_point_to_segment(Vector2(e.x, e.z), Vector2(q.x, q.z), Vector2(nx, nz))
			if near.distance_to(Vector2(e.x, e.z)) <= e.rad + 0.05:
				return e
	return null

func separate() -> void:
	var L: Array = ALL.filter(func(e): return not e.dead and not is_post(e) and not e.d.has("struct") and e.get("uk", "") != "hero")
	for i in L.size():
		var a: Dictionary = L[i]
		for j in range(i + 1, L.size()):
			var b: Dictionary = L[j]
			var dx: float = b.x - a.x
			var dz: float = b.z - a.z
			var r: float = a.rad + b.rad
			var d2 := dx * dx + dz * dz
			if d2 < r * r and d2 > 1e-6:
				var d := sqrt(d2)
				var o := (r - d) / 2
				a.x -= dx / d * o
				a.z -= dz / d * o
				b.x += dx / d * o
				b.z += dz / d * o
		var dx2: float = P.x - a.x
		var dz2: float = P.z - a.z
		var r2: float = a.rad + 0.45
		var d22 := dx2 * dx2 + dz2 * dz2
		if d22 < r2 * r2 and d22 > 1e-6 and P.roll <= 0 and P.dash == null:
			var d := sqrt(d22)
			var o := r2 - d
			a.x -= dx2 / d * o * 0.7
			a.z -= dz2 / d * o * 0.7
			P.x += dx2 / d * o * 0.3
			P.z += dz2 / d * o * 0.3

func upd_delay(dt: float) -> void:
	for i in range(DELAY.size() - 1, -1, -1):
		if i >= DELAY.size():
			continue
		var d: Dictionary = DELAY[i]
		d.t -= dt
		if d.t <= 0:
			DELAY.remove_at(i)
			d.f.call()

# ---- fights ----------------------------------------------------------------------------
# ---- 气势, 战评, 赶路, 难度 ---------------------------------------------------------------
const MOM_AT := [6, 12, 20]
const MOM_COL := [0xf0c060, 0xff9a3c, 0xff5a3c]
const MOM_CN := ["一", "二", "三"]
const GRADE_CN := ["丙", "乙", "甲"]

## 气势: how far the combo has carried the hero (0 none, 1..3). Not in 门派争锋.
func momentum_tier() -> int:
	if Coop.pvp:
		return 0
	var c: int = int(P.combo)
	return 3 if c >= MOM_AT[2] else 2 if c >= MOM_AT[1] else 1 if c >= MOM_AT[0] else 0

## and what it does to every blow: +10% a tier
func momentum_mul() -> float:
	return 1.0 + 0.1 * momentum_tier()

func _momentum_up(t: int) -> void:
	var col: int = MOM_COL[t - 1]
	shock(P.x, P.z, 2.0 + 0.5 * t, col, 0.4)
	burst(P.x, 1.0, P.z, 8 + 4 * t, col, 5, {"life": 0.45, "gr": 2})
	num(P.x, 2.7, P.z, "气势·" + MOM_CN[t - 1], "mo")
	sfx("lvl" if t == 3 else "bell")

## 赶路: with no enemy about, the hero covers ground faster (1.0 .. 1.3)
func travel_k() -> float:
	return _travel

## the 难度 multipliers for an enemy about to be made: the story only
func diff_of(o: Dictionary) -> Array:
	if Coop.on or o.get("spar", false) == true or G.truthy(o.get("spar")) or o.has("uk"):
		return G.DIFF[1]
	return G.DIFF[G.diff()]

## 战评: 2 甲, 1 乙, 0 丙, from how much of the hero's 气血 the fight cost and the longest combo
static func fight_grade(hurt_frac: float, combo: int, boss: bool) -> int:
	var a := 0.60 if boss else 0.15
	var b := 1.20 if boss else 0.40
	var pts := 3 if hurt_frac <= 0.0 else 2 if hurt_frac <= a else 1 if hurt_frac <= b else 0
	pts += 2 if combo >= 15 else 1 if combo >= 8 else 0
	return 2 if pts >= 4 else 1 if pts >= 2 else 0

## what a grade pays, from the silver that fell in the fight
static func grade_silver(grade: int, silver: int) -> int:
	if grade == 2:
		return maxi(6, int(round(silver * 0.3)))
	if grade == 1:
		return maxi(3, int(round(silver * 0.15)))
	return 0

## the one line a fight ends with
static func grade_line(grade: int, clean: bool, combo: int, bonus: int) -> String:
	var parts := ["战评 " + GRADE_CN[grade]]
	if clean:
		parts.append("无伤")
	if combo >= 2:
		parts.append("%d 连" % combo)
	if bonus > 0:
		parts.append("赏银 +%d" % bonus)
	return " · ".join(parts)

func _eng_open() -> void:
	if eng != null or Coop.on or (fight != null and fight.get("spar")):
		return
	eng = {"hurt": 0.0, "combo": 0, "kills": 0, "boss": false, "big": false, "silver": 0, "q0": -1.0, "done": false}

func _eng_close() -> void:
	var g: Dictionary = eng
	eng = null
	if Coop.on or (int(g.kills) < 3 and not g.big) or int(g.kills) < 1:
		return
	var grade := fight_grade(float(g.hurt) / maxf(1.0, float(G.S.mhp)), int(g.combo), bool(g.boss))
	var practice: bool = str(G.S.area) == "cave"      # 试剑洞 fills again: its fights are called but not paid
	var bonus := 0 if practice else grade_silver(grade, int(g.silver))
	G.S.silver += bonus
	if grade == 2:
		if not practice:
			Saga.count("jia")
			# A fight won cleanly teaches something: a page of a manual, there on the ground.
			var px: float = P.x + sin(P.face) * 1.6
			var pz: float = P.z + cos(P.face) * 1.6
			later(0.6, func(): give_page(px, pz))
		sfx("coin")
	if G.U:
		G.U.grade_note(grade_line(grade, float(g.hurt) <= 0.0, int(g.combo), bonus), grade)
	G.save_soon()

## each frame of play: what the fight has cost so far, when it is over, and the pace of travel
func _flow_tick(dt: float) -> void:
	var hp := float(G.S.hp)
	var busy_now: bool = near > 0 or fight != null
	if _hp_seen >= 0.0 and hp < _hp_seen and not P.dead and busy_now:
		_eng_open()
		if eng != null:
			eng.hurt += _hp_seen - hp
	_hp_seen = hp
	if eng != null:
		if P.dead or Coop.on:
			eng = null                   # a fight lost is not graded
		elif eng.done or not busy_now:
			# about a second after it goes quiet, by the clock on the wall (a boss falls in slow motion)
			if float(eng.q0) < 0.0:
				eng.q0 = now
			elif now - float(eng.q0) >= 1.0:
				_eng_close()
		else:
			eng.q0 = -1.0
	if Coop.pvp or busy_now or P.dead:
		_calm_t = 0.0
		_travel = 1.0
	else:
		_calm_t += dt
		if _calm_t >= 1.0:
			_travel = minf(1.3, _travel + dt * 0.3 / 0.4)

func check_fight() -> void:
	if fight == null:
		return
	if fight.list.all(func(e): return e.dead):
		var k = fight.get("onClear")
		fight = null
		again = null
		drop_pillars()
		if eng != null:
			eng.done = true          # 战评: the fight is over, whoever else is about
		if G.U:
			G.U.boss_bar(null)
		if k:
			pending_dlg = {"k": k, "t": 1.3}

# overridden in main.gd
func cave_kill(_e: Dictionary) -> void:
	pass

func chief_down(_e: Dictionary) -> void:
	pass

# overridden in main.gd
func try_talk() -> void:
	pass

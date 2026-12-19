extends Node2D
const SPIRIT = preload("res://scripts/spirit.gd")
## Effects, drawn in world units (x, z) projected to the 2D map.
## One instance draws on the ground under everyone (telegraphs, cracks,
## clouds); another draws glowing effects on top with additive blending
## (slashes, shockwaves, particles, sparks, projectiles).

const U := 16.0      # pixels per world unit
const HK := 0.75     # how much height (y) lifts a point on screen

var top := false
var sp := false     # the layer the 奥义 spirits are drawn on
var items: Array = []
var W: Node = null   # the world, for live lists (projectiles, telegraphs ...)

# pooled particles: x, y, z, vx, vy, vz, life, max, colour, gravity, drag
const PN := 480
var px := PackedFloat32Array()
var py := PackedFloat32Array()
var pz := PackedFloat32Array()
var pvx := PackedFloat32Array()
var pvy := PackedFloat32Array()
var pvz := PackedFloat32Array()
var pl := PackedFloat32Array()
var pm := PackedFloat32Array()
var pgr := PackedFloat32Array()
var pdr := PackedFloat32Array()
var pc: Array[Color] = []
var pfl := PackedByteArray()
var pi := 0
# sparks: streaks
const SKN := 160
var sx := PackedFloat32Array()
var sy := PackedFloat32Array()
var sz := PackedFloat32Array()
var svx := PackedFloat32Array()
var svy := PackedFloat32Array()
var svz := PackedFloat32Array()
var sl := PackedFloat32Array()
var sc: Array[Color] = []
var si := 0

static func P(x: float, z: float, y := 0.0) -> Vector2:
	return Vector2(x * U, (z - y * HK) * U)

func setup(is_top: bool, world: Node) -> void:
	top = is_top
	W = world
	if top:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m
		for arr in [px, py, pz, pvx, pvy, pvz, pl, pm, pgr, pdr]:
			arr.resize(PN)
		pfl.resize(PN)
		pc.resize(PN)
		for arr in [sx, sy, sz, svx, svy, svz, sl]:
			arr.resize(SKN)
		sc.resize(SKN)
		for i in PN:
			pl[i] = 0.0
			pc[i] = Color.WHITE
		for i in SKN:
			sl[i] = 0.0
			sc[i] = Color.WHITE

func clear_all() -> void:
	items.clear()
	if top:
		for i in PN:
			pl[i] = 0.0
		for i in SKN:
			sl[i] = 0.0

func add(o: Dictionary) -> Dictionary:
	o["m"] = o.get("l", 0.3)
	items.append(o)
	return o

# ---- particles -----------------------------------------------------------------
func burst(x: float, y: float, z: float, n: int, col: Color, spd: float, o: Dictionary, fxk: float) -> void:
	if fxk > 0:
		n = int(round(n * (1.0 + fxk * 1.4)))
		spd *= 1.0 + fxk * 0.25
	var sxv: float = o.get("sx", 0.0)
	for i in n:
		var j := pi % PN
		pi += 1
		var a := randf() * TAU
		var u := randf_range(-1.0, 1.0)
		var s := spd * randf_range(0.35, 1.0)
		var q := sqrt(1.0 - u * u)
		px[j] = x + (randf_range(-sxv, sxv) if sxv else 0.0)
		py[j] = y
		pz[j] = z + (randf_range(-sxv, sxv) if sxv else 0.0)
		pvx[j] = cos(a) * q * s + o.get("dx", 0.0)
		pvy[j] = (absf(u) * 0.4 if o.get("flat", false) else u) * s + o.get("up", 0.0)
		pvz[j] = sin(a) * q * s + o.get("dz", 0.0)
		var life: float = o.get("life", 0.5) * randf_range(0.6, 1.2)
		pl[j] = life
		pm[j] = life
		pc[j] = col
		pgr[j] = o.get("gr", -9.0)
		pdr[j] = o.get("dr", 3.0)
		pfl[j] = 1 if o.get("flat", false) else 0

func sparks(x: float, y: float, z: float, n: int, col: Color, spd: float, nx: float, nz: float) -> void:
	for i in n:
		var j := si % SKN
		si += 1
		var a := atan2(nz, nx) + randf_range(-1.1, 1.1)
		var s := spd * randf_range(0.4, 1.0)
		sx[j] = x
		sy[j] = y
		sz[j] = z
		svx[j] = cos(a) * s
		svy[j] = randf_range(-0.2, 1.0) * s * 0.6
		svz[j] = sin(a) * s
		sl[j] = randf_range(0.12, 0.26)
		sc[j] = col

func step(dt: float) -> void:
	for i in range(items.size() - 1, -1, -1):
		var it: Dictionary = items[i]
		it.l -= dt
		if it.l <= 0:
			items.remove_at(i)
	if top:
		for j in PN:
			if pl[j] <= 0:
				continue
			pl[j] -= dt
			var d := exp(-pdr[j] * dt)
			pvx[j] *= d
			pvy[j] = pvy[j] * d + pgr[j] * dt
			pvz[j] *= d
			px[j] += pvx[j] * dt
			py[j] = maxf(0.05, py[j] + pvy[j] * dt)
			pz[j] += pvz[j] * dt
		for j in SKN:
			if sl[j] <= 0:
				continue
			sl[j] -= dt
			var d := exp(-5.0 * dt)
			svx[j] *= d
			svz[j] *= d
			svy[j] = svy[j] * d - 20.0 * dt
			sx[j] += svx[j] * dt
			sy[j] = maxf(0.05, sy[j] + svy[j] * dt)
			sz[j] += svz[j] * dt

func _process(_dt: float) -> void:
	queue_redraw()

# ---- drawing helpers -------------------------------------------------------------
## a ring sector on the ground: from angle a0 to a1 (JS convention: direction (sin a, cos a))
func sector(x: float, z: float, y: float, r0: float, r1: float, a0: float, a1: float, ci: Color, co: Color, seg := 18) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var c := P(x, z, y)
	for i in seg + 1:
		var a := lerpf(a0, a1, float(i) / seg)
		pts.append(c + Vector2(sin(a), cos(a)) * r1 * U)
		cols.append(co)
	if r0 * U < 0.5:
		pts.append(c)
		cols.append(ci)
	else:
		for i in range(seg, -1, -1):
			var a := lerpf(a0, a1, float(i) / seg)
			pts.append(c + Vector2(sin(a), cos(a)) * r0 * U)
			cols.append(ci)
	if pts.size() >= 3 and absf(a1 - a0) > 0.001 and r1 > r0:
		draw_polygon(pts, cols)

func disc(x: float, z: float, r: float, col: Color, y := 0.0) -> void:
	draw_circle(P(x, z, y), r * U, col)

func ring(x: float, z: float, r: float, w: float, col: Color, y := 0.0) -> void:
	draw_arc(P(x, z, y), r * U, 0, TAU, maxi(16, int(r * 6)), col, maxf(1.0, w * U))

func rect_line(x: float, z: float, face: float, l: float, w: float, col: Color) -> void:
	var f := Vector2(sin(face), cos(face))
	var s := Vector2(f.y, -f.x)
	var c := P(x, z)
	var pts := PackedVector2Array([c + s * w * 0.5 * U, c + s * w * 0.5 * U + f * l * U, c - s * w * 0.5 * U + f * l * U, c - s * w * 0.5 * U])
	cpoly(pts, col)

func _draw() -> void:
	if sp:
		# spirit beasts: plain blending, so their shapes stay readable
		for it in items:
			SPIRIT.draw(self, it, clampf(it.l / it.m, 0.0, 1.0))
	elif top:
		_draw_top()
	else:
		_draw_ground()

func _draw_ground() -> void:
	# telegraphs (enemy attack warnings)
	if W:
		for t in W.TELE:
			_tele(t)
	for it in items:
		var k: float = clampf(it.l / it.m, 0.0, 1.0)
		match it.k:
			"crack":
				var c := P(it.x, it.z)
				var a := minf(1.0, k * 2.0) * 0.8
				draw_set_transform(c)
				for ln in it.lines:
					draw_polyline(ln, Color(0.12, 0.09, 0.08, a), 1.0)
				draw_set_transform(Vector2.ZERO)
			"cloud":
				var a2: float = 0.22 * minf(1.0, minf(it.l, (it.m - it.l) * 4.0))
				disc(it.x, it.z, it.r, Color(0.42, 1.0, 0.23, a2))
				ring(it.x, it.z, it.r, 0.08, Color(0.6, 1.0, 0.35, a2 * 1.6))
			"yy":
				_yinyang(it, k)
			"haz":
				var ah: float = minf(1.0, minf(it.l, (it.m - it.l) * 5.0))
				disc(it.x, it.z, it.r, Color(it.col, 0.3 * ah))
				disc(it.x, it.z, it.r * (0.55 + 0.1 * sin(it.l * 6.0)), Color(it.col, 0.16 * ah))
				ring(it.x, it.z, it.r, 0.07, Color(it.col, 0.55 * ah))
			"splat":
				var c2 := P(it.x, it.z)
				var a3: float = minf(1.0, it.l / 2.0) * 0.55
				for q in it.pts:
					draw_set_transform(c2 + Vector2(q[0], q[1]) * U, 0, Vector2(1, 0.55))
					draw_circle(Vector2.ZERO, q[2] * U, Color(0.42, 0.02, 0.04, a3))
				draw_set_transform(Vector2.ZERO)
			"frost":
				var s := 1.0 - k * 0.15
				disc(it.x, it.z, it.r * s, Color(0.68, 0.89, 1.0, k * 0.35))

## Hatch the exact danger footprint. Each line is clipped analytically to
## its disc, rectangle or cone so the safe ground outside stays legible.
func _danger(center: Vector2, radius: float, col: Color) -> void:
	var r := radius * U
	var axis := Vector2(0.7071, 0.7071)
	var d := -r + 3.0
	while d < r:
		var half := axis * sqrt(maxf(0.0, r * r - d * d))
		var p := center + axis.orthogonal() * d
		draw_line(p - half, p + half, Color(col.lightened(0.36), 0.52), 1.15, true)
		d += 8.0
	draw_arc(center, r, 0, TAU, 48, Color(col, 0.95), 1.3, true)

func _lane(t: Dictionary, length: float, width: float, clash: bool, col: Color) -> void:
	var f := Vector2(sin(t.e.face), cos(t.e.face))
	var s := f.orthogonal()
	var origin := P(t.x, t.z)
	var w := width * U * 0.5
	var length_px := length * U
	for side in [-1, 1]:
		var p: Vector2 = origin + s * side * w
		draw_line(p, p + f * length_px, Color(col, 0.88), 1.3, true)
		if clash:
			p -= s * side * 3.2
			draw_line(p, p + f * length_px, Color("#fff2bf"), 0.85, true)
	if not clash:
		var d := -w * 2.0
		while d < length_px:
			var l := maxf(0.0, d)
			var r := minf(length_px, d + 2.0 * w)
			draw_line(origin + f * l + s * (l - d - w), origin + f * r + s * (r - d - w), Color(col.lightened(0.3), 0.58), 1.2, true)
			d += 9.0

func _tele(t: Dictionary) -> void:
	var a: Dictionary = t.a
	var e: Dictionary = t.e
	# yellow can be met with a swing (拼招); red must be dodged
	var col: Color = D.col(a.get("col", 0xffc02a if a.ty in ["arc", "charge"] else 0xff3a2a))
	var pr: float = clampf(1.0 - e.t / maxf(0.01, e.tw), 0.0, 1.0) if e.st == "wind" else 1.0
	var cb := Color(col, 0.22)
	var cf := Color(col, 0.38)
	match a.ty:
		"arc":
			var h: float = deg_to_rad(a.a) * 0.5
			var f: float = e.face
			sector(t.x, t.z, 0.0, 0.3, a.r, f - h, f + h, cb, cb)
			sector(t.x, t.z, 0.0, 0.3, 0.3 + (a.r - 0.3) * pr, f - h, f + h, cf, cf)
		"slam":
			disc(t.x, t.z, a.r, cb)
			disc(t.x, t.z, a.r * pr, cf)
			ring(t.x, t.z, a.r, 0.06, Color(col, 0.6))
		"blast":
			disc(t.tx, t.tz, a.r, cb)
			disc(t.tx, t.tz, a.r * pr, cf)
			ring(t.tx, t.tz, a.r, 0.06, Color(col, 0.6))
		"nova":
			disc(t.x, t.z, a.r, cb)
			disc(t.x, t.z, a.r * pr, cf)
			ring(t.x, t.z, a.r, 0.06, Color(col, 0.6))
		"spirit":
			match a.sh:
				"cone":
					var h2: float = deg_to_rad(a.a) * 0.5
					sector(t.x, t.z, 0.0, 0.3, a.r, e.face - h2, e.face + h2, cb, cb)
					sector(t.x, t.z, 0.0, 0.3, 0.3 + (a.r - 0.3) * pr, e.face - h2, e.face + h2, cf, cf)
				"line":
					rect_line(t.x, t.z, e.face, a.len, a.wd, cb)
					rect_line(t.x, t.z, e.face, a.len * pr, a.wd, cf)
				"spot":
					disc(t.tx, t.tz, a.r, cb)
					disc(t.tx, t.tz, a.r * pr, cf)
					ring(t.tx, t.tz, a.r, 0.06, Color(col, 0.6))
		"charge", "wave":
			rect_line(t.x, t.z, e.face, a.get("len", 9.0), a.get("wd", 1.2), cb)
			rect_line(t.x, t.z, e.face, a.get("len", 9.0) * pr, a.get("wd", 1.2), cf)

	match a.ty:
		"arc":
			var h := deg_to_rad(float(a.a)) * 0.5
			var angle: float = PI * 0.5 - e.face
			for offset in [0.0, 3.4]:
				draw_arc(P(t.x, t.z), a.r * U - offset, angle - h, angle + h, 32, Color("#ffdc77" if offset == 0.0 else "#fff6db"), 1.35, true)
		"charge", "wave":
			_lane(t, a.get("len", 9.0), a.get("wd", 1.2), a.ty == "charge", col)
		"slam", "nova":
			_danger(P(t.x, t.z), a.r, col)
		"blast":
			_danger(P(t.tx, t.tz), a.r, col)
		"spirit":
			if a.sh == "spot":
				_danger(P(t.tx, t.tz), a.r, col)
			elif a.sh == "line":
				_lane(t, a.len, a.wd, false, col)
			elif a.sh == "cone":
				var angle: float = PI * 0.5 - e.face
				var half := deg_to_rad(float(a.a)) * 0.5
				for i in range(7, int(a.r * U), 8):
					draw_arc(P(t.x, t.z), i, angle - half, angle + half, 20, Color(col, 0.65), 1.1, true)

func _yinyang(it: Dictionary, k: float) -> void:
	var a := 1.0 - k
	var sc: float = it.r * minf(1.0, a * 5.0)
	var al: float = minf(1.0, k * 3.0) * 0.8
	var c := P(it.x, it.z)
	var rot: float = it.get("rot", 0.0)
	draw_set_transform(c, rot, Vector2(1, 1))
	var r := sc * U
	draw_circle(Vector2.ZERO, r, Color(0.75, 0.9, 1.0, al * 0.35))
	draw_arc(Vector2.ZERO, r, 0, TAU, 48, Color(0.75, 0.9, 1.0, al), 1.5)
	# the two fish
	var pts := PackedVector2Array()
	for i in 25:
		var t := PI * i / 24.0
		pts.append(Vector2(cos(t), sin(t)) * r)
	for i in 13:
		var t := PI - PI * i / 12.0
		pts.append(Vector2(r * 0.5 + cos(t) * r * 0.5, sin(t) * r * 0.5 * -1.0))
	for i in 13:
		var t := PI * i / 12.0
		pts.append(Vector2(-r * 0.5 + cos(t) * r * 0.5 * -1.0, sin(t) * r * 0.5))
	if pts.size() > 3:
		cpoly(pts, Color(0.35, 0.55, 0.85, al * 0.5))
	draw_circle(Vector2(r * 0.5, 0), r * 0.12, Color(0.75, 0.9, 1.0, al))
	draw_circle(Vector2(-r * 0.5, 0), r * 0.12, Color(0.3, 0.45, 0.7, al))
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 1))

func _draw_top() -> void:
	for it in items:
		var k: float = clampf(it.l / it.m, 0.0, 1.0)
		match it.k:
			"slash":
				var rot: float = it.face + it.sweep * (0.5 - k)
				var h: float = it.ang * 0.5
				var gr := 1.0 + (1.0 - k) * 0.15
				var col: Color = it.col
				if it.get("ga", 0.0) > 0:
					sector(it.x, it.z, it.y, it.r0 * 0.8 * gr, it.r2 * gr, rot - h, rot + h, Color(it.gc, 0.0), Color(it.gc, k * it.ga))
				sector(it.x, it.z, it.y, it.r0 * gr, it.r1 * gr, rot - h, rot + h, Color(col, 0.05 * k), Color(col, k))
				sector(it.x, it.z, it.y, it.r1 * gr * 0.92, it.r1 * gr, rot - h, rot + h, Color(1, 1, 1, k * 0.7), Color(1, 1, 1, k * 0.7))
			"shock":
				var s: float = it.r * (1.0 - k * k) + 0.2
				ring(it.x, it.z, s, maxf(0.08, s * 0.12), Color(it.col, k), it.y)
			"beam":
				var a := k * 0.85
				var f := Vector2(sin(it.face), cos(it.face))
				var w: float = it.w * (0.4 + k * 0.8)
				var c := P(it.x, it.z, 1.15) + f * 0.4 * U
				var s2 := Vector2(f.y, -f.x)
				var L: float = it.len * U
				cpoly(PackedVector2Array([c + s2 * w * 0.5 * U, c + s2 * w * 0.5 * U + f * L, c - s2 * w * 0.5 * U + f * L, c - s2 * w * 0.5 * U]), Color(1.0, 0.94, 0.69, a))
				cpoly(PackedVector2Array([c + s2 * w * 0.17 * U, c + s2 * w * 0.17 * U + f * L, c - s2 * w * 0.17 * U + f * L, c - s2 * w * 0.17 * U]), Color(1, 1, 1, k))
			"spike":
				# an ice spike: shoots up fast, stands, then fades
				var up: float = minf(1.0, (1.0 - k) * 6.0)
				var b0 := P(it.x, it.z, 0.0)
				var tip := P(it.x, it.z, it.h * up) + Vector2(2, 0)
				var hw := 0.34 * U
				var ak := minf(1.0, k * 3.0)
				cpoly(PackedVector2Array([b0 + Vector2(-hw, 0), tip, b0 + Vector2(hw, 0)]), Color(it.col, 0.85 * ak))
				cpoly(PackedVector2Array([b0 + Vector2(-hw * 0.2, 0), tip, b0 + Vector2(hw, 0)]), Color(0.62, 0.84, 1.0, 0.7 * ak))
				cpoly(PackedVector2Array([b0 + Vector2(-hw * 1.5, 1), P(it.x - 0.3, it.z, it.h * 0.45 * up), b0 + Vector2(-hw * 0.5, 1)]), Color(it.col, 0.7 * ak))
				cpoly(PackedVector2Array([b0 + Vector2(hw * 0.6, 1), P(it.x + 0.35, it.z, it.h * 0.55 * up), b0 + Vector2(hw * 1.6, 1)]), Color(0.62, 0.84, 1.0, 0.7 * ak))
			"hook":
				var p0: Vector2 = P(it.x0, it.z0, 1.2)
				var p1: Vector2 = P(it.x1, it.z1, 1.2)
				draw_line(p0, p0.lerp(p1, maxf(0.05, k)), Color(1.0, 0.23, 0.35, k), 2.0)
			"bell":
				pass
	# projectiles
	if W:
		for q in W.PROJ:
			_proj(q)
		_orbs()
		_heal_orbs()
		_bell()
	# particles: small soft dots
	for j in PN:
		if pl[j] <= 0:
			continue
		var k2 := maxf(0.0, pl[j] / pm[j])
		var p := P(px[j], pz[j], py[j])
		var s := 1.0 + 2.0 * k2
		draw_circle(p, s * 0.55, Color(pc[j], k2))
	for j in SKN:
		if sl[j] <= 0:
			continue
		var p0 := P(sx[j], sz[j], sy[j])
		var p1 := P(sx[j] - svx[j] * 0.03, sz[j] - svz[j] * 0.03, sy[j] - svy[j] * 0.03)
		draw_line(p0, p1, Color(sc[j], minf(1.0, sl[j] * 6.0)), 1.0)

func _proj(q: Dictionary) -> void:
	var col: Color = q.colc
	var a: float = minf(0.95, q.l * 3.0)
	var f: float = atan2(q.dx, q.dz)
	var v: Dictionary = q.vis
	match v.t:
		"sector":
			var h: float = v.ang * 0.5
			sector(q.x, q.z, q.get("y", 1.0), v.r0, v.r1, f - h, f + h, Color(col, a * 0.15), Color(col, a))
		"needle":
			var p0 := P(q.x, q.z, 1.2)
			var d := Vector2(q.dx, q.dz) * U
			draw_line(p0 - d * 0.6, p0 + d * 0.45, Color(col, a * 0.5), 3.0)
			draw_line(p0 - d * 0.2, p0 + d * 0.45, Color(1, 1, 1, a), 1.0)
		"blade":
			var p0 := P(q.x, q.z, 1.05)
			var d := Vector2(q.dx, q.dz) * U
			draw_line(p0 - d * 0.5, p0 + d * 0.5, Color(col, a * 0.5), 4.0)
			draw_line(p0 - d * 0.5, p0 + d * 0.5, Color(0.9, 0.98, 1.0, a), 1.5)

func _orbs() -> void:
	var O = W.P.get("orb")
	if O == null:
		return
	var n: int = O.n
	for i in n:
		var a: float = O.a + float(i) / n * TAU
		var x: float = W.P.x + cos(a) * 1.9
		var z: float = W.P.z + sin(a) * 1.9
		var p := P(x, z, 1.05 + sin(O.a * 2 + i) * 0.12)
		var d := Vector2(-sin(a), cos(a)) * 0.5 * U
		draw_line(p - d, p + d, Color(0.56, 0.86, 1.0, 0.45), 4.0)
		draw_line(p - d, p + d, Color(0.91, 0.98, 1.0, 0.95), 1.5)

func _heal_orbs() -> void:
	for o in W.ORBS:
		var p := P(o.x, o.z, 0.6 + sin(o.t * 5.0) * 0.15)
		draw_circle(p, 5.0, Color(0.42, 1.0, 0.6, 0.35))
		draw_circle(p, 3.0, Color(0.42, 1.0, 0.6, 0.9))
		draw_circle(p, 1.5, Color(1, 1, 1, 0.9))

func _bell() -> void:
	var Pp: Dictionary = W.P
	if Pp.get("shield", 0.0) <= 0:
		return
	var bt: float = Pp.get("bellT", 0.0)
	var fl: float
	if Pp.shield < 1.0:
		fl = 0.08 if (int(W.now * 12) % 2) == 1 else 0.3
	else:
		fl = 0.26 + sin(W.now * 6.0) * 0.05
	var a := fl + bt * 2.0
	var c := P(Pp.x, Pp.z)
	var s := (1.0 + bt) * U
	# a golden bell around the hero: dome, rim and a band
	var pts := PackedVector2Array()
	for i in 21:
		var t := PI + PI * i / 20.0
		pts.append(c + Vector2(cos(t) * 1.15 * s, -0.2 * s + sin(t) * 2.0 * s * 0.75 - 0.2 * s))
	pts.append(c + Vector2(1.2 * s, 0.3 * s))
	pts.append(c + Vector2(-1.2 * s, 0.3 * s))
	cpoly(pts, Color(1.0, 0.78, 0.31, a * 0.55))
	draw_polyline(pts, Color(1.0, 0.85, 0.45, minf(1.0, a * 2.0)), 1.0, false)
	draw_arc(c + Vector2(0, 0.3 * s), 1.2 * s, 0, PI, 20, Color(1.0, 0.85, 0.45, minf(1.0, a * 2.0)), 1.0)


## draws a filled polygon, skipping shapes Godot cannot triangulate
func cpoly(pts: PackedVector2Array, c: Color) -> void:
	if pts.size() < 3 or Geometry2D.triangulate_polygon(pts).is_empty():
		return
	draw_colored_polygon(pts, c)

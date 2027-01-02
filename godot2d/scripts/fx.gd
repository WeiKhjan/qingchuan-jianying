extends Node2D
const Volley := preload("res://scripts/blade_volley.gd")
const Glow := preload("res://scripts/glow.gd")
const SPIRIT = preload("res://scripts/spirit.gd")
## Effects, drawn in world units (x, z) projected to the 2D map.
## One instance draws on the ground under everyone (telegraphs, cracks,
## clouds); another draws glowing effects on top with additive blending
## (slashes, shockwaves, particles, sparks, projectiles).
## A third, the cel layer, sits just under the glowing one with plain
## blending: it paints the same slashes, shocks and beams as flat anime
## "pigment" (a deep tone and a bright tone with hard edges, drawn in steps
## and breaking into gaps as they die), plus dust puffs and the pressure
## ring of a hit. The glowing layer then adds only the white core light.

const U := 16.0      # pixels per world unit
const HK := 0.75     # how much height (y) lifts a point on screen

var top := false
var sp := false     # the layer the 奥义 spirits are drawn on
var cel := false    # the pigment layer under the glowing one
var src: Node = null        # cel: the glowing layer whose items it paints
var cel_layer: Node = null  # top: where dust puffs go
var puffs: Array = []       # cel: dust puffs
const PUFFS := 90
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
	puffs.clear()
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
	# Earth-coloured ground bursts are dust: painted puffs, not light.
	if cel_layer != null and o.get("flat", false) and dusty(col):
		cel_layer.puff(x, y, z, n, col, spd, o)
		return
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

static func dusty(c: Color) -> bool:
	return c.s < 0.45 and c.v < 0.95 and (c.s < 0.12 or (c.h > 0.04 and c.h < 0.18))

## Dust thrown more to one side than the other: a few lumpy puffs that drift,
## swell, cool in colour and come apart in pieces.
func puff(x: float, y: float, z: float, n: int, col: Color, spd: float, o: Dictionary) -> void:
	var lean := randf() * TAU
	var sxv: float = o.get("sx", 0.0)
	for i in maxi(2, n / 4):
		if puffs.size() >= PUFFS:
			puffs.pop_front()
		var a := lean + randf_range(-1.3, 1.3)
		var s := spd * randf_range(0.12, 0.38) * (1.0 + 0.6 * cos(a - lean))
		var life: float = o.get("life", 0.5) * randf_range(1.3, 1.8)
		puffs.append({"x": x + randf_range(-sxv, sxv) * 0.6, "y": y, "z": z + randf_range(-sxv, sxv) * 0.6,
			"vx": cos(a) * s, "vz": sin(a) * s, "vy": randf_range(0.2, 0.9), "r": randf_range(0.2, 0.36) * (1.0 + spd * 0.03),
			"l": life, "m": life, "col": col, "sd": randf() * 100.0})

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
	if cel:
		for i in range(puffs.size() - 1, -1, -1):
			var q: Dictionary = puffs[i]
			q.l -= dt
			if q.l <= 0:
				puffs.remove_at(i)
				continue
			var d := exp(-3.0 * dt)
			q.vx *= d
			q.vz *= d
			q.vy *= exp(-1.5 * dt)
			q.x += q.vx * dt
			q.z += q.vz * dt
			q.y += q.vy * dt
			q.r *= 1.0 + 0.45 * dt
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
	if cel:
		_draw_cel()
	elif sp:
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

func _lane(origin: Vector2, f: Vector2, length: float, width: float, clash: bool, col: Color) -> void:
	var s := f.orthogonal()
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

## Lanes use the same directions, wall stops and collision radius as the blades.
func _volley(mark: Volley, progress: float) -> void:
	var c := mark.origin * U
	var w := (mark.radius + Volley.BODY_MARGIN) * U
	var tint := Color("ff6138") if not mark.echo else Color("ff375c")
	var hot := tint.lerp(Color.WHITE, 0.38 + progress * 0.55)
	for i in mark.count:
		if mark.ends[i] < 1.0:
			continue
		var f := mark.dirs[i]
		var side := f.orthogonal()
		var reach := mark.ends[i] * U
		var end := c + f * reach
		var front := c + f * (reach * progress)
		var start := c + f * U
		draw_line(start, end, Color(0.2, 0.0, 0.02, 0.11), w * 2)
		draw_line(c, front, Color(tint, 0.16), w * 2)
		for sign_ in [-1, 1]:
			var off: Vector2 = side * sign_ * w
			draw_line(start + off, end + off, Color(tint, 0.78), 1.2, true)
		draw_line(start, end, Color(tint, 0.83), 1.35, true)
		draw_line(front - side * w, front + side * w, hot, 1.7, true)
		for d in range(27, int(reach) - 5, 38):
			var q := c + f * d
			draw_polyline(PackedVector2Array([q + side * 5, q + f * 5, q - side * 5]), hot, 1.3, true)

func _tele(t: Dictionary) -> void:
	var a: Dictionary = t.a
	var e: Dictionary = t.e
	var pr := clampf(1.0 - e.t / maxf(0.01, e.tw), 0.0, 1.0)
	if e.volley != null:
		_volley(e.volley, 1.0 - e.echo / Volley.SECOND_DELAY if e.volley.echo else pr)
		return
	var shape: String = a.get("sh", a.ty)
	var clash := shape in ["arc", "charge"]
	var col := Color("ffc02a") if clash else Color("ff432e")
	var hot := col.lerp(Color.WHITE, 0.33 + 0.62 * pr)
	var cb := Color(col, 0.19)
	var cf := Color(col, 0.31)
	var spot := shape in ["blast", "spot"]
	var x: float = t.tx if spot else e.x
	var z: float = t.tz if spot else e.z
	var origin := P(x, z)
	match shape:
		"arc", "cone":
			var r: float = a.r + (0.45 if clash else 0.3)
			var half := deg_to_rad(float(a.a)) * 0.5
			var angle: float = PI * 0.5 - e.face
			sector(x, z, 0, 0.0, r, e.face - half, e.face + half, cb, cb)
			sector(x, z, 0, 0.0, r * pr, e.face - half, e.face + half, cf, cf)
			if clash:
				draw_arc(origin, r * U - 3.4, angle - half, angle + half, 32, Color("fff6db"), 1.4, true)
			else:
				for i in range(7, int(r * U), 8):
					draw_arc(origin, i, angle - half, angle + half, 24, Color(col, 0.65), 1.1, true)
			draw_arc(origin, r * U, angle - half, angle + half, 32, Color("441823"), 3.2, true)
			draw_arc(origin, r * U, angle - half, angle + half, 32, hot, 1.5, true)
			draw_arc(origin, r * U * pr, angle - half, angle + half, 32, hot, 1.25, true)
		"slam", "blast", "spot", "summon":
			var r: float = 3.0 if shape == "summon" else a.r + (0.4 if shape == "slam" else 0.3)
			if shape == "summon":
				col = Color("ae7cff")
				hot = col.lightened(0.4)
			else:
				disc(x, z, r, cb)
				disc(x, z, r * pr, cf)
				_danger(origin, r, col)
			draw_arc(origin, r * U, 0, TAU, 56, Color("441823"), 3.4, true)
			draw_arc(origin, r * U, 0, TAU, 56, col, 1.8, true)
			draw_arc(origin, r * U * pr, 0, TAU, 56, hot, 1.5, true)
			for j in 8:
				var f := Vector2.RIGHT.rotated(j * PI / 4 + pr * 0.65)
				draw_line(origin + f * (r * U - 5), origin + f * r * U, hot, 1.9, true)
		"ring":
			var r0: float = a.r
			var r1: float = a.r2
			sector(x, z, 0, r0, r1, 0.0, TAU, cb, cb, 56)
			sector(x, z, 0, r0, lerpf(r0, r1, pr), 0.0, TAU, cf, cf, 56)
			for i in 28:
				var f := Vector2.RIGHT.rotated(TAU * i / 28.0)
				draw_line(origin + f * (r0 * U + 3.0), origin + f * (r1 * U - 3.0), Color(col, 0.22), 1.1, true)
			for rr in [r0, r1]:
				draw_arc(origin, rr * U, 0, TAU, 72, Color("441823"), 3.4, true)
				draw_arc(origin, rr * U, 0, TAU, 72, col, 1.8, true)
			draw_arc(origin, lerpf(r0, r1, pr) * U, 0, TAU, 72, hot, 1.5, true)
			# the jade circle inside is the place to be
			var jade := Color("58f0a8")
			disc(x, z, r0 - 0.15, Color(jade, 0.14 + 0.08 * sin(pr * 18.0)))
			draw_arc(origin, (r0 - 0.15) * U, 0, TAU, 56, Color(jade, 0.9), 1.8, true)
		"charge", "line":
			var width: float = 2.0 * (1.1 + e.rad) if clash else a.wd + 0.6
			var length: float = a.get("len", 8.0) + (0.0 if clash else 0.8)
			var f := Vector2(sin(e.face), cos(e.face))
			if not clash:
				x -= f.x * 0.5
				z -= f.y * 0.5
			rect_line(x, z, e.face, length, width, cb)
			if pr > 0:
				rect_line(x, z, e.face, length * pr, width, cf)
			_lane(P(x, z), f, length, width, clash, col)
			var p := P(x, z) + f * (length * U * pr)
			var side := f.orthogonal() * width * U * 0.5
			draw_line(p - side, p + side, hot, 1.6, true)
			if clash:
				# A charge can hit at either end of the path, even beside the caster.
				for end in [false, true]:
					var point := Vector2(x, z) + f * (length if end else 0.0)
					var angle: float = e.face if end else e.face + PI
					sector(point.x, point.y, 0, 0, width * 0.5, angle - PI/2, angle + PI/2, cb, cb)
					draw_arc(point * U, width * U / 2, -angle, PI - angle, 24, hot, 1.8, true)
					draw_arc(point * U, width * U / 2 - 3.2, -angle, PI - angle, 24, Color("fff2bf"), 0.85, true)

## Soft light is separate from the ground pigment. Never remove the warning
## when flashes are turned off or the particle pool is full.
func _pool(c: Vector2, r: float, col: Color, strength: float) -> void:
	draw_texture_rect(Glow.soft_tex(), Rect2(c - Vector2.ONE * r, Vector2.ONE * 2.0 * r), false, Color(col, strength))

func _charge_light(t: Dictionary) -> void:
	var e: Dictionary = t.e
	if not e.mvp:
		return
	var a: Dictionary = t.a
	var p := clampf(1.0 - e.t / maxf(0.01, e.tw), 0, 1)
	if e.echo > 0.0:
		p = 1.0 - e.echo / Volley.SECOND_DELAY
	var spot: bool = a.ty == "blast" or a.get("sh") == "spot"
	var center := P(t.tx, t.tz) if spot else P(e.x, e.z, 0.85)
	var col := Color("ffc245") if a.ty in ["charge", "arc"] else Color("ff512d")
	if a.ty == "summon":
		col = Color("bd80ff")
	_pool(center, (1.4 + p) * U, col, 0.13 + 0.48 * p * p)
	if spot and p > 0.52:
		var k := (1.0 - p) / 0.48
		var head := center - Vector2(0, k * k * 104)
		draw_line(head, head + Vector2.UP * 50, Color(col, 0.34), 6.5, true)
		draw_line(head, head + Vector2.UP * 42, Color(1, 0.95, 0.8, 0.85), 1.45, true)
		_pool(head, 19, col, 0.85)
		draw_circle(head, 2.4, Color.WHITE)

func _impact_light(it: Dictionary, k: float) -> void:
	var center := P(it.x, it.z)
	var r: float = it.r * U
	var col: Color = it.col
	_pool(center, r * (1.15 - 0.37 * k), col, 0.90 * k)
	if it.get("lane", false):
		var f := Vector2(sin(it.face), cos(it.face))
		var end: Vector2 = center + f * it.len * U
		draw_line(center, end, Color(col, k * 0.29), r * 0.78, true)
		draw_line(center, end, Color(Color.WHITE, k * 0.7), 2.0, true)
		_pool(center.lerp(end, 1.0 - k * k), r, col, k)
	else:
		for i in 9:
			var v := Vector2.RIGHT.rotated(i * TAU / 9.0 + it.face)
			var tip := center + v * r * (1.0 - k * k)
			draw_line(tip - v * 9 * k, tip, Color(col.lightened(0.48), k), 1.5 * k + 0.3, true)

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
	if W and G.S.get("flashes", true):
		for marker in W.TELE:
			_charge_light(marker)
	for it in items:
		var k: float = clampf(it.l / it.m, 0.0, 1.0)
		match it.k:
			"boss_light":
				if G.S.get("flashes", true):
					_impact_light(it, k)
			"glint":
				# a star on the weapon held still, just before it falls
				var c := P(it.x, it.z, it.y)
				var s: float = it.r * U * (0.55 + 0.9 * sin(k * PI))
				_pool(c, s * 1.3, it.col, 0.85 * k)
				for i in 4:
					var f := Vector2.RIGHT.rotated(i * PI * 0.5 + (1.0 - k) * 0.5)
					var w := f.orthogonal() * s * 0.09
					cpoly(PackedVector2Array([c + w, c + f * s, c - w]), Color(1, 1, 1, minf(1.0, k * 1.6)))
			"slash":
				k = stepped(it, k)
				var rot: float = it.face + it.sweep * (0.5 - k)
				var h: float = it.ang * 0.5
				var gr := 1.0 + (1.0 - k) * 0.15
				var col: Color = it.col
				if it.get("ga", 0.0) > 0:
					sector(it.x, it.z, it.y, it.r0 * 0.8 * gr, it.r2 * gr, rot - h, rot + h, Color(it.gc, 0.0), Color(it.gc, k * it.ga))
				# The pigment layer paints the body; here only a little glow and the white edge.
				sector(it.x, it.z, it.y, it.r1 * gr * 0.7, it.r1 * gr, rot - h, rot + h, Color(col, 0.0), Color(col, 0.3 * k))
				sector(it.x, it.z, it.y, it.r1 * gr * 0.94, it.r1 * gr, rot - h, rot + h, Color(1, 1, 1, k * 0.8), Color(1, 1, 1, k * 0.8))
			"shock":
				k = stepped(it, k)
				var s: float = it.r * (1.0 - k * k) + 0.2
				ring(it.x, it.z, s, maxf(0.04, s * 0.035), Color(Color(it.col).lerp(Color.WHITE, 0.6), 0.8 * k), it.y)
			"beam":
				k = stepped(it, k)
				var f := Vector2(sin(it.face), cos(it.face))
				var w: float = it.w * (0.4 + k * 0.8)
				var c := P(it.x, it.z, 1.15) + f * 0.4 * U
				var s2 := Vector2(f.y, -f.x)
				var L: float = it.len * U * minf(1.0, (1.0 - k) / 0.3)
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
			"arrow":
				_arrow(it, 1.0 - k)
			"afall":
				_afall(it, 1.0 - k)
			"arise":
				# 箭雨: the one arrow sent up at the sky
				var ar: float = 1.0 - k
				var a0 := P(it.x, it.z, 1.6 + ar * 13.0) + Vector2(it.lean * ar * 3.0 * U, 0)
				var dn := Vector2(-it.lean * 0.25, 1.0).normalized()
				draw_line(a0 + dn * 30.0, a0, Color(it.col, 0.5 * k), 2.0)
				_shaft(a0, -dn, 1.0, it.col, minf(1.0, k * 2.0))
			"lock":
				_lock(it, k)
			"rise":
				_rise(it, 1.0 - k)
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

## whether what an effect follows is still there (a unit, this hero, or another player's hero)
static func there(u) -> bool:
	return u is Dictionary or is_instance_valid(u)

## A bolt of a 箭楼 or an archer on its way: a bright arrow with a burning tail. It follows its mark.
func _arrow(it: Dictionary, age: float) -> void:
	if there(it.u):
		it.tx = it.u.x
		it.tz = it.u.z
	var p0 := P(it.x, it.z, it.y)
	var p1 := P(it.tx, it.tz, 1.0)
	var col: Color = it.col
	var g: float = it.g
	var d := (p1 - p0).normalized()
	var s := Vector2(-d.y, d.x)
	var tip := p0.lerp(p1, age)
	var tail := minf(p0.distance_to(tip), 3.2 * U * g)
	for w in [[4.6, 0.28, 1.0], [2.6, 0.75, 0.72]]:
		cpoly(PackedVector2Array([tip - d * tail * w[2], tip - d * 5.0 * g + s * w[0] * g, tip, tip - d * 5.0 * g - s * w[0] * g]), Color(col, w[1]))
	draw_line(tip - d * 11.0 * g, tip, Color.WHITE, maxf(1.0, 1.8 * g))
	cpoly(PackedVector2Array([tip + d * 4.0 * g, tip - d * 3.0 * g + s * 3.2 * g, tip - d * 3.0 * g - s * 3.2 * g]), Color.WHITE)
	if g >= 1.0:
		draw_circle(tip, 6.0, Color(col, 0.35))
		if age < 0.35:              # the flash where it left
			draw_circle(p0, 7.0 * (1.0 - age / 0.35) + 2.0, Color(col, 0.6))

## A tower has this hero for its mark: a red thread from it, and a ring that closes underfoot.
func _lock(it: Dictionary, k: float) -> void:
	if not there(it.u) or it.e.dead or it.u.dead or Vector2(it.u.x - it.e.x, it.u.z - it.e.z).length() > it.r:
		return
	var col := Color(1.0, 0.25, 0.16)
	draw_line(P(it.e.x, it.e.z, it.y), P(it.u.x, it.u.z, 1.0), Color(col, 0.6), 1.0)
	draw_arc(P(it.u.x, it.u.z), (0.95 + 0.9 * k) * U, 0, TAU, 28, Color(col, 0.9), 1.5)

## 突破: a column of light on one who rose a level, rings that climb it and a flower underfoot.
func _rise(it: Dictionary, age: float) -> void:
	if not there(it.u):
		return
	var x: float = it.u.x
	var z: float = it.u.z
	var g: float = it.g
	var col := Color(1.0, 0.8, 0.32)
	var fade := clampf((1.0 - age) * 3.0, 0.0, 1.0)
	var open := clampf(age * 7.0, 0.0, 1.0)
	var c := P(x, z)
	var top_p := P(x, z, 6.5 * g)
	for w in [[1.05, 0.2], [0.6, 0.3], [0.22, 0.5]]:
		var hw: float = w[0] * U * g * open * (0.4 + 0.6 * fade)
		var a: float = w[1] * fade
		draw_polygon(PackedVector2Array([c + Vector2(-hw, 0), c + Vector2(hw, 0), top_p + Vector2(hw * 0.8, 0), top_p + Vector2(-hw * 0.8, 0)]),
			PackedColorArray([Color(col, a), Color(col, a), Color(col, 0.0), Color(col, 0.0)]))
	# the flower: eight petals that open and turn
	var R := 2.1 * U * g * open
	draw_arc(c, R, 0, TAU, 40, Color(col, 0.9 * fade), 1.5)
	draw_arc(c, R * 0.88, 0, TAU, 40, Color(col, 0.5 * fade), 1.0)
	for i in 8:
		var an := TAU * i / 8.0 + age * 1.6
		var o := Vector2(sin(an), cos(an))
		var n := Vector2(o.y, -o.x)
		draw_polyline(PackedVector2Array([c + o * R * 0.3, c + o * R * 0.6 + n * R * 0.16, c + o * R * 0.86, c + o * R * 0.6 - n * R * 0.16, c + o * R * 0.3]), Color(1.0, 0.93, 0.68, 0.85 * fade), 1.0)
	for i in 3:
		var q := clampf((age - 0.06 - i * 0.13) / 0.42, 0.0, 1.0)
		if q > 0.0 and q < 1.0:
			ring(x, z, (1.25 - 0.7 * q) * g, 0.12, Color(1.0, 0.95, 0.74, 1.0 - q), 2.8 * q * g)

func _proj(q: Dictionary) -> void:
	var col: Color = q.colc
	var a: float = minf(0.95, q.l * 3.0)
	var f: float = atan2(q.dx, q.dz)
	var v: Dictionary = q.vis
	if v.t == "sector" and q.own == "e" and G.S.get("flashes", true):
		_pool(P(q.x, q.z, 0.6), q.r * U * 1.5, col, 0.4 * a)
	match v.t:
		"sector":
			var h: float = v.ang * 0.5
			sector(q.x, q.z, q.get("y", 1.0), v.r0, v.r1, f - h, f + h, Color(col, a * 0.15), Color(col, a))
		"needle":
			var p0 := P(q.x, q.z, 1.2)
			var d := Vector2(q.dx, q.dz) * U
			draw_line(p0 - d * 0.6, p0 + d * 0.45, Color(col, a * 0.5), 3.0)
			draw_line(p0 - d * 0.2, p0 + d * 0.45, Color(1, 1, 1, a), 1.0)
		"shaft":
			# an arrow: a faint shadow under it, a pale streak behind it, the shaft, head and feathers
			var g := 1.4 if v.get("big", false) else 1.0
			var d := Vector2(q.dx, q.dz)
			var g0 := P(q.x, q.z, 0.0)
			draw_line(g0 - d * 9.0 * g, g0 + d * 3.0 * g, Color(0.05, 0.08, 0.02, 0.16 * a), 1.6)
			var p0 := P(q.x, q.z, q.get("y", 1.2))
			var n := Vector2(-d.y, d.x)
			var back := minf(52.0 * g, float(q.get("age", 1.0)) * float(q.sp) * U)
			draw_polygon(PackedVector2Array([p0 - d * back, p0 - d * 9.0 * g + n * 1.5 * g, p0 - d * 9.0 * g - n * 1.5 * g]),
				PackedColorArray([Color(col, 0.0), Color(col, 0.55 * a), Color(col, 0.55 * a)]))
			if v.get("big", false):
				draw_line(p0 - d * back * 0.8, p0 - d * 6.0, Color(1, 1, 1, 0.5 * a), 1.0)
			_shaft(p0, d, g, col, a)
		"blade":
			var p0 := P(q.x, q.z, 1.05)
			var d := Vector2(q.dx, q.dz) * U
			draw_line(p0 - d * 0.5, p0 + d * 0.5, Color(col, a * 0.5), 4.0)
			draw_line(p0 - d * 0.5, p0 + d * 0.5, Color(0.9, 0.98, 1.0, a), 1.5)

## one arrow with its head at tip, flying along d
func _shaft(tip: Vector2, d: Vector2, g: float, col: Color, a: float) -> void:
	var n := Vector2(-d.y, d.x)
	var tail := tip - d * 15.0 * g
	draw_line(tail, tip - d * 3.0 * g, Color(0.16, 0.1, 0.07, a), 2.4 * g)
	draw_line(tail, tip - d * 3.0 * g, Color(0.62, 0.45, 0.28, a), 1.2 * g)
	cpoly(PackedVector2Array([tip + d * 1.5 * g, tip - d * 4.0 * g + n * 2.3 * g, tip - d * 2.8 * g, tip - d * 4.0 * g - n * 2.3 * g]), Color(0.93, 0.96, 1.0, a))
	var fc := Color(col.lightened(0.45), a)
	for sg in [1.0, -1.0]:
		cpoly(PackedVector2Array([tail + d * 0.5 * g, tail - d * 2.6 * g + n * sg * 2.4 * g, tail + d * 3.6 * g + n * sg * 0.4 * g]), fc)

## 箭雨: an arrow coming down out of the sky, then standing in the ground
func _afall(it: Dictionary, age: float) -> void:
	var col: Color = it.col
	var u := (age * float(it.m) - float(it.get("dl", 0.0))) / 0.16
	if u < 0.0:
		return
	var dn := Vector2(float(it.get("lean", 0.12)), 1.0).normalized()
	if u < 1.0:
		var tip := P(it.x, it.z, (1.0 - u) * 9.0) - Vector2(dn.x, 0) * (1.0 - u) * 9.0 * U
		draw_line(tip - dn * 34.0, tip - dn * 8.0, Color(col, 0.45), 1.6)
		_shaft(tip, dn, 0.9, col, 1.0)
		return
	var g0 := P(it.x, it.z, 0.0)
	var al := clampf((1.0 - age) * 4.0, 0.0, 1.0)
	if u < 1.6:
		draw_arc(g0, (u - 1.0) * 12.0, 0, TAU, 12, Color(col, 0.5 * (1.6 - u)), 1.0)
	_shaft(g0 + dn * 2.0, dn, 0.9, col, al * 0.9)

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


# ---- cel pigment --------------------------------------------------------------
## Life left (1 -> 0) held in steps, about 20 drawings a second, never fewer than three.
static func stepped(it: Dictionary, k: float) -> float:
	var n := clampf(roundf(float(it.m) * 20.0), 3.0, 24.0)
	return ceilf(k * n) / n

static func hsh(a: float, b: float) -> float:
	return fposmod(sin(a * 127.1 + b * 311.7) * 43758.5453, 1.0)

static func deep(c: Color) -> Color:
	return Color(c.r * c.r * 0.72, c.g * c.g * 0.72, c.b * c.b * 0.72)

func _draw_cel() -> void:
	if src != null:
		for it in src.items:
			if not it.has("sd"):
				it.sd = randf() * 100.0
			var k: float = stepped(it, clampf(it.l / it.m, 0.0, 1.0))
			var age := 1.0 - k
			match it.k:
				"slash":
					_cel_slash(it, k, age)
				"shock":
					_cel_shock(it, k, age)
				"beam":
					_cel_beam(it, k, age)
				"press":
					_cel_press(it, age)
				# the colour under the light, without which these three pale on bright ground
				"arrow":
					_arrow(it, 1.0 - clampf(it.l / it.m, 0.0, 1.0))
				"lock":
					_lock(it, clampf(it.l / it.m, 0.0, 1.0))
				"rise":
					_rise(it, 1.0 - clampf(it.l / it.m, 0.0, 1.0))
	for q in puffs:
		_cel_puff(q)

func _cel_slash(it: Dictionary, k: float, age: float) -> void:
	var rot: float = it.face + it.sweep * (0.5 - k)
	var h: float = it.ang * 0.5
	var gr := 1.0 + age * 0.15
	var col: Color = it.col
	var dc := deep(col)
	var r0: float = it.r0 * gr
	var r1: float = it.r1 * gr
	var n := 12
	var thick := func(t: float) -> float:
		# Thick in the middle, thin at the tips, heavier toward the leading end.
		var lead := t if it.sweep >= 0.0 else 1.0 - t
		return pow(sin(clampf(t, 0.0, 1.0) * PI), 0.7) * (0.55 + 0.45 * lead) * (1.0 - age * 0.35)
	for i in n:
		if hsh(i, it.sd) < age * 1.25 - 0.4:
			continue   # the stroke splits into pieces as it dies
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var a0 := rot - h + 2.0 * h * t0
		var a1 := rot - h + 2.0 * h * t1 + 0.004
		var i0: float = r1 - (r1 - r0) * thick.call(t0)
		var i1: float = r1 - (r1 - r0) * thick.call(t1)
		band(it.x, it.z, it.y, a0, a1, i0, i1, r1, r1, Color(dc, 0.9))
		band(it.x, it.z, it.y, a0, a1, r1 - (r1 - i0) * 0.5, r1 - (r1 - i1) * 0.5, r1, r1, Color(col, 1.0))

## A piece of ring from angle a0 to a1 whose inner and outer radii change along it.
func band(x: float, z: float, y: float, a0: float, a1: float, ri0: float, ri1: float, ro0: float, ro1: float, col: Color, seg := 3) -> void:
	var c := P(x, z, y)
	var pts := PackedVector2Array()
	for j in seg + 1:
		var f := float(j) / seg
		var a := lerpf(a0, a1, f)
		pts.append(c + Vector2(sin(a), cos(a)) * lerpf(ro0, ro1, f) * U)
	for j in range(seg, -1, -1):
		var f := float(j) / seg
		var a := lerpf(a0, a1, f)
		pts.append(c + Vector2(sin(a), cos(a)) * maxf(0.0, lerpf(ri0, ri1, f)) * U)
	cpoly(pts, col)

func _cel_shock(it: Dictionary, k: float, age: float) -> void:
	var s: float = it.r * (1.0 - k * k) + 0.2
	var w := maxf(0.1, s * 0.16) * (0.4 + 0.6 * k)
	var col: Color = it.col
	var dc := deep(col)
	var n := 18
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n + 0.004
		if hsh(i, it.sd) < age * 1.15 - 0.35:
			continue
		# One side of the front is thick, the other thin.
		var th0 := w * (0.3 + 0.9 * (0.5 + 0.5 * sin(a0 + it.sd)))
		var th1 := w * (0.3 + 0.9 * (0.5 + 0.5 * sin(a1 + it.sd)))
		band(it.x, it.z, it.y, a0, a1, s - th0, s - th1, s - th0 * 0.45, s - th1 * 0.45, Color(dc, 0.9))
		band(it.x, it.z, it.y, a0, a1, s - th0 * 0.45, s - th1 * 0.45, s, s, Color(col, 1.0))

func _cel_beam(it: Dictionary, k: float, age: float) -> void:
	var col: Color = it.get("col", Color(1.0, 0.85, 0.45))
	var f := Vector2(sin(it.face), cos(it.face))
	var s2 := Vector2(f.y, -f.x)
	var c := P(it.x, it.z, 1.15) + f * 0.4 * U
	var L: float = it.len * U * minf(1.0, age / 0.3)
	var w: float = it.w * (0.4 + k * 0.8) * U
	var n := 8
	for i in n:
		if hsh(i, it.sd) < age * 1.2 - 0.4:
			continue
		var p0 := c + f * L * i / n
		var p1 := c + f * L * (i + 1) / n
		var ww := w * (0.85 + 0.3 * hsh(i + 7, it.sd))
		cpoly(PackedVector2Array([p0 + s2 * ww * 0.62, p1 + s2 * ww * 0.62, p1 - s2 * ww * 0.62, p0 - s2 * ww * 0.62]), Color(deep(col), 0.9))
		cpoly(PackedVector2Array([p0 + s2 * ww * 0.38, p1 + s2 * ww * 0.38, p1 - s2 * ww * 0.38, p0 - s2 * ww * 0.38]), Color(col, 1.0))

## The second impulse of a hit: after a short delay, a ring with speed lines
## pushes out from where the blow landed and breaks up.
func _cel_press(it: Dictionary, age: float) -> void:
	var t: float = (it.m - it.l - it.d) / maxf(0.01, it.m - it.d)
	if t < 0.0:
		return
	t = floorf(t * 5.0) / 5.0
	var col: Color = it.col
	var c := P(it.x, it.z, it.y)
	var R: float = it.r * U * lerpf(0.35, 1.0, t)
	var n := 14
	for i in n:
		if hsh(i, it.sd) < t * 1.1 - 0.3:
			continue
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n + 0.01
		var th: float = it.r * U * 0.2 * (1.0 - t * 0.7) * (0.35 + 0.65 * (0.5 + 0.5 * sin(a0 + it.sd)))
		draw_arc(c, R - th * 0.5, a0, a1, 3, Color(deep(col), 0.9), th)
		draw_arc(c, R - th * 0.15, a0, a1, 3, Color(col, 1.0), th * 0.35)
		if t < 0.6 and hsh(i + 31, it.sd) > 0.5:
			var d := Vector2(cos(a0), sin(a0))
			draw_line(c + d * (R + 2.0), c + d * (R + it.r * U * 0.5 * (1.0 - t)), Color(col, 1.0), 1.5)

func _cel_puff(q: Dictionary) -> void:
	var age := floorf((1.0 - q.l / q.m) * 6.0) / 6.0
	var col: Color = q.col
	var cool := Color(col.r * 0.66, col.g * 0.68, col.b * 0.8)
	var grey := (col.r + col.g + col.b) / 3.0
	var lit := (col * 1.08).lerp(Color(grey * 0.92, grey * 0.95, grey * 1.02), age * 0.5)
	cool = cool.lerp(Color(grey * 0.6, grey * 0.63, grey * 0.72), age * 0.5)
	var a := 0.9 * minf(1.0, (q.m - q.l) * 20.0)
	for i in 3:
		# lobes drop out one by one, last-made first: the puff comes apart, it does not fade
		if age > 0.85 - i * 0.22:
			continue
		var ang: float = q.sd + i * 2.1
		var off: float = q.r * 0.45 * (1.0 + age * 1.2) * (0.0 if i == 0 else 1.0)
		var p := P(q.x + cos(ang) * off, q.z + sin(ang) * off * 0.6, q.y + 0.1 * i)
		var rl: float = q.r * (0.8 - 0.15 * i) * (1.0 - age * 0.3) * U
		draw_circle(p, rl, Color(cool, a))
		draw_circle(p + Vector2(-0.2, -0.28) * rl, rl * 0.72, Color(lit, a))

## draws a filled polygon, skipping shapes Godot cannot triangulate
func cpoly(pts: PackedVector2Array, c: Color) -> void:
	if pts.size() < 3 or Geometry2D.triangulate_polygon(pts).is_empty():
		return
	draw_colored_polygon(pts, c)

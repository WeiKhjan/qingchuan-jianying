extends Node2D
## Lights and atmosphere, drawn with additive blending above the darkened
## world: lantern and fire glows, gate glows, glowing mushrooms, and the
## drifting petals, leaves, motes and fireflies of each area (the web
## version's AMBC table), plus slow ground mist.

const U := 16.0
var W: Node = null
var amb: Dictionary = {}
var raining := false
var mist := 0.0
var mist_col := Color.WHITE
var pts: Array = []
var t := 0.0

func setup(world: Node) -> void:
	W = world
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m

const NPTS := 420
const TILE := 640.0     # particles repeat on a world tile this wide, so they stay put as the camera moves

func set_area(id: String, a: Dictionary) -> void:
	raining = id in ["dock", "marsh"]
	amb = a.get("amb", D.AMBC.get(id, {}))
	mist = float(a.get("mist", D.MIST.get(id, 0.0)))
	mist_col = D.col(a.get("fog", 0xffffff)).lerp(Color.WHITE, 0.35)
	pts.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	for i in NPTS:
		pts.append({"x": rng.randf(), "y": rng.randf(), "r": rng.randf(), "ph": rng.randf() * TAU})

func _process(dt: float) -> void:
	t += dt
	queue_redraw()

## one soft round light: a single textured quad (cheaper to fill than the
## four stacked circles it replaces, which matters on phones)
static var _tex: GradientTexture2D = null

static func soft_tex() -> GradientTexture2D:
	if _tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.88), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0.47), Color(1, 1, 1, 0.24), Color(1, 1, 1, 0)])
		_tex = GradientTexture2D.new()
		_tex.gradient = g
		_tex.fill = GradientTexture2D.FILL_RADIAL
		_tex.fill_from = Vector2(0.5, 0.5)
		_tex.fill_to = Vector2(1.0, 0.5)
		_tex.width = 128
		_tex.height = 128
	return _tex

func _soft(pos: Vector2, r: float, c: Color) -> void:
	draw_texture_rect(soft_tex(), Rect2(pos - Vector2(r, r), Vector2(r, r) * 2.0), false, c)

func _draw() -> void:
	if W == null:
		return
	var cam: Vector2 = W.cam.get_screen_center_position()
	var vs: Vector2 = W.vp.size
	var half = vs * 0.5 / W.cam.zoom
	var view := Rect2(cam - half - Vector2(40, 40), half * 2 + Vector2(80, 80))
	for l in W.LIGHTS:
		var p := Vector2(l.x * U, (l.z - l.y * 0.75) * U)
		if not view.has_point(p):
			continue
		var fl = 1.0 + sin(t * l.get("f", 3.0) + l.x) * l.get("fa", 0.06)
		_soft(p, l.r * U * fl, l.c)
		draw_circle(p, maxf(1.0, l.get("core", 1.5)), Color(l.c, 0.9))
	# Ambient particles (snow, leaves, fireflies) and mist: each has a place in the world and only
	# drifts on its own, so the hero walks past them. They repeat on a world tile big enough to fill the view.
	if not G.S.get("weather", true):
		return
	if raining:
		_rain(cam, half)
	if amb.is_empty() and mist <= 0:
		return
	var span: Vector2 = half * 2 + Vector2(60, 60)
	var tile := Vector2(maxf(TILE, span.x), maxf(TILE, span.y))
	var org: Vector2 = cam - span * 0.5
	var frac := clampf(span.x * span.y / (tile.x * tile.y), 0.05, 1.0)
	if not amb.is_empty():
		var c1 := D.col(amb.c1)
		var c2 := D.col(amb.c2)
		var add: bool = amb.get("add", 0) == 1
		var shape: int = amb.get("shape", 0)
		var n := mini(NPTS - 20, int((140 if add else 90) / frac))
		var fall: float = amb.get("fall", 0.3)
		var sway: float = amb.get("sway", 1.0)
		for i in n:
			var q: Dictionary = pts[i]
			var wx: float = q.x * tile.x + sin(t * 0.7 * sway + q.ph) * 14 + t * 6 * (q.r - 0.3)
			var wy: float = q.y * tile.y + t * fall * 22 * (0.6 + q.r)
			var x := fposmod(wx - org.x, tile.x)
			var y := fposmod(wy - org.y, tile.y)
			if x > span.x or y > span.y:
				continue
			var p := org + Vector2(x, y)
			var c := c1.lerp(c2, q.r)
			var a: float = amb.get("a", 0.8)
			if amb.get("tw", 0):
				a *= 0.35 + 0.65 * maxf(0, sin(t * 2.4 + q.ph * 3))
			if add:
				draw_circle(p, 3.0, Color(c, a * 0.2))
				draw_circle(p, 0.9, Color(c, a))
			elif shape == 1:
				var s := sin(t * 3 + q.ph)
				draw_set_transform(p, s * 0.6, Vector2(1.6 + s * 0.4, 0.8))
				draw_circle(Vector2.ZERO, 1.0, Color(c, a * 0.55))
				draw_set_transform(Vector2.ZERO)
			else:
				draw_circle(p, 0.85, Color(c, a * 0.5))
	if mist > 0:
		var nm := mini(20, int(7 / frac))
		for i in nm:
			var q: Dictionary = pts[NPTS - 1 - i]
			var x := fposmod(q.x * tile.x + t * 5 * (q.r + 0.3) - org.x, tile.x)
			var y := fposmod(q.y * tile.y + t * 1.5 - org.y, tile.y)
			if x > span.x + 116 or y > span.y + 48:
				continue
			var p := org + Vector2(x, y)
			draw_texture_rect(soft_tex(), Rect2(p + Vector2(-58, -24 + sin(q.ph) * 4), Vector2(116, 48)), false, Color(mist_col, mist * 0.16))

## A bounded set of drops in world coordinates. Each landing leaves a
## widening ring before the drop wraps into the next shower.
func _rain(cam: Vector2, half: Vector2) -> void:
	var size := half * 2.0 + Vector2(52, 52)
	var corner := cam - size * 0.5
	var drops := PackedVector2Array()
	var count := clampi(int(size.x * size.y / 1250.0), 45, 190)
	for i in count:
		var q: Dictionary = pts[i]
		var clock: float = t * (0.85 + q.r * 0.55) + q.ph
		var phase := fposmod(clock, 1.0)
		var target := Vector2(q.x * 808 + floor(clock) * 121, q.y * 720 + floor(clock) * 74)
		var hit := corner + (target - corner).posmodv(size)
		if phase < 0.8:
			var pos := hit + Vector2(44.0, -275.0) * (0.8 - phase)
			drops.append(pos)
			drops.append(pos + Vector2(-1.0, 6.4))
		elif i % 3 == 0:
			var u := (phase - 0.8) * 5.0
			draw_set_transform(hit, 0, Vector2(1, 0.43))
			draw_arc(Vector2.ZERO, 1.0 + u * 3.8, 0, TAU, 12, Color(0.64, 0.84, 1, 0.42 * (1.0 - u)), 0.8)
			draw_set_transform(Vector2.ZERO)
	if not drops.is_empty():
		draw_multiline(drops, Color(0.65, 0.84, 1.0, 0.28), 0.72)

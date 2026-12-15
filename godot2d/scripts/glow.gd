extends Node2D
## Lights and atmosphere, drawn with additive blending above the darkened
## world: lantern and fire glows, gate glows, glowing mushrooms, and the
## drifting petals, leaves, motes and fireflies of each area (the web
## version's AMBC table), plus slow ground mist.

const U := 16.0
var W: Node = null
var amb: Dictionary = {}
var mist := 0.0
var mist_col := Color.WHITE
var pts: Array = []
var t := 0.0

func setup(world: Node) -> void:
	W = world
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m

func set_area(id: String, a: Dictionary) -> void:
	amb = a.get("amb", D.AMBC.get(id, {}))
	mist = float(a.get("mist", D.MIST.get(id, 0.0)))
	mist_col = D.col(a.get("fog", 0xffffff)).lerp(Color.WHITE, 0.35)
	pts.clear()
	for i in 140:
		pts.append({"x": randf(), "y": randf(), "r": randf(), "ph": randf() * TAU})

func _process(dt: float) -> void:
	t += dt
	queue_redraw()

func _soft(pos: Vector2, r: float, c: Color) -> void:
	for i in 4:
		var k := 1.0 - i * 0.25
		draw_circle(pos, r * k, Color(c, c.a * 0.22))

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
	# ambient particles, kept around the camera
	if amb.is_empty():
		return
	var c1 := D.col(amb.c1)
	var c2 := D.col(amb.c2)
	var add: bool = amb.get("add", 0) == 1
	var shape: int = amb.get("shape", 0)
	var n := 140 if add else 90
	var span = half * 2 + Vector2(60, 60)
	for i in n:
		var q: Dictionary = pts[i]
		var fall: float = amb.get("fall", 0.3)
		var sway: float = amb.get("sway", 1.0)
		var x: float = fposmod(q.x * span.x + sin(t * 0.7 * sway + q.ph) * 14 + t * 6 * (q.r - 0.3), span.x)
		var y: float = fposmod(q.y * span.y + t * fall * 22 * (0.6 + q.r), span.y)
		var p = cam - span * 0.5 + Vector2(x, y)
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
		for i in 7:
			var q: Dictionary = pts[i + 100]
			var x: float = fposmod(q.x * span.x + t * 5 * (q.r + 0.3), span.x)
			var y: float = fposmod(q.y * span.y + t * 1.5, span.y)
			var p = cam - span * 0.5 + Vector2(x, y)
			for j in 3:
				draw_circle(p + Vector2(j * 18 - 18, sin(j + q.ph) * 6), 34 - j * 4, Color(mist_col, mist * 0.06))

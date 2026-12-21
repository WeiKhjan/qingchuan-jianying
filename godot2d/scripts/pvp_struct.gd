extends Node2D
## 门派争锋: a 箭楼 (tower) or a 大殿 (base). It stands where a character would, so it
## carries the same fields the fight writes to (health, flash, and so on).

var o: Dictionary = {}
var scorp := false
var face := 0.0
var mv := 0.0
var act = null
var roll := 0.0
var flash := 0.0
var alpha := 1.0
var dead := 0.0
var stun := 0.0
var lift := 0.0
var hp := -1.0
var hpc := Color(0.88, 0.29, 0.23)
var aura := Color(0, 0, 0, 0)
var bob := 0.0
var still := true
var sg := 0.0
var daze := false
var mark := 0
var fx: Dictionary = {}
var kind := "tower"
var team := 0
var guard := false              # it cannot be struck yet
var shot := 0.0                 # just loosed a bolt
var _t := 0.0

func setup(k: String, tm: int) -> void:
	kind = k
	team = tm
	y_sort_enabled = false
	z_index = 0

func _process(dt: float) -> void:
	_t += dt
	shot = maxf(0.0, shot - dt)
	queue_redraw()

func _draw() -> void:
	var tc := Color(0.3, 0.62, 1.0) if team == 0 else Color(1.0, 0.36, 0.28)
	var stone := Color(0.62, 0.6, 0.56)
	var wood := Color(0.42, 0.3, 0.2)
	var dark := Color(0.12, 0.1, 0.1)
	var a := alpha
	if dead > 0.0:
		# rubble
		for i in 7:
			var an := i * 0.9 + 0.3
			var r := 10.0 + (i % 3) * 7.0
			draw_circle(Vector2(cos(an) * r, sin(an) * r * 0.5), 6.0 + (i % 2) * 3.0, Color(stone.darkened(0.25 + 0.05 * (i % 3)), 0.95))
		draw_line(Vector2(-14, -2), Vector2(10, -16), wood.darkened(0.3), 4.0)
		draw_line(Vector2(4, 2), Vector2(18, -8), wood.darkened(0.4), 3.0)
		return
	var fl := Color(1, 1, 1, 0.75) if flash > 0.0 else Color(0, 0, 0, 0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 30.0 if kind == "tower" else 46.0, Color(0, 0, 0, 0.28 * a))
	draw_arc(Vector2.ZERO, 26.0 if kind == "tower" else 42.0, 0, TAU, 40, Color(tc, 0.55 * a), 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if kind == "tower":
		_box(Rect2(-17, -22, 34, 24), stone, dark, fl, a)
		_box(Rect2(-13, -64, 26, 44), wood, dark, fl, a)
		for y in [-52.0, -38.0]:
			draw_rect(Rect2(-4, y, 8, 8), Color(dark, a))
		_roof(Vector2(0, -64), 24.0, 20.0, tc, dark, fl, a)
		draw_line(Vector2(0, -84), Vector2(0, -102), Color(dark, a), 2.0)
		var w := sin(_t * 3.0) * 2.0
		draw_colored_polygon(PackedVector2Array([Vector2(0, -102), Vector2(14, -98 + w), Vector2(0, -92)]), Color(tc, a))
		if shot > 0.0:
			draw_circle(Vector2(0, -48), 6.0 + shot * 20.0, Color(1.0, 0.9, 0.6, shot * 2.0))
	else:
		_box(Rect2(-40, -14, 80, 16), stone, dark, fl, a)
		_box(Rect2(-33, -52, 66, 40), Color(0.78, 0.72, 0.62), dark, fl, a)
		draw_rect(Rect2(-8, -34, 16, 22), Color(dark, a))
		for x in [-24.0, 18.0]:
			draw_rect(Rect2(x, -40, 6, 26), Color(tc.darkened(0.2), a))
		_roof(Vector2(0, -52), 46.0, 22.0, tc, dark, fl, a)
		_roof(Vector2(0, -74), 26.0, 16.0, tc.lightened(0.12), dark, fl, a)
	if guard:
		draw_arc(Vector2(0, -34), 40.0 if kind == "tower" else 56.0, 0, TAU, 48, Color(1.0, 0.92, 0.6, 0.35 + 0.15 * sin(_t * 4.0)), 2.0, true)
	if hp >= 0.0:
		var bw := 46.0 if kind == "tower" else 70.0
		var top := -112.0 if kind == "tower" else -100.0
		draw_rect(Rect2(-bw / 2 - 1, top - 1, bw + 2, 7), Color(0, 0, 0, 0.75))
		draw_rect(Rect2(-bw / 2, top, bw * clampf(hp, 0.0, 1.0), 5), tc)

func _box(r: Rect2, c: Color, edge: Color, fl: Color, a: float) -> void:
	draw_rect(r.grow(1.5), Color(edge, a))
	draw_rect(r, Color(c, a))
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x * 0.3, r.size.y), Color(c.lightened(0.12), a))
	if fl.a > 0.0:
		draw_rect(r, fl)

func _roof(at: Vector2, hw: float, h: float, c: Color, edge: Color, fl: Color, a: float) -> void:
	var pts := PackedVector2Array([at + Vector2(-hw - 6, 2), at + Vector2(-hw * 0.5, -h * 0.55), at + Vector2(0, -h), at + Vector2(hw * 0.5, -h * 0.55), at + Vector2(hw + 6, 2)])
	draw_colored_polygon(pts, Color(c.darkened(0.25), a))
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, Color(edge, a), 2.0, true)
	if fl.a > 0.0:
		draw_colored_polygon(pts, fl)

extends "res://scripts/prop.gd"
## The same fourteen silhouettes as the 3D world, in the local map layout.
## Anchor in world units, then draw in the illustrated props' pixel space.
const ANCHORS := {
	"town": Vector2(2.5, -2.5), "bamboo": Vector2(12, -6.2),
	"mountain": Vector2(0, -9), "marsh": Vector2(-16, -16),
	"valley": Vector2(0, 15.6), "dock": Vector2(-10, -21),
	"temple": Vector2(-15, -9.4), "firefly": Vector2(-2, 9),
	"cave": Vector2(0, 4), "cliff": Vector2(0, 13),
	"huashan": Vector2(-13, 0), "beggar": Vector2(0, -5.8),
	"tang": Vector2(0, 14), "kunlun": Vector2(5.5, -15.5)
}
const GOLD := Color("edb54b")
const RED := Color("b13228")
const IVORY := Color("fff2c9")
const JADE := Color("92ffec")
const INK := Color("212739")
var released := false
var fade := 0.0
var wheel: Node2D

func place(id: String) -> void:
	name = "Landmark"
	k = id
	position = ANCHORS[id] * U
	tall = {"town": 80, "firefly": 56, "marsh": 84, "bamboo": 98}.get(id, 128)
	p = {"w": 4.0}
	if k == "tang":
		wheel = Node2D.new()
		wheel.position.y = -92
		add_child(wheel)
		wheel.draw.connect(_wheel)
	if k == "valley":
		released = G.S.f.get("vboss", 0) != 0
		fade = 1.0 if Saga.dusk() or released else 0.0
	set_process(k in ["valley", "dock", "tang"])
	queue_redraw()

func _process(dt: float) -> void:
	t += dt
	if k == "dock":
		# Match the boat's phase, keeping the cached sail on the hull.
		position.y = ANCHORS.dock.y * U + sin(t * 1.3 - 7.0)
	elif k == "tang":
		wheel.rotation = t * 0.29
	elif k == "valley":
		var removed: bool = G.S.f.get("vboss", 0) != 0
		var next := move_toward(fade, 1.0 if Saga.dusk() or removed else 0.0, dt * 0.48)
		if next != fade or removed != released:
			released = removed
			fade = next
			queue_redraw()

func _draw() -> void:
	match k:
		"town": _lantern_crown()
		"bamboo": _mask(true)
		"mountain": _taiji()
		"marsh": _stinger()
		"valley": _seal()
		"dock": _sail()
		"temple": _pagoda()
		"firefly": _lotus()
		"cave": _geode()
		"cliff": _mask(false)
		"huashan": _swords()
		"beggar": _gourd()
		"tang":
			for s in [-1, 1]:
				_beam(Vector2(s * 34, -45), wheel.position, INK, 6)
		"kunlun": _snowflake()

func _beam(a: Vector2, end: Vector2, c: Color, w: float) -> void:
	draw_line(a, end, OL, w + 2.2, true)
	draw_line(a, end, c, w, true)

func _ring(c: Vector2, r: float, tint := GOLD) -> void:
	draw_arc(c, r, 0, TAU, 64, OL, 5.5, true)
	draw_arc(c, r, 0, TAU, 64, tint, 3.1, true)

func _lantern_crown() -> void:
	for s in [-1, 1]:
		orect(Rect2(s * 15 - 2, -38, 4, 32), RED)
	orect(Rect2(-23, -41, 46, 5), INK)
	_beam(Vector2(0, -39), Vector2(0, -71), GOLD, 4)
	for s in [-1, 1]:
		_beam(Vector2(0, -52), Vector2(s * 34, -43), GOLD, 1.7)
		_beam(Vector2(s * 34, -43), Vector2(s * 34, -33), GOLD, 1.7)
		_beam(Vector2(s * 17, -47), Vector2(s * 20, -26), GOLD, 1.5)
	for i in 7:
		var r := 13.0 if i == 6 else 5.8
		var c := Vector2([-35, -19, 19, 35, -19, 19, 0][i], [-30, -45, -45, -30, -23, -23, -59][i])
		draw_line(c, c + Vector2.DOWN * (r + 9), RED, 2.2)
		oell(c, r * 1.08, r, Color("f44421"))
		ell(c, r * 0.52, r * 0.94, Color("ff9244"))
		for s in [-1, 1]:
			orect(Rect2(c.x - r * 0.62, c.y + s * r - 1.3, r * 1.24, 2.6), GOLD)
	ocirc(Vector2(0, -78), 3, GOLD)

func _mask(wolf: bool) -> void:
	if wolf:
		# The two existing camp standards flank an open gateway.
		for s in [-1, 1]:
			_beam(Vector2(s * 39, -48), Vector2(s * 39, 0), Color("643517"), 5)
			orect(Rect2(s * 39 - 5, -5, 10, 6), INK)
			_beam(Vector2(s * 39, -29), Vector2(s * 24, -45), RED, 3)
		orect(Rect2(-51, -52, 102, 9), INK)
		draw_line(Vector2(-47, -47), Vector2(47, -47), GOLD, 1.7)
	var c := Vector2(0, -68 if wolf else -93)
	if not wolf:
		_beam(c, Vector2(0, -60), RED, 7)
	for s: float in [-1, 1]:
		var horn := PackedVector2Array([Vector2(s * 5, -12), Vector2(s * 29, -35), Vector2(s * 23, 0)]) if wolf else PackedVector2Array([Vector2(s * 9, -8), Vector2(s * 24, -13), Vector2(s * 34, -34), Vector2(s * 32, -6), Vector2(s * 22, 4)])
		draw_set_transform(c)
		opoly(horn, INK if wolf else RED)
		draw_line(Vector2(s * 17, -7), Vector2(s * 26, -23), GOLD, 2.5, true)
	draw_set_transform(c)
	opoly(PackedVector2Array([Vector2(-24, -8), Vector2(0, -20), Vector2(24, -8), Vector2(20, 9), Vector2(0, 25), Vector2(-20, 9)]), Color("ced8df") if wolf else IVORY)
	for s: float in [-1, 1]:
		if wolf:
			opoly(PackedVector2Array([Vector2(s * 19, -6), Vector2(s * 34, 13), Vector2(s * 22, 10), Vector2(s * 24, 19), Vector2(s * 9, 11)]), Color("a7b9c8"))
		else:
			draw_line(Vector2(s * 14, 5), Vector2(s * 5, 18), RED, 3, true)
		_beam(Vector2(s * 4, 3), Vector2(s * 18, -3), INK, 5)
		draw_line(Vector2(s * 7, 3), Vector2(s * 14, 0), GOLD if wolf else Color("b768ff"), 2, true)
	opoly(PackedVector2Array([Vector2(-6, 10), Vector2(6, 10), Vector2(0, 17)]), INK if wolf else RED)
	ocirc(Vector2(0, -10), 3.5, RED)

func _taiji() -> void:
	var c := Vector2(0, -90)
	for s in [-1, 1]:
		_beam(Vector2(s * 24, -45), c + Vector2(s * 20, 19), GOLD, 4)
	ocirc(c, 30, INK)
	_ring(c, 31)
	for i in 8:
		draw_set_transform(c, i * PI / 4)
		for j in 3:
			var y := -28 + j * 3
			draw_rect(Rect2(-7, y, 14, 1.8), GOLD)
			if not (i & (1 << j)):
				draw_rect(Rect2(-1.7, y, 3.4, 1.8), INK)
	draw_set_transform(c)
	draw_circle(Vector2.ZERO, 19, IVORY)
	var arc := PackedVector2Array()
	for i in 33:
		arc.append(Vector2.UP.rotated(-PI * i / 32) * 19)
	cpoly(arc, INK)
	for s in [-1, 1]:
		var eye := Vector2(0, 9.5 * s)
		draw_circle(eye, 9.5, INK if s > 0 else IVORY)
		draw_circle(eye, 3, IVORY if s > 0 else INK)
	_ring(Vector2.ZERO, 19)

func _stinger() -> void:
	var c := Vector2(0, -44)
	for i in 12:
		var a := 1.64 - i * 0.414
		var start := c + Vector2.RIGHT.rotated(a) * 31
		var end := c + Vector2.RIGHT.rotated(a - 0.414) * 31
		_beam(start, end, INK, 13 - 0.5 * i)
		ocirc(start, 5.6 - i * 0.26, GOLD)
		if i == 11:
			opoly(PackedVector2Array([end + Vector2(-6, -2), end + Vector2(5, -2), end + Vector2(13, 16)]), Color("df7aff"))
	_ring(c, 17)
	opoly(PackedVector2Array([c + Vector2(0, -15), c + Vector2(9, 0), c + Vector2(0, 14), c + Vector2(-9, 0)]), JADE)
	draw_line(c + Vector2(0, -11), c + Vector2(0, 11), Color.WHITE, 1.6)

func _seal() -> void:
	shadow(43, 12)
	orect(Rect2(-33, -78, 66, 77), Color("524b56"))
	for s in [-1, 1]:
		orect(Rect2(s * 30 - 1.5, -74, 3, 72), GOLD)
		for i in 4:
			var lit := 1.0 - smoothstep(i * 0.1 + (0.4 if s < 0 else 0.0), i * 0.1 + (0.4 if s < 0 else 0.0) + 0.3, fade)
			var rune := Color("80707a").lerp(IVORY, lit)
			var pt := Vector2(s * 19, -53 + i * 12)
			draw_string(preload("res://fonts/MaShanZheng.ttf"), pt + Vector2(-5.5, 4), "双玉合璧方启碑心"[i + (4 if s < 0 else 0)], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, rune)
	for y in [-80, -7]:
		orect(Rect2(-38, y, 76, 7), Color("85787d"))
		draw_line(Vector2(-34, y + 6), Vector2(34, y + 6), GOLD, 1.5)
	if released:
		return
	var hub := Vector2(0, -76)
	_ring(hub, 26)
	_ring(hub, 20)
	for i in 12:
		draw_set_transform(hub, i * TAU / 12)
		draw_line(Vector2(0, -20), Vector2(0, -26), JADE if i % 3 == 0 else GOLD, 2)
	draw_set_transform(Vector2.ZERO)
	orect(Rect2(-3, -112, 6, 36), RED)
	for i in 5:
		draw_line(Vector2(-4, -108 + i * 6), Vector2(4, -108 + i * 6), GOLD, 2)
	opoly(PackedVector2Array([Vector2(-7, -74), Vector2(7, -74), Vector2(4, -22), Vector2(0, -10), Vector2(-4, -22)]), Color("95bedc"))
	draw_line(hub, Vector2(0, -18), JADE, 2.4)
	for s in [-1, 1]:
		_beam(hub, hub + Vector2(s * 25, -9), GOLD, 4)
	ocirc(hub, 6, JADE)
	ocirc(Vector2(0, -112), 5, GOLD)

func _sail() -> void:
	draw_set_transform(Vector2(3, -7), 0.06)
	_beam(Vector2.ZERO, Vector2(0, -94), Color("7b4228"), 3)
	_beam(Vector2(-40, -2), Vector2(0, -88), GOLD, 1)
	opoly(PackedVector2Array([Vector2(0, -94), Vector2(27, -91), Vector2(0, -84)]), GOLD)
	for i in 6:
		var start := Vector2(-17 - i * 1.3, -17 - i * 9)
		var end := Vector2(35 - i * i * 0.63, -17 - i * 12)
		opoly(PackedVector2Array([start, end, end + Vector2(-1.2 * i, -12), start + Vector2(-1.3, -9)]), Color("c13b27"))
		draw_line(start - Vector2(2, 0), end + Vector2(2, 0), GOLD, 1.8, true)

func _lotus() -> void:
	ell(Vector2.ZERO, 49, 18, Color("124456"))
	for i in 12:
		ocirc(Vector2(cos(i * PI / 6) * 49, sin(i * PI / 6) * 17), 1.7, JADE)
	for i in 9:
		var idx := i / 2 + 1
		var a := (idx * (1 if i % 2 else -1) * 0.31) if i < 8 else 0.0
		draw_set_transform(Vector2(0, 4), a)
		var petal := PackedVector2Array([Vector2(0, 0), Vector2(-12, -13), Vector2(-11, -27), Vector2(0, -47), Vector2(11, -27), Vector2(12, -13)])
		opoly(petal, Color("ff83af") if absf(a) > 0.75 else Color("ffcae0"))
		draw_line(Vector2(0, -6), Vector2(0, -36), IVORY, 1.5, true)
	draw_set_transform(Vector2.ZERO)
	oell(Vector2(0, -10), 12, 7, GOLD)
	ocirc(Vector2(0, -25), 5, Color("ffefa2"))
	for i in 5:
		ocirc(Vector2(-8 + 4 * i, -11 + i % 2 * 2), 1.3, IVORY)

func _geode() -> void:
	shadow(38, 16)
	for i in 7:
		var j := 3 - i / 2
		var angle := j * 0.31 * (-1 if i % 2 else 1)
		draw_set_transform(Vector2(0, -6), angle)
		var h := 102 - j * 16
		var w := 16 - j * 2
		var tint := Color("b48aff") if j == 0 else Color("66deff")
		opoly(PackedVector2Array([Vector2(-w, 0), Vector2(-w, -h + 20), Vector2(0, -h), Vector2(w, -h + 20), Vector2(w, 0)]), tint)
		cpoly(PackedVector2Array([Vector2(0, -h + 2), Vector2(w, -h + 20), Vector2(0, -h + 29), Vector2(-w, -h + 20)]), Color("d5fcff"))
		draw_line(Vector2(0, -h + 28), Vector2(0, -7), Color.WHITE, 1.7)
		draw_line(Vector2(-w + 3, -h + 19), Vector2(-w + 3, -18), tint.lightened(0.48), 3.4)
	draw_set_transform(Vector2.ZERO)
	for i in 3:
		orect(Rect2(-18, -55 + i * 6, 36, 3), GOLD)
	for i in 7:
		ocirc(Vector2(-29 + i * 10, -3 + sin(i * 2) * 4), 9, Color("615574"))

func _swords() -> void:
	_ring(Vector2(0, -84), 23)
	for s in [-1, 1]:
		draw_set_transform(Vector2(s * 30, -46), -s * 0.67)
		orect(Rect2(-3, -24, 6, 25), INK)
		for i in 4:
			draw_line(Vector2(-4, -5 * i), Vector2(4, -5 * i), GOLD, 2)
		opoly(PackedVector2Array([Vector2(-6, -23), Vector2(-4, -80), Vector2(0, -94), Vector2(4, -80), Vector2(6, -23)]), Color("b4ddee"))
		draw_line(Vector2(0, -25), Vector2(0, -86), Color.WHITE, 2)
		orect(Rect2(-18, -25, 36, 4), GOLD)
		ocirc(Vector2(0, -23), 4, JADE)

func _gourd() -> void:
	_beam(Vector2(23, -34), Vector2(23, -124), Color("788945"), 6)
	for i in 6:
		draw_line(Vector2(18, -65 - 10 * i), Vector2(28, -65 - 10 * i), GOLD, 2)
	draw_set_transform(Vector2(-7, -80), 0.22)
	orect(Rect2(-5, -43, 10, 15), Color("794426"))
	ocirc(Vector2(0, -24), 14, GOLD)
	ocirc(Vector2(0, 5), 21, GOLD)
	draw_set_transform(Vector2(-7, -75), PI / 4)
	orect(Rect2(-9, -9, 18, 18), RED)
	draw_set_transform(Vector2.ZERO)
	_beam(Vector2(-13, -90), Vector2(24, -95), RED, 5)
	for i in 2:
		_beam(Vector2(24, -95), Vector2(30 + i * 9, -68 - i * 9), RED, 4)

# A separate cached canvas item spins without rebuilding the gear teeth.
func _wheel() -> void:
	for i in 18:
		wheel.draw_set_transform(Vector2.ZERO, i * TAU / 18)
		wheel.draw_rect(Rect2(-4, -34, 8, 9), OL)
		wheel.draw_rect(Rect2(-3, -33, 6, 8), GOLD)
		if i % 3 == 0:
			wheel.draw_line(Vector2.ZERO, Vector2(0, -24), INK, 7)
			wheel.draw_line(Vector2.ZERO, Vector2(0, -24), Color("cb75ff"), 2)
	wheel.draw_set_transform(Vector2.ZERO)
	for r in [20, 27]:
		wheel.draw_arc(Vector2.ZERO, r, 0, TAU, 48, INK, 6, true)
		wheel.draw_arc(Vector2.ZERO, r, 0, TAU, 48, GOLD, 3, true)
	wheel.draw_circle(Vector2.ZERO, 9, INK)
	wheel.draw_circle(Vector2.ZERO, 7, GOLD)
	wheel.draw_circle(Vector2.ZERO, 4, Color("db85ff"))

func _snowflake() -> void:
	var c := Vector2(0, -69)
	_beam(Vector2(0, -11), c, Color("71cfe8"), 5)
	_ring(c, 14, Color("5eafdb"))
	for i in 6:
		draw_set_transform(c, TAU * i / 6)
		_beam(Vector2.ZERO, Vector2(0, -48), Color("80dbff"), 5)
		for s in [-1, 1]:
			for j in 2:
				_beam(Vector2(0, -19 - j * 9), Vector2(s * (12 - 3 * j), -31 - 8 * j), Color("c7f4ff"), 3)
		draw_line(Vector2.ZERO, Vector2(0, -46), Color.WHITE, 1.4)
	draw_set_transform(c, PI / 4)
	orect(Rect2(-7, -7, 14, 14), JADE)

func _pagoda() -> void:
	shadow(30, 12)
	var y := 0.0
	for i in 5:
		var kk := 1.0 - i * 0.14
		var w := 3.3 * kk * U
		var hh := 1.54 * U * H
		orect(Rect2(-w / 2, y - hh, w, hh), C(0xe8dcc4))
		draw_rect(Rect2(-5, y - hh + 3, 10, hh - 3), C(0x6a2a1e))
		draw_rect(Rect2(-3, y - hh + 4, 6, hh - 6), Color("ffcf67"))
		draw_line(Vector2(0, y - hh + 4), Vector2(0, y - 1), OL, 1)
		y -= hh
		var rw := 2.9 * kk * U
		opoly(PackedVector2Array([Vector2(-rw, y + 2), Vector2(rw, y + 2), Vector2(rw * 0.5, y - 8), Vector2(-rw * 0.5, y - 8)]), C(0x3a3434))
		for side in [-1, 1]:
			var tip := Vector2(side * rw, y - 2)
			draw_line(Vector2(side * rw * 0.57, y + 2), tip, Color("d5a650"), 2, true)
			draw_line(tip, tip + Vector2.DOWN * 6, OL, 1)
			ocirc(tip + Vector2.DOWN * 7, 1.6, Color("ffce6a"))
		y -= 6
	for i in 4:
		draw_line(Vector2(i - 6, y - i * 4), Vector2(6 - i, y - i * 4), Color("edb54b"), 2)
	draw_line(Vector2(0, y), Vector2(0, y - 19), C(0xc89a3a), 2)

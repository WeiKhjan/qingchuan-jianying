extends Control
## The title screen in the 山水 look: a landscape painted on rice paper. A red
## sun with brush swirls in it, ranges of blue-grey mountains fading into mist
## one behind another, stone pillars, a river with lotus and reeds, and pines
## on the near bank. Mist, water and birds drift slowly.

const Prop := preload("res://scripts/prop.gd")
const PAPER_TOP := Color(0.94, 0.905, 0.83)
const PAPER_LOW := Color(0.91, 0.865, 0.77)
const INK := Color(0.13, 0.12, 0.11)
## far to near: how high the foot sits (of the height), the colour, how tall the peaks rise, a seed
const RANGES := [[0.5, Color(0.72, 0.76, 0.78), 0.3, 1.3], [0.58, Color(0.57, 0.63, 0.67), 0.26, 2.9],
	[0.67, Color(0.41, 0.48, 0.52), 0.17, 4.1], [0.76, Color(0.27, 0.32, 0.34), 0.09, 6.7]]

var t := 0.0
var _acc := 0.0
var pines: Array[Node2D] = []

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# the pines are the scenery's own, painted large
	for i in 3:
		var n := Node2D.new()
		n.set_script(Prop)
		add_child(n)
		n.setup("pine", {"s": [2.2, 1.5, 1.7][i], "seed": [17, 58, 203][i], "c": 0x3a6046})
		pines.append(n)
	resized.connect(_place)
	_place()

func _place() -> void:
	var k := size.y / 540.0
	var at := [Vector2(0.11, 0.97), Vector2(0.22, 0.99), Vector2(0.91, 0.98)]
	for i in pines.size():
		pines[i].position = Vector2(size.x * at[i].x, size.y * at[i].y)
		pines[i].scale = Vector2.ONE * k * (1.25 if i == 0 else 1.0)
	queue_redraw()

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	t += dt
	_acc += dt
	if _acc > 1.0 / 20.0:   # the drifting is slow: a few redraws a second are enough
		_acc = 0.0
		queue_redraw()

static func _h(i: float) -> float:
	var s := sin(i * 12.9898) * 43758.5453
	return s - floor(s)

## the height of a range at u (0..1 across), 0..1: steep peaks of different
## heights, lower in the middle so the title stands clear
func _ridge(u: float, s: float) -> float:
	var v := 0.08 + 0.04 * sin(u * 23.0 + s * 3.0)
	for i in 9:
		var c := (i + 0.2 + 0.6 * _h(s * 7.0 + i)) / 9.0
		var wd := 0.05 + 0.07 * _h(s * 3.0 + i * 1.3)
		var ht := 0.45 + 0.55 * _h(s * 5.0 + i * 2.1)
		var d := absf(u - c) / wd
		if d < 1.0:
			# a rounded summit on steep flanks, as painters draw them
			v = maxf(v, ht * pow(cos(d * PI * 0.5), 1.7) + 0.015 * sin(d * 9.0 + s))
	return clampf(v * (1.0 - 0.45 * exp(-pow((u - 0.5) / 0.14, 2.0))), 0.0, 1.0)

func _draw() -> void:
	var w := size.x
	var h := size.y
	# the paper
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([PAPER_TOP, PAPER_TOP, PAPER_LOW, PAPER_LOW]))
	_sun(Vector2(w * 0.84, h * 0.2), h * 0.105)
	_birds(Vector2(w * 0.72, h * 0.3), h)
	for i in RANGES.size():
		_range(RANGES[i], w, h, i)
		if i == 1:
			_pillars(w, h)
		_mist(h * (RANGES[i][0] + 0.02), h, i)
	_river(w, h)
	_bank(w, h)

func _sun(c: Vector2, r: float) -> void:
	# a soft glow, then the disc with a brush's uneven edge
	for k in 4:
		draw_circle(c, r * (1.5 - k * 0.1), Color(0.86, 0.42, 0.3, 0.04))
	var pts := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		pts.append(c + Vector2(cos(a), sin(a)) * r * (1.0 + 0.018 * sin(a * 7.0 + 1.3) + 0.012 * sin(a * 13.0)))
	draw_colored_polygon(pts, Color(0.79, 0.21, 0.16))
	# swirls of a darker red, turning very slowly
	for k in 4:
		var rr := r * (0.28 + 0.17 * k)
		var a0 := t * (0.05 + 0.02 * k) * (1.0 if k % 2 == 0 else -1.0) + k * 1.9
		draw_arc(c + Vector2(r * 0.06 * (k - 1.5), r * 0.04 * (k % 2)), rr, a0, a0 + PI * (1.0 + 0.2 * k), 30, Color(0.6, 0.12, 0.08, 0.5), r * 0.055, true)
	draw_arc(c, r * 0.98, -0.6, 1.9, 30, Color(0.95, 0.5, 0.36, 0.35), r * 0.05, true)

func _birds(c: Vector2, h: float) -> void:
	for i in 4:
		var p := c + Vector2(-h * 0.08 * i + fmod(t * 6.0 + i * 37.0, h * 0.6) - h * 0.1, h * 0.03 * sin(t * 0.5 + i) + i * h * 0.018)
		var s := h * (0.011 - i * 0.0012)
		var f := sin(t * 3.0 + i * 1.7) * 0.4
		draw_polyline(PackedVector2Array([p + Vector2(-s, -s * (0.3 + f)), p, p + Vector2(s, -s * (0.3 + f))]), Color(INK, 0.75), maxf(1.2, s * 0.25), true)

func _range(L: Array, w: float, h: float, i: int) -> void:
	var foot: float = h * L[0]
	var tall: float = h * L[2]
	var col: Color = L[1]
	var n := 180
	var ridge := PackedVector2Array()
	for j in n + 1:
		var u := float(j) / n
		ridge.append(Vector2(u * w, foot - tall * _ridge(u, L[3])))
	# washes fade into the mist below them
	var low := foot + h * 0.12
	for j in n:
		var a := ridge[j]
		var b := ridge[j + 1]
		draw_polygon(PackedVector2Array([a, b, Vector2(b.x, low), Vector2(a.x, low)]),
			PackedColorArray([col, col, Color(col, 0.0), Color(col, 0.0)]))
	# the ink of the ridge, heavier on the near ranges
	draw_polyline(ridge, Color(col.darkened(0.35), 0.75), 1.0 + i * 0.6, true)
	# 皴: short strokes down the slopes under the peaks
	for j in range(2, n - 2, 5):
		var a := ridge[j]
		if _h(j * 1.7 + i * 9.0) > 0.55 and a.y < foot - tall * 0.35:
			var d := (foot - a.y) * (0.25 + 0.3 * _h(j + i * 3.0))
			var lean := (ridge[j + 1].y - ridge[j - 1].y) * 0.8
			draw_line(a + Vector2(0, 2), a + Vector2(lean, d), Color(col.darkened(0.3), 0.35), 1.0 + i * 0.4, true)

func _pillars(w: float, h: float) -> void:
	# tall stone pillars standing out of the mist in the middle distance
	var col := Color(0.48, 0.54, 0.57)
	for i in 5:
		var x := w * (0.05 + 0.21 * i + 0.05 * _h(i * 3.1))
		if absf(x - w * 0.5) < w * 0.15:
			continue   # leave the middle clear behind the menu
		var foot := h * 0.7
		var top := foot - h * (0.22 + 0.14 * _h(i * 7.3))
		var hw := w * (0.014 + 0.01 * _h(i * 5.0))
		var lean := hw * (_h(i * 2.2) - 0.5) * 1.6
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		# the left side, foot to top, then the right side back down: waisted, with a rounded head
		for j in 11:
			var f := j / 10.0
			var wd := hw * (1.05 - 0.25 * sin(f * PI * 0.9) + 0.18 * sin(f * 11.0 + i)) * (1.0 - pow(f, 6.0) * 0.6)
			pts.append(Vector2(x + lean * f - wd, lerpf(foot, top, f)))
			cols.append(Color(col, 0.15 + 0.85 * f))
		for j in 11:
			var f := 1.0 - j / 10.0
			var wd := hw * (1.05 - 0.25 * sin(f * PI * 0.9) + 0.18 * sin(f * 9.0 + i * 2.0)) * (1.0 - pow(f, 6.0) * 0.6)
			pts.append(Vector2(x + lean * f + wd, lerpf(foot, top, f)))
			cols.append(Color(col.darkened(0.12), 0.15 + 0.85 * f))
		draw_polygon(pts, cols)
		draw_polyline(pts.slice(3, 19), Color(col.darkened(0.35), 0.55), 1.2, true)
		# the cracks down its face
		for j in 3:
			var cx := x + lean * 0.7 + hw * (_h(i * 3.0 + j) - 0.5) * 1.2
			draw_line(Vector2(cx, top + (foot - top) * 0.12), Vector2(cx + hw * 0.2, top + (foot - top) * (0.4 + 0.2 * j)), Color(col.darkened(0.35), 0.4), 1.0, true)
		# a small pine clinging to its head
		var pc := Vector2(x + lean + hw * 0.5, top + hw * 0.1)
		draw_line(pc + Vector2(-hw * 0.4, hw * 0.4), pc, Color(0.2, 0.2, 0.18, 0.8), 1.2, true)
		draw_set_transform(pc, 0, Vector2(1, 0.38))
		draw_circle(Vector2.ZERO, hw * 0.85, Color(0.29, 0.37, 0.35))
		draw_set_transform(Vector2.ZERO)

func _mist(y: float, h: float, i: int) -> void:
	var w := size.x
	var band := h * 0.06
	var dx := fmod(t * (4.0 + i * 2.0), w)
	for k in 3:
		# a long soft bank of mist, thickest in its middle and gone at both ends
		var wid := w * 0.7
		var x0 := fposmod(dx + k * w * 0.5 + i * w * 0.2, w + wid) - wid
		var cl := Color(PAPER_TOP, 0.0)
		var yy := y + sin(k * 2.0 + i) * band * 0.5
		for j in 8:
			var f0 := j / 8.0
			var f1 := (j + 1) / 8.0
			var a0 := Color(PAPER_TOP, 0.55 * sin(f0 * PI))
			var a1 := Color(PAPER_TOP, 0.55 * sin(f1 * PI))
			var xa := x0 + wid * f0
			var xb := x0 + wid * f1
			draw_polygon(PackedVector2Array([Vector2(xa, yy - band), Vector2(xb, yy - band), Vector2(xb, yy), Vector2(xa, yy)]), PackedColorArray([cl, cl, a1, a0]))
			draw_polygon(PackedVector2Array([Vector2(xa, yy), Vector2(xb, yy), Vector2(xb, yy + band), Vector2(xa, yy + band)]), PackedColorArray([a0, a1, cl, cl]))

func _river(w: float, h: float) -> void:
	# the water, between the mountains' feet and the near bank
	var top := PackedVector2Array()
	var bot := PackedVector2Array()
	for j in 41:
		var u := j / 40.0
		top.append(Vector2(u * w, h * (0.8 + 0.015 * sin(u * 6.0 + 0.7))))
		bot.append(Vector2(u * w, h * (0.9 - 0.04 * sin(u * 3.2 + 0.3))))
	var water := Color(0.55, 0.69, 0.76)
	for j in 40:
		draw_polygon(PackedVector2Array([top[j], top[j + 1], bot[j + 1], bot[j]]),
			PackedColorArray([water.lightened(0.25), water.lightened(0.25), water, water]))
	# ripples: pale strokes drifting downstream
	for i in 26:
		var u := fmod(_h(i * 2.3) + t * 0.008 * (1.0 + _h(i)), 1.0)
		var v := _h(i * 4.7)
		var y := lerpf(top[int(u * 40)].y, bot[int(u * 40)].y, 0.15 + 0.7 * v)
		var len := w * (0.02 + 0.03 * _h(i * 9.1))
		draw_line(Vector2(u * w, y), Vector2(u * w + len, y), Color(1, 1, 1, 0.5), 1.4, true)
	# lotus: pads and a few flowers
	for i in 9:
		var x := w * (0.32 + 0.4 * _h(i * 6.1))
		if absf(x - w * 0.5) < w * 0.1:
			x += w * 0.2 * signf(x - w * 0.5 + 0.01)
		var y := h * (0.84 + 0.05 * _h(i * 3.3))
		var r := h * (0.016 + 0.01 * _h(i * 1.9))
		draw_set_transform(Vector2(x, y), 0, Vector2(1, 0.4))
		draw_circle(Vector2.ZERO, r + 1.2, Color(0.25, 0.33, 0.24))
		draw_circle(Vector2.ZERO, r, Color(0.43, 0.56, 0.38))
		draw_set_transform(Vector2.ZERO)
		if _h(i * 8.8) > 0.55:
			var fp := Vector2(x + r * 0.3, y - r * 0.5)
			for k in 3:
				var a := -PI * 0.5 + (k - 1) * 0.6
				draw_line(fp, fp + Vector2(cos(a), sin(a)) * r * 0.9, Color(0.9, 0.55, 0.62), r * 0.45, true)

func _bank(w: float, h: float) -> void:
	# the near bank, a sage wash with dry strokes of grass and a few reeds
	var edge := PackedVector2Array()
	for j in 41:
		var u := j / 40.0
		edge.append(Vector2(u * w, h * (0.89 - 0.05 * sin(u * 3.2 + 0.3) + 0.012 * sin(u * 17.0))))
	var sage := Color(0.66, 0.71, 0.55)
	for j in 40:
		draw_polygon(PackedVector2Array([edge[j], edge[j + 1], Vector2(edge[j + 1].x, h), Vector2(edge[j].x, h)]),
			PackedColorArray([sage.lightened(0.08), sage.lightened(0.08), sage.darkened(0.06), sage.darkened(0.06)]))
	draw_polyline(edge, Color(INK, 0.45), 1.6, true)
	for i in 70:
		var u := _h(i * 1.37)
		var e := edge[int(u * 40)]
		var p := Vector2(u * w, lerpf(e.y + 6, h, _h(i * 2.9)))
		var s := h * 0.012
		var c := Color(0.22, 0.28, 0.22, 0.75)
		draw_line(p, p + Vector2(-s * 0.5, -s * 1.4), c, 1.3, true)
		draw_line(p, p + Vector2(s * 0.2, -s * 1.8), c, 1.3, true)
		draw_line(p, p + Vector2(s * 0.8, -s * 1.2), c, 1.3, true)
	# reeds at the water's edge, bending in the wind
	for i in 14:
		var u := 0.3 + 0.65 * _h(i * 4.4)
		if absf(u - 0.5) < 0.3:
			continue
		var e := edge[int(u * 40)]
		var sway := sin(t * 0.9 + i) * h * 0.006
		var tip := e + Vector2(sway + h * 0.01 * (_h(i) - 0.5), -h * (0.06 + 0.04 * _h(i * 7.0)))
		draw_line(e, tip, Color(0.33, 0.33, 0.24, 0.85), 1.4, true)
		draw_line(tip, tip + Vector2(sway * 0.6, -h * 0.018), Color(0.5, 0.38, 0.26, 0.9), 3.0, true)

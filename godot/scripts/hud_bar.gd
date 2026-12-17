class_name HudBar
extends Control
## The hero's vitals, or a boss's, drawn by hand: slanted bars with a sheen, a pale
## trail where health was just lost, and a round seal that carries the level and
## fills its rim with experience. Also the shaded round button the touch pad uses.

const GOLD := Color(0.95, 0.78, 0.42)
const INK := Color(0.045, 0.03, 0.04)

var boss := false
var hp := 1.0
var mhp := 1.0
var qi := 0.0
var mqi := 1.0
var xp := 0.0          # 0..1 towards the next level
var lv := 1
var line := ""         # the small line under the bars (silver, salves)
var sg := 0.0          # a boss's 气绝 bar, 0..1
var dazed := false
var marks := [0.3, 0.6]   # where a boss changes

var _lag := 1.0
var _was := 1.0
var _flash := 0.0
var _heal := 0.0
var _t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 40 if boss else 88)

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_t += dt
	var f := clampf(hp / maxf(1.0, mhp), 0.0, 1.0)
	if f < _was - 0.001:
		_flash = 1.0
	elif f > _was + 0.001:
		_heal = 1.0
	_was = f
	_flash = maxf(0.0, _flash - dt * 3.5)
	_heal = maxf(0.0, _heal - dt * 2.0)
	# the pale trail waits a moment, then drains after the red
	_lag = f if _lag < f else maxf(f, _lag - dt * (0.12 if _flash > 0.3 else 0.5))
	queue_redraw()

# ---------------------------------------------------------------- pieces
static func slab(x: float, y: float, w: float, h: float, sl: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x + sl, y), Vector2(x + w, y), Vector2(x + w - sl, y + h), Vector2(x, y + h)])

## a slanted bar filled from the left with a top-to-bottom gradient
static func fill(ci: CanvasItem, x: float, y: float, w: float, h: float, sl: float, f: float, top: Color, mid: Color, bot: Color) -> void:
	if f <= 0.002:
		return
	var fw := (w - sl) * clampf(f, 0.0, 1.0)
	for band in 2:
		var t0 := band * 0.5
		var t1 := t0 + 0.5
		var c0 := top if band == 0 else mid
		var c1 := mid if band == 0 else bot
		var l0 := x + sl * (1.0 - t0)
		var l1 := x + sl * (1.0 - t1)
		ci.draw_polygon(PackedVector2Array([Vector2(l0, y + h * t0), Vector2(l0 + fw, y + h * t0), Vector2(l1 + fw, y + h * t1), Vector2(l1, y + h * t1)]),
			PackedColorArray([c0, c0, c1, c1]))

static func frame(ci: CanvasItem, x: float, y: float, w: float, h: float, sl: float, rim: Color) -> void:
	# a soft shadow, the dark bed, then the gold edge
	ci.draw_colored_polygon(slab(x - 2, y + 2, w + 4, h + 3, sl), Color(0, 0, 0, 0.35))
	ci.draw_colored_polygon(slab(x - 2, y - 2, w + 4, h + 4, sl), Color(INK, 0.92))
	var o := slab(x - 2, y - 2, w + 4, h + 4, sl)
	o.append(o[0])
	ci.draw_polyline(o, rim, 1.6, true)

static func diamond(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), col)

## A round button with depth: shadow, metal rim, a domed face lit from above.
static func orb(ci: CanvasItem, c: Vector2, r: float, rim: Color, c_in: Color, c_out: Color, on: bool, a := 1.0) -> void:
	if on:
		r *= 0.92
	ci.draw_circle(c + Vector2(0, r * 0.1), r + 4.0, Color(0, 0, 0, 0.32 * a), true, -1.0, true)
	ci.draw_circle(c, r + 3.0, Color(0, 0, 0, 0.6 * a), true, -1.0, true)
	ci.draw_circle(c, r, Color(rim.darkened(0.35), a), true, -1.0, true)
	ci.draw_arc(c, r - 1.5, PI * 1.05, PI * 1.95, 40, Color(rim.lightened(0.35), a), 3.0, true)   # light catching the top of the rim
	ci.draw_arc(c, r - 1.5, PI * 0.1, PI * 0.9, 40, Color(rim.darkened(0.1), a), 3.0, true)
	var inner := r - 3.5
	for i in 7:
		var t := i / 6.0
		var col := c_out.lerp(c_in, t)
		if on:
			col = col.lightened(0.22)
		ci.draw_circle(c + Vector2(0, -inner * 0.2) * t, inner * (1.0 - t * 0.72), Color(col, a * (0.8 + 0.2 * t)), true, -1.0, true)
	ci.draw_arc(c, inner * 0.86, PI * 1.18, PI * 1.82, 32, Color(1, 1, 1, 0.16 * a), maxf(2.0, r * 0.07), true)   # the gloss
	ci.draw_arc(c, inner - 1.0, 0, TAU, 48, Color(0, 0, 0, 0.35 * a), 1.5, true)

func _text(f: Font, t: String, c: Vector2, fs: int, col: Color, ol := 4) -> void:
	var sz := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var p := c + Vector2(-sz.x * 0.5, sz.y * 0.3)
	if ol > 0:
		draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ol, Color(0, 0, 0, 0.75 * col.a))
	draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

# ---------------------------------------------------------------- drawing
func _draw() -> void:
	if boss:
		_draw_boss()
	else:
		_draw_hero()

func _draw_hero() -> void:
	var font := get_theme_default_font()
	var f := clampf(hp / maxf(1.0, mhp), 0.0, 1.0)
	var low := f < 0.25 and f > 0.0
	var pulse := 0.5 + 0.5 * sin(_t * 7.0)
	var x0 := 58.0
	var w := size.x - x0 - 4.0
	# a dark wash behind it all that fades out to the right, so the bars read on any ground
	draw_polygon(PackedVector2Array([Vector2(20, 4), Vector2(size.x + 30, 4), Vector2(size.x + 30, 84), Vector2(20, 84)]),
		PackedColorArray([Color(INK, 0.55), Color(INK, 0.0), Color(INK, 0.0), Color(INK, 0.55)]))
	# 气血
	var y := 12.0
	var h := 22.0
	frame(self, x0, y, w, h, 9.0, Color(1.0, 0.35, 0.25, 0.6 + 0.4 * pulse) if low else Color(GOLD, 0.85))
	fill(self, x0, y, w, h, 9.0, _lag, Color(1.0, 0.96, 0.84), Color(0.95, 0.82, 0.62), Color(0.85, 0.66, 0.42))
	var hot := 0.25 * pulse if low else 0.0
	fill(self, x0, y, w, h, 9.0, f, Color(1.0, 0.56 + hot, 0.42 + hot), Color(0.86, 0.2 + hot, 0.14), Color(0.5, 0.06, 0.07))
	fill(self, x0 + 2, y + 1.5, w - 4, h * 0.38, 4.0, f, Color(1, 1, 1, 0.34), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.02))
	if _flash > 0.0:
		fill(self, x0, y, w, h, 9.0, f, Color(1, 1, 1, _flash * 0.7), Color(1, 1, 1, _flash * 0.7), Color(1, 1, 1, _flash * 0.5))
	if _heal > 0.0:
		fill(self, x0, y, w, h, 9.0, f, Color(0.6, 1.0, 0.7, _heal * 0.5), Color(0.6, 1.0, 0.7, _heal * 0.3), Color(0.6, 1.0, 0.7, 0.0))
	for i in [1, 2, 3]:
		var tx: float = x0 + (w - 9.0) * i / 4.0
		draw_line(Vector2(tx + 9.0, y), Vector2(tx, y + h), Color(0, 0, 0, 0.28), 1.5, true)
	_text(font, "%d / %d" % [ceili(hp), int(mhp)], Vector2(x0 + w * 0.5 + 4.0, y + h * 0.5), 17, Color(1.0, 0.97, 0.9))
	diamond(self, Vector2(x0 + w + 1.0, y + h * 0.5 - 2.0), 5.0, GOLD)
	# 内力
	var qy := y + h + 9.0
	var qw := w * 0.84
	var qh := 12.0
	var qf := clampf(qi / maxf(1.0, mqi), 0.0, 1.0)
	frame(self, x0 - 4.0, qy, qw, qh, 6.0, Color(0.55, 0.8, 1.0, 0.7))
	var sh := 0.5 + 0.5 * sin(_t * 2.6)
	fill(self, x0 - 4.0, qy, qw, qh, 6.0, qf, Color(0.66, 0.9, 1.0), Color(0.16, 0.45, 0.82).lerp(Color(0.3, 0.68, 1.0), sh), Color(0.06, 0.2, 0.5))
	fill(self, x0 - 2.0, qy + 1.0, qw - 4, qh * 0.4, 3.0, qf, Color(1, 1, 1, 0.4), Color(1, 1, 1, 0.15), Color(1, 1, 1, 0.0))
	if qf > 0.03:
		# a glint that runs along the inner strength
		var gx := x0 + fmod(_t * 0.45, 1.0) * (qw - 6.0) * qf
		draw_line(Vector2(gx + 5.0, qy + 1.0), Vector2(gx, qy + qh - 1.0), Color(1, 1, 1, 0.5), 2.0, true)
	_text(font, "%s %d" % [Lang.t("内力"), ceili(qi)], Vector2(x0 + qw * 0.5, qy + qh * 0.5), 13, Color(0.92, 0.97, 1.0), 3)
	if line != "":
		var p := Vector2(x0 + 12.0, qy + qh + 22.0)
		draw_string_outline(font, p, line, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 5, Color(0, 0, 0, 0.7))
		draw_string(font, p, line, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1.0, 0.88, 0.6))
	# the seal: level in the middle, experience running round the rim
	var c := Vector2(36, 40)
	draw_circle(c + Vector2(0, 3), 37, Color(0, 0, 0, 0.4), true, -1.0, true)
	draw_circle(c, 36, INK, true, -1.0, true)
	draw_arc(c, 33.0, 0, TAU, 64, Color(0.4, 0.3, 0.16), 5.0, true)
	if xp > 0.005:
		draw_arc(c, 33.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(xp, 0.0, 1.0), 64, Color(1.0, 0.86, 0.45), 5.0, true)
	draw_arc(c, 36.0, 0, TAU, 64, Color(GOLD, 0.9), 1.5, true)
	for i in 7:
		var t := i / 6.0
		draw_circle(c + Vector2(0, -5) * t, 29.5 * (1.0 - t * 0.75), Color(0.05, 0.07, 0.1).lerp(Color(0.2, 0.42, 0.46), t), true, -1.0, true)
	draw_arc(c, 24.0, PI * 1.2, PI * 1.8, 24, Color(1, 1, 1, 0.14), 3.0, true)
	_text(font, str(lv), c + Vector2(0, 1), 34 if lv < 10 else 28, Color(1.0, 0.93, 0.76), 6)

func _draw_boss() -> void:
	var f := clampf(hp / maxf(1.0, mhp), 0.0, 1.0)
	var w := size.x - 24.0
	var x0 := 12.0
	var y := 6.0
	var h := 16.0
	frame(self, x0, y, w, h, 8.0, Color(GOLD, 0.9))
	fill(self, x0, y, w, h, 8.0, _lag, Color(1.0, 0.96, 0.84), Color(0.95, 0.82, 0.62), Color(0.85, 0.66, 0.42))
	fill(self, x0, y, w, h, 8.0, f, Color(1.0, 0.62, 0.4), Color(0.8, 0.16, 0.2), Color(0.42, 0.04, 0.12))
	fill(self, x0 + 2, y + 1.5, w - 4, h * 0.38, 4.0, f, Color(1, 1, 1, 0.32), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.0))
	if _flash > 0.0:
		fill(self, x0, y, w, h, 8.0, f, Color(1, 1, 1, _flash * 0.6), Color(1, 1, 1, _flash * 0.6), Color(1, 1, 1, _flash * 0.4))
	for m in marks:
		# where the next stage begins: bright until it is passed
		var mx: float = x0 + 4.0 + (w - 8.0) * float(m)
		var on: bool = f > float(m)
		draw_line(Vector2(mx + 4.0, y - 3.0), Vector2(mx - 4.0, y + h + 3.0), Color(1.0, 0.95, 0.8, 0.95 if on else 0.3), 2.0, true)
		diamond(self, Vector2(mx + 5.0, y - 5.0), 4.0, Color(GOLD, 1.0 if on else 0.35))
	diamond(self, Vector2(x0 + 2.0, y + h * 0.5), 8.0, GOLD)
	diamond(self, Vector2(x0 + w - 2.0, y + h * 0.5), 8.0, GOLD)
	diamond(self, Vector2(x0 + 2.0, y + h * 0.5), 4.0, Color(0.5, 0.08, 0.1))
	diamond(self, Vector2(x0 + w - 2.0, y + h * 0.5), 4.0, Color(0.5, 0.08, 0.1))
	# 气绝
	var sw := w * 0.6
	var sx := x0 + (w - sw) * 0.5
	var sy := y + h + 7.0
	draw_colored_polygon(slab(sx - 1, sy - 1, sw + 2, 7, 3.0), Color(INK, 0.8))
	var pulse := 0.6 + 0.4 * sin(_t * 12.0)
	fill(self, sx, sy, sw, 5.0, 3.0, 1.0 if dazed else sg, Color(1, 1, 1, pulse) if dazed else Color(1.0, 0.95, 0.6), Color(1.0, 0.82, 0.25), Color(0.8, 0.5, 0.1))

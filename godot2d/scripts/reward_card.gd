class_name RewardCard
extends Button
## One choice in 同道共战 (a reward after a wave, or a sect at the start), read at a
## glance: a big picture, the name, one short tag, and for a step up on a known art,
## the stages it climbs. Shared with godot2d (same file).

const Icons := preload("res://scripts/combat_icons.gd")
const GOLD := Color("f3cf7a")
const NEW_C := Color("e2483a")
const UP_C := Color("7dff9a")

var kind := "art"          # art, up, gear, sect
var icon_id := ""          # a combat icon id, or "" to draw `seal` instead
var seal := ""             # a character in the ring when there is no picture
var title := ""
var tag := ""
var col := GOLD            # the ring and tag colour (sect colour, rarity colour)
var lv_from := 0           # for "up": the stage now and the stage after
var lv_to := 0
var stars := 0             # for gear: its rarity, 1..4
var key_hint := ""         # "1", "2"... shown in a corner on a keyboard
var foot := "新武学"        # under a new art (the caller passes it translated)
## 2D's 山水 look: cards drawn on rice paper in ink (3D never sets it)
static var paper := false
const PAPER := Color(0.93, 0.89, 0.8)
const INK := Color(0.14, 0.12, 0.1)

func setup(o: Dictionary) -> RewardCard:
	for k in o:
		set(k, o[k])
	text = ""
	if seal == "" and not Icons.CELLS.has(icon_id):
		seal = icon_id.left(1)     # a weapon art: its weapon's character
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	restyle()
	tooltip_text = title + ("\n" + tag if tag != "" else "")
	return self

## a colour deep enough to read on paper
static func deep(c: Color) -> Color:
	if c.get_luminance() < 0.35:
		return c
	return Color.from_hsv(c.h, minf(1.0, c.s * 1.1), clampf(c.v * 0.55, 0.28, 0.52), c.a) if c.s > 0.28 else Color(INK, c.a)

func restyle() -> void:
	var base := StyleBoxFlat.new()
	base.bg_color = Color(PAPER, 0.97) if paper else Color(0.09, 0.06, 0.05, 0.94)
	base.border_color = Color(deep(col), 0.8) if paper else Color(col, 0.55)
	base.set_border_width_all(2)
	base.set_corner_radius_all(14)
	var hot := base.duplicate() as StyleBoxFlat
	hot.bg_color = Color(1.0, 0.97, 0.9) if paper else Color(0.2, 0.11, 0.06, 0.97)
	hot.border_color = Color(0.72, 0.19, 0.15) if paper else GOLD
	hot.set_border_width_all(4)
	add_theme_stylebox_override("normal", base)
	add_theme_stylebox_override("hover", hot)
	add_theme_stylebox_override("pressed", hot)
	add_theme_stylebox_override("focus", hot)
	add_theme_stylebox_override("disabled", base)
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	var f := get_theme_default_font()
	var fb: Font = get_theme_font("font") if has_theme_font("font") else f
	# The picture in a ring.
	var r := minf(w * 0.3, h * 0.2)
	var c := Vector2(w * 0.5, h * 0.06 + r + 4.0)
	draw_circle(c, r, Color(col.r * 0.2, col.g * 0.2, col.b * 0.2, 0.96))
	draw_arc(c, r - 1.5, 0.0, TAU, 56, deep(col) if paper else col, maxf(2.0, r * 0.07), true)
	if icon_id != "" and Icons.CELLS.has(icon_id):
		Icons.paint(self, icon_id, c, r * 1.72)
	else:
		var fs := int(r * 1.0)
		var sw := fb.get_string_size(seal, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string_outline(fb, Vector2(c.x - sw * 0.5, c.y + fs * 0.36), seal, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.6))
		draw_string(fb, Vector2(c.x - sw * 0.5, c.y + fs * 0.36), seal, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col.lightened(0.35))
	# A badge on the ring: 新 for a new art, +N for a step up.
	if kind == "art":
		_badge(c + Vector2(r * 0.78, -r * 0.78), r * 0.34, "新", NEW_C, fb)
	elif kind == "up":
		_badge(c + Vector2(r * 0.78, -r * 0.78), r * 0.34, "+%d" % (lv_to - lv_from), Color("2f9a52"), fb)
	# The name, shrunk to fit.
	var ty := c.y + r + maxf(h * 0.11, 22.0)
	_centred(fb, title, ty, maxi(17, int(h * 0.085)), w * 0.9, INK if paper else Color("fff1d6"))
	# One short line under it.
	if tag != "":
		_centred(f, tag, ty + maxf(h * 0.08, 19.0), maxi(14, int(h * 0.055)), w * 0.92, deep(col) if paper else col.lightened(0.25))
	# What it brings, drawn rather than written.
	var by := h - h * 0.11
	if kind == "up":
		var n := 10
		var gap := w * 0.8 / n
		var x0 := w * 0.1 + gap * 0.5
		var pr := minf(gap * 0.34, h * 0.022)
		for i in n:
			var p := Vector2(x0 + i * gap, by)
			var stage := i + 1
			if stage <= lv_from:
				_diamond(p, pr, GOLD)
			elif stage <= lv_to:
				draw_circle(p, pr * 1.9, Color(UP_C, 0.22))
				_diamond(p, pr * 1.15, UP_C)
			else:
				_diamond(p, pr, Color(INK, 0.2) if paper else Color(1, 1, 1, 0.16))
	elif kind == "gear" and stars > 0:
		var s := "★".repeat(stars)
		_centred(fb, s, by + h * 0.02, int(h * 0.06), w * 0.9, deep(col) if paper else col)
	elif kind == "art":
		_centred(fb, foot, by + h * 0.02, int(h * 0.05), w * 0.9, Color(NEW_C, 0.95) if paper else Color(NEW_C, 0.95).lightened(0.25))
	if key_hint != "":
		draw_string(f, Vector2(10, 8 + h * 0.06), key_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.055), Color(INK, 0.5) if paper else Color(1, 1, 1, 0.45))

func _badge(p: Vector2, br: float, s: String, k: Color, fb: Font) -> void:
	draw_circle(p, br, k)
	draw_arc(p, br, 0.0, TAU, 32, Color(1, 0.95, 0.85), maxf(1.5, br * 0.12), true)
	var fs := int(br * (1.15 if s.length() == 1 else 0.95))
	var sw := fb.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(fb, Vector2(p.x - sw * 0.5, p.y + fs * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)

func _diamond(p: Vector2, r: float, k: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), k)

func _centred(fnt: Font, s: String, y: float, fs: int, maxw: float, k: Color) -> void:
	var sw := fnt.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if sw > maxw and sw > 0.0:
		fs = maxi(9, int(fs * maxw / sw))
		sw = fnt.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := (size.x - sw) * 0.5
	if not paper:
		draw_string_outline(fnt, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.55))
	draw_string(fnt, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, k)

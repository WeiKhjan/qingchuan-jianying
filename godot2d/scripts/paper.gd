class_name Paper
## The 山水 look for menus and overlays: their panels become rice paper with an
## inked border, their writing goes to ink (a coloured word keeps its colour,
## deep enough to read on paper), and buttons become paper with an ink line,
## or a red seal for the main choice. Each control remembers how it looked, so
## switching back to 卡通 puts everything back.

const PAPER := Color(0.93, 0.89, 0.8)
const INK := Color(0.14, 0.12, 0.1)
const SEAL := Color(0.72, 0.19, 0.15)
const LBL_COLS := ["font_color", "font_shadow_color", "font_outline_color"]
const RT_COLS := ["default_color", "font_shadow_color", "font_outline_color"]
const BTN_COLS := ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_outline_color", "icon_normal_color"]
const BTN_BOX := ["normal", "hover", "pressed", "disabled", "focus"]
const EDIT_COLS := ["font_color", "font_placeholder_color", "caret_color", "font_outline_color"]
const EDIT_BOX := ["normal", "focus", "read_only"]

## the colour a word takes on paper
static func ink_of(c: Color) -> Color:
	if c.a < 0.01 or c.get_luminance() < 0.35:
		return c
	if c.s > 0.28:
		return Color.from_hsv(c.h, minf(1.0, c.s * 1.1), clampf(c.v * 0.55, 0.28, 0.52), c.a)
	return Color(INK, c.a)

static func apply(n: Node, on: bool) -> void:
	if n is RewardCard:
		(n as RewardCard).restyle()
		return
	if n is GearStrip:              # draws its own paper; it has no box of a button
		(n as GearStrip).queue_redraw()
		return
	if n is Control:
		_one(n as Control, on)
	for c in n.get_children():
		apply(c, on)

static func _one(c: Control, on: bool) -> void:
	if on == bool(c.get_meta("paper", false)):
		return
	var cols: Array = []
	var boxes: Array = []
	if c is Label:
		cols = LBL_COLS
	elif c is RichTextLabel:
		cols = RT_COLS
	elif c is Button:
		cols = BTN_COLS
		boxes = BTN_BOX
	elif c is LineEdit:
		cols = EDIT_COLS
		boxes = EDIT_BOX
	elif c is PanelContainer:
		boxes = ["panel"]
	else:
		return
	if not on:
		_restore(c, cols, boxes)
		return
	# remember what it had of its own, then paint it on paper
	var pre := {}
	for k in cols:
		pre["c:" + k] = c.get_theme_color(k) if c.has_theme_color_override(k) else null
	for k in boxes:
		pre["b:" + k] = c.get_theme_stylebox(k) if c.has_theme_stylebox_override(k) else null
	c.set_meta("paper_pre", pre)
	c.set_meta("paper", true)
	if c is Label:
		c.add_theme_color_override("font_color", ink_of(c.get_theme_color("font_color")))
		c.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		c.add_theme_color_override("font_outline_color", Color(PAPER, 0.0))
	elif c is RichTextLabel:
		var rt := c as RichTextLabel
		rt.add_theme_color_override("default_color", ink_of(rt.get_theme_color("default_color")))
		rt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		rt.add_theme_color_override("font_outline_color", Color(PAPER, 0.0))
		if rt.bbcode_enabled and rt.text.contains("[color="):
			var was := rt.text
			rt.text = _ink_bb(was)
			c.set_meta("paper_txt", [was, rt.text])
	elif c is Button:
		_button(c as Button)
	elif c is LineEdit:
		for k in ["font_color", "caret_color"]:
			c.add_theme_color_override(k, INK)
		c.add_theme_color_override("font_placeholder_color", Color(INK, 0.45))
		c.add_theme_color_override("font_outline_color", Color(PAPER, 0.0))
		var src := c.get_theme_stylebox("normal")
		c.add_theme_stylebox_override("normal", _box(src, Color(1, 1, 1, 0.55), Color(INK, 0.6), 1.5))
		c.add_theme_stylebox_override("focus", _box(src, Color(1, 1, 1, 0.7), SEAL, 2.0))
		c.add_theme_stylebox_override("read_only", _box(src, Color(INK, 0.05), Color(INK, 0.3), 1.0))
	elif c is PanelContainer:
		var src := c.get_theme_stylebox("panel")
		if src is StyleBoxFlat and (src as StyleBoxFlat).bg_color.a > 0.4 and (src as StyleBoxFlat).bg_color.get_luminance() < 0.35:
			var p := _box(src, Color(PAPER, 0.97), Color(INK, 0.8), 2.0)
			p.shadow_color = Color(0, 0, 0, 0.22)
			p.shadow_size = 8
			c.add_theme_stylebox_override("panel", p)

static func _button(b: Button) -> void:
	var src := b.get_theme_stylebox("normal")
	var seal := false
	var danger := false
	if src is StyleBoxFlat:
		var f := src as StyleBoxFlat
		seal = f.bg_color.a > 0.5 and f.bg_color.r > f.bg_color.g + 0.25
		danger = not seal and f.border_color.r > f.border_color.g + 0.3 and f.border_color.a > 0.5
	var fg := PAPER if seal else (SEAL.darkened(0.1) if danger else INK)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		var cur := b.get_theme_color(k)
		# a word given its own colour (a rarity, a sect) keeps it, deepened
		b.add_theme_color_override(k, fg if seal or cur.s < 0.28 or cur.get_luminance() < 0.35 else ink_of(cur))
	# a colour of its own on a button that cannot be pressed (a thing owned) stays readable
	b.add_theme_color_override("font_disabled_color", ink_of(b.get_theme_color("font_disabled_color")) if b.has_theme_color_override("font_disabled_color") else Color(INK, 0.35))
	b.add_theme_color_override("font_outline_color", Color(PAPER, 0.0))
	b.add_theme_color_override("icon_normal_color", Color.WHITE)
	if seal:
		b.add_theme_stylebox_override("normal", _box(src, SEAL, Color(INK, 0.55), 2.0))
		b.add_theme_stylebox_override("hover", _box(src, SEAL.lightened(0.12), INK, 2.0))
		b.add_theme_stylebox_override("pressed", _box(src, SEAL.darkened(0.15), INK, 2.0))
		b.add_theme_stylebox_override("focus", _box(src, Color(0, 0, 0, 0), INK, 2.0))
	else:
		var edge := Color(SEAL, 0.8) if danger else Color(INK, 0.5)
		b.add_theme_stylebox_override("normal", _box(src, Color(1, 1, 1, 0.38), edge, 1.5))
		b.add_theme_stylebox_override("hover", _box(src, Color(SEAL, 0.1), SEAL, 1.5))
		b.add_theme_stylebox_override("pressed", _box(src, Color(SEAL, 0.2), SEAL, 2.0))
		b.add_theme_stylebox_override("focus", _box(src, Color(0, 0, 0, 0), Color(SEAL, 0.8), 2.0))
	b.add_theme_stylebox_override("disabled", _box(src, Color(INK, 0.04), Color(INK, 0.2), 1.0))

## a paper box with the corners and padding of the one it replaces
static func _box(src: StyleBox, bg: Color, border: Color, bw: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	if src is StyleBoxFlat:
		var f := src as StyleBoxFlat
		s.corner_radius_top_left = f.corner_radius_top_left
		s.corner_radius_top_right = f.corner_radius_top_right
		s.corner_radius_bottom_left = f.corner_radius_bottom_left
		s.corner_radius_bottom_right = f.corner_radius_bottom_right
		s.corner_detail = f.corner_detail
		s.anti_aliasing = f.anti_aliasing
	if src:
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			s.set_content_margin(side, src.get_content_margin(side))
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(int(round(bw)))
	return s

static func _ink_bb(t: String) -> String:
	var re := RegEx.new()
	re.compile("\\[color=#?([0-9a-fA-F]{6,8})\\]")
	var out := ""
	var at := 0
	for m in re.search_all(t):
		out += t.substr(at, m.get_start() - at)
		out += "[color=#" + ink_of(Color.html(m.get_string(1))).to_html(true) + "]"
		at = m.get_end()
	return out + t.substr(at)

static func _restore(c: Control, cols: Array, boxes: Array) -> void:
	var pre: Dictionary = c.get_meta("paper_pre", {})
	for k in cols:
		var v = pre.get("c:" + k)
		if v == null:
			c.remove_theme_color_override(k)
		else:
			c.add_theme_color_override(k, v)
	for k in boxes:
		var v = pre.get("b:" + k)
		if v == null:
			c.remove_theme_stylebox_override(k)
		else:
			c.add_theme_stylebox_override(k, v)
	if c is RichTextLabel and c.has_meta("paper_txt"):
		var tx: Array = c.get_meta("paper_txt")
		if (c as RichTextLabel).text == tx[1]:
			(c as RichTextLabel).text = tx[0]
		c.remove_meta("paper_txt")
	c.remove_meta("paper_pre")
	c.set_meta("paper", false)

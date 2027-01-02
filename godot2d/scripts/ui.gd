extends Control
## The interface, ported from the web version's DOM: the HUD (bars, goal,
## alignment, minimap, boss bar, banner, combo, toast, damage numbers, arrows),
## the touch controls, the dialogue box, the menu, the world map and the
## title / defeat / ending overlays. The HUD and the touch controls are drawn
## here; the dialogue box and the overlays are ordinary Godot controls.

const Icons := preload("res://scripts/combat_icons.gd")
const Gear := preload("res://scripts/gear.gd")
const GOLD := Color("#e6c07a")
const GOLD2 := Color("#a87a34")
const CREAM := Color("#f6efe2")
const PALE := Color("#ecd9b0")
const INK := Color(0.047, 0.035, 0.059)
const BLACK := Color(0, 0, 0)

var FR: Font = preload("res://fonts/NotoSansSC.ttf")
var FB: Font = preload("res://fonts/NotoSansSC-Bold.ttf")
var FC: Font = preload("res://fonts/MaShanZheng.ttf")

var W: Node = null

# ---- state read by the rest of the game ----------------------------------------------
var state := "title"
var dl = null
var vig := 0.0

# ---- HUD state ------------------------------------------------------------------------
var flash_v := 0.0
var fade_a := 0.0
var fade_to := 0.0
var toast_t := 0.0
var toast_a := 0.0
var toast_txt := ""
var grade_t := 0.0             # 战评: its own line under the notices, so neither hides the other
var grade_a := 0.0
var grade_txt := ""
var grade_n := 0
var banner_t := 0.0
var banner_a := 0.0
var banner_txt := ""
var banner_sub := ""
var boss_e = null
var boss_lag := 1.0
var boss_hold := 0.0
var hp_lag := 1.0
var hp_hold := 0.0
var card_on := false
var card_t := 0.0
var card_a := 0.0
var card_small := ""
var card_big := ""
var lb := 0.0
var cine_a := 1.0
var goal_txt := ""
var goal_dim := 8.0
var goal_k := ""                 # the quest a tap on that line sets out for
var goal_r := Rect2()
var combo_a := 0.0
var combo_n := 0
var hud_t := 0.0
var tip_on := false
var tip_pf := 0.0
var NUMS: Array = []
var num_i := 0
var t_now := 0.0
var coarse := false
var slot_sel := -1       # the slot of the bar picked in the 武学 tab: the next art put on goes there
var slot_keys := ["U", "I", "O", "L"]
var binding: int = KEY_NONE
var title_help: Label
var title_art: Control
var title_h1: Label
var title_sub: Label
var fs_ok := true

# ---- controls -------------------------------------------------------------------------
var BTN := {}            # name -> {c: Vector2, r: float}
var SKB: Array = []      # {k, c, r, cd, rdy}
var touch_of := {}       # touch index -> button name
var pressed := {}        # button name -> true while held
var joy := {"id": -1, "o": Vector2.ZERO, "k": Vector2.ZERO, "home": Vector2.ZERO, "on": false}
var topr := {}           # name -> Rect2
var mini_c := Vector2.ZERO
var mini_r := 43.0
var sm := 1.0
var safe := {"l": 0.0, "t": 0.0, "r": 0.0, "b": 0.0}

# ---- controls built from nodes ------------------------------------------------------------
var dlg_box: PanelContainer
var origin_box: PanelContainer   # the origin being weighed, alive, above the conversation
var origin_stage: SectStage
var dlg_name: Label
var dlg_text: Label
var dlg_opts: VBoxContainer
var OV := {}             # id -> {root, box}
var menu_tab := "q"
var update := Update.new()
var reset_arm := false
var menu_body: VBoxContainer
var menu_tabs := {}
const LANDMARK_NAMES := {
	"town": "七星灯井", "bamboo": "狼首寨门", "mountain": "太极天门", "marsh": "金蝎钩月",
	"valley": "断霜剑碑", "dock": "赤风舟", "temple": "五层宝塔", "firefly": "流萤莲台",
	"cave": "紫玉峰", "cliff": "鬼面关", "huashan": "双剑门", "beggar": "酒仙宝瓶",
	"tang": "千机盘", "kunlun": "六出雪花"
}
var map_heading: Label
var map_c: Control
var map_cells: Array = []
var bCont: Button
var start_btn: Button
var restore_btn: Button
var start_note: Label
var cancel_btn: Button
var restart_pending := false
var endT: Label
var lessonV: VBoxContainer
var lessons: Array = []       # arts waiting for their lesson card
var lessons_on := true
var lesson_gap := 0.0
var endX: Label
var endR: RichTextLabel
var topfx: Control
var coop_ui: Control          # 同道共战: the room, the party's health, the result
var bCoop: Button
var bVs: Button
var pvp_ui: Control
var VIG_T: GradientTexture2D
var OV_T: GradientTexture2D

## an art whose picture is not on the sheet yet shows the plain blow
func _ik(k: String) -> String:
	return k if Icons.CELLS.has(k) else "attack"

func _ready() -> void:
	W = G.W
	add_child(update)
	update.changed.connect(func():
		if state == "menu" and menu_tab == "o":
			render_menu())
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Mouse-to-touch emulation also reports a touchscreen on desktop.
	coarse = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	# In a browser, ask it whether a page may go full screen (Android Chrome and
	# desktops can; iPhone Safari cannot, there the home-screen app is the way).
	# Installed phone apps are full screen already.
	if OS.has_feature("web"):
		fs_ok = bool(JavaScriptBridge.eval("!!(document.fullscreenEnabled || document.webkitFullscreenEnabled)", true))
	else:
		fs_ok = not OS.has_feature("mobile")
	for i in 28:
		NUMS.append({"l": 0.0, "x": 0.0, "y": 0.0, "z": 0.0, "vx": 0.0, "t": "", "c": "", "d": 0.85, "sd": 0})
	var cs := get_tree().current_scene
	lessons_on = cs == null or not str(cs.scene_file_path).begins_with("res://tests/")
	theme = _make_theme()
	_build_dlg()
	_build_overlays()
	if W.coop:
		coop_ui = Control.new()
		coop_ui.set_script(preload("res://scripts/coop_ui.gd"))
		add_child(coop_ui)
		coop_ui.setup(self)
		pvp_ui = Control.new()
		pvp_ui.set_script(preload("res://scripts/pvp_ui.gd"))
		add_child(pvp_ui)
		pvp_ui.setup(self)
	topfx = Control.new()
	topfx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topfx.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(topfx)
	topfx.draw.connect(_draw_top)
	resized.connect(layout)
	layout()

## a soft frame: colour "out" at the screen edge fading to "inn" a distance d inside;
## "mid" fills the centre
static func _edge_frame(c: CanvasItem, sz: Vector2, d: float, out: Color, inn: Color, mid: Color) -> void:
	var o := [Vector2.ZERO, Vector2(sz.x, 0), sz, Vector2(0, sz.y)]
	var i := [Vector2(d, d), Vector2(sz.x - d, d), sz - Vector2(d, d), Vector2(d, sz.y - d)]
	for k in 4:
		var k2 := (k + 1) % 4
		c.draw_polygon(PackedVector2Array([o[k], o[k2], i[k2], i[k]]), PackedColorArray([out, out, inn, inn]))
	if mid.a > 0:
		c.draw_rect(Rect2(i[0], i[2] - i[0]), mid)

static func _radial(cin: Color, cout: Color, start: float) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, cin)
	g.set_color(1, cout)
	g.set_offset(0, start)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t

# ---- theme and small node helpers ------------------------------------------------------------
static func _sb(bg: Color, border := Color(0, 0, 0, 0), bw := 0, rad := 2, pad := Vector4(10, 6, 10, 6)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(rad)
	s.content_margin_left = pad.x
	s.content_margin_top = pad.y
	s.content_margin_right = pad.z
	s.content_margin_bottom = pad.w
	s.anti_aliasing = true
	return s

func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font = FR
	th.default_font_size = 16
	th.set_color("font_color", "Label", CREAM)
	th.set_color("font_color", "Button", CREAM)
	th.set_color("font_hover_color", "Button", Color.WHITE)
	th.set_color("font_pressed_color", "Button", Color.WHITE)
	th.set_color("font_focus_color", "Button", CREAM)
	th.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.35))
	th.set_stylebox("normal", "Button", _sb(Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.2), 1, 2))
	th.set_stylebox("hover", "Button", _sb(Color(0.9, 0.75, 0.48, 0.19), GOLD, 1, 2))
	th.set_stylebox("pressed", "Button", _sb(Color(0.9, 0.75, 0.48, 0.3), GOLD, 1, 2))
	th.set_stylebox("disabled", "Button", _sb(Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.1), 1, 2))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("default_color", "RichTextLabel", CREAM)
	th.set_font("normal_font", "RichTextLabel", FR)
	th.set_font("bold_font", "RichTextLabel", FB)
	th.set_font_size("normal_font_size", "RichTextLabel", 15)
	th.set_font_size("bold_font_size", "RichTextLabel", 15)
	th.set_stylebox("panel", "PanelContainer", _sb(Color(0.114, 0.082, 0.098, 0.97), Color(0.9, 0.75, 0.48, 0.67), 1, 3, Vector4(14, 12, 14, 12)))
	var sbg := StyleBoxFlat.new()
	sbg.bg_color = Color(1, 1, 1, 0.04)
	th.set_stylebox("scroll", "VScrollBar", sbg)
	var gr := StyleBoxFlat.new()
	gr.bg_color = Color(0.9, 0.75, 0.48, 0.45)
	gr.set_corner_radius_all(3)
	gr.content_margin_left = 3
	gr.content_margin_right = 3
	th.set_stylebox("grabber", "VScrollBar", gr)
	th.set_stylebox("grabber_highlight", "VScrollBar", gr)
	th.set_stylebox("grabber_pressed", "VScrollBar", gr)
	return th

func _lbl(t: String, sz := 16, col := CREAM, f: Font = null, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	if f:
		l.add_theme_font_override("font", f)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _btn(t: String, cb: Callable, kind := "") -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func():
		if not _swiped:   # a finger that scrolled the list is not a tap
			cb.call())
	match kind:
		"big":
			b.custom_minimum_size = Vector2(220, 50)
			b.add_theme_font_size_override("font_size", 19)
			b.add_theme_stylebox_override("normal", _sb(Color("#a8301f"), GOLD, 2, 26, Vector4(22, 6, 22, 6)))
			b.add_theme_stylebox_override("hover", _sb(Color("#c5402e"), Color("#ffd890"), 2, 26, Vector4(22, 6, 22, 6)))
			b.add_theme_stylebox_override("pressed", _sb(Color("#8a2418"), GOLD, 2, 26, Vector4(22, 6, 22, 6)))
		"alt":
			b.custom_minimum_size = Vector2(220, 50)
			b.add_theme_font_size_override("font_size", 19)
			b.add_theme_stylebox_override("normal", _sb(Color(0, 0, 0, 0.53), Color(1, 1, 1, 0.4), 2, 26, Vector4(22, 6, 22, 6)))
			b.add_theme_stylebox_override("hover", _sb(Color(0, 0, 0, 0.6), GOLD, 2, 26, Vector4(22, 6, 22, 6)))
			b.add_theme_stylebox_override("pressed", _sb(Color(0, 0, 0, 0.7), GOLD, 2, 26, Vector4(22, 6, 22, 6)))
		"gold":
			b.custom_minimum_size = Vector2(0, 40)
			b.add_theme_stylebox_override("normal", _sb(Color(0, 0, 0, 0.4), GOLD, 1, 2, Vector4(14, 4, 14, 4)))
		"danger":
			b.custom_minimum_size = Vector2(0, 44)
			b.add_theme_color_override("font_color", Color("#ffb0a0"))
			b.add_theme_stylebox_override("normal", _sb(Color(0, 0, 0, 0.4), Color("#e0483c"), 1, 2, Vector4(14, 4, 14, 4)))
		"skb":
			b.custom_minimum_size = Vector2(64, 34)
			b.add_theme_font_size_override("font_size", 13)
			b.add_theme_stylebox_override("normal", _sb(Color(0.9, 0.75, 0.48, 0.14), GOLD, 1, 2, Vector4(8, 2, 8, 2)))
	return b

func _rt(bb: String, sz := 15) -> RichTextLabel:
	if G.S.get("large_text", false):
		sz += 3
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_theme_font_size_override("normal_font_size", sz)
	r.add_theme_font_size_override("bold_font_size", sz)
	r.text = bb
	return r

static func esc(s) -> String:
	return str(s).replace("[", "[lb]")

static func hint(s: String) -> String:
	return "[font_size=13][color=#f6efe2c0]" + s + "[/color][/font_size]"

static func gold(s: String) -> String:
	return "[color=#e6c07a][b]" + s + "[/b][/color]"

# ---- the dialogue box ---------------------------------------------------------------------------
func _build_dlg() -> void:
	dlg_box = PanelContainer.new()
	dlg_box.add_theme_stylebox_override("panel", _sb(Color(0.086, 0.063, 0.075, 0.97), Color(0.9, 0.75, 0.48, 0.67), 1, 3, Vector4(20, 24, 20, 14)))
	dlg_box.mouse_filter = Control.MOUSE_FILTER_STOP
	dlg_box.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and dl != null and dl.i < dl.nd.t.length():
			finish_type())
	add_child(dlg_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	dlg_box.add_child(v)
	dlg_text = _lbl("", 17, Color("#f4e8d0"), FR, HORIZONTAL_ALIGNMENT_LEFT)
	dlg_text.custom_minimum_size = Vector2(0, 52)
	dlg_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	v.add_child(dlg_text)
	dlg_opts = VBoxContainer.new()
	dlg_opts.add_theme_constant_override("separation", 8)
	v.add_child(dlg_opts)
	dlg_name = _lbl("", 24, Color("#2a1608"), FC, HORIZONTAL_ALIGNMENT_LEFT)
	dlg_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	dlg_name.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	var ns := _sb(Color("#dbb466"), Color(0, 0, 0, 0), 0, 2, Vector4(16, 0, 16, 0))
	ns.shadow_color = Color(0, 0, 0, 0.6)
	ns.shadow_size = 6
	dlg_name.add_theme_stylebox_override("normal", ns)
	add_child(dlg_name)
	dlg_name.hide()
	dlg_box.visibility_changed.connect(func(): dlg_name.visible = dlg_box.visible)
	dlg_box.hide()
	origin_box = PanelContainer.new()
	origin_box.add_theme_stylebox_override("panel", _sb(Color(0.086, 0.063, 0.075, 0.88), Color(0.9, 0.75, 0.48, 0.5), 1, 3, Vector4(4, 4, 4, 4)))
	origin_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(origin_box)
	origin_stage = SectStage.new(Vector2(120, 170))
	origin_box.add_child(origin_stage)
	origin_box.hide()

## How the hero would look with this origin, in what they wear now.
func _origin_look(ok: String) -> Dictionary:
	var was = G.S.get("origin", "")
	G.S.origin = ok
	var L: Dictionary = G.player_look()
	G.S.origin = was
	return L

func _show_origin(ok: String) -> void:
	var c := Color("f3cf7a")
	if W.AO.has(ok):
		c = Color.hex((int(W.AO[ok][2]) << 8) | 0xff)
	origin_stage.show_look(_origin_look(ok), c)

func open_dlg(k: String) -> void:
	var nd = Dlg.node(k)
	if nd == null:
		close_dlg()
		return
	if k != "boon":
		W.guide.stop()
	if not W.CAMF.on:
		W.CAMF.on = 1
		W.CAMF.x = W.P.x
		W.CAMF.z = W.P.z
	# a scene that starts by walking up to someone (or straight after a fight) frames them too
	# (someone far away gets most of the frame, raised a little so their head clears the top bar)
	for n in W.NPCS:
		var dn: float = W.hyp(n.x - W.P.x, n.z - W.P.z)
		if (n.id == k or n.get("dlg", "") == k) and dn < 16:
			var w := clampf(2.5 / maxf(dn, 0.01), 0.25, 0.5)
			W.CAMF.x = n.x + (W.P.x - n.x) * w
			W.CAMF.z = n.z + (W.P.z - n.z) * w - (0.8 if dn > 4 else 0.0)
	dl = {"nd": nd, "i": 0.0, "shown": false, "os": []}
	dlg_name.text = str(nd.get("n", ""))
	dlg_text.text = str(nd.get("t", ""))
	dlg_text.visible_characters = 0
	for c in dlg_opts.get_children():
		c.queue_free()
	dlg_box.show()
	_dlg_look()
	origin_box.visible = k in ["origin", "origin2"]
	if origin_box.visible:
		var ok := str(G.S.get("origin", ""))
		_show_origin(ok if Dlg.ORIGIN.has(ok) else str(Dlg.ORIGIN.keys()[0]))
	W.IN.atkHeld = false
	W.IN.skHeld.clear()
	W.IN.jx = 0.0
	W.IN.jy = 0.0
	_end_touches()
	_layout_dlg()

## The conversation on rice paper in the 山水 look, or on its dark panel.
func _dlg_look() -> void:
	var ink := inked()
	if ink:
		var sb := _sb(Color(PAPER, 0.97), Color(INKC, 0.85), 2, 3, Vector4(20, 24, 20, 14))
		sb.shadow_color = Color(0, 0, 0, 0.25)
		sb.shadow_size = 6
		dlg_box.add_theme_stylebox_override("panel", sb)
		origin_box.add_theme_stylebox_override("panel", _sb(Color(PAPER, 0.92), Color(INKC, 0.7), 2, 3, Vector4(4, 4, 4, 4)))
	else:
		dlg_box.add_theme_stylebox_override("panel", _sb(Color(0.086, 0.063, 0.075, 0.97), Color(0.9, 0.75, 0.48, 0.67), 1, 3, Vector4(20, 24, 20, 14)))
		origin_box.add_theme_stylebox_override("panel", _sb(Color(0.086, 0.063, 0.075, 0.88), Color(0.9, 0.75, 0.48, 0.5), 1, 3, Vector4(4, 4, 4, 4)))
	dlg_text.add_theme_color_override("font_color", INKC if ink else Color("#f4e8d0"))
	dlg_text.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0) if ink else Color(0, 0, 0, 0.8))
	var ns := _sb(SEAL if ink else Color("#dbb466"), Color(0, 0, 0, 0), 0, 2, Vector4(16, 0, 16, 0))
	ns.shadow_color = Color(0, 0, 0, 0.6)
	ns.shadow_size = 6
	dlg_name.add_theme_stylebox_override("normal", ns)
	dlg_name.add_theme_color_override("font_color", PAPER if ink else Color("#2a1608"))

func finish_type() -> void:
	if dl == null:
		return
	dl.i = float(dl.nd.t.length())
	dlg_text.visible_characters = -1
	_show_opts()

func _show_opts() -> void:
	if dl == null or dl.shown:
		return
	dl.shown = true
	var all: Array = dl.nd.get("o", [{"t": "……"}])
	var os := []
	for o in all:
		if not o.has("c") or o.c.call():
			os.append(o)
	dl.os = os
	for i in os.size():
		var o: Dictionary = os[i]
		var b := _btn(((str(i + 1) + ". ") if os.size() > 1 else "") + str(o.t), func(): pick(o))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 44)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if inked():
			b.add_theme_stylebox_override("normal", _sb(Color(INKC, 0.05), Color(INKC, 0.35), 1, 2, Vector4(16, 6, 14, 6)))
			b.add_theme_stylebox_override("hover", _sb(Color(SEAL, 0.12), SEAL, 1, 2, Vector4(16, 6, 14, 6)))
			b.add_theme_stylebox_override("pressed", _sb(Color(SEAL, 0.22), SEAL, 1, 2, Vector4(16, 6, 14, 6)))
			b.add_theme_stylebox_override("focus", _sb(Color(SEAL, 0.12), SEAL, 2, 2, Vector4(16, 6, 14, 6)))
			for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
				b.add_theme_color_override(st, INKC)
			b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
		else:
			b.add_theme_stylebox_override("normal", _sb(Color(0.9, 0.75, 0.48, 0.07), Color(0.9, 0.75, 0.48, 0.27), 1, 2, Vector4(16, 6, 14, 6)))
			b.add_theme_stylebox_override("hover", _sb(Color(0.9, 0.75, 0.48, 0.19), GOLD, 1, 2, Vector4(16, 6, 14, 6)))
			b.add_theme_stylebox_override("pressed", _sb(Color(0.9, 0.75, 0.48, 0.3), GOLD, 1, 2, Vector4(16, 6, 14, 6)))
		if o.has("ok"):
			# pointing at an origin puts its disciple on show
			var ok := str(o.ok)
			b.mouse_entered.connect(func(): _show_origin(ok))
			b.focus_entered.connect(func(): _show_origin(ok))
		dlg_opts.add_child(b)
	_layout_dlg()

func pick(o: Dictionary) -> void:
	if dl == null:
		return
	A.sfx("ui")
	var go := str(o.get("go", ""))
	if go != "" and o.get("go") != null:
		if o.has("f"):
			o.f.call()
		open_dlg(go)
	else:
		close_dlg()
		if o.has("f"):
			o.f.call()

func close_dlg() -> void:
	dl = null
	origin_box.hide()
	W.CAMF.on = 0
	dlg_box.hide()
	G.save()

func _layout_dlg() -> void:
	var w := minf(size.x * 0.94, 720.0)
	# choosing an origin: its disciple stands beside the conversation
	var oh := clampf(size.y * 0.42, 130.0, 260.0)
	var ow := 0.0
	if origin_box.visible:
		origin_stage.custom_minimum_size = Vector2(oh * 0.68, oh)
		ow = oh * 0.68 + 8.0 + 12.0
		w = minf(size.x * 0.94 - ow, 720.0)
	dlg_box.custom_minimum_size = Vector2(w, 0)
	dlg_box.size = Vector2(w, 0)
	dlg_box.reset_size()
	await get_tree().process_frame
	if not is_instance_valid(dlg_box):
		return
	dlg_box.size = Vector2(w, 0)
	var h := dlg_box.get_combined_minimum_size().y
	dlg_box.position = Vector2((size.x - w - ow) / 2, size.y - 14 - safe.b - h)
	dlg_name.size = dlg_name.get_combined_minimum_size()
	dlg_name.position = dlg_box.position + Vector2(14, -dlg_name.size.y * 0.6)
	if origin_box.visible:
		origin_box.reset_size()
		var osz := origin_box.get_combined_minimum_size()
		origin_box.position = Vector2(dlg_box.position.x + w + 12.0, dlg_box.position.y + h - osz.y)

# ---- overlays -------------------------------------------------------------------------------------
func _ov(id: String, bw: float, panel := false) -> VBoxContainer:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.draw.connect(func():
		if inked():
			# rice paper laid over the world, thicker towards the edges
			_edge_frame(root, root.size, minf(root.size.x, root.size.y) * 0.42, Color(PAPER, 0.92), Color(PAPER, 0.62), Color(PAPER, 0.62))
		else:
			_edge_frame(root, root.size, minf(root.size.x, root.size.y) * 0.42, Color(0.043, 0.031, 0.07, 0.8), Color(0.043, 0.031, 0.07, 0.15), Color(0.043, 0.031, 0.07, 0.15)))
	add_child(root)
	var mc := MarginContainer.new()
	mc.set_anchors_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + s, 16)
	root.add_child(mc)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 100000   # touch scrolling is done by _swipe(), which also works over the panels
	mc.add_child(sc)
	var cc := CenterContainer.new()
	cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(cc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	var holder: Control = v
	if panel:
		var p := PanelContainer.new()
		cc.add_child(p)
		p.add_child(v)
		holder = p
	else:
		cc.add_child(v)
	OV[id] = {"root": root, "box": holder, "v": v, "w": bw, "cc": cc, "sc": sc}
	root.hide()
	return v

func _btns(v: VBoxContainer, list: Array) -> void:
	var bx := VBoxContainer.new()
	bx.alignment = BoxContainer.ALIGNMENT_CENTER
	bx.add_theme_constant_override("separation", 10)
	for b in list:
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		bx.add_child(b)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 12)
	v.add_child(sp)
	v.add_child(bx)
	var sp2 := Control.new()
	sp2.custom_minimum_size = Vector2(0, 6)
	v.add_child(sp2)

func _h1(t: String, sz: int) -> Label:
	var l := _lbl(t, sz, Color("#fff4dc"), FC)
	l.add_theme_color_override("font_shadow_color", Color("#6a2a14"))
	l.add_theme_constant_override("shadow_offset_y", 5)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l

func _build_overlays() -> void:
	# title
	var v := _ov("title", 560)
	# in the 山水 look the title is a landscape painting
	title_art = Control.new()
	title_art.set_script(preload("res://scripts/shanshui.gd"))
	OV.title.root.add_child(title_art)
	OV.title.root.move_child(title_art, 0)
	title_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_h1 = _h1("青川剑影", 112)
	v.add_child(title_h1)
	title_sub = _lbl("原创武侠动作冒险 · 第一卷", 17, Color("#f3dfb2"))
	v.add_child(title_sub)
	bCont = _btn("继续江湖", func(): _start(true), "big")
	start_btn = _btn("新的江湖", func(): _start(false), "big")
	restore_btn = _btn("恢复备份", _restore, "big")
	cancel_btn = _btn("取消", show_title, "big")
	start_note = _lbl("", 15, GOLD)
	v.add_child(start_note)
	bCoop = _btn("同道共战（联机）", func(): coop_ui.open(), "alt")
	bVs = _btn("门派争锋（对战）", func(): coop_ui.open(true), "alt")
	_btns(v, [bCont, restore_btn, start_btn, cancel_btn, bCoop, bVs])
	title_help = _lbl("", 13, Color(1, 1, 1, 0.78))
	v.add_child(title_help)
	# a newly learned art
	lessonV = _ov("lesson", 600, true)
	# defeat
	v = _ov("dead", 560)
	v.add_child(_h1("胜败乃兵家常事", 64))
	v.add_child(_lbl("是就地重整旗鼓，还是回青川镇歇一歇？", 16))
	_btns(v, [_btn("原地再战", func(): A.sfx("ui"); hide_ov(); W.retry(), "big"), _btn("回镇疗伤", func(): A.sfx("ui"); hide_ov(); W.revive(), "alt")])
	v.add_child(_lbl("原地再战：立刻重来，丢一成盘缠　回镇疗伤：丢两成盘缠", 13, Color(1, 1, 1, 0.8)))
	# ending
	v = _ov("end", 720)
	v.add_child(_lbl("结局", 17, Color("#f3dfb2")))
	endT = _h1("", 64)
	endT.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	endT.custom_minimum_size = Vector2(0, 76)
	endT.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	v.add_child(endT)
	endX = _lbl("", 16)
	v.add_child(endX)
	endR = _rt("", 13)
	v.add_child(endR)
	_btns(v, [_btn("继续闯荡", func(): A.sfx("ui"); hide_ov(); W.load_area("town"), "big"), _btn("再入江湖", func(): A.sfx("ui"); hide_ov(); W.new_game_plus(), "big"), _btn("回到标题", func(): A.sfx("ui"); hide_ov(); show_title(), "alt")])
	v.add_child(_lbl("再入江湖：带着武学、装备和银两从头再走一遍，敌人更强，精英更多", 12, Color("#f6efe290")))
	# menu
	v = _ov("menu", 560, true)
	OV.menu.box.add_theme_stylebox_override("panel", _sb(Color(0.114, 0.09, 0.149, 0.95), Color(0.94, 0.72, 0.29, 0.53), 2, 16, Vector4(16, 16, 16, 16)))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	for p in [["q", "江湖志"], ["s", "武学"], ["e", "装备"], ["c", "人物"], ["o", "设置"]]:
		var tk: String = p[0]
		var b := _btn(p[1], func(): binding = KEY_NONE; reset_arm = false; menu_tab = tk; A.sfx("ui"); render_menu())
		b.custom_minimum_size = Vector2(0, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(b)
		menu_tabs[tk] = b
	v.add_child(tabs)
	menu_body = VBoxContainer.new()
	menu_body.custom_minimum_size = Vector2(0, 220)
	menu_body.add_theme_constant_override("separation", 0)
	v.add_child(menu_body)
	var row := HBoxContainer.new()
	var cb := _btn("继续", func(): A.sfx("ui"); close_menu())
	cb.custom_minimum_size = Vector2(0, 44)
	cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cb)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 6)
	v.add_child(sp)
	v.add_child(row)
	# world map
	v = _ov("wmap", 760, true)
	OV.wmap.box.add_theme_stylebox_override("panel", _sb(Color(0.114, 0.082, 0.098, 0.97), Color(0.9, 0.75, 0.48, 0.67), 1, 3, Vector4(14, 12, 14, 12)))
	map_heading = _lbl("江湖地图", 22, Color("#f6e2b6"), FC)
	v.add_child(map_heading)
	map_c = Control.new()
	map_c.mouse_filter = Control.MOUSE_FILTER_STOP
	map_c.draw.connect(_draw_map)
	map_c.gui_input.connect(_map_input)
	v.add_child(map_c)
	v.add_child(_lbl("金框是你所在之地，「！」是有人等你的地方。点一下到过的地方可以直接赶路。", 13, Color(1, 1, 1, 0.78)))
	var mb := _btn("关上地图", func(): A.sfx("ui"); close_map(), "gold")
	mb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mb.custom_minimum_size = Vector2(110, 38)
	v.add_child(mb)

func _restore() -> void:
	if not G.Store.recover(true):
		start_note.text = "恢复失败，请检查可用空间"
		return
	G.load_save()
	show_title()

func _start(cont: bool) -> void:
	if cont and not G.has_save:
		return
	if not cont:
		if G.save_issue in [G.Store.FileState.NEWER, G.Store.FileState.UNREADABLE]:
			return
		if G.has_save or G.save_issue == G.Store.FileState.DAMAGED:
			if not restart_pending:
				restart_pending = true
				start_btn.text = "确认重来"
				start_note.text = "重新开始将清空进度，确定吗？"
				start_note.show()
				cancel_btn.show()
				bCont.hide()
				restore_btn.hide()
				_layout_ov()
				return
			if G.save_issue == G.Store.FileState.DAMAGED:
				if not G.Store.recover(false):
					start_note.text = "无法保留旧存档，请检查可用空间"
					return
				G.save_issue = G.Store.FileState.MISSING
	# on a phone, starting to play goes full screen (the tap allows it)
	if fs_ok and (OS.has_feature("web_android") or OS.has_feature("web_ios")) and not _is_fs():
		toggle_fs()
	hide_ov()
	W.start_game(cont)

func show_title() -> void:
	restart_pending = false
	bCont.visible = G.has_save
	cancel_btn.hide()
	start_btn.text = "新的江湖"
	start_btn.visible = G.save_issue not in [G.Store.FileState.NEWER, G.Store.FileState.UNREADABLE]
	restore_btn.visible = G.save_issue == G.Store.FileState.DAMAGED and G.Store.inspect(G.Store.BACKUP, {}) == G.Store.FileState.OK
	start_note.text = {
		G.Store.FileState.NEWER: "存档来自更新的版本，请先更新游戏",
		G.Store.FileState.UNREADABLE: "无法读取存档，请检查文件权限",
		G.Store.FileState.DAMAGED: "存档受损，已暂停自动保存"
	}.get(G.save_issue, "")
	start_note.visible = not start_note.text.is_empty()
	bCoop.visible = coop_ui != null and W.coop.url != ""
	bVs.visible = bCoop.visible
	_title_look()
	show_ov("title")

## The title in ink on the painting, or light on the world behind it.
func _title_look() -> void:
	var ink: bool = G.S.get("ink", true) != false
	title_art.visible = ink
	title_h1.add_theme_color_override("font_color", Color("#1d1814") if ink else Color("#fff4dc"))
	title_h1.add_theme_color_override("font_shadow_color", Color(0.72, 0.2, 0.14, 0.35) if ink else Color("#6a2a14"))
	title_sub.add_theme_color_override("font_color", Color("#5a3a22") if ink else Color("#f3dfb2"))
	title_sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0) if ink else Color(0, 0, 0, 0.6))
	title_help.add_theme_color_override("font_color", Color(0.18, 0.14, 0.1, 0.85) if ink else Color(1, 1, 1, 0.78))
	title_help.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0) if ink else Color(0, 0, 0, 0.6))

func show_ov(id: String) -> void:
	for k in OV:
		OV[k].root.visible = k == id
	_paper_ov()
	match id:
		"end": state = "end"
		"dead": state = "dead"
		"menu": state = "menu"
		"wmap": state = "map"
		"title": state = "title"
		"lesson": state = "lesson"
		"coop": state = "coop"
		"coopres": state = "coopres"
		"coopm": state = "coopm"
		"pvshop": state = "pvshop"
		"pvtab": state = "pvtab"
		"coopr": state = "coopr"
		_: state = "play"
	_end_touches()
	_layout_ov()

func hide_ov() -> void:
	for k in OV:
		OV[k].root.hide()
	state = "play"

## A newly learned art: its role, how to press it, its 借势 and its 奥义, on one card.
func show_lesson(k: String) -> void:
	for c in lessonV.get_children():
		lessonV.remove_child(c)
		c.queue_free()
	var Ar = W.Arts
	var head := "新武学 · " + G.sk_cat(k)
	if Ar.role(k) != "":
		head += " · " + Ar.role(k)
	if Ar.input_tag(k) != "":
		head += " · " + Ar.input_tag(k)
	lessonV.add_child(_lbl(head, 14, Color("#f3dfb2")))
	var title := HBoxContainer.new()
	title.alignment = BoxContainer.ALIGNMENT_CENTER
	title.add_child(Icons.icon(_ik(k), 54))
	title.add_child(_h1(str(D.SK[k].n), 46))
	lessonV.add_child(title)
	var bb := ""
	for ln in Ar.lesson(k):
		if bb != "":
			bb += "\n\n"
		bb += "[color=#%06x]%s[/color]" % [int(ln[0]), esc(ln[1])]
	lessonV.add_child(_rt(bb, 15))
	var i: int = G.S.sk.find(k)
	var where := "招式栏已满，可在「志 → 武学」中替换。"
	if i >= 0:
		where = "已放在招式栏第 %d 格。" % (i + 1) if coarse else "已放在招式栏第 %d 格，按 %s 施展。" % [i + 1, slot_keys[i]]
	elif not W.Arts.fits(k):
		where = "换上%s后可装入招式栏。" % W.Arts.wield_txt(k)
	lessonV.add_child(_lbl(where, 13, Color(1, 1, 1, 0.78)))
	_btns(lessonV, [_btn("明白了", close_lesson, "big")])
	show_ov("lesson")

func close_lesson() -> void:
	if state != "lesson":
		return
	A.sfx("ui")
	hide_ov()
	lesson_gap = 0.4

func _lesson_tick(dt: float) -> void:
	lesson_gap -= dt
	if lessons.is_empty() or not lessons_on or lesson_gap > 0 or state != "play" or dl != null:
		return
	if W == null or W.transit or W.fight != null or W.P.is_empty() or W.P.dead or W.CINE != null or cut != null or W.pending_dlg != null:
		return
	show_lesson(lessons.pop_front())

func show_end(title: String, text: String, fresh_t: Array = []) -> void:
	endT.text = title
	endX.text = text
	var bb := "[center]" + gold("历时 " + Saga.time_txt(int(Saga.day_t()))) + "　击败 " + str(int(Saga.st("kills"))) + "　倒下 " + str(int(Saga.st("deaths"))) + " 次[/center]\n"
	if fresh_t.size():
		bb += "[center]" + gold("新得称号：" + "、".join(fresh_t.map(func(k): return str(Saga.TITLES[k][0])))) + "[/center]\n"
	endR.text = bb + Saga.record_bb(false)
	show_ov("end")
	A.sfx("lvl")

func _layout_ov() -> void:
	for k in OV:
		var o: Dictionary = OV[k]
		var bw := minf(float(o.w), size.x - 32)
		if k == "menu" and menu_tab == "e":
			bw = minf(440.0, size.x * 0.54) if size.x > size.y else size.x - 32
		o.v.custom_minimum_size = Vector2(bw - (32 if o.box != o.v else 0), 0)
		for c in o.v.get_children():
			if c is Label:
				c.custom_minimum_size = Vector2(bw - (32 if o.box != o.v else 0), c.custom_minimum_size.y)
	if map_c:
		_size_map()

# ---- the menu ---------------------------------------------------------------------------------------
func open_menu() -> void:
	if state != "play":
		return
	if Coop.on:
		show_ov("coopm")
		W.IN.atkHeld = false
		W.IN.skHeld.clear()
		return
	show_ov("menu")
	W.IN.atkHeld = false
	W.IN.skHeld.clear()
	render_menu()

func close_menu() -> void:
	binding = KEY_NONE
	hide_ov()
	reset_arm = false
	if menu_tab == "o":
		menu_tab = "q"
	_layout_ov()

func _li(parts: Array, btn: Control = null) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var first := true
	for p in parts:
		var c: Control
		if p is Control:
			c = p
		else:
			c = _rt(str(p))
		if first and btn:
			var h := HBoxContainer.new()
			h.add_child(c)
			btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			h.add_child(btn)
			v.add_child(h)
		else:
			v.add_child(c)
		first = false
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_top", 7)
	m.add_theme_constant_override("margin_bottom", 7)
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 0)
	m.add_child(v)
	wrap.add_child(m)
	var line := ColorRect.new()
	line.color = Color(1, 1, 1, 0.13)
	line.custom_minimum_size = Vector2(0, 1)
	wrap.add_child(line)
	return wrap

## One slot of the bar in the 武学 tab: its key, the art on it. Tap to pick it, drag to move it.
func _slot_tile(i: int) -> Button:
	var S: Dictionary = G.S
	var k: String = S.sk[i] if i < S.sk.size() else ""
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(84, 76)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	var on := slot_sel == i
	var kc: Color = (D.col(D.SKCOL[k]) if D.SKCOL.has(k) else GOLD) if k != "" else Color(1, 1, 1, 0.3)
	b.add_theme_stylebox_override("normal", _sb(Color(0.25, 0.1, 0.06, 0.9) if on else Color(0, 0, 0, 0.45), GOLD if on else Color(kc, 0.7), 3 if on else 1, 8, Vector4(4, 4, 4, 4)))
	b.add_theme_stylebox_override("hover", _sb(Color(0.25, 0.1, 0.06, 0.9), GOLD, 2, 8, Vector4(4, 4, 4, 4)))
	b.add_theme_stylebox_override("pressed", _sb(Color(0.3, 0.12, 0.06, 0.95), GOLD, 3, 8, Vector4(4, 4, 4, 4)))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	if k != "":
		v.add_child(Icons.icon(_ik(k), 44))
	var n := Label.new()
	n.text = (str(D.SK[k].n) if k != "" else "空位") if coarse else ("〔" + slot_keys[i] + "〕 " + (str(D.SK[k].n) if k != "" else "空位"))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.add_theme_font_size_override("font_size", 11)
	n.add_theme_color_override("font_color", PALE)
	n.clip_text = true
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(n)
	b.pressed.connect(func():
		if _swiped:
			return
		A.sfx("ui")
		slot_sel = -1 if slot_sel == i else i
		render_menu())
	_drag_art(b, k, i)
	return b

## A row of the arts list that can be picked up and dropped on a slot.
func _drag_row(row: Control, k: String) -> Control:
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	_drag_art(row, k, -1)
	return row

func _drag_art(c: Control, k: String, slot: int) -> void:
	c.set_drag_forwarding(
		func(_at: Vector2):
			if k == "":
				return null
			c.set_drag_preview(Icons.icon(_ik(k), 54))
			return {"art": k},
		func(_at: Vector2, data) -> bool:
			return data is Dictionary and data.has("art") and str(data["art"]) != k and (slot >= 0 or k != ""),
		func(_at: Vector2, data) -> void:
			var a := str(data["art"])
			if slot >= 0:
				G.slot_art(a, slot)
			elif G.S.sk.has(a):
				G.slot_art(k, G.S.sk.find(a))
			else:
				return
			A.sfx("ui")
			slot_sel = -1
			render_menu())

func _xpb(pr: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 12)
	c.draw.connect(func():
		var r := Rect2(0, 4, c.size.x, 6)
		c.draw_rect(r, Color(1, 1, 1, 0.13))
		var w := r.size.x * clampf(pr, 0, 1)
		if w > 0:
			c.draw_polygon(PackedVector2Array([Vector2(0, 4), Vector2(w, 4), Vector2(w, 10), Vector2(0, 10)]),
				PackedColorArray([Color("#9fe8ff"), Color("#9fe8ff").lerp(Color("#f0b84a"), pr), Color("#9fe8ff").lerp(Color("#f0b84a"), pr), Color("#9fe8ff")])))
	return c

func _eqh(t: String) -> Label:
	var l := _lbl(t, 13, Color(1, 1, 1, 0.7), FR, HORIZONTAL_ALIGNMENT_LEFT)
	l.custom_minimum_size = Vector2(0, 22)
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return l

func _sk_row(k: String, desc: String, cost: int, btn: Control, tag: String) -> Control:
	var S: Dictionary = G.S
	var o: Dictionary = S.sl.get(k, {"lv": 1, "xp": 0})
	var l := int(o.lv)
	var pr := 1.0 if l >= 10 else float(o.xp) / G.sneed(l)
	var left := 0 if l >= 10 else int(ceil(float(G.sneed(l) - int(o.xp)) / D.PAGE_XP))
	var bb := gold(esc(G.sk_name(k)))
	if tag != "":
		bb += " [font_size=11][color=#e6c07acc]〔" + esc(tag) + "〕[/color][/font_size]"
	bb += "　第" + D.CN[l] + "重 · " + D.SKT[l - 1]
	if cost > 0:
		bb += hint("　内力 " + str(cost))
	var parts := [bb, _xpb(pr), hint("已练至最高重" if l >= 10 else "再集 " + str(left) + " 张残页突破第" + D.CN[l + 1] + "重")]
	if desc != "":
		parts.append(hint(esc(desc)))
	var m := str(D.SKM.get(k, ""))
	if m != "":
		parts.append(hint(esc(m)))
	if D.SK.has(k) and W:
		var rl: String = W.Arts.role(k)
		var how := str(W.Arts.HOW.get(k, ""))
		if how != "":
			parts.append("[font_size=12][color=#ffe6b8]◆ " + (("[color=#%06x]【%s】[/color]" % [int(W.Arts.ROLE_COL[rl]), rl]) if rl != "" else "") + esc(how) + "[/color][/font_size]")
		var em: Array = W.Arts.EMP[W.Arts.sect(k)]
		parts.append("[font_size=12][color=#b8d8ff]◆ 借势·%s · 用完这一招的三秒内，下一记普通攻击%s[/color][/font_size]" % [em[0], em[1]])
	var fk: String = W.fx_of(k) if W else ""
	if fk != "":
		var fc: String = "#%06x" % int(W.FXK_[fk][1])
		parts.append("[font_size=12][color=" + fc + "]◆ 属性异常" + ("（重击时有时触发）" if D.WC.has(k) else "") + " · " + esc(W.FX_TX[fk]) + "[/color][/font_size]")
	var sect := str(D.SECT.get(k, ""))
	if sect != "" and W:
		var oth: Array = D.SECT_ART[sect].filter(func(x): return x != k).map(func(x): return "「" + G.sk_name(x) + "」")
		var A: Array = W.AO[sect]
		parts.append("[font_size=12][color=#%06x]◆ 连招 · 与%s四秒内先后使出，后一招化为奥义·%s：%s[/color][/font_size]" % [int(A[2]), esc("、".join(oth)), A[0], esc(A[3])])
	var pic: String = k if D.SK.has(k) else Icons.weapon(k) if D.WC.has(k) else ""
	if pic != "":
		var title := HBoxContainer.new()
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.add_child(Icons.icon(_ik(pic), 34))
		title.add_child(_rt(bb))
		parts[0] = title
	return _li(parts, btn)

func _cmp(id: String, cur) -> String:
	var a: Dictionary = Gear.item(id)
	var b: Dictionary = Gear.item(cur) if cur != null and D.EQ.has(cur) else {}
	var out := ""
	for p in [["atk", "攻"], ["def", "防"], ["hp", "血"], ["qi", "内"], ["crit", "暴"]]:
		var d := float(a.get(p[0], 0)) - float(b.get(p[0], 0))
		if absf(d) < 0.0001:
			continue
		var v := (str(int(round(d * 100))) + "%") if p[0] == "crit" else str(int(d))
		out += "[color=" + ("#7ad08a" if d > 0 else "#e07a6a") + "]" + p[1] + ("+" if d > 0 else "") + v + "[/color]  "
	return ("\n[font_size=11]" + out + "[/font_size]") if out != "" else ""

func capture_key(code: int) -> void:
	if code != KEY_ESCAPE:
		if not G.valid_key(code):
			return
		if not G.bind_key(binding, code):
			toast("按键保存失败")
		W.IN.keys.clear()
	binding = KEY_NONE
	layout()
	render_menu()

func render_menu() -> void:
	if not menu_body:
		return
	for k in menu_tabs:
		var b: Button = menu_tabs[k]
		var on: bool = k == menu_tab
		b.add_theme_stylebox_override("normal", _sb(Color(0.94, 0.72, 0.29, 0.2) if on else Color(1, 1, 1, 0.07), GOLD if on else Color(1, 1, 1, 0.2), 1, 10))
	for c in menu_body.get_children():
		menu_body.remove_child(c)
		c.queue_free()
	var S: Dictionary = G.S
	var add := func(c: Control): menu_body.add_child(c)
	match menu_tab:
		"q":
			add.call(_eqh("试招 · " + D.WC[G.wc_cur()].art))
			for task in G.DRILLS:
				var line: String = G.DRILLS[task]
				add.call(_rt(gold("◆ " + line) if G.practiced(task) else "◇ " + line))
			add.call(_rt(hint("每类兵器首次完成三项试招，获得一份金创药和八点兵器心得。")))
			add.call(_eqh("江湖事"))
			for q in G.quests():
				var done := G.truthy(q.get("d"))
				var r := _rt(("[s][color=#f6efe280]" + esc(q.t) + "[/color][/s]") if done else esc(q.t))
				var qk: String = q.get("k", "")
				add.call(_li([r], null if done or not q.has("to") else _btn("前往", func():
					close_menu()
					W.guide.stop()
					W.guide.start(qk), "sm")))
			var cl := []
			for k in S.clues:
				cl.append(gold(esc(D.CLUE.get(k, k))))
			var p := _rt("线索：" + ("、".join(cl) if cl.size() else "暂无"))
			var m := MarginContainer.new()
			m.add_theme_constant_override("margin_top", 10)
			m.add_child(p)
			add.call(m)
		"s":
			var cw := G.wc_of(S.eq.wep)
			var full: bool = S.sk.size() >= 4
			var off := []
			for k in S.known:
				if not S.sk.has(k):
					off.append(k)
			add.call(_eqh("兵器武学"))
			add.call(_sk_row(cw, str(D.WC[cw].get("tx", "")), 0, null, ""))
			add.call(_li(["[b]翻滚[/b]　翻滚中不受伤害；在敌人出招瞬间翻滚，可触发「身法」慢动作并回复内力。"]))
			for k in D.WC:
				if k != cw and S.sl.has(k):
					add.call(_li([hint(gold(esc(G.sk_name(k))) + "　第" + D.CN[int(S.sl[k].lv)] + "重（换上" + esc(D.WC[k].get("n", "")) + "时生效）")]))
			add.call(_eqh("招式栏（" + str(S.sk.size()) + "/4）"))
			var strip := HBoxContainer.new()
			strip.add_theme_constant_override("separation", 8)
			for i in 4:
				strip.add_child(_slot_tile(i))
			add.call(strip)
			add.call(_rt(hint("换兵器时自动切换招式栏，每类兵器单独记住排招。")))
			add.call(_rt(hint("四个格子对应 U I O L 四个键。把武学拖到格子上，或先点格子、再点武学的「装上」；格子之间也可以互相拖动对调。" if not coarse else "把武学拖到格子上，或先点格子、再点武学的「装上」；格子之间也可以互相拖动对调。")))
			if S.sk.size():
				for k in S.sk:
					var kk: String = k
					var b := _btn("卸下", func():
						A.sfx("ui")
						G.unslot_art(kk)
						render_menu(), "skb")
					add.call(_drag_row(_sk_row(kk, D.SK[kk].tx, G.sk_q(kk), b, G.sk_cat(kk) + ("" if coarse else " · 键 " + slot_keys[S.sk.find(kk)])), kk))
			else:
				add.call(_li([hint("招式栏是空的，从下面装上武学。")]))
			var offMP := []
			var offJH := []
			for k in off:
				if D.SECT.get(k):
					offMP.append(k)
				else:
					offJH.append(k)
			for grp in [[offMP, "门派武学 · 未装上"], [offJH, "江湖武学 · 未装上"]]:
				if grp[0].size():
					add.call(_eqh(grp[1]))
					for k in grp[0]:
						var kk: String = k
						if not W.Arts.fits(kk):
							add.call(_sk_row(kk, D.SK[kk].tx, G.sk_q(kk), null, G.sk_cat(kk) + " · 需换兵器"))
							continue
						var b := _btn("装上", func():
							A.sfx("ui")
							if slot_sel >= 0:
								G.slot_art(kk, slot_sel)     # into the slot that was picked, in place of what is there
								slot_sel = -1
							else:
								G.slot_art(kk, S.sk.size())
							render_menu(), "skb")
						b.disabled = full and slot_sel < 0
						add.call(_drag_row(_sk_row(kk, D.SK[kk].tx, G.sk_q(kk), b, G.sk_cat(kk)), kk))
			if full and off.size():
				add.call(_rt(hint("招式栏已满，先卸下一招再装上。")))
			var got := 0
			for k in D.JH_BOOK:
				if G.has(k):
					got += 1
			add.call(_eqh("江湖秘籍（" + str(got) + "/" + str(D.JH_BOOK.size()) + "）"))
			for k in D.JH_BOOK:
				add.call(_li([hint(gold(esc(D.SK[k].n)) + "　已学会") if G.has(k) else hint(gold("？？？") + "　未得秘籍")]))
			add.call(_eqh("门派传承"))
			var ss := []
			for s in D.SECT_ART:
				if G.has(D.SECT_ART[s][0]):
					ss.append(s)
			if ss.is_empty():
				add.call(_li([hint("拜入门派、完成师门的事，就能学到门派武学。每个门派有两到三门武学。")]))
			else:
				for s in ss:
					var lv: Array = G.sect_lvs(s)
					var L := []
					var arts: Array = D.SECT_ART[s]
					for i in arts.size():
						L.append(esc(D.SK[arts[i]].n) if G.has(arts[i]) else "修为" + str(lv[i]) + "后向" + esc(D.SECT_WHO[s]) + "请教")
					add.call(_li([hint(gold(esc(s)) + "　" + " · ".join(L))]))
			add.call(_rt(hint("武学不止按一下：有的可以按住蓄力，有的按住不放能一直打下去，有的能再按一次打出第二段，有的要合着节拍按——每门武学下面都写着它的用法。用完任何一门武学，三秒内的下一记普通攻击会「借势」带上那一派的劲道；击杀敌人，刚用的武学调息缩短三成；闪躲得恰到好处，所有武学的调息各减一秒。")))
			add.call(_rt(hint("武学靠「秘籍残页」精进：小怪有 " + str(int(round(D.PAGE_RATE * 100))) + "% 机会掉落残页，精英必掉 2 张，首领必掉 3 张；残页多半落在招式栏里的武学和手上兵器的武学上。每突破一重威力更强、内力消耗更少，招式光效也越发华丽：第四重起身绕气旋，第七重真气冲霄，第十重「化境」金光大作；第五重与第十重还会领悟新变化。")))
			add.call(_rt(hint("江湖秘籍不分门派，人人可学：首领有 " + str(int(round(D.BOOK_BOSS * 100))) + "% 机会掉落，精英有 " + str(int(round(D.BOOK_ELITE * 100))) + "%。精英带金色血条，偶尔混在敌群里出现。门派绝学则要靠各派的机缘：武当太极、少林金钟罩、峨眉飞针、杨家回马枪、春秋刀法力劈华山……")))
		"e":
			add.call(_rt("攻击 " + gold(str(G.ATK())) + "　防御 " + gold(str(G.DEF())) + "　会心 " + gold(str(int(round(G.CRIT() * 100))) + "%") + "　气血 " + gold(str(S.mhp)) + "　内力 " + gold(str(S.mqi)) + "　铁 " + gold(str(Gear.iron()))))
			for p in D.SLOTS:
				var sl: String = p[0]
				var cur = S.eq.get(sl)
				add.call(_eqh(p[1]))
				var fl := HFlowContainer.new()
				fl.add_theme_constant_override("h_separation", 6)
				fl.add_theme_constant_override("v_separation", 6)
				for id in S.inv:
					if not D.EQ.has(id) or D.EQ[id].s != sl:
						continue
					var it: Dictionary = Gear.item(id)
					var gr := Gear.grade(id)
					var rc: String = D.RARC[int(it.get("r", 1))]
					var bb = "[color=" + rc + "][b]" + esc(Gear.title(id)) + "[/b][/color] [font_size=10][color=" + rc + "]" + D.RAR[int(it.get("r", 1))] + "[/color]" + (" [color=#%06x]◆%s[/color]" % [Gear.COL[gr], Gear.GRADE[gr]] if gr > 0 else "") + "[/font_size]\n[font_size=11][color=#f6efe2cc]" + esc(G.stat_txt(it)) + "[/color][/font_size]"
					if id != cur:
						bb += _cmp(id, cur)
					var iid: String = id
					fl.add_child(_eqbtn(bb, id == cur, func(): A.sfx("ui"); G.equip(iid); render_menu(), item_icon(it)))
				if sl == "head" or sl == "acc":
					var ssl := sl
					fl.add_child(_eqbtn("[b]不戴[/b]\n[font_size=11]无加成[/font_size]", cur == null or cur == "", func(): A.sfx("ui"); G.unequip(ssl); render_menu()))
				add.call(fl)
				if cur != null and D.EQ.has(cur):
					add.call(_rt(hint(esc(D.EQ[cur].get("tx", "")))))
			add.call(_rt(hint("铁铺的阿虎和布庄的阿秀有装备出售，江湖中的强敌也会留下好东西。拾来的装备带着自己的成色（精工、妙品、神品），同一件只留更好的，差的熔成精铁；攒够精铁，找阿虎淬炼兵器，最高 +10，不会失手。")))
		"c":
			var al := "侠名远扬" if S.al >= 40 else "行侠仗义" if S.al >= 10 else "亦正亦邪" if S.al > -10 else "心术不正" if S.al > -40 else "恶名昭著"
			add.call(_li(["修为：" + gold(str(S.lv)) + "（" + str(S.xp) + "/" + str(30 + S.lv * 25) + "）"]))
			add.call(_li(["气血：" + str(int(ceil(S.hp))) + " / " + str(S.mhp)]))
			add.call(_li(["攻击：" + str(G.ATK()) + "（长剑打磨 " + str(S.sw) + "/3）　防御：" + str(G.DEF()) + "　会心：" + str(int(round(G.CRIT() * 100))) + "%"]))
			add.call(_li(["内力：" + str(int(ceil(S.qi))) + " / " + str(S.mqi)]))
			add.call(_li(["银两：" + str(S.silver)]))
			add.call(_li(["名声：" + gold(al) + "（" + str(S.al) + "）"]))
			if str(S.get("origin", "")) != "" and Dlg.ORIGIN.has(S.origin):
				add.call(_li(["出身：" + esc(Dlg.ORIGIN[S.origin][0])]))
			add.call(_li(["这一路：" + Saga.hour() + " · " + Saga.time_txt(int(Saga.day_t())) + "　击败 " + str(int(Saga.st("kills"))) + "　倒下 " + str(int(Saga.st("deaths"))) + " 次　甲等战评 " + str(int(Saga.st("jia"))) + " 次"]))
			var bl := []
			for bk in S.get("boons", {}):
				bl.append(gold(str(Saga.BOONS[bk][0])) + (("×" + str(int(S.boons[bk]))) if int(S.boons[bk]) > 1 else "") + " " + str(Saga.BOONS[bk][1]))
			if bl.size():
				add.call(_eqh("悟道"))
				add.call(_li(["　".join(bl)]))
			add.call(_eqh("江湖名录（重新开始也不会抹去）"))
			add.call(_li([Saga.record_bb()]))
			if S.get("ended") != null and D.ENDS.has(S.ended):
				add.call(_li(["已达成结局：" + gold(esc(D.ENDS[S.ended][0]))]))
		"o":
			add.call(_eqh("声音与画面"))
			var r := HFlowContainer.new()
			r.add_theme_constant_override("h_separation", 8)
			for p in [["mus", "音乐"], ["snd", "音效"], ["vib", "震动"], ["blood", "血迹"],
					["shake", "镜头晃动"], ["flashes", "受击闪光"], ["cine", "战前特写"], ["weather", "风雨"]]:
				var key: String = p[0]
				var on: bool = S.get(key, true) != false
				r.add_child(_btn(p[1] + "：" + ("开" if on else "关"), func():
					S[key] = not (S.get(key, true) != false)
					A.sfx("ui")
					if key == "vib" and S.vib:
						W.buzz(30)
					G.save()
					render_menu(), "gold"))
			add.call(r)
			var ink: bool = S.get("ink", true) != false
			r.add_child(_btn("画风：" + ("山水" if ink else "卡通"), func():
				S.ink = not (S.get("ink", true) != false)
				A.sfx("ui")
				G.save()
				render_menu(), "gold"))
			add.call(_eqh("难度"))
			var dr := HFlowContainer.new()
			dr.add_theme_constant_override("h_separation", 8)
			for di in G.DIFF_NAMES.size():
				var dv: int = di
				dr.add_child(_btn(("● " if G.diff() == dv else "○ ") + str(G.DIFF_NAMES[dv]), func():
					S.diff = dv
					A.sfx("ui")
					G.save()
					render_menu(), "gold" if G.diff() == dv else ""))
			add.call(dr)
			add.call(_rt(hint(str(G.DIFF_HINT[G.diff()]) + "只影响故事里此后遇到的敌人。")))
			add.call(_eqh("阅读与操作"))
			var options := HFlowContainer.new()
			options.add_theme_constant_override("h_separation", 8)
			options.add_child(_btn("正文：" + ("大字" if S.get("large_text", false) else "标准"), func():
				S.large_text = not S.get("large_text", false)
				G.save()
				layout()
				render_menu(), "gold"))
			var layouts := ["标准", "靠边", "抬高"]
			var preset := clampi(int(S.get("layout", 0)), 0, 2)
			options.add_child(_btn("触屏：" + layouts[preset], func():
				S.layout = (preset + 1) % layouts.size()
				G.save()
				layout()
				render_menu(), "gold"))
			add.call(options)
			add.call(_eqh("键盘"))
			add.call(_rt(hint("选择操作后按 A 到 Z 改键，重复时互换。F 全屏，Esc 取消，F3 查看帧率。")))
			var keys := HFlowContainer.new()
			keys.add_theme_constant_override("h_separation", 6)
			for key in G.KEY_LABELS:
				var action: int = key
				keys.add_child(_btn(G.KEY_LABELS[action] + " " + ("…" if binding == action else G.key_name(action)), func():
					binding = action if binding != action else KEY_NONE
					render_menu(), "gold" if binding == action else ""))
			keys.add_child(_btn("恢复默认按键", func():
				binding = KEY_NONE
				if not G.bind_key():
					toast("按键保存失败")
				W.IN.keys.clear()
				layout()
				render_menu()))
			add.call(keys)
			add.call(_eqh("版本"))
			add.call(_rt(hint("当前版本：" + Update.here())))
			var ru := HFlowContainer.new()
			var ub := _btn(update.button_text(), func():
				A.sfx("ui")
				if update.state == Update.NEWER:
					G.save()
					update.go()
				else:
					update.ask(), "gold" if update.state == Update.NEWER else "")
			ub.name = "UpdateButton"
			ub.disabled = update.state == Update.ASKING
			ru.add_child(ub)
			add.call(ru)
			if update.line() != "":
				add.call(_rt(hint(update.line())))
			add.call(_eqh("存档"))
			add.call(_rt(hint("进度会在换地图、打完一场架、升级和对话结束后自动保存。")))
			var r2 := HFlowContainer.new()
			r2.add_child(_btn("回到主菜单", func():
				reset_arm = false
				W.to_title()))
			r2.add_child(_btn("确定重来？进度会清空" if reset_arm else "重新开始", func():
				if reset_arm:
					reset_arm = false
					W.new_game()
					close_menu()
				else:
					reset_arm = true
					render_menu(), "danger"))
			add.call(r2)
			add.call(_eqh("鸣谢"))
			add.call(_rt(hint("配乐：Kevin MacLeod（incompetech.com），以 CC BY 4.0 授权使用。音效取自 OpenGameArt 的 CC0 素材。")))
	_layout_ov()

## The picture for a piece of gear: its weapon class, or its slot.
func item_icon(it: Dictionary) -> String:
	if str(it.get("s", "")) == "wep":
		var w := Icons.weapon(str(it.get("look", {}).get("wep", "sword")))
		return w if w != "" else "w_sword"
	return "g_" + str(it.get("s", ""))

func _eqbtn(bb: String, on: bool, cb: Callable, icon := "") -> Button:
	var b := _btn("", cb)
	b.custom_minimum_size = Vector2(176 if icon != "" else 124, 54)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if on:
		b.add_theme_stylebox_override("normal", _sb(Color(0.94, 0.72, 0.29, 0.2), GOLD, 1, 10))
	else:
		b.add_theme_stylebox_override("normal", _sb(Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.2), 1, 10))
	var r := _rt(bb, 14)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.offset_left = 8
	if icon != "":
		var ic := Icons.icon(icon, 40)
		ic.set_anchors_preset(Control.PRESET_CENTER_LEFT)
		ic.offset_left = 5
		ic.offset_right = 45
		ic.offset_top = -20
		ic.offset_bottom = 20
		b.add_child(ic)
		r.offset_left = 50
	r.offset_top = 5
	r.offset_right = -6
	r.offset_bottom = -4
	r.fit_content = false
	b.add_child(r)
	b.resized.connect(func():
		var h := r.get_content_height() + 10
		if h > b.custom_minimum_size.y:
			b.custom_minimum_size.y = h)
	return b

# ---- the world map --------------------------------------------------------------------------------
var map_k := 1.0
var map_grid := {}

func _size_map() -> void:
	var xs := []
	var zs := []
	for id in D.WPOS:
		xs.append(D.WPOS[id][0])
		zs.append(D.WPOS[id][1])
	var tall := size.y > size.x
	var CW := 108.0 if tall else 150.0
	var CH := 112.0 if tall else 96.0
	var x0: int = xs.min()
	var z0: int = zs.min()
	var wd := (int(xs.max()) - x0 + 1) * CW
	var ht := (int(zs.max()) - z0 + 1) * CH
	var bw := minf(760.0, size.x - 32) - 28
	map_k = minf(bw / wd, maxf(0.3, (size.y - 170) / ht))
	map_grid = {"CW": CW, "CH": CH, "x0": x0, "z0": z0, "tall": tall}
	map_c.custom_minimum_size = Vector2(wd, ht) * map_k
	map_c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	map_c.queue_redraw()

func _seen(id: String) -> bool:
	return G.truthy(G.S.f.get("v_" + id)) or id == G.S.area

func _area_quest(id: String) -> bool:
	if id == G.S.area:
		for n in W.NPCS:
			if W.npc_marked(n):
				return true
		return false
	for n in D.AREAS[id].get("npcs", []):
		var key: String = id + ".npc." + n.id + ".mark"
		if D.has_cond(key) and D.cond(key):
			return true
	return false

func _map_known() -> Array:
	var known := []
	for id in D.AREAS:
		if not D.WPOS.has(id):
			continue
		if _seen(id):
			if not known.has(id):
				known.append(id)
			for ex in D.AREAS[id].get("exits", []):
				if D.WPOS.has(ex.to) and not known.has(ex.to):
					known.append(ex.to)
	return known

func _cell_c(id: String) -> Vector2:
	return Vector2((D.WPOS[id][0] - map_grid.x0 + 0.5) * map_grid.CW, (D.WPOS[id][1] - map_grid.z0 + 0.5) * map_grid.CH) * map_k

func _draw_map() -> void:
	if map_grid.is_empty():
		return
	var c := map_c
	var k := map_k
	var known := _map_known()
	var drawn := {}
	for id in known:
		for ex in D.AREAS[id].get("exits", []):
			var to: String = ex.to
			if not known.has(to) or not D.WPOS.has(to):
				continue
			var key := "-".join([id, to] if id < to else [to, id])
			if drawn.has(key):
				continue
			drawn[key] = 1
			var both := _seen(id) and _seen(to)
			var a := _cell_c(id)
			var b := _cell_c(to)
			if both:
				c.draw_line(a, b, Color(0.9, 0.75, 0.48, 0.8), 3 * k, true)
			else:
				c.draw_dashed_line(a, b, Color(0.9, 0.75, 0.48, 0.45), 3 * k, 6 * k)
	var FS := maxi(15, int((21 if map_grid.tall else 17) * k * 1.15))
	var FS2 := maxi(11, int((12.5 if map_grid.tall else 10.0) * k * 1.2))
	map_cells = []
	for id in known:
		var A2: Dictionary = D.AREAS[id]
		var here: bool = id == G.S.area
		var v := _seen(id)
		var ctr := _cell_c(id)
		var w: float = (map_grid.CW - 34) * k
		var hh: float = (map_grid.CH - 34) * k
		var r := Rect2(ctr - Vector2(w, hh) / 2, Vector2(w, hh))
		var locked := false
		if not v:
			for o in D.AREAS:
				for ex in D.AREAS[o].get("exits", []):
					if ex.to == id and _seen(o) and D.has_cond(o + ".exit." + id):
						locked = not D.cond(o + ".exit." + id)
		var fill := D.col(A2.ground, 0.55) if v else Color(0.165, 0.141, 0.188, 0.8)
		c.draw_rect(r, fill)
		c.draw_rect(r, Color("#ffd060") if here else Color(0.9, 0.75, 0.48, 0.47), false, 4.0 if here else 1.5)
		_ctext(c, FC, A2.name, ctr.x, ctr.y + (-2 if v else 4) * k + FS * 0.2, FS, Color("#f6e2b6") if v else Color("#9a8e86"), 4)
		if v:
			_ctext(c, FR, "你在这里" if here else "点此前往", ctr.x, ctr.y + 18 * k + FS2 * 0.3, FS2, Color("#e8dcc8"), 3)
			if not here:
				map_cells.append({"r": r, "id": id})
		else:
			_ctext(c, FR, "封印未破" if locked else "尚未踏足", ctr.x, ctr.y + 22 * k + FS2 * 0.3, FS2, Color("#9a8e86"), 0)
		if v and _area_quest(id):
			var q := Vector2(r.end.x - 6 * k, r.position.y + 6 * k)
			c.draw_circle(q, 9 * k + 1.5, BLACK, true, -1, true)
			c.draw_circle(q, 9 * k, Color("#ffd23a"), true, -1, true)
			_ctext(c, FB, "！", q.x, q.y + 13 * k * 0.36, int(13 * k), BLACK, 0)
		if here:
			var p := r.position + Vector2(10, 10) * k
			c.draw_circle(p, 5 * k + 1.5, BLACK, true, -1, true)
			c.draw_circle(p, 5 * k, Color.WHITE, true, -1, true)

func _map_input(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	for m in map_cells:
		if m.r.has_point(ev.position):
			A.sfx("ui")
			if W.fight != null or W.near > 0:
				toast("敌人环伺，脱不开身", 1.8)
				close_map()
				return
			close_map()
			W.guide.stop()
			W.go_area(m.id)
			return

func open_map() -> void:
	if state != "play" or dl != null or W.transit or Coop.on:
		return
	W.IN.atkHeld = false
	W.IN.skHeld.clear()
	W.IN.jx = 0.0
	W.IN.jy = 0.0
	map_heading.text = "江湖地图  ·  ◇ " + LANDMARK_NAMES[W.AREA_ID]
	show_ov("wmap")
	_size_map()

func close_map() -> void:
	hide_ov()

# ---- text helpers -------------------------------------------------------------------------------
static func _ctext(c: CanvasItem, f: Font, s: String, cx: float, by: float, sz: int, col: Color, ow := 0, oc := Color(0, 0, 0, 0.88)) -> void:
	if sz < 2:
		return
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var p := Vector2(cx - w / 2, by)
	if ow > 0:
		c.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, ow, oc)
	c.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)

func _text(f: Font, s: String, p: Vector2, sz: int, col: Color, ow := 0, oc := Color(0, 0, 0, 0.88)) -> void:
	if ow > 0:
		draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, ow, oc)
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)

func _tw(f: Font, s: String, sz: int) -> float:
	return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x

## text centred on a point
func _tm(f: Font, s: String, c: Vector2, sz: int, col: Color, ow := 0, oc := Color(0, 0, 0, 0.88)) -> void:
	_ctext(self, f, s, c.x, c.y + (f.get_ascent(sz) - f.get_descent(sz)) * 0.5, sz, col, ow, oc)

# ---- the small API the game calls ---------------------------------------------------------------------
func toast(t: String, d := 2.4) -> void:
	toast_txt = t
	toast_t = d
	toast_a = 1.0

func flash(v: float) -> void:
	if not G.S.get("flashes", true): return
	flash_v = maxf(flash_v, v)

func banner(t: String, sub := "") -> void:
	banner_txt = t
	banner_sub = sub
	banner_t = 2.2

func num(x: float, y: float, z: float, t: String, cls := "") -> void:
	var n: Dictionary = NUMS[num_i % NUMS.size()]
	num_i += 1
	var side := randf_range(-0.3, 0.3)
	if cls in HITS:
		# blows that land close together climb one above another instead of covering each other
		var up := 0
		for o in NUMS:
			if o.l > 0 and o.c in HITS and not is_same(o, n) and o.d - o.l < 0.3 and absf(o.x - x) < 1.3 and absf(o.z - z) < 1.3:
				up += 1
				if cls == "c" and o.c == "c":
					o.l = minf(o.l, 0.3)        # the last 会心 gives way to this one
		up = up % 5
		y += 0.62 * up
		side = (0.45 if up % 2 else -0.45) * minf(up, 2) * 0.7 + randf_range(-0.12, 0.12)
	n.t = t
	n.c = cls
	n.d = 1.05 if cls == "c" else 0.85
	n.l = n.d
	n.sd = randi() % 1000
	n.x = x + side
	n.y = y
	n.z = z
	n.vx = randf_range(-0.8, 0.8) * (0.2 if cls in HITS else 1.0)

func boss_bar(e) -> void:
	boss_e = e
	if e != null:
		boss_lag = 1.0

# ---- the cut-in: a band across the screen with the hero up close and the move's name ----------
var cut = null            # {title, sub, col, t, d}
var cut_clip: Control
var cut_ch: Node2D

func cutin(title: String, sub: String, col: Color, d: float) -> void:
	if not G.S.get("cine", true): return
	cut = {"title": title, "sub": sub, "col": col, "t": 0.0, "d": d}
	if cut_clip == null:
		cut_clip = Control.new()
		cut_clip.clip_contents = true
		cut_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cut_clip)
		cut_ch = Node2D.new()
		cut_ch.set_script(load("res://scripts/chara.gd"))
		cut_clip.add_child(cut_ch)
	cut_ch.setup(W.player_ch.o)
	cut_ch.face = PI * 0.5
	cut_clip.show()
	_cut_step(0.0)

func _cut_band() -> Rect2:
	# across the lower third, so the fight in the middle stays in view
	var h := clampf(size.y * 0.24, 100.0, 170.0)
	return Rect2(0, size.y * 0.76 - h * 0.5, size.x, h)

func _cut_k() -> float:
	if cut == null:
		return 0.0
	return clampf(cut.t / 0.1, 0.0, 1.0) * clampf((cut.d - cut.t) / 0.14, 0.0, 1.0)

func _cut_step(rdt: float) -> void:
	if cut == null:
		return
	cut.t += rdt
	if cut.t >= cut.d:
		cut = null
		cut_clip.hide()
		return
	var b := _cut_band()
	var k := _cut_k()
	cut_clip.position = b.position
	cut_clip.size = b.size
	var sc := b.size.y / 26.0
	cut_ch.scale = Vector2(sc, sc)
	# the figure slides in from the left and keeps drifting, sword arm swinging
	cut_ch.position = Vector2(b.size.x * (0.26 - (1.0 - k) * 0.3) + cut.t * 26.0, b.size.y + sc * 13.0)
	cut_ch.act = {"ty": "slash", "p": clampf(0.15 + cut.t / cut.d * 0.75, 0.0, 1.0), "dir": 1}
	cut_ch.modulate.a = k
	cut_ch.queue_redraw()

func _draw_cut() -> void:
	if cut == null:
		return
	var k := _cut_k()
	var b := _cut_band()
	var col: Color = cut.col
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.3 * k))
	var ink := Color(0.05, 0.03, 0.08, 0.86 * k)
	draw_rect(b, ink)
	# speed lines racing across the band
	for i in 14:
		var yy := b.position.y + b.size.y * fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
		var ln := b.size.x * (0.15 + 0.3 * fposmod(sin(i * 78.233) * 43758.5453, 1.0))
		var xx := fposmod(i * 211.0 + cut.t * (1800.0 + i * 90.0), b.size.x + ln) - ln
		draw_line(Vector2(xx, yy), Vector2(xx + ln, yy), Color(col, 0.28 * k), 1.5)
	draw_rect(Rect2(b.position.x, b.position.y - 3, b.size.x, 3), Color(col, k))
	draw_rect(Rect2(b.position.x, b.end.y, b.size.x, 3), Color(col, k))
	# the name, brushed in from the right
	var sz := int(b.size.y * 0.46)
	var tx := b.size.x * (0.68 + (1.0 - k) * 0.2)
	var cy := b.position.y + b.size.y * 0.5
	if str(cut.sub) != "":
		_ctext(self, FC, cut.sub, tx, cy - sz * 0.42, int(sz * 0.42), Color(col.lightened(0.3), k), 5, Color(0, 0, 0, 0.8 * k))
		_ctext(self, FC, cut.title, tx, cy + sz * 0.62, sz, Color(Color("#fff6e0"), k), 9, Color(col.darkened(0.55), k))
	else:
		_ctext(self, FC, cut.title, tx, cy + sz * 0.36, sz, Color(Color("#fff6e0"), k), 9, Color(col.darkened(0.55), k))

func boss_card(name: String) -> void:
	var sp := name.rfind(" ")
	card_small = name.substr(0, sp) if sp > 0 else ""
	card_big = name.substr(sp + 1) if sp > 0 else name
	card_on = true
	card_t = 0.0
	banner_t = 0.0

func boss_card_off() -> void:
	card_on = false

func fade(a: float) -> void:
	fade_to = a

func upd_wbtn() -> void:
	pass

func cycle_wep() -> void:
	var L: Array = G.owned_weps()
	if L.size() < 2 or W.busy():
		return
	var i := L.find(G.S.eq.wep)
	var n: String = L[(i + 1) % L.size()]
	G.equip(n)
	A.sfx("ui")
	var wc := G.wc_of(n)
	toast("换上「" + Gear.title(n) + "」· " + str(D.WC.get(wc, {}).get("art", "")), 1.8)
	W.burst(W.P.x, 1.2, W.P.z, 16, 0xfff0c0, 4, {"life": 0.4, "gr": 0})

func build_skills() -> void:
	SKB = []
	for k in G.S.sk:
		SKB.append({"k": k, "c": Vector2.ZERO, "r": 26.0, "cd": "", "rdy": 0.0})
	layout()

func upd_sk_badges() -> void:
	pass

func _is_fs() -> bool:
	var m := DisplayServer.window_get_mode()
	return m == DisplayServer.WINDOW_MODE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN

func toggle_fs() -> void:
	if not fs_ok:
		return
	if _is_fs():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

## keyboard shortcuts the interface owns; true when the key was used here
func key(k: int) -> bool:
	if state == "title":
		if k == KEY_ENTER or k == KEY_KP_ENTER:
			if restore_btn.visible:
				_restore()
			else:
				_start(G.has_save and not restart_pending)
		elif k == KEY_ESCAPE and restart_pending:
			show_title()
		return true
	if dl != null:
		if k >= KEY_1 and k <= KEY_9:
			var n := k - KEY_1
			if dl.shown and n < dl.os.size():
				pick(dl.os[n])
		elif (k == KEY_SPACE or k == KEY_ENTER or k == KEY_KP_ENTER) and dl.i < dl.nd.t.length():
			finish_type()
		elif (k == KEY_SPACE or k == KEY_ENTER or k == KEY_KP_ENTER) and dl.shown and dl.os.size() == 1:
			pick(dl.os[0])
		return true
	if state != "play":
		if state == "lesson":
			if k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE, KEY_E, KEY_J]:
				close_lesson()
		elif k == KEY_ESCAPE and state == "menu":
			close_menu()
		elif state == "map" and (k == KEY_ESCAPE or k == KEY_M):
			close_map()
		elif state in ["coopm", "pvshop", "pvtab"] and k == KEY_ESCAPE:
			hide_ov()
		elif state == "coop" and k == KEY_ESCAPE and W.coop.phase == "off":
			show_title()
		return true
	match k:
		KEY_M:
			open_map()
			return true
		KEY_ESCAPE:
			open_menu()
			return true
		KEY_F:
			toggle_fs()
			return true
		KEY_G:
			if goal_k != "" or W.guide.on:
				W.guide.toggle(goal_k)
				hud_t = 0.0
			return true
	return false

# ---- layout -------------------------------------------------------------------------------------------
func layout() -> void:
	slot_keys = [G.key_name(KEY_U), G.key_name(KEY_I), G.key_name(KEY_O), G.key_name(KEY_L)]
	if title_help:
		title_help.text = "手机：左侧移动 · 刀刃连击 · 奔跑小人翻滚 · 药瓶回血 · 准星锁定 · 气泡交谈\n电脑：%s 移动 · %s 攻 · %s 或空格 闪 · %s 武学 · %s 用药 · %s 锁定 · %s 交谈 · %s 地图" % [
			G.key_name(KEY_W) + G.key_name(KEY_A) + G.key_name(KEY_S) + G.key_name(KEY_D),
			G.key_name(KEY_J), G.key_name(KEY_K), " ".join(slot_keys), G.key_name(KEY_H),
			G.key_name(KEY_R), G.key_name(KEY_E), G.key_name(KEY_M)]
	if dlg_text:
		dlg_text.add_theme_font_size_override("font_size", 20 if G.S.get("large_text", false) else 17)
	safe = {"l": 0.0, "t": 0.0, "r": 0.0, "b": 0.0}
	if OS.has_feature("mobile"):
		var ws := Vector2(DisplayServer.window_get_size())
		var sa := DisplayServer.get_display_safe_area()
		if sa.size.x > 0 and ws.x > 0:
			var kk := size.x / ws.x
			safe = {"l": maxf(0, sa.position.x * kk), "t": maxf(0, sa.position.y * kk), "r": maxf(0, (ws.x - sa.end.x) * kk), "b": maxf(0, (ws.y - sa.end.y) * kk)}
	# A squarer screen (a folding phone opened, a tablet) is held in both hands
	# with more room around the thumbs: the cluster grows a little there.
	sm = 0.9 if minf(size.x, size.y) < 340 else (1.12 if size.x < size.y * 1.4 else 1.0)
	var preset := int(G.S.get("layout", 0))
	var edge := 16.0 if preset == 1 else 0.0
	var rise := 32.0 if preset == 2 and size.y > 420 else 0.0
	var cx = 70 * sm + 16 + safe.r - edge
	var cy = 74 * sm + 16 + safe.b + rise
	var at := func(r: float, b: float) -> Vector2: return Vector2(size.x - r, size.y - b)
	BTN.atk = {"c": at.call(cx, cy), "r": 47.0 * sm}
	var da := deg_to_rad(116.0)
	var pa := deg_to_rad(34.0)
	BTN.dodge = {"c": at.call(cx + sin(da) * 110 * sm, cy + cos(da) * 110 * sm), "r": 32.0 * sm}
	BTN.salve = {"c": at.call(cx + sin(pa) * 178 * sm, cy + cos(pa) * 178 * sm), "r": 23.0 * sm}
	BTN.lock = {"c": at.call(cx + 23 * sm, cy + 177 * sm), "r": 22.0 * sm}
	var angs := [-12, 19, 50, 81]
	for i in SKB.size():
		var a := deg_to_rad(float(angs[i]))
		SKB[i].c = at.call(cx + sin(a) * 104 * sm, cy + cos(a) * 104 * sm)
		SKB[i].r = 29.0 * sm
	joy.home = Vector2(90 + safe.l - edge, size.y - 110 - safe.b - rise)
	if joy.id < 0:
		joy.o = joy.home
	var top = 10 + safe.t
	var right = size.x - 12 - safe.r
	topr = {}
	var x = right
	topr.menu = Rect2(x - 44, top, 44, 44)
	x -= 52
	if fs_ok:
		topr.fs = Rect2(x - 44, top, 44, 44)
		x -= 52
	topr.wep = Rect2(x - 44, top, 44, 44)
	topr.alg_x = x
	mini_r = minf(43.0, size.y * 0.11)
	mini_c = Vector2(right - mini_r, top + 46 + mini_r)
	if dlg_box and dlg_box.visible:
		_layout_dlg()
	_layout_ov()

# ---- touch input -------------------------------------------------------------------------------------
func _ctl_on() -> bool:
	return state == "play" and dl == null and W.CINE == null

## Swiping a long page (the arts list, the journal...) scrolls it. The built-in
## touch scrolling of ScrollContainer never sees a finger that lands on the
## panel or a row, so the overlay pages are scrolled here instead.
var _sw := {"id": -1, "sc": null, "acc": 0.0, "on": false, "v": 0.0, "y": 0.0}
var _swiped := false

func _ov_sc_at(p: Vector2) -> ScrollContainer:
	if map_c and map_c.is_visible_in_tree() and (map_c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, map_c.size)).has_point(p):
		return null   # the world map pans itself
	var best: ScrollContainer = null
	var bi := -1
	for k in OV:
		var o: Dictionary = OV[k]
		var sc: ScrollContainer = o.sc
		# touches come in screen pixels; the UI layer is scaled
		if not o.root.visible or not (sc.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, sc.size)).has_point(p):
			continue
		if sc.get_v_scroll_bar().max_value <= sc.size.y + 1:
			continue
		if o.root.get_index() > bi:
			bi = o.root.get_index()
			best = sc
	return best

func _swipe(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			if _sw.id == -1:
				_swiped = false
				_sw.v = 0.0
				var sc := _ov_sc_at(ev.position)
				if sc:
					_sw.id = ev.index
					_sw.sc = sc
					_sw.acc = 0.0
					_sw.on = false
					_sw.y = float(sc.scroll_vertical)
		elif ev.index == _sw.id:
			_sw.id = -1
			if not _sw.on:
				_sw.v = 0.0
	elif ev is InputEventScreenDrag and ev.index == _sw.id and is_instance_valid(_sw.sc):
		var k: float = 1.0 / maxf(0.01, _sw.sc.get_global_transform_with_canvas().get_scale().y)
		_sw.acc += ev.relative.y
		if not _sw.on and absf(_sw.acc) > 10.0:
			_sw.on = true
			_swiped = true
		if _sw.on:
			_sw.y = clampf(_sw.y - ev.relative.y * k, 0.0, _sw.sc.get_v_scroll_bar().max_value - _sw.sc.size.y)
			_sw.sc.scroll_vertical = int(_sw.y)
			_sw.v = lerpf(_sw.v, -ev.velocity.y * k, 0.5)

## the list keeps gliding a little after the finger lets go
func _swipe_glide(dt: float) -> void:
	if _sw.id != -1:
		return   # still under the finger
	if absf(_sw.v) < 30.0 or not is_instance_valid(_sw.sc) or not _sw.sc.is_visible_in_tree():
		_sw.v = 0.0
		return
	_sw.y = clampf(_sw.y + _sw.v * dt, 0.0, _sw.sc.get_v_scroll_bar().max_value - _sw.sc.size.y)
	_sw.sc.scroll_vertical = int(_sw.y)
	_sw.v *= exp(-dt * 4.0)

func _input(ev: InputEvent) -> void:
	_swipe(ev)
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_touch_down(ev.index, ev.position)
		else:
			_touch_up(ev.index)
	elif ev is InputEventScreenDrag:
		if ev.index == joy.id:
			_joy_move(ev.position)

func _touch_down(i: int, p: Vector2) -> void:
	if state == "play" and dl != null:
		if dl.i < dl.nd.t.length() and not Rect2(dlg_opts.global_position, dlg_opts.size).has_point(p):
			finish_type()
		return
	if state != "play" or W.transit:
		return
	# top-right buttons and the minimap
	if cine_a > 0.5:
		if topr.menu.has_point(p):
			A.sfx("ui")
			open_menu()
			return
		if topr.has("fs") and topr.fs.has_point(p):
			A.sfx("ui")
			toggle_fs()
			return
		if G.owned_weps().size() > 1 and topr.wep.has_point(p):
			cycle_wep()
			return
		if p.distance_to(mini_c) < mini_r + 4:
			A.sfx("ui")
			open_map()
			return
	if not _ctl_on():
		return
	if cine_a > 0.5 and goal_r.has_point(p):
		W.guide.toggle(goal_k)
		hud_t = 0.0
		return
	var hitb := ""
	for b in ["atk", "dodge", "salve", "lock"]:
		if p.distance_to(BTN[b].c) < BTN[b].r + 8:
			hitb = b
	for j in SKB.size():
		if p.distance_to(SKB[j].c) < SKB[j].r + 6:
			hitb = "sk" + str(j)
	if hitb != "":
		touch_of[i] = hitb
		pressed[hitb] = true
		match hitb:
			"atk":
				W.IN.atkHeld = true
				W.IN.atkP = true
			"dodge":
				W.IN.dodgeP = true
			"lock":
				W.toggle_lock()
			"salve":
				W.use_salve()
			_:
				W.IN.skP = int(hitb.substr(2))
				W.IN.skHeld[int(hitb.substr(2))] = true
		return
	if joy.id < 0 and p.x < size.x * 0.6:
		joy.id = i
		joy.o = p
		joy.k = Vector2.ZERO
		joy.on = true

func _joy_move(p: Vector2) -> void:
	var d = p - joy.o
	var l = d.length()
	var mx := 52.0
	if l > mx:
		d *= mx / l
	joy.k = d
	var k := minf(1.0, l / mx)
	var dz := 0.0 if k < 0.16 else (k - 0.16) / 0.84
	if l > 0:
		W.IN.jx = d.x / minf(l, mx) * dz
		W.IN.jy = d.y / minf(l, mx) * dz

func _touch_up(i: int) -> void:
	if i == joy.id:
		joy.id = -1
		joy.on = false
		joy.k = Vector2.ZERO
		joy.o = joy.home
		W.IN.jx = 0.0
		W.IN.jy = 0.0
	if touch_of.has(i):
		var b: String = touch_of[i]
		touch_of.erase(i)
		pressed.erase(b)
		if b == "atk":
			W.IN.atkHeld = false
		elif b.begins_with("sk"):
			W.IN.skHeld.erase(int(b.substr(2)))

func _end_touches() -> void:
	for i in touch_of.keys():
		_touch_up(i)
	if joy.id >= 0:
		_touch_up(joy.id)

# ---- per frame ------------------------------------------------------------------------------------------
## The open overlay in the 山水 look's paper and ink, or back in its own colours.
## Runs when one opens and a few times a second, to catch rebuilt contents.
var _paper_t := 0.0

func _paper_ov() -> void:
	var on := inked()
	RewardCard.paper = on
	for k in OV:
		var r: Control = OV[k].root
		if r.visible or r.get_meta("paper_seen", false) != on:
			r.set_meta("paper_seen", on)
			Paper.apply(r, on)
			r.queue_redraw()

func _process(delta: float) -> void:
	_lesson_tick(delta)
	_paper_t -= delta
	if _paper_t <= 0.0:
		_paper_t = 0.25
		_paper_ov()
	_swipe_glide(delta)
	var rdt := minf(0.05, delta)
	t_now += rdt
	var S: Dictionary = G.S
	if dl != null and dl.i < dl.nd.t.length():
		dl.i += rdt * 55
		dlg_text.visible_characters = int(dl.i)
		if dl.i >= dl.nd.t.length():
			finish_type()
	# numbers
	for n in NUMS:
		if n.l <= 0:
			continue
		n.l -= rdt
		n.y += rdt * (0.55 if n.c == "c" else (1.6 if n.c in HITS and n.l > 0.6 else (3.0 if n.l > 0.6 else 0.8)))
		n.x += n.vx * rdt
	if state != "title":
		var hf := maxf(0.0, float(S.hp) / float(S.mhp))
		if hf >= hp_lag:
			hp_lag = hf
			hp_hold = 0.35
		else:
			hp_hold -= rdt
			if hp_hold <= 0:
				hp_lag = move_toward(hp_lag, hf, rdt * 1.4)
		if boss_e != null:
			var bf := maxf(0.0, float(boss_e.hp) / float(boss_e.mhp))
			if bf >= boss_lag:
				boss_lag = bf
				boss_hold = 0.35
			else:
				boss_hold -= rdt
				if boss_hold <= 0:
					boss_lag = move_toward(boss_lag, bf, rdt * 1.2)
		hud_t -= rdt
		if hud_t <= 0:
			hud_t = 0.3
			_tutor()
			var q = null
			for x in G.quests():
				if not G.truthy(x.get("d")):
					q = x
					break
			var gtx: String = q.t if q != null else "江湖路远，随意闯荡"
			goal_k = q.get("k", "") if q != null and q.has("to") else ""
			if Coop.on:
				gtx = ""
				goal_k = ""
			elif W.guide.on:
				gtx = W.guide.line()
			elif W.AREA_ID == "cave":
				gtx = W.cave_line()
				goal_k = ""
			if gtx != goal_txt:
				goal_txt = gtx
				goal_dim = 8.0
			else:
				goal_dim -= 0.3
		if W.P.combo >= 2:
			combo_n = W.P.combo
		combo_a = move_toward(combo_a, 1.0 if W.P.combo >= 2 else 0.0, rdt * 4)
		for b in SKB:
			var cd := maxf(0.0, float(W.P.cd.get(b.k, 0.0)))
			var cs := "" if cd <= 0.05 else (("%.1f" % cd) if cd < 1 else str(int(ceil(cd))))
			if cs == "" and b.cd != "":
				b.rdy = 0.5
			b.cd = cs
			b.rdy = maxf(0.0, b.rdy - rdt)
	toast_t -= rdt
	toast_a = move_toward(toast_a, 1.0 if toast_t > 0 else 0.0, rdt / 0.3)
	grade_t -= rdt
	grade_a = move_toward(grade_a, 1.0 if grade_t > 0 else 0.0, rdt / 0.3)
	banner_t -= rdt
	banner_a = move_toward(banner_a, 1.0 if banner_t > 0 else 0.0, rdt / 0.6)
	if card_on:
		card_t += rdt
	card_a = move_toward(card_a, 1.0 if card_on else 0.0, rdt / 0.4)
	flash_v = maxf(0.0, flash_v - rdt * 3)
	vig = maxf(0.0, vig - rdt * 2)
	fade_a = move_toward(fade_a, fade_to, rdt / 0.35)
	var lb_on: bool = dl != null or W.CINE != null or state == "end" or cut != null
	lb = move_toward(lb, 1.0 if lb_on else 0.0, rdt / (0.14 if cut != null else 0.45))
	_cut_step(rdt)
	cine_a = move_toward(cine_a, 0.0 if W.CINE != null else 1.0, rdt / 0.3)
	if dl != null and not dlg_box.visible:
		dlg_box.show()
	queue_redraw()
	topfx.queue_redraw()

func _tutor() -> void:
	var F: Dictionary = G.S.f
	if G.truthy(F.get("t_done")) or state != "play" or dl != null or W.P.dead:
		tip_on = false
		return
	var t := ""
	if W.near > 0 or W.fight != null:
		if not G.truthy(F.get("t_atk")):
			if W.P.combo >= 3:
				F.t_atk = 1
			else:
				t = "按住刀刃图标连续出招" if coarse else "按住 %s 连续出招" % G.key_name(KEY_J)
		elif not G.truthy(F.get("t_dg")):
			if W.P.roll > 0:
				F.t_dg = 1
			else:
				t = "斜纹范围点奔跑小人翻滚躲开，双线范围也可以点刀刃迎击" if coarse else "斜纹范围：按 %s 或空格翻滚躲开。双线范围：也可以迎着按 %s 拼招" % [G.key_name(KEY_K), G.key_name(KEY_J)]
		elif not G.truthy(F.get("t_sk")):
			var any := false
			for v in W.P.cd.values():
				if v > 0:
					any = true
			if any:
				F.t_sk = 1
			elif G.S.sk.size():
				t = "内力够时，点刀刃旁边的招式图标施展武学" if coarse else "内力够时，按 %s 施展武学" % slot_keys[0]
			else:
				F.t_sk = 1
		elif not G.truthy(F.get("t_pf")):
			tip_pf += 0.3
			if W.P.perf or tip_pf > 9:
				F.t_pf = 1
				F.t_done = 1
			else:
				t = "在敌人出招的一瞬间翻滚，可触发「身法」并回复内力"
	if t != "":
		if not tip_on or toast_t < 0.7:
			toast(t, 0.9)
			tip_on = true
	else:
		tip_on = false

# ---- drawing: the HUD -----------------------------------------------------------------------------------------
func _draw() -> void:
	if W == null or W.cam == null:
		return
	if state in ["menu", "map"]:
		return
	_draw_world_text()
	if state == "title" or (state == "coop" and not Coop.on):
		_draw_banner()
		return
	var vv := maxf(vig, (0.45 + sin(t_now * 6) * 0.15) if (float(G.S.hp) < float(G.S.mhp) * 0.25 and state == "play") else 0.0)
	if vv > 0.01 and G.S.get("flashes", true):
		_edge_frame(self, size, 130.0, Color(0.82, 0.06, 0.06, 0.5 * minf(1.0, vv)), Color(0.82, 0.06, 0.06, 0.0), Color(0, 0, 0, 0))
	_draw_nums()
	_draw_arrows()
	# letterbox
	if lb > 0.001:
		var h := minf(size.y * 0.09, 64.0) * (1.0 - pow(1.0 - lb, 3))
		draw_rect(Rect2(0, 0, size.x, h), BLACK)
		draw_rect(Rect2(0, size.y - h, size.x, h), BLACK)
	_draw_stat()
	if cine_a > 0.01:
		_draw_topr(cine_a)
		_draw_mini(cine_a)
		_draw_boss(cine_a)
	_draw_cut()
	_draw_card()
	_draw_banner()
	_draw_combo()
	_draw_toast()
	_draw_grade()
	if _ctl_on() and cine_a > 0.01:
		_draw_controls(cine_a)
	if W.profile and state == "play":
		_tm(FB, W.profile_text, Vector2(size.x * 0.5, size.y - 14), 13, CREAM, 4)

func _draw_top() -> void:
	if flash_v > 0.001:
		topfx.draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, flash_v * 0.7))
	if fade_a > 0.001:
		topfx.draw_rect(Rect2(Vector2.ZERO, size), Color(0.043, 0.031, 0.07, fade_a))

## a slanted bar filled from the left with a vertical gradient
func _pbar(x: float, y: float, w: float, h: float, f: float, top: Color, mid: Color, bot: Color) -> void:
	if f <= 0.001:
		return
	var sl := minf(7.0, h * 0.6)
	var fw := (w - sl) * clampf(f, 0, 1)
	for band in 2:
		var t0 := band * 0.5
		var t1 := t0 + 0.5
		var c0 := top if band == 0 else mid
		var c1 := mid if band == 0 else bot
		var l0 := x + sl * (1 - t0)
		var l1 := x + sl * (1 - t1)
		draw_polygon(PackedVector2Array([Vector2(l0, y + h * t0), Vector2(l0 + fw, y + h * t0), Vector2(l1 + fw, y + h * t1), Vector2(l1, y + h * t1)]),
			PackedColorArray([c0, c0, c1, c1]))

func _bar_frame(x: float, y: float, w: float, h: float, rim := Color(0.95, 0.78, 0.45, 0.75)) -> void:
	var sl := minf(7.0, h * 0.6)
	var pts := PackedVector2Array([Vector2(x + sl, y), Vector2(x + w, y), Vector2(x + w - sl, y + h), Vector2(x, y + h)])
	var sh := PackedVector2Array()
	for p in pts:
		sh.append(p + Vector2(0, 2.5))
	draw_colored_polygon(sh, Color(0, 0, 0, 0.35))
	draw_colored_polygon(pts, Color(0.03, 0.02, 0.03, 0.9))
	pts.append(pts[0])
	draw_polyline(pts, rim, 1.4, true)

## the shine along the top of a filled bar, and the notches that cut it in four
func _bar_gloss(x: float, y: float, w: float, h: float, f: float, ticks := true) -> void:
	_pbar(x + 2, y + 1, w - 4, h * 0.42, f, Color(1, 1, 1, 0.36), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.0))
	if ticks:
		var sl := minf(7.0, h * 0.6)
		for i in [1, 2, 3]:
			var tx: float = x + (w - sl) * i / 4.0
			draw_line(Vector2(tx + sl, y), Vector2(tx, y + h), Color(0, 0, 0, 0.28), 1.2, true)

func _diamond(c: Vector2, r: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), col)

## The 山水 look: the HUD is drawn as ink and a red seal on rice paper.
const PAPER := Color(0.93, 0.89, 0.8)
const INKC := Color(0.14, 0.12, 0.1)
const SEAL := Color(0.72, 0.19, 0.15)

static func inked() -> bool:
	return G.S.get("ink", true) != false

func _draw_stat() -> void:
	if inked():
		_draw_stat_ink()
		return
	var S: Dictionary = G.S
	var o := Vector2(10 + safe.l, 10 + safe.t)
	# Keep the health bars clear of alignment when all three top buttons appear.
	var pw := clampf(topr.wep.position.x - o.x - 144.0, 152.0, 330.0)
	# backdrop fading to the right
	draw_polygon(PackedVector2Array([o, o + Vector2(pw, 0), o + Vector2(pw, 68), o + Vector2(0, 68)]),
		PackedColorArray([Color(0.047, 0.035, 0.059, 0.8), Color(0.047, 0.035, 0.059, 0), Color(0.047, 0.035, 0.059, 0), Color(0.047, 0.035, 0.059, 0.8)]))
	var fc := o + Vector2(34, 34)
	draw_circle(fc, 32, Color(0.66, 0.48, 0.2, 0.67), true, -1, true)
	draw_circle(fc, 31, Color(0.05, 0.04, 0.06), true, -1, true)
	draw_circle(fc, 28, GOLD, true, -1, true)
	for i in 6:
		var t := i / 5.0
		draw_circle(fc + Vector2(0, -4) * (1 - t), 26.5 * (1 - t * 0.75), Color("#0c1218").lerp(Color("#3d6a74"), t), true, -1, true)
	# the seal carries the level; experience runs round its rim
	draw_arc(fc, 29.5, 0, TAU, 64, Color(0.36, 0.27, 0.14), 4.0, true)
	var xf := clampf(float(S.xp) / float(30 + int(S.lv) * 25), 0, 1)
	if xf > 0.005:
		draw_arc(fc, 29.5, -PI * 0.5, -PI * 0.5 + TAU * xf, 64, Color("#ffe27a"), 4.0, true)
	draw_arc(fc, 20, PI * 1.2, PI * 1.8, 24, Color(1, 1, 1, 0.13), 3.0, true)
	_tm(FB, str(S.lv), fc + Vector2(0, 1), 30 if int(S.lv) < 10 else 24, Color("#fbecc8"), 5, Color(0, 0, 0, 0.6))
	var bx := o.x + 74
	var bw := pw - 88
	var hf := clampf(float(S.hp) / float(S.mhp), 0, 1)
	var low := hf < 0.25 and hf > 0
	var pu := 0.5 + 0.5 * sin(t_now * 7.0)
	_bar_frame(bx, o.y + 9, bw, 19, Color(1.0, 0.35, 0.25, 0.6 + 0.4 * pu) if low else Color(0.95, 0.78, 0.45, 0.8))
	_pbar(bx + 1, o.y + 10, bw - 2, 17, hp_lag, Color("#fff3d6"), Color("#f0d0a0"), Color("#e8b878"))
	var hot := 0.22 * pu if low else 0.0
	_pbar(bx + 1, o.y + 10, bw - 2, 17, hf, Color(1.0, 0.6 + hot, 0.47 + hot), Color(0.88, 0.25 + hot, 0.18), Color("#7a1214"))
	_bar_gloss(bx + 1, o.y + 10, bw - 2, 17, hf)
	_diamond(Vector2(bx + bw - 1, o.y + 18.5), 5, GOLD)
	_ctext(self, FR, str(int(ceil(S.hp))) + " / " + str(S.mhp), bx + bw / 2, o.y + 23, 11, Color("#fff6e4"), 3)
	var qw := bw * 0.86
	_bar_frame(bx - 3, o.y + 33, qw, 10, Color(0.55, 0.8, 1.0, 0.7))
	var qf := clampf(float(S.qi) / float(S.mqi), 0, 1)
	var sh := fmod(t_now / 2.4, 1.0)
	var ca := Color("#1e6ab0").lerp(Color("#5cc8ff"), 0.5 + 0.5 * sin(sh * TAU))
	_pbar(bx - 2, o.y + 34, qw - 2, 8, qf, Color("#a8e4ff"), ca, Color("#0f3c78"))
	_bar_gloss(bx - 2, o.y + 34, qw - 2, 8, qf, false)
	if qf > 0.03:
		var gx := bx + fmod(t_now * 0.45, 1.0) * (qw - 10) * qf
		draw_line(Vector2(gx + 4, o.y + 35), Vector2(gx, o.y + 41), Color(1, 1, 1, 0.55), 2.0, true)
	_text(FR, "攻 " + str(G.ATK()) + " · 银 " + str(S.silver) + "两" + (" · 铁 %d" % Gear.iron() if Gear.iron() > 0 else ""), Vector2(bx, o.y + 56), 12, PALE, 3)
	# goal
	if goal_txt != "":
		var ga := 0.5 if goal_dim <= 0 else 1.0
		var gw := minf(maxf(_tw(FR, goal_txt, 13) + 64, 120), minf(300.0, size.x * 0.6))
		var gy := o.y + 76
		draw_polygon(PackedVector2Array([Vector2(o.x + 2, gy), Vector2(o.x + 2 + gw, gy), Vector2(o.x + 2 + gw, gy + 26), Vector2(o.x + 2, gy + 26)]),
			PackedColorArray([Color(0.07, 0.05, 0.063, 0.88 * ga), Color(0.07, 0.05, 0.063, 0), Color(0.07, 0.05, 0.063, 0), Color(0.07, 0.05, 0.063, 0.88 * ga)]))
		draw_rect(Rect2(o.x + 2, gy, 2, 26), Color(GOLD, ga))
		_text(FR, goal_txt, Vector2(_goal_tab(o.x, gy, GOLD, Color("#2a1608"), ga), gy + 18), 13, Color(CREAM, ga), 3, Color(0, 0, 0, 0.7 * ga))

## a dry ink line from a to b, heavier in the middle as a brush lays it
func _brush(a: Vector2, b: Vector2, wd: float, col: Color) -> void:
	var n := (b - a).orthogonal().normalized()
	var pts := PackedVector2Array()
	for i in 7:
		var f := i / 6.0
		pts.append(a.lerp(b, f) + n * wd * 0.5 * (0.55 + 0.45 * sin(f * PI)))
	for i in 7:
		var f := 1.0 - i / 6.0
		pts.append(a.lerp(b, f) - n * wd * 0.5 * (0.55 + 0.45 * sin(f * PI)))
	draw_colored_polygon(pts, col)

## a thin bar in an inked frame on paper
func _ink_bar(x: float, y: float, w: float, h: float, f: float, lag: float, col: Color, a := 1.0) -> void:
	draw_rect(Rect2(x, y, w, h), Color(PAPER.darkened(0.06), 0.9 * a))
	if lag > f + 0.002:
		draw_rect(Rect2(x, y, w * clampf(lag, 0, 1), h), Color(col.lerp(PAPER, 0.55), a))
	if f > 0.002:
		draw_rect(Rect2(x, y, w * clampf(f, 0, 1), h), Color(col, a))
		draw_rect(Rect2(x, y, w * clampf(f, 0, 1), maxf(1.0, h * 0.25)), Color(col.lightened(0.25), a))
	_brush(Vector2(x - 2, y - 0.5), Vector2(x + w + 2, y - 0.5), 2.2, Color(INKC, 0.9 * a))
	_brush(Vector2(x - 2, y + h + 0.5), Vector2(x + w + 2, y + h + 0.5), 2.2, Color(INKC, 0.9 * a))
	draw_line(Vector2(x - 0.5, y - 1), Vector2(x - 0.5, y + h + 1), Color(INKC, 0.9 * a), 1.6, true)
	draw_line(Vector2(x + w + 0.5, y - 1), Vector2(x + w + 0.5, y + h + 1), Color(INKC, 0.9 * a), 1.6, true)

## a strip of rice paper behind the HUD, its far end torn soft
func _paper_strip(r: Rect2, a := 1.0) -> void:
	var c0 := Color(PAPER, 0.9 * a)
	var c1 := Color(PAPER, 0.0)
	var mid := r.position.x + r.size.x * 0.7
	draw_rect(Rect2(r.position + Vector2(2, 3), Vector2(r.size.x * 0.7, r.size.y)), Color(0, 0, 0, 0.12 * a))
	draw_rect(Rect2(r.position, Vector2(r.size.x * 0.7, r.size.y)), c0)
	draw_polygon(PackedVector2Array([Vector2(mid, r.position.y), Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y), Vector2(mid, r.end.y)]),
		PackedColorArray([c0, c1, c1, c0]))

func _draw_stat_ink() -> void:
	var S: Dictionary = G.S
	var o := Vector2(10 + safe.l, 10 + safe.t)
	var pw := clampf(topr.wep.position.x - o.x - 144.0, 152.0, 330.0)
	_paper_strip(Rect2(o, Vector2(pw, 64)))
	# the level in a red seal; experience is the ink line beneath it
	var sr := Rect2(o + Vector2(6, 5), Vector2(50, 50))
	draw_rect(Rect2(sr.position + Vector2(1.5, 2), sr.size), Color(0, 0, 0, 0.18))
	draw_rect(sr, SEAL)
	draw_rect(sr.grow(-3.5), Color(PAPER, 0.85), false, 1.5)
	_tm(FB, str(S.lv), sr.get_center() + Vector2(0, 1), 28 if int(S.lv) < 10 else 22, PAPER, 0)
	var xf := clampf(float(S.xp) / float(30 + int(S.lv) * 25), 0, 1)
	draw_rect(Rect2(sr.position.x, sr.end.y + 3, sr.size.x, 3), Color(INKC, 0.18))
	if xf > 0.005:
		draw_rect(Rect2(sr.position.x, sr.end.y + 3, sr.size.x * xf, 3), Color(INKC, 0.85))
	var bx := o.x + 68
	var bw := pw - 84
	var hf := clampf(float(S.hp) / float(S.mhp), 0, 1)
	var low := hf < 0.25 and hf > 0
	var pu := 0.5 + 0.5 * sin(t_now * 7.0)
	_ink_bar(bx, o.y + 10, bw, 12, hf, hp_lag, SEAL.lightened(0.15 * pu) if low else SEAL)
	_text(FR, str(int(ceil(S.hp))) + " / " + str(S.mhp), Vector2(bx + 3, o.y + 35), 11, INKC)
	var qf := clampf(float(S.qi) / float(S.mqi), 0, 1)
	_ink_bar(bx + bw * 0.42, o.y + 28, bw * 0.58, 6, qf, qf, Color(0.22, 0.33, 0.47))
	_text(FR, "攻 " + str(G.ATK()) + " · 银 " + str(S.silver) + "两" + (" · 铁 %d" % Gear.iron() if Gear.iron() > 0 else ""), Vector2(bx, o.y + 53), 12, Color(INKC, 0.85))
	if goal_txt != "":
		var ga := 0.5 if goal_dim <= 0 else 1.0
		var gw := minf(maxf(_tw(FR, goal_txt, 13) + 64, 120), minf(300.0, size.x * 0.6))
		var gy := o.y + 74
		_paper_strip(Rect2(o.x + 2, gy, gw, 26), ga)
		draw_rect(Rect2(o.x + 2, gy, 3, 26), Color(SEAL, ga))
		_text(FR, goal_txt, Vector2(_goal_tab(o.x, gy, SEAL, PAPER, ga), gy + 18), 13, Color(INKC, ga))

## The head of the quest line: a mark, or the 寻路 tab when the line leads somewhere (停下 while the
## hero is on his way). Returns where the words begin.
func _goal_tab(x: float, gy: float, col: Color, ink: Color, ga: float) -> float:
	goal_r = Rect2()
	if goal_k == "" and not W.guide.on:
		_text(FR, "◆", Vector2(x + 12, gy + 17), 9, Color(col, ga))
		return x + 25
	var go: bool = W.guide.on
	var r := Rect2(x + 9, gy + 4, 36, 18)
	draw_style_box(_sb(Color(col, maxf(ga, 0.8)), Color(col, 0), 0, 5), r)
	_text(FB, "停下" if go else "寻路", Vector2(r.position.x + 5, gy + 17.5), 13, ink)
	goal_r = Rect2(x, gy - 7, 52 + _tw(FR, goal_txt, 13), 40)
	return x + 52

func _ib(r: Rect2, glyph: String, a: float, font: Font = null, sz := 20) -> void:
	var c := r.get_center()
	if inked():
		draw_circle(c + Vector2(1, 3), 23, Color(0, 0, 0, 0.16 * a), true, -1, true)
		draw_circle(c, 22, Color(PAPER, 0.95 * a), true, -1, true)
		draw_arc(c, 21, 0, TAU, 40, Color(INKC, 0.85 * a), 2.2, true)
		draw_arc(c, 17.5, PI * 0.9, PI * 1.6, 16, Color(INKC, 0.25 * a), 1.5, true)
		if glyph != "":
			_tm(font if font else FC, glyph, c, sz + 2, Color(INKC, a), 0)
		return
	draw_circle(c + Vector2(0, 3), 25, Color(0, 0, 0, 0.35 * a), true, -1, true)
	draw_circle(c, 25, Color(0, 0, 0, 0.5 * a), true, -1, true)
	draw_circle(c, 22, Color(GOLD, a), true, -1, true)
	draw_circle(c, 20, Color(0.055, 0.043, 0.07, a), true, -1, true)
	draw_circle(c + Vector2(0, -4), 13, Color(0.18, 0.15, 0.2, 0.7 * a), true, -1, true)
	if glyph != "":
		_tm(font if font else FC, glyph, c, sz, Color(Color("#f6e2b6"), a), 0)

func _draw_topr(a: float) -> void:
	_ib(topr.menu, "志", a)
	if topr.has("fs"):
		var r: Rect2 = topr.fs
		_ib(r, "", a)
		var c := r.get_center()
		var col := Color(INKC if inked() else Color("#f6e2b6"), a)
		for sx in [-1, 1]:
			for sy in [-1, 1]:
				var q := c + Vector2(sx * 7, sy * 7)
				draw_line(q, q - Vector2(sx * 5, 0), col, 2)
				draw_line(q, q - Vector2(0, sy * 5), col, 2)
	var ax: float = topr.alg_x
	if G.owned_weps().size() > 1:
		_ib(topr.wep, "", a)
		Icons.paint_swap(self, G.wc_cur(), topr.wep.get_center(), 36, a)
		ax = topr.wep.position.x - 8
	if Coop.pvp:
		return                      # 门派争锋 keeps no 正邪 and no hour
	# alignment
	var w := 124.0
	var r2 := Rect2(ax - w, topr.menu.position.y + 7, w, 30)
	var ink := inked()
	draw_rect(r2, Color(PAPER, 0.9 * a) if ink else Color(0.047, 0.035, 0.059, 0.75 * a))
	draw_rect(r2, Color(INKC, 0.7 * a) if ink else Color(0.9, 0.75, 0.48, 0.25 * a), false, 1.5 if ink else 1.0)
	_tm(FR, "正", Vector2(r2.position.x + 15, r2.get_center().y), 14, Color(INKC if ink else CREAM, a))
	_tm(FR, "邪", Vector2(r2.end.x - 15, r2.get_center().y), 14, Color(SEAL if ink else CREAM, a))
	var bx := r2.position.x + 30
	var by := r2.get_center().y - 4
	var segs := 16
	for i in segs:
		var t := i / float(segs - 1)
		var c := Color("#f6ead0").lerp(Color("#666666"), t * 2) if t < 0.5 else Color("#666666").lerp(Color("#8a1f3e"), (t - 0.5) * 2)
		draw_rect(Rect2(bx + i * 4, by, 4, 8), Color(c, a))
	var mx: float = bx + 64 * clampf((50 - float(G.S.al) / 2) / 100.0, 0, 1)
	draw_rect(Rect2(mx - 4, by - 6, 8, 20), Color(GOLD, 0.35 * a))
	draw_rect(Rect2(mx - 3, by - 4, 6, 16), Color(GOLD, a))
	# the hour and the time on the road
	var night: bool = Saga.dusk()
	var sec := int(Saga.day_t())
	var ct := Saga.hour() + " · %d:%02d" % [sec / 60, sec % 60]
	var cw := _tw(FR, ct, 12)
	var cy := r2.end.y + 15
	var sc := Vector2(r2.end.x - cw - 12, cy - 4)
	if night:
		draw_circle(sc, 5, Color(0.72, 0.8, 1.0, a), true, -1, true)
		draw_circle(sc + Vector2(2.5, -1.5), 4.2, Color(0.05, 0.05, 0.1, a), true, -1, true)
	else:
		draw_circle(sc, 4.5, Color(Color("#ffd76a").lerp(Color("#ff8a4a"), clampf((Saga.phase() - 0.6) / 0.4, 0, 1)), a), true, -1, true)
	if ink:
		_text(FR, ct, Vector2(r2.end.x - cw, cy), 12, Color(INKC, a), 3, Color(PAPER, 0.8 * a))
	else:
		_text(FR, ct, Vector2(r2.end.x - cw, cy), 12, Color(PALE, a), 3)

func _draw_mini(a: float) -> void:
	if W.AREA.is_empty():
		return
	var C := mini_c
	var R := mini_r
	var k: float = R / (D.AR + 4)
	var ink := inked()
	var sq := Rect2(C - Vector2(R + 4, R + 4), Vector2(R + 4, R + 4) * 2)
	if ink:
		# a square of rice paper, the area washed in, an inked border
		draw_rect(Rect2(sq.position + Vector2(2, 3), sq.size), Color(0, 0, 0, 0.18 * a))
		draw_rect(sq, Color(PAPER, 0.97 * a))
		draw_circle(C, D.AR * k + 3, Color(D.col(W.AREA.get("ground", 0x777777)).lerp(PAPER, 0.5), 0.9 * a), true, -1, true)
	else:
		draw_circle(C + Vector2(0, 4), R + 5, Color(0, 0, 0, 0.4 * a), true, -1, true)
		draw_circle(C, R + 5, Color(0, 0, 0, 0.6 * a), true, -1, true)
		draw_circle(C, R, Color(D.col(W.AREA.get("edge", 0x555555)).darkened(0.28), a), true, -1, true)
		draw_circle(C, D.AR * k, Color(D.col(W.AREA.get("ground", 0x777777)).darkened(0.28), a), true, -1, true)
	for sg in W.AV.seg:
		draw_line(C + Vector2(sg[0], sg[1]) * k, C + Vector2(sg[2], sg[3]) * k, Color(0.55, 0.47, 0.36, 0.6 * a) if ink else Color(0.85, 0.77, 0.6, 0.55 * a), maxf(1.5, (sg[4] - 1.2) * 2 * k), true)
	var npccols := {}
	for n in W.NPCS:
		npccols[n.col] = true
	for c in W.COL:
		if npccols.has(c):
			continue
		if c.get("b"):
			var rr := Rect2(C + Vector2(c.x - c.hw, c.z - c.hd) * k, Vector2(c.hw * 2, c.hd * 2) * k)
			draw_rect(rr, Color(INKC, 0.8 * a) if ink else Color(0.29, 0.2, 0.157, a))
			if not ink:
				draw_rect(rr, Color(0.9, 0.75, 0.48, 0.53 * a), false, 1)
		elif c.get("r", 0.0) > 0.7:
			draw_circle(C + Vector2(c.x, c.z) * k, maxf(1.0, c.r * k), Color(0.118, 0.165, 0.11, 0.7 * a), true, -1, true)
	if is_instance_valid(W.landmark):
		var point: Vector2 = C + W.landmark.position / W.U * k
		var diamond := PackedVector2Array([point + Vector2.UP * 6, point + Vector2.RIGHT * 5, point + Vector2.DOWN * 6, point + Vector2.LEFT * 5, point + Vector2.UP * 6])
		draw_polyline(diamond, Color(Color("13272d"), a), 4.0, true)
		draw_polyline(diamond, Color(Color("77eadc"), a), 2.0, true)
	for gt in W.GATES:
		var key: String = W.AREA_ID + ".exit." + gt.to
		var ok := not D.has_cond(key) or D.cond(key)
		var p := C + Vector2(gt.x, gt.z) * k
		var pts := PackedVector2Array([p + Vector2(0, -4), p + Vector2(4, 0), p + Vector2(0, 4), p + Vector2(-4, 0)])
		draw_colored_polygon(pts, Color(Color("#ffd060") if ok else Color("#8a8a8a"), a))
		pts.append(pts[0])
		draw_polyline(pts, Color(0, 0, 0, a), 1.2)
	for n in W.NPCS:
		var q: bool = W.npc_marked(n)
		var p := C + Vector2(n.x, n.z) * k
		draw_circle(p, 3.6 if q else 2.4, Color(Color("#ffd23a") if q else Color("#bfe8ff"), a), true, -1, true)
	for e in W.EN:
		if e.dead or W.is_post(e):
			continue
		var big: bool = e.d.get("boss", false)
		var el: bool = e.get("elite", false)
		var col := Color("#7fd0ff") if e.get("spar") else Color("#ff3a3a") if big else Color("#ffc040") if el else Color("#e04a3a")
		var p := C + Vector2(e.x, e.z) * k
		var rr := 4.5 if big else 3.4 if el else 2.3
		draw_circle(p, rr + 1, Color(0, 0, 0, a), true, -1, true)
		draw_circle(p, rr, Color(col, a), true, -1, true)
	for s in W.SPAWNS:
		if s.has("chief") and not s.done and D.cond(s.ck):
			# the camp of this map's 头目
			var p := C + Vector2(s.x, s.z) * k
			for o in [[6.0, Color(0.05, 0.02, 0.02, a)], [4.4, Color(1.0, 0.25, 0.15, a)]]:
				draw_colored_polygon(PackedVector2Array([p + Vector2(0, -o[0]), p + Vector2(o[0], 0), p + Vector2(0, o[0]), p + Vector2(-o[0], 0)]), o[1])
	if Coop.pvp:
		for e in W.ALL:
			if e.dead or not e.has("uk"):
				continue
			var st: bool = e.uk == "struct"
			if not st and not e.get("ally", false):
				continue
			var pc := Color("#4aa0ff") if int(e.tm) == 0 else Color("#ff5a4a")
			var pq := C + Vector2(e.x, e.z) * k
			if st:
				draw_rect(Rect2(pq - Vector2(4, 4), Vector2(8, 8)), Color(0, 0, 0, a))
				draw_rect(Rect2(pq - Vector2(3, 3), Vector2(6, 6)), Color(pc, a))
			else:
				draw_circle(pq, 2.3, Color(pc, a), true, -1, true)
		for g in W.coop.ghosts():
			if not g.dead and not g.get("hid", false):
				draw_circle(C + Vector2(g.x, g.z) * k, 3.4, Color(Color("#ff8a7a") if g.get("foe", false) else Color("#8ad0ff"), a), true, -1, true)
	var pp: Vector2 = C + Vector2(W.P.x, W.P.z) * k
	var f: float = W.P.face
	var dir := Vector2(sin(f), cos(f))
	var side := Vector2(dir.y, -dir.x)
	var tri := PackedVector2Array([pp + dir * 6.5, pp - dir * 4.5 + side * 4.5, pp - dir * 2, pp - dir * 4.5 - side * 4.5])
	draw_colored_polygon(tri, Color(1, 1, 1, a))
	tri.append(tri[0])
	draw_polyline(tri, Color(0, 0, 0, a), 1.2, true)
	if ink:
		draw_rect(sq, Color(INKC, 0.9 * a), false, 2.0)
		draw_rect(sq.grow(-3.0), Color(INKC, 0.3 * a), false, 1.0)
		# the area's name on a red seal in the corner
		var nm := str(W.AREA.get("name", ""))
		var nw := _tw(FR, nm, 10) + 8
		var sr := Rect2(Vector2(sq.end.x - nw - 3, sq.end.y - 17), Vector2(nw, 14))
		draw_rect(sr, Color(SEAL, a))
		_ctext(self, FR, nm, sr.get_center().x, sr.end.y - 3, 10, Color(PAPER, a), 0)
		_ctext(self, FC, "图", sq.position.x + 10, sq.position.y + 15, 12, Color(INKC, 0.8 * a), 0)
		return
	draw_arc(C, R + 0.5, 0, TAU, 64, Color(GOLD, a), 2.0, true)
	_ctext(self, FR, "图", C.x, C.y - R + 13, 9, Color(Color("#f6e2b6"), 0.75 * a), 3)
	_ctext(self, FR, str(W.AREA.get("name", "")), C.x, C.y + R - 5, 10, Color(Color("#f6e2b6"), a), 3)

func _draw_boss(a: float) -> void:
	if (boss_e == null or boss_e.dead) and Coop.on and Coop.I:
		# a co-op wave's boss, wherever it came from (the host, or a copy of the host's)
		boss_e = null
		for e in Coop.I.ents.values():
			if not e.dead and G.truthy(e.d.get("boss", 0)):
				boss_e = e
				boss_lag = maxf(0.0, float(e.hp) / float(e.mhp))
				break
	if boss_e == null:
		return
	var wide := size.x - 2 * maxf(safe.l, safe.r) >= 950
	var w := minf(size.x * 0.8, minf(480, size.x - 690 - 2 * maxf(safe.l, safe.r)) if wide else 520.0)
	var x := (size.x - w) / 2
	var y = safe.t + (10 if wide else 130)
	var nm: String = boss_e.d.n
	var fxs := []
	for fk in boss_e.get("fx", {}).keys():
		fxs.append(W.FXK_[fk][0])
	if not fxs.is_empty():
		nm += " · " + "·".join(fxs)
	_ctext(self, FC, nm, size.x / 2, y + 22, 26, Color(Color("#fbe7c0"), a), 6, Color(0.1, 0, 0, 0.8 * a))
	var nw := _tw(FC, nm, 26)
	_tm(FR, "❖", Vector2(size.x / 2 - nw / 2 - 16, y + 13), 13, Color(GOLD, a))
	_tm(FR, "❖", Vector2(size.x / 2 + nw / 2 + 16, y + 13), 13, Color(GOLD, a))
	var by = y + 32
	_bar_frame(x, by, w, 14, Color(0.95, 0.78, 0.45, 0.9 * a))
	_pbar(x + 1, by + 1, w - 2, 12, boss_lag, Color("#fff3d6"), Color("#f0d0a0"), Color("#e8b878"))
	_pbar(x + 1, by + 1, w - 2, 12, maxf(0.0, float(boss_e.hp) / float(boss_e.mhp)), Color("#ffb070"), Color("#d0402a"), Color("#7a1410"))
	_bar_gloss(x + 1, by + 1, w - 2, 12, maxf(0.0, float(boss_e.hp) / float(boss_e.mhp)), false)
	for ex in [x + 3, x + w - 3]:
		_diamond(Vector2(ex, by + 7), 8, Color(GOLD, a))
		_diamond(Vector2(ex, by + 7), 4, Color(0.5, 0.08, 0.1, a))
	# the marks where the next stage begins, and the 气绝 bar under the health
	for q in [0.6, 0.3]:
		var mx: float = x + 1 + (w - 2) * q
		draw_line(Vector2(mx, by - 2), Vector2(mx, by + 16), Color(1.0, 0.92, 0.7, (0.9 if float(boss_e.hp) / float(boss_e.mhp) > q else 0.3) * a), 2.0)
	var sgk: float = clampf(float(boss_e.get("sg", 0.0)) / maxf(1.0, float(boss_e.get("sgm", 1.0))), 0.0, 1.0)
	draw_rect(Rect2(x + w * 0.2, by + 17, w * 0.6, 4), Color(0, 0, 0, 0.55 * a))
	draw_rect(Rect2(x + w * 0.2, by + 17, w * 0.6 * sgk, 4), Color(1.0, 0.88, 0.35, a) if float(boss_e.get("daze", 0.0)) <= 0 else Color(1, 1, 1, a))

	if boss_e.has("clock"):
		# a master's shade in the cave: how long this fight has lasted, against the hero's best
		var tt: String = "用时 " + W.clock_txt(boss_e.clock)
		if float(boss_e.best) > 0.0:
			tt += " · 最快 " + W.clock_txt(boss_e.best)
		var late: bool = float(boss_e.best) > 0.0 and float(boss_e.clock) > float(boss_e.best)
		_text(FR, tt, Vector2(x + w - _tw(FR, tt, 13), by + 36), 13, Color(Color("#f0b0a0" if late else "#fbe7c0"), a), 4)
	if boss_e.st == "wind" and boss_e.a and state == "play" and not dl:
		var ty: String = boss_e.a.ty
		var clash := ty in ["arc", "charge"]
		var move: String = {"arc": "横斩", "charge": "突进", "blast": "落击", "slam": "震地", "wave": "气刃", "nova": "飞刃", "spirit": "绝学", "ring": "回环"}.get(ty, "")
		if boss_e.a.get("ult", false) and ty == "slam":
			move = "绝招"
		elif boss_e.a.has("late"):
			move = "慢刀"
		if not move.is_empty():
			var cue := move + (" · 且慢" if boss_e.a.has("late") else " · 迎击" if clash else " · 入圈" if ty == "ring" else " · 闪避")
			var w2 := 122.0 if G.S.get("large_text") else 106.0
			draw_rect(Rect2((size.x - w2) * 0.5, by + 25, w2, 24), Color(0.09, 0.045, 0.03, a * 0.87))
			_ctext(self, FB, cue, size.x * 0.5, by + 43, 18 if G.S.get("large_text") else 15, Color("#ffe695" if clash else "#ffac91"), 1)

func _draw_card() -> void:
	if card_a <= 0.01:
		return
	var y := size.y * 0.34
	if card_small != "":
		var sp := 7.0
		var w := 0.0
		for ch in card_small:
			w += _tw(FR, ch, 14) + sp
		var x := size.x / 2 - (w - sp) / 2
		for ch in card_small:
			_text(FR, ch, Vector2(x, y + 14), 14, Color(GOLD, card_a), 4)
			x += _tw(FR, ch, 14) + sp
	var k := clampf(card_t / 1.6, 0, 1)
	var sz := int(clampf(size.x * 0.09, 40, 84))
	var spacing := sz * lerpf(0.6, 0.18, 1 - pow(1 - k, 2))
	var aa := card_a * clampf(card_t / 0.64, 0, 1)
	var tw := 0.0
	for ch in card_big:
		tw += _tw(FC, ch, sz) + spacing
	tw -= spacing
	var x2 := size.x / 2 - tw / 2
	for ch in card_big:
		_text(FC, ch, Vector2(x2, y + 24 + sz * 0.85), sz, Color(Color("#fff4e0"), aa), 10, Color(0, 0, 0, 0.55 * aa))
		x2 += _tw(FC, ch, sz) + spacing

func _draw_banner() -> void:
	if banner_a <= 0.01:
		return
	var sz := int(clampf(size.x * 0.1, 44, 80))
	var y := size.y * 0.26
	if inked():
		# the area's name brushed in ink with a red seal beside it, as on a painting
		var tw := _tw(FC, banner_txt, sz)
		_ctext(self, FC, banner_txt, size.x / 2, y + sz * 0.9, sz, Color(INKC, banner_a), 10, Color(PAPER, 0.55 * banner_a))
		var sr := Rect2(Vector2(size.x / 2 + tw / 2 + 10, y + sz * 0.3), Vector2(22, 22))
		draw_rect(sr, Color(SEAL, banner_a))
		draw_rect(sr.grow(-3), Color(PAPER, 0.8 * banner_a), false, 1.2)
		if banner_sub != "":
			_ctext(self, FR, banner_sub, size.x / 2, y + sz * 1.1 + 20, 16, Color(INKC, 0.9 * banner_a), 4, Color(PAPER, 0.6 * banner_a))
		return
	_ctext(self, FC, banner_txt, size.x / 2, y + sz * 0.9, sz, Color(1, 1, 1, banner_a), 12, Color(0, 0, 0, 0.5 * banner_a))
	if banner_sub != "":
		_ctext(self, FR, banner_sub, size.x / 2, y + sz * 1.1 + 20, 16, Color(1, 1, 1, 0.85 * banner_a), 4, Color(0, 0, 0, 0.6 * banner_a))

func _draw_combo() -> void:
	if combo_a <= 0.01:
		return
	var a := combo_a
	var r = size.x - 16 - safe.r
	var y := size.y * 0.34
	var s := str(combo_n)
	var sz := 66
	var w := _tw(FC, s, sz)
	_text(FC, s, Vector2(r - w, y + 3 + sz * 0.8), sz, Color(Color("#3a1a08"), a))
	# 气势: the number takes the colour of the tier the combo has reached
	var tier: int = W.momentum_tier() if W.P.combo >= 2 else 0
	var ncol := Color(MOM_HEX[tier])
	_text(FC, s, Vector2(r - w, y + sz * 0.8), sz, Color(ncol, a), 6, Color(ncol, 0.25 * a))
	var lw := _tw(FC, "连击", 22)
	draw_rect(Rect2(r - lw, y + sz * 0.92, lw, 2), Color(GOLD, 0.6 * a))
	_text(FC, "连击", Vector2(r - lw, y + sz * 0.92 + 24), 22, Color(Color("#f3e0b8"), a), 3)
	if tier > 0:
		# beside the number, on open ground: the buttons below it are in the way on a phone
		var mt := "气势 +%d%%" % (tier * 10)
		var mw := _tw(FB, mt, 16)
		_text(FB, mt, Vector2(r - w - 12 - mw, y + sz * 0.66), 16, Color(ncol, a), 4, Color(0.16, 0.07, 0.03, 0.85 * a))
	var c := combo_n
	var rk := "神" if c >= 40 else "绝" if c >= 25 else "妙" if c >= 12 else "好" if c >= 5 else ""
	if rk != "":
		var rw := _tw(FC, rk, 34)
		_text(FC, rk, Vector2(r - rw, y + sz * 0.92 + 62), 34, Color(Color("#ff6a48"), a), 6, Color(1, 0.23, 0.1, 0.5 * a))

## Where messages go: never over the hero in the middle. In the gap at the top between the
## hero panel and the right-hand icons when the message fits there, else just under the panel
## and the goal line, clear of the minimap.
func _toast_pos(sz: Vector2) -> Vector2:
	var top: float = 10.0 + safe.t
	if state != "play" or topr.is_empty():
		return Vector2(size.x / 2 - sz.x / 2, top + 8)
	if boss_e != null:
		# Reserve the top centre for the name, health and response cue.
		var y: float = size.y - safe.b - sz.y - 28.0 if size.x >= 850 else top + 209.0
		return Vector2((size.x - sz.x) * 0.5, y)
	var gap := _toast_gap()
	if gap.y - gap.x >= sz.x:
		var cx := clampf(size.x / 2, gap.x + sz.x / 2, gap.y - sz.x / 2)
		return Vector2(cx - sz.x / 2, top + 6)
	var y: float = top + 106.0
	var x := size.x / 2 - sz.x / 2
	if mini_r > 0 and x + sz.x > mini_c.x - mini_r - 6:
		y = maxf(y, mini_c.y + mini_r + 12)
	return Vector2(x, y)

## The free stretch of the top edge, from the hero panel to the right-hand icons (x from, x to).
func _toast_gap() -> Vector2:
	var lx: float = 10.0 + safe.l + minf(330.0, size.x * 0.58) + 12
	var ax: float = topr.alg_x
	if topr.has("wep") and G.owned_weps().size() > 1:
		ax = topr.wep.position.x - 8
	return Vector2(lx, ax - 124.0 - 12)

## A one-line message too wide for the top gap is cut in two, at the comma nearest the middle.
func _toast_lines(t: String) -> PackedStringArray:
	var lines := t.split("\n")
	if lines.size() != 1 or state != "play" or topr.is_empty():
		return lines
	var room := _toast_gap()
	room.y -= room.x + 32
	if room.y < 160 or _tw(FR, t, 15) <= room.y:
		return lines
	var mid := t.length() / 2
	var cut := -1
	for i in t.length():
		if t[i] in "，,、；。" and i < t.length() - 1 and (cut < 0 or absi(i - mid) < absi(cut - mid)):
			cut = i
	if cut < 0 or absi(cut - mid) > t.length() / 4:
		return PackedStringArray([t.substr(0, mid), t.substr(mid)])
	return PackedStringArray([t.substr(0, cut + 1), t.substr(cut + 1)])

## 战评: how the last fight went (grade 2 甲, 1 乙, 0 丙), for a few seconds
func grade_note(t: String, grade: int, d := 3.4) -> void:
	grade_txt = t
	grade_n = grade
	grade_t = d

func _draw_grade() -> void:
	if grade_a <= 0.01 or grade_txt == "" or cut != null or card_a > 0.01 or state != "play":
		return
	var a := grade_a
	var w := minf(_tw(FB, grade_txt, 15), size.x * 0.86 - 32)
	var r := Rect2(0, 0, w + 32, 38)
	r.position = _toast_pos(r.size)
	if toast_a > 0.01 and toast_txt != "":
		r.position.y += _toast_lines(toast_txt).size() * 22.0 + 16 + 8      # under the notice showing
	var edge := Color("#f0c060") if grade_n == 2 else Color("#c8d4dc") if grade_n == 1 else Color("#9a8e80")
	draw_rect(r.grow(3), Color(0, 0, 0, 0.53 * a))
	draw_rect(r, Color(0.09, 0.063, 0.075, 0.94 * a))
	draw_rect(r, Color(edge, 0.85 * a), false, 2 if grade_n == 2 else 1)
	_ctext(self, FB, grade_txt, r.get_center().x, r.position.y + 8 + 17, 15, Color(edge.lerp(CREAM, 0.35), a))

func _draw_toast() -> void:
	if toast_a <= 0.01 or toast_txt == "" or cut != null or card_a > 0.01:
		return
	var a := toast_a
	var maxw := size.x * 0.86
	var lines := _toast_lines(toast_txt)
	var w := 0.0
	for l in lines:
		w = maxf(w, _tw(FR, l, 15))
	w = minf(w, maxw - 32)
	var h := lines.size() * 22.0 + 16
	var r := Rect2(0, 0, w + 32, h)
	r.position = _toast_pos(r.size)
	draw_rect(r.grow(3), Color(0, 0, 0, 0.53 * a))
	draw_rect(r, Color(0.09, 0.063, 0.075, 0.94 * a))
	draw_rect(r, Color(0.9, 0.75, 0.48, 0.6 * a), false, 1)
	for i in lines.size():
		_ctext(self, FR, lines[i], r.get_center().x, r.position.y + 8 + 16 + i * 22, 15, Color(CREAM, a))

const MOM_HEX := ["#f0c060", "#f0c060", "#ff9a3c", "#ff5a3c"]      # the combo number at 气势 0..3
const HITS := ["", "hv", "c"]        # what the hero's blows take: a plain one, a heavy one, 会心
const NUMSTY := {
	"hv": [33, "#ffe9b0", false],
	"mo": [30, "#ffc866", false],      # 气势: in the sans face, which has the middle dot
	"": [26, "#ffffff", false], "c": [44, "#fff6e0", true], "p": [30, "#ff6a5a", false], "h": [26, "#7dffa6", false],
	"i": [18, "#b8d4f0", false],      # 精铁
	"t": [34, "#cdf2ff", true], "g": [18, "#ffd76a", false], "v": [17, "#9cff5a", false],
	# 属性异常: the name when it lands, its ticks, and the combos
	"fx_freeze": [32, "#9fe9ff", true], "fx_seal": [32, "#ffd45a", true], "fx_stun": [32, "#ffe66a", true],
	"fx_burn": [18, "#ffa04a", false], "fx_poison": [30, "#9cff5a", true], "fx_bleed": [18, "#ff6262", false],
	"fx_chill": [28, "#c4ecff", true], "fx_break": [30, "#f4c8a0", true],
	"fx_shatter": [44, "#dff8ff", true], "fx_steam": [42, "#ffd0a0", true], "fx_toxic": [42, "#b4ff5a", true],
}

## 会心: one stroke of a loaded brush in vermilion behind the number, swept in from the left, its
## far end run dry into bristles, and the drops it flung. The same seed draws the same stroke for
## as long as the number lives. k: how much of it has been laid down.
func _stroke(c: Vector2, hw: float, hh: float, k: float, a: float, sd: int) -> void:
	if k < 0.12 or a <= 0.01:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = sd * 7919 + 13
	var tilt := rng.randf_range(-0.2, -0.1)
	var ax := Vector2(cos(tilt), sin(tilt))
	var ay := Vector2(-ax.y, ax.x)
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	const N := 12
	for i in N + 1:
		var u := float(i) / N
		# full where the brush lands, a little thinner as it runs out
		var fat := hh * minf(1.0, 0.35 + 4.0 * u) * (1.0 - 0.32 * u * u)
		var x := (-1.0 + 2.0 * u * k) * hw
		var bow := sin(u * PI) * hh * 0.16
		top.append(c + ax * x + ay * (-fat * rng.randf_range(0.9, 1.06) - bow))
		low.append(c + ax * x + ay * (fat * rng.randf_range(0.9, 1.06) - bow))
	low.reverse()
	var pts := top + low
	var red := Color(0.76, 0.12, 0.08)
	var dark := Color(0.24, 0.03, 0.03)
	var under := PackedVector2Array()
	for p in pts:
		under.append(p + Vector2(0.8, 2.4))
	draw_colored_polygon(under, Color(dark, 0.55 * a))
	draw_colored_polygon(pts, Color(red, a))
	pts.append(pts[0])
	draw_polyline(pts, Color(red, a), 1.3, true)
	# the dry end: bristles carrying on past the paint, and the streaks they leave in it
	var tip := c + ax * (-1.0 + 2.0 * k) * hw
	for i in 7:
		var v := (i - 3) / 3.0
		var at := tip + ay * (v * hh * 0.62 - hh * 0.02)
		draw_line(at - ax * 6.0, at + ax * hw * rng.randf_range(0.1, 0.34) * k, Color(red, a), rng.randf_range(1.2, 3.0), true)
		if i % 2:
			draw_line(at - ax * hw * rng.randf_range(0.25, 0.6) * k, at, Color(1.0, 0.62, 0.45, 0.28 * a), 1.0, true)
	for i in 5:
		var d := ax * hw * rng.randf_range(-0.7, 1.45) * k + ay * hh * rng.randf_range(1.1, 1.7) * (1.0 if rng.randf() < 0.5 else -1.0)
		draw_circle(c + d, rng.randf_range(1.2, 3.2), Color(red, a), true, -1, true)

func _draw_crit(n: Dictionary) -> void:
	var p: Vector2 = W.to_screen(n.x, n.y, n.z)
	var t: float = n.d - n.l
	# the stroke first, then the number stamped down on it
	var pop := lerpf(1.9, 0.94, t / 0.1) if t < 0.1 else lerpf(0.94, 1.0, minf(1.0, (t - 0.1) / 0.06))
	var a := minf(1.0, n.l * 3.6)
	var sty: Array = NUMSTY.c
	var base: int = int(sty[0]) + mini(10, 3 * maxi(0, str(n.t).length() - 2))      # the bigger the blow, the bigger the number
	var w := _tw(FC, n.t, base)
	_stroke(p, w * 0.5 + 20.0, base * 0.37, minf(1.0, t / 0.08), a, n.sd)
	_tm(FC, n.t, p, int(base * pop), Color(Color(sty[1]), a), 8, Color(0.2, 0.03, 0.02, a))

func _draw_nums() -> void:
	for n in NUMS:
		if n.l <= 0:
			continue
		if n.c == "c" and str(n.t).is_valid_int():
			continue            # drawn last, over the plain ones
		var p: Vector2 = W.to_screen(n.x, n.y, n.z)
		var sty: Array = NUMSTY.get(n.c, NUMSTY[""])
		var pop: float = (1.5 - (0.85 - n.l) * 4) if n.l > 0.72 else 1.0
		var sz := int(sty[0] * pop)
		var a := minf(1.0, n.l * 3)
		var t: String = n.t + ("!" if n.c == "c" else "")
		var f: Font = FC if sty[2] else FB
		var oc := Color(0, 0, 0, a)
		if n.c == "c":
			oc = Color(0.35, 0.1, 0, a)
		elif n.c == "t":
			oc = Color(0, 0.1, 0.19, a)
		elif n.c == "v":
			oc = Color(0.1, 0.35, 0, a)
		elif n.c.begins_with("fx_"):
			oc = Color(Color(sty[1]).darkened(0.78), a)
		_ctext(self, f, t, p.x, p.y + sz * 0.35 + 2, sz, Color(0, 0, 0, a * 0.7), 0)
		_ctext(self, f, t, p.x, p.y + sz * 0.35, sz, Color(Color(sty[1]), a), 8 if n.c in HITS else 5, oc)
	for n in NUMS:
		if n.l > 0 and n.c == "c" and str(n.t).is_valid_int():
			_draw_crit(n)

func _draw_arrows() -> void:
	if state != "play" or dl != null or W.CINE != null:
		return
	var mg := 30.0
	var ctr := size / 2
	var hw := size.x / 2 - mg
	var hh := size.y / 2 - mg
	var n := 0
	for e in W.EN:
		if e.dead or W.is_post(e) or n >= 8:
			continue
		var p: Vector2 = W.to_screen(e.x, 1.2 * float(e.d.get("scale", 1.0)), e.z)
		var d := p - ctr
		if absf(d.x) < size.x * 0.48 and absf(d.y) < size.y * 0.47:
			continue
		n += 1
		var sc := minf(hw / maxf(1.0, absf(d.x)), hh / maxf(1.0, absf(d.y)))
		var q := ctr + d * sc
		var hot: bool = e.st == "wind" or e.get("dash") != null
		var big: bool = e.d.get("boss", false)
		var s := 13.0 if big else 9.0
		var dir := d.normalized()
		var side := Vector2(-dir.y, dir.x)
		var tip := q + dir * s
		var pts := PackedVector2Array([tip, q - dir * s + side * s, q - dir * s - side * s])
		var col := Color("#ff4a3a") if hot else Color("#f0b84a")
		col.a = 1.0 if hot else 0.75
		draw_colored_polygon(PackedVector2Array([pts[0] + dir, pts[1] + side - dir, pts[2] - side - dir]), Color(0, 0, 0, 0.6))
		draw_colored_polygon(pts, col)

## names, signs and gate labels above the scenery
func _draw_world_text() -> void:
	var view := Rect2(Vector2(-80, -40), size + Vector2(160, 80))
	for l in W.LABELS:
		var p: Vector2 = W.to_screen(l.x, l.y, l.z)
		if not view.has_point(p):
			continue
		var c: Color = l.get("c", Color.WHITE)
		if l.get("cal"):
			var sz := 20 if l.get("small") else 30
			_ctext(self, FC, l.t, p.x, p.y + sz * 0.35, sz, c, 6, Color(0.08, 0.055, 0.1, 0.9))
		else:
			var sz2 := 15 if l.get("gate") else 13
			_ctext(self, FB, l.t, p.x, p.y + sz2 * 0.35, sz2, c, 5, Color(0.08, 0.055, 0.1, 0.9))
	if state == "play" and cut == null:
		if W.locked != null and not W.locked.dead:
			var target: Vector2 = W.to_screen(W.locked.x, 1.12 * W.sc_of(W.locked), W.locked.z)
			for i in 4:
				var axis := Vector2.RIGHT.rotated(i * PI * 0.5)
				var scale_factor: float = W.sc_of(W.locked)
				var edge := target + axis * Vector2(27, 44) * scale_factor
				var ray := axis.orthogonal() * 6.0
				var points := PackedVector2Array([edge + ray, edge + axis * 6.0, edge - ray])
				draw_polyline(points, Color("#102729"), 5, true)
				draw_polyline(points, Color("#8bffdf"), 2, true)
		elif W.mark != null and not W.mark.dead:
			# the archer's mark: a light ring on the ground, before he shoots
			var at: Vector2 = W.to_screen(W.mark.x, 0.05, W.mark.z)
			var wide: float = 24.0 * clampf(W.mark.rad / 0.55, 1.0, 2.6)
			for i in 3:
				var a0 := t_now * 1.6 + i * TAU / 3.0
				var ring := PackedVector2Array()
				for j in 9:
					var a := a0 + j * 0.17
					ring.append(at + Vector2(cos(a) * wide, sin(a) * wide * 0.6))
				draw_polyline(ring, Color(0.1, 0.12, 0.04, 0.8), 5, true)
				draw_polyline(ring, Color("#e8f27a"), 2, true)
		for e in W.EN:
			if e.dead or e.daze <= 0 or not W.can_exe(e) or not W.in_view(e):
				continue
			var pe: Vector2 = W.to_screen(e.x, 3.3 * W.sc_of(e) + sin(t_now * 6) * 0.1, e.z)
			if view.has_point(pe):
				_ctext(self, FC, "处决", pe.x, pe.y, 24, Color("#ffe27a"), 6, Color(0.25, 0.08, 0, 0.9))
	if Coop.on:
		for g in W.coop.ghosts():
			if g.get("hid", false):
				continue
			var pg: Vector2 = W.to_screen(g.x, 2.6, g.z)
			if view.has_point(pg):
				_ctext(self, FB, g.name, pg.x, pg.y, 12, (Color("#ffb8a8") if g.get("foe", false) else Color("#b8ffcf")) if not g.dead else Color(1, 1, 1, 0.5), 4, Color(0.05, 0.08, 0.06, 0.9))
	for n in W.NPCS:
		var sc := float(n.look.get("scale", 1.0))
		var p: Vector2 = W.to_screen(n.x, 2.55 * sc, n.z)
		if not view.has_point(p):
			continue
		_ctext(self, FB, n.n, p.x, p.y, 12, Color("#ffe9a8"), 4, Color(0.08, 0.055, 0.1, 0.9))
		if W.npc_marked(n):
			var m: Vector2 = W.to_screen(n.x, 3.25 * sc + sin(t_now * 4) * 0.12, n.z)
			_ctext(self, FB, "！", m.x, m.y, 26, Color("#ffd23a"), 6, Color(0.08, 0.055, 0.1, 0.9))

# ---- drawing: the touch controls ------------------------------------------------------------------------------
func _cb(c: Vector2, r: float, rim: Color, c_in: Color, c_out: Color, on: bool, a: float) -> void:
	if on:
		r *= 0.9
	if inked():
		# a paper disc in a brushed ink ring, washed with the button's own colour
		draw_circle(c + Vector2(1, 4), r + 3, Color(0, 0, 0, 0.18 * a), true, -1, true)
		draw_circle(c, r + 2.5, Color(INKC, 0.88 * a), true, -1, true)
		draw_circle(c, r, Color(PAPER, 0.97 * a), true, -1, true)
		draw_circle(c, r * 0.84, Color(rim.lerp(PAPER, 0.62), 0.9 * a), true, -1, true)
		draw_arc(c, r + 1.5, PI * 1.05, PI * 1.75, 24, Color(INKC, a), 3.5, true)
		if on:
			draw_circle(c, r, Color(SEAL, 0.18 * a), true, -1, true)
		return
	draw_circle(c + Vector2(0, 5), r + 4, Color(0, 0, 0, 0.35 * a), true, -1, true)
	draw_circle(c, r + 4, Color(0, 0, 0, 0.55 * a), true, -1, true)
	draw_circle(c, r + 1, Color(rim, a * 0.27), true, -1, true)
	draw_circle(c, r, Color(rim, a), true, -1, true)
	var inner := r - 2
	for i in 6:
		var t := i / 5.0
		var col := c_out.lerp(c_in, t)
		if on:
			col = col.lightened(0.2)
		draw_circle(c + Vector2(0, -inner * 0.18) * t, inner * (1 - t * 0.7), Color(col, a), true, -1, true)
	draw_arc(c, r - 1.2, PI * 1.05, PI * 1.95, 40, Color(rim.lightened(0.45), a), 2.4, true)
	draw_arc(c, r - 1.2, PI * 0.1, PI * 0.9, 40, Color(rim.darkened(0.3), a), 2.4, true)
	draw_arc(c, inner * 0.84, PI * 1.18, PI * 1.82, 32, Color(1, 1, 1, 0.17 * a), maxf(2.0, r * 0.07), true)
	draw_arc(c, inner - 0.5, 0, TAU, 48, Color(0, 0, 0, 0.4 * a), 1.2, true)

func _fan(c: Vector2, r: float, p: float, col: Color) -> void:
	if p <= 0.001:
		return
	var pts := PackedVector2Array([c])
	var n := int(maxf(3, 40 * p))
	for i in n + 1:
		var ang := -PI / 2 + TAU * p * i / n
		pts.append(c + Vector2(cos(ang), sin(ang)) * r)
	draw_colored_polygon(pts, col)

## the keyboard key a button answers to
func _keycap(p: Vector2, t: String, a: float) -> void:
	var rr := Rect2(p - Vector2(10, 10), Vector2(20, 20))
	draw_rect(rr.grow(1.5), Color(0, 0, 0, 0.6 * a))
	draw_rect(rr, Color(Color("#f3e6c6"), a))
	draw_rect(Rect2(rr.position + Vector2(0, 15), Vector2(20, 5)), Color(Color("#b9a67c"), a))
	_tm(FB, t, p + Vector2(0, -2), 13, Color(Color("#2a1a08"), a))

func _badge(p: Vector2, t: String, a: float) -> void:
	var w := maxf(22.0, _tw(FB, t, 13) + 8)
	var r := Rect2(p - Vector2(w / 2, 11), Vector2(w, 22))
	draw_set_transform(p, -0.1, Vector2.ONE)
	var rr := Rect2(-w / 2, -11, w, 22)
	draw_rect(rr.grow(1), Color(0, 0, 0, 0.5 * a))
	draw_polygon(PackedVector2Array([rr.position, Vector2(rr.end.x, rr.position.y), rr.end, Vector2(rr.position.x, rr.end.y)]),
		PackedColorArray([Color(Color("#9ee8c8"), a), Color(Color("#9ee8c8"), a), Color(Color("#2e8a6a"), a), Color(Color("#2e8a6a"), a)]))
	draw_rect(rr, Color(GOLD, a), false, 1)
	_tm(FB, t, Vector2.ZERO, 13, Color(Color("#06221a"), a))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	r = r

func _draw_controls(a: float) -> void:
	var S: Dictionary = G.S
	# joystick
	var jo: Vector2 = joy.o
	var ja := (0.9 if joy.on else 0.45) * a
	draw_circle(jo, 64, Color(0.9, 0.75, 0.48, 0.07 * ja), true, -1, true)
	draw_arc(jo, 64, 0, TAU, 64, Color(0.9, 0.75, 0.48, 0.31 * ja), 2, true)
	draw_arc(jo, 56, 0, TAU, 64, Color(1, 1, 1, 0.04 * ja), 10, true)
	var kp: Vector2 = jo + joy.k
	draw_circle(kp + Vector2(0, 3), 29, Color(0, 0, 0, 0.4 * ja), true, -1, true)
	for i in 5:
		var t := i / 4.0
		draw_circle(kp + Vector2(-4, -6) * t, 28 * (1 - t * 0.7), Color(Color("#8a6a3a").lerp(Color("#fff6e0"), t), ja), true, -1, true)
	# attack
	var talk: bool = W.talk_target != null and W.near == 0 and W.fight == null
	var b: Dictionary = BTN.atk
	draw_arc(b.c, b.r + 10, 0, TAU, 72, Color(0.9, 0.75, 0.48, 0.4 * a), 1, true)
	if talk:
		_cb(b.c, b.r, GOLD, Color("#f6d27a"), Color("#b07a20"), pressed.has("atk"), a)
		Icons.paint(self, "talk", b.c, b.r * 1.7, a, pressed.has("atk"))
	else:
		_cb(b.c, b.r, GOLD, Color("#8a2a20"), Color("#1a0608"), pressed.has("atk"), a)
		for i in 4:
			_diamond(b.c + Vector2.RIGHT.rotated(PI * 0.25 + i * PI * 0.5) * (b.r + 10), 3.5, Color(GOLD, 0.9 * a))
		Icons.paint(self, "attack", b.c, b.r * 1.7, a, pressed.has("atk"))
		var en: Array = W.Arts.emp_now(W)
		if en.size():
			# 借势: the next blow carries the last art's sect
			draw_arc(b.c, b.r + 5, -PI * 0.5, -PI * 0.5 + TAU * float(en[1]), 64, Color(0.72, 0.85, 1.0, a), 4, true)
			_tm(FC, "借势·" + str(en[0]), b.c - Vector2(0, b.r + 20), int(15 * sm), Color(0.78, 0.9, 1.0, a), 4)
		var wl := G.slv(G.wc_cur())
		if wl > 1:
			_badge(b.c + Vector2(b.r * 0.78, -b.r * 0.78), D.CN[wl], a)
	# dodge
	b = BTN.dodge
	_cb(b.c, b.r, Color("#8fd0ff"), Color("#2f587c"), Color("#060a12"), pressed.has("dodge"), a)
	Icons.paint(self, "dodge", b.c, b.r * 1.7, a, pressed.has("dodge"))
	b = BTN.lock
	_cb(b.c, b.r, Color("#73dfc6"), Color("#267f75"), Color("#102d30"), pressed.has("lock"), a)
	Icons.paint(self, "unlock" if W.locked != null else "focus_foe", b.c, b.r * 1.7, a, pressed.has("lock"))
	# salve
	b = BTN.salve
	var pa := a * (0.35 if S.pot <= 0 else 1.0)
	_cb(b.c, b.r, Color("#7fd89a"), Color("#1f6a3a"), Color("#04120a"), pressed.has("salve"), pa)
	Icons.paint(self, "salve", b.c, b.r * 1.7, pa, pressed.has("salve"))
	_badge(b.c + Vector2(b.r * 0.8, -b.r * 0.8), str(S.pot), pa)
	# skills
	for i in SKB.size():
		var sb: Dictionary = SKB[i]
		var k: String = sb.k
		if not D.SK.has(k):
			continue
		var low: bool = float(S.qi) < G.sk_q(k)
		var cd := maxf(0.0, float(W.P.cd.get(k, 0.0)))
		var on := pressed.has("sk" + str(i))
		# 二段 / 蓄力 / 连段: the button says what a press will do now
		var bs: Dictionary = W.Arts.btn(W, k)
		if bs.g != "":
			cd = 0.0
			low = false
		var unfit: bool = not W.Arts.fits(k)        # it asks for another weapon
		if unfit:
			low = true
		# each art wears its own colour
		var kc: Color = D.col(D.SKCOL[k]) if D.SKCOL.has(k) else Color("#c9a35a")
		_cb(sb.c, sb.r, kc.lerp(Color("#c9a35a"), 0.25), kc.darkened(0.6), Color("#07060a"), on, a)
		if sb.rdy > 0:
			var t: float = sb.rdy / 0.5
			draw_arc(sb.c, sb.r + 2 + (1 - t) * 8, 0, TAU, 48, Color(1, 0.94, 0.75, t * a), 3, true)
		var ar: float = W.ao_ready(k)
		if ar > 0 and cd <= 0:
			# 奥义 ready: a glow that pulses, and a ring that runs down with the time left
			var ac: Color = D.col(W.AO[D.SECT[k]][2])
			var pu := 0.5 + 0.5 * sin(W.now * 10.0)
			draw_circle(sb.c, sb.r + 9 + pu * 3, Color(ac, (0.16 + 0.14 * pu) * a))
			draw_arc(sb.c, sb.r + 6, -PI * 0.5, -PI * 0.5 + TAU * ar / W.AO_GAP, 48, Color(ac, a), 4, true)
			_tm(FC, "奥义", sb.c - Vector2(0, sb.r + 16), int(15 * sm), Color(ac, a), 4)
		Icons.paint(self, _ik(k), sb.c, sb.r * 1.76, a * (0.46 if low else 1.0), on)
		if bs.g != "":
			Icons.followup(self, FB, sb.c, sb.r, bs.g, a)
		if bs.pulse:
			draw_arc(sb.c, sb.r + 4, 0, TAU, 48, Color(1, 1, 1, (0.55 + 0.45 * sin(t_now * 14.0)) * a), 3, true)
		if float(bs.ring) >= 0.0:
			var fr: float = bs.ring
			draw_arc(sb.c, sb.r + 7, -PI * 0.5, -PI * 0.5 + TAU * fr, 48, Color(Color("#fff2a0") if fr >= 1.0 else Color("#ffbf4d"), a), 5, true)
		if bs.tag != "":
			_badge(sb.c + Vector2(-sb.r * 0.78, sb.r * 0.78), str(bs.tag), a)
		if unfit:
			draw_circle(sb.c, sb.r - 1, Color(0, 0, 0, 0.55 * a))
			Icons.paint_need(self, W.Arts.wield(k)[0], sb.c, sb.r * 1.15, a)
		if cd > 0:
			_fan(sb.c, sb.r - 1, cd / G.sk_cd(k), Color(0, 0, 0, 0.8 * a))
			_tm(FB, sb.cd, sb.c, 20, Color(1, 1, 1, a), 4)
		var lv := G.slv(k)
		if lv > 1:
			_badge(sb.c + Vector2(sb.r * 0.78, -sb.r * 0.78), D.CN[lv], a)
	if not coarse:
		# drawn last so no button hides another's key
		for i in mini(SKB.size(), slot_keys.size()):
			_keycap(SKB[i].c + Vector2(-SKB[i].r * 0.82, -SKB[i].r * 0.72), slot_keys[i], a)
		_keycap(BTN.atk.c + Vector2(-BTN.atk.r * 0.78, BTN.atk.r * 0.72), G.key_name(KEY_J), a)
		_keycap(BTN.dodge.c + Vector2(-BTN.dodge.r * 0.78, BTN.dodge.r * 0.72), G.key_name(KEY_K), a)
		_keycap(BTN.salve.c + Vector2(-BTN.salve.r * 0.78, BTN.salve.r * 0.72), G.key_name(KEY_H), a)
		_keycap(BTN.lock.c + Vector2(-BTN.lock.r * 0.78, BTN.lock.r * 0.72), G.key_name(KEY_R), a)

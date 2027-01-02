extends CanvasLayer
## Everything drawn over the 3D view: health and inner-force bars, the skill
## bar, conversations, the menu (quests, martial arts, gear, status, settings),
## the world map, and the title, defeat and ending screens.

const Icons := preload("res://scripts/combat_icons.gd")
const GOLD := Color(0.98, 0.9, 0.72)
const TEXT := Color(1, 0.92, 0.78)
const DIM := Color(0.8, 0.74, 0.62)
const LANDMARK_NAMES := {
	"town": "七星灯井", "bamboo": "狼首寨门", "mountain": "太极天门", "marsh": "金蝎钩月",
	"valley": "断霜剑碑", "dock": "赤风舟", "temple": "五层宝塔", "firefly": "流萤莲台",
	"cave": "紫玉峰", "cliff": "鬼面关", "huashan": "双剑门", "beggar": "酒仙宝瓶",
	"tang": "千机盘", "kunlun": "六出雪花", "pvlane": "剑魄碑"
}
const AREA_NAMES := {"town": "青川镇", "bamboo": "竹海", "dock": "临江渡", "mountain": "武当山", "temple": "少林寺", "marsh": "黑水泽", "firefly": "峨眉后山", "valley": "断碑谷", "cave": "试剑洞", "cliff": "鬼哭崖", "huashan": "华山", "beggar": "破庙", "tang": "唐家堡", "kunlun": "昆仑雪岭"}
# Where each place sits on the world map (columns, rows).
const WPOS := {"town": [0, 0], "bamboo": [1, 0], "dock": [2, 0], "mountain": [0, -1], "temple": [1, -1], "marsh": [-1, 0], "firefly": [-2, 0], "valley": [0, 1], "cave": [1, 1], "cliff": [-1, 1], "huashan": [2, -1], "beggar": [2, 1], "tang": [-2, -1], "kunlun": [-1, -1]}
const LINKS := [["town", "bamboo"], ["bamboo", "dock"], ["town", "mountain"], ["mountain", "temple"], ["town", "marsh"], ["marsh", "firefly"], ["town", "valley"], ["bamboo", "cave"], ["marsh", "cliff"], ["temple", "huashan"], ["dock", "beggar"], ["firefly", "tang"], ["mountain", "kunlun"]]
const TABS := [["q", "江湖事"], ["s", "武学"], ["e", "装备"], ["c", "侠客"], ["o", "设置"]]

var main: Node
var coop_ui: Control        # 同道共战: the room, the party's health, the result
var notes := {}                 # art -> what its 5th and 10th levels add
var show_fps := false
var tab := "q"
var update := Update.new()
var reset_arm := false
var _binding := ""
var _show_keys := false
var sel_art := ""               # the art shown in the detail panel of the 武学 tab
var sel_item := ""              # the item shown in the detail panel of the 装备 tab
var sel_slot := "wep"
var show_help := false
const SECT_COL := {"武当": Color("8fd0c0"), "少林": Color("f0c060"), "峨眉": Color("f09ac0"), "血蝎教": Color("d06a6a"),
	"怒涛刀堂": Color("6ab0ff"), "杨家枪": Color("ff9a5a"), "恒山": Color("b8a0f0"), "星宿": Color("9ad06a"),
	"华山": Color("8ab8ff"), "丐帮": Color("d8b060"), "唐门": Color("b080ff"), "昆仑": Color("a8e0ff"),
	"神箭山庄": Color("d6ea70")}
const JH_COL := Color("9fd8ff")
const SLOT_GLYPH := {"wep": "w_sword", "body": "g_body", "head": "g_head", "acc": "g_acc"}   # pictures in the icon sheet

var root: Control
var stats: Control
var vit: HudBar
var top_bar: HBoxContainer
var fps_label: Label
var boss_box: Control
var boss_name: Label
var boss_bar: HudBar
var boss_cue: Label
var boss_meter: ColorRect
var cut := {}               # a cinematic title on screen: {t, d, title, sub, col}
var banner_l: Label
var banner_sub: Label
var speaker: Npc
var toast_l: Label
var combat_notice: Label
var prompt_l: Label
var help_l: Label
var map_btn: Button
## The key strip along the bottom fades out after this many seconds of play;
## by then the keys are known, and the tips and the pause menu still show them.
const HELP_SECS := 480.0
var overlay: Control
var red: ColorRect
var cold: ColorRect
var cold_a := 0.0
var fade_r: ColorRect
var touch: Control
var dlg: PanelContainer
var dlg_name: Label
var dlg_text: RichTextLabel
var dlg_opts: VBoxContainer
var dlg_node := {}
var dlg_t := 0.0
var origin_box: PanelContainer    # the origin being weighed, alive, above the conversation
var origin_stage: SectStage
var menu: Control
var menu_body: VBoxContainer
var menu_scroll: ScrollContainer
var menu_tabs: HBoxContainer
var menu_split: BoxContainer
var menu_side: PanelContainer
var menu_side_body: VBoxContainer
var map_ov: Control
var clock: Label
var _clock_s := -1
var _clock_lang := ""
var map_draw: Control
var title_ov: Control
var dead_ov: Control
var end_ov: Control
var lesson_ov: Control          # the card that teaches a newly learned art
var lessons: Array[String] = []
var lessons_on := true
var _lesson_gap := 0.0
var banner_t := 0.0
var toast_t := 0.0
var flash := 0.0
var hurt_a := 0.0               # the arc that shows where a blow came from, fading
var _toasts: Array[String] = []
var goal_l: Label               # the thing to do next, always in view
var goal_b: Button              # 寻路: walk there; 停下 while the hero is on his way
var goal_row: HBoxContainer
var cave_l: Label               # 试剑洞: the floor, and how near the chest is
var boss_clock: Label           # 试剑洞: how long the fight with a master's shade has lasted
var tip_l: Label                # one-time advice for new players
var _goal := {}                 # the quest being followed: {"t", "d", "to"}
var _goal_t := 0.0
var _goal_new := 0.0
var tip_t := 0.0
var _heart_t := 0.0
var _heart_2 := 0.0
var _tip_gap := 3.0
var _tip_key := ""
const URGENT := ["fight", "rage", "salve", "dodge"]
var _digits := RegEx.create_from_string("[0-9]+")
var _hops := {}
# One-time advice: key -> [keyboard, keyboard + mouse, touch] (one entry = the same for all).
const TIPS := {
	"move": ["%s 移动，按住 %s 疾跑。头顶有「！」的人有话要说，走近按 %s 交谈。",
		"%s 移动，鼠标转动视角，按住 %s 疾跑。头顶有「！」的人有话要说，走近按 %s 交谈。",
		"左下摇杆移动，拖动画面转动视角，双指捏合拉远镜头。走近头顶有「！」的人，点对话气泡交谈。"],
	"guide": ["左上角写着眼下要办的事，按 %s 自动走过去，再按停下。按 %s 看地图，Esc 翻开江湖志。",
		"左上角写着眼下要办的事，按 %s 自动走过去，再按停下。按 %s 看地图，Esc 翻开江湖志。",
		"左上角写着眼下要办的事，点「寻路」就会自动走过去，再点停下。右上角可看地图和江湖志。"],
	"fight": ["按 %s 锁定或解除。连按 %s 出招，金色双线可迎击，红色斜纹按%s闪避。",
		"按 %s 锁定或解除。连点左键出招，金色双线可迎击，红色斜纹按%s闪避。",
		"点准星锁定敌人。金色双线可点刀刃迎击，红色斜纹点奔跑小人躲开。"],
	"dodge": ["贴着敌人出手的一瞬翻滚，会进入片刻慢动作——正是反击的好时机。"],
	"skill": ["内力够了：按 %s 施展武学。武学越用越熟，层数越高威力越大。",
		"内力够了：右键施展选中的武学，滚轮或 1 到 4 切换。武学越用越熟，层数越高威力越大。",
		"内力够了：点右侧的武学按钮施展。武学越用越熟，层数越高威力越大。"],
	"salve": ["气血不多了：按 %s 服一剂金创药。", "气血不多了：按 %s 服一剂金创药。", "气血不多了，点绿色药瓶服一剂金创药。"],
	"weapon": ["你有了第二件兵器：按 %s 轮换，不同兵器招式不同。", "你有了第二件兵器：按 %s 轮换，不同兵器招式不同。", "你有了第二件兵器，点双箭头切换。不同兵器招式不同。"],
	"momentum": ["连击到六、十二、二十，出手各重一成；挨打则气势尽散。"],
	"rage": ["首领有三重：气血到六成、三成各变一次，添新招，出手更快。黄圈可拼，红圈只能闪。"],
	"status": ["敌人头上冒出「寒霜」「中毒」这类字，就是中了属性异常。冰冻时重击可以碎冰，中毒的敌人再被火烧会毒爆。每门武学带什么属性，翻开江湖志的武学页就能看到。"],
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(update)
	update.changed.connect(func():
		if menu.visible and tab == "o":
			_render_menu())
	var f := FileAccess.open("res://data/skill_notes.json", FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			notes = d
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_hud()
	_build_dialogue()
	_build_menu()
	_build_map()
	_build_screens()
	if main and main.get("coop"):
		coop_ui = preload("res://scripts/coop_ui.gd").new()
		root.add_child(coop_ui)
		coop_ui.setup(self, main.coop)
	_text_scale()
	fade_r = ColorRect.new()
	fade_r.color = Color(0.02, 0.015, 0.02, 0.0)
	fade_r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade_r)
	Game.toast.connect(toast)
	Game.leveled.connect(func(t): banner(t, ""))
	Game.hailed.connect(banner)
	Game.ended.connect(show_ending)
	Game.learned.connect(func(k):
		if not Coop.on:         # between co-op waves there is no time for the lesson card
			lessons.append(k))
	Game.skills_changed.connect(func(): overlay.queue_redraw())
	get_viewport().size_changed.connect(layout)
	# Hints follow the device in hand: gamepad buttons, or keys once a key is pressed.
	Controls.device_changed.connect(func():
		_help_text()
		overlay.queue_redraw())
	layout()

# ---------------------------------------------------------------- small builders
func label(t: String, fs: int, col := TEXT) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func box_style(bg: Color, border: Color, bw := 2, pad := 14, radius := 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb

func button(t: String, cb: Callable, fs := 26, min_size := Vector2(96, 60)) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", fs)
	b.custom_minimum_size = min_size
	var sb := box_style(Color("102e32ed"), Color("c7a669d9"), 2, 6, 10)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 3)
	sb.border_blend = true
	sb.border_width_bottom = 4
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	var sp: StyleBoxFlat = sb.duplicate()
	sp.bg_color = Color("23605b")
	var sd: StyleBoxFlat = sb.duplicate()
	sd.bg_color = Color(0.12, 0.1, 0.1, 0.5)
	sd.border_color = Color(0.5, 0.45, 0.4, 0.5)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sp)
	b.add_theme_stylebox_override("disabled", sd)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_disabled_color", Color(0.6, 0.56, 0.5))
	b.pressed.connect(func():
		Sfx.play("ui")
		cb.call())
	return b

func bar(col: Color, h: int) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.custom_minimum_size = Vector2(0, h)
	p.add_theme_stylebox_override("background", box_style(Color(0.05, 0.03, 0.03, 0.7), Color(0.9, 0.7, 0.35, 0.55), 1, 0, 4))
	var fg := box_style(col, col.lightened(0.25), 0, 0, 4)
	p.add_theme_stylebox_override("fill", fg)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

## Chinese may break anywhere; English must break between words.
func wrap_mode() -> TextServer.AutowrapMode:
	return TextServer.AUTOWRAP_WORD_SMART if Lang.en else TextServer.AUTOWRAP_ARBITRARY

func rich(t: String, fs := 24) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = wrap_mode()
	r.add_theme_font_size_override("normal_font_size", fs)
	r.add_theme_font_size_override("bold_font_size", fs)
	r.add_theme_color_override("default_color", TEXT)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.text = t
	return r

func screen(alpha := 0.74) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(0.03, 0.02, 0.03, alpha)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.visible = false
	root.add_child(c)
	return c

func centre_box(parent: Control, sep := 16) -> VBoxContainer:
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(cc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	cc.add_child(v)
	return v

# ---------------------------------------------------------------- HUD
func _build_hud() -> void:
	red = ColorRect.new()
	red.color = Color(0.7, 0.05, 0.02, 0.0)
	red.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	red.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Red closes in from the edges of the screen, leaving the middle clear to fight in.
	var vsh := Shader.new()
	vsh.code = "shader_type canvas_item;\nvoid fragment() {\n\tfloat d = distance(UV, vec2(0.5)) * 1.42;\n\tCOLOR.a *= smoothstep(0.55, 1.08, d) * 2.2 + 0.03;\n}\n"
	var vm := ShaderMaterial.new()
	vm.shader = vsh
	red.material = vm
	root.add_child(red)
	cold = red.duplicate()
	cold.color = Color(0.5, 0.85, 1.0, 0.0)
	root.add_child(cold)
	overlay = Overlay.new()
	overlay.ui = self
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(overlay)
	stats = VBoxContainer.new()
	stats.add_theme_constant_override("separation", 4)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stats)
	vit = HudBar.new()
	stats.add_child(vit)
	goal_l = label("", 20, Color(1.0, 0.9, 0.62))
	goal_l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	goal_l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	goal_l.add_theme_constant_override("outline_size", 8)
	goal_l.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02, 0.8))
	cave_l = goal_l.duplicate()
	cave_l.visible = false
	stats.add_child(cave_l)
	goal_row = HBoxContainer.new()
	goal_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_row.add_theme_constant_override("separation", 8)
	stats.add_child(goal_row)
	goal_b = button("寻路", guide_tap, 20, Vector2(72, 44))
	goal_b.focus_mode = Control.FOCUS_NONE          # the space bar belongs to the dodge
	goal_b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	for st0 in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = goal_b.get_theme_stylebox(st0).duplicate()
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		goal_b.add_theme_stylebox_override(st0, sb)
	goal_row.add_child(goal_b)
	goal_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goal_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	goal_row.add_child(goal_l)
	top_bar = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	top_bar.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(top_bar)
	# Clock text, locale and FPS can change the width after layout.
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	fps_label = label("", 22, Color(1, 1, 1, 0.8))
	fps_label.visible = false
	top_bar.add_child(fps_label)
	clock = label("", 24, Color(1.0, 0.9, 0.7))
	clock.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	top_bar.add_child(clock)
	map_btn = button("地图", open_map)
	top_bar.add_child(map_btn)
	top_bar.add_child(button("志", func(): open_menu("q")))
	boss_box = VBoxContainer.new()
	boss_box.visible = false
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(boss_box)
	boss_name = label("", 28, GOLD)
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_box.add_child(boss_name)
	boss_bar = HudBar.new()
	boss_bar.boss = true
	boss_box.add_child(boss_bar)
	boss_clock = label("", 20, Color("fbe7c0"))
	boss_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	boss_clock.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	boss_clock.visible = false
	boss_box.add_child(boss_clock)
	boss_cue = label("", 24)
	boss_cue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_cue.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	boss_cue.add_theme_stylebox_override("normal", box_style(Color("101a1de3"), Color("cca164"), 1, 5, 4))
	boss_cue.visible = false
	boss_box.add_child(boss_cue)
	boss_meter = ColorRect.new()
	boss_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_meter.color = Color.WHITE
	boss_cue.add_child(boss_meter)
	boss_meter.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	boss_meter.offset_top = -4.0
	banner_l = label("", 64, GOLD)
	banner_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_l.modulate.a = 0.0
	root.add_child(banner_l)
	banner_sub = label("", 26, TEXT)
	banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_sub.modulate.a = 0.0
	root.add_child(banner_sub)
	toast_l = label("", 26)
	toast_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	toast_l.modulate.a = 0.0
	toast_l.add_theme_stylebox_override("normal", box_style(Color(0.05, 0.03, 0.03, 0.72), Color(0.9, 0.7, 0.35, 0.6), 1, 12, 6))
	root.add_child(toast_l)
	# While fighting, use the quest slot so messages never mask the opponent.
	combat_notice = label("", 21)
	combat_notice.autowrap_mode = wrap_mode()
	combat_notice.visible = false
	combat_notice.add_theme_stylebox_override("normal", toast_l.get_theme_stylebox("normal"))
	stats.add_child(combat_notice)
	prompt_l = label("", 24)
	prompt_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_l.visible = false
	root.add_child(prompt_l)
	tip_l = label("", 24, Color(1.0, 0.95, 0.82))
	tip_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip_l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	tip_l.modulate.a = 0.0
	tip_l.add_theme_stylebox_override("normal", box_style(Color(0.04, 0.05, 0.08, 0.8), Color(0.55, 0.8, 1.0, 0.7), 1, 16, 9))
	root.add_child(tip_l)
	help_l = label("WASD 移动 · Shift 疾跑 · J/左键 出招 · 空格 翻滚 · U I O L 武学 · H 金创药 · Q 换兵器 · E 交谈 · M 地图 · Esc 志", 22, Color(1, 0.95, 0.85, 0.7))
	help_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(help_l)
	touch = Control.new()
	touch.set_script(load("res://scripts/touch.gd"))
	root.add_child(touch)
	touch.visible = DisplayServer.is_touchscreen_available()

## Keeps HUD pieces clear of notches, rounded corners and the home bar.
func safe() -> Vector4:
	var win := Vector2(DisplayServer.window_get_size())
	var vp := get_viewport().get_visible_rect().size
	if win.x < 1.0 or win.y < 1.0:
		return Vector4.ZERO
	var k := vp / win
	var r := Rect2(DisplayServer.get_display_safe_area())
	if not Q.is_mobile or r.size.x < 1.0:
		return Vector4.ZERO
	return Vector4(maxf(0.0, r.position.x) * k.x, maxf(0.0, r.position.y) * k.y,
		maxf(0.0, win.x - r.end.x) * k.x, maxf(0.0, win.y - r.end.y) * k.y)

func layout() -> void:
	if root == null or toast_l == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var s := safe()
	stats.position = Vector2(s.x + 16, s.y + 12)
	stats.size = Vector2(clampf(vp.x * 0.3, 240, 380 if touch.visible else 430), 0)
	# On a PC the quest line is read from further away: a size up.
	var gfs := 20 if touch.visible else 24
	for gl in [goal_l, cave_l]:
		gl.add_theme_font_size_override("font_size", roundi(gfs * (1.2 if Game.state.get("large_text", false) else 1.0)))
	top_bar.reset_size()
	top_bar.position = Vector2(vp.x - s.z - 14 - top_bar.size.x, s.y + 12)
	boss_box.size = Vector2(minf(560, vp.x * 0.5), 0)
	boss_box.position = Vector2((vp.x - boss_box.size.x) * 0.5, s.y + (16 if vp.x > 1100 else 130))
	banner_l.size = Vector2(vp.x, 0)
	banner_l.position = Vector2(0, vp.y * 0.2)
	banner_sub.size = Vector2(vp.x, 0)
	banner_sub.position = Vector2(0, vp.y * 0.2 + 84)
	toast_l.size = Vector2(minf(760, vp.x * 0.8), 0)
	toast_l.position = Vector2((vp.x - toast_l.size.x) * 0.5, s.y + vp.y * 0.36)
	prompt_l.size = Vector2(vp.x, 0)
	prompt_l.position = Vector2(0, vp.y * 0.66)
	tip_l.size = Vector2(minf(820, vp.x * (0.56 if touch.visible else 0.84)), 0)
	tip_l.position = Vector2((vp.x - tip_l.size.x) * 0.5, s.y + vp.y * (0.14 if touch.visible else 0.72))
	help_l.size = Vector2(vp.x, 0)
	help_l.position = Vector2(0, vp.y - s.w - 30)
	_help_text()
	touch.safe = s
	touch.queue_redraw()
	var w := minf(vp.x - s.x - s.z - 32, 1040)
	dlg.size = Vector2(w, 0)
	dlg.position = Vector2((vp.x - w) * 0.5, vp.y - s.w - dlg.get_combined_minimum_size().y - (24 if not touch.visible else 12))
	# The origin's disciple stands above the right end of the conversation.
	var oh := clampf(dlg.position.y - s.y - 30.0, 120.0, 360.0)
	origin_stage.custom_minimum_size = Vector2(oh * 0.7, oh)
	origin_box.size = Vector2.ZERO
	origin_box.reset_size()
	var osz := origin_box.get_combined_minimum_size()
	origin_box.position = Vector2(dlg.position.x + w - osz.x, dlg.position.y - osz.y - 10.0)

func banner(t: String, sub: String) -> void:
	banner_l.text = t
	banner_sub.text = sub
	banner_t = 3.6

## Bars slide on and the move is named, while the camera is close (see CamRig.cut).
## Without `bars` the move is only named.
func cutin(title: String, sub: String, col: Color, sec: float, bars := true) -> void:
	cut = {"t": 0.0, "d": sec, "title": title, "sub": sub, "col": col, "bars": bars}

func toast(t: String) -> void:
	# Rewards granted between two lines of dialogue should still be readable.
	if dlg.visible or (toast_t > 0.6 and toast_l.text != t):
		_toasts.append(t)
		return
	toast_l.text = t
	combat_notice.text = t
	toast_l.size.y = 0
	toast_t = 3.2

## The line of key hints at the foot of the screen, for the chosen way of playing.
func _help_text() -> void:
	if tip_t > 0.0 and TIPS.has(_tip_key):
		tip_l.text = _tip_text(_tip_key)
	if Coop.pvp:
		# 门派争锋: what a match needs, and nothing of the town
		if Controls.pad:
			help_l.text = "左摇杆 移动 · X 出招 · B 翻滚 · Y RB 十字键上右 武学 · 十字键下 金创药 · 十字键左 回城 · View 商铺 · 右摇杆 远近"
		elif Controls.mouse_mode():
			help_l.text = "WASD 移动 · 左键 出招 · 右键 武学 · 滚轮 选武学 · 空格 翻滚 · F 金创药 · B 回城 · N 商铺 · T 战绩 · V 视角"
		else:
			help_l.text = "WASD 移动 · J 出招 · 空格 翻滚 · U I O L 武学 · H 金创药 · B 回城 · N 商铺 · T 战绩 · V 视角"
		return
	if Controls.pad:
		help_l.text = "左摇杆 移动 · 右摇杆 视角 · R3 锁定 · X 出招 · B 翻滚 · Y RB 十字键上右 武学 · 十字键下 金创药 · 十字键左 换兵器 · A 交谈 · LB 疾跑 · L3 寻路 · View 地图 · Menu 志"
		return
	if Controls.EDITABLE.keys().any(func(a): return Controls.keys[a] != Controls.KEYS[a][0]):
		var parts := PackedStringArray()
		for action in ["attack","dodge","interact","focus_foe","swap_weapon","sprint","salve","guide","map"]:
			parts.append(Controls.key_name(action) + " " + Lang.t(Controls.EDITABLE[action]))
		help_l.text = "   ·   ".join(parts)
		return
	if Controls.mouse_mode():
		help_l.text = "WASD 移动 · 鼠标 视角 · R 锁定 · 左键 出招 · 右键 武学 · 滚轮 选武学 · 空格 翻滚 · F 金创药 · Q 换兵器 · E 交谈 · G 寻路 · M 地图 · Esc 志"
	else:
		help_l.text = "WASD 移动 · 方向键 视角 · R 锁定 · J 出招 · 空格 翻滚 · U I O L 武学 · H 金创药 · Q 换兵器 · E 交谈 · G 寻路 · M 地图 · Esc 志"

func _tip_text(key: String) -> String:
	var v: Array = TIPS[key]
	var mouse := Controls.mouse_mode()
	var i := 2 if touch.visible else (1 if mouse and not Controls.pad else 0)
	var text := Lang.t(v[mini(i, v.size() - 1)])
	if touch.visible:
		return text
	if Controls.pad:
		text = text.replace("Esc", Controls.prompt("pause"))
	match key:
		"move":
			var keys := [Controls.key_name("move_fwd"), Controls.key_name("move_left"), Controls.key_name("move_back"), Controls.key_name("move_right")]
			var separator := " / " if keys.any(func(k): return k.length() > 1) else ""
			var move := Lang.t("左摇杆") if Controls.pad else separator.join(keys)
			return text % [move, Controls.prompt("sprint"), Controls.prompt("interact")]
		"guide": return text % [Controls.prompt("guide"), Controls.prompt("map")]
		"fight":
			var args := [Controls.prompt("focus_foe"), Controls.prompt("dodge")]
			if not mouse or Controls.pad:
				args.insert(1, Controls.prompt("attack"))
			return text % args
		"skill": return text if mouse and not Controls.pad else text % " ".join(Controls.skill_keys())
		"salve": return text % Controls.hint("salve")
		"weapon": return text % Controls.hint("swap_weapon")
	return text

## Shows a piece of advice once per save (and never while a screen is open).
func tip(key: String) -> bool:
	var st := Game.state
	if not st.has("tips"):
		st["tips"] = {}
	# Advice about a fight in progress does not wait behind advice about walking around.
	var urgent: bool = key in URGENT and not (_tip_key in URGENT and tip_t > 0.0)
	if st["tips"].has(key) or not TIPS.has(key) or blocking() or (not urgent and (tip_t > 0.0 or _tip_gap > 0.0)):
		return false
	st["tips"][key] = 1
	_tip_key = key
	tip_l.text = _tip_text(key)
	tip_l.size.y = 0
	tip_t = 8.0
	return true

func _tipped(key: String) -> bool:
	return Game.state.get("tips", {}).has(key)

## The quest being followed and the advice a new player needs, checked twice a second.
func _goal_tick(dt: float) -> void:
	_goal_new = maxf(0.0, _goal_new - dt)
	_tip_gap = maxf(0.0, _tip_gap - dt)
	if tip_t > 0.0:
		tip_t -= dt
		if tip_t <= 0.0:
			_tip_gap = 5.0
	tip_l.modulate.a = 0.0 if blocking() else clampf(minf(tip_t / 0.5, (8.0 - tip_t) / 0.4), 0.0, 1.0)
	cave_l.text = Lang.t(main.world.cave_line()) if main.world and main.world.in_cave() else ""
	goal_b.text = "停下" if main.guide.on else "寻路"
	if main.guide.on and _goal_t < 0.3:
		_goal_t = 0.0            # the line says at once why he has stopped
	goal_l.modulate = Color(1, 1, 1).lerp(Color(1.6, 1.5, 1.0), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)) if _goal_new > 0.0 else Color(1, 1, 1)
	_goal_t -= dt
	if _goal_t > 0.0:
		return
	_goal_t = 0.5
	for l in [goal_l, cave_l, tip_l, toast_l, combat_notice]:
		l.autowrap_mode = wrap_mode()
	var st := Game.state
	var open: Array = Story.quests().filter(func(q): return not q["d"])
	var seen: Array = st.get("seen_q", [])
	var first_new := ""
	for q in open:
		var k := _digits.sub(str(q["t"]), "#", true)
		if not (k in seen):
			seen.append(k)
			if first_new == "":
				first_new = k
	st["seen_q"] = seen
	if first_new != "":
		st["track"] = first_new
		_goal_new = 5.0
	var cur := {}
	for q in open:
		if _digits.sub(str(q["t"]), "#", true) == str(st.get("track", "")):
			cur = q
	if cur.is_empty() and open.size():
		cur = open[0]
		for q in open:
			if str(q["to"]) != "":
				cur = q
				break
		st["track"] = _digits.sub(str(cur["t"]), "#", true)
	_goal = cur
	goal_b.visible = main.guide.on or (not cur.is_empty() and str(cur["to"]) != "")
	if main.guide.on:
		goal_l.text = Lang.t(main.guide.line())
	else:
		goal_l.text = "" if cur.is_empty() else (("" if goal_b.visible else "◆ ") + Lang.t(str(cur["t"])))
	# Advice, one piece at a time, when it first matters.
	if blocking() or main.world == null or main.hero == null or not Game.flag("intro"):
		return
	var W: World = main.world
	var hero = main.hero
	var near := false
	var boss_low := false
	var hurt_fx := false
	for e in W.enemies:
		if is_instance_valid(e) and not e.dead and e.global_position.distance_to(hero.global_position) < 13.0:
			near = true
			boss_low = boss_low or e.stage > 1
			hurt_fx = hurt_fx or not e.fx.is_empty()
	if not _tipped("move"):
		tip("move")
	elif near and not _tipped("fight"):
		tip("fight")
	elif boss_low and not _tipped("rage"):
		tip("rage")
	elif hurt_fx and not _tipped("status"):
		tip("status")
	elif W.momentum_tier() > 0 and not _tipped("momentum"):
		tip("momentum")
	elif float(st["hp"]) < float(st["mhp"]) * 0.45 and int(st["pot"]) > 0 and not hero.dead and not _tipped("salve"):
		tip("salve")
	elif near and _tipped("fight") and st["sk"].size() > 0 and float(st["qi"]) >= Game.sk_q(st["sk"][0]) and not _tipped("skill"):
		tip("skill")
	elif not near and not waypoint().is_empty() and not _tipped("guide"):
		tip("guide")
	elif not near and Game.owned_weapons().size() >= 2 and not _tipped("weapon"):
		tip("weapon")

## 自动寻路: set out for the quest on the line, or stop.
func guide_tap() -> void:
	main.guide.toggle(str(_goal.get("k", "")))
	_goal_t = 0.0

func track(q: Dictionary) -> void:
	Game.state["track"] = _digits.sub(str(q["t"]), "#", true)
	_goal_t = 0.0
	_goal_new = 3.0

## The next stop on the way from one place to another, over the roads on the map.
func _next_hop(from: String, to: String) -> String:
	var key := from + ">" + to
	if _hops.has(key):
		return _hops[key]
	var prev := {from: ""}
	var todo := [from]
	while todo.size():
		var a: String = todo.pop_front()
		for l in LINKS:
			var b := ""
			if l[0] == a:
				b = l[1]
			elif l[1] == a:
				b = l[0]
			if b != "" and not prev.has(b):
				prev[b] = a
				todo.append(b)
	var hop := ""
	var at := to
	while prev.has(at) and str(prev[at]) != "":
		hop = at
		at = prev[at]
	_hops[key] = hop
	return hop

## Where the followed quest leads from here: the way out toward its place, or
## (once there) whoever has something new to say. {} when there is nothing to point at.
func waypoint() -> Dictionary:
	if Coop.on:
		return {}
	if _goal.is_empty() or main == null or main.world == null or main.area == null or not main.world.fight.is_empty():
		return {}
	var to := str(_goal.get("to", ""))
	if to.begins_with("?"):
		to = str(main.guide.goal(_goal)[0])
	if to == "":
		return {}
	var area: GameArea = main.area
	if to == area.area_id:
		var best: Npc = null
		var bd := 1e9
		for n in area.npcs:
			if is_instance_valid(n) and n.mark.is_valid() and n.mark.call():
				var dd: float = n.global_position.distance_to(main.hero.global_position)
				if dd < bd:
					bd = dd
					best = n
		if best:
			return {"pos": best.global_position + Vector3(0, 2.7, 0), "label": best.display_name, "npc": true}
		return {}
	var hop := _next_hop(area.area_id, to)
	for e in area.exits:
		if str(e["to"]) == hop:
			return {"pos": (e["pos"] as Vector3) + Vector3(0, 2.2, 0), "label": str(AREA_NAMES.get(hop, "")), "npc": false}
	return {}

func hurt_tip() -> void:
	if _tipped("fight"):
		tip("dodge")

func blocking() -> bool:
	return dlg.visible or menu.visible or map_ov.visible or title_ov.visible or dead_ov.visible or end_ov.visible or lesson_ov.visible or (coop_ui != null and coop_ui.blocks())

## a clean dodge: the edges of the screen flash cold for a moment
func dodge_flash() -> void:
	cold_a = 1.0

func hurt_flash() -> void:
	flash = 1.0
	hurt_a = 1.0
	hurt_tip()

func _process(dt: float) -> void:
	_lesson_tick(dt)
	var st := Game.state
	if st.is_empty():
		return
	vit.mhp = float(st["mhp"])
	vit.hp = float(st["hp"])
	vit.mqi = float(st["mqi"])
	vit.qi = float(st["qi"])
	vit.xp = float(st["xp"]) / maxf(1.0, Game.need_xp())
	vit.lv = int(st["lv"])
	help_l.modulate.a = clampf((HELP_SECS - float(Game.stat_get("t"))) / 20.0, 0.0, 1.0)
	vit.line = Lang.t("银 %d　药 %d") % [int(st["silver"]), int(st["pot"])]
	if Gear.iron() > 0 and not Coop.on:
		vit.line += Lang.t("　铁 %d") % Gear.iron()
	if show_fps:
		fps_label.text = "%d FPS  ·  P95 %.1f ms" % [roundi(Q.fps), Q.p95_ms]
	var ct := Game.stat_get("t")
	clock.visible = not Coop.pvp
	if map_btn.visible == Coop.pvp:
		map_btn.visible = not Coop.pvp      # no map in a match: the lane is all there is
		_help_text()
	if ct != _clock_s or _clock_lang != Lang.code():
		_clock_lang = Lang.code()
		_clock_s = ct
		clock.text = "%s %s · %d:%02d" % ["☾" if Saga.dusk() else "☀", Lang.t(Saga.hour()), ct / 60, ct % 60]
		clock.modulate = Color(0.72, 0.8, 1.0) if Saga.dusk() else (Color(1.0, 0.72, 0.5) if Saga.phase() > 0.8 else Color.WHITE)
	banner_t -= dt
	var ba := clampf(minf(banner_t / 1.2, (3.6 - banner_t) / 0.8), 0.0, 1.0)
	if main.hero and not main.hero.charge.is_empty():
		ba = 0.0
	banner_l.modulate.a = ba
	banner_sub.modulate.a = ba
	toast_t -= dt
	toast_l.modulate.a = clampf(toast_t / 0.4, 0.0, 1.0)
	if not dlg.visible and toast_t <= 0.0 and _toasts.size():
		toast(_toasts.pop_front())
	flash = maxf(0.0, flash - dt * 3.0)
	hurt_a = maxf(0.0, hurt_a - dt * 1.25)
	cold_a = maxf(0.0, cold_a - dt * 1.6)
	var flashes: bool = st.get("flashes", true)
	cold.color.a = cold_a * 0.4 if flashes else 0.0
	if not cut.is_empty():
		cut["t"] += dt / maxf(0.05, Engine.time_scale)
		if cut["t"] >= cut["d"] + 0.25:
			cut = {}
	var low := float(st["hp"]) < float(st["mhp"]) * 0.25 and float(st["hp"]) > 0.0 and not blocking()
	if flashes:
		red.color.a = maxf(flash * 0.3, (0.17 + sin(Time.get_ticks_msec() * 0.006) * 0.07) if low else 0.0)
	else:
		red.color.a = 0.12 if low else 0.0
	# A heartbeat while close to death: two thumps, a pause.
	if low and main.hero and not main.hero.dead:
		_heart_t -= dt
		if _heart_t <= 0.0:
			_heart_t = 0.95
			_heart_2 = 0.2
			Sfx.play("heart")
		if _heart_2 > 0.0:
			_heart_2 -= dt
			if _heart_2 <= 0.0:
				Sfx.play("heart")
	else:
		_heart_t = 0.0
		_heart_2 = 0.0
	var W: World = main.world
	var hud_on := not (title_ov.visible or end_ov.visible or menu.visible or map_ov.visible)
	# Active notices keep ageing while the conversation owns the screen.
	# Leaving compact combat mode must never move them over the speaker.
	var exploring := hud_on and not blocking()
	help_l.visible = exploring and not touch.visible and get_viewport().get_visible_rect().size.x > 1200
	banner_l.visible = exploring
	banner_sub.visible = exploring
	stats.visible = hud_on
	# An ambush can start before the player locks on. Keep the notification
	# at the edge even during free combat, without hiding exploration goals.
	var fighting := W != null and (not W.fight.is_empty() or W.focused() != null) and not blocking()
	var compact := fighting or (W != null and W.near > 0 and hud_on and not blocking())
	toast_l.visible = hud_on and not dlg.visible and not compact
	combat_notice.visible = compact and toast_t > 0.0
	combat_notice.modulate.a = toast_l.modulate.a
	goal_row.visible = not fighting and not dlg.visible and not dead_ov.visible and goal_l.text != "" and not Coop.on
	cave_l.visible = W != null and W.fight.is_empty() and not dlg.visible and not dead_ov.visible and cave_l.text != ""
	_goal_tick(dt)
	top_bar.visible = hud_on and not dlg.visible and not dead_ov.visible
	overlay.visible = hud_on and not blocking()
	touch.modulate.a = 1.0 if not blocking() else 0.0
	touch.active = not blocking()
	if W:
		var boss = W.fight.get("boss")
		if boss == null and W.depth_boss != null:
			boss = W.depth_boss          # a master's shade in the cave belongs to no story fight
		if boss == null and W.chief != null and is_instance_valid(W.chief) and World._d2(W.chief.global_position, main.hero.global_position) < 20.0:
			boss = W.chief               # nor does a map's 头目
		# Co-op waves are not story fights: their boss is found among the shared foes.
		if boss == null and Coop.on and Coop.I:
			for e in Coop.I.ents.values():
				if is_instance_valid(e) and not e.dead and e.d.has("boss"):
					boss = e
					break
		var on: bool = boss != null and is_instance_valid(boss) and not boss.dead and hud_on
		boss_box.visible = on
		if on:
			var bfx := ""
			for sk2 in Status.KINDS:
				if boss.fx.has(sk2):
					bfx += " · " + str(Status.KINDS[sk2][0])
			var stg := ""
			if boss.dazed > 0.0:
				stg = " · " + Lang.t("气绝")
			elif boss.stage > 1:
				stg = " · " + Lang.t("第二重" if boss.stage == 2 else "第三重")
			boss_name.text = Lang.t(str(boss.d["n"])) + stg + bfx
			boss_name.modulate = Color(1.0, 0.5, 0.4) if boss.stage >= 3 else Color(1, 1, 1)
			boss_bar.sg = clampf(boss.sg / maxf(1.0, boss.sgm), 0.0, 1.0)
			boss_bar.dazed = boss.dazed > 0.0
			boss_bar.mhp = boss.max_hp
			boss_bar.hp = boss.hp
			boss_clock.visible = boss.depth > 0
			if boss.depth > 0:
				boss_clock.text = Lang.t("用时 %s" % World.clock_txt(boss.clock)) + (" · " + Lang.t("最快 %s" % World.clock_txt(boss.best)) if boss.best > 0.0 else "")
				boss_clock.modulate = Color("ffb0a0") if boss.best > 0.0 and boss.clock > boss.best else Color.WHITE
			var cue: String = boss.boss_cue()
			boss_cue.visible = not cue.is_empty() and not blocking() and cut.is_empty()
			if boss_cue.visible:
				boss_cue.text = cue
				var counter: bool = boss.a["ty"] in ["arc", "charge"]
				boss_cue.modulate = Color("ffe697") if counter else Color("ffb099")
				# A timing bar stays visible when the floor is hidden.
				var fraction: float = boss.cue_progress()
				boss_meter.anchor_left = (1.0 - fraction) * 0.5
				boss_meter.anchor_right = (1.0 + fraction) * 0.5
		var n: Npc = W.talk_target if W.fight.is_empty() and not W.focused() and not blocking() and not main.hero.busy() else null
		touch.talk_mode = n != null
		prompt_l.visible = n != null and not touch.visible
		if n:
			prompt_l.text = "[%s] %s · %s" % [Controls.prompt("interact"), Lang.t("交谈"), Lang.t(n.display_name)]
		for p in main.area.npcs:
			if is_instance_valid(p):
				p.set_highlight(p == n)
	overlay.queue_redraw()
	if dlg.visible and dlg_text.visible_characters >= 0:
		dlg_t += dt * 55.0
		if int(dlg_t) >= dlg_text.get_total_character_count():
			dlg_text.visible_characters = -1
			_dlg_options()
		else:
			dlg_text.visible_characters = int(dlg_t)

## Skill slots (keyboard players), the hit counter and arrows toward enemies out of view.
class Overlay extends Control:
	var ui: CanvasLayer

	func _draw() -> void:
		var main: Node = ui.main
		if main == null or main.hero == null or main.world == null:
			return
		var font := get_theme_default_font()
		var st := Game.state
		var hero = main.hero
		var W: World = main.world
		var s: Vector4 = ui.safe()
		_cine(font)
		if W.combo >= 2:
			var t := Lang.t("%d 连" % W.combo)
			var fs := 44 + mini(W.combo, 30)
			var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var tier := W.momentum_tier()
			var ccol: Color = World.MOMENTUM_COL[tier - 1] if tier > 0 else Color(1.0, 0.85, 0.45)
			draw_string_outline(font, Vector2(size.x - s.z - w - 40, size.y * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0, 0, 0, 0.6))
			draw_string(font, Vector2(size.x - s.z - w - 40, size.y * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ccol)
			if tier > 0:
				# 气势: what the combo is worth to every blow
				var mt := Lang.t("气势 +%d%%" % (tier * 10))
				var mw := font.get_string_size(mt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
				var mp := Vector2(size.x - s.z - mw - 40, size.y * 0.36 + 34)
				draw_string_outline(font, mp, mt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 6, Color(0, 0, 0, 0.6))
				draw_string(font, mp, mt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, ccol)
		# Arrows toward enemies that are off screen.
		var cam := get_viewport().get_camera_3d()
		if cam:
			var c := size * 0.5
			var focus := W.focused()
			if focus and not ui.cut.get("bars", false) and not cam.is_position_behind(focus._mid()):
				var point := cam.unproject_position(focus._mid())
				# Four open jade brackets leave the weapon and health bars visible.
				for i in 4:
					var d := Vector2.RIGHT.rotated(i * PI * 0.5)
					var side := d.orthogonal() * 8.0
					var corner := PackedVector2Array([point + d * 13.0 - side, point + d * 21.0, point + d * 13.0 + side])
					draw_polyline(corner, Color(0.02, 0.09, 0.1, 0.9), 7.0, true)
					draw_polyline(corner, Color("abffe6"), 3.0, true)
			var mk = W.hero.mark             # may have been freed since he looked
			if focus == null and is_instance_valid(mk) and not ui.cut.get("bars", false) and not cam.is_position_behind(mk.global_position):
				# the archer's mark, before he shoots: three arcs on the ground under it
				var rad: float = maxf(0.7, mk.hit_radius + 0.25)
				var turn := Time.get_ticks_msec() * 0.0016
				for i in 3:
					var ring := PackedVector2Array()
					for j in 9:
						var a := turn + i * TAU / 3.0 + j * 0.17
						ring.append(cam.unproject_position(mk.global_position + Vector3(cos(a) * rad, 0.08, sin(a) * rad)))
					draw_polyline(ring, Color(0.1, 0.12, 0.04, 0.8), 6.0, true)
					draw_polyline(ring, Color("e8f27a"), 3.0, true)
			for e in W.enemies:
				if not is_instance_valid(e) or e.dead or (Coop.pvp and e.uk != "hero" and e.uk != "bot"):
					continue
				var p: Vector3 = e.global_position + Vector3(0, 1, 0)
				var sp := cam.unproject_position(p)
				var behind := cam.is_position_behind(p)
				if not behind and Rect2(Vector2.ZERO, size).has_point(sp):
					continue
				var dir := (sp - c).normalized()
				if behind:
					dir = -dir
				var edge := c + dir * (minf(size.x, size.y) * 0.5 - 46.0)
				var side := Vector2(-dir.y, dir.x)
				if e.st == "wind" and st.get("flashes", true):
					# About to strike from out of sight: the arrow swells and turns bright.
					var beat := 1.5 + 0.25 * sin(Time.get_ticks_msec() * 0.02)
					draw_colored_polygon(PackedVector2Array([edge + dir * 16 * beat, edge - dir * 8 * beat + side * 11 * beat, edge - dir * 8 * beat - side * 11 * beat]), Color(1.0, 0.9, 0.35, 0.95))
				else:
					draw_colored_polygon(PackedVector2Array([edge + dir * 16, edge - dir * 8 + side * 11, edge - dir * 8 - side * 11]), Color(1.0, 0.3, 0.2, 0.8))
			# Where the last blow came from: a red arc on that side of the view.
			if ui.hurt_a > 0.0 and W.hurt_src != Vector3.INF and st.get("flashes", true):
				var to: Vector3 = cam.global_transform.basis.inverse() * (W.hurt_src - hero.global_position)
				var hd := Vector2(to.x, to.z)
				if hd.length() > 0.2:
					var ang := hd.angle()            # +x is screen right, -z (ahead) is screen up
					var rad := minf(size.x, size.y) * 0.5 - 30.0
					draw_arc(c, rad, ang - 0.36, ang + 0.36, 20, Color(1.0, 0.22, 0.16, 0.75 * ui.hurt_a), 10.0, true)
					draw_arc(c, rad + 9.0, ang - 0.22, ang + 0.22, 14, Color(1.0, 0.5, 0.35, 0.6 * ui.hurt_a), 4.0, true)
		# The way to the followed quest: a gold marker in the world, or at the screen edge.
		var wp: Dictionary = ui.waypoint()
		if cam and not wp.is_empty():
			var wpos: Vector3 = wp["pos"]
			var far: float = wpos.distance_to(hero.global_position)
			if far > (9.0 if wp["npc"] else 4.5):
				var c2 := size * 0.5
				var sp2 := cam.unproject_position(wpos)
				var behind2 := cam.is_position_behind(wpos)
				var gold := Color(1.0, 0.84, 0.36, 0.95)
				var txt := "%s %dm" % [Lang.t(str(wp["label"])), int(far)]
				var tw2 := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
				var inside := Rect2(Vector2(60, 110), size - Vector2(120, 260)).has_point(sp2)
				if not behind2 and inside:
					var bob := sin(Time.get_ticks_msec() * 0.005) * 4.0
					var q := sp2 + Vector2(0, bob)
					draw_colored_polygon(PackedVector2Array([q + Vector2(0, 20), q + Vector2(-15, -3), q + Vector2(0, -22), q + Vector2(15, -3)]), gold)
					draw_string_outline(font, q + Vector2(-tw2 * 0.5, 46), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 10, Color(0, 0, 0, 0.75))
					draw_string(font, q + Vector2(-tw2 * 0.5, 46), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, gold)
				else:
					var dir2 := (sp2 - c2).normalized()
					if behind2:
						dir2 = -dir2
					if dir2 == Vector2.ZERO:
						dir2 = Vector2.UP
					var edge2 := c2 + dir2 * (minf(size.x, size.y) * 0.5 - 96.0)
					var side2 := Vector2(-dir2.y, dir2.x)
					draw_colored_polygon(PackedVector2Array([edge2 + dir2 * 30, edge2 - dir2 * 12 + side2 * 20, edge2 - dir2 * 3, edge2 - dir2 * 12 - side2 * 20]), gold)
					var tp := edge2 - dir2 * 52 - Vector2(tw2 * 0.5, -10)
					draw_string_outline(font, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 10, Color(0, 0, 0, 0.75))
					draw_string(font, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, gold)
		_minimap(main, W, s, wp)
		if not hero.charge.is_empty() and hero.charge.t >= 0.18 and not ui.blocking():
			_charge_bar(font, hero, s)
		if ui.touch.visible:
			return
		# Skill slots.
		var mm: bool = Controls.mouse_mode()
		var en := Arts.emp_now(hero)
		if en.size() and hero.charge.is_empty():
			# 借势: the next plain blow carries the last art's sect
			var et := Lang.t("借势·%s") % Lang.t(str(en[0]))
			var ew := font.get_string_size(et, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			var ep := Vector2((size.x - ew) * 0.5, size.y - s.w - 76.0 - 44 - 22)
			draw_string_outline(font, ep, et, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, Color(0, 0, 0, 0.7))
			draw_string(font, ep, et, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(en[1], 0.5 + 0.5 * float(en[2])))
		var keys := Controls.skill_keys()
		var n: int = st["sk"].size()
		var pick := clampi(Game.sel_skill, 0, maxi(0, n - 1))
		var slot := 76.0
		var gap := 10.0
		var total := (n + 2) * (slot + gap) - gap
		var x := (size.x - total) * 0.5
		var y := size.y - s.w - slot - 44
		var gold := Color("cca564")
		HudBar.frame(self, x - 13, y - 5, total + 26, slot + 10, 11, gold)
		HudBar.fill(self, x - 13, y - 5, total + 26, slot + 10, 11, 1.0,
			Color("4d3930"), Color("13242b"), Color("241916"))
		for end in [x - 10, x + total + 10]:
			HudBar.diamond(self, Vector2(end,y + slot * 0.5), 5, gold)
		for i in n + 2:
			var r := Rect2(x + i * (slot + gap), y, slot, slot)
			var icon := ""
			var key := ""
			var cd := 0.0
			var cdm := 1.0
			var dim := false
			var bs := {}
			var col := Color(0.9, 0.7, 0.35)
			if i < n:
				var k: String = st["sk"][i]
				icon = k
				key = keys[i]
				cd = float(hero.cds.get(k, 0.0))
				cdm = Game.sk_cd(k)
				bs = Arts.btn(hero, k)
				dim = float(st["qi"]) < Arts.cost(hero, k)
				if bs.g != "":
					dim = false
					cd = 0.0
				if not Arts.fits(k):
					dim = true
				col = Game.col(int(Game.SKCOL.get(k, 0xffe0a0)))
			elif i == n:
				icon = "salve"
				key = Controls.hint("salve")
				dim = int(st["pot"]) <= 0
				col = Color(0.5, 1.0, 0.6)
			else:
				icon = "swap"
				key = Controls.hint("swap_weapon")
				dim = Game.owned_weapons().size() < 2 and not Coop.pvp     # in 门派争锋 the slot goes home
			if mm and i < n and i == pick:
				# The art the right mouse button will use: raised, with a gold frame.
				r.position.y -= 10.0
				draw_rect(r.grow(5.0), Color(1.0, 0.86, 0.45, 0.95), false, 3.0)
			var rim := Color(col, 0.4 if dim else 0.9)
			HudBar.frame(self, r.position.x, r.position.y, slot, slot, 0.0, rim)
			HudBar.fill(self, r.position.x, r.position.y, slot, slot, 0.0, 1.0,
				Color(col, 0.1 if dim else 0.32), Color("14202a"), Color("080e18"))
			draw_rect(r.grow(-4), Color(col, 0.23), false, 1.0)
			HudBar.diamond(self, r.position + Vector2(slot * 0.5, slot + 1), 4.0, rim)
			if icon == "swap" and not Coop.pvp:
				Icons.paint_swap(self, Game.wc_cur(), r.get_center() + Vector2(1, 1), slot * 0.9, 0.46 if dim else 1.0)
			else:
				Icons.paint(self, icon, r.get_center() + Vector2(1, 1), slot * 0.9, 0.46 if dim else (0.3 if i > n and Coop.pvp else 1.0))
			if i > n and Coop.pvp:
				var rt: String = Lang.t("回城")
				var rw := font.get_string_size(rt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
				draw_string(font, r.position + Vector2((slot - rw) * 0.5, slot * 0.5 + 8), rt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.92, 0.7))
			if i < n and cd <= 0.0 and not dim:
				var left := Brawl.ao_ready(hero, str(st["sk"][i]))
				if left > 0.0:
					# an 奥义 waits on this art: a gold frame that closes in as the time runs out
					var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.012)
					draw_rect(r.grow(4.0 + 10.0 * left / Brawl.AO_GAP), Color(1.0, 0.86, 0.4, pulse), false, 3.0)
					draw_string(font, r.position + Vector2(slot - 24, 20), "奥", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.9, 0.5))
			if i < n:
				# 二段 / 蓄力 / 连段: the slot says what a press will do now
				if bs.window > 0.0:
					draw_rect(Rect2(r.position.x, r.end.y + 6, slot, 5), Color(0.02, 0.06, 0.12, 0.8))
					draw_rect(Rect2(r.position.x, r.end.y + 6, slot * bs.window, 5), Color("91f6df"))
				elif bs["pulse"] and st.get("flashes", true):
					var pz := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.014)
					draw_rect(r.grow(3.0), Color(1.0, 1.0, 1.0, pz), false, 3.0)
				if bs["tag"] != "":
					draw_string(font, r.position + Vector2(slot - 20, 20), str(bs["tag"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.7, 0.95, 1.0))
				if bs.ring >= 0.0:
					draw_rect(r.grow(3.0), Color("b5fff1") if bs.ring < 1.0 else Color("ffe09b"), false, 3.0)
				if bs.g != "":
					Icons.followup(self, font, r.get_center(), slot * 0.5, Lang.t(bs.g))
			if i < n and not Arts.fits(str(st["sk"][i])):
				draw_rect(r.grow(-3), Color(0.0, 0.0, 0.0, 0.55))
				Icons.paint_need(self, Arts.wield(str(st["sk"][i]))[0], r.get_center(), slot * 0.62)
			if cd > 0.0:
				draw_rect(Rect2(r.position, Vector2(slot, slot * clampf(cd / cdm, 0.0, 1.0))), Color(0, 0, 0, 0.62))
				var ct := "%.1f" % cd
				var cw := font.get_string_size(ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
				var cp := r.position + Vector2((slot - cw) * 0.5, slot - 8)
				draw_string_outline(font, cp, ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 5, Color("071020"))
				draw_string(font, cp, ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
			var key_w := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			var key_size := clampi(int(16 * (slot - 12) / maxf(1, key_w)), 9, 16)
			var width := minf(slot - 12, ceilf(font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, key_size).x))
			var plate := Rect2(r.position - Vector2(2,2), Vector2(width + 10, 21))
			draw_rect(plate, Color("0c2026"))
			draw_rect(plate, gold, false, 1.4)
			draw_string(font, r.position + Vector2(3, 15), key, HORIZONTAL_ALIGNMENT_LEFT, width, key_size, Color("ffedb8"))
			if i == n:
				var count := str(int(st["pot"]))
				var w := font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
				var pos := r.end - Vector2(w + 7, 8)
				draw_string_outline(font, pos, count, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color("071020"))
				draw_string(font, pos, count, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)

	## Letterbox bars and the name of the move during a close-up.
	## The player can read the name and power without looking down at a held finger.
	func _charge_bar(font: Font, hero: Node, safe: Vector4) -> void:
		var k: String = hero.charge.k
		var power := Arts.charge_power(hero.charge.t) - 1.0
		var status := Lang.t("蓄满") if power >= 1.0 else "%d%%" % floori(power * 100.0)
		var ink := Color("ffe3a6") if power >= 1.0 else Color("acf9ef")
		if hero.guide.visible and hero.guide.reach < 0.01:
			status = Lang.t("受阻")
			ink = Color("ffb69e")
		var label := Lang.t(Game.sk_name(k)) + "   ·   " + status
		var fs := 25 if Game.state.get("large_text", false) else 21
		var width := maxf(246, font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 58)
		var x := (size.x + safe.x - safe.z - width) * 0.5
		var y := size.y - safe.w - (102 if ui.touch.visible else 190)
		var height := float(fs + 24)
		draw_colored_polygon(HudBar.slab(x, y, width, height, 12), Color(0.025, 0.07, 0.09, 0.90))
		draw_string(font, Vector2(x, y + fs + 5), label, HORIZONTAL_ALIGNMENT_CENTER, width, fs, ink)
		draw_rect(Rect2(x + 12, y + height - 8, width - 24, 4), Color(0.21, 0.26, 0.29))
		draw_rect(Rect2(x + 12, y + height - 8, (width - 24) * power, 4), ink)
		HudBar.diamond(self, Vector2(x + 12 + (width - 24) * power, y + height - 6), 5.0, ink)

	func _cine(font: Font) -> void:
		var c: Dictionary = ui.cut
		if c.is_empty():
			return
		var t: float = c["t"]
		var d: float = c["d"]
		var k := clampf(t / 0.12, 0.0, 1.0) * clampf((d + 0.25 - t) / 0.25, 0.0, 1.0)
		if c["bars"]:
			var bh := size.y * 0.1 * k
			draw_rect(Rect2(0, 0, size.x, bh), Color(0, 0, 0, 0.92))
			draw_rect(Rect2(0, size.y - bh, size.x, bh), Color(0, 0, 0, 0.92))
		var title := Lang.t(str(c["title"]))
		if title == "":
			return
		var col: Color = c["col"]
		var fs := int(clampf(size.y * 0.11, 54, 110) * (1.0 + 0.5 * maxf(0.0, 1.0 - t / 0.14)))
		var w := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var pos := Vector2((size.x - w) * 0.5, size.y * 0.3)
		draw_string_outline(font, pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 14, Color(0, 0, 0, 0.8 * k))
		draw_string(font, pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col, k))
		var sub := Lang.t(str(c["sub"]))
		if sub != "":
			var w2 := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
			draw_string_outline(font, Vector2((size.x - w2) * 0.5, pos.y + 48), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 8, Color(0, 0, 0, 0.8 * k))
			draw_string(font, Vector2((size.x - w2) * 0.5, pos.y + 48), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1, 0.96, 0.86, k))

	## A small round map of this area: ways out (gold), people (white, gold when
	## they have something new to say), enemies (red) and the hero (arrow).
	func _minimap(main: Node, W: World, s: Vector4, wp := {}) -> void:
		var R := 58.0 if ui.touch.visible else 74.0
		var c := Vector2(size.x - s.z - R - 16, s.y + 96 + R)
		var area: GameArea = main.area
		var mid := Vector3.ZERO
		var span := area.radius + 4.0
		if area.bounds.has_area():
			var bc := area.bounds.get_center()
			mid = Vector3(bc.x, 0, bc.y)
			span = maxf(area.bounds.size.x, area.bounds.size.y) * 0.5 + 2.0
		var k := R / span
		draw_circle(c, R, Color(0.04, 0.03, 0.05, 0.55))
		draw_arc(c, R, 0, TAU, 48, Color(0.9, 0.7, 0.35, 0.7), 2.0, true)
		var at := func(p: Vector3) -> Vector2:
			return c + (Vector2(p.x - mid.x, p.z - mid.z) * k).limit_length(R - 4.0)
		if area.landmark:
			var point: Vector2 = at.call(area.landmark.global_position)
			var diamond := PackedVector2Array([point + Vector2.UP * 6, point + Vector2.RIGHT * 5, point + Vector2.DOWN * 6, point + Vector2.LEFT * 5, point + Vector2.UP * 6])
			draw_polyline(diamond, Color("13272d"), 4.0, true)
			draw_polyline(diamond, Color("77eadc"), 2.0, true)
		for e in area.exits:
			var q: Vector2 = at.call(e["pos"])
			draw_rect(Rect2(q - Vector2(4, 4), Vector2(8, 8)), Color(1.0, 0.82, 0.4))
		for n in area.npcs:
			if is_instance_valid(n):
				var hot: bool = n.mark.is_valid() and n.mark.call()
				draw_circle(at.call(n.global_position), 4.0 if hot else 3.0, Color(1.0, 0.85, 0.3) if hot else Color(0.9, 0.9, 0.9, 0.8))
		if Coop.pvp and Coop.I:
			# 门派争锋: both sides in their colours; towers square, heroes large
			var pv: Pvp = Coop.I.pv
			var P: Vector3 = main.hero.global_position
			for e in pv.live():
				if not is_instance_valid(e) or e.dead:      # a unit freed as the match ends
					continue
				var mine: bool = e.tm == pv.team
				if not mine and e.uk != "struct" and pv._hidden_from(e.global_position, P):
					continue
				var col: Color = Pvp.TCOL[e.tm] if e.tm >= 0 else Color(0.85, 0.8, 0.6)
				var q2: Vector2 = at.call(e.global_position)
				if e.uk == "struct":
					draw_rect(Rect2(q2 - Vector2(5, 5), Vector2(10, 10)), col)
					draw_rect(Rect2(q2 - Vector2(5, 5), Vector2(10, 10)), Color(0, 0, 0, 0.7), false, 1.5)
				elif e.uk == "camp":
					# 野怪: a small amber lozenge, so that a camp worth visiting is found from the road
					draw_colored_polygon(PackedVector2Array([q2 + Vector2(0, -4.5), q2 + Vector2(4.5, 0), q2 + Vector2(0, 4.5), q2 + Vector2(-4.5, 0)]), Color(1.0, 0.74, 0.2))
				else:
					draw_circle(q2, 4.5 if e.uk in ["hero", "bot", "lord"] else 2.2, col)
			for id in Coop.I.peers:
				var g = Coop.I.ghost(id)
				if g != null and is_instance_valid(g) and not g.foe and not g.dead:
					draw_circle(at.call(g.global_position), 4.5, Pvp.TCOL[pv.team])
		else:
			for e in W.enemies:
				if is_instance_valid(e) and not e.dead:
					draw_circle(at.call(e.global_position), 5.0 if e.chief != "" else 3.5, Color(1.0, 0.3, 0.22))
			for cs in W._spawns:
				if cs.has("chief") and not cs["done"] and (not cs.has("cond") or cs["cond"].call()):
					# the camp of this map's 头目
					var q: Vector2 = at.call(cs["pos"])
					draw_colored_polygon(PackedVector2Array([q + Vector2(0, -8), q + Vector2(7, 0), q + Vector2(0, 8), q + Vector2(-7, 0)]), Color(0.05, 0.02, 0.02, 0.9))
					draw_colored_polygon(PackedVector2Array([q + Vector2(0, -6), q + Vector2(5, 0), q + Vector2(0, 6), q + Vector2(-5, 0)]), Color(1.0, 0.25, 0.15))
		if not wp.is_empty():
			var wq: Vector2 = at.call(wp["pos"])
			draw_arc(wq, 7.0 + 3.0 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)), 0, TAU, 20, Color(1.0, 0.84, 0.36), 2.0, true)
		var hp: Vector2 = at.call(main.hero.global_position)
		var f: float = main.hero.facing
		var d := Vector2(sin(f), cos(f))
		var sd := Vector2(-d.y, d.x)
		draw_colored_polygon(PackedVector2Array([hp + d * 8, hp - d * 5 + sd * 5, hp - d * 5 - sd * 5]), Color(0.55, 0.85, 1.0))

# ---------------------------------------------------------------- conversations
func _build_dialogue() -> void:
	dlg = PanelContainer.new()
	dlg.add_theme_stylebox_override("panel", box_style(Color(0.06, 0.035, 0.03, 0.92), Color(0.9, 0.7, 0.35, 0.85), 2, 20, 10))
	dlg.visible = false
	root.add_child(dlg)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	dlg.add_child(v)
	dlg_name = label("", 30, GOLD)
	v.add_child(dlg_name)
	dlg_text = rich("", 26)
	dlg_text.custom_minimum_size = Vector2(0, 76)
	v.add_child(dlg_text)
	dlg_opts = VBoxContainer.new()
	dlg_opts.add_theme_constant_override("separation", 8)
	v.add_child(dlg_opts)
	dlg.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			_dlg_skip())
	# Wrapped choices only know their height once they have a width: place the box again then.
	dlg.minimum_size_changed.connect(func(): layout.call_deferred())
	origin_box = PanelContainer.new()
	origin_box.add_theme_stylebox_override("panel", box_style(Color(0.06, 0.035, 0.03, 0.82), Color(0.9, 0.7, 0.35, 0.6), 2, 16, 6))
	origin_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	origin_box.visible = false
	root.add_child(origin_box)
	origin_stage = SectStage.new(Vector2(210, 300))
	origin_box.add_child(origin_stage)

## How the hero would look with this origin, in what they wear now.
func _origin_look(ok: String) -> Dictionary:
	var st := Game.state
	var was = st.get("origin", "")
	st["origin"] = ok
	var L := Looks.hero_look()
	st["origin"] = was
	return L

func _show_origin(ok: String) -> void:
	origin_stage.show_look(_origin_look(ok), SECT_COL.get(ok, GOLD))

func open_dialogue(key: String) -> void:
	var n := Story.node(key)
	if n.is_empty():
		close_dialogue()
		return
	if key != "boon":
		main.guide.stop()
	dlg_node = n
	dlg_name.text = str(n["n"])
	dlg_text.autowrap_mode = wrap_mode()
	dlg_text.text = str(n["t"])
	dlg_text.visible_characters = 0
	dlg_t = 0.0
	for c in dlg_opts.get_children():
		c.queue_free()
	dlg.visible = true
	origin_box.visible = key in ["origin", "origin2"]
	if origin_box.visible:
		var ok := str(Game.state.get("origin", ""))
		_show_origin(ok if Story.ORIGIN.has(ok) else str(Story.ORIGIN.keys()[0]))
	layout.call_deferred()

func _dlg_skip() -> void:
	if dlg_text.visible_characters >= 0:
		dlg_t = 1e6

func _dlg_options() -> void:
	var opts: Array = dlg_node.get("o", [])
	if opts.is_empty():
		opts = [{"t": "（离开）", "go": "", "a": []}]
	for i in opts.size():
		var o: Dictionary = opts[i]
		var b := button("%d　%s" % [i + 1, str(o["t"])], func(): _dlg_choose(o), 24, Vector2(0, 54))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for a in o.get("a", []):
			if a is Array and a.size() > 1 and str(a[0]) == "origin":
				# Pointing at an origin puts its disciple on show.
				var ok := str(a[1])
				b.mouse_entered.connect(func(): _show_origin(ok))
				b.focus_entered.connect(func(): _show_origin(ok))
		b.autowrap_mode = wrap_mode()
		dlg_opts.add_child(b)
	layout.call_deferred()

func _dlg_choose(o: Dictionary) -> void:
	# Close first: an action may start a fight or open the ending.
	var go := str(o.get("go", ""))
	if go == "":
		close_dialogue()
	Story.run(o.get("a", []))
	if go != "":
		open_dialogue(go)

func close_dialogue() -> void:
	if is_instance_valid(speaker):
		speaker.resume_idle()
	speaker = null
	if not dlg.visible:
		return
	dlg.visible = false
	origin_box.visible = false
	dlg_node = {}
	Game.save_game()

# ---------------------------------------------------------------- menu
func _build_menu() -> void:
	menu = screen(0.8)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for k in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + k, 28)
	menu.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	menu_tabs = HBoxContainer.new()
	menu_tabs.add_theme_constant_override("separation", 8)
	menu_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(menu_tabs)
	for t in TABS:
		var id: String = t[0]
		var b := button(t[1], func(): open_menu(id), 26, Vector2(92, 60))
		b.set_meta("tab", id)
		menu_tabs.add_child(b)
	head.add_child(button("关闭", close_menu))
	# The list on one side, the details of whatever is picked on the other
	# (side by side on a wide screen, stacked on an upright phone).
	menu_split = BoxContainer.new()
	menu_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_split.add_theme_constant_override("separation", 14)
	v.add_child(menu_split)
	menu_scroll = ScrollContainer.new()
	menu_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_split.add_child(menu_scroll)
	menu_side = PanelContainer.new()
	menu_side.add_theme_stylebox_override("panel", box_style(Color(0.1, 0.06, 0.05, 0.82), Color(0.9, 0.7, 0.35, 0.5), 2, 18, 10))
	menu_split.add_child(menu_side)
	var ss := ScrollContainer.new()
	ss.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_side.add_child(ss)
	menu_side_body = VBoxContainer.new()
	menu_side_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_side_body.add_theme_constant_override("separation", 12)
	ss.add_child(menu_side_body)
	menu_body = VBoxContainer.new()
	menu_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_body.add_theme_constant_override("separation", 10)
	menu_scroll.add_child(menu_body)

func open_menu(t := "q") -> void:
	if title_ov.visible or dead_ov.visible or end_ov.visible or dlg.visible:
		return
	map_ov.visible = false
	_binding = ""
	tab = t
	menu.visible = true
	get_tree().paused = true
	_render_menu()

func close_menu() -> void:
	_binding = ""
	menu.visible = false
	reset_arm = false
	get_tree().paused = false
	Game.save_game()

func _head(t: String) -> void:
	var l := label(t, 28, GOLD)
	menu_body.add_child(l)

func _row(t: String, btn: Button = null, fs := 22, btn2: Button = null) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box_style(Color(0.1, 0.06, 0.05, 0.6), Color(0.9, 0.7, 0.35, 0.25), 1, 10, 6))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	h.add_child(rich(t, fs))
	if btn:
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(btn)
	if btn2:
		btn2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(btn2)
	menu_body.add_child(p)

func _hint(t: String) -> void:
	menu_body.add_child(rich("[color=#b8ad98]%s[/color]" % t, 20))

## Round seal for a martial art, weapon or inventory item.
class Glyph extends Control:
	var ch := ""
	var col := Color.WHITE
	var dim := false
	func _init(c: String, k: Color, size := 64.0, d := false) -> void:
		ch = c
		col = k
		dim = d
		custom_minimum_size = Vector2(size, size)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.5
		var c := size * 0.5
		var k := Color(0.45, 0.42, 0.4) if dim else col
		draw_circle(c, r - 1.0, Color(k.r * 0.22, k.g * 0.22, k.b * 0.22, 0.95))
		draw_arc(c, r - 2.5, 0.0, TAU, 48, Color(k.r, k.g, k.b, 0.5 if dim else 0.95), 3.0, true)
		draw_arc(c, r - 7.0, 0.0, TAU, 48, Color(k.r, k.g, k.b, 0.25), 1.0, true)
		if Icons.CELLS.has(ch):
			Icons.paint(self, ch, c, r * 1.7, 0.5 if dim else 1.0)
			return
		var f := get_theme_default_font()
		var fs := int(r * 1.05)
		var w := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(c.x - w * 0.5, c.y + fs * 0.36), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, k.lightened(0.35) if not dim else k)

## One picture tile: seal, name, a short line under it, and (for arts) how far
## the next level is. `on` marks the tile now shown in the detail panel.
func tile(glyph: String, col: Color, title: String, sub: String, on: bool, cb: Callable, prog := -1.0, badge := "", dim := false) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	var art := tab == "s"
	b.custom_minimum_size = Vector2(0, 198) if art else Vector2(150, 168)
	if art:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := box_style(Color(0.12, 0.07, 0.06, 0.78), Color(0.9, 0.7, 0.35, 0.22), 1, 8, 10)
	var so := box_style(Color(0.3, 0.12, 0.06, 0.92), GOLD, 3, 8, 10)
	b.add_theme_stylebox_override("normal", so if on else sb)
	b.add_theme_stylebox_override("hover", so if on else sb)
	b.add_theme_stylebox_override("pressed", so)
	b.add_theme_stylebox_override("disabled", sb)
	b.pressed.connect(func():
		Sfx.play("ui")
		cb.call())
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(Glyph.new(glyph, col, 70.0, dim))
	var english_size := 19 if art else 15
	var t := label(title, english_size if Lang.en else 21, Color(0.62, 0.58, 0.52) if dim else TEXT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if art:
		t.custom_minimum_size.y = 56
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.max_lines_visible = 2
	v.add_child(t)
	var u := label(sub, 17, Color(0.55, 0.52, 0.47) if dim else DIM)
	u.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	u.clip_text = true
	v.add_child(u)
	if prog >= 0.0:
		var pb := bar(col.darkened(0.1), 6)
		pb.max_value = 1.0
		pb.value = prog
		v.add_child(pb)
	if badge != "":
		var bl := label(badge, 16, Color(0.1, 0.06, 0.04))
		bl.add_theme_constant_override("shadow_offset_x", 0)
		bl.add_theme_constant_override("shadow_offset_y", 0)
		var bp := PanelContainer.new()
		bp.add_theme_stylebox_override("panel", box_style(GOLD, GOLD, 0, 3, 6))
		bp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bp.position = Vector2(6, 6)
		bp.add_child(bl)
		b.add_child(bp)
	return b

## A wrapping row of tiles in the list.
func _flow(parent: Control = null) -> HFlowContainer:
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 10)
	h.add_theme_constant_override("v_separation", 10)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(parent if parent else menu_body).add_child(h)
	return h

## Each Arts section follows the width left over after the detail pane and
## scrollbar. Keep all four slots in one row or in balanced pairs.
class ArtGrid extends GridContainer:
	func _ready() -> void:
		get_parent().resized.connect(_fit_cards)
		_fit_cards()

	func _fit_cards() -> void:
		if not is_inside_tree():
			return
		var width := (get_parent() as Control).size.x
		columns = 4 if width >= 750.0 else (2 if width >= 370.0 else 1)

func _art_grid() -> ArtGrid:
	var grid := ArtGrid.new()
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	menu_body.add_child(grid)
	return grid

## A small labelled number, e.g. 攻击 24.
func chip(name: String, value: String, col := GOLD) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box_style(Color(0.14, 0.08, 0.06, 0.8), Color(col.r, col.g, col.b, 0.45), 1, 10, 8))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var a := label(name, 17, DIM)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(a)
	var b := label(value, 26, col)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(b)
	p.custom_minimum_size = Vector2(104, 0)
	return p

## A named bar with numbers at its end, e.g. 气血 ▓▓▓░ 96/130.
func _meter(name: String, cur: float, top: float, col: Color, parent: Control = null) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var a := label(name, 22, DIM)
	a.custom_minimum_size = Vector2(70, 0)
	h.add_child(a)
	var pb := bar(col, 16)
	pb.max_value = maxf(1.0, top)
	pb.value = cur
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pb)
	var n := label("%d / %d" % [int(cur), int(top)], 20)
	n.custom_minimum_size = Vector2(110, 0)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(n)
	(parent if parent else menu_body).add_child(h)

func _art_col(k: String) -> Color:
	if Game.weapon_classes.has(k) or k == "roll":
		return GOLD
	return SECT_COL.get(str(Game.sect_of.get(k, "")), JH_COL)

func _art_glyph(k: String) -> String:
	if k == "roll":
		return "dodge"
	if Game.weapon_classes.has(k):
		return Icons.weapon(k) if Icons.weapon(k) != "" else str(Game.weapon_classes[k]["n"])
	return k

## How far an art is toward its next level, 0..1 (1 at the top level).
func _art_prog(k: String) -> float:
	var l := Game.slv(k)
	if l >= 10:
		return 1.0
	var o: Dictionary = Game.state["sl"].get(k, {"lv": 1, "xp": 0})
	return clampf(float(o["xp"]) / Game.sneed(l), 0.0, 1.0)

func _art_tile(k: String, badge := "", slot := -1) -> Button:
	var kk := k
	var b := tile(_art_glyph(k), _art_col(k), Game.sk_name(k), "第%s重" % Game.CN[Game.slv(k)], sel_art == k, func():
		sel_art = kk
		_render_menu(), _art_prog(k), badge)
	if Game.skills.has(k) and Game.has(k) and Arts.fits(k):
		_drag_art(b, k, slot)
	return b

## Arts can be dragged: onto a slot of the bar to take that key, or onto another art to
## trade places with it. `slot` is this tile's own place on the bar (-1 when it is off it).
func _drag_art(b: Control, k: String, slot: int) -> void:
	var kk := k
	b.set_drag_forwarding(
		func(_at: Vector2):
			if kk == "":
				return null
			var pv := Glyph.new(_art_glyph(kk), _art_col(kk), 84.0)
			var holder := Control.new()
			holder.add_child(pv)
			pv.position = Vector2(-42, -42)
			b.set_drag_preview(holder)
			return {"art": kk},
		func(_at: Vector2, data) -> bool:
			return data is Dictionary and data.has("art") and str(data["art"]) != kk and (slot >= 0 or kk != ""),
		func(_at: Vector2, data) -> void:
			var st := Game.state
			var a := str(data["art"])
			if slot >= 0:
				Game.slot_art(a, slot)
			elif a in st["sk"]:
				Game.slot_art(kk, st["sk"].find(a))    # dropped on an art off the bar: that one takes its place
			else:
				return
			Sfx.play("ui")
			sel_art = a
			_render_menu())

## The key (or the place, on a phone) each slot of the bar answers to.
func _slot_keys() -> Array:
	if touch.visible:
		return ["一", "二", "三", "四"]
	return Controls.skill_keys()

## Fills the detail panel for the art picked in the 武学 tab.
func _art_detail() -> void:
	var st := Game.state
	var k := sel_art
	var sb := menu_side_body
	var col := _art_col(k) if k == "roll" or Game.weapon_classes.has(k) or Game.skills.has(k) else GOLD
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	sb.add_child(top)
	top.add_child(Glyph.new(_art_glyph(k), col, 84.0))
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(tv)
	if k == "roll":
		tv.add_child(label("翻滚", 32, GOLD))
		tv.add_child(label("身法", 20, DIM))
		sb.add_child(rich("翻滚时不受伤害。\n\n在敌人出招的一瞬间翻滚，会触发[color=#ffe6b8]「身法」[/color]：时间放慢，并回复内力。", 22))
		return
	var known: bool = Game.weapon_classes.has(k) or Game.has(k)
	tv.add_child(label(Game.sk_name(k), 32, GOLD))
	var is_w: bool = Game.weapon_classes.has(k)
	tv.add_child(label("兵器武学" if is_w else Game.sk_cat(k), 20, col))
	if not known:
		var how := "江湖秘籍：击败首领或精英有机会得到。"
		if Game.sect_of.has(k):
			var sec := str(Game.sect_of[k])
			var arts: Array = Game.sects["arts"][sec]
			var i := arts.find(k)
			how = "拜入%s后，修为到 %d 时向%s请教。" % [sec, int(Game.sect_lvs(sec)[i]), str(Game.sects["masters"][sec])] if i > 0 else "拜入%s即可学到。" % sec
		sb.add_child(rich("[color=#b8ad98]尚未学会。[/color]\n" + how, 22))
		return
	var l := Game.slv(k)
	var o: Dictionary = st["sl"].get(k, {"lv": 1, "xp": 0})
	sb.add_child(label("第%s重 · %s" % [Game.CN[l], Game.SKT[l - 1]], 24))
	if l < 10:
		var need := ceili(Game.sneed(l) / float(Game.PAGE_XP))
		var have := mini(need, floori(int(o["xp"]) / float(Game.PAGE_XP)))
		_meter("残页", have, need, col, sb)
	else:
		sb.add_child(label("已练至最高重", 20, DIM))
	if not is_w:
		var ch := HBoxContainer.new()
		ch.add_theme_constant_override("separation", 10)
		sb.add_child(ch)
		ch.add_child(chip("内力", str(Game.sk_q(k)), Color("6ab0ff")))
		ch.add_child(chip("调息", "%.1f 秒" % Game.sk_cd(k), Color("c8c0b0")))
		ch.add_child(chip("威力", "%d%%" % int(round(Game.sk_mul(k) * 100)), Color("ff9a5a")))
		if Arts.role(k) != "":
			ch.add_child(chip("定位", Arts.role(k), Arts.ROLE_COL[Arts.role(k)]))
	sb.add_child(rich(str((Game.weapon_classes[k] if is_w else Game.skills[k]).get("tx", "")), 22))
	if not is_w:
		if Arts.HOW.has(k):
			sb.add_child(rich("[color=#ffe6b8]◆ %s[/color]" % Lang.t(str(Arts.HOW[k])), 20))
		var em: Array = Arts.EMP[Arts.sect(k)]
		sb.add_child(rich("[color=#b8d8ff]◆ %s[/color]" % (Lang.t("借势·%s：用完这一招的三秒内，下一记普通攻击%s。") % [Lang.t(str(em[0])), Lang.t(str(em[1]))]), 20))
	# 属性异常: what it does to a foe besides the damage.
	var sfx := Status.kind_of(k)
	if sfx != "":
		var lead := Lang.t("属性异常（重击时有时触发）" if is_w else "属性异常")
		sb.add_child(rich("[color=#%s]◆ %s · %s[/color]" % [Status.col(sfx).to_html(false), lead, Lang.t(str(Status.TX[sfx]))], 20))
	# 连招: the same sect's arts turn one another into an 奥义.
	var sect := str(Game.sect_of.get(k, "")) if not is_w else ""
	if sect != "" and Brawl.AO.has(sect):
		var a: Array = Brawl.AO[sect]
		var mates: Array = []
		for mk in Game.sects["arts"].get(sect, []):
			if mk != k and Game.skills.has(mk):
				mates.append(Lang.t(str(Game.skills[mk]["n"])))
		if mates.size():
			sb.add_child(rich("[color=#ffd76a]◆ %s · %s[/color]" % [Lang.t("连招"), Lang.t("四秒内接在 %s 之后使出，化为奥义·%s：%s") % [Lang.t(" / ").join(mates), Lang.t(str(a[0])), Lang.t(str(a[3]))]], 20))
	# What the fifth and tenth levels add: lit once reached.
	for part in str(notes.get(k, "")).split("　", false):
		var at := 5 if part.begins_with("第五重") else 10
		var txt := part.get_slice("：", 1) if "：" in part else part
		var got := l >= at
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		sb.add_child(h)
		h.add_child(Glyph.new(Game.CN[at], GOLD, 40.0, not got))
		h.add_child(rich(("[color=#ffe6b8]%s[/color]" if got else "[color=#8f8676]%s（未领悟）[/color]") % txt, 20))
	if is_w:
		if k != Game.wc_cur():
			sb.add_child(rich("[color=#b8ad98]换上%s时生效。[/color]" % str(Game.weapon_classes[k]["n"]), 20))
		return
	if not Arts.fits(k):
		sb.add_child(rich(Lang.t("换上%s后可装入招式栏。") % Lang.t(Arts.wield_txt(k)), 20))
		return
	var kk := k
	# which slot (and so which key) this art sits on
	var keys := _slot_keys()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	sb.add_child(label("放到招式栏：", 20, DIM))
	sb.add_child(row)
	for i in 4:
		var ii := i
		var cur: bool = i < st["sk"].size() and st["sk"][i] == k
		var sbn := button(keys[i], func():
			Game.slot_art(kk, ii)
			_render_menu(), 24, Vector2(64, 56))
		sbn.disabled = cur or i > st["sk"].size()
		if cur:
			sbn.add_theme_color_override("font_disabled_color", GOLD)
		row.add_child(sbn)
	if k in st["sk"]:
		sb.add_child(button("从招式栏卸下", func():
			Game.unslot_art(kk)
			_render_menu(), 26, Vector2(0, 64)))
	else:
		var full: bool = st["sk"].size() >= 4
		var b := button("装上招式栏", func():
			Game.slot_art(kk, st["sk"].size())
			_render_menu(), 26, Vector2(0, 64))
		b.disabled = full
		sb.add_child(b)
		if full:
			sb.add_child(rich("[color=#b8ad98]招式栏已满，先卸下一招。[/color]", 20))

## The seal character for an item: a weapon shows its kind (剑, 刀 ...).
func _item_glyph(it: Dictionary) -> String:
	if it.get("s", "") == "wep":
		return _art_glyph(str(it.get("look", {}).get("wep", "sword")))
	return str(SLOT_GLYPH.get(str(it.get("s", "")), "物"))

## Fills the detail panel for the item picked in the 装备 tab.
func _item_detail() -> void:
	var st := Game.state
	var sb := menu_side_body
	var it: Dictionary = Gear.item(sel_item) if Game.gear.has(sel_item) else {}
	if it.is_empty():
		sb.add_child(rich("[color=#b8ad98]这一格是空的。\n从左边的行囊里挑一件换上。[/color]", 22))
		return
	var slot := str(it.get("s", ""))
	var cur = st["eq"].get(slot)
	var r := int(it.get("r", 1))
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	sb.add_child(top)
	top.add_child(Glyph.new(_item_glyph(it), Game.RARC[r], 84.0))
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(tv)
	tv.add_child(label(Gear.title(sel_item), 30, Game.RARC[r]))
	var kind := HBoxContainer.new()
	kind.add_theme_constant_override("separation", 14)
	kind.add_child(label(Game.RAR[r], 20, Game.RARC[r]))
	var gr := Gear.grade(sel_item)
	if gr > 0:
		kind.add_child(label("◆" + Lang.t(Gear.GRADE[gr]), 20, Game.col(Gear.COL[gr])))
	tv.add_child(kind)
	var ch := _flow(sb)
	for p in [["atk", "攻击"], ["def", "防御"], ["hp", "气血"], ["qi", "内力"], ["crit", "会心"]]:
		if not it.has(p[0]):
			continue
		var val := ("+%d%%" % int(round(float(it[p[0]]) * 100))) if p[0] == "crit" else "+%d" % int(it[p[0]])
		ch.add_child(chip(p[1], val))
	if slot == "wep":
		ch.add_child(chip("兵器", str(Game.weapon_classes[str(it.get("look", {}).get("wep", "sword"))]["n"]), Color("c8c0b0")))
	var c := _cmp(sel_item, cur)
	if c != "":
		sb.add_child(rich("[color=#b8ad98]与身上的相比[/color]" + c, 22))
	sb.add_child(rich("[color=#b8ad98]%s[/color]" % str(it.get("tx", "")), 21))
	var iid := sel_item
	if iid == cur:
		if slot == "head" or slot == "acc":
			sb.add_child(button("卸下", func():
				Game.unequip(slot)
				_render_menu(), 26, Vector2(0, 64)))
		else:
			sb.add_child(_tag("已装备"))
	else:
		sb.add_child(button("换上", func():
			Game.equip(iid)
			_render_menu(), 26, Vector2(0, 64)))

func _render_menu() -> void:
	for b in menu_tabs.get_children():
		b.modulate = Color(1, 1, 1) if b.get_meta("tab") == tab else Color(0.7, 0.7, 0.7)
	for c in menu_body.get_children():
		menu_body.remove_child(c)
		c.queue_free()
	for c in menu_side_body.get_children():
		menu_side_body.remove_child(c)
		c.queue_free()
	var vs := root.size
	var tall := vs.y > vs.x
	menu_split.vertical = tall
	menu_side.visible = tab == "s" or tab == "e"
	menu_side.custom_minimum_size = Vector2(0, vs.y * 0.36) if tall else Vector2(clampf(vs.x * 0.32, 360.0, 520.0), 0)
	var keep := menu_scroll.scroll_vertical
	(func(): menu_scroll.scroll_vertical = keep).call_deferred()
	var st := Game.state
	match tab:
		"q":
			_head("江湖事")
			var qs := Story.quests()
			if qs.is_empty():
				_hint("还没有要办的事。和镇上的人聊聊。")
			for q in qs:
				if q["d"]:
					_row("[color=#8f8676]✓ %s[/color]" % Lang.t(str(q["t"])))
					continue
				var on_q: bool = not _goal.is_empty() and str(_goal["t"]) == str(q["t"])
				var qq: Dictionary = q
				_row("[color=#ffe6b8]◆[/color] %s" % Lang.t(str(q["t"])), button("● 追踪中" if on_q else "○ 追踪", func():
					track(qq)
					_goal_tick(0.0)
					_render_menu(), 20, Vector2(112, 44)), 22, null if str(q["to"]) == "" else button("前往", func():
						track(qq)
						close_menu()
						main.guide.stop()
						main.guide.start(str(qq["k"])), 20, Vector2(76, 44)))
			var family := Game.wc_cur()
			_head("%s   %d / 3" % [Lang.t("兵器试招") + " · " + Lang.t(Game.sk_name(family)), Game.drill_count(family)])
			var goals := ["在镇中空地的木桩上打出最后一击", "迎击一次金色招式", "完成一次完美闪避"]
			for i in Game.DRILLS.size():
				var done: bool = Game.flag("practice_" + family + "_" + Game.DRILLS[i]) != null
				_hint(("✓ " if done else "○ ") + Lang.t(goals[i]))
			_hint("每种兵器首次完成可得金创药和八点兵器心得")
			_head("线索（%d/3）" % st["clues"].size())
			var cf := _flow()
			for k in Game.CLUE:
				var got: bool = k in st["clues"]
				var b := tile({"map": "图", "token": "令", "poison": "毒"}[k], Color("f0c060"), str(Game.CLUE[k]) if got else "？？？", "已得" if got else "未寻得", false, func(): pass, -1.0, "", not got)
				b.custom_minimum_size.x = 190
				cf.add_child(b)
			if st["ev"].size():
				_head("证据（%d/3）" % st["ev"].size())
				var ef := _flow()
				for k in Game.EVD:
					var got2: bool = k in st["ev"]
					var b2 := tile({"mask": "面", "letter": "信", "brand": "牌"}[k], Color("d06a6a"), str(Game.EVD[k]) if got2 else "？？？", "已得" if got2 else "未寻得", false, func(): pass, -1.0, "", not got2)
					b2.custom_minimum_size.x = 190
					ef.add_child(b2)
		"s":
			var cw := Game.wc_cur()
			if sel_art == "":
				sel_art = str(st["sk"][0]) if st["sk"].size() else cw
			_head("招式栏（%d/4）" % st["sk"].size())
			var bar_f := _art_grid()
			var keys := _slot_keys()
			for i in 4:
				if i < st["sk"].size():
					bar_f.add_child(_art_tile(str(st["sk"][i]), keys[i], i))
				else:
					var eb := tile("空", Color(0.6, 0.55, 0.5), "空位", "拖一门武学过来", false, func(): pass, -1.0, keys[i], true)
					_drag_art(eb, "", i)
					bar_f.add_child(eb)
			_hint("换兵器时自动切换招式栏，每类兵器单独记住排招。")
			_hint("按住一门武学拖到招式栏的格子上，它就归那个键；拖到另一门武学上则两者对调。" if not touch.visible else "按住一门武学拖到招式栏的格子上，或点开它再选「放到第几格」。")
			var off: Array = st["known"].filter(func(k): return not (k in st["sk"]))
			if off.size():
				_head("未装上的武学")
				var off_f := _art_grid()
				for k in off:
					off_f.add_child(_art_tile(str(k)))
			_head("兵器与身法")
			var w_f := _art_grid()
			w_f.add_child(_art_tile(cw, "在用"))
			for k in Game.weapon_classes:
				if k != cw and st["sl"].has(k):
					w_f.add_child(_art_tile(str(k)))
			w_f.add_child(tile(_art_glyph("roll"), GOLD, "翻滚", "身法", sel_art == "roll", func():
				sel_art = "roll"
				_render_menu()))
			# What is still out there to learn: lit seals are learned, grey ones are not.
			var got := Game.JH_BOOK.filter(func(k): return Game.has(k)).size()
			_head("江湖秘籍（%d/%d）" % [got, Game.JH_BOOK.size()])
			var jh_f := _art_grid()
			for k in Game.JH_BOOK:
				jh_f.add_child(_lore_tile(str(k)))
			for sec in Game.sects["arts"]:
				var arts: Array = Game.sects["arts"][sec]
				if not Game.has(arts[0]):
					continue
				_head("门派 · %s" % sec)
				var s_f := _art_grid()
				for k in arts:
					s_f.add_child(_lore_tile(str(k)))
			menu_body.add_child(button("收起说明" if show_help else "？ 武学怎样精进", func():
				show_help = not show_help
				_render_menu(), 22, Vector2(0, 52)))
			if show_help:
				_hint("武学不止按一下：有的可以按住蓄力，有的按住不放能一直打下去，有的能再按一次打出第二段，有的要合着节拍按。每门武学的页面上都写着它的用法。")
				_hint("借势：用完任何一门武学，三秒内的下一记普通攻击会带上那一派的劲道。击杀敌人，会让刚用的武学调息缩短三成；闪躲得恰到好处，所有武学的调息各减一秒。")
				_hint("武学靠「秘籍残页」精进：小怪有 %d%% 机会掉落，精英必掉 2 张，首领必掉 3 张，多半落在招式栏里的武学和手上兵器的武学上。" % int(Game.PAGE_RATE * 100))
				_hint("每突破一重威力更强、内力消耗更少；第五重与第十重会领悟新变化。")
				_hint("江湖秘籍人人可学：首领有 %d%% 机会掉落，精英有 %d%%（精英带金色血条）。门派武学要拜入门派、完成师门的事才能学到。" % [int(Game.BOOK_BOSS * 100), int(Game.BOOK_ELITE * 100)])
			_art_detail()
		"e":
			var cf2 := _flow()
			cf2.add_child(chip("攻击", str(Game.attack()), Color("ff9a5a")))
			cf2.add_child(chip("防御", str(Game.defense()), Color("8fd0c0")))
			cf2.add_child(chip("会心", "%d%%" % int(round(Game.crit() * 100)), Color("f0c060")))
			cf2.add_child(chip("气血", str(int(st["mhp"])), Color("e07a6a")))
			cf2.add_child(chip("内力", str(int(st["mqi"])), Color("6ab0ff")))
			_head("身上")
			var worn := _flow()
			for sl in Game.SLOTS:
				var slot: String = sl[0]
				var cur = st["eq"].get(slot)
				var it0: Dictionary = Gear.item(str(cur)) if cur != null and Game.gear.has(str(cur)) else {}
				worn.add_child(tile(_item_glyph(it0) if not it0.is_empty() else str(SLOT_GLYPH[slot]), Game.RARC[int(it0.get("r", 1))] if not it0.is_empty() else Color(0.6, 0.55, 0.5),
					Gear.title(str(cur)) if not it0.is_empty() else "未佩戴", str(sl[1]) + _grade_txt(cur), sel_slot == slot, func():
						sel_slot = slot
						sel_item = str(cur) if cur != null else ""
						_render_menu(), -1.0, "", it0.is_empty()))
			var cur_s = st["eq"].get(sel_slot)
			if sel_item == "" and cur_s != null:
				sel_item = str(cur_s)
			var bag: Array = st["inv"].filter(func(id): return Game.gear.get(id, {}).get("s", "") == sel_slot)
			var sname := ""
			for sl in Game.SLOTS:
				if sl[0] == sel_slot:
					sname = sl[1]
			_head("行囊 · %s（%d）" % [sname, bag.size()])
			if bag.is_empty():
				_hint("还没有这一类的东西。")
			var bag_f := _flow()
			for id in bag:
				var iid: String = id
				var it: Dictionary = Gear.item(iid)
				var r := int(it.get("r", 1))
				bag_f.add_child(tile(_item_glyph(it), Game.RARC[r], Gear.title(iid), Game.stat_txt(it), sel_item == iid, func():
					sel_item = iid
					_render_menu(), -1.0, "已装备" if iid == cur_s else _better(iid, cur_s)))
			_hint("铁铺的阿虎和布庄的阿秀有装备出售，江湖中的强敌也会留下好东西。")
			_hint("拾来的装备带着自己的成色（精工、妙品、神品），同一件只留更好的，差的熔成精铁。攒下精铁，去找阿虎淬炼兵器。")
			if Gear.iron() > 0:
				_hint("精铁 %d" % Gear.iron())
			_item_detail()
		"c":
			var hh := HBoxContainer.new()
			hh.add_theme_constant_override("separation", 16)
			menu_body.add_child(hh)
			hh.add_child(Glyph.new("侠", GOLD, 96.0))
			var hv := VBoxContainer.new()
			hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hv.alignment = BoxContainer.ALIGNMENT_CENTER
			hh.add_child(hv)
			hv.add_child(label("修为 %d" % int(st["lv"]), 32, GOLD))
			hv.add_child(label("名声：%s（%d）" % [Game.align_name(), int(st["al"])], 22, DIM))
			_meter("修为", float(st["xp"]), float(Game.need_xp()), Color("f0c060"))
			_meter("气血", ceilf(float(st["hp"])), float(st["mhp"]), Color("c8483c"))
			_meter("内力", ceilf(float(st["qi"])), float(st["mqi"]), Color("4a8ad8"))
			var sf := _flow()
			sf.add_child(chip("攻击", str(Game.attack()), Color("ff9a5a")))
			sf.add_child(chip("防御", str(Game.defense()), Color("8fd0c0")))
			sf.add_child(chip("会心", "%d%%" % int(round(Game.crit() * 100)), Color("f0c060")))
			sf.add_child(chip("长剑打磨", "%d / 3" % int(st["sw"]), Color("c8c0b0")))
			sf.add_child(chip("银两", str(int(st["silver"]))))
			sf.add_child(chip("金创药", str(int(st["pot"])), Color("7ad08a")))
			if str(st.get("ended", "")) != "":
				_row("已达成结局：[b]%s[/b]" % Story.ENDS[st["ended"]][0])
			if Game.ng() > 0:
				_row("再入江湖：第 %d 次" % (Game.ng() + 1))
			if str(st.get("origin", "")) != "":
				_row("出身：%s" % Lang.t(str(Story.ORIGIN[st["origin"]][0])))
			var bn: Dictionary = st.get("boons", {})
			if not bn.is_empty():
				_head("悟道")
				for bk in bn:
					_row("[color=#ffe6b8]%s[/color]%s　%s" % [Lang.t(Saga.BOONS[bk][0]), "" if int(bn[bk]) < 2 else " ×%d" % int(bn[bk]), Lang.t(Saga.BOONS[bk][1])])
			_head("这一路")
			var rf := _flow()
			rf.add_child(chip("历时", Game.time_txt(Game.stat_get("t")), Color("9fd8ff")))
			rf.add_child(chip("击败", str(Game.stat_get("kills")), Color("ff9a5a")))
			rf.add_child(chip("最高连击", str(Game.stat_get("combo")), Color("f0c060")))
			rf.add_child(chip("甲等战评", str(Game.stat_get("jia")), Color("ffd27a")))
			rf.add_child(chip("身法闪避", str(Game.stat_get("perf")), Color("8fd0c0")))
			rf.add_child(chip("倒下", str(Game.stat_get("deaths")), Color("d06a6a")))
			_head("江湖名录")
			_hint("每一次走到结局，都会记在这里；重新开始也不会抹去。")
			_record(menu_body)
		"o":
			if not Q.is_mobile:
				_head("操作")
				var hc := _flow()
				for o in [["kb", "纯键盘"], ["mouse", "键盘 + 鼠标"]]:
					var id: String = o[0]
					var b := button(("● " if Controls.mode() == id else "○ ") + str(o[1]), func():
						st["ctl"] = id
						Game.save_game()
						_help_text()
						_render_menu(), 26, Vector2(230, 64))
					hc.add_child(b)
				hc.add_child(button("按键设置", func():
					_show_keys = not _show_keys
					_render_menu(), 24))
				if _show_keys:
					_hint("选择按键后按新键。冲突时互换，Esc 取消。")
					var actions := _flow()
					for name_key in Controls.EDITABLE:
						var action: String = name_key
						var key := "…" if _binding == action else Controls.key_name(action)
						actions.add_child(button(Lang.t(Controls.EDITABLE[action]) + "   " + key, func():
							_binding = action
							_render_menu(), 23, Vector2(205,54)))
					actions.add_child(button("恢复默认按键", func():
						Controls.reset_keys()
						_help_text()
						_render_menu(), 23))
				_hint("金色双线可拼招，红色斜纹须闪避。")
			else:
				_head("触控布局")
				var layout_row := _flow()
				for index in 3:
					var option := index
					var title: String = ["标准", "靠边", "上移"][option]
					layout_row.add_child(button(("● " if int(st.get("touch_layout",1)) == option else "○ ") + Lang.t(title),func():
						st.touch_layout = option
						Game.save_game()
						touch._layout()
						_render_menu(),24))
			_head("可读性")
			var readability := _flow()
			readability.add_child(button("大号文字" if not st.get("large_text",false) else "标准文字",func():
				st.large_text = not st.get("large_text",false)
				_text_scale()
				Game.save_game()
				_render_menu(),24))
			_head("语言 Language")
			var hl := _flow()
			for o in [["zh", "中文"], ["en", "English"]]:
				var lid: String = o[0]
				var lb := button(("● " if Lang.code() == lid else "○ ") + str(o[1]), func():
					Lang.set_lang(lid)
					_help_text()
					_render_menu(), 26, Vector2(190, 64))
				lb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
				hl.add_child(lb)
			_head("难度")
			var hd := _flow()
			for i in Game.DIFF_NAMES.size():
				var di: int = i
				hd.add_child(button(("● " if Game.diff() == di else "○ ") + str(Game.DIFF_NAMES[di]), func():
					st["diff"] = di
					Game.save_game()
					_render_menu(), 26, Vector2(170, 64)))
			_hint(["敌人照旧：血少、出手慢，适合只想看故事。", "敌人更耐打、下手更重、出招更快（默认）。", "敌人血量近两倍、伤害大增、几乎不给喘息，留给高手。"][Game.diff()] + " 改动对之后出现的敌人生效。")
			_head("声音与震动")
			var h := HFlowContainer.new()
			h.add_theme_constant_override("h_separation", 10)
			h.add_theme_constant_override("v_separation", 10)
			menu_body.add_child(h)
			for o in [["mus", "音乐"], ["snd", "音效"]]:
				var key: String = o[0]
				h.add_child(button("%s：%s" % [o[1], Game.VOL_NAMES[Game.vol(key)]], func():
					# Each press is one step quieter; after off it is full again.
					Game.set_vol(key, (Game.vol(key) + 4) % 5)
					Sfx.refresh()
					if key == "snd":
						Sfx.play("hit")
					Game.save_game()
					_render_menu(), 26, Vector2(190, 64)))
			for o in [["vib", "震动"], ["shake", "镜头震动"], ["flashes", "战斗闪光"], ["blood", "血迹"], ["cine", "特写镜头"]]:
				var key2: String = o[0]
				h.add_child(button("%s：%s" % [o[1], "开" if st.get(key2, true) else "关"], func():
					st[key2] = not st.get(key2, true)
					if key2 == "vib" and st[key2]:
						Input.vibrate_handheld(30)
					Game.save_game()
					_render_menu(), 26, Vector2(190, 64)))
			h.add_child(button("首领登场：" + ["每次完整", "初见完整", "关"][clampi(int(st.get("bossin", 1)), 0, 2)], func():
				st["bossin"] = (clampi(int(st.get("bossin", 1)), 0, 2) + 1) % 3
				Game.save_game()
				_render_menu(), 26, Vector2(250, 64)))
			_head("视角")
			var hv2 := _flow()
			hv2.add_child(button("转动速度：" + str(Game.SENS_NAMES[clampi(int(st.get("sens", 2)), 0, 4)]), func():
				st["sens"] = (clampi(int(st.get("sens", 2)), 0, 4) + 1) % 5
				Game.save_game()
				_render_menu(), 26, Vector2(250, 64)))
			hv2.add_child(button("上下反转：" + ("开" if st.get("invy", false) else "关"), func():
				st["invy"] = not st.get("invy", false)
				Game.save_game()
				_render_menu(), 26, Vector2(250, 64)))
			# 门派争锋 is watched from on high, or with the view that follows the hero
			hv2.add_child(button("争锋视角：" + ("跟随" if st.get("pvfree", false) else "俯视"), func():
				if main.rig.top:
					coop_ui.swap_view()
				else:
					st["pvfree"] = not st.get("pvfree", false)
				Game.save_game()
				_render_menu(), 26, Vector2(250, 64)))
			_hint("配乐：Kevin MacLeod（incompetech.com），以 CC BY 4.0 授权使用。音效取自 OpenGameArt 的 CC0 素材。")
			_head("画面")
			var h2 := HFlowContainer.new()
			h2.add_theme_constant_override("h_separation", 10)
			h2.add_theme_constant_override("v_separation", 10)
			menu_body.add_child(h2)
			h2.add_child(button("画质：" + Q.NAMES[Q.level], func():
				Q.cycle()
				_render_menu(), 26, Vector2(190, 64)))
			h2.add_child(button("水墨风格：" + ("开" if Q.ink else "关"), func():
				Q.set_ink(not Q.ink)
				_render_menu(), 26, Vector2(190, 64)))
			h2.add_child(button("显示帧率：" + ("开" if show_fps else "关"), func():
				toggle_fps()
				_render_menu(), 26, Vector2(190, 64)))
			if not Q.is_mobile:
				h2.add_child(button("全屏 / 窗口", main.toggle_full, 26, Vector2(190, 64)))
			if not SteamBridge.on:        # Steam brings its own updates
				_head("版本")
				var hu := _flow()
				var vl := label("当前版本：%s" % Update.here(), 24)
				vl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				hu.add_child(vl)
				var ub := button(update.button_text(), func():
					if update.state == Update.NEWER:
						Game.save_game()
						update.go()
					else:
						update.ask(), 26, Vector2(190, 64))
				ub.name = "UpdateButton"
				ub.disabled = update.state == Update.ASKING
				hu.add_child(ub)
				if update.line() != "":
					_hint(update.line())
			_head("存档")
			_hint("进度会在换地图、打完一场架、升级和对话结束后自动保存。")
			var h3 := HFlowContainer.new()
			h3.add_theme_constant_override("h_separation", 10)
			menu_body.add_child(h3)
			h3.add_child(button("回到主菜单", func():
				reset_arm = false
				close_menu()
				main.to_title(), 26, Vector2(190, 64)))
			h3.add_child(button("确定重来？进度会清空" if reset_arm else "重新开始", func():
				if reset_arm:
					reset_arm = false
					close_menu()
					main.new_game()
				else:
					reset_arm = true
					_render_menu(), 26, Vector2(190, 64)))
			if not OS.has_feature("web"):
				h3.add_child(button("退出游戏", func():
					Game.save_game()
					Sfx.quit_game(), 26, Vector2(190, 64)))

## A tile for an art in the "still to learn" lists: grey until learned.
func _lore_tile(k: String) -> Button:
	if Game.has(k):
		return _art_tile(k)
	var kk := k
	return tile("？", _art_col(k), "？？？", "未学会", sel_art == k, func():
		sel_art = kk
		_render_menu(), -1.0, "", true)

## "更好" when a bag item beats what is worn overall, else "".
## " · 妙品" after a piece that has a grade
func _grade_txt(id) -> String:
	var g := Gear.grade(id)
	return " · " + Gear.GRADE[g] if g > 0 else ""

func _better(id: String, cur) -> String:
	if cur == null:
		return "更好"
	var a: Dictionary = Gear.item(id)
	var b: Dictionary = Gear.item(str(cur)) if Game.gear.has(str(cur)) else {}
	var sc := 0.0
	for p in [["atk", 1.0], ["def", 1.0], ["hp", 0.12], ["qi", 0.1], ["crit", 60.0]]:
		sc += (float(a.get(p[0], 0)) - float(b.get(p[0], 0))) * float(p[1])
	return "更好" if sc > 0.01 else ""

func _tag(t: String) -> Button:
	var b := button(t, func(): pass)
	b.disabled = true
	return b

## How an item compares with what is worn, e.g. "攻+3 防-1".
func _cmp(id: String, cur) -> String:
	if cur == null or id == cur:
		return ""
	var a: Dictionary = Gear.item(id)
	var b: Dictionary = Gear.item(str(cur)) if Game.gear.has(str(cur)) else {}
	var out := ""
	for p in [["atk", "攻"], ["def", "防"], ["hp", "血"], ["qi", "内"], ["crit", "暴"]]:
		var d := float(a.get(p[0], 0)) - float(b.get(p[0], 0))
		if d == 0.0:
			continue
		var v := ("%d%%" % int(round(absf(d) * 100))) if p[0] == "crit" else str(int(absf(d)))
		out += "  [color=#%s]%s%s%s[/color]" % ["7ad08a" if d > 0 else "e07a6a", p[1], "+" if d > 0 else "-", v]
	return out

func toggle_fps() -> void:
	show_fps = not show_fps
	fps_label.visible = show_fps
	Q.measure_frames(show_fps)
	layout.call_deferred()

# ---------------------------------------------------------------- world map
func _build_map() -> void:
	map_ov = screen(0.84)
	map_draw = Control.new()
	map_draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_draw.draw.connect(_draw_map)
	map_ov.add_child(map_draw)

func open_map() -> void:
	if (blocking() and not menu.visible) or Coop.pvp:      # no leaving a match by the map
		return
	menu.visible = false
	for c in map_ov.get_children():
		if c != map_draw:
			c.queue_free()
	var vp := get_viewport().get_visible_rect().size
	var t := label("江湖舆图", 48, GOLD)
	t.position = Vector2(32, 24)
	map_ov.add_child(t)
	var cb := button("关闭", close_map)
	cb.position = Vector2(vp.x - 140, 24)
	map_ov.add_child(cb)
	var cur: String = main.area.area_id
	var in_fight: bool = not main.world.fight.is_empty() or main.world.near > 0
	for id in WPOS:
		var seen: bool = id == cur or Game.flag("v_" + id)
		var aid: String = id
		var b := button(AREA_NAMES[id] if seen else "？？？", func():
			close_map()
			if aid != cur:
				main.go(aid, ""), 26, Vector2(150, 64))
		b.disabled = not seen or (in_fight and id != cur)
		if id == cur:
			b.modulate = Color(1.0, 0.9, 0.6)
			b.text = "◆ " + b.text
		b.position = _map_pos(id, vp) - Vector2(75, 32)
		map_ov.add_child(b)
	var hint := label("身边有敌人时不能赶路" if in_fight else "点选去过的地方，即可前往", 22, DIM)
	hint.position = Vector2(32, vp.y - 60)
	map_ov.add_child(hint)
	var where := label("◇  " + Lang.t(LANDMARK_NAMES[cur]), 22, Color("77eadc"))
	where.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	map_ov.add_child(where)
	where.position = Vector2(vp.x - 32 - where.get_minimum_size().x, vp.y - 60)
	map_ov.visible = true
	get_tree().paused = true
	map_draw.queue_redraw()

func _map_pos(id: String, vp: Vector2) -> Vector2:
	var step := Vector2(minf(vp.x / 5.6, 250), minf(vp.y / 4.2, 170))
	return vp * 0.5 + Vector2(WPOS[id][0] * step.x, WPOS[id][1] * step.y)

func _draw_map() -> void:
	var vp := get_viewport().get_visible_rect().size
	for l in LINKS:
		map_draw.draw_line(_map_pos(l[0], vp), _map_pos(l[1], vp), Color(0.9, 0.7, 0.35, 0.5), 3.0, true)

func close_map() -> void:
	map_ov.visible = false
	get_tree().paused = false

# ---------------------------------------------------------------- title, defeat, ending
func _build_screens() -> void:
	title_ov = screen(0.55)
	title_ov.visibility_changed.connect(func(): Game.at_title = title_ov.visible)
	dead_ov = screen(0.7)
	end_ov = screen(0.86)
	lesson_ov = screen(0.6)

## A newly learned art: its role, how to press it, its 借势 and its 奥义, on one card.
func show_lesson(k: String) -> void:
	var v := _fill(lesson_ov)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", box_style(Color(0.07, 0.05, 0.045, 0.96), GOLD, 2, 22, 10))
	pc.custom_minimum_size = Vector2(minf(720.0, get_viewport().get_visible_rect().size.x - 40.0), 0)
	v.add_child(pc)
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 12)
	pc.add_child(b)
	var ls := Arts.lesson(k)
	b.add_child(label("新武学", 22, DIM))
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	b.add_child(top)
	top.add_child(Glyph.new(_art_glyph(k), _art_col(k), 84.0))
	var tv := VBoxContainer.new()
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(tv)
	tv.add_child(label(str(ls[0]), 36, GOLD))
	var sub_t := Lang.t(Game.sk_cat(k))
	var tag := Arts.input_tag(k)
	if tag != "":
		sub_t += " · " + Lang.t(tag)
	tv.add_child(label(sub_t, 20, _art_col(k)))
	var rt := rich(str(ls[1]), 22)
	rt.custom_minimum_size.x = pc.custom_minimum_size.x - 48.0
	b.add_child(rt)
	var i: int = Game.state["sk"].find(k)
	if i >= 0:
		b.add_child(label(Lang.t("已放在招式栏第 %d 格，按 %s 施展。") % [i + 1, str(_slot_keys()[i])] if not touch.visible else Lang.t("已放在招式栏第 %d 格。") % (i + 1), 20, DIM))
	elif not Arts.fits(k):
		b.add_child(label(Lang.t("换上%s后可装入招式栏。") % Lang.t(Arts.wield_txt(k)), 20, DIM))
	else:
		b.add_child(label("招式栏已满，可在「志 → 武学」中替换。", 20, DIM))
	var ok := button("明白了", close_lesson, 26, Vector2(220, 64))
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_child(ok)
	lesson_ov.visible = true
	ok.grab_focus.call_deferred()

func close_lesson() -> void:
	lesson_ov.visible = false
	_lesson_gap = 0.4

func _lesson_tick(dt: float) -> void:
	_lesson_gap -= dt
	if lessons.is_empty() or _lesson_gap > 0.0 or blocking() or not lessons_on:
		return
	if main == null or main.world == null or main.hero == null or main.moving or not main.world.fight.is_empty() or main.hero.dead or not cut.is_empty():
		return
	show_lesson(lessons.pop_front())

func _fill(ov: Control) -> VBoxContainer:
	for c in ov.get_children():
		c.queue_free()
	return centre_box(ov)

func _recover_save(restore: bool) -> void:
	if not Game.Store.recover(restore):
		Game.save_failed = true
		show_title()
		return
	if restore:
		Game.load_game()
		get_tree().reload_current_scene()
	else:
		Game.save_issue = Game.Store.FileState.MISSING
		title_ov.visible = false
		main.begin(true)

func show_title(confirm := false) -> void:
	Game.at_title = true
	var v := _fill(title_ov)
	var t := label("青川剑影", 84 if Lang.en else 120, GOLD)
	t.add_theme_font_override("font", load("res://assets/fonts/MaShanZheng-Regular.ttf"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s := label("一柄剑，一块玉佩，一段未了的师门旧事", 28)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	v.add_child(Control.new())
	var big := Vector2(340, 72)
	var blocked := Game.needs_recovery()
	var newer := Game.save_issue == Game.Store.FileState.NEWER
	var unreadable := Game.save_issue == Game.Store.FileState.UNREADABLE
	if blocked or Game.save_failed:
		var msg := "存档失败，请检查剩余空间" if Game.save_failed else "存档受损，已暂停自动保存"
		if newer:
			msg = "请更新游戏以读取此存档"
		if unreadable:
			msg = "无法读取存档，请检查文件权限"
		var note := label(msg, 26, GOLD)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(note)
	if blocked and not newer and not unreadable and Game.Store.inspect(Game.Store.BACKUP, {}) == Game.Store.FileState.OK:
		v.add_child(button("恢复上次存档", func(): _recover_save(true), 30, big))
	if main.had_save and not blocked:
		v.add_child(button("继续江湖（修为 %d · %s）" % [int(Game.state["lv"]), AREA_NAMES.get(str(Game.state["area"]), "")], func():
			title_ov.visible = false
			main.begin(false), 30, big))
	if not newer and not unreadable:
		var restart: bool = blocked or main.had_save
		var caption := "重新开始" if restart else "踏入江湖"
		v.add_child(button("确定重来？进度会清空" if confirm else caption, func():
			if restart and not confirm:
				show_title(true)
			elif blocked:
				_recover_save(false)
			else:
				title_ov.visible = false
				main.begin(true), 30, big))
		if confirm:
			v.add_child(button("取消", func(): show_title(), 26, big))
	if not newer and not unreadable and main.coop and main.coop.url != "":
		v.add_child(button("同道共战（联机）", func(): coop_ui.open(), 30, big))
		v.add_child(button("门派争锋（对战）", func(): coop_ui.open(true), 30, big))
	v.add_child(button("画质：" + Q.NAMES[Q.level], func():
		Q.cycle()
		show_title(), 30, big))
	var lang_b := button("Language: English" if Lang.en else "语言：中文", func():
		Lang.set_lang("zh" if Lang.en else "en")
		show_title(), 30, big)
	lang_b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(lang_b)
	title_ov.visible = true

func show_dead() -> void:
	var v := _fill(dead_ov)
	var t := label("胜败乃兵家常事", 72, Color(0.9, 0.3, 0.25))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var lose := int(int(Game.state["silver"]) * 0.1)
	var s := label("原地再战会丢下一成银两（%d 两）" % lose, 24, DIM)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	var big := Vector2(340, 72)
	v.add_child(button("原地再战", func():
		dead_ov.visible = false
		main.retry(false), 30, big))
	v.add_child(button("回镇疗伤", func():
		dead_ov.visible = false
		main.retry(true), 30, big))
	dead_ov.visible = true

func show_ending(key: String) -> void:
	close_dialogue()
	var v := _fill(end_ov)
	var vp := get_viewport().get_visible_rect().size
	var e: Array = Story.ENDS.get(key, ["江湖浪子", ""])
	var t := label("结局 · " + str(e[0]), 76, GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var body := rich(str(e[1]) + Story.epilogue(), 26)
	body.custom_minimum_size = Vector2(minf(vp.x - 80, 900), 0)
	v.add_child(body)
	# How the journey went, to remember it by (and to show friends).
	var rk := label("评价 · " + Game.rank(), 40, Color(1.0, 0.82, 0.4))
	rk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rk)
	var res := HFlowContainer.new()
	res.alignment = FlowContainer.ALIGNMENT_CENTER
	res.add_theme_constant_override("h_separation", 10)
	res.add_theme_constant_override("v_separation", 8)
	res.custom_minimum_size = Vector2(minf(vp.x - 80, 900), 0)
	res.add_child(chip("历时", Game.time_txt(Game.stat_get("t")), Color("9fd8ff")))
	res.add_child(chip("修为", str(int(Game.state["lv"])), Color("f0c060")))
	res.add_child(chip("击败", str(Game.stat_get("kills")), Color("ff9a5a")))
	res.add_child(chip("最高连击", str(Game.stat_get("combo")), Color("f0c060")))
	res.add_child(chip("身法闪避", str(Game.stat_get("perf")), Color("8fd0c0")))
	res.add_child(chip("倒下", str(Game.stat_get("deaths")), Color("d06a6a")))
	v.add_child(res)
	var nt: Array = Game.state.get("new_titles", [])
	if not nt.is_empty():
		var tl := label(Lang.t("新得称号") + "：" + "、".join(nt.map(func(k): return Lang.t(Saga.TITLES[k][0]))), 30, Color(1.0, 0.82, 0.4))
		tl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.custom_minimum_size = Vector2(minf(vp.x - 80, 900), 0)
		v.add_child(tl)
	var rb := VBoxContainer.new()
	rb.add_theme_constant_override("separation", 6)
	rb.custom_minimum_size = Vector2(minf(vp.x - 80, 900), 0)
	v.add_child(rb)
	_record(rb)
	var big := Vector2(340, 72)
	v.add_child(button("继续闯荡", func(): end_ov.visible = false, 30, big))
	v.add_child(button("再入江湖", func():
		end_ov.visible = false
		main.new_game_plus(), 30, big))
	var hint := label("再入江湖：带着武学、装备和银两从头再走一遍，敌人更强，精英更多", 20, DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)
	v.add_child(button("重新开始", func():
		end_ov.visible = false
		show_title(true), 30, big))
	end_ov.visible = true

## The record kept across journeys: endings, origins and titles, those not yet seen in grey.
func _record(into: Control) -> void:
	var m: Dictionary = Saga.rec()
	var line := func(head: String, all: Array, got: Array, name_of: Callable, hide: bool):
		var parts := []
		for k in all:
			if k in got:
				parts.append("[color=#ffe6b8]%s[/color]" % Lang.t(str(name_of.call(k))))
			else:
				parts.append("[color=#6f685c]%s[/color]" % ("？？？" if hide else Lang.t(str(name_of.call(k)))))
		var r := rich("[color=#f0c060]%s %d/%d[/color]　%s" % [Lang.t(head), all.filter(func(k): return k in got).size(), all.size(), " · ".join(parts)], 20)
		r.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		into.add_child(r)
	line.call("结局", Story.ENDS.keys(), m["ends"], func(k): return Story.ENDS[k][0], true)
	line.call("出身", Story.ORIGIN.keys(), m["origins"], func(k): return Story.ORIGIN[k][0], false)
	line.call("称号", Saga.TITLES.keys(), m["titles"], func(k): return Saga.TITLES[k][0], false)
	var hints := []
	for k in Saga.TITLES:
		if not (k in m["titles"]):
			hints.append("%s：%s" % [Lang.t(Saga.TITLES[k][0]), Lang.t(Saga.TITLES[k][1])])
	if not hints.is_empty():
		var h := rich("[color=#8f8676]%s[/color]" % "　".join(hints.slice(0, 4)), 17)
		h.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		into.add_child(h)
	if int(m.get("cave", 0)) > 0:
		into.add_child(label(Lang.t("试剑洞最深破到第 %d 层") % int(m["cave"]), 18, DIM))
	if int(m.get("ng", 0)) > 0:
		into.add_child(label(Lang.t("再入江湖 %d 次") % int(m["ng"]), 18, DIM))
	if int(m["runs"]) > 0:
		into.add_child(label(Lang.t("走到结局 %d 次") % int(m["runs"]) + " · " + Lang.t("最快") + " " + Lang.t(Game.time_txt(int(m["best"]))), 18, DIM))

func fade(to: float, sec: float) -> void:
	var tw := create_tween()
	tw.tween_property(fade_r, "color:a", to, sec)
	await tw.finished

# ---------------------------------------------------------------- keys
func _text_scale() -> void:
	var large: bool = Game.state.get("large_text",false)
	for gl in [goal_l, cave_l]:
		gl.add_theme_font_size_override("font_size", roundi((20 if touch.visible else 24) * (1.2 if large else 1.0)))
	for l in [tip_l, toast_l, combat_notice, boss_cue, prompt_l]:
		if not l.has_meta("regular"):
			l.set_meta("regular",l.get_theme_font_size("font_size"))
		l.add_theme_font_size_override("font_size",roundi(float(l.get_meta("regular")) * (1.2 if large else 1.0)))
	if not dlg_text.has_meta("regular"):
		dlg_text.set_meta("regular",dlg_text.get_theme_font_size("normal_font_size"))
	dlg_text.add_theme_font_size_override("normal_font_size",roundi(float(dlg_text.get_meta("regular")) * (1.2 if large else 1.0)))

func _input(event: InputEvent) -> void:
	if not _binding.is_empty() and menu.visible and event is InputEventKey and event.pressed:
		get_viewport().set_input_as_handled()
		if event.echo:
			return
		if event.physical_keycode != KEY_ESCAPE and not Controls.bind_key(_binding,event.physical_keycode):
			toast("该按键不可用")
		_binding = ""
		_help_text()
		_render_menu()
		return
	# Enter keyboard/gamepad navigation without leaving a button focused
	# during normal gameplay.
	if not blocking() or not event.is_pressed() or get_viewport().gui_get_focus_owner() != null:
		return
	if event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up") or event.is_action_pressed("ui_focus_next"):
		for panel in [title_ov, dead_ov, end_ov, dlg, menu, map_ov]:
			if panel.visible:
				for b in panel.find_children("*","Button",true,false):
					if b.is_visible_in_tree() and not b.disabled and b.focus_mode != Control.FOCUS_NONE:
						b.grab_focus()
						get_viewport().set_input_as_handled()
						return

func _unhandled_input(e: InputEvent) -> void:
	if lesson_ov.visible:
		if e.is_action_pressed("interact") or e.is_action_pressed("pause") or (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ENTER):
			close_lesson()
			get_viewport().set_input_as_handled()
		return
	if dlg.visible:
		if e is InputEventKey and e.pressed and not e.echo:
			var n: int = e.physical_keycode - KEY_1
			if dlg_text.visible_characters >= 0:
				_dlg_skip()
			elif n >= 0 and n < dlg_opts.get_child_count():
				(dlg_opts.get_child(n) as Button).pressed.emit()
			elif (e.is_action("interact") or e.is_action("attack") or e.physical_keycode == KEY_ENTER) and dlg_opts.get_child_count() == 1:
				(dlg_opts.get_child(0) as Button).pressed.emit()
			get_viewport().set_input_as_handled()
		elif e.is_action_pressed("interact") or e.is_action_pressed("attack"):
			if dlg_text.visible_characters >= 0:
				_dlg_skip()
			elif dlg_opts.get_child_count() == 1:
				(dlg_opts.get_child(0) as Button).pressed.emit()
			get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("pause"):
		back()
	elif e.is_action_pressed("map") and Coop.pvp:
		# 门派争锋 has no map: the same button opens and shuts the shop
		if coop_ui.shop.visible:
			coop_ui.shop.visible = false
		elif not blocking():
			coop_ui.open_shop()
	elif e.is_action_pressed("map"):
		if map_ov.visible:
			close_map()
		else:
			open_map()
	elif e.is_action_pressed("show_fps"):
		toggle_fps()

## Esc and the phone's back button: close what is open, or open the menu.
func back() -> void:
	if lesson_ov.visible:
		close_lesson()
	elif map_ov.visible:
		close_map()
	elif menu.visible:
		close_menu()
	elif dlg.visible:
		_dlg_skip()
	elif not blocking():
		open_menu("q")

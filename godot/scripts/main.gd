extends Node3D
## 青川剑影 (Godot): loads the current area, the hero, the camera, lighting and the HUD.

## Every place the game can load. Add new areas here.
const AREAS := {
	"town": "res://scripts/town.gd",
}
const FONT_COL := Color(1, 0.92, 0.78)

var env: Environment
var sun: DirectionalLight3D
var area: GameArea
var hero: Actor
var rig: Node3D
var hud: CanvasLayer
var touch: Control
var top_bar: HBoxContainer
var q_btn: Button
var fps_label: Label
var toast_label: Label
var prompt_label: Label
var pause_menu: Control
var pm_quality: Button
var pm_fps: Button
var near_npc: Npc
var show_fps := false
var toast_t := 0.0
var shots_dir := ""


func _ready() -> void:
	# The HUD and menus keep working while the world is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().set_quit_on_go_back(false)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots_dir = a.substr(8)
		elif a.begins_with("--quality="):
			Q.level = int(a.substr(10))
			Q.auto_adjust = false
		elif a == "--phone":
			# Use the phone presets on a PC, for review shots and testing.
			Q.is_mobile = true
	_environment()
	_load_area(str(Game.state.get("area", "town")), "")
	rig = Node3D.new()
	rig.set_script(load("res://scripts/cam_rig.gd"))
	rig.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(rig)
	rig.target = hero
	rig.yaw = 0.0
	rig.global_position = hero.global_position + Vector3(0, 1.45, 0)
	_hud()
	Q.changed.connect(_apply_quality)
	Game.toast.connect(_toast)
	get_viewport().size_changed.connect(_layout)
	_apply_quality(Q.level)
	_layout()
	if shots_dir != "":
		_take_shots()

func _load_area(id: String, from: String) -> void:
	if not AREAS.has(id):
		id = "town"
	if area:
		area.queue_free()
	area = GameArea.new()
	area.set_script(load(AREAS[id]))
	area.name = "Area"
	area.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(area)
	area.build()
	Game.state["area"] = id
	Game.state["from"] = from
	if hero == null:
		hero = Actor.new()
		hero.set_script(load("res://scripts/hero.gd"))
		hero.name = "Hero"
		hero.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(hero)
	hero.position = area.entry_point(from)
	hero.model.rotation.y = area.spawn_yaw
	Game.save_game()

func _environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var ps := ProceduralSkyMaterial.new()
	# Warm late-afternoon sky: deep blue overhead, golden haze at the horizon.
	ps.sky_top_color = Color(0.26, 0.4, 0.64)
	ps.sky_horizon_color = Color(0.93, 0.74, 0.55)
	ps.sky_curve = 0.12
	ps.sky_energy_multiplier = 1.0
	ps.ground_horizon_color = Color(0.72, 0.6, 0.48)
	ps.ground_bottom_color = Color(0.18, 0.17, 0.15)
	ps.ground_curve = 0.06
	ps.sun_angle_max = 18.0
	ps.sun_curve = 0.06
	sky.sky_material = ps
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	sky.radiance_size = Sky.RADIANCE_SIZE_128 if Q.is_mobile else Sky.RADIANCE_SIZE_256
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_strength = 0.9
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.25
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.2
	env.ssao_power = 1.6
	env.ssil_radius = 4.0
	env.ssil_intensity = 0.8
	env.sdfgi_use_occlusion = true
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = 0.15
	env.sdfgi_energy = 1.0
	env.sdfgi_read_sky_light = true
	env.fog_light_color = Color(0.74, 0.74, 0.72)
	env.fog_density = 0.0032
	env.fog_aerial_perspective = 0.55
	env.fog_sky_affect = 0.15
	env.volumetric_fog_density = 0.0065
	env.volumetric_fog_albedo = Color(1.0, 0.9, 0.8)
	env.volumetric_fog_anisotropy = 0.62
	env.volumetric_fog_length = 48.0
	env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.07
	env.adjustment_saturation = 1.06
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-27), deg_to_rad(-38), 0)
	sun.light_color = Color(1.0, 0.8, 0.6)
	sun.light_energy = 2.6
	sun.light_angular_distance = 1.2
	sun.light_volumetric_fog_energy = 1.6
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.2
	add_child(sun)
	_clouds()

## A dome of soft drifting cloud above the town, so the sky is not a bare gradient.
func _clouds() -> void:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.006
	n.fractal_octaves = 5
	n.fractal_gain = 0.55
	n.seed = 7
	var tex := NoiseTexture2D.new()
	tex.width = 512
	tex.height = 512
	tex.seamless = true
	tex.noise = n
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_mix;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 lit : source_color = vec3(1.0, 0.86, 0.72);
uniform vec3 shade : source_color = vec3(0.62, 0.56, 0.66);
void fragment() {
	vec2 uv = UV * 2.4 + vec2(TIME * 0.0022, TIME * 0.0009);
	float a = texture(noise_tex, uv).r;
	float b = texture(noise_tex, uv * 2.7 + vec2(0.37, 0.11) - vec2(TIME * 0.003, 0.0)).r;
	float d = smoothstep(0.5, 0.78, a * 0.72 + b * 0.38);
	// Fade toward the rim of the dome so the clouds melt into the horizon haze.
	float rim = 1.0 - smoothstep(0.2, 0.5, length(UV - vec2(0.5)));
	ALBEDO = mix(shade, lit, smoothstep(0.35, 0.9, b));
	ALPHA = d * rim * 0.85;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("noise_tex", tex)
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400, 1400)
	var mi := MeshInstance3D.new()
	mi.name = "Clouds"
	mi.mesh = pm
	mi.material_override = m
	mi.position = Vector3(0, 130, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 2000.0
	add_child(mi)

func _apply_quality(_l: int) -> void:
	Q.apply_viewport(get_viewport())
	Q.apply_env(env)
	Q.apply_sun(sun)
	var shadows := Q.lamp_shadows()
	var lit := Q.lamp_lights()
	for i in area.lamp_lights.size():
		area.lamp_lights[i].visible = i < lit
		area.lamp_lights[i].shadow_enabled = i < shadows
	if q_btn:
		q_btn.text = "画质·" + Q.NAMES[Q.level]
	if pm_quality:
		pm_quality.text = "画质：" + Q.NAMES[Q.level]

# ---------------------------------------------------------------- HUD
func _hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var title := _label(area.display_name, 64, Color(0.98, 0.9, 0.72))
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title.position.y = 60
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hud.add_child(title)
	var tw := create_tween()
	title.modulate.a = 0.0
	tw.tween_property(title, "modulate:a", 1.0, 1.2)
	tw.tween_interval(2.5)
	tw.tween_property(title, "modulate:a", 0.0, 1.5)
	top_bar = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	top_bar.alignment = BoxContainer.ALIGNMENT_END
	hud.add_child(top_bar)
	fps_label = _label("", 22, Color(1, 1, 1, 0.8))
	fps_label.visible = false
	top_bar.add_child(fps_label)
	q_btn = _btn("画质", func(): Q.cycle())
	top_bar.add_child(q_btn)
	if not Q.is_mobile:
		top_bar.add_child(_btn("全屏", _toggle_full))
	top_bar.add_child(_btn("菜单", _toggle_pause))
	toast_label = _label("", 26, FONT_COL)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.modulate.a = 0.0
	var tb := StyleBoxFlat.new()
	tb.bg_color = Color(0.05, 0.03, 0.03, 0.72)
	tb.border_color = Color(0.9, 0.7, 0.35, 0.6)
	tb.set_border_width_all(1)
	tb.set_corner_radius_all(6)
	tb.set_content_margin_all(12)
	toast_label.add_theme_stylebox_override("normal", tb)
	hud.add_child(toast_label)
	prompt_label = _label("", 24, FONT_COL)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.visible = false
	hud.add_child(prompt_label)
	if not Q.is_mobile:
		var help := _label("WASD 移动 · Shift 疾跑 · J/左键 出剑 · 空格 翻滚 · E 交谈 · 右键拖动 转视角 · Esc 菜单", 20, Color(1, 0.95, 0.85, 0.75))
		help.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		help.grow_horizontal = Control.GROW_DIRECTION_BOTH
		help.position.y -= 40
		hud.add_child(help)
	touch = Control.new()
	touch.set_script(load("res://scripts/touch.gd"))
	touch.process_mode = Node.PROCESS_MODE_PAUSABLE
	hud.add_child(touch)
	touch.visible = DisplayServer.is_touchscreen_available()
	touch.look.connect(func(d): rig.look(d))
	touch.attack.connect(_attack_or_talk)
	touch.dodge.connect(func(): hero.press_dodge(Vector3(touch.move.x, 0, touch.move.y).rotated(Vector3.UP, rig.yaw)))
	_pause_menu()

func _label(t: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _btn(t: String, cb: Callable, big := false) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 30 if big else 26)
	# Large enough to press with a thumb.
	b.custom_minimum_size = Vector2(320, 68) if big else Vector2(96, 60)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.05, 0.03, 0.55)
	sb.border_color = Color(0.9, 0.7, 0.35, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	var sp: StyleBoxFlat = sb.duplicate()
	sp.bg_color = Color(0.4, 0.12, 0.06, 0.8)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sp)
	b.add_theme_color_override("font_color", FONT_COL)
	b.pressed.connect(cb)
	return b

func _pause_menu() -> void:
	pause_menu = ColorRect.new()
	(pause_menu as ColorRect).color = Color(0.03, 0.02, 0.03, 0.72)
	pause_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_menu.visible = false
	hud.add_child(pause_menu)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 14)
	pause_menu.add_child(box)
	var t := _label("暂停", 56, Color(0.98, 0.9, 0.72))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	box.add_child(_btn("继续", _toggle_pause, true))
	pm_quality = _btn("画质", func(): Q.cycle(), true)
	box.add_child(pm_quality)
	pm_fps = _btn("显示帧率：关", _toggle_fps, true)
	box.add_child(pm_fps)
	if not Q.is_mobile:
		box.add_child(_btn("全屏 / 窗口", _toggle_full, true))
	box.add_child(_btn("退出游戏", func():
		Game.save_game()
		get_tree().quit(), true))

## Keeps HUD pieces clear of notches, rounded corners and the home bar.
func _safe() -> Vector4:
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

func _layout() -> void:
	if hud == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var s := _safe()
	top_bar.size = Vector2(0, 0)
	top_bar.position = Vector2(vp.x - s.z - 14 - top_bar.get_combined_minimum_size().x, s.y + 12)
	toast_label.size = Vector2(minf(720, vp.x * 0.7), 0)
	toast_label.position = Vector2((vp.x - toast_label.size.x) * 0.5, s.y + 150)
	prompt_label.size = Vector2(vp.x, 0)
	prompt_label.position = Vector2(0, vp.y * 0.62)
	touch.safe = s
	touch.queue_redraw()

func _toast(text: String) -> void:
	toast_label.text = text
	toast_label.size.y = 0
	toast_t = 3.2
	_layout()

func _toggle_fps() -> void:
	show_fps = not show_fps
	fps_label.visible = show_fps
	pm_fps.text = "显示帧率：" + ("开" if show_fps else "关")
	_layout.call_deferred()

func _toggle_pause() -> void:
	var p := not get_tree().paused
	get_tree().paused = p
	pause_menu.visible = p
	top_bar.visible = not p
	if p:
		Game.save_game()

func _toggle_full() -> void:
	var m := DisplayServer.window_get_mode()
	if m == DisplayServer.WINDOW_MODE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _attack_or_talk() -> void:
	if near_npc and hero.state == hero.State.MOVE:
		near_npc.talk(hero)
	else:
		hero.press_attack()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"):
		_toggle_pause()
	elif e.is_action_pressed("quality"):
		Q.cycle()
	elif e.is_action_pressed("fullscreen"):
		_toggle_full()
	elif e.is_action_pressed("show_fps"):
		_toggle_fps()
	elif e.is_action_pressed("interact") and near_npc and not get_tree().paused:
		near_npc.talk(hero)

func _notification(what: int) -> void:
	# Android back button: open the menu instead of dropping out of the game.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_toggle_pause()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and Q.is_mobile and hud and not get_tree().paused:
		_toggle_pause()

func _process(dt: float) -> void:
	if hero == null or rig == null or hud == null:
		return
	hero.cam_yaw = rig.yaw
	hero.touch_move = touch.move if touch.visible else Vector2.ZERO
	if show_fps:
		fps_label.text = "%d 帧" % int(round(Q.fps))
	if toast_t > 0.0:
		toast_t -= dt
		toast_label.modulate.a = clampf(toast_t / 0.4, 0.0, 1.0)
	if get_tree().paused:
		return
	# Who is close enough to talk to?
	var n := area.npc_near(hero.global_position)
	if n != near_npc:
		if near_npc:
			near_npc.set_highlight(false)
		near_npc = n
		if n:
			n.set_highlight(true)
		touch.talk_mode = n != null
		prompt_label.visible = n != null and not touch.visible
		if n:
			prompt_label.text = "按 E 与%s交谈" % n.display_name

# ---------------------------------------------------------------- screenshots for review
func _take_shots() -> void:
	get_tree().create_timer(900.0).timeout.connect(func(): get_tree().quit(1))
	set_process(false)
	hud.visible = false
	DirAccess.make_dir_recursive_absolute(shots_dir)
	var views := [
		["plaza", Vector3(-1.5, 0.0, 4.0), PI * 0.85, Vector3(-3.5, 2.0, 9.5), Vector3(3, 2.6, -12)],
		["houses", Vector3(2.0, 0.0, -4.5), PI * 0.8, Vector3(7, 2.0, 0.5), Vector3(-3, 3.2, -12)],
		["hero", Vector3(1.0, 0.0, 5.0), 0.3, Vector3(2.0, 1.55, 7.6), Vector3(0.9, 1.1, 5.0)],
		["street", Vector3(-6.0, 0.0, 0.0), 2.4, Vector3(-3.0, 1.7, 10.0), Vector3(-12, 2.5, -6)],
		["gate", Vector3(0.0, 0.0, 12.0), 0.0, Vector3(0.0, 4.0, -6.0), Vector3(0, 2.6, 19)],
		["portrait", Vector3(1.0, 0.0, 5.0), 0.25, Vector3(1.5, 1.55, 7.1), Vector3(1.0, 1.15, 5.0)],
		["face", Vector3(1.0, 0.0, 5.0), 0.0, Vector3(1.0, 1.66, 5.75), Vector3(1.0, 1.62, 5.0)],
	]
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--views="):
			only = a.get_slice("=", 1)
	if only != "":
		views = views.filter(func(v): return v[0] in only.split(","))
	await get_tree().process_frame
	var cam := Camera3D.new()
	cam.fov = 58.0
	cam.near = 0.08
	cam.far = 400.0
	add_child(cam)
	cam.make_current()
	rig.set_process(false)
	rig.set_physics_process(false)
	for v in views:
		hero.global_position = v[1]
		hero.velocity = Vector3.ZERO
		hero.model.rotation.y = v[2]
		cam.global_position = v[3]
		cam.look_at(v[4])
		for i in (12 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 60):
			hero.global_position = v[1]
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png(shots_dir.path_join(v[0] + ".png"))
		print("SHOT ", v[0])
	get_tree().quit()

extends Node3D
## 青川剑影 (Godot) — town slice: 青川镇 with the hero, lighting and controls.

var env: Environment
var sun: DirectionalLight3D
var town: Node3D
var hero: CharacterBody3D
var rig: Node3D
var hud: CanvasLayer
var touch: Control
var q_btn: Button
var shots_dir := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots_dir = a.substr(8)
		elif a.begins_with("--quality="):
			Q.level = int(a.substr(10))
	_environment()
	town = Node3D.new()
	town.set_script(load("res://scripts/town.gd"))
	town.name = "Town"
	add_child(town)
	town.build()
	hero = CharacterBody3D.new()
	hero.set_script(load("res://scripts/hero.gd"))
	hero.name = "Hero"
	hero.position = Vector3(0.5, 0.1, 9.0)
	add_child(hero)
	hero.model.rotation.y = PI
	rig = Node3D.new()
	rig.set_script(load("res://scripts/cam_rig.gd"))
	add_child(rig)
	rig.target = hero
	rig.yaw = 0.0
	rig.global_position = hero.global_position + Vector3(0, 1.45, 0)
	_hud()
	Q.changed.connect(_apply_quality)
	_apply_quality(Q.level)
	if shots_dir != "":
		_take_shots()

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
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 1.0
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.1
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

func _apply_quality(_l: int) -> void:
	Q.apply_viewport(get_viewport())
	Q.apply_env(env)
	Q.apply_sun(sun)
	var n := Q.lamp_shadows()
	for i in town.lamp_lights.size():
		town.lamp_lights[i].shadow_enabled = i < n
	if q_btn:
		q_btn.text = "画质·" + Q.NAMES[Q.level]

func _hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var title := Label.new()
	title.text = "青川镇"
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(0.98, 0.9, 0.72))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("shadow_offset_y", 3)
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title.position.y = 60
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(title)
	var tw := create_tween()
	title.modulate.a = 0.0
	tw.tween_property(title, "modulate:a", 1.0, 1.2)
	tw.tween_interval(2.5)
	tw.tween_property(title, "modulate:a", 0.0, 1.5)
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	bar.position = Vector2(-260, 14)
	bar.add_theme_constant_override("separation", 8)
	hud.add_child(bar)
	q_btn = _btn("画质", func(): Q.cycle())
	bar.add_child(q_btn)
	bar.add_child(_btn("全屏", _toggle_full))
	if not Q.is_mobile:
		var help := Label.new()
		help.text = "WASD 移动 · Shift 疾跑 · J/左键 出剑 · 空格 翻滚 · 右键拖动 转视角 · F2 画质"
		help.add_theme_font_size_override("font_size", 20)
		help.add_theme_color_override("font_color", Color(1, 0.95, 0.85, 0.75))
		help.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		help.position.y -= 40
		hud.add_child(help)
	touch = Control.new()
	touch.set_script(load("res://scripts/touch.gd"))
	hud.add_child(touch)
	touch.visible = DisplayServer.is_touchscreen_available()
	touch.look.connect(func(d): rig.look(d))
	touch.attack.connect(func(): hero._attack())
	touch.dodge.connect(func(): hero._dodge(Vector3(touch.move.x, 0, touch.move.y).rotated(Vector3.UP, rig.yaw)))

func _btn(t: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 26)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.05, 0.03, 0.55)
	sb.border_color = Color(0.9, 0.7, 0.35, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_color_override("font_color", Color(1, 0.92, 0.78))
	b.pressed.connect(cb)
	return b

func _toggle_full() -> void:
	var m := DisplayServer.window_get_mode()
	if m == DisplayServer.WINDOW_MODE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("quality"):
		Q.cycle()
	elif e.is_action_pressed("fullscreen") and e is InputEventKey and e.physical_keycode == KEY_F11:
		_toggle_full()

func _process(_dt: float) -> void:
	if hero and rig:
		hero.cam_yaw = rig.yaw
		hero.touch_move = touch.move if touch and touch.visible else Vector2.ZERO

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

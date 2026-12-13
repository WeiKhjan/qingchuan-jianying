extends Node
## Graphics quality: 0 = 流畅 (low), 1 = 均衡 (medium), 2 = 精美 (high).
## Phones start on 均衡, PCs on 精美. The choice is saved.

signal changed(level: int)

const NAMES := ["流畅", "均衡", "精美"]
const SAVE := "user://settings.cfg"

var level := 2
var is_mobile := false
var forward_plus := true

func _ready() -> void:
	is_mobile = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	forward_plus = RenderingServer.get_current_rendering_method() == "forward_plus"
	level = 1 if is_mobile else 2
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		level = int(cfg.get_value("gfx", "level", level))
	_setup_input()

func set_level(l: int) -> void:
	level = clampi(l, 0, 2)
	var cfg := ConfigFile.new()
	cfg.set_value("gfx", "level", level)
	cfg.save(SAVE)
	changed.emit(level)

func cycle() -> void:
	set_level((level + 1) % 3)

func apply_viewport(vp: Viewport) -> void:
	# Resolution scale keeps phones smooth.
	var scale := 1.0
	if is_mobile:
		scale = [0.6, 0.75, 0.9][level]
	else:
		scale = [0.7, 0.9, 1.0][level]
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	if forward_plus and level >= 1 and scale < 1.0:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	vp.scaling_3d_scale = scale
	vp.msaa_3d = Viewport.MSAA_2X if level >= 1 else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if level >= 1 else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.use_taa = forward_plus and level == 2 and not is_mobile
	vp.positional_shadow_atlas_size = [1024, 2048, 4096][level]
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096][level], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		[RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][level])

func apply_env(env: Environment) -> void:
	var hi := level == 2
	var mid := level >= 1
	env.sdfgi_enabled = forward_plus and hi and not is_mobile
	env.ssao_enabled = forward_plus and mid
	env.ssil_enabled = forward_plus and hi and not is_mobile
	env.ssr_enabled = false
	env.volumetric_fog_enabled = forward_plus and mid
	env.glow_enabled = true
	env.fog_enabled = true

func apply_sun(sun: DirectionalLight3D) -> void:
	sun.shadow_enabled = true
	sun.directional_shadow_mode = [DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
		DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][level]
	sun.directional_shadow_max_distance = [40.0, 60.0, 90.0][level]
	sun.shadow_blur = [0.5, 1.0, 1.4][level]

func lamp_shadows() -> int:
	# How many lantern lights may cast shadows.
	return [0, 2, 8][level]

func _setup_input() -> void:
	var keys := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"move_fwd": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
		"sprint": [KEY_SHIFT], "attack": [KEY_J], "dodge": [KEY_SPACE, KEY_K],
		"quality": [KEY_F2], "fullscreen": [KEY_F11, KEY_F],
	}
	for a in keys:
		if not InputMap.has_action(a):
			InputMap.add_action(a, 0.2)
		for k in keys[a]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(a, ev)
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", mb)
	var pads := {"attack": JOY_BUTTON_X, "dodge": JOY_BUTTON_B, "sprint": JOY_BUTTON_LEFT_SHOULDER}
	for a in pads:
		var jb := InputEventJoypadButton.new()
		jb.button_index = pads[a]
		InputMap.action_add_event(a, jb)

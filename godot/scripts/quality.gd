extends Node
## Graphics quality: 0 = 流畅 (low), 1 = 均衡 (medium), 2 = 精美 (high).
## Phones start on 流畅 or 均衡 and PCs on 精美; the choice is saved.
## If the frame rate stays low the level steps down by itself (once per level).
## (Autoload "Q".)

signal changed(level: int)

const NAMES := ["流畅", "均衡", "精美"]
const SAVE := "user://settings.cfg"

var level := 2
var is_mobile := false
var forward_plus := true
var auto_adjust := true
var ink := true          # 水墨描边 (ink outlines and colour grade, PC)
var fps := 60.0
var p95_ms := 0.0
var _pacing := PackedFloat32Array()
var _last_us := 0
var _profiling := false

func measure_frames(active: bool) -> void:
	_profiling = active
	_pacing.clear()
	_last_us = 0
	p95_ms = 0.0

var hold := false        # behind the 准备中 screen: its slow frames say nothing of the game
var tried := ""          # the build and device the quality was last tried on (warmup.gd)

var _acc := 0.0
var _frames := 0
var _slow := 0
var _grace := 6.0   # seconds to ignore after a start or a change (shader compiles, loading)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	is_mobile = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	if not is_mobile and OS.has_feature("web"):
		# An iPad's browser says it is a Mac: a touch screen on a "Mac" is a tablet.
		is_mobile = bool(JavaScriptBridge.eval("(navigator.maxTouchPoints || 0) > 1 && /Macintosh/.test(navigator.userAgent)", true))
	forward_plus = RenderingServer.get_current_rendering_method() == "forward_plus"
	level = 1 if is_mobile else 2
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		level = clampi(int(cfg.get_value("gfx", "level", level)), 0, 2)
		auto_adjust = bool(cfg.get_value("gfx", "auto", true))
		ink = bool(cfg.get_value("gfx", "ink", true))
		tried = str(cfg.get_value("gfx", "tried", ""))
	if is_mobile:
		Engine.max_fps = 60

func set_level(l: int, by_user := true) -> void:
	level = clampi(l, 0, 2)
	if by_user:
		# A level the player picked is theirs to keep: stop stepping down.
		auto_adjust = false
	_save()
	_grace = 6.0
	_slow = 0
	changed.emit(level)

func cycle() -> void:
	set_level((level + 1) % 3)

func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("gfx", "level", level)
	cfg.set_value("gfx", "auto", auto_adjust)
	cfg.set_value("gfx", "ink", ink)
	cfg.set_value("gfx", "tried", tried)
	cfg.save(SAVE)

func store() -> void:
	_save()

## A frame took this long with a small fight on: too long, and the level drops by one.
## True if it did, and is worth another look.
func judge(ms: float) -> bool:
	if not auto_adjust or level == 0 or ms < 27.0:
		return false
	set_level(level - 1, false)
	return level > 0

func _process(dt: float) -> void:
	if hold:
		_acc = 0.0
		_frames = 0
		_slow = 0
		_grace = 6.0
		return
	if _profiling:
		# Wall time includes shader stalls even when the simulation clamps dt.
		var now := Time.get_ticks_usec()
		if _last_us > 0:
			_pacing.append((now - _last_us) * 0.001)
		_last_us = now
	_acc += dt
	_frames += 1
	if _acc < 1.0:
		return
	if not _pacing.is_empty():
		_pacing.sort()
		p95_ms = _pacing[ceili(0.95 * _pacing.size()) - 1]
		_pacing.clear()
	fps = _frames / _acc
	_acc = 0.0
	_frames = 0
	if _grace > 0.0:
		_grace -= 1.0
		return
	if not auto_adjust or level == 0 or get_tree().paused:
		return
	# Three slow seconds in a row: drop one level.
	_slow = _slow + 1 if fps < (26.0 if is_mobile else 30.0) else 0
	if _slow >= 3:
		set_level(level - 1, false)

## How much scattered greenery to place (1.0 = all of it).
func density() -> float:
	if is_mobile:
		return [0.2, 0.35, 0.5][level]
	return [0.5, 0.8, 1.0][level]

## Extra roof and prop detail is only built at this level and above.
func fine_detail() -> bool:
	return level >= 1 and not (is_mobile and level < 2)

## Ink outlines are drawn on PCs (Forward+) from 均衡 up, when 水墨 is on.
func ink_lines() -> bool:
	return ink and forward_plus and not is_mobile and level >= 1 and OS.get_environment("QC_NO_INK") == ""

func set_ink(on: bool) -> void:
	ink = on
	_save()
	changed.emit(level)

func _fxaa_supported() -> bool:
	return RenderingServer.get_current_rendering_method() != "gl_compatibility"

func apply_viewport(vp: Viewport) -> void:
	# Resolution scale keeps phones smooth.
	var scale := 1.0
	if is_mobile:
		scale = [0.6, 0.7, 0.85][level]
	else:
		scale = [0.7, 0.9, 1.0][level]
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	if forward_plus and level >= 1 and scale < 1.0:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	vp.scaling_3d_scale = scale
	# Phones: one cheap anti-aliasing pass, not two.
	if is_mobile:
		vp.msaa_3d = Viewport.MSAA_2X if level == 2 else Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if level == 1 and _fxaa_supported() else Viewport.SCREEN_SPACE_AA_DISABLED
	else:
		vp.msaa_3d = Viewport.MSAA_2X if level >= 1 else Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if level >= 1 and _fxaa_supported() else Viewport.SCREEN_SPACE_AA_DISABLED
	if ink_lines():
		# The ink lines read the depth and normal buffers, which MSAA keeps from them;
		# the lines and SMAA smooth the edges instead.
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	vp.use_taa = false   # MSAA + FXAA already smooth the edges; a third pass only blurred the picture
	# Distant and small meshes switch to their lighter versions sooner on phones.
	vp.mesh_lod_threshold = ([6.0, 4.0, 2.0] if is_mobile else [3.0, 1.5, 1.0])[level]
	vp.positional_shadow_atlas_size = ([0, 1024, 2048] if is_mobile else [1024, 2048, 4096])[level]
	RenderingServer.directional_shadow_atlas_set_size(([1024, 2048, 2048] if is_mobile else [2048, 4096, 4096])[level], true)
	var soft := [RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_HIGH]
	if is_mobile:
		soft = [RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW]
	RenderingServer.directional_soft_shadow_filter_set_quality(soft[level])

func apply_env(env: Environment) -> void:
	var hi := level == 2
	var mid := level >= 1
	# SDFGI stays off: with its sky light it washed the town out on real graphics cards,
	# and without it the shaded sides of people and walls went nearly black.
	# PC 精美 gets a gentle screen-space bounce instead: sunlit ground and walls tint
	# what stands next to them, on top of the usual sky light.
	env.sdfgi_enabled = false
	env.ssao_enabled = forward_plus and mid and not is_mobile
	env.ssil_enabled = forward_plus and hi and not is_mobile and OS.get_environment("QC_NO_GI") == ""
	env.ssr_enabled = false
	env.volumetric_fog_enabled = forward_plus and mid and not is_mobile
	env.glow_enabled = mid or not is_mobile
	env.fog_enabled = true

func apply_sun(sun: DirectionalLight3D) -> void:
	sun.shadow_enabled = true
	if is_mobile:
		sun.directional_shadow_mode = [DirectionalLight3D.SHADOW_ORTHOGONAL,
			DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS][level]
		sun.directional_shadow_max_distance = [28.0, 40.0, 55.0][level]
		sun.shadow_blur = [0.5, 0.8, 1.0][level]
	else:
		sun.directional_shadow_mode = [DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
			DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][level]
		sun.directional_shadow_max_distance = [40.0, 60.0, 90.0][level]
		sun.shadow_blur = [0.5, 1.0, 1.4][level]

func lamp_shadows() -> int:
	# How many lantern lights may cast shadows.
	if is_mobile:
		return 0
	return [0, 2, 8][level]

## How many lantern lights are lit at all (the rest stay as glowing paper only).
func lamp_lights() -> int:
	if is_mobile:
		return [4, 8, 12][level]
	return [8, 99, 99][level]

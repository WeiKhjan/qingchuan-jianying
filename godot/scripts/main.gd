extends Node3D
## 青川剑影 (Godot): loads the area being played, the hero, the camera, the
## lighting and the HUD, and moves the hero between areas.

## Every place in the game. Add new areas here (and their scenery in wild_area.gd).
const AREAS := {
	"town": "res://scripts/town.gd",
	"bamboo": "res://scripts/wild_area.gd", "mountain": "res://scripts/wild_area.gd",
	"marsh": "res://scripts/wild_area.gd", "valley": "res://scripts/wild_area.gd",
	"dock": "res://scripts/wild_area.gd", "temple": "res://scripts/wild_area.gd",
	"firefly": "res://scripts/wild_area.gd", "cave": "res://scripts/wild_area.gd",
	"cliff": "res://scripts/wild_area.gd",
	"huashan": "res://scripts/wild_area.gd", "beggar": "res://scripts/wild_area.gd",
	"tang": "res://scripts/wild_area.gd", "kunlun": "res://scripts/wild_area.gd",
	"pvlane": "res://scripts/wild_area.gd",        # 门派争锋
}
## The look of the sky, sun and haze when an area does not say otherwise.
const MOOD := {"top": Color(0.26, 0.4, 0.64), "horizon": Color(0.93, 0.74, 0.55), "sun": Color(1.0, 0.8, 0.6), "sun_e": 2.6,
	"amb": 0.75, "fog": Color(0.74, 0.74, 0.72), "fog_d": 0.0032, "mode": "gong", "root": 293.7, "dark": false, "night": false}

var env: Environment
var ps: ProceduralSkyMaterial
var cloud_mat: ShaderMaterial
var _rose := 0                  # a level gained and not yet shown
var sun: DirectionalLight3D
var _mood_k := -1
var area: GameArea
var world: World
var hero: Actor
var rig: Node3D
var ui: CanvasLayer
var shots_dir := ""
var lessons_off := false
var moving := false
var warming := false       # 准备中 is up (warmup.gd)
var guide := Guide.new(self)      # 自动寻路: it outlives the maps it walks through
var had_save := false      # was there a saved game when the app started?
var ink: MeshInstance3D    # the ink-wash outline pass (PC)
var grade_lut: ImageTexture3D
var coop: Coop             # 同道共战: the room and the fight with friends


func _ready() -> void:
	# The HUD and menus keep working while the world is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().set_quit_on_go_back(false)
	# Let the mixer retire its playbacks before Godot tears down the window.
	get_tree().set_auto_accept_quit(false)
	var start := ""
	var skip_title := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots_dir = a.substr(8)
		elif a.begins_with("--quality="):
			Q.level = int(a.substr(10))
			Q.auto_adjust = false
		elif a == "--phone":
			# Use the phone presets on a PC, for review shots and testing.
			Q.is_mobile = true
		elif a == "--pad":
			# Gamepad hints, as a Steam Deck shows them, for review shots.
			Controls.pad = true
		elif a.begins_with("--area="):
			start = a.substr(7)
			skip_title = true
		elif a == "--play":
			skip_title = true
		elif a.begins_with("--run=") and OS.has_feature("editor"):
			# Development hook: run a test script inside the game.
			skip_title = true
			lessons_off = true
			add_child.call_deferred(load(a.substr(6)).new())
	var scene := get_tree().current_scene
	var testing: bool = scene != null and (str(scene.scene_file_path).begins_with("res://tests/") or str(scene.scene_file_path).begins_with("res://tools/"))
	var warm: Warmup = null
	if DisplayServer.get_name() != "headless" and not testing and shots_dir == "" and (not skip_title or "--warm" in OS.get_cmdline_user_args()):
		# 准备中 is on the screen before the long work of building the first place begins
		warming = true
		get_tree().root.set_disable_input(true)     # a key or a tap now would start the game under the screen
		warm = Warmup.new()
		add_child(warm)
		for i in 3:
			await get_tree().process_frame
	had_save = Game.has_save
	Game.at_title = not skip_title and shots_dir.is_empty()
	_environment()
	hero = Actor.new()
	hero.set_script(load("res://scripts/hero.gd"))
	hero.name = "Hero"
	hero.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(hero)
	rig = Node3D.new()
	rig.set_script(load("res://scripts/cam_rig.gd"))
	rig.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(rig)
	rig.target = hero
	coop = Coop.new()
	coop.name = "Coop"
	coop.main = self
	add_child(coop)
	ui = CanvasLayer.new()
	ui.set_script(load("res://scripts/ui.gd"))
	ui.main = self
	add_child(ui)
	ui.touch.hero = hero
	rig.controls = ui.touch
	ui.touch.look.connect(func(d): rig.look(d))
	ui.touch.zoom.connect(func(f): rig.zoom(f))
	ui.touch.attack.connect(_attack_or_talk)
	ui.touch.dodge.connect(func(): hero.press_dodge())
	ui.touch.skill.connect(func(i): hero.press_skill(i))
	ui.lessons_on = not lessons_off and shots_dir == "" and not testing
	hero.held_fn = func(i): return ui.touch.visible and ui.touch.pressed_btn.values().has("skill%d" % i)
	ui.touch.salve.connect(func(): hero.use_salve())
	ui.touch.focus_foe.connect(func(): world.toggle_focus())
	ui.touch.swap.connect(func():
		if Coop.pvp:
			coop.pv.start_recall()      # one weapon in a match: the button goes home instead
		else:
			hero.cycle_weapon())
	Q.changed.connect(_apply_quality)
	Game.rose.connect(func(lv: int): _rose = lv)
	get_viewport().size_changed.connect(_fit_screen)
	_fit_screen()
	_enter(start if start != "" else str(Game.state.get("area", "town")), str(Game.state.get("from", "")) if start == "" else "", false)
	if warm:
		await warm.run(self)
		warm.queue_free()
		warming = false
		get_tree().root.set_disable_input(false)
	if shots_dir != "":
		_take_shots()
	elif skip_title:
		begin(false)
	else:
		ui.show_title()

## Starts play from the title screen: a new story, or the saved one.
func begin(fresh: bool) -> void:
	Game.at_title = false
	if fresh:
		new_game()
	else:
		if float(Game.state["hp"]) <= 0.0:
			Game.heal_full()
		ui.banner(area.display_name, area.subtitle)
		if not Game.flag("intro"):
			ui.open_dialogue("intro")

func new_game() -> void:
	if not Game.new_game():
		ui.show_title()
		return
	had_save = true
	hero.revive()
	hero.cds = {}
	await go("town", "")
	ui.open_dialogue("intro")

## 再入江湖: the same road again, with what was learned on the last.
func new_game_plus() -> void:
	if not Game.new_game_plus():
		return
	hero.revive()
	hero.cds = {}
	await go("town", "")
	ui.open_dialogue("intro")
	Game.hailed.emit("再入江湖", "第 %d 次 · 武学装备如故，江湖更险" % (Game.ng() + 1))

## Walks the hero to another area (fade out, build, fade in).
func go(id: String, from: String) -> void:
	if moving:
		return
	moving = true
	if world:
		world.transit = true
	await ui.fade(1.0, 0.35)
	_enter(id, from, true)
	await _settle()
	await ui.fade(0.0, 0.45)
	moving = false

## Stays dark until the new place has been drawn once to every side, so that the stutter of
## seeing it for the first time falls behind the curtain and not on the first steps.
func _settle() -> void:
	await get_tree().process_frame
	if DisplayServer.get_name() == "headless" or Coop.on:
		return
	var until := Time.get_ticks_msec() + 2500
	await Warmup.look_round(rig, func(): await get_tree().process_frame)
	var calm := 0
	while calm < 2 and Time.get_ticks_msec() < until:
		var t := Time.get_ticks_msec()
		await get_tree().process_frame
		calm = calm + 1 if Time.get_ticks_msec() - t < 50 else 0

func _enter(id: String, from: String, announce: bool) -> void:
	hero.reset_art_windows()
	if from == "":
		guide.stop()                # not by road: a new start, the map, or back from a fall
	if not AREAS.has(id):
		id = "town"
	if world:
		world.loot.flush()
		world.queue_free()
		world = null
	if area:
		area.queue_free()
	area = GameArea.new()
	area.set_script(load(AREAS[id]))
	area.name = "Area"
	area.area_id = id
	area.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(area)
	area.build()
	if id in ["town","mountain","temple","huashan"]:
		preload("res://scripts/scenery.gd").swallows(area)
	if area.landmark == null:
		var ornament := preload("res://scripts/landmark.gd").new()
		ornament.build(area)
		area.landmark = ornament
	if id in Air.RAIN or id in ["kunlun", "bamboo", "temple"]:
		var weather := preload("res://scripts/weather.gd").new()
		area.add_child(weather)
		weather.start(hero, id)
	world = World.new()
	world.name = "World"
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	if not Coop.on:
		Saga.place(area, from)
	world.setup(area, hero)
	Game.world = world
	if Coop.on:
		# an arena: the area as it stands, with nobody else in it and no way out but leaving
		for n in area.npcs:
			if is_instance_valid(n):
				n.queue_free()
		area.npcs.clear()
	world.travel.connect(func(to): go(to, area.area_id))
	world.dialogue.connect(func(key): ui.open_dialogue(key))
	world.shook.connect(func(a): rig.shake(a))
	world.cinematic.connect(func(mid, sec, title, sub, col, close):
		if close:
			rig.cut(mid, sec)
		ui.cutin(title, sub, col, sec, close))
	world.entrance.connect(boss_entrance)
	world.deeper.connect(_apply_mood)
	world.hero_hurt.connect(ui.hurt_flash)
	world.dodged.connect(func():
		ui.dodge_flash()
		if Game.state.get("shake", true):
			rig.cam.fov -= 7.0)
	world.hero_died.connect(func():
		if not Coop.on:
			ui.show_dead())
	if not Coop.on:
		Game.state["area"] = id
		Game.state["from"] = from
		Game.set_flag("v_" + id, 1)
	hero.global_position = area.entry_point(from)
	hero.velocity = Vector3.ZERO
	hero.facing = area.entry_yaw(from)
	hero.model.rotation.y = hero.facing
	rig.yaw = hero.facing + PI
	rig.global_position = hero.global_position + Vector3(0, rig.lift(), 0)
	_apply_mood()
	_apply_quality(Q.level)
	Game.save_game()
	Stock.near(id, [] if Coop.on else area.exits.map(func(e): return str(e["to"])))
	if announce:
		ui.banner(area.display_name, area.subtitle)

## A boss comes on: the entrance made for him, with the screen to itself.
func boss_entrance(boss: Enemy) -> bool:
	if ui.end_ov.visible or ui.title_ov.visible or shots_dir != "":
		return false
	var film := BossIntro.play(boss, rig)
	if film == null:
		return false
	hero.touch_move = Vector2.ZERO
	ui.visible = false
	film.over.connect(func(): ui.visible = true)
	return true

## 同道共战 begins: everyone goes to the arena the host chose, healed and ready.
func coop_play(map_id: String) -> void:
	Game.at_title = false
	ui.title_ov.visible = false
	ui.dead_ov.visible = false
	if ui.menu.visible:
		ui.close_menu()
	if ui.dlg.visible:
		ui.close_dialogue()
	Game.coop_fresh()
	hero.revive()
	hero.cds = {}
	while moving:
		await get_tree().process_frame
	rig.begin("coop")
	rig.top = Coop.pvp
	await go(map_id, "")
	if Coop.on:
		coop.arena_ready()

## Leaving the friends: the save is read back, and play goes on where it was.
func coop_exit() -> void:
	rig.top = false
	rig.watch = null
	# the view chosen for 门派争锋 and the sect last played are the player's, not the match's: they outlive the room
	var view := {}
	for k in ["coopd", "pvd", "pvfree", "pvsect"]:
		if Game.state.has(k):
			view[k] = Game.state[k]
	if not Game.load_game():
		Game.state = Game.fresh()
		Game.recalc()
	var kept := false
	for k in view:
		if Game.state.get(k) != view[k]:
			Game.state[k] = view[k]
			kept = true
	if kept and Game.has_save:
		Game.save_game()
	Game.state_changed.emit()
	Game.look_changed.emit()
	Game.skills_changed.emit()
	if float(Game.state["hp"]) <= 0.0:
		Game.heal_full()
	hero.revive()
	hero.cds = {}
	rig.begin("story")
	while moving:
		await get_tree().process_frame
	await go(str(Game.state.get("area", "town")), str(Game.state.get("from", "")))
	if not had_save:
		ui.show_title()

## Back to the title screen from play. The story is saved first; a 同道共战
## room is left, which reads the saved story back.
func to_title() -> void:
	if Coop.on:
		coop.leave()
	elif coop:
		coop.close()
	guide.stop()
	if world:
		world.loot.flush()
	Game.save_game()
	had_save = Game.has_save
	if ui.dlg.visible:
		ui.close_dialogue()
	ui.show_title()

## After a defeat: fight on from where this area was entered, or rest in town.
func retry(to_town: bool) -> void:
	var st := Game.state
	if not to_town:
		st["silver"] = int(st["silver"]) - int(int(st["silver"]) * 0.1)
	Game.heal_full()
	if not to_town and world and not world.again.is_empty():
		await ui.fade(1.0, 0.12)
		hero.revive()
		world.rematch()
		await ui.fade(0.0, 0.2)
		return
	hero.revive()
	await go("town" if to_town else area.area_id, "" if to_town else str(st.get("from", "")))

var _daylight := true

func _flock_visibility() -> void:
	var birds := area.get_node_or_null("Swallows") as MeshInstance3D
	if birds:
		birds.visible = _daylight and Q.fine_detail()

func _apply_mood() -> void:
	var m: Dictionary = MOOD.duplicate()
	m.merge(area.mood, true)
	Air.mood(area.area_id, m)
	Saga.tint(m)
	var deep: Color = World.DEPTH_TINT[world.depth_i()] if world.in_cave() else Color.WHITE
	for k in ["top", "horizon", "sun", "fill", "fog"]:
		m[k] = (m[k] as Color) * deep
	_mood_k = _mood_key()
	var dark: bool = m["dark"]
	_daylight = not dark and not m["night"]
	_flock_visibility()
	ps.sky_top_color = m["top"]
	ps.sky_horizon_color = m["horizon"]
	ps.ground_horizon_color = (m["horizon"] as Color).darkened(0.25)
	sun.light_color = m["sun"]
	sun.light_energy = m["sun_e"]
	sun.rotation = Vector3(deg_to_rad(-52 if m["night"] else -27 + 13.0 * float(m.get("low", 0.0))), deg_to_rad(-38 - 30.0 * float(m.get("low", 0.0))), 0)
	env.ambient_light_energy = m["amb"]
	sun.shadow_opacity = 0.84 if dark or m["night"] else 0.78
	# Preserve the green midtones under the bamboo canopy and a cool sky in rain.
	if area.area_id in Air.RAIN:
		sun.shadow_opacity *= 0.52
		if not dark and not m["night"]:
			sun.light_color = sun.light_color.lerp(Color("dfe9ed"), 0.72)
			sun.light_energy *= 0.58
			# Keep the sky dome, river reflection and fog in the same light.
			m["top"] = ps.sky_top_color.lerp(Color("627587"), 0.68)
			m["horizon"] = ps.sky_horizon_color.lerp(Color("b0c6ca"), 0.64)
			ps.sky_top_color = m["top"]
			ps.sky_horizon_color = m["horizon"]
			ps.ground_horizon_color = ps.sky_horizon_color.darkened(0.25)
	# Preserve night lighting, but keep paper and canvas detail at midday.
	var daylight := 0.0 if dark or m["night"] else clampf(float(m["sun_e"]) / 2.6, 0.0, 1.0)
	env.tonemap_exposure = (1.0 - 0.06 * daylight) * float(m["exp"])
	if Q.forward_plus:
		# The PC renderer's air and contact shade swallow some of the light out on the grass;
		# in town its bounce already fills the shade.
		if area.area_id == "town":
			env.ambient_light_energy *= 0.6
		else:
			env.tonemap_exposure *= 1.0 + 0.28 * daylight
	env.adjustment_contrast = m["con"]
	env.adjustment_saturation = m["sat"]
	# The shade takes the colour of the open sky rather than the grey of the haze.
	env.ambient_light_color = m["fill"]
	env.ambient_light_sky_contribution = 0.35
	var lamp_power := 1.0 - 0.86 * daylight
	RenderingServer.global_shader_parameter_set("lantern_light", lamp_power)
	for lamp in area.lamp_lights:
		if not lamp.has_meta("full_energy"):
			lamp.set_meta("full_energy", lamp.light_energy)
		lamp.light_energy = float(lamp.get_meta("full_energy")) * lamp_power
		if world.in_cave():
			if not lamp.has_meta("full_colour"):
				lamp.set_meta("full_colour", lamp.light_color)
			lamp.light_color = (lamp.get_meta("full_colour") as Color) * deep
	var ink_far: Color = (m["top"] as Color).lerp(Color("163734"), 0.42).darkened(0.45 if m["night"] else 0.0)
	Air.tell(m, sun, ink_far)
	if area.mist:
		area.mist.set_shader_parameter("veil", (m["fog"] as Color).lerp(m["horizon"], 0.35))
	if area.ridges:
		var fog: Color = m["fog"]
		area.ridges.set_shader_parameter("haze", fog.lerp(m["horizon"], 0.24))
		area.ridges.set_shader_parameter("ink", ink_far)
	var glow := (m["sun"] as Color).lerp(m["horizon"], 0.45)
	var lit := clampf(0.16 + float(m["sun_e"]) * 0.33, 0.2, 1.0)
	Fx.air = Color(glow.r * lit, glow.g * lit, glow.b * lit)
	env.fog_light_color = m["fog"]
	# The ground the fight stands on is clear air; the haze starts beyond it.
	env.fog_density = m["veil"]
	env.fog_depth_begin = m["clear"]
	env.fog_depth_end = m["far"]
	env.volumetric_fog_albedo = (m["fog"] as Color).lightened(0.2)
	env.volumetric_fog_density = 0.0065 if not dark else 0.012
	cloud_mat.set_shader_parameter("lit", (m["horizon"] as Color).lightened(0.25) if not m["night"] else Color(0.2, 0.26, 0.38))
	cloud_mat.set_shader_parameter("shade", (m["top"] as Color).lerp(m["horizon"], 0.5))
	cloud_mat.set_shader_parameter("night", 1.0 if m["night"] else 0.0)
	cloud_mat.set_shader_parameter("cover", 0.0 if area.area_id == "cave" else 1.0)
	area.shine(0.2 if daylight > 0.0 else 0.62)
	Sfx.music(str(m["mode"]), float(m["root"]), str(area.area_id))

## A phone held upright gets larger text and buttons.
func _fit_screen() -> void:
	var win := Vector2(DisplayServer.window_get_size())
	get_window().content_scale_factor = 1.7 if win.y > win.x * 1.15 else 1.0

func _environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	ps = ProceduralSkyMaterial.new()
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
	env.ssao_intensity = 1.48
	env.ssao_power = 1.6
	env.ssil_radius = 3.0
	env.ssil_intensity = 0.45
	env.ssil_sharpness = 0.98
	env.fog_light_color = Color(0.74, 0.74, 0.72)
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_curve = 1.0
	env.fog_aerial_perspective = 0.55
	env.fog_sky_affect = 0.15
	env.volumetric_fog_density = 0.0065
	env.volumetric_fog_albedo = Color(1.0, 0.9, 0.8)
	env.volumetric_fog_anisotropy = 0.62
	env.volumetric_fog_length = 48.0
	env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.07
	env.adjustment_saturation = 1.025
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
	sun.shadow_normal_bias = 0.92
	add_child(sun)
	_clouds()
	_ink_pass()

## The ink-wash look: brush outlines and a painted colour grade over the whole picture.
## PC only (it reads the depth and normal buffers of the Forward+ renderer).
func _ink_pass() -> void:
	if not Q.forward_plus:
		return          # the shader reads a buffer only Forward+ has; even loading it fails elsewhere
	var qm := QuadMesh.new()
	qm.size = Vector2(1, 1)
	ink = MeshInstance3D.new()
	ink.name = "InkPass"
	ink.mesh = qm
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/ink_post.gdshader")
	m.render_priority = Material.RENDER_PRIORITY_MAX
	ink.material_override = m
	ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink.extra_cull_margin = 16384.0
	ink.custom_aabb = AABB(Vector3(-8000, -8000, -8000), Vector3(16000, 16000, 16000))
	add_child(ink)
	_ink_visible()

func _ink_visible() -> void:
	if ink:
		ink.visible = Q.ink_lines()
	# The painted colour grade works everywhere (it is one lookup in the tonemap pass).
	var grade := Q.ink and OS.get_environment("QC_NO_INK") == ""
	if grade and grade_lut == null:
		grade_lut = _grade_lut()
	env.adjustment_color_correction = grade_lut if grade else null

## A 3D lookup table for the ink-wash grade: the darks lose a little colour and lean
## cool like ink, the lights lean toward warm paper, the middle keeps its colour.
func _grade_lut() -> ImageTexture3D:
	const N := 17
	var paper := Vector3(1.0, 0.955, 0.87)
	var shade := Vector3(0.86, 0.92, 1.0)
	var imgs: Array[Image] = []
	for b in N:
		var img := Image.create(N, N, false, Image.FORMAT_RGB8)
		for g in N:
			for r in N:
				var c := Vector3(r, g, b) / float(N - 1)
				var l := c.dot(Vector3(0.299, 0.587, 0.114))
				var sat := lerpf(0.8, 1.0, smoothstep(0.04, 0.45, l)) - 0.08 * smoothstep(0.7, 1.0, l)
				var o := Vector3(l, l, l).lerp(c, sat)
				o = o.lerp(o * paper, smoothstep(0.35, 1.0, l) * 0.4)
				o = o.lerp(o * shade, (1.0 - smoothstep(0.0, 0.4, l)) * 0.6)
				# A soft toe: the deepest darks lift a touch, like ink on paper.
				o = o * 0.97 + Vector3(0.022, 0.02, 0.018)
				img.set_pixel(r, g, Color(clampf(o.x, 0, 1), clampf(o.y, 0, 1), clampf(o.z, 0, 1)))
		imgs.append(img)
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGB8, N, N, N, false, imgs)
	return t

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
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/sky_dome.gdshader")
	m.render_priority = -20         # behind mist, beams and every effect
	m.set_shader_parameter("noise_tex", tex)
	cloud_mat = m
	var dome := SphereMesh.new()
	dome.radius = 330.0
	dome.height = 330.0
	dome.is_hemisphere = true
	dome.radial_segments = 32
	dome.rings = 10
	var mi := MeshInstance3D.new()
	mi.name = "Clouds"
	mi.mesh = dome
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 2000.0
	add_child(mi)

func _apply_quality(_l: int) -> void:
	area.apply_detail()
	_ink_visible()
	Q.apply_viewport(get_viewport())
	Q.apply_env(env)
	Q.apply_sun(sun)
	# Reset on every area and quality change. Cheap wet materials stay on phones.
	var rain := (2 if Q.fine_detail() else 1) if area.area_id in Air.RAIN else 0
	RenderingServer.global_shader_parameter_set("air_rain", rain)
	if area.turf:
		area.turf.sow()
	_flock_visibility()
	var runoff := area.get_node_or_null("Runoff") as CPUParticles3D
	if runoff:
		runoff.emitting = Q.fine_detail()
	var incense := area.get_node_or_null("Incense") as MeshInstance3D
	if incense:
		incense.visible = Q.level > 0
	for a in area.airs:
		a.visible = Q.level > 0
	var shadows := Q.lamp_shadows()
	var lit := Q.lamp_lights()
	for i in area.lamp_lights.size():
		area.lamp_lights[i].visible = i < lit
		area.lamp_lights[i].shadow_enabled = i < shadows

func toggle_full() -> void:
	var m := DisplayServer.window_get_mode()
	if m == DisplayServer.WINDOW_MODE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _talk() -> bool:
	var n: Npc = world.talk_target if world else null
	if n == null or not is_instance_valid(n) or not world.fight.is_empty() or ui.blocking() or hero.dead or hero.busy():
		return false
	ui.speaker = n
	n.face_to(hero)
	var d := n.global_position - hero.global_position
	hero.facing = atan2(d.x, d.z)
	ui.open_dialogue(n.dlg)
	return true

func _attack_or_talk() -> void:
	if world.focused() or not _talk():
		hero.press_attack()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("quality"):
		Q.cycle()
	elif e.is_action_pressed("fullscreen"):
		toggle_full()
	elif e.is_action_pressed("guide") and not ui.blocking() and not moving:
		ui.guide_tap()
	elif e.is_action_pressed("focus_foe") and not ui.blocking() and not moving:
		world.toggle_focus()
	elif e.is_action_pressed("interact"):
		_talk()

func _notification(what: int) -> void:
	# Android back button: close what is open, or open the menu.
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Sfx.quit_game()
	elif warming:
		pass
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and ui:
		ui.back()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and Q.is_mobile and ui and not ui.blocking():
		ui.open_menu("q")

## the sky follows the hour: one small step every forty seconds or so, and at sunset
func _mood_key() -> int:
	return 99 if Saga.dusk() else int(Saga.phase() * 40.0)

## A level gained behind a menu or a talk is shown once the hero can be seen again.
func _show_rise() -> void:
	var lv := _rose
	_rose = 0
	LevelFx.play(hero, lv)
	world.shake(0.3)

## 自动寻路, settled before the hero takes his step
func _physics_process(dt: float) -> void:
	if hero == null or world == null:
		return
	if moving:
		hero.led = Vector3.ZERO
		return
	if guide.on and not world.frozen() and hero.controls_on and not get_tree().paused:
		guide.tick(dt)
	hero.led = guide.dir if guide.on else Vector3.ZERO
	if hero.led != Vector3.ZERO and rig.hands <= 0.0 and not rig.high():
		# the view comes round behind him, unless the player has just turned it
		rig.yaw = lerp_angle(rig.yaw, atan2(-hero.led.x, -hero.led.z), 1.0 - exp(-1.8 * dt))

func _process(_dt: float) -> void:
	if hero == null or rig == null or ui == null or world == null:
		return
	Stock.tick(moving or warming or not world.enemies.is_empty() and world.alive() > 0)
	if not moving and _mood_key() != _mood_k:
		_apply_mood()
	var block: bool = ui.blocking()
	if _rose > 0 and not block and not moving and not hero.dead and world.film == null:
		_show_rise()
	world.busy = block and not Coop.on      # with friends the fight goes on behind a menu
	hero.controls_on = not block and not moving and world.film == null
	hero.cam_yaw = rig.yaw
	# Keyboard-and-mouse play hides the pointer while fighting and frees it for menus and talk.
	if shots_dir == "":
		var cap: bool = Controls.mouse_mode() and not block and not ui.touch.visible and not moving
		var want := Input.MOUSE_MODE_CAPTURED if cap else Input.MOUSE_MODE_VISIBLE
		if Input.mouse_mode != want:
			Input.mouse_mode = want
	hero.touch_move = ui.touch.move if ui.touch.visible and not block and world.film == null else Vector2.ZERO

# ---------------------------------------------------------------- screenshots for review
## Record live input at one physics tick per rendered frame, even on a slow
## software renderer. Damage must coincide with the combo's contact event.
func _capture_strike() -> bool:
	var target := world.spawn_enemy("bandit", hero.global_position + hero.fwd()*2.05, {"hp_mul":3.0})
	target.born = 0.0
	target.cd = 4.0
	var hp := target.hp
	var previous := Engine.max_physics_steps_per_frame
	Engine.max_physics_steps_per_frame = 1
	var phase := 0
	var names := ["ui_windup", "ui_contact", "ui_recovery"]
	var move: Dictionary = hero._combo()[0]
	hero.press_attack()
	for tick in 90:
		await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		if hero.atk != 0:
			if phase > 0:
				break
			continue
		if (hero.ahit == 1) != (target.hp < hp):
			break
		var capture := false
		match phase:
			0: capture = hero.ahit == 0 and hero.at >= move.h * 0.65
			1: capture = hero.ahit == 1 and hero.at >= move.h
			2: capture = hero.ahit == 1 and hero.at >= lerpf(move.h, move.d, 0.6)
		if not capture:
			continue
		var file: String = names[phase]
		if get_viewport().get_texture().get_image().save_png(shots_dir.path_join(file+".png")) != OK:
			break
		print("SHOT ", file, " clip=",hero.cur_anim," at=",hero.at," hp=",target.hp)
		phase += 1
		if phase == names.size():
			break
	Engine.max_physics_steps_per_frame = previous
	world.enemies.erase(target)
	target.queue_free()
	return phase == names.size()

func _take_shots() -> void:
	get_tree().create_timer(1400.0).timeout.connect(func(): get_tree().quit(1))
	set_process(false)
	ui.visible = false
	DirAccess.make_dir_recursive_absolute(shots_dir)
	var views := [
		["plaza", Vector3(-1.5, 0.0, 4.0), PI * 0.85, Vector3(-3.5, 2.0, 9.5), Vector3(3, 2.6, -12)],
		["houses", Vector3(2.0, 0.0, -4.5), PI * 0.8, Vector3(7, 2.0, 0.5), Vector3(-3, 3.2, -12)],
		["hero", Vector3(1.0, 0.0, 5.0), 0.3, Vector3(2.0, 1.55, 7.6), Vector3(0.9, 1.1, 5.0)],
		["street", Vector3(-6.0, 0.0, 0.0), 2.4, Vector3(-3.0, 1.7, 10.0), Vector3(-12, 2.5, -6)],
		["gate", Vector3(0.0, 0.0, 12.0), 0.0, Vector3(0.0, 4.0, -6.0), Vector3(0, 2.6, 19)],
		["portrait", Vector3(1.0, 0.0, 5.0), 0.25, Vector3(2.15, 1.34, 6.82), Vector3(1.0, 1.14, 5.0)],
		["face", Vector3(1.0, 0.0, 5.0), 0.0, Vector3(1.25, 1.34, 5.63), Vector3(1.0, 1.57, 5.0)],
		["market", Vector3(-4.4, 0.0, -4.5), PI, Vector3(-5.1,1.55,-3.2), Vector3(-6.4,1.3,-7.6)],
		["folk", Vector3(-4.0, 0.0, 9.5), PI, Vector3(-5.2, 1.6, 9.6), Vector3(-8.0, 1.0, 3.6)],
	]
	var wild := {
		"bamboo": [["camp", Vector3(10, 0, -6), 2.2, Vector3(-0.3, 3.15, 1.3), Vector3(18, 3.95, -10)], ["road", Vector3(-20, 0, 1), 1.6, Vector3(-25, 2.2, 3), Vector3(-8, 2.5, 0)]],
		"mountain": [["gate", Vector3(0, 0, 2), PI, Vector3(2, 2.4, 8), Vector3(0, 2.5, -12)]],
		"marsh": [["altar", Vector3(-12, 0, -4), -2.6, Vector3(-8, 2.5, 2), Vector3(-16, 1.5, -14)]],
		"valley": [["stele", Vector3(0, 0, 2), 0.0, Vector3(2, 2, -4), Vector3(0, 4, 15)]],
		"dock": [["river", Vector3(0, 0, 0), PI, Vector3(5, 3.5, 10), Vector3(-4, 1, -16)]],
		"temple": [["court", Vector3(-6, 0, 0), 2.0, Vector3(-10, 2.6, 6), Vector3(4, 2.5, -12)]],
		"firefly": [["pond", Vector3(2, 0, 0), -2.0, Vector3(8, 2.4, 4), Vector3(-8, 1.5, -9)], ["emei", Vector3(-4, 0, 0), PI, Vector3(-6.5, 1.7, -2.2), Vector3(-8.5, 1.1, -8.0)]],
	}
	if wild.has(area.area_id):
		views = wild[area.area_id]
	# Every map: the way in as the player finds it, and its landmark (drawn only when --views names them).
	var into := Vector3(sin(area.spawn_yaw), 0, cos(area.spawn_yaw))
	views.append(["entry", area.spawn, area.spawn_yaw, area.spawn - into * 5.5 + Vector3.UP * 2.6, area.spawn + into * 8.0 + Vector3.UP * 1.8])
	var crest: Node3D = area.get_node_or_null("Landmark")
	if crest and crest.is_inside_tree():
		var at := crest.global_position
		var from := (Vector3(area.spawn.x, 0, area.spawn.z) - Vector3(at.x, 0, at.z)).normalized()
		var stand := Vector3(at.x, 0, at.z) + from * 9.0
		views.append(["crest", stand, atan2(-from.x, -from.z), stand + from * 5.0 + Vector3.UP * 2.4, at + Vector3.UP * 1.2])
	# Views of the screen as the player sees it (HUD, a conversation, the menu).
	views.append(["ui_hud", hero.global_position, hero.facing, Vector3.ZERO, Vector3.ZERO])
	views.append(["ui_title", hero.global_position, hero.facing, Vector3.ZERO, Vector3.ZERO])
	views.append(["ui_dlg", hero.global_position, hero.facing, Vector3.ZERO, Vector3.ZERO])
	views.append(["ui_menu", hero.global_position, hero.facing, Vector3.ZERO, Vector3.ZERO])
	for extra in ["ui_gear", "ui_char", "ui_quest", "ui_strike", "ui_fight", "ui_fx", "ui_sk"]:
		views.append([extra, hero.global_position, hero.facing, Vector3.ZERO, Vector3.ZERO])
	views.append(["ui_map", hero.global_position, hero.facing, Vector3.ZERO, Vector3.ZERO])
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--views="):
			only = a.get_slice("=", 1)
	if "quay" in only.split(",") and area.area_id == "dock":
		views.append(["quay", Vector3(-1.7, 0, -12.9), PI, Vector3(2.4, 2.1, -10.2), Vector3(-5.5, 1.95, -21)])
	if "ui_zhao" in only.split(",") and area.area_id == "bamboo":
		views.append(["ui_zhao", Vector3(14.7, 0.05, -8.02), atan2(10.0, -6.0), Vector3.ZERO, Vector3.ZERO])
	if "ui_options" in only.split(","):
		views.append(["ui_options", hero.global_position, hero.facing, Vector3.ZERO, Vector3.ZERO])
	if "ui_sect" in only.split(","):
		views.append(["ui_sect", hero.global_position, hero.facing, Vector3.ZERO, Vector3.ZERO])
	if "ui_reward" in only.split(","):
		views.append(["ui_reward", hero.global_position, hero.facing, Vector3.ZERO, Vector3.ZERO])
	if "ui_duel" in only.split(","):
		views.append(["ui_duel", hero.global_position, hero.facing, Vector3.ZERO, Vector3.ZERO])
	if only != "":
		views = views.filter(func(v): return v[0] in only.split(","))
	else:
		views = views.filter(func(v): return v[0] not in ["entry", "crest"])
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
		if String(v[0]).begins_with("ui_"):
			if not ui.visible:
				hero.global_position = v[1]
				hero.facing = v[2]
				hero.model.rotation.y = hero.facing
			ui.visible = true
			ui.touch.visible = Q.is_mobile
			ui.layout()
			rig.cam.make_current()
			rig.set_process(true)
			Game.state["sk"] = ["dash", "arc", "palm", "bell"]
			Game.state["known"] = Game.state["sk"].duplicate()
			ui.title_ov.visible = false
			if ui.menu.visible:
				ui.close_menu()
			if ui.map_ov.visible:
				ui.close_map()
			if ui.dlg.visible:
				ui.close_dialogue()
			if v[0] in ["ui_strike", "ui_fight"]:
				hero.global_position = v[1]
				hero.velocity = Vector3.ZERO
				hero.facing = v[2]
				hero.model.rotation.y = hero.facing
				rig.yaw = hero.facing + PI
				rig.global_position = hero.global_position + Vector3.UP * rig.lift()
			match v[0]:
				"ui_title": ui.show_title()
				"ui_zhao":
					# Capture the teaching attack independently of random elite patrols.
					world._spawns.clear()
					world.kill_quiet("!none")
					hero.global_position = v[1]
					hero.facing = v[2]
					rig.global_position = hero.global_position + Vector3.UP * 1.45
					rig.yaw = hero.facing + PI
					rig.rotation.y = rig.yaw
					world.start_fight({"ks": ["zhao"], "x": 18, "z": -10})
					var boss: Enemy = world.fight["boss"]
					boss.born = 0.0
					boss._wind(boss.d["atks"][1], boss.rotation.y, hero.global_position)
					world.toggle_focus()
				"ui_duel":
					world.kill_quiet("!none")
					var at: Vector3 = hero.global_position
					var foe := world.spawn_enemy("bandit", at + hero.fwd() * 3.3, {})
					var other := world.spawn_enemy("brute", at + hero.fwd() * 2.6 + Vector3.RIGHT * 3.1, {})
					foe.born = 0.0
					other.born = 0.0
					foe._wind({"ty": "arc", "r": 3.5, "a": 120, "w": 1.0}, foe.rotation.y, at)
					other._wind({"ty": "slam", "r": 2.3, "w": 1.0}, other.rotation.y, at)
					foe.t = 0.46
					other.t = 0.58
					world.toggle_focus()
				"ui_fight":
					world.start_fight({"ks": ["zhao", "bandit"], "at": 1})
					world.spawn_enemy("brute", hero.global_position + hero.fwd() * 3.0 + Vector3(1.5, 0, 0), {"elite": true})
					for e in world.enemies:
						e.cd = 0.0
				"ui_dlg":
					# Visit Lei before combat so hit markers and dying actors cannot linger.
					for npc in area.npcs:
						if npc.npc_id == "lei":
							hero.global_position = npc.global_position + Vector3.FORWARD * 2.3
							hero.facing = 0.0
							hero.model.rotation.y = 0.0
							rig.yaw = PI
							rig.global_position = hero.global_position + Vector3.UP * rig.lift()
							break
					ui.open_dialogue("lei")
				"ui_menu":
					ui.close_dialogue()
					ui.open_menu("s")
				"ui_gear":
					for id in ["w1", "w6", "h2", "b1", "a2"]:
						if not (id in Game.state["inv"]):
							Game.state["inv"].append(id)
					ui.open_menu("e")
				"ui_char":
					ui.open_menu("c")
				"ui_quest":
					ui.open_menu("q")
				"ui_reward":
					# 同道共战: the choice after a wave (shown without a room).
					coop.wave = 4
					coop.offer = Coop.options(4)
					Coop.on = true
					coop.offered.emit()
					Coop.on = false
				"ui_sect":
					coop.choosing_sect = true
					Coop.on = true
					coop.offered.emit()
					Coop.on = false
				"ui_options":
					ui._show_keys = true
					ui.open_menu("o")
				"ui_map":
					ui.close_menu()
					ui.open_map()
			var settle := 45 if v[0] == "ui_fight" else 20
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--frames="):
					settle = int(a.substr(9))   # let lighting that builds up over time settle
			for i in settle:
				ui.dlg_t = 1e6
				Game.state["hp"] = Game.state["mhp"]
				await get_tree().process_frame
			if v[0] == "ui_strike":
				# A fixed three-quarter view keeps the target clear of the hero's silhouette.
				var forward: Vector3 = hero.fwd()
				var center := hero.global_position + Vector3.UP * 1.1 + forward * 1.3
				cam.look_at_from_position(center + forward.cross(Vector3.UP)*3.1 - forward*1.45 + Vector3.UP*0.6, center)
				cam.make_current()
				if not await _capture_strike():
					push_error("Missing live attack phase or damage event")
					get_tree().quit(1)
					return
				continue
			if String(v[0]).begins_with("ui_sk"):
				# One art's signature effect, part-way through. --art=ID --lv=N choose which.
				world.kill_quiet("!none")
				var art := "palm"
				var lv := 10
				for a in OS.get_cmdline_user_args():
					if a.begins_with("--art="):
						art = a.substr(6)
					if a.begins_with("--lv="):
						lv = int(a.substr(5))
				for i in 4:
					await get_tree().process_frame
				Engine.time_scale = 0.05
				SkillFx.cast(world, hero, art, lv, hero.facing, 0.8)
				var el2 := 0.0
				while el2 < 0.45:
					await get_tree().process_frame
					el2 += get_process_delta_time()
			if v[0] == "ui_fx":
				# Isolated effects reference. Use ui_strike for actual contact timing
				# (slowed right down, because the test renderer is far below real time).
				world.kill_quiet("!none")
				var e: Enemy = world.spawn_enemy("bandit", hero.global_position + hero.fwd() * 2.0, {})
				for i in 6:
					await get_tree().process_frame
				Engine.time_scale = 0.05
				hero._strike_fx({"fx": "slash", "r": 2.6, "ang": 130, "hv": true})
				world.hit(e, 30.0, 4.0, hero.fwd(), true, {"sk": "sword"})
				var el := 0.0
				while el < 0.07:
					await get_tree().process_frame
					el += get_process_delta_time()
			get_viewport().get_texture().get_image().save_png(shots_dir.path_join(v[0] + ".png"))
			Engine.time_scale = 1.0
			print("SHOT ", v[0])
			continue
		hero.global_position = v[1]
		hero.velocity = Vector3.ZERO
		hero.facing = v[2]
		hero.model.rotation.y = v[2]
		cam.global_position = v[3]
		cam.look_at(v[4])
		var settle := 12 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 60
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--frames="):
				settle = maxi(2, int(a.substr(9)))
		for i in settle:
			hero.global_position = v[1]
			await get_tree().process_frame
		if v[0] == "face":
			var head: Transform3D = hero.skel.get_bone_global_pose(hero.skel.find_bone("Head"))
			var eyes: Vector3 = hero.skel.global_transform * (head.origin + Vector3.UP * 0.095)
			cam.look_at_from_position(eyes + Vector3(0.20, -0.18, 0.58), eyes)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(shots_dir.path_join(v[0] + ".png"))
		print("SHOT ", v[0])
	await Sfx.finish_review()
	get_tree().quit()

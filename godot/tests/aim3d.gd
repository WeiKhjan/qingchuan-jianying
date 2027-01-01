extends Node3D
## Run the same attacks in a clear lane and behind a wall above the town.
const ORIGIN := Vector3(0, 25, 0)
const STEP := 1.0 / 60
var checks := 0
var failures := 0
var h
var w: World
var foe: Enemy
var held := false

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func prepare(k: String, hold := false) -> void:
	w._stop_t = 0.0
	w._slow_t = 0.0
	w.busy = false
	w.transit = false
	h.revive()
	h.controls_on = true
	h.cds.clear()
	h.global_position = ORIGIN
	h.facing = PI
	h.touch_move = Vector2.ZERO
	foe.global_position = ORIGIN + Vector3.FORWARD * 4.0
	foe.hp = foe.max_hp
	foe.hook.clear()
	foe.kvel = Vector3.ZERO
	Game.state.sk = [k]
	Game.state.qi = 999.0
	held = hold
	h._use_skill(0)

func check_cover(blocked: bool) -> void:
	var lane := "covered" if blocked else "open"
	prepare("chunyang", true)
	h._physics_process(STEP)
	check(h.guide.visible, lane + " beam guide visible")
	check(is_equal_approx(h.guide.reach, 1.85 if blocked else 11.4), lane + " beam guide length")
	held = false
	h._physics_process(STEP)
	h._cast_tick(h.cast.d * 0.6, Vector3.ZERO)
	check((foe.hp == foe.max_hp) == blocked, lane + " beam damage")
	prepare("binghe", true)
	h._physics_process(STEP)
	check((h.guide.reach == 0.0) == blocked, lane + " ice preview")
	held = false
	h._physics_process(STEP)
	var before := w._delays.size()
	h._cast_tick(h.cast.d * 0.55, Vector3.ZERO)
	check(w._delays.size() - before == (0 if blocked else 5), lane + " ice eruptions")
	w._delays.clear()
	prepare("palm")
	var original := foe.global_position
	h._cast_tick(h.cast.d * 0.24, Vector3.ZERO)
	check((original == foe.global_position) == blocked, lane + " palm pull")
	h._cast_tick(h.cast.d * 0.5, Vector3.ZERO)
	check((foe.hp == foe.max_hp) == blocked, lane + " palm impact")
	prepare("xiegou")
	h._cast_tick(h.cast.d * 0.32, Vector3.ZERO)
	check(foe.hook.is_empty() == blocked, lane + " chain latch")
	check((Arts.btn(h, "xiegou").window > 0.0) != blocked, lane + " chain follow-up prompt")
	h._cast_tick(h.cast.d * 0.32, Vector3.ZERO)
	check((foe.hp == foe.max_hp) == blocked, lane + " chain impact")
	prepare("qingying")
	check(h.cast.tg.is_empty() == blocked, lane + " rush targeting")
	h._cast_tick(0.07, Vector3.ZERO)
	check((foe.hp == foe.max_hp) == blocked, lane + " rush damage")
	check((h.global_position.z > -1.85) == blocked, lane + " rush sweep")

func check_inputs(ui) -> void:
	check(Controls.bind_key("skill_1", KEY_Z), "rebind slot")
	check(Controls.bind_key("salve", KEY_X), "rebind salve")
	check(Controls.bind_key("swap_weapon", KEY_C), "rebind weapon")
	check(Controls.bind_key("attack", KEY_V), "rebind attack")
	for language in ["zh", "en"]:
		Lang.set_lang(language, false)
		for layout in ["kb", "mouse"]:
			Game.state.ctl = layout
			check(ui._slot_keys()[0] == "Z", "rebound lesson key")
			check("X" in ui._tip_text("salve") and "C" in ui._tip_text("weapon"), "rebound salve and weapon")
			for tip in ["move", "guide", "salve", "weapon", "fight", "skill"]:
				var text: String = ui._tip_text(tip)
				check(not text.is_empty() and "%s" not in text, "%s %s %s" % [language, layout, tip])
			if layout == "kb":
				check("V" in ui._tip_text("fight") and "Z" in ui._tip_text("skill"), "rebound attack and art tips")
	Controls.reset_keys()
	check(Controls.skill_keys()[0] == "1", "default mouse number keys")
	Game.state.ctl = "kb"
	check(Controls.skill_keys()[0] == "U", "default keyboard slot keys")

func _ready() -> void:
	Arts.any_weapon = true      # the arts themselves are on trial here
	if OS.get_environment("QC_DISPOSABLE_TEST") != "1" or FileAccess.file_exists(Game.SAVE):
		push_error("Run with check_3d.sh in a fresh profile")
		get_tree().quit(1)
		return
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.ui.title_ov.hide()
	main.set_process(false)
	Game.at_title = false
	w = main.world
	w.set_process(false)
	w.set_physics_process(false)
	h = main.hero
	h.set_physics_process(false)
	h.held_fn = func(_i): return held
	foe = w.spawn_enemy("bandit", ORIGIN)
	foe.set_physics_process(false)
	foe.max_hp = 99999
	Game.state.mqi = 999
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(Arts.charge_power(0.18) == 1.0 and Arts.charge_power(1.5) == 2.0, "tap and full power")
	check(Arts.ice_count(10, 2.0) == 11 and Arts.ice_radius(10) == 2.6, "master ice")
	for k in Arts.CHARGE:
		prepare(k, true)
		h.charge.t = 0.6
		h._physics_process(STEP)
		check(h.guide.visible and h.guide.surface.get_surface_count() == 1, k + " preview mesh")
		check(is_equal_approx(Arts.btn(h, k).ring, Arts.charge_power(h.charge.t) - 1.0), k + " preview power")
		held = false
		h._physics_process(STEP)
		check(not h.guide.visible and h.cast.k == k, k + " release removes guide")
	prepare("chunyang", true)
	h.touch_move = Vector2.RIGHT
	h.cam_yaw = 0
	for frame in 20:
		h._physics_process(STEP)
	var aim: float = h.guide.rotation.y
	held = false
	h._physics_process(STEP)
	check(absf(angle_difference(aim, PI)) > 1.0 and absf(angle_difference(aim, h.cast.f0)) < 0.001, "manual aim wins over nearby auto target")
	for cause in ["dodge", "menu", "knockdown", "slot", "travel", "death"]:
		prepare("lie", true)
		h._physics_process(STEP)
		match cause:
			"dodge": h.press_dodge()
			"menu": w.busy = true
			"knockdown": h.down = 0.7
			"slot": Game.state.sk = ["chun"]
			"travel": w.transit = true
			"death": h.dead = true
		h._physics_process(STEP)
		check(h.charge.is_empty() and not h.guide.visible and h.cast.is_empty() and h.cds.is_empty(), cause + " cancels safely")
	prepare("dash")
	h.dashing.clear()
	check(Arts.btn(h, "dash").window == 0.0, "no return prompt before moving")
	h.global_position += h.fwd() * 3.0
	w.now += 1.1
	check(is_equal_approx(Arts.btn(h, "dash").window, 0.5), "half of return window remains")
	w.now += 1.2
	check(Arts.btn(h, "dash").window == 0.0, "expired return window")
	prepare("hanfeng")
	check(Arts.cost(h, "hanfeng") == 0.5 * Game.sk_q("hanfeng"), "reduced cost for a repeat sweep")
	prepare("xiegou")
	h._cast_tick(h.cast.d * 0.32, Vector3.ZERO)
	check(not foe.hook.is_empty(), "hook suspends enemy movement")
	h.rcd = 0.0
	h.press_dodge()
	h._physics_process(STEP)
	check(foe.hook.is_empty() and h.cast.is_empty(), "interrupting the hook lets the enemy move again")
	prepare("lie", true)
	h.charge.t = Arts.CHARGE_T + 0.59
	h._physics_process(STEP)
	check(h.charge.is_empty() and h.cast.pw == 2.0 and not h.guide.visible, "timeout releases at full power")
	check_cover(false)
	# With the foe out of sight the aim would rightly turn to the practice post down in the town.
	for post in get_tree().get_nodes_in_group("dummies"):
		post.free()
	Kit.solid(w, ORIGIN + Vector3(0, 1.5, -2), Vector3(8, 3, 0.3))
	await get_tree().physics_frame
	await get_tree().physics_frame
	check_cover(true)
	check_inputs(main.ui)
	await Sfx.finish_review()
	print("AIM DONE: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)

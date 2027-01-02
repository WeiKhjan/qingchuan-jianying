extends Node3D
## Isolate the real valley trigger and then exercise attack geometry above the map.
const ORIGIN := Vector3(0, 25, 0)
const NOVA := {"ty": "nova", "r": 3.0, "w": 0.9, "rec": 1.0, "d": 20}
var checks := 0
var failures := 0
var w: World
var h

func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(why)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _ready() -> void:
	if OS.get_environment("QC_DISPOSABLE_TEST") != "1" or FileAccess.file_exists(Game.SAVE):
		push_error("Run with check_3d.sh in a fresh profile")
		get_tree().quit(1)
		return
	seed(1109)
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.ui.title_ov.hide()
	Game.at_title = false
	Game.state["bossin"] = 2      # the fight itself is looked at here, not the entrance
	main._enter("valley", "town", false)
	w = main.world
	h = main.hero
	w._spawns.clear()
	Game.state.f.stele = 1
	Game.state.f.dusk = 0
	await frames(5)
	var seal = main.area._seal
	check(main.area.landmark.global_position.is_equal_approx(Vector3(0, 0, 15)), "Map marks the stele")
	check(seal.letters.size() == 8 and seal.blade.visible, "Eight characters guard the blade")
	for i in 16:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
		check(w.clear_distance(Vector3(0, 0, 8), dir, 5.0) >= 5.0, "Open duelling floor %d" % i)
	h.global_position = Vector3(0, 0.05, 3.3)
	await frames(4)
	check(not main.ui.dlg.visible, "Half a pendant cannot reopen the seal by day")
	Game.state.f.dusk = 1
	await frames(4)
	check(main.ui.dlg.visible and Game.flag("duskS") == 1, "Sunset opens the seal")
	seal.tick(0.6, w.now)
	check(seal.letters[0].modulate.r < seal.letters[7].modulate.r, "Inscription fades in reading order")
	seal.tick(3.0, w.now)
	check(seal.letters[7].modulate.r < 0.5, "Last letter goes dark")
	for i in 2:
		if not main.ui.dlg_node.get("o", []).is_empty():
			main.ui._dlg_choose(main.ui.dlg_node.o[0])
		await frames(3)
	var boss: Enemy = w.fight.get("boss")
	check(boss != null and boss.kind == "jianpo", "Challenge the Sword Spirit with half the jade")
	if boss:
		main.set_process(false)
		w.set_physics_process(false)
		h.set_physics_process(false)
		boss.set_physics_process(false)
		w._slow_t = 0
		w._stop_t = 0
		w.busy = false
		boss.global_position = ORIGIN
		h.global_position = ORIGIN + Vector3.FORWARD * 6.0
		boss._wind(NOVA, PI, h.global_position)
		boss._physics_process(boss.tw * 0.5)
		await frames(5)
		var bar: ColorRect = main.ui.boss_meter
		check(bar.is_visible_in_tree() and bar.size.y > 0 and absf(bar.size.x / main.ui.boss_cue.size.x - 0.5) < 0.02, "HUD timing matches strike")
		await test_projectiles(boss)
		Game.state.f.vboss = 1
		seal.tick(0.1, w.now)
		check(not seal.blade.visible and not seal.sigil.visible and seal.light.light_energy == 0, "Released blade leaves the altar")
		test_roster()
	await Sfx.finish_review()
	print("BOSS DONE: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)

func clear_bolts() -> void:
	for q in w._projs:
		q.node.queue_free()
	w._projs.clear()

func test_projectiles(e: Enemy) -> void:
	var lanes := []
	for i in 10:
		lanes.append(e.volley.direction(i))
	e._exec()
	check(w._projs.size() == 10 and e.echo_left > 0.0, "First volley launches alone")
	e._physics_process(0.2)
	check(w._projs.size() == 10 and e.cue_progress() > 0.4 and not e.boss_cue().is_empty(), "Second volley has its own countdown")
	for i in 10:
		check(w._projs[i].dir.is_equal_approx(lanes[i]), "First blade matches warning %d" % i)
		check(e.volley.direction(i).is_equal_approx(lanes[i].rotated(Vector3.UP, PI / 10)), "Second wave bisects the gap %d" % i)
	e._physics_process(0.23)
	check(w._projs.size() == 20 and e.tele.is_empty() and e.boss_cue().is_empty(), "Second volley clears the warning")
	clear_bolts()
	e._wind(NOVA, PI, h.global_position)
	e._exec()
	e._interrupt()
	e._physics_process(0.45)
	check(w._projs.size() == 10 and e.volley == null, "Interrupt cancels the next wave")
	clear_bolts()
	e.global_position = ORIGIN
	Kit.solid(w, ORIGIN + Vector3(0, 1, -2), Vector3(4, 3, 0.3))
	await frames(3)
	e._wind({"ty": "wave", "w": 0.8, "n": 3, "d": 20}, PI, h.global_position)
	var ends: PackedFloat32Array = e.volley.ink.get_shader_parameter("ends")
	check(ends[0] < 2.1 and absf(ends[1] - 1.85) < 0.01 and ends[2] < 2.1, "Wall clips all three lanes")
	e._exec()
	w._projs_tick(0.2)
	check(w._projs.is_empty(), "Wall stops blades")
	h.invulnerable = 0.0
	var before: int = Game.state.hp
	e._wind({"ty": "blast", "w": 1, "d": 15, "r": 7}, PI, h.global_position, [ORIGIN])
	e._exec()
	check(Game.state.hp == before, "Cover shields hero from blast")
	var rain := {"ty": "blast", "r": 2.1, "w": 1.05, "d": 10, "n": 5}
	e._wind(rain, PI, h.global_position)
	check(e.tele.size() == 5, "Every rain point is marked")
	var ink: ShaderMaterial = e.tele[0].material_override
	check(is_equal_approx(ink.get_shader_parameter("reach"), 2.4), "Warning includes the hero's radius")
	check(ink.get_shader_parameter("lit_cast"), "Boss rain glows as it charges")
	for i in range(1, 5):
		check(e.blast_pts[i].distance_to(e.blast_pts[0]) > 3.5, "Rain spreads out")
	e._exec()
	check(ink.get_shader_parameter("release_age") == 0.0 and e.tele.is_empty(), "Impact replaces the active warning")
	Game.state.flashes = false
	e._wind({"ty": "slam", "w": 1, "r": 4, "d": 5}, PI, h.global_position)
	ink = e.tele[0].material_override
	check(is_equal_approx(ink.get_shader_parameter("reach"), 4.4) and not ink.get_shader_parameter("lit_cast"), "Reduced flashes keeps the whole danger area")
	e._interrupt()
	Game.state.flashes = true
	e._wind(NOVA, PI, h.global_position)
	e._exec()
	e.die()
	check(e.echo_left == 0 and e.tele.is_empty(), "Death cancels a pending strike")
	clear_bolts()

func test_roster() -> void:
	var bosses := 0
	for id in Game.enemies:
		var e := w.spawn_enemy(id, Vector3.ZERO)
		e.set_physics_process(false)
		var boss := e.d.has("boss")
		if boss:
			bosses += 1
			check(e._pick(2.0).get("ty") == "arc", id + " melee opener")
		for at in e.d.atks:
			e._wind(at, PI, h.global_position)
			if boss:
				check(not e.boss_cue().is_empty(), id + " cue " + at.ty)
			if e.anim:
				var clip := e.cur_anim
				check(not clip.is_empty() and e.anim.has_animation(clip), id + " animation " + at.ty)
				if WuxiaBody.IMPACT.has(clip):
					e.anim.advance(e.tw)
					check(absf(e.anim.current_animation_position - WuxiaBody.IMPACT[clip]) < 0.01, id + " impact " + clip)
			if id == "disciple" and at.ty == "charge":
				e._exec()
				e.hit(1.0, 1.0, Vector3.BACK, false)
				check(e.st == "chase" and e.dash.is_empty(), "Staggered charge can recover")
			e._interrupt()
		if boss:
			for stage in [2, 3]:
				Brawl.boss_stage(e)
				var opener := e._pick(2.0)
				var expected := "nova" if stage == 3 else ("spirit" if Brawl.BOSS_SPIRIT.has(id) else "chain")
				check(e._pattern(opener) == expected, id + " introduces " + expected)
				e._wind(opener, PI, h.global_position)
				check(not e.boss_cue().is_empty() and not e.cur_anim.is_empty(), id + " cue and pose " + expected)
				check(e._pattern(e._pick(2.0)) != expected, id + " alternates after " + expected)
		w.enemies.erase(e)
		e.queue_free()
	check(bosses == 16, "All boss move sets")

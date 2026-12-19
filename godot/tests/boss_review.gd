extends Node
## Scripted camera for comparing the floor warning, boss pose and HUD.
var output := OS.get_environment("QC_BOSS_FRAMES")

func shot(id: String) -> void:
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image.save_png(output.path_join(id + ".png")) != OK:
		get_tree().quit(1)
	print("Captured ", id)

func _ready() -> void:
	var main = get_parent()
	if output.is_empty() or main.had_save or main.area.area_id != "valley":
		push_error("Use an empty profile, --area=valley and QC_BOSS_FRAMES")
		get_tree().quit(1)
		return
	var w: World = main.world
	var h = main.hero
	w._spawns.clear()
	w._trigs.clear()
	main.ui.close_dialogue()
	main.ui.banner_t = 0.0
	main.ui._tip_gap = 999.0
	main.ui.tip_t = 0.0
	Game.state.f.intro = 1
	Game.state.sk = ["dash", "arc", "chunyang", "lie"]
	Lang.set_lang("en", false)
	main.rig.set_process(false)
	main.rig.set_physics_process(false)
	h.global_position = Vector3(0, 0.05, 0.8)
	h.facing = 0
	var camera := Camera3D.new()
	camera.fov = 56
	add_child(camera)
	camera.make_current()
	camera.position = Vector3(2.9, 3.3, -5.7)
	camera.look_at(Vector3(0, 2.5, 7))
	main.ui.visible = false
	await shot("seal")
	Game.stat("t", Saga.DAY)
	Game.state.f.dusk = 1
	main.area._seal.tick(3.0, w.now)
	w.start_fight({"ks": ["jianpo"], "x": 0, "z": 8})
	var e: Enemy = w.fight.boss
	e.set_physics_process(false)
	w._slow_t = 0.0
	w.shake(0.0)
	main.ui.visible = true
	e._wind(e.d.atks.filter(func(at): return at.ty == "wave")[0], PI, h.global_position)
	e._physics_process(e.tw * 0.65)
	e.anim.advance(e.tw * 0.65)
	e.anim.pause()
	camera.position = Vector3(3.1, 5.7, -6.0)
	camera.look_at(Vector3(0, 0.45, 5))
	await shot("fan")
	e._interrupt()
	e.stage = 3
	e.hp = roundi(e.max_hp * 0.26)
	e._wind({"ty":"nova", "r":3.0, "w":0.9, "rec":1.0, "d":20}, PI, h.global_position)
	e._physics_process(e.tw * 0.72)
	e.anim.advance(e.tw * 0.72)
	e.anim.pause()
	camera.position = Vector3(2.2, 11.8, -5.8)
	camera.look_at(Vector3(0, 0, 6.0))
	await shot("nova")
	e._exec()
	e._physics_process(0.23)
	Lang.set_lang("zh", false)
	main.ui.touch.visible = true
	main.ui.layout()
	await shot("echo")
	# Review the hotbar under a second-press cue and a running cooldown.
	main.ui.touch.visible = false
	main.ui.layout()
	Lang.set_lang("en", false)
	h.st2 = {"k": "dash", "from": h.global_position + Vector3.RIGHT * 3, "start": w.now, "until": w.now + 2.2}
	h.cds.arc = 2.4
	await shot("hotbar")
	Game.state.known = Game.state.sk.duplicate()
	main.ui.open_menu("s")
	await shot("arts")
	main.ui.close_menu()
	await Sfx.finish_review()
	get_tree().quit()

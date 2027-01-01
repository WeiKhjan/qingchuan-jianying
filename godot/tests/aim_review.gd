extends Node
## Development captures with the player's real charge pose, guide and HUD.
## Run via --run=res://tests/aim_review.gd, with an empty XDG_DATA_HOME.
var held := -1

func _ready() -> void:
	Arts.any_weapon = true      # the arts themselves are on trial here
	var out := OS.get_environment("QC_GUIDE_SHOTS")
	if out.is_empty() or get_parent().had_save:
		get_tree().quit(1)
		return
	var main = get_parent()
	var h = main.hero
	main.ui.close_dialogue()
	Lang.set_lang("en", false)
	Game.state.f.intro = 1
	Game.state.sk = ["palm", "chunyang", "binghe", "chun"]
	Game.state.mqi = 500
	Game.state.qi = 500
	main.rig.set_process(false)
	main.rig.set_physics_process(false)
	var cam := Camera3D.new()
	cam.fov = 57.0
	add_child(cam)
	cam.make_current()
	main.ui.banner_t = 0.0
	main.ui.tip_t = 0.0
	main.ui._tip_gap = 600.0
	h.global_position = Vector3(-1.2, 0.0, 5.7)
	h.held_fn = func(i): return i == held
	await get_tree().process_frame
	main.ui.close_dialogue()
	for i in [2, 0, 1, 3]:
		held = i
		h.cancel_charge()
		h.facing = PI - 0.07
		h._use_skill(i)
		if h.charge.is_empty():
			push_error("Failed to start charge")
			get_tree().quit(1)
			return
		h.charge.t = 1.07 if i != 0 else 0.57
		if i == 1:
			Lang.set_lang("zh", false)
			main.ui.touch.visible = true
			main.ui.layout()
		var at: Vector3 = h.global_position
		var offset := Vector3(3.0, 4.2, 5.0)
		if i == 0:
			offset = Vector3(3.5, 11.5, 8.0)
		if i == 3:
			offset = Vector3(1.95, 2.15, -2.9)
		cam.global_position = at + offset
		cam.look_at(at + (Vector3(0, 0.88, 0) if i == 3 else Vector3(0, 0, 0.6 if i == 0 else -2.3)))
		for frame in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var file := out.path_join(str(Game.state.sk[i]) + ".png")
		if get_viewport().get_texture().get_image().save_png(file) != OK:
			get_tree().quit(1)
			return
		print("Saved ", file)
	await Sfx.finish_review()
	get_tree().quit()

extends Node
## Inspect a weapon at impact through the actual chase camera and from both sides.
## With a fresh XDG_DATA_HOME and QC_DISPOSABLE_TEST=1, run the game with
## -- --run=res://tests/grip_review.gd --gear=w15 --out=/tmp/grips

func _ready() -> void:
	var main = get_parent()
	var gear := "w15"
	var output := "user://grips"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			output = arg.substr(6)
		if arg.begins_with("--gear="):
			gear = arg.substr(7)
	if OS.get_environment("QC_DISPOSABLE_TEST") != "1" or main.had_save or Game.gear.get(gear, {}).get("s") != "wep":
		push_error("Use a fresh disposable profile and a valid weapon")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(output)
	main.ui.close_dialogue()
	main.ui.hide()
	main.world._spawns.clear()
	var hero = main.hero
	hero.set_physics_process(false)
	Game.state["eq"]["wep"] = gear
	hero.rebuild()
	hero.global_position = Vector3(0,0,5)
	hero.facing = PI
	hero.model.rotation.y = PI
	main.rig.yaw = 0.0
	main.rig.dist = 3.5
	main.rig.arm.spring_length = 3.5
	main.rig.global_position = hero.global_position + Vector3.UP * main.rig.lift()
	var family := Game.wc_cur()
	var lens := Camera3D.new()
	lens.fov = 48.0
	add_child(lens)
	for clip in hero.COMBO_CLIPS[family]:
		hero.anim.play(clip, 0.0, 0.0)
		hero.anim.seek(hero.IMPACT[clip], true)
		for side in [0, -1, 1]:
			var angle := "chase"
			if side == 0:
				main.rig.cam.make_current()
			else:
				angle = "left" if side < 0 else "right"
				var aim: Vector3 = hero.global_position + Vector3(0,1,-0.4)
				lens.look_at_from_position(aim + Vector3(3.1*side,0.35,-0.75), aim)
				lens.make_current()
			await get_tree().physics_frame
			await RenderingServer.frame_post_draw
			var filename := "%s_%s_%s.png" % [family,clip,angle]
			if get_viewport().get_texture().get_image().save_png(output.path_join(filename)) != OK:
				push_error("Cannot save " + filename)
				get_tree().quit(1)
				return
			print("SHOT ", filename)
	await Sfx.finish_review()
	get_tree().quit()

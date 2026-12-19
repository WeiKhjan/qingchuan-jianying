extends Node
## Load each area with the real scene builder and verify the newly saved entry.
## The runner gives this scene its own user:// directory.

var output := OS.get_environment("QC_LANDMARKS")

func capture(id: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if get_viewport().get_texture().get_image().save_png(output.path_join(id + ".png")) != OK:
		push_error("Cannot save " + id)
		get_tree().quit(1)

func review(main, id: String) -> void:
	main.world._spawns.clear()
	main.world._trigs.clear()
	main.ui.hide()
	main.rig.cam.make_current()
	await get_tree().process_frame
	await capture("entry_" + id)
	var mark: Node3D = main.area.landmark
	var lens := Camera3D.new()
	main.area.add_child(lens)
	lens.make_current()
	lens.fov = 58
	var height: float = {"valley": 4.1, "temple": 5.6, "beggar": 7.2, "marsh": 3.25, "firefly": 1.4, "cave": 4.1, "dock": 3.9, "town": 1.2}.get(id, 2.15)
	var distance: float = {"temple": 14, "valley": 15, "town": 7, "firefly": 8, "bamboo": 10, "beggar": 12}.get(id, 11)
	var aim := mark.global_position + Vector3.UP * height
	var view := Vector3(0.23, 0.12, 1.0)
	if id == "valley":
		view = Vector3(0.22, 0.02, -1.0)
	if id == "bamboo":
		view.x = -0.09
	if id == "firefly":
		view.y = 0.42
	lens.global_position = aim + mark.global_basis * view * distance
	lens.look_at(aim)
	await capture(id)

func _ready() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.ui.title_ov.visible = false
	Game.save_game()
	var count := 0
	for id in main.AREAS:
		if id != "town":
			main._enter(id, "", false)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var saved = JSON.parse_string(FileAccess.get_file_as_string(Game.SAVE))
		if main.area.area_id != id or Game.world.area != main.area or Game.world.focused() != null \
				or not main.hero.global_position.is_finite() or saved.get("area") != id:
			push_error("Area entry failed: " + id)
			get_tree().quit(1)
			return
		var mark: Node3D = main.area.landmark
		if not is_instance_valid(mark) or not main.area.is_ancestor_of(mark) or not mark.is_visible_in_tree() \
				or mark.find_children("*", "MeshInstance3D", true, false).is_empty():
			push_error("Missing landmark in " + id)
			get_tree().quit(1)
			return
		main.ui.open_map()
		var expected := "◇  " + Lang.t(main.ui.LANDMARK_NAMES[id])
		if not main.ui.map_ov.get_children().any(func(n): return n is Label and n.text == expected):
			push_error("Missing landmark name on map in " + id)
			get_tree().quit(1)
			return
		main.ui.close_map()
		if not output.is_empty():
			await review(main, id)
		count += 1
		print("Area loaded: ", id)
	await Sfx.finish_review()
	print("AREAS DONE: ", count)
	get_tree().quit()

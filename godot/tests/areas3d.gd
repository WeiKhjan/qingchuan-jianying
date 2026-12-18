extends Node
## Load each area with the real scene builder and verify the newly saved entry.
## The runner gives this scene its own user:// directory.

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
		count += 1
		print("Area loaded: ", id)
	await Sfx.finish_review()
	print("AREAS DONE: ", count)
	get_tree().quit()

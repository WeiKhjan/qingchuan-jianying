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

# Verify the actual terrain surface. A mistyped material key silently leaves
# the flat base mesh in place, even if the terrain shader itself imports.
func ground_ok(area: Node3D, id: String) -> bool:
	if not Terrain.LOOKS.has(id):
		return true
	var ground := area.get_node_or_null("Ground") as MeshInstance3D
	if ground == null:
		return false
	if id == "dock" and Q.level > 0:
		var base := Kit.mat("water") as ShaderMaterial
		if base == null or base.get_shader_parameter("harbor") == true:
			return false
		var found := false
		for i in ground.mesh.get_surface_count():
			if ground.mesh.surface_get_material(i) != base:
				continue
			var river := ground.get_active_material(i) as ShaderMaterial
			if river == null or river.get_shader_parameter("harbor") != true:
				return false
			var boats: PackedVector4Array = river.get_shader_parameter("moorings")
			found = boats.size() == 4
		if not found:
			return false
	for i in ground.mesh.get_surface_count():
		var sheet := ground.get_active_material(i) as ShaderMaterial
		if sheet == null or sheet.shader != preload("res://shaders/terrain.gdshader"):
			continue
		for key in ["soil_arm", "pave_arm", "trails"]:
			if not sheet.get_shader_parameter(key) is Texture2D:
				return false
		var mask: Texture2D = sheet.get_shader_parameter("trails")
		var span: float = sheet.get_shader_parameter("span")
		if mask.get_width() != int(span * Terrain.SCALE) or sheet.get_shader_parameter("square") != (id == "town"):
			return false
		if id == "town":
			# The well should cast contact shade, the open road should stay clear.
			var img := Image.create(mask.get_width(), mask.get_height(), false, Image.FORMAT_RGB8)
			Terrain._shelter(img, area)
			var center := img.get_size() / 2
			var well := center + Vector2i(Vector2(2, 1.5) * Terrain.SCALE)
			var road := center + Vector2i(Vector2(0, 8) * Terrain.SCALE)
			return img.get_pixelv(well).b > 0.9 and img.get_pixelv(road).b < 0.08
		return true
	return false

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
		if not ground_ok(main.area, id):
			push_error("Ground materials or contact shade failed in " + id)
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

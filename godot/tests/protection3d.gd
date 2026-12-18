extends Node
## Disposable user directory only. Never inject damaged saves into a player's profile.
const Store := preload("res://scripts/save_file.gd")
var count := 0
var failed := 0

func check(ok: bool, why: String) -> void:
	count += 1
	if not ok:
		failed += 1
		push_error(why)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func seed_file(data: String) -> void:
	var f := FileAccess.open(Game.SAVE, FileAccess.WRITE)
	f.store_string(data)
	f.close()

func _ready() -> void:
	if OS.get_environment("QC_DISPOSABLE_TEST") != "1" or FileAccess.file_exists(Game.SAVE) or FileAccess.file_exists(Store.BACKUP):
		push_error("Use check_3d.sh with an isolated test directory")
		get_tree().quit(1)
		return
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(4)
	check(not FileAccess.file_exists(Game.SAVE), "Title should not create a character")
	main.ui.title_ov.visible = false
	Game.state.silver = 42001
	check(Game.save_game(), "Commit a first save")
	Game.state.silver = 42002
	check(Game.save_game(), "Replace a valid save")
	check(Game.load_game() and Game.state.silver == 42002, "Reload fields")
	check(not Store.replace_verified(Game.SAVE, "{}") and Game.load_game(), "Reject incomplete staging file")
	var damaged := Game.fresh()
	damaged.eq.wep = []
	var bad_count := Game.fresh()
	bad_count.stats = {"kills": {}}
	for text in [JSON.stringify(damaged), JSON.stringify(bad_count), '{"v":2}', '{"v":1,"eq":', '{"v":1,"area":"town","sl":[]}']:
		seed_file(text)
		check(not Game.load_game(), "Reject damaged or incompatible profile")
		main.ui.show_title()
		Game._notification(NOTIFICATION_APPLICATION_PAUSED)
		main._enter("town", "", false)
		main.ui.title_ov.visible = false
		check(not Game.save_game() and not Game.new_game(), "Block automatic and accidental replacement")
		check(FileAccess.get_file_as_string(Game.SAVE) == text, "Keep original bytes")
		if text == '{"v":2}':
			check(not Store.recover(true), "Never downgrade a future save")
	check(Store.recover(true) and Game.load_game() and Game.state.silver == 42001, "Recovery uses last good backup")
	main.had_save = true
	main.ui.show_title()
	await frames(2)
	var buttons: Array = main.ui.title_ov.find_children("*", "Button", true, false)
	buttons[1].pressed.emit()
	await frames(2)
	check(main.ui.title_ov.visible and Game.state.silver == 42001, "Restart requires confirmation")
	main.ui.title_ov.visible = false
	seed(987654)
	var w: World = main.world
	var h = main.hero
	await frames(8)
	var start: Vector3 = h.global_position
	for id in ["w0", "w3", "w6", "w8", "w10", "w12", "w15"]:
		Game.state.eq.wep = id
		h.rebuild()
		for occluded in [true, false]:
			h.global_position = start
			h.facing = PI
			var front := w.spawn_enemy("bandit", start + Vector3.FORWARD * 2.4)
			front.set_physics_process(false)
			var wall: StaticBody3D
			if occluded:
				wall = Kit.solid(w, start + Vector3(0, 1.5, -1.25), Vector3(3.5, 3, 0.24))
			await frames(8)
			var before := front.hp
			w.toggle_focus()
			await frames(3)
			check((w.focused() == front) != occluded, "Lock and obstruction " + id)
			h.press_attack()
			await frames(20)
			check(h.ahit == 1 and (front.hp < before) != occluded, "First strike and obstruction " + id)
			if occluded:
				var hp := float(Game.state.hp)
				front.rotation.y = 0
				front.a = {"ty":"arc", "a":140, "d":20, "r":3.5}
				front._exec()
				check(float(Game.state.hp) == hp, "Wall stops incoming cut " + id)
				w.add_proj({"pos":start + Vector3.UP + Vector3.FORWARD*1.5,"dir":Vector3.FORWARD,
					"sp":20,"l":0.2,"r":1.0,"own":"p","dmg":10})
				check(w._projs.is_empty(), "Bolt cannot begin beyond a wall " + id)
				wall.queue_free()
			front.dead = true
			w.enemies.erase(front)
			front.queue_free()
			await frames(68)
	var ui = main.ui
	ui.open_menu("q")
	await frames(2)
	check(not ui.stats.visible and not ui.top_bar.visible, "Journal hides gameplay HUD")
	h.rebuild()
	var arm: int = h.skel.find_bone("upperarm_r")
	check(not h.skel.get_bone_pose(arm).is_equal_approx(h.skel.get_bone_rest(arm)), "Gear change while paused poses the arm immediately")
	ui.close_menu()
	ui.open_menu("o")
	ui._show_keys = true
	ui._render_menu()
	var old := int(Controls.keys.attack)
	check(Controls.bind_key("attack", KEY_R) and Controls.keys.focus_foe == old, "Swap two actions")
	check(not Controls.bind_key("attack", KEY_ESCAPE), "Keep pause reachable")
	check(not Controls.key_name("attack").is_empty(), "Key prompt")
	Controls.reset_keys()
	check(Controls.keys.attack == KEY_J, "Restore default attack")
	var normal: int = ui.tip_l.get_theme_font_size("font_size")
	Game.state.large_text = true
	ui._text_scale()
	check(ui.tip_l.get_theme_font_size("font_size") > normal, "Readable tips")
	ui.close_menu()
	ui.toggle_fps()
	await frames(68)
	check(ui.stats.visible and ui.top_bar.visible, "Return to gameplay HUD")
	check(Q.p95_ms > 0.0, "Measure real frame spacing")
	ui.toggle_fps()
	for layout in 3:
		Game.state.touch_layout = layout
		ui.touch._layout()
		var rect: Rect2 = get_viewport().get_visible_rect()
		for button in ui.touch.buttons.values():
			check(rect.has_point(button[0]), "Touch button inside viewport")
	var before_pot := int(Game.state.pot)
	var wc := Game.wc_cur()
	for i in 2:
		for task in Game.DRILLS:
			Game.practice(task)
	check(Game.state.pot == before_pot+1 and Game.state.sl[wc].xp == 8, "Reward practice exactly once")
	check(Game.load_game() and Game.drill_count(wc) == 3, "Reload completed practice")
	ui.open_menu("q")
	ui.close_menu()
	var mob := w.spawn_enemy("bandit", h.global_position + Vector3.FORWARD*1.9)
	mob.hp = 1
	await frames(5)
	check(mob.retreated and mob.retreat_time > 0, "Wounded enemy takes one defensive step")
	check(mob.body.scale.is_equal_approx(Vector3.ONE*mob.sc), "Full-size spawn")
	await Sfx.finish_review()
	print("PROTECTION DONE: %d checks, %d failures" % [count, failed])
	get_tree().quit(1 if failed else 0)

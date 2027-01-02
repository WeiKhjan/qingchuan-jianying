extends Node
const Store := preload("res://scripts/save_file.gd")
var count := 0
var failures := 0
var m
var ui

func check(passed: bool, label: String) -> void:
	count += 1
	if not passed:
		failures += 1
		push_error(label)

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func check_combat_icons() -> void:
	const Icons := preload("res://scripts/combat_icons.gd")
	# Headless tests have no GPU readback. Check the source pixels as well as the imported size.
	var bounds := Rect2i(Vector2i.ZERO, Vector2i(Icons.SHEET.get_size()))
	var sheet := Image.new()
	if FileAccess.file_exists("res://assets/ui/combat_icons.png"):
		var err := sheet.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/ui/combat_icons.png"))
		check(err == OK and sheet.get_size() == bounds.size, "Combat icon atlas imports at full size")
	var seen := {}
	for id in D.SK.keys() + ["attack", "dodge", "salve", "swap", "focus_foe", "unlock", "talk"]:
		check(Icons.CELLS.has(id), "Missing combat icon for " + id)
		if not Icons.CELLS.has(id):
			continue
		var tile := Rect2i(Icons.region(id))
		check(not seen.has(tile) and bounds.encloses(tile), "Distinct atlas region for " + id)
		seen[tile] = true
		if not sheet.is_empty():
			var ink := sheet.get_region(tile).get_used_rect()
			check(ink.has_area() and Rect2i(Vector2i.ZERO, tile.size).grow(-1).encloses(ink), "Visible icon with a clear border for " + id)

func _ready() -> void:
	preload("res://scripts/arts.gd").any_weapon = true      # the arts themselves are on trial here
	if OS.get_environment("QC2D_DISPOSABLE") != "1" or FileAccess.file_exists(G.SAVE_PATH) or FileAccess.file_exists(Store.BACKUP):
		push_error("Run tools/check_2d.sh with an isolated user directory")
		get_tree().quit(1)
		return
	check_combat_icons()
	seed(12345)
	G.S.silver = 42001
	check(G.save(), "Write original")
	G.S.silver += 1
	check(G.save(), "Rotate verified backup")
	m = load("res://main.tscn").instantiate()
	add_child(m)
	ui = G.U
	await frames(5)
	ui.start_btn.pressed.emit()
	check(ui.state == "title" and ui.cancel_btn.visible and G.S.silver == 42002, "Reset requires confirmation")
	ui.cancel_btn.pressed.emit()
	for bytes in ['{"v":2}', '{"v":1,"area":"town","hp":', '{"v":1,"area":"town","eq":[]}']:
		var f := FileAccess.open(G.SAVE_PATH, FileAccess.WRITE)
		f.store_string(bytes)
		f.close()
		G.load_save()
		ui.show_title()
		m._notification(NOTIFICATION_APPLICATION_PAUSED)
		check(not G.save() and not ui.bCont.visible, "Autowrite blocked")
		check(FileAccess.get_file_as_string(G.SAVE_PATH) == bytes, "File unchanged")
		if bytes == '{"v":2}':
			check(not ui.restore_btn.visible and not ui.start_btn.visible and not Store.recover(true), "No downgrade")
	check(ui.restore_btn.visible, "Offer recovery")
	ui.restore_btn.pressed.emit()
	check(G.has_save and G.S.silver == 42001, "Restore known good backup")
	G.S.f.intro = 1
	ui._start(true)
	await frames(5)
	m.set_process(false)
	m.COL.clear()
	m.P.x = m.post.x - 1.8
	m.P.z = m.post.z
	m.P.face = PI * 0.5
	m.do_melee(m.cur_combo()[0])
	check(m.post.node.rebound != null and not G.practiced("post"), "Post reacts to an ordinary hit")
	m.P.x = 0.0
	m.P.z = 0.0
	m.P.face = 0.0
	m.EN.erase(m.post)
	m.post = null
	var wall := {"b": true, "x": 0.0, "z": 1.25, "hw": 1.8, "hd": 0.12}
	var foe: Dictionary = m.spawn_enemy("bandit", 0.0, 2.4)
	foe.born = 0.0
	foe.face = PI
	for id in ["w0", "w3", "w6", "w8", "w10", "w12", "w15", "w16"]:
		G.S.eq.wep = id
		var combo: Array = m.cur_combo()
		for i in combo.size():
			var pose: Dictionary = m.combo_pose(combo[i], i)
			check(pose.ty != "clip" or m.Chara.has_clip(pose.c), "Pose exists " + id)
		for covered in [true, false]:
			m.COL.clear()
			if covered: m.COL.append(wall)
			foe.hp = foe.mhp
			m.locked = null
			m.toggle_lock()
			check((m.locked == null) == covered, "Lock respects cover " + id)
			m.do_melee(combo[0])
			check((foe.hp == foe.mhp) == covered, "Melee respects cover " + id)
		var reach: float = combo[0].r + foe.rad
		for delta in [0.05, -0.05]:
			foe.z = reach + delta
			foe.hp = foe.mhp
			m.do_melee(combo[0])
			check((foe.hp < foe.mhp) == (delta < 0), "Reach " + id)
		foe.z = 2.4
	m.COL.append(wall)
	foe.hp = foe.mhp
	for family in D.WC:
		m.finisher(family)
		if family == "blade":
			m.P.hold = 0.0
			m.upd_player(0.06)
			check(m.P.fin == null, "Spin resolves before checking cover")
		m.upd_delay(0.5)
		m.upd_proj(1.0 / 30)
		check(foe.hp == foe.mhp and m.PROJ.is_empty(), "Covered finisher " + family)
	m.P.fin = null
	m.frost_ring(0, 0, 5, 2, 1)
	m.fire_beam(5, 1)
	check(foe.hp == foe.mhp and not foe.fx.has("freeze"), "Cover blocks frost and beam")
	var equipped: Array = G.S.sk
	G.S.sk = ["qingying"]
	foe.mark = 3
	m.use_skill(0)
	check(m.P.cast != null and m.P.cast.tg.is_empty(), "Marks cannot target through cover")
	m.P.cast = null
	m.P.emp = null
	m.P.inv = 0
	foe.mark = 0
	G.S.sk = equipped
	var hp := int(G.S.hp)
	m.exec_atk(foe, {"ty": "arc", "a": 140, "r": 3.2, "d": 42, "rec": 0.5})
	check(G.S.hp == hp, "Enemy cut respects wall")
	m.proj({"x": 0.0, "z": 1.5, "dx": 0.0, "dz": 1.0, "own": "p"})
	check(m.PROJ.is_empty(), "Cannot spawn a bolt through a wall")
	m.proj({"x": 0.0, "z": 0.3, "dx": 0.0, "dz": 1.0, "own": "p", "sp": 120.0, "l": 0.5, "r": 0.4, "dmg": 20.0})
	m.upd_proj(1.0 / 60)
	check(m.PROJ.is_empty(), "Fast projectile stops at thin wall")
	m.COL.clear()
	for side in [-1, 1]:
		m.col_b(1.6 * side, 1.3, 0.8, 0.14)
	check(m.in_view(foe), "Doorway allows attack")
	m.col_c(0, 1.3, 0.2)
	check(not m.in_view(foe), "Pillar protects target")
	m.COL.clear()
	var pot := int(G.S.pot)
	m.P.face = 0.0
	m.put_post(0.0, 1.6)
	m.P.atk = m.cur_combo().size() - 1
	foe.z = 6.0
	m.do_melee(m.cur_combo()[-1])
	check(G.practiced("post"), "Finishing hit on practice post")
	m.P.atk = -1
	m.EN.erase(m.post)
	m.post = null
	foe.z = 1.9
	m.P.swT = m.now
	check(m.try_clash(foe) and G.practiced("clash"), "Actual clash")
	m.P.inv = 0.2
	m.P.roll = 0.15
	m.P.perf = false
	m.hurt_p(12.0, 0.0, 2.0)
	check(m.P.perf and G.practiced("roll"), "Actual perfect roll")
	m.P.roll = 0
	m.P.inv = 0
	for repeat in 2:
		for task in G.DRILLS:
			G.practice(task)
	check(G.S.pot == pot + 1 and G.S.sl.talon.xp == 8, "Once per family")
	G.load_save()
	check(G.practiced("clash") and G.wc_cur() == "talon", "Reload gear and drills")
	var ch = m.player_ch
	ch.setup(G.player_look())
	for angle in [0.0, PI / 2, PI, -PI / 2]:
		ch.face = angle
		for i in 5:
			ch.act = m.combo_pose(m.cur_combo()[i], i)
			ch.act.p = ch.act.hp
			for side in [-1.0, 1.0]:
				var dir: Vector2 = ch.claw_direction(side, ch._dir())
				check(dir.dot(Vector2(sin(angle), cos(angle))) > 0.9, "Forward claws at contact")
	ch.act = null
	var agile: Dictionary = m.spawn_enemy("bandit", 1.9, 0.0)
	agile.born = 0.0
	agile.hp = 5
	m.upd_enemy(agile, 0.02)
	check(agile.retreated and agile.retreat > 0, "Wounded enemy withdraws")
	agile.retreat = 0
	m.upd_enemy(agile, 0.02)
	check(agile.retreat == 0, "No repeated retreat")
	m.locked = null
	ui.open_menu()
	ui.menu_tab = "o"
	ui.render_menu()
	ui.binding = KEY_J
	ui.capture_key(KEY_K)
	check(G.logical(KEY_J) == KEY_K and G.logical(KEY_K) == KEY_J, "Swap bound keys")
	check(not G.bind_key(KEY_J, KEY_F), "Reserved fullscreen key")
	ui.binding = KEY_R
	ui.capture_key(KEY_Z)
	G.load_keys()
	check(G.logical(KEY_Z) == KEY_R and G.logical(KEY_R) == KEY_NONE, "Persisted mapping")
	ui.binding = KEY_U
	ui.capture_key(KEY_X)
	check(ui.slot_keys[0] == "X", "Remapped art prompt")
	ui.close_menu()
	var ev := InputEventKey.new()
	ev.keycode = KEY_X
	ev.pressed = true
	m._unhandled_input(ev)
	check(m.sk_held(0) and m.IN.skP == 0, "Remapped art can be held")
	ev.pressed = false
	m._unhandled_input(ev)
	check(not m.sk_held(0), "Remapped art can be released")
	m.IN.skP = -1
	ev.pressed = true
	ev.keycode = KEY_Z
	m._unhandled_input(ev)
	check(m.locked != null, "Remapped lock key")
	ui._touch_down(1, ui.BTN.lock.c)
	ui._touch_up(1)
	check(m.locked == null, "Touch unlock")
	check(G.bind_key() and G.logical(KEY_J) == KEY_J, "Keyboard reset")
	var centers := []
	for layout in 3:
		G.S.layout = layout
		ui.layout()
		centers.append(ui.BTN.atk.c)
		for key in ["lock", "atk", "dodge", "salve"]:
			check(Rect2(Vector2.ZERO, ui.size).has_point(ui.BTN[key].c), "Touch reaches " + key)
	check(centers[0] != centers[1] and centers[0] != centers[2], "Distinct layouts")
	G.S.large_text = true
	ui.layout()
	check(ui.dlg_text.get_theme_font_size("font_size") == 20, "Bigger dialogue")
	G.S.cine = false
	G.S.shake = false
	G.S.flashes = false
	m.trauma = 0
	ui.flash_v = 0
	m.start_fight({"ks":["zhao"], "x":3.0, "z":1.0})
	m.flash(0.8)
	check(not ui.card_on and m.CINE == null and ui.boss_e != null, "Boss HUD without intro")
	check(ui._toast_pos(Vector2(300, 52)).y > 205, "Notifications clear boss cues")
	check(m.trauma == 0 and ui.flash_v == 0, "Reduced motion and flash")
	for id in D.AREA_ORDER:
		m.load_area(id)
		await frames(3)
		var mark = m.landmark
		check(is_instance_valid(mark) and mark.k == id and mark in m.TALL and mark.is_visible_in_tree(), "Landmark and fade " + id)
		ui.open_map()
		check(ui.LANDMARK_NAMES[id] in ui.map_heading.text, "Map identifies the local landmark " + id)
		ui.close_map()
		if id == "valley":
			G.S.f.dusk = 1
			mark._process(3.0)
			check(mark.fade == 1.0 and not mark.released, "Seal fades before victory")
			G.S.f.vboss = 1
			mark._process(0.1)
			check(mark.released, "Released blade disappears")
		var data := {}
		check(Store.inspect(G.SAVE_PATH, data) == Store.FileState.OK and data.area == id, "Save arrival " + id)
	await A.drain()
	print("PRODUCTION 2D DONE: %d checks, %d failures" % [count, failures])
	get_tree().quit(1 if failures else 0)

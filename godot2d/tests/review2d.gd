extends Node
## Deterministic staging using the real renderer. Use tools/check_2d.sh --shots.
var out := OS.get_environment("QC2D_SHOTS")
var m
var ui
var failed := false

func capture(id: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img.save_png(out.path_join(id + ".png")) != OK or mini(img.get_width(), img.get_height()) < 500 or img.get_used_rect().size.x < 500:
		failed = true
		push_error("Invalid frame " + id)
	print("Captured ", id)

func stage(area: String, x: float, z: float) -> void:
	m.load_area(area)
	m.P.x = x
	m.P.z = z
	m.P.face = 1.2
	m._sync_p()
	ui.banner_t = 0
	ui.banner_a = 0
	ui.toast_t = 0
	ui.toast_a = 0
	m.upd_cam(0.016)

func _ready() -> void:
	if OS.get_environment("QC2D_DISPOSABLE") != "1" or out.is_empty() or FileAccess.file_exists(G.SAVE_PATH) or FileAccess.file_exists(G.Store.BACKUP):
		push_error("Review needs a disposable data directory and QC2D_SHOTS")
		get_tree().quit(1)
		return
	seed(1004)
	m = load("res://main.tscn").instantiate()
	add_child(m)
	ui = G.U
	await capture("title")
	ui.hide_ov()
	m.start_game(true)
	m.set_process(false)
	if not OS.get_environment("QC_LANDMARKS").is_empty():
		ui.hide()
		for id in D.AREA_ORDER:
			m.load_area(id)
			m.upd_cam(0.016)
			await capture("entry_" + id)
			var at: Vector2 = m.landmark.position / m.U
			m.P.x = 0.0 if id == "dock" else at.x + 4.2
			m.P.z = at.y + 1
			m._sync_p()
			m.cam_snap = true
			m.upd_cam(0.016)
			m.cam.position = m.landmark.position + Vector2.UP * m.landmark.tall * 0.44
			await capture(id)
		await A.drain()
		print("REVIEW DONE")
		get_tree().quit(1 if failed else 0)
		return
	G.S.sk = ["dash", "arc", "palm", "bell"]
	G.give_item("w15", true)
	G.equip("w15")
	ui.build_skills()
	stage("town", 7.6, 2.6)
	await capture("town")
	m.P.st2 = {"k": "dash", "until": m.now + 2.2}
	m.P.cd.arc = 2.4
	await capture("hotbar")
	m.P.st2 = null
	m.P.cd.erase("arc")
	ui.open_menu()
	await capture("drills")
	ui.menu_tab = "s"
	ui.render_menu()
	await capture("arts")
	ui.menu_tab = "o"
	ui.render_menu()
	await capture("settings")
	ui.close_menu()
	stage("dock", 1, 1)
	await capture("dock")
	stage("kunlun", 3, 3)
	await capture("kunlun")
	stage("bamboo", 13.8, -8.2)
	var boss: Dictionary = m.spawn_enemy("zhao", 16.7, -8.4)
	ui.boss_bar(boss)
	m.locked = boss
	m.cam_snap = true
	m.upd_cam(0.016)
	boss.born = 0
	boss.st = "wind"
	boss.tw = 1.0
	boss.t = 0.33
	for attack in [{"ty":"arc", "a":115.0, "r":3.8}, {"ty":"slam", "r":3.6}]:
		boss.a = attack
		m.clear_tele(boss)
		m.tele(boss, attack)
		m.fx_lo.queue_redraw()
		if attack.ty == "arc":
			ui.toast("金色双线 · 迎面出招可拼招", 1.0)
			ui.toast_a = 1
		else:
			ui.toast_t = 0
			ui.toast_a = 0
		await capture(attack.ty)
	await board()
	for child in get_children():
		if child is CanvasLayer:
			child.queue_free()
	ui.coarse = true
	G.S.layout = 2
	get_window().size = Vector2i(540, 960)
	for i in 5:
		await get_tree().process_frame
	m._on_resize()
	m.upd_cam(0.016)
	await capture("portrait")
	await A.drain()
	print("REVIEW DONE")
	get_tree().quit(1 if failed else 0)

func caption(layer: CanvasLayer, title: String, x: float, y: float, sz: int, color: Color) -> void:
	var label := Label.new()
	layer.add_child(label)
	label.add_theme_font_override("font", ui.FC)
	label.add_theme_font_size_override("font_size", sz)
	label.add_theme_color_override("font_color", color)
	label.text = title
	label.position = Vector2(x - label.size.x / 2, y)

func board() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var paper := ColorRect.new()
	paper.color = Color("#f0e4c8")
	paper.size = get_viewport().get_visible_rect().size
	layer.add_child(paper)
	var ink := Color("#263e41")
	var red := Color("#9c3022")
	caption(layer, "青川剑影   ·   血蝎爪法", 480, 7, 35, ink)
	for i in 5:
		var x := 92.0 + i * 188.0
		for row in 2:
			G.S.eq.wep = "w15" if row == 0 else "w16"
			var c := Node2D.new()
			c.set_script(m.Chara)
			layer.add_child(c)
			c.setup(G.player_look(), false, 3.98)
			c.t = 0.7
			c.set_process(false)
			c.position = Vector2(x, 211.0 + 233 * row)
			c.face = [0.0, -PI/2, PI, PI/2, 0.7][i] if row == 0 else PI/2
			if row == 1:
				c.act = m.combo_pose(m.cur_combo()[i], i)
				c.act.p = c.act.hp
			caption(layer, ["正面", "向左", "背面", "向右", "侧身"][i] if row == 0 else ["一", "二", "三", "四", "五"][i] + " 式", x, c.position.y + 16, 23, ink if row == 0 else red)
	await capture("claws")

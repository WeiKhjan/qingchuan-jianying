extends Node
## 鬼哭崖 and the two-jade stele: the locked way south, the left envoy, 阎无相, 阿蘅, and the stele opening at last.
var M: Node
var step := 0
var wait := 0
var out := "res://tests/shots_cave/"
var who := "spared"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "portrait" in args:
		out += "p_"
	for a in args:
		if a.begins_with("shen="):
			who = a.substr(5)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/shots_cave/"))
	M = load("res://main.tscn").instantiate()
	add_child(M)

func _close() -> void:
	while G.U.dl != null:
		G.U.close_dlg()
	if G.U.state != "play":
		G.U.hide_ov()

## choose option i of the open conversation
func pick(i: int) -> void:
	G.U.finish_type()
	print("  [", G.U.dl.nd.n, "] ", G.U.dl.nd.t.substr(0, 40), " -> ", G.U.dl.os[i].t)
	G.U.pick(G.U.dl.os[i])

func _kill_all() -> void:
	for e in M.EN:
		if not e.dead:
			e.hp = 0
			M.kill_enemy(e, true)

func shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png(out + n + ".png")
	print("shot ", n)

func goal() -> void:
	var L := []
	for q in G.quests():
		if not q.get("d"):
			L.append(q.t)
	print("  goals: ", L)

func _process(_d: float) -> void:
	if wait > 0:
		wait -= 1
		return
	step += 1
	if step in [16, 17] and G.U.dl == null:
		_kill_all()
		step -= 1
		wait = 20
		return
	var f: Dictionary = G.S.f if G.S.has("f") else {}
	match step:
		1:
			wait = 30
		2:
			G.U._start(false)
			wait = 60
		3:
			_close()
			G.S.hp = 9999.0
			G.S.mhp = 9999
			G.clue("map")
			G.clue("token")
			M.load_area("valley")
			M.P.x = 0.0
			M.P.z = 4.0
			wait = 30
		4:
			print("stele trig open ", G.U.dl != null)
			if G.U.dl != null:
				pick(0)
			wait = 20
		5:
			print("stele ", f.get("stele"))
			goal()
			shot("cliff_00_stele")
			_close()
			print("cliff open before shen: ", D.cond("marsh.exit.cliff"))
			G.S.f.shen = who
			print("cliff open after shen: ", D.cond("marsh.exit.cliff"))
			goal()
			M.load_area("marsh")
			M.P.x = 0.0
			M.P.z = 26.0
			wait = 30
		6:
			shot("cliff_01_marsh_exit")
			M.load_area("cliff", "marsh")
			wait = 60
		7:
			shot("cliff_02_entry")
			print("npcs ", M.NPCS.map(func(n): return n.id), " spawns ", M.SPAWNS.size())
			M.P.x = 0.0
			M.P.z = 16.0
			wait = 40
		8:
			shot("cliff_03_gate")
			_kill_all()
			M.P.x = -4.5
			M.P.z = 3.0
			wait = 30
		9:
			print("zuoshi trig open ", G.U.dl != null)
			shot("cliff_04_zuoshi")
			pick(0)
			wait = 60
		10:
			shot("cliff_05_zuoshi_fight")
			_kill_all()
			wait = 120
		11:
			print("zuoshi flag ", f.get("zuoshi"))
			_close()
			M.P.x = 0.0
			M.P.z = -12.0
			wait = 40
		12:
			_kill_all()
			print("wuxiang trig open ", G.U.dl != null)
			if G.U.dl == null:
				M.P.z = -14.0
			wait = 20
		13:
			shot("cliff_06_wuxiang")
			pick(0)
			wait = 10
		14:
			shot("cliff_07_wuxiang2")
			pick(0)
			wait = 60
		15:
			shot("cliff_08_boss")
			M.P.x = 1.0
			M.P.z = -17.0
			_kill_all()
			wait = 150
		16:
			print("hall ", f.get("hall"), " inv a7 ", G.S.inv.has("a7"), " a8 ", G.S.inv.has("a8"))
			print("npcs ", M.NPCS.map(func(n): return n.id))
			shot("cliff_09_win")
			pick(0)
			wait = 20
		17:
			shot("cliff_10_aheng")
			print("CAM ", M.cam.get_screen_center_position() / 16.0, " CAMF ", M.CAMF, " P ", M.P.x, ",", M.P.z, " vp ", M.vp.size, " zoom ", M.cam.zoom)
			pick(0)
			wait = 30
		18:
			print("aheng ", f.get("aheng"))
			goal()
			_close()
			M.P.x = 2.0
			M.P.z = -15.0
			wait = 40
		19:
			shot("cliff_11_hall")
			M.P.x = -1.0
			M.P.z = -19.5
			wait = 40
		20:
			shot("cliff_11b_hall_front")
			M.load_area("valley")
			M.P.x = 0.0
			M.P.z = 4.0
			wait = 30
		21:
			print("jian opens: ", G.U.dl != null and G.U.dl.nd.n)
			shot("cliff_12_jianpo")
			_close()
			print("epilogue: ", G.epilogue())
			G.U.open_map()
			wait = 30
		22:
			shot("cliff_13_map")
			print("DONE")
			get_tree().quit()

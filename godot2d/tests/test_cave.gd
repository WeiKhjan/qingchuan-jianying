extends Node
## The Sword-Trial Cave: spawns, respawns, the hermit duel and the ore for the smith.
var M: Node
var f := 0
var step := 0
var wait := 0
var out := "res://tests/shots_cave/"
var a0 := 0

func _ready() -> void:
	if "portrait" in OS.get_cmdline_user_args():
		out += "p_"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/shots_cave/"))
	M = load("res://main.tscn").instantiate()
	add_child(M)

func _close() -> void:
	while G.U.dl != null:
		G.U.close_dlg()
	if G.U.state != "play":
		G.U.hide_ov()

func _kill_all() -> void:
	for e in M.EN:
		if not e.dead:
			e.hp = 0
			M.kill_enemy(e, true)

func shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png(out + n + ".png")
	print("shot ", n)

func _process(_d: float) -> void:
	f += 1
	if wait > 0:
		wait -= 1
		return
	step += 1
	var s: Dictionary = M.SPAWNS[0] if M.SPAWNS.size() else {}
	match step:
		1:
			wait = 30
		2:
			G.U._start(false)
			wait = 60
		3:
			_close()
			M.load_area("bamboo")
			M.P.x = 0.0
			M.P.z = 27.0
			wait = 40
		4:
			shot("bamboo_exit")
			M.load_area("cave")
			wait = 60
		5:
			shot("cave_entry")
			print("spawns ", M.SPAWNS.size(), " npcs ", M.NPCS.size())
			G.S.hp = 9999.0
			G.S.mhp = 9999
			M.P.x = s.x
			M.P.z = s.z + 3.0
			wait = 40
		6:
			shot("cave_fight")
			var mobs: Array = s.get("mobs", [])
			print("mobs ", mobs.size())
			for e in mobs:
				print("  ", e.k, " hp ", e.hp, " pages ", e.get("pages"))
			_kill_all()
			wait = 240
		7:
			var alive := 0
			for e in M.EN:
				if not e.dead:
					alive += 1
			print("respawned ", not s.done or alive > 0, " alive ", alive)
			_kill_all()
			M.P.x = 0.0
			M.P.z = -8.0
			wait = 60
		8:
			shot("cave_deep")
			_kill_all()
			M.P.x = 0.0
			M.P.z = -23.0
			wait = 40
		9:
			print("hermit mark ", M.npc_marked(M.NPCS[0]))
			G.U.open_dlg("jianchi")
			wait = 20
		10:
			shot("cave_hermit")
			_close()
			M.start_fight({"ks": ["jianchi"], "x": 0, "z": -25, "onClear": "jianchiWin", "hide": ["jianchi"]})
			wait = 60
		11:
			shot("cave_boss")
			_kill_all()
			wait = 120
		12:
			print("ore ", G.S.f.get("ore"), " jianchi ", G.S.f.get("jianchi"))
			shot("cave_won")
			_close()
			M.load_area("town")
			wait = 60
		13:
			print("hu mark ", D.cond("town.npc.hu.mark"))
			a0 = G.S.atk
			G.U.open_dlg("hu")
			wait = 20
		14:
			shot("town_hu")
			_close()
			G.U.open_dlg("huOre")
			print("atk +", G.S.atk - a0, " ore ", G.S.f.ore)
			wait = 20
		15:
			_close()
			print("goal ", G.quests())
			G.U.open_map()
			wait = 30
		16:
			shot("map")
			print("DONE")
			get_tree().quit()

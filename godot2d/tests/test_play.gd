extends Node
## Automated play-through: drives the game, takes screenshots into tests/shots/.
var M: Node
var f := 0
var step := 0
var wait := 0
var out := "res://tests/shots/"
var areas := ["town", "bamboo", "mountain", "marsh", "valley", "dock", "temple", "firefly"]
var ai := 0
var tabs := ["q", "s", "e", "c", "o"]
var ti := 0

func _ready() -> void:
	if "portrait" in OS.get_cmdline_user_args():
		out = "res://tests/shots_p/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	M = load("res://main.tscn").instantiate()
	add_child(M)

func shot(n: String) -> void:
	print("music ", A._playing, " combat ", A._combat, " samples ", A._real.size(), " tracks ", A._tracks.size())
	get_viewport().get_texture().get_image().save_png(out + n + ".png")
	print("shot ", n)

func _process(_d: float) -> void:
	f += 1
	if wait > 0:
		wait -= 1
		return
	var U = G.U
	match step:
		0:
			wait = 30
		1:
			shot("00_title")
			U._start(false)
			wait = 70
		2:
			shot("01_dialogue")
			wait = 1
		3:
			# click through the intro
			if U.dl != null:
				U.finish_type()
				if U.dl.os.size():
					U.pick(U.dl.os[0])
				step -= 1
			wait = 2
		4:
			wait = 40
		5:
			shot("02_town")
			M.P.x = 0.0
			M.P.z = -2.0
			wait = 20
		6:
			# walk near an NPC and attack the air
			M.IN.jx = 0.7
			wait = 30
		7:
			M.IN.jx = 0.0
			shot("03_town_walk")
			ai = 1
			wait = 1
		8:
			M.load_area(areas[ai])
			wait = 45
		9:
			shot("1%d_%s" % [ai, areas[ai]])
			ai += 1
			if ai < areas.size():
				step = 7
			else:
				M.load_area("bamboo")
				wait = 30
		10:
			G.S.sk = ["dash", "hanyue", "chunyang", "liuyun"]
			G.S.known = G.S.sk.duplicate()
			G.S.qi = 999
			G.S.mqi = 999
			U.build_skills()
			M.start_fight({"ks": ["bandit", "bandit", "brute", "cultist", "scorpion"]})
			M.IN.atkHeld = true
			M.IN.atkP = true
			wait = 50
		11:
			shot("20_fight")
			M.IN.skP = 1
			wait = 12
		12:
			shot("21_skill")
			M.IN.skP = 2
			wait = 14
		13:
			shot("22_skill2")
			M.IN.skP = 3
			wait = 20
		14:
			shot("23_skill3")
			M.IN.atkHeld = false
			for e in M.EN:
				e.hp = 0
				M.kill_enemy(e, true)
			wait = 60
		15:
			M.start_fight({"ks": ["zhao", "bandit"]})
			wait = 25
		16:
			shot("24_boss_card")
			wait = 120
		17:
			M.IN.atkHeld = true
			wait = 40
		18:
			shot("25_boss_fight")
			M.IN.atkHeld = false
			for e in M.EN:
				e.hp = 0
				M.kill_enemy(e, true)
			wait = 90
		19:
			if U.dl != null:
				U.close_dlg()
			U.open_menu()
			ti = 0
			wait = 4
		20:
			U.menu_tab = tabs[ti]
			U.render_menu()
			wait = 6
		21:
			shot("3%d_menu_%s" % [ti, tabs[ti]])
			ti += 1
			if ti < tabs.size():
				step = 19
			wait = 1
		22:
			U.close_menu()
			U.open_map()
			wait = 6
		23:
			shot("40_map")
			U.close_map()
			M.hurt_p(9999, M.P.x + 1, M.P.z)
			wait = 120
		24:
			shot("41_dead")
			U.hide_ov()
			M.retry()
			wait = 30
		25:
			U.show_end(D.ENDS[D.ENDS.keys()[0]][0], D.ENDS[D.ENDS.keys()[0]][1] + G.epilogue())
			wait = 30
		26:
			shot("42_end")
			get_tree().quit()
	step += 1

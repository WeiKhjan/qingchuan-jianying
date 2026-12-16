extends Node
## 悟道, 奇遇, the day that ends at sunset, and the record kept across journeys.
var M: Node
var fails := 0
var out := "res://tests/shots/"

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("/"):
			out = a + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	M = load("res://main.tscn").instantiate()
	add_child(M)
	run()

func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)

func fr(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func secs(t: float) -> void:
	await get_tree().create_timer(t).timeout

func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + n + ".png")

func _close() -> void:
	while G.U.dl != null:
		G.U.close_dlg()
	if G.U.state != "play":
		G.U.hide_ov()

func pick(i: int) -> void:
	G.U.finish_type()
	G.U.pick(G.U.dl.os[i])

func pick_t(s: String) -> bool:
	G.U.finish_type()
	for o in G.U.dl.os:
		if s in str(o.t):
			G.U.pick(o)
			return true
	return false

func has_opt(s: String) -> bool:
	if G.U.dl == null:
		return false
	return G.U.dl.nd.get("o", []).any(func(o): return s in str(o.t))

func kill_all() -> void:
	for e in M.EN:
		if not e.dead:
			e.hp = 0
			M.kill_enemy(e, true)

func npc_n(id: String) -> int:
	return M.NPCS.filter(func(n): return n.id == id).size()

func go(area: String, x: float, z: float) -> void:
	_close()
	M.load_area(area)
	M.P.x = x
	M.P.z = z
	await fr(20)

func run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Saga.META))
	Saga.meta = {}
	await fr(30)
	G.U._start(false)
	await fr(40)
	_close()
	G.S.f.intro = 1
	G.S.origin = "峨眉"
	# ---- 奇遇: four of ten, each in its own place
	ok(G.S.has("qy") and G.S.qy.size() == 4, "four meetings are rolled")
	for a in G.S.qy:
		ok(a in Saga.QY[G.S.qy[a]][2], "meeting " + str(G.S.qy[a]) + " is in one of its places")
	var a0: String = G.S.qy.keys()[0]
	var k0: String = G.S.qy[a0]
	_close()
	M.load_area(a0, "town")
	await fr(20)
	ok(npc_n("qy") == 1, "the meeting stands in " + a0)
	var who: Dictionary = M.NPCS.filter(func(n): return n.id == "qy")[0]
	ok(M.hyp(who.x - M.P.x, who.z - M.P.z) < 9.0, "near the way in")
	ok(M.npc_marked(who), "and is marked")
	M.P.x = who.x + 1.6; M.P.z = who.z + 1.6
	await fr(30)
	await shot("saga_1_meeting")
	# every meeting: each option runs, and the meeting is over afterwards
	G.S.silver = 500; G.S.pot = 3; G.S.al = 30
	for k in Saga.QY:
		var nd = Dlg.node("qy_" + k)
		ok(nd != null and nd.o.size() >= 2 and str(nd.t).length() > 10, "meeting " + k + " has a scene")
		for o in nd.o:
			G.S.f.erase("qy_" + k)
			G.S.silver = 500
			if o.has("f") and str(o.get("go", "")) == "qy_res":
				o.f.call()
				ok(G.truthy(G.S.f.get("qy_" + k)) and Saga._res.length() > 5, k + ": " + str(o.t))
	# the fights
	G.S.f.erase("qy_kuang")
	G.S.qy = {a0: "kuang"}
	_close()
	M.load_area(a0, "town")
	await fr(20)
	G.S.bhp = 5000; G.recalc(); G.heal_full()
	G.U.open_dlg("qy_kuang")
	await fr(5)
	pick(0)
	await fr(20)
	ok(M.fight != null and M.EN.size() >= 1 and M.EN[-1].elite, "比武狂人 fights as an elite")
	ok(npc_n("qy") == 0, "he leaves his spot to fight")
	var atk0: int = G.S.atk
	for e in M.EN:
		if not e.dead:
			e.hp = 0
			M.kill_enemy(e)
	await secs(2.5)
	ok(G.U.dl != null and G.U.dl.nd.n == "比武狂人" and G.S.atk >= atk0 + 1 and G.truthy(G.S.f.get("qy_kuang")), "beating him pays")
	_close()
	ok(Saga.here(a0) == "", "a finished meeting does not come back")
	# ---- 悟道
	var due0 := int(G.S.get("boon_due", 0))
	Saga.boss_down("jianpo")
	ok(int(G.S.get("boon_due", 0)) == due0, "剑魄 gives no choice (the journey ends there)")
	G.S.boon_due = 0
	_close()
	M.load_area("town")
	await fr(20)
	Saga.boss_down("zhao")
	ok(Saga.boon_due(), "a boss owes a choice")
	await secs(2.5)
	ok(G.U.dl != null and G.U.dl.nd.n == "悟道" and G.U.dl.nd.o.size() == 3, "the choice opens by itself: three ways")
	await fr(40)
	G.U.finish_type()
	await fr(10)
	await shot("saga_2_boon")
	var first: String = G.S.boon_opts[0]
	pick(0)
	await fr(5)
	ok(Saga.boon_n(first) == 1 and not Saga.boon_due(), "one is taken: " + first)
	await secs(2.0)
	ok(G.U.dl == null, "and it is not offered twice")
	G.S.boons = {}
	var hp0: int = G.S.bhp; Saga.take_boon("tiegu"); ok(G.S.bhp == hp0 + 30, "铁骨")
	var qi0: int = G.S.bqi; Saga.take_boon("juqi"); ok(G.S.bqi == qi0 + 25, "聚气")
	var a1: int = G.S.atk; Saga.take_boon("liren"); ok(G.S.atk == a1 + 3, "利刃")
	var c0: float = G.CRIT(); Saga.take_boon("lingxi"); ok(absf(G.CRIT() - c0 - 0.06) < 0.001, "灵犀")
	var d0: int = G.DEF(); Saga.take_boon("jinshen"); ok(G.DEF() == d0 + 3, "金身")
	var cd0: float = G.sk_cd("dash"); Saga.take_boon("jifeng"); ok(absf(G.sk_cd("dash") - cd0 * 0.9) < 0.001, "疾风")
	G.S.pot = 1; G.S.hp = 10; Saga.take_boon("huichun"); ok(G.S.pot == 3 and G.S.hp == G.S.mhp, "回春")
	Saga.take_boon("shizhan")
	G.S.hp = 100
	var k1 := int(Saga.st("kills"))
	var e1: Dictionary = M.spawn_enemy("bandit", M.P.x + 3, M.P.z)
	e1.hp = 0
	M.kill_enemy(e1)
	ok(G.S.hp > 100 and int(Saga.st("kills")) == k1 + 1, "嗜战 heals on a kill, and kills are counted")
	await fr(30)
	_close()
	G.U.open_menu()
	G.U.menu_tab = "c"
	G.U.render_menu()
	await fr(20)
	await shot("saga_3_hero")
	G.U.hide_ov()
	# ---- 一日
	ok(Saga.hour() == "辰时" and not Saga.dusk(), "the day starts in the morning")
	ok(not D.cond("town.exit.valley"), "the valley is shut without clues")
	G.S.st.t = Saga.DAY * 0.9
	await secs(4.0)
	ok(Saga.hour() == "酉时", "evening comes")
	await shot("saga_4_evening")
	G.S.st.t = Saga.DAY - 0.2
	await secs(1.0)
	ok(Saga.dusk() and Saga.hour() == "入夜", "the sun sets")
	ok(D.cond("town.exit.valley"), "sunset opens the valley")
	ok(G.quests()[0].t.begins_with("日已西沉"), "and the goal says so")
	await secs(6.0)
	await shot("saga_5_night")
	var nd2 = Dlg.node("jian")
	ok("夕阳" in nd2.t and nd2.o[0].go == "jianpo", "at night one jade opens the stele")
	ok(Dlg.node("jian").n == "剑魄", "then 剑魄 stands up")
	ok(D.cond("valley.trig.jian"), "the stele still calls you over")
	# ---- 名录
	G.S.al = 70
	G.S.st.kills = 120
	G.S.st.deaths = 0
	G.S.f.vboss = 1
	G.S.f.dusk = 0
	G.S.st.t = 600.0
	G.ending("seal")
	await secs(1.5)
	ok(G.U.state == "end", "the end screen shows")
	var m: Dictionary = Saga.rec()
	ok(m.ends == ["hero"] and m.origins == ["峨眉"] and int(m.runs) == 1, "the ending and the origin are kept")
	ok("sunset" in m.titles and "kills" in m.titles and "saint" in m.titles and "nodeath" in m.titles, "titles: " + str(m.titles))
	ok("百人斩" in G.U.endR.text and "？？？？" in G.U.endR.text, "the end screen lists them, the unseen hidden")
	await shot("saga_6_end")
	Saga.on_end("hero")
	ok(int(Saga.rec().runs) == 1, "one journey counts once")
	Saga.meta = {}
	ok(Saga.rec().ends == ["hero"], "the record is read back from the file")
	# a new journey keeps the record and starts the day again
	G.U.hide_ov()
	M.new_game()
	await fr(30)
	_close()
	ok(Saga.day_t() < 5.0 and not Saga.dusk() and G.S.get("boons", {}).is_empty(), "a new journey starts in the morning with nothing learned")
	ok(Saga.rec().ends == ["hero"], "and keeps the record")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Saga.META))
	print("DONE fails=", fails)
	get_tree().quit()

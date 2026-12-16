extends Node
## 出身 and the four further sects: 华山, 丐帮, 唐门, 昆仑 — their maps, how they treat
## a hero by name, their arts and 奥义.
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
	await fr(30)
	G.U._start(false)
	await fr(40)
	# ---- 出身
	ok(G.U.dl != null and G.U.dl.nd.n == "旁白", "new game opens the story")
	pick(0)
	await fr(5)
	pick(0)
	await fr(5)
	ok(G.U.dl != null and G.U.dl.nd.o.size() == 5, "five origins offered")
	await shot("origin")
	ok(pick_t("武当"), "武当 origin picked")
	await fr(5)
	ok(G.has("palm") and G.S.al == 8 and G.S.origin == "武当", "武当 origin: knows 太极拳, 侠义 +8")
	pick(0)
	await fr(5)
	pick(0)
	await fr(10)
	ok(G.truthy(G.S.f.get("intro")) and G.U.dl == null, "story reaches the town")
	G.S.hp = 99999.0
	G.S.mhp = 99999
	G.S.qi = 9999
	G.S.mqi = 9999
	G.S.lv = 5
	# 武当 origin still earns the token
	await go("mountain", 0, -12)
	ok(D.cond("mountain.npc.he.mark"), "鹤松真人 is still marked for a 武当 hero")
	G.S.f.spar = 2
	G.U.open_dlg("he")
	await fr(5)
	ok("道观" in G.U.dl.nd.t, "鹤松真人 greets his own")
	pick(0)
	await fr(5)
	ok(G.S.clues.has("token") and G.truthy(G.S.f.get("heZ")), "token given, 武当 settled")
	_close()
	ok(not D.cond("mountain.npc.he.mark") or G.sect_ready("武当"), "mark clears afterwards")
	# ---- every new map loads, with its people
	for q in [["huashan", "gu", -6, -2], ["beggar", "ge", -4, 4], ["tang", "tangqi", 0, 0], ["kunlun", "nie", 2, -4]]:
		await go(q[0], q[2], q[3])
		ok(npc_n(q[1]) == 1 and M.EN.is_empty(), q[0] + ": master there, nobody hostile")
		await fr(30)
		await shot("map_" + q[0])
	for q in [["temple", "huashan"], ["dock", "beggar"], ["firefly", "tang"], ["mountain", "kunlun"]]:
		ok(D.AREAS[q[0]].exits.any(func(e): return e.to == q[1]) and D.AREAS[q[1]].exits.any(func(e): return e.to == q[0]), q[0] + " <-> " + q[1])
	# ---- 华山: the trial
	await go("huashan", 0, -4)
	G.U.open_dlg("gu")
	await fr(5)
	ok("武当" in G.U.dl.nd.t, "顾长风 knows a 武当 hero")
	pick(0)
	await fr(20)
	ok(M.fight != null and M.EN.size() == 3 and G.S.f.hua == 1, "three disciples on the platform")
	kill_all()
	await fr(150)
	ok(G.U.dl != null and G.S.f.hua == 2, "trial won")
	pick(0)
	await fr(5)
	ok(G.has("guajian") and G.S.inv.has("b9"), "云台挂剑 and 华山青衫")
	_close()
	G.S.lv = 6
	G.U.open_dlg("gu")
	await fr(5)
	ok("落雁" in G.U.dl.nd.t, "second art offered at level 6")
	pick(0)
	await fr(5)
	ok(G.has("luoyan"), "落雁三叠 learned")
	_close()
	# ---- 丐帮
	await go("beggar", -4, 4)
	G.U.open_dlg("ge")
	await fr(5)
	ok(has_opt("交给我"), "葛三碗 asks for help")
	pick(0)
	await fr(20)
	ok(M.fight != null and M.EN.size() == 4, "the bullies turn up")
	kill_all()
	await fr(150)
	ok(G.S.f.gb == 2, "bullies gone")
	_close()
	G.U.open_dlg("ge")
	await fr(5)
	pick(0)
	await fr(5)
	ok(G.has("lianhua") and G.S.inv.has("h7"), "莲花落 and the felt hat")
	_close()
	G.U.open_dlg("ge")
	await fr(5)
	pick(0)
	await fr(5)
	ok(G.has("pofeng"), "泼风乱棍 learned")
	_close()
	# ---- 唐门: the price depends on the name
	await go("tang", 0, -6)
	G.S.silver = 500
	G.S.al = 40
	G.U.open_dlg("tangqi")
	await fr(5)
	ok(not has_opt("两") and has_opt("机关阵"), "唐门 will not sell to the righteous")
	_close()
	G.S.al = 0
	G.U.open_dlg("tangqi")
	await fr(5)
	ok(has_opt("付100两"), "100 两 for a stranger")
	_close()
	G.S.al = -40
	G.U.open_dlg("tangqi")
	await fr(5)
	ok(has_opt("付60两") and has_opt("抢"), "60 两 for the wicked, who may also rob")
	_close()
	G.S.al = 0
	G.U.open_dlg("tangqi")
	await fr(5)
	ok(pick_t("机关阵"), "trial chosen")
	await fr(20)
	ok(M.fight != null and M.EN.size() == 3, "puppets come out")
	kill_all()
	await fr(150)
	pick(0)
	await fr(5)
	ok(G.has("xingyu") and G.S.inv.has("a9"), "满天星雨 and 千机扣")
	_close()
	G.U.open_dlg("tangqi")
	await fr(5)
	pick(0)
	await fr(5)
	ok(G.has("jili"), "铁蒺藜阵 learned")
	_close()
	# ---- 昆仑
	await go("kunlun", 2, -6)
	G.U.open_dlg("nie")
	await fr(5)
	pick(0)
	await fr(20)
	ok(M.fight != null and M.EN.size() == 1 and M.EN[0].spar and npc_n("nie") == 0, "聂寒川 spars himself")
	kill_all()
	await fr(150)
	ok(G.S.f.kl == 2 and npc_n("nie") == 1, "won, and he stands there again")
	pick(0)
	await fr(5)
	ok(G.has("hanfeng") and G.S.inv.has("a10"), "雪岭寒锋 and 雪玉")
	_close()
	G.U.open_dlg("nie")
	await fr(5)
	pick(0)
	await fr(5)
	ok(G.has("binghe"), "冰河倒悬 learned")
	_close()
	# ---- the eight arts hit
	await go("town", 14, 14)
	for k in ["guajian", "luoyan", "lianhua", "pofeng", "xingyu", "jili", "hanfeng", "binghe"]:
		kill_all()
		await fr(10)
		M.P.x = 14; M.P.z = 14; M.P.face = 0.0
		M.P.cd = {}
		M.P.chain = null
		G.S.sk = [k]
		var e: Dictionary = M.spawn_enemy("brute", 14, 17)
		e.cd = 99.0
		await fr(30)
		var hp0: float = e.hp
		M.P.face = 0.0
		M.use_skill(0)
		var seen := {}
		for i in 330:
			await get_tree().process_frame
			if not e.dead:
				for sk in e.get("fx", {}):
					seen[sk] = 1
				if e.get("pz"):
					seen["poison"] = 1
			if i == 28 and k in ["luoyan", "binghe", "jili"]:
				await shot("art_" + k)
		ok(e.dead or e.hp < hp0, k + " hurts (" + str(hp0) + " -> " + str(e.hp) + ") " + str(seen.keys()))
	# ---- 奥义 of each new sect
	for q in [["guajian", "luoyan", "eagle"], ["lianhua", "pofeng", "monkey"], ["jili", "xingyu", "wasps"], ["hanfeng", "binghe", "wolf"]]:
		kill_all()
		await fr(60)
		M.P.x = 14; M.P.z = 14; M.P.face = 0.0
		M.P.cd = {}
		M.P.chain = null
		G.S.sk = [q[0], q[1]]
		var e2: Dictionary = M.spawn_enemy("brute", 14, 18)
		e2.cd = 99.0
		await fr(30)
		M.use_skill(0)
		for i in 200:
			await get_tree().process_frame
			if M.P.cast == null and i > 20:
				break
		M.P.face = 0.0
		M.use_skill(1)
		var got := false
		for i in 60:
			await get_tree().process_frame
			if M.fx_sp.items.any(func(it): return it.get("kind", "") == q[2]):
				got = true
				if i > 12:
					break
		await shot("ao_" + q[2])
		ok(got and M.P.get("ao") != null, "奥义 " + q[2])
		await fr(120)
	kill_all()
	# ---- the wicked are met with steel
	G.S.al = -40
	G.S.f.erase("hua")
	G.S.known.erase("guajian"); G.S.known.erase("luoyan")
	await go("huashan", -20, 0)
	M.P.x = 0; M.P.z = -6
	await fr(30)
	ok(G.U.dl != null and has_opt("正合我意"), "顾长风 stops an evil hero at the platform")
	pick(0)
	await fr(30)
	_close()
	ok(M.fight != null and M.EN.any(func(e): return e.k == "gu"), "the master fights")
	await fr(140)
	await shot("gu_fight")
	kill_all()
	await fr(150)
	ok(G.S.f.get("hua") == 9, "华山 is now an enemy")
	_close()
	await go("huashan", -24, 0)
	ok(npc_n("gu") == 0 and M.SPAWNS.any(func(s): return D.cond(s.ck)), "the sect is gone from the platform; its disciples hunt you")
	var txt := ""
	for qq in G.quests():
		txt += qq.t + "\n"
	ok("华山结下了死仇" in txt and "丐帮的武学" in txt, "goals list the sects")
	ok("华山：论剑台空了" in G.epilogue() and "丐帮：破庙" in G.epilogue(), "epilogue lines")
	# 豆子's friend needs no errand
	G.S.al = 10
	G.S.f.erase("gb")
	G.S.known.erase("lianhua")
	G.S.f.dou = "kind"
	await go("beggar", -4, 4)
	G.U.open_dlg("ge")
	await fr(5)
	ok("豆子" in G.U.dl.nd.t and G.S.f.gb == 2, "葛三碗 has heard of you from 豆子")
	_close()
	print("DONE fails=", fails)
	get_tree().quit()

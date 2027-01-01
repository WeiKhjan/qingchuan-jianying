extends Node
## 首领三重 and 精英 traits. Pass a folder after -- for pictures.
var M: Node
var fails := 0
var out := ""

func ok(c: bool, m: String) -> void:
	print(("PASS " if c else "FAIL ") + m)
	if not c:
		fails += 1

func frames(n: int) -> void:
	for i in n:
		if G.U.dl != null:
			G.U.close_dlg()
		await get_tree().process_frame

func shot(n: String) -> void:
	if out != "":
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out + "/" + n + ".png")

func wipe() -> void:
	for e in M.EN:
		e.ch.queue_free()
	M.EN.clear()
	M.TELE.clear()

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size():
		out = a[0]
	M = load("res://main.tscn").instantiate()
	add_child(M)
	await frames(30)
	G.U._start(false)
	await frames(60)
	M.load_area("bamboo")
	await frames(40)
	for k in ["t_exe", "t_fx", "t_done", "t_atk", "t_dg", "t_sk", "t_pf", "t_ao"]:
		G.S.f[k] = 1
	G.S.hp = 100000.0
	G.S.mhp = 100000
	M.P.x = 0.0; M.P.z = 0.0

	for bk in ["he", "zhao", "huo", "liu"]:
		wipe()
		M.P.x = 0.0; M.P.z = 0.0
		var b: Dictionary = M.spawn_enemy(bk, 5.0, 0.0, {})
		b.born = 0.0
		var n0: int = b.d.atks.size()
		await frames(5)
		ok(b.stage == 1, bk + ": starts in the first stage")
		M.hit_e(b, b.mhp * 0.45, 0, 1, 0, false, {"exact": true})
		await frames(25)
		ok(b.stage == 2 and b.d.atks.size() == n0 + 2, bk + ": second stage at 60% with a new move (" + str(b.d.atks[-1].ty) + ")")
		var hp: int = b.hp
		M.hit_e(b, 50, 0, 1, 0, false, {"exact": true})
		ok(b.hp == hp, bk + ": cannot be hurt while it gathers itself")
		await frames(80)
		# make it use the new move
		var nw: Dictionary = b.d.atks[-1]
		b.d.atks = [nw]
		b.cd = 0.0; b.spCd = 0.0; b.st = "chase"; b.stun = 0.0
		M.P.x = b.x - 3.0; M.P.z = b.z
		var hp0: float = G.S.hp
		var saw := false
		var t := 0
		while t < 500:
			await frames(1)
			t += 1
			M.P.x = b.x - 3.0; M.P.z = b.z
			var last: bool = b.st == "wind" and b.t < 0.1
			M.P.inv = 0.0 if last or saw else 1.0
			if last and not saw:
				saw = true
				hp0 = G.S.hp
				await shot("b_" + bk + "_2")
			elif saw and b.st != "wind":
				break
		ok(saw and G.S.hp < hp0, bk + ": the new move is warned and lands if you stand in it")
		b.iv = 0.0
		M.hit_e(b, b.hp - b.mhp * 0.25, 0, 1, 0, false, {"exact": true})
		await frames(25)
		ok(b.stage == 3 and b.d.atks[-1].ty == "nova" and b.d.atks.any(func(x): return x.ty == "summon"), bk + ": third stage at 30% adds the burst")
		await frames(10)
		if bk == "he":
			await shot("b_he_3")
		await frames(70)

	# elites
	wipe()
	M.P.x = 0.0; M.P.z = 0.0
	var e: Dictionary = M.spawn_enemy("bandit", 4.0, 0.0, {"elite": true, "trait": "armor"})
	ok(e.trait == "armor" and e.shell and str(e.d.n).contains("【甲】"), "an armoured elite is named for it (" + e.d.n + ")")
	var h0: int = e.hp
	M.hit_e(e, 100, 0, 1, 0, false, {"exact": false, "sk": ""})
	var cut: int = h0 - e.hp
	ok(cut < 80, "its armour turns most of a blow (" + str(cut) + " of 100)")
	M.daze(e)
	ok(not e.shell, "winding it breaks the armour")
	wipe()
	e = M.spawn_enemy("bandit", 4.0, 0.0, {"elite": true, "trait": "swift"})
	ok(e.spk > 1.2 and e.cdk < 0.8, "a swift elite moves and strikes faster")
	wipe()
	e = M.spawn_enemy("bandit", 4.0, 0.0, {"elite": true, "trait": "rage"})
	e.born = 0.0
	var d0: int = e.d.atks[0].d
	e.hp = int(e.mhp * 0.3)
	await frames(40)          # past the pause a heavy blow makes
	ok(e.raged and e.d.atks[0].d > d0, "a raging elite turns at low health")
	wipe()
	e = M.spawn_enemy("bandit", 2.0, 0.0, {"elite": true, "trait": "fire"})
	e.born = 0.0; e.cd = 99.0
	G.S.hp = 1000.0; G.S.mhp = 1000
	M.P.x = 2.0; M.P.z = 0.0
	await frames(2)
	G.S.hp = 1000.0
	var t2 := 0
	while t2 < 300 and G.S.hp >= 1000:
		await frames(1)
		t2 += 1
		M.P.x = e.x; M.P.z = e.z + 0.3; M.P.inv = 0.0
	ok(M.HAZ.size() > 0, "a fire elite leaves pools (" + str(M.HAZ.size()) + ")")
	ok(G.S.hp < 1000, "standing in one burns")
	await shot("e_fire")
	print("DONE fails=" + str(fails))
	await A.drain()
	get_tree().quit()

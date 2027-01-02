extends Node
## 拳拳到肉: tougher foes, the 气绝 bar and 处决, 拼招, attack turns.
## Pass a folder after -- to save pictures of the finisher.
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
	for k in ["t_exe", "t_fx", "t_done", "t_atk", "t_dg", "t_sk", "t_pf"]:
		G.S.f[k] = 1
	G.S.hp = 9999.0
	G.S.mhp = 9999
	M.P.x = 0.0
	M.P.z = 0.0

	wipe()
	var e: Dictionary = M.spawn_enemy("bandit", 2.0, 0.0, {})
	e.born = 0.0
	ok(e.mhp == int(round(D.ED.bandit.hp * 2.5)), "a bandit has 2.5x the health (" + str(e.mhp) + ")")
	var b: Dictionary = M.spawn_enemy("zhao", 30.0, 30.0, {"spar": true})
	ok(b.mhp == int(round(D.ED.zhao.hp * 1.6)), "a sparring master has 1.6x (" + str(b.mhp) + ")")
	b.ch.queue_free(); M.EN.erase(b)

	# blows fill the 气绝 bar, then the foe reels
	var n := 0
	while e.daze <= 0 and not e.dead and n < 40:
		M.hit_e(e, 6, 0, 1, 0, false, {"sk": "sword"})
		n += 1
	ok(e.daze > 0 and not e.dead, "the bar fills and the foe reels after " + str(n) + " blows (hp " + str(e.hp) + "/" + str(e.mhp) + ")")
	await frames(20)
	ok(e.daze > 0 and e.st == "chase", "it stays helpless")
	await shot("1_daze")
	# 处决
	M.P.x = 0.0; M.P.z = 0.0; e.x = 2.2; e.z = 0.0
	M.press_atk()
	ok(M.P.exe == null, "no 处决 on the rank and file")
	await frames(40)
	# only elites and bosses can be finished
	M.P.atk = -1
	e.elite = true
	e.hp = e.mhp
	e.daze = 0.0
	M.daze(e)
	M.P.x = 0.0; M.P.z = 0.0; e.x = 2.2; e.z = 0.0
	M.press_atk()
	ok(M.P.exe != null and M.CAMX != null and G.U.cut != null, "pressing attack starts a 处决 with its close-up")
	var t := 0
	while M.P.exe != null and t < 600:
		await frames(1)
		t += 1
		if M.P.exe != null and M.P.exe.n == 1 and t % 3 == 0 and out != "" and not FileAccess.file_exists(out + "/2_exec_a.png"):
			await shot("2_exec_a")
		if M.P.exe != null and M.P.exe.n == 3 and out != "" and not FileAccess.file_exists(out + "/3_exec_b.png"):
			await shot("3_exec_b")
	ok(M.P.exe == null and e.hp < e.mhp * 0.7, "the 处决 ends and the elite has lost a third (" + str(t) + " frames)")
	e.ch.queue_free(); M.EN.erase(e)
	await frames(40)
	ok(M.CAMX == null and G.U.cut == null and absf(M.cam.rotation) < 0.01, "the camera comes back")

	# a boss only loses a chunk
	wipe()
	b = M.spawn_enemy("zhao", 2.5, 0.0, {})
	b.born = 0.0
	M.daze(b)
	var hp0: int = b.hp
	M.P.x = 0.0; M.P.z = 0.0
	M.press_atk()
	t = 0
	while M.P.exe != null and t < 600:
		await frames(1)
		t += 1
	ok(b.long and not b.dead and absf(float(hp0 - b.hp) / b.mhp - 0.05) < 0.01, "a boss loses a chunk, not its life (" + str(hp0) + " -> " + str(b.hp) + ")")
	ok(b.daze <= 0 and b.sg == 0.0, "and is on its feet again")

	# 拼招
	wipe()
	e = M.spawn_enemy("bandit", 0.0, 1.6, {})
	e.born = 0.0
	M.P.x = 0.0; M.P.z = 0.0; M.P.face = 0.0; M.P.inv = 0.0
	e.face = PI
	var hp1: float = G.S.hp
	M.P.swT = M.now
	M.exec_atk(e, D.ED.bandit.atks[0])
	ok(G.S.hp == hp1 and e.stun > 0.5 and e.sg > 0, "a swing thrown as the blow lands turns it aside")
	await frames(30)
	e.x = 0.0; e.z = 1.6; e.face = PI; e.stun = 0.0
	M.P.x = 0.0; M.P.z = 0.0; M.P.inv = 0.0; M.P.swT = -9.0
	M.exec_atk(e, D.ED.bandit.atks[0])
	ok(G.S.hp < hp1, "without it the blow lands")

	# only two strike at once
	wipe()
	G.S.hp = 9999.0
	for i in 6:
		var f: Dictionary = M.spawn_enemy("bandit", cos(i) * 1.8, sin(i) * 1.8, {})
		f.born = 0.0
		f.cd = 0.0
	var most := 0
	for i in 240:
		await frames(1)
		M.P.inv = 1.0
		var c := 0
		for f in M.EN:
			if not f.dead and (f.st == "wind" or f.dash != null):
				c += 1
		most = maxi(most, c)
	ok(most >= 1 and most <= 3, "six foes take turns: at most " + str(most) + " wound up at once")
	wipe()
	print("DONE fails=", fails)
	get_tree().quit()

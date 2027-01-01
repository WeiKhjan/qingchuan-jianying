extends Node
## 奥义: two arts of a sect in a row call the sect's spirit.
## Pass a folder after -- to save a picture of each spirit.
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

func ready_up() -> void:
	var t := 0
	while (M.P.cast != null or M.P.exe != null) and t < 400:
		await frames(1)
		t += 1
	M.P.cd = {}
	G.S.qi = G.S.mqi
	M.P.x = 0.0; M.P.z = 0.0; M.P.face = PI * 0.5

func _ready() -> void:
	preload("res://scripts/arts.gd").any_weapon = true      # the arts themselves are on trial here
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
	G.S.hp = 500.0
	G.S.mhp = 1000
	G.S.mqi = 999
	for k in D.SK:
		if not G.S.sl.has(k):
			G.S.sl[k] = {"lv": 1, "xp": 0}

	var i := 0
	for sect in D.SECT_ART:
		var arts: Array = D.SECT_ART[sect]
		G.S.sk = [arts[0], arts[1]]
		G.U.build_hud() if G.U.has_method("build_hud") else null
		wipe()
		await ready_up()
		M.P.chain = null; M.P.ao = null
		var es := []
		for p in [[3.5, 0.0], [5.0, 1.2], [4.2, -1.3]]:
			var e: Dictionary = M.spawn_enemy("bandit", p[0], p[1], {})
			e.born = 0.0; e.cd = 99.0
			e.hp = 5000; e.mhp = 5000; e.sgm = 99999.0
			es.append(e)
		await frames(3)
		M.use_skill(0)
		ok(M.P.ao == null and M.P.chain != null and M.P.chain.sect == sect, sect + ": the first art opens the window")
		ok(M.ao_ready(arts[1]) > 0 and M.ao_ready(arts[0]) == 0.0, sect + ": the partner art is marked ready, the same art is not")
		await ready_up()
		for e in es:
			e.x = 3.5 + es.find(e) * 0.8; e.z = (es.find(e) - 1) * 1.2; e.hp = 5000; e.fx = {} if typeof(e.fx) == TYPE_DICTIONARY else e.fx
		if i == 0:
			await shot("0_ready")
		M.use_skill(1)
		ok(M.P.ao != null and M.P.ao.k == arts[1] and M.CAMX != null and G.U.cut != null, sect + ": the second art becomes an 奥义 with its close-up")
		if i == 1:
			await frames(9)
			await shot("0_cutin")
		var hp0 := 0
		for e in es:
			hp0 += e.hp
		var t := 0
		var snapped := false
		var early := false
		while t < 150:
			await frames(1)
			t += 1
			for it in M.fx_sp.items:
				if it.k == "spirit" and not early and it.l / it.m < 0.8:
					early = true
					await shot("e%d_%s" % [i + 1, M.AO[sect][1]])
				if it.k == "spirit" and not snapped and it.l / it.m < 0.6:
					snapped = true
					await shot("%d_%s" % [i + 1, M.AO[sect][1]])
		var hp1 := 0
		for e in es:
			hp1 += e.hp
		ok(snapped, sect + ": the spirit " + M.AO[sect][0] + " appeared")
		ok(hp1 < hp0 or sect == "恒山", sect + ": it hurt the foes (" + str(hp0 - hp1) + ")")
		i += 1

	# a slow second art is an ordinary cast
	G.S.sk = ["palm", "liuyun"]
	await ready_up()
	M.P.chain = null; M.P.ao = null
	M.use_skill(0)
	await ready_up()
	M.now += 6.0
	M.use_skill(1)
	ok(M.P.ao == null, "after the window closes the next art is an ordinary one")
	# 奥义 hits harder
	wipe()
	await ready_up()
	var d: Dictionary = M.spawn_enemy("bandit", 2.0, 0.0, {})
	d.hp = 100000; d.mhp = 100000; d.sgm = 9e9
	M.P.ao = null
	seed(7)
	var h0: int = d.hp
	for j in 40:
		M.hit_e(d, 100, 0, 1, 0, false, {"sk": "fuhu", "exact": true})
	var plain: int = h0 - d.hp
	M.P.ao = {"k": "fuhu", "t": M.now + 99}
	h0 = d.hp
	for j in 40:
		M.hit_e(d, 100, 0, 1, 0, false, {"sk": "fuhu", "exact": true})
	var strong: int = h0 - d.hp
	ok(absf(float(strong) / plain - 1.5) < 0.12, "奥义 blows hit half again as hard (%d vs %d)" % [strong, plain])
	print("DONE fails=" + str(fails))
	get_tree().quit()

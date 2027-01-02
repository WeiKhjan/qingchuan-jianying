extends Node
## 属性异常: checks the status rules, then lines up one foe per status for a screenshot
## (pass a path after -- to save it).
var M: Node
var fails := 0
var shot_to := ""

func ok(c: bool, m: String) -> void:
	print(("PASS " if c else "FAIL ") + m)
	if not c:
		fails += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func secs(s: float) -> void:
	var el := 0.0
	while el < s:
		if G.U.dl != null:
			print("closing a dialogue: ", G.U.dl.get("id", "?") if G.U.dl is Dictionary else "?")
			G.U.close_dlg()
		await get_tree().process_frame
		el += get_process_delta_time()

func _wipe() -> void:
	for e in M.EN:
		e.ch.queue_free()
	M.EN.clear()

func fresh(ks: Array) -> Array:
	_wipe()
	var out := []
	var i := 0
	for k in ks:
		var e: Dictionary = M.spawn_enemy(k, 3.0 + i * 2.2, 3.0, {})
		e.hp = 5000
		e.mhp = 5000
		e.born = 0.0
		out.append(e)
		i += 1
	return out

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size():
		shot_to = a[0]
	M = load("res://main.tscn").instantiate()
	add_child(M)
	await frames(30)
	G.U._start(false)
	await frames(60)
	G.U.close_dlg()
	M.load_area("bamboo")
	await frames(30)
	for i in 200:
		if G.U.dl == null and not M.transit and G.U.state == "play":
			break
		if G.U.dl != null:
			G.U.close_dlg()
		await frames(2)
	print("state ", G.U.state, " dl ", G.U.dl != null, " transit ", M.transit)
	G.S.hp = 99999.0
	G.S.mhp = 99999
	M.P.x = 0.0
	M.P.z = 0.0

	# 寒霜 x3 freezes; a heavy blow shatters
	var es := fresh(["bandit", "bandit", "bandit"])
	var e: Dictionary = es[0]
	M.afflict(e, "chill", 4.0)
	ok(e.fx.has("chill") and e.fx.chill.n == 1, "chill stacks")
	M.afflict(e, "chill", 4.0)
	M.afflict(e, "chill", 4.0)
	ok(e.fx.has("freeze") and not e.fx.has("chill"), "three chills freeze")
	var x0: float = e.x
	await secs(0.5)
	ok(e.fx.has("freeze") and absf(e.x - x0) < 0.3, "frozen foe holds still")
	var hp0: int = e.hp
	var d: int = M.hit_e(e, 10, 2, 1, 0, true, {"sk": ""})
	ok(not e.fx.has("freeze") and d > 17, "heavy blow shatters (" + str(d) + ")")

	# 中毒 + 灼烧 = 毒爆, poison spreads
	es = fresh(["bandit", "bandit", "bandit"])
	M.afflict(es[0], "poison", 5.0, 4.0)
	ok(es[0].fx.has("poison"), "poisoned")
	M.afflict(es[0], "burn", 4.0, 3.0)
	ok(not es[0].fx.has("poison") and es[1].fx.has("poison"), "fire on poison bursts and spreads")
	ok(es[0].hp < 5000, "toxic burst hurts")

	# 灼烧 on 寒霜 = 冰火
	es = fresh(["bandit"])
	M.afflict(es[0], "chill", 4.0)
	M.afflict(es[0], "burn", 4.0, 3.0)
	ok(not es[0].fx.has("chill") and es[0].hp < 5000, "fire on cold makes steam")
	hp0 = es[0].hp
	var n0: float = M.now
	print("before ", es[0].fx, " ", es[0].hp)
	await secs(1.2)
	print("after ", es[0].fx, " ", es[0].hp, " now+", M.now - n0, " st ", G.U.state, " dl ", G.U.dl != null, " stopT ", M.P.hold)
	ok(es[0].hp < hp0, "burn ticks")

	# 流血 stacks to 3; 破甲 adds damage
	es = fresh(["bandit", "bandit"])
	for i in 5:
		M.afflict(es[0], "bleed", 4.0, 2.0)
	ok(es[0].fx.bleed.n == 3, "bleed stacks to three")
	var scorp := fresh(["scorpion"])
	M.afflict(scorp[0], "bleed", 4.0, 2.0)
	ok(not scorp[0].fx.has("bleed"), "scorpions do not bleed")
	es = fresh(["bandit", "bandit"])
	M.afflict(es[1], "break", 6.0)
	var tot0 := 0
	var tot1 := 0
	for i in 20:
		tot0 += M.hit_e(es[0], 20, 0, 1, 0, false, {"sk": ""})
		tot1 += M.hit_e(es[1], 20, 0, 1, 0, false, {"sk": ""})
	ok(tot1 > tot0 * 1.15, "break takes more damage (" + str(tot0) + " vs " + str(tot1) + ")")

	# arts bring their status through hit_e
	es = fresh(["bandit", "bandit"])
	M.hit_e(es[0], 5, 0, 1, 0, false, {"sk": "palm"})
	ok(es[0].fx.has("stun"), "降龙 palm stuns")
	M.hit_e(es[1], 5, 0, 1, 0, false, {"sk": "zhi"})
	ok(es[1].fx.has("seal"), "finger seals")

	# bosses: shorter control, then a spell of immunity
	var bs := fresh(["zhao"])
	var b: Dictionary = bs[0]
	M.afflict(b, "stun", 2.0)
	ok(b.fx.has("stun") and b.fx.stun.t <= 0.81, "boss control is shorter")
	await secs(1.0)
	ok(not b.fx.has("stun") and b.immune > 0, "boss shakes it off and resists")
	M.afflict(b, "freeze", 2.0)
	ok(not b.fx.has("freeze"), "boss resists while immune")
	ok(M.fx_of("arc") == "chill" and M.fx_of("dupalm") == "poison" and M.fx_of("sword") == "", "arts page lookup")

	# the line-up for the picture
	var ks := ["bandit", "bandit", "bandit", "bandit", "bandit", "bandit", "bandit", "brute"]
	var kinds := ["freeze", "stun", "seal", "burn", "poison", "bleed", "chill", "break"]
	_wipe()
	var row := []
	for i in ks.size():
		var f: Dictionary = M.spawn_enemy(ks[i], -6.3 + i * 1.8, 2.5, {})
		f.hp = 5000; f.mhp = 5000; f.born = 0.0; f.hpshow = true
		row.append(f)
	M.P.x = 0.0
	M.P.z = -1.0
	for t in 90:
		for i in row.size():
			var f: Dictionary = row[i]
			f.x = -6.3 + i * 1.8
			f.z = 2.5
			f.face = 0.0
			f.hp = 5000
			var k: String = kinds[i]
			if not f.fx.has(k):
				f.immune = 0.0
				if k == "chill":
					M.afflict(f, k, 60.0); M.afflict(f, k, 60.0)
				else:
					M.afflict(f, k, 60.0, 0.01)
			f.fx[k].t = 60.0
			if f.fx.has("bleed"): f.fx.bleed.n = 2
		await get_tree().process_frame
	if shot_to != "":
		await frames(2)
		get_viewport().get_texture().get_image().save_png(shot_to)
		print("shot ", shot_to)
		# and the arts page with its status lines
		G.S.sk = ["arc", "palm", "tide", "dupalm"]
		for k in G.S.sk:
			G.S.sl[k] = {"lv": 3, "xp": 0}
		if G.U.dl != null:
			G.U.close_dlg()
		G.U.open_menu()
		await frames(4)
		G.U.menu_tab = "s"
		G.U.render_menu()
		await frames(20)
		get_viewport().get_texture().get_image().save_png(shot_to.replace(".png", "_arts.png"))
	print("DONE fails=", fails)
	get_tree().quit()

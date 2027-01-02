extends Node
## Skills answer only to their own weapon, every sect sets out with the right one, and
## bosses met in earnest fight like it. No relay needed.
const Arts := preload("res://scripts/arts.gd")
var M: Node
var fails := 0
var n := 0
func ok(c: bool, s: String) -> void:
	print(("ok   " if c else "FAIL ") + s)
	n += 1
	if not c: fails += 1
func frames(k: int) -> void:
	for i in k: await get_tree().process_frame

func check_bars() -> void:
	var original: Dictionary = G.S
	G.S = G.fresh()
	var data: Dictionary = G.S
	data.inv.append_array(["w17", "w18", "w30", "w28"])
	data.known = ["dash", "lie", "bell", "gui", "arc", "palm", "hanfeng", "lianzhu", "chuanyun"]
	# A legacy save with bindings from three different weapons.
	data.sk = ["arc", "dash", "lianzhu", "tide"]
	data.known.append("tide")
	data.erase("art_bars")
	ok(G.save(), "write the bar")
	G.load_save()
	ok(G.has_save, "reload the bar")
	data = G.S
	ok(data.sk == ["arc", "dash", "palm", "hanfeng"], "old bindings keep their order and fill incompatible slots")
	G.slot_art("bell", 2)
	G.slot_art("chuanyun", 0)
	ok(data.sk == ["arc", "dash", "bell", "hanfeng"], "a sword layout rejects bow skills")
	M.P.cd["bell"] = 2.0
	M.IN.skP = 2
	G.U.cycle_wep()
	ok(M.IN.skP == -1, "a queued slot does not cast the replacement skill")
	ok(G.wc_cur() == "bow" and data.sk == ["dash", "lianzhu", "chuanyun", "lie"], "quick swap prioritises learned bow skills")
	ok(G.U.SKB.map(func(b): return b.k) == data.sk, "the on-screen skills follow the weapon")
	G.slot_art("chuanyun", 0)
	G.unslot_art("lie")
	G.equip("w18")
	ok(data.sk == ["chuanyun", "lianzhu", "dash"], "a bow upgrade preserves the chosen order and free slot")
	G.learn("star")
	ok(not data.sk.has("star") and G.has("star"), "an off-weapon lesson stays in the journal")
	G.equip("w30")
	ok(data.sk == ["dash", "star", "lie", "bell"], "the new spear art appears with a spear")
	G.equip("w28")
	ok("hanfeng" in data.sk and "tide" in data.sk and not "star" in data.sk, "a blade can share sword and glaive arts")
	ok(M.P.cd.get("bell") == 2.0, "swapping weapons preserves cooldowns")
	M.P.cd.clear()
	ok(G.save(), "write the bar")
	G.load_save()
	ok(G.has_save, "reload the bar")
	G.equip("w0")
	ok(G.S.sk == ["arc", "dash", "bell", "hanfeng"], "the sword layout survives saving and reloading")
	G.equip("w17")
	ok(G.S.sk == ["chuanyun", "lianzhu", "dash"], "the bow layout is independent after reload")
	for family in Arts.STARTER:
		var roster := {"known": D.SK.keys(), "art_bars": {}}
		var bar := Arts.bar_for(roster, family, D.SK)
		ok(bar.size() == 4 and bar[0] == "dash" and bar.all(func(k): return Arts.fits(k, family)), "%s auto-selects usable skills" % family)
	G.S = original
	G.equip("w0")

func _ready() -> void:
	M = load("res://main.tscn").instantiate()
	add_child(M)
	await frames(30)
	G.U._start(false)
	await frames(30)
	G.U.close_dlg()
	M.load_area("town")
	await frames(20)
	var S: Dictionary = G.S
	S.bhp = 5000; G.recalc()
	check_bars()
	for k in Arts.WIELD:
		ok(D.SK.has(k) and Arts.wield(k).all(func(w): return D.WC.has(w)), "%s is an art and asks for a real weapon" % k)
	for w in Arts.STARTER:
		var id: String = Arts.STARTER[w]
		ok(D.EQ.has(id) and G.wc_of(id) == w and not D.EQ[id].has("price"), "%s is the plain %s" % [id, w])
	for sec in Arts.SECT_WC:
		ok((D.SECT_ART[sec] as Array).all(func(k): return Arts.fits(k, Arts.SECT_WC[sec])), "%s: one weapon serves all its arts" % sec)
	for o in M.Dlg.ORIGIN if M.get("Dlg") else {}:
		var art := str(M.Dlg.ORIGIN[o][1])
		ok(art == "" or Arts.fits(art, Arts.SECT_WC.get(o, "sword")), "%s can use its first art at once" % o)
	for w in Arts.STARTER:
		var id: String = Arts.STARTER[w]
		if not S.inv.has(id): S.inv.append(id)
		G.equip(id)
		var wrong := []
		for k in Arts.WIELD:
			if not S.known.has(k): S.known.append(k)
			S.sk = [k]
			M.P.cd = {}; M.P.st2 = null; M.P.charge = null
			S.qi = float(S.mqi)
			S.hp = float(S.mhp)
			M.P.dead = false; M.P.dash = null; M.P.cast = null; M.P.roll = 0.0; M.P.atk = -1
			M.use_skill(0, 1.0)
			var out: bool = M.P.cd.has(k) or float(S.qi) < float(S.mqi) or M.P.charge != null or M.busy()
			if out != (w in Arts.wield(k)): wrong.append(k)
			if out:
				var end: float = M.now + 4.0
				await frames(1)
				while M.busy() and M.now < end:
					await frames(1)
		ok(wrong.is_empty(), "%s: only its own arts come out %s" % [w, wrong])
	S.inv = ["w0"]; G.equip("w0"); S.known = ["dash"]; S.sk = ["dash"]
	G.learn("star")
	ok(S.inv.has("w30"), "the first spear art comes with a spear")
	G.learn("qianxing")
	ok(S.inv.count("w30") == 1, "and the next with no second one")
	G.sect_arm("少林")
	ok(S.eq.wep == "w31", "a sect's disciple has its weapon in hand")
	if G.U.dl != null: G.U.close_dlg()
	M.pending_dlg = null
	G.U.lessons.clear()
	if G.U.state != "play": G.U.hide_ov()
	S.hp = float(S.mhp); M.P.dead = false
	for e in M.EN.duplicate(): M.EN.erase(e); e.ch.queue_free()
	for k in D.ED:
		if not G.truthy(D.ED[k].get("boss", 0)): continue
		var e: Dictionary = M.spawn_enemy(k, 30, 30, {"quiet": true})
		var s: Dictionary = M.spawn_enemy(k, 30, 30, {"quiet": true, "spar": true})
		ok(e.mvp and not s.mvp and e.mhp >= s.mhp * 2, "%s: %d health in earnest, %d in a bout" % [k, e.mhp, s.mhp])
		for x in [e, s]: M.EN.erase(x); x.ch.queue_free()
	# ---- minutes in the beating, for a hero of any skill; but not where a wave sets its strength
	S.diff = 1
	var plain: Dictionary = M.spawn_enemy("zhao", 30, 30, {"quiet": true})
	var sl: Dictionary = S.sl
	S.sl = {}
	for k in S.sk + [G.wc_cur()]: S.sl[k] = {"lv": 8, "xp": 0}
	var trained: Dictionary = M.spawn_enemy("zhao", 30, 30, {"quiet": true})
	S.sl = sl
	var shade: Dictionary = M.spawn_enemy("zhao", 30, 30, {"quiet": true, "hp_mul": 1.0})
	ok(plain.long and trained.mhp > plain.mhp * 1.3 and not shade.long and shade.mhp * 3 < plain.mhp, "an MVP has %d, %d against a trained hero, %d as a shade" % [plain.mhp, trained.mhp, shade.mhp])
	ok(plain.sgm < plain.mhp * 0.1 and plain.grit < plain.mhp * 0.04, "and is still winded and broken now and then")
	ok(plain.intensity == 1 and shade.intensity == 0, "a cave has its own pace")
	ok(M.top_blow(plain.d) > M.top_blow(shade.d), "stronger story attacks without shortening the warning")
	ok(is_equal_approx(plain.d.atks[0].w, shade.d.atks[0].w), "the same warning window")
	for x in [plain, trained, shade]: M.EN.erase(x); x.ch.queue_free()
	var last_blow := 0.0
	for tier in 3:
		S.diff = tier
		var tired: Dictionary = M.spawn_enemy("he", 30, 30, {"quiet": true})
		S.hp = int(S.mhp * 0.2)
		var blow: float = M.top_blow(tired.d)
		ok(tired.intensity == tier and blow > last_blow, "tier %d top blow %d" % [tier, blow])
		last_blow = blow
		M._boss_stage(tired)
		var fraction := float(S.hp) / float(S.mhp)
		ok(absf(fraction - float([0.55, 0.40, 0.30][tier])) < 0.02, "tier %d phase change leaves %.2f health" % [tier, fraction])
		if tier > 0:
			ok(M.pick_atk(tired, 9.0).ty != "spirit" and M.pick_atk(tired, 6.0).ty == "spirit", "wait for the crane to be in range")
		M.EN.erase(tired)
		tired.ch.queue_free()
	S.diff = 1
	M.slowT = 0.0
	M.P.kx = 0.0; M.P.kz = 0.0
	var z: Dictionary = M.spawn_enemy("zhao", M.P.x + 9.0, M.P.z, {"quiet": true})
	z.born = 0.0; z.farT = 1.95; z.cd = 0.3; z.d.atks = []
	var end2: float = M.now + 0.6
	while M.now < end2:
		await frames(1)
	ok(M.hyp(z.x - M.P.x, z.z - M.P.z) < 5.0, "a boss kept away leaps in (%.1f m)" % M.hyp(z.x - M.P.x, z.z - M.P.z))
	await A.drain()
	print("WIELD %s: %d checks, %d failed" % ["FAILED" if fails else "PASSED", n, fails])
	get_tree().quit(1 if fails else 0)

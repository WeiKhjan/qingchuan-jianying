extends Node
## Skills answer only to their own weapon, every sect sets out with the right one, and
## bosses met in earnest fight like it.
## Run like arts_t.gd: -- --quality=0 --run=res://tests/wield_t.gd
var fails := 0
var m; var W; var hero; var st
func ok(c: bool, s: String) -> void:
	print(("PASS " if c else "FAIL ") + s)
	if not c: fails += 1
func wait(sec: float) -> void:
	var el := 0.0
	while el < sec:
		await get_tree().physics_frame
		el += get_physics_process_delta_time()

func check_bars() -> void:
	var original: Dictionary = Game.state
	Game.state = Game.fresh()
	var data: Dictionary = Game.state
	data.inv.append_array(["w17", "w18", "w30", "w28"])
	data.known = ["dash", "lie", "bell", "gui", "arc", "palm", "hanfeng", "lianzhu", "chuanyun"]
	# A legacy save with bindings from three different weapons.
	data.sk = ["arc", "dash", "lianzhu", "tide"]
	data.known.append("tide")
	data.erase("art_bars")
	ok(Game.save_game() and Game.load_game(), "round trip the bar")
	data = Game.state
	ok(data.sk == ["arc", "dash", "palm", "hanfeng"], "old bindings keep their order and fill incompatible slots")
	Game.slot_art("bell", 2)
	Game.slot_art("chuanyun", 0)
	ok(data.sk == ["arc", "dash", "bell", "hanfeng"], "a sword layout rejects bow skills")
	hero.cds["bell"] = 2.0
	hero.want_skill = 2
	hero.cycle_weapon()
	ok(hero.want_skill == -1, "a queued slot does not cast the replacement skill")
	ok(Game.wc_cur() == "bow" and data.sk == ["dash", "lianzhu", "chuanyun", "lie"], "quick swap prioritises learned bow skills")
	Game.slot_art("chuanyun", 0)
	Game.unslot_art("lie")
	Game.equip("w18")
	ok(data.sk == ["chuanyun", "lianzhu", "dash"], "a bow upgrade preserves the chosen order and free slot")
	Game.learn("star")
	ok(not data.sk.has("star") and Game.has("star"), "an off-weapon lesson stays in the journal")
	Game.equip("w30")
	ok(data.sk == ["dash", "star", "lie", "bell"], "the new spear art appears with a spear")
	Game.equip("w28")
	ok("hanfeng" in data.sk and "tide" in data.sk and not "star" in data.sk, "a blade can share sword and glaive arts")
	ok(hero.cds.get("bell") == 2.0, "swapping weapons preserves cooldowns")
	hero.cds.clear()
	ok(Game.save_game() and Game.load_game(), "round trip the bar")
	Game.equip("w0")
	ok(Game.state.sk == ["arc", "dash", "bell", "hanfeng"], "the sword layout survives saving and reloading")
	Game.sel_skill = 3
	Game.equip("w17")
	ok(Game.sel_skill == 2, "mouse selection follows the shorter bar")
	ok(Game.state.sk == ["chuanyun", "lianzhu", "dash"], "the bow layout is independent after reload")
	for family in Arts.STARTER:
		var roster := {"known": Game.skills.keys(), "art_bars": {}}
		var bar := Arts.bar_for(roster, family, Game.skills)
		ok(bar.size() == 4 and bar[0] == "dash" and bar.all(func(k): return Arts.fits(k, family)), "%s auto-selects usable skills" % family)
	Game.state = original
	Game.equip("w0")

func _ready() -> void:
	if OS.get_environment("QC_DISPOSABLE_TEST") != "1" or get_parent().had_save:
		push_error("Run in a fresh profile")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.5).timeout
	m = get_parent(); W = m.world; hero = m.hero; st = Game.state
	m.ui.close_dialogue()
	st["f"]["intro"] = 1
	st["bhp"] = 3000; st["bqi"] = 900; Game.recalc(); Game.heal_full()
	m.ui.lessons_on = false
	# ---- the tables
	check_bars()
	for k in Arts.WIELD:
		ok(Game.skills.has(k) and Arts.wield(k).all(func(w): return Game.weapon_classes.has(w)), "%s is an art and asks for a real weapon" % k)
	for w in Arts.STARTER:
		var id: String = Arts.STARTER[w]
		ok(Game.gear.has(id) and Game.wc_of(id) == w, "%s is the plain %s" % [id, w])
		ok(not Game.gear[id].has("price"), "%s is not for sale" % id)
	for sec in Arts.SECT_WC:
		var mine: Array = (Game.sects["arts"][sec] as Array).filter(func(k): return not Arts.wield(k).is_empty())
		ok(mine.all(func(k): return Arts.SECT_WC[sec] in Arts.wield(k)), "%s: one weapon serves all its arts" % sec)
	for ok_ in Story.ORIGIN:
		var art := str(Story.ORIGIN[ok_][1])
		ok(art == "" or Arts.fits(art, Arts.SECT_WC.get(ok_, "sword")), "%s can use its first art at once" % ok_)
	for sec in Pvp.KIT:
		for k in Pvp.KIT[sec]:
			ok(not Game.skills.has(k) or Arts.fits(k, Arts.SECT_WC[sec]), "争锋 %s can use %s" % [sec, k])
	# ---- with each weapon in hand, exactly the right arts come out
	for w in Arts.STARTER:
		var id: String = Arts.STARTER[w]
		if not id in st["inv"]: st["inv"].append(id)
		Game.equip(id)
		var wrong := []
		for k in Arts.WIELD:
			if w in Arts.wield(k) and w != Arts.wield(k)[0]:
				continue          # the second weapon of an art: the table says it all
			if not Game.has(k): st["known"].append(k)
			st["sk"] = [k]
			hero.cds.clear(); hero.charge = {};
			st["qi"] = float(st["mqi"])
			var before := float(st["qi"])
			hero._use_skill(0, 1.0)
			var out: bool = hero.cds.has(k) or float(st["qi"]) < before or not hero.charge.is_empty() or hero.busy()
			if out != Arts.fits(k): wrong.append(k)
			if out: await wait(1.3)
		ok(wrong.is_empty(), "%s: only its own arts come out %s" % [w, wrong])
	st["sk"] = ["lie"]; hero.cds.clear(); st["qi"] = float(st["mqi"])
	var b2 := float(st["qi"])
	hero._use_skill(0, 1.0)
	ok(float(st["qi"]) < b2 or hero.cds.has("lie"), "a bare-handed art needs no weapon")
	await wait(1.2)
	# ---- a new art brings its weapon
	st["inv"] = ["w0"]; Game.equip("w0"); st["known"] = ["dash"]; st["sk"] = ["dash"]
	Game.learn("star")
	ok("w30" in st["inv"], "the first spear art comes with a spear")
	Game.learn("qianxing")
	ok(st["inv"].count("w30") == 1, "and the next with no second one")
	Game.sect_arm("少林")
	ok(st["eq"]["wep"] == "w31", "a sect's disciple has its weapon in hand")
	# ---- bosses in earnest
	W.clear_foes() if W.has_method("clear_foes") else null
	var at: Vector3 = hero.global_position
	for k in Game.enemies:
		if not Game.enemies[k].has("boss"): continue
		var e := Enemy.make(k)
		var s := Enemy.make(k, {"spar": true})
		ok(e.mvp and not s.mvp and e.max_hp >= s.max_hp * 2, "%s: %d health in earnest, %d in a bout" % [k, e.max_hp, s.max_hp])
		e.free(); s.free()
	# ---- minutes in the beating, for a hero of any skill; but not where a wave sets its strength
	st["diff"] = 1
	var plain := Enemy.make("zhao")
	var sl: Dictionary = st["sl"]
	st["sl"] = {}
	for k in st["sk"] + [Game.wc_cur()]: st["sl"][k] = {"lv": 8, "xp": 0}
	var trained := Enemy.make("zhao")
	st["sl"] = sl
	Coop.on = true
	var wave := Enemy.make("zhao")
	Coop.on = false
	ok(plain.long and trained.max_hp > plain.max_hp * 1.3 and not wave.long and wave.max_hp * 3 < plain.max_hp, "an MVP has %d, %d against a trained hero, %d in a wave" % [plain.max_hp, trained.max_hp, wave.max_hp])
	ok(plain.sgm < plain.max_hp * 0.1 and plain.grit < plain.max_hp * 0.04, "and is still winded and broken now and then")
	ok(plain.intensity == 1 and wave.intensity == 0, "co-op has its own pace")
	ok(Brawl.top_blow(plain.d) > Brawl.top_blow(wave.d), "stronger story attacks without shortening the warning")
	ok(is_equal_approx(plain.d.atks[0].w, wave.d.atks[0].w), "the same warning window")
	plain.free(); trained.free(); wave.free()
	hero.invulnerable = 5.0
	var last_blow := 0.0
	for tier in 3:
		st["diff"] = tier
		var tired: Enemy = W.spawn_enemy("he", at + Vector3(8, 0, 0))
		st["hp"] = float(st["mhp"]) * 0.2
		var blow := Brawl.top_blow(tired.d)
		ok(tired.intensity == tier and blow > last_blow, "tier %d top blow %d" % [tier, blow])
		last_blow = blow
		Brawl.boss_stage(tired)
		var fraction := float(st["hp"]) / float(st["mhp"])
		ok(absf(fraction - float([0.55, 0.40, 0.30][tier])) < 0.02, "tier %d phase change leaves %.2f health" % [tier, fraction])
		ok(tired._pick(9.0).get("ty") != "spirit" and tired._pick(6.0).get("ty") == "spirit", "wait for the crane to be in range")
		W.enemies.erase(tired)
		tired.queue_free()
	st["diff"] = 1
	var z: Enemy = W.spawn_enemy("zhao", at + Vector3(9, 0, 0))
	z.cd = 99.0
	z.far_t = 1.9; z.cd = 0.3
	z.d["atks"] = []
	await wait(0.5)
	ok(z.global_position.distance_to(hero.global_position) < 5.0, "a boss kept away leaps in (%.1f m)" % z.global_position.distance_to(hero.global_position))
	z.queue_free()
	await Sfx.finish_review()
	print("WIELD DONE fails=%d" % fails)
	get_tree().quit(1 if fails else 0)

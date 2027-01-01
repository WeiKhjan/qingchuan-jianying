extends Node
## Patrols, followers and the 头目 of each map (wilds.gd).
## Run like arts_t.gd: -- --quality=0 --run=res://tests/wilds_t.gd
const Store := preload("res://scripts/save_file.gd")
var fails := 0
var m; var W; var hero; var st
var hails: Array = []
func ok(c: bool, s: String) -> void:
	print(("PASS " if c else "FAIL ") + s)
	if not c: fails += 1
func wait(sec: float) -> void:
	var el := 0.0
	while el < sec:
		await get_tree().physics_frame
		el += get_physics_process_delta_time()
func to(a: String) -> void:
	m._enter(a, "", false)
	W = m.world; hero = m.hero
	W._trigs.clear()
	await wait(0.1)
func there() -> Array:
	return W._spawns.filter(func(s): return s.has("chief"))
## He is not kept off his feet, hits hard, and changes at half his health; and he grows with the hero.
func _stands(e: Enemy) -> void:
	var W = Game.world
	e.shell = false
	e.born = 0.0
	for i in 40:
		if e.guard_t > 0.0: break
		W.hit(e, e.grit * 0.3, 0.0, Vector3.RIGHT, false, {"exact": true})
	ok(e.guard_t > Brawl.GUARD and e.stun > 0.5, "enough blows break his guard")
	e.stun = 0.0
	e.sg = 0.0
	W.hit(e, e.grit * 1.2, 0.0, Vector3.RIGHT, false, {"exact": true})
	ok(e.stun <= 0.0, "but not twice in a row: 霸体")
	e.guard_t = 0.05
	await wait(0.15)
	W.hit(e, e.grit * 1.2, 0.0, Vector3.RIGHT, false, {"exact": true})
	ok(e.stun > 0.5, "until it has passed")
	var top := 0.0
	for x in e.d["atks"]: top = maxf(top, float(x.get("d", 0)))
	ok(top / Brawl.hero_life() > 0.18, "his heaviest blow takes %d%% of a life" % roundi(100.0 * top / Brawl.hero_life()))
	e.hp = int(e.max_hp * 0.49)
	e.stun = 0.0
	e.dazed = 0.0
	await wait(0.2)
	ok(e.stage == 2 and e.d["atks"].any(func(x): return x.has("ch")), "at half his health he turns to 连斩")
	e.hp = int(e.max_hp * 0.2)
	await wait(0.2)
	ok(e.stage == 2, "a 头目 has two stages, a boss three")
	var was := int(st["atk"])
	st["atk"] = was * 4
	var big: Dictionary = Wilds.chief_opts("bamboo")
	st["atk"] = was
	e.iv = 0.0
	ok(float(big["hp_mul"]) > float(Wilds.chief_opts("bamboo")["hp_mul"]) * 2.0, "and he keeps up with a stronger hero")

func _ready() -> void:
	if OS.get_environment("QC_DISPOSABLE_TEST") != "1" or get_parent().had_save:
		push_error("Run in a fresh profile")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.5).timeout
	m = get_parent(); W = m.world; hero = m.hero; st = Game.state
	m.ui.close_dialogue()
	st["f"]["intro"] = 1
	m.ui.lessons_on = false
	Lang.set_lang("zh")
	Game.hailed.connect(func(t, s): hails.append([t, s]))
	st["mhp"] = 99999; st["bhp"] = 99999; st["hp"] = 99999.0
	ok(Wilds.groups("town", [], true).is_empty() and Wilds.groups("cave", [], true).is_empty(), "the town is at peace, and the cave has its own ways")
	for a in Wilds.MAPS:
		await to(a)
		st["hp"] = 99999.0
		var own: int = m.area.spawn_defs.size()
		var s: Array = there()
		ok(W._spawns.size() >= own + 3 and s.size() == 1, "%s: %d groups where there were %d, and a 头目" % [a, W._spawns.size(), own])
		if s.is_empty(): continue
		for o in W._spawns:
			if o != s[0]: o["done"] = true
		for e in W.enemies.duplicate():
			if is_instance_valid(e): e.queue_free()
		W.enemies.clear(); W.coming.clear()
		hero.global_position = s[0]["pos"] + Vector3(0, 0.1, 0) - (s[0]["pos"] as Vector3).normalized() * 7.0
		await wait(0.6)
		var e: Enemy = W.chief
		if e == null:
			ok(false, a + ": he never came")
			continue
		ok(e.elite and e.chief == a and Wilds.chief_name(a) in str(e.d["n"]) and W.alive() == 3 and m.ui.boss_box.visible, "%s, %d 气血, with two men and his name on the screen (%d out, %s)" % [e.d["n"], e.max_hp, W.alive(), str(m.ui.boss_box.visible)])
		Lang.set_lang("en")
		ok(Lang._cjk.search(Lang.t(str(e.d["n"]))) == null, "in English: " + Lang.t(str(e.d["n"])))
		Lang.set_lang("zh")
		ok(absf(e.max_hp / (Brawl.CHIEF_HP * pow(Brawl.hero_attack() / 10.0, Brawl.KEEP_UP) * float(Game.DIFF[Game.diff()][0]) * float(Brawl.MVP[Game.diff()][0])) - 1.0) < 0.03, "measured against the hero (%d at level %d)" % [e.max_hp, st["lv"]])
		var tys: Array = e.d["atks"].map(func(x): return x["ty"])
		ok(e.mvp and "slam" in tys and "charge" in tys, "he fights like a boss: %s" % str(tys))
		if a == "bamboo": await _stands(e)
		if a != "bamboo": continue
		# ---- his fall
		var silver := int(st["silver"]); var iron := Gear.iron()
		W.loot.flush()
		hails.clear()
		W.hit(e, 1e7, 0.0, Vector3.RIGHT, false, {})
		ok(hails.any(func(h): return h[0] == "除去一害") and W.chief == null and int(st["silver"]) >= silver + 20 and Gear.iron() >= iron + 6, "his fall is called, and pays: %s" % str(hails))
		ok(W.loot.list.any(func(o): return o["k"] == "gear"), "with a piece of gear for certain")
		await wait(0.3)
		ok(not m.ui.boss_box.visible, "and his bar is gone")
		for i in Wilds.AWAY - 1:
			await to("bamboo")
			if not there().is_empty(): ok(false, "he is back too soon, after %d" % (i + 1))
		await to("bamboo")
		ok(there().size() == 1, "he is back after %d maps" % Wilds.AWAY)
		Wilds.beaten("bamboo")
		ok(Game.save_game() and Store.inspect(Store.PATH, {}) == Store.FileState.OK and Game.load_game(), "who was beaten is saved")
		st = Game.state
		ok(not Wilds.enter("bamboo"), "and remembered")
		st["mhp"] = 99999; st["bhp"] = 99999; st["hp"] = 99999.0
	# ---- a group on the road
	await to("bamboo")
	var s: Dictionary = W._spawns.filter(func(o): return o["ks"] == ["bandit", "bandit", "bandit"])[0]
	W._spawns = [s]
	hero.global_position = s["pos"] + Vector3(6, 0.1, 0)
	await wait(0.6)
	var mobs: Array = s["mobs"]
	ok(mobs.size() == 4 and mobs[3].max_hp < mobs[1].max_hp * 0.6 and mobs[3].sc < mobs[1].sc, "three were two: now they are two and two lesser men (%s)" % str(mobs.map(func(e): return e.max_hp)))
	# ---- never too many at once
	for i in Wilds.crowd() - 4:
		W.spawn_enemy("bandit", hero.global_position + Vector3(4, 0, 0)).set_physics_process(false)
	var more := {"pos": hero.global_position, "ks": ["bandit", "bandit"], "done": false}
	W._spawns = [more]
	await wait(0.2)
	ok(not more["done"] and W.alive() >= Wilds.crowd(), "with %d out, the next group waits" % W.alive())
	for e in W.enemies.slice(0, 6): W.kill_enemy(e, true)
	await wait(0.2)
	ok(more["done"], "and comes when there is room")
	Coop.on = true
	m._enter("bamboo", "", false)
	W = m.world
	ok(W._spawns.is_empty(), "none of it in 同道共战")
	Coop.on = false
	await to("town")
	await Sfx.finish_review()
	print("DONE fails=%d" % fails)
	get_tree().quit(1 if fails else 0)

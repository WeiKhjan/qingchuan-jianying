extends Node
## What the fallen leave on the ground, 成色 and 淬炼, the cave's chest and its clock, and the
## numbers over a foe. Run like arts_t.gd: -- --quality=0 --run=res://tests/loot_t.gd
const Store := preload("res://scripts/save_file.gd")
var fails := 0
var m; var W; var hero; var st
var said: Array = []
func ok(c: bool, s: String) -> void:
	print(("PASS " if c else "FAIL ") + s)
	if not c: fails += 1
func wait(sec: float) -> void:
	var el := 0.0
	while el < sec:
		await get_tree().physics_frame
		el += get_physics_process_delta_time()
func still() -> void:
	W._spawns.clear(); W._trigs.clear()
	for e in W.enemies.duplicate():
		if is_instance_valid(e): e.queue_free()
	W.enemies.clear()
	await wait(0.1)
func en(t: String) -> String:
	Lang.set_lang("en")
	var out: String = Lang.t(t)
	Lang.set_lang("zh")
	return out
func english(t: String) -> bool:
	return Lang._cjk.search(en(t)) == null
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
	Game.toast.connect(func(t): said.append(t))
	await still()

	# ---- 成色
	var good := true
	var tops := [0, 0, 0, 0]
	for i in 600:
		for slot in Gear.STATS:
			var g := 1 + i % 3
			var r := Gear.roll(slot, g, 1 + i % 30)
			good = good and r.size() == (1 if g == 1 else 2) and r.keys().all(func(k): return k in Gear.STATS[slot] and float(r[k]) > 0.0)
		tops[Gear.roll_grade("mob")] += 1
	ok(good, "精工 has one stat of its own, 妙品 and 神品 two, all fit for the slot")
	ok(tops[1] > tops[2] and tops[2] > tops[3] and tops[3] > 0, "the finest are the rarest: %s" % str(tops))
	var gifts := ["a7", "a8", "w19", "w9", "w13", "w14", "w4", "w7"]
	var seen := {}
	st["lv"] = 20
	for i in 800: seen[Gear.pick()] = 1
	st["lv"] = 1
	ok(seen.size() > 15 and gifts.all(func(id): return not seen.has(id)), "masters' gifts and keepsakes never lie about (%d kinds do)" % seen.size())
	ok(Game.gear.keys().all(func(id): return preload("res://scripts/combat_icons.gd").CELLS.has(Gear.icon(id))), "every piece has a picture to lie there as")
	var atk := Game.attack()
	var crit := Game.crit()
	var mhp := int(st["mhp"])
	ok(Gear.take("w0", 2, {"atk": 3, "crit": 0.03}) == "better" and Game.attack() == atk + 3 and absf(Game.crit() - crit - 0.03) < 0.001, "a better sword takes the old one's place, and is felt at once")
	var iron := Gear.iron()
	ok(Gear.take("w0", 1, {"atk": 2}) == "melted" and Gear.iron() == iron + 1 and Game.attack() == atk + 3, "a worse one is melted down")
	ok(Gear.take("b0", 1, {"hp": 12}) == "better" and int(st["mhp"]) == mhp + 12, "a gown's 气血 counts too")
	ok(st["inv"].count("w0") == 1 and Gear.take("w1", 1, {"qi": 9}) == "new" and "w1" in st["inv"], "one of each in the bag")
	ok("攻+3" in Game.stat_txt(Gear.item("w0")) and not Game.gear["w0"].has("atk"), "the bag shows it; the table is untouched")
	m.ui.open_menu("e")
	ok(m.ui.menu.visible and m.ui._better("w1", "w0") == "更好", "the gear page opens with it, and compares what is really there")
	m.ui.close_menu()

	# ---- falling, and coming home
	var foe: Enemy = W.spawn_enemy("bandit", hero.global_position + Vector3(3.0, 0, 0), {"elite": true})
	iron = Gear.iron()
	var silver := int(st["silver"])
	W.hit(foe, 1e7, 0.0, Vector3.RIGHT, false, {})
	ok(Gear.iron() >= iron + 2 and int(st["silver"]) > silver and W.loot.list.size() >= 3, "an elite's iron and silver are counted the moment it falls (%d pieces in sight)" % W.loot.list.size())
	W.loot.gear(foe.global_position, "boss")
	var piece: Dictionary = W.loot.list[-1]
	await wait(0.3)
	ok(piece["n"].global_position.y > 0.0 and piece in W.loot.list, "a piece of gear lies a moment before it comes")
	said.clear()
	await wait(2.6)
	ok(W.loot.list.is_empty() and W.loot.get_child_count() == 0, "and everything comes to the hero")
	ok(said.any(func(t): return "拾得「" in t or "换成了" in t) or Gear.iron() > iron, "gear is named when it arrives: %s" % str(said))
	ok(said.all(func(t): return "战评" in t or english(t)), "and it reads in English: %s" % str(said.map(func(t): return en(t))))
	var owned: int = st["inv"].size() + st["gr"].size() + Gear.iron()
	W.loot.gear(hero.global_position + Vector3(4, 0, 0), "elite")
	W.loot.gear(hero.global_position + Vector3(4, 0, 0), "elite")
	await m.go("bamboo", "town")
	W = m.world; hero = m.hero
	ok(st["inv"].size() + st["gr"].size() + Gear.iron() > owned, "walking off loses nothing")
	await still()
	W.loot.gear(hero.global_position + Vector3(4, 0, 0), "elite")
	(W.loot.list[-1] as Dictionary)["S"] = {}
	var had: int = st["inv"].size()
	var had_iron := Gear.iron()
	await wait(2.5)
	ok(st["inv"].size() == had and Gear.iron() == had_iron and W.loot.list.is_empty(), "but nothing passes from one save to another")

	# ---- 淬炼
	st["rf"] = {}
	st["eq"]["wep"] = "w1"
	Game.recalc(); hero.rebuild()
	st["iron"] = 0; st["silver"] = 0
	var n := Story.node("temper")
	ok(n["o"].size() == 1 and "还差些" in str(n["t"]) and english(str(n["t"])), "without iron 阿虎 says what it takes: %s" % en(str(n["t"])))
	ok(Story.node("hu")["o"].any(func(o): return o["go"] == "temper"), "the forge is among what he offers")
	st["iron"] = 200; st["silver"] = 2000
	atk = Game.attack(); crit = Game.crit()
	var words := true
	for i in 10:
		n = Story.node("temper")
		words = words and english(str(n["t"])) and n["o"].all(func(o): return english(str(o["t"])))
		Story.run(n["o"][0]["a"])
	ok(Gear.temper("w1") == 10 and Game.attack() == atk + 10 and absf(Game.crit() - crit - 0.06) < 0.001, "ten steps: +10 attack, +6%% 会心")
	ok(words, "every step reads in English")
	ok(Gear.iron() == 200 - Gear.spent(10) and int(st["silver"]) == 2000 - 550, "paid for in iron and silver")
	var blade: MeshInstance3D = hero.skel.get_node("WepR/Weapon")
	ok(blade.material_overlay is ShaderMaterial and hero._wcol() == Game.col(Gear.TEMPER_COL[2]), "the blade carries its light")
	n = Story.node("temper")
	ok("到顶" in str(n["t"]) and n["o"].size() == 2, "and can go no further")
	Story.run(n["o"][0]["a"])
	ok(Gear.temper("w1") == 0 and Gear.iron() == 200 and Game.attack() == atk and (hero.skel.get_node("WepR/Weapon") as MeshInstance3D).material_overlay == null, "回炉 gives every bit of iron back")
	Gear.do_temper("w1")

	# ---- kept in the save
	ok(Game.save_game() and Store.inspect(Store.PATH, {}) == Store.FileState.OK, "the save is whole")
	var g1 := JSON.stringify([st["gr"], st["rf"], int(st["iron"])])
	ok(Game.load_game(), "and can be read back")
	st = Game.state
	ok(Gear.temper("w1") == 1 and Gear.grade("w0") >= 2 and st["iron"] is int and JSON.parse_string(JSON.stringify([st["gr"], st["rf"], st["iron"]])) == JSON.parse_string(g1), "with every stat as it was")
	var bad := [{"gr": {"w0": {"g": 9.0, "r": {}}}}, {"gr": {"nix": {"g": 1.0, "r": {}}}}, {"rf": {"w0": 11.0}}, {"iron": -1.0}, {"gr": []}, {"gr": {"w0": {"g": 1.0, "r": {"luck": 1.0}}}}]
	ok(bad.all(func(d): return not Gear.sound(d)) and Gear.sound({}), "what cannot be is not taken for a save, and an old save is fine")
	hero.rebuild()

	# ---- numbers
	var post: Enemy = W.spawn_enemy("brute", hero.global_position + Vector3(0, 0, 4.0))
	post.set_physics_process(false)
	for s in ["", "hv", "c", "c"]: post.show_number("88", s)
	await get_tree().create_timer(0.3).timeout
	var L: Array = post._nums
	ok(L.size() == 4 and range(3).all(func(i): return L[i]._up + L[i].rise * 0.5 > L[i + 1]._up + 0.15), "four blows on one foe climb one above another")
	ok(L[2].life < 0.8 and L[3].life > 1.0 and L[3]._stroke != null and L[0]._stroke == null, "the last 会心 gives way to the new one, and only 会心 has the brush stroke")
	await get_tree().create_timer(1.3).timeout
	ok(L.all(func(x): return not is_instance_valid(x)), "and they are gone again")
	post.queue_free()

	# ---- the chest in the cave
	await m.go("cave", "bamboo")
	W = m.world; hero = m.hero
	await still()
	ok(W.in_cave() and "第 1 层 · 影窟" in W.cave_line() and english(W.cave_line()), "the cave says where the hero stands: " + en(W.cave_line()))
	st["trial"] = {"best": 0, "ck": W.CHEST_KILLS - 1}
	foe = W.spawn_enemy("scorpion", hero.global_position + Vector3(0, 0, -1.0))
	W.hit(foe, 1e7, 0.0, Vector3.RIGHT, false, {})
	ok(W.chest != null and W._d2(W.chest.global_position, hero.global_position) >= 2.2 and "宝箱现身" in W.cave_line(), "the twenty-fifth to fall brings a chest, a few steps off")
	await wait(0.5)
	ok(W.chest.opened < 0.0, "which waits to be opened")
	silver = int(st["silver"]); iron = Gear.iron()
	hero.global_position = W.chest.global_position + Vector3(1.2, 0.1, 0)
	await wait(0.1)
	ok(W.chest.opened >= 0.0 and int(st["silver"]) >= silver + 20 and Gear.iron() >= iron + 5 and int(st["trial"]["ck"]) == 0, "it opens to whoever walks up")
	await wait(4.0)
	ok(W.chest == null and W.loot.list.is_empty(), "and is gone, with all it held in the hero's hands")
	# nothing of it in 同道共战
	Coop.on = true
	ok(not W.in_cave(), "friends in the cave fight for no chest")
	Coop.on = false
	await Sfx.finish_review()
	print("DONE fails=%d" % fails)
	get_tree().quit()

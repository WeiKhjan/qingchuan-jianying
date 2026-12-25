extends Node
## 门派争锋's ten sect-only arts, each cast at a foe: the blow lands and leaves what it says it leaves.
## Run like arts_t.gd: -- --quality=0 --run=res://tests/pvp_arts_t.gd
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
func foe(d: float) -> Enemy:
	var e: Enemy = W.spawn_enemy("bandit", hero.global_position + hero.fwd() * d)
	e.max_hp = 99999; e.hp = 99999
	return e
func clear() -> void:
	for e in W.enemies.duplicate():
		if is_instance_valid(e): e.queue_free()
	W.enemies.clear()
	hero.cds.clear(); hero.cast = {}; hero.st2 = {}; hero.emp = {}
	st["qi"] = 999; st["hp"] = st["mhp"]
	await wait(0.4)

func _ready() -> void:
	if OS.get_environment("QC_DISPOSABLE_TEST") != "1" or get_parent().had_save:
		push_error("Run in a fresh profile")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.5).timeout
	m = get_parent(); W = m.world; hero = m.hero; st = Game.state
	m.ui.close_dialogue()
	st["f"]["intro"] = 1
	st["lv"] = 10; st["bhp"] = 3000; Game.recalc(); Game.heal_full()
	st["mqi"] = 999; st["qi"] = 999
	m.ui.lessons_on = false
	# the practice post stands near where the hero arrives, and would draw the aim
	var post = W.area.get_node_or_null("TrainingDummy")
	if post: post.free()
	var third := []
	for s in Pvp.KIT:
		var k := str(Pvp.KIT[s][2])
		for a in Pvp.KIT[s]:
			ok(Game.skills.has(a) and Arts.sect(a) == s, "%s's %s is its own art" % [s, a])
		if Game.skills[k].get("pv", false):
			third.append(k)
	ok(third.size() == 10, "ten sects have an art taught only in a match (%d)" % third.size())
	ok(Pvp.ITEMS.all(func(i): return GearStrip.Icons.CELLS.has(i["id"])), "everything in the shop has a picture")
	var strip := GearStrip.new().setup(20.0, 6)
	ok(not strip.show_items([]) and not strip.visible, "nothing bought, nothing shown")
	ok(strip.show_items(["i_atk1", "i_spd"]) and strip.visible and not strip.show_items(["i_atk1", "i_spd"]), "what is bought is shown")
	strip.free()
	ok(Pvp.goods(["i_spd", "junk", "i_atk1", "i_spd"]) == ["i_spd", "i_atk1"] and Pvp.goods(null) == [], "only what the shop sells is taken from another game")
	var pg: Pvp = m.coop.pv
	var had := pg.bought.duplicate()
	pg.bought.assign(["i_atk1", "i_atk2", "i_hp2", "i_spd"])
	ok(pg.gear_sum() == [[["攻击", 20], ["气血", 160], ["防御", 3]], ["移动加快一成"]], "and adds up: %s" % str(pg.gear_sum()))
	pg.bought.assign(had)
	# art -> [distance of the foe, seconds to wait, status it leaves ("" for none)]
	var plan := {"xiewei": [4.0, 0.7, "stun"], "duanlang": [5.0, 1.0, "break"], "hengsao": [3.0, 0.8, "chill"], "yunxia": [2.0, 1.4, ""],
		"dubao": [2.5, 0.8, ""], "chuanlin": [3.0, 0.6, "break"], "zuibu": [5.0, 1.2, "stun"], "huixuan": [5.0, 1.4, ""], "binglao": [5.5, 1.6, "freeze"], "jianyu": [8.0, 1.6, "chill"]}
	# stand where there is open ground ahead and behind
	var home: Vector3 = hero.global_position
	var best := 0.0
	var face0: float = hero.facing
	for i in 16:
		var an := i * TAU / 16.0
		var d := Vector3(sin(an), 0, cos(an))
		var room: float = minf(W.clear_distance(home, d, 14.0), W.clear_distance(home, -d, 8.0) + 6.0)
		if room > best:
			best = room
			face0 = an
	ok(best > 11.0, "(open ground to test on: %.1f)" % best)
	for k in third:
		await clear()
		hero.global_position = home
		hero.facing = face0
		await wait(0.1)
		if not Game.has(k): st["known"].append(k)
		st["sk"] = [k]
		var q: Array = plan[k]
		var e := foe(float(q[0]))
		e.stun = 9.0                         # it stands where it is put
		var at: Vector3 = hero.global_position
		await wait(0.1)
		hero._use_skill(0)
		var got := ""
		var el := 0.0
		while el < float(q[1]):
			await get_tree().physics_frame
			el += get_physics_process_delta_time()
			if str(q[2]) != "" and is_instance_valid(e) and e.fx.has(str(q[2])):
				got = str(q[2])
		ok(is_instance_valid(e) and e.hp < 99999, "%s lands (%d)" % [Game.skills[k]["n"], 99999 - int(e.hp) if is_instance_valid(e) else -1])
		if str(q[2]) != "":
			ok(got == str(q[2]), "and leaves %s" % str(q[2]))
		match k:
			"xiewei": ok(e.fx.has("poison"), "蝎尾刺 poisons")
			"chuanlin": ok(hero.global_position.distance_to(at) > 4.0, "穿林步 carries the hero through (%.1f)" % hero.global_position.distance_to(at))
			"zuibu": ok(hero.global_position.distance_to(at) > 4.0, "醉步连环 walks forward")
			"yunxia":
				st["hp"] = 100.0
				await wait(1.2)
				ok(float(st["hp"]) > 100.0, "云霞剑阵 heals who stands in it")
	# 万蛊噬心 on a poisoned foe
	await clear()
	st["sk"] = ["dubao"]
	hero.global_position = home
	hero.facing = face0
	await wait(0.1)
	var a2 := foe(2.5)
	var b2 := foe(-2.5)
	b2.poison(1.0, 6.0)
	await wait(0.1)
	hero._use_skill(0)
	await wait(0.6)
	ok(a2.hp < 99999 and b2.hp < 99999, "万蛊噬心 reaches all around")
	ok(b2.fx.has("stun") and not a2.fx.has("stun"), "and the poisoned one is seized, the other not")
	# 回旋镖 strikes going and coming
	await clear()
	st["sk"] = ["huixuan"]
	hero.global_position = home
	hero.facing = face0
	await wait(0.1)
	var c2 := foe(5.0)
	c2.stun = 9.0
	await wait(0.1)
	hero._use_skill(0)
	await wait(0.55)
	var once := 99999 - int(c2.hp)
	await wait(1.0)
	ok(once > 0 and 99999 - int(c2.hp) > once, "回旋镖 strikes going and coming (%d, %d)" % [once, 99999 - int(c2.hp)])
	print("DONE fails=%d" % fails)
	await Sfx.finish_review()
	get_tree().quit(1 if fails else 0)

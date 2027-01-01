extends Node
## 试剑 in the cave, and how bodies carry themselves: at ease, springing back, striding, winded.
## Run like arts_t.gd: -- --quality=0 --run=res://tests/depth_t.gd
var fails := 0
var m; var W; var hero; var st
var said: Array = []
var hails: Array = []
func ok(c: bool, s: String) -> void:
	print(("PASS " if c else "FAIL ") + s)
	if not c: fails += 1
func wait(sec: float) -> void:
	var el := 0.0
	while el < sec:
		await get_tree().physics_frame
		el += get_physics_process_delta_time()
func clear() -> void:
	for e in W.enemies.duplicate():
		if is_instance_valid(e): e.queue_free()
	W.enemies.clear()
	await wait(0.2)
## Beats the group standing at spawn `s`, and waits for the cave to count it.
func beat(s: Dictionary) -> void:
	var before: int = W.trial_n
	for e in s["mobs"]:
		if is_instance_valid(e) and not e.dead:
			W.hit(e, 1e7, 0.0, Vector3.FORWARD, false, {})
	for i in 240:
		await get_tree().physics_frame
		if W.trial_n > before: return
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
	Game.hailed.connect(func(t, sub): if not "洞主" in t: hails.append([t, sub]))
	for p in get_tree().get_nodes_in_group("dummies"): p.free()

	# ---- people in town with errands of their own
	var walkers: Array = m.area.strollers
	ok(walkers.size() == 2, "two people walk about the town")
	var space: PhysicsDirectSpaceState3D = W.get_world_3d().direct_space_state
	var probe := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.34
	probe.shape = ball
	probe.collision_mask = Game.L_WORLD
	var bumps := 0
	var crowding := 0
	for w in walkers:
		for i in w.stops.size():
			var a: Vector3 = w.stops[i][0]
			var b: Vector3 = w.stops[(i + 1) % w.stops.size()][0]
			for k in int(a.distance_to(b) / 0.25) + 1:
				var pt: Vector3 = a.move_toward(b, k * 0.25)
				probe.transform = Transform3D(Basis(), pt + Vector3(0, 0.9, 0))
				if not space.intersect_shape(probe, 1).is_empty():
					bumps += 1
				for n in m.area.npcs:
					if Vector2(n.position.x - pt.x, n.position.z - pt.z).length() < 1.0:
						crowding += 1
	ok(bumps == 0 and crowding == 0, "their ways cross no wall, stall or neighbour (%d, %d)" % [bumps, crowding])
	var por: Stroller = walkers[1]
	hero.global_position = Vector3(-14.0, hero.global_position.y, 12.0)
	por.at = 2; por.rest = 0.0
	por.position = Vector3(-0.7, 0, 6.0); por.rotation.y = PI
	await wait(0.3)
	var p0: Vector3 = por.position
	await wait(1.0)
	var went: float = p0.distance_to(por.position)
	var due: float = Stroller.PACE * por.size * por.rate
	ok(por._clip == "Walk" and absf(went - due) < 0.12 * due and por.position.z < p0.z, "the porter walks north at the pace of his stride (%.2f of %.2f m)" % [went, due])
	hero.global_position = por.position + Vector3(0, hero.global_position.y, -1.1)
	await wait(0.2)
	p0 = por.position
	await wait(0.6)
	ok(por._clip == "Idle" and p0.distance_to(por.position) < 0.02, "and waits when the hero stands in the way")
	hero.global_position = Vector3(-14.0, hero.global_position.y, 12.0)
	await wait(0.6)
	ok(por._clip == "Walk" and p0.distance_to(por.position) > 0.2, "then goes on")
	por.position = por.stops[2][0] + Vector3(0, 0, 0.2)
	await wait(1.2)
	ok(por.rest > 0.0 and por._clip == "Idle_FoldArms" and absf(angle_difference(por.rotation.y, PI)) < 0.2, "at the stalls he stops and looks them over")
	por.rest = 0.01
	await wait(0.5)
	ok(por.at == 3 and por._clip == "Walk", "and turns back for the gate")

	# ---- at ease when there is nobody to guard against
	hero.global_position = Vector3(-3.0, hero.global_position.y, -2.0)
	hero._press_atk()
	await wait(0.2)
	ok(hero._rest() == "Sword_Idle", "the guard is kept just after a blow")
	await wait(4.2)
	ok(hero.cur_anim == "Idle" and hero._alert <= 0.0, "left alone, the hero stands at ease (%s)" % hero.cur_anim)
	var foe: Enemy = W.spawn_enemy("bandit", hero.global_position + Vector3(3.0, 0, 0))
	foe.stun = 60.0
	await wait(0.5)
	ok(hero.cur_anim == "Sword_Idle", "and comes on guard when a foe is near (%s)" % hero.cur_anim)

	# ---- a spring backwards from a foe that is held in view
	W._focus = foe
	await wait(0.2)
	var face0: float = hero.facing
	Input.action_press("move_back", 1.0)
	await wait(0.05)
	hero.press_dodge()
	await wait(0.1)
	var hopped: bool = hero._hop
	var lift: float = hero.model.position.y
	var x0: float = hero.global_position.x
	await wait(0.4)
	Input.action_release("move_back")
	ok(hopped and lift > 0.05 and absf(angle_difference(hero.facing, face0)) < 0.2, "backing off a held foe is a spring, still facing them")
	ok(not hero._hop and hero.model.position.y == 0.0 and hero.global_position.x < x0, "and it lands, further away")
	W._focus = null
	Input.action_press("move_fwd", 1.0)
	await wait(0.6)
	hero.press_dodge()
	await wait(0.1)
	ok(not hero._hop and hero.cur_anim == "Roll", "any other dodge is the roll")
	Input.action_release("move_fwd")
	await wait(0.6)

	# ---- a blow comes back to the guard; a long shaft stays out of the hat
	await clear()
	for wid in ["w1", "w8"]:
		if not wid in st["inv"]: st["inv"].append(wid)
		Game.equip(wid); hero.rebuild()
		await wait(0.4)
		var back := false
		hero._press_atk()
		for i in 300:
			hero.aq = true
			await get_tree().physics_frame
			if hero.atk < 0: break
			if hero.cur_anim == "Sword_Idle": back = true
		ok(back == (wid == "w1"), "%s: the stroke %s" % [Game.wc_cur(), "returns to the guard" if back else "runs out where it is"])
	Game.equip("w1"); hero.rebuild()

	# ---- foes stride at the pace they travel
	var big: Enemy = W.spawn_enemy("brute", hero.global_position + Vector3(8.0, 0, 0))
	big.stun = 60.0
	big._gait(2.4)
	ok(big.cur_anim == "Walk" and absf(big._clip_rate - 2.4 / big.sc / 1.1) < 0.05, "a big man walks briskly rather than glides (%s x%.2f)" % [big.cur_anim, big._clip_rate])
	big._gait(2.0)
	ok(big.cur_anim == "Walk" and big._clip_rate < 1.45 and is_equal_approx(big.anim.get_playing_speed() / maxf(0.001, big.anim.speed_scale), big._clip_rate), "and the same stride changes pace without starting over")
	var small: Enemy = W.spawn_enemy("bandit", hero.global_position + Vector3(8.0, 0, 3.0))
	small.stun = 60.0
	small._gait(3.4)
	ok(small.cur_anim == "Jog_Fwd" and absf(small._clip_rate - 3.4 / 3.6) < 0.03, "a bandit jogs at his own speed")

	# ---- winded: bent over and swaying
	Brawl.wind_out(small)
	await wait(0.5)
	ok(small.dazed > 0.0 and small.life.amount == 1.0 and small.life.bend_to.x > 0.3, "a winded foe hangs forward")
	small.dazed = 0.01
	await wait(0.3)
	ok(small.life.bend_to == Vector3.ZERO, "and straightens when it has its breath back")
	await clear()

	# ---- the bounty board never runs dry
	var kinds := {}
	var fair := true
	for i in range(3, 13):
		var b: Array = Story.bounty(i)
		kinds[b[0]] = 1
		fair = fair and Game.enemies.has(b[0]) and int(b[1]) in [6, 8, 10] and int(b[2]) >= 60 and int(b[2]) <= 120 and str(b[3]) != ""
	ok(Story.bounty(1) == Story.BOUNTY[1] and fair and kinds.size() == 5 and Story.bounty(3)[0] != Story.bounty(2)[0], "after the three, the yamen keeps posting: %s" % str(kinds.keys()))
	st["f"]["reward"] = 1; st["f"]["bty_i"] = 3; st["f"]["bty_on"] = 0
	var post: Dictionary = Story.node("lei")
	var b3: Array = Story.bounty(3)
	ok(str(post["t"]).contains(str(b3[3])) and post["o"].size() == 2, "雷捕头 offers the fourth: %s" % str(post["t"]))
	st["f"]["bty_on"] = 1; st["f"]["bty_base"] = 0
	st["kc"] = {b3[0]: int(b3[1]) - 1}
	ok(str(Story.node("lei")["t"]).contains("还差 1 个"), "one short is one short")
	st["kc"][b3[0]] = int(b3[1])
	var paid: Dictionary = Story.node("lei")
	var purse := int(st["silver"])
	Story.run(paid["o"][0]["a"])
	ok(int(st["silver"]) == purse + int(b3[2]) and int(st["f"]["bty_i"]) == 4 and not st["f"].get("bty_on"), "and the full count is paid, with the next one posted")
	Lang.set_lang("en")
	ok(not Lang.t(str(Story.node("lei")["t"])).contains("铜") and Lang._cjk.search(Lang.t(str(Story.node("lei")["t"]))) == null, "it reads in English: %s" % Lang.t(str(Story.node("lei")["t"])))
	Lang.set_lang("zh")
	st["f"].erase("reward"); st["f"].erase("bty_i"); st["f"].erase("bty_on"); st.erase("kc")

	# ---- 试剑: the cave counts the groups beaten in a row
	await m.go("cave", "")
	W = m.world; hero = m.hero
	ok(W.trial_n == 0 and W.trial_best() == 0 and m.area.subtitle.contains("一层比一层凶"), "the cave starts a count at nought")
	var s: Dictionary = W._spawns[0]
	W._spawns = [s]                 # the cave holds only so many at once: this group alone
	hero.global_position = Vector3(s["pos"].x, hero.global_position.y, s["pos"].z + 5.0)
	await wait(0.6)
	ok(s["done"] and s["mobs"].size() >= 2, "the first group comes out")
	var hp1: int = s["mobs"][1].max_hp
	var kind1: String = s["mobs"][1].kind
	var silver0 := int(st["silver"])
	said.clear()
	await beat(s)
	ok(W.trial_n == 1 and said.has("试剑 · 第 1 层已破　新的最深"), "one beaten, and said so: %s" % str(said))
	for i in 3:
		for k in 300:
			await get_tree().physics_frame
			if s["done"] and not s["mobs"].is_empty() and is_instance_valid(s["mobs"][0]) and not s["mobs"][0].dead and int(s.get("due", 0)) == 0: break
		await beat(s)
	ok(W.trial_n == 4 and hails.is_empty() and not st["trial"].has("paid"), "four in a row are not yet hailed")
	said.clear()
	for k in 300:
		await get_tree().physics_frame
		if s["done"] and not s["mobs"].is_empty() and is_instance_valid(s["mobs"][0]) and not s["mobs"][0].dead and int(s.get("due", 0)) == 0: break
	var keeper: Enemy = s["mobs"][0]
	ok(keeper.depth == 5 and keeper.d.has("boss") and W.depth_boss == keeper and keeper.d["n"] == "第 5 层洞主 剑影·赵铁背", "the fifth is held by a master's shade: %s" % keeper.d["n"])
	ok(keeper.body.find_children("*", "MeshInstance3D", true, false)[0].material_override is StandardMaterial3D, "one can see through him")
	ok(s["mobs"].size() == 2 and not s["mobs"][1].elite, "with one guard")
	var plain: Enemy = W.spawn_enemy(kind1, s["pos"], {"hp_mul": W.trial_mul().x})
	ok(plain.max_hp > hp1 * 1.2, "foes here are tougher than the first (%d > %d)" % [plain.max_hp, hp1])
	plain.queue_free()
	W._trial_clear(s["pos"])
	ok(W.trial_n == 4, "no other group opens the way past a held floor")
	await wait(0.5)
	ok(m.ui.boss_box.visible and keeper.clock == 0.0, "his name is on the screen, and the clock waits for the first blow")
	W.hit(keeper, 5.0, 0.0, Vector3.FORWARD, false, {})
	await wait(1.0)
	ok(keeper.clock > 0.5 and m.ui.boss_clock.visible and "用时 0:0" in m.ui.boss_clock.text, "then it runs: %s" % m.ui.boss_clock.text)
	silver0 = int(st["silver"])
	var insight := int(st.get("boon_due", 0))
	said.clear()
	await beat(s)
	await wait(0.2)
	ok(W.trial_n == 5 and hails.size() == 1 and hails[0][0] == "第 5 层已破" and str(hails[0][1]).contains("赏银 40 两"), "five in a row is hailed: %s" % str(hails))
	ok(int(st["silver"]) >= silver0 + 40 and int(st["trial"]["best"]) == 5 and int(st["trial"]["paid"]) == 1 and int(Saga.rec().get("cave", 0)) == 5, "paid once, and written in the record")
	ok(float(st["trial"]["t"]["zhao"]) > 0.5 and said.any(func(t): return "头一回的纪录" in t), "his time is kept: %s" % str(said))
	ok(int(st.get("boon_due", 0)) == insight, "a shade is no master: there is no insight to be had from him")
	ok(W.depth_boss == null and W.depth_i() == 1 and "第 6 层 · 寒窟" in W.cave_line(), "the cave has changed below: %s" % W.cave_line())
	for k in 300:
		await get_tree().physics_frame
		if s["done"] and not s["mobs"].is_empty() and is_instance_valid(s["mobs"][0]) and not s["mobs"][0].dead and int(s.get("due", 0)) == 0: break
	ok(s["mobs"].all(func(e): return e.kind in W.DEPTH_FOES[1]), "and so have its foes: %s" % str(s["mobs"].map(func(e): return e.kind)))
	await m.go("bamboo", "cave")
	await m.go("cave", "bamboo")
	W = m.world; hero = m.hero
	ok(W.trial_n == 0 and W.trial_best() == 5 and m.area.subtitle.contains("5"), "coming back starts again, and the cave remembers: %s" % m.area.subtitle)
	Lang.set_lang("en")
	ok(Lang.t("试剑 · 第 %d 层已破" % 7) == "Trial · Floor 7 cleared" and Lang.t(m.area.subtitle).contains("record is floor 5") and Lang._cjk.search(Lang.t("第 5 层洞主 剑影·赵铁背")) == null and Lang._cjk.search(Lang.t("剑影·赵铁背　用时 0:42　头一回的纪录")) == null and Lang._cjk.search(Lang.t("剑影·赵铁背　用时 0:42　新纪录！原先 1:03")) == null and Lang._cjk.search(Lang.t(str(hails[0][1]))) == null, "and it reads in English")
	Lang.set_lang("zh")
	# ---- 再入江湖: the road again, with what was learned on the last
	st = Game.state
	ok(not Game.new_game_plus() and Game.ng() == 0, "there is no beginning again before an ending")
	var first: Enemy = W.spawn_enemy("bandit", hero.global_position + Vector3(6.0, 0, 0))
	var hp_a: int = first.max_hp
	var xp_a := int(first.d["xp"])
	var harm_a := int(first.d["atks"][0]["d"])
	first.queue_free()
	st["ended"] = "hero"; st["lv"] = 9; st["silver"] = 777; st["f"]["bandit"] = "fought"; st["kc"] = {"bandit": 3}
	var arts: Array = st["known"].duplicate()
	var bag: Array = st["inv"].duplicate()
	var rate_a: float = Game.elite_rate()
	ok(Game.new_game_plus(), "after an ending the journey can begin again")
	st = Game.state
	ok(Game.ng() == 1 and int(st["lv"]) == 9 and int(st["silver"]) == 777 and st["known"] == arts and st["inv"] == bag and st["eq"]["wep"] == "w1", "level, silver, arts and gear come along")
	ok(st["f"].is_empty() and str(st["ended"]) == "" and not st.has("kc") and st["area"] == "town" and int(st["trial"]["best"]) == 5 and st["trial"].has("t") and not st["trial"].has("paid"), "the story starts clean, and the cave's prizes can be won again")
	ok(int(Saga.rec().get("ng", 0)) == 1 and is_equal_approx(Game.elite_rate(), rate_a * 2.0), "it is written in the record, and elites lead twice as often")
	var again: Enemy = W.spawn_enemy("bandit", hero.global_position + Vector3(6.0, 0, 0))
	ok(absf(again.max_hp - hp_a * 1.8) <= 2.0 and absf(int(again.d["atks"][0]["d"]) - harm_a * 1.4) <= 1.0 and absf(int(again.d["xp"]) - xp_a * 1.5) <= 1.0, "every foe is tougher, hits harder and teaches more (%d -> %d, %d -> %d, %d -> %d)" % [hp_a, again.max_hp, harm_a, int(again.d["atks"][0]["d"]), xp_a, int(again.d["xp"])])
	var mate: Enemy = W.spawn_enemy("bandit", hero.global_position + Vector3(6.0, 0, 3.0), {"spar": true})
	ok(mate.max_hp < hp_a + 1, "but a sparring partner is as before")
	st["ng"] = 99
	ok(Game.ng_mul() == Vector3(5.0, 3.0, 3.5) and Game.elite_rate() <= 0.4, "and it stops growing after the fifth time")
	st["ng"] = 1
	Lang.set_lang("en")
	ok(Lang.t("再入江湖") == "Into the World Again" and Lang._cjk.search(Lang.t("第 %d 次 · 武学装备如故，江湖更险" % 2)) == null, "it reads in English")
	Lang.set_lang("zh")
	await Sfx.finish_review()
	print("DONE fails=%d" % fails)
	get_tree().quit(1 if fails else 0)

extends Node
## 气势, 战评, the pace on an empty road, and where a blow came from.
## Run like arts_t.gd: -- --quality=0 --run=res://tests/flow_t.gd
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
func foe(ahead: float, hp := 99999) -> Enemy:
	var e: Enemy = W.spawn_enemy("bandit", hero.global_position + hero.fwd() * ahead)
	e.max_hp = hp; e.hp = hp
	e.stun = 60.0
	return e
func clear() -> void:
	for e in W.enemies.duplicate():
		if is_instance_valid(e): e.queue_free()
	W.enemies.clear()
	W.eng = {}; W.combo = 0; W._mo_tier = 0
	st["hp"] = st["mhp"]
	said.clear()
	await wait(0.2)
## Lands `n` blows of `dmg` with the combo held at `at`, and returns what they took.
func blows(e: Enemy, n: int, dmg: float, at: int, o := {}) -> int:
	var h0 := int(e.hp)
	for i in n:
		W.combo = at
		W.hit(e, dmg, 0.0, hero.fwd(), false, o)
	return h0 - int(e.hp)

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

	# ---- the rule of 战评
	var G := func(h: float, c: int, b := false): return World.fight_grade(h, c, b)
	ok(G.call(0.0, 8) == 2 and G.call(0.0, 7) == 1, "unhurt with eight in a row is 甲, with seven 乙")
	ok(G.call(0.15, 15) == 2 and G.call(0.15, 14) == 1 and G.call(0.16, 15) == 1, "a scratch needs fifteen in a row for 甲")
	ok(G.call(0.4, 0) == 0 and G.call(0.4, 8) == 1 and G.call(0.41, 8) == 0 and G.call(0.9, 15) == 1, "a mauling is 丙 unless the combo was long")
	ok(G.call(0.6, 15, true) == 2 and G.call(0.6, 15) == 1 and G.call(1.2, 8, true) == 1 and G.call(1.21, 8, true) == 0, "a boss, minutes in the beating, allows far more hurt")

	# ---- 气势: the steps, and what they do to a blow
	await clear()
	var steps: Array = []
	for c in [0, 5, 6, 11, 12, 19, 20, 60]:
		W.combo = c
		steps.append([W.momentum_tier(), snappedf(W.momentum_mul(), 0.01)])
	ok(steps == [[0, 1.0], [0, 1.0], [1, 1.1], [1, 1.1], [2, 1.2], [2, 1.2], [3, 1.3], [3, 1.3]], "6, 12 and 20 in a row are worth 10, 20 and 30%% %s" % str(steps))
	var e := foe(3.0)
	var plain := blows(e, 150, 100.0, 0, {"crit": true})      # all crits, so luck does not blur the comparison
	var high := blows(e, 150, 100.0, 30, {"crit": true})
	ok(float(high) / plain > 1.22 and float(high) / plain < 1.38, "at full 气势 a blow takes about 30%% more (%d against %d)" % [high, plain])
	var x0 := blows(e, 5, 100.0, 0, {"exact": true})
	var x1 := blows(e, 5, 100.0, 30, {"exact": true})
	ok(x0 == x1 and x0 == 500, "a 处决 takes exactly what it means to (%d, %d)" % [x0, x1])
	Coop.pvp = true
	W.combo = 30
	var pv_t: int = W.momentum_tier()
	Coop.pvp = false
	ok(pv_t == 0, "no 气势 in 门派争锋")
	W.combo = 5; W._mo_tier = 0
	W.hit(e, 10.0, 0.0, hero.fwd())
	ok(W.combo == 6 and W._mo_tier == 1, "the sixth blow raises it")
	W.combo = 0
	W.hit(e, 10.0, 0.0, hero.fwd())
	ok(W._mo_tier == 0, "and a broken combo starts again from nothing")
	hero.hurt(5.0, hero.global_position + hero.fwd() * 2.0)
	ok(W.combo == 0 and W.hurt_src.distance_to(hero.global_position + hero.fwd() * 2.0) < 0.1, "a blow taken breaks it, and the game knows where it came from")

	# ---- 战评: a clean fight with a long combo is 甲 and pays
	var learned := func() -> int:
		var n := 0
		for k in st["sl"]:
			n += int(st["sl"][k]["lv"]) * 100000 + int(st["sl"][k]["xp"])
		return n
	var learn0: int = learned.call()
	await clear()
	hero.invulnerable = 0.0
	var three: Array = [foe(3.0, 400), foe(3.5, 400), foe(4.0, 400)]
	for f in three:
		blows(f, 3, 20.0, W.combo)      # nine light blows to open
	ok(not W.eng.is_empty() and W.eng["kills"] == 0, "the first blow opens the fight")
	W.combo = 9
	var s0 := int(st["silver"])
	for f in three:
		W.hit(f, 99999.0, 0.0, hero.fwd(), false, {"exact": true})
	var dropped := int(st["silver"]) - s0
	ok(W.eng.get("kills", 0) == 3 and W.eng["silver"] == dropped and dropped >= 3, "three fall and their silver is counted (%d)" % dropped)
	ok(said.filter(func(t): return t.begins_with("战评")).is_empty(), "nothing is said while the fight is on")
	await wait(2.6)       # the last one of a long combo falls in slow motion
	var line: String = said.filter(func(t): return t.begins_with("战评"))[0] if said.any(func(t): return t.begins_with("战评")) else ""
	var pay := int(st["silver"]) - s0 - dropped
	ok(line.begins_with("战评 甲 · 无伤 · ") and line.ends_with("赏银 +%d · 悟得残页" % pay) and pay == maxi(6, int(round(dropped * 0.3))), "and it is called: %s" % line)
	ok(Game.stat_get("jia") == 1 and W.eng.is_empty(), "a 甲 is kept in the record")
	await wait(0.8)
	ok(learned.call() > learn0, "and it leaves a page of a manual behind")

	# ---- hurt badly with a short combo: 丙, and no silver
	await clear()
	three = [foe(3.0, 50), foe(3.5, 50), foe(4.0, 50)]
	W.took(float(st["mhp"]) * 0.5, hero.global_position)
	s0 = int(st["silver"])
	for f in three:
		W.combo = 0
		W.hit(f, 99999.0, 0.0, hero.fwd(), false, {"exact": true})
	dropped = int(st["silver"]) - s0
	await wait(1.4)
	ok(said.has("战评 丙") and int(st["silver"]) - s0 == dropped and Game.stat_get("jia") == 1, "a mauling is 丙 and pays nothing %s" % str(said))

	# ---- 试剑洞 fills again: a fight there is called but neither paid nor recorded
	await clear()
	var id0: String = W.area.area_id
	W.area.area_id = "cave"
	three = [foe(3.0, 50), foe(3.5, 50), foe(4.0, 50)]
	s0 = int(st["silver"])
	for f in three:
		W.combo = 9
		W.hit(f, 99999.0, 0.0, hero.fwd(), false, {"exact": true})
	dropped = int(st["silver"]) - s0
	await wait(2.6)
	W.area.area_id = id0
	ok(said.any(func(t): return t.begins_with("战评 甲") and not ("赏银" in t)) and int(st["silver"]) - s0 == dropped and Game.stat_get("jia") == 1, "in the training cave a 甲 is called, not paid %s" % str(said))

	# ---- two kills are not a fight worth calling; nor is sparring
	await clear()
	var two: Array = [foe(3.0, 50), foe(3.5, 50)]
	for f in two:
		W.hit(f, 99999.0, 0.0, hero.fwd(), false, {"exact": true})
	await wait(1.4)
	ok(said.filter(func(t): return t.begins_with("战评")).is_empty() and W.eng.is_empty(), "two kills pass without a word")
	W.fight = {"spar": true, "list": [], "on_clear": "", "on_fail": ""}
	W._eng_open()
	var spar_open: bool = not W.eng.is_empty()
	W.fight = {}
	ok(not spar_open, "sparring is not graded")

	# ---- 赶路: quicker on an empty road, and not once a foe is near
	await clear()
	await wait(1.6)
	ok(is_equal_approx(W.travel_k(), 1.3), "with no one about the hero makes better time (%.2f)" % W.travel_k())
	Input.action_press("move_fwd")
	Input.action_press("sprint")
	await wait(0.6)
	var v_road: float = Vector2(hero.velocity.x, hero.velocity.z).length()
	var near_foe := foe(6.0)
	await wait(0.3)
	var v_fight: float = Vector2(hero.velocity.x, hero.velocity.z).length()
	Input.action_release("move_fwd")
	Input.action_release("sprint")
	ok(is_equal_approx(W.travel_k(), 1.0) and absf(v_road - hero.SPEED * 1.3) < 0.3 and absf(v_fight - hero.SPEED) < 0.3, "%.1f on the road, %.1f with a foe near" % [v_road, v_fight])
	near_foe.queue_free()
	Coop.pvp = true
	await wait(1.6)
	var pv_k: float = W.travel_k()
	Coop.pvp = false
	ok(is_equal_approx(pv_k, 1.0), "and never in 门派争锋")

	# ---- 奥义: the move is named, and the view stays where the player set it
	await clear()
	await wait(1.0)
	foe(3.0)
	var rig = m.rig
	var d0: float = rig.cam.global_position.distance_to(hero.global_position)
	var near_d := INF
	var min_fov := INF
	var cuts := 0
	Brawl._start_ao(hero, "yunxia", "华山", 0.5)
	ok(str(m.ui.cut.get("title", "")).begins_with("奥义·") and not m.ui.cut["bars"], "an 奥义 is named, with no bars")
	for i in 90:
		await get_tree().process_frame
		cuts += 0 if rig.cine.is_empty() else 1
		near_d = minf(near_d, rig.cam.global_position.distance_to(hero.global_position))
		min_fov = minf(min_fov, rig.cam.fov)
	ok(cuts == 0 and near_d > d0 - 0.5 and min_fov > 57.0, "and the camera does not close in (%.1f m, then %.1f at the least; %.0f degrees)" % [d0, near_d, min_fov])
	W.cine(hero.global_position, 0.4, "处决")
	ok(not rig.cine.is_empty() and m.ui.cut["bars"], "a 处决 still has its close-up")
	await wait(1.0)
	await Sfx.finish_review()
	print("DONE fails=%d" % fails)
	get_tree().quit(1 if fails else 0)

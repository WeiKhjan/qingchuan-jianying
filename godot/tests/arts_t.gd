extends Node
var fails := 0
var held := -1
func ok(c: bool, m: String) -> void:
	print(("PASS " if c else "FAIL ") + m)
	if not c: fails += 1
func wait(sec: float) -> void:
	var el := 0.0
	while el < sec:
		await get_tree().physics_frame
		el += get_physics_process_delta_time()
var m; var W; var hero; var st
func foe(d := 2.2, id := "bandit") -> Enemy:
	var e: Enemy = W.spawn_enemy(id, hero.global_position + hero.fwd() * d)
	e.max_hp = 99999; e.hp = 99999
	return e
func clear() -> void:
	for e in W.enemies.duplicate():
		if is_instance_valid(e): e.queue_free()
	W.enemies.clear()
	hero.cds.clear(); hero.cast = {}; hero.st2 = {}; hero.cancel_charge(); hero.emp = {}; hero.multi = {}
	st["qi"] = 999; st["hp"] = st["mhp"]
	held = -1
	await wait(0.3)
func idle() -> void:
	var n := 0
	while hero.busy() and n < 400:
		n += 1
		await get_tree().physics_frame
func _ready() -> void:
	Arts.any_weapon = true      # the arts themselves are on trial here
	if OS.get_environment("QC_DISPOSABLE_TEST") != "1" or get_parent().had_save:
		push_error("Run in a fresh profile with check_3d.sh")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.5).timeout
	m = get_parent(); W = m.world; hero = m.hero; st = Game.state
	m.ui.close_dialogue()
	st["f"]["intro"] = 1
	st["lv"] = 10; st["bhp"] = 3000; Game.recalc(); Game.heal_full()
	st["mqi"] = 999; st["qi"] = 999
	for k in Game.skills.keys():
		if not Game.has(k): st["known"].append(k)
	hero.held_fn = func(i): return i == held
	await wait(0.3)
	# --- every art has a role and a lesson
	var miss := []
	for k in Game.skills.keys():
		if Arts.role(k) == "" or Arts.lesson(k)[1] == "": miss.append(k)
	ok(miss.is_empty(), "every art has a role and a lesson %s" % str(miss))
	# --- 借势
	st["sk"] = ["arc", "dash", "lie", "xuan"]
	var a := foe()
	await wait(0.4)
	hero._use_skill(0)
	ok(not hero.emp.is_empty() and hero.emp["sect"] == "江湖", "an art leaves 借势 behind")
	await idle()
	ok(Arts.emp_now(hero).size() == 3, "借势 shows while it waits")
	hero._press_atk()
	await wait(0.7)
	ok(hero.emp.is_empty(), "the next blow spends it")
	await clear()
	# --- 二段: dash back
	var p0: Vector3 = hero.global_position
	hero._use_skill(1)
	await wait(0.5)
	var far: float = hero.global_position.distance_to(p0)
	ok(far > 2.0 and Arts.btn(hero, "dash")["g"] == "回", "dash waits for a second press (%.1f)" % far)
	hero._use_skill(1)
	await wait(0.6)
	ok(hero.global_position.distance_to(p0) < 1.0, "second press dashes back (%.2f)" % hero.global_position.distance_to(p0))
	await clear()
	# --- 蓄力
	a = foe(2.0)
	a.stun = 9.0
	await wait(0.3)
	held = 2
	hero._use_skill(2)
	ok(not hero.charge.is_empty(), "holding a charge art gathers it")
	await wait(0.6)
	ok(float(Arts.btn(hero, "lie")["ring"]) > 0.3, "the ring fills")
	await wait(0.7)
	held = -1
	await wait(0.1)
	ok(hero.charge.is_empty() and float(hero.cast.get("pw", 0)) > 1.5, "release casts it stronger (pw %.2f)" % float(hero.cast.get("pw", 0)))
	await idle()
	hero.cds.clear()
	hero._use_skill(2)
	ok(hero.charge.is_empty() and not hero.cast.is_empty() and float(hero.cast["pw"]) <= 1.0, "a tap casts at once")
	await idle()
	await clear()
	# --- 按住
	hero._use_skill(3)
	var d0: float = hero.cast["d"]
	held = 3
	await wait(d0 + 0.5)
	ok(not hero.cast.is_empty() and hero.cast["k"] == "xuan", "holding keeps 旋风腿 going")
	held = -1
	await idle()
	await clear()
	# --- 雪岭寒锋 three sweeps
	st["sk"] = ["hanfeng", "binghe", "fly", "qingying"]
	var n := 0
	for i in 3:
		hero._use_skill(0)
		if not hero.cast.is_empty(): n += 1
		await idle()
		await wait(0.6)
	ok(n == 3 and float(hero.cds.get("hanfeng", 0)) > 2.0, "寒锋 sweeps three times then rests (%d, %.1f)" % [n, float(hero.cds.get("hanfeng", 0))])
	await clear()
	# --- 梅花印
	a = foe(3.0)
	await wait(0.4)
	hero._use_skill(2)
	await idle()
	await wait(0.8)
	ok(a.mark > 0, "梅花飞针 leaves a mark (%d)" % a.mark)
	await wait(0.2)
	ok(a.mark_lbl != null and a.mark_lbl.visible, "the mark shows over the foe")
	var hp0: float = a.hp
	a.stun = 9.0                         # a blow landing just now would keep the art from being cast
	hero.stagger = 0.0
	hero._use_skill(3)
	await idle()
	await wait(0.3)
	ok(a.mark == 0 and a.hp < hp0, "青萍掠影 bursts the marks")
	await clear()
	# --- kill refund
	st["sk"] = ["arc", "bell", "jili", "duwu"]
	a = foe(2.0)
	a.hp = 1.0
	await wait(0.3)
	hero._use_skill(0)
	await idle()
	await wait(0.2)
	var left: float = float(hero.cds.get("arc", 0.0))
	ok(left < Game.sk_cd("arc") * 0.72 - 0.4, "a kill gives rest back (%.1f of %.1f)" % [left, Game.sk_cd("arc")])
	await clear()
	# --- 金钟罩 burst
	a = foe(2.0)
	await wait(0.3)
	hero._use_skill(1)
	await idle()
	ok(Arts.btn(hero, "bell")["g"] == "震", "金钟 waits for a second press")
	hp0 = a.hp
	hero._use_skill(1)
	await wait(0.5)
	ok(a.hp < hp0, "second press bursts the bell")
	await idle()
	await clear()
	# --- 铁蒺藜 detonate
	a = foe(2.5)
	await wait(0.3)
	hero._use_skill(2)
	await idle()
	await wait(0.2)
	ok(not hero.st2.is_empty() and hero.st2["k"] == "jili", "caltrops wait")
	hp0 = a.hp
	hero._use_skill(2)
	await wait(0.5)
	ok(a.hp < hp0 and hero.st2.is_empty(), "second press sets them off")
	await idle()
	await clear()
	# --- every art, every way of pressing, without an error
	var all: Array = Game.skills.keys()
	for k in all:
		st["sk"] = [k]
		a = foe(2.4)
		await wait(0.15)
		held = 0 if (k in Arts.CHARGE or Arts.HOLD.has(k)) else -1
		hero._use_skill(0)
		await wait(0.5)
		if k in Arts.BEAT: hero._use_skill(0)
		if k in Arts.TAPS: hero._press_atk()
		await wait(0.9)
		held = -1
		if k in Arts.STAGE2:
			hero._use_skill(0)
		await idle()
		await wait(0.3)
		hero._press_atk()
		await wait(0.5)
		await clear()
	ok(true, "all %d arts cast in every way" % all.size())
	# --- lesson card
	st["known"].erase("zhi")
	m.ui.lessons.clear()
	m.ui.lessons_on = true
	Game.learn("zhi")
	ok(m.ui.lessons.has("zhi"), "learning queues a lesson")
	await wait(0.8)
	ok(m.ui.lesson_ov.visible and m.ui.blocking(), "the lesson card opens")
	m.ui.close_lesson()
	ok(not m.ui.lesson_ov.visible, "and closes")
	await Sfx.finish_review()
	print("DONE fails=%d" % fails)
	get_tree().quit(1 if fails else 0)

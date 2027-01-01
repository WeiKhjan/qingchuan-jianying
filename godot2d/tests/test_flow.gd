extends Node
## 气势 (the combo pays), 战评 (a fight ends with a grade), 赶路 (faster over empty ground) and the
## 难度 setting. No relay needed.
var M: Node
var q: Array = []
var wait := 0
var fails := 0
var n_ok := 0
var until := 0.0
var foes: Array = []
var mark := {}
var mark2 := ""

func ok(c: bool, s: String) -> void:
	print(("ok   " if c else "FAIL ") + s)
	n_ok += 1
	if not c:
		fails += 1

func _ready() -> void:
	M = load("res://main.tscn").instantiate()
	add_child(M)
	q.append(func(): G.U._start(false); wait = 60)
	q.append(func(): G.U.close_dlg(); M.load_area("bamboo"); wait = 30)
	q.append(_bare)
	q.append(_momentum)
	q.append(_rule)
	_grades()
	_travel()
	q.append(_difficulty)
	q.append(_finish)

## the bamboo grove with no walls and no one coming
func _bare() -> void:
	M.COL.clear()
	M.SPAWNS.clear()
	M.TRIG.clear()
	_clear()
	G.S.mhp = 1000
	G.S.bhp = 1000
	G.S.hp = 1000.0
	D.EQ["t_calm"] = {"s": "acc", "n": "试招石", "crit": -1.0}       # no 会心, so the numbers can be compared
	G.S.eq.acc = "t_calm"
	_home()

func _home() -> void:
	M.locked = null
	M.P.x = 0.0
	M.P.z = -12.0
	M.P.kx = 0.0
	M.P.kz = 0.0
	M.P.atk = -1
	M.P.cast = null
	M.P.inv = 0.0
	M.P.combo = 0
	M.IN.jx = 0.0
	M.IN.jy = 0.0

func _foe(dx: float, dz: float, o := {}) -> Dictionary:
	var e: Dictionary = M.spawn_enemy("bandit", M.P.x + dx, M.P.z + dz, o)
	e.stun = 999.0
	e.d.xp = 0               # no level gained in the middle of a count
	e.pages = 0.0
	foes.append(e)
	return e

func _clear() -> void:
	for e in M.EN.duplicate():
		if not e.dead:
			e.hp = 0
			M.kill_enemy(e, true)
	foes = []
	M.fight = null
	M.eng = null
	if G.U.dl != null:
		G.U.close_dlg()
	M.pending_dlg = null
	if G.U.state != "play":
		G.U.hide_ov()
	M.P.dead = false

## the mean of n blows of 1000 at a combo count held at c
func _mean(e: Dictionary, c: int, n := 80) -> float:
	var tot := 0.0
	for i in n:
		M.P.combo = c
		e.hp = 9.0e8
		tot += M.hit_e(e, 1000.0, 0.0, 0.0, 1.0, false, {})
	return tot / n

# ---------------------------------------------------------------- 气势
func _momentum() -> void:
	for p in [[0, 0, 1.0], [5, 0, 1.0], [6, 1, 1.1], [11, 1, 1.1], [12, 2, 1.2], [19, 2, 1.2], [20, 3, 1.3], [60, 3, 1.3]]:
		M.P.combo = p[0]
		ok(M.momentum_tier() == p[1] and is_equal_approx(M.momentum_mul(), p[2]), "combo %d is 气势 %d, x%.1f" % p)
	var e := _foe(0.0, 3.0)
	e.mhp = 9.0e8
	var base := _mean(e, 0)
	ok(absf(base - 1000.0) < 30.0, "a blow of 1000 with no combo deals about 1000 (%.0f)" % base)
	for p in [[6, 1.1], [12, 1.2], [20, 1.3]]:
		var m := _mean(e, p[0])
		ok(absf(m / 1000.0 - p[1]) < 0.03, "at combo %d blows land x%.1f (%.3f)" % [p[0], p[1], m / 1000.0])
	M.P.combo = 25
	e.hp = 9.0e8
	ok(M.hit_e(e, 1000.0, 0.0, 0.0, 1.0, false, {"exact": true, "exe": true}) == 1000, "a 处决 deals just what it means to, whatever the combo")
	# reaching a tier is shown over the hero
	M.P.combo = 5
	e.hp = 9.0e8
	M.hit_e(e, 10.0, 0.0, 0.0, 1.0, false, {})
	ok(M.P.combo == 6 and G.U.NUMS.any(func(n): return n.t == "气势·一" and float(n.l) > 0.0), "the sixth blow of a combo calls 气势·一")
	M.P.combo = 19
	M.hit_e(e, 10.0, 0.0, 0.0, 1.0, false, {})
	ok(G.U.NUMS.any(func(n): return n.t == "气势·三" and float(n.l) > 0.0), "and the twentieth 气势·三")
	# another player's blow, as their game counted it, is left alone
	M.P.combo = 25
	e.hp = 9.0e8
	ok(M.hit_e(e, 1000.0, 0.0, 0.0, 1.0, false, {"net": true}) <= 1100, "a blow counted by another game is not raised again")
	Coop.pvp = true
	M.P.combo = 25
	ok(M.momentum_tier() == 0 and is_equal_approx(M.momentum_mul(), 1.0), "门派争锋 has no 气势")
	Coop.pvp = false
	# being hit ends it
	M.P.combo = 25
	M.P.inv = 0.0
	M.hurt_p(5.0, M.P.x, M.P.z + 2.0)
	ok(M.P.combo == 0 and M.momentum_tier() == 0, "a blow taken ends the combo and its 气势")
	_clear()
	_home()
	G.S.hp = 1000.0

# ---------------------------------------------------------------- 战评: the rule
func _rule() -> void:
	var W := M
	ok(W.fight_grade(0.0, 0, false) == 1 and W.fight_grade(0.0, 8, false) == 2, "untouched is 乙 on its own, 甲 with a combo of eight")
	ok(W.fight_grade(0.15, 15, false) == 2 and W.fight_grade(0.15, 14, false) == 1 and W.fight_grade(0.151, 15, false) == 1, "15% lost needs a combo of fifteen for 甲")
	ok(W.fight_grade(0.40, 8, false) == 1 and W.fight_grade(0.40, 7, false) == 0 and W.fight_grade(0.41, 14, false) == 0 and W.fight_grade(0.41, 15, false) == 1, "40% lost and a combo of eight is 乙; beyond that only fifteen saves it")
	ok(W.fight_grade(0.60, 15, true) == 2 and W.fight_grade(0.60, 15, false) == 1 and W.fight_grade(1.20, 8, true) == 1 and W.fight_grade(1.21, 8, true) == 0, "a boss, minutes in the beating, allows far more hurt (60% and 120%)")
	ok(W.grade_silver(2, 10) == 6 and W.grade_silver(2, 100) == 30 and W.grade_silver(1, 10) == 3 and W.grade_silver(1, 100) == 15 and W.grade_silver(0, 100) == 0, "甲 pays 30% (6 at least), 乙 15% (3 at least), 丙 nothing")
	ok(W.grade_line(2, true, 14, 18) == "战评 甲 · 无伤 · 14 连 · 赏银 +18" and W.grade_line(1, false, 9, 5) == "战评 乙 · 9 连 · 赏银 +5" and W.grade_line(0, false, 1, 0) == "战评 丙", "the line reads as designed")

# ---------------------------------------------------------------- 战评: fights
## a fight of n bandits (the first an elite if asked), felled with the combo at c after losing `hurt` of the hero's 气血
func _fight(n: int, c: int, hurt: float, elite := false) -> void:
	_home()
	G.S.hp = float(G.S.mhp)
	G.U.grade_txt = ""
	G.U.grade_t = 0.0
	M.eng = null
	for i in n:
		_foe(-2.0 + i * 2.0, 3.5, {"elite": elite and i == 0})
	mark = {"silver": int(G.S.silver), "jia": int(Saga.st("jia")), "n": n, "hurt": hurt, "c": c}

func _fell() -> void:
	# what the fight costs is counted while enemies are about
	if float(mark.hurt) > 0.0:
		G.S.hp = float(G.S.hp) - float(mark.hurt) * float(G.S.mhp)
	wait = 3

func _fell2() -> void:
	var s0 := int(G.S.silver)
	for e in foes:
		M.P.combo = maxi(0, int(mark.c) - 1)
		M.hit_e(e, 9.0e8, 0.0, 0.0, 1.0, false, {})
	mark.got = int(G.S.silver) - s0
	mark.eng = M.eng.duplicate() if M.eng != null else {}
	foes = []
	until = M.now + 1.6

## Everything learned so far, as one number that only grows.
func _learned() -> int:
	var n := int(G.S.silver)
	for k in G.S.sl:
		n += int(G.S.sl[k].lv) * 100000 + int(G.S.sl[k].xp)
	return n

func _grades() -> void:
	# 甲: untouched, a long combo
	q.append(func(): _fight(3, 16, 0.0); wait = 3)
	q.append(_fell)
	q.append(_fell2)
	q.append(func():
		var bonus := maxi(6, int(round(int(mark.got) * 0.3)))
		ok(int(mark.eng.get("kills", 0)) == 3 and int(mark.eng.get("silver", -1)) == int(mark.got) and int(mark.got) >= 3, "the fight counted three kills and their silver (%d 两)" % int(mark.got))
		ok(M.eng == null and G.U.grade_txt.begins_with("战评 甲 · 无伤 · ") and G.U.grade_txt.ends_with("赏银 +%d" % bonus) and G.U.grade_n == 2, "it ends 甲: " + G.U.grade_txt)
		ok(int(G.S.silver) == int(mark.silver) + int(mark.got) + bonus, "and pays 30%% of the silver that fell, six at least (+%d)" % bonus)
		ok(int(Saga.st("jia")) == int(mark.jia) + 1, "甲 is counted in the record")
		mark.learn = _learned()
		wait = 50)
	q.append(func():
		ok(_learned() > int(mark.learn), "and it leaves a page of a manual behind"))
	# 乙: 30% lost, a combo of eight
	q.append(func(): _fight(3, 8, 0.3); wait = 3)
	q.append(_fell)
	q.append(_fell2)
	q.append(func():
		var bonus := maxi(3, int(round(int(mark.got) * 0.15)))
		ok(absf(float(mark.eng.get("hurt", 0.0)) - 0.3 * float(G.S.mhp)) < 1.0, "what the fight cost is counted (%.0f)" % float(mark.eng.get("hurt", 0.0)))
		ok(G.U.grade_txt.begins_with("战评 乙 · ") and not ("无伤" in G.U.grade_txt) and G.U.grade_n == 1, "30% lost with a combo of eight is 乙: " + G.U.grade_txt)
		ok(int(G.S.silver) == int(mark.silver) + int(mark.got) + bonus and int(Saga.st("jia")) == int(mark.jia), "it pays 15%%, three at least (+%d), and is not a 甲" % bonus))
	# 丙: half lost, no combo to speak of
	q.append(func(): _fight(3, 0, 0.5); wait = 3)
	q.append(_fell)
	q.append(_fell2)
	q.append(func():
		ok(G.U.grade_txt.begins_with("战评 丙") and not ("赏银" in G.U.grade_txt) and int(G.S.silver) == int(mark.silver) + int(mark.got), "half lost with no combo is 丙 and pays nothing: " + G.U.grade_txt))
	# two kills are not a fight worth a grade
	q.append(func(): _fight(2, 16, 0.0); wait = 3)
	q.append(_fell)
	q.append(_fell2)
	q.append(func():
		ok(M.eng == null and G.U.grade_txt == "" and int(G.S.silver) == int(mark.silver) + int(mark.got), "two kills are not graded"))
	# but one elite is
	q.append(func(): _fight(1, 16, 0.0, true); wait = 3)
	q.append(_fell)
	q.append(_fell2)
	q.append(func():
		ok(G.U.grade_txt.begins_with("战评 甲"), "an elite alone is: " + G.U.grade_txt))
	# 试剑洞 fills again: a fight there is called but neither paid nor recorded
	q.append(func(): mark2 = str(G.S.area); G.S.area = "cave"; _fight(3, 16, 0.0); wait = 3)
	q.append(_fell)
	q.append(_fell2)
	q.append(func():
		G.S.area = mark2
		ok(G.U.grade_txt.begins_with("战评 甲") and not ("赏银" in G.U.grade_txt) and int(G.S.silver) == int(mark.silver) + int(mark.got) and int(Saga.st("jia")) == int(mark.jia), "in the training cave a 甲 is called, not paid: " + G.U.grade_txt))
	# sparring is never graded
	q.append(func():
		_fight(0, 0, 0.0)
		for i in 3:
			_foe(-2.0 + i * 2.0, 3.5, {"spar": true})
		wait = 3)
	q.append(func():
		for e in foes:
			M.hit_e(e, 9.0e8, 0.0, 0.0, 1.0, false, {})
		ok(M.eng == null, "blows on sparring partners open no count")
		foes = []
		until = M.now + 1.4)
	q.append(func():
		ok(G.U.grade_txt == "", "and sparring gets no grade")
		_clear())

# ---------------------------------------------------------------- 赶路
func _travel() -> void:
	q.append(func():
		_clear()
		_home()
		until = M.now + 1.8)
	q.append(func():
		ok(is_equal_approx(M.travel_k(), 1.3), "with no enemy about the pace rises to x1.3 (%.2f)" % M.travel_k())
		mark = {"x": float(M.P.x), "t": float(M.now)}
		M.IN.jx = 1.0
		until = M.now + 0.6)
	q.append(func():
		var v := (float(M.P.x) - float(mark.x)) / (float(M.now) - float(mark.t))
		ok(absf(v - 6.6 * 1.3) < 0.5, "and the hero covers ground at %.2f a second (8.58)" % v)
		M.IN.jx = 0.0
		_foe(0.0, 9.0)
		wait = 4)
	q.append(func():
		ok(is_equal_approx(M.travel_k(), 1.0), "an enemy near drops it at once (%.2f)" % M.travel_k())
		mark = {"x": float(M.P.x), "t": float(M.now)}
		M.IN.jx = 1.0
		until = M.now + 0.6)
	q.append(func():
		var v := (float(M.P.x) - float(mark.x)) / (float(M.now) - float(mark.t))
		ok(absf(v - 6.6) < 0.4, "and the hero is back to %.2f a second (6.6)" % v)
		M.IN.jx = 0.0
		_clear()
		_home()
		until = M.now + 1.8)
	q.append(func():
		ok(is_equal_approx(M.travel_k(), 1.3), "it comes back once the ground is clear again")
		Coop.pvp = true
		M._flow_tick(0.016)
		ok(is_equal_approx(M.travel_k(), 1.0), "门派争锋 has no travel pace")
		Coop.pvp = false)

# ---------------------------------------------------------------- 难度
func _numbers(o := {}) -> Array:
	var e: Dictionary = M.spawn_enemy("bandit", M.P.x, M.P.z + 12.0, o)
	var r := [int(e.mhp), int(e.d.atks[0].d), float(e.d.atks[0].w), float(e.dfk)]
	e.hp = 0
	M.kill_enemy(e, true)
	return r

func _difficulty() -> void:
	var b: Dictionary = D.ED.bandit
	var hp0 := int(round(int(b.hp) * M.HP_MOB))
	ok(G.diff() == 1 and "diff" in G.PREFS and G.DIFF_NAMES == ["从容", "江湖", "宗师"], "难度 is a kept setting, 江湖 unless chosen")
	ok(_numbers() == [hp0, int(b.atks[0].d), float(b.atks[0].w), 1.0], "江湖 leaves an enemy exactly as it was")
	for i in 3:
		G.S.diff = i
		var df: Array = G.DIFF[i]
		var want := [int(round(maxi(1, int(round(int(b.hp) * float(df[0])))) * M.HP_MOB)), maxi(1, int(round(int(b.atks[0].d) * float(df[1])))), float(b.atks[0].w) * float(df[2]), float(df[3])]
		var got := _numbers()
		ok(got[0] == want[0] and got[1] == want[1] and is_equal_approx(got[2], want[2]) and is_equal_approx(got[3], want[3]), "%s: 气血 %d, damage %d, wind-up %.2f, rest x%.2f" % [G.DIFF_NAMES[i], got[0], got[1], got[2], got[3]])
	G.S.diff = 0
	ok(_numbers()[0] < hp0 and _numbers()[1] < int(b.atks[0].d), "从容 is the gentler game")
	G.S.diff = 2
	ok(_numbers()[0] > hp0 and _numbers()[1] > int(b.atks[0].d) and _numbers()[2] < float(b.atks[0].w), "宗师 the harder")
	ok(_numbers({"spar": true}) == [hp0, int(b.atks[0].d), float(b.atks[0].w), 1.0], "a sparring partner is not changed by it")
	ok(M.diff_of({"uk": "minion"}) == G.DIFF[1], "nor a unit of 门派争锋")
	Coop.on = true
	ok(M.diff_of({}) == G.DIFF[1], "nor anything in 同道共战")
	var pots = G.S.pot
	G.S.pot = 2
	Coop.I._supply()
	ok(G.S.pot == 5, "each wave of 同道共战 brings three 金创药")
	G.S.pot = 8
	Coop.I._supply()
	ok(G.S.pot == Coop.SALVE_MAX, "up to %d" % Coop.SALVE_MAX)
	G.S.pot = pots
	Coop.on = false
	ok(is_same(D.ED.bandit, b) and int(D.ED.bandit.hp) == int(b.hp) and is_equal_approx(float(D.ED.bandit.atks[0].w), 0.55), "the table itself is never written to")
	var prev: Dictionary = G.S
	G.coop_fresh()
	ok(G.diff() == 2, "the setting is kept through a fresh start")
	G.S = prev
	G.S.diff = 1

func _finish() -> void:
	_clear()
	G.S.eq.acc = "a0"
	D.EQ.erase("t_calm")
	set_process(false)
	set_physics_process(false)
	await A.drain()
	print("FLOW %s: %d checks, %d failed" % ["PASSED" if fails == 0 else "FAILED", n_ok, fails])
	get_tree().quit(1 if fails else 0)

func _process(_d: float) -> void:
	for e in foes:
		if not e.dead:
			e.stun = maxf(float(e.stun), 1.0)
	if wait > 0:
		wait -= 1
		return
	if M.now < until:
		return
	if q.size():
		(q.pop_front() as Callable).call()

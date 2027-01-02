extends Node
## The shape of a boss fight: a blow that can be read, a rest that can be used, ground that
## changes, and a hero whose buttons answer.
## Run like arts_t.gd: -- --quality=0 --run=res://tests/beats_t.gd
const T := preload("res://scripts/boss_tactics.gd")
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

func calm() -> void:
	for e in W.enemies.duplicate():
		if is_instance_valid(e): e.queue_free()
	W.enemies.clear()
	W.fight = {}
	W._slow_t = 0.0
	hero.down = 0.0; hero.stagger = 0.0; hero.atk = -1; hero.roll = 0.0; hero.cast = {}; hero.hold = 0.0
	hero.invulnerable = 0.0; hero.rcd = 0.0; hero.sip = 0.0; hero.buf_d = 0.0; hero.buf_a = 0.0; hero.kvel = Vector3.ZERO
	Game.heal_full()
	await wait(0.05)

## a boss that will not act by itself
func still(k: String, at: Vector3, o := {}) -> Enemy:
	var e: Enemy = W.spawn_enemy(k, at, o)
	e.born = 0.0
	e.cd = 99.0
	return e

func rules() -> void:
	ok(T.pose(0.22, 1.0) == T.pose(0.09, 1.0) and T.pose(0.5, 1.0) < 0.72 and is_equal_approx(T.pose(0.0, 1.0), 1.0), "a blow draws back, holds still, then falls")
	ok(T.pose(0.15, 0.34) > T.pose(0.3, 0.34), "a quick cut has no stillness in it")
	var whole := 1.0; var got := 0.0; var left := whole
	while left > 0.0:
		got += T.beat(left, whole) * 0.001
		left -= 0.001
	ok(absf(got - 1.0) < 0.02, "the clip still lands on the blow (%.2f)" % got)
	for i in 3:
		for ty in ["slam", "charge", "blast", "spirit", "nova", "ring"]:
			if T.rest({"ty": ty, "rec": 0.5}, i) * T.RECOVERY[i] < T.SPENT - 0.01: ok(false, "rest after " + ty)
	var c := {"ty": "arc", "ch": 2, "w": 0.6}
	var b := T.next_cut(c); var l := T.next_cut(b)
	ok(b["w"] < 0.4 and not b.has("late") and l["w"] > 0.7 and l.has("late") and T.heavy(l), "one, two... three")
	var near := T.zone([{"ty": "arc"}, {"ty": "charge"}, {"ty": "wave"}], 2.0)
	var far := T.zone([{"ty": "arc"}, {"ty": "charge"}, {"ty": "wave"}], 11.0)
	ok(near.size() == 1 and near[0]["ty"] == "arc" and far.any(func(x): return x["ty"] == "wave") and not far.any(func(x): return x["ty"] == "arc"), "each distance has its own blows")
	for k in Game.enemies:
		if Game.enemies[k].has("boss"):
			var atks: Array = Game.enemies[k]["atks"].duplicate(true)
			T.fill(atks)
			var kinds := atks.map(func(x): return x["ty"])
			if not ("arc" in kinds and "charge" in kinds and ("wave" in kinds or "blast" in kinds)): ok(false, k + " lacks a blow for some distance")
	ok(Wilds.MAPS.keys().all(func(a): return T.LESSON.has(a)), "every 头目 has something to teach")

func blows() -> void:
	await calm()
	hero.global_position = Vector3(0, 0.1, 9)
	var e := still("zhao", Vector3(0, 0.1, 0))
	await wait(0.1)
	e._wind({"ty": "slam", "r": 4.0, "w": 1.0, "rec": 0.3, "d": 20}, 0.0, hero.global_position)
	await wait(0.65)
	ok(not e.glinted and e.st == "wind", "no glint yet")
	await wait(0.2)
	ok(e.chirped and e.glinted and e.beat() == 0.0, "it holds still with a glint before it falls")
	await wait(0.3)
	ok(e.open(), "after a slam it stands open")
	var n := 0.0
	while e.st == "rec" and n < 3.0:
		await get_tree().physics_frame; n += 1.0 / 60.0
	ok(n > 0.6 and e.cd >= 0.3, "and for long enough (%.2f s, then %.2f)" % [n, e.cd])
	# 回环
	e.cd = 99.0
	hero.global_position = Vector3(0, 0.1, 2.0); hero.invulnerable = 0.0
	var hp0 := float(st["hp"])
	var ring := T.ring_after({"ty": "slam", "r": 4.0, "d": 20})
	e._wind(ring, 0.0, hero.global_position)
	await wait(1.15)
	ok(float(st["hp"]) == hp0, "inside the jade circle the ring does not touch the hero")
	e.cd = 99.0; hero.global_position = e.global_position + Vector3(0, 0, 6.0)
	e._wind(ring, 0.0, hero.global_position)
	await wait(1.15)
	ok(float(st["hp"]) < hp0, "outside it, it does")
	# 二重: the slam now leads on to the ring
	await calm()
	hero.global_position = Vector3(0, 0.1, 12)
	e = still("zhao", Vector3(0, 0.1, 0))
	e.hp = int(e.max_hp * 0.55)
	await wait(0.3)
	var slams: Array = e.d["atks"].filter(func(x): return x["ty"] == "slam")
	ok(e.stage == 2 and slams.size() > 0 and slams[0].has("then"), "the second stage puts a ring after the slam")
	ok(e.hurt_n == 1 and e._rage_mat != null, "two thirds left: it is cracked")
	e.hp = int(e.max_hp * 0.25); e.iv = 0.0
	W._slow_t = 0.0
	await wait(0.3)
	ok(e.stage == 3 and e.hurt_n == 2, "a third left: smoke and a limp")
	# 绝招
	await wait(1.5)
	e.hp = int(e.max_hp * 0.14); e.iv = 0.0; W._slow_t = 0.0
	await wait(0.1)
	ok(e.ult and e.st == "wind" and e.a.get("ult", false), "near the end it puts everything into one display")
	e.iv = 0.0
	W.hit(e, e.grit * 2.0, 0.0, Vector3.FORWARD, true, {"exact": true})
	ok(e.ult and e.st == "wind", "which cannot be broken off")
	hero.global_position = Vector3(0, 0.1, 20)
	W._slow_t = 0.0
	await wait(4.3)
	ok(not e.ult and e.dazed > 0.5, "and then it kneels, spent (%.1f)" % e.dazed)
	e.dazed = 0.0; e.stun = 0.0; e.iv = 0.0; e.cd = 99.0
	await wait(0.3)
	ok(not e.ult, "once only")

func ground() -> void:
	await calm()
	hero.global_position = Vector3(0, 0.1, 5)
	W.start_fight({"ks": ["zhao"], "c": Vector3(0, 0, 0)})
	var e: Enemy = W.fight["boss"]
	ok(is_instance_valid(W.pillars) and W.pillars.stones.size() >= 2, "pillars stand round a story boss (%d)" % (W.pillars.stones.size() if W.pillars else 0))
	var p: Vector3 = W.pillars.stones[0].global_position
	var had: int = W.pillars.stones.size()
	e.born = 0.0; e.cd = 99.0
	await wait(0.1)
	var d := Vector3(0, 0, 1)
	e.global_position = Vector3(p.x, 0.1, p.z) - d * 4.0
	hero.global_position = Vector3(p.x, 0.1, p.z) + d * 3.0
	ok(W.pillars.between(e.global_position, hero.global_position), "a pillar stands between them")
	e.cd = 0.0
	await wait(0.05)
	ok(e.st == "wind" and e.a["ty"] == "charge", "the boss charges all the same")
	await wait(e.t + 0.3)
	ok(W.pillars.stones.size() == had - 1 and e.stun > 0.8 and e.dash.is_empty(), "breaks it, and reels (%.1f)" % e.stun)
	# those it calls come first
	e.stun = 0.0; e.cd = 99.0
	hero.global_position = e.global_position + Vector3(0, 0, 3)
	e._wind({"ty": "summon", "k": "bandit", "w": 0.5, "rec": 0.3}, 0.0, hero.global_position)
	await wait(1.0)
	ok(e.adds.size() == 2 and e.wait_t > 5.0, "it springs back while they come on")
	hero.global_position = e.global_position + (Vector3.ZERO - e.global_position).normalized() * 7.0
	e.cd = 0.0
	hero.invulnerable = 5.0
	await wait(1.0)
	ok(e.st == "chase", "and waits")
	for a in e.adds: W.kill_enemy(a, true)
	await wait(0.1)
	ok(e.wait_t == 0.0, "until they have fallen")
	# 再战
	st["hp"] = 1.0; hero.invulnerable = 0.0; hero.mercy = false
	hero.hurt(500.0, e.global_position)
	ok(hero.dead and not W.again.is_empty(), "the hero falls")
	W._slow_t = 0.0
	var world = W
	var t0 := Time.get_ticks_msec()
	await m.retry(false)
	await wait(0.1)
	ok(m.world == world and not hero.dead and W.fight.has("boss") and W.fight["boss"].hp == W.fight["boss"].max_hp and W.fight["boss"] != e, "and stands before it again at once (%d ms)" % (Time.get_ticks_msec() - t0))
	ok(float(st["hp"]) == float(st["mhp"]) and W.pillars.stones.size() == had, "both whole, and the pillars too")
	W.kill_enemy(W.fight["boss"], true)
	await wait(0.2)
	ok(W.pillars == null and W.again.is_empty(), "the ground is clear when it is won")
	W._pending = {}; W._slow_t = 0.0

func buttons() -> void:
	await calm()
	hero.global_position = Vector3(0, 0.1, 0)
	# a blow holds only the two who meet in it
	var near := still("bandit", Vector3(0, 0.1, 1.5))
	var other := still("bandit", Vector3(5, 0.1, 5))
	await wait(0.1)
	hero.facing = 0.0
	W.hit(near, 1.0, 0.0, Vector3.FORWARD, true, {"exact": true})
	ok(near.hold > 0.05 and near.hold <= 0.08 and hero.hold > 0.05 and other.hold <= 0.0 and not W.frozen(), "a heavy blow stops the two in it, not the world")
	near.hold = 0.0; hero.hold = 0.0
	W.hit(near, 1.0, 0.0, Vector3.FORWARD, false, {"exact": true})
	ok(near.hold < 0.05, "a light one for less")
	await calm()
	# 一线生机
	hero.mercy = true
	hero.hurt(99999.0, Vector3(0, 0, 2))
	ok(not hero.dead and float(st["hp"]) == 1.0 and hero.invulnerable >= 0.5, "one blow does not fell a healthy hero")
	hero.invulnerable = 0.0
	st["hp"] = float(st["mhp"]) * 0.9
	ok(not hero.mercy, "the grace is spent")
	await calm()
	await wait(0.05)
	ok(hero.mercy, "being whole again restores it")
	hero.mercy = true
	st["hp"] = float(st["mhp"]) * 0.3
	# 金创药
	st["pot"] = 3
	hero.use_salve()
	ok(int(st["pot"]) == 2 and hero.sip <= 0.0, "with no foe about it is drunk at once")
	await wait(1.3)
	var f := still("bandit", Vector3(0, 0.1, 6))
	await wait(0.1)
	st["hp"] = float(st["mhp"]) * 0.3
	hero.use_salve()
	ok(int(st["pot"]) == 2 and hero.sip > 0.5 and hero.busy(), "in a fight it takes a moment")
	await wait(0.3)
	hero.press_dodge()
	await wait(0.1)
	ok(hero.sip <= 0.0 and int(st["pot"]) == 2 and hero.roll > 0.0, "a dodge breaks it off, and the bottle is kept")
	await wait(0.8)
	st["hp"] = float(st["mhp"]) * 0.3
	hero.use_salve()
	await wait(T.SIP + 0.1)
	ok(int(st["pot"]) == 1 and float(st["hp"]) > float(st["mhp"]) * 0.65, "left alone, it heals")
	# buttons pressed a little early
	hero.rcd = 0.1; hero.roll = 0.0; hero.atk = -1
	hero.press_dodge()
	await wait(0.05)
	ok(hero.roll <= 0.0, "too early to dodge again")
	await wait(0.1)
	ok(hero.roll > 0.0, "but it is not forgotten")
	await wait(0.8)
	# one's own heavy blow
	var cb: Array = hero._combo()
	var hv := -1
	for i in cb.size():
		if cb[i].get("hv", false): hv = i
	hero.rcd = 0.0
	hero._start_atk(hv)
	await wait(0.1)
	hero.press_dodge()
	await wait(0.05)
	ok(hero.atk == hv and hero.roll <= 0.0, "no dodging out of a heavy blow")
	await wait(float(cb[hv]["h"]) + (float(cb[hv]["d"]) - float(cb[hv]["h"])) * 0.7 - 0.05)
	ok(hero.roll > 0.0, "until most of its rest is over")
	await wait(0.8)
	hero.rcd = 0.0
	hero._start_atk(0)
	await wait(0.06)
	hero.press_dodge()
	await wait(0.05)
	ok(hero.roll > 0.0, "a light one can always be dropped")
	f.queue_free()

func _ready() -> void:
	await get_tree().create_timer(0.5).timeout
	m = get_parent()
	st = Game.state
	seed(5)
	m.ui.close_dialogue()
	st["f"]["intro"] = 1
	m.ui.lessons_on = false
	st["lv"] = 12
	Game.recalc(); Game.heal_full()
	m._enter("bamboo", "", false)
	W = m.world
	hero = m.hero
	W._trigs.clear(); W._spawns.clear(); W.coming.clear()
	rules()
	await blows()
	await ground()
	await buttons()
	print("BEATS DONE, %d failures" % fails)
	await Sfx.finish_review()
	get_tree().quit(1 if fails else 0)

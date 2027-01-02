extends Node
## The shape of a boss fight: a blow that can be read, a rest that can be used, ground that
## changes, and a hero whose buttons answer. No relay needed.
const T := preload("res://scripts/boss_tactics.gd")
var M: Node
var P: Dictionary
var fails := 0
var n := 0
func ok(c: bool, s: String) -> void:
	print(("ok   " if c else "FAIL ") + s)
	n += 1
	if not c: fails += 1
func frames(k: int) -> void:
	for i in k:
		if G.U.dl != null: G.U.close_dlg()
		await get_tree().process_frame
func wait(sec: float) -> void:
	await frames(int(ceil(sec * 60.0)))

func calm() -> void:
	for e in M.EN.duplicate():
		if not M.is_post(e): M.kill_enemy(e, true)
	M.fight = null; M.again = null; M.drop_pillars()
	M.pending_dlg = null; M.slowT = 0.0
	P = M.P
	P.hold = 0.0; P.inv = 0.0; P.rcd = 0.0; P.sip = 0.0; P.bufD = 0.0; P.bufA = 0.0; P.atk = -1; P.cast = null; P.roll = 0.0; P.kx = 0.0; P.kz = 0.0
	G.heal_full()
	await frames(3)

func put(x: float, z: float) -> void:
	P.x = x; P.z = z; P.kx = 0.0; P.kz = 0.0

func still(k: String, x: float, z: float, o := {}) -> Dictionary:
	var e: Dictionary = M.spawn_enemy(k, x, z, o)
	e.born = 0.0
	e.cd = 99.0
	return e

func rules() -> void:
	ok(T.pose(0.22, 1.0) == T.pose(0.09, 1.0) and T.pose(0.5, 1.0) < 0.72 and is_equal_approx(T.pose(0.0, 1.0), 1.0), "a blow draws back, holds still, then falls")
	var c := T.next_cut(T.next_cut({"ty": "arc", "ch": 2, "w": 0.6}))
	ok(c.w > 0.7 and c.has("late") and T.heavy(c), "one, two... three")
	for k in D.ED:
		if D.ED[k].get("boss"):
			var atks: Array = D.ED[k].atks.duplicate(true)
			T.fill(atks)
			var kinds := atks.map(func(x): return x.ty)
			if not ("arc" in kinds and "charge" in kinds and ("wave" in kinds or "blast" in kinds)): ok(false, k + " lacks a blow for some distance")
	ok(Wilds.MAPS.keys().all(func(a): return T.LESSON.has(a)), "every 头目 has something to teach")

func blows() -> void:
	await calm()
	put(0, 9)
	var e := still("zhao", 0, 0)
	await frames(3)
	M.begin_wind(e, {"ty": "slam", "r": 4.0, "w": 1.0, "rec": 0.3, "d": 20}, 0.0, 0, 9, null)
	await wait(0.62)
	ok(e.glint == 0 and e.st == "wind", "no glint yet")
	await wait(0.22)
	ok(e.glint == 2 and e.ch.act.get("still", false), "it holds still with a glint before it falls")
	await wait(0.3)
	ok(M.open(e), "after a slam it stands open")
	var k := 0
	while e.st == "rec" and k < 200:
		await frames(1); k += 1
	ok(k > 35 and e.cd >= 0.3, "and for long enough (%.2f s, then %.2f)" % [k / 60.0, e.cd])
	e.cd = 99.0
	put(0, 2.0); P.inv = 0.0
	var hp0: float = G.S.hp
	var ring := T.ring_after({"ty": "slam", "r": 4.0, "d": 20})
	M.begin_wind(e, ring, 0.0, 0, 2, null)
	await wait(1.15)
	ok(G.S.hp == hp0, "inside the jade circle the ring does not touch the hero")
	e.cd = 99.0
	put(e.x, e.z + 6.0); P.inv = 0.0
	M.begin_wind(e, ring, 0.0, 0, 6, null)
	await wait(1.15)
	ok(G.S.hp < hp0, "outside it, it does")
	await calm()
	put(0, 12)
	e = still("zhao", 0, 0)
	e.hp = int(e.mhp * 0.55)
	await wait(0.3)
	var slams: Array = e.d.atks.filter(func(x): return x.ty == "slam")
	ok(e.stage == 2 and slams.size() > 0 and slams[0].has("then"), "the second stage puts a ring after the slam")
	ok(e.hurtN == 1 and e.ch.wound == 1, "two thirds left: it is cracked")
	await wait(1.4)
	e.hp = int(e.mhp * 0.25); M.slowT = 0.0
	await wait(0.3)
	ok(e.stage == 3 and e.hurtN == 2, "a third left: smoke and a limp")
	M.slowT = 0.0
	await wait(1.6)
	e.hp = int(e.mhp * 0.14); e.iv = 0.0; M.slowT = 0.0
	await frames(6)
	ok(e.ult and e.st == "wind" and e.a.get("ult", false), "near the end it puts everything into one display")
	e.iv = 0.0
	M.hit_e(e, e.grit * 2.0, 0.0, 0, 1, true, {"exact": true})
	ok(e.ult and e.st == "wind", "which cannot be broken off")
	put(0, 20); M.slowT = 0.0
	await wait(4.4)
	ok(not e.ult and e.daze > 0.5, "and then it kneels, spent (%.1f)" % e.daze)
	e.daze = 0.0; e.stun = 0.0; e.iv = 0.0; e.cd = 99.0
	await wait(0.3)
	ok(not e.ult, "once only")

func ground() -> void:
	await calm()
	put(0, 5)
	M.start_fight({"ks": ["zhao"], "x": 0.0, "z": 0.0, "anew": true})
	var e: Dictionary = M.fight.boss
	ok(M.pillars.size() >= 2, "pillars stand round a story boss (%d)" % M.pillars.size())
	var had: int = M.pillars.size()
	var q: Dictionary = M.pillars[0]
	e.born = 0.0; e.cd = 99.0
	await frames(3)
	var d := Vector2(-q.x, -q.z).normalized()         # towards the open middle
	e.x = q.x + d.x * 4.0; e.z = q.z + d.y * 4.0
	put(q.x - d.x * 2.4, q.z - d.y * 2.4)
	ok(M.pillar_between(e.x, e.z, P.x, P.z) and M.blocked(e.x, e.z, P.x, P.z), "a pillar stands between them")
	e.cd = 0.0
	await frames(3)
	ok(e.st == "wind" and e.a.ty == "charge", "the boss charges all the same")
	await wait(e.t + 0.25)
	ok(M.pillars.size() == had - 1 and e.stun > 0.8 and e.dash == null, "breaks it, and reels (%.1f)" % e.stun)
	e.stun = 0.0; e.cd = 99.0
	e.x = 0.0; e.z = 0.0
	put(0, 3)
	M.begin_wind(e, {"ty": "summon", "k": "bandit", "w": 0.5, "rec": 0.3}, 0.0, 0, 3, null)
	await wait(1.0)
	ok(e.adds.size() == 2 and e.waitT > 5.0, "it springs back while they come on")
	var a := Vector2(-e.x, -e.z).normalized()
	put(e.x + a.x * 8.0, e.z + a.y * 8.0)
	e.cd = 0.0; P.inv = 5.0
	await wait(1.0)
	ok(e.st == "chase", "and waits")
	for x in e.adds: M.kill_enemy(x, true)
	await frames(3)
	ok(e.waitT == 0.0, "until they have fallen")
	G.S.hp = 1; P.inv = 0.0; P.mercy = false
	M.hurt_p(500.0, e.x, e.z)
	ok(P.dead and M.again != null, "the hero falls")
	M.slowT = 0.0
	await frames(3)
	M.retry()
	P = M.P
	await frames(3)
	ok(not P.dead and M.fight != null and M.fight.boss.hp == M.fight.boss.mhp and M.fight.boss.id != e.id, "and stands before it again at once")
	ok(G.S.hp == G.S.mhp and M.pillars.size() == had, "both whole, and the pillars too")
	M.kill_enemy(M.fight.boss, true)
	await frames(3)
	ok(M.pillars.is_empty() and M.again == null, "the ground is clear when it is won")

## What a guest sees of it in 同道共战: the blow comes over the wire whole, and nothing follows on
## until the host says so.
func wire() -> void:
	await calm()
	put(0, 5)
	var e := still("zhao", 0, 0)
	e.nid = 7
	e.remote = true
	for a in [T.last_stand(20), T.ring_after({"ty": "slam", "r": 4.0, "d": 20}), T.next_cut({"ty": "arc", "r": 3.0, "a": 120, "ch": 1, "w": 0.6, "d": 9, "rec": 0.5})]:
		var o: Dictionary = JSON.parse_string(JSON.stringify({"id": 7, "ai": -1, "at": a, "x": 0.0, "z": 0.0, "f": 0.0, "tx": 0.0, "tz": 5.0, "tg": -1}))
		M.coop._rx_wind(e, o)
		ok(e.st == "wind" and e.a.ty == a.ty, "a guest is shown the " + str(a.ty))
		P.inv = 9.0
		await wait(float(a.w) + 0.15)
		ok(e.st != "wind", "and waits for the host after it")
		e.cd = 99.0

func buttons() -> void:
	await calm()
	put(0, 0)
	var near := still("bandit", 0, 1.5)
	var other := still("bandit", 5, 5)
	P.face = 0.0
	M.hit_e(near, 1.0, 0.0, 0, 1, true, {"exact": true})
	ok(near.hold > 0.05 and near.hold <= 0.08 and P.hold > 0.05 and other.hold <= 0.0, "a heavy blow stops the two in it, not the world")
	near.hold = 0.0; P.hold = 0.0
	M.hit_e(near, 1.0, 0.0, 0, 1, false, {"exact": true})
	ok(near.hold < 0.05, "a light one for less")
	await calm()
	P.mercy = true
	M.hurt_p(99999.0, 0, 2)
	ok(not P.dead and int(G.S.hp) == 1 and P.inv >= 0.5, "one blow does not fell a healthy hero")
	ok(not P.mercy, "the grace is spent")
	await calm()
	ok(P.mercy, "being whole again restores it")
	G.S.hp = G.S.mhp * 0.3; G.S.pot = 3
	M.salve_cd = 0.0
	M.use_salve()
	ok(G.S.pot == 2 and P.sip <= 0.0, "with no foe about it is drunk at once")
	await wait(1.3)
	var f := still("bandit", 0, 6)
	await frames(3)
	G.S.hp = G.S.mhp * 0.3
	M.use_salve()
	ok(G.S.pot == 2 and P.sip > 0.5 and M.busy(), "in a fight it takes a moment")
	await wait(0.3)
	M.IN.dodgeP = true
	await frames(4)
	ok(P.sip <= 0.0 and G.S.pot == 2 and P.roll > 0.0, "a dodge breaks it off, and the bottle is kept")
	await wait(0.8)
	G.S.hp = G.S.mhp * 0.3
	M.use_salve()
	await wait(T.SIP + 0.1)
	ok(G.S.pot == 1 and G.S.hp > G.S.mhp * 0.65, "left alone, it heals")
	P.rcd = 0.1; P.roll = 0.0; P.atk = -1
	M.IN.dodgeP = true
	await frames(3)
	ok(P.roll <= 0.0, "too early to dodge again")
	await frames(6)
	ok(P.roll > 0.0, "but it is not forgotten")
	await wait(0.8)
	var CB: Array = M.cur_combo()
	var hv := -1
	for i in CB.size():
		if G.truthy(CB[i].get("hv", 0)): hv = i
	f.x = 0.0; f.z = 12.0
	P.rcd = 0.0
	M.start_atk(hv)
	await frames(5)
	M.IN.dodgeP = true
	await frames(3)
	ok(P.atk == hv and P.roll <= 0.0, "no dodging out of a heavy blow")
	await wait(float(CB[hv].d) - 0.1)
	ok(P.roll > 0.0, "until most of its rest is over")
	await wait(0.8)
	P.rcd = 0.0
	M.start_atk(0)
	await frames(3)
	M.IN.dodgeP = true
	await frames(3)
	ok(P.roll > 0.0, "a light one can always be dropped")

func _ready() -> void:
	M = load("res://main.tscn").instantiate()
	add_child(M)
	await frames(30)
	G.U._start(false)
	await frames(30)
	G.U.close_dlg()
	seed(5)
	G.S.f["intro"] = 1
	G.S.lv = 12; G.recalc(); G.heal_full()
	M.load_area("bamboo")
	M.SPAWNS.clear(); M.TRIG.clear()
	P = M.P
	await frames(20)
	rules()
	await blows()
	await ground()
	await wire()
	await buttons()
	print("BEATS2D DONE, %d of %d failed" % [fails, n])
	M.queue_free()
	await A.drain()
	get_tree().quit(1 if fails else 0)

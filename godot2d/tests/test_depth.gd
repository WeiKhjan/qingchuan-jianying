extends Node
## 试剑 in the cave: the count of groups beaten in a row, the keeper of every fifth,
## what five in a row pays, and what the cave remembers. No relay needed.
var M: Node
var q: Array = []
var wait := 0
var fails := 0
var n_ok := 0
var said: Array = []
var s: Dictionary
var hp1 := 0
var kind1 := ""
var silver0 := 0

func ok(c: bool, t: String) -> void:
	print(("ok   " if c else "FAIL ") + t)
	n_ok += 1
	if not c:
		fails += 1

func _beat() -> void:
	for e in s.mobs:
		if not e.dead:
			e.hp = 0
			M.kill_enemy(e, true)
	wait = 20

## Waits until the group at the spawn stands again.
func _again() -> void:
	if not (s.done and s.has("mobs") and s.mobs.size() and not s.mobs[0].dead and int(s.get("due", 0)) == 0):
		q.push_front(_again)
		wait = 5

## 雷捕头's board: three set bounties, then one after another for ever.
func _board() -> void:
	var kinds := {}
	var fair := true
	for i in range(3, 13):
		var b: Array = Dlg.bounty(i)
		kinds[b[0]] = 1
		fair = fair and D.ED.has(b[0]) and int(b[1]) in [6, 8, 10] and int(b[2]) >= 60 and int(b[2]) <= 120
	ok(fair and kinds.size() == 5 and Dlg.bounty(3)[0] != Dlg.bounty(2)[0], "after the three, the yamen keeps posting")
	G.S.f.bandit = "fought"; G.S.f.reward = 1
	var first: Dictionary = Dlg.node("lei")
	ok("毒蝎" in str(first.t) and first.o.size() == 2, "雷捕头 offers the first bounty: " + str(first.t))
	first.o[0].f.call()
	ok(G.truthy(G.S.f.bty_on) and G.quests().any(func(x): return "悬赏" in str(x.t) and "0/8" in str(x.t)), "taking it puts it in the journal")
	var e: Dictionary = M.spawn_enemy("scorpion", M.P.x + 3.0, M.P.z, {})
	e.hp = 0
	M.kill_enemy(e)
	ok(Dlg.kills("scorpion") == 1 and "还差 7 个" in str(Dlg.node("lei").t), "a kill is counted")
	G.S.kc.scorpion = 8
	var silver := int(G.S.silver)
	var done: Dictionary = Dlg.node("lei")
	done.o[0].f.call()
	ok(int(G.S.silver) == silver + 50 and int(G.S.f.bty_i) == 1 and not G.truthy(G.S.f.bty_on), "eight are paid for, and the next is posted")
	G.S.f.bty_i = 3
	ok(str(D.ED[Dlg.bounty(3)[0]].n) in str(Dlg.node("lei").t), "and the fourth is there to take")
	G.S.f.erase("bty_i"); G.S.f.erase("bty_base"); G.S.erase("kc")

var arts: Array = []
var bag: Array = []
var hp_a := 0
var harm_a := 0
var xp_a := 0
var rate_a := 0.0

## 再入江湖: an ending first, then the road again.
func _again_setup() -> void:
	ok(G.plus_state().is_empty() and G.ng() == 0, "there is no beginning again before an ending")
	var e: Dictionary = M.spawn_enemy("bandit", M.P.x + 6.0, M.P.z, {})
	hp_a = int(e.mhp); harm_a = int(e.d.atks[0].d); xp_a = int(e.d.xp)
	e.hp = 0
	M.kill_enemy(e, true)
	G.S.ended = "hero"; G.S.lv = 9; G.S.silver = 777; G.S.f.bandit = "fought"; G.S.kc = {"bandit": 3}
	arts = G.S.known.duplicate(); bag = G.S.inv.duplicate(); rate_a = G.elite_rate()
	M.new_game_plus()
	wait = 70

func _ready() -> void:
	M = load("res://main.tscn").instantiate()
	add_child(M)
	q.append(func(): G.U._start(false); wait = 60)
	q.append(_board)
	q.append(func(): G.U.close_dlg(); M.load_area("cave"); wait = 30)
	q.append(func():
		if G.U.dl != null: G.U.close_dlg()
		ok(M.trial_n == 0 and M.trial_best() == 0 and M.trial_sub().contains("一层比一层凶"), "the cave starts a count at nought")
		s = M.SPAWNS[0]
		M.SPAWNS = [s]            # alone: a neighbour may come out first and be the one the fifth floor is held by
		M.P.x = s.x; M.P.z = s.z + 5.0
		wait = 45)
	q.append(func():
		ok(s.done and s.mobs.size() >= 2, "the first group comes out")
		hp1 = int(s.mobs[1].mhp); kind1 = str(s.mobs[1].k)
		_beat())
	q.append(func(): ok(M.trial_n == 1 and int(G.S.trial.best) == 1, "one beaten and counted"))
	for i in 3:
		q.append(_again)
		q.append(_beat)
	q.append(func(): ok(M.trial_n == 4 and not G.S.trial.has("paid"), "four in a row are not yet hailed"))
	q.append(_again)
	q.append(func():
		var b: Dictionary = s.mobs[0]
		ok(b.has("depth") and G.truthy(b.d.boss) and is_same(M.depth_boss, b) and is_same(G.U.boss_e, b) and str(b.d.n) == "第 5 层洞主 剑影·赵铁背", "the fifth floor is held by a master's shade: " + str(b.d.n))
		ok(s.mobs.size() == 2 and int(s.mobs[1].d.hp) * 2.5 > hp1 * 1.15, "with one guard, tougher than the first floor's (%d)" % int(s.mobs[1].mhp))
		M._trial_clear(0.0, 0.0)
		ok(M.trial_n == 4, "no other group opens the way past a held floor")
		silver0 = int(G.S.silver)
		_beat())
	q.append(func():
		ok(M.trial_n == 5 and int(G.S.silver) >= silver0 + 40 and int(G.S.trial.best) == 5 and int(G.S.trial.paid) == 1, "five in a row pays once")
		ok(int(Saga.rec().get("cave", 0)) == 5 and Saga.record_bb().contains("试剑洞最深破到第 5 层"), "and is written in the record")
		ok(M.depth_boss == null and G.U.boss_e == null and M.depth_i() == 1 and "第 6 层 · 寒窟" in M.cave_line(), "the cave has changed below: " + M.cave_line())
		M.load_area("bamboo", "cave"); wait = 30)
	q.append(func(): M.load_area("cave", "bamboo"); wait = 30)
	q.append(func():
		ok(M.trial_n == 0 and M.trial_best() == 5 and M.trial_sub().contains("5"), "coming back starts again, and the cave remembers: " + M.trial_sub())
		_again_setup())
	q.append(func():
		if G.U.dl != null: G.U.close_dlg()
		ok(G.ng() == 1 and int(G.S.lv) == 9 and int(G.S.silver) == 777 and G.S.known == arts and G.S.inv == bag, "level, silver, arts and gear come along")
		ok(not G.S.f.has("bandit") and not G.truthy(G.S.ended) and not G.S.has("kc") and str(G.S.area) == "town" and G.S.trial == {"best": 5}, "the story starts clean, and the cave's prizes can be won again")
		ok(int(Saga.rec().get("ng", 0)) == 1 and is_equal_approx(G.elite_rate(), rate_a * 2.0) and Saga.record_bb().contains("再入江湖 1 次"), "it is written in the record, and elites lead twice as often")
		var e: Dictionary = M.spawn_enemy("bandit", M.P.x + 6.0, M.P.z, {})
		ok(absf(int(e.mhp) - hp_a * 1.8) <= 2.0 and absf(int(e.d.atks[0].d) - harm_a * 1.4) <= 1.0 and absf(int(e.d.xp) - xp_a * 1.5) <= 1.0, "every foe is tougher, hits harder and teaches more (%d -> %d)" % [hp_a, int(e.mhp)])
		var mate: Dictionary = M.spawn_enemy("bandit", M.P.x + 6.0, M.P.z + 3.0, {"spar": true})
		ok(int(mate.mhp) <= hp_a + 1, "but a sparring partner is as before")
		G.S.ng = 99
		ok(G.ng_mul() == Vector3(5.0, 3.0, 3.5) and G.elite_rate() <= 0.4, "and it stops growing after the fifth time")
		set_process(false)
		await A.drain()
		print("DEPTH %s: %d checks, %d failed" % ["PASSED" if fails == 0 else "FAILED", n_ok, fails])
		get_tree().quit(1 if fails else 0))

func _process(_d: float) -> void:
	if wait > 0:
		wait -= 1
		return
	if q.size():
		var c: Callable = q.pop_front()
		c.call()

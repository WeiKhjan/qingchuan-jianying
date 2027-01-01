extends Node
## What the fallen leave on the ground, 成色 and 淬炼, and the cave's chest and its clock.
## No relay needed.
const Gear := preload("res://scripts/gear.gd")
const Store := preload("res://scripts/save_file.gd")
var M: Node
var q: Array = []
var wait := 0
var fails := 0
var n_ok := 0
var foe: Dictionary
var x0 := 0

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
	q.append(func(): _still(); _rolls())
	q.append(_numbers)
	q.append(_take)
	q.append(_kill)
	q.append(_picked)
	q.append(_walk_off)
	q.append(_old_save)
	q.append(_smith)
	q.append(_saved)
	q.append(func(): M.load_area("cave", "bamboo"); wait = 30)
	q.append(func(): _still(); _clock())
	q.append(_clock2)
	q.append(_clock3)
	q.append(_chest)
	q.append(_chest2)
	q.append(_chest3)
	q.append(_again)
	q.append(_finish)

func _still() -> void:
	M.SPAWNS.clear(); M.TRIG.clear(); M.COL.clear()
	for e in M.EN:
		if not e.dead:
			M.kill_enemy(e, true)
	M.LOOT.clear()

func _rolls() -> void:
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
	var gifts := ["a7", "a8", "w19", "w9", "w13", "w14"]
	var seen := {}
	G.S.lv = 20
	for i in 800:
		seen[Gear.pick()] = 1
	G.S.lv = 1
	ok(seen.size() > 15 and gifts.all(func(id): return not seen.has(id)), "masters' gifts and keepsakes never lie about (%d kinds do)" % seen.size())

## blows on one spot climb instead of covering each other, and a new 会心 hurries the last one off
func _numbers() -> void:
	for n in G.U.NUMS:
		n.l = 0.0
	var at: int = G.U.num_i
	for c in ["", "hv", "c", "c"]:
		G.U.num(5.0, 2.0, 5.0, "88", c)
	var L: Array = range(4).map(func(i): return G.U.NUMS[(at + i) % G.U.NUMS.size()])
	ok(L[1].y > L[0].y + 0.5 and L[2].y > L[1].y + 0.5 and L[3].y > L[2].y + 0.5, "four blows on one spot can all be read")
	ok(float(L[2].l) <= 0.3 and float(L[3].l) > 0.9, "the last 会心 gives way to the new one")

func _take() -> void:
	var atk := G.ATK()
	var hp := int(G.S.mhp)
	ok(Gear.take("w0", 2, {"atk": 3, "crit": 0.03}) == "better" and G.ATK() == atk + 3 and absf(G.CRIT() - 0.18) < 0.001, "a better sword takes the old one's place, and is felt at once")
	var iron := Gear.iron()
	ok(Gear.take("w0", 1, {"atk": 2}) == "melted" and Gear.iron() == iron + 1 and G.ATK() == atk + 3, "a worse one is melted down")
	ok(Gear.take("b0", 1, {"hp": 12}) == "better" and int(G.S.mhp) == hp + 12, "a gown's 气血 counts too")
	ok(G.S.inv.count("w0") == 1 and Gear.take("w1", 1, {"qi": 9}) == "new" and G.S.inv.has("w1"), "one of each in the bag")
	ok("攻+3" in G.stat_txt(Gear.item("w0")) and not D.EQ.w0.has("atk"), "the bag shows it; the table is untouched")
	G.U.menu_tab = "e"
	G.U.open_menu()
	ok(G.U.state == "menu", "the gear page opens with it")

func _kill() -> void:
	G.U.close_menu()
	foe = M.spawn_enemy("bandit", M.P.x + 3.0, M.P.z, {"elite": true})
	foe.hp = 0
	x0 = Gear.iron()
	M.kill_enemy(foe)
	ok(M.LOOT.size() >= 3 and Gear.iron() >= x0 + 2, "an elite leaves silver and iron (%d pieces)" % M.LOOT.size())
	M.drop_gear(M.P.x + 2.0, M.P.z, "boss", ["w12"])
	while str(M.LOOT[-1].id) != "w12":
		M.LOOT.pop_back()
		M.drop_gear(M.P.x + 2.0, M.P.z, "boss", ["w12"])
	ok(not G.S.inv.has("w12"), "the swords are still on the ground")
	wait = 130

func _picked() -> void:
	ok(M.LOOT.is_empty() and G.S.inv.has("w12") and Gear.grade("w12") > 0, "and come to the hero by themselves")

func _walk_off() -> void:
	G.S.inv.erase("w8"); G.S.gr.erase("w8")
	M.LOOT.append({"k": "gear", "id": "w8", "g": 1, "r": {"atk": 2}, "S": G.S, "x": 0.0, "z": 0.0, "y": 0.0, "vx": 0.0, "vz": 0.0, "vy": 0.0, "t": 0.0, "hold": 9.0, "sp": 0.0})
	M.load_area("bamboo", "town")
	ok(G.S.inv.has("w8") and M.LOOT.is_empty(), "leaving at once loses nothing")
	_still()
	var mate: Dictionary = M.spawn_enemy("bandit", M.P.x + 3.0, M.P.z, {"spar": true})
	mate.hp = 0
	M.kill_enemy(mate)
	ok(M.LOOT.is_empty(), "a sparring partner leaves nothing")

func _old_save() -> void:
	var s: Dictionary = G.S
	G.S = G.fresh()
	ok(Gear.iron() == 0 and Gear.temper("w0") == 0 and G.eq_sum("atk") == 0.0 and not G.player_look().has("temper"), "a save from before knows nothing of this, and is well")
	G.S = s

func _smith() -> void:
	G.S.eq.wep = "w0"
	G.S.iron = 0; G.S.silver = 9999
	var n: Dictionary = Dlg.node("temper")
	ok(not n.o[0].c.call() and "还差些" in str(n.t), "without iron he only tells what it takes")
	var all := Gear.spent(10)
	G.S.iron = all
	var atk := G.ATK()
	var crit := G.CRIT()
	for i in 10:
		n = Dlg.node("temper")
		n.o[0].f.call()
	ok(Gear.temper("w0") == 10 and Gear.iron() == 0 and int(G.S.silver) == 9999 - 550, "ten steps, %d 精铁 and 550 silver, never a failure" % all)
	ok(G.ATK() == atk + 10 and absf(G.CRIT() - crit - 0.06) < 0.001 and int(G.player_look().temper) == 3, "+10 is worth 10 攻 and 6% 会心, and the blade glows")
	ok(not Gear.do_temper("w0") and "到顶" in str(Dlg.node("temper").t), "and no further")
	ok(Dlg.node("hu").o.any(func(o): return o.get("go") == "temper"), "阿虎 offers it")

func _saved() -> void:
	ok(G.save(), "it is saved")
	var inv: Array = G.S.inv.duplicate()
	var w := Gear.item("w0")
	G.load_save()
	ok(Gear.temper("w0") == 10 and Gear.item("w0") == w and G.S.inv == inv, "and read back the same")
	var d := {}
	Store.inspect(G.SAVE_PATH, d)
	var bad: Dictionary = d.duplicate(true)
	bad.rf = {"w0": 99.0}
	var bad2: Dictionary = d.duplicate(true)
	bad2.gr = {"w0": {"g": 2.0, "r": {"atk": "x"}}}
	ok(Gear.sound(d) and not Gear.sound(bad) and not Gear.sound(bad2), "a spoiled record is caught")
	ok(Gear.undo("w0") == Gear.spent(10) and Gear.iron() == Gear.spent(10) and Gear.temper("w0") == 0, "回炉 gives all the iron back")

func _clock() -> void:
	G.S.trial = {}
	M.trial_n = 4
	foe = M._spawn_depth_boss({"x": M.P.x + 9.0, "z": M.P.z})
	M.P.inv = 99.0
	x0 = int(G.S.get("boon_due", 0))
	wait = 150

func _clock2() -> void:
	ok(foe.clock == 0.0, "the clock waits for the first blow")
	foe.hp -= 1
	M.P.inv = 99.0
	wait = 180

func _clock3() -> void:
	ok(foe.clock > 2.0 and foe.clock < 3.5, "then it runs (%.1f)" % foe.clock)
	foe.hp = 0
	M.kill_enemy(foe)
	ok(absf(float(G.S.trial.t.zhao) - foe.clock) < 0.1 and int(G.S.get("boon_due", 0)) == x0, "the time is kept; a shade gives no master's gift")
	var again: Dictionary = M._spawn_depth_boss({"x": M.P.x + 9.0, "z": M.P.z})
	ok(absf(float(again.best) - foe.clock) < 0.1, "and is there to beat next time")
	again.clock = 99.0
	again.hp = 0
	M.kill_enemy(again)
	ok(float(G.S.trial.t.zhao) < 5.0, "a slower fight does not replace it")
	M.depth_boss = null

func _chest() -> void:
	M.LOOT.clear()
	G.S.trial.ck = 23
	for i in 2:
		var e: Dictionary = M.spawn_enemy("shade", M.P.x + 7.0, M.P.z, {})
		e.hp = 0
		M.kill_enemy(e)
		ok((M.CHEST != null) == (i == 1), "%d felled: %s" % [24 + i, "a chest" if i == 1 else "not yet"])
	M.LOOT.clear()
	x0 = Gear.iron()
	wait = 30

func _chest2() -> void:
	ok(M.CHEST.t < 0.0 and Gear.iron() == x0, "it waits to be opened")
	M.P.x = M.CHEST.x - 1.0; M.P.z = M.CHEST.z
	wait = 5

func _chest3() -> void:
	ok(M.CHEST.t >= 0.0 and int(G.S.trial.ck) == 0 and Gear.iron() >= x0 + 5 and M.LOOT.any(func(o): return str(o.k) == "gear"), "walking up opens it: iron, silver and a piece of gear")
	wait = 300

func _again() -> void:
	ok(M.CHEST == null and M.LOOT.is_empty(), "and it is gone")
	G.S.ended = "hero"
	var nx: Dictionary = G.plus_state()
	ok(nx.gr == G.S.gr and int(nx.iron) == Gear.iron() and nx.trial.has("t") and not nx.trial.has("paid"), "再入江湖 keeps the gear, the iron and the times")

func _finish() -> void:
	set_process(false)
	await A.drain()
	print("LOOT %s: %d checks, %d failed" % ["PASSED" if fails == 0 else "FAILED", n_ok, fails])
	get_tree().quit(1 if fails else 0)

func _process(_d: float) -> void:
	if wait > 0:
		wait -= 1
		return
	if q.size():
		(q.pop_front() as Callable).call()

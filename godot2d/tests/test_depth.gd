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
	if not (s.done and s.has("mobs") and s.mobs.size() and not s.mobs[0].dead):
		q.push_front(_again)
		wait = 5

func _ready() -> void:
	M = load("res://main.tscn").instantiate()
	add_child(M)
	q.append(func(): G.U._start(false); wait = 60)
	q.append(func(): G.U.close_dlg(); M.load_area("cave"); wait = 30)
	q.append(func():
		if G.U.dl != null: G.U.close_dlg()
		ok(M.trial_n == 0 and M.trial_best() == 0 and M.trial_sub().contains("一阵比一阵凶"), "the cave starts a count at nought")
		s = M.SPAWNS[0]
		M.P.x = s.x; M.P.z = s.z + 5.0
		wait = 20)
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
		var same: Array = s.mobs.filter(func(e): return str(e.k) == kind1 and not e.get("elite", false))
		ok(s.mobs[0].get("elite", false), "the fifth is kept by a champion")
		ok(same.size() > 0 and int(same[0].mhp) > hp1 * 1.2, "and its men are tougher than the first (%d > %d)" % [int(same[0].mhp) if same.size() else 0, hp1])
		silver0 = int(G.S.silver)
		_beat())
	q.append(func():
		ok(M.trial_n == 5 and int(G.S.silver) >= silver0 + 40 and int(G.S.trial.best) == 5 and int(G.S.trial.paid) == 1, "five in a row pays once")
		ok(int(Saga.rec().get("cave", 0)) == 5 and Saga.record_bb().contains("试剑洞最深连破 5 阵"), "and is written in the record")
		M.load_area("bamboo", "cave"); wait = 30)
	q.append(func(): M.load_area("cave", "bamboo"); wait = 30)
	q.append(func():
		ok(M.trial_n == 0 and M.trial_best() == 5 and M.trial_sub().contains("5"), "coming back starts again, and the cave remembers: " + M.trial_sub())
		print("DEPTH %s: %d checks, %d failed" % ["PASSED" if fails == 0 else "FAILED", n_ok, fails])
		get_tree().quit(1 if fails else 0))

func _process(_d: float) -> void:
	if wait > 0:
		wait -= 1
		return
	if q.size():
		var c: Callable = q.pop_front()
		c.call()

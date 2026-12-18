extends Node
## Exercises every art, weapon and enemy to catch runtime errors.
var M: Node
var f := 0
var q: Array = []
var wait := 0

func _ready() -> void:
	if FileAccess.file_exists(G.SAVE_PATH) or FileAccess.file_exists(G.Store.BACKUP):
		push_error("Use an empty user data directory for the combat tour")
		get_tree().quit(1)
		return
	M = load("res://main.tscn").instantiate()
	add_child(M)
	q.append(func(): G.U._start(false); wait = 60)
	q.append(func(): G.U.close_dlg(); M.load_area("bamboo"); wait = 30)
	for lv in [1, 5, 10]:
		for k in D.SK:
			var kk: String = k
			var L: int = lv
			q.append(func():
				print("art ", kk, " ", L)
				_clear()
				G.S.sk = [kk]
				G.S.sl[kk] = {"lv": L, "xp": 0}
				G.S.qi = 999.0
				G.S.mqi = 999
				G.S.hp = 9999.0
				G.S.mhp = 9999
				M.P.cd = {}
				G.U.build_skills()
				M.P.x = 0.0
				M.P.z = 0.0
				M.start_fight({"ks": ["bandit", "brute", "cultist"], "x": 2.0, "z": 3.0})
				wait = 10)
			q.append(func(): M.IN.skP = 0; wait = 100)
	for id in D.EQ:
		if D.EQ[id].s != "wep":
			continue
		var wid: String = id
		q.append(func():
			print("wep ", wid)
			_clear()
			if not G.S.inv.has(wid):
				G.S.inv.append(wid)
			G.equip(wid)
			G.S.sl[G.wc_of(wid)] = {"lv": 10, "xp": 0}
			M.start_fight({"ks": ["bandit", "bandit"], "x": 1.0, "z": 2.0})
			M.IN.atkHeld = true
			M.IN.atkP = true
			wait = 150)
		q.append(func(): M.IN.atkHeld = false; wait = 5)
	for k in D.ED:
		var ek: String = k
		q.append(func():
			print("enemy ", ek)
			_clear()
			G.S.hp = 9999.0
			M.start_fight({"ks": [ek], "x": 3.0, "z": 3.0, "spar": false})
			wait = 360)
	q.append(_finish)

func _finish() -> void:
	_clear()
	M.set_process(false)
	await A.drain()
	print("DONE")
	get_tree().quit()

func _clear() -> void:
	M.IN.atkHeld = false
	for e in M.EN:
		if not e.dead:
			e.hp = 0
			M.kill_enemy(e, true)
	M.fight = null
	if G.U.dl != null:
		G.U.close_dlg()
	M.pending_dlg = null
	if G.U.state != "play":
		G.U.hide_ov()
	M.P.dead = false
	G.S.hp = 9999.0

func _process(_d: float) -> void:
	if G.U and G.U.dl != null and f > 100:
		G.U.close_dlg()
	if wait > 0:
		wait -= 1
		return
	if q.size():
		var c: Callable = q.pop_front()
		c.call()

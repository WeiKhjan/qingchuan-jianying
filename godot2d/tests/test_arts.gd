extends Node
## Exercises every art, weapon and enemy to catch runtime errors.
var M: Node
var f := 0
var q: Array = []
var wait := 0

func _ready() -> void:
	M = load("res://main.tscn").instantiate()
	add_child(M)
	q.append(func(): G.U._start(false); wait = 60)
	q.append(func(): G.U.close_dlg(); M.load_area("bamboo"); wait = 30)
	for k in D.SK:
		var kk: String = k
		q.append(func():
			_clear()
			G.S.sk = [kk]
			G.S.sl[kk] = {"lv": 10, "xp": 0}
			G.S.qi = 999.0
			G.S.mqi = 999
			M.P.cd = {}
			G.U.build_skills()
			M.P.x = 0.0
			M.P.z = 0.0
			M.P.face = 0.0
			M.start_fight({"ks": ["bandit", "brute", "cultist"], "x": 1.0, "z": 3.5})
			wait = 10)
		q.append(func(): M.IN.skP = 0; wait = 16)
		q.append(func(): get_viewport().get_texture().get_image().save_png("res://tests/shots/art_" + kk + ".png"); wait = 70)
	q.append(func(): _clear(); print("DONE"); get_tree().quit())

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

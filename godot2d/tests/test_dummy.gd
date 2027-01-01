extends Node
## 青川镇's practice post takes every art and every weapon as a foe does. No relay needed.
var M: Node
var q: Array = []
var wait := 0
var until := 0.0
var fails := 0
var n_ok := 0
var least := 0.0
## arts that heal, shield or move the hero and wound nobody by themselves
const HELP := ["dash", "gui", "chun", "lian", "bell"]

func ok(c: bool, s: String) -> void:
	print(("ok   " if c else "FAIL ") + s)
	n_ok += 1
	if not c:
		fails += 1

func _ready() -> void:
	preload("res://scripts/arts.gd").any_weapon = true      # the arts themselves are on trial here
	M = load("res://main.tscn").instantiate()
	add_child(M)
	q.append(func(): G.U._start(false); wait = 60)
	q.append(func(): G.U.close_dlg(); M.load_area("town"); wait = 30)
	q.append(func():
		ok(M.post != null and M.post in M.EN and M.near == 0, "the post is a target, but no foe is about"))
	for w in D.WC:
		q.append(func(): _stand(); _arm(w); M.start_atk(0); until = M.now + 0.9)
		q.append(func(): ok(least < M.post.mhp and M.post.hpshow, "a %s wounds it (%d)" % [w, int(M.post.mhp - least)]))
	for k in D.SK:
		if D.WC.has(k):
			continue
		q.append(func():
			_stand()
			G.S.sk = [k]
			if not G.S.known.has(k): G.S.known.append(k)
			G.S.sl[k] = {"lv": 3, "xp": 0}
			G.U.build_skills()
			M.use_skill(0, 1.0)
			until = M.now + 2.6)
		q.append(func():
			if least < M.post.mhp: ok(true, "%s wounds it (%d)" % [k, int(M.post.mhp - least)])
			else: ok(k in HELP, "%s does not wound it" % k)
			ok(M.post.x == M.post.home.x and M.post.z == M.post.home.y, "%s leaves it where it stands" % k) if M.post.x != M.post.home.x else null)
	q.append(func(): _stand(); M.hit_e(M.post, 1e7, 5, 0, 1, true, {"sk": "arc"}); wait = 3)
	q.append(func(): ok(not M.post.dead and M.post.hp == M.post.mhp and M.post in M.EN, "it never stays down"); M.hit_e(M.post, 10, 5, 0, 1, true, {"sk": "arc"}); until = M.now + 5.0)
	q.append(func(): ok(M.post.hp == M.post.mhp and not M.post.hpshow and M.eng == null, "left alone it mends, and no fight was opened"))

func _arm(w: String) -> void:
	for id in D.EQ:
		if str(D.EQ[id].s) == "wep" and G.wc_of(id) == w:
			if not G.S.inv.has(id): G.S.inv.append(id)
			G.equip(id)
			return
	ok(false, "no weapon of the kind " + w)

func _stand() -> void:
	if G.U.dl != null: G.U.close_dlg()
	M.pending_dlg = null
	M.end_orbs(true)
	G.S.mqi = 999; G.S.qi = 999.0; G.S.mhp = 1000; G.S.hp = 900.0
	M.P.cd = {}; M.P.cast = null; M.P.charge = null; M.P.emp = null; M.P.chain = null; M.P.ao = null; M.P.multi = null
	M.P.dash = null; M.P.atk = -1; M.P.lastI = -1; M.P.dead = false; M.P.roll = 0.0
	M.PROJ.clear(); M.CLOUDS.clear()
	M.P.x = M.post.x; M.P.z = M.post.z + 2.0; M.P.face = PI
	M.post.fx.clear()
	M._post_fresh(M.post)
	least = M.post.hp

func _process(_d: float) -> void:
	if M.post != null: least = minf(least, M.post.hp)
	if wait > 0:
		wait -= 1
		return
	if M.now < until:
		return
	if q.size():
		q.pop_front().call()
		return
	set_process(false)
	await A.drain()
	print("DUMMY %s: %d checks, %d failed" % ["PASSED" if fails == 0 else "FAILED", n_ok, fails])
	get_tree().quit(1 if fails else 0)

extends Node
## 自动寻路: every open quest leads somewhere, every such place can be walked to from every road into
## its map, a fight holds the walk and a hand on the stick ends it. No relay needed.
var M: Node
var q: Array = []
var wait := 0
var fails := 0
var n_ok := 0
var longest := 0.0

func ok(c: bool, s: String) -> void:
	print(("ok   " if c else "FAIL ") + s)
	n_ok += 1
	if not c:
		fails += 1

func _ready() -> void:
	M = load("res://main.tscn").instantiate()
	add_child(M)
	q.append(func(): G.U._start(false); wait = 60)
	q.append(func(): G.U.close_dlg(); wait = 5)
	q.append(_routes)
	for a in D.AREAS:
		q.append(_reach.bind(a))
	q.append(_stories)
	q.append(_setout)
	q.append(_tap)

func _bare() -> void:
	M.SPAWNS.clear()
	for e in M.EN:
		if not e.dead:
			M.kill_enemy(e, true)
	M.EN.clear()

func _routes() -> void:
	G.S.clues = []
	G.S.f = {}
	ok(Guide.route("town", "temple") == ["mountain", "temple"], "the road to 少林 goes by 武当山")
	ok(Guide.route("town", "valley").is_empty(), "a sealed valley is no road")
	ok(Guide.route("town", "cliff").is_empty(), "nor is the mist south of the marsh")
	G.S.clues = ["map", "token"]
	ok(Guide.route("town", "valley") == ["valley"], "two clues open it")
	ok(Guide.route("town", "town").is_empty(), "no road from a place to itself")

## walk by the guide's own steps, without drawing: seconds taken, or -1
func _walk(to: Array, near_r: float) -> float:
	var t := 0.0
	M.guide.on = true
	M.guide.key = "test"
	M.guide.held = false
	M.guide._area = M.AREA_ID
	M.guide._dest = [to[0], to[1], "gate"]
	M.guide._leg = 0.0
	M.guide._stuck = 0
	M.guide._slip = 0.0
	M.guide._wp_t = 0.0
	M.guide._at_t = 0.0
	M.guide._at = Vector2(M.P.x, M.P.z)
	while t < 60.0 and M.guide.on:
		M.guide.tick(1.0 / 30)
		M.upd_player(1.0 / 30)
		t += 1.0 / 30
		if Vector2(to[0] - M.P.x, to[1] - M.P.z).length() < near_r:
			M.guide.stop()
			return t
	M.guide.stop()
	return -1.0

func _reach(a: String) -> void:
	M.load_area(a)
	var groups: Array = M.SPAWNS.duplicate()
	_bare()
	var A: Dictionary = D.AREAS[a]
	var ends := []
	for n in A.get("npcs", []):
		ends.append([n.n, n.x, n.z, 2.2])
		if not M.NPCS.any(func(o): return o.id == n.id):
			M.npc(n)                 # everyone who could ever stand here
	for t in A.get("trig", []):
		ends.append(["@" + t.key, t.x, t.z, t.r])
	for s in groups:
		ends.append(["foes", s.x, s.z, 1.5])
	for x in A.exits:
		ends.append(["road " + x.to, x.x, x.z, 2.3])
	var bad := []
	for from in A.exits:
		var d := Vector2(from.x, from.z).length()
		for e in ends:
			M.P.x = from.x - from.x / d * 5
			M.P.z = from.z - from.z / d * 5
			M.P.kx = 0.0
			M.P.kz = 0.0
			var t := _walk([e[1], e[2]], e[3])
			longest = maxf(longest, t)
			if t < 0:
				bad.append("%s from %s, stood at %.1f %.1f" % [e[0], from.to, M.P.x, M.P.z])
	M.P.x = float(A.start[0])
	M.P.z = float(A.start[1])
	ok(bad.is_empty(), "%s: %d places reached from %d roads %s" % [a, ends.size(), A.exits.size(), bad])

## through the states a story passes, nothing open is left without a place that exists
func _stories() -> void:
	var F := [{}, {"q_bandit": 1}, {"q_bandit": 1, "q_wine": 1}, {"bandit": "fought", "wine": 1}, {"bandit": "joined", "cult": "joined", "bty_on": 1, "bty_i": 0, "bty_base": 0},
		{"bandit": "fought", "reward": 1, "spar": 1, "bty_on": 1, "bty_i": 7, "v_dock": 1, "v_temple": 1, "v_huashan": 1, "v_beggar": 1, "v_tang": 1, "v_kunlun": 1, "intro": 1},
		{"dock": "q", "stele": 1, "temple": "trial", "ore": 1}, {"dock": "q", "yu": 1, "q_grove": 1}, {"dock": "q", "yu": 1, "reed": 1, "grove": 1, "stele": 1, "temple": "done"},
		{"shen": "spared", "stele": 1}, {"shen": "ally", "zuoshi": 1, "stele": 1}, {"shen": "killed", "zuoshi": 1, "hall": "done", "stele": 1}, {"dusk": 1}]
	var bad := []
	var n := 0
	for f in F:
		G.S.f = f.duplicate()
		for ev in [[], ["mask"], ["mask", "letter"]]:
			G.S.ev = ev
			for x in G.quests():
				if G.truthy(x.get("d")):
					continue
				n += 1
				if not x.has("to") or str(x.get("k", "")) == "":
					bad.append(x.t)
					continue
				var to: Array = x.to
				if to[0] == "?":
					M.AREA_ID = "town"
					to = M.guide._hunt(to[1])
				if not D.AREAS.has(to[0]):
					bad.append([x.t, to])
				elif to[1] is String:
					var id: String = to[1]
					var A: Dictionary = D.AREAS[to[0]]
					var here: bool = A.get("trig", []).any(func(t): return "@" + t.key == id) or A.get("npcs", []).any(func(o): return o.id == id)
					# ... and is there to be met as the story stands
					var there: bool = D.cond(to[0] + (".trig." + id.substr(1) if id.begins_with("@") else ".npc." + id + ".cond"))
					if not here or not there:
						bad.append([x.t, to, f])
	ok(bad.is_empty() and n > 100, "%d open quests, each with someone or something waiting: %s" % [n, bad])
	G.S.f = {"bty_on": 1, "bty_i": 0, "bty_base": Dlg.kills("scorpion") - 99}
	ok(Guide.quest("bty").to == ["town", "lei"], "a bounty that is done leads back to 雷捕头")

## a real walk from the market to 赵铁背, two maps, with foes put in the way
func _setout() -> void:
	G.S.f = {"q_bandit": 1}
	G.S.ev = []
	G.S.hp = 999.0
	G.S.mhp = 999
	M.load_area("town")
	ok(M.guide.start("bandit") and M.guide.on, "set out for the bamboo")
	q.push_front(_arrived.bind(0))

func _arrived(n: int) -> void:
	if M.AREA_ID != "bamboo" and n < 1500:
		q.push_front(_arrived.bind(n + 1))
		return
	ok(M.AREA_ID == "bamboo" and M.guide.on, "through the gate and still walking")
	_bare()
	M.spawn_enemy("bandit", M.P.x + 6.0, M.P.z, {})
	wait = 20
	q.push_front(func():
		ok(M.guide.on and M.guide.held and M.move_vec()[2] < 0.01, "a foe holds him where he is")
		ok("敌人" in M.guide.line(), "and the line says why")
		M.IN.jx = 1.0
		wait = 10
		q.push_front(func():
			ok(M.guide.on, "the stick in a fight does not end the walk")
			M.IN.jx = 0.0
			_bare()
			wait = 70
			q.push_front(func():
				ok(M.guide.on and not M.guide.held and M.move_vec()[2] > 0.9, "the foe falls, and on he goes")
				_bare()
				q.push_front(_met.bind(0)))))

func _met(n: int) -> void:
	_keep_clear()
	if G.U.dl == null and n < 1500:
		q.push_front(_met.bind(n + 1))
		return
	ok(G.U.dl != null and not M.guide.on and M.AREA_ID == "bamboo", "赵铁背 is met and the walk is over")
	G.U.close_dlg()
	# someone to talk to
	G.S.f = {}
	M.load_area("town")
	M.guide.start("talk")
	q.push_front(_spoken.bind(0))

func _keep_clear() -> void:
	M.SPAWNS.clear()

func _spoken(n: int) -> void:
	if G.U.dl == null and n < 1500:
		q.push_front(_spoken.bind(n + 1))
		return
	ok(G.U.dl != null and M.talk_target != null and M.talk_target.id == "lei" and not M.guide.on, "雷捕头 is found and spoken to")
	G.U.close_dlg()

func _tap() -> void:
	M.load_area("town")
	wait = 40
	q.push_front(func():
		var r: Rect2 = G.U.goal_r
		ok(r.size.x > 60 and r.size.y >= 40, "the quest line can be tapped")
		G.U._touch_down(0, r.get_center())
		ok(M.guide.on and G.U.joy.id < 0, "a tap sets out and is not taken for the stick")
		G.U._touch_down(0, r.get_center())
		ok(not M.guide.on, "a second tap stops him")
		M.guide.start("talk")
		M.IN.jx = 1.0
		wait = 3
		q.push_front(func():
			ok(not M.guide.on, "so does the stick")
			M.IN.jx = 0.0
			ok(G.U.key(KEY_G) and M.guide.on, "and G sets out again")
			M.load_area("town")
			ok(not M.guide.on, "a fresh start stops it")
			M.guide.start("talk")
			M.P.dead = true
			wait = 3
			q.push_front(func():
				ok(not M.guide.on, "and so does a fall")
				M.P.dead = false)))

func _process(_d: float) -> void:
	if wait > 0:
		wait -= 1
		return
	if q.size():
		q.pop_front().call()
		return
	set_process(false)
	await A.drain()
	print("longest walk across one map: %.1f s" % longest)
	print("GUIDE %s: %d checks, %d failed" % ["PASSED" if fails == 0 else "FAILED", n_ok, fails])
	get_tree().quit(1 if fails else 0)

extends Node
## 自动寻路: every open quest leads to someone or something that is there, every such place can be
## walked to from the roads into its map, a fight holds the walk and a hand on the stick ends it.
## Run like arts_t.gd: -- --quality=0 --run=res://tests/guide_t.gd
## QC_GUIDE_PART runs a part of it: play, stories, maps (each walked from one
## road), or the names of maps to walk from every road ("town,bamboo").
## Without it the first three are run.
var fails := 0
var m; var W; var hero; var st
var longest := 0.0
const STORIES := [{}, {"q_bandit": 1}, {"q_bandit": 1, "q_wine": 1}, {"bandit": "fought", "wine": 1}, {"bandit": "joined", "cult": "joined", "bty_on": 1, "bty_i": 0, "bty_base": 0},
	{"bandit": "fought", "reward": 1, "spar": 1, "bty_on": 1, "bty_i": 7, "v_dock": 1, "v_temple": 1, "v_huashan": 1, "v_beggar": 1, "v_tang": 1, "v_kunlun": 1, "intro": 1},
	{"dock": "q", "stele": 1, "temple": "trial", "ore": 1}, {"dock": "q", "yu": 1, "q_grove": 1}, {"dock": "q", "yu": 1, "reed": 1, "grove": 1, "stele": 1, "temple": "done"},
	{"shen": "spared", "stele": 1}, {"shen": "ally", "zuoshi": 1, "stele": 1}, {"shen": "killed", "zuoshi": 1, "hall": "done", "stele": 1}]
func ok(c: bool, s: String) -> void:
	print(("PASS " if c else "FAIL ") + s)
	if not c: fails += 1
func wait(sec: float) -> void:
	var el := 0.0
	while el < sec:
		await get_tree().physics_frame
		el += get_physics_process_delta_time()
func bare() -> void:
	W._spawns.clear()
	for e in W.enemies.duplicate():
		if is_instance_valid(e): e.queue_free()
	W.enemies.clear()
func to(id: String, from := "") -> void:
	await m.go(id, from)
	W = m.world; hero = m.hero
## walk by the guide's own steps: seconds taken, or -1
func walk(at: Vector3, r: float) -> float:
	var g: Guide = m.guide
	g.on = true; g.held = false; g.key = "test"
	g._world = W
	g._dest = {"pos": at, "r": 0.0, "gate": true}
	g._leg = 0.0; g._stuck = 0; g._slip = 0.0; g._wp_t = 0.0; g._at_t = 0.0
	g._at = hero.global_position
	var t := 0.0
	while t < 60.0 and g.on:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if World._d2(hero.global_position, at) < r:
			g.stop()
			return t
	g.stop()
	return -1.0
func reach(a: String, all: bool) -> void:
	st["f"] = {"intro": 1}
	await to(a)
	var ends := []
	for n in m.area.npcs: ends.append([n.npc_id, n.global_position, 2.3])
	for t in W._trigs: ends.append(["@" + str(t["key"]), t["pos"], float(t["r"])])
	for s in W._spawns: ends.append(["foes", s["pos"], 1.5])
	var roads: Array = W._gates.duplicate()
	for g in roads: ends.append(["road " + str(g["to"]), g["pos"], 1.6])
	W._gates.clear(); W._trigs.clear()
	bare()
	var bad := []
	for g in (roads if all else roads.slice(0, 1)):
		for e in ends:
			var gp: Vector3 = g["pos"]
			hero.global_position = gp - gp.normalized() * 5.0 + Vector3(0, 0.1, 0)
			hero.velocity = Vector3.ZERO
			await get_tree().physics_frame
			var t: float = await walk(e[1], e[2])
			longest = maxf(longest, t)
			if t < 0.0: bad.append("%s from %s, stood at %s" % [e[0], g["to"], hero.global_position])
	ok(bad.is_empty() and ends.size() > 1, "%s: %d places reached from %d roads %s" % [a, ends.size(), roads.size() if all else 1, bad])
func conds(a: String) -> Dictionary:
	# who and what this map can hold as the story stands: its builder places only those who are there
	var out := {}
	for n in m.area.npcs: out[n.npc_id] = true
	for t in m.area.trig_defs:
		if not t.has("cond") or t["cond"].call(): out["@" + str(t["key"])] = true
	return out
func stories() -> void:
	var bad := []
	var n := 0
	var need := {}         # map -> [[flags, evidence, id, text]]
	for f in STORIES:
		for ev in [[], ["mask"], ["mask", "letter"]]:
			st["f"] = f.duplicate(); st["f"]["intro"] = 1; st["ev"] = ev
			for x in Story.quests():
				if x["d"]: continue
				n += 1
				if str(x["to"]) == "" or str(x["k"]) == "":
					bad.append(x["t"])
					continue
				var g: Array = m.guide.goal(x)
				if not m.AREAS.has(g[0]): bad.append([x["t"], g])
				elif g[1] is String:
					if not need.has(g[0]): need[g[0]] = []
					if not need[g[0]].any(func(o): return o[0] == f and o[1] == ev and o[2] == g[1]):
						need[g[0]].append([f, ev, g[1], x["t"]])
	var seen := {}
	for a in need:
		for o in need[a]:
			# the same map in the same state of the story need be built once
			var k := "%s|%s|%s" % [a, o[0], o[1]]
			if not seen.has(k):
				st["f"] = (o[0] as Dictionary).duplicate(); st["f"]["intro"] = 1; st["ev"] = o[1]
				await quick(a)
				seen[k] = conds(a)
			if not seen[k].has(o[2]): bad.append([a, o[2], o[3], o[0], o[1]])
	ok(bad.is_empty() and n > 100, "%d open quests, each with someone or something waiting: %s" % [n, bad])
## into a map without the fade
func quick(a: String) -> void:
	m._enter(a, "", false)
	W = m.world; hero = m.hero
	await get_tree().process_frame
	await get_tree().process_frame

func _ready() -> void:
	if OS.get_environment("QC_DISPOSABLE_TEST") != "1" or get_parent().had_save:
		push_error("Run in a fresh profile")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.5).timeout
	m = get_parent(); W = m.world; hero = m.hero; st = Game.state
	m.ui.close_dialogue()
	st["f"]["intro"] = 1
	m.ui.lessons_on = false
	Lang.set_lang("zh")
	st["mhp"] = 9999; st["hp"] = 9999.0
	var some := OS.get_environment("QC_GUIDE_PART")
	if some == "play": await play()
	elif some == "stories": await stories()
	elif some != "" and some != "maps":
		for a in some.split(","): await reach(a, true)
	else:
		if some == "":
			await play()
			await stories()
		for a in m.AREAS:
			if a != "pvlane": await reach(a, false)
	print("longest walk across one map: %.1f s" % longest)
	m.ui.close_dialogue()
	await Sfx.finish_review()
	print("DONE fails=%d" % fails)
	get_tree().quit(1 if fails else 0)

func play() -> void:
	var g: Guide = m.guide
	var L: Array = m.ui.LINKS
	st["f"] = {"intro": 1}; st["clues"] = []
	ok(Guide.route(L, "town", "temple") == ["mountain", "temple"], "the road to 少林 goes by 武当山")
	ok(Guide.route(L, "town", "valley").is_empty() and Guide.route(L, "town", "cliff").is_empty(), "a sealed valley is no road, nor the mist south of the marsh")
	st["clues"] = ["map", "token"]
	ok(Guide.route(L, "town", "valley") == ["valley"] and Guide.route(L, "town", "town").is_empty(), "two clues open it")
	st["clues"] = []
	# ---- a walk over two maps, with a foe in the way
	st["f"] = {"intro": 1, "q_bandit": 1}
	await to("town")
	ok(g.start("bandit") and g.on, "set out for the bamboo")
	var t := 0.0
	while m.area.area_id != "bamboo" and t < 60.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	await wait(1.0)
	W = m.world; hero = m.hero
	ok(m.area.area_id == "bamboo" and g.on, "through the gate and still walking (%.0f s)" % t)
	bare()
	var foe: Enemy = W.spawn_enemy("bandit", hero.global_position + Vector3(6, 0, 0))
	await wait(0.4)
	ok(g.on and g.held and hero.led == Vector3.ZERO and "敌人" in g.line(), "a foe holds him where he is, and the line says why")
	hero.touch_move = Vector2(1, 0)
	await wait(0.2)
	ok(g.on, "the stick in a fight does not end the walk")
	hero.touch_move = Vector2.ZERO
	m.ui.touch.move = Vector2.ZERO
	if is_instance_valid(foe): foe.queue_free()
	W.enemies.clear()
	await wait(1.6)
	ok(g.on and not g.held and hero.led != Vector3.ZERO and hero.velocity.length() > 5.0, "the foe falls, and on he goes, at a run (%.1f)" % hero.velocity.length())
	t = 0.0
	while not m.ui.dlg.visible and t < 60.0:
		await get_tree().physics_frame
		W._spawns.clear()
		t += get_physics_process_delta_time()
	ok(m.ui.dlg.visible and not g.on, "赵铁背 is met and the walk is over")
	m.ui.close_dialogue()
	st["f"] = {"intro": 1}
	await to("town")
	g.start("talk")
	t = 0.0
	while not m.ui.dlg.visible and t < 60.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	ok(m.ui.dlg.visible and "雷" in str(m.ui.dlg_node.get("n", "")) and not g.on, "雷捕头 is found and spoken to: %s" % str(m.ui.dlg_node.get("n", "")))
	m.ui.close_dialogue()
	# ---- the tab, the key, and what ends a walk
	await to("town")
	await wait(0.5)
	var b: Button = m.ui.goal_b
	ok(b.is_visible_in_tree() and b.size.y >= 40.0 and b.size.x >= 60.0 and b.text == "寻路", "寻路 stands by the quest line (%s)" % b.size)
	b.pressed.emit()
	await wait(0.2)
	ok(g.on and b.text == "停下", "a tap sets out")
	b.pressed.emit()
	ok(not g.on, "a second tap stops him")
	g.start("talk")
	await wait(0.1)
	hero.touch_move = Vector2(0, 1)
	m.ui.touch.move = Vector2(0, 1)
	await wait(0.1)
	ok(not g.on, "so does the stick")
	hero.touch_move = Vector2.ZERO
	m.ui.touch.move = Vector2.ZERO
	var k := InputEventKey.new()
	k.physical_keycode = KEY_G; k.keycode = KEY_G; k.pressed = true
	Input.parse_input_event(k)
	await wait(0.1)
	ok(g.on, "and G sets out again")
	await to("town")
	ok(not g.on, "a fresh start stops it")
	g.start("talk")
	hero.dead = true
	await wait(0.1)
	ok(not g.on, "and so does a fall")
	hero.dead = false
	Coop.on = true
	ok(not g.start("talk"), "friends fighting together walk on their own feet")
	Coop.on = false
	m.ui.open_menu("q")
	ok(m.ui.menu_body.find_children("*", "Button", true, false).any(func(x): return x.text == "前往"), "the journal has 前往 beside each quest")
	m.ui.close_menu()

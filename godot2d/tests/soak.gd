extends Node
## Long-play soak test: travels the areas over and over, fights with skills,
## opens the menu and map, dies and revives, and logs memory and object
## counts, to catch anything that piles up over a long session.
var M: Node
var f := 0
var lap := 0
var step := 0
var wait := 0
var areas := ["town", "bamboo", "mountain", "marsh", "valley", "dock", "temple", "firefly"]
var laps := 6
var resize_test := false

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("laps="):
			laps = int(a.substr(5))
		if a == "resize":
			resize_test = true
	M = load("res://main.tscn").instantiate()
	add_child(M)

func _log(tag: String) -> void:
	print("%s lap %d f %d | mem %.1f MB | objects %d | nodes %d | orphans %d | resources %d | vid %.1f MB | tex %.1f MB" % [tag, lap, f,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])

func _clear() -> void:
	M.IN.atkHeld = false
	M.IN.atkP = false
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
	f += 1
	if G.U and G.U.dl != null and f > 100:
		G.U.close_dlg()
	if resize_test and f % 20 == 0 and M.get("vp_q") != null:
		# what the automatic resolution does when a phone hovers around the limit
		M.vp_q = 0.55 if M.vp_q > 0.9 else 1.0
		M._fit_vp()
	if wait > 0:
		wait -= 1
		if step == 3:
			M.IN.atkHeld = true
			M.IN.atkP = true
			if wait % 30 == 0:
				M.IN.skP = (wait / 30) % 4 + 1
			M.IN.jx = sin(f * 0.05) * 0.5
		return
	match step:
		0:
			G.U._start(false)
			wait = 90
			step = 1
		1:
			_log("start")
			step = 2
		2:
			_clear()
			M.load_area(areas[(f / 7) % areas.size()])
			G.S.sk = ["dash", "hanyue", "chunyang", "liuyun"]
			G.S.known = G.S.sk.duplicate()
			G.S.qi = 999
			G.S.mqi = 999
			G.U.build_skills()
			M.P.x = 0.0
			M.P.z = 0.0
			M.start_fight({"ks": ["bandit", "bandit", "brute", "cultist", "scorpion"], "x": 2.0, "z": 2.0})
			wait = 600
			step = 3
		3:
			_clear()
			G.U.open_menu()
			wait = 20
			step = 4
		4:
			G.U.close_menu()
			G.U.open_map()
			wait = 20
			step = 5
		5:
			G.U.close_map()
			lap += 1
			_log("lap")
			step = 2 if lap < laps * 8 else 6
		6:
			_log("end")
			get_tree().quit()

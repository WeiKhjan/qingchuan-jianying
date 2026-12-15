extends Node
## Frame-time benchmark: the town crowd, then a fight with skills. Prints
## the average script time per frame (run it headless for the CPU side).
var M: Node
var f := 0
var phase := 0
var t0 := 0
var frames := 0
var ptime := 0.0

func _ready() -> void:
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	M = load("res://main.tscn").instantiate()
	add_child(M)

func _report(name: String) -> void:
	var dt := float(Time.get_ticks_usec() - t0) / frames
	var s := "%s: %.2f ms/frame" % [name, dt / 1000.0]
	print(s, "  process(avg) %.2f ms" % (ptime * 1000.0 / frames), "  nodes ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))

func _start(name: String) -> void:
	ptime = 0.0
	t0 = Time.get_ticks_usec()
	frames = 0

func _process(_d: float) -> void:
	f += 1
	frames += 1
	ptime += Performance.get_monitor(Performance.TIME_PROCESS)
	var U = G.U
	match phase:
		0:
			if f == 30:
				U._start(false)
			if f > 40 and U.dl != null:
				U.finish_type()
				if U.dl.os.size():
					U.pick(U.dl.os[0])
			if f == 200:
				U.close_dlg() if U.dl != null else null
				phase = 1
				_start("town")
		1:
			M.IN.jx = sin(f * 0.02) * 0.6
			if frames == 300:
				_report("town walk")
				M.IN.jx = 0.0
				G.S.sk = ["dash", "hanyue", "chunyang", "liuyun"]
				G.S.known = G.S.sk.duplicate()
				G.S.qi = 999
				G.S.mqi = 999
				G.S.hp = 9999
				U.build_skills()
				M.start_fight({"ks": ["bandit", "bandit", "brute", "cultist", "scorpion", "bandit"]})
				phase = 2
				_start("fight")
		2:
			M.IN.atkHeld = true
			M.IN.atkP = true
			if frames % 40 == 0:
				M.IN.skP = (frames / 40) % 4 + 1
			G.S.hp = maxf(G.S.hp, 100)
			if frames == 300:
				_report("fight")
				get_tree().quit()

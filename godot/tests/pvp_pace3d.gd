extends Node3D
## 门派争锋 played from start to end by a simple stand-in for a player, to see how a
## match unfolds: when the levels come, when the silver runs out of things to buy,
## when each tower falls and how long the whole thing takes.
## Needs the relay: -- --coop=ws://127.0.0.1:8787 (`--n=3` plays three a side;
## `--max=1800` gives up after that many match seconds; `--shot=path` saves pictures;
## `--skill=0.6` is how often the stand-in remembers to step out of a blow).
var main
var co: Coop
var pv: Pvp
var n := 1
var max_t := 1800.0
var shot := ""
var skill := 0.5
var slow := 0.0                 # seconds between the stand-in's presses (0: as fast as the game takes them)
var _act_t := 0.0
var verbose := false
var diff := 1
var _bot_at := {}               # slot -> where its game-played hero last stood
var _bot_d := {}
var _last_p := Vector3.ZERO
var _still := 0.0
var stuck := 0                  # times the stand-in wanted to walk and could not
var sect := "武当"
var back := false
var marks := []                 # [match seconds, what happened]
var lv_seen := 1
var bought_seen := 0
var struct_seen := {}
var dead_time := 0.0
var fight_time := 0.0           # seconds with a foe's hero within ten paces
var idle_time := 0.0            # seconds with no foe of any kind within ten paces
var _shots := 0
var _dodge_t := 0.0

func mark(s: String) -> void:
	marks.append([pv.t, s])
	print("%2d:%02d  %s" % [int(pv.t) / 60, int(pv.t) % 60, s])

func until(f: Callable, sec: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not f.call():
		if Time.get_ticks_msec() - t0 > sec * 1000.0:
			return false
		await get_tree().physics_frame
	return true

func _ready() -> void:
	if OS.get_environment("QC_DISPOSABLE_TEST") != "1" or FileAccess.file_exists(Game.SAVE):
		push_error("Run in a fresh profile")
		get_tree().quit(1)
		return
	var ts := 6.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--n="):
			n = int(a.substr(4))
		if a.begins_with("--max="):
			max_t = float(a.substr(6))
		if a.begins_with("--shot="):
			shot = a.substr(7)
		if a.begins_with("--skill="):
			skill = float(a.substr(8))
		if a.begins_with("--diff="):
			diff = int(a.substr(7))
		if a == "--falls":
			verbose = true
		if a.begins_with("--slow="):
			slow = float(a.substr(7))
		if a.begins_with("--sect="):
			sect = a.substr(7)
		if a.begins_with("--ts="):
			ts = float(a.substr(5))
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.ui.title_ov.hide()
	Game.at_title = false
	co = main.coop
	pv = co.pv
	co.create("试剑", true)
	if not await until(func(): return co.phase == "lobby", 120.0):
		print("FAIL no lobby (%s)" % co.phase)
		get_tree().quit(1)
		return
	pv.n = n
	pv.diff = diff
	co.start()
	if not await until(func(): return co.choosing_sect, 240.0):
		print("FAIL the match did not begin")
		get_tree().quit(1)
		return
	co.pick_sect(sect)
	Engine.time_scale = ts
	var rep := 0.0
	while pv.t < max_t and not pv.over:
		await get_tree().physics_frame
		_auto(get_physics_process_delta_time())
		_watch()
		if shot != "" and pv.t > 40.0 + 25.0 * _shots and _shots < 7 and not main.hero.dead:
			Engine.time_scale = 1.0
			main.hero.touch_move = Vector2.ZERO
			if _shots == 0:
				pv.call_out("第一滴血", "试剑 击倒了 阿青", Pvp.TCOL[pv.team].lightened(0.35))
			elif _shots == 1:
				main.ui.coop_ui.open_shop()
			elif _shots == 2:
				main.ui.coop_ui.open_tab()
			elif _shots == 4:
				main.rig.set_top(main.rig.TOP_MIN)       # the three views: near, far, following
			elif _shots == 5:
				main.rig.set_top(main.rig.TOP_MAX)
			elif _shots == 6:
				main.ui.coop_ui.swap_view()
			for i in (14 if _shots < 4 else 40):
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s%02d.png" % [shot, _shots])
			main.ui.coop_ui.shop.visible = false
			main.ui.coop_ui.tab.visible = false
			if _shots == 6:
				main.ui.coop_ui.swap_view()
				main.rig.set_top(15.0)
			_shots += 1
			Engine.time_scale = ts
		if pv.t > rep:
			rep += 60.0
			_report()
	main.hero.touch_move = Vector2.ZERO
	_report()
	if shot != "":
		Engine.time_scale = 1.0
		for i in 60:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%send.png" % shot)
	var me: Dictionary = pv.slots[co.my_id]
	print("PACE over=%s win=%s t=%d k=%d d=%d lv=%d items=%d silver=%d dead=%ds fight=%ds quiet=%ds stat=%s" % [str(pv.over),
		"mine" if pv.win_team == pv.team else "theirs", int(pv.t), int(me["k"]), int(me["d"]), int(Game.state["lv"]),
		pv.bought.size(), int(Game.state["silver"]), int(dead_time), int(fight_time), int(idle_time), str(pv.stat)])
	Engine.time_scale = 1.0
	co.close()
	await get_tree().create_timer(0.3).timeout
	get_tree().quit(0)

func _report() -> void:
	var hp := []
	for sid in ["0o", "0i", "0b", "1o", "1i", "1b"]:
		hp.append(maxi(0, pv.structs[sid].hp))
	var rows := []
	for id in pv.slots:
		var sl: Dictionary = pv.slots[id]
		rows.append("%s%d lv%d %d/%d" % ["b" if sl["bot"] else "P", sl["tm"], int(Game.state["lv"]) if id == co.my_id else int(sl["lv"]), sl["k"], sl["d"]])
	print("%2d:%02d  towers %s  %s  silver %d items %d" % [int(pv.t) / 60, int(pv.t) % 60, str(hp), " | ".join(rows), int(Game.state["silver"]), pv.bought.size()])

func _watch() -> void:
	var st: Dictionary = Game.state
	var dt := get_physics_process_delta_time()
	if int(st["lv"]) != lv_seen:
		lv_seen = int(st["lv"])
		mark("修为 %d" % lv_seen)
	if pv.bought.size() != bought_seen:
		bought_seen = pv.bought.size()
		mark("bought %s (%d of %d)" % [str(pv.bought[-1]), bought_seen, Pvp.ITEMS.size()])
	for sid in pv.structs:
		var e: Enemy = pv.structs[sid]
		if not struct_seen.has(sid) and (not is_instance_valid(e) or e.dead):
			struct_seen[sid] = true
			mark("%s %s falls" % [Pvp.TEAM[int(sid.left(1))], {"o": "outer tower", "i": "inner tower", "b": "hall"}[sid.right(1)]])
	var h = main.hero
	if verbose:
		for id in pv.slots:
			var sl: Dictionary = pv.slots[id]
			if not sl["bot"]:
				continue
			var b = sl["e"]
			if b != null and is_instance_valid(b) and not b.dead:
				var foes := 0
				var heroes := 0
				for u in pv.units:
					if is_instance_valid(u) and not u.dead and u.tm == 1 - int(sl["tm"]) and Pvp._d(u.global_position, b.global_position) < 8.0:
						if u.uk == "minion":
							foes += 1
						elif u.uk in ["bot", "hero"]:
							heroes += 1
				if int(sl["tm"]) != pv.team and not h.dead and Pvp._d(h.global_position, b.global_position) < 8.0:
					heroes += 1
				var tw = pv._tower_over(1 - int(sl["tm"]), b.global_position)
				_bot_at[id] = "lv%d at (%d,%d) %s hp %d/%d, near: %d 弟子 %d heroes%s" % [int(sl["lv"]), int(b.global_position.x), int(b.global_position.z), str(b.pv.get("mode", "")), b.hp, b.max_hp, foes, heroes, " UNDER TOWER" if tw != null else ""]
			if int(sl["d"]) != int(_bot_d.get(id, 0)):
				_bot_d[id] = int(sl["d"])
				mark("fall of b%d %s | %s" % [int(sl["tm"]), str(_bot_at.get(id, "?")), str(pv.feed[-1][0]) if not pv.feed.is_empty() else ""])
	if h.dead:
		dead_time += dt
		return
	var P: Vector3 = h.global_position
	var hero_near := false
	var any_near := false
	for e in Game.world.enemies:
		if is_instance_valid(e) and not e.dead and Pvp._d(e.global_position, P) < 10.0:
			any_near = true
			if e.uk in ["bot", "hero"]:
				hero_near = true
	if hero_near:
		fight_time += dt
	if not any_near:
		idle_time += dt

## the stand-in: walk with the 弟子, strike what is near, use the arts, go home when hurt, spend the silver
func _auto(dt: float) -> void:
	var W = Game.world
	var h = main.hero
	var st: Dictionary = Game.state
	h.touch_move = Vector2.ZERO
	if h.dead or pv.at_shop():
		for i in range(Pvp.ITEMS.size() - 1, -1, -1):
			pv.buy(i)
	if h.dead:
		return
	var P: Vector3 = h.global_position
	var hpf := float(st["hp"]) / maxf(1.0, float(st["mhp"]))
	if hpf < 0.3:
		back = true
	elif back and hpf > 0.92:
		back = false
	var goal := Vector3(pv._front(pv.team), 0, 0.6)
	if back:
		goal = pv.home(pv.team)
	else:
		# the nearest foe worth striking
		var best: Enemy = null
		var bd := 9.0
		for e in W.enemies:
			if not is_instance_valid(e) or e.dead or not e.visible:
				continue
			var d: float = Pvp._d(e.global_position, P) - e.hit_radius
			if e.uk == "struct":
				if pv.guarded(e) or pv._allies_near(pv.team, e.global_position, Pvp.TOWER_R) == 0:
					continue
			elif e.uk in ["camp", "lord"]:
				continue
			else:
				var tw := pv._tower_over(1 - pv.team, e.global_position)
				if tw != null and pv._allies_near(pv.team, tw.global_position, Pvp.TOWER_R) == 0:
					continue
			if e.uk in ["bot", "hero"]:
				d -= 1.5            # a hero first, when one is about as near
			if d < bd:
				bd = d
				best = e
		if best != null:
			var d2: float = Pvp._d(best.global_position, P) - best.hit_radius
			if d2 < 1.9:
				goal = P
				var to := best.global_position - P
				h.facing = atan2(to.x, to.z)
				_act_t -= dt
				if _act_t <= 0.0:
					_act_t = slow
					h.press_attack()
					for i in (st["sk"] as Array).size():
						if float(h.cds.get(str(st["sk"][i]), 0.0)) <= 0.0 and float(st["qi"]) > 30.0 and not h.busy() and (slow <= 0.0 or randf() < 0.5):
							h.press_skill(i)
							break
			else:
				goal = best.global_position
		# step out of a blow that is being wound up
		_dodge_t -= dt
		if _dodge_t <= 0.0:
			for e in W.enemies:
				if is_instance_valid(e) and not e.dead and e.st == "wind" and Pvp._d(e.global_position, P) < 4.5:
					_dodge_t = 1.0
					if randf() < skill:
						h.press_dodge()
					break
	# round this side's hall, which stands in the road
	var hx: float = Pvp.sgn(pv.team) * Pvp.X_BASE
	if (P.x - hx) * (goal.x - hx) < 0.0 and absf(P.x - hx) < 7.0:
		goal = Vector3(hx + signf(goal.x - hx) * 1.5, 0, 4.8)
	goal = pv._past_towers(P, goal, 0.5)
	var dv := goal - P
	dv.y = 0.0
	if dv.length() > 0.7:
		var w := dv.normalized().rotated(Vector3.UP, -h.cam_yaw)
		h.touch_move = Vector2(w.x, w.z)
		# wanting to walk and going nowhere: say where, and step aside
		_still = _still + dt if Pvp._d(P, _last_p) < 0.02 and not h.busy() and float(pv.cc["stun"]) <= 0.0 else 0.0
		if _still > 2.0:
			_still = 0.0
			stuck += 1
			print("STUCK %d:%02d at (%.1f,%.1f) going to (%.1f,%.1f) back=%s" % [int(pv.t) / 60, int(pv.t) % 60, P.x, P.z, goal.x, goal.z, str(back)])
			h.global_position += Vector3(0, 0, 1.5 if P.z < 0.0 else -1.5)
	else:
		_still = 0.0
	_last_p = P

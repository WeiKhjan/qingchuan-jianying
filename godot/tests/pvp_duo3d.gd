extends Node3D
## 门派争锋 between two games through the relay: run one with --role=host and one
## with --role=guest (and --coop=ws://127.0.0.1:8787). The host strikes the guest down,
## both games count the fall, the guest returns at the spring, and both agree who won.
var main
var co: Coop
var pv: Pvp
var role := "host"
var fails := 0

func ok(c: bool, s: String) -> void:
	print(("ok   " if c else "FAIL ") + role + ": " + s)
	if not c:
		fails += 1

func until(f: Callable, sec: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not f.call():
		if Time.get_ticks_msec() - t0 > sec * 1000.0:
			return false
		await get_tree().physics_frame
	return true

func other() -> int:
	for id in pv.slots:
		if id != co.my_id:
			return id
	return -1

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--role="):
			role = a.substr(7)
	var host := role == "host"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.ui.title_ov.hide()
	Game.at_title = false
	co = main.coop
	pv = co.pv
	co.vs = true
	co._open("DUEL", "甲" if host else "乙")
	if not await until(func(): return co.phase in ["lobby", "play"] and co.count() == 2, 30.0):
		ok(false, "two in the room (%s, %d)" % [co.phase, co.count()])
		_end()
		return
	if host:
		pv.n = 1
		co.start()
	if not await until(func(): return co.choosing_sect, 20.0):
		ok(false, "the match began")
		_end()
		return
	var W = Game.world
	var h = main.hero
	var st: Dictionary = Game.state
	ok(Coop.pvp and pv.slots.size() == 2, "two heroes, none played by the game (%d)" % pv.slots.size())
	ok(pv.team == (0 if host else 1), "sides: %d" % pv.team)
	co.pick_sect("武当" if host else "少林")
	if not await until(func(): return pv.t > 22.0, 60.0):
		ok(false, "the clock runs (%.1f)" % pv.t)
		_end()
		return
	var mine := 0
	var theirs := 0
	var foe: Enemy = null
	for e in pv.live():
		if e.uk == "minion":
			if e.tm == pv.team:
				mine += 1
			else:
				theirs += 1
		elif e.uk == "hero" and e.tm != pv.team:
			foe = e
	ok(mine >= 3 and theirs >= 3, "both sides' 弟子 are on the field (%d, %d)" % [mine, theirs])
	ok(foe != null and foe in W.enemies, "the other player can be struck")
	st["silver"] = 2000
	for i in ([2, 0] if host else [4]):
		ok(pv.buy(i), "bought %s" % str(Pvp.ITEMS[i]["id"]))
	var spot := Vector3(-1.2 if host else 1.2, 0.1, 5.5)
	if host:
		st["hp"] = 9999.0
		var done := func(): return int(pv.slots[co.my_id]["k"]) >= 1
		var t0 := Time.get_ticks_msec()
		var nx := 0
		while not done.call() and Time.get_ticks_msec() - t0 < 40000:
			h.global_position = spot
			st["hp"] = 9999.0
			nx += 1
			if nx % 20 == 0 and foe != null and is_instance_valid(foe) and not foe.dead:
				W.hit(foe, 30.0, 0.0, Vector3.RIGHT)
			await get_tree().physics_frame
		ok(done.call(), "the blow that fells the other player is counted")
		ok(int(pv.slots[other()]["d"]) == 1 and pv.score()[0] == 1, "score %s" % str(pv.score()))
		ok(int(st["lv"]) >= 2 or int(st.get("xp", 0)) > 0, "and pays experience (lv %d)" % int(st["lv"]))
		ok(pv.blood and int(pv.slots[co.my_id]["ks"]) == 1, "the first fall of the match is called out")
		var m := pv.t
		await until(func(): return pv.t > m + 12.0, 60.0)
		for sid in ["1o", "1i", "1b"]:
			var e: Enemy = pv.structs[sid]
			for i in 80:
				if e.dead:
					break
				W.hit(e, 9999.0, 0.0, Vector3.RIGHT, false, {"exact": true})
			await get_tree().create_timer(0.5).timeout
	else:
		st["hp"] = 70.0
		var t1 := Time.get_ticks_msec()
		while not h.dead and Time.get_ticks_msec() - t1 < 40000:
			h.global_position = spot
			await get_tree().physics_frame
		ok(h.dead, "the other player's blows land and fell this hero (hp %d)" % int(st["hp"]))
		if await until(func(): return not h.dead, 30.0):
			ok(int(pv.slots[other()]["k"]) == 1 and int(pv.slots[co.my_id]["d"]) == 1, "both games count the same fall")
			ok(pv._d(h.global_position, pv.home(pv.team)) < 3.0, "the hero is back at the spring")
			ok(pv.blood and pv.fell_by == "甲" and int(pv.slots[co.my_id]["ds"]) == 1, "this game knows who felled its hero (%s)" % pv.fell_by)
		else:
			ok(false, "the hero comes back")
	if await until(func(): return pv.over, 40.0):
		ok(pv.win_team == 0, "both games agree who won (%d)" % pv.win_team)
		ok(co.won == host, "and whether this hero did")
		var seen_gear := {}
		for r in pv.table():
			seen_gear[r[6]] = r[8]
		var hg := ["i_hp1", "i_atk1"]
		ok(seen_gear == {true: hg if host else ["i_spd"], false: ["i_spd"] if host else hg}, "each sees what both have bought: %s" % str(seen_gear))
		var pic := OS.get_environment("SHOT")
		if pic != "":
			await until(func(): return main.ui.coop_ui.result.visible, 15.0)
			await get_tree().create_timer(1.0).timeout
			get_viewport().get_texture().get_image().save_png(pic + "3d_%s.png" % role)
	else:
		ok(false, "the match ends")
	_end()

func _end() -> void:
	print("PVP DUO 3D %s %s (%d failed)" % [role, "PASSED" if fails == 0 else "FAILED", fails])
	if role == "host":
		await get_tree().create_timer(1.5).timeout
	co.close()
	get_tree().quit(1 if fails else 0)

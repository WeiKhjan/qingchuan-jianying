extends Node3D
## 门派争锋 with one player and the rest played by the game: the lane, the towers,
## the waves, levels, a fall and a return, and the end of the match.
## Needs the relay: -- --coop=ws://127.0.0.1:8787 (`--n=3` plays three a side;
## `--soak=300` plays that many match seconds and reports; `--shot=path` saves pictures).
var main
var co: Coop
var pv: Pvp
var n := 1
var soak := 0.0
var shot := ""
var fails := 0
var seen := {}

func ok(c: bool, s: String) -> void:
	print(("ok   " if c else "FAIL ") + s)
	if not c:
		fails += 1

func until(f: Callable, sec: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not f.call():
		if Time.get_ticks_msec() - t0 > sec * 1000.0:
			return false
		await get_tree().physics_frame
	return true

## waits until the match clock has moved on by sec
func clock(sec: float) -> void:
	var t0 := pv.t
	while pv.t < t0 + sec and not pv.over:
		for e in pv.units:
			if is_instance_valid(e):
				seen[e.kind] = true
		await get_tree().physics_frame

func _ready() -> void:
	if OS.get_environment("QC_DISPOSABLE_TEST") != "1" or FileAccess.file_exists(Game.SAVE):
		push_error("Run in a fresh profile")
		get_tree().quit(1)
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--n="):
			n = int(a.substr(4))
		if a.begins_with("--soak="):
			soak = float(a.substr(7))
		if a.begins_with("--shot="):
			shot = a.substr(7)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.ui.title_ov.hide()
	Game.at_title = false
	co = main.coop
	pv = co.pv
	co.create("试剑", true)
	if not await until(func(): return co.phase == "lobby", 60.0):
		ok(false, "reached the lobby (%s)" % co.phase)
		_end()
		return
	pv.n = n
	co.start()
	if not await until(func(): return co.choosing_sect, 20.0):
		ok(false, "the match began")
		_end()
		return
	var W = Game.world
	var h = main.hero
	var st: Dictionary = Game.state
	ok(Coop.pvp and W.area.area_id == Pvp.MAP, "the match is on the lane")
	ok(pv.structs.size() == 6, "six structures stand (%d)" % pv.structs.size())
	ok(pv.slots.size() == n * 2, "%d heroes (%d)" % [n * 2, pv.slots.size()])
	co.pick_sect("武当")
	ok("palm" in st["sk"] and not "liuyun" in st["sk"], "the hero starts with the first art of the sect %s" % str(st["sk"]))
	Engine.time_scale = 6.0
	if soak > 0.0:
		await _soak()
		return
	await clock(24.0)
	ok(seen.has("pvm") and seen.has("pvr"), "a wave has marched %s" % str(seen.keys()))
	ok(pv.camp_up == [true, true, true, true] and pv.live().filter(func(e): return e.uk == "camp" and e in W.enemies).size() >= 7, "the woods have their bandits, whatever the size of the match")
	ok(pv.lord_in() > 0.0, "and 守碑剑魄 is on its way")
	var bots := 0
	for id in pv.slots:
		if pv.slots[id]["bot"] and pv.slots[id]["e"] != null:
			bots += 1
	ok(bots == n * 2 - 1, "the game's heroes are on the field (%d)" % bots)
	pv.gain(400, 500)
	ok(int(st["lv"]) >= 3 and "liuyun" in st["sk"], "levels teach the sect's arts: lv %d %s" % [int(st["lv"]), str(st["sk"])])
	var s0 := int(st["silver"])
	h.global_position = pv.home(pv.team)
	ok(pv.buy(0) and int(st["silver"]) < s0, "the shop sells at the spring")
	# the view: high over the lane and set nearer or further, or following the hero
	var rig = main.rig
	var camd0 := float(st.get("camd", 9.0))
	rig.set_top(99.0)
	rig.zoom(0.8)
	ok(rig.high() and is_equal_approx(rig.top_d, rig.TOP_MAX * 0.8) and is_equal_approx(float(st.get("camd", 9.0)), camd0), "the high view is set nearer and further, and the story's view is left alone (%.1f)" % rig.top_d)
	rig.yaw = 0.0
	rig.look(Vector2(200, 0))
	ok(rig.yaw == 0.0, "the high view does not turn")
	main.ui.coop_ui.swap_view()
	rig.look(Vector2(200, 0))
	ok(not rig.high() and rig.yaw != 0.0, "the view that follows the hero turns as in 同道共战")
	ok(rig.pose == rig.POSE["coop"] and is_equal_approx(rig.dist, 10.2), "and starts from the view of 同道共战 (%.1f)" % rig.dist)
	rig.set_dist(99.0)
	ok(is_equal_approx(float(st["coopd"]), 13.0) and is_equal_approx(float(st.get("camd", 9.0)), camd0), "whose distance is its own")
	rig.set_dist(10.2)
	main.ui.coop_ui.swap_view()
	rig.set_top(14.5)
	ok(rig.high(), "and the high view comes back")
	if n >= 2:
		var ally := -1
		var other := -1
		for id in pv.slots:
			if id == co.my_id:
				continue
			if int(pv.slots[id]["tm"]) == pv.team:
				ally = id
			else:
				other = id
		var a0 := int(pv.slots[co.my_id]["a"])
		pv._hero_fell(other, ally, 1, W.hero.global_position)
		ok(int(pv.slots[co.my_id]["a"]) == a0 + 1, "standing by when one of the other side falls is an assist")
		pv._watch_ally(W.hero.global_position)
		ok(pv.watch_id >= 0 and rig.watch != null and pv.watching() != "", "down, the view goes to one of this side (%s)" % pv.watching())
		await clock(0.2)
		ok(pv.watch_id < 0 and rig.watch == null, "and comes back when the hero stands")
	# an allied 弟子 takes nothing from this hero's blade
	var friend: Enemy = null
	for e in pv.units:
		if is_instance_valid(e) and e.uk == "minion" and e.ally and not e.dead:
			friend = e
	ok(friend != null and not (friend in W.enemies), "this side's 弟子 are not foes")
	# walk under the far tower and stand there
	h.global_position = Vector3(-Pvp.sgn(pv.team) * (Pvp.X_OUT - 2.0), 0.1, Pvp.TOWER_Z + 2.0)
	st["hp"] = 30.0
	if await until(func(): return h.dead, 30.0):
		ok(true, "the far tower fells a hero who walks in alone")
		ok(int(pv.slots[co.my_id]["d"]) == 1, "and the fall is counted")
		if await until(func(): return not h.dead, 60.0):
			ok(pv._d(h.global_position, pv.home(pv.team)) < 3.0 and float(st["hp"]) > 0.0, "the hero comes back at the spring")
		else:
			ok(false, "the hero comes back (dead_t %.1f)" % pv.dead_t)
	else:
		ok(false, "the far tower fells the hero (hp %d)" % int(st["hp"]))
	# break the other side by hand: outer, inner, hall
	var foe := 1 - pv.team
	var inner: Enemy = pv.structs["%di" % foe]
	var hp0 := inner.hp
	W.hit(inner, 500.0, 0.0, Vector3.RIGHT)
	ok(inner.hp == hp0, "the inner tower is guarded while the outer stands")
	var mine: Enemy = pv.structs["%do" % pv.team]
	hp0 = mine.hp
	W.hit(mine, 500.0, 0.0, Vector3.RIGHT)
	ok(mine.hp == hp0, "this side's tower takes nothing from this hero")
	for sid in ["o", "i", "b"]:
		var e: Enemy = pv.structs["%d%s" % [foe, sid]]
		for i in 60:
			if e.dead:
				break
			W.hit(e, 9999.0, 0.0, Vector3.RIGHT, false, {"exact": true})
		ok(e.dead, "%s falls" % sid)
		await clock(1.0)
	await until(func(): return pv.over, 5.0)
	ok(pv.over and pv.win_team == pv.team, "breaking the hall wins the match")
	ok(co.phase == "play", "the hall is seen to fall before the result covers it")
	await until(func(): return co.phase == "over", 6.0)
	ok(co.phase == "over", "and the match ends (%s)" % co.phase)
	ok(pv.table().size() == n * 2 and pv.table()[0].size() == 9, "with a table of every hero, assists and all")
	ok(pv.table().all(func(r): return r[8] == (pv.bought if r[6] else [])) and not pv.bought.is_empty(), "and what each has bought: %s" % str(pv.bought))
	ok(str(Game.state.get("pvsect", "")) == co.sect, "the sect played is the one at hand next time")
	_end()

func _soak() -> void:
	var W = Game.world
	var rep := 0.0
	var shots := 0
	var at := [[26.0, Vector3(-3, 0.1, 1)], [34.0, Vector3(-8, 0.1, -1)], [40.0, Vector3(-27, 0.1, 4)], [46.0, Vector3(-13, 0.1, -14)]]
	while pv.t < soak and not pv.over:
		await clock(1.0)
		if shot != "" and shots < at.size() and pv.t > float(at[shots][0]):
			Engine.time_scale = 1.0
			main.hero.global_position = at[shots][1]
			Game.state["hp"] = 9999.0
			if shots == 2:
				main.ui.coop_ui.open_shop()
			for i in 50:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s%d.png" % [shot, shots])
			main.ui.coop_ui.shop.visible = false
			shots += 1
			Engine.time_scale = 6.0
		if pv.t > rep:
			rep += 30.0
			var hp := []
			for sid in ["0o", "0i", "0b", "1o", "1i", "1b"]:
				hp.append(pv.structs[sid].hp)
			var lv := []
			for id in pv.slots:
				var sl: Dictionary = pv.slots[id]
				var s := "%s%d:%d/%d/%d" % ["b" if sl["bot"] else "p", sl["tm"], sl["lv"], sl["k"], sl["d"]]
				var e = sl["e"]
				if e != null and is_instance_valid(e):
					s += "@%d,%d %s hp%d" % [int(e.global_position.x), int(e.global_position.z), str(e.pv.get("mode", "")), e.hp]
				lv.append(s)
			print("t=%d units=%d foes=%d structs=%s heroes=%s" % [int(pv.t), pv.units.size(), W.enemies.size(), str(hp), str(lv)])
	ok(seen.has("pvm"), "units seen: %s" % str(seen.keys()))
	ok(pv.units.size() < 90, "the field does not fill up (%d)" % pv.units.size())
	print("over=%s win=%d" % [str(pv.over), pv.win_team])
	_end()

func _end() -> void:
	Engine.time_scale = 1.0
	print("PVP SOLO 3D %s (%d failed)" % ["PASSED" if fails == 0 else "FAILED", fails])
	co.close()
	await get_tree().create_timer(0.3).timeout
	get_tree().quit(1 if fails else 0)

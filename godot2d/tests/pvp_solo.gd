extends Node
## 门派争锋 with one player and the rest played by the game: the lane, the towers,
## the waves, levels, a fall and a return, and the end of the match.
## Needs the relay: --coop=ws://127.0.0.1:8787. `--n=3` plays three a side.
var M: Node
var co: Coop
var f := 0
var step := 0
var n := 1
var fails := 0
var seen := {}
var mark := 0.0
var wall := 0
var soak := 0.0              # play this many match seconds and report, breaking nothing by hand
var rep := 0.0
var shot := ""               # save pictures of the match under this path
var shots := 0

func ok(c: bool, s: String) -> void:
	print(("ok   " if c else "FAIL ") + s)
	if not c:
		fails += 1

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--n="):
			n = int(a.substr(4))
		if a.begins_with("--shot="):
			shot = a.substr(7)
		if a.begins_with("--soak="):
			soak = float(a.substr(7))
	M = load("res://main.tscn").instantiate()
	add_child(M)

func _process(_dt: float) -> void:
	f += 1
	if f == 30:
		G.U._start(false)
	if f == 90:
		if G.U.dl != null:
			G.U.close_dlg()
		co = Coop.I
		co.create("试剑", true)
	if co == null:
		return
	match step:
		0:
			if co.phase == "lobby":
				co.pv.n = n
				co.start()
				step = 1
			elif f > 900:
				ok(false, "reached the lobby (%s)" % co.phase)
				_end()
		1:
			if co.choosing_sect:
				ok(Coop.pvp and co.map == Pvp.MAP, "the match is on the lane")
				ok(co.pv.structs.size() == 6, "six structures stand (%d)" % co.pv.structs.size())
				ok(co.pv.slots.size() == n * 2, "%d heroes (%d)" % [n * 2, co.pv.slots.size()])
				co.pick_sect("武当")
				ok("palm" in G.S.sk and not "liuyun" in G.S.sk, "the hero starts with the first art of the sect %s" % str(G.S.sk))
				Engine.time_scale = 8.0
				step = 20 if soak > 0.0 else 2
		20:
			for e in M.ALL:
				seen[str(e.k)] = true
			if shot != "":
				var at: Array = [[26.0, [-3.0, 1.0]], [34.0, [-8.0, -1.0]], [40.0, [-27.0, 3.0]], [46.0, [-13.0, -15.0]]]
				if shots < at.size() and co.pv.t > float(at[shots][0]):
					if wall == 0:
						Engine.time_scale = 1.0
						M.P.x = at[shots][1][0]
						M.P.z = at[shots][1][1]
						M.cam_snap = true
						G.S.hp = 9999.0
						if shots == 0:
							co.pv.call_out("第一滴血", "试剑 击倒了 阿青", co.pv._tcol(0))
						if shots == 1:
							G.S.pvz = 2             # the far view
						if shots == 3:
							G.S.pvz = 0             # and the near one
						if shots == 2:
							G.U.pvp_ui.open_shop()
					wall += 1
					if wall > 40:
						get_viewport().get_texture().get_image().save_png("%s%d.png" % [shot, shots])
						if G.U.state != "play":
							G.U.show_ov("")
						shots += 1
						wall = 0
						Engine.time_scale = 8.0
			if co.pv.t > rep or co.pv.over:
				rep += 30.0
				var hp := []
				for sid in ["0o", "0i", "0b", "1o", "1i", "1b"]:
					hp.append(int(co.pv.structs[sid].hp))
				var lv := []
				for id in co.pv.slots:
					var sl: Dictionary = co.pv.slots[id]
					var at := ""
					if sl.e != null:
						at = "@%d,%d %s hp%d/%d xp%d" % [int(sl.e.x), int(sl.e.z), str(sl.e.get("mode", "")), int(sl.e.hp), int(sl.e.mhp), int(sl.xp)]
					lv.append("%s%d:%d/%d/%d%s" % ["b" if sl.bot else "p", sl.tm, sl.lv, sl.k, sl.d, at])
				print("t=%d units=%d structs=%s heroes=%s score=%s" % [int(co.pv.t), M.ALL.size(), str(hp), str(lv), str(co.pv.score())])
			if co.pv.t > soak or co.pv.over:
				ok(seen.has("pvm"), "units seen: %s" % str(seen.keys()))
				ok(M.ALL.size() < 90, "the field does not fill up (%d)" % M.ALL.size())
				print("over=%s win=%d" % [str(co.pv.over), co.pv.win_team])
				_end()
		2:
			for e in M.ALL:
				seen[str(e.k)] = true
			if co.pv.t > 24.0:
				ok(seen.has("pvm") and seen.has("pvr"), "a wave has marched %s" % str(seen.keys()))
				var bots := 0
				for id in co.pv.slots:
					if co.pv.slots[id].bot and co.pv.slots[id].e != null:
						bots += 1
				ok(bots == n * 2 - 1, "the game's heroes are on the field (%d)" % bots)
				ok(co.pv.camp_up == [true, true, true, true] and co.pv.lord_in() > 0.0, "the woods have their bandits, whatever the size of the match")
				co.pv.gain(400, 500)
				ok(int(co.pv.slots[co.my_id].lv) >= 3 and "liuyun" in G.S.sk, "levels teach the sect's arts: lv %d %s" % [int(co.pv.slots[co.my_id].lv), str(G.S.sk)])
				var s0 := int(G.S.silver)
				M.P.x = co.pv.home(co.pv.team).x
				ok(co.pv.buy(0) and int(G.S.silver) < s0, "the shop sells at the spring")
				G.U.pvp_ui.next_view()
				ok(int(G.S.pvz) == 2, "the view is set further off")
				G.U.pvp_ui.next_view()
				G.U.pvp_ui.next_view()
				ok(int(G.S.pvz) == 1, "and comes round to the middle again")
				if n >= 2:
					var ally := -1
					var other := -1
					for id in co.pv.slots:
						if id == co.my_id:
							continue
						if int(co.pv.slots[id].tm) == co.pv.team:
							ally = id
						else:
							other = id
					var a0 := int(co.pv.slots[co.my_id].a)
					co.pv._hero_fell(other, ally, 1, M.P.x, M.P.z)
					ok(int(co.pv.slots[co.my_id].a) == a0 + 1, "standing by when one of the other side falls is an assist")
					co.pv._watch_ally()
					ok(co.pv.watch_id >= 0 and M.cam_watch != null and co.pv.watching() != "", "down, the view goes to one of this side (%s)" % co.pv.watching())
				M.P.x = -Pvp.sgn(co.pv.team) * (Pvp.X_OUT - 2.0)
				M.P.z = Pvp.TOWER_Z + 2.0
				G.S.hp = 30.0
				mark = co.pv.t
				step = 3
		3:
			if M.P.dead or co.pv.dead_t > 0.0:
				ok(true, "the far tower fells a hero who walks in alone")
				ok(int(co.pv.slots[co.my_id].d) == 1, "and the fall is counted")
				mark = co.pv.t
				step = 4
			elif co.pv.t > mark + 20.0:
				ok(false, "the far tower fells the hero (hp %d)" % int(G.S.hp))
				step = 5
		4:
			if not M.P.dead and co.pv.dead_t <= 0.0:
				ok(absf(M.P.x - co.pv.home(co.pv.team).x) < 3.0 and G.S.hp > 0, "the hero comes back at the spring")
				ok(M.cam_watch == null and co.pv.watch_id < 0, "and the view is the hero's again")
				step = 5
			elif co.pv.t > mark + 30.0:
				ok(false, "the hero comes back (dead_t %.1f)" % co.pv.dead_t)
				step = 5
		5:
			# break the enemy side by hand: outer, inner, hall
			var foe := 1 - co.pv.team
			var inner = co.pv.structs["%di" % foe]
			var hp0: float = inner.hp
			M.hit_e(inner, 500, 0, 1, 0, false)
			ok(inner.hp == hp0, "the inner tower is guarded while the outer stands")
			_raze("%do" % foe)
			ok(co.pv.structs["%do" % foe].dead, "the outer tower falls")
			mark = co.pv.t
			step = 6
		6:
			if co.pv.t > mark + 1.5:
				_raze("%di" % (1 - co.pv.team))
				mark = co.pv.t
				step = 7
		7:
			if co.pv.t > mark + 1.5:
				_raze("%db" % (1 - co.pv.team))
				mark = co.pv.t
				wall = 0
				step = 8
		8:
			wall += 1
			if co.pv.over:
				ok(co.pv.win_team == co.pv.team, "breaking the hall wins the match")
				ok(co.phase == "play" and M.cam_watch != null, "the hall is seen to fall before the result covers it")
				wall = 0
				step = 9
			elif wall > 600:
				ok(false, "the match ends")
				_end()
		9:
			wall += 1
			if co.phase == "over":
				ok(M.cam_watch == null, "and the match ends, the view let go")
				ok(co.pv.table().size() == n * 2 and co.pv.table()[0].size() == 9, "with a table of every hero, assists and all")
				ok(co.pv.table().all(func(r): return r[8] == (co.pv.bought if r[6] else [])) and not co.pv.bought.is_empty(), "and what each has bought: %s" % str(co.pv.bought))
				ok(str(G.S.get("pvsect", "")) == co.sect, "the sect played is the one at hand next time")
				_end()
			elif wall > 600:
				ok(false, "the match ends")
				_end()

func _raze(sid: String) -> void:
	var e = co.pv.structs[sid]
	for i in 60:
		if e.dead:
			break
		M.hit_e(e, 9999, 0, 1, 0, false, {"exact": true})

func _end() -> void:
	step = 99
	Engine.time_scale = 1.0
	print("PVP SOLO %s (%d failed)" % ["PASSED" if fails == 0 else "FAILED", fails])
	co.close()
	M.set_process(false)
	get_tree().quit(1 if fails else 0)

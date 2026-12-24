extends Node
## 门派争锋 between two games through the relay: run one with --role=host and one
## with --role=guest (and --coop=ws://127.0.0.1:8787). The host strikes the guest down.
var M: Node
var co: Coop
var f := 0
var step := 0
var role := "host"
var fails := 0
var mark := 0.0
var wall := 0

func ok(c: bool, s: String) -> void:
	print(("ok   " if c else "FAIL ") + role + ": " + s)
	if not c:
		fails += 1

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--role="):
			role = a.substr(7)
	M = load("res://main.tscn").instantiate()
	add_child(M)

func _process(_dt: float) -> void:
	f += 1
	wall += 1
	if f == 30:
		G.U._start(false)
	if f == 90:
		if G.U.dl != null:
			G.U.close_dlg()
		co = Coop.I
		co.vs = true
		co._open("DUEL", "甲" if role == "host" else "乙")
	if co == null:
		return
	if wall > 20000:
		ok(false, "finished in time (step %d)" % step)
		_end()
		return
	var pv: Pvp = co.pv
	match step:
		0:
			if role == "host" and co.phase == "lobby" and co.count() == 2:
				pv.n = 1
				co.start()
			if co.choosing_sect:
				ok(Coop.pvp and pv.slots.size() == 2, "two heroes, no game-played ones (%d)" % pv.slots.size())
				ok(pv.team == (0 if role == "host" else 1), "sides: %d" % pv.team)
				co.pick_sect("武当" if role == "host" else "少林")
				step = 1
		1:
			if pv.t > 22.0:
				var mine := 0
				var theirs := 0
				for e in M.ALL:
					if e.get("uk", "") == "minion":
						if int(e.tm) == pv.team:
							mine += 1
						else:
							theirs += 1
				ok(mine >= 3 and theirs >= 3, "both sides' 弟子 are on the field (%d, %d)" % [mine, theirs])
				var foes := 0
				for e in M.EN:
					if e.get("uk", "") == "hero":
						foes += 1
				ok(foes == 1, "the other player can be struck (%d)" % foes)
				G.S.silver = 2000
				for i in ([2, 0] if role == "host" else [4]):
					ok(pv.buy(i), "bought %s" % str(Pvp.ITEMS[i].id))
				M.P.x = -1.2 if role == "host" else 1.2
				M.P.z = 5.5
				M.P.face = PI * 0.5 if role == "host" else -PI * 0.5
				if role == "host":
					G.S.hp = 9999.0
					G.S.mhp = 9999
				else:
					G.S.hp = 70.0
				mark = pv.t
				step = 2
		2:
			var other: int = -1
			for id in pv.slots:
				if id != co.my_id:
					other = id
			if role == "host":
				M.P.x = -1.2
				M.P.z = 5.5
				M.IN.atkHeld = true
				M.IN.atkP = true
				if int(pv.slots[co.my_id].k) >= 1:
					M.IN.atkHeld = false
					ok(true, "the blow that fells the other player is counted")
					ok(int(pv.slots[other].d) == 1 and pv.score()[0] == 1, "score %s" % str(pv.score()))
					ok(int(G.S.lv) >= 2 or int(G.S.xp) > 0, "and pays experience (lv %d)" % int(G.S.lv))
					mark = pv.t
					step = 3
			else:
				if not M.P.dead and pv.dead_t <= 0.0:
					M.P.x = 1.2
					M.P.z = 5.5
				if M.P.dead or pv.dead_t > 0.0:
					ok(true, "the other player's blows land and fell this hero")
					mark = pv.t
					step = 3
			if step == 2 and pv.t > mark + 40.0:
				ok(false, "the duel ends (hp %d)" % int(G.S.hp))
				_end()
		3:
			if role == "guest":
				var other2: int = -1
				for id in pv.slots:
					if id != co.my_id:
						other2 = id
				if not M.P.dead and pv.dead_t <= 0.0:
					ok(int(pv.slots[other2].k) == 1 and int(pv.slots[co.my_id].d) == 1, "both games count the same fall")
					ok(absf(M.P.x - pv.home(pv.team).x) < 3.0, "the hero is back at the spring")
					step = 4
			elif pv.t > mark + 10.0:
				# the host ends the match by breaking the far hall
				for sid in ["1o", "1i", "1b"]:
					var e = pv.structs[sid]
					e.iv = 0.0
					for i in 80:
						if e.dead:
							break
						M.hit_e(e, 9999, 0, 1, 0, false, {"exact": true})
				step = 4
		4:
			if pv.over:
				step = 50
				var seen_gear := {}
				for r in pv.table():
					seen_gear[r[6]] = r[8]
				var hg := ["i_hp1", "i_atk1"]
				ok(seen_gear == {true: hg if role == "host" else ["i_spd"], false: ["i_spd"] if role == "host" else hg}, "each sees what both have bought: %s" % str(seen_gear))
				var pic := OS.get_environment("SHOT")
				if pic != "":
					await get_tree().create_timer(6.0).timeout
					get_viewport().get_texture().get_image().save_png(pic + "2d_%s.png" % role)
				ok(pv.win_team == 0, "both games agree who won (%d)" % pv.win_team)
				ok(co.won == (role == "host"), "and whether this hero did")
				_end()

func _end() -> void:
	step = 99
	print("PVP DUO %s %s (%d failed)" % [role, "PASSED" if fails == 0 else "FAILED", fails])
	if role == "host":
		await get_tree().create_timer(1.5).timeout
	co.close()
	M.set_process(false)
	get_tree().quit(1 if fails else 0)

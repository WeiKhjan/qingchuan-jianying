extends Node
## 同道共战 foes and the houses on its three maps: none comes in inside a wall, and one
## behind a house walks round it to the hero. -- --map=kunlun plays that map alone,
## --straight shows foes as they were, with no way round.
var M: Node
var fails := 0
var straight := false

func ok(c: bool, m: String) -> void:
	print(("PASS " if c else "FAIL ") + m)
	if not c:
		fails += 1

func frames(n: int) -> void:
	for i in n:
		if G.U.dl != null:
			G.U.close_dlg()
		await get_tree().process_frame

func _ready() -> void:
	seed(5)
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--map="):
			only = a.substr(6)
		straight = straight or a == "--straight"
	M = load("res://main.tscn").instantiate()
	add_child(M)
	await frames(30)
	G.U._start(false)
	await frames(60)
	for id in Coop.MAPS:
		if only != "" and id != only:
			continue
		M.load_area(id)
		await frames(30)
		M.SPAWNS.clear()
		M.TRIG.clear()
		var bad := 0
		var far := 0
		for i in 1500:
			var c := Vector2(randf_range(-24, 24), randf_range(-24, 24))
			if M.ways.solid_at(c.x, c.y, 0.5) or c.length() > M.AR - 1.0:
				continue
			M.P.x = c.x
			M.P.z = c.y
			var at: Dictionary = Coop.I._foe_spot(c, randf() * TAU, 10.0)
			bad += int(M.ways.solid_at(at.x, at.z, 0.4))
			far += int(not M.ways.open_line(at.x, at.z, c.x, c.y))
		ok(bad == 0, "%s: %d foes came in inside something solid" % [id, bad])
		ok(far < 30, "%s: %d foes came in out of sight" % [id, far])
		var n := 0
		for c in M.COL.duplicate():
			if not c.get("b", false) or c.hw < 2.0 or c.hd < 1.0:
				continue
			# the open ground on its four sides; the boss on one, the hero on another it cannot see
			var at := [Vector2(c.x, c.z - c.hd - 1.2), Vector2(c.x + c.hw + 1.2, c.z), Vector2(c.x, c.z + c.hd + 1.2), Vector2(c.x - c.hw - 1.2, c.z)].filter(
				func(p): return p.length() < M.AR - 1.0 and not M.ways.solid_at(p.x, p.y, 0.6) and _open_to_all(id, p))
			for i in at.size() - 1:
				if not M.ways.open_line(at[i].x, at[i].y, at[i + 1].x, at[i + 1].y):
					n += 1
					await _reaches(id, c, at[i], at[i + 1])
		ok(n > 0, "%s: %d sides of houses tried" % [id, n])
	await A.drain()
	print("DONE fails=%d" % fails)
	get_tree().quit(1 if fails else 0)

## Can this place be walked to from where the heroes start? Some pockets behind the cliffs cannot.
func _open_to_all(id: String, p: Vector2) -> bool:
	var s: Array = D.AREAS[id].start
	M.ways._read()
	return not M.ways._grid.get_id_path(M.ways._near(s[0], s[1]), M.ways._near(p.x, p.y)).is_empty()

func _reaches(id: String, c: Dictionary, from: Vector2, stand: Vector2) -> void:
	M.P.x = stand.x
	M.P.z = stand.y
	var e: Dictionary = M.spawn_enemy("nie", from.x, from.y)
	var n := 0
	var got := false
	while n < 60 * 20 and not got:
		G.S.hp = G.S.mhp
		M.P.x = stand.x
		M.P.z = stand.y
		e.cd = 1.0                     # it walks; it does not fight
		if straight:
			e.wayT = 9.0
		await frames(1)
		n += 1
		got = Vector2(e.x - stand.x, e.z - stand.y).length() < 3.2 and M.in_view(e)
	ok(got, "%s: a boss behind the house at (%.0f, %.0f) reaches the hero (%.1f s)" % [id, c.x, c.z, n / 60.0])
	M.kill_enemy(e, true)
	await frames(2)

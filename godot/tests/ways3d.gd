extends Node3D
## 同道共战 foes and the houses on its three maps: none comes in inside a wall, one that is
## put there gets out, and one behind a house walks round it to the hero.
var checks := 0
var failures := 0
var main
var w: World

func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(why)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _ready() -> void:
	if OS.get_environment("QC_DISPOSABLE_TEST") != "1" or FileAccess.file_exists(Game.SAVE):
		push_error("Run with check_3d.sh in a fresh profile")
		get_tree().quit(1)
		return
	seed(5)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.ui.title_ov.hide()
	Game.at_title = false
	Game.state["mus"] = false
	main.hero.set_physics_process(false)
	var co: Coop = main.coop
	var only := ""                 # -- --map=kunlun: that map alone
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--map="):
			only = a.substr(6)
	for id in Coop.MAPS:
		if only != "" and id != only:
			continue
		main._enter(id, "", false)
		w = main.world
		w._spawns.clear()
		await frames(4)
		# wherever the heroes stand, a wave comes in on open ground
		var bad := 0
		var far := 0
		for i in 1500:
			var c := Vector3(randf_range(-26, 26), 0.05, randf_range(-26, 26))
			if w.ways.solid_at(c, 0.5):
				continue
			main.hero.global_position = c
			var at := co._foe_spot(c, randf() * TAU, 10.0)
			bad += int(w.ways.solid_at(at, 0.5) or not w.ways.inside(at))
			far += int(not w.ways.open_line(at, c))
		check(bad == 0, "%s: %d foes came in inside something solid" % [id, bad])
		check(far < 30, "%s: %d foes came in out of sight" % [id, far])
		print("%s: solid %d, out of sight %d" % [id, bad, far])
		# every house of the map: a boss inside it, and one behind it
		var houses := _houses()
		check(not houses.is_empty(), "%s has a house" % id)
		for h in houses:
			await _reaches(id, h[0], h[0] + h[1] * (h[2] + 5.0), "inside")
			await _reaches(id, h[0] - h[1] * (h[2] + 1.2), h[0] + h[1] * (h[2] + 5.0), "behind")
	await Sfx.finish_review()
	print("WAYS DONE: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)

## [middle, the way it faces, half its depth] of the large solid boxes
func _houses() -> Array:
	var r := []
	for cs in main.area.find_children("*", "CollisionShape3D", true, false):
		if cs.shape is BoxShape3D and cs.shape.size.x > 6.0 and cs.shape.size.z > 4.0 and cs.shape.size.y > 2.0:
			var f: Vector3 = cs.global_basis.z
			var half: float = cs.shape.size.z * 0.5
			var p: Vector3 = cs.global_position
			for d in [f, -f]:
				var front: Vector3 = p + d * (half + 5.0)
				if w.ways.inside(front) and not w.ways.solid_at(front, 0.5):
					r.append([Vector3(p.x, 0, p.z), d, half])
					break
	return r

func _reaches(id: String, from: Vector3, stand: Vector3, what: String) -> void:
	main.hero.global_position = Vector3(stand.x, 0.05, stand.z)
	var e := w.spawn_enemy("nie", main.hero.global_position + Vector3(1, 0, 0))
	e.global_position = Vector3(from.x, 0.05, from.z)      # past the care taken when it comes in
	var ok := false
	var n := 0
	while n < 60 * 20 and not ok:
		Game.state["hp"] = Game.state["mhp"]
		e.cd = 1.0                                          # it walks; it does not fight
		await frames(1)
		n += 1
		ok = World._d2(e.global_position, main.hero.global_position) < 3.2 and w._clear_sight(e)
	check(ok, "%s: a boss %s the house at %s never reached the hero (it is at %s)" % [id, what, str(from), str(e.global_position)])
	print("%s %s %s: %.1f s" % [id, what, str(from), n / 60.0])
	w.kill_enemy(e, true)
	e.queue_free()
	await frames(2)

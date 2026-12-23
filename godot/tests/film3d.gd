extends Node3D
## The bosses' entrances: every one plays through, puts everything back, can be skipped,
## is short the second time, and can be turned off.
var fails := 0
func ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	fails += 0 if c else 1

func press(F: Node) -> void:
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.keycode = KEY_SPACE
	F._input(ev)

func _ready() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.ui.title_ov.hide()
	Game.at_title = false
	await main.go("mountain", "")
	var W = Game.world
	W._spawns.clear()
	var hero: Actor = main.hero
	var table := BossIntro.table()
	var fight := func(k: String) -> Node:
		BossIntro._met.erase(k)
		Game.set_flag("met_" + k, 0)
		W.start_fight({"ks": [k, "bandit"], "x": 0.0, "z": -18.0})
		return W.film
	var kinds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/enemies.json"))
	for k in kinds:
		if kinds[k].get("boss", false):
			ok(table.has(k), "%s has an entrance" % k)
	var en: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/en.json"))
	var bad := []
	for k in table:
		var d: Dictionary = table[k]
		if not en.has(d["line"]):
			bad.append(k + " line")
		if float(d["cams"][0]["t"]) != 0.0 or float(d["sec"]) > 11.0:
			bad.append(k + " cams")
		var F = fight.call(k)
		if F == null:
			bad.append(k + " did not play")
			continue
		var boss: Enemy = F.e
		var home := boss.global_position
		F.set_process(false)
		var shut: bool = not hero.visible and not main.ui.visible and W.frozen()
		for i in 108:
			if is_instance_valid(F) and W.film == F:
				F.tick(0.1)
		if not shut:
			bad.append(k + " left the hero or the panels on screen")
		if W.film != null or not hero.visible or not main.ui.visible or W.frozen():
			bad.append(k + " did not end")
		if boss.body.position.length() > 0.01 or not boss.body.visible or boss.global_position.distance_to(home) > 1.4:
			bad.append("%s is not where it began: %s %s %s" % [k, boss.body.position, boss.body.visible, boss.global_position - home])
		if W.enemies.any(func(e): return not e.visible):
			bad.append(k + " left somebody hidden")
		W.kill_quiet("!none")
		W.fight = {}
		await get_tree().process_frame
	ok(bad.is_empty(), "all %d play through and put everything back %s" % [table.size(), bad])

	var F2 = fight.call("he")
	F2.set_process(false)
	F2.tick(0.1)
	press(F2)
	F2.t = 1.0
	press(F2)
	ok(W.film == F2 and F2.ending < 0.0, "one press does not end it")
	press(F2)
	ok(F2.ending >= 0.0, "a second press does")
	for i in 10:
		if W.film == F2:
			F2.tick(0.1)
	ok(W.film == null and hero.visible, "and the fight begins")
	W.kill_quiet("!none")
	W.fight = {}
	await get_tree().process_frame
	W.start_fight({"ks": ["he"], "x": 0.0, "z": -18.0})
	ok(W.film != null and W.film.sec - W.film.t < 4.0, "the second time only the end of it is shown")
	W.film.set_process(false)
	for i in 50:
		if W.film:
			W.film.tick(0.1)
	W.kill_quiet("!none")
	W.fight = {}
	await get_tree().process_frame
	# the last boss has a rendered film, with the live scene behind it if it cannot be shown
	var V = fight.call("wuxiang")
	V.set_process(false)
	if BossIntro.film_of("wuxiang").is_empty():
		print("NOTE the film of the last boss is not in the project yet")
	else:
		ok(V.video != null and V.d["sec"] == 10.0 and V._ev.is_empty(), "the last boss has a film of his own")
		V._give_up()
	ok(V.video == null and not V._ev.is_empty() and V.t == 0.0, "where it cannot be shown the live scene plays")
	for i in 108:
		if W.film:
			W.film.tick(0.1)
	ok(W.film == null and hero.visible and not get_viewport().disable_3d, "and the fight begins after either")
	W.kill_quiet("!none")
	W.fight = {}
	await get_tree().process_frame
	Game.state["bossin"] = 2
	W.start_fight({"ks": ["zhao"], "x": 0.0, "z": -18.0})
	ok(W.film == null and main.ui.visible, "none when turned off")
	print("FILM3D DONE fails=%d" % fails)
	get_tree().quit(1 if fails else 0)

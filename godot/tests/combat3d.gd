extends Node
## Combat smoke test: every weapon's combo, every martial art, and foes of
## every weapon attacking, run fast with no player input. Look for SCRIPT ERROR.
##   godot --headless --path . res://tests/combat3d.tscn

const WEPS := {"sword": "w0", "blade": "w3", "glaive": "w6", "spear": "w8", "staff": "w10", "twin": "w12", "talon": "w15"}
const FOES := ["kldi", "puppet", "gu", "liu", "jianpo", "nie", "yang", "tangqi", "ge"]

func _ready() -> void:
	seed(7351)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred(main)

func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func _run(main: Node) -> void:
	await _wait(1.0)
	var hero = main.hero
	var world = main.world
	# Keep this stress test in one arena. A charge or knockback can reach
	# a gate, unload the World and invalidate every remaining test step.
	world._gates.clear()
	world._trigs.clear()
	Game.state["bhp"] = 10000
	Game.recalc()
	Game.heal_full()
	main.ui.title_ov.visible = false
	Engine.time_scale = 3.0
	world.start_fight({"ks": ["bandit"], "at": 1})
	for k in FOES:
		var e = world.spawn_enemy(k, hero.global_position + Vector3(randf_range(-4, 4), 0, randf_range(2, 5)), {})
		e.cd = 0.0
	for w in WEPS:
		Game.state["inv"].append(WEPS[w])
		Game.equip(WEPS[w])
		hero.rebuild()
		for i in 14:
			Game.state["hp"] = Game.state["mhp"]
			hero.press_attack()
			await _wait(0.2)
		print("combo ok: ", w, " clip=", hero.cur_anim)
	var arts: Array = hero.CAST.keys()
	for i in range(0, arts.size(), 4):
		Game.state["sk"] = arts.slice(i, i + 4)
		Game.state["known"] = arts.duplicate()
		for j in Game.state["sk"].size():
			Game.state["qi"] = 9999.0
			Game.state["hp"] = Game.state["mhp"]
			hero.cds.clear()
			hero.press_skill(j)
			await _wait(1.6)
			print("art ok: ", Game.state["sk"][j], " clip=", hero.cur_anim)
		if world.enemies.size() < 3:
			for k in FOES:
				world.spawn_enemy(k, hero.global_position + Vector3(randf_range(-4, 4), 0, randf_range(2, 5)), {}).cd = 0.0
	var seen := {}
	for e in world.enemies:
		seen[e.kind] = e.cur_anim
	print("foes: ", seen)
	Game.state["hp"] = Game.state["mhp"]
	hero.use_salve()
	await _wait(0.3)
	print("salve clip=", hero.cur_anim)
	if main.world != world or hero.dead or main.ui.blocking():
		push_error("Crowd stress run interrupted")
		get_tree().quit(1)
		return
	await Sfx.finish_review()
	print("SMOKE DONE")
	get_tree().quit()

extends Node
## The practice post in 青川镇 takes every art and every weapon as a foe does.
## Run like arts_t.gd: -- --quality=0 --run=res://tests/dummy_t.gd
var fails := 0
var m; var W; var hero; var st
func ok(c: bool, s: String) -> void:
	print(("PASS " if c else "FAIL ") + s)
	if not c: fails += 1
func wait(sec: float) -> void:
	var el := 0.0
	while el < sec:
		await get_tree().physics_frame
		el += get_physics_process_delta_time()

func _ready() -> void:
	Arts.any_weapon = true      # the arts themselves are on trial here
	if OS.get_environment("QC_DISPOSABLE_TEST") != "1" or get_parent().had_save:
		push_error("Run in a fresh profile")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.5).timeout
	m = get_parent(); W = m.world; hero = m.hero; st = Game.state
	m.ui.close_dialogue()
	st["f"]["intro"] = 1
	st["bhp"] = 3000; Game.recalc(); Game.heal_full()
	m.ui.lessons_on = false
	var post: Enemy = W.area.get_node_or_null("TrainingDummy")
	ok(post != null and post in W.foes() and post in W.targets() and not post in W.enemies, "the post is a target, but nobody's enemy")
	ok(W.alive() == 0, "and does not count as a foe about")
	for k in Game.skills:
		if Game.weapon_classes.has(k):
			continue
		await ready_up(post, 2.2)
		if not Game.has(k): st["known"].append(k)
		st["sk"] = [k]
		var moved := post.global_position
		hero._use_skill(0, 1.0)
		var least: int = post.hp
		var el := 0.0
		while el < 2.6 and not (least < post.max_hp and el > 0.6):
			await get_tree().physics_frame
			el += get_physics_process_delta_time()
			least = mini(least, post.hp)
		if least < post.max_hp:
			ok(true, "%s hurts it (%d)" % [k, post.max_hp - least])
		else:
			ok(k in HELP, "%s does not hurt it" % k)
		if post.global_position != moved: ok(false, "%s moved the post" % k)
	for w in ["w0", "w17"]:
		await ready_up(post, 2.2)
		if not w in st["inv"]: st["inv"].append(w)
		Game.equip(w)
		post._nums.clear()
		var qi0 := float(st["qi"])
		st["qi"] = 10.0
		hero._press_atk()
		await wait(0.7)
		ok(post.hp < post.max_hp and post.bar_fg.visible and not post._nums.is_empty(), "%s: a blow shows its number and the post's health" % w)
		ok(float(st["qi"]) >= 13.0, "and gives back 内力 as any blow does")
	# enough of them, and it mends
	await ready_up(post, 2.2)
	W.hit(post, 1e6, 5.0, Vector3.FORWARD, true, {"sk": "arc"})
	ok(not post.dead and post.hp == post.max_hp and is_instance_valid(post), "it never stays down")
	post.poison(post.max_hp * 9.0, 2.0)
	await wait(0.8)
	ok(not post.dead and post.hp > 0, "nor from poison")
	await wait(5.5)
	ok(post.hp == post.max_hp and not post.bar_fg.visible and W.eng.is_empty(), "left alone it mends, and no fight was opened")
	await Sfx.finish_review()
	print("DONE fails=%d" % fails)
	get_tree().quit(1 if fails else 0)

## arts that heal, shield or move the hero and wound nobody by themselves
const HELP := ["dash", "gui", "chun", "lian", "bell"]
func ready_up(post, d: float) -> void:
	hero.cds.clear(); hero.cast = {}; hero.st2 = {}; hero.emp = {}; hero.charge = {}; hero.atk = -1; hero.dashing = {}; hero.exe = {}
	hero._end_orbs(true)
	st["qi"] = 999; st["mqi"] = 999; st["hp"] = st["mhp"]
	post.fx.clear(); post._fx_refresh(); post._fresh()
	await wait(0.35)
	hero.cast = {}; hero.dashing = {}
	post.fx.clear(); post._fresh()
	hero.global_position = post.global_position + Vector3(0, 0, -d)
	hero.facing = 0.0
	await wait(0.1)

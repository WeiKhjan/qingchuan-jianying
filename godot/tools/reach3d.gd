extends Node
## At the moment of contact the configured arc is measured from the hero's
## current position. Test this independently from the animation and the lunge.
const WEAPONS := ["w0", "w3", "w6", "w8", "w10", "w12", "w15", "w16"]
var checks := 0
var failed := 0

func strike(hero: Actor, post: TrainingDummy, distance: float, should_hit: bool, label: String) -> void:
	post.global_position = hero.global_position + hero.fwd() * distance
	post.hp = post.max_hp
	var previous: int = Game.world.combo
	hero._melee(hero._combo()[0])
	checks += 1
	if (post.hp < post.max_hp) != should_hit or Game.world.combo != previous + int(should_hit):
		failed += 1
		push_error("%s / %s at %.2f m" % [Game.state.eq.wep, label, distance])

func _ready() -> void:
	if OS.get_environment("QC_DISPOSABLE_TEST") != "1" or FileAccess.file_exists(Game.SAVE):
		push_error("Run in a fresh profile with check_3d.sh")
		get_tree().quit(1)
		return
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.ui.title_ov.visible = false
	var hero = main.hero
	hero.set_physics_process(false)
	# Keep the fixture above the town, away from all existing posts and props.
	hero.global_position = Vector3(0, 25, 0)
	hero.facing = PI
	var post := TrainingDummy.new()
	main.world.add_child(post)
	var mid: Vector3 = hero.global_position + Vector3(0, 1.5, -1.2)
	for side in [-1.0, 1.0]:
		Kit.solid(main.world, mid + Vector3.RIGHT * side * 1.5, Vector3(1.5, 3, 0.25))
	await get_tree().physics_frame
	await get_tree().physics_frame
	for id in WEAPONS:
		Game.state.eq.wep = id
		var reach: float = hero._combo()[0].r + post.hit_radius
		strike(hero, post, reach + 0.05, false, "beyond reach")
		strike(hero, post, reach - 0.05, true, "inside reach through the doorway")
		strike(hero, post, 2.0, true, "target moved closer")
	Kit.solid(main.world, mid, Vector3(0.32, 3, 0.32))
	await get_tree().physics_frame
	await get_tree().physics_frame
	for id in WEAPONS:
		Game.state.eq.wep = id
		strike(hero, post, 2.0, false, "center pillar")
	if failed > 0:
		await Sfx.finish_review()
		get_tree().quit(1)
		return
	# Simulate a desktop close with both the area music and hit sounds active.
	# The runner rejects any playback objects left behind at process exit.
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	if Sfx._draining:
		print("REACH DONE: %d checks, %d failures" % [checks, failed])

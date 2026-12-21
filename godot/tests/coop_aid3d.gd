extends Node3D
## 同道共战: 回春手, 归元诀, 金莲护法 and 金钟罩 reach the allies standing near the caster.
var checks := 0
var failures := 0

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
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.ui.title_ov.hide()
	Game.at_title = false
	main._enter("valley", "town", false)
	await frames(5)
	var h = main.hero
	h.set_physics_process(false)
	var st: Dictionary = Game.state
	var mhp := float(st["mhp"])
	var co := Coop.new()
	add_child(co)
	co.peers[7] = {"name": "阿青", "look": {}, "lv": 1}
	var at: Vector3 = h.global_position

	# 回春手 from a friend close by heals; one far off does not.
	st["hp"] = mhp * 0.3
	co._rx_aid(7, {"k": "chun", "L": 1, "pw": 1.0, "x": at.x + 3.0, "z": at.z})
	check(absf(float(st["hp"]) - (mhp * 0.3 + round(mhp * 0.25))) < 1.0, "回春手 heals an ally near by: %s" % st["hp"])
	var hp1 := float(st["hp"])
	co._rx_aid(7, {"k": "chun", "L": 1, "pw": 1.0, "x": at.x + Coop.AID_R + 2.0, "z": at.z})
	check(float(st["hp"]) == hp1, "回春手 does not reach an ally far off")
	# Healing past full becomes 护体真气 for the ally as well.
	st["hp"] = mhp
	h.ward = 0.0
	co._rx_aid(7, {"k": "chun", "L": 5, "pw": 1.0, "x": at.x, "z": at.z})
	check(h.ward > 0.0, "an ally at full health gets 护体真气")

	# 归元诀 gives an ally its heal over time.
	h.regen = {}
	co._rx_aid(7, {"k": "gui", "L": 1, "pw": 1.0, "x": at.x, "z": at.z + 2.0})
	check(not h.regen.is_empty() and absf(float(h.regen["per"]) * 3.0 - mhp * 0.3) < 1.0, "归元诀 reaches an ally")

	# 金莲护法 lends an ally its strength and guard.
	h.buf = {}
	Game.hero_buff = 0.0
	co._rx_aid(7, {"k": "lian", "L": 10, "pw": 1.0, "x": at.x, "z": at.z})
	check(not h.buf.is_empty() and float(h.buf["atk"]) == 0.4 and Game.hero_buff == 0.4, "金莲护法 strengthens an ally")
	co._rx_aid(7, {"k": "lian", "L": 1, "pw": 1.0, "x": at.x, "z": at.z})
	check(float(h.buf["atk"]) == 0.4, "a weaker 金莲护法 does not replace a stronger one")

	# 金钟罩 wraps an ally in 真气.
	h.ward = 0.0
	h.ward_t = 0.0
	co._rx_aid(7, {"k": "bell", "L": 5, "pw": 1.0, "x": at.x, "z": at.z})
	check(absf(h.ward - round(mhp * 0.3)) < 1.0 and h.ward_t >= 6.0, "金钟罩 guards an ally")

	# Arts that are not for others do nothing.
	st["hp"] = mhp * 0.5
	co._rx_aid(7, {"k": "arc", "L": 1, "pw": 1.0, "x": at.x, "z": at.z})
	check(float(st["hp"]) == mhp * 0.5, "an attack art gives nothing")

	# A fallen hero cannot be helped this way.
	h.dead = true
	co._rx_aid(7, {"k": "chun", "L": 1, "pw": 1.0, "x": at.x, "z": at.z})
	check(float(st["hp"]) == mhp * 0.5, "a fallen ally is not healed")
	h.dead = false

	# Casting sends the art to the room only while a co-op game is on.
	check(co.phase != "play", "not in play")
	co.aid("chun", 1, 1.0, at, Color.WHITE)
	print("COOP AID DONE: %d checks, %d failures" % [checks, failures])
	co.queue_free()
	await Sfx.finish_review()
	get_tree().quit(0 if failures == 0 else 1)

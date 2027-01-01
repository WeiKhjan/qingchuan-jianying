extends Node
## Arts that charge, hold, take a second press or keep time; 借势, 梅花印, rest
## given back by a kill, and the lesson card for a newly learned art.
var M: Node
var fails := 0
var out := ""

func ok(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL " + m)

func secs(t: float) -> void:
	await get_tree().create_timer(t).timeout

## wait in game time
func gt(t: float) -> void:
	var t0: float = M.now
	var n := 0
	while M.now - t0 < t and n < 2000:
		n += 1
		await get_tree().process_frame

func idle() -> void:
	var n := 0
	while M.busy() and n < 2000:
		n += 1
		await get_tree().process_frame

func foe(d := 2.2, k := "bandit") -> Dictionary:
	var e: Dictionary = M.spawn_enemy(k, M.P.x + sin(M.P.face) * d, M.P.z + cos(M.P.face) * d)
	e.mhp = 99999
	e.hp = 99999
	e.stun = 30.0
	e.hpshow = true
	return e

func clear() -> void:
	for e in M.EN.duplicate():
		if not e.dead:
			M.kill_enemy(e, true)
	M.fight = null
	M.P.cd = {}
	M.P.cast = null
	M.P.st2 = null
	M.P.charge = null
	M.P.emp = null
	M.P.multi = null
	M.P.dash = null
	M.P.atk = -1
	M.IN.skHeld = {}
	G.S.qi = 999.0
	G.S.hp = G.S.mhp
	M.P.x = 0.0
	M.P.z = 0.0
	M.P.face = 0.0
	await gt(0.3)

func use(i: int) -> void:
	M.use_skill(i)

func _ready() -> void:
	preload("res://scripts/arts.gd").any_weapon = true      # the arts themselves are on trial here
	if FileAccess.file_exists(G.SAVE_PATH) or FileAccess.file_exists(G.Store.BACKUP):
		push_error("Use an empty user data directory for the arts tour")
		get_tree().quit(1)
		return
	var a := OS.get_cmdline_user_args()
	if a.size():
		out = a[0]
	M = load("res://main.tscn").instantiate()
	add_child(M)
	await secs(0.6)
	G.U._start(false)
	await secs(1.0)
	G.U.close_dlg()
	M.load_area("bamboo")
	await secs(0.8)
	G.S.mqi = 999
	G.S.mhp = 5000
	G.S.known = D.SK.keys()
	var Ar = M.Arts
	var miss := []
	for k in D.SK:
		if Ar.role(k) == "" or Ar.lesson(k).size() < 2:
			miss.append(k)
	ok(miss.is_empty(), "every art has a role and a lesson " + str(miss))
	# 借势
	G.S.sk = ["arc", "dash", "lie", "xuan"]
	G.U.build_skills()
	await clear()
	var e := foe()
	use(0)
	ok(M.P.emp != null and M.P.emp.sect == "江湖", "an art leaves 借势 behind")
	await idle()
	ok(Ar.emp_now(M).size() == 2, "借势 shows while it waits")
	M.press_atk()
	await gt(0.7)
	ok(M.P.emp == null, "the next blow spends it")
	# 二段: dash back
	await clear()
	use(1)
	await gt(0.5)
	var far: float = M.hyp(M.P.x, M.P.z)
	ok(far > 2.0 and Ar.btn(M, "dash").g == "回", "dash waits for a second press (%.1f)" % far)
	use(1)
	await gt(0.6)
	ok(M.hyp(M.P.x, M.P.z) < 1.2, "second press dashes back (%.2f)" % M.hyp(M.P.x, M.P.z))
	# 蓄力
	await clear()
	e = foe(2.0)
	M.IN.skHeld[2] = true
	use(2)
	ok(M.P.charge != null, "holding a charge art gathers it")
	await gt(0.6)
	ok(float(Ar.btn(M, "lie").ring) > 0.3, "the ring fills")
	if out != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "/moves_charge.png")
	await gt(0.7)
	M.IN.skHeld = {}
	await gt(0.12)
	ok(M.P.charge == null and M.P.cast != null and float(M.P.cast.pw) > 1.5, "release casts it stronger")
	await idle()
	M.P.cd = {}
	use(2)
	ok(M.P.charge == null and M.P.cast != null and float(M.P.cast.pw) <= 1.0, "a tap casts at once")
	await idle()
	# 按住
	await clear()
	use(3)
	var d0: float = M.P.cast.d
	M.IN.skHeld[3] = true
	await gt(d0 + 0.5)
	ok(M.P.cast != null and M.P.cast.k == "xuan", "holding keeps 旋风腿 going")
	M.IN.skHeld = {}
	await idle()
	# 雪岭寒锋 three sweeps
	G.S.sk = ["hanfeng", "binghe", "fly", "qingying"]
	G.U.build_skills()
	await clear()
	var n := 0
	for i in 3:
		use(0)
		if M.P.cast != null:
			n += 1
		await idle()
		await gt(0.6)
	ok(n == 3 and float(M.P.cd.get("hanfeng", 0)) > 2.0, "寒锋 sweeps three times then rests (%d)" % n)
	# 梅花印. Aim down the bamboo road. The volley knocks the foe
	# about two metres beyond its spawn, behind a tree on the south lane.
	await clear()
	M.P.z = -1.0
	M.P.face = atan2(16.0, -6.0)
	e = foe(3.0)
	use(2)
	await idle()
	await gt(0.8)
	ok(int(e.get("mark", 0)) > 0, "梅花飞针 leaves a mark")
	if out != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "/moves_mark.png")
	ok(M.in_view(e), "marked foe stays in the open after knockback")
	var hp0: float = e.hp
	use(3)
	await idle()
	await gt(0.3)
	ok(int(e.get("mark", 0)) == 0 and e.hp < hp0, "青萍掠影 bursts the marks")
	# a kill gives rest back
	G.S.sk = ["arc", "bell", "jili", "duwu"]
	G.U.build_skills()
	await clear()
	e = foe(2.0)
	e.hp = 1
	use(0)
	await idle()
	await gt(0.3)
	var left: float = float(M.P.cd.get("arc", 0.0))
	ok(left < G.sk_cd("arc") * 0.72 - 0.4, "a kill gives rest back (%.1f of %.1f)" % [left, G.sk_cd("arc")])
	# 金钟罩 burst
	await clear()
	e = foe(2.0)
	use(1)
	await idle()
	ok(Ar.btn(M, "bell").g == "震", "金钟 waits for a second press")
	if out != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "/moves_s2.png")
	hp0 = e.hp
	use(1)
	await gt(0.4)
	ok(e.hp < hp0 and M.P.shield <= 0, "second press bursts the bell")
	# 铁蒺藜 detonate
	await clear()
	e = foe(3.0)
	use(2)
	await idle()
	await gt(0.2)
	ok(M.P.st2 != null and M.P.st2.k == "jili", "caltrops wait")
	hp0 = e.hp
	use(2)
	await gt(0.3)
	ok(e.hp < hp0 and M.P.st2 == null, "second press sets them off")
	# 毒雾 detonate
	await clear()
	e = foe(3.2)
	use(3)
	await idle()
	await gt(0.7)
	hp0 = e.hp
	use(3)
	await gt(0.3)
	ok(e.hp < hp0 - 10 and M.CLOUDS.filter(func(c): return c.t > 0).is_empty(), "second press bursts the mist")
	# every art, every way of pressing, without an error
	for k in D.SK:
		G.S.sk = [k]
		G.U.build_skills()
		await clear()
		e = foe(2.4)
		e.stun = 0.0
		if k in Ar.CHARGE or Ar.HOLD.has(k):
			M.IN.skHeld[0] = true
		use(0)
		await gt(0.5)
		if k in Ar.BEAT:
			use(0)
		if k in Ar.TAPS:
			M.press_atk()
		await gt(0.9)
		M.IN.skHeld = {}
		if k in Ar.STAGE2:
			use(0)
		await idle()
		await gt(0.3)
		M.press_atk()
		await gt(0.5)
	# the lesson card
	await clear()
	G.S.known.erase("zhi")
	G.S.sk = ["arc"]
	G.U.lessons.clear()
	G.U.lessons_on = true
	G.learn("zhi")
	ok(G.U.lessons.has("zhi"), "learning queues a lesson")
	await secs(0.8)
	ok(G.U.state == "lesson", "the lesson card opens")
	if out != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "/moves_lesson.png")
	G.U.close_lesson()
	ok(G.U.state == "play", "and closes")
	G.U.lessons_on = false
	G.U.menu_tab = "s"
	G.U.open_menu()
	await secs(0.5)
	if out != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "/moves_menu.png")
	await A.drain()
	print("DONE fails=" + str(fails))
	get_tree().quit()

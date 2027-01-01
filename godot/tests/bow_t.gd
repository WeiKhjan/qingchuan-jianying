extends Node
## 神箭山庄 and the bow: arrows reach far, the fourth runs through a line, each art
## does what it says, the master teaches at his prices, and a run has a little weight.
## Run like arts_t.gd: -- --quality=0 --run=res://tests/bow_t.gd
var fails := 0
var m; var W; var hero; var st
var home: Vector3
var face0 := 0.0
const HP := 99999
var wrist_depth := INF
var nock_gap := 0.0
var drawn_frames := 0

## Read the final pose while the modifier is applied. The shoulder line turns
## with the archer, so check both the shooting direction and the chest plane.
func sample_draw(sk: Skeleton3D, bow: MeshInstance3D) -> void:
	var left := sk.get_bone_global_pose(sk.find_bone("upperarm_l")).origin
	var right := sk.get_bone_global_pose(sk.find_bone("upperarm_r")).origin
	var hand := sk.get_bone_global_pose(sk.find_bone("hand_r"))
	var wrist := hand.origin - left.lerp(right, 0.5)
	var front := (left - right).cross(Vector3.UP).normalized()
	wrist_depth = minf(wrist_depth, minf(wrist.z, wrist.dot(front)))
	var arrow := bow.get_node("Arrow") as MeshInstance3D
	if arrow.visible:
		var grip := sk.get_bone_global_pose(sk.find_bone("hand_l")) * bow.transform
		var palm := hand * Looks.WeaponPose.PALM_R
		nock_gap = maxf(nock_gap, palm.distance_to(grip * arrow.position))
		drawn_frames += 1

func ok(c: bool, s: String) -> void:
	print(("PASS " if c else "FAIL ") + s)
	if not c: fails += 1
func wait(sec: float) -> void:
	var el := 0.0
	while el < sec:
		await get_tree().physics_frame
		el += get_physics_process_delta_time()
## A foe `ahead` metres along the hero's line and `side` metres off it, standing still.
func foe(ahead: float, side := 0.0) -> Enemy:
	var f: Vector3 = hero.fwd()
	var e: Enemy = W.spawn_enemy("bandit", hero.global_position + f * ahead + Vector3(f.z, 0, -f.x) * side)
	e.max_hp = HP; e.hp = HP
	e.stun = 30.0
	return e
func lost(e: Enemy) -> int:
	return HP - int(e.hp) if is_instance_valid(e) else -1
func clear() -> void:
	for e in W.enemies.duplicate():
		if is_instance_valid(e): e.queue_free()
	W.enemies.clear()
	hero.cds.clear(); hero.cast = {}; hero.st2 = {}; hero.emp = {}; hero.charge = {}
	hero.atk = -1; hero.aq = false; hero.last_i = -1
	st["qi"] = 999; st["hp"] = st["mhp"]
	await wait(0.5)
	hero.global_position = home
	hero.facing = face0
	await wait(0.1)
## Keep the attack button going until the combo has loosed its `n`th shot (1-based) and that shot is over.
func shoot(n: int) -> void:
	hero.last_i = -1
	hero._press_atk()
	var el := 0.0
	while el < 4.0:
		await get_tree().physics_frame
		el += get_physics_process_delta_time()
		if hero.atk < 0:
			break
		if hero.atk < n - 1:
			hero.aq = true
	await wait(0.6)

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
	m.ui.lessons_on = false
	var I := GearStrip.Icons

	# ---- what the sect is
	var sec := "神箭山庄"
	ok(Game.sects["arts"][sec] == ["lianzhu", "chuanyun"] and Pvp.KIT[sec] == ["lianzhu", "chuanyun", "jianyu"], "two arts in the story, a third in a match")
	ok(Game.skills["jianyu"].get("pv", false) and Arts.sect("jianyu") == sec, "箭雨 belongs to the sect and is taught only in a match")
	ok(sec in Coop.sects() and Looks.SECT_LOOK.has(sec) and Brawl.AO.has(sec) and Arts.EMP.has(sec) and Pvp.ROLE[sec] == "远射", "it can be chosen, dressed, and has its 奥义 and 借势")
	ok(["w_bow", "lianzhu", "chuanyun", "jianyu"].all(func(k): return I.CELLS.has(k)) and I.weapon("bow") == "w_bow", "the bow and its arts have pictures")
	for k in ["lianzhu", "chuanyun", "jianyu"]:
		ok(SkillFx.LOOK.has(k) and Game.SKCOL.has(k) and Arts.ROLE.has(k) and Arts.HOW.has(k) and hero.CAST.has(k), "%s is fully described" % k)

	# ---- the master in town: three prices, a bow with the first lesson, his own with the second
	st["al"] = 0; st["silver"] = 100
	var n: Dictionary = Story.node("yue")
	ok(n["o"].size() == 2 and str(n["o"][0]["t"]) == "付80两", "an ordinary traveller pays 80")
	st["al"] = -30
	ok(Story.node("yue")["o"].size() == 1, "a villain without 160 is turned away")
	st["silver"] = 200
	ok(str(Story.node("yue")["o"][0]["t"]) == "付160两", "and with it pays double")
	st["al"] = 30; st["silver"] = 0
	n = Story.node("yue")
	ok(str(n["o"][0]["t"]) == "请庄主指点", "a known hero is taught for nothing")
	Story.run(n["o"][0]["a"])
	Story.node(str(n["o"][0]["go"]))
	ok(Game.has("lianzhu") and "w17" in st["inv"] and Game.wc_cur() == "sword", "the lesson gives 连珠箭 and a bow, not yet in hand")
	ok(Story.node("yue")["o"].is_empty(), "nothing more until level six")
	st["lv"] = 6
	n = Story.node("yue")
	ok(n["o"].size() == 1, "at level six he has more to teach")
	Story.run(n["o"][0]["a"])
	ok(Game.has("chuanyun") and "w19" in st["inv"], "穿云箭 and his own bow")
	ok("w18" in Story.SHOPS["shopHu"][1] and int(Game.gear["w18"].get("price", 0)) > 0, "the smith sells a bow")
	var goods := 0
	for shop in Story.SHELVES:
		var on_shelf := []
		for i in Story.SHELVES[shop].size():
			on_shelf.append_array(Story.SHELVES[shop][i][1])
			ok(Story.node("%s:%d" % [shop, i])["o"].size() <= 8, "%s shelf %d fits the screen" % [shop, i])
		on_shelf.sort()
		var listed: Array = Story.SHOPS[shop][1].duplicate()
		listed.sort()
		ok(on_shelf == listed and listed.all(func(id): return int(Game.gear[id].get("price", 0)) > 0), "%s: all its goods are on a shelf, with a price" % shop)
		goods += listed.size()
	ok(goods >= 30, "the two shops have plenty to choose from (%d)" % goods)
	st["silver"] = 1000
	var got := Story.node("buy_w20")
	ok("w20" in st["inv"] and str(got["o"][0]["go"]) == "shopHu:0", "a sword is bought, and the way back is to the same shelf")
	ok(not Story.node("shopHu:0")["o"].any(func(o): return str(o["go"]) == "buy_w20"), "and it is gone from there")
	st["inv"].erase("w20")
	for id in Game.gear:
		var look: Dictionary = Game.gear[id].get("look", {})
		if Game.gear[id].get("s") == "head":
			var worn := Looks.body({"robe": 0x334455, "hair": 0x111111, "hat": look.get("hat"), "hatC": look.get("hatC")})
			var sk: Skeleton3D = worn.find_child("Skeleton3D", true, false)
			ok(look.get("hat") == "straw" or sk.has_node("Headwear"), "%s can be seen on the head" % Game.gear[id]["n"])
			worn.free()
	for who in Game.world.area.npcs if Game.world and Game.world.area.area_id == "town" else []:
		var post = Game.world.area.get_node_or_null("TrainingDummy")
		ok(post != null and who.global_position.distance_to(post.global_position) > 5.5, "nobody stands within reach of the post (%s)" % who.display_name)

	# ---- the origin
	st["known"].erase("lianzhu"); st["known"].erase("chuanyun"); st["sk"].clear()
	st["inv"].erase("w17"); st["inv"].erase("w19")
	Story.run([["origin", sec], ["origin_take"]])
	await wait(0.3)
	ok(Game.has("lianzhu") and st["eq"]["wep"] == "w17" and Game.wc_cur() == "bow", "an archer by birth starts with the bow in hand and 连珠箭")
	var sk: Skeleton3D = hero.skel
	var bowm := sk.get_node_or_null("WepL/Weapon") as MeshInstance3D
	ok(bowm != null and bowm.get_child_count() == 3 and sk.get_node_or_null("WepR") == null and hero._bowp != null, "the bow is in the left hand, strung, with nothing in the right")
	var sample := sample_draw.bind(sk, bowm)
	hero._bowp.modification_processed.connect(sample)

	st["lv"] = 10; st["bhp"] = 3000; Game.recalc(); Game.heal_full()
	st["mqi"] = 999; st["qi"] = 999
	# stand where there is open ground ahead
	home = hero.global_position
	var best := 0.0
	for i in 32:
		var an := i * TAU / 32.0
		var room: float = W.clear_distance(home, Vector3(sin(an), 0, cos(an)), 24.0)
		if room > best:
			best = room
			face0 = an
	ok(best > 20.0, "(open ground to shoot over: %.1f)" % best)
	var A := float(Game.attack())

	# ---- one arrow goes a long way, to the foe ahead and no other
	await clear()
	var far := foe(11.0)
	var beside := foe(1.0, 9.0)
	var behind := foe(-9.0)
	await wait(0.1)
	hero._press_atk()
	await wait(0.12)
	ok(hero._bowp._aim > 0.5 and bowm.get_child(2).visible, "the bow comes up and an arrow is on the string")
	await wait(0.1)
	ok(lost(far) == 0 and W._projs.size() == 1 and not bowm.get_child(2).visible, "the arrow is in the air before anything is hurt")
	await wait(0.8)
	ok(lost(far) > A * 0.5 and lost(far) < A * 2.4, "it reaches a foe eleven metres off (%d of %d)" % [lost(far), int(A)])
	ok(lost(beside) == 0 and lost(behind) == 0, "and hurts nobody else")

	# ---- the archer turns to the mark nearest the line; out of bowshot nothing is hit
	await clear()
	var off := foe(8.0, 3.0)
	var out := foe(21.0)
	await wait(0.1)
	hero._press_atk()
	await wait(1.0)
	ok(lost(off) > 0, "a foe a little off the line is still the mark")
	ok(lost(out) == 0, "one beyond bowshot is not")

	# ---- with the stick at rest anyone about will do, behind him too; a walker is led
	await clear()
	var aft := foe(-7.0, 2.0)
	await wait(0.2)
	ok(hero.mark == aft, "a lone foe behind him is his mark before he shoots")
	hero._press_atk()
	await wait(0.9)
	ok(lost(aft) > 0, "and he turns round to shoot it (%d)" % lost(aft))
	await clear()
	var walker := foe(11.0, -2.0)
	await wait(0.2)
	hero._press_atk()
	for i in 50:
		walker.global_position += hero.global_basis.x * 5.0 / 60.0
		await wait(0.016)
	ok(lost(walker) > 0, "an arrow leans after a foe who walks across (%d)" % lost(walker))

	# ---- four shots: the first three stop at the first foe, the fourth runs through the line
	await clear()
	var near := foe(6.0)
	var back := foe(10.0)
	await wait(0.1)
	await shoot(3)
	ok(lost(near) > A * 1.8 and lost(back) == 0, "three shots, four arrows, all into the first foe (%d)" % lost(near))
	await clear()
	near = foe(6.0)
	back = foe(10.0)
	await wait(0.1)
	await shoot(4)
	ok(lost(back) > A * 1.2, "the fourth arrow goes through to the one behind (%d)" % lost(back))

	# ---- 第五重: the fourth arrow bursts on the first it meets
	await clear()
	st["sl"]["bow"] = {"lv": 5, "xp": 0}
	near = foe(7.0)
	var by := foe(7.0, 1.7)
	await wait(0.1)
	await shoot(4)
	ok(lost(by) > 0 and lost(by) < lost(near), "at the fifth level it bursts onto the foe beside (%d)" % lost(by))
	st["sl"].erase("bow")

	# ---- 连珠箭
	await clear()
	st["sk"] = ["lianzhu", "chuanyun", "jianyu"]
	if not Game.has("chuanyun"): st["known"].append("chuanyun")
	if not Game.has("jianyu"): st["known"].append("jianyu")
	far = foe(10.0)
	await wait(0.1)
	hero._use_skill(0)
	await wait(1.6)
	ok(lost(far) > A * 0.55 * 3.5, "连珠箭: five arrows into one foe (%d)" % lost(far))
	# 借势 回马箭: the next plain shot is three arrows
	hero._press_atk()
	await wait(0.2)
	ok(W._projs.size() == 3, "借势: the next shot is three arrows (%d)" % W._projs.size())

	# ---- 穿云箭: through the whole line, further when held, and it breaks armour
	await clear()
	near = foe(5.0)
	back = foe(12.0)
	out = foe(18.0)
	await wait(0.1)
	hero._use_skill(1)
	await wait(0.8)
	ok(lost(near) > A * 2.0 and lost(back) > A * 2.0, "穿云箭 runs through both (%d, %d)" % [lost(near), lost(back)])
	ok(near.fx.has("break") and back.fx.has("break"), "and leaves 破甲")
	ok(lost(out) == 0, "a quick shot does not carry eighteen metres")
	await clear()
	out = foe(18.0)
	await wait(0.1)
	Input.action_press("skill_2")
	hero._use_skill(1)
	await wait(Arts.CHARGE_T + 0.1)
	var arrow := bowm.get_node("Arrow") as MeshInstance3D
	var drawn := arrow.position
	ok(arrow.visible and hero._bowp.hold == 1.0, "holding 穿云箭 reaches full draw")
	Input.action_release("skill_2")
	await wait(0.08)
	ok(hero.charge.is_empty() and arrow.visible and arrow.position.is_equal_approx(drawn), "the hand holds the drawn string until release")
	await wait(0.8)
	ok(lost(out) > A * 2.0, "a full draw does (%d)" % lost(out))
	ok(is_equal_approx(Arts.arrow_reach(1.0), 14.0) and is_equal_approx(Arts.arrow_reach(2.0), 22.0), "14 metres to 22")

	# ---- 箭雨
	await clear()
	far = foe(8.0)
	out = foe(8.0, 6.0)
	await wait(0.1)
	hero._use_skill(2)
	await wait(0.77)      # the first volley is down (0.65 s); the second (0.9 s) is not, even after a hit-stop
	var first := lost(far)
	await wait(1.8)
	ok(first > 0 and lost(far) > first * 2.5, "箭雨 keeps falling (%d, then %d)" % [first, lost(far)])
	ok(far.fx.has("chill") and not far.fx.has("freeze"), "and slows without freezing")
	ok(lost(out) == 0, "only inside the circle")
	hero._bowp.modification_processed.disconnect(sample)

	# The sect preview and AI have their own animation selectors. Throwing
	# overhand turns the shoulders away from the arrow at full draw.
	var bot: Enemy = W.spawn_enemy("bandit", home + hero.fwd() * 5.0, {"look": SectStage.look_of(sec)})
	bot.set_physics_process(false)
	bot.a = {"ty": "hit"}
	ok(bot._attack_clip() == "Bow_Draw" and bot._attack_clip() == "Bow_Draw", "an archer draws again on consecutive shots")
	bot.a.ty = "blast"
	ok(bot._attack_clip() == "Bow_Draw" and SectStage.CLIPS.bow == ["Bow_Draw"], "archer blasts and the sect preview use the planted draw")
	var rig := bot.body.find_child("Skeleton3D", true, false) as Skeleton3D
	var pose := rig.get_node("WeaponPose") as SkeletonModifier3D
	var bot_sample := sample_draw.bind(rig, rig.get_node("WepL/Weapon"))
	pose.modification_processed.connect(bot_sample)
	var before := drawn_frames
	var arena := Pvp.new()
	arena._swing_fx(bot, far)
	arena.free()
	await wait(0.5)
	pose.modification_processed.disconnect(bot_sample)
	ok(bot.cur_anim == "Bow_Draw" and drawn_frames > before, "a match archer draws the string")
	ok(wrist_depth > 0.05 and wrist_depth < INF, "string wrist stays in front through shots and recovery (min %.3f m)" % wrist_depth)
	ok(drawn_frames > 0 and nock_gap < 0.02, "hand follows the nock (%d frames, max gap %.3f m)" % [drawn_frames, nock_gap])

	# ---- 门派争锋: a tower's own walls do not keep blows off it
	var pv: Pvp = Coop.I.pv
	pv.main = m
	var was := Coop.pvp
	var deeds := [["bow", "", 11.0], ["sword", "", 2.6], ["bow", "lianzhu", 8.0], ["bow", "chuanyun", 8.0], ["bow", "jianyu", 8.0],
		["sword", "arc", 3.0], ["sword", "palm", 3.0], ["sword", "fly", 6.0]]
	for dd in deeds:
		await clear()
		Coop.pvp = true
		Game.equip("w17" if dd[0] == "bow" else "w0")
		var at: Vector3 = hero.global_position + hero.fwd() * float(dd[2])
		pv._struct("pvtower", 1 - pv.team, "o", at.x, at.z, 1200)
		var tw: Enemy = pv.structs[str(1 - pv.team) + "o"]
		await wait(0.2)
		ok(W._clear_sight(tw), "a tower does not hide itself")
		if dd[1] == "":
			hero._press_atk()
		else:
			if not Game.has(dd[1]): st["known"].append(dd[1])
			st["sk"] = [dd[1]]
			hero._use_skill(0, 1.0)
		await wait(1.9)
		ok(tw.hp < 1200, "%s %s wounds it from %.1f paces (%d)" % [dd[0], dd[1], dd[2], tw.hp])
		pv.structs.clear()
		tw.queue_free()
	Coop.pvp = was
	Game.equip("w17")

	# ---- a run has a little weight; attacks do not wait
	await clear()
	Input.action_press("move_fwd")
	Input.action_press("sprint")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var v0: float = Vector2(hero.velocity.x, hero.velocity.z).length()
	await wait(0.3)
	var v1: float = Vector2(hero.velocity.x, hero.velocity.z).length()
	Input.action_release("move_fwd")
	Input.action_release("sprint")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var v2: float = Vector2(hero.velocity.x, hero.velocity.z).length()
	await wait(0.25)
	var v3: float = Vector2(hero.velocity.x, hero.velocity.z).length()
	ok(v0 > 0.5 and v0 < v1 * 0.6 and v1 > 6.0, "a run builds up (%.1f, then %.1f)" % [v0, v1])
	ok(v2 > 1.0 and v2 < v1 and v3 < 0.05, "and dies away (%.1f, then %.1f)" % [v2, v3])
	hero._press_atk()
	await get_tree().physics_frame
	ok(hero.atk == 0, "a blow still starts on the frame it is asked for")
	print("DONE fails=%d" % fails)
	await Sfx.finish_review()
	get_tree().quit(1 if fails else 0)

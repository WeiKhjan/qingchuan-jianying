extends Node
## Isolated saves only. The dialogue choices below write to user://save.json.

var checks := 0
var failed := 0

func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(why)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _ready() -> void:
	seed(2409)
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.ui.title_ov.visible = false
	Game.state["bossin"] = 2      # the fight itself is looked at here, not the entrance
	main._enter("bamboo", "town", false)
	await frames(5)
	var w: World = main.world
	var h = main.hero
	var camp := Vector3(18, 0, -10)
	var area: Node3D = main.area
	check(area.find_children("WolfCamp", "MeshInstance3D", true, false).size() == 1, "Camp was built")
	# Query the physics bodies directly. An earlier campfire occupied the spawn.
	var probe := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.5
	capsule.height = 2.65
	probe.shape = capsule
	probe.collision_mask = Game.L_WORLD
	for step in 14:
		probe.transform = Transform3D(Basis.IDENTITY, camp + Vector3.UP * 1.4 + Vector3(-10, 0, 6).normalized() * step)
		check(area.get_world_3d().direct_space_state.intersect_shape(probe, 1).is_empty(), "Clear entrance and boss spawn %d" % step)
	# Run the real trigger, then choose to fight. Suppress unrelated wandering groups.
	w._spawns.clear()
	h.global_position = camp + Vector3(-5, 0.05, 3)
	h.facing = atan2(5.0, -3.0)
	main.rig.yaw = h.facing + PI
	main.rig.global_position = h.global_position + Vector3.UP * 1.45
	await frames(5)
	check(main.ui.dlg.visible and main.ui.dlg_node.get("o", []).size() == 3, "Fight, join and leave choices")
	main.ui._dlg_choose(main.ui.dlg_node["o"][2])
	await frames(4)
	check(not main.ui.dlg.visible and w.fight.is_empty() and not Game.flag("bandit"), "Leave peacefully")
	h.global_position = camp + Vector3(-10, 0.05, 6)
	await frames(4)
	h.global_position = camp + Vector3(-5, 0.05, 3)
	await frames(4)
	check(main.ui.dlg.visible and not main.ui.combat_notice.visible, "Approach again after leaving")
	main.ui.toast("Reward during conversation")
	await frames(2)
	check(not main.ui.toast_l.visible and not main.ui.help_l.visible and not main.ui.banner_l.visible, "Clear conversation view")
	check(main.ui._toasts.has("Reward during conversation"), "Keep rewards queued until dialogue ends")
	main.ui._dlg_choose(main.ui.dlg_node["o"][0])
	await frames(4)
	# Lose the first attempt. Use the real retry button to rebuild the area.
	h.invulnerable = 0.0
	h.mercy = false                # 一线生机 already spent
	h.hurt(10000, camp)
	await frames(92)
	check(h.dead and main.ui.dead_ov.visible and w.fight.is_empty(), "Defeat releases boss bar and offers retry")
	main.ui.dead_ov.find_children("*", "Button", true, false)[0].pressed.emit()
	await frames(66)
	check(not main.moving and not main.ui.dead_ov.visible and not h.dead and Game.state.hp == Game.state.mhp, "Retry revives the hero")
	check(main.area.area_id == "bamboo" and Game.state.silver == 18 and not Game.flag("bandit"), "Retry cost and quest state")
	w = main.world
	w._spawns.clear()
	h.global_position = camp + Vector3(-5, 0.05, 3)
	h.facing = atan2(5.0, -3.0)
	main.rig.yaw = h.facing + PI
	main.rig.global_position = h.global_position + Vector3.UP * 1.45
	await frames(5)
	# 再战: the fight is taken up again at once, with nothing to walk back to or hear twice
	check(not main.ui.dlg.visible and not w.fight.is_empty() and w.fight.boss.hp == w.fight.boss.max_hp, "Retry goes straight back to the boss")
	var boss: Enemy = w.fight["boss"]
	check(boss.kind == "zhao" and w.fight.list.size() == 3, "Zhao has both escorts")
	check(boss.body.find_child("WolfHelm", true, false) != null, "Armor attached to boss")
	for e in w.fight.list:
		e.set_physics_process(false)
	boss.born = 0
	w._slow_t = 0
	for e in w.fight.list:
		if e != boss:
			w.kill_enemy(e, true)
	await frames(12)
	w.toggle_focus()
	await frames(3)
	check(w.focused() == boss, "Lock across the entrance")
	main.ui.toast("Elite bandit appears")
	await frames(2)
	check(main.ui.combat_notice.visible and not main.ui.toast_l.visible, "Message moved off the fighters")
	check(main.ui.combat_notice.get_global_rect().end.x < main.get_viewport().get_visible_rect().size.x * 0.35, "Notice stays left")
	Input.action_press("move_right")
	await frames(24)
	check(h.footwork.influence > 0.99 and h.footwork.direction.x < -0.85, "Right sidestep uses leg solver")
	check(h.fwd().dot((boss.global_position - h.global_position).normalized()) > 0.97, "Face boss while circling")
	Input.action_release("move_right")
	Input.action_press("move_back")
	await frames(15)
	check(h.footwork.direction.z < -0.9, "Backpedal")
	Input.action_release("move_back")
	var stride = h.footwork
	var planted: Vector3 = stride.step_target(0.05, 1)
	var next: Vector3 = stride.step_target(0.15, 1)
	check((next + stride.direction * (stride.length_m * 0.1)).distance_to(planted) < 0.001, "Support displacement cancels travel")
	# Check the actual bone poses produced by the modifier, including the swing leg.
	var sk: Skeleton3D = stride.get_skeleton()
	stride.phase = 0.1
	stride._process_modification()
	for i in 2:
		var ankle := sk.get_bone_global_pose(stride.legs[i].z)
		var target: Vector3 = stride.step_target(0.1 + i * 0.5, 1.0 if i == 0 else -1.0)
		check(ankle.origin.distance_to(target) < 0.005, "Ankle %d follows stride" % i)
	h.press_dodge()
	await frames(2)
	check(h.roll > 0 and stride.influence == 0.0, "Roll has full control of skeleton")
	await frames(28)
	w._slow_t = 0
	check(boss._pick(2.1).ty == "arc", "First close strike teaches clash")
	for row in [[0, "Sword_Heavy_A"], [1, "Sword_GroundPound"], [2, "Sword_Dash"]]:
		boss._wind(boss.d.atks[row[0]], 0, h.global_position)
		check(boss.cur_anim == row[1], "Pose for " + boss.a.ty)
		boss.anim.speed_scale = 1.0
		boss.anim.advance(boss.tw)
		check(absf(boss.anim.current_animation_position - WuxiaBody.IMPACT[row[1]]) < 0.003, "Time to impact " + row[1])
		check(not boss.boss_cue().is_empty(), "Cue for " + boss.a.ty)
		boss._interrupt()
		check(boss.boss_cue().is_empty() and boss.tele.is_empty(), "Interrupt clears cue and warning")
	boss.hp = int(boss.max_hp * 0.55)
	Brawl.tick(boss, 0.01)
	var sequence := boss._pick(2.0)
	check(boss.stage == 2 and sequence.get("ch") == 2, "Stage two introduces three cuts")
	boss._wind(sequence, 0, h.global_position)
	var poses := [boss.cur_anim]
	for i in 2:
		boss._exec()
		poses.append(boss.cur_anim)
	check(poses == ["Sword_Regular_A", "Sword_Regular_B", "Sword_Heavy_C"], "Three distinct chain poses")
	boss.hp = int(boss.max_hp * 0.25)
	Brawl.tick(boss, 0.01)
	check(boss.stage == 3 and boss._pick(2.0).ty == "nova", "Stage three opens with blade waves")
	check(Game.enemies.zhao.atks.size() == 3, "Stage data stays local to this boss")
	w.kill_enemy(boss, true)
	check(w.fight.is_empty() and w._pending.get("k") == "zhaoWin", "Defeat leads to the moral choice")
	await frames(95)
	check(main.ui.dlg.visible and main.ui.dlg_node.get("o", []).size() == 2, "Victory dialogue")
	var win: Dictionary = main.ui.dlg_node
	for i in 3:
		Game.state = Game.fresh()
		Game.state["area"] = "bamboo"
		if i == 2:
			main.ui.open_dialogue("zhao")
			main.ui._dlg_choose(main.ui.dlg_node["o"][1])
		else:
			main.ui._dlg_choose(win["o"][i])
		main.ui.close_dialogue()
		check(Game.load_game() and "map" in Game.state.clues, "Map clue persists for branch %d" % i)
		check(Game.state.al == [10, -10, -15][i] and Game.state.silver == [20, 80, 100][i], "Reputation and silver %d" % i)
		check(("h4" if i == 2 else "w3") in Game.state.inv and (Game.state.f.get("zhaoDead", 0) == 1) == (i == 1), "Reward and fate %d" % i)
		check(Game.state.f.bandit == ("joined" if i == 2 else "fought"), "Camp state %d" % i)
	main._enter("bamboo", "town", false)
	await frames(4)
	check(main.area.npcs.any(func(n): return n.npc_id == "zhaoN"), "Zhao returns as an ally")
	await Sfx.finish_review()
	print("BAMBOO DONE: %d checks, %d failures" % [checks, failed])
	get_tree().quit(1 if failed else 0)

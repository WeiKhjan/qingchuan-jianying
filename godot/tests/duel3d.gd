extends Node
## Run with a fresh XDG_DATA_HOME, as the game saves automatically.
## godot --headless --fixed-fps 60 --path godot res://tests/duel3d.tscn

var checks := 0
var failures := 0

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func check_combat_icons() -> void:
	const Icons := preload("res://scripts/combat_icons.gd")
	# Headless tests have no GPU readback. Check the source pixels as well as the imported size.
	var bounds := Rect2i(Vector2i.ZERO, Vector2i(Icons.SHEET.get_size()))
	var sheet := Image.new()
	if FileAccess.file_exists("res://assets/ui/combat_icons.png"):
		var err := sheet.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/ui/combat_icons.png"))
		check(err == OK and sheet.get_size() == bounds.size, "Combat icon atlas imports at full size")
	var seen := {}
	for id in Game.skills.keys() + ["attack", "dodge", "salve", "swap", "focus_foe", "unlock", "talk"]:
		check(Icons.CELLS.has(id), "Missing combat icon for " + id)
		if not Icons.CELLS.has(id):
			continue
		var tile := Rect2i(Icons.region(id))
		check(not seen.has(tile) and bounds.encloses(tile), "Distinct atlas region for " + id)
		seen[tile] = true
		if not sheet.is_empty():
			var ink := sheet.get_region(tile).get_used_rect()
			check(ink.has_area() and Rect2i(Vector2i.ZERO, tile.size).grow(-1).encloses(ink), "Visible icon with a clear border for " + id)

func check_tailoring(sk: Skeleton3D) -> void:
	var clothes: MeshInstance3D = sk.get_node("Tailoring")
	var arrays := clothes.mesh.surface_get_arrays(0)
	var used := {}
	var normalized := true
	for i in arrays[Mesh.ARRAY_VERTEX].size():
		var total := 0.0
		for j in 4:
			var w: float = arrays[Mesh.ARRAY_WEIGHTS][i*4+j]
			if w > 0.0:
				used[WuxiaBody._bind_name(clothes.skin, sk, arrays[Mesh.ARRAY_BONES][i*4+j])] = true
			total += w
		normalized = normalized and absf(total-1.0) < 0.001
	check(normalized, "Every collar and boot vertex follows the skeleton")
	for bone in ["foot_l", "foot_r", "ball_l", "ball_r", "calf_l", "calf_r", "spine_03", "neck_01"]:
		check(used.has(bone), "Tailoring follows " + bone)

func _ready() -> void:
	Arts.any_weapon = true      # the arts themselves are on trial here
	check_combat_icons()
	seed(12345)
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.ui.title_ov.visible = false
	var w: World = main.world
	var h = main.hero
	var rig = main.rig
	await frames(8)
	# Movement drives only the local hem, never the shared cloth on other actors.
	check_tailoring(h.skel)
	var skirt: MeshInstance3D = h.skel.get_node("RobeHem")
	var shared := skirt.mesh.surface_get_material(0)
	check(h._hem != null and h._hem != shared and skirt.get_active_material(0) == h._hem, "Local hem material")
	var quality := Q.level
	Q.level = 2
	for i in 8:
		h._drape_tick(1.0/60, Vector3.FORWARD * 0.1)
	check(h._drape.length() > 0.01 and h._drape.length() < 0.15, "Controlled trail during a stride")
	for i in 100:
		h._drape_tick(1.0/60, Vector3.ZERO)
	check(h._drape.length() < 0.001, "Hem settles without residual drift")
	h._drape_tick(1.0/60, Vector3.FORWARD * 0.1)
	Q.level = 0
	h._drape_tick(1.0/60, Vector3.ZERO)
	check(h._hem.get_shader_parameter("drape") == Vector3.ZERO and h._drape_rate == Vector3.ZERO, "Disable cloth motion on low")
	Q.level = quality
	var start: Vector3 = h.global_position
	Input.action_press("move_fwd")
	await frames(2)
	check(h.cur_anim == "Jog_Fwd" and h.velocity.length() > 0.5 and h.velocity.length() < h.JOG_SPEED, "A jog builds up")
	await frames(8)
	check(h.cur_anim == "Jog_Fwd" and is_equal_approx(h.velocity.length(), h.JOG_SPEED), "Unmodified keyboard jog")
	Input.action_press("sprint")
	await frames(8)
	check(h.cur_anim == "Sprint" and is_equal_approx(h.velocity.length(), h.SPEED), "Sprint input")
	w.slowmo(0.6, 0.4)
	await frames(3)
	check(is_equal_approx(h.anim.speed_scale, 0.4 * h.SPEED / 5.9), "Stride rate composed with slow motion")
	Input.action_release("sprint")
	Input.action_release("move_fwd")
	w._slow_t = 0.0
	h.global_position = start
	await frames(4)

	# Drive into a solid obstacle and continue holding the run button.
	var barrier := Kit.solid(w, start + Vector3(0,1,-1.5), Vector3(6,2.5,0.3))
	Input.action_press("sprint")
	Input.action_press("move_fwd")
	await frames(32)
	check(h.is_on_wall() and h.cur_anim == h._rest() and h._step_d == 0.0, "No running or steps into a wall")
	Input.action_press("move_right")
	await frames(9)
	check(h.is_on_wall() and h.cur_anim == "Jog_Fwd", "Glancing slide follows actual movement speed")
	Input.action_release("move_right")
	Input.action_release("move_fwd")
	Input.action_release("sprint")
	barrier.queue_free()
	await frames(8)
	h.global_position = start

	# Advance each real clip to the damage marker, including the trimmed spins.
	for family in h.COMBOS:
		for i in h.COMBOS[family].size():
			var clip: String = h.COMBO_CLIPS[family][i]
			var hit: float = h.COMBOS[family][i]["h"]
			h._replay_hit(clip, hit)
			h.anim.advance(hit)
			check(h.cur_anim == clip and absf(h.anim.current_animation_position - h.IMPACT[clip]) < 0.002,
				"%s contact %d (%s)" % [family, i, clip])
	await frames(3)

	# Exercise acquisition through the real camera. The closer rival is off axis.
	var dummy := TrainingDummy.new()
	w.add_child(dummy)
	dummy.global_position = start + Vector3.FORWARD * 1.5
	var front := w.spawn_enemy("bandit", start + Vector3.FORWARD * 3.5)
	var side := w.spawn_enemy("brute", start + Vector3.RIGHT * 2.5)
	for e in [front, side]:
		e.set_physics_process(false)
	var first := front.damage_origin()
	check(first.y > front.bar_bg.global_position.y + 0.35, "Damage clears the bar")
	for i in 3: front.show_number("100", "")
	for n in front._nums: n._process(0.25)
	var heights: Array = front._nums.map(func(n): return n.global_position.y)
	check(heights.size() == 3 and heights[0] > heights[1] + 0.2 and heights[1] > heights[2] + 0.2, "Repeated hits climb one above another %s" % str(heights))
	var old_pos := front.global_position
	front.global_position = rig.cam.global_position - rig.cam.global_basis.z * 2.0 - Vector3.UP * front.bar_bg.position.y
	front._fit_bar()
	check(front.bar_bg.pixel_size < front.BAR_PX and is_equal_approx(front.bar_fg.pixel_size, front.bar_lag.pixel_size), "Close bar shrinks as a unit")
	front.global_position = old_pos
	front._fit_bar()
	# At minimum zoom the old fixed anchor could sit above the viewport.
	var lens: Camera3D = rig.cam
	var saved_lens := lens.global_transform
	var center := side.global_position + Vector3.UP * side.sc
	lens.look_at_from_position(center + Vector3.BACK * 2.5, center)
	side._fit_bar()
	var view := get_viewport().get_visible_rect().size
	var bar := lens.unproject_position(side.bar_bg.global_position)
	check(bar.y >= view.y * 0.1 and bar.y < view.y * 0.6, "Close enemy health stays on screen")
	check(side.bar_fg.global_position.is_equal_approx(side.bar_bg.global_position) and
		side.bar_lag.global_position.is_equal_approx(side.bar_bg.global_position), "Health layers share the projected anchor")
	var damage := lens.unproject_position(side.damage_origin())
	check(damage.y > 0.0 and damage.y < bar.y, "Close damage stays above health and on screen")
	lens.global_transform = saved_lens
	side._fit_bar()
	w.toggle_focus()
	await frames(2)
	check(w.focused() == front, "Prefer a centered enemy over the nearer rival and post")
	main.ui.touch._layout()
	check(main.ui.touch.buttons.has("focus_foe"), "Touch lock button in combat")
	var touch: Control = main.ui.touch
	var was_visible := touch.visible
	var insets: Vector4 = touch.safe
	touch.visible = true
	var offset: float = rig._combat_offset()
	touch.safe.z += 90.0
	touch._layout()
	check(rig._combat_offset() > offset, "Lock framing adapts to the actual button positions")
	touch.safe = insets
	touch.visible = was_visible
	touch._layout()
	main.ui.touch.focus_foe.emit()
	await frames(2)
	check(w.focused() == null, "Release via touch action")
	var event := InputEventAction.new()
	event.action = "focus_foe"
	event.pressed = true
	main._unhandled_input(event)
	await frames(2)
	check(w.focused() == front, "Acquire via mapped action")
	var saved: float = rig.dist
	await frames(25)
	check(rig.yaw > 0.1 and rig.dist == saved, "Offset duel camera preserves zoom")
	Input.action_press("move_fwd")
	check(h._wish().dot(Vector3.FORWARD) > 0.999, "Forward input follows target, independent of camera bias")
	Input.action_release("move_fwd")
	var candidates := [side, front]
	w.prioritize(candidates)
	check(candidates.front() == front, "Lock priority for multi-target arts")
	w.hitstop(0.1)
	h.press_attack()
	await frames(2)
	check(h.atk == -1 and h.want_attack, "Attack queued during hit stop")
	await frames(7)
	check(h.atk == 0 and h.fwd().dot(Vector3.FORWARD) > 0.99, "Single buffered attack aimed at locked opponent")
	h.atk = -1
	var wall := Kit.solid(w, start + Vector3(0, 1, -2), Vector3(2, 2, 0.2))
	await frames(6)
	check(w.focused() == front, "Momentary cover retains target")
	await frames(25)
	check(w.focused() == null, "Drop lock behind a wall")
	side.global_position = start + Vector3.RIGHT * 30.0
	w.toggle_focus()
	await frames(2)
	check(w.focused() == null, "No lock through wall or beyond range")
	wall.queue_free()
	await frames(3)
	w.toggle_focus()
	await frames(2)
	check(w.focused() == front, "Reacquire after obstruction clears")
	front.global_position = start + Vector3.FORWARD * 19.0
	await frames(2)
	check(w.focused() == null, "Release outside leash")
	front.global_position = start + Vector3.FORWARD * 3.5
	w.toggle_focus()
	await frames(2)
	check(w.focused() == front, "Acquire before death")
	front.dead = true
	check(w.focused() == null, "Release on death")

	for kind in ["arc", "charge", "slam", "blast", "wave"]:
		var attack := {"ty": kind, "r": 3.0, "a": 90.0, "w": 1.0, "d": 10}
		side._wind(attack, 0.0, start)
		side._physics_process(0.25)
		var mat := side.tele[0].material_override as ShaderMaterial
		check(mat.get_shader_parameter("clash") == (kind in ["arc", "charge"]), kind + " pattern")
		check(is_equal_approx(mat.get_shader_parameter("progress"), 0.25), kind + " timing")
		side._interrupt()
		check(side.tele.is_empty(), kind + " cancelled")
	# Exercise each cast without the interruptions of the crowd stress test.
	# Check that the chosen slot spends qi and actually enters its action.
	w.enemies.clear()
	dummy.queue_free()
	front.queue_free()
	side.queue_free()
	await frames(3)
	Game.state["known"] = Game.skills.keys()
	for k in Game.skills:
		h.global_position = start
		h.chain.clear()
		Game.state["sk"] = [k]
		Game.state["qi"] = Game.state["mqi"]
		h.press_skill(0)
		await frames(2)
		var active: bool = not h.dashing.is_empty() if k == "dash" else h.cast.get("k", "") == k
		check(active and h.cds.get(k, 0.0) > 0.0 and Game.state["qi"] < Game.state["mqi"], "Activate " + k)
		await frames(100)
		check(h.cast.is_empty() and h.dashing.is_empty(), "Recover from " + k)
	print("Arts exercised: ", Game.skills.size())
	Game.state["flashes"] = false
	Game.state["shake"] = false
	Game.state["cine"] = false
	Game.set_vol("mus", 2)
	Game.set_vol("snd", 1)
	Game.new_game()
	check(Game.load_game() and not Game.state.get("flashes", true) and not Game.state.get("shake", true)
		and not Game.state.get("cine", true), "New game saves comfort settings")
	check(Game.vol("mus") == 2 and Game.vol("snd") == 1, "New game saves both volume steps")
	check(Game.state["known"] == ["dash"], "New game resets learned arts")
	var fov: float = rig.cam.fov
	w.dodged.emit()
	check(is_equal_approx(rig.cam.fov, fov), "Dodge respects disabled camera shake")
	main.ui.hurt_flash()
	await frames(2)
	check(main.ui.cold.color.a == 0.0 and main.ui.red.color.a == 0.0, "Hit and dodge flashes disabled")
	Game.state["hp"] = 1
	await frames(2)
	check(is_equal_approx(main.ui.red.color.a, 0.12), "Steady low-health warning with flashes disabled")
	Game.state["flashes"] = true
	main.ui.dodge_flash()
	await frames(2)
	check(main.ui.cold.color.a > 0.0, "Restore dodge flash")
	await Sfx.finish_review()
	print("DUEL DONE: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)

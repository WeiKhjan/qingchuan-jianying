extends CharacterBody3D
## The player: Quaternius UAL mannequin (CC0) in a robe colour, with a straight sword.

const WALK := 2.2
const RUN := 4.8
const SPRINT := 7.6
const GRAVITY := 22.0

var model: Node3D
var anim: AnimationPlayer
var skel: Skeleton3D
var cam_yaw := 0.0
var touch_move := Vector2.ZERO   # set by the touch layer
var touch_sprint := false
var state := "move"
var state_t := 0.0
var combo := 0
var queued_attack := false
var dodge_dir := Vector3.ZERO
var cur_anim := ""

func _ready() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.8
	col.shape = cap
	col.position.y = 0.9
	add_child(col)
	model = load("res://assets/chars/mann.glb").instantiate()
	add_child(model)
	anim = model.find_child("AnimationPlayer", true, false)
	skel = model.find_child("Skeleton3D", true, false)
	for a in ["Idle", "Sword_Idle", "Walk", "Jog_Fwd", "Sprint", "Walk_Formal", "Idle_Talking"]:
		if anim.has_animation(a):
			anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_dress()
	_attach_sword()
	_play("Sword_Idle")

func _dress() -> void:
	var robe := StandardMaterial3D.new()
	robe.albedo_color = Color(0.16, 0.2, 0.27)
	robe.roughness = 0.88
	robe.rim_enabled = true
	robe.rim = 0.25
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.55, 0.42, 0.22)
	trim.roughness = 0.5
	trim.metallic = 0.4
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		m.set_surface_override_material(0, robe)
		if m.mesh.get_surface_count() > 1:
			m.set_surface_override_material(1, trim)
	_robe_parts(robe, trim)

func _robe_parts(robe: Material, trim: Material) -> void:
	# A simple long-robe skirt, sash and topknot so the figure reads as a swordsman.
	if skel == null:
		return
	if skel.find_bone("pelvis") >= 0:
		var at := BoneAttachment3D.new()
		at.bone_name = "pelvis"
		skel.add_child(at)
		var skirt := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.17
		cm.bottom_radius = 0.3
		cm.height = 0.62
		cm.radial_segments = 20
		cm.cap_top = false
		cm.cap_bottom = false
		skirt.mesh = cm
		var sm: StandardMaterial3D = robe.duplicate()
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		skirt.material_override = sm
		at.add_child(skirt)
		skirt.position = Vector3(0, -0.24, 0.0)
		var sash := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.15
		tm.outer_radius = 0.2
		sash.mesh = tm
		sash.material_override = trim
		sash.scale = Vector3(1, 0.6, 0.85)
		at.add_child(sash)
		sash.position = Vector3(0, 0.1, 0)
	if skel.find_bone("Head") >= 0:
		var ah := BoneAttachment3D.new()
		ah.bone_name = "Head"
		skel.add_child(ah)
		var hair := StandardMaterial3D.new()
		hair.albedo_color = Color(0.04, 0.035, 0.03)
		hair.roughness = 0.6
		var knot := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.06
		sp.height = 0.1
		knot.mesh = sp
		knot.material_override = hair
		ah.add_child(knot)
		knot.position = Vector3(0, 0.2, -0.02)
		var cap := MeshInstance3D.new()
		var sp2 := SphereMesh.new()
		sp2.radius = 0.115
		sp2.height = 0.16
		cap.mesh = sp2
		cap.material_override = hair
		ah.add_child(cap)
		cap.position = Vector3(0, 0.12, -0.02)

func _attach_sword() -> void:
	var bone := ""
	for nm in ["hand_r", "Hand_R", "RightHand", "hand.R"]:
		if skel.find_bone(nm) >= 0:
			bone = nm
			break
	if bone == "":
		return
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	skel.add_child(att)
	var b := Kit.Batch.new()
	# Straight double-edged blade along +Y, grip below.
	b.box("steel", Vector3(0, 0.55, 0), Vector3(0.034, 0.8, 0.007))
	b.lathe("steel", Vector3(0, 0.95, 0), [Vector2(0.0, 0.0), Vector2(0.024, 0.0), Vector2(0.0, 0.08)], 4)
	b.box("gold", Vector3(0, 0.13, 0), Vector3(0.13, 0.03, 0.04))
	b.cyl("dark", Vector3(0, -0.07, 0), 0.016, 0.19, 8)
	b.lathe("gold", Vector3(0, -0.1, 0), [Vector2(0, 0), Vector2(0.025, 0.0), Vector2(0.025, 0.03), Vector2(0, 0.04)], 8)
	var sword := MeshInstance3D.new()
	sword.mesh = b.build()
	sword.name = "Sword"
	# Lay the sword across the palm (tuned for the UAL hand bone).
	sword.transform = Transform3D(Basis.from_euler(Vector3(0, 0, -PI * 0.5)), Vector3(0.0, 0.08, 0.02))
	att.add_child(sword)

func _play(a: String, blend := 0.18, speed := 1.0) -> void:
	if a == cur_anim or not anim.has_animation(a):
		return
	cur_anim = a
	anim.play(a, blend, speed)

func _input_vec() -> Vector2:
	var v := Input.get_vector("move_left", "move_right", "move_fwd", "move_back")
	if touch_move.length() > 0.05:
		v = touch_move
	return v.limit_length(1.0)

func _physics_process(dt: float) -> void:
	state_t += dt
	var iv := _input_vec()
	var wish := Vector3(iv.x, 0, iv.y).rotated(Vector3.UP, cam_yaw)
	if not is_on_floor():
		velocity.y -= GRAVITY * dt
	else:
		velocity.y = -0.5
	if Input.is_action_just_pressed("attack"):
		_attack()
	if Input.is_action_just_pressed("dodge"):
		_dodge(wish)
	match state:
		"move":
			var sprint := Input.is_action_pressed("sprint") or touch_sprint or iv.length() > 0.96
			var spd := 0.0
			if iv.length() > 0.08:
				spd = SPRINT if sprint and iv.length() > 0.9 else (RUN if iv.length() > 0.5 else WALK)
				var target := atan2(wish.x, wish.z)
				model.rotation.y = lerp_angle(model.rotation.y, target, 1.0 - exp(-12.0 * dt))
			var hv := wish.normalized() * spd
			velocity.x = lerpf(velocity.x, hv.x, 1.0 - exp(-10.0 * dt))
			velocity.z = lerpf(velocity.z, hv.z, 1.0 - exp(-10.0 * dt))
			var hs := Vector2(velocity.x, velocity.z).length()
			if hs > 6.2:
				_play("Sprint", 0.2)
			elif hs > 3.0:
				_play("Jog_Fwd", 0.2)
			elif hs > 0.4:
				_play("Walk", 0.2)
			else:
				_play("Sword_Idle", 0.25)
		"attack":
			var fwd := model.global_basis.z
			var push := 3.2 if state_t < 0.22 else 0.0
			velocity.x = fwd.x * push
			velocity.z = fwd.z * push
			var dur := anim.current_animation_length / maxf(0.01, anim.get_playing_speed())
			if queued_attack and state_t > dur * 0.55:
				queued_attack = false
				_attack(true)
			elif state_t > dur * 0.92:
				state = "move"
				combo = 0
		"dodge":
			var k := maxf(0.0, 1.0 - state_t / 0.65)
			velocity.x = dodge_dir.x * 8.5 * k
			velocity.z = dodge_dir.z * 8.5 * k
			if state_t > 0.7:
				state = "move"
	move_and_slide()

func _attack(chain := false) -> void:
	if state == "attack" and not chain:
		queued_attack = true
		return
	if state == "dodge":
		return
	# Face where the stick points, if it points anywhere.
	var iv := _input_vec()
	if iv.length() > 0.2:
		var wish := Vector3(iv.x, 0, iv.y).rotated(Vector3.UP, cam_yaw)
		model.rotation.y = atan2(wish.x, wish.z)
	state = "attack"
	state_t = 0.0
	combo = (combo % 3) + 1
	cur_anim = ""
	var clip := "Sword_Attack" if combo != 2 else "Punch_Cross"
	_play(clip, 0.08, 1.35 if combo == 3 else 1.15)

func _dodge(wish: Vector3) -> void:
	if state == "dodge":
		return
	dodge_dir = wish.normalized() if wish.length() > 0.1 else model.global_basis.z
	model.rotation.y = atan2(dodge_dir.x, dodge_dir.z)
	state = "dodge"
	state_t = 0.0
	cur_anim = ""
	_play("Roll", 0.08, 1.25)

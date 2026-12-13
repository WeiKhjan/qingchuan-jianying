extends Actor
## The player: a dressed swordsman (see WuxiaBody) with a straight sword.

signal hit_landed(target: Actor, amount: int)

enum State { MOVE, ATTACK, DODGE }

const WALK := 2.2
const RUN := 4.8
const SPRINT := 7.6
const GRAVITY := 22.0

## The three-hit sword combo: playback speed, forward lunge, damage multiplier,
## reach in metres, arc in degrees, and when the blade lands (part of the clip).
const COMBO := [
	{"speed": 1.2, "push": 3.0, "dmg": 1.0, "reach": 2.2, "arc": 140.0, "hit": 0.32},
	{"speed": 1.4, "push": 3.4, "dmg": 1.1, "reach": 2.3, "arc": 150.0, "hit": 0.3},
	{"speed": 1.0, "push": 4.6, "dmg": 1.6, "reach": 2.7, "arc": 120.0, "hit": 0.36},
]

var model: Node3D
var anim: AnimationPlayer
var skel: Skeleton3D
var cam_yaw := 0.0
var touch_move := Vector2.ZERO   # set by the touch layer
var touch_sprint := false
var state: State = State.MOVE
var state_t := 0.0
var combo := 0
var queued_attack := false
var hit_done := false
var dodge_dir := Vector3.ZERO
var cur_anim := ""
var controls_on := true          # false while a menu or dialogue is open

func _ready() -> void:
	team = "hero"
	max_hp = int(Game.state.get("mhp", 130))
	hp = int(Game.state.get("hp", max_hp))
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.8
	col.shape = cap
	col.position.y = 0.9
	add_child(col)
	model = WuxiaBody.create({
		"robe": Color(0.13, 0.2, 0.3), "inner": Color(0.88, 0.86, 0.8),
		"trim": Color(0.6, 0.47, 0.24), "pants": Color(0.09, 0.1, 0.13),
		"sash": Color(0.42, 0.12, 0.1), "sleeve": 0.06,
	})
	add_child(model)
	anim = model.find_child("AnimationPlayer", true, false)
	skel = model.find_child("Skeleton3D", true, false)
	_attach_sword()
	_play("Sword_Idle")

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
	if not controls_on:
		return Vector2.ZERO
	var v := Input.get_vector("move_left", "move_right", "move_fwd", "move_back")
	if touch_move.length() > 0.05:
		v = touch_move
	return v.limit_length(1.0)

func _physics_process(dt: float) -> void:
	tick_actor(dt)
	state_t += dt
	var iv := _input_vec()
	var wish := Vector3(iv.x, 0, iv.y).rotated(Vector3.UP, cam_yaw)
	if not is_on_floor():
		velocity.y -= GRAVITY * dt
	else:
		velocity.y = -0.5
	if controls_on:
		if Input.is_action_just_pressed("attack"):
			press_attack()
		if Input.is_action_just_pressed("dodge"):
			press_dodge(wish)
	match state:
		State.MOVE:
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
		State.ATTACK:
			var c: Dictionary = COMBO[combo - 1]
			var fwd := model.global_basis.z
			var push: float = c["push"] if state_t < 0.2 else 0.0
			velocity.x = fwd.x * push
			velocity.z = fwd.z * push
			var dur := anim.current_animation_length / maxf(0.01, anim.get_playing_speed())
			if not hit_done and state_t >= dur * float(c["hit"]):
				hit_done = true
				_strike(c)
			if queued_attack and state_t > dur * 0.55:
				queued_attack = false
				_start_attack()
			elif state_t > dur * 0.92:
				state = State.MOVE
				combo = 0
		State.DODGE:
			var k := maxf(0.0, 1.0 - state_t / 0.65)
			velocity.x = dodge_dir.x * 8.5 * k
			velocity.z = dodge_dir.z * 8.5 * k
			if state_t > 0.7:
				state = State.MOVE
	move_and_slide()

## Everything in front of the blade takes the hit.
func _strike(c: Dictionary) -> void:
	var fwd := model.global_basis.z
	var base := Game.attack()
	for a in Actor.in_arc(get_tree(), self, global_position, fwd, c["reach"], c["arc"]):
		var dmg := int(round(base * float(c["dmg"]) * randf_range(0.9, 1.1)))
		var dealt := a.take_hit(dmg, self)
		if dealt > 0:
			hit_landed.emit(a, dealt)

func press_attack() -> void:
	if state == State.DODGE:
		return
	if state == State.ATTACK:
		queued_attack = true
		return
	_start_attack()

func _start_attack() -> void:
	# Face where the stick points, if it points anywhere.
	var iv := _input_vec()
	if iv.length() > 0.2:
		var wish := Vector3(iv.x, 0, iv.y).rotated(Vector3.UP, cam_yaw)
		model.rotation.y = atan2(wish.x, wish.z)
	state = State.ATTACK
	state_t = 0.0
	hit_done = false
	combo = (combo % COMBO.size()) + 1
	cur_anim = ""
	# One sword clip at three tempos until more sword animations are added.
	anim.stop()
	_play("Sword_Attack", 0.06, COMBO[combo - 1]["speed"])

func press_dodge(wish: Vector3) -> void:
	if state == State.DODGE:
		return
	dodge_dir = wish.normalized() if wish.length() > 0.1 else model.global_basis.z
	model.rotation.y = atan2(dodge_dir.x, dodge_dir.z)
	state = State.DODGE
	state_t = 0.0
	queued_attack = false
	combo = 0
	invulnerable = 0.36
	cur_anim = ""
	_play("Roll", 0.08, 1.25)

func _on_hurt(_amount: int, _from: Node3D) -> void:
	Game.state["hp"] = hp

extends SkeletonModifier3D
## The UBC rig uses +Y from the wrist to the knuckles and +Z from the
## little finger to the index finger. The palms face opposite local X axes.
const PALM_R := Vector3(-0.033, 0.084, 0.004)
const PALM_L := Vector3(0.033, 0.084, 0.004)
const READY_AIM := Vector3(0.42, 0.2, 0.88)
const READY := ["Sword_Idle", "Idle", "Walk", "Walk_Formal", "Jog_Fwd", "Sprint"]

## Clips during which a bow is raised and drawn: the string is let go at the clip's impact.
const SHOOT := ["Bow_Draw", "OverhandThrow", "Spell_Simple_Shoot"]

var kind: String
var player: AnimationPlayer
## Set from 0 to 1 to hold the bow drawn that far whatever clip plays (a charged shot); below 0 the clip decides.
var hold := -1.0
var _aim := 0.0
var _held_pull := 0.0
var _bow: MeshInstance3D
var _guard := -1.0
var _head: int
var _fingers := {}
var _left: Vector3i
var _right: Vector3i

func _ready() -> void:
	var sk := get_skeleton()
	_head = sk.find_bone("Head")
	_left = _arm(sk, "_l")
	_right = _arm(sk, "_r")
	if kind in ["blade", "sword"]:
		return
	# Sword clips leave the free hand open. Use the rig's existing closed
	# fist when the left hand also carries a weapon.
	var fist := player.get_animation("Punch_Jab")
	for i in fist.get_track_count():
		if fist.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		var bone := String(fist.track_get_path(i).get_concatenated_subnames())
		if bone.ends_with("_l") and bone.get_slice("_", 0) in ["thumb", "index", "middle", "ring", "pinky"]:
			var id := sk.find_bone(bone)
			if id >= 0:
				_fingers[id] = fist.rotation_track_interpolate(i, 0.2)

func _arm(sk: Skeleton3D, suffix: String) -> Vector3i:
	return Vector3i(sk.find_bone("upperarm" + suffix), sk.find_bone("lowerarm" + suffix), sk.find_bone("hand" + suffix))

func _set_basis(sk: Skeleton3D, id: int, basis: Basis) -> void:
	var pose := sk.get_bone_global_pose(id)
	pose.basis = basis
	sk.set_bone_global_pose(id, pose)

func _process_modification() -> void:
	var sk := get_skeleton()
	var clip := player.current_animation
	if kind == "bow":
		_draw(sk, clip)
		for id in _fingers:
			sk.set_bone_pose_rotation(id, _fingers[id])
		return
	var claws := kind == "talon"
	var ready := clip == "Sword_Idle" if claws else clip in READY
	var want := 1.0 if ready else 0.0
	var speed := 7.0 if ready else 16.0
	_guard = want if _guard < 0.0 else move_toward(_guard, want, speed * get_process_delta_time())
	var weight := smoothstep(0.0, 1.0, _guard)
	var close := 1.0
	if claws:
		_claw_guard(sk, _right, -1.0, weight)
		_claw_guard(sk, _left, 1.0, weight)
	elif kind in Looks.POLE:
		_clear_shaft(sk)
		close = _pole(sk, weight, clip)
	elif kind in ["blade", "sword"]:
		_clear_shaft(sk)       # a rising cut passes close under a wide brim
		return
	for id in _fingers:
		sk.set_bone_pose_rotation(id, sk.get_bone_pose_rotation(id).slerp(_fingers[id], close))

## Raise both forearms for the claw guard. Move the joints so the plates stay
## fixed to the backs of the hands during the blend into and out of attacks.
func _claw_guard(sk: Skeleton3D, ids: Vector3i, side: float, weight: float) -> void:
	var upper := sk.get_bone_global_pose(ids.x)
	var elbow := sk.get_bone_global_pose(ids.y)
	var wrist := sk.get_bone_global_pose(ids.z)
	# A bare-fist guard can tuck the knuckles against the cheek. Ease that
	# arm out into the claw guard as its blades approach the head.
	var head := sk.get_bone_global_pose(_head) * Vector3(0,0.14,0)
	var reach := wrist.basis.y
	var near := wrist.origin + reach * clampf((head - wrist.origin).dot(reach), 0.04, 0.51)
	weight = maxf(weight, 1.0 - smoothstep(0.30, 0.51, head.distance_to(near)))
	if weight <= 0.0:
		return
	# Keep the lead hand higher so the two sets of blades read separately.
	var aim := Vector3(-0.11 * side, 0.13 + 0.23 * side, 1.0).normalized()
	var down := Vector3(side * 0.46, -0.88, 0.26 + 0.20 * side).normalized()
	var turn := Quaternion((elbow.origin - upper.origin).normalized(), down)
	var curl := Quaternion((wrist.origin - elbow.origin).normalized(), aim)
	var across := aim.cross(Vector3.UP).normalized()
	upper.basis = upper.basis.slerp(Basis(turn) * upper.basis, weight)
	sk.set_bone_global_pose(ids.x, upper)
	_set_basis(sk, ids.y, elbow.basis.slerp(Basis(curl) * elbow.basis, weight))
	_set_basis(sk, ids.z, wrist.basis.slerp(Basis(across, aim, across.cross(aim)), weight))

## Swing the handle out around the wrist before fitting the supporting
## hand. The nearer end of a long pole can be the butt during a lunge.
func _clear_shaft(sk: Skeleton3D) -> void:
	if not sk.has_meta("brim"):
		return
	var hand := sk.get_bone_global_pose(_right.z)
	var brim := sk.get_bone_global_pose(_head) * Vector3(0,0.175,-0.012)
	var to_hat := brim - hand.origin
	# At the top of a rising cut the grip itself can reach the brim.
	# Extend the arm before turning the shaft, keeping both hands on it.
	if to_hat.length() < 0.435:
		var target := brim - to_hat.normalized() * 0.435
		_reach(sk, _right, target, hand.basis, Vector3(-0.7,-1,0), 1.0)
		hand = sk.get_bone_global_pose(_right.z)
		to_hat = brim - hand.origin
	var axis := hand.basis.z
	if axis.dot(to_hat) < 0.0:
		if not kind in Looks.POLE:
			return
		axis = -axis
	var radius := 0.44
	var distance := axis.cross(to_hat).length()
	if distance >= radius:
		return
	var turn := to_hat.cross(axis)
	if turn.is_zero_approx():
		turn = hand.basis.x
	turn = turn.normalized()
	var angle := asin(clampf(radius / to_hat.length(), 0, 1)) - axis.angle_to(to_hat)
	_set_basis(sk, _right.z, Basis(turn, angle) * hand.basis)

## Keep the right fist aligned with the shaft. The left hand slides to a
## reachable point and releases on wide one-handed swings.
func _pole(sk: Skeleton3D, weight: float, clip: String) -> float:
	var right := sk.get_bone_global_pose(_right.z)
	if weight > 0.0:
		var rot := Quaternion(right.basis.z.normalized(), READY_AIM.normalized())
		right.basis = right.basis.slerp(Basis(rot) * right.basis, weight)
		sk.set_bone_global_pose(_right.z, right)
	var start := right * PALM_R
	var axis := right.basis.z.normalized()
	var upper := sk.get_bone_global_pose(_left.x)
	var elbow := sk.get_bone_global_pose(_left.y)
	var wrist := sk.get_bone_global_pose(_left.z)
	var ahead := clip.begins_with("Spear_Thrust") or clip in READY
	# Use the front section for a two-handed thrust. For an extended
	# lunge the right hand leads, so the left supports the butt instead.
	var gap := clampf((upper.origin - start).dot(axis), 0.30, 0.66) if ahead else -0.42
	var grip := start + axis * gap
	var z := -axis if ahead else axis
	var y := (grip - upper.origin).slide(z).normalized()
	if y.is_zero_approx():
		return 0.0
	var basis := Basis(y.cross(z), y, z)
	var delta := grip - basis * PALM_L - upper.origin
	var a := upper.origin.distance_to(elbow.origin)
	var b := elbow.origin.distance_to(wrist.origin)
	var blend := 1.0 - smoothstep(a + b - 0.01, a + b + 0.08, delta.length())
	if blend <= 0.0:
		return 0.0
	var dist := clampf(delta.length(), absf(a - b) + 0.001, a + b - 0.001)
	var dir := delta.normalized()
	var along := (a * a + dist * dist - b * b) / (2.0 * dist)
	var bend := Vector3(0.6, -1.0, -0.3).slide(dir).normalized()
	var to_elbow := dir * along + bend * sqrt(maxf(0.0, a * a - along * along))
	var top := Quaternion((elbow.origin - upper.origin).normalized(), to_elbow.normalized())
	var low := Quaternion((wrist.origin - elbow.origin).normalized(), (dir * dist - to_elbow).normalized())
	upper.basis = upper.basis.slerp(Basis(top) * upper.basis, blend)
	sk.set_bone_global_pose(_left.x, upper)
	_set_basis(sk, _left.y, elbow.basis.slerp(Basis(low) * elbow.basis, blend))
	_set_basis(sk, _left.z, wrist.basis.slerp(basis, blend))
	return blend

## The archer: bow arm straight out at the mark, string hand drawn back to
## the jaw, then let go. `pull` runs 0 -> 1 up to the clip's impact.
func _draw(sk: Skeleton3D, clip: String) -> void:
	var pull := 0.0
	var follow := 0.0
	var on := hold >= 0.0
	if on:
		pull = clampf(hold, 0.0, 1.0)
		_held_pull = pull
	elif clip in SHOOT and player.is_playing():
		var t := player.current_animation_position
		var at: float = WuxiaBody.IMPACT.get(clip, player.current_animation_length * 0.45)
		on = t < at + 0.3
		if t >= at:
			# The fingers remain by the jaw while the string springs forward.
			follow = 1.0 - smoothstep(at + 0.08, at + 0.33, t)
			_held_pull = 0.0
		else:
			# Releasing a charged shot starts Bow_Draw at time zero.
			# Keep the tension already on the string until impact.
			pull = lerpf(_held_pull, 1.0, smoothstep(0.0, at * 0.82, t))
	else:
		_held_pull = 0.0
	var dt := get_process_delta_time()
	_aim = move_toward(_aim, 1.0 if on else 0.0, (16.0 if on else 7.0) * dt)
	# Bow_Draw borrows Sword_Idle, whose free arm swings behind the back.
	# Lower the bow into a two-handed ready pose between shots instead.
	var ready := on or clip in SHOOT or clip in READY
	var want := 1.0 if ready else 0.0
	# A shot can start on spawn or immediately after another action. Raise
	# with _aim, but keep both hands attached from the first frame.
	_guard = want if _guard < 0.0 or on else move_toward(_guard, want, (16.0 if ready else 7.0) * dt)
	var weight := smoothstep(0.0, 1.0, _guard)
	if _bow == null:
		_bow = sk.get_node_or_null("WepL/Weapon")
	if _bow == null:
		return
	string(_bow, pull)
	if weight <= 0.0:
		return
	var w := smoothstep(0.0, 1.0, _aim)
	var chest := sk.get_bone_global_pose(_left.x).origin.lerp(sk.get_bone_global_pose(_right.x).origin, 0.5)
	# The torso is turned. Keep the arrow on the drawing side of the face,
	# cant the upper limb clear of the brim and extend the bow arm as we pull.
	var reach := maxf(pull, follow)
	var up := Vector3(1.0, 0.28, 0.0).lerp(Vector3(0.7, 0.71, 0.0), w).normalized()
	var fore := Vector3.BACK
	var grip := Basis(fore.cross(up), fore, up)
	var raised := Vector3(0.0, -0.045 + 0.05 * reach, 0.575 + 0.115 * reach)
	var palm := chest + Vector3(0.025, -0.24, 0.48).lerp(raised, w)
	_reach(sk, _left, palm - grip * PALM_L, grip, Vector3(0.7, -0.7, -0.1), weight)
	# Follow the actual grip even when the bow arm reaches its limit.
	var bow := sk.get_bone_global_pose(_left.z) * _bow.transform
	var nock := bow * Vector3(Looks.BOW_BACK - DRAW * reach, 0, 0)
	var fingers := Vector3(0.62 * reach, 0.0, 1.0).normalized()
	var draw := Basis(fingers.cross(Vector3.UP), fingers, Vector3.UP)
	_reach(sk, _right, nock - draw * PALM_R, draw, Vector3(-1.0, -0.28 + 0.40 * reach, -0.1), weight)

const DRAW := 0.29

## Bend the string of a bow mesh to its nock `pull` (0..1) of the way back, and show the arrow on it.
static func string(bow: MeshInstance3D, pull: float) -> void:
	var nock := Vector3(Looks.BOW_BACK - DRAW * pull, 0, 0)
	for side in 2:
		var part := bow.get_child(side) as MeshInstance3D
		var tip := Vector3(Looks.BOW_BACK - 0.02, Looks.BOW_HALF * (1 - side * 2), 0)
		var run := nock - tip
		var x := run.cross(Vector3.BACK).normalized()
		part.transform = Transform3D(Basis(x, run, x.cross(run.normalized())), tip)
	var arrow := bow.get_child(2) as MeshInstance3D
	arrow.visible = pull > 0.03
	arrow.transform = Transform3D(Basis(Vector3.DOWN, Vector3.RIGHT, Vector3.BACK), nock)

## Two-bone reach: put the wrist at `at` with the hand turned to `basis`.
func _reach(sk: Skeleton3D, ids: Vector3i, at: Vector3, basis: Basis, bend_to: Vector3, blend: float) -> void:
	var upper := sk.get_bone_global_pose(ids.x)
	var elbow := sk.get_bone_global_pose(ids.y)
	var wrist := sk.get_bone_global_pose(ids.z)
	var delta := at - upper.origin
	var a := upper.origin.distance_to(elbow.origin)
	var b := elbow.origin.distance_to(wrist.origin)
	var dist := clampf(delta.length(), absf(a - b) + 0.001, a + b - 0.001)
	var dir := delta.normalized()
	var along := (a * a + dist * dist - b * b) / (2.0 * dist)
	var bend := bend_to.slide(dir).normalized()
	var to_elbow := dir * along + bend * sqrt(maxf(0.0, a * a - along * along))
	var arm := to_elbow.normalized()
	var forearm := (dir * dist - to_elbow).normalized()
	var top: Basis
	var low: Basis
	if kind == "bow":
		# The rig bends about local X. Solve both segments in one elbow
		# plane and share the roll toward the grip with the forearm.
		var hinge := bend.cross(dir).normalized()
		var twist := (hinge + basis.x).slide(forearm).normalized()
		top = Basis(hinge, arm, hinge.cross(arm))
		low = Basis(twist, forearm, twist.cross(forearm))
	else:
		top = Basis(Quaternion((elbow.origin - upper.origin).normalized(), arm)) * upper.basis
		low = Basis(Quaternion((wrist.origin - elbow.origin).normalized(), forearm)) * elbow.basis
	upper.basis = upper.basis.slerp(top, blend)
	sk.set_bone_global_pose(ids.x, upper)
	_set_basis(sk, ids.y, elbow.basis.slerp(low, blend))
	_set_basis(sk, ids.z, wrist.basis.slerp(basis, blend))

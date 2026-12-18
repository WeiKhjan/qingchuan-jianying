extends SkeletonModifier3D
## The UBC rig uses +Y from the wrist to the knuckles and +Z from the
## little finger to the index finger. The palms face opposite local X axes.
const PALM_R := Vector3(-0.033, 0.084, 0.004)
const PALM_L := Vector3(0.033, 0.084, 0.004)
const READY_AIM := Vector3(0.42, 0.2, 0.88)
const READY := ["Sword_Idle", "Idle", "Walk", "Walk_Formal", "Jog_Fwd", "Sprint"]

var kind: String
var player: AnimationPlayer
var _guard := -1.0
var _fingers := {}
var _left: Vector3i
var _right: Vector3i

func _ready() -> void:
	var sk := get_skeleton()
	_left = _arm(sk, "_l")
	_right = _arm(sk, "_r")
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
	var claws := kind == "talon"
	var ready := clip == "Sword_Idle" if claws else clip in READY
	var want := 1.0 if ready else 0.0
	var speed := 7.0 if ready else 16.0
	_guard = want if _guard < 0.0 else move_toward(_guard, want, speed * get_process_delta_time())
	var weight := smoothstep(0.0, 1.0, _guard)
	var close := 1.0
	if claws:
		if weight > 0.0:
			_claw_guard(sk, _right, -1.0, weight)
			_claw_guard(sk, _left, 1.0, weight)
	elif kind != "twin":
		close = _pole(sk, weight, clip)
	for id in _fingers:
		sk.set_bone_pose_rotation(id, sk.get_bone_pose_rotation(id).slerp(_fingers[id], close))

## Raise both forearms for the claw guard. Move the joints so the plates stay
## fixed to the backs of the hands during the blend into and out of attacks.
func _claw_guard(sk: Skeleton3D, ids: Vector3i, side: float, weight: float) -> void:
	var upper := sk.get_bone_global_pose(ids.x)
	var elbow := sk.get_bone_global_pose(ids.y)
	var wrist := sk.get_bone_global_pose(ids.z)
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

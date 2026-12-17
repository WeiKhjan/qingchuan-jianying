extends SkeletonModifier3D
## Travel under a raised weapon. Feet alternate support independently of
## the direction the player faces. The actor remains in charge of motion.

var phase := 0.0
var direction := Vector3.BACK
var length_m := 1.8
var contact := 0.32
var height := 0.12
var pelvis: int
var legs: Array[Vector3i] = []

func _ready() -> void:
	influence = 0.0
	var sk := get_skeleton()
	pelvis = sk.find_bone("pelvis")
	for suffix in ["_l", "_r"]:
		legs.append(Vector3i(sk.find_bone("thigh" + suffix), sk.find_bone("calf" + suffix), sk.find_bone("foot" + suffix)))

## Advance by actual horizontal displacement after collision resolution.
## This also accounts for impact pauses, walls and slow motion.
func travel(local_delta: Vector3, dt: float) -> bool:
	local_delta.y = 0.0
	var dist := local_delta.length()
	if dt <= 0.0 or dist < 0.025 * dt:
		settle(dt)
		return false
	var speed := dist / dt
	var pace := smoothstep(0.5, 6.6, speed)
	var d := local_delta.normalized()
	var blend := 1.0 if influence < 0.05 else 1.0 - exp(-22.0 * dt)
	direction = direction.lerp(d, blend)
	length_m = lerpf(length_m, lerpf(1.0, 2.42, pace), blend)
	contact = lerpf(contact, lerpf(0.48, 0.245, pace), blend)
	height = lerpf(height, lerpf(0.06, 0.20, pace), blend)
	influence = move_toward(influence, 1.0, dt * 8.0)
	var last := phase
	phase = fposmod(phase + dist / length_m, 1.0)
	return phase < last or (last < 0.5 and phase >= 0.5)

func settle(dt: float) -> void:
	influence = move_toward(influence, 0.0, dt * 9.0)

func step_target(p: float, side: float) -> Vector3:
	# During support the ankle moves backward by exactly the distance
	# advanced. On the return stroke the toes lift clear of the ground.
	var swing := clampf((p - contact) / (1.0 - contact), 0.0, 1.0)
	var reach := contact * 0.5 - p + smoothstep(0.0, 1.0, swing)
	var stance := Vector3(0.17 * side, 0.086, -0.071 + 0.115 * side * absf(direction.x))
	var lift := sin(PI * swing)
	return stance + direction * (reach * length_m) + Vector3.UP * (lift * lift * height)

func _process_modification() -> void:
	if influence <= 0.0 or legs.size() != 2:
		return
	var sk := get_skeleton()
	var hip := sk.get_bone_global_pose(pelvis)
	var beat := (phase - contact * 0.5) * TAU
	hip.origin.y = 0.746 - 0.032 * cos(2.0 * beat)
	hip.origin.x = 0.034 * cos(beat)
	hip.origin.z = -0.062
	sk.set_bone_global_pose(pelvis, hip)
	for i in 2:
		var p := fposmod(phase + 0.5 * i, 1.0)
		var side := 1.0 if i == 0 else -1.0
		_leg(sk, legs[i], step_target(p, side), side)

func _leg(sk: Skeleton3D, ids: Vector3i, target: Vector3, side: float) -> void:
	var thigh := sk.get_bone_global_pose(ids.x)
	var shin := sk.get_bone_global_pose(ids.y)
	var ankle := sk.get_bone_global_pose(ids.z)
	var a := shin.origin.distance_to(thigh.origin)
	var b := ankle.origin.distance_to(shin.origin)
	var delta := target - thigh.origin
	var axis := delta.normalized()
	var dist := clampf(delta.length(), absf(a - b) + 0.001, a + b - 0.001)
	var along := (a * a + dist * dist - b * b) / (2.0 * dist)
	# Bend toward the toes, slightly outward, even when retreating.
	var knee_dir := Vector3(side * 0.28, 0, 1).slide(axis).normalized()
	var knee := thigh.origin + axis * along + knee_dir * sqrt(maxf(0, a * a - along * along))
	var foot := thigh.origin + axis * dist
	var upper := (shin.origin - thigh.origin).normalized()
	var lower := (ankle.origin - shin.origin).normalized()
	thigh.basis = Basis(Quaternion(upper, (knee - thigh.origin).normalized())) * thigh.basis
	shin.basis = Basis(Quaternion(lower, (foot - knee).normalized())) * shin.basis
	shin.origin = knee
	ankle.origin = foot
	ankle.basis = Basis(Vector3.UP, side * 0.21 + direction.x * 0.18) * sk.get_bone_global_rest(ids.z).basis
	sk.set_bone_global_pose(ids.x, thigh)
	sk.set_bone_global_pose(ids.y, shin)
	sk.set_bone_global_pose(ids.z, ankle)

class_name BodyLife
extends SkeletonModifier3D
## The small movements that make a figure look alive, laid over whatever clip is
## playing: breathing, a slow shift of weight, the head and shoulders turning to
## watch something, and the trunk bending into a run, a turn or a blow.

const LOOK := [["spine_02", 0.14], ["spine_03", 0.18], ["neck_01", 0.26], ["Head", 0.42]]
const BEND := [["spine_01", 0.3], ["spine_02", 0.35], ["spine_03", 0.35]]

var amount := 1.0          # 0 = leave the clip alone (rolling, lying on the ground)
var counter_reach := 0.0
var _reach := 0.0
var breath := 1.0          # how hard the figure breathes: 1 at rest, about 2 in a fight
var bend_to := Vector3.ZERO  # x: forward lean, z: roll to the side (radians); the owner sets this
var bend := Vector3.ZERO
var _bv := Vector3.ZERO
var _amt := 1.0
var _look_on := false
var _look_pt := Vector3.ZERO
var _yaw := 0.0
var _pitch := 0.0
var _t := randf() * 20.0
var _br := 1.0
var _ids := {}

## Turn the head towards a point in the world; on = false lets it drift back.
func watch(pt: Vector3, on := true) -> void:
	_look_pt = pt
	_look_on = on

## A sudden shove of the trunk that springs back (a blow thrown, a hard stop).
func nudge(v: Vector3) -> void:
	_bv += v * 14.0

func _id(sk: Skeleton3D, n: String) -> int:
	if not _ids.has(n):
		_ids[n] = sk.find_bone(n)
	return _ids[n]

func _turn(sk: Skeleton3D, n: String, q: Basis) -> void:
	var b := _id(sk, n)
	if b < 0:
		return
	var g := sk.get_bone_global_pose(b)
	g.basis = q * g.basis
	sk.set_bone_global_pose(b, g)

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var dt := minf(0.05, get_process_delta_time())
	_amt = move_toward(_amt, amount, dt * 5.0)
	_br = lerpf(_br, breath, 1.0 - exp(-dt * 1.2))
	_t += dt * (0.75 + 0.5 * _br)
	# the trunk springs towards the lean it was asked for
	_bv += ((bend_to - bend) * 120.0 - _bv * 15.0) * dt
	bend += _bv * dt
	bend.x = clampf(bend.x, -0.5, 0.6)
	bend.z = clampf(bend.z, -0.5, 0.5)
	var want_yaw := 0.0
	var want_pitch := 0.0
	if _look_on and _amt > 0.01:
		var hb := _id(sk, "Head")
		if hb >= 0:
			var d: Vector3 = sk.global_transform.affine_inverse() * _look_pt - sk.get_bone_global_pose(hb).origin
			var flat := Vector2(d.x, d.z).length()
			var y := atan2(d.x, d.z)
			if flat > 0.4 and absf(y) < 2.1:      # nobody cranes to look straight behind
				want_yaw = clampf(y, -1.15, 1.15)
				want_pitch = clampf(-atan2(d.y, flat), -0.45, 0.5)
	var k := 1.0 - exp(-dt * 7.0)
	_yaw = lerpf(_yaw, want_yaw, k)
	_pitch = lerpf(_pitch, want_pitch, k)
	if _amt < 0.005:
		return
	var a := _amt
	# breathing lifts the chest and tips the head back a touch; the weight drifts from foot to foot
	var b := sin(_t * 2.1)
	var sway := sin(_t * 0.63) * 0.016
	var bx := -b * 0.014 * (0.6 + 0.4 * _br)
	for c in BEND:
		var w: float = c[1]
		var q := Basis(Vector3.RIGHT, (bend.x * 0.6 + bx) * w * a) * Basis(Vector3.BACK, (bend.z * 0.6 + sway) * w * a)
		_turn(sk, c[0], q)
	_turn(sk, "clavicle_l", Basis(Vector3.BACK, -b * 0.022 * _br * a))
	_turn(sk, "clavicle_r", Basis(Vector3.BACK, b * 0.022 * _br * a))
	if counter_reach > 0.0 or _reach > 0.0:
		_reach = move_toward(_reach, counter_reach, dt * 3.8)
		_turn(sk, "spine_02", Basis(Vector3.RIGHT, 0.17 * _reach))
		_turn(sk, "upperarm_r", Basis(Vector3.RIGHT, -0.78 * _reach))
		_turn(sk, "lowerarm_r", Basis(Vector3.RIGHT, -0.32 * _reach))
		_turn(sk, "hand_r", Basis(Vector3.RIGHT, 0.37 * _reach))
	if absf(_yaw) > 0.002 or absf(_pitch) > 0.002 or absf(bx) > 0.0:
		var side := Basis(Vector3.UP, _yaw) * Vector3.RIGHT
		for c in LOOK:
			var w2: float = c[1]
			var q2 := Basis(Vector3.UP, _yaw * w2 * a)
			if c[0] == "neck_01" or c[0] == "Head":
				q2 = Basis(side, (_pitch * 0.5 - bx * 0.6) * a) * q2
			_turn(sk, c[0], q2)

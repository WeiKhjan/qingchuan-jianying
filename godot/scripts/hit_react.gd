class_name HitReact
extends SkeletonModifier3D
## Bends the spine, neck and head away from a blow and springs them back,
## on top of whatever clip is playing. Call kick() when the body is struck.

const CHAIN := [["spine_01", 0.16], ["spine_02", 0.26], ["spine_03", 0.26], ["neck_01", 0.3], ["Head", 0.42]]
const STIFF := 170.0
const DAMP := 13.0

var bend := Vector3.ZERO   # axis times angle, in the skeleton's own space
var vel := Vector3.ZERO
var _ids: Array = []

## dir: the way the blow travels (world space). strength: the peak lean, in radians.
func kick(dir: Vector3, strength: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var local := sk.global_transform.basis.inverse() * dir
	local.y = 0.0
	if local.length() < 0.01:
		return
	vel += Vector3.UP.cross(local.normalized()) * strength * 22.0

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var dt := minf(0.05, get_process_delta_time())
	vel += (-bend * STIFF - vel * DAMP) * dt
	bend += vel * dt
	var a := bend.length()
	if a < 0.003:
		return
	a = minf(a, 0.9)
	if _ids.is_empty():
		for c in CHAIN:
			_ids.append(sk.find_bone(c[0]))
	var axis := bend.normalized()
	for i in CHAIN.size():
		var b: int = _ids[i]
		if b < 0:
			continue
		var g := sk.get_bone_global_pose(b)
		g.basis = Basis(axis, a * float(CHAIN[i][1])) * g.basis
		sk.set_bone_global_pose(b, g)

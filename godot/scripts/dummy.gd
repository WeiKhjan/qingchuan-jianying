class_name TrainingDummy
extends Actor
## The wooden practice post in 青川镇: stands still, shows the damage it takes
## and mends itself, so sword swings can be tried before enemies are ported.

var _mesh: MeshInstance3D
var _mend := 0.0

func _ready() -> void:
	team = "foe"
	add_to_group("dummies")
	max_hp = 400
	hp = max_hp
	hit_radius = 0.4
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.35
	sh.height = 2.0
	cs.shape = sh
	cs.position.y = 1.0
	add_child(cs)
	var b := Kit.Batch.new()
	b.box("stone", Vector3(0, 0.1, 0), Vector3(0.9, 0.2, 0.9))
	b.cyl("wood_old", Vector3(0, 0.2, 0), 0.16, 1.75, 10)
	for a in [[1.35, 0.5], [1.35, -0.5], [1.0, 0.0]]:
		b.box("wood_old", Vector3(0, a[0], 0) + Basis(Vector3.UP, a[1]) * Vector3(0, 0, 0.28), Vector3(0.07, 0.07, 0.55), Basis(Vector3.UP, a[1]))
	b.box("wood_old", Vector3(0, 0.5, 0.25), Vector3(0.08, 0.5, 0.08), Basis(Vector3.RIGHT, 0.5))
	_mesh = b.instance(self, "Dummy")

func _physics_process(dt: float) -> void:
	tick_actor(dt)
	if hp < max_hp:
		_mend += dt
		if _mend > 4.0:
			hp = max_hp
			dead = false

func _on_hurt(amount: int, from: Node3D) -> void:
	_mend = 0.0
	Fx.number(get_parent(), global_position + Vector3(0, 2.1, 0), str(amount))
	# Rock away from the blow and settle.
	var away := Vector3.FORWARD
	if from:
		away = global_position - from.global_position
		away.y = 0.0
		away = away.normalized()
	var axis := Vector3.UP.cross(away).normalized()
	if axis.length() < 0.5:
		axis = Vector3.RIGHT
	var tw := create_tween()
	tw.tween_property(_mesh, "quaternion", Quaternion(axis, 0.16), 0.06)
	tw.tween_property(_mesh, "quaternion", Quaternion(axis, -0.07), 0.12)
	tw.tween_property(_mesh, "quaternion", Quaternion.IDENTITY, 0.16)

func _on_died() -> void:
	# A practice post never stays down.
	dead = false
	hp = max_hp
	Fx.number(get_parent(), global_position + Vector3(0, 2.5, 0), "破", Color(1.0, 0.8, 0.3))

class_name TrainingDummy
extends Enemy
## The wooden practice post in 青川镇. It takes every blow and art the way a foe does
## (numbers, sparks, the pause on a hit, statuses, lock-on), but it stands where it stands,
## never strikes back, and mends itself once it is left alone. It is not one of
## World.enemies: nothing that counts foes counts it (see World.foes and World.targets).

const MEND := 4.0
var _mend := 0.0
var _home := Vector3.INF
var _rock: Tween

func _ready() -> void:
	team = "foe"
	kind = "post"
	uk = "post"
	d = {"n": "木桩", "hp": 400, "xp": 0, "atks": []}
	add_to_group("dummies")
	hit_radius = 0.4
	sgm = 1e9
	born = 0.0
	_fresh()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.35
	sh.height = 2.0
	cs.shape = sh
	cs.position.y = 1.0
	add_child(cs)
	body = Node3D.new()
	add_child(body)
	var b := Kit.Batch.new()
	b.box("stone", Vector3(0, 0.1, 0), Vector3(0.9, 0.2, 0.9))
	b.cyl("wood_old", Vector3(0, 0.2, 0), 0.16, 1.75, 10)
	for arm in [[1.35, 0.5], [1.35, -0.5], [1.0, 0.0]]:
		b.box("wood_old", Vector3(0, arm[0], 0) + Basis(Vector3.UP, arm[1]) * Vector3(0, 0, 0.28), Vector3(0.07, 0.07, 0.55), Basis(Vector3.UP, arm[1]))
	b.box("wood_old", Vector3(0, 0.5, 0.25), Vector3(0.08, 0.5, 0.08), Basis(Vector3.RIGHT, 0.5))
	b.instance(body, "Dummy")
	_bar()

## Whole again, and as tough as it takes to stand a round of blows from this hero.
func _fresh() -> void:
	max_hp = maxi(400, Game.attack() * 25)
	hp = max_hp
	_mend = 0.0

func _physics_process(dt: float) -> void:
	var W = Game.world
	if W == null or W.frozen():
		return
	if _home == Vector3.INF:
		_home = global_position
	global_position = _home                # an art may pull or throw a foe, but not this
	kvel = Vector3.ZERO
	velocity = Vector3.ZERO
	hook = {}
	stun = 0.0
	sg = 0.0
	dazed = 0.0
	down = 0.0
	dt *= W.time_scale()
	if _flash_t > 0.0:
		_flash_t -= dt
		if _flash_t <= 0.0:
			for m in _meshes:
				if is_instance_valid(m):
					(m as MeshInstance3D).material_overlay = _fx_mat()
	mark_t -= dt
	if mark_t <= 0.0:
		mark = 0
	_fx_tick(dt)
	var hf := clampf(float(hp) / max_hp, 0.0, 1.0)
	_lag = hf if _lag < hf else maxf(hf, _lag - dt * 0.45)
	bar_fg.region_rect = Rect2(0, 0, BAR_W * hf, BAR_H)
	bar_lag.region_rect = Rect2(0, 0, BAR_W * _lag, BAR_H)
	if bar_fg.visible:
		_mend += dt
		if _mend > MEND:
			_fresh()
			for s in [bar_bg, bar_fg, bar_lag]:
				s.visible = false

func hit(dmg: float, kb: float, dir: Vector3, heavy: bool, pb := 1.0, o := {}) -> int:
	_mend = 0.0
	return super(dmg, kb, dir, heavy, pb, o)

## It rocks away from the blow and settles.
func _flinch(dir: Vector3, heavy: bool) -> void:
	super(dir, heavy)
	if _lean:
		_lean.kill()
	var axis := Vector3.UP.cross(global_transform.basis.inverse() * dir).normalized()
	if axis.length() < 0.5:
		axis = Vector3.RIGHT
	var k := 0.22 if heavy else 0.14
	if _rock:
		_rock.kill()
	_rock = create_tween()
	_rock.tween_property(body, "quaternion", Quaternion(axis, k), 0.05)
	_rock.tween_property(body, "quaternion", Quaternion(axis, -k * 0.45), 0.12)
	_rock.tween_property(body, "quaternion", Quaternion.IDENTITY, 0.16)

func _interrupt() -> void:
	pass

func bleeds() -> bool:
	return false

func floors() -> bool:
	return false

## Beaten down: a practice post never stays down (World.kill_enemy asks this instead of a death).
func die() -> void:
	dead = false
	_fresh()
	Fx.number(Game.world, global_position + Vector3(0, 2.5, 0), "破", Color(1.0, 0.8, 0.3))

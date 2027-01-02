class_name Pillars
extends Node3D
## 石柱: three stone pillars stand round the ground where a story boss is fought. They stop blades
## and arrows, and a boss that charges into one breaks it and is left reeling. None grows back
## before the fight is over.

const T := preload("res://scripts/boss_tactics.gd")
const HIGH := 2.7
var W
var stones: Array[StaticBody3D] = []
var centre := Vector3.ZERO
var _ghosts := {}         # the see-through twin of each kind of stone

static func raise(world, c: Vector3) -> Pillars:
	var p := Pillars.new()
	p.W = world
	p.centre = c
	world.add_child(p)
	for an: float in T.PILLARS:
		var at := c + Vector3(sin(an), 0, cos(an)) * T.PILLAR_OUT
		if world.ways.inside(at) and not world.ways.solid_at(at, T.PILLAR_R + 0.9) and at.distance_to(world.hero.global_position) > 2.0:
			p._stand(at)
	world.ways.forget()
	return p

func _stand(at: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = Game.L_WORLD
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = T.PILLAR_R
	sh.height = HIGH
	cs.shape = sh
	cs.position.y = HIGH * 0.5
	sb.add_child(cs)
	for part in [[0.92, 0.95, 0.26, 0.13, "stone"], [0.62, 0.7, HIGH - 0.5, 0.26 + (HIGH - 0.5) * 0.5, "stone_blocks"], [0.86, 0.76, 0.24, HIGH - 0.12, "stone"]]:
		var m := CylinderMesh.new()
		m.top_radius = part[0]
		m.bottom_radius = part[1]
		m.height = part[2]
		m.radial_segments = 14
		m.rings = 1
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = Kit.mat(part[4])
		mi.set_meta("kind", part[4])
		mi.position.y = part[3]
		sb.add_child(mi)
	add_child(sb)
	sb.global_position = Vector3(at.x, 0, at.z)
	stones.append(sb)
	var cam: Camera3D = W.get_viewport().get_camera_3d()
	if cam and cam.get_parent() is SpringArm3D:
		cam.get_parent().add_excluded_object(sb.get_rid())      # the camera looks through it and is not pushed in
	Fx.dust(W, at, 8, Color(0.62, 0.58, 0.5), 1.2)

func _ghost(kind: String) -> Material:
	if not _ghosts.has(kind):
		var m := Kit.mat(kind)
		if m is BaseMaterial3D:
			m = m.duplicate()
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color.a = 0.22
		_ghosts[kind] = m
	return _ghosts[kind]

## One that comes between the camera and the hero, or looms close to the camera, is seen through.
func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(W.hero):
		return
	var a := Vector2(cam.global_position.x, cam.global_position.z)
	var b := Vector2(W.hero.global_position.x, W.hero.global_position.z)
	var to := (b - a).normalized()
	for s in stones:
		var q := Vector2(s.global_position.x, s.global_position.z)
		var along := (q - a).dot(to)
		var hides := (along > -1.0 and along < a.distance_to(b) - 0.4 and absf((q - a).cross(to)) < 2.2) or a.distance_to(q) < 5.5
		if s.get_meta("ghost", false) == hides:
			continue
		s.set_meta("ghost", hides)
		for mi in s.get_children():
			if mi is MeshInstance3D:
				var kind: String = mi.get_meta("kind")
				mi.material_override = _ghost(kind) if hides else Kit.mat(kind)

func _near(p: Vector3, r: float) -> StaticBody3D:
	for s in stones:
		if Vector2(s.global_position.x - p.x, s.global_position.z - p.z).length() < T.PILLAR_R + r:
			return s
	return null

## Something came into one of them: it goes down in pieces. True when there was one.
func struck(p: Vector3, r: float) -> bool:
	var s := _near(p, r)
	if s == null:
		return false
	_break(s)
	return true

## Is it one of these that stands between a and b?
func between(a: Vector3, b: Vector3) -> bool:
	for s in stones:
		var q := Vector2(s.global_position.x, s.global_position.z)
		var near := Geometry2D.get_closest_point_to_segment(q, Vector2(a.x, a.z), Vector2(b.x, b.z))
		if near.distance_to(q) < T.PILLAR_R + 0.1:
			return true
	return false

func _break(s: StaticBody3D) -> void:
	stones.erase(s)
	var at := s.global_position
	s.collision_layer = 0
	s.queue_free()
	ElemFx.stones(W, at + Vector3(0, 0.8, 0), 18, 2.4)
	Fx.dust(W, at, 14, Color(0.62, 0.58, 0.5), 1.8)
	Fx.ring(W, at, 2.6, Color(0.85, 0.8, 0.7), 0.35)
	W.ways.forget()

## The fight is over: what still stands sinks away.
func clear() -> void:
	for s in stones:
		s.collision_layer = 0
		Fx.dust(W, s.global_position, 6, Color(0.62, 0.58, 0.5), 1.2)
		var t := s.create_tween()
		t.tween_property(s, "position:y", -HIGH - 0.3, 0.9).set_ease(Tween.EASE_IN)
	stones.clear()
	W.ways.forget()
	var gone := create_tween()
	gone.tween_interval(1.0)
	gone.tween_callback(queue_free)

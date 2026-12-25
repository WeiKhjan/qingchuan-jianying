class_name Stroller
extends Node3D
## Someone with errands of their own: walks between a few places in town, stops a while at
## each, and waits for the hero to pass rather than walking through them. Nobody to talk to,
## and nothing to bump into.

const PACE := 1.1          # metres a second the walk clip covers at full size

var body: Node3D
var anim: AnimationPlayer
var life: BodyLife
var stops: Array = []      # [position, seconds to stay, clip while there, yaw while there]
var at := 0
var rest := 0.0
var size := 1.0
var rate := 1.0
var _clip := ""

static func create(id: String, outfit: Dictionary, route: Array, scale := 1.0, pace := 1.0) -> Stroller:
	var s := Stroller.new()
	s.name = "Stroller_" + id
	s.size = scale
	s.rate = pace
	s.stops = route
	s.body = WuxiaBody.create(outfit)
	s.body.scale = Vector3.ONE * scale
	s.add_child(s.body)
	var sk := s.body.find_child("Skeleton3D", true, false)
	if sk:
		s.life = BodyLife.new()
		sk.add_child(s.life)
	s.anim = s.body.find_child("AnimationPlayer", true, false)
	Fx.contact_shadow(s, 0.62 * scale)
	s.at = hash(id) % route.size()
	s.position = route[s.at][0]
	s.rotation.y = float(route[s.at][3])
	s.rest = float(route[s.at][1]) * (float(hash(id + "r") % 100) / 100.0)
	s._play(str(route[s.at][2]))
	return s

func _play(clip: String, speed := 1.0) -> void:
	if anim == null or not anim.has_animation(clip):
		return
	if clip != _clip:
		_clip = clip
		anim.play(clip, 0.3, speed)
	anim.speed_scale = 1.0

func _process(dt: float) -> void:
	var W = Game.world
	var hero: Node3D = W.hero if W else null
	var near := 99.0
	if hero and is_instance_valid(hero):
		var to: Vector3 = hero.global_position - global_position
		to.y = 0.0
		near = to.length()
		if life:
			life.watch(hero.global_position + Vector3(0, 1.5, 0), near < 7.0)
	if rest > 0.0:
		rest -= dt
		var stop: Array = stops[at]
		rotation.y = lerp_angle(rotation.y, float(stop[3]), minf(1.0, dt * 4.0))
		_play(str(stop[2]))
		if rest <= 0.0:
			at = (at + 1) % stops.size()
		return
	var goal: Vector3 = stops[at][0]
	var d := goal - position
	d.y = 0.0
	var left := d.length()
	if left < 0.12:
		rest = float(stops[at][1]) * randf_range(0.8, 1.3)
		if rest <= 0.0:
			at = (at + 1) % stops.size()      # only a corner of the way
		return
	# The hero is in the way: wait for them to move on.
	if hero and near < 1.5 and d.dot(hero.global_position - global_position) > 0.0:
		_play("Idle")
		return
	rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), minf(1.0, dt * 5.0))
	var facing := Vector3(sin(rotation.y), 0, cos(rotation.y))
	position += facing * minf(left, PACE * size * rate * dt)
	_play("Walk", rate)

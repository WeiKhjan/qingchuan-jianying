class_name Npc
extends Node3D
## Someone to talk to: a dressed body, a name, and the conversation that
## opens when the hero speaks to them (a key into story.gd).

var npc_id := ""
var display_name := ""
var dlg := ""
var mark := Callable()      # returns true while this person has something new to say
var body: Node3D
var anim: AnimationPlayer
var _label: Label3D
var _mark: Label3D
var _h := 2.15
var life: BodyLife
var home_clip := "Idle"
var _home_yaw := 0.0
var _turn: Tween
var _phase := 0.0

static func create(id: String, nm: String, dlg_key: String, outfit: Dictionary, clip := "Idle", scale := 1.0) -> Npc:
	var n := Npc.new()
	n.npc_id = id
	n.display_name = nm
	n.dlg = dlg_key
	n.name = "Npc_" + id
	n.body = WuxiaBody.create(outfit)
	n.body.scale = Vector3.ONE * scale
	n.add_child(n.body)
	n._h = 2.15 * scale
	var sk := n.body.find_child("Skeleton3D", true, false)
	if sk:
		n.life = BodyLife.new()
		sk.add_child(n.life)
	n.anim = n.body.find_child("AnimationPlayer", true, false)
	if n.anim and n.anim.has_animation(clip):
		n.home_clip = clip
		n._phase = float(hash(id) % 101) / 101.0
		n.anim.play(clip)
		n.anim.seek(n._phase * n.anim.get_animation(clip).length)
	var sb := StaticBody3D.new()
	sb.collision_layer = Game.L_WORLD
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.3
	sh.height = 1.8
	cs.shape = sh
	cs.position.y = 0.9
	sb.add_child(cs)
	n.add_child(sb)
	Fx.contact_shadow(n, 0.62 * scale)
	n._label = _text(nm, 64, Color(1.0, 0.92, 0.72))
	n._label.position = Vector3(0, n._h, 0)
	n._label.visible = false
	n.add_child(n._label)
	n._mark = _text("！", 110, Color(1.0, 0.8, 0.25))
	n._mark.position = Vector3(0, n._h + 0.35, 0)
	n._mark.visible = false
	n.add_child(n._mark)
	return n

static func _text(t: String, size: int, col: Color) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = Fx.font()
	l.font_size = size
	l.pixel_size = 0.003
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = false
	l.modulate = col
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 0.8)
	return l

func set_highlight(on: bool) -> void:
	if on:
		var cam := get_viewport().get_camera_3d()
		if cam:
			var dist := cam.global_position.distance_to(_label.global_position)
			_label.pixel_size = minf(0.003, 0.00048 * dist)
			on = dist > 2.6
		_label.font = ThemeDB.fallback_font
	_label.visible = on

## Shows a bobbing "！" while there is something new to hear.
func tick_mark(now: float) -> void:
	var on: bool = mark.is_valid() and mark.call()
	# people's eyes follow the hero as he walks by
	var W = Game.world
	if life and W and W.hero:
		var hp: Vector3 = W.hero.global_position
		if npc_id == "qian":
			# Check the stock between customers. Ease back to idle before greeting.
			var cycle := fposmod(now, 7.6)
			var working := hp.distance_squared_to(global_position) > 12.25 and anim.current_animation == home_clip
			life.counter_reach = smoothstep(0.0,0.7,cycle) * (1.0-smoothstep(1.2,2.1,cycle)) if working else 0.0
		if npc_id == "qian" and life.counter_reach > 0.2:
			life.watch(global_position + global_basis * Vector3(-0.31,0.98,0.73))
		elif hp.distance_squared_to(global_position) < 64.0:
			life.watch(hp + Vector3(0, 1.5, 0))
		else:
			# Occasional glances along the street between longer rests.
			var t := now * 0.68 + TAU * _phase
			var glance := Vector3(sin(t * 0.53) * 2.3, 1.55, 3.0)
			life.watch(global_position + global_basis * glance, sin(t) > 0.62 and home_clip == "Idle")
	_mark.visible = on and not _label.visible
	if on:
		_mark.position.y = _h + 0.35 + sin(now * 4.0) * 0.06

## Turn to face whoever is talking.
func face_to(to: Node3D) -> void:
	var d := to.global_position - global_position
	_home_yaw = rotation.y
	_turn_towards(atan2(d.x, d.z), 0.25)
	if anim and anim.has_animation("Idle_Talking"):
		anim.play("Idle_Talking", 0.3)

func _turn_towards(angle: float, seconds: float) -> void:
	if _turn and _turn.is_valid():
		_turn.kill()
	_turn = create_tween().set_trans(Tween.TRANS_SINE)
	_turn.tween_property(self, "rotation:y", lerp_angle(rotation.y, angle, 1.0), seconds)

func resume_idle() -> void:
	_turn_towards(_home_yaw, 0.65)
	if anim and anim.has_animation(home_clip):
		anim.play(home_clip, 0.42)

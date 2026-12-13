class_name Npc
extends Node3D
## A townsperson: a dressed body, a name and something to say.
## Story dialogue will hang off npc_id once the story is ported.

var npc_id := ""
var display_name := ""
var line := ""
var body: Node3D
var anim: AnimationPlayer
var _label: Label3D

static func create(id: String, nm: String, say: String, outfit: Dictionary, clip: String) -> Npc:
	var n := Npc.new()
	n.npc_id = id
	n.display_name = nm
	n.line = say
	n.name = "Npc_" + id
	n.body = WuxiaBody.create(outfit)
	n.add_child(n.body)
	n.anim = n.body.find_child("AnimationPlayer", true, false)
	if n.anim and n.anim.has_animation(clip):
		n.anim.play(clip)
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
	n._label = Label3D.new()
	n._label.text = nm
	n._label.font = load("res://assets/fonts/MaShanZheng-Regular.ttf")
	n._label.font_size = 64
	n._label.pixel_size = 0.004
	n._label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	n._label.no_depth_test = true
	n._label.modulate = Color(1.0, 0.92, 0.72)
	n._label.outline_size = 12
	n._label.outline_modulate = Color(0, 0, 0, 0.8)
	n._label.position = Vector3(0, 2.15, 0)
	n._label.visible = false
	n.add_child(n._label)
	return n

func set_highlight(on: bool) -> void:
	if _label.visible != on:
		_label.visible = on

## Turn to face whoever is talking, then speak.
func talk(to: Node3D) -> void:
	var d := to.global_position - global_position
	var tw := create_tween()
	tw.tween_property(self, "rotation:y", lerp_angle(rotation.y, atan2(d.x, d.z), 1.0), 0.25)
	if anim and anim.has_animation("Idle_Talking"):
		anim.play("Idle_Talking", 0.3)
	Game.say(display_name + "：" + line)

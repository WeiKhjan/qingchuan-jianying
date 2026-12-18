extends Node3D
## Use the live skeleton and attachments so a bad grip fails even if the
## animation clock still reaches its expected marker.

const HERO := preload("res://scripts/hero.gd")
const GEAR := ["w0", "w3", "w6", "w8", "w10", "w12", "w15", "w16"]
var checks := 0
var failures := 0
var sk: Skeleton3D
var ap: AnimationPlayer
var right: MeshInstance3D
var left: MeshInstance3D
var offhand: BoneAttachment3D

func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(why)

func _pose(clip: String, time: float) -> void:
	ap.play(clip, 0.0, 0.0)
	ap.seek(time, true)
	for i in 12:
		await get_tree().process_frame

func _fit(wep: MeshInstance3D, claws: bool, hand: String) -> void:
	var socket := wep.get_parent() as BoneAttachment3D
	check(socket.bone_name == "hand_" + hand, "Attached to " + hand)
	var t := wep.transform
	var dir := t.basis.y
	var knuckles := sk.get_bone_rest(sk.find_bone("middle_01_" + hand)).origin
	var width := sk.get_bone_rest(sk.find_bone("index_01_" + hand)).origin - sk.get_bone_rest(sk.find_bone("pinky_01_" + hand)).origin
	if claws:
		check(dir.dot(knuckles.normalized()) > 0.975, "Claws project past knuckles " + hand)
		var thumb := sk.get_bone_rest(sk.find_bone("thumb_01_" + hand)).origin
		var plate := t * Vector3(0, 0.02, 0.035)
		check(plate.x * signf(thumb.x) < -0.015, "Plate on back of hand " + hand)
	else:
		check(dir.dot(width.normalized()) > 0.95, "Handle crosses palm " + hand)
		var palm := Vector3(-0.033 if hand == "r" else 0.033, 0.084, 0.004)
		check((palm - t.origin).slide(dir).length() < 0.01, "Handle in closed fist " + hand)

func _shaft(clip: String) -> void:
	var palm := offhand.global_transform * Vector3(0.033, 0.084, 0.004)
	var error := (palm - right.global_position).slide(right.global_basis.y.normalized()).length()
	check(error < 0.035, "Left hand on shaft " + clip)

func _ready() -> void:
	for id in GEAR:
		Game.state.eq.wep = id
		var family := Game.wc_cur()
		var body := Looks.body(Looks.hero_look())
		add_child(body)
		sk = body.find_child("Skeleton3D", true, false)
		ap = body.find_child("AnimationPlayer", true, false)
		body.find_child("BodyLife", true, false).active = false
		right = sk.get_node("WepR/Weapon")
		left = sk.get_node_or_null("WepL/Weapon")
		var claw := family == "talon"
		check((left != null) == (claw or family == "twin"), "Offhand " + id)
		_fit(right, claw, "r")
		if left:
			_fit(left, claw, "l")
		if family in Looks.POLE:
			offhand = BoneAttachment3D.new()
			offhand.bone_name = "hand_l"
			sk.add_child(offhand)
		await _pose("Sword_Idle", 0.2)
		check(right.global_basis.y.z > 0.5, "Ready direction " + id)
		if claw:
			check(left.global_basis.y.z > 0.9 and right.global_basis.y.z > 0.9, "Raised claws " + id)
		if family in Looks.POLE:
			_shaft("Sword_Idle")
		for motion in ["Walk", "Jog_Fwd", "Sprint"]:
			await _pose(motion, 0.2)
			check(right.global_transform.is_finite(), "Carrying " + id + " in " + motion)
			if family in Looks.POLE:
				check(right.global_basis.y.z > 0.8, "Pole direction in " + motion)
		for clip in HERO.COMBO_CLIPS[family]:
			await _pose(clip, WuxiaBody.IMPACT[clip])
			var f := right.global_basis.y.z
			if claw:
				f = maxf(f, left.global_basis.y.z)
			check(f > 0.80, "At contact %s %s (%.3f)" % [family, clip, f])
			if clip.begins_with("Spear_"):
				_shaft(clip)
		body.queue_free()
		await get_tree().process_frame
	for kind in Game.enemy_looks:
		var look: Dictionary = Game.enemy_looks[kind]
		if not look.has("wep"):
			continue
		var body := Looks.body(look)
		add_child(body)
		sk = body.find_child("Skeleton3D", true, false)
		ap = body.find_child("AnimationPlayer", true, false)
		await _pose("Sword_Idle", 0.2)
		var claw: bool = look.wep == "claw"
		_fit(sk.get_node("WepR/Weapon"), claw, "r")
		if claw or look.wep == "twin":
			_fit(sk.get_node("WepL/Weapon"), claw, "l")
		check(sk.get_node("WepR/Weapon").global_basis.y.z > 0.45, "Enemy guard " + kind)
		body.queue_free()
	await Sfx.finish_review()
	print("WEAPONS DONE: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)

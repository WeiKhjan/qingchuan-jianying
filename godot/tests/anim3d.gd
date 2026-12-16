extends Node3D
## Renders the game's own character, weapon and grip through each weapon's combo
## (the clips and impact timing from hero.gd) and saves frames around every blow.
## Run: godot --path godot res://tests/anim3d.tscn -- --out=DIR [--weps=spear,sword] [--clips=A,B]

const H := preload("res://scripts/hero.gd")

var out := "user://anim3d"
var weps := ["sword", "blade", "spear", "glaive", "staff", "talon", "twin"]
var clips := []

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--weps="): weps = Array(a.substr(7).split(","))
		if a.begins_with("--clips="): clips = Array(a.substr(8).split(","))
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.66, 0.7)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.75, 0.8)
	e.ambient_light_energy = 0.6
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	floor_.mesh = pm
	add_child(floor_)
	var cam := Camera3D.new()
	cam.fov = 45
	add_child(cam)
	cam.look_at_from_position(Vector3(3.2, 1.7, 3.6), Vector3(0, 0.95, 0))
	cam.make_current()
	await _run()
	get_tree().quit()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])

func _body(wep: String) -> Array:
	var body: Node3D = WuxiaBody.create({"robe": Color(0.3, 0.5, 0.75), "trim": Color(0.9, 0.9, 0.85), "pants": Color(0.2, 0.2, 0.25), "boots": Color(0.12, 0.1, 0.1)})
	add_child(body)
	var skel: Skeleton3D = body.find_child("Skeleton3D", true, false)
	Looks.arm(skel, wep)
	return [body, skel, body.find_child("AnimationPlayer", true, false)]

func _pose(ap: AnimationPlayer, skel: Skeleton3D, clip: String, t: float) -> void:
	ap.play(clip, 0.0, 0.0)
	ap.seek(t, true)
	var ik := skel.get_node_or_null("GripIK") as SkeletonIK3D
	if ik:
		ik.interpolation = 0.0 if clip.begins_with("Spear_") else 1.0
	for i in 3:
		await get_tree().process_frame

func _run() -> void:
	var jobs := []
	if clips.is_empty():
		for w in weps:
			for c in H.COMBO_CLIPS[w]:
				jobs.append([w, c])
	else:
		for c in clips:
			jobs.append([weps[0], c])
	var cur_w := ""
	var b: Array = []
	for j in jobs:
		if j[0] != cur_w:
			if not b.is_empty():
				b[0].queue_free()
			b = _body(j[0])
			cur_w = j[0]
			await get_tree().process_frame
		var ap: AnimationPlayer = b[2]
		var L: float = ap.get_animation(j[1]).length
		var imp: float = H.IMPACT.get(j[1], L * 0.4)
		var ts := [maxf(0.0, imp - 0.3), maxf(0.0, imp - 0.12), imp, minf(L, imp + 0.15), minf(L, imp + 0.4)]
		if OS.get_cmdline_user_args().has("--even"):
			ts = [0.0, L * 0.2, L * 0.4, L * 0.6, L * 0.8]
		for k in ts.size():
			await _pose(ap, b[1], j[1], ts[k])
			await _shot("%s__%s__%d" % [j[0], j[1], k])
		print("SHOT ", j[0], " ", j[1])

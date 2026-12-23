extends Node3D
## every mesh of the dressed figure, frame by frame, as raw arrays
const N := 288
func _ready() -> void:
	Game.at_title = false
	var out := OS.get_cmdline_user_args()[0].substr(6)
	var look: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/enemy_looks.json"))["wuxiang"]
	look["mask"] = 0xEDE8DC
	var b := Looks.body(look)
	add_child(b)
	var ap: AnimationPlayer = b.find_child("AnimationPlayer", true, false)
	var skel: Skeleton3D = b.find_child("Skeleton3D", true, false)
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	doc.append_from_file(out + "/act.glb", st)
	var src: Node = doc.generate_scene(st)
	var sp: AnimationPlayer = src.find_child("AnimationPlayer", true, false)
	var an: Animation = sp.get_animation(sp.get_animation_list()[0])
	for n in ["HitReact", "BodyLife", "WeaponPose"]:
		var x := skel.get_node_or_null(n)
		if x: x.set("influence", 0.0)
	var tracks := []
	for i in an.get_track_count():
		var p := str(an.track_get_path(i)); var bone := skel.find_bone(p.get_slice(":", 1))
		if bone >= 0: tracks.append([i, bone, an.track_get_type(i)])
	print("tracks ", tracks.size(), " len ", an.length)
	ap.stop()
	var ms := []
	for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		if m.is_visible_in_tree() and m.mesh: ms.append(m)
	var info := []
	var files := []
	for k in ms.size():
		var m: MeshInstance3D = ms[k]
		files.append(FileAccess.open("%s/m%02d.bin" % [out, k], FileAccess.WRITE))
		var row := {"name": m.name, "skin": m.get_skin_reference() != null, "parts": []}
		for i in m.mesh.get_surface_count():
			var a: Array = m.mesh.surface_get_arrays(i)
			var mat: Material = m.get_active_material(i)
			var col := Color.WHITE; var tex := ""
			if mat is StandardMaterial3D:
				col = mat.albedo_color
				if mat.albedo_texture:
					tex = "t%02d_%d.png" % [k, i]
					var im: Image = mat.albedo_texture.get_image()
					if im.is_compressed(): im.decompress()
					im.save_png(out + "/" + tex)
			row["parts"].append({"n": a[Mesh.ARRAY_VERTEX].size(), "idx": Array(a[Mesh.ARRAY_INDEX]) if a[Mesh.ARRAY_INDEX] != null else range(a[Mesh.ARRAY_VERTEX].size()),
				"uv": Array(a[Mesh.ARRAY_TEX_UV]).map(func(v): return [v.x, v.y]) if a[Mesh.ARRAY_TEX_UV] != null else [],
				"col": Array(a[Mesh.ARRAY_COLOR]).map(func(c): return [c.r, c.g, c.b]) if a[Mesh.ARRAY_COLOR] != null else [],
				"mat": mat.resource_name if mat else "", "shader": mat is ShaderMaterial, "albedo": [col.r, col.g, col.b], "tex": tex})
		info.append(row)
	var bones := {}
	for f in N:
		var t := maxf(0.0, (f - 40) / 24.0)          # the first 40 frames hold still, for the cape to settle
		for r in tracks:
			if r[2] == Animation.TYPE_ROTATION_3D: skel.set_bone_pose_rotation(r[1], an.rotation_track_interpolate(r[0], t))
			elif r[2] == Animation.TYPE_POSITION_3D: skel.set_bone_pose_position(r[1], an.position_track_interpolate(r[0], t))
		skel.force_update_all_bone_transforms()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		for k in ms.size():
			var m: MeshInstance3D = ms[k]
			var me: Mesh = m.bake_mesh_from_current_skeleton_pose() if info[k]["skin"] else m.mesh
			for i in me.get_surface_count():
				var v: PackedVector3Array = me.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
				files[k].store_buffer((m.global_transform * v).to_byte_array())
		for n in ["spine_03", "Head", "hand_r"]:
			var g := skel.global_transform * skel.get_bone_global_pose(skel.find_bone(n))
			bones.get_or_add(n, []).append([g.basis.x.x, g.basis.x.y, g.basis.x.z, g.basis.y.x, g.basis.y.y, g.basis.y.z, g.basis.z.x, g.basis.z.y, g.basis.z.z, g.origin.x, g.origin.y, g.origin.z])
	FileAccess.open(out + "/info.json", FileAccess.WRITE).store_string(JSON.stringify({"meshes": info, "bones": bones, "n": N}))
	print("DONE ", ms.size())
	get_tree().quit()

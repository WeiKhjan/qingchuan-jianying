class_name WuxiaBody
## A dressed wuxia figure: the Quaternius Universal Base Characters body (CC0),
## driven by the Universal Animation Library clips (same rig, CC0), with
## clothes generated here from the body mesh so they bend with the skeleton.
##
## Outfit keys (all optional):
##   robe, inner, trim, pants, boots, sash: Color
##   skirt: bool (long robe hem), sleeve: float (extra sleeve flare in metres)
##   hair: Color, bun: bool, hat: bool (wide bamboo hat), apron: Color

const BODY := "res://assets/chars/ubc/Superhero_Male_FullBody.gltf"
const ANIMS := "res://assets/chars/mann.glb"
## Universal Animation Library 2 (Quaternius, CC0, same rig): sword, melee, reactions.
## spear_mocap: spear strikes captured from video with our own pose-tracking tool.
const ANIMS_MORE := ["res://assets/chars/ual2_set.glb", "res://assets/chars/spear_mocap.glb"]
## The captured spear clips were filmed side-on: turn each about the vertical so its
## thrust goes where the figure faces (degrees).
const TURN := {"Spear_Thrust_A": -98.0, "Spear_Thrust_B": -108.0, "Spear_Lunge": -109.0}
const LOOPS := ["Idle", "Sword_Idle", "Walk", "Jog_Fwd", "Sprint", "Walk_Formal", "Idle_Talking", "Idle_FoldArms", "Idle_Lantern"]

## When the blow lands inside each clip (seconds at normal speed), so a clip
## can be timed to put its impact on the frame the hit is dealt.
const IMPACT := {
	"Sword_Regular_A": 0.267, "Sword_Regular_B": 0.267, "Sword_Regular_C": 0.693, "Sword_Heavy_A": 0.5,
	"Sword_Heavy_B": 0.38, "Sword_Heavy_C": 0.508, "Sword_Heavy_D": 1.0, "Sword_Light_A": 0.263, "Sword_Light_B": 0.25,
	"Sword_Light_C": 0.473, "Sword_Dash": 0.333, "Sword_GroundPound": 0.45, "Sword_UpperCut": 0.22,
	"Sword_Aerial_A": 0.267, "Sword_Aerial_B": 0.333, "Melee_Hook": 0.267, "Melee_Knee": 0.30,
	"Punch_Jab": 0.2, "Melee_Uppercut": 0.233, "Melee_Combo": 1.133, "OverhandThrow": 0.4, "Shield_OneShot": 0.1,
	"Spear_Thrust_A": 0.27, "Spear_Thrust_B": 0.24, "Spear_Lunge": 0.72,
}

## Attack clips for foes, by the weapon they carry.
const FOE_ATTACKS := {
	"sword": ["Sword_Regular_A", "Sword_Regular_B", "Sword_Light_C"],
	"blade": ["Sword_Heavy_A", "Sword_Heavy_B", "Sword_Heavy_C"],
	"club": ["Sword_Heavy_A", "Sword_Heavy_C", "Sword_GroundPound"],
	"big": ["Sword_Heavy_A", "Sword_Heavy_B", "Sword_Heavy_C"],
	"glaive": ["Sword_UpperCut", "Sword_Heavy_B"],
	"spear": ["Sword_UpperCut", "Sword_Heavy_B"],
	"staff": ["Sword_UpperCut", "Sword_Heavy_B"],
	"claw": ["Melee_Hook", "Melee_Uppercut", "Melee_Knee"],
	"twin": ["Sword_Light_A", "Sword_Light_B", "Sword_Light_C"],
	"": ["Melee_Hook", "Melee_Uppercut", "Melee_Knee"],
}

static var _lib: AnimationLibrary
static var _noise_nrm: Texture2D

static func create(outfit: Dictionary = {}) -> Node3D:
	var root: Node3D = load(BODY).instantiate()
	var skel: Skeleton3D = root.find_child("Skeleton3D", true, false)
	var body: MeshInstance3D = root.find_child("SuperHero_Male", true, false)
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	root.add_child(ap)
	ap.root_node = NodePath("..")
	ap.add_animation_library("", _library())
	_dress(skel, body, outfit)
	preload("res://scripts/costume.gd").dress(skel, outfit)
	for part in skel.find_children("*","MeshInstance3D",true,false):
		part.set_layer_mask_value(2,true)
	return root

static func _library() -> AnimationLibrary:
	if _lib:
		return _lib
	_lib = AnimationLibrary.new()
	for path in [ANIMS] + ANIMS_MORE:
		if not ResourceLoader.exists(path):
			continue
		var src: Node = load(path).instantiate()
		var sap: AnimationPlayer = src.find_child("AnimationPlayer", true, false)
		# The base body's hips sit a little higher than the mannequin's.
		var k := 0.9491 / 0.9167
		for n in sap.get_animation_list():
			if _lib.has_animation(n):
				continue
			var a: Animation = sap.get_animation(n).duplicate(true)
			# The root bone turns Z-up into Y-up, so a turn about the figure's vertical is
			# a turn about Z in the pelvis track's space.
			var turn := Quaternion(Vector3(0, 0, 1), deg_to_rad(TURN.get(n, 0.0)))
			for t in a.get_track_count():
				var pelvis := str(a.track_get_path(t)).ends_with(":pelvis") and TURN.has(n)
				# The custom spear capture encodes the shaft along wrist X.
				# Retarget its wrist once so all handles can use the same grip.
				if TURN.has(n) and str(a.track_get_path(t)).ends_with(":hand_r") and a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
					for i in a.track_get_key_count(t):
						var q: Quaternion = a.track_get_key_value(t, i)
						a.track_set_key_value(t, i, q * Quaternion(Vector3.UP, PI * 0.5))
				elif a.track_get_type(t) == Animation.TYPE_POSITION_3D:
					for i in a.track_get_key_count(t):
						var v: Vector3 = a.track_get_key_value(t, i) * k
						a.track_set_key_value(t, i, turn * v if pelvis else v)
				elif pelvis and a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
					for i in a.track_get_key_count(t):
						a.track_set_key_value(t, i, turn * a.track_get_key_value(t, i))
			if n in LOOPS:
				a.loop_mode = Animation.LOOP_LINEAR
			_lib.add_animation(n, a)
		src.free()
	return _lib

static func _fabric_normal() -> Texture2D:
	if _noise_nrm:
		return _noise_nrm
	var n := FastNoiseLite.new()
	n.frequency = 0.09
	n.fractal_octaves = 3
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.as_normal_map = true
	t.bump_strength = 3.0
	t.noise = n
	_noise_nrm = t
	return t

static var _cloth: StandardMaterial3D

static func _cloth_mat() -> StandardMaterial3D:
	if _cloth:
		return _cloth
	var m := StandardMaterial3D.new()
	_cloth = m
	m.vertex_color_use_as_albedo = true
	# Outfit colours are written as sRGB; without this Forward+ and Mobile wash them out.
	m.vertex_color_is_srgb = true
	m.roughness = 0.86
	m.normal_enabled = true
	m.normal_texture = _fabric_normal()
	m.normal_scale = 0.3
	m.uv1_scale = Vector3(6, 6, 6)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.rim_enabled = true
	m.rim = 0.18
	m.rim_tint = 0.6
	return m

# A rising sun above two peaks, embroidered in the rest pose so the
# thread bends with the spine. Transparent margins leave the robe dye intact.
static var _mantle: StandardMaterial3D

static func _mantle_mat() -> StandardMaterial3D:
	if _mantle:
		return _mantle
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var thread := Color("ffdc91")
	for y in range(18, 92):
		for x in range(27, 101):
			var p := Vector2(x - 64, y - 55)
			var r := p.length()
			var peak := minf(absf(p.x + 7.0) * 1.12 - 6.0, absf(p.x - 12.0) - 1.0)
			if absf(r - 31.0) < 1.5 or (r < 26.0 and absf(p.y - peak) < 2.0):
				img.set_pixel(x, y, thread)
			elif p.distance_to(Vector2(8, -14)) < 6.0:
				img.set_pixel(x, y, Color("ff915b"))
			elif r < 24.0 and p.y > peak + 3.0 and y % 6 < 2:
				img.set_pixel(x, y, Color("b7dfd6"))
	img.generate_mipmaps()
	_mantle = _cloth_mat().duplicate()
	_mantle.detail_enabled = true
	_mantle.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	_mantle.detail_albedo = ImageTexture.create_from_image(img)
	return _mantle

static func _bind_index(skin: Skin, skel: Skeleton3D, bone: String) -> int:
	var bi := skel.find_bone(bone)
	for i in skin.get_bind_count():
		if skin.get_bind_name(i) == bone or skin.get_bind_bone(i) == bi:
			return i
	return 0

## The garment shell shares its shape with every character, so the slow part
## (sorting body vertices into garments and copying skin weights) is done once.
static var _base := {}

static func _garment_base(body: MeshInstance3D) -> Dictionary:
	if not _base.is_empty():
		return _base
	var arrays := body.mesh.surface_get_arrays(0)
	var P: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var UV: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var B = arrays[Mesh.ARRAY_BONES]
	var W = arrays[Mesh.ARRAY_WEIGHTS]
	var I: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var per: int = (B.size() / P.size()) if P.size() > 0 else 4
	# Classify every body vertex: 0 bare skin, 1 upper garment, 2 trousers, 3 boots, 4 hair.
	var cls := PackedInt32Array()
	cls.resize(P.size())
	for i in P.size():
		var p := P[i]
		var ax := absf(p.x)
		var c := 0
		if p.y > 1.715 or (p.y > 1.61 and p.z < -0.01 and ax < 0.11):
			# Scalp and back of the head; keep the face, ears and neck front bare.
			if not (p.z > 0.045 and p.y < 1.775) and not (ax > 0.07 and p.y < 1.70 and p.z > -0.04):
				c = 4
		elif ax > 0.675 and p.y > 1.2:
			c = 0                                           # hands
		elif p.y > 0.98 and (p.y < 1.5 or (p.y < 1.62 and ax > 0.075) or (p.y < 1.56 and p.z < -0.03)):
			c = 1
			if p.y > 1.53 and ax < 0.05 and p.z > 0.0:
				c = 0                                       # throat
		elif p.y <= 0.98 and p.y > 0.11:
			c = 2
		elif p.y <= 0.11:
			c = 3
		if c == 2 and p.y < 0.34:
			c = 3
		cls[i] = c
	var gP := PackedVector3Array()
	var gN := PackedVector3Array()
	var gUV := PackedVector2Array()
	var gCls := PackedInt32Array()
	var gB := PackedInt32Array()
	var gW := PackedFloat32Array()
	var gI := PackedInt32Array()
	var remap := {}
	for t in range(0, I.size(), 3):
		var a := I[t]
		var b := I[t + 1]
		var c3 := I[t + 2]
		if cls[a] == 0 or cls[b] == 0 or cls[c3] == 0:
			continue
		for v in [a, b, c3]:
			if not remap.has(v):
				remap[v] = gP.size()
				gP.append(P[v])
				gN.append(N[v])
				gUV.append(UV[v])
				gCls.append(cls[v])
				for k in per:
					gB.append(B[v * per + k])
					gW.append(W[v * per + k])
			gI.append(remap[v])
	_base = {"P": gP, "N": gN, "UV": gUV, "cls": gCls, "B": gB, "W": gW, "I": gI, "per": per}
	return _base

static func _dress(skel: Skeleton3D, body: MeshInstance3D, o: Dictionary) -> void:
	var robe: Color = o.get("robe", Color(0.16, 0.22, 0.3))
	var trim: Color = o.get("trim", Color(0.55, 0.42, 0.22))
	var pants: Color = o.get("pants", robe.darkened(0.35))
	var boots: Color = o.get("boots", Color(0.07, 0.06, 0.05))
	var hair: Color = o.get("hair", Color(0.035, 0.03, 0.028))
	var sash: Color = o.get("sash", trim.darkened(0.2))
	var sleeve: float = o.get("sleeve", 0.05)
	var skirt: bool = o.get("skirt", true)
	var base := _garment_base(body)
	var bP: PackedVector3Array = base["P"]
	var bN: PackedVector3Array = base["N"]
	var bC: PackedInt32Array = base["cls"]
	var gP := PackedVector3Array()
	gP.resize(bP.size())
	var traveler: bool = o.get("traveler", false)
	var back_uv := PackedVector2Array()
	if traveler:
		back_uv.resize(bP.size())
	var gC := PackedColorArray()
	gC.resize(bP.size())
	# Cross-over collar (交领, right over left): a trim band from the left of
	# the neck down to the right armpit.
	var a0 := Vector2(-0.075, 1.52)
	var a1 := Vector2(0.17, 1.24)
	var e := (a1 - a0).normalized()
	var elen := (a1 - a0).length()
	for i in bP.size():
		var p := bP[i]
		var ax := absf(p.x)
		var cc := robe
		var o_ := 0.011
		match bC[i]:
			1:
				if traveler:
					# A layered shoulder mantle follows the same skin as the robe.
					var edge := 1.28 + ax * 0.34
					if p.y > edge and ax < 0.32:
						o_ += 0.018
						cc = robe.darkened(0.42) if p.y > edge + 0.025 else trim
					if p.z < -0.025 and ax < 0.18:
						back_uv[i] = Vector2(p.x / 0.36 + 0.5, (1.56 - p.y) / 0.36).clamp(Vector2.ZERO, Vector2.ONE)
					if ax > 0.48 and ax < 0.59:
						cc = robe.darkened(0.38)
				if p.z > 0.02 and p.y > 1.2:
					var q := Vector2(p.x, p.y)
					var along := (q - a0).dot(e)
					if along > -0.02 and along < elen + 0.02 and absf((q - a0).cross(e)) < 0.026:
						cc = trim
				if ax > 0.25:
					var t := clampf((ax - 0.25) / 0.38, 0.0, 1.0)
					o_ += sleeve * t * t
					if ax > 0.6:
						cc = trim
				if p.y < 1.06 and p.y > 0.99:
					cc = sash
					o_ += 0.008
			2:
				# Under a long robe the thighs take the robe's colour, so a knee
				# pushing through the hem mid-stride does not show as a dark patch.
				cc = robe if skirt and p.y > 0.42 else pants
				o_ = 0.014
			3:
				cc = boots.lightened(0.075) if p.y > 0.105 else boots
				if p.y < 0.028:
					cc = boots.darkened(0.6)
				elif p.y > 0.295 or (p.y > 0.126 and p.y < 0.148):
					cc = trim.darkened(0.48)
				o_ = 0.013
			4:
				cc = hair
				o_ = 0.009 if p.y < 1.8 else 0.014
		gC[i] = cc
		gP[i] = p + bN[i] * o_
	var st := ArrayMesh.new()
	var ga := []
	ga.resize(Mesh.ARRAY_MAX)
	ga[Mesh.ARRAY_VERTEX] = gP
	ga[Mesh.ARRAY_NORMAL] = bN
	ga[Mesh.ARRAY_TEX_UV] = base["UV"]
	ga[Mesh.ARRAY_COLOR] = gC
	if traveler:
		ga[Mesh.ARRAY_TEX_UV2] = back_uv
	ga[Mesh.ARRAY_BONES] = base["B"]
	ga[Mesh.ARRAY_WEIGHTS] = base["W"]
	ga[Mesh.ARRAY_INDEX] = base["I"]
	var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if int(base["per"]) == 8 else 0
	st.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ga, [], {}, flags)
	st.surface_set_material(0, _mantle_mat() if traveler else _cloth_mat())
	_add_skinned(skel, body, st, "Clothes")

	if skirt:
		_add_skinned(skel, body, _skirt(skel, body.skin, robe, trim, o.get("apron", Color(0, 0, 0, 0))), "RobeHem")
	if o.get("bun", true):
		_bun(skel, hair, trim)
	if o.get("plates", false):
		preload("res://scripts/wolf_armor.gd").dress(skel)
	if o.get("hat", false):
		_hat(skel)

static func _add_skinned(skel: Skeleton3D, body: MeshInstance3D, mesh: Mesh, nm: String) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	skel.add_child(mi)
	mi.skin = body.skin
	mi.skeleton = mi.get_path_to(skel)
	mi.transform = body.transform

## The long hem of the robe below the sash, split at the front, weighted to the
## pelvis at the top and to each thigh lower down so it swings with the legs.
static func _skirt(skel: Skeleton3D, skin: Skin, robe: Color, trim: Color, apron: Color) -> ArrayMesh:
	var bp := _bind_index(skin, skel, "pelvis")
	var bl := _bind_index(skin, skel, "thigh_l")
	var br := _bind_index(skin, skel, "thigh_r")
	var cl := _bind_index(skin, skel, "calf_l")
	var cr := _bind_index(skin, skel, "calf_r")
	var segs := 40
	# Close row pairs give both trim bands a sharp edge.
	var ts := [0.0, 0.14, 0.28, 0.42, 0.56, 0.7, 0.82, 0.845, 0.85, 0.87, 0.875, 0.93, 0.935, 1.0]
	var rows := ts.size()
	var y0 := 1.02
	var y1 := 0.36
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verts := []
	for r in rows:
		var t: float = ts[r]
		var y := lerpf(y0, y1, t)
		var rx := lerpf(0.175, 0.29, pow(t, 0.8))
		var rz := lerpf(0.13, 0.22, pow(t, 0.8))
		var row := []
		for s in segs + 1:
			# Leave a small gap at the front centre so the hem parts when walking.
			var gap := 0.18 * t
			var a := lerpf(-PI + gap * 0.5, PI - gap * 0.5, float(s) / segs) + PI * 0.5
			var fold := sin(a * 10.0 + 0.55 * t)
			var pleat := fold * 0.015 * t
			var x := cos(a) * (rx + pleat)
			var z := sin(a) * (rz + pleat) - 0.03
			var p := Vector3(x, y, z)
			var side := clampf(x / 0.12, -1.0, 1.0)
			var wl := clampf(0.5 + 0.5 * side, 0.0, 1.0)
			var leg := smoothstep(0.0, 0.55, t)
			var low := smoothstep(0.55, 1.0, t) * 0.5
			var c := robe.darkened((0.18 - fold * 0.1) * t)
			# The overlapping panel and piping follow the weighted pleats.
			if z < -0.095 and absf(x) < 0.074 + t * 0.039:
				c = c.darkened(0.24)
			if t >= 0.82:
				c = robe.darkened(0.46)
			if t >= 0.87 and t < 0.93:
				c = trim.darkened(0.42) if s % 4 == 0 else robe.darkened(0.54)
			if t >= 0.935 or (t >= 0.85 and t <= 0.87):
				c = trim
			if apron.a > 0.0 and z > 0.05 and absf(x) < 0.16 and r < rows - 3:
				c = apron
			row.append([p, Vector3(cos(a), 0.15, sin(a)).normalized(), Vector2(float(s) / segs * 3.0, t * 2.0), c,
				PackedInt32Array([bp, bl, br, cl if x > 0.0 else cr]),
				PackedFloat32Array([1.0 - leg, leg * wl * (1.0 - low), leg * (1.0 - wl) * (1.0 - low), leg * low])])
		verts.append(row)
	for r in rows - 1:
		for s in segs:
			var q := [verts[r][s], verts[r][s + 1], verts[r + 1][s + 1], verts[r + 1][s]]
			for idx in [0, 2, 1, 0, 3, 2]:
				var v = q[idx]
				st.set_normal(v[1])
				st.set_uv(v[2])
				st.set_color(v[3])
				st.set_bones(v[4])
				st.set_weights(v[5])
				st.add_vertex(v[0])
	var m := st.commit()
	m.surface_set_material(0, _cloth_mat())
	return m

static func _bun(skel: Skeleton3D, hair: Color, trim: Color) -> void:
	var at := BoneAttachment3D.new()
	at.bone_name = "Head"
	skel.add_child(at)
	var hm := StandardMaterial3D.new()
	hm.albedo_color = hair
	hm.roughness = 0.45
	hm.normal_enabled = true
	hm.normal_texture = _fabric_normal()
	hm.uv1_scale = Vector3(3, 8, 1)
	var bun := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.052
	sp.height = 0.085
	bun.mesh = sp
	bun.material_override = hm
	at.add_child(bun)
	bun.position = Vector3(0, 0.205, -0.035)
	var pin := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.004
	cy.bottom_radius = 0.004
	cy.height = 0.16
	pin.mesh = cy
	var gm := StandardMaterial3D.new()
	gm.albedo_color = trim.lightened(0.2)
	gm.metallic = 0.8
	gm.roughness = 0.3
	pin.material_override = gm
	at.add_child(pin)
	pin.position = Vector3(0, 0.215, -0.035)
	pin.rotation = Vector3(0, 0, PI * 0.5)
	var band := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.035
	tm.outer_radius = 0.047
	band.mesh = tm
	band.material_override = gm
	at.add_child(band)
	band.position = Vector3(0, 0.18, -0.035)

static var _straw_hat: ArrayMesh

static func _hat(skel: Skeleton3D) -> void:
	var at := BoneAttachment3D.new()
	at.bone_name = "Head"
	skel.add_child(at)
	if not _straw_hat:
		# Closed profile from the underside to the lacquered rim and crown.
		# The radial variation suggests the bamboo ribs without extra draws.
		var straw := Color("bb9052")
		var edge := Color("462622")
		var cord := Color("ad4024")
		var profile := [
			[0.0, 0.08, edge], [0.29, -0.064, straw.darkened(0.6)],
			[0.306, -0.066, edge], [0.31, -0.048, edge],
			[0.30, -0.044, straw], [0.276, -0.034, straw],
			[0.274, -0.033, edge], [0.266, -0.03, edge],
			[0.264, -0.029, straw], [0.15, 0.024, straw.lightened(0.1)],
			[0.104, 0.052, straw], [0.105, 0.057, cord],
			[0.087, 0.071, cord], [0.084, 0.072, edge],
			[0.064, 0.089, straw], [0.044, 0.098, straw],
			[0.04, 0.1, edge], [0.0, 0.105, edge]]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for row in profile.size() - 1:
			for seg in 64:
				for corner in [0, 1, 2, 0, 2, 3]:
					var j := seg + (1 if corner in [1, 2] else 0)
					var a := j * TAU / 64.0
					var v: Array = profile[row + (1 if corner >= 2 else 0)]
					var shade: Color = v[2]
					st.set_color(shade.darkened(0.16 if j % 2 else 0.0))
					st.set_uv(Vector2(j / 8.0, v[0] * 7.0))
					st.add_vertex(Vector3(cos(a) * v[0], v[1], sin(a) * v[0]))
		st.generate_normals()
		st.generate_tangents()
		_straw_hat = st.commit()
		_straw_hat.surface_set_material(0, _cloth_mat())
	var hat := MeshInstance3D.new()
	hat.mesh = _straw_hat
	at.add_child(hat)
	hat.position = Vector3(0, 0.25, -0.01)

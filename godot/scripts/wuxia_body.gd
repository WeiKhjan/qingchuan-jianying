class_name WuxiaBody
## A dressed wuxia figure: the Quaternius Universal Base Characters body (CC0),
## driven by the Universal Animation Library clips (same rig, CC0), with
## clothes generated here from the body mesh so they bend with the skeleton.
##
## Outfit keys (all optional):
##   robe, inner, trim, pants, boots, sash: Color
##   skirt: bool (long robe hem), sleeve: float (extra sleeve flare in metres)
##   hair: Color, bun: bool, hat: bool (wide bamboo hat), apron: Color
##   female: bool (the slimmer female base body and a modelled hairstyle)
##   build: float (0 keeps the heroic base body; more slims a man toward an
##     ordinary frame), kid: bool (a child's larger head)

const BODY := "res://assets/chars/ubc/Superhero_Male_FullBody.gltf"
const BODY_F := "res://assets/chars/ubc/Superhero_Female_FullBody.gltf"
const UBC := "res://assets/chars/ubc/"
## How far each part of the man's body is drawn in toward its bone, for an
## everyday frame instead of the base body's superhero build.
const SLIM := {"spine_01": 0.9, "spine_02": 1.0, "spine_03": 1.0, "clavicle_l": 1.0, "clavicle_r": 1.0,
	"upperarm_l": 1.15, "upperarm_r": 1.15, "lowerarm_l": 0.8, "lowerarm_r": 0.8, "neck_01": 0.9,
	"thigh_l": 0.6, "thigh_r": 0.6, "calf_l": 0.45, "calf_r": 0.45, "pelvis": 0.3}
const BONE_END := {"spine_01": "spine_02", "spine_02": "spine_03", "spine_03": "neck_01", "neck_01": "Head",
	"clavicle_l": "upperarm_l", "clavicle_r": "upperarm_r", "upperarm_l": "lowerarm_l", "upperarm_r": "lowerarm_r",
	"lowerarm_l": "hand_l", "lowerarm_r": "hand_r", "thigh_l": "calf_l", "thigh_r": "calf_r",
	"calf_l": "foot_l", "calf_r": "foot_r", "pelvis": "spine_01"}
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
	"Punch_Jab": 0.2, "Melee_Uppercut": 0.233, "Melee_Combo": 1.133, "OverhandThrow": 0.4, "Bow_Draw": 0.4, "Shield_OneShot": 0.1,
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
	"bow": ["OverhandThrow"],
	"": ["Melee_Hook", "Melee_Uppercut", "Melee_Knee"],
}

static var _lib: AnimationLibrary
static var _noise_nrm: Texture2D

# Keep the imported texture maps shared. Never tint the source resource,
# which also supplies materials to undressed animation tests.
static var _complexions := {}

static func _complexion(body: MeshInstance3D, eyes: MeshInstance3D, female: bool, build: float) -> void:
	var tone := 0 if female else (1 if build > 0.2 else 2)
	if not _complexions.has(tone):
		var skin := body.mesh.surface_get_material(0).duplicate() as BaseMaterial3D
		skin.albedo_color = [Color("fff4ee"), Color("fff6ec"), Color("e1b499")][tone]
		skin.normal_scale = 0.66
		skin.metallic_specular = 0.24
		skin.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		var iris := eyes.mesh.surface_get_material(0).duplicate() as BaseMaterial3D
		iris.roughness = 0.21
		iris.metallic_specular = 0.63
		iris.clearcoat_enabled = true
		iris.clearcoat = 0.34
		_complexions[tone] = [skin, iris]
	body.material_override = _complexions[tone][0]
	eyes.material_override = _complexions[tone][1]

static func create(outfit: Dictionary = {}) -> Node3D:
	var female: bool = outfit.get("female", false)
	var root: Node3D = load(BODY_F if female else BODY).instantiate()
	var skel: Skeleton3D = root.find_child("Skeleton3D", true, false)
	var body: MeshInstance3D = root.find_child("Super*", true, false)
	body.name = "Body"
	# Accessories cut for the reference frame are worn a little smaller on hers.
	skel.set_meta("frame", 0.9 if female else 1.0)
	var build: float = 0.0 if female else float(outfit.get("build", 0.34))
	if build > 0.0:
		body.mesh = _slimmed(body, skel, build)
	var eyes := root.find_child("Eyes", true, false) as MeshInstance3D
	if eyes:
		_complexion(body, eyes, female, build)
	if female:
		var brows: MeshInstance3D = root.find_child("Eyebrows", true, false)
		if brows:
			brows.material_override = _hair_mat(outfit.get("hair", Color(0.035, 0.03, 0.028)), brows.mesh.surface_get_material(0))
	if outfit.get("kid", false):
		# No animation clip keys bone scale, so a larger head stays put.
		skel.set_bone_pose_scale(skel.find_bone("Head"), Vector3.ONE * 1.16)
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
	_take([ANIMS] + ANIMS_MORE)
	# A planted base for the procedural draw. Keep the throw clip intact
	# for thrown weapons and preserve the existing arrow release marker.
	var draw := _lib.get_animation("Sword_Idle").duplicate() as Animation
	draw.loop_mode = Animation.LOOP_NONE
	_lib.add_animation("Bow_Draw", draw)
	return _lib

## Adds the clips of one more file to the shared library (the bosses' entrances are not
## read until the first of them is needed).
static func lend(_player: AnimationPlayer, path: String) -> void:
	if not _lent.has(path):
		_lent[path] = true
		_library()
		_take([path])

static var _lent := {}

static func _take(paths: Array) -> void:
	for path in paths:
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

static var _cloth: ShaderMaterial

## Dyed cloth (vertex colours, written as sRGB): weave, hem dust and a soft grazing sheen.
static func _cloth_mat() -> ShaderMaterial:
	if _cloth:
		return _cloth
	var m := ShaderMaterial.new()
	_cloth = m
	m.shader = preload("res://shaders/cloth.gdshader")
	m.set_shader_parameter("fabric_nrm", _fabric_normal())
	return m

# A rising sun above two peaks, embroidered in the rest pose so the
# thread bends with the spine. Transparent margins leave the robe dye intact.
static var _mantle: ShaderMaterial
static var _tunic: ShaderMaterial

static func _tunic_mat() -> ShaderMaterial:
	if not _tunic:
		_tunic = _cloth_mat().duplicate()
		_tunic.set_shader_parameter("tunic", true)
	return _tunic

static func _mantle_mat() -> ShaderMaterial:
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
	_mantle = _tunic_mat().duplicate()
	_mantle.set_shader_parameter("use_detail", true)
	_mantle.set_shader_parameter("detail_tex", ImageTexture.create_from_image(img))
	return _mantle

static func _bind_index(skin: Skin, skel: Skeleton3D, bone: String) -> int:
	var bi := skel.find_bone(bone)
	for i in skin.get_bind_count():
		if skin.get_bind_name(i) == bone or skin.get_bind_bone(i) == bi:
			return i
	return 0

## The man's body is the reference every garment rule and accessory is placed
## on. Another body is mapped onto it bone by bone (each vertex keeps its
## offset from the bones it follows), so the same rules fit it too.
static var _ref := {}

static func _bind_name(skin: Skin, skel: Skeleton3D, i: int) -> String:
	var nm := str(skin.get_bind_name(i))
	return nm if nm != "" else skel.get_bone_name(skin.get_bind_bone(i))

static func _reference() -> Dictionary:
	if not _ref.is_empty():
		return _ref
	var r: Node3D = load(BODY).instantiate()
	var sk: Skeleton3D = r.find_child("Skeleton3D", true, false)
	var m: MeshInstance3D = r.find_child("Super*", true, false)
	var rest := {}
	for i in sk.get_bone_count():
		rest[sk.get_bone_name(i)] = sk.get_bone_global_rest(i)
	var bind := {}
	for i in m.skin.get_bind_count():
		bind[_bind_name(m.skin, sk, i)] = m.skin.get_bind_pose(i)
	_ref = {"rest": rest, "bind": bind}
	r.free()
	return _ref

## Where a bone rests on the reference body, so an accessory modelled there
## sits the same way on any body that carries it.
static func ref_rest(sk: Skeleton3D, bone: String) -> Transform3D:
	var rest: Dictionary = _reference()["rest"]
	return rest[bone] if rest.has(bone) else sk.get_bone_global_rest(sk.find_bone(bone))

## Places a part modelled on the reference body onto this body's bone.
static func ref_fit(sk: Skeleton3D, bone: String) -> Transform3D:
	var f := float(sk.get_meta("frame", 1.0))
	if bone == "Head":
		f = lerpf(1.0, f, 0.4)
	return Transform3D(Basis.from_scale(Vector3.ONE * f), Vector3.ZERO) * ref_rest(sk, bone).affine_inverse()

## Per skin bind: body space to reference space, and back.
static func _maps(body: MeshInstance3D, skel: Skeleton3D) -> Array:
	var ref: Dictionary = _reference()["bind"]
	var to := []
	var back := []
	for i in body.skin.get_bind_count():
		var bf := body.skin.get_bind_pose(i)
		var bm: Transform3D = ref.get(_bind_name(body.skin, skel, i), bf)
		to.append(bm.affine_inverse() * bf)
		back.append(bf.affine_inverse() * bm)
	return [to, back]

static func _blend(xf: Array, bones, weights, at: int, per: int, p: Vector3) -> Vector3:
	var q := Vector3.ZERO
	var tw := 0.0
	for k in per:
		var w: float = weights[at + k]
		if w > 0.0:
			q += (xf[bones[at + k]] as Transform3D) * p * w
			tw += w
	return q / tw if tw > 0.0 else p

## The man's body drawn in toward each bone's axis: lean limbs and a narrower
## chest, with the joints, face, hands and feet where they were.
static var _slim_cache := {}

static func _slimmed(body: MeshInstance3D, skel: Skeleton3D, amount: float) -> ArrayMesh:
	var key := snappedf(amount, 0.01)
	if _slim_cache.has(key):
		return _slim_cache[key]
	var arrays := body.mesh.surface_get_arrays(0)
	var P: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var B = arrays[Mesh.ARRAY_BONES]
	var W = arrays[Mesh.ARRAY_WEIGHTS]
	var per: int = B.size() / P.size()
	var axis := []
	for i in body.skin.get_bind_count():
		var nm := _bind_name(body.skin, skel, i)
		if SLIM.has(nm):
			var a := skel.get_bone_global_rest(skel.find_bone(nm)).origin
			var c := skel.get_bone_global_rest(skel.find_bone(BONE_END[nm])).origin
			axis.append([a, (c - a).normalized(), float(SLIM[nm]) * amount])
		else:
			axis.append(null)
	for v in P.size():
		var d := Vector3.ZERO
		for k in per:
			var w: float = W[v * per + k]
			var ax = axis[B[v * per + k]]
			if w <= 0.0 or ax == null:
				continue
			var rel: Vector3 = P[v] - ax[0]
			var off: Vector3 = rel - ax[1] * rel.dot(ax[1])
			d -= off * (w * float(ax[2]))
		P[v] += d
		# Soften the jawline on leaner builds, keeping ears and eye sockets fixed.
		var jaw := smoothstep(1.56, 1.61, P[v].y) * (1.0 - smoothstep(1.63, 1.68, P[v].y))
		P[v].x *= 1.0 - jaw * amount * 0.28
	arrays[Mesh.ARRAY_VERTEX] = P
	var m := ArrayMesh.new()
	var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	m.surface_set_material(0, body.mesh.surface_get_material(0))
	_slim_cache[key] = m
	return m

## The garment shell for each body shape is cut once (sorting body vertices
## into garments and copying skin weights), then dyed per character.
static var _base := {}

static func _garment_base(body: MeshInstance3D, skel: Skeleton3D) -> Dictionary:
	var key := body.mesh.get_instance_id()
	if _base.has(key):
		return _base[key]
	var arrays := body.mesh.surface_get_arrays(0)
	var P: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var UV: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var B = arrays[Mesh.ARRAY_BONES]
	var W = arrays[Mesh.ARRAY_WEIGHTS]
	var I: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var per: int = (B.size() / P.size()) if P.size() > 0 else 4
	var maps := _maps(body, skel)
	# Rules are written for the reference body: R is each vertex placed there.
	var R := PackedVector3Array()
	R.resize(P.size())
	for i in P.size():
		R[i] = _blend(maps[0], B, W, i * per, per, P[i])
	# Classify every body vertex: 0 bare skin, 1 upper garment, 2 trousers, 3 boots, 4 hair.
	var cls := PackedInt32Array()
	cls.resize(P.size())
	for i in P.size():
		var p := R[i]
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
	var gR := PackedVector3Array()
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
				gR.append(R[v])
				gN.append(N[v])
				gUV.append(UV[v])
				gCls.append(cls[v])
				for k in per:
					gB.append(B[v * per + k])
					gW.append(W[v * per + k])
			gI.append(remap[v])
	_base[key] = {"P": gP, "R": gR, "N": gN, "UV": gUV, "cls": gCls, "B": gB, "W": gW, "I": gI, "per": per, "back": maps[1]}
	return _base[key]

## Finished clothes, by what they look like: the tenth bandit wears what was cut for the first.
## The hero's own are cut to measure each time he changes.
static var _wardrobe := {}

static func _worn(o: Dictionary) -> int:
	return hash([o.get("robe"), o.get("trim"), o.get("pants"), o.get("boots"), o.get("hair"), o.get("sash"), o.get("sleeve"),
		o.get("skirt"), o.get("apron"), o.get("traveler", false), o.get("female", false), o.get("build", 0.34), o.get("kid", false)])

static func _hang_up(key: int, pieces: Array) -> void:
	_wardrobe[key] = pieces
	while _wardrobe.size() > (12 if OS.has_feature("web") else 32):
		_wardrobe.erase(_wardrobe.keys()[0])       # what has gone longest unworn

static func _dress(skel: Skeleton3D, body: MeshInstance3D, o: Dictionary) -> void:
	var tailor: bool = o.get("player", false)
	var key := _worn(o)
	var set_: Array = [] if tailor else _wardrobe.get(key, [])
	if set_.is_empty():
		set_ = _cut(skel, body, o)
	if not tailor:
		_wardrobe.erase(key)
		_hang_up(key, set_)
	_add_skinned(skel, body, set_[0], "Clothes")
	if set_[1]:
		_add_skinned(skel, body, set_[1], "RobeHem")
	var hair: Color = o.get("hair", Color(0.035, 0.03, 0.028))
	var trim: Color = o.get("trim", Color(0.55, 0.42, 0.22))
	if tailor:
		_add_skinned(skel, body, _tailoring(skel, body.skin, _garment_base(body, skel).back, o, o.get("boots", Color(0.07, 0.06, 0.05)), trim), "Tailoring")
	var style := _hairstyle(o)
	if style != "":
		wear_hair(skel, style, hair)
	elif o.get("bun", true) and not o.get("hat", false):
		_bun(skel, hair, trim)
	if o.get("plates", false):
		preload("res://scripts/wolf_armor.gd").dress(skel)
	if o.get("hat", false):
		_hat(skel)

## The robe (or shirt and trousers) and its skirt, which may be none.
static func _cut(skel: Skeleton3D, body: MeshInstance3D, o: Dictionary) -> Array:
	var robe: Color = o.get("robe", Color(0.16, 0.22, 0.3))
	var trim: Color = o.get("trim", Color(0.55, 0.42, 0.22))
	var pants: Color = o.get("pants", robe.darkened(0.35))
	var boots: Color = o.get("boots", Color(0.07, 0.06, 0.05))
	var hair: Color = o.get("hair", Color(0.035, 0.03, 0.028))
	var sash: Color = o.get("sash", trim.darkened(0.2))
	var sleeve: float = o.get("sleeve", 0.05)
	var skirt: bool = o.get("skirt", true)
	var base := _garment_base(body, skel)
	var bP: PackedVector3Array = base["P"]
	var bR: PackedVector3Array = base["R"]
	var bN: PackedVector3Array = base["N"]
	var bC: PackedInt32Array = base["cls"]
	var gP := PackedVector3Array()
	gP.resize(bP.size())
	var traveler: bool = o.get("traveler", false)
	# Rest-space coordinates keep the lapel and cuffs attached to the skin.
	var tailoring := PackedVector2Array()
	tailoring.resize(bP.size())
	var gC := PackedColorArray()
	gC.resize(bP.size())
	for i in bP.size():
		var p := bR[i]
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
					if ax > 0.48 and ax < 0.59:
						cc = robe.darkened(0.38)
				if p.z > 0.02 and p.y > 1.22:
					var seam := absf(p.x + (p.y - 1.415) * 0.85)
					o_ += 0.009 * (1.0 - smoothstep(0.012, 0.045, seam))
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
				if skirt:
					# Hidden by the hem: kept close to the skin, so that hips do not push through it.
					o_ = lerpf(0.014, 0.003, smoothstep(0.5, 0.62, p.y))
			3:
				cc = boots.lightened(0.075) if p.y > 0.105 else boots
				if p.y < 0.028:
					cc = boots.darkened(0.6)
				elif p.y > 0.295 or (p.y > 0.126 and p.y < 0.148):
					cc = trim.darkened(0.48)
				o_ = 0.002 if o.get("player", false) and p.y < 0.11 else 0.013
			4:
				cc = hair
				o_ = 0.009 if p.y < 1.8 else 0.014
		tailoring[i] = Vector2(p.x, p.y)
		cc.a = clampf(p.z + 0.5, 0.0, 1.0)
		gC[i] = cc
		gP[i] = bP[i] + bN[i] * o_
	var st := ArrayMesh.new()
	var ga := []
	ga.resize(Mesh.ARRAY_MAX)
	ga[Mesh.ARRAY_VERTEX] = gP
	ga[Mesh.ARRAY_NORMAL] = bN
	ga[Mesh.ARRAY_TEX_UV] = base["UV"]
	ga[Mesh.ARRAY_COLOR] = gC
	ga[Mesh.ARRAY_TEX_UV2] = tailoring
	ga[Mesh.ARRAY_BONES] = base["B"]
	ga[Mesh.ARRAY_WEIGHTS] = base["W"]
	ga[Mesh.ARRAY_INDEX] = base["I"]
	var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if int(base["per"]) == 8 else 0
	st.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ga, [], {}, flags)
	st.surface_set_material(0, _mantle_mat() if traveler else _tunic_mat())
	return [st, _skirt(skel, body.skin, robe, trim, sash, o.get("apron", Color(0, 0, 0, 0)), base) if skirt else null]

static func _add_skinned(skel: Skeleton3D, body: MeshInstance3D, mesh: Mesh, nm: String) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	skel.add_child(mi)
	mi.skin = body.skin
	mi.skeleton = mi.get_path_to(skel)
	mi.transform = body.transform

## Each section runs from the lower edge around the fold to the facing.
## The boot and collar profiles share a material and a single indexed surface.
static func _tailoring(skel: Skeleton3D, skin: Skin, back: Array, o: Dictionary, leather: Color, trim: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge := trim.darkened(0.37)
	var sole := leather.darkened(0.55)
	var wrap := leather.lightened(0.105)
	# Height, half width, back and front extents along Z, dye.
	var boot := [
		[-0.012,0.064,-0.138,0.138,sole], [-0.006,0.068,-0.145,0.145,sole],
		[0.006,0.068,-0.145,0.145,sole], [0.008,0.068,-0.145,0.145,edge],
		[0.013,0.067,-0.144,0.144,edge], [0.015,0.066,-0.143,0.143,leather],
		[0.041,0.064,-0.141,0.136,leather], [0.055,0.062,-0.139,0.116,leather],
		[0.067,0.060,-0.137,0.065,wrap], [0.095,0.056,-0.134,-0.008,leather],
		[0.113,0.055,-0.135,-0.016,wrap], [0.119,0.054,-0.136,-0.017,leather],
		[0.124,0.056,-0.138,-0.015,edge], [0.136,0.055,-0.137,-0.018,edge],
		[0.14,0.052,-0.135,-0.022,leather], [0.157,0.041,-0.121,-0.041,wrap]]
	var first := 0
	for side in [-1, 1]:
		var suffix := "_l" if side > 0 else "_r"
		var bones := PackedInt32Array([_bind_index(skin, skel, "foot"+suffix),
			_bind_index(skin, skel, "ball"+suffix), _bind_index(skin, skel, "calf"+suffix), 0])
		first = _stitch(st, boot, side, bones, back, first)
	if o.get("traveler", false):
		var facing: Color = o.robe.darkened(0.52)
		var collar := [
			[1.434,0.142,-0.155,0.105,facing], [1.455,0.155,-0.157,0.115,edge],
			[1.462,0.149,-0.153,0.111,edge], [1.465,0.147,-0.151,0.109,facing],
			[1.512,0.111,-0.135,0.077,facing], [1.55,0.089,-0.115,0.054,facing],
			[1.554,0.088,-0.114,0.053,trim], [1.562,0.081,-0.107,0.048,trim],
			[1.557,0.066,-0.095,0.038,trim], [1.534,0.048,-0.076,0.012,facing],
			[1.496,0.032,-0.057,-0.004,facing]]
		_stitch(st, collar, 0, PackedInt32Array([_bind_index(skin, skel, "spine_03"),
			_bind_index(skin, skel, "neck_01"), 0, 0]), back, first)
	st.generate_normals()
	st.set_material(_cloth_mat())
	return st.commit()

static func _stitch(st: SurfaceTool, profile: Array, side: int, bones: PackedInt32Array, back: Array, first: int) -> int:
	var n := 24 if Q.is_mobile else 36
	for r in profile.size():
		var row: Array = profile[r]
		for j in n:
			var a := TAU * j / n
			var x := sin(a)
			var z := cos(a)
			var y: float = row[0]
			var weights: PackedFloat32Array
			if side == 0:
				# Dip at the overlap of the lapels. Let the upper rim turn with the neck.
				y += 0.021 * smoothstep(-0.26,0.72,-z) - pow(maxf(0.0,z), 5.0) * 0.046
				var neck := smoothstep(1.466,1.568,y) * 0.82
				weights = PackedFloat32Array([1.0-neck, neck, 0, 0])
				x *= row[1]
				z = lerpf(row[2],row[3],0.5+0.5*z)
				z += 0.029 * smoothstep(0.04,0.15,-z) * (1.0 - smoothstep(1.465,1.53,y))
			else:
				# Round the toe box, then flex its tip independently of the heel.
				z = lerpf(row[2],row[3],0.5+0.5*signf(z)*pow(absf(z),0.62))
				x = side * (0.117 + 0.017*smoothstep(-0.07,0.10,z)) + (row[1] + 0.007*smoothstep(0.0,0.085,z))*signf(x)*pow(absf(x),0.68)
				y += smoothstep(0.078,0.15,z) * 0.013
				var toe := smoothstep(0.018,0.103,z)
				var calf := smoothstep(0.066,0.144,y)
				weights = PackedFloat32Array([1.0-toe-calf, toe, calf, 0])
			st.set_color(row[4])
			st.set_bones(bones)
			st.set_weights(weights)
			st.set_uv(Vector2(float(j)/n,y))
			st.add_vertex(_blend(back,bones,weights,0,3,Vector3(x,y,z)))
			var i := first + r*n + j
			var k := first + r*n + (j+1)%n
			if r > 0:
				for index in [i-n,k,k-n,i-n,i,k]:
					st.add_index(index)
			elif side != 0 and j > 0 and j < n-1:
				for index in [first,i,k]:
					st.add_index(index)
	return first + n*profile.size()

const SKIRT_TOP := 1.02
const GIRTH_ROWS := 12
const GIRTH_ARC := 32

## Half widths of the skirt pattern, side to side and front to back, t of the way down.
static func _skirt_r(t: float) -> Vector2:
	return Vector2(lerpf(0.172, 0.268, pow(t, 0.9)), lerpf(0.13, 0.208, pow(t, 0.9)))

## How far this body fills the skirt pattern round the hips (1 is right up to the cloth),
## by height and by direction. Measured once for each body shape.
static func _girth(base: Dictionary) -> PackedFloat32Array:
	if base.has("girth"):
		return base["girth"]
	var g := PackedFloat32Array()
	g.resize(GIRTH_ROWS * GIRTH_ARC)
	var R: PackedVector3Array = base["R"]
	var cls: PackedInt32Array = base["cls"]
	for i in R.size():
		var p := R[i]
		var t := (SKIRT_TOP - p.y) / 0.66
		if t < -0.04 or t > 0.5 or not cls[i] in [1, 2] or absf(p.x) > 0.3:
			continue
		var w := _skirt_r(maxf(t, 0.0))
		var q := Vector2(p.x / w.x, (p.z + 0.03) / w.y)
		var row := clampi(int(t / 0.5 * GIRTH_ROWS), 0, GIRTH_ROWS - 1)
		var arc := int(fposmod(q.angle(), TAU) / TAU * GIRTH_ARC) % GIRTH_ARC
		# The body is only sampled at its vertices, so each speaks for its neighbours too.
		for dr in [-1, 0, 1]:
			for da in [-1, 0, 1]:
				var rr: int = row + dr
				if rr >= 0 and rr < GIRTH_ROWS:
					var k: int = rr * GIRTH_ARC + posmod(arc + da, GIRTH_ARC)
					g[k] = maxf(g[k], q.length())
	# What is let out above hangs down below.
	for row in range(1, GIRTH_ROWS):
		for arc in GIRTH_ARC:
			g[row * GIRTH_ARC + arc] = maxf(g[row * GIRTH_ARC + arc], g[(row - 1) * GIRTH_ARC + arc] - 0.03)
	base["girth"] = g
	return g

static func _ease_at(g: PackedFloat32Array, t: float, a: float) -> float:
	var y := clampf(t / 0.5 * GIRTH_ROWS - 0.5, 0.0, GIRTH_ROWS - 1.0)
	var x := fposmod(a, TAU) / TAU * GIRTH_ARC - 0.5
	var r0 := int(y)
	var r1 := mini(r0 + 1, GIRTH_ROWS - 1)
	var c0 := posmod(floori(x), GIRTH_ARC)
	var c1 := (c0 + 1) % GIRTH_ARC
	var fx := x - floorf(x)
	var top := lerpf(g[r0 * GIRTH_ARC + c0], g[r0 * GIRTH_ARC + c1], fx)
	var low := lerpf(g[r1 * GIRTH_ARC + c0], g[r1 * GIRTH_ARC + c1], fx)
	var full := lerpf(top, low, y - r0) + lerpf(0.03, 0.09, smoothstep(0.0, 0.05, t))
	return lerpf(maxf(1.0, full), 1.0, smoothstep(0.55, 1.0, t))

## The long hem of the robe below the sash, split at the front, weighted to the
## pelvis at the top and to each thigh lower down so it swings with the legs.
static func _skirt(skel: Skeleton3D, skin: Skin, robe: Color, trim: Color, sash: Color, apron: Color, base: Dictionary) -> ArrayMesh:
	var back: Array = base["back"]
	var girth := _girth(base)
	var bp := _bind_index(skin, skel, "pelvis")
	var bl := _bind_index(skin, skel, "thigh_l")
	var br := _bind_index(skin, skel, "thigh_r")
	var cl := _bind_index(skin, skel, "calf_l")
	var cr := _bind_index(skin, skel, "calf_r")
	var segs := 44 if Q.is_mobile else 68
	# Folds hang from the sash and open toward the hem: broad ones, with a finer set between.
	var fold_at := func(a: float, t: float) -> float:
		var broad := sin(a * 9.0 + 0.5 * t + 0.6 * sin(a * 2.0))
		return (signf(broad) * pow(absf(broad), 0.75) * 0.8 + 0.3 * sin(a * 19.0 + 1.3)) / 1.1
	# Close row pairs give both trim bands a sharp edge.
	var ts := [0.0, 0.05, 0.055, 0.14, 0.28, 0.42, 0.56, 0.7, 0.82, 0.845, 0.85, 0.87, 0.875, 0.93, 0.935, 1.0]
	var rows := ts.size()
	var y0 := SKIRT_TOP
	var y1 := 0.36
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verts := []
	for r in rows:
		var t: float = ts[r]
		var y := lerpf(y0, y1, t)
		var rx := _skirt_r(t).x
		var rz := _skirt_r(t).y
		var deep := 0.004 + 0.021 * pow(t, 0.85)
		var row := []
		for s in segs + 1:
			# Leave a small gap at the front centre so the hem parts when walking.
			var gap := 0.36 * t * t
			var a := lerpf(-PI + gap * 0.5, PI - gap * 0.5, float(s) / segs) - PI * 0.5
			var fold: float = fold_at.call(a, t)
			var pleat := fold * deep
			# The way the cloth faces, folds and all, so light and shade follow each pleat.
			var turn: float = (fold_at.call(a + 0.03, t) - fold_at.call(a - 0.03, t)) / 0.06 * deep / (rx + pleat)
			var face := Vector3(cos(a) * rz + sin(a) * turn * rz, 0.03, sin(a) * rx - cos(a) * turn * rx).normalized()
			# Let out where the hips are fuller than the pattern.
			var ease := _ease_at(girth, t, a)
			var x := cos(a) * (rx + pleat) * ease
			var z := sin(a) * (rz + pleat) * ease - 0.03
			var p := Vector3(x, y, z)
			# Separate the panels over the knees and leave ease across the back.
			var front := smoothstep(0.01, 0.12, z)
			var side := clampf(x / lerpf(0.136, 0.045, front), -1.0, 1.0)
			var wl := clampf(0.5 + 0.5 * side, 0.0, 1.0)
			var leg := smoothstep(0.0, 0.66, t) * (0.83 + 0.17 * front)
			var low := smoothstep(0.64, 1.0, t) * 0.35
			var c := robe.darkened(clampf(0.16 - fold * 0.2, 0.0, 0.4) * (0.3 + 0.7 * t))
			# The overlapping panel and piping follow the weighted pleats.
			if z < -0.095 and absf(x) < 0.074 + t * 0.039:
				c = c.darkened(0.24)
			if t <= 0.05:
				c = sash                                    # the lower edge of the sash, cut straight
			if t >= 0.82:
				c = robe.darkened(0.46)
			if t >= 0.87 and t < 0.93:
				c = trim.darkened(0.42) if s % 4 == 0 else robe.darkened(0.54)
			if t >= 0.935 or (t >= 0.85 and t <= 0.87):
				c = trim
			if apron.a > 0.0 and z > 0.05 and absf(x) < 0.16 and r < rows - 3:
				c = apron
			var bones := PackedInt32Array([bp, bl, br, cl if x > 0.0 else cr])
			var weights := PackedFloat32Array([1.0 - leg, leg * wl * (1.0 - low), leg * (1.0 - wl) * (1.0 - low), leg * low])
			# Cut on the reference body, worn on this one.
			row.append([_blend(back, bones, weights, 0, 4, p), face, Vector2(float(s) / segs * 3.0, t * 2.0), c,
				bones, weights])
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
	skel.set_meta("brim", true)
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
		var straw_mat := ShaderMaterial.new()
		straw_mat.shader = preload("res://shaders/straw.gdshader")
		_straw_hat.surface_set_material(0, straw_mat)
	var hat := MeshInstance3D.new()
	hat.mesh = _straw_hat
	at.add_child(hat)
	hat.position = Vector3(0, 0.207, -0.012)
	hat.rotation.x = -0.15

## The modelled hairstyle a figure wears, if any: women wear the long hair or
## the paired buns, a man with a short dark beard wears the modelled beard.
static func _hairstyle(o: Dictionary) -> String:
	if not o.get("female", false) or o.get("hair") == null or not o.get("bun", true):
		return ""
	return "Hair_Long" if o.has("long") else "Hair_Buns"

static var _hair_mats := {}

static func _hair_mat(dye: Color, src: Material) -> Material:
	var key := dye.to_html()
	if _hair_mats.has(key):
		return _hair_mats[key]
	var m := StandardMaterial3D.new()
	if src is BaseMaterial3D:
		m.albedo_texture = (src as BaseMaterial3D).albedo_texture
		m.normal_enabled = true
		m.normal_texture = (src as BaseMaterial3D).normal_texture
	# The hair texture is a pale strand map: tint it, keeping a little sheen.
	m.albedo_color = Color(dye.r * 1.5 + 0.03, dye.g * 1.5 + 0.03, dye.b * 1.5 + 0.03)
	m.roughness = 0.55
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_hair_mats[key] = m
	return m

## A modelled hair or beard mesh (CC0, modelled in the base body's rest pose),
## pinned to the head bone.
static func wear_hair(skel: Skeleton3D, style: String, dye: Color, head := Transform3D()) -> void:
	var src: Node3D = load(UBC + style + ".gltf").instantiate()
	var mi: MeshInstance3D = src.find_children("*", "MeshInstance3D", true, false)[0]
	var at := BoneAttachment3D.new()
	at.name = style
	at.bone_name = "Head"
	skel.add_child(at)
	var part := MeshInstance3D.new()
	part.name = style + "Mesh"
	part.mesh = mi.mesh
	part.material_override = _hair_mat(dye, mi.mesh.surface_get_material(0))
	at.add_child(part)
	var placed := Transform3D.IDENTITY
	var n: Node = mi
	while n != src and n is Node3D:
		placed = (n as Node3D).transform * placed
		n = n.get_parent()
	if head == Transform3D():
		head = skel.get_bone_global_rest(skel.find_bone("Head"))
	part.transform = head.affine_inverse() * placed
	src.free()

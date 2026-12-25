extends RefCounted
## Rest-space accessories fit the same rig on the hero, NPCs and scaled foes.
const Streamer := preload("res://scripts/streamer.gd")

static func _fit(sk: Skeleton3D, bone: String, batch: Kit.Batch, label: String) -> MeshInstance3D:
	var socket := BoneAttachment3D.new()
	socket.name = label
	socket.bone_name = bone
	sk.add_child(socket)
	var part := batch.instance(socket, label + "Mesh")
	part.transform = WuxiaBody.ref_fit(sk, bone)
	return part

static func _tail(part: Node3D, anchor: Vector3, length_m: float, width: float, dye: Color, side: float) -> void:
	var tail := Streamer.new()
	tail.position = anchor
	tail.length_m = length_m
	tail.width = width
	tail.dye = dye
	tail.side = side
	part.add_child(tail)

static func dress(sk: Skeleton3D, o: Dictionary) -> void:
	var traveler: bool = o.get("traveler", false)
	if traveler:
		_traveler(sk, o)
	if traveler or o.has("band") or o.has("long") or o.has("pin") or (o.has("beard") and not o.get("plates", false)):
		_hair(sk, o)
	if o.has("headwear"):
		_headwear(sk, o)
	if o.has("scarf"):
		var wrap := Kit.Batch.new()
		wrap.lathe("cloth_blue", Vector3(0, 1.52, -0.02), [Vector2(0.155, -0.08), Vector2(0.128, 0.005), Vector2(0.09, 0.025)], 18)
		var part := _fit(sk, "spine_03", wrap, "NeckWrap")
		_tail(part, Vector3(-0.072, 1.51, -0.127), 0.54, 0.07, Game.col(int(o.scarf)), -1.0)

## What is worn on the head besides the straw hat, in the reference rest pose: a head band,
## a scholar's cap, a coronet round the topknot, a helm, or the gauze of a veiled hat.
static func _headwear(sk: Skeleton3D, o: Dictionary) -> void:
	var dye: Color = o["hat_dye"]
	var hers: bool = o.get("female", false) and WuxiaBody._hairstyle(o) != ""
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var metal := 0.0
	var tails := []
	match str(o["headwear"]):
		"band":
			# Modelled hair stands further out than a cropped head.
			var at := Vector3(0.108, 0.0, 0.133) if hers else Vector3(0.095, 0.0, 0.107)
			var mid := Vector3(0, 0, -0.024 if hers else -0.014)
			_shell(st, [[1.0, 1.722, dye.darkened(0.25)], [1.03, 1.728, dye], [1.03, 1.757, dye], [0.99, 1.764, dye.darkened(0.25)]], at, mid)
			tails = [[Vector3(-0.012, 1.74, mid.z - at.z), 0.3, 0.036, -1.0], [Vector3(0.014, 1.735, mid.z - at.z), 0.22, 0.03, 1.0]]
		"cap":
			var at := Vector3(0.106, 0.0, 0.117)
			_shell(st, [[1.0, 1.722, dye.darkened(0.4)], [1.05, 1.727, dye.darkened(0.3)], [1.06, 1.765, dye.darkened(0.3)], [1.01, 1.772, dye.darkened(0.45)],
				[1.05, 1.80, dye], [1.03, 1.845, dye], [0.88, 1.885, dye.lightened(0.06)], [0.5, 1.898, dye.lightened(0.06)], [0.0, 1.892, dye]], at, Vector3(0, 0, -0.016))
			tails = [[Vector3(-0.028, 1.755, -0.133), 0.26, 0.046, -1.0], [Vector3(0.028, 1.755, -0.133), 0.26, 0.046, 1.0]]
		"crown":
			metal = 0.55
			var gold := Color(0.86, 0.7, 0.34)
			var jade := Color(0.3, 0.68, 0.5)
			var mid := Vector3(0, 0.022 if hers else 0.0, -0.045)
			_shell(st, [[1.0, 1.79, gold.darkened(0.3)], [1.08, 1.794, gold], [1.05, 1.806, gold], [1.0, 1.808, jade], [1.12, 1.846, jade], [1.1, 1.85, gold], [1.0, 1.846, gold.darkened(0.3)]], Vector3(0.06, 0, 0.06), mid)
			for i in 7:
				var a := TAU * i / 7.0
				var tall := 0.03 if i == 0 else 0.018
				_shell(st, [[1.0, 1.846, gold], [0.75, 1.846 + tall * 0.6, gold], [0.0, 1.852 + tall, gold]], Vector3(0.011, 0, 0.011), mid + Vector3(sin(a), 0, cos(a)) * 0.063, 0.0, TAU, 6)
			# The pin that holds it goes through from side to side.
			for side in [-1.0, 1.0]:
				_shell(st, [[1.0, 1.816, gold], [1.4, 1.822, jade], [1.0, 1.828, gold]], Vector3(0.009, 0, 0.009), mid + Vector3(side * 0.094, 0, 0), 0.0, TAU, 8)
				_shell(st, [[1.0, 1.819, gold], [1.0, 1.825, gold]], Vector3(0.03, 0, 0.004), mid + Vector3(side * 0.066, 0, 0), 0.0, TAU, 8)
		"helm":
			metal = 0.7
			var brass := Color(0.72, 0.55, 0.28)
			var at := Vector3(0.112, 0.0, 0.124)
			var mid := Vector3(0, 0, -0.014)
			_shell(st, [[1.0, 1.728, dye.darkened(0.5)], [1.1, 1.73, brass], [1.1, 1.748, brass], [1.03, 1.752, dye.darkened(0.3)], [1.02, 1.79, dye], [0.92, 1.838, dye.lightened(0.05)],
				[0.68, 1.876, dye.lightened(0.08)], [0.3, 1.898, dye.lightened(0.1)], [0.2, 1.9, brass], [0.16, 1.915, brass], [0.08, 1.925, brass], [0.05, 1.95, brass], [0.0, 1.955, brass]], at, mid)
			# Three rows of plates guard the ears and the neck, open at the face.
			for i in 3:
				var y := 1.742 - i * 0.042
				var w := 1.05 + i * 0.09
				_shell(st, [[w + 0.1, y - 0.05, brass], [w + 0.09, y - 0.044, dye.darkened(0.12)], [w, y, dye.darkened(0.25)]], at, mid, 0.95, TAU - 0.95)
			_shell(st, [[1.0, 1.752, brass], [0.85, 1.79, brass], [0.0, 1.815, brass]], Vector3(0.018, 0, 0.007), Vector3(0, 0, 0.112), 0.0, TAU, 8)
			dye = Color(0.7, 0.12, 0.09)
			tails = [[Vector3(0, 1.94, -0.02), 0.2, 0.05, 1.0]]
		"veil":
			var thin := Color(dye.lightened(0.12), 0.5)
			_shell(st, [[1.0, 1.60, Color(thin, 0.62)], [0.985, 1.607, thin], [0.95, 1.735, thin]], Vector3(0.3, 0, 0.3), Vector3(0, 0, -0.02), 0.8, TAU - 0.8, 40)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, _head_mat(metal, str(o["headwear"]) == "veil"))
	var socket := BoneAttachment3D.new()
	socket.name = "Headwear"
	socket.bone_name = "Head"
	sk.add_child(socket)
	var part := MeshInstance3D.new()
	part.name = "HeadwearMesh"
	part.mesh = mesh
	part.transform = WuxiaBody.ref_fit(sk, "Head")
	if str(o["headwear"]) == "veil":
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	socket.add_child(part)
	for t in tails:
		_tail(part, t[0], t[1], t[2], dye, t[3])

static var _head_mats := {}

static func _head_mat(metal: float, gauze: bool) -> StandardMaterial3D:
	var key := "%.2f%s" % [metal, gauze]
	if not _head_mats.has(key):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.metallic = metal
		m.roughness = 0.38 if metal > 0.0 else 0.85
		if gauze:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_head_mats[key] = m
	return _head_mats[key]

## A turned shell: rows of [scale, height, dye] from the bottom up, oval as `at` is, from
## angle a0 round to a1 (0 is the front).
static func _shell(st: SurfaceTool, rows: Array, at: Vector3, mid: Vector3, a0 := 0.0, a1 := TAU, n := 26) -> void:
	for r in rows.size() - 1:
		for j in n:
			for c in [[0, 0], [1, 1], [0, 1], [0, 0], [1, 0], [1, 1]]:
				var row: Array = rows[r + c[0]]
				var a := lerpf(a0, a1, float(j + c[1]) / n)
				st.set_color(row[2])
				st.add_vertex(mid + Vector3(sin(a) * at.x * row[0], row[1], cos(a) * at.z * row[0]))

static func _traveler(sk: Skeleton3D, o: Dictionary) -> void:
	var belt := Kit.Batch.new()
	belt.xf = Transform3D(Basis.from_scale(Vector3(1, 1, 0.83)), Vector3(0, 1.01, -0.026))
	belt.lathe("indigo", Vector3.ZERO, [Vector2(0.14,-0.052), Vector2(0.184,-0.042),
		Vector2(0.18,0.061), Vector2(0.148,0.072)], 32)
	for h in [-0.039, 0.044]:
		belt.cyl("bronze", Vector3(0,h,0), 0.185 if h < 0 else 0.182, 0.008, 32)
	for side in [-1, 1]:
		var p := Vector3(0, 0.008, 0.183 * side)
		belt.box("gold", p, Vector3(0.077,0.077,0.018), Basis(Vector3.BACK, PI/4.0))
		belt.box("teal", p + Vector3(0,0,side*0.012), Vector3(0.054,0.054,0.015), Basis(Vector3.BACK, PI/4.0))
		belt.box("gold", p + Vector3(0,0,side*0.024), Vector3(0.025,0.025,0.015))
	var part := _fit(sk, "pelvis", belt, "JadeBelt")
	_tail(part, Vector3(-0.033, 1.01, -0.18), 0.48, 0.069, o.robe.darkened(0.53), -1.0)
	_tail(part, Vector3(0.032, 1.01, -0.18), 0.37, 0.056, o.trim.darkened(0.12), 1.0)

static func _hair(sk: Skeleton3D, o: Dictionary) -> void:
	var b := Kit.Batch.new()
	if o.get("traveler", false):
		# Taper the hair into short swept locks in front of the ears.
		for side in [-1, 1]:
			for i in 6:
				var root := Vector3(side*(0.055 + i*0.004), 1.759, 0.035 - i*0.007)
				var tip := Vector3(side*(0.076 + i*0.0009), 1.687 + 0.007*absf(i-3) + 0.004*sin(5*i), 0.024 - i*0.004)
				b.rod("dark", root, tip, 0.013, 0.0005, 9)
	if o.has("band"):
		b.xf = Transform3D(Basis.from_scale(Vector3(1,1,1.09)), Vector3(0,1.735,-0.018))
		b.lathe("cloth", Vector3.ZERO, [Vector2(0.092,-0.022),Vector2(0.094,-0.016),
			Vector2(0.094,0.019),Vector2(0.092,0.025)], 22)
		b.box("bronze", Vector3(0,0,0.096), Vector3(0.032,0.032,0.007), Basis(Vector3.BACK, PI/4.0))
		b.xf = Transform3D.IDENTITY
	if o.has("beard") and not o.get("plates", false) and Game.col(int(o.beard)).v <= 0.48:
		# A short dark beard: the modelled one (CC0), in the reference rest pose.
		WuxiaBody.wear_hair(sk, "Hair_Beard", Game.col(int(o.beard)), WuxiaBody.ref_rest(sk, "Head"))
	elif o.has("beard") and not o.get("plates", false):
		b.xf = Transform3D(Basis.from_scale(Vector3(1,1,0.66)),Vector3(0,1.591,0.057))
		b.lathe("dark",Vector3.ZERO,[Vector2(0.005,-0.17),
			Vector2(0.043,-0.012),Vector2(0.056,0.028),Vector2(0.05,0.044)],14)
	if o.has("long"):
		b.xf = Transform3D(Basis.IDENTITY, Vector3(0,1.727,-0.099))
		b.lathe("dark", Vector3.ZERO, [Vector2(0.029,-0.093), Vector2(0.062,-0.035),Vector2(0.047,0.036), Vector2(0,0.053)],16)
		b.cyl("gold", Vector3(0,-0.088,0),0.038,0.022)
		if o.has("pin"):
			b.box("gold",Vector3(0,0,0),Vector3(0.205,0.007,0.007),Basis(Vector3.BACK,0.19))
			b.box("teal",Vector3(0.1,0.019,0),Vector3(0.025,0.025,0.018),Basis(Vector3.BACK,0.7))
	if b.tools.is_empty():
		return
	var part := _fit(sk, "Head", b, "HairDetails")
	for i in part.mesh.get_surface_count():
		var mat := part.mesh.surface_get_material(i)
		if mat == Kit.mat("dark") or mat == Kit.mat("cloth"):
			var color: Color = o.get("hair", Color("251b18")) if o.has("long") or o.get("traveler", false) else Game.col(int(o.get("beard", 0x201916)))
			if mat == Kit.mat("cloth"):
				color = Game.col(int(o.band))
			var dyed: StandardMaterial3D = mat.duplicate()
			dyed.albedo_color = color
			part.set_surface_override_material(i, dyed)
	if o.has("long"):
		_tail(part, Vector3(0,1.655,-0.11), 0.373, 0.083, o.get("hair", Color("251b18")), 0.0)
	elif o.has("band"):
		_tail(part, Vector3(0,1.731,-0.113),0.215,0.04,Game.col(int(o.band)),1.0)

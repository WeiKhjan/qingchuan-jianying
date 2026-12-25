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
	if o.has("band") or o.has("long") or o.has("pin") or (o.has("beard") and not o.get("plates", false)):
		_hair(sk, o)
	if o.has("scarf"):
		var wrap := Kit.Batch.new()
		wrap.lathe("cloth_blue", Vector3(0, 1.52, -0.02), [Vector2(0.155, -0.08), Vector2(0.128, 0.005), Vector2(0.09, 0.025)], 18)
		var part := _fit(sk, "spine_03", wrap, "NeckWrap")
		_tail(part, Vector3(-0.072, 1.51, -0.127), 0.54, 0.07, Game.col(int(o.scarf)), -1.0)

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
	var mantle := Kit.Batch.new()
	mantle.xf = Transform3D(Basis.from_scale(Vector3(1, 1, 0.85)),Vector3(0,1.5,-0.02))
	# High folded collar with separate piping and an inner facing.
	mantle.lathe("indigo", Vector3.ZERO, [Vector2(0.171,-0.053),Vector2(0.135,-0.008),
		Vector2(0.099,0.043),Vector2(0.1,0.061),Vector2(0.078,0.061)], 28)
	mantle.lathe("bronze", Vector3.ZERO, [Vector2(0.172,-0.053), Vector2(0.166,-0.044)], 28)
	mantle.lathe("cloth", Vector3.ZERO, [Vector2(0.102,0.055),Vector2(0.095,0.068),
		Vector2(0.066,0.067),Vector2(0.071,0.049)], 28)
	_fit(sk, "spine_03", mantle, "TravelCollar")

static func _hair(sk: Skeleton3D, o: Dictionary) -> void:
	var b := Kit.Batch.new()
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
			var color: Color = o.get("hair", Color("251b18")) if o.has("long") else Game.col(int(o.get("beard", 0x201916)))
			if mat == Kit.mat("cloth"):
				color = Game.col(int(o.band))
			var dyed: StandardMaterial3D = mat.duplicate()
			dyed.albedo_color = color
			part.set_surface_override_material(i, dyed)
	if o.has("long"):
		_tail(part, Vector3(0,1.655,-0.11), 0.373, 0.083, o.get("hair", Color("251b18")), 0.0)
	elif o.has("band"):
		_tail(part, Vector3(0,1.731,-0.113),0.215,0.04,Game.col(int(o.band)),1.0)

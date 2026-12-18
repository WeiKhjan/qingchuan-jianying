extends RefCounted
## Ironback's lacquered lamellar armour. Each piece is built in the
## skeleton's rest space and follows the appropriate bone in combat.

static func _fit(sk: Skeleton3D, bone: String, b: Kit.Batch, part: String) -> void:
	var at := BoneAttachment3D.new()
	at.name = part
	at.bone_name = bone
	sk.add_child(at)
	var mesh := b.instance(at, part + "Mesh")
	mesh.transform = sk.get_bone_global_rest(sk.find_bone(bone)).affine_inverse()

static func dress(sk: Skeleton3D) -> void:
	var helm := Kit.Batch.new()
	helm.xf = Transform3D(Basis.from_scale(Vector3(1, 1, 1.12)), Vector3(0, 1.73, -0.012))
	helm.lathe("iron", Vector3.ZERO, [Vector2(0.125, -0.01), Vector2(0.119, 0.044), Vector2(0.085, 0.107), Vector2(0.02, 0.147)], 16)
	helm.lathe("bronze", Vector3.ZERO, [Vector2(0.14, -0.008), Vector2(0.132, 0.009), Vector2(0.118, 0.017)], 16)
	helm.lathe("flag_red", Vector3.ZERO, [Vector2(0.023, 0.137), Vector2(0.054, 0.196), Vector2(0.064, 0.248), Vector2(0, 0.264)], 10)
	helm.cyl("gold", Vector3(0, 0.13, 0), 0.032, 0.038)
	for side in [-1, 1]:
		helm.box("iron", Vector3(side * 0.112, -0.075, -0.035), Vector3(0.023, 0.155, 0.131), Basis(Vector3.BACK, 0.14 * side))
		helm.box("bronze", Vector3(side * 0.107, -0.14, -0.035), Vector3(0.052, 0.018, 0.138))
	helm.box("gold", Vector3(0, 0.016, 0.124), Vector3(0.053, 0.053, 0.015), Basis(Vector3.BACK, PI * 0.25))
	helm.lathe("dark", Vector3(0, -0.22, 0.077), [Vector2(0.014, 0), Vector2(0.055, 0.074), Vector2(0.063, 0.111)], 10)
	_fit(sk, "Head", helm, "WolfHelm")
	var chest := Kit.Batch.new()
	chest.xf = Transform3D(Basis.from_scale(Vector3(1.0, 1, 0.72)), Vector3(0, 1.18, 0))
	for i in 4:
		var r := 0.206 + i * 0.012
		var row := Vector3.UP * (0.064 * i)
		chest.lathe("iron", row, [Vector2(r, 0.0), Vector2(r - 0.009, 0.087)], 16)
		chest.lathe("bronze", row, [Vector2(r + 0.002, 0), Vector2(r, 0.011)], 16)
	chest.lathe("flag_red", Vector3.ZERO, [Vector2(0.225, 0.261), Vector2(0.235, 0.314), Vector2(0.124, 0.377)], 16)
	chest.xf = Transform3D(Basis(Vector3.RIGHT, -0.075), Vector3(0, 1.354, 0.18))
	chest.box("bronze", Vector3.ZERO, Vector3(0.144, 0.144, 0.034), Basis(Vector3.BACK, PI * 0.25))
	chest.box("lacquer", Vector3(0, 0, 0.02), Vector3(0.116, 0.116, 0.02), Basis(Vector3.BACK, PI * 0.25))
	chest.box("gold", Vector3(0, 0, 0.03), Vector3(0.054, 0.054, 0.016), Basis(Vector3.BACK, PI * 0.25))
	_fit(sk, "spine_03", chest, "WolfCuirass")
	for side in [-1, 1]:
		var arm := Kit.Batch.new()
		arm.xf = Transform3D(Basis(Vector3.BACK, side * PI * 0.5), Vector3(side * 0.38, 1.456, -0.068))
		for i in 3:
			var r := 0.126 + i * 0.014
			var row := Vector3.UP * (i * 0.064)
			arm.lathe("iron", row, [Vector2(r, 0), Vector2(r - 0.016, 0.084)], 12)
			arm.lathe("bronze", row, [Vector2(r + 0.004, 0), Vector2(r, 0.016)], 12)
		arm.lathe("iron", Vector3.ZERO, [Vector2(0.14, 0.207), Vector2(0.115, 0.26), Vector2(0, 0.29)], 12)
		_fit(sk, "upperarm_l" if side > 0 else "upperarm_r", arm, "WolfGuardL" if side > 0 else "WolfGuardR")

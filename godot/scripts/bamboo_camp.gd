extends RefCounted
## The local +Z axis follows the road back towards Qingchuan. Keep the
## inner six metres open for the boss, both escorts and the camera.

const CENTER := Vector3(18, 0, -10)
const TRAIL_SCALE := 4.0
const MASK_SIZE := 288
const SOIL := "res://assets/polyhaven/textures/forrest_ground_01/"
const FLAG := preload("res://shaders/wolf_standard.gdshader")

static func _paint(img: Image, start: Vector3, end: Vector3, r: float) -> void:
	var a := Vector2(start.x, start.z) * TRAIL_SCALE + Vector2.ONE * MASK_SIZE * 0.5
	var b := Vector2(end.x, end.z) * TRAIL_SCALE + Vector2.ONE * MASK_SIZE * 0.5
	var radius := r * TRAIL_SCALE
	var lo := Vector2i((a.min(b) - Vector2.ONE * (radius + 4.0)).floor()).max(Vector2i.ZERO)
	var hi := Vector2i((a.max(b) + Vector2.ONE * (radius + 4.0)).ceil()).min(Vector2i.ONE * MASK_SIZE)
	for x in range(lo.x, hi.x):
		for y in range(lo.y, hi.y):
			var p := Vector2(x + 0.5, y + 0.5)
			var near := a if a == b else Geometry2D.get_closest_point_to_segment(p, a, b)
			var worn := smoothstep(-3.8, 3.8, radius - p.distance_to(near))
			if worn > img.get_pixel(x, y).r:
				img.set_pixel(x, y, Color(worn, 0, 0))

static func floor_material(roads: Array) -> ShaderMaterial:
	var mask := Image.create(MASK_SIZE, MASK_SIZE, false, Image.FORMAT_R8)
	for road in roads:
		_paint(mask, road[0], road[1], float(road[2]) * 0.5)
	_paint(mask, CENTER, CENTER, 7.3)
	mask.generate_mipmaps()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/bamboo_ground.gdshader")
	m.set_shader_parameter("trails", ImageTexture.create_from_image(mask))
	m.set_shader_parameter("soil", Stock.take(SOIL + "diff.jpg"))
	m.set_shader_parameter("relief", Stock.take(SOIL + "nor.jpg"))
	return m

static func _standard(area, frame: Transform3D, x: float, z: float, top: float) -> void:
	var flag := MeshInstance3D.new()
	flag.name = "WolfStandard"
	var cloth := PlaneMesh.new()
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.size = Vector2(1.22, 2.55)
	cloth.subdivide_width = 10
	cloth.subdivide_depth = 14
	var m := ShaderMaterial.new()
	m.shader = FLAG
	m.set_shader_parameter("offset", x + z)
	cloth.material = m
	flag.mesh = cloth
	flag.transform = frame * Transform3D(Basis.IDENTITY, Vector3(x, top - 1.275, z))
	area.add_child(flag)

static func build(area) -> void:
	var yaw := atan2(-10.0, 6.0)
	var camp := Transform3D(Basis(Vector3.UP, yaw), CENTER)
	var gate := camp.translated_local(Vector3.BACK * 8.4)
	area.camp_gate = gate
	# Soft light through the canopy. Keep a face and weapon highlight even
	# when the main light is occluded by the roof above the entrance.
	var skylight := SpotLight3D.new()
	skylight.name = "CanopyOpening"
	skylight.light_color = Color("fff1cf")
	skylight.light_energy = 1.9
	skylight.spot_attenuation = 0.28
	skylight.spot_range = 15.5
	skylight.spot_angle = 47
	skylight.spot_angle_attenuation = 0.85
	skylight.light_volumetric_fog_energy = 0.0
	skylight.position = camp * Vector3(2.7, 6.6, 6.9)
	area.add_child(skylight)
	skylight.look_at(CENTER + Vector3.UP)
	var b := Kit.Batch.new()
	b.xf = gate
	for side in [-1, 1]:
		var col := Vector3(side * 3.55, 0, 0)
		b.cyl("wood", col, 0.22, 4.9)
		b.lathe("stone", col, [Vector2(0.44, 0), Vector2(0.44, 0.29), Vector2(0.31, 0.48), Vector2(0.22, 0.48)])
		for h in [0.55, 0.74, 3.55, 4.23]:
			b.cyl("bronze", col + Vector3.UP * h, 0.235, 0.07)
		Kit.solid_cyl(area, gate * col, 0.4, 4.8)
		b.box("wood", col + Vector3(0, 4.55, 0), Vector3(0.38, 0.28, 2.8))
		b.box("wood", col + Vector3(-side * 0.62, 3.89, 0), Vector3(1.6, 0.19, 0.2), Basis(Vector3.BACK, -side * 0.68))
		b.box("bronze", Vector3(4.28 * side, 4.12, 0.26), Vector3(1.78, 0.08, 0.1))
		_standard(area, gate, 4.28 * side, 0.28, 4.09)
		area._paper_lantern(area, gate * Vector3(2.42 * side, 4.04, 0.68), 0.35, true, true)
		area._roof_side(b, side, 4.69, 0.95, 0.0, 1.55, 10.8, 0.64, false)
	b.box("wood", Vector3(0, 4.42, 0), Vector3(9.8, 0.52, 0.55))
	b.box("lacquer", Vector3(0, 4.11, 0), Vector3(8.2, 0.12, 0.42))
	b.box("roof", Vector3(0, 5.68, 0), Vector3(10.62, 0.23, 0.34))
	b.box("gold", Vector3(0, 4.32, 0.34), Vector3(2.3, 1.06, 0.1))
	b.box("dark", Vector3(0, 4.32, 0.41), Vector3(2.2, 0.97, 0.08))
	area._sign("狼", gate * Vector3(0, 4.32, 0.46), yaw, 174)
	# A gap on each flank leaves a second way out during the fight.
	for side in [-1, 1]:
		for k in [0, 1, 2, 4, 5, 6]:
			var angle: float = side * (0.545 + k * 0.305)
			b.xf = camp * Transform3D(Basis(Vector3.UP, angle), Vector3.ZERO).translated_local(Vector3.BACK * 9.1)
			for j in 9:
				var h := 1.65 + 0.22 * sin(j * 3.4 + k) + (0.4 if j == 0 else 0.0)
				var at := Vector3((j - 4) * 0.31, 0, 0)
				b.lathe("wood_old", at, [Vector2(0.15, 0), Vector2(0.14, h), Vector2(0.004, h + 0.32)], 6)
			for height in [0.45, 1.4]:
				b.box("wood", Vector3(0, height, 0.14), Vector3(2.85, 0.15, 0.12))
			Kit.solid(area, b.xf * Vector3.UP, Vector3(2.8, 2, 0.32), yaw + angle)
	var lodge := camp * Vector3(0, 0, -10.8)
	area._house(lodge, yaw, 8.4, 4.6, 1, "plaster_old")
	area._avoid.append([lodge.x, lodge.z, 5.0])
	for side in [-1, 1]:
		_standard(area, camp, side * 3.3, -8.08, 3.49)
		area._paper_lantern(area, camp * Vector3(side * 1.82, 3.25, -7.92), 0.28, true, false)
		var tent := camp * Vector3(7.82 * side, 0, -0.7)
		b.xf = Transform3D(Basis(Vector3.UP, yaw - side * 1.46), tent)
		b.lathe("tent", Vector3.ZERO, [Vector2(1.65, 0.0), Vector2(1.4, 1.65), Vector2(0.72, 2.13), Vector2(0.04, 2.98)], 12)
		b.lathe("flag_red", Vector3.ZERO, [Vector2(1.47, 1.43), Vector2(1.45, 1.66), Vector2(1.3, 1.77)], 12)
		b.box("dark", Vector3(0, 0.82, 1.52), Vector3(0.92, 1.65, 0.12), Basis(Vector3.RIGHT, -0.16))
		for s in [-1, 1]:
			b.cyl("wood", Vector3(s * 0.56, 0, 1.61), 0.047, 1.88, 6)
		b.cyl("wood", Vector3(0, 0, 0), 0.06, 3.36, 6)
		Kit.solid_cyl(area, tent, 1.63, 2.7)
	b.xf = Transform3D.IDENTITY
	var hearth := camp * Vector3(-4.24, 0, -5.85)
	area._fire(b, hearth.x, hearth.z)
	b.instance(area, "WolfCamp")

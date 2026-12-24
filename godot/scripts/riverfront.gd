extends RefCounted
## Decorative scenery beyond the dock's stone river wall. Keep it in the
## existing batches and use no area random draws or collision shapes.

# x, z and heading. The first hull carries the red sail.
const MOORINGS := [[-10, -21, 0.12], [11, -23, -0.18], [23, -19, 0.32], [-24, -26, -0.4]]

static func bind_water(ground: MeshInstance3D) -> void:
	var base := Kit.mat("water") as ShaderMaterial
	if not base:  # Still water on low quality.
		return
	var hulls := PackedVector4Array()
	for m in MOORINGS:
		hulls.append(Vector4(m[0], m[1], cos(m[2]), -sin(m[2])))
	for i in ground.mesh.get_surface_count():
		if ground.mesh.surface_get_material(i) == base:
			# Do not carry the boats into the cached material used by other maps.
			var river := base.duplicate() as ShaderMaterial
			river.set_shader_parameter("moorings", hulls)
			river.set_shader_parameter("harbor", true)
			ground.set_surface_override_material(i, river)
			return

static func jetty(b: Kit.Batch) -> void:
	for side in [-1, 1]:
		b.box("wood", Vector3(side * 1.12, 0.22, -21.5), Vector3(0.22, 0.26, 15))
		var last := Vector3.ZERO
		for z in [-15.5, -19.5, -23.5, -27.5]:
			var post := Vector3(side * 1.45, 0, z)
			b.cyl("wood", post + Vector3.DOWN * 0.4, 0.14, 1.8, 9)
			for coil in 3:
				b.cyl("hemp", post + Vector3.UP * (1.06 + 0.056 * coil), 0.164, 0.05, 9)
			var tie := post + Vector3.UP * 1.11
			if last != Vector3.ZERO:
				var start := last
				for i in range(1, 9):
					var t := i / 8.0
					var end := last.lerp(tie, t) + Vector3.DOWN * (1.28 * t * (1.0 - t))
					b.rod("hemp", start, end, 0.028, 0.028, 5)
					start = end
			last = tie
	for i in 50:
		var at := Vector3(0, 0.37 + 0.006 * sin(i * 7.1), -14.15 - i * 0.3)
		b.box("wood_old", at, Vector3(3.2 + 0.07 * cos(i * 4.4), 0.12, 0.286))

# Each station specifies distance along the keel, gunwale height and half-beam.
# The sheer rises towards the ends while the lower hull tucks under the rail.
const STATIONS := [
	Vector3(-3.18, 0.96, 0.24), Vector3(-2.65, 0.75, 0.57),
	Vector3(-1.7, 0.6, 0.77), Vector3(-0.5, 0.56, 0.82),
	Vector3(0.9, 0.56, 0.8), Vector3(1.95, 0.66, 0.68),
	Vector3(2.8, 0.91, 0.34), Vector3(3.28, 1.22, 0.045),
]

static func _chine(p: Vector3) -> Vector3:
	return Vector3(p.x * 0.83, p.y * 0.55 - 0.62, p.z * 0.55)

static func _plank(b: Kit.Batch, a: Vector3, c: Vector3) -> void:
	var d := _chine(c)
	var e := _chine(a)
	var normal := (e - a).cross(c - a).normalized()
	var uv := []
	for p in [a, c, d, e]:
		uv.append(Vector2(p.x, -p.y) / Kit.tile("wood_old"))
	b.quad("wood_old", [a, c, d, e], [normal, normal, normal, normal], uv)

static func sampan(b: Kit.Batch) -> void:
	var flip := Vector3(1, 1, -1)
	for i in range(1, STATIONS.size()):
		var a: Vector3 = STATIONS[i - 1]
		var c: Vector3 = STATIONS[i]
		_plank(b, a, c)
		_plank(b, c * flip, a * flip)
		b.rod("wood", a, c, 0.063, 0.063)
		b.rod("wood", a * flip, c * flip, 0.063, 0.063)
		var deck := [a, c, c * flip, a * flip]
		var uv := []
		for p in deck:
			uv.append(Vector2(p.x, p.z) / Kit.tile("wood_old"))
		b.quad("wood_old", deck, [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], uv)
	_plank(b, STATIONS.front() * flip, STATIONS.front())
	_plank(b, STATIONS.back(), STATIONS.back() * flip)
	# Arched cover with open ends and bent bamboo ribs. Leave room for the mast.
	for i in 10:
		var a := Vector3(0, sin(PI * i / 10.0), cos(PI * i / 10.0))
		var c := Vector3(0, sin(PI * (i + 1) / 10.0), cos(PI * (i + 1) / 10.0))
		var start := Vector3(-1.7, 0.61, 0)
		var end := Vector3(0.18, 0.61, 0)
		var cover := [start + a * 0.76, end + a * 0.76, end + c * 0.76, start + c * 0.76]
		b.quad("tent", cover, [a, a, c, c], [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
		for j in 4:
			var rib := start.lerp(end, j / 3.0)
			b.rod("bamboo", rib + a * 0.765, rib + c * 0.765, 0.029, 0.029, 5)
	b.rod("bamboo", Vector3(1.6, 0.52, 0.3), Vector3(2.9, 3.2, 0.3), 0.04, 0.03)

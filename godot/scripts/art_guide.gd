extends MeshInstance3D
## One preview mesh per player. Reuse it for the whole hold, including re-aims.
## Vertices carry local metres in UV and the clipped radial fraction in UV2.
const GUIDE := preload("res://shaders/art_guide.gdshader")
var surface := ImmediateMesh.new()
var ink := ShaderMaterial.new()
var reach := 0.0
var _refresh := 0.0
var _facing := 0.0
var _cover := PackedFloat32Array()
var _from := Vector3.INF

func _init() -> void:
	name = "ArtGuide"
	mesh = surface
	ink.shader = GUIDE
	material_override = ink
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position.y = 0.085
	hide()

func track(world: World, origin: Vector3, face: float, k: String, level: int, t: float) -> void:
	var power := Arts.charge_power(t)
	var line := k in ["binghe", "chunyang", "chuanyun"]
	rotation.y = face if line else 0.0
	if k == "palm":
		ink.set_shader_parameter("forward_dir", Vector2(sin(face), cos(face)))
	ink.set_shader_parameter("power", power - 1.0)
	ink.set_shader_parameter("motion", t if Game.state.get("flashes", true) else 0.0)
	# Directional casts need an immediate update when the player turns.
	if visible and t < _refresh and (not line or is_equal_approx(face, _facing)):
		return
	_refresh = t + (1.0 / 15.0 if Q.level == 0 else 1.0 / 30.0)
	_facing = face
	if not visible:
		_from = Vector3.INF
	show()
	surface.clear_surfaces()
	var mode := 0
	var radius := 0.0
	var last := 0.0
	if line:
		var forward := Vector3(sin(face), 0, cos(face))
		if k == "chunyang":
			mode = 1
			var size := Arts.beam_size(level, power)
			reach = world.clear_distance(origin, forward, size.y)
			radius = size.x * 0.5
		elif k == "chuanyun":
			mode = 1
			reach = world.clear_distance(origin, forward, Arts.arrow_reach(power))
			radius = Arts.ARROW_W * 0.5
		else:
			mode = 2
			var path := world.ice_path(origin, forward, level, power)
			reach = path.y
			radius = Arts.ice_radius(level)
			last = Arts.ICE_FIRST + (path.x - 1.0) * Arts.ICE_STEP
			ink.set_shader_parameter("spike", Vector2(Arts.ICE_FIRST, Arts.ICE_STEP))
		if reach > 0.01:
			surface.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for d in [0.0, reach]:
				_point(-radius, d)
				_point(radius, d)
			surface.surface_end()
	else:
		# A personal heal gets a small lotus, never a targeting circle.
		mode = 3 if k == "chun" else (4 if k == "palm" else 0)
		reach = 1.15 if mode == 3 else Arts.radius(k, level, power)
		var segments := 32 if Q.level == 0 else 64
		# Cover is static scenery. Sample the maximum radius once, in world
		# space, then grow the disc against it without recasting every frame.
		if mode != 3 and (_from.distance_squared_to(origin) > 0.0025 or _cover.size() != segments):
			_from = origin
			_cover.resize(segments)
			var limit := Arts.radius(k, level, 2.0)
			for i in segments:
				var a := TAU * i / segments
				_cover[i] = world.clear_distance(origin, Vector3(sin(a), 0, cos(a)), limit)
		surface.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in segments + 1:
			var a := TAU * i / segments
			var d := reach if mode == 3 else minf(reach, _cover[i % segments])
			_point(0.0, 0.0)
			_point(sin(a) * d, cos(a) * d, 1.0)
		surface.surface_end()
	ink.set_shader_parameter("shape", mode)
	ink.set_shader_parameter("reach", reach)
	ink.set_shader_parameter("radius", radius)
	ink.set_shader_parameter("last", last)

func _point(x: float, z: float, edge := 0.0) -> void:
	surface.surface_set_uv(Vector2(x, z))
	surface.surface_set_uv2(Vector2(edge, 0))
	surface.surface_add_vertex(Vector3(x, 0, z))

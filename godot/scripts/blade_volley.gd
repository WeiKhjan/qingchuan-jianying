extends MeshInstance3D
## The marker and the projectiles share the same origin, directions and range.
## A single transparent plane outlines the union of all the lanes.
const INK := preload("res://shaders/blade_volley.gdshader")
const SECOND_DELAY := 0.42
const SPOKES := 10
const STEP := TAU / SPOKES
var radial: bool
var count: int
var spacing: float
var speed: float
var lifetime: float
var radius: float
var reach: float
var origin := Vector3.INF
var bearing := 0.0
var ink := ShaderMaterial.new()

func _init(is_radial: bool, lanes: int) -> void:
	radial = is_radial
	count = SPOKES if radial else clampi(lanes, 1, SPOKES)
	spacing = STEP if radial else 0.35
	speed = 9.5 if radial else 12.0
	lifetime = 1.5 if radial else 1.3
	radius = 0.9 if radial else 1.1
	reach = 1.0 + speed * lifetime
	var plane := QuadMesh.new()
	plane.orientation = PlaneMesh.FACE_Y
	plane.size = Vector2.ONE * (reach + radius + World.PROJECTILE_MARGIN) * 2.0
	mesh = plane
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink.shader = INK
	ink.set_shader_parameter("clash", false)
	ink.set_shader_parameter("count", count)
	ink.set_shader_parameter("step_angle", spacing)
	ink.set_shader_parameter("width", radius + World.PROJECTILE_MARGIN)
	ink.set_shader_parameter("reach", reach)
	ink.render_priority = -1
	material_override = ink
	top_level = true

func direction(i: int) -> Vector3:
	var angle := bearing + i * spacing
	return Vector3(sin(angle), 0, cos(angle))

func aim(world: World, source: Vector3, first_angle: float) -> void:
	if origin.is_equal_approx(source) and is_equal_approx(bearing, first_angle):
		return
	origin = source
	bearing = first_angle
	global_position = origin + Vector3.UP * 0.085
	rotation.y = bearing
	var ends := PackedFloat32Array()
	ends.resize(SPOKES)
	for i in count:
		ends[i] = world.clear_distance(origin, direction(i), reach, 1.0)
	ink.set_shader_parameter("ends", ends)

func release(world: World, damage: float, tint: Color) -> void:
	for i in count:
		var dir := direction(i)
		var q := {"pos": origin + Vector3.UP + dir, "dir": dir, "sp": speed,
			"l": lifetime, "r": radius, "own": "e", "dmg": damage, "col": tint}
		if radial:
			q["plain"] = true          # no wakes: the gaps between the blades are the way out
		else:
			q.merge({"w": 1.6, "len": 1.5})
		world.add_proj(q)

extends MeshInstance3D
## A tapered cloth strip. The root rides its socket, the free end lags
## behind acceleration and turns. Low quality keeps the static drape.
var length_m: float
var width: float
var side: float
var dye: Color
var _last: Vector3
var _rate := Vector2.ZERO
var _rest := Vector2.ZERO

func _ready() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hem := Color("c9a469")
	for j in 10:
		for i in 3:
			for k in [0,1,2,0,2,3]:
				var t := (j + (1 if k >= 2 else 0)) / 10.0
				var x: float = [-0.5,-0.415,0.415,0.5][i + (1 if k in [1,2] else 0)]
				var p := Vector3(x * width * (1.0 - t * 0.42), -length_m * t,
					-length_m * (0.12 * sin(t * PI) + 0.27 * t + x * x * 0.065))
				tool.set_normal(Vector3.FORWARD)
				tool.set_color(hem if side != 0.0 and (i != 1 or j == 8) else dye.lightened(0.055*t))
				tool.set_uv(Vector2(x,t))
				tool.add_vertex(p)
	mesh = tool.commit()
	mesh.surface_set_material(0, WuxiaBody._cloth_mat())
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 19.0
	_rest = Vector2(0.12,side * 0.24)
	rotation = Vector3(_rest.x,0,_rest.y)
	_last = global_position
	set_process(Q.level > 0)

func _process(dt: float) -> void:
	var motion := global_position - _last
	_last = global_position
	if dt < 0.0001 or motion.length_squared() > 1.0:
		_rate = Vector2.ZERO
		return
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_squared_to(_last) > 361:
		return
	var local := get_parent_node_3d().global_basis.inverse() * motion / dt
	var goal := _rest + Vector2(clampf(local.z * 0.115, -0.08, 0.91), clampf(-local.x * 0.09,-0.49,0.49))
	var angles := Vector2(rotation.x, rotation.z)
	var step := minf(0.025, dt * 0.5)
	for i in 2:
		_rate += ((goal - angles) * 112.0 - _rate * 13.0) * step
		angles += _rate * step
	rotation = Vector3(angles.x,0,angles.y)

class_name TowerFx
extends RefCounted
## 门派争锋: the bolts of a 箭楼, a 大殿 or an archer 弟子, big enough to be seen from the
## high view: a burning arrow with a tail, a flash where it leaves and a splash where it lands.
## Whom it harms, and when, is for pvp.gd.

const FLY := 0.3            # seconds from the tower to its mark
static var _arrow: ArrayMesh

## `mark` is followed while it moves; `big` false: an archer's lighter shot.
static func shoot(world: Node3D, from: Vector3, mark: Node3D, col: Color, big := true) -> void:
	if world == null or mark == null or not is_instance_valid(mark) or DisplayServer.get_name() == "headless":
		return
	var k := 1.0 if big else 0.5
	var root := Node3D.new()
	world.add_child(root)
	root.global_position = from
	var arrow := MeshInstance3D.new()
	arrow.mesh = _arrow_mesh()
	arrow.material_override = Fx.glow(col.lerp(Color.WHITE, 0.72), 1.0, false)
	arrow.scale = Vector3.ONE * (1.35 if big else 0.75)
	arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(arrow)
	# the tail, on two crossed sheets so that it is seen from above and from the side
	for i in 2 if big else 1:
		var m := Fx.cel(7, col, 1.0, 1.0)
		m.set_shader_parameter("t", 0.12)
		m.render_priority = 2
		var tail := MeshInstance3D.new()
		tail.mesh = Fx.lane(1.15 * k, 4.4 * k)
		tail.material_override = m
		tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tail.position.z = -3.6 * k
		tail.rotation.z = PI * 0.5 * i
		root.add_child(tail)
	if big and Game.state.get("flashes", true):
		var hm := Fx.cel(5, col, 1.0, 1.0)
		hm.set_shader_parameter("t", 0.3)
		hm.render_priority = 3
		var star := MeshInstance3D.new()
		star.mesh = Fx._quad()
		star.material_override = hm
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		star.scale = Vector3.ONE * 0.75
		star.position.z = 0.6
		root.add_child(star)
	if big:
		Fx.burst(world, from, 8, col, 4.0, 0.3)
	var aim := [mark.global_position + Vector3(0, 1.0, 0)]
	var fly := func(v: float):
		if is_instance_valid(mark) and mark.is_inside_tree():
			aim[0] = mark.global_position + Vector3(0, 1.0, 0)
		var to: Vector3 = aim[0]
		if (to - from).length() > 0.2:
			root.basis = Basis.looking_at(from - to, Vector3.UP if absf((to - from).normalized().y) < 0.98 else Vector3.RIGHT)
		root.global_position = from.lerp(to, v)
	fly.call(0.0)
	var tw := root.create_tween()
	tw.tween_method(fly, 0.0, 1.0, FLY)
	tw.tween_callback(func():
		var p: Vector3 = aim[0]
		Fx.burst(world, p, 14 if big else 5, col, 6.5 if big else 4.0, 0.4)
		if big:
			Fx.ring(world, Vector3(p.x, 0.0, p.z), 1.5, col, 0.35)
			Fx.bolt_end(world, p, col)
		root.queue_free())

## An arrow a metre long that points along +Z: a shaft, a broad head and three feathers.
static func _arrow_mesh() -> ArrayMesh:
	if _arrow != null:
		return _arrow
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3):
		for v in [a, b, c]:
			st.add_vertex(v)
	for i in 3:
		var a := PI * i / 3.0
		var s := Vector3(cos(a), sin(a), 0)
		# shaft, head and feather, each a flat blade through the axis
		tri.call(s * 0.035 + Vector3(0, 0, -0.5), -s * 0.035 + Vector3(0, 0, -0.5), s * 0.035 + Vector3(0, 0, 0.35))
		tri.call(-s * 0.035 + Vector3(0, 0, -0.5), -s * 0.035 + Vector3(0, 0, 0.35), s * 0.035 + Vector3(0, 0, 0.35))
		tri.call(s * 0.15 + Vector3(0, 0, 0.28), -s * 0.15 + Vector3(0, 0, 0.28), Vector3(0, 0, 0.72))
		tri.call(s * 0.13 + Vector3(0, 0, -0.62), Vector3(0, 0, -0.5), Vector3(0, 0, -0.22))
		tri.call(-s * 0.13 + Vector3(0, 0, -0.62), Vector3(0, 0, -0.5), Vector3(0, 0, -0.22))
	_arrow = st.commit()
	return _arrow

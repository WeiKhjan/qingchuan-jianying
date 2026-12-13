class_name Fx
## Shared combat effects: floating numbers, shock rings, sword arcs, sparks,
## beams and the warning shapes enemies draw on the ground before they strike.
## Everything here is unshaded and additive, so it costs little on phones.

static var _ring_mesh: Mesh
static var _disc_mesh: Mesh
static var _font: Font

static func font() -> Font:
	if _font == null:
		_font = load("res://assets/fonts/MaShanZheng-Regular.ttf")
	return _font

static func glow(col: Color, alpha := 0.9, add := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.disable_fog = true
	return m

static func _mi(parent: Node, mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = at
	return mi

## A flat sector in the XZ plane, opening toward +Z, from radius r0 to r1.
static func sector(r0: float, r1: float, half: float, seg := 14) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in seg:
		var a0 := -half + 2.0 * half * i / seg
		var a1 := -half + 2.0 * half * (i + 1) / seg
		var p := [Vector3(sin(a0) * r0, 0, cos(a0) * r0), Vector3(sin(a1) * r0, 0, cos(a1) * r0),
			Vector3(sin(a1) * r1, 0, cos(a1) * r1), Vector3(sin(a0) * r1, 0, cos(a0) * r1)]
		for j in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(p[j])
	return st.commit()

static func _ring() -> Mesh:
	if _ring_mesh == null:
		_ring_mesh = sector(0.86, 1.0, PI, 40)
	return _ring_mesh

static func _disc() -> Mesh:
	if _disc_mesh == null:
		_disc_mesh = sector(0.0, 1.0, PI, 32)
	return _disc_mesh

## A number that floats up from a point and fades (damage, healing, words).
static func number(parent: Node, at: Vector3, text: String, col := Color(1, 0.95, 0.8), size := 72) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = font()
	l.font_size = size
	l.pixel_size = 0.005
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = col
	l.outline_size = 14
	l.outline_modulate = Color(0, 0, 0, 0.85)
	parent.add_child(l)
	l.global_position = at + Vector3(randf_range(-0.25, 0.25), 0, randf_range(-0.1, 0.1))
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "global_position:y", at.y + 0.9, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(l.queue_free)

## An expanding ring on the ground.
static func ring(parent: Node, at: Vector3, r: float, col: Color, life := 0.4) -> void:
	var m := glow(col, 0.9)
	var mi := _mi(parent, _ring(), m, Vector3(at.x, 0.08, at.z))
	mi.scale = Vector3.ONE * r * 0.25
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * r, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, life)
	tw.chain().tween_callback(mi.queue_free)

## A filled circle on the ground that fades after `life` seconds. Returns it.
static func disc(parent: Node, at: Vector3, r: float, col: Color, life: float, alpha := 0.3) -> MeshInstance3D:
	var m := glow(col, alpha)
	var mi := _mi(parent, _disc(), m, Vector3(at.x, 0.06, at.z))
	mi.scale = Vector3.ONE * r
	var tw := mi.create_tween()
	tw.tween_interval(maxf(0.0, life - 0.4))
	tw.tween_property(m, "albedo_color:a", 0.0, 0.4)
	tw.tween_callback(mi.queue_free)
	return mi

## The sweep of a blade: an arc at chest height that widens and fades.
static func slash(parent: Node, at: Vector3, face: float, r: float, arc: float, col: Color, life := 0.2, y := 1.05) -> void:
	var m := glow(col, 0.85)
	var mi := _mi(parent, sector(r * 0.55, r, minf(PI, arc * 0.5), 12), m, Vector3(at.x, y, at.z))
	mi.rotation.y = face
	mi.scale = Vector3.ONE * 0.75
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * 1.08, life).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, life)
	tw.chain().tween_callback(mi.queue_free)

## A straight band along `face`, used for thrusts, beams and hook lines.
static func beam(parent: Node, at: Vector3, face: float, length: float, width: float, col: Color, life := 0.4, y := 1.1) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(width, length)
	q.orientation = PlaneMesh.FACE_Y
	q.center_offset = Vector3(0, 0, length * 0.5)
	var m := glow(col, 0.9)
	var mi := _mi(parent, q, m, Vector3(at.x, y, at.z))
	mi.rotation.y = face
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale:x", 0.25, life)
	tw.tween_property(m, "albedo_color:a", 0.0, life)
	tw.chain().tween_callback(mi.queue_free)

## A puff of sparks.
static func burst(parent: Node, at: Vector3, n: int, col: Color, speed := 5.0, life := 0.5, up := 1.0) -> void:
	if Q.is_mobile:
		n = maxi(2, n / 2)
	var p := CPUParticles3D.new()
	p.amount = maxi(1, n)
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = life
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0 if up <= 1.0 else 60.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -6.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var m := glow(col, 1.0)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.get_tree().create_timer(life + 0.3, false).timeout.connect(p.queue_free)

## A glowing blade of energy that flies forward (returned so the caller moves it).
static func bolt(parent: Node, at: Vector3, face: float, width: float, length: float, col: Color) -> MeshInstance3D:
	var mi := _mi(parent, sector(length * 0.4, length, clampf(width / maxf(0.3, length), 0.15, 1.2), 8), glow(col, 0.9), at)
	mi.rotation.y = face
	return mi

## Warning shapes. Each returns a node whose child "Fill" grows from 0 to 1.
static func warn_arc(parent: Node, r: float, arc_deg: float, col: Color) -> Node3D:
	return _warn(parent, sector(0.0, r, deg_to_rad(arc_deg) * 0.5, 16), col)

static func warn_circle(parent: Node, r: float, col: Color) -> Node3D:
	return _warn(parent, sector(0.0, r, PI, 28), col)

static func warn_lane(parent: Node, length: float, width: float, col: Color) -> Node3D:
	var q := QuadMesh.new()
	q.size = Vector2(width, length)
	q.orientation = PlaneMesh.FACE_Y
	q.center_offset = Vector3(0, 0, length * 0.5)
	return _warn(parent, q, col)

static func _warn(parent: Node, mesh: Mesh, col: Color) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var base := MeshInstance3D.new()
	base.mesh = mesh
	base.material_override = glow(col, 0.16, false)
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.position.y = 0.05
	n.add_child(base)
	var fill := MeshInstance3D.new()
	fill.name = "Fill"
	fill.mesh = mesh
	fill.material_override = glow(col, 0.42, false)
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fill.position.y = 0.07
	fill.scale = Vector3(0.01, 1, 0.01)
	n.add_child(fill)
	return n

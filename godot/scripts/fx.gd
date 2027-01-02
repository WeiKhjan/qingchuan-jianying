class_name Fx
## Shared combat effects: floating numbers, shock rings, sword arcs, sparks,
## beams and the warning shapes enemies draw on the ground before they strike.
## Everything here is unshaded, so it costs little on phones. Rings, cuts,
## beams and dust are flat anime "pigment" (cel_fx / cel_dust: three hard
## tones, stepped drawings, noise break-up); only sparks, flares and the
## core of a hit are additive light.

static var _disc_mesh: Mesh
static var _font: Font
static var _soft: Texture2D
static var _cel_ring_mesh: Mesh
static var _burst_quad: QuadMesh
const CEL := preload("res://shaders/cel_fx.gdshader")
const CEL_DUST := preload("res://shaders/cel_dust.gdshader")

## A cel pigment material. Its `t` runs 0..1 over `life`, in about 20
## drawings a second (fewer for short effects, never under three).
static func cel(mode: int, col: Color, life: float, alpha := 0.95) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = CEL
	m.set_shader_parameter("col", Color(col.r, col.g, col.b, alpha))
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("elem", ElemFx.of(col))
	m.set_shader_parameter("steps", clampf(roundf(life * 20.0), 3.0, 24.0))
	m.set_shader_parameter("seed", randf())
	return m

static func _run(node: Node, m: ShaderMaterial, life: float) -> Tween:
	var tw := node.create_tween()
	tw.tween_method(func(v: float): m.set_shader_parameter("t", v), 0.0, 1.0, life)
	return tw

# Shared soft occlusion at foot level keeps the stance legible in shade.
static var _contact: PlaneMesh

static func contact_shadow(parent: Node3D, radius: float) -> void:
	if _contact == null:
		var tex := GradientTexture2D.new()
		tex.width = 64
		tex.height = 64
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.gradient = Gradient.new()
		tex.gradient.colors = PackedColorArray([Color(0.02, 0.02, 0.04, 0.5), Color(0.02, 0.02, 0.04, 0.0)])
		var mat := glow(Color.WHITE, 1.0, false)
		mat.albedo_texture = tex
		mat.render_priority = -2
		_contact = PlaneMesh.new()
		_contact.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = _contact
	mi.scale = Vector3(radius, 1.0, radius * 0.8)
	mi.position.y = 0.055
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 18.0
	parent.add_child(mi)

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

## 残影: a glowing copy of a body frozen in its current pose, fading out where it stood.
## With `rise`, the copy comes up only once the body has left it, so that it never lies over the body itself.
static func afterimage(parent: Node, meshes: Array, col: Color, life := 0.38, alpha := 0.42, rise := 0.0) -> void:
	# Without a renderer (headless runs) poses cannot be captured.
	if DisplayServer.get_name() == "headless":
		return
	var mat := glow(col, 0.0 if rise > 0.0 else alpha, true)
	var root := Node3D.new()
	parent.add_child(root)
	for m in meshes:
		var src := m as MeshInstance3D
		if src == null or not is_instance_valid(src) or not src.is_visible_in_tree() or src.mesh == null:
			continue
		var g := MeshInstance3D.new()
		# Only meshes really bound to a skeleton can be frozen in their pose; the rest are copied as they are.
		g.mesh = src.bake_mesh_from_current_skeleton_pose() if src.get_skin_reference() != null else src.mesh
		if g.mesh == null:
			g.free()
			continue
		g.material_override = mat
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(g)
		g.global_transform = src.global_transform
	var tw := root.create_tween()
	if rise > 0.0:
		tw.tween_property(mat, "albedo_color:a", alpha, rise)
	tw.tween_property(mat, "albedo_color:a", 0.0, life).set_ease(Tween.EASE_IN)
	tw.tween_callback(root.queue_free)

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
		# UV: u runs along the arc, v from the inner edge (0) to the outer (1).
		var uv := [Vector2(float(i) / seg, 0), Vector2(float(i + 1) / seg, 0), Vector2(float(i + 1) / seg, 1), Vector2(float(i) / seg, 1)]
		for j in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(uv[j])
			st.add_vertex(p[j])
	return st.commit()

## A sector with a low fin standing along its outer edge (v runs on from 1 to 1.35 up it).
static func sheet(r0: float, r1: float, half: float, seg := 20) -> ArrayMesh:
	var key := "s%.2f %.2f %.2f %d" % [r0, r1, half, seg]
	if _shapes.has(key):
		return _shapes[key]
	var fin := 0.13 + 0.09 * r1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := [Vector3(r0, 0, 0), Vector3(r1, 0, 1.0), Vector3(r1 * 0.97, fin, 1.35)]     # radius, height, v
	for i in seg:
		var u0 := float(i) / seg
		var u1 := float(i + 1) / seg
		var d0 := Vector3(sin(lerpf(-half, half, u0)), 0, cos(lerpf(-half, half, u0)))
		var d1 := Vector3(sin(lerpf(-half, half, u1)), 0, cos(lerpf(-half, half, u1)))
		for k in 2:
			var a: Vector3 = rows[k]
			var b: Vector3 = rows[k + 1]
			var p := [d0 * a.x + Vector3.UP * a.y, d1 * a.x + Vector3.UP * a.y, d1 * b.x + Vector3.UP * b.y, d0 * b.x + Vector3.UP * b.y]
			var uv := [Vector2(u0, a.z), Vector2(u1, a.z), Vector2(u1, b.z), Vector2(u0, b.z)]
			for j in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3.UP)
				st.set_uv(uv[j])
				st.add_vertex(p[j])
	return _keep(key, st.commit())

## Shapes that come up again and again in a fight are built once.
static var _shapes := {}
static func _keep(key: String, m: ArrayMesh) -> ArrayMesh:
	if _shapes.size() > 160:
		_shapes.clear()
	_shapes[key] = m
	return m

## Two crossed strips along +Z, so a thrust or a streak has a body from any side.
static func lane(width: float, length: float) -> ArrayMesh:
	var key := "l%.2f %.2f" % [width, length]
	if _shapes.has(key):
		return _shapes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [Vector3.RIGHT, Vector3.UP]:
		var w: Vector3 = side * width * 0.5
		var z := Vector3(0, 0, length)
		var p := [-w, w, w + z, -w + z]
		var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for j in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(uv[j])
			st.add_vertex(p[j])
	return _keep(key, st.commit())

static func _quad() -> QuadMesh:
	if _burst_quad == null:
		_burst_quad = QuadMesh.new()
		_burst_quad.size = Vector2(2, 2)
	return _burst_quad

static func _cel_ring() -> Mesh:
	if _cel_ring_mesh == null:
		_cel_ring_mesh = sector(0.55, 1.0, PI, 48)
	return _cel_ring_mesh

static func _disc() -> Mesh:
	if _disc_mesh == null:
		_disc_mesh = sector(0.0, 1.0, PI, 32)
	return _disc_mesh

## A number that floats up from a point and fades (damage, healing, words).
static func number(parent: Node, at: Vector3, text: String, col := Color(1, 0.95, 0.8), size := 72, scatter := true) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = font()
	l.font_size = size
	l.pixel_size = 0.005
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = col
	l.outline_size = 20
	l.outline_modulate = Color(0, 0, 0, 0.85)
	parent.add_child(l)
	l.global_position = at
	if scatter:
		l.global_position += Vector3(randf_range(-0.25, 0.25), 0, randf_range(-0.1, 0.1))
	var rise := 0.9
	var cam := l.get_viewport().get_camera_3d()
	if not scatter and cam and not cam.is_position_behind(at):
		# Leave room for the whole number when a close target fills the frame.
		var vp := l.get_viewport().get_visible_rect().size
		var pt := cam.unproject_position(at)
		var depth := (cam.global_position - at).dot(cam.global_basis.z)
		var unit := at.distance_to(cam.project_position(pt - Vector2.DOWN, depth))
		l.pixel_size = minf(l.pixel_size, unit * vp.y * 0.052 / size)
		rise = clampf((pt.y - vp.y * 0.05) * unit, 0.0, rise)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "global_position:y", at.y + rise, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(l.queue_free)

## An expanding ring on the ground, with its element standing up along it.
## Thick on one side and thin on the other, it breaks into gaps as it dies.
static func ring(parent: Node, at: Vector3, r: float, col: Color, life := 0.4, foe := false, stand := true) -> void:
	var m := cel(0, col, life)
	m.set_shader_parameter("foe", 1.0 if foe else 0.0)
	var mi := _mi(parent, _cel_ring(), m, Vector3(at.x, 0.08, at.z))
	mi.rotation.y = randf() * TAU
	mi.scale = Vector3.ONE * r * 0.25
	var tw := _run(mi, m, life)
	tw.parallel().tween_property(mi, "scale", Vector3.ONE * r, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(mi.queue_free)
	if not stand or not ElemFx.afford(1.0):
		return
	var el := ElemFx.of(col)
	ElemFx.crown(parent, at, r * 0.4, r * 0.97, clampf(0.25 + r * 0.17, 0.4, 1.25) * (0.55 if el == ElemFx.STEEL else 1.0), col, el, maxf(0.36, life * 1.05), foe)
	if el == ElemFx.ICE and r > 1.7 and ElemFx.afford(1.0):
		ElemFx.spikes(parent, at, r * 0.8, clampf(r * 0.24, 0.5, 1.2), col, true)

## Something that lies on the ground and fades after `life` seconds. Returns it.
static func disc(parent: Node, at: Vector3, r: float, col: Color, life: float, alpha := 0.3) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = ElemFx.POOL
	m.set_shader_parameter("col", Color(col, alpha))
	m.set_shader_parameter("elem", ElemFx.of(col))
	m.set_shader_parameter("seed", randf())
	m.set_shader_parameter("open", 0.2)
	var mi := _mi(parent, ElemFx.flat(), m, Vector3(at.x, 0.06, at.z))
	mi.scale = Vector3(r, 1.0, r)
	var tw := mi.create_tween()
	tw.tween_method(func(v: float): m.set_shader_parameter("open", v), 0.2, 1.0, 0.18).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(0.0, life - 0.58))
	tw.tween_method(func(v: float): m.set_shader_parameter("fade", v), 1.0, 0.0, 0.4)
	tw.tween_callback(mi.queue_free)
	return mi

## The sweep of a blade: a crescent that is drawn from one end to the other,
## bright along its outer edge and fading behind, tilted like the cut itself.
## Its element is thrown off the edge. `foe` marks a blow aimed at the hero.
static func slash(parent: Node, at: Vector3, face: float, r: float, arc: float, col: Color, life := 0.2, y := 1.05, tilt := 0.0, flip := false, inner := 0.3, foe := false) -> void:
	var half := minf(PI, arc * 0.5)
	var m := cel(1, col, life * 1.6)
	m.set_shader_parameter("flip", 1.0 if flip else 0.0)
	m.set_shader_parameter("foe", 1.0 if foe else 0.0)
	var mi := _mi(parent, sheet(r * inner, r, half, 26 if half > 1.6 else 18), m, Vector3(at.x, y, at.z))
	mi.basis = Basis(Vector3.UP, face) * Basis(Vector3.BACK, tilt)
	mi.scale = Vector3.ONE * 0.9
	var tw := _run(mi, m, life * 1.6)
	tw.parallel().tween_property(mi, "scale", Vector3.ONE * 1.08, life * 1.6).set_ease(Tween.EASE_OUT)
	tw.tween_callback(mi.queue_free)
	if inner < 0.7 and r > 1.8 and ElemFx.afford(1.0):
		var f := Vector3(sin(face), 0, cos(face))
		ElemFx.spray(parent, Vector3(at.x, y, at.z), ElemFx.of(col), col, int(clampf(r * half * 1.8, 6.0, 18.0)), 4.5, 0.0, f, ElemFx.arc_points(face, r * 0.93, half * 0.85, tilt))

## A straight band along `face`, used for thrusts, beams and hook lines.
static func beam(parent: Node, at: Vector3, face: float, length: float, width: float, col: Color, life := 0.4, y := 1.1) -> void:
	# It reaches its full length in the first third of its life, then thins and breaks.
	var m := cel(2, col, life)
	m.set_shader_parameter("span", length)
	var mi := _mi(parent, lane(width, length), m, Vector3(at.x, y, at.z))
	mi.rotation.y = face
	_run(mi, m, life).tween_callback(mi.queue_free)
	if width < 0.2 or length < 2.0 or not ElemFx.afford(1.5):
		return
	# the air torn along a heavy thrust, and its element shaken loose
	var f := Vector3(sin(face), 0, cos(face))
	var w := cel(7, col, life * 1.2, 0.9)
	var wi := _mi(parent, lane(width * 2.6, length), w, Vector3(at.x, y, at.z))
	wi.rotation.y = face
	_run(wi, w, life * 1.2).tween_callback(wi.queue_free)
	var pts := PackedVector3Array()
	for i in 10:
		pts.append(f * length * i / 9.0)
	ElemFx.spray(parent, Vector3(at.x, y, at.z), ElemFx.of(col), col, int(clampf(length * 1.6, 8.0, 18.0)), 3.5, 0.0, f, pts)

## Sparks: thin streaks that fly out, fall and die away. `dir` aims them
## (zero = every direction); add = false gives solid droplets instead of light.
static func burst(parent: Node, at: Vector3, n: int, col: Color, speed := 5.0, life := 0.5, up := 1.0, dir := Vector3.ZERO, add := true) -> void:
	if Q.is_mobile:
		n = maxi(2, n / 2)
	var p := CPUParticles3D.new()
	p.amount = maxi(1, n)
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = life
	p.lifetime_randomness = 0.5
	if dir.length() > 0.01:
		p.direction = (dir.normalized() + Vector3(0, 0.45, 0)).normalized()
		p.spread = 38.0
	else:
		p.direction = Vector3(0, 1, 0)
		p.spread = 180.0 if up <= 1.0 else 60.0
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -9.0, 0)
	p.damping_min = 1.0
	p.damping_max = 2.5
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var cv := Curve.new()
	cv.add_point(Vector2(0, 1))
	cv.add_point(Vector2(1, 0.1))
	p.scale_amount_curve = cv
	p.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.36) if add else Vector2(0.06, 0.14)
	var m := glow(col, 1.0, add)
	if add:
		m.albedo_color = Color(col.r * 1.8, col.g * 1.8, col.b * 1.8, 1.0)
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.get_tree().create_timer(life + 0.3, false).timeout.connect(p.queue_free)

## 溅血: drops thrown along the blow, and stains left on the ground where they land.
static func blood(parent: Node, at: Vector3, dir: Vector3, heavy := false) -> void:
	var red := Color(0.8, 0.03, 0.04)
	var d := dir
	d.y = 0.0
	d = d.normalized() if d.length() > 0.01 else Vector3(0, 0, 1)
	var from := at + d * 0.25
	var p := CPUParticles3D.new()
	p.amount = (18 if heavy else 10) if Q.is_mobile else (32 if heavy else 18)
	p.one_shot = true
	p.explosiveness = 0.92
	p.lifetime = 0.75
	p.lifetime_randomness = 0.35
	p.direction = (d + Vector3(0, 0.6, 0)).normalized()
	p.spread = 40.0
	p.initial_velocity_min = 2.6 if heavy else 1.8
	p.initial_velocity_max = 8.5 if heavy else 5.5
	p.gravity = Vector3(0, -13.0, 0)
	p.damping_min = 0.5
	p.damping_max = 2.0
	p.scale_amount_min = 0.45
	p.scale_amount_max = 1.5
	var cv := Curve.new()
	cv.add_point(Vector2(0, 1.0))
	cv.add_point(Vector2(1, 0.5))
	p.scale_amount_curve = cv
	# solid round beads: a flat streak seen edge-on cannot be seen at all
	var q := SphereMesh.new()
	q.radius = 0.07
	q.height = 0.2
	q.radial_segments = 6
	q.rings = 3
	q.material = glow(red, 1.0, false)
	p.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = from
	p.emitting = true
	p.get_tree().create_timer(1.2, false).timeout.connect(p.queue_free)
	# stains where the drops come down
	for i in (3 if heavy else 1):
		var m := glow(Color(0.36, 0.01, 0.02), 0.0, false)
		var g := at + d * randf_range(0.9, 2.4 if heavy else 1.6) + d.cross(Vector3.UP) * randf_range(-0.7, 0.7)
		var mi := _mi(parent, _disc(), m, Vector3(g.x, 0.05 + 0.004 * i, g.z))
		mi.scale = Vector3(randf_range(0.07, 0.16), 1.0, randf_range(0.07, 0.16)) * (1.4 if heavy else 1.0)
		mi.rotation.y = randf() * TAU
		var tw2 := mi.create_tween()
		tw2.tween_interval(0.3)
		tw2.tween_property(m, "albedo_color:a", 0.7, 0.08)
		tw2.tween_interval(5.0)
		tw2.tween_property(m, "albedo_color:a", 0.0, 1.5)
		tw2.tween_callback(mi.queue_free)

## The flash where a blow lands: a star of light, sparks thrown along the
## blow, and (on heavy blows, not on phones) a brief light on the surroundings.
static func impact(parent: Node, at: Vector3, dir: Vector3, col: Color, heavy := false) -> void:
	if not Game.state.get("flashes", true):
		# Keep directional feedback without the star, flare or point light.
		burst(parent, at, 6 if heavy else 3, col, 6.0, 0.32, 1.0, dir, false)
		return
	var life := 0.2 if heavy else 0.15
	var m := cel(5, col.lerp(Color(1.0, 0.9, 0.7), 0.25), life, 1.0)
	m.set_shader_parameter("elem", ElemFx.of(col))
	m.render_priority = 2
	var mi := _mi(parent, _quad(), m, at)
	mi.scale = Vector3.ONE * (1.24 if heavy else 0.81)
	_run(mi, m, life).tween_callback(mi.queue_free)
	if ElemFx.afford(1.0):
		ElemFx.spray(parent, at, ElemFx.of(col), col, 12 if heavy else 6, 7.5 if heavy else 5.0, 0.0, dir)
	_flare(parent, at, col, 1.5 if heavy else 0.9)
	_pressure(parent, at + dir.normalized() * 0.25 if dir.length() > 0.01 else at, col, 1.9 if heavy else 1.2, 0.05, 0.2 if heavy else 0.16)
	burst(parent, at, 14 if heavy else 7, Color(1.0, 0.86, 0.55).lerp(col, 0.3), 8.4 if heavy else 5.9, 0.31, 1.0, dir)
	if heavy and not Q.is_mobile:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.85, 0.6).lerp(col, 0.4)
		l.light_energy = 3.0
		l.omni_range = 5.0
		parent.add_child(l)
		l.global_position = at
		var lt := l.create_tween()
		lt.tween_property(l, "light_energy", 0.0, 0.16)
		lt.tween_callback(l.queue_free)

## The second impulse of a hit: a short delay after the flash, a wider ring
## with speed lines faces the camera, pushes out and breaks up.
static func _pressure(parent: Node, at: Vector3, col: Color, size: float, delay: float, life: float) -> void:
	var m := cel(4, col.lerp(Color.WHITE, 0.15), life)
	m.render_priority = 1
	var mi := _mi(parent, _quad(), m, at)
	mi.scale = Vector3.ONE * size
	mi.visible = false
	var tw := mi.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(mi.show)
	tw.tween_method(func(v: float): m.set_shader_parameter("t", v), 0.0, 1.0, life)
	tw.tween_callback(mi.queue_free)

## A soft round glow that swells and fades in an instant, always facing the camera.
static func _flare(parent: Node, at: Vector3, col: Color, size: float) -> void:
	if _soft == null:
		_soft = load("res://assets/gen/dot.png")
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var m := glow(Color(1.0, 0.95, 0.85).lerp(col, 0.4), 0.9)
	m.albedo_texture = _soft
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = true
	var mi := _mi(parent, q, m, at)
	mi.scale = Vector3.ONE * size * 0.5
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * size * 1.5, 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.16).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)

## How bright and what colour the air of this map is (set when its light is). Dust is drawn
## flat, so without it a puff would shine in a cave.
static var air := Color.WHITE

## Dust kicked up from the ground (rolls, slams, bodies falling): flat
## two-tone puffs, thrown more to one side than the other, that hang, drift,
## cool in colour and tear into holes before they go.
static func dust(parent: Node, at: Vector3, n := 6, col := Color(0.72, 0.66, 0.56), spread := 1.0) -> void:
	var p := CPUParticles3D.new()
	p.amount = maxi(2, n / 2 if Q.is_mobile else n)
	p.one_shot = true
	p.explosiveness = 0.75
	p.lifetime = 0.9
	p.lifetime_randomness = 0.35
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.25 * spread
	# Lopsided: the cloud leans to a random side, thick there and thin opposite.
	var lean := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * 0.55
	p.direction = (Vector3.UP + lean).normalized()
	p.spread = 70.0
	p.flatness = 0.7
	p.initial_velocity_min = 0.6 * spread
	p.initial_velocity_max = 2.4 * spread
	p.gravity = Vector3(lean.x * 0.6, 0.35, lean.z * 0.6)
	p.damping_min = 2.0
	p.damping_max = 3.5
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.35))
	cv.add_point(Vector2(0.4, 0.9))
	cv.add_point(Vector2(1, 1.1))
	p.scale_amount_curve = cv
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.0))
	g.set_color(1, Color(1, 1, 1, 1.0))
	g.add_point(0.06, Color(1, 1, 1, 1.0))
	p.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(0.78, 0.78)
	var m := ShaderMaterial.new()
	m.shader = CEL_DUST
	m.set_shader_parameter("col", Color(col.r * air.r, col.g * air.g, col.b * air.b))
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = Vector3(at.x, 0.2, at.z) + lean * 0.2 * spread
	p.emitting = true
	p.get_tree().create_timer(1.4, false).timeout.connect(p.queue_free)

## A glowing blade of energy that flies forward (returned so the caller moves it),
## with its wake behind it.
static func bolt(parent: Node, at: Vector3, face: float, width: float, length: float, col: Color, foe := false, wake := true) -> MeshInstance3D:
	var mi := _mi(parent, sheet(length * 0.3, length, clampf(width / maxf(0.3, length), 0.15, 1.2), 10), cel(3, col, 1.0), at)
	(mi.material_override as ShaderMaterial).set_shader_parameter("foe", 1.0 if foe else 0.0)
	mi.rotation.y = face
	if wake and Q.level > 0:
		var w := cel(7, col, 1.0, 0.6)
		w.set_shader_parameter("foe", 1.0 if foe else 0.0)
		w.set_shader_parameter("t", 0.12)
		var back := MeshInstance3D.new()
		back.mesh = lane(width * 0.85, length * 1.5)
		back.material_override = w
		back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		back.position.z = -length * 0.75
		mi.add_child(back)
	return mi

## An arrow in flight: the shaft itself and a thin bright wake so it reads from far off.
static func arrow(parent: Node, at: Vector3, face: float, col: Color, size := 1.5) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Looks.weapon("arrow_z")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = at
	mi.rotation.y = face
	mi.scale = Vector3(size * 1.5, size * 1.5, size)
	var w := cel(7, col, 1.0, 0.7)
	w.set_shader_parameter("t", 0.12)
	var back := MeshInstance3D.new()
	back.mesh = lane(0.16, 2.6)
	back.material_override = w
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	back.position.z = -1.5
	mi.add_child(back)
	return mi

## An arrow that is only seen (the hit is worked out elsewhere): it flies `reach` along `dir` and is gone.
static func arrow_fly(parent: Node, from: Vector3, dir: Vector3, reach: float, speed: float, col: Color, size := 1.5, stick := 0.0) -> void:
	var mi := arrow(parent, from, atan2(dir.x, dir.z), col, size)
	if absf(dir.y) > 0.01:
		mi.rotation.x = -asin(clampf(dir.y, -1.0, 1.0))
	var tw := mi.create_tween()
	tw.tween_property(mi, "global_position", from + dir * reach, maxf(0.03, reach / speed))
	if stick > 0.0:
		# it stands where it struck for a moment, its wake gone
		tw.tween_callback(func(): mi.get_child(0).hide())
		tw.tween_interval(stick)
	tw.tween_callback(mi.queue_free)

## A volley coming down on a circle: `n` arrows dropping steeply onto random spots inside it.
static func arrow_rain(parent: Node, at: Vector3, r: float, col: Color, n := 7) -> void:
	if not ElemFx.afford(1.0):
		n = 3
	for i in n:
		var a := randf() * TAU
		var d := sqrt(randf()) * r
		var spot := at + Vector3(cos(a) * d, 0.0, sin(a) * d)
		var dir := Vector3(0.22, -1.0, 0.1).normalized()
		arrow_fly(parent, spot - dir * 9.0 + Vector3(0, 0.45, 0), dir, 9.0, 44.0, col, 1.4, 0.55)
	ring(parent, at, r * 0.55, col, 0.22)
	dust(parent, at, 3, Color(0.72, 0.66, 0.56), r * 0.5)

## A bolt spends itself: a small splash where it ends.
static func bolt_end(parent: Node, at: Vector3, col: Color) -> void:
	if ElemFx.afford(1.0):
		ElemFx.spray(parent, at, ElemFx.of(col), col, 8, 4.5)
		if Game.state.get("flashes", true):
			_pressure(parent, at, col, 0.9, 0.0, 0.16)

## A single surface per warning. The enemy advances it on the combat clock.
const WARNING := preload("res://shaders/warning.gdshader")

static func warn_arc(parent: Node, r: float, arc_deg: float, col: Color, clash := false) -> MeshInstance3D:
	var half := deg_to_rad(arc_deg) * 0.5
	return _warn(parent, sector(0.0, r, half, 32), col, r, 0.0, half, clash)

static func warn_circle(parent: Node, r: float, col: Color) -> MeshInstance3D:
	return _warn(parent, sector(0.0, r, PI, 64), col, r, 0.0, PI, false)

## 回环: everything from r0 to r1 is struck; the jade circle inside is the place to be.
static func warn_ring(parent: Node, r0: float, r1: float, col: Color) -> Array:
	var n := _warn(parent, sector(r0, r1, PI, 64), col, r1, 0.0, PI, false)
	(n.material_override as ShaderMaterial).set_shader_parameter("inner", r0)
	var safe := _warn(parent, sector(0.0, r0 - 0.12, PI, 64), Color(0.35, 1.0, 0.68), r0 - 0.12, 0.0, PI, true)
	return [n, safe]

## The glint on a weapon held still, just before it falls.
static func glint(parent: Node, at: Vector3, col: Color, size := 1.0) -> void:
	_flare(parent, at, Color.WHITE, 1.5 * size)
	_flare(parent, at, col, 2.6 * size)

static func warn_lane(parent: Node, length: float, width: float, col: Color, clash := false) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(width, length + width if clash else length)
	q.orientation = PlaneMesh.FACE_Y
	q.center_offset = Vector3(0, 0, length * 0.5)
	return _warn(parent, q, col, length, width * 0.5, 0.0, clash)

static func _warn(parent: Node, mesh: Mesh, col: Color, reach: float, width: float, angle: float, clash: bool) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = WARNING
	m.set_shader_parameter("tint", Vector3(col.r, col.g, col.b))
	m.set_shader_parameter("reach", reach)
	m.set_shader_parameter("half_width", width)
	m.set_shader_parameter("half_angle", angle)
	m.set_shader_parameter("clash", clash)
	m.render_priority = -1
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position.y = 0.085
	parent.add_child(n)
	return n

## Preserve the footprint at contact. Never leave it following the next
## enemy animation, and don't keep the warning hatching after a hit.
static func boss_pulse(parent: Node, marker: MeshInstance3D) -> void:
	var mat := marker.material_override as ShaderMaterial
	if mat == null or mat.shader != WARNING:
		return
	var pulse := _mi(parent, marker.mesh, mat, marker.global_position)
	pulse.global_transform = marker.global_transform
	mat.set_shader_parameter("release_age", 0.0)
	var tween := pulse.create_tween()
	tween.tween_property(mat, "shader_parameter/release_age", 1.0, 0.32)
	tween.tween_callback(pulse.queue_free)

## One short light per cast, including a five-point sword rain. Every
## landing still gets the unshaded core on phones and low settings.
static func boss_light(parent: Node, at: Vector3, col: Color, radius: float, primary: bool) -> void:
	var point := at + Vector3.UP * 0.65
	_flare(parent, point, col, clampf(radius * 0.78, 1.25, 3.1))
	if not primary or Q.is_mobile or Q.level == 0:
		return
	var lamp := OmniLight3D.new()
	lamp.light_color = col.lerp(Color.WHITE, 0.18)
	lamp.omni_range = clampf(radius + 2.0, 4.0, 7.0)
	lamp.light_energy = 4.2
	parent.add_child(lamp)
	lamp.global_position = point + Vector3.UP * 0.52
	var fade := lamp.create_tween()
	fade.tween_property(lamp, "light_energy", 0.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fade.tween_callback(lamp.queue_free)

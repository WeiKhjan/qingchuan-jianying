class_name ElemFx
## 五行之形: what a blow is made of. Every effect in the game is given a colour; the colour
## says which element it is, and the element says what rises, flies and is left behind:
## tongues of fire, teeth of ice, a splash, spores, rays of gold, petals, broken stone.
## Fx calls this for every ring, cut and hit, so all the arts and all the foes share it.

enum { STEEL, FIRE, ICE, WATER, POISON, GOLD, SHADOW, PETAL, WIND, EARTH, BLOOD }

const CROWN := preload("res://shaders/crown.gdshader")
const CRACK := preload("res://shaders/crack.gdshader")
const SHARD := preload("res://shaders/shard.gdshader")
const POOL := preload("res://shaders/pool.gdshader")
const ROCK := Color(0.62, 0.55, 0.46)

static var _wall: ArrayMesh
static var _spikes: ArrayMesh
static var _shard: ArrayMesh
static var _plane: PlaneMesh
static var _purse := 12.0          # what may still be spent on extras; it refills with time
static var _purse_t := 0

static var _warmed := false

## Draws every shader here once, too small to see, while an area is opening: compiled in the
## middle of a fight they would each cost a visible stumble in a browser.
static func warm(world: Node3D, at: Vector3) -> void:
	if _warmed or DisplayServer.get_name() == "headless":
		return
	_warmed = true
	var root := Node3D.new()
	world.add_child(root)
	root.global_position = at + Vector3.UP
	root.scale = Vector3.ONE * 0.002
	for sh in [Fx.CEL, CROWN, CRACK, SHARD, POOL]:
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("t", 0.3)
		var mi := MeshInstance3D.new()
		mi.mesh = _spike_ring() if sh == SHARD else flat()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	var puff := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.material = ShaderMaterial.new()
	(q.material as ShaderMaterial).shader = Fx.CEL_DUST
	puff.mesh = q
	puff.amount = 1
	root.add_child(puff)
	var tw := root.create_tween()
	tw.tween_interval(0.6)
	tw.tween_callback(root.queue_free)

## Which element a colour stands for.
static func of(c: Color) -> int:
	var h := c.h * 360.0
	if c.s < 0.2:
		return STEEL
	if h < 14.0 or h >= 345.0:
		return BLOOD
	if h < 34.0:
		return FIRE if c.s > 0.55 else EARTH
	if h < 62.0:
		return GOLD
	if h < 132.0:
		return POISON
	if h < 192.0:
		return WIND
	if h < 252.0:
		return WATER if c.s > 0.56 else ICE
	if h < 305.0:
		return SHADOW
	return PETAL

## Extras (particles, spikes, standing walls) are bought from a purse, so a crowded
## fight keeps the main shapes and drops the trimmings. The lowest setting has none.
static func afford(cost: float) -> bool:
	if Q.level <= 0:
		return false
	var phone: bool = Q.is_mobile
	var now := Time.get_ticks_msec()
	_purse = minf(7.0 if phone else 16.0, _purse + (now - _purse_t) * 0.001 * (12.0 if phone else 34.0))
	_purse_t = now
	if _purse < cost:
		return false
	_purse -= cost
	return true

static func _tri(st: SurfaceTool, p: Array, uv: Array, col := Color.WHITE) -> void:
	var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
	for i in 3:
		st.set_normal(n)
		st.set_uv(uv[i])
		st.set_color(col)
		st.add_vertex(p[i])

## An open ring wall, one metre high, leaning outward. u runs round it, v up it.
static func _wall_mesh() -> ArrayMesh:
	if _wall == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 40:
			var a := Vector2(i, i + 1) / 40.0
			var d0 := Vector3(sin(a.x * TAU), 0, cos(a.x * TAU))
			var d1 := Vector3(sin(a.y * TAU), 0, cos(a.y * TAU))
			var p := [d0 * 0.9, d1 * 0.9, d1 * 1.12 + Vector3.UP, d0 * 1.12 + Vector3.UP]
			var uv := [Vector2(a.x, 0), Vector2(a.y, 0), Vector2(a.y, 1), Vector2(a.x, 1)]
			_tri(st, [p[0], p[1], p[2]], [uv[0], uv[1], uv[2]])
			_tri(st, [p[0], p[2], p[3]], [uv[0], uv[2], uv[3]])
		_wall = st.commit()
	return _wall

## One four-sided spike from `at`, leaning along `lean`.
static func _spike(st: SurfaceTool, at: Vector3, lean: Vector3, w: float, h: float, turn: float, col: Color) -> void:
	var top := at + lean * h + Vector3.UP * h
	for k in 4:
		var a0 := turn + k * PI * 0.5
		var a1 := a0 + PI * 0.5
		_tri(st, [at + Vector3(sin(a0), 0, cos(a0)) * w, at + Vector3(sin(a1), 0, cos(a1)) * w, top],
			[Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1)], col)

static func _spike_ring() -> ArrayMesh:
	if _spikes == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 20:
			var a := (i + rng.randf_range(-0.3, 0.3)) / 20.0 * TAU
			var out := Vector3(sin(a), 0, cos(a))
			_spike(st, out * rng.randf_range(0.7, 0.96), out * rng.randf_range(0.15, 0.5), rng.randf_range(0.05, 0.1), rng.randf_range(0.4, 1.0), rng.randf() * 2.0, Color(rng.randf(), 0, 0))
		_spikes = st.commit()
	return _spikes

## A small splinter for particles, long along Y.
static func _splinter() -> ArrayMesh:
	if _shard == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 3:
			var a0 := k * TAU / 3.0
			var a1 := a0 + TAU / 3.0
			var p0 := Vector3(sin(a0) * 0.05, 0.03, cos(a0) * 0.05)
			var p1 := Vector3(sin(a1) * 0.05, 0.03, cos(a1) * 0.05)
			_tri(st, [p0, p1, Vector3(0, 0.22, 0)], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
			_tri(st, [p1, p0, Vector3(0, -0.12, 0)], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
		_shard = st.commit()
	return _shard

static func flat() -> PlaneMesh:
	if _plane == null:
		_plane = PlaneMesh.new()
		_plane.size = Vector2(2, 2)
	return _plane

## The standing wall of a shock ring, spreading from `r0` to `r`, `h` metres high.
static func crown(parent: Node, at: Vector3, r0: float, r: float, h: float, col: Color, el: int, life := 0.45, foe := false) -> void:
	var m := ShaderMaterial.new()
	m.shader = CROWN
	m.set_shader_parameter("col", Color(col, 0.95))
	m.set_shader_parameter("elem", el)
	m.set_shader_parameter("seed", randf())
	m.set_shader_parameter("foe", 1.0 if foe else 0.0)
	m.set_shader_parameter("steps", clampf(roundf(life * 22.0), 5.0, 24.0))
	m.set_shader_parameter("round_", clampf(roundf(r * (5.0 if el in [ICE, BLOOD, GOLD] else 4.0)), 9.0, 34.0))
	var mi := Fx._mi(parent, _wall_mesh(), m, Vector3(at.x, 0.04, at.z))
	mi.rotation.y = randf() * TAU
	mi.scale = Vector3(r0, h, r0)
	var tw := Fx._run(mi, m, life)
	tw.parallel().tween_property(mi, "scale", Vector3(r, h, r), life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(mi.queue_free)

## Spikes that stab up out of the ground in a ring: ice, or slabs of stone.
static func spikes(parent: Node, at: Vector3, r: float, h: float, col: Color, icy: bool, life := 0.75) -> void:
	var m := ShaderMaterial.new()
	m.shader = SHARD
	m.set_shader_parameter("col", col if icy else col * Fx.air)
	m.set_shader_parameter("icy", 1.0 if icy else 0.0)
	var mi := Fx._mi(parent, _spike_ring(), m, Vector3(at.x, 0.0, at.z))
	mi.rotation.y = randf() * TAU
	mi.scale = Vector3(r, h, r)
	Fx._run(mi, m, life).tween_callback(mi.queue_free)

## Cracked ground, glowing in the seams while it is fresh.
static func cracks(parent: Node, at: Vector3, r: float, col: Color, life := 1.5) -> void:
	var m := ShaderMaterial.new()
	m.shader = CRACK
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("air", Vector3(Fx.air.r, Fx.air.g, Fx.air.b))
	m.set_shader_parameter("seed", randf())
	m.render_priority = -1
	var mi := Fx._mi(parent, flat(), m, Vector3(at.x, 0.07, at.z))
	mi.rotation.y = randf() * TAU
	mi.scale = Vector3(r, 1, r)
	Fx._run(mi, m, life).tween_callback(mi.queue_free)

## 震地: a blow that breaks the ground. Cracks, slabs heaved up, flying stones and dust,
## and the striker's own element out of the seams.
static func quake(parent: Node, at: Vector3, r: float, col: Color, foe := false) -> void:
	Fx.ring(parent, at, r, col, 0.42, foe, false)
	cracks(parent, at, r * 0.95, col)
	Fx.dust(parent, at, 8, Color(0.62, 0.56, 0.48), clampf(r * 0.5, 1.0, 2.2))
	if not afford(3.0):
		return
	var el := of(col)
	spikes(parent, at, r * 0.72, clampf(r * 0.2, 0.5, 1.0), ROCK, false)
	stones(parent, at, int(clampf(r * 4.0, 8.0, 20.0)), r)
	if el != STEEL:
		crown(parent, at, r * 0.35, r * 0.95, clampf(r * 0.3, 0.6, 1.3), col, el, 0.5, foe)
		spray(parent, at + Vector3(0, 0.3, 0), el, col, 12, 6.0, r * 0.4)

static func stones(parent: Node, at: Vector3, n: int, r: float) -> void:
	var p := _parts(parent, at + Vector3(0, 0.15, 0), n, 0.8)
	p.direction = Vector3.UP
	p.spread = 48.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 5.0 + r * 0.6
	p.gravity = Vector3(0, -15.0, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = r * 0.35
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.7
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	var b := BoxMesh.new()
	b.size = Vector3(0.13, 0.1, 0.16)
	var m := StandardMaterial3D.new()
	m.albedo_color = ROCK
	m.roughness = 1.0
	b.material = m
	p.mesh = b
	p.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ROTATE_Y, true)
	p.emitting = true

static func _parts(parent: Node, at: Vector3, n: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = maxi(2, n / 2 if Q.is_mobile else n)
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = life
	p.lifetime_randomness = 0.4
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = at
	# Tied to the node itself, so nothing is left waiting if the scene goes first.
	var tw := p.create_tween()
	tw.tween_interval(life + 0.4)
	tw.tween_callback(p.queue_free)
	return p

static func _shrink(p: CPUParticles3D, a: float, b: float, c: float) -> void:
	var cv := Curve.new()
	cv.max_value = 2.0
	cv.add_point(Vector2(0, a))
	cv.add_point(Vector2(0.35, b))
	cv.add_point(Vector2(1, c))
	p.scale_amount_curve = cv

## A handful of the element thrown out from a point (or from all over a radius `area`,
## or from the points in `along`), toward `dir` if it is given.
static func spray(parent: Node, at: Vector3, el: int, col: Color, n: int, speed := 5.0, area := 0.0, dir := Vector3.ZERO, along := PackedVector3Array()) -> void:
	var life := 0.55
	var p := _parts(parent, at, n, life)
	p.direction = (dir.normalized() + Vector3(0, 0.35, 0)).normalized() if dir.length() > 0.01 else Vector3.UP
	p.spread = 40.0 if dir.length() > 0.01 else 75.0
	p.initial_velocity_min = speed * 0.3
	p.initial_velocity_max = speed
	p.damping_min = 1.0
	p.damping_max = 3.0
	p.gravity = Vector3(0, -9.0, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	if along.size():
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
		p.emission_points = along
	elif area > 0.0:
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = area
	match el:
		FIRE, POISON, SHADOW:
			# puffs in flat tones: flame, spores, or black smoke with a lit heart
			var q := QuadMesh.new()
			q.size = Vector2(0.42, 0.42)
			var m := ShaderMaterial.new()
			m.shader = Fx.CEL_DUST
			m.set_shader_parameter("col", col)
			m.set_shader_parameter("opacity", 0.92)
			m.set_shader_parameter("heat", 1.0 if el == FIRE else 0.2)
			q.material = m
			p.mesh = q
			p.lifetime = 0.6 if el == FIRE else 0.8
			p.gravity = Vector3(0, 3.4 if el == FIRE else 1.2, 0)
			p.damping_min = 3.0
			p.damping_max = 6.0
			p.angle_max = 360.0
			_shrink(p, 0.7, 1.2, 0.35)
		ICE, EARTH:
			var m2 := StandardMaterial3D.new()
			if el == ICE:
				m2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m2.albedo_color = col.lerp(Color(1.25, 1.25, 1.25), 0.55)
			else:
				m2.albedo_color = ROCK.lerp(col, 0.3)
			p.mesh = _splinter().duplicate()
			(p.mesh as ArrayMesh).surface_set_material(0, m2)
			p.gravity = Vector3(0, -13.0, 0)
			p.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
			_shrink(p, 1.0, 1.0, 0.3)
		WATER, BLOOD:
			var s := SphereMesh.new()
			s.radius = 0.055
			s.height = 0.2
			s.radial_segments = 6
			s.rings = 3
			s.material = Fx.glow(col.lerp(Color.WHITE, 0.35) if el == WATER else col, 0.95, false)
			p.mesh = s
			p.gravity = Vector3(0, -13.0, 0)
			p.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
			_shrink(p, 1.0, 1.1, 0.3)
		PETAL, WIND:
			var q3 := QuadMesh.new()
			q3.size = Vector2(0.1, 0.17) if el == PETAL else Vector2(0.035, 0.5)
			q3.material = Fx.glow(col.lerp(Color.WHITE, 0.3), 0.95, false)
			p.mesh = q3
			p.gravity = Vector3(0.5, -2.0, 0.3)
			p.damping_min = 3.0
			p.damping_max = 5.0
			p.lifetime = 0.9 if el == PETAL else 0.45
			p.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
			_shrink(p, 0.8, 1.2, 0.2)
		_:
			# steel and gold: long bright sparks
			var q4 := QuadMesh.new()
			q4.size = Vector2(0.045, 0.42)
			q4.material = Fx.glow(Color(1.0, 0.9, 0.62).lerp(col, 0.6) * 1.7, 1.0, false)
			p.mesh = q4
			p.initial_velocity_max = speed * 1.6
			p.lifetime = 0.42
			p.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
			_shrink(p, 1.0, 0.8, 0.1)
	p.emitting = true

## Points along a cut, for `spray`.
static func arc_points(face: float, r: float, half: float, tilt := 0.0) -> PackedVector3Array:
	var b := Basis(Vector3.UP, face) * Basis(Vector3.BACK, tilt)
	var out := PackedVector3Array()
	for i in 13:
		var a := lerpf(-half, half, i / 12.0)
		out.append(b * Vector3(sin(a) * r, 0, cos(a) * r))
	return out

## 蓄势: force drawn in to a point before a blow. The caller moves it and drives `t` (0..1).
static func gather(parent: Node, at: Vector3, col: Color, size: float) -> MeshInstance3D:
	var m := Fx.cel(6, col, 1.0, 1.0)
	m.set_shader_parameter("elem", of(col))
	m.render_priority = 2
	var mi := Fx._mi(parent, Fx._quad(), m, at)
	mi.scale = Vector3.ONE * size
	return mi

## A rush along the ground: streaks run back from `at` + `length`, and dust is torn up.
static func rush(parent: Node, at: Vector3, face: float, length: float, width: float, col: Color, life := 0.4, foe := false) -> void:
	var m := Fx.cel(7, col, life)
	m.set_shader_parameter("foe", 1.0 if foe else 0.0)
	var mi := Fx._mi(parent, Fx.lane(width, length), m, Vector3(at.x, 1.0, at.z))
	mi.rotation.y = face
	Fx._run(mi, m, life).tween_callback(mi.queue_free)
	var f := Vector3(sin(face), 0, cos(face))
	if afford(1.5):
		var pts := PackedVector3Array()
		for i in 8:
			pts.append(f * length * i / 8.0 + Vector3(0, randf_range(-0.7, 0.4), 0))
		spray(parent, Vector3(at.x, 1.0, at.z), of(col), col, 14, 3.5, 0.0, -f, pts)
	for i in 3:
		Fx.dust(parent, at + f * length * (i + 0.5) / 3.0, 3, Color(0.62, 0.56, 0.48), 0.8)

## Something that comes down on a spot and lands after `sec`: an ice spear, or a burning,
## poisonous or golden star with its tail behind it.
static func fall(parent: Node, at: Vector3, col: Color, sec: float, big := 1.0) -> Node3D:
	var root := MeshInstance3D.new()
	parent.add_child(root)
	var el := of(col)
	var tail := Fx.cel(7, col, sec, 0.95)
	tail.set_shader_parameter("foe", 1.0)
	root.mesh = Fx.lane(0.95 * big, 5.0)
	root.material_override = tail
	root.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.rotation.x = PI * 0.5          # the lane's front points down
	var head := MeshInstance3D.new()
	if el == ICE or el == WATER or el == STEEL:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_spike(st, Vector3.ZERO, Vector3.ZERO, 0.24, 1.5, 0.4, Color(0, 0, 0))
		head.mesh = st.commit()
		var m := ShaderMaterial.new()
		m.shader = SHARD
		m.set_shader_parameter("col", col)
		m.set_shader_parameter("t", 0.4)
		head.material_override = m
		head.rotation.x = PI * 0.5
		head.position.z = 4.2
	else:
		head.mesh = Fx._quad()
		var m2 := Fx.cel(5, col, 1.0, 1.0)
		m2.set_shader_parameter("elem", el)
		m2.set_shader_parameter("t", 0.3)
		m2.render_priority = 1
		head.material_override = m2
		head.scale = Vector3.ONE * 1.0
		head.position.z = 4.7
	head.scale *= big
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# with flashes turned off only the tail comes down, without the bright star at its head
	head.visible = head.mesh != Fx._quad() or bool(Game.state.get("flashes", true))
	root.add_child(head)
	var from := Vector3(at.x, 13.0, at.z)
	root.global_position = from
	var tw := root.create_tween()
	tw.tween_property(root, "global_position", Vector3(at.x, 5.4, at.z), sec).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(0.05)
	tw.tween_callback(root.queue_free)
	return root

## Where something fell: a column of its element, broken ground and a splash of pieces.
static func strike(parent: Node, at: Vector3, r: float, col: Color, foe := false) -> void:
	var el := of(col)
	Fx.ring(parent, at, r, col, 0.42, foe)
	cracks(parent, at, r * 0.7, col, 1.2)
	Fx.burst(parent, at + Vector3(0, 0.4, 0), 12, col, 8.0, 0.5, 1.6)
	if not afford(1.5):
		return
	spray(parent, at + Vector3(0, 0.3, 0), el, col, 14, 7.0, r * 0.25)
	if el == ICE:
		spikes(parent, at, r * 0.55, 1.5, col, true, 0.9)
	else:
		crown(parent, at, r * 0.12, r * 0.42, 2.3, col, el, 0.4, foe)

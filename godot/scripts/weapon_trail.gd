extends MeshInstance3D
## Sample the final bone-attached weapon in world space. One small, reusable
## strip mesh covers both hands, including three independent tracks per claw.
var blades: Array[MeshInstance3D] = []
var offsets: Array[Vector3] = []
var tracks: Array[Dictionary] = []
var tint: Color
var span: float
var _clock := 0.0
var _strip := ImmediateMesh.new()
var _mat: StandardMaterial3D
var _collect := false
var _first := 0
var _end := 0

func configure(sk: Skeleton3D, family: String, col: Color) -> void:
	tint = col.lightened(0.27)
	span = 0.038 if family == "talon" else 0.42 if family in Looks.POLE else 0.3
	for socket in ["WepR/Weapon", "WepL/Weapon"]:
		var wep := sk.get_node_or_null(socket) as MeshInstance3D
		if not wep:
			continue
		if family == "talon":
			for i in [-1,0,1]:
				blades.append(wep)
				offsets.append(Vector3(0.047 * i, 0.46 - absf(i) * 0.023, 0.04))
		else:
			blades.append(wep)
			var end := wep.mesh.get_aabb().end.y
			offsets.append(Vector3(0.19 if family == "glaive" else 0.095 if family == "blade" else 0.0, end, 0))
	_end = blades.size()
	top_level = true
	mesh = _strip
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = Fx.glow(Color.WHITE,0.88)
	_mat.vertex_color_use_as_albedo = true
	set_process(false)

## Never bridge two strokes, including a strike that swaps the lead hand.
func begin_stroke(clip: String) -> void:
	tracks.clear()
	_strip.clear_surfaces()
	_first = 0
	_end = blades.size()
	if blades.size() == 6:
		match clip:
			"Punch_Jab", "Melee_Uppercut":
				_first = 3  # left hand
			"Melee_Knee":
				_end = 0
			_:
				_end = 3  # right hand

func follow(active: bool) -> void:
	_collect = active and _end > _first and Q.level > 0 and Game.state.get("flashes", true)
	if _collect:
		set_process(true)

func _process(dt: float) -> void:
	if Game.world == null or Game.world.frozen():
		return
	_clock += dt * Game.world.time_scale()
	var life := 0.14
	while not tracks.is_empty() and (_clock - float(tracks.front().t) > life or tracks.size() > 14):
		tracks.pop_front()
	if _collect:
		var points := PackedVector3Array()
		for i in range(_first, _end):
			var b := blades[i].global_transform
			points.append(b * offsets[i])
			points.append(b * (offsets[i] - Vector3.UP * span))
		tracks.append({"t":_clock, "points":points})
	_strip.clear_surfaces()
	if tracks.is_empty():
		set_process(false)
		return
	if tracks.size() < 2:
		return
	var drawing := false
	for i in range(1,tracks.size()):
		for j in range(_end - _first):
			var tip: Vector3 = tracks[i].points[j*2]
			# Discontinuous poses and teleports must not paint a chord through the body.
			if tip.distance_squared_to(tracks[i-1].points[j*2]) > (0.36 if blades.size() == 6 else 2.25):
				continue
			if not drawing:
				_strip.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mat)
				drawing = true
			for k in [0,1,2,2,1,3]:
				var sample := tracks[i - 1 if k < 2 else i]
				var fade := 1.0 - (_clock - float(sample.t)) / life
				_strip.surface_set_color(Color(tint, fade * (0.9 if k % 2 == 0 else 0.06)))
				_strip.surface_add_vertex(sample.points[j*2+k%2])
	if drawing:
		_strip.surface_end()

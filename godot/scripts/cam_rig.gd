extends Node3D
## Third-person camera: follows the hero, orbits with right-drag / touch drag / right stick.
## Zoom: the wheel, - and =, or a two-finger pinch on a phone. The distance is kept in the save,
## one for the story and one for 同道共战.

var controls: Control
var target: Node3D
var yaw := 0.0
var pitch := -0.3
## Where each way of playing starts: how far the view tilts down, how far off it is, how far
## off it may go, and how high above the ground it rests (a rest above the hero sets them
## below the middle of the screen, with more of what lies ahead).
## The story looks along the road, with the sky in sight. 同道共战 looks down over the crowd,
## so foes and friends do not stand in one another's way.
const POSE := {
	"story": {"key": "camd", "pitch": -0.3, "dist": 8.0, "far": 9.0, "lift": 2.1, "duel": -0.28},
	"coop": {"key": "coopd", "pitch": -0.56, "dist": 10.2, "far": 13.0, "lift": 1.8, "duel": -0.46}
}
const HEAD := 1.45        # the rest in a close view and in a duel
var pose: Dictionary = POSE["story"]
const DMIN := 2.4
var dist := 8.0
var arm: SpringArm3D
var cam: Camera3D
var dragging := false
var trauma := 0.0        # screen shake, fades by itself
var cine := {}            # a cinematic cut in progress: {mid, t, d, side}
var top := false          # 门派争锋: a high, fixed view of the lane
const TOP_MIN := 10.5     # how near and how far the high view can be set
const TOP_MAX := 20.5
var top_d := 14.5
const LEAD := 2.0         # the high view rests this far towards the other side
var hands := 0.0          # seconds the player's own turn of the view is left alone (main.gd, 自动寻路)
var watch: Node3D         # 门派争锋: what the view rests on in place of the hero (an ally while down, the fallen hall)

func _ready() -> void:
	begin("story")
	top_d = clampf(float(Game.state.get("pvd", top_d)), TOP_MIN, TOP_MAX)
	arm = SpringArm3D.new()
	arm.spring_length = dist
	arm.margin = 0.2
	var sh := SphereShape3D.new()
	sh.radius = 0.25
	arm.shape = sh
	add_child(arm)
	cam = Camera3D.new()
	cam.fov = 58.0
	cam.near = 0.08
	cam.far = 400.0
	arm.add_child(cam)
	cam.current = true
	# A dim, cool bounce reaches faces under hats without flattening the world.
	var fill := OmniLight3D.new()
	fill.light_cull_mask = 2
	fill.light_color = Color("cfebff")
	fill.light_energy = 0.48
	fill.omni_attenuation = 0.45
	fill.omni_range = 9.0
	fill.position = Vector3(0.68,0.32,1.8)
	fill.light_specular = 0.28
	add_child(fill)
	fill.visible = Q.level > 0
	Q.changed.connect(func(level): fill.visible = level > 0)

## Take up the view of the story or of 同道共战, at the distance the player last set for it.
func begin(way: String) -> void:
	# Once for every save: a distance still at the old default moves to the new one. A
	# distance the player chose stays.
	if not Game.state.get("cam_v2", false):
		Game.state["cam_v2"] = true
		if not Game.state.get("cam_wide", false) or float(Game.state.get("camd", 9.0)) >= 8.99:
			Game.state.erase("camd")
	pose = POSE[way]
	pitch = pose["pitch"]
	dist = clampf(float(Game.state.get(pose["key"], pose["dist"])), DMIN, pose["far"])

## how high above the ground the view rests: a close view comes down to the hero's head
func lift() -> float:
	return lerpf(HEAD, pose["lift"], smoothstep(3.5, 7.5, dist))

func shake(a: float) -> void:
	if not Game.state.get("shake", true):
		return
	trauma = minf(1.0, trauma + a)
	# A heavy blow also kicks the view out a little; it eases back by itself.
	if a >= 0.5:
		cam.fov += minf(4.0, a * 4.0)

## A close-up: for a moment the camera sits low and close to one side of the action.
func cut(mid: Vector3, sec: float) -> void:
	if not Game.state.get("cine", true):
		return
	cine = {"mid": mid, "t": 0.0, "d": sec, "side": 1.0 if randf() < 0.5 else -1.0}

## A film has the camera (boss_intro.gd): k is how much of it, from 0 (the view is the
## player's again) to 1.
func film(x: Transform3D, fov: float, k: float) -> void:
	var own := Transform3D(Basis.IDENTITY, Vector3(0, 0, arm.get_hit_length()))
	if k <= 0.0:
		cam.transform = own
		return
	var vs := get_viewport().get_visible_rect().size
	cam.global_transform = (arm.global_transform * own).interpolate_with(x, k)
	cam.fov = lerpf(58.0 if vs.x >= vs.y else 82.0, fov, k)

func zoom(f: float) -> void:
	if high():
		set_top(top_d * f)
	else:
		set_dist(dist * f)

func set_dist(v: float) -> void:
	dist = clampf(v, DMIN, pose["far"])
	Game.state[pose["key"]] = dist

## 门派争锋: is the lane watched from on high? The player may choose the view that
## follows the hero, as in 同道共战, instead.
func high() -> bool:
	return top and not Game.state.get("pvfree", false)

## how far off the high view is. It looks down more steeply the further it is.
func set_top(v: float) -> void:
	top_d = clampf(v, TOP_MIN, TOP_MAX)
	Game.state["pvd"] = top_d

## 门派争锋: from the high view to the one that follows the hero, or back
func swap_view() -> void:
	var free: bool = not Game.state.get("pvfree", false)
	Game.state["pvfree"] = free
	if free and target != null and "facing" in target:
		yaw = target.facing + PI
		pitch = pose["pitch"]

func look(delta: Vector2) -> void:
	if high() or (Game.world and Game.world.focused()):
		return
	hands = 2.5
	delta *= Game.sens()
	if Game.state.get("invy", false):
		delta.y = -delta.y
	yaw -= delta.x * 0.0055
	pitch = clampf(pitch - delta.y * 0.004, -1.15, 0.35)

func _unhandled_input(e: InputEvent) -> void:
	if Controls.mouse_mode():
		# The pointer is hidden and every mouse movement turns the view.
		# (The right button and the wheel belong to the arts in this mode.)
		dragging = false
		if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			look(e.relative * 0.6)
		return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_RIGHT:
			dragging = e.pressed
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			if high():
				set_top(top_d - 0.8)
			else:
				set_dist(dist - 0.3)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			if high():
				set_top(top_d + 0.8)
			else:
				set_dist(dist + 0.3)
	elif e is InputEventMouseMotion and dragging:
		look(e.relative)

# Move the action towards the open part of the screen. Convert the
# occupied screen fraction to world units at the hero's actual zoom.
func _combat_offset() -> float:
	if not controls or not controls.visible or controls.cluster_left <= 0.0:
		return 0.6
	var span := controls.size
	var covered: float = span.x - controls.cluster_left
	var metres := 2.0 * arm.spring_length * tan(deg_to_rad(cam.fov * 0.5))
	return clampf(0.23 * covered / maxf(span.y, 1.0) * metres, 0.55, minf(1.32, arm.spring_length * 0.21))

func _process(dt: float) -> void:
	var rs := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	var hi := high()
	if hi:
		# the high view does not turn: the stick and the arrows bring it nearer or further
		if absf(rs.y) > 0.3:
			set_top(top_d + rs.y * 9.0 * dt)
	elif rs.length() > 0.2:
		look(rs * 600.0 * dt)
	# Arrow keys turn and tilt the view; - and = move it out and in.
	if not get_tree().paused:
		var kx := Input.get_axis("cam_left", "cam_right")
		var ky := Input.get_axis("cam_up", "cam_down")
		var kz := Input.get_axis("cam_in", "cam_out")
		if hi:
			if ky != 0.0 or kz != 0.0:
				set_top(top_d + clampf(ky + kz, -1.0, 1.0) * 8.0 * dt)
		else:
			if kx != 0.0 or ky != 0.0:
				look(Vector2(kx * 420.0, ky * 300.0) * dt)
			if kz != 0.0:
				set_dist(dist + kz * 4.0 * dt)
	var foe: Enemy = Game.world.focused() if Game.world else null
	var framing: bool = foe != null and cine.is_empty() and not Game.world.busy and not hi
	if hi:
		yaw = lerp_angle(yaw, 0.0, 1.0 - exp(-6.0 * dt))
		pitch = lerpf(pitch, -0.74 - 0.16 * inverse_lerp(TOP_MIN, TOP_MAX, top_d), 1.0 - exp(-6.0 * dt))
	if framing:
		var to := foe.global_position - target.global_position
		# When a roll crosses the enemy, avoid a one-frame 180 degree turn.
		if Vector2(to.x, to.z).length() > 0.55:
			# A slight three-quarter view keeps the two silhouettes apart.
			var close := 1.0 - smoothstep(1.5, 4.5, Vector2(to.x, to.z).length())
			var desired := atan2(-to.x, -to.z) + (0.22 if controls and controls.visible else 0.34) + close * 0.18
			var turn := angle_difference(yaw, desired) * (1.0 - exp(-9.0 * dt))
			yaw += clampf(turn, -4.5 * dt, 4.5 * dt)
		pitch = lerpf(pitch, pose["duel"], 1.0 - exp(-5.0 * dt))
	var on: Node3D = target
	if watch != null:
		if is_instance_valid(watch):
			on = watch
		else:
			watch = null
	if on:
		var tp := on.global_position + Vector3(0, HEAD if hi or framing else lift(), 0)
		if hi and watch == null and Coop.pvp and Coop.I != null:
			tp.x -= LEAD * Pvp.sgn(Coop.I.pv.team)
		if framing:
			tp += Vector3(cos(yaw), 0, -sin(yaw)) * _combat_offset()
			tp.y += clampf((foe.sc - 1.0) * 0.51,0.0,0.56)
		global_position = global_position.lerp(tp, 1.0 - exp(-10.0 * dt))
	hands = maxf(0.0, hands - dt)
	rotation = Vector3(pitch, yaw, 0)
	trauma = maxf(0.0, trauma - dt * 2.2)
	var k := trauma * trauma * 0.22
	cam.h_offset = randf_range(-k, k)
	cam.v_offset = randf_range(-k, k)
	# A phone held upright needs a wider view to see the same fight.
	var vs := get_viewport().get_visible_rect().size
	cam.fov = lerpf(cam.fov, 58.0 if vs.x >= vs.y else 82.0, 1.0 - exp(-6.0 * dt))
	# Keep both fighters in frame at close zoom without changing the saved distance.
	var reach := maxf(dist, 5.2 + clampf(foe.sc - 1.0,0.0,1.25)) if framing else (top_d if hi else dist)
	arm.spring_length = lerpf(arm.spring_length, reach, 1.0 - exp(-6.0 * dt))
	if not cine.is_empty():
		cine["t"] += dt / maxf(0.05, Engine.time_scale)
		var ct: float = cine["t"]
		var cd: float = cine["d"]
		var ck := smoothstep(0.0, 0.12, ct) * (1.0 - smoothstep(cd - 0.2, cd, ct))
		var mid: Vector3 = cine["mid"]
		var right := Vector3(cos(yaw), 0, -sin(yaw))
		var back := Vector3(sin(yaw), 0, cos(yaw))
		# Track a shallow arc into the hit, then ease back into the chase view.
		var travel := smoothstep(0.0, maxf(cd, 0.01), ct)
		var from := mid + right * lerpf(3.26, 3.0, travel) * float(cine["side"])
		from += back * lerpf(1.21, 1.79, travel) + Vector3.UP * lerpf(0.66, 0.87, travel)
		# A side cut can put the lens through the gate or a nearby wall.
		var center := mid + Vector3.UP * 1.15
		var query := PhysicsRayQueryParameters3D.create(center,from,Game.L_WORLD)
		query.hit_from_inside = true
		var block := get_world_3d().direct_space_state.intersect_ray(query)
		if block:
			var distance := center.distance_to(block.position)
			ck *= smoothstep(1.55,2.85,distance)
			from = center + center.direction_to(from) * maxf(1.2,distance - 0.24)
		var want := Transform3D(Basis.IDENTITY, from).looking_at(center, Vector3.UP)
		var base := arm.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, arm.get_hit_length()))
		cam.global_transform = base.interpolate_with(want, ck)
		cam.fov = lerpf(58.0, 46.0, ck) if vs.x >= vs.y else lerpf(82.0, 70.0, ck)
		if ct >= cd:
			cine = {}
			cam.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0, arm.get_hit_length()))

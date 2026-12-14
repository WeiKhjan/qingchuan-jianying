extends Node3D
## Third-person camera: follows the hero, orbits with right-drag / touch drag / right stick.

var target: Node3D
var yaw := 0.0
var pitch := -0.32
var dist := 4.6
var arm: SpringArm3D
var cam: Camera3D
var dragging := false
var trauma := 0.0        # screen shake, fades by itself

func _ready() -> void:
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

func shake(a: float) -> void:
	trauma = minf(1.0, trauma + a)
	# A heavy blow also kicks the view out a little; it eases back by itself.
	if a >= 0.5:
		cam.fov += minf(4.0, a * 4.0)

func look(delta: Vector2) -> void:
	yaw -= delta.x * 0.0055
	pitch = clampf(pitch - delta.y * 0.004, -1.15, 0.35)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_RIGHT:
			dragging = e.pressed
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			dist = clampf(dist - 0.3, 2.4, 8.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			dist = clampf(dist + 0.3, 2.4, 8.0)
	elif e is InputEventMouseMotion and dragging:
		look(e.relative)

func _process(dt: float) -> void:
	var rs := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if rs.length() > 0.2:
		look(rs * 600.0 * dt)
	if target:
		var tp := target.global_position + Vector3(0, 1.45, 0)
		global_position = global_position.lerp(tp, 1.0 - exp(-10.0 * dt))
	rotation = Vector3(pitch, yaw, 0)
	trauma = maxf(0.0, trauma - dt * 2.2)
	var k := trauma * trauma * 0.22
	cam.h_offset = randf_range(-k, k)
	cam.v_offset = randf_range(-k, k)
	# A phone held upright needs a wider view to see the same fight.
	var vs := get_viewport().get_visible_rect().size
	cam.fov = lerpf(cam.fov, 58.0 if vs.x >= vs.y else 82.0, 1.0 - exp(-6.0 * dt))
	arm.spring_length = lerpf(arm.spring_length, dist, 1.0 - exp(-6.0 * dt))

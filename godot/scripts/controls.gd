extends Node
## Input actions for keyboard, mouse and gamepad, registered once at start.
## (Autoload "Controls". Kept out of the graphics settings so each has one job.)

const KEYS := {
	"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
	"move_fwd": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
	"sprint": [KEY_SHIFT], "attack": [KEY_J], "dodge": [KEY_SPACE, KEY_K],
	"interact": [KEY_E], "pause": [KEY_ESCAPE],
	"quality": [KEY_F2], "fullscreen": [KEY_F11], "show_fps": [KEY_F3],
}
const PADS := {
	"attack": JOY_BUTTON_X, "dodge": JOY_BUTTON_B, "sprint": JOY_BUTTON_LEFT_SHOULDER,
	"interact": JOY_BUTTON_A, "pause": JOY_BUTTON_START,
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in KEYS:
		if not InputMap.has_action(a):
			InputMap.add_action(a, 0.2)
		for k in KEYS[a]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(a, ev)
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", mb)
	for a in PADS:
		var jb := InputEventJoypadButton.new()
		jb.button_index = PADS[a]
		InputMap.action_add_event(a, jb)
	# Left stick moves.
	var axes := {"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
		"move_fwd": [JOY_AXIS_LEFT_Y, -1.0], "move_back": [JOY_AXIS_LEFT_Y, 1.0]}
	for a in axes:
		var jm := InputEventJoypadMotion.new()
		jm.axis = axes[a][0]
		jm.axis_value = axes[a][1]
		InputMap.action_add_event(a, jm)

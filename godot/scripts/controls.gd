extends Node
## Input actions for keyboard, mouse and gamepad, registered once at start.
## (Autoload "Controls". Kept out of the graphics settings so each has one job.)

const KEYS := {
	"move_left": [KEY_A], "move_right": [KEY_D], "move_fwd": [KEY_W], "move_back": [KEY_S],
	# The arrow keys turn and tilt the camera, so the game can be played without a mouse.
	"cam_left": [KEY_LEFT], "cam_right": [KEY_RIGHT], "cam_up": [KEY_UP], "cam_down": [KEY_DOWN],
	"cam_in": [KEY_EQUAL], "cam_out": [KEY_MINUS],
	"focus_foe": [KEY_R], "sprint": [KEY_SHIFT], "attack": [KEY_J], "dodge": [KEY_SPACE, KEY_K],
	"interact": [KEY_E], "pause": [KEY_ESCAPE],
	"skill_1": [KEY_U, KEY_1], "skill_2": [KEY_I, KEY_2], "skill_3": [KEY_O, KEY_3], "skill_4": [KEY_L, KEY_4],
	"salve": [KEY_H, KEY_F], "swap_weapon": [KEY_Q], "map": [KEY_M],
	"quality": [KEY_F2], "fullscreen": [KEY_F11], "show_fps": [KEY_F3],
}
const PADS := {
	"focus_foe": JOY_BUTTON_RIGHT_STICK, "attack": JOY_BUTTON_X, "dodge": JOY_BUTTON_B, "sprint": JOY_BUTTON_LEFT_SHOULDER,
	"interact": JOY_BUTTON_A, "pause": JOY_BUTTON_START,
	"skill_1": JOY_BUTTON_Y, "skill_2": JOY_BUTTON_RIGHT_SHOULDER, "skill_3": JOY_BUTTON_DPAD_UP, "skill_4": JOY_BUTTON_DPAD_RIGHT,
	"salve": JOY_BUTTON_DPAD_DOWN, "swap_weapon": JOY_BUTTON_DPAD_LEFT, "map": JOY_BUTTON_BACK,
}

## Two ways to play on a computer, chosen in the settings:
##   "kb"     keyboard only: the arrow keys turn the camera, J strikes, U I O L (or 1-4) use arts
##   "mouse"  keyboard and mouse: the mouse turns the camera without holding a button,
##            left button strikes, right button uses the chosen art, the wheel chooses it
func mode() -> String:
	return str(Game.state.get("ctl", "kb"))

func mouse_mode() -> bool:
	return mode() == "mouse"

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

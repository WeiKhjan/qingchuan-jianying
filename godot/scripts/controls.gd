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
	"salve": [KEY_H, KEY_F], "swap_weapon": [KEY_Q], "map": [KEY_M], "guide": [KEY_G],
	"quality": [KEY_F2], "fullscreen": [KEY_F11], "show_fps": [KEY_F3],
}
const PADS := {
	"focus_foe": JOY_BUTTON_RIGHT_STICK, "attack": JOY_BUTTON_X, "dodge": JOY_BUTTON_B, "sprint": JOY_BUTTON_LEFT_SHOULDER,
	"interact": JOY_BUTTON_A, "pause": JOY_BUTTON_START,
	"skill_1": JOY_BUTTON_Y, "skill_2": JOY_BUTTON_RIGHT_SHOULDER, "skill_3": JOY_BUTTON_DPAD_UP, "skill_4": JOY_BUTTON_DPAD_RIGHT,
	"salve": JOY_BUTTON_DPAD_DOWN, "swap_weapon": JOY_BUTTON_DPAD_LEFT, "map": JOY_BUTTON_BACK, "guide": JOY_BUTTON_LEFT_STICK,
}

## What each gamepad button is called in the on-screen hints (Xbox names, which the
## Steam Deck shares apart from its menu buttons).
const PAD_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_START: "Menu", JOY_BUTTON_BACK: "View",
}
## The d-pad, in words: the game's fonts have no arrows. [Chinese, English]
const DPAD_NAMES := {
	JOY_BUTTON_DPAD_UP: ["上", "Up"], JOY_BUTTON_DPAD_RIGHT: ["右", "Right"],
	JOY_BUTTON_DPAD_DOWN: ["下", "Down"], JOY_BUTTON_DPAD_LEFT: ["左", "Left"],
}

## Whether the player last touched a gamepad. The hints then name its buttons, and
## switch back as soon as a key or mouse button is pressed.
var pad := false
signal device_changed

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
	# A Steam Deck, or a PC with a controller plugged in, starts with gamepad hints.
	pad = not OS.has_feature("mobile") and not OS.has_feature("web") and Input.get_connected_joypads().size() > 0
	Input.joy_connection_changed.connect(func(_id, connected): _use_pad(connected))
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
	var config := ConfigFile.new()
	var saved := config.load(FILE) == OK
	for action in EDITABLE:
		keys[action] = config.get_value("keys",action,KEYS[action][0]) if saved else KEYS[action][0]
	_apply_keys()

## Remap primary physical keys independently of saves and keyboard layout.
const FILE := "user://keys.cfg"
const EDITABLE := {
	"move_fwd":"向前", "move_back":"向后", "move_left":"向左", "move_right":"向右",
	"attack":"出招", "dodge":"翻滚", "interact":"交谈", "focus_foe":"锁定",
	"swap_weapon":"换兵器", "sprint":"疾跑", "salve":"金创药", "map":"地图", "guide":"寻路",
	"skill_1":"武学 1", "skill_2":"武学 2", "skill_3":"武学 3", "skill_4":"武学 4"
}
var keys := {}

func _apply_keys() -> void:
	for action in EDITABLE:
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				InputMap.action_erase_event(action, event)
		var key := InputEventKey.new()
		key.physical_keycode = keys[action]
		InputMap.action_add_event(action, key)
		for i in range(1, KEYS[action].size()):
			var extra := InputEventKey.new()
			extra.physical_keycode = KEYS[action][i]
			InputMap.action_add_event(action, extra)

func key_name(action: String) -> String:
	var code: Key = keys.get(action,KEYS[action][0])
	if DisplayServer.get_name() != "headless":
		code = DisplayServer.keyboard_get_keycode_from_physical(code)
	return OS.get_keycode_string(code)

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton and e.pressed or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5:
		_use_pad(true)
	elif e is InputEventKey and e.pressed or e is InputEventMouseButton and e.pressed:
		_use_pad(false)

func _use_pad(on: bool) -> void:
	if on != pad:
		pad = on
		device_changed.emit()

## What to press for an action, as the hints should show it: the gamepad button while
## a gamepad is in use, otherwise the (possibly remapped) key.
func prompt(action: String) -> String:
	if pad and PADS.has(action):
		var b: int = PADS[action]
		if DPAD_NAMES.has(b):
			return DPAD_NAMES[b][1 if Lang.en else 0]
		return PAD_NAMES.get(b, "?")
	return key_name(action)

## Show the mouse preset's secondary key only while the primary is unchanged.
func hint(action: String) -> String:
	if pad and PADS.has(action):
		return prompt(action)
	if mouse_mode() and KEYS[action].size() > 1 and keys[action] == KEYS[action][0] and action != "dodge":
		return OS.get_keycode_string(KEYS[action][1])
	return key_name(action)

func skill_keys() -> Array:
	return [hint("skill_1"), hint("skill_2"), hint("skill_3"), hint("skill_4")]

func _save_keys() -> bool:
	var cfg := ConfigFile.new()
	for a in EDITABLE:
		cfg.set_value("keys",a,keys[a])
	if cfg.save(FILE) != OK:
		return false
	_apply_keys()
	return true

func reset_keys() -> void:
	for a in EDITABLE:
		keys[a] = KEYS[a][0]
	_save_keys()

func bind_key(action: String, code: Key) -> bool:
	if not action in EDITABLE or code in [KEY_NONE,KEY_ESCAPE,KEY_TAB,KEY_ENTER]:
		return false
	for a in KEYS:
		if code in KEYS[a] and (not a in EDITABLE or KEYS[a][0] != code):
			return false
	var previous := keys.duplicate()
	# Swap conflicting primary actions so no action becomes unreachable.
	for a in EDITABLE:
		if keys[a] == code:
			keys[a] = keys[action]
			break
	keys[action] = code
	if _save_keys():
		return true
	keys = previous
	return false

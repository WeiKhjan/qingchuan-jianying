extends Node
## Android back: must open/close the menu, never quit. Also checks the quit setting.
var M: Node
var f := 0

func _ready() -> void:
	M = load("res://main.tscn").instantiate()
	add_child(M)

func back() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)

func _process(_d: float) -> void:
	f += 1
	var U = G.U
	if f == 20:
		back()   # on the title screen: nothing happens
		print("title after back: ", U.state)
		U._start(false)
	elif f == 90:
		while U.dl != null:
			U.dl = null
		U.state = "play"
		back()
		print("play -> back: ", U.state)
	elif f == 100:
		back()
		print("menu -> back: ", U.state)
	elif f == 110:
		var ok: bool = not ProjectSettings.get_setting("application/config/quit_on_go_back", true) \
			and ProjectSettings.get_setting("debug/file_logging/enable_file_logging", false)
		print("settings ok: ", ok)
		get_tree().quit()

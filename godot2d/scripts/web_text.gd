class_name WebText
## A phone browser does not raise its on-screen keyboard for Godot's own text
## fields, so there a tap on one asks through the browser's text box instead.

static var _last := 0

static func on_phone_web() -> bool:
	return OS.has_feature("web") and (OS.has_feature("web_android") or OS.has_feature("web_ios") \
		or DisplayServer.is_touchscreen_available())

static func hook(e: LineEdit, title: String) -> void:
	if not on_phone_web():
		return
	e.gui_input.connect(func(ev: InputEvent) -> void:
		var tap: bool = (ev is InputEventScreenTouch and not ev.pressed) \
			or (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed)
		if not tap:
			return
		e.accept_event()
		# One finger lift arrives as a touch and as a mouse click: ask once.
		var now := Time.get_ticks_msec()
		if now - _last < 700:
			return
		_last = now
		ask(e, title))

static func ask(e: LineEdit, title: String) -> void:
	var got = JavaScriptBridge.eval("window.prompt(%s, %s)" % [JSON.stringify(title), JSON.stringify(e.text)], true)
	e.release_focus()
	if got == null:
		return                     # cancelled: keep what was there
	var t := str(got).strip_edges()
	if e.max_length > 0:
		t = t.left(e.max_length)
	e.text = t
	e.caret_column = t.length()
	e.text_changed.emit(t)

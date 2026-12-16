extends Control
## On-screen joystick, attack, dodge, the four martial-art buttons, salve and
## weapon swap, and drag-to-look for phones.

signal look(delta: Vector2)
signal zoom(f: float)          # two fingers pinching the view: < 1 closer, > 1 farther
signal attack
signal dodge
signal skill(i: int)
signal salve
signal swap

var move := Vector2.ZERO
var hero: Node                 # for cooldowns on the skill buttons
var active := true             # false while a menu or conversation is open
var stick_id := -1
var look_id := -1
var looks := {}                # fingers on the view (not the stick or a button): index -> position
var pinch_d := 0.0
var stick_origin := Vector2.ZERO
var stick_pos := Vector2.ZERO
var buttons := {}   # name -> [centre, radius, label]
var pressed_btn := {}
var safe := Vector4.ZERO   # left, top, right, bottom insets (notch, home bar) in canvas units
var talk_mode := false:    # the attack button reads 谈 when someone is in reach
	set(v):
		if v != talk_mode:
			talk_mode = v
			queue_redraw()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Game.skills_changed.connect(queue_redraw)

func _layout() -> void:
	var s := size
	var u := minf(s.x, s.y)
	var r := s.x - safe.z
	var b := s.y - safe.w
	var ac := Vector2(r - u * 0.2, b - u * 0.22)
	buttons = {
		"attack": [ac, u * 0.11, "谈" if talk_mode else "攻"],
		"dodge": [Vector2(r - u * 0.42, b - u * 0.13), u * 0.08, "闪"],
		"salve": [Vector2(r - u * 0.08, b - u * 0.66), u * 0.045, "药"],
		"swap": [Vector2(r - u * 0.2, b - u * 0.66), u * 0.045, "换"],
	}
	var sk: Array = Game.state.get("sk", [])
	for i in sk.size():
		var a := deg_to_rad(175.0 - i * 35.0)
		var nm := str(Game.skills[sk[i]].get("g", str(Game.skills[sk[i]]["n"]).substr(0, 1)))
		buttons["skill%d" % i] = [ac + Vector2(cos(a), -sin(a)) * u * 0.3, u * 0.058, nm]

func _input(e: InputEvent) -> void:
	if not visible:
		return
	if not active:
		stick_id = -1
		look_id = -1
		looks.clear()
		move = Vector2.ZERO
		return
	_layout()
	if e is InputEventScreenTouch:
		if e.pressed:
			for nm in buttons:
				var bt: Array = buttons[nm]
				if e.position.distance_to(bt[0]) < bt[1] * 1.25:
					pressed_btn[e.index] = nm
					if nm.begins_with("skill"):
						skill.emit(int(nm.substr(5)))
					else:
						emit_signal(nm)
					queue_redraw()
					get_viewport().set_input_as_handled()
					return
			if e.position.x < size.x * 0.42 and e.position.y > size.y * 0.3 and stick_id < 0:
				stick_id = e.index
				stick_origin = e.position
				stick_pos = e.position
			else:
				looks[e.index] = e.position
				if look_id < 0:
					look_id = e.index
				pinch_d = _pinch() if looks.size() >= 2 else 0.0
		else:
			if e.index == stick_id:
				stick_id = -1
				move = Vector2.ZERO
			looks.erase(e.index)
			pinch_d = _pinch() if looks.size() >= 2 else 0.0
			if e.index == look_id:
				look_id = looks.keys()[0] if looks.size() else -1
			pressed_btn.erase(e.index)
		queue_redraw()
	elif e is InputEventScreenDrag:
		if e.index == stick_id:
			var r := minf(size.x, size.y) * 0.12
			var d: Vector2 = e.position - stick_origin
			if d.length() > r:
				stick_origin += d - d.normalized() * r   # the base follows the thumb
			stick_pos = e.position
			move = ((stick_pos - stick_origin) / r).limit_length(1.0)
			queue_redraw()
		elif looks.has(e.index):
			looks[e.index] = e.position
			if looks.size() >= 2:
				# two fingers: pinch in to see more, spread them to come closer
				var d := _pinch()
				if pinch_d > 8.0 and d > 8.0:
					zoom.emit(pinch_d / d)
				pinch_d = d
			elif e.index == look_id:
				look.emit(e.relative * 1.4)

func _pinch() -> float:
	var k := looks.keys()
	return (looks[k[0]] as Vector2).distance_to(looks[k[1]])

func _process(_dt: float) -> void:
	if visible and hero:
		queue_redraw()   # cooldowns tick down on the skill buttons

func _draw() -> void:
	_layout()
	var u := minf(size.x, size.y)
	var base := stick_origin if stick_id >= 0 else Vector2(safe.x + u * 0.24, size.y - safe.w - u * 0.24)
	var knob := stick_pos if stick_id >= 0 else base
	draw_circle(base, u * 0.12, Color(0, 0, 0, 0.22))
	draw_arc(base, u * 0.12, 0, TAU, 48, Color(1, 0.9, 0.7, 0.35), 2.0, true)
	draw_circle(knob, u * 0.05, Color(1, 0.92, 0.75, 0.45))
	var font := get_theme_default_font()
	var st := Game.state
	for nm in buttons:
		var bt: Array = buttons[nm]
		var on := pressed_btn.values().has(nm)
		var fill := Color(0.5, 0.36, 0.08, 0.7) if (talk_mode and nm == "attack") else Color(0.35, 0.05, 0.03, 0.42)
		var rim := Color(0.95, 0.75, 0.38, 0.8)
		var dim := false
		var cd := 0.0
		var cdm := 1.0
		var text: String = bt[2]
		if nm.begins_with("skill"):
			var k: String = st["sk"][int(nm.substr(5))]
			rim = Color(Game.col(int(Game.SKCOL.get(k, 0xffe0a0))), 0.9)
			fill = Color(0.08, 0.1, 0.16, 0.55)
			dim = float(st["qi"]) < Game.sk_q(k)
			if hero:
				cd = float(hero.cds.get(k, 0.0))
				cdm = Game.sk_cd(k)
		elif nm == "salve":
			fill = Color(0.05, 0.25, 0.1, 0.5)
			dim = int(st.get("pot", 0)) <= 0
			text = "药%d" % int(st.get("pot", 0))
		elif nm == "swap":
			dim = Game.owned_weapons().size() < 2
		if on:
			fill.a = minf(1.0, fill.a + 0.2)
		draw_circle(bt[0], bt[1], fill)
		draw_arc(bt[0], bt[1], 0, TAU, 48, Color(rim, rim.a * (0.4 if dim else 1.0)), 2.5, true)
		if nm.begins_with("skill") and hero and cd <= 0.0 and not dim:
			var left := Brawl.ao_ready(hero, str(st["sk"][int(nm.substr(5))]))
			if left > 0.0:
				# an 奥义 waits on this art: a gold ring that closes in as the time runs out
				var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.012)
				draw_arc(bt[0], bt[1] * (1.08 + 0.3 * left / Brawl.AO_GAP), 0, TAU, 48, Color(1.0, 0.86, 0.4, pulse), 4.0, true)
		if cd > 0.0:
			draw_circle(bt[0], bt[1], Color(0, 0, 0, 0.45))
			draw_arc(bt[0], bt[1] * 0.86, -PI * 0.5, -PI * 0.5 + TAU * clampf(cd / cdm, 0.0, 1.0), 32, Color(1, 1, 1, 0.75), 4.0, true)
		text = Lang.t(text)
		var fs := int(bt[1] * (0.9 if text.length() < 2 else 0.62 if text.length() < 3 else 0.46))
		var tsz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
		draw_string(font, bt[0] + Vector2(-tsz.x * 0.5, tsz.y * 0.32), text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs, Color(1, 0.92, 0.78, 0.45 if dim or cd > 0.0 else 1.0))

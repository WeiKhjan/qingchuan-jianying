extends Control
## On-screen joystick, attack, dodge, the four martial-art buttons, salve and
## weapon swap, and drag-to-look for phones.

const Icons := preload("res://scripts/combat_icons.gd")

signal look(delta: Vector2)
signal zoom(f: float)          # two fingers pinching the view: < 1 closer, > 1 farther
signal attack
signal dodge
signal skill(i: int)
signal salve
signal swap
signal focus_foe

var move := Vector2.ZERO
var hero: Node                 # for cooldowns on the skill buttons
var active := true             # false while a menu or conversation is open
var stick_id := -1
var look_id := -1
var looks := {}                # fingers on the view (not the stick or a button): index -> position
var pinch_d := 0.0
var stick_origin := Vector2.ZERO
var stick_pos := Vector2.ZERO
var cluster_left := 0.0  # left edge of the action buttons in viewport units
var buttons := {}   # name -> [centre, radius, icon ID]
var pressed_btn := {}
var safe := Vector4.ZERO   # left, top, right, bottom insets (notch, home bar) in canvas units
var talk_mode := false:    # the attack button shows a speech bubble when someone is in reach
	set(v):
		if v != talk_mode:
			talk_mode = v
			queue_redraw()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Game.skills_changed.connect(queue_redraw)

## The size every control is measured in. On a phone held sideways this is the
## screen's height; on a squarer screen (a folding phone opened, a tablet) it is
## capped, so the buttons keep a thumb's size and stay in the corners instead of
## growing into the middle of the view.
func _unit() -> float:
	return minf(minf(size.x, size.y), maxf(size.x, size.y) * 0.6)

func _layout() -> void:
	var s := size
	var u := _unit()
	var r := s.x - safe.z
	var b := s.y - safe.w
	# Shift the entire cluster toward the edge without shrinking touch targets.
	var layout := int(Game.state.get("touch_layout", 1))
	if layout == 1:
		r += 0.043 * u
		b += 0.028 * u
	elif layout == 2:
		b -= 0.072 * u
	var ac := Vector2(r - u * 0.2, b - u * 0.22)
	buttons = {
		"attack": [ac, u * 0.11, "talk" if talk_mode else "attack"],
		"dodge": [Vector2(r - u * 0.42, b - u * 0.13), u * 0.08, "dodge"],
		"salve": [Vector2(minf(s.x - safe.z - u * 0.06, r - u * 0.08), b - u * 0.66), u * 0.045, "salve"],
		"swap": [Vector2(r - u * 0.2, b - u * 0.66), u * 0.045, "swap"],
	}
	if Game.world and (Game.world.near > 0 or Game.world.focused()):
		buttons["focus_foe"] = [Vector2(r - u * 0.32, b - u * 0.66), u * 0.045, "unlock" if Game.world.focused() else "focus_foe"]
	var sk: Array = Game.state.get("sk", [])
	for i in sk.size():
		var a := deg_to_rad(175.0 - i * 35.0)
		buttons["skill%d" % i] = [ac + Vector2(cos(a), -sin(a)) * u * 0.3, u * 0.058, sk[i]]
	cluster_left = size.x
	for button in buttons.values():
		cluster_left = minf(cluster_left, button[0].x - button[1])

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
			var r := _unit() * 0.12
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
	var u := _unit()
	var now := Time.get_ticks_msec() * 0.001
	var base := stick_origin if stick_id >= 0 else Vector2(safe.x + u * 0.24, size.y - safe.w - u * 0.24)
	var knob := stick_pos if stick_id >= 0 else base
	var gold := Color(0.95, 0.78, 0.42)
	# the stick: a ringed dish with four marks, and a domed knob
	var ja := 0.9 if stick_id >= 0 else 0.6
	draw_circle(base, u * 0.125, Color(0, 0, 0, 0.26 * ja))
	draw_arc(base, u * 0.125, 0, TAU, 64, Color(gold, 0.55 * ja), 2.5, true)
	draw_arc(base, u * 0.105, 0, TAU, 64, Color(1, 1, 1, 0.07 * ja), u * 0.012, true)
	for i in 4:
		var d := Vector2.RIGHT.rotated(i * PI * 0.5)
		HudBar.diamond(self, base + d * u * 0.125, u * 0.011, Color(gold, 0.9 * ja))
	HudBar.orb(self, knob, u * 0.052, gold, Color(1.0, 0.95, 0.82), Color(0.5, 0.38, 0.2), stick_id >= 0, ja)
	var font := get_theme_default_font()
	var st := Game.state
	for nm in buttons:
		var bt: Array = buttons[nm]
		var c: Vector2 = bt[0]
		var r: float = bt[1]
		var on := pressed_btn.values().has(nm)
		var rim := gold
		var c_in := Color(0.5, 0.14, 0.1)
		var c_out := Color(0.12, 0.03, 0.04)
		var dim := false
		var cd := 0.0
		var cdm := 1.0
		var icon: String = bt[2]
		if nm == "attack":
			if talk_mode:
				c_in = Color(1.0, 0.86, 0.5)
				c_out = Color(0.62, 0.42, 0.1)
			# a thin outer ring with four studs sets the main button apart
			draw_arc(c, r + u * 0.02, 0, TAU, 72, Color(gold, 0.5), 1.5, true)
			for i in 4:
				HudBar.diamond(self, c + Vector2.RIGHT.rotated(PI * 0.25 + i * PI * 0.5) * (r + u * 0.02), u * 0.008, Color(gold, 0.9))
		elif nm == "dodge":
			rim = Color(0.56, 0.82, 1.0)
			c_in = Color(0.2, 0.36, 0.52)
			c_out = Color(0.03, 0.05, 0.09)
		elif nm.begins_with("skill"):
			var k: String = st["sk"][int(nm.substr(5))]
			rim = Game.col(int(Game.SKCOL.get(k, 0xffe0a0)))
			c_in = rim.darkened(0.55)
			c_out = Color(0.03, 0.04, 0.07)
			dim = float(st["qi"]) < Arts.cost(hero, k)
			if hero:
				cd = float(hero.cds.get(k, 0.0))
				cdm = Game.sk_cd(k)
		elif nm == "salve":
			rim = Color(0.5, 0.9, 0.6)
			c_in = Color(0.12, 0.42, 0.22)
			c_out = Color(0.02, 0.08, 0.04)
			dim = int(st.get("pot", 0)) <= 0
		elif nm == "focus_foe":
			rim = Color("98f5df")
			c_in = Color("237168") if Game.world.focused() else Color("1b3f47")
			c_out = Color("061923")
		elif nm == "swap":
			c_in = Color(0.36, 0.3, 0.42)
			c_out = Color(0.05, 0.04, 0.07)
			dim = Game.owned_weapons().size() < 2 and not Coop.pvp
		var a := 0.45 if dim else 0.92
		var bs := {}
		if nm.begins_with("skill") and hero:
			bs = Arts.btn(hero, str(st["sk"][int(nm.substr(5))]))
			if bs["g"] != "":
				cd = 0.0          # the second press is ready whatever the art's own rest
				dim = false
				a = 0.92
				c_in = c_in.lightened(0.35)
			if not Arts.fits(str(st["sk"][int(nm.substr(5))])):
				dim = true
				a = 0.4
				c_in = Color(0.2, 0.2, 0.22)
		HudBar.orb(self, c, r, rim, c_in, c_out, on, a)
		if icon == "swap":
			Icons.paint_swap(self, Game.wc_cur(), c, r * 1.7, a, on)
		else:
			Icons.paint(self, icon, c, r * 1.7, a, on)
		if not bs.is_empty():
			if bs.g != "":
				Icons.followup(self, font, c, r, Lang.t(bs.g))
			if bs.window > 0.0:
				draw_arc(c, r * 1.1, -PI * 0.5, -PI * 0.5 + TAU * bs.window, 48, Color("91f6df"), 5.0, true)
			elif bs["pulse"] and st.get("flashes", true):
				draw_arc(c, r * 1.1, 0, TAU, 48, Color(1, 1, 1, 0.55 + 0.45 * sin(now * 14.0)), 3.5, true)
			if float(bs["ring"]) >= 0.0:
				# 蓄力: the ring fills as the art gathers
				var fr: float = bs["ring"]
				draw_arc(c, r * 1.16, -PI * 0.5, -PI * 0.5 + TAU * fr, 48, Color(1.0, 0.95, 0.6) if fr >= 1.0 else Color(1.0, 0.75, 0.3), 6.0, true)
			if bs["tag"] != "":
				var gs := font.get_string_size(str(bs["tag"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.5))
				draw_string(font, c + Vector2(r * 0.6, -r * 0.6) - Vector2(gs.x * 0.5, 0), str(bs["tag"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.5), Color(0.7, 0.95, 1.0))
		if nm == "attack" and hero:
			var en := Arts.emp_now(hero)
			if en.size():
				# 借势: the next blow carries the last art's sect
				draw_arc(c, r * 1.12, -PI * 0.5, -PI * 0.5 + TAU * float(en[2]), 64, Color(en[1], 0.95), 5.0, true)
		if nm.begins_with("skill") and hero and cd <= 0.0 and not dim:
			var left := Brawl.ao_ready(hero, str(st["sk"][int(nm.substr(5))]))
			if left > 0.0:
				# an 奥义 waits on this art: a gold ring that closes in as the time runs out
				var pulse := 0.6 + 0.4 * sin(now * 12.0)
				draw_circle(c, r * 1.22, Color(1.0, 0.86, 0.4, 0.12 + 0.1 * pulse))
				draw_arc(c, r * (1.08 + 0.3 * left / Brawl.AO_GAP), 0, TAU, 48, Color(1.0, 0.86, 0.4, pulse), 4.0, true)
		if nm.begins_with("skill") and not Arts.fits(str(st["sk"][int(nm.substr(5))])):
			draw_circle(c, r * 0.9, Color(0, 0, 0, 0.5))
			Icons.paint_need(self, Arts.wield(str(st["sk"][int(nm.substr(5))]))[0], c, r * 1.15)
		if cd > 0.0:
			# the face stays dark and uncovers clockwise as the art comes back
			var pts := PackedVector2Array([c])
			var p := clampf(cd / cdm, 0.0, 1.0)
			var n := maxi(3, int(40 * p))
			for i in n + 1:
				pts.append(c + Vector2.UP.rotated(-TAU * p * i / n) * (r - 3.5))
			if pts.size() >= 3:
				draw_colored_polygon(pts, Color(0, 0, 0, 0.66))
			draw_arc(c, r - 2.0, -PI * 0.5 - TAU * p, -PI * 0.5, 40, Color(1, 1, 1, 0.8), 2.5, true)
		if cd > 0.6:
			var ct := "%d" % ceili(cd)
			var fs := int(r * 0.58)
			var cs := font.get_string_size(ct, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
			var cp := c + Vector2(-cs.x * 0.5, r * 0.22)
			draw_string_outline(font, cp, ct, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color("071020"))
			draw_string(font, cp, ct, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
		if nm == "salve":
			# how many are left, on a small plate at the corner
			var bc := c + Vector2(r * 0.74, -r * 0.74)
			draw_circle(bc, r * 0.36, Color(0.05, 0.03, 0.04, 0.95))
			draw_arc(bc, r * 0.36, 0, TAU, 24, Color(gold, 0.9), 1.5, true)
			var nt := str(int(st.get("pot", 0)))
			var ns := font.get_string_size(nt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.5))
			draw_string(font, bc + Vector2(-ns.x * 0.5, ns.y * 0.3), nt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.5), Color(1.0, 0.93, 0.78))

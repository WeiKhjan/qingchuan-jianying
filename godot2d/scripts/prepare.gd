extends CanvasLayer
## 准备中: before the title, every foe, blow, beast, letter and kind of weather is drawn once
## behind this screen. The first time anything is drawn costs far more than the second, and
## that cost used to fall in the middle of a fight. On the first run on a device a small trial
## also chooses how sharp the picture can be, and it is remembered (user://gfx.cfg).

const SAVE := "user://gfx.cfg"
const KIT := "1"                # raise it to have every device go through the first run again
const FIRST := 8.0              # seconds at most, the first time and after
const AGAIN := 2.5
const Chara := preload("res://scripts/chara.gd")
const Icons := preload("res://scripts/combat_icons.gd")
const PAPER := Color("efe7d6")
const INK := Color("2b2622")
const SEAL := Color("a8322a")

var M: Node
var first := true
var done := 0
var steps: Array = []
var spent := 0.0
var _bar: ColorRect
var _pct: Label
var _sheet: Node2D
var _stage: Node2D
var _on: Array = []

static func key() -> String:
	return KIT + "|" + RenderingServer.get_video_adapter_name()

static func read(k: String, or_else):
	var c := ConfigFile.new()
	return c.get_value("gfx", k, or_else) if c.load(SAVE) == OK else or_else

static func write(k: String, v) -> void:
	var c := ConfigFile.new()
	c.load(SAVE)
	c.set_value("gfx", k, v)
	c.save(SAVE)

func _ready() -> void:
	layer = 50
	first = str(read("for", "")) != key()
	var back := ColorRect.new()
	back.color = PAPER
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(back)
	# what has to be drawn on the screen itself (letters, icons) is drawn here, in the paper's own colour
	_sheet = Node2D.new()
	_sheet.modulate = Color(1, 1, 1, 0.012)
	back.add_child(_sheet)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(mid)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	mid.add_child(v)
	var brush: Font = preload("res://fonts/MaShanZheng.ttf")
	v.add_child(_text("青川剑影", 46, INK, brush))
	v.add_child(_text("首次启动，正在备好招式与山水" if first else "准备中", 14, INK.lightened(0.2), brush))
	var bed := ColorRect.new()
	bed.color = Color(INK, 0.16)
	bed.custom_minimum_size = Vector2(220, 5)
	bed.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(bed)
	_bar = ColorRect.new()
	_bar.color = SEAL
	_bar.size = Vector2(0, 5)
	bed.add_child(_bar)
	_pct = _text("0%", 11, INK.lightened(0.3), brush)
	v.add_child(_pct)
	if first:
		v.add_child(_text("只需一次，往后会快得多", 10, INK.lightened(0.4), brush))

func _text(s: String, size: int, col: Color, f: Font) -> Label:
	var l := Label.new()
	l.text = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l

func _show(part: float) -> void:
	_bar.size.x = maxf(_bar.size.x, 220.0 * clampf(part, 0.0, 1.0))
	_pct.text = "%d%%" % roundi(_bar.size.x / 2.2)

func _frame() -> void:
	var t := Time.get_ticks_usec()
	await get_tree().process_frame
	spent += (Time.get_ticks_usec() - t) * 1e-6

func run(m: Node) -> void:
	M = m
	_stage = Node2D.new()
	M.ents.add_child(_stage)
	_show(0.1)
	await _frame()
	_list()
	var limit := FIRST if first else AGAIN
	while done < steps.size() and spent < limit:
		var t := Time.get_ticks_usec()
		while done < steps.size() and Time.get_ticks_usec() - t < 9000:
			steps[done].call()
			done += 1
		_show(0.1 + 0.7 * done / steps.size())
		await _frame()
		_tidy()
	var all := done >= steps.size()
	if first:
		await _trial()
	_show(1.0)
	_stage.queue_free()
	for l in [M.fx_lo, M.fx_hi, M.fx_cel, M.fx_sp]:
		l.clear_all()
	M.glow.set_area(M.AREA_ID, {})
	if all and first:
		write("for", key())
	await _frame()
	print("WARM %d of %d steps, %.1f s%s, picture %d%%" % [done, steps.size(), spent, ", first time" if first else "", roundi(M.vp_q * 100)])

func _at() -> Vector2:
	return M.cam.position / 16.0 + Vector2(randf_range(-4, 4), randf_range(-2, 2))

func _put(n: Node, where: Node) -> void:
	where.add_child(n)
	_on.append([n, 2])

func _tidy() -> void:
	for i in range(_on.size() - 1, -1, -1):
		_on[i][1] -= 1
		if _on[i][1] <= 0:
			_on[i][0].queue_free()
			_on.remove_at(i)

func _man(look: Dictionary, i: int, scorp := false) -> Node2D:
	var ch := Node2D.new()
	ch.set_script(Chara)
	_put(ch, _stage)
	ch.setup(look, scorp)
	ch.position = _at() * 16.0
	ch.act = [null, {"ty": "slash", "p": 0.4, "dir": 1}, {"ty": "cast", "p": 0.5, "dir": 1}, {"ty": "heavy", "p": 0.6, "dir": 1}][i % 4]
	ch.mv = 1.0 if i % 4 == 0 else 0.0
	ch.hp = 0.6
	ch.sg = 0.5
	ch.daze = i % 3 == 0
	ch.flash = 0.5 if i % 2 else 0.0
	ch.aura = Color(1, 0.5, 0.2)
	return ch

func _list() -> void:
	# ---- who one meets, in every pose
	var i := 0
	for k in D.ED:
		var n := i
		steps.append(func(): _man(D.LOOK.get(k, {}), n, G.truthy(D.ED[k].get("scorp", 0))))
		i += 1
	for w in D.WC:
		for p in 4:
			steps.append(func(): _man({"wep": w, "robe": 0x3d6fa8, "hair": 0x15110e}, p))
	# ---- blows, and what the arts leave behind
	for c in [0xffe0a0, 0x9fe8ff, 0xff6a4a]:
		steps.append(func():
			var a := _at()
			M.burst(a.x, 1.0, a.y, 30, c, 6.0)
			M.sparks(a.x, 1.0, a.y, 16, c, 7.0, 1.0, 0.0))
		steps.append(func():
			var a := _at()
			M.slash(a.x, a.y, 0.4, 0.8, 2.6, 2.2, c)
			M.shock(a.x, a.y, 3.0, c)
			M._splat(a.x, a.y, 0.6))
	steps.append(func():
		var a := _at()
		M.fx_hi.add({"k": "beam", "x": a.x, "z": a.y, "face": 0.3, "w": 1.6, "len": 8.0, "col": Color("9fe8ff"), "l": 0.3})
		M.fx_hi.add({"k": "spike", "x": a.x, "z": a.y, "h": 1.6, "col": Color("c8ecff"), "l": 0.4}))
	steps.append(func():
		var a := _at()
		M.fx_lo.add({"k": "haz", "x": a.x, "z": a.y, "r": 2.0, "col": Color("8aff5a"), "l": 0.5})
		M.fx_lo.add({"k": "frost", "x": a.x, "z": a.y, "r": 2.0, "l": 0.5})
		M.fx_lo.add({"k": "yy", "x": a.x, "z": a.y, "r": 2.5, "l": 0.5})
		M.fx_cel.puff(a.x, 0.4, a.y, 8, Color("c8b89a"), 2.0, {}))
	for sect in M.AO:
		steps.append(func():
			var a := _at()
			M.fx_sp.add({"k": "spirit", "kind": M.AO[sect][1], "x": a.x, "z": a.y, "face": 0.0, "tx": a.x, "tz": a.y + 3.0, "col": D.col(M.AO[sect][2]), "l": 0.3}))
	# ---- rain and drifting light
	for a in ["marsh", "kunlun", "bamboo"]:
		steps.append(func(): M.glow.set_area(a, {}))
	# ---- letters and icons, at the sizes the fight uses
	for id in Icons.CELLS:
		if int(Icons.CELLS[id]) % 6 == 0:
			steps.append(func():
				var c := Node2D.new()
				c.draw.connect(func(): Icons.paint(c, id, Vector2(40, 40), 60.0))
				_put(c, _sheet))
	var words := ""
	for k in D.SK:
		words += str(D.SK[k].n)
	words += "0123456789+%连击破绽格挡闪避气绝会心处决残页第二重三内力不足"
	for f in [preload("res://fonts/NotoSansSC-Bold.ttf"), preload("res://fonts/MaShanZheng.ttf"), preload("res://fonts/NotoSansSC.ttf")]:
		for sz in [13, 15, 20, 26]:
			steps.append(func(): _put(_text(words, sz, INK, f), _sheet))

## How sharp can the picture be? A small fight is drawn, and if it does not run well the
## world is drawn a little smaller, which in play would only happen after seconds of stutter.
func _trial() -> void:
	while true:
		for i in 5:
			_man(D.LOOK.get(["bandit", "brute", "cultist", "assassin", "bandit"][i], {}), i + 1)
			_on[-1][1] = 9999
		var ms := PackedFloat32Array()
		var t := Time.get_ticks_usec()
		var until := t + 700000
		var n := 0
		while n < 46 and (Time.get_ticks_usec() < until or n < 10):
			if n % 12 == 0:
				var a := _at()
				M.burst(a.x, 1.0, a.y, 30, 0xffe0a0, 6.0)
				M.slash(a.x, a.y, 0.4, 0.8, 2.6, 2.2, 0x9fe8ff)
			await get_tree().process_frame
			var u := Time.get_ticks_usec()
			if n >= 4:                  # the first frames at a new size pay for it
				ms.append((u - t) * 0.001)
			t = u
			n += 1
		ms.sort()
		for o in _on:
			o[1] = 0
		_tidy()
		_show(0.8 + 0.2 * (1.0 - M.vp_q) / 0.45)
		@warning_ignore("integer_division")
		if ms[ms.size() / 2] < 24.0 or M.vp_q <= 0.56:
			break
		M.vp_q = maxf(0.55, M.vp_q - 0.15)
		M._fit_vp()
	write("sharp", M.vp_q)

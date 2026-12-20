extends Control
## 同道共战 on screen: the room (make one, or join with a friend's code), the
## party's health during the fight, and how the fight ended. Overlays come from
## ui.gd (_ov), so they look and scroll like the rest of the game's.

var ui                          # ui.gd
var co: Coop
var name_e: LineEdit
var code_e: LineEdit
var msg := ""
var _key := ""                  # what the room overlay shows: rebuilt only when it changes
var _res_key := ""

func setup(u) -> void:
	ui = u
	co = Coop.I
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui._ov("coop", 540, true)
	ui._ov("coopres", 520, true)
	ui._ov("coopm", 420, true)
	_build_menu()
	co.changed.connect(_refresh)
	co.said.connect(func(t: String):
		msg = t
		if Coop.on:
			ui.toast(t, 3)
		_key = ""
		_refresh())

func open() -> void:
	A.sfx("ui")
	msg = ""
	_key = ""
	ui.show_ov("coop")
	_refresh()

func _box(id: String) -> VBoxContainer:
	var v: VBoxContainer = ui.OV[id].v
	for c in v.get_children():
		v.remove_child(c)
		c.queue_free()
	return v

func _refresh() -> void:
	if ui.state == "coop":
		var k := "%s|%s|%s|%s|%s|%s" % [co.phase, co.room, co.host, co.map, co.peers.keys(), msg]
		for id in co.peers:
			k += str(co.peers[id].get("name", "")) + str(co.peers[id].get("lv", 1))
		if k != _key:
			_key = k
			_build_room()
	if co.phase == "over" and Coop.on:
		var rk := "%s|%s|%s|%s" % [co.won, co.wave, co.host, co.count()]
		if rk != _res_key or ui.state != "coopres":
			_res_key = rk
			_build_result()
			if ui.state in ["play", "coopm"]:
				ui.show_ov("coopres")
	elif ui.state == "coopres" and co.phase != "over":
		ui.hide_ov()

func _line(ph: String, txt: String, maxl: int) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = ph
	e.text = txt
	e.max_length = maxl
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.custom_minimum_size = Vector2(200, 44)
	e.add_theme_font_size_override("font_size", 18)
	WebText.hook(e, ph)
	return e

func _saved_name() -> String:
	if FileAccess.file_exists("user://coop_name.txt"):
		return FileAccess.get_file_as_string("user://coop_name.txt").strip_edges().left(12)
	return ""

func _keep_name() -> String:
	var n := name_e.text.strip_edges().left(12) if name_e else ""
	if n == "":
		n = "少侠"
	var f := FileAccess.open("user://coop_name.txt", FileAccess.WRITE)
	if f:
		f.store_string(n)
	return n

func _build_room() -> void:
	var v := _box("coop")
	v.add_child(ui._h1("同道共战", 56))
	if co.phase == "off":
		v.add_child(ui._lbl("两到四位同道，一同抵挡十二波来敌，三波一位强敌。人越多，敌人越多越强。\n这里不得经验、不掉东西，也不存档：打完回到自己的江湖，一切如旧。", 14, Color(1, 1, 1, 0.85)))
		name_e = _line("你的名号", _saved_name(), 12)
		var nr := CenterContainer.new()
		nr.add_child(name_e)
		v.add_child(nr)
		var b1: Button = ui._btn("开一个房间", func():
			A.sfx("ui")
			msg = ""
			co.create(_keep_name()), "big")
		var cr := HBoxContainer.new()
		cr.alignment = BoxContainer.ALIGNMENT_CENTER
		cr.add_theme_constant_override("separation", 8)
		code_e = _line("房号", Coop.last_room(), 4)
		code_e.custom_minimum_size = Vector2(120, 44)
		code_e.text_submitted.connect(func(_t): _join())
		cr.add_child(code_e)
		var bj: Button = ui._btn("加入", func(): _join(), "gold")
		bj.custom_minimum_size = Vector2(90, 44)
		cr.add_child(bj)
		var bk: Button = ui._btn("返回", func():
			A.sfx("ui")
			co.close()
			ui.show_title(), "alt")
		ui._btns(v, [b1])
		v.add_child(ui._lbl("或者输入同道给你的四位房号：", 14, Color(1, 1, 1, 0.8)))
		v.add_child(cr)
		if msg != "":
			v.add_child(ui._lbl(msg, 14, Color("#ffcf9a")))
		ui._btns(v, [bk])
	else:
		if co.phase == "connecting":
			v.add_child(ui._lbl("正在连上房间 " + co.room + " …", 17))
		else:
			v.add_child(ui._lbl("房号", 14, Color(1, 1, 1, 0.7)))
			var rl: Label = ui._lbl(co.room, 48, Color("#fff4dc"), ui.FB)   # a plain face: 2 and Z must not look alike
			v.add_child(rl)
			v.add_child(ui._lbl("把房号告诉同道，让他们在「同道共战」里输入加入。最多四人。", 13, Color(1, 1, 1, 0.8)))
			var names := [co.my_name + ("（房主）" if co.host else "") + " · 你"]
			for id in co.peers:
				var p: Dictionary = co.peers[id]
				names.append(str(p["name"]) + ("（房主）" if id == co.host_id else "") + " · %d级" % int(p.get("lv", 1)))
			v.add_child(ui._lbl("\n".join(names), 17, Color("#ffe9b8")))
			if co.host:
				var bm: Button = ui._btn("战场：" + str(Coop.MAP_NAMES[co.map]), func():
					A.sfx("ui")
					co.map = Coop.MAPS[(Coop.MAPS.find(co.map) + 1) % Coop.MAPS.size()]
					_key = ""
					_refresh(), "gold")
				bm.custom_minimum_size = Vector2(200, 42)
				var bs: Button = ui._btn("开战" if co.count() > 1 else "独自开战（可先试手）", func():
					A.sfx("ui")
					co.start(), "big")
				ui._btns(v, [bm, bs])
			else:
				v.add_child(ui._lbl("等房主开战…（战场：" + str(Coop.MAP_NAMES[co.map]) + "）", 15, Color(1, 1, 1, 0.85)))
		if msg != "":
			v.add_child(ui._lbl(msg, 14, Color("#ffcf9a")))
		ui._btns(v, [ui._btn("离开房间", func():
			A.sfx("ui")
			msg = ""
			co.close(), "alt")])
	ui._layout_ov()

func _join() -> void:
	A.sfx("ui")
	msg = ""
	co.join(code_e.text if code_e else "", _keep_name())

func _build_result() -> void:
	var v := _box("coopres")
	v.add_child(ui._h1("大获全胜" if co.won else "力战不敌", 60))
	if co.why != "":
		v.add_child(ui._lbl(co.why, 16))
	var t := int(co.run_t)
	v.add_child(ui._lbl("撑到第 %d 波 · 用时 %d:%02d · 同道 %d 人" % [co.wave, t / 60, t % 60, co.count()], 15, Color("#ffe9b8")))
	var bs := []
	if co.host and co.connected():
		bs.append(ui._btn("再战一场", func(): A.sfx("ui"); co.again(), "big"))
	elif co.connected():
		v.add_child(ui._lbl("等房主再开一局…", 14, Color(1, 1, 1, 0.8)))
	bs.append(ui._btn("离开", func(): A.sfx("ui"); co.leave(), "alt"))
	ui._btns(v, bs)
	ui._layout_ov()

## In a fight the menu only offers going on, or leaving: the fight does not wait.
func _build_menu() -> void:
	var v: VBoxContainer = ui.OV["coopm"].v
	v.add_child(ui._h1("同道共战", 44))
	v.add_child(ui._lbl("战斗不会停下，同道还在拼杀。", 14, Color(1, 1, 1, 0.85)))
	ui._btns(v, [ui._btn("回到战场", func(): A.sfx("ui"); ui.hide_ov(), "big"),
		ui._btn("离开同道共战", func(): A.sfx("ui"); co.leave(), "alt")])

# ---------------------------------------------------------------- the party, drawn over the fight
func _process(_dt: float) -> void:
	if Coop.on:
		queue_redraw()
	elif visible:
		queue_redraw()

func _draw() -> void:
	if not Coop.on or ui.state == "title":
		return
	var f: Font = ui.FB
	var x: float = 12.0 + ui.safe.l
	var y: float = 96.0 + ui.safe.t
	var head := ""
	if co.phase == "over":
		head = "战罢"
	elif co.live:
		head = "第 %d/%d 波 · 余敌 %d" % [co.wave, Coop.WAVES, co._alive() if co.W else 0]
	else:
		head = "第 %d 波将至 · %d" % [co.wave + 1, maxi(0, int(ceil(co.rest_t)))] if co.host or co.wave == 0 else "稍作喘息…"
	_t(f, head, Vector2(x, y), 14, Color("#ffe27a"))
	y += 8
	var rows := [[co.my_name + "（你）", float(G.S.hp) / maxf(1.0, float(G.S.mhp)), co.W.P.dead]]
	for g in co.ghosts():
		rows.append([g.name, float(g.hp) / float(g.mh), g.dead])
	for r in rows:
		y += 18
		_t(f, str(r[0]), Vector2(x, y), 12, Color(1, 1, 1, 0.5) if r[2] else Color("#f6efe2"))
		var bx := x + 96.0
		draw_rect(Rect2(bx, y - 9, 90, 7), Color(0, 0, 0, 0.6))
		if not r[2]:
			draw_rect(Rect2(bx + 1, y - 8, 88 * clampf(r[1], 0.0, 1.0), 5), Color(0.42, 0.86, 0.5) if r[1] > 0.3 else Color(0.95, 0.4, 0.3))
		else:
			_t(f, "倒下", Vector2(bx + 96, y), 11, Color(1, 0.5, 0.4))
	if co.ping_ms >= 0:
		y += 16
		_t(ui.FR, "房 %s · %d ms" % [co.room, co.ping_ms], Vector2(x, y), 10, Color(1, 1, 1, 0.5))
	if co.W.P.dead and co.phase == "play":
		var s := "你倒下了…同道击退这一波，你就能再站起来"
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		_t(f, s, Vector2((size.x - w) / 2, size.y * 0.32), 18, Color("#ffd0c0"))

func _t(f: Font, s: String, p: Vector2, sz: int, c: Color) -> void:
	draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 4, Color(0, 0, 0, 0.8))
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)

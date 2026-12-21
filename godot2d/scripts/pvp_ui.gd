extends Control
## 门派争锋 on screen: the score and the clock, this hero's level and silver, the
## buttons for going home, the shop and the table, and those two overlays.

var ui                          # ui.gd
var co: Coop
var pv: Pvp
var bar: HBoxContainer
var _shop_key := ""
var _tab_key := ""

func setup(u) -> void:
	ui = u
	co = Coop.I
	pv = co.pv
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui._ov("pvshop", 520, true)
	ui._ov("pvtab", 560, true)
	bar = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	add_child(bar)
	for row in [["回城", func(): pv.start_recall()], ["商铺", func(): open_shop()], ["战绩", func(): open_tab()]]:
		var b: Button = ui._btn(str(row[0]), row[1], "gold")
		b.custom_minimum_size = Vector2(58, 34)
		b.add_theme_font_size_override("font_size", 14)
		bar.add_child(b)
	bar.hide()

func open_shop() -> void:
	A.sfx("ui")
	_shop_key = ""
	_build_shop()
	ui.show_ov("pvshop")

func open_tab() -> void:
	A.sfx("ui")
	_tab_key = ""
	_build_tab()
	ui.show_ov("pvtab")

func _box(id: String) -> VBoxContainer:
	var v: VBoxContainer = ui.OV[id].v
	for c in v.get_children():
		v.remove_child(c)
		c.queue_free()
	return v

func _build_shop() -> void:
	var k := "%d|%s|%s" % [int(G.S.silver), pv.bought, pv.at_shop()]
	if k == _shop_key:
		return
	_shop_key = k
	var v := _box("pvshop")
	v.add_child(ui._h1("商铺", 40))
	v.add_child(ui._lbl("银两 %d　·　%s" % [int(G.S.silver), "可以购买" if pv.at_shop() else "回到己方泉水（或倒下时）才能购买"], 14, Color("#ffe9b8")))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(g)
	for i in Pvp.ITEMS.size():
		var it: Dictionary = Pvp.ITEMS[i]
		var own: bool = it.id in pv.bought
		var b: Button = ui._btn("%s　%s\n%s" % [str(it.n), "已购" if own else "%d 两" % int(it.cost), str(it.tx)], func():
			if pv.buy(i):
				_build_shop(), "gold")
		b.custom_minimum_size = Vector2(230, 56)
		b.add_theme_font_size_override("font_size", 14)
		b.disabled = own or int(G.S.silver) < int(it.cost) or not pv.at_shop()
		g.add_child(b)
	ui._btns(v, [ui._btn("回到战场", func(): A.sfx("ui"); ui.hide_ov(), "big")])
	ui._layout_ov()

func table_into(v: VBoxContainer) -> void:
	var sc: Array = pv.score()
	v.add_child(ui._lbl("%s %d　:　%d %s" % [Pvp.TEAM[0], sc[0], sc[1], Pvp.TEAM[1]], 20, Color("#fff4dc")))
	var last := -1
	for r in pv.table():
		if int(r[5]) != last:
			last = int(r[5])
			v.add_child(ui._lbl("— %s —" % Pvp.TEAM[last], 14, Color("#bfe2ff") if last == 0 else Color("#ffd0c4")))
		var sec := str(r[1]) if str(r[1]) != "" else "未入门派"
		v.add_child(ui._lbl("%s　%s　%d级　击倒 %d · 倒下 %d" % [str(r[0]), sec, int(r[2]), int(r[3]), int(r[4])], 15,
			Color("#ffe27a") if r[6] else Color("#f6efe2")))

func _build_tab() -> void:
	var k := str(pv.table())
	if k == _tab_key:
		return
	_tab_key = k
	var v := _box("pvtab")
	v.add_child(ui._h1("战绩", 40))
	table_into(v)
	ui._btns(v, [ui._btn("回到战场", func(): A.sfx("ui"); ui.hide_ov(), "big"),
		ui._btn("离开门派争锋", func(): A.sfx("ui"); co.leave(), "alt")])
	ui._layout_ov()

func _unhandled_key_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k == null or not k.pressed or k.echo or not Coop.pvp or ui.state != "play":
		return
	match k.keycode:
		KEY_B:
			pv.start_recall()
		KEY_P:
			open_shop()
		KEY_TAB:
			open_tab()
		_:
			return
	get_viewport().set_input_as_handled()

func _process(_dt: float) -> void:
	var on: bool = Coop.pvp and ui.state != "title"
	bar.visible = on and ui.state == "play" and co.phase == "play"
	if on:
		bar.position = Vector2(12.0 + ui.safe.l, 150.0 + ui.safe.t)
		if ui.state == "pvshop":
			_build_shop()
		elif ui.state == "pvtab":
			_build_tab()
	if on or visible:
		queue_redraw()

func _draw() -> void:
	if not Coop.pvp or ui.state == "title" or co.W == null:
		return
	var f: Font = ui.FB
	var sz := get_viewport_rect().size
	var W2 = co.W
	var sc: Array = pv.score()
	var tt := int(pv.t)
	var mid := sz.x / 2.0
	# the score sits where the story keeps 正邪 and the hour
	var y: float = float(ui.topr.menu.position.y) + 24.0
	var sx: float = float(ui.topr.alg_x) - 66.0
	var head := "%s %d  :  %d %s" % [Pvp.TEAM[0], sc[0], sc[1], Pvp.TEAM[1]]
	draw_rect(Rect2(sx - 70, y - 18, 140, 42), Color(0.047, 0.035, 0.059, 0.7))
	_c(f, head, sx, y, 15, Color("#fff4dc"))
	_c(ui.FR, "%d:%02d　下一波 %d" % [tt / 60, tt % 60, maxi(0, int(ceil(pv.wave_t))) if co.host else 0] if co.host else "%d:%02d" % [tt / 60, tt % 60], sx, y + 17, 11, Color(1, 1, 1, 0.75))
	# this hero: side, level, silver
	var x: float = 12.0 + ui.safe.l
	var ly: float = 104.0 + ui.safe.t
	var lv := int(G.S.lv)
	_t(f, "%s · %d级　银两 %d" % [Pvp.TEAM[pv.team], lv, int(G.S.silver)], Vector2(x, ly), 13, Color("#bfe2ff") if pv.team == 0 else Color("#ffd0c4"))
	draw_rect(Rect2(x, ly + 6, 150, 5), Color(0, 0, 0, 0.6))
	if lv < Pvp.MAX_LV:
		draw_rect(Rect2(x + 1, ly + 7, 148 * clampf(float(G.S.xp) / float(Pvp.need(lv)), 0.0, 1.0), 3), Color("#ffe27a"))
	var by := ly + 26
	if co.ping_ms >= 0:
		_t(ui.FR, "房 %s · %d ms" % [co.room, co.ping_ms], Vector2(x, by), 10, Color(1, 1, 1, 0.5))
	var fy: float = 200.0 + ui.safe.t
	for ln in pv.feed:
		_t(f, str(ln[0]), Vector2(x, fy), 12, Color(1, 0.95, 0.8, clampf(float(ln[1]), 0.0, 1.0)))
		fy += 16
	var notes := []
	for k in pv.buffs:
		notes.append("%s %d" % ["虎胆" if k == "atk" else "回春", int(ceil(pv.buffs[k]))])
	if pv.cc.stun > 0.0:
		notes.append("受制")
	if pv.cc.slow > 0.0:
		notes.append("迟缓")
	if not notes.is_empty():
		_t(f, "　".join(notes), Vector2(x, fy + 4), 12, Color("#9affb0"))
	if W2.P.dead and co.phase == "play":
		_c(f, "你倒下了 · %d 息后在泉水重生" % maxi(0, int(ceil(pv.dead_t))), mid, sz.y * 0.32, 20, Color("#ffd0c0"))
	elif pv.recall >= 0.0:
		_c(f, "回城 %.1f" % pv.recall, mid, sz.y * 0.32, 18, Color("#bfe8ff"))
	if co.choosing_sect:
		_c(f, "%d 息内选定门派" % maxi(0, int(ceil(pv._pick_t))), mid, sz.y - 26.0, 13, Color("#ffe9b8"))
	# the names of the heroes the game plays
	var view := Rect2(Vector2.ZERO, sz)
	for id in pv.slots:
		var sl: Dictionary = pv.slots[id]
		var e = sl.get("e")
		if e == null or e.dead:
			continue
		var p: Vector2 = W2.to_screen(e.x, 2.7, e.z)
		if view.has_point(p):
			_c(f, "%s %d级" % [str(sl.name), int(sl.lv)], p.x, p.y, 12, Color("#bfe2ff") if int(sl.tm) == pv.team else Color("#ffb8a8"))

func _t(f: Font, s: String, p: Vector2, sz: int, c: Color) -> void:
	draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 4, Color(0, 0, 0, 0.8))
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)

func _c(f: Font, s: String, cx: float, y: float, sz: int, c: Color) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	_t(f, s, Vector2(cx - w / 2.0, y), sz, c)

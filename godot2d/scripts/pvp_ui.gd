extends Control
## 门派争锋 on screen: the score and the clock, this hero's level and silver, the
## buttons for going home, the shop and the table, and those two overlays.

var ui                          # ui.gd
var co: Coop
var pv: Pvp
var bar: HBoxContainer
var _shop_key := ""
var _tab_key := ""
var _shop_l: Label
var _view_b: Button
var gear: GearStrip            # what this hero has bought, under the buttons
var _call: Array = []           # what is called out large just now: [title, line, colour]
var _call_t := 0.0
var _call_d := 1.0

func setup(u) -> void:
	ui = u
	co = Coop.I
	pv = co.pv
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui._ov("pvshop", 740, true)
	ui._ov("pvtab", 660, true)
	bar = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	add_child(bar)
	for row in [["回城", func(): pv.start_recall()], ["商铺", func(): open_shop()], ["战绩", func(): open_tab()], ["视角", func(): next_view()]]:
		var b: Button = ui._btn(str(row[0]), row[1], "gold")
		b.custom_minimum_size = Vector2(58, 34)
		b.add_theme_font_size_override("font_size", 14)
		bar.add_child(b)
		if str(row[0]) == "视角":
			_view_b = b
	bar.hide()
	gear = GearStrip.new().setup(26.0, 6)
	gear.pressed.connect(open_shop)
	add_child(gear)

## how much of the field is seen: near, middle, far, and round again
func next_view() -> void:
	var i := (clampi(int(G.S.get("pvz", 1)), 0, 2) + 1) % 3
	G.S.pvz = i
	A.sfx("ui")
	co.W.toast("视角：%s" % Pvp.VIEW_N[i], 1.2)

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

## what the shop shows depends on: what is bought, whether this hero may buy, and which things the silver reaches
func _shop_state() -> String:
	var k := "%s|%s|" % [pv.bought, pv.at_shop()]
	for it in Pvp.ITEMS:
		k += "1" if int(G.S.silver) >= int(it.cost) else "0"
	return k

func _shop_line() -> String:
	return "银两 %d　·　%s" % [int(G.S.silver), "可以购买" if pv.at_shop() else "回到己方泉水（或倒下时）才能购买"]

## what is owned and what it adds up to; the shop tells the rest on its own buttons
func _gear_line(words: bool) -> String:
	var s: Array = pv.gear_sum()
	var parts: Array = s[0].map(func(r): return "%s +%d" % r) + (s[1] if words else [])
	return "已购 %d/%d　%s" % [pv.bought.size(), Pvp.ITEMS.size(), " · ".join(parts)]

func _gear_into(v: VBoxContainer, words := true) -> void:
	if pv.bought.is_empty():
		return
	if not words:                   # in the table the pictures are in the hero's own row
		var g := GearStrip.new().setup(34.0, mini(12, pv.bought.size()))
		g.show_items(pv.bought)
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(g)
	v.add_child(ui._lbl(_gear_line(words), 13, Color("#9affb0")))

func _build_shop() -> void:
	# built again only when a button would change: a press is not lost to the silver ticking up
	var k := _shop_state()
	if k == _shop_key:
		if _shop_l != null and is_instance_valid(_shop_l):
			_shop_l.text = _shop_line()
		return
	_shop_key = k
	var v := _box("pvshop")
	v.add_child(ui._h1("商铺", 36))
	_shop_l = ui._lbl(_shop_line(), 14, Color("#ffe9b8") if pv.at_shop() else Color("#ffb89a"))
	v.add_child(_shop_l)
	_gear_into(v, false)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(g)
	var rec: Array = Pvp.REC.get(co.sect, [])
	for i in Pvp.ITEMS.size():
		var it: Dictionary = Pvp.ITEMS[i]
		var own: bool = it.id in pv.bought
		var b: Button = ui._btn("%s%s　%s\n%s" % ["★ " if it.id in rec else "", str(it.n), "已购" if own else "%d 两" % int(it.cost), str(it.tx)], func():
			if pv.buy(i):
				_build_shop(), "gold")
		b.custom_minimum_size = Vector2(226, 54)
		b.add_theme_font_size_override("font_size", 14)
		b.disabled = own or int(G.S.silver) < int(it.cost) or not pv.at_shop()
		GearStrip.dress(b, str(it.id), 34, own)
		if own:
			b.modulate = Color(0.7, 0.95, 0.75)
		g.add_child(b)
	if not rec.is_empty():
		v.add_child(ui._lbl("★ 本门合用", 12, Color(1, 1, 1, 0.7)))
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
		var l: Label = ui._lbl("%s　%s　%d级　击倒 %d · 助攻 %d · 倒下 %d" % [str(r[0]), sec, int(r[2]), int(r[3]), int(r[7]), int(r[4])], 15,
			Color("#ffe27a") if r[6] else Color("#f6efe2"))
		if r[8].is_empty():
			v.add_child(l)
			continue
		# what the hero has bought, beside the line (under it where the screen is narrow)
		var row := HFlowContainer.new()
		row.alignment = FlowContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("h_separation", 10)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(l)
		var g := GearStrip.new().setup(22.0, mini(6, r[8].size()))
		g.show_items(r[8])
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(g)
		v.add_child(row)
	_gear_into(v)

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
		KEY_V:
			next_view()
		_:
			return
	get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	var on: bool = Coop.pvp and ui.state != "title"
	# what is called out, one line at a time
	if on and co.phase == "play":
		_call_t -= dt
		if _call_t <= 0.0:
			_call = []
			if not pv.calls.is_empty():
				_call = pv.calls.pop_front()
				_call_d = 2.6 if pv.calls.is_empty() else 1.5
				_call_t = _call_d
	else:
		_call = []
		_call_t = 0.0
	bar.visible = on and ui.state == "play" and co.phase == "play"
	if bar.visible and _view_b != null:
		_view_b.text = "视角·" + Pvp.VIEW_N[clampi(int(G.S.get("pvz", 1)), 0, 2)]
	gear.show_items(pv.bought if on else [])
	gear.visible = bar.visible and not pv.bought.is_empty()
	if on:
		gear.position = Vector2(12.0 + ui.safe.l, 192.0 + ui.safe.t)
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
	draw_rect(Rect2(sx - 74, y - 18, 148, 56), Color(0.047, 0.035, 0.059, 0.7))
	_c(f, head, sx, y, 15, Color("#fff4dc"))
	_c(ui.FR, "%d:%02d　下一波 %d" % [tt / 60, tt % 60, maxi(0, int(ceil(pv.wave_t))) if co.host else 0] if co.host else "%d:%02d" % [tt / 60, tt % 60], sx, y + 17, 11, Color(1, 1, 1, 0.75))
	# the towers and halls still standing: each side's hall on the outside, as on the ground
	for tm in 2:
		var order: Array = ["b", "i", "o"] if tm == 0 else ["o", "i", "b"]
		for i in 3:
			var s = pv.structs.get(str(tm) + str(order[i]))
			var up: bool = s != null and not s.dead
			var px: float = sx + (-62.0 + i * 15.0 if tm == 0 else 20.0 + i * 15.0)
			var big: bool = order[i] == "b"
			var r := Rect2(px + (0.0 if big else 2.0), y + 23.0 + (0.0 if big else 2.0), 12.0 if big else 8.0, 12.0 if big else 8.0)
			if up:
				draw_rect(r, D.col(Pvp.TCOL[tm]).lightened(0.15))
				draw_rect(Rect2(r.position, Vector2(r.size.x * (1.0 - clampf(float(s.hp) / maxf(1.0, float(s.mhp)), 0.0, 1.0)), r.size.y)), Color(0, 0, 0, 0.55))
			else:
				draw_rect(r, Color(1, 1, 1, 0.22), false, 1.0)
	var sub := ""
	if pv.t >= Pvp.FINAL_T:
		sub = "决战 · 楼殿易破 %d%%" % int(round(pv.final_k() * 100.0))
		if Pvp.END_T - pv.t < 120.0:
			sub += " · %d 息后鸣金" % int(Pvp.END_T - pv.t)
	elif pv.t >= Pvp.FINAL_T - 60.0:
		sub = "%d 息后决战" % int(ceil(Pvp.FINAL_T - pv.t))
	if sub != "":
		_c(f, sub, sx, y + 54.0, 11, Color("#ffa07a") if pv.t >= Pvp.FINAL_T else Color("#ffe9b8"))
	var li := pv.lord_in()
	if li == 0.0:
		_c(f, "守碑剑魄在北林", sx, y + (68.0 if sub != "" else 54.0), 11, Color("#d9cc99"))
	elif li > 0.0 and li <= 60.0:
		_c(f, "剑魄 %d 息后现身" % int(ceil(li)), sx, y + (68.0 if sub != "" else 54.0), 11, Color("#d9cc99"))
	# a bright ring under this hero, so it is found at a glance
	if not W2.P.dead and co.phase == "play" and ui.state == "play":
		var fp: Vector2 = W2.to_screen(W2.P.x, 0.0, W2.P.z)
		var fr: float = absf(W2.to_screen(W2.P.x + 0.95, 0.0, W2.P.z).x - fp.x) * (1.0 + 0.05 * sin(pv.t * 4.0))
		draw_set_transform(fp, 0.0, Vector2(1.0, 0.55))
		draw_arc(Vector2.ZERO, fr, 0.0, TAU, 40, Color(1.0, 0.93, 0.6, 0.75), 2.0, true)
		draw_set_transform(Vector2.ZERO)
	if not _call.is_empty() and _call_t > 0.0:
		var since := _call_d - _call_t
		var ca := clampf(minf(_call_t / 0.45, since / 0.12), 0.0, 1.0)
		var cs := int(round(34.0 * (1.0 + 0.4 * clampf(1.0 - since / 0.2, 0.0, 1.0))))
		var cc: Color = _call[2]
		_c(f, str(_call[0]), mid, sz.y * 0.2, cs, Color(cc.r, cc.g, cc.b, ca))
		_c(f, str(_call[1]), mid, sz.y * 0.2 + 26.0, 15, Color(1.0, 0.96, 0.86, ca))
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
	var fy: float = 200.0 + ui.safe.t + (gear.size.y + 10.0 if gear.visible else 0.0)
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
		fy += 18
	if ui.state == "play" and pv.at_shop() and pv.can_afford():
		_t(f, "银两够添一件装备 · 点「商铺」", Vector2(x, fy + 4), 12, Color("#ffe27a"))
	elif ui.state == "play" and not W2.P.dead and int(G.S.silver) >= 400 and pv.can_afford():
		_t(f, "银两 %d，回城可添装备" % int(G.S.silver), Vector2(x, fy + 4), 12, Color("#ffe27a"))
	if W2.P.dead and co.phase == "play":
		_c(f, "%s · %d 息后在泉水重生" % ["被 %s 击倒" % pv.fell_by if pv.fell_by != "" else "你倒下了", maxi(0, int(ceil(pv.dead_t)))], mid, sz.y * 0.32, 20, Color("#ffd0c0"))
		if pv.watching() != "":
			_c(f, "观战：%s" % pv.watching(), mid, sz.y * 0.32 + 24.0, 14, Color("#ffe9b8"))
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

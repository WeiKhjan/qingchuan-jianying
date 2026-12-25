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
var versus := false             # the room overlay is for 门派争锋

func setup(u) -> void:
	ui = u
	co = Coop.I
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui._ov("coop", 540, true)
	ui._ov("coopres", 520, true)
	ui._ov("coopm", 420, true)
	ui._ov("coopr", 900, false)
	_build_menu()
	co.changed.connect(_refresh)
	co.offered.connect(_build_reward)
	co.said.connect(func(t: String):
		msg = t
		if Coop.on:
			ui.toast(t, 3)
		_key = ""
		_refresh())

func open(vs := false) -> void:
	versus = vs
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
		var k := "%s|%s|%s|%s|%s|%s|%s|%s|%s" % [co.phase, co.room, co.host, co.map, co.peers.keys(), msg, versus, co.side, co.pv.n] + str(co.pv.diff)
		for id in co.peers:
			k += str(co.peers[id].get("name", "")) + str(co.peers[id].get("lv", 1)) + str(co.peers[id].get("side", -1))
		if k != _key:
			_key = k
			_build_room()
	if co.phase == "over" and Coop.on:
		var rk := "%s|%s|%s|%s|%s" % [co.won, co.wave, co.host, co.count(), Coop.pvp]
		if rk != _res_key or ui.state != "coopres":
			_res_key = rk
			_build_result()
			if ui.state in ["play", "coopm", "pvshop", "pvtab", "coopr"]:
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
	v.add_child(ui._h1("门派争锋" if versus else "同道共战", 56))
	if co.phase == "off":
		v.add_child(ui._lbl("两方各一到三人，沿一条大路对垒：弟子成波出阵，箭楼拒敌，先攻破对面大殿的一方获胜。\n入场选定门派，只用本门武学，随修为精进逐招领悟。人不够时由江湖客补位。不存档。" if versus else "两到四位同道，一同抵挡十二波来敌，三波一位强敌。人越多，敌人越多越强。\n这里不得经验、不掉东西，也不存档：打完回到自己的江湖，一切如旧。", 14, Color(1, 1, 1, 0.85)))
		name_e = _line("你的名号", _saved_name(), 12)
		var nr := CenterContainer.new()
		nr.add_child(name_e)
		v.add_child(nr)
		var b1: Button = ui._btn("开一个房间", func():
			A.sfx("ui")
			msg = ""
			co.create(_keep_name(), versus), "big")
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
			v.add_child(ui._lbl("把房号告诉同道，让他们在「%s」里输入加入。最多%s人。" % ["门派争锋" if co.vs else "同道共战", "六" if co.vs else "四"], 13, Color(1, 1, 1, 0.8)))
			var sd := func(s: int) -> String: return (" · " + (["任意一方"] + Pvp.TEAM)[s + 1]) if co.vs else ""
			var names := [co.my_name + ("（房主）" if co.host else "") + " · 你" + sd.call(co.side)]
			for id in co.peers:
				var p: Dictionary = co.peers[id]
				names.append(str(p["name"]) + ("（房主）" if id == co.host_id else "") + (sd.call(int(p.get("side", -1))) if co.vs else " · %d级" % int(p.get("lv", 1))))
			v.add_child(ui._lbl("\n".join(names), 17, Color("#ffe9b8")))
			if co.vs:
				var bsd: Button = ui._btn("我要站：" + (["任意一方"] + Pvp.TEAM)[co.side + 1], func():
					A.sfx("ui")
					co.side = (co.side + 2) % 3 - 1
					co._send_me(-1)
					_key = ""
					_refresh(), "gold")
				bsd.custom_minimum_size = Vector2(200, 42)
				var row := [bsd]
				if co.host:
					var bn: Button = ui._btn("人数：%d 对 %d" % [co.pv.n, co.pv.n], func():
						A.sfx("ui")
						co.pv.n = co.pv.n % 3 + 1
						_key = ""
						_refresh(), "gold")
					bn.custom_minimum_size = Vector2(160, 42)
					row.append(bn)
					# how strong the heroes played by the game are
					var bd: Button = ui._btn("电脑：%s" % str(Pvp.DIFF[co.pv.diff].n), func():
						A.sfx("ui")
						co.pv.diff = (co.pv.diff + 1) % Pvp.DIFF.size()
						_key = ""
						_refresh(), "gold")
					bd.custom_minimum_size = Vector2(160, 42)
					row.append(bd)
					row.append(ui._btn("开战", func():
						A.sfx("ui")
						co.start(), "big"))
				else:
					v.add_child(ui._lbl("等房主开战…", 15, Color(1, 1, 1, 0.85)))
				ui._btns(v, row)
			elif co.host:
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
	co.join(code_e.text if code_e else "", _keep_name(), versus)

func _build_result() -> void:
	var v := _box("coopres")
	v.add_child(ui._h1("大获全胜" if co.won else "力战不敌", 60))
	if co.why != "":
		v.add_child(ui._lbl(co.why, 16))
	var t := int(co.run_t)
	if Coop.pvp:
		v.add_child(ui._lbl("用时 %d:%02d" % [t / 60, t % 60], 14, Color("#ffe9b8")))
		var best: Array = co.pv.best()
		if not best.is_empty():
			v.add_child(ui._lbl("本场最佳　%s（%s）　击倒 %d · 助攻 %d · 倒下 %d" % [str(best[0]), str(best[1]) if str(best[1]) != "" else "未入门派", int(best[3]), int(best[7]), int(best[4])], 16, Color("#ffe27a")))
		ui.pvp_ui.table_into(v)
		var sx: Dictionary = co.pv.stat
		v.add_child(ui._lbl("你这一局　伤敌 %d · 击倒弟子 %d · 破楼 %d · 得银 %d 两" % [int(sx.dmg), int(sx.cs), int(sx.tw), int(sx.gold)], 14, Color("#fff4dc")))
	else:
		v.add_child(ui._lbl("撑到第 %d 波 · 用时 %d:%02d · 同道 %d 人" % [co.wave, t / 60, t % 60, co.count()], 15, Color("#ffe9b8")))
	var bs := []
	if co.host and co.connected():
		bs.append(ui._btn("再战一场", func(): A.sfx("ui"); co.again(), "big"))
	elif co.connected():
		v.add_child(ui._lbl("等房主再开一局…", 14, Color(1, 1, 1, 0.8)))
	bs.append(ui._btn("离开", func(): A.sfx("ui"); co.leave(), "alt"))
	ui._btns(v, bs)
	ui._layout_ov()

# ---------------------------------------------------------------- choices: a sect, then rewards
## The sect at the start of a fight, and a reward after each wave, as picture cards.
func _build_reward() -> void:
	var v := _box("coopr")
	var vp := get_viewport_rect().size
	if Coop.on and co.choosing_sect:
		v.add_child(ui._h1("选择门派", 34))
		v.add_child(_mid(ui._lbl("只用本门武学，三级、五级各悟一招" if Coop.pvp else "带着该门派的入门武学上阵", 14, Color("#ffe9b8"))))
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		v.add_child(row)
		# The chosen sect's disciple, alive, beside the cards: tap a card to look, tap it again (or 入门) to join.
		var side := VBoxContainer.new()
		side.add_theme_constant_override("separation", 4)
		row.add_child(side)
		var sh := clampf(vp.y - 170.0, 140.0, 300.0)
		var stage := SectStage.new(Vector2(sh * 0.68, sh))
		side.add_child(stage)
		var nm := _mid(ui._lbl("", 18, Color("f3cf7a")))
		side.add_child(nm)
		var cols := maxi(4, ceili(Coop.sects().size() / 3.0))       # three rows, however many sects there are
		var gw := minf(vp.x - sh * 0.68 - 50.0, 140.0 * cols)
		var bw := minf(124.0, (gw - 8.0 * (cols - 1)) / cols)
		var bh := minf(bw * 0.9, (sh + 30.0) / 3.0 - 8.0)
		var g := GridContainer.new()
		g.columns = cols
		g.add_theme_constant_override("h_separation", 8)
		g.add_theme_constant_override("v_separation", 8)
		g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(g)
		var picked := [""]
		var look_at := func(sec: String):
			if picked[0] == sec:
				return
			picked[0] = sec
			var sc: Color = _sect_col(sec)
			stage.show_sect(sec, sc)
			nm.text = sec
			nm.add_theme_color_override("font_color", RewardCard.deep(sc) if RewardCard.paper else sc)     # a pale sect colour would vanish on paper
		var go: Button = ui._btn("入此门派", func():
			A.sfx("ui")
			co.pick_sect(picked[0]))
		side.add_child(go)
		var last := str(G.S.get("pvsect", "")) if Coop.pvp else ""
		for sec in Coop.sects():
			var art := str(Pvp.KIT[sec][0]) if Coop.pvp else str(D.SECT_ART[sec][0])
			var b := _card({"kind": "sect", "icon_id": art, "title": ("★ " if sec == last else "") + sec, "tag": (str(Pvp.ROLE[sec]) + " · " if Coop.pvp else "") + str(D.SK[art].n), "col": _sect_col(sec)}, Vector2(bw, bh))
			# Mouse and keys look by pointing; a finger looks with its first tap.
			b.focus_entered.connect(func():
				if not ui.coarse:
					look_at.call(sec))
			b.mouse_entered.connect(func():
				if not ui.coarse:
					look_at.call(sec))
			b.pressed.connect(func():
				A.sfx("ui")
				if picked[0] == sec:
					co.pick_sect(sec)
				else:
					look_at.call(sec))
			g.add_child(b)
		look_at.call(last if Coop.sects().has(last) else str(Coop.sects()[0]))
		v.add_child(_mid(ui._lbl(("二十息内未选，沿用上次的「%s」。" % last if Pvp.KIT.has(last) else "二十息内未选，先入武当。") if Coop.pvp else "第一波开始前未选，自动加入武当。", 12, Color(1, 1, 1, 0.7))))
	elif Coop.on and not co.offer.is_empty():
		v.add_child(ui._h1("第 %d 波 · 击退" % co.wave, 34))
		v.add_child(_mid(ui._lbl("修为升至 %d 级 · 择一奖赏" % int(G.S.lv), 14, Color("#ffe9b8"))))
		var n := co.offer.size()
		var cw := minf(170.0, (vp.x - 60.0 - 12.0 * (n - 1)) / maxf(1.0, n))
		var ch := minf(cw * 1.3, vp.y * 0.58)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		v.add_child(row)
		for i in n:
			var b := _card(_offer_card(co.offer[i], i), Vector2(cw, ch))
			b.pressed.connect(func():
				A.sfx("ui")
				co.pick(i))
			row.add_child(b)
		v.add_child(_mid(ui._lbl("下一波开始前未选，自动取第一项。", 12, Color(1, 1, 1, 0.7))))
	else:
		if ui.state == "coopr":
			ui.hide_ov()
		return
	if ui.state in ["play", "coopr", "coopm"]:
		ui.show_ov("coopr")
	ui._layout_ov()

func _mid(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func _card(o: Dictionary, sz: Vector2) -> RewardCard:
	var b := RewardCard.new().setup(o)
	b.custom_minimum_size = sz
	b.add_theme_font_override("font", ui.FB)
	return b

func _sect_col(sec: String) -> Color:
	var W2 = co.W
	if W2 and W2.AO.has(sec):
		return Color.hex((int(W2.AO[sec][2]) << 8) | 0xff)
	return Color("f3cf7a")

func _offer_card(o: Dictionary, i: int) -> Dictionary:
	var id := str(o.id)
	var d: Array = Coop.describe(o)
	var c := {"title": str(d[0]), "key_hint": "" if ui.coarse else str(i + 1)}
	var col: Color = _sect_col(str(D.SECT.get(id, ""))) if D.SECT.has(id) else Color("f3cf7a")
	match str(o.kind):
		"gear":
			var it: Dictionary = D.EQ[id]
			var r := clampi(int(it.get("r", Coop.gear_tier(it))), 1, 4)
			c.merge({"kind": "gear", "icon_id": G.U.item_icon(it), "col": Color(D.RARC[r]), "stars": r, "tag": G.stat_txt(it)})
		"art":
			c.merge({"kind": "art", "icon_id": id, "col": col, "tag": G.sk_cat(id)})
		_:
			var lv := G.slv(id)
			var to := mini(10, lv + 2)
			c.merge({"kind": "up", "icon_id": id if RewardCard.Icons.CELLS.has(id) else RewardCard.Icons.weapon(id) if D.WC.has(id) else "attack", "col": col, "lv_from": lv, "lv_to": to,
				"tag": "第%s重 → 第%s重" % [D.CN[lv], D.CN[to]]})
	return c

func _unhandled_key_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k == null or not k.pressed or k.echo or ui.state != "coopr" or co.choosing_sect:
		return
	var i := int(k.keycode) - KEY_1
	if i >= 0 and i < co.offer.size():
		get_viewport().set_input_as_handled()
		A.sfx("ui")
		co.pick(i)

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
	if not Coop.on or ui.state == "title" or Coop.pvp:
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

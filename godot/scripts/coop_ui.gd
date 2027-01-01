extends Control
## 同道共战 on screen: the room (open one or join by its code, who is in, the host's
## start), each friend's health during the fight, and how the fight ended.

const NAME_FILE := "user://coop_name.txt"

var ui                      # ui.gd
var co: Coop
var lobby: ColorRect
var result: ColorRect
var reward: ColorRect           # the choice of a reward between waves
var party: PanelContainer
var down_l: Label
var _box: VBoxContainer
var _res_box: VBoxContainer
var _party_v: VBoxContainer
var _head_l: Label
var _rows := {}             # player id -> [name label, bar]
var _code_in: LineEdit
var _name_in: LineEdit
var _msg_l: Label
var _msg := ""
var _shown := ""
var _res_key := ""
var versus := false             # the lobby is for 门派争锋
var shop: ColorRect             # 门派争锋: the shop, and the table of the fight
var tab: ColorRect
var feed_l: Label
var _shop_key := ""
var score_p: PanelContainer     # 门派争锋: the score, the towers and the clock, top centre
var score_l: RichTextLabel
var score_sub: Label
var call_l: Label               # and what is called out large: first blood, a run, a tower, 决战
var call_sub: Label
var _call_t := 0.0
var _call_d := 1.0
var _shop_l: Label
var view_b: Button
var gear: GearStrip             # 门派争锋: what this hero has bought, under the party's buttons

func setup(u, c: Coop) -> void:
	ui = u
	co = c
	name = "CoopUI"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	party = PanelContainer.new()
	party.add_theme_stylebox_override("panel", ui.box_style(Color(0.04, 0.05, 0.06, 0.62), Color(0.55, 0.75, 0.8, 0.6), 1, 10, 8))
	party.position = Vector2(14, 150)
	party.visible = false
	add_child(party)
	_party_v = VBoxContainer.new()
	_party_v.add_theme_constant_override("separation", 6)
	party.add_child(_party_v)
	down_l = ui.label("", 30, Color(1.0, 0.72, 0.6))
	down_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	down_l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	down_l.position.y = 170
	down_l.visible = false
	add_child(down_l)
	lobby = _screen(0.95)
	result = _screen(0.72)
	reward = _screen(0.5)
	shop = _screen(0.6)
	tab = _screen(0.6)
	feed_l = ui.label("", 20, Color(1.0, 0.95, 0.8))
	feed_l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	feed_l.position = Vector2(14, 430)
	feed_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(feed_l)
	score_p = PanelContainer.new()
	score_p.add_theme_stylebox_override("panel", ui.box_style(Color(0.04, 0.05, 0.06, 0.66), Color(0.78, 0.65, 0.41, 0.7), 1, 6, 10))
	score_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_p.visible = false
	add_child(score_p)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 0)
	sv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_p.add_child(sv)
	score_l = ui.rich("", 26)
	score_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	score_l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sv.add_child(score_l)
	score_sub = ui.label("", 18, Color(1.0, 0.95, 0.8))
	score_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_sub.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sv.add_child(score_sub)
	call_l = ui.label("", 54, ui.GOLD)
	call_sub = ui.label("", 24, Color(1.0, 0.96, 0.86))
	for l in [call_l, call_sub]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.add_theme_constant_override("outline_size", 8)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
		l.modulate.a = 0.0
		add_child(l)
	co.offered.connect(_build_reward)
	co.changed.connect(refresh)
	co.said.connect(func(t):
		_msg = t
		if lobby.visible and _msg_l and is_instance_valid(_msg_l):
			_msg_l.text = t
		else:
			ui.toast(t))
	var f := FileAccess.open(NAME_FILE, FileAccess.READ)
	if f:
		co.my_name = f.get_as_text().strip_edges().left(12)

func _screen(alpha: float) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(0.03, 0.02, 0.03, alpha)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.visible = false
	add_child(c)
	return c

## Anything here that should keep the hero still and the pointer free.
func blocks() -> bool:
	return lobby.visible or result.visible or reward.visible or shop.visible or tab.visible

## From the title screen.
func open(vs := false) -> void:
	versus = vs
	_shown = ""
	_msg = ""
	lobby.visible = true
	refresh()

func refresh() -> void:
	var key := "%s|%d|%d|%s|%s" % [co.phase, co.my_id, co.host_id, str(co.peers.keys()), co.map]
	for id in co.peers:
		key += "|" + str(co.peers[id].get("lv", 1)) + "," + str(co.peers[id].get("side", -1))
	key += "|%d|%d|%d" % [co.side, co.pv.n, co.pv.diff]
	if co.phase in ["play", "over"]:
		lobby.visible = false
	if not Coop.pvp:
		shop.visible = false
		tab.visible = false
	if lobby.visible and key != _shown:
		_shown = key
		_build_lobby()
	if co.phase == "over" and Coop.on:
		var rk := "%s|%s|%s|%d" % [co.host, co.connected(), co.why, co.wave]
		if rk != _res_key or not result.visible:
			_res_key = rk
			_build_result()
	else:
		result.visible = false
	_build_party()

# ---------------------------------------------------------------- the room
func _build_lobby() -> void:
	for c in lobby.get_children():
		c.queue_free()
	_box = ui.centre_box(lobby, 14)
	var big := Vector2(360, 68)
	var t: Label = ui.label("门派争锋" if versus else "同道共战", 64, ui.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(t)
	if co.phase in ["off", "connecting"]:
		var s: Label = ui.label("两派对垒：一条兵线，各有箭楼与大殿。选定门派，升级学招，攻破对面大殿者胜。" if versus else "两到四位好友，各带自己的侠客，同守十二波强敌。", 24, ui.DIM)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_box.add_child(s)
		var s2: Label = ui.label("一对一、二对二、三对三，空位由电脑补上。不计入存档。" if versus else "同道共战不计入存档。", 22, ui.DIM)
		s2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_box.add_child(s2)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		row.add_child(ui.label("名号", 26))
		_name_in = _field(co.my_name, "侠客", 12, 240)
		row.add_child(_name_in)
		_box.add_child(row)
		var mk: Button = ui.button("开一个房间", func(): co.create(_name_now(), versus), 30, big)
		mk.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_box.add_child(mk)
		var row2 := HBoxContainer.new()
		row2.alignment = BoxContainer.ALIGNMENT_CENTER
		row2.add_theme_constant_override("separation", 10)
		_code_in = _field(Coop.last_room(), "房号", 4, 150)
		_code_in.text_changed.connect(func(tx: String):
			var up := tx.to_upper()
			if up != tx:
				var cp := _code_in.caret_column
				_code_in.text = up
				_code_in.caret_column = cp)
		_code_in.text_submitted.connect(func(_tx): co.join(_code_in.text, _name_now(), versus))
		row2.add_child(_code_in)
		row2.add_child(ui.button("加入", func(): co.join(_code_in.text, _name_now(), versus), 30, Vector2(150, 68)))
		_box.add_child(row2)
		_msg_l = ui.label("正在连接…" if co.phase == "connecting" else _msg, 24, Color(1.0, 0.8, 0.55))
		_msg_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_box.add_child(_msg_l)
		var back: Button = ui.button("返回", func(): lobby.visible = false, 26, big)
		back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_box.add_child(back)
		mk.grab_focus.call_deferred()
		return
	# in a room
	var code: Label = ui.label(Lang.t("房号  %s") % co.room, 56, Color(0.75, 0.95, 1.0))
	code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	code.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED if not Lang.en else Node.AUTO_TRANSLATE_MODE_INHERIT
	_box.add_child(code)
	var tip: Label = ui.label("把房号告诉好友：好友在「门派争锋」里输入房号就能进来。" if versus else "把房号告诉好友：好友在「同道共战」里输入房号就能进来。", 22, ui.DIM)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(tip)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	_box.add_child(list)
	var ids: Array = co.peers.keys()
	ids.append(co.my_id)
	ids.sort()
	for id in ids:
		var nm: String = co.my_name if id == co.my_id else str(co.peers[id]["name"])
		if nm == "":
			nm = Lang.t("侠客%d") % (id + 1)
		var lv: int = int(Game.state.get("lv", 1)) if id == co.my_id else int(co.peers[id].get("lv", 1))
		var line := Lang.t("%s　修为 %d") % [nm, lv]
		if id == co.host_id:
			line += Lang.t("　· 房主")
		if id == co.my_id:
			line += Lang.t("（你）")
		if versus:
			var sd: int = co.side if id == co.my_id else int(co.peers[id].get("side", -1))
			line += "　" + Lang.t(Pvp.TEAM[sd] if sd >= 0 else "随意")
		var l: Label = ui.label(line, 28, ui.GOLD if id == co.my_id else ui.TEXT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		list.add_child(l)
	var first: Button
	if versus:
		var sb: Button = ui.button(Lang.t("我要站：%s") % Lang.t(Pvp.TEAM[co.side] if co.side >= 0 else "随意"), func():
			co.side = (co.side + 2) % 3 - 1
			co._send_me(-1)
			_shown = ""
			refresh(), 28, big)
		sb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		sb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_box.add_child(sb)
	if co.host and versus:
		var hr := HBoxContainer.new()
		hr.alignment = BoxContainer.ALIGNMENT_CENTER
		hr.add_theme_constant_override("separation", 10)
		_box.add_child(hr)
		var nb: Button = ui.button(Lang.t("人数：%d 对 %d") % [co.pv.n, co.pv.n], func():
			co.pv.n = co.pv.n % 3 + 1
			_shown = ""
			refresh(), 26, Vector2(250, 64))
		nb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		hr.add_child(nb)
		# how strong the heroes played by the game are
		var db: Button = ui.button(Lang.t("电脑：%s") % Lang.t(str(Pvp.DIFF[co.pv.diff]["n"])), func():
			co.pv.diff = (co.pv.diff + 1) % Pvp.DIFF.size()
			_shown = ""
			refresh(), 26, Vector2(250, 64))
		db.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		hr.add_child(db)
		first = ui.button("开战（空位由电脑补上）", co.start, 32, big)
		first.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_box.add_child(first)
	elif co.host:
		var mp: Button = ui.button(Lang.t("战场：%s") % Lang.t(str(Coop.MAP_NAMES[co.map])), func():
			co.map = Coop.MAPS[(Coop.MAPS.find(co.map) + 1) % Coop.MAPS.size()]
			_shown = ""
			refresh(), 28, big)
		mp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_box.add_child(mp)
		first = ui.button("开战" if co.count() > 1 else "独自开战（可先试手）", co.start, 32, big)
		first.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_box.add_child(first)
	else:
		var w: Label = ui.label("等房主开战…", 26, ui.DIM)
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_box.add_child(w)
	_msg_l = ui.label(_msg, 22, Color(1.0, 0.8, 0.55))
	_msg_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(_msg_l)
	var out: Button = ui.button("离开房间", func():
		co.close()
		_msg = "", 26, big)
	out.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_box.add_child(out)
	(first if first else out).grab_focus.call_deferred()

func _field(text: String, hint: String, n: int, w: float) -> LineEdit:
	var e := LineEdit.new()
	e.text = text
	e.placeholder_text = hint
	e.max_length = n
	e.custom_minimum_size = Vector2(w, 60)
	e.add_theme_font_size_override("font_size", 28)
	e.add_theme_stylebox_override("normal", ui.box_style(Color(0.06, 0.08, 0.09, 0.95), Color("c7a669d9"), 2, 10, 6))
	e.add_theme_stylebox_override("focus", ui.box_style(Color(0.08, 0.12, 0.13, 0.95), ui.GOLD, 2, 10, 6))
	e.add_theme_color_override("font_color", ui.TEXT)
	e.virtual_keyboard_enabled = true
	WebText.hook(e, Lang.t(hint))
	return e

func _name_now() -> String:
	var nm := _name_in.text.strip_edges().left(12) if _name_in else co.my_name
	co.my_name = nm
	var f := FileAccess.open(NAME_FILE, FileAccess.WRITE)
	if f:
		f.store_string(nm)
	return nm

# ---------------------------------------------------------------- during the fight
func _build_party() -> void:
	party.visible = Coop.on
	if not Coop.on:
		_rows.clear()
		return
	var ids: Array = co.peers.keys()
	ids.append(co.my_id)
	ids.sort()
	if Coop.pvp:
		ids = ids.filter(func(id): return co.pv.team_of(id) == co.pv.team)
	if ids == _rows.keys() and _head_l:
		return
	for c in _party_v.get_children():
		c.queue_free()
	_rows.clear()
	_head_l = ui.label("", 22, ui.GOLD)
	_head_l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_party_v.add_child(_head_l)
	for id in ids:
		var nm: String = co.my_name if id == co.my_id else str(co.peers[id]["name"])
		if nm == "":
			nm = Lang.t("侠客%d") % (id + 1)
		var l: Label = ui.label(nm, 20, ui.GOLD if id == co.my_id else Color(0.72, 0.95, 1.0))
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_party_v.add_child(l)
		var b: ProgressBar = ui.bar(Color(0.36, 0.86, 0.5), 10)
		b.custom_minimum_size = Vector2(170, 10)
		_party_v.add_child(b)
		_rows[id] = [l, b]
	if Coop.pvp:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		for r in [["回城", func(): co.pv.start_recall()], ["商铺", open_shop], ["战绩", open_tab]]:
			var pb: Button = ui.button(str(r[0]), r[1], 20, Vector2(74, 44))
			pb.focus_mode = Control.FOCUS_NONE
			hb.add_child(pb)
		_party_v.add_child(hb)
	var out: Button = ui.button("离开", func(): co.leave(), 20, Vector2(110, 44))
	out.focus_mode = Control.FOCUS_NONE
	if Coop.pvp:
		# the view: from on high, or following the hero as in 同道共战
		var ob := HBoxContainer.new()
		ob.add_theme_constant_override("separation", 6)
		view_b = ui.button(_view_name(), swap_view, 20, Vector2(124, 44))
		view_b.focus_mode = Control.FOCUS_NONE
		ob.add_child(view_b)
		out.custom_minimum_size = Vector2(104, 44)
		ob.add_child(out)
		_party_v.add_child(ob)
		gear = GearStrip.new().setup(34.0, 6)
		gear.pressed.connect(open_shop)
		_party_v.add_child(gear)
	else:
		_party_v.add_child(out)

func _view_name() -> String:
	return "视角：跟随" if Game.state.get("pvfree", false) else "视角：俯视"

## 门派争锋: the other of the two views
func swap_view() -> void:
	ui.main.rig.swap_view()
	Sfx.play("ui")
	if view_b != null and is_instance_valid(view_b):
		view_b.text = _view_name()
	Game.say("跟随视角：镜头跟着侠客，可转动" if Game.state.get("pvfree", false) else "俯视视角：从高处看整条路，滚轮或双指调远近")

func _process(dt: float) -> void:
	var in_match: bool = co != null and Coop.on and Coop.pvp
	score_p.visible = in_match and co.phase == "play" and not blocks()
	if not in_match:
		call_l.modulate.a = 0.0
		call_sub.modulate.a = 0.0
	if not Coop.on or co == null:
		down_l.visible = false
		return
	var W = Game.world
	feed_l.visible = Coop.pvp
	if Coop.pvp:
		_pvp_tick(dt)
		return
	if _head_l:
		var left: int = W.alive() + W.coming.size() if W else 0
		var h := Lang.t("第 %d / %d 波") % [co.wave, Coop.WAVES]
		if co.live:
			h += Lang.t(" · 余敌 %d") % left
		h += "\n" + Lang.t("房号 %s") % co.room
		if co.ping_ms >= 0:
			h += Lang.t(" · 延迟 %dms") % co.ping_ms
		_head_l.text = h
	for id in _rows:
		var b: ProgressBar = _rows[id][1]
		var l: Label = _rows[id][0]
		var f := 0.0
		var gone := false
		if id == co.my_id:
			f = float(Game.state["hp"]) / maxf(1.0, float(Game.state["mhp"]))
			gone = W != null and W.hero.dead
		else:
			var g := co.ghost(id)
			if g:
				f = float(g.hp) / maxf(1.0, float(g.max_hp))
				gone = g.dead
		b.value = clampf(f, 0.0, 1.0) * b.max_value
		l.modulate = Color(0.55, 0.55, 0.55) if gone else Color.WHITE
	var dead: bool = W != null and W.hero != null and W.hero.dead and co.phase == "play"
	down_l.visible = dead
	if dead:
		down_l.text = Lang.t("你倒下了 · 同道撑过这一波，你便起身")

# ---------------------------------------------------------------- 门派争锋 on screen
func _pips(tm: int) -> String:
	var r := ""
	for sid in (["b", "i", "o"] if tm == 0 else ["o", "i", "b"]):
		var e: Enemy = co.pv.structs.get(str(tm) + sid)
		var up: bool = e != null and is_instance_valid(e) and not e.dead
		r += ("◆" if sid == "b" else "■") if up else "·"
	return r

func _pvp_tick(dt: float) -> void:
	var W = Game.world
	var pv: Pvp = co.pv
	var st := Game.state
	var vp := get_viewport_rect().size
	# the score, the towers still standing and the clock
	var sc: Array = pv.score()
	var tt := int(pv.t)
	var c0: String = Pvp.TCOL[0].lightened(0.3).to_html(false)
	var c1: String = Pvp.TCOL[1].lightened(0.3).to_html(false)
	score_l.text = "[center][color=#%s]%s %s  [b]%d[/b][/color]  [color=#f4e6c0]%d:%02d[/color]  [color=#%s][b]%d[/b]  %s %s[/color][/center]" % [
		c0, Lang.t(Pvp.TEAM[0]), _pips(0), sc[0], tt / 60, tt % 60, c1, sc[1], _pips(1), Lang.t(Pvp.TEAM[1])]
	var sub := ""
	if pv.t >= Pvp.FINAL_T:
		sub = Lang.t("决战 · 楼殿易破 %d%%") % int(round(pv.final_k() * 100.0))
		if Pvp.END_T - pv.t < 120.0:
			sub += Lang.t(" · %d 息后鸣金") % int(Pvp.END_T - pv.t)
	elif pv.t >= Pvp.FINAL_T - 60.0:
		sub = Lang.t("%d 息后决战") % int(ceil(Pvp.FINAL_T - pv.t))
	var li := pv.lord_in()
	if li == 0.0:
		sub += ("　" if sub != "" else "") + Lang.t("守碑剑魄在北林")
	elif li > 0.0 and li <= 60.0:
		sub += ("　" if sub != "" else "") + Lang.t("剑魄 %d 息后现身") % int(ceil(li))
	score_sub.text = sub
	score_sub.visible = sub != ""
	score_sub.add_theme_color_override("font_color", Color(1.0, 0.62, 0.45) if pv.t >= Pvp.FINAL_T else Color(1.0, 0.95, 0.8))
	score_p.reset_size()
	score_p.position = Vector2((vp.x - score_p.size.x) * 0.5, 6.0)
	# what is called out, one line at a time
	_call_t -= dt
	if _call_t <= 0.0 and not pv.calls.is_empty():
		var c: Array = pv.calls.pop_front()
		call_l.text = Lang.t(str(c[0]))
		call_sub.text = Lang.t(str(c[1]))
		call_l.add_theme_color_override("font_color", c[2])
		_call_d = 2.6 if pv.calls.is_empty() else 1.5
		_call_t = _call_d
	var since := _call_d - _call_t
	var ca := clampf(minf(_call_t / 0.45, since / 0.12), 0.0, 1.0) if _call_t > 0.0 else 0.0
	var top := score_p.position.y + score_p.size.y + 14.0
	call_l.size = Vector2(vp.x, 0)
	call_l.position = Vector2(0, top)
	call_l.pivot_offset = Vector2(vp.x * 0.5, 36)
	call_l.scale = Vector2.ONE * (1.0 + 0.4 * clampf(1.0 - since / 0.2, 0.0, 1.0))
	call_l.modulate.a = ca
	call_sub.size = Vector2(vp.x, 0)
	call_sub.position = Vector2(0, top + 70.0)
	call_sub.modulate.a = ca
	down_l.position.y = top + 112.0
	if gear != null and is_instance_valid(gear) and gear.show_items(pv.bought):
		party.reset_size()
	if _head_l:
		var lv := int(st["lv"])
		var h := "%s · %s %d" % [Lang.t(Pvp.TEAM[pv.team]), Lang.t("修为"), lv]
		if lv < Pvp.MAX_LV:
			h += "（%d/%d）" % [int(st["xp"]), Pvp.need(lv)]
		h += "\n%s %d" % [Lang.t("银两"), int(st["silver"])]
		h += "\n" + Lang.t("房号 %s") % co.room
		if co.ping_ms >= 0:
			h += Lang.t(" · 延迟 %dms") % co.ping_ms
		_head_l.text = h
	for id in _rows:
		var b: ProgressBar = _rows[id][1]
		var l: Label = _rows[id][0]
		var f := 0.0
		var gone := false
		if id == co.my_id:
			f = float(st["hp"]) / maxf(1.0, float(st["mhp"]))
			gone = W != null and W.hero.dead
		else:
			var g := co.ghost(id)
			if g:
				f = float(g.hp) / maxf(1.0, float(g.max_hp))
				gone = g.dead
		b.value = clampf(f, 0.0, 1.0) * b.max_value
		l.modulate = Color(0.55, 0.55, 0.55) if gone else Color.WHITE
	var lines := []
	for ln in pv.feed:
		lines.append(str(ln[0]))
	var notes := []
	for k in pv.buffs:
		notes.append("%s %d" % ["虎胆" if k == "atk" else "回春", int(ceil(pv.buffs[k]))])
	if float(pv.cc["stun"]) > 0.0:
		notes.append("受制")
	if float(pv.cc["slow"]) > 0.0:
		notes.append("迟缓")
	if W and W.hero and pv.in_bush(W.hero.global_position) >= 0:
		notes.append("隐于草丛")
	var dead: bool = W != null and W.hero != null and W.hero.dead and co.phase == "play"
	if pv.at_shop() and not shop.visible and pv.can_afford():
		notes.append("银两够添一件装备 · %s" % ("点「商铺」" if ui.touch.visible else "按 N 进商铺"))
	elif not dead and int(st["silver"]) >= 400 and pv.can_afford():
		notes.append("银两 %d，回城可添装备" % int(st["silver"]))
	if not notes.is_empty():
		lines.append("　".join(notes))
	feed_l.text = Lang.t("\n".join(lines))
	feed_l.position.y = party.position.y + party.size.y + 10.0
	down_l.visible = (dead or pv.recall >= 0.0 or co.choosing_sect) and co.phase == "play"
	if dead:
		down_l.text = "%s · %d 息后在泉水重生" % ["被 %s 击倒" % pv.fell_by if pv.fell_by != "" else "你倒下了", maxi(0, int(ceil(pv.dead_t)))]
		if pv.watching() != "":
			down_l.text += "\n" + Lang.t("观战：%s") % pv.watching()
	elif pv.recall >= 0.0:
		down_l.text = "回城 %.1f" % pv.recall
	elif co.choosing_sect:
		down_l.text = "%d 息内选定门派" % maxi(0, int(ceil(pv._pick_t)))
	if shop.visible:
		# built again only when a button would change: a press is not lost to the silver ticking up
		var key := _shop_state()
		if key != _shop_key:
			_shop_key = key
			_build_shop()
		elif _shop_l != null and is_instance_valid(_shop_l):
			_shop_l.text = _shop_line()

func open_shop() -> void:
	if not Coop.pvp or co.phase != "play":
		return
	_shop_key = _shop_state()
	tab.visible = false
	_build_shop()
	shop.visible = true

func open_tab() -> void:
	if not Coop.pvp:
		return
	shop.visible = false
	for c in tab.get_children():
		c.queue_free()
	var v: VBoxContainer = ui.centre_box(tab, 10)
	var t: Label = ui.label("战绩", 44, ui.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	_table_into(v)
	var back: Button = ui.button("回到战场", func(): tab.visible = false, 26, Vector2(300, 60))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)
	tab.visible = true
	back.grab_focus.call_deferred()

func _table_into(v: VBoxContainer) -> void:
	var last := -1
	for r in co.pv.table():
		if int(r[5]) != last:
			last = int(r[5])
			var hd: Label = ui.label(Lang.t("%s　击倒 %d") % [Lang.t(Pvp.TEAM[last]), co.pv.score()[last]], 26, Pvp.TCOL[last].lightened(0.4))
			hd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			hd.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			v.add_child(hd)
		var l: Label = ui.label(Lang.t("%s　%s　修为 %d　击倒 %d　助攻 %d　倒下 %d") % [Lang.t(str(r[0])), Lang.t(str(r[1]) if str(r[1]) != "" else "未选门派"), int(r[2]), int(r[3]), int(r[7]), int(r[4])], 22, ui.GOLD if r[6] else ui.TEXT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		if r[8].is_empty():
			v.add_child(l)
			continue
		# what the hero has bought, beside the line
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 14)
		row.add_child(l)
		var g := GearStrip.new().setup(26.0, mini(6, r[8].size()))
		g.show_items(r[8])
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(g)
		v.add_child(row)
	_gear_into(v)

## what is owned and what it adds up to; the shop tells the rest on its own buttons
func _gear_line(words: bool) -> String:
	var s: Array = co.pv.gear_sum()
	var parts: Array = s[0].map(func(r): return "%s +%d" % [Lang.t(r[0]), r[1]]) + (s[1].map(func(t): return Lang.t(t)) if words else [])
	return "%s %d/%d　%s" % [Lang.t("已购"), co.pv.bought.size(), Pvp.ITEMS.size(), " · ".join(parts)]

func _gear_into(v: VBoxContainer, words := true) -> void:
	if co.pv.bought.is_empty():
		return
	if not words:                   # in the table the pictures are in the hero's own row
		var g := GearStrip.new().setup(44.0, mini(12, co.pv.bought.size()))
		g.show_items(co.pv.bought)
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(g)
	var l: Label = ui.label(_gear_line(words), 19, Color(0.62, 1.0, 0.7))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = minf(900.0, get_viewport_rect().size.x - 40.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(l)

## what the shop shows depends on: what is bought, whether this hero may buy, and which things the silver reaches
func _shop_state() -> String:
	var pv: Pvp = co.pv
	var k := "%s|%s|" % [str(pv.bought), pv.at_shop()]
	for it in Pvp.ITEMS:
		k += "1" if int(Game.state["silver"]) >= int(it["cost"]) else "0"
	return k

func _shop_line() -> String:
	var can := co.pv.at_shop()
	return Lang.t("银两 %d　·　%s") % [int(Game.state["silver"]), Lang.t("可以购买" if can else "回到泉水或倒下时才能购买")]

func _build_shop() -> void:
	for c in shop.get_children():
		c.queue_free()
	var pv: Pvp = co.pv
	var v: VBoxContainer = ui.centre_box(shop, 10)
	var t: Label = ui.label("商铺", 44, ui.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var can := pv.at_shop()
	_shop_l = ui.label(_shop_line(), 22, ui.TEXT if can else Color(1.0, 0.7, 0.55))
	_shop_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shop_l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(_shop_l)
	_gear_into(v, false)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 8)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(g)
	var first: Button
	var rec: Array = Pvp.REC.get(co.sect, [])
	var first_rec := false
	for i in Pvp.ITEMS.size():
		var it: Dictionary = Pvp.ITEMS[i]
		var has: bool = it["id"] in pv.bought
		var star: bool = it["id"] in rec
		var b: Button = ui.button("%s%s　%s\n%s" % ["★ " if star else "", Lang.t(str(it["n"])), Lang.t("已购") if has else Lang.t("%d 两") % int(it["cost"]), Lang.t(str(it["tx"]))], func():
			if co.pv.buy(i):
				_shop_key = "", 19, Vector2(286, 66))
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.disabled = has or not can or int(Game.state["silver"]) < int(it["cost"])
		GearStrip.dress(b, str(it["id"]), 44, has)
		if has:
			b.modulate = Color(0.7, 0.95, 0.75)
		elif not b.disabled and (first == null or (star and not first_rec)):
			first = b               # the first thing the silver reaches, one that suits the sect before others
			first_rec = star
		g.add_child(b)
	if not rec.is_empty():
		var rl: Label = ui.label("★ 本门合用", 18, ui.DIM)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(rl)
	var back: Button = ui.button("回到战场", func(): shop.visible = false, 26, Vector2(300, 60))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)
	(first if first else back).grab_focus.call_deferred()

# ---------------------------------------------------------------- the end of a fight
func _build_result() -> void:
	for c in result.get_children():
		c.queue_free()
	_res_box = ui.centre_box(result, 14)
	var big := Vector2(340, 68)
	if Coop.pvp:
		shop.visible = false
		tab.visible = false
		var pt: Label = ui.label("胜" if co.won else "败", 72, ui.GOLD if co.won else Color(0.95, 0.45, 0.35))
		pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_res_box.add_child(pt)
		var tt := int(co.run_t)
		var ps: Label = ui.label(Lang.t("%s · 用时 %d:%02d") % [Lang.t(co.why if co.why != "" else "这一局到此为止"), tt / 60, tt % 60], 26)
		ps.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ps.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_res_box.add_child(ps)
		_table_into(_res_box)
		var best: Array = co.pv.best()
		if not best.is_empty():
			var bl: Label = ui.label(Lang.t("本场最佳　%s（%s）　击倒 %d · 助攻 %d · 倒下 %d") % [Lang.t(str(best[0])), Lang.t(str(best[1]) if str(best[1]) != "" else "未选门派"), int(best[3]), int(best[7]), int(best[4])], 24, ui.GOLD)
			bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			bl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			_res_box.add_child(bl)
		var sx: Dictionary = co.pv.stat
		var ml: Label = ui.label(Lang.t("你这一局　伤敌 %d · 击倒弟子 %d · 破楼 %d · 得银 %d 两") % [int(sx["dmg"]), int(sx["cs"]), int(sx["tw"]), int(sx["gold"])], 22)
		ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ml.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_res_box.add_child(ml)
		var pf: Button
		if co.host and co.connected():
			pf = ui.button("再战一场", co.again, 30, big)
			pf.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			_res_box.add_child(pf)
		elif co.connected():
			var pw: Label = ui.label("等房主再开一局…", 24, ui.DIM)
			pw.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_res_box.add_child(pw)
		var po: Button = ui.button("离开", func(): co.leave(), 28, big)
		po.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_res_box.add_child(po)
		result.visible = true
		(pf if pf else po).grab_focus.call_deferred()
		return
	var t: Label = ui.label(co.why if co.why != "" else ("大获全胜" if co.won else "同道尽数倒下"), 56, ui.GOLD if co.won else Color(0.95, 0.45, 0.35))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_res_box.add_child(t)
	var cleared := co.wave if co.won else maxi(0, co.wave - 1)
	var s: Label = ui.label(Lang.t("撑过 %d 波 · 用时 %s") % [cleared, Game.time_txt(int(co.run_t))], 30)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_res_box.add_child(s)
	var n: Label = ui.label("同道共战不计入存档。", 22, ui.DIM)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_res_box.add_child(n)
	var first: Button
	if co.host and co.connected():
		first = ui.button("再战一场", co.again, 30, big)
		first.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_res_box.add_child(first)
	elif co.connected():
		var w: Label = ui.label("等房主再开一局…", 24, ui.DIM)
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_res_box.add_child(w)
	var out: Button = ui.button("离开", func(): co.leave(), 28, big)
	out.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_res_box.add_child(out)
	result.visible = true
	(first if first else out).grab_focus.call_deferred()

# ---------------------------------------------------------------- a reward between waves
## On a keyboard the number keys take a reward (the cards show the numbers).
func _unhandled_key_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k != null and k.pressed and not k.echo and Coop.pvp and co.phase == "play" and not reward.visible and not lobby.visible:
		# 门派争锋: B goes home, N opens the shop, T the table
		var hit := true
		match k.keycode:
			KEY_B: co.pv.start_recall()
			KEY_N:
				if shop.visible:
					shop.visible = false
				else:
					open_shop()
			KEY_T:
				if tab.visible:
					tab.visible = false
				else:
					open_tab()
			KEY_V: swap_view()
			KEY_ESCAPE:
				hit = shop.visible or tab.visible
				shop.visible = false
				tab.visible = false
			_: hit = false
		if hit:
			get_viewport().set_input_as_handled()
			return
	if k == null or not k.pressed or k.echo or not reward.visible or co.choosing_sect:
		return
	var i := int(k.keycode) - KEY_1
	if i >= 0 and i < co.offer.size():
		get_viewport().set_input_as_handled()
		Sfx.play("ui")
		co.pick(i)

func _build_reward() -> void:
	for c in reward.get_children():
		c.queue_free()
	if co.choosing_sect and Coop.on:
		_build_sects()
		return
	if co.offer.is_empty() or not Coop.on:
		reward.visible = false
		return
	var v: VBoxContainer = ui.centre_box(reward, 14)
	var t: Label = ui.label(Lang.t("第 %d 波 · 击退") % co.wave, 44, ui.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s: Label = ui.label(Lang.t("修为升至 %d 级 · 择一奖赏") % int(Game.state["lv"]), 26)
	s.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	var vp := get_viewport().get_visible_rect().size
	var cnt := co.offer.size()
	var cw := minf(250.0, (vp.x - 40.0 - 16.0 * (cnt - 1)) / maxf(1.0, cnt))
	var ch := minf(cw * 1.3, vp.y * 0.56)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var first: Button
	for i in cnt:
		var b := RewardCard.new().setup(_card(co.offer[i], i))
		b.custom_minimum_size = Vector2(cw, ch)
		b.pressed.connect(func():
			Sfx.play("ui")
			co.pick(i))
		row.add_child(b)
		if first == null:
			first = b
	var n: Label = ui.label("下一波开始前未选，自动取第一项。", 20, ui.DIM)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)
	reward.visible = true
	first.grab_focus.call_deferred()

## How a reward card looks: a picture first, then a name and one short tag.
func _card(o: Dictionary, i: int) -> Dictionary:
	var id := str(o["id"])
	var d: Array = Coop.describe(o)
	var c := {"title": str(d[0]), "key_hint": str(i + 1) if not ui.touch.visible else ""}
	match str(o["kind"]):
		"gear":
			var it: Dictionary = Game.gear[id]
			var r := int(it.get("r", Coop.gear_tier(it)))
			c.merge({"kind": "gear", "icon_id": ui._item_glyph(it), "col": Game.RARC[clampi(r, 1, Game.RARC.size() - 1)],
				"stars": r, "tag": Lang.t(Game.stat_txt(it))})
		"art":
			c.merge({"kind": "art", "icon_id": ui._art_glyph(id), "col": ui._art_col(id), "tag": Lang.t(Game.sk_cat(id)), "foot": Lang.t("新武学")})
		_:
			var lv := Game.slv(id)
			var to := mini(10, lv + 2)
			c.merge({"kind": "up", "icon_id": ui._art_glyph(id), "col": ui._art_col(id), "lv_from": lv, "lv_to": to,
				"tag": ("Stage %d → %d" % [lv, to]) if Lang.en else ("第%s重 → 第%s重" % [Game.CN[lv], Game.CN[to]])})
	return c

## At the start of a fight: which sect this hero comes from (its first art comes along).
func _build_sects() -> void:
	var v: VBoxContainer = ui.centre_box(reward, 10)
	var t: Label = ui.label("选择门派", 40, ui.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s: Label = ui.label("只用本门三式：一级、三级、五级各学一式" if Coop.pvp else "带着该门派的入门武学上阵", 22)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	var vp := get_viewport().get_visible_rect().size
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	# The chosen sect's disciple, alive, beside the cards: tap a card to look, tap it again (or 入门) to join.
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 6)
	row.add_child(side)
	var sh := clampf(vp.y - 250.0, 220.0, 430.0)
	var stage := SectStage.new(Vector2(sh * 0.7, sh))
	side.add_child(stage)
	var nm: Label = ui.label("", 30, ui.GOLD)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side.add_child(nm)
	var cols := 4 if Coop.sects().size() <= 12 else 5      # never more than three rows beside the figure
	var gw := minf(vp.x - sh * 0.7 - 60.0, 760.0 if cols == 4 else 860.0)
	var bw := minf(180.0, (gw - 10.0 * (cols - 1)) / cols)
	var bh := minf(bw * 0.86, (sh + 40.0) / 3.0 - 10.0)
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(g)
	var picked := [""]
	var cards := {}
	var look_at := func(sec: String):
		if picked[0] == sec:
			return
		picked[0] = sec
		var col: Color = ui.SECT_COL.get(sec, ui.GOLD)
		stage.show_sect(sec, col)
		nm.text = Lang.t(sec)
		nm.add_theme_color_override("font_color", col)
	var go: Button = ui.button("入此门派", func():
		Sfx.play("ui")
		co.pick_sect(picked[0]), 24, Vector2(sh * 0.7, 50))
	side.add_child(go)
	var first: Button
	var last := str(Game.state.get("pvsect", "")) if Coop.pvp else ""
	for sec in Coop.sects():
		var art := str(Pvp.KIT[sec][0]) if Coop.pvp else str(Game.sects["arts"][sec][0])
		var b := RewardCard.new().setup({"kind": "sect", "icon_id": art, "title": ("★ " if sec == last else "") + Lang.t(sec),
			"tag": (Pvp.ROLE[sec] + " · " + str(Game.skills[art]["n"])) if Coop.pvp else Lang.t(str(Game.skills[art]["n"])), "col": ui.SECT_COL.get(sec, ui.GOLD)})
		b.custom_minimum_size = Vector2(bw, bh)
		cards[sec] = b
		# Mouse and keys look by pointing; a finger looks with its first tap.
		b.focus_entered.connect(func():
			if not ui.touch.visible:
				look_at.call(sec))
		b.mouse_entered.connect(func():
			if not ui.touch.visible:
				look_at.call(sec))
		b.pressed.connect(func():
			Sfx.play("ui")
			if picked[0] == sec:
				co.pick_sect(sec)
			else:
				look_at.call(sec))
		g.add_child(b)
		if first == null or sec == last:
			first = b       # the sect played last is the one at hand
	var n: Label = ui.label(("二十息内未选，沿用上次的「%s」。" % last if Pvp.KIT.has(last) else "二十息内未选，先入武当。") if Coop.pvp else "第一波开始前未选，自动加入武当。", 18, ui.DIM)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)
	reward.visible = true
	look_at.call(last if cards.has(last) else str(Coop.sects()[0]))
	first.grab_focus.call_deferred()

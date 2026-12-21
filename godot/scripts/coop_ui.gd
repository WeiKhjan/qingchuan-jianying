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
	return lobby.visible or result.visible or reward.visible

## From the title screen.
func open() -> void:
	_msg = ""
	lobby.visible = true
	refresh()

func refresh() -> void:
	var key := "%s|%d|%d|%s|%s" % [co.phase, co.my_id, co.host_id, str(co.peers.keys()), co.map]
	for id in co.peers:
		key += "|" + str(co.peers[id].get("lv", 1))
	if co.phase in ["play", "over"]:
		lobby.visible = false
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
	var t: Label = ui.label("同道共战", 64, ui.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(t)
	if co.phase in ["off", "connecting"]:
		var s: Label = ui.label("两到四位好友，各带自己的侠客，同守十二波强敌。", 24, ui.DIM)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_box.add_child(s)
		var s2: Label = ui.label("同道共战不计入存档。", 22, ui.DIM)
		s2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_box.add_child(s2)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		row.add_child(ui.label("名号", 26))
		_name_in = _field(co.my_name, "侠客", 12, 240)
		row.add_child(_name_in)
		_box.add_child(row)
		var mk: Button = ui.button("开一个房间", func(): co.create(_name_now()), 30, big)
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
		_code_in.text_submitted.connect(func(_tx): co.join(_code_in.text, _name_now()))
		row2.add_child(_code_in)
		row2.add_child(ui.button("加入", func(): co.join(_code_in.text, _name_now()), 30, Vector2(150, 68)))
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
	var tip: Label = ui.label("把房号告诉好友：好友在「同道共战」里输入房号就能进来。", 22, ui.DIM)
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
		var l: Label = ui.label(line, 28, ui.GOLD if id == co.my_id else ui.TEXT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		list.add_child(l)
	var first: Button
	if co.host:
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
	var out: Button = ui.button("离开", func(): co.leave(), 20, Vector2(110, 44))
	out.focus_mode = Control.FOCUS_NONE
	_party_v.add_child(out)

func _process(_dt: float) -> void:
	if not Coop.on or co == null:
		down_l.visible = false
		return
	var W = Game.world
	if _head_l:
		var left: int = W.alive() if W else 0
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

# ---------------------------------------------------------------- the end of a fight
func _build_result() -> void:
	for c in result.get_children():
		c.queue_free()
	_res_box = ui.centre_box(result, 14)
	var big := Vector2(340, 68)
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
	var v: VBoxContainer = ui.centre_box(reward, 12)
	var t: Label = ui.label("选择门派", 44, ui.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s: Label = ui.label("带着该门派的入门武学上阵", 24)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	var vp := get_viewport().get_visible_rect().size
	var cols := 6
	var bw := minf(190.0, (vp.x - 40.0 - 10.0 * (cols - 1)) / cols)
	var bh := minf(bw * 0.92, (vp.y - 230.0) / 2.0 - 10.0)
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(g)
	var first: Button
	for sec in Coop.sects():
		var art := str(Game.sects["arts"][sec][0])
		var b := RewardCard.new().setup({"kind": "sect", "icon_id": art, "title": Lang.t(sec),
			"tag": Lang.t(str(Game.skills[art]["n"])), "col": ui.SECT_COL.get(sec, ui.GOLD)})
		b.custom_minimum_size = Vector2(bw, bh)
		b.pressed.connect(func():
			Sfx.play("ui")
			co.pick_sect(sec))
		g.add_child(b)
		if first == null:
			first = b
	var n: Label = ui.label("第一波开始前未选，自动加入武当。", 20, ui.DIM)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)
	reward.visible = true
	first.grab_focus.call_deferred()

extends "res://scripts/combat.gd"
## The world: builds the eight areas (the same layouts as the web version,
## seen from above), runs the main loop, the camera, keyboard input, NPCs,
## gates, triggers and spawns. Combat lives in combat.gd, the interface in
## ui.gd, the story in dlg.gd.

const Prop := preload("res://scripts/prop.gd")
const FxS := preload("res://scripts/fx.gd")
const GlowS := preload("res://scripts/glow.gd")
const UIS := preload("res://scripts/ui.gd")
const GROUND := preload("res://shaders/ground.gdshader")
const LootFx := preload("res://scripts/loot_fx.gd")
const INK := preload("res://shaders/ink.gdshader")

var AREA: Dictionary = {}
var AREA_ID := ""

## 试剑: the cave goes down a floor for every group beaten on this visit, each a little harder than
## the last. Every fifth floor is held by the shade of a master, who has to fall before the way
## opens, and every five floors the cave changes its colour and its foes.
const TRIAL_STEP := 5
const CHEST_KILLS := 25
const DEPTHS := ["影窟", "寒窟", "赤窟", "幽窟"]
const DEPTH_TINT := [Color(1, 1, 1), Color(0.78, 1.0, 1.28), Color(1.35, 0.86, 0.7), Color(1.12, 0.82, 1.25)]
const DEPTH_FOES := [[], ["hsdis", "kldi", "disciple", "kldi"], ["tangdi", "puppet", "saber", "tangdi"], ["assassin", "monk", "bronze", "escort"]]
const DEPTH_BOSS := ["zhao", "yang", "gu", "tangqi", "he", "liu", "huo", "ge", "nie", "liaochen"]
var trial_n := 0
var chief = null            # this map's 头目, once met (wilds.gd)
var depth_boss = null       # the master's shade now standing in the cave
var CHEST = null            # {x, z, n: its node, t: seconds since it was opened, or -1}

func trial_best() -> int:
	return int(G.S.get("trial", {}).get("best", 0))

func trial_sub() -> String:
	var best := trial_best()
	return "每五层有洞主把守 · 你最深破到第 %d 层" % best if best > 0 else "每五层有洞主把守 · 一层比一层凶"

func depth_i() -> int:
	@warning_ignore("integer_division")
	return (trial_n / TRIAL_STEP) % DEPTHS.size()

## the colour of the air here; the cave's changes with the depth
func air(id: String) -> Color:
	var c: Color = MODUL.get(id, Color.WHITE)
	return c * DEPTH_TINT[depth_i()] if id == "cave" and not Coop.on else c

## what the line under the hero's panel says in the cave
func cave_line() -> String:
	var s := "试剑洞 第 %d 层 · %s" % [trial_n + 1, DEPTHS[depth_i()]]
	if CHEST != null and CHEST.t < 0.0:
		return s + " · 宝箱现身"
	return s + " · 宝箱 %d/%d" % [mini(int(G.S.get("trial", {}).get("ck", 0)), CHEST_KILLS), CHEST_KILLS]

static func clock_txt(t: float) -> String:
	@warning_ignore("integer_division")
	return "%d:%02d" % [int(t) / 60, int(t) % 60]

func _trial_clear(x: float, z: float, held := false) -> void:
	if held:
		depth_boss = null
		if G.U:
			G.U.boss_bar(null)
	elif trial_n % TRIAL_STEP == TRIAL_STEP - 1:
		return                  # only the shade's own fall opens the way past a fifth floor
	trial_n += 1
	var rec: Dictionary = G.S.get("trial", {})
	var deepest := trial_n > int(rec.get("best", 0))
	rec["best"] = maxi(int(rec.get("best", 0)), trial_n)
	G.S["trial"] = rec
	var m: Dictionary = Saga.rec()
	if trial_n > int(m.get("cave", 0)):
		m["cave"] = trial_n
		Saga.save_meta()
	if trial_n % TRIAL_STEP != 0:
		toast(("试剑 · 第 %d 层已破　新的最深" if deepest else "试剑 · 第 %d 层已破") % trial_n)
		return
	@warning_ignore("integer_division")
	var tier := trial_n / TRIAL_STEP
	var pages := mini(tier, 3)
	for i in pages:
		later(0.3 + i * 0.35, func(): give_page(x, z))
	var sub := "残页 %d 张" % pages
	if tier > int(rec.get("paid", 0)):
		# The first time this deep in a journey pays in silver too, and now and then in a manual.
		rec["paid"] = tier
		G.S.silver += 40 * tier
		sub = "初次至此 · 赏银 %d 两 · 残页 %d 张" % [40 * tier, pages]
		if tier % 2 == 1:
			later(0.5 + pages * 0.35, func(): give_book(x, z))
	if G.U:
		G.U.banner("第 %d 层已破" % trial_n, sub + " · 往下是" + DEPTHS[depth_i()])
	sfx("lvl")
	G.save()

## The shade of a master, one for every fifth floor in turn.
func _spawn_depth_boss(s: Dictionary) -> Dictionary:
	@warning_ignore("integer_division")
	var k: String = DEPTH_BOSS[(trial_n / TRIAL_STEP) % DEPTH_BOSS.size()]
	var lv := float(G.S.lv) - 1.0
	var look: Dictionary = D.LOOK.get(k, {}).duplicate()
	look.ghost = true
	look.robe = 0x2a3a5a
	look.trim = 0x6ad0ff
	var e: Dictionary = spawn_enemy(k, s.x, s.z, {"look": look, "hp_mul": 0.45 * (1.0 + lv * 0.08) * (1.0 + 0.04 * trial_n),
		"dmg_mul": 0.8 * (1.0 + lv * 0.05) * (1.0 + 0.02 * trial_n), "xp_mul": 0.6 * (1.0 + lv * 0.1)})
	e.d.n = "第 %d 层洞主 剑影·%s" % [trial_n + 1, str(e.d.n).split(" ")[-1]]
	e.depth = trial_n + 1
	e.clock = 0.0
	e.best = float(G.S.get("trial", {}).get("t", {}).get(k, 0.0))
	depth_boss = e
	if G.U:
		G.U.boss_bar(e)
	boss_intro(e)
	return e

## A 头目 has fallen: he is named, and pays.
func chief_down(e: Dictionary) -> void:
	chief = null
	if G.U and is_same(G.U.boss_e, e):
		G.U.boss_bar(null)
	Wilds.beaten(e.chief)
	var s := 20 + 3 * int(G.S.lv)
	G.S.silver += s
	drop_coins(e.x, e.z, 5)
	drop_iron(e.x, e.z, ri(4, 6))
	drop_gear(e.x, e.z, "boss")
	if G.U:
		G.U.banner("除去一害", Wilds.chief_name(e.chief) + " · 赏银 %d 两" % s)
	shock(e.x, e.z, 6.0, 0xffd060, 0.6)
	sfx("lvl")
	G.save()

## His bar is on the screen while he is near.
func _chief_bar() -> void:
	if chief == null or G.U == null or fight != null:
		return
	var close: bool = not chief.dead and hyp(chief.x - P.x, chief.z - P.z) < 20.0
	if close and G.U.boss_e == null:
		G.U.boss_bar(chief)
	elif not close and is_same(G.U.boss_e, chief):
		G.U.boss_bar(null)

func cave_kill(e: Dictionary) -> void:
	if AREA_ID != "cave" or G.S.get("area") != "cave":
		return
	var rec: Dictionary = G.S.get("trial", {})
	G.S["trial"] = rec
	if e.has("depth"):
		var nm: String = str(e.d.n).split(" ")[-1]
		var old: float = e.best
		if old <= 0.0 or e.clock < old:
			if not rec.has("t"):
				rec["t"] = {}
			rec.t[e.k] = snappedf(e.clock, 0.1)
			toast("%s　用时 %s　%s" % [nm, clock_txt(e.clock), "新纪录！原先 " + clock_txt(old) if old > 0.0 else "头一回的纪录"], 3.6)
		else:
			toast("%s　用时 %s　最快 %s" % [nm, clock_txt(e.clock), clock_txt(old)], 3.6)
	if CHEST == null:
		rec["ck"] = int(rec.get("ck", 0)) + 1
		if int(rec.ck) >= CHEST_KILLS:
			_put_chest(e.x, e.z)

func _put_chest(x: float, z: float) -> void:
	# never on the hero's toes: it is a thing to walk up to
	if hyp(x - P.x, z - P.z) < 2.6:
		var a: float = P.face
		x = P.x + sin(a) * 2.8
		z = P.z + cos(a) * 2.8
	var d := hyp(x, z)
	if d > 26.0:
		x *= 26.0 / d
		z *= 26.0 / d
	CHEST = {"x": x, "z": z, "t": -1.0, "n": prop("chest", x, z)}
	light(x, z, 0.7, 2.6, 0xffc860, {"a": 0.9, "core": 0.0, "f": 2.0})
	CHEST.l = LIGHTS[-1]
	burst(x, 0.6, z, 30, 0xffd060, 5, {"life": 0.8, "gr": -2})
	shock(x, z, 3.0, 0xffd060, 0.5)
	sfx("lvl")
	toast("洞里现出一只宝箱，走近打开", 3)

func _upd_cave(dt: float) -> void:
	if depth_boss != null and not depth_boss.dead and (depth_boss.clock > 0.0 or depth_boss.hp < depth_boss.mhp) and CINE == null:
		depth_boss.clock += dt
	if CHEST == null:
		return
	if CHEST.t < 0.0:
		if randf() < dt * 5.0:
			burst(CHEST.x, 0.7, CHEST.z, 1, 0xffe08a, 1.2, {"life": 0.9, "gr": 2})
		if not P.dead and hyp(CHEST.x - P.x, CHEST.z - P.z) < 1.7:
			_open_chest()
		return
	CHEST.t += dt
	if CHEST.t > 3.0:
		CHEST.n.modulate.a = maxf(0.0, 4.0 - CHEST.t)
		if CHEST.t > 4.0:
			CHEST.n.queue_free()
			LIGHTS = LIGHTS.filter(func(l): return not is_same(l, CHEST.l))
			CHEST = null

func _open_chest() -> void:
	var x: float = CHEST.x
	var z: float = CHEST.z
	CHEST.t = 0.0
	CHEST.n.p.open = true
	CHEST.n.queue_redraw()
	G.S.trial["ck"] = 0
	var s := 20 + 2 * mini(trial_n, 30)
	G.S.silver += s
	num(x, 2.0, z, "+%d两" % s, "g")
	drop_coins(x, z, 8)
	drop_iron(x, z, ri(5, 7))
	drop_gear(x, z, "elite")
	later(0.4, func(): give_page(x, z))
	burst(x, 0.8, z, 40, 0xffd060, 7, {"life": 0.8, "gr": -6, "up": 4})
	shock(x, z, 3.5, 0xffe08a, 0.5)
	flash(0.12); shake(0.25); buzz(20)
	sfx("lvl")
	G.save_soon()
var LIGHTS: Array = []
var AV := {"c": [], "seg": []}
var SHAPES: Array = []
var landmark: Node2D
var TALL: Array = []
var gate_cd := 0.0
var transit := false
var CAMF := {"on": 0, "x": 0.0, "z": 0.0}
var cam_w := 0.0
var cam_wx := 0.0
var cam_wz := 0.0
var CINE = null
var cam_snap := true
var ZB := 2.4     # the world is drawn at full resolution; screen pixels to a world pixel (2.1 on a tall screen)
var portrait := false

var box: SubViewportContainer
var vp: SubViewport
var cam: Camera2D
var cam_zk := 0.35
const COOP_ZOOM := 0.88     # 同道共战: a little more of the field, for the friends and the foes round them
var pv_zoom := 0.8          # 门派争锋: how large the field is drawn just now
var cam_watch = null        # 门派争锋: what the view rests on in place of the hero (an ally while down, the fallen hall)
var world: Node2D
var area_root: Node2D
var ground: ColorRect
var decor: Node2D
var glow_layer: CanvasLayer
var glow: Node2D
var modul: CanvasModulate
var ink_mat: ShaderMaterial
var _ink_was := true
var ui: Control
var coop: Coop            # 同道共战: the room and the fight with friends

const MODUL := {"town": Color(1.03, 1.0, 0.95), "bamboo": Color(0.97, 1.02, 0.95), "mountain": Color(1.0, 1.0, 1.02), "marsh": Color(0.76, 0.72, 0.9),
	"valley": Color(0.98, 0.8, 0.82), "dock": Color(0.98, 1.0, 1.03), "temple": Color(1.04, 1.0, 0.93), "firefly": Color(0.5, 0.6, 0.86),
	"cave": Color(0.56, 0.6, 0.8), "cliff": Color(0.84, 0.66, 0.7),
	"huashan": Color(0.98, 1.0, 1.04), "beggar": Color(1.04, 0.99, 0.9), "tang": Color(0.72, 0.68, 0.88), "kunlun": Color(0.97, 1.0, 1.06)}

const Prepare := preload("res://scripts/prepare.gd")
var preparing := false      # 准备中 is up (prepare.gd)

func _ready() -> void:
	G.W = self
	get_tree().set_auto_accept_quit(false)
	var scene := get_tree().current_scene
	var testing: bool = scene != null and str(scene.scene_file_path).begins_with("res://tests/")
	var prep: CanvasLayer = null
	if DisplayServer.get_name() != "headless" and (not testing or "--prepare" in OS.get_cmdline_user_args()):
		# on the screen before the long work of building the first place begins
		preparing = true
		get_tree().root.set_disable_input(true)     # a key or a tap now would start the game under the screen
		set_process(false)
		prep = Prepare.new()
		add_child(prep)
		vp_q = clampf(float(Prepare.read("sharp", 1.0)), 0.55, 1.0)
		for i in 2:
			await get_tree().process_frame
	reset_player()
	box = SubViewportContainer.new()
	box.stretch = false   # sized by _fit_vp, so the world is drawn at the screen's real resolution
	box.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	# the 山水 look: the finished world painted in ink on rice paper (画风 in the settings)
	ink_mat = ShaderMaterial.new()
	ink_mat.shader = INK
	vp = SubViewport.new()
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	vp.snap_2d_transforms_to_pixel = false
	box.add_child(vp)
	modul = CanvasModulate.new()
	vp.add_child(modul)
	world = Node2D.new()
	vp.add_child(world)
	area_root = Node2D.new()
	world.add_child(area_root)
	fx_lo = Node2D.new()
	fx_lo.set_script(FxS)
	world.add_child(fx_lo)
	fx_lo.setup(false, self)
	ents = Node2D.new()
	ents.y_sort_enabled = true
	world.add_child(ents)
	glow_layer = CanvasLayer.new()
	glow_layer.follow_viewport_enabled = true
	vp.add_child(glow_layer)
	glow = Node2D.new()
	glow.set_script(GlowS)
	glow_layer.add_child(glow)
	glow.setup(self)
	var hi := Node2D.new()
	glow_layer.add_child(hi)
	var lying := Node2D.new()
	lying.set_script(LootFx)
	hi.add_child(lying)
	lying.setup(self)
	# flat anime pigment under the glowing effects (plain blending)
	fx_cel = Node2D.new()
	fx_cel.set_script(FxS)
	fx_cel.cel = true
	hi.add_child(fx_cel)
	fx_cel.setup(false, self)
	fx_hi = Node2D.new()
	fx_hi.set_script(FxS)
	hi.add_child(fx_hi)
	fx_hi.setup(true, self)
	fx_hi.cel_layer = fx_cel
	fx_cel.src = fx_hi
	fx_sp = Node2D.new()
	fx_sp.set_script(FxS)
	fx_sp.sp = true
	hi.add_child(fx_sp)
	fx_sp.setup(false, self)
	cam = Camera2D.new()
	cam.ignore_rotation = false   # the view tilts a little in a 处决
	vp.add_child(cam)
	cam.make_current()
	coop = Coop.new()
	coop.W = self
	add_child(coop)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	ui = Control.new()
	ui.set_script(UIS)
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(ui)
	G.U = ui
	get_viewport().size_changed.connect(_on_resize)
	_on_resize()
	G.load_save()
	ui.layout()
	load_area("town", null, true)
	ui.show_title()
	if prep:
		set_process(true)
		await prep.run(self)
		prep.queue_free()
		preparing = false
		get_tree().root.set_disable_input(false)
		_ft = 1.0 / 60.0
		_ft_t = 0.0

## The interface is laid out at 960x540 and scaled to the window. The world
## would be blurry scaled up that way, so its viewport takes the window's real
## pixel size and is shown scaled back down. Phones get a smaller pixel budget,
## and if frames still come too slowly the resolution steps down by itself
## (vp_q), stepping back up when there is time to spare.
var vp_f := 1.0
var vp_q := 1.0
var _win := Vector2i.ZERO
var _ft := 1.0 / 60.0   # smoothed frame time
var _ft_t := 0.0        # how long the frame time has been too slow / fast
var _px_budget := 2400000.0

func _fit_vp() -> void:
	if OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile"):
		_px_budget = 1300000.0
	elif OS.has_feature("web"):
		_px_budget = 1900000.0
	var win := DisplayServer.window_get_size()
	_win = win
	var lsz := get_viewport().get_visible_rect().size
	if lsz.x < 1 or lsz.y < 1 or win.x < 1:
		return
	var f := float(win.x) / lsz.x
	f = minf(f, sqrt(_px_budget / maxf(1.0, lsz.x * lsz.y)))
	f = maxf(f, 1.0) * vp_q
	vp_f = f
	vp.size = Vector2i(ceili(lsz.x * f), ceili(lsz.y * f))
	box.position = Vector2.ZERO
	box.size = Vector2(vp.size)
	box.scale = Vector2(1.0 / f, 1.0 / f)

## Keeps the paper of the 山水 look pinned to the world under the moving view.
func _ink_frame() -> void:
	var on: bool = G.S.get("ink", true) != false
	if on != _ink_was:
		# the trees are drawn differently in each look
		_ink_was = on
		for c in area_root.get_children():
			if c is Node2D:
				c.queue_redraw()
		for c in ents.get_children():
			if c is Node2D and c.get("k") in ["tree", "pine"]:
				c.queue_redraw()
	box.material = ink_mat if on else null
	if ground and ground.material:
		(ground.material as ShaderMaterial).set_shader_parameter("ink", 1.0 if on else 0.0)
	if not on:
		return
	var span := Vector2(vp.size) / cam.zoom
	ink_mat.set_shader_parameter("org", cam.get_screen_center_position() - span * 0.5)
	ink_mat.set_shader_parameter("span", span)
	# the ink lines cost four more looks at the frame: dropped when the device is struggling
	var phone := OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile")
	ink_mat.set_shader_parameter("edges", 1.0 if vp_q > 0.8 and not phone else 0.0)
	ink_mat.set_shader_parameter("lite", 1.0 if phone or vp_q < 0.8 else 0.0)

func _adapt(delta: float) -> void:
	# Step the world resolution down when the device can't keep up, never back up: going back and
	# forth rebuilds the big render target over and over, which phones handle badly.
	if delta <= 0 or delta > 0.25 or preparing:
		return   # a hitch (loading, a hidden tab) says nothing about steady speed
	_ft += (delta - _ft) * 0.05
	if _ft > 1.0 / 42.0 and vp_q > 0.55:
		_ft_t += delta
		if _ft_t > 2.0:
			vp_q = maxf(0.55, vp_q - 0.15)
			Prepare.write("sharp", vp_q)        # the next start begins where this one settled
			_ft_t = -3.0   # give the new size time to settle before judging again
			_fit_vp()
	else:
		_ft_t = minf(_ft_t + delta, 0.0) if _ft_t < 0.0 else 0.0

func _on_resize() -> void:
	_fit_vp()
	var s := DisplayServer.window_get_size()
	var por := float(s.x) / maxf(1.0, float(s.y)) < 0.85
	if por != portrait:
		portrait = por
		ZB = 2.1 if por else 2.4
		get_tree().root.content_scale_size = Vector2i(540, 960) if portrait else Vector2i(960, 540)
		_fit_vp()
	cam_snap = true
	if ui:
		ui.layout()

# ---- seeded random numbers, as the web version's rng() ------------------------------
static func imul(a: int, b: int) -> int:
	a &= 0xffffffff
	b &= 0xffffffff
	var lo := (a & 0xffff) * b
	var hi := ((a >> 16) * b) & 0xffff
	return (lo + (hi << 16)) & 0xffffffff

func rng(seed: int) -> Callable:
	var st := [seed & 0xffffffff]
	return func() -> float:
		st[0] = (st[0] + 0x6D2B79F5) & 0xffffffff
		var s: int = st[0]
		var t := imul(s ^ (s >> 15), 1 | s)
		t = ((t + imul(t ^ (t >> 7), 61 | t)) & 0xffffffff) ^ t
		return float((t ^ (t >> 14)) & 0xffffffff) / 4294967296.0

# ---- building helpers ----------------------------------------------------------------
func prop(kind: String, x: float, z: float, p := {}) -> Node2D:
	var n := Node2D.new()
	n.set_script(Prop)
	p.seed = randi() % 1000
	n.position = Vector2(x * U, z * U)
	ents.add_child(n)
	n.setup(kind, p)
	if n.tall > 30:
		TALL.append(n)
	return n

func col_b(x: float, z: float, hw: float, hd: float) -> void:
	COL.append({"b": true, "x": x, "z": z, "hw": hw, "hd": hd})

func col_c(x: float, z: float, r: float) -> void:
	COL.append({"x": x, "z": z, "r": r})

func light(x: float, z: float, y: float, r: float, c, o := {}) -> void:
	var l := {"x": x, "z": z, "y": y, "r": r, "c": D.col(c, o.get("a", 0.8))}
	l.merge(o)
	LIGHTS.append(l)

func shape_ell(x: float, z: float, rx: float, rz: float, c, kind: int) -> void:
	SHAPES.append([Vector4(x, z, rx, rz), D.col(c), kind, Vector2(0, 0)])

func shape_rect(x: float, z: float, hw: float, hd: float, c, kind: int) -> void:
	SHAPES.append([Vector4(x, z, hw, hd), D.col(c), kind, Vector2(1, 0)])

func path(x1: float, z1: float, x2: float, z2: float, w: float, c) -> void:
	SHAPES.append([Vector4(x1, z1, x2, z2), D.col(c), 4, Vector2(2, w / 2)])
	AV.seg.append([x1, z1, x2, z2, w / 2 + 1.2])

func seg_d(px: float, pz: float, s: Array) -> float:
	var dx: float = s[2] - s[0]
	var dz: float = s[3] - s[1]
	var t := clampf(((px - s[0]) * dx + (pz - s[1]) * dz) / maxf(dx * dx + dz * dz, 1e-6), 0, 1)
	return hyp(px - (s[0] + dx * t), pz - (s[1] + dz * t))

func free_at(x: float, z: float, m := 0.0) -> bool:
	if hyp(x, z) > AR + 8:
		return true
	for c in AV.c:
		if hyp(x - c[0], z - c[1]) < c[2] + m:
			return false
	for s in AV.seg:
		if seg_d(x, z, s) < s[4] + m:
			return false
	for g in AREA.get("exits", []):
		if hyp(x - g.x, z - g.z) < 5 + m:
			return false
	return true

func scatter(r: Callable, n: int, rmin: float, rmax: float, margin: float, fn: Callable) -> void:
	var k := 0
	var tries := 0
	while k < n and tries < n * 30:
		tries += 1
		var a: float = r.call() * TAU
		var d := sqrt(lerpf(rmin * rmin, rmax * rmax, r.call()))
		var x := cos(a) * d
		var z := sin(a) * d
		if free_at(x, z, margin):
			fn.call(x, z, k)
			k += 1

func house(x: float, z: float, w: float, d: float, wall, roof, face: int, sign := "") -> void:
	prop("house", x, z + d / 2 + 0.2, {"w": w, "d": d, "wall": wall, "roof": roof, "face": face, "sign": sign})
	col_b(x, z, w / 2 + 0.15, d / 2 + 0.15)
	AV.c.append([x, z, maxf(w, d) / 2 + 1.5])
	if sign != "":
		LABELS.append({"x": x, "z": z + d / 2, "y": 2.65, "t": sign, "c": Color("#ffe2a0"), "sign": true})

func lantern(x: float, z: float) -> void:
	prop("lantern", x, z)
	light(x + 0.45, z, 2.38, 1.6, 0xff7a3a, {"core": 2.5, "f": 5.0})
	col_c(x, z, 0.25)

func fire(x: float, z: float) -> void:
	prop("fire", x, z)
	light(x, z, 0.6, 3.0, 0xff8a2a, {"core": 3.0, "f": 14.0, "fa": 0.12})
	FIRES.append({"x": x, "z": z, "y": 0.6, "c": 0xff8a2a})
	col_c(x, z, 0.8)

func round_trees(r: Callable, n: int, rmin: float, rmax: float, canopy: Array, trunk := 0x6a4a2a) -> void:
	scatter(r, n, rmin, rmax, 1, func(x, z, _k):
		var s := rand(0.85, 1.45)
		var c = canopy[ri(0, canopy.size() - 1)]
		prop("tree", x, z, {"s": s, "c": c, "trunk": trunk, "blossom": c in [0xd88aa0, 0xe89ab0]})
		if hyp(x, z) < AR + 1:
			col_c(x, z, 0.5 * s))

func pines(r: Callable, n: int, rmin: float, rmax: float) -> void:
	scatter(r, n, rmin, rmax, 1, func(x, z, _k):
		var s := rand(0.9, 1.6)
		prop("pine", x, z, {"s": s, "c": [0x3a6046, 0x456c4c, 0x325640, 0x4e7650][ri(0, 3)]})
		if hyp(x, z) < AR + 1:
			col_c(x, z, 0.5 * s))

func rocks(r: Callable, n: int, rmin: float, rmax: float, c) -> void:
	scatter(r, n, rmin, rmax, 1, func(x, z, _k):
		var s := rand(0.5, 1.6)
		prop("rock", x, z, {"s": s, "c": c, "sy": rand(0.7, 1.05)})
		if hyp(x, z) < AR + 1:
			col_c(x, z, 0.8 * s))

func bamboo(r: Callable, clusters: int, rmin: float, rmax: float) -> void:
	scatter(r, clusters, rmin, rmax, 2, func(x, z, _k):
		var inner := hyp(x, z) < AR + 2
		prop("bamboo", x, z, {"n": ri(6, 11), "h0": 3.2 if inner else 5.5, "h1": 4.8 if inner else 9.5})
		if hyp(x, z) < AR + 1:
			col_c(x, z, 1.5))

func dead_trees(r: Callable, n: int, rmin: float, rmax: float) -> void:
	scatter(r, n, rmin, rmax, 1, func(x, z, _k):
		var s := rand(0.8, 1.5)
		prop("dead", x, z, {"s": s, "lean": rand(-0.6, 0.6)})
		if hyp(x, z) < AR + 1:
			col_c(x, z, 0.4 * s))

var TUFTS: Array = []
func grass(r: Callable, n: int, rmin: float, rmax: float, cols: Array, sc := 1.0) -> void:
	scatter(r, n, rmin, rmax, 0.2, func(x, z, _k):
		TUFTS.append([x, z, rand(0.6, 1.25) * sc, D.col(cols[ri(0, cols.size() - 1)])]))

func flowers(r: Callable, n: int, rmin: float, rmax: float, cols: Array) -> void:
	scatter(r, n, rmin, rmax, 0.2, func(x, z, _k):
		TUFTS.append([x, z, -1.0, D.col(cols[ri(0, cols.size() - 1)])]))

func tent(x: float, z: float, c) -> void:
	prop("tent", x, z, {"c": c})
	col_c(x, z, 1.8)

func stele(x: float, z: float, h: float, rz: float) -> void:
	prop("stele", x, z, {"h": h, "rz": rz, "broken": randf() < 0.5})
	col_c(x, z, 0.8)

func crates(list: Array) -> void:
	for q in list:
		prop("crate", q[0], q[1], {"s": 0.8})
		col_c(q[0], q[1], 0.6)

func gate(ex: Dictionary) -> void:
	var d := hyp(ex.x, ex.z)
	var tx: float = -ex.z / d
	var tz: float = ex.x / d
	var locked := D.has_cond(AREA_ID + ".exit." + ex.to) and not D.cond(AREA_ID + ".exit." + ex.to)
	var gc := D.col(0xff5a5a) if locked else D.col(0xfff0b0)
	prop("gate", ex.x, ex.z, {"ang": atan2(tz, tx), "half": 2.4, "glow": gc})
	light(ex.x, ex.z, 1.0, 2.4, 0xff5a5a if locked else 0xfff0b0, {"a": 0.35, "f": 3.0, "fa": 0.15, "core": 0.0})
	var g := ex.duplicate()
	GATES.append(g)
	LABELS.append({"x": ex.x, "z": ex.z, "y": 4.6, "t": ex.lb, "c": Color("#fff1c8"), "gate": true})

var LABELS: Array = []
var FIRES: Array = []

func npc(def: Dictionary) -> void:
	var ch := Node2D.new()
	ch.set_script(Chara)
	ents.add_child(ch)
	ch.setup(def.look)
	var n := def.duplicate()
	n.ch = ch
	n.face = def.get("face", 0.0)
	ch.position = Vector2(n.x * U, n.z * U)
	ch.face = n.face
	n.col = {"actor": true, "x": n.x, "z": n.z, "r": 0.55 * float(def.look.get("scale", 1.0))}
	COL.append(n.col)
	NPCS.append(n)

func remove_npc(id: String) -> void:
	for i in range(NPCS.size() - 1, -1, -1):
		var n: Dictionary = NPCS[i]
		if n.id == id:
			n.ch.queue_free()
			COL.erase(n.col)
			NPCS.remove_at(i)
			burst(n.x, 1, n.z, 14, 0xffffff, 4, {"life": 0.4, "gr": 2})

# ---- the fourteen areas -------------------------------------------------------------------
func build_town(r: Callable) -> void:
	shape_ell(0, 0, 9, 9, 0xc8bca4, 1)
	AV.c.append([0, 0, 10])
	path(0, 0, 32, 0, 4, 0xd2c094); path(0, 0, -32, 0, 4, 0xd2c094); path(0, 0, 0, -32, 4, 0xd2c094); path(0, 0, 0, 32, 4, 0xd2c094)
	SHAPES.push_front(SHAPES.pop_back()); SHAPES.push_front(SHAPES.pop_back()); SHAPES.push_front(SHAPES.pop_back()); SHAPES.push_front(SHAPES.pop_back())
	prop("well", 2.5, -2.5)
	col_c(2.5, -2.5, 1.3)
	house(-10, -9.5, 9, 6, 0xf1e6cf, 0x3c4b5c, 1, "茶馆"); house(11, -8.5, 7, 5, 0xd9cbb0, 0x5a3a2a, 1, "铁铺")
	put_post(4.5, 10.0)      # open ground in the south: nobody to talk to within reach of it
	COL.append({"x": post.x, "z": post.z, "r": 0.53, "actor": true})
	LABELS.append({"x": post.x, "z": post.z, "y": 2.9, "t": "试招", "c": Color("#ffde8a"), "cal": true, "small": true})
	prop("forge", 15, -5)
	light(15, -5, 0.6, 2.4, 0xff6a2a, {"f": 9.0, "fa": 0.1})
	FIRES.append({"x": 15, "z": -5, "y": 0.8, "c": 0xff6a2a})
	col_c(15, -5, 0.9)
	prop("anvil", 12.6, -4.2)
	col_c(12.6, -4.2, 0.6)
	house(-12, 11, 6, 5, 0xece0c6, 0x4a5462, -1, "布庄"); house(12.5, 11.5, 7, 5, 0xf0e4cc, 0x5a3a2a, -1); house(-21, -12, 6, 6, 0xe8dcc4, 0x3c4b5c, 1)
	house(21, -13, 6, 5, 0xf1e6cf, 0x4a5462, 1); house(-21, 13, 5, 5, 0xe4d8c0, 0x5a3a2a, -1); house(21, 14, 6, 6, 0xece0c6, 0x3c4b5c, -1)
	for q in [[5, 3.2], [-5, 3.2], [5, -3.2], [-5, -3.2], [14, 3], [-14, 3], [3, 14], [-3, 14], [3, -14], [-3, -14], [22, 3], [-22, -3]]:
		lantern(q[0], q[1])
	crates([[8, -4], [8.8, -4.2], [-6, -6], [-14, -5], [9, 6]])
	round_trees(r, 60, 26, 46, [0x5f9a4a, 0x6faa52, 0x7ab85a, 0xd88aa0], 0x6a4a2a)
	round_trees(r, 10, 12, 24, [0x6faa52, 0xe89ab0])
	grass(r, 560, 3, 46, [0x7a9a4a, 0x8aa850, 0x6a8c40, 0x9aae5a])
	flowers(r, 60, 3, 40, [0xf6c8d8, 0xffe4ec, 0xfff0a0])

func build_bamboo(r: Callable) -> void:
	path(-32, 0, -8, 2, 3.4, 0xc8b888); path(-8, 2, 8, -4, 3.4, 0xc8b888); path(8, -4, 18, -10, 3.4, 0xc8b888)
	path(-8, 2, -10, -15, 3, 0xc8b888); path(8, -4, 22, 8, 3, 0xc8b888); path(22, 8, 32, 0, 3, 0xc8b888)
	path(-8, 2, 0, 32, 3, 0xc8b888)   # down to 试剑洞
	shape_ell(18, -10, 7.6, 7.6, 0xb8a878, 4)
	AV.c.append_array([[18, -10, 9], [-10, -19, 4.5], [-12, 7, 3], [4, 12, 3], [6, -3, 3], [24, 6, 3], [-22, -6, 3]])
	tent(13, -15, 0x8a6a4a); tent(23, -14, 0x7a5a3a); tent(21, -5, 0x8a6a4a)
	# Mark the approach from the western road without blocking the gap.
	for flag in [Vector2(10.8, -8.7), Vector2(13.2, -3.8)]:
		prop("flag", flag.x, flag.y, {"c": 0xa92b21, "wolf": true})
		light(flag.x, flag.y, 1.1, 2.2, 0xff8c41, {"a": 0.30, "f": 5})
	fire(18, -10)
	for i in 12:
		var a := float(i) / 12 * TAU
		if absf(ang_d(a, PI * 0.8)) < 0.5:
			continue
		var x := 18 + cos(a) * 8
		var z := -10 + sin(a) * 8
		prop("log", x, z, {"h": 1.8})
		col_c(x, z, 0.35)
	house(-10, -21, 4.5, 3.5, 0xc8b890, 0x6a7a4a, 1)
	bamboo(r, 70, 4, 48)
	rocks(r, 10, 6, 30, 0x8a9080)
	grass(r, 440, 3, 46, [0x6a9a48, 0x7aa850, 0x5a8a40])

func build_mountain(r: Callable) -> void:
	for i in 9:
		var z := 30 - i * 4.2
		shape_rect(0, z, 2, 1.8, 0xc8c0b0 if i % 2 else 0xbab2a2, 1)
	AV.seg.append([0, 32, 0, -14, 3.4])
	path(3, -4, 32, -4, 3, 0xbab2a2)
	path(-3, -4, -32, -4, 3, 0xbab2a2)
	shape_rect(0, -19, 8, 6, 0xd0c8b8, 1)
	AV.c.append([0, -19, 10])
	prop("arch", 0, -9, {"ang": 0.0, "half": 3.2})
	for s in [-1, 1]:
		col_c(s * 3.2, -9, 0.45)
	LABELS.append({"x": 0, "z": -9, "y": 5.2, "t": "武当", "c": Color("#fff2c8"), "cal": true})
	house(0, -28, 12, 6, 0xf4ecdc, 0x2f4a4a, 1)
	for s in [-1, 1]:
		prop("pedestal", s * 6, -15)
		var c := Node2D.new()
		c.set_script(Chara)
		ents.add_child(c)
		c.setup({"robe": 0xcfcbc2, "trim": 0xcfcbc2, "hair": 0xc4c0b8, "skin": 0xd2cec6, "beard": 0xc4c0b8, "sash": 0xc4c0b8, "pants": 0xc4c0b8, "wep": "sword", "blade": 0xc4c0b8, "guard": 0xb4b0a8}, false, 0.8)
		c.position = Vector2(s * 6 * U, -15 * U + 1)
		c.lift = 0.9
		c.face = -s * 0.4
		c.still = true
		col_c(s * 6, -15, 0.8)
	pines(r, 70, 12, 48)
	rocks(r, 22, 8, 46, 0xa0a0a8)
	grass(r, 400, 3, 46, [0x7a8a5a, 0x8a9a62, 0x6a7a4c])

func build_marsh(r: Callable) -> void:
	for q in [[8, 14, 4], [-12, 18, 5], [18, -4, 3.5], [-4, -18, 4.5], [-24, -18, 3], [2, 22, 3]]:
		shape_ell(q[0], q[1], q[2], q[2] * 0.8, 0x16262a, 2)
	path(32, 0, -14, -8, 3, 0x6a6a52); path(-14, -8, -32, 0, 3, 0x6a6a52)
	path(0, 2, 0, 32, 2.6, 0x5a5a48)
	AV.c.append([-16, -14, 7])
	shape_ell(-16, -14, 5.2, 5.2, 0x5a5560, 1)
	col_c(-16, -14.5, 0.1)
	for q in [[-20, -18], [-12, -18], [-20, -10.5], [-12, -10.5]]:
		prop("torch", q[0], q[1])
		col_c(q[0], q[1], 0.45)
		light(q[0], q[1], 4.1, 2.2, 0xc04aff, {"core": 2.5, "f": 12.0, "fa": 0.12})
		FIRES.append({"x": q[0], "z": q[1], "y": 4.0, "c": 0xc04aff})
	var sc := Node2D.new()
	sc.set_script(Chara)
	ents.add_child(sc)
	sc.setup({"col": 0x5a5560}, true, 2.4)
	sc.position = Vector2(-16 * U, -16 * U)
	sc.still = true
	sc.face = 0.0
	col_c(-16, -16, 1.6)
	scatter(r, 40, 4, 40, 0.5, func(x, z, _k):
		var c = [0x7ae0ff, 0xc07aff, 0x9affc0][ri(0, 2)]
		var s := rand(0.15, 0.3)
		prop("mush", x, z, {"c": c, "s": s})
		light(x, z, 0.25, 0.7, c, {"a": 0.6, "core": 1.0, "f": 2.0}))
	dead_trees(r, 70, 6, 48)
	rocks(r, 14, 6, 44, 0x4a4a50)
	grass(r, 320, 3, 46, [0x7a8a52, 0x8a9a5a, 0x6e7c4a], 1.4)

func build_valley(r: Callable) -> void:
	AV.c.append([0, 12, 9])
	AV.seg.append([0, -32, 0, 8, 3])
	col_b(0, 15, 1.7, 0.7)
	light(0, 15.6, 8.2, 3.0, 0x9ff4ff, {"core": 0.0, "f": 2.0, "fa": 0.1})
	FIRES.append({"x": 0, "z": 15.6, "y": 7.5, "c": 0x9ff4ff})
	scatter(r, 26, 6, 30, 1.5, func(x, z, _k): stele(x, z, rand(1.2, 3.6), rand(-0.25, 0.25)))
	rocks(r, 40, 26, 48, 0x6a6676)
	grass(r, 180, 3, 46, [0x7a6e5a, 0x8a7a62], 0.9)

func build_dock(r: Callable) -> void:
	var x := -56.0
	while x <= 56:
		AV.c.append([x, -27, 12.5])
		x += 7
	AV.c.append_array([[-16, -6, 7], [14, -6, 7], [0, 6, 4], [22, 10, 6], [-14, 8, 3]])
	shape_rect(0, -36, 65, 22, 0x1d3c48, 2)
	shape_rect(0, -14.3, 65, 0.45, 0x7a6a56, 1)
	col_b(-17, -24, 15.3, 9.6); col_b(17, -24, 15.3, 9.6); col_b(0, -31, 2.2, 2.5)
	shape_rect(0, -21.5, 1.6, 7.5, 0x7a5a3a, 3)
	path(0, 8.5, 0, 32, 3, 0xa89878)
	for z in [-15.5, -19.5, -23.5, -27.5]:
		for sd in [-1, 1]:
			prop("post", sd * 1.45, z)
	for q in [[-10, -21, 0.12, 0x6a4a2a], [11, -23, -0.18, 0x5a3e24], [23, -19, 0.32, 0x6a4a2a], [-24, -26, -0.4, 0x5a3e24]]:
		prop("boat", q[0], q[1], {"ry": q[2], "c": q[3], "ph": q[0] * 0.7})
	house(-16, -6, 9, 6, 0xeadcc4, 0x6a2622, 1, "长缨镖局"); house(14, -6, 9, 6, 0xdcd2bf, 0x23384c, 1, "怒涛刀堂")
	for q in [[-21.5, -1.5, 0xb02a22, "镖"], [9, -1.5, 0x23507a, "刀"]]:
		prop("flag", q[0], q[1], {"c": q[2]})
		col_c(q[0], q[1], 0.3)
		LABELS.append({"x": q[0] + 0.9, "z": q[1], "y": 4.4, "t": q[3], "c": Color("#fff2c8"), "cal": true, "small": true})
	prop("rack", -10.9, -2.6, {"n": 4, "kind": "spear", "pole": 0xd8c49a})
	col_c(-10.9, -2.6, 0.8)
	prop("rack", 18.9, -2.6, {"n": 3, "kind": "blade", "pole": 0x2a2a34})
	col_c(18.9, -2.6, 0.9)
	prop("stall", 0, 5.8)
	col_b(0, 5.2, 1.8, 0.6)
	crates([[-5, -12], [-5.9, -12.3], [-5.4, -11.4], [5.5, -12], [6.3, -12.4], [25, -11], [-26, -11.5]])
	for q in [[4, -11.5], [4.7, -11], [-27, -10], [-3.5, -11.2]]:
		prop("barrel", q[0], q[1])
		col_c(q[0], q[1], 0.5)
	for lx in [-26, -8, 8, 26]:
		lantern(lx, -12.4)
	lantern(-4, 3); lantern(4, 3)
	# reed beds east of the dock, with the path to the hideout kept open
	for i in 14:
		var rx := rand(15, 30)
		var rz := rand(2, 21)
		if hyp(rx - 22, rz - 10) < 3.4 or (absf(rz - (rx - 22) * 0.8 - 8) < 1.8 and rx < 26):
			continue
		prop("reeds", rx, rz, {"n": 30, "w": 3.0, "h": 2.0})
	round_trees(r, 46, 18, 48, [0x5f8a4a, 0x6a9a52, 0x7aa85a, 0x88b060], 0x5a4030)
	rocks(r, 10, 10, 40, 0x8a8a80)
	grass(r, 460, 3, 46, [0x7a9a4a, 0x8aa850, 0x6a8c40])

func build_temple(r: Callable) -> void:
	shape_rect(0, -8, 14, 11, 0xa89e8c, 1)
	AV.c.append([0, -8, 15])
	path(-32, 0, -13, 0, 3.6, 0xbab2a2)
	path(14.5, 0, 32, 0, 3.2, 0xbab2a2)
	prop("arch", -12, 0, {"ang": PI / 2, "half": 2.8})
	for sd in [-1, 1]:
		col_c(-12, sd * 2.8, 0.45)
	LABELS.append({"x": -12, "z": 0, "y": 5.2, "t": "少林寺", "c": Color("#fff2c8"), "cal": true})
	house(0, -19, 15, 7, 0xe0cca6, 0x3a3434, 1, "大雄宝殿")
	prop("incense", 0, -6)
	col_c(0, -6, 1.2)
	for i in 3:
		light(-0.25 + i * 0.25, -6, 2.06, 0.5, 0xff7a2a, {"core": 1.0, "f": 7.0})
	FIRES.append({"x": 0, "z": -6, "y": 2.0, "c": 0xff7a2a})
	prop("bellp", 14, -4)
	col_b(14, -6, 2, 2)
	col_b(-15, -11, 1.8, 1.8)
	for q in [[-5, -1.5], [5, -1.5], [-5, -12], [5, -12]]:
		prop("slantern", q[0], q[1])
		light(q[0], q[1], 1.45, 1.2, 0xffc070, {"core": 1.5, "f": 4.0})
		col_c(q[0], q[1], 0.45)
	for i in 6:
		var px := 8 + (i % 3) * 1.6
		var pz := 3 + int(i / 3) * 1.6
		prop("post", px, pz)
		col_c(px, pz, 0.3)
	round_trees(r, 16, 13, 26, [0xc8502a, 0xd86a3a, 0xe0a048, 0xb8402a], 0x5a3a2a)
	pines(r, 56, 16, 48)
	rocks(r, 16, 10, 44, 0x9a9a9a)
	grass(r, 360, 3, 46, [0x7a8a5a, 0x8a9a62, 0x9a8a4c])

func build_firefly(r: Callable) -> void:
	path(32, 0, 6, -2, 3, 0x3e4a40); path(6, -2, -12, -9, 3, 0x3e4a40); path(6, -2, 14, 14, 2.6, 0x3e4a40)
	path(3, -4, 0, -32, 2.6, 0x3e4a40)
	AV.c.append_array([[-12, -14, 7], [-2, 9, 5], [14, 14, 5]])
	house(-12, -14, 9, 6, 0x4e4660, 0x1e2230, 1, "峨眉派")
	shape_ell(-2, 9, 3.8, 3.1, 0x0e1e26, 2)
	col_c(-2, 9, 3.2)
	for i in 9:
		var a := rand(0, TAU)
		var d := rand(0.5, 3)
		shape_ell(-2 + cos(a) * d * 1.1, 9 + sin(a) * d * 0.85, rand(0.22, 0.34), rand(0.22, 0.34) * 0.8, [0x3a7a4a, 0x4a8a52][ri(0, 1)], 0)
	for i in 4:
		var fx := -2 + rand(-2.4, 2.4)
		var fz := 9 + rand(-2, 2)
		light(fx, fz, 0.14, 0.5, 0xffd8f0, {"core": 1.2, "a": 0.7})
	for i in 9:
		var a := float(i) / 9 * TAU
		prop("rock", 14 + cos(a) * 4.2, 14 + sin(a) * 4.2, {"s": rand(0.45, 0.7), "c": 0x5a6a6a})
	for q in [[0, -4], [8, -1], [-6, -10], [4, 6], [12, 9]]:
		prop("lantern", q[0], q[1])
		light(q[0] + 0.45, q[1], 2.4, 2.0, 0xffb860, {"core": 2.5, "f": 4.0})
	scatter(r, 80, 4, 40, 0.5, func(x, z, _k):
		var c = [0x7ae0ff, 0x9affc0, 0xd8ff7a][ri(0, 2)]
		prop("mush", x, z, {"c": c, "s": rand(0.12, 0.28)})
		light(x, z, 0.2, 0.6, c, {"a": 0.7, "core": 1.0, "f": 2.0}))
	round_trees(r, 56, 13, 46, [0x1e4a4a, 0x245a52, 0x2a6a5a, 0x1a3e48], 0x3a3030)
	bamboo(r, 18, 22, 46)
	rocks(r, 12, 8, 40, 0x4a5656)
	grass(r, 400, 3, 46, [0x2e5a40, 0x3a6a48, 0x24503a], 1.1)

## 试剑洞: a training cave under the bamboo sea. Three chambers along the paths, each with its own
## crystals (blue outside, green in the middle, purple at the heart), a ring of stone teeth for a wall,
## and the old swordsman's dais at the very bottom.
func build_cave(r: Callable) -> void:
	for q in [[0, 30, 0, 14, 3.2], [0, 14, -11, -3, 3.0], [0, 14, 11, -3, 3.0], [-11, -3, 0, -19, 3.0], [11, -3, 0, -19, 3.0], [0, -19, 0, -25, 2.6]]:
		path(q[0], q[1], q[2], q[3], q[4], 0x4c4654)
	for q in [[0, 14, 7.0, 0x434151], [-11, -3, 6.2, 0x3f4a4c], [11, -3, 6.2, 0x3f4a4c], [0, -19, 7.5, 0x483a52]]:
		shape_ell(q[0], q[1], q[2], q[2] * 0.8, q[3], 0)
	shape_ell(-19, 15, 4.2, 3.0, 0x0c1420, 2)    # a still underground pool
	col_c(-19, 15, 3.4)
	shape_ell(0, -27, 2.7, 2.2, 0x5c5866, 1)     # the dais
	AV.c.append_array([[0, -27, 4], [-19, 15, 5], [0, 24, 4]])
	for sp in AREA.spawns:
		AV.c.append([sp.x, sp.z, 3.0])
	# The cave wall: a ring of great stone teeth, open where the way out is.
	for i in 44:
		var a := float(i) / 44 * TAU
		if absf(ang_d(a, PI * 0.5)) < 0.2:
			continue
		var rr := 30.0 + rand(-1.0, 1.5)
		var x := cos(a) * rr
		var z := sin(a) * rr
		prop("spire", x, z, {"h": rand(5.5, 9.5), "w": rand(1.5, 2.3), "c": [0x3e3c4a, 0x36343f, 0x444252][ri(0, 2)]})
		col_c(x, z, 1.7)
	# Pillars between the chambers.
	for q in [[0, 4, 2.0], [-19, 8, 1.7], [19, 8, 1.7], [-20, -14, 1.9], [20, -14, 1.9], [0, -8, 1.6], [-6, 22, 1.3], [6, 22, 1.3]]:
		prop("spire", q[0], q[1], {"h": rand(6.0, 8.0), "w": q[2]})
		col_c(q[0], q[1], q[2] * 0.9)
		AV.c.append([q[0], q[1], q[2] + 1.0])
	for c in [[0, 14, 0x7ac8ff], [-11, -3, 0x7affb0], [11, -3, 0x7affb0], [0, -19, 0xc88aff]]:
		for i in 5:
			var a2 := float(i) / 5 * TAU + randf()
			var cx: float = c[0] + cos(a2) * 8.5
			var cz: float = c[1] + sin(a2) * 8.5 * 0.85
			prop("crystal", cx, cz, {"c": c[2], "s": rand(0.75, 1.2)})
			col_c(cx, cz, 0.7)
			light(cx, cz, 1.0, 1.8, c[2], {"a": 0.75, "core": 1.5, "f": 3.0, "fa": 0.12})
		light(c[0], c[1], 3.2, 6.5, c[2], {"a": 0.3, "core": 0.0, "f": 1.5, "fa": 0.08})
	fire(3.5, 24.5)
	light(0, -26, 3.0, 3.2, 0xffd89a, {"a": 0.6, "core": 0.0, "f": 2.0})
	for q in [[0, 20, "外洞"], [-6, 5, "中洞"], [6, 5, "中洞"], [0, -12, "深洞"]]:
		prop("post", q[0], q[1])
		col_c(q[0], q[1], 0.3)
		LABELS.append({"x": q[0], "z": q[1], "y": 2.4, "t": q[2], "c": Color("#d8e4ff"), "sign": true})
	scatter(r, 22, 4, 28, 0.5, func(x, z, _k):
		var mc = [0x7ac8ff, 0xb48cff][ri(0, 1)]
		prop("mush", x, z, {"c": mc, "s": rand(0.12, 0.22)})
		light(x, z, 0.2, 0.55, mc, {"a": 0.6, "core": 1.0, "f": 2.0}))
	rocks(r, 24, 5, 28, 0x4a4856)
	# Beyond the wall: more rock, fading into the dark.
	scatter(r, 40, 33, 48, 1.0, func(x, z, _k):
		prop("spire", x, z, {"h": rand(6.0, 11.0), "w": rand(1.8, 2.8), "c": 0x2c2a34}))
	rocks(r, 30, 32, 48, 0x2e2c38)

## 鬼哭崖: 无面堂's stronghold. A narrow way climbs between jagged rock, through the gate
## hung with masks, past the left envoy, up to the stone hall at the top and the cage beside it.
func build_cliff(r: Callable) -> void:
	for q in [[0, 32, 0, 12, 3.2], [0, 12, -5, 0, 3.0], [-5, 0, 0, -12, 3.0], [0, -12, 0, -20, 3.4]]:
		path(q[0], q[1], q[2], q[3], q[4], 0x4e3e40)
	shape_rect(0, -18.5, 8, 3.5, 0x4e4654, 1)        # the hall's stone forecourt
	shape_rect(10.6, -22.2, 1.6, 1.3, 0x1e1a20, 1)   # the cage floor
	AV.c.append_array([[0, -24, 12], [0, 26, 4]])
	for sp in AREA.spawns:
		AV.c.append([sp.x, sp.z, 3.0])
	# Jagged cliffs on both sides of the way up, closing in near the top.
	for i in 30:
		var z := 30.0 - i * 2.1
		for sd in [-1.0, 1.0]:
			var x: float = sd * (17.0 + rand(-2.0, 3.0) - maxf(0.0, -z) * 0.12)
			prop("spire", x, z, {"h": rand(6.0, 12.0), "w": rand(2.0, 3.0), "c": [0x3a3036, 0x342a30, 0x423640][ri(0, 2)]})
			col_c(x, z, 2.2)
			AV.c.append([x, z, 3.5])
	for i in 9:
		var x := -13.0 + i * 3.25
		prop("spire", x, -32.0 + rand(-1.0, 1.0), {"h": rand(9.0, 13.0), "w": rand(2.2, 3.0), "c": 0x342a30})
		col_c(x, -32, 2.2)
	# The gate: two posts and a beam hung with white masks, a fire on each side.
	prop("maskgate", 0, 13, {"half": 3.4})
	for sd in [-1.0, 1.0]:
		col_c(sd * 3.4, 13, 0.5)
		AV.c.append([sd * 3.4, 13, 1.5])
		fire(sd * 5.2, 12)
	LABELS.append({"x": 0, "z": 13, "y": 6.6, "t": "无面堂", "c": Color("#ffd8c8"), "cal": true})
	# Red banners along the path.
	for q in [[-8.5, 5], [3.0, -5], [-4.8, -9]]:
		prop("flag", q[0], q[1], {"c": 0x9a2a2a})
		col_c(q[0], q[1], 0.3)
		AV.c.append([q[0], q[1], 1.2])
	# The stone hall at the top, purple fire at its door, and the iron cage beside it.
	house(0, -25.5, 16, 7, 0x4a4250, 0x221c28, 1, "无相殿")
	for sd in [-1.0, 1.0]:
		var tx: float = sd * 6.5
		prop("torch", tx, -19.5)
		col_c(tx, -19.5, 0.45)
		light(tx, -19.5, 4.1, 2.4, 0xc04aff, {"core": 2.5, "f": 12.0, "fa": 0.12})
		FIRES.append({"x": tx, "z": -19.5, "y": 4.0, "c": 0xc04aff})
	light(0, -21.9, 2.0, 4.5, 0xd872ff, {"a": 0.5, "core": 0.0, "f": 1.5})
	prop("cage", 10.6, -21.0, {"w": 3.0, "d": 2.4})
	col_b(10.6, -22.3, 1.6, 1.3)
	for q in [[0, 11, 3.5], [-4, -2, 3.2], [0, -12, 3.5], [0, 22, 3.0]]:
		light(q[0], q[1], 4.0, q[2], 0xff6a40, {"a": 0.35, "core": 0.0, "f": 2.0, "fa": 0.1})
	dead_trees(r, 14, 4, 15)
	rocks(r, 22, 5, 16, 0x4a3e44)
	grass(r, 120, 3, 16, [0x5a4a40, 0x6a5444, 0x4e3e3a], 0.9)
	# Beyond the cliffs: more rock, fading into the dark.
	scatter(r, 60, 20, 48, 1.0, func(x, z, _k):
		if absf(x) > 19.0 or z < -33.0:
			prop("spire", x, z, {"h": rand(7.0, 13.0), "w": rand(2.0, 3.0), "c": 0x2a2228}))
	rocks(r, 30, 34, 48, 0x2a2428)

## 华山论剑台: a stone platform on a ridge, cliffs behind it and nothing but cloud beyond.
func build_huashan(r: Callable) -> void:
	path(-32, 0, -12, 0, 3.4, 0xb4bcc0)
	path(-12, 0, -6, -4, 3.0, 0xb4bcc0)
	shape_rect(0, -8, 11, 8.5, 0xb8c0c4, 1)
	shape_rect(0, -8, 9.6, 7.1, 0xa8b2b8, 1)
	shape_ell(0, -8, 3.2, 2.6, 0xc8d0d4, 1)
	AV.c.append_array([[0, -8, 14], [0, -24, 9]])
	prop("arch", -13, 0, {"ang": PI / 2, "half": 2.8})
	for sd in [-1, 1]:
		col_c(-13, sd * 2.8, 0.45)
	LABELS.append({"x": -13, "z": 0, "y": 5.2, "t": "华山", "c": Color("#eaf4ff"), "cal": true})
	house(0, -25, 12, 6, 0xe8ecf0, 0x3a4a5a, 1, "华山派")
	for q in [[-11, -16.5], [11, -16.5], [-11, 0.5], [11, 0.5]]:
		prop("pillar", q[0], q[1], {"c": 0x8a949c, "h": 3.2})
		col_c(q[0], q[1], 0.5)
		prop("flag", q[0] + (1.2 if q[0] > 0 else -1.2), q[1], {"c": 0x3a5a8a})
	stele(8.5, -15.5, 1.5, 0.2)
	LABELS.append({"x": 8.5, "z": -15.5, "y": 3.6, "t": "论剑", "c": Color("#eaf4ff"), "cal": true, "small": true})
	prop("rack", -8.5, -15.6, {"n": 4, "kind": "spear", "pole": 0xc8ccd0})
	col_c(-8.5, -15.6, 0.8)
	for q in [[-5, -1.5], [5, -1.5]]:
		prop("slantern", q[0], q[1])
		light(q[0], q[1], 1.45, 1.2, 0xffe0a0, {"core": 1.5, "f": 4.0})
		col_c(q[0], q[1], 0.45)
	# the ridge: bare rock teeth along the far side, the drop beyond them
	for i in 26:
		var a := -2.7 + i * 0.165
		var d := 27.0 + rand(-1.5, 2.5)
		var x := cos(a) * d * 1.1
		var z := sin(a) * d - 4.0
		if absf(z) < 4.0 and x < 0:
			continue
		prop("spire", x, z, {"h": rand(5.0, 10.0), "w": rand(1.8, 2.8), "c": [0x7a868e, 0x6c7880, 0x8a949a][ri(0, 2)]})
		col_c(x, z, 2.0)
		AV.c.append([x, z, 3.0])
	pines(r, 46, 14, 46)
	rocks(r, 26, 9, 44, 0x8a949a)
	grass(r, 260, 3, 44, [0x7a8a6a, 0x8a9a78, 0x6a7a62], 0.9)

## 丐帮破庙: a tumbledown earth-god shrine, the beggars' fire and tents in front of it.
func build_beggar(r: Callable) -> void:
	path(0, -32, -11, -22, 3.0, 0xa08a60)
	path(-11, -22, -11, -5, 3.0, 0xa08a60)
	path(-11, -5, -2, 1, 3.0, 0xa08a60)
	path(2, 2, 13, 13, 2.6, 0x98825a)
	shape_ell(0, 1.5, 8.0, 5.0, 0x9a8660, 1)
	AV.c.append_array([[0, 1, 9], [13, 13, 6]])
	house(0, -9.5, 14, 7, 0x9a8468, 0x4a3a2a, 1, "土地庙")
	fire(4.5, 2.5)
	tent(-17, 4, 0x7a6a4a); tent(14, -2, 0x6a5a40)
	prop("well", -5, 9)
	col_c(-5, 9, 1.1)
	crates([[-5.2, -4.6], [-6.1, -4.9], [7.2, -4.8]])
	for q in [[6.2, -4.6], [-3.9, -4.8], [10.5, 4.5]]:
		prop("barrel", q[0], q[1])
		col_c(q[0], q[1], 0.5)
	for q in [[6.6, 4.4], [2.4, 5.0]]:
		prop("log", q[0], q[1], {"h": 0.9})
		col_c(q[0], q[1], 0.35)
	for q in [[-13.5, -20], [-8.5, -20]]:
		prop("flag", q[0], q[1], {"c": 0x8a6a3a})
		col_c(q[0], q[1], 0.3)
	LABELS.append({"x": -11, "z": -20, "y": 5.0, "t": "丐帮", "c": Color("#ffe8b8"), "cal": true})
	dead_trees(r, 12, 12, 30)
	round_trees(r, 50, 14, 48, [0xc89a3a, 0xb8802a, 0xd8b048, 0x9a8a3a], 0x5a4030)
	rocks(r, 14, 9, 42, 0x8a8068)
	grass(r, 420, 3, 46, [0xa89a52, 0xb8a85a, 0x8a8446])

## 唐家堡: a walled yard of dark halls. Torches line the way in; practice figures and
## weapon racks stand about the court where the puppet trial is fought.
func build_tang(r: Callable) -> void:
	path(0, 32, 0, 4, 3.2, 0x4a4658)
	shape_rect(0, -6, 11, 9, 0x4a465a, 1)
	shape_rect(0, -6, 9.6, 7.6, 0x403c50, 1)
	AV.c.append_array([[0, -6, 14], [0, -22, 10]])
	prop("arch", 0, 14, {"ang": 0.0, "half": 3.0})
	for sd in [-1, 1]:
		col_c(sd * 3.0, 14, 0.45)
	LABELS.append({"x": 0, "z": 14, "y": 5.2, "t": "唐门", "c": Color("#e8d0ff"), "cal": true})
	house(0, -22, 16, 7, 0x443a56, 0x1e1a2a, 1, "千机堂")
	house(-17, -8, 8, 6, 0x3a3448, 0x1c1a26, 1); house(17, -8, 8, 6, 0x3a3448, 0x1c1a26, 1)
	for q in [[-3.6, 24], [3.6, 24], [-3.6, 8], [3.6, 8], [-10.5, -14.5], [10.5, -14.5]]:
		prop("torch", q[0], q[1])
		col_c(q[0], q[1], 0.45)
		light(q[0], q[1], 4.1, 2.4, 0xb070ff, {"core": 2.5, "f": 12.0, "fa": 0.12})
		FIRES.append({"x": q[0], "z": q[1], "y": 4.0, "c": 0xb070ff})
	for q in [[-9, 1.5], [9, 1.5], [-9.5, -6], [9.5, -6]]:
		prop("dummy", q[0], q[1])
		col_c(q[0], q[1], 0.35)
	prop("rack", -6, -14.6, {"n": 4, "kind": "blade", "pole": 0x2a2a34})
	col_c(-6, -14.6, 0.9)
	prop("rack", 6, -14.6, {"n": 4, "kind": "spear", "pole": 0x2a2a34})
	col_c(6, -14.6, 0.9)
	crates([[13, 3], [13.9, 3.4], [-13, 4]])
	for q in [[0, -6, 4.5], [0, 18, 3.5]]:
		light(q[0], q[1], 4.0, q[2], 0x9a6aff, {"a": 0.3, "core": 0.0, "f": 2.0, "fa": 0.1})
	bamboo(r, 22, 18, 46)
	round_trees(r, 40, 16, 46, [0x2a3a4a, 0x34405a, 0x283848, 0x3a3458], 0x2a2630)
	rocks(r, 14, 12, 42, 0x4a4856)
	grass(r, 300, 3, 46, [0x3a4450, 0x444a5c, 0x343c4a], 1.0)

## 昆仑雪岭: snow, ice and a stone hut. The old master stands on a sheet of bare ice.
func build_kunlun(r: Callable) -> void:
	path(32, 0, 6, -3, 3.2, 0xc4d0dc)
	path(6, -3, -2, -8, 3.0, 0xc4d0dc)
	shape_ell(-4, -11, 8.5, 6.0, 0xc2dcee, 1)
	shape_ell(-4, -11, 6.8, 4.6, 0xd4eaf6, 1)
	shape_ell(10, 13, 5.5, 3.6, 0xa8d0e8, 1)
	shape_ell(10, 13, 4.2, 2.6, 0xc4e4f4, 1)
	AV.c.append_array([[-4, -11, 10], [10, 13, 6.5], [-16, -22, 7]])
	house(-16, -22, 9, 5.5, 0xdfe6ee, 0x6a7a8a, 1, "昆仑派")
	for q in [[-13, -9, 1.3], [5.5, -15.5, 1.0], [-10, -3, 0.8], [15.5, 9, 1.1], [5, 15.5, 0.9], [-20, 6, 1.2], [18, -12, 1.0]]:
		prop("crystal", q[0], q[1], {"c": 0xbfe8ff, "s": q[2]})
		col_c(q[0], q[1], 0.9 * q[2])
		AV.c.append([q[0], q[1], 1.6])
		light(q[0], q[1], 1.0, 1.8, 0xbfe8ff, {"a": 0.35, "core": 0.6, "f": 1.5, "fa": 0.1})
	for q in [[8, -1], [0, -4.5]]:
		prop("slantern", q[0], q[1])
		light(q[0], q[1], 1.45, 1.2, 0xffe0a0, {"core": 1.5, "f": 4.0})
		col_c(q[0], q[1], 0.45)
	# the high wall of the range to the north and west
	for i in 24:
		var a := 2.3 + i * 0.16
		var d := 28.0 + rand(-1.5, 2.5)
		var x := cos(a) * d * 1.1
		var z := sin(a) * d
		prop("spire", x, z, {"h": rand(7.0, 13.0), "w": rand(2.2, 3.2), "c": [0xd0dae4, 0xbcc8d6, 0xe0e8f0][ri(0, 2)]})
		col_c(x, z, 2.2)
		AV.c.append([x, z, 3.2])
	scatter(r, 50, 12, 46, 1, func(x, z, _k):
		var s := rand(0.9, 1.6)
		prop("pine", x, z, {"s": s, "c": [0xcfe0e0, 0xb8d0d0, 0x9cbcb8, 0xe0ecec][ri(0, 3)]})
		if hyp(x, z) < AR + 1:
			col_c(x, z, 0.5 * s))
	rocks(r, 26, 8, 44, 0xc0ccd8)
	grass(r, 120, 3, 44, [0xc8d8e0, 0xb0c4d0, 0xdce8f0], 0.8)

# ---- loading an area ----------------------------------------------------------------
func unload() -> void:
	for tk in ["spar", "hua", "gb", "tm", "kl"]:      # a trial left half way starts over
		if G.S.f.get(tk) == 1:
			G.S.f[tk] = 0
	for c in ents.get_children():
		c.queue_free()
	for c in area_root.get_children():
		c.queue_free()
	P.orb = null
	ways.forget()
	COL = []; NPCS = []; GATES = []; TRIG = []; SPAWNS = []; CLOUDS = []; HAZ = []; EN = []; ALL = EN; coming = []; PROJ = []; TELE = []; ORBS = []; LOOT = []; FIRES = []
	CHEST = null; depth_boss = null; chief = null
	pillars = []; again = null
	LIGHTS = []; LABELS = []; SHAPES = []; TALL = []; TUFTS = []; DELAY = []
	AV = {"c": [], "seg": []}
	fight = null
	pending_dlg = null
	fx_lo.clear_all()
	fx_hi.clear_all()
	fx_cel.clear_all()
	fx_sp.clear_all()
	player_ch = null
	if G.U:
		G.U.boss_bar(null)

func load_area(id: String, from = null, peek := false) -> void:
	if from == null:
		guide.stop()                # not by road: a new start, or back from a fall
	flush_loot()
	locked = null
	mark = null
	post = null
	var co := Coop.on          # 同道共战: the place is only a battlefield
	if co:
		peek = true
	else:
		G.S.f["v_" + id] = 1
	if G.U:
		G.U.upd_wbtn()
	unload()
	var A: Dictionary = Pvp.AREA if id == Pvp.MAP else D.AREAS[id]
	AREA = A
	AREA_ID = id
	if not peek:
		G.S.area = id
	modul.color = Saga.tint(air(id), id)
	var r := rng(909 if id == Pvp.MAP else [11, 22, 33, 44, 55, 66, 77, 88, 99, 110, 121, 132, 143, 154][D.AREA_ORDER.find(id)])
	if id == Pvp.MAP:
		coop.pv.build(r)
	else:
		call("build_" + id, r)
		landmark = preload("res://scripts/landmark.gd").new()
		landmark.place(id)
		ents.add_child(landmark)
		TALL.append(landmark)
	for ex in A.exits:
		if not co:
			gate(ex)
	_make_ground(A)
	glow.set_area(id, A)
	for d in ([] if co else A.get("npcs", [])):
		var key: String = id + ".npc." + d.id + ".cond"
		if D.cond(key):
			npc(d)
	for t in ([] if co else A.get("trig", [])):
		var o: Dictionary = t.duplicate()
		o.armed = true
		TRIG.append(o)
	var si := 0
	for s in ([] if co else A.get("spawns", [])):
		var o: Dictionary = s.duplicate()
		o.done = false
		o.ck = D.spawn_key(id, si)
		SPAWNS.append(o)
		si += 1
	if not co and not peek:
		SPAWNS.append_array(Wilds.groups(id, SPAWNS, Wilds.enter(id)))
	rebuild_player()
	var sx: float = A.start[0]
	var sz: float = A.start[1]
	if from != null:
		for ex in A.exits:
			if ex.to == from:
				var d := hyp(ex.x, ex.z)
				sx = ex.x - ex.x / d * 5
				sz = ex.z - ex.z / d * 5
	if from == "inn":
		sx = -10.0
		sz = -2.0
	if not peek:
		Saga.place(id, sx, sz)
	trial_n = 0
	modul.color = Saga.tint(air(id), id)
	P.shield = 0.0
	CINE = null
	CAMX = null
	CAMF.on = 0
	cam_w = 0.0
	P.x = sx; P.z = sz
	P.face = atan2(-sx, -sz)
	P.kx = 0.0; P.kz = 0.0; P.roll = 0.0; P.dash = null; P.cast = null; P.atk = -1; P.dead = false
	_sync_p()
	cam_snap = true
	A_music_reset()
	if not peek:
		if G.U:
			G.U.banner(A.name, trial_sub() if id == "cave" else A.sub)
		G.save()

func A_music_reset() -> void:
	pass

func rebuild_player() -> void:
	if player_ch and is_instance_valid(player_ch):
		player_ch.queue_free()
	player_ch = Node2D.new()
	player_ch.set_script(Chara)
	ents.add_child(player_ch)
	player_ch.setup(G.player_look())
	_sync_p()

func _make_ground(A: Dictionary) -> void:
	for c in area_root.get_children():
		c.queue_free()
	ground = ColorRect.new()
	var half := 82.0 * U
	ground.position = Vector2(-half, -half)
	ground.size = Vector2(half * 2, half * 2)
	var m := ShaderMaterial.new()
	m.shader = GROUND
	m.set_shader_parameter("c0", D.col(A.ground))
	m.set_shader_parameter("c1", D.col(A.edge))
	m.set_shader_parameter("snow", 1.0 if Prop.pale(D.col(A.ground)) else 0.0)
	m.set_shader_parameter("ink", 1.0 if G.S.get("ink", true) != false else 0.0)
	m.set_shader_parameter("ar", AR)
	m.set_shader_parameter("origin", Vector2(-half, -half))
	m.set_shader_parameter("size", Vector2(half * 2, half * 2))
	var sa := PackedVector4Array()
	var sb := PackedVector4Array()
	var sc := PackedVector2Array()
	for s in SHAPES.slice(0, 48):
		sa.append(s[0])
		var c: Color = s[1]
		sb.append(Vector4(c.r, c.g, c.b, s[2]))
		sc.append(s[3])
	while sa.size() < 48:
		sa.append(Vector4.ZERO); sb.append(Vector4.ZERO); sc.append(Vector2.ZERO)
	m.set_shader_parameter("n", mini(48, SHAPES.size()))
	m.set_shader_parameter("sa", sa)
	m.set_shader_parameter("sb", sb)
	m.set_shader_parameter("sc", sc)
	ground.material = m
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area_root.add_child(ground)
	decor = Node2D.new()
	area_root.add_child(decor)
	decor.draw.connect(_draw_decor.bind(decor))
	decor.queue_redraw()

func _draw_decor(layer: Node2D) -> void:
	# Two area changes in one frame can leave a pending draw on the old node.
	if layer != decor or layer.is_queued_for_deletion():
		return
	for q in TUFTS:
		var p := Vector2(q[0] * U, q[1] * U)
		var c: Color = q[3]
		if q[2] < 0:
			# a little flower: four petals round a yellow eye
			decor.draw_line(p + Vector2(0, 1), p + Vector2(0, 3.5), Color(0.3, 0.5, 0.25), 1)
			for i in 4:
				decor.draw_circle(p + Vector2(cos(i * PI / 2) * 1.1, sin(i * PI / 2) * 0.9), 1.0, c)
			decor.draw_circle(p, 0.6, Color(1.0, 0.88, 0.4))
			continue
		var h = 2.0 + q[2] * 3.0
		decor.draw_line(p, p + Vector2(-2, -h * 0.7), c.darkened(0.15), 1)
		decor.draw_line(p, p + Vector2(0, -h), c, 1)
		decor.draw_line(p, p + Vector2(2, -h * 0.75), c.lightened(0.1), 1)

# ---- fights -------------------------------------------------------------------------------
func start_fight(o: Dictionary) -> void:
	for id in o.get("hide", []):
		remove_npc(id)
	var list := []
	var cx: float = o.get("x", P.x) if o.get("x") != null else P.x
	var cz: float = o.get("z", P.z) if o.get("z") != null else P.z
	var ks: Array = o.ks
	for i in ks.size():
		var k: String = ks[i]
		var a := float(i) / ks.size() * TAU + 0.4
		var d := 0.0 if (i == 0 and D.ED[k].get("boss")) else rand(3, 5)
		list.append(spawn_enemy(k, cx + cos(a) * d, cz + sin(a) * d, {"spar": o.get("spar"), "elite": i == 0 and o.get("elite", false)}))
	fight = {"list": list, "onClear": o.get("onClear"), "spar": o.get("spar"), "onFail": o.get("onFail")}
	again = null
	for e in list:
		if e.d.get("boss"):
			fight.boss = e
			if G.U:
				G.U.boss_bar(e)
			if e.long:
				raise_pillars(cx, cz)
				again = {"o": o, "x": cx, "z": cz, "list": list}
			if not o.get("spar"):
				boss_intro(e, o.get("anew", false))
			break
	shake(0.3)

## 再战: the boss the hero fell to stands there again at once, whole, and so does the hero. No way
## back to walk, nothing to hear twice.
func rematch() -> bool:
	if again == null or Coop.on:
		return false
	var was: Dictionary = again
	for e in was.list:
		if not e.dead:
			kill_enemy(e, true)
	HAZ.clear()
	CLOUDS.clear()
	DELAY.clear()
	TELE.clear()
	PROJ.clear()
	pending_dlg = null
	fight = null
	slowT = 0.0
	var side := Vector2(P.x - was.x, P.z - was.z)
	side = side.normalized() if side.length() > 0.5 else Vector2(0, 1)
	var at: Vector2 = ways.open_spot(was.x + side.x * 5.0, was.z + side.y * 5.0)
	reset_player()
	P.x = at.x
	P.z = at.y
	P.face = atan2(was.x - at.x, was.z - at.y)
	P.inv = 1.0
	player_ch.dead = 0.0
	player_ch.act = null
	start_fight(was.o.merged({"x": was.x, "z": was.z, "anew": true}, true))
	return true

func boss_intro(b: Dictionary, anew := false) -> void:
	if G.S.get("cine", true) and not anew:
		if G.U:
			G.U.boss_card(b.d.n)
		CINE = {"t": 0.0, "d": 1.9, "e": b}
	b.cd = maxf(b.cd, 2.2)
	if fight != null:       # a shade in the cave belongs to no story fight
		for e in fight.list:
			e.cd = maxf(e.cd, 1.6)
	if not anew:
		slowmo(1.5, 0.35)
	sfx("warn")
	shake(0.4)

func kill_enemy_ext(e: Dictionary, quiet: bool) -> void:
	kill_enemy(e, quiet)

# ---- talking, gates, triggers ---------------------------------------------------------------
func try_talk() -> void:
	if talk_target and G.U and G.U.dl == null:
		var n: Dictionary = talk_target
		n.face = atan2(P.x - n.x, P.z - n.z)
		n.ch.face = n.face
		P.face = atan2(n.x - P.x, n.z - P.z)
		_sync_p()
		CAMF.on = 1
		CAMF.x = (P.x + n.x) / 2
		CAMF.z = (P.z + n.z) / 2
		G.U.open_dlg(n.dlg)
		sfx("ui")

func npc_marked(n: Dictionary) -> bool:
	return n.get("mark_on", false) or (D.has_cond(AREA_ID + ".npc." + n.id + ".mark") and D.cond(AREA_ID + ".npc." + n.id + ".mark"))

## Foes of one group do not all step out in the same frame: a whole group at once shows as
## a hitch. `group` is its spawn point, or {}.
const COME := 0.07
var coming: Array = []
var _come_t := 0.0

func come(k: String, x: float, z: float, o: Dictionary, group := {}) -> void:
	coming.append([k, x, z, o, group])
	if not group.is_empty():
		group.due = int(group.get("due", 0)) + 1

func _come_tick(dt: float) -> void:
	_come_t -= dt
	if coming.is_empty() or _come_t > 0.0:
		return
	_come_t = COME
	var c: Array = coming.pop_front()
	var e: Dictionary = spawn_enemy(c[0], c[1], c[2], c[3])
	if not c[4].is_empty():
		c[4].due -= 1
		c[4].mobs.append(e)

func upd_world(dt: float) -> void:
	_come_tick(dt)
	near = 0
	for e in EN:
		if not e.dead and not is_post(e) and hyp(e.x - P.x, e.z - P.z) < 15:
			near += 1
	for s in SPAWNS:
		if s.done and s.has("again"):
			# Training cave: once a group is beaten, a new one comes after a short rest.
			var left := 0
			for e in s.get("mobs", []):
				if not e.dead:
					left += 1
			if left == 0 and int(s.get("due", 0)) == 0:
				if not s.has("wait") and s.has("mul"):
					_trial_clear(s.x, s.z, s.get("held", false))
				s.wait = float(s.get("wait", s.again)) - dt
				if s.wait <= 0.0:
					s.done = false
					s.erase("wait")
		if s.done or (s.ck != "" and not D.cond(s.ck)):
			continue
		if hyp(s.x - P.x, s.z - P.z) < 14:
			var out := EN.reduce(func(n, e): return n if e.dead or is_post(e) else n + 1, 0) as int
			if out > 0 and out + coming.size() + s.ks.size() + 1 > Wilds.crowd():
				continue             # enough are out already: they come when there is room
			s.done = true
			var eli := randf() < float(s.get("elite", G.elite_rate()))
			var keeper: bool = s.has("mul") and AREA_ID == "cave" and trial_n % TRIAL_STEP == TRIAL_STEP - 1 and depth_boss == null
			s.held = keeper
			if s.has("mul"):
				eli = randf() < float(s.get("elite", G.elite_rate())) + 0.03 * trial_n
			var ks: Array = s.ks.duplicate()
			if AREA_ID == "cave" and depth_i() > 0:
				var at := randi()
				for i in ks.size():
					ks[i] = DEPTH_FOES[depth_i()][(at + i) % 4]
			var whole := ks.size()
			if whole >= 3:
				ks.remove_at(1)      # foes are far tougher now: lesser men take his place
			var opts := {}
			if s.has("mul"):
				# Cave enemies keep pace with the hero, so the cave stays worth fighting in.
				var lv := float(G.S.lv) - 1.0
				var mul: float = s.mul
				opts = {"hp_mul": mul * (1.0 + lv * 0.12) * (1.0 + 0.07 * trial_n), "dmg_mul": (0.85 + mul * 0.15) * (1.0 + lv * 0.06) * (1.0 + 0.03 * trial_n),
					"xp_mul": mul * (1.0 + lv * 0.1) * (1.0 + 0.05 * trial_n), "pages": float(s.get("pages", D.PAGE_RATE))}
			s.mobs = []
			if keeper:
				s.mobs.append(_spawn_depth_boss(s))
				ks = ks.slice(0, 1)
				eli = false
			var less: Array = [] if keeper else Wilds.followers(ks, whole)
			for i in ks.size():
				var k: String = ks[i]
				var a := float(i) / (ks.size() + less.size()) * TAU
				var o: Dictionary = opts.duplicate()
				o.elite = eli and i == 0 and not D.ED[k].get("boss") and not D.ED[k].get("scorp")
				if i == 0 and s.has("chief"):
					o = Wilds.chief_opts(s.chief)
				if i == 0:
					s.mobs.append(spawn_enemy(k, s.x + cos(a) * 2.5, s.z + sin(a) * 2.5, o))
				else:
					come(k, s.x + cos(a) * 2.5, s.z + sin(a) * 2.5, o, s)
				if i == 0 and s.has("chief"):
					chief = s.mobs[-1]
					sfx("warn")
			for i in less.size():
				var a := float(ks.size() + i) / (ks.size() + less.size()) * TAU
				come(less[i], s.x + cos(a) * 3.0, s.z + sin(a) * 3.0, Wilds.minor(opts), s)
			shake(0.15)
	_chief_bar()
	for t in TRIG:
		var d := hyp(t.x - P.x, t.z - P.z)
		if not t.armed:
			if d > t.r + 2:
				t.armed = true
			continue
		if d < t.r and fight == null and D.cond(AREA_ID + ".trig." + t.key):
			t.armed = false
			G.U.open_dlg(t.key)
	talk_target = null
	var bd := 2.8
	for n in NPCS:
		var d := hyp(n.x - P.x, n.z - P.z)
		if d < bd:
			bd = d
			talk_target = n
	gate_cd -= dt
	for g in GATES:
		if hyp(g.x - P.x, g.z - P.z) < 2.3 and not transit:
			var key: String = AREA_ID + ".exit." + g.to
			if D.has_cond(key) and not D.cond(key):
				if gate_cd <= 0:
					toast(D.exit_msg(AREA_ID, g.to), 3)
					gate_cd = 3.0
				var d := hyp(g.x, g.z)
				P.x -= g.x / d * 0.5
				P.z -= g.z / d * 0.5
			else:
				go_area(g.to)
	upd_loot(dt)
	if AREA_ID == "cave":
		_upd_cave(dt)
	for i in range(ORBS.size() - 1, -1, -1):
		var o: Dictionary = ORBS[i]
		o.t += dt
		var d := hyp(P.x - o.x, P.z - o.z)
		if d < 3.5:
			o.x += (P.x - o.x) * dt * 6
			o.z += (P.z - o.z) * dt * 6
		if d < 1 or o.t > 20:
			if d < 1:
				G.S.hp = minf(G.S.mhp, G.S.hp + 18)
				G.S.qi = minf(G.S.mqi, G.S.qi + 10)
				num(P.x, 2, P.z, "+18", "h")
				sfx("coin")
				burst(P.x, 1, P.z, 10, 0x6aff9a, 3, {"life": 0.5, "gr": 2})
			ORBS.remove_at(i)
	for fi in FIRES:
		if randf() < dt * 10:
			burst(fi.x, fi.y + 0.4, fi.z, 1, fi.c, 1, {"life": 0.6, "gr": 3, "sx": 0.2})
	for c in fx_lo.items:
		if c.get("follow"):
			c.x = P.x
			c.z = P.z
			c.rot = c.get("rot", 0.0) - (0.05 + (1.0 - c.l / c.m) * 0.12)

func go_area(to: String) -> void:
	transit = true
	IN.jx = 0.0
	IN.jy = 0.0
	if G.U:
		G.U.fade(1.0)
	get_tree().create_timer(0.38).timeout.connect(func():
		var from: String = G.S.area
		G.S.from = from
		load_area(to, from)
		if DisplayServer.get_name() != "headless":
			# the new place is drawn once or twice in the dark, so its first slow frames are not seen
			for i in 3:
				await get_tree().process_frame
		if G.U:
			G.U.fade(0.0)
		transit = false)

# ---- camera -----------------------------------------------------------------------------------
func upd_cam(rdt: float) -> void:
	var on: Dictionary = P
	if cam_watch != null:
		if cam_watch.get("dead", false):
			cam_watch = null
		else:
			on = cam_watch
	var tgt := Vector2(on.x * U, (on.z - (0.6 if portrait else 0.3)) * U)
	if locked != null and not locked.dead:
		var toward := Vector2(locked.x - P.x, locked.z - P.z)
		tgt += toward.limit_length(10.0) * U * 0.38
	cam_punch = maxf(0, cam_punch - rdt * 3.2)
	if cam_snap:
		cam.position = tgt
		cam_snap = false
	else:
		cam.position = cam.position.lerp(tgt, 1.0 - exp(-rdt * (6 + cam_punch * 14)))
	trauma = maxf(0, trauma - rdt * 1.6)
	var s := trauma * trauma * 0.7 * U
	var fx = null
	var fz = null
	var wt := 0.0
	var zk := 0.35
	var rot_to := 0.0
	var rate := 4.0
	if CINE != null:
		CINE.t += rdt
		var e: Dictionary = CINE.e
		fx = e.x
		fz = e.z
		wt = 1.0 if CINE.t < CINE.d - 0.4 else maxf(0, (CINE.d - CINE.t) / 0.4)
		if CINE.t >= CINE.d or e.dead:
			CINE = null
			if G.U:
				G.U.boss_card_off()
	elif CAMX != null:
		CAMX.t += rdt
		fx = CAMX.x
		fz = CAMX.z
		wt = 1.0 if CAMX.t < CAMX.d - 0.18 else 0.0
		zk = float(CAMX.zoom) - 1.0
		rot_to = float(CAMX.rot) * wt
		rate = 14.0
		if CAMX.t >= CAMX.d:
			CAMX = null
	elif CAMF.on and G.U and G.U.state == "play":
		fx = CAMF.x
		fz = CAMF.z
		wt = 1.0
	cam_w += (wt - cam_w) * (1.0 - exp(-rdt * rate))
	cam.rotation = lerpf(cam.rotation, rot_to, 1.0 - exp(-rdt * 12.0))
	cam_zk = lerpf(cam_zk, zk, 1.0 - exp(-rdt * 10.0)) if cam_w > 0.01 else zk
	if fx != null:
		cam_wx = fx
		cam_wz = fz
	var zoom := ZB * (1.0 + cam_punch * 0.06)
	if Coop.pvp:
		# 门派争锋 is watched from further off: near, middle or far, as the player chose
		pv_zoom = lerpf(pv_zoom, Pvp.VIEW_Z[clampi(int(G.S.get("pvz", 1)), 0, 2)], 1.0 - exp(-rdt * 8.0))
		zoom *= pv_zoom
	elif Coop.on:
		zoom *= COOP_ZOOM
	var off := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * s
	if cam_w > 0.002:
		var k := cam_w * cam_w * (3 - 2 * cam_w)
		off += (Vector2(cam_wx * U, cam_wz * U) - cam.position) * k
		zoom *= 1.0 + cam_zk * k
	cam.offset = off
	cam.zoom = Vector2(zoom, zoom) * vp_f

## where a world point shows on the interface layer
func to_screen(x: float, y: float, z: float) -> Vector2:
	var wp := Vector2(x * U, (z - y * 0.75) * U)
	var c := cam.get_screen_center_position()
	var sz := get_viewport().get_visible_rect().size
	return (wp - c) * cam.zoom.x / vp_f + sz * 0.5

# ---- input -----------------------------------------------------------------------------------
const KEYMAP := {KEY_H: "salve", KEY_J: "atk", KEY_K: "dodge", KEY_SPACE: "dodge", KEY_U: 0, KEY_I: 1, KEY_O: 2, KEY_L: 3, KEY_E: "talk", KEY_Q: "wep", KEY_R: "lock"}

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey:
		if G.U and G.U.binding != KEY_NONE and ev.pressed and not ev.echo:
			G.U.capture_key(ev.keycode)
			get_viewport().set_input_as_handled()
			return
		var k: int = G.logical(ev.keycode)
		if ev.pressed and not ev.echo:
			if k == KEY_F3:
				profile = not profile
				_frame_ms.clear()
				_stamp = 0
				return
			if G.U and G.U.key(k):
				get_viewport().set_input_as_handled()
				return
		IN.keys[k] = ev.pressed
		if not ev.pressed:
			if k == KEY_J:
				IN.atkHeld = false
			elif KEYMAP.get(k) is int:
				IN.skHeld.erase(KEYMAP[k])
		if not G.U or G.U.state != "play" or G.U.dl != null:
			return
		if ev.pressed and not ev.echo:
			var a = KEYMAP.get(k)
			if a == null:
				return
			if a is int:
				IN.skP = a
				IN.skHeld[a] = true
			elif a == "atk":
				IN.atkP = true
				IN.atkHeld = true
			elif a == "dodge":
				IN.dodgeP = true
			elif a == "salve":
				use_salve()
			elif a == "talk":
				try_talk()
			elif a == "wep":
				G.U.cycle_wep()
			elif a == "lock":
				toggle_lock()

# ---- game flow -----------------------------------------------------------------------------
func new_game() -> void:
	if Coop.on:
		return
	var previous := G.S
	G.S = G.fresh()
	for key in ["snd", "mus", "vib", "blood", "shake", "flashes", "cine", "large_text", "layout", "weather", "ink", "diff"]:
		if previous.has(key):
			G.S[key] = previous[key]
	Saga.roll()
	P.cd = {}
	if G.U:
		G.U.build_skills()
	load_area("town")
	G.later(0.7, func(): G.U.open_dlg("intro"))

## 再入江湖: the same road again, with what was learned on the last.
func new_game_plus() -> void:
	var next: Dictionary = G.plus_state()
	if Coop.on or next.is_empty():
		return
	G.S = next
	G.recalc()
	G.heal_full()
	Saga.roll()
	var m: Dictionary = Saga.rec()
	if G.ng() > int(m.get("ng", 0)):
		m["ng"] = G.ng()
		Saga.save_meta()
	P.cd = {}
	if G.U:
		G.U.build_skills()
	load_area("town")
	G.later(0.7, func(): G.U.open_dlg("intro"))
	if G.U:
		G.U.banner("再入江湖", "第 %d 次 · 武学装备如故，江湖更险" % (G.ng() + 1))

func start_game(cont: bool) -> void:
	sfx("ui")
	if cont:
		G.U.build_skills()
		load_area("town" if (G.S.area == "valley" and not G.S.f.get("vboss")) else G.S.area)
	else:
		new_game()

## Back to the title screen from play. The story is saved first; a 同道共战
## room is left, which reads the saved story back.
func to_title() -> void:
	if Coop.on:
		coop.leave()
	elif coop:
		coop.close()
	G.U.close_menu()
	flush_loot()
	G.save()
	if G.U.dl != null:
		G.U.close_dlg()
	G.U.show_title()

func retry() -> void:
	G.heal_full()
	G.S.silver = int(floor(G.S.silver * 0.9))
	if rematch():
		return
	var fr = G.S.get("from")
	load_area(G.S.area, fr if fr != null and fr != G.S.area else null)
	toast("调匀气息，再来一次。", 2.4)

func revive() -> void:
	G.heal_full()
	G.S.silver = int(floor(G.S.silver * 0.8))
	load_area("town", "inn")
	toast("钱掌柜：客官命大，好好歇着吧。", 3)

## 同道共战: into the arena, healed, with every art ready.
func coop_play(map: String) -> void:
	G.U.hide_ov()
	G.U.close_dlg()
	G.coop_fresh()
	rebuild_player()
	P.cd = {}
	P.dead = false
	P.exe = null
	G.U.build_skills()
	load_area(map)
	coop.arena_ready()
	if not Coop.pvp:
		G.U.banner(str(D.AREAS[map].name), "同道共战 · 共 %d 波" % Coop.WAVES)

## 同道共战 is over: the saved game comes back just as it was.
func coop_exit() -> void:
	G.U.hide_ov()
	reset_player()
	cam_watch = null
	var pvz := int(G.S.get("pvz", 1))      # the view chosen for 门派争锋 outlives the room, and so does the sect last played
	var pvsect := str(G.S.get("pvsect", ""))
	if FileAccess.file_exists(G.SAVE_PATH):
		G.load_save()
	else:
		G.S = G.fresh()
		G.recalc()
	if int(G.S.get("pvz", 1)) != pvz or str(G.S.get("pvsect", "")) != pvsect:
		G.S.pvz = pvz
		G.S.pvsect = pvsect
		if G.has_save:
			G.save()
	G.U.build_skills()
	if G.has_save:
		load_area("town" if (G.S.area == "valley" and not G.S.f.get("vboss")) else G.S.area)
	else:
		load_area("town", null, true)
		G.U.show_title()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED \
			or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if G.U and G.U.state != "title" and not P.get("dead", false):
			G.save()
		if what == NOTIFICATION_WM_CLOSE_REQUEST and not A.draining:
			await A.drain()
			get_tree().quit()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Android back (button or edge swipe) must never quit mid-game: it opens or closes the menu.
		if G.U and G.U.state != "title":
			G.U.key(KEY_ESCAPE)

# ---- the main loop ----------------------------------------------------------------------------
var _sky_t := 0.0
var _boon_t := 0.0

var profile := false
var profile_text := ""
var _frame_ms := PackedFloat32Array()
var _stamp := 0
var _sample_start := 0

func _profile() -> void:
	var stamp := Time.get_ticks_usec()
	if _stamp == 0:
		_sample_start = stamp
	else:
		_frame_ms.append((stamp - _stamp) / 1000.0)
	_stamp = stamp
	if stamp - _sample_start < 1000000:
		return
	_frame_ms.sort()
	var n := _frame_ms.size()
	profile_text = "%.0f FPS   p95 %.1f ms   %d%%   %d 人" % [
		n * 1000000.0 / (stamp - _sample_start), _frame_ms[ceili(n * 0.95) - 1], roundi(vp_q * 100), EN.size()]
	_frame_ms.clear()
	_sample_start = stamp

func _process(delta: float) -> void:
	if profile:
		_profile()
	if DisplayServer.window_get_size() != _win:
		_fit_vp()
	_adapt(delta)
	_ink_frame()
	var rdt := minf(0.05, delta)
	now += rdt
	var ts := 1.0
	if slowT > 0:
		slowT -= rdt
		ts = lerpf(1.0, slowS, slowT / 0.3) if slowT < 0.3 else slowS
	var dt := rdt * ts
	salve_cd -= rdt
	var st: String = G.U.state if G.U else "title"
	var run: bool = st == "play" and G.U.dl == null and not transit
	if Coop.on and not transit and st != "title":
		run = true                  # 同道共战: the fight goes on behind a menu
		if st != "play":
			IN.jx = 0.0
			IN.jy = 0.0
			IN.atkHeld = false
			IN.skHeld = {}
	if st == "title" or (st == "coop" and not Coop.on):
		_title_cam(rdt)
		upd_world_idle(rdt)
		fx_lo.step(rdt)
		fx_hi.step(rdt)
		fx_cel.step(rdt)
		fx_sp.step(rdt)
	else:
		if run and dt > 0:
			guide.tick(dt)
			upd_player(dt)
			FXK = 0.0
			upd_poison(dt)
			upd_orbs(dt)
			for i in range(ALL.size() - 1, -1, -1):
				if i >= ALL.size():
					continue
				var e: Dictionary = ALL[i]
				if upd_enemy(e, dt):
					if is_instance_valid(e.ch) and not e.has("keep_ch"):
						e.ch.queue_free()
					ALL.remove_at(i)
					if not is_same(ALL, EN):
						EN.erase(e)
			separate()
			upd_proj(dt)
			upd_delay(dt)
			upd_world(dt)
		elif not run and player_ch and not P.dead:
			player_ch.mv = 0.0
			player_ch.act = null
		if dt > 0:
			fx_lo.step(dt)
			fx_hi.step(dt)
			fx_cel.step(dt)
			fx_sp.step(dt)
			upd_ghosts(dt)
		impact_v = maxf(0, impact_v - rdt * 5)
		if P.dead and P.dt > 1.3 and st == "play" and not Coop.on:
			G.U.show_ov("dead")
		if run and not Coop.on:
			if Saga.tick(rdt):
				flash(0.3)
			_sky_t -= rdt
			if _sky_t <= 0 and AREA_ID != "":
				_sky_t = 1.0
				modul.color = modul.color.lerp(Saga.tint(air(AREA_ID), AREA_ID), 0.35)
			if Saga.boon_due() and fight == null and pending_dlg == null and near == 0 and not P.dead:
				_boon_t += rdt
				if _boon_t > 1.2:
					_boon_t = 0.0
					G.U.open_dlg("boon")
			else:
				_boon_t = 0.0
		if pending_dlg != null and G.U.dl == null and st == "play":
			pending_dlg.t -= rdt
			if pending_dlg.t <= 0:
				var k = pending_dlg.k
				pending_dlg = null
				if k:
					G.U.open_dlg(k)
		upd_cam(rdt)
	_occlusion()
	if G.save_t > 0:
		G.save_t -= rdt
		if G.save_t <= 0:
			G.save()
	var boss_on = fight != null and fight.get("boss") != null and not fight.get("spar")
	A.update(rdt, AREA, near > 0 or fight != null, boss_on)

func upd_world_idle(_dt: float) -> void:
	pass

func _title_cam(rdt: float) -> void:
	var a := now * 0.08
	cam.position = Vector2(sin(a) * 10 * U, cos(a) * 6 * U)
	cam.offset = Vector2.ZERO
	cam.zoom = Vector2(ZB, ZB) * vp_f

## trees and roofs between the camera and the hero turn see-through
func _occlusion() -> void:
	if not player_ch:
		return
	var pp := player_ch.position + Vector2(0, -12)
	for n in TALL:
		if not is_instance_valid(n):
			continue
		var behind: bool = n.position.y > player_ch.position.y and n.position.y - n.tall - 10 < pp.y and absf(n.position.x - pp.x) < 30 + n.p.get("w", 0.0) * U * 0.5
		var target := 0.45 if behind else 1.0
		n.modulate.a = lerpf(n.modulate.a, target, 0.2)

class_name Warmup
extends CanvasLayer
## 准备中: what a new player used to pay for with a stutter at each first blow, paid before the
## title instead. Behind this screen the world is drawn a piece at a time, every kind of foe,
## blow, art and status is shown once to the graphics card, and the picture quality is tried
## and set. The card keeps what it has worked out, so later starts pass through quickly.

const PAPER := Color("efe6d2")
const INK := Color("1d1814")
const SEAL := Color("a8321f")
## Seconds the preparing may take: the first time on a device, and after that.
const FIRST := 9.0 
const AGAIN := 4.0
const SAVE := "user://warm.cfg"

var main: Node
var first := true
var done := 0                     # steps taken, and how many there are
var steps: Array[Callable] = []
var spent := 0.0
var _bar: ColorRect
var _pct: Label
var _shown := 0.0
var _part := Vector2(0.0, 0.1)    # the stretch of the bar the present part fills
var _stage: Node3D
var _lamp: OmniLight3D

func _init() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	first = _key() != _known()

## What the prepared work is good for: this build of the game, on this graphics card.
static func _key() -> String:
	return "%s|%s|%s|%s" % [ProjectSettings.get_setting("application/config/version", ""), Engine.get_version_info()["string"],
		RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name()]

static func _known() -> String:
	var c := ConfigFile.new()
	return str(c.get_value("warm", "for", "")) if c.load(SAVE) == OK else ""

func _ready() -> void:
	var back := ColorRect.new()
	back.color = PAPER
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_STOP       # nothing behind it may be pressed
	add_child(back)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(mid)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	mid.add_child(v)
	var brush: Font = load("res://assets/fonts/MaShanZheng-Regular.ttf")
	v.add_child(_text("青川剑影", 92, INK, brush))
	v.add_child(_text("首次启动，正在备好招式与山水" if first else "准备中", 28, INK.lightened(0.2), brush))
	var bed := ColorRect.new()
	bed.color = Color(INK, 0.16)
	bed.custom_minimum_size = Vector2(440, 10)
	bed.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(bed)
	_bar = ColorRect.new()
	_bar.color = SEAL
	_bar.size = Vector2(0, 10)
	bed.add_child(_bar)
	_pct = _text("0%", 22, INK.lightened(0.3), brush)
	_pct.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	v.add_child(_pct)
	if first:
		v.add_child(_text("只需一次，往后会快得多", 20, INK.lightened(0.4), brush))

func _text(s: String, size: int, col: Color, f: Font) -> Label:
	var l := Label.new()
	l.text = Lang.t(s)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l

func _show(part: float) -> void:
	_shown = maxf(_shown, lerpf(_part.x, _part.y, clampf(part, 0.0, 1.0)))
	_bar.size.x = 440.0 * _shown
	_pct.text = "%d%%" % roundi(_shown * 100.0)

func _frame() -> void:
	var t := Time.get_ticks_usec()
	await get_tree().process_frame
	spent += (Time.get_ticks_usec() - t) * 1e-6

## Everything, in the order it matters: the place, a fair trial of the picture, then foes,
## blows and arts. If time runs out the rest is left to be met in play.
func run(m: Node) -> void:
	main = m
	Q.hold = true
	_stage = Node3D.new()
	_stage.name = "WarmStage"
	main.world.add_child(_stage)
	_part = Vector2(0.1, 0.4)
	await _reveal(main.area)
	_part = Vector2(0.4, 0.5)
	await _trial()
	_part = Vector2(0.5, 1.0)
	_list()
	var limit := spent + (FIRST if first else AGAIN)
	if OS.get_environment("QC_WARM_ALL") != "":
		limit = INF                   # a slow test machine is given the time
	while done < steps.size() and spent < limit:
		_aim()
		# as many as fit in a frame's worth of work, so that a fast machine is not held to one a frame
		var t := Time.get_ticks_usec()
		while done < steps.size() and Time.get_ticks_usec() - t < 9000:
			steps[done].call()
			done += 1
		_show(float(done) / steps.size())
		await _frame()
		_tidy()
	keep(main.area)
	for i in 3:                       # what comes a moment after a blow: smoke, sparks, falling stone
		await _frame()
	_lamp = null
	keep(_stage)
	_stage.queue_free()
	_show(1.0)
	if done >= steps.size():
		var c := ConfigFile.new()
		c.set_value("warm", "for", _key())
		c.save(SAVE)
	await _frame()
	Q.hold = false
	print("WARM %d of %d steps, %.1f s%s" % [done, steps.size(), spent, ", first time" if first else ""])

## The place comes into view piece by piece, so that the bar moves while the card works, and
## is then looked at from every side.
func _reveal(area: Node3D) -> void:
	var hid: Array[Node3D] = []
	for n in area.get_children():
		if n is Node3D and (n as Node3D).visible:
			hid.append(n)
			(n as Node3D).visible = false
	var lot := maxi(1, ceili(hid.size() / 14.0))
	for i in hid.size():
		if is_instance_valid(hid[i]):
			hid[i].visible = true
		if i % lot == lot - 1:
			_show(0.8 * i / hid.size())
			await _frame()
	await look_round(main.rig, func(): await _frame())
	_show(1.0)

## One frame towards each quarter: what stands behind the hero is drawn before he turns to it.
static func look_round(rig: Node3D, frame: Callable) -> void:
	var was: float = rig.yaw
	for i in 4:
		rig.yaw += PI * 0.5
		await frame.call()
	rig.yaw = was

## The picture quality, tried on a small fight and lowered until it runs well. Done once for
## each device and build; a level the player chose is never touched.
func _trial() -> void:
	if not Q.auto_adjust or not first or Q.tried == _key():
		return
	var band := Node3D.new()
	_stage.add_child(band)
	for i in 5:
		_foe(["bandit", "brute", "cultist", "assassin", "bandit"][i], band, Vector3(i * 1.3 - 2.6, -1.0, 0))
	_aim()
	for i in 4:
		await _frame()
	while true:
		for i in 6:                     # the first frames after a change pay for it
			await _frame()
		var ms := PackedFloat32Array()
		var t := Time.get_ticks_usec()
		var until := t + 700000
		while ms.size() < 40 and (Time.get_ticks_usec() < until or ms.size() < 6):
			await get_tree().process_frame
			var n := Time.get_ticks_usec()
			ms.append((n - t) * 0.001)
			t = n
		ms.sort()
		@warning_ignore("integer_division")
		var mid := ms[ms.size() / 2]
		_show(0.4 + 0.3 * (2 - Q.level))
		if not Q.judge(mid):
			break
	Q.tried = _key()
	Q.store()
	band.queue_free()

## Keeps the stage in front of the view.
func _aim() -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam:
		_stage.global_position = cam.global_position - cam.global_basis.z * 7.0
		_stage.global_rotation.y = cam.global_rotation.y

func _foe(k: String, parent: Node3D, at: Vector3, opts := {}) -> void:
	var e := Enemy.make(k, opts)
	e.process_mode = Node.PROCESS_MODE_DISABLED
	parent.add_child(e)
	e.position = at

## What has had its frames on the stage leaves it, so that it is never crowded.
var _on := []
func _put(n: Node) -> void:
	_on.append([n, 2])

## A built-in material's shader lives only as long as some material of that kind does: when the
## last spark is gone its shader is thrown away, and the next spark pays for it again. So one
## material of every kind that came by is kept for good.
static var _kept := {}
static var _seen := {}

## What sort of shader a built-in material asks for: its switches and choices, not its numbers.
static func _kind(m: Material) -> String:
	var s: String = m.get_class()
	for p in m.get_property_list():
		if not (int(p["usage"]) & PROPERTY_USAGE_STORAGE):
			continue
		match int(p["type"]):
			TYPE_BOOL, TYPE_INT:
				if p["name"] != "render_priority":
					s += "," + str(int(m.get(p["name"])))
			TYPE_OBJECT:
				if not m is BaseMaterial3D:
					s += ",+" if m.get(p["name"]) else ",-"
	return s

static func _keep(m: Material) -> void:
	if _seen.has(m.get_instance_id()):
		return
	_seen[m.get_instance_id()] = true
	var k := _kind(m)
	if _kept.has(k):
		return
	var c: Material = m.duplicate()
	if c is BaseMaterial3D:               # the pictures have no say in the shader: do not hold them
		c.next_pass = null
		for i in BaseMaterial3D.TEXTURE_MAX:
			c.set_texture(i, null)
	_kept[k] = c

static func keep(n: Node) -> void:
	var mats := []
	if n is GeometryInstance3D:
		mats.append_array([n.material_override, n.material_overlay])
	var meshes := []
	if n is MeshInstance3D:
		meshes.append(n.mesh)
		for i in n.get_surface_override_material_count():
			mats.append(n.get_surface_override_material(i))
	elif n is MultiMeshInstance3D and n.multimesh:
		meshes.append(n.multimesh.mesh)
	elif n is GPUParticles3D:
		mats.append(n.process_material)
		for i in n.draw_passes:
			meshes.append(n.get_draw_pass_mesh(i))
	elif n is CPUParticles3D:
		meshes.append(n.mesh)
	for mesh in meshes:
		if mesh:
			for i in mesh.get_surface_count():
				mats.append(mesh.surface_get_material(i))
	for m in mats:
		while m:
			if m is BaseMaterial3D or m is ParticleProcessMaterial:
				_keep(m)
			m = m.next_pass if m is BaseMaterial3D else null
	for c in n.get_children(true):
		keep(c)

func _tidy() -> void:
	keep(_stage)
	for i in range(_on.size() - 1, -1, -1):
		_on[i][1] -= 1
		if _on[i][1] <= 0:
			if is_instance_valid(_on[i][0]):
				_on[i][0].queue_free()
			_on.remove_at(i)
	while _stage.get_child_count() > 60:
		_stage.get_child(1).free()

func _at() -> Vector3:
	return _stage.global_position + _stage.global_basis * Vector3(randf_range(-1.5, 1.5), randf_range(-0.8, 0.4), 0)

func _spot(f: Callable) -> void:
	steps.append(f)

func _list() -> void:
	var s := _stage
	var f := Vector3(0, 0, 1)
	_lamp = OmniLight3D.new()         # by a lantern the same things are drawn another way
	_lamp.omni_range = 9.0
	_lamp.light_energy = 0.4
	s.add_child(_lamp)
	# ---- foes: the ones met first, then the rest, an elite and a shade of the cave
	var kinds: Array = ["bandit", "brute", "cultist", "assassin", "escort", "scorpion"]
	for k in Game.enemies:
		if not k in kinds:
			kinds.append(k)
	if OS.has_feature("web"):
		kinds = kinds.slice(0, 12)    # a browser has less room to keep them in
	for k in kinds:
		_spot(func():
			var n := Node3D.new()
			s.add_child(n)
			_foe(k, n, Vector3(randf_range(-2, 2), -1.0, 0), {"elite": k == "escort"})
			_put(n))
	_spot(func():
		var n := Node3D.new()
		s.add_child(n)
		_foe("jianpo", n, Vector3(0, -1, 0), {"look": {"ghost": true, "robe": 0x2a3a5a, "trim": 0x6ad0ff, "wep": "sword"}})
		_foe("zhao", n, Vector3(1, -1, 0), {"look": {"mask": 0xf0e8d8, "horns": true, "wep": "glaive"}})
		_put(n))
	# ---- blows
	for big in [false, true]:
		_spot(func(): Fx.impact(s, _at(), f, Color(1, 0.9, 0.7), big))
		_spot(func(): Fx.blood(s, _at(), f, big))
		_spot(func(): Fx.burst(s, _at(), 8, Color(1, 0.85, 0.5), 5.0, 0.5, 1.0, Vector3.ZERO, big))
		_spot(func(): Fx.slash(s, _at(), 0.0, 2.0, 120.0, Color(0.8, 0.95, 1), 0.3, 0.0, 0.2, big, 0.3, big))
		_spot(func(): Fx.ring(s, _at(), 2.0, Color(1, 0.85, 0.5), 0.4, big, big))
	for st in HitNumber.STYLE:
		_spot(func(): HitNumber.make(s, _at(), "0123456789", st))
	_spot(func(): Fx.number(s, _at(), "破绽格挡闪避气绝连击残页", Color.WHITE))
	_spot(func(): Fx.dust(s, _at(), 6))
	_spot(func(): Fx.disc(s, _at(), 2.0, Color(0.5, 1, 0.3), 0.5))
	_spot(func(): Fx.beam(s, _at(), 0.0, 4.0, 1.0, Color(0.7, 0.9, 1)))
	_spot(func(): _put(Fx.bolt(s, _at(), 0.0, 1.0, 1.4, Color(0.7, 0.9, 1))))
	_spot(func(): _put(Fx.bolt(s, _at(), 0.0, 1.0, 1.4, Color(1, 0.5, 0.4), true)))
	_spot(func(): Fx.bolt_end(s, _at(), Color(0.7, 0.9, 1)))
	_spot(func(): _put(Fx.arrow(s, _at(), 0.0, Color(0.7, 0.9, 1))))
	for clash in [false, true]:
		_spot(func(): _put(Fx.warn_arc(s, 3.0, 90.0, Enemy.WARN, clash)))
		_spot(func(): _put(Fx.warn_lane(s, 4.0, 1.0, Enemy.WARN, clash)))
	_spot(func(): _put(Fx.warn_circle(s, 2.0, Enemy.WARN)))
	_spot(func(): Fx.afterimage(s, main.hero.model.find_children("*", "MeshInstance3D", true, false), Color(0.6, 0.9, 1)))
	_spot(func(): _put(ElemFx.gather(s, _at(), Color(1, 0.6, 0.2), 1.0)))
	_spot(func(): ElemFx.quake(s, _at(), 2.5, Color(1, 0.8, 0.5)))
	_spot(func(): ElemFx.strike(s, _at(), 2.0, Color(0.7, 0.5, 1)))
	_spot(func(): ElemFx.fall(s, _at(), Color(1, 0.5, 0.2), 0.3))
	_spot(func(): ElemFx.stones(s, _at(), 4, 2.0))
	for icy in [false, true]:
		_spot(func(): ElemFx.spikes(s, _at(), 2.0, 1.0, Color(0.6, 0.9, 1), icy))
	# ---- what falls from them
	_spot(func():
		var l := Loot.new()
		s.add_child(l)
		l.coins(_at(), 1)
		l.iron(_at(), 1)
		l.list.append({"k": "gear", "id": Game.gear.keys()[0], "g": 3, "at": _at()})
		l._body(l.list[-1])
		l.list.clear()
		_put(l))
	# ---- 属性异常 and the elements
	for k in Status.KINDS:
		_spot(func():
			var n := Status.visual(k, 1.8, 0.5)
			if n:
				s.add_child(n)
				n.global_position = _at()
				_put(n))
	for el in 10:
		_spot(func(): ElemFx.spray(s, _at(), el, Color(0.8, 0.9, 1), 10, 4.0))
		_spot(func(): ElemFx.crown(s, _at(), 0.5, 2.0, 1.0, Color(0.8, 0.9, 1), el))
	# ---- weather and the scenery of the other maps, each material on a scrap of cloth
	for a in ["marsh", "kunlun", "bamboo"]:
		_spot(func():
			var w := preload("res://scripts/weather.gd").new()
			s.add_child(w)
			w.start(main.hero, a)
			_put(w))
	for path in scenery():
		_spot(func(): _scraps(path))
	# ---- the arts: the hero's own first
	var arts: Array = Game.state["sk"].duplicate()
	for k in SkillFx.LOOK:
		if not k in arts:
			arts.append(k)
	for k in arts:
		_spot(func(): SkillFx.cast(s, main.hero, k, 10 if k.length() % 2 else 5, main.hero.facing, 0.5))

## The shaders that dress solid things in the world.
static func scenery() -> Array:
	var out := []
	for dir in ["res://shaders", "res://scripts"]:
		for f in ResourceLoader.list_directory(dir):
			if f.ends_with(".gdshader") and not f in ["ink_post.gdshader", "sky_dome.gdshader"]:
				var sh := load(dir + "/" + f) as Shader
				if sh and sh.get_mode() == Shader.MODE_SPATIAL:
					out.append(dir + "/" + f)
	return out

static var _scrap: ArrayMesh

## A shader on a lone piece and on a sown field, as grass and leaves are drawn.
func _scraps(path: String) -> void:
	if _scrap == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_color(Color.WHITE)
			st.set_uv(p)
			st.set_uv2(p)
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(p.x, -p.y, 0) * 0.3)
		st.generate_tangents()
		_scrap = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load(path)
	var n := Node3D.new()
	_stage.add_child(n)
	n.global_position = _at()
	var one := MeshInstance3D.new()
	one.mesh = _scrap
	one.material_override = m
	n.add_child(one)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _scrap
	mm.instance_count = 2
	for i in 2:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(i * 0.3, 0.3, 0)))
		mm.set_instance_color(i, Color.WHITE)
	var field := MultiMeshInstance3D.new()
	field.multimesh = mm
	field.material_override = m
	n.add_child(field)
	_put(n)

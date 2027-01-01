class_name Loot
extends Node3D
## What the fallen leave on the ground: it springs out, lies a moment, then comes to the hero.
## Silver and iron are counted the moment they fall (so nothing is lost by walking off); only the
## sight of them travels. A piece of gear is the hero's when it arrives.

const MAX := 60                  # pieces in sight at once
const Icons := preload("res://scripts/combat_icons.gd")
static var _ingot: ArrayMesh
static var _lump: ArrayMesh
static var _silver: StandardMaterial3D
static var _ore: StandardMaterial3D
static var _shaft: Texture2D
static var _halo: Texture2D
var W                            # world.gd
var list: Array = []
var _coin_t := -9.0

func _init(world = null) -> void:
	W = world
	name = "Loot"

# ---- the look of them ----------------------------------------------------------------
## A 元宝: a boat of silver, its ends turned up, with a round swelling in the middle.
static func ingot() -> ArrayMesh:
	if _ingot:
		return _ingot
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 14
	var rim := []
	var foot := []
	for i in N:
		var a := TAU * i / N
		var c := cos(a)
		rim.append(Vector3(c * 0.17, 0.045 + 0.075 * c * c * absf(c), sin(a) * 0.085))
		foot.append(Vector3(c * 0.09, -0.06, sin(a) * 0.05))
	var tri := func(a: Vector3, b: Vector3, c: Vector3):
		for p in [a, b, c]:
			st.add_vertex(p)
	for i in N:
		var j := (i + 1) % N
		tri.call(rim[i], foot[i], rim[j])
		tri.call(rim[j], foot[i], foot[j])
		tri.call(foot[i], Vector3(0, -0.06, 0), foot[j])
		# the swelling: two rings of a dome over the inside
		var r0 := Vector3(rim[i].x * 0.52, 0.06, rim[i].z * 0.72)
		var r1 := Vector3(rim[j].x * 0.52, 0.06, rim[j].z * 0.72)
		tri.call(rim[i], rim[j], r0)
		tri.call(r0, rim[j], r1)
		tri.call(r0, r1, Vector3(0, 0.125, 0))
	st.index()
	st.generate_normals()
	_ingot = st.commit()
	return _ingot

## A lump of 精铁, broken off in flat faces.
static func lump() -> ArrayMesh:
	if _lump:
		return _lump
	var ball := SphereMesh.new()
	ball.radius = 0.12
	ball.height = 0.2
	ball.radial_segments = 6
	ball.rings = 3
	var arr := ball.get_mesh_arrays()
	var at: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in arr[Mesh.ARRAY_INDEX]:
		var p := at[i]
		var k := 0.82 + 0.36 * fposmod(sin(p.x * 91.0 + p.y * 57.0 + p.z * 133.0) * 43.7, 1.0)
		st.add_vertex(p * k)
	st.generate_normals()
	_lump = st.commit()
	return _lump

static func _metal(col: Color, shine: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = 0.55
	m.roughness = 0.28
	m.emission_enabled = true          # bright enough to be picked out of wet grass at night
	m.emission = col
	m.emission_energy_multiplier = shine
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func _fade(from: Vector2, to: Vector2, round: bool) -> GradientTexture2D:
	var t := GradientTexture2D.new()
	t.width = 32
	t.height = 64 if not round else 32
	t.gradient = Gradient.new()
	t.gradient.set_color(0, Color(1, 1, 1, 0.95))
	t.gradient.set_color(1, Color(1, 1, 1, 0.0))
	t.fill = GradientTexture2D.FILL_RADIAL if round else GradientTexture2D.FILL_LINEAR
	t.fill_from = from
	t.fill_to = to
	return t

func _card(tex: Texture2D, w: float, col: Color, upright: bool) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tex
	s.pixel_size = w / tex.get_width()
	s.modulate = col
	s.shaded = false
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y if upright else BaseMaterial3D.BILLBOARD_ENABLED
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return s

func _body(o: Dictionary) -> Node3D:
	match str(o["k"]):
		"coin":
			if _silver == null:
				_silver = _metal(Color(0.88, 0.9, 0.96), 0.35)
			return Fx._mi(self, ingot(), _silver, o["at"])
		"iron":
			if _ore == null:
				_ore = _metal(Color(0.34, 0.46, 0.66), 0.45)
			return Fx._mi(self, lump(), _ore, o["at"])
	# gear: its picture on a dark seal, in a light the colour of its grade
	if _shaft == null:
		_shaft = _fade(Vector2(0, 1), Vector2(0, 0), false)
		_halo = _fade(Vector2(0.5, 0.5), Vector2(0.5, 0.0), true)
	var col := Game.col(Gear.COL[o["g"]])
	var n := Node3D.new()
	add_child(n)
	n.global_position = o["at"]
	var hi := 1.5 + 0.7 * int(o["g"])
	var beam := _card(_shaft, 0.42, Color(col, 0.75), true)
	beam.scale.y = hi / (beam.pixel_size * 64.0)
	beam.position.y = hi * 0.5 - 0.1
	n.add_child(beam)
	o["beam"] = beam
	var halo := _card(_halo, 1.15, Color(col, 0.85), false)
	halo.render_priority = 1
	n.add_child(halo)
	var pic := AtlasTexture.new()
	pic.atlas = Icons.SHEET
	pic.region = Icons.region(Gear.icon(o["id"]))
	var s := _card(pic, 0.62, Color.WHITE, false)
	s.render_priority = 2
	n.add_child(s)
	return n

# ---- falling -------------------------------------------------------------------------
func _toss(at: Vector3, o: Dictionary) -> void:
	var a := randf() * TAU
	var v := randf_range(1.6, 4.2)
	o.merge({"at": at + Vector3(0, 0.6, 0), "v": Vector3(cos(a) * v, randf_range(5.0, 7.5), sin(a) * v), "t": 0.0, "hold": randf_range(0.55, 0.85), "sp": 0.0, "turn": randf_range(5.0, 11.0)})
	o["n"] = _body(o)
	(o["n"] as Node3D).rotation = Vector3(randf() * TAU, randf() * TAU, 0) if o["k"] != "gear" else Vector3.ZERO
	list.append(o)
	if list.size() > MAX:
		_got(list.pop_front())

func coins(at: Vector3, n: int) -> void:
	for i in n:
		_toss(at, {"k": "coin"})

func iron(at: Vector3, n: int) -> void:
	if n <= 0:
		return
	Gear.add_iron(n)
	for i in mini(n, 5):
		_toss(at, {"k": "iron", "c": n if i == 0 else 0})

## kind: "mob", "elite" or "boss" (how fine it is likely to be)
func gear(at: Vector3, kind: String, own := []) -> void:
	var id := Gear.pick(own)
	var g := Gear.roll_grade(kind)
	_toss(at, {"k": "gear", "id": id, "g": g, "r": Gear.roll(str(Game.gear[id]["s"]), g, int(Game.state["lv"])), "S": Game.state, "hold": 1.0})

## What one foe leaves.
func from(e: Enemy, at: Vector3) -> void:
	var boss: bool = e.d.has("boss")
	coins(at, 7 if boss else randi_range(1, 3))
	iron(at, randi_range(5, 7) if boss else (randi_range(2, 3) if e.elite else (1 if randf() < 0.35 else 0)))
	var own: Array = Game.drops.get(e.kind, [])
	if boss or randf() < (0.5 if e.elite else (0.16 if own.size() else 0.08)):
		gear(at, "boss" if boss else ("elite" if e.elite else "mob"), own)

func tick(dt: float) -> void:
	var hero: Actor = W.hero
	for i in range(list.size() - 1, -1, -1):
		var o: Dictionary = list[i]
		var n: Node3D = o["n"]
		var p := n.global_position
		o["t"] += dt
		if o["t"] < o["hold"] or hero.dead:
			var v: Vector3 = o["v"]
			v.y -= 22.0 * dt
			p += v * dt
			var low := 0.55 if o["k"] == "gear" else 0.12
			if p.y < low:
				p.y = low
				v = Vector3(v.x * 0.45, -v.y * 0.4 if v.y < -2.0 else 0.0, v.z * 0.45)
				if o["k"] != "gear":
					n.rotation.x = 0.0
			elif o["k"] != "gear":
				n.rotate_y(float(o["turn"]) * dt)
			o["v"] = v
			n.global_position = p
			continue
		# then home, faster and faster, however far the hero has gone
		var to := hero.global_position + Vector3(0, 0.95, 0) - p
		var d := maxf(Vector2(to.x, to.z).length(), 0.001)
		o["sp"] = minf(float(o["sp"]) + 60.0 * dt, 45.0)
		if d <= 0.6 + float(o["sp"]) * dt:
			list.remove_at(i)
			_got(o)
			continue
		p += Vector3(to.x, 0, to.z) / d * float(o["sp"]) * dt
		p.y = lerpf(p.y, hero.global_position.y + 0.95, minf(1.0, dt * 8.0))
		n.global_position = p
		if o["k"] != "gear":
			n.rotate_y(float(o["turn"]) * 1.6 * dt)
		elif is_instance_valid(o["beam"]):
			(o["beam"] as Sprite3D).modulate.a = maxf(0.0, (o["beam"] as Sprite3D).modulate.a - dt * 3.0)

func _got(o: Dictionary) -> void:
	if is_instance_valid(o["n"]):
		(o["n"] as Node).queue_free()
	var at: Vector3 = W.hero.global_position
	match str(o["k"]):
		"coin":
			if W.now - _coin_t > 0.09:
				_coin_t = W.now
				Sfx.play("coin")
		"iron":
			if int(o["c"]) > 0:
				Fx.number(W, at + Vector3(0, 2.3, 0), "+%d 精铁" % int(o["c"]), Color(0.72, 0.83, 0.96), 50)
				Sfx.play("coin")
		"gear":
			# a piece still in the air when another save was opened belongs to nobody
			if is_same(o["S"], Game.state):
				_got_gear(o)
	Game.state_changed.emit()

func _got_gear(o: Dictionary) -> void:
	var id: String = o["id"]
	var g: int = o["g"]
	var was := Gear.grade(id)
	var how := Gear.take(id, g, o["r"])
	var at: Vector3 = W.hero.global_position
	var plain := str(Game.gear[id]["n"])
	var nm: String = Gear.GRADE[g] + "·" + plain
	if how == "melted":
		Fx.number(W, at + Vector3(0, 2.5, 0), nm + " 熔作精铁 +%d" % g, Color(0.72, 0.83, 0.96), 50)
		Sfx.play("coin")
		return
	var c := Game.col(Gear.COL[g])
	Fx.number(W, at + Vector3(0, 2.6, 0), nm, c, 72)
	Fx.burst(W, at + Vector3(0, 1.1, 0), 14 + 6 * g, c, 5.0, 0.7)
	Fx.ring(W, at, 1.8 + 0.6 * g, c, 0.4)
	Sfx.play("lvl" if g == 3 else "coin")
	var tail: String = Game.stat_txt(Gear.item(id))
	if how == "better":
		Game.say("「%s」换成了更好的一件：%s → %s（%s）" % [plain, "原样" if was == 0 else Gear.GRADE[was], Gear.GRADE[g], tail])
	else:
		Game.say("拾得「%s」（%s）· 在「志 → 装备」中换上" % [nm, tail])
	W._save_t = 1.0

## Leaving a place: whatever is still on its way is the hero's at once.
func flush() -> void:
	var left := list
	list = []
	for o in left:
		if is_instance_valid(o["n"]):
			(o["n"] as Node).queue_free()
		if str(o["k"]) == "gear" and is_same(o["S"], Game.state):
			_got_gear(o)

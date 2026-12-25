class_name BossIntro
extends Node3D
## 首领登场: ten seconds of film when a boss comes on, played live in the arena by the boss
## himself. The acting, the cameras and the cues are made in Blender (tools/cinema): the
## acting is a clip "Intro_<kind>" on the shared skeleton, the rest is data/boss_intro.json.
## Everything there is in the boss's own space: +Z towards the hero, +X to his left, metres
## for a figure of ordinary size (a bigger boss has a bigger stage).
## A second meeting with the same boss shows only the last shot. Two presses skip it.
## A boss in FILMS has a rendered film instead (tools/cinema/yan). The words, the skipping and
## the end are the same; where the film cannot be shown, the live scene plays.

signal over

const ANIMS := "res://assets/chars/boss_intro.glb"
const SHORT := 3.4              # how much of the end a second meeting shows
const OUT := 0.7                # the camera's way back to the hero
## file: picture and sound (.ogv, .ogg). last: where its last shot begins. x: which part of
## the picture an upright phone sees, [from this time, share of the width].
const FILMS := {
	"wuxiang": {"sec": 10.0, "file": "res://assets/cinema/film_wuxiang", "last": 7.05, "root": [[0, 0, 0, 0, 0]], "ev": [],
		"say_t": 2.7, "say": 2.6, "name_t": 7.75, "x": [[0.0, 0.42], [2.45, 0.56], [5.05, 0.4], [7.05, 0.62]]},
}
static var _data := {}
static var _met := {}           # the bosses met since the game was opened
static var _pieces := {}        # file -> PackedScene

var e: Enemy
var W: Node
var rig: Node3D
var d := {}
var t := 0.0
var sec := 10.0
var ending := -1.0
var asked := false              # one press was made: the next one skips
var ayes := {}                  # 同道共战: who wants to skip
var guests: Array = []          # what is out of sight while the film runs
var screen: Screen
var _ev: Array = []
var _next := 0
var _live: Array = []           # things that move with the film: [node, tick]
var _props := {}
var _lights: Array = []
var _shake := 0.0
var _flip := 1.0                # shots are mirrored when something stands in the way
var _meshes: Array = []
var _shadow: Node3D
var _held := {}
var video: VideoStreamPlayer    # the rendered film, when this boss has one
var _seen := false              # its first picture has come
var _wait := 0.0

## 0 every time in full, 1 in full once and then short, 2 never
static func mode() -> int:
	return int(Game.state.get("bossin", 1))

## What is shown for this boss: his film if there is one, or else the live scene.
static func film_of(kind: String) -> Dictionary:
	if FILMS.has(kind) and ResourceLoader.exists(str(FILMS[kind]["file"]) + ".ogv"):
		return (table()[kind] as Dictionary).merged(FILMS[kind], true)
	return {}

static func table() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/boss_intro.json"))
	return _data

static func has(kind: String) -> bool:
	return table().has(kind)

## Runs the entrance of this boss, or returns null when there is none to show.
static func play(boss: Enemy, camera: Node3D) -> BossIntro:
	if boss == null or boss.dead or boss.anim == null or mode() == 2 or not has(boss.kind) or Game.world.film != null:
		return null
	WuxiaBody.lend(boss.anim, ANIMS)
	if not boss.anim.has_animation("Intro_" + boss.kind):
		return null
	var n := BossIntro.new()
	n.name = "BossIntro"
	n.e = boss
	n.rig = camera
	n.W = Game.world
	Game.world.film = n
	Game.world.add_child(n)
	return n

func _ready() -> void:
	var film := film_of(e.kind)
	d = film if not film.is_empty() else table()[e.kind]
	sec = float(d["sec"])
	process_priority = 50        # after the bodies and the camera rig have had their say
	var h: Actor = W.hero
	var to := h.global_position - e.global_position
	to.y = 0.0
	if to.length() > 0.3:
		e.rotation.y = atan2(to.x, to.z)
		h.facing = atan2(-to.x, -to.z)
		h.model.rotation.y = h.facing
	h.velocity = Vector3.ZERO
	W._slow_t = 0.0
	global_position = e.global_position
	rotation.y = e.rotation.y
	scale = Vector3.ONE * e.sc
	var again: bool = _met.has(e.kind) or Game.flag("met_" + e.kind)
	_met[e.kind] = true
	if not Coop.on:
		Game.set_flag("met_" + e.kind, 1)
	for n in [h] + W.enemies + (Coop.I.peers.keys().map(func(id): return Coop.I.ghost(id)) if Coop.on else []):
		if n != null and is_instance_valid(n) and n != e and n.visible:
			n.visible = false
			guests.append(n)
	for c in e.get_children():
		if c is MeshInstance3D and c.mesh is PlaneMesh:
			_shadow = c
	for m in e.body.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(m)
	var pose: Node = e.body.find_child("WeaponPose", true, false)
	if pose and str(pose.get("kind")) in Looks.POLE:
		pose.set("active", false)          # the film's own hands hold the shaft
		_held["pose"] = pose
	if e.life:
		_held["life"] = e.life.influence
	screen = Screen.new()
	screen.film = self
	add_child(screen)
	var short := again and mode() == 1 and not Coop.on
	if film.is_empty() or not _roll(short):
		_live_scene(short)
	Sfx.combat(2)

## Starts the rendered film. False when there is no picture to be had.
func _roll(short: bool) -> bool:
	var st = load(str(d["file"]) + ".ogv")
	if not st is VideoStream:
		return false
	video = VideoStreamPlayer.new()
	video.stream = st
	video.expand = true
	video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.add_child(video)
	screen.move_child(video, 0)
	video.play()
	if not video.is_playing():
		video.queue_free()
		video = null
		return false
	if short:
		t = float(d["last"])
		video.stream_position = t
	Sfx.film(load(str(d["file"]) + ".ogg"), t)
	return true

func _world(on: bool) -> void:
	if is_inside_tree():
		get_viewport().disable_3d = not on

## The film will not run on this machine: the live scene takes over from the beginning.
func _give_up() -> void:
	video.queue_free()
	video = null
	Sfx.film(null)
	d = table()[e.kind]
	sec = float(d["sec"])
	t = 0.0
	_live_scene(false)

func _live_scene(short: bool) -> void:
	_ev = (d["ev"] as Array).duplicate()
	if e.life:
		e.life.influence = 0.0
	if e.footwork:
		e.footwork.influence = 0.0
	var col := Color(str(d["col"]))
	_light(Vector3(-1.3, 2.3, -1.5), col, 5.0, 5.0)
	var dark: bool = W.area.area_id in ["cliff", "cave", "marsh", "firefly", "tang"]
	_light(Vector3(1.6, 2.4, 2.6), Color(1.0, 0.93, 0.84), 3.6 if dark else 1.5, 6.0)
	if dark:                     # and one from the other side, so that black robes stand out
		_light(Vector3(-2.4, 1.2, 1.8), Color(0.6, 0.7, 1.0), 1.8, 5.0)
	e.cur_anim = "Intro"
	e.anim.play("Intro_" + e.kind, 0.0)
	e.anim.speed_scale = 1.0
	if short:
		t = sec - SHORT
		# what was set up before the last shot is there, but does not go off again
		for v in _ev:
			if float(v[0]) < t and v[1] in ["air", "swords", "hold"]:
				_cue(v)
	_ev = _ev.filter(func(v): return float(v[0]) >= t)
	_stage()
	_pose()
	_camera()

func _light(at: Vector3, col: Color, energy: float, r: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = r * e.sc
	l.shadow_enabled = false
	l.set_meta("e", energy)
	add_child(l)
	l.position = at
	_lights.append(l)

func _process(dt: float) -> void:
	if not is_instance_valid(e) or e.dead:
		_close()
		return
	Sfx.combat(2)
	if video != null and ending < 0.0:
		if not _seen:            # the clock waits for the first picture, but not for long
			var pic := video.get_video_texture()
			_seen = pic != null and pic.get_width() > 0 and video.is_playing()
			_wait += dt
			if not _seen:
				if _wait > 1.5:
					_give_up()
				return
			_world(false)        # nobody sees the world behind it, so it is not drawn
		if video.is_playing():   # the words keep time with the picture
			tick(maxf(0.0, video.stream_position - t))
			return
	tick(minf(dt, 0.1))

func tick(dt: float) -> void:
	if ending >= 0.0:
		ending += dt
		if ending >= OUT:
			_close()
			return
	t = minf(t + dt, sec)
	while _next < _ev.size() and float(_ev[_next][0]) <= t:
		_cue(_ev[_next])
		_next += 1
	if ending < 0.0 and video == null:
		_pose()
	for l in _live:
		if is_instance_valid(l[0]):
			l[1].call(dt)
	_shake = maxf(0.0, _shake - dt * 1.9)
	if video == null:
		_camera()
	screen.queue_redraw()
	if t >= sec and ending < 0.0:
		_finish()

# ---------------------------------------------------------------- the boss
static func _keyed(rows: Array, at: float) -> Array:
	var n := rows.size()
	if at <= float(rows[0][0]):
		return rows[0].slice(1)
	for i in n - 1:
		if at < float(rows[i + 1][0]):
			var k := (at - float(rows[i][0])) / (float(rows[i + 1][0]) - float(rows[i][0]))
			var how := str(rows[i + 1][-1]) if rows[i + 1][-1] is String else ""
			match how:
				"in": k = k * k
				"out": k = 1.0 - (1.0 - k) * (1.0 - k)
				"line": pass
				"cut": k = 0.0
				_: k = k * k * (3.0 - 2.0 * k)
			var out := []
			for c in range(1, rows[i].size()):
				if rows[i][c] is String:
					break
				out.append(lerpf(float(rows[i][c]), float(rows[i + 1][c]), k))
			return out
	return rows[n - 1].slice(1)

func root_at(at: float) -> Array:
	return _keyed(d["root"], at)

func _pose() -> void:
	e.anim.seek(t, true)
	e.anim.pause()
	var r := root_at(t)
	e.body.position = Vector3(float(r[0]), float(r[1]), float(r[2])) * e.sc
	e.body.rotation.y = deg_to_rad(float(r[3]))
	if _shadow:
		_shadow.position = Vector3(e.body.position.x, 0.055, e.body.position.z)
		_shadow.visible = float(r[1]) < 0.6 and e.body.visible

func _spot(x: float, y: float, z: float) -> Vector3:
	return to_global(Vector3(x, y, z))

# ---------------------------------------------------------------- the camera
func _shot() -> Dictionary:
	var cams: Array = d["cams"]
	var i := 0
	while i + 1 < cams.size() and float(cams[i + 1]["t"]) <= t:
		i += 1
	var c: Dictionary = cams[i]
	var end := float(cams[i + 1]["t"]) if i + 1 < cams.size() else sec
	return {"c": c, "k": clampf((t - float(c["t"])) / maxf(0.01, end - float(c["t"])), 0.0, 1.0)}

func _view(c: Dictionary, k: float) -> Array:
	match str(c.get("ease", "")):
		"out": k = 1.0 - pow(1.0 - k, 2.6)
		"in": k = k * k
		"": k = k * k * (3.0 - 2.0 * k)
	var p := Vector3(c["p"][0], c["p"][1], c["p"][2]).lerp(Vector3(c["p"][3], c["p"][4], c["p"][5]), k)
	var l := Vector3(c["l"][0], c["l"][1], c["l"][2]).lerp(Vector3(c["l"][3], c["l"][4], c["l"][5]), k)
	p.x *= _flip
	l.x *= _flip
	if c.has("on"):              # the camera goes along with the boss: 1 all the way, 0.5 lagging
		var r := root_at(t)
		var mv := Vector3(float(r[0]), float(r[1]), float(r[2]))
		l += mv
		p += mv * float(c["on"])
	return [p, l, lerpf(float(c["f"][0]), float(c["f"][1]), k)]

## Where the scene is staged. The film is turned round the boss, and mirrored, until his way
## in is clear of walls and nothing stands before the camera: facing the hero if it can be.
func _stage() -> void:
	var face := rotation.y
	var best := INF
	var pick := [face, 1.0]
	for turn in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, 2.6, -2.6, PI]:
		rotation.y = face + turn
		var way := 0.0
		for r in d["root"]:
			var to := Vector3(r[1], 0.8, r[3])
			var far := Vector2(to.x, to.z).length()
			if far > 0.4:
				var on := to + Vector3(to.x, 0, to.z) / far * 0.5
				way = maxf(way, 1.0 - _open(to_global(Vector3(0, 0.8, 0)), to_global(on)))
		if way * 6.0 + absf(turn) * 0.25 >= best:
			continue
		for f in [1.0, -1.0]:
			_flip = f
			var bad := way * 6.0 + absf(turn) * 0.25 + (0.05 if f < 0.0 else 0.0)
			for c in d["cams"]:
				for k in [0.0, 1.0]:
					var v := _view(c, k)
					bad += 1.0 - _open(to_global(v[1]), to_global(v[0]))
			if bad < best:
				best = bad
				pick = [rotation.y, f]
	rotation.y = pick[0]
	_flip = pick[1]
	e.rotation.y = rotation.y

## how much of the way from the subject to the camera is clear
func _open(from: Vector3, to: Vector3) -> float:
	from.y = maxf(from.y, 0.4)
	var q := PhysicsRayQueryParameters3D.create(from, to, Game.L_WORLD)
	q.hit_from_inside = false
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit["position"].y < 0.12:
		return 1.0
	return clampf(from.distance_to(hit["position"]) / maxf(0.01, from.distance_to(to)), 0.0, 1.0)

func _camera() -> void:
	var s := _shot()
	var c: Dictionary = s["c"]
	var v := _view(c, s["k"])
	var p: Vector3 = to_global(v[0])
	var l: Vector3 = to_global(v[1])
	var open := _open(l, p)
	if open < 1.0:
		p = l + (p - l) * maxf(0.25, open - 0.12 / maxf(0.3, p.distance_to(l)))
	p.y = maxf(p.y, 0.14)
	var fov: float = v[2]
	var vs := get_viewport().get_visible_rect().size
	if vs.x < vs.y:              # a phone held upright: wider, and with the boss in the middle
		fov = minf(fov * 1.45, 88.0)
		var mid := root_at(t)
		var axis := to_global(Vector3(mid[0], 0, mid[2]))
		l.x = lerpf(l.x, axis.x, 0.7)
		l.z = lerpf(l.z, axis.z, 0.7)
	var x := Transform3D(Basis.IDENTITY, p)
	if p.distance_to(l) > 0.05:
		x = x.looking_at(l, Vector3.UP)
	x.basis = x.basis.rotated(x.basis.z, deg_to_rad(float(c.get("roll", 0.0)) * _flip))
	var j := _shake * _shake * (0.07 if Game.state.get("shake", true) else 0.0) * e.sc
	x.origin += x.basis.x * randf_range(-j, j) + x.basis.y * randf_range(-j, j)
	# the hand that holds the camera
	if Game.state.get("shake", true):
		x.basis = x.basis.rotated(x.basis.x, sin(t * 1.7) * 0.0035).rotated(x.basis.y, sin(t * 1.3 + 1.0) * 0.004)
	var k := 1.0
	if ending >= 0.0:
		k = 1.0 - smoothstep(0.0, OUT, ending)
	rig.film(x, fov, k)
	for i in _lights.size():
		_lights[i].light_energy = float(_lights[i].get_meta("e")) * k

# ---------------------------------------------------------------- the cues
func _cue(v: Array) -> void:
	match str(v[1]):
		"dust":                  # x, z, how many, spread
			Fx.dust(W, _spot(v[2], 0.0, v[3]), int(v[4]), _earth(), float(v[5]) * e.sc)
		"ring":                  # x, y, z, radius, colour, life
			Fx.ring(W, _spot(v[2], v[3], v[4]), float(v[5]) * e.sc, Color(str(v[6])), float(v[7]))
		"burst":                 # x, y, z, how many, colour, speed
			Fx.burst(W, _spot(v[2], v[3], v[4]), int(v[5]), Color(str(v[6])), float(v[7]), 0.7)
		"disc":                  # x, z, radius, colour, life
			Fx.disc(W, _spot(v[2], 0.06, v[3]), float(v[4]) * e.sc, Color(str(v[5])), float(v[6]), 0.4)
		"slash":                 # yaw, radius, arc, colour, height, tilt
			Fx.slash(W, _where(), rotation.y + deg_to_rad(float(v[2])), float(v[3]) * e.sc, deg_to_rad(float(v[4])), Color(str(v[5])), 0.3, float(v[6]) * e.sc, deg_to_rad(float(v[7])), false, 0.66)
		"beam":                  # yaw, length, width, colour, height
			Fx.beam(W, _where(), rotation.y + deg_to_rad(float(v[2])), float(v[3]) * e.sc, float(v[4]) * e.sc, Color(str(v[5])), 0.5, float(v[6]) * e.sc)
		"image":                 # colour, life
			if e.body.visible:
				Fx.afterimage(W, _meshes, Color(str(v[2])), float(v[3]), 0.32)
		"shake":
			_shake = maxf(_shake, float(v[2]))
			if float(v[2]) > 0.7 and Game.state.get("vib", true):
				Input.vibrate_handheld(60)
		"sfx":
			Sfx.play(str(v[2]), float(v[3]) if v.size() > 3 else 1.0)
		"flash":                 # colour, how long
			if Game.state.get("flashes", true):
				screen.flash = [Color(str(v[2])), float(v[3]), t]
		"cut":                   # a stroke of light across the screen
			screen.stroke = [t, float(v[2]), float(v[3])]
		"see":                   # is the boss there to be seen
			e.body.visible = int(v[2]) == 1
		"hold":                  # is the weapon in hand
			for n in ["WepR", "WepL"]:
				var w: Node = e.body.find_child(n, true, false)
				if w:
					w.visible = int(v[2]) == 1
		"light":                 # colour, strength: a light that dies away
			var l := OmniLight3D.new()
			l.light_color = Color(str(v[2]))
			l.light_energy = float(v[3])
			l.omni_range = 7.0 * e.sc
			add_child(l)
			l.position = Vector3(0, 1.3, 0.8)
			create_tween().tween_property(l, "light_energy", 0.0, float(v[4]))
		"prop":                  # file, name, x, y, z, yaw, size
			_props[str(v[3])] = _prop(str(v[2]), Vector3(v[4], v[5], v[6]), float(v[7]), float(v[8]))
		"break":                 # name, speed: the physics baked in Blender runs
			var p: Node3D = _props.get(str(v[2]))
			if p:
				(p.get_meta("ap") as AnimationPlayer).play(p.get_meta("clip"), -1, float(v[3]))
		"gone":
			if _props.has(str(v[2])):
				_props[str(v[2])].queue_free()
				_props.erase(str(v[2]))
		"swords":
			_swords(v[2])
		"jar":                   # in the hand; thrown at this time; breaks at that
			_jar(float(v[3]), float(v[4]))
		"air":                   # what drifts about: kind, colour, how many
			_air(str(v[2]), Color(str(v[3])), int(v[4]))

func _where() -> Vector3:
	var r := root_at(t)
	return _spot(r[0], r[1], r[2])

func _earth() -> Color:
	match W.area.area_id:
		"kunlun": return Color(0.9, 0.94, 1.0)
		"cliff": return Color(0.42, 0.2, 0.17)
		"cave", "marsh": return Color(0.4, 0.42, 0.4)
	return Color(0.72, 0.66, 0.56)

func _mat(nm: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.roughness = 0.9
	match nm:
		"ice", "ice_in":
			m.albedo_color = Color(0.45, 0.74, 0.98, 0.26) if nm == "ice" else Color(0.75, 0.9, 1.0, 0.2)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.12
			m.metallic_specular = 0.9
			m.emission_enabled = true
			m.emission = Color(0.16, 0.36, 0.55)
			m.emission_energy_multiplier = 0.35
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"glow":
			m.albedo_color = Color(0.3, 0.6, 0.85)
			m.emission_enabled = true
			m.emission = Color(0.35, 0.85, 1.0)
			m.emission_energy_multiplier = 2.2
		"jar":
			m.albedo_color = Color(0.33, 0.17, 0.10)
			m.roughness = 0.35
		"jar_in":
			m.albedo_color = Color(0.55, 0.36, 0.24)
		"rock_in":
			m.albedo_color = _earth().darkened(0.12)
		_:
			m.albedo_color = _earth().darkened(0.38)
	return m

func _prop(file: String, at: Vector3, yaw: float, size: float) -> Node3D:
	if not _pieces.has(file):
		_pieces[file] = load("res://assets/cinema/%s.glb" % file)
	var n: Node3D = _pieces[file].instantiate()
	add_child(n)
	n.position = at
	n.rotation.y = deg_to_rad(yaw)
	n.scale = Vector3.ONE * size
	var mats := {}
	for m in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var src: Material = m.mesh.surface_get_material(i)
			var nm: String = src.resource_name if src else "rock"
			if not mats.has(nm):
				mats[nm] = _mat(nm)
			m.set_surface_override_material(i, mats[nm])
	var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false)
	var clip := ap.get_animation_list()[0]
	ap.play(clip)
	ap.seek(0.0, true)
	ap.pause()
	n.set_meta("ap", ap)
	n.set_meta("clip", clip)
	return n

# ---------------------------------------------------------------- a flock of swords
## o: kind, n, col, keys [[t, how, a, b] ...]. Hows: plant (standing in the earth in a ring
## a wide), up (hanging a high over it), halo (a wheel a wide behind the boss, at height b),
## orbit (round him, a wide at height b), fly (points ahead, b on), hand (into his grip).
func _swords(o: Dictionary) -> void:
	var col := Color(str(o["col"]))
	var hot: bool = o.get("hot", false)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = 0.4
	mat.roughness = 0.35
	if hot:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 1.3
	var n := int(o["n"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in n:
		var mi := MeshInstance3D.new()
		mi.mesh = Looks.weapon(str(o["kind"]))
		if o.get("tint", true):
			mi.material_override = mat
		add_child(mi)
		var lean := Vector2(rng.randf_range(-0.22, 0.22), rng.randf_range(-0.22, 0.22))
		var far := rng.randf_range(0.8, 1.25)
		_live.append([mi, func(_dt: float) -> void: mi.transform = _sword_at(o["keys"], i, n, lean, far)])
		mi.transform = _sword_at(o["keys"], i, n, lean, far)

func _sword_at(keys: Array, i: int, n: int, lean: Vector2, far: float) -> Transform3D:
	var a := 0
	while a + 1 < keys.size() and float(keys[a + 1][0]) <= t:
		a += 1
	var now := _sword_how(keys[a], i, n, lean, far)
	if a == 0:
		return now
	var late := 0.025 * i if n > 1 else 0.0
	var k := clampf((t - float(keys[a][0]) - late) / float(keys[a][4] if keys[a].size() > 4 else 0.7), 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	return _sword_how(keys[a - 1], i, n, lean, far).interpolate_with(now, k)

func _sword_how(key: Array, i: int, n: int, lean: Vector2, far: float) -> Transform3D:
	var u := float(i) / n
	var a: float = key[2]
	var b: float = key[3]
	var down := Basis(Vector3.RIGHT, PI)
	match str(key[1]):
		"plant", "up":
			var an := PI * 0.5 + (u + 0.5 / n) * TAU
			var p := Vector3(cos(an), 0, sin(an)) * a * far
			p.y = 0.62 if key[1] == "plant" else b + 0.3 * sin(t * 2.2 + i)
			var bs := Basis(Vector3.RIGHT, lean.x) * Basis(Vector3.BACK, lean.y) * down
			if key[1] == "up":
				bs = Basis(Vector3.UP, t * 1.4 + i) * bs
			return Transform3D(bs, p)
		"halo":
			var r := root_at(t)
			var an2 := u * TAU + t * 0.35
			var o := Vector3(sin(an2), cos(an2), 0)
			return Transform3D(Basis(Vector3.BACK, -an2), Vector3(float(r[0]), float(r[1]) + b, float(r[2]) - 0.55) + o * a)
		"orbit":
			var r2 := root_at(t)
			var an3 := u * TAU + t * 2.2
			var o3 := Vector3(sin(an3), 0, cos(an3))
			return Transform3D(Basis(Vector3.UP, an3) * Basis(Vector3.RIGHT, PI), Vector3(float(r2[0]), float(r2[1]) + b, float(r2[2])) + o3 * a)
		"fly":
			return Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3((u - 0.5) * a, 1.4 + 0.5 * sin(u * PI), b))
		"path":
			# one sword goes round the boss in a rising ring, point first
			var an4 := t * a
			return Transform3D(Basis(Vector3.UP, an4 + PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(sin(an4) * 1.5, b + 0.45 * sin(t * 2.0), cos(an4) * 1.5))
		"hand":
			var w: Node3D = e.body.find_child("WepR", true, false)
			if w:
				return global_transform.affine_inverse() * (w.get_child(0) as Node3D).global_transform
	return Transform3D(down, Vector3(0, -9, 0))

## The wine jar: from his hand through the air to the ground, where it breaks.
func _jar(thrown: float, lands: float) -> void:
	var j := _prop("jar", Vector3.ZERO, 0.0, 0.52)
	var hand: Node3D = e.body.find_child("WepR", true, false)
	if hand == null:
		return
	var st := {"from": Transform3D.IDENTITY, "done": false}
	_live.append([j, func(_dt: float) -> void:
		if t < thrown:
			var at := global_transform.affine_inverse() * hand.global_transform * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.02, 0.08, 0.12))
			j.transform = Transform3D(at.basis.orthonormalized().scaled(Vector3.ONE * 0.52), at.origin)
			st["from"] = j.transform
		elif t < lands:
			var k := (t - thrown) / (lands - thrown)
			var f: Transform3D = st["from"]
			var o := f.origin.lerp(Vector3(-0.3, 0.02, 1.5), k) + Vector3(0, 1.1 * k * (1.0 - k), 0)
			j.transform = Transform3D(f.basis.orthonormalized().slerp(Basis.IDENTITY, k).scaled(Vector3.ONE * 0.52), o)
		elif not st["done"]:
			st["done"] = true
			j.transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.52), Vector3(-0.3, 0.02, 1.5))
			(j.get_meta("ap") as AnimationPlayer).play(j.get_meta("clip"))])

# ---------------------------------------------------------------- the air
func _air(kind: String, col: Color, n: int) -> void:
	var p := CPUParticles3D.new()
	p.amount = maxi(6, int(n * (1.0 if Q.level > 0 else 0.6)))
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(4.5, 1.8, 4.5)
	p.position = Vector3(0, 1.8, 0)
	p.local_coords = true
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.5
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var q := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = load("res://assets/gen/dot.png")
	m.proximity_fade_enabled = Q.level > 0
	q.size = Vector2(0.06, 0.06)
	p.angle_max = 360.0
	match kind:
		"snow":
			p.gravity = Vector3(-0.15, -0.25, 0.05)
		"petal", "leaf":
			m.albedo_texture = load("res://assets/gen/petal.png")
			q.size = Vector2(0.11, 0.11)
			p.gravity = Vector3(0.3, -0.22, 0.1)
			p.angular_velocity_max = 160.0
		"ember", "gold":
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			q.size = Vector2(0.05, 0.05)
			p.gravity = Vector3(0, 0.35, 0)
		"mist":
			q.size = Vector2(1.9, 1.9)
			p.emission_box_extents = Vector3(3.2, 0.3, 3.2)
			p.position.y = 0.35
			col.a = 0.13
	q.material = m
	p.mesh = q
	p.color = col
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	p.color_ramp = g
	add_child(p)

# ---------------------------------------------------------------- the end
func _input(ev: InputEvent) -> void:
	if ending >= 0.0:
		return
	var press: bool = (ev is InputEventKey and ev.pressed and not ev.echo) or (ev is InputEventMouseButton and ev.pressed and ev.button_index <= 2) \
		or (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventJoypadButton and ev.pressed)
	if not press:
		return
	get_viewport().set_input_as_handled()
	if t < 0.4 or (Input.is_emulating_mouse_from_touch() and ev is InputEventMouseButton and ev.device == InputEvent.DEVICE_ID_EMULATION):
		return
	if not asked:
		asked = true
		screen.asked_at = t
		return
	want_skip()

## The second press. With friends the film stops when everyone has asked.
func want_skip() -> void:
	if not Coop.on:
		_finish()
	elif not ayes.has(Coop.I.my_id):
		Coop.I.send({"t": "cskip"})
		aye(Coop.I.my_id)

func aye(id: int) -> void:
	ayes[id] = true
	if ayes.size() >= Coop.I.count():
		_finish()

func _finish() -> void:
	if ending >= 0.0:
		return
	ending = 0.0
	t = maxf(t, sec)
	Sfx.film(null)
	_world(true)
	if video == null and is_instance_valid(e) and not e.dead:
		_pose()              # skipped or not, he ends where the film ends
	_restore()
	# the fight begins with the camera behind the hero, looking at the boss
	var h: Actor = W.hero
	rig.yaw = h.facing + PI
	rig.pitch = rig.pose["pitch"]
	screen.leave = 0.0

func _restore() -> void:
	for n in guests:
		if is_instance_valid(n):
			n.visible = true
			if n is Enemy and not n.dead:
				Fx.dust(W, n.global_position, 5, _earth(), 0.8)
	guests.clear()
	if is_instance_valid(e) and e.body:
		e.body.visible = true
		# the fight begins from where the film has left him (with friends, from where the host has him)
		if not Coop.on:
			var stood := e.body.global_position
			e.global_position = Vector3(stood.x, e.global_position.y, stood.z)
		e.body.position = Vector3.ZERO
		e.body.rotation.y = 0.0
		var to: Vector3 = W.hero.global_position - e.global_position
		e.rotation.y = atan2(to.x, to.z)
		for n in ["WepR", "WepL"]:
			var w: Node = e.body.find_child(n, true, false)
			if w:
				w.visible = true
		if _shadow:
			_shadow.visible = true
			_shadow.position = Vector3(0, 0.055, 0)
		if _held.has("pose"):
			_held["pose"].set("active", true)
		if _held.has("life"):
			e.life.influence = _held["life"]
		if not e.dead:
			e.cur_anim = ""
			e._play("Sword_Idle", 0.35)
			e.cd = maxf(e.cd, 1.2)
	_live.clear()
	for c in get_children():
		if c is Node3D and not c in _lights:
			c.queue_free()

func _close() -> void:
	if ending < 0.0:
		_restore()
		Sfx.film(null)
	_world(true)
	if W != null and W.film == self:
		W.film = null
	if is_instance_valid(rig):
		rig.film(Transform3D.IDENTITY, 0.0, 0.0)
	over.emit()
	queue_free()

func _exit_tree() -> void:
	if video != null:
		get_viewport().disable_3d = false
		Sfx.film(null)
	if W != null and is_instance_valid(W) and W.film == self:
		W.film = null

# ---------------------------------------------------------------- what is written on the screen
class Screen extends CanvasLayer:
	var film: BossIntro
	var pad: Control
	var flash := []
	var stroke := []
	var asked_at := -1.0
	var leave := -1.0

	func _ready() -> void:
		layer = 40
		pad = Control.new()
		pad.set_anchors_preset(Control.PRESET_FULL_RECT)
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(pad)
		pad.draw.connect(_paint)

	func queue_redraw() -> void:
		pad.queue_redraw()

	## Lays out the rendered film and gives the height of the black bars it leaves. It is as wide
	## as the screen, except on an upright phone, which sees the middle of it, larger.
	func _picture(sz: Vector2, tall: bool, out: float) -> float:
		var v := film.video
		var wide := 960.0 / 408.0
		var h := maxf(sz.x / wide, sz.y * 0.5) if tall else sz.x / wide
		if not tall:
			h = maxf(h, sz.y * 0.76)
		var w := h * wide
		var mid := 0.5
		for r in film.d["x"]:
			if film.t >= float(r[0]) - 0.02:
				mid = float(r[1])
		v.size = Vector2(w, h)
		v.position = Vector2(clampf(sz.x * 0.5 - w * mid, sz.x - w, 0.0), (sz.y - h) * 0.5)
		v.modulate.a = out
		return maxf(0.0, (sz.y - h) * 0.5) * out

	func _text(s: String, at: Vector2, fs: int, col: Color, k: float, edge := 10) -> void:
		var f := Fx.font()
		pad.draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, edge, Color(0.02, 0.02, 0.04, 0.8 * k))
		pad.draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col, k))

	func _wide(s: String, fs: int) -> float:
		return Fx.font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x

	func _paint() -> void:
		var sz := pad.size
		if film.video != null and not film._seen:   # black until the film's first picture
			pad.draw_rect(Rect2(Vector2.ZERO, sz), Color.BLACK)
			return
		var t := film.t
		var out := 1.0 - (smoothstep(0.0, BossIntro.OUT, film.ending) if film.ending >= 0.0 else 0.0)
		var tall := sz.y > sz.x
		var bar := sz.y * (0.085 if tall else 0.115) * out
		if film.video != null:
			bar = _picture(sz, tall, out)
		if not flash.is_empty():
			var fk := 1.0 - (t - float(flash[2])) / float(flash[1])
			if fk > 0.0:
				pad.draw_rect(Rect2(Vector2.ZERO, sz), Color(flash[0], (flash[0] as Color).a * fk * fk))
		pad.draw_rect(Rect2(0, 0, sz.x, bar), Color.BLACK)
		pad.draw_rect(Rect2(0, sz.y - bar, sz.x, bar), Color.BLACK)
		if not stroke.is_empty():
			var s: float = t - float(stroke[0])
			if s < 0.45:
				var k := 1.0 - s / 0.45
				var c := sz * 0.5
				var dir := Vector2.RIGHT.rotated(deg_to_rad(float(stroke[1])))
				var reach := sz.length() * clampf(s / 0.07, 0.0, 1.0)
				var w := float(stroke[2]) * sz.y * k
				var n := dir.orthogonal() * w
				pad.draw_colored_polygon(PackedVector2Array([c - dir * sz.length() * 0.6, c - dir * sz.length() * 0.6 + dir * reach * 0.6 + n, c - dir * sz.length() * 0.6 + dir * reach * 1.2, c - dir * sz.length() * 0.6 + dir * reach * 0.6 - n]), Color(1, 1, 1, minf(1.0, k * 1.6)))
		var d := film.d
		# the words he says
		var said := t - float(d["say_t"])
		if said > 0.0 and out > 0.0:
			var k2 := clampf(said / 0.25, 0.0, 1.0) * clampf((float(d["say"]) - said) / 0.3, 0.0, 1.0) * out
			if k2 > 0.0:
				var line := Lang.t(str(d["line"]))
				var fs := int(clampf(sz.y * 0.042, 26, 44)) if not tall else int(sz.x * 0.05)
				while _wide(line, fs) > sz.x * 0.9 and fs > 16:
					fs -= 1
				_text(line, Vector2((sz.x - _wide(line, fs)) * 0.5, sz.y - bar - sz.y * 0.035), fs, Color(1.0, 0.97, 0.9), k2, 8)
		# who he is
		var tt := t - float(d["name_t"])
		if tt > 0.0:
			var k3 := clampf(tt / 0.3, 0.0, 1.0) * out
			var col := Color(str(d["col"])).lightened(0.35)
			var full := str(film.e.d["n"])
			var parts := full.split(" ")
			var nm := parts[-1]
			var epi := parts[0] if parts.size() > 1 else ""
			if Lang.en:
				var two := Lang.t(full).split(", ")
				nm = two[0]
				epi = ", ".join(two.slice(1)) if two.size() > 1 else ""
			var big := int(sz.y * 0.15) if not tall else int(sz.x * 0.17)
			var left := sz.x * (0.07 if not tall else 0.08)
			while _wide(nm, big) > sz.x * (0.5 if not tall else 0.84) and big > 30:
				big -= 2
			big = int(big * (1.0 + 0.35 * pow(1.0 - clampf(tt / 0.22, 0.0, 1.0), 2.0)))
			var y := sz.y * (0.70 if not tall else 0.74)
			var wide := maxf(_wide(nm, big), _wide(epi, int(big * 0.3)))
			# a brush stroke under the name
			var run := clampf(tt / 0.35, 0.0, 1.0)
			var x1 := left + (wide + sz.x * 0.06) * run
			var pts := PackedVector2Array()
			for i in 13:
				pts.append(Vector2(lerpf(left - sz.x * 0.03, x1, i / 12.0), y - big * (0.92 + 0.05 * sin(i * 2.3))))
			for i in 13:
				pts.append(Vector2(lerpf(x1, left - sz.x * 0.03, i / 12.0) + (12.0 * sin(i * 5.0)), y + big * (0.28 + 0.06 * sin(i * 1.9 + 1.0))))
			if run > 0.15:       # shorter than that its rough ends would cross
				pad.draw_colored_polygon(pts, Color(0.03, 0.02, 0.03, 0.5 * k3))
			pad.draw_line(Vector2(left, y + big * 0.2), Vector2(left + wide * run, y + big * 0.2), Color(col, k3), 3.0, true)
			_text(nm, Vector2(left, y), big, Color(1.0, 0.98, 0.94), k3, 12)
			if epi != "":
				var small := int(sz.y * 0.046) if not tall else int(sz.x * 0.055)
				var k4 := clampf((tt - 0.25) / 0.3, 0.0, 1.0) * out
				_text(epi, Vector2(left + 4, y - big * 0.98), small, col, k4, 8)
		# how to skip it
		if out >= 1.0:
			var hint := ""
			if Coop.on and film.ayes.has(Coop.I.my_id):
				hint = Lang.t("等待同道 %d/%d") % [film.ayes.size(), Coop.I.count()]
			elif film.asked and t - asked_at < 2.5:
				hint = Lang.t("再按一次跳过")
			elif film.asked:
				film.asked = false
			if hint != "":
				var hs := int(clampf(sz.y * 0.03, 20, 30))
				_text(hint, Vector2(sz.x - _wide(hint, hs) - sz.x * 0.04, sz.y - bar * 0.36), hs, Color(0.85, 0.85, 0.85), 1.0, 6)

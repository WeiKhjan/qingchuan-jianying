class_name Enemy
extends Actor
## One foe: closes in, shows where it will strike, strikes, recovers.
## Numbers (health, speed, attacks) come from data/enemies.json.

const Volley := preload("res://scripts/blade_volley.gd")
const Trail := preload("res://scripts/weapon_trail.gd")
const WARN := Color(1.0, 0.32, 0.18)

var kind := ""
var d := {}                 # this enemy's row from enemies.json (elite rows are copies)
var body: Node3D
var anim: AnimationPlayer
var scorp := false
var sc := 1.0
var st := "chase"           # chase, wind, rec, dash
var t := 0.0
var tw := 1.0
var cd := 1.0
var a := {}                 # the attack being wound up
var stun := 0.0
var poise := 0.0
var elite := false
var spar := false
var born := 0.35
const Stride := preload("res://scripts/duel_stride.gd")
var footwork: Stride
var flank_side := 1.0
var circle_time := 0.0
var retreat_time := 0.0
var retreated := false
var kvel := Vector3.ZERO    # knockback
var way := Vector3.INF      # where to walk to get round what stands between, or INF
var way_t := 0.0
var dash := {}
var fx := {}                # 属性异常 (see status.gd): kind -> {"t": seconds left, ...}
var _ctl_immune := 0.0      # a boss shakes off stuns and freezes for a while after one ends
var _fx_labels: Array[Label3D] = []
var _fxn := {}              # kind -> what shows it (ice block, stars, flames...)
var sum_cd := 0.0
var tele: Array[MeshInstance3D] = []
var volley: Volley
var echo_left := 0.0
var trail: Trail
var weapon := ""
var _last_cut := ""
var blast_pts: Array = []
var gath: MeshInstance3D     # force gathering on the weapon before a blow
var _fell := false           # what comes down on the marked spots is on its way
var _ghost_t := 0.0
var _swing := false
var dt_dead := 0.0
var hook := {}              # being dragged by 蝎尾钩
var bar_bg: Sprite3D
var bar_fg: Sprite3D
var bar_lag: Sprite3D
var _lag := 1.0
var cur_anim := ""
var _meshes: Array = []
var page_rate := -1.0    # chance to drop a manual page; below 0 = the usual chance
var _flash_t := 0.0
var _lean: Tween
var react: HitReact
var life: BodyLife
var mark := 0               # 梅花印 left by 梅花飞针 (up to 3)
var mark_t := 0.0
var mark_lbl: Label3D
var down := 0.0             # seconds left of a knockdown (falling, lying, getting up)
var _rising := false
var _air := 0.0             # seconds since being launched off the feet
var rage := false           # a boss past half its health: faster, with shorter rests
const WOUND := preload("res://shaders/wound.gdshader")
var _rage_mat: ShaderMaterial
# 拳拳到肉 (see brawl.gd)
var sg := 0.0               # the 气绝 bar: blows fill it
var sgm := 1.0
var sg_t := 0.0
var dazed := 0.0            # seconds left winded, open to a 处决
var wall_cd := 0.0
var intensity := 0
var last_pattern := ""
var opened_stage := 0
var ult := false            # 绝招 under way: nothing stops it
var had_ult := false
var chirped := false        # the glint before the blow: heard, and seen
var glinted := false
var wait_t := 0.0           # standing back while those it called fight
var adds: Array = []
var hurt_n := 0             # 0 whole, 1 cracked (two thirds of its health left), 2 failing (one third)
var _hurt_t := 0.0
var stage := 1              # bosses: 1, then 2 at 60% health and 3 at 30%
var major := false          # a boss, or a map's 头目: it is not thrown about or kept off its feet
var grit := 30.0            # what its guard takes before it breaks
var long := false           # an MVP: a story boss, minutes in the beating (Brawl.LONG_HP)
var guard_t := 0.0          # 霸体: seconds in which it cannot be broken again
var mvp := false            # a boss met in earnest (Brawl.MVP)
var strung := 0             # blows strung on to the last one
var far_t := 0.0            # how long it has been kept at a distance
var spk := 1.0              # speed and attack-pace factors (stages, traits)
var cdk := 1.0
var iv := 0.0               # cannot be hurt (a boss changing stage)
var sp_cd := 0.0
var trt := ""             # elites: swift, armor, rage, poison, frost, fire
var shell := false
var raged := false
var hz_t := 1.0
var bar_sg: Sprite3D
var exe_lbl: Label3D
# 同道共战 (see coop.gd)
var nid := 0                # the number every game in the room knows this enemy by
var remote := false         # a copy: the host's game runs this enemy, this one follows
var target: Actor           # the hero it is after; none: this game's hero
var net_pos := Vector3.INF  # where the host last said it stood
var net_ry := 0.0
var net_anim := ""
var last_by := -1           # who struck it last
var last_sk := ""
# 门派争锋 (pvp.gd): what kind of unit this is, whose, and what it is after
var uk := ""                # minion, bot, camp, lord, struct, hero; "" outside a match
var tm := -1
var ally := false           # of this hero's side: his blows pass it by, and its blows pass him by
var pv := {}
var ut: Enemy               # the unit it is after
var tgid := -1              # the player's hero it is after
## The colour (and so the element, see ElemFx) of each fighter's blows.
const STRIKE := {
	"bandit": Color("e8dcc0"), "brute": Color("ff9a3c"), "zhao": Color("ff7a28"),
	"disciple": Color("7fe6dc"), "he": Color("7fe6dc"),
	"cultist": Color("ff3a58"), "liu": Color("ff3a6a"), "scorpion": Color("8ce83c"),
	"shade": Color("86d4ff"), "jianpo": Color("86d4ff"), "jianchi": Color("e4ecff"),
	"pirate": Color("4aa6ff"), "saber": Color("4aa6ff"), "huo": Color("3c98ff"),
	"escort": Color("eef2ff"), "yang": Color("ff5a40"),
	"assassin": Color("b060ff"), "guimian": Color("c050ff"), "zuoshi": Color("9a58ff"), "wuxiang": Color("ff3048"),
	"bronze": Color("ffbe3c"), "monk": Color("ffc850"), "liaochen": Color("ffc432"),
	"shen": Color("9cc8ff"), "hsdis": Color("a8ccff"), "gu": Color("a0c4ff"),
	"gaidi": Color("ffb03c"), "ge": Color("ffb42c"),
	"tangdi": Color("a868f0"), "puppet": Color("ff8c3c"), "tangqi": Color("9a5cf0"),
	"kldi": Color("8cd4ff"), "nie": Color("7cccff"),
}
const DOWN_T := 1.35
const RISE_T := 0.5
static var _flash_mat: StandardMaterial3D

static func make(k: String, opts := {}) -> Enemy:
	var e := Enemy.new()
	e.kind = k
	e.d = Game.enemies[k].duplicate(true)
	var look: Dictionary = opts.get("look", Game.enemy_looks.get(k, {}))
	e.look = look
	e.sc = float(look.get("scale", e.d.get("scale", 1.0)))
	if opts.get("elite", false):
		e.elite = true
		e.d["n"] = "精英·" + str(opts.get("name", e.d["n"]))
		e.chief = str(opts.get("chief", ""))
		if opts.has("kit"):
			e.d["atks"] = opts["kit"]
		e.d["hp"] = int(round(float(e.d["hp"]) * 3.0))
		e.d["xp"] = int(e.d["xp"]) * 3
		e.sc *= 1.22
		e.d["armor"] = 1
		e.d["poise"] = float(e.d.get("poise", 30)) + 35.0
		for at in e.d["atks"]:
			if at.has("d"):
				at["d"] = int(round(float(at["d"]) * 1.3))
	e.major = e.d.has("boss") or e.chief != ""
	if opts.get("minor", false):
		e.sc *= 0.92
	e.spar = opts.get("spar", false)
	# Difficulty, and the extra strength of training-cave enemies, on top of the base numbers.
	var df: Array = Game.DIFF[Game.diff()] if not e.spar else Game.DIFF[0]
	# 再入江湖 makes every foe of the journey stronger, and worth more.
	var again := Game.ng_mul() if not e.spar and not Coop.on else Vector3.ONE
	var hp_mul := float(df[0]) * float(opts.get("hp_mul", 1.0)) * again.x
	var dmg_mul := float(df[1]) * float(opts.get("dmg_mul", 1.0)) * again.y
	if e.d.has("boss") and not e.spar and not Coop.on and not opts.has("hp_mul"):
		var up := Brawl.match_hero(Game.enemies[k])
		hp_mul *= up.x
		dmg_mul *= up.y
	e.d["hp"] = int(round(float(e.d["hp"]) * hp_mul))
	e.d["xp"] = int(round(float(e.d["xp"]) * float(opts.get("xp_mul", 1.0)) * again.z))
	for at in e.d["atks"]:
		if at.has("d"):
			at["d"] = int(round(float(at["d"]) * dmg_mul))
		if at.has("w"):
			at["w"] = float(at["w"]) * float(df[2])
		at["rec"] = float(at.get("rec", 0.6)) * float(df[3])
	e.page_rate = float(opts.get("pages", -1.0))
	e.scorp = e.d.has("scorp")
	e.max_hp = int(e.d["hp"])
	e.hp = e.max_hp
	Brawl.setup(e, opts)
	e.hit_radius = 0.55 * e.sc
	e.cd = randf_range(0.6, 1.4)
	e.name = "Enemy_" + k
	return e

func _ready() -> void:
	team = "foe"
	collision_mask = Game.L_WORLD
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3 * sc
	cap.height = maxf(0.7, 1.7 * sc) if not scorp else 0.7
	col.shape = cap
	col.position.y = cap.height * 0.5
	add_child(col)
	Fx.contact_shadow(self, 0.7 * sc)
	if scorp:
		body = Looks.scorpion(1.0)
	else:
		weapon = str(look.get("wep", ""))
		body = Looks.body(look)
		anim = body.find_child("AnimationPlayer", true, false)
		react = body.find_child("HitReact", true, false)
		life = body.find_child("BodyLife", true, false)
		footwork = Stride.new()
		life.get_parent().add_child(footwork)
	body.scale = Vector3.ONE * sc
	add_child(body)
	if (d.has("boss") or elite) and anim and not weapon.is_empty():
		trail = Trail.new()
		trail.configure(life.get_parent(), "talon" if weapon == "claw" else weapon, Brawl.YELLOW)
		add_child(trail)
	if not d.has("boss"):
		_bar()
	_play("Sword_Idle")

## The bar over a foe's head: a framed bed, a pale trail where health was just lost,
## and a shaded fill (gold for an elite). Textures are painted once and shared.
const BAR_W := 64
const BAR_H := 9
const BAR_PX := 1.3 / BAR_W
static var _bar_tex := {}

static func bar_tex(key: String, col: Color) -> ImageTexture:
	if _bar_tex.has(key):
		return _bar_tex[key]
	var img: Image
	if key.begins_with("bed"):
		# dark bed, a metal edge lit from above, the corners cut
		img = Image.create(BAR_W + 6, BAR_H + 6, false, Image.FORMAT_RGBA8)
		var w := img.get_width()
		var h := img.get_height()
		for y in h:
			for x in w:
				var edge := mini(mini(x, w - 1 - x), mini(y, h - 1 - y))
				var corner := (x < 2 or x > w - 3) and (y < 2 or y > h - 3) and (mini(x, w - 1 - x) + mini(y, h - 1 - y)) < 2
				var c := Color(0.05, 0.03, 0.04, 0.9)
				if corner:
					c = Color(0, 0, 0, 0)
				elif edge == 0:
					c = Color(0, 0, 0, 0.75)
				elif edge <= 2:
					c = col.lightened(0.3) if y < h / 2 else col.darkened(0.3)
				img.set_pixel(x, y, c)
	else:
		img = Image.create(BAR_W, BAR_H, false, Image.FORMAT_RGBA8)
		for y in BAR_H:
			var t := y / float(BAR_H - 1)
			var c := col.lerp(Color.WHITE, 0.6 - t * 1.6) if t < 0.36 else col.darkened((t - 0.36) * 0.75)
			for x in BAR_W:
				# a notch at each quarter
				img.set_pixel(x, y, c.darkened(0.45) if x > 0 and x % (BAR_W / 4) == 0 and not key.begins_with("sg") else c)
	var tex := ImageTexture.create_from_image(img)
	_bar_tex[key] = tex
	return tex

## 试剑洞: the floor a master's shade holds (0 for everyone else), how long this fight has lasted,
## and the hero's best against this one.
var depth := 0
var clock := 0.0
var best := 0.0
var chief := ""                  # a map's 头目: the map he belongs to (wilds.gd)
var look := {}                   # what it wears, when that is not what its kind wears
var _nums: Array = []            # the numbers now over this foe

## What a blow took. The numbers before it make way upwards.
func show_number(text: String, style: String, tint := Color.WHITE, scale_k := 1.0) -> void:
	_nums = _nums.filter(func(n): return is_instance_valid(n) and not n.is_queued_for_deletion() and n.t < 0.75)
	var l := HitNumber.make(get_parent(), damage_origin(), text, style, tint, scale_k)
	for n in _nums:
		if (n as HitNumber).push < 2.4:
			n.lift((l.height() + n.height()) * 0.5 * HitNumber.LIFT * 1.1)
	_nums.append(l)

func damage_origin() -> Vector3:
	var origin := bar_bg.global_position if bar_bg else global_position + Vector3.UP * (0.9 if scorp else 2.05 * sc)
	var cam := get_viewport().get_camera_3d()
	var at := origin + Vector3.UP * 0.42
	if not cam or cam.is_position_behind(at):
		return at
	var vp := get_viewport().get_visible_rect().size
	var point := cam.unproject_position(at)
	var depth := (cam.global_position - at).dot(cam.global_basis.z)
	point.x = clampf(point.x, vp.x * 0.08, vp.x * 0.92)
	point.y = maxf(point.y, vp.y * 0.085)
	return cam.project_position(point, depth)

var _head_rig: Skeleton3D
var _head_bone := -1

func _fit_bar() -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam or cam.is_position_behind(global_position):
		return
	var crown := global_position + Vector3.UP * (0.9 if scorp else 1.88 * sc)
	if _head_bone >= 0:
		crown = _head_rig.global_transform * _head_rig.get_bone_global_pose(_head_bone).origin + Vector3.UP * (0.21 * sc)
	var vp := get_viewport().get_visible_rect().size
	var depth := (cam.global_position - crown).dot(cam.global_basis.z)
	if depth <= cam.near or minf(vp.x, vp.y) < 1.0:
		return
	var pos := cam.unproject_position(crown)
	var crown_y := pos.y
	# Fit the entire group in the safe region when a visible enemy fills
	# the view. Leave offscreen enemies offscreen.
	var chest := cam.unproject_position(global_position.lerp(crown, 0.60))
	if Rect2(Vector2.ZERO, vp).has_point(chest) or Rect2(Vector2.ZERO, vp).has_point(pos):
		pos.x = clampf(pos.x, vp.y * 0.11, vp.x - vp.y * 0.11)
		var edge := absf(pos.x / vp.x - 0.5)
		var margin := 0.15 + 0.11 * smoothstep(0.19, 0.28, edge)
		if exe_lbl and exe_lbl.visible:
			margin += 0.05
		pos.y = clampf(pos.y - vp.y * 0.038, vp.y * margin, vp.y * 0.84)
		# When pinned below the crown, draw beside the face.
		var overlap := pos.y - crown_y
		var side := 1.0 if pos.x < 0.35 * vp.x else -1.0
		pos.x += side * minf(vp.y, vp.x) * 0.19 * smoothstep(-0.025, 0.025, overlap / vp.y)
	else:
		pos.y -= vp.y * 0.038
	var anchor := cam.project_position(pos, depth)
	var unit := cam.project_position(pos - Vector2.DOWN, depth) - anchor
	if unit.is_zero_approx():
		return
	var px := minf(BAR_PX, unit.length() * vp.y * 0.17 / BAR_W)
	for bar in [bar_bg, bar_fg, bar_lag, bar_sg]:
		if bar:
			bar.global_position = anchor
			bar.pixel_size = px
	if bar_sg:
		bar_sg.global_position -= unit.normalized() * (BAR_H + 3) * px
	var rise := vp.y * 0.03
	for label in _fx_labels + [mark_lbl, exe_lbl]:
		if label and label.visible:
			var height := vp.y * (0.037 if label == exe_lbl else 0.023)
			label.pixel_size = minf(0.005, unit.length() * height / label.font_size)
			label.global_position = anchor + unit * rise
			rise += height * 1.2

func _bar() -> void:
	if life:
		_head_rig = life.get_parent()
		_head_bone = _head_rig.find_bone("Head")
	var y := (0.9 if scorp else 2.05 * sc) + 0.25
	bar_bg = _bar_sprite(bar_tex("bed_e", Color(1.0, 0.8, 0.4)) if elite else bar_tex("bed", Color(0.62, 0.52, 0.4)), y, 0)
	bar_bg.offset = Vector2(-(BAR_W + 6) * 0.5, -(BAR_H + 6) * 0.5)
	bar_bg.region_enabled = false
	bar_lag = _bar_sprite(bar_tex("lag", Color(1.0, 0.9, 0.72)), y, 1)
	bar_fg = _bar_sprite(bar_tex("spar", Color(0.36, 0.7, 1.0)) if spar else bar_tex("elite", Color(1.0, 0.66, 0.16)) if elite else bar_tex("foe", Color(0.86, 0.2, 0.16)), y, 2)
	bar_bg.visible = elite
	bar_fg.visible = elite
	bar_lag.visible = elite

func _bar_sprite(tex: Texture2D, y: float, prio: int) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tex
	s.centered = false
	s.offset = Vector2(-BAR_W * 0.5, -BAR_H * 0.5)
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, BAR_W, BAR_H)
	s.pixel_size = BAR_PX
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.render_priority = prio
	s.position.y = y
	add_child(s)
	return s

var _clip_rate := 1.0

func _play(nm: String, blend := 0.15, speed := 1.0) -> void:
	if anim == null or not anim.has_animation(nm):
		return
	if nm == cur_anim:
		# The same stride at another pace (slowed, hurried): carry on from where it is.
		if absf(speed - _clip_rate) > 0.04 and anim.current_animation == nm:
			_clip_rate = speed
			anim.play(nm, -1.0, speed)
		return
	cur_anim = nm
	_clip_rate = speed
	anim.play(nm, blend, speed)

## The stride that carries this body at `sp` metres a second without its feet sliding:
## a bigger frame covers more ground with each step.
func _gait(sp: float, blend := 0.2) -> void:
	var v := sp / maxf(0.5, sc)
	var clip := "Sprint" if v > 5.6 else "Jog_Fwd" if v > 1.9 else "Walk"
	_play(clip, blend, clampf(v / (5.9 if v > 5.6 else 3.6 if v > 1.9 else 1.1), 0.6, 1.6))

## Plays a clip from its first frame even when it is already playing.
func _replay(nm: String, blend := 0.05, speed := 1.0) -> void:
	if anim == null or not anim.has_animation(nm):
		return
	cur_anim = nm
	anim.play(nm, blend, speed)
	anim.seek(0.0, true)

func face() -> float:
	return rotation.y

## Can this enemy be knocked off its feet?
func floors() -> bool:
	return not scorp and not d.has("armor") and not d.has("boss") and not d.has("float") and anim != null

func _process(_dt: float) -> void:
	if bar_bg and bar_bg.visible and not dead:
		_fit_bar()
	# While the world holds its breath on a hit, the struck body shudders in place.
	var W = Game.world
	if W == null or body == null or d.has("float") or scorp or W.film != null:
		return
	if hold > 0.0 and _flash_t > 0.0 and not dead:
		body.position.x = randf_range(-0.025, 0.025)
		body.position.z = randf_range(-0.025, 0.025)
	elif body.position.x != 0.0 or body.position.z != 0.0:
		body.position.x = 0.0
		body.position.z = 0.0

func fwd() -> Vector3:
	return Vector3(sin(rotation.y), 0, cos(rotation.y))

## The hero this enemy is after: with friends, the one the host's game chose.
func foe() -> Actor:
	if target != null and is_instance_valid(target) and not target.is_queued_for_deletion():
		return target
	return Game.world.hero

## A copy walks to where the host's game says the enemy is.
func _follow(dt: float) -> Vector3:
	if net_pos == Vector3.INF:
		return Vector3.ZERO
	var dv := net_pos - global_position
	dv.y = 0.0
	if dv.length() > 5.0:
		global_position = Vector3(net_pos.x, global_position.y, net_pos.z)
		return Vector3.ZERO
	rotation.y = lerp_angle(rotation.y, net_ry, minf(1.0, dt * 10.0))
	if net_anim != "" and stun <= 0.0:
		_play(net_anim, 0.2)
	var v := dv * 6.0
	return v.limit_length(12.0)

func strike_col() -> Color:
	return STRIKE.get(kind, Color(1.0, 0.6, 0.45))

## Where its weapon's point is (or its fist, or its sting).
func _tip() -> Vector3:
	if trail and trail.blades.size() and is_instance_valid(trail.blades[0]):
		return trail.blades[0].global_transform * trail.offsets[0]
	return global_position + Vector3(0, 0.9 if scorp else 1.5 * sc, 0) + fwd() * 0.4

func clear_tele() -> void:
	if is_instance_valid(gath):
		gath.queue_free()
	gath = null
	_fell = false
	volley = null
	echo_left = 0.0
	for n in tele:
		if is_instance_valid(n):
			n.hide()
			n.queue_free()
	tele.clear()

## Damage from the hero. Returns what was dealt (after rounding).
func hit(dmg: float, kb: float, dir: Vector3, heavy: bool, pb := 1.0, o := {}) -> int:
	if dead or iv > 0.0:
		return 0
	var n := maxi(1, int(round(dmg)))
	var exact: bool = o.get("exact", false)
	if fx.has("break") and not exact:
		n = int(round(n * 1.3))
	if shell and not exact:
		n = maxi(1, int(round(n * 0.4)))      # 甲: most of it glances off until the armour breaks
	if fx.has("freeze") and heavy and not o.get("net", false):
		n = _shatter(n)
	hp -= n
	if d.has("armor"):
		if guard_t <= 0.0:
			poise += n * (1.6 if heavy else 1.0) * pb * (2.0 if fx.has("break") else 1.0)
		if poise >= grit and not ult:
			poise = 0.0
			if mvp:
				guard_t = Brawl.GUARD + 1.1
			stun = 1.1
			_interrupt()
			Fx.number(Game.world, global_position + Vector3(0, 2.6 * sc, 0), "破防", Color(1, 0.9, 0.5))
			kb *= 1.4
			Sfx.play("parry")
		else:
			kb *= 0.12
			Sfx.play("clang")
	else:
		stun = maxf(stun, 0.55 if heavy else 0.32)
		if st in ["wind", "dash"] or echo_left > 0.0:
			_interrupt()
			cd = maxf(cd, 0.35)
		dash = {}
	kvel += dir * kb * (0.2 if fx.has("freeze") else 1.0)
	_flinch(dir, heavy)
	if react:
		react.kick(dir, (0.55 if heavy else 0.32) * (0.35 if d.has("armor") else 1.0))
	if bar_fg:
		bar_bg.visible = true
		bar_fg.visible = true
		bar_lag.visible = true
	if hp > 0 and not o.get("exe", false):
		Brawl.stagger(self, n, heavy, str(o.get("sk", "")))
	if hp <= 0:
		# The killing blow throws the body the way it was struck.
		kvel += dir * (7.0 if heavy else 3.5)
		_air = 0.0 if heavy and floors() else 9.0
	elif heavy and floors() and kb >= 5.0 and hook.is_empty():
		# A heavy blow takes it off its feet: thrown back, down, then up again.
		down = DOWN_T
		_rising = false
		_air = 0.0
		stun = maxf(stun, DOWN_T)
		kvel += dir * kb * 0.35
		_replay("Death01", 0.06, 2.3)
	elif stun > 0.0 and not scorp and down <= 0.0 and anim_rate() > 0.0:
		_replay("Hit_Head" if heavy or randf() < 0.35 else "Hit_Chest", 0.04, 1.3)
	return n

## A red heat on the body for the rest of the fight (a boss in its last stage).
func heat() -> void:
	_wounds(1.0, Color(1.0, 0.16, 0.1), 0.15)

## Cracks over the body: the further gone, the more of them and the redder.
func _wounds(depth_: float, tint: Color, sheen := 0.0) -> void:
	if _rage_mat == null:
		_rage_mat = ShaderMaterial.new()
		_rage_mat.shader = WOUND
	_rage_mat.set_shader_parameter("depth", depth_)
	_rage_mat.set_shader_parameter("tint", tint)
	_rage_mat.set_shader_parameter("heat", sheen)
	if _meshes.is_empty() and body:
		_meshes = body.find_children("*", "MeshInstance3D", true, false)
	for m in _meshes:
		if is_instance_valid(m):
			(m as MeshInstance3D).material_overlay = _fx_mat()

## How a boss fares can be read off its body, without a look at the bar: cracks and sparks with
## two thirds of its health left, smoke and a limp with one third.
func _hurt_tick(dt: float) -> void:
	var W = Game.world
	var n := 2 if hp <= max_hp / 3.0 else 1 if hp <= max_hp * 2.0 / 3.0 else 0
	if n > hurt_n:
		hurt_n = n
		if n == 1:
			_wounds(0.3, Color(1.0, 0.6, 0.25))
		elif not rage:
			_wounds(0.8, Color(1.0, 0.2, 0.12), 0.06)
		if _meshes.is_empty() and body:
			_meshes = body.find_children("*", "MeshInstance3D", true, false)
		if _flash_t <= 0.0:
			for m in _meshes:
				if is_instance_valid(m):
					(m as MeshInstance3D).material_overlay = _fx_mat()
		Fx.burst(W, _mid(), 20, Color(1.0, 0.7, 0.35), 6.0, 0.5)
		Sfx.play("clang")
	if hurt_n == 0:
		return
	_hurt_t -= dt
	if _hurt_t <= 0.0:
		_hurt_t = randf_range(0.5, 1.1) if hurt_n == 1 else randf_range(0.25, 0.45)
		var at := _mid() + Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.4), randf_range(-0.3, 0.3)) * sc
		Fx.burst(W, at, 3, Color(1.0, 0.72, 0.35), 3.0, 0.35)
		if hurt_n == 2 and Q.level > 0:
			Fx.dust(W, at, 2, Color(0.2, 0.17, 0.17), 0.5 * sc)

## Flesh-and-blood enemies bleed; spirits, bronze men and sparring partners do not.
func bleeds() -> bool:
	return not spar and not scorp and not d.has("armor") and not Game.enemy_looks.get(kind, {}).get("ghost", false)

## The body flashes white for an instant and rocks back from the blow.
func _flinch(dir: Vector3, heavy: bool) -> void:
	if _flash_mat == null:
		_flash_mat = Fx.glow(Color(1, 0.96, 0.9), 0.22, false)
	if _meshes.is_empty():
		for m in body.find_children("*", "MeshInstance3D", true, false):
			_meshes.append(m)
	for m in _meshes:
		if is_instance_valid(m):
			(m as MeshInstance3D).material_overlay = _flash_mat
	_flash_t = 0.09 if heavy else 0.06
	# Lean away from the blow, then recover.
	var local := global_transform.basis.inverse() * dir
	var k := 0.2 if heavy else 0.1
	if d.has("armor"):
		k *= 0.4
	if _lean:
		_lean.kill()
	_lean = create_tween()
	_lean.tween_property(body, "rotation", Vector3(-local.z * k, 0, local.x * k) if scorp else Vector3(local.z * k, 0, -local.x * k), 0.05)
	_lean.tween_property(body, "rotation", Vector3.ZERO, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

## 霸体: back on its feet, and not to be broken again for a while.
func steady() -> void:
	if not mvp or dead:
		return
	poise = 0.0
	guard_t = Brawl.GUARD
	Fx.number(Game.world, global_position + Vector3(0, 2.9 * sc, 0), "霸体", Color(1.0, 0.72, 0.3), 80)
	if not Brawl.flag("t_grit"):
		Game.say("霸体！刚破防或气绝过的强敌，几秒内打不断。先闪开红圈，掐准时机拼黄圈。")
	Fx.ring(Game.world, global_position, 2.4, Color(1.0, 0.72, 0.3), 0.4)

func _interrupt() -> void:
	if trail:
		trail.follow(false)
	blast_pts.clear()
	st = "chase"
	ult = false
	a = {}
	dash = {}
	clear_tele()

## Stops whatever it was doing and stands dazed for a while.
func daze(sec: float) -> void:
	afflict("stun", sec)

func poison(dps: float, sec: float, burst_on_death := false) -> void:
	if Coop.on:
		Coop.I.afflicted(self, "poison", sec, dps, burst_on_death)
	Coop.depth += 1
	_poison(dps, sec, burst_on_death)
	Coop.depth -= 1

func _poison(dps: float, sec: float, burst_on_death: bool) -> void:
	if dead:
		return
	var p: Dictionary = fx.get("poison", {})
	if not p.is_empty() and float(p["dps"]) > dps and float(p["t"]) > sec * 0.5:
		p["t"] = maxf(float(p["t"]), sec)
		return
	fx["poison"] = {"t": sec, "dps": dps, "tk": 0.5, "bd": burst_on_death or p.get("bd", false)}
	if p.is_empty():
		_fx_pop("poison")
	_fx_refresh()

# ---------------------------------------------------------------- 属性异常
func _top() -> Vector3:
	return global_position + Vector3(0, 1.2 if scorp else 2.45 * sc, 0)

func _mid() -> Vector3:
	return global_position + Vector3(0, 0.45 if scorp else 1.1 * sc, 0)

## Puts a status on this foe (see status.gd). `dps` is for burning and bleeding.
func afflict(k: String, sec: float, dps := 0.0) -> void:
	if k == "poison":
		if sec > 0.0:
			poison(dps, sec)
		return
	if Coop.on:
		Coop.I.afflicted(self, k, sec, dps)
	Coop.depth += 1
	_afflict(k, sec, dps)
	Coop.depth -= 1

func _afflict(k: String, sec: float, dps: float) -> void:
	if dead or sec <= 0.0:
		return
	var W = Game.world
	if k == "bleed" and not bleeds():
		return
	if k == "poison":
		poison(dps, sec)
		return
	if k in Status.CONTROL:
		if _ctl_immune > 0.0:
			Fx.number(W, _top(), "抵抗", Color(0.78, 0.78, 0.78), 46)
			return
		sec *= 0.4 if major else 0.7 if elite else 1.0
	var had := fx.has(k)
	match k:
		"chill":
			if fx.has("freeze"):
				return
			fx.erase("burn")
			var n := int(fx.get("chill", {}).get("n", 0)) + 1
			if n >= 3:
				# Cold on cold: the body locks in ice.
				fx.erase("chill")
				afflict("freeze", 2.4)
				return
			fx["chill"] = {"t": sec, "n": n}
			Fx.burst(W, _mid(), 6, Status.col("chill"), 2.5, 0.5, 1.2)
		"burn":
			if fx.has("freeze") or fx.has("chill"):
				_steam(dps)
				if dead:
					return
			if fx.has("poison"):
				_toxic_blast()
				if dead:
					return
			var b: Dictionary = fx.get("burn", {})
			fx["burn"] = {"t": maxf(sec, float(b.get("t", 0.0))), "dps": maxf(dps, float(b.get("dps", 0.0))), "tk": float(b.get("tk", 0.5))}
		"bleed":
			var b: Dictionary = fx.get("bleed", {})
			fx["bleed"] = {"t": sec, "n": mini(3, int(b.get("n", 0)) + 1), "dps": maxf(dps, float(b.get("dps", 0.0))), "tk": float(b.get("tk", 0.5))}
		"break":
			fx["break"] = {"t": maxf(sec, float(fx.get("break", {}).get("t", 0.0)))}
			if not had:
				Fx.burst(W, _mid(), 10, Status.col("break"), 5.0, 0.4)
				Sfx.play("clang")
		"freeze", "seal", "stun":
			fx[k] = {"t": maxf(sec, float(fx.get(k, {}).get("t", 0.0)))}
			stun = maxf(stun, sec)
			_interrupt()
			if k == "freeze":
				fx.erase("burn")
				fx.erase("chill")
				Fx.burst(W, _mid(), 18, Status.col("freeze"), 5.0, 0.6, 1.5)
				Sfx.play("parry")
			elif k == "seal":
				Fx.burst(W, _mid(), 8, Status.col("seal"), 3.0, 0.4)
	if not had or k == "chill":
		_fx_pop(k)
	_fx_refresh()

## The name of a status rising from the foe when it takes hold.
func _fx_pop(k: String) -> void:
	var t: String = Status.KINDS[k][0]
	if k == "chill":
		t += "×%d" % int(fx.get("chill", {}).get("n", 1))
	Fx.number(Game.world, _top() + Vector3(0, 0.2, 0), t, Status.col(k), 54)

## A heavy blow on a frozen foe breaks the ice, and the body with it.
func _shatter(n: int) -> int:
	var W = Game.world
	fx.erase("freeze")
	stun = minf(stun, 0.3)
	Fx.burst(W, _mid(), 34, Color(0.8, 0.95, 1.0), 9.0, 0.7, 1.4)
	Fx.ring(W, global_position, 2.2, Status.col("freeze"), 0.4)
	Fx.number(W, _top() + Vector3(0, 0.45, 0), "碎冰", Color(0.7, 0.95, 1.0), 92)
	Sfx.play("parry")
	Sfx.play("boom")
	W.shake(0.5)
	W.hitstop(0.08)
	_fx_refresh()
	return int(round(n * 1.7)) + int(Game.attack() * 0.8)

## Fire meets ice: the cold boils off in a scalding burst.
func _steam(dps: float) -> void:
	var W = Game.world
	fx.erase("freeze")
	fx.erase("chill")
	stun = minf(stun, 0.2)
	Fx.burst(W, _mid(), 26, Color(0.95, 0.95, 0.95), 4.0, 0.9, 2.0, Vector3.ZERO, false)
	Fx.number(W, _top() + Vector3(0, 0.45, 0), "冰火", Color(1.0, 0.75, 0.6), 84)
	Sfx.play("boom")
	_fx_damage(dps * 3.0 + Game.attack() * 1.2, Color(1.0, 0.8, 0.65), 72)

## Fire on a poisoned foe: the poison bursts out onto everyone near.
func _toxic_blast() -> void:
	var W = Game.world
	var p: Dictionary = fx["poison"]
	fx.erase("poison")
	var dps := float(p["dps"])
	var at := global_position
	Fx.ring(W, at, 3.4, Status.col("poison"), 0.5)
	Fx.burst(W, at + Vector3(0, 0.8, 0), 30, Status.col("poison"), 8.0, 0.7)
	Fx.burst(W, at + Vector3(0, 0.8, 0), 16, Status.col("burn"), 7.0, 0.5)
	Fx.number(W, _top() + Vector3(0, 0.45, 0), "毒爆", Color(0.75, 1.0, 0.35), 92)
	Sfx.play("boom")
	W.shake(0.45)
	var dmg := dps * 4.0 + Game.attack() * 0.8
	for e in W.foes():
		if e.global_position.distance_to(at) < 3.4:
			if e != self:
				e.poison(dps, 4.0)
			e._fx_damage(dmg * (1.0 if e == self else 0.6), Status.col("poison"), 72)

## Damage from a status (it does not stagger). Returns true if it killed.
func _fx_damage(amt: float, c: Color, size := 56) -> bool:
	if dead:
		return true
	var W = Game.world
	var n := maxi(1, int(round(amt * (1.3 if fx.has("break") else 1.0))))
	hp -= n
	Fx.number(W, global_position + Vector3(0, 1.7 * sc, 0), str(n), c, size)
	if bar_fg:
		bar_bg.visible = true
		bar_fg.visible = true
		bar_lag.visible = true
	if hp <= 0:
		var p: Dictionary = fx.get("poison", {})
		var at := global_position
		W.kill_enemy(self)
		if p.get("bd", false):
			W.add_cloud(at, 2.4, 3.0, float(p["dps"]))
		return true
	return false

## How fast this foe moves and acts: cold slows it, ice and sealed points stop it.
func anim_rate() -> float:
	if fx.has("freeze") or fx.has("seal"):
		return 0.0
	return 1.0 - 0.2 * int(fx.get("chill", {}).get("n", 0))

## The pace of a boss's stroke: it draws back, holds quite still, and falls all at once.
func beat() -> float:
	return Brawl.Tactics.beat(t, tw) if mvp and st == "wind" else 1.0

func _fx_tick(dt: float) -> bool:
	if _ctl_immune > 0.0:
		_ctl_immune -= dt
	if fx.is_empty():
		return false
	var W = Game.world
	var changed := false
	for k in fx.keys():
		if not fx.has(k):
			continue
		var s: Dictionary = fx[k]
		s["t"] = float(s["t"]) - dt
		if s.has("tk"):
			s["tk"] = float(s["tk"]) - dt
			if float(s["tk"]) <= 0.0:
				s["tk"] = 0.5
				var per := float(s["dps"]) * 0.5
				match k:
					"bleed":
						per *= int(s["n"])
						# Running opens the wounds.
						if Vector2(velocity.x, velocity.z).length() > 1.0:
							per *= 2.0
						Fx.burst(W, _mid(), 4, Color(0.6, 0.05, 0.04), 2.0, 0.5, -0.5, Vector3.ZERO, false)
					"burn":
						Fx.burst(W, _mid(), 7, Status.col("burn"), 2.5, 0.55, 2.5)
					"poison":
						Fx.burst(W, _mid(), 4, Status.col("poison"), 1.5, 0.6, 2.0)
				if _fx_damage(per, Status.col(k), 52 if k == "bleed" else 56):
					return true
		if float(s["t"]) <= 0.0:
			fx.erase(k)
			changed = true
			if k in Status.CONTROL:
				stun = minf(stun, 0.05)
				if major:
					_ctl_immune = 6.0 if mvp else 4.0
			if k == "freeze":
				Fx.burst(W, _mid(), 12, Color(0.8, 0.95, 1.0), 4.0, 0.5)
	for k in _fxn:
		Status.animate(_fxn[k], dt)
	if changed:
		_fx_refresh()
	return false

func _fx_mat() -> Material:
	for k in ["freeze", "seal", "burn", "chill", "poison"]:
		if fx.has(k):
			return Status.mat(k)
	return _rage_mat

## Brings the glow, the ice, the stars and the names over the head up to date.
func _fx_refresh() -> void:
	if body == null:
		return
	if _meshes.is_empty():
		_meshes = body.find_children("*", "MeshInstance3D", true, false)
	if _flash_t <= 0.0:
		var m := _fx_mat()
		for mi in _meshes:
			if is_instance_valid(mi):
				(mi as MeshInstance3D).material_overlay = m
	# The ice block, the stars, the flames...
	var h := 0.8 if scorp else 1.85 * sc
	var w := 0.6 if scorp else 0.36 * sc
	for k in Status.KINDS:
		if fx.has(k) and not _fxn.has(k):
			var v := Status.visual(k, h, w)
			if v:
				add_child(v)
				_fxn[k] = v
		elif not fx.has(k) and _fxn.has(k):
			_fxn[k].queue_free()
			_fxn.erase(k)
	# The names, stacked over the health bar.
	var shown := []
	for k in Status.KINDS:
		if fx.has(k):
			shown.append(k)
	while _fx_labels.size() < mini(shown.size(), 2):
		var l := Label3D.new()
		l.font = Fx.font()
		l.font_size = 30
		l.pixel_size = 0.005
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.outline_size = 10
		l.outline_modulate = Color(0, 0, 0, 0.8)
		l.render_priority = 2
		add_child(l)
		_fx_labels.append(l)
	var y0 := (0.9 if scorp else 2.05 * sc) + 0.42
	for i in _fx_labels.size():
		var l := _fx_labels[i]
		l.visible = i < shown.size()
		if l.visible:
			var k: String = shown[i]
			l.text = str(Status.KINDS[k][0]) + ("×%d" % int(fx[k]["n"]) if k in ["chill", "bleed"] and int(fx[k]["n"]) > 1 else "")
			l.modulate = Status.col(k)
			l.position.y = y0 + i * 0.18

func die() -> void:
	if trail:
		trail.follow(false)
	if footwork:
		footwork.influence = 0.0
	dead = true
	dt_dead = 0.0
	fx.clear()
	_fx_refresh()
	a = {}
	dash = {}
	clear_tele()
	if bar_fg:
		bar_bg.visible = false
		bar_fg.visible = false
		bar_lag.visible = false
	collision_layer = 0
	if down > 0.0 and not _rising:
		return   # already falling: let the same fall finish
	cur_anim = ""
	_play("Death01", 0.08, 1.5)

func _pick(dist: float) -> Dictionary:
	var ok := []
	var W = Game.world
	for at in d["atks"]:
		var good := false
		match at["ty"]:
			"arc": good = dist < float(at["r"]) + 0.6
			"slam": good = dist < float(at["r"]) * 0.9
			"charge": good = dist > 2.5 and dist < float(at.get("len", 8)) + 1.0
			"wave": good = dist > 3.0 and dist < 16.0
			"blast": good = dist < 14.0
			"spirit": good = sp_cd <= 0.0 and Brawl.Tactics.spirit_in_range(at, dist)
			"nova": good = dist < 9.0 and sp_cd <= 0.0
			"summon": good = W.alive() < 5 and hp < max_hp * 0.65 and sum_cd <= 0.0
		if good:
			ok.append(at)
	if major and not ok.is_empty():
		var first := _opener() if opened_stage != stage else ""
		return Brawl.Tactics.choose(ok, first, last_pattern, intensity > 0 and dist > 6.0, dist)
	return ok.pick_random() if ok.size() else {}

## A boss will not be worn down from afar: it crosses the ground in one bound, lands a step
## short of the hero, and only then winds up, so the blow can still be read.
func _leap(hero: Node3D) -> void:
	far_t = 0.0
	var W = Game.world
	var back := global_position - hero.global_position
	back.y = 0.0
	var to: Vector3 = W.ways.open_spot(hero.global_position + back.normalized() * 2.6 * sc)
	Fx.ring(W, global_position, 2.0, strike_col(), 0.4)
	Fx.burst(W, global_position + Vector3.UP, 14, strike_col(), 5.0, 0.4)
	global_position = Vector3(to.x, 0.05, to.z)
	rotation.y = atan2(-back.x, -back.z)
	Fx.ring(W, global_position, 3.0, strike_col(), 0.45)
	Fx.burst(W, global_position + Vector3.UP, 18, strike_col(), 6.0, 0.4)
	Sfx.play("dodge")
	cd = 0.25
	way = Vector3.INF
	way_t = 0.0

func _pattern(attack: Dictionary) -> String:
	return Brawl.Tactics.pattern(attack)

func _opener() -> String:
	return Brawl.Tactics.opener(stage, Brawl.BOSS_SPIRIT.has(kind))

func cue_progress() -> float:
	if echo_left > 0.0:
		return 1.0 - echo_left / Volley.SECOND_DELAY
	return clampf(1.0 - t / tw, 0.0, 1.0) if st == "wind" else 0.0

func boss_cue() -> String:
	if not d.has("boss") or dead or dazed > 0.0 or a.is_empty():
		return ""
	if echo_left > 0.0:
		return Lang.t("剑气再起 · 换位")
	if st != "wind":
		return ""
	match _pattern(a):
		"arc": return Lang.t("横斩 · 迎击")
		"chain": return Lang.t("慢刀 · 且慢" if a.has("late") else "连斩 · 迎击") + "  %d/3" % (3 - int(a.ch))
		"slam": return Lang.t("绝招 · 远避" if ult else "震地 · 闪避")
		"ring": return Lang.t("回环 · 入圈")
		"charge": return Lang.t("突进 · 迎击")
		"nova": return Lang.t("剑气 · 穿隙") + "  1/2"
		"wave": return Lang.t("剑浪 · 侧闪")
		"blast": return Lang.t("落击 · 离圈")
		"summon": return Lang.t("召援 · 戒备")
		"spirit":
			var spirit := Lang.t(str(Brawl.AO[a.sect][0]))
			match a.sh:
				"spot": return spirit + Lang.t(" · 离圈")
				"line": return spirit + Lang.t(" · 侧闪")
				"cone": return spirit + Lang.t(" · 绕后")
	return ""

func _warn_volley(second := false) -> void:
	var radial: bool = a.ty == "nova"
	volley = Volley.new(radial, int(a.get("n", 1)))
	add_child(volley)
	tele.append(volley)
	if second:
		echo_left = Volley.SECOND_DELAY
	_aim_volley()

func _aim_volley() -> void:
	var angle := rotation.y - (volley.count - 1) * volley.spacing * 0.5
	if a.ty == "nova":
		angle = Volley.STEP * 0.5 if echo_left > 0.0 else 0.0
	volley.aim(Game.world, global_position, angle)

func _fire_volley() -> void:
	_release_light()
	var radial: bool = a.ty == "nova"
	var col := strike_col()
	if radial:
		Fx.ring(Game.world, volley.origin, 3.0, col, 0.35, not ally)
	Pvp.cur = self
	volley.release(Game.world, float(a.d), col)
	Pvp.cur = null
	Sfx.play("swing")
	clear_tele()

func _physics_process(dt: float) -> void:
	var W = Game.world
	if W == null or W.frozen() or (hold > 0.0 and not Coop.on):
		return
	dt *= W.time_scale()
	if dt <= 0.0:
		return
	var real_dt := dt
	var cold := 1.0 - 0.2 * int(fx.get("chill", {}).get("n", 0))   # 寒霜 slows wind-ups, rests and steps
	dt *= cold
	if _flash_t > 0.0:
		_flash_t -= dt
		if _flash_t <= 0.0:
			for m in _meshes:
				if is_instance_valid(m):
					(m as MeshInstance3D).material_overlay = _fx_mat()
	if dead:
		if dt_dead < 0.55 and dt_dead + dt >= 0.55 and not scorp:
			Fx.dust(W, global_position, 7, Color(0.62, 0.56, 0.48), 1.2 * sc)
		dt_dead += dt
		kvel *= exp(-dt * 4.0)
		if _air < 0.34 and not scorp and not d.has("float"):
			_air += dt
			body.position.y = maxf(0.0, sin(_air / 0.34 * PI)) * 0.3
		if dt_dead < 0.8:
			velocity = kvel
			velocity.y = 0.0 if is_on_floor() else -9.0
			move_and_slide()
			W.keep_inside(self)
		if dt_dead > 0.9:
			body.position.y -= dt * 1.2
		if scorp:
			body.rotation.z = minf(3.0, dt_dead * 8.0)
		if dt_dead > 1.7:
			queue_free()
		return
	if born > 0.0:
		if born == 0.35 and Q.level > 0:
			Fx.dust(W, global_position, 4, Color("b39d77"), 0.85)
		born -= dt
	if bar_fg and bar_fg.visible:
		var hf := clampf(float(hp) / max_hp, 0.0, 1.0)
		_lag = hf if _lag < hf else maxf(hf, _lag - real_dt * 0.45)
		bar_fg.region_rect = Rect2(0, 0, BAR_W * hf, BAR_H)
		bar_lag.region_rect = Rect2(0, 0, BAR_W * _lag, BAR_H)
	sum_cd -= dt
	if life and W.hero:
		# eyes on the hero; heavy breathing once the fight is on
		var hp3: Vector3 = foe().global_position
		life.watch(hp3 + Vector3(0, 1.45, 0), dazed <= 0.0 and stun <= 0.0 and hp3.distance_squared_to(global_position) < 260.0)
		life.breath = 1.8
		# 气绝: bent over and swaying, with nothing left to hold the guard up.
		var spent := dazed > 0.0 and down <= 0.0 and not dead
		life.amount = 1.0 if spent or dazed <= 0.0 else 0.0
		life.bend_to = Vector3(0.46 + 0.06 * sin(W.now * 3.3), 0.0, 0.16 * sin(W.now * 1.7)) if spent else Vector3.ZERO
		if open():
			life.bend_to = Vector3(0.36 + 0.05 * sin(W.now * 5.0), 0.0, 0.0)      # the weapon is down and the shoulders sag: strike now
			life.breath = 3.0
		elif hurt_n == 2 and not spent and st == "chase" and dash.is_empty():
			life.bend_to = Vector3(0.14, 0.0, 0.16 * sin(W.now * 6.5))              # a limp
		if spent and stun > 0.0 and anim_rate() > 0.0 and cur_anim not in ["Hit_Head", "Hit_Chest", "Idle"]:
			_play("Idle", 0.3, 0.55)
	if major and not spar and not scorp:
		_hurt_tick(dt)
	if Brawl.tick(self, dt):
		return
	if trail:
		var strike: bool = st == "wind" and a.ty in ["arc", "charge", "slam", "wave", "nova"] and t < minf(0.17, tw * 0.42)
		var follow: bool = st == "rec" and a.has("rec") and float(a.rec) - t < 0.08 and a.ty in ["arc", "slam", "wave", "nova"]
		trail.follow(strike or follow or st == "dash")
	# Keep the second volley on the world clock. Interrupts and death remove
	# the marker and the pending strike together, including on co-op copies.
	if echo_left > 0.0:
		echo_left -= real_dt
		if echo_left <= 0.0:
			_fire_volley()
		else:
			volley.ink.set_shader_parameter("progress", cue_progress())
	if d.has("float"):
		body.position.y = 0.35 + sin(W.now * 2.0) * 0.12
	if scorp:
		body.position.y = absf(sin(W.now * 9.0 + position.x)) * 0.04
	var sidestep := false
	var move := Vector3.ZERO
	var driven := false
	if uk != "" and Coop.pvp and not remote and stun <= 0.0 and hook.is_empty() and dash.is_empty() and st == "chase":
		var mv = Coop.I.pv.drive(self, dt)
		if mv != null:
			move = mv
			driven = true
	var hero: Actor = foe()
	var to := hero.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var want := atan2(to.x, to.z)
	if not hook.is_empty() or driven:
		pass
	elif stun > 0.0:
		stun -= dt
		if down > 0.0:
			down -= dt
			if _air < 0.34:
				_air += dt
				body.position.y = maxf(0.0, sin(_air / 0.34 * PI)) * 0.3
			if not _rising and down <= RISE_T:
				_rising = true
				body.position.y = 0.0
				if anim.has_animation("KipUp") and randf() < 0.5:
					cur_anim = "KipUp"
					anim.play("KipUp", 0.08, (1.17 - 0.3) / RISE_T)
					anim.seek(0.3, true)
				else:
					anim.play("Death01", 0.05, -anim.current_animation_position / (RISE_T - 0.08))
			if down <= 0.0:
				stun = minf(stun, 0.0)
		if stun <= 0.0:
			down = 0.0
			cur_anim = ""
	elif remote and st == "chase" and dash.is_empty():
		move = _follow(dt)
	elif hero.dead:
		_play("Sword_Idle")
	elif not dash.is_empty():
		dash["t"] -= dt
		_ghost_t -= dt
		if _ghost_t <= 0.0 and Q.level > 0:
			_ghost_t = 0.13 if Q.is_mobile else 0.075
			Fx.afterimage(W, _meshes, strike_col(), 0.3, 0.42)
		move = dash["dir"] * float(dash["sp"])
		_play("Sprint", 0.05, 1.3)
		# each game judges the charge against its own hero
		var me: Actor = W.hero
		var md := World._d2(me.global_position, global_position)
		if is_instance_valid(W.pillars) and major and W.pillars.struck(global_position + (dash["dir"] as Vector3) * 0.5, hit_radius + 0.35):
			Brawl.ran_into(self)
			return
		if not dash["hit"] and not me.dead and md < 1.1 + hit_radius and W._clear_sight(self):
			dash["hit"] = true
			if not ally and Brawl.try_clash(self):
				dash = {}
				return
			Pvp.cur = self
			W.hurt_hero(float(dash["dmg"]), global_position)
			Pvp.cur = null
		# hurt_hero can strike back (e.g. the bell art's counter), which clears the dash.
		if not dash.is_empty() and dash["t"] <= 0.0:
			dash = {}
			st = "rec"
			t = _rest()
	elif st == "chase":
		cd -= dt
		way_t -= dt
		if way_t <= 0.0:
			way_t = 0.35 + randf() * 0.1
			if W.ways.solid_at(global_position, 0.05):
				# whatever put it inside a wall, it could never be reached there
				var out: Vector3 = W.ways.open_spot(global_position)
				global_position = Vector3(out.x, 0.05, out.z)
				kvel = Vector3.ZERO
			way = W.ways.step(global_position, hero.global_position)
		var head := want            # a blow is still aimed at the hero
		if way != Vector3.INF:
			head = atan2(way.x - global_position.x, way.z - global_position.z)
		rotation.y = rotate_toward(rotation.y, head, dt * (5.0 if d.has("boss") else 7.0))
		var boss := major
		var agile := not boss and not scorp and not d.has("armor") and not spar
		# A wounded fighter can disengage once without invulnerability.
		if agile and not retreated and hp < max_hp * 0.35 and dist < 2.4 and Game.diff() > 0:
			retreated = true
			retreat_time = 0.36
			cd = maxf(cd, 0.68)
		circle_time = maxf(0.0, circle_time - dt)
		retreat_time = maxf(0.0, retreat_time - dt)
		var waits := false
		if wait_t > 0.0:
			# its men fight first: it stands back and watches, unless the hero comes to it
			wait_t -= dt
			adds = adds.filter(func(m): return is_instance_valid(m) and not m.dead)
			if adds.is_empty():
				wait_t = 0.0
				cd = maxf(cd, 0.6)
			waits = wait_t > 0.0 and dist > 3.6
		if mvp and not waits:
			far_t = far_t + dt if dist > 6.0 else maxf(0.0, far_t - dt * 2.0)
			if far_t > float(Brawl.Tactics.PURSUIT[intensity]) * (1.0 if stage < 3 else 0.6) and cd < 0.5:
				_leap(hero)
				return
		var at := _pick(dist) if cd <= 0.0 and not waits else {}
		if not at.is_empty() and at.ty != "summon":
			var behind_cover: bool = W._blocked(_mid(), hero.global_position + Vector3.UP * 1.3)
			var pressure := Brawl.attackers(self) if not boss else 0
			var limit := (1 if Game.diff() == 0 or not W.fight.is_empty() else 2) + (Coop.I.count() - 1 if Coop.on else 0)
			if behind_cover and boss and is_instance_valid(W.pillars) and W.pillars.between(global_position, hero.global_position):
				# a pillar will not stop it, or so it thinks
				var run := (d["atks"] as Array).filter(func(x): return x["ty"] == "charge" and dist > 2.5 and dist < float(x.get("len", 8)) + 3.0)
				if not run.is_empty():
					at = run[0]
					behind_cover = false
			if behind_cover or pressure >= limit:
				at = {}
				cd = 0.48
				circle_time = 0.45
			elif agile and pressure > 0:
				# Stagger starts so one warning does not hide the other.
				for other in W.enemies:
					if is_instance_valid(other) and other != self and other.st == "wind" and other.tw - other.t < 0.24:
						at = {}
						cd = 0.29
						circle_time = 0.28
						break
		if not at.is_empty():
			_wind(at, want, hero.global_position)
		else:
			var pref := 2.4 * sc if boss else 1.7
			if waits:
				_play("Sword_Idle", 0.2)
			elif way != Vector3.INF and retreat_time <= 0.0:
				# round the wall first; there is no fighting through it
				var ws := float(d["sp"]) * spk
				move = fwd() * ws
				_gait(ws)
			elif retreat_time > 0.0 or (circle_time > 0.0 and dist < 6.0 and not scorp):
				sidestep = true
				var lateral := Vector3(to.z,0,-to.x).normalized() * flank_side
				move = lateral * 2.05 + to.normalized() * (-1.9 if retreat_time > 0.0 else clampf(dist - 2.8,-1.1,1.1))
				_play("Sword_Idle", 0.14)
			elif dist > pref:
				var sp := float(d["sp"]) * spk * (0.85 if W.near > 3 and not major else 1.0)
				move = fwd() * sp
				_gait(sp)
			else:
				_play("Sword_Idle", 0.2)
	elif st == "wind":
		t -= dt
		var pr := 1.0 - t / tw
		var ty: String = a["ty"]
		if pr < 0.55 + intensity * 0.05 and ty in ["arc", "charge", "wave"]:
			rotation.y = rotate_toward(rotation.y, want, dt * (2.4 + intensity * 0.7 if major else 2.0))
		if volley:
			_aim_volley()
		for n in tele:
			if is_instance_valid(n):
				var mat := n.material_override as ShaderMaterial
				mat.set_shader_parameter("progress", clampf(pr, 0.0, 1.0))
		if is_instance_valid(gath):
			gath.global_position = _tip()
			(gath.material_override as ShaderMaterial).set_shader_parameter("t", clampf(pr, 0.0, 1.0))
		if ty == "blast" and not _fell and t < 0.34:
			_fell = true
			for p in blast_pts:
				tele.append(ElemFx.fall(W, p, _blast_col(), maxf(0.05, t), 1.2 if d.has("boss") else 1.0))
		if mvp and Brawl.Tactics.held(tw):
			# heard, then seen, then struck
			if not chirped and t < Brawl.Tactics.HOLD + Brawl.Tactics.STRIKE + Brawl.Tactics.CHIRP:
				chirped = true
				Sfx.play("glint")
			if not glinted and t < Brawl.Tactics.HOLD + Brawl.Tactics.STRIKE:
				glinted = true
				if Game.state.get("flashes", true):
					Fx.glint(W, _tip(), Color(1.0, 0.85, 0.4) if ty in ["arc", "charge"] else Color(1.0, 0.45, 0.3), 1.0 if a.has("late") else 0.75)
		if t <= 0.0:
			_exec()
	elif st == "rec":
		# Only shorten the recovery after an attack, never the warning,
		# phase change, stagger or the second volley.
		t -= dt / float(Brawl.Tactics.RECOVERY[intensity]) if not a.is_empty() and echo_left <= 0.0 else dt
		if t <= 0.0:
			st = "chase"
			cd = (randf_range(0.3, 0.9) if major else randf_range(0.7, 1.6)) * cdk
			if mvp:
				# a string of blows, then a real opening
				var most: int = Brawl.FLURRY[stage - 1]
				if Brawl.Tactics.heavy(a):
					strung = 0              # never straight on out of a heavy blow
					cd = maxf(cd, 0.3)
				elif strung < most and randf() < float(Brawl.Tactics.FOLLOW_UP[intensity]):
					strung += 1
					cd = 0.08
				elif strung > 0:
					strung = 0
					cd = maxf(cd, 0.95)
			a = {}
			cur_anim = ""
	if _fx_tick(real_dt):
		return
	var thrown := kvel.length() > 8.0 and wall_cd <= 0.0
	kvel *= exp(-dt * 7.0)
	velocity = move * cold + kvel
	velocity.y = 0.0 if is_on_floor() else -9.0
	var start := global_position
	move_and_slide()
	if footwork:
		if sidestep:
			footwork.travel((global_position - start).rotated(Vector3.UP,-rotation.y) / sc, dt)
			if is_on_wall():
				flank_side *= -1.0
				circle_time = 0.0
		else:
			footwork.settle(dt)
	var hit_wall := false
	if thrown:
		for i in get_slide_collision_count():
			if absf(get_slide_collision(i).get_normal().y) < 0.5:
				hit_wall = true
	if remote and net_pos != Vector3.INF and st != "chase":
		var off := net_pos - global_position
		off.y = 0.0
		global_position += off * minf(1.0, dt * 2.5)
	var before := global_position
	W.keep_inside(self)
	if thrown and (hit_wall or before.distance_to(global_position) > 0.02):
		Brawl.wall_slam(self)

func _wind(at: Dictionary, want: float, target: Vector3, pts := []) -> void:
	var W = Game.world
	clear_tele()
	blast_pts = []
	a = at
	st = "wind"
	t = float(at["w"])
	tw = t
	chirped = false
	glinted = false
	rotation.y = want
	var ty: String = at["ty"]
	if major:
		last_pattern = _pattern(at)
		if last_pattern == _opener():
			opened_stage = stage
	var col := WARN if major or not at.has("col") else Game.col(int(at["col"]))
	if ty in ["arc", "charge"]:
		col = Brawl.YELLOW          # yellow can be met with a swing (拼招); red must be dodged
	match ty:
		"arc":
			tele.append(Fx.warn_arc(self, float(at["r"]) + 0.45, float(at["a"]), col, true))
		"nova", "wave":
			_warn_volley()
		"spirit":
			# the beast rises as the warning shows, and lands as it ends
			blast_pts = pts.duplicate() if not pts.is_empty() else [Vector3(target.x, 0, target.z)]
			match str(at["sh"]):
				"cone": tele.append(Fx.warn_arc(self, float(at["r"]) + 0.3, float(at["a"]), col))
				"line":
					var lane := Fx.warn_lane(self, float(at["len"]) + 0.8, float(at["wd"]) + 0.6, col)
					lane.position.z = -0.5
					tele.append(lane)
				"spot":
					var c0 := Fx.warn_circle(W, float(at["r"]) + 0.3, col)
					c0.global_position = blast_pts[0] + Vector3.UP * c0.position.y
					tele.append(c0)
			SpiritFx.spawn(W, str(at["kind"]), global_position, want, blast_pts[0], Brawl.AO[at["sect"]][2], t / 0.55)
		"slam":
			tele.append(Fx.warn_circle(self, float(at["r"]) + 0.4, col))
		"ring":
			tele.append_array(Fx.warn_ring(self, float(at["r"]), float(at["r2"]), col))
			Brawl.teach("t_ring", Brawl.Tactics.RING_TIP)
		"charge":
			tele.append(Fx.warn_lane(self, float(at.get("len", 8)), 2.0 * (1.1 + hit_radius), col, true))
		"blast":
			blast_pts = [Vector3(target.x, 0, target.z)]
			if not pts.is_empty():
				blast_pts = pts.duplicate()
			else:
				var extra := int(at.get("n", 1)) - 1
				var spread := randf_range(-0.38, 0.38) if intensity > 0 and extra > 0 else 0.0
				for i in extra:
					var offset := Brawl.Tactics.rain_offset(want, i, extra, spread) if intensity > 0 else Vector2.RIGHT.rotated(randf_range(0, TAU)) * randf_range(2.5, 4.5)
					blast_pts.append(Vector3(target.x + offset.x, 0, target.z + offset.y))
			for p in blast_pts:
				var c := Fx.warn_circle(W, float(at["r"]) + 0.3, col)
				c.global_position = p + Vector3.UP * c.position.y
				tele.append(c)
		"summon":
			if major:
				tele.append(Fx.warn_circle(self, 3.0, Color("ae7cff")))
	if major and Game.state.get("flashes", true):
		for n in tele:
			var mat := n.material_override as ShaderMaterial
			if mat.shader == Fx.WARNING:
				mat.set_shader_parameter("lit_cast", true)
	if Coop.on:
		Coop.I.wound(self, at, want, target)
	if Q.level > 0 and tw > 0.3:
		if Game.state.get("flashes", true):
			gath = ElemFx.gather(W, _tip(), strike_col(), (1.1 if d.has("boss") else 0.8) * (1.2 if ty in ["slam", "blast", "nova", "spirit"] else 1.0))
	if at.has("late"):
		Brawl.teach("t_late", Brawl.Tactics.LATE_TIP)
	if major:
		Sfx.play(Brawl.Tactics.CUE.get(_pattern(at), "warn"))
	cur_anim = ""
	if anim:
		var clip := _attack_clip()
		var contact := float(WuxiaBody.IMPACT.get(clip, 0.9))
		_replay(clip, minf(0.09, tw * 0.25), contact / maxf(0.01, tw))

## Use a distinct preparation for each threat. A three-cut sequence always
## changes hand or stroke, even when the same enemy attacks twice in a row.
func _attack_clip() -> String:
	match a.ty:
		"charge":
			if weapon in ["spear", "staff"]:
				return "Spear_Lunge"
			return "Melee_Uppercut" if weapon == "claw" else "Sword_Dash"
		"slam", "ring": return "Sword_GroundPound"
		"wave": return "Sword_Heavy_C" if weapon in ["glaive", "big"] else "Sword_GroundPound"
		"nova": return "Sword_Regular_C"
		"blast": return "Bow_Draw" if weapon == "bow" else "OverhandThrow"
		"spirit", "summon": return "Spell_Simple_Shoot"
	if a.has("ch"):
		var seq := ["Sword_Regular_A", "Sword_Regular_B", "Sword_Heavy_C"]
		if weapon == "twin":
			seq = ["Sword_Light_A", "Sword_Light_B", "Sword_Light_C"]
		elif weapon == "big":
			seq = ["Sword_Heavy_A", "Sword_Heavy_B", "Sword_Heavy_C"]
		return seq[clampi(2 - int(a.ch), 0, 2)]
	if kind == "zhao":
		return "Sword_Heavy_A"
	var opts: Array = WuxiaBody.FOE_ATTACKS.get(weapon, WuxiaBody.FOE_ATTACKS.sword)
	if weapon == "spear":
		opts = ["Spear_Thrust_A", "Spear_Thrust_B"]
	if weapon == "claw":
		opts = ["Melee_Hook", "Melee_Uppercut"]
	# A bow repeats its one draw. Excluding it would alternate arrows with sword cuts.
	var available := opts.filter(func(c): return (opts.size() == 1 or c != _last_cut) and anim.has_animation(c))
	_last_cut = available.pick_random() if not available.is_empty() else "Sword_Regular_A"
	return _last_cut

## The mark a cut leaves, by what is in the hand: a claw rakes, a spear stabs,
## a scorpion stings, a great blade drags the ground.
func _cut_fx() -> void:
	var W = Game.world
	var col := strike_col()
	var r := float(a["r"])
	var arc := deg_to_rad(float(a["a"]))
	var y := 1.0 * sc
	if scorp:
		Fx.beam(W, global_position + fwd() * 0.5, rotation.y, r - 0.3, 0.34, col, 0.22, 0.75)
		ElemFx.spray(W, global_position + fwd() * r * 0.8 + Vector3(0, 0.6, 0), ElemFx.POISON, col, 7, 3.0)
	elif weapon == "spear" and arc < 1.4:
		for da in [-0.2, 0.0, 0.2]:
			Fx.beam(W, global_position + fwd() * 0.7, rotation.y + da * arc, r - 0.4, 0.3 if da == 0.0 else 0.14, col, 0.2, y + da)
	elif weapon == "claw":
		var up := randf() < 0.5
		for i in [-1, 0, 1]:
			Fx.slash(W, global_position, rotation.y, r, arc, col, 0.17, y + i * 0.17, 0.4 if up else -0.4, up, 0.78, not ally)
	else:
		_swing = not _swing
		Fx.slash(W, global_position, rotation.y, r, arc, col, 0.24 if weapon in ["big", "glaive"] else 0.2, y, 0.3 if _swing else -0.3, _swing, 0.3, not ally)
		if weapon in ["big", "glaive", "staff"]:
			Fx.dust(W, global_position + fwd() * r * 0.6, 4, Color(0.62, 0.56, 0.48), 0.9)

func _rest() -> float:
	return Brawl.Tactics.rest(a, intensity) if mvp else float(a.get("rec", 0.6))

## A heavy blow is over and the body has not recovered: the time to strike back.
func open() -> bool:
	return mvp and st == "rec" and not a.is_empty() and echo_left <= 0.0 and Brawl.Tactics.heavy(a)

## What follows on this blow, if anything does. The host's game decides, and tells the others.
func _then() -> void:
	if a.get("spent", false):
		ult = false
		if not remote:
			Brawl.kneel(self)
		return
	if remote or not a.has("then"):
		return
	_wind(a["then"], rotation.y, foe().global_position)

## Those it called are coming on: it springs back out of their way.
func _stand_back() -> void:
	var W = Game.world
	wait_t = Brawl.Tactics.WAIT
	var away: Vector3 = global_position - foe().global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else -fwd()
	var to: Vector3 = W.ways.open_spot(global_position + away * 6.0)
	if not W.ways.inside(to):
		return
	Fx.ring(W, global_position, 2.0, strike_col(), 0.4)
	global_position = Vector3(to.x, 0.05, to.z)
	W.keep_inside(self)
	Fx.dust(W, global_position, 8, Color(0.62, 0.56, 0.48), 1.2)
	Sfx.play("dodge")

func _blast_col() -> Color:
	return Game.col(int(a["col"])) if a.has("col") else strike_col()

## Health was lost to something other than a hero's blow (门派争锋: a unit, a tower).
func struck_show() -> void:
	if bar_fg:
		bar_bg.visible = true
		bar_fg.visible = true
		bar_lag.visible = true
	_flash_t = maxf(_flash_t, 0.0)

func _exec() -> void:
	Pvp.cur = self
	_exec2()
	Pvp.cur = null

## Respond to the cast itself, including misses. The warning shader carries
## a moving glow for the full wind-up, even when particles are exhausted.
func _release_light() -> void:
	if not major or not Game.state.get("flashes", true):
		return
	var W = Game.world
	for marker in tele:
		if is_instance_valid(marker):
			Fx.boss_pulse(W, marker)
	var col := _blast_col()
	var r := float(a.get("r", 3.0))
	if a.ty == "spirit":
		col = Brawl.AO[a.sect][2]
	if a.ty == "blast" or a.get("sh") == "spot":
		for i in blast_pts.size():
			Fx.boss_light(W, blast_pts[i], col, r, i == 0)
	else:
		var at := global_position
		if a.ty in ["arc", "charge"] or a.get("sh") in ["line", "cone"]:
			at += fwd() * minf(2.0, r * 0.6)
		if a.ty == "summon":
			col = Color("ae7cff")
		Fx.boss_light(W, at, col, r, true)

func _exec2() -> void:
	var W = Game.world
	if volley == null:
		_release_light()
		clear_tele()
	var hero: Actor = W.hero
	var f := fwd()
	var to := hero.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	st = "rec"
	t = _rest()
	var dmg := float(a.get("d", 0))
	match a["ty"]:
		"arc":
			_cut_fx()
			Sfx.play("swing")
			var met := false
			if dist < float(a["r"]) + 0.45 and W._clear_sight(self) and (dist < 0.5 or to.normalized().dot(f) >= cos(deg_to_rad(float(a["a"])) * 0.5)):
				met = not ally and Brawl.try_clash(self)
				if not met:
					W.hurt_hero(dmg, global_position)
			if met:
				return
			var tg := foe()
			if int(a.get("ch", 0)) > 0 and not tg.dead and not remote:
				# 连斩: straight into the next cut, a step closer
				var b: Dictionary = Brawl.Tactics.next_cut(a)
				var tt := tg.global_position - global_position
				tt.y = 0.0
				if tt.length() > float(a["r"]) * 0.6:
					kvel += tt.normalized() * 6.0
				_wind(b, atan2(tt.x, tt.z), tg.global_position)
		"spirit":
			sp_cd = 7.0
			var scol: Color = Brawl.AO[a["sect"]][2]
			var got := false
			var src := global_position
			match str(a["sh"]):
				"cone":
					got = dist < float(a["r"]) + 0.3 and (dist < 0.8 or to.normalized().dot(f) >= cos(deg_to_rad(float(a["a"])) * 0.5))
					Fx.slash(W, global_position, rotation.y, float(a["r"]), deg_to_rad(float(a["a"])), scol, 0.3, 1.2, 0.0, false, 0.2, not ally)
				"line":
					var along := to.dot(f)
					got = along > -0.5 and along < float(a["len"]) + 0.3 and absf(to.x * f.z - to.z * f.x) < float(a["wd"]) * 0.5 + 0.3
					ElemFx.rush(W, global_position, rotation.y, float(a["len"]), float(a["wd"]), scol, 0.45, not ally)
					for i in 4:
						var x: Vector3 = global_position + f * float(a["len"]) * (i + 0.5) / 4.0
						var wd := float(a["wd"])
						var against := not ally
						W.delay(i * 0.05, func(): Fx.ring(W, x, wd * 0.8, scol, 0.4, against))
				"spot":
					src = blast_pts[0] if blast_pts.size() else global_position
					var hd0: Vector3 = hero.global_position - src
					hd0.y = 0.0
					got = hd0.length() < float(a["r"]) + 0.3
					ElemFx.quake(W, src, float(a["r"]) + 0.4, scol, not ally)
					Fx.burst(W, src + Vector3(0, 0.5, 0), 26, scol, 9.0, 0.5)
			blast_pts = []
			W.shake(0.7)
			Sfx.play("boom")
			if got and not W._blocked(src + Vector3.UP, hero.global_position + Vector3.UP):
				W.hurt_hero(dmg, src)
		"nova":
			sp_cd = 6.0
			W.shake(0.5)
			_fire_volley()
			_warn_volley(true)
		"slam":
			ElemFx.quake(W, global_position, float(a["r"]), strike_col(), not ally)
			W.shake(0.6 if d.has("boss") else 0.35)
			Sfx.play("boom")
			if dist < float(a["r"]) + 0.4 and W._clear_sight(self):
				W.hurt_hero(dmg, global_position)
			_then()
		"ring":
			ElemFx.quake(W, global_position, float(a["r2"]), strike_col(), not ally)
			Fx.ring(W, global_position, float(a["r2"]), strike_col(), 0.45, not ally)
			W.shake(0.6)
			Sfx.play("boom")
			if dist > float(a["r"]) and dist < float(a["r2"]) + 0.3:
				W.hurt_hero(dmg, global_position)
			_then()
		"charge":
			ElemFx.rush(W, global_position, rotation.y, float(a.get("len", 8)), 2.0 * (1.1 + hit_radius), strike_col(), 0.46, not ally)
			_ghost_t = 0.0
			dash = {"t": 0.3, "dir": f, "sp": float(a.get("len", 8)) / 0.3, "dmg": dmg, "hit": false}
			st = "dash"
		"blast":
			for p in blast_pts:
				ElemFx.strike(W, p, float(a["r"]), _blast_col(), not ally)
				var hd: Vector3 = hero.global_position - p
				hd.y = 0.0
				if hd.length() < float(a["r"]) + 0.3 and not W._blocked(p + Vector3.UP, hero.global_position + Vector3.UP):
					W.hurt_hero(dmg, p)
			W.shake(0.35)
			Sfx.play("boom")
			blast_pts = []
		"wave":
			_fire_volley()
		"summon":
			sum_cd = 28.0 if long else 8.0
			if remote:
				return          # the host's game brings the helpers
			for i in 2:
				var an2 := randf_range(0, TAU)
				var m: Enemy = W.spawn_enemy(str(a["k"]), global_position + Vector3(cos(an2) * 3.0, 0, sin(an2) * 3.0))
				adds.append(m)
				if not W.fight.is_empty():
					W.fight["list"].append(m)
			if mvp:
				_stand_back()
			Fx.ring(W, global_position, 4.0, Color(0.7, 0.45, 1.0), 0.5, not ally)

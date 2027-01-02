extends Actor
## Player movement, weapon chains, dodge rolls and martial arts.

const SPEED := 6.6
const JOG_SPEED := 4.5
const GOLD := Color(1.0, 0.84, 0.4)

## Per weapon class: duration, hit time, damage, knockback, arc (degrees),
## reach, heavy, effect, and whether the last blow has a level-5 finisher.
const COMBOS := {
	"sword": [
		{"d": 0.42, "h": 0.15, "dm": 1.0, "kb": 6, "ang": 150, "r": 2.8, "fx": "slash"},
		{"d": 0.42, "h": 0.16, "dm": 1.1, "kb": 6, "ang": 150, "r": 2.8, "fx": "slash"},
		{"d": 0.56, "h": 0.19, "dm": 0.8, "kb": 7, "ang": 360, "r": 3.0, "fx": "spin"},
		{"d": 0.68, "h": 0.34, "dm": 2.1, "kb": 14, "ang": 80, "r": 3.6, "hv": true, "fx": "slam", "fin": true}],
	"blade": [
		{"d": 0.46, "h": 0.17, "dm": 1.15, "kb": 7, "ang": 150, "r": 2.9, "fx": "slash"},
		{"d": 0.44, "h": 0.16, "dm": 1.1, "kb": 7, "ang": 160, "r": 2.9, "fx": "slash"},
		{"d": 0.58, "h": 0.2, "dm": 0.9, "kb": 8, "ang": 360, "r": 3.1, "fx": "spin"},
		{"d": 0.72, "h": 0.36, "dm": 2.4, "kb": 16, "ang": 110, "r": 3.6, "hv": true, "fx": "slam", "fin": true}],
	"spear": [
		{"d": 0.38, "h": 0.15, "dm": 1.0, "kb": 7, "ang": 46, "r": 4.3, "fx": "thrust"},
		{"d": 0.5, "h": 0.2, "dm": 0.8, "kb": 6, "ang": 46, "r": 4.3, "fx": "thrust"},
		{"d": 0.62, "h": 0.22, "dm": 0.9, "kb": 9, "ang": 360, "r": 3.9, "fx": "spin"},
		{"d": 0.7, "h": 0.36, "dm": 2.2, "kb": 15, "ang": 50, "r": 4.8, "hv": true, "fx": "thrust", "big": true, "fin": true}],
	"glaive": [
		{"d": 0.6, "h": 0.24, "dm": 1.5, "kb": 10, "ang": 150, "r": 3.9, "fx": "slash", "hv": true},
		{"d": 0.6, "h": 0.24, "dm": 1.4, "kb": 10, "ang": 210, "r": 3.9, "fx": "slash"},
		{"d": 0.86, "h": 0.3, "dm": 0.85, "kb": 9, "ang": 360, "r": 4.1, "fx": "spin"},
		{"d": 0.86, "h": 0.46, "dm": 3.0, "kb": 20, "ang": 120, "r": 4.2, "hv": true, "fx": "slam", "fin": true}],
	"staff": [
		{"d": 0.36, "h": 0.14, "dm": 0.9, "kb": 9, "ang": 60, "r": 3.4, "fx": "thrust"},
		{"d": 0.44, "h": 0.17, "dm": 1.0, "kb": 10, "ang": 210, "r": 3.4, "fx": "slash"},
		{"d": 0.8, "h": 0.3, "dm": 0.5, "kb": 5, "ang": 360, "r": 3.1, "fx": "spin", "hits": 3},
		{"d": 0.7, "h": 0.36, "dm": 2.0, "kb": 18, "ang": 360, "r": 3.4, "hv": true, "fx": "slam", "fin": true}],
	# Every plain shot of a bow is an arrow: "r" is how far it flies, "n" how many leave the string.
	"bow": [
		{"d": 0.40, "h": 0.16, "dm": 0.8, "kb": 3, "ang": 60, "r": 14.0, "fx": "shot"},
		{"d": 0.40, "h": 0.16, "dm": 0.85, "kb": 3, "ang": 60, "r": 14.0, "fx": "shot"},
		{"d": 0.50, "h": 0.20, "dm": 0.6, "kb": 3, "ang": 60, "r": 14.0, "fx": "shot", "n": 2},
		{"d": 0.74, "h": 0.40, "dm": 2.0, "kb": 12, "ang": 60, "r": 18.0, "hv": true, "fx": "shot", "pierce": true, "fin": true}],
	"talon": [
		{"d": 0.26, "h": 0.1, "dm": 0.65, "kb": 3, "ang": 130, "r": 2.3, "fx": "slash"},
		{"d": 0.26, "h": 0.1, "dm": 0.65, "kb": 3, "ang": 130, "r": 2.3, "fx": "slash"},
		{"d": 0.3, "h": 0.12, "dm": 0.8, "kb": 4, "ang": 130, "r": 2.4, "fx": "slash"},
		{"d": 0.34, "h": 0.13, "dm": 0.9, "kb": 5, "ang": 150, "r": 2.4, "fx": "slash"},
		{"d": 0.56, "h": 0.28, "dm": 2.0, "kb": 12, "ang": 100, "r": 3.0, "hv": true, "fx": "slam", "fin": true}],
	"twin": [
		{"d": 0.3, "h": 0.12, "dm": 0.75, "kb": 4, "ang": 150, "r": 2.7, "fx": "slash"},
		{"d": 0.3, "h": 0.12, "dm": 0.75, "kb": 4, "ang": 150, "r": 2.7, "fx": "slash"},
		{"d": 0.38, "h": 0.15, "dm": 1.0, "kb": 6, "ang": 120, "r": 2.8, "fx": "slash"},
		{"d": 0.5, "h": 0.18, "dm": 0.7, "kb": 6, "ang": 360, "r": 3.0, "fx": "spin"},
		{"d": 0.62, "h": 0.32, "dm": 1.9, "kb": 13, "ang": 90, "r": 3.4, "hv": true, "fx": "slam", "fin": true}],
}
## How long each art takes to perform (seconds), and the clip that goes with it.
const CAST := {
	"arc": [0.46, "Sword_Regular_A"], "palm": [1.05, "Punch_Cross"], "tide": [0.85, "Sword_GroundPound"], "star": [1.15, "Spear_Thrust_A"],
	"bell": [0.6, "Shield_OneShot"], "fly": [0.5, "OverhandThrow"], "claw": [0.6, "Melee_Hook"], "lie": [0.8, "Sword_GroundPound"],
	"xuan": [0.9, "Melee_Knee"], "zhi": [0.42, "Spell_Simple_Shoot"], "gui": [0.7, "Spell_Simple_Shoot"], "chun": [0.65, "Spell_Simple_Shoot"],
	"lian": [0.7, "Spell_Simple_Shoot"], "dupalm": [0.55, "Melee_Hook"], "duwu": [0.5, "OverhandThrow"], "liuyun": [0.7, "Spell_Simple_Shoot"],
	"chunyang": [0.95, "Spell_Simple_Shoot"], "fuhu": [1.0, "Melee_Hook"], "fanyin": [0.9, "Spell_Simple_Shoot"], "qingying": [0.6, "Spear_Lunge"],
	"hanyue": [0.75, "Sword_Light_C"], "xiegou": [0.85, "OverhandThrow"], "juanchao": [0.95, "Sword_Regular_C"], "qianxing": [0.8, "Spear_Thrust_A"],
	"guajian": [0.55, "Spear_Lunge"], "luoyan": [1.05, "Sword_Aerial_A"], "lianhua": [0.9, "Sword_Regular_C"], "pofeng": [1.1, "Sword_Heavy_A"],
	"xingyu": [0.45, "OverhandThrow"], "jili": [0.5, "OverhandThrow"], "hanfeng": [0.55, "Sword_Heavy_B"], "binghe": [0.8, "Sword_GroundPound"],
	"xiewei": [0.5, "Spear_Lunge"], "duanlang": [0.75, "Sword_Heavy_B"], "hengsao": [0.7, "Sword_Regular_C"], "yunxia": [0.7, "Spell_Simple_Shoot"],
	"dubao": [0.7, "Sword_GroundPound"], "chuanlin": [0.4, "Spear_Lunge"], "zuibu": [1.0, "Sword_Heavy_D"], "huixuan": [0.45, "OverhandThrow"],
	"binglao": [0.6, "Spell_Simple_Shoot"],
	"lianzhu": [0.84, "OverhandThrow"], "chuanyun": [0.6, "OverhandThrow"], "jianyu": [0.7, "OverhandThrow"],
}
const ARROW_SPEED := 34.0

## The clip for each blow of each weapon's combo (Animation Library 2, and the
## spear strikes we captured from video). Missing clips fall back to the old pair.
const COMBO_CLIPS := {
	"sword": ["Sword_Regular_A", "Sword_Regular_B", "Sword_Regular_C", "Sword_GroundPound"],
	"blade": ["Sword_Heavy_A", "Sword_Heavy_B", "Sword_Regular_C", "Sword_Heavy_C"],
	"spear": ["Spear_Thrust_A", "Spear_Thrust_B", "Sword_Regular_C", "Spear_Lunge"],
	"glaive": ["Sword_UpperCut", "Sword_Heavy_B", "Sword_Regular_C", "Sword_Heavy_D"],
	"staff": ["Spear_Thrust_A", "Sword_UpperCut", "Sword_Regular_C", "Sword_Heavy_D"],
	"talon": ["Melee_Hook", "Punch_Jab", "Melee_Knee", "Melee_Uppercut", "Melee_Combo"],
	"twin": ["Sword_Light_A", "Sword_Light_B", "Sword_Light_C", "Sword_Regular_C", "Sword_GroundPound"],
	"bow": ["Bow_Draw", "Bow_Draw", "Bow_Draw", "Bow_Draw"],
}

## When the blow lands inside each clip (see WuxiaBody.IMPACT).
const IMPACT := WuxiaBody.IMPACT

## How quickly a run picks up and dies away (metres a second, each second).
const RUN_ACCEL := 62.0
const RUN_BRAKE := 78.0
var _run := Vector3.ZERO
var _bowp: Node

const DuelStride := preload("res://scripts/duel_stride.gd")
var footwork: DuelStride
var stride_rate := 1.0
var model: Node3D
var anim: AnimationPlayer
var skel: Skeleton3D
var cam_yaw := 0.0
var touch_move := Vector2.ZERO   # set by the touch layer
var controls_on := true          # false while a menu or dialogue is open
var cur_anim := ""
var spin := 0.0                  # extra turn of the body during whirling moves
var facing := PI
var atk := -1
var at := 0.0
var ahit := 0
var aq := false
var last_i := -1
var last_t := -9.0
var roll := 0.0
var roll_dir := Vector3.ZERO
var rcd := 0.0
var perf := false
var dashing := {}
var cast := {}
var cds := {}
var shield := 0.0
var buf := {}
var regen := {}
var reg_t := 0.0
var orb := {}
var kvel := Vector3.ZERO
var buf_a := 0.0
var buf_d := 0.0          # a dodge asked for a moment too early: it comes as soon as it can
var sip := 0.0            # 金创药 on its way down: a hero who drinks stands still for it
var mercy := true         # 一线生机: one blow that would fell a healthy hero leaves a breath of life
var salve_cd := 0.0
var bell_mesh: MeshInstance3D
var want_attack := false
# 拳拳到肉 (see brawl.gd)
var sw_t := -9.0            # the moment of the last swing, for 拼招
var exe := {}               # a 处决 in progress
var chain := {}             # the last sect art cast: {sect, k, t}
var ao := {}                # the 奥义 in force: {k, t}
var slow_t := 0.0           # caught in frost
var want_dodge := false
var want_skill := -1

var _swing_n := 0
var react: HitReact
var life: BodyLife
var _hem: ShaderMaterial
var _drape := Vector3.ZERO
var _drape_rate := Vector3.ZERO
var _last_yaw := 0.0
var emp := {}               # 借势: {sect, until} - the next plain blow carries the last art's sect
var st2 := {}               # a second press waits: {k, start, until, ...}
var guide := preload("res://scripts/art_guide.gd").new()
var charge := {}            # an art being gathered: {k, i, t}
var ward := 0.0             # 护体真气 from healing past full: soaks this much damage
var ward_t := 0.0
var bell_abs := 0.0         # what 金钟罩 has soaked so far (feeds its second press)
var multi := {}             # 雪岭寒锋's three sweeps: {n, until}
var last_dash := -9.0
var held_fn := Callable()   # (slot) -> bool, set by main: is that art's button still down?
var _pf := 0.0              # facing and speed a frame ago, for the lean into a turn or a start
var _ps := 0.0
var _tilt := Vector3.ZERO
var stagger := 0.0          # seconds of reeling from a blow: no attacking, no walking
var down := 0.0             # seconds left of a knockdown
var _rising := false
var _air := 9.0
var _flash_t := 0.0
const WeaponTrail := preload("res://scripts/weapon_trail.gd")
var _trail: WeaponTrail
var _step_d := 0.0          # ground covered since the last footfall
var _ghost_t := 0.0         # time until the next 残影
var _meshes: Array = []
static var _hurt_mat: StandardMaterial3D
const DOWN_T := 1.15
const RISE_T := 0.45

func _ready() -> void:
	team = "hero"
	collision_mask = Game.L_WORLD
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.8
	col.shape = cap
	col.position.y = 0.9
	add_child(col)
	add_child(guide)
	Fx.contact_shadow(self, 0.76)
	rebuild()
	Game.look_changed.connect(rebuild)

## Dresses the hero in whatever is worn now.
func rebuild() -> void:
	want_skill = -1     # a queued slot may now hold another art
	_interrupt_art()
	if model:
		model.queue_free()
	if _trail:
		_trail.queue_free()
	var look := Looks.hero_look()
	model = Looks.body(look)
	# A sect's build: 少林 broad and tall, 星宿 small.
	model.scale = Vector3.ONE * float(look.get("scale", 1.0))
	add_child(model)
	model.rotation.y = facing
	anim = model.find_child("AnimationPlayer", true, false)
	skel = model.find_child("Skeleton3D", true, false)
	react = model.find_child("HitReact", true, false)
	life = model.find_child("BodyLife", true, false)
	_bowp = skel.get_node_or_null("WeaponPose") if look.get("wep") == "bow" else null
	var skirt := skel.get_node_or_null("RobeHem") as MeshInstance3D
	_hem = null
	if skirt:
		# Only the local hero needs a private material. NPCs share the static one.
		_hem = skirt.mesh.surface_get_material(0).duplicate()
		skirt.material_override = _hem
	_drape = Vector3.ZERO
	_drape_rate = Vector3.ZERO
	_last_yaw = facing
	footwork = DuelStride.new()
	footwork.name = "DuelStride"
	skel.add_child(footwork)
	_trail = WeaponTrail.new()
	_trail.configure(skel, Game.wc_cur(), _wcol())
	add_child(_trail)
	_temper_glow()
	_meshes.clear()
	stagger = 0.0
	down = 0.0
	cur_anim = ""
	atk = -1
	last_i = -1
	_play("Sword_Idle", 0.0)
	# Gear can be changed while paused. Apply the pose before the next draw.
	anim.advance(0.0)

## 淬炼 shows in the steel: a light of its own at +4, another colour at +7 and at +10.
func _temper_glow() -> void:
	var m := Gear.marks(Gear.temper(Game.state["eq"].get("wep")))
	if m == 0:
		return
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/temper.gdshader")
	mat.set_shader_parameter("tint", Game.col(Gear.TEMPER_COL[m - 1]))
	mat.set_shader_parameter("power", 0.4 + 0.2 * m)
	for socket in ["WepR/Weapon", "WepL/Weapon"]:
		var w := skel.get_node_or_null(socket) as MeshInstance3D
		if w:
			w.material_overlay = mat

func _play(a: String, blend := 0.15, speed := 1.0) -> void:
	if a == cur_anim or not anim.has_animation(a):
		return
	cur_anim = a
	_stroke = {}
	anim.play(a, blend, speed)

func _replay(a: String, dur: float, blend := 0.05) -> void:
	if not anim.has_animation(a):
		return
	cur_anim = a
	_stroke = {}
	anim.stop()
	anim.play(a, blend, anim.get_animation(a).length / maxf(0.05, dur))

## Breathing, the head following a foe, and the body leaning into what it does.
# Displacement in the model frame drives only the loose cloth below the
# knees. Use actual travel so the fabric can settle against an obstacle.
func _drape_tick(dt: float, travel: Vector3) -> void:
	if _hem == null or dt <= 0.0:
		return
	var twist := angle_difference(_last_yaw, facing + spin) / dt
	_last_yaw = facing + spin
	if not Q.fine_detail() or roll > 0.0 or travel.length_squared() > 1.0:
		if _drape != Vector3.ZERO:
			_hem.set_shader_parameter("drape", Vector3.ZERO)
		_drape = Vector3.ZERO
		_drape_rate = Vector3.ZERO
		return
	var local := travel.rotated(Vector3.UP, -_last_yaw) / dt
	var offset := Vector2(-local.x, -local.z).limit_length(8.0) * 0.009
	var goal := Vector3(offset.x, offset.y, clampf(twist * 0.023, -0.23, 0.23))
	# Let a stationary hero stop uploading an identical uniform every tick.
	if goal.is_zero_approx() and _drape.length_squared() < 1e-9 and _drape_rate.length_squared() < 1e-8:
		if _drape != Vector3.ZERO:
			_hem.set_shader_parameter("drape", Vector3.ZERO)
		_drape = Vector3.ZERO
		_drape_rate = Vector3.ZERO
		return
	var step := minf(dt * 0.5, 0.025)
	for i in 2:
		_drape_rate += ((goal - _drape) * 126.0 - _drape_rate * 14.0) * step
		_drape += _drape_rate * step
	_hem.set_shader_parameter("drape", _drape)

func _life_tick(dt: float, mv: Vector3) -> void:
	if life == null or dt <= 0.0:
		return
	var W = Game.world
	var sp := Vector2(mv.x, mv.z).length()
	var free := atk < 0 and cast.is_empty() and roll <= 0.0 and dashing.is_empty()
	var want := Vector3.ZERO
	if not charge.is_empty():
		# Settle into the guard, then drive out of it on release.
		var load := Arts.charge_power(charge.t) - 1.0
		want.x = -0.045 - 0.095 * load
		want.z = -0.05 * load if charge.k in ["binghe", "chunyang"] else 0.0
	elif free:
		var turn := angle_difference(_pf, facing) / dt
		# lean forward with speed and with a sudden start, back on a sudden stop; bank into a turn
		want.x = clampf(sp * 0.02 + (sp - _ps) / dt * 0.0035, -0.3, 0.34)
		want.z = clampf(-turn * 0.035 * clampf(sp / SPEED, 0.0, 1.0), -0.3, 0.3)
		if W.focused() and sp > 0.05:
			var travel := mv.rotated(Vector3.UP, -facing)
			want.x = 0.038 + travel.z * 0.019
			want.z = -travel.x * 0.021
		if _ps > 5.6 and sp < 0.5:
			Fx.dust(W, global_position + fwd() * 0.4, 4, Color(0.62, 0.56, 0.48), 0.55)   # heels dug in
	elif atk >= 0 and atk < _combo().size():
		var stroke: Dictionary = _combo()[atk]
		var elapsed := at - float(stroke.h)
		var load := smoothstep(-0.16,0.0,elapsed) * (1.0 - smoothstep(0.0,0.18,elapsed))
		if stroke.fx == "thrust":
			want.x = load * (0.21 if Game.wc_cur() == "spear" else 0.12)
		elif Game.wc_cur() == "talon":
			want = Vector3(0.13,0,0.095 if atk % 2 else -0.095) * load
		elif stroke.fx == "slam":
			want.x = 0.18 * load
	_pf = facing
	_ps = sp
	life.bend_to = want
	life.amount = 0.0 if roll > 0.0 or not dashing.is_empty() else 1.0
	life.breath = 2.0 if not W.fight.is_empty() else 1.0
	# half the lean is the whole body tipping about the feet, half the spine curving (BodyLife)
	_tilt = Vector3(life.bend.x, 0.0, life.bend.z) * 0.4 if spin == 0.0 else Vector3.ZERO
	var see: Node3D = W.focused()
	if not charge.is_empty():
		see = null
	elif free and see == null:
		var bd := 13.0
		for e in W.enemies:
			if is_instance_valid(e) and not e.dead:
				var d: float = World._d2(e.global_position, global_position)
				if d < bd:
					bd = d
					see = e
		if see == null and W.talk_target and is_instance_valid(W.talk_target):
			see = W.talk_target
	if see:
		life.watch(see.global_position + Vector3(0, 1.5, 0))
	elif _ease_t > 2.0:
		# Standing about, the eyes wander: a look to one side, held, and back.
		var beat := fmod(_ease_t - 2.0, 5.2)
		if beat < dt:
			_glance = Vector3(randf_range(1.6, 3.2) * (1.0 if randf() < 0.5 else -1.0), randf_range(1.3, 1.9), 3.0)
		life.watch(global_position + _glance.rotated(Vector3.UP, facing), beat < 2.1)
		life.bend_to.z = 0.035 * sin(_ease_t * 0.5)        # and the weight shifts from hip to hip
	else:
		life.watch(Vector3.ZERO, false)

## Plays a clip so that its impact lands `hit_t` seconds from now.
func _replay_hit(a: String, hit_t: float, blend := 0.05) -> void:
	if not anim.has_animation(a) or not IMPACT.has(a):
		_replay(a, hit_t * 2.6, blend)
		return
	cur_anim = a
	# Keep the outgoing pose for the blend. Seeking after play also
	# restarts consecutive strikes that happen to share the same clip.
	# For a long wind-up on a fast attack, trim the lead-in instead of
	# letting the visible impact arrive after the damage.
	var contact := float(IMPACT[a])
	var rate := minf(contact / maxf(0.05, hit_t), 2.8)
	anim.play(a, blend, rate)
	anim.seek(maxf(0.0, contact - hit_t * rate), true)
	_stroke = {"rate": rate}

## For blows dealt on the spot (inside an art): jump into the clip just before
## its impact so the strike visibly lands `lead` seconds from now.
func _strike(a: String, lead := 0.06, speed := 1.6) -> void:
	if not anim.has_animation(a):
		return
	cur_anim = a
	_stroke = {}
	anim.stop()
	anim.play(a, 0.04, speed)
	anim.seek(maxf(0.0, float(IMPACT.get(a, 0.0)) - lead * speed), true)

## Away from any fight the hero stands at ease, weight on one leg and the weapon low;
## the crouched guard is kept for when there is someone to guard against.
var _alert := 0.0
var _hop := false
var _ease_t := 0.0
var _glance := Vector3.ZERO

func _rest() -> String:
	return "Sword_Idle" if _alert > 0.0 or not anim.has_animation("Idle") else "Idle"

func _alert_tick(dt: float, W) -> void:
	if W.near > 0 or not W.fight.is_empty() or Coop.pvp or atk >= 0 or busy() or not charge.is_empty() or stagger > 0.0 or W.focused():
		_alert = 3.0
	else:
		_alert = maxf(0.0, _alert - dt)
	_ease_t = _ease_t + dt if _alert <= 0.0 and cur_anim == "Idle" else 0.0

## The pace of a weapon blow within its step. The body gathers, whips through the contact
## and lets the stroke run out; a short clip is then carried back to the guard, so that
## no blow ends as a held frame. The contact stays where the step puts it.
var _stroke := {}

func _stroke_pace(c: Dictionary) -> float:
	if _stroke.is_empty() or c["fx"] == "shot":
		return 1.0
	var h := float(c["h"])
	if at < h:
		return 0.55 + 0.9 * at / h
	var after := at - h - (int(c.get("hits", 1)) - 1) * 0.14
	if after < 0.0:
		return 1.0                                  # between the hits of one stroke
	var room := float(c["d"]) - at + after
	if c["fx"] == "spin":
		return 1.0
	# The stroke runs on at about the pace it was made at, slowing; then the body comes
	# back to its guard for the rest of the step, where there is time for that.
	var follow := 0.17 if c.get("hv", false) else 0.11
	# A long shaft swung back to the guard would pass through the wearer's own hat; it runs out where it is.
	if room - follow >= 0.1 and not Game.wc_cur() in Looks.POLE:
		if after >= follow:
			_play("Sword_Idle", minf(room - after, 0.3))
			return 1.0
	else:
		follow = room
	return minf(1.0, 1.15 / float(_stroke["rate"])) * (1.3 - 0.6 * after / follow)

func fwd() -> Vector3:
	return Vector3(sin(facing), 0, cos(facing))

func passable() -> bool:
	return roll > 0.0 or not dashing.is_empty()

func skill_held(i: int) -> bool:
	if not controls_on or i < 0:
		return false
	if Input.is_action_pressed("skill_%d" % (i + 1)):
		return true
	if Controls.mouse_mode() and i == Game.sel_skill and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		return true
	return held_fn.is_valid() and held_fn.call(i)

## A kill with an art gives part of its rest back; 青萍掠影 comes back whole.
func refund(k: String) -> void:
	if cds.has(k) and float(cds[k]) > 0.0:
		cds[k] = 0.0 if k == "qingying" else float(cds[k]) * 0.7

func busy() -> bool:
	return not charge.is_empty() or roll > 0.0 or not dashing.is_empty() or not cast.is_empty() or dead or down > 0.0 or stagger > 0.0 or sip > 0.0 or not exe.is_empty()

## In the middle of a heavy blow of his own, and bound to see it through.
func committed() -> bool:
	if atk < 0 or atk >= _combo().size():
		return false
	var c: Dictionary = _combo()[atk]
	return c.get("hv", false) and Brawl.Tactics.committed(at, float(c["h"]), float(c["d"]))

func _combo() -> Array:
	return COMBOS.get(Game.wc_cur(), COMBOS["sword"])

func _wcol() -> Color:
	var m := Gear.marks(Gear.temper(Game.state["eq"].get("wep")))
	if m > 0:
		return Game.col(Gear.TEMPER_COL[m - 1])
	return Game.col(int(Game.weapon_classes[Game.wc_cur()].get("col", 0xfff2d0)))

var led := Vector3.ZERO           # 自动寻路: the way the hero is being walked (guide.gd)

func _input_vec() -> Vector2:
	if not controls_on:
		return Vector2.ZERO
	var v := Input.get_vector("move_left", "move_right", "move_fwd", "move_back")
	if touch_move.length() > 0.05:
		v = touch_move
	return v.limit_length(1.0)

func _wish() -> Vector3:
	var iv := _input_vec()
	if led != Vector3.ZERO and controls_on and iv.length() < 0.05:
		return led
	# The lock camera is offset to one side. Advance directly toward the
	# foe and strafe perpendicular to them, independent of that framing.
	var foe: Enemy = Game.world.focused()
	if foe and Game.world._clear_sight(foe):
		var to := foe.global_position - global_position
		if Vector2(to.x, to.z).length() > 0.55:
			return Vector3(iv.x, 0, iv.y).rotated(Vector3.UP, atan2(-to.x, -to.z))
	return Vector3(iv.x, 0, iv.y).rotated(Vector3.UP, cam_yaw)

func press_attack() -> void:
	want_attack = true

func press_dodge(_wish_dir := Vector3.ZERO) -> void:
	want_dodge = true

func press_skill(i: int) -> void:
	want_skill = i

## The direction the camera looks, as a facing angle.
func _cam_face() -> float:
	var f := Vector3(0, 0, -1).rotated(Vector3.UP, cam_yaw)
	return atan2(f.x, f.z)

var mark: Node3D               # who the archer's next arrow is meant for (main_hud draws a ring under them)
var _mark_t := 0.0

## The bearing a shot is aimed by, and how far to either side of it a mark may stand. With
## the mouse that is where the camera looks; else where the stick points, and with the stick
## at rest anyone about will do.
func _aim_line() -> Array:
	if Controls.mouse_mode() and controls_on:
		return [_cam_face(), 0.6]
	var w := _wish()
	return [atan2(w.x, w.z), PI] if w.length() > 0.2 else [facing, PI]

func _mark_for(reach := 15.0) -> Node3D:
	var foe: Enemy = Game.world.focused()
	if foe and Game.world._clear_sight(foe):
		mark = foe
	else:
		var a := _aim_line()
		mark = bow_mark(a[0], a[1], reach)
	return mark

## The mark is found before he shoots, so the player can see who it will be.
func _mark_tick(dt: float) -> void:
	_mark_t -= dt
	if not is_instance_valid(mark) or mark.is_queued_for_deletion() or (mark is Enemy and mark.dead):
		mark = null
	if _mark_t <= 0.0:
		_mark_t = 0.12
		if Game.wc_cur() == "bow" and not dead:
			_mark_for()
		else:
			mark = null

func _auto_face(art := false) -> void:
	var foe: Enemy = Game.world.focused()
	if foe and Game.world._clear_sight(foe):
		var to := foe.global_position - global_position
		facing = atan2(to.x, to.z)
		return
	var mouse := Controls.mouse_mode() and controls_on
	if Game.wc_cur() == "bow":
		if _mark_for():
			var bearing := mark.global_position - global_position
			facing = atan2(bearing.x, bearing.z)
			return
	# An art reaches further than a blade: it turns to whoever stands that way.
	var far: Node3D = null
	if art:
		var line := _aim_line()
		far = bow_mark(line[0], 0.3 if mouse else (0.8 if _wish().length() > 0.2 else PI), 12.0)
	if mouse:
		# Keyboard-and-mouse play: blows go where the camera looks.
		facing = _cam_face()
		if far:
			facing = atan2(far.global_position.x - global_position.x, far.global_position.z - global_position.z)
		return
	var e: Node3D = Game.world.nearest(5.5)
	if e == null:
		e = far
	if e:
		var d := e.global_position - global_position
		facing = atan2(d.x, d.z)
		return
	var w := _wish()
	if w.length() > 0.2:
		facing = atan2(w.x, w.z)

## The foe an arrow should go to: within bowshot and within `half` radians of `base`,
## weighing how far off the line it stands against how far away it is. In a match a hero
## comes before a 弟子, and a tower last; one that cannot be hurt yet does not count.
func bow_mark(base: float, half: float, reach := 15.0) -> Node3D:
	var W = Game.world
	var best: Node3D = null
	var score := INF
	for e in W.targets():
		if e is PvpStruct and e.iv > 0.0:
			continue
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		var dist: float = to.length() - e.hit_radius
		if dist > reach or not W._clear_sight(e):
			continue
		var off := absf(angle_difference(base, atan2(to.x, to.z)))
		if off > half and dist > 2.5:
			continue
		var sc := dist + off * (9.0 if half < 1.0 else 6.0)
		if e is Enemy and e.uk in ["hero", "bot"]:
			sc -= 3.0
		elif e is PvpStruct:
			sc += 3.0
		if e == mark:
			sc -= 1.5             # he does not change his mind for a step
		if sc < score:
			score = sc
			best = e
	return best

func _start_atk(i: int) -> void:
	atk = i
	at = 0.0
	ahit = 0
	aq = false
	_auto_face()
	var c: Dictionary = _combo()[i]
	var seq: Array = COMBO_CLIPS.get(Game.wc_cur(), [])
	if i < seq.size() and anim.has_animation(seq[i]):
		_trail.begin_stroke(seq[i])
		_replay_hit(seq[i], float(c["h"]))
		return
	# Long weapons never use the punching clips: the fist would fly out while the weapon hangs behind.
	var clip := "Punch_Cross" if c["fx"] == "thrust" and not (Game.wc_cur() in Looks.POLE) else "Sword_Attack"
	_replay(clip, float(c["d"]) * (1.25 if c["fx"] != "slam" else 1.05))

func _press_atk() -> void:
	sw_t = Game.world.now
	if Brawl.try_exec(self):
		return
	if busy():
		if not cast.is_empty() or not dashing.is_empty() or roll > 0.0:
			buf_a = 0.2
		return
	if atk >= 0:
		aq = true
		return
	var cb := _combo()
	if last_i >= 0 and last_i < cb.size() - 1 and Game.world.now - last_t < 0.32:
		_start_atk(last_i + 1)
	else:
		_start_atk(0)

## One blow of the weapon: everything in the arc takes it.
func _melee(c: Dictionary) -> void:
	if life:
		life.nudge(Vector3(0.2 if c.get("hv", false) else 0.12, 0, 0))   # the trunk goes in behind the blow
	var W = Game.world
	var wc := Game.wc_cur()
	var f := fwd()
	var half := deg_to_rad(float(c["ang"])) * 0.5
	var pb := 1.4 if wc in ["glaive", "staff"] else 1.0
	# 借势: the first blow after an art carries that art's sect
	var es := ""
	if not emp.is_empty() and ahit <= 1:
		if W.now < float(emp["until"]):
			es = str(emp["sect"])
		emp = {}
	var dmul := 1.0
	var kmul := 1.0
	var heavy: bool = c.get("hv", false)
	if es != "":
		dmul = 1.4 if es == "江湖" else 1.3 if es == "少林" else 1.2
		kmul = 2.6 if es == "武当" else 1.0
		heavy = heavy or es in ["少林", "丐帮"]
		var ecol: Color = Brawl.AO[es][2] if Brawl.AO.has(es) else GOLD
		Fx.number(W, global_position + Vector3(0, 2.6, 0), str(Arts.EMP[es][0]), ecol, 64)
		if c["fx"] != "shot":
			Fx.slash(W, global_position, facing, float(c["r"]) + 0.8, deg_to_rad(float(c["ang"])) + 0.4, ecol, 0.2, 1.15)
		match es:
			"神箭山庄":
				if c["fx"] != "shot":      # a bow turns its own shot into three instead
					Sfx.play("bow")
					for da in [-0.16, 0.0, 0.16]:
						_arrow(facing + da, 14.0, 0.6 * Game.sk_mul(wc), {"sk": wc, "col": ecol})
			"唐门":
				_proj(facing, 30.0, 0.5, 0.8, 1.2 * Game.sk_mul(wc), ecol, wc, {"w": 0.3, "len": 1.4, "once": true, "emp": "唐门"})
			"杨家枪":
				Fx.beam(W, global_position + f * 0.5, facing, 7.5, 0.3, ecol, 0.18)
				_lane_hit(global_position, f, 7.5, 1.0, 1.1 * Game.sk_mul(wc), 6.0, false, wc, ecol)
			"怒涛刀堂":
				_proj(facing, 18.0, 0.45, 1.6, 1.1 * Game.sk_mul(wc), ecol, wc, {"w": 2.4, "len": 1.4})
	if c["fx"] == "shot":
		_shoot(c, es, dmul, kmul, heavy)
		return
	var got := []
	for e in W.targets():
		var dv: Vector3 = e.global_position - global_position
		dv.y = 0.0
		var dist := dv.length()
		if dist > float(c["r"]) + e.hit_radius:
			continue
		if dist > 0.6 and dv.normalized().dot(f) < cos(half):
			continue
		if not W._clear_sight(e):
			continue
		if e is TrainingDummy and c.get("fin",false):
			Game.practice("post")
		var o := {"sk": wc, "pb": pb, "col": _wcol()}
		if es == "华山" and e is Enemy and e.fx.has("bleed"):
			o["crit"] = true
		var dealt: int = W.hit(e, Game.attack() * float(c["dm"]) * Game.sk_mul(wc) * dmul, float(c["kb"]) * Game.kbm() * kmul, dv.normalized() if dist > 0.01 else f, heavy, o)
		if dealt > 0:
			got.append([e, dealt])
	if es != "" and not got.is_empty():
		_emp_land(es, got, c)

## What a sect's 借势 does once the blow has landed. `got` is [[foe, damage dealt], ...].
func _emp_land(es: String, got: Array, c: Dictionary) -> void:
	var W = Game.world
	var wc := Game.wc_cur()
	var f := fwd()
	var st := Game.state
	var tot := 0
	for r in got:
		tot += int(r[1])
		var e2 = r[0]
		if not (e2 is Enemy) or e2.dead:
			continue
		match es:
			"少林": Brawl.stagger(e2, int(r[1]), true, wc)
			"昆仑": e2.afflict("chill", 4.0)
			"丐帮":
				if not e2.major:
					e2.daze(0.7)
			"星宿": e2.poison(Game.attack() * 0.4, 4.0)
			"峨眉":
				var ee: Enemy = e2
				W.delay(0.1, func():
					if is_instance_valid(ee) and not ee.dead and W._clear_sight(ee):
						W.hit(ee, Game.attack() * float(c["dm"]) * Game.sk_mul(wc) * 0.7, 2.0, f, false, {"sk": wc, "col": _wcol(), "hs": 0.03}))
	match es:
		"武当": st["qi"] = minf(float(st["mqi"]), float(st["qi"]) + 8.0)
		"恒山", "血蝎教":
			var h: float = round(float(st["mhp"]) * 0.04) if es == "恒山" else round(tot * 0.3)
			st["hp"] = minf(float(st["mhp"]), float(st["hp"]) + h)
			Fx.number(W, global_position + Vector3(0, 2.2, 0), "+%d" % int(h), Color(0.5, 1.0, 0.6), 56)

## Let the string go: each plain attack of a bow is one or more arrows, which do
## the hitting when they arrive (see World._projs_tick).
func _shoot(c: Dictionary, es: String, dmul: float, kmul: float, heavy: bool) -> void:
	_auto_face()                 # the mark may have moved while the bow was drawn
	var n := 3 if es == "神箭山庄" else int(c.get("n", 1))
	var pierce: bool = c.get("pierce", false)
	var one := {"burst": pierce and Game.slv("bow") >= 5}
	var step := deg_to_rad(10.0 if n == 2 else 9.0)
	for i in n:
		_arrow(facing + (i - (n - 1) * 0.5) * step, float(c["r"]), float(c["dm"]) * Game.sk_mul("bow") * dmul, {
			"kb": float(c["kb"]) * Game.kbm() * kmul, "once": not pierce, "hv": heavy, "big": pierce,
			"on_hit": func(e, dealt): _arrow_hit(e, dealt, c, es, one)})
	if life:
		life.nudge(Vector3(-0.16 if pierce else -0.08, 0, 0))    # the bow kicks back
	if pierce:
		Game.world.shake(0.3)

func _arrow_hit(e: Node3D, dealt: int, c: Dictionary, es: String, one: Dictionary) -> void:
	if dealt <= 0 or not is_inside_tree():
		return
	var W = Game.world
	if e is TrainingDummy and c.get("fin", false):
		Game.practice("post")
	if one["burst"]:
		# 第五重: the heavy arrow bursts on the first foe it meets
		one["burst"] = false
		var at: Vector3 = e.global_position
		Fx.ring(W, at, 2.2, _wcol(), 0.3)
		Fx.burst(W, at + Vector3(0, 1.0, 0), 14, _wcol(), 6.0, 0.4)
		for o in W.targets():
			if o != e and World._d2(o.global_position, at) < 2.2 + o.hit_radius and W._clear_sight(o):
				W.hit(o, Game.attack() * float(c["dm"]) * 0.5 * Game.sk_mul("bow"), 5.0, (o.global_position - at).normalized(), false, {"col": _wcol(), "hs": 0.03, "sk": "bow"})
	if es != "":
		_emp_land(es, [[e, dealt]], c)

## One arrow from the hero's bow along `face`. dm is the multiple of attack.
func _arrow(face: float, reach: float, dm: float, extra := {}) -> void:
	var q := {"w": 0.3, "len": 1.5, "arrow": true, "once": true, "kb": 3.0}
	q.merge(extra, true)
	if mark is Enemy and is_instance_valid(mark):
		var to := mark.global_position - global_position
		if absf(angle_difference(face, atan2(to.x, to.z))) < 0.12:
			q["mk"] = mark
	_proj(face, ARROW_SPEED, maxf(0.05, (reach - 1.0) / ARROW_SPEED), 0.55, dm, q.get("col", _wcol()), str(q.get("sk", "bow")), q)

func _strike_fx(c: Dictionary) -> void:
	var W = Game.world
	if Coop.on:
		Coop.I.swung(c, facing)
	if c["fx"] == "shot":
		Sfx.play("bow", 0.8 if c.get("pierce", false) else 1.0)
		return
	var col := _wcol()
	var f := fwd()
	var p := global_position
	# Short parallel cuts read as fingers even at the lowest graphics setting.
	if Game.wc_cur() == "talon":
		if cur_anim == "Melee_Knee":
			var knee := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("calf_r")).origin
			Fx.burst(W, knee + f * 0.08, 5, col, 2.2, 0.14, 0.35, f, Game.state.get("flashes", true))
			Sfx.play("thump")
			return
		# The trail follows the attacking hand. Keep the shorter cut near
		# the tips, leaving the target's own hit spark to mark contact.
		var tilt := 0.43 if atk % 2 == 0 else -0.43
		var high := cur_anim in ["Punch_Jab", "Melee_Uppercut"]
		var level := 1.38 if high else 0.73
		for i in [-1,0,1]:
			Fx.slash(W, p, facing, 1.32 if high else 1.58, deg_to_rad(c.ang) * 0.48, col, 0.09,
				p.y + level + i * 0.065, tilt, tilt < 0, 0.86)
		Sfx.play("swing_heavy" if c.get("hv",false) else "swing")
		if c.get("fin", false) and Game.slv("talon") >= 5:
			_finisher()
		return
	match c["fx"]:
		"slash":
			# Alternate the cut left and right, on a slant, so a combo reads as separate strokes.
			_swing_n += 1
			var odd := _swing_n % 2 == 1
			Fx.slash(W, p, facing, float(c["r"]) + 0.15, deg_to_rad(float(c["ang"])) * 0.9, col, 0.2, 1.05, (0.42 if odd else -0.42) * (1.4 if c.get("hv", false) else 1.0), odd)
			Sfx.play("swing_heavy" if c.get("hv", false) else "swing")
		"thrust":
			# Draw the continuation of the point only as far as solid cover.
			var origin := p + Vector3.UP * 1.1
			var query := PhysicsRayQueryParameters3D.create(origin, origin + f * float(c.r), Game.L_WORLD)
			var stop := get_world_3d().direct_space_state.intersect_ray(query)
			var reach := origin.distance_to(stop.position) if stop else float(c.r)
			if reach > 0.9:
				Fx.beam(W, p + f * 0.9, facing, reach - 0.9, 0.075, col, 0.13)
				if Q.level > 0:
					Fx.beam(W, p + f * 0.9, facing, reach - 0.9, 0.026, Color.WHITE, 0.095)
			Sfx.play("thrust")
			if c.get("big", false):
				Fx.ring(W, p + f * reach, 2.4, col, 0.3)
				W.shake(0.5)
				Sfx.play("boom")
		"spin":
			Fx.slash(W, p, facing, float(c["r"]) + 0.1, TAU, col, 0.25)
			Sfx.play("swing")
		"slam":
			var wc := Game.wc_cur()
			var R := 2.3 if wc == "glaive" else 0.4 if wc == "staff" else 1.9
			var ip := p + f * R
			Fx.slash(W, p, facing, float(c["r"]), 0.9, col, 0.2)
			ElemFx.quake(W, ip, 5.4 if wc == "glaive" else 4.6 if wc == "staff" else 4.0, col)
			W.shake(0.8 if wc == "glaive" else 0.55)
			Sfx.play("boom")
	if c.get("fin", false) and Game.slv(Game.wc_cur()) >= 5:
		_finisher()

## The extra move each weapon art gains at the fifth level.
func _finisher() -> void:
	var W = Game.world
	var wc := Game.wc_cur()
	var m := Game.sk_mul(wc)
	var col := _wcol()
	var f := fwd()
	var p := global_position
	var A := float(Game.attack())
	match wc:
		"sword":
			W.add_proj({"pos": p + f * 1.5 + Vector3.UP, "dir": f, "sp": 22.0, "l": 0.45, "r": 1.1, "own": "p", "dmg": A * 1.0 * m, "col": col, "sk": wc})
		"blade":
			W.delay(0.05, func():
				Fx.slash(W, global_position, facing, 3.4, TAU, col, 0.25)
				_ring_hit(global_position, 3.4, 1.0 * m, 10.0, false, wc, col))
		"glaive":
			for i in range(1, 6):
				W.delay(i * 0.07, func():
					var x := p + f * (1.8 + i * 1.3)
					Fx.ring(W, x, 1.8, col, 0.3)
					_ring_hit(x, 1.6, 0.8 * m, 6.0, false, wc, col, f))
		"spear":
			W.add_proj({"pos": p + f * 1.5 + Vector3.UP, "dir": f, "sp": 28.0, "l": 0.5, "r": 0.9, "own": "p", "dmg": A * 1.3 * m, "col": col, "sk": wc, "w": 0.6})
		"staff":
			Fx.ring(W, p, 6.5, col, 0.45)
			_ring_hit(p, 6.0, 0.9 * m, 16.0, false, wc, col)
		"talon":
			# A tearing swipe that feeds on what it hits.
			Fx.slash(W, p, facing, 3.2, 2.2, col, 0.22, 1.0, 0.5)
			Fx.slash(W, p, facing, 3.2, 2.2, col, 0.22, 1.2, -0.5, true)
			var got := _cone_hit(3.2, 0.2, 0.9 * m, 7.0, false, wc, col)
			if got.size():
				var st := Game.state
				var heal := float(st["mhp"]) * 0.03 * mini(3, got.size())
				st["hp"] = minf(float(st["mhp"]), float(st["hp"]) + heal)
				Fx.number(W, p + Vector3(0, 2.2, 0), "+%d" % int(heal), Color(0.5, 1.0, 0.6))
				Game.state_changed.emit()
		"twin":
			for da in [-0.35, 0.0, 0.35]:
				var a: float = facing + da
				W.add_proj({"pos": p + Vector3(sin(a), 0, cos(a)) * 1.5 + Vector3.UP, "dir": Vector3(sin(a), 0, cos(a)), "sp": 20.0, "l": 0.55, "r": 0.8, "own": "p", "dmg": A * 0.7 * m, "col": col, "sk": wc})

## Hits everything within R of a point. dm is the multiple of attack.
func _ring_hit(c: Vector3, R: float, dm: float, kb: float, heavy: bool, sk: String, col: Color, dir := Vector3.ZERO, hs := 0.05) -> Array:
	var W = Game.world
	var got := []
	for e in W.targets():
		var dv: Vector3 = e.global_position - c
		dv.y = 0.0
		if dv.length() < R + e.hit_radius and W._clear_sight(e):
			W.hit(e, Game.attack() * dm, kb, dir if dir != Vector3.ZERO else (dv.normalized() if dv.length() > 0.01 else fwd()), heavy, {"col": col, "hs": hs, "sk": sk})
			got.append(e)
	return got

## Hits everything in a straight lane from o along dir.
func _lane_hit(o: Vector3, dir: Vector3, ln: float, hw: float, dm: float, kb: float, heavy: bool, sk: String, col: Color) -> Array:
	var W = Game.world
	var got := []
	var side := Vector3(-dir.z, 0, dir.x)
	for e in W.targets():
		var dv: Vector3 = e.global_position - o
		dv.y = 0.0
		var along := dv.dot(dir)
		if along < -0.6 or along > ln + e.hit_radius or absf(dv.dot(side)) > hw + e.hit_radius:
			continue
		if not W._clear_sight(e):
			continue
		W.hit(e, Game.attack() * dm, kb, dir, heavy, {"col": col, "hs": 0.06, "sk": sk})
		got.append(e)
	return got

## Hits everything in front within R; cos_min narrows the cone.
func _cone_hit(R: float, cos_min: float, dm: float, kb: float, heavy: bool, sk: String, col: Color, radial := false, hs := 0.04) -> Array:
	var W = Game.world
	var f := fwd()
	var got := []
	for e in W.targets():
		var dv: Vector3 = e.global_position - global_position
		dv.y = 0.0
		var dist := dv.length()
		if dist > R + e.hit_radius:
			continue
		if dist > 0.6 and dv.normalized().dot(f) < cos_min:
			continue
		if not W._clear_sight(e):
			continue
		var dealt: int = W.hit(e, Game.attack() * dm, kb, dv.normalized() if radial and dist > 0.01 else f, heavy, {"col": col, "hs": hs, "sk": sk})
		got.append([e, dealt])
	return got

# ---------------------------------------------------------------- taking damage
## Pushed without being hurt (a boss's roar).
func shove(v: Vector3) -> void:
	if not dead:
		kvel += v

func hurt(dmg: float, src: Vector3) -> void:
	var W = Game.world
	var st := Game.state
	if dead:
		return
	if invulnerable > 0.0:
		if roll > 0.0 and not perf:
			perf = true
			Game.stat("perf")
			Game.practice("roll")
			# time slows, a bright shadow stays where the blow passed, the screen edges turn cold
			var cc := Color(0.62, 0.9, 1.0)
			W.slowmo(1.0, 0.18)
			Sfx.play("parry")
			Fx.number(W, global_position + Vector3(0, 2.4, 0), "身法！", cc, 110)
			st["qi"] = minf(float(st["mqi"]), float(st["qi"]) + 18.0)
			Fx.burst(W, global_position + Vector3(0, 1, 0), 26, cc, 7.0, 0.6)
			Fx.afterimage(W, _meshes, Color(0.8, 0.95, 1.0), 0.8, 0.7)
			Fx.ring(W, global_position + Vector3(0, 0.1, 0), 2.2, cc, 0.5)
			Fx.ring(W, global_position + Vector3(0, 0.1, 0), 4.2, Color(1, 1, 1), 0.7)
			var away := global_position - src
			away.y = 0.0
			if away.length() > 0.1:
				Fx.slash(W, src + Vector3(0, 0.1, 0), atan2(away.x, away.z), maxf(2.0, away.length()), 0.9, Color(1, 1, 1), 0.3, 1.1)
			invulnerable = maxf(invulnerable, 0.45)
			W.dodged.emit()
			for ck in cds:
				cds[ck] = float(cds[ck]) - 1.0      # a clean dodge brings every art back a second sooner
			if st.get("vib", true):
				Input.vibrate_handheld(25)
		return
	if W.fight.get("spar", false):
		dmg = round(dmg * 0.5)
	dmg = maxf(1.0, round(dmg * 100.0 / (100.0 + Game.defense() * 5.0)))
	if not regen.is_empty() and regen.get("half", false):
		dmg = maxf(1.0, round(dmg * 0.5))
	if not buf.is_empty():
		dmg = maxf(1.0, round(dmg * (1.0 - float(buf["def"]))))
	var top := global_position + Vector3(0, 2.1, 0)
	if ward > 0.0:
		var soak := minf(ward, dmg)
		ward -= soak
		dmg -= soak
		Fx.ring(W, global_position, 1.6, Color(0.6, 0.95, 1.0), 0.25)
		if dmg < 1.0:
			invulnerable = 0.25
			Fx.number(W, top, "护", Color(0.6, 0.95, 1.0))
			return
	if shield > 0.0:
		bell_abs += dmg * 0.7
		dmg = maxf(1.0, round(dmg * 0.3))
		st["hp"] = maxf(1.0, float(st["hp"]) - dmg)
		W.took(dmg, src)
		invulnerable = 0.3
		Fx.number(W, top, str(int(dmg)), Color(1, 0.5, 0.4))
		Sfx.play("bell")
		Fx.ring(W, global_position, 1.8, Color(1.0, 0.82, 0.38), 0.25)
		if Game.slv("bell") >= 10:
			_ring_hit(global_position, 3.0, 0.5, 8.0, false, "bell", Color(1.0, 0.82, 0.38))
		Game.state_changed.emit()
		return
	var spared := false
	if mercy and not Coop.pvp and not W.fight.get("spar", false) and dmg >= float(st["hp"]) and float(st["hp"]) >= float(st["mhp"]) * Brawl.Tactics.MERCY:
		mercy = false
		spared = true
		dmg = maxf(1.0, float(st["hp"]) - 1.0)
	st["hp"] = float(st["hp"]) - dmg
	W.took(dmg, src)
	invulnerable = 0.25 if Coop.pvp else 0.55
	if spared:
		Fx.number(W, top + Vector3(0, 0.7, 0), "一线生机", Color(1.0, 0.85, 0.45), 100)
		Brawl.teach("t_mercy", "一线生机！气血充足时，一击打不死你；下次疗伤之后才会再有。")
	Fx.number(W, top, str(int(dmg)), Color(1, 0.4, 0.35), 80)
	W.shake(0.5)
	W.hitstop(0.07, Pvp.cur if Pvp.cur is Enemy else null)
	Sfx.play("hurt")
	var from := global_position - src
	from.y = 0.0
	Fx.impact(W, global_position + Vector3(0, 1.2, 0), from.normalized(), Color(1.0, 0.5, 0.4), dmg > float(st.get("mhp", 100)) * 0.15)
	Fx.burst(W, global_position + Vector3(0, 1.2, 0), 6, Color(0.55, 0.04, 0.03), 4.0, 0.5, 1.0, from.normalized(), false)
	W.hero_hurt.emit()
	if st.get("vib", true):
		Input.vibrate_handheld(40)
	var away := global_position - src
	away.y = 0.0
	kvel += away.normalized() * 9.0
	W.combo = 0
	_interrupt_art()
	atk = -1
	dashing = {}
	roll = 0.0
	var big: bool = dmg > float(st.get("mhp", 100)) * 0.17
	if react:
		react.kick(away.normalized(), 0.6 if big else 0.38)
	_red_flash()
	if big:
		# A heavy blow throws the hero down; rolling once on the ground gets up early.
		down = DOWN_T
		_rising = false
		_air = 0.0
		stagger = 0.0
		kvel += away.normalized() * 5.0
		invulnerable = DOWN_T + 0.35
		_replay("Death01", 2.4 / 2.3)
	else:
		stagger = 0.3
		_replay("Hit_Head" if randf() < 0.4 else "Hit_Chest", 0.3)
	if float(st["hp"]) <= 0.0:
		down = 0.0
		stagger = 0.0
		if W.fight.get("spar", false):
			st["hp"] = maxf(1.0, round(float(st["mhp"]) * 0.3))
			var k: String = W.fight.get("on_fail", "")
			for e in W.fight["list"]:
				if is_instance_valid(e) and not e.dead:
					W.kill_enemy(e, true)
			W.fight = {}
			if k != "":
				W._pending = {"k": k, "t": 0.8}
		else:
			st["hp"] = 0.0
			dead = true
			if not Coop.pvp:
				W.slowmo(1.2, 0.3)
			W.fight = {}
			cur_anim = ""
			_play("Death01", 0.08)
			if Coop.pvp:
				Coop.I.pv.i_fell()
	Game.state_changed.emit()

## 门派争锋: felled by harm no dodge turns aside (a tower's bolt, poison).
func fall() -> void:
	if dead:
		return
	Game.state["hp"] = 0.0
	_interrupt_art()
	atk = -1
	dashing = {}
	roll = 0.0
	down = 0.0
	stagger = 0.0
	dead = true
	cur_anim = ""
	_play("Death01", 0.08)

## The body flushes red for an instant when struck.
func _red_flash() -> void:
	if _hurt_mat == null:
		_hurt_mat = Fx.glow(Color(1.0, 0.3, 0.22), 0.14, false)
	if _meshes.is_empty():
		for m in model.find_children("*", "MeshInstance3D", true, false):
			_meshes.append(m)
	for m in _meshes:
		if is_instance_valid(m):
			(m as MeshInstance3D).material_overlay = _hurt_mat
	_flash_t = 0.1

func cancel_charge() -> void:
	charge.clear()
	guide.hide()

func _interrupt_art() -> void:
	cancel_charge()
	# A hooked enemy skips its own AI until released. Dodging, taking a
	# hit or changing equipment can end the move before its last tick.
	if cast.get("k") == "xiegou":
		for target in cast.tg:
			if is_instance_valid(target):
				target.hook.clear()
	cast = {}
	sip = 0.0
	spin = 0.0
	if model:
		model.position.y = 0.0

func reset_art_windows() -> void:
	_interrupt_art()
	st2.clear()
	multi.clear()
	emp.clear()

## Stands the hero back up after a retry or a rest in town.
func revive() -> void:
	reset_art_windows()
	down = 0.0
	stagger = 0.0
	model.position.y = 0.0
	dead = false
	invulnerable = 1.0
	atk = -1
	dashing = {}
	roll = 0.0
	kvel = Vector3.ZERO
	shield = 0.0
	buf = {}
	regen = {}
	Game.hero_buff = 0.0
	_end_orbs(true)
	if bell_mesh:
		bell_mesh.visible = false
	cur_anim = ""
	_play("Sword_Idle")

func use_salve() -> void:
	var st := Game.state
	if dead or Game.world.frozen():
		return
	if int(st["pot"]) <= 0:
		Game.say("金创药用完了，回泉水可补满" if Coop.pvp else "金创药用完了，下一波开始时会补给" if Coop.on else "金创药用完了，青川镇茶馆有卖")
		return
	if float(st["hp"]) >= float(st["mhp"]):
		Game.say("气血充盈，不必用药")
		return
	if salve_cd > 0.0 or sip > 0.0:
		return
	if (Game.world.near > 0 or not Game.world.fight.is_empty()) and not Coop.pvp:
		# with a foe about it takes a moment, and that moment has to be found
		if busy() or committed():
			return
		atk = -1
		sip = Brawl.Tactics.SIP
		_replay_hit("Consume", Brawl.Tactics.SIP * 0.9)
		Brawl.teach("t_sip", "战中服药要站定片刻，闪身或挨打都会打断（药不会白费）。趁强敌收招时喝。")
		return
	_drink()

func _drink(slow := false) -> void:
	var st := Game.state
	st["pot"] = int(st["pot"]) - 1
	salve_cd = 1.2
	mercy = true
	var h: float = round(float(st["mhp"]) * 0.4)
	st["hp"] = minf(float(st["mhp"]), float(st["hp"]) + h)
	Fx.number(Game.world, global_position + Vector3(0, 2.2, 0), "+%d" % int(h), Color(0.5, 1.0, 0.6))
	Sfx.play("coin")
	if not slow and not busy() and atk < 0 and velocity.length() < 0.5:
		_replay_hit("Consume", 0.5)
	Fx.burst(Game.world, global_position + Vector3(0, 1, 0), 14, Color(0.42, 1.0, 0.6), 4.0, 0.6)
	Game.state_changed.emit()

func cycle_weapon() -> void:
	var L := Game.owned_weapons()
	if L.size() < 2 or busy():
		return
	var n: String = L[(L.find(Game.state["eq"]["wep"]) + 1) % L.size()]
	Game.equip(n)
	Sfx.play("ui")
	Game.say("换上「%s」· %s" % [Gear.title(n), Game.weapon_classes[Game.wc_of(n)]["art"]])

# ---------------------------------------------------------------- martial arts
var _unfit_t := 0.0

func _use_skill(i: int, pw := -1.0) -> void:
	var st := Game.state
	var W = Game.world
	if i < 0 or i >= st["sk"].size():
		return
	var k: String = st["sk"][i]
	if not Arts.fits(k):
		if W.now > _unfit_t:
			_unfit_t = W.now + 1.0
			Sfx.play("ui")
			Game.say("「%s」需手持%s才能施展" % [Game.sk_name(k), Arts.wield_txt(k)])
		return
	# a second press of an art that is waiting for one
	if not st2.is_empty() and st2["k"] == k and W.now < float(st2["until"]) and not dead and exe.is_empty():
		if _stage2(k):
			return
	# keeping time with a string of blows
	if not cast.is_empty() and cast["k"] == k and k in Arts.BEAT:
		var ct: float = cast["t"]
		cast["bt"] = -9.0 if ct - float(cast.get("bp", -9.0)) < 0.14 else ct    # hammering the button is not keeping time
		cast["bp"] = ct
		return
	if busy():
		return
	if float(cds.get(k, 0.0)) > 0.0:
		return
	var again: bool = k == "hanfeng" and not multi.is_empty() and W.now < float(multi["until"])
	var cost := Arts.cost(self, k)
	if float(st["qi"]) < cost:
		Game.say("内力不足")
		return
	if pw < 0.0 and k in Arts.CHARGE and skill_held(i):
		# gather strength for as long as the button stays down
		charge = {"k": k, "i": i, "t": 0.0, "steered": false}
		atk = -1
		_auto_face(true)
		return
	var L := Game.slv(k)
	st["qi"] = float(st["qi"]) - cost
	cds[k] = Game.sk_cd(k)
	if k == "hanfeng":
		# three sweeps before it has to rest
		var n: int = int(multi.get("n", 0)) + 1 if again else 1
		if n < 3:
			multi = {"n": n, "until": W.now + 3.0, "rest": W.now + Game.sk_cd(k)}
			cds[k] = 0.55
		else:
			multi = {}
	atk = -1
	# Release along the bearing the player just saw.
	if pw < 0.0:
		_auto_face(k != "dash")
	Sfx.play("skill")
	if k == "dash":
		var w := _wish()
		var dir := w.normalized() if w.length() > 0.2 else fwd()
		facing = atan2(dir.x, dir.z)
		dashing = {"t": 0.28 if L >= 10 else 0.21, "dir": dir, "hit": [], "L": L}
		st2 = {"k": k, "start": W.now, "until": W.now + 2.2, "from": global_position}
		last_dash = W.now
		invulnerable = 0.42 if L >= 10 else 0.3
		cur_anim = ""
		_play("Sprint", 0.03, 2.0)
	else:
		var dur: float = CAST[k][0]
		match k:
			"claw": dur = 0.64 if L >= 5 else 0.6
			"xuan": dur = 1.15 if L >= 5 else 0.9
			"juanchao": dur = 1.25 if L >= 5 else 0.95
			"qianxing": dur = 0.25 + (16 if L >= 10 else 12 if L >= 5 else 8) * 0.07
			"lianzhu": dur = 0.24 + (7 if L >= 5 else 5) * 0.12
		cast = {"k": k, "L": L, "t": 0.0, "d": dur, "f": false, "n": 0, "tk": 0.05, "f0": facing, "i": i, "pw": maxf(1.0, pw)}
		if k in ["star", "tide", "xiegou"]:
			st2 = {"k": k, "start": W.now, "until": W.now + dur}
		match k:
			"palm": invulnerable = 1.05
			"bell": invulnerable = 0.6
			"lie", "fanyin": invulnerable = 0.55
			"chunyang": invulnerable = 0.5
			"guajian": invulnerable = 0.5
			"chuanlin": invulnerable = 0.4
			"lianhua": cast["d"] = 1.15 if L >= 5 else 0.9
			"juanchao": cast["tk"] = 0.12
			"qianxing": cast["nn"] = 16 if L >= 10 else 12 if L >= 5 else 8
			"lianzhu": cast["nn"] = 7 if L >= 5 else 5
			"qingying":
				var tg: Array = W.foes().filter(func(e): return World._d2(e.global_position, global_position) < 9.0 and W._clear_sight(e))
				W.prioritize(tg)
				tg = tg.slice(0, 5 if L >= 10 else 4 if L >= 5 else 3)
				cast["tg"] = tg
				cast["d"] = 0.22 + maxi(1, tg.size()) * 0.17
				invulnerable = float(cast["d"]) + 0.1
			"xiegou": cast["tg"] = []
		var clip: String = CAST[k][1]
		if _bowp and clip == "OverhandThrow":
			clip = "Bow_Draw"
		if k in ["claw", "fuhu", "qianxing", "star", "pofeng", "luoyan", "lianzhu"]:
			_replay_hit(clip, 0.16)
		elif IMPACT.has(clip) and not (k in ["lianhua", "juanchao"]):
			# Land the art's blow about a third of the way in, then let the clip recover.
			_replay_hit(clip, float(cast["d"]) * 0.35)
		else:
			_replay(clip, float(cast["d"]) * 1.15)
	# Each art's own seal, emblem and name; it grows more complete with the art's level.
	SkillFx.cast(W, self, k, L, facing, 0.3 if k == "dash" else float(cast.get("d", 0.6)))
	if Coop.on:
		Coop.I.cast(k, L, facing, 0.3 if k == "dash" else float(cast.get("d", 0.6)))
	Brawl.on_cast(self, k, float(cast.get("d", 0.3)))
	emp = {"sect": Arts.sect(k), "until": W.now + float(cast.get("d", 0.3)) + Arts.EMP_T}
	if L >= 10 and randf() < 0.35:
		Fx.number(W, global_position + Vector3(0, 3.1, 0), "化境", GOLD, 96)
	Game.skills_changed.emit()

## The second press of an art. Returns false when it cannot be done right now.
func _stage2(k: String) -> bool:
	var W = Game.world
	var st := Game.state
	var S := st2
	var L := Game.slv(k)
	var A := float(Game.attack())
	var m := Game.sk_mul(k)
	var p := global_position
	var mid: bool = not cast.is_empty() and cast["k"] == k      # pressed while the art itself is still going
	match k:
		"star":
			# turn at once; turning in the middle of the feint is the true 回马枪
			if not mid or cast["f"] or float(cast["t"]) / float(cast["d"]) >= 0.74:
				return false
			var pr: float = float(cast["t"]) / float(cast["d"])
			if pr > 0.5 and pr < 0.7:
				cast["pw"] = 1.8
				Fx.number(W, p + Vector3(0, 2.8, 0), "回马", GOLD, 96)
				W.slowmo(0.25, 0.3)
			cast["t"] = float(cast["d"]) * 0.76
			cast["n"] = 3
		"tide":
			if not mid or cast["f"] or model.position.y < 0.2:
				return false
			cast["early"] = true
			cast["t"] = float(cast["d"]) * 0.56
		"xiegou":
			if not mid or not cast["f"] or cast.has("f2") or (cast["tg"] as Array).is_empty() or cast.has("fly"):
				return false
			var tgt = cast["tg"][0]
			if not is_instance_valid(tgt) or tgt.dead or not W._clear_sight(tgt):
				return false
			cast["fly"] = tgt
			cast["fly0"] = p
			for e in cast["tg"]:
				if is_instance_valid(e):
					e.hook = {}
			invulnerable = maxf(invulnerable, 0.4)
			Fx.number(W, p + Vector3(0, 2.6, 0), "扑", Color(1.0, 0.4, 0.45), 80)
		_:
			if busy():
				return false
			match k:
				"dash":
					var to: Vector3 = S["from"] - p
					to.y = 0.0
					if to.length() < 0.8:
						return false
					var dir := to.normalized()
					facing = atan2(dir.x, dir.z)
					dashing = {"t": minf(0.32, to.length() / 34.0), "dir": dir, "hit": [], "L": L}
					invulnerable = maxf(invulnerable, 0.3)
					cur_anim = ""
					_play("Sprint", 0.03, 2.0)
					Sfx.play("skill")
				"liuyun":
					if orb.is_empty():
						return false
					var nodes: Array = orb["n"]
					var foes: Array = W.foes()
					for i in nodes.size():
						var g: Node3D = nodes[i]
						var a := float(orb["a"]) + float(i) / nodes.size() * TAU
						if foes.size():
							var e: Node3D = foes[i % foes.size()]
							var dv: Vector3 = e.global_position - g.global_position
							a = atan2(dv.x, dv.z)
						_proj(a, 26.0, 0.7, 0.9, 1.1 * m, Color(0.75, 0.96, 1.0), k, {"pos": g.global_position, "w": 0.5, "len": 1.4, "home": true, "once": true})
					_end_orbs(true)
					Sfx.play("thrust")
					Fx.ring(W, p, 3.0, Color(0.75, 0.96, 1.0), 0.35)
					_replay("Spell_Simple_Shoot", 0.4)
				"bell":
					if shield <= 0.0:
						return false
					var soak := clampf(bell_abs / maxf(1.0, float(st["mhp"])), 0.0, 0.6)
					shield = 0.0
					if bell_mesh:
						bell_mesh.visible = false
					Sfx.play("bell")
					Sfx.play("boom")
					W.shake(0.9)
					Fx.ring(W, p, 6.0, Color(1.0, 0.82, 0.38), 0.5)
					Fx.ring(W, p, 4.0, Color.WHITE, 0.35)
					Fx.burst(W, p + Vector3(0, 1.2, 0), 44, Color(1.0, 0.82, 0.38), 12.0, 0.6)
					Fx.number(W, p + Vector3(0, 3.0, 0), "震", GOLD, 110)
					_ring_hit(p, 6.0, (1.5 + soak * 5.0) * m, 18.0, true, k, Color(1.0, 0.82, 0.38), Vector3.ZERO, 0.1)
					_replay("Shield_OneShot", 0.45)
				"guajian":
					var back: Vector3 = S["from"] - p
					back.y = 0.0
					if back.length() < 1.5:
						return false
					facing = atan2(back.x, back.z)
					cast = {"k": k, "L": L, "t": 0.0, "d": CAST[k][0], "f": false, "n": 0, "tk": 0.05, "f0": facing, "i": -1, "pw": 1.0, "s2": true}
					invulnerable = maxf(invulnerable, 0.5)
					_replay_hit(CAST[k][1], float(cast["d"]) * 0.35)
					Sfx.play("skill")
				"lian":
					if buf.is_empty():
						return false
					var left := clampf(float(buf["t"]) / 8.0, 0.2, 1.2)
					buf = {}
					Game.hero_buff = 0.0
					Sfx.play("bell")
					Sfx.play("boom")
					W.shake(0.7)
					for i in 3:
						W.delay(i * 0.1, func(): Fx.ring(W, p, 3.0 + i * 1.6, Color(1.0, 0.85, 0.38) if i % 2 == 0 else Color.WHITE, 0.45))
					Fx.burst(W, p + Vector3(0, 0.5, 0), 40, Color(1.0, 0.85, 0.44), 10.0, 0.8, 2.0)
					Fx.number(W, p + Vector3(0, 3.0, 0), "莲绽", GOLD, 100)
					_ring_hit(p, 6.2, (1.4 + left) * m, 20.0, true, k, Color(1.0, 0.85, 0.38), Vector3.ZERO, 0.08)
					_replay("Spell_Simple_Shoot", 0.5)
				"xingyu":
					cast = {"k": k, "L": L, "t": 0.0, "d": CAST[k][0], "f": false, "n": 0, "tk": 0.05, "f0": facing, "i": -1, "pw": 1.0, "s2": true}
					invulnerable = maxf(invulnerable, 0.3)
					_replay_hit(CAST[k][1], float(cast["d"]) * 0.35)
					Fx.dust(W, p, 4, Color(0.62, 0.56, 0.48), 0.6)
					Sfx.play("dodge")
				"jili":
					if not S["tok"]["live"]:
						return false
					S["tok"]["live"] = false
					var c: Vector3 = S["c"]
					var R: float = S["R"]
					Sfx.play("boom")
					W.shake(0.6)
					Fx.ring(W, c, R + 1.4, Color.WHITE, 0.4)
					ElemFx.quake(W, c, R, Color(1.0, 0.82, 0.38))
					for e in _ring_hit(c, R + 1.2, 2.0 * m, 10.0, true, k, Color(0.62, 0.62, 0.7), Vector3.ZERO, 0.08):
						if e is Enemy and not e.dead:
							e.afflict("bleed", 4.0, A * 0.3)
				"duwu":
					var cl = W.pop_cloud(S["at"])
					if cl == null:
						return false
					var c2: Vector3 = cl["pos"]
					var R2: float = float(cl["r"]) + 0.8
					Sfx.play("boom")
					W.shake(0.6)
					Fx.ring(W, c2, R2, Color(0.6, 1.0, 0.35), 0.45)
					Fx.burst(W, c2 + Vector3(0, 0.6, 0), 40, Color(0.54, 1.0, 0.29), 10.0, 0.7, 1.5)
					Fx.number(W, c2 + Vector3(0, 2.6, 0), "毒爆", Color(0.6, 1.0, 0.35), 100)
					for e in W.targets():
						if World._d2(e.global_position, c2) > R2 + e.hit_radius or not W._clear_sight(e):
							continue
						var sick: bool = e is Enemy and e.fx.has("poison")
						var dv2: Vector3 = e.global_position - c2
						dv2.y = 0.0
						W.hit(e, A * (2.8 if sick else 1.6) * m, 8.0, dv2.normalized() if dv2.length() > 0.01 else fwd(), true, {"col": Color(0.6, 1.0, 0.35), "hs": 0.06, "sk": k})
				_:
					return false
	st2 = {}
	emp = {"sect": Arts.sect(k), "until": W.now + Arts.EMP_T}
	Game.skills_changed.emit()
	return true

func _proj(dir_face: float, sp: float, life: float, r: float, dm: float, col: Color, sk: String, extra := {}) -> void:
	var dir := Vector3(sin(dir_face), 0, cos(dir_face))
	var q := {"pos": global_position + dir + Vector3(0, 1.0, 0), "dir": dir, "sp": sp, "l": life, "r": r, "own": "p", "dmg": Game.attack() * dm, "col": col, "sk": sk}
	q.merge(extra, true)
	Game.world.add_proj(q)

func _loop_clip(clip: String, every: float, c: Dictionary) -> void:
	c["lp"] = float(c.get("lp", 0.0)) - get_physics_process_delta_time()
	if c["lp"] <= 0.0:
		c["lp"] = every
		if IMPACT.has(clip):
			_strike(clip, every * 0.5, 2.6)
		else:
			_replay(clip, every * 1.1, 0.03)

func _cast_tick(dt: float, w: Vector3) -> Vector3:
	var W = Game.world
	var st := Game.state
	var C := cast
	var k: String = C["k"]
	var L: int = C["L"]
	C["t"] += dt
	var t: float = C["t"]
	var pr: float = minf(1.0, t / float(C["d"]))
	var f := fwd()
	var p := global_position
	var mv := Vector3.ZERO
	var A := float(Game.attack())
	var m := Game.sk_mul(k)
	var pw: float = C.get("pw", 1.0)
	m *= 1.0 + (pw - 1.0) * 0.5
	if t - float(C.get("bt", -9.0)) < 0.24:
		m *= 1.5                                # a blow pressed in time
	m *= 1.0 + 0.07 * int(C.get("tap", 0))
	if Arts.HOLD.has(k) and skill_held(int(C.get("i", -1))) and float(C.get("ext", 0.0)) < float(Arts.HOLD[k]) and float(st["qi"]) > 1.0 and (k != "gui" or C["f"]):
		# kept going for as long as the button stays down and there is 内力 to spend
		C["d"] += dt
		C["ext"] = float(C.get("ext", 0.0)) + dt
		st["qi"] = maxf(0.0, float(st["qi"]) - Arts.HOLD_QI * dt)
		if k == "gui" and not regen.is_empty():
			regen["t"] = float(regen["t"]) + dt
		pr = minf(1.0, t / float(C["d"]))
	match k:
		"arc":
			if not C["f"] and t > 0.21:
				C["f"] = true
				var big := L >= 10
				var after_dash: bool = W.now - last_dash < 1.6
				if after_dash:
					Fx.number(W, p + Vector3(0, 2.6, 0), "燕月", Color(0.75, 0.96, 1.0), 72)
				for da in ([0.0, -0.3, 0.3, -0.6, 0.6] if L >= 5 and after_dash else [0.0, -0.3, 0.3] if L >= 5 or after_dash else [0.0]):
					_proj(facing + da, 26.0 if big else 20.0, 0.75, 2.4 if big else 1.9, 2.1 * m * (0.7 if da != 0.0 else 1.0), Color(0.75, 0.96, 1.0), k, {"w": 2.4 if big else 1.9, "len": 2.0})
				Sfx.play("swing")
		"palm":
			var R := (7.0 if L >= 5 else 6.0) * Arts.reach_scale(pw)
			if pr > 0.12 and pr < 0.62:
				for e in W.foes():
					var dv: Vector3 = p - e.global_position
					dv.y = 0.0
					var dist := dv.length()
					if dist < R + e.hit_radius and dist > 1.3 and W._clear_sight(e):
						var n := dv / dist
						var tan := Vector3(-n.z, 0, n.x)
						e.move_and_collide((n * 0.8 + tan * 0.6) * (2.2 if e is Enemy and e.major else 5.5) * dt)
			if not C.has("w1") and pr > 0.3:
				C["w1"] = true
				Fx.ring(W, p, 3.0, Color(0.75, 0.91, 1.0), 0.5)
				Fx.disc(W, p, R * 0.9, Color(0.62, 0.86, 1.0), 0.9, 0.18)
			if not C["f"] and pr >= 0.72:
				C["f"] = true
				var R2 := Arts.radius(k, L, pw)
				Fx.ring(W, p, R2 + 0.4, Color(0.62, 0.86, 1.0), 0.5)
				Fx.slash(W, p, facing, 5.2, 1.4, Color(0.75, 0.91, 1.0), 0.3)
				Fx.burst(W, p + f + Vector3(0, 1.1, 0), 40, Color(0.75, 0.91, 1.0), 13.0, 0.5)
				W.shake(0.9)
				Sfx.play("boom")
				for e in W.targets():
					var dv2: Vector3 = e.global_position - p
					dv2.y = 0.0
					var d2 := dv2.length()
					if d2 < R2 + e.hit_radius and W._clear_sight(e):
						var front := dv2.normalized().dot(f) > 0.2
						W.hit(e, A * (2.8 if front else 2.0) * m, 24.0 if front else 16.0, dv2.normalized() if d2 > 0.01 else f, true, {"col": Color(0.75, 0.91, 1.0), "hs": 0.1, "sk": k})
						if e is Enemy and not e.dead and e.d.has("armor"):
							e.poise = e.grit if e.guard_t <= 0.0 else 0.0
			if L >= 10 and C["f"] and not C.has("f2") and pr > 0.86:
				C["f2"] = true
				Fx.ring(W, p, 9.0, Color(0.62, 0.86, 1.0), 0.45)
				Sfx.play("boom")
				_ring_hit(p, 8.5, 1.2 * m, 12.0, true, k, Color(0.75, 0.91, 1.0))
		"tide":
			if pr > 0.16 and pr < 0.52:
				mv = f * 7.0
				model.position.y = sin((pr - 0.16) / 0.36 * PI) * 0.9
			else:
				model.position.y = 0.0
			if not C["f"] and pr >= 0.56:
				C["f"] = true
				var n2 := 7 if L >= 5 else 5
				var col := Color(1.0, 0.63, 0.25)
				var o := p
				if C.get("early", false):
					# brought down on the spot: one wide blow all round instead of the line
					model.position.y = 0.0
					ElemFx.quake(W, o, 5.2, col)
					Fx.ring(W, o, 3.4, Color.WHITE, 0.3)
					W.shake(0.9)
					Sfx.play("boom")
					_ring_hit(o, 5.0, 3.0 * m, 14.0, true, k, col, Vector3.ZERO, 0.1)
					n2 = 0
				if n2 > 0:
					ElemFx.quake(W, o + f * 1.6, 3.4, col)
					W.shake(0.8)
					Sfx.play("boom")
					_ring_hit(o + f * 1.6, 2.6, 2.4 * m, 12.0, true, k, col, f, 0.1)
				for i in range(1, n2 + 1):
					W.delay(i * 0.075, func():
						var x := o + f * (2.2 + i * 1.5)
						Fx.ring(W, x, 2.2, col, 0.35)
						ElemFx.cracks(W, x, 1.9, col)
						if ElemFx.afford(1.0):
							ElemFx.stones(W, x, 7, 2.0)
						var got := _ring_hit(x, 2.0 * (1.2 if L >= 5 else 1.0), 1.1 * m, 8.0, i == n2, k, col, f, 0.03)
						if i == n2 and L >= 10:
							for e in got:
								if e is Enemy and not e.dead:
									e.daze(1.0)
						W.shake(0.25))
		"star":
			if pr > 0.52 and pr < 0.68:
				mv = -f * 9.0
			if pr > 0.76 and pr < 0.86:
				mv = f * 26.0
			var hs := [0.16, 0.31, 0.46]
			if C["n"] < 3 and pr >= hs[C["n"]]:
				C["n"] += 1
				Sfx.play("thrust")
				_strike("Spear_Thrust_A" if C["n"] % 2 else "Spear_Thrust_B", 0.05, 1.5)
				Fx.beam(W, p + f * 0.5, facing, 3.6, 0.22, Color(1.0, 0.54, 0.35), 0.14)
				_cone_hit(4.0, 0.6, 0.9 * m, 5.0, false, k, Color(1.0, 0.54, 0.35))
			if not C["f"] and pr >= 0.84:
				C["f"] = true
				_strike("Spear_Lunge", 0.08, 1.4)
				Sfx.play("thrust")
				Sfx.play("boom")
				W.shake(0.6)
				Fx.beam(W, p, facing, 7.0, 0.5, Color(1.0, 0.75, 0.54), 0.25)
				for da in ([-0.12, 0.12] if L >= 10 else [0.0]):
					_proj(facing + da, 30.0, 0.5 if L >= 5 else 0.38, 1.3, 2.6 * m, Color(1.0, 0.63, 0.44), k, {"w": 0.6, "len": 3.0})
		"bell":
			if not C["f"] and pr >= 0.5:
				C["f"] = true
				shield = 6.0 if L >= 5 else 4.0
				bell_abs = 0.0
				st2 = {"k": k, "start": W.now, "until": W.now + shield}
				Sfx.play("bell")
				W.shake(0.6)
				Fx.ring(W, p, 5.0, Color(1.0, 0.82, 0.38), 0.5)
				Fx.burst(W, p + Vector3(0, 1.2, 0), 36, Color(1.0, 0.82, 0.38), 9.0, 0.6)
				_ring_hit(p, 4.5, 1.3 * m, 16.0, true, k, Color(1.0, 0.82, 0.38), Vector3.ZERO, 0.08)
				_bell_show()
				_aid(k, L, 1.0, Color(1.0, 0.82, 0.38))
		"fly":
			if not C["f"] and pr >= 0.48:
				C["f"] = true
				Sfx.play("thrust")
				var nn := 8 if L >= 5 else 6
				for i in nn:
					var a := facing + (float(i) / (nn - 1) - 0.5) * 1.5
					_proj(a, 17.0, 1.1, 0.5, 0.85 * m, Color(0.6, 1.0, 0.82), k, {"home": true, "once": true, "w": 0.25, "len": 0.9, "pos": p + Vector3(sin(a) * 0.6, 1.2, cos(a) * 0.6), "boom": L >= 10})
		"claw":
			if t < 0.16 and W.nearest(0.7) == null:      # up to the foe, not past it
				mv = f * 26.0
			var times := [0.18, 0.29, 0.4, 0.5]
			var nh := 4 if L >= 5 else 3
			if C["n"] < nh and t >= times[C["n"]]:
				C["n"] += 1
				var follow := "Punch_Jab" if Game.wc_cur() == "talon" else "Sword_Light_B"
				_strike("Melee_Hook" if C["n"] % 2 else follow, 0.05, 1.7)
				var tot := 0
				for r in _cone_hit(2.8, 0.3, 0.95 * m, 4.0, C["n"] == nh, k, Color(1.0, 0.29, 0.42), true, 0.05):
					tot += int(r[1])
				Fx.slash(W, p, facing + (0.3 if C["n"] % 2 else -0.3), 2.6, 1.6, Color(1.0, 0.23, 0.35), 0.16)
				Sfx.play("swing")
				if tot > 0:
					# the nearer to death, the deeper it drinks
					var h: float = round(tot * (0.4 if L >= 10 else 0.25) * (1.0 + 1.2 * (1.0 - float(st["hp"]) / maxf(1.0, float(st["mhp"])))))
					st["hp"] = minf(float(st["mhp"]), float(st["hp"]) + h)
					Fx.number(W, p + Vector3(0, 2.2, 0), "+%d" % int(h), Color(0.5, 1.0, 0.6), 56)
		"xiewei":
			var cx := Color(0.85, 0.2, 0.42)
			if t < 0.22:
				mv = f * 20.0
			elif not C["f"]:
				C["f"] = true
				Sfx.play("thrust")
				Fx.beam(W, p - f * 0.8, facing, 3.6, 0.45, cx, 0.3, 1.1)
				Fx.burst(W, p + f * 1.6 + Vector3(0, 1.0, 0), 16, Color(0.55, 1.0, 0.3), 6.0, 0.5)
				for e in _lane_hit(p - f * 0.8, f, 3.6, 0.9, 2.0 * m, 5.0, true, k, cx):
					if e is Enemy and not e.dead:
						e.poison(A * 0.4 * m, 4.0)
						e.afflict("stun", 0.6)
		"duanlang":
			if not C["f"] and pr >= 0.42:
				C["f"] = true
				var cd2 := Color(0.4, 0.76, 1.0)
				Sfx.play("swing")
				Sfx.play("boom")
				W.shake(0.4)
				Fx.slash(W, p, facing, 3.4, 2.4, cd2, 0.25)
				_proj(facing, 16.0, 0.66, 1.6, 2.4 * m, cd2, k, {"w": 3.4, "len": 1.2, "kb": 13.0, "pos": p + f * 1.2 + Vector3(0, 0.9, 0)})
		"hengsao":
			if not C["f"] and pr >= 0.4:
				C["f"] = true
				var ch := Color(1.0, 0.82, 0.5)
				Sfx.play("swing_heavy")
				W.shake(0.4)
				Fx.slash(W, p, facing, 4.6, PI, ch, 0.26)
				Fx.slash(W, p, facing, 3.4, PI, Color(1.0, 0.95, 0.8), 0.2)
				_cone_hit(4.6, 0.0, 2.2 * m, 12.0, true, k, ch, true, 0.07)
		"yunxia":
			if not C["f"] and pr >= 0.45:
				C["f"] = true
				var cy := Color(1.0, 0.72, 0.85)
				var c0 := p
				var mh := float(st["mhp"])
				Sfx.play("bell")
				Fx.disc(W, c0, 3.6, cy, 4.0, 0.2)
				for i in 8:
					W.delay(0.5 * i + 0.05, func():
						if dead or not is_inside_tree():
							return
						Fx.ring(W, c0, 3.6, cy, 0.35)
						_ring_hit(c0, 3.6, 0.35 * m, 1.0, false, k, cy)
						if World._d2(global_position, c0) < 3.6:
							_heal_in(round(mh * 0.03)))
				_aid(k, L, 1.0, cy)
		"dubao":
			if not C["f"] and t >= 0.35:
				C["f"] = true
				var cb := Color(0.62, 0.34, 0.9)
				Sfx.play("boom")
				W.shake(0.6)
				Fx.ring(W, p, 4.2, cb, 0.5)
				Fx.burst(W, p + Vector3(0, 0.6, 0), 34, Color(0.5, 0.95, 0.3), 9.0, 0.8)
				for e in W.targets():
					var dv9: Vector3 = e.global_position - p
					dv9.y = 0.0
					if dv9.length() > 4.2 + e.hit_radius or not W._clear_sight(e):
						continue
					var sick: bool = e is Enemy and (e.fx.has("poison") or float(e.pv.get("psn", 0.0)) > W.now)
					W.hit(e, A * (3.0 if sick else 1.8) * m, 6.0, dv9.normalized() if dv9.length() > 0.01 else f, sick, {"col": cb, "hs": 0.06, "sk": k})
					if sick and e is Enemy and not e.dead:
						e.afflict("stun", 0.8)
						Fx.number(W, e.global_position + Vector3(0, 2.6, 0), "毒发", Color(0.6, 1.0, 0.35), 64)
		"chuanlin":
			if not C["f"] and t >= 0.08:
				C["f"] = true
				var cc2 := Color(0.7, 0.85, 1.0)
				var d7: float = maxf(0.0, W.clear_distance(p, f, 7.0) - 0.5)
				Sfx.play("swing")
				Fx.beam(W, p, facing, d7, 0.5, cc2, 0.3, 1.0)
				Fx.burst(W, p + Vector3(0, 1.0, 0), 14, cc2, 5.0, 0.4)
				_lane_hit(p, f, d7, 1.0, 2.2 * m, 2.0, true, k, cc2)
				global_position = p + f * d7
				Fx.burst(W, global_position + Vector3(0, 1.0, 0), 14, cc2, 5.0, 0.4)
		"zuibu":
			var cz := Color(0.95, 0.72, 0.36)
			var ph2 := fmod(t, 0.3)
			if t < 0.9 and ph2 < 0.2:
				mv = f * 11.0
				model.position.y = sin(ph2 / 0.2 * PI) * 0.5
			else:
				model.position.y = 0.0
			if int(C["n"]) < 3 and t >= int(C["n"]) * 0.3 + 0.21:
				C["n"] = int(C["n"]) + 1
				var fin: bool = int(C["n"]) == 3
				var cz2 := p + f * 0.8
				_strike("Sword_Heavy_D", 0.04, 2.4)
				Sfx.play("boom" if fin else "swing")
				W.shake(0.6 if fin else 0.25)
				Fx.ring(W, cz2, 2.4, cz, 0.35)
				for e in _ring_hit(cz2, 2.4, (1.5 if fin else 0.9) * m, 10.0 if fin else 4.0, fin, k, cz):
					if fin and e is Enemy and not e.dead:
						e.afflict("stun", 0.8)
		"huixuan":
			if not C["f"] and pr >= 0.4:
				C["f"] = true
				var cx2 := Color(0.78, 0.66, 1.0)
				var far: float = W.clear_distance(p, f, 10.0)
				var dm2 := 1.3 * m
				Sfx.play("thrust")
				_proj(facing, 20.0, maxf(0.05, (far - 1.0) / 20.0), 0.9, dm2, cx2, k, {"w": 1.4, "len": 1.4, "kb": 1.5})
				var tip := p + f * far + Vector3(0, 1.0, 0)
				W.delay(maxf(0.05, (far - 1.0) / 20.0) + 0.02, func():
					if dead or not is_inside_tree():
						return
					var back: Vector3 = global_position + Vector3(0, 1.0, 0) - tip
					back.y = 0.0
					if back.length() < 0.5:
						return
					Sfx.play("swing")
					W.add_proj({"pos": tip, "dir": back.normalized(), "sp": 20.0, "l": back.length() / 20.0, "r": 0.9, "own": "p", "dmg": Game.attack() * dm2, "col": cx2, "sk": k, "w": 1.4, "len": 1.4, "far": true, "kb": 1.5}))
		"binglao":
			if not C["f"] and pr >= 0.35:
				C["f"] = true
				var ci := Color(0.62, 0.86, 1.0)
				var c1 := p + f * minf(5.5, W.clear_distance(p, f, 5.5))
				c1.y = p.y
				Sfx.play("bell")
				Fx.disc(W, c1, 3.0, ci, 0.7, 0.25)
				Fx.ring(W, c1, 3.0, ci, 0.7)
				W.delay(0.7, func():
					if not is_inside_tree():
						return
					Sfx.play("boom")
					W.shake(0.5)
					Fx.ring(W, c1, 3.0, Color(0.9, 0.97, 1.0), 0.4)
					Fx.burst(W, c1 + Vector3(0, 0.3, 0), 30, ci, 9.0, 0.8, 2.0)
					for e in _ring_hit(c1, 3.0, 2.0 * m, 2.0, true, k, ci):
						if e is Enemy and not e.dead:
							e.afflict("freeze", 1.0)
							e.afflict("chill", 3.0))
		"lie":
			model.position.y = sin(pr / 0.55 * PI) * 0.9 if pr < 0.55 else 0.0
			if not C["f"] and pr >= 0.55:
				C["f"] = true
				var R3 := Arts.radius(k, L, pw)
				var col2 := Color(1.0, 0.72, 0.44)
				ElemFx.quake(W, p, R3, col2)
				W.shake(0.85)
				Sfx.play("boom")
				_ring_hit(p, R3, 2.2 * m, 14.0, true, k, col2, Vector3.ZERO, 0.1)
				if L >= 10:
					W.delay(0.28, func():
						Fx.ring(W, p, R3 + 2.2, col2, 0.45)
						Sfx.play("boom")
						for e in _ring_hit(p, R3 + 2.2, 1.0 * m, 8.0, false, k, col2):
							if e is Enemy and not e.dead:
								e.daze(1.0))
		"xuan":
			spin = t * 22.0
			if w.length() > 0.2:
				mv = w.normalized() * 6.0
			C["tk"] -= dt
			if C["tk"] <= 0.0:
				C["tk"] = 0.15
				var R4 := 3.4 if L >= 10 else 2.8
				var last: bool = t + 0.15 >= float(C["d"])
				Fx.slash(W, p, facing + spin, R4, 2.4, Color(1.0, 0.88, 0.63), 0.14)
				Sfx.play("swing")
				_ring_hit(p, R4, 0.75 * m, 12.0 if last else 5.0, last, k, Color(1.0, 0.88, 0.63), Vector3.ZERO, 0.03)
		"zhi":
			if not C["f"] and t > 0.16:
				C["f"] = true
				Sfx.play("thrust")
				var ds: Array = [-0.12, 0.0, 0.12] if L >= 10 else [-0.07, 0.07] if L >= 5 else [0.0]
				for da in ds:
					_proj(facing + da, 38.0, 0.6, 0.9, 2.3 * m * (0.8 if ds.size() > 1 else 1.0), Color(0.85, 0.78, 1.0), k, {"w": 0.4, "len": 2.4, "pos": p + Vector3(sin(facing + da), 1.2, cos(facing + da))})
		"gui":
			if not C["f"] and pr >= 0.5:
				C["f"] = true
				var pct := 0.5 if L >= 10 else 0.4 if L >= 5 else 0.3
				regen = {"t": 3.0, "per": float(st["mhp"]) * pct / 3.0, "half": L >= 10}
				reg_t = 0.0
				Sfx.play("bell")
				Fx.ring(W, p, 3.2, Color(0.54, 1.0, 0.69), 0.6)
				Fx.burst(W, p + Vector3(0, 1.1, 0), 30, Color(0.54, 1.0, 0.69), 5.0, 0.9)
				_aid(k, L, 1.0, Color(0.54, 1.0, 0.69))
		"chun":
			if not C["f"] and pr >= 0.45:
				C["f"] = true
				var pct2 := 0.4 if L >= 10 else 0.3 if L >= 5 else 0.25
				_heal_in(round(float(st["mhp"]) * pct2 * (1.0 + (pw - 1.0) * 0.7)))
				if L >= 10:
					regen = {"t": 2.0, "per": float(st["mhp"]) * 0.05, "half": false}
					reg_t = 0.0
				Sfx.play("bell")
				Fx.ring(W, p, 2.6, Color(0.54, 1.0, 0.78), 0.55)
				Fx.burst(W, p + Vector3(0, 0.4, 0), 34, Color(0.54, 1.0, 0.78), 4.0, 1.0, 2.0)
				_aid(k, L, pw, Color(0.54, 1.0, 0.78))
		"lian":
			if not C["f"] and pr >= 0.5:
				C["f"] = true
				buf = {"t": 12.0 if L >= 10 else 10.0 if L >= 5 else 8.0, "atk": 0.4 if L >= 10 else 0.3 if L >= 5 else 0.2, "def": 0.3 if L >= 10 else 0.25 if L >= 5 else 0.2, "heal": L >= 10, "tk": 0.0}
				Game.hero_buff = float(buf["atk"])
				st2 = {"k": k, "start": W.now, "until": W.now + float(buf["t"])}
				Sfx.play("bell")
				Fx.ring(W, p, 3.4, Color(1.0, 0.85, 0.38), 0.6)
				Game.say("金莲护法：攻击提升，受伤减少")
				_aid(k, L, 1.0, Color(1.0, 0.85, 0.38))
		# ---- 华山
		"guajian":
			var ln := 10.5 if L >= 5 else 8.5
			var col := Color(0.72, 0.86, 1.0)
			if not C.has("o"):
				C["o"] = p
			if pr > 0.18 and pr < 0.6:
				mv = f * (ln / (0.42 * float(C["d"])))
			if not C["f"] and pr >= 0.3:
				C["f"] = true
				Sfx.play("thrust")
				Fx.beam(W, C["o"], facing, ln + 1.0, 0.45, col, 0.3)
				W.shake(0.35)
				_lane_hit(C["o"], f, ln + 1.2, 1.5, 2.3 * m, 6.0, true, k, col)
				if not C.get("s2", false):
					st2 = {"k": k, "start": W.now, "until": W.now + 2.6, "from": C["o"]}
			if L >= 10 and not C.has("f2") and pr >= 0.82:
				C["f2"] = true
				Sfx.play("swing")
				Fx.slash(W, p, facing + PI, 3.2, 3.6, col, 0.2)
				_ring_hit(p, 3.2, 1.2 * m, 6.0, false, k, col)
		"luoyan":
			var hs3 := [0.22, 0.48, 0.8]
			var col := Color(0.8, 0.9, 1.0)
			var big := 1.25 if L >= 5 else 1.0
			model.position.y = sin(clampf(pr / 0.8, 0.0, 1.0) * PI) * 0.9 if pr < 0.8 else 0.0
			if C["n"] < 3 and pr >= hs3[C["n"]]:
				var i: int = C["n"]
				C["n"] += 1
				var last := i == 2
				_strike(["Sword_Aerial_A", "Sword_Aerial_B", "Sword_Heavy_C"][i], 0.1, 1.3)
				Sfx.play("swing_heavy" if last else "swing")
				var R := (3.0 + i * 0.7) * big
				Fx.slash(W, p, facing, R, 2.2 + i * 0.5, col, 0.22, 1.2, 1.2 if i % 2 == 0 else -1.2)
				_cone_hit(R, 0.35 - i * 0.15, (1.0 + i * 0.6) * m, 4.0 + i * 5.0, last, k, col, false, 0.05 + i * 0.03)
				if last:
					W.shake(0.7)
					Sfx.play("boom")
					Fx.ring(W, p + f * 1.8, R, col, 0.4)
					if L >= 10:
						_ring_hit(p, R + 1.2, 1.0 * m, 9.0, false, k, col)
						Fx.ring(W, p, R + 1.2, Color.WHITE, 0.45)
		# ---- 丐帮
		"lianhua":
			var col := Color(0.86, 0.72, 0.42)
			if not C.has("tt"):
				C["tt"] = float(C["d"]) / (4 if L >= 5 else 3)     # one turn of the staff
			var tt: float = C["tt"]
			spin = t / tt * TAU
			if w.length() > 0.2 and C.has("ext"):
				mv = w.normalized() * 3.5
			if t >= (float(C["n"]) + 0.5) * tt and (float(C["n"]) + 0.5) * tt < float(C["d"]):
				C["n"] += 1
				var last: bool = (float(C["n"]) + 0.5) * tt >= float(C["d"]) and not (skill_held(int(C.get("i", -1))) and float(C.get("ext", 0.0)) < float(Arts.HOLD[k]) and float(st["qi"]) > 4.0)
				Sfx.play("swing_heavy" if last else "swing")
				Fx.slash(W, p, facing + C["n"] * 1.3, 3.8, TAU * 0.95, col, 0.22)
				for e in _ring_hit(p, 3.8, (1.3 if last else 0.75) * m, 9.0 if last else 2.0, last, k, col):
					if e is Enemy and not e.dead:
						if last:
							e.daze(1.2)
						elif L >= 10 and not e.major:
							var pull: Vector3 = p - e.global_position
							pull.y = 0.0
							e.move_and_collide(pull * 0.35)      # not through a wall
				if last:
					W.shake(0.5)
					Fx.ring(W, p, 4.0, col, 0.4)
		"pofeng":
			var nn := 8 if L >= 5 else 6
			var col := Color(0.92, 0.74, 0.4)
			if C["n"] < nn and pr >= 0.08 + 0.6 * float(C["n"]) / nn:
				C["n"] += 1
				_strike("Sword_Heavy_A" if C["n"] % 2 == 0 else "Sword_Heavy_B", 0.05, 2.0)
				Sfx.play("swing")
				Fx.beam(W, p + f * 0.4, facing + randf_range(-0.35, 0.35), 3.4, 0.26, col, 0.12)
				_cone_hit(3.6, 0.45, 0.42 * m, 1.5, false, k, col, false, 0.02)
			if not C["f"] and pr >= 0.82:
				C["f"] = true
				_strike("Sword_GroundPound", 0.1, 1.3)
				Sfx.play("boom")
				Sfx.play("thump")
				W.shake(0.8)
				Fx.ring(W, p + f * 2.0, 3.4, col, 0.45)
				Fx.dust(W, p + f * 2.0, 10)
				_ring_hit(p + f * 2.0, 3.0, 2.0 * m, 11.0, true, k, col, f, 0.1)
				if L >= 10:
					_proj(facing, 18.0, 0.5, 1.6, 1.2 * m, col, k, {"w": 2.2, "len": 1.6})
		# ---- 神箭山庄
		"lianzhu":
			var nn: int = C["nn"]
			var mk := _mark_for()
			if mk:
				var to_mk := mk.global_position - p
				facing = lerp_angle(facing, atan2(to_mk.x, to_mk.z), 1.0 - exp(-dt * 18.0))
			elif w.length() > 0.3:
				facing = lerp_angle(facing, atan2(w.x, w.z), 1.0 - exp(-dt * 6.0))
			if C["n"] < nn and t >= 0.1 + C["n"] * 0.12:
				C["n"] += 1
				var last: bool = C["n"] == nn and L >= 10
				_strike("Bow_Draw" if _bowp else "OverhandThrow", 0.045, 2.2)
				Sfx.play("bow", 1.25)
				_arrow(facing + (0.0 if w.length() > 0.3 else randf_range(-0.025, 0.025)), 14.0, 0.55 * m,
					{"sk": k, "col": Color(0.84, 0.92, 0.44), "once": not last, "kb": 12.0 if last else 2.0, "big": last})
		"chuanyun":
			if not C["f"] and pr >= 0.35:
				C["f"] = true
				_cloud_arrow(L, pw, m)
		"jianyu":
			if not C["f"] and pr >= 0.35:
				C["f"] = true
				var cy := Color(0.91, 0.94, 0.63)
				var c0 := p + f * minf(8.0, W.clear_distance(p, f, 8.0))
				var mk2 := _mark_for(12.0)
				if mk2 and World._d2(mk2.global_position, p) < 12.0 and W._clear_sight(mk2):
					c0 = mk2.global_position
				c0.y = p.y
				Sfx.play("bow", 0.9)
				Fx.arrow_fly(W, p + Vector3(0, 1.5, 0) + f * 0.6, (f * 0.3 + Vector3.UP).normalized(), 12.0, 40.0, cy)
				Fx.disc(W, c0, 3.4, cy, 1.95, 0.2)
				Fx.ring(W, c0, 3.4, cy, 0.5)
				for i in 6:
					W.delay(0.4 + i * 0.25, func():
						if not is_inside_tree() or dead:
							return
						Fx.arrow_rain(W, c0, 3.4, cy, 8)
						Sfx.play("thrust", 1.3)
						for e in _ring_hit(c0, 3.4, 0.5 * m, 0.0, false, k, cy, Vector3.ZERO, 0.02):
							# two layers of cold slow them; a third from anywhere else would freeze
							if i % 3 == 0 and e is Enemy and not e.dead:
								e.afflict("chill", 2.5))
		# ---- 唐门
		"xingyu":
			if C.get("s2", false) and pr < 0.38:
				mv = -f * 15.0           # springing back before the second handful
			if not C["f"] and pr >= 0.4:
				C["f"] = true
				var nd := 9 if L >= 5 else 7
				var col := Color(0.72, 0.5, 1.0)
				if not C.get("s2", false):
					st2 = {"k": k, "start": W.now, "until": W.now + 1.8}
				Sfx.play("thrust")
				for i in nd:
					var da := (float(i) / (nd - 1) - 0.5) * 1.1
					_proj(facing + da, 24.0, 0.42, 0.7, 0.62 * m, col, k, {"w": 0.3, "len": 1.2, "once": L < 10})
		"jili":
			if not C["f"] and pr >= 0.45:
				C["f"] = true
				var R6 := 3.9 if L >= 5 else 3.2
				var c := p + f * 3.4
				var col := Color(0.62, 0.62, 0.7)
				var tok := {"live": true}
				st2 = {"k": k, "start": W.now, "until": W.now + 4.2, "c": c, "R": R6, "tok": tok}
				Sfx.play("thrust")
				Fx.ring(W, c, R6, col, 0.4)
				Fx.disc(W, c, R6, Color(0.5, 0.42, 0.62), 4.2, 0.2)
				for i in 7:
					W.delay(0.15 + i * 0.6, func():
						if dead or not tok["live"]:
							return
						Fx.burst(W, c + Vector3(0, 0.2, 0), 8, col, 3.0, 0.35)
						for e in _ring_hit(c, R6, 0.4 * m, 0.0, false, k, col, Vector3.ZERO, 0.0):
							if e is Enemy and not e.dead:
								e.afflict("chill", 2.0)
						if i == 6 and L >= 10:
							Fx.ring(W, c, R6 + 0.8, Color.WHITE, 0.4)
							Sfx.play("boom")
							_ring_hit(c, R6 + 0.8, 1.6 * m, 9.0, true, k, col))
		# ---- 昆仑
		"hanfeng":
			if not C["f"] and pr >= 0.4:
				C["f"] = true
				var col := Color(0.7, 0.9, 1.0)
				Sfx.play("swing_heavy")
				for da in ([-0.5, 0.5] if L >= 10 else [0.0]):
					Fx.slash(W, p, facing + da, 4.6, 2.6, col, 0.28)
				Fx.burst(W, p + f * 2.2 + Vector3(0, 1.0, 0), 24, col, 7.0, 0.6)
				for r in _cone_hit(4.8, 0.2 if L < 10 else -0.1, 1.5 * m, 6.0, false, k, col, true, 0.06):
					if r[0] is Enemy and not r[0].dead and L >= 5:
						r[0].afflict("chill", 4.0)
		"binghe":
			if not C["f"] and pr >= 0.5:
				C["f"] = true
				var n3 := int(W.ice_path(p, f, L, pw).x)
				var radius := Arts.ice_radius(L)
				var col := Color(0.66, 0.88, 1.0)
				var o := p
				Sfx.play("boom")
				W.shake(0.6)
				Fx.ring(W, o, 2.6, col, 0.4)
				for i in range(1, n3 + 1):
					W.delay(i * 0.09, func():
						var x := o + f * (Arts.ICE_FIRST + (i - 1) * Arts.ICE_STEP)
						Fx.ring(W, x, radius, col, 0.35)
						Fx.beam(W, x - Vector3(0, 1.0, 0), 0.0, 0.2, 0.9, Color(0.85, 0.96, 1.0), 0.5, 1.2)
						Fx.burst(W, x + Vector3(0, 0.4, 0), 12, col, 6.0, 0.5, 2.5)
						Sfx.play("hit")
						for e in _ring_hit(x, radius, 0.9 * m, 2.0, i == n3, k, col, f, 0.02):
							if e is Enemy and not e.dead:
								e.afflict("freeze", 1.6)
						W.shake(0.2))
		"dupalm":
			if not C["f"] and pr >= 0.4:
				C["f"] = true
				var R5 := 3.4 if L >= 5 else 2.9
				var Aang := 1.5 if L >= 5 else 1.1
				var dps := A * (0.6 if L >= 5 else 0.45) * m
				Sfx.play("swing")
				Fx.slash(W, p, facing, R5, Aang * 2.0, Color(0.54, 1.0, 0.29), 0.25)
				Fx.burst(W, p + f * 1.6 + Vector3(0, 1.1, 0), 20, Color(0.54, 1.0, 0.29), 7.0, 0.6)
				for r in _cone_hit(R5, cos(Aang), 1.3 * m, 7.0, false, k, Color(0.54, 1.0, 0.29), true, 0.05):
					if r[0] is Enemy and not r[0].dead:
						var old: Dictionary = r[0].fx.get("poison", {})
						if old.is_empty():
							r[0].poison(dps, 5.0, L >= 10)
						else:
							# 叠毒: every palm deepens it
							r[0].poison(minf(dps * 3.0, float(old["dps"]) + dps * 0.6), 5.0, L >= 10)
							Fx.number(W, r[0].global_position + Vector3(0, 2.6, 0), "毒深", Color(0.6, 1.0, 0.35), 64)
		"duwu":
			if not C["f"] and pr >= 0.45:
				C["f"] = true
				Sfx.play("thrust")
				W.add_cloud(p + f * 3.2, 3.8 if L >= 5 else 3.0, 6.0 if L >= 10 else 4.0, A * (0.8 if L >= 10 else 0.4) * m)
				st2 = {"k": k, "start": W.now, "until": W.now + (6.0 if L >= 10 else 4.0), "at": p + f * 3.2}
		"liuyun":
			if not C["f"] and pr >= 0.66:
				C["f"] = true
				Sfx.play("swing")
				Sfx.play("bell")
				Fx.ring(W, p, 2.6, Color(0.75, 0.96, 1.0), 0.4)
				_start_orbs(L)
		"chunyang":
			if not C["f"] and pr >= 0.55:
				C["f"] = true
				_beam(L, 1.0 + (pw - 1.0) * 0.5, pw)
				if L >= 10:
					W.delay(0.3, func(): _beam(L, 0.8, pw))
		"fuhu":
			if pr < 0.5:
				mv = f * 2.2
			var hs2 := [0.16, 0.32, 0.48]
			if C["n"] < 3 and pr >= hs2[C["n"]]:
				C["n"] += 1
				_strike("Melee_Hook" if C["n"] % 2 else "Melee_Knee", 0.05, 1.5)
				var R6 := 2.9 if L >= 5 else 2.5
				Sfx.play("swing")
				Fx.slash(W, p, facing, R6, 0.9, Color(1.0, 0.75, 0.38), 0.12, 1.25)
				_cone_hit(R6, 0.45, (1.0 if L >= 5 else 0.85) * m, 4.0, false, k, Color(1.0, 0.75, 0.38))
			if not C["f"] and pr >= 0.76:
				C["f"] = true
				_strike("Melee_Uppercut", 0.08, 1.4)
				var R7 := 3.6 if L >= 5 else 3.1
				Sfx.play("boom")
				W.shake(0.6)
				Fx.ring(W, p + f * 1.5, 2.6, Color(1.0, 0.75, 0.38), 0.4)
				Fx.slash(W, p, facing, R7 + 0.6, 1.3, Color(1.0, 0.88, 0.63), 0.22, 1.2)
				_cone_hit(R7, 0.3, 2.2 * m, 18.0, true, k, Color(1.0, 0.75, 0.38), false, 0.09)
				if L >= 10:
					var o2 := p + f * 2.0
					W.delay(0.12, func():
						Fx.ring(W, o2, 5.0, GOLD, 0.5)
						Sfx.play("boom")
						Fx.number(W, o2 + Vector3(0, 2.8, 0), "虎啸", GOLD, 96)
						_ring_hit(o2, 5.0, 1.2 * m, 20.0, true, k, GOLD))
		"fanyin":
			if not C["f"] and pr >= 0.48:
				C["f"] = true
				var R8 := Arts.radius(k, L, pw)
				var stt := (3.0 if L >= 10 else 2.2 if L >= 5 else 1.6) * (1.0 + (pw - 1.0) * 0.6)
				Sfx.play("bell")
				Sfx.play("boom")
				W.shake(0.7)
				Fx.number(W, p + Vector3(0, 3, 0), "梵", GOLD, 120)
				for i in (4 if L >= 10 else 3):
					W.delay(i * 0.12, func(): Fx.ring(W, p, R8 * (0.55 + i * 0.2), Color.WHITE if i % 2 else Color(1.0, 0.85, 0.38), 0.5))
				for e in _ring_hit(p, R8, 1.0 * m, 7.0, false, k, Color(1.0, 0.85, 0.38)):
					if e is Enemy and not e.dead:
						e.daze(stt)
		"qingying":
			var tg: Array = C["tg"]
			var i2 := int(floor((t - 0.05) / 0.17))
			if t >= 0.05 and C["n"] <= i2 and C["n"] < maxi(1, tg.size()):
				var e2 = tg[C["n"]] if C["n"] < tg.size() else null
				C["n"] += 1
				Sfx.play("swing")
				_strike("Spear_Lunge", 0.06, 2.2)
				Fx.burst(W, p + Vector3(0, 1, 0), 8, Color(0.6, 1.0, 0.82), 4.0, 0.4)
				if is_instance_valid(e2) and not e2.dead and W._clear_sight(e2):
					var dv3: Vector3 = e2.global_position - p
					dv3.y = 0.0
					var u := dv3.normalized()
					move_and_collide(u * maxf(0.0, dv3.length() - e2.hit_radius - 0.75))
					if World._d2(global_position, e2.global_position) > e2.hit_radius + 1.2:
						return mv
					facing = atan2(u.x, u.z)
					Fx.slash(W, global_position, facing, 2.4, 1.2, Color(0.6, 1.0, 0.82), 0.16)
					W.hit(e2, A * (1.9 if L >= 10 else 1.5) * m, 6.0, u, C["n"] == tg.size(), {"col": Color(0.6, 1.0, 0.82), "hs": 0.05, "sk": k})
				elif tg.is_empty():
					move_and_collide(f * 4.0)
					Fx.slash(W, global_position, facing, 2.4, 1.2, Color(0.6, 1.0, 0.82), 0.16)
		"hanyue":
			if not C["f"] and pr >= 0.5:
				C["f"] = true
				_frost(p, 5.5 if L >= 5 else 4.5, 2.5 if L >= 10 else 2.0 if L >= 5 else 1.5, 1.0)
				if L >= 10:
					W.delay(0.3, func(): _frost(p, 7.5, 1.5, 0.7))
		"xiegou":
			if not C["f"] and pr >= 0.28:
				C["f"] = true
				Sfx.play("thrust")
				var Aw := 0.8 if L >= 5 else 0.55
				var tg2: Array = W.foes().filter(func(e):
					var dv4: Vector3 = e.global_position - p
					dv4.y = 0.0
					if dv4.length() > 7.5 + e.hit_radius or not W._clear_sight(e):
						return false
					return absf(angle_difference(facing, atan2(dv4.x, dv4.z))) < Aw or dv4.length() < 1.2)
				W.prioritize(tg2)
				tg2 = tg2.slice(0, 5 if L >= 5 else 3)
				C["tg"] = tg2
				if tg2.is_empty():
					Fx.beam(W, p, facing, W.clear_distance(p, f, 7.0), 0.1, Color(1.0, 0.23, 0.35), 0.4, 1.2)
				for e in tg2:
					var dv5: Vector3 = e.global_position - p
					Fx.beam(W, p, atan2(dv5.x, dv5.z), dv5.length(), 0.1, Color(1.0, 0.23, 0.35), 0.4, 1.2)
					e.hook = {"from": e.global_position}
			if C.has("fly") and pr > 0.42 and pr < 0.62:
				# down the chain to the foe instead of hauling them in
				var ft = C["fly"]
				if is_instance_valid(ft) and not ft.dead and W._clear_sight(ft):
					var to: Vector3 = ft.global_position - (C["fly0"] as Vector3)
					to.y = 0.0
					var stop: Vector3 = ft.global_position - to.normalized() * (1.2 + ft.hit_radius)
					var next := (C["fly0"] as Vector3).lerp(Vector3(stop.x, global_position.y, stop.z), (pr - 0.42) / 0.2)
					move_and_collide(next - global_position)
					facing = atan2(to.x, to.z)
			elif C["f"] and pr > 0.42 and pr < 0.62:
				var kk := (pr - 0.42) / 0.2
				for e in C["tg"]:
					if not is_instance_valid(e) or e.dead or e.hook.is_empty() or e.major or not W._clear_sight(e):
						continue
					var tp: Vector3 = p + f * (1.3 + e.hit_radius)
					e.move_and_collide((e.hook["from"] as Vector3).lerp(tp, kk) - e.global_position)
			if not C.has("f2") and pr >= 0.62:
				C["f2"] = true
				if C["tg"].size():
					Sfx.play("hit_heavy")
					W.shake(0.4)
				for e in C["tg"]:
					if not is_instance_valid(e) or e.dead:
						continue
					e.hook = {}
					if not W._clear_sight(e):
						continue
					W.hit(e, A * 1.2 * m, 2.0, f, false, {"col": Color(1.0, 0.23, 0.35), "hs": 0.05, "sk": k})
					if e.dead:
						continue
					e.daze(1.0)
					if L >= 10:
						e.poison(A * 0.5, 4.0)
		"juanchao":
			spin = t * 17.0
			if w.length() > 0.2:
				mv = w.normalized() * 4.0
			C["tk"] -= dt
			if C["tk"] <= 0.0:
				C["tk"] = 0.36
				var R9 := 4.0 if L >= 5 else 3.6
				Sfx.play("swing_heavy")
				Fx.ring(W, p, R9, Color(0.42, 0.78, 1.0), 0.4)
				Fx.slash(W, p, facing + spin, R9, TAU * 0.9, Color(0.6, 0.86, 1.0), 0.24)
				W.shake(0.3)
				_ring_hit(p, R9, 1.15 * m, 11.0, true, k, Color(0.42, 0.78, 1.0), Vector3.ZERO, 0.04)
			if t >= float(C["d"]) and L >= 10:
				Sfx.play("boom")
				for i3 in 8:
					_proj(i3 / 8.0 * TAU, 16.0, 0.6, 1.6, 1.3 * m, Color(0.6, 0.86, 1.0), k, {"len": 1.8})
		"qianxing":
			if w.length() > 0.2:
				facing = rotate_toward(facing, atan2(w.x, w.z), dt * 5.0)
			_loop_clip("Spear_Thrust_A" if int(t / 0.14) % 2 == 0 else "Spear_Thrust_B", 0.14, C)
			var due := int(floor((t - 0.12) / 0.07)) + 1
			while C["n"] < C["nn"] and C["n"] < due and t >= 0.12:
				C["n"] += 1
				var last2: bool = C["n"] == C["nn"]
				var a2 := facing + (0.0 if last2 else randf_range(-0.18, 0.18))
				var R10 := 5.2 if last2 else 4.4
				if C["n"] % 2 == 1 or last2:
					Sfx.play("thrust")
				Fx.beam(W, p + Vector3(sin(a2), 0, cos(a2)) * 0.5, a2, R10 - 0.5, 0.3 if last2 else 0.12, Color(1.0, 0.75, 0.54) if last2 else Color(1.0, 0.54, 0.35), 0.12)
				var keep := facing
				facing = a2
				_cone_hit(R10, 0.75 if last2 else 0.82, (2.2 if L >= 10 else 1.6 if last2 else 0.42) * m if last2 else 0.42 * m, 14.0 if last2 else 1.5, last2, k, Color(1.0, 0.54, 0.35), false, 0.06 if last2 else 0.0)
				facing = keep
				if last2:
					W.shake(0.5)
	if t >= float(C["d"]):
		cast = {}
		spin = 0.0
		model.position.y = 0.0
		cur_anim = ""
		if buf_a > 0.0:
			buf_a = 0.0
			_start_atk(0)
	return mv

func _beam(L: int, mul: float, power := 1.0) -> void:
	var W = Game.world
	var f := fwd()
	var size := Arts.beam_size(L, power)
	var wd := size.x
	var o := global_position
	var length: float = W.clear_distance(o, f, size.y)
	if length < 0.01:
		return
	Fx.beam(W, o, facing, length, wd, Color(1.0, 0.94, 0.69), 0.45, 1.15)
	Fx.beam(W, o, facing, length, wd * 0.35, Color.WHITE, 0.45, 1.17)
	Sfx.play("thrust")
	Sfx.play("boom")
	W.shake(0.6)
	for e in W.targets():
		var dv: Vector3 = e.global_position - o
		dv.y = 0.0
		var along := dv.dot(f)
		var side := absf(dv.x * f.z - dv.z * f.x)
		if along < -0.5 or along > length + e.hit_radius or side > wd * 0.5 + e.hit_radius or not W._clear_sight(e):
			continue
		W.hit(e, Game.attack() * 3.0 * mul * Game.sk_mul("chunyang"), 14.0, f, true, {"col": Color(1.0, 0.94, 0.69), "hs": 0.08, "sk": "chunyang"})

## 穿云箭: one arrow straight through everything on its line. `m` is the art's multiple.
func _cloud_arrow(L: int, pw: float, m: float) -> void:
	var W = Game.world
	var f := fwd()
	var o := global_position
	var col := Color(0.75, 0.94, 1.0)
	var reach: float = W.clear_distance(o, f, Arts.arrow_reach(pw))
	if reach < 1.2:
		return
	Fx.beam(W, o + f * 0.8, facing, reach - 0.8, 0.5, col, 0.28, 1.15)
	Fx.beam(W, o + f * 0.8, facing, reach - 0.8, 0.13, Color.WHITE, 0.4, 1.17)
	Fx.arrow_fly(W, o + f + Vector3(0, 1.15, 0), f, reach - 1.0, 80.0, col, 2.2)
	Sfx.play("bow", 0.7)
	Sfx.play("thrust")
	W.shake(0.5)
	if pw >= 1.95:
		W.slowmo(0.22, 0.3)          # a full draw: the world holds its breath as the string goes
	if life:
		life.nudge(Vector3(-0.2, 0, 0))
	var sure := L >= 10 and pw >= 1.95       # 第十重: a full draw always strikes true
	for e in W.targets():
		var dv: Vector3 = e.global_position - o
		dv.y = 0.0
		var along := dv.dot(f)
		var side := absf(dv.x * f.z - dv.z * f.x)
		if along < -0.5 or along > reach + e.hit_radius or side > Arts.ARROW_W * 0.5 + e.hit_radius or not W._clear_sight(e):
			continue
		var how := {"col": col, "hs": 0.08, "sk": "chuanyun"}
		if sure:
			how["crit"] = true
		W.hit(e, Game.attack() * 2.4 * m, 14.0, f, true, how)
	if L >= 5:
		# 第五重: the streak hangs in the air and cuts once more
		W.delay(0.4, func():
			if not is_inside_tree():
				return
			Fx.beam(W, o + f * 0.8, atan2(f.x, f.z), reach - 0.8, 0.3, col, 0.25, 1.15)
			_lane_hit(o, f, reach, Arts.ARROW_W * 0.5, 2.4 * m * 0.4, 2.0, false, "chuanyun", col))

func _frost(c: Vector3, R: float, sec: float, mul: float) -> void:
	var W = Game.world
	var col := Color(0.81, 0.93, 1.0)
	Sfx.play("bell")
	W.shake(0.5)
	Fx.disc(W, c, R, Color(0.68, 0.89, 1.0), 1.2, 0.35)
	Fx.ring(W, c, R, col, 0.5)
	Fx.burst(W, c + Vector3(0, 0.3, 0), 36, col, 9.0, 0.8)
	for e in _ring_hit(c, R, 1.3 * mul * Game.sk_mul("hanyue"), 3.0, false, "hanyue", col):
		if e is Enemy and not e.dead:
			e.afflict("freeze", sec * (2.0 if e.mark > 0 else 1.0))

## Heal this hero by h; what will not fit becomes a skin of 真气 that soaks blows.
func _heal_in(h: float) -> void:
	var W = Game.world
	var st := Game.state
	var p := global_position
	var over: float = float(st["hp"]) + h - float(st["mhp"])
	st["hp"] = minf(float(st["mhp"]), float(st["hp"]) + h)
	if over > 0.0:
		ward = maxf(ward, over)
		ward_t = 8.0
		Fx.number(W, p + Vector3(0, 3.1, 0), "护体 %d" % int(over), Color(0.6, 0.95, 1.0), 64)
	Fx.number(W, p + Vector3(0, 2.6, 0), "+%d" % int(h), Color(0.5, 1.0, 0.6))

## In co-op a healing or guarding art also reaches the allies around the caster.
func _aid(k: String, L: int, pw: float, col: Color) -> void:
	if not Coop.on:
		return
	var W = Game.world
	Fx.ring(W, global_position, Coop.AID_R, col, 0.7)
	Coop.I.aid(k, L, pw, global_position, col)

## Another player's healing or guarding art reached this hero: it works on us as on them.
func aided(k: String, L: int, pw: float, by: String) -> void:
	var W = Game.world
	var st := Game.state
	if dead or W == null:
		return
	var p := global_position
	var mhp := float(st["mhp"])
	var col := Color(0.54, 1.0, 0.78)
	match k:
		"chun":
			var pct := 0.4 if L >= 10 else 0.3 if L >= 5 else 0.25
			_heal_in(round(mhp * pct * (1.0 + (pw - 1.0) * 0.7)))
		"yunxia":
			# the ring's healing, for an ally who was standing by when it was laid
			var r3 := {"t": 4.0, "per": mhp * 0.06, "half": false}
			if regen.is_empty() or float(regen["t"]) * float(regen["per"]) < 4.0 * float(r3["per"]):
				regen = r3
				reg_t = 0.0
			col = Color(1.0, 0.72, 0.85)
		"gui":
			var pct2 := 0.5 if L >= 10 else 0.4 if L >= 5 else 0.3
			var r2 := {"t": 3.0, "per": mhp * pct2 / 3.0, "half": L >= 10}
			if regen.is_empty() or float(regen["t"]) * float(regen["per"]) < 3.0 * float(r2["per"]):
				regen = r2
				reg_t = 0.0
			col = Color(0.54, 1.0, 0.69)
		"lian":
			var b := {"t": 12.0 if L >= 10 else 10.0 if L >= 5 else 8.0, "atk": 0.4 if L >= 10 else 0.3 if L >= 5 else 0.2, "def": 0.3 if L >= 10 else 0.25 if L >= 5 else 0.2, "heal": L >= 10, "tk": 0.0}
			if buf.is_empty() or float(buf["atk"]) <= float(b["atk"]):
				buf = b
				Game.hero_buff = float(b["atk"])
			col = Color(1.0, 0.85, 0.38)
		"bell":
			# the bell itself stays on its caster; allies get a skin of 真气 for as long
			var w: float = round(mhp * (0.3 if L >= 5 else 0.2))
			ward = maxf(ward, w)
			ward_t = maxf(ward_t, 6.0 if L >= 5 else 4.0)
			Fx.number(W, p + Vector3(0, 3.1, 0), "护体 %d" % int(w), Color(0.6, 0.95, 1.0), 64)
			col = Color(1.0, 0.82, 0.38)
		_:
			return
	Sfx.play("bell")
	Fx.ring(W, p, 2.4, col, 0.5)
	Fx.burst(W, p + Vector3(0, 1.0, 0), 24, col, 4.0, 0.8)
	var nm: String = Lang.t(str(Game.skills.get(k, {}).get("n", k)))
	Game.say(Lang.t("%s 的%s护住了你") % [by, nm])

func _bell_show() -> void:
	if bell_mesh == null:
		bell_mesh = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.25
		sm.height = 2.6
		sm.is_hemisphere = false
		sm.radial_segments = 20
		sm.rings = 10
		bell_mesh.mesh = sm
		bell_mesh.material_override = Fx.glow(Color(1.0, 0.78, 0.31), 0.26)
		bell_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bell_mesh.position.y = 1.1
		add_child(bell_mesh)
	bell_mesh.visible = true

# ---- 流云剑阵: blades of sword-qi circling the hero
func _start_orbs(L: int) -> void:
	_end_orbs(true)
	var n := 8 if L >= 5 else 6
	var nodes := []
	for i in n:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.09, 0.05, 1.0)
		mi.mesh = bm
		mi.material_override = Fx.glow(Color(0.8, 0.97, 1.0), 0.95)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Game.world.add_child(mi)
		nodes.append(mi)
	orb = {"t": 7.0 if L >= 10 else 5.0, "L": L, "a": 0.0, "n": nodes, "hit": {}}

func _end_orbs(quiet: bool) -> void:
	if orb.is_empty():
		return
	var O := orb
	orb = {}
	var nodes: Array = O["n"]
	for i in nodes.size():
		var g: MeshInstance3D = nodes[i]
		if not is_instance_valid(g):
			continue
		if not quiet and int(O["L"]) >= 10:
			var a := float(O["a"]) + float(i) / nodes.size() * TAU
			_proj(a, 22.0, 0.55, 0.9, 1.3 * Game.sk_mul("liuyun"), Color(0.75, 0.96, 1.0), "liuyun", {"pos": g.global_position, "w": 0.5, "len": 1.2})
		g.queue_free()

func _orbs_tick(dt: float) -> void:
	if orb.is_empty():
		return
	var W = Game.world
	var O := orb
	if O["n"].any(func(g): return not is_instance_valid(g)):
		orb = {}              # left behind with the map they were called on
		return
	O["t"] -= dt
	O["a"] += dt * (4.2 if int(O["L"]) >= 7 else 3.4)
	var R := 1.9
	var nodes: Array = O["n"]
	for i in nodes.size():
		var a := float(O["a"]) + float(i) / nodes.size() * TAU
		var g: MeshInstance3D = nodes[i]
		g.global_position = global_position + Vector3(cos(a) * R, 1.05 + sin(float(O["a"]) * 2.0 + i) * 0.12, sin(a) * R)
		g.rotation.y = -a
	for e in W.foes():
		var dv: Vector3 = e.global_position - global_position
		dv.y = 0.0
		var d := dv.length()
		if d < R - 0.9 - e.hit_radius or d > R + 0.7 + e.hit_radius:
			continue
		var id: int = e.get_instance_id()
		if W.now < float(O["hit"].get(id, 0.0)) or not W._clear_sight(e):
			continue
		O["hit"][id] = W.now + 0.35
		W.hit(e, Game.attack() * (0.6 if int(O["L"]) >= 5 else 0.5) * Game.sk_mul("liuyun"), 3.0, dv.normalized(), false, {"col": Color(0.75, 0.96, 1.0), "hs": 0.0, "sk": "liuyun"})
	if float(O["t"]) <= 0.0 or dead:
		_end_orbs(dead)

# ---------------------------------------------------------------- frame
func _unhandled_input(e: InputEvent) -> void:
	if not controls_on or e.is_echo():
		return
	if Controls.mouse_mode() and e is InputEventMouseButton and e.pressed:
		# Right button: the chosen art. Wheel: choose among the arts on the bar.
		var n: int = Game.state["sk"].size()
		if e.button_index == MOUSE_BUTTON_RIGHT:
			if n > 0:
				want_skill = clampi(Game.sel_skill, 0, n - 1)
			return
		if n > 0 and (e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			Game.sel_skill = posmod(clampi(Game.sel_skill, 0, n - 1) + (1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), n)
			Sfx.play("ui")
			return
	if e.is_action_pressed("attack"):
		want_attack = true
	elif e.is_action_pressed("dodge"):
		want_dodge = true
	elif e.is_action_pressed("salve"):
		use_salve()
	elif e.is_action_pressed("swap_weapon"):
		if Coop.pvp:
			Coop.I.pv.start_recall()        # one weapon in a match: the button goes home instead
		else:
			cycle_weapon()
	else:
		for i in 4:
			if e.is_action_pressed("skill_%d" % (i + 1)):
				want_skill = i

func _physics_process(rdt: float) -> void:
	var W = Game.world
	# Preserve one press of each action during hit stop. Menus, death and
	# transitions must never carry a strike into the next playable frame.
	if W == null or W.busy or W.transit or not controls_on or dead:
		cancel_charge()
		want_attack = false
		want_dodge = false
		want_skill = -1
	if W == null or W.frozen() or (hold > 0.0 and not Coop.on):
		return
	_trail.follow(false)
	var dt: float = rdt * W.time_scale()
	_mark_tick(rdt)
	var guarding := false
	var locomotion := false
	if dead or down > 0.0 or stagger > 0.0 or not exe.is_empty():
		footwork.influence = 0.0
	var st := Game.state
	stride_rate = 1.0
	if _hop and roll <= 0.0:
		_hop = false
		model.position.y = 0.0
	_alert_tick(dt, W)
	tick_actor(dt)
	rcd -= dt
	salve_cd -= dt
	buf_a -= dt
	buf_d -= dt
	if float(st["hp"]) >= float(st["mhp"]):
		mercy = true
	for k in cds:
		cds[k] = float(cds[k]) - dt
	st["qi"] = minf(float(st["mqi"]), float(st["qi"]) + 6.0 * dt)
	if shield > 0.0:
		shield -= dt
		if bell_mesh:
			bell_mesh.rotation.y += dt * 0.8
			bell_mesh.visible = shield > 1.0 or int(W.now * 12.0) % 2 == 0
			if shield <= 0.0:
				bell_mesh.visible = false
	var mv := Vector3.ZERO
	if dead:
		kvel *= exp(-dt * 8.0)
		velocity = kvel
		move_and_slide()
		return
	slow_t = maxf(0.0, slow_t - dt)
	if not exe.is_empty():
		want_attack = false
		want_dodge = false
		want_skill = -1
		Brawl.exec_tick(self, dt)
		return
	var w := _wish()
	if not buf.is_empty():
		buf["t"] -= dt
		buf["tk"] -= dt
		if buf["tk"] <= 0.0:
			buf["tk"] = 0.5
			Fx.ring(W, global_position, 1.5, Color(1.0, 0.85, 0.38), 0.5)
			if buf["heal"]:
				st["hp"] = minf(float(st["mhp"]), float(st["hp"]) + float(st["mhp"]) * 0.025)
		if buf["t"] <= 0.0:
			buf = {}
			Game.hero_buff = 0.0
	if not regen.is_empty():
		st["hp"] = minf(float(st["mhp"]), float(st["hp"]) + minf(float(regen["t"]), dt) * float(regen["per"]))
		regen["t"] -= dt
		reg_t -= dt
		if reg_t <= 0.0:
			reg_t = 0.6
			Fx.number(W, global_position + Vector3(0, 2.2, 0), "+%d" % int(round(float(regen["per"]) * 0.6)), Color(0.5, 1.0, 0.6), 48)
		if regen["t"] <= 0.0:
			regen = {}
	if _flash_t > 0.0:
		_flash_t -= dt
		if _flash_t <= 0.0:
			for m in _meshes:
				if is_instance_valid(m):
					(m as MeshInstance3D).material_overlay = null
	ward_t -= dt
	if ward_t <= 0.0:
		ward = 0.0
	if not st2.is_empty() and W.now >= float(st2["until"]):
		st2 = {}
		Game.skills_changed.emit()
	if not multi.is_empty() and W.now >= float(multi["until"]):
		# the sweeps were not all used: the rest starts from the first of them
		cds["hanfeng"] = maxf(float(cds.get("hanfeng", 0.0)), float(multi["rest"]) - W.now)
		multi = {}
	if not charge.is_empty():
		var ci: int = charge.i
		if down > 0.0 or stagger > 0.0 or want_dodge or ci >= st.sk.size() or st.sk[ci] != charge.k:
			cancel_charge()
		else:
			want_attack = false
			want_skill = -1
			var ct: float = charge.t + dt
			if charge.t < Arts.CHARGE_T and ct >= Arts.CHARGE_T:
				Sfx.play("bell")
			charge.t = ct
			if not skill_held(ci) or ct >= Arts.CHARGE_T + 0.6:
				cancel_charge()
				if ct >= Arts.CHARGE_T:
					Fx.number(W, global_position + Vector3(0, 2.9, 0), "蓄满", GOLD, 80)
				_use_skill(ci, Arts.charge_power(ct))
	if down > 0.0 or stagger > 0.0:
		# Reeling or on the ground: no blows, no walking. A roll breaks out of it.
		if want_attack:
			buf_a = Brawl.Tactics.BUFFER
		want_attack = false
		want_skill = -1
		var can_roll := rcd <= 0.0 and (down <= 0.0 or down < DOWN_T - 0.4)
		if want_dodge and not can_roll:
			buf_d = Brawl.Tactics.BUFFER
		if (want_dodge or buf_d > 0.0) and can_roll:
			want_dodge = true
			down = 0.0
			stagger = 0.0
			model.position.y = 0.0
		else:
			want_dodge = false
			stagger = maxf(0.0, stagger - dt)
			if down > 0.0:
				down -= dt
				if _air < 0.34:
					_air += dt
					model.position.y = maxf(0.0, sin(_air / 0.34 * PI)) * 0.3
				if not _rising and down <= RISE_T:
					_rising = true
					model.position.y = 0.0
					if anim.has_animation("KipUp"):
						cur_anim = "KipUp"
						anim.play("KipUp", 0.08, (1.17 - 0.3) / RISE_T)
						anim.seek(0.3, true)
					else:
						anim.play("Death01", 0.05, -anim.current_animation_position / (RISE_T - 0.08))
			if down <= 0.0 and stagger <= 0.0:
				cur_anim = ""
			_orbs_tick(dt)
			model.rotation.y = facing
			kvel *= exp(-dt * 8.0)
			velocity = kvel * W.time_scale()
			velocity.y = 0.0 if is_on_floor() else -9.0
			move_and_slide()
			W.keep_inside(self)
			return
	if want_dodge or buf_d > 0.0:
		if want_dodge:
			buf_d = Brawl.Tactics.BUFFER
		want_dodge = false
		if committed():
			buf_d = maxf(buf_d, 0.05)       # not lost: it comes the moment the blow allows
		elif rcd <= 0.0 and dashing.is_empty():
			buf_d = 0.0
			atk = -1
			_interrupt_art()
			roll_dir = w.normalized() if w.length() > 0.2 else fwd()
			# Giving ground to a foe one is squared up to is a spring backwards, eyes still on them.
			var held: Enemy = W.focused()
			_hop = held != null and roll_dir.dot((held.global_position - global_position).normalized()) < -0.45
			if not _hop:
				facing = atan2(roll_dir.x, roll_dir.z)
			roll = 0.36
			invulnerable = maxf(invulnerable, 0.36)
			rcd = 0.55
			perf = false
			Sfx.play("dodge")
			Fx.dust(Game.world, global_position, 5, Color(0.62, 0.56, 0.48), 0.7)
			if _hop and anim.has_animation("Jump"):
				_play("Jump", 0.07)
			else:
				_hop = false
				_replay("Roll", 0.42)
	if want_skill >= 0:
		_use_skill(want_skill)
		want_skill = -1
	if want_attack and not cast.is_empty() and cast["k"] in Arts.TAPS:
		# tapping attack feeds the flurry
		want_attack = false
		if int(cast.get("tap", 0)) < 6:
			cast["tap"] = int(cast.get("tap", 0)) + 1
			if cast["k"] == "qianxing":
				cast["nn"] += 1
				cast["d"] += 0.07
			Fx.ring(W, global_position, 1.2, GOLD, 0.15)
	if buf_a > 0.0 and not want_attack and not busy():
		buf_a = 0.0
		want_attack = atk < 0
	if want_attack:
		want_attack = false
		if W.talk_target and not W.focused() and W.near == 0 and atk < 0 and not busy():
			W.dialogue.emit("@talk")
		else:
			_press_atk()
	elif controls_on and Input.is_action_pressed("attack") and not busy() and atk >= 0 and at > float(_combo()[atk]["h"]):
		aq = true
	if not dashing.is_empty():
		var D := dashing
		D["t"] -= dt
		mv = D["dir"] * 34.0
		for e in W.targets():
			if e in D["hit"]:
				continue
			if World._d2(e.global_position, global_position) < 1.7 + e.hit_radius and W._clear_sight(e):
				D["hit"].append(e)
				W.hit(e, Game.attack() * 1.3 * Game.sk_mul("dash"), 7.0, D["dir"], false, {"col": Color(0.62, 0.91, 1.0), "hs": 0.03, "sk": "dash"})
		if D["t"] <= 0.0:
			dashing = {}
			cur_anim = ""
			Fx.slash(W, global_position, facing, 1.9, 2.2, Color(0.62, 0.91, 1.0), 0.18)
			if int(D["L"]) >= 5:
				Fx.ring(W, global_position, 2.6, Color(0.62, 0.91, 1.0), 0.3)
				_ring_hit(global_position, 2.2, 0.9 * Game.sk_mul("dash"), 8.0, false, "dash", Color(0.62, 0.91, 1.0))
	elif roll > 0.0:
		roll -= dt
		var prr := 1.0 - roll / 0.36
		mv = roll_dir * 16.0 * (1.0 - prr * 0.65)
		if _hop:
			model.position.y = sin(clampf(prr, 0.0, 1.0) * PI) * 0.3
		if roll <= 0.0:
			cur_anim = ""
			if _hop:
				_hop = false
				model.position.y = 0.0
				Fx.dust(W, global_position, 4, Color(0.62, 0.56, 0.48), 0.5)
	elif sip > 0.0:
		sip -= dt
		if sip <= 0.0:
			cur_anim = ""
			_drink(true)
	elif not cast.is_empty():
		mv = _cast_tick(dt, w)
	elif atk >= 0:
		var cb := _combo()
		if atk >= cb.size():
			atk = 0
		var c: Dictionary = cb[atk]
		at += dt
		stride_rate = _stroke_pace(c)
		var contact := float(c["h"])
		var lead := at / contact
		_trail.follow(c.fx != "shot" and at >= contact - 0.115 and at < contact + 0.09 + (int(c.get("hits",1)) - 1) * 0.14)
		if at < contact and c.fx != "shot":
			# Accelerate into a thrust, then plant the front foot at contact.
			var weight := 0.44 if c.fx == "thrust" else 0.18
			mv = fwd() * 3.0 * (1.0 - weight * cos(TAU * lead))

		if c["fx"] == "spin":
			# The turn is thrown and then carried round, not wound like a clock.
			var turned := clampf(at / float(c["d"]), 0.0, 1.0)
			spin = lerpf(turned, 1.0 - (1.0 - turned) * (1.0 - turned), 0.55) * TAU
		var hits := int(c.get("hits", 1))
		while ahit < hits and at >= float(c["h"]) + ahit * 0.14:
			ahit += 1
			_strike_fx(c)
			_melee(c)
		if at >= float(c["d"]):
			last_i = atk
			last_t = W.now
			spin = 0.0
			if aq and atk < cb.size() - 1:
				_start_atk(atk + 1)
			else:
				atk = -1
				cur_anim = ""
	elif not charge.is_empty():
		# Keep the same side-on stance as Bow_Draw through the release.
		var drawing: bool = _bowp != null and charge.k == "chuanyun"
		_play("Sword_Idle" if drawing or not anim.has_animation("Sword_Block") else "Sword_Block", 0.12)
		if w.length() > 0.3:
			charge.steered = true
			facing = lerp_angle(facing, atan2(w.x, w.z), 1.0 - exp(-dt * 8.0))
		elif not charge.steered:
			var lock: Enemy = W.focused()
			if lock and W._clear_sight(lock):
				var bearing := lock.global_position - global_position
				facing = atan2(bearing.x, bearing.z)
			elif Controls.mouse_mode():
				facing = _cam_face()
		guide.track(W, global_position, facing, charge.k, Game.slv(charge.k), charge.t)
	elif w.length() > 0.05:
		var focus: Enemy = W.focused()
		var auto := led != Vector3.ZERO and w == led
		var aim := _cam_face() if Controls.mouse_mode() and not auto else atan2(w.x, w.z)
		if focus:
			var bearing := focus.global_position - global_position
			guarding = true
			aim = atan2(bearing.x, bearing.z) if bearing.length_squared() > 0.16 else facing
		facing = lerp_angle(facing, aim, 1.0 - exp(-dt * 18.0))
		var sprint := auto or Input.is_action_pressed("sprint") or touch_move.length() > 0.05
		var sp: float = w.length() * (SPEED if sprint else JOG_SPEED) * (0.5 if slow_t > 0.0 else 1.0) * (Coop.I.pv.speed_k() if Coop.pvp else 1.0) * Game.world.travel_k()
		# Weight in the legs: a run builds and dies over a tenth of a second
		# instead of switching on. Blows, dodges and arts stay instant.
		_run = _run.move_toward(w.normalized() * sp, RUN_ACCEL * dt)
		mv = _run
		if guarding:
			_play("Sword_Idle", 0.15)
		else:
			locomotion = true

	else:
		var foe: Enemy = W.focused()
		if foe:
			var to := foe.global_position - global_position
			facing = lerp_angle(facing, atan2(to.x, to.z), 1.0 - exp(-dt * 18.0))
		elif Controls.mouse_mode() and controls_on:
			facing = lerp_angle(facing, _cam_face(), 1.0 - exp(-dt * 18.0))
		_run = _run.move_toward(Vector3.ZERO, RUN_BRAKE * dt)
		mv = _run
		_play(_rest(), 0.2 if _alert > 0.0 or cur_anim != "Sword_Idle" else 0.55)
	if not (atk < 0 and cast.is_empty() and roll <= 0.0 and dashing.is_empty() and charge.is_empty()):
		_run = Vector3.ZERO            # whatever the body does next starts from its own motion
	if _bowp:
		_bowp.hold = clampf(Arts.charge_power(charge.t) - 0.75, 0.0, 1.0) if not charge.is_empty() and charge.k == "chuanyun" else -1.0
	_orbs_tick(dt)
	# 残影: martial arts and the dodge leave fading copies of the body behind.
	if not cast.is_empty() or not dashing.is_empty() or roll > 0.0:
		_ghost_t -= dt
		if _ghost_t <= 0.0 and Q.level > 0:
			var fast := not dashing.is_empty() or roll > 0.0
			_ghost_t = 0.09 if roll > 0.0 else 0.045 if fast else 0.09
			if _meshes.is_empty():
				for m in model.find_children("*", "MeshInstance3D", true, false):
					_meshes.append(m)
			var gk: String = cast.get("k", "dash")
			var gc: Color = Game.col(int(SkillFx.LOOK[gk][0])) if SkillFx.LOOK.has(gk) else Color(0.62, 0.9, 1.0)
			if roll > 0.0:
				# A dodge leaves a faint trace where it began, never a white figure over the body:
				# the camera is usually behind, with every copy between it and the hero.
				if roll > 0.15:
					Fx.afterimage(W, _meshes, Color(0.6, 0.8, 1.0), 0.2, 0.11, 0.08)
			else:
				Fx.afterimage(W, _meshes, gc, 0.3 if fast else 0.42, 0.42 if velocity.length() > 1.5 or spin != 0.0 else 0.2)
	else:
		_ghost_t = 0.0
	kvel *= exp(-dt * 8.0)
	var before := global_position
	velocity = (mv + kvel) * W.time_scale()
	velocity.y = 0.0 if is_on_floor() else -9.0
	move_and_slide()
	W.keep_inside(self)
	# Drive the pose from actual travel, including partial slides. Divide by
	# simulation time so world slow motion is applied only once to the clip.
	var moved := global_position - before
	var distance := Vector2(moved.x,moved.z).length()
	var speed := distance / maxf(dt, 0.0001)
	if locomotion:
		if speed < 0.35:
			_play(_rest(), 0.12)
		else:
			var fast := speed > 5.6
			var clip := "Sprint" if fast else "Jog_Fwd" if speed > 1.7 else "Walk"
			if fast and cur_anim != "Sprint":
				Fx.dust(W, global_position, 4, Color(0.62, 0.56, 0.48), 0.6)
			_play(clip, 0.13)
			stride_rate = clampf(speed / (5.9 if fast else 3.6 if speed > 1.7 else 1.1), 0.65, 1.5)
	_life_tick(dt, moved / maxf(dt, 0.0001) if locomotion or guarding else mv)
	model.rotation = Vector3(_tilt.x, facing + spin, _tilt.z)
	_drape_tick(dt, moved)
	if guarding:
		var delta_local := (global_position - before).rotated(Vector3.UP, -facing)
		if footwork.travel(delta_local, dt):
			Sfx.step(speed > 5.6)
	elif atk >= 0 or busy():
		footwork.influence = 0.0
	else:
		footwork.settle(dt)
		_step_d = _step_d + distance if speed > 0.35 else 0.0
		var stride := 2.3 if speed > 5.6 else 1.7 if speed > 2.6 else 1.2
		if _step_d >= stride:
			_step_d -= stride
			Sfx.step(speed > 5.6)
			if speed > 5.6 and Q.level > 0:
				Fx.dust(W, global_position - fwd() * 0.3, 2, Color(0.62, 0.56, 0.48), 0.35)

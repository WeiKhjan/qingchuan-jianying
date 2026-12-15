class_name Enemy
extends Actor
## One foe: closes in, shows where it will strike, strikes, recovers.
## Numbers (health, speed, attacks) come from data/enemies.json.

const WARN := Color(1.0, 0.32, 0.18)
static var _white: ImageTexture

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
var kvel := Vector3.ZERO    # knockback
var dash := {}
var psn := {}               # poison: dps, t, tk, bd
var sum_cd := 0.0
var tele: Array[Node3D] = []
var blast_pts: Array = []
var dt_dead := 0.0
var hook := {}              # being dragged by 蝎尾钩
var bar_bg: Sprite3D
var bar_fg: Sprite3D
var cur_anim := ""
var _meshes: Array = []
var page_rate := -1.0    # chance to drop a manual page; below 0 = the usual chance
var _flash_t := 0.0
var _lean: Tween
var react: HitReact
var down := 0.0             # seconds left of a knockdown (falling, lying, getting up)
var _rising := false
var _air := 0.0             # seconds since being launched off the feet
var rage := false           # a boss past half its health: faster, with shorter rests
var _rage_mat: Material
const DOWN_T := 1.35
const RISE_T := 0.5
static var _flash_mat: StandardMaterial3D

static func make(k: String, opts := {}) -> Enemy:
	var e := Enemy.new()
	e.kind = k
	e.d = Game.enemies[k].duplicate(true)
	var look: Dictionary = Game.enemy_looks.get(k, {})
	e.sc = float(look.get("scale", e.d.get("scale", 1.0)))
	if opts.get("elite", false):
		e.elite = true
		e.d["n"] = "精英·" + str(e.d["n"])
		e.d["hp"] = int(round(float(e.d["hp"]) * 3.0))
		e.d["xp"] = int(e.d["xp"]) * 3
		e.sc *= 1.22
		e.d["armor"] = 1
		e.d["poise"] = float(e.d.get("poise", 30)) + 35.0
		for at in e.d["atks"]:
			if at.has("d"):
				at["d"] = int(round(float(at["d"]) * 1.3))
	e.spar = opts.get("spar", false)
	# Difficulty, and the extra strength of training-cave enemies, on top of the base numbers.
	var df: Array = Game.DIFF[Game.diff()] if not e.spar else Game.DIFF[0]
	var hp_mul := float(df[0]) * float(opts.get("hp_mul", 1.0))
	var dmg_mul := float(df[1]) * float(opts.get("dmg_mul", 1.0))
	e.d["hp"] = int(round(float(e.d["hp"]) * hp_mul))
	e.d["xp"] = int(round(float(e.d["xp"]) * float(opts.get("xp_mul", 1.0))))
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
	if scorp:
		body = Looks.scorpion(1.0)
	else:
		body = Looks.body(Game.enemy_looks.get(kind, {}))
		anim = body.find_child("AnimationPlayer", true, false)
		react = body.find_child("HitReact", true, false)
	body.scale = Vector3.ONE * sc
	add_child(body)
	if not d.has("boss"):
		_bar()
	_play("Sword_Idle")

func _bar() -> void:
	if _white == null:
		var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(img)
	var y := (0.9 if scorp else 2.05 * sc) + 0.25
	bar_bg = _bar_sprite(Color(0.1, 0.06, 0.09, 0.85), y, 0)
	bar_fg = _bar_sprite(Color(0.5, 0.82, 1.0) if spar else Color(1.0, 0.75, 0.25) if elite else Color(0.88, 0.29, 0.23), y, 1)
	bar_bg.visible = elite
	bar_fg.visible = elite

func _bar_sprite(col: Color, y: float, prio: int) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = _white
	s.centered = false
	s.offset = Vector2(-4, -0.5)
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, 8, 1)
	s.pixel_size = 0.15
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.modulate = col
	s.render_priority = prio
	s.position.y = y
	add_child(s)
	return s

func _play(nm: String, blend := 0.15, speed := 1.0) -> void:
	if anim == null or nm == cur_anim or not anim.has_animation(nm):
		return
	cur_anim = nm
	anim.play(nm, blend, speed)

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
	# While the world holds its breath on a hit, the struck body shudders in place.
	var W = Game.world
	if W == null or body == null or d.has("float") or scorp:
		return
	if W._stop_t > 0.0 and _flash_t > 0.0 and not dead:
		body.position.x = randf_range(-0.035, 0.035)
		body.position.z = randf_range(-0.035, 0.035)
	elif body.position.x != 0.0 or body.position.z != 0.0:
		body.position.x = 0.0
		body.position.z = 0.0

func fwd() -> Vector3:
	return Vector3(sin(rotation.y), 0, cos(rotation.y))

func clear_tele() -> void:
	for n in tele:
		if is_instance_valid(n):
			n.queue_free()
	tele.clear()

## Damage from the hero. Returns what was dealt (after rounding).
func hit(dmg: float, kb: float, dir: Vector3, heavy: bool, pb := 1.0) -> int:
	if dead:
		return 0
	var n := maxi(1, int(round(dmg)))
	hp -= n
	if d.has("armor"):
		poise += n * (1.6 if heavy else 1.0) * pb
		if poise >= float(d.get("poise", 30)):
			poise = 0.0
			stun = 1.1
			_interrupt()
			Fx.number(Game.world, global_position + Vector3(0, 2.6 * sc, 0), "破防", Color(1, 0.9, 0.5))
			kb *= 1.4
			Sfx.play("parry")
		else:
			kb *= 0.12
			Sfx.play("clang")
	else:
		stun = 0.55 if heavy else 0.32
		if st == "wind":
			_interrupt()
			cd = maxf(cd, 0.35)
		dash = {}
	kvel += dir * kb
	_flinch(dir, heavy)
	if react:
		react.kick(dir, (0.55 if heavy else 0.32) * (0.35 if d.has("armor") else 1.0))
	if bar_fg:
		bar_bg.visible = true
		bar_fg.visible = true
	if d.has("boss") and not spar and not rage and hp > 0 and hp <= max_hp * 0.5:
		_enrage()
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
	elif stun > 0.0 and not scorp and down <= 0.0:
		_replay("Hit_Head" if heavy or randf() < 0.35 else "Hit_Chest", 0.04, 1.3)
	return n

## Half beaten, a boss throws the hero back and fights harder to the end.
func _enrage() -> void:
	rage = true
	var W = Game.world
	_interrupt()
	stun = 0.0
	down = 0.0
	cd = 0.9
	Fx.ring(W, global_position, 6.5, Color(1.0, 0.25, 0.15), 0.6)
	Fx.burst(W, global_position + Vector3(0, 1.2 * sc, 0), 36, Color(1.0, 0.35, 0.2), 8.0, 0.7)
	Fx.number(W, global_position + Vector3(0, 2.8 * sc, 0), "狂怒", Color(1.0, 0.4, 0.3), 96)
	W.shake(0.8)
	W.slowmo(0.5, 0.35)
	Sfx.play("boom")
	Sfx.play("warn")
	var hero: Actor = W.hero
	var to := hero.global_position - global_position
	to.y = 0.0
	if to.length() < 5.0 and hero.has_method("shove"):
		hero.shove(to.normalized() * 11.0)
	# A red heat on the body for the rest of the fight.
	_rage_mat = Fx.glow(Color(1.0, 0.22, 0.12), 0.16, true)
	if _meshes.is_empty() and body:
		_meshes = body.find_children("*", "MeshInstance3D", true, false)
	for m in _meshes:
		if is_instance_valid(m):
			(m as MeshInstance3D).material_overlay = _rage_mat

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

func _interrupt() -> void:
	st = "chase"
	a = {}
	dash = {}
	clear_tele()

## Stops whatever it was doing and stands dazed for a while.
func daze(sec: float) -> void:
	stun = maxf(stun, sec * (0.4 if d.has("boss") else 1.0))
	_interrupt()

func poison(dps: float, sec: float, burst_on_death := false) -> void:
	if dead:
		return
	if not psn.is_empty() and psn["dps"] > dps and psn["t"] > sec * 0.5:
		psn["t"] = maxf(psn["t"], sec)
		return
	psn = {"dps": dps, "t": sec, "tk": 0.5, "bd": burst_on_death or psn.get("bd", false)}

func die() -> void:
	dead = true
	dt_dead = 0.0
	a = {}
	dash = {}
	clear_tele()
	if bar_fg:
		bar_bg.visible = false
		bar_fg.visible = false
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
			"summon": good = W.alive() < 5 and hp < max_hp * 0.65 and sum_cd <= 0.0
		if good:
			ok.append(at)
	return ok.pick_random() if ok.size() else {}

func _physics_process(dt: float) -> void:
	var W = Game.world
	if W == null or W.frozen():
		return
	dt *= W.time_scale()
	if dt <= 0.0:
		return
	if _flash_t > 0.0:
		_flash_t -= dt
		if _flash_t <= 0.0:
			for m in _meshes:
				if is_instance_valid(m):
					(m as MeshInstance3D).material_overlay = _rage_mat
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
		born -= dt
		body.scale = Vector3.ONE * sc * (1.0 - maxf(0.0, born) / 0.35 * 0.7)
	if bar_fg and bar_fg.visible:
		bar_fg.region_rect = Rect2(0, 0, 8.0 * clampf(float(hp) / max_hp, 0.0, 1.0), 1)
	sum_cd -= dt
	if d.has("float"):
		body.position.y = 0.35 + sin(W.now * 2.0) * 0.12
	if scorp:
		body.position.y = absf(sin(W.now * 9.0 + position.x)) * 0.04
	var move := Vector3.ZERO
	var hero: Actor = W.hero
	var to := hero.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var want := atan2(to.x, to.z)
	if not hook.is_empty():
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
				anim.play("Death01", 0.05, -anim.current_animation_position / (RISE_T - 0.08))
			if down <= 0.0:
				stun = minf(stun, 0.0)
		if stun <= 0.0:
			down = 0.0
			cur_anim = ""
	elif hero.dead:
		_play("Sword_Idle")
	elif not dash.is_empty():
		dash["t"] -= dt
		move = dash["dir"] * float(dash["sp"])
		_play("Sprint", 0.05, 1.3)
		if not dash["hit"] and dist < 1.1 + hit_radius:
			dash["hit"] = true
			W.hurt_hero(float(dash["dmg"]), global_position)
		if dash["t"] <= 0.0:
			dash = {}
			st = "rec"
			t = float(a.get("rec", 0.6))
	elif st == "chase":
		cd -= dt
		rotation.y = rotate_toward(rotation.y, want, dt * (5.0 if d.has("boss") else 7.0))
		var at := _pick(dist) if cd <= 0.0 else {}
		if not at.is_empty():
			_wind(at, want, hero.global_position)
		else:
			var pref := 2.4 * sc if d.has("boss") else 1.7
			if dist > pref:
				var sp := float(d["sp"]) * (0.85 if W.near > 3 and not d.has("boss") else 1.0) * (1.18 if rage else 1.0)
				move = fwd() * sp
				_play("Jog_Fwd" if sp > 3.0 else "Walk", 0.2, sp / 4.0)
			else:
				_play("Sword_Idle", 0.2)
	elif st == "wind":
		t -= dt
		var pr := 1.0 - t / tw
		var ty: String = a["ty"]
		if pr < 0.55 and ty in ["arc", "charge", "wave"]:
			rotation.y = rotate_toward(rotation.y, want, dt * (2.4 if d.has("boss") else 2.0))
		for n in tele:
			if is_instance_valid(n):
				var fill: Node3D = n.get_node("Fill")
				fill.scale = Vector3(1, 1, pr) if ty in ["charge", "wave"] else Vector3(pr, 1, pr)
		if t <= 0.0:
			_exec()
	elif st == "rec":
		t -= dt
		if t <= 0.0:
			st = "chase"
			cd = (randf_range(0.15, 0.5) if rage else randf_range(0.3, 0.9)) if d.has("boss") else randf_range(0.7, 1.6)
			a = {}
			cur_anim = ""
	if not psn.is_empty():
		psn["t"] -= dt
		psn["tk"] -= dt
		if psn["tk"] <= 0.0:
			psn["tk"] = 0.5
			var pd := maxi(1, int(round(float(psn["dps"]) * 0.5)))
			hp -= pd
			Fx.number(W, global_position + Vector3(0, 1.7 * sc, 0), str(pd), Color(0.55, 1.0, 0.3), 56)
			if bar_fg:
				bar_bg.visible = true
				bar_fg.visible = true
			if hp <= 0:
				var bd: bool = psn.get("bd", false)
				var dps: float = psn["dps"]
				var at2 := global_position
				W.kill_enemy(self)
				if bd:
					W.add_cloud(at2, 2.4, 3.0, dps)
				return
		if psn["t"] <= 0.0:
			psn = {}
	kvel *= exp(-dt * 7.0)
	velocity = move + kvel
	velocity.y = 0.0 if is_on_floor() else -9.0
	move_and_slide()
	W.keep_inside(self)

func _wind(at: Dictionary, want: float, target: Vector3) -> void:
	var W = Game.world
	a = at
	st = "wind"
	t = float(at["w"]) * (0.82 if rage else 1.0)
	tw = t
	rotation.y = want
	var ty: String = at["ty"]
	var col := Game.col(int(at["col"])) if at.has("col") else WARN
	match ty:
		"arc":
			tele.append(Fx.warn_arc(self, float(at["r"]), float(at["a"]), col))
		"slam":
			tele.append(Fx.warn_circle(self, float(at["r"]), col))
		"charge":
			tele.append(Fx.warn_lane(self, float(at.get("len", 8)), float(at.get("wd", 1.2)), col))
		"wave":
			var n := int(at.get("n", 1))
			for i in n:
				var lane := Fx.warn_lane(self, float(at.get("len", 10)), float(at.get("wd", 1.2)) * 1.6, col)
				lane.rotation.y = (i - (n - 1) / 2.0) * 0.35
				tele.append(lane)
		"blast":
			blast_pts = [Vector3(target.x, 0, target.z)]
			for i in range(1, int(at.get("n", 1))):
				var an := randf_range(0, TAU)
				var rr := randf_range(2.5, 4.5)
				blast_pts.append(Vector3(target.x + cos(an) * rr, 0, target.z + sin(an) * rr))
			for p in blast_pts:
				var c := Fx.warn_circle(W, float(at["r"]), col)
				c.global_position = p
				tele.append(c)
	if d.has("boss"):
		Sfx.play("warn")
	cur_anim = ""
	if ty in ["blast", "summon"]:
		_play("Spell_Simple_Shoot", 0.1, 0.9 / maxf(0.2, tw))
	elif ty == "charge":
		_play("Sword_Idle", 0.1)
	elif anim and anim.has_animation("Sword_Attack"):
		# Time the clip so the blade comes down as the warning fills.
		var L := anim.get_animation("Sword_Attack").length
		_play("Sword_Attack", 0.1, L * 0.38 / maxf(0.2, tw))

func _exec() -> void:
	var W = Game.world
	clear_tele()
	var hero: Actor = W.hero
	var f := fwd()
	var to := hero.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	st = "rec"
	t = float(a.get("rec", 0.6))
	var dmg := float(a.get("d", 0))
	match a["ty"]:
		"arc":
			Fx.slash(W, global_position, rotation.y, float(a["r"]), deg_to_rad(float(a["a"])), Color(1.0, 0.6, 0.45), 0.2, 1.0 * sc)
			Sfx.play("swing")
			if dist < float(a["r"]) + 0.45 and (dist < 0.5 or to.normalized().dot(f) >= cos(deg_to_rad(float(a["a"])) * 0.5)):
				W.hurt_hero(dmg, global_position)
		"slam":
			Fx.ring(W, global_position, float(a["r"]), Color(1.0, 0.63, 0.38), 0.4)
			Fx.burst(W, global_position + Vector3(0, 0.3, 0), 20, Color(0.8, 0.66, 0.47), 7.0, 0.5)
			W.shake(0.6 if d.has("boss") else 0.35)
			Sfx.play("boom")
			if dist < float(a["r"]) + 0.4:
				W.hurt_hero(dmg, global_position)
		"charge":
			dash = {"t": 0.3, "dir": f, "sp": float(a.get("len", 8)) / 0.3, "dmg": dmg, "hit": false}
			st = "dash"
		"blast":
			var col := Game.col(int(a["col"])) if a.has("col") else Color(1.0, 0.42, 0.23)
			for p in blast_pts:
				Fx.ring(W, p, float(a["r"]), col, 0.4)
				Fx.burst(W, p + Vector3(0, 0.4, 0), 16, col, 7.0, 0.5)
				var hd: Vector3 = hero.global_position - p
				hd.y = 0.0
				if hd.length() < float(a["r"]) + 0.3:
					W.hurt_hero(dmg, p)
			W.shake(0.35)
			Sfx.play("boom")
			blast_pts = []
		"wave":
			var n := int(a.get("n", 1))
			for i in n:
				var an := rotation.y + (i - (n - 1) / 2.0) * 0.35
				W.add_proj({"pos": global_position + Vector3(sin(an), 1.0, cos(an)), "dir": Vector3(sin(an), 0, cos(an)), "sp": 12.0, "l": 1.3, "r": 1.1, "own": "e", "dmg": dmg, "col": Color(0.48, 0.9, 1.0) if d.has("ghost") or kind in ["shade", "jianpo"] else Color(1.0, 0.48, 0.35), "w": 1.6, "len": 1.5})
			Sfx.play("swing")
		"summon":
			sum_cd = 8.0
			for i in 2:
				var an2 := randf_range(0, TAU)
				var m: Enemy = W.spawn_enemy(str(a["k"]), global_position + Vector3(cos(an2) * 3.0, 0, sin(an2) * 3.0))
				if not W.fight.is_empty():
					W.fight["list"].append(m)
			Fx.ring(W, global_position, 4.0, Color(0.7, 0.55, 1.0), 0.4)

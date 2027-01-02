class_name World
extends Node3D
## The running fight in the current area: enemies, their spawn points, story
## triggers, exits, flying sword-qi, poison clouds, loot. One World per area.

signal dialogue(key: String)      # the HUD opens this conversation
signal travel(to: String)         # the hero walked through an exit
signal shook(amount: float)
signal hero_died
signal hero_hurt
signal dodged
signal deeper                    # 试剑洞 has changed its depth: the air takes another colour
signal entrance(boss: Enemy)     # a boss comes on
signal cinematic(mid: Vector3, sec: float, title: String, sub: String, col: Color, close: bool)

var hero: Actor
var area: GameArea
var enemies: Array[Enemy] = []
var ways := Ways.new(self)        # what is solid on this map, and the way round it
var _mus_t := 0.0
var fight := {}                   # {"list", "on_clear", "on_fail", "spar", "boss"} while a set fight runs
var near := 0
# A lock belongs to one encounter space. Never persist an enemy across travel.
var _focus: Enemy
var _focus_requested := false
var _blocked_for := 0.0
const LOCK_RANGE := 14.0
const RELEASE_RANGE := 18.0
var now := 0.0
var busy := false                 # a conversation or menu is open: the world holds still
var transit := false
var film: Node                    # a boss is making an entrance (boss_intro.gd): the world waits
var talk_target: Npc
var combo := 0
var combo_t := 0.0
## 气势: a long combo makes every blow land harder. The combo count at which each step begins.
const MOMENTUM := [6, 12, 20]
const MOMENTUM_COL := [Color("f0c060"), Color("ff9a3c"), Color("ff5a3c")]
var _mo_tier := 0
## 战评: the fight in hand, from the first blow to the quiet after it.
## {"hurt": 气血 lost, "combo": the longest, "kills", "boss": a boss or elite fell, "silver": dropped, "quiet": seconds}
var eng := {}
var hurt_src := Vector3.INF       # where the last blow that hurt the hero came from
var _calm := 0.0                  # seconds with no enemy near: the hero makes better time on the road
var _projs: Array = []
var _clouds: Array = []
var _hazards: Array = []            # pools elites leave behind
var _delays: Array = []
var _orbs: Array = []
var loot := Loot.new(self)        # silver, iron and gear on their way from the fallen to the hero
var _spawns: Array = []
var coming: Array = []           # foes on their way in, one at a time: a whole group at once shows as a hitch
const COME := 0.07
var _come_t := 0.0
var _trigs: Array = []
const EXIT_RADIUS := 2.3
var _gates: Array = []
var _pending := {}
var _boon_t := 0.0
var _gate_cd := 0.0
var _slow_t := 0.0
var _slow_s := 1.0
var pillars: Pillars              # 石柱 round a story boss's ground
var again := {}                   # the boss fight last begun, to take it up again at once after a fall
var _dead_t := 0.0
var _book_pending := {}
var _save_t := 0.0

## 试剑: the cave goes down a floor for every group beaten on this visit, each a little harder than
## the last. Every fifth floor is held by the shade of a master, who has to fall before the way
## opens, and every five floors the cave changes its colour and its foes.
const TRIAL_STEP := 5
const CHEST_KILLS := 25
const DEPTHS := ["影窟", "寒窟", "赤窟", "幽窟"]
const DEPTH_TINT := [Color(1, 1, 1), Color(0.7, 1.05, 1.35), Color(1.75, 0.78, 0.55), Color(1.3, 0.72, 1.4)]
const DEPTH_FOES := [[], ["hsdis", "kldi", "disciple", "kldi"], ["tangdi", "puppet", "saber", "tangdi"], ["assassin", "monk", "bronze", "escort"]]
const DEPTH_BOSS := ["zhao", "yang", "gu", "tangqi", "he", "liu", "huo", "ge", "nie", "liaochen"]
var trial_n := 0
var depth_boss: Enemy             # the master's shade now standing in the cave
var chest: Chest
var chief: Enemy                  # this map's 头目, once met (wilds.gd)

func trial_best() -> int:
	return int(Game.state.get("trial", {}).get("best", 0))

## How much harder the next group in the cave is than the first: [health, harm, experience].
func trial_mul() -> Vector3:
	return Vector3(1.0 + 0.07 * trial_n, 1.0 + 0.03 * trial_n, 1.0 + 0.05 * trial_n)

func in_cave() -> bool:
	return area != null and area.area_id == "cave" and not Coop.on

func depth_i() -> int:
	@warning_ignore("integer_division")
	return (trial_n / TRIAL_STEP) % DEPTHS.size()

## what the line under the hero's bars says in the cave
func cave_line() -> String:
	var s := "试剑洞 第 %d 层 · %s" % [trial_n + 1, DEPTHS[depth_i()]]
	if chest and chest.opened < 0.0:
		return s + " · 宝箱现身"
	return s + " · 宝箱 %d/%d" % [mini(int(Game.state.get("trial", {}).get("ck", 0)), CHEST_KILLS), CHEST_KILLS]

static func clock_txt(t: float) -> String:
	@warning_ignore("integer_division")
	return "%d:%02d" % [int(t) / 60, int(t) % 60]

func _trial_clear(at: Vector3, held := false) -> void:
	if held:
		depth_boss = null
	elif trial_n % TRIAL_STEP == TRIAL_STEP - 1:
		return                  # only the shade's own fall opens the way past a fifth floor
	trial_n += 1
	var st := Game.state
	var rec: Dictionary = st.get("trial", {})
	var deepest := trial_n > int(rec.get("best", 0))
	rec["best"] = maxi(int(rec.get("best", 0)), trial_n)
	st["trial"] = rec
	var m := Saga.rec()
	if trial_n > int(m.get("cave", 0)):
		m["cave"] = trial_n
		Saga.save_meta()
	if trial_n % TRIAL_STEP != 0:
		Game.say(("试剑 · 第 %d 层已破　新的最深" if deepest else "试剑 · 第 %d 层已破") % trial_n)
		return
	@warning_ignore("integer_division")
	var tier := trial_n / TRIAL_STEP
	var pages := mini(tier, 3)
	for i in pages:
		delay(0.3 + i * 0.35, func(): give_page(at))
	var sub := "残页 %d 张" % pages
	if tier > int(rec.get("paid", 0)):
		# The first time this deep in a journey pays in silver too, and now and then in a manual.
		rec["paid"] = tier
		Game.gain(40 * tier)
		sub = "初次至此 · 赏银 %d 两 · 残页 %d 张" % [40 * tier, pages]
		if tier % 2 == 1:
			delay(0.5 + pages * 0.35, func(): give_book(at))
	Game.hailed.emit("第 %d 层已破" % trial_n, sub + " · 往下是" + DEPTHS[depth_i()])
	deeper.emit()
	Sfx.play("lvl")
	Game.save_game()

## The shade of a master, one for every fifth floor in turn.
func _spawn_depth_boss(at: Vector3) -> Enemy:
	@warning_ignore("integer_division")
	var k: String = DEPTH_BOSS[(trial_n / TRIAL_STEP) % DEPTH_BOSS.size()]
	var lv := float(Game.state["lv"]) - 1.0
	var look: Dictionary = Game.enemy_looks.get(k, {}).duplicate()
	look.merge({"ghost": true, "robe": 0x2a3a5a, "trim": 0x6ad0ff}, true)
	var e := spawn_enemy(k, at, {"look": look, "hp_mul": 0.45 * (1.0 + lv * 0.08) * (1.0 + 0.04 * trial_n),
		"dmg_mul": 0.8 * (1.0 + lv * 0.05) * (1.0 + 0.02 * trial_n), "xp_mul": 0.6 * (1.0 + lv * 0.1)})
	var who := "剑影·" + str(e.d["n"]).split(" ")[-1]
	e.d["n"] = "第 %d 层洞主 %s" % [trial_n + 1, who]
	e.depth = trial_n + 1
	e.best = float(Game.state.get("trial", {}).get("t", {}).get(k, 0.0))
	e.cd = maxf(e.cd, 1.8)
	depth_boss = e
	Game.hailed.emit("第 %d 层洞主" % e.depth, who)          # named on a banner: the view stays with the hero
	Fx.ring(self, e.global_position, 4.5, Color(0.42, 0.82, 1.0), 0.6)
	Sfx.play("warn")
	shake(0.3)
	return e

func _cave_kill(e: Enemy, at: Vector3) -> void:
	if not in_cave():
		return
	var rec: Dictionary = Game.state.get("trial", {})
	Game.state["trial"] = rec
	if e.depth > 0:
		var nm: String = str(e.d["n"]).split(" ")[-1]
		if e.best <= 0.0 or e.clock < e.best:
			if not rec.has("t"):
				rec["t"] = {}
			rec["t"][e.kind] = snappedf(e.clock, 0.1)
			Game.say("%s　用时 %s　%s" % [nm, clock_txt(e.clock), "新纪录！原先 " + clock_txt(e.best) if e.best > 0.0 else "头一回的纪录"])
		else:
			Game.say("%s　用时 %s　最快 %s" % [nm, clock_txt(e.clock), clock_txt(e.best)])
	if chest == null:
		rec["ck"] = int(rec.get("ck", 0)) + 1
		if int(rec["ck"]) >= CHEST_KILLS:
			_put_chest(at)

func _put_chest(at: Vector3) -> void:
	var p := Vector3(at.x, 0, at.z)
	# never on the hero's toes: it is a thing to walk up to
	if _d2(p, hero.global_position) < 2.6:
		p = hero.global_position + hero.fwd() * 2.9
	p.y = 0.0
	p = p.limit_length(26.0)
	p = ways.open_spot(p, 0.9)
	chest = Chest.new()
	add_child(chest)
	chest.global_position = Vector3(p.x, 0.02, p.z)
	var to := hero.global_position - p
	chest.rotation.y = atan2(to.x, to.z)
	Fx.burst(self, p + Vector3(0, 0.6, 0), 30, Color(1.0, 0.82, 0.38), 5.0, 0.8)
	Fx.ring(self, p, 3.0, Color(1.0, 0.82, 0.38), 0.5)
	Sfx.play("lvl")
	Game.say("洞里现出一只宝箱，走近打开")

func _open_chest() -> void:
	var at := chest.global_position
	chest.open()
	Game.state["trial"]["ck"] = 0
	var s := 20 + 2 * mini(trial_n, 30)
	Game.state["silver"] = int(Game.state["silver"]) + s
	Fx.number(self, at + Vector3(0, 1.9, 0), "+%d两" % s, Color(1.0, 0.82, 0.25), 72)
	loot.coins(at, 8)
	loot.iron(at, randi_range(5, 7))
	loot.gear(at, "elite")
	delay(0.4, func(): give_page(at))
	Fx.burst(self, at + Vector3(0, 0.8, 0), 40, Color(1.0, 0.82, 0.38), 7.0, 0.8)
	Fx.ring(self, at, 3.5, Color(1.0, 0.88, 0.54), 0.5)
	shake(0.25)
	Sfx.play("lvl")
	Game.state_changed.emit()
	_save_t = 1.0

func _cave_tick(dt: float) -> void:
	if depth_boss and is_instance_valid(depth_boss) and not depth_boss.dead and (depth_boss.clock > 0.0 or depth_boss.hp < depth_boss.max_hp):
		depth_boss.clock += dt
	if chest == null:
		return
	if chest.opened < 0.0 and not hero.dead and _d2(chest.global_position, hero.global_position) < 1.7:
		_open_chest()
	if chest.tick(dt):
		chest.queue_free()
		chest = null

## A 头目 has fallen: he is named, and pays.
func _chief_down(e: Enemy, at: Vector3) -> void:
	chief = null
	Wilds.beaten(e.chief)
	var s := 20 + 3 * int(Game.state["lv"])
	Game.state["silver"] = int(Game.state["silver"]) + s
	loot.coins(at, 5)
	loot.iron(at, randi_range(4, 6))
	loot.gear(at, "boss")
	Game.hailed.emit("除去一害", Wilds.chief_name(e.chief) + " · 赏银 %d 两" % s)
	Fx.ring(self, at, 6.0, Color(1.0, 0.82, 0.38), 0.6)
	Sfx.play("lvl")
	_save_t = 1.0

func setup(a: GameArea, h: Actor) -> void:
	area = a
	hero = h
	add_child(loot)
	(func(): ElemFx.warm(self, hero.global_position)).call_deferred()
	if Coop.on:
		return              # 同道共战: the host's game brings the waves; no story, no exits
	var there := Wilds.enter(a.area_id)
	for s in a.spawn_defs + Wilds.groups(a.area_id, a.spawn_defs, there):
		var o: Dictionary = s.duplicate()
		o["done"] = false
		_spawns.append(o)
	for t in a.trig_defs:
		var o2: Dictionary = t.duplicate()
		o2["armed"] = true
		_trigs.append(o2)
	for e in a.exits:
		_gate(e)

func _gate(e: Dictionary) -> void:
	var p: Vector3 = e["pos"]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/waypoint.gdshader")
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = EXIT_RADIUS
	cm.bottom_radius = EXIT_RADIUS
	cm.height = 3.0
	cm.cap_top = false
	cm.cap_bottom = false
	cm.radial_segments = 20
	mi.mesh = cm
	mi.material_override = m
	mi.position = p + Vector3(0, 1.5, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var l := Label3D.new()
	l.text = str(e["label"])
	# not while it hangs between the view and the hero, as on arriving by this road
	l.visibility_range_begin = 9.5
	l.visibility_range_begin_margin = 0.5
	l.font = Fx.font()
	l.font_size = 96
	l.pixel_size = 0.006
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color(1.0, 0.94, 0.78)
	l.outline_size = 16
	l.outline_modulate = Color(0, 0, 0, 0.8)
	l.position = p + Vector3(0, 3.6, 0)
	add_child(l)
	var g: Dictionary = e.duplicate()
	g["label_node"] = l
	_gates.append(g)

func frozen() -> bool:
	return busy or transit or film != null

func time_scale() -> float:
	if _slow_t > 0.0:
		return lerpf(1.0, _slow_s, _slow_t / 0.3) if _slow_t < 0.3 else _slow_s
	return 1.0

func slowmo(sec: float, scale: float) -> void:
	if Coop.on and Coop.host:
		return              # the host's game keeps time for everyone
	_slow_t = sec
	_slow_s = scale

## The weight of a blow: the two who meet in it stand still for an instant, while the sparks fly
## and everyone else fights on. With friends only the figures pause, not the fight.
func hitstop(sec: float, e: Actor = null) -> void:
	sec = minf(sec, 0.07 if Coop.on else Brawl.Tactics.STOP)
	if hero:
		hero.hold = maxf(hero.hold, sec)
	if is_instance_valid(e):
		e.hold = maxf(e.hold, sec)

func shake(a: float) -> void:
	shook.emit(a)

func delay(sec: float, f: Callable) -> void:
	_delays.append([sec, f])

func alive() -> int:
	var n := 0
	for e in enemies:
		if is_instance_valid(e) and not e.dead:
			n += 1
	return n

## Everything the hero can hit: living enemies, plus practice posts.
func targets() -> Array:
	var out := []
	for e in enemies:
		if is_instance_valid(e) and not e.dead:
			out.append(e)
	if out.is_empty():                    # the practice post is a mark only when no foe is about
		out.append_array(get_tree().get_nodes_in_group("dummies"))
	return out

func foes() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e in enemies:
		if is_instance_valid(e) and not e.dead and not (e.spar and fight.is_empty()):
			out.append(e)
	if out.is_empty():
		for n in get_tree().get_nodes_in_group("dummies"):
			out.append(n)                 # the practice post takes arts as a foe does, when no foe is about
	return out

func nearest(reach: float, from := Vector3.INF) -> Node3D:
	var p: Vector3 = hero.global_position if from == Vector3.INF else from
	var best: Node3D = null
	var bd := reach
	for e in targets():
		if e is PvpStruct and e.iv > 0.0:
			continue              # nothing can be done to it yet
		var d: float = Vector2(e.global_position.x - p.x, e.global_position.z - p.z).length() - e.hit_radius
		if d < bd and _clear_sight(e):
			bd = d
			best = e
	return best

## Multi-target arts still filter by reach and arc before choosing victims.
func prioritize(candidates: Array) -> void:
	var origin := hero.global_position
	candidates.sort_custom(func(a, b): return _d2(a.global_position, origin) < _d2(b.global_position, origin))
	var foe := focused()
	if foe and candidates.has(foe):
		candidates.erase(foe)
		candidates.push_front(foe)

func toggle_focus() -> void:
	if not busy and not transit and not hero.dead:
		_focus_requested = not _focus_requested

func focused() -> Enemy:
	if not is_instance_valid(_focus) or _focus.dead or _focus.is_queued_for_deletion() or hero.dead or transit:
		return null
	return _focus

## The same solid cover blocks lock-on, auto aim, melee and executions.
func _clear_sight(e: Node3D) -> bool:
	var center: Vector3 = e._mid() if e is Enemy else e.global_position + Vector3.UP
	return not _blocked(hero.global_position + Vector3.UP * 1.3, center, e)

func lock_range() -> float:
	return LOCK_RANGE + 4.0 if Game.wc_cur() == "bow" else LOCK_RANGE      # an archer sees his mark further off

func _pick_focus(cam: Camera3D) -> Enemy:
	if cam == null:
		return null
	var best: Enemy
	var best_score := INF
	var center := get_viewport().get_visible_rect().size * 0.5
	for e in foes():
		var dist := _d2(hero.global_position, e.global_position)
		if dist > lock_range() or not cam.is_position_in_frustum(e._mid()):
			continue
		var offset := (cam.unproject_position(e._mid()) - center) / center
		var score := offset.length() + 0.35 * dist / lock_range() + (3.0 if e is TrainingDummy else 0.0)
		if score < best_score and _clear_sight(e):
			best = e
			best_score = score
	return best

func _focus_tick(dt: float) -> void:
	_focus = focused()
	if _focus_requested:
		_focus_requested = false
		_blocked_for = 0.0
		if _focus:
			_focus = null
		elif not hero.dead:
			_focus = _pick_focus(get_viewport().get_camera_3d())
			if _focus == null:
				Game.say("视野内没有敌人")
	if _focus:
		# Allow a brief obstruction when orbiting a pillar.
		_blocked_for = 0.0 if _clear_sight(_focus) else _blocked_for + dt
		if _blocked_for >= 0.35 or _d2(hero.global_position, _focus.global_position) > lock_range() + RELEASE_RANGE - LOCK_RANGE:
			_focus = null

func keep_inside(a: Node3D) -> void:
	var p := a.global_position
	if area.bounds.has_area():
		p.x = clampf(p.x, area.bounds.position.x, area.bounds.end.x)
		p.z = clampf(p.z, area.bounds.position.y, area.bounds.end.y)
	else:
		var d := Vector2(p.x, p.z).length()
		if d > area.radius:
			p.x *= area.radius / d
			p.z *= area.radius / d
	a.global_position = p

# ---------------------------------------------------------------- enemies and fights
func spawn_enemy(k: String, at: Vector3, opts := {}) -> Enemy:
	var e := Enemy.make(k, opts)
	if opts.has("nid"):
		e.nid = int(opts["nid"])
		e.remote = true
	add_child(e)
	if not e.remote:
		at = ways.open_spot(at)      # never inside a house, where nothing could reach it
	e.global_position = Vector3(at.x, 0.05, at.z)
	var to := hero.global_position - e.global_position
	e.rotation.y = atan2(to.x, to.z)
	e.flank_side = 1.0 if enemies.size() % 2 == 0 else -1.0
	enemies.append(e)
	if e.elite:
		Fx.ring(self, at, 2.6, Brawl.TRAIT[e.trt][1], 0.5)
		Game.say(Lang.t("「%s」现身 · ") % Lang.t(str(e.d["n"])) + Lang.t(str(Brawl.TRAIT[e.trt][2])))
	Fx.burst(self, at + Vector3(0, 1, 0), 10, Color(0.68, 0.9, 1.0) if e.spar else Color(0.7, 0.55, 1.0), 4.0, 0.5)
	if Coop.on:
		Coop.I.spawned(e)
	return e

## Foes of one group do not all step out in the same frame. `group` is its spawn point, or {}.
func come(k: String, at: Vector3, opts: Dictionary, group := {}) -> void:
	coming.append([k, at, opts, group])
	if not group.is_empty():
		group["due"] = int(group.get("due", 0)) + 1

func _come_tick(dt: float) -> void:
	_come_t -= dt
	if coming.is_empty() or _come_t > 0.0:
		return
	_come_t = COME
	var c: Array = coming.pop_front()
	var e := spawn_enemy(c[0], c[1], c[2])
	var g: Dictionary = c[3]
	if not g.is_empty():
		g["due"] -= 1
		g["mobs"].append(e)

func start_fight(o: Dictionary) -> void:
	for id in o.get("hide", []):
		remove_npc(id)
	var c: Vector3 = hero.global_position
	if o.has("c"):
		c = o["c"]
	elif o.has("x"):
		c = area.story_point(Vector3(float(o["x"]), 0, float(o["z"])))
	elif o.has("at"):
		c = hero.global_position + hero.fwd() * 4.0
	var list: Array = []
	var ks: Array = o["ks"]
	for i in ks.size():
		var an := float(i) / ks.size() * TAU + 0.4
		var dd := 0.0 if i == 0 and Game.enemies[ks[i]].has("boss") else randf_range(3.0, 5.0)
		list.append(spawn_enemy(ks[i], c + Vector3(cos(an) * dd, 0, sin(an) * dd), {"spar": o.get("spar", false), "elite": i == 0 and o.get("elite", false)}))
	fight = {"list": list, "on_clear": o.get("on_clear", ""), "on_fail": o.get("on_fail", ""), "spar": o.get("spar", false)}
	again = {}
	for e in list:
		if e.d.has("boss"):
			fight["boss"] = e
			if not o.get("spar", false):
				e.cd = maxf(e.cd, 2.2)
				for x in list:
					x.cd = maxf(x.cd, 1.6)
				if e.long:
					_end_pillars()
					pillars = Pillars.raise(self, c)
					again = {"o": o, "c": c, "list": list}
				Sfx.play("warn")
				if o.has("c"):
					break               # taken up again after a fall: he has shown himself once
				slowmo(1.2, 0.4)
			entrance.emit(e)
			break
	shake(0.3)

func _end_pillars() -> void:
	if is_instance_valid(pillars):
		pillars.clear()
	pillars = null

## 再战: the boss the hero fell to stands there again at once, whole, and so does the hero. No way
## back to walk, nothing to hear twice. False when it was no such fight.
func rematch() -> bool:
	if again.is_empty() or Coop.on:
		return false
	var was := again
	for e in was["list"]:
		if is_instance_valid(e) and not e.dead:
			kill_enemy(e, true)
	for h in _hazards:
		if is_instance_valid(h["n"]):
			h["n"].queue_free()
	_hazards.clear()
	_pending = {}
	fight = {}
	var c: Vector3 = was["c"]
	var to := hero.global_position - c
	to.y = 0.0
	var side := to.normalized() if to.length() > 0.5 else Vector3.BACK
	var stand: Vector3 = ways.open_spot(c + side * 5.0)
	hero.global_position = Vector3(stand.x, hero.global_position.y, stand.z)
	hero.facing = atan2(c.x - stand.x, c.z - stand.z)
	start_fight((was["o"] as Dictionary).merged({"c": c}, true))
	return true

## Quietly removes enemies: a kind name, or "!kind" for every kind but that one.
func kill_quiet(spec: String) -> void:
	for e in enemies.duplicate():
		if not is_instance_valid(e) or e.dead:
			continue
		if (spec.begins_with("!") and e.kind != spec.substr(1)) or e.kind == spec:
			kill_enemy(e, true)

func remove_npc(id: String) -> void:
	for n in area.npcs.duplicate():
		if n.npc_id == id:
			Fx.burst(self, n.global_position + Vector3(0, 1, 0), 10, Color.WHITE, 4.0, 0.4)
			area.npcs.erase(n)
			n.queue_free()

## The hero lands a blow. Returns the damage dealt.
func hit(e: Node3D, dmg: float, kb: float, dir: Vector3, heavy := false, o := {}) -> int:
	if not is_instance_valid(e):
		return 0
	if not (e is Enemy):
		return 0
	var en: Enemy = e
	if en.dead:
		return 0
	var exact: bool = o.get("exact", false)       # a 处决 deals just what it means to
	var sk := str(o.get("sk", ""))
	var ao: bool = Brawl.ao_live(hero, sk)
	if ao:
		dmg *= Brawl.AO_MUL + 0.2 * Saga.boon_n("tongming")
	if not exact:
		dmg *= momentum_mul()
	var art: bool = Game.skills.has(sk)
	var crit: bool = (randf() < Game.crit() or o.get("crit", false)) and not exact
	if art and sk != "zhi" and en.fx.has("seal"):
		crit = true                               # 穿云指: a sealed foe takes the next art full on
	if crit:
		dmg *= 1.8
	match sk:
		"fly":
			en.mark = mini(3, en.mark + 1)
			en.mark_t = 7.0
		"qingying":
			if en.mark > 0:
				dmg *= 1.0 + 0.4 * en.mark
				Fx.ring(self, en.global_position, 1.6 + 0.4 * en.mark, Color(1.0, 0.6, 0.85), 0.3)
				Fx.number(self, en.global_position + Vector3(0, 2.7 * en.sc, 0), "梅花绽", Color(1.0, 0.7, 0.9), 72)
				en.mark = 0
		"luoyan":
			if heavy and en.fx.has("bleed"):
				dmg *= 1.5
		"binghe":
			if en.fx.has("freeze"):
				dmg *= 1.8
				Fx.number(self, en.global_position + Vector3(0, 2.7 * en.sc, 0), "碎冰", Color(0.75, 0.93, 1.0), 72)
	dmg = maxf(1.0, round(dmg * (1.0 if exact else randf_range(0.9, 1.1))))
	var col: Color = o.get("col", Color(1.0, 0.94, 0.78))
	var dealt := en.hit(dmg, kb * (1.0 if o.has("raw_kb") else 1.0), dir, heavy, float(o.get("pb", 1.0)), o)
	if dealt <= 0:
		return 0
	if Coop.on:
		Coop.I.struck(en, dealt, kb, dir, heavy, float(o.get("pb", 1.0)), sk, crit, o.get("exe", false))
	en.show_number(str(dealt), "c" if crit else ("hv" if heavy else ""))
	var mid := en.global_position + Vector3(0, 1.15 * en.sc if not en.scorp else 0.4, 0) - dir * en.hit_radius * 0.6
	Fx.impact(self, mid, dir, Color(1.0, 0.85, 0.5) if crit else col, heavy or crit)
	if en.bleeds() and Brawl.blood_on():
		Fx.blood(self, mid, dir, heavy or crit)
	elif not en.bleeds():
		Fx.burst(self, mid, 8 if heavy else 4, Color(1.0, 0.85, 0.5), 6.0, 0.3, 1.0, dir)      # sparks off armour, bronze and spirits
	if heavy:
		Fx.dust(self, en.global_position, 5)
		Sfx.play("thump")
	hitstop(float(o.get("hs", 0.08 if heavy else 0.04)), en)
	shake(0.42 if heavy else 0.2)
	if not en.spar and not en is TrainingDummy:
		_eng_open()
	_combo_up()
	var st := Game.state
	st["qi"] = minf(float(st["mqi"]), float(st["qi"]) + 3.0)
	Sfx.weapon_hit(sk, heavy or crit)
	if heavy and st.get("vib", true):
		Input.vibrate_handheld(18)
	if en.hp > 0 and not o.get("nofx", false):
		Status.from_hit(en, sk, heavy, ao)
	if en.hp > 0 and o.get("emp", "") == "唐门":
		en.poison(Game.attack() * 0.4, 4.0)
	if en.hp <= 0:
		if en.remote:
			en.hp = 1               # the host's game says when it falls
			return dealt
		if en is TrainingDummy:
			en.die()
			return dealt
		if art and hero:
			hero.refund(sk)
		kill_enemy(en)
	return dealt

func kill_enemy(e: Enemy, quiet := false) -> void:
	if e.dead:
		return
	if e is TrainingDummy:
		e.die()
		return
	if e.remote and not Coop.rx:
		e.hp = maxi(1, e.hp)        # a copy falls only when the host's game says so
		return
	if Coop.on:
		Coop.I.fell(e)
	var at := e.global_position
	e.die()
	if quiet:
		Fx.burst(self, at + Vector3(0, 1, 0), 10, Color(0.7, 0.55, 1.0), 4.0, 0.5)
		_check_fight()
		return
	var st := Game.state
	var boss: bool = e.d.has("boss")
	if not e.spar and not Coop.on:
		# Kill counts feed the bounty board.
		if not st.has("kc"):
			st["kc"] = {}
		st["kc"][e.kind] = int(st["kc"].get(e.kind, 0)) + 1
		Game.stat("kills")
		if boss and e.depth == 0:
			Saga.boss_down(e.kind)
		var sz := Saga.boon_n("shizhan")
		if sz > 0 and hero and not hero.dead:
			st["hp"] = minf(float(st["mhp"]), float(st["hp"]) + float(st["mhp"]) * 0.04 * sz)
		st["xp"] = int(st["xp"]) + int(e.d["xp"])
		var s := 40 if boss else randi_range(1, 4)
		st["silver"] = int(st["silver"]) + s
		Fx.number(self, at + Vector3(0, 1.4, 0), "+%d两" % s, Color(1.0, 0.82, 0.25), 56)
		_eng_open()
		if not eng.is_empty():
			eng["kills"] += 1
			eng["silver"] += s
			if boss or e.elite:
				eng["boss"] = true
		if not boss and randf() < 0.24:
			_spawn_orb(at)
		loot.from(e, at)
		_loot_books(e, at)
		_cave_kill(e, at)
		if e.chief != "":
			_chief_down(e, at)
	hitstop(0.08, e)
	shake(0.9 if boss else 0.45)
	Sfx.play("kill")
	Fx.burst(self, at + Vector3(0, 1, 0), 40 if boss else 16, Color.WHITE, 10.0 if boss else 7.0, 0.6)
	if not boss and alive() == 0 and (not fight.is_empty() or combo >= 6):
		# The last one of a hard fight falls slowly.
		slowmo(0.75, 0.3)
		shake(0.6)
	if boss:
		cine(at, 1.3, "胜负已分", Lang.t(str(e.d["n"])).split(" ")[-1], Color(1.0, 0.95, 0.8))
		slowmo(1.6, 0.22)
		Sfx.play("boom")
		Fx.ring(self, at, 9.0, Color.WHITE, 0.6)
	if not Coop.on and Game.check_level():
		Fx.ring(self, hero.global_position, 5.0, Color(1.0, 0.88, 0.54), 0.6)
		Fx.burst(self, hero.global_position + Vector3(0, 1, 0), 40, Color(1.0, 0.94, 0.63), 6.0, 1.0)
	_check_fight()
	_save_t = 2.5
	Game.state_changed.emit()

func _check_fight() -> void:
	if fight.is_empty():
		return
	for e in fight["list"]:
		if is_instance_valid(e) and not e.dead:
			return
	var k: String = fight["on_clear"]
	fight = {}
	again = {}
	_end_pillars()
	if k != "":
		_pending = {"k": k, "t": 1.3}
	_eng_close()

# ---------------------------------------------------------------- 气势 and 战评
## How far the combo has carried the hero: 0, or 1 to 3. Not in 门派争锋.
func momentum_tier() -> int:
	if Coop.pvp:
		return 0
	var n := 0
	for need in MOMENTUM:
		if combo >= need:
			n += 1
	return n

## What 气势 does to the hero's blows.
func momentum_mul() -> float:
	return 1.0 + 0.1 * momentum_tier()

func _combo_up() -> void:
	combo += 1
	combo_t = 2.2
	if not eng.is_empty():
		eng["combo"] = maxi(int(eng["combo"]), combo)
	var n := momentum_tier()
	if n > _mo_tier and hero:
		var col: Color = MOMENTUM_COL[n - 1]
		Fx.ring(self, hero.global_position + Vector3(0, 0.1, 0), 1.8 + 0.7 * n, col, 0.35)
		Fx.number(self, hero.global_position + Vector3(0, 2.6, 0), "气势·" + Game.CN[n], col, 84)
		Sfx.play("coin", 0.7 + 0.15 * n)
	_mo_tier = n

## How fast the hero travels with no enemy about: 1.0 in a fight, up to 1.3 on an empty road.
func travel_k() -> float:
	return 1.0 + 0.3 * clampf((_calm - 1.0) / 0.4, 0.0, 1.0)

func _eng_open() -> void:
	if eng.is_empty() and not Coop.on and not fight.get("spar", false):
		eng = {"hurt": 0.0, "combo": combo, "kills": 0, "boss": false, "silver": 0, "quiet": 0.0}

## The hero lost that much 气血 to a blow from there.
func took(dmg: float, src: Vector3) -> void:
	hurt_src = src
	_eng_open()
	if not eng.is_empty():
		eng["hurt"] += dmg

## 甲 (2), 乙 (1) or 丙 (0), from the share of 气血 lost and the longest combo.
static func fight_grade(hurt: float, best: int, boss: bool) -> int:
	var pts := 0
	if hurt <= 0.0:
		pts = 3
	elif hurt <= (0.60 if boss else 0.15):
		pts = 2
	elif hurt <= (1.20 if boss else 0.40):
		pts = 1
	pts += 2 if best >= 15 else 1 if best >= 8 else 0
	return 2 if pts >= 4 else 1 if pts >= 2 else 0

## The fight is over: one line says how it went, and a good one pays a little.
func _eng_close() -> void:
	var g := eng
	eng = {}
	if g.is_empty() or Coop.on or hero == null or hero.dead or (int(g["kills"]) < 3 and not g["boss"]):
		return
	var st := Game.state
	var grade := fight_grade(float(g["hurt"]) / maxf(1.0, float(st["mhp"])), int(g["combo"]), g["boss"])
	var parts: Array = [Lang.t("战评 " + "丙乙甲"[grade])]
	if float(g["hurt"]) <= 0.0:
		parts.append(Lang.t("无伤"))
	if int(g["combo"]) >= 2:
		parts.append(Lang.t("%d 连" % int(g["combo"])))
	var practice: bool = area != null and area.area_id == "cave"      # 试剑洞 fills again: its fights are called but not paid
	if grade > 0 and not practice:
		var pay := maxi(6 if grade == 2 else 3, int(round(int(g["silver"]) * (0.3 if grade == 2 else 0.15))))
		st["silver"] = int(st["silver"]) + pay
		parts.append(Lang.t("赏银 +%d" % pay))
	if grade == 2:
		if not practice:
			Game.stat("jia")
			# A fight won cleanly teaches something: a page of a manual, there on the ground.
			var at: Vector3 = hero.global_position + hero.fwd() * 1.6
			delay(0.6, func(): give_page(at))
			parts.append(Lang.t("悟得残页"))
		Sfx.play("coin")
	var line := " · ".join(parts)
	if _pending.is_empty():
		Game.say(line)
	else:
		delay(1.5, func(): Game.say(line))      # words follow this fight: the verdict waits behind them
	Game.state_changed.emit()

func _loot_books(e: Enemy, at: Vector3) -> void:
	var boss: bool = e.d.has("boss")
	var n := 3 if boss else 2 if e.elite else (1 if randf() < (e.page_rate if e.page_rate >= 0.0 else Game.PAGE_RATE) else 0)
	for i in n:
		delay(0.25 + i * 0.35, func(): give_page(at))
	var br := Game.BOOK_ELITE if e.elite or e.depth > 0 else Game.BOOK_BOSS if boss else 0.0      # a shade in the cave is no master
	if br > 0.0 and randf() < br:
		delay(0.5 + n * 0.35, func(): give_book(at))

func give_page(at: Vector3) -> void:
	var st := Game.state
	var cw := Game.wc_cur()
	var ok := func(k): return Game.slv(k) < 10
	var main: Array = (st["sk"] + [cw]).filter(ok)
	var all: Array = st["known"].duplicate()
	for k in Game.weapon_classes:
		if k == cw or st["sl"].has(k):
			all.append(k)
	all = all.filter(ok)
	var pool: Array = main if main.size() and randf() < 0.75 else all
	if pool.is_empty():
		st["silver"] = int(st["silver"]) + 5
		Fx.number(self, at + Vector3(0, 2.4, 0), "+5两", Color(1.0, 0.82, 0.25), 56)
		return
	var k: String = pool.pick_random()
	var nm := Game.sk_name(k)
	Sfx.play("coin")
	Fx.burst(self, at + Vector3(0, 1.2, 0), 10, Color(1.0, 0.94, 0.7), 4.0, 0.6)
	Fx.number(self, at + Vector3(0, 2.6, 0), "《%s》残页" % nm, Color(1, 0.9, 0.5), 56)
	var before := Game.slv(k)
	Game.sk_xp(k, Game.PAGE_XP)
	if Game.slv(k) == before and before < 10:
		var o: Dictionary = st["sl"][k]
		var left := int(ceil((Game.sneed(int(o["lv"])) - int(o["xp"])) / float(Game.PAGE_XP)))
		Game.say("拾得《%s》残页　再集 %d 张可突破第%s重" % [nm, left, Game.CN[int(o["lv"]) + 1]])
	Game.save_game()

func give_book(at: Vector3) -> void:
	var pool: Array = Game.JH_BOOK.filter(func(k): return not Game.has(k) and not _book_pending.has(k))
	if pool.is_empty():
		for i in 3:
			delay(i * 0.3, func(): give_page(at))
		Game.say("江湖秘籍都已学会，秘籍化作三张残页")
		return
	var k: String = pool.pick_random()
	_book_pending[k] = true
	Fx.ring(self, at, 3.2, Color(1.0, 0.82, 0.38), 0.5)
	Fx.number(self, at + Vector3(0, 3, 0), "江湖秘籍！", Color(1, 0.85, 0.4), 96)
	slowmo(0.4, 0.4)
	Game.say("获得江湖秘籍《%s》" % Game.skills[k]["n"])
	delay(0.9, func():
		_book_pending.erase(k)
		Game.learn(k)
		Game.save_game())

func _spawn_orb(at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	sm.radial_segments = 10
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = Fx.glow(Color(0.42, 1.0, 0.6), 0.9)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = at + Vector3(0, 0.6, 0)
	_orbs.append({"n": mi, "t": 0.0})

func hurt_hero(dmg: float, src: Vector3) -> void:
	if Coop.pvp and not Coop.I.pv.lands():
		return                  # a friend's blow
	hero.hurt(dmg, src)

## a short cinematic moment: the camera cuts in low and close, bars slide on, the move is named.
## Without `close` the move is only named: no cut and no bars.
func cine(mid: Vector3, sec: float, title: String, sub := "", col := Color(1.0, 0.92, 0.7), close := true) -> void:
	cinematic.emit(mid, sec, title, sub, col, close)

## a pool an elite leaves behind: standing in it wears the hero down
func add_hazard(at: Vector3, r: float, sec: float, k: String) -> void:
	var col: Color = Brawl.TRAIT[k][1]
	var n := Fx.disc(self, Vector3(at.x, 0.06, at.z), r, col, sec, 0.3)
	_hazards.append({"pos": Vector3(at.x, 0, at.z), "r": r, "t": sec, "k": k, "tk": 0.35, "n": n})

func _hazards_tick(dt: float) -> void:
	for i in range(_hazards.size() - 1, -1, -1):
		var h: Dictionary = _hazards[i]
		h["t"] -= dt
		h["tk"] -= dt
		if h["t"] <= 0.0:
			_hazards.remove_at(i)
			continue
		if hero.dead or _d2(hero.global_position, h["pos"]) > float(h["r"]):
			continue
		if h["k"] == "frost":
			hero.slow_t = 0.5
		if h["tk"] <= 0.0 and hero.invulnerable <= 0.0:
			h["tk"] = 0.6
			var st := Game.state
			var dmg := maxf(1.0, round(float(st["mhp"]) * (0.035 if h["k"] == "fire" else (0.015 if h["k"] == "frost" else 0.025))))
			st["hp"] = maxf(1.0, float(st["hp"]) - dmg)        # a pool never lands the killing blow
			Fx.number(self, hero.global_position + Vector3(0, 2.3, 0), "-%d" % int(dmg), Color(1, 0.45, 0.4), 56)
			Fx.burst(self, hero.global_position + Vector3(0, 0.6, 0), 6, Brawl.TRAIT[h["k"]][1], 3.0, 0.4)
			Game.state_changed.emit()

## Horizontal distance from the caster to the first solid at hand height.
func clear_distance(origin: Vector3, direction: Vector3, reach: float, height := 1.15) -> float:
	var start := origin + Vector3.UP * height
	var ray := PhysicsRayQueryParameters3D.create(start, start + direction * reach, Game.L_WORLD)
	ray.hit_from_inside = true
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return reach if hit.is_empty() else start.distance_to(hit.position)

## Last spike whose centre is in open space. The caller also clips the edge of its splash.
func ice_path(origin: Vector3, direction: Vector3, level: int, power: float) -> Vector2:
	var n := Arts.ice_count(level, power)
	var radius := Arts.ice_radius(level)
	var end := Arts.ICE_FIRST + (n - 1) * Arts.ICE_STEP
	var free := clear_distance(origin, direction, end + radius)
	while n > 0 and end > free:
		n -= 1
		end -= Arts.ICE_STEP
	return Vector2(n, minf(free, end + radius) if n else 0.0)

## Is there a wall between? A tower's own walls do not count for a blow meant for the tower (`to`).
func _blocked(start: Vector3, end: Vector3, to: Node3D = null) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(start, end, Game.L_WORLD)
	if to is PvpStruct and is_instance_valid(to._solid):
		ray.exclude = [to._solid.get_rid()]
	ray.hit_from_inside = true
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

const PROJECTILE_MARGIN := 0.4
const ARROW_TURN := 2.0         # how far an arrow may lean after its mark, radians a second

func add_proj(q: Dictionary) -> void:
	if Pvp.cur != null:
		q["src"] = Pvp.cur
	var dir: Vector3 = q["dir"]
	# Bolts begin ahead of the hand. Check this first metre as well as
	# each swept segment, including the gap between bolt and victim.
	var source := hero.global_position + Vector3.UP if q.own == "p" else (q.pos - dir) as Vector3
	if not q.get("far", false) and _blocked(source, q.pos):      # "far": it starts where an earlier bolt ended
		return
	q["hit"] = []
	if q.get("arrow", false):
		q["node"] = Fx.arrow(self, q["pos"], atan2(dir.x, dir.z), q.get("col", Color.WHITE), 1.9 if q.get("big", false) else 1.5)
	else:
		q["node"] = Fx.bolt(self, q["pos"], atan2(dir.x, dir.z), float(q.get("w", 1.4)), float(q.get("len", 1.4)), q.get("col", Color.WHITE), q.own == "e", not q.get("plain", false))
	_projs.append(q)

func add_cloud(at: Vector3, r: float, sec: float, dps: float) -> void:
	Fx.ring(self, at, r, Color(0.6, 1.0, 0.35), 0.5)
	var n := Fx.disc(self, at, r, Color(0.42, 1.0, 0.23), sec, 0.22)
	_clouds.append({"pos": Vector3(at.x, 0, at.z), "r": r, "t": sec, "dps": dps, "tk": 0.0, "n": n})

## Takes the poison cloud nearest `at` off the field and returns it (for 星砂毒雾's second press).
func pop_cloud(at: Vector3):
	var best := -1
	var bd := 3.0
	for i in _clouds.size():
		var d := _d2(_clouds[i]["pos"], at)
		if d < bd:
			bd = d
			best = i
	if best < 0:
		return null
	var c: Dictionary = _clouds[best]
	if is_instance_valid(c["n"]):
		c["n"].queue_free()
	_clouds.remove_at(best)
	return c

# ---------------------------------------------------------------- frame
func _process(rdt: float) -> void:
	# Bodies freeze with the world on a hit, and slow with it in slow motion.
	var asp := time_scale()
	if hero and hero.anim:
		hero.anim.speed_scale = 0.0 if hero.hold > 0.0 else asp * hero.stride_rate
		hero.hold -= rdt
	for e in enemies:
		if is_instance_valid(e) and e.anim:
			e.anim.speed_scale = 0.0 if e.hold > 0.0 else asp * (e.anim_rate() * e.beat() if not e.dead else 1.0)
			e.hold -= rdt
	# Tell the music how the fight stands.
	_mus_t -= rdt
	if _mus_t <= 0.0:
		_mus_t = 0.3
		var lvl := 0
		if hero and not hero.dead:
			for e in enemies:
				if is_instance_valid(e) and not e.dead and e.global_position.distance_to(hero.global_position) < 18.0:
					lvl = maxi(lvl, 2 if e.d.has("boss") and not e.spar else 1)
		Sfx.combat(lvl)
	if _slow_t > 0.0:
		_slow_t -= rdt
	if not _pending.is_empty() and not busy:
		_pending["t"] -= rdt
		if _pending["t"] <= 0.0:
			var k: String = _pending["k"]
			_pending = {}
			dialogue.emit(k)
	if _save_t > 0.0:
		_save_t -= rdt
		if _save_t <= 0.0:
			Game.save_game()
	if not busy and not transit and hero and not hero.dead and not Coop.on:
		Game.stat("t", rdt)
		Game.stat_max("combo", combo)
		Saga.tick()
		# 悟道: owed after a boss, offered once the dust has settled
		if Saga.boon_due() and fight.is_empty() and _pending.is_empty() and near == 0:
			_boon_t += rdt
			if _boon_t > 1.2:
				_boon_t = 0.0
				dialogue.emit("boon")
		else:
			_boon_t = 0.0
	if hero and hero.dead:
		_dead_t += rdt
		if _dead_t > 1.3 and _dead_t - rdt <= 1.3:
			Game.stat("deaths")
			hero_died.emit()
	else:
		_dead_t = 0.0

func _physics_process(dt: float) -> void:
	if busy or transit:
		_focus_requested = false
	if hero == null or frozen():
		return
	_focus_tick(dt)
	dt *= time_scale()
	now += dt
	enemies = enemies.filter(func(e): return is_instance_valid(e))
	combo_t -= dt
	if combo_t <= 0.0:
		combo = 0
		_mo_tier = 0
	var hp := hero.global_position
	near = 0
	for e in enemies:
		if not e.dead and _d2(e.global_position, hp) < 15.0:
			near += 1
	var quiet := near == 0 and fight.is_empty()
	_calm = _calm + dt if quiet and not Coop.pvp else 0.0
	if not eng.is_empty():
		eng["quiet"] = float(eng["quiet"]) + dt if quiet else 0.0
		if float(eng["quiet"]) > 1.0 or hero.dead:
			if hero.dead:
				eng = {}
			else:
				_eng_close()
	_delays_tick(dt)
	_projs_tick(dt)
	_clouds_tick(dt)
	_hazards_tick(dt)
	_separate()
	loot.tick(dt)
	if in_cave():
		_cave_tick(dt)
	_come_tick(dt)
	if hero.dead:
		return
	# Spawn points wake when the hero comes close.
	for s in _spawns:
		if s["done"] and s.has("again"):
			# Training grounds: once the group is beaten, a new one comes after a short rest.
			var left: Array = s.get("mobs", []).filter(func(m): return is_instance_valid(m) and not m.dead)
			if left.is_empty() and int(s.get("due", 0)) == 0:
				if not s.has("wait") and s.has("mul"):
					_trial_clear(s["pos"], s.get("held", false))
				s["wait"] = float(s.get("wait", s["again"])) - dt
				if float(s["wait"]) <= 0.0:
					s["done"] = false
					s.erase("wait")
		if s["done"] or (s.has("cond") and not s["cond"].call()):
			continue
		var sp: Vector3 = s["pos"]
		if _d2(sp, hp) < 14.0:
			if alive() > 0 and alive() + coming.size() + (s["ks"] as Array).size() + 1 > Wilds.crowd():
				continue             # enough are out already: they come when there is room
			s["done"] = true
			var eli := randf() < float(s.get("elite", Game.elite_rate()))
			var keeper: bool = s.has("mul") and trial_n % TRIAL_STEP == TRIAL_STEP - 1 and depth_boss == null
			s["held"] = keeper
			if s.has("mul"):
				eli = not keeper and randf() < float(s.get("elite", Game.elite_rate())) + 0.03 * trial_n
			var ks: Array = (s["ks"] as Array).duplicate()
			if in_cave() and depth_i() > 0:
				var first := randi()
				for i in ks.size():
					ks[i] = DEPTH_FOES[depth_i()][(first + i) % 4]
			var whole := ks.size()
			if whole >= 3:
				ks.remove_at(1)      # foes are far tougher now: lesser men take his place
			var opts := {}
			if s.has("mul"):
				# Cave enemies keep pace with the hero, so the cave stays worth fighting in.
				var lv := float(Game.state["lv"]) - 1.0
				var mul := float(s["mul"])
				var deep := trial_mul()
				opts = {"hp_mul": mul * (1.0 + lv * 0.12) * deep.x, "dmg_mul": (0.85 + mul * 0.15) * (1.0 + lv * 0.06) * deep.y, "xp_mul": mul * (1.0 + lv * 0.1) * deep.z, "pages": float(s.get("pages", Game.PAGE_RATE))}
			s["mobs"] = []
			if keeper:
				s["mobs"].append(_spawn_depth_boss(sp))
				ks = ks.slice(0, 1)
			var less: Array = [] if keeper else Wilds.followers(ks, whole)
			for i in ks.size():
				var an := float(i) / (ks.size() + less.size()) * TAU
				var row: Dictionary = Game.enemies[ks[i]]
				var o: Dictionary = opts.duplicate()
				o["elite"] = eli and i == 0 and not row.has("boss") and not row.has("scorp")
				if i == 0 and s.has("chief"):
					o = Wilds.chief_opts(s["chief"])
				var at := sp + Vector3(cos(an) * 2.5, 0, sin(an) * 2.5)
				if i == 0:
					s["mobs"].append(spawn_enemy(ks[i], at, o))
				else:
					come(ks[i], at, o, s)
				if i == 0 and s.has("chief"):
					chief = s["mobs"][-1]
					Sfx.play("warn")
			for i in less.size():
				var an := float(ks.size() + i) / (ks.size() + less.size()) * TAU
				come(less[i], sp + Vector3(cos(an) * 3.0, 0, sin(an) * 3.0), Wilds.minor(opts), s)
			shake(0.15)
	# Story triggers.
	for t in _trigs:
		var d := _d2(t["pos"], hp)
		if not t["armed"]:
			if d > float(t["r"]) + 2.0:
				t["armed"] = true
			continue
		if d < float(t["r"]) and fight.is_empty() and (not t.has("cond") or t["cond"].call()):
			t["armed"] = false
			dialogue.emit(str(t["key"]))
			return
	# Who can we talk to?
	talk_target = null
	var bd := 2.8
	for n in area.npcs:
		if not is_instance_valid(n):
			continue
		var d2 := _d2(n.global_position, hp)
		if d2 < bd:
			bd = d2
			talk_target = n
		n.tick_mark(now)
	# Exits.
	_gate_cd -= dt
	for g in _gates:
		var gp: Vector3 = g["pos"]
		var distance := _d2(gp, hp)
		var label_node: Label3D = g["label_node"]
		label_node.modulate.a = 1.0 - smoothstep(16.0, 22.0, distance)
		if distance < EXIT_RADIUS and not transit:
			if g.has("cond") and not g["cond"].call():
				if _gate_cd <= 0.0:
					Game.say(str(g["msg"].call()))
					_gate_cd = 3.0
				var back := (area.centre - gp)
				back.y = 0.0
				hero.global_position += back.normalized() * 0.5
			elif fight.is_empty() or fight.get("spar", false) == false and near == 0:
				travel.emit(str(g["to"]))
				return
	# Healing orbs drift toward the hero.
	for i in range(_orbs.size() - 1, -1, -1):
		var o: Dictionary = _orbs[i]
		var n2: MeshInstance3D = o["n"]
		o["t"] += dt
		var od := _d2(n2.global_position, hp)
		if od < 3.5:
			n2.global_position += (Vector3(hp.x, n2.global_position.y, hp.z) - n2.global_position) * minf(1.0, dt * 6.0)
		n2.position.y = 0.6 + sin(o["t"] * 5.0) * 0.15
		if od < 1.0 or o["t"] > 20.0:
			if od < 1.0:
				var st := Game.state
				st["hp"] = minf(float(st["mhp"]), float(st["hp"]) + 18.0)
				st["qi"] = minf(float(st["mqi"]), float(st["qi"]) + 10.0)
				Fx.number(self, hp + Vector3(0, 2, 0), "+18", Color(0.5, 1.0, 0.6), 56)
				Sfx.play("coin")
			n2.queue_free()
			_orbs.remove_at(i)
	area.tick(dt, now)

static func _d2(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _delays_tick(dt: float) -> void:
	for i in range(_delays.size() - 1, -1, -1):
		_delays[i][0] -= dt
		if _delays[i][0] <= 0.0:
			var f: Callable = _delays[i][1]
			_delays.remove_at(i)
			f.call()

func _projs_tick(dt: float) -> void:
	for i in range(_projs.size() - 1, -1, -1):
		var q: Dictionary = _projs[i]
		q["l"] -= dt
		var pos: Vector3 = q["pos"]
		var dir: Vector3 = q["dir"]
		if q.get("home", false):
			var best: Enemy = null
			var bd := 13.0
			for e in foes():
				if e in q["hit"]:
					continue
				var d := _d2(e.global_position, pos)
				if d < bd:
					bd = d
					best = e
			if best:
				var want := (best.global_position - pos)
				want.y = 0.0
				dir = dir.lerp(want.normalized(), minf(1.0, 9.0 * dt)).normalized()
			q["sp"] = minf(30.0, float(q["sp"]) + 30.0 * dt)
		var mk = q.get("mk")
		if mk != null and is_instance_valid(mk) and not mk.dead and not mk in q["hit"]:
			# an arrow leans after the one it was meant for, a little: he has to dodge, not just walk
			var off := angle_difference(atan2(dir.x, dir.z), atan2(mk.global_position.x - pos.x, mk.global_position.z - pos.z))
			if absf(off) < 1.0:
				dir = dir.rotated(Vector3.UP, clampf(off, -ARROW_TURN * dt, ARROW_TURN * dt))
		var next := pos + dir * float(q["sp"]) * dt
		if _blocked(pos, next):
			Fx.bolt_end(self, pos, q.get("col", Color.WHITE))
			q.node.queue_free()
			_projs.remove_at(i)
			continue
		pos = next
		q["pos"] = pos
		q["dir"] = dir
		var node: MeshInstance3D = q["node"]
		node.global_position = pos
		node.rotation.y = atan2(dir.x, dir.z)
		if q["own"] == "p":
			for e in targets():
				if e in q["hit"]:
					continue
				if _d2(e.global_position, pos) < float(q["r"]) + e.hit_radius and not _blocked(pos, e.global_position + Vector3.UP, e):
					q["hit"].append(e)
					var dealt := hit(e, float(q["dmg"]), float(q.get("kb", 3.0 if q.get("once", false) else 9.0)), dir, q.get("hv", false), {"col": q.get("col", Color.WHITE), "hs": 0.02, "sk": q.get("sk", ""), "emp": q.get("emp", "")})
					if q.has("on_hit"):
						(q["on_hit"] as Callable).call(e, dealt)
					if q.get("once", false):
						q["l"] = 0.0
						break
		elif _d2(hero.global_position, pos) < float(q["r"]) + PROJECTILE_MARGIN and not _blocked(pos, hero.global_position + Vector3.UP):
			var by = q.get("src")
			Pvp.cur = by if by != null and is_instance_valid(by) else null
			if not (Pvp.cur != null and Pvp.cur.ally):
				hurt_hero(float(q["dmg"]), pos - dir)
				Fx.bolt_end(self, pos, q.get("col", Color.WHITE))
				q["l"] = 0.0
			Pvp.cur = null
		if q["l"] <= 0.0:
			node.queue_free()
			_projs.remove_at(i)

func _clouds_tick(dt: float) -> void:
	for i in range(_clouds.size() - 1, -1, -1):
		var c: Dictionary = _clouds[i]
		c["t"] -= dt
		c["tk"] -= dt
		if c["tk"] <= 0.0:
			c["tk"] = 0.5
			for e in foes():
				if _d2(e.global_position, c["pos"]) < float(c["r"]) + e.hit_radius:
					e.poison(float(c["dps"]), 2.5)
		if c["t"] <= 0.0:
			_clouds.remove_at(i)

## Bodies push each other apart gently instead of blocking (the hero can dash through).
func _separate() -> void:
	var L: Array[Enemy] = []
	for e in enemies:
		if not e.dead and e.uk != "struct" and e.uk != "hero":
			L.append(e)
	for i in L.size():
		var a := L[i]
		for j in range(i + 1, L.size()):
			var b := L[j]
			var dv := b.global_position - a.global_position
			dv.y = 0.0
			var r := a.hit_radius + b.hit_radius
			var dl := dv.length()
			if dl < r and dl > 0.001:
				var push := dv / dl * (r - dl) * 0.5
				a.global_position -= push
				b.global_position += push
		if hero.passable():
			continue
		var hv := hero.global_position - a.global_position
		hv.y = 0.0
		var rr := a.hit_radius + 0.45
		var hl := hv.length()
		if hl < rr and hl > 0.001:
			a.global_position -= hv / hl * (rr - hl) * 0.7
			hero.global_position += hv / hl * (rr - hl) * 0.3

class_name Guide
extends RefCounted
## 自动寻路: the hero walks to where a quest leads, through as many maps as that takes, and speaks
## to whoever is waiting there. It never fights: with foes close by it stands aside until they are
## dealt with, then walks on. A hand on the stick when nobody is near takes the hero back.
## It belongs to main.gd, for a walk goes on through the gates from map to map.

const HOT := 9.0             # foes nearer than this stop the walk
## where the foes of a bounty can be met away from here: [area, x, z, flag, the value of it that
## clears the place]. The cave always has some of every kind.
const HAUNTS := {
	"scorpion": [["marsh", 12, 8, "", ""]],
	"cultist": [["marsh", -2, 2, "cult", "joined"]],
	"shade": [["valley", -10, -8, "vboss", "*"]],
	"assassin": [["huashan", -16, 12, "", ""], ["tang", 17, 16, "", ""], ["kunlun", 14, 8, "", ""]],
}
var M                        # main.gd
var on := false
var key := ""                # which quest (the "k" of an entry of Story.quests())
var held := false            # waiting for a fight to end
var dir := Vector3.ZERO      # the way to walk now
var _dest := {}              # {"pos", "r", "npc" | "trig" | "gate"}
var _next := Vector3.INF
var _wp_t := 0.0
var _calm := 0.0
var _leg := 0.0              # seconds walked on this map
var _at := Vector3.ZERO      # where the hero was a moment ago, to notice being stuck
var _at_t := 0.0
var _slip := 0.0
var _stuck := 0
var _world                   # the map the walk was last settled on

func _init(main) -> void:
	M = main

static func quest(k: String) -> Dictionary:
	if k != "":
		for q in Story.quests():
			if str(q["k"]) == k and not q["d"]:
				return q
	return {}

func start(k: String) -> bool:
	var W = M.world
	if Coop.on or W == null or M.hero.dead or M.moving or W.transit:
		return false
	if not W.fight.is_empty():
		Game.say("正在交手，脱不开身")
		return false
	var q := quest(k)
	if q.is_empty() or str(q["to"]) == "":
		return false
	on = true
	key = k
	held = false
	_world = null
	if W.focused():
		W.toggle_focus()
	if not _aim():
		return false
	Sfx.play("ui")
	return true

func stop(why := "") -> void:
	on = false
	held = false
	dir = Vector3.ZERO
	_dest = {}
	_world = null
	if why != "":
		Game.say(why)

func toggle(k: String) -> void:
	if on:
		stop()
		Sfx.play("ui")
	else:
		start(k)

## the words of the quest line while the hero walks by himself
func line() -> String:
	return "前方有敌人，打完接着走" if held else str(quest(key).get("t", ""))

static func open_road(a: String, b: String) -> bool:
	match a + ">" + b:
		"town>valley": return Game.clue_n() >= 2 or Saga.dusk()
		"marsh>cliff": return Game.flag("shen") != null
	return true

## the maps from a to b in order, a left out; [] when there is no open road (or a is b)
static func route(links: Array, a: String, b: String) -> Array:
	var prev := {a: ""}
	var todo := [a]
	while not todo.is_empty():
		var c: String = todo.pop_front()
		if c == b:
			break
		for l in links:
			var n: String = l[1] if l[0] == c else (l[0] if l[1] == c else "")
			if n != "" and not prev.has(n) and open_road(c, n):
				prev[n] = c
				todo.append(n)
	if a == b or not prev.has(b):
		return []
	var out := [b]
	while prev[out[0]] != a:
		out.push_front(prev[out[0]])
	return out

func way(a: String, b: String) -> Array:
	return route(M.ui.LINKS, a, b)

## where foes of a kind can be met: [area, place], the nearest group first
func _hunt(kind: String) -> Array:
	var W = M.world
	var here: String = M.area.area_id
	if here != "cave":
		var best := Vector3.INF
		for s in W._spawns:
			var ks: Array = (s["ks"] as Array).duplicate()
			if ks.size() >= 3:
				ks.remove_at(1)          # packs run one smaller (world.gd)
			if not s["done"] and not s.has("chief") and kind in ks and (not s.has("cond") or s["cond"].call()):
				if best == Vector3.INF or World._d2(s["pos"], M.hero.global_position) < World._d2(best, M.hero.global_position):
					best = s["pos"]
		if best != Vector3.INF:
			return [here, best]
	var to: Array = ["cave", null]
	var bd := 99
	for h in HAUNTS.get(kind, []):
		var gone: bool = h[3] != "" and Game.flag(h[3]) != null and (h[4] == "*" or str(Game.flag(h[3])) == h[4])
		var n := way(here, h[0]).size()
		if not gone and n > 0 and n < bd:
			bd = n
			to = [h[0], Vector3(h[1], 0, h[2])]
	return to

## Where a quest leads: [area, place | someone's id | "@" + a trigger's key | null]
func goal(q: Dictionary) -> Array:
	return _hunt(str(q["to"]).substr(1)) if str(q["to"]).begins_with("?") else [str(q["to"]), q.get("at")]

## Settle where to walk on this map. False (and stopped) when there is nowhere to go.
func _aim() -> bool:
	var q := quest(key)
	if q.is_empty() or str(q["to"]) == "":
		stop()
		return false
	var to := goal(q)
	var area: GameArea = M.area
	_world = M.world
	_wp_t = 0.0
	_leg = 0.0
	_stuck = 0
	_slip = 0.0
	_at = M.hero.global_position
	_at_t = 0.0
	_dest = {}
	if to[0] != area.area_id:
		var r := way(area.area_id, to[0])
		for g in _world._gates:
			if not r.is_empty() and str(g["to"]) == r[0]:
				_dest = {"pos": g["pos"], "r": 0.0, "gate": true}
				return true
		stop("眼下还过不去")
		return false
	if to[1] is Vector3:
		_dest = {"pos": to[1], "r": 1.5}
		return true
	if to[1] is String:
		var id: String = to[1]
		for t in _world._trigs:
			if "@" + str(t["key"]) == id:
				_dest = {"pos": t["pos"], "r": float(t["r"]), "trig": t}
				return true
		for n in area.npcs:
			if is_instance_valid(n) and n.npc_id == id:
				_dest = {"pos": n.global_position, "r": 2.3, "npc": n}
				return true
	stop("到了")
	return false

func _hot() -> bool:
	var at: Vector3 = M.hero.global_position
	# nobody leaves by a road with foes at his heels (world.gd)
	var reach := 15.0 if _dest.has("gate") and World._d2(_dest["pos"], at) < 4.0 else HOT
	for e in M.world.enemies:
		if is_instance_valid(e) and not e.dead and World._d2(e.global_position, at) - e.hit_radius < reach:
			return true
	return false

## each step of play, before the hero moves
func tick(dt: float) -> void:
	dir = Vector3.ZERO
	if not on:
		return
	var W = M.world
	var hero = M.hero
	if hero.dead or Coop.on or not W.fight.is_empty():
		stop()
		return
	if _hot():
		held = true
		_calm = 0.0
		return
	if held:
		# a breath after the last of them falls
		_calm += dt
		if _calm < 0.7:
			return
		held = false
		_world = null
	if hero._input_vec().length() > 0.2:
		stop()
		return
	if _world != W and not _aim():
		return
	if _dest.has("npc") and not is_instance_valid(_dest["npc"]):
		_world = null
		return
	var at: Vector3 = hero.global_position
	var to: Vector3 = _dest["npc"].global_position if _dest.has("npc") else _dest["pos"]
	if not _dest.has("gate") and World._d2(at, to) < float(_dest["r"]):
		_arrive()
		return
	_leg += dt
	_at_t += dt
	_slip -= dt
	if _at_t >= 0.8:
		if World._d2(_at, at) < 1.0 and not hero.busy():
			_stuck += 1
			_slip = 0.45
		_at = at
		_at_t = 0.0
	if _stuck > 6 or _leg > 60.0:
		stop("这段路得自己走")
		return
	_wp_t -= dt
	if _wp_t <= 0.0:
		_wp_t = 0.12
		_next = W.ways.step(at, to)
	var go: Vector3 = (to if _next == Vector3.INF else _next) - at
	dir = Vector3(go.x, 0, go.z).normalized()
	if _slip > 0.0:
		dir = dir.rotated(Vector3.UP, 1.2 if _stuck % 2 else -1.2)       # round someone standing in the way

func _arrive() -> void:
	var W = M.world
	if _dest.has("npc"):
		W.talk_target = _dest["npc"]
		if M.hero.busy():
			return                # he finishes what he is doing first
		stop()
		M._talk()
	elif _dest.has("trig"):
		var t: Dictionary = _dest["trig"]
		stop()
		if not t.has("cond") or t["cond"].call():
			t["armed"] = false
			W.dialogue.emit(str(t["key"]))
	else:
		stop()

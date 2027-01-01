class_name Guide
extends RefCounted
## 自动寻路: the hero walks to where a quest leads, through as many maps as that takes, and speaks
## to whoever is waiting there. It never fights: with foes close by it stands aside until they are
## dealt with, then walks on. A hand on the stick when nobody is near takes the hero back.

const HOT := 9.0             # foes nearer than this stop the walk
var W                        # main.gd / combat.gd
var on := false
var key := ""                # which quest (the "k" of an entry of G.quests())
var held := false            # waiting for a fight to end
var dir := Vector2.ZERO      # the way to walk now
var _dest: Array = []        # [x, z, what]: what is an npc, a trigger, "gate", or null
var _wp_t := 0.0
var _calm := 0.0
var _leg := 0.0              # seconds walked on this map
var _at := Vector2.ZERO      # where the hero was a moment ago, to notice being stuck
var _at_t := 0.0
var _slip := 0.0
var _stuck := 0
var _area := ""

func _init(world) -> void:
	W = world

static func quest(k: String):
	for q in G.quests():
		if q.get("k", "") == k and not G.truthy(q.get("d")):
			return q
	return null

func start(k: String) -> bool:
	if Coop.on or W.P.dead or W.transit:
		return false
	if W.fight != null:
		G.toast("正在交手，脱不开身", 1.8)
		return false
	var q = quest(k)
	if q == null or not q.has("to"):
		return false
	on = true
	key = k
	held = false
	_area = ""
	W.locked = null
	if not _aim():
		return false
	W.sfx("ui")
	return true

func stop(why := "") -> void:
	on = false
	held = false
	dir = Vector2.ZERO
	_dest = []
	if why != "":
		G.toast(why, 2.2)

func toggle(k: String) -> void:
	if on:
		stop()
		W.sfx("ui")
	else:
		start(k)

## the words of the quest line while the hero walks by himself
func line() -> String:
	if held:
		return "前方有敌人，打完接着走"
	var q = quest(key)
	return str(q.t) if q != null else ""

static func open_exit(area: String, to: String) -> bool:
	var k := area + ".exit." + to
	return not D.has_cond(k) or D.cond(k)

## the maps from a to b in order, a left out; [] when there is no open road (or a is b)
static func route(a: String, b: String) -> Array:
	var prev := {a: ""}
	var Q := [a]
	while not Q.is_empty():
		var c: String = Q.pop_front()
		if c == b:
			break
		for ex in D.AREAS[c].exits:
			if not prev.has(ex.to) and open_exit(c, ex.to):
				prev[ex.to] = c
				Q.append(ex.to)
	if a == b or not prev.has(b):
		return []
	var out := [b]
	while prev[out[0]] != a:
		out.push_front(prev[out[0]])
	return out

## what a group of foes brings: packs of three and more come one smaller (main.gd upd_world)
static func _pack(ks: Array) -> Array:
	var out := ks.duplicate()
	if out.size() >= 3:
		out.remove_at(1)
	return out

## where foes of a kind can be met: [area, [x, z]], the nearest group first. The cave always has some.
func _hunt(kind: String) -> Array:
	var here: String = W.AREA_ID
	var best: Array = []
	var bd := INF
	for s in W.SPAWNS:
		if here != "cave" and not s.done and not s.has("chief") and D.cond(s.ck) and kind in _pack(s.ks):
			var d := Vector2(s.x - W.P.x, s.z - W.P.z).length()
			if d < bd:
				bd = d
				best = [here, [s.x, s.z]]
	if not best.is_empty():
		return best
	bd = INF
	for a in D.AREAS:
		if a == here or a == "cave":
			continue
		var n := route(here, a).size()
		if n == 0 or n >= bd:
			continue
		var L: Array = D.AREAS[a].get("spawns", [])
		for i in L.size():
			if kind in _pack(L[i].ks) and D.cond(D.spawn_key(a, i)):
				bd = n
				best = [a, [L[i].x, L[i].z]]
				break
	return best if not best.is_empty() else ["cave", null]

## Settle where to walk on this map. False (and stopped) when there is nowhere to go.
func _aim() -> bool:
	var q = quest(key)
	if q == null:
		stop()
		return false
	var to: Array = q.to
	if to[0] == "?":
		to = _hunt(to[1])
	_area = W.AREA_ID
	_wp_t = 0.0
	_leg = 0.0
	_stuck = 0
	_slip = 0.0
	_at = Vector2(W.P.x, W.P.z)
	_at_t = 0.0
	if to[0] != W.AREA_ID:
		var r := route(W.AREA_ID, to[0])
		for g in W.GATES:
			if not r.is_empty() and g.to == r[0]:
				_dest = [g.x, g.z, "gate"]
				return true
		stop("眼下还过不去")
		return false
	if to[1] is Array:
		_dest = [to[1][0], to[1][1], null]
		return true
	if to[1] is String:
		var id: String = to[1]
		if id.begins_with("@"):
			for t in W.TRIG:
				if t.key == id.substr(1):
					_dest = [t.x, t.z, t]
					return true
		for n in W.NPCS:
			if n.id == id:
				_dest = [n.x, n.z, n]
				return true
	stop("到了")
	return false

func _hot() -> bool:
	for e in W.EN:
		if not e.dead and not W.is_post(e) and Vector2(e.x - W.P.x, e.z - W.P.z).length() - float(e.rad) < HOT:
			return true
	return false

## each frame of play, before the hero moves
func tick(dt: float) -> void:
	if not on:
		return
	dir = Vector2.ZERO
	if W.P.dead or Coop.on or W.fight != null:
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
		if not _aim():
			return
	if W.hand_vec()[2] > 0.2:
		stop()
		return
	if _area != W.AREA_ID and not _aim():
		return
	var P: Dictionary = W.P
	var d := Vector2(_dest[0] - P.x, _dest[1] - P.z)
	var what = _dest[2]
	if what is Dictionary and what.has("dlg"):
		if d.length() < 2.2:
			stop()
			W.talk_target = what
			W.try_talk()
			return
	elif not (what is String) and d.length() < (float(what.r) if what is Dictionary else 1.5):
		stop()
		if what is Dictionary and D.cond(W.AREA_ID + ".trig." + what.key):
			what.armed = false
			G.U.open_dlg(what.key)
		return
	_leg += dt
	_at_t += dt
	_slip -= dt
	if _at_t >= 0.8:
		if _at.distance_to(Vector2(P.x, P.z)) < 1.0 and not W.busy():
			_stuck += 1
			_slip = 0.45
		_at = Vector2(P.x, P.z)
		_at_t = 0.0
	if _stuck > 6 or _leg > 60.0:
		stop("这段路得自己走")
		return
	_wp_t -= dt
	if _wp_t <= 0.0 or _dest.size() < 4:
		_wp_t = 0.12
		var s = W.ways.step(P.x, P.z, _dest[0], _dest[1])
		_dest.resize(3)
		_dest.append(s if s != null else Vector2(_dest[0], _dest[1]))
	dir = (_dest[3] - Vector2(P.x, P.z)).normalized()
	if _slip > 0.0:
		dir = dir.rotated(1.2 if _stuck % 2 else -1.2)       # round someone standing in the way

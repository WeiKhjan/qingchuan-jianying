extends Node
## Patrols, followers and the 头目 of each map (wilds.gd). No relay needed.
const Gear := preload("res://scripts/gear.gd")
var M: Node
var n := 0
var fails := 0
var n_ok := 0
var maps: Array = []
var area := ""
var ph := 0
var wait := 0
var grp: Dictionary = {}
var more: Dictionary = {}

func ok(c: bool, s: String) -> void:
	print(("ok   " if c else "FAIL ") + s)
	n_ok += 1
	if not c:
		fails += 1

func _ready() -> void:
	M = load("res://main.tscn").instantiate()
	add_child(M)

func _there() -> Array:
	return M.SPAWNS.filter(func(s): return s.has("chief"))

func _bare() -> void:
	for e in M.EN:
		if not e.dead:
			M.kill_enemy(e, true)
	M.EN.clear()

func _to(a: String) -> void:
	M.load_area(a)
	G.S.area = a
	M.TRIG.clear()

func _process(_d: float) -> void:
	n += 1
	if wait > 0:
		wait -= 1
		return
	match ph:
		0:
			if n == 3:
				G.U._start(false)
			if n == 60:
				G.U.close_dlg()
				G.S.f = {"intro": 1}
				ok(Wilds.groups("town", [], true).is_empty() and Wilds.groups("cave", [], true).is_empty(), "the town is at peace, and the cave has its own ways")
				maps = Wilds.MAPS.keys()
				ph = 1
		1:
			if maps.is_empty():
				ph = 5
				return
			area = maps.pop_front()
			_to(area)
			G.S.mhp = 99999
			G.S.hp = 99999.0
			_bare()
			var own: int = D.AREAS[area].get("spawns", []).size()
			var s := _there()
			ok(M.SPAWNS.size() >= own + 3 and s.size() == 1, "%s: %d groups where there were %d, and a 头目" % [area, M.SPAWNS.size(), own])
			if s.is_empty():
				return
			M.SPAWNS = s
			var v := Vector2(s[0].x, s[0].z)
			v -= v.normalized() * 7.0
			M.P.x = v.x
			M.P.z = v.y
			wait = 12
			ph = 2
		2:
			ph = 1
			var e = M.chief
			if e == null:
				ok(false, area + ": he never came")
				return
			var live: int = M.EN.filter(func(o): return not o.dead).size()
			ok(e.elite and e.chief == area and Wilds.chief_name(area) in e.d.n and live == 3 and is_same(G.U.boss_e, e), "%s, %d 气血, with two men and his name on the screen (%s)" % [e.d.n, e.mhp, [live, e.elite, e.chief, G.U.boss_e.d.n if G.U.boss_e else null, M.near]])
			ok(absf(e.mhp - Wilds.CHIEF_HP * (1.0 + (float(G.S.lv) - 1.0) * 0.08) * float(M.diff_of({})[0])) < 12.0, "as tough as the hero can stand (%d at level %d)" % [e.mhp, G.S.lv])
			if area == "bamboo":
				var silver: int = G.S.silver
				var iron := Gear.iron()
				M.kill_enemy(e)
				ok(M.chief == null and G.U.boss_e == null and G.S.silver >= silver + 20 and Gear.iron() >= iron + 6, "his fall pays, and his bar is gone")
				ok(M.LOOT.any(func(o): return o.k == "gear"), "with a piece of gear for certain")
				var soon := false
				for i in Wilds.AWAY - 1:
					_to("bamboo")
					soon = soon or not _there().is_empty()
				_to("bamboo")
				ok(not soon and _there().size() == 1, "he is back after %d maps" % Wilds.AWAY)
		5:
			_to("bamboo")
			_bare()
			grp = M.SPAWNS.filter(func(s): return s.ks == ["bandit", "bandit", "bandit"])[0]
			M.SPAWNS = [grp]
			M.P.x = grp.x + 6.0
			M.P.z = grp.z
			wait = 40
			ph = 6
		6:
			var mobs: Array = grp.mobs
			ok(mobs.size() == 4 and mobs[3].mhp < mobs[1].mhp * 0.6, "three were two: now they are two and two lesser men (%s)" % str(mobs.map(func(e): return e.mhp)))
			for i in Wilds.crowd() - 4:
				M.spawn_enemy("bandit", M.P.x + 4.0, M.P.z)
			more = {"x": M.P.x, "z": M.P.z, "ks": ["bandit", "bandit"], "done": false, "ck": ""}
			M.SPAWNS = [more]
			wait = 5
			ph = 7
		7:
			ok(not more.done, "with %d out, the next group waits" % Wilds.crowd())
			for e in M.EN.slice(0, 6):
				M.kill_enemy(e, true)
			wait = 5
			ph = 8
		8:
			ok(more.done, "and comes when there is room")
			_bare()
			_to("town")
			ph = 9
			wait = 30
		9:
			set_process(false)
			await A.drain()
			print("WILDS %s: %d checks, %d failed" % ["PASSED" if fails == 0 else "FAILED", n_ok, fails])
			get_tree().quit(1 if fails else 0)

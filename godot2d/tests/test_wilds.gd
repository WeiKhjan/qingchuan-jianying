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

## He is not kept off his feet, hits hard, and changes at half his health; and he grows with the hero.
func _stands(e: Dictionary) -> void:
	e.shell = false
	for i in 40:
		if e.guard > 0: break
		M.hit_e(e, e.grit * 0.3, 0, 1, 0, false, {"exact": true})
	ok(e.guard > M.GUARD and e.stun > 0.5, "enough blows break his guard")
	e.stun = 0.0
	e.sg = 0.0
	M.hit_e(e, e.grit * 1.2, 0, 1, 0, false, {"exact": true})
	ok(e.stun <= 0.0, "but not twice in a row: 霸体")
	e.guard = 0.0
	M.hit_e(e, e.grit * 1.2, 0, 1, 0, false, {"exact": true})
	ok(e.stun > 0.5, "until it has passed")
	var top := 0.0
	for x in e.d.atks: top = maxf(top, float(x.get("d", 0)))
	ok(top / M.hero_life() > 0.18, "his heaviest blow takes %d%% of a life" % roundi(100.0 * top / M.hero_life()))
	e.hp = int(e.mhp * 0.49)
	e.hold = 0.0
	e.stun = 0.0
	e.daze = 0.0
	M.upd_enemy(e, 0.016)
	ok(e.stage == 2 and e.d.atks.any(func(x): return x.has("ch")), "at half his health he turns to 连斩")
	e.hp = int(e.mhp * 0.2)
	e.stun = 0.0
	M.upd_enemy(e, 0.016)
	ok(e.stage == 2, "a 头目 has two stages, a boss three")
	var was = G.S.atk
	G.S.atk = was * 4
	var big: float = Wilds.chief_opts("bamboo").hp_mul
	G.S.atk = was
	M.slowT = 0.0
	M.slowS = 1.0
	ok(big > float(Wilds.chief_opts("bamboo").hp_mul) * 2.0, "and he keeps up with a stronger hero")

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
			ok(absf(e.mhp / (M.CHIEF_HP * pow(M.hero_power() / 10.0, M.KEEP_UP) * float(M.diff_of({})[0]) * float(M.MVP[G.diff()][0])) - 1.0) < 0.03, "measured against the hero (%d at level %d)" % [e.mhp, G.S.lv])
			var tys: Array = e.d.atks.map(func(x): return x.ty)
			ok(e.mvp and "slam" in tys and "charge" in tys, "he fights like a boss: %s" % str(tys))
			if area == "bamboo": _stands(e)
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

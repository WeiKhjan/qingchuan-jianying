extends Node
## The third arts made for 门派争锋: each is cast at a foe that just stands there,
## and must wound it and leave its status. No relay needed.
var M: Node
var q: Array = []
var wait := 0
var fails := 0
var foe = null
var hp0 := 0.0
var seen := {}
var until := 0.0
## art -> [where the foe stands (z ahead), status it must leave, game seconds to wait]
const CASES := {
	"xiewei": [5.5, ["poison", "stun"], 1.0], "duanlang": [6.0, ["break"], 1.4], "hengsao": [3.0, ["chill"], 1.2],
	"yunxia": [2.0, [], 3.0], "dubao": [2.5, ["stun"], 1.2], "chuanlin": [3.5, ["break"], 0.7],
	"zuibu": [5.5, ["stun"], 1.6], "huixuan": [5.0, [], 1.8], "binglao": [5.5, ["stun", "chill"], 2.6],
	"jianyu": [8.0, ["chill"], 2.6],
}

func ok(c: bool, s: String) -> void:
	print(("ok   " if c else "FAIL ") + s)
	if not c:
		fails += 1

func _ready() -> void:
	preload("res://scripts/arts.gd").any_weapon = true      # the arts themselves are on trial here
	M = load("res://main.tscn").instantiate()
	add_child(M)
	q.append(func(): G.U._start(false); wait = 60)
	q.append(func(): G.U.close_dlg(); M.load_area("bamboo"); wait = 30)
	q.append(func(): M.COL.clear())      # nothing to stand in the way of a straight line
	q.append(func():
		ok(Pvp.KIT.values().all(func(a): return a.size() == 3 and a.all(func(k): return D.SK.has(k))), "every sect has three arts the game knows")
		var thirds: Array = Pvp.KIT.values().map(func(a): return a[2])
		ok(CASES.keys().all(func(k): return k in thirds), "the arts made for the match are the third of their sects")
		ok(CASES.keys().all(func(k): return D.SK[k].get("pv", false) and D.SECT.has(k) and not (k in D.SECT_ART[D.SECT[k]])), "and are arts of the match only"))
	q.append(func():
		ok(Pvp.ITEMS.all(func(i): return GearStrip.Icons.CELLS.has(i["id"])), "everything in the shop has a picture")
		var strip := GearStrip.new().setup(20.0, 6)
		ok(not strip.show_items([]) and not strip.visible, "nothing bought, nothing shown")
		ok(strip.show_items(["i_atk1", "i_spd"]) and strip.visible and not strip.show_items(["i_atk1", "i_spd"]), "what is bought is shown")
		strip.free()
		ok(Pvp.goods(["i_spd", "junk", "i_atk1", "i_spd"]) == ["i_spd", "i_atk1"] and Pvp.goods(null) == [], "only what the shop sells is taken from another game")
		var pg: Pvp = Coop.I.pv
		var had := pg.bought.duplicate()
		pg.bought.assign(["i_atk1", "i_atk2", "i_hp2", "i_spd"])
		ok(pg.gear_sum() == [[["攻击", 20], ["气血", 160], ["防御", 3]], ["移动加快一成"]], "and adds up: %s" % str(pg.gear_sum()))
		pg.bought.assign(had))
	for k in CASES:
		var kk: String = k
		q.append(func():
			_clear()
			G.S.sk = [kk]
			if not G.S.known.has(kk):
				G.S.known.append(kk)
			G.S.sl[kk] = {"lv": 1, "xp": 0}
			G.S.qi = 999.0
			G.S.mqi = 999
			G.S.mhp = 1000
			G.S.hp = 400.0
			M.P.cd = {}
			M.P.cast = null
			G.U.build_skills()
			M.P.x = 0.0
			M.P.z = -6.0
			M.P.face = 0.0
			foe = M.spawn_enemy("bandit", 0.0, -6.0 + float(CASES[kk][0]))
			foe.hp = 99999.0
			foe.mhp = 99999.0
			foe.stun = 999.0
			hp0 = float(foe.hp)
			seen = {}
			if kk == "dubao":
				M.poison_e(foe, 1.0, 6.0)
			wait = 6)
		q.append(func():
			hp0 = float(foe.hp)
			M.use_skill(0)
			if kk != "chuanlin":
				M.P.face = 0.0          # whatever else is about, the art goes straight at the foe
			ok(M.P.cast != null and M.P.cast.k == kk, kk + " is cast")
			until = M.now + float(CASES[kk][2]))
		q.append(func():
			var lost: float = hp0 - float(foe.hp)
			ok(lost > 0.0, "%s wounds the foe (%d)" % [kk, int(lost)])
			for st in CASES[kk][1]:
				ok(seen.has(st), "%s leaves %s %s" % [kk, st, str(seen.keys())])
			if kk == "yunxia":
				ok(float(G.S.hp) > 400.0, "云霞剑阵 heals its caster (%d)" % int(G.S.hp))
			if kk == "huixuan":
				ok(int(seen.get("_hits", 0)) >= 2, "回旋镖 strikes going out and coming back (%d)" % int(seen.get("_hits", 0)))
			if kk == "jianyu":
				ok(int(seen.get("_hits", 0)) >= 5 and not seen.has("freeze"), "箭雨 falls in volleys and slows without freezing (%d)" % int(seen.get("_hits", 0)))
			if kk == "zuibu":
				ok(int(seen.get("_hits", 0)) >= 2, "醉步连环 lands more than one slam (%d)" % int(seen.get("_hits", 0)))
			if kk == "chuanlin":
				ok(M.P.z > foe.z, "穿林步 carries the hero past the foe (%.1f > %.1f)" % [M.P.z, foe.z])
			if kk == "dubao":
				ok(lost > G.ATK() * 2.0, "万蛊噬心 hits a poisoned foe harder (%d, attack %d)" % [int(lost), int(G.ATK())]))
	q.append(_finish)

func _finish() -> void:
	_clear()
	set_process(false)
	set_physics_process(false)
	await A.drain()
	print("PVP ARTS %s (%d failed)" % ["PASSED" if fails == 0 else "FAILED", fails])
	get_tree().quit(1 if fails else 0)

func _clear() -> void:
	for e in M.EN.duplicate():
		if not e.dead:
			e.hp = 0
			M.kill_enemy(e, true)
	foe = null
	M.fight = null
	if G.U.dl != null:
		G.U.close_dlg()
	M.pending_dlg = null
	if G.U.state != "play":
		G.U.hide_ov()
	M.P.dead = false

var _last := 0.0
func _process(_d: float) -> void:
	if foe != null and not foe.dead:
		for st in foe.fx:
			seen[st] = true
		if float(foe.hp) < _last - 0.5:
			seen["_hits"] = int(seen.get("_hits", 0)) + 1
		_last = float(foe.hp)
		foe.stun = maxf(float(foe.stun), 1.0)
	if wait > 0:
		wait -= 1
		return
	if M.now < until:
		return
	if q.size():
		var c: Callable = q.pop_front()
		c.call()

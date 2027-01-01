extends Node
## 神箭山庄, the bow sect: the tables that list it, the hunter's 出身 and 岳惊弦's lessons,
## the arrows of a plain attack (aim, first-foe stop, the piercing fourth, its burst),
## the three arts with their statuses, 穿云箭's charge and the 借势 fan. No relay needed.
const Icons := preload("res://scripts/combat_icons.gd")
const Arts := preload("res://scripts/arts.gd")
const SEC := "神箭山庄"
var M: Node
var q: Array = []
var wait := 0
var fails := 0
var n_ok := 0
var foes: Array = []
var hp0: Array = []
var hits: Array = []
var seen: Array = []
var _last: Array = []
var until := 0.0

func ok(c: bool, s: String) -> void:
	print(("ok   " if c else "FAIL ") + s)
	n_ok += 1
	if not c:
		fails += 1

func lost(i: int) -> float:
	return float(hp0[i]) - float(foes[i].hp)

func _ready() -> void:
	preload("res://scripts/arts.gd").any_weapon = true      # the arts themselves are on trial here
	M = load("res://main.tscn").instantiate()
	add_child(M)
	q.append(func(): G.U._start(false); wait = 60)
	q.append(_tables)
	q.append(_origin)
	q.append(func(): G.U.close_dlg(); M.load_area("town"); wait = 30)
	q.append(_master)
	q.append(func(): G.U.close_dlg(); M.load_area("bamboo"); wait = 30)
	q.append(_bare)
	_shots()
	_towers()
	_arts()
	q.append(_finish)

## the bamboo grove with nothing to stand in the way of a straight line, and no one coming
func _bare() -> void:
	M.COL.clear()
	M.SPAWNS.clear()
	M.TRIG.clear()

# ---------------------------------------------------------------- where the sect is listed
func _tables() -> void:
	ok(D.WC.has("bow") and D.COMBOS.bow.size() == 4 and D.SKM.has("bow"), "the bow is a weapon class with a four-shot chain")
	var bows := ["w17", "w18", "w19"]
	ok(bows.all(func(id): return D.EQ.has(id) and G.wc_of(id) == "bow"), "three bows in the gear table")
	ok(int(D.EQ.w17.get("atk", 0)) == 0 and int(D.EQ.w18.atk) == 9 and int(D.EQ.w18.price) == 150 and int(D.EQ.w19.atk) == 15, "with the design's numbers")
	ok((Dlg.node("shopHu").o as Array).any(func(o): return str(o.get("go", "")).begins_with("shopHu:") and (Dlg.node(o.go).o as Array).any(func(q): return q.get("go", "") == "buy_w18")), "铁匠阿虎 sells the 铁胎弓")
	var goods := 0
	for shop in Dlg.SHELVES:
		for shelf in Dlg.SHELVES[shop]:
			for id in shelf[1]:
				goods += 1
				ok(D.EQ.has(id) and int(D.EQ[id].get("price", 0)) > 0, "%s is on a shelf, with a price" % id)
	ok(goods >= 30, "the two shops have plenty to choose from (%d)" % goods)
	var had: Dictionary = G.S.eq.duplicate()
	G.S.silver = 1000
	ok(Dlg.node("buy_w20").o[0].go == "shopHu:0" and G.S.inv.has("w20"), "a sword is bought, and the way back is to the same shelf")
	ok(not (Dlg.node("shopHu:0").o as Array).any(func(o): return o.get("go", "") == "buy_w20"), "and it is gone from there")
	G.S.inv.erase("w20")
	G.S.eq = had
	for k in ["w_bow", "lianzhu", "chuanyun", "jianyu"]:
		ok(Icons.CELLS.has(k), "there is a picture for " + k)
	ok(Icons.weapon("bow") == "w_bow" and G.U.item_icon(D.EQ.w17) == "w_bow", "a bow in the bag shows the bow")
	ok(D.SECT_ART[SEC] == ["lianzhu", "chuanyun"] and D.SECT_LV[SEC] == [0, 6], "the sect teaches 连珠箭, then 穿云箭 at level six")
	ok(["lianzhu", "chuanyun", "jianyu"].all(func(k): return D.SK.has(k) and D.SECT[k] == SEC and D.SKCOL.has(k) and D.SKM.has(k) and Arts.ROLE.has(k)), "its three arts are known, coloured and described")
	ok(D.SK.jianyu.get("pv", false) and not ("jianyu" in D.SECT_ART[SEC]) and Pvp.KIT[SEC] == ["lianzhu", "chuanyun", "jianyu"], "箭雨 is the third art, of 门派争锋 only")
	ok("chuanyun" in Arts.CHARGE and Arts.input_tag("chuanyun") == "蓄力", "穿云箭 is a charge art")
	ok(Arts.EMP.has(SEC) and Arts.EMP[SEC][0] == "回马箭" and M.AO.has(SEC) and M.AO[SEC][0] == "白羽雕" and M.AO[SEC][1] == M.AO["华山"][1], "its 借势 is 回马箭, its spirit the 白羽雕 on 华山's hawk")
	ok(M.fx_of("chuanyun") == "break" and M.fx_of("jianyu") == "chill", "穿云箭 breaks armour, 箭雨 slows")
	ok(SEC in Coop.sects() and Coop.sects().size() == 13, "thirteen sects to choose from, this one among them")
	ok(Pvp.ROLE[SEC] == "远射" and Pvp.BOT_K[SEC] == Pvp.BOT_K["唐门"] and Pvp.BOT_WEP[SEC] == "bow" and Pvp.REC[SEC] == ["i_atk1", "i_spd", "i_atk2"], "门派争锋 knows its role, its game-played hero and its shop picks")
	Pvp.ensure_ed()
	ok(Pvp.ED.has("pvbot_" + SEC) and not Pvp.ED["pvbot_" + SEC].atks.is_empty() and Pvp.ED["pvbot_" + SEC].atks.all(func(a): return a.ty in ["wave", "blast"]), "its game-played hero fights from range")
	var lk: Dictionary = SectStage.look_of(SEC)
	ok(lk.get("wep") == "bow" and int(lk.robe) == 0x2f5a3c and int(lk.band) == 0xd6ea70 and SectStage.MOVES.has("bow"), "the sect card shows a green-robed archer drawing a bow")
	ok(D.AREAS.town.npcs.any(func(n): return n.id == "yue" and n.dlg == "yue") and D.has_cond("town.npc.yue.mark"), "岳惊弦 lives in 青川镇 and can be marked")

# ---------------------------------------------------------------- the story
func _origin() -> void:
	ok(Dlg.ORIGIN.has(SEC) and (Dlg.node("origin").o as Array).any(func(o): return o.get("ok", "") == SEC), "the hunter's 出身 is offered")
	Dlg.pick_origin(SEC)
	ok(G.player_look().get("wep") == "bow", "trying it on shows the bow")
	var al0 := int(G.S.al)
	Dlg.take_origin()
	ok(G.has("lianzhu") and G.S.eq.wep == "w17" and G.wc_cur() == "bow" and G.S.inv.has("w0"), "the hunter sets out knowing 连珠箭, bow in hand, sword in the bag")
	ok(int(G.S.al) - al0 == 4, "with a little good name (+%d)" % (int(G.S.al) - al0))
	# back to a hero who has never met the sect, for 岳惊弦
	G.S.known.erase("lianzhu")
	G.S.sk.erase("lianzhu")
	G.S.inv.erase("w17")
	G.S.origin = "无门无派"
	G.equip("w0")

func _master() -> void:
	ok(M.NPCS.any(func(n): return n.id == "yue"), "岳惊弦 stands in 青川镇")
	var yue: Dictionary = M.NPCS.filter(func(n): return n.id == "yue")[0]
	ok(M.NPCS.all(func(n): return Vector2(float(n.x) - float(M.post.x), float(n.z) - float(M.post.z)).length() > 5.5), "nobody stands within reach of the practice post, or the attack button would talk to them")
	G.S.al = 30
	ok(Dlg.yue_price() == 0 and "不收钱" in str(Dlg.node("yue").t), "the upright learn for nothing")
	G.S.al = -30
	ok(Dlg.yue_price() == 160 and "一百六十两" in str(Dlg.node("yue").t), "the wicked pay 160")
	G.S.al = 0
	G.S.silver = 70
	ok(Dlg.yue_price() == 80 and "八十两" in str(Dlg.node("yue").t), "the rest pay 80")
	var o0: Dictionary = Dlg.node("yue").o[0]
	ok(not o0.c.call() and not M.npc_marked(yue), "and cannot learn with 70 两; no mark over him")
	G.S.silver = 100
	ok(o0.c.call() and M.npc_marked(yue), "100 两 is enough, and he is marked")
	o0.f.call()
	var d: Dictionary = Dlg.node(str(o0.go))
	ok(G.has("lianzhu") and G.S.inv.has("w17") and G.S.eq.wep == "w0" and int(G.S.silver) == 20, "he teaches 连珠箭 and hands over the 桑木弓, not yet in hand (%d 两 left)" % int(G.S.silver))
	ok("先看清" in str(d.t), "with his parting word")
	G.S.lv = 5
	ok("六级" in str(Dlg.node("yue").t) and not M.npc_marked(yue), "at level five he says to come back")
	G.S.lv = 6
	d = Dlg.node("yue")
	ok(M.npc_marked(yue) and "穿云箭" in str(d.t), "at level six he is marked again and offers 穿云箭")
	d.o[0].f.call()
	ok(G.has("chuanyun") and G.S.inv.has("w19"), "and gives the art and his own bow 惊弦")
	ok(not ("六级" in str(Dlg.node("yue").t)) and not M.npc_marked(yue), "after which he has only advice")

# ---------------------------------------------------------------- arrows
## the hero at (0, -12) looking down +z with the bow in hand; foes at [x, z ahead] that just stand there
func _stage(at: Array, bow_lv := 1) -> void:
	_clear()
	if not G.S.inv.has("w17"):
		G.S.inv.append("w17")
	G.equip("w17")
	G.S.sl["bow"] = {"lv": bow_lv, "xp": 0}
	G.S.qi = 999.0
	G.S.mqi = 999
	G.S.mhp = 1000
	G.S.hp = 400.0
	D.EQ["t_calm"] = {"s": "acc", "n": "试箭石", "crit": -1.0}       # no 会心, so the numbers can be compared
	G.S.eq.acc = "t_calm"
	M.locked = null
	M.P.cd = {}
	M.P.cast = null
	M.P.charge = null
	M.P.emp = null
	M.P.chain = null             # no 奥义 carried over from the art before
	M.P.ao = null
	M.P.atk = -1
	M.P.lastI = -1
	M.P.x = 0.0
	M.P.z = -12.0
	M.P.face = 0.0
	M.IN.skHeld = {}
	M.PROJ.clear()
	for p in at:
		var e: Dictionary = M.spawn_enemy("bandit", float(p[0]), -12.0 + float(p[1]))
		e.hp = 99999.0
		e.mhp = 99999.0
		e.stun = 999.0
		foes.append(e)
	hp0 = foes.map(func(e): return float(e.hp))
	_last = hp0.duplicate()
	hits = foes.map(func(_e): return 0)
	seen = foes.map(func(_e): return {})

func _mark() -> void:
	hp0 = foes.map(func(e): return float(e.hp))
	hits = foes.map(func(_e): return 0)

func _shots() -> void:
	q.append(func(): _stage([[0, 10]]); wait = 4)
	q.append(func():
		_mark()
		M.start_atk(0)
		until = M.now + 0.12)
	q.append(func():
		ok(M.PROJ.is_empty() and lost(0) == 0.0, "nothing flies before the string is let go")
		ok(M.player_ch.act != null and M.player_ch.act.ty == "draw", "the hero is drawing the bow")
		until = M.now + 0.2)
	q.append(func():
		ok(M.PROJ.size() == 1 and M.PROJ[0].get("arrow", false) and M.PROJ[0].vis.t == "shaft", "the first shot is one arrow in the air")
		ok(lost(0) == 0.0, "which has not reached a foe ten paces off yet")
		until = M.now + 0.6)
	q.append(func():
		ok(lost(0) > 0.0 and hits[0] == 1, "it strikes the distant foe once (%d)" % int(lost(0)))
		ok(M.PROJ.is_empty(), "and stops there"))
	# two foes on one line: a plain arrow stops at the first, the fourth goes through both
	q.append(func(): _stage([[0, 5], [0, 10]]); wait = 4)
	q.append(func(): _mark(); M.start_atk(1); until = M.now + 0.9)
	q.append(func():
		ok(lost(0) > 0.0 and lost(1) == 0.0, "a plain arrow stops at the first foe on its line (%d, %d)" % [int(lost(0)), int(lost(1))])
		_mark()
		M.start_atk(2)
		until = M.now + 0.9)
	q.append(func():
		ok(lost(0) > G.ATK() * 0.6 * 1.6 and lost(1) == 0.0, "the third shot is two arrows, both into the nearer foe (%d, attack %d)" % [int(lost(0)), G.ATK()])
		_mark()
		M.start_atk(3)
		until = M.now + 1.3)
	q.append(func():
		ok(lost(0) > 0.0 and lost(1) > 0.0, "the fourth arrow pierces both (%d, %d)" % [int(lost(0)), int(lost(1))])
		ok(hits[0] == 1 and hits[1] == 1, "each of them once")
		ok(float(foes[1].z) > -1.9, "and throws them back (%.1f)" % float(foes[1].z)))
	# aim: the foe nearest to where he looks comes first, but with only one about he turns to it
	q.append(func(): _stage([[sin(0.35) * 9.0, cos(0.35) * 9.0], [sin(-1.05) * 6.0, cos(-1.05) * 6.0]]); wait = 4)
	q.append(func(): _mark(); M.start_atk(0); until = M.now + 0.8)
	q.append(func():
		ok(lost(0) > 0.0, "the shot turns to the foe he looks at")
		ok(lost(1) == 0.0 and absf(M.P.face - 0.35) < 0.08, "and leaves alone the nearer one well off to the side (facing %.2f)" % M.P.face))
	q.append(func(): _stage([[sin(-1.05) * 6.0, cos(-1.05) * 6.0]]); wait = 4)
	q.append(func(): _mark(); M.start_atk(0); until = M.now + 0.8)
	q.append(func(): ok(lost(0) > 0.0 and absf(M.P.face + 1.05) < 0.1, "a lone foe off to the side is turned to (facing %.2f)" % M.P.face))
	q.append(func(): _stage([[0, -7]]); wait = 4)
	q.append(func(): _mark(); M.start_atk(0); until = M.now + 0.8)
	q.append(func(): ok(lost(0) > 0.0, "and so is one behind him"))
	q.append(func(): _stage([]); wait = 4)
	q.append(func(): _mark(); M.start_atk(0); until = M.now + 0.4)
	q.append(func(): ok(absf(M.P.face) < 0.01, "with nobody about it flies straight"))
	# a foe who walks across the line of fire
	q.append(func(): _stage([[-2.0, 11]]); wait = 4)
	q.append(func(): _mark(); M.start_atk(0); walk = 5.0; until = M.now + 1.0)
	q.append(func(): walk = 0.0; ok(lost(0) > 0.0, "an arrow leans after a foe who walks across"))
	q.append(func(): _stage([[sin(-1.05) * 6.0, cos(-1.05) * 6.0]]); wait = 4)
	q.append(func(): _mark(); M.locked = foes[0]; M.start_atk(0); until = M.now + 0.8)
	q.append(func(): ok(lost(0) > 0.0, "a locked foe is shot at wherever it stands"); M.locked = null)
	# out of reach
	q.append(func(): _stage([[0, 16]]); wait = 4)
	q.append(func(): _mark(); M.start_atk(0); until = M.now + 0.9)
	q.append(func():
		ok(lost(0) == 0.0, "a plain arrow falls short of a foe sixteen paces off")
		_mark(); M.start_atk(3); until = M.now + 1.3)
	q.append(func(): ok(lost(0) > 0.0, "the fourth reaches it"))
	# 第五重: the fourth arrow bursts on its first hit
	q.append(func(): _stage([[0, 6], [1.9, 6]], 5); wait = 4)
	q.append(func(): _mark(); M.start_atk(3); until = M.now + 1.2)
	q.append(func():
		ok(lost(1) > 0.0 and lost(1) < lost(0) * 0.75, "at the fifth level it bursts, half as hard, on the foe beside (%d, %d)" % [int(lost(0)), int(lost(1))]))
	q.append(func(): _stage([[0, 6], [1.9, 6]], 4); wait = 4)
	q.append(func(): _mark(); M.start_atk(3); until = M.now + 1.2)
	q.append(func(): ok(lost(0) > 0.0 and lost(1) == 0.0, "below it the foe beside is untouched"))
	# 借势·回马箭
	q.append(func(): _stage([[0, 8]]); wait = 4)
	q.append(func():
		M.P.emp = {"sect": SEC, "until": M.now + 3.0}
		M.start_atk(0)
		until = M.now + 0.24)
	q.append(func():
		var ar: Array = M.PROJ.filter(func(p): return p.get("arrow", false))
		ok(ar.size() == 3 and M.P.emp == null, "借势·回马箭: the next shot is three arrows (%d)" % ar.size())
		var fs: Array = ar.map(func(p): return atan2(float(p.dx), float(p.dz)))
		fs.sort()
		ok(fs.size() == 3 and fs[2] - fs[0] > 0.3, "in a fan")
		until = M.now + 0.6)
	q.append(func():
		M.start_atk(1)
		until = M.now + 0.24)
	q.append(func(): ok(M.PROJ.filter(func(p): return p.get("arrow", false)).size() == 1, "and only that one"))
	# the practice post
	q.append(func(): G.U.close_dlg(); _clear(); M.load_area("town"); wait = 30)
	q.append(func():
		M.P.x = float(M.post.x) - 7.0
		M.P.z = float(M.post.z)
		M.P.face = PI * 0.5
		M.P.atk = -1
		G.S.f.erase("practice_bow_post")
		M.start_atk(3)
		until = M.now + 1.2)
	q.append(func():
		ok(absf(M.P.face - PI * 0.5) < 0.05 and G.practiced("post"), "the fourth arrow into the practice post counts for 试招")
		M.load_area("bamboo"); wait = 30)
	q.append(_bare)

# ---------------------------------------------------------------- the three arts
func _art(k: String, lv: int, at: Array) -> void:
	_stage(at)
	G.S.sk = [k]
	if not G.S.known.has(k):
		G.S.known.append(k)
	G.S.sl[k] = {"lv": lv, "xp": 0}
	G.U.build_skills()

func _arts() -> void:
	for lv in [1, 5]:
		var want: int = 5 if lv == 1 else 7
		q.append(func(): _art("lianzhu", lv, [[0, 9]]); wait = 4)
		q.append(func():
			_mark()
			M.use_skill(0)
			ok(M.P.cast != null and M.P.cast.k == "lianzhu", "连珠箭 is cast (第%d重)" % lv)
			until = M.now + 1.8)
		q.append(func(): ok(hits[0] == want and lost(0) > 0.0, "连珠箭 lands %d arrows (%d)" % [want, hits[0]]))
	# steered across the field while it goes
	q.append(func(): _art("lianzhu", 1, [[0, 9], [9, 0.5]]); wait = 4)
	q.append(func():
		_mark()
		M.use_skill(0)
		M.IN.jx = 1.0
		M.IN.jy = 0.0
		until = M.now + 1.8)
	q.append(func():
		M.IN.jx = 0.0
		ok(M.P.face > 0.6 and hits[0] < 5, "pushing the stick turns the arrows (facing %.2f, %d on the first foe)" % [M.P.face, hits[0]]))
	q.append(func(): _art("lianzhu", 10, [[0, 5], [0, 10]]); wait = 4)
	q.append(func(): _mark(); M.use_skill(0); until = M.now + 2.0)
	q.append(func():
		ok(hits[0] == 7 and hits[1] == 1, "at the tenth level the last arrow goes through to the foe behind (%d, %d)" % [hits[0], hits[1]]))
	# 穿云箭: tapped, then held
	var tap := [0.0]
	q.append(func(): _art("chuanyun", 1, [[0, 6], [0, 14], [0, 25]]); wait = 4)
	q.append(func():
		_mark()
		M.use_skill(0)
		ok(M.P.charge == null and M.P.cast != null and M.P.cast.k == "chuanyun", "穿云箭 tapped goes at once")
		until = M.now + 1.0)
	q.append(func():
		ok(lost(0) > 0.0 and lost(1) > 0.0, "one arrow through every foe on its line (%d, %d)" % [int(lost(0)), int(lost(1))])
		ok(seen[0].has("break") and seen[1].has("break"), "and leaves them 破甲 %s" % str(seen[0].keys()))
		ok(lost(2) == 0.0, "a tapped arrow stops short of one twenty-five paces off")
		tap[0] = lost(0))
	q.append(func(): _art("chuanyun", 1, [[0, 6], [0, 14], [0, 25]]); wait = 4)
	q.append(func():
		_mark()
		M.IN.skHeld[0] = true
		M.use_skill(0)
		ok(M.P.charge != null and M.P.charge.k == "chuanyun" and M.P.cast == null, "held, it gathers instead")
		until = M.now + 0.6)
	q.append(func():
		ok(lost(0) == 0.0 and M.player_ch.act != null and M.player_ch.act.ty == "draw", "the bow bends while it is held")
		ok(Arts.btn(M, "chuanyun").ring > 0.3, "and its button fills")
		until = M.now + 0.7)
	q.append(func():
		M.IN.skHeld = {}
		until = M.now + 1.2)
	q.append(func():
		ok(lost(0) > tap[0] * 1.3, "a full draw hits harder (%d against %d)" % [int(lost(0)), int(tap[0])])
		ok(lost(2) > 0.0, "and reaches the far foe"))
	q.append(func(): _art("chuanyun", 5, [[0, 6]]); wait = 4)
	q.append(func(): _mark(); M.use_skill(0); until = M.now + 1.2)
	q.append(func(): ok(hits[0] == 2, "at the fifth level the line cuts a second time (%d)" % hits[0]))
	# 箭雨
	q.append(func(): _art("jianyu", 1, [[0, 8], [0, 14]]); wait = 4)
	q.append(func():
		_mark()
		M.use_skill(0)
		ok(M.P.cast != null and M.P.cast.k == "jianyu", "箭雨 is cast")
		until = M.now + 2.6)
	q.append(func():
		ok(hits[0] == 6, "six volleys fall on the foe eight paces ahead (%d)" % hits[0])
		ok(seen[0].has("chill") and not seen[0].has("freeze"), "it is slowed, never frozen %s" % str(seen[0].keys()))
		ok(lost(1) == 0.0, "the foe outside the circle is dry"))
	q.append(func(): _art("jianyu", 1, [[4, 10]]); wait = 4)
	q.append(func(): _mark(); M.locked = foes[0]; M.use_skill(0); until = M.now + 2.6)
	q.append(func(): ok(hits[0] == 6, "on a locked foe near enough it falls on the foe (%d)" % hits[0]); M.locked = null)

func _finish() -> void:
	_clear()
	G.S.eq.acc = "a0"
	D.EQ.erase("t_calm")
	set_process(false)
	set_physics_process(false)
	await A.drain()
	print("BOW %s: %d checks, %d failed" % ["PASSED" if fails == 0 else "FAILED", n_ok, fails])
	get_tree().quit(1 if fails else 0)

func _clear() -> void:
	for e in M.EN.duplicate():
		if not e.dead:
			e.hp = 0
			M.kill_enemy(e, true)
	foes = []
	M.fight = null
	if G.U.dl != null:
		G.U.close_dlg()
	M.pending_dlg = null
	if G.U.state != "play":
		G.U.hide_ov()
	M.P.dead = false

var walk := 0.0                # how fast the first foe walks across
var tower = null

## A 箭楼 of the other side, walls and all, as 门派争锋 puts it up.
func _tower(z: float) -> void:
	_stage([])
	M.COL = M.COL.filter(func(c): return not c.get("st", false))      # the last one's walls
	M.col_c(0.0, -12.0 + z, 1.2)
	Coop.I.pv.W = M
	Coop.I.pv._struct("pvtower", 1 - Coop.I.pv.team, "o", 0.0, -12.0 + z, 1200)
	tower = Coop.I.pv.structs[str(1 - Coop.I.pv.team) + "o"]

func _towers() -> void:
	q.append(func(): _tower(11.0); ok(tower != null and not M.EN.is_empty() and M.in_view(tower), "a tower does not hide itself"); M.start_atk(0); until = M.now + 0.9)
	q.append(func(): ok(float(tower.hp) < 1200.0, "an arrow from eleven paces wounds it (%d)" % int(tower.hp)))
	for wep in ["w0", "b0"]:
		q.append(func(): _tower(2.9); G.equip(wep); M.start_atk(0); until = M.now + 0.8)
		q.append(func(): ok(float(tower.hp) < 1200.0, "a %s in hand wounds it (%d)" % [G.wc_cur(), int(tower.hp)]))
	for k in ["lianzhu", "chuanyun", "jianyu", "arc", "palm", "fly", "tide"]:
		q.append(func():
			_tower(6.0 if k in ["lianzhu", "chuanyun", "jianyu", "fly"] else 3.0)
			G.S.sk = [k]
			if not G.S.known.has(k): G.S.known.append(k)
			G.S.sl[k] = {"lv": 3, "xp": 0}
			G.U.build_skills()
			M.use_skill(0, 1.0)
			until = M.now + 2.2)
		q.append(func(): ok(float(tower.hp) < 1200.0, "%s wounds it (%d)" % [k, int(tower.hp)]))
	q.append(func():
		_tower(8.0)
		var e: Dictionary = M.spawn_enemy("bandit", 0.0, 0.0)
		e.stun = 9.0
		ok(not M.in_view(e), "but one who stands behind it is covered")
		tower.iv = 1.0
		ok(M.hit_e(tower, 50, 0, 0, 1, false, {}) == 0 and float(tower.get("told", 0.0)) > 0.0, "one still guarded says so"); wait = 2)
	q.append(func(): M.COL = M.COL.filter(func(c): return not c.get("st", false)); Coop.I.pv.structs.clear())

func _process(_d: float) -> void:
	if walk != 0.0 and not foes.is_empty():
		foes[0].x += walk * _d
	M.P.combo = 0                # no 气势: the numbers here are compared with each other
	for i in foes.size():
		var e: Dictionary = foes[i]
		if e.dead:
			continue
		for st in e.fx:
			seen[i][st] = true
		if float(e.hp) < float(_last[i]) - 0.5:
			hits[i] += 1
		_last[i] = float(e.hp)
		e.stun = maxf(float(e.stun), 1.0)
	if wait > 0:
		wait -= 1
		return
	if M.now < until:
		return
	if q.size():
		var c: Callable = q.pop_front()
		c.call()

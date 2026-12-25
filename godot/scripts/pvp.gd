class_name Pvp
extends Node
## 门派争锋: two sides of one to three heroes fight along one lane. Each side has two
## 箭楼 and a 大殿; 弟子 march out in waves; the side whose 大殿 falls loses. In the woods
## on either hand lie four camps and, in the north, 守碑剑魄, in every size of match.
##
## It rides on 同道共战's room (coop.gd). The host's game runs every unit that is not
## a player: 弟子, towers, camps and the heroes played by the game. Each game judges
## the blows that land on its own hero. A hero's blow on another player's hero is
## judged by the striker and sent; the one struck may still dodge it.
##
## The 2D game keeps the same rules and the same numbers (godot2d/scripts/pvp.gd).

const MAP := "pvlane"
const TEAM := ["青龙", "赤凤"]
const SNAME := {"o": "外箭楼", "i": "内箭楼", "b": "大殿"}
const TCOL := [Color(0.29, 0.63, 1.0), Color(1.0, 0.35, 0.29)]
const X_OUT := 8.0              # the outer tower, the inner tower, the hall, the spring
const X_IN := 17.0
const X_BASE := 26.0
const X_HOME := 30.5
const TOWER_Z := -3.4           # towers stand beside the lane, not in it
const TOWER_R := 7.5
const HERO_MUL := 0.8           # a hero's blow on a hero
const SIEGE := 0.45             # a hero's blow on a tower or hall
const SIEGE_UNIT := 0.35        # a 弟子's or a game-played hero's
const SIEGE_ALONE := 0.4        # and that again with none of the hero's 弟子 beside it
const SIEGE_FAR := 0.4          # arrows loosed from beyond a tower's reach do this much of their damage to it
const FINAL_T := 900.0          # 决战: from here on the match is driven to its end
const END_T := 1500.0           # 鸣金: a match still undecided is judged as it stands
const MAX_LV := 10
const BOT_HP := [300.0, 110.0]   # a game-played hero: 气血 at the first level and for each level after
const BOT_DMG := [1.1, 0.16]    # and how hard its blows land, of the blows it borrows
const BOT_GEAR := 0.35          # and what ten minutes of the match add to both
## how strong the game-played heroes are, as the host chose: all of the above times k,
## and how many levels behind the other side's best they may come back
const DIFF := [{"n": "入门", "k": 0.75, "gap": 2}, {"n": "好手", "k": 1.0, "gap": 1}, {"n": "高手", "k": 1.3, "gap": 0}]
const KIT_LV := [1, 3, 5]
## the three arts of each sect in a match (the third of nine sects is taught only here)
const KIT := {"武当": ["palm", "liuyun", "chunyang"], "少林": ["fuhu", "bell", "fanyin"], "峨眉": ["fly", "qingying", "hanyue"],
	"血蝎教": ["claw", "xiegou", "xiewei"], "怒涛刀堂": ["tide", "juanchao", "duanlang"], "杨家枪": ["star", "qianxing", "hengsao"],
	"恒山": ["chun", "lian", "yunxia"], "星宿": ["dupalm", "duwu", "dubao"], "华山": ["guajian", "luoyan", "chuanlin"],
	"丐帮": ["lianhua", "pofeng", "zuibu"], "唐门": ["xingyu", "jili", "huixuan"], "昆仑": ["hanfeng", "binghe", "binglao"],
	"神箭山庄": ["lianzhu", "chuanyun", "jianyu"]}
const ROLE := {"武当": "游斗", "少林": "肉盾", "峨眉": "远攻", "血蝎教": "毒斗", "怒涛刀堂": "重刀", "杨家枪": "长枪",
	"恒山": "辅助", "星宿": "毒术", "华山": "刺客", "丐帮": "棍斗", "唐门": "暗器", "昆仑": "控场", "神箭山庄": "远射"}
## whose blows a game-played hero of each sect borrows
const BOT_K := {"武当": "he", "少林": "liaochen", "峨眉": "gu", "血蝎教": "liu", "怒涛刀堂": "huo", "杨家枪": "yang",
	"恒山": "he", "星宿": "liu", "华山": "gu", "丐帮": "ge", "唐门": "tangqi", "昆仑": "nie", "神箭山庄": "tangqi"}
const BOT_WEP := {"武当": "sword", "少林": "staff", "峨眉": "twin", "血蝎教": "claw", "怒涛刀堂": "glaive", "杨家枪": "spear",
	"恒山": "sword", "星宿": "claw", "华山": "sword", "丐帮": "staff", "唐门": "twin", "昆仑": "blade", "神箭山庄": "bow"}
const BOT_NAMES := ["阿青", "石破", "小鱼", "铁心", "云溪", "霜刀"]
const ITEMS := [
	{"id": "i_atk1", "n": "磨剑石", "tx": "攻击 +6", "cost": 180, "atk": 6},
	{"id": "i_atk2", "n": "百炼精钢", "tx": "攻击 +14", "cost": 420, "atk": 14},
	{"id": "i_hp1", "n": "护心镜", "tx": "气血 +70", "cost": 170, "hp": 70},
	{"id": "i_hp2", "n": "金丝软甲", "tx": "气血 +160 · 防御 +3", "cost": 430, "hp": 160, "def": 3},
	{"id": "i_spd", "n": "踏云靴", "tx": "移动加快一成", "cost": 200, "spd": 1.1},
	{"id": "i_cdr", "n": "凝神玉佩", "tx": "招式调息快一成半", "cost": 300, "cdr": 0.85},
	{"id": "i_qi", "n": "聚气丹", "tx": "内力 +50", "cost": 160, "qi": 50},
	{"id": "i_ls", "n": "嗜血符", "tx": "伤敌时回复其一成气血", "cost": 360, "steal": 0.1},
	{"id": "i_rev", "n": "还魂丹", "tx": "倒下后重生快三成", "cost": 340, "rev": 0.7},
	{"id": "i_sge", "n": "破阵令", "tx": "攻打箭楼与大殿重五成", "cost": 520, "sge": 1.5},
	{"id": "i_atk3", "n": "龙泉古剑", "tx": "攻击 +22", "cost": 700, "atk": 22},
	{"id": "i_hp3", "n": "玄铁宝甲", "tx": "气血 +220 · 防御 +4", "cost": 720, "hp": 220, "def": 4},
]
## what each sect is best served by in the shop: marked there for one who does not know yet
const REC := {"武当": ["i_atk1", "i_spd", "i_cdr"], "少林": ["i_hp1", "i_hp2", "i_hp3"], "峨眉": ["i_atk1", "i_cdr", "i_atk2"],
	"血蝎教": ["i_atk1", "i_ls", "i_cdr"], "怒涛刀堂": ["i_atk1", "i_ls", "i_atk2"], "杨家枪": ["i_atk1", "i_hp1", "i_atk2"],
	"恒山": ["i_hp1", "i_cdr", "i_qi"], "星宿": ["i_cdr", "i_qi", "i_atk1"], "华山": ["i_atk1", "i_spd", "i_atk2"],
	"丐帮": ["i_hp1", "i_atk1", "i_ls"], "唐门": ["i_atk1", "i_cdr", "i_spd"], "昆仑": ["i_cdr", "i_qi", "i_hp1"],
	"神箭山庄": ["i_atk1", "i_spd", "i_atk2"]}
const PICK_T := 20.0            # seconds to choose a sect; after that the last one played, or 武当
## what a run of falls without one's own is called, from three on
const STREAK := ["三连斩", "四连斩", "势不可挡", "横扫千军", "天下无双"]
const CAMPS := [[-13, -17], [13, -17], [-13, 17], [13, 17]]
const LORD := [0, -25]
const BUSH := [[0, -10.5, 3.0], [0, 10.5, 3.0], [-15, -10, 2.6], [15, 10, 2.6], [15, -10, 2.6], [-15, 10, 2.6]]
const REW := {"pvm": [16, 12], "pvr": [16, 12], "pvh": [34, 26], "camp": [28, 22], "lord": [120, 100], "struct": [60, 90]}
const ROWS := {
	"pvm": {"n": "弟子", "hp": 44, "sp": 3.4, "xp": 0, "atks": [{"ty": "arc", "r": 2.4, "a": 110, "w": 0.55, "d": 8, "rec": 0.6}]},
	"pvr": {"n": "暗器弟子", "hp": 30, "sp": 3.4, "xp": 0, "atks": [{"ty": "wave", "len": 9, "wd": 1, "w": 0.6, "d": 8, "rec": 0.9, "n": 1}]},
	"pvh": {"n": "护法", "hp": 112, "sp": 3.0, "xp": 0, "armor": 1, "poise": 45, "scale": 1.3,
		"atks": [{"ty": "arc", "r": 2.9, "a": 120, "w": 0.8, "d": 14, "rec": 0.9}, {"ty": "slam", "r": 3.2, "w": 1, "d": 16, "rec": 1.1}]},
}

static var cur: Enemy           # the unit whose blow is being judged (world.gd asks whose it was)

var main                        # main.gd
var co: Coop
var team := 0                   # this hero's side
var n := 1                      # heroes a side
var diff := 1                   # which of DIFF the game-played heroes are
var slots := {}                 # hero number -> {"id", "name", "tm", "bot", "sect", "lv", "k", "d", "xp", "e", "rt"}
var t := 0.0                    # the match clock
var over := false
var win_team := -1
var units: Array = []           # every unit of the match, friend and foe
var structs := {}               # "0o" (side, outer/inner/base) -> the tower or hall
var wave_t := 0.0
var wave_n := 0
var emp := [0, 0]               # strengthened waves each side still has coming
var camp_t := [0.0, 0.0, 0.0, 0.0]
var camp_up := [false, false, false, false]
var _camp_said := false
var lord_t := 180.0
var lord_e: Enemy
var mute := false               # units made here are not announced over the wire
var cdr := 1.0                  # what this hero has bought
var spd := 1.0
var steal := 0.0
var rev := 1.0                  # how much of the wait after a fall is left
var sge := 1.0                  # how much harder this hero's blows fall on a tower or hall
var bought: Array = []
var stat := {"dmg": 0, "cs": 0, "tw": 0, "gold": 0}     # this hero's match: harm to heroes, 弟子 felled, towers broken, silver earned
var blood := false              # the first hero has fallen
var final_on := false           # 决战 has been called
var calls: Array = []           # [title, line, colour] waiting to be shown large (coop_ui.gd)
var lord_left := 180.0          # seconds until 守碑剑魄 stands again (0: it stands)
var fell_by := ""               # who felled this hero last
var _warn_t := -99.0
var _land: Array = []           # bolts in the air: what each will do when it lands
var _lock_e: Enemy              # the tower that has this hero for its mark
var _lock_t := 0.0
var _lock_n: Node3D
var _tw_warn := -99.0           # when this hero was last told a tower has only it to shoot
var watch_id := -1              # the hero of this side being watched while this one is down
var _down_for := 0.0
var _end_t := -1.0              # the match is decided: seconds until the result is shown
var _end_mark: Node3D
var _mark_n: MeshInstance3D     # a bright ring under this hero, so it is found at a glance
var _str_hp := {}
var _str_t := 0.0
var cc := {"stun": 0.0, "imm": 0.0, "slow": 0.0, "brk": 0.0, "dots": []}
var dead_t := 0.0
var recall := -1.0
var last_by := -1
var last_t := -99.0
var _from := -1                 # the hero whose blow is being applied
var buffs := {}                 # "atk" / "regen" -> seconds left
var _think_t := 0.0
var _snap_t := 0.0
var _gold_t := 0.0
var _pick_t := PICK_T
var _ring_t := 0.0
var feed: Array = []            # [text, seconds left] lines of who felled whom
var _live_f := -1

static func ensure_ed() -> void:
	if Game.enemies.has("pvlord"):
		return
	for k in ROWS:
		Game.enemies[k] = ROWS[k].duplicate(true)
	var lord: Dictionary = Game.enemies["jianpo"].duplicate(true)
	lord["atks"] = (lord["atks"] as Array).filter(func(a): return a["ty"] != "summon")
	lord["n"] = "守碑剑魄"
	lord.erase("boss")
	Game.enemies["pvlord"] = lord
	for sec in BOT_K:
		var row: Dictionary = Game.enemies[BOT_K[sec]].duplicate(true)
		row.erase("boss")
		row.erase("float")
		row["atks"] = (row["atks"] as Array).filter(func(a): return a["ty"] in ["arc", "charge", "wave", "blast", "slam"])
		row["n"] = sec
		row["sp"] = 4.6
		row["scale"] = 1.0
		row["armor"] = 1
		row["poise"] = 55
		row["xp"] = 0
		Game.enemies["pvbot_" + sec] = row

## the units still in the world (one that fell is freed once its body has sunk)
func live() -> Array:
	var f := Engine.get_physics_frames() * 2 + (1 if Engine.is_in_physics_frame() else 0)
	if f != _live_f:
		_live_f = f
		units = units.filter(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion())
	return units

static func need(lv: int) -> int:
	return 40 + 35 * lv

static func sgn(tm: int) -> float:
	return -1.0 if tm == 0 else 1.0

static func _d(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

# ---------------------------------------------------------------- the shape of a match
## 决战: from FINAL_T on, towers and halls give way faster by the minute, every wave
## brings a 护法, and the fallen wait longer. A match that has not ended is driven to end.
func final_k() -> float:
	return 1.0 if t < FINAL_T else minf(4.0, 1.25 + 0.25 * floorf((t - FINAL_T) / 60.0))

## how hard this hero's blow falls on a tower or hall of the other side
func siege_k(e: Enemy) -> float:
	var k := SIEGE * sge * final_k()
	if _allies_near(1 - e.tm, e.global_position, TOWER_R + 1.5) == 0:
		k *= SIEGE_ALONE
	var h = Game.world.hero if Game.world else null
	if h and _d(h.global_position, e.global_position) > TOWER_R + 1.0:
		k *= SIEGE_FAR             # an archer has to come within the tower's own reach to hurt it
	return k

## how long a hero of that level lies fallen
func down_time(lv: int) -> float:
	return minf(20.0, 4.0 + 1.6 * lv) * (1.4 if t >= FINAL_T else 1.0)

## what a player has bought by this time, a game-played hero is given: 0 to 1 over ten minutes
func gear_k() -> float:
	return clampf(floorf(t / 30.0) / 20.0, 0.0, 1.0)

func lv_of(id: int) -> int:
	if id == co.my_id:
		return int(Game.state["lv"])
	var sl: Dictionary = slots.get(id, {})
	if co.peers.has(id) and not sl.get("bot", false):
		return int(co.peers[id].get("lv", sl.get("lv", 1)))
	return int(sl.get("lv", 1))

## the highest level among the heroes who are not of side tm
func top_lv(tm: int) -> int:
	var top := 1
	for id in slots:
		if int(slots[id]["tm"]) != tm:
			top = maxi(top, lv_of(id))
	return top

## What felling a hero is worth, as [修为, 银两]: less from one far below or one who
## keeps falling, more from one above, and a purse on the head of one on a run.
func worth(vid: int, vlv: int, klv: int) -> Array:
	var sl: Dictionary = slots.get(vid, {})
	var k := clampf(1.0 + 0.12 * (vlv - klv), 0.5, 1.6) * maxf(0.4, 1.0 - 0.2 * int(sl.get("ds", 0)))
	var purse := mini(150, 30 * maxi(0, int(sl.get("ks", 0)) - 2))
	return [int(round((36 + 10 * vlv) * k)), int(round(60 * k)) + purse]

## a line shown large to every player (coop_ui.gd takes them one at a time)
func call_out(title: String, line: String, col: Color, snd := "") -> void:
	calls.append([title, line, col])
	if calls.size() > 4:
		calls.pop_front()
	if snd != "":
		Sfx.play(snd)

func _side_down(tm: int, also := -1) -> bool:
	var W = Game.world
	for id in slots:
		var sl: Dictionary = slots[id]
		if int(sl["tm"]) != tm or id == also:
			continue
		if sl["bot"]:
			if sl["e"] != null and is_instance_valid(sl["e"]) and not sl["e"].dead:
				return false
		elif id == co.my_id:
			if not W.hero.dead:
				return false
		else:
			var g := co.ghost(id)
			if g != null and not g.dead:
				return false
	return true

## A hero has fallen, in every game: the count, the runs, and what is called out.
## Returns what the fall is worth to the one who struck the last blow.
## where a hero of the match stands, or null when it is down or gone
func _hero_node(id: int) -> Node3D:
	var sl: Dictionary = slots.get(id, {})
	if sl.is_empty():
		return null
	if sl["bot"]:
		var b = sl["e"]
		return b if b != null and is_instance_valid(b) and not b.dead else null
	if id == co.my_id:
		var h = Game.world.hero
		return null if h.dead else h
	var g := co.ghost(id)
	return g if g != null and not g.dead else null

func _hero_fell(vid: int, by: int, vlv: int, at := Vector3.INF) -> Array:
	if not slots.has(vid):
		return [0, 0]
	var v: Dictionary = slots[vid]
	var w := worth(vid, vlv, lv_of(by) if slots.has(by) else vlv)
	var run := int(v["ks"])
	v["d"] += 1
	v["ds"] += 1
	v["ks"] = 0
	var vn := str(v["name"])
	if not slots.has(by):
		_feed("%s 倒下了" % vn)
	else:
		var kl: Dictionary = slots[by]
		kl["k"] += 1
		kl["ks"] += 1
		kl["ds"] = 0
		# those of the same side who stood by had a hand in it
		if at != Vector3.INF:
			for id in slots:
				if id == by or id == vid or int(slots[id]["tm"]) != int(kl["tm"]):
					continue
				var nd := _hero_node(id)
				if nd != null and _d(nd.global_position, at) < 13.0:
					slots[id]["a"] += 1
		var kn := str(kl["name"])
		var col: Color = TCOL[int(kl["tm"])].lightened(0.35)
		_feed("%s 击倒了 %s" % [kn, vn])
		if not blood:
			blood = true
			call_out("第一滴血", "%s 击倒了 %s" % [kn, vn], col, "kill")
		elif run >= 3:
			call_out("终结", "%s 终结了 %s 的连斩，赏银 %d 两" % [kn, vn, int(w[1])], col, "kill")
		elif int(kl["ks"]) >= 3:
			call_out(STREAK[mini(int(kl["ks"]) - 3, STREAK.size() - 1)], "%s 连斩 %d 人" % [kn, int(kl["ks"])], col, "kill")
		elif by == co.my_id:
			call_out("击倒", vn, col)
	if n >= 2 and _side_down(int(v["tm"]), vid):
		call_out("团灭", "%s 全员倒下" % TEAM[int(v["tm"])], TCOL[1 - int(v["tm"])].lightened(0.35), "boom")
	return w

# ---------------------------------------------------------------- before the match
## The host lays out the sides: players where they asked to be if there is room,
## and heroes played by the game in the places left over.
func plan() -> Dictionary:
	var humans := [[co.my_id, co.my_name, co.side]]
	for id in co.peers:
		humans.append([id, str(co.peers[id]["name"]), int(co.peers[id].get("side", -1))])
	humans.sort_custom(func(a, b): return a[0] < b[0])
	var cnt := [0, 0]
	var rows := []
	for h in humans:
		var s: int = h[2]
		if s < 0 or cnt[s] >= n:
			s = 0 if cnt[0] <= cnt[1] else 1
		if cnt[s] >= n:
			s = 1 - s
		if cnt[s] >= n:
			continue                # more players than places: this one only watches
		cnt[s] += 1
		rows.append([h[0], h[1], s, 0, ""])
	var secs: Array = KIT.keys()
	secs.shuffle()
	var bi := 0
	for s in 2:
		while cnt[s] < n:
			cnt[s] += 1
			rows.append([10 + bi, BOT_NAMES[bi % BOT_NAMES.size()], s, 1, secs[bi % secs.size()]])
			bi += 1
	return {"n": n, "sl": rows, "df": diff}

func begin(o: Dictionary) -> void:
	ensure_ed()
	n = int(o.get("n", 1))
	diff = clampi(int(o.get("df", 1)), 0, DIFF.size() - 1)
	slots.clear()
	for r in o.get("sl", []):
		var id := int(r[0])
		slots[id] = {"id": id, "name": str(r[1]), "tm": int(r[2]), "bot": int(r[3]) == 1, "sect": str(r[4]), "lv": 1, "k": 0, "d": 0, "xp": 0, "e": null, "rt": 0.0, "ks": 0, "ds": 0, "a": 0}
	team = int(slots.get(co.my_id, {}).get("tm", 0))
	t = 0.0
	over = false
	win_team = -1
	units.clear()
	structs.clear()
	wave_t = 15.0
	wave_n = 0
	emp = [0, 0]
	camp_t = [20.0, 20.0, 20.0, 20.0]
	camp_up = [false, false, false, false]
	_camp_said = false
	lord_t = 180.0
	lord_e = null
	cdr = 1.0
	spd = 1.0
	steal = 0.0
	rev = 1.0
	sge = 1.0
	bought.clear()
	stat = {"dmg": 0, "cs": 0, "tw": 0, "gold": 0}
	blood = false
	final_on = false
	calls.clear()
	lord_left = 180.0
	_warn_t = -99.0
	_str_hp.clear()
	cc = {"stun": 0.0, "imm": 0.0, "slow": 0.0, "brk": 0.0, "dots": []}
	dead_t = 0.0
	recall = -1.0
	last_by = -1
	last_t = -99.0
	buffs.clear()
	feed.clear()
	_pick_t = PICK_T
	_tw_warn = -99.0
	_land.clear()
	_lock_t = 0.0
	watch_id = -1
	_down_for = 0.0
	_end_t = -1.0
	_think_t = 0.0

func team_of(id: int) -> int:
	return int(slots.get(id, {}).get("tm", -1))

func home(tm: int, i := 0) -> Vector3:
	return Vector3(sgn(tm) * X_HOME, 0.1, (i % 3 - 1) * 1.8)

## coop.gd: the ground is built and the other players' heroes stand on it.
func arena() -> void:
	var W = Game.world
	units.clear()
	structs.clear()
	var mine := 0
	for id in slots:
		if id == co.my_id:
			break
		if team_of(id) == team:
			mine += 1
	var h = W.hero
	h.global_position = home(team, mine)
	h.facing = PI * 0.5 if team == 0 else -PI * 0.5
	h.model.rotation.y = h.facing
	mute = true
	for tm in 2:
		var s := sgn(tm)
		_struct("pvtower", tm, "o", s * X_OUT, TOWER_Z, 1200)
		_struct("pvtower", tm, "i", s * X_IN, TOWER_Z, 1800)
		_struct("pvbase", tm, "b", s * X_BASE, 0.0, 3000)
	for id in co.peers:
		_puppet(id)
	mute = false
	if co.host:
		for id in slots:
			if slots[id]["bot"]:
				_spawn_bot(id)
	_mark_n = MeshInstance3D.new()
	var tr := TorusMesh.new()
	tr.inner_radius = 0.74
	tr.outer_radius = 0.9
	tr.rings = 28
	tr.ring_segments = 4
	_mark_n.mesh = tr
	_mark_n.material_override = Fx.glow(Color(1.0, 0.93, 0.6), 0.85, false)
	_mark_n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark_n.scale.y = 0.12
	W.add_child(_mark_n)
	if main and main.ui:
		main.ui.banner("门派争锋", "%s · %d 对 %d · 攻破对面大殿者胜" % [TEAM[team], n, n])

func _struct(k: String, tm: int, sid: String, x: float, z: float, hp: int) -> void:
	var e: Enemy = spawn(k, x, z, {"uk": "struct", "tm": tm, "mhp": hp, "pv": {"sid": sid}})
	e.nid = 900 + tm * 3 + ["o", "i", "b"].find(sid)
	e.remote = not co.host
	co.ents[e.nid] = e
	structs[str(tm) + sid] = e

## A player of the other side, as something this hero can strike.
func _puppet(id: int) -> void:
	var g := co.ghost(id)
	if g == null or not slots.has(id):
		return
	g.side(team_of(id) != team)
	if team_of(id) != team:
		spawn("pvhero", g.global_position.x, g.global_position.z, {"uk": "hero", "tm": team_of(id), "pv": {"pid": id}})

# ---------------------------------------------------------------- units
func look_of(k: String, tm: int) -> Dictionary:
	if k in ["pvm", "pvr", "pvh"]:
		var c: Color = TCOL[tm]
		return {"robe": c.to_html(false).hex_to_int(), "trim": 0xf0e8d8, "sash": 0x2a2a30, "hair": 0x15110e,
			"wep": "sword" if k == "pvm" else ("twin" if k == "pvr" else "glaive"), "scale": 1.3 if k == "pvh" else 0.92}
	if k.begins_with("pvbot_"):
		var sec := k.substr(6)
		var lk := {"robe": 0x3d6fa8, "trim": 0xeadcbc, "wep": BOT_WEP.get(sec, "sword"), "hair": 0x15110e}
		lk.merge(Looks.SECT_LOOK.get(sec, {}), true)
		return lk
	if k == "pvlord":
		return Game.enemy_looks.get("jianpo", {})
	return Game.enemy_looks.get(k, {})

## Makes a unit: here (the host's, or a tower or a player's hero), or as a copy of the host's.
func spawn(k: String, x: float, z: float, o: Dictionary) -> Enemy:
	var W = Game.world
	var uk := str(o["uk"])
	var tm := int(o["tm"])
	var e: Enemy
	match uk:
		"struct":
			e = PvpStruct.new()
			e.kind = k
			e.d = {"n": "箭楼" if k == "pvtower" else "大殿", "hp": 1, "xp": 0, "atks": []}
		"hero":
			e = PvpPuppet.new()
			e.kind = k
			e.d = {"n": "侠客", "hp": 1, "xp": 0, "atks": []}
		_:
			Game.enemy_looks[k] = look_of(k, tm)
			e = Enemy.make(k, {"dmg_mul": float(o.get("dmg_mul", 1.0)), "pages": 0.0})
	e.uk = uk
	e.tm = tm
	e.ally = tm == team
	e.pv = (o.get("pv", {}) as Dictionary).duplicate()
	if o.has("mhp"):
		e.max_hp = int(o["mhp"])
		e.hp = e.max_hp
	if o.has("nid"):
		e.nid = int(o["nid"])
		e.remote = true
	W.add_child(e)
	e.global_position = Vector3(x, 0.05, z)
	e.rotation.y = PI * 0.5 if tm == 0 else -PI * 0.5
	e.net_pos = e.global_position
	e.net_ry = e.rotation.y
	units.append(e)
	if not e.ally:
		W.enemies.append(e)
	_setup(e)
	if not mute and uk != "struct" and uk != "hero":
		co.spawned(e)
	return e

func _setup(e: Enemy) -> void:
	e.pv["acd"] = 0.6
	e.pv["ac"] = 0
	e.pv["at"] = 0
	e.sgm = maxf(e.sgm, 1.0)
	match e.uk:
		"minion":
			var heavy: bool = e.kind == "pvh"
			e.pv["rng"] = 5.5 if e.kind == "pvr" else 1.5
			e.pv["aspd"] = 1.3 if e.kind == "pvr" else 1.1
			e.pv["pd"] = (22.0 if heavy else (12.0 if e.kind == "pvr" else 9.0)) * float(e.pv.get("mul", 1.0))
		"bot":
			e.pv["rng"] = 1.7
			e.pv["aspd"] = 0.9
			e.pv["mode"] = "push"
			e.pv["base"] = (e.d["atks"] as Array).duplicate(true)
			_bot_level(e, int(e.pv.get("lv", 1)), true)
			var sl: Dictionary = slots.get(int(e.pv.get("sl", -1)), {})
			if not sl.is_empty():
				sl["e"] = e
				e.d["n"] = str(sl["name"])
				_name_tag(e, "%s" % str(sl["name"]))
		"camp", "lord":
			e.pv["rng"] = 2.0
			e.pv["aspd"] = 1.2
			e.pv["pd"] = 14.0
			if e.uk == "lord":
				lord_e = e
				call_out("守碑剑魄", "在北边林中现身 · 降服它的一方，下两波弟子势不可挡", Color(0.85, 0.8, 0.6))
	if e.uk in ["minion", "bot", "camp", "lord"]:
		_mark(e)

## A ring under the feet and a bar over the head, in the colour of the side.
func _mark(e: Enemy) -> void:
	var col: Color = TCOL[e.tm] if e.tm >= 0 else Color(0.85, 0.8, 0.6)
	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.55 * e.sc
	cm.bottom_radius = 0.55 * e.sc
	cm.height = 0.02
	cm.radial_segments = 16
	m.mesh = cm
	m.material_override = Fx.glow(col, 0.45, false)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position.y = 0.03
	e.add_child(m)
	if e.bar_fg:
		e.bar_fg.texture = Enemy.bar_tex("pv%d" % e.tm, col)
		e.bar_bg.visible = true
		e.bar_fg.visible = true
		e.bar_lag.visible = true

func _name_tag(e: Enemy, text: String) -> void:
	var l := Label3D.new()
	l.font = Fx.font()
	l.font_size = 44
	l.pixel_size = 0.006
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 0.85)
	l.modulate = Color(0.75, 0.9, 1.0) if e.ally else Color(1.0, 0.72, 0.66)
	l.position.y = 2.05 * e.sc + 0.62
	l.text = text
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	e.add_child(l)

func _bot_level(e: Enemy, lv: int, fresh := false) -> void:
	e.pv["lv"] = lv
	var g := (1.0 + BOT_GEAR * gear_k()) * float(DIFF[diff]["k"])
	var mh := int(round((BOT_HP[0] + BOT_HP[1] * (lv - 1)) * g))
	var mul := (BOT_DMG[0] + BOT_DMG[1] * (lv - 1)) * g
	e.hp = mh if fresh else mini(mh, e.hp + (mh - e.max_hp))
	e.max_hp = mh
	e.sgm = mh * 0.6
	e.pv["pd"] = (11.0 + 3.5 * (lv - 1)) * g
	var base: Array = e.pv["base"]
	for i in e.d["atks"].size():
		if e.d["atks"][i].has("d"):
			e.d["atks"][i]["d"] = int(round(float(base[i]["d"]) * mul))

## coop.gd: what a match adds to the word that a unit was made.
func sp_extra(e: Enemy, o: Dictionary) -> void:
	o["uk"] = e.uk
	o["tm"] = e.tm
	o["pv"] = e.pv.duplicate()
	(o["pv"] as Dictionary).erase("base")

func rx_spawn(o: Dictionary) -> void:
	var pvd: Dictionary = o.get("pv", {}) if o.get("pv") is Dictionary else {}
	var e := spawn(str(o["k"]), float(o["x"]), float(o["z"]), {"uk": str(o["uk"]), "tm": int(o["tm"]), "pv": pvd, "mhp": int(o["mh"]), "nid": int(o["e"])})
	e.rotation.y = float(o.get("ry", e.rotation.y))
	e.net_ry = e.rotation.y
	co.ents[e.nid] = e

# ---------------------------------------------------------------- every frame, every game
func tick(dt: float) -> void:
	var W = Game.world
	if W == null:
		return
	if over:
		# the hall is seen to fall before the result covers it
		if _end_t > 0.0:
			_end_t -= dt
			if _end_t <= 0.0:
				if main and main.rig:
					main.rig.watch = null
				if _end_mark != null and is_instance_valid(_end_mark):
					_end_mark.queue_free()
				co.run_t = t
				co._over_local(co.won)
		return
	t += dt
	var h = W.hero
	_tick_land(dt)
	_tick_lock(dt, h)
	var st := Game.state
	if co.choosing_sect:
		_pick_t -= dt
		if _pick_t <= 0.0:
			# no choice made: the sect played last, or the plainest one. Never one drawn by lot.
			var last := str(st.get("pvsect", ""))
			co.pick_sect(last if KIT.has(last) else "武当")
	for k in ["stun", "imm", "slow", "brk"]:
		cc[k] = maxf(0.0, float(cc[k]) - dt)
	if float(cc["stun"]) > 0.0 and not h.dead:
		h.stagger = maxf(h.stagger, 0.12)       # held fast: the hero cannot act
	for k in buffs.keys():
		buffs[k] -= dt
		if buffs[k] <= 0.0:
			buffs.erase(k)
			if k == "atk":
				st["atk"] = int(st["atk"]) - 4
	var P: Vector3 = h.global_position
	if _mark_n != null and is_instance_valid(_mark_n):
		_mark_n.visible = not h.dead
		_mark_n.global_position = Vector3(P.x, 0.07, P.z)
		_mark_n.scale = Vector3(1.0, 0.12, 1.0) * (1.0 + 0.06 * sin(t * 4.0))
	if h.dead:
		recall = -1.0
		(cc["dots"] as Array).clear()
		_down_for += dt
		dead_t -= dt
		if dead_t <= 0.0:
			_respawn()
	else:
		_down_for = 0.0
		if watch_id >= 0:
			_watch(-1, null)
		var dots: Array = cc["dots"]
		for i in range(dots.size() - 1, -1, -1):
			var d: Dictionary = dots[i]
			d["t"] -= dt
			d["tk"] -= dt
			if d["tk"] <= 0.0:
				d["tk"] = 0.5
				_from = int(d["by"])
				_direct(float(d["dps"]) * 0.5, Color(0.54, 1.0, 0.29))
				_from = -1
			if d["t"] <= 0.0 or h.dead:
				dots.remove_at(i)
		var hm := home(team)
		if _d(P, hm) < 4.6 and not h.dead:
			st["hp"] = minf(float(st["mhp"]), float(st["hp"]) + float(st["mhp"]) * 0.12 * dt)
			st["qi"] = minf(float(st["mqi"]), float(st["qi"]) + float(st["mqi"]) * 0.15 * dt)
			if int(st["pot"]) < 2:
				st["pot"] = 2               # the spring refills the 金创药
				Game.state_changed.emit()
		if buffs.has("regen"):
			st["hp"] = minf(float(st["mhp"]), float(st["hp"]) + float(st["mhp"]) * 0.02 * dt)
		if _d(P, home(1 - team)) < 5.0 and not h.dead:
			_direct(45.0 * dt, Color(1.0, 0.88, 0.54))        # the other side's spring burns
		if recall >= 0.0 and not h.dead:
			if Vector2(h.velocity.x, h.velocity.z).length() > 0.6 or h.atk >= 0 or not h.cast.is_empty():
				recall = -1.0
			else:
				recall -= dt
				_ring_t -= dt
				if _ring_t <= 0.0:
					_ring_t = 0.5
					Fx.ring(W, P, 1.6 + (4.0 - recall) * 0.3, TCOL[team], 0.4)
				if recall <= 0.0:
					recall = -1.0
					h.global_position = hm
					h.velocity = Vector3.ZERO
					Fx.ring(W, hm, 3.0, TCOL[team], 0.5)
					Sfx.play("lvl")
	_gold_t -= dt
	if _gold_t <= 0.0:
		_gold_t = 1.0
		st["silver"] = int(st["silver"]) + 2
		stat["gold"] += 2
		Game.state_changed.emit()
	if not final_on and t >= FINAL_T:
		final_on = true
		_feed("决战开始")
		call_out("决战", "弟子势大 · 楼殿渐朽 · 倒下后重生更慢", Color(1.0, 0.86, 0.45), "boom")
		W.shake(0.6)
	_str_t -= dt
	if _str_t <= 0.0:
		_str_t = 0.5
		_watch_structs(P)
		if h.dead:
			if n >= 2 and _down_for > 1.5:
				_watch_ally(P)
		else:
			_tower_alone(P)
	for id in co.peers:
		var g := co.ghost(id)
		if g and g.foe:
			g.hid = _hidden_from(g.global_position, P)
			g.visible = not g.hid
	for i in range(feed.size() - 1, -1, -1):
		feed[i][1] -= dt
		if feed[i][1] <= 0.0:
			feed.remove_at(i)

func _watch(id: int, nd: Node3D) -> void:
	watch_id = id
	if main and main.rig:
		main.rig.watch = nd

## Down, with others of this side still standing: the view goes to the nearest of them.
func _watch_ally(P: Vector3) -> void:
	var best: Node3D = null
	var bid := -1
	var bd := INF
	for id in slots:
		if id == co.my_id or int(slots[id]["tm"]) != team:
			continue
		var nd := _hero_node(id)
		if nd == null:
			continue
		var d := _d(nd.global_position, P) - (6.0 if id == watch_id else 0.0)      # it stays with the one it has
		if d < bd:
			bd = d
			bid = id
			best = nd
	if bid != watch_id or best == null:
		_watch(bid, best)

## who this hero is watching while down ("" when no one)
func watching() -> String:
	return str(slots[watch_id]["name"]) if watch_id >= 0 and slots.has(watch_id) else ""

## Under a tower of the other side with nothing of this side for it to shoot: say so, before it costs a life.
func _tower_alone(P: Vector3) -> void:
	if t - _tw_warn < 12.0:
		return
	var tw := _tower_over(1 - team, P)
	if tw == null:
		return
	for u in live():
		if not u.dead and u.tm == team and u.uk in ["minion", "bot"] and _d(u.global_position, tw.global_position) < TOWER_R:
			return
	_tw_warn = t
	Game.say("没有弟子掩护：箭楼只射你一人")
	Sfx.play("clang")

## This side's towers and hall: say so when a hero of the other side is at one and this hero is away.
func _watch_structs(P: Vector3) -> void:
	for sid in ["o", "i", "b"]:
		var s: Enemy = structs.get(str(team) + sid)
		if s == null or not is_instance_valid(s) or s.dead:
			continue
		var was := int(_str_hp.get(sid, s.hp))
		_str_hp[sid] = s.hp
		if s.hp >= was or t - _warn_t < 20.0 or _d(P, s.global_position) < 12.0:
			continue
		var by_hero: bool = sid == "b"
		for u in live():
			if not u.dead and u.tm == 1 - team and u.uk in ["bot", "hero"] and _d(u.global_position, s.global_position) < 9.0:
				by_hero = true
				break
		if by_hero:
			_warn_t = t
			Game.say("我方%s遭袭！" % SNAME[sid])
			Sfx.play("clang")

func in_bush(p: Vector3) -> int:
	for i in BUSH.size():
		if Vector2(p.x - BUSH[i][0], p.z - BUSH[i][1]).length() < BUSH[i][2]:
			return i
	return -1

## is someone at p out of sight of a watcher at w?
func _hidden_from(p: Vector3, w: Vector3) -> bool:
	var b := in_bush(p)
	return b >= 0 and in_bush(w) != b and _d(p, w) > 4.0

func speed_k() -> float:
	return spd * (0.7 if float(cc["slow"]) > 0.0 else 1.0)

func start_recall() -> void:
	var W = Game.world
	if W == null or W.hero.dead or over or recall >= 0.0:
		return
	recall = 4.0
	Game.say("回城中…别动，四息之后回到泉水")

func at_shop() -> bool:
	var W = Game.world
	return W != null and (W.hero.dead or _d(W.hero.global_position, home(team)) < 6.5)

func buy(i: int) -> bool:
	if i < 0 or i >= ITEMS.size():
		return false
	var it: Dictionary = ITEMS[i]
	var st := Game.state
	if it["id"] in bought or int(st["silver"]) < int(it["cost"]) or not at_shop():
		return false
	st["silver"] = int(st["silver"]) - int(it["cost"])
	bought.append(it["id"])
	co._send_me(-1)                 # the others see it in the score table
	st["atk"] = int(st["atk"]) + int(it.get("atk", 0))
	st["bhp"] = int(st["bhp"]) + int(it.get("hp", 0))
	st["bdef"] = int(st.get("bdef", 0)) + int(it.get("def", 0))
	st["bqi"] = int(st["bqi"]) + int(it.get("qi", 0))
	spd *= float(it.get("spd", 1.0))
	cdr *= float(it.get("cdr", 1.0))
	steal += float(it.get("steal", 0.0))
	rev *= float(it.get("rev", 1.0))
	sge *= float(it.get("sge", 1.0))
	Game.recalc()
	st["hp"] = minf(float(st["mhp"]), float(st["hp"]) + float(it.get("hp", 0)))
	Sfx.play("coin")
	Game.say("购得「%s」" % str(it["n"]))
	Game.state_changed.emit()
	return true

# ---------------------------------------------------------------- this hero: sect, levels, harm
## coop.gd: the sect is chosen. The hero starts with its first art.
func picked(sec: String) -> void:
	Game.state["pvsect"] = sec      # remembered: next time it is the one at hand
	Game.learn(str(KIT[sec][0]))
	if slots.has(co.my_id):
		slots[co.my_id]["sect"] = sec

func gain(xp: int, gold: int) -> void:
	var W = Game.world
	var st := Game.state
	var h = W.hero
	st["silver"] = int(st["silver"]) + gold
	stat["gold"] += gold
	# one who has fallen two levels or more behind the other side's best learns faster
	xp = int(round(xp * (1.0 + 0.15 * clampi(top_lv(team) - int(st["lv"]) - 1, 0, 4))))
	if gold > 0 and not h.dead:
		Fx.number(W, h.global_position + Vector3(0, 2.4, 0), "+%d两" % gold, Color(1.0, 0.82, 0.25), 56)
	if int(st["lv"]) >= MAX_LV:
		Game.state_changed.emit()
		return
	st["xp"] = int(st["xp"]) + xp
	var up := false
	while int(st["lv"]) < MAX_LV and int(st["xp"]) >= need(int(st["lv"])):
		st["xp"] = int(st["xp"]) - need(int(st["lv"]))
		st["lv"] = int(st["lv"]) + 1
		st["bhp"] = int(st["bhp"]) + 22
		st["atk"] = int(st["atk"]) + 3
		up = true
	if not up:
		Game.state_changed.emit()
		return
	Game.recalc()
	st["hp"] = minf(float(st["mhp"]), float(st["hp"]) + 40.0)
	var kit: Array = KIT.get(co.sect, [])
	for i in kit.size():
		if int(st["lv"]) >= KIT_LV[i] and not Game.has(str(kit[i])):
			Game.learn(str(kit[i]))
	for k in (st["known"] as Array) + [Game.wc_cur()]:
		st["sl"][k] = {"lv": mini(10, int(st["lv"])), "xp": 0}
	if slots.has(co.my_id):
		slots[co.my_id]["lv"] = int(st["lv"])
	Game.skills_changed.emit()
	Game.state_changed.emit()
	Sfx.play("lvl")
	Game.rose.emit(int(st["lv"]))
	co._send_me(-1)

## world.gd: a unit's blow is about to land on this hero. False: it is a friend's, and does nothing.
func lands() -> bool:
	var c := cur
	if c != null and is_instance_valid(c):
		if c.ally:
			return false
		was_hurt(c)
	else:
		was_hurt(null)
	return true

func was_hurt(src) -> void:
	recall = -1.0
	var by := _from
	if by < 0 and src != null and src.uk == "bot":
		by = int(src.pv.get("sl", -1))
	if by >= 0:
		last_by = by
		last_t = t

## harm that no dodge turns aside (a tower's bolt, poison, the other side's spring)
func _direct(dmg: float, col: Color) -> void:
	var W = Game.world
	var st := Game.state
	var h = W.hero
	if h.dead:
		return
	dmg = dmg * 100.0 / (100.0 + Game.defense() * 5.0) * (1.2 if float(cc["brk"]) > 0.0 else 1.0)
	st["hp"] = float(st["hp"]) - dmg
	if dmg >= 1.0:
		Fx.number(W, h.global_position + Vector3(0, 2.1, 0), str(int(dmg)), Color(1, 0.4, 0.35), 64)
		Fx.burst(W, h.global_position + Vector3(0, 1.0, 0), 6, col, 3.0, 0.4)
	was_hurt(null)
	if float(st["hp"]) <= 0.0:
		h.fall()
		i_fell()
	Game.state_changed.emit()

## hero.gd: this hero is down.
func i_fell() -> void:
	var by := last_by if t - last_t < 10.0 else -1
	dead_t = down_time(int(Game.state["lv"])) * rev
	cc = {"stun": 0.0, "imm": 0.0, "slow": 0.0, "brk": 0.0, "dots": []}
	var at: Vector3 = Game.world.hero.global_position
	var o := {"t": "pk", "by": by, "lv": int(Game.state["lv"]), "x": snappedf(at.x, 0.1), "z": snappedf(at.z, 0.1)}
	co.send(o)
	_rx_pk(co.my_id, o)

func _respawn() -> void:
	var W = Game.world
	co._revive_me()
	var st := Game.state
	st["hp"] = float(st["mhp"])
	st["qi"] = float(st["mqi"])
	W.hero.global_position = home(team)
	W.hero.velocity = Vector3.ZERO
	W.hero.invulnerable = 2.0
	_watch(-1, null)
	last_by = -1
	Game.state_changed.emit()

func _rx_pk(who: int, o: Dictionary) -> void:
	var W = Game.world
	var by := int(o.get("by", -1))
	var w := _hero_fell(who, by, int(o.get("lv", 1)), Vector3(float(o["x"]), 0, float(o["z"])) if o.has("x") else Vector3.INF)
	if who == co.my_id:
		fell_by = str(slots[by]["name"]) if slots.has(by) else ""
	if not slots.has(who) or not slots.has(by):
		return
	var at := Vector3(float(o.get("x", 0.0)), 0, float(o.get("z", 0.0)))
	var tm := team_of(by)
	if by == co.my_id:
		gain(int(w[0]), int(w[1]))
	elif tm == team and who != co.my_id and not W.hero.dead and _d(W.hero.global_position, at) < 13.0:
		gain(int(w[0] * 0.5), int(w[1] * 0.4))      # stood by: a share
	if co.host:
		for id in slots:
			var sl: Dictionary = slots[id]
			var b: Enemy = sl["e"]
			if not sl["bot"] or int(sl["tm"]) != tm or b == null or not is_instance_valid(b) or b.dead:
				continue
			if id == by:
				_bot_gain(id, int(w[0]))
			elif _d(b.global_position, at) < 13.0:
				_bot_gain(id, int(w[0] * 0.5))

func _feed(s: String) -> void:
	feed.append([s, 5.0])
	if feed.size() > 4:
		feed.pop_front()

# ---------------------------------------------------------------- hero against hero
## pvp_puppet.gd: this hero's blow landed on another player's hero.
func struck_hero(pid: int, n_: int, heavy: bool, sk: String) -> void:
	var p: Vector3 = Game.world.hero.global_position
	co.send({"t": "ph", "v": pid, "n": n_, "x": snappedf(p.x, 0.01), "z": snappedf(p.z, 0.01), "hv": heavy, "sk": sk})
	stat["dmg"] += n_
	leech(n_)

## coop.gd: this hero dealt n_ to a unit.
func dealt(e: Enemy, n_: int) -> void:
	if e.uk == "bot":
		stat["dmg"] += n_
	leech(n_)

func leech(n_: int) -> void:
	var W = Game.world
	if steal > 0.0 and W and not W.hero.dead:
		Game.state["hp"] = minf(float(Game.state["mhp"]), float(Game.state["hp"]) + n_ * steal)

func afflict_hero(pid: int, k: String, sec: float, dps: float) -> void:
	if Coop.rx:
		return
	co.send({"t": "pa", "v": pid, "k": k, "s": snappedf(sec, 0.01), "d": snappedf(dps, 0.01)})

func _rx_ph(from: int, o: Dictionary) -> void:
	var W = Game.world
	var v := int(o.get("v", -1))
	if co.host:
		_tower_notice(from, v)
	if v != co.my_id or W.hero.dead:
		return
	_from = from
	cur = null
	W.hurt_hero(float(o["n"]) * HERO_MUL * (1.2 if float(cc["brk"]) > 0.0 else 1.0), Vector3(float(o["x"]), 0, float(o["z"])))
	_from = -1

func _rx_pa(from: int, o: Dictionary) -> void:
	var W = Game.world
	var h = W.hero
	if int(o.get("v", -1)) != co.my_id or h.dead or h.invulnerable > 0.6:
		return
	var k := str(o.get("k", ""))
	var sec := float(o.get("s", 0.0))
	var top: Vector3 = h.global_position + Vector3(0, 2.6, 0)
	match k:
		"freeze", "seal", "stun":
			if float(cc["imm"]) <= 0.0:
				cc["stun"] = clampf(sec * 0.5, 0.4, 1.5)
				cc["imm"] = float(cc["stun"]) + 3.0
				Fx.number(W, top, {"freeze": "冰封", "seal": "封穴", "stun": "眩晕"}[k], Color(0.75, 0.93, 1.0), 72)
				h.stagger = maxf(h.stagger, 0.12)
			else:
				Fx.number(W, top, "抵抗", Color(1.0, 0.95, 0.8), 60)
		"chill":
			cc["slow"] = maxf(float(cc["slow"]), minf(sec, 3.0))
		"break":
			cc["brk"] = maxf(float(cc["brk"]), minf(sec, 4.0))
		"poison", "burn", "bleed":
			if (cc["dots"] as Array).size() < 3:
				cc["dots"].append({"t": minf(sec, 4.0), "dps": float(o.get("d", 0.0)) * 0.35, "tk": 0.5, "by": from})

# ---------------------------------------------------------------- what comes in
func msg(mt: String, from: int, o: Dictionary) -> bool:
	match mt:
		"ph":
			_rx_ph(from, o)
		"pa":
			_rx_pa(from, o)
		"pk":
			_rx_pk(from, o)
		"ts":
			_rx_shot(o)
		"bl":
			var e: Enemy = co.ents.get(int(o.get("e", -1)))
			if e != null and is_instance_valid(e) and not e.dead and e.pv.has("base"):
				_bot_level(e, int(o["lv"]))
				_bot_rose(e)
			if slots.has(int(o.get("sl", -1))):
				slots[int(o["sl"])]["lv"] = int(o["lv"])
		"pvo":
			_over(int(o.get("w", -1)), bool(o.get("tl", false)))
		"emp":
			if int(o.get("tm", -1)) == team:
				gain(120, 100)
			_feed("%s 降服了守碑剑魄，下两波弟子势不可挡" % TEAM[int(o.get("tm", 0))])
		_:
			return false
	return true

func rx_snap(o: Dictionary) -> void:
	t = float(o.get("ck", t))
	lord_left = float(o.get("lt", lord_left))
	for r in o.get("es", []):
		if r.size() < 12:
			continue
		var e: Enemy = co.ents.get(int(r[0]))
		if e == null or not is_instance_valid(e) or e.dead:
			continue
		e.tgid = int(r[8])
		if int(r[10]) != int(e.pv.get("ac", 0)):
			e.pv["ac"] = int(r[10])
			var u: Enemy = co.ents.get(int(r[11]))
			if u != null and is_instance_valid(u):
				_swing_fx(e, u)

## seconds until 守碑剑魄 stands again (0 while it stands)
func lord_in() -> float:
	if lord_e != null and is_instance_valid(lord_e) and not lord_e.dead:
		return 0.0
	return lord_left

func snapshot() -> void:
	lord_left = clampf(lord_t, 0.0, 999.0)
	var es := []
	for e in live():
		if e.dead or e.nid == 0 or e.uk == "hero":
			continue
		es.append([e.nid, snappedf(e.global_position.x, 0.01), snappedf(e.global_position.z, 0.01), snappedf(e.rotation.y, 0.01),
			e.hp, snappedf(e.sg, 0.1), snappedf(e.dazed, 0.05), 1 if e.st == "wind" else 0, e.tgid, e.cur_anim,
			int(e.pv.get("ac", 0)), int(e.pv.get("at", 0))])
	co.send({"t": "s", "es": es, "ck": snappedf(t, 0.1), "lt": int(ceil(lord_left))})

# ---------------------------------------------------------------- a unit falls
## Every game hears of it: who gains from it, and what follows.
func on_die(e: Enemy, by: int) -> void:
	if e.uk == "":
		return
	var W = Game.world
	var h = W.hero
	var at: Vector3 = e.global_position
	var near: bool = not h.dead and _d(h.global_position, at) < 13.0
	var r: Array = REW.get(e.kind, REW.get(e.uk, [0, 0]))
	var share := 1.0                # of the 修为, to one who stood by
	match e.uk:
		"bot":
			var sid := int(e.pv.get("sl", -1))
			var lv := int(e.pv.get("lv", 1))
			r = _hero_fell(sid, by, lv, at)
			share = 0.5
			if slots.has(sid):
				slots[sid]["e"] = null
				slots[sid]["rt"] = down_time(lv)
		"minion":
			if by == co.my_id:
				stat["cs"] += 1
		"struct":
			var sid2 := str(e.pv.get("sid", ""))
			_feed("%s的%s被攻破" % [TEAM[e.tm], SNAME.get(sid2, "箭楼")])
			W.shake(1.0)
			Sfx.play("boom")
			near = true
			if by == co.my_id:
				stat["tw"] += 1
			if sid2 == "b":
				if co.host:
					_finish(1 - e.tm)
			else:
				call_out("破楼" if e.tm != team else "失守", "%s的%s被攻破" % [TEAM[e.tm], SNAME[sid2]], TCOL[1 - e.tm].lightened(0.35))
		"lord":
			lord_e = null
			if co.host:
				lord_t = 180.0
				var tm := team_of(by)
				if tm >= 0:
					emp[tm] += 2
					co.send({"t": "emp", "tm": tm})
					msg("emp", co.my_id, {"tm": tm})
		"camp":
			if by == co.my_id:
				if float(e.pv.get("hz", 0.0)) < 0.0:
					if not buffs.has("atk"):
						Game.state["atk"] = int(Game.state["atk"]) + 4
					buffs["atk"] = 45.0
					Game.say("虎胆：攻击提升，持续四十五息")
				else:
					buffs["regen"] = 45.0
					Game.say("回春：气血缓缓回复，持续四十五息")
	if e.tm != team and e.uk != "lord":
		if by == co.my_id:
			gain(int(r[0]), int(r[1]))
		elif near and (e.uk != "bot" or team_of(by) == team or by < 0):
			gain(int(int(r[0]) * share), int(int(r[1]) * 0.4))
	if co.host:
		for id in slots:
			var sl: Dictionary = slots[id]
			var b: Enemy = sl["e"]
			if not sl["bot"] or b == null or not is_instance_valid(b) or b.dead or int(sl["tm"]) == e.tm:
				continue
			if id == by:
				_bot_gain(id, int(r[0]))
			elif _d(b.global_position, at) < 13.0 or e.uk == "struct":
				_bot_gain(id, int(int(r[0]) * share))

## a game-played hero rose a level: seen by those near it
func _bot_rose(e: Enemy) -> void:
	if e.visible and _d(e.global_position, Game.world.hero.global_position) < 24.0:
		LevelFx.play(e, int(e.pv.get("lv", 1)), false)

func _bot_gain(id: int, xp: int) -> void:
	var sl: Dictionary = slots[id]
	# a game-played hero that has fallen behind the other side's best learns faster
	sl["xp"] += int(round(xp * (1.0 + 0.3 * clampi(top_lv(int(sl["tm"])) - int(sl["lv"]), 0, 4))))
	var up := false
	while int(sl["lv"]) < MAX_LV and int(sl["xp"]) >= need(int(sl["lv"])):
		sl["xp"] -= need(int(sl["lv"]))
		sl["lv"] += 1
		up = true
	var b: Enemy = sl["e"]
	if up and b != null and is_instance_valid(b) and not b.dead:
		_bot_level(b, int(sl["lv"]))
		_bot_rose(b)
		co.send({"t": "bl", "e": b.nid, "lv": int(sl["lv"]), "sl": id})

## the side ahead when time is called: more towers and hall standing, then the sounder hall, then more felled
func _leader() -> int:
	var up := [0, 0]
	var hall := [0.0, 0.0]
	for tm in 2:
		for sid in ["o", "i", "b"]:
			var s: Enemy = structs.get(str(tm) + sid)
			if s != null and is_instance_valid(s) and not s.dead:
				up[tm] += 1
				if sid == "b":
					hall[tm] = float(s.hp) / maxf(1.0, float(s.max_hp))
	if up[0] != up[1]:
		return 0 if up[0] > up[1] else 1
	if absf(hall[0] - hall[1]) > 0.001:
		return 0 if hall[0] > hall[1] else 1
	var sc := score()
	return 0 if sc[0] >= sc[1] else 1

func _finish(w: int, timed := false) -> void:
	co.send({"t": "pvo", "w": w, "tl": timed})
	_over(w, timed)

func _over(w: int, timed := false) -> void:
	if over:
		return
	over = true
	win_team = w
	co.won = w == team
	co.why = ("鸣金收兵 · %s 占了上风" % TEAM[w] if timed else "%s 攻破了对面的大殿" % TEAM[w]) if w >= 0 else ""
	co.run_t = t
	if w < 0:
		co._over_local(co.won)
		return
	# a breath before the result: the fallen hall, and what it means, in every game
	_end_t = 1.2 if timed else 2.6
	var W = Game.world
	var hall: Enemy = structs.get(str(1 - w) + "b")
	if not timed and W and hall != null and is_instance_valid(hall) and main and main.rig:
		_end_mark = Node3D.new()
		W.add_child(_end_mark)
		_end_mark.global_position = hall.global_position
		main.rig.watch = _end_mark
	call_out("大殿告破" if not timed else "鸣金收兵", "%s 胜" % TEAM[w], TCOL[w].lightened(0.35), "boom")

# ---------------------------------------------------------------- the host: waves, camps, towers
func host_tick(dt: float) -> void:
	if over:
		return
	if t >= END_T:
		_finish(_leader(), true)
		return
	_snap_t -= dt
	if _snap_t <= 0.0:
		_snap_t = 1.0 / Coop.SNAP_HZ
		snapshot()
	_think_t -= dt
	if _think_t <= 0.0:
		_think_t = 0.3
		for e in live():
			if not e.dead and not e.uk in ["struct", "hero"]:
				_think(e)
	wave_t -= dt
	if wave_t <= 0.0:
		wave_t = 25.0
		_wave()
	for i in CAMPS.size():
		if camp_up[i]:
			var left := false
			for e in live():
				if not e.dead and e.uk == "camp" and int(e.pv.get("ci", -1)) == i:
					left = true
					break
			if not left:
				camp_up[i] = false
				camp_t[i] = 45.0
		else:
			camp_t[i] -= dt
			if camp_t[i] <= 0.0:
				_camp(i)
				if not _camp_said:
					_camp_said = true
					_feed("山贼出没两边林中，击破可得修为与银两")
					co.send({"t": "said", "s": "山贼出没两边林中，击破可得修为与银两"})
	if lord_e == null or not is_instance_valid(lord_e) or lord_e.dead:
		var was := lord_t
		lord_t -= dt
		if was > 30.0 and lord_t <= 30.0:
			_feed("守碑剑魄半分钟后在北边林中现身")
			co.send({"t": "said", "s": "守碑剑魄半分钟后在北边林中现身"})
		if lord_t <= 0.0:
			lord_t = 9e9
			# one hero alone meets it weaker than a side of two or three does
			spawn("pvlord", LORD[0], LORD[1], {"uk": "lord", "tm": -1, "mhp": 1500 if n == 1 else 1900 + 350 * n, "dmg_mul": 0.65 if n == 1 else 0.8, "pv": {"hx": LORD[0], "hz": LORD[1]}})
			_feed("守碑剑魄在北边林中现身")
			co.send({"t": "said", "s": "守碑剑魄在北边林中现身"})
	for id in slots:
		var sl: Dictionary = slots[id]
		if sl["bot"] and (sl["e"] == null or not is_instance_valid(sl["e"])):
			sl["e"] = null
			sl["rt"] -= dt
			if sl["rt"] <= 0.0:
				_spawn_bot(id)

func _wave() -> void:
	wave_n += 1
	var live := 0
	for e in live():
		if not e.dead and e.uk == "minion":
			live += 1
	if live > 30:
		return
	for tm in 2:
		var late := maxi(0, wave_n - int(FINAL_T / 25.0))      # waves into 决战
		var ks := ["pvm", "pvm", "pvr"]
		if wave_n % 3 == 0 or late > 0:
			ks.append("pvh")
		var mul := 1.0 + 0.07 * (wave_n - 1) + 0.08 * late
		if emp[tm] > 0:
			emp[tm] -= 1
			ks.append("pvh")
			mul *= 1.5
		var s := sgn(tm)
		for i in ks.size():
			var k: String = ks[i]
			var lz: float = [-1.4, 1.4, -2.6, 2.6, 0.7][i % 5]
			var hp := int(round(float(ROWS[k]["hp"]) * 2.5 * mul))
			spawn(k, s * (X_BASE - 3.5) + s * i * 0.9, lz, {"uk": "minion", "tm": tm, "mhp": hp, "dmg_mul": mul, "pv": {"lz": lz, "mul": mul}})

func _camp(i: int) -> void:
	camp_up[i] = true
	var c: Array = CAMPS[i]
	var ks := ["brute", "bandit"]
	for j in ks.size():
		spawn(ks[j], c[0] + (j * 2 - 1) * 1.4, c[1], {"uk": "camp", "tm": -1, "mhp": 240 if j == 0 else 150, "dmg_mul": 0.8,
			"pv": {"ci": i, "hx": c[0] + (j * 2 - 1) * 1.4, "hz": c[1]}})

func _spawn_bot(id: int) -> void:
	var sl: Dictionary = slots[id]
	# it comes back no further behind the other side's best than the chosen strength allows
	var low := top_lv(int(sl["tm"])) - int(DIFF[diff]["gap"])
	if int(sl["lv"]) < low:
		sl["lv"] = low
		sl["xp"] = 0
		co.send({"t": "bl", "e": -1, "lv": int(sl["lv"]), "sl": id})
	var at := home(int(sl["tm"]), id)
	spawn("pvbot_" + str(sl["sect"]), at.x, at.z, {"uk": "bot", "tm": int(sl["tm"]), "mhp": 300,
		"pv": {"sl": id, "lv": int(sl["lv"]), "lz": (id % 3 - 1) * 2.6}})

## the players' heroes of the sides other than tm that are standing, as [id, the hero]
func _heroes(tm: int) -> Array:
	var W = Game.world
	var r := []
	if team != tm and not W.hero.dead and slots.has(co.my_id):
		r.append([co.my_id, W.hero])
	for id in co.peers:
		var g := co.ghost(id)
		if g and not g.dead and slots.has(id) and team_of(id) != tm:
			r.append([id, g])
	return r

func hero_at(id: int) -> Actor:
	if id == co.my_id:
		return Game.world.hero
	return co.ghost(id)

func guarded(e: Enemy) -> bool:
	var tm := str(e.tm)
	match str(e.pv.get("sid", "")):
		"i":
			return structs.has(tm + "o") and is_instance_valid(structs[tm + "o"]) and not structs[tm + "o"].dead
		"b":
			return structs.has(tm + "i") and is_instance_valid(structs[tm + "i"]) and not structs[tm + "i"].dead
	return false

## the standing tower or hall of side tm that covers p, or null
func _tower_over(tm: int, p: Vector3) -> Enemy:
	for sid in ["o", "i", "b"]:
		var s: Enemy = structs.get(str(tm) + sid)
		if s != null and is_instance_valid(s) and not s.dead and _d(s.global_position, p) < TOWER_R + 0.5:
			return s
	return null

func _allies_near(tm: int, p: Vector3, r: float) -> int:
	var c := 0
	for u in live():
		if not u.dead and u.uk == "minion" and u.tm == tm and _d(u.global_position, p) < r:
			c += 1
	return c

## Who a unit goes for: e.tgid a player's hero, or e.ut another unit, or neither.
func _think(e: Enemy) -> void:
	var uk := e.uk
	var tm := e.tm
	var P := e.global_position
	e.tgid = -1
	if e.ut != null and (not is_instance_valid(e.ut) or e.ut.dead):
		e.ut = null
	if uk in ["camp", "lord"]:
		e.ut = null
		var hp3 := Vector3(float(e.pv.get("hx", P.x)), 0, float(e.pv.get("hz", P.z)))
		var bd := 9.0 if uk == "camp" else 11.0
		for h in _heroes(-2):
			var d := _d(h[1].global_position, hp3)
			if d < bd:
				bd = d
				e.tgid = h[0]
		_aim(e)
		return
	if uk == "bot":
		if e.hp < e.max_hp * 0.36:
			e.pv["mode"] = "back"
		elif e.pv["mode"] == "back" and e.hp >= e.max_hp * 0.9:
			e.pv["mode"] = "push"
		if e.pv["mode"] == "back":
			e.ut = null
			_aim(e)
			# out of harm's way it stands four breaths and is home, as a player would
			var safe := e.hp >= int(e.pv.get("hp0", e.hp)) and _d(P, home(tm)) > 9.0
			e.pv["hp0"] = e.hp
			if safe:
				for u in live():
					if not u.dead and u.tm == 1 - tm and u.uk in ["bot", "hero"] and _d(u.global_position, P) < 11.0:
						safe = false
						break
			e.pv["rc"] = float(e.pv.get("rc", 0.0)) + 0.3 if safe else 0.0
			if float(e.pv["rc"]) >= 4.0:
				e.pv["rc"] = 0.0
				e.global_position = home(tm, int(e.pv.get("sl", 0)))
				e.velocity = Vector3.ZERO
				Fx.ring(Game.world, e.global_position, 3.0, TCOL[tm], 0.5)
			elif float(e.pv["rc"]) > 0.0:
				Fx.ring(Game.world, P, 1.6 + float(e.pv["rc"]) * 0.3, TCOL[tm], 0.4)
			return
		e.pv["rc"] = 0.0
	var reach := 9.0 if uk == "bot" else 6.5
	# another unit first
	var bu: Enemy = null
	var bud := reach
	for u in live():
		if u.dead or u.tm == tm or u.tm < 0 or u.uk in ["struct", "hero"]:
			continue
		var d := _d(u.global_position, P)
		if d < bud:
			bud = d
			bu = u
	var bh := -1
	var bhd := reach if uk == "bot" else 5.0
	for h in _heroes(tm):
		var a: Actor = h[1]
		if _hidden_from(a.global_position, P):
			continue
		var d := _d(a.global_position, P)
		if uk == "bot":
			var tw := _tower_over(1 - tm, a.global_position)
			if tw != null and _allies_near(tm, tw.global_position, TOWER_R) == 0:
				continue            # not under their tower without 弟子 to draw its bolts
		if d < bhd:
			bhd = d
			bh = h[0]
	if uk == "bot" and bh >= 0 and (bu == null or bhd < bud + 2.0):
		e.tgid = bh
		e.ut = null
	elif bu != null:
		e.ut = bu
	elif bh >= 0:
		e.tgid = bh
		e.ut = null
	else:
		# a tower or the hall, when nothing else is in the way
		e.ut = null
		for sid in ["o", "i", "b"]:
			var s: Enemy = structs.get(str(1 - tm) + sid)
			if s == null or not is_instance_valid(s) or s.dead or guarded(s):
				continue
			if _d(s.global_position, P) - s.hit_radius < reach:
				if uk != "bot" or _allies_near(tm, s.global_position, TOWER_R) > 0:
					e.ut = s
			break
	_aim(e)

func _aim(e: Enemy) -> void:
	e.target = hero_at(e.tgid) if e.tgid >= 0 else null

## enemy.gd: a unit of the host's that is free to act. The way it walks this frame,
## or null when it is after a player's hero and fights as any foe does.
func drive(e: Enemy, dt: float):
	if e.tgid >= 0 and e.target != null and is_instance_valid(e.target) and not e.target.dead:
		return null
	var sp: float = float(e.d["sp"]) * e.spk
	var P := e.global_position
	var u: Enemy = e.ut
	if u != null and is_instance_valid(u) and not u.dead:
		var dv := u.global_position - P
		dv.y = 0.0
		var d := dv.length()
		e.rotation.y = rotate_toward(e.rotation.y, atan2(dv.x, dv.z), dt * 8.0)
		if d - u.hit_radius - e.hit_radius > float(e.pv["rng"]):
			e._play("Jog_Fwd" if sp > 3.0 else "Walk", 0.2, sp / 4.0)
			return dv / maxf(d, 0.01) * sp
		e.pv["acd"] = float(e.pv["acd"]) - dt
		if float(e.pv["acd"]) <= 0.0:
			e.pv["acd"] = float(e.pv["aspd"])
			_unit_hit(e, u)
		elif float(e.pv["acd"]) < float(e.pv["aspd"]) - 0.6:
			e._play("Sword_Idle", 0.2)
		return Vector3.ZERO
	var goal := P
	match e.uk:
		"minion":
			goal = Vector3(-sgn(e.tm) * X_BASE, 0, float(e.pv.get("lz", 0.0)))
		"camp", "lord":
			goal = Vector3(float(e.pv.get("hx", P.x)), 0, float(e.pv.get("hz", P.z)))
			if _d(goal, P) < 1.0:
				e.hp = mini(e.max_hp, e.hp + int(ceil(e.max_hp * 0.1 * dt)))
		"bot":
			if e.pv["mode"] == "back":
				if float(e.pv.get("rc", 0.0)) > 0.0:
					e._play("Sword_Idle", 0.2)
					return Vector3.ZERO
				goal = home(e.tm)
				sp *= 1.55              # it runs for home, a little faster than a player's sprint
				if _d(goal, P) < 3.5:
					e.hp = mini(e.max_hp, e.hp + int(ceil(e.max_hp * 0.2 * dt)))
			else:
				goal = Vector3(_front(e.tm), 0, float(e.pv.get("lz", 0.0)))
	# a hall stands in the middle of the road: walk round it
	for hs in [-1.0, 1.0]:
		var hx: float = hs * X_BASE
		if (P.x - hx) * (goal.x - hx) < 0.0 and absf(P.x - hx) < 7.0:
			var sd := signf(float(e.pv.get("lz", 0.0)))
			if sd == 0.0:
				sd = 1.0 if e.nid % 2 == 0 else -1.0
			goal = Vector3(hx + signf(goal.x - hx) * 1.5, 0, sd * 4.6)
	goal = _past_towers(P, goal, e.hit_radius)
	var dd := goal - P
	dd.y = 0.0
	if dd.length() > 0.6:
		e.rotation.y = rotate_toward(e.rotation.y, atan2(dd.x, dd.z), dt * 8.0)
		e._play("Jog_Fwd" if sp > 3.0 else "Walk", 0.2, sp / 4.0)
		return dd.normalized() * sp
	e._play("Sword_Idle", 0.2)
	return Vector3.ZERO

## A tower stands beside the road. Where the way to goal runs into one, the way round
## it on the road's side.
func _past_towers(P: Vector3, goal: Vector3, r: float) -> Vector3:
	var g := Vector2(goal.x - P.x, goal.z - P.z)
	var gl := g.length()
	if gl < 0.01:
		return goal
	g /= gl
	for k in structs:
		var s: Enemy = structs[k]
		if s == null or not is_instance_valid(s) or s.dead or s.kind != "pvtower":
			continue
		var c := s.global_position
		var to := Vector2(c.x - P.x, c.z - P.z)
		var along := to.dot(g)
		var clear := 1.25 + r + 0.45
		if along <= 0.0 or along > minf(gl, 6.0) or absf(to.cross(g)) >= clear:
			continue
		return Vector3(c.x, goal.y, c.z + (clear + 0.35) * (1.0 if c.z < 0.0 else -1.0))
	return goal

## how far along the lane a game-played hero of side tm dares to stand
func _front(tm: int) -> float:
	var s := -sgn(tm)                # the way this side marches
	var lead := -INF
	for u in live():
		if not u.dead and u.uk == "minion" and u.tm == tm:
			lead = maxf(lead, u.global_position.x * s)
	if lead > -INF:
		return s * minf(lead - 1.5, X_BASE)
	# no 弟子 of its own on the road: it holds just before its own foremost tower
	for sid in ["o", "i", "b"]:
		var st: Enemy = structs.get(str(tm) + sid)
		if st != null and is_instance_valid(st) and not st.dead:
			return s * (st.global_position.x * s + 3.0)
	return s * -X_BASE

func _unit_hit(e: Enemy, u: Enemy) -> void:
	var W = Game.world
	var dmg: float = float(e.pv["pd"])
	if u.uk == "struct":
		if guarded(u):
			return
		dmg *= (1.6 if e.kind == "pvh" else 1.0) * SIEGE_UNIT * final_k()
	e.pv["ac"] = int(e.pv["ac"]) + 1
	e.pv["at"] = u.nid
	_swing_fx(e, u)
	u.hp -= maxi(1, int(round(dmg)))
	u.struck_show()
	if u.hp <= 0:
		u.last_by = int(e.pv.get("sl", -1)) if e.uk == "bot" else -1
		u.last_sk = ""
		W.kill_enemy(u, true)

func _swing_fx(e: Enemy, u: Enemy) -> void:
	var W = Game.world
	if e.anim and not e.scorp:
		var clip := "Sword_Regular_A" if int(e.pv.get("ac", 0)) % 2 == 0 else "Sword_Regular_B"
		if float(e.pv.get("rng", 1.5)) > 3.0:
			clip = "OverhandThrow"
		if e.anim.has_animation(clip):
			e._replay(clip, 0.05, 1.5)
	if _d(W.hero.global_position, e.global_position) > 26.0:
		return
	var a := e.global_position
	var b := u.global_position
	if float(e.pv.get("rng", 1.5)) > 3.0:
		TowerFx.shoot(W, a + Vector3(0, 1.3, 0), u, TCOL[e.tm] if e.tm >= 0 else Color.WHITE, false)
	else:
		Fx.slash(W, a, atan2(b.x - a.x, b.z - a.z), 1.6, 1.6, Color(1.0, 0.94, 0.78), 0.14, 1.0 * e.sc)
	Fx.burst(W, b + Vector3(0, 1.0, 0), 3, Color(1.0, 0.94, 0.78), 4.0, 0.25)

# ---------------------------------------------------------------- towers and the hall
## pvp_struct.gd, in the host's game: a tower looses a bolt when someone is in reach.
func tower(e: Enemy, dt: float) -> void:
	e.pv["acd"] = float(e.pv.get("acd", 1.0)) - dt
	e.pv["ft"] = float(e.pv.get("ft", 0.0)) - dt
	if float(e.pv["acd"]) > 0.0:
		return
	var tm := e.tm
	var P := e.global_position
	var R := TOWER_R if e.kind == "pvtower" else 6.5
	var tu: Enemy = null
	var th := -1
	if float(e.pv["ft"]) > 0.0:
		var h := hero_at(int(e.pv.get("focus", -1)))
		if h != null and not h.dead and _d(h.global_position, P) < R:
			th = int(e.pv["focus"])
	if th < 0:
		var bd := R
		for u in live():
			if u.dead or u.tm == tm or u.tm < 0 or u.uk in ["struct", "hero"]:
				continue
			var d := _d(u.global_position, P)
			if d < bd:
				bd = d
				tu = u
		if tu == null:
			bd = R
			for h in _heroes(tm):
				var d := _d(h[1].global_position, P)
				if d < bd:
					bd = d
					th = h[0]
	if tu == null and th < 0:
		e.pv["ramp"] = 0
		e.pv["acd"] = 0.2
		return
	e.pv["acd"] = 1.15
	var keep: float = {"o": 1.0, "i": 1.2, "b": 1.5}.get(str(e.pv.get("sid", "o")), 1.0)     # the inner tower and the hall hit harder
	if tu != null:
		e.pv["ramp"] = 0
		co.send({"t": "ts", "e": e.nid, "u": tu.nid})
		TowerFx.shoot(Game.world, _muzzle(e, tu), tu, TCOL[tm])
		# a bolt keeps its bite: more against later waves, and a part of a hero's own 气血.
		# In 决战 the bolts loosed at 弟子 weaken as the towers do.
		_land.append({"t": TowerFx.FLY, "u": tu, "d": int(round(keep * ((52.0 + tu.max_hp * 0.05) if tu.uk == "bot" else 36.0 * (1.0 + 0.04 * (mini(wave_n, int(FINAL_T / 25.0)) - 1)) / final_k())))})
	else:
		var dmg := 34.0 * keep * (1.0 + 0.35 * mini(3, int(e.pv.get("ramp", 0))))
		e.pv["ramp"] = int(e.pv.get("ramp", 0)) + 1
		var o := {"t": "ts", "e": e.nid, "v": th, "n": snappedf(dmg, 0.1), "pc": 0.05 * keep}
		co.send(o)
		_rx_shot(o)

func _rx_shot(o: Dictionary) -> void:
	var e: Enemy = co.ents.get(int(o.get("e", -1)))
	if e == null or not is_instance_valid(e):
		return
	var col: Color = TCOL[e.tm]
	if o.has("u"):
		var u: Enemy = co.ents.get(int(o["u"]))
		if u != null and is_instance_valid(u) and not co.host:
			TowerFx.shoot(Game.world, _muzzle(e, u), u, col)
		return
	var v := int(o.get("v", -1))
	var h := hero_at(v)
	if h == null:
		return
	TowerFx.shoot(Game.world, _muzzle(e, h), h, col)
	if v == co.my_id and not h.dead:
		_land.append({"t": TowerFx.FLY, "n": float(o.get("n", 30.0)), "pc": float(o.get("pc", 0.0)), "col": col})
		_locked(e)

## where a bolt leaves: the side of the tower's upper floor that faces its mark
func _muzzle(e: Enemy, mark: Node3D) -> Vector3:
	var to := mark.global_position - e.global_position
	to.y = 0.0
	return e.global_position + to.normalized() * 1.3 + Vector3(0, 4.3, 0)

## the bolts in the air come to their marks
func _tick_land(dt: float) -> void:
	for i in range(_land.size() - 1, -1, -1):
		var b: Dictionary = _land[i]
		b["t"] -= dt
		if b["t"] > 0.0:
			continue
		_land.remove_at(i)
		if not b.has("d"):
			if not Game.world.hero.dead:
				Sfx.play("hurt")
				_direct(float(b["n"]) + float(Game.state["mhp"]) * float(b["pc"]), b["col"])
			continue
		if not is_instance_valid(b["u"]):
			continue
		var u: Enemy = b["u"]
		if u.dead:
			continue
		u.hp -= int(b["d"])
		u.struck_show()
		if u.hp <= 0:
			u.last_by = -1
			u.last_sk = ""
			Game.world.kill_enemy(u, true)

## A tower has this hero for its mark: a red thread from it, and a ring that closes underfoot,
## until it turns to something else.
func _locked(e: Enemy) -> void:
	_lock_e = e
	_lock_t = 1.5

func _tick_lock(dt: float, h) -> void:
	_lock_t -= dt
	var on: bool = _lock_t > 0.0 and not h.dead and _lock_e != null and is_instance_valid(_lock_e) and not _lock_e.dead \
		and _d(_lock_e.global_position, h.global_position) < TOWER_R + 0.6
	if on and (_lock_n == null or not is_instance_valid(_lock_n)):
		_lock_n = Node3D.new()
		Game.world.add_child(_lock_n)
		var line := MeshInstance3D.new()
		line.name = "Thread"
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 0.05, 1.0)
		line.mesh = bm
		var ring := MeshInstance3D.new()
		ring.name = "Ring"
		ring.mesh = Fx.sector(0.9, 1.0, PI, 40)
		for m in [line, ring]:
			m.material_override = Fx.glow(Color(1.0, 0.2, 0.12), 0.75, false)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_lock_n.add_child(m)
	if _lock_n == null or not is_instance_valid(_lock_n):
		return
	_lock_n.visible = on
	if not on:
		return
	var a := _muzzle(_lock_e, h)
	var b: Vector3 = h.global_position + Vector3(0, 1.0, 0)
	var line: MeshInstance3D = _lock_n.get_node("Thread")
	line.global_transform = Transform3D(Basis.looking_at(b - a, Vector3.UP).scaled_local(Vector3(1, 1, (b - a).length())), (a + b) * 0.5)
	var ring: MeshInstance3D = _lock_n.get_node("Ring")
	ring.global_position = Vector3(h.global_position.x, 0.12, h.global_position.z)
	ring.scale = Vector3.ONE * lerpf(1.0, 1.9, clampf((_lock_t - 0.35) / 1.15, 0.0, 1.0))

## the host: a hero struck another under a tower, and the tower turns on the striker
func _tower_notice(from: int, v: int) -> void:
	var a := hero_at(from)
	var b := hero_at(v)
	if a == null or b == null:
		return
	var s := _tower_over(team_of(v), b.global_position)
	if s != null and _d(a.global_position, s.global_position) < TOWER_R:
		s.pv["focus"] = from
		s.pv["ft"] = 4.0

# ---------------------------------------------------------------- the table of the fight
## what another player says they have bought: only things the shop sells, each once
static func goods(a) -> Array:
	var r := []
	if a is Array:
		for it in ITEMS:
			if it["id"] in a:
				r.append(it["id"])
		r.sort_custom(func(x, y): return a.find(x) < a.find(y))
	return r

## rows for the score table: [name, sect, level, felled, fallen, side, mine, helped to fell, bought]
func table() -> Array:
	var r := []
	for id in slots:
		var sl: Dictionary = slots[id]
		var sec := str(sl["sect"])
		var lv := int(sl["lv"])
		# a hero the game plays buys nothing: it grows with time
		var has: Array = [] if sl["bot"] else sl.get("gear", [])
		if id == co.my_id:
			has = bought.duplicate()
			sec = co.sect
			lv = int(Game.state["lv"])
		elif co.peers.has(id):
			sec = str(co.peers[id].get("sect", sec))
			lv = int(co.peers[id].get("lv", lv))
		r.append([str(sl["name"]) + ("（托管）" if sl["bot"] else ""), sec, lv, int(sl["k"]), int(sl["d"]), int(sl["tm"]), id == co.my_id, int(sl.get("a", 0)), has])
	r.sort_custom(func(a, b): return a[5] < b[5] if a[5] != b[5] else a[3] > b[3])
	return r

## the hero the match belonged to: of the side that won, the one who felled most for the fewest falls
func best() -> Array:
	var top := []
	var bs := -INF
	for r in table():
		if int(r[5]) != win_team:
			continue
		var v := float(r[3]) * 2.0 + float(r[7]) - float(r[4]) + float(r[2]) * 0.1
		if v > bs:
			bs = v
			top = r
	return top

## what this hero's purchases add up to: the figures as [name, total], then the effects told in words
func gear_sum() -> Array:
	var fig := []
	for r in [["atk", "攻击"], ["hp", "气血"], ["def", "防御"], ["qi", "内力"]]:
		var n_ := 0
		for it in ITEMS:
			if it["id"] in bought:
				n_ += int(it.get(r[0], 0))
		if n_ > 0:
			fig.append([r[1], n_])
	var words := []
	for it in ITEMS:
		if it["id"] in bought and not (it.has("atk") or it.has("hp") or it.has("qi")):
			words.append(it["tx"])
	return [fig, words]

## is there something in the shop this hero has the silver for?
func can_afford() -> bool:
	var sv := int(Game.state["silver"])
	for it in ITEMS:
		if not (it["id"] in bought) and sv >= int(it["cost"]):
			return true
	return false

func score() -> Array:
	var s := [0, 0]
	for id in slots:
		s[int(slots[id]["tm"])] += int(slots[id]["k"])
	return s

## a player left: the game plays their hero from here on
func left(id: int) -> void:
	for e in live():
		if is_instance_valid(e) and e.uk == "hero" and int(e.pv.get("pid", -1)) == id:
			e.queue_free()
	if not slots.has(id) or over:
		return
	var sl: Dictionary = slots[id]
	if sl["bot"]:
		return
	sl["bot"] = true
	if str(sl["sect"]) == "":
		sl["sect"] = "武当"
	sl["e"] = null
	sl["rt"] = 3.0

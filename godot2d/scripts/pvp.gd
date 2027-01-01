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
## The 3D game keeps the same rules and the same numbers (godot/scripts/pvp.gd).

const MAP := "pvlane"
const Struct := preload("res://scripts/pvp_struct.gd")
const AREA := {"name": "争锋台", "sub": "两派对垒 · 破其大殿者胜", "ground": 0x8a9a6a, "edge": 0x6a7a52, "sky": [0x9ab8d8, 0xf0e6c8], "fog": 0xe0e8d8,
	"mode": "gong", "root": 261.6, "hemi": 0.85, "sun": 0.9, "start": [0, 0], "exits": []}
const TEAM := ["青龙", "赤凤"]
const SNAME := {"o": "外箭楼", "i": "内箭楼", "b": "大殿"}
const TCOL := [0x4aa0ff, 0xff5a4a]
const X_OUT := 8.0              # the outer tower, the inner tower, the hall, the spring
const X_IN := 17.0
const X_BASE := 26.0
const X_HOME := 30.5
const TOWER_Z := -3.4           # towers stand beside the lane, not in it
const TOWER_R := 7.5
const HERO_MUL := 0.8           # a hero's blow on a hero
const SIEGE := 0.55             # a hero's blow on a tower or hall
const SIEGE_UNIT := 0.35        # a 弟子's or a game-played hero's
const SIEGE_ALONE := 0.6        # and that again with none of the hero's 弟子 beside it
const SIEGE_FAR := 0.7          # arrows loosed from beyond a tower's reach do this much of their damage to it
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
## the three arts of each sect in a match (nine sects teach two in the story; their third is made for the match)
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
## what a run of falls without one's own is called, from three on
const STREAK := ["三连斩", "四连斩", "势不可挡", "横扫千军", "天下无双"]
const FLY := 0.3                # seconds a tower's bolt is in the air
const CAMPS := [[-13, -17], [13, -17], [-13, 17], [13, 17]]
const LORD := [0, -25]
const BUSH := [[0, -10.5, 3.0], [0, 10.5, 3.0], [-15, -10, 2.6], [15, 10, 2.6], [15, -10, 2.6], [-15, 10, 2.6]]
const REW := {"pvm": [16, 12], "pvr": [16, 12], "pvh": [34, 26], "camp": [28, 22], "lord": [120, 100], "struct": [60, 90]}
const U := 16.0
## what each sect is best served by in the shop: marked there for one who does not know yet
const REC := {"武当": ["i_atk1", "i_spd", "i_cdr"], "少林": ["i_hp1", "i_hp2", "i_hp3"], "峨眉": ["i_atk1", "i_cdr", "i_atk2"],
	"血蝎教": ["i_atk1", "i_ls", "i_cdr"], "怒涛刀堂": ["i_atk1", "i_ls", "i_atk2"], "杨家枪": ["i_atk1", "i_hp1", "i_atk2"],
	"恒山": ["i_hp1", "i_cdr", "i_qi"], "星宿": ["i_cdr", "i_qi", "i_atk1"], "华山": ["i_atk1", "i_spd", "i_atk2"],
	"丐帮": ["i_hp1", "i_atk1", "i_ls"], "唐门": ["i_atk1", "i_cdr", "i_spd"], "昆仑": ["i_cdr", "i_qi", "i_hp1"],
	"神箭山庄": ["i_atk1", "i_spd", "i_atk2"]}
const PICK_T := 20.0            # seconds to choose a sect; after that the last one played, or 武当
const VIEW_Z := [0.95, 0.8, 0.68]       # how large the field is drawn: near, middle, far
const VIEW_N := ["近", "中", "远"]

static var ED := {
	"pvm": {"n": "弟子", "hp": 44, "sp": 3.4, "xp": 0, "atks": [{"ty": "arc", "r": 2.4, "a": 110, "w": 0.55, "d": 8, "rec": 0.6}]},
	"pvr": {"n": "暗器弟子", "hp": 30, "sp": 3.4, "xp": 0, "atks": [{"ty": "wave", "len": 9, "wd": 1, "w": 0.6, "d": 8, "rec": 0.9, "n": 1}]},
	"pvh": {"n": "护法", "hp": 112, "sp": 3.0, "xp": 0, "armor": 1, "poise": 45, "scale": 1.3,
		"atks": [{"ty": "arc", "r": 2.9, "a": 120, "w": 0.8, "d": 14, "rec": 0.9}, {"ty": "slam", "r": 3.2, "w": 1, "d": 16, "rec": 1.1}]},
	"pvtower": {"n": "箭楼", "hp": 480, "sp": 0, "xp": 0, "struct": "tower", "scale": 2.6, "atks": []},
	"pvbase": {"n": "大殿", "hp": 960, "sp": 0, "xp": 0, "struct": "base", "scale": 4.2, "atks": []},
	"pvhero": {"n": "侠客", "hp": 100, "sp": 0, "xp": 0, "atks": []},
}

var W                           # main.gd
var co: Coop
var team := 0                   # this hero's side
var n := 1                      # heroes a side
var diff := 1                   # which of DIFF the game-played heroes are
var slots := {}                 # hero number -> {"id", "name", "tm", "bot", "sect", "lv", "k", "d", "xp", "e", "rt"}
var t := 0.0                    # the match clock
var over := false
var win_team := -1
var structs := {}               # "0o" (side, outer/inner/base) -> the unit
var wave_t := 0.0
var wave_n := 0
var emp := [0, 0]               # strengthened waves each side still has coming
var camp_t := [0.0, 0.0, 0.0, 0.0]
var camp_up := [false, false, false, false]
var _camp_said := false
var _land: Array = []           # bolts in the air: what each will do when it lands
var lord_t := 180.0
var lord_e = null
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
var calls: Array = []           # [title, line, colour] waiting to be shown large (pvp_ui.gd)
var lord_left := 180.0          # seconds until 守碑剑魄 stands again (0: it stands)
var fell_by := ""               # who felled this hero last
var _warn_t := -99.0
var _tw_warn := -99.0           # when this hero was last told a tower has only it to shoot
var watch_id := -1              # the hero of this side being watched while this one is down
var _down_for := 0.0
var _end_t := -1.0              # the match is decided: seconds until the result is shown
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
var feed: Array = []            # [text, time] lines of who felled whom

static func ensure_ed() -> void:
	if ED.has("pvlord"):
		return
	var lord: Dictionary = D.ED["jianpo"].duplicate(true)
	lord.atks = lord.atks.filter(func(a): return a.ty != "summon")
	lord.n = "守碑剑魄"
	ED["pvlord"] = lord
	for sec in BOT_K:
		var row: Dictionary = D.ED[BOT_K[sec]].duplicate(true)
		row.erase("boss")
		row.erase("float")
		row.atks = row.atks.filter(func(a): return a.ty in ["arc", "charge", "wave", "blast", "slam"])
		if BOT_WEP.get(sec, "") == "bow":
			row.atks = row.atks.filter(func(a): return a.ty in ["wave", "blast"])     # an archer keeps to its ranged blows
		row.n = sec
		row.sp = 4.6
		row.scale = 1.0
		row.armor = 1
		row.poise = 55
		row.xp = 0
		ED["pvbot_" + sec] = row

static func need(lv: int) -> int:
	return 40 + 35 * lv

static func sgn(tm: int) -> float:
	return -1.0 if tm == 0 else 1.0

func _hyp(a: float, b: float) -> float:
	return sqrt(a * a + b * b)

# ---------------------------------------------------------------- the shape of a match
## 决战: from FINAL_T on, towers and halls give way faster by the minute, every wave
## brings a 护法, and the fallen wait longer. A match that has not ended is driven to end.
func final_k() -> float:
	return 1.0 if t < FINAL_T else minf(4.0, 1.25 + 0.25 * floorf((t - FINAL_T) / 60.0))

## how hard this hero's blow falls on a tower or hall of the other side
func siege_k(e: Dictionary) -> float:
	var k := SIEGE * sge * final_k()
	if _allies_near(1 - int(e.tm), e.x, e.z, TOWER_R + 1.5) == 0:
		k *= SIEGE_ALONE
	if W != null and _hyp(float(W.P.x) - float(e.x), float(W.P.z) - float(e.z)) > TOWER_R + 1.0:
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
		return int(G.S.lv)
	var sl: Dictionary = slots.get(id, {})
	if co.peers.has(id) and not sl.get("bot", false):
		return int(co.peers[id].get("lv", sl.get("lv", 1)))
	return int(sl.get("lv", 1))

## the highest level among the heroes who are not of side tm
func top_lv(tm: int) -> int:
	var top := 1
	for id in slots:
		if int(slots[id].tm) != tm:
			top = maxi(top, lv_of(id))
	return top

## What felling a hero is worth, as [修为, 银两]: less from one far below or one who
## keeps falling, more from one above, and a purse on the head of one on a run.
func worth(vid: int, vlv: int, klv: int) -> Array:
	var sl: Dictionary = slots.get(vid, {})
	var k := clampf(1.0 + 0.12 * (vlv - klv), 0.5, 1.6) * maxf(0.4, 1.0 - 0.2 * int(sl.get("ds", 0)))
	var purse := mini(150, 30 * maxi(0, int(sl.get("ks", 0)) - 2))
	return [int(round((36 + 10 * vlv) * k)), int(round(60 * k)) + purse]

## a line shown large to every player (pvp_ui.gd takes them one at a time)
func call_out(title: String, line: String, col: Color, snd := "") -> void:
	calls.append([title, line, col])
	if calls.size() > 4:
		calls.pop_front()
	if snd != "" and W:
		W.sfx(snd)

func _tcol(tm: int) -> Color:
	return D.col(TCOL[tm]).lightened(0.35)

func _side_down(tm: int, also := -1) -> bool:
	for id in slots:
		var sl: Dictionary = slots[id]
		if int(sl.tm) != tm or id == also:
			continue
		if sl.bot:
			if sl.e != null and not sl.e.dead:
				return false
		elif id == co.my_id:
			if not W.P.dead:
				return false
		else:
			var g = co.ghost(id)
			if g != null and not g.dead:
				return false
	return true

## A hero has fallen, in every game: the count, the runs, and what is called out.
## Returns what the fall is worth to the one who struck the last blow.
## where a hero of the match stands (something with x and z), or null when it is down or gone
func _hero_node(id: int):
	var sl: Dictionary = slots.get(id, {})
	if sl.is_empty():
		return null
	if sl.bot:
		var b = sl.e
		return b if b != null and not b.dead else null
	if id == co.my_id:
		return null if W.P.dead else W.P
	var g = co.ghost(id)
	return g if g != null and not g.get("dead", false) else null

func _hero_fell(vid: int, by: int, vlv: int, ax = null, az = null) -> Array:
	if not slots.has(vid):
		return [0, 0]
	var v: Dictionary = slots[vid]
	var w := worth(vid, vlv, lv_of(by) if slots.has(by) else vlv)
	var run := int(v.ks)
	v.d += 1
	v.ds += 1
	v.ks = 0
	var vn := str(v.name)
	if not slots.has(by):
		_feed("%s 倒下了" % vn)
	else:
		var kl: Dictionary = slots[by]
		kl.k += 1
		kl.ks += 1
		kl.ds = 0
		# those of the same side who stood by had a hand in it
		if ax != null:
			for id in slots:
				if id == by or id == vid or int(slots[id].tm) != int(kl.tm):
					continue
				var nd = _hero_node(id)
				if nd != null and _hyp(float(nd.x) - float(ax), float(nd.z) - float(az)) < 13.0:
					slots[id].a += 1
		var kn := str(kl.name)
		var col := _tcol(int(kl.tm))
		_feed("%s 击倒了 %s" % [kn, vn])
		if not blood:
			blood = true
			call_out("第一滴血", "%s 击倒了 %s" % [kn, vn], col, "kill")
		elif run >= 3:
			call_out("终结", "%s 终结了 %s 的连斩，赏银 %d 两" % [kn, vn, int(w[1])], col, "kill")
		elif int(kl.ks) >= 3:
			call_out(STREAK[mini(int(kl.ks) - 3, STREAK.size() - 1)], "%s 连斩 %d 人" % [kn, int(kl.ks)], col, "kill")
		elif by == co.my_id:
			call_out("击倒", vn, col)
	if n >= 2 and _side_down(int(v.tm), vid):
		call_out("团灭", "%s 全员倒下" % TEAM[int(v.tm)], _tcol(1 - int(v.tm)), "boom")
	return w

# ---------------------------------------------------------------- before the match
## The host lays out the sides: players where they asked to be if there is room,
## and heroes played by the game in the places left over.
func plan() -> Dictionary:
	var humans := [[co.my_id, co.my_name, co.side]]
	for id in co.peers:
		humans.append([id, str(co.peers[id].name), int(co.peers[id].get("side", -1))])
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
	structs.clear()
	wave_t = 15.0
	wave_n = 0
	emp = [0, 0]
	camp_t = [20.0, 20.0, 20.0, 20.0]
	camp_up = [false, false, false, false]
	_camp_said = false
	_land.clear()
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
	fell_by = ""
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
	watch_id = -1
	_down_for = 0.0
	_end_t = -1.0
	_think_t = 0.0

func team_of(id: int) -> int:
	return int(slots.get(id, {}).get("tm", -1))

func home(tm: int, i := 0) -> Vector2:
	return Vector2(sgn(tm) * X_HOME, (i % 3 - 1) * 1.8)

# ---------------------------------------------------------------- the ground
func build(_r: Callable) -> void:
	W.path(-31, 0, 31, 0, 6.5, 0xc8bc9a)
	for s in [-1.0, 1.0]:
		W.shape_ell(s * X_BASE, 0, 6.5, 5.2, 0xd8ccaa, 1)
		W.shape_ell(s * X_HOME, 0, 3.6, 3.6, 0x9ad8c8 if s < 0 else 0xe8b8a0, 1)
		W.light(s * X_HOME, 0, 0.6, 3.2, TCOL[0 if s < 0 else 1], {"a": 0.35, "core": 0.8, "f": 2.0, "fa": 0.1})
		W.col_c(s * X_BASE, 0, 2.6)
		for x in [X_OUT, X_IN]:
			W.shape_ell(s * x, TOWER_Z, 2.4, 1.8, 0xb8ac8a, 1)
			W.col_c(s * x, TOWER_Z, 1.2)
		# the rock walls between the lane and the woods, open at the middle and by each hall
		for z in [-7.5, 7.5]:
			var x := 5.5
			while x <= 21.5:
				var sc: float = W.rand(1.1, 1.5)
				W.prop("rock", s * x, z + W.rand(-0.4, 0.4), {"s": sc, "c": 0x8a8a84, "sy": W.rand(0.8, 1.05)})
				W.col_c(s * x, z, 1.05)
				x += 1.9
	W.path(0, -7, 0, -22, 3.0, 0xb4ac8c)
	W.path(0, 7, 0, 20, 3.0, 0xb4ac8c)
	for c in CAMPS:
		W.shape_ell(c[0], c[1], 3.6, 2.8, 0x7a8456, 1)
		W.fire(c[0], c[1] - 2.6)
	W.shape_ell(LORD[0], LORD[1], 5.0, 3.8, 0x6a7088, 1)
	for q in [[-4.5, -27], [4.5, -27], [0, -29.5]]:
		W.stele(q[0], q[1], 2.6, 0.0)
	for b in BUSH:
		W.shape_ell(b[0], b[1], b[2], b[2] * 0.8, 0x4a6a3a, 1)
		for i in 26:
			var an := float(i) * 2.4
			var rr := sqrt(float(i) / 26.0) * float(b[2])
			W.TUFTS.append([b[0] + cos(an) * rr, b[1] + sin(an) * rr * 0.8, 1.7, D.col([0x3e6a34, 0x4a7a3c, 0x356030][i % 3])])
	W.AV.c.append_array([[0, 0, 9], [-X_BASE, 0, 9], [X_BASE, 0, 9], [0, -25, 7]])
	W.AV.seg.append([-31, 0, 31, 0, 8.0])
	for c in CAMPS:
		W.AV.c.append([c[0], c[1], 5.0])
	W.pines(_r, 46, 30, 48)
	W.round_trees(_r, 16, 21, 33, [0x4a7a3c, 0x5a8a44, 0x3e6a34])
	W.grass(_r, 260, 3, 44, [0x7a9a52, 0x6a8a48, 0x8aa85c])
	W.LABELS.append({"x": -X_BASE, "z": 0, "y": 6.4, "t": TEAM[0], "c": Color("#bfe2ff"), "cal": true})
	W.LABELS.append({"x": X_BASE, "z": 0, "y": 6.4, "t": TEAM[1], "c": Color("#ffd0c4"), "cal": true})

## coop.gd: the ground is built and the other players' heroes stand on it.
func arena() -> void:
	W.ALL = []
	W.EN = []
	var mine := 0
	for id in slots:
		if id == co.my_id:
			break
		if team_of(id) == team:
			mine += 1
	var at := home(team, mine)
	W.P.x = at.x
	W.P.z = at.y
	W.P.face = PI * 0.5 if team == 0 else -PI * 0.5
	W._sync_p()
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
			if slots[id].bot:
				_spawn_bot(id)
	if G.U:
		G.U.banner("门派争锋", "%s · %d 对 %d · 攻破对面大殿者胜" % [TEAM[team], n, n])

func _struct(k: String, tm: int, sid: String, x: float, z: float, hp: int) -> void:
	var e: Dictionary = W.spawn_enemy(k, x, z, {"uk": "struct", "tm": tm, "quiet": true, "mhp": hp, "pv": {"sid": sid}})
	e.nid = 900 + tm * 3 + ["o", "i", "b"].find(sid)
	e.remote = not co.host
	e.rad = 1.3 if k == "pvtower" else 2.6
	e.sgm = 1e12
	e.acd = 1.0
	e.ramp = 0
	e.focus = -1
	e.focus_t = 0.0
	e.ch.hpc = D.col(TCOL[tm])
	co.ents[e.nid] = e
	structs[str(tm) + sid] = e
	for c in W.COL:
		if c.has("r") and _hyp(c.x - x, c.z - z) < 0.1:
			c.st = true             # its own walls: a blow meant for it is not stopped by them
			e.wall = c

## A player of the other side, as something this hero can strike.
func _puppet(id: int) -> void:
	var g = co.ghost(id)
	if g == null or not slots.has(id):
		return
	g.foe = team_of(id) != team
	g.hid = false
	g.ch.hpc = Color(0.92, 0.3, 0.24) if g.foe else Color(0.42, 0.78, 1.0)
	if not g.foe:
		return
	var e: Dictionary = W.spawn_enemy("pvhero", g.x, g.z, {"uk": "hero", "tm": team_of(id), "quiet": true, "pv": {"pid": id}})
	e.ch.queue_free()
	e.ch = g.ch
	e.keep_ch = true
	e.nid = 800 + id
	e.remote = true
	e.sgm = 1e12
	e.d.n = str(slots[id].name)

func drop_puppet(id: int) -> void:
	for e in W.ALL:
		if e.get("uk", "") == "hero" and int(e.get("pid", -1)) == id:
			e.gone = true

# ---------------------------------------------------------------- units over the wire
func sp_extra(e: Dictionary, o: Dictionary) -> void:
	o["uk"] = e.uk
	o["tm"] = e.tm
	o["pv"] = e.get("pvo", {})

func sp_opts(o: Dictionary) -> Dictionary:
	var pvd: Dictionary = o.get("pv", {}) if o.get("pv") is Dictionary else {}
	var r := {"uk": str(o["uk"]), "tm": int(o["tm"]), "pv": pvd, "quiet": true, "mhp": int(o["mh"])}
	var lk = look_of(str(o["k"]), int(o["tm"]), pvd)
	if lk != null:
		r["look"] = lk
	return r

func look_of(k: String, tm: int, pvd: Dictionary):
	if k in ["pvm", "pvr", "pvh"]:
		var c: int = TCOL[tm]
		return {"robe": c, "trim": 0xf0e8d8, "sash": 0x2a2a30, "hair": 0x15110e, "wep": "sword" if k == "pvm" else ("twin" if k == "pvr" else "glaive"), "scale": 1.3 if k == "pvh" else 0.92}
	if k.begins_with("pvbot_"):
		var sec := k.substr(6)
		var lk := {"robe": 0x3d6fa8, "trim": 0xeadcbc, "wep": BOT_WEP.get(sec, "sword"), "skin": 0xe2b892, "hair": 0x15110e}
		lk.merge(G.SECT_LOOK.get(sec, {}), true)
		lk["scarf"] = TCOL[tm]
		return lk
	if k == "pvlord":
		return D.LOOK.get("jianpo", {})
	return null

## combat.gd made a unit (here, or as a copy of the host's): what a match adds to it.
func spawned(e: Dictionary) -> void:
	e.ut = null
	e.acd = 0.6
	e.ac = 0
	e.at = 0
	e.ap = 0.0
	e.sgm = maxf(e.sgm, 1.0)
	match str(e.uk):
		"minion":
			var heavy: bool = e.k == "pvh"
			e.rng = 5.5 if e.k == "pvr" else 1.5
			e.aspd = 1.3 if e.k == "pvr" else 1.1
			e.pd = (22.0 if heavy else (12.0 if e.k == "pvr" else 9.0)) * float(e.get("mul", 1.0))
		"bot":
			e.rng = 1.7
			e.aspd = 0.9
			e.mode = "push"
			e.base_atks = ED[e.k].atks.duplicate(true)
			_bot_level(e, int(e.get("lv", 1)), true)
			var sl: Dictionary = slots.get(int(e.get("sl", -1)), {})
			if not sl.is_empty():
				sl.e = e
				e.d.n = str(sl.name)
		"camp", "lord":
			e.rng = 2.0
			e.aspd = 1.2
			e.pd = 14.0
			if e.uk == "lord":
				lord_e = e
				call_out("守碑剑魄", "在北边林中现身 · 降服它的一方，下两波弟子势不可挡", Color(0.85, 0.8, 0.6))

func _bot_level(e: Dictionary, lv: int, fresh := false) -> void:
	e.lv = lv
	var g := (1.0 + BOT_GEAR * gear_k()) * float(DIFF[diff].k)
	var mh := int(round((BOT_HP[0] + BOT_HP[1] * (lv - 1)) * g))
	var mul: float = (BOT_DMG[0] + BOT_DMG[1] * (lv - 1)) * g
	e.hp = mh if fresh else mini(mh, int(e.hp) + (mh - int(e.mhp)))
	e.mhp = mh
	e.sgm = mh * 0.6
	e.pd = (11.0 + 3.5 * (lv - 1)) * g
	for i in e.d.atks.size():
		if e.d.atks[i].has("d"):
			e.d.atks[i].d = int(round(float(e.base_atks[i].d) * mul))

# ---------------------------------------------------------------- every frame, every game
func tick(dt: float) -> void:
	if W == null:
		return
	if over:
		# the hall is seen to fall before the result covers it
		if _end_t > 0.0:
			_end_t -= dt
			if _end_t <= 0.0:
				W.cam_watch = null
				co.run_t = t
				co._over_local(co.won)
		return
	t += dt
	var P: Dictionary = W.P
	_tick_land(dt)
	var S: Dictionary = G.S
	if co.choosing_sect:
		_pick_t -= dt
		if _pick_t <= 0.0:
			# no choice made: the sect played last, or the plainest one. Never one drawn by lot.
			var last := str(S.get("pvsect", ""))
			co.pick_sect(last if KIT.has(last) else "武当")
	for k in ["stun", "imm", "slow", "brk"]:
		cc[k] = maxf(0.0, float(cc[k]) - dt)
	if W.player_ch:
		W.player_ch.stun = cc.stun
		W.player_ch.modulate.a = 0.6 if in_bush(P.x, P.z) >= 0 else 1.0
	for k in buffs.keys():
		buffs[k] -= dt
		if buffs[k] <= 0.0:
			buffs.erase(k)
			if k == "atk":
				S.atk = int(S.atk) - 4
	if P.dead:
		recall = -1.0
		cc.dots.clear()
		_down_for += dt
		dead_t -= dt
		if dead_t <= 0.0:
			_respawn()
	else:
		_down_for = 0.0
		if watch_id >= 0:
			_watch(-1, null)
		for i in range(cc.dots.size() - 1, -1, -1):
			var d: Dictionary = cc.dots[i]
			d.t -= dt
			d.tk -= dt
			if d.tk <= 0.0:
				d.tk = 0.5
				_from = int(d.by)
				_direct(d.dps * 0.5, 0x8aff4a)
				_from = -1
			if d.t <= 0.0 or P.dead:
				cc.dots.remove_at(i)
		var hm := home(team)
		var at_home := _hyp(P.x - hm.x, P.z) < 4.6
		if at_home and not P.dead:
			S.hp = minf(S.mhp, float(S.hp) + float(S.mhp) * 0.12 * dt)
			S.qi = minf(S.mqi, float(S.qi) + float(S.mqi) * 0.15 * dt)
			if int(S.pot) < 2:
				S.pot = 2                   # the spring refills the 金创药
		if buffs.has("regen"):
			S.hp = minf(S.mhp, float(S.hp) + float(S.mhp) * 0.02 * dt)
		var eh := home(1 - team)
		if _hyp(P.x - eh.x, P.z) < 5.0 and not P.dead:
			_direct(45.0 * dt, 0xffe08a)        # the other side's spring burns
		if recall >= 0.0:
			if W.move_vec()[2] > 0.2 or W.busy() or P.atk >= 0:
				recall = -1.0
			else:
				recall -= dt
				if int(recall * 2.0) != int((recall + dt) * 2.0):
					W.shock_base(P.x, P.z, 1.6 + (4.0 - recall) * 0.3, TCOL[team], 0.4, 0.08)
				if recall <= 0.0:
					recall = -1.0
					P.x = hm.x
					P.z = hm.y
					W.cam_snap = true
					W.shock(P.x, P.z, 3.0, TCOL[team], 0.5)
					W.sfx("lvl")
	_gold_t -= dt
	if _gold_t <= 0.0:
		_gold_t = 1.0
		S.silver = int(S.silver) + 2
		stat.gold += 2
	if not final_on and t >= FINAL_T:
		final_on = true
		_feed("决战开始")
		call_out("决战", "弟子势大 · 楼殿渐朽 · 倒下后重生更慢", Color(1.0, 0.86, 0.45), "boom")
		W.shake(0.6)
	_str_t -= dt
	if _str_t <= 0.0:
		_str_t = 0.5
		_watch_structs()
		if P.dead:
			if n >= 2 and _down_for > 1.5:
				_watch_ally()
		else:
			_tower_alone()
	for g in co.ghosts():
		if not g.has("foe"):
			continue
		g.hid = bool(g.foe) and _hidden_from(g.x, g.z, P.x, P.z)
		if is_instance_valid(g.ch):
			g.ch.visible = not g.hid
	for i in range(feed.size() - 1, -1, -1):
		feed[i][1] -= dt
		if feed[i][1] <= 0.0:
			feed.remove_at(i)

func _watch(id: int, nd) -> void:
	watch_id = id
	W.cam_watch = nd

## Down, with others of this side still standing: the view goes to the nearest of them.
func _watch_ally() -> void:
	var P: Dictionary = W.P
	var best = null
	var bid := -1
	var bd := INF
	for id in slots:
		if id == co.my_id or int(slots[id].tm) != team:
			continue
		var nd = _hero_node(id)
		if nd == null:
			continue
		var d := _hyp(float(nd.x) - float(P.x), float(nd.z) - float(P.z)) - (6.0 if id == watch_id else 0.0)   # it stays with the one it has
		if d < bd:
			bd = d
			bid = id
			best = nd
	if bid != watch_id or best == null:
		_watch(bid, best)

## who this hero is watching while down ("" when no one)
func watching() -> String:
	return str(slots[watch_id].name) if watch_id >= 0 and slots.has(watch_id) else ""

## Under a tower of the other side with nothing of this side for it to shoot: say so, before it costs a life.
func _tower_alone() -> void:
	if t - _tw_warn < 12.0:
		return
	var P: Dictionary = W.P
	var tw = _tower_over(1 - team, P.x, P.z)
	if tw == null:
		return
	for u in W.ALL:
		if not u.dead and u.get("uk", "") in ["minion", "bot"] and int(u.tm) == team and _hyp(u.x - tw.x, u.z - tw.z) < TOWER_R:
			return
	_tw_warn = t
	W.toast("没有弟子掩护：箭楼只射你一人", 2.5)
	W.sfx("clang")

## This side's towers and hall: say so when a hero of the other side is at one and this hero is away.
func _watch_structs() -> void:
	var P: Dictionary = W.P
	for sid in ["o", "i", "b"]:
		var s = structs.get(str(team) + sid)
		if s == null or s.dead:
			continue
		var was := int(_str_hp.get(sid, s.hp))
		_str_hp[sid] = int(s.hp)
		if int(s.hp) >= was or t - _warn_t < 20.0 or _hyp(P.x - s.x, P.z - s.z) < 12.0:
			continue
		var by_hero: bool = sid == "b"
		for u in W.ALL:
			if not u.dead and u.has("uk") and int(u.tm) == 1 - team and u.uk in ["bot", "hero"] and _hyp(u.x - s.x, u.z - s.z) < 9.0:
				by_hero = true
				break
		if by_hero:
			_warn_t = t
			W.toast("我方%s遭袭！" % SNAME[sid], 2.5)
			W.sfx("clang")

func in_bush(x: float, z: float) -> int:
	for i in BUSH.size():
		if _hyp(x - BUSH[i][0], z - BUSH[i][1]) < BUSH[i][2]:
			return i
	return -1

## is someone at (x, z) out of sight of a watcher at (wx, wz)?
func _hidden_from(x: float, z: float, wx: float, wz: float) -> bool:
	var b := in_bush(x, z)
	return b >= 0 and in_bush(wx, wz) != b and _hyp(x - wx, z - wz) > 4.0

## combat.gd: is this hero held fast (stunned, frozen, sealed)?
func held(_dt: float) -> bool:
	if cc.stun <= 0.0:
		return false
	W.IN.atkP = false
	W.IN.skP = -1
	W.IN.dodgeP = false
	W.P.atk = -1
	return true

func speed_k() -> float:
	return spd * (0.7 if cc.slow > 0.0 else 1.0)

func start_recall() -> void:
	if W.P.dead or over or recall >= 0.0:
		return
	recall = 4.0
	W.toast("回城中…别动，四息之后回到泉水", 2.0)

func at_shop() -> bool:
	var hm := home(team)
	return W.P.dead or _hyp(W.P.x - hm.x, W.P.z) < 6.5

func buy(i: int) -> bool:
	if i < 0 or i >= ITEMS.size():
		return false
	var it: Dictionary = ITEMS[i]
	var S: Dictionary = G.S
	if it.id in bought or int(S.silver) < int(it.cost) or not at_shop():
		return false
	S.silver = int(S.silver) - int(it.cost)
	bought.append(it.id)
	co._send_me(-1)                 # the others see it in the score table
	S.atk = int(S.atk) + int(it.get("atk", 0))
	S.bhp = int(S.bhp) + int(it.get("hp", 0))
	S.bdef = int(S.get("bdef", 0)) + int(it.get("def", 0))
	S.bqi = int(S.bqi) + int(it.get("qi", 0))
	spd *= float(it.get("spd", 1.0))
	cdr *= float(it.get("cdr", 1.0))
	steal += float(it.get("steal", 0.0))
	rev *= float(it.get("rev", 1.0))
	sge *= float(it.get("sge", 1.0))
	G.recalc()
	S.hp = mini(int(S.mhp), int(S.hp) + int(it.get("hp", 0)))
	A.sfx("coin")
	W.toast("购得「%s」" % str(it.n), 2.0)
	return true

# ---------------------------------------------------------------- this hero: sect, levels, harm
## coop.gd: the sect is chosen. The hero starts with its first art.
func picked(sec: String) -> void:
	G.S.origin = sec
	G.S.pvsect = sec                # remembered: next time it is the one at hand
	G.learn(str(KIT[sec][0]))
	if slots.has(co.my_id):
		slots[co.my_id].sect = sec

func gain(xp: int, gold: int) -> void:
	var S: Dictionary = G.S
	S.silver = int(S.silver) + gold
	stat.gold += gold
	# one who has fallen two levels or more behind the other side's best learns faster
	xp = int(round(xp * (1.0 + 0.15 * clampi(top_lv(team) - int(S.lv) - 1, 0, 4))))
	if gold > 0 and not W.P.dead:
		W.num(W.P.x, 2.4, W.P.z, "+%d两" % gold, "g")
	if int(S.lv) >= MAX_LV:
		return
	S.xp = int(S.xp) + xp
	var up := false
	while int(S.lv) < MAX_LV and int(S.xp) >= need(int(S.lv)):
		S.xp = int(S.xp) - need(int(S.lv))
		S.lv = int(S.lv) + 1
		S.bhp = int(S.bhp) + 22
		S.atk = int(S.atk) + 3
		up = true
	if not up:
		return
	G.recalc()
	S.hp = mini(int(S.mhp), int(S.hp) + 40)
	var kit: Array = KIT.get(co.sect, [])
	for i in kit.size():
		if int(S.lv) >= KIT_LV[i] and not G.has(str(kit[i])):
			G.learn(str(kit[i]))
	for k in (S.known as Array) + [G.wc_cur()]:
		S.sl[k] = {"lv": mini(10, int(S.lv)), "xp": 0}
	if slots.has(co.my_id):
		slots[co.my_id].lv = int(S.lv)
	if G.U:
		G.U.build_skills()
	W.sfx("lvl")
	W.num(W.P.x, 2.9, W.P.z, "修为 %d" % int(S.lv), "t")
	W.rise(W.P)
	co._send_me(-1)

## combat.gd: this hero took a blow. src is the enemy that dealt it, if one did.
func was_hurt(src) -> void:
	recall = -1.0
	var by := _from
	if by < 0 and src != null and str(src.get("uk", "")) == "bot":
		by = int(src.get("sl", -1))
	if by >= 0:
		last_by = by
		last_t = t

## harm that no dodge turns aside (a tower's bolt, poison, the other side's spring)
func _direct(dmg: float, col: int) -> void:
	var S: Dictionary = G.S
	var P: Dictionary = W.P
	if P.dead:
		return
	dmg = dmg * 100.0 / (100.0 + G.DEF() * 5) * (1.2 if cc.brk > 0.0 else 1.0)
	S.hp = float(S.hp) - dmg
	if dmg >= 1.0:
		W.num(P.x, 2.1, P.z, int(dmg), "p")
		W.burst(P.x, 1.0, P.z, 6, col, 3, {"life": 0.4, "gr": 1})
	was_hurt(null)
	if S.hp <= 0:
		S.hp = 0
		P.dead = true
		P.dt = 0.0
		P.atk = -1
		P.cast = null
		P.charge = null
		i_fell()

## combat.gd: this hero is down.
func i_fell() -> void:
	var by := last_by if t - last_t < 10.0 else -1
	dead_t = down_time(int(G.S.lv)) * rev
	cc = {"stun": 0.0, "imm": 0.0, "slow": 0.0, "brk": 0.0, "dots": []}
	var o := {"t": "pk", "by": by, "lv": int(G.S.lv), "x": snappedf(W.P.x, 0.1), "z": snappedf(W.P.z, 0.1)}
	co.send(o)
	_rx_pk(co.my_id, o)

func _respawn() -> void:
	co._revive_me()
	G.S.hp = int(G.S.mhp)
	G.S.qi = int(G.S.mqi)
	var hm := home(team)
	W.P.x = hm.x
	W.P.z = hm.y
	W.P.inv = 2.0
	_watch(-1, null)
	W.cam_snap = true
	last_by = -1

func _rx_pk(who: int, o: Dictionary) -> void:
	var by := int(o.get("by", -1))
	var w := _hero_fell(who, by, int(o.get("lv", 1)), o.get("x"), o.get("z"))
	if who == co.my_id:
		fell_by = str(slots[by].name) if slots.has(by) else ""
	if not slots.has(who) or not slots.has(by):
		return
	var ax := float(o.get("x", 0.0))
	var az := float(o.get("z", 0.0))
	var tm := team_of(by)
	if by == co.my_id:
		gain(int(w[0]), int(w[1]))
	elif tm == team and who != co.my_id and not W.P.dead and _hyp(W.P.x - ax, W.P.z - az) < 13.0:
		gain(int(w[0] * 0.5), int(w[1] * 0.4))      # stood by: a share
	if co.host:
		for id in slots:
			var sl: Dictionary = slots[id]
			if not sl.bot or int(sl.tm) != tm or sl.e == null or sl.e.dead:
				continue
			if id == by:
				_bot_gain(id, int(w[0]))
			elif _hyp(sl.e.x - ax, sl.e.z - az) < 13.0:
				_bot_gain(id, int(w[0] * 0.5))

func _feed(s: String) -> void:
	feed.append([s, 5.0])
	if feed.size() > 4:
		feed.pop_front()

# ---------------------------------------------------------------- hero against hero
## combat.gd, by way of coop.gd: this hero's blow landed on another player's hero.
func struck_hero(e: Dictionary, n_: int, heavy: bool, sk: String) -> void:
	co.send({"t": "ph", "v": int(e.pid), "n": n_, "x": snappedf(W.P.x, 0.01), "z": snappedf(W.P.z, 0.01), "hv": heavy, "sk": sk})
	stat.dmg += n_
	_leech(n_)

## coop.gd: this hero dealt n_ to a unit.
func dealt(e: Dictionary, n_: int) -> void:
	if e.get("uk", "") == "bot":
		stat.dmg += n_
	_leech(n_)

func _leech(n_: int) -> void:
	if steal > 0.0 and not W.P.dead:
		G.S.hp = minf(G.S.mhp, float(G.S.hp) + n_ * steal)

func afflict_hero(e: Dictionary, k: String, sec: float, dps: float) -> void:
	if Coop.rx:
		return
	co.send({"t": "pa", "v": int(e.pid), "k": k, "s": snappedf(sec, 0.01), "d": snappedf(dps, 0.01)})

func _rx_ph(from: int, o: Dictionary) -> void:
	var v := int(o.get("v", -1))
	if co.host:
		_tower_notice(from, v)
	if v != co.my_id or W.P.dead:
		return
	_from = from
	W.hurt_src = null
	W.hurt_p(float(o["n"]) * HERO_MUL * (1.2 if cc.brk > 0.0 else 1.0), float(o["x"]), float(o["z"]))
	_from = -1

func _rx_pa(from: int, o: Dictionary) -> void:
	if int(o.get("v", -1)) != co.my_id or W.P.dead or W.P.inv > 0.3:
		return
	var k := str(o.get("k", ""))
	var sec := float(o.get("s", 0.0))
	var P: Dictionary = W.P
	match k:
		"freeze", "seal", "stun":
			if cc.imm <= 0.0:
				cc.stun = clampf(sec * 0.5, 0.4, 1.5)
				cc.imm = cc.stun + 3.0
				W.num(P.x, 2.6, P.z, {"freeze": "冰封", "seal": "封穴", "stun": "眩晕"}[k], "t")
				P.cast = null
				P.charge = null
			else:
				W.num(P.x, 2.6, P.z, "抵抗", "t")
		"chill":
			cc.slow = maxf(cc.slow, minf(sec, 3.0))
		"break":
			cc.brk = maxf(cc.brk, minf(sec, 4.0))
		"poison", "burn", "bleed":
			if cc.dots.size() < 3:
				cc.dots.append({"t": minf(sec, 4.0), "dps": float(o.get("d", 0.0)) * 0.35, "tk": 0.5, "by": from})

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
			var e = co.ents.get(int(o.get("e", -1)))
			if e != null and not e.dead and e.has("base_atks"):
				_bot_level(e, int(o["lv"]))
				_bot_rose(e)
			if slots.has(int(o.get("sl", -1))):
				slots[int(o["sl"])].lv = int(o["lv"])
		"pvo":
			_over(int(o.get("w", -1)), bool(o.get("tl", false)))
		"emp":
			if W and int(o.get("tm", -1)) == team:
				gain(120, 100)
			_feed("%s 降服了守碑剑魄，下两波弟子势不可挡" % TEAM[int(o.get("tm", 0))])
		_:
			return false
	return true

func rx_snap(o: Dictionary) -> void:
	t = float(o.get("ck", t))
	lord_left = float(o.get("lt", lord_left))
	for r in o.get("es", []):
		if r.size() < 11:
			continue
		var e = co.ents.get(int(r[0]))
		if e == null or e.dead:
			continue
		if int(r[9]) != int(e.get("ac", 0)):
			e.ac = int(r[9])
			e.ap = 0.3
			var u = co.ents.get(int(r[10]))
			if u != null:
				_swing_fx(e, u)

## seconds until 守碑剑魄 stands again (0 while it stands)
func lord_in() -> float:
	if lord_e != null and not lord_e.dead:
		return 0.0
	return lord_left

func snapshot() -> void:
	lord_left = clampf(lord_t, 0.0, 999.0)
	var es := []
	for e in W.ALL:
		if e.dead or int(e.get("nid", 0)) == 0 or e.get("uk", "") == "hero":
			continue
		es.append([e.nid, snappedf(e.x, 0.01), snappedf(e.z, 0.01), snappedf(e.face, 0.01), e.hp, snappedf(e.sg, 0.1),
			snappedf(e.daze, 0.05), 1 if e.st == "wind" else 0, int(e.get("tg", -1)), int(e.get("ac", 0)), int(e.get("at", 0))])
	co.send({"t": "s", "es": es, "ck": snappedf(t, 0.1), "lt": int(ceil(lord_left))})

# ---------------------------------------------------------------- a unit falls
## Every game hears of it: who gains from it, and what follows.
func on_die(e: Dictionary, by: int) -> void:
	if not e.has("uk"):
		return
	var uk := str(e.uk)
	var P: Dictionary = W.P
	var near: bool = not P.dead and _hyp(P.x - e.x, P.z - e.z) < 13.0
	var r: Array = REW.get(str(e.k), REW.get(uk, [0, 0]))
	var share := 1.0                # of the 修为, to one who stood by
	match uk:
		"bot":
			var sid := int(e.get("sl", -1))
			var lv := int(e.get("lv", 1))
			r = _hero_fell(sid, by, lv, e.x, e.z)
			share = 0.5
			if slots.has(sid):
				slots[sid].e = null
				slots[sid].rt = down_time(lv)
		"minion":
			if by == co.my_id:
				stat.cs += 1
		"struct":
			var sid2 := str(e.get("sid", ""))
			_feed("%s的%s被攻破" % [TEAM[int(e.tm)], SNAME.get(sid2, "箭楼")])
			W.shake(1.0)
			W.sfx("boom")
			near = true
			if by == co.my_id:
				stat.tw += 1
			W.COL.erase(e.get("wall"))      # rubble can be walked over and shot across
			W.ways.forget()
			if sid2 == "b":
				if co.host:
					_finish(1 - int(e.tm))
			else:
				call_out("破楼" if int(e.tm) != team else "失守", "%s的%s被攻破" % [TEAM[int(e.tm)], SNAME[sid2]], _tcol(1 - int(e.tm)))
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
				if float(e.get("hz", 0.0)) < 0.0:
					if not buffs.has("atk"):
						G.S.atk = int(G.S.atk) + 4
					buffs["atk"] = 45.0
					W.toast("虎胆：攻击提升，持续四十五息", 2.5)
				else:
					buffs["regen"] = 45.0
					W.toast("回春：气血缓缓回复，持续四十五息", 2.5)
	if int(e.tm) != team and uk != "lord":
		if by == co.my_id:
			gain(int(r[0]), int(r[1]))
		elif near and (uk != "bot" or team_of(by) == team or by < 0):
			gain(int(int(r[0]) * share), int(int(r[1]) * 0.4))
	if co.host:
		for id in slots:
			var sl: Dictionary = slots[id]
			if not sl.bot or sl.e == null or sl.e.dead or int(sl.tm) == int(e.tm):
				continue
			if id == by:
				_bot_gain(id, int(r[0]))
			elif _hyp(sl.e.x - e.x, sl.e.z - e.z) < 13.0 or uk == "struct":
				_bot_gain(id, int(int(r[0]) * share))

## a game-played hero rose a level: seen by those near it
func _bot_rose(e: Dictionary) -> void:
	if not e.get("hid", false) and _hyp(W.P.x - e.x, W.P.z - e.z) < 22.0:
		W.rise(e, 0.75)

func _bot_gain(id: int, xp: int) -> void:
	var sl: Dictionary = slots[id]
	# a game-played hero that has fallen behind the other side's best learns faster
	sl.xp += int(round(xp * (1.0 + 0.3 * clampi(top_lv(int(sl.tm)) - int(sl.lv), 0, 4))))
	var up := false
	while int(sl.lv) < MAX_LV and int(sl.xp) >= need(int(sl.lv)):
		sl.xp -= need(int(sl.lv))
		sl.lv += 1
		up = true
	if up and sl.e != null and not sl.e.dead:
		_bot_level(sl.e, int(sl.lv))
		_bot_rose(sl.e)
		co.send({"t": "bl", "e": sl.e.nid, "lv": int(sl.lv), "sl": id})

## the side ahead when time is called: more towers and hall standing, then the sounder hall, then more felled
func _leader() -> int:
	var up := [0, 0]
	var hall := [0.0, 0.0]
	for tm in 2:
		for sid in ["o", "i", "b"]:
			var s = structs.get(str(tm) + sid)
			if s != null and not s.dead:
				up[tm] += 1
				if sid == "b":
					hall[tm] = float(s.hp) / maxf(1.0, float(s.mhp))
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
	var hall = structs.get(str(1 - w) + "b")
	if not timed and hall != null:
		W.cam_watch = {"x": hall.x, "z": hall.z, "dead": false}
	call_out("大殿告破" if not timed else "鸣金收兵", "%s 胜" % TEAM[w], _tcol(w), "boom")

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
		for e in W.ALL:
			if not e.dead and e.has("uk") and not e.uk in ["struct", "hero"]:
				_think(e)
	wave_t -= dt
	if wave_t <= 0.0:
		wave_t = 25.0
		_wave()
	for i in CAMPS.size():
		if camp_up[i]:
			var left := false
			for e in W.ALL:
				if not e.dead and e.get("uk", "") == "camp" and int(e.get("ci", -1)) == i:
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
	if lord_e == null:
		var was := lord_t
		lord_t -= dt
		if was > 30.0 and lord_t <= 30.0:
			_feed("守碑剑魄半分钟后在北边林中现身")
			co.send({"t": "said", "s": "守碑剑魄半分钟后在北边林中现身"})
		if lord_t <= 0.0:
			lord_t = 9e9
			W.spawn_enemy("pvlord", LORD[0], LORD[1], {"uk": "lord", "tm": -1, "mhp": 1500 if n == 1 else 1900 + 350 * n, "dmg_mul": 0.65 if n == 1 else 0.8,
				"look": D.LOOK.get("jianpo", {}), "pv": {"hx": LORD[0], "hz": LORD[1]}})
			_feed("守碑剑魄在北边林中现身")
			co.send({"t": "said", "s": "守碑剑魄在北边林中现身"})
	for id in slots:
		var sl: Dictionary = slots[id]
		if sl.bot and sl.e == null:
			sl.rt -= dt
			if sl.rt <= 0.0:
				_spawn_bot(id)

func _wave() -> void:
	wave_n += 1
	var live := 0
	for e in W.ALL:
		if not e.dead and e.get("uk", "") == "minion":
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
			var hp := int(round(float(ED[k].hp) * 2.5 * mul))
			W.spawn_enemy(k, s * (X_BASE - 3.5) + s * i * 0.9, lz, {"uk": "minion", "tm": tm, "quiet": true, "mhp": hp, "dmg_mul": mul,
				"look": look_of(k, tm, {}), "pv": {"lz": lz, "mul": mul}})

func _camp(i: int) -> void:
	camp_up[i] = true
	var c: Array = CAMPS[i]
	var mul := 1.0 + t / 300.0
	for j in 2:
		var k: String = ["brute", "bandit"][j]
		W.spawn_enemy(k, c[0] + (j * 2 - 1) * 1.4, c[1], {"uk": "camp", "tm": -1, "quiet": true, "mhp": int(round(float(D.ED[k].hp) * 2.5 * mul)), "dmg_mul": mul,
			"pv": {"ci": i, "hx": c[0] + (j * 2 - 1) * 1.4, "hz": c[1]}})

func _spawn_bot(id: int) -> void:
	var sl: Dictionary = slots[id]
	# it comes back no further behind the other side's best than the chosen strength allows
	var low := top_lv(int(sl.tm)) - int(DIFF[diff].gap)
	if int(sl.lv) < low:
		sl.lv = low
		sl.xp = 0
		co.send({"t": "bl", "e": -1, "lv": int(sl.lv), "sl": id})
	var at := home(int(sl.tm), id)
	var k := "pvbot_" + str(sl.sect)
	W.spawn_enemy(k, at.x, at.y, {"uk": "bot", "tm": int(sl.tm), "quiet": true, "mhp": 300,
		"look": look_of(k, int(sl.tm), {}), "pv": {"sl": id, "lv": int(sl.lv), "lz": (id % 3 - 1) * 2.6}})

## the human heroes of the sides other than tm that are standing, as [id, where]
func _heroes(tm: int) -> Array:
	var r := []
	if team != tm and not W.P.dead and slots.has(co.my_id):
		r.append([co.my_id, W.P])
	for g in co.ghosts():
		if not g.dead and slots.has(int(g.id)) and team_of(int(g.id)) != tm:
			r.append([int(g.id), g])
	return r

func hero_at(id: int):
	if id == co.my_id:
		return W.P
	return co.ghost(id)

## coop.gd: the one a unit is after, as combat.gd wants it.
func target_of(e: Dictionary) -> Dictionary:
	var id := int(e.get("tg", -1))
	if id >= 0:
		var h = hero_at(id)
		if h != null:
			return h
	return {"x": e.x, "z": float(e.z) + 0.01, "dead": false}

func _guarded(e: Dictionary) -> bool:
	var tm := str(int(e.tm))
	match str(e.get("sid", "")):
		"i":
			return structs.has(tm + "o") and not structs[tm + "o"].dead
		"b":
			return structs.has(tm + "i") and not structs[tm + "i"].dead
	return false

## the standing tower or hall of side tm that covers (x, z), or null
func _tower_over(tm: int, x: float, z: float):
	for sid in ["o", "i", "b"]:
		var s = structs.get(str(tm) + sid)
		if s != null and not s.dead and _hyp(s.x - x, s.z - z) < TOWER_R + 0.5:
			return s
	return null

func _allies_near(tm: int, x: float, z: float, r: float) -> int:
	var c := 0
	for u in W.ALL:
		if not u.dead and u.get("uk", "") == "minion" and int(u.tm) == tm and _hyp(u.x - x, u.z - z) < r:
			c += 1
	return c

## Who a unit goes for: e.tg a player's hero, or e.ut another unit, or neither.
func _think(e: Dictionary) -> void:
	var uk := str(e.uk)
	var tm := int(e.tm)
	e.tg = -1
	if e.ut != null and e.ut.dead:
		e.ut = null
	if uk in ["camp", "lord"]:
		e.ut = null
		var hx := float(e.get("hx", e.x))
		var hz := float(e.get("hz", e.z))
		var bd := 9.0 if uk == "camp" else 11.0
		for h in _heroes(-2):
			var d := _hyp(h[1].x - hx, h[1].z - hz)
			if d < bd:
				bd = d
				e.tg = h[0]
		return
	if uk == "bot":
		if e.hp < e.mhp * 0.36:
			e.mode = "back"
		elif e.mode == "back" and e.hp >= e.mhp * 0.9:
			e.mode = "push"
		if e.mode == "back":
			e.ut = null
			# out of harm's way it stands four breaths and is home, as a player would
			var hm := home(tm, int(e.get("sl", 0)))
			var safe: bool = int(e.hp) >= int(e.get("hp0", e.hp)) and _hyp(e.x - hm.x, e.z - hm.y) > 9.0
			e.hp0 = int(e.hp)
			if safe:
				for u in W.ALL:
					if not u.dead and u.has("uk") and int(u.tm) == 1 - tm and u.uk in ["bot", "hero"] and _hyp(u.x - e.x, u.z - e.z) < 11.0:
						safe = false
						break
			e.rc = float(e.get("rc", 0.0)) + 0.3 if safe else 0.0
			if float(e.rc) >= 4.0:
				e.rc = 0.0
				e.x = hm.x
				e.z = hm.y
				W.shock(e.x, e.z, 3.0, TCOL[tm], 0.5)
			elif float(e.rc) > 0.0:
				W.shock_base(e.x, e.z, 1.6 + float(e.rc) * 0.3, TCOL[tm], 0.4, 0.08)
			return
		e.rc = 0.0
	var reach := 9.0 if uk == "bot" else 6.5
	# another unit first
	var bu = null
	var bud := reach
	for u in W.ALL:
		if u.dead or not u.has("uk") or int(u.tm) == tm or int(u.tm) < 0 or u.uk in ["struct", "hero"]:
			continue
		var d := _hyp(u.x - e.x, u.z - e.z)
		if d < bud:
			bud = d
			bu = u
	var bh := -1
	var bhd := reach if uk == "bot" else 5.0
	for h in _heroes(tm):
		var a: Dictionary = h[1]
		if _hidden_from(a.x, a.z, e.x, e.z):
			continue
		var d := _hyp(a.x - e.x, a.z - e.z)
		if uk == "bot":
			var tw = _tower_over(1 - tm, a.x, a.z)
			if tw != null and _allies_near(tm, tw.x, tw.z, TOWER_R) == 0:
				continue            # not under their tower without 弟子 to draw its bolts
		if d < bhd:
			bhd = d
			bh = h[0]
	if uk == "bot" and bh >= 0 and (bu == null or bhd < bud + 2.0):
		e.tg = bh
		e.ut = null
		return
	if bu != null:
		e.ut = bu
		return
	if bh >= 0:
		e.tg = bh
		e.ut = null
		return
	# a tower or the hall, when nothing else is in the way
	e.ut = null
	for sid in ["o", "i", "b"]:
		var s = structs.get(str(1 - tm) + sid)
		if s == null or s.dead or _guarded(s):
			continue
		if _hyp(s.x - e.x, s.z - e.z) - s.rad < reach:
			if uk != "bot" or _allies_near(tm, s.x, s.z, TOWER_R) > 0:
				e.ut = s
		break

## combat.gd: a unit of the host's that is free to act. True when this moved it.
func drive(e: Dictionary, dt: float) -> bool:
	if int(e.get("tg", -1)) >= 0:
		return false                # a player's hero: it fights as any foe does
	var ch = e.ch
	var uk := str(e.uk)
	var sp: float = float(e.d.sp) * e.spk
	if e.ap > 0.0:
		e.ap -= dt
		ch.act = {"ty": "slash", "p": clampf(1.0 - e.ap / 0.3, 0.0, 1.0), "dir": 1}
	var u = e.ut
	if u != null and not u.dead:
		var dx: float = u.x - e.x
		var dz: float = u.z - e.z
		var d := _hyp(dx, dz)
		e.face = W.turn(e.face, atan2(dx, dz), dt * 8.0)
		if d - float(u.rad) - float(e.rad) > float(e.rng):
			_step(e, dx / d, dz / d, sp, dt)
		else:
			e.acd -= dt
			if e.acd <= 0.0:
				e.acd = e.aspd
				_unit_hit(e, u)
		return true
	var gx: float = e.x
	var gz: float = e.z
	match uk:
		"minion":
			gx = -sgn(int(e.tm)) * X_BASE
			gz = float(e.get("lz", 0.0))
		"camp", "lord":
			gx = float(e.get("hx", e.x))
			gz = float(e.get("hz", e.z))
			if _hyp(gx - e.x, gz - e.z) < 1.0:
				e.hp = mini(e.mhp, int(e.hp) + int(ceil(e.mhp * 0.1 * dt)))
		"bot":
			var tm := int(e.tm)
			if e.mode == "back":
				if float(e.get("rc", 0.0)) > 0.0:
					e.ch.mv = 0.0
					return true
				var hm := home(tm)
				gx = hm.x
				gz = hm.y
				sp *= 1.55              # it runs for home, a little faster than a player's sprint
				if _hyp(gx - e.x, gz - e.z) < 3.5:
					e.hp = mini(e.mhp, int(e.hp) + int(ceil(e.mhp * 0.2 * dt)))
			else:
				gx = _front(tm)
				gz = float(e.get("lz", 0.0))
	# a hall stands in the middle of the road: walk round it
	for hs in [-1.0, 1.0]:
		var hx: float = hs * X_BASE
		if (float(e.x) - hx) * (gx - hx) < 0.0 and absf(float(e.x) - hx) < 7.0:
			var sd := signf(float(e.get("lz", 0.0)))
			if sd == 0.0:
				sd = 1.0 if int(e.get("nid", 0)) % 2 == 0 else -1.0
			gx = hx + signf(gx - hx) * 1.5
			gz = sd * 4.6
	var ddx := gx - float(e.x)
	var ddz := gz - float(e.z)
	var dd := _hyp(ddx, ddz)
	if dd > 0.6:
		e.face = W.turn(e.face, atan2(ddx, ddz), dt * 8.0)
		_step(e, ddx / dd, ddz / dd, sp, dt)
	return true

func _step(e: Dictionary, dx: float, dz: float, sp: float, dt: float) -> void:
	e.x += dx * sp * dt
	e.z += dz * sp * dt
	e.ch.mv = clampf(sp / 4.0, 0.0, 1.0)

## how far along the lane a game-played hero of side tm dares to stand
func _front(tm: int) -> float:
	var s := -sgn(tm)                # the way this side marches
	var lead := -INF
	for u in W.ALL:
		if not u.dead and u.get("uk", "") == "minion" and int(u.tm) == tm:
			lead = maxf(lead, float(u.x) * s)
	if lead > -INF:
		return s * minf(lead - 1.5, X_BASE)
	# no 弟子 of its own on the road: it holds just before its own foremost tower
	for sid in ["o", "i", "b"]:
		var st = structs.get(str(tm) + sid)
		if st != null and not st.dead:
			return s * (float(st.x) * s + 3.0)
	return s * -X_BASE

func _unit_hit(e: Dictionary, u: Dictionary) -> void:
	var dmg: float = e.pd
	if u.uk == "struct":
		if _guarded(u):
			return
		dmg *= (1.6 if e.k == "pvh" else 1.0) * SIEGE_UNIT * final_k()
	e.ac = int(e.ac) + 1
	e.at = int(u.get("nid", 0))
	e.ap = 0.3
	_swing_fx(e, u)
	u.hp = int(u.hp) - maxi(1, int(round(dmg)))
	u.flash = 0.1
	u.hpshow = true
	if u.hp <= 0:
		u.last_by = int(e.get("sl", -1)) if e.uk == "bot" else -1
		u.last_sk = ""
		W.kill_enemy(u, u.uk == "minion")

func _swing_fx(e: Dictionary, u: Dictionary) -> void:
	if _hyp(W.P.x - e.x, W.P.z - e.z) > 22.0:
		return
	if float(e.get("rng", 1.5)) > 3.0:
		_bolt(e, 1.2, u, TCOL[int(e.tm)] if int(e.tm) >= 0 else 0xffffff, 0.5)
	else:
		W.slash(e.x, e.z, atan2(u.x - e.x, u.z - e.z), 0.5, 1.6, 1.6, 0xfff0c8, 0.9, 0.14, 0)
	W.sparks(u.x, 1.0, u.z, 4, 0xfff0c8, 6, 0, 0)

## An arrow on its way from e to u, seen in flight; what it does when it lands is _tick_land's.
func _bolt(e: Dictionary, y: float, u, col: int, g := 1.0) -> void:
	W.fx_hi.add({"k": "arrow", "x": e.x, "z": e.z, "y": y, "u": u, "tx": u.x, "tz": u.z, "col": D.col(col), "g": g, "l": FLY})

## the bolts in the air come to their marks
func _tick_land(dt: float) -> void:
	for i in range(_land.size() - 1, -1, -1):
		var b: Dictionary = _land[i]
		b.t -= dt
		if b.t > 0.0:
			continue
		_land.remove_at(i)
		var u = b.u
		if not W.fx_hi.there(u) or u.dead:
			continue
		W.burst(u.x, 1.0, u.z, 14, b.col, 5.0, {"life": 0.35})
		W.shock(u.x, u.z, 1.5, b.col, 0.3)
		if b.has("n"):
			W.sfx("hurt")
			_direct(float(b.n) + float(G.S.mhp) * float(b.pc), b.col)
		elif b.has("d"):
			u.hp = int(u.hp) - int(b.d)
			u.flash = 0.1
			if u.hp <= 0:
				u.last_by = -1
				u.last_sk = ""
				W.kill_enemy(u, u.uk == "minion")

# ---------------------------------------------------------------- towers and the hall
## combat.gd: units that are not ordinary foes. -1: not one; 0: done for this frame; 1: remove it.
func pre(e: Dictionary, dt: float) -> int:
	match str(e.uk):
		"hero":
			return _pre_puppet(e, dt)
		"struct":
			var ch = e.ch
			e.kx = 0.0
			e.kz = 0.0
			e.stun = 0.0
			e.fx = {}
			e.daze = 0.0
			e.sg = 0.0
			e.flash -= dt
			e.iv = 1.0 if _guarded(e) else 0.0
			ch.guard = e.iv > 0.0
			if e.dead:
				e.dt += dt
				ch.dead = minf(1.0, e.dt * 2.0)
				ch.hp = -1.0
				return 0
			if co.host and not over:
				_tower(e, dt)
			ch.position = Vector2(e.x * U, e.z * U)
			ch.flash = 0.85 if e.flash > 0 else 0.0
			ch.hp = maxf(0.0, float(e.hp) / float(e.mhp))
			return 0
	return -1

func _pre_puppet(e: Dictionary, dt: float) -> int:
	var g = co.ghost(int(e.pid))
	if g == null or e.get("gone", false):
		e.dead = true
		return 1
	e.x = g.x
	e.z = g.z
	e.face = g.face
	e.hp = maxi(1, int(g.hp))
	e.mhp = maxi(1, int(g.mh))
	e.dead = bool(g.dead) or bool(g.get("hid", false))
	e.kx = 0.0
	e.kz = 0.0
	e.stun = 0.0
	e.daze = 0.0
	e.sg = 0.0
	e.fx = {}
	e.flash -= dt
	if is_instance_valid(g.ch):
		g.ch.flash = 0.85 if e.flash > 0 else 0.0
	return 0

func _tower(e: Dictionary, dt: float) -> void:
	e.acd -= dt
	e.focus_t -= dt
	if e.acd > 0.0:
		return
	var tm := int(e.tm)
	var R := TOWER_R if e.k == "pvtower" else 6.5
	var tu = null
	var th := -1
	if e.focus_t > 0.0:
		var h = hero_at(int(e.focus))
		if h != null and not h.dead and _hyp(h.x - e.x, h.z - e.z) < R:
			th = int(e.focus)
	if th < 0:
		var bd := R
		for u in W.ALL:
			if u.dead or not u.has("uk") or int(u.tm) == tm or int(u.tm) < 0 or u.uk in ["struct", "hero"]:
				continue
			var d := _hyp(u.x - e.x, u.z - e.z)
			if d < bd:
				bd = d
				tu = u
		if tu == null:
			bd = R
			for h in _heroes(tm):
				var d := _hyp(h[1].x - e.x, h[1].z - e.z)
				if d < bd:
					bd = d
					th = h[0]
	if tu == null and th < 0:
		e.ramp = 0
		e.acd = 0.2
		return
	e.acd = 1.15
	e.ch.shot = 0.3
	var keep: float = {"o": 1.0, "i": 1.2, "b": 1.5}.get(str(e.get("sid", "o")), 1.0)     # the inner tower and the hall hit harder
	if tu != null:
		e.ramp = 0
		co.send({"t": "ts", "e": e.nid, "u": tu.nid})
		_bolt(e, 3.0, tu, TCOL[tm])
		# a bolt keeps its bite: more against later waves, and a part of a hero's own 气血.
		# In 决战 the bolts loosed at 弟子 weaken as the towers do.
		_land.append({"t": FLY, "u": tu, "col": TCOL[tm], "d": int(round(keep * ((52.0 + float(tu.mhp) * 0.05) if tu.uk == "bot" else 36.0 * (1.0 + 0.04 * (mini(wave_n, int(FINAL_T / 25.0)) - 1)) / final_k())))})
	else:
		var dmg := 34.0 * keep * (1.0 + 0.35 * mini(3, int(e.ramp)))
		e.ramp = int(e.ramp) + 1
		var o := {"t": "ts", "e": e.nid, "v": th, "n": snappedf(dmg, 0.1), "pc": 0.05 * keep}
		co.send(o)
		_rx_shot(o)

func _rx_shot(o: Dictionary) -> void:
	var e = co.ents.get(int(o.get("e", -1)))
	if e == null:
		return
	if is_instance_valid(e.ch) and not co.host:
		e.ch.shot = 0.3
	if o.has("u"):
		var u = co.ents.get(int(o["u"]))
		if u != null and not co.host:
			_bolt(e, 3.0, u, TCOL[int(e.tm)])
			_land.append({"t": FLY, "u": u, "col": TCOL[int(e.tm)]})
		return
	var v := int(o.get("v", -1))
	var h = hero_at(v)
	if h == null:
		return
	_bolt(e, 3.0, h, TCOL[int(e.tm)])
	var b := {"t": FLY, "u": h, "col": TCOL[int(e.tm)]}
	if v == co.my_id and not W.P.dead:
		b.n = float(o.get("n", 30.0))
		b.pc = float(o.get("pc", 0.0))
		W.fx_hi.add({"k": "lock", "e": e, "u": h, "y": 3.0, "r": TOWER_R + 0.6, "l": 1.15})
	_land.append(b)

## the host: a hero struck another under a tower, and the tower turns on the striker
func _tower_notice(from: int, v: int) -> void:
	var a = hero_at(from)
	var b = hero_at(v)
	if a == null or b == null:
		return
	var s = _tower_over(team_of(v), b.x, b.z)
	if s != null and _hyp(a.x - s.x, a.z - s.z) < TOWER_R:
		s.focus = from
		s.focus_t = 4.0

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

## rows for the score table: [name, sect, level, felled, fallen, side, mine, bought]
func table() -> Array:
	var r := []
	for id in slots:
		var sl: Dictionary = slots[id]
		var sec := str(sl.sect)
		var lv := int(sl.lv)
		# a hero the game plays buys nothing: it grows with time
		var has: Array = [] if sl["bot"] else sl.get("gear", [])
		if id == co.my_id:
			has = bought.duplicate()
			sec = co.sect
			lv = int(G.S.lv)
		elif co.peers.has(id):
			sec = str(co.peers[id].get("sect", sec))
			lv = int(co.peers[id].get("lv", lv))
		r.append([str(sl.name) + ("（托管）" if sl.bot else ""), sec, lv, int(sl.k), int(sl.d), int(sl.tm), id == co.my_id, int(sl.get("a", 0)), has])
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
	var sv := int(G.S.silver)
	for it in ITEMS:
		if not (it.id in bought) and sv >= int(it.cost):
			return true
	return false

func score() -> Array:
	var s := [0, 0]
	for id in slots:
		s[int(slots[id].tm)] += int(slots[id].k)
	return s

## a player left: the game plays their hero from here on
func left(id: int) -> void:
	drop_puppet(id)
	if not slots.has(id) or over:
		return
	var sl: Dictionary = slots[id]
	if sl.bot:
		return
	sl.bot = true
	if str(sl.sect) == "":
		sl.sect = "武当"
	sl.e = null
	sl.rt = 3.0

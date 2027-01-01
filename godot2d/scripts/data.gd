extends Node
## Game tables. The numbers and text come straight from the web version
## (scripts/data_gen.gd is generated from web-version.html); the conditions
## that were JavaScript arrow functions are translated by hand below.

const GEN := preload("res://scripts/data_gen.gd")

const CLUE = GEN.CLUE
const EVD = GEN.EVD
const EVT = GEN.EVT
var SK: Dictionary = GEN.SK.duplicate(true)
var SECT: Dictionary = GEN.SECT.duplicate(true)
var SECT_ART: Dictionary = GEN.SECT_ART.duplicate(true)
var SECT_LV: Dictionary = GEN.SECT_LV.duplicate(true)
const SECT_LV0 = GEN.SECT_LV0
var SECT_WHO: Dictionary = GEN.SECT_WHO.duplicate(true)
var LESSON: Dictionary = GEN.LESSON.duplicate(true)
const JH_BOOK = GEN.JH_BOOK
const PAGE_RATE = 0.4   # faster than the classic game's
const PAGE_XP = GEN.PAGE_XP
const BOOK_BOSS = GEN.BOOK_BOSS
const BOOK_ELITE = GEN.BOOK_ELITE
const ELITE_RATE = 0.2   # more often than the classic game's
var WC: Dictionary = GEN.WC.duplicate(true)
const CN = GEN.CN
const SKT = GEN.SKT
var SKM: Dictionary = GEN.SKM.duplicate(true)
var EQ: Dictionary = GEN.EQ.duplicate(true)
const RAR = GEN.RAR
var DROPS: Dictionary = GEN.DROPS.duplicate(true)
const SLOTS = GEN.SLOTS
var MOVES: Dictionary = GEN.MOVES.duplicate(true)
const LOOK = GEN.LOOK
const ED = GEN.ED
var AREAS: Dictionary = GEN.AREAS.duplicate(true)
const AMBC = GEN.AMBC
const RAYS = GEN.RAYS
const MIST = GEN.MIST
const TINT = GEN.TINT
const ENDS = GEN.ENDS
var COMBOS: Dictionary = GEN.COMBOS.duplicate(true)
var SKCOL: Dictionary = GEN.SKCOL.duplicate(true)
const WPOS = GEN.WPOS

const AR := 34.0          # arena radius, in world units
const FXGOLD := 0xffd870
const RARC := ["", "#c8c0b0", "#7ad08a", "#6ab0ff", "#ffb050"]
const AREA_ORDER := ["town", "bamboo", "mountain", "marsh", "valley", "dock", "temple", "firefly", "cave", "cliff", "huashan", "beggar", "tang", "kunlun"]

## colours in the tables are written as 0xRRGGBB integers, like the original
static func col(v, a := 1.0) -> Color:
	var i := int(v)
	return Color(((i >> 16) & 255) / 255.0, ((i >> 8) & 255) / 255.0, (i & 255) / 255.0, a)

# ---- conditions: area.kind.id[.mark|.cond] -> Callable -------------------
func _f(k: String):
	return G.S.f.get(k)

## The paired claws use the 3D equipment IDs. Keep these additions out of
## data_gen.gd so a Classic data refresh cannot remove the seventh family.
func _init() -> void:
	WC.talon = {"n": "爪", "art": "血蝎爪法", "col": 0xff6a5a, "trail": 0xff9a8a,
		"tx": "双爪贴身快攻五式，左右交击，收势双爪撕裂。"}
	SKM.talon = "第五重：收势撕裂身前敌人并吸取气血　第十重：会心率 +10%"
	EQ.w15 = {"s": "wep", "n": "精铁爪", "atk": 7, "crit": 0.05, "price": 120, "r": 2,
		"tx": "三刃套在手背，贴身连击。", "look": {"wep": "talon", "blade": 0xd0e5f6, "guard": 0x513129}}
	EQ.w16 = {"s": "wep", "n": "血蝎爪", "atk": 17, "crit": 0.1, "hp": 20, "r": 4,
		"tx": "血蝎教的赤铜爪，爪尖淬成暗红。", "look": {"wep": "talon", "blade": 0xf3704c, "guard": 0x302337, "glow": 0xff454a}}
	DROPS.assassin.append("w15")
	COMBOS.talon = [
		{"d": 0.26, "h": 0.10, "dm": 0.65, "kb": 3, "ang": 130, "r": 2.3},
		{"d": 0.26, "h": 0.10, "dm": 0.65, "kb": 3, "ang": 130, "r": 2.3},
		{"d": 0.30, "h": 0.12, "dm": 0.80, "kb": 4, "ang": 130, "r": 2.4},
		{"d": 0.34, "h": 0.13, "dm": 0.90, "kb": 5, "ang": 150, "r": 2.4},
		{"d": 0.56, "h": 0.28, "dm": 2.00, "kb": 12, "ang": 100, "r": 3.0, "hv": 1, "fin": 1}]
	# 门派争锋: the third art of the nine sects that teach two (same names, numbers and
	# text as godot/data/skills.json). "pv" marks them as arts of the match only: they are
	# in SECT, so they join their sect's 奥义, but not in SECT_ART, so no master teaches them.
	var third := {
		"xiewei": ["血蝎教", "蝎尾刺", "蝎", 20, 7, 0xff4a6a, "血蝎教毒功。身形一矮疾窜而出，指爪如蝎尾般直刺身前，中者毒发麻痹，片刻动弹不得。"],
		"duanlang": ["怒涛刀堂", "断浪斩", "浪", 24, 8, 0x8ad8ff, "怒涛刀堂刀法。大刀横斩，一道刀浪贴地推出，贯穿一线敌人并将其远远推开，破其护体。"],
		"hengsao": ["杨家枪", "横扫千军", "扫", 20, 7, 0xe8f0ff, "杨家枪枪法。长枪抡圆横扫身前半圈，枪杆所过之处敌人尽数扫退，步履迟滞。"],
		"yunxia": ["恒山", "云霞剑阵", "霞", 26, 12, 0xffc8e0, "恒山剑法。以剑气在脚下布成一圈云霞，阵中的自己人气血缓缓回复，闯阵的敌人被剑气不断割伤。"],
		"dubao": ["星宿", "万蛊噬心", "蛊", 24, 9, 0x9aff5a, "星宿毒功。催动内力震出一圈毒劲；已经中毒的敌人毒性立时发作，伤得更重，并被震得动弹不得。"],
		"chuanlin": ["华山", "穿林步", "穿", 18, 6, 0xc7e0ff, "华山身法。人随剑走，一闪穿过身前敌人，沿途一剑带过，破其护体，自己已在数丈之外。"],
		"zuibu": ["丐帮", "醉步连环", "醉", 22, 8, 0xe0b860, "丐帮棍法。脚下踉跄似醉，连进三步，每一步都是一记砸地的重棍，最后一棍砸得敌人眼冒金星。"],
		"huixuan": ["唐门", "回旋镖", "镖", 20, 6, 0xb890ff, "唐门暗器。一枚弯刃旋飞而出，贯穿一线敌人，飞到尽头又折回手中，来回各伤一次。"],
		"binglao": ["昆仑", "寒冰牢", "牢", 26, 10, 0xa8e0ff, "昆仑寒功。一掌遥按，身前地面寒气凝聚，片刻后冰牢拔地而起，把圈里的敌人冻在原地。"],
	}
	for k in third:
		var a: Array = third[k]
		SECT[k] = a[0]
		SK[k] = {"n": a[1], "g": a[2], "q": a[3], "cd": a[4], "tx": a[6], "pv": true}
		SKCOL[k] = a[5]
		SKM[k] = "第五重：威力更大　第十重：威力再增，调息更快"
	_bow_sect()
	_shop_goods()
	for i in COMBOS.talon.size():
		var step: Dictionary = COMBOS.talon[i]
		step.mv = "talon" + str(i)
		step.fx = "rake"
		var contact := float(step.h) / float(step.d)
		MOVES[step.mv] = {"hits": [contact], "tr": [contact - 0.14, contact + 0.1],
			"mv": [0.12, contact, 7.5 if i == 4 else 5.0], "heavy": i == 4}

## The second row of goods in the shops of 青川镇 (3D: data/gear.json, the same).
func _shop_goods() -> void:
	EQ.w20 = {"s": "wep", "n": "秋水剑", "atk": 12, "crit": 0.04, "price": 320, "r": 3, "tx": "剑身如一泓秋水，出鞘无声。", "look": {"wep": "sword", "blade": 14085880, "guard": 3828362, "wlen": 1.12}}
	EQ.w21 = {"s": "wep", "n": "斩马刀", "atk": 14, "kb": 1.35, "price": 340, "r": 3, "tx": "军中斩马用的长刀，沉得压手。", "look": {"wep": "blade", "blade": 13159636, "guard": 8006174}}
	EQ.w22 = {"s": "wep", "n": "开山大刀", "atk": 15, "kb": 1.5, "price": 380, "r": 3, "tx": "刀背厚过手指，一刀能开山石。", "look": {"wep": "glaive", "blade": 13947072, "pole": 3810328, "tassel": 12071470}}
	EQ.w23 = {"s": "wep", "n": "点钢枪", "atk": 13, "crit": 0.03, "price": 330, "r": 3, "tx": "枪尖点了精钢，专破铁甲。", "look": {"wep": "spear", "blade": 15002352, "pole": 5909018, "tassel": 14196784}}
	EQ.w24 = {"s": "wep", "n": "熟铜棍", "atk": 11, "kb": 1.6, "hp": 20, "price": 300, "r": 3, "tx": "熟铜打的长棍，分量十足。", "look": {"wep": "staff", "pole": 11565626, "cap": 6961690}}
	EQ.w25 = {"s": "wep", "n": "鸳鸯双剑", "atk": 12, "crit": 0.07, "price": 340, "r": 3, "tx": "一雌一雄，同炉所出，双剑从不分离。", "look": {"wep": "twin", "blade": 15260908, "guard": 9058906}}
	EQ.w26 = {"s": "wep", "n": "玄铁爪", "atk": 12, "crit": 0.07, "price": 340, "r": 3, "tx": "玄铁打成的爪刃，乌沉沉不见反光。", "look": {"wep": "talon", "blade": 5923960, "guard": 2763314}}
	EQ.w27 = {"s": "wep", "n": "牛角弓", "atk": 12, "crit": 0.04, "price": 350, "r": 3, "tx": "牛角贴胎，弓身短而劲大。", "look": {"wep": "bow", "blade": 3812386, "guard": 14207136}}
	EQ.b10 = {"s": "body", "n": "锁子甲", "def": 8, "hp": 45, "price": 260, "r": 3, "tx": "铁环相扣的软甲，刀砍不进。", "look": {"robe": 4870752, "trim": 12107980, "sash": 2764344, "armor": 1}}
	EQ.b11 = {"s": "body", "n": "明光铠", "def": 10, "hp": 60, "price": 450, "r": 3, "tx": "胸前两面圆护磨得雪亮，日光下晃人眼。", "look": {"robe": 6957602, "trim": 14729312, "sash": 3807764, "plates": 1}}
	EQ.b12 = {"s": "body", "n": "云纹锦袍", "def": 5, "qi": 35, "price": 240, "r": 3, "tx": "锦缎上绣着流云，行气时衣角微动。", "look": {"robe": 3820170, "trim": 15259808, "sash": 2107992}}
	EQ.b13 = {"s": "body", "n": "夜行劲装", "def": 4, "crit": 0.07, "atk": 2, "price": 270, "r": 3, "tx": "黑布窄袖，走夜路最合适。", "look": {"robe": 2106412, "trim": 4872816, "sash": 5906472}}
	EQ.b14 = {"s": "body", "n": "白鹤氅", "def": 7, "hp": 30, "qi": 25, "price": 400, "r": 3, "tx": "阿秀花了三个月才做成的白氅，穿上有几分仙气。", "look": {"robe": 15262938, "trim": 2763312, "sash": 11024944}}
	EQ.h8 = {"s": "head", "n": "精铁战盔", "def": 5, "hp": 25, "price": 200, "r": 3, "tx": "整块精铁打成的战盔，护得严实。", "look": {"hat": "helm", "hatC": 4871264}}
	EQ.h9 = {"s": "head", "n": "逍遥巾", "def": 1, "qi": 15, "price": 60, "r": 2, "tx": "书生爱戴的软巾，戴上心也闲了。", "look": {"hat": "cap", "hatC": 4876938}}
	EQ.h10 = {"s": "head", "n": "碧玉发冠", "qi": 30, "crit": 0.03, "price": 220, "r": 3, "tx": "碧玉雕成的小冠，触手生凉。", "look": {"hat": "crown"}}
	EQ.h11 = {"s": "head", "n": "青纱斗笠", "def": 3, "crit": 0.05, "price": 210, "r": 3, "tx": "青纱垂到肩头，旁人看不清你的眼睛。", "look": {"hat": "veil", "hatC": 3828314}}
	EQ.a11 = {"s": "acc", "n": "平安符", "hp": 25, "price": 50, "r": 2, "tx": "阿秀去寺里求来的平安符，缝在小布袋里。"}
	EQ.a12 = {"s": "acc", "n": "绣花香囊", "hp": 10, "qi": 20, "price": 90, "r": 2, "tx": "绣着兰花的香囊，香气提神。"}
	EQ.a13 = {"s": "acc", "n": "虎头护腕", "atk": 4, "def": 2, "price": 190, "r": 3, "tx": "铁护腕上铸着虎头，出拳更有力。"}
	EQ.a14 = {"s": "acc", "n": "鹰羽坠", "atk": 2, "crit": 0.05, "price": 180, "r": 3, "tx": "一根鹰羽系着红绳，眼快手也快。"}

## 神箭山庄: the bow, its three arts and its master in 青川镇. The names, numbers and
## text are the 3D game's; kept here so a Classic data refresh cannot remove them.
func _bow_sect() -> void:
	var sec := "神箭山庄"
	WC.bow = {"n": "弓", "art": "惊弦弓术", "col": 0xd6ea70, "trail": 0xeef6b0,
		"tx": "四箭连发，远处取敌。第四箭蓄满弓力，贯穿一线。"}
	SKM.bow = "第五重：第四箭命中时炸开，波及身旁敌人　第十重：会心率 +10%"
	# the plain weapon of each kind (Arts.STARTER)
	EQ.w28 = {"s": "wep", "n": "粗铁刀", "r": 1, "start": 1, "tx": "乡下铁匠打的单刀，口子钝些，够用。", "look": {"wep": "blade", "blade": 11120822, "guard": 4864554}}
	EQ.w29 = {"s": "wep", "n": "旧大刀", "r": 1, "start": 1, "tx": "刀杆磨得发亮的旧大刀，不知换过几任主人。", "look": {"wep": "glaive", "blade": 10791600, "pole": 5914664}}
	EQ.w30 = {"s": "wep", "n": "木杆枪", "r": 1, "start": 1, "tx": "练武场上人手一杆的长枪，枪头是熟铁的。", "look": {"wep": "spear", "blade": 11186872, "pole": 9071168, "tassel": 10107434}}
	EQ.w31 = {"s": "wep", "n": "哨棒", "r": 1, "start": 1, "tx": "赶夜路的人手里常有的一根哨棒。", "look": {"wep": "staff", "pole": 8018486}}
	EQ.w32 = {"s": "wep", "n": "双短剑", "r": 1, "start": 1, "tx": "一对练手的短剑，轻巧不费力。", "look": {"wep": "twin", "blade": 11844802, "guard": 5916208}}
	EQ.w33 = {"s": "wep", "n": "皮套铁爪", "r": 1, "start": 1, "tx": "皮护手上钉了三根铁刺，简陋，却够狠。", "look": {"wep": "talon", "blade": 10134184, "guard": 4862498}}
	EQ.w17 = {"s": "wep", "n": "桑木弓", "r": 1, "start": 1, "tx": "猎户常用的桑木弓，弦软易开。",
		"look": {"wep": "bow", "blade": 0x8a5a2a, "guard": 0xd8c890}}
	EQ.w18 = {"s": "wep", "n": "铁胎弓", "atk": 9, "price": 150, "r": 2, "tx": "铁胎裹筋，弓力沉雄，箭去如电。",
		"look": {"wep": "bow", "blade": 0x4a5a6a, "guard": 0x2a2a30}}
	EQ.w19 = {"s": "wep", "n": "惊弦", "atk": 15, "crit": 0.08, "r": 4, "tx": "神箭山庄庄主的佩弓。弦响时，雁阵也要惊散。",
		"look": {"wep": "bow", "blade": 0xe8e0c8, "guard": 0x2f5a3c, "glow": 0xd6ea70}}
	# every plain attack looses an arrow: "r" is how far it flies, "ang" the cone it looks for a foe in
	COMBOS.bow = [
		{"d": 0.40, "h": 0.16, "dm": 0.80, "kb": 3, "ang": 60, "r": 14.0, "fx": "shot"},
		{"d": 0.40, "h": 0.16, "dm": 0.85, "kb": 3, "ang": 60, "r": 14.0, "fx": "shot"},
		{"d": 0.50, "h": 0.20, "dm": 0.60, "kb": 3, "ang": 60, "r": 14.0, "fx": "shot", "n": 2},
		{"d": 0.74, "h": 0.40, "dm": 2.00, "kb": 12, "ang": 60, "r": 18.0, "fx": "shot", "hv": 1, "fin": 1, "pierce": 1}]
	for i in COMBOS.bow.size():
		var step: Dictionary = COMBOS.bow[i]
		step.mv = "bow" + str(i)
		var loose := float(step.h) / float(step.d)
		MOVES[step.mv] = {"hits": [loose], "tr": [loose - 0.1, loose + 0.1], "mv": [0.0, 0.0, 0.0], "heavy": i == 3}
	var arts := {
		"lianzhu": ["连珠箭", "珠", 16, 5.0, 0xd6ea70, "神箭山庄入门弓术。一口气连发五箭，箭箭咬着前一箭的尾羽；出箭时可用摇杆转向。",
			"第五重：连发七箭　第十重：最后一箭贯穿敌人，并将其击退"],
		"chuanyun": ["穿云箭", "云", 24, 8.0, 0xbff0ff, "神箭山庄绝技。按住蓄力，松手一箭贯穿一线上所有敌人，中者破甲。",
			"第五重：箭痕不散，再伤一次　第十重：蓄满时必定会心"],
		"jianyu": ["箭雨", "雨", 26, 11.0, 0xe8f0a0, "朝天一箭，化作箭雨落在身前一片地上，圈中的敌人连连中箭、行动迟缓。",
			"第五重：威力更大　第十重：威力再增，调息更快"],
	}
	for k in arts:
		var a: Array = arts[k]
		SECT[k] = sec
		SK[k] = {"n": a[0], "g": a[1], "q": a[2], "cd": a[3], "tx": a[5]}
		SKCOL[k] = a[4]
		SKM[k] = a[6]
	SK.jianyu.pv = true            # the sect's third art, taught only in 门派争锋
	SECT_ART[sec] = ["lianzhu", "chuanyun"]
	SECT_LV[sec] = [0, 6]
	SECT_WHO[sec] = "神箭山庄庄主 岳惊弦"
	LESSON.chuanyun = "弓开如满月，心静如止水。这一式「穿云箭」拿去——蓄得越满，去得越远。这张「惊弦」跟了我二十年，你带着它走。"
	AREAS.town.npcs.append({"id": "yue", "n": "岳惊弦", "x": 8.5, "z": 4.9, "face": 1.0, "dlg": "yue",
		"look": {"robe": 0x2f5a3c, "trim": 0xd8c890, "sash": 0x8a5a2a, "hair": 0x1a1410, "beard": 0x1a1410, "band": 0xd6ea70,
			"wep": "bow", "blade": 0xe8e0c8, "guard": 0x2f5a3c, "slung": true, "scale": 1.04}})

var COND := {}

func _ready() -> void:
	var F := func(k): return G.S.f.get(k)
	var has := func(k): return G.has(k)
	COND = {
		"town.exit.valley": func(): return G.clue_n() >= 2 or F.call("dusk"),
		"town.npc.qian.mark": func(): return F.call("q_wine") and not F.call("wine") and not has.call("arc"),
		"town.npc.hu.mark": func(): return int(G.S.f.get("ore", 0)) == 1 or (G.S.sw < 3 and G.S.silver >= [30, 70, 120][G.S.sw]),
		"cave.npc.jianchi.mark": func(): return not F.call("jianchi"),
		"town.npc.lei.mark": func(): return (not F.call("q_bandit") and not F.call("bandit")) or (F.call("bandit") == "fought" and not F.call("reward")),
		"town.npc.xiu.mark": func(): return not F.call("xiu"),
		"town.npc.dou.mark": func(): return not F.call("dou"),
		"town.npc.yue.mark": func(): return (not has.call("lianzhu") and G.S.silver >= Dlg.yue_price()) or G.sect_ready("神箭山庄"),
		"town.trig.shen": func(): return G.ev_n() >= 2 and not F.call("shen"),
		"bamboo.npc.zhu.mark": func(): return not has.call("arc"),
		"bamboo.npc.zhaoN.cond": func(): return F.call("bandit") == "joined",
		"bamboo.npc.lansha.mark": func(): return G.S.al < 40 and ((not F.call("xx") and G.S.silver >= 80) or (F.call("xx") and not F.call("xx2") and G.S.lv >= 7)),
		"bamboo.trig.zhao": func(): return not F.call("bandit"),
		"bamboo.spawn": func(): return F.call("bandit") != "joined",
		"mountain.npc.he.cond": func(): return F.call("elder") != "enemy",
		"mountain.npc.he.mark": func(): return ((not has.call("palm") or G.origin_owes("武当")) and not (F.call("spar") == 1)) or G.sect_ready("武当"),
		"mountain.npc.d1.cond": func(): return F.call("elder") != "enemy" and G.S.al > -25 and F.call("spar") != 1,
		"mountain.npc.d2.cond": func(): return F.call("elder") != "enemy" and G.S.al > -25 and F.call("spar") != 1,
		"mountain.trig.he": func(): return G.S.al <= -25 and not F.call("elder") and not has.call("palm"),
		"mountain.spawn.0": func(): return F.call("cult") != "joined",
		"mountain.spawn.1": func(): return F.call("cult") != "joined",
		"mountain.spawn.2": func(): return G.S.al <= -25 or F.call("elder") == "enemy",
		"mountain.spawn.3": func(): return G.S.al <= -25 or F.call("elder") == "enemy",
		"marsh.npc.liu.cond": func(): return F.call("cult") != "fought",
		"marsh.npc.liu.mark": func(): return not F.call("cult") or G.sect_ready("血蝎教"),
		"marsh.spawn.3": func(): return F.call("cult") != "joined",
		"marsh.spawn.4": func(): return F.call("cult") != "joined",
		"marsh.spawn.5": func(): return F.call("cult") != "joined",
		"valley.trig.jian": func(): return not F.call("vboss") and (not F.call("stele") or F.call("hall") == "done" or F.call("dusk")),
		"valley.spawn.2": func(): return F.call("stele") and not F.call("vboss"),
		"marsh.exit.cliff": func(): return not not F.call("shen"),
		"cliff.npc.zuoshi.cond": func(): return not F.call("zuoshi"),
		"cliff.npc.wuxiang.cond": func(): return F.call("hall") != "done",
		"cliff.npc.aheng.cond": func(): return F.call("hall") == "done",
		"cliff.npc.aheng.mark": func(): return not F.call("aheng"),
		"cliff.trig.zuoshi": func(): return not F.call("zuoshi"),
		"cliff.trig.wuxiang": func(): return F.call("zuoshi") and F.call("hall") != "done",
		"cliff.spawn.0": func(): return F.call("hall") != "done",
		"cliff.spawn.1": func(): return F.call("hall") != "done",
		"cliff.spawn.2": func(): return F.call("hall") != "done",
		"cliff.spawn.3": func(): return F.call("hall") != "done",
		"valley.spawn.0": func(): return not F.call("vboss"),
		"valley.spawn.1": func(): return not F.call("vboss"),
		"dock.npc.yang.cond": func(): return F.call("dock") != "huo",
		"dock.npc.yang.mark": func(): return not F.call("dock") or (F.call("reed") and not F.call("yangZ")) or G.sect_ready("杨家枪"),
		"dock.npc.huo.cond": func(): return F.call("dock") != "yang",
		"dock.npc.huo.mark": func(): return not F.call("dock") or (F.call("reed") and not F.call("huoZ")) or G.sect_ready("怒涛刀堂"),
		"dock.npc.yu.mark": func(): return F.call("dock") == "q" and not F.call("yu"),
		"dock.npc.jinglan.mark": func(): return G.S.al > -30 and ((not F.call("hs") and G.S.silver >= 30) or (F.call("hs") and not F.call("hs2") and (F.call("reed") or G.S.lv >= 7))),
		"dock.trig.reeds": func(): return F.call("yu") and not F.call("reed"),
		"dock.spawn": func(): return not F.call("reed"),
		"temple.npc.liao.cond": func(): return F.call("temple") != "enemy",
		"temple.npc.liao.mark": func(): return not F.call("temple") or F.call("temple") == "trial" or G.sect_ready("少林"),
		"temple.npc.jing.cond": func(): return F.call("temple") != "enemy",
		"temple.npc.shami.cond": func(): return F.call("temple") != "enemy",
		"temple.spawn.0": func(): return (G.S.al <= -30 and not F.call("atone")) or F.call("temple") == "enemy",
		"temple.spawn.1": func(): return F.call("temple") == "enemy",
		"firefly.npc.su.mark": func(): return (not F.call("grove") and F.call("face") != "joined" and not F.call("q_grove")) or (F.call("grove") and not F.call("suZ")) or G.sect_ready("峨眉"),
		"firefly.npc.die.cond": func(): return not not F.call("grove"),
		"firefly.trig.grove": func(): return not F.call("grove") and F.call("face") != "joined",
		"firefly.spawn.0": func(): return not F.call("grove") and F.call("face") != "joined",
		"firefly.spawn.1": func(): return not F.call("grove") and F.call("face") != "joined",
		# the four further sects: 0 not met, 1 trial under way, 2 friend, 9 enemy
		"huashan.npc.gu.cond": func(): return F.call("hua") != 9,
		"huashan.npc.gu.mark": func(): return not has.call("guajian") or G.sect_ready("华山"),
		"huashan.npc.hs1.cond": func(): return F.call("hua") != 9 and F.call("hua") != 1,
		"huashan.npc.hs2.cond": func(): return F.call("hua") != 9 and F.call("hua") != 1,
		"huashan.trig.gu": func(): return G.S.al <= -25 and not F.call("hua"),
		"huashan.spawn.0": func(): return F.call("hua") == 9,
		"huashan.spawn.1": func(): return F.call("hua") == 9,
		"beggar.npc.ge.cond": func(): return F.call("gb") != 9,
		"beggar.npc.ge.mark": func(): return not has.call("lianhua") or G.sect_ready("丐帮"),
		"beggar.npc.gb1.cond": func(): return F.call("gb") != 9,
		"beggar.npc.gb2.cond": func(): return F.call("gb") != 9,
		"beggar.trig.ge": func(): return G.S.al <= -25 and not F.call("gb"),
		"beggar.spawn.0": func(): return F.call("gb") == 9,
		"beggar.spawn.1": func(): return F.call("gb") == 9,
		"beggar.spawn.2": func(): return F.call("gb") != 2 and F.call("gb") != 9,
		"tang.npc.tangqi.cond": func(): return F.call("tm") != 9,
		"tang.npc.tangqi.mark": func(): return not has.call("xingyu") or G.sect_ready("唐门"),
		"tang.npc.tm1.cond": func(): return F.call("tm") != 9,
		"tang.npc.tm2.cond": func(): return F.call("tm") != 9,
		"tang.spawn.0": func(): return F.call("tm") == 9,
		"tang.spawn.1": func(): return F.call("tm") == 9,
		"kunlun.npc.nie.mark": func(): return not has.call("hanfeng") or G.sect_ready("昆仑"),
	}

## look up a condition; missing ones are always true
func cond(key: String) -> bool:
	var c = COND.get(key)
	if c == null:
		return true
	return bool(c.call())

func has_cond(key: String) -> bool:
	return COND.has(key)

func exit_msg(area: String, to: String) -> String:
	if area == "town" and to == "valley":
		return "谷口剑气森然。你需要至少两条线索才能破开封印（已有 " + str(G.clue_n()) + "/3）"
	if area == "marsh" and to == "cliff":
		return "泽南雾瘴深重，辨不清路。（先查清无面堂的底细）"
	return ""

## the spawn condition for spawn group i of an area
func spawn_key(area: String, i: int) -> String:
	if COND.has(area + ".spawn." + str(i)):
		return area + ".spawn." + str(i)
	if COND.has(area + ".spawn") and (area == "bamboo" or area == "dock"):
		return area + ".spawn"
	return ""

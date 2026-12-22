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
const SECT_ART = GEN.SECT_ART
const SECT_LV = GEN.SECT_LV
const SECT_LV0 = GEN.SECT_LV0
const SECT_WHO = GEN.SECT_WHO
const LESSON = GEN.LESSON
const JH_BOOK = GEN.JH_BOOK
const PAGE_RATE = 0.4   # faster than the classic game's
const PAGE_XP = GEN.PAGE_XP
const BOOK_BOSS = GEN.BOOK_BOSS
const BOOK_ELITE = GEN.BOOK_ELITE
const ELITE_RATE = GEN.ELITE_RATE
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
const AREAS = GEN.AREAS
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
	for i in COMBOS.talon.size():
		var step: Dictionary = COMBOS.talon[i]
		step.mv = "talon" + str(i)
		step.fx = "rake"
		var contact := float(step.h) / float(step.d)
		MOVES[step.mv] = {"hits": [contact], "tr": [contact - 0.14, contact + 0.1],
			"mv": [0.12, contact, 7.5 if i == 4 else 5.0], "heavy": i == 4}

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

class_name Arts
## How each martial art is played beyond a single press: its role, whether it can be
## charged, held, pressed a second time or kept in time, and the empowered blow
## (借势) each sect's arts leave behind. The moves themselves live in hero.gd.

const ROLE := {
	"dash": "位移", "arc": "爆发", "lie": "爆发", "xuan": "持续", "zhi": "印记", "gui": "护体",
	"palm": "控制", "liuyun": "持续", "chunyang": "爆发",
	"bell": "护体", "fuhu": "爆发", "fanyin": "控制",
	"fly": "印记", "qingying": "位移", "hanyue": "控制",
	"guajian": "位移", "luoyan": "爆发",
	"hanfeng": "控制", "binghe": "爆发",
	"chun": "护体", "lian": "护体",
	"lianhua": "控制", "pofeng": "爆发",
	"xingyu": "印记", "jili": "控制",
	"star": "爆发", "qianxing": "持续",
	"tide": "爆发", "juanchao": "持续",
	"dupalm": "印记", "duwu": "持续",
	"claw": "持续", "xiegou": "控制",
}
const ROLE_COL := {"位移": Color(0.56, 0.86, 1.0), "控制": Color(0.78, 0.66, 1.0), "爆发": Color(1.0, 0.6, 0.4),
	"持续": Color(1.0, 0.85, 0.45), "护体": Color(0.55, 1.0, 0.65), "印记": Color(1.0, 0.6, 0.85)}

## hold the button to gather strength (seconds to full)
const CHARGE := ["palm", "chunyang", "fanyin", "lie", "binghe", "chun"]
const CHARGE_T := 1.1
## keep the button down to keep the move going: art -> extra seconds at most
const HOLD := {"xuan": 1.3, "lianhua": 1.1, "juanchao": 1.5, "gui": 3.0}
const HOLD_QI := 9.0          # 内力 a second while it is kept going
## a second press does something else
const STAGE2 := ["dash", "liuyun", "bell", "guajian", "lian", "xingyu", "jili", "star", "tide", "duwu", "xiegou"]
## press the art again in time with its blows
const BEAT := ["fuhu", "luoyan"]
## tap attack during the art to add to it
const TAPS := ["pofeng", "qianxing"]

## what the second press is called, shown on the button while it waits
const S2_NAME := {"dash": "回", "liuyun": "射", "bell": "震", "guajian": "回", "lian": "绽", "xingyu": "退",
	"jili": "爆", "star": "回", "tide": "砸", "duwu": "爆", "xiegou": "扑"}

## One line on how to get the most from an art (the 武学 page and the lesson card).
const HOW := {
	"dash": "二段：两秒内再按一次，沿原路闪回出发的地方。",
	"arc": "衔接：刚用完燕回步就出剑，一次斩出三道月弧。",
	"lie": "蓄力：按住不放，拳劲越蓄越大，震得更远更狠；轻点则立刻出拳。",
	"xuan": "按住：按住不放可以一直踢下去，只是每一息都耗内力。",
	"zhi": "点穴：被封穴的敌人，挨你下一门武学必定会心。",
	"gui": "按住：按住不放可以继续调息，回复更久，只是不能走动。",
	"palm": "蓄力：按住不放，云手牵引得更远，一推也更重。",
	"liuyun": "二段：剑阵转动时再按一次，剑气齐射向附近的敌人。",
	"chunyang": "蓄力：按住不放，剑罡更长更宽，威力更大。",
	"bell": "二段：金钟还在时再按一次，把钟震碎伤敌；金钟替你挡下的伤害越多，这一震越重。",
	"fuhu": "合拍：出拳途中跟着拳势再按，按在点子上的那一拳加倍沉重。",
	"fanyin": "蓄力：按住不放，声浪荡得更远，震慑得更久。",
	"fly": "印记：每根针在敌人身上留下一枚梅花印，最多三枚。青萍掠影会引爆它，寒月凝霜会借它冻得更久。",
	"qingying": "引爆：掠到带梅花印的敌人身前，印记炸开，伤害大增；这一招杀了人，立刻可以再用。",
	"hanyue": "借印：带梅花印的敌人，冻住的时间加倍。",
	"guajian": "二段：刺出后再按一次，回身沿原路再贯一剑，退回原处。",
	"luoyan": "合拍：三剑各按一次，按在点子上的那一剑更沉；对流血的敌人，第三剑伤害大增。",
	"hanfeng": "三连：可以连扫三次才进入调息，连中三次就把人冻住。",
	"binghe": "蓄力：按住不放，冰棱延伸得更远；打在已冻住的敌人身上，碎冰重创。",
	"chun": "蓄力：按住不放，回复得更多；溢出的气血化作一层护体真气。",
	"lian": "二段：护法还在时再按一次，金莲绽开，把四周敌人推开震伤。",
	"lianhua": "按住：按住不放可以多扫几圈，边扫边走。",
	"pofeng": "连点：乱棍途中连点「攻」，每点一下棍势更猛，收势那一砸跟着加重。",
	"xingyu": "二段：撒出后再按一次，向后一跃，再补一把铁莲子。",
	"jili": "二段：蒺藜还在地上时再按一次，引爆机关，圈里的敌人尽数炸伤。",
	"star": "二段：佯退的那一瞬再按一次，回身最快、这一枪最狠；早按也能立刻回枪。",
	"qianxing": "连点：出枪时连点「攻」，可以多刺几枪再挑飞。",
	"tide": "二段：人在半空时再按一次，就地砸下，震伤身边一圈敌人。",
	"juanchao": "按住：按住不放可以一直转下去，松手时甩出一道潮浪。",
	"dupalm": "叠毒：每中一掌毒性更深。星砂毒雾可以把毒一次引爆。",
	"duwu": "二段：毒雾还在时再按一次，引爆毒雾，雾里中毒的敌人伤得更重。",
	"claw": "嗜血：自己气血越少，吸回来的越多。",
	"xiegou": "二段：钩中后再按一次，不把人扯过来，自己顺着钩索扑过去。",
}

## Each sect's 借势: [name, what the next blow does]
const EMP := {
	"武当": ["借力", "把敌人远远推开，并回复内力"],
	"少林": ["刚劲", "沉重一击，敌人的气绝条涨得加倍"],
	"峨眉": ["连刺", "一击变两击"],
	"华山": ["险锋", "对流血的敌人必定会心"],
	"昆仑": ["寒劲", "附上一层寒霜"],
	"恒山": ["慈航", "打中后回复少许气血"],
	"丐帮": ["扫堂", "扫得敌人眼冒金星"],
	"唐门": ["袖箭", "顺手打出一枚淬毒袖箭，可及远处"],
	"杨家枪": ["贯枪", "枪劲贯穿身前一线"],
	"怒涛刀堂": ["浪斩", "斩出一道潮浪"],
	"星宿": ["淬毒", "让敌人中毒"],
	"血蝎教": ["嗜血", "吸取敌人气血"],
	"江湖": ["借势", "伤害更高"],
}
const EMP_T := 3.0

static func sect(k: String) -> String:
	return str(Game.sect_of.get(k, "江湖"))

static func role(k: String) -> String:
	return str(ROLE.get(k, ""))

## The short label for how an art is pressed: 蓄力, 按住, 二段, 合拍, 连点
static func input_tag(k: String) -> String:
	if k in CHARGE:
		return "蓄力"
	if HOLD.has(k):
		return "按住"
	if k in STAGE2:
		return "二段"
	if k in BEAT:
		return "合拍"
	if k in TAPS:
		return "连点"
	return ""

## What an art's button should show right now:
## {"g": glyph to show instead, "ring": 0..1 charge, "pulse": bool, "tag": small corner text}
static func btn(hero: Node, k: String) -> Dictionary:
	var o := {"g": "", "ring": -1.0, "pulse": false, "tag": ""}
	if hero == null:
		return o
	var now: float = Game.world.now if Game.world else 0.0
	if not hero.st2.is_empty() and hero.st2["k"] == k and now < float(hero.st2["until"]):
		o["g"] = str(S2_NAME.get(k, ""))
		o["pulse"] = true
	if not hero.charge.is_empty() and hero.charge["k"] == k:
		o["ring"] = clampf(float(hero.charge["t"]) / CHARGE_T, 0.0, 1.0)
	if k == "hanfeng" and not hero.multi.is_empty() and now < float(hero.multi["until"]):
		o["tag"] = str(3 - int(hero.multi["n"]))
		o["pulse"] = true
	if not hero.cast.is_empty() and str(hero.cast.get("k", "")) == k and (HOLD.has(k) or k in BEAT):
		o["pulse"] = true
	return o

## The 借势 waiting on the next plain blow: [name, colour, 0..1 left] or []
static func emp_now(hero: Node) -> Array:
	if hero == null or hero.emp.is_empty() or Game.world == null:
		return []
	var left: float = float(hero.emp["until"]) - Game.world.now
	if left <= 0.0:
		return []
	var s := str(hero.emp["sect"])
	return [str(EMP[s][0]), Color(0.72, 0.85, 1.0), clampf(left / EMP_T, 0.0, 1.0)]

## The lesson shown when an art is learned: [title, body in bbcode]
static func lesson(k: String) -> Array:
	var s := sect(k)
	var body := ""
	var r := role(k)
	if r != "":
		body += "[color=#%s]【%s】[/color]　" % [(ROLE_COL[r] as Color).to_html(false), Lang.t(r)]
	body += Lang.t(str(Game.skills[k].get("tx", ""))) + "\n\n"
	if HOW.has(k):
		body += "[color=#ffe6b8]◆ %s[/color]\n\n" % Lang.t(str(HOW[k]))
	var e: Array = EMP[s]
	body += "[color=#b8d8ff]◆ %s[/color]" % (Lang.t("借势·%s：用完这一招的三秒内，下一记普通攻击%s。") % [Lang.t(str(e[0])), Lang.t(str(e[1]))])
	var mates: Array = []
	for mk in Game.sects["arts"].get(s, []):
		if mk != k and Game.skills.has(mk):
			mates.append(mk)
	if mates.size():
		var names := []
		for m in mates:
			names.append("「%s」" % Lang.t(Game.sk_name(m)))
		body += "\n\n[color=#ffd27a]◆ %s[/color]" % (Lang.t("奥义：与%s四秒内先后使出，后一招化为奥义。") % Lang.t("、").join(names))
	return [Lang.t(Game.sk_name(k)), body]

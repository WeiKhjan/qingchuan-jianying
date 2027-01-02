extends RefCounted
## How each martial art is played beyond a single press: its role, whether it can be
## charged, held, pressed a second time or kept in time, and the empowered blow
## (借势) each sect's arts leave behind. The moves themselves live in combat.gd.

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
	"lianzhu": "持续", "chuanyun": "爆发", "jianyu": "控制",
	"xiewei": "控制", "duanlang": "爆发", "hengsao": "控制", "yunxia": "护体", "dubao": "爆发",
	"chuanlin": "位移", "zuibu": "控制", "huixuan": "爆发", "binglao": "控制",
}
const ROLE_COL := {"位移": 0x8fdbff, "控制": 0xc7a8ff, "爆发": 0xff9966,
	"持续": 0xffd973, "护体": 0x8cffa6, "印记": 0xff99d9}

## hold the button to gather strength (seconds to full)
const CHARGE := ["palm", "chunyang", "fanyin", "lie", "binghe", "chun", "chuanyun"]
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
	"pofeng": "乱棍途中连按攻击键，每按一下棍势更猛，收势那一砸跟着加重。",
	"xingyu": "二段：撒出后再按一次，向后一跃，再补一把铁莲子。",
	"jili": "二段：蒺藜还在地上时再按一次，引爆机关，圈里的敌人尽数炸伤。",
	"star": "二段：佯退的那一瞬再按一次，回身最快、这一枪最狠；早按也能立刻回枪。",
	"qianxing": "出枪时连按攻击键，可以多刺几枪再挑飞。",
	"tide": "二段：人在半空时再按一次，就地砸下，震伤身边一圈敌人。",
	"juanchao": "按住：按住不放可以一直转下去，松手时甩出一道潮浪。",
	"dupalm": "叠毒：每中一掌毒性更深。星砂毒雾可以把毒一次引爆。",
	"duwu": "二段：毒雾还在时再按一次，引爆毒雾，雾里中毒的敌人伤得更重。",
	"claw": "嗜血：自己气血越少，吸回来的越多。",
	"xiegou": "二段：钩中后再按一次，不把人扯过来，自己顺着钩索扑过去。",
	"lianzhu": "转向：出箭时推摇杆，箭随你转，可以扫过一排敌人；锁定敌人时箭箭追着他去。",
	"chuanyun": "蓄力：按住不放，弓越拉越满，箭去得更远、更重；一线上的敌人全数破甲。",
	"jianyu": "落点：箭雨落在身前八步；锁定了近处的敌人，就落在他脚下。",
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
	"神箭山庄": ["回马箭", "化作三支箭，扇面射出"],
	"江湖": ["乘势", "伤害更高"],
}
const EMP_T := 3.0

static func sect(k: String) -> String:
	return str(D.SECT.get(k, "江湖"))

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
static func btn(W, k: String) -> Dictionary:
	var o := {"g": "", "ring": -1.0, "pulse": false, "tag": ""}
	if W == null or W.P.is_empty():
		return o
	var P: Dictionary = W.P
	var s2 = P.get("st2")
	if s2 != null and s2.k == k and W.now < s2.until:
		o.g = str(S2_NAME.get(k, ""))
		o.pulse = true
	var ch = P.get("charge")
	if ch != null and ch.k == k:
		o.ring = clampf(ch.t / CHARGE_T, 0.0, 1.0)
	var mu = P.get("multi")
	if k == "hanfeng" and mu != null and W.now < mu.until:
		o.tag = str(3 - int(mu.n))
		o.pulse = true
	if P.get("cast") != null and P.cast.k == k and (HOLD.has(k) or k in BEAT):
		o.pulse = true
	return o

## The 借势 waiting on the next plain blow: [name, 0..1 left] or []
static func emp_now(W) -> Array:
	if W == null or W.P.is_empty() or W.P.get("emp") == null:
		return []
	var left: float = W.P.emp.until - W.now
	if left <= 0.0:
		return []
	return [str(EMP[W.P.emp.sect][0]), clampf(left / EMP_T, 0.0, 1.0)]

## The lesson shown when an art is learned: lines of [colour, text]
static func lesson(k: String) -> Array:
	var s := sect(k)
	var out := []
	out.append([0xe8dcc0, str(D.SK[k].tx)])
	if HOW.has(k):
		out.append([0xffe6b8, "◆ " + str(HOW[k])])
	var e: Array = EMP[s]
	out.append([0xb8d8ff, "◆ 借势·%s：用完这一招的三秒内，下一记普通攻击%s。" % [e[0], e[1]]])
	var names := []
	for m in D.SECT_ART.get(s, []):
		if m != k and D.SK.has(m):
			names.append("「%s」" % D.SK[m].n)
	if names.size():
		out.append([0xffd27a, "◆ 奥义：与%s四秒内先后使出，后一招化为奥义。" % "、".join(names)])
	return out

# ---------------------------------------------------------------- 兵器: what an art is used with
## An art of a sect is made for that sect's weapon and cannot be used with another in hand.
## What is not listed here (steps, fists, healing and guarding) needs none.
const WIELD := {
	"arc": ["sword"], "palm": ["sword"], "liuyun": ["sword"], "chunyang": ["sword"],
	"guajian": ["sword"], "luoyan": ["sword"], "chuanlin": ["sword"], "yunxia": ["sword"],
	"fly": ["twin"], "qingying": ["twin"], "hanyue": ["twin"],
	"xingyu": ["twin"], "jili": ["twin"], "huixuan": ["twin"],
	"hanfeng": ["blade", "sword"], "binghe": ["blade", "sword"], "binglao": ["blade", "sword"],
	"tide": ["glaive", "blade"], "juanchao": ["glaive", "blade"], "duanlang": ["glaive", "blade"],
	"star": ["spear"], "qianxing": ["spear"], "hengsao": ["spear"],
	"fuhu": ["staff"], "fanyin": ["staff"], "lianhua": ["staff"], "pofeng": ["staff"], "zuibu": ["staff"],
	"claw": ["talon"], "xiegou": ["talon"], "xiewei": ["talon"], "dupalm": ["talon"], "duwu": ["talon"], "dubao": ["talon"],
	"lianzhu": ["bow"], "chuanyun": ["bow"], "jianyu": ["bow"],
}
## The plain weapon of each kind: what a disciple sets out with, and what a master hands
## over with the first art that needs one.
const STARTER := {"sword": "w0", "blade": "w28", "glaive": "w29", "spear": "w30", "staff": "w31", "twin": "w32", "talon": "w33", "bow": "w17"}
const SECT_WC := {"武当": "sword", "少林": "staff", "峨眉": "twin", "血蝎教": "talon", "怒涛刀堂": "glaive", "杨家枪": "spear",
	"恒山": "sword", "星宿": "talon", "华山": "sword", "丐帮": "staff", "唐门": "twin", "昆仑": "blade", "神箭山庄": "bow"}
static var any_weapon := false         # the tests of the arts themselves set this

static func wield(k: String) -> Array:
	return WIELD.get(k, [])

static func fits(k: String, wc := "") -> bool:
	return any_weapon or not WIELD.has(k) or (wc if wc != "" else G.wc_cur()) in WIELD[k]

## Keep the movement key familiar, then offer learned weapon arts before
## filling spare slots with general techniques. Only hand-edited bars are
## pinned, so learning a weapon art can still displace an automatic filler.
static func bar_for(st: Dictionary, wc: String, book: Dictionary) -> Array:
	if st.art_bars.has(wc):
		return st.art_bars[wc].duplicate()
	var weapon := []
	var general := []
	for k in st.known:
		if not book.has(k) or not fits(k, wc):
			continue
		var group := weapon if k == "dash" or WIELD.has(k) else general
		if not group.has(k):
			group.append(k)
	return (weapon + general).slice(0, 4)

## Old saves had one mixed bar. Retain valid bindings and replace any
## unusable entries with matching arts. An intentionally empty bar is valid.
static func restore_bars(st: Dictionary, wc: String, book: Dictionary, saved) -> void:
	var legacy := not saved is Dictionary
	var bars: Dictionary = {wc: st.sk} if legacy else saved
	st.art_bars = {}
	for family in bars:
		if not STARTER.has(family) or not bars[family] is Array:
			continue
		var kept := []
		for k in bars[family]:
			if book.has(k) and k in st.known and fits(k, family) and not kept.has(k):
				kept.append(k)
			if kept.size() == 4:
				break
		if legacy:
			var defaults := bar_for(st, wc, book)
			if kept.size() < st.sk.size():
				for k in defaults:
					if kept.size() < 4 and not kept.has(k):
						kept.append(k)
			if kept == defaults:
				continue
		st.art_bars[family] = kept
	st.sk = bar_for(st, wc, book)

## A new lesson can fill a free slot, never overwrite a chosen binding.
static func learned_art(st: Dictionary, wc: String, book: Dictionary, k: String) -> void:
	for family in st.art_bars:
		var bar: Array = st.art_bars[family]
		if bar.size() < 4 and fits(k, family) and not bar.has(k):
			bar.append(k)
	if fits(k, wc):
		st.sk = bar_for(st, wc, book)

## "剑", "大刀或刀"; "" when any will do
static func wield_txt(k: String) -> String:
	return "或".join(wield(k).map(func(w): return str(D.WC[w]["n"])))

static func sect_weapon(sec: String) -> String:
	return str(STARTER[SECT_WC.get(sec, "sword")])

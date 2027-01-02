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
	"lianzhu": "持续", "chuanyun": "爆发", "jianyu": "控制",
	# 门派争锋: each sect's third art
	"xiewei": "控制", "duanlang": "爆发", "hengsao": "爆发", "yunxia": "护体", "dubao": "爆发",
	"chuanlin": "位移", "zuibu": "控制", "huixuan": "持续", "binglao": "控制",
}
const ROLE_COL := {"位移": Color(0.56, 0.86, 1.0), "控制": Color(0.78, 0.66, 1.0), "爆发": Color(1.0, 0.6, 0.4),
	"持续": Color(1.0, 0.85, 0.45), "护体": Color(0.55, 1.0, 0.65), "印记": Color(1.0, 0.6, 0.85)}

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
	"xiewei": "突进：窜出去的那一下可以追人，也可以穿过空当逃开；刺中的人中毒并麻痹片刻。",
	"duanlang": "贯穿：刀浪又宽又远，对着一整条兵线斩出去最划算。",
	"hengsao": "半圈：身前半圈都在枪下，被围住时转身一扫，把人全扫开。",
	"yunxia": "站桩：剑阵留在原地，站在阵里才回血，把敌人引进来打。",
	"dubao": "引毒：先用寒星毒掌或星砂毒雾让人中毒，再催动这一招，伤害大增并震晕。",
	"chuanlin": "穿人：一闪穿过敌人到其身后，沿途都挨一剑；中途不受伤害。",
	"zuibu": "三步：三记砸地一步步向前，第三记最重，砸得人眼冒金星。",
	"huixuan": "来回：镖飞出去伤一次，折回来再伤一次；站位让回程也穿过敌人。",
	"binglao": "预判：冰牢过一息才拔地而起，按在敌人要去的地方。",
	"lianzhu": "转向：出箭时推摇杆，可以一边射一边换目标；不推摇杆，箭自己追着眼前的敌人。",
	"chuanyun": "蓄力：按住不放，弓拉得越满，箭飞得越远、越重；敌人排成一线时最划算。",
	"jianyu": "落点：箭雨落在身前八步；锁定了敌人，就落在那人脚下。圈里的敌人行动迟缓。",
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
	"神箭山庄": ["回马箭", "下一箭分作三支，扇面射出"],
	"杨家枪": ["贯枪", "枪劲贯穿身前一线"],
	"怒涛刀堂": ["浪斩", "斩出一道潮浪"],
	"星宿": ["淬毒", "让敌人中毒"],
	"血蝎教": ["嗜血", "吸取敌人气血"],
	"江湖": ["乘势", "伤害更高"],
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

## Release and preview share the same tap threshold and level breakpoints.
static func charge_power(seconds: float) -> float:
	return 1.0 + clampf((seconds - 0.18) / (CHARGE_T - 0.18), 0.0, 1.0)

static func reach_scale(power: float) -> float:
	return 1.0 + (power - 1.0) * 0.45

static func radius(k: String, level: int, power: float) -> float:
	var scale := reach_scale(power)
	match k:
		"palm": return (7.2 if level >= 5 else 6.0) * scale
		"lie": return (5.2 if level >= 5 else 4.4) * scale
		"fanyin": return (7.5 if level >= 10 else 6.0) * scale
	return 0.0

## 穿云箭: how far the arrow carries for how long the bow was held, and how wide it cuts.
const ARROW_W := 1.0
static func arrow_reach(power: float) -> float:
	return 14.0 + 8.0 * clampf(power - 1.0, 0.0, 1.0)

static func beam_size(level: int, power: float) -> Vector2:
	# The original beam started 0.4 m ahead of the caster. Include this in
	# its total length so close cover is checked without shortening the strike.
	var size := Vector2(1.7 if level >= 5 else 1.2, 13.0 if level >= 10 else 11.0)
	return size * reach_scale(power) + Vector2(0, 0.4)

const ICE_FIRST := 2.6
const ICE_STEP := 1.6

static func ice_count(level: int, power: float) -> int:
	return (7 if level >= 5 else 5) + roundi((power - 1.0) * 4.0)

static func ice_radius(level: int) -> float:
	return 2.6 if level >= 10 else 1.9

static func cost(hero: Node, k: String) -> float:
	var repeat: bool = k == "hanfeng" and hero != null and not hero.multi.is_empty() and Game.world.now < hero.multi.until
	return Game.sk_q(k) * (0.5 if repeat else 1.0)

## These three counters are available during only part of their animation.
## For the others, the second action waits until the first has recovered.
static func follow_up(hero: Node, k: String, now: float) -> float:
	var s: Dictionary = hero.st2
	if s.is_empty() or s.k != k or now >= s.until or hero.dead or not hero.exe.is_empty():
		return 0.0
	if k in ["star", "tide", "xiegou"]:
		var c: Dictionary = hero.cast
		if c.is_empty() or c.k != k:
			return 0.0
		var progress: float = c.t / c.d
		match k:
			"star":
				return clampf(1.0 - progress / 0.74, 0.0, 1.0)
			"tide":
				return clampf((0.495 - progress) / 0.31, 0.0, 1.0) if hero.model.position.y >= 0.2 else 0.0
			"xiegou":
				if not c.f or c.tg.is_empty() or c.has("fly") or not is_instance_valid(c.tg[0]) or c.tg[0].dead:
					return 0.0
				return clampf((0.62 - progress) / 0.34, 0.0, 1.0)
	if hero.busy():
		return 0.0
	match k:
		"dash", "guajian":
			if World._d2(hero.global_position, s.from) < (0.8 if k == "dash" else 1.5):
				return 0.0
		"liuyun":
			if hero.orb.is_empty():
				return 0.0
		"bell":
			if hero.shield <= 0.0:
				return 0.0
		"lian":
			if hero.buf.is_empty():
				return 0.0
		"jili":
			if not s.tok.live:
				return 0.0
	return clampf((s.until - now) / maxf(0.01, s.until - s.start), 0.0, 1.0)

## What an art's button should show right now:
## The ring fills with power. The window drains while another press is valid.
static func btn(hero: Node, k: String) -> Dictionary:
	var o := {"g": "", "ring": -1.0, "window": 0.0, "pulse": false, "tag": ""}
	if hero == null:
		return o
	var now: float = Game.world.now if Game.world else 0.0
	o.window = follow_up(hero, k, now)
	if o.window > 0.0:
		o["g"] = str(S2_NAME.get(k, ""))
		o["pulse"] = true
	if not hero.charge.is_empty() and hero.charge["k"] == k:
		o["ring"] = charge_power(float(hero.charge["t"])) - 1.0
	if k == "hanfeng" and not hero.multi.is_empty() and now < float(hero.multi["until"]):
		o.window = clampf((hero.multi.until - now) / 3.0, 0.0, 1.0)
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
	return any_weapon or not WIELD.has(k) or (wc if wc != "" else Game.wc_cur()) in WIELD[k]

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
	return "或".join(wield(k).map(func(w): return str(Game.weapon_classes[w]["n"])))

static func sect_weapon(sec: String) -> String:
	return str(STARTER[SECT_WC.get(sec, "sword")])

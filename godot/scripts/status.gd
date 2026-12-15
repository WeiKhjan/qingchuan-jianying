class_name Status
## 属性异常: what the hero's arts (and some heavy weapon blows) do to a foe
## besides the damage. The state itself lives on each Enemy (Enemy.fx).
##
## Mixing them is where the fun is:
##   寒霜 three times over          -> 冰冻
##   a heavy blow on a frozen foe   -> 碎冰 (much more damage)
##   fire on a frozen or chilled foe -> 冰火 (a burst of steam that hurts)
##   fire on a poisoned foe         -> 毒爆 (poison bursts onto everyone near)
##   破甲                           -> every blow lands harder

## kind -> [name shown over the foe, colour]
const KINDS := {
	"freeze": ["冰冻", Color(0.55, 0.9, 1.0)],
	"seal": ["点穴", Color(1.0, 0.78, 0.3)],
	"stun": ["眩晕", Color(1.0, 0.9, 0.35)],
	"burn": ["灼烧", Color(1.0, 0.55, 0.18)],
	"poison": ["中毒", Color(0.55, 1.0, 0.3)],
	"bleed": ["流血", Color(1.0, 0.3, 0.3)],
	"chill": ["寒霜", Color(0.66, 0.88, 1.0)],
	"break": ["破甲", Color(0.95, 0.72, 0.55)],
}
## Statuses that stop a foe from acting. Bosses feel them for less time,
## then shake off the next one for a few seconds.
const CONTROL := ["freeze", "seal", "stun"]

## art or weapon -> [kind, seconds, damage per second (× attack), chance per hit]
const ARTS := {
	"arc": ["chill", 4.0, 0.0, 1.0],
	"juanchao": ["chill", 4.0, 0.0, 0.5],
	"palm": ["stun", 1.4, 0.0, 1.0],
	"bell": ["stun", 0.9, 0.0, 1.0],
	"xuan": ["stun", 0.8, 0.0, 0.6],
	"zhi": ["seal", 1.6, 0.0, 1.0],
	"fly": ["seal", 1.2, 0.0, 0.3],
	"tide": ["burn", 4.0, 0.35, 1.0],
	"chunyang": ["burn", 5.0, 0.5, 1.0],
	"claw": ["bleed", 4.0, 0.3, 1.0],
	"star": ["bleed", 3.5, 0.3, 1.0],
	"qingying": ["bleed", 4.0, 0.3, 1.0],
	"liuyun": ["bleed", 3.0, 0.12, 0.5],
	"qianxing": ["bleed", 3.0, 0.15, 0.5],
	"lie": ["break", 6.0, 0.0, 1.0],
	"fuhu": ["break", 6.0, 0.0, 1.0],
	# weapons, on heavy blows only
	"blade": ["bleed", 3.5, 0.25, 0.35],
	"talon": ["bleed", 3.5, 0.25, 0.35],
	"glaive": ["break", 5.0, 0.0, 0.35],
	"spear": ["break", 5.0, 0.0, 0.35],
	"staff": ["stun", 0.8, 0.0, 0.35],
}
## Arts whose own code applies their status (so the table above leaves them out):
## 太极拳 L10 and 裂石拳 L10 daze, 般若梵音 and 蝎尾钩 daze, 寒月凝霜 freezes,
## 寒星毒掌 and 星砂毒雾 poison.
const OWN := {"fanyin": "stun", "xiegou": "stun", "hanyue": "freeze", "dupalm": "poison", "duwu": "poison"}

static var _mats := {}

## Called for every blow the hero lands that the foe survives.
static func from_hit(e: Enemy, sk: String, heavy: bool) -> void:
	if not ARTS.has(sk) or e.dead:
		return
	if Game.weapon_classes.has(sk) and not heavy:
		return
	var a: Array = ARTS[sk]
	if randf() > float(a[3]):
		return
	e.afflict(str(a[0]), float(a[1]), Game.attack() * float(a[2]) * Game.sk_mul(sk))

## What each status does, for the arts page.
const TX := {
	"freeze": "冰冻：动弹不得；这时重击可以碎冰，伤害大增。",
	"seal": "点穴：被定在原地，动弹不得。",
	"stun": "眩晕：头昏眼花，一时出不了手。",
	"burn": "灼烧：持续掉血；烧到冰冻的敌人化作冰火，烧到中毒的敌人引发毒爆。",
	"poison": "中毒：持续掉血；再被火烧会毒爆，毒波及四周。",
	"bleed": "流血：持续掉血，最多叠三层，敌人走动时流得更快。",
	"chill": "寒霜：动作变慢，叠满三层就冻住。",
	"break": "破甲：受到的伤害多三成，重甲也更容易打破。",
}

## The status an art (or a weapon's heavy blows) brings: "" when none.
static func kind_of(sk: String) -> String:
	if ARTS.has(sk):
		return str(ARTS[sk][0])
	return str(OWN.get(sk, ""))

static func col(k: String) -> Color:
	return KINDS[k][1]

## The glow laid over a body that suffers `k`.
static func mat(k: String) -> Material:
	if not _mats.has(k):
		var a := {"freeze": 0.42, "seal": 0.2, "burn": 0.22, "chill": 0.18, "poison": 0.16}
		_mats[k] = Fx.glow(col(k), float(a.get(k, 0.2)), true)
	return _mats[k]

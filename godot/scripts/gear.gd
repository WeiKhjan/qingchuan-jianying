class_name Gear
extends RefCounted
## What a piece of gear is worth beyond its own numbers.
## 成色: a piece found in the wild carries one or two stats of its own. The hero keeps one of
## each piece: a better one takes the old one's place, a worse one is melted into 精铁.
## 淬炼: 铁匠阿虎 raises a weapon from +1 to +10 for 精铁 and silver. It never fails.
##
## The save holds three things, all absent until the first is earned:
##   gr   {item id: {"g": grade 1-3, "r": {stat: amount}}}
##   rf   {weapon id: 淬炼 level 1-10}
##   iron 精铁 in the bag

const GRADE := ["", "精工", "妙品", "神品"]
const COL := [0xc8c0b0, 0x7ad08a, 0x6ab0ff, 0xffb050]
const STATS := {"wep": ["atk", "crit", "qi"], "body": ["def", "hp", "qi"], "head": ["def", "hp", "crit", "qi"], "acc": ["atk", "def", "hp", "qi", "crit"]}
## how much of a stat a grade gives, before the hero's level is counted in
const AMOUNT := {"atk": [2.0, 3.0, 4.0], "def": [1.0, 2.0, 3.0], "hp": [10.0, 18.0, 28.0], "qi": [8.0, 14.0, 20.0], "crit": [0.02, 0.03, 0.04]}
## what one point of each is worth, when two pieces are compared
const WORTH := {"atk": 1.0, "def": 1.2, "hp": 0.12, "qi": 0.1, "crit": 90.0}

const TEMPER_MAX := 10
const TEMPER_MARKS := [4, 7, 10]           # the blade changes colour and gains 会心
const TEMPER_COL := [0x6fe0c8, 0xb48cff, 0xff7a3a]

static func grade(id) -> int:
	return int(Game.state.get("gr", {}).get(id, {}).get("g", 0)) if id != null else 0

static func temper(id) -> int:
	return int(Game.state.get("rf", {}).get(id, 0)) if id != null else 0

static func marks(lv: int) -> int:
	return TEMPER_MARKS.filter(func(m): return lv >= m).size()

## What 成色 and 淬炼 add to one stat of this piece.
static func extra(id, k: String) -> float:
	if id == null:
		return 0.0
	var v := float(Game.state.get("gr", {}).get(id, {}).get("r", {}).get(k, 0.0))
	var lv := temper(id)
	if lv > 0:
		if k == "atk":
			v += lv
		elif k == "crit":
			v += 0.02 * marks(lv)
	return v

## The piece as the hero owns it: its own numbers with everything added in.
static func item(id: String) -> Dictionary:
	var it: Dictionary = Game.gear[id].duplicate()
	for k in WORTH:
		var v := extra(id, k)
		if v != 0.0:
			it[k] = float(it.get(k, 0)) + v if k == "crit" else int(it.get(k, 0)) + int(v)
	return it

static func title(id: String) -> String:
	var lv := temper(id)
	return str(Game.gear[id].n) + (" +%d" % lv if lv > 0 else "")

static func worth(r: Dictionary) -> float:
	var v := 0.0
	for k in r:
		v += float(r[k]) * float(WORTH.get(k, 0.0))
	return v

## One or two stats for a piece of this slot: 精工 one, 妙品 and 神品 two.
static func roll(slot: String, g: int, lv: int) -> Dictionary:
	var ks: Array = STATS[slot].duplicate()
	ks.shuffle()
	var r := {}
	for k in ks.slice(0, 1 if g == 1 else 2):
		var v: float = AMOUNT[k][g - 1] * randf_range(0.85, 1.15)
		if k == "crit":
			r[k] = snappedf(v, 0.01)
		else:
			r[k] = maxi(1, int(round(v * (1.0 + 0.05 * mini(lv - 1, 20)))))
	return r

static func roll_grade(kind: String) -> int:
	var odds: Array = {"mob": [0.72, 0.95], "elite": [0.45, 0.87], "boss": [0.2, 0.7]}[kind]
	var v := randf()
	return 1 if v < odds[0] else (2 if v < odds[1] else 3)

## What may turn up: half the time something the hero is wearing (so it can be bettered), otherwise
## a piece the shops know or the hero owns, no finer than the hero's level warrants. Keepsakes and
## masters' gifts are never lying about: they come from their own stories.
static func pick(own := []) -> String:
	var S: Dictionary = Game.state
	if own.size() and randf() < 0.5:
		return own.pick_random()
	if randf() < 0.5:
		var worn: Array = S.eq.values().filter(func(id): return id != null and Game.gear.has(id))
		if worn.size():
			return worn.pick_random()
	var cap := 2 if int(S.lv) < 4 else (3 if int(S.lv) < 9 else 4)
	var pool: Array = Game.gear.keys().filter(func(id): return S.inv.has(id) or (Game.gear[id].has("price") and int(Game.gear[id].get("r", 1)) <= cap))
	return pool.pick_random()

## The place the picture of a piece has on the icon sheet.
static func icon(id: String) -> String:
	return "w_" + Game.wc_of(id) if Game.gear[id]["s"] == "wep" else "g_" + str(Game.gear[id]["s"])

## Puts a found piece in the bag. Returns "new", "better" or "melted".
static func take(id: String, g: int, r: Dictionary) -> String:
	var S: Dictionary = Game.state
	if not S.has("gr"):
		S["gr"] = {}
	var fresh: bool = not S.inv.has(id)
	if not fresh and worth(r) <= worth(S.gr.get(id, {}).get("r", {})):
		add_iron(g)
		return "melted"
	if fresh:
		S.inv.append(id)
	else:
		add_iron(1)
	S.gr[id] = {"g": g, "r": r}
	Game.recalc()
	return "new" if fresh else "better"

static func iron() -> int:
	return int(Game.state.get("iron", 0))

static func add_iron(n: int) -> void:
	Game.state["iron"] = iron() + n

# ---- 淬炼 ----------------------------------------------------------------------------
## [精铁, silver] for the step to this level
static func cost(to: int) -> Array:
	return [1 + to, 10 * to]

## all the 精铁 that went into a weapon at this level
static func spent(lv: int) -> int:
	var n := 0
	for i in range(1, lv + 1):
		n += int(cost(i)[0])
	return n

static func can_temper(id) -> bool:
	var lv := temper(id)
	if lv >= TEMPER_MAX:
		return false
	var c := cost(lv + 1)
	return iron() >= c[0] and int(Game.state["silver"]) >= c[1]

static func do_temper(id: String) -> bool:
	if not can_temper(id):
		return false
	var lv := temper(id) + 1
	var c := cost(lv)
	Game.state["iron"] = iron() - int(c[0])
	Game.state["silver"] = int(Game.state["silver"]) - int(c[1])
	if not Game.state.has("rf"):
		Game.state["rf"] = {}
	Game.state["rf"][id] = lv
	return true

## 回炉: the weapon goes back to what it was and every bit of 精铁 is returned.
static func undo(id: String) -> int:
	var n := spent(temper(id))
	Game.state.get("rf", {}).erase(id)
	add_iron(n)
	return n

## The saved fields are whole: known pieces, grades and levels in range, real numbers.
static func sound(d: Dictionary) -> bool:
	var fe = d.get("iron", 0.0)
	if not fe is float or not is_finite(fe) or fe < 0:
		return false
	for k in ["gr", "rf"]:
		if not d.get(k, {}) is Dictionary:
			return false
	for id in d.get("rf", {}):
		var lv = d.rf[id]
		if not Game.gear.has(id) or not lv is float or lv < 1 or lv > TEMPER_MAX:
			return false
	for id in d.get("gr", {}):
		var o = d.gr[id]
		if not Game.gear.has(id) or not o is Dictionary or not o.get("g") is float or o.g < 1 or o.g > 3 or not o.get("r") is Dictionary:
			return false
		for k in o.r:
			if not WORTH.has(k) or not o.r[k] is float or not is_finite(o.r[k]):
				return false
	return true

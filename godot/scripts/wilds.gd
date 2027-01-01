class_name Wilds
## Who else is about on the maps outside the town: patrols, weaker men who follow a group, and on each
## map one 头目, a named elite with a camp of his own, off the roads. Once beaten he stays away
## for a few maps' walk, and comes back as strong as the hero has grown.

const AWAY := 5              # maps entered before a beaten 头目 is back
## "chief": x, z, kind, name, elite trait, colour of the robe; "packs": x, z, who.
## "like": those ("packs" or "all") are there only while the map's own foes of that kind are.
const MAPS := {
	"bamboo": {"chief": [8, -28, "brute", "滚地虎石敢", "armor", 0x6a3a1a], "packs": [[-22, 20, ["bandit", "bandit", "brute"]], [20, 22, ["bandit", "bandit", "bandit"]]], "like": "packs"},
	"mountain": {"chief": [20, -22, "saber", "独行刀厉三更", "rage", 0x2c2c34], "packs": [[22, 18, ["bandit", "bandit", "brute"]], [-22, 20, ["bandit", "bandit"]]]},
	"marsh": {"chief": [-4, -30, "assassin", "雾里针柳七", "poison", 0x2e5a34], "packs": [[-20, 22, ["scorpion", "scorpion", "scorpion"]], [20, 22, ["scorpion", "scorpion", "scorpion"]], [14, -26, ["scorpion", "scorpion"]]]},
	"valley": {"chief": [-30, 2, "shade", "无名剑魂", "frost", 0x3a6a9a], "packs": [[-24, -18, ["shade", "shade", "shade"]], [-18, 24, ["shade", "shade", "bronze"]], [18, -20, ["shade", "shade"]]], "like": "all"},
	"dock": {"chief": [-28, 26, "pirate", "翻江蛟段老九", "frost", 0x1e4a6a], "packs": [[28, 28, ["pirate", "pirate", "pirate"]], [-14, 24, ["pirate", "pirate"]]], "like": "packs"},
	"temple": {"chief": [-18, -24, "assassin", "夜叩门冷无声", "swift", 0x24243c], "packs": [[-18, 22, ["bandit", "bandit", "brute"]], [0, 30, ["assassin", "assassin"]], [18, -24, ["bandit", "bandit", "bandit"]]]},
	"firefly": {"chief": [-30, 2, "assassin", "摘花手白夜", "poison", 0x7a3a6a], "packs": [[-22, 20, ["scorpion", "scorpion", "scorpion"]], [16, -16, ["assassin", "assassin"]], [0, 30, ["scorpion", "scorpion"]]]},
	"cliff": {"chief": [-12, -14, "assassin", "千面鬼阴十三", "swift", 0x5a1e2a], "packs": [[12, -4, ["assassin", "assassin", "assassin"]], [10, -18, ["assassin", "assassin", "bronze"]]], "like": "all"},
	"huashan": {"chief": [-10, 26, "saber", "断崖刀萧横", "fire", 0x8a3a1e], "packs": [[24, -6, ["bandit", "bandit", "brute"]], [10, 28, ["assassin", "assassin", "assassin"]], [-22, -20, ["bandit", "bandit", "bandit"]]]},
	"beggar": {"chief": [-30, -4, "brute", "笑面熊牛大", "rage", 0x7a5a2a], "packs": [[-8, 24, ["bandit", "bandit", "brute"]], [12, 26, ["bandit", "bandit", "bandit"]], [26, -10, ["brute", "bandit"]]]},
	"tang": {"chief": [-30, 0, "puppet", "失控的机关将", "armor", 0x5a5a62], "packs": [[22, 0, ["assassin", "assassin", "assassin"]], [-22, -20, ["puppet", "puppet"]], [22, -20, ["assassin", "assassin"]]]},
	"kunlun": {"chief": [-26, 6, "saber", "雪豹子赫连风", "frost", 0xb8c8d8], "packs": [[-22, -20, ["saber", "saber", "saber"]], [-18, 24, ["bandit", "bandit", "brute"]], [20, -22, ["saber", "saber"]]]},
}

## how many foes may be out at once: a group waits for room
static func crowd() -> int:
	return 10 if OS.has_feature("mobile") or OS.has_feature("web") else 16

static func chief_name(a: String) -> String:
	return MAPS[a]["chief"][3] if MAPS.has(a) else ""

## a map has been entered: is its 头目 there?
static func enter(a: String) -> bool:
	var st := Game.state
	st["mbv"] = int(st.get("mbv", 0)) + 1
	if not MAPS.has(a):
		return false
	return not st.get("mb", {}).has(a) or int(st["mbv"]) - int(st["mb"][a]) >= AWAY

static func beaten(a: String) -> void:
	var st := Game.state
	if not st.has("mb"):
		st["mb"] = {}
	st["mb"][a] = int(st.get("mbv", 0))

## The groups to add to a map's own (rows of GameArea.spawn_defs).
static func groups(a: String, own: Array, chief: bool) -> Array:
	var out := []
	if not MAPS.has(a):
		return out
	var m: Dictionary = MAPS[a]
	var like := str(m.get("like", ""))
	for p in m["packs"]:
		out.append(_like({"pos": Vector3(p[0], 0, p[1]), "ks": (p[2] as Array).duplicate()}, own, like != "", p[2][0]))
	if chief:
		var c: Array = m["chief"]
		out.append(_like({"pos": Vector3(c[0], 0, c[1]), "ks": [c[2], m["packs"][0][2][0]], "chief": a, "elite": 1.0}, own, like == "all", m["packs"][0][2][0]))
	return out

static func _like(s: Dictionary, own: Array, yes: bool, kind: String) -> Dictionary:
	if yes:
		for o in own:
			if kind in o["ks"] and o.has("cond"):
				s["cond"] = o["cond"]
				break
	return s

## the weaker men who come along with a group of these
static func followers(ks: Array, whole: int) -> Array:
	if whole < 2:
		return []
	var least: String = ks[0]
	for k in ks:
		if int(Game.enemies[k]["hp"]) < int(Game.enemies[least]["hp"]):
			least = k
	return [least, least] if whole > 2 else [least]

static func minor(opts: Dictionary) -> Dictionary:
	var o := opts.duplicate()
	o["minor"] = true
	o["hp_mul"] = float(o.get("hp_mul", 1.0)) * 0.45
	o["dmg_mul"] = float(o.get("dmg_mul", 1.0)) * 0.7
	o["xp_mul"] = float(o.get("xp_mul", 1.0)) * 0.5
	o["pages"] = float(o.get("pages", Game.PAGE_RATE)) * 0.5
	return o

## What a 头目 knows besides his kind's own blows: a 头目 always has a way to close in and a
## blow that must be dodged.
const KIT := [{"ty": "slam", "r": 3.4, "w": 0.95, "rec": 0.9, "d": 1.15}, {"ty": "charge", "len": 9, "wd": 1.5, "w": 0.65, "rec": 0.8, "d": 1.0}]
static func kit(row: Dictionary) -> Array:
	var out: Array = row["atks"].duplicate(true)
	var top := Brawl.top_blow(row)
	for m in KIT:
		if not out.any(func(x): return x["ty"] == m["ty"]):
			var mv: Dictionary = m.duplicate()
			mv["d"] = top * float(m["d"])
			out.append(mv)
	return out

## His strength is measured against the hero who meets him: see Brawl.CHIEF_HP.
static func chief_opts(a: String) -> Dictionary:
	var c: Array = MAPS[a]["chief"]
	var row: Dictionary = Game.enemies[c[2]]
	var lv := float(Game.state["lv"]) - 1.0
	var look: Dictionary = Game.enemy_looks.get(c[2], {}).duplicate()
	look["robe"] = c[5]
	return {"elite": true, "trait": c[4], "name": c[3], "look": look, "chief": a, "kit": kit(row),
		"hp_mul": Brawl.CHIEF_HP / (float(row["hp"]) * 3.0) * pow(Brawl.hero_attack() / 10.0, Brawl.KEEP_UP),
		"dmg_mul": Brawl.CHIEF_BLOW * Brawl.hero_life() / (Brawl.top_blow(row) * 1.3), "xp_mul": 30.0 / float(row["xp"]) * (1.0 + lv * 0.1)}

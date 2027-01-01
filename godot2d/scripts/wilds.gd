class_name Wilds
## Who else is about on the maps outside the town: patrols, weaker men who follow a group, and on each
## map one 头目, a named elite with a camp of his own, off the roads. Once beaten he stays away
## for a few maps' walk, and comes back as strong as the hero has grown.

const Combat := preload("res://scripts/combat.gd")
const AWAY := 5              # maps entered before a beaten 头目 is back
## "chief": x, z, kind, name, elite trait, colour of the robe; "packs": x, z, who.
## "like": those ("packs" or "all") are there only while the map's own foes of that kind are.
const MAPS := {
	"bamboo": {"chief": [12, -26, "brute", "滚地虎石敢", "armor", 0x6a3a1a], "packs": [[-20, 20, ["bandit", "bandit", "brute"]], [16, 24, ["bandit", "bandit", "bandit"]]], "like": "packs"},
	"mountain": {"chief": [-18, -22, "saber", "独行刀厉三更", "rage", 0x2c2c34], "packs": [[-24, 16, ["bandit", "bandit", "brute"]], [20, 20, ["bandit", "bandit"]]]},
	"marsh": {"chief": [-4, -28, "assassin", "雾里针柳七", "poison", 0x2e5a34], "packs": [[-18, 20, ["scorpion", "scorpion", "scorpion"]], [20, 20, ["scorpion", "scorpion", "scorpion"]], [10, -22, ["scorpion", "scorpion"]]]},
	"valley": {"chief": [-28, -2, "shade", "无名剑魂", "frost", 0x3a6a9a], "packs": [[-20, -20, ["shade", "shade", "shade"]], [18, -20, ["shade", "shade", "bronze"]], [24, 4, ["shade", "shade"]]], "like": "all"},
	"dock": {"chief": [-16, 24, "pirate", "翻江蛟段老九", "frost", 0x1e4a6a], "packs": [[16, 24, ["pirate", "pirate", "pirate"]], [-2, -8, ["pirate", "pirate"]]], "like": "packs"},
	"temple": {"chief": [-20, 18, "assassin", "夜叩门冷无声", "swift", 0x24243c], "packs": [[-20, -20, ["bandit", "bandit", "brute"]], [-2, 26, ["assassin", "assassin"]], [18, 22, ["bandit", "bandit", "bandit"]]]},
	"firefly": {"chief": [-28, 4, "assassin", "摘花手白夜", "poison", 0x7a3a6a], "packs": [[-18, 22, ["scorpion", "scorpion", "scorpion"]], [16, -16, ["assassin", "assassin"]], [0, 28, ["scorpion", "scorpion"]]]},
	"cliff": {"chief": [-12, 14, "assassin", "千面鬼阴十三", "swift", 0x5a1e2a], "packs": [[14, 6, ["assassin", "assassin", "assassin"]], [10, 18, ["assassin", "assassin", "bronze"]]], "like": "all"},
	"huashan": {"chief": [-20, 18, "saber", "断崖刀萧横", "fire", 0x8a3a1e], "packs": [[-2, 26, ["bandit", "bandit", "brute"]], [12, 12, ["assassin", "assassin", "assassin"]], [26, -4, ["bandit", "bandit", "bandit"]]]},
	"beggar": {"chief": [-28, -6, "brute", "笑面熊牛大", "rage", 0x7a5a2a], "packs": [[-24, 14, ["bandit", "bandit", "brute"]], [-6, 24, ["bandit", "bandit", "bandit"]], [16, -16, ["brute", "bandit"]]]},
	"tang": {"chief": [-28, -6, "puppet", "失控的机关将", "armor", 0x5a5a62], "packs": [[-24, 14, ["assassin", "assassin", "assassin"]], [16, 12, ["puppet", "puppet"]], [26, -12, ["assassin", "assassin"]]]},
	"kunlun": {"chief": [-28, 0, "saber", "雪豹子赫连风", "frost", 0xb8c8d8], "packs": [[-10, 24, ["saber", "saber", "saber"]], [10, 26, ["bandit", "bandit", "brute"]], [16, -22, ["saber", "saber"]]]},
}

## how many foes may be out at once: a group waits for room
static func crowd() -> int:
	return 11 if OS.has_feature("mobile") or OS.has_feature("web") else 16

static func chief_name(a: String) -> String:
	return MAPS[a].chief[3] if MAPS.has(a) else ""

## a map has been entered: is its 头目 there?
static func enter(a: String) -> bool:
	G.S.mbv = int(G.S.get("mbv", 0)) + 1
	if not MAPS.has(a):
		return false
	return not G.S.get("mb", {}).has(a) or int(G.S.mbv) - int(G.S.mb[a]) >= AWAY

static func beaten(a: String) -> void:
	if not G.S.has("mb"):
		G.S.mb = {}
	G.S.mb[a] = int(G.S.get("mbv", 0))

## The groups to add to a map's own (rows of SPAWNS).
static func groups(a: String, own: Array, chief: bool) -> Array:
	var out := []
	if not MAPS.has(a):
		return out
	var m: Dictionary = MAPS[a]
	var like := str(m.get("like", ""))
	for p in m.packs:
		out.append({"x": float(p[0]), "z": float(p[1]), "ks": p[2].duplicate(), "done": false, "ck": _like(own, like != "", p[2][0])})
	if chief:
		var c: Array = m.chief
		out.append({"x": float(c[0]), "z": float(c[1]), "ks": [c[2], m.packs[0][2][0]], "done": false, "chief": a, "elite": 1.0, "ck": _like(own, like == "all", m.packs[0][2][0])})
	return out

static func _like(own: Array, yes: bool, kind: String) -> String:
	if yes:
		for o in own:
			if kind in o.ks and o.ck != "":
				return o.ck
	return ""

## the weaker men who come along with a group of these
static func followers(ks: Array, whole: int) -> Array:
	if whole < 2:
		return []
	var least: String = ks[0]
	for k in ks:
		if int(D.ED[k].hp) < int(D.ED[least].hp):
			least = k
	return [least, least] if whole > 2 else [least]

static func minor(opts: Dictionary) -> Dictionary:
	var o := opts.duplicate()
	o.minor = true
	o.hp_mul = float(o.get("hp_mul", 1.0)) * 0.45
	o.dmg_mul = float(o.get("dmg_mul", 1.0)) * 0.7
	o.xp_mul = float(o.get("xp_mul", 1.0)) * 0.5
	o.pages = float(o.get("pages", D.PAGE_RATE)) * 0.5
	return o

## What a 头目 knows besides his kind's own blows: a 头目 always has a way to close in and a
## blow that must be dodged.
const KIT := [{"ty": "slam", "r": 3.4, "w": 0.95, "rec": 0.9, "d": 1.15}, {"ty": "charge", "len": 9, "wd": 1.5, "w": 0.65, "rec": 0.8, "d": 1.0}]
static func kit(row: Dictionary) -> Array:
	var out: Array = row.atks.duplicate(true)
	var top: float = Combat.top_blow(row)
	for m in KIT:
		if not out.any(func(x): return x.ty == m.ty):
			var mv: Dictionary = m.duplicate()
			mv.d = top * float(m.d)
			out.append(mv)
	return out

## His strength is measured against the hero who meets him: see CHIEF_HP in combat.gd.
static func chief_opts(a: String) -> Dictionary:
	var c: Array = MAPS[a].chief
	var row: Dictionary = D.ED[c[2]]
	var lv := float(G.S.lv) - 1.0
	var look: Dictionary = D.LOOK.get(c[2], {}).duplicate()
	look.robe = c[5]
	return {"elite": true, "trait": c[4], "name": c[3], "look": look, "chief": a, "kit": kit(row),
		"hp_mul": Combat.CHIEF_HP / (float(row.hp) * 3.0) * pow(Combat.hero_attack() / 10.0, Combat.KEEP_UP),
		"dmg_mul": Combat.CHIEF_BLOW * Combat.hero_life() / (Combat.top_blow(row) * 1.3), "xp_mul": 30.0 / float(row.xp) * (1.0 + lv * 0.1)}

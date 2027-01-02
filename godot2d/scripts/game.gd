extends Node
## Player state and the rules around it: the web version's S object and the
## helpers that read and change it (stats, equipment, arts, clues, quests,
## endings, saving). Function names follow the original so the two can be
## read side by side.

const Store := preload("res://scripts/save_file.gd")
const Gear := preload("res://scripts/gear.gd")
const Arts := preload("res://scripts/arts.gd")
const SAVE_PATH := Store.PATH
var save_issue := Store.FileState.MISSING
var save_failed := false

var S: Dictionary = {}
var has_save := false
var W: Node = null      # the world (main.gd)
var U: Node = null      # the user interface (ui.gd)
var save_t := 0.0
var SHOPOF := {}
var SHOPAT := {}                # gear -> the page it was last seen on
var BOOK_PEND := {}

# Saved per device so a new adventure keeps the player's keyboard layout.
const KEY_LABELS := {KEY_W:"上", KEY_A:"左", KEY_S:"下", KEY_D:"右", KEY_J:"攻击", KEY_K:"闪避",
	KEY_H:"用药", KEY_R:"锁定", KEY_Q:"换兵器", KEY_E:"交谈", KEY_M:"地图",
	KEY_U:"武学一", KEY_I:"武学二", KEY_O:"武学三", KEY_L:"武学四"}
const KEY_PATH := "user://keys.cfg"
var bindings := {}

func _init() -> void:
	S = fresh()
	load_keys()

func load_keys() -> void:
	var cfg := ConfigFile.new()
	var loaded := {}
	if cfg.load(KEY_PATH) == OK:
		for action in KEY_LABELS:
			var code = cfg.get_value("keys", str(action), action)
			if not code is int or not valid_key(code) or loaded.values().has(code):
				loaded.clear()
				break
			loaded[action] = code
	bindings = loaded

func valid_key(code: int) -> bool:
	return code >= KEY_A and code <= KEY_Z and code != KEY_F

func logical(code: int) -> int:
	if bindings.is_empty():
		return code
	var action = bindings.find_key(code)
	if action != null:
		return action
	return KEY_NONE if KEY_LABELS.has(code) else code

func key_name(action: int) -> String:
	return OS.get_keycode_string(bindings.get(action, action))

func bind_key(action: int = KEY_NONE, code: int = KEY_NONE) -> bool:
	var next := {}
	for key in KEY_LABELS:
		next[key] = key if action == KEY_NONE else bindings.get(key, key)
	if action != KEY_NONE:
		if not next.has(action) or not valid_key(code):
			return false
		var other = next.find_key(code)
		if other != null:
			next[other] = next[action]
		next[action] = code
	var cfg := ConfigFile.new()
	for key in next:
		cfg.set_value("keys", str(key), next[key])
	if cfg.save(KEY_PATH) != OK:
		return false
	bindings = next
	return true

## Settings a player keeps through a new game and through 同道共战.
const PREFS := ["snd", "mus", "vib", "large_text", "flashes", "shake", "layout", "cine", "blood", "weather", "pvz", "pvsect", "ink", "diff"]

## 难度, for the story only: [enemy 气血, enemy damage, wind-up time, rest between attacks].
## 江湖 is the game as it always was.
const DIFF_NAMES := ["从容", "江湖", "宗师"]
const DIFF := [[0.75, 0.7, 1.15, 1.25], [1.0, 1.0, 1.0, 1.0], [1.4, 1.3, 0.88, 0.75]]
const DIFF_HINT := ["敌人血少、下手轻、出招慢，适合只想看故事。", "原本的江湖（默认）。", "敌人更耐打、下手更重、出招更快。"]

func diff() -> int:
	return clampi(int(S.get("diff", 1)), 0, 2)

## 同道共战 starts every hero from nothing (the save is read back on leaving).
func coop_fresh() -> void:
	var previous: Dictionary = S
	S = fresh()
	for k in PREFS:
		if previous.has(k):
			S[k] = previous[k]
	recalc()
	heal_full()

## 再入江湖: after an ending the journey can begin again with everything the hero has learned
## and carries. Nobody remembers them, and every foe is stronger each time round.
const NG_KEEP := ["lv", "xp", "mhp", "bhp", "mqi", "bqi", "atk", "silver", "pot", "sw", "sk", "art_bars", "known", "sl", "inv", "eq", "boons", "gr", "rf", "iron"]
const NG_MAX := 5

func ng() -> int:
	return int(S.get("ng", 0))

## What this journey multiplies in every foe, over the first: x health, y harm, z experience.
func ng_mul() -> Vector3:
	var n := mini(ng(), NG_MAX)
	return Vector3(1.0 + 0.8 * n, 1.0 + 0.4 * n, 1.0 + 0.5 * n)

## How often a group in the wild is led by an elite: more often each time round.
func elite_rate() -> float:
	return minf(0.4, float(D.ELITE_RATE) * (1.0 + mini(ng(), NG_MAX)))

## The state the next journey starts from, or {} when this one has not reached an ending.
func plus_state() -> Dictionary:
	if not truthy(S.get("ended")):
		return {}
	var next := fresh()
	for k in PREFS + NG_KEEP:
		if S.has(k):
			next[k] = S[k]
	next["ng"] = int(S.get("ng", 0)) + 1
	if S.has("trial"):
		next["trial"] = {"best": int(S.trial.get("best", 0))}      # the cave's prizes can be won again
		if S.trial.has("t"):
			next.trial["t"] = S.trial.t
	return next

func fresh() -> Dictionary:
	return {"v": 1, "area": "town", "hp": 130, "mhp": 130, "bhp": 120, "qi": 100, "mqi": 100, "bqi": 100, "lv": 1, "xp": 0, "atk": 10,
		"silver": 20, "al": 0, "sw": 0, "sk": ["dash"], "art_bars": {}, "f": {}, "clues": [], "ended": null, "snd": true, "mus": true, "vib": true, "pot": 2, "from": null,
		"sl": {}, "known": ["dash"], "ev": [], "inv": ["w0", "b0", "h0", "a0"], "eq": {"wep": "w0", "body": "b0", "head": "h0", "acc": "a0"},
		"st": {"t": 0.0, "kills": 0, "deaths": 0, "ao": 0, "exe": 0}}

## JSON turns every number into a float; numbers that were whole stay whole
static func _ints(v):
	if v is Dictionary:
		var o := {}
		for k in v:
			o[k] = _ints(v[k])
		return o
	if v is Array:
		var a := []
		for x in v:
			a.append(_ints(x))
		return a
	if v is float and is_finite(v) and v == floor(v) and absf(v) < 1e15:
		return int(v)
	return v

func migrate(o: Dictionary) -> void:
	if not o.has("bhp"):
		S.bhp = max(120, o.get("mhp", 120))
	if not o.has("bqi"):
		S.bqi = o.get("mqi", 100)
	if not (S.inv is Array) or S.inv.is_empty():
		S.inv = ["w0", "b0", "h0", "a0"]
	if not (S.eq is Dictionary):
		S.eq = {"wep": "w0", "body": "b0", "head": "h0", "acc": "a0"}
	if not (S.sl is Dictionary):
		S.sl = {}
	if not o.has("known") or not (S.known is Array):
		S.known = S.sk.duplicate()
	for k in S.sk:
		if not S.known.has(k):
			S.known.append(k)
	if S.sk.size() > 4:
		S.sk = S.sk.slice(0, 4)
	if not (S.ev is Array):
		S.ev = []
	if not o.has("mus"):
		S.mus = o.get("snd", true) != false
	if not o.has("vib"):
		S.vib = true
	if not o.has("pot"):
		S.pot = 2
	recalc()

func load_save() -> void:
	var data := {}
	has_save = false
	save_t = 0.0
	save_issue = Store.inspect(SAVE_PATH, data)
	if save_issue == Store.FileState.MISSING and Store.inspect(Store.BACKUP, {}) == Store.FileState.OK:
		save_issue = Store.FileState.DAMAGED
	if save_issue != Store.FileState.OK:
		return
	var parsed: Dictionary = _ints(data)
	S = fresh()
	S.merge(parsed, true)
	migrate(parsed)
	Arts.restore_bars(S, wc_cur(), D.SK, parsed.get("art_bars"))
	for k in S.known:
		arm_for(k, true)            # a journey begun before arts asked for their weapon
	has_save = true

func save() -> bool:
	if Coop.on or (U and U.state == "title") or save_issue not in [Store.FileState.OK, Store.FileState.MISSING]:
		return false
	save_failed = not Store.commit(S)
	if save_failed:
		toast("存档失败，请检查可用空间")
		return false
	save_t = 0.0
	save_issue = Store.FileState.OK
	has_save = true
	return true

func save_soon() -> void:
	if save_t <= 0:
		save_t = 2.5

# ---- small helpers ---------------------------------------------------------
func F() -> Dictionary:
	return S.f

func fl(k: String):
	return S.f.get(k)

func has(k: String) -> bool:
	return S.known.has(k)

func clue_n() -> int:
	return S.clues.size()

func ev_n() -> int:
	return S.ev.size()

static func truthy(v) -> bool:
	if v == null:
		return false
	match typeof(v):
		TYPE_BOOL:
			return v
		TYPE_INT, TYPE_FLOAT:
			return v != 0
		TYPE_STRING, TYPE_STRING_NAME:
			return v != ""
	return true

func later(t: float, f: Callable) -> void:
	get_tree().create_timer(t, true).timeout.connect(f)

func toast(t: String, d := 2.4) -> void:
	if U:
		U.toast(t, d)

# ---- 门派 arts ---------------------------------------------------------------
## a hero who came from this sect knows its first art already, but has not yet been received there
func origin_owes(sec: String) -> bool:
	return sec == "武当" and str(S.get("origin", "")) == "武当" and not truthy(S.f.get("heZ"))

func sect_lvs(sec: String) -> Array:
	return D.SECT_LV.get(sec, D.SECT_LV0)

func sect_next(sec: String):
	var a = D.SECT_ART.get(sec)
	if a == null or not has(a[0]):
		return null
	for i in range(1, a.size()):
		if not has(a[i]):
			return {"k": a[i], "lv": sect_lvs(sec)[i]}
	return null

func sect_ready(sec: String) -> bool:
	var n = sect_next(sec)
	return n != null and S.lv >= n.lv and D.LESSON.has(n.k)

func sect_lesson(sec: String, dk: String):
	if not sect_ready(sec):
		return null
	var n = sect_next(sec)
	return {"n": D.SECT_WHO[sec], "t": D.LESSON[n.k], "o": [{"t": "拜谢师父", "f": func(): learn(n.k); align(-3 if sec == "血蝎教" else 2), "go": dk}]}

func sk_cat(k: String) -> String:
	var need := Arts.wield_txt(k)
	return (("门派·" + D.SECT[k]) if D.SECT.has(k) else "江湖") + (" · " + need if need != "" else "")

# ---- arts grow with pages: 10 levels (重) ---------------------------------
func sk_name(k: String) -> String:
	return D.WC[k].art if D.WC.has(k) else D.SK[k].n

func slv(k: String) -> int:
	if S.sl.has(k) and S.sl[k].has("lv"):
		return int(S.sl[k].lv)
	return 1

func sneed(lv: int) -> int:
	return 10 + lv * 4

func sk_mul(k: String) -> float:
	return 1.0 + (slv(k) - 1) * 0.1 + (0.25 if D.WC.has(k) and truthy(S.f.get("zc_" + k)) else 0.0)

func sk_cd(k: String) -> float:
	return D.SK[k].cd * (1.0 - (slv(k) - 1) * 0.035) * pow(0.9, Saga.boon_n("jifeng")) * (Coop.I.pv.cdr if Coop.pvp else 1.0)

func sk_q(k: String) -> int:
	return int(round(D.SK[k].q * (1.0 - (slv(k) - 1) * 0.03)))

func sk_xp(k: String, n: int) -> void:
	if not S.sl.has(k):
		S.sl[k] = {"lv": 1, "xp": 0}
	var o: Dictionary = S.sl[k]
	if o.lv >= 10:
		return
	o.xp += n
	var up := false
	while o.lv < 10 and o.xp >= sneed(o.lv):
		o.xp -= sneed(o.lv)
		o.lv += 1
		up = true
	if o.lv >= 10:
		o.xp = 0
	if up:
		var nm := sk_name(k)
		if U and U.state == "menu":
			U.render_menu()
		A.sfx("lvl")
		if U:
			U.flash(0.25)
		toast("「" + nm + "」突破至第" + D.CN[o.lv] + "重 · " + D.SKT[o.lv - 1] + ("　领悟新变化！" if (o.lv == 5 or o.lv == 10) else ""), 3)
		if W:
			W.num(W.P.x, 2.9, W.P.z, nm + " 第" + D.CN[o.lv] + "重", "t")
			W.burst(W.P.x, 1.3, W.P.z, 30, 0xbfe8ff, 5, {"life": 0.8, "gr": -2})
			W.shock(W.P.x, W.P.z, 3.5, 0xbfe8ff, 0.5)
		if U:
			U.upd_sk_badges()

# ---- equipment ---------------------------------------------------------------
func wc_of(id) -> String:
	var it = D.EQ.get(id)
	if it and it.has("look") and it.look.has("wep"):
		return it.look.wep
	return "sword"

const DRILLS := {"post": "在青川镇南边空地的木桩上打出收势", "clash": "迎击金色招式，完成拼招", "roll": "在中招前一瞬翻滚，完成身法"}

func practiced(task: String) -> bool:
	return S.f.has("practice_" + wc_cur() + "_" + task)

func practice(task: String) -> void:
	if not DRILLS.has(task) or practiced(task):
		return
	var wc := wc_cur()
	S.f["practice_" + wc + "_" + task] = 1
	var count := 0
	for k in DRILLS:
		if practiced(k):
			count += 1
	if count == DRILLS.size():
		S.pot += 1
		sk_xp(wc, 8)
		toast("试招完成，获得金创药和八点兵器心得", 3)
		A.sfx("lvl")
	else:
		toast("%s试招  %d / 3" % [D.WC[wc].art, count])
	save()

func wc_cur() -> String:
	return wc_of(S.eq.wep)

func eq_sum(k: String) -> float:
	var s := 0.0
	for sl in S.eq:
		var it = D.EQ.get(S.eq[sl]) if S.eq[sl] != null else null
		if it:
			s += float(it.get(k, 0)) + Gear.extra(S.eq[sl], k)
	return s

func ATK() -> int:
	var a := int(S.atk + eq_sum("atk"))
	if W and W.P.get("buf"):
		return int(round(a * (1.0 + W.P.buf.atk)))
	return a

func DEF() -> int:
	return int(eq_sum("def")) + int(S.get("bdef", 0)) + 3 * Saga.boon_n("jinshen")

func CRIT() -> float:
	return 0.15 + eq_sum("crit") + (0.1 if slv(wc_cur()) >= 10 else 0.0) + 0.06 * Saga.boon_n("lingxi")

func KBM() -> float:
	var it = D.EQ.get(S.eq.wep)
	return float(it.kb) if it and it.has("kb") else 1.0

func recalc() -> void:
	S.mhp = int(S.bhp + eq_sum("hp"))
	S.mqi = int(S.bqi + eq_sum("qi"))
	S.hp = min(S.hp, S.mhp)
	S.qi = min(S.qi, S.mqi)

func stat_txt(it: Dictionary) -> String:
	var a := []
	if it.s == "wep":
		a.append(D.WC[it.look.wep if it.has("look") and it.look.has("wep") else "sword"].n)
	if it.has("atk"): a.append("攻+" + str(it.atk))
	if it.has("def"): a.append("防+" + str(it.def))
	if it.has("hp"): a.append("气血+" + str(it.hp))
	if it.has("qi"): a.append("内力+" + str(it.qi))
	if it.has("crit"): a.append("会心+" + str(int(round(it.crit * 100))) + "%")
	if it.has("kb"): a.append("击退更远")
	return " ".join(a) if a.size() else "无加成"

func give_item(id: String, wear := false) -> void:
	if not D.EQ.has(id):
		return
	if not S.inv.has(id):
		S.inv.append(id)
		later(0.0, func(): if U: U.upd_wbtn())
		later(1.5, func(): toast("获得装备「" + D.EQ[id].n + "」（" + stat_txt(D.EQ[id]) + "）· 在「志 → 装备」中换上", 3.4))
	if wear:
		equip(id)

func equip(id: String) -> void:
	var it = D.EQ.get(id)
	if not it or not S.inv.has(id):
		return
	var changed_family: bool = it.s == "wep" and wc_of(id) != wc_cur()
	S.eq[it.s] = id
	if changed_family:
		S.sk = Arts.bar_for(S, wc_cur(), D.SK)
		if U:
			U.slot_sel = -1
			U.build_skills()
		if W:
			W.P.charge = null
			W.IN.skP = -1
	if it.s == "wep" and W:
		W.P.atk = -1
		W.P.lastI = -1
		W.P.cast = null
	recalc()
	if W:
		W.rebuild_player()
	save()

func unequip(sl: String) -> void:
	if sl == "head" or sl == "acc":
		S.eq[sl] = null
		recalc()
		if W:
			W.rebuild_player()
		save()

## 出身 looks: each sect sends its disciple down the mountain in its own body and robe.
const SECT_LOOK := {
	"武当": {"robe": 0xeceee8, "trim": 0x3a5a8a, "sash": 0x3a5a8a, "scarf": null},
	"少林": {"robe": 0xc89a50, "trim": 0x8a4a1a, "sash": 0x8a4a1a, "scarf": null, "hair": null, "scale": 1.1, "wide": 1.22},
	"峨眉": {"female": true, "robe": 0xdcefe8, "trim": 0x3a7a6a, "sash": 0x3a7a6a, "scarf": 0x3a7a6a, "hair": 0x120e10, "long": true, "pin": 0x9affd0, "scale": 0.96},
	"恒山": {"female": true, "robe": 0x8a8a92, "trim": 0xe8e4da, "sash": 0x5a5a62, "scarf": null, "hair": 0x1a1414, "long": true, "pin": 0xe8e4da, "scale": 0.96},
	"星宿": {"robe": 0x2a2a4a, "trim": 0x8aff4a, "sash": 0x4a3a8a, "scarf": 0x8aff4a, "band": 0x4a3a8a, "scale": 0.84, "wide": 0.9},
	"血蝎教": {"robe": 0x3a1a22, "trim": 0xa0302a, "sash": 0xa0302a, "scarf": 0xa0302a, "long": true, "bun": false},
	"怒涛刀堂": {"robe": 0x1e3a5a, "trim": 0xd8c8a0, "sash": 0x4a7aa0, "scarf": null, "band": 0x4a7aa0, "scale": 1.04, "wide": 1.1},
	"杨家枪": {"female": true, "robe": 0xa8282a, "trim": 0xf0e0c0, "sash": 0xf0e0c0, "scarf": 0xf0e0c0, "long": true, "pin": 0xe8c040, "scale": 0.96},
	"华山": {"robe": 0x3a5a8a, "trim": 0xe8e8f0, "sash": 0xe8e8f0, "scarf": null},
	"丐帮": {"robe": 0x6a5a44, "trim": 0x3a3426, "sash": 0x8a6a3a, "scarf": null, "band": 0x8a6a3a, "bun": false},
	"唐门": {"female": true, "robe": 0x4a2a6a, "trim": 0xd8b0f0, "sash": 0xd8b0f0, "scarf": 0xd8b0f0, "long": true, "pin": 0xe0c060, "scale": 0.96},
	"昆仑": {"robe": 0xe8eef6, "trim": 0x4a7aa0, "sash": 0x4a7aa0, "scarf": null, "band": 0x4a7aa0, "scale": 1.04},
	"神箭山庄": {"robe": 0x2f5a3c, "trim": 0xd8c890, "sash": 0x8a5a2a, "scarf": null, "hair": 0x1a1410, "band": 0xd6ea70, "wep": "bow",
		"blade": 0x8a5a2a, "guard": 0xd8c890},
	"无门无派": {},
}

## The weapon a sect's disciple sets out with.
func sect_wep(sec: String) -> String:
	return Arts.sect_weapon(sec)

## Puts that weapon in the hero's hand (the story's 出身, a co-op or 门派争锋 sect).
func sect_arm(sec: String) -> void:
	var id := sect_wep(sec)
	if not S.inv.has(id):
		S.inv.append(id)
	equip(id)

## An art that needs a weapon of a kind the hero has none of comes with a plain one.
func arm_for(k: String, quiet := false) -> void:
	var need: Array = Arts.wield(k)
	if need.is_empty() or owned_weps().any(func(id): return wc_of(id) in need):
		return
	var id: String = Arts.STARTER[need[0]]
	S.inv.append(id)
	if not quiet:
		later(3.2, func(): toast("得到一件「%s」，可用来施展「%s」" % [D.EQ[id].n, sk_name(k)], 3.2))

func player_female() -> bool:
	return bool(SECT_LOOK.get(str(S.get("origin", "")), {}).get("female", false))

func player_look() -> Dictionary:
	var L := {"robe": 0x3d6fa8, "trim": 0xeadcbc, "scarf": 0xb8322a, "wep": "sword", "hat": null, "skin": 0xe2b892, "hair": 0x15110e}
	var sect: Dictionary = SECT_LOOK.get(str(S.get("origin", "")), {})
	L.merge(sect, true)
	for sl in ["body", "head", "wep"]:
		var id = S.eq.get(sl)
		# a sect disciple shows the sect robe and hair, not the starter gown and straw hat
		if not sect.is_empty() and id in ["b0", "h0"]:
			continue
		# trying a sect on, before its weapon is in the bag: the sect's weapon, not the sword
		if id == "w0" and not sect.is_empty() and not S.inv.has(sect_wep(str(S.get("origin", "")))):
			id = sect_wep(str(S.origin))
		var it = D.EQ.get(id) if id != null else null
		if it and it.has("look"):
			for k in it.look:
				L[k] = it.look[k]
	L["acc"] = S.eq.get("acc")
	var m := Gear.marks(Gear.temper(S.eq.get("wep")))
	if m > 0:
		L["glow"] = Gear.TEMPER_COL[m - 1]
		L["temper"] = m
	return L

func owned_weps() -> Array:
	return S.inv.filter(func(id): return D.EQ.has(id) and D.EQ[id].s == "wep")

# ---- story helpers -----------------------------------------------------------
func gain(n: int) -> void:
	S.silver += n
	if n > 0:
		A.sfx("coin")
		toast("获得 " + str(n) + " 两银子")

func align(n: int) -> void:
	S.al = clampi(S.al + n, -100, 100)
	toast(("侠义 +" + str(n)) if n > 0 else ("邪气 +" + str(-n)), 1.8)

## Puts an art on the bar at slot i (the slot decides its key). An art already on the
## bar trades places with whatever is there; a new one takes the slot over.
func slot_art(k: String, i: int) -> void:
	if i < 0 or i >= 4 or not Arts.fits(k) or not D.SK.has(k) or not S.known.has(k):
		return
	var sk: Array = S.sk
	var j := sk.find(k)
	if i >= sk.size():
		if j >= 0:
			sk.remove_at(j)
		if sk.size() < 4:
			sk.append(k)
	elif j >= 0:
		sk[j] = sk[i]
		sk[i] = k
	else:
		sk[i] = k
	_bar_edited()

func unslot_art(k: String) -> void:
	if k in S.sk:
		S.sk.erase(k)
		_bar_edited()

func _bar_edited() -> void:
	S.art_bars[wc_cur()] = S.sk.duplicate()
	if U:
		U.build_skills()
	save()

func learn(k: String) -> void:
	if has(k):
		return
	S.known.append(k)
	Arts.learned_art(S, wc_cur(), D.SK, k)
	if Arts.fits(k) and not k in S.sk:
		later(1.8, func(): toast("招式栏已满，可在「志 → 武学」中替换", 3.2))
	arm_for(k)
	if U:
		U.build_skills()
		U.flash(0.5)
		if not Coop.on:     # between co-op waves there is no time for the lesson card
			U.lessons.append(k)
	A.sfx("lvl")
	toast("习得武学「" + D.SK[k].n + "」", 3)
	if W:
		W.burst(W.P.x, 1.2, W.P.z, 40, 0xfff0a0, 7, {"life": 0.9, "gr": -2})

func evid(k: String) -> void:
	if not S.ev.has(k):
		S.ev.append(k)
		later(0.9, func():
			toast("获得证据：" + D.EVD[k] + "（" + str(ev_n()) + "/3）", 3.2)
			if ev_n() == 2:
				later(3.4, func(): toast("真相渐近……回青川镇看看", 3.4)))

func clue(k: String) -> void:
	if not S.clues.has(k):
		S.clues.append(k)
		later(0.9, func(): toast("获得线索：" + D.CLUE[k] + "（" + str(clue_n()) + "/3）", 3))

func heal_full() -> void:
	S.hp = S.mhp
	S.qi = S.mqi

# ---- shops -------------------------------------------------------------------
func shop_dlg(who: String, ids: Array, line: String) -> Dictionary:
	for id in ids:
		SHOPOF[id] = who
	var os := []
	for id in ids:
		if not S.inv.has(id):
			os.append({"t": D.EQ[id].n + "（" + stat_txt(D.EQ[id]) + "）" + str(D.EQ[id].price) + "两", "go": "buy_" + id})
	if os.is_empty():
		return {"n": who, "t": "我这儿的好东西你都买齐了，下回再来看看！"}
	os.append({"t": "不买了"})
	return {"n": who, "t": line + "（你有 " + str(S.silver) + " 两）", "o": os}

## A shop with more goods than one list holds: first its shelves, then what is on the one chosen.
func shelves_dlg(key: String, who: String, shelves: Array, line: String) -> Dictionary:
	var os := []
	for i in shelves.size():
		var left: int = shelves[i][1].filter(func(id): return not S.inv.has(id)).size()
		if left > 0:
			os.append({"t": "%s（%d 件）" % [shelves[i][0], left], "go": "%s:%d" % [key, i]})
	if os.is_empty():
		return {"n": who, "t": "我这儿的好东西你都买齐了，下回再来看看！"}
	os.append({"t": "不买了"})
	return {"n": who, "t": line + "（你有 " + str(S.silver) + " 两）", "o": os}

func shelf_dlg(k: String) -> Dictionary:
	var at := k.split(":")
	var ids: Array = Dlg.SHELVES[at[0]][int(at[1])][1]
	var home: Dictionary = Dlg.node(at[0])
	if ids.all(func(id): return S.inv.has(id)):
		return home
	var d := shop_dlg(home.n, ids, "慢慢挑，喜欢哪件就说。")
	for id in ids:
		SHOPAT[id] = k
	d.o.insert(d.o.size() - 1, {"t": "看看别的", "go": at[0]})
	return d

func buy_it(id: String) -> Dictionary:
	var d := _bought(id)
	if SHOPAT.has(id):
		d.o = [{"t": "再看看", "go": SHOPAT[id]}, {"t": "告辞"}]
	return d

func _bought(id: String) -> Dictionary:
	var it: Dictionary = D.EQ[id]
	var who: String = SHOPOF.get(id, "掌柜")
	if S.inv.has(id):
		return {"n": who, "t": "这件你已经有了。"}
	if S.silver < it.price:
		return {"n": who, "t": "银子不够，还差 " + str(it.price - S.silver) + " 两。"}
	S.silver -= it.price
	A.sfx("coin")
	if U:
		U.flash(0.25)
	S.inv.append(id)
	equip(id)
	return {"n": who, "t": "「" + it.n + "」是你的了，已经替你换上。（" + stat_txt(it) + "）在「志 → 装备」里可以随时更换。"}

# ---- quests ------------------------------------------------------------------
## An entry is {t: what the journal says, d: done}. One still to do also has k, its name, and to,
## where it leads (guide.gd): [area, someone's id | "@" + a trigger's key | null], or ["?", a kind of foe].
func quests() -> Array:
	var f = S.f
	var q := []
	var t := func(k): return truthy(f.get(k))
	if t.call("bandit"):
		q.append({"t": "你入伙了赵铁背的山寨" if f.bandit == "joined" else "竹海山贼之事已了", "d": 1})
	elif t.call("q_bandit"):
		q.append({"t": "前往东边竹海，摆平山贼头目赵铁背", "k": "bandit", "to": ["bamboo", "@zhao"]})
	if f.get("bandit") == "fought" and not t.call("reward"):
		q.append({"t": "回青川镇找雷捕头领赏", "k": "reward", "to": ["town", "lei"]})
	if t.call("bty_on"):
		var b: Array = Dlg.bounty(int(f.get("bty_i", 0)))
		q.append({"t": "悬赏：除掉「%s」（%d/%d），回青川镇找雷捕头领赏" % [D.ED[b[0]].n, mini(int(b[1]), Dlg.kills(b[0]) - int(f.get("bty_base", 0))), int(b[1])], "k": "bty", "to": ["town", "lei"] if Dlg.kills(b[0]) - int(f.get("bty_base", 0)) >= int(b[1]) else ["?", b[0]]})
	if has("arc"):
		q.append({"t": "竹翁传你月弧剑", "d": 1})
	elif t.call("wine"):
		q.append({"t": "把竹叶青送给竹海的竹翁", "k": "wine", "to": ["bamboo", "zhu"]})
	elif t.call("q_wine"):
		q.append({"t": "去茶馆买一坛竹叶青给竹翁", "k": "wine", "to": ["town", "qian"]})
	if f.get("elder") == "enemy":
		q.append({"t": "你击败了鹤松真人，夺得真武令", "d": 1})
	elif has("palm"):
		q.append({"t": "通过武当派试炼，习得太极拳", "d": 1})
	elif f.get("spar") == 1:
		q.append({"t": "通过武当派三名弟子的试炼", "k": "wudang", "to": ["mountain", "he"]})
	else:
		q.append({"t": "北边武当山的武当派，似乎知道断碑谷的事", "k": "wudang", "to": ["mountain", "he"]})
	if t.call("cult"):
		q.append({"t": "你加入了血蝎教" if f.cult == "joined" else "你击退了柳青萝", "d": 1})
	else:
		q.append({"t": "西边黑水泽有血蝎教出没", "k": "cult", "to": ["marsh", "liu"]})
	if f.get("dock") == "q" and not t.call("reed"):
		q.append({"t": "去临江渡东边的芦苇荡，找到劫镖的鬼面人" if t.call("yu") else "问问临江渡码头上的老鱼，劫镖那晚看见了什么", "k": "reed", "to": ["dock", "@reeds"] if t.call("yu") else ["dock", "yu"]})
	elif t.call("reed"):
		q.append({"t": "临江渡劫镖案水落石出", "d": 1})
	elif t.call("dock"):
		q.append({"t": "你帮长缨镖局赶走了刀堂" if f.dock == "yang" else "你帮刀堂砸了长缨镖局", "d": 1})
	elif t.call("v_dock"):
		q.append({"t": "临江渡的镖局与刀堂势同水火，去看看怎么回事", "k": "dock", "to": ["dock", "yang"]})
	if f.get("temple") == "done":
		q.append({"t": "破少林铜人阵，习得金钟罩", "d": 1})
	elif f.get("temple") == "enemy":
		q.append({"t": "你打伤了少林方丈了尘", "d": 1})
	elif f.get("temple") == "trial":
		q.append({"t": "闯过少林寺铜人阵，拿到师父的信", "k": "temple", "to": ["temple", "liao"]})
	elif t.call("v_temple"):
		q.append({"t": "少林方丈了尘似乎认得你的玉佩", "k": "temple", "to": ["temple", "liao"]})
	if int(f.get("ore", 0)) == 1:
		q.append({"t": "把寒潭玄铁带给青川镇的铁匠阿虎", "k": "ore", "to": ["town", "hu"]})
	elif int(f.get("ore", 0)) == 2:
		q.append({"t": "寒潭玄铁已融入兵刃", "d": 1})
	if t.call("grove"):
		q.append({"t": "救出小蝶，苏晚萤传你梅花飞针" if t.call("suZ") else "回峨眉派告诉苏晚萤，小蝶已经得救", "d": 1 if t.call("suZ") else 0, "k": "grove", "to": ["firefly", "su"]})
	elif f.get("face") == "joined":
		q.append({"t": "你在峨眉后山投靠了无面堂", "d": 1})
	elif t.call("q_grove"):
		q.append({"t": "去峨眉后山东边的石阵，救出小蝶", "k": "grove", "to": ["firefly", "@grove"]})
	if t.call("shen"):
		q.append({"t": {"spared": "你饶了大师兄沈断云", "killed": "你亲手了结了沈断云", "ally": "你与沈断云结盟"}[f.shen], "d": 1})
	elif ev_n() >= 2:
		q.append({"t": "证据都指向一个人……回青川镇", "k": "shen", "to": ["town", "@shen"]})
	elif ev_n() > 0 or t.call("stele"):
		q.append({"t": "追查无面堂：临江渡、少林寺、峨眉后山（证据 " + str(ev_n()) + "/3，集齐两样即可）", "k": "trace", "to": _trace_to()})
	if f.get("hall") == "done":
		q.append({"t": "直捣鬼哭崖，无面堂主阎无相伏诛", "d": 1})
	elif t.call("zuoshi"):
		q.append({"t": "登上鬼哭崖顶的石殿，找阎无相了结师仇", "k": "hall", "to": ["cliff", "@wuxiang"]})
	elif t.call("shen"):
		q.append({"t": "穿过西边黑水泽南下鬼哭崖，直捣无面堂总舵", "k": "hall", "to": ["cliff", "@zuoshi"]})
	if t.call("vboss"):
		q.append({"t": "断碑谷之事已有了结局", "d": 1})
	elif f.get("hall") == "done":
		q.append({"t": "双玉已合璧：回南边断碑谷，了结断霜", "k": "valley", "to": ["valley", "@jian"]})
	elif t.call("stele"):
		q.append({"t": "碑心需双玉合璧——找出另外半块玉佩的下落", "k": "jade", "to": ["cliff", "@wuxiang" if t.call("zuoshi") else "@zuoshi"] if t.call("shen") else (["town", "@shen"] if ev_n() >= 2 else _trace_to())})
	elif clue_n() >= 2:
		q.append({"t": "线索已够：前往南边断碑谷", "k": "valley", "to": ["valley", "@jian"]})
	else:
		q.append({"t": "集齐线索，进入南边断碑谷（" + str(clue_n()) + "/3，至少需要2）", "k": "clues", "to": ["bamboo", "@zhao"] if not S.clues.has("map") and not t.call("bandit") else (["mountain", "he"] if not S.clues.has("token") and f.get("elder") != "enemy" else ["marsh", "liu"])})
	for sq in [["hua", "guajian", "华山", "huashan", "少林寺东边的华山论剑台，顾长风在等接得住剑阵的人", "gu"], ["gb", "lianhua", "丐帮", "beggar", "临江渡南边的破庙里，丐帮帮主葛三碗有事相求", "ge"],
			["tm", "xingyu", "唐门", "tang", "峨眉后山北边的唐家堡，唐门卖暗器，也设机关阵", "tangqi"], ["kl", "hanfeng", "昆仑", "kunlun", "武当山西边的昆仑雪岭，聂寒川只问功夫", "nie"]]:
		if f.get(sq[0]) == 9:
			q.append({"t": "你与" + sq[2] + "结下了死仇", "d": 1})
		elif has(sq[1]):
			q.append({"t": "你学得了" + sq[2] + "的武学", "d": 1})
		elif t.call("v_" + sq[3]):
			q.append({"t": sq[4], "k": sq[0], "to": [sq[3], sq[5]]})
	if has("lianzhu"):
		q.append({"t": "你学得了神箭山庄的武学", "d": 1})
	elif t.call("intro"):
		q.append({"t": "青川镇试招木桩旁，神箭山庄庄主岳惊弦在教人射箭", "k": "bow", "to": ["town", "yue"]})
	if not t.call("q_bandit") and not t.call("bandit"):
		q.push_front({"t": "和青川镇的人聊聊，打听断碑谷的消息", "k": "talk", "to": ["town", "lei"]})
	if t.call("dusk") and not t.call("vboss") and f.get("hall") != "done":
		q.push_front({"t": "日已西沉：断碑谷的封印松动了，随时可以进谷了结断霜", "k": "valley", "to": ["valley", "@jian"]})
	return q

## the nearest trace of 无面堂 still to be found
func _trace_to() -> Array:
	var f: Dictionary = S.f
	if not S.ev.has("mask"):
		if truthy(f.get("yu")) and not truthy(f.get("reed")):
			return ["dock", "@reeds"]
		if f.get("dock") == "q":
			return ["dock", "yu"]
		if not truthy(f.get("dock")):
			return ["dock", "yang"]
	if not S.ev.has("letter") and f.get("temple") != "enemy":
		return ["temple", "liao"]
	if not S.ev.has("brand") and f.get("face") != "joined":
		return ["firefly", "@grove" if truthy(f.get("q_grove")) else "su"]
	return ["dock", null]

# ---- endings -----------------------------------------------------------------
func ending(c: String) -> void:
	var k: String
	if c == "seal":
		k = ("reunion" if S.f.get("shen") == "spared" else "hero") if S.al >= 20 else "turn"
	elif c == "take" and S.f.get("shen") == "ally":
		k = "faceless"
	elif c == "take":
		if S.al <= -20:
			k = "cult" if S.f.get("cult") == "joined" else ("bandit" if S.f.get("bandit") == "joined" else "demon")
		else:
			k = "lost"
	else:
		k = "wander"
	S.ended = k
	var fresh_t: Array = Saga.on_end(k)
	save()
	later(0.6, func():
		if U:
			U.show_end(D.ENDS[k][0], D.ENDS[k][1] + epilogue(), fresh_t)
		A.sfx("lvl"))

func epilogue() -> String:
	var f = S.f
	var L := []
	if f.get("dock") == "q" and truthy(f.get("reed")):
		L.append("临江渡：长缨镖局与怒涛刀堂和好如初，两家合开了一条水路镖线。")
	elif f.get("dock") == "yang":
		L.append("临江渡：怒涛刀堂散了，杨红缨的红缨枪成了渡口唯一的规矩。")
	elif f.get("dock") == "huo":
		L.append("临江渡：长缨镖局的招牌被摘下，霍沉舟的刀堂独霸了江面。")
	if f.get("temple") == "done":
		L.append("少林寺：铜人阵上多了一道新刻的名字，小沙弥每天都去看。")
	elif f.get("temple") == "enemy":
		L.append("少林寺：了尘闭关不出，山门从此不再为外人而开。")
	if truthy(f.get("grove")):
		L.append("峨眉后山：小蝶拜了苏晚萤为师，夜里提灯巡山的人又多了一个。")
	elif f.get("face") == "joined":
		L.append("峨眉后山：峨眉派封了山门，萤火照不到的地方，多了几座新坟。")
	if f.get("shen") == "killed":
		L.append("沈断云：老槐树下立了一块无字碑。" + ("每年清明，都有一个姑娘抱着一柄细剑来上香。" if f.get("aheng") == "truth" else ""))
	if f.get("aheng") == "lie":
		L.append("阿蘅：她在青川镇的茶馆里做了伙计，逢人就问有没有远方来的信。")
	elif f.get("aheng") == "ally":
		L.append("阿蘅：有人说她独自下了鬼哭崖，再没有回头。")
	if truthy(f.get("jianchi")):
		L.append("试剑洞：洞里的剑影少了许多。樵夫说，夜里常听见洞底有人大笑。")
	if f.get("dou") == "kind":
		L.append("豆子：后来真的进了武当派，逢人就说是一位大侠救了他。")
	if f.get("hua") == 9:
		L.append("华山：论剑台空了。有人说，华山弟子下山时，每人都带着一张你的画像。")
	elif has("guajian"):
		L.append("华山：论剑台的石壁上多了一道剑痕，顾长风不许弟子们磨掉。")
	if f.get("gb") == 9:
		L.append("丐帮：天下的叫花子都记住了你的脸。从此你走到哪里，都讨不到一口热汤。")
	elif has("lianhua"):
		L.append("丐帮：破庙翻修成了义学，葛三碗说，教孩子们识字比教棍法要紧。")
	if f.get("tm") == 9:
		L.append("唐门：唐家堡的悬赏榜上，你的名字排在第一位。")
	elif has("xingyu"):
		L.append("唐门：唐七娘托人带话，说你那笔账两清了——下回再来，价钱另算。")
	if has("hanfeng"):
		L.append("昆仑：雪岭上的老人还站在雪里。他说，山下总算有个接得住他三招的人。")
	if has("chuanyun"):
		L.append("神箭山庄：岳惊弦回山庄去了。临走他说，你那一箭，已经比他当年稳。")
	return ("\n\n" + "\n".join(L)) if L.size() else ""

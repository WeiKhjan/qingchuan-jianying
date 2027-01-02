extends Node
## Game state shared by every area: the save data, the data tables ported from
## the browser game, the rules (stats, gear, martial arts, levels) and the
## signals the HUD and areas listen to. (Autoload "Game".)

signal state_changed
signal toast(text: String)
signal look_changed            # the hero's gear changed: rebuild the body
signal skills_changed          # the skill bar changed
signal rose(lv: int)          # the hero rose a level: the light of 突破 (see LevelFx)
signal leveled(text: String)   # level up or an art broke through
signal hailed(title: String, sub: String)   # something worth a banner of its own (a 试剑 milestone)
signal ended(key: String)
signal learned(k: String)       # a new art: the lesson card

const Store := preload("res://scripts/save_file.gd")
const SAVE := Store.PATH
const VERSION := Store.VERSION
var save_issue := Store.FileState.MISSING
var at_title := false
var save_failed := false

## Collision layers (bit values). Names are also set in project.godot.
const L_WORLD := 1
const L_ACTOR := 2
const L_INTERACT := 4

const CN := ["零", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]
const SKT := ["初窥门径", "初窥门径", "略有小成", "略有小成", "融会贯通", "融会贯通", "炉火纯青", "炉火纯青", "登峰造极", "出神入化"]
const CLUE := {"map": "半张断碑谷地图", "token": "真武令", "poison": "蝎王毒"}
const EVD := {"mask": "碎裂的白瓷面具", "letter": "师父的遗信", "brand": "无面铁牌"}
const RAR := ["", "凡品", "良品", "珍品", "绝品"]
const RARC := [Color.WHITE, Color("c8c0b0"), Color("7ad08a"), Color("6ab0ff"), Color("ffb050")]
const SLOTS := [["wep", "兵器"], ["body", "衣甲"], ["head", "头饰"], ["acc", "佩饰"]]
const JH_BOOK := ["lie", "xuan", "zhi", "gui"]
const PAGE_RATE := 0.4
const PAGE_XP := 10
const BOOK_BOSS := 0.5
const BOOK_ELITE := 0.2
const ELITE_RATE := 0.2
## How tough enemies are, by the 难度 setting: [health, damage, wind-up time, rest between attacks].
const DIFF_NAMES := ["从容", "江湖", "宗师"]
const DIFF := [[1.0, 1.0, 1.0, 1.0], [1.4, 1.3, 0.88, 0.75], [1.9, 1.7, 0.78, 0.6]]

func diff() -> int:
	return clampi(int(state.get("diff", 1)), 0, 2)
const SECT_LV := {"恒山": [0, 7], "星宿": [0, 7], "华山": [0, 6], "丐帮": [0, 6], "唐门": [0, 6], "昆仑": [0, 6], "神箭山庄": [0, 6]}
const SECT_LV0 := [0, 5, 9]
const SKCOL := {"lianzhu": 0xd6ea70, "chuanyun": 0xbff0ff, "jianyu": 0xe8f0a0, "xiewei": 0xd8306a, "duanlang": 0x58b8ff, "hengsao": 0xffc870, "yunxia": 0xffb8d8, "dubao": 0x9a50e0, "chuanlin": 0xa8d0ff, "zuibu": 0xe8b050, "huixuan": 0xc0a0ff, "binglao": 0x90d8ff, "guajian": 0x9ac4ff, "luoyan": 0xc0d8ff, "lianhua": 0xe0b860, "pofeng": 0xf0b050, "xingyu": 0xb890ff, "jili": 0xa8a8c0, "hanfeng": 0xb0e4ff, "binghe": 0x90d4ff, "dash": 0x9fe8ff, "arc": 0xbff6ff, "palm": 0x9fdcff, "claw": 0xff3a5a, "tide": 0xffc070, "star": 0xff8a5a, "bell": 0xffd060, "fly": 0x9affd0, "lie": 0xffb870, "xuan": 0xffe0a0, "zhi": 0xe8dcff, "gui": 0x8affb0, "chun": 0x8affc8, "lian": 0xffd860, "dupalm": 0x8aff4a, "duwu": 0x9aff5a, "liuyun": 0xbff6ff, "chunyang": 0xfff0b0, "fuhu": 0xffc060, "fanyin": 0xffd860, "qingying": 0x9affd0, "hanyue": 0xcfeeff, "xiegou": 0xff3a5a, "juanchao": 0x6ac8ff, "qianxing": 0xff8a5a}

var state := {}
var has_save := false
var skills := {}
var weapon_classes := {}
var gear := {}
var enemies := {}
var drops := {}
var sects := {}
var enemy_looks := {}
var sect_of := {}      # art -> sect name
var world              # the World node of the area being played (set by main.gd)
var hero_buff := 0.0   # attack bonus from 金莲护法, set by the hero

var sel_skill := 0     # which art on the bar the right mouse button uses (keyboard-and-mouse play)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	skills = _table("skills")
	weapon_classes = _table("weapon_classes")
	gear = _table("gear")
	enemies = _table("enemies")
	drops = _table("drops")
	sects = _table("sects")
	enemy_looks = _table("enemy_looks")
	for s in sects.get("arts", {}):
		for k in sects["arts"][s]:
			sect_of[k] = s
	for s in Pvp.KIT:               # 门派争锋's third arts belong to their sects too
		for k in Pvp.KIT[s]:
			if not sect_of.has(k) and skills.get(k, {}).get("pv", false):
				sect_of[k] = s
	if not load_game():
		state = fresh()

func _table(nm: String) -> Dictionary:
	var f := FileAccess.open("res://data/%s.json" % nm, FileAccess.READ)
	if f == null:
		push_warning("Game: data table missing: " + nm)
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}

## Same shape as the browser game's save, so numbers and ids carry over.
func fresh() -> Dictionary:
	return {
		"v": VERSION, "area": "town", "from": "",
		"hp": 130, "mhp": 130, "bhp": 120, "qi": 100, "mqi": 100, "bqi": 100, "lv": 1, "xp": 0, "atk": 10,
		"silver": 20, "al": 0, "sw": 0, "pot": 2, "ended": "",
		"snd": true, "mus": true, "vib": true,
		"sk": ["dash"], "art_bars": {}, "known": ["dash"], "sl": {},
		"inv": ["w0", "b0", "h0", "a0"], "eq": {"wep": "w0", "body": "b0", "head": "h0", "acc": "a0"},
		"f": {}, "clues": [], "ev": [],
	}

func load_game() -> bool:
	has_save = false
	var d := {}
	save_issue = Store.inspect(SAVE, d)
	if save_issue == Store.FileState.MISSING and Store.inspect(Store.BACKUP, {}) == Store.FileState.OK:
		save_issue = Store.FileState.DAMAGED
	if save_issue != Store.FileState.OK:
		return false
	state = fresh()
	state.merge(d, true)
	# JSON turns every number into a float: put whole numbers back.
	for k in ["hp", "mhp", "bhp", "mqi", "bqi", "lv", "xp", "atk", "silver", "al", "sw", "pot"]:
		state[k] = int(state[k])
	for k in state["sl"]:
		state["sl"][k]["lv"] = int(state["sl"][k]["lv"])
		state["sl"][k]["xp"] = int(state["sl"][k]["xp"])
	if state.has("iron"):
		state["iron"] = int(state["iron"])
	if not d.has("known"):
		state["known"] = state["sk"].filter(func(k): return skills.has(k))
	Arts.restore_bars(state, wc_cur(), skills, d.get("art_bars"))
	for k in state["known"]:
		arm_for(k, true)            # a journey begun before arts asked for their weapon
	recalc()
	has_save = true
	return true

func needs_recovery() -> bool:
	return save_issue in [Store.FileState.DAMAGED, Store.FileState.NEWER, Store.FileState.UNREADABLE]

func save_game() -> bool:
	if at_title or needs_recovery() or Coop.on:
		return false          # 同道共战 is never saved: the save is read back on leaving
	save_failed = not Store.commit(state)
	if save_failed:
		toast.emit("存档失败，请检查剩余空间")
		return false
	save_issue = Store.FileState.OK
	has_save = true
	return true

## Settings that belong to the player, not to a hero: kept on a new game and in 同道共战.
const PREFS := ["snd", "snd_v", "mus", "mus_v", "vib", "ctl", "diff", "camd", "cam_wide", "cam_v2", "coopd", "pvd", "pvfree", "pvsect", "shake", "flashes", "blood", "cine", "bossin", "invy", "sens", "touch_layout", "large_text"]

## 同道共战: everyone starts as a new hero with the starting gear (the save is read
## back on leaving). Nothing here is ever saved.
func coop_fresh() -> void:
	var previous := state
	state = fresh()
	for k in PREFS + ["tips"]:
		if previous.has(k):
			state[k] = previous[k]
	recalc()
	heal_full()
	look_changed.emit()
	skills_changed.emit()

func new_game() -> bool:
	if needs_recovery():
		return false
	# Preserve preferences before the first save and before listeners rebuild.
	var previous := state
	state = fresh()
	for k in PREFS:
		if previous.has(k):
			state[k] = previous[k]
	Saga.roll()
	if not save_game():
		state = previous
		return false
	state_changed.emit()
	look_changed.emit()
	skills_changed.emit()
	return true

## 再入江湖: after an ending the journey can begin again with everything the hero has learned
## and carries. Nobody remembers them, and every foe is stronger each time round.
const NG_KEEP := ["lv", "xp", "mhp", "bhp", "mqi", "bqi", "atk", "silver", "pot", "sw", "sk", "art_bars", "known", "sl", "inv", "eq", "boons", "tips", "gr", "rf", "iron"]
const NG_MAX := 5

func ng() -> int:
	return int(state.get("ng", 0))

## What this journey multiplies in every foe, over the first: x health, y harm, z experience.
func ng_mul() -> Vector3:
	var n := mini(ng(), NG_MAX)
	return Vector3(1.0 + 0.8 * n, 1.0 + 0.4 * n, 1.0 + 0.5 * n)

## How often a group in the wild is led by an elite: more often each time round.
func elite_rate() -> float:
	return minf(0.4, ELITE_RATE * (1.0 + mini(ng(), NG_MAX)))

func new_game_plus() -> bool:
	if needs_recovery() or str(state.get("ended", "")) == "":
		return false
	var previous := state
	state = fresh()
	for k in PREFS + NG_KEEP:
		if previous.has(k):
			state[k] = previous[k]
	state["ng"] = int(previous.get("ng", 0)) + 1
	if previous.has("trial"):
		state["trial"] = {"best": int(previous["trial"].get("best", 0))}     # the cave's prizes can be won again
		if previous["trial"].has("t"):
			state["trial"]["t"] = previous["trial"]["t"]
	recalc()
	state["hp"] = state["mhp"]
	state["qi"] = state["mqi"]
	Saga.roll()
	if not save_game():
		state = previous
		return false
	var m := Saga.rec()
	if ng() > int(m.get("ng", 0)):
		m["ng"] = ng()
		Saga.save_meta()
	state_changed.emit()
	look_changed.emit()
	skills_changed.emit()
	return true

# ---------------------------------------------------------------- settings and records
const VOL_DB := [-80.0, -16.0, -9.0, -4.0, 0.0]        # 关, 25%, 50%, 75%, 100%
const VOL_NAMES := ["关", "25%", "50%", "75%", "100%"]
const SENS := [0.5, 0.75, 1.0, 1.4, 1.9]
const SENS_NAMES := ["很慢", "慢", "适中", "快", "很快"]

## Loudness step (0 to 4) of "mus" or "snd"; saves from before the steps count as full or off.
func vol(k: String) -> int:
	if not state.get(k, true):
		return 0
	return clampi(int(state.get(k + "_v", 4)), 1, 4)

func set_vol(k: String, v: int) -> void:
	state[k] = v > 0
	if v > 0:
		state[k + "_v"] = v

func sens() -> float:
	return SENS[clampi(int(state.get("sens", 2)), 0, 4)]

## Adds to a record of this playthrough: "t" seconds played, "kills", "deaths", "perf" perfect dodges.
func stat(k: String, add := 1.0) -> void:
	if not state.has("stats"):
		state["stats"] = {}
	state["stats"][k] = float(state["stats"].get(k, 0.0)) + add

func stat_max(k: String, v: float) -> void:
	if not state.has("stats"):
		state["stats"] = {}
	state["stats"][k] = maxf(float(state["stats"].get(k, 0.0)), v)

func stat_get(k: String) -> int:
	return int(state.get("stats", {}).get(k, 0.0))

## "38 分 12 秒" from seconds.
func time_txt(sec: int) -> String:
	if sec >= 3600:
		return "%d 小时 %d 分" % [sec / 3600, (sec % 3600) / 60]
	return "%d 分 %d 秒" % [sec / 60, sec % 60]

## A title for the finished journey, from how cleanly it was fought.
func rank() -> String:
	var d := stat_get("deaths")
	var c := stat_get("combo")
	if d == 0 and c >= 40:
		return "一代宗师"
	if d <= 2 and c >= 25:
		return "名动江湖"
	if d <= 6:
		return "江湖豪侠"
	return "百折不挠"

func flag(k: String):
	return state["f"].get(k)

func set_flag(k: String, v = 1) -> void:
	state["f"][k] = v
	state_changed.emit()

func say(text: String) -> void:
	toast.emit(text)

func later(sec: float, f: Callable) -> void:
	get_tree().create_timer(sec, false).timeout.connect(f)

static func col(hex: int) -> Color:
	return Color(((hex >> 16) & 255) / 255.0, ((hex >> 8) & 255) / 255.0, (hex & 255) / 255.0)

# ---------------------------------------------------------------- stats
func has(k: String) -> bool:
	return k in state["known"]

func clue_n() -> int:
	return state["clues"].size()

func ev_n() -> int:
	return state["ev"].size()

func eq_sum(k: String) -> float:
	var s := 0.0
	for slot in state["eq"]:
		var id = state["eq"][slot]
		if id != null and gear.has(str(id)):
			s += float(gear[str(id)].get(k, 0)) + Gear.extra(id, k)
	return s

func wc_of(id) -> String:
	if id == null or not gear.has(str(id)):
		return "sword"
	return str(gear[str(id)].get("look", {}).get("wep", "sword"))

func wc_cur() -> String:
	return wc_of(state["eq"].get("wep"))

## Attack value from the base stat plus worn gear (and 金莲护法 while it lasts).
func attack() -> int:
	var a := int(state.get("atk", 10)) + int(eq_sum("atk"))
	return int(round(a * (1.0 + hero_buff)))

func defense() -> int:
	return int(eq_sum("def")) + int(state.get("bdef", 0)) + 3 * Saga.boon_n("jinshen")

func crit() -> float:
	return 0.15 + eq_sum("crit") + (0.1 if slv(wc_cur()) >= 10 else 0.0) + 0.06 * Saga.boon_n("lingxi")

func kbm() -> float:
	var it: Dictionary = gear.get(str(state["eq"].get("wep")), {})
	return float(it.get("kb", 1.0))

func recalc() -> void:
	state["mhp"] = int(state["bhp"]) + int(eq_sum("hp"))
	state["mqi"] = int(state["bqi"]) + int(eq_sum("qi"))
	state["hp"] = minf(state["hp"], state["mhp"])
	state["qi"] = minf(state["qi"], state["mqi"])

func heal_full() -> void:
	state["hp"] = state["mhp"]
	state["qi"] = state["mqi"]
	state_changed.emit()

func need_xp() -> int:
	return 30 + int(state["lv"]) * 25

func stat_txt(it: Dictionary) -> String:
	var a: Array[String] = []
	if it.get("s") == "wep":
		a.append(str(weapon_classes[str(it.get("look", {}).get("wep", "sword"))]["n"]))
	if it.has("atk"): a.append("攻+%d" % int(it["atk"]))
	if it.has("def"): a.append("防+%d" % int(it["def"]))
	if it.has("hp"): a.append("气血+%d" % int(it["hp"]))
	if it.has("qi"): a.append("内力+%d" % int(it["qi"]))
	if it.has("crit"): a.append("会心+%d%%" % int(round(float(it["crit"]) * 100)))
	if it.has("kb"): a.append("击退更远")
	return " ".join(a) if a.size() else "无加成"

func align_name() -> String:
	var al := int(state["al"])
	return "侠名远扬" if al >= 40 else "行侠仗义" if al >= 10 else "亦正亦邪" if al > -10 else "心术不正" if al > -40 else "恶名昭著"

# ---------------------------------------------------------------- martial arts
func slv(k: String) -> int:
	var o = state["sl"].get(k)
	return int(o["lv"]) if o else 1

func sneed(lv: int) -> int:
	return 10 + lv * 4

func sk_name(k: String) -> String:
	return str(weapon_classes[k]["art"]) if weapon_classes.has(k) else str(skills[k]["n"])

func sk_cat(k: String) -> String:
	var need := Arts.wield_txt(k)
	return ("门派·" + str(sect_of[k]) if sect_of.has(k) else "江湖") + (" · " + need if need != "" else "")

## Optional practice for each weapon. These flags round-trip through old saves.
const DRILLS := ["post", "clash", "roll"]

func drill_count(family: String) -> int:
	var n := 0
	for task in DRILLS:
		if flag("practice_" + family + "_" + task):
			n += 1
	return n

func practice(task: String) -> void:
	var family := wc_cur()
	var key := "practice_" + family + "_" + task
	if flag(key) or task not in DRILLS:
		return
	set_flag(key)
	if drill_count(family) == DRILLS.size():
		state.pot = int(state.pot) + 1
		sk_xp(family, 8)
		say("试招完成，获得金创药和八点兵器心得")
		Sfx.play("lvl")
	elif task == "post":
		say("再试试迎击金色招式，翻滚避开红色招式")
	save_game()

func sk_mul(k: String) -> float:
	var zc := 0.25 if weapon_classes.has(k) and flag("zc_" + k) else 0.0
	return 1.0 + (slv(k) - 1) * 0.1 + zc

func sk_cd(k: String) -> float:
	return float(skills[k]["cd"]) * (1.0 - (slv(k) - 1) * 0.035) * pow(0.9, Saga.boon_n("jifeng")) * (Coop.I.pv.cdr if Coop.pvp else 1.0)

func sk_q(k: String) -> int:
	return int(round(float(skills[k]["q"]) * (1.0 - (slv(k) - 1) * 0.03)))

## Adds practice to an art; announces a breakthrough.
func sk_xp(k: String, n: int) -> void:
	if Coop.on:
		return                # nothing learned with friends is kept, so nothing is shown
	if not state["sl"].has(k):
		state["sl"][k] = {"lv": 1, "xp": 0}
	var o: Dictionary = state["sl"][k]
	if int(o["lv"]) >= 10:
		return
	o["xp"] = int(o["xp"]) + n
	var up := false
	while int(o["lv"]) < 10 and int(o["xp"]) >= sneed(int(o["lv"])):
		o["xp"] = int(o["xp"]) - sneed(int(o["lv"]))
		o["lv"] = int(o["lv"]) + 1
		up = true
	if int(o["lv"]) >= 10:
		o["xp"] = 0
	if up:
		var lv := int(o["lv"])
		say("「%s」突破至第%s重 · %s%s" % [sk_name(k), CN[lv], SKT[lv - 1], "　领悟新变化！" if lv == 5 or lv == 10 else ""])
		leveled.emit("%s 第%s重" % [sk_name(k), CN[lv]])
		skills_changed.emit()

## Puts an art on the bar at slot i (the slot decides its key). An art already on the
## bar trades places with whatever is there; a new one takes the slot over.
func slot_art(k: String, i: int) -> void:
	if i < 0 or i >= 4 or not Arts.fits(k) or not skills.has(k) or not has(k):
		return
	var sk: Array = state["sk"]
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
	if k in state.sk:
		state.sk.erase(k)
		_bar_edited()

func _bar_edited() -> void:
	state.art_bars[wc_cur()] = state.sk.duplicate()
	sel_skill = clampi(sel_skill, 0, maxi(0, state["sk"].size() - 1))
	skills_changed.emit()
	save_game()

func learn(k: String) -> void:
	if has(k):
		return
	state["known"].append(k)
	Arts.learned_art(state, wc_cur(), skills, k)
	if Arts.fits(k) and not k in state.sk:
		later(1.8, func(): say("招式栏已满，可在「志 → 武学」中替换"))
	arm_for(k)
	say("习得武学「%s」" % skills[k]["n"])
	learned.emit(k)
	leveled.emit("习得 " + str(skills[k]["n"]))
	skills_changed.emit()
	state_changed.emit()

## An art that needs a weapon of a kind the hero has none of comes with a plain one.
func arm_for(k: String, quiet := false) -> void:
	var need := Arts.wield(k)
	if need.is_empty() or owned_weapons().any(func(id): return wc_of(id) in need):
		return
	var id: String = Arts.STARTER[need[0]]
	state["inv"].append(id)
	if not quiet:
		later(3.2, func(): say("得到一件「%s」，可用来施展「%s」" % [gear[id]["n"], sk_name(k)]))

## The weapon a sect's disciple sets out with, put in the hero's hand.
func sect_arm(sec: String) -> void:
	var id := Arts.sect_weapon(sec)
	if not (id in state["inv"]):
		state["inv"].append(id)
	equip(id)

func sect_lvs(sec: String) -> Array:
	return SECT_LV.get(sec, SECT_LV0)

## The next art a sect will teach: {"k": art, "lv": level needed}, or {}.
func sect_next(sec: String) -> Dictionary:
	var a: Array = sects["arts"].get(sec, [])
	if a.is_empty() or not has(a[0]):
		return {}
	for i in range(1, a.size()):
		if not has(a[i]):
			return {"k": a[i], "lv": sect_lvs(sec)[i]}
	return {}

func sect_ready(sec: String) -> bool:
	var n := sect_next(sec)
	return not n.is_empty() and int(state["lv"]) >= int(n["lv"]) and Story.LESSON.has(n["k"])

# ---------------------------------------------------------------- gear, money, reputation
func give_item(id: String, wear := false) -> void:
	if not gear.has(id):
		return
	if not (id in state["inv"]):
		state["inv"].append(id)
		var it: Dictionary = gear[id]
		later(1.5, func(): say("获得装备「%s」（%s）· 在「志 → 装备」中换上" % [it["n"], stat_txt(it)]))
	if wear:
		equip(id)
	state_changed.emit()

func equip(id: String) -> void:
	if not gear.has(id) or not (id in state["inv"]):
		return
	var changed_family: bool = gear[id]["s"] == "wep" and wc_of(id) != wc_cur()
	state["eq"][gear[id]["s"]] = id
	if changed_family:
		state["sk"] = Arts.bar_for(state, wc_cur(), skills)
		sel_skill = clampi(sel_skill, 0, maxi(0, state["sk"].size() - 1))
	recalc()
	look_changed.emit()
	skills_changed.emit()
	state_changed.emit()
	save_game()

func unequip(slot: String) -> void:
	if slot == "head" or slot == "acc":
		state["eq"][slot] = null
		recalc()
		look_changed.emit()
		state_changed.emit()
		save_game()

func owned_weapons() -> Array:
	return state["inv"].filter(func(id): return gear.has(id) and gear[id]["s"] == "wep")

func gain(n: int) -> void:
	state["silver"] = int(state["silver"]) + n
	if n > 0:
		Sfx.play("coin")
		say("获得 %d 两银子" % n)
	state_changed.emit()

func align(n: int) -> void:
	state["al"] = clampi(int(state["al"]) + n, -100, 100)
	say("侠义 +%d" % n if n > 0 else "邪气 +%d" % -n)

func clue(k: String) -> void:
	if not (k in state["clues"]):
		state["clues"].append(k)
		later(0.9, func(): say("获得线索：%s（%d/3）" % [CLUE[k], clue_n()]))

func evid(k: String) -> void:
	if not (k in state["ev"]):
		state["ev"].append(k)
		later(0.9, func():
			say("获得证据：%s（%d/3）" % [EVD[k], ev_n()])
			if ev_n() == 2:
				later(3.4, func(): say("真相渐近……回青川镇看看")))

## Spends experience on levels; returns true when the hero levelled up.
func check_level() -> bool:
	var up := false
	while int(state["xp"]) >= need_xp():
		state["xp"] = int(state["xp"]) - need_xp()
		state["lv"] = int(state["lv"]) + 1
		state["bhp"] = int(state["bhp"]) + 15
		state["atk"] = int(state["atk"]) + 2
		recalc()
		up = true
	if up:
		heal_full()
		Sfx.play("lvl")
		leveled.emit("突破！修为 %d" % int(state["lv"]))
		rose.emit(int(state["lv"]))
		later(1.6, func():
			if flag("temple") == "enemy":
				var nx := sect_next("少林")
				while not nx.is_empty() and int(state["lv"]) >= int(nx["lv"]):
					learn(nx["k"])
					say("你翻看了尘留下的经卷，自行参悟出「%s」" % skills[nx["k"]]["n"])
					nx = sect_next("少林")
			var rd: Array = []
			for s in sects["arts"]:
				if s != "恒山" and s != "星宿" and sect_ready(s):
					rd.append(str(sects["masters"][s]))
			if rd.size():
				say("修为精进，可回去向%s请教新的门派武学" % "、".join(rd)))
		save_game()
	return up

func _notification(what: int) -> void:
	# Phones can kill a paused app without warning: save when we lose focus.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if state.size():
			save_game()

class_name Saga
extends RefCounted
## What makes one journey differ from the next: 悟道 (one of three after each
## boss), 奇遇 (four chance meetings out of ten), the day that runs from dawn to
## sunset, and the record of titles, endings and origins kept across journeys.

const META := "user://meta.json"
## seconds of play from dawn to sunset; sunset only opens the last act, it never ends a journey
const DAY := 1560.0
const HOURS := ["辰时", "巳时", "午时", "未时", "申时", "酉时"]

# ---------------------------------------------------------------- 悟道
## key -> [name, what it does]
const BOONS := {
	"tiegu": ["铁骨", "气血上限 +30"],
	"juqi": ["聚气", "内力上限 +25"],
	"liren": ["利刃", "攻击 +3"],
	"lingxi": ["灵犀", "会心 +6%"],
	"jinshen": ["金身", "防御 +3"],
	"shizhan": ["嗜战", "每击败一名敌人，回复 4% 气血"],
	"jifeng": ["疾风", "所有招式调息加快一成"],
	"tongming": ["通明", "奥义威力再加两成"],
	"poshi": ["破势", "敌人更容易被打到气绝"],
	"huichun": ["回春", "气血内力回满，金创药 +2"],
}

static func _o(t: String, go := "", a := []) -> Dictionary:
	return {"t": t, "go": go, "a": a}

static func _n(n: String, t: String, o := []) -> Dictionary:
	return {"n": n, "t": t, "o": o}

static func boon_n(k: String) -> int:
	return int(Game.state.get("boons", {}).get(k, 0))

## a boss has fallen: one more choice is owed
static func boss_down(kind: String) -> void:
	if kind == "jianpo":
		return
	Game.state["boon_due"] = int(Game.state.get("boon_due", 0)) + 1

static func boon_due() -> bool:
	return int(Game.state.get("boon_due", 0)) > 0

static func take_boon(k: String) -> void:
	var st := Game.state
	if not st.has("boons"):
		st["boons"] = {}
	st["boons"][k] = int(st["boons"].get(k, 0)) + 1
	st["boon_due"] = maxi(0, int(st.get("boon_due", 0)) - 1)
	st["boon_opts"] = []
	match k:
		"tiegu":
			st["bhp"] = int(st["bhp"]) + 30
			Game.recalc()
			st["hp"] = minf(float(st["mhp"]), float(st["hp"]) + 30.0)
		"juqi":
			st["bqi"] = int(st["bqi"]) + 25
			Game.recalc()
		"liren":
			st["atk"] = int(st["atk"]) + 3
		"huichun":
			st["pot"] = mini(5, int(st["pot"]) + 2)
			Game.heal_full()
	Sfx.play("lvl")
	Game.say("悟得「%s」：%s" % [BOONS[k][0], BOONS[k][1]])
	Game.state_changed.emit()
	Game.save_game()

static func _boon_node() -> Dictionary:
	var st := Game.state
	var opts: Array = st.get("boon_opts", [])
	if opts.size() != 3:
		var pool: Array = BOONS.keys()
		pool.shuffle()
		opts = pool.slice(0, 3)
		st["boon_opts"] = opts
	var oo := []
	for k in opts:
		var n := boon_n(k)
		oo.append(_o("%s：%s%s" % [BOONS[k][0], BOONS[k][1], "" if n == 0 else "（已悟 %d 次）" % n], "", [["call", take_boon.bind(k)]]))
	return _n("悟道", "一场恶战下来，你心里忽然通透了几分。此刻最想把哪一样练进骨子里？（三选一，这一路都算数）", oo)

# ---------------------------------------------------------------- 奇遇
## key -> [who, look, places it can turn up]
const QY := {
	"biao": ["受伤的镖师", {"robe": 0xa8262a, "trim": 0xf0e0c0, "hair": 0x1a1410, "wep": "spear"}, ["bamboo", "dock", "mountain"]],
	"du": ["摇骰子的汉子", {"robe": 0x5a4a32, "trim": 0x2a2218, "hair": 0x1a1410, "beard": 0x1a1410}, ["dock", "beggar", "bamboo"]],
	"yi": ["游方郎中", {"robe": 0x6a8a7a, "trim": 0xe8e0d0, "hair": 0x8a8a8a, "beard": 0xb0b0b0, "hat": "straw", "hatC": 0xa88a4a}, ["marsh", "firefly", "temple"]],
	"shu": ["落难书生", {"robe": 0xd8d4c8, "trim": 0x4a5a7a, "hair": 0x1a1410, "hat": "cap", "hatC": 0x2a2a34, "scale": 0.94}, ["bamboo", "mountain", "temple"]],
	"gai": ["晒太阳的老乞丐", {"robe": 0x6a5a44, "trim": 0x3a3026, "hair": 0xb0b0b0, "beard": 0xc8c8c8, "bun": false}, ["temple", "huashan", "beggar"]],
	"zei": ["慌张的小贼", {"robe": 0x3a3a44, "trim": 0x1a1a22, "hair": 0x1a1410, "bun": false, "scale": 0.84}, ["dock", "marsh", "tang"]],
	"bei": ["无名石碑", {"robe": 0x7a7a74, "trim": 0x5a5a56, "skin": 0x8a8a84, "hair": null, "scale": 0.9}, ["mountain", "kunlun", "firefly"]],
	"kuang": ["比武狂人", {"robe": 0x8a3a2a, "trim": 0x2a1a14, "hair": 0x1a1410, "bare": true, "armSkin": true, "beard": 0x1a1410, "scale": 1.18}, ["bamboo", "huashan", "kunlun"]],
	"hai": ["迷路的孩子", {"robe": 0xd88a5a, "trim": 0xf0e0c0, "hair": 0x1a1410, "scale": 0.62}, ["marsh", "firefly", "beggar"]],
	"shang": ["黑市商人", {"robe": 0x2a2630, "trim": 0x8a6ad0, "hair": 0x1a1410, "hat": "straw", "hatC": 0x2a2630}, ["tang", "dock", "marsh"]],
}
static var _res := ""

## four of the ten, each in a place of its own
static func roll() -> void:
	var keys: Array = QY.keys()
	keys.shuffle()
	var out := {}
	for k in keys:
		if out.size() >= 4:
			break
		var places: Array = (QY[k][2] as Array).duplicate()
		places.shuffle()
		for p in places:
			if not out.has(p):
				out[p] = k
				break
	Game.state["qy"] = out

static func here(area_id: String) -> String:
	if not Game.state.has("qy"):
		roll()
	var k := str(Game.state["qy"].get(area_id, ""))
	return "" if k == "" or Game.flag("qy_" + k) else k

## puts the meeting of this area, if it has one left, beside the way in
static func place(area: GameArea, from: String) -> void:
	var k := here(area.area_id)
	if k == "":
		return
	var p := area.entry_point(from)
	var back := area.centre - p
	back.y = 0.0
	if back.length() < 0.5:
		back = Vector3(0, 0, -1)
	back = back.normalized()
	var side := Vector3(back.z, 0, -back.x)
	var pos := p + back * 6.0 + side * 1.8
	pos.y = 0.0
	area.add_npc({"id": "qy", "n": QY[k][0], "pos": pos, "look": QY[k][1], "dlg": "qy_" + k,
		"face": atan2(-back.x - side.x * 0.5, -back.z - side.z * 0.5), "mark": func(): return true})

static func _done(k: String, text: String) -> Array:
	return [["flag", "qy_" + k, 1], ["call", func():
		_res = text
		if Game.world:
			Game.world.remove_npc("qy")]]

static func qy_left() -> int:
	var n := 0
	for a in Game.state.get("qy", {}):
		if not Game.flag("qy_" + str(Game.state["qy"][a])):
			n += 1
	return n

static func _heal_cap(add_hp: int, add_qi: int) -> void:
	var st := Game.state
	st["bhp"] = int(st["bhp"]) + add_hp
	st["bqi"] = int(st["bqi"]) + add_qi
	Game.recalc()
	st["hp"] = minf(float(st["mhp"]), float(st["hp"]) + add_hp)
	Game.state_changed.emit()

static func node(k: String) -> Dictionary:
	var st := Game.state
	var al := int(st["al"])
	var silver := int(st["silver"])
	match k:
		"boon":
			return _boon_node()
		"qy_res":
			return _n("旁白", _res)
		"qy_biao":
			var ob := []
			if int(st["pot"]) > 0:
				ob.append(_o("给他一瓶金创药", "qy_res", [["call", func(): st["pot"] = int(st["pot"]) - 1], ["align", 6], ["gain", 30]] + _done("biao", "他敷上药，长出一口气：「长缨镖局记你这份情。这点镖银你收下，莫嫌少。」")))
			ob.append(_o("搜走他的镖银（邪）", "qy_res", [["align", -8], ["gain", 60]] + _done("biao", "他瞪着你，却没有力气拦。你把镖银揣进怀里，没有回头。")))
			ob.append(_o("帮不上忙"))
			return _n("受伤的镖师", "（一个镖师靠着树坐着，捂着肋下的伤口，镖旗倒在一旁）少侠……劫镖的刚走。我这伤不碍事，就是血止不住。身上可有金创药？", ob)
		"qy_du":
			var od := []
			if silver >= 30:
				od.append(_o("押三十两", "qy_res", [["call", func():
					if randf() < 0.5:
						Game.gain(30)
						_res = "骰盅一开——四五六，大！汉子脸都绿了，数了三十两给你，收起摊子就走。"
					else:
						st["silver"] = int(st["silver"]) - 30
						Sfx.play("coin")
						_res = "骰盅一开——一二三，小。汉子笑嘻嘻地把你的三十两扫进怀里：「承让承让，下回再来！」"
					var keep := _res
					Story.run(_done("du", keep))]]))
			od.append(_o("掀了他的摊子（邪）", "", [["fight", {"ks": ["bandit", "bandit"], "at": true, "on_clear": "qy_duW", "hide": ["qy"]}]]))
			od.append(_o("不赌"))
			return _n("摇骰子的汉子", "（路边蹲着个摇骰盅的汉子）来来来，押大押小，一赔一！三十两一把，童叟无欺。", od)
		"qy_duW":
			Story.run([["flag", "qy_du", 1], ["align", -5], ["gain", 50]])
			return _n("旁白", "汉子和他的同伙抱头逃了，骰盅里滚出几锭碎银——骰子果然灌了铅。")
		"qy_yi":
			var oy := []
			if silver >= 40:
				oy.append(_o("买一粒（40两）", "qy_res", [["pay", 40], ["call", _heal_cap.bind(25, 0)]] + _done("yi", "丹药入腹，一股暖意散到四肢。气血上限 +25。")))
			if al >= 20 and silver >= 20:
				oy.append(_o("「行侠的人，也收四十两？」", "qy_res", [["pay", 20], ["call", _heal_cap.bind(25, 0)]] + _done("yi", "郎中打量你半晌，笑了：「原来是那位少侠。二十两，交个朋友。」气血上限 +25。")))
			oy.append(_o("不买"))
			return _n("游方郎中", "（背药箱的郎中拦住你）少侠气色不错，底子却虚。我这「固本丹」四十两一粒，吃了气血见长，不灵不要钱。", oy)
		"qy_shu":
			return _n("落难书生", "（一个书生抱着书箱跌跌撞撞跑来）救、救命！山贼要抢我进京赶考的盘缠！", [
				_o("拔剑相助", "", [["fight", {"ks": ["bandit", "bandit", "brute"], "at": true, "on_clear": "qy_shuW"}]]),
				_o("盘缠归我（邪）", "qy_res", [["align", -7], ["gain", 45]] + _done("shu", "书生抱着空书箱坐在地上，半天没哭出声来。")),
				_o("不管闲事")])
		"qy_shuW":
			Story.run([["align", 6], ["call", func():
				st["xp"] = int(st["xp"]) + 60
				Game.check_level()]] + _done("shu", ""))
			return _n("落难书生", "多谢恩公！小生身无长物，只有这卷祖上传下来的拳谱残页，恩公看看可用得上？（修为 +60）")
		"qy_gai":
			var og := []
			if silver >= 20:
				og.append(_o("给他二十两", "qy_res", [["pay", 20], ["align", 3], ["call", func():
					var arts: Array = (st["sk"] as Array).filter(func(a): return a != "dash")
					if arts.is_empty():
						st["atk"] = int(st["atk"]) + 1
						_res = "老乞丐掂了掂银子，拿树枝在地上画了三招。你看了半晌，出手果然顺了些。（攻击 +1）"
					else:
						Game.sk_xp(arts[0], 40)
						_res = "老乞丐掂了掂银子，拿树枝在地上画了三招：「你那手『%s』，劲使岔了。」你照着一试，果然通畅。（熟练度 +40）" % Game.skills[arts[0]]["n"]
					var keep := _res
					Story.run(_done("gai", keep))]]))
			og.append(_o("没有"))
			return _n("晒太阳的老乞丐", "（墙根下的老乞丐眯着眼晒太阳）小哥，赏二十两酒钱？老叫花年轻时也使过两手，不白拿你的。", og)
		"qy_zei":
			return _n("慌张的小贼", "（一个瘦小的身影撞进你怀里，把一个沉甸甸的包袱塞给你，转身想跑。远处传来捕快的喊声）", [
				_o("把包袱交给捕快", "qy_res", [["align", 5], ["gain", 20]] + _done("zei", "捕快接过包袱，冲你一抱拳：「是城东绸缎庄的失物。这点赏钱，少侠别推辞。」")),
				_o("收下包袱（邪）", "qy_res", [["align", -6], ["gain", 70]] + _done("zei", "你把包袱往怀里一揣，换了条路走。捕快的喊声渐渐远了。"))])
		"qy_bei":
			return _n("无名石碑", "（荒草里立着半截石碑，上面刻着几行早已模糊的吐纳口诀）", [
				_o("静心参悟", "qy_res", [["call", _heal_cap.bind(0, 20)]] + _done("bei", "你照着口诀吐纳了一炷香，丹田里像多开了一口井。（内力上限 +20）")),
				_o("拓下来卖钱", "qy_res", [["gain", 50]] + _done("bei", "你把碑文拓了下来。这样的东西，总有人肯出价。")),
				_o("走开")])
		"qy_kuang":
			return _n("比武狂人", "（一个赤膊大汉拦在路中间，双臂抱胸）看你像个练家子！我闯荡十年，只求一败。来，打赢我，这包银子归你！", [
				_o("奉陪", "", [["fight", {"ks": ["brute"], "at": true, "elite": true, "on_clear": "qy_kuangW", "hide": ["qy"]}]]),
				_o("没空")])
		"qy_kuangW":
			Story.run([["flag", "qy_kuang", 1], ["gain", 70], ["atk", 1]])
			return _n("比武狂人", "（他躺在地上哈哈大笑）痛快！十年了！银子拿去——你那一下怎么发的力，我也告诉你。（攻击 +1）")
		"qy_hai":
			return _n("迷路的孩子", "（一个孩子蹲在路边抹眼泪）我、我找不到回家的路了……", [
				_o("送他回家", "qy_res", [["align", 8], ["call", func(): st["pot"] = mini(5, int(st["pot"]) + 1)]] + _done("hai", "你牵着他走了二里地，找到了村口。孩子的娘千恩万谢，硬塞给你一瓶自家配的金创药。")),
				_o("给他指个方向", "qy_res", [["align", 2]] + _done("hai", "孩子抹了抹脸，朝你指的方向跑去了。"))])
		"qy_shang":
			var os := []
			if silver >= 50:
				os.append(_o("买淬火油（50两，攻击 +2）", "qy_res", [["pay", 50], ["atk", 2]] + _done("shang", "你把淬火油抹上兵器，刃口泛起一层暗蓝。（攻击 +2）")))
				os.append(_o("买护心镜（50两，防御 +2）", "qy_res", [["pay", 50], ["call", func(): st["bdef"] = int(st.get("bdef", 0)) + 2]] + _done("shang", "护心镜贴身戴好，冰凉一片，心里却踏实了。（防御 +2）")))
			os.append(_o("不买"))
			return _n("黑市商人", "（斗篷人掀开衣襟，里面挂满了瓶瓶罐罐）好东西，不问来路。淬火油，抹在兵器上；护心镜，贴身戴着。五十两一样，只卖一样。", os)
	return {}

# ---------------------------------------------------------------- 一日
static func day_t() -> float:
	return float(Game.stat_get("t"))

## 0 at dawn, 1 at sunset
static func phase() -> float:
	return clampf(day_t() / DAY, 0.0, 1.0)

static func dusk() -> bool:
	return Game.flag("dusk") != null and Game.flag("dusk") != 0

static func hour() -> String:
	if dusk():
		return "入夜"
	return HOURS[mini(HOURS.size() - 1, int(phase() * HOURS.size()))]

## called as play time passes: at sunset the last act opens
static func tick() -> void:
	if dusk() or day_t() < DAY or str(Game.state.get("ended", "")) != "":
		return
	Game.set_flag("dusk", 1)
	if not Game.flag("vboss"):
		Game.say("日落西山——断碑谷的封印在夜色里松动了。现在就可以进谷，了结断霜。")

## the sky of an area at this hour (areas that are dark already stay as they are)
static func tint(m: Dictionary) -> void:
	if m["night"] or m["dark"]:
		return
	var p := phase()
	var top: Color = m["top"]
	var hor: Color = m["horizon"]
	var sun: Color = m["sun"]
	if dusk():
		m["top"] = top.lerp(Color(0.03, 0.05, 0.14), 0.85)
		m["horizon"] = hor.lerp(Color(0.14, 0.16, 0.3), 0.8)
		m["sun"] = sun.lerp(Color(0.55, 0.66, 1.0), 0.85)
		m["sun_e"] = float(m["sun_e"]) * 0.42
		m["amb"] = float(m["amb"]) * 0.62
		m["fog"] = (m["fog"] as Color).lerp(Color(0.16, 0.2, 0.34), 0.7)
		m["night"] = true
	elif p < 0.25:
		var k := 1.0 - p / 0.25
		m["horizon"] = hor.lerp(Color(0.86, 0.88, 0.95), 0.4 * k)
		m["top"] = top.lerp(Color(0.36, 0.56, 0.86), 0.3 * k)
		m["sun"] = sun.lerp(Color(1.0, 0.96, 0.88), 0.5 * k)
	elif p > 0.6:
		var k2 := (p - 0.6) / 0.4
		m["horizon"] = hor.lerp(Color(1.0, 0.5, 0.24), 0.6 * k2)
		m["top"] = top.lerp(Color(0.26, 0.2, 0.46), 0.5 * k2)
		m["sun"] = sun.lerp(Color(1.0, 0.52, 0.28), 0.65 * k2)
		m["sun_e"] = float(m["sun_e"]) * (1.0 - 0.3 * k2)
		m["amb"] = float(m["amb"]) * (1.0 - 0.2 * k2)
		m["fog"] = (m["fog"] as Color).lerp(Color(0.95, 0.6, 0.4), 0.35 * k2)
		m["low"] = k2

# ---------------------------------------------------------------- 名录
static var meta := {}

static func load_meta() -> void:
	meta = {"ends": [], "origins": [], "titles": [], "best": 0, "runs": 0}
	if FileAccess.file_exists(META):
		var f := FileAccess.open(META, FileAccess.READ)
		if f:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				meta.merge(d, true)

static func rec() -> Dictionary:
	if meta.is_empty():
		load_meta()
	return meta

static func save_meta() -> void:
	var f := FileAccess.open(META, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(meta))

static func sects_known() -> int:
	var seen := {}
	for a in Game.state["known"]:
		if Game.sect_of.has(a):
			seen[Game.sect_of[a]] = 1
	return seen.size()

const PLACES := ["town", "bamboo", "dock", "mountain", "temple", "marsh", "firefly", "valley", "cave", "cliff", "huashan", "beggar", "tang", "kunlun"]
## key -> [title, how it is earned]
const TITLES := {
	"sunset": ["追日", "日落之前了结断霜"],
	"nodeath": ["不败", "一次也没有倒下就走到结局"],
	"kills": ["百人斩", "一路击败一百名敌人"],
	"saint": ["万家生佛", "以六十以上的侠义走到结局"],
	"fiend": ["混世魔王", "以六十以上的邪气走到结局"],
	"sects": ["兼收并蓄", "一路学过五个门派的武学"],
	"roam": ["四海为家", "一路走遍十四处地方"],
	"ao": ["奥义通神", "一路使出二十次奥义"],
	"exe": ["一击必杀", "一路处决三十名敌人"],
	"qy": ["有缘人", "四桩奇遇一桩不落"],
	"origins": ["五湖四海", "五种出身都走到过结局"],
	"ends": ["阅尽江湖", "见过全部九个结局"],
}

static func _earned(k: String) -> bool:
	var st := Game.state
	match k:
		"sunset": return not dusk()
		"nodeath": return Game.stat_get("deaths") == 0
		"kills": return Game.stat_get("kills") >= 100
		"saint": return int(st["al"]) >= 60
		"fiend": return int(st["al"]) <= -60
		"sects": return sects_known() >= 5
		"roam": return PLACES.all(func(a): return Game.flag("v_" + a))
		"ao": return Game.stat_get("ao") >= 20
		"exe": return Game.stat_get("exe") >= 30
		"qy": return st.has("qy") and qy_left() == 0
		"origins": return rec()["origins"].size() >= Story.ORIGIN.size()
		"ends": return rec()["ends"].size() >= Story.ENDS.size()
	return false

## an ending was reached: write it in the record; returns the titles earned for the first time
static func on_end(key: String) -> Array:
	if meta.is_empty():
		load_meta()
	var fresh := []
	var st := Game.state
	if st.get("counted", false):
		return fresh
	st["counted"] = true
	if not (key in meta["ends"]):
		meta["ends"].append(key)
	var og := str(st.get("origin", ""))
	if og != "" and not (og in meta["origins"]):
		meta["origins"].append(og)
	meta["runs"] = int(meta["runs"]) + 1
	var t := Game.stat_get("t")
	if int(meta["best"]) == 0 or t < int(meta["best"]):
		meta["best"] = t
	for k in TITLES:
		if _earned(k) and not (k in meta["titles"]):
			meta["titles"].append(k)
			fresh.append(k)
	save_meta()
	return fresh

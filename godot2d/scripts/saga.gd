extends Node
## What makes one journey differ from the next: 悟道 (one of three after each
## boss), 奇遇 (four chance meetings out of ten), the day that runs from dawn to
## sunset, and the record of titles, endings and origins kept across journeys.

const META := "user://qcjy_meta_v1.json"
## seconds of play from dawn to sunset; sunset only opens the last act, it never ends a journey
const DAY := 1560.0
const HOURS := ["辰时", "巳时", "午时", "未时", "申时", "酉时"]
## places that are dark whatever the hour
const DARK := ["marsh", "firefly", "cave", "cliff", "tang", "valley"]

var S: Dictionary:
	get: return G.S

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


func st(k: String):
	if not S.has("st"):
		S.st = {"t": 0.0, "kills": 0, "deaths": 0, "ao": 0, "exe": 0}
	return S.st.get(k, 0)

func count(k: String, n = 1) -> void:
	st(k)
	S.st[k] = S.st.get(k, 0) + n

func boon_n(k: String) -> int:
	return int(S.get("boons", {}).get(k, 0))

## a boss has fallen: one more choice is owed
func boss_down(kind: String) -> void:
	if kind == "jianpo":
		return
	S.boon_due = int(S.get("boon_due", 0)) + 1

func boon_due() -> bool:
	return int(S.get("boon_due", 0)) > 0

func take_boon(k: String) -> void:
	if not S.has("boons"):
		S.boons = {}
	S.boons[k] = int(S.boons.get(k, 0)) + 1
	S.boon_due = maxi(0, int(S.get("boon_due", 0)) - 1)
	S.boon_opts = []
	match k:
		"tiegu":
			S.bhp += 30
			G.recalc()
			S.hp = min(S.mhp, S.hp + 30)
		"juqi":
			S.bqi += 25
			G.recalc()
		"liren":
			S.atk += 3
		"huichun":
			S.pot = mini(5, int(S.pot) + 2)
			G.heal_full()
	A.sfx("lvl")
	G.toast("悟得「%s」：%s" % [BOONS[k][0], BOONS[k][1]], 3.2)
	if G.W:
		G.W.burst(G.W.P.x, 1.2, G.W.P.z, 36, 0xfff0a0, 7, {"life": 0.9, "gr": -2})
	G.save()

func d_boon() -> Dictionary:
	var opts: Array = S.get("boon_opts", [])
	if opts.size() != 3:
		var pool: Array = BOONS.keys()
		pool.shuffle()
		opts = pool.slice(0, 3)
		S.boon_opts = opts
	var oo := []
	for k in opts:
		var n := boon_n(k)
		oo.append({"t": "%s：%s%s" % [BOONS[k][0], BOONS[k][1], "" if n == 0 else "（已悟 %d 次）" % n], "f": take_boon.bind(k)})
	return {"n": "悟道", "t": "一场恶战下来，你心里忽然通透了几分。此刻最想把哪一样练进骨子里？（三选一，这一路都算数）", "o": oo}

# ---------------------------------------------------------------- 奇遇
## key -> [who, look, places it can turn up]
const QY := {
	"biao": ["受伤的镖师", {"robe": 0xa8262a, "trim": 0xf0e0c0, "hair": 0x1a1410, "wep": "spear"}, ["bamboo", "dock", "mountain"]],
	"du": ["摇骰子的汉子", {"robe": 0x5a4a32, "trim": 0x2a2218, "hair": 0x1a1410, "beard": 0x1a1410}, ["dock", "beggar", "bamboo"]],
	"yi": ["游方郎中", {"robe": 0x6a8a7a, "trim": 0xe8e0d0, "hair": 0x8a8a8a, "beard": 0xb0b0b0, "hat": "straw", "hatC": 0xa88a4a}, ["marsh", "firefly", "temple"]],
	"shu": ["落难书生", {"robe": 0xd8d4c8, "trim": 0x4a5a7a, "hair": 0x1a1410, "scale": 0.94}, ["bamboo", "mountain", "temple"]],
	"gai": ["晒太阳的老乞丐", {"robe": 0x6a5a44, "trim": 0x3a3026, "hair": 0xb0b0b0, "beard": 0xc8c8c8, "bun": false}, ["temple", "huashan", "beggar"]],
	"zei": ["慌张的小贼", {"robe": 0x3a3a44, "trim": 0x1a1a22, "hair": 0x1a1410, "bun": false, "scale": 0.84}, ["dock", "marsh", "tang"]],
	"bei": ["无名石碑", {"robe": 0x7a7a74, "trim": 0x5a5a56, "skin": 0x8a8a84, "hair": 0x7a7a74, "bun": false, "scale": 0.9}, ["mountain", "kunlun", "firefly"]],
	"kuang": ["比武狂人", {"robe": 0x8a3a2a, "trim": 0x2a1a14, "hair": 0x1a1410, "bare": true, "armSkin": true, "beard": 0x1a1410, "scale": 1.18}, ["bamboo", "huashan", "kunlun"]],
	"hai": ["迷路的孩子", {"robe": 0xd88a5a, "trim": 0xf0e0c0, "hair": 0x1a1410, "scale": 0.62}, ["marsh", "firefly", "beggar"]],
	"shang": ["黑市商人", {"robe": 0x2a2630, "trim": 0x8a6ad0, "hair": 0x1a1410, "hat": "straw", "hatC": 0x2a2630}, ["tang", "dock", "marsh"]],
}
var _res := ""

## four of the ten, each in a place of its own
func roll() -> void:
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
	S.qy = out

func here(area_id: String) -> String:
	if not S.has("qy"):
		roll()
	var k := str(S.qy.get(area_id, ""))
	return "" if k == "" or G.truthy(S.f.get("qy_" + k)) else k

## puts the meeting of this area, if it has one left, beside the way in (sx, sz is where the hero arrives)
func place(area_id: String, sx: float, sz: float) -> void:
	var k := here(area_id)
	if k == "" or G.W == null:
		return
	var back := Vector2(-sx, -sz)
	back = back.normalized() if back.length() > 3.0 else Vector2(0, -1)
	var side := Vector2(back.y, -back.x)
	var p := Vector2(sx, sz) + back * 4.5 + side * 2.6
	G.W.npc({"id": "qy", "n": QY[k][0], "x": p.x, "z": p.y, "look": QY[k][1], "dlg": "qy_" + k, "mark_on": true,
		"face": atan2(-back.x - side.x * 0.5, -back.y - side.y * 0.5)})

func _done(k: String, text: String) -> void:
	S.f["qy_" + k] = 1
	_res = text
	if G.W:
		G.W.remove_npc("qy")

func qy_left() -> int:
	var n := 0
	for a in S.get("qy", {}):
		if not G.truthy(S.f.get("qy_" + str(S.qy[a]))):
			n += 1
	return n

func _cap(add_hp: int, add_qi: int) -> void:
	S.bhp += add_hp
	S.bqi += add_qi
	G.recalc()
	S.hp = min(S.mhp, S.hp + add_hp)

func _pay(n: int) -> void:
	S.silver -= n
	A.sfx("coin")

func _fight(o: Dictionary) -> void:
	G.W.start_fight(o)

func node(k: String):
	var al := int(S.al)
	var silver := int(S.silver)
	match k:
		"boon":
			return d_boon()
		"qy_res":
			return {"n": "旁白", "t": _res}
		"qy_biao":
			var ob := []
			if int(S.pot) > 0:
				ob.append({"t": "给他一瓶金创药", "go": "qy_res", "f": func(): S.pot -= 1; G.align(6); G.gain(30); _done("biao", "他敷上药，长出一口气：「长缨镖局记你这份情。这点镖银你收下，莫嫌少。」")})
			ob.append({"t": "搜走他的镖银（邪）", "go": "qy_res", "f": func(): G.align(-8); G.gain(60); _done("biao", "他瞪着你，却没有力气拦。你把镖银揣进怀里，没有回头。")})
			ob.append({"t": "帮不上忙"})
			return {"n": "受伤的镖师", "t": "（一个镖师靠着树坐着，捂着肋下的伤口，镖旗倒在一旁）少侠……劫镖的刚走。我这伤不碍事，就是血止不住。身上可有金创药？", "o": ob}
		"qy_du":
			var od := []
			if silver >= 30:
				od.append({"t": "押三十两", "go": "qy_res", "f": func():
					if randf() < 0.5:
						G.gain(30)
						_done("du", "骰盅一开——四五六，大！汉子脸都绿了，数了三十两给你，收起摊子就走。")
					else:
						_pay(30)
						_done("du", "骰盅一开——一二三，小。汉子笑嘻嘻地把你的三十两扫进怀里：「承让承让，下回再来！」")})
			od.append({"t": "掀了他的摊子（邪）", "f": func(): _fight({"ks": ["bandit", "bandit"], "onClear": "qy_duW", "hide": ["qy"]})})
			od.append({"t": "不赌"})
			return {"n": "摇骰子的汉子", "t": "（路边蹲着个摇骰盅的汉子）来来来，押大押小，一赔一！三十两一把，童叟无欺。", "o": od}
		"qy_duW":
			S.f.qy_du = 1
			G.align(-5)
			G.gain(50)
			return {"n": "旁白", "t": "汉子和他的同伙抱头逃了，骰盅里滚出几锭碎银——骰子果然灌了铅。"}
		"qy_yi":
			var oy := []
			if silver >= 40:
				oy.append({"t": "买一粒（40两）", "go": "qy_res", "f": func(): _pay(40); _cap(25, 0); _done("yi", "丹药入腹，一股暖意散到四肢。气血上限 +25。")})
			if al >= 20 and silver >= 20:
				oy.append({"t": "「行侠的人，也收四十两？」", "go": "qy_res", "f": func(): _pay(20); _cap(25, 0); _done("yi", "郎中打量你半晌，笑了：「原来是那位少侠。二十两，交个朋友。」气血上限 +25。")})
			oy.append({"t": "不买"})
			return {"n": "游方郎中", "t": "（背药箱的郎中拦住你）少侠气色不错，底子却虚。我这「固本丹」四十两一粒，吃了气血见长，不灵不要钱。", "o": oy}
		"qy_shu":
			return {"n": "落难书生", "t": "（一个书生抱着书箱跌跌撞撞跑来）救、救命！山贼要抢我进京赶考的盘缠！", "o": [
				{"t": "拔剑相助", "f": func(): _fight({"ks": ["bandit", "bandit", "brute"], "onClear": "qy_shuW"})},
				{"t": "盘缠归我（邪）", "go": "qy_res", "f": func(): G.align(-7); G.gain(45); _done("shu", "书生抱着空书箱坐在地上，半天没哭出声来。")},
				{"t": "不管闲事"}]}
		"qy_shuW":
			G.align(6)
			S.xp += 60
			if G.W:
				G.W.check_level()
			_done("shu", "")
			return {"n": "落难书生", "t": "多谢恩公！小生身无长物，只有这卷祖上传下来的拳谱残页，恩公看看可用得上？（修为 +60）"}
		"qy_gai":
			var og := []
			if silver >= 20:
				og.append({"t": "给他二十两", "go": "qy_res", "f": func():
					_pay(20)
					G.align(3)
					var arts: Array = (S.sk as Array).filter(func(a): return a != "dash")
					if arts.is_empty():
						S.atk += 1
						_done("gai", "老乞丐掂了掂银子，拿树枝在地上画了三招。你看了半晌，出手果然顺了些。（攻击 +1）")
					else:
						G.sk_xp(arts[0], 40)
						_done("gai", "老乞丐掂了掂银子，拿树枝在地上画了三招：「你那手『%s』，劲使岔了。」你照着一试，果然通畅。（熟练度 +40）" % G.sk_name(arts[0]))})
			og.append({"t": "没有"})
			return {"n": "晒太阳的老乞丐", "t": "（墙根下的老乞丐眯着眼晒太阳）小哥，赏二十两酒钱？老叫花年轻时也使过两手，不白拿你的。", "o": og}
		"qy_zei":
			return {"n": "慌张的小贼", "t": "（一个瘦小的身影撞进你怀里，把一个沉甸甸的包袱塞给你，转身想跑。远处传来捕快的喊声）", "o": [
				{"t": "把包袱交给捕快", "go": "qy_res", "f": func(): G.align(5); G.gain(20); _done("zei", "捕快接过包袱，冲你一抱拳：「是城东绸缎庄的失物。这点赏钱，少侠别推辞。」")},
				{"t": "收下包袱（邪）", "go": "qy_res", "f": func(): G.align(-6); G.gain(70); _done("zei", "你把包袱往怀里一揣，换了条路走。捕快的喊声渐渐远了。")}]}
		"qy_bei":
			return {"n": "无名石碑", "t": "（荒草里立着半截石碑，上面刻着几行早已模糊的吐纳口诀）", "o": [
				{"t": "静心参悟", "go": "qy_res", "f": func(): _cap(0, 20); _done("bei", "你照着口诀吐纳了一炷香，丹田里像多开了一口井。（内力上限 +20）")},
				{"t": "拓下来卖钱", "go": "qy_res", "f": func(): G.gain(50); _done("bei", "你把碑文拓了下来。这样的东西，总有人肯出价。")},
				{"t": "走开"}]}
		"qy_kuang":
			return {"n": "比武狂人", "t": "（一个赤膊大汉拦在路中间，双臂抱胸）看你像个练家子！我闯荡十年，只求一败。来，打赢我，这包银子归你！", "o": [
				{"t": "奉陪", "f": func(): _fight({"ks": ["brute"], "elite": true, "onClear": "qy_kuangW", "hide": ["qy"]})},
				{"t": "没空"}]}
		"qy_kuangW":
			S.f.qy_kuang = 1
			G.gain(70)
			S.atk += 1
			return {"n": "比武狂人", "t": "（他躺在地上哈哈大笑）痛快！十年了！银子拿去——你那一下怎么发的力，我也告诉你。（攻击 +1）"}
		"qy_hai":
			return {"n": "迷路的孩子", "t": "（一个孩子蹲在路边抹眼泪）我、我找不到回家的路了……", "o": [
				{"t": "送他回家", "go": "qy_res", "f": func(): G.align(8); S.pot = mini(5, int(S.pot) + 1); _done("hai", "你牵着他走了二里地，找到了村口。孩子的娘千恩万谢，硬塞给你一瓶自家配的金创药。")},
				{"t": "给他指个方向", "go": "qy_res", "f": func(): G.align(2); _done("hai", "孩子抹了抹脸，朝你指的方向跑去了。")}]}
		"qy_shang":
			var os := []
			if silver >= 50:
				os.append({"t": "买淬火油（50两，攻击 +2）", "go": "qy_res", "f": func(): _pay(50); S.atk += 2; _done("shang", "你把淬火油抹上兵器，刃口泛起一层暗蓝。（攻击 +2）")})
				os.append({"t": "买护心镜（50两，防御 +2）", "go": "qy_res", "f": func(): _pay(50); S.bdef = int(S.get("bdef", 0)) + 2; _done("shang", "护心镜贴身戴好，冰凉一片，心里却踏实了。（防御 +2）")})
			os.append({"t": "不买"})
			return {"n": "黑市商人", "t": "（斗篷人掀开衣襟，里面挂满了瓶瓶罐罐）好东西，不问来路。淬火油，抹在兵器上；护心镜，贴身戴着。五十两一样，只卖一样。", "o": os}
	return null

# ---------------------------------------------------------------- 一日
func day_t() -> float:
	return float(st("t"))

## 0 at dawn, 1 at sunset
func phase() -> float:
	return clampf(day_t() / DAY, 0.0, 1.0)

func dusk() -> bool:
	return G.truthy(S.f.get("dusk"))

func hour() -> String:
	if dusk():
		return "入夜"
	return HOURS[mini(HOURS.size() - 1, int(phase() * HOURS.size()))]

func time_txt(sec: int) -> String:
	return "%d 分 %d 秒" % [sec / 60, sec % 60]

## called as play time passes: at sunset the last act opens; true on the frame the sun goes down
func tick(dt: float) -> bool:
	if S.get("ended") != null:
		return false
	count("t", dt)
	if dusk() or day_t() < DAY:
		return false
	S.f.dusk = 1
	if not G.truthy(S.f.get("vboss")):
		G.toast("日落西山——断碑谷的封印在夜色里松动了。现在就可以进谷，了结断霜。", 5.0)
	return true

## the light of a place at this hour (places that are dark already stay as they are)
func tint(c: Color, area_id: String) -> Color:
	if area_id in DARK:
		return c
	if dusk():
		return Color(c.r * 0.36, c.g * 0.45, c.b * 0.8)
	var p := phase()
	if p < 0.25:
		var k := 1.0 - p / 0.25
		return c.lerp(Color(c.r * 0.97, c.g * 1.0, c.b * 1.06), k)
	if p > 0.6:
		var k2 := (p - 0.6) / 0.4
		return c.lerp(Color(c.r * 1.06, c.g * 0.8, c.b * 0.66), 0.75 * k2)
	return c

# ---------------------------------------------------------------- 名录
var meta := {}

func load_meta() -> void:
	meta = {"ends": [], "origins": [], "titles": [], "best": 0, "runs": 0}
	if FileAccess.file_exists(META):
		var d = JSON.parse_string(FileAccess.get_file_as_string(META))
		if d is Dictionary:
			meta.merge(d, true)

func rec() -> Dictionary:
	if meta.is_empty():
		load_meta()
	return meta

func save_meta() -> void:
	var f := FileAccess.open(META, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(meta))
		f.close()

func sects_known() -> int:
	var seen := {}
	for a in S.known:
		if D.SECT.has(a):
			seen[D.SECT[a]] = 1
	return seen.size()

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
	"exe": ["一击必杀", "一路处决八名强敌"],
	"qy": ["有缘人", "四桩奇遇一桩不落"],
	"origins": ["五湖四海", "五种出身都走到过结局"],
	"ends": ["阅尽江湖", "见过全部九个结局"],
}

func _earned(k: String) -> bool:
	match k:
		"sunset": return not dusk()
		"nodeath": return int(st("deaths")) == 0
		"kills": return int(st("kills")) >= 100
		"saint": return int(S.al) >= 60
		"fiend": return int(S.al) <= -60
		"sects": return sects_known() >= 5
		"roam": return D.AREA_ORDER.all(func(a): return G.truthy(S.f.get("v_" + a)))
		"ao": return int(st("ao")) >= 20
		"exe": return int(st("exe")) >= 8
		"qy": return S.has("qy") and qy_left() == 0
		"origins": return rec().origins.size() >= 5
		"ends": return rec().ends.size() >= D.ENDS.size()
	return false

## an ending was reached: write it in the record; returns the titles earned for the first time
func on_end(key: String) -> Array:
	rec()
	var fresh := []
	if S.get("counted", false):
		return fresh
	S.counted = true
	if not (key in meta.ends):
		meta.ends.append(key)
	var og := str(S.get("origin", ""))
	if og != "" and not (og in meta.origins):
		meta.origins.append(og)
	meta.runs = int(meta.runs) + 1
	var t := int(day_t())
	if int(meta.best) == 0 or t < int(meta.best):
		meta.best = t
	for k in TITLES:
		if _earned(k) and not (k in meta.titles):
			meta.titles.append(k)
			fresh.append(k)
	save_meta()
	return fresh

## the record as rich text: endings, origins and titles, unseen ones grey
func record_bb(with_hints := true) -> String:
	var m := rec()
	var grey := "[color=#f6efe260]%s[/color]"
	var L := []
	var ends := []
	for k in D.ENDS:
		ends.append(str(D.ENDS[k][0]) if k in m.ends else grey % "？？？？")
	L.append("[color=#e6c07a]结局 %d/%d[/color]　%s" % [m.ends.size(), D.ENDS.size(), " · ".join(ends)])
	var ogs := []
	for k in Dlg.ORIGIN:
		var nm := str(Dlg.ORIGIN[k][0])
		ogs.append(nm if k in m.origins else grey % nm)
	L.append("[color=#e6c07a]出身 %d/%d[/color]　%s" % [m.origins.size(), Dlg.ORIGIN.size(), " · ".join(ogs)])
	var ts := []
	var hints := []
	for k in TITLES:
		var got: bool = k in m.titles
		ts.append(str(TITLES[k][0]) if got else grey % str(TITLES[k][0]))
		if with_hints and not got and hints.size() < 4:
			hints.append("%s：%s" % [TITLES[k][0], TITLES[k][1]])
	L.append("[color=#e6c07a]称号 %d/%d[/color]　%s" % [m.titles.size(), TITLES.size(), " · ".join(ts)])
	if hints.size():
		L.append("[font_size=12]" + grey % "　".join(hints) + "[/font_size]")
	if int(m.get("cave", 0)) > 0:
		L.append("[font_size=12]试剑洞最深破到第 %d 层[/font_size]" % int(m.cave))
	if int(m.get("ng", 0)) > 0:
		L.append("[font_size=12]再入江湖 %d 次[/font_size]" % int(m.ng))
	if int(m.runs) > 0:
		L.append("[font_size=12]走到结局 %d 次 · 最快 %s[/font_size]" % [int(m.runs), time_txt(int(m.best))])
	return "\n".join(L)

class_name Story
## Every conversation, quest line and ending, ported from the browser game.
## node(key) returns {"n": speaker, "t": text, "o": [options]}; an option is
## {"t": label, "go": next key, "a": [actions]}. Actions are small arrays run
## by run(): ["flag", k, v], ["align", n], ["learn", art], ["fight", {...}] ...

const LESSON := {
	"liuyun": "你的太极拳已有几分火候。武当剑法讲究圆转不断——这一路「流云剑阵」，双手画圆，剑气自会随你流转。",
	"chunyang": "剑意到了这一步，可以学本门的「纯阳剑罡」了。剑指凝气，一往无前，记住：气要正，剑才直。",
	"fuhu": "施主的根基比初来时扎实多了。少林拳以刚猛著称，这一路「伏虎连环拳」，三拳一推，拳拳到肉。",
	"fanyin": "「般若梵音」不是用来吓人的，是让人停下来想一想。施主修为已深，老衲传你。",
	"qingying": "飞针练得不错。峨眉剑法贵在轻灵，这一招「青萍掠影」，身随剑走，一闪即至。",
	"hanyue": "你的心比从前静了。本门「寒月凝霜」需要心如止水才能施展，今日传你。",
	"xiegou": "教主很满意你的表现。这条「蝎尾钩」赏你——想跑的人，一钩就扯回来。",
	"juanchao": "刀法长进了！刀堂的「卷潮回旋斩」，抡起刀来像江上的大潮，一圈接一圈。拿去练！",
	"qianxing": "你使枪越来越有样子了。杨家枪的快枪「千星乱刺」，枪花抖起来，对面连眼都睁不开。",
	"luoyan": "你的剑稳了。华山绝顶风大，站得住的人才学得了这一式「落雁三叠」——三剑连劈，一剑比一剑沉。",
	"pofeng": "嘿，修为见长啊！老叫花再教你一手「泼风乱棍」，打起来别讲章法，越乱越好，最后一棍往地上砸。",
	"jili": "手上的功夫配得上唐门的机关了。这一匣「铁蒺藜」拿去——撒在哪里，哪里就是你的地盘。",
	"chuanyun": "弓开如满月，心静如止水。这一式「穿云箭」拿去——蓄得越满，去得越远。",
	"binghe": "你的内力够冷了。「冰河倒悬」，一掌按下去，让整条路都替你出手。",
}
## 出身: where the hero trained before coming down the mountain. [name, art, 侠义, silver, salves, line]
const ORIGIN := {
	"武当": ["武当俗家弟子", "palm", 8, 0, 0, "你在武当山下的道观里长大，跟着道长们学过一路太极拳。师父常说，你出手总带着三分道门的圆柔。"],
	"少林": ["少林俗家弟子", "bell", 8, 0, 0, "你小时候在少林寺挑过三年水，偷学了一门金钟罩。师父笑你一身蛮力，却也由着你练。"],
	"峨眉": ["峨眉记名弟子", "fly", 5, 0, 0, "你幼年被峨眉派的女侠救过一命，她教了你一手梅花飞针，从此你袖里总藏着几枚针。"],
	"恒山": ["恒山俗家弟子", "chun", 8, 0, 0, "你自幼在恒山白云庵长大。师太们教你念经，也教你一手回春手。下山那天，师太只嘱咐一句：出手之前，先想着救人。"],
	"星宿": ["星宿派逃徒", "dupalm", -8, 0, 0, "你在西域星宿海边长大，个子小，心眼多。那里只教你一件事：寒星毒掌，要先打最强的那个。"],
	"血蝎教": ["血蝎教弃徒", "claw", -12, 0, 0, "你是在黑水泽的毒雾里长大的。逃出血蝎教那年，你只带走了一门噬血爪——和一身洗不掉的名声。"],
	"神箭山庄": ["神箭山庄猎户", "lianzhu", 4, 0, 0, "你是神箭山庄脚下的猎户之子，七岁开弓，十岁能射落飞雁。庄主看过你一箭，只说了一句：这孩子的眼睛，比手还稳。", "w17"],
	"无门无派": ["江湖散人", "", 0, 60, 1, "你没进过任何山门。跟着师父走南闯北，学得杂，也攒下了些盘缠和一瓶上好的金创药。"],
}
const ENDS := {
	"hero": ["青川大侠", "你以师父留下的半块玉佩重铸封印，断霜沉入碑底。此后江湖传言，青川镇出了一位不留名的大侠——有人说他戴着斗笠，有人说他总给小乞丐买包子。"],
	"turn": ["回头是岸", "你封印了断霜。一路走过的弯路无人知晓，但从今天起，你想做个好人。"],
	"cult": ["血蝎魔尊", "断霜在你手中低吟。血蝎教主跪迎新主，黑水泽的毒雾，从此笼罩了半个江湖。"],
	"bandit": ["绿林霸主", "你提着断霜回到竹海，赵铁背带着弟兄们齐声高呼。从此商旅经过青川，都要先报你的名号。"],
	"demon": ["一代魔头", "断霜认你为主。从此江湖人提起你的名字，都要压低声音。"],
	"lost": ["刀下亡魂", "断霜的寒气顺着手臂爬上心头，你的意识渐渐模糊……这把刀，从不认心存犹豫的人。"],
	"reunion": ["师门重圆", "合璧的玉佩落进碑心，断霜的寒气一点点散尽。一个月后，青川镇外的草庐里又飘起了炊烟——沈断云带着阿蘅回来了，师兄弟二人在师父坟前，各敬了一碗酒。"],
	"faceless": ["无面之主", "你握住断霜，沈断云在你身后戴上了鬼面。无面堂的旧堂主已死在鬼哭崖，从此江湖上多了一个没有脸的名字——没人知道，那是两个人。"],
	"wander": ["江湖浪子", "你看了断霜最后一眼，转身走出山谷。刀留在碑里，你的故事，还在路上。"],
}
const SHOPS := {
	"shopHu": ["铁匠阿虎", ["w1", "w20", "w12", "w25", "w5", "w21", "w6", "w22", "w8", "w23", "w10", "w24", "w15", "w26", "w18", "w27", "b2", "b10", "b11", "h8", "a2", "a13"], "寒铁剑、玄铁软甲、护心镜，都是我亲手打的。买了当场给你换上！"],
	"shopXiu": ["绣娘阿秀", ["b1", "b12", "b13", "b14", "h2", "h9", "h3", "h11", "h10", "a11", "a12", "a14"], "新到的料子，穿上精神！看中哪件，阿秀替你换上。"],
	"sun": ["孙掌柜", ["w6", "w22", "w8", "w23", "b5", "h5", "a13"], "刀枪剑戟，镖局刀堂用剩的好货都在我这儿，公道价！"],
	"jing": ["知客僧净心", ["w10", "w24", "b6", "a4", "a11"], "阿弥陀佛，这些是寺里的旧物，结个善缘。"],
	"aluo": ["阿萝", ["w12", "w25", "b7", "h11", "a6"], "峨眉山上的东西，轻巧好用，看看吧。"],
}
## The two shops of 青川镇 have more goods than one list can hold: these are their shelves,
## each its own page ("shopHu:0" is the first). 2D: Dlg.SHELVES, the same.
const SHELVES := {
	"shopHu": [
		["剑 · 双剑", ["w1", "w20", "w12", "w25"]],
		["刀 · 大刀", ["w5", "w21", "w6", "w22"]],
		["枪 · 棍", ["w8", "w23", "w10", "w24"]],
		["爪 · 弓", ["w15", "w26", "w18", "w27"]],
		["铠甲", ["b2", "b10", "b11"]],
		["头盔 · 护具", ["h8", "a2", "a13"]],
	],
	"shopXiu": [
		["衣裳", ["b1", "b12", "b13", "b14"]],
		["头饰", ["h2", "h9", "h3", "h11", "h10"]],
		["佩饰", ["a11", "a12", "a14"]],
	],
}
## Townsfolk who only pass the time of day.
const CHAT := {
	"tea": ["茶摊伙计", "新到的明前茶，少侠来一碗？听说东边竹海最近不太平。"],
	"teller": ["说书先生", "话说三年前那个雪夜，断碑谷外剑气冲天……且听下回分解。"],
	"listener": ["镇民", "说书先生讲的那位师父，听说就葬在镇外的草庐边。"],
	"pedlar": ["行脚商", "南来北往，青川镇是个歇脚的好地方。出了镇口，四条路通四方。"],
	"coach": ["武馆教头", "镇中空地上那根木桩，随你练手。出剑要快，收剑要稳；敌人抬手的一瞬翻滚，便是「身法」。"],
}
## 雷捕头's bounty board: [enemy kind, how many, silver, why].
const BOUNTY := [
	["scorpion", 8, 50, "黑水泽的毒蝎伤了好几个采药人"],
	["shade", 8, 80, "断碑谷和试剑洞里的剑影夜里游荡到了镇外"],
	["assassin", 10, 120, "无面堂的刺客在各处杀人灭口"],
]
## When the three are done the yamen posts another, and another: there is always trouble
## somewhere. These are foes that can always be found again. [enemy kind, why]
const BOUNTY_MORE := [
	["scorpion", "黑水泽的毒蝎爬进了药田"],
	["shade", "夜里又有剑影游荡到镇外"],
	["cultist", "血蝎教的教徒在各处设坛"],
	["assassin", "无面堂的刺客又露了面"],
	["bronze", "不知谁放出了少林的铜人，在山道上伤人"],
]

## The `i`th bounty on the board, in the form of BOUNTY.
static func bounty(i: int) -> Array:
	if i < BOUNTY.size():
		return BOUNTY[i]
	var j := i - BOUNTY.size()
	var row: Array = BOUNTY_MORE[(j * 2 + 4) % BOUNTY_MORE.size()]
	return [row[0], 6 + (j % 3) * 2, mini(60 + 10 * j, 120), row[1]]

static var shop_of := {}
static var shop_at := {}         # gear -> the page it was last seen on

static func F() -> Dictionary:
	return Game.state["f"]

static func S() -> Dictionary:
	return Game.state

static func _o(t: String, go := "", a := []) -> Dictionary:
	return {"t": t, "go": go, "a": a}

static func _n(n: String, t: String, o := []) -> Dictionary:
	if Looks.hero_female():
		t = t.replace("好小子", "好丫头").replace("小子，", "丫头，")
	return {"n": n, "t": t, "o": o}

## Runs the actions of a chosen option.
static func run(acts: Array) -> void:
	var st := S()
	for a in acts:
		match a[0]:
			"flag": F()[a[1]] = a[2]
			"align": Game.align(a[1])
			"gain": Game.gain(a[1])
			"pay":
				st["silver"] = int(st["silver"]) - int(a[1])
				Sfx.play("coin")
			"clue": Game.clue(a[1])
			"evid": Game.evid(a[1])
			"item": Game.give_item(a[1])
			"learn": Game.learn(a[1])
			"toast": Game.say(a[1])
			"heal": Game.heal_full()
			"atk": st["atk"] = int(st["atk"]) + int(a[1])
			"fight": Game.world.start_fight(a[1])
			"kill": Game.world.kill_quiet(a[1])
			"call": a[1].call()
			"end": ending(a[1])
			"origin":
				# Trying an origin on: the hero takes that sect's body and clothes at once.
				st["origin"] = a[1]
				Game.look_changed.emit()
			"origin_take":
				var og: Array = ORIGIN[str(st.get("origin", "无门无派"))]
				if og[1] != "":
					Game.learn(og[1])
				if int(og[2]) != 0:
					Game.align(int(og[2]))
				st["silver"] = int(st["silver"]) + int(og[3])
				st["pot"] = mini(5, int(st["pot"]) + int(og[4]))
				if og.size() > 6:
					Game.give_item(str(og[6]), true)     # some come down the mountain with their own weapon
	Game.state_changed.emit()

static func _shop(key: String) -> Dictionary:
	var at := key.split(":")
	var d: Array = SHOPS[at[0]]
	var ids: Array = d[1]
	var os := []
	if SHELVES.has(at[0]):
		if at.size() < 2:
			for i in SHELVES[at[0]].size():
				var left: int = SHELVES[at[0]][i][1].filter(func(id): return not (id in S()["inv"])).size()
				if left > 0:
					os.append(_o("%s（%d 件）" % [SHELVES[at[0]][i][0], left], "%s:%d" % [at[0], i]))
			if os.is_empty():
				return _n(d[0], "我这儿的好东西你都买齐了，下回再来看看！")
			os.append(_o("不买了"))
			return _n(d[0], "%s（你有 %d 两）" % [d[2], int(S()["silver"])], os)
		ids = SHELVES[at[0]][int(at[1])][1]
	for id in ids:
		shop_of[id] = d[0]
		shop_at[id] = key
		if not (id in S()["inv"]):
			var it: Dictionary = Game.gear[id]
			os.append(_o("%s（%s）%d两" % [it["n"], Game.stat_txt(it), int(it["price"])], "buy_" + id))
	if at.size() > 1:
		if os.is_empty():
			return _shop(at[0])
		os.append(_o("看看别的", at[0]))
		os.append(_o("不买了"))
		return _n(d[0], "%s（你有 %d 两）" % ["慢慢挑，喜欢哪件就说。", int(S()["silver"])], os)
	if os.is_empty():
		return _n(d[0], "我这儿的好东西你都买齐了，下回再来看看！")
	os.append(_o("不买了"))
	return _n(d[0], "%s（你有 %d 两）" % [d[2], int(S()["silver"])], os)

static func _buy(id: String) -> Dictionary:
	var it: Dictionary = Game.gear[id]
	var who: String = shop_of.get(id, "掌柜")
	var st := S()
	var back := [_o("再看看", str(shop_at[id])), _o("告辞")] if shop_at.has(id) else []
	if id in st["inv"]:
		return _n(who, "这件你已经有了。")
	if int(st["silver"]) < int(it["price"]):
		return _n(who, "银子不够，还差 %d 两。" % (int(it["price"]) - int(st["silver"])), back)
	st["silver"] = int(st["silver"]) - int(it["price"])
	Sfx.play("coin")
	st["inv"].append(id)
	Game.equip(id)
	return _n(who, "「%s」是你的了，已经替你换上。（%s）在「志 → 装备」里可以随时更换。" % [it["n"], Game.stat_txt(it)], back)

static func _lesson(sec: String, back: String) -> Dictionary:
	if not Game.sect_ready(sec):
		return {}
	var n := Game.sect_next(sec)
	return _n(str(Game.sects["masters"][sec]), LESSON[n["k"]], [_o("拜谢师父", back, [["learn", n["k"]], ["align", -3 if sec == "血蝎教" else 2]])])

static func _kills(kind: String) -> int:
	return int(S().get("kc", {}).get(kind, 0))

## 雷捕头's standing bounties, one at a time.
static func _bounty() -> Dictionary:
	var f := F()
	var i := int(f.get("bty_i", 0))
	var b: Array = bounty(i)
	var nm: String = Game.enemies[b[0]]["n"]
	if not f.get("bty_on"):
		return _n("雷捕头", "镇上太平多了，可外头还不安生：%s。官府悬赏——除掉%d个「%s」，赏银%d两。" % [b[3], b[1], nm, b[2]], [
			_o("揭榜", "", [["flag", "bty_on", 1], ["flag", "bty_base", _kills(b[0])], ["toast", "悬赏：除掉%d个「%s」" % [b[1], nm]]]),
			_o("改日再说")])
	var have := _kills(b[0]) - int(f.get("bty_base", 0))
	if have >= int(b[1]):
		return _n("雷捕头", "干得漂亮！%d个，一个不少。这是赏银。" % int(b[1]), [_o("领赏", "lei", [["flag", "bty_on", 0], ["flag", "bty_i", i + 1], ["gain", b[2]], ["align", 3]])])
	return _n("雷捕头", "「%s」还差 %d 个。小心行事。" % [nm, int(b[1]) - have])

static func node(k: String) -> Dictionary:
	var f := F()
	var st := S()
	var al := int(st["al"])
	var lv := int(st["lv"])
	var silver := int(st["silver"])
	if k.begins_with("buy_"):
		return _buy(k.substr(4))
	if k == "boon" or k.begins_with("qy_"):
		return Saga.node(k)
	if SHOPS.has(k.get_slice(":", 0)):
		return _shop(k)
	if CHAT.has(k):
		return _n(CHAT[k][0], CHAT[k][1])
	match k:
		"intro":
			return _n("旁白", "三年前的雪夜，师父浑身是血地回到草庐。他把半块青玉佩放进你掌心，只留下一句话：「断碑谷里的东西，绝不能落入恶人之手。」", [_o("（握紧玉佩）", "intro1")])
		"intro1":
			return _n("旁白", "那一夜，大师兄沈断云也不见了。有人说他杀了师父，有人说他被戴鬼面的人掳走。三年来，你一直不知道该恨他，还是该找他。", [_o("（总要问个明白）", "origin")])
		"origin":
			var oo := []
			for ok in ORIGIN:
				oo.append(_o("%s%s" % [ORIGIN[ok][0], "" if ORIGIN[ok][1] == "" else "（会「%s」）" % Game.skills[ORIGIN[ok][1]]["n"]], "origin2", [["origin", ok]]))
			return _n("旁白", "拜入师父门下之前，你是什么出身？（出身决定你起步会的武学，也决定各门各派怎么看你。）", oo)
		"origin2":
			return _n("旁白", str(ORIGIN[str(st.get("origin", "无门无派"))][5]), [_o("（往事如烟）", "intro2", [["origin_take"]]), _o("（换一个出身）", "origin")])
		"intro2":
			return _n("旁白", "如今你背剑下山，来到江湖人往来的青川镇。镇上的人，或许知道断碑谷的事。", [_o("（踏入青川镇）", "", [["flag", "intro", 1], ["toast", "靠近头顶有「！」的人物即可交谈"]])])
		"lei":
			if f.get("bandit") == "fought" and not f.get("reward"):
				return _n("雷捕头", "赵铁背的事已经传遍全镇了！这是官府的赏银，青川镇欠你一个人情。", [_o("举手之劳", "", [["flag", "reward", 1], ["gain", 50], ["align", 5]])])
			if f.get("bandit") == "joined":
				return _n("雷捕头", "有人看见你跟山贼称兄道弟……哼，别让我抓住把柄。")
			if f.get("reward"):
				return _bounty()
			if f.get("q_bandit"):
				return _n("雷捕头", "竹海就在镇子东边。山贼人多，别逞强，打不过就回茶馆歇歇。")
			return _n("雷捕头", "少侠面生。东边竹海有伙山贼，头目叫赵铁背，劫了好几趟商队。你若能摆平他，官府赏银五十两。", [_o("包在我身上", "", [["flag", "q_bandit", 1], ["toast", "新的江湖事：竹海山贼"]]), _o("与我无关")])
		"qian":
			var os := [_o("住店歇息（气血内力全满）", "", [["heal"], ["toast", "一觉醒来，神清气爽"]]), _o("打听消息", "rumor"), _o("问问远一点的地方", "rumor2")]
			if f.get("q_wine") and not f.get("wine") and not Game.has("arc"):
				os.append(_o("买一坛竹叶青（20两）", "wine"))
			if int(st["pot"]) < 5:
				os.append(_o("买金创药（15两，身上 %d/5）" % int(st["pot"]), "salve"))
			os.append(_o("告辞"))
			return _n("钱掌柜", "客官里面请！喝茶、住店，还是打听点江湖消息？", os)
		"salve":
			if int(st["pot"]) >= 5:
				return _n("钱掌柜", "客官身上的药够多啦，再多也揣不下。")
			if silver >= 15:
				st["silver"] = silver - 15
				st["pot"] = int(st["pot"]) + 1
				Sfx.play("coin")
				var os2 := []
				if int(st["pot"]) < 5:
					os2.append(_o("再来一份", "salve"))
				os2.append(_o("够了"))
				return _n("钱掌柜", "上好的金创药，打架时用一剂，立时回一大口气血。（身上 %d/5）" % int(st["pot"]), os2)
			return _n("钱掌柜", "哎哟，银子不够啊客官。")
		"wine":
			if silver >= 20:
				st["silver"] = silver - 20
				f["wine"] = 1
				Sfx.play("coin")
				return _n("钱掌柜", "好嘞！竹叶青可是咱青川一绝，竹翁那老酒鬼最好这一口。")
			return _n("钱掌柜", "哎哟，银子不够啊客官。竹海的山贼身上倒是常有些碎银……")
		"rumor":
			var t := ""
			if f.get("hall") == "done":
				t = "鬼哭崖的事，一夜之间传遍了江湖。客官，断碑谷那把刀……您打算怎么办？"
			elif f.get("shen"):
				t = "鬼哭崖？那地方在黑水泽南边，雾瘴后面。去过的人没有回来的——听说上崖的人，都要留下一张脸。"
			elif f.get("stele"):
				t = "要双玉合璧？那另外半块在谁手里……客官不妨查查那些戴鬼面的人：临江渡、少林寺、峨眉后山，最近都有他们的影子。"
			elif Game.clue_n() >= 2:
				t = "看你这神色，是要去南边断碑谷了？那地方阴风阵阵，据说守碑的不是活人。多保重。"
			elif not f.get("q_wine") and not Game.has("arc"):
				t = "竹海深处住着个竹翁，武功深不可测，就是嗜酒如命。另外——百年前有位铸剑师在南边断碑谷封了一把凶刀「断霜」，谷口有剑气封着。"
			else:
				t = "断碑谷的封印，据说要两件东西才破得开。山贼头子、武当派、血蝎教……怕是各自握着一样。东边竹海、北边武当山、西边黑水泽，你自己掂量。"
			return _n("钱掌柜", t)
		"rumor2":
			return _n("钱掌柜", "竹海再往东是临江渡，长缨镖局和怒涛刀堂在那儿隔街对峙，一个使枪一个使刀。武当山东边翻过去就是少林寺，方丈了尘最讲规矩。黑水泽往西是峨眉后山，峨眉派的女侠夜里提灯巡山。最近这几处，都有人看见戴鬼面的黑衣人——江湖上叫他们「无面堂」。")
		"hu":
			var sw := int(st["sw"])
			var shop := _o("看看兵器铠甲", "shopHu")
			var fire := _o("淬炼手上的兵器（精铁 %d）" % Gear.iron(), "temper")
			if int(f.get("ore", 0)) == 1:
				return _n("铁匠阿虎", "这、这是寒潭玄铁！我打了半辈子铁，头一回见到真东西。少侠信得过我，我把它融进你的兵刃里——分文不取！", [_o("有劳阿虎", "", [["flag", "ore", 2], ["atk", 8], ["toast", "寒潭玄铁入刃：攻击 +8"]]), fire, shop, _o("下次再说")])
			if sw >= 3:
				return _n("铁匠阿虎", "这把剑我已经磨到头了，再磨就要断了。要不看看我新打的家伙？", [fire, shop, _o("告辞")])
			return _n("铁匠阿虎", "叮叮当当——要打磨兵器？你这把剑还能再锋利些。", [_o("打磨长剑（%d两，攻击+4）" % [30, 70, 120][sw], "hu2"), fire, shop, _o("下次再说")])
		"temper":
			return _forge()
		"hu2":
			var c: int = [30, 70, 120][mini(2, int(st["sw"]))]
			if silver < c or int(st["sw"]) >= 3:
				return _n("铁匠阿虎", "银子不够，先去攒点吧。")
			st["silver"] = silver - c
			st["sw"] = int(st["sw"]) + 1
			st["atk"] = int(st["atk"]) + 4
			Sfx.play("coin")
			return _n("铁匠阿虎", "好了！刃口亮得能照见人影，试试手感。（攻击 +4）")
		"xiu":
			f["xiu"] = 1
			return _n("绣娘阿秀", "客官，做身新衣裳吧？行走江湖，人靠衣装。我这儿的头巾发冠，也都是镇上独一份。", [_o("看看衣裳头饰", "shopXiu"), _o("告辞")])
		# ---------------- 华山
		"gu":
			var NG := "华山掌门 顾长风"
			if al <= -25 and not f.get("hua"):
				return _n(NG, "（青衫人按住剑柄，山风忽然冷了）你身上的血腥气，隔着山门都闻得到。华山剑下不留邪魔——弟子们，结阵！", [
					_o("正合我意！", "", [["fight", {"ks": ["gu", "hsdis", "hsdis"], "x": 0, "z": -12, "on_clear": "guEvil", "hide": ["gu", "hs1", "hs2"]}]]),
					_o("（退下山去）")])
			var zg := _lesson("华山", "gu")
			if not zg.is_empty():
				return zg
			if Game.has("guajian"):
				return _n(NG, "华山的剑，贵在一个「险」字。站在崖边出剑的人，心里不能有退路。")
			if f.get("hua") == 2:
				return _n(NG, "好剑！三名弟子的剑阵都拦不住你。华山不藏私——这一式「云台挂剑」，人随剑走，一剑贯穿。这件青衫也给你，往后在江湖上，算半个华山人。", [_o("多谢顾掌门", "", [["learn", "guajian"], ["align", 6], ["item", "b9"]])])
			if f.get("hua") == 1:
				return _n(NG, "论剑还没完，弟子们在台上等你。")
			var hi := "听说武当出了个下山的俗家弟子，原来是你。" if st.get("origin", "") == "武当" else ("能把名声走到华山来的年轻人不多。" if al >= 25 else "年轻人，这里是华山论剑台。")
			return _n(NG, hi + "想学华山剑法，规矩只有一条：上台，接我三名弟子的剑阵。赢了，我教；输了，下山再练。", [
				_o("请赐教", "", [["flag", "hua", 1], ["fight", {"ks": ["hsdis", "hsdis", "hsdis"], "x": 0, "z": -10, "spar": true, "hide": ["hs1", "hs2"], "on_clear": "hsWin", "on_fail": "hsFail"}]]),
				_o("改日再来")])
		"hsWin":
			f["hua"] = 2
			return node("gu")
		"hsFail":
			f["hua"] = 0
			return _n("华山掌门 顾长风", "剑是好剑，人还嫩了些。华山的台子一直在这里，随时再来。")
		"guEvil":
			run([["flag", "hua", 9], ["align", -8], ["item", "b9"], ["gain", 60]])
			return _n("旁白", "顾长风以剑拄地，再没有站起来的力气。论剑台上只剩下风声，和一件被剑气割破的青衫。")
		"hsd":
			return _n("华山弟子", "你那一剑，我回去想了三天。" if f.get("hua") == 2 else "论剑台上不许用暗器，其余随意。")
		# ---------------- 丐帮
		"ge":
			var NB := "丐帮帮主 葛三碗"
			if al <= -25 and not f.get("gb"):
				return _n(NB, "（老叫花把破碗往地上一扣）丐帮穷是穷，可不跟欺负穷人的人坐一张席。你走，还是老叫花送你走？", [
					_o("老东西，找打！", "", [["fight", {"ks": ["ge", "gaidi", "gaidi"], "x": 0, "z": -6, "on_clear": "geEvil", "hide": ["ge", "gb1", "gb2"]}]]),
					_o("（转身就走）")])
			var zb := _lesson("丐帮", "ge")
			if not zb.is_empty():
				return zb
			if Game.has("lianhua"):
				return _n(NB, "讨饭的棍子，打狗也打恶人。记住，棍子是替没棍子的人拿的。")
			if f.get("gb") == 2:
				return _n(NB, ("豆子那孩子天天念叨你。" if f.get("dou") == "kind" else "好小子，够义气！") + "丐帮没什么好东西，就这套讨饭时唱的「莲花落」——抡圆了，谁也近不了身。这顶破毡帽你也戴上，天下的叫花子见了都认你。", [_o("多谢葛帮主", "", [["learn", "lianhua"], ["align", 5], ["item", "h7"]])])
			if f.get("dou") == "kind" and not f.get("gb"):
				f["gb"] = 2
				return node("ge")
			return _n(NB, "（破庙里，一个老叫花正把半只烧鸡分给一群孩子）江湖人？来得正好。庙后来了一伙恶霸，天天抢弟兄们讨来的口粮。你替老叫花把他们撵走，我教你一套棍法，不亏。", [
				_o("交给我", "", [["flag", "gb", 1], ["fight", {"ks": ["brute", "brute", "bandit", "bandit"], "x": 12, "z": 8, "on_clear": "geWin"}]]),
				_o("改日再说")])
		"geWin":
			f["gb"] = 2
			Game.align(4)
			return _n("旁白", "恶霸们丢下抢来的口粮，连滚带爬地逃了。破庙里的孩子们探出头来，葛三碗在门口冲你招手。")
		"geEvil":
			run([["flag", "gb", 9], ["align", -8], ["item", "h7"], ["gain", 30]])
			return _n("旁白", "葛三碗靠着供桌坐下，喘着气笑了一声：「打得赢老叫花，打不赢天下的叫花子……」庙里的孩子们，一个也不见了。")
		"gbd":
			return _n("丐帮弟子", "帮主说你是自己人，往后有饭一起吃！" if f.get("gb") == 2 else "行行好——哦，是江湖人啊，那不讨了，你们比我们还穷。")
		# ---------------- 神箭山庄
		"yue":
			var NY := "神箭山庄庄主 岳惊弦"
			if Game.sect_ready("神箭山庄"):
				return _n(NY, "弓开如满月，心静如止水。这一式「穿云箭」拿去——蓄得越满，去得越远。这张「惊弦」跟了我二十年，你带着它走。",
					[_o("拜谢师父", "yue", [["learn", "chuanyun"], ["item", "w19"], ["align", 2]])])
			if Game.has("chuanyun"):
				return _n(NY, "箭出去了，就别再回头看它。看下一个靶子。")
			if Game.has("lianzhu"):
				return _n(NY, "箭是直的，路是弯的。修为到了六级，再来找我。")
			var oy := []
			var ty := ""
			if al >= 25:
				ty = "（背弓的中年人打量你片刻）名声走在你前头了。神箭山庄的箭，教给站得直的人，不收钱。"
				oy.append(_o("请庄主指点", "yue2", [["flag", "sj", 2]]))
			else:
				var fee := 160 if al <= -25 else 80
				ty = "（背弓的中年人眯起眼）我的箭不教恶人。……除非你出得起一百六十两，让我少看你两眼。" if al <= -25 else "（背弓的中年人正在给弓上弦）想学箭？八十两学费，一张桑木弓算我送的。"
				if silver >= fee:
					oy.append(_o("付%d两" % fee, "yue2", [["pay", fee], ["flag", "sj", 2]]))
			oy.append(_o("告辞"))
			return _n(NY, ty, oy)
		"yue2":
			run([["learn", "lianzhu"], ["item", "w17"]])
			return _n("神箭山庄庄主 岳惊弦", "弓给你了。记住：先看清，再松手。")
		# ---------------- 唐门
		"tangqi":
			var NT := "唐门门主 唐七娘"
			var zt := _lesson("唐门", "tangqi")
			if not zt.is_empty():
				return zt
			if Game.has("xingyu"):
				return _n(NT, "暗器没有正邪，只有准不准。别让我听说你失手。")
			if f.get("tm") == 2:
				return _n(NT, "机关阵拦不住你，够格了。这一手「满天星雨」，一把撒出去，躲得开的人不多。这枚千机扣系在腕上，出手更准。", [_o("多谢门主", "", [["learn", "xingyu"], ["item", "a9"]])])
			var ot := [_o("闯机关阵", "", [["flag", "tm", 1], ["fight", {"ks": ["puppet", "puppet", "tangdi"], "x": 0, "z": -6, "spar": true, "on_clear": "tmWin", "on_fail": "tmFail"}]])]
			var tt := ""
			if al >= 25:
				tt = "（紫衣女子头也不抬，指间转着一枚铁莲子）名门大侠？唐门的东西不卖给你们——怕你们学会了，回头就来跟我讲道理。想学，就凭本事过机关阵。"
			else:
				var price := 60 if al <= -25 else 100
				tt = ("（紫衣女子打量了你一眼，笑了）手上沾过血的人，才知道暗器的好。老主顾的价，六十两。" if al <= -25 else "（紫衣女子指间转着一枚铁莲子）唐门做生意，不问来历。一百两学一手暗器；嫌贵，就去闯机关阵。")
				if silver >= price:
					ot.append(_o("付%d两" % price, "tangqi", [["pay", price], ["flag", "tm", 2], ["align", -3 if al <= -25 else 0]]))
				if al <= -25 and not f.get("tm"):
					ot.append(_o("何必买？抢就是了（邪）", "", [["fight", {"ks": ["tangqi", "tangdi", "tangdi"], "x": 0, "z": -8, "on_clear": "tqEvil", "hide": ["tangqi", "tm1", "tm2"]}]]))
			ot.append(_o("告辞"))
			return _n(NT, tt, ot)
		"tmWin":
			f["tm"] = 2
			return node("tangqi")
		"tmFail":
			f["tm"] = 0
			return _n("唐门门主 唐七娘", "机关人下手没轻重，躺一会儿再来。")
		"tqEvil":
			run([["flag", "tm", 9], ["align", -8], ["learn", "xingyu"], ["item", "a9"], ["gain", 80]])
			return _n("旁白", "唐七娘退进暗门之前，把一袋铁莲子砸在你脚边：「拿去！唐门的账，从来没有人赖得掉。」你捡起暗器谱，背后总觉得有针尖对着。")
		"tmd":
			return _n("唐门弟子", "门主说你的手很稳。" if f.get("tm") == 2 else "别乱碰墙上的东西。真的，别碰。")
		# ---------------- 昆仑
		"nie":
			var NK := "昆仑掌门 聂寒川"
			var zk := _lesson("昆仑", "nie")
			if not zk.is_empty():
				return zk
			if Game.has("hanfeng"):
				return _n(NK, "雪不问落在谁的肩上。练你的功去。")
			if f.get("kl") == 2:
				return _n(NK, "……多少年没人能让我退三步了。昆仑不问正邪，只问手上的功夫：这一路「雪岭寒锋」是你的了。这块雪玉带着，心乱的时候握一握。", [_o("多谢聂掌门", "", [["learn", "hanfeng"], ["item", "a10"]])])
			var evil := al <= -25
			var tk := "（白发老人立在雪里，像一块石头）" + ("身上的血腥气不轻。昆仑不管山下的是非——赢了我，照教；输了，把命留在雪里。" if evil else ("侠名传到雪岭上来了。点到为止，让我看看名声底下有多少真功夫。" if al >= 25 else "上得了雪岭，脚力不错。想学昆仑的寒功，先接我几招，点到为止。"))
			return _n(NK, tk, [
				_o("请！", "", [["flag", "kl", 1], ["fight", {"ks": ["nie"], "x": 0, "z": -12, "spar": not evil, "hide": ["nie"], "on_clear": "nieWin", "on_fail": "nieFail"}]]),
				_o("改日再来")])
		"nieWin":
			f["kl"] = 2
			return node("nie")
		"nieFail":
			f["kl"] = 0
			return _n("昆仑掌门 聂寒川", "雪还没化，你可以再来。")
		"kld":
			return _n("昆仑弟子", "掌门输了半招之后，在雪里站了一整夜。" if f.get("kl") == 2 else "雪岭上没有客房。要么打，要么走。")
		"jinglan":
			var N := "恒山派 静岚师太"
			if al <= -30:
				return _n(N, "（师太看了你一眼，合十后退一步）施主身上杀气太重。恒山的法门是救人的，不能交到这样的手里。请回吧。")
			if not f.get("hs"):
				var os3 := []
				if silver >= 30:
					os3.append(_o("捐三十两买药", "jinglan", [["pay", 30], ["flag", "hs", 1], ["align", 5], ["learn", "chun"]]))
				os3.append(_o("下次再说"))
				return _n(N, "（一位灰袍师太正为受伤的船夫敷药）江上水寇作乱，伤者一天比一天多，贫尼带来的药材快用完了。少侠若肯捐些银两买药，恒山派愿以本门疗伤法门相赠。", os3)
			if not f.get("hs2") and (f.get("reed") or lv >= 7):
				return _n(N, ("芦苇荡的祸根除了，渡口终于能睡个安稳觉。" if f.get("reed") else "你的根基扎实多了。") + "恒山还有一门护身功夫「金莲护法」，能护住心脉、壮你气力。今日一并传给你。", [_o("多谢师太", "", [["flag", "hs2", 1], ["align", 3], ["learn", "lian"]])])
			if not f.get("hs2"):
				return _n(N, "回春手要常用，心要静。等你修为到了七重，或除去芦苇荡里那伙祸根，贫尼还有一门护身功夫相授。")
			return _n(N, "救人一命，胜造七级浮屠。少侠多保重。")
		"lansha":
			var N2 := "星宿派 蓝砂"
			if al >= 40:
				return _n(N2, "哟，名门正派的大侠？星宿派的毒可脏了你的手。走开走开。")
			if not f.get("xx"):
				var os4 := []
				if silver >= 80:
					os4.append(_o("付八十两", "lansha", [["pay", 80], ["flag", "xx", 1], ["align", -6], ["learn", "dupalm"]]))
				os4.append(_o("不感兴趣"))
				return _n(N2, "（一个披着星纹斗篷的少年正往竹筒里装青色的毒砂）看什么看？想学毒？星宿派的规矩，拿银子说话：八十两，教你一路毒掌。", os4)
			if not f.get("xx2") and lv >= 7:
				return _n(N2, "嘿，你这身修为配得上星宿派的好东西了。这一招「星砂毒雾」，撒出去一大片，谁进来谁倒霉。拿去，别说是我教的。", [_o("收下", "", [["flag", "xx2", 1], ["align", -4], ["learn", "duwu"]])])
			if not f.get("xx2"):
				return _n(N2, "毒掌练熟了吗？等你修为到七重再来找我，我还有更毒的。")
			return _n(N2, "毒用得好，比刀剑还干净。嘿嘿。")
		"dou":
			if f.get("dou") == "kind":
				return _n("小乞丐豆子", "大哥哥是好人！我长大了也要当大侠。")
			if f.get("dou") == "mean":
				return _n("小乞丐豆子", "（豆子远远躲开了你）")
			var os5 := []
			if silver >= 10:
				os5.append(_o("给他十两银子", "dou2", [["pay", 10], ["flag", "dou", "kind"], ["align", 6]]))
			os5.append(_o("一脚踢开", "", [["flag", "dou", "mean"], ["align", -6]]))
			os5.append(_o("走开"))
			return _n("小乞丐豆子", "大哥哥……赏口饭吃吧，我两天没吃东西了。", os5)
		"dou2":
			return _n("小乞丐豆子", "谢谢大哥哥！偷偷告诉你：我听见黑水泽的蝎教徒说，要用「蝎王毒」去破断碑谷的封印……")
		"zhu":
			if Game.has("arc"):
				return _n("竹翁", "月弧剑讲究一个「圆」字。剑意不断，招式便无穷。去吧。")
			if f.get("wine"):
				return _n("竹翁", "这香味……竹叶青！好小子，懂事。老朽便传你一招「月弧剑」，剑气如新月，可斩十步之外。", [_o("谢前辈！", "", [["flag", "wine", 0], ["learn", "arc"]])])
			return _n("竹翁", "竹海风大，老朽只惦记镇上茶馆的竹叶青。谁给我带一坛来，我便教他一手。", [_o("晚辈这就去买", "", [["flag", "q_wine", 1]]), _o("告辞")])
		"zhao":
			return _n("赵铁背", "（一名披铁甲、戴红缨盔的大汉拦住去路）小子，敢闯我铁背狼的地盘？要么留下买路钱，要么……入伙跟老子吃香喝辣！", [
				_o("拔剑！", "", [["fight", {"ks": ["zhao", "bandit", "bandit"], "x": 18, "z": -10, "on_clear": "zhaoWin"}]]),
				_o("入伙（邪）", "zhaoJoin"), _o("先告辞")])
		"zhaoJoin":
			run([["flag", "bandit", "joined"], ["align", -15], ["gain", 80], ["clue", "map"], ["kill", "!zhao"], ["item", "h4"]])
			return _n("赵铁背", "哈哈，痛快！这是你那份，这顶黑纱斗笠也送你，咱山寨的人都戴。还有这半张图，据说画的是断碑谷，老子看不懂，你拿去！")
		"zhaoWin":
			return _n("赵铁背", "（赵铁背单膝跪地）好……好功夫！少侠饶命！", [
				_o("饶他一命", "zhaoSpare", [["flag", "bandit", "fought"], ["align", 10], ["clue", "map"], ["item", "w3"]]),
				_o("斩草除根（邪）", "zhaoKill", [["flag", "bandit", "fought"], ["flag", "zhaoDead", 1], ["align", -10], ["gain", 60], ["clue", "map"], ["item", "w3"]])])
		"zhaoSpare":
			return _n("赵铁背", "多谢不杀之恩！这半张断碑谷地图你拿去，这把鬼头刀也给你。我这就散了兄弟们，回乡种地去。")
		"zhaoKill":
			return _n("旁白", "你从他怀里搜出六十两银子和半张地图，又捡起他那把鬼头刀。竹海的风，好像冷了几分。")
		"zhaoN":
			return _n("赵铁背", "兄弟！有空常来喝酒。山下那些捕快要是找你麻烦，报我名号！")
		"dis":
			return _n("武当弟子", "师兄弟们都服你了！" if f.get("spar") == 2 else "师父在庭中等候有缘人。")
		"he":
			if al <= -25 and not f.get("elder") and not Game.has("palm"):
				return _n("鹤松真人", "你身上邪气冲天，竟敢踏入武当派！弟子们，拿下此人！", [_o("来得好！", "", [["fight", {"ks": ["he", "disciple", "disciple"], "x": 0, "z": -18, "on_clear": "heEvil", "hide": ["he"]}]])])
			var z := _lesson("武当", "he")
			if not z.is_empty():
				return z
			var mine: bool = st.get("origin", "") == "武当" and not f.get("heZ")
			if Game.has("palm") and not mine:
				return _n("鹤松真人", "太极拳以柔克刚，四两拨千斤。敌越猛，你越静。血蝎教觊觎断霜已久，你要当心。")
			if f.get("spar") == 2:
				if mine:
					return _n("鹤松真人", "好，山下的道观没有白教你。太极拳你已经会了，为师不再啰嗦——这枚真武令你拿着，凭它可以解开断碑谷的一重封印。这件道袍，也是你该穿的。", [_o("弟子谨记", "", [["flag", "heZ", 1], ["clue", "token"], ["align", 10], ["item", "b3"], ["gain", 40]])])
				return _n("鹤松真人", "好！剑走轻灵，心存正气。这一路「太极拳」你且记好：云手牵引，揽雀尾一推，借他的力打他。还有这枚真武令，凭它可以解开断碑谷的一重封印。", [_o("弟子谨记", "", [["flag", "heZ", 1], ["learn", "palm"], ["clue", "token"], ["align", 10], ["item", "b3"]])])
			if f.get("spar") == 1:
				return _n("鹤松真人", "试炼尚未结束，打起精神来。")
			if mine:
				return _n("鹤松真人", "山下道观的孩子？你的太极拳架子是本门的，错不了。可俗家弟子要拿真武令，一样得过三名师兄的试炼——武当不认人情，只认功夫。", [
					_o("愿受试炼", "", [["flag", "spar", 1], ["fight", {"ks": ["disciple", "disciple", "disciple"], "x": 0, "z": -17, "spar": true, "hide": ["d1", "d2"], "on_clear": "sparWin", "on_fail": "sparFail"}]]),
					_o("改日再来")])
			return _n("鹤松真人", "年轻人，你的剑意里有你师父的影子。断碑谷的凶刀「断霜」，血蝎教一直在打主意。若你能过我门下三名弟子的试炼，我便传你本门绝学。", [
				_o("愿受试炼", "", [["flag", "spar", 1], ["fight", {"ks": ["disciple", "disciple", "disciple"], "x": 0, "z": -17, "spar": true, "hide": ["d1", "d2"], "on_clear": "sparWin", "on_fail": "sparFail"}]]),
				_o("改日再来")])
		"sparWin":
			f["spar"] = 2
			return node("he")
		"sparFail":
			f["spar"] = 0
			return _n("鹤松真人", "点到为止。根基尚浅，回去再练练，随时可以再来。")
		"heEvil":
			run([["flag", "elder", "enemy"], ["clue", "token"], ["align", -10], ["item", "b3"]])
			return _n("鹤松真人", "罢了……真武令在此。断碑谷的封印，终究要被你们这些人打开吗……")
		"liu":
			var z2 := _lesson("血蝎教", "liu")
			if not z2.is_empty():
				return z2
			if f.get("cult") == "joined":
				return _n("柳青萝", "断霜就在断碑谷。教主在等你的好消息，别让他失望。")
			return _n("柳青萝", "哟，好俊的少侠。血蝎教求才若渴，你若肯入教，我便传你「噬血爪」——以敌之血，养己之身。", [
				_o("入教（邪）", "liuJoin", [["flag", "cult", "joined"], ["align", -20], ["learn", "claw"], ["clue", "poison"], ["item", "w16"], ["item", "b4"], ["kill", "cultist"]]),
				_o("邪魔歪道，看剑！", "", [["fight", {"ks": ["liu", "cultist", "cultist"], "x": -16, "z": -8, "on_clear": "liuWin", "hide": ["liu"]}]]),
				_o("告辞")])
		"liuJoin":
			return _n("柳青萝", "乖。这瓶「蝎王毒」能腐蚀断碑谷的剑气封印。教主要你替他取回断霜。")
		"liuWin":
			run([["flag", "cult", "fought"], ["clue", "poison"], ["align", 10], ["item", "a3"], ["item", "w16"]])
			return _n("旁白", "柳青萝踉跄退入毒雾，只留下一句「你会后悔的」。一只青瓷小瓶滚到你脚边——是蝎王毒，旁边还有一条染血的剑穗，和她脱手落下的一对血蝎爪。")
		"yang":
			var z3 := _lesson("杨家枪", "yang")
			if not z3.is_empty():
				return z3
			if f.get("dock") == "yang" and f.get("yangZ"):
				return _n("杨红缨", "刀堂那伙人散了，镖局总算能走水路了。杨家枪讲究一个「狠」字，回马一枪，最要命。")
			if f.get("reed") and not f.get("yangZ"):
				return _n("杨红缨", "镖找回来了！原来是无面堂在背后挑拨……我错怪霍沉舟了。杨家枪不外传，但你帮了镖局，这一路「回马枪」，还有这杆梨花枪，你收下。", [_o("多谢杨镖头", "yangZ")])
			if f.get("yangZ"):
				return _n("杨红缨", "镖局上下都记着你的情。走镖路过青川，我请你喝酒。")
			if f.get("dock") == "q":
				return _n("杨红缨", "你说要查清楚？好，我等你三天。码头上的老鱼眼睛最尖，夜里江上的事都瞒不过他。")
			return _n("杨红缨", "（一位红缨女将横枪立在镖局门前）上月我押的一趟镖在江边被劫，船上的人都说，劫镖的拿着大刀——除了对面怒涛刀堂，还有谁？", [
				_o("先别动手，我去查个清楚", "", [["flag", "dock", "q"], ["toast", "新的江湖事：临江渡劫镖案"]]),
				_o("替你讨个公道（与刀堂为敌）", "", [["fight", {"ks": ["huo", "saber", "saber"], "x": 14, "z": 0, "hide": ["huo"], "on_clear": "huoBeat"}]]),
				_o("告辞")])
		"huoBeat":
			run([["flag", "dock", "yang"], ["align", -8]])
			return _n("杨红缨", "好！霍沉舟服软了，刀堂的人连夜撤出了渡口。这份情，长缨镖局记下了。", [_o("举手之劳", "yangZ")])
		"yangZ":
			if not f.get("yangZ"):
				run([["flag", "yangZ", 1], ["flag", "zc_spear", 1], ["learn", "star"], ["item", "w9"], ["gain", 40], ["toast", "获得杨家枪真传：使枪时武学威力提升"]])
			return _n("杨红缨", "回马枪的诀窍在腰：佯败转身，枪随身走，最后一刺要把全身的力都送出去。")
		"huo":
			var z4 := _lesson("怒涛刀堂", "huo")
			if not z4.is_empty():
				return z4
			if f.get("dock") == "huo" and f.get("huoZ"):
				return _n("霍沉舟", "渡口如今是刀堂说了算。春秋刀法大开大合，力劈华山那一刀，你要用整个身子去砍。")
			if f.get("reed") and not f.get("huoZ"):
				return _n("霍沉舟", "哼，原来是无面堂想让我们两家拼个你死我活。老霍我欠你一个人情——这招「力劈华山」，还有这把偃月刀，拿去！", [_o("多谢霍堂主", "huoZ")])
			if f.get("huoZ"):
				return _n("霍沉舟", "有空来刀堂坐坐，喝碗烈酒，比比刀。")
			if f.get("dock") == "q":
				return _n("霍沉舟", "查？查到了算你本事。老霍我行得正，不怕查。")
			return _n("霍沉舟", "（一个铁塔般的汉子扛着偃月刀）姓杨的丫头又在外面胡说八道？我刀堂的人上月根本没出过门！谁敢冤枉老子，先问问我手里的刀。", [
				_o("先别动手，我去查个清楚", "", [["flag", "dock", "q"], ["toast", "新的江湖事：临江渡劫镖案"]]),
				_o("替刀堂出头（与镖局为敌）", "", [["fight", {"ks": ["yang", "escort", "escort"], "x": -16, "z": 0, "hide": ["yang"], "on_clear": "yangBeat"}]]),
				_o("告辞")])
		"yangBeat":
			run([["flag", "dock", "huo"], ["align", -8]])
			return _n("霍沉舟", "哈哈，长缨镖局的招牌摘了！兄弟，你够意思。", [_o("好说", "huoZ")])
		"huoZ":
			if not f.get("huoZ"):
				run([["flag", "huoZ", 1], ["flag", "zc_glaive", 1], ["learn", "tide"], ["item", "w7"], ["gain", 40], ["toast", "获得春秋刀法真传：使大刀时武学威力提升"]])
			return _n("霍沉舟", "力劈华山，讲究一个「沉」：刀举过顶，人跟刀一起落地，地都要给它劈开。")
		"yu":
			if f.get("reed"):
				return _n("老鱼", "芦苇荡清净了，鱼也回来了。年轻人，江湖险恶，多留个心眼。")
			if f.get("yu"):
				return _n("老鱼", "东边那片芦苇荡，就是鬼面人藏镖的地方。小心，他们人不少。")
			if not f.get("dock"):
				return _n("老鱼", "（老渔翁慢悠悠地收着网）两家吵了一个月了，吵吧，吵吧……")
			return _n("老鱼", "劫镖那晚我在江上下网。拿大刀的是不假，可那些人脸上都戴着白瓷鬼面——刀堂的汉子，哪有这么讲究？他们把箱子拖进了东边的芦苇荡。", [_o("多谢老丈", "", [["flag", "yu", 1], ["toast", "去东边芦苇荡看看"]])])
		"reeds":
			return _n("鬼面人", "（芦苇丛里站起一个戴白瓷面具的人，身后几个水匪抽出了刀）多管闲事的人，向来活不长。", [_o("看招！", "", [["fight", {"ks": ["guimian", "pirate", "pirate"], "x": 22, "z": 10, "on_clear": "reedWin"}]])])
		"reedWin":
			run([["flag", "reed", 1], ["align", 8], ["evid", "mask"], ["item", "h6"], ["gain", 60]])
			return _n("旁白", "鬼面人的面具碎成两半，人却借着芦苇遁入了江中。镖箱就在芦苇深处，箱底压着一顶束发金箍。你捡起碎面具，发现内侧刻着一个小小的「沈」字。")
		"liao":
			if al <= -30 and not f.get("atone") and not f.get("temple"):
				var os6 := []
				if silver >= 100:
					os6.append(_o("捐香火（100两，侠义 +20）", "liao", [["pay", 100], ["flag", "atone", 1], ["align", 20]]))
				os6.append(_o("老和尚，让开！（与少林为敌）", "", [["fight", {"ks": ["liaochen", "monk", "monk"], "x": 0, "z": -10, "hide": ["liao", "jing", "shami"], "on_clear": "liaoEvil"}]]))
				os6.append(_o("告辞"))
				return _n("了尘", "阿弥陀佛。施主身上杀气太重，少林不留。若诚心悔过，可捐香火百两，老衲为你诵经化解。", os6)
			var z5 := _lesson("少林", "liao")
			if not z5.is_empty():
				return z5
			if f.get("temple") == "done":
				return _n("了尘", "金钟罩，练的是一口气。气沉丹田，刀枪不入——可人心，是罩不住的。施主多保重。")
			if f.get("temple") == "trial":
				return _n("了尘", "铜人阵已开，施主请。", [_o("入阵", "bronze"), _o("稍后")])
			return _n("了尘", "阿弥陀佛。施主腰间那半块玉佩……你是他的弟子？你师父三年前来过少林，留下一封信，说若有一日他的弟子寻来，须先过铜人阵，才能交给他。", [
				_o("愿闯铜人阵", "bronze", [["flag", "temple", "trial"]]), _o("改日再来", "", [["flag", "temple", "trial"]])])
		"bronze":
			return _n("了尘", "三尊铜人，刀枪不入。破阵不在力大，在于寻隙。", [_o("请！", "", [["fight", {"ks": ["bronze", "bronze", "bronze"], "x": 0, "z": -2, "spar": true, "on_clear": "bellWin", "on_fail": "bellFail"}]]), _o("稍后")])
		"bellFail":
			return _n("了尘", "善哉。施主根基未稳，回去歇歇，铜人阵随时为你而开。")
		"bellWin":
			run([["flag", "temple", "done"], ["flag", "zc_staff", 1], ["align", 5], ["learn", "bell"], ["item", "w11"], ["evid", "letter"], ["toast", "获得少林棍法真传：使棍时武学威力提升"]])
			return _n("了尘", "好！铜人阵已破。这一门「金钟罩」，老衲传你防身。这根镔铁棍，也随你下山。至于你师父的信——", [_o("（展开信）", "letter")])
		"letter":
			return _n("师父的遗信", "「了尘吾兄：断云此子，本性不坏。无面堂掳了他的亲妹，逼他为他们做事。若我遭不测，莫信江湖传言。我已将断霜封印的半枚钥匙留给小徒——求兄照看他们兄弟二人。」")
		"liaoEvil":
			run([["flag", "temple", "enemy"], ["align", -10], ["learn", "bell"], ["item", "w11"], ["evid", "letter"]])
			return _n("旁白", "了尘盘膝坐倒，合十不语。他袖中滑出一封泛黄的信，封皮上是你师父的字迹。")
		"shami":
			return _n("小沙弥", "你、你把铜人阵都破了！我练了三年，连第一尊都打不过……" if f.get("temple") == "done" else "嘘——方丈在殿里打坐。听说后山的铜人阵，十个人里有九个是被抬出来的。")
		"su":
			if f.get("face") == "joined":
				return _n("苏晚萤", "你身上有无面堂的味道。峨眉不与此等人说话，请回。")
			if f.get("grove") and not f.get("suZ"):
				return _n("苏晚萤", "小蝶平安回来了，峨眉欠你一条命。本门「梅花飞针」从不传外人——今天破例。这对流萤剑，也一并给你。", [_o("多谢苏掌门", "", [["flag", "suZ", 1], ["flag", "zc_twin", 1], ["learn", "fly"], ["item", "w13"], ["align", 5], ["toast", "获得峨眉双剑真传：使双剑时武学威力提升"]])])
			var z6 := _lesson("峨眉", "su")
			if not z6.is_empty():
				return z6
			if f.get("suZ"):
				return _n("苏晚萤", "飞针要快，更要准。心静了，针自然就认得路。")
			return _n("苏晚萤", "（一位白衣女子提着灯，眉间满是焦急）我的弟子小蝶昨夜被戴鬼面的人掳走了，就在东边那圈石阵里。我要守山门走不开……少侠可否援手？", [_o("交给我", "", [["flag", "q_grove", 1], ["toast", "新的江湖事：救出小蝶"]]), _o("告辞")])
		"grove":
			return _n("鬼面", "（石阵中央，鬼面人把一个小姑娘按在身后）又是你？堂主说过，有本事的人，要么收，要么杀。你选。", [
				_o("放了她！", "", [["fight", {"ks": ["guimian", "assassin", "assassin"], "x": 14, "z": 14, "on_clear": "groveWin"}]]),
				_o("加入无面堂（邪）", "faceJoin"), _o("（暂且退下）")])
		"faceJoin":
			run([["flag", "face", "joined"], ["align", -15], ["evid", "brand"], ["item", "a5"], ["kill", "assassin"]])
			return _n("鬼面", "识时务。这块无面铁牌你收好，凭它可以见堂主。堂主……你也认识。")
		"groveWin":
			run([["flag", "grove", 1], ["align", 10], ["evid", "brand"], ["item", "a5"]])
			return _n("旁白", "鬼面倒在石阵中，再也站不起来。小蝶扑进夜色里，朝山门跑去。鬼面怀中掉出一块铁牌，背面刻着一个「沈」字——和芦苇荡那张碎面具上的一样。")
		"die":
			return _n("小蝶", "谢谢你救了我！那个鬼面人一直在说什么「堂主要拿断霜去换人」……换谁呀？")
		"shen":
			var kin: bool = f.get("face") == "joined" or al <= -20
			var os7 := []
			if kin:
				os7 = [_o("跟师兄走（邪）", "shenAlly", [["flag", "shen", "ally"], ["align", -10], ["toast", "你与沈断云结盟"]]), _o("先问清楚：师父是不是你杀的？", "shen2")]
			else:
				os7 = [_o("师父是不是你杀的？", "shen2"), _o("废话少说，拔剑！", "shenFight")]
			return _n("沈断云", "（镇口的老槐树下，一个戴半张鬼面的青年转过身来，正是三年不见的大师兄）师弟，你长大了。你查到的东西，我都知道。" + ("无面堂缺一个敢拿断霜的人——跟我走。" if kin else "把玉佩给我，断霜谷里的东西，我必须拿到。"), os7)
		"shen2":
			var got: bool = "letter" in st["ev"]
			return _n("沈断云", "（他沉默了很久）是我带路……但下手的是堂主。他们抓了阿蘅，我没得选。断霜是唯一能换她回来的东西。" + ("" if got else "你不会信的，我知道。"), [
				_o("师父的信里说，你本性不坏。放下刀，我们一起救阿蘅。" if got else "我信不信不重要，师父的玉佩不会给你。", "shenFight"), _o("（拔剑）", "shenFight")])
		"shenFight":
			return _n("沈断云", "那就让师兄看看，这三年你学了些什么！", [_o("来吧！", "", [["fight", {"ks": ["shen", "assassin", "assassin"], "at": "shen", "on_clear": "shenWin"}]])])
		"shenAlly":
			return _n("沈断云", "好师弟。断碑谷的碑心要双玉合璧，我那半块在堂主阎无相手里——他从来信不过我。黑水泽南边的鬼哭崖，就是无面堂总舵。我们一起上崖送他上路，救出阿蘅，再取断霜。到那时，无面堂就是我们兄弟的。", [_o("走", "", [["toast", "新的去处：穿过黑水泽，南下鬼哭崖"]])])
		"shenWin":
			return _n("沈断云", "（他单膝跪地，半张鬼面碎落）……你赢了。动手吧，我欠师父一条命。", [
				_o("饶他，一起救阿蘅", "shenSpare", [["flag", "shen", "spared"], ["align", 15]]),
				_o("替师父清理门户", "shenKill", [["flag", "shen", "killed"], ["align", -5], ["item", "w14"]])])
		"shenSpare":
			return _n("沈断云", "（他苦笑着摊开空空的手掌）师父给我的那半块玉佩，三年前就被堂主阎无相收走了，连同阿蘅，都押在黑水泽南边的鬼哭崖——无面堂的总舵。双玉合璧，封印才能重铸。师弟，我先去探路……鬼哭崖上见。", [_o("鬼哭崖见", "", [["toast", "新的去处：穿过黑水泽，南下鬼哭崖"]])])
		"shenKill":
			return _n("旁白", "沈断云倒在老槐树下，手里还攥着一柄细长的剑。剑脊上刻着两个字：断云。他怀里没有玉佩，只有一张染血的地图——黑水泽以南，鬼哭崖——和半句没写完的话：「阿蘅，哥哥对不起……」你分不清，心里那一下抽痛，是恨还是别的什么。", [_o("（收起地图）", "", [["toast", "新的去处：穿过黑水泽，南下鬼哭崖"]])])
		"jian":
			if f.get("dusk") and f.get("hall") != "done" and not f.get("duskS"):
				f["duskS"] = 1
				return _n("旁白", "夕阳沉下去的那一刻，碑面上「双玉合璧」八个字一个接一个暗了。夜色里封印最弱——只凭师父留下的半块玉佩，也推得开碑心。", [_o("（上前）", "jian")])
			if f.get("hall") != "done" and not f.get("dusk"):
				if f.get("shen"):
					f["stele"] = 1
					return _n("旁白", "巨碑纹丝不动，断霜的寒光隔着石头一明一暗。碑心要双玉合璧——另外半块玉佩，还在鬼哭崖。")
				if f.get("stele"):
					return _n("旁白", "碑面上的八个字冷冷地对着你：「双玉合璧，方启碑心」。另外半块玉佩的下落，得从无面堂查起。")
				return _n("旁白", "谷心的巨碑上，断霜的寒光隔着石头透出来。你破开了外层的剑气，碑面却又浮出八个字：「双玉合璧，方启碑心」。你掏出师父留下的玉佩——只有半块。", [_o("（另外半块在谁手里？）", "stele2")])
			return _n("剑魄", "（残碑之间，一缕剑意凝成人形，目光寒如霜雪）百年了……又一个为断霜而来的人。拔剑吧，让我看看你配不配。", [_o("请赐教！", "", [["fight", {"ks": ["jianpo"], "x": 0, "z": 8, "on_clear": "jianWin"}]]), _o("（暂且退下）")])
		"stele2":
			run([["flag", "stele", 1], ["toast", "新的江湖事：追查无面堂"]])
			return _n("旁白", "碑前的泥地上有新鲜的脚印，还有一小片碎裂的白瓷——戴鬼面的人比你先到过，同样无功而返。他们手里，一定有另外半块玉佩的线索。临江渡、少林寺、峨眉后山，都有人见过他们。")
		"jianchi":
			if f.get("jianchi"):
				return _n("独孤残", "去吧。剑是用来走路的，不是用来困住自己的。老夫在这洞里，再坐四十年也无妨。")
			return _n("独孤残", "（洞底石台上盘坐着一个乱发老人，膝上横着一柄锈剑）四十年了。洞里那些影子，都是老夫坐出来的剑意……你能砍到这里，手上有点东西。来，陪老夫过几招。", [
				_o("请前辈指教！", "", [["fight", {"ks": ["jianchi"], "x": 0, "z": -25, "on_clear": "jianchiWin", "hide": ["jianchi"]}]]),
				_o("（暂且退下）")])
		"jianchiWin":
			run([["flag", "jianchi", 1], ["flag", "ore", 1], ["gain", 80], ["align", 3], ["toast", "获得寒潭玄铁：回青川镇找铁匠阿虎"]])
			return _n("独孤残", "（老人收剑大笑，笑声震得洞顶落下碎石）痛快！四十年没人接得住老夫十招。石台下压着一块寒潭玄铁，老夫用不上了，拿去打把好兵刃。")
		"zuoshi":
			return _n("阴九", "（山道中段，一个戴黑瓷面具的高个子拄着双刀拦在路中）堂主有令：上崖的人，先留下一张脸。" + ("……沈断云带来的人？他的人，一样要验。" if f.get("shen") == "ally" else ""), [
				_o("让开！", "", [["fight", {"ks": ["zuoshi", "assassin", "assassin"], "x": -4.5, "z": 1, "on_clear": "zuoshiWin", "hide": ["zuoshi"]}]]),
				_o("（暂且退下）")])
		"zuoshiWin":
			run([["flag", "zuoshi", 1], ["gain", 60]])
			return _n("旁白", "左使的面具裂成两半，底下是一张被烙去了五官的脸。无面堂的人，原来都是这样被「留下」的。崖顶的石殿里，亮着一盏灯。")
		"wuxiang":
			return _n("阎无相", "（石殿前，一个没戴面具的中年人负手望着云海。那张脸，和师父竟有三分相像）你来了。你师父没提过吧——他有个不成器的师弟。断霜是我们师兄弟一同寻到的：他要封，我要用。三年前那一夜，他到死都攥着那半块玉佩。", [_o("是你杀了师父。", "wuxiang2"), _o("（暂且退下）")])
		"wuxiang2":
			var t2 := "断云那孩子倒是孝顺，为了妹妹什么都肯做。可惜他不知道，我从没打算放人。"
			if f.get("shen") == "killed":
				t2 = "断云死在你手里？好，好，同门相残——你比你师父更像我。"
			elif f.get("shen") == "ally":
				t2 = "（沈断云从你身后走出，摘下了鬼面）「堂主，三年了。阿蘅的账，师父的账，今天一起算。」阎无相大笑：养不熟的狼崽子，还带回来一头。"
			return _n("阎无相", t2 + "来吧，让我看看师兄教出来的徒弟，配不配替他报仇。", [
				_o("拔剑！", "", [["fight", {"ks": ["wuxiang", "assassin", "assassin"], "x": 0, "z": 17, "on_clear": "wuxiangWin", "hide": ["wuxiang"]}]])])
		"wuxiangWin":
			run([["flag", "hall", "done"], ["item", "a8"], ["item", "a7"], ["gain", 120], ["align", -5 if f.get("shen") == "ally" else 8]])
			return _n("旁白", "阎无相靠着石柱滑坐下去，笑得咳出血来：「断霜……不认心里有鬼的人。你去试试。」他松开手，另外半块青玉佩滚到你脚边。两块玉佩合在一起，严丝合缝。石殿后的铁牢里，有人轻轻敲了敲栏杆。", [_o("（走向铁牢）", "aheng")])
		"aheng":
			var done := [["toast", "双玉已合璧：回断碑谷，了结断霜"]]
			if f.get("aheng"):
				return _n("阿蘅", {"home": "哥哥说，等你回来，我们三个一起给师父上坟。", "truth": "这把剑我替他收着。谢谢你没有骗我。", "lie": "很远的地方……是多远呢？他会写信吗？", "ally": "哥变了。你也是。我认不出你们了。"}[str(f.get("aheng"))])
			if f.get("shen") == "spared":
				return _n("阿蘅", "（铁牢里的姑娘抬起头，眉眼和大师兄一模一样）你是……哥哥常说的小师弟？（崖道上传来急促的脚步声。沈断云浑身是伤地冲上石阶，隔着栏杆握住她的手，很久说不出话）", [_o("师兄，带她回家。断霜的事，我去了结。", "", [["flag", "aheng", "home"], ["align", 5]] + done)])
			if f.get("shen") == "killed":
				return _n("阿蘅", "（铁牢里的姑娘抬起头，眉眼和大师兄一模一样）你认识我哥哥吗？他叫沈断云。他说过，一定会来接我的。", [
					_o("（把断云剑交给她，说出实情）", "ahengTruth", [["flag", "aheng", "truth"], ["align", 6]] + done),
					_o("他去了很远的地方，托我来接你。", "", [["flag", "aheng", "lie"], ["align", -2]] + done)])
			return _n("阿蘅", "（沈断云一刀劈开牢锁，阿蘅却往后缩了一步）哥……你脸上的面具，和他们的一模一样。", [_o("（沉默）", "", [["flag", "aheng", "ally"]] + done)])
		"ahengTruth":
			return _n("阿蘅", "（她没有哭，只是把那柄细长的剑抱在怀里，很久）……他终究是来了。")
		"jianWin":
			run([["flag", "vboss", 1], ["item", "w4"]])
			return _n("旁白", "剑魄化作点点寒光散去。断碑之上，断霜刀缓缓升起，寒气逼人。你怀中的半块玉佩，忽然微微发烫。", [
				_o("以玉佩重铸封印", "", [["end", "seal"]]), _o("握住断霜", "", [["end", "take"]]), _o("转身离去", "", [["end", "leave"]])])
	return {}

static func ending(c: String) -> void:
	var f := F()
	var al := int(S()["al"])
	var k := "wander"
	if c == "seal":
		k = ("reunion" if f.get("shen") == "spared" else "hero") if al >= 20 else "turn"
	elif c == "take" and f.get("shen") == "ally":
		k = "faceless"
	elif c == "take":
		k = ("cult" if f.get("cult") == "joined" else "bandit" if f.get("bandit") == "joined" else "demon") if al <= -20 else "lost"
	S()["ended"] = k
	S()["new_titles"] = Saga.on_end(k)
	Game.save_game()
	Game.later(0.6, func(): Game.ended.emit(k))

static func epilogue() -> String:
	var f := F()
	var L: Array[String] = []
	if f.get("dock") == "q" and f.get("reed"):
		L.append("临江渡：长缨镖局与怒涛刀堂和好如初，两家合开了一条水路镖线。")
	elif f.get("dock") == "yang":
		L.append("临江渡：怒涛刀堂散了，杨红缨的红缨枪成了渡口唯一的规矩。")
	elif f.get("dock") == "huo":
		L.append("临江渡：长缨镖局的招牌被摘下，霍沉舟的刀堂独霸了江面。")
	if f.get("temple") == "done":
		L.append("少林寺：铜人阵上多了一道新刻的名字，小沙弥每天都去看。")
	elif f.get("temple") == "enemy":
		L.append("少林寺：了尘闭关不出，山门从此不再为外人而开。")
	if f.get("grove"):
		L.append("峨眉后山：小蝶拜了苏晚萤为师，夜里提灯巡山的人又多了一个。")
	elif f.get("face") == "joined":
		L.append("峨眉后山：峨眉派封了山门，萤火照不到的地方，多了几座新坟。")
	if f.get("shen") == "killed":
		L.append("沈断云：老槐树下立了一块无字碑。" + ("每年清明，都有一个姑娘抱着一柄细剑来上香。" if f.get("aheng") == "truth" else ""))
	if f.get("aheng") == "lie":
		L.append("阿蘅：她在青川镇的茶馆里做了伙计，逢人就问有没有远方来的信。")
	elif f.get("aheng") == "ally":
		L.append("阿蘅：有人说她独自下了鬼哭崖，再没有回头。")
	if f.get("jianchi"):
		L.append("试剑洞：洞里的剑影少了许多。樵夫说，夜里常听见洞底有人大笑。")
	if f.get("dou") == "kind":
		L.append("豆子：后来真的进了武当派，逢人就说是一位大侠救了他。")
	if f.get("hua") == 9:
		L.append("华山：论剑台空了。有人说，华山弟子下山时，每人都带着一张你的画像。")
	elif Game.has("guajian"):
		L.append("华山：论剑台的石壁上多了一道剑痕，顾长风不许弟子们磨掉。")
	if f.get("gb") == 9:
		L.append("丐帮：天下的叫花子都记住了你的脸。从此你走到哪里，都讨不到一口热汤。")
	elif Game.has("lianhua"):
		L.append("丐帮：破庙翻修成了义学，葛三碗说，教孩子们识字比教棍法要紧。")
	if f.get("tm") == 9:
		L.append("唐门：唐家堡的悬赏榜上，你的名字排在第一位。")
	elif Game.has("xingyu"):
		L.append("唐门：唐七娘托人带话，说你那笔账两清了——下回再来，价钱另算。")
	if Game.has("hanfeng"):
		L.append("昆仑：雪岭上的老人还站在雪里。他说，山下总算有个接得住他三招的人。")
	return "\n\n" + "\n".join(L) if L.size() else ""

## The quest log: [{"t": text, "d": done}].
## An entry is {t: what the journal says, d: done, to, k, at}. One still to do has k, its name, and
## to and at, where it leads (guide.gd): an area and someone's id there, "@" + a trigger's key, or
## null; or to is "?" + a kind of foe, wherever those are to be met.
static func quests() -> Array:
	var f := F()
	var q := []
	var add := func(t: String, d := false, to := "", k := "", at = null): q.append({"t": t, "d": d, "to": to, "k": k, "at": at})
	if f.get("bandit"):
		add.call("你入伙了赵铁背的山寨" if f.get("bandit") == "joined" else "竹海山贼之事已了", true)
	elif f.get("q_bandit"):
		add.call("前往东边竹海，摆平山贼头目赵铁背", false, "bamboo", "bandit", "@zhao")
	if f.get("bandit") == "fought" and not f.get("reward"):
		add.call("回青川镇找雷捕头领赏", false, "town", "reward", "lei")
	if Game.has("arc"):
		add.call("竹翁传你月弧剑", true)
	elif f.get("wine"):
		add.call("把竹叶青送给竹海的竹翁", false, "bamboo", "wine", "zhu")
	elif f.get("q_wine"):
		add.call("去茶馆买一坛竹叶青给竹翁", false, "town", "wine", "qian")
	if f.get("elder") == "enemy":
		add.call("你击败了鹤松真人，夺得真武令", true)
	elif Game.has("palm"):
		add.call("通过武当派试炼，习得太极拳", true)
	elif f.get("spar") == 1:
		add.call("通过武当派三名弟子的试炼", false, "mountain", "wudang", "he")
	else:
		add.call("北边武当山的武当派，似乎知道断碑谷的事", false, "mountain", "wudang", "he")
	if f.get("cult"):
		add.call("你加入了血蝎教" if f.get("cult") == "joined" else "你击退了柳青萝", true)
	else:
		add.call("西边黑水泽有血蝎教出没", false, "marsh", "cult", "liu")
	if f.get("dock") == "q" and not f.get("reed"):
		add.call("去临江渡东边的芦苇荡，找到劫镖的鬼面人" if f.get("yu") else "问问临江渡码头上的老鱼，劫镖那晚看见了什么", false, "dock", "reed", "@reeds" if f.get("yu") else "yu")
	elif f.get("reed"):
		add.call("临江渡劫镖案水落石出", true)
	elif f.get("dock"):
		add.call("你帮长缨镖局赶走了刀堂" if f.get("dock") == "yang" else "你帮刀堂砸了长缨镖局", true)
	elif f.get("v_dock"):
		add.call("临江渡的镖局与刀堂势同水火，去看看怎么回事", false, "dock", "dock", "yang")
	if f.get("temple") == "done":
		add.call("破少林铜人阵，习得金钟罩", true)
	elif f.get("temple") == "enemy":
		add.call("你打伤了少林方丈了尘", true)
	elif f.get("temple") == "trial":
		add.call("闯过少林寺铜人阵，拿到师父的信", false, "temple", "temple", "liao")
	elif f.get("v_temple"):
		add.call("少林方丈了尘似乎认得你的玉佩", false, "temple", "temple", "liao")
	if f.get("grove"):
		add.call("救出小蝶，苏晚萤传你梅花飞针" if f.get("suZ") else "回峨眉派告诉苏晚萤，小蝶已经得救", f.get("suZ") != null, "firefly", "grove", "su")
	elif f.get("face") == "joined":
		add.call("你在峨眉后山投靠了无面堂", true)
	elif f.get("q_grove"):
		add.call("去峨眉后山东边的石阵，救出小蝶", false, "firefly", "grove", "@grove")
	if f.get("shen"):
		add.call({"spared": "你饶了大师兄沈断云", "killed": "你亲手了结了沈断云", "ally": "你与沈断云结盟"}[f.get("shen")], true)
	elif Game.ev_n() >= 2:
		add.call("证据都指向一个人……回青川镇", false, "town", "shen", "@shen")
	elif Game.ev_n() > 0 or f.get("stele"):
		add.call("追查无面堂：临江渡、少林寺、峨眉后山（证据 %d/3，集齐两样即可）" % Game.ev_n(), false, _trace_to()[0], "trace", _trace_to()[1])
	if f.get("hall") == "done":
		add.call("直捣鬼哭崖，无面堂主阎无相伏诛", true)
	elif f.get("zuoshi"):
		add.call("登上鬼哭崖顶的石殿，找阎无相了结师仇", false, "cliff", "hall", "@wuxiang")
	elif f.get("shen"):
		add.call("穿过西边黑水泽南下鬼哭崖，直捣无面堂总舵", false, "cliff", "hall", "@zuoshi")
	if f.get("vboss"):
		add.call("断碑谷之事已有了结局", true)
	elif f.get("dusk"):
		add.call("日已西沉：断碑谷的封印松动了，随时可以进谷了结断霜", false, "valley", "valley", "@jian")
	elif f.get("hall") == "done":
		add.call("双玉已合璧：回南边断碑谷，了结断霜", false, "valley", "valley", "@jian")
	elif f.get("stele"):
		var jade: Array = ["cliff", "@wuxiang" if f.get("zuoshi") else "@zuoshi"] if f.get("shen") else (["town", "@shen"] if Game.ev_n() >= 2 else _trace_to())
		add.call("碑心需双玉合璧——找出另外半块玉佩的下落", false, jade[0], "jade", jade[1])
	elif Game.clue_n() >= 2:
		add.call("线索已够：前往南边断碑谷", false, "valley", "valley", "@jian")
	else:
		add.call("集齐线索，进入南边断碑谷（%d/3，至少需要2）" % Game.clue_n(), false, _clue_to()[0], "clues", _clue_to()[1])
	for sq in [["hua", "guajian", "华山", "huashan", "少林寺东边的华山论剑台，顾长风在等接得住剑阵的人", "gu"], ["gb", "lianhua", "丐帮", "beggar", "临江渡南边的破庙里，丐帮帮主葛三碗有事相求", "ge"],
			["tm", "xingyu", "唐门", "tang", "峨眉后山北边的唐家堡，唐门卖暗器，也设机关阵", "tangqi"], ["kl", "hanfeng", "昆仑", "kunlun", "武当山西边的昆仑雪岭，聂寒川只问功夫", "nie"]]:
		if f.get(sq[0]) == 9:
			add.call("你与%s结下了死仇" % sq[2], true)
		elif Game.has(sq[1]):
			add.call("你学得了%s的武学" % sq[2], true)
		elif f.get("v_" + sq[3]):
			add.call(sq[4], false, sq[3], sq[0], sq[5])
	if f.get("bty_on"):
		var b: Array = bounty(int(f.get("bty_i", 0)))
		var got := _kills(b[0]) - int(f.get("bty_base", 0))
		add.call("悬赏：除掉「%s」（%d/%d），回青川镇找雷捕头领赏" % [Game.enemies[b[0]]["n"], mini(int(b[1]), got), int(b[1])], false, "town" if got >= int(b[1]) else "?" + str(b[0]), "bty", "lei" if got >= int(b[1]) else null)
	if int(f.get("ore", 0)) == 1:
		add.call("把寒潭玄铁带给青川镇的铁匠阿虎", false, "town", "ore", "hu")
	if not f.get("q_bandit") and not f.get("bandit"):
		q.push_front({"t": "和青川镇的人聊聊，打听断碑谷的消息", "d": false, "to": "town", "k": "talk", "at": "lei"})
	return q

## the nearest trace of 无面堂 still to be found
static func _trace_to() -> Array:
	var f := F()
	var ev: Array = S()["ev"]
	if not ("mask" in ev):
		if f.get("yu") and not f.get("reed"):
			return ["dock", "@reeds"]
		if str(f.get("dock", "")) == "q":
			return ["dock", "yu"]
		if not f.get("dock"):
			return ["dock", "yang"]
	if not ("letter" in ev) and str(f.get("temple", "")) != "enemy":
		return ["temple", "liao"]
	if not ("brand" in ev) and str(f.get("face", "")) != "joined":
		return ["firefly", "@grove" if f.get("q_grove") else "su"]
	return ["dock", null]

## who still holds a clue to 断碑谷
static func _clue_to() -> Array:
	if not ("map" in S()["clues"]) and not F().get("bandit"):
		return ["bamboo", "@zhao"]
	if not ("token" in S()["clues"]) and str(F().get("elder", "")) != "enemy":
		return ["mountain", "he"]
	return ["marsh", "liu"]

# ---- 淬炼 -----------------------------------------------------------------------------
## Step by step, for 精铁 and silver. It never fails, and 回炉 gives every bit of iron back.
static func _forge() -> Dictionary:
	var id := str(S()["eq"]["wep"])
	var lv := Gear.temper(id)
	var nm := Gear.title(id)
	var o := []
	var s := ""
	if lv >= Gear.TEMPER_MAX:
		s = "「%s」火候到顶了。我这炉子，再烧不出更好的了。" % nm
	else:
		var c := Gear.cost(lv + 1)
		s = ("把「%s」递过来。火候这东西，急不得，可也错不了。" if lv == 0 else "「%s」又亮了几分。还要接着淬么？") % nm
		if Gear.can_temper(id):
			var more := "，会心+2%" if lv + 1 in Gear.TEMPER_MARKS else ""
			o.append(_o("淬到 +%d（精铁 %d，%d 两）攻击+1%s" % [lv + 1, c[0], c[1], more], "temper", [["call", _temper.bind(id)]]))
		else:
			s = "「%s」要再淬一火，得精铁 %d、银 %d 两，眼下还差些。江湖上的强敌，还有试剑洞里的宝箱，都有精铁。" % [nm, c[0], c[1]]
	if lv > 0:
		o.append(_o("回炉重来（拿回精铁 %d）" % Gear.spent(lv), "temper", [["call", _untemper.bind(id)]]))
	o.append(_o("告辞"))
	return _n("铁匠阿虎", s + "\n（精铁 %d，银 %d 两）" % [Gear.iron(), int(S()["silver"])], o)

static func _temper(id: String) -> void:
	if not Gear.do_temper(id):
		return
	var lv := Gear.temper(id)
	Game.recalc()
	Game.look_changed.emit()
	Sfx.play("clang")
	var W = Game.world
	if W and W.hero:
		var at: Vector3 = W.hero.global_position
		var c := Game.col(Gear.TEMPER_COL[maxi(0, Gear.marks(lv) - 1)])
		Fx.burst(W, at + Vector3(0, 1.1, 0), 26, Color(1.0, 0.63, 0.25), 7.0, 0.6)
		if lv in Gear.TEMPER_MARKS:
			Fx.ring(W, at, 3.2, c, 0.5)
			Sfx.play("lvl")
	if lv in Gear.TEMPER_MARKS:
		Game.say("「%s」刃上泛起新的光：攻击 +1，会心 +2%%" % Gear.title(id))
	else:
		Game.say("「%s」淬成：攻击 +1" % Gear.title(id))
	Game.save_game()

static func _untemper(id: String) -> void:
	var n := Gear.undo(id)
	Game.recalc()
	Game.look_changed.emit()
	Sfx.play("clang")
	Game.say("「%s」回了炉，取回精铁 %d" % [str(Game.gear[id]["n"]), n])
	Game.save_game()

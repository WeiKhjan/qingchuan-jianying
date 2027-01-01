extends Node
## The dialogue tree, translated node by node from the web version's DLG table.
## A node is {n: speaker, t: text, o: [options]}; an option is
## {t: text, go: next node, f: action, c: condition}. Opening a node may change
## the state, exactly as it did in the original.

const Gear := preload("res://scripts/gear.gd")

## The two shops of 青川镇 have more goods than one list can hold: these are their shelves,
## each its own page ("shopHu:0" is the first). 3D: Story.SHELVES, the same.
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

func node(k: String):
	if ":" in k:
		return G.shelf_dlg(k)
	if k.begins_with("buy_"):
		return G.buy_it(k.substr(4))
	if k == "boon" or k.begins_with("qy_"):
		return Saga.node(k)
	var m := "d_" + k
	if has_method(m):
		var d = call(m)
		# a heroine is spoken to as one
		if d is Dictionary and d.has("t") and G.player_female():
			d["t"] = str(d["t"]).replace("好小子", "好丫头").replace("小子，", "丫头，")
		return d
	return null

var S: Dictionary:
	get: return G.S
var F: Dictionary:
	get: return G.S.f

func t(k: String) -> bool:
	return G.truthy(G.S.f.get(k))

func fight(o: Dictionary) -> void:
	G.W.start_fight(o)

func kill_all(kind: String, except := "") -> void:
	for e in G.W.EN:
		if not e.dead and not G.W.is_post(e) and ((kind != "" and e.k == kind) or (kind == "" and e.k != except)):
			e.hp = 0
			G.W.kill_enemy(e, true)

# ---- the story ---------------------------------------------------------------
func d_intro(): return {"n": "旁白", "t": "三年前的雪夜，师父浑身是血地回到草庐。他把半块青玉佩放进你掌心，只留下一句话：「断碑谷里的东西，绝不能落入恶人之手。」", "o": [{"t": "（握紧玉佩）", "go": "intro1"}]}
func d_intro1(): return {"n": "旁白", "t": "那一夜，大师兄沈断云也不见了。有人说他杀了师父，有人说他被戴鬼面的人掳走。三年来，你一直不知道该恨他，还是该找他。", "o": [{"t": "（总要问个明白）", "go": "origin"}]}

## 出身: where the hero trained before the master took him in. [title, art, 侠义, silver, salves, line]
const ORIGIN := {
	"武当": ["武当俗家弟子", "palm", 8, 0, 0, "你在武当山下的道观里长大，跟着道长们学过一路太极拳。师父常说，你出手总带着三分道门的圆柔。"],
	"少林": ["少林俗家弟子", "bell", 8, 0, 0, "你小时候在少林寺挑过三年水，偷学了一门金钟罩。师父笑你一身蛮力，却也由着你练。"],
	"峨眉": ["峨眉记名弟子", "fly", 5, 0, 0, "你幼年被峨眉派的女侠救过一命，她教了你一手梅花飞针，从此你袖里总藏着几枚针。"],
	"恒山": ["恒山俗家弟子", "chun", 8, 0, 0, "你自幼在恒山白云庵长大。师太们教你念经，也教你一手回春手。下山那天，师太只嘱咐一句：出手之前，先想着救人。"],
	"星宿": ["星宿派逃徒", "dupalm", -8, 0, 0, "你在西域星宿海边长大，个子小，心眼多。那里只教你一件事：寒星毒掌，要先打最强的那个。"],
	"血蝎教": ["血蝎教弃徒", "claw", -12, 0, 0, "你是在黑水泽的毒雾里长大的。逃出血蝎教那年，你只带走了一门噬血爪——和一身洗不掉的名声。"],
	"神箭山庄": ["神箭山庄猎户", "lianzhu", 4, 0, 0, "你是神箭山庄脚下的猎户之子，七岁开弓，十岁能射落飞雁。庄主看过你一箭，只说了一句：这孩子的眼睛，比手还稳。"],
	"无门无派": ["江湖散人", "", 0, 60, 1, "你没进过任何山门。跟着师父走南闯北，学得杂，也攒下了些盘缠和一瓶上好的金创药。"],
}

## Trying an origin on: the hero takes that sect's body and robe at once.
func pick_origin(k: String) -> void:
	S.origin = k
	G.W.rebuild_player()

## Keeping it: the sect's art, standing and purse.
func take_origin() -> void:
	var og: Array = ORIGIN[str(S.get("origin", "无门无派"))]
	if og[1] != "":
		G.learn(og[1])
	if int(og[2]) != 0:
		G.align(int(og[2]))
	S.silver += int(og[3])
	S.pot = mini(5, int(S.pot) + int(og[4]))
	G.sect_arm(str(S.get("origin", "")))       # the hunter sets out with the bow in hand, not the sword

func d_origin():
	var oo := []
	for ok in ORIGIN:
		var og: Array = ORIGIN[ok]
		oo.append({"t": og[0] + ("" if og[1] == "" else "（会「" + D.SK[og[1]].n + "」）"), "go": "origin2", "f": pick_origin.bind(ok), "ok": ok})
	return {"n": "旁白", "t": "拜入师父门下之前，你是什么出身？（出身决定你起步会的武学，也决定各门各派怎么看你。）", "o": oo}

func d_origin2(): return {"n": "旁白", "t": str(ORIGIN[str(S.get("origin", "无门无派"))][5]), "o": [{"t": "（往事如烟）", "go": "intro2", "f": take_origin}, {"t": "（换一个出身）", "go": "origin"}]}
func d_intro2(): return {"n": "旁白", "t": "如今你背剑下山，来到江湖人往来的青川镇。镇上的人，或许知道断碑谷的事。", "o": [{"t": "（踏入青川镇）", "f": func(): F.intro = 1; G.toast("靠近头顶有「！」的人物，点对话气泡交谈", 3.5)}]}

## 雷捕头's bounty board: [enemy kind, how many, silver, why]. One at a time.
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

static func kills(kind: String) -> int:
	return int(G.S.get("kc", {}).get(kind, 0))

func d_bounty():
	var i := int(F.get("bty_i", 0))
	var b: Array = bounty(i)
	var nm := str(D.ED[b[0]].n)
	if not t("bty_on"):
		return {"n": "雷捕头", "t": "镇上太平多了，可外头还不安生：%s。官府悬赏——除掉%d个「%s」，赏银%d两。" % [b[3], b[1], nm, b[2]], "o": [
			{"t": "揭榜", "f": func(): F.bty_on = 1; F.bty_base = kills(b[0]); G.toast("悬赏：除掉%d个「%s」" % [b[1], nm])},
			{"t": "改日再说"}]}
	var have := kills(b[0]) - int(F.get("bty_base", 0))
	if have >= int(b[1]):
		return {"n": "雷捕头", "t": "干得漂亮！%d个，一个不少。这是赏银。" % int(b[1]), "o": [{"t": "领赏", "f": func(): F.bty_on = 0; F.bty_i = i + 1; G.gain(int(b[2])); G.align(3)}]}
	return {"n": "雷捕头", "t": "「%s」还差 %d 个。小心行事。" % [nm, int(b[1]) - have]}

func d_lei():
	if F.get("bandit") == "fought" and not t("reward"):
		return {"n": "雷捕头", "t": "赵铁背的事已经传遍全镇了！这是官府的赏银，青川镇欠你一个人情。", "o": [{"t": "举手之劳", "f": func(): F.reward = 1; G.gain(50); G.align(5)}]}
	if F.get("bandit") == "joined":
		return {"n": "雷捕头", "t": "有人看见你跟山贼称兄道弟……哼，别让我抓住把柄。"}
	if t("reward"):
		return d_bounty()
	if t("q_bandit"):
		return {"n": "雷捕头", "t": "竹海就在镇子东边。山贼人多，别逞强，打不过就回茶馆歇歇。"}
	return {"n": "雷捕头", "t": "少侠面生。东边竹海有伙山贼，头目叫赵铁背，劫了好几趟商队。你若能摆平他，官府赏银五十两。", "o": [{"t": "包在我身上", "f": func(): F.q_bandit = 1; G.toast("新的江湖事：竹海山贼")}, {"t": "与我无关"}]}

func d_qian():
	return {"n": "钱掌柜", "t": "客官里面请！喝茶、住店，还是打听点江湖消息？", "o": [
		{"t": "住店歇息（气血内力全满）", "f": func(): G.heal_full(); G.toast("一觉醒来，神清气爽")},
		{"t": "打听消息", "go": "rumor"},
		{"t": "问问远一点的地方", "go": "rumor2"},
		{"t": "买一坛竹叶青（20两）", "c": func(): return t("q_wine") and not t("wine") and not G.has("arc"), "go": "wine"},
		{"t": "买金创药（15两，身上 " + str(S.pot) + "/5）", "c": func(): return S.pot < 5, "go": "salve"},
		{"t": "告辞"}]}

func d_salve():
	if S.pot >= 5:
		return {"n": "钱掌柜", "t": "客官身上的药够多啦，再多也揣不下。"}
	if S.silver >= 15:
		S.silver -= 15
		S.pot += 1
		A.sfx("coin")
		return {"n": "钱掌柜", "t": "上好的金创药，打架时用一剂，立时回一大口气血。（身上 " + str(S.pot) + "/5）", "o": [{"t": "再来一份", "c": func(): return S.pot < 5, "go": "salve"}, {"t": "够了"}]}
	return {"n": "钱掌柜", "t": "哎哟，银子不够啊客官。"}

func d_wine():
	if S.silver >= 20:
		S.silver -= 20
		F.wine = 1
		A.sfx("coin")
		return {"n": "钱掌柜", "t": "好嘞！竹叶青可是咱青川一绝，竹翁那老酒鬼最好这一口。"}
	return {"n": "钱掌柜", "t": "哎哟，银子不够啊客官。竹海的山贼身上倒是常有些碎银……"}

func d_rumor():
	var s: String
	if F.get("hall") == "done":
		s = "鬼哭崖的事，一夜之间传遍了江湖。客官，断碑谷那把刀……您打算怎么办？"
	elif t("shen"):
		s = "鬼哭崖？那地方在黑水泽南边，雾瘴后面。去过的人没有回来的——听说上崖的人，都要留下一张脸。"
	elif t("stele"):
		s = "要双玉合璧？那另外半块在谁手里……客官不妨查查那些戴鬼面的人：临江渡、少林寺、峨眉后山，最近都有他们的影子。"
	elif G.clue_n() >= 2:
		s = "看你这神色，是要去南边断碑谷了？那地方阴风阵阵，据说守碑的不是活人。多保重。"
	elif not t("q_wine") and not G.has("arc"):
		s = "竹海深处住着个竹翁，武功深不可测，就是嗜酒如命。另外——百年前有位铸剑师在南边断碑谷封了一把凶刀「断霜」，谷口有剑气封着。"
	else:
		s = "断碑谷的封印，据说要两件东西才破得开。山贼头子、武当派、血蝎教……怕是各自握着一样。东边竹海、北边武当山、西边黑水泽，你自己掂量。"
	return {"n": "钱掌柜", "t": s}

func d_hu():
	var shop := {"t": "看看兵器铠甲", "go": "shopHu"}
	var fire := {"t": "淬炼手上的兵器（精铁 %d）" % Gear.iron(), "go": "temper"}
	if int(F.get("ore", 0)) == 1:
		return {"n": "铁匠阿虎", "t": "这、这是寒潭玄铁！我打了半辈子铁，头一回见到真东西。少侠信得过我，我把它融进你的兵刃里——分文不取！", "o": [
			{"t": "有劳阿虎", "go": "huOre"}, fire, shop, {"t": "下次再说"}]}
	if S.sw >= 3:
		return {"n": "铁匠阿虎", "t": "这把剑我已经磨到头了，再磨就要断了。要不看看我新打的家伙？", "o": [fire, shop, {"t": "告辞"}]}
	var c: int = [30, 70, 120][S.sw]
	return {"n": "铁匠阿虎", "t": "叮叮当当——要打磨兵器？你这把剑还能再锋利些。", "o": [{"t": "打磨长剑（" + str(c) + "两，攻击+4）", "go": "hu2"}, fire, shop, {"t": "下次再说"}]}

## 淬炼: step by step, for 精铁 and silver. It never fails, and 回炉 gives every bit of iron back.
func d_temper():
	var id: String = S.eq.wep
	var lv := Gear.temper(id)
	var nm := Gear.title(id)
	var bag := "（精铁 %d，银 %d 两）" % [Gear.iron(), int(S.silver)]
	var o := []
	var s := ""
	if lv >= Gear.TEMPER_MAX:
		s = "「%s」火候到顶了。我这炉子，再烧不出更好的了。" % nm
	else:
		var c := Gear.cost(lv + 1)
		s = ("把「%s」递过来。火候这东西，急不得，可也错不了。" if lv == 0 else "「%s」又亮了几分。还要接着淬么？") % nm
		if not Gear.can_temper(id):
			s = "「%s」要再淬一火，得精铁 %d、银 %d 两，眼下还差些。江湖上的强敌，还有试剑洞里的宝箱，都有精铁。" % [nm, c[0], c[1]]
		var more := "，会心+2%" if lv + 1 in Gear.TEMPER_MARKS else ""
		o.append({"t": "淬到 +%d（精铁 %d，%d 两）攻击+1%s" % [lv + 1, c[0], c[1], more], "c": func(): return Gear.can_temper(id), "go": "temper", "f": func(): _temper(id)})
	if lv > 0:
		o.append({"t": "回炉重来（拿回精铁 %d）" % Gear.spent(lv), "go": "temper", "f": func(): _untemper(id)})
	o.append({"t": "告辞"})
	return {"n": "铁匠阿虎", "t": s + bag, "o": o}

func _temper(id: String) -> void:
	if not Gear.do_temper(id):
		return
	var lv := Gear.temper(id)
	A.sfx("clang")
	G.recalc()
	if G.W:
		G.W.rebuild_player()
		var c: int = Gear.TEMPER_COL[maxi(0, Gear.marks(lv) - 1)]
		G.W.burst(G.W.P.x, 1.1, G.W.P.z, 26, 0xffa040, 7, {"life": 0.6, "gr": -8, "up": 3})
		G.W.shake(0.2)
		if lv in Gear.TEMPER_MARKS:
			G.W.shock(G.W.P.x, G.W.P.z, 3.2, c, 0.5)
			A.sfx("lvl")
			G.U.flash(0.25)
			G.toast("「%s」刃上泛起新的光：攻击 +1，会心 +2%%" % Gear.title(id), 3)
		else:
			G.toast("「%s」淬成：攻击 +1" % Gear.title(id))
	G.save()

func _untemper(id: String) -> void:
	var n := Gear.undo(id)
	A.sfx("clang")
	G.recalc()
	if G.W:
		G.W.rebuild_player()
	G.toast("「%s」回了炉，取回精铁 %d" % [str(D.EQ[id].n), n])
	G.save()

func d_huOre():
	F.ore = 2
	S.atk += 8
	A.sfx("coin")
	G.U.flash(0.3)
	G.toast("寒潭玄铁入刃：攻击 +8")
	return {"n": "铁匠阿虎", "t": "（炉火一下子窜得老高，玄铁在锤下发出龙吟般的声响）成了！这刃口，削铁如泥。（攻击 +8）"}

func d_shopHu(): return G.shelves_dlg("shopHu", "铁匠阿虎", SHELVES.shopHu, "寒铁剑、玄铁软甲、护心镜，都是我亲手打的。买了当场给你换上！")

# ---- 神箭山庄: 岳惊弦, by the practice ground in 青川镇 ---------------------------------
## what he asks for the first lesson: nothing of the upright, double of the wicked
func yue_price() -> int:
	return 0 if S.al >= 25 else (160 if S.al <= -25 else 80)

func d_yue():
	var N := "神箭山庄庄主 岳惊弦"
	if not G.has("lianzhu"):
		var price := yue_price()
		var tt := "（背弓的中年人正在给弓上弦）想学箭？八十两学费，一张桑木弓算我送的。"
		if price == 0:
			tt = "（背弓的中年人打量你片刻）名声走在你前头了。神箭山庄的箭，教给站得直的人，不收钱。"
		elif price == 160:
			tt = "（背弓的中年人眯起眼）我的箭不教恶人。……除非你出得起一百六十两，让我少看你两眼。"
		return {"n": N, "t": tt, "o": [
			{"t": "请庄主指点" if price == 0 else "付" + str(price) + "两", "c": func(): return S.silver >= price, "go": "yueLearn", "f": func():
				S.silver -= price
				if price > 0:
					A.sfx("coin")},
			{"t": "告辞"}]}
	if G.sect_ready("神箭山庄"):
		return {"n": N, "t": str(D.LESSON.chuanyun), "o": [{"t": "拜谢师父", "go": "yue", "f": func(): G.learn("chuanyun"); G.give_item("w19"); G.align(2)}]}
	if G.has("chuanyun"):
		return {"n": N, "t": "箭离了弦，就不归你管了。所以松手之前，把该想的都想完。"}
	return {"n": N, "t": "箭是直的，路是弯的。修为到了六级，再来找我。"}

func d_yueLearn():
	G.learn("lianzhu")
	G.give_item("w17")
	return {"n": "神箭山庄庄主 岳惊弦", "t": "弓给你了。记住：先看清，再松手。"}

func d_xiu():
	F.xiu = 1
	return {"n": "绣娘阿秀", "t": "客官，做身新衣裳吧？行走江湖，人靠衣装。我这儿的头巾发冠，也都是镇上独一份。", "o": [{"t": "看看衣裳头饰", "go": "shopXiu"}, {"t": "告辞"}]}

func d_shopXiu(): return G.shelves_dlg("shopXiu", "绣娘阿秀", SHELVES.shopXiu, "新到的料子，穿上精神！看中哪件，阿秀替你换上。")

func d_hu2():
	var c: int = [30, 70, 120][S.sw]
	if S.silver < c:
		return {"n": "铁匠阿虎", "t": "银子不够，先去攒点吧。"}
	S.silver -= c
	S.sw += 1
	S.atk += 4
	A.sfx("coin")
	G.U.flash(0.3)
	return {"n": "铁匠阿虎", "t": "好了！刃口亮得能照见人影，试试手感。（攻击 +4）"}

func d_jinglan():
	var N := "恒山派 静岚师太"
	if S.al <= -30:
		return {"n": N, "t": "（师太看了你一眼，合十后退一步）施主身上杀气太重。恒山的法门是救人的，不能交到这样的手里。请回吧。"}
	if not t("hs"):
		return {"n": N, "t": "（一位灰袍师太正为受伤的船夫敷药）江上水寇作乱，伤者一天比一天多，贫尼带来的药材快用完了。少侠若肯捐些银两买药，恒山派愿以本门疗伤法门相赠。", "o": [
			{"t": "捐三十两买药", "c": func(): return S.silver >= 30, "f": func(): S.silver -= 30; F.hs = 1; G.align(5); G.learn("chun"), "go": "jinglan"},
			{"t": "下次再说"}]}
	if not t("hs2") and (t("reed") or S.lv >= 7):
		return {"n": N, "t": ("芦苇荡的祸根除了，渡口终于能睡个安稳觉。" if t("reed") else "你的根基扎实多了。") + "恒山还有一门护身功夫「金莲护法」，能护住心脉、壮你气力。今日一并传给你。", "o": [{"t": "多谢师太", "f": func(): F.hs2 = 1; G.align(3); G.learn("lian")}]}
	if not t("hs2"):
		return {"n": N, "t": "回春手要常用，心要静。等你修为到了七重，或除去芦苇荡里那伙祸根，贫尼还有一门护身功夫相授。"}
	return {"n": N, "t": "救人一命，胜造七级浮屠。少侠多保重。"}

func d_lansha():
	var N := "星宿派 蓝砂"
	if S.al >= 40:
		return {"n": N, "t": "哟，名门正派的大侠？星宿派的毒可脏了你的手。走开走开。"}
	if not t("xx"):
		return {"n": N, "t": "（一个披着星纹斗篷的少年正往竹筒里装青色的毒砂）看什么看？想学毒？星宿派的规矩，拿银子说话：八十两，教你一路毒掌。", "o": [
			{"t": "付八十两", "c": func(): return S.silver >= 80, "f": func(): S.silver -= 80; F.xx = 1; G.align(-6); G.learn("dupalm"), "go": "lansha"},
			{"t": "不感兴趣"}]}
	if not t("xx2") and S.lv >= 7:
		return {"n": N, "t": "嘿，你这身修为配得上星宿派的好东西了。这一招「星砂毒雾」，撒出去一大片，谁进来谁倒霉。拿去，别说是我教的。", "o": [{"t": "收下", "f": func(): F.xx2 = 1; G.align(-4); G.learn("duwu")}]}
	if not t("xx2"):
		return {"n": N, "t": "毒掌练熟了吗？等你修为到七重再来找我，我还有更毒的。"}
	return {"n": N, "t": "毒用得好，比刀剑还干净。嘿嘿。"}

func d_dou():
	if F.get("dou") == "kind":
		return {"n": "小乞丐豆子", "t": "大哥哥是好人！我长大了也要当大侠。"}
	if F.get("dou") == "mean":
		return {"n": "小乞丐豆子", "t": "（豆子远远躲开了你）"}
	return {"n": "小乞丐豆子", "t": "大哥哥……赏口饭吃吧，我两天没吃东西了。", "o": [
		{"t": "给他十两银子", "c": func(): return S.silver >= 10, "f": func(): S.silver -= 10; F.dou = "kind"; G.align(6), "go": "dou2"},
		{"t": "一脚踢开", "f": func(): F.dou = "mean"; G.align(-6)},
		{"t": "走开"}]}

func d_dou2(): return {"n": "小乞丐豆子", "t": "谢谢大哥哥！偷偷告诉你：我听见黑水泽的蝎教徒说，要用「蝎王毒」去破断碑谷的封印……"}

func d_zhu():
	if G.has("arc"):
		return {"n": "竹翁", "t": "月弧剑讲究一个「圆」字。剑意不断，招式便无穷。去吧。"}
	if t("wine"):
		return {"n": "竹翁", "t": "这香味……竹叶青！好小子，懂事。老朽便传你一招「月弧剑」，剑气如新月，可斩十步之外。", "o": [{"t": "谢前辈！", "f": func(): F.wine = 0; G.learn("arc")}]}
	return {"n": "竹翁", "t": "竹海风大，老朽只惦记镇上茶馆的竹叶青。谁给我带一坛来，我便教他一手。", "o": [{"t": "晚辈这就去买", "f": func(): F.q_wine = 1}, {"t": "告辞"}]}

func d_zhao():
	return {"n": "赵铁背", "t": "（一个背缠铁片的光膀大汉拦住去路）小子，敢闯我铁背狼的地盘？要么留下买路钱，要么……入伙跟老子吃香喝辣！", "o": [
		{"t": "拔剑！", "f": func(): fight({"ks": ["zhao", "bandit", "bandit"], "x": 18, "z": -10, "onClear": "zhaoWin"})},
		{"t": "入伙（邪）", "go": "zhaoJoin"},
		{"t": "先告辞"}]}

func d_zhaoJoin():
	F.bandit = "joined"
	G.align(-15)
	G.gain(80)
	G.clue("map")
	kill_all("", "zhao")
	G.give_item("h4")
	return {"n": "赵铁背", "t": "哈哈，痛快！这是你那份，这顶黑纱斗笠也送你，咱山寨的人都戴。还有这半张图，据说画的是断碑谷，老子看不懂，你拿去！"}

func d_zhaoWin():
	return {"n": "赵铁背", "t": "（赵铁背单膝跪地）好……好功夫！少侠饶命！", "o": [
		{"t": "饶他一命", "f": func(): F.bandit = "fought"; G.align(10); G.clue("map"); G.give_item("w3"), "go": "zhaoSpare"},
		{"t": "斩草除根（邪）", "f": func(): F.bandit = "fought"; F.zhaoDead = 1; G.align(-10); G.gain(60); G.clue("map"); G.give_item("w3"), "go": "zhaoKill"}]}

func d_zhaoSpare(): return {"n": "赵铁背", "t": "多谢不杀之恩！这半张断碑谷地图你拿去，这把鬼头刀也给你。我这就散了兄弟们，回乡种地去。"}
func d_zhaoKill(): return {"n": "旁白", "t": "你从他怀里搜出六十两银子和半张地图，又捡起他那把鬼头刀。竹海的风，好像冷了几分。"}
func d_zhaoN(): return {"n": "赵铁背", "t": "兄弟！有空常来喝酒。山下那些捕快要是找你麻烦，报我名号！"}
func d_dis(): return {"n": "武当弟子", "t": "师兄弟们都服你了！" if F.get("spar") == 2 else "师父在庭中等候有缘人。"}

func d_he():
	if S.al <= -25 and not t("elder") and (not G.has("palm") or G.origin_owes("武当")):
		return {"n": "鹤松真人", "t": "你身上邪气冲天，竟敢踏入武当派！弟子们，拿下此人！", "o": [{"t": "来得好！", "f": func(): fight({"ks": ["he", "disciple", "disciple"], "x": 0, "z": -18, "onClear": "heEvil", "hide": ["he"]})}]}
	var mine: bool = G.origin_owes("武当")
	var z = null if mine else G.sect_lesson("武当", "he")
	if z:
		return z
	if G.has("palm") and not mine:
		return {"n": "鹤松真人", "t": "太极拳以柔克刚，四两拨千斤。敌越猛，你越静。血蝎教觊觎断霜已久，你要当心。"}
	if F.get("spar") == 2 and mine:
		return {"n": "鹤松真人", "t": "好，山下的道观没有白教你。太极拳你已经会了，为师不再啰嗦——这枚真武令你拿着，凭它可以解开断碑谷的一重封印。这件道袍，也是你该穿的。", "o": [{"t": "弟子谨记", "f": func(): F.heZ = 1; G.clue("token"); G.align(10); G.give_item("b3"); G.gain(40)}]}
	if F.get("spar") == 2:
		return {"n": "鹤松真人", "t": "好！剑走轻灵，心存正气。这一路「太极拳」你且记好：云手牵引，揽雀尾一推，借他的力打他。还有这枚真武令，凭它可以解开断碑谷的一重封印。", "o": [{"t": "弟子谨记", "f": func(): G.learn("palm"); G.clue("token"); G.align(10); G.give_item("b3")}]}
	if F.get("spar") == 1:
		return {"n": "鹤松真人", "t": "试炼尚未结束，打起精神来。"}
	return {"n": "鹤松真人", "t": "年轻人，你的剑意里有你师父的影子。断碑谷的凶刀「断霜」，血蝎教一直在打主意。若你能过我门下三名弟子的试炼，我便传你本门绝学。", "o": [
		{"t": "愿受试炼", "f": func(): F.spar = 1; fight({"ks": ["disciple", "disciple", "disciple"], "x": 0, "z": -17, "spar": true, "hide": ["d1", "d2"], "onClear": "sparWin", "onFail": "sparFail"})},
		{"t": "改日再来"}]}

func d_sparWin():
	F.spar = 2
	return d_he()

func d_sparFail():
	F.spar = 0
	return {"n": "鹤松真人", "t": "点到为止。根基尚浅，回去再练练，随时可以再来。"}

func d_heEvil():
	F.elder = "enemy"
	G.clue("token")
	G.align(-10)
	G.give_item("b3")
	return {"n": "鹤松真人", "t": "罢了……真武令在此。断碑谷的封印，终究要被你们这些人打开吗……"}

func d_liu():
	var z = G.sect_lesson("血蝎教", "liu")
	if z:
		return z
	if F.get("cult") == "joined":
		return {"n": "柳青萝", "t": "断霜就在断碑谷。教主在等你的好消息，别让他失望。"}
	return {"n": "柳青萝", "t": "哟，好俊的少侠。血蝎教求才若渴，你若肯入教，我便传你「噬血爪」——以敌之血，养己之身。", "o": [
		{"t": "入教（邪）", "f": func(): F.cult = "joined"; G.align(-20); G.learn("claw"); G.clue("poison"); G.give_item("b4"); G.give_item("w16"); kill_all("cultist"), "go": "liuJoin"},
		{"t": "邪魔歪道，看剑！", "f": func(): fight({"ks": ["liu", "cultist", "cultist"], "x": -16, "z": -8, "onClear": "liuWin", "hide": ["liu"]})},
		{"t": "告辞"}]}

func d_liuJoin(): return {"n": "柳青萝", "t": "乖。这瓶「蝎王毒」能腐蚀断碑谷的剑气封印。教主要你替他取回断霜。"}

func d_liuWin():
	F.cult = "fought"
	G.clue("poison")
	G.align(10)
	G.give_item("a3")
	G.give_item("w16")
	return {"n": "旁白", "t": "柳青萝踉跄退入毒雾，只留下一句「你会后悔的」。一只青瓷小瓶滚到你脚边——是蝎王毒，旁边还有一条染血的剑穗。"}

func d_rumor2(): return {"n": "钱掌柜", "t": "竹海再往东是临江渡，长缨镖局和怒涛刀堂在那儿隔街对峙，一个使枪一个使刀。武当山东边翻过去就是少林寺，方丈了尘最讲规矩。黑水泽往西是峨眉后山，峨眉派的女侠夜里提灯巡山。最近这几处，都有人看见戴鬼面的黑衣人——江湖上叫他们「无面堂」。再往远处说：少林寺东边是华山论剑台，临江渡南边的破庙住着丐帮，峨眉后山往北是唐家堡，武当山西边是昆仑雪岭——四家各有各的脾气，名声好坏，待你可不一样。"}

func d_yang():
	var z = G.sect_lesson("杨家枪", "yang")
	if z:
		return z
	if F.get("dock") == "yang" and t("yangZ"):
		return {"n": "杨红缨", "t": "刀堂那伙人散了，镖局总算能走水路了。杨家枪讲究一个「狠」字，回马一枪，最要命。"}
	if t("reed") and not t("yangZ"):
		return {"n": "杨红缨", "t": "镖找回来了！原来是无面堂在背后挑拨……我错怪霍沉舟了。杨家枪不外传，但你帮了镖局，这一路「回马枪」，还有这杆梨花枪，你收下。", "o": [{"t": "多谢杨镖头", "go": "yangZ"}]}
	if t("yangZ"):
		return {"n": "杨红缨", "t": "镖局上下都记着你的情。走镖路过青川，我请你喝酒。"}
	if F.get("dock") == "q":
		return {"n": "杨红缨", "t": "你说要查清楚？好，我等你三天。码头上的老鱼眼睛最尖，夜里江上的事都瞒不过他。"}
	return {"n": "杨红缨", "t": "（一位红缨女将横枪立在镖局门前）上月我押的一趟镖在江边被劫，船上的人都说，劫镖的拿着大刀——除了对面怒涛刀堂，还有谁？", "o": [
		{"t": "先别动手，我去查个清楚", "f": func(): F.dock = "q"; G.toast("新的江湖事：临江渡劫镖案")},
		{"t": "替你讨个公道（与刀堂为敌）", "f": func(): fight({"ks": ["huo", "saber", "saber"], "x": 14, "z": 0, "hide": ["huo"], "onClear": "huoBeat"})},
		{"t": "告辞"}]}

func d_huoBeat():
	F.dock = "yang"
	G.align(-8)
	return {"n": "杨红缨", "t": "好！霍沉舟服软了，刀堂的人连夜撤出了渡口。这份情，长缨镖局记下了。", "o": [{"t": "举手之劳", "go": "yangZ"}]}

func d_yangZ():
	if not t("yangZ"):
		F.yangZ = 1
		F.zc_spear = 1
		G.learn("star")
		G.give_item("w9")
		G.gain(40)
		G.toast("获得杨家枪真传：使枪时武学威力提升", 3)
	return {"n": "杨红缨", "t": "回马枪的诀窍在腰：佯败转身，枪随身走，最后一刺要把全身的力都送出去。"}

func d_huo():
	var z = G.sect_lesson("怒涛刀堂", "huo")
	if z:
		return z
	if F.get("dock") == "huo" and t("huoZ"):
		return {"n": "霍沉舟", "t": "渡口如今是刀堂说了算。春秋刀法大开大合，力劈华山那一刀，你要用整个身子去砍。"}
	if t("reed") and not t("huoZ"):
		return {"n": "霍沉舟", "t": "哼，原来是无面堂想让我们两家拼个你死我活。老霍我欠你一个人情——这招「力劈华山」，还有这把偃月刀，拿去！", "o": [{"t": "多谢霍堂主", "go": "huoZ"}]}
	if t("huoZ"):
		return {"n": "霍沉舟", "t": "有空来刀堂坐坐，喝碗烈酒，比比刀。"}
	if F.get("dock") == "q":
		return {"n": "霍沉舟", "t": "查？查到了算你本事。老霍我行得正，不怕查。"}
	return {"n": "霍沉舟", "t": "（一个铁塔般的汉子扛着偃月刀）姓杨的丫头又在外面胡说八道？我刀堂的人上月根本没出过门！谁敢冤枉老子，先问问我手里的刀。", "o": [
		{"t": "先别动手，我去查个清楚", "f": func(): F.dock = "q"; G.toast("新的江湖事：临江渡劫镖案")},
		{"t": "替刀堂出头（与镖局为敌）", "f": func(): fight({"ks": ["yang", "escort", "escort"], "x": -16, "z": 0, "hide": ["yang"], "onClear": "yangBeat"})},
		{"t": "告辞"}]}

func d_yangBeat():
	F.dock = "huo"
	G.align(-8)
	return {"n": "霍沉舟", "t": "哈哈，长缨镖局的招牌摘了！兄弟，你够意思。", "o": [{"t": "好说", "go": "huoZ"}]}

func d_huoZ():
	if not t("huoZ"):
		F.huoZ = 1
		F.zc_glaive = 1
		G.learn("tide")
		G.give_item("w7")
		G.gain(40)
		G.toast("获得春秋刀法真传：使大刀时武学威力提升", 3)
	return {"n": "霍沉舟", "t": "力劈华山，讲究一个「沉」：刀举过顶，人跟刀一起落地，地都要给它劈开。"}

func d_yu():
	if t("reed"):
		return {"n": "老鱼", "t": "芦苇荡清净了，鱼也回来了。年轻人，江湖险恶，多留个心眼。"}
	if t("yu"):
		return {"n": "老鱼", "t": "东边那片芦苇荡，就是鬼面人藏镖的地方。小心，他们人不少。"}
	if not t("dock"):
		return {"n": "老鱼", "t": "（老渔翁慢悠悠地收着网）两家吵了一个月了，吵吧，吵吧……"}
	return {"n": "老鱼", "t": "劫镖那晚我在江上下网。拿大刀的是不假，可那些人脸上都戴着白瓷鬼面——刀堂的汉子，哪有这么讲究？他们把箱子拖进了东边的芦苇荡。", "o": [{"t": "多谢老丈", "f": func(): F.yu = 1; G.toast("去东边芦苇荡看看", 2.6)}]}

func d_reeds(): return {"n": "鬼面人", "t": "（芦苇丛里站起一个戴白瓷面具的人，身后几个水匪抽出了刀）多管闲事的人，向来活不长。", "o": [{"t": "看招！", "f": func(): fight({"ks": ["guimian", "pirate", "pirate"], "x": 22, "z": 10, "onClear": "reedWin"})}]}

func d_reedWin():
	F.reed = 1
	G.align(8)
	G.evid("mask")
	G.give_item("h6")
	G.gain(60)
	return {"n": "旁白", "t": "鬼面人的面具碎成两半，人却借着芦苇遁入了江中。镖箱就在芦苇深处，箱底压着一顶束发金箍。你捡起碎面具，发现内侧刻着一个小小的「沈」字。"}

func d_sun(): return G.shop_dlg("孙掌柜", ["w6", "w22", "w8", "w23", "b5", "h5", "a13"], "刀枪剑戟，镖局刀堂用剩的好货都在我这儿，公道价！")

func d_liao():
	if S.al <= -30 and not t("atone") and not t("temple"):
		return {"n": "了尘", "t": "阿弥陀佛。施主身上杀气太重，少林不留。若诚心悔过，可捐香火百两，老衲为你诵经化解。", "o": [
			{"t": "捐香火（100两，侠义 +20）", "c": func(): return S.silver >= 100, "f": func(): S.silver -= 100; F.atone = 1; G.align(20), "go": "liao"},
			{"t": "老和尚，让开！（与少林为敌）", "f": func(): fight({"ks": ["liaochen", "monk", "monk"], "x": 0, "z": -10, "hide": ["liao", "jing", "shami"], "onClear": "liaoEvil"})},
			{"t": "告辞"}]}
	var z = G.sect_lesson("少林", "liao")
	if z:
		return z
	if F.get("temple") == "done":
		return {"n": "了尘", "t": "金钟罩，练的是一口气。气沉丹田，刀枪不入——可人心，是罩不住的。施主多保重。"}
	if F.get("temple") == "trial":
		return {"n": "了尘", "t": "铜人阵已开，施主请。", "o": [{"t": "入阵", "go": "bronze"}, {"t": "稍后"}]}
	return {"n": "了尘", "t": "阿弥陀佛。施主腰间那半块玉佩……你是他的弟子？你师父三年前来过少林，留下一封信，说若有一日他的弟子寻来，须先过铜人阵，才能交给他。", "o": [
		{"t": "愿闯铜人阵", "f": func(): F.temple = "trial", "go": "bronze"}, {"t": "改日再来", "f": func(): F.temple = "trial"}]}

func d_bronze(): return {"n": "了尘", "t": "三尊铜人，刀枪不入。破阵不在力大，在于寻隙。", "o": [{"t": "请！", "f": func(): fight({"ks": ["bronze", "bronze", "bronze"], "x": 0, "z": -2, "spar": true, "onClear": "bellWin", "onFail": "bellFail"})}, {"t": "稍后"}]}
func d_bellFail(): return {"n": "了尘", "t": "善哉。施主根基未稳，回去歇歇，铜人阵随时为你而开。"}

func d_bellWin():
	F.temple = "done"
	F.zc_staff = 1
	G.align(5)
	G.learn("bell")
	G.give_item("w11")
	G.evid("letter")
	G.toast("获得少林棍法真传：使棍时武学威力提升", 3)
	return {"n": "了尘", "t": "好！铜人阵已破。这一门「金钟罩」，老衲传你防身。这根镔铁棍，也随你下山。至于你师父的信——", "o": [{"t": "（展开信）", "go": "letter"}]}

func d_letter(): return {"n": "师父的遗信", "t": "「了尘吾兄：断云此子，本性不坏。无面堂掳了他的亲妹，逼他为他们做事。若我遭不测，莫信江湖传言。我已将断霜封印的半枚钥匙留给小徒——求兄照看他们兄弟二人。」"}

func d_liaoEvil():
	F.temple = "enemy"
	G.align(-10)
	G.learn("bell")
	G.give_item("w11")
	G.evid("letter")
	return {"n": "旁白", "t": "了尘盘膝坐倒，合十不语。他袖中滑出一封泛黄的信，封皮上是你师父的字迹。"}

func d_jing(): return G.shop_dlg("知客僧净心", ["w10", "w24", "b6", "a4", "a11"], "阿弥陀佛，这些是寺里的旧物，结个善缘。")
func d_shami(): return {"n": "小沙弥", "t": "你、你把铜人阵都破了！我练了三年，连第一尊都打不过……" if F.get("temple") == "done" else "嘘——方丈在殿里打坐。听说后山的铜人阵，十个人里有九个是被抬出来的。"}

func d_su():
	if F.get("face") == "joined":
		return {"n": "苏晚萤", "t": "你身上有无面堂的味道。峨眉不与此等人说话，请回。"}
	if t("grove") and not t("suZ"):
		return {"n": "苏晚萤", "t": "小蝶平安回来了，峨眉欠你一条命。本门「梅花飞针」从不传外人——今天破例。这对流萤剑，也一并给你。", "o": [{"t": "多谢苏掌门", "f": func(): F.suZ = 1; F.zc_twin = 1; G.learn("fly"); G.give_item("w13"); G.align(5); G.toast("获得峨眉双剑真传：使双剑时武学威力提升", 3)}]}
	var z = G.sect_lesson("峨眉", "su")
	if z:
		return z
	if t("suZ"):
		return {"n": "苏晚萤", "t": "飞针要快，更要准。心静了，针自然就认得路。"}
	return {"n": "苏晚萤", "t": "（一位白衣女子提着灯，眉间满是焦急）我的弟子小蝶昨夜被戴鬼面的人掳走了，就在东边那圈石阵里。我要守山门走不开……少侠可否援手？", "o": [{"t": "交给我", "f": func(): F.q_grove = 1; G.toast("新的江湖事：救出小蝶", 2.6)}, {"t": "告辞"}]}

func d_grove(): return {"n": "鬼面", "t": "（石阵中央，鬼面人把一个小姑娘按在身后）又是你？堂主说过，有本事的人，要么收，要么杀。你选。", "o": [
	{"t": "放了她！", "f": func(): fight({"ks": ["guimian", "assassin", "assassin"], "x": 14, "z": 14, "onClear": "groveWin"})},
	{"t": "加入无面堂（邪）", "go": "faceJoin"}, {"t": "（暂且退下）"}]}

func d_faceJoin():
	F.face = "joined"
	G.align(-15)
	G.evid("brand")
	G.give_item("a5")
	kill_all("assassin")
	return {"n": "鬼面", "t": "识时务。这块无面铁牌你收好，凭它可以见堂主。堂主……你也认识。"}

func d_groveWin():
	F.grove = 1
	G.align(10)
	G.evid("brand")
	G.give_item("a5")
	return {"n": "旁白", "t": "鬼面倒在石阵中，再也站不起来。小蝶扑进夜色里，朝山门跑去。鬼面怀中掉出一块铁牌，背面刻着一个「沈」字——和芦苇荡那张碎面具上的一样。"}

func d_aluo(): return G.shop_dlg("阿萝", ["w12", "w25", "b7", "h11", "a6"], "峨眉山上的东西，轻巧好用，看看吧。")
func d_die(): return {"n": "小蝶", "t": "谢谢你救了我！那个鬼面人一直在说什么「堂主要拿断霜去换人」……换谁呀？"}

func d_shen():
	var kin: bool = F.get("face") == "joined" or S.al <= -20
	var o: Array
	if kin:
		o = [{"t": "跟师兄走（邪）", "f": func(): F.shen = "ally"; G.align(-10); G.toast("你与沈断云结盟", 2.6), "go": "shenAlly"},
			{"t": "先问清楚：师父是不是你杀的？", "go": "shen2"}]
	else:
		o = [{"t": "师父是不是你杀的？", "go": "shen2"}, {"t": "废话少说，拔剑！", "go": "shenFight"}]
	return {"n": "沈断云", "t": "（镇口的老槐树下，一个戴半张鬼面的青年转过身来，正是三年不见的大师兄）师弟，你长大了。你查到的东西，我都知道。" + ("无面堂缺一个敢拿断霜的人——跟我走。" if kin else "把玉佩给我，断霜谷里的东西，我必须拿到。"), "o": o}

func d_shen2():
	var hl: bool = S.ev.has("letter")
	return {"n": "沈断云", "t": "（他沉默了很久）是我带路……但下手的是堂主。他们抓了阿蘅，我没得选。断霜是唯一能换她回来的东西。" + ("" if hl else "你不会信的，我知道。"), "o": [
		{"t": "师父的信里说，你本性不坏。放下刀，我们一起救阿蘅。" if hl else "我信不信不重要，师父的玉佩不会给你。", "go": "shenFight"},
		{"t": "（拔剑）", "go": "shenFight"}]}

func d_shenFight(): return {"n": "沈断云", "t": "那就让师兄看看，这三年你学了些什么！", "o": [{"t": "来吧！", "f": func(): fight({"ks": ["shen", "assassin", "assassin"], "x": 0, "z": 21, "onClear": "shenWin"})}]}
func d_shenAlly(): return {"n": "沈断云", "t": "好师弟。断碑谷的碑心要双玉合璧，我那半块在堂主阎无相手里——他从来信不过我。黑水泽南边的鬼哭崖，就是无面堂总舵。我们一起上崖送他上路，救出阿蘅，再取断霜。到那时，无面堂就是我们兄弟的。", "o": [
	{"t": "走", "f": func(): G.toast("新的去处：穿过黑水泽，南下鬼哭崖", 3)}]}

func d_shenWin(): return {"n": "沈断云", "t": "（他单膝跪地，半张鬼面碎落）……你赢了。动手吧，我欠师父一条命。", "o": [
	{"t": "饶他，一起救阿蘅", "f": func(): F.shen = "spared"; G.align(15), "go": "shenSpare"},
	{"t": "替师父清理门户", "f": func(): F.shen = "killed"; G.align(-5); G.give_item("w14"), "go": "shenKill"}]}

func d_shenSpare(): return {"n": "沈断云", "t": "（他苦笑着摊开空空的手掌）师父给我的那半块玉佩，三年前就被堂主阎无相收走了，连同阿蘅，都押在黑水泽南边的鬼哭崖——无面堂的总舵。双玉合璧，封印才能重铸。师弟，我先去探路……鬼哭崖上见。", "o": [
	{"t": "鬼哭崖见", "f": func(): G.toast("新的去处：穿过黑水泽，南下鬼哭崖", 3)}]}
func d_shenKill(): return {"n": "旁白", "t": "沈断云倒在老槐树下，手里还攥着一柄细长的剑。剑脊上刻着两个字：断云。他怀里没有玉佩，只有一张染血的地图——黑水泽以南，鬼哭崖——和半句没写完的话：「阿蘅，哥哥对不起……」你分不清，心里那一下抽痛，是恨还是别的什么。", "o": [
	{"t": "（收起地图）", "f": func(): G.toast("新的去处：穿过黑水泽，南下鬼哭崖", 3)}]}

## The stele needs both halves of the jade: the first visit sends the hero after 无面堂,
## and it only opens once 阎无相 has fallen on 鬼哭崖.
func d_jian():
	if t("dusk") and F.get("hall") != "done":
		if not t("duskS"):
			F.duskS = 1
			return {"n": "旁白", "t": "夕阳沉下去的那一刻，碑面上「双玉合璧」八个字一个接一个暗了。夜色里封印最弱——只凭师父留下的半块玉佩，也推得开碑心。", "o": [{"t": "（上前）", "go": "jianpo"}]}
		return d_jianpo()
	if F.get("hall") != "done":
		if t("shen"):
			F.stele = 1
			return {"n": "旁白", "t": "巨碑纹丝不动，断霜的寒光隔着石头一明一暗。碑心要双玉合璧——另外半块玉佩，还在鬼哭崖。"}
		if t("stele"):
			return {"n": "旁白", "t": "碑面上的八个字冷冷地对着你：「双玉合璧，方启碑心」。另外半块玉佩的下落，得从无面堂查起。"}
		return {"n": "旁白", "t": "谷心的巨碑上，断霜的寒光隔着石头透出来。你破开了外层的剑气，碑面却又浮出八个字：「双玉合璧，方启碑心」。你掏出师父留下的玉佩——只有半块。", "o": [{"t": "（另外半块在谁手里？）", "go": "stele2"}]}
	return d_jianpo()

func d_stele2():
	F.stele = 1
	G.toast("新的江湖事：追查无面堂", 3)
	return {"n": "旁白", "t": "碑前的泥地上有新鲜的脚印，还有一小片碎裂的白瓷——戴鬼面的人比你先到过，同样无功而返。他们手里，一定有另外半块玉佩的线索。临江渡、少林寺、峨眉后山，都有人见过他们。"}

func d_jianpo(): return {"n": "剑魄", "t": "（残碑之间，一缕剑意凝成人形，目光寒如霜雪）百年了……又一个为断霜而来的人。拔剑吧，让我看看你配不配。", "o": [{"t": "请赐教！", "f": func(): fight({"ks": ["jianpo"], "x": 0, "z": 8, "onClear": "jianWin"})}, {"t": "（暂且退下）"}]}

# ---- 鬼哭崖 -------------------------------------------------------------------
func d_zuoshi():
	return {"n": "阴九", "t": "（山道中段，一个戴黑瓷面具的高个子拄着双刀拦在路中）堂主有令：上崖的人，先留下一张脸。" + ("……沈断云带来的人？他的人，一样要验。" if F.get("shen") == "ally" else ""), "o": [
		{"t": "让开！", "f": func(): fight({"ks": ["zuoshi", "assassin", "assassin"], "x": -4.5, "z": -1, "onClear": "zuoshiWin", "hide": ["zuoshi"]})},
		{"t": "（暂且退下）"}]}

func d_zuoshiWin():
	F.zuoshi = 1
	G.gain(60)
	return {"n": "旁白", "t": "左使的面具裂成两半，底下是一张被烙去了五官的脸。无面堂的人，原来都是这样被「留下」的。崖顶的石殿里，亮着一盏灯。"}

func d_wuxiang():
	return {"n": "阎无相", "t": "（石殿前，一个没戴面具的中年人负手望着云海。那张脸，和师父竟有三分相像）你来了。你师父没提过吧——他有个不成器的师弟。断霜是我们师兄弟一同寻到的：他要封，我要用。三年前那一夜，他到死都攥着那半块玉佩。", "o": [
		{"t": "是你杀了师父。", "go": "wuxiang2"}, {"t": "（暂且退下）"}]}

func d_wuxiang2():
	var t2 := "断云那孩子倒是孝顺，为了妹妹什么都肯做。可惜他不知道，我从没打算放人。"
	if F.get("shen") == "killed":
		t2 = "断云死在你手里？好，好，同门相残——你比你师父更像我。"
	elif F.get("shen") == "ally":
		t2 = "（沈断云从你身后走出，摘下了鬼面）「堂主，三年了。阿蘅的账，师父的账，今天一起算。」阎无相大笑：养不熟的狼崽子，还带回来一头。"
	return {"n": "阎无相", "t": t2 + "来吧，让我看看师兄教出来的徒弟，配不配替他报仇。", "o": [
		{"t": "拔剑！", "f": func(): fight({"ks": ["wuxiang", "assassin", "assassin"], "x": 0, "z": -17, "onClear": "wuxiangWin", "hide": ["wuxiang"]})}]}

func d_wuxiangWin():
	F.hall = "done"
	G.give_item("a8")
	G.give_item("a7")
	G.gain(120)
	G.align(-5 if F.get("shen") == "ally" else 8)
	kill_all("assassin")
	if G.W.AREA_ID == "cliff":
		for d in D.AREAS.cliff.npcs:
			if d.id == "aheng":
				G.W.npc(d)
	return {"n": "旁白", "t": "阎无相靠着石柱滑坐下去，笑得咳出血来：「断霜……不认心里有鬼的人。你去试试。」他松开手，另外半块青玉佩滚到你脚边。两块玉佩合在一起，严丝合缝。石殿后的铁牢里，有人轻轻敲了敲栏杆。", "o": [{"t": "（走向铁牢）", "go": "aheng"}]}

func _aheng_done() -> void:
	G.toast("双玉已合璧：回断碑谷，了结断霜", 3)

func d_aheng():
	if t("aheng"):
		return {"n": "阿蘅", "t": {"home": "哥哥说，等你回来，我们三个一起给师父上坟。", "truth": "这把剑我替他收着。谢谢你没有骗我。", "lie": "很远的地方……是多远呢？他会写信吗？", "ally": "哥变了。你也是。我认不出你们了。"}[str(F.aheng)]}
	if F.get("shen") == "spared":
		return {"n": "阿蘅", "t": "（铁牢里的姑娘抬起头，眉眼和大师兄一模一样）你是……哥哥常说的小师弟？（崖道上传来急促的脚步声。沈断云浑身是伤地冲上石阶，隔着栏杆握住她的手，很久说不出话）", "o": [
			{"t": "师兄，带她回家。断霜的事，我去了结。", "f": func(): F.aheng = "home"; G.align(5); _aheng_done()}]}
	if F.get("shen") == "killed":
		return {"n": "阿蘅", "t": "（铁牢里的姑娘抬起头，眉眼和大师兄一模一样）你认识我哥哥吗？他叫沈断云。他说过，一定会来接我的。", "o": [
			{"t": "（把断云剑交给她，说出实情）", "f": func(): F.aheng = "truth"; G.align(6); _aheng_done(), "go": "ahengTruth"},
			{"t": "他去了很远的地方，托我来接你。", "f": func(): F.aheng = "lie"; G.align(-2); _aheng_done()}]}
	return {"n": "阿蘅", "t": "（沈断云一刀劈开牢锁，阿蘅却往后缩了一步）哥……你脸上的面具，和他们的一模一样。", "o": [
		{"t": "（沉默）", "f": func(): F.aheng = "ally"; _aheng_done()}]}

func d_ahengTruth(): return {"n": "阿蘅", "t": "（她没有哭，只是把那柄细长的剑抱在怀里，很久）……他终究是来了。"}

# ---- 试剑洞 -------------------------------------------------------------------
func d_jianchi():
	if t("jianchi"):
		return {"n": "独孤残", "t": "去吧。剑是用来走路的，不是用来困住自己的。老夫在这洞里，再坐四十年也无妨。"}
	return {"n": "独孤残", "t": "（洞底石台上盘坐着一个乱发老人，膝上横着一柄锈剑）四十年了。洞里那些影子，都是老夫坐出来的剑意……你能砍到这里，手上有点东西。来，陪老夫过几招。", "o": [
		{"t": "请前辈指教！", "f": func(): fight({"ks": ["jianchi"], "x": 0, "z": -25, "onClear": "jianchiWin", "hide": ["jianchi"]})},
		{"t": "（暂且退下）"}]}

func d_jianchiWin():
	F.jianchi = 1
	F.ore = 1
	G.gain(80)
	G.align(3)
	G.toast("获得寒潭玄铁：回青川镇找铁匠阿虎", 3.5)
	return {"n": "独孤残", "t": "（老人收剑大笑，笑声震得洞顶落下碎石）痛快！四十年没人接得住老夫十招。石台下压着一块寒潭玄铁，老夫用不上了，拿去打把好兵刃。"}

func d_jianWin():
	F.vboss = 1
	G.give_item("w4")
	return {"n": "旁白", "t": "剑魄化作点点寒光散去。断碑之上，断霜刀缓缓升起，寒气逼人。你怀中的半块玉佩，忽然微微发烫。", "o": [
		{"t": "以玉佩重铸封印", "f": func(): G.ending("seal")}, {"t": "握住断霜", "f": func(): G.ending("take")}, {"t": "转身离去", "f": func(): G.ending("leave")}]}


# ---- 华山 · 丐帮 · 唐门 · 昆仑 ------------------------------------------------------------
# each keeps one flag (hua, gb, tm, kl): 1 trial under way, 2 friend, 9 enemy
func d_gu():
	var N := "华山掌门 顾长风"
	if S.al <= -25 and not t("hua"):
		return {"n": N, "t": "（青衫人按住剑柄，山风忽然冷了）你身上的血腥气，隔着山门都闻得到。华山剑下不留邪魔——弟子们，结阵！", "o": [
			{"t": "正合我意！", "f": func(): fight({"ks": ["gu", "hsdis", "hsdis"], "x": 0, "z": -12, "onClear": "guEvil", "hide": ["gu", "hs1", "hs2"]})},
			{"t": "（退下山去）"}]}
	var z = G.sect_lesson("华山", "gu")
	if z:
		return z
	if G.has("guajian"):
		return {"n": N, "t": "华山的剑，贵在一个「险」字。站在崖边出剑的人，心里不能有退路。"}
	if F.get("hua") == 2:
		return {"n": N, "t": "好剑！三名弟子的剑阵都拦不住你。华山不藏私——这一式「云台挂剑」，人随剑走，一剑贯穿。这件青衫也给你，往后在江湖上，算半个华山人。", "o": [{"t": "多谢顾掌门", "f": func(): G.learn("guajian"); G.align(6); G.give_item("b9")}]}
	if F.get("hua") == 1:
		return {"n": N, "t": "论剑还没完，弟子们在台上等你。"}
	var hi := "听说武当出了个下山的俗家弟子，原来是你。" if S.get("origin", "") == "武当" else ("能把名声走到华山来的年轻人不多。" if S.al >= 25 else "年轻人，这里是华山论剑台。")
	return {"n": N, "t": hi + "想学华山剑法，规矩只有一条：上台，接我三名弟子的剑阵。赢了，我教；输了，下山再练。", "o": [
		{"t": "请赐教", "f": func(): F.hua = 1; fight({"ks": ["hsdis", "hsdis", "hsdis"], "x": 0, "z": -6, "spar": true, "hide": ["hs1", "hs2"], "onClear": "hsWin", "onFail": "hsFail"})},
		{"t": "改日再来"}]}

func d_hsWin():
	F.hua = 2
	return d_gu()

func d_hsFail():
	F.hua = 0
	return {"n": "华山掌门 顾长风", "t": "剑是好剑，人还嫩了些。华山的台子一直在这里，随时再来。"}

func d_guEvil():
	F.hua = 9
	G.align(-8)
	G.give_item("b9")
	G.gain(60)
	return {"n": "旁白", "t": "顾长风以剑拄地，再没有站起来的力气。论剑台上只剩下风声，和一件被剑气割破的青衫。"}

func d_hsd(): return {"n": "华山弟子", "t": "你那一剑，我回去想了三天。" if F.get("hua") == 2 else "论剑台上不许用暗器，其余随意。"}

func d_ge():
	var N := "丐帮帮主 葛三碗"
	if S.al <= -25 and not t("gb"):
		return {"n": N, "t": "（老叫花把破碗往地上一扣）丐帮穷是穷，可不跟欺负穷人的人坐一张席。你走，还是老叫花送你走？", "o": [
			{"t": "老东西，找打！", "f": func(): fight({"ks": ["ge", "gaidi", "gaidi"], "x": 0, "z": 2.5, "onClear": "geEvil", "hide": ["ge", "gb1", "gb2"]})},
			{"t": "（转身就走）"}]}
	var z = G.sect_lesson("丐帮", "ge")
	if z:
		return z
	if G.has("lianhua"):
		return {"n": N, "t": "讨饭的棍子，打狗也打恶人。记住，棍子是替没棍子的人拿的。"}
	if F.get("dou") == "kind" and not t("gb"):
		F.gb = 2
	if F.get("gb") == 2:
		return {"n": N, "t": ("豆子那孩子天天念叨你。" if F.get("dou") == "kind" else "好小子，够义气！") + "丐帮没什么好东西，就这套讨饭时唱的「莲花落」——抡圆了，谁也近不了身。这顶破毡帽你也戴上，天下的叫花子见了都认你。", "o": [{"t": "多谢葛帮主", "f": func(): G.learn("lianhua"); G.align(5); G.give_item("h7")}]}
	return {"n": N, "t": "（破庙里，一个老叫花正把半只烧鸡分给一群孩子）江湖人？来得正好。庙后来了一伙恶霸，天天抢弟兄们讨来的口粮。你替老叫花把他们撵走，我教你一套棍法，不亏。", "o": [
		{"t": "交给我", "f": func(): F.gb = 1; fight({"ks": ["brute", "brute", "bandit", "bandit"], "x": 13, "z": 13, "onClear": "geWin"})},
		{"t": "改日再说"}]}

func d_geWin():
	F.gb = 2
	G.align(4)
	return {"n": "旁白", "t": "恶霸们丢下抢来的口粮，连滚带爬地逃了。破庙里的孩子们探出头来，葛三碗在门口冲你招手。"}

func d_geEvil():
	F.gb = 9
	G.align(-8)
	G.give_item("h7")
	G.gain(30)
	return {"n": "旁白", "t": "葛三碗靠着供桌坐下，喘着气笑了一声：「打得赢老叫花，打不赢天下的叫花子……」庙里的孩子们，一个也不见了。"}

func d_gbd(): return {"n": "丐帮弟子", "t": "帮主说你是自己人，往后有饭一起吃！" if F.get("gb") == 2 else "行行好——哦，是江湖人啊，那不讨了，你们比我们还穷。"}

func d_tangqi():
	var N := "唐门门主 唐七娘"
	var z = G.sect_lesson("唐门", "tangqi")
	if z:
		return z
	if G.has("xingyu"):
		return {"n": N, "t": "暗器没有正邪，只有准不准。别让我听说你失手。"}
	if F.get("tm") == 2:
		return {"n": N, "t": "机关阵拦不住你，够格了。这一手「满天星雨」，一把撒出去，躲得开的人不多。这枚千机扣系在腕上，出手更准。", "o": [{"t": "多谢门主", "f": func(): G.learn("xingyu"); G.give_item("a9")}]}
	var ot := [{"t": "闯机关阵", "f": func(): F.tm = 1; fight({"ks": ["puppet", "puppet", "tangdi"], "x": 0, "z": -4, "spar": true, "onClear": "tmWin", "onFail": "tmFail"})}]
	var tt := ""
	if S.al >= 25:
		tt = "（紫衣女子头也不抬，指间转着一枚铁莲子）名门大侠？唐门的东西不卖给你们——怕你们学会了，回头就来跟我讲道理。想学，就凭本事过机关阵。"
	else:
		var evil: bool = S.al <= -25
		var price := 60 if evil else 100
		tt = "（紫衣女子打量了你一眼，笑了）手上沾过血的人，才知道暗器的好。老主顾的价，六十两。" if evil else "（紫衣女子指间转着一枚铁莲子）唐门做生意，不问来历。一百两学一手暗器；嫌贵，就去闯机关阵。"
		ot.append({"t": "付" + str(price) + "两", "c": func(): return S.silver >= price, "go": "tangqi", "f": func():
			S.silver -= price
			F.tm = 2
			if evil:
				G.align(-3)})
		if evil and not t("tm"):
			ot.append({"t": "何必买？抢就是了（邪）", "f": func(): fight({"ks": ["tangqi", "tangdi", "tangdi"], "x": 0, "z": -10, "onClear": "tqEvil", "hide": ["tangqi", "tm1", "tm2"]})})
	ot.append({"t": "告辞"})
	return {"n": N, "t": tt, "o": ot}

func d_tmWin():
	F.tm = 2
	return d_tangqi()

func d_tmFail():
	F.tm = 0
	return {"n": "唐门门主 唐七娘", "t": "机关人下手没轻重，躺一会儿再来。"}

func d_tqEvil():
	F.tm = 9
	G.align(-8)
	G.learn("xingyu")
	G.give_item("a9")
	G.gain(80)
	return {"n": "旁白", "t": "唐七娘退进暗门之前，把一袋铁莲子砸在你脚边：「拿去！唐门的账，从来没有人赖得掉。」你捡起暗器谱，背后总觉得有针尖对着。"}

func d_tmd(): return {"n": "唐门弟子", "t": "门主说你的手很稳。" if F.get("tm") == 2 else "别乱碰墙上的东西。真的，别碰。"}

func d_nie():
	var N := "昆仑掌门 聂寒川"
	var z = G.sect_lesson("昆仑", "nie")
	if z:
		return z
	if G.has("hanfeng"):
		return {"n": N, "t": "雪不问落在谁的肩上。练你的功去。"}
	if F.get("kl") == 2:
		return {"n": N, "t": "……多少年没人能让我退三步了。昆仑不问正邪，只问手上的功夫：这一路「雪岭寒锋」是你的了。这块雪玉带着，心乱的时候握一握。", "o": [{"t": "多谢聂掌门", "f": func(): G.learn("hanfeng"); G.give_item("a10")}]}
	var evil: bool = S.al <= -25
	var tk := "（白发老人立在雪里，像一块石头）" + ("身上的血腥气不轻。昆仑不管山下的是非——赢了我，照教；输了，把命留在雪里。" if evil else ("侠名传到雪岭上来了。点到为止，让我看看名声底下有多少真功夫。" if S.al >= 25 else "上得了雪岭，脚力不错。想学昆仑的寒功，先接我几招，点到为止。"))
	return {"n": N, "t": tk, "o": [
		{"t": "请！", "f": func(): F.kl = 1; fight({"ks": ["nie"], "x": -4, "z": -10, "spar": not evil, "hide": ["nie"], "onClear": "nieWin", "onFail": "nieFail"})},
		{"t": "改日再来"}]}

func d_nieWin():
	F.kl = 2
	_nie_back()
	return d_nie()

func _nie_back() -> void:
	if not G.W.NPCS.any(func(n): return n.id == "nie"):
		G.W.npc(D.AREAS.kunlun.npcs[0])

func d_nieFail():
	F.kl = 0
	_nie_back()
	return {"n": "昆仑掌门 聂寒川", "t": "雪还没化，你可以再来。"}

func d_kld(): return {"n": "昆仑弟子", "t": "掌门输了半招之后，在雪里站了一整夜。" if F.get("kl") == 2 else "雪岭上没有客房。要么打，要么走。"}

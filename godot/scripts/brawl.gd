class_name Brawl
## 拳拳到肉: what makes a fight a fight.
##   · foes take a real fight to bring down; blows fill their 气绝 bar and a winded
##     foe is open to a 处决 with its own close-up
##   · 拼招: swing into a yellow warning as it lands and the blow is turned
##   · only two foes strike at once; a foe thrown into a wall is hurt again
##   · 奥义: two arts of one sect in a row call the sect's spirit beast
##   · bosses fight in three stages, elites carry one trait
## The state lives on each Enemy and on the Hero; this file holds the rules.

const HP_MOB := 2.5
const HP_BOSS := 1.6            # a friendly bout with a master
## A boss met in earnest: [health, damage, wind-up, pace, rest], by difficulty. The warnings stay
## readable; what goes is the time to stand about between them.
const MVP := [[2.8, 1.15, 1.0, 1.05, 0.9], [4.0, 1.35, 0.95, 1.1, 0.75], [4.8, 1.45, 0.92, 1.15, 0.65]]
## A story boss met in earnest is an MVP: three to five minutes of fighting. [health by difficulty], and
## against so much of it, what breaks its guard, winds it, and what a 处决 takes, as shares of it.
const LONG_HP := [30.5, 27.0, 23.5]
const LONG_GRIT := 0.03
const LONG_SG := 0.09
const LONG_EXE := 0.05
const Tactics := preload("res://scripts/boss_tactics.gd")
## The same for a boss whose strength its wave or its floor of the cave already sets.
const SET_HP := [2.4, 3.2, 3.6]
## What a boss or a 头目 is measured against, so that neither melts before a hero who has outgrown it:
## the health of a 头目 at the first level, the share of a hero's life its heaviest blow is after,
## and how closely its health keeps up with the hero's power.
const CHIEF_HP := 250.0
const CHIEF_BLOW := 0.125
const BOSS_BLOW := 0.12
const KEEP_UP := 0.95
const GRIT := 0.07               # the share of its health that must go before its guard breaks (破防)
const GUARD := 6.0               # 霸体: seconds after that, or after 气绝, in which it cannot be broken again
const FLURRY := [1, 2, 3]        # how many blows a boss may string on to one, by stage
## how much harder some weapons and arts wind a foe
const SG_W := {"staff": 1.6, "glaive": 1.3, "palm": 1.5, "fuhu": 1.5, "lie": 1.6, "bell": 1.4, "fanyin": 1.4, "xuan": 1.4, "zhi": 1.3}
## a 处决 is a string of blows: four quick ones, then the finisher
const EXE_T := 1.22
const EXE_BEATS := [0.15, 0.3, 0.45, 0.6, 0.94]
const CLASH_T := 0.26
const CLASH_MVP := 0.15          # a boss's or a 头目's blow must be met on time; swinging away will not turn it
const AO_GAP := 4.0
const AO_MUL := 1.5
## sect -> [spirit, drawing, colour, what it does]
const AO := {
	"武当": ["仙鹤", "crane", Color(0.87, 0.96, 1.0), "仙鹤展翅横扫身前，扫中的敌人眩晕。"],
	"少林": ["猛虎", "tiger", Color(1.0, 0.69, 0.25), "猛虎向前扑出，扑中的敌人破甲。"],
	"峨眉": ["冰凤", "phoenix", Color(0.62, 0.91, 1.0), "冰凤绕身腾起，四周敌人尽数冰冻。"],
	"血蝎教": ["巨蝎", "tail", Color(1.0, 0.29, 0.35), "巨蝎尾当头刺落一处，中者中毒又流血。"],
	"怒涛刀堂": ["水龙", "wdragon", Color(0.35, 0.72, 1.0), "水龙沿一线奔涌而出，把敌人远远冲开。"],
	"杨家枪": ["银龙", "sdragon", Color(0.91, 0.94, 1.0), "银龙随枪直贯一线，又远又狠。"],
	"恒山": ["金莲", "lotus", Color(1.0, 0.85, 0.44), "金莲在脚下盛开，回复气血并推开敌人。"],
	"星宿": ["毒蟒", "serpent", Color(0.61, 1.0, 0.35), "毒蟒盘住一片地方，圈中敌人身中剧毒。"],
	"华山": ["苍鹰", "eagle", Color(0.78, 0.88, 1.0), "苍鹰沿一线俯冲而过，抓中的敌人流血、眩晕。"],
	"丐帮": ["金猴", "monkey", Color(1.0, 0.8, 0.36), "金猴翻着筋斗一棍砸落，一片敌人破甲、眩晕。"],
	"唐门": ["蜂群", "wasps", Color(0.8, 0.6, 1.0), "机关蜂群扑向一处，圈中的敌人中毒、封穴。"],
	"昆仑": ["雪狼", "wolf", Color(0.82, 0.93, 1.0), "雪狼向前扑出，扑中的敌人尽数冰冻。"],
	"神箭山庄": ["白羽雕", "eagle", Color(0.84, 0.92, 0.44), "白羽雕沿一线俯冲而过，抓中的敌人流血、眩晕。"],
}
## sect masters call their sect's spirit against the hero from the second stage on
const BOSS_SPIRIT := {
	"he": {"kind": "crane", "sect": "武当", "sh": "cone", "r": 7.0, "a": 130, "w": 1.0},
	"liu": {"kind": "tail", "sect": "血蝎教", "sh": "spot", "r": 2.7, "w": 0.9},
	"huo": {"kind": "wdragon", "sect": "怒涛刀堂", "sh": "line", "len": 12.0, "wd": 3.2, "w": 1.0},
	"yang": {"kind": "sdragon", "sect": "杨家枪", "sh": "line", "len": 14.0, "wd": 1.9, "w": 0.85},
	"liaochen": {"kind": "tiger", "sect": "少林", "sh": "spot", "r": 3.5, "w": 1.0},
	"gu": {"kind": "eagle", "sect": "华山", "sh": "line", "len": 13.0, "wd": 2.0, "w": 0.9},
	"ge": {"kind": "monkey", "sect": "丐帮", "sh": "spot", "r": 3.6, "w": 1.0},
	"tangqi": {"kind": "wasps", "sect": "唐门", "sh": "spot", "r": 3.2, "w": 0.95},
	"nie": {"kind": "wolf", "sect": "昆仑", "sh": "spot", "r": 3.6, "w": 1.0},
}
## elite trait -> [mark, colour, what to expect]
const TRAIT := {
	"swift": ["迅", Color(0.48, 0.91, 1.0), "【迅】身法极快，出手更密。"],
	"armor": ["甲", Color(0.78, 0.78, 0.82), "【甲】一身硬甲，伤害大减；打到气绝，甲就碎了。"],
	"rage": ["狂", Color(1.0, 0.35, 0.23), "【狂】血量见底时发狂，更快更狠。"],
	"poison": ["毒", Color(0.55, 1.0, 0.29), "【毒】走过之处留下毒潭，别踩。"],
	"frost": ["寒", Color(0.66, 0.88, 1.0), "【寒】走过之处结出寒冰，踩上去寸步难行。"],
	"fire": ["火", Color(1.0, 0.54, 0.18), "【火】走过之处燃起火焰，别踩。"],
}
const YELLOW := Color(1.0, 0.75, 0.16)

static func blood_on() -> bool:
	return Game.state.get("blood", true) != false

static func flag(k: String) -> bool:
	var f: Dictionary = Game.state.get("tips", {})
	if f.get(k, false):
		return true
	if not Game.state.has("tips"):
		Game.state["tips"] = f
	f[k] = true
	return false

# ---------------------------------------------------------------- foes: toughness, 气绝

static func _health(e: Enemy, opts: Dictionary) -> float:
	e.long = e.chief == "" and not (Coop.on or opts.has("hp_mul"))
	return float(LONG_HP[Game.diff()] if e.long else MVP[Game.diff()][0] if e.chief != "" else SET_HP[Game.diff()])

## How hard the hero hits: attack as worn (without what an art lends for a while), and how far the
## weapon in hand and the arts on the bar have been trained.
static func hero_power() -> float:
	var arts := 0.0
	var n := 0
	for k in Game.state["sk"]:
		if Game.skills.has(k):
			arts += Game.sk_mul(k) / (1.0 - (Game.slv(k) - 1) * 0.035)      # trained arts also come back sooner
			n += 1
	var hand: float = Game.sk_mul(Game.wc_cur())
	return maxf(10.0, (float(Game.state.get("atk", 10)) + Game.eq_sum("atk")) * (hand + (arts / n if n > 0 else hand)) * 0.5)

## The raw strength of a blow that would take all the life of a hero of this level in fitting gear.
static func hero_life() -> float:
	var lv := float(Game.state["lv"]) - 1.0
	return (130.0 + 17.0 * lv) * (1.1 + 0.03 * lv)

static func top_blow(row: Dictionary) -> float:
	var top := 1.0
	for at in row["atks"]:
		top = maxf(top, float(at.get("d", 0)))
	return top

## [health, damage] a story boss gains against a hero stronger than the one it was made for.
static func match_hero(row: Dictionary) -> Vector2:
	return Vector2(maxf(1.0, pow(hero_power() / (float(row["hp"]) / 36.0), KEEP_UP)),
		maxf(1.0, BOSS_BLOW * hero_life() / top_blow(row)))

static func setup(e: Enemy, opts: Dictionary) -> void:
	var boss: bool = e.d.has("boss")
	var m: Array = MVP[Game.diff()]
	e.mvp = e.major and not e.spar
	e.max_hp = int(round(e.max_hp * (_health(e, opts) if e.mvp else HP_BOSS if boss else HP_MOB)))
	if e.mvp:
		if not Coop.on and (e.long or e.chief != ""):
			e.intensity = Game.diff()
		for at in e.d["atks"]:
			if at.has("d"):
				at["d"] = int(round(float(at["d"]) * float(m[1]) * float(Tactics.DAMAGE[e.intensity])))
			if at.has("w"):
				at["w"] = maxf(float(at["w"]) * float(m[2]), Tactics.LEAST_WIND)
			if at["ty"] == "slam" and e.chief != "" and Tactics.LESSON.get(e.chief, "") == "ring":
				at["then"] = Tactics.ring_after(at)
		if e.chief == "":
			Tactics.fill(e.d["atks"])
		e.spk = m[3]
		e.cdk = m[4]
	e.hp = e.max_hp
	e.grit = maxf(float(e.d.get("poise", 30)), e.max_hp * (LONG_GRIT if e.long else GRIT)) if e.mvp else float(e.d.get("poise", 30))
	e.sgm = e.max_hp * (LONG_SG if e.long else 0.2 if e.mvp else 0.22 if boss else (0.45 if e.elite else 0.6))
	if e.elite:
		var ks := TRAIT.keys()
		var want := str(opts.get("trait", ""))
		var k: String = want if TRAIT.has(want) else ks.pick_random()
		e.trt = k
		e.d["n"] = str(e.d["n"]).replace("精英·", "精英【" + str(TRAIT[k][0]) + "】")
		match k:
			"swift":
				e.spk = 1.35
				e.cdk = minf(e.cdk, 0.65)
			"armor":
				e.shell = true
				e.sgm *= 0.7

## how many other foes are winding up or striking right now
static func attackers(me: Enemy) -> int:
	var n := 0
	for e in Game.world.enemies:
		if is_instance_valid(e) and e != me and not e.dead and (e.st == "wind" or not e.dash.is_empty()):
			n += 1
	return n

static func stagger(e: Enemy, n: int, heavy: bool, sk: String) -> void:
	if e.dead or e.dazed > 0.0 or e.ult:
		return
	if e.guard_t > 0.0:
		n = ceili(n * 0.35)
	e.sg += n * (1.5 if heavy else 1.0) * float(SG_W.get(sk, 1.0)) * (1.0 + 0.25 * Saga.boon_n("poshi"))
	e.sg_t = 3.0
	if e.sg >= e.sgm:
		wind_out(e)

## only a foe worth the flourish gets a 处决: elites and bosses. Others just reel.
static func can_exe(e: Enemy) -> bool:
	return e.elite or e.d.has("boss")

## 气绝: the foe reels, helpless, open to a 处决
static func wind_out(e: Enemy, sec := 0.0) -> void:
	var W = Game.world
	var boss: bool = e.major
	e.sg = e.sgm
	e.dazed = sec if sec > 0.0 else 3.0 if boss else 4.5 if e.elite else 2.6
	e.stun = maxf(e.stun, e.dazed)
	e._interrupt()
	Fx.number(W, e.global_position + Vector3(0, 2.7 * e.sc, 0), "气绝", Color(1.0, 0.9, 0.4), 96)
	Fx.ring(W, e.global_position, 2.2, Color(1.0, 0.88, 0.35), 0.4)
	Sfx.play("parry")
	if e.shell:
		e.shell = false
		Fx.number(W, e.global_position + Vector3(0, 3.3 * e.sc, 0), "甲碎", Color(0.95, 0.78, 0.62), 88)
		Fx.burst(W, e.global_position + Vector3(0, 1.2, 0), 22, Color(0.8, 0.8, 0.85), 8.0, 0.6)
		Sfx.play("boom")
	if can_exe(e) and not flag("t_exe"):
		Game.say("敌人气绝了！趁他头晕眼花，靠近按攻击键处决。拳、棍打得人气绝最快。")

## A mechanic is explained the first time it is met, and not again.
static func teach(f: String, what: String) -> void:
	if not flag(f):
		Game.say(what)

## A boss charged into a pillar: it reels, and lies open.
static func ran_into(e: Enemy) -> void:
	var W = Game.world
	e.dash = {}
	e._interrupt()
	e.kvel = -e.fwd() * 5.0
	e.stun = maxf(e.stun, Tactics.DASHED)
	e.sg = minf(e.sgm * 0.95, e.sg + e.sgm * 0.2)
	e._replay("Hit_Head", 0.05, 0.8)
	Fx.number(W, e.global_position + Vector3(0, 2.7 * e.sc, 0), "撞柱！", Color(1.0, 0.85, 0.5), 96)
	W.shake(0.8)
	Sfx.play("boom")
	Sfx.play("thump")
	teach("t_post", "撞柱！引强敌突进撞上石柱，他会晕上一阵。石柱撞碎一根少一根。")

## 绝招: once, with little left, a story boss puts everything into one last display.
static func last_stand(e: Enemy) -> void:
	var W = Game.world
	e.had_ult = true
	var top := 10
	for at in e.d["atks"]:
		top = maxi(top, int(at.get("d", 0)))
	e._interrupt()
	e.ult = true
	e.iv = 1.2
	e.stun = 0.0
	e.sg = 0.0
	e.wait_t = 0.0
	e.sum_cd = 40.0
	var nm: String = Lang.t(str(e.d["n"])) if Lang.en else str(e.d["n"]).split(" ")[-1]
	W.cine(e.global_position, 0.9, "绝招", nm, Color(1.0, 0.29, 0.23), true)
	Fx.ring(W, e.global_position, 7.0, Color(1.0, 0.3, 0.2), 0.6)
	W.shake(0.7)
	Sfx.play("thump")
	teach("t_ult", "绝招！先退出红圈，再冲进绿圈，最后再闪开一次。招一使完，他就力竭跪地。")
	e._wind(Tactics.last_stand(top), e.rotation.y, W.hero.global_position)

## The display is over and there is nothing left in him for a while.
static func kneel(e: Enemy) -> void:
	wind_out(e, Tactics.KNEEL)
	Fx.number(Game.world, e.global_position + Vector3(0, 3.3 * e.sc, 0), "力竭", Color(1.0, 0.9, 0.5), 88)

## every frame for a living foe. Returns true when the frame is spent (a boss changing stage).
static func tick(e: Enemy, dt: float) -> bool:
	var W = Game.world
	e.wall_cd -= dt
	e.iv -= dt
	e.sp_cd -= dt
	e.guard_t -= dt
	if e.dazed > 0.0:
		e.dazed -= dt
		if e.dazed <= 0.0:
			e.sg = 0.0
			e.steady()
	elif e.sg > 0.0:
		e.sg_t -= dt
		if e.sg_t <= 0.0:
			e.sg = maxf(0.0, e.sg - e.sgm * 0.35 * dt)
	_show(e)
	match e.trt:
		"rage":
			if not e.raged and e.hp < e.max_hp * 0.4:
				e.raged = true
				e.spk = maxf(e.spk, 1.3)
				e.cdk = minf(e.cdk, 0.65)
				for at in e.d["atks"]:
					if at.has("d"):
						at["d"] = int(round(float(at["d"]) * 1.3))
				Fx.number(W, e.global_position + Vector3(0, 2.9 * e.sc, 0), "发狂", Color(1.0, 0.4, 0.3), 88)
				Fx.ring(W, e.global_position, 3.2, Color(1.0, 0.23, 0.16), 0.45)
				Sfx.play("warn")
		"poison", "frost", "fire":
			e.hz_t -= dt
			if e.hz_t <= 0.0 and e.stun <= 0.0 and e.born <= 0.0:
				e.hz_t = 1.2
				W.add_hazard(e.global_position, 1.5, 4.5, e.trt)
	# a boss has three stages, a 头目 two
	if e.major and e.stage < (3 if e.chief == "" else 2) and not e.remote and W.hero.exe.is_empty() and not W.hero.dead and e.hp <= e.max_hp * (0.5 if e.chief != "" else 0.6 if e.stage == 1 else 0.3):
		boss_stage(e)
		return true
	if e.mvp and e.chief == "" and not e.had_ult and e.stage >= 3 and not e.remote and e.iv <= 0.0 and e.dazed <= 0.0 and e.dash.is_empty() and W.hero.exe.is_empty() and not W.hero.dead and e.hp <= e.max_hp * Tactics.LAST:
		last_stand(e)
		return true
	return false

## the 气绝 bar under the health bar, and the mark over a winded foe
static func _show(e: Enemy) -> void:
	if e.bar_sg == null and e.bar_bg != null:
		e.bar_sg = e._bar_sprite(Enemy.bar_tex("sg", Color(1.0, 0.82, 0.25)), e.bar_bg.position.y - 0.19, 2)
		e.bar_sg.scale = Vector3(1, 0.5, 1)
	if e.bar_sg:
		e.bar_sg.visible = e.bar_bg.visible and e.sg > 0.0
		e.bar_sg.region_rect = Rect2(0, 0, Enemy.BAR_W * clampf(e.sg / maxf(1.0, e.sgm), 0.0, 1.0), Enemy.BAR_H)
		e.bar_sg.modulate = Color(1.7, 1.7, 1.7) if e.dazed > 0.0 else Color(1, 1, 1)
	if e.dazed > 0.0 and can_exe(e):
		if e.exe_lbl == null:
			var l := Label3D.new()
			l.text = Lang.t("处决")
			l.font = Fx.font()
			l.font_size = 96
			l.pixel_size = 0.006
			l.outline_size = 22
			l.modulate = Color(1.0, 0.9, 0.4)
			l.outline_modulate = Color(0.2, 0.05, 0.0, 0.9)
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.no_depth_test = true
			l.render_priority = 6
			l.position.y = 2.75 * e.sc if not e.scorp else 1.5
			e.add_child(l)
			e.exe_lbl = l
		e.exe_lbl.visible = true
		var p := 1.0 + 0.12 * sin(Game.world.now * 9.0)
		e.exe_lbl.scale = Vector3(p, p, p)
	elif e.exe_lbl:
		e.exe_lbl.visible = false
	# 梅花印: one petal for each mark
	if e.mark > 0:
		e.mark_t -= Game.world.get_process_delta_time()
		if e.mark_t <= 0.0:
			e.mark = 0
	if e.mark > 0:
		if e.mark_lbl == null:
			var ml := Label3D.new()
			ml.font = Fx.font()
			ml.font_size = 64
			ml.pixel_size = 0.005
			ml.outline_size = 14
			ml.modulate = Color(1.0, 0.62, 0.85)
			ml.outline_modulate = Color(0.25, 0.0, 0.12, 0.9)
			ml.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			ml.no_depth_test = true
			ml.render_priority = 5
			ml.position.y = (2.45 * e.sc if not e.scorp else 1.3)
			e.add_child(ml)
			e.mark_lbl = ml
		e.mark_lbl.visible = true
		e.mark_lbl.text = "✿".repeat(e.mark)
	elif e.mark_lbl:
		e.mark_lbl.visible = false

## thrown hard into a wall or the edge of the ground: hurt again, winded further
static func wall_slam(e: Enemy) -> void:
	var W = Game.world
	e.wall_cd = 1.0
	var dir := -e.kvel.normalized()
	e.kvel = Vector3.ZERO
	e.sg += e.sgm * 0.25
	Fx.number(W, e.global_position + Vector3(0, 2.5 * e.sc, 0), "撞！", Color(1.0, 0.85, 0.5), 88)
	Fx.dust(W, e.global_position, 8)
	Fx.ring(W, e.global_position, 1.8, Color(0.85, 0.8, 0.7), 0.3)
	ElemFx.stones(W, e.global_position + Vector3(0, 0.8, 0), 8, 1.0)
	W.shake(0.4)
	Sfx.play("thump")
	W.hit(e, Game.attack() * 0.7, 0.0, dir, true, {"exact": true, "sk": "", "hs": 0.1, "wall": true})

# ---------------------------------------------------------------- 拼招
## A foe's cut or charge is about to land. If the hero swung into it just now, it is turned.
static func try_clash(e: Enemy) -> bool:
	var W = Game.world
	var h = W.hero
	if h.dead or h.roll > 0.0 or W.now - h.sw_t > (CLASH_MVP if e.mvp else CLASH_T):
		return false
	var to: Vector3 = e.global_position - h.global_position
	to.y = 0.0
	if to.length() > 0.5 and to.normalized().dot(h.fwd()) < 0.3:
		return false
	var mid: Vector3 = h.global_position + to * 0.5 + Vector3(0, 1.2, 0)
	h.sw_t = -9.0
	Game.practice("clash")
	Fx.number(W, mid + Vector3(0, 1.2, 0), "拼招！", Color(1.0, 0.86, 0.4), 104)
	Fx.impact(W, mid, -to.normalized(), Color(1.0, 0.92, 0.6), true)
	Fx.burst(W, mid, 26, Color(1.0, 0.86, 0.45), 9.0, 0.45)
	Fx.ring(W, mid - Vector3(0, 1.1, 0), 2.4, Color(1.0, 0.9, 0.6), 0.3)
	Sfx.play("parry")
	Sfx.play("clang")
	W.shake(0.5)
	W.hitstop(0.14)
	W.slowmo(0.3, 0.3)
	if Game.state.get("vib", true):
		Input.vibrate_handheld(25)
	var st := Game.state
	st["qi"] = minf(float(st["mqi"]), float(st["qi"]) + 10.0)
	h.invulnerable = maxf(h.invulnerable, 0.35)
	clash_on(e, to)
	if Coop.on:
		Coop.I.clashed(e, to)
	if not flag("t_cl"):
		Game.say("拼招！黄色范围的招，都可以这样迎着出手顶回去；红色范围的只能闪开。")
	return true

## what a turned blow does to the foe (here, or in the host's game for a friend's 拼招)
static func clash_on(e: Enemy, to: Vector3) -> void:
	var boss: bool = e.major
	var dir := to.normalized() if to.length() > 0.01 else e.fwd() * -1.0
	e._interrupt()
	e.stun = maxf(e.stun, 0.5 if boss else 0.9)
	e.kvel += dir * (3.0 if boss else 7.0)
	e.sg += e.sgm * (0.2 if e.mvp else 0.25 if boss else 0.45)
	if e.sg >= e.sgm and e.dazed <= 0.0:
		wind_out(e)

# ---------------------------------------------------------------- 处决
static func try_exec(h) -> bool:
	var W = Game.world
	if h.busy() or not h.exe.is_empty():
		return false
	var best: Enemy = null
	var bd := 3.4
	for e in W.enemies:
		if W.focused() and W.focused() != e:
			continue
		if not is_instance_valid(e) or e.dead or e.dazed <= 0.0 or not can_exe(e):
			continue
		var d: float = World._d2(e.global_position, h.global_position) - e.hit_radius
		if d < bd and W._clear_sight(e):
			bd = d
			best = e
	if best == null:
		return false
	var to: Vector3 = best.global_position - h.global_position
	to.y = 0.0
	var dist := to.length()
	var dir: Vector3 = to / maxf(dist, 0.001)
	var stand: Vector3 = best.global_position - dir * (1.35 + best.hit_radius)
	h.exe = {"e": best, "t": 0.0, "n": 0, "from": h.global_position, "to": Vector3(stand.x, h.global_position.y, stand.z)}
	h.atk = -1
	h.invulnerable = maxf(h.invulnerable, EXE_T + 0.3)
	best.dazed = maxf(best.dazed, EXE_T + 0.2)
	best.stun = maxf(best.stun, EXE_T + 0.2)
	h.facing = atan2(dir.x, dir.z)
	if Coop.on:
		Coop.I.held(best, EXE_T + 0.2)
	W.slowmo(0.6, 0.5)
	W.cine(h.global_position.lerp(best.global_position, 0.5), 1.35, "处决", str(Game.weapon_classes.get(Game.wc_cur(), {}).get("art", "")), Color(1.0, 0.92, 0.7))
	Sfx.play("swing_heavy")
	return true

static func exec_tick(h, dt: float) -> void:
	var W = Game.world
	var X: Dictionary = h.exe
	var e: Enemy = X["e"] if is_instance_valid(X["e"]) else null
	X["t"] = float(X["t"]) + dt
	var t: float = X["t"]
	var k := clampf(t / 0.14, 0.0, 1.0)
	var p: Vector3 = (X["from"] as Vector3).lerp(X["to"], k)
	h.global_position = p
	h.kvel = Vector3.ZERO
	h.velocity = Vector3.ZERO
	var alive := is_instance_valid(e) and not e.dead
	var dir: Vector3 = h.fwd()
	if alive:
		var to: Vector3 = e.global_position - h.global_position
		to.y = 0.0
		if to.length() > 0.05:
			dir = to.normalized()
			h.facing = atan2(dir.x, dir.z)
	h.model.rotation.y = h.facing
	var n: int = X["n"]
	var last: int = EXE_BEATS.size() - 1
	var clips: Array = h.COMBO_CLIPS.get(Game.wc_cur(), h.COMBO_CLIPS["sword"])
	# each blow's clip is started a little early so the strike lands on the beat
	var lead := 0.09
	var cn: int = X.get("c", 0)
	if cn <= last and t >= float(EXE_BEATS[cn]) - lead:
		X["c"] = cn + 1
		h._strike(str(clips[clips.size() - 1 if cn == last else cn % maxi(1, clips.size() - 1)]), lead, 1.0 if cn == last else 1.5)
	if n <= last and t >= float(EXE_BEATS[n]):
		X["n"] = n + 1
		if alive:
			var col: Color = h._wcol()
			if n < last:
				Fx.slash(W, h.global_position, h.facing, 2.6, 2.2, col, 0.14, 0.85 + 0.18 * n, [0.5, -0.5, 0.25, -0.8][n], n % 2 == 1)
				Fx.impact(W, e.global_position + Vector3(0, (0.9 + 0.15 * n) * e.sc, 0), dir, col, false)
				# the quick blows never finish the foe: that is the last one's job
				var chip := minf(Game.attack() * 0.45, float(e.hp) - 1.0)
				if chip >= 1.0:
					W.hit(e, chip, 0.3, dir, false, {"exe": true, "exact": true, "hs": 0.05, "sk": Game.wc_cur(), "nofx": true})
				else:
					W.hitstop(0.05)
				W.shake(0.18)
				if blood_on() and e.bleeds():
					Fx.blood(W, e.global_position + Vector3(0, 1.1 * e.sc, 0), dir, false)
				Sfx.play("cut")
			else:
				var boss: bool = e.major
				var dmg: float = e.max_hp * (LONG_EXE if e.long else 0.12) if boss else (e.max_hp * 0.35 if e.elite else float(e.hp))
				Fx.slash(W, h.global_position, h.facing, 2.8, 2.4, Color(1.0, 0.96, 0.85), 0.2, 1.1)
				Fx.ring(W, e.global_position, 3.0, Color.WHITE, 0.4)
				W.slowmo(0.35, 0.22)
				W.shake(0.8)
				if Game.state.get("vib", true):
					Input.vibrate_handheld(45)
				if blood_on() and e.bleeds():
					Fx.blood(W, e.global_position + Vector3(0, 1.2 * e.sc, 0), dir, true)
					Fx.blood(W, e.global_position + Vector3(0, 0.9 * e.sc, 0), dir.rotated(Vector3.UP, 0.6), true)
				e.dazed = 0.0
				e.sg = 0.0
				e.sgm *= 1.25
				e.stun = 0.6
				e.steady()
				if Coop.on:
					Coop.I.exe_done(e)
				W.hit(e, dmg, 6.0 if boss else 16.0, dir, true, {"exe": true, "exact": true, "hs": 0.16, "sk": Game.wc_cur(), "nofx": true})
				Game.stat("exe")
				Sfx.play("boom")
				Sfx.play("thump")
				var st := Game.state
				st["qi"] = minf(float(st["mqi"]), float(st["qi"]) + 15.0)
				st["hp"] = minf(float(st["mhp"]), float(st["hp"]) + float(st["mhp"]) * 0.04)
				Game.state_changed.emit()
	# a small leap into the last blow
	var q := clampf((t - 0.7) / 0.24, 0.0, 1.0)
	h.model.position.y = sin(q * PI) * 0.55 if t < 0.96 else 0.0
	if t >= EXE_T:
		h.exe = {}
		h.model.position.y = 0.0
		h.cur_anim = ""
		h.invulnerable = maxf(h.invulnerable, 0.4)

# ---------------------------------------------------------------- 奥义
## seconds left in which casting art k would be an 奥义 (0 when it would not)
static func ao_ready(h, k: String) -> float:
	var c: Dictionary = h.chain
	if c.is_empty() or c["k"] == k or str(Game.sect_of.get(k, "")) != c["sect"]:
		return 0.0
	return maxf(0.0, AO_GAP - (Game.world.now - float(c["t"])))

static func ao_live(h, sk: String) -> bool:
	return sk != "" and not h.ao.is_empty() and h.ao["k"] == sk and Game.world.now < float(h.ao["t"])

## the other arts of k's sect that are on the bar now
static func partners(k: String) -> Array:
	var sect := str(Game.sect_of.get(k, ""))
	if sect == "":
		return []
	return Game.state["sk"].filter(func(o): return o != k and str(Game.sect_of.get(o, "")) == sect)

## called when an art is cast: keeps the chain, and turns the art into an 奥义 when it is one
static func on_cast(h, k: String, dur: float) -> void:
	var sect := str(Game.sect_of.get(k, ""))
	if sect == "":
		return
	var ao := ao_ready(h, k) > 0.0
	h.chain = {"sect": sect, "k": k, "t": Game.world.now + dur * 0.5}
	if ao:
		_start_ao(h, k, sect, dur)
	elif not partners(k).is_empty() and not flag("t_ao"):
		Game.say("同门的两招在四秒内先后使出，后一招就化为奥义！看哪个招式按钮亮起光圈。")

static func _start_ao(h, k: String, sect: String, dur: float) -> void:
	Game.stat("ao")
	var W = Game.world
	var A: Array = AO[sect]
	var col: Color = A[2]
	flag("t_ao")
	h.ao = {"k": k, "t": W.now + dur + 2.5}
	h.invulnerable = maxf(h.invulnerable, 0.6)
	var target: Vector3 = h.global_position + h.fwd() * 3.5
	var tg: Enemy = W.focused()
	if tg == null or World._d2(tg.global_position, h.global_position) > 7.0 + tg.hit_radius:
		# Unlocked arts can also strike training posts.
		var nearby: Node3D = W.nearest(7.0)
		if nearby:
			target = nearby.global_position
	else:
		target = tg.global_position
	Fx.number(W, h.global_position + Vector3(0, 3.3, 0), "奥义", col, 110)
	Fx.ring(W, h.global_position, 3.6, col, 0.5)
	Fx.burst(W, h.global_position + Vector3(0, 0.4, 0), 36, col, 8.0, 0.7, 2.0)
	W.slowmo(0.5, 0.3)
	W.shake(0.4)
	Sfx.play("boom")
	W.cine(h.global_position, 0.55, "奥义·" + str(A[0]), sect, col, false)      # named, but the view stays where the player set it
	var face: float = h.facing
	W.delay(0.2, func(): _spirit(h, k, sect, target, face))

static func _area(c: Vector3, R: float, mul: float, kb: float, col: Color, each := Callable(), cone := -1.0, face := 0.0) -> void:
	var W = Game.world
	for e in W.foes():
		var dv: Vector3 = e.global_position - c
		dv.y = 0.0
		var d := dv.length()
		if d >= R + e.hit_radius:
			continue
		if cone > 0.0 and d > 1.2 and absf(angle_difference(atan2(dv.x, dv.z), face)) > cone:
			continue
		W.hit(e, Game.attack() * mul, kb, dv.normalized() if d > 0.01 else Vector3(sin(face), 0, cos(face)), true, {"col": col, "hs": 0.12, "sk": "", "nofx": true})
		if each.is_valid() and is_instance_valid(e) and not e.dead:
			each.call(e)

static func _line(c: Vector3, face: float, ln: float, hw: float, mul: float, kb: float, col: Color, each := Callable()) -> void:
	var W = Game.world
	var f := Vector3(sin(face), 0, cos(face))
	for e in W.foes():
		var dv: Vector3 = e.global_position - c
		dv.y = 0.0
		var along := dv.dot(f)
		var side := absf(dv.x * f.z - dv.z * f.x)
		if along > -0.5 and along < ln + e.hit_radius and side < hw + e.hit_radius:
			W.hit(e, Game.attack() * mul, kb, f, true, {"col": col, "hs": 0.12, "sk": "", "nofx": true})
			if each.is_valid() and is_instance_valid(e) and not e.dead:
				each.call(e)

## the spirit beast itself: the picture, then its blow a beat later
static func _spirit(h, k: String, sect: String, target: Vector3, face: float) -> void:
	var W = Game.world
	if h.dead:
		return
	var A: Array = AO[sect]
	var col: Color = A[2]
	var at: Vector3 = h.global_position
	var f := Vector3(sin(face), 0, cos(face))
	var m: float = Game.sk_mul(k)
	var atk := Game.attack()
	SpiritFx.spawn(W, str(A[1]), at, face, target, col, 1.15)
	Sfx.play("skill")
	var wait := 0.28
	match sect:
		"武当":
			W.delay(wait, func():
				Fx.slash(W, at, face, 6.5, 2.4, col, 0.3, 1.2)
				_area(at, 6.5, 1.4 * m, 10.0, col, func(e): e.afflict("stun", 1.6), 1.25, face))
		"少林":
			var c := at + f * 4.6
			W.delay(wait, func():
				ElemFx.quake(W, c, 4.0, col)
				Fx.burst(W, c + Vector3(0, 0.6, 0), 36, col, 10.0, 0.5)
				W.shake(0.7)
				_area(c, 3.4, 1.6 * m, 14.0, col, func(e): e.afflict("break", 8.0)))
		"峨眉":
			W.delay(wait, func():
				Fx.ring(W, at, 5.6, col, 0.5)
				Fx.ring(W, at, 3.4, Color.WHITE, 0.35)
				Fx.burst(W, at + Vector3(0, 1.0, 0), 44, col, 9.0, 0.8, 2.0)
				_area(at, 5.6, 1.3 * m, 4.0, col, func(e): e.afflict("freeze", 2.4)))
		"血蝎教":
			W.delay(0.5, func():
				ElemFx.quake(W, target, 2.8, col)
				Fx.burst(W, target + Vector3(0, 0.5, 0), 28, Color(0.55, 1.0, 0.29), 8.0, 0.6)
				W.shake(0.8)
				_area(target, 2.5, 2.4 * m, 6.0, col, func(e):
					e.afflict("poison", 5.0, atk * 0.4 * m)
					e.afflict("bleed", 5.0, atk * 0.3 * m)))
		"怒涛刀堂":
			for i in 4:
				W.delay(wait + i * 0.09, func():
					var p := at + f * (2.0 + i * 2.6)
					Fx.ring(W, p, 2.2, col, 0.4)
					Fx.burst(W, p + Vector3(0, 0.5, 0), 12, col, 7.0, 0.5, 2.0))
			W.delay(wait + 0.1, func():
				W.shake(0.6)
				_line(at, face, 10.5, 1.5, 1.5 * m, 24.0, col))
		"杨家枪":
			W.delay(wait, func():
				Fx.beam(W, at, face, 12.5, 0.5, col, 0.3)
				W.shake(0.5)
				_line(at, face, 12.5, 0.9, 2.0 * m, 6.0, col, func(e): e.afflict("bleed", 4.0, atk * 0.3 * m)))
		"恒山":
			W.delay(wait, func():
				var st := Game.state
				var heal := float(st["mhp"]) * 0.15
				st["hp"] = minf(float(st["mhp"]), float(st["hp"]) + heal)
				Fx.number(W, h.global_position + Vector3(0, 2.9, 0), "+%d" % int(heal), Color(0.5, 1.0, 0.6), 80)
				Fx.ring(W, at, 4.8, col, 0.5)
				Game.state_changed.emit()
				_area(at, 4.8, 0.6 * m, 22.0, col))
		"星宿":
			W.delay(wait, func():
				W.add_cloud(target, 4.0, 4.0, atk * 0.3 * m)
				Fx.ring(W, target, 4.6, col, 0.5)
				_area(target, 4.6, 0.9 * m, 2.0, col, func(e): e.afflict("poison", 6.0, atk * 0.6 * m)))
		"华山", "神箭山庄":
			W.delay(wait, func():
				Fx.beam(W, at, face, 11.0, 0.7, col, 0.3)
				W.shake(0.5)
				_line(at, face, 11.0, 1.5, 1.8 * m, 8.0, col, func(e):
					e.afflict("bleed", 4.0, atk * 0.3 * m)
					e.afflict("stun", 1.2)))
		"丐帮":
			W.delay(0.5, func():
				ElemFx.quake(W, target, 4.2, col)
				Fx.burst(W, target + Vector3(0, 0.6, 0), 34, col, 10.0, 0.5)
				W.shake(0.9)
				Sfx.play("thump")
				_area(target, 3.8, 2.0 * m, 12.0, col, func(e):
					e.afflict("break", 8.0)
					e.afflict("stun", 1.2)))
		"唐门":
			W.delay(0.55, func():
				Fx.ring(W, target, 3.6, col, 0.45)
				Fx.burst(W, target + Vector3(0, 0.8, 0), 30, col, 7.0, 0.6)
				_area(target, 3.4, 1.4 * m, 2.0, col, func(e):
					e.afflict("poison", 6.0, atk * 0.5 * m)
					e.afflict("seal", 2.0)))
		"昆仑":
			var c2 := at + f * 4.6
			W.delay(wait, func():
				Fx.ring(W, c2, 4.2, col, 0.45)
				Fx.burst(W, c2 + Vector3(0, 0.6, 0), 40, col, 9.0, 0.7, 2.0)
				W.shake(0.6)
				_area(c2, 3.8, 1.5 * m, 6.0, col, func(e): e.afflict("freeze", 2.6)))

# ---------------------------------------------------------------- bosses in three stages
static func boss_stage(e: Enemy) -> void:
	var W = Game.world
	if Coop.on:
		Coop.I.staged(e)
	e.stage += 1
	e.strung = 0
	var n := e.stage
	var col := Color(1.0, 0.63, 0.25) if n == 2 else Color(1.0, 0.29, 0.23)
	var nm: String = Lang.t(str(e.d["n"])) if Lang.en else str(e.d["n"]).split(" ")[-1]
	if e.chief != "":
		nm = Lang.t(Wilds.chief_name(e.chief))
	e.iv = 1.2
	e.wait_t = 0.0
	e.poise = 0.0
	e.guard_t = GUARD
	e.stun = 0.0
	e.down = 0.0
	e.dazed = 0.0
	e.sg = 0.0
	e._interrupt()
	e.st = "rec"
	e.t = 1.0
	e.cur_anim = ""
	e._play("Sword_Idle", 0.1)
	e.spk = 1.1 if n == 2 else 1.22
	e.cdk = 0.85 if n == 2 else 0.7
	if e.mvp:
		e.spk *= float(MVP[Game.diff()][3])
		e.cdk *= float(MVP[Game.diff()][4])
	var top := 10
	var arc := {}
	for at in e.d["atks"]:
		if at.has("d"):
			top = maxi(top, int(at["d"]))
		if at["ty"] == "arc" and arc.is_empty():
			arc = at
	var tip := ""
	var lesson := str(Tactics.LESSON.get(e.chief, "")) if e.chief != "" else ""
	if e.mvp and e.chief == "" and n == 2:
		# 回环: where the first stage's slam could be waited out, a second blow now falls
		var slams: Array = e.d["atks"].filter(func(x): return x["ty"] == "slam")
		if slams.is_empty():
			slams = [{"ty": "slam", "r": 4.0, "w": 0.95, "rec": 0.9, "d": int(round(top * 1.05))}]
			e.d["atks"].append(slams[0])
		for s in slams:
			s["then"] = Tactics.ring_after(s)
	if n == 2:
		if lesson == "ring":
			tip = Lang.t("%s杀性大起，剑雨漫天：看准地上的圈再走。") % nm
		elif BOSS_SPIRIT.has(e.kind):
			var sp: Dictionary = BOSS_SPIRIT[e.kind].duplicate()
			sp["ty"] = "spirit"
			sp["rec"] = 0.9
			sp["d"] = int(round(top * 1.35))
			e.d["atks"].append(sp)
			tip = Lang.t("%s唤出了%s！地上的红圈拼不得，只能闪开。") % [nm, Lang.t(str(AO[sp["sect"]][0]))]
		elif not arc.is_empty():
			var fl: Dictionary = arc.duplicate()
			fl["ch"] = 2
			e.d["atks"].append(fl)
			tip = Lang.t("%s使出连斩：一连三刀，黄圈可以一刀一刀拼回去。") % nm
		if e.mvp:
			# 剑雨: the ground itself is no longer safe to stand on
			e.d["atks"].push_front({"ty": "blast", "r": 2.1, "w": 1.05, "rec": 0.7, "n": 5, "d": int(round(top * 0.9)), "col": col.to_rgba32() >> 8})
	else:
		if e.mvp and not e.d["atks"].any(func(x): return x["ty"] == "summon"):
			e.d["atks"].append({"ty": "summon", "k": "scorpion" if e.kind == "shen" else "bandit", "w": 0.7, "rec": 0.8})
		for at in e.d["atks"]:
			if at.has("d"):
				at["d"] = int(round(float(at["d"]) * 1.15))
		e.d["atks"].append({"ty": "nova", "r": 3.0, "w": 0.9, "rec": 1.0, "d": int(round(top * 0.9))})
		if e.mvp and not arc.is_empty() and not e.d["atks"].any(func(x): return x.has("ch")):
			var cuts: Dictionary = arc.duplicate()
			cuts["ch"] = 2
			e.d["atks"].append(cuts)
		tip = Lang.t("%s背水一战：出手更快更重，还会向四面放出剑气。") % nm
		if not e.rage:
			e.rage = true
			e.heat()
	Fx.ring(W, e.global_position, 7.0, col, 0.6)
	Fx.ring(W, e.global_position, 4.0, Color.WHITE, 0.4)
	Fx.burst(W, e.global_position + Vector3(0, 1.2 * e.sc, 0), 44, col, 10.0, 0.8, 2.0)
	Fx.number(W, e.global_position + Vector3(0, 3.2 * e.sc, 0), "第二重" if n == 2 else "第三重", col, 104)
	W.shake(0.8)
	W.slowmo(0.6, 0.3)
	Sfx.play("boom")
	Sfx.play("thump")
	var hero = W.hero
	var to: Vector3 = hero.global_position - e.global_position
	to.y = 0.0
	if to.length() < 7.0:
		hero.shove(to.normalized() * 13.0)
	hero.invulnerable = maxf(hero.invulnerable, 1.0)
	if e.long and not hero.dead:
		var st := Game.state
		var back := float(st["mhp"]) * float(Tactics.BREATH[e.intensity])
		st["hp"] = minf(float(st["mhp"]), float(st["hp"]) + back)
		Fx.number(W, hero.global_position + Vector3(0, 2.4, 0), "+%d" % int(back), Color(0.55, 1.0, 0.6), 80)
		Game.state_changed.emit()
	W.cine(e.global_position, 0.9, "真气暴涨" if n == 2 else "背水一战", nm, col, e.chief == "")
	if tip != "":
		Game.say(tip)

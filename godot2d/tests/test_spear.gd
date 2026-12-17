extends Node
## The spear and staff moves baked from the 3D clips, in a real fight: the combo,
## 回马枪, 千星乱刺 and foes with spears and staves. Usage: -- <folder>
var M: Node
var f := 0
var q: Array = []
var wait := 0
var out := "."

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() else "."
	M = load("res://main.tscn").instantiate()
	add_child(M)
	q.append(func(): G.U._start(false); wait = 60)
	q.append(func(): G.U.close_dlg(); M.load_area("bamboo"); wait = 30)
	for w in ["w8", "w10"]:
		var ww: String = w
		q.append(func():
			if not G.S.inv.has(ww):
				G.S.inv.append(ww)
			G.equip(ww)
			_fight(["escort", "monk", "bandit"])
			wait = 10)
		for i in 10:
			var ii := i
			q.append(func(): M.IN.atkP = true; wait = 5)
			q.append(func(): get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [out, ww, ii]); wait = 4)
	for k in ["star", "qianxing"]:
		var kk: String = k
		q.append(func():
			_fight(["escort", "monk", "bandit"])
			G.S.sk = [kk]
			G.S.sl[kk] = {"lv": 10, "xp": 0}
			G.S.qi = 999.0
			M.P.cd = {}
			G.U.build_skills()
			wait = 10)
		q.append(func(): M.IN.skP = 0; wait = 6)
		for i in 6:
			var ii := i
			q.append(func(): get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [out, kk, ii]); wait = 9)
	q.append(func():
		_fight(["escort", "monk", "escort", "monk"])
		for e in M.EN:
			e.cd = 0.0
		wait = 30)
	for i in 12:
		var ii := i
		q.append(func(): G.S.hp = 9999.0; get_viewport().get_texture().get_image().save_png("%s/foes_%02d.png" % [out, ii]); wait = 12)
	q.append(func(): print("DONE"); get_tree().quit())

func _fight(ks: Array) -> void:
	for e in M.EN:
		if not e.dead:
			e.hp = 0
			M.kill_enemy(e, true)
	M.fight = null
	M.P.x = 0.0
	M.P.z = 0.0
	M.P.face = PI * 0.5
	G.S.hp = 9999.0
	M.start_fight({"ks": ks, "x": 3.0, "z": 0.5})

func _process(_d: float) -> void:
	f += 1
	if G.U and G.U.dl != null and f > 100:
		G.U.close_dlg()
	if wait > 0:
		wait -= 1
		return
	if q.size():
		var c: Callable = q.pop_front()
		c.call()

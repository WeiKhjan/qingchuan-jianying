extends Node
## The bar's slots: arts can be put on a chosen slot, traded between slots, and the
## 武学 tab builds with its slot strip.
var M: Node
var fails := 0
var out := ""

func ok(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("FAIL " + m)

func secs(t: float) -> void:
	await get_tree().create_timer(t).timeout

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size():
		out = a[0]
	M = load("res://main.tscn").instantiate()
	add_child(M)
	await secs(0.6)
	G.U._start(false)
	await secs(1.0)
	G.U.close_dlg()
	var all := ["dash", "arc", "palm", "claw", "bell", "star"]
	G.S.known = all.slice(0, 6)
	G.S.sk = all.slice(0, 3)
	G.U.build_skills()
	var a0: String = all[0]
	var a1: String = all[1]
	var a2: String = all[2]
	var a4: String = all[4]
	G.slot_art(a0, 2)
	ok(G.S.sk == [a2, a1, a0], "two arts on the bar trade places")
	G.slot_art(a4, 1)
	ok(G.S.sk == [a2, a4, a0], "a new art takes the slot over")
	G.slot_art(a1, 3)
	ok(G.S.sk == [a2, a4, a0, a1], "an empty slot is filled")
	G.slot_art(a2, 3)
	ok(G.S.sk == [a1, a4, a0, a2], "trading with the last slot")
	G.slot_art("nope", 0)
	G.slot_art("claw", 0)
	ok(G.S.sk == [a1, a4, a0, a2], "a talon skill cannot replace a sword binding")
	ok(G.S.sk.size() == 4 and G.U.SKB.size() == 4 and G.U.SKB[0].k == a1, "the buttons follow the bar")
	G.U.coarse = false
	G.U.menu_tab = "s"
	G.U.open_menu()
	await secs(0.5)
	G.U.slot_sel = 1
	G.U.render_menu()
	await secs(0.4)
	if out != "":
		get_viewport().get_texture().get_image().save_png(out + "/slots_menu.png")
	G.U.hide_ov()
	await secs(0.4)
	if out != "":
		get_viewport().get_texture().get_image().save_png(out + "/slots_hud.png")
	print("DONE fails=" + str(fails))
	get_tree().quit()

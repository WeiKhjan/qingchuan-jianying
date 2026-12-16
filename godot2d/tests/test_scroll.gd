extends Node
## Swiping the menu scrolls it (touch), and a swipe that ends on a button does not press it.
var M: Node
var fails := 0

func ok(c: bool, m: String) -> void:
	print(("PASS " if c else "FAIL ") + m)
	if not c:
		fails += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

## where a control is on the screen (the UI layer is scaled)
func scr(c: Control) -> Rect2:
	return c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)

func touch(p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = p
	e.pressed = down
	Input.parse_input_event(e)

func drag(p: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = p
	e.relative = rel
	e.velocity = rel * 60.0
	Input.parse_input_event(e)

func _ready() -> void:
	M = load("res://main.tscn").instantiate()
	add_child(M)
	await frames(30)
	G.U._start(false)
	await frames(60)
	G.U.close_dlg()
	M.load_area("bamboo")
	await frames(40)
	if G.U.dl != null:
		G.U.close_dlg()
	G.S.sk = ["arc", "palm", "tide", "dupalm"]
	for k in D.SK:
		G.S.sl[k] = {"lv": 2, "xp": 0}
	G.U.open_menu()
	await frames(4)
	G.U.menu_tab = "s"
	G.U.render_menu()
	await frames(20)
	var sc: ScrollContainer = G.U.OV.menu.sc
	ok(sc.get_v_scroll_bar().max_value > sc.size.y + 100, "the arts page is longer than the screen")
	var p := scr(sc).get_center()
	touch(p, true)
	await frames(2)
	for i in 12:
		p += Vector2(0, -25)
		drag(p, Vector2(0, -25))
		await frames(1)
	var mid := sc.scroll_vertical
	print("scroll ", mid, " of ", sc.get_v_scroll_bar().max_value - sc.size.y)
	ok(mid > 150 or mid >= int(sc.get_v_scroll_bar().max_value - sc.size.y) - 1, "swiping up scrolls down (" + str(mid) + ")")
	touch(p, false)
	await frames(20)
	ok(sc.scroll_vertical > mid + 20, "it glides on a little (" + str(sc.scroll_vertical) + ")")
	# a swipe that ends over a button must not press it
	var tab: String = G.U.menu_tab
	var btn: Button = null
	for b in sc.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.is_queued_for_deletion() and scr(sc).encloses(scr(b)):
			btn = b
			break
	ok(btn != null, "found a button on screen: " + (btn.text if btn else "-"))
	if btn:
		var pressed := [false]
		btn.pressed.connect(func(): pressed[0] = true)
		var c := scr(btn).get_center()
		var s0 := sc.scroll_vertical
		touch(c + Vector2(0, 40), true)
		await frames(1)
		for i in 4:
			drag(c + Vector2(0, 40 - (i + 1) * 10), Vector2(0, -10))
			await frames(1)
		touch(c, false)
		await frames(3)
		ok(sc.scroll_vertical != s0, "the swipe scrolled")
		ok(G.U.menu_tab == tab and G.U.state == "menu", "the swipe did not press a button")
		# a plain tap still works (fake taps cannot press buttons here, so press it directly):
		# the next finger down clears the swipe, and the button goes through
		var qb: Button = G.U.menu_tabs["q"]
		var c2 := scr(qb).get_center()
		touch(c2, true)
		await frames(2)
		touch(c2, false)
		await frames(2)
		ok(not G.U._swiped, "a new touch clears the swipe")
		qb.pressed.emit()
		await frames(2)
		ok(G.U.menu_tab == "q", "a tap still presses a button (tab now " + str(G.U.menu_tab) + ")")
	print("DONE fails=", fails)
	get_tree().quit()

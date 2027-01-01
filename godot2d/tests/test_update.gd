extends Node
## 检查更新 on the settings page.
var fails := 0
var n := 0
func ok(c: bool, t: String) -> void:
	n += 1
	if not c: fails += 1
	print(("PASS " if c else "FAIL ") + t)
func wait(t: float) -> void: await get_tree().create_timer(t, true, false, true).timeout
func _ready() -> void:
	var M = load("res://main.tscn").instantiate()
	add_child(M)
	for i in 3: await get_tree().process_frame
	while M.preparing: await get_tree().process_frame
	G.U._start(false)
	await wait(0.3)
	G.U.close_dlg()
	await run()
	await A.drain()
	print("UPDATE %s: %d checks, %d failed" % ["PASSED" if fails == 0 else "FAILED", n, fails])
	get_tree().quit(1 if fails else 0)
func run() -> void:
	var UI = G.U
	var u: Update = UI.update
	var seen := []
	u.changed.connect(func(): seen.append(u.state))
	ok(u.state == Update.IDLE and u.button_text() == "检查更新" and u.line() == "", "nothing is asked until the button is pressed")
	UI.menu_tab = "o"; UI.open_menu(); UI.render_menu()
	await wait(0.2)
	ok(find(UI) != null and not find(UI).disabled, "the settings page has the button")
	# ---- a stand-in for the download page, which sends the asker on to another address first
	var s := TCPServer.new()
	ok(s.listen(18099, "127.0.0.1") == OK, "the stand-in listens")
	u.page = "http://127.0.0.1:18099/a/"
	for c in [["2031.05.06.0708", "2030.01.01.0000", Update.NEWER], ["2030.01.01.0000", "2030.01.01.0000", Update.NEWEST],
			["2029.12.31.2359", "2030.01.01.0000", Update.NEWEST], ["<html>sign in</html>", "2030.01.01.0000", Update.FAILED],
			["404", "2030.01.01.0000", Update.FAILED], ["2031.05.06.0708", "dev", Update.NEWER]]:
		ProjectSettings.set_setting("release/build", c[1])
		if u.state == Update.NEWER: u.ask()      # the button would go to the download
		else: find(UI).pressed.emit()
		ok(u.state == Update.ASKING and u.button_text() == "正在检查……", "it asks")
		await get_tree().process_frame
		ok(find(UI).disabled, "and cannot be pressed twice")
		await serve(s, c[0], u)
		ok(u.state == c[2], "mine %s, theirs %s: %s" % [c[1], c[0], u.button_text() + " " + u.line()])
		await get_tree().process_frame
		ok(find(UI) != null and not find(UI).disabled and find(UI).text == u.button_text(), "the page shows it")
	u.page = "http://127.0.0.1:18098/"
	u.ask()
	var t := 0
	while u.state == Update.ASKING and t < 600:
		t += 1; await get_tree().process_frame
	ok(u.state == Update.FAILED and u.line() != "", "no one there: it says so")
	for o in Update.FILES:
		ok(Update.file_at(o).begins_with(Update.PAGE) and "QingchuanJianying2D-" in Update.file_at(o), Update.file_at(o))
	ok(Update.file_at("Android").ends_with("-Android.apk"), "a phone is sent to the APK")
	s.stop()
	ProjectSettings.set_setting("release/build", "dev")

func find(n: Node) -> Button:
	return n.find_child("UpdateButton", true, false) as Button

func serve(s: TCPServer, what: String, u: Update) -> void:
	var asked := []
	var t := 0
	while u.state == Update.ASKING and t < 900:
		t += 1
		await get_tree().process_frame
		if not s.is_connection_available(): continue
		var p := s.take_connection()
		while p.get_available_bytes() == 0 and t < 900:
			t += 1; p.poll(); await get_tree().process_frame
		var q := p.get_utf8_string(p.get_available_bytes()).get_slice(" ", 1)
		asked.append(q)
		var r := ""
		if q.begins_with("/a/"): r = "HTTP/1.1 302 Found\r\nLocation: http://127.0.0.1:18099/b\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"
		elif what == "404": r = "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"
		else: r = "HTTP/1.1 200 OK\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s" % [what.length() + 1, what + "\n"]
		p.put_data(r.to_utf8_buffer())
		for i in 3: await get_tree().process_frame
		p.disconnect_from_host()
	ok(asked.size() == 2 and "/a/version.txt?t=" in asked[0], "the file is asked for, and the way is followed: %s" % str(asked))

extends Node
## The touch controls as a phone shows them, at whatever window size the test is
## run with (try a square folding-phone screen). Usage: -- <file.png>
var M: Node
var f := 0

func _ready() -> void:
	M = load("res://main.tscn").instantiate()
	add_child(M)

func _process(_d: float) -> void:
	f += 1
	if f == 5:
		G.U.hide_ov()
		M.start_game(false)
	if f == 65:
		G.U.close_dlg()
		M.load_area("bamboo")
	if f == 100:
		G.U.coarse = true
		G.U.layout()
		M.start_fight({"ks": ["bandit", "brute"], "x": 3.0, "z": 2.0})
	if f == 150:
		var a := OS.get_cmdline_user_args()
		get_viewport().get_texture().get_image().save_png(a[0] if a.size() else "touch.png")
		get_tree().quit()

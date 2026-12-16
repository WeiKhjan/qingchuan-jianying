extends Node
## Pictures of the body through each move, as contact sheets. Usage: -- <folder>
var out := ""

func sheet(name: String, look: Dictionary, rows: Array) -> void:
	var root := Node2D.new()
	add_child(root)
	var bg := ColorRect.new()
	bg.color = Color("#8fae6a"); bg.size = Vector2(1280, 720)
	root.add_child(bg)
	var Ch = load("res://scripts/chara.gd")
	var y := 110.0
	for r in rows:
		var n := 12
		for i in n:
			var c := Node2D.new()
			c.set_script(Ch)
			root.add_child(c)
			c.setup(look.duplicate())
			c.scale = Vector2(3.2, 3.2)
			c.position = Vector2(60 + i * 104, y)
			c.face = r[2]
			c.still = false
			if r[0] == "walk":
				c.mv = 1.0; c.ph = i * TAU / n
			elif r[0] != "idle":
				c.act = {"ty": r[0], "p": float(i) / (n - 1), "dir": r[1]}
			c.set_process(false)
			c.queue_redraw()
		y += 138
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	root.queue_free()
	await get_tree().process_frame

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() else "."
	var sw := {"robe": 0x3d6fa8, "trim": 0xe8d8b0, "wep": "sword", "hat": "straw", "hatC": 0xb8a05a}
	var E := PI * 0.5
	await sheet("a1", sw, [["slash", 1, E], ["thrust", 1, E], ["heavy", 1, E], ["walk", 1, E], ["slash", 1, 0.0]])
	await sheet("a2", sw, [["punch", 1, E], ["palm", 1, E], ["smash", 1, E], ["kick", 1, E], ["brace", 1, 0.0]])
	await sheet("a3", sw, [["cloud", 1, E], ["point", 1, E], ["throw", 1, 0.0], ["pray", 1, 0.0], ["walk", 1, 0.0]])
	var sp := {"robe": 0xa8262a, "trim": 0xf0e0c0, "wep": "spear", "long": true, "hair": 0x120b0c}
	await sheet("a4", sp, [["thrust", 1, E], ["slash", 1, -E], ["heavy", 1, E], ["spin", 1, E], ["back", 1, E]])
	print("DONE")
	get_tree().quit()

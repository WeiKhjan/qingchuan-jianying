extends Node
## Contact sheets of the moves baked from the 3D clips, 12 steps each, side on and
## facing the viewer. Usage: -- <folder> [weapon] [clip,clip,...]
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
		var lb := Label.new()
		lb.text = r[0]; lb.position = Vector2(4, y - 104); lb.add_theme_color_override("font_color", Color.BLACK)
		root.add_child(lb)
		var n := 9
		for i in n:
			var c := Node2D.new()
			c.set_script(Ch)
			root.add_child(c)
			c.setup(look.duplicate())
			c.scale = Vector2(3.2, 3.2)
			c.position = Vector2(40 + i * 100, y)
			c.face = r[1]
			c.still = false
			c.act = {"ty": "clip", "c": r[0], "p": float(i) / (n - 1), "hp": 0.4}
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
	var wep := a[1] if a.size() > 1 else "sword"
	var clips: Array = Array(a[2].split(",")) if a.size() > 2 else ["Spear_Thrust_A", "Spear_Thrust_B", "Spear_Lunge"]
	var look := {"robe": 0x3d6fa8, "trim": 0xe8d8b0, "wep": wep}
	var E := PI * 0.5
	var i := 0
	while i < clips.size():
		var rows := []
		for c in clips.slice(i, i + 2):
			rows.append([c, E])
			rows.append([c, 0.0])
		await sheet("%s_%d" % [wep, i / 2], look, rows)
		i += 2
	print("DONE")
	get_tree().quit()

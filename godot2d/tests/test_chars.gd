extends Node2D
var Chara := preload("res://scripts/chara.gd")
var frames := 0
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/shots/"))
	RenderingServer.set_default_clear_color(Color("#9fb46a"))
	var keys := D.LOOK.keys()
	keys.push_front("hero")
	var i := 0
	for k in keys:
		for f in [0.0, PI, PI / 2, -PI / 2]:
			var c := Node2D.new()
			c.set_script(Chara)
			add_child(c)
			var look: Dictionary = G.player_look() if k == "hero" else D.LOOK[k]
			c.setup(look)
			c.face = f
			c.position = Vector2(20 + (i % 4) * 26 + int(i / 48) * 110, 40 + int((i / 4) % 12) * 44)
			i += 1
	var s := Node2D.new()
	s.set_script(Chara)
	add_child(s)
	s.setup({"col": 0x9a2e2e}, true)
	s.position = Vector2(400, 300)
	s.face = 0.5
	scale = Vector2(2, 2)
func _process(_d: float) -> void:
	frames += 1
	if frames == 5:
		get_viewport().get_texture().get_image().save_png("res://tests/shots/chars.png")
		get_tree().quit()

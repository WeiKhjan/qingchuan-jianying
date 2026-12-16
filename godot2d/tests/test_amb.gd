extends Node
## Ambient particles must stay put in the world when the hero (and camera) moves.
var M: Node
var step := 0
var wait := 0
var gl: Node2D
var a: Vector2
var b: Vector2

func _ready() -> void:
	M = load("res://main.tscn").instantiate()
	add_child(M)

## world positions of the particles the glow layer draws right now
func pts() -> Array:
	var cam: Vector2 = M.cam.get_screen_center_position()
	return [cam]

func _process(_d: float) -> void:
	if wait > 0:
		wait -= 1
		return
	step += 1
	match step:
		1:
			wait = 30
		2:
			G.U._start(false)
			wait = 60
		3:
			while G.U.dl != null:
				G.U.close_dlg()
			M.load_area("mountain")
			wait = 60
		4:
			gl = M.glow
			M.world.visible = false
			G.U.visible = false
			gl.set_process(false)
			gl.t = 5.0
			gl.queue_redraw()
			a = M.cam.get_screen_center_position()
			wait = 3
		5:
			get_viewport().get_texture().get_image().save_png("res://tests/shots_cave/amb_a.png")
			M.P.x += 3.0
			wait = 90
		6:
			gl.queue_redraw()
			wait = 3
		7:
			b = M.cam.get_screen_center_position()
			get_viewport().get_texture().get_image().save_png("res://tests/shots_cave/amb_b.png")
			print("CAM ", a, " ", b, " zoom ", M.cam.zoom)
			get_tree().quit()

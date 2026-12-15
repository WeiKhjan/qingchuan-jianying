extends Node
## The full sword combo, many times over, in the town: the 4th (heavy) swing closed the Android app.
var M: Node
var f := 0

func _ready() -> void:
	M = load("res://main.tscn").instantiate()
	add_child(M)

func _process(_d: float) -> void:
	f += 1
	var U = G.U
	if f == 20:
		U._start(false)
	elif f == 90:
		while U.dl != null:
			U.dl = null
		U.state = "play"
	elif f > 100 and f < 1300:
		if f % 6 == 0:
			G.W.IN.atkP = true
		if f % 120 == 0:
			print("frame ", f, " atk ", G.W.P.atk, " ghosts ", G.W.GHOSTS.size())
	elif f == 1300:
		print("COMBO DONE")
		get_tree().quit()

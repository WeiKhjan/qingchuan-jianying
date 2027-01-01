extends "res://scripts/pvp_struct.gd"
## 青川镇's practice post as the fight sees it: the wood itself is a Prop (`wood`); this
## holds the fields a blow writes to, and shows its health, the flash and its statuses.

const TINT := {"freeze": Color(0.6, 0.85, 1.25), "seal": Color(1.25, 1.1, 0.6), "burn": Color(1.35, 0.75, 0.5), "chill": Color(0.8, 0.95, 1.2), "poison": Color(0.75, 1.2, 0.6)}
var wood: Node2D

func _process(_dt: float) -> void:
	if wood == null:
		return
	var c := Color.WHITE
	for k in TINT:
		if fx.has(k):
			c = TINT[k]
			break
	if flash > 0.0 and G.S.get("flashes", true):
		c = Color(1.9, 1.8, 1.6)
	wood.modulate = c
	queue_redraw()

func _draw() -> void:
	if hp < 0.0:
		return
	var w := 26.0
	var y := -74.0
	draw_rect(Rect2(-w / 2 - 1, y - 1, w + 2, 5), Color(0.05, 0.03, 0.03, 0.8))
	draw_rect(Rect2(-w / 2, y, w * clampf(hp, 0, 1), 3), hpc)

extends Node2D
## What lies on the ground after a fight, drawn over the world: silver pieces, lumps of iron,
## and found gear in a light the colour of its grade.
const Fx := preload("res://scripts/fx.gd")
const Gear := preload("res://scripts/gear.gd")
const Icons := preload("res://scripts/combat_icons.gd")
var W: Node
var _had := false
var _tex := {}

func setup(w: Node) -> void:
	W = w

func _process(_d: float) -> void:
	var any: bool = W != null and not W.LOOT.is_empty()
	if any or _had:
		queue_redraw()
	_had = any

func _icon(id: String) -> Texture2D:
	var k: String = G.U.item_icon(D.EQ[id]) if G.U else ""
	if not _tex.has(k):
		var r := Icons.icon(k, 16)
		_tex[k] = r.texture
		r.free()
	return _tex[k]

func _draw() -> void:
	if W == null:
		return
	for o in W.LOOT:
		var g := Fx.P(o.x, o.z, 0.0)
		var p := Fx.P(o.x, o.z, o.y)
		draw_set_transform(g, 0, Vector2(1, 0.45))
		draw_circle(Vector2.ZERO, 4.0, Color(0, 0, 0, 0.22))
		draw_set_transform(Vector2.ZERO)
		match str(o.k):
			"coin":
				# a little silver ingot, turning as it falls
				var w := 3.4 * (0.55 + 0.45 * absf(cos(o.t * 9.0)))
				draw_colored_polygon(PackedVector2Array([p + Vector2(-w - 1, -2.2), p + Vector2(w + 1, -2.2), p + Vector2(w * 0.7, 2.2), p + Vector2(-w * 0.7, 2.2)]), Color(0.22, 0.2, 0.24))
				draw_colored_polygon(PackedVector2Array([p + Vector2(-w, -1.5), p + Vector2(w, -1.5), p + Vector2(w * 0.6, 1.5), p + Vector2(-w * 0.6, 1.5)]), Color(0.9, 0.92, 0.97))
				draw_line(p + Vector2(-w * 0.6, -0.9), p + Vector2(w * 0.4, -0.9), Color.WHITE, 0.7)
			"iron":
				draw_colored_polygon(PackedVector2Array([p + Vector2(-4.2, 1.8), p + Vector2(-2.6, -3.0), p + Vector2(1.8, -3.6), p + Vector2(4.4, 0.2), p + Vector2(2.2, 3.0)]), Color(0.1, 0.1, 0.14))
				draw_colored_polygon(PackedVector2Array([p + Vector2(-3.1, 1.2), p + Vector2(-1.9, -2.1), p + Vector2(1.4, -2.6), p + Vector2(3.3, 0.2), p + Vector2(1.6, 2.1)]), Color(0.44, 0.52, 0.64))
				draw_line(p + Vector2(-1.6, -1.6), p + Vector2(1.0, -2.0), Color(0.82, 0.9, 1.0), 0.8)
			"gear":
				var c := D.col(Gear.COL[o.g])
				var hi := 26.0 + 12.0 * int(o.g)
				# a shaft of light, so a find is seen from across the field
				var s := PackedVector2Array([g + Vector2(-5, 0), g + Vector2(5, 0), g + Vector2(3.5, -hi), g + Vector2(-3.5, -hi)])
				draw_polygon(s, PackedColorArray([Color(c, 0.85), Color(c, 0.85), Color(c, 0.0), Color(c, 0.0)]))
				draw_circle(p, 8.5, Color(0.08, 0.07, 0.1, 0.85), true, -1, true)
				draw_arc(p, 8.5, 0, TAU, 28, c, 1.4, true)
				draw_texture_rect(_icon(o.id), Rect2(p - Vector2(7, 7), Vector2(14, 14)), false)

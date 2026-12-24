class_name GearStrip
extends Button
## 门派争锋: the pictures of what this hero has bought, in the order bought, so it
## can be read at any time without opening the shop. Shared with godot2d (same file).

const Icons := preload("res://scripts/combat_icons.gd")

var cell := 28.0                # one picture's box, and how many to a row
var cols := 6
var gap := 3.0
var _ids: Array = []

func setup(cell_: float, cols_: int) -> GearStrip:
	cell = cell_
	cols = cols_
	focus_mode = Control.FOCUS_NONE
	for k in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(k, StyleBoxEmpty.new())
	visible = false
	return self

## show these; true when what is shown changed
func show_items(ids: Array) -> bool:
	if ids == _ids:
		return false
	_ids = ids.duplicate()
	visible = not _ids.is_empty()
	var rows := ceili(_ids.size() / float(cols))
	custom_minimum_size = Vector2(cols * (cell + gap) - gap, maxf(0.0, rows * (cell + gap) - gap))
	size = custom_minimum_size
	queue_redraw()
	return true

func _draw() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(RewardCard.PAPER, 0.92) if RewardCard.paper else Color(0.06, 0.08, 0.1, 0.8)
	box.border_color = Color(RewardCard.INK, 0.75) if RewardCard.paper else Color(RewardCard.GOLD, 0.7)
	box.set_border_width_all(1)
	box.set_corner_radius_all(4)
	for i in _ids.size():
		var r := Rect2(Vector2(i % cols, i / cols) * (cell + gap), Vector2(cell, cell))
		draw_style_box(box, r)
		if Icons.CELLS.has(_ids[i]):
			Icons.paint(self, _ids[i], r.get_center(), cell * 0.9)

## a shop button's picture; what is owned stays clear to read though it cannot be pressed
static func dress(b: Button, id: String, width: int, own: bool) -> void:
	if not Icons.CELLS.has(id):
		return
	var t := AtlasTexture.new()
	t.atlas = Icons.SHEET
	t.region = Icons.region(id)
	b.icon = t
	b.add_theme_constant_override("icon_max_width", width)
	b.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 1.0 if own else 0.55))
	if own:
		b.add_theme_color_override("font_disabled_color", Color(0.62, 1.0, 0.7))

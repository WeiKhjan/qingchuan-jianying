extends RefCounted
## Shared with godot2d by tools/bake_combat_icons.sh. The key is always the
## skill or action ID, independent of language, slot and equipped weapon;
## w_<weapon class> and g_<gear slot> picture the things in the bag; i_<id> the
## goods of the 门派争锋 shop (Pvp.ITEMS).

const SHEET := preload("res://assets/ui/combat_icons.png")
const CELL := 128
const CELLS := {
	"dash": 0, "arc": 1, "palm": 2, "claw": 3, "tide": 4, "star": 5, "bell": 6, "fly": 7,
	"lie": 8, "xuan": 9, "zhi": 10, "gui": 11, "chun": 12, "lian": 13, "dupalm": 14, "duwu": 15,
	"liuyun": 16, "chunyang": 17, "fuhu": 18, "fanyin": 19, "qingying": 20, "hanyue": 21, "xiegou": 22, "juanchao": 23,
	"qianxing": 24, "guajian": 25, "luoyan": 26, "lianhua": 27, "pofeng": 28, "xingyu": 29, "jili": 30, "hanfeng": 31,
	"binghe": 32, "attack": 33, "dodge": 34, "salve": 35, "swap": 36, "focus_foe": 37, "unlock": 38, "talk": 39,
	"xiewei": 40, "duanlang": 41, "hengsao": 42, "yunxia": 43, "dubao": 44, "chuanlin": 45, "zuibu": 46, "huixuan": 47,
	"binglao": 48, "w_sword": 49, "w_blade": 50, "w_glaive": 51, "w_spear": 52, "w_staff": 53, "w_twin": 54, "w_talon": 55,
	"g_body": 56, "g_head": 57, "g_acc": 58,
	"i_atk1": 59, "i_atk2": 60, "i_atk3": 61, "i_hp1": 62, "i_hp2": 63, "i_hp3": 64,
	"i_spd": 65, "i_cdr": 66, "i_qi": 67, "i_ls": 68, "i_rev": 69, "i_sge": 70,
	"w_bow": 71, "lianzhu": 72, "chuanyun": 73, "jianyu": 74,
}

static func region(id: String) -> Rect2:
	var i: int = CELLS[id]
	return Rect2((i % 8) * CELL, (i >> 3) * CELL, CELL, CELL)

## The HUD redraws every frame. Draw directly from the sheet without creating
## a texture or control for each press, cooldown tick or change of focus.
static func paint(canvas: CanvasItem, id: String, center: Vector2, width: float, alpha := 1.0, pressed := false) -> void:
	var extent := Vector2.ONE * width * (0.91 if pressed else 1.0)
	var pos := center - extent * 0.5
	var src := region(id)
	canvas.draw_texture_rect_region(SHEET, Rect2(pos + Vector2(0, width * 0.04), extent), src, Color(0.02, 0.035, 0.08, alpha * 0.9))
	canvas.draw_texture_rect_region(SHEET, Rect2(pos, extent), src, Color(1, 1, 1, alpha))

## The picture of a weapon class (sword, blade, spear...) or "" when there is none.
static func weapon(cls: String) -> String:
	return "w_" + cls if CELLS.has("w_" + cls) else ""

## An art that cannot be used with what is in hand: the weapon it asks
## for, in a red ring.
static func paint_need(canvas: CanvasItem, cls: String, center: Vector2, width: float, alpha := 1.0) -> void:
	canvas.draw_arc(center, width * 0.56, 0, TAU, 40, Color(0.95, 0.42, 0.32, 0.9 * alpha), maxf(2.0, width * 0.05), true)
	var w := weapon(cls)
	if w != "":
		paint(canvas, w, center, width, 0.95 * alpha)

## The weapon-swap button: the weapon in hand, with small swap arrows in a corner.
static func paint_swap(canvas: CanvasItem, cls: String, center: Vector2, width: float, alpha := 1.0, pressed := false) -> void:
	var w := weapon(cls)
	if w == "":
		paint(canvas, "swap", center, width, alpha, pressed)
		return
	paint(canvas, w, center - Vector2(width, width) * 0.05, width * 0.92, alpha, pressed)
	paint(canvas, "swap", center + Vector2(width, width) * 0.3, width * 0.42, alpha, pressed)

## A short second-press cue sits below the picture while the move is available.
static func followup(canvas: CanvasItem, font: Font, center: Vector2, radius: float, word: String, alpha := 1.0) -> void:
	var fs := int(radius * 0.55)
	var w := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if w > radius * 1.4:
		fs = maxi(10, int(fs * radius * 1.4 / w))
		w = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := center + Vector2(-w * 0.5, radius * 0.76)
	canvas.draw_string_outline(font, pos, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.02, 0.05, 0.09, alpha))
	canvas.draw_string(font, pos, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.78, 1, 0.93, alpha))

static func icon(id: String, width: float) -> TextureRect:
	var tile := AtlasTexture.new()
	tile.atlas = SHEET
	tile.region = region(id)
	tile.filter_clip = true
	var view := TextureRect.new()
	view.texture = tile
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.custom_minimum_size = Vector2.ONE * width
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return view

class_name SectStage
extends Control
## The screens where a sect is chosen (story, 同道共战, 门派争锋): the hero drawn in
## that sect's body, robe and weapon, breathing and turning, and every few
## seconds showing a stroke or two of the weapon.

const Chara := preload("res://scripts/chara.gd")
## The strokes each weapon shows, as the poses the figure already knows.
const MOVES := {
	"sword": [{"ty": "slash", "dir": 1}, {"ty": "slash", "dir": -1}, {"ty": "thrust", "dir": 1}],
	"blade": [{"ty": "heavy", "dir": 1}, {"ty": "slash", "dir": 1}],
	"glaive": [{"ty": "heavy", "dir": 1}, {"ty": "spin", "dir": 1}],
	"spear": [{"ty": "clip", "c": "Spear_Thrust_A", "hp": 0.42, "dir": 1}, {"ty": "clip", "c": "Spear_Lunge", "hp": 0.45, "dir": 1}],
	"staff": [{"ty": "clip", "c": "Spear_Thrust_A", "hp": 0.42, "dir": 1}, {"ty": "spin", "dir": 1}, {"ty": "heavy", "dir": 1}],
	"claw": [{"ty": "clip", "c": "Melee_Hook", "hp": 0.4, "dir": 1}, {"ty": "clip", "c": "Punch_Jab", "hp": 0.4, "dir": 1}, {"ty": "clip", "c": "Melee_Uppercut", "hp": 0.4, "dir": 1}],
	"twin": [{"ty": "slash", "dir": 1}, {"ty": "slash", "dir": -1}, {"ty": "spin", "dir": 1}],
	"bow": [{"ty": "draw", "hp": 0.5, "dir": 1}, {"ty": "draw", "hp": 0.5, "dir": 1}, {"ty": "draw", "hp": 0.62, "dir": 1}],
}
const MOVE_T := 0.6

var ch: Node2D
var col := Color("f3cf7a")
var wep := "sword"
var _key := ""
var _t := 0.0
var _next := 1.2
var _move = null
var _mt := 0.0
var _n := 0

## The look a sect's disciple wears, with the weapon that sect fights with.
static func look_of(sec: String) -> Dictionary:
	var L := {"robe": 0x3d6fa8, "trim": 0xeadcbc, "scarf": 0xb8322a, "wep": str(Pvp.BOT_WEP.get(sec, "sword")), "hat": null, "skin": 0xe2b892, "hair": 0x15110e}
	L.merge(G.SECT_LOOK.get(sec, {}), true)
	return L

func _init(px := Vector2(150, 200)) -> void:
	custom_minimum_size = px
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	ch = Node2D.new()
	ch.set_script(Chara)
	add_child(ch)
	resized.connect(_place)

func show_sect(sec: String, c := Color("f3cf7a")) -> void:
	show_look(look_of(sec), c)

func show_look(look: Dictionary, c := Color("f3cf7a")) -> void:
	col = c
	queue_redraw()
	var key := JSON.stringify(look)
	if key == _key:
		return
	_key = key
	wep = str(look.get("wep", "sword"))
	ch.setup(look, false, 1.0)
	_n = 0
	_move = null
	ch.act = null
	_next = 0.9
	_place()

func _place() -> void:
	var h := size.y if size.y > 0 else custom_minimum_size.y
	var w := size.x if size.x > 0 else custom_minimum_size.x
	ch.position = Vector2(w * 0.5, h * 0.86)
	var s := h / 66.0 * float(ch.o.get("scale", 1.0))
	ch.scale = Vector2(s, s)

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_t += dt
	if _move != null:
		# A stroke, side on so the weapon reads.
		_mt += dt
		var a: Dictionary = (_move as Dictionary).duplicate()
		a["p"] = clampf(_mt / MOVE_T, 0.0, 1.0)
		ch.act = a
		ch.face = PI * 0.5
		if _mt >= MOVE_T:
			_move = null
			ch.act = null
	else:
		# Front on, turning a little now and then to show the robe from the side.
		ch.face = sin(_t * 0.6) * 1.15
		_next -= dt
		if _next <= 0.0:
			var ms: Array = MOVES.get(wep, MOVES["sword"])
			_move = ms[_n % ms.size()]
			_n += 1
			_mt = 0.0
			_next = 2.8

func _draw() -> void:
	var w := size.x
	var h := size.y
	# a soft ring of the sect's colour underfoot
	var c := Vector2(w * 0.5, h * 0.86)
	var pts := PackedVector2Array()
	for i in 41:
		var a := TAU * i / 40.0
		pts.append(c + Vector2(cos(a) * w * 0.36, sin(a) * h * 0.06))
	draw_colored_polygon(pts, Color(0, 0, 0, 0.28))
	draw_polyline(pts, Color(col, 0.85), 3.0, true)

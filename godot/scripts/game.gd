extends Node
## Game state shared by every area: the save data, the data tables ported from
## the browser game, and the signals the HUD and areas listen to.
## (Autoload "Game".)

signal state_changed
signal toast(text: String)
signal area_requested(id: String, from: String)

const SAVE := "user://save.json"
const VERSION := 1

## Collision layers (bit values). Names are also set in project.godot.
const L_WORLD := 1
const L_ACTOR := 2
const L_INTERACT := 4

var state := {}
var skills := {}
var weapon_classes := {}
var gear := {}
var enemies := {}
var drops := {}
var sects := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	skills = _table("skills")
	weapon_classes = _table("weapon_classes")
	gear = _table("gear")
	enemies = _table("enemies")
	drops = _table("drops")
	sects = _table("sects")
	if not load_game():
		state = fresh()

func _table(name: String) -> Dictionary:
	var f := FileAccess.open("res://data/%s.json" % name, FileAccess.READ)
	if f == null:
		push_warning("Game: data table missing: " + name)
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}

## Same shape as the browser game's save, so numbers and ids carry over.
func fresh() -> Dictionary:
	return {
		"v": VERSION, "area": "town", "from": "",
		"hp": 130, "mhp": 130, "qi": 100, "mqi": 100, "lv": 1, "xp": 0, "atk": 10,
		"silver": 20, "al": 0, "pot": 2,
		"sk": ["dash"], "known": ["dash"], "sl": {},
		"inv": ["w0", "b0", "h0", "a0"], "eq": {"wep": "w0", "body": "b0", "head": "h0", "acc": "a0"},
		"f": {}, "clues": [], "ev": [],
	}

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE):
		return false
	var f := FileAccess.open(SAVE, FileAccess.READ)
	if f == null:
		return false
	var d = JSON.parse_string(f.get_as_text())
	if not (d is Dictionary) or int(d.get("v", 0)) != VERSION:
		return false
	state = fresh()
	state.merge(d, true)
	return true

func save_game() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(state))

func new_game() -> void:
	state = fresh()
	save_game()
	state_changed.emit()

func flag(k: String):
	return state["f"].get(k)

func set_flag(k: String, v = 1) -> void:
	state["f"][k] = v
	state_changed.emit()

## Attack value from the base stat plus worn gear.
func attack() -> int:
	var a := int(state.get("atk", 10))
	for slot in state["eq"]:
		var it: Dictionary = gear.get(str(state["eq"][slot]), {})
		a += int(it.get("atk", 0))
	return a

func say(text: String) -> void:
	toast.emit(text)

func _notification(what: int) -> void:
	# Phones can kill a paused app without warning: save when we lose focus.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()

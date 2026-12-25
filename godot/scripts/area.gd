class_name GameArea
extends Node3D
## Base for every place in the game (青川镇, 竹海, ...). An area builds its own
## scenery in build() and describes its exits, people, enemy spawn points and
## story triggers; world.gd runs them.
## New areas: add a definition in area_defs.gd (and scenery in wild_area.gd).

var landmark: Node3D
var area_id := ""
var display_name := ""
var subtitle := ""
var spawn := Vector3.ZERO      # where the hero stands on arrival
var spawn_yaw := 0.0
var centre := Vector3.ZERO     # exits put the hero back toward this point
var radius := 34.0             # how far from the middle the hero can walk
var bounds := Rect2()          # or a rectangle (x, z), when set
var lamp_lights: Array[OmniLight3D] = []
var npcs: Array[Npc] = []
var exits: Array = []          # {"pos", "to", "label", "cond", "msg"}
var spawn_defs: Array = []     # {"pos", "ks", "cond"}
var trig_defs: Array = []      # {"pos", "r", "key", "cond"}
var ridges: ShaderMaterial
var mist: ShaderMaterial
var turf: Turf
var airs: Array[Node3D] = []   # beams, mist and halos: not drawn at the lowest quality
var halos: Array[ShaderMaterial] = []
var mood := {}                 # sky, sun and fog for this place (see main.gd)

func apply_detail() -> void:
	var grove := get_node_or_null("OuterGrove") as MultiMeshInstance3D
	if grove:
		grove.multimesh.visible_instance_count = 140 if Q.is_mobile or Q.level == 0 else grove.multimesh.instance_count

func build() -> void:
	pass

## How strongly the lamps bloom: full by night, faint by day.
func shine(power: float) -> void:
	for h in halos:
		h.set_shader_parameter("power", power)

## Called every frame of play (boats bob, bells sway).
func tick(_dt: float, _now: float) -> void:
	pass

## Where the hero appears when coming from another area (default: spawn).
func entry_point(from: String) -> Vector3:
	for e in exits:
		if e["to"] == from:
			var p: Vector3 = e["pos"]
			var back := centre - p
			back.y = 0.0
			return p + back.normalized() * 5.0 + Vector3(0, 0.1, 0)
	return spawn

func entry_yaw(from: String) -> float:
	for e in exits:
		if e["to"] == from:
			var back: Vector3 = centre - e["pos"]
			return atan2(back.x, back.z)
	return spawn_yaw

## Story fights are placed with the browser game's coordinates; areas whose
## layout differs (the town) move them to the right spot.
func story_point(p: Vector3) -> Vector3:
	return p

## Adds a person from a definition: {"id", "n", "pos", "face", "look", "dlg", "cond", "mark", "clip"}.
func add_npc(d: Dictionary) -> Npc:
	if d.has("cond") and not d["cond"].call():
		return null
	var look: Dictionary = d.get("look", {})
	var o: Dictionary = d["outfit"] if d.has("outfit") else Looks.outfit(look)
	var n := Npc.create(d["id"], d["n"], d.get("dlg", d["id"]), o, d.get("clip", "Idle"), float(look.get("scale", 1.0)))
	n.position = d["pos"]
	n.rotation.y = float(d.get("face", 0.0))
	if d.has("mark"):
		n.mark = d["mark"]
	var skel: Skeleton3D = n.body.find_child("Skeleton3D", true, false)
	if look.has("wep") and skel:
		Looks.arm(skel, str(look["wep"]))
	add_child(n)
	if n.anim and n.anim.is_playing():
		n.anim.seek(randf_range(0.0, n.anim.current_animation_length), true)
	npcs.append(n)
	return n

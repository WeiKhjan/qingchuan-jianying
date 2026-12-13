class_name GameArea
extends Node3D
## Base for every place in the game (青川镇, 竹海, ...). An area builds its own
## scenery in build() and tells the game where the hero arrives.
## New areas: extend this, then add the script to AREAS in main.gd.

var area_id := ""
var display_name := ""
var spawn := Vector3.ZERO      # where the hero stands on arrival
var spawn_yaw := 0.0
var lamp_lights: Array[OmniLight3D] = []
var npcs: Array[Npc] = []

func build() -> void:
	pass

## Where the hero appears when coming from another area (default: spawn).
func entry_point(_from: String) -> Vector3:
	return spawn

## The closest townsperson within reach, or null.
func npc_near(p: Vector3, reach := 2.6) -> Npc:
	var best: Npc = null
	var bd := reach
	for n in npcs:
		var d := Vector2(n.global_position.x - p.x, n.global_position.z - p.z).length()
		if d < bd:
			bd = d
			best = n
	return best

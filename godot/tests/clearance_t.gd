extends Node
## Sample final bone attachments in an input-driven combo. Hit markers alone
## miss the off hand and most of the wind-up. Run from tools/check_3d.sh.
const GEAR := ["w15", "w0", "w3", "w6", "w8", "w10", "w12", "w17"]

func intersects(hat: MeshInstance3D, surface: TriangleMesh, weapon: MeshInstance3D) -> bool:
	var xf := hat.global_transform.affine_inverse() * weapon.global_transform
	if not weapon.visible or not hat.mesh.get_aabb().intersects(xf * weapon.mesh.get_aabb()):
		return false
	var vertices := xf * weapon.mesh.get_faces()
	for i in range(0, vertices.size(), 3):
		for j in 3:
			var a := vertices[i+j]
			var b := vertices[i+(j+1)%3]
			if not a.is_equal_approx(b) and not surface.intersect_segment(a, b).is_empty():
				return true
	return false

func _ready() -> void:
	var main = get_parent()
	if OS.get_environment("QC_DISPOSABLE_TEST") != "1" or main.had_save:
		get_tree().quit(1)
		return
	main.ui.close_dialogue()
	main.ui.hide()
	main.ui.lessons_on = false
	main.world._spawns.clear()
	main.world._trigs.clear()
	main.world._gates.clear()
	var h = main.hero
	var fails := 0
	for gear in GEAR:
		Game.state.eq.wep = gear
		h.rebuild()
		h.global_position = Vector3(0,0,5)
		h.facing = PI
		h.model.rotation.y = PI
		var family := Game.wc_cur()
		var hat: MeshInstance3D
		for part in h.skel.find_children("*","MeshInstance3D",true,false):
			if part.mesh == WuxiaBody._straw_hat:
				hat = part
		var surface := TriangleMesh.new()
		surface.create_from_faces(hat.mesh.get_faces())
		var weapons: Array[MeshInstance3D] = []
		for path in ["WepL/Weapon", "WepR/Weapon"]:
			var weapon := h.skel.get_node_or_null(path) as MeshInstance3D
			if weapon:
				weapons.append(weapon)
				for child in weapon.get_children():
					if child is MeshInstance3D:
						weapons.append(child)
		for i in 30:
			await get_tree().physics_frame
		h.press_attack()
		var previous := -1
		var contacts := 0
		var frames := 0
		for tick in 335:
			await get_tree().physics_frame
			if h.atk < 0:
				if frames > 0:
					break
				continue
			if h.atk != previous:
				previous = h.atk
				if previous+1 < h._combo().size():
					h.press_attack()
				if family == "talon":
					var first := 3 if h.cur_anim in ["Punch_Jab","Melee_Uppercut"] else 0
					var count := 0 if h.cur_anim == "Melee_Knee" else 3
					if h._trail._first != first or h._trail._end - first != count:
						push_error("Wrong claw trail for " + h.cur_anim)
						fails += 1
			frames += 1
			for weapon in weapons:
				if intersects(hat, surface, weapon):
					if contacts == 0:
						print("First intersection ", family, " ", h.cur_anim, " ", weapon.get_path(), " tick ", tick)
					contacts += 1
					break
		print(family, " hat contacts ", contacts, " / ", frames)
		if weapons.is_empty() or previous+1 != h._combo().size() or h.atk >= 0 or contacts > 0:
			fails += 1
	await Sfx.finish_review()
	print("CLEARANCE DONE fails=", fails)
	get_tree().quit(1 if fails else 0)

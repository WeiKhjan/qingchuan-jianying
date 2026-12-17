class_name Looks
## Turns the browser game's character descriptions (robe colour, hat, weapon)
## into dressed bodies and weapons for the Godot build.

const HAND_R := ["hand_r", "Hand_R", "RightHand", "hand.R"]
const HAND_L := ["hand_l", "Hand_L", "LeftHand", "hand.L"]
const HEAD := ["Head", "head"]

static func _c(v, fallback: Color) -> Color:
	if v == null:
		return fallback
	return Game.col(int(v))

## WuxiaBody outfit from a browser-game look.
static func outfit(look: Dictionary) -> Dictionary:
	var robe := _c(look.get("robe"), Color(0.24, 0.43, 0.66))
	var trim := _c(look.get("trim"), Color(0.92, 0.86, 0.74))
	var bare: bool = look.get("bare", false)
	var o := {
		"robe": robe, "trim": trim,
		"sash": _c(look.get("sash"), trim.darkened(0.25)),
		"pants": _c(look.get("pants"), robe.darkened(0.55)),
		"inner": trim.lightened(0.2),
		"skirt": not bare,
		"traveler": look.get("traveler", false),
		"plates": look.get("plates", false),
		"sleeve": 0.0 if bare else 0.05,
		"bun": look.get("bun", true) and look.get("hair") != null,
		"hat": look.get("hat") in ["straw", "veil"],
	}
	if look.get("hair") != null:
		o["hair"] = _c(look.get("hair"), Color(0.08, 0.07, 0.06))
	return o

## The hero's look from what is worn.
static func hero_look() -> Dictionary:
	var L := {"traveler": true, "robe": 0x3d6fa8, "trim": 0xeadcbc, "wep": "sword", "hair": 0x15110e}
	var eq: Dictionary = Game.state["eq"]
	for slot in ["body", "head", "wep"]:
		var it: Dictionary = Game.gear.get(str(eq.get(slot)), {})
		for k in it.get("look", {}):
			L[k] = it["look"][k]
	if eq.get("head") == null:
		L.erase("hat")
	return L

static func bone(skel: Skeleton3D, names: Array) -> String:
	for nm in names:
		if skel.find_bone(nm) >= 0:
			return nm
	return ""

## Builds a dressed body with its weapon in hand. Returns the body root.
static func body(look: Dictionary) -> Node3D:
	var root := WuxiaBody.create(outfit(look))
	var skel: Skeleton3D = root.find_child("Skeleton3D", true, false)
	var hr := HitReact.new()
	hr.name = "HitReact"
	skel.add_child(hr)
	var bl := BodyLife.new()
	bl.name = "BodyLife"
	skel.add_child(bl)
	arm(skel, str(look.get("wep", "")))
	if look.get("mask") != null:
		_mask(skel, _c(look.get("mask"), Color.WHITE))
	if look.get("ghost", false):
		var gm := StandardMaterial3D.new()
		gm.albedo_color = Color(0.45, 0.8, 1.0, 0.55)
		gm.emission_enabled = true
		gm.emission = Color(0.25, 0.6, 0.9)
		gm.emission_energy_multiplier = 0.8
		gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		for m in root.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_override = gm
			(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root

static func _mask(skel: Skeleton3D, col: Color) -> void:
	var b := bone(skel, HEAD)
	if b == "":
		return
	var att := BoneAttachment3D.new()
	att.bone_name = b
	skel.add_child(att)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.17, 0.2, 0.03)
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.35
	mi.material_override = m
	mi.position = Vector3(0, 0.09, 0.115)
	att.add_child(mi)

## Removes any weapon in hand and attaches the one named.
static func arm(skel: Skeleton3D, wep: String) -> void:
	for c in skel.get_children():
		if c.name.begins_with("Wep") or c.name.begins_with("GripIK"):
			c.queue_free()
	if wep == "" or wep == "claw":
		return
	var r := bone(skel, HAND_R)
	if r == "":
		return
	_hold(skel, r, weapon(wep), "WepR", wep)
	if wep == "talon":
		var l2 := bone(skel, HAND_L)
		if l2 != "":
			_hold(skel, l2, weapon("talon"), "WepL", "talon")
	if wep == "twin":
		var l := bone(skel, HAND_L)
		if l != "":
			_hold(skel, l, weapon("short"), "WepL", "short")

static func _hold(skel: Skeleton3D, bone_name: String, mesh: Mesh, nm: String, wep: String) -> void:
	var att := BoneAttachment3D.new()
	att.name = nm
	att.bone_name = bone_name
	skel.add_child(att)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.name = "Weapon"
	# Lay the weapon across the palm (tuned for the UAL hand bone).
	# The hand bone's Y runs along the fingers: the weapon crosses the palm 8 cm out from the wrist.
	# A long weapon is slid along its own length so the hand closes on the shaft at POLE_HOLD.
	mi.transform = Transform3D(HOLD_BASIS, POLE_AT if wep in POLE else Vector3(0.0, 0.08, 0.02))
	att.add_child(mi)
	if wep in POLE:
		_two_hands(skel, att, mi)

const POLE := ["glaive", "spear", "staff"]
## where on the shaft (the weapon's own Y) the right hand holds a long weapon
const POLE_HOLD := -0.05
const POLE_AT := Vector3(-POLE_HOLD, 0.08, 0.02)
const HOLD_BASIS := Basis(Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1))   # a quarter turn about Z
## How far down the shaft from the right hand the left hand grips (metres).
const GRIP_GAP := 0.42

## Long weapons are held in both hands: the left hand is pulled onto the shaft
## below the right, whatever the animation is doing with the right arm.
## (The animation set only has one-handed clips.)
static func _two_hands(skel: Skeleton3D, att: BoneAttachment3D, wep_mesh: MeshInstance3D) -> void:
	if skel.find_bone("upperarm_l") < 0 or skel.find_bone("hand_l") < 0:
		return
	var old := skel.get_node_or_null("GripIK")
	if old:
		old.name = "GripIK_old"
		old.queue_free()
	# A point on the shaft: the weapon's own -Y is toward its butt end.
	var grip := Node3D.new()
	grip.name = "GripL"
	wep_mesh.add_child(grip)
	grip.position = Vector3(0, POLE_HOLD - GRIP_GAP, 0)
	var ik := SkeletonIK3D.new()
	ik.name = "GripIK"
	ik.root_bone = "upperarm_l"
	ik.tip_bone = "hand_l"
	ik.override_tip_basis = false
	ik.use_magnet = true
	ik.magnet = Vector3(0.6, -0.3, -0.4)   # keeps the elbow out and down
	skel.add_child(ik)
	ik.target_node = ik.get_path_to(grip)
	ik.start()

## Weapon meshes point along +Y with the grip at the origin.
static func weapon(kind: String) -> Mesh:
	var b := Kit.Batch.new()
	match kind:
		"blade", "club", "hammer":
			if kind == "blade":
				b.box("steel", Vector3(0.015, 0.5, 0), Vector3(0.075, 0.72, 0.01))
				b.box("steel", Vector3(0.03, 0.9, 0), Vector3(0.045, 0.12, 0.01))
				b.box("gold", Vector3(0, 0.12, 0), Vector3(0.12, 0.03, 0.05))
			elif kind == "club":
				b.cyl("wood", Vector3(0, 0.1, 0), 0.05, 0.75, 8)
				b.cyl("iron", Vector3(0, 0.62, 0), 0.075, 0.26, 8)
			else:
				b.cyl("wood", Vector3(0, 0.05, 0), 0.02, 0.55, 6)
				b.box("iron", Vector3(0, 0.62, 0), Vector3(0.2, 0.12, 0.12))
			b.cyl("dark", Vector3(0, -0.08, 0), 0.018, 0.2, 8)
		"glaive":
			b.cyl("wood", Vector3(0, -0.55, 0), 0.022, 1.75, 8)
			b.box("steel", Vector3(0.03, 1.5, 0), Vector3(0.13, 0.62, 0.012))
			b.box("steel", Vector3(0.05, 1.86, 0), Vector3(0.07, 0.14, 0.012))
			b.box("gold", Vector3(0, 1.2, 0), Vector3(0.09, 0.05, 0.05))
		"spear":
			b.cyl("wood", Vector3(0, -0.6, 0), 0.018, 2.05, 8)
			b.lathe("steel", Vector3(0, 1.45, 0), [Vector2(0.0, 0.0), Vector2(0.035, 0.0), Vector2(0.0, 0.3)], 4)
			b.lathe("lacquer", Vector3(0, 1.32, 0), [Vector2(0.02, 0.12), Vector2(0.07, 0.0), Vector2(0.02, 0.0)], 8)
		"staff":
			b.cyl("wood", Vector3(0, -0.75, 0), 0.024, 1.9, 8)
			b.cyl("gold", Vector3(0, 1.05, 0), 0.028, 0.1, 8)
			b.cyl("gold", Vector3(0, -0.75, 0), 0.028, 0.1, 8)
		"big":
			b.box("steel", Vector3(0, 0.85, 0), Vector3(0.09, 1.4, 0.012))
			b.box("gold", Vector3(0, 0.13, 0), Vector3(0.22, 0.04, 0.05))
			b.cyl("dark", Vector3(0, -0.14, 0), 0.02, 0.26, 8)
		"talon":
			# A plate over the back of the hand with three blades reaching past the knuckles.
			b.box("dark", Vector3(0, 0.02, 0.035), Vector3(0.11, 0.13, 0.02))
			b.box("gold", Vector3(0, 0.085, 0.035), Vector3(0.12, 0.02, 0.026))
			for i in 3:
				var x := (i - 1) * 0.038
				b.box("steel", Vector3(x, 0.23, 0.04), Vector3(0.02, 0.3, 0.01))
				b.lathe("steel", Vector3(x, 0.38, 0.04), [Vector2(0.0, 0.0), Vector2(0.014, 0.0), Vector2(0.0, 0.08)], 4)
		"short":
			b.box("steel", Vector3(0, 0.38, 0), Vector3(0.03, 0.5, 0.007))
			b.box("gold", Vector3(0, 0.12, 0), Vector3(0.1, 0.03, 0.04))
			b.cyl("dark", Vector3(0, -0.06, 0), 0.016, 0.17, 8)
		_:
			# Straight double-edged sword (also the long half of twin swords).
			var L := 0.62 if kind == "twin" else 0.8
			b.box("steel", Vector3(0, 0.15 + L * 0.5, 0), Vector3(0.034, L, 0.007))
			b.lathe("steel", Vector3(0, 0.15 + L, 0), [Vector2(0.0, 0.0), Vector2(0.024, 0.0), Vector2(0.0, 0.08)], 4)
			b.box("gold", Vector3(0, 0.13, 0), Vector3(0.13, 0.03, 0.04))
			b.cyl("dark", Vector3(0, -0.07, 0), 0.016, 0.19, 8)
			b.lathe("gold", Vector3(0, -0.1, 0), [Vector2(0, 0), Vector2(0.025, 0.0), Vector2(0.025, 0.03), Vector2(0, 0.04)], 8)
	return b.build()

## A scorpion the size of a dog, built from a few boxes.
static func scorpion(scale := 1.0) -> Node3D:
	var b := Kit.Batch.new()
	b.box("dark", Vector3(0, 0.3, 0), Vector3(0.5, 0.2, 0.75))
	b.box("dark", Vector3(0, 0.34, 0.45), Vector3(0.36, 0.16, 0.3))
	for s in [-1.0, 1.0]:
		b.box("lacquer", Vector3(s * 0.36, 0.3, 0.7), Vector3(0.14, 0.1, 0.42))
		b.box("lacquer", Vector3(s * 0.36, 0.3, 0.98), Vector3(0.22, 0.12, 0.2))
		for i in 3:
			b.box("dark", Vector3(s * 0.42, 0.18, -0.2 + i * 0.22), Vector3(0.36, 0.05, 0.05))
	var tail := [Vector3(0, 0.4, -0.5), Vector3(0, 0.62, -0.72), Vector3(0, 0.9, -0.74), Vector3(0, 1.08, -0.56)]
	for p in tail:
		b.box("dark", p, Vector3(0.14, 0.16, 0.2))
	b.lathe("lacquer", Vector3(0, 1.08, -0.4), [Vector2(0.06, 0.0), Vector2(0.0, 0.2)], 5)
	var root := Node3D.new()
	var mi := b.instance(root, "Scorpion")
	mi.scale = Vector3.ONE * scale
	return root

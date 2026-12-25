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
		"player": look.get("player", false),
		"traveler": look.get("traveler", false),
		"plates": look.get("plates", false),
		"sleeve": 0.0 if bare else 0.05,
		"bun": look.get("bun", true) and look.get("hair") != null,
		"hat": look.get("hat") in ["straw", "veil"],
		# Bare-armed brutes and armoured hulks keep the heroic base build.
		"build": 0.0 if bare or look.get("plates", false) else float(look.get("build", 0.34)),
	}
	for key in ["band", "beard", "long", "pin", "scarf", "female", "kid"]:
		if look.get(key):
			o[key] = look[key]
	if look.get("hat") in ["veil", "band", "crown", "cap", "helm"]:
		o["headwear"] = look["hat"]
		o["hat_dye"] = _c(look.get("hatC"), trim)
		if look["hat"] in ["cap", "helm"]:
			# Worn right down on the head: no topknot or long hair stands through it.
			o["bun"] = false
			for key in ["long", "pin"]:
				o.erase(key)
		if look["hat"] != "crown":
			o.erase("band")
	if look.get("hair") != null:
		o["hair"] = _c(look.get("hair"), Color(0.08, 0.07, 0.06))
	return o

## The body and clothes each sect gives the hero it raised: who you were before
## the master took you in (出身), or the sect chosen for a co-op fight.
## The plain starting robe is these clothes; armour put on later covers them.
const SECT_LOOK := {
	"武当": {"robe": 0xeceee8, "trim": 0x3a5a8a, "sash": 0x3a5a8a, "hair": 0x15110e, "build": 0.36},
	"少林": {"robe": 0xc89a50, "trim": 0x8a4a1a, "sash": 0x8a4a1a, "hair": null, "build": 0.0, "scale": 1.08},
	"峨眉": {"female": true, "robe": 0xdcefe8, "trim": 0x3a7a6a, "sash": 0x3a7a6a, "hair": 0x120e10, "long": true, "pin": 0x9affd0},
	"恒山": {"female": true, "robe": 0x8a8a92, "trim": 0xe8e4da, "sash": 0x5a5a62, "hair": 0x1a1414},
	"星宿": {"robe": 0x2a2a4a, "trim": 0x8aff4a, "sash": 0x4a3a8a, "hair": 0x1a1420, "band": 0x4a3a8a, "build": 0.5, "scale": 0.86},
	"血蝎教": {"robe": 0x3a1a22, "trim": 0xa0302a, "sash": 0xa0302a, "hair": 0x120a0a, "long": true, "bun": false, "build": 0.42},
	"怒涛刀堂": {"robe": 0x1e3a5a, "trim": 0xd8c8a0, "sash": 0x4a7aa0, "hair": 0x1a1410, "band": 0x4a7aa0, "build": 0.12, "scale": 1.04},
	"杨家枪": {"female": true, "robe": 0xa8282a, "trim": 0xf0e0c0, "sash": 0xf0e0c0, "hair": 0x120c0a, "long": true, "pin": 0xe8c040},
	"华山": {"robe": 0x3a5a8a, "trim": 0xe8e8f0, "sash": 0xe8e8f0, "hair": 0x1a1410, "build": 0.36},
	"丐帮": {"robe": 0x6a5a44, "trim": 0x3a3426, "sash": 0x8a6a3a, "hair": 0x2a2018, "band": 0x8a6a3a, "bun": false, "build": 0.15},
	"唐门": {"female": true, "robe": 0x4a2a6a, "trim": 0xd8b0f0, "sash": 0xd8b0f0, "hair": 0x140c18, "long": true, "pin": 0xe0c060},
	"昆仑": {"robe": 0xe8eef6, "trim": 0x4a7aa0, "sash": 0x4a7aa0, "hair": 0x1a1410, "band": 0x4a7aa0, "build": 0.2, "scale": 1.04},
	"神箭山庄": {"robe": 0x2f5a3c, "trim": 0xd8c890, "sash": 0x8a5a2a, "hair": 0x1a1410, "band": 0xd6ea70, "build": 0.3},
}

## Whether the hero is a heroine (for the body and for how people speak to her).
static func hero_female() -> bool:
	return bool(SECT_LOOK.get(str(Game.state.get("origin", "")), {}).get("female", false))

## The hero's look from what is worn.
static func hero_look() -> Dictionary:
	var L := {"player": true, "traveler": true, "robe": 0x3d6fa8, "trim": 0xeadcbc, "wep": "sword", "hair": 0x15110e, "build": 0.28}
	var sect: Dictionary = SECT_LOOK.get(str(Game.state.get("origin", "")), {})
	if not sect.is_empty():
		L.erase("traveler")
		L.merge(sect, true)
	var eq: Dictionary = Game.state["eq"]
	for slot in ["body", "head", "wep"]:
		# A sect disciple shows the sect robe and hair, not the starter gown and straw hat.
		if not sect.is_empty() and str(eq.get(slot)) in ["b0", "h0"]:
			if slot == "head":
				L.erase("hat")
			continue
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
	var clothes := outfit(look)
	var root := WuxiaBody.create(clothes)
	var skel: Skeleton3D = root.find_child("Skeleton3D", true, false)
	var hr := HitReact.new()
	hr.name = "HitReact"
	skel.add_child(hr)
	var bl := BodyLife.new()
	bl.name = "BodyLife"
	skel.add_child(bl)
	arm(skel, str(look.get("wep", "")))
	if look.get("mask") != null:
		_mask(skel, _c(look.get("mask"), Color.WHITE), look.get("horns", false))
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

## A porcelain mask over the face (made by tools/cinema/mask.py).
static func _mask(skel: Skeleton3D, col: Color, horns := false) -> void:
	var b := bone(skel, HEAD)
	if b == "":
		return
	var att := BoneAttachment3D.new()
	att.bone_name = b
	skel.add_child(att)
	var m := ShaderMaterial.new()
	if _mask_shader == null:
		_mask_shader = Shader.new()
		_mask_shader.code = MASK_SHADER
	m.shader = _mask_shader
	var dark := col.get_luminance() < 0.25
	m.set_shader_parameter("base", col)
	m.set_shader_parameter("ink", Color(0.78, 0.6, 0.28) if dark else Color(0.05, 0.035, 0.04))
	m.set_shader_parameter("second", Color(0.75, 0.08, 0.07) if col.s < 0.5 else Color(0.95, 0.85, 0.7))
	m.set_shader_parameter("paint", load("res://assets/cinema/mask.png"))
	var set_: Node3D = load("res://assets/cinema/mask.glb").instantiate()
	for mi: MeshInstance3D in set_.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Horns" and not horns:
			mi.visible = false
		mi.material_override = m
	set_.position = Vector3(0, 0.09, 0.012)
	att.add_child(set_)

static var _mask_shader: Shader
const MASK_SHADER := "
shader_type spatial;
render_mode cull_disabled;
uniform vec3 base : source_color;
uniform vec3 ink : source_color;
uniform vec3 second : source_color;
uniform sampler2D paint : hint_default_black, filter_linear_mipmap;
void fragment() {
	vec3 p = texture(paint, UV).rgb * step(0.001, UV.y);
	vec3 c = mix(mix(base, second, p.g), ink, p.r);
	ALBEDO = mix(c, vec3(0.0), p.b);
	ROUGHNESS = mix(0.32, 1.0, p.b);
	SPECULAR = mix(0.55, 0.0, p.b);
}
"

const WeaponPose := preload("res://scripts/weapon_pose.gd")
const POLE := ["glaive", "spear", "staff"]
const POLE_HOLD := -0.05
# The handle crosses the fingers, with the blade extending past the thumb.
## The bow: half its height, how far its tips sit behind the grip, and an arrow's length.
const BOW_HALF := 0.62
const BOW_BACK := -0.17
const ARROW := 0.82
const HOLD_BASIS := Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT)

## Removes any weapon in hand and attaches the one named.
static func arm(skel: Skeleton3D, wep: String) -> void:
	for c in skel.get_children():
		if c.name in ["WepR", "WepL", "WeaponPose"]:
			skel.remove_child(c)
			c.queue_free()
	if wep.is_empty():
		return
	# Enemy looks use "claw" for the player's "talon" weapon.
	if wep == "claw":
		wep = "talon"
	var r := bone(skel, HAND_R)
	if r == "":
		return
	if wep != "bow":
		_hold(skel, r, wep, true)
	if wep in ["talon", "twin", "bow"] or wep in POLE or (wep in ["blade", "sword"] and skel.has_meta("brim")):
		var l := bone(skel, HAND_L)
		if l == "":
			return
		if wep in ["talon", "twin", "bow"]:
			_hold(skel, l, "short" if wep == "twin" else wep, false)
		if skel.owner == null:
			return
		var pose := WeaponPose.new()
		pose.name = "WeaponPose"
		pose.kind = wep
		pose.player = skel.owner.find_child("AnimationPlayer", true, false)
		if pose.player:
			skel.add_child(pose)
		else:
			pose.free()

static func _hold(skel: Skeleton3D, bone_name: String, wep: String, right: bool) -> void:
	var att := BoneAttachment3D.new()
	att.name = "WepR" if right else "WepL"
	att.bone_name = bone_name
	skel.add_child(att)
	var mi := MeshInstance3D.new()
	mi.mesh = weapon(wep)
	mi.name = "Weapon"
	if wep == "talon":
		# Mirror the plate around the wrist. The blades run along +Y on
		# both hands, from the wrist through the knuckles.
		var back := Vector3.RIGHT if right else Vector3.LEFT
		var basis := Basis(Vector3.UP.cross(back), Vector3.UP, back)
		mi.transform = Transform3D(basis, basis * Vector3(0, 0.043, -0.009))
	else:
		var palm := WeaponPose.PALM_R if right else WeaponPose.PALM_L
		var hold := POLE_HOLD if wep in POLE else 0.0
		mi.transform = Transform3D(HOLD_BASIS, palm - HOLD_BASIS.y * hold)
	att.add_child(mi)
	if wep == "bow":
		# The string is two straight runs to the nock, so it can be drawn; the
		# arrow on it shows only while the bow is bent (see WeaponPose).
		for nm in ["StrA", "StrB", "Arrow"]:
			var part := MeshInstance3D.new()
			part.name = nm
			part.mesh = weapon("arrow" if nm == "Arrow" else "string")
			part.visible = nm != "Arrow"
			mi.add_child(part)
		WeaponPose.string(mi, 0.0)

## Blade sections are [height, sideways offset, half-width, ridge depth].
## A narrow polished bevel catches the light as the wrist turns.
static func _blade(b: Kit.Batch, sections: Array) -> void:
	for side in [-1.0, 1.0]:
		for face in [-1.0, 1.0]:
			for i in sections.size() - 1:
				for strip in 2:
					var pts := []
					for k in [0,1,2,3]:
						var s: Vector4 = sections[i + (1 if k >= 2 else 0)]
						var u: float = [0.0,0.72,1.0][strip + (1 if k in [1,2] else 0)]
						pts.append(Vector3(s.y + side * s.z * u, s.x, face * s.w * (1.0 - u * u)))
					var n := Vector3(side * (0.49 if strip else 0.13),0,face).normalized()
					b.quad("honed" if strip else "forged", pts, [n,n,n,n], [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])

static var _weapons := {}

## Weapon meshes point along +Y with the grip at the origin.
static func weapon(kind: String) -> Mesh:
	if _weapons.has(kind):
		return _weapons[kind]
	var b := Kit.Batch.new()
	match kind:
		"blade", "club", "hammer":
			if kind == "blade":
				_blade(b, [Vector4(0.13,0,0.028,0.009),Vector4(0.59,0.01,0.038,0.008),
					Vector4(0.82,0.034,0.043,0.007),Vector4(0.91,0.061,0.024,0.005),Vector4(0.97,0.095,0.001,0.001)])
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
			_blade(b, [Vector4(1.19,0,0.032,0.014),Vector4(1.36,0.006,0.065,0.014),
				Vector4(1.57,0.035,0.093,0.012),Vector4(1.77,0.082,0.058,0.009),Vector4(1.93,0.192,0.001,0.001)])
			b.box("gold", Vector3(0, 1.2, 0), Vector3(0.09, 0.05, 0.05))
		"spear":
			b.cyl("wood", Vector3(0, -0.6, 0), 0.018, 2.05, 8)
			_blade(b, [Vector4(1.43,0,0.016,0.012),Vector4(1.51,0,0.043,0.013),Vector4(1.75,0,0.001,0.001)])
			b.cyl("gold", Vector3(0,1.42,0),0.025,0.048)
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
				b.xf = Transform3D(Basis.IDENTITY,Vector3(x,0,0.04))
				b.cyl("bronze", Vector3.ZERO + Vector3.UP*0.09,0.016,0.044,8)
				_blade(b, [Vector4(0.12,0,0.014,0.007),Vector4(0.34,x*0.1,0.01,0.006),
					Vector4(0.46-absf(x)*0.6,x*0.24,0.001,0.001)])
		"bow":
			# The grip sits at the origin; the limbs sweep back towards the
			# archer (-X) so the string clears the forearm.
			var pts := []
			for i in 15:
				var t := i / 7.0 - 1.0
				pts.append(Vector3(BOW_BACK * (t * t + 0.16 * sin(absf(t) * PI) * (t * t - 0.4)), t * BOW_HALF, 0))
			for i in 14:
				var mid := absf((i + 0.5) / 7.0 - 1.0)
				b.rod("wood" if mid > 0.14 else "indigo", pts[i], pts[i + 1], 0.027 - 0.015 * absf(i / 7.0 - 1.0), 0.027 - 0.015 * absf((i + 1) / 7.0 - 1.0), 7)
			for e in [0, 14]:
				b.rod("gold", pts[e], pts[e] + Vector3(-0.03, 0.05 * (1 if e else -1), 0), 0.014, 0.004, 6)
			for y in [-0.085, 0.085]:
				b.rod("bronze", Vector3(BOW_BACK * (y * y) / (BOW_HALF * BOW_HALF), y - 0.008, 0), Vector3(BOW_BACK * (y * y) / (BOW_HALF * BOW_HALF), y + 0.008, 0), 0.031, 0.031, 8)
		"string":
			b.cyl("silk_ivory", Vector3.ZERO, 0.0045, 1.0, 5)
		"arrow", "arrow_z":
			# Nock at the origin, point at +Y; "arrow_z" is the one in flight (it flies along +Z, centred).
			if kind == "arrow_z":
				b.xf = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, -ARROW * 0.5))
			b.cyl("bamboo", Vector3.ZERO, 0.008, ARROW - 0.07, 6)
			b.rod("steel", Vector3(0, ARROW - 0.085, 0), Vector3(0, ARROW, 0), 0.022, 0.001, 4)
			for a in 3:
				var out := Basis(Vector3.UP, a * TAU / 3.0) * Vector3(0.034, 0, 0)
				var n := out.cross(Vector3.UP).normalized()
				b.quad("paper", [Vector3(0, 0.03, 0), Vector3(0, 0.2, 0), out * 0.5 + Vector3(0, 0.2, 0), out + Vector3(0, 0.02, 0)], [n, n, n, n], [Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT])
				b.quad("paper", [out + Vector3(0, 0.02, 0), out * 0.5 + Vector3(0, 0.2, 0), Vector3(0, 0.2, 0), Vector3(0, 0.03, 0)], [-n, -n, -n, -n], [Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, Vector2.ZERO])
		"short":
			_blade(b,[Vector4(0.125,0,0.023,0.006),Vector4(0.55,0,0.016,0.005),Vector4(0.63,0,0.001,0.001)])
			b.box("gold", Vector3(0, 0.12, 0), Vector3(0.1, 0.03, 0.04))
			b.cyl("dark", Vector3(0, -0.06, 0), 0.016, 0.17, 8)
		_:
			# Straight double-edged sword (also the long half of twin swords).
			var L := 0.62 if kind == "twin" else 0.8
			_blade(b,[Vector4(0.14,0,0.023,0.007),Vector4(0.15+L,0,0.016,0.004),Vector4(0.23+L,0,0.001,0.001)])
			b.box("gold", Vector3(0, 0.13, 0), Vector3(0.13, 0.03, 0.04))
			b.cyl("dark", Vector3(0, -0.07, 0), 0.016, 0.19, 8)
			b.lathe("gold", Vector3(0, -0.1, 0), [Vector2(0, 0), Vector2(0.025, 0.0), Vector2(0.025, 0.03), Vector2(0, 0.04)], 8)
	if kind in ["sword","blade","short","twin","staff","spear","glaive"]:
		# Bound grip, brass ferrules and a jade inset on each face of the guard.
		for j in 7:
			b.cyl("indigo", Vector3(0, -0.054 + j * 0.017, 0), 0.024, 0.014, 8)
		if kind in ["sword", "short", "twin", "blade"]:
			b.cyl("bronze", Vector3(0, 0.145, 0), 0.032, 0.029, 8)
			for side in [-1,1]:
				b.box("teal", Vector3(0,0.128,side * 0.023), Vector3(0.026,0.026,0.009), Basis(Vector3.BACK,PI/4))
		for y in [-0.065, 0.07]:
			b.cyl("bronze", Vector3(0,y,0), 0.027, 0.014, 10)
	_weapons[kind] = b.build()
	return _weapons[kind]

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

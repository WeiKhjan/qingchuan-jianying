class_name LevelFx
extends RefCounted
## 突破: what is seen when a hero rises a level, in every way of playing. A golden seal opens
## underfoot, a column of light stands up, rings climb the body and the ground gives a pulse.
## It changes nothing in the fight.

const COL := Color(1.0, 0.8, 0.32)
const PALE := Color(1.0, 0.95, 0.74)
const HOLD := 1.5

## `mine`: this player's own hero, who gets the words, the light and the full size.
static func play(who: Node3D, lv: int, mine := true) -> void:
	if who == null or not is_instance_valid(who) or not who.is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var world := who.get_parent() as Node3D
	if world == null:
		return
	SkillFx._shaders()
	var at := who.global_position
	var big := 1.0 if mine else 0.72
	var calm: bool = not Game.state.get("flashes", true)

	# the seal, which stays under the hero's feet
	var sm := SkillFx._mat(SkillFx._seal_sh, COL, PALE, SkillFx._seal_pig)
	for p in [["stage", 1.0], ["petals", 8.0], ["figure", SkillFx.Flat.LOTUS], ["open", 0.0]]:
		SkillFx._param(sm, p[0], p[1])
	var seal := _mesh(who, ElemFx.flat(), sm)
	seal.position.y = 0.1
	seal.scale = Vector3(2.7, 1.0, 2.7) * big
	seal.create_tween().tween_method(func(v: float): SkillFx._param(sm, "open", v), 0.0, 1.1, 0.35).set_ease(Tween.EASE_OUT)
	SkillFx._fade_out(seal, sm, HOLD, 0.5)

	# the column of light: a wide pale one round a narrow bright one
	for w in [[1.05, 9.0, COL], [0.5, 12.0, PALE]]:
		var pm := SkillFx._mat(SkillFx._pillar_sh, w[2], PALE)
		var cyl := CylinderMesh.new()
		cyl.top_radius = w[0] * 0.8
		cyl.bottom_radius = w[0]
		cyl.height = w[1] * big
		cyl.cap_top = false
		cyl.cap_bottom = false
		cyl.radial_segments = 20
		var pillar := _mesh(who, cyl, pm)
		pillar.position.y = cyl.height * 0.5
		pillar.scale = Vector3(0.1, 1.0, 0.1)
		if calm:
			pm.set_shader_parameter("fade", 0.35)
		var tw := pillar.create_tween()
		tw.tween_property(pillar, "scale", Vector3(big, 1.0, big), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_interval(HOLD * 0.55)
		tw.tween_property(pillar, "scale", Vector3(0.02, 1.0, 0.02), 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(pillar.queue_free)

	# rings that climb the body, one after another
	for i in 3 if mine else 2:
		var rm := Fx.cel(0, COL if i % 2 == 0 else PALE, 0.8)
		rm.set_shader_parameter("t", 0.05)
		var ring := _mesh(who, Fx._cel_ring(), rm)
		ring.position.y = 0.15
		ring.rotation.y = i * 2.1
		ring.scale = Vector3.ONE * 1.35 * big
		ring.visible = false
		var tw := ring.create_tween()
		tw.tween_interval(0.12 + i * 0.24)
		tw.tween_callback(ring.show)
		tw.tween_property(ring, "position:y", 2.7 * big, 0.75).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(ring, "scale", Vector3.ONE * 0.5 * big, 0.75)
		tw.parallel().tween_property(ring, "rotation:y", ring.rotation.y + 5.0, 0.75)
		tw.parallel().tween_method(func(v: float): rm.set_shader_parameter("t", v), 0.05, 0.85, 0.75)
		tw.tween_callback(ring.queue_free)

	Fx.ring(world, at, 4.6 * big, COL, 0.55)
	ElemFx.crown(world, at, 0.6, 1.9 * big, 1.5 * big, COL, ElemFx.GOLD, 0.7)
	SkillFx._motes(world, at, 1.9 * big, PALE, SkillFx.Mote.EMBER, int((46 if mine else 20) * (0.5 if Q.is_mobile else 1.0)), HOLD)
	if not mine:
		return
	Fx.burst(world, at + Vector3(0, 1.0, 0), 26, PALE, 7.0, 0.8, 2.0)
	if Q.level > 0 and not calm:
		var li := OmniLight3D.new()
		li.light_color = COL
		li.light_energy = 0.0
		li.omni_range = 9.0
		who.add_child(li)
		li.position.y = 1.8
		var tl := li.create_tween()
		tl.tween_property(li, "light_energy", 4.5, 0.15)
		tl.tween_interval(HOLD * 0.5)
		tl.tween_property(li, "light_energy", 0.0, 0.6)
		tl.tween_callback(li.queue_free)
	for w in [[Lang.t("突破！"), 150, 3.5, PALE], [Lang.t("修为 %d") % lv, 84, 2.95, COL]]:
		var l := Label3D.new()
		l.text = w[0]
		l.font = Fx.font()
		l.font_size = w[1]
		l.pixel_size = 0.005
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.render_priority = 6
		l.outline_render_priority = 5
		l.modulate = w[3]
		l.outline_size = 26
		l.outline_modulate = Color(0.32, 0.12, 0.0, 1.0)
		who.add_child(l)
		l.position.y = w[2]
		l.scale = Vector3.ONE * 0.3
		var tw := l.create_tween()
		tw.tween_property(l, "scale", Vector3.ONE * 1.2, 0.16).set_ease(Tween.EASE_OUT)
		tw.tween_property(l, "scale", Vector3.ONE, 0.1)
		tw.tween_interval(HOLD * 0.75)
		tw.tween_property(l, "modulate:a", 0.0, 0.4)
		tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.4)
		tw.parallel().tween_property(l, "position:y", w[2] + 0.5, 0.4)
		tw.tween_callback(l.queue_free)

static func _mesh(parent: Node3D, mesh: Mesh, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

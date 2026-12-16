class_name SpiritFx
extends Node3D
## One spirit beast in the world: the 2D drawing (spirit_draw.gd) painted into a small
## viewport and shown on a quad. Dragons, the crane, the serpent and the lotus lie along
## the ground where they strike, as does the pouncing tiger; the phoenix and the scorpion
## tail stand up and face the camera.

const PX := 768
const SPAN := 32.0          # metres a flat picture covers (the drawing is 16 units to the metre)
const SPAN_UP := 16.0       # the standing ones are smaller, so they get a sharper picture
const UPRIGHT := ["phoenix", "tail"]

var it := {}
var life := 1.0
var t := 0.0
var canvas: Node2D
var follow_from := Vector3.ZERO
var follow_to := Vector3.ZERO

class Painter extends Node2D:
	var fx: SpiritFx
	func _draw() -> void:
		if fx:
			SpiritDraw.draw(self, fx.it, clampf(1.0 - fx.t / fx.life, 0.0, 1.0))

## kind: crane, tiger, phoenix, tail, wdragon, sdragon, lotus, serpent.
## at: where it starts; face: the way it goes; target: the spot it strikes.
static func spawn(parent: Node, kind: String, at: Vector3, face: float, target: Vector3, col: Color, life_s := 1.15) -> SpiritFx:
	var n := SpiritFx.new()
	n.life = life_s
	var up := kind in UPRIGHT
	var vp := SubViewport.new()
	vp.size = Vector2i(PX, PX)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	n.add_child(vp)
	var p := Painter.new()
	p.fx = n
	p.position = Vector2(PX, PX) * 0.5
	var span := SPAN_UP if up else SPAN
	p.scale = Vector2.ONE * (PX / span / 16.0)
	vp.add_child(p)
	n.canvas = p
	var rel := target - at
	if up:
		# drawn side on: it travels to the right of the picture
		n.it = {"kind": kind, "x": 0.0, "z": 0.0, "face": PI * 0.5, "tx": 0.0, "tz": 0.0, "col": col, "bb": true}
	else:
		n.it = {"kind": kind, "x": 0.0, "z": 0.0, "face": face, "tx": rel.x, "tz": rel.z, "col": col}
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(span, span) * (0.75 if up else 1.0)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = vp.get_texture()
	m.disable_receive_shadows = true
	m.render_priority = 2
	if up:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		m.no_depth_test = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not up:
		mi.rotation.x = -PI * 0.5        # lie flat: picture x is world x, picture y is world z
		mi.position.y = 0.35
	else:
		mi.position.y = 1.6 if kind != "tail" else 0.4
	n.add_child(mi)
	parent.add_child(n)
	if up:
		match kind:
			"tiger":
				n.follow_from = at
				n.follow_to = at + Vector3(sin(face), 0, cos(face)) * 4.6
			"tail":
				n.follow_from = target
				n.follow_to = target
			_:
				n.follow_from = at
				n.follow_to = at
		n.global_position = n.follow_from
	else:
		n.global_position = Vector3(at.x, 0.0, at.z)
	return n

func _process(dt: float) -> void:
	var W = Game.world
	if W and W.frozen():
		return
	t += dt * (W.time_scale() if W else 1.0)
	if it.get("bb", false):
		var k := 1.0 - pow(1.0 - clampf(t / life * 1.4, 0.0, 1.0), 3.0)
		global_position = follow_from.lerp(follow_to, k)
	canvas.queue_redraw()
	if t >= life:
		queue_free()

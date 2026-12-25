class_name SectStage
extends SubViewportContainer
## The screens where a sect is chosen (story, 同道共战, 门派争锋): the hero in that
## sect's body, robe and weapon, breathing and turning, and now and then showing
## a few strokes of the weapon.

const CLIPS := {
	"sword": ["Sword_Regular_A", "Sword_Regular_B", "Sword_Regular_C"],
	"blade": ["Sword_Heavy_A", "Sword_Heavy_B", "Sword_Heavy_C"],
	"spear": ["Spear_Thrust_A", "Spear_Thrust_B", "Spear_Lunge"],
	"glaive": ["Sword_UpperCut", "Sword_Heavy_B", "Sword_Heavy_D"],
	"staff": ["Spear_Thrust_A", "Sword_UpperCut", "Sword_Heavy_D"],
	"claw": ["Melee_Hook", "Punch_Jab", "Melee_Uppercut"],
	"twin": ["Sword_Light_A", "Sword_Light_B", "Sword_Light_C"],
	"bow": ["OverhandThrow", "OverhandThrow", "OverhandThrow"],
}
const IDLE := "Sword_Idle"

var vp: SubViewport
var pivot: Node3D
var ring: MeshInstance3D
var ring_mat: StandardMaterial3D
var model: Node3D
var anim: AnimationPlayer
var wep := "sword"
var _key := ""
var _t := 0.0
var _next := 1.6
var _n := 0

## The look a sect's disciple wears, with the weapon that sect fights with.
static func look_of(sec: String) -> Dictionary:
	var L := {"robe": 0x3d6fa8, "trim": 0xeadcbc, "wep": str(Pvp.BOT_WEP.get(sec, "sword")), "hair": 0x15110e, "build": 0.28}
	var s: Dictionary = Looks.SECT_LOOK.get(sec, {})
	if s.is_empty():
		L["traveler"] = true
	L.merge(s, true)
	return L

func _init(px := Vector2(300, 400)) -> void:
	stretch = true
	custom_minimum_size = px
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.78, 0.74, 0.7)
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	vp.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-32, 38, 0)
	key.light_energy = 1.35
	key.light_color = Color(1.0, 0.95, 0.86)
	vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-18, 200, 0)
	rim.light_energy = 0.75
	rim.light_color = Color(0.7, 0.85, 1.0)
	vp.add_child(rim)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 1.2, 4.6)
	vp.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(0, 0.95, 0))
	pivot = Node3D.new()
	vp.add_child(pivot)
	# A soft lit ring underfoot in the sect's colour.
	ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.62
	tm.outer_radius = 0.78
	tm.rings = 48
	ring.mesh = tm
	ring.scale = Vector3(1, 0.05, 1)
	ring_mat = StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color = Color(1.0, 0.85, 0.45, 0.7)
	ring.material_override = ring_mat
	vp.add_child(ring)
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.62
	cm.bottom_radius = 0.62
	cm.height = 0.01
	disc.mesh = cm
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.albedo_color = Color(0, 0, 0, 0.35)
	disc.material_override = dm
	vp.add_child(disc)
	visibility_changed.connect(func():
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_visible_in_tree() else SubViewport.UPDATE_DISABLED)

## Shows a sect's disciple (or any look), with the ring in `col`.
func show_sect(sec: String, col := Color(1.0, 0.85, 0.45)) -> void:
	show_look(look_of(sec), col)

func show_look(look: Dictionary, col := Color(1.0, 0.85, 0.45)) -> void:
	ring_mat.albedo_color = Color(col, 0.75)
	var key := JSON.stringify(look)
	if key == _key and model != null:
		return
	_key = key
	if model:
		model.queue_free()
	model = Looks.body(look)
	model.scale = Vector3.ONE * float(look.get("scale", 1.0))
	pivot.add_child(model)
	wep = str(look.get("wep", "sword"))
	anim = model.find_child("AnimationPlayer", true, false)
	_n = 0
	_next = 1.2
	if anim and anim.has_animation(IDLE):
		anim.play(IDLE, 0.0)

func _process(dt: float) -> void:
	if model == null:
		return
	_t += dt
	# Three-quarter view, swaying gently so the robe and weapon read from all sides.
	pivot.rotation.y = 0.45 + sin(_t * 0.55) * 0.55
	_next -= dt
	if _next <= 0.0 and anim:
		var cl: Array = CLIPS.get(wep, CLIPS["sword"])
		var a := str(cl[_n % cl.size()])
		_n += 1
		_next = 3.2
		if anim.has_animation(a):
			anim.play(a, 0.15)
			anim.queue(IDLE)

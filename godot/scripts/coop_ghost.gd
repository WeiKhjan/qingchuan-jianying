class_name CoopGhost
extends Actor
## Another player's hero as this game sees it (同道共战): their body and weapon,
## their name and health over the head, gliding to where their game last said
## they were and playing the move their game is playing.

var pid := -1
var nm := ""
var model: Node3D
var anim: AnimationPlayer
var label: Label3D
var bar_bg: Sprite3D
var bar_fg: Sprite3D
var facing := 0.0
var cur := ""
var _to := Vector3.ZERO          # where their game last put them
var _face_to := 0.0
var _seen := false
var _look_key := ""
var foe := false                # 门派争锋: of the other side
var hid := false                # in the grass, out of this hero's sight
var _flinch_t := 0.0
const BAR_Y := 2.32

func setup(id: int, name_s: String) -> void:
	pid = id
	nm = name_s
	team = "hero"
	name = "Ghost%d" % id
	hit_radius = 0.45
	collision_layer = 0
	collision_mask = 0

func _ready() -> void:
	Fx.contact_shadow(self, 0.76)
	label = Label3D.new()
	label.font = Fx.font()
	label.font_size = 52
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.outline_size = 14
	label.outline_modulate = Color(0, 0, 0, 0.85)
	label.modulate = Color(0.72, 0.95, 1.0)
	label.render_priority = 4
	label.position.y = BAR_Y + 0.28
	label.text = nm
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(label)
	bar_bg = _sprite(Enemy.bar_tex("bed", Color(0.5, 0.62, 0.66)), 0)
	bar_bg.offset = Vector2(-(Enemy.BAR_W + 6) * 0.5, -(Enemy.BAR_H + 6) * 0.5)
	bar_bg.region_enabled = false
	bar_fg = _sprite(Enemy.bar_tex("ally", Color(0.36, 0.86, 0.5)), 1)
	if model == null:
		dress({"traveler": true})

func _sprite(tex: Texture2D, prio: int) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tex
	s.centered = false
	s.offset = Vector2(-Enemy.BAR_W * 0.5, -Enemy.BAR_H * 0.5)
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, Enemy.BAR_W, Enemy.BAR_H)
	s.pixel_size = Enemy.BAR_PX
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.no_depth_test = true
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.render_priority = prio + 4
	s.position.y = BAR_Y
	add_child(s)
	return s

## Puts on the clothes and weapon their game wears.
func dress(look: Dictionary) -> void:
	var key := JSON.stringify(look)
	if key == _look_key and model != null:
		return
	_look_key = key
	if model:
		model.queue_free()
	model = Looks.body(_ints(look))
	model.scale = Vector3.ONE * float(look.get("scale", 1.0))
	add_child(model)
	model.rotation.y = facing
	anim = model.find_child("AnimationPlayer", true, false)
	cur = ""
	play("Sword_Idle", 0.0)

## JSON turns whole numbers into floats; colours in a look are whole numbers.
static func _ints(d: Dictionary) -> Dictionary:
	var o := {}
	for k in d:
		var v = d[k]
		o[k] = int(v) if v is float and v == floorf(v) else v
	return o

func play(a: String, blend := 0.12, speed := 1.0) -> void:
	if anim == null or a == "" or not anim.has_animation(a):
		return
	if a == cur:
		anim.speed_scale = 1.0
		return
	cur = a
	anim.play(a, blend, speed)

## A word from their game: where they stand, which way they face, what they are doing.
func state(o: Dictionary) -> void:
	_to = Vector3(float(o.get("x", 0.0)), float(o.get("y", 0.0)), float(o.get("z", 0.0)))
	_face_to = float(o.get("f", 0.0))
	max_hp = maxi(1, int(o.get("mh", 100)))
	hp = clampi(int(o.get("hp", max_hp)), 0, max_hp)
	var was := dead
	dead = bool(o.get("dd", false))
	if not _seen:
		_seen = true
		global_position = _to
		facing = _face_to
	if dead and not was:
		cur = ""
		play("Death01", 0.08)
	elif not dead:
		var a := str(o.get("a", ""))
		if a != cur and a != "":
			play(a, 0.1, float(o.get("s", 1.0)))
	bar_fg.region_rect = Rect2(0, 0, Enemy.BAR_W * clampf(float(hp) / max_hp, 0.0, 1.0), Enemy.BAR_H)
	label.modulate = Color(0.6, 0.6, 0.6) if dead else (Color(1.0, 0.66, 0.6) if foe else Color(0.72, 0.95, 1.0))

## 门派争锋: friend or foe, by the colour of the name and the bar.
func side(is_foe: bool) -> void:
	foe = is_foe
	label.modulate = Color(1.0, 0.66, 0.6) if foe else Color(0.72, 0.95, 1.0)
	bar_fg.texture = Enemy.bar_tex("foe", Color(0.86, 0.2, 0.16)) if foe else Enemy.bar_tex("ally", Color(0.36, 0.86, 0.5))

## this hero's blow landed on them
func flinch() -> void:
	_flinch_t = 0.1

func fwd() -> Vector3:
	return Vector3(sin(facing), 0, cos(facing))

func _process(dt: float) -> void:
	if not _seen:
		return
	var gap := _to - global_position
	if gap.length() > 6.0:
		global_position = _to          # too far behind: jump rather than skate
	else:
		global_position += gap * minf(1.0, dt * 12.0)
	facing = lerp_angle(facing, _face_to, minf(1.0, dt * 14.0))
	if model:
		model.rotation.y = facing
		if _flinch_t > 0.0:
			_flinch_t -= dt
			model.position.x = randf_range(-0.05, 0.05) if _flinch_t > 0.0 else 0.0

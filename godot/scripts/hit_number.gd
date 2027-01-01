class_name HitNumber
extends Label3D
## What a blow of the hero's took off a foe. A plain one is pale, a heavy one larger and golden,
## a critical one is stamped on a stroke of vermilion. Numbers over one foe climb: each new one
## lifts those before it, so every one can be read.

## size, the share of the screen's height it may fill, seconds, rise in metres, ink, outline
const STYLE := {
	"": [70, 0.052, 0.8, 0.55, Color(1.0, 0.97, 0.88), Color(0.05, 0.03, 0.02)],
	"hv": [92, 0.066, 0.9, 0.5, Color(1.0, 0.83, 0.36), Color(0.2, 0.07, 0.01)],
	"c": [124, 0.084, 1.1, 0.3, Color(1.0, 0.97, 0.88), Color(0.26, 0.02, 0.02)],
}
const LIFT := 0.86               # how far one number lifts the last, in its own heights
static var _ink: ImageTexture

var style := ""
var t := 0.0
var life := 0.8
var rise := 0.5
var push := 0.0                  # metres it has been lifted by those that came after
var _up := 0.0
var _room := 99.0                # metres to the top of the screen
var _at := Vector3.ZERO
var _px := 0.005
var _stroke: Sprite3D
var _side := Vector3.ZERO

## One stroke of a loaded brush: full where it lands, ragged along its edges, run dry into
## bristles at the far end. Painted once and shared.
static func ink() -> ImageTexture:
	if _ink:
		return _ink
	var w := 160
	var h := 56
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.seed = 11
	n.frequency = 0.09
	for y in h:
		var hair := n.get_noise_2d(7.0, y * 3.1) * 0.5 + 0.5         # each row is a bristle with its own length
		for x in w:
			var u := x / float(w - 1)
			var v := (y / float(h - 1) - 0.5) * 2.0
			var fat := minf(1.0, sqrt(u * 9.0) * 0.9 + 0.1) * (1.0 - 0.3 * u * u) * (0.84 + 0.13 * n.get_noise_1d(x * 0.9 + (300.0 if v > 0.0 else 0.0)))
			var a := smoothstep(0.0, 0.1, fat - absf(v + 0.1 * sin(u * PI)))
			var dry := smoothstep(0.62 + 0.36 * hair, 0.56 + 0.3 * hair, u)
			a *= lerpf(1.0, dry, smoothstep(0.5, 0.75, u))
			a *= 1.0 - 0.35 * smoothstep(0.2, 0.75, n.get_noise_2d(x * 0.16, y * 4.5 + 90.0)) * u
			img.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0.0, 1.0)))
	_ink = ImageTexture.create_from_image(img)
	return _ink

static func make(parent: Node, at: Vector3, txt: String, st: String, tint := Color.WHITE, scale_k := 1.0) -> HitNumber:
	var l := HitNumber.new()
	var s: Array = STYLE[st]
	l.style = st
	l.text = txt
	l.font = Fx.font()
	l.font_size = int(s[0])
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = s[4] * tint
	l.outline_modulate = Color(s[5], 0.95)
	l.outline_size = 22 if st == "c" else 20
	l.life = s[2]
	l.rise = s[3]
	var top := 6 if st == "c" else (3 if st == "hv" else 1)
	l.render_priority = top + 1
	l.outline_render_priority = top
	parent.add_child(l)
	l._at = at
	l.global_position = at
	l._px = 0.005 * scale_k
	var cam := l.get_viewport().get_camera_3d()
	if cam:
		l._side = cam.global_basis.x * (1.0 if randf() < 0.5 else -1.0)
		if not cam.is_position_behind(at):
			# Leave room for the whole number when a close foe fills the frame.
			var vp := l.get_viewport().get_visible_rect().size
			var pt := cam.unproject_position(at)
			var depth := (cam.global_position - at).dot(cam.global_basis.z)
			var unit := at.distance_to(cam.project_position(pt - Vector2.DOWN, depth))
			var most := unit * vp.y * float(s[1]) / float(s[0])
			l._px = clampf(l._px, most * 0.64 * minf(scale_k, 1.0), most)          # and still be read from the far view
			l._room = maxf(0.0, (pt.y - vp.y * 0.05) * unit)
	l.pixel_size = l._px
	if st == "c":
		var wide := l.font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x
		var b := Sprite3D.new()
		b.texture = ink()
		b.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		b.no_depth_test = true
		b.shaded = false
		b.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		b.pixel_size = l._px * (wide + 110.0) / 160.0
		b.scale.y = l.font_size * 0.98 / 56.0 / ((wide + 110.0) / 160.0)
		b.modulate = Color(0.78, 0.1, 0.07)
		b.flip_v = randf() < 0.5
		b.render_priority = top - 1
		l.add_child(b)
		l._stroke = b
	l._process(0.0)
	return l

func height() -> float:
	return font_size * _px

## A newer number has come: make way.
func lift(by: float) -> void:
	push += by
	if style == "c":
		life = minf(life, t + 0.45)

func _process(dt: float) -> void:
	t += dt
	if t >= life:
		queue_free()
		return
	_up = lerpf(_up, push, 1.0 - exp(-dt * 26.0))
	var want := rise * (1.0 - pow(1.0 - t / life, 3.0)) + _up
	var over := maxf(0.0, want - _room)          # no room above: it slides aside instead
	global_position = _at + Vector3.UP * (want - over) + _side * over * 1.6
	# It lands large and settles, the stroke sweeping in under it.
	var hot := 1.9 if style == "c" else (1.5 if style == "hv" else 1.25)
	pixel_size = _px * (lerpf(hot, 0.95, t / 0.1) if t < 0.1 else lerpf(0.95, 1.0, minf(1.0, (t - 0.1) / 0.06)))
	var a := clampf((life - t) / (life * 0.38), 0.0, 1.0)
	modulate.a = a
	outline_modulate.a = 0.95 * a
	if _stroke:
		_stroke.modulate.a = 0.96 * a
		_stroke.scale.x = smoothstep(0.0, 0.09, t) * 0.9 + 0.1

class_name SkillFx
extends RefCounted
## The signature look of each martial art: a glowing seal on the ground, an
## emblem that suits the art (a great palm, a sword, a crescent, a bell ...),
## a pillar of light, drifting motes and the art's name written in the air.
##
## The look grows with the art's level, so a new art is a modest sketch and a
## mastered one is the full show:
##   level 1-2   the name and the bare outline of the seal
##   level 3-4   the seal fills in with its petal pattern; a few motes
##   level 5-6   the emblem appears (and the seal's centre figure)
##   level 7-8   a pillar of light, rune marks round the seal, more motes
##   level 9-10  a burning outer rim, coloured light on the surroundings,
##               a shock ring; at level 10 everything is edged with gold
##
## To change how an art looks, edit its line in LOOK below.

# Centre figures drawn flat inside the seal.
enum Flat { NONE, TAIJI, LOTUS, FROST, VORTEX }
# Emblems that stand upright in front of the hero.
enum Up { NONE, PALM, CLAW, SWORD, CRESCENT, BELL }
# How the motes move.
enum Mote { EMBER, PETAL, SNOW, BUBBLE }

# art: [main colour, second colour, flat figure, upright emblem, petals in the seal,
#       motes, placed ahead of the hero (true) or under the hero (false), seal radius in metres]
const LOOK := {
	"dash": [0x9fd8ff, 0xffffff, Flat.VORTEX, Up.CRESCENT, 6, Mote.EMBER, false, 2.4],
	"arc": [0xa8c8ff, 0xffffff, Flat.NONE, Up.CRESCENT, 8, Mote.EMBER, true, 2.8],
	"palm": [0x3fc8a8, 0xeafff8, Flat.TAIJI, Up.PALM, 8, Mote.EMBER, false, 3.6],
	"claw": [0xe0302a, 0xff8a6a, Flat.VORTEX, Up.CLAW, 5, Mote.EMBER, true, 2.6],
	"tide": [0xffb040, 0xff5a20, Flat.FROST, Up.SWORD, 6, Mote.EMBER, true, 3.2],
	"star": [0xff7a3a, 0xffe0a0, Flat.FROST, Up.SWORD, 8, Mote.EMBER, true, 2.8],
	"bell": [0xffc84a, 0xfff0b0, Flat.LOTUS, Up.BELL, 8, Mote.EMBER, false, 3.2],
	"fly": [0xff8ac0, 0xffd8ea, Flat.LOTUS, Up.NONE, 5, Mote.PETAL, false, 3.0],
	"lie": [0xd08a4a, 0xff5a20, Flat.FROST, Up.PALM, 6, Mote.EMBER, false, 3.4],
	"xuan": [0x8ae8e0, 0xffffff, Flat.VORTEX, Up.NONE, 6, Mote.EMBER, false, 3.0],
	"zhi": [0xffe9a8, 0xffffff, Flat.NONE, Up.SWORD, 6, Mote.EMBER, true, 2.2],
	"gui": [0x8fe08a, 0xffe9a8, Flat.TAIJI, Up.NONE, 8, Mote.BUBBLE, false, 2.8],
	"chun": [0x6fe89a, 0xd8ffd0, Flat.LOTUS, Up.NONE, 6, Mote.BUBBLE, false, 2.8],
	"lian": [0xffd24a, 0xff9ad0, Flat.LOTUS, Up.NONE, 8, Mote.PETAL, false, 3.2],
	"dupalm": [0x6fe04a, 0xb060e0, Flat.VORTEX, Up.PALM, 5, Mote.BUBBLE, true, 2.8],
	"duwu": [0xa060e0, 0x6fe04a, Flat.VORTEX, Up.NONE, 7, Mote.BUBBLE, true, 3.2],
	"liuyun": [0x7fe0d0, 0xffffff, Flat.TAIJI, Up.SWORD, 8, Mote.EMBER, false, 3.4],
	"chunyang": [0xffd860, 0xffffff, Flat.FROST, Up.SWORD, 12, Mote.EMBER, true, 3.0],
	"fuhu": [0xff9a3a, 0xffd870, Flat.FROST, Up.PALM, 6, Mote.EMBER, true, 2.8],
	"fanyin": [0xffcf5a, 0xfff4c8, Flat.LOTUS, Up.BELL, 12, Mote.EMBER, false, 4.0],
	"qingying": [0x6fe8c8, 0xffffff, Flat.VORTEX, Up.CRESCENT, 6, Mote.PETAL, false, 3.0],
	"hanyue": [0x8fd0ff, 0xffffff, Flat.FROST, Up.CRESCENT, 6, Mote.SNOW, false, 3.6],
	"xiewei": [0xd8306a, 0x8ae04a, Flat.VORTEX, Up.CLAW, 5, Mote.BUBBLE, true, 2.6],
	"duanlang": [0x58b8ff, 0xffffff, Flat.FROST, Up.CRESCENT, 6, Mote.EMBER, true, 3.2],
	"hengsao": [0xffc870, 0xffffff, Flat.FROST, Up.SWORD, 8, Mote.EMBER, true, 2.8],
	"yunxia": [0xffb8d8, 0xffe9a8, Flat.LOTUS, Up.SWORD, 8, Mote.PETAL, false, 3.6],
	"dubao": [0x9a50e0, 0x6fe04a, Flat.VORTEX, Up.NONE, 7, Mote.BUBBLE, false, 4.2],
	"chuanlin": [0xa8d0ff, 0xffffff, Flat.NONE, Up.CRESCENT, 6, Mote.EMBER, true, 2.4],
	"zuibu": [0xe8b050, 0xfff0b0, Flat.LOTUS, Up.NONE, 6, Mote.EMBER, false, 2.6],
	"huixuan": [0xc0a0ff, 0xffffff, Flat.VORTEX, Up.NONE, 5, Mote.EMBER, true, 2.4],
	"binglao": [0x90d8ff, 0xffffff, Flat.FROST, Up.NONE, 6, Mote.SNOW, true, 3.0],
	"lianzhu": [0xd6ea70, 0xfffde3, Flat.VORTEX, Up.NONE, 5, Mote.PETAL, false, 2.4],
	"chuanyun": [0xbff0ff, 0xffffff, Flat.FROST, Up.SWORD, 8, Mote.SNOW, true, 2.8],
	"jianyu": [0xe8f0a0, 0xffffff, Flat.LOTUS, Up.NONE, 6, Mote.PETAL, false, 2.6],
	"xiegou": [0xc8202a, 0xff7a5a, Flat.VORTEX, Up.CLAW, 5, Mote.EMBER, true, 2.6],
	"guajian": [0x8ab8ff, 0xffffff, Flat.FROST, Up.SWORD, 6, Mote.EMBER, true, 2.6],
	"luoyan": [0xa8c8ff, 0xffffff, Flat.FROST, Up.CRESCENT, 8, Mote.PETAL, true, 3.2],
	"lianhua": [0xd8b060, 0xfff0c0, Flat.LOTUS, Up.NONE, 6, Mote.EMBER, false, 3.4],
	"pofeng": [0xe8b050, 0xff7a3a, Flat.VORTEX, Up.PALM, 6, Mote.EMBER, true, 3.0],
	"xingyu": [0xb080ff, 0x6fe04a, Flat.VORTEX, Up.NONE, 7, Mote.BUBBLE, true, 2.6],
	"jili": [0x9a9ab0, 0xb080ff, Flat.FROST, Up.NONE, 8, Mote.EMBER, true, 3.2],
	"hanfeng": [0xa8e0ff, 0xffffff, Flat.FROST, Up.CRESCENT, 6, Mote.SNOW, true, 3.2],
	"binghe": [0x8fd0ff, 0xffffff, Flat.FROST, Up.PALM, 8, Mote.SNOW, true, 3.4],
	"juanchao": [0x4a90ff, 0xa8e0ff, Flat.VORTEX, Up.NONE, 8, Mote.SNOW, false, 3.4],
	"qianxing": [0xffa04a, 0xffffff, Flat.FROST, Up.SWORD, 10, Mote.EMBER, true, 2.8],
}
const GOLD := Color(1.0, 0.84, 0.4)

static var _seal_sh: Shader
static var _up_sh: Shader
static var _pillar_sh: Shader
static var _seal_pig: Shader
static var _up_pig: Shader
static var _dot: Texture2D

const NOISE := """
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { return noise(p) * 0.6 + noise(p * 2.1) * 0.3 + noise(p * 4.3) * 0.1; }
"""

static func _shaders() -> void:
	if _seal_sh != null:
		return
	_seal_sh = Shader.new()
	_seal_sh.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 col_a : source_color = vec4(1.0);
uniform vec4 col_b : source_color = vec4(1.0);
uniform float stage = 1.0;     // 0..1: how complete the seal is
uniform float petals = 8.0;
uniform int figure = 0;
uniform float open = 1.0;      // 0..1: the seal draws itself outward
uniform float fade = 1.0;
""" + NOISE + """
float line(float d, float w) { return smoothstep(w, 0.0, abs(d)); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float spin = TIME * 0.6;
	float v = 0.0;      // brightness in the main colour
	float w = 0.0;      // brightness in the second colour
	// The bare outline: two rings.
	v += line(r - 0.78, 0.018) + line(r - 0.72, 0.008) * 0.6;
	if (stage >= 0.2) {
		// Petal pattern between the rings, and a soft glow over the whole disc.
		float pr = 0.46 + 0.24 * pow(abs(cos((a + spin) * petals * 0.5)), 0.7);
		v += line(r - pr, 0.016) * step(r, 0.72);
		v += smoothstep(0.8, 0.0, r) * 0.22 * (0.7 + 0.3 * fbm(p * 5.0 + TIME * 0.3));
		w += line(r - 0.44, 0.01);
	}
	if (stage >= 0.45 && r < 0.42) {
		// The figure at the centre.
		vec2 q = p / 0.4;
		float cs = cos(-spin * 1.5); float sn = sin(-spin * 1.5);
		q = vec2(q.x * cs - q.y * sn, q.x * sn + q.y * cs);
		float qr = length(q);
		float qa = atan(q.y, q.x);
		if (figure == 1) {
			float t = step(0.0, q.x);
			t = mix(t, 1.0, step(length(q - vec2(0.0, 0.5)), 0.5));
			t = mix(t, 0.0, step(length(q - vec2(0.0, -0.5)), 0.5));
			t = mix(t, 0.0, step(length(q - vec2(0.0, 0.5)), 0.16));
			t = mix(t, 1.0, step(length(q - vec2(0.0, -0.5)), 0.16));
			float inside = step(qr, 1.0);
			w += inside * mix(0.08, 0.9, t);
			v += line(qr - 1.0, 0.05);
		} else if (figure == 2) {
			float lr = 0.5 + 0.5 * pow(abs(cos(qa * petals * 0.5)), 0.6);
			w += line(qr - lr, 0.06) + step(qr, lr) * 0.25;
			w += line(qr - lr * 0.5, 0.05) * 0.7;
		} else if (figure == 3) {
			float ray = pow(abs(cos(qa * petals * 0.5)), 14.0);
			w += ray * smoothstep(1.0, 0.1, qr) * 1.2 + line(qr - 0.3, 0.05);
		} else if (figure == 4) {
			w += smoothstep(0.55, 1.0, sin(qa * 3.0 + qr * 9.0 - TIME * 7.0)) * smoothstep(1.0, 0.15, qr);
		}
	}
	if (stage >= 0.66) {
		// Rune marks: a turning band of dashes just inside the outer ring.
		float da = fract((a - spin * 1.3) / 6.2832 * petals * 3.0);
		w += step(da, 0.55) * line(r - 0.86, 0.022) * (0.6 + 0.4 * hash(vec2(floor((a - spin * 1.3) / 6.2832 * petals * 3.0), 1.0)));
		v += line(r - 0.9, 0.008);
	}
	if (stage >= 0.88) {
		// A burning rim.
		float fl = fbm(vec2(a * 5.0, r * 7.0 - TIME * 2.5));
		v += smoothstep(0.9, 0.96, r) * smoothstep(1.0, 0.93, r) * (0.5 + fl * 1.6);
	}
	// The seal draws itself from the centre outward, then fades as a whole.
	float mask = smoothstep(open + 0.02, open - 0.1, r);
	vec3 c = col_a.rgb * v + col_b.rgb * w;
	float ink = max(v, w);
#ifdef PIGMENT
	// The pigment under the light: the same marks in a flat deep tone, set a
	// little down-right like a printed shadow, so they read on bright ground.
	if (ink < 0.3) discard;
	ALBEDO = col_a.rgb * col_a.rgb * 0.55;
	ALPHA = 0.8 * mask * fade;
#else
	// Hard-edged light: marks are cut clean, with a brighter core where they are strongest.
	ALBEDO = c * 1.35 + vec3(0.35) * step(0.85, ink);
	ALPHA = (smoothstep(0.24, 0.32, ink) * 0.8 + step(0.85, ink) * 0.2) * mask * fade;
#endif
}"""
	_up_sh = Shader.new()
	_up_sh.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 col_a : source_color = vec4(1.0);
uniform vec4 col_b : source_color = vec4(1.0);
uniform int kind = 1;
uniform float fade = 1.0;
""" + NOISE + """
float seg(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a; vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)) - r;
}
float box(vec2 p, vec2 c, vec2 h, float r) {
	vec2 d = abs(p - c) - h + r;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}
float shape(vec2 p) {
	if (kind == 1) {            // an open palm
		float d = box(p, vec2(0.02, -0.38), vec2(0.34, 0.3), 0.14);
		d = min(d, seg(p, vec2(-0.22, -0.12), vec2(-0.3, 0.6), 0.08));
		d = min(d, seg(p, vec2(-0.05, -0.1), vec2(-0.06, 0.76), 0.085));
		d = min(d, seg(p, vec2(0.13, -0.12), vec2(0.17, 0.66), 0.08));
		d = min(d, seg(p, vec2(0.29, -0.2), vec2(0.4, 0.44), 0.07));
		d = min(d, seg(p, vec2(-0.26, -0.42), vec2(-0.68, -0.02), 0.09));
		return d;
	} else if (kind == 2) {     // three claw marks
		float d = 10.0;
		for (int i = 0; i < 3; i++) {
			float x = -0.42 + float(i) * 0.42;
			float t = clamp((0.8 - p.y) / 1.6, 0.0, 1.0);
			d = min(d, seg(p, vec2(x + 0.22, 0.8), vec2(x - 0.22, -0.8), 0.085 * sin(t * 3.14159) + 0.005));
		}
		return d;
	} else if (kind == 3) {     // a sword, point up
		float t = clamp((0.92 - p.y) / 0.45, 0.0, 1.0);
		float d = max(abs(p.x) - 0.1 * t, max(p.y - 0.92, -0.5 - p.y));
		d = min(d, box(p, vec2(0.0, -0.52), vec2(0.3, 0.04), 0.02));
		d = min(d, box(p, vec2(0.0, -0.74), vec2(0.045, 0.18), 0.02));
		return d;
	} else if (kind == 4) {     // a crescent
		return max(length(p) - 0.82, -(length(p - vec2(0.34, 0.08)) - 0.72));
	}
	// a bell
	float d = max(length(vec2(p.x, (p.y + 0.05) * 0.8)) - 0.62, -p.y - 0.62);
	d = min(d, box(p, vec2(0.0, -0.64), vec2(0.72, 0.05), 0.03));
	d = min(d, box(p, vec2(0.0, 0.8), vec2(0.07, 0.1), 0.03));
	return d;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float d = shape(p);
	float fire = fbm(vec2(p.x * 4.0, p.y * 4.0 - TIME * 2.6));
	float edge = smoothstep(0.05, 0.0, abs(d));
	float halo = smoothstep(0.22, 0.0, d) * step(0.0, d) * (0.25 + fire * 0.5);
	// Inside: flames that thin out toward the middle, so the scene shows through.
	float inner = step(d, 0.0) * (0.12 + pow(fire, 2.0) * 0.8) * smoothstep(-0.3, 0.0, d + 0.12 * fire);
	inner += step(d, 0.0) * smoothstep(0.05, 0.0, abs(d + 0.07)) * 0.5;
	vec3 c = col_a.rgb * (inner + halo) + col_b.rgb * edge * 1.2;
#ifdef PIGMENT
	// A solid painted silhouette: deep fill, a bright hard rim, light on top.
	if (d > 0.045) discard;
	ALBEDO = d > -0.02 ? col_b.rgb : col_a.rgb * col_a.rgb * 0.5;
	ALPHA = (d > -0.02 ? 0.95 : 0.62) * fade;
#else
	ALBEDO = c * 1.5;
	ALPHA = clamp(edge + halo + inner, 0.0, 1.0) * fade;
#endif
}"""
	_seal_pig = _pigment(_seal_sh.code, true)
	_up_pig = _pigment(_up_sh.code, false)
	_pillar_sh = Shader.new()
	_pillar_sh.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 col_a : source_color = vec4(1.0);
uniform vec4 col_b : source_color = vec4(1.0);
uniform float fade = 1.0;
""" + NOISE + """
void fragment() {
	float h = 1.0 - UV.y;      // 0 at the ground, 1 at the top
	float streak = fbm(vec2(UV.x * 14.0, h * 3.0 - TIME * 3.5));
	float core = pow(streak, 2.0) * 1.6 + 0.25;
	// Brightest where the cylinder is seen edge-on, so it reads as a column of light.
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	float a = core * (0.12 + rim * 0.75) * pow(1.0 - h, 1.6) * smoothstep(0.0, 0.05, h);
	ALBEDO = mix(col_a.rgb, col_b.rgb, streak * 0.7) * 1.4;
	ALPHA = clamp(a, 0.0, 1.0) * fade;
}"""

## The pigment twin of a light shader: mix blend instead of add, drawn first.
static func _pigment(code: String, offset: bool) -> Shader:
	var c := code.replace("blend_add", "blend_mix").replace("shader_type spatial;", "shader_type spatial;\n#define PIGMENT")
	if offset:
		c = c.replace("vec2 p = UV * 2.0 - 1.0;", "vec2 p = (UV + vec2(-0.008, -0.012)) * 2.0 - 1.0;")
	var sh := Shader.new()
	sh.code = c
	return sh

## A light material; with `pig`, it also draws a pigment pass underneath.
static func _mat(sh: Shader, a: Color, b: Color, pig: Shader = null) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("col_a", a)
	m.set_shader_parameter("col_b", b)
	if pig != null:
		var u := ShaderMaterial.new()
		u.shader = pig
		u.set_shader_parameter("col_a", a)
		u.set_shader_parameter("col_b", b)
		u.render_priority = -1
		m.next_pass = u
	return m

## Sets a parameter on a material and its pigment pass.
static func _param(m: ShaderMaterial, key: String, v: Variant) -> void:
	m.set_shader_parameter(key, v)
	if m.next_pass is ShaderMaterial:
		(m.next_pass as ShaderMaterial).set_shader_parameter(key, v)

static func _fade_out(node: Node3D, m: ShaderMaterial, hold: float, out := 0.35) -> void:
	var tw := node.create_tween()
	tw.tween_interval(hold)
	tw.tween_method(func(v: float): _param(m, "fade", v), 1.0, 0.0, out)
	tw.tween_callback(node.queue_free)

## Plays the signature effect of art `k` at level `L` for a hero who is at
## `at`, facing `face` (radians), for about `dur` seconds.
static func cast(world: Node3D, hero: Node3D, k: String, L: int, face: float, dur: float) -> void:
	if not LOOK.has(k):
		return
	_shaders()
	var d: Array = LOOK[k]
	var a := Color.hex(int(d[0]) * 256 + 255)
	var b := Color.hex(int(d[1]) * 256 + 255)
	if L >= 10:
		b = b.lerp(GOLD, 0.6)
	var stage := clampf((L - 1) / 9.0, 0.0, 1.0)
	var ahead: bool = d[6]
	var fwd := Vector3(sin(face), 0, cos(face))
	var radius := float(d[7]) * (0.62 + 0.38 * stage)
	var hold := maxf(0.75, dur + 0.15)
	var phone: bool = Q.is_mobile

	# 1. The seal on the ground. Under the hero it follows the hero; ahead it stays put.
	var sm := _mat(_seal_sh, a, b, _seal_pig)
	_param(sm, "stage", stage)
	_param(sm, "petals", float(d[4]))
	_param(sm, "figure", int(d[2]))
	_param(sm, "open", 0.0)
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	var seal := MeshInstance3D.new()
	seal.mesh = pm
	seal.material_override = sm
	seal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if ahead:
		world.add_child(seal)
		seal.global_position = hero.global_position + fwd * (radius * 0.75) + Vector3(0, 0.09, 0)
	else:
		hero.add_child(seal)
		seal.position = Vector3(0, 0.09, 0)
	seal.scale = Vector3.ONE * radius
	var st := seal.create_tween()
	st.tween_method(func(v: float): _param(sm, "open", v), 0.0, 1.1, 0.22).set_ease(Tween.EASE_OUT)
	_fade_out(seal, sm, hold)
	var centre := seal.global_position

	# 2. The art's name, written in the air.
	var l := Label3D.new()
	l.text = str(Game.skills[k]["n"]) + "！"
	l.font = Fx.font()
	l.font_size = 120
	l.pixel_size = 0.0042 * (0.8 + 0.4 * stage)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = Color(1, 0.98, 0.9)
	l.outline_size = 22
	l.outline_modulate = Color(a.r * 0.3, a.g * 0.3, a.b * 0.3, 1.0)
	world.add_child(l)
	l.global_position = hero.global_position + Vector3(0, 2.45, 0)
	l.rotation.z = 0.12
	l.scale = Vector3.ONE * 0.4
	var lt := l.create_tween()
	lt.tween_property(l, "scale", Vector3.ONE * 1.15, 0.1).set_ease(Tween.EASE_OUT)
	lt.tween_property(l, "scale", Vector3.ONE, 0.08)
	lt.tween_interval(maxf(0.35, hold - 0.3))
	lt.tween_property(l, "modulate:a", 0.0, 0.3)
	lt.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.3)
	lt.parallel().tween_property(l, "global_position:y", l.global_position.y + 0.5, 0.3)
	lt.tween_callback(l.queue_free)

	# 3. Drifting motes (from level 3).
	if stage >= 0.2:
		_motes(world, centre, radius, a.lerp(b, 0.4), int(d[5]), int((10 + 34 * stage) * (0.5 if phone else 1.0)), hold)

	# 4. The emblem (from level 5).
	if stage >= 0.44 and int(d[3]) != Up.NONE:
		var em := _mat(_up_sh, a, b, _up_pig)
		_param(em, "kind", int(d[3]))
		var q := QuadMesh.new()
		var es := (1.8 + 1.8 * stage) * (1.2 if int(d[3]) == Up.PALM else 1.0)
		q.size = Vector2(es, es)
		var e := MeshInstance3D.new()
		e.mesh = q
		e.material_override = em
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(e)
		# It faces back along the blow, so the player behind the hero sees it square on.
		var start := hero.global_position + fwd * (1.4 if ahead else 0.2) + Vector3(0, es * 0.5 + 0.1, 0)
		if not ahead:
			start += Vector3(0, 0.3, 0) - fwd * 1.2   # above and behind the hero, like a spirit standing over them
		e.global_position = start
		e.rotation.y = face
		e.scale = Vector3.ONE * 0.35
		var et := e.create_tween()
		et.set_parallel(true)
		et.tween_property(e, "scale", Vector3.ONE, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		if ahead:
			et.tween_property(e, "global_position", start + fwd * (2.0 + 2.0 * stage), hold + 0.3).set_ease(Tween.EASE_OUT)
		_fade_out(e, em, hold * 0.8, 0.4)

	# 5. The pillar of light (from level 7).
	if stage >= 0.66:
		var pmat := _mat(_pillar_sh, a, b)
		var cyl := CylinderMesh.new()
		var ht := 6.0 + 6.0 * stage
		cyl.top_radius = radius * 0.1
		cyl.bottom_radius = radius * 0.2
		cyl.height = ht
		cyl.cap_top = false
		cyl.cap_bottom = false
		cyl.radial_segments = 20
		var p := MeshInstance3D.new()
		p.mesh = cyl
		p.material_override = pmat
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(p)
		p.global_position = centre + Vector3(0, ht * 0.5, 0)
		p.scale = Vector3(0.2, 1, 0.2)
		var pt := p.create_tween()
		pt.tween_property(p, "scale", Vector3.ONE, 0.18).set_ease(Tween.EASE_OUT)
		_fade_out(p, pmat, hold * 0.7, 0.45)

	# 6. Light on the surroundings and a shock ring (from level 9).
	if stage >= 0.88:
		Fx.ring(world, centre, radius * 1.7, b, 0.5)
		if not phone:
			var li := OmniLight3D.new()
			li.light_color = a
			li.light_energy = 0.0
			li.omni_range = radius * 3.0
			world.add_child(li)
			li.global_position = centre + Vector3(0, 1.6, 0)
			var tt := li.create_tween()
			tt.tween_property(li, "light_energy", 4.0, 0.1)
			tt.tween_interval(hold * 0.6)
			tt.tween_property(li, "light_energy", 0.0, 0.4)
			tt.tween_callback(li.queue_free)

static func _motes(world: Node3D, at: Vector3, radius: float, col: Color, kind: int, n: int, hold: float) -> void:
	if _dot == null:
		_dot = load("res://assets/gen/dot.png")
	var p := CPUParticles3D.new()
	p.amount = maxi(4, n)
	p.lifetime = 1.1
	p.lifetime_randomness = 0.4
	p.explosiveness = 0.15
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = radius * 0.8
	p.emission_ring_inner_radius = radius * 0.15
	p.emission_ring_height = 0.2
	p.spread = 25.0
	var add := true
	match kind:
		Mote.PETAL:
			p.direction = Vector3(0.3, 1, 0)
			p.initial_velocity_min = 1.0
			p.initial_velocity_max = 2.6
			p.gravity = Vector3(0.6, -1.4, 0)
			add = false
		Mote.SNOW:
			p.direction = Vector3(0, 1, 0)
			p.initial_velocity_min = 0.8
			p.initial_velocity_max = 2.2
			p.gravity = Vector3(0, -1.0, 0)
		Mote.BUBBLE:
			p.direction = Vector3(0, 1, 0)
			p.initial_velocity_min = 0.5
			p.initial_velocity_max = 1.6
			p.gravity = Vector3(0, 0.6, 0)
		_:
			p.direction = Vector3(0, 1, 0)
			p.initial_velocity_min = 1.6
			p.initial_velocity_max = 4.2
			p.gravity = Vector3(0, 1.5, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.4))
	cv.add_point(Vector2(0.25, 1.0))
	cv.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = cv
	var q := QuadMesh.new()
	var s := 0.2 if kind == Mote.BUBBLE else 0.13
	q.size = Vector2(s, s)
	var m := Fx.glow(col, 0.95, add)
	if add:
		m.albedo_color = Color(col.r * 1.6, col.g * 1.6, col.b * 1.6, 0.95)
	m.albedo_texture = _dot
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(p)
	p.global_position = at + Vector3(0, 0.1, 0)
	p.emitting = true
	# Tied to the node itself, so nothing is left waiting if the scene goes first.
	var tw := p.create_tween()
	tw.tween_interval(hold)
	tw.tween_callback(p.set.bind("emitting", false))
	tw.tween_interval(1.6)
	tw.tween_callback(p.queue_free)

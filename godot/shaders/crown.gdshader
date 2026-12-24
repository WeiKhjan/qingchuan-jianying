shader_type spatial;
// The part of a shock that stands up off the ground: a ring wall whose outline
// belongs to its element (tongues of fire, a splash, teeth of ice, rays of light).
// Same flat tones and stepped time as cel_fx.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 col : source_color = vec4(0.5, 0.75, 1.0, 1.0);
uniform float t = 0.0;
uniform float steps = 8.0;
uniform float seed = 0.0;
uniform int elem = 0;
uniform float foe = 0.0;
uniform float round_ = 20.0;      // how many tongues or teeth fit round it

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float tri(float x) { return 1.0 - abs(fract(x) * 2.0 - 1.0); }

void fragment() {
	float ts = min(floor(t * steps + 0.001) / steps, 1.0);
	float hold = floor(t * steps + 0.001) + seed * 17.0;
	float h = UV.y;
	float x = UV.x * round_;
	float cell = floor(x);
	float rise = pow(max(sin(clamp(0.12 + ts * 0.88, 0.0, 1.0) * 3.14159), 0.0), 0.6);
	float H = 0.3;
	float hole = -1.0;
	float gap = 0.0;
	if (elem == 1 || elem == 6) {
		float lean = x + h * (elem == 1 ? 0.5 : 1.3) * sin(cell);
		H = 0.22 + 0.55 * pow(tri(lean * 0.8 + hold * 0.3), 1.3) * (0.4 + 0.9 * hash(vec2(floor(lean * 0.8 + hold * 0.3), seed))) + 0.3 * noise(vec2(x * 2.0, hold - h * 3.0));
	} else if (elem == 3) {
		H = 0.42 + 0.26 * sin(x * 2.1 + seed * 9.0) + 0.24 * noise(vec2(x * 1.7, hold * 0.6));
		// drops thrown off the lip
		float d = length(vec2((fract(x) - 0.5) * 0.9, (h - 0.62 - 0.3 * hash(vec2(cell, seed))) * 3.0));
		if (d < 0.17 * rise) { H = 1.0; }
	} else if (elem == 2 || elem == 10) {
		float lean = x + (elem == 10 ? h * 0.8 : 0.0);
		H = 0.12 + tri(lean) * (0.35 + 0.62 * hash(vec2(floor(lean), seed)));
	} else if (elem == 4) {
		H = 0.32 + 0.5 * smoothstep(0.1, 0.95, noise(vec2(x * 0.9, hold * 0.25))) + 0.1 * noise(vec2(x * 3.0, h * 4.0 + hold));
		hole = noise(vec2(x * 1.3, h * 4.0 - hold * 0.4)) - 0.2;
	} else if (elem == 5) {
		// the petals of a lotus, a tall row behind a short one
		float back = 0.3 + 0.66 * pow(tri(x * 0.62), 0.62) * (0.8 + 0.2 * hash(vec2(floor(x * 0.62), seed)));
		float fore = 0.16 + 0.44 * pow(tri(x * 0.62 + 0.5), 0.62);
		H = max(back - 0.16 * (1.0 - tri(x * 0.62)), fore);
		if (abs(h - fore * rise) < 0.035 || tri(x * 0.62) < 0.05) { gap = 1.0; }
	} else if (elem == 7 || elem == 8) {
		// a turning band: strokes that climb as they go round
		float climb = fract(h * 2.2 - UV.x * 3.0 + ts * 0.8 + seed);
		H = climb < 0.3 * (1.0 - h) + 0.05 ? 0.95 : 0.06;
	} else {
		H = 0.1 + 0.3 * tri(x * 0.7 + seed) * hash(vec2(floor(x * 0.7 + seed), 3.0)) + 0.14 * noise(vec2(x * 3.0, hold));
	}
	H *= rise;
	if (h > H) discard;
	if (hole > -1.0 && hole < 0.1) discard;
	if (noise(vec2(x * 1.4 + seed * 7.0, h * 5.0 + hold * 0.4)) < ts * 1.15 - 0.42) discard;
	float k = h / max(H, 0.001);
	vec3 bright = col.rgb;
	vec3 deep = mix(col.rgb * col.rgb * 0.72, vec3(0.42, 0.012, 0.03), foe * 0.55);
	vec3 core = mix(vec3(1.7), col.rgb * 1.2 + 0.75, 0.45);
	bool lip = elem == 5 || elem == 2 || elem == 3 || elem == 10 || elem == 0 || elem == 9;     // the light sits on the lip, not at the root
	float g = lip ? k : 1.0 - k;
	ALBEDO = g > 0.8 ? core : (g > 0.42 ? bright : deep);
	if (gap > 0.5) ALBEDO = deep;
	ALPHA = col.a * (g > 0.42 ? 0.95 : 0.66);
}

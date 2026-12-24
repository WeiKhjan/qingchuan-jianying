shader_type spatial;
// Something lying on the ground for a while (a poison cloud, frost, embers, a
// circle of light): a slow swirl in two flat tones inside a clear, uneven rim.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 col : source_color = vec4(0.4, 1.0, 0.25, 0.3);
uniform int elem = 0;
uniform float seed = 0.0;
uniform float open = 1.0;
uniform float fade = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float time = floor(TIME * 10.0) / 10.0;
	float a = atan(p.y, p.x);
	float rim = 0.975 + 0.022 * sin(a * 13.0 + seed * 9.0 + time) * (elem == 5 ? 0.0 : 1.0);     // the edge is where it hurts, so it stays true
	rim *= open;
	if (r > rim) discard;
	float turn = (elem == 2 ? 0.0 : 0.5) * time + r * 1.7;
	float cs = cos(turn); float sn = sin(turn);
	vec2 q = vec2(p.x * cs - p.y * sn, p.x * sn + p.y * cs);
	float n = noise(q * 3.4 + seed * 13.0) * 0.65 + noise(q * 7.5 - time * 0.5) * 0.35;
	float strong = step(0.56, n);
	float pop = 0.0;
	if (elem == 4 || elem == 1) {
		// bubbles, or embers, that swell and burst
		vec2 g = p * 6.0 + seed * 7.0;
		vec2 id = floor(g);
		float ph = fract(time * 0.7 + hash(id));
		float d = length(fract(g) - 0.5 - (vec2(hash(id + 3.0), hash(id + 7.0)) - 0.5) * 0.5);
		pop = step(0.55, hash(id + 1.0)) * step(d, 0.26 * ph) * step(0.17 * ph, d + (elem == 1 ? 1.0 : 0.0));
	}
	float edge = step(rim - 0.035, r);
	ALBEDO = edge > 0.5 || pop > 0.5 ? mix(col.rgb, vec3(1.3), 0.4) : (strong > 0.5 ? col.rgb : col.rgb * col.rgb * 0.6);
	ALPHA = clamp(edge * 0.85 + pop * 0.6 + col.a * (strong > 0.5 ? 1.35 : 0.85), 0.0, 0.92) * fade;
}

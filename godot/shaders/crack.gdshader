shader_type spatial;
// Broken ground: cracks that run out from a blow, lit from below while they
// are fresh, then dark, then gone.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 col : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform vec3 air = vec3(1.0);
uniform float t = 0.0;
uniform float seed = 0.0;

vec2 hash2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// Distance to the nearest edge between cells.
float edges(vec2 x) {
	vec2 n = floor(x); vec2 f = fract(x);
	float a = 8.0; float b = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j));
		vec2 r = g + hash2(n + g) - f;
		float d = dot(r, r);
		if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
	}
	return sqrt(b) - sqrt(a);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2832;
	float reach = smoothstep(0.0, 0.12, t) * (0.62 + 0.38 * hash(vec2(floor(a * 13.0 + 13.0), seed)));
	if (r > reach) discard;
	// long cells pulled along the radius read as cracks running outward
	float e = edges(vec2(a * 13.0 + seed * 9.0, r * 2.4 + seed * 5.0));
	float e2 = edges(p * 5.0 + seed * 21.0);
	float w = 0.2 * (1.0 - r / max(reach, 0.01)) + 0.02;
	float line = max(step(e, w), step(e2, w * 0.55) * step(r, reach * 0.6));
	float hot = smoothstep(0.42, 0.05, t);
	float gone = smoothstep(1.0, 0.7, t);
	vec3 dark = vec3(0.15, 0.12, 0.1) * air;
	ALBEDO = line > 0.5 ? mix(dark, col.rgb * 1.6 + 0.25, hot * step(min(e, e2 * 1.6), w * 0.5)) : dark;
	ALPHA = gone * (line > 0.5 ? 0.6 : 0.18 * smoothstep(reach, 0.0, r));
	if (ALPHA < 0.02) discard;
}

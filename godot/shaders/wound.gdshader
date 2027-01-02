shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
// Cracks of light on a boss that has been worn down: a few dull ones at first, then crimson
// and wide, with the heat breathing through them.

uniform vec3 tint : source_color = vec3(1.0, 0.55, 0.2);
uniform float depth = 0.4;       // 0 to 1: how far gone
uniform float heat = 0.0;        // a red sheen over the whole body

vec2 cell(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

void fragment() {
	vec2 p = UV * 13.0;
	vec2 at = floor(p);
	vec2 f = fract(p);
	float near = 8.0;
	float next = 8.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 o = vec2(float(x), float(y));
			float d = length(o + cell(at + o) - f);
			if (d < near) { next = near; near = d; } else if (d < next) { next = d; }
		}
	}
	float some = step(1.0 - mix(0.28, 0.8, depth), cell(floor(UV * 4.0) + 7.0).x);
	float line = (1.0 - smoothstep(0.02, 0.05 + 0.05 * depth, next - near)) * some;
	float pulse = 0.75 + 0.25 * sin(TIME * mix(2.0, 5.0, depth));
	ALBEDO = tint;
	ALPHA = clamp(line * (0.45 + 0.5 * depth) * pulse + heat, 0.0, 1.0);
}

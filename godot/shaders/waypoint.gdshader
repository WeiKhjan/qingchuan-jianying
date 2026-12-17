shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

varying float height;

void vertex() {
	height = VERTEX.y + 1.5;
}

void fragment() {
	// Mark the actual travel radius at ground level. Trails of light rise
	// from the boundary, leaving a clear view through the exit.
	float column = UV.x * 32.0;
	float seed = fract(sin(floor(column) * 39.13) * 983.5);
	float phase = fract(TIME * (0.28 + seed * 0.13) + seed * 26.0);
	vec2 local = vec2(fract(column) - 0.5, (height - phase * 2.85) * 0.69);
	float spark = (1.0 - smoothstep(0.012, 0.092, abs(local.x) + abs(local.y))) * sin(phase * PI);
	float rim = 1.0 - smoothstep(0.01, 0.04, abs(height - 0.12));
	float wisp = 0.24 + 0.15 * sin(column * PI + TIME * 2.0);
	float glow = wisp * exp(-height * 2.6);
	ALBEDO = vec3(1.5, 0.87, 0.26) + vec3(0.6, 0.8, 0.65) * spark;
	ALPHA = min(1.0, 0.78 * rim + glow + spark);
}

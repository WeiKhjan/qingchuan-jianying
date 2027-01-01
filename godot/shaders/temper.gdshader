shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// 淬炼: a light in the steel itself, strongest along its edges, with a slow gleam running up it.
uniform vec3 tint : source_color = vec3(0.43, 0.88, 0.78);
uniform float power = 0.5;
varying vec3 at;
void vertex() {
	at = VERTEX;
}
void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
	float run = fract(length(at) * 0.75 - TIME * 0.45);
	float gleam = smoothstep(0.0, 0.12, run) * (1.0 - smoothstep(0.12, 0.34, run));
	ALBEDO = tint * (0.16 + 0.75 * rim + 0.7 * gleam) * power;
}

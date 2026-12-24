shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/air.gdshaderinc"

// Banks of mist lying between the trees at the rim of a map, so the woods recede in layers.
uniform vec3 veil : source_color = vec3(0.8);
uniform float power = 0.4;
varying float seed;
varying float seen;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	seed = fract(root.x * 0.37 + root.z * 0.73);
	vec3 to = CAMERA_POSITION_WORLD - root;
	vec3 side = normalize(vec3(to.z, 0.0, -to.x));
	vec3 w = root + vec3(0.0, UV.y * length(MODEL_MATRIX[1].xyz), 0.0) + side * (UV.x - 0.5) * length(MODEL_MATRIX[0].xyz);
	seen = smoothstep(16.0, 30.0, length(to.xz));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	float n = noise(vec2(UV.x * 5.0 + seed * 50.0 + TIME * 0.03, UV.y * 2.2 - TIME * 0.02)) * 0.6
		+ noise(vec2(UV.x * 11.0 - TIME * 0.05, UV.y * 5.0 + seed * 20.0)) * 0.4;
	float a = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x) * smoothstep(0.0, 0.12, UV.y);
	a *= 1.0 - smoothstep(0.1, 0.95, UV.y + (n - 0.5) * 0.8);
	ALBEDO = veil;
	ALPHA = a * power * seen;
}

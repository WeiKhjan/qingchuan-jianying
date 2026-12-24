shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/air.gdshaderinc"

// Light falling between the trees in slanting beams. Each quad turns about its own beam to
// face the camera, and fades out before the camera can stand in it.
uniform float power = 0.1;
varying float seed;
varying float seen;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float wide = length(MODEL_MATRIX[0].xyz);
	float tall = length(MODEL_MATRIX[1].xyz);
	seed = fract(root.x * 0.37 + root.z * 0.73);
	vec3 to = CAMERA_POSITION_WORLD - root;
	vec3 side = normalize(cross(air_dir, to) + vec3(0.0001));
	vec3 w = root + air_dir * UV.y * tall + side * (UV.x - 0.5) * wide;
	float d = length(to.xz);
	seen = smoothstep(5.0, 13.0, d) * (1.0 - smoothstep(34.0, 52.0, d));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	float across = 1.0 - abs(UV.x - 0.5) * 2.0;
	float bands = 0.6 + 0.4 * sin(UV.x * 19.0 + seed * 40.0 + TIME * 0.17) * sin(UV.x * 7.0 - TIME * 0.11 + seed * 9.0);
	float a = smoothstep(0.0, 0.8, across) * bands;
	a *= smoothstep(0.0, 0.16, UV.y) * (1.0 - smoothstep(0.45, 1.0, UV.y));
	a *= 0.75 + 0.25 * sin(TIME * 0.35 + seed * 30.0);
	ALBEDO = air_sun.rgb * power * a * seen;
}

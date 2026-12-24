shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// The soft bloom round a lamp, which the browser renderer has none of. One mesh to a colour,
// because that renderer drops per-instance colours.
uniform vec3 dye : source_color = vec3(1.0, 0.7, 0.4);
uniform float power = 0.5;
varying float beat;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	beat = 0.86 + 0.14 * sin(TIME * 1.7 + root.x * 3.1 + root.z * 1.7);
	vec4 v = VIEW_MATRIX * vec4(root, 1.0);
	v.xy += (UV - 0.5) * s;
	v.z += s * 0.16;                 // clear of the ball it surrounds
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	float d = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = dye * (d * d * 0.55 + d * d * d * d * d * 0.7) * power * beat;
}

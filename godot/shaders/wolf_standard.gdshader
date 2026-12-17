shader_type spatial;
render_mode cull_disabled;

uniform float offset;
varying float folds;
void vertex() {
	float t = TIME * 2.3 + offset;
	float wave = UV.x * 10.0 + UV.y * 3.6 - t;
	// The top edge is fixed to the crossbar.
	folds = sin(wave);
	VERTEX.z += UV.y * (0.105 * folds + 0.12 * sin(t + UV.y * 4.0));
	VERTEX.x += UV.y * UV.y * (0.20 + 0.15 * sin(t * 0.55));
	NORMAL = normalize(vec3(-0.65 * UV.y * cos(wave), 0.0, 1.0));
}

void fragment() {
	vec2 p = vec2(abs(UV.x - 0.5) * 2.0, (UV.y - 0.43) * 4.2);
	float tip = 0.985 - 0.13 * (1.0 - p.x) - 0.017 * sin(UV.x * 39.0);
	ALPHA = step(UV.y, tip);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	// Mirrored ears, mask, long muzzle and slanted eyes.
	bool ears = p.x < 0.61 && p.y > 0.04 - p.x * 1.15 && p.y < -0.08;
	bool face = p.y > -0.34 && p.x < min(0.74 + p.y * 0.65, 0.64 - p.y * 0.88);
	bool eye = abs(p.y + 0.41 * p.x - 0.10) < 0.055 && p.x > 0.095 && p.x < 0.46;
	bool line = abs(length(p) - 0.78) < 0.028 || abs(p.x - 0.91) < 0.024 || UV.y < 0.042;
	vec3 red = mix(vec3(0.13, 0.009, 0.012), vec3(0.45, 0.032, 0.017), 1.0 - UV.y);
	ALBEDO = (line || ((ears || face) && !eye) ? vec3(0.96, 0.62, 0.24) : red) * (0.87 + 0.13 * folds);
	ROUGHNESS = 0.94;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}

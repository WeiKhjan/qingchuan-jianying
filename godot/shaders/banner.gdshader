shader_type spatial;
render_mode cull_disabled;

// A war banner on its pole: woven cloth with a bound edge, a swallow tail, a painted
// flame in a ring, and folds that travel away from the pole.
uniform vec3 dye : source_color = vec3(0.42, 0.06, 0.05);
uniform vec3 bind : source_color = vec3(0.55, 0.36, 0.13);
uniform float offset = 0.0;
varying float fold;

void vertex() {
	float t = TIME * 1.7 + offset;
	float k = UV.x * (0.5 + 0.7 * UV.y);
	fold = sin(UV.x * 7.0 - t + UV.y * 1.6);
	VERTEX.z += (fold * 0.1 + sin(UV.x * 3.0 - t * 0.6) * 0.12) * k;
	VERTEX.y -= UV.x * 0.05;
}

void fragment() {
	vec2 uv = UV;
	float hem = 1.0 - 0.17 * (1.0 - abs(uv.x - 0.5) * 2.0);       // the notch of the tail
	if (uv.y > hem) discard;
	float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, hem - uv.y) * 1.5);
	float weave = 0.93 + 0.07 * sin(uv.x * 260.0) * sin(uv.y * 390.0);
	vec3 c = dye * weave * (0.85 + 0.3 * smoothstep(-0.9, 0.9, fold));
	c *= 1.0 - 0.3 * smoothstep(0.6, 1.0, uv.y);                      // dust and smoke at the foot
	vec2 q = (uv - vec2(0.5, 0.4)) * vec2(1.0, 1.54);
	float r = length(q);
	float ring = smoothstep(0.022, 0.012, abs(r - 0.31));
	float t = clamp((q.y + 0.24) / 0.44, 0.0, 1.0);                    // 0 at the tip, 1 at the foot
	float wide = 0.4 * pow(t, 1.3) * sqrt(1.0 - t);
	float flame = step(0.02, t) * step(t, 0.98) * smoothstep(0.012, 0.0, abs(q.x + 0.055 * (1.0 - t) * sin(q.y * 21.0)) - wide);
	float heart = clamp((q.y + 0.04) / 0.22, 0.0, 1.0);
	flame *= smoothstep(-0.006, 0.006, abs(q.x - 0.02 * sin(q.y * 24.0)) - 0.17 * pow(heart, 1.2) * sqrt(1.0 - heart));
	c = mix(c, bind, max(ring, flame) * 0.85);
	c = mix(c, bind * 0.9, smoothstep(0.05, 0.04, edge) * (1.0 - smoothstep(0.022, 0.012, edge)));
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	BACKLIGHT = dye * 0.15;
}

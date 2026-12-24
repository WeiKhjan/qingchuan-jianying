shader_type spatial;
// Cel dust puffs for CPUParticles3D: a lumpy two-tone cloud (lit top, cool
// shadow underneath) with a hard edge, which tears into holes and cools in
// colour as it ages instead of fading evenly. The particle's colour ramp
// alpha is only a quick fade-in; the age comes from the particle's phase.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 col : source_color = vec4(0.72, 0.66, 0.56, 1.0);
uniform float opacity = 0.72;
uniform float heat = 0.0;     // above 0, a puff of flame or force: a lit heart (whiter toward 1), its own colour, then deep

varying float seed;
varying float life;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	// Billboard, as the standard particle material does it.
	mat4 w = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * w * mat4(vec4(s, 0.0, 0.0, 0.0), vec4(0.0, s, 0.0, 0.0), vec4(0.0, 0.0, s, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	// CPUParticles3D: custom.x is the particle's fixed start angle, custom.y its life phase.
	seed = fract(INSTANCE_CUSTOM.x * 0.159 + 0.37);
	life = INSTANCE_CUSTOM.y;
}

void fragment() {
	// Age in steps: dust drawings hold a little longer than light.
	float age = floor(life * 7.0 + 0.001) / 7.0;
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float edge = 0.72 + 0.22 * noise(vec2(a * 2.2 + seed * 20.0, seed * 5.0));
	if (r > edge) discard;
	// Holes grow from the inside out as the puff thins.
	float hole = noise(p * 3.2 + vec2(seed * 11.0, seed * 4.0 + age * 0.8));
	if (hole < age * 1.15 - 0.3) discard;
	// Lit cap toward the top-left, cool shadow underneath, split by a hard line.
	float lit = step(0.0, -p.y * 0.8 - p.x * 0.3 + 0.12 + 0.18 * noise(vec2(a * 1.5, seed * 9.0)));
	vec3 shade = col.rgb * vec3(0.66, 0.68, 0.8);
	vec3 c = mix(shade, col.rgb * 1.08, lit);
	// Cooling: the colour greys and cools as it hangs in the air.
	c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(0.92, 0.95, 1.05), age * 0.5 * (1.0 - heat));
	if (heat > 0.1) {
		float hot = 1.0 - r * 0.85 - age * 1.1 + 0.25 * noise(p * 2.6 + seed * 9.0);
		c = hot > 0.42 ? mix(col.rgb * 1.3 + 0.12, vec3(1.5), heat * 0.65) : (hot > -0.1 ? col.rgb * 1.12 : col.rgb * col.rgb * 0.55);
	}
	ALBEDO = c;
	// A soft rim: the puff thins into the air instead of ending like cut paper.
	ALPHA = opacity * COLOR.a * smoothstep(edge, edge - 0.3, r) * smoothstep(0.0, 0.16, hole - (age * 1.15 - 0.3));
}

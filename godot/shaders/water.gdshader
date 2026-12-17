shader_type spatial;
render_mode cull_disabled;

uniform vec3 deep : source_color;
uniform vec3 jade : source_color;
uniform float strength;
varying vec2 shore;

void vertex() {
	shore = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	// World-space coordinates keep ripples continuous across the tiled river
	// and the radial meshes of the smaller pools. No screen texture required.
	vec2 p = shore;
	float swell = sin(dot(p, vec2(0.83, 1.73)) + TIME * 0.72);
	float wave = sin(dot(p, vec2(-1.7, 4.5)) - TIME * 1.45 + swell);
	float ripple = sin(dot(p, vec2(3.6, 13.0)) + TIME * 2.2 + wave * 1.7);
	float detail = 1.0 - smoothstep(8.0, 32.0, length(VERTEX));
	vec2 slope = vec2(swell * 0.045 - wave * 0.04, wave * 0.065 + ripple * detail * 0.055);
	NORMAL = normalize(mat3(VIEW_MATRIX) * vec3(slope.x * strength, 1.0, slope.y * strength));
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float streak = smoothstep(0.86, 1.0, 0.55 * ripple + 0.45 * wave) * detail;
	ALBEDO = mix(deep, jade, 0.21 + 0.11 * swell + 0.12 * wave + fresnel * 0.48 + streak * 0.25);
	ROUGHNESS = mix(0.3, 0.13, fresnel);
	SPECULAR = 0.72;
}

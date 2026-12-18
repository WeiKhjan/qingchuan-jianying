shader_type spatial;
render_mode unshaded;

varying float heat;

void vertex() {
	// Each flame tapers to a point. Ripples rise from the logs and the
	// crosswind has the most leverage near the tips.
	float h = VERTEX.y;
	float wave = TIME * 8.0 + MODEL_MATRIX[3].x - 6.0 * h;
	float gust = sin(wave + VERTEX.x * 5.0 + VERTEX.z * 3.0);
	VERTEX.x += h * (0.14 + 0.11 * gust + 0.07 * sin(wave * 1.71));
	VERTEX.z += h * 0.085 * cos(wave * 1.32 + VERTEX.x * 2.0);
	VERTEX.y *= 1.0 + gust * 0.12;
	heat = clamp(1.07 - h - length(VERTEX.xz) * 0.48 + 0.08 * gust, 0.0, 1.0);
}

void fragment() {
	vec3 gold = vec3(1.0, 0.34, 0.019);
	vec3 flame = mix(vec3(0.96, 0.048, 0.003), gold, smoothstep(0.01, 0.43, heat));
	ALBEDO = mix(flame, vec3(1.0, 0.89, 0.32), smoothstep(0.43, 0.89, heat)) * (1.1 + heat);
}

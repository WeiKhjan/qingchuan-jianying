shader_type spatial;
render_mode unshaded;

// Anything that shines by itself: pale at the heart, its own colour toward the edge.
uniform vec3 dye : source_color = vec3(1.0, 0.6, 0.2);

void fragment() {
	float core = pow(clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0), 2.2);
	ALBEDO = mix(dye * 0.95, mix(dye, vec3(1.0), 0.62) * 1.25, core);
}

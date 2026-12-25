shader_type spatial;
render_mode cull_disabled;
// The weft changes direction on alternate courses. Fade individual strands
// before their spacing falls below two pixels.
varying vec2 radial;
void vertex() {
	radial = VERTEX.xz;
}
void fragment() {
	float r = length(radial);
	vec2 cells = UV * vec2(11.0, 29.0);
	vec2 fade = 1.0 - smoothstep(vec2(0.1), vec2(0.49), fwidth(cells));
	float cross_over = sin(cells.x * PI) * sin(cells.y * PI);
	float weave = 0.12 * cross_over * fade.x * fade.y
		+ 0.075 * sin(TAU * cells.y) * fade.y + 0.045 * cos(TAU * cells.x) * fade.x;
	float rib = pow(0.5 + 0.5 * cos(UV.x * TAU * 3.0), 8.0);
	float bound = smoothstep(0.258, 0.265, r) * (1.0 - smoothstep(0.274, 0.278, r));
	vec3 straw = COLOR.rgb * (0.97 + weave - 0.13 * rib);
	float stitch = smoothstep(0.23, 0.65, cos(cells.x * TAU)) * fade.x * bound;
	straw = mix(straw, vec3(0.86,0.62,0.32), stitch * 0.75);
	ALBEDO = OUTPUT_IS_SRGB ? straw : pow(straw, vec3(2.2));
	ROUGHNESS = mix(0.83, 0.48, bound);
	SPECULAR = 0.21;
}

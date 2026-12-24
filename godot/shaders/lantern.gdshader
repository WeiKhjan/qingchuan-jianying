shader_type spatial;
// The frame blocks some of the light inside the paper shell. UV goes once
// around the drum and from the bottom hoop to the top, whatever its size.
global uniform float lantern_light;
uniform vec3 dye : source_color;
uniform vec3 flame : source_color;

float rib(float t, float width) {
	float pixel = fwidth(t);
	float d = abs(fract(t + 0.5) - 0.5);
	return (1.0 - smoothstep(width, width + max(0.005, pixel), d))
		* (1.0 - smoothstep(0.15, 0.5, pixel));
}

void fragment() {
	float upright = rib(UV.x * 12.0, 0.023);
	float hoops = rib(UV.y * 18.0, 0.036);
	float frame = 1.0 - 0.31 * upright - 0.21 * hoops;
	float edge = abs(2.0 * UV.y - 1.0);
	float waist = 1.0 - smoothstep(0.65, 1.0, edge) * 0.5;
	float core = max(0.0, 1.0 - edge * edge);
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// Flecks of fibre seen close up, filtered away before they shimmer.
	vec2 cell = UV * vec2(196.0, 96.0);
	float grain = fract(dot(fract(floor(cell) * vec2(0.1031, 0.0973)), vec2(17.17, 11.7)));
	float fibre = (grain - 0.5) * 0.14 * (1.0 - smoothstep(0.25, 1.0, length(fwidth(cell))));
	float transmit = core * core * (0.12 + 0.88 * face * face);
	ALBEDO = dye * (frame + fibre) * waist * (0.68 + 0.32 * face);
	ROUGHNESS = 0.84;
	SPECULAR = 0.16;
	EMISSION = mix(dye * 0.58, flame, transmit) * (0.25 + transmit * 1.25)
		* frame * frame * waist * (0.09 + 1.42 * lantern_light);
}

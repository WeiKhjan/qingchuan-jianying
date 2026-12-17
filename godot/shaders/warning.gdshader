shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color;
uniform float reach;
uniform float half_width; // zero for a sector or disc
uniform float half_angle;
uniform float progress;
uniform bool clash;
varying vec2 ground;

void vertex() {
	ground = VERTEX.xz;
}

float band(float distance_m, float width, float aa) {
	return 1.0 - smoothstep(width, width + aa, abs(distance_m));
}

void fragment() {
	bool lane = half_width > 0.0;
	float r = length(ground);
	float along = lane ? ground.y : r;
	float edge = reach - along;
	// Work in metres so the outline stays the same weight on a short
	// sword cut and a long charge. A full circle has no radial seam.
	if (lane) {
		edge = min(edge, min(half_width - abs(ground.x), ground.y));
	} else if (half_angle < 3.1415) {
		float angle = atan(abs(ground.x), ground.y + 0.00001);
		edge = min(edge, r * sin(clamp(half_angle - angle, 0.0, 1.5708)));
	}
	float aa = clamp(fwidth(along), 0.008, 0.09);
	float rim = band(edge, 0.045, aa);
	float ink = band(edge, 0.10, aa);
	float stripe = 0.0;
	if (clash) {
		rim = max(rim, band(edge - 0.18, 0.023, aa));
	} else {
		stripe = band(mod(ground.x + ground.y, 0.56) - 0.28, 0.075, aa);
	}
	float gap = along - progress * reach;
	float front = band(gap, 0.045, aa);
	float fill = 1.0 - smoothstep(-aa, aa, gap);
	float light = max(front, rim);
	float urgent = smoothstep(0.72, 1.0, progress);
	vec3 base = tint * (0.58 + 0.42 * fill) * (1.0 - 0.85 * ink) * (1.0 - 0.72 * stripe);
	ALBEDO = mix(base, mix(tint, vec3(1.0), 0.22 + 0.48 * urgent), light);
	ALPHA = mix(0.12 + 0.2 * fill + 0.35 * stripe, 0.94, max(light, ink * 0.7));
}

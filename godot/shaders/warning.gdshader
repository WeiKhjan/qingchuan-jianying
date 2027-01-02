shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color;
uniform float reach;
uniform float half_width; // zero for a sector or disc
uniform float half_angle;
uniform float inner = 0.0; // a ring: safe ground within
uniform float progress;
uniform bool clash;
uniform bool lit_cast = false;
uniform float release_age = -1.0;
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
		if (clash) {
			// A charge sweeps a body through the lane, including both ends.
			edge = half_width - length(vec2(ground.x, ground.y - clamp(ground.y, 0.0, reach)));
			if (edge < 0.0) { discard; }
		} else {
			edge = min(edge, min(half_width - abs(ground.x), ground.y));
		}
	} else if (half_angle < 3.1415) {
		float angle = atan(abs(ground.x), ground.y + 0.00001);
		edge = min(edge, r * sin(clamp(half_angle - angle, 0.0, 1.5708)));
	}
	if (inner > 0.0) {
		edge = min(edge, r - inner);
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
	float gap = along - mix(inner, reach, progress);
	float front = band(gap, 0.045, aa);
	float fill = 1.0 - smoothstep(-aa, aa, gap);
	// A pair of forward-facing chevrons inside the exact lane boundary.
	float guide = 0.0;
	if (lane && clash) {
		float tick = mod(ground.y + abs(ground.x) * 0.55 - progress * 1.5, 1.5);
		guide = band(tick - 0.75, 0.024, aa) * (1.0 - smoothstep(0.24,0.48,abs(ground.x)));
	}
	float light = max(max(front, rim), guide * 0.72);
	float urgent = smoothstep(0.72, 1.0, progress);
	vec3 base = tint * (0.58 + 0.42 * fill) * (1.0 - 0.85 * ink) * (1.0 - 0.72 * stripe);
	ALBEDO = mix(base, mix(tint, vec3(1.0), 0.22 + 0.48 * urgent), light);
	ALPHA = mix(0.095 + 0.13 * fill + 0.36 * stripe + urgent * 0.045, 0.94, max(light, ink * 0.7));
	// Emissive leading edge and a softer inner halo read in daylight even
	// without post-process glow. The afterglow is never an active warning.
	if (lit_cast) {
		float glow = exp(-5.0 * abs(gap)) + 0.68 * exp(-6.0 * abs(edge));
		vec3 ember = mix(tint, vec3(1.0, 0.88, 0.54), 0.24);
		EMISSION = ember * (glow * 0.70 + light * (0.32 + urgent));
		ALPHA = max(ALPHA, 0.52 * glow);
		if (release_age >= 0.0) {
			float fade = 1.0 - release_age;
			float sweep = along - reach * (1.0 - fade * fade);
			float shock = exp(-4.0 * abs(sweep));
			ALBEDO = ember;
			EMISSION = ember * (shock * 2.1 + 0.9 * fade);
			ALPHA = (0.26 + 0.70 * shock) * fade;
		}
	}
}

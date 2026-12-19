shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Friendly jade and ice stay distinct from the gold and red danger telegraphs.
uniform int shape;
uniform float power;
uniform float motion;
uniform float reach;
uniform float radius;
uniform vec2 spike = vec2(2.6, 1.6);
uniform float last;
uniform vec2 forward_dir = vec2(0.0, 1.0);

float line(float d, float half_width, float aa) {
	return 1.0 - smoothstep(half_width, half_width + aa, abs(d));
}

void fragment() {
	vec2 p = UV;
	float aa = clamp(length(fwidth(p)) * 0.55, 0.008, 0.16);
	float r = length(p);
	float a = atan(p.x, p.y + 0.00001);
	float rim;
	float detail;
	float wash = 0.09;
	vec3 tint = vec3(0.055, 0.86, 0.71);
	if (shape == 1 || shape == 2) {
		float side = radius - abs(p.x);
		float end = reach - p.y;
		if (shape == 2) {
			// Scalloped boundary and one six-point crystal per actual eruption.
			float z = clamp(spike.x + round((p.y - spike.x) / spike.y) * spike.y, spike.x, last);
			vec2 q = p - vec2(0.0, z);
			float d = length(q);
			side = radius - d;
			float star = cos(6.0 * atan(q.x, q.y + 0.00001));
			detail = max(line(d - 0.38, 0.018, aa), line(d * sin(3.0 * atan(q.x, q.y + 0.00001)), 0.026, aa) * (1.0 - smoothstep(0.24, 0.57, d)));
			detail = max(detail, line(d - 0.47 - star * 0.08, 0.015, aa) * 0.6);
			tint = vec3(0.22, 0.65, 1.0);
		} else {
			// Paired fletchings flowing toward the point of release.
			float chevron = mod(p.y + abs(p.x) * 0.85 - motion * 2.0, 2.2);
			detail = line(chevron - 1.1, 0.04, aa) * (1.0 - smoothstep(radius * 0.4, radius * 0.86, abs(p.x)));
			detail = max(detail, line(p.x, 0.018, aa) * 0.65);
			wash += 0.08;
		}
		float edge = min(side, end);
		rim = max(line(edge - 0.045, 0.032, aa), line(edge - 0.15, 0.012, aa) * 0.48);
		wash *= smoothstep(-aa, aa, side);
	} else {
		float edge = (1.0 - UV2.x) * reach;
		float petals = abs(cos(4.0 * a));
		float d = r - 0.47 - 0.38 * petals;
		detail = line(d, 0.016, aa) + 0.5 * line(d + 0.085, 0.01, aa);
		rim = max(line(edge - 0.055, 0.04, aa), line(edge - 0.21, 0.015, aa) * 0.65);
		if (shape != 3) {
			float tick = line(sin(16.0 * a), 0.055, aa) * (1.0 - smoothstep(0.22, 0.5, edge));
			detail = max(detail, tick);
			if (shape == 4) {
				// The forward portion of the palm deals the heavier blow.
				float front = dot(p, forward_dir) - 0.2 * r;
				wash += 0.08 * smoothstep(-aa, aa, front);
				detail = max(detail, 0.52 * line(front, 0.015, aa));
			}
		}
	}
	float bright = max(rim, detail);
	float full = step(0.999, power);
	ALBEDO = mix(tint, vec3(0.96, 1.0, 0.87), clamp(detail * 0.60 + full * rim * 0.75, 0.0, 1.0));
	EMISSION = ALBEDO * bright * (0.36 + 0.65 * power);
	ALPHA = clamp(wash + bright * (0.64 + power * 0.23), 0.0, 0.97);
}

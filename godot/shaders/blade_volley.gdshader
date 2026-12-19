shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float progress;
uniform int count;
uniform float step_angle;
uniform float width;
uniform float reach;
uniform float ends[10];
uniform bool clash = false;
varying vec2 ground;

void vertex() {
	ground = VERTEX.xz;
}

void fragment() {
	// Draw the nearest spoke, including its flanks and the safe space between
	// spokes. Separate overlapping transparent strips would hide the floor.
	float center = 0.5 * float(count - 1);
	float angle = atan(ground.x, ground.y + 0.00001) - step_angle * center;
	float relative = mod(angle + PI, TAU) - PI;
	int index = int(clamp(round(relative / step_angle + center), 0.0, float(count - 1)));
	float a = float(index) * step_angle;
	vec2 axis = vec2(sin(a), cos(a));
	float z = dot(ground, axis);
	float x = abs(dot(ground, vec2(axis.y, -axis.x)));
	float d = length(ground);
	float aa = clamp(fwidth(d) * 0.6, 0.012, 0.12);
	float end = ends[index];
	// A blade starts a metre ahead and can hit up to one radius past its last position.
	float edge = width - length(vec2(x, z - clamp(z, 1.0, max(1.0, end))));
	if (end < reach - 0.001) { edge = min(edge, end - z); }
	if (end < 1.0 || edge < -aa) { discard; }
	float rim = 1.0 - smoothstep(0.02, 0.055 + aa, edge);
	float line = 1.0 - smoothstep(0.025, 0.045 + aa, x);
	float hatch = 1.0 - smoothstep(0.045, 0.065 + aa, abs(mod(x + z, 0.63) - 0.315));
	float arrow = (1.0 - smoothstep(0.055, 0.085 + aa, abs(mod(z + 1.25 * x, 2.7) - 1.35))) * (1.0 - smoothstep(0.24, 0.58, x));
	float front = 1.0 - smoothstep(0.035, 0.085 + aa, abs(progress * reach - d));
	float fill = smoothstep(-0.08, 0.08, progress * reach - d);
	float mark = max(max(arrow, line * 0.62), max(rim, front));
	ALBEDO = mix(vec3(0.54, 0.022, 0.012), (clash ? vec3(1.0, 0.82, 0.25) : vec3(1.0, 0.37, 0.12)), mark);
	EMISSION = vec3(0.7, 0.12, 0.025) * mark * (0.25 + progress);
	ALPHA = clamp(0.12 + 0.12 * fill + 0.16 * hatch + 0.64 * mark, 0.0, 0.95);
}

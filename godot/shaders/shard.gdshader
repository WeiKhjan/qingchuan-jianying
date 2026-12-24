shader_type spatial;
// Spikes that shoot up in a ring and sink again: ice, or slabs of broken ground.
// Two flat tones by which way a face looks, and a bright edge on ice.
render_mode unshaded, blend_mix, cull_back, depth_draw_opaque, shadows_disabled;

uniform vec4 col : source_color = vec4(0.6, 0.86, 1.0, 1.0);
uniform float t = 0.0;
uniform float icy = 1.0;

varying vec3 wn;

void vertex() {
	float d = COLOR.r * 0.16;
	float up = smoothstep(d, d + 0.12, t) * (1.0 - smoothstep(0.62 + d, 0.95, t));
	VERTEX.y *= max(up * (1.0 + 0.12 * sin(clamp((t - d) * 9.0, 0.0, 3.14159))), 0.001);
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float l = dot(wn, normalize(vec3(0.45, 0.5, 0.35)));
	vec3 lit = icy > 0.5 ? mix(col.rgb, vec3(1.25), 0.55) : col.rgb * 1.12;
	vec3 mid = icy > 0.5 ? col.rgb * 1.02 : col.rgb * 0.78;
	vec3 low = icy > 0.5 ? col.rgb * col.rgb * 0.62 : col.rgb * 0.45;
	vec3 c = l > 0.35 ? lit : (l > -0.2 ? mid : low);
	if (icy > 0.5 && (UV.x < 0.07 || UV.x > 0.93)) c = vec3(1.45);
	ALBEDO = c;
}

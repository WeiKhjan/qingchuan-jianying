shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"

void vertex() {
	float id = UV.x;
	float t = TIME * 0.21;
	float a = t - 1.7 - 0.094 * id + 0.034 * sin(1.7*t + id);
	float radius = 24.0 + 2.4 * sin(id * 5.0 + t);
	vec3 across = vec3(cos(a), 0.0, sin(a));
	vec3 along = vec3(-across.z, 0.0, across.x);
	float alt = 11.7 + 1.3 * sin(2.0*t + id * 0.76) + 0.8*sin(3.1*t + id*3.4);
	float beat = sin(26.0 * TIME + id * 3.0) * smoothstep(-0.2, 0.5, sin(3.6 * TIME + id));
	float bank = 0.23 + 0.16 * sin(4.0*t + id);
	float wing = UV.y * (0.05 + beat * 0.24);
	VERTEX = across * (radius + VERTEX.x * (1.0 - wing*wing*2.2)) + along * VERTEX.z
		+ vec3(0.0, alt + wing + VERTEX.x * bank, 0.0);
}
void fragment() {
	ALBEDO = mix(air_ink.rgb, air_sky.rgb, 0.13);
}

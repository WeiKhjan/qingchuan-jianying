shader_type spatial;
#include "res://shaders/air.gdshaderinc"
// Narrow and broad planes reflect different strips of the same sky.
uniform bool bevel = false;
varying vec2 blade;
void vertex() {
	blade = VERTEX.xy;
}
void fragment() {
	vec3 ray = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float horizon = smoothstep(-0.23, 0.26, ray.y);
	vec3 reflected = mix(air_ink.rgb, mix(air_sky.rgb, air_top.rgb, max(ray.y,0.0)), horizon);
	float shine = pow(max(0.0, dot(ray, air_dir)), bevel ? 60.0 : 32.0);
	float phase = 2100.0 * blade.x + 1.6 * sin(blade.y * 70.0);
	float grain = sin(phase) * (1.0 - smoothstep(0.45, 2.6, fwidth(phase)));
	vec3 metal = bevel ? vec3(0.84, 0.91, 0.96) : vec3(0.42, 0.54, 0.63);
	ALBEDO = metal * (1.0 + 0.075 * grain);
	METALLIC = 0.78;
	ROUGHNESS = (bevel ? 0.18 : 0.34) + 0.045 * grain;
	EMISSION = (reflected * (bevel ? 0.48 : 0.22) + air_sun.rgb * shine * 0.52) * metal
		+ (bevel ? vec3(0.14,0.17,0.19) : vec3(0.014,0.023,0.035));
}

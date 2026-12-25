shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
void vertex() {
	vec3 side = vec3(INV_VIEW_MATRIX[0].x,0.0,INV_VIEW_MATRIX[0].z);
	VERTEX = side * VERTEX.x + vec3(0.0,VERTEX.y,0.0);
}
void fragment() {
	float h = 1.0 - UV.y;
	float t = TIME * 1.32;
	float sway = h * (0.11 * sin(10.0*h - t) + 0.065 * sin(17.0*h-t*1.43) + 0.09);
	float width = 0.011 + h * h * 0.11;
	float smoke = 0.0;
	for (int j=-1; j<=1; j++){
		float k = float(j);
		float x = (UV.x - 0.5 - k * 0.156 - sway - 0.045*h*sin(t*1.4 - h*14.0 + k))/width;
		smoke += exp(-x*x);
	}
	ALBEDO = mix(air_sky.rgb,vec3(0.9,0.84,0.77),0.65);
	ALPHA = min(smoke,1.0) * (0.29 + 0.07*sin(22.0*h-t*1.8))
		* smoothstep(0.0,0.04,h) * (1.0 - smoothstep(0.08,0.96,h));
}

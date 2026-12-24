shader_type spatial;
render_mode world_vertex_coords, cull_disabled;
#include "res://shaders/air.gdshaderinc"

// Man-high grass one can hide in. COLOR.r: 0 at the root, 1 at the tip; COLOR.g: a shade.
uniform vec3 low : source_color = vec3(0.09, 0.2, 0.08);
uniform vec3 high : source_color = vec3(0.5, 0.64, 0.27);

void vertex() {
	float h = COLOR.r;
	float g = gust(MODEL_MATRIX[3].xz);
	float t = TIME * 1.6 + VERTEX.x * 1.3 + VERTEX.z;
	VERTEX.xz += (vec2(0.24, 0.14) * g + 0.05 * vec2(sin(t), cos(t * 0.8))) * h * h;
	NORMAL = normalize(NORMAL * 0.4 + vec3(0.0, 1.0, 0.0));
}

void fragment() {
	ALBEDO = mix(low, high, COLOR.r * 0.85 + COLOR.g * 0.25) * (0.8 + 0.4 * COLOR.g);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	BACKLIGHT = high * 0.35 * COLOR.r;
}

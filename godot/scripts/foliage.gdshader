shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 backlight : source_color = vec3(1.0, 0.75, 0.82);
uniform vec3 tint : source_color = vec3(1.0);
uniform float sway = 0.06;

// COLOR.r = baked ambient occlusion, COLOR.g = how much this vertex sways.
varying float ao;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.1 + w.x * 0.35 + w.z * 0.27;
	float k = COLOR.g;
	VERTEX.x += sin(t) * sway * k * 0.9;
	VERTEX.z += cos(t * 0.8 + 1.3) * sway * k * 0.6;
	VERTEX.y += sin(t * 1.7) * sway * k * 0.15;
	ao = COLOR.r;
}

void fragment() {
	vec4 c = texture(albedo_tex, UV);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ALBEDO = c.rgb * tint * mix(0.55, 1.0, ao);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ROUGHNESS = 0.78;
	SPECULAR = 0.3;
	BACKLIGHT = backlight * 0.6 * ao;
	AO = ao;
	AO_LIGHT_AFFECT = 0.4;
}

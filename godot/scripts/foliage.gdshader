shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 backlight : source_color = vec3(1.0, 0.75, 0.82);
uniform float sway = 0.06;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.1 + w.x * 0.35 + w.z * 0.27;
	VERTEX.x += sin(t) * sway * (VERTEX.y + 1.0) * 0.15;
	VERTEX.z += cos(t * 0.8) * sway * 0.6;
}

void fragment() {
	vec4 c = texture(albedo_tex, UV);
	if (c.a < 0.35) { discard; }
	ALBEDO = c.rgb;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
	BACKLIGHT = backlight * 0.55;
	AO = 0.85;
}

shader_type spatial;
// Robes, trousers, sashes and hats. The dye comes from vertex colours.
// - a fine weave that fades out before it can shimmer at a distance
// - road dust that settles toward the hem and the boots
// - a wide diffuse terminator and the grazing sheen of cloth fibres
// - optional embroidery (the traveller's mantle) on the second UV set
render_mode cull_disabled;
#include "res://shaders/air.gdshaderinc"

uniform sampler2D fabric_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float nrm_scale = 0.3;
uniform float uv_scale = 6.0;
uniform sampler2D detail_tex : source_color, hint_default_transparent, filter_linear_mipmap;
uniform bool use_detail = false;
uniform vec3 dust : source_color = vec3(0.55, 0.48, 0.38);

varying float hgt;

void vertex() {
	hgt = VERTEX.y;
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		c = mix(pow((c + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), c * (1.0 / 12.92), lessThan(c, vec3(0.04045)));
	}
	vec2 uv = UV * uv_scale;
	float wv = sin(uv.x * 150.0) * sin(uv.y * 150.0);
	float keep = 1.0 - smoothstep(0.15, 0.5, max(fwidth(uv.x), fwidth(uv.y)) * 24.0);
	c *= 0.97 + 0.05 * wv * keep;
	// Dust: strongest at the feet, gone by the knee.
	float d = (1.0 - smoothstep(0.05, 0.55, hgt)) * 0.3;
	c = mix(c, dust * (0.6 + 0.4 * dot(c, vec3(0.33))), d);
	if (use_detail) {
		vec4 e = texture(detail_tex, UV2);
		c = mix(c, e.rgb, e.a);
	}
	ALBEDO = c;
	NORMAL_MAP = texture(fabric_nrm, uv).rgb;
	NORMAL_MAP_DEPTH = nrm_scale;
	// A breath of sky along the outline, so a figure stands off the ground behind it by night too.
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 3.0);
	EMISSION = mix(air_sky.rgb, air_sun.rgb, 0.4) * edge * 0.11 * (0.35 + 0.65 * dot(c, vec3(0.33)));
	ROUGHNESS = 0.86;
	SPECULAR = 0.25;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// A broad falloff preserves the volume of the sleeves and the skirt.
	float wrap = clamp((ndl + 0.12) / 1.12, 0.0, 1.0);
	float diffuse = mix(max(ndl, 0.0), wrap, 0.45);
	DIFFUSE_LIGHT += diffuse * ATTENUATION * LIGHT_COLOR / PI;
	// Velvet-like reflection is brightest at a grazing angle in backlight.
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float sheen = mix(0.045, 0.25, max(-dot(LIGHT, VIEW), 0.0));
	SPECULAR_LIGHT += rim * sheen * smoothstep(-0.05, 0.45, ndl) * ATTENUATION * LIGHT_COLOR / PI;
}

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform int weather = 0;
varying float fade;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	float k = float(INSTANCE_ID) * 3.819;
	float t = TIME + k;
	float speed = weather == 1 ? 12.0 : (weather == 2 ? 1.46 : 0.71);
	vec3 drift = vec3(TIME * 0.64 + sin(t)*0.65, -TIME * speed, cos(t*0.71));
	vec3 rel = mod(center + drift - CAMERA_POSITION_WORLD + vec3(10.,2.5,10.), vec3(20.,10.,20.)) - vec3(10.,2.5,10.);
	float dist = length(rel);
	fade = smoothstep(1.8,4.0,dist) * (1.0 - smoothstep(7.,10.,dist)) * smoothstep(-2.45,-1.65,rel.y);
	vec2 q = VERTEX.xy;
	float a = weather == 1 ? 0.085 : t*1.8;
	q = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a))) * q;
	MODELVIEW_MATRIX = mat4(1.0);
	VERTEX = (VIEW_MATRIX * vec4(CAMERA_POSITION_WORLD+rel,1.)).xyz + vec3(q,0.);
}

void fragment() {
	float shape = length(UV-0.5);
	ALBEDO = weather == 0 ? vec3(0.38,0.57,0.12) : vec3(0.75,0.87,1.);
	ALPHA = fade * (1.0-smoothstep(0.24,0.5,shape)) * (weather == 1 ? 0.28 : 0.77);
}

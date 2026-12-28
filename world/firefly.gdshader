shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled;
varying float glow;
void vertex() {
	vec4 o = INSTANCE_CUSTOM;
	float t = TIME;
	vec3 drift = vec3(sin(t * 0.4 + o.r * 40.0), 0.4 * sin(t * 0.7 + o.g * 30.0), cos(t * 0.33 + o.b * 50.0)) * (0.8 + o.g);
	glow = pow(max(0.0, sin(t * (0.9 + o.r) + o.b * 60.0)), 10.0);
	vec3 c = (MODEL_MATRIX * vec4(0, 0, 0, 1)).xyz + drift;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(c, 1.0));
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float a = (exp(-d * d * 60.0) * 2.0 + exp(-d * d * 7.0) * 0.12) * glow * smoothstep(1.0, 0.7, d);
	ALBEDO = vec3(0.75, 1.0, 0.25) * a * 1.4;
}

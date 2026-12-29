shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// flies over a dead body: each keeps its own crooked round, and sits down now and then
uniform float reach = 0.4;
void vertex() {
	vec3 seed = fract(vec3(float(INSTANCE_ID) * 0.618, float(INSTANCE_ID) * 0.381, float(INSTANCE_ID) * 0.271));
	float t = TIME * (1.6 + 1.4 * seed.x) + seed.y * 40.0;
	float sits = smoothstep(0.35, 0.55, sin(t * 0.31 + seed.z * 6.0));
	vec3 at = vec3(sin(t) + 0.4 * sin(t * 2.7 + seed.x * 9.0), 0.55 + 0.45 * sin(t * 1.3 + seed.z * 9.0) + 0.2 * sin(t * 5.1), cos(t * 0.8 + seed.y * 6.0) + 0.4 * cos(t * 3.1)) * reach * (0.5 + 0.5 * seed.z);
	at = mix(at, vec3((seed.x - 0.5) * 0.5, 0.28, (seed.y - 0.5) * 1.6) * reach, sits);
	vec4 mid = VIEW_MATRIX * vec4(NODE_POSITION_WORLD + at, 1.0);
	mid.xy += VERTEX.xy;
	POSITION = PROJECTION_MATRIX * mid;
}
void fragment() {
	vec2 u = (UV - 0.5) * 2.0;
	if (dot(u * vec2(1.0, 1.5), u * vec2(1.0, 1.5)) > 0.8) discard;
	ALBEDO = vec3(0.02, 0.025, 0.02);
	ROUGHNESS = 0.4;
}

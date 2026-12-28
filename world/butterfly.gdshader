shader_type spatial;
render_mode cull_disabled;
varying vec4 own; varying vec2 w;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void vertex() {
	own = INSTANCE_CUSTOM; w = UV2;
	float beat = own.b > 0.5 ? 1.1 + 0.3 * sin(TIME * 1.5 + own.g * 9.0) : 0.45 + 0.85 * sin(TIME * (46.0 + own.g * 14.0) + own.g * 40.0);
	float s = sign(VERTEX.x), d = abs(VERTEX.x);
	VERTEX.x = s * d * cos(beat); VERTEX.y += d * sin(beat);
}
void fragment() {
	vec3 col = 0.5 + 0.5 * cos(6.283 * (own.r + vec3(0.0, 0.67, 0.33)));
	col = mix(vec3(dot(col, vec3(0.33))), col, 0.85);
	float edge = smoothstep(0.55, 0.85, UV.x + 0.12 * sin(w.y * 14.0 + own.a * 9.0));
	float bars = smoothstep(0.35, 0.5, sin(UV.x * (8.0 + own.a * 14.0) + w.y * 5.0 * (own.a - 0.5)) * 0.5 + 0.5) * step(0.45, own.a);
	float spots = step(0.86, hash(floor(w * (6.0 + own.a * 4.0)) + own.a)) * edge;
	col = mix(col, vec3(0.025, 0.02, 0.02), max(edge, bars * 0.85));
	col = mix(col, vec3(0.9, 0.85, 0.7), spots);
	ALBEDO = FRONT_FACING ? col : mix(col, vec3(0.28, 0.2, 0.12), 0.65);
	ROUGHNESS = 0.55; SPECULAR = 0.5;
	BACKLIGHT = col * 0.4;
}

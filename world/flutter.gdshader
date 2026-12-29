shader_type spatial;
render_mode cull_disabled;
// the wings of every kind of butterfly: their colours come with the model
varying vec3 paint;
void vertex() {
	paint = OUTPUT_IS_SRGB ? COLOR.rgb : mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	float d = max(abs(VERTEX.x) - 0.05, 0.0), s = sign(VERTEX.x);
	float own = INSTANCE_CUSTOM.g;
	float beat = INSTANCE_CUSTOM.b > 0.5 ? 1.0 + 0.35 * sin(TIME * 1.5 + own * 9.0) : 0.35 + 0.85 * sin(TIME * (46.0 + own * 14.0) + own * 40.0);
	if (d > 0.0 && abs(VERTEX.y) < 0.6) { VERTEX.x = s * (0.05 + d * cos(beat)); VERTEX.y = 0.12 + d * sin(beat); }
}
void fragment() {
	ALBEDO = FRONT_FACING ? paint : mix(paint, vec3(0.28, 0.2, 0.12), 0.45);
	ROUGHNESS = 0.55;
	BACKLIGHT = paint * 0.4;
}

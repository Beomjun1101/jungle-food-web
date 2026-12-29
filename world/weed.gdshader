shader_type spatial;
render_mode cull_disabled;
// river weed: bends with the current, more at the tip than at the root
varying vec3 tint;
global uniform vec4 current;
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float h = VERTEX.y;
	float t = TIME * 0.7 + root.x * 1.3 + root.z * 0.9;
	vec3 push = vec3(sin(t + h * 3.0) * 0.10, -0.10 * h * h, cos(t * 0.8 + h * 2.4) * 0.08) * h;
	push.xz += clamp(current.xy * 1.1, vec2(-0.9), vec2(0.9)) * h * h;      // the river combs it one way
	VERTEX += (inverse(MODEL_MATRIX) * vec4(push * 0.8, 0.0)).xyz;
	tint = COLOR.rgb;
}
void fragment() {
	ALBEDO = tint * (0.75 + 0.35 * abs(UV.x - 0.5) * 2.0);
	ROUGHNESS = 0.5;
	BACKLIGHT = tint * 0.6;
}

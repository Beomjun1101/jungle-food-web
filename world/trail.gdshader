shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, blend_mix, cull_disabled;
// the smell of a passing animal: a low breath over the ground that leans the way it went
varying vec4 own;
varying float seed;
varying float far;
global uniform vec4 canopy_light;
void vertex() {
	own = COLOR;
	seed = float(INSTANCE_ID) * 0.6;
	vec3 foot = MODEL_MATRIX[3].xyz;
	float big = length(MODEL_MATRIX[0].xyz);
	far = length(foot - CAMERA_POSITION_WORLD);
	vec3 went = -normalize(MODEL_MATRIX[2].xyz);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), foot - CAMERA_POSITION_WORLD));
	float h = VERTEX.y;                             // 0 at the ground, 1 at the top
	vec3 at = foot + side * VERTEX.x * big + vec3(0.0, h * big * 1.1, 0.0) + went * h * h * big * 1.3;
	at += side * sin(TIME * 1.1 + seed + h * 4.0) * h * 0.05;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0));
}
void fragment() {
	float h = 1.0 - UV.y;
	float x = abs(UV.x - 0.5) * 2.0 + 0.25 * sin(h * 7.0 - TIME * 1.3 + seed) * h;
	float body = smoothstep(1.0, 0.1, abs(x) / (0.5 + 0.5 * h)) * smoothstep(0.0, 0.10, h) * (1.0 - h);
	// night eyes make everything brighter, so the smell must be dimmer then
	ALBEDO = own.rgb * mix(0.26, 1.5, smoothstep(0.05, 0.5, canopy_light.g));
	ALPHA = clamp(body * pow(own.a, 0.7) * 1.05 * smoothstep(0.7, 2.6, far), 0.0, 0.7);
}

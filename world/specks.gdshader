shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// bits of leaf and mud that hang in river water, always around the eye
uniform float room = 4.0;
global uniform vec4 canopy_light;
global uniform vec4 current;       // zw: how far the river has carried them
varying float fade;
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz + vec3(current.z, sin(TIME * 0.3 + float(INSTANCE_ID)) * 0.05, current.w);
	vec3 at = mod(base - CAMERA_POSITION_WORLD, room) - room * 0.5;
	vec3 eye = (VIEW_MATRIX * vec4(CAMERA_POSITION_WORLD + at, 1.0)).xyz;
	fade = smoothstep(0.08, 0.4, length(at)) * (1.0 - smoothstep(1.2, 2.0, length(at)));
	POSITION = PROJECTION_MATRIX * vec4(eye + VERTEX * (0.4 + 1.2 * fract(float(INSTANCE_ID) * 0.618)), 1.0);
}
void fragment() {
	ALBEDO = vec3(0.55, 0.42, 0.22) * (0.25 + canopy_light.g);
	ALPHA = fade * 0.55 * smoothstep(0.5, 0.15, length(UV - 0.5));
}

shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// falling drops around the eye; the box of drops moves with you, the drops do not
global uniform float rainfall;
uniform float groups = 90.0;
global uniform vec4 wind;
global uniform vec4 canopy_light;
varying float fade;
void vertex() {
	float id = (INSTANCE_CUSTOM.a * 97.0 + COLOR.a) * 16.0;       // 16 drops in each piece
	float some = fract(id * 0.61803);
	vec3 base = (INSTANCE_CUSTOM.rgb + COLOR.rgb) * 9.0;
	float drip = step(rainfall, 0.12);            // after rain only fat single drops fall from the leaves
	float speed = mix(8.5 + 2.0 * fract(id * 0.37), 5.0, drip);
	vec3 lean = vec3(wind.x, 0.0, wind.y) * 0.9 * (1.0 - drip);
	base += vec3(0.0, -speed, 0.0) * TIME + lean * TIME;
	vec3 room = vec3(9.0, 7.0, 9.0);
	vec3 at = mod(base - CAMERA_POSITION_WORLD, room) - room * 0.5;
	float far = length(at.xz);
	fade = smoothstep(0.35, 1.2, far) * (1.0 - smoothstep(3.2, 4.5, far)) * step(some, groups * rainfall - float(INSTANCE_ID));
	vec3 along = normalize(vec3(0.0, -speed, 0.0) + lean);
	vec3 side = normalize(cross(along, at + vec3(0.0001)));
	vec3 p = CAMERA_POSITION_WORLD + at + along * VERTEX.y * mix(0.50, 0.05, drip) + side * VERTEX.x * mix(0.0055, 0.011, drip) * (0.6 + 0.25 * length(at));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	if (fade <= 0.0) POSITION = vec4(2.0, 2.0, 2.0, 1.0);
}
void fragment() {
	ALBEDO = vec3(0.70, 0.78, 0.80) * (0.03 + 3.0 * canopy_light.g);
	ALPHA = fade * 0.75 * (1.0 - smoothstep(0.0, 0.5, abs(UV.x - 0.5))) * smoothstep(0.0, 0.3, UV.y);
}

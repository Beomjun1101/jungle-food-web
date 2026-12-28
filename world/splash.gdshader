shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// a drop hits the ground: a small crown that opens and is gone
global uniform vec4 canopy_light;
varying float age;
void vertex() {
	age = fract(TIME * 2.6 + INSTANCE_CUSTOM.r);
	VERTEX *= 0.35 + age;
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float ring = smoothstep(0.25, 0.0, abs(d - 0.75)) * (0.6 + 0.4 * sin(atan(UV.y - 0.5, UV.x - 0.5) * 9.0));
	ALBEDO = vec3(0.75, 0.82, 0.82) * (0.02 + 2.4 * canopy_light.g);
	ALPHA = ring * (1.0 - age) * 0.5 * step(d, 1.0);
}

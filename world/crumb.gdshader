shader_type spatial;
render_mode cull_disabled;
// crumbs of soil, small stones, sticks and moss: rough stuff seen from very near
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
global uniform float wetness;
global uniform vec4 canopy_light;
varying vec3 lp;
varying vec3 tint;
void vertex() { lp = VERTEX * 0.45 + vec3(float(INSTANCE_ID) * 0.173); tint = COLOR.rgb; }
void fragment() {
	float a = texture(grain, lp.xy + lp.z * 0.7).r;
	float b = texture(grain, lp.zy * 4.1 + lp.x).r;
	vec3 col = tint * (0.35 + 0.8 * a + 0.55 * b);
	ALBEDO = col * mix(1.0, 0.75, wetness);
	ROUGHNESS = mix(0.95, 0.55, wetness * a);
	SPECULAR = 0.3;
	EMISSION = col * canopy_light.rgb * 0.30;
	BACKLIGHT = col * 0.5;
}

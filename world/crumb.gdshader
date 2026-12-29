shader_type spatial;
render_mode cull_disabled;
// crumbs of soil, small stones, sticks and moss: rough stuff seen from very near
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
global uniform float wetness;
global uniform vec4 canopy_light;
global uniform float clear_near;
varying vec3 lp;
varying vec3 tint;
void vertex() { lp = VERTEX * 0.45 + vec3(float(INSTANCE_ID) * 0.173); tint = COLOR.rgb; }
void fragment() {
	if (smoothstep(clear_near * 0.8, clear_near * 1.6, length(VERTEX)) < fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))))) discard;      // never a wall before your eye
	float a = texture(grain, lp.xy + lp.z * 0.7).r;
	float b = texture(grain, lp.zy * 4.1 + lp.x).r;
	vec3 col = tint * (0.35 + 0.8 * a + 0.55 * b);
	ALBEDO = col * mix(1.0, 0.75, wetness);
	ROUGHNESS = mix(0.95, 0.55, wetness * a);
	SPECULAR = 0.3;
	if (!FRONT_FACING) NORMAL = -NORMAL;      // both sides of a thin shoot see the same sky
	EMISSION = col * canopy_light.rgb * 0.42;
	BACKLIGHT = col * 0.5;
}

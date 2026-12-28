// Fallen logs, branches and roots: near ones as single models, far ones melted together.
render_mode world_vertex_coords;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float height_m = 1.0;
global uniform vec4 near_life;
global uniform vec4 canopy_light;
global uniform float wetness;
varying vec3 wp;
void vertex() {
#ifdef FAR
	vec3 at = (MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz;
	if (distance(at, near_life.xyz) < near_life.w) VERTEX = at;
#endif
	wp = VERTEX;
}
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float n = texture(grain, wp.xz * 0.6 + wp.y * 0.3).r;
	float moss = smoothstep(0.50, 0.66, n) * smoothstep(0.1, 0.7, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	c = mix(c * (0.75 + 0.5 * n), vec3(0.075, 0.125, 0.030) * (0.7 + 0.8 * texture(grain, wp.xz * 5.0).r), moss * 0.8);
	ALBEDO = c * mix(1.0, 0.72, wetness);
#ifndef FAR
	NORMAL_MAP = texture(nor, UV).rgb;
#endif
	ROUGHNESS = mix(0.92, 0.55, wetness);
	EMISSION = c * canopy_light.rgb * 0.05;
}

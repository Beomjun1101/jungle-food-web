shader_type spatial;
render_mode cull_disabled;
// Exposed red clay. Use a small patch of the forest floor for its fine texture,
// leaving the dark shaft and the loose grains around the entrance distinct.
uniform sampler2D earth : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
global uniform float wetness;
global uniform vec4 canopy_light;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 uv = local.xz + vec2(0.64, 0.8) * local.y;
	float coarse = texture(grain, uv * 0.85).r;
	float dust = texture(grain, uv * 6.4).r;
	float patch = dot(texture(earth, uv * 0.64).rgb, vec3(0.33));
	float grit = dot(texture(earth, uv * 2.4 + vec2(0.31, 0.45)).rgb, vec3(0.33));
	float light = clamp((patch + 0.13) * (grit + 0.22) * 3.55, 0.13, 1.18);
	vec3 tint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	// Blend the apron of loose soil into the older leaf litter.
	float edge = smoothstep(0.62, 1.04, length(local.xz) + 0.29 * (coarse - 0.5));
	tint = mix(tint, vec3(0.17, 0.155, 0.083), edge);
	ALBEDO = tint * light * (coarse * 0.65 + dust * 0.74 + 0.1) * (1.0 - 0.23 * wetness);
	ROUGHNESS = mix(0.99, 0.86, wetness);
	SPECULAR = 0.08;
	EMISSION = ALBEDO * canopy_light.rgb * 0.6;
}

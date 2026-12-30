shader_type spatial;
render_mode cull_disabled;
uniform sampler2D earth : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

void fragment() {
	float silt = dot(texture(earth, UV * 0.52).rgb, vec3(0.33));
	float sand = dot(texture(earth, UV * 4.71 + vec2(0.15,0.37)).rgb, vec3(0.33));
	float grain = clamp((silt + 0.11) * (sand + 0.21) * (OUTPUT_IS_SRGB ? 3.8 : 8.2), 0.29, 1.08);
	vec3 clay = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	ALBEDO = clay * grain;
	ROUGHNESS = 0.98;
	SPECULAR = 0.05;
}

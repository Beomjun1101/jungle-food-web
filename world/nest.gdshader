// Warm wood, weathered bark and pieces of moss. Local coordinates keep
// the grain fixed to the tree through changes of the water level and origin.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap;
uniform bool hollow;
global uniform vec4 canopy_light;
global uniform float wetness;
varying vec3 local;
varying vec3 weight;
void vertex() {
	local = VERTEX;
	weight = abs(NORMAL) * abs(NORMAL);
}
void fragment() {
	vec3 uv = local * (hollow ? vec3(0.17) : vec3(0.35, 0.64, 0.35));
	vec3 wood = texture(bark, uv.zy).rgb * weight.x + texture(bark, uv.xz).rgb * weight.y + texture(bark, uv.xy).rgb * weight.z;
	vec3 tint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	float shade = hollow ? smoothstep(0.15, 0.45, local.z) : smoothstep(0.35, 0.95, length(local.xz));
	vec3 fibre = mix(wood * tint, wood, 0.14);
	ALBEDO = fibre * (OUTPUT_IS_SRGB ? 1.85 : 3.5) * mix(0.75, 1.0, shade) * mix(1.0, 0.76, wetness);
	EMISSION = ALBEDO * canopy_light.rgb * 0.05;
	ROUGHNESS = 0.94;
}

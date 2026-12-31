shader_type spatial;
render_mode cull_disabled;
// Exposed red clay. Use a small patch of the forest floor for its fine texture,
// leaving the dark shaft and the loose grains around the entrance distinct.
#include "res://world/soil_detail.gdshaderinc"
uniform sampler2D earth : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
global uniform float wetness;
global uniform vec4 canopy_light;
varying vec3 local;
varying highp vec2 metres;

void vertex() {
	local = VERTEX;
	metres = (local.xz + UV) * length(MODEL_MATRIX[0].xz);
}

void fragment() {
	vec2 uv = local.xz + UV;
	vec2 dx = dFdx(metres), dy = dFdy(metres);
	float dist = length(VERTEX);
	float detail = 1.0;
	if (dist < 0.22) {
		vec3 grains = soil_relief(metres, dx, dy, dist);
		NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(grains.x, 0.0, grains.y));
		detail = clamp(1.0 + 1.57 * grains.z, 0.43, 1.73);
	}
	float coarse = texture(grain, uv * 0.85).r;
	float dust = texture(grain, uv * 6.4).r;
	float patch = dot(texture(earth, uv * 0.64).rgb, vec3(0.33));
	float grit = dot(texture(earth, uv * 2.4 + vec2(0.31, 0.45)).rgb, vec3(0.33));
	float light = clamp((patch + 0.13) * (grit + 0.22) * 3.55, 0.13, 1.18);
	vec3 tint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	// Blend the apron of loose soil into the older leaf litter.
	float edge = smoothstep(0.62, 1.04, length(local.xz) + 0.29 * (coarse - 0.5));
	tint = mix(tint, vec3(0.17, 0.155, 0.083), edge);
	ALBEDO = tint * detail * mix(light, 0.53, 0.17) * (coarse * 0.65 + dust * 0.74 + 0.1) * (1.0 - 0.23 * wetness);
	ROUGHNESS = mix(0.99, 0.86, wetness);
	SPECULAR = 0.08;
	EMISSION = ALBEDO * canopy_light.rgb * 0.6;
}

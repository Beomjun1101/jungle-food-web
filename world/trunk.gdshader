shader_type spatial;
render_mode world_vertex_coords;
uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D moss : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
global uniform vec4 canopy_light;
global uniform float wetness;
varying vec4 own;
varying vec3 tint;
varying vec3 wp;
void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz;
	own = vec4(floor(UV2.x / 256.0), mod(UV2.x, 256.0), floor(UV2.y / 256.0), mod(UV2.y, 256.0)) / 255.0;
	tint = COLOR.rgb * 2.0;
	vec3 rel = VERTEX - at;
	float h = max(rel.y, 0.0);
	float s = own.z * 91.0;
	// swellings and bends that belong to this tree only. World.bark_point follows the same rule.
	float a = atan(rel.z, rel.x);
	rel.xz *= 1.0 + (0.10 * sin(a * 3.0 + s + h * 0.35) * sin(h * 0.9 + s) + 0.05 * sin(a * 7.0 - s + h * 2.1)) * (1.0 - smoothstep(0.30, 0.45, h / CUSTOM0.w));
	rel.x += (sin(h * 0.21 + s) - sin(s)) * 0.35 * own.y;
	rel.z += (cos(h * 0.17 + s * 1.3) - cos(s * 1.3)) * 0.35 * own.y;
	VERTEX = at + rel;
	wp = vec3(VERTEX.x, rel.y, VERTEX.z);
	TANGENT = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL) + vec3(0.0001, 0.0, 0.0));
	BINORMAL = normalize(cross(NORMAL, TANGENT));
}
void fragment() {
	vec2 u = UV + vec2(own.z * 17.0, own.z * 5.0);
	float n = texture(grain, u * 0.21).r;
	float n2 = texture(grain, u * 0.057 + 0.4).r;
	vec3 b1 = texture(bark, u).rgb;
	vec3 b2 = texture(bark, u.yx * 0.63 + 0.37).rgb;
	vec3 b = mix(b1, b2, smoothstep(0.4, 0.6, n2) * 0.35) * tint * (0.65 + 0.7 * n2) * mix(vec3(1.0, 0.94, 0.86), vec3(0.9, 1.0, 0.95), own.w);
	vec3 m = texture(moss, u * 1.7).rgb * vec3(0.25, 0.285, 0.14);
	float k = smoothstep(0.50, 0.66, n * 0.75 + 0.25 * texture(grain, u * 2.9).r + own.x * 0.28 - max(wp.y, 0.0) * 0.022);
	float lichen = smoothstep(0.56, 0.74, texture(grain, u * 0.8 + 0.2).r) * smoothstep(0.35, 0.6, texture(grain, u * 3.7).r) * (1.0 - k);
	ALBEDO = mix(mix(b, vec3(0.33, 0.35, 0.27), lichen * 0.4), m, k * 0.80);
	ROUGHNESS = mix(0.82, 1.0, k);
	NORMAL_MAP = texture(bark_n, u).rgb;
	NORMAL_MAP_DEPTH = 1.4;
	EMISSION = ALBEDO * canopy_light.rgb * 0.05;
	AO = mix(0.70, 1.0, clamp(wp.y * 0.6 + 0.2, 0.0, 1.0));
	AO_LIGHT_AFFECT = 0.2;
}

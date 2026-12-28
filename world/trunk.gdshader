shader_type spatial;
uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D moss : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 bark_tint : source_color = vec3(0.62);
varying vec4 own;
varying vec3 wp;
void vertex() {
	own = INSTANCE_CUSTOM;
	float h = max(VERTEX.y, 0.0);
	float s = own.z * 91.0;
	// swellings and bends that belong to this tree only
	float a = atan(VERTEX.z, VERTEX.x);
	VERTEX.xz *= 1.0 + 0.10 * sin(a * 3.0 + s + h * 0.35) * sin(h * 0.9 + s) + 0.05 * sin(a * 7.0 - s + h * 2.1);
	VERTEX.x += (sin(h * 0.21 + s) - sin(s)) * 0.35 * own.y;
	VERTEX.z += (cos(h * 0.17 + s * 1.3) - cos(s * 1.3)) * 0.35 * own.y;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 u = UV + vec2(own.z * 17.0, own.z * 5.0);
	float n = texture(grain, u * 0.21).r;
	float n2 = texture(grain, u * 0.057 + 0.4).r;
	vec3 b1 = texture(bark, u).rgb;
	vec3 b2 = texture(bark, u.yx * 0.63 + 0.37).rgb;
	vec3 b = mix(b1, b2, smoothstep(0.4, 0.6, n2) * 0.35) * bark_tint * (0.65 + 0.7 * n2) * mix(vec3(1.0, 0.94, 0.86), vec3(0.9, 1.0, 0.95), own.w);
	vec3 m = texture(moss, u * 1.7).rgb * vec3(0.32, 0.43, 0.17);
	float k = smoothstep(0.40, 0.68, n * 0.75 + 0.25 * texture(grain, u * 2.9).r + own.x * 0.28 - max(wp.y, 0.0) * 0.022);
	float lichen = smoothstep(0.56, 0.74, texture(grain, u * 0.8 + 0.2).r) * smoothstep(0.35, 0.6, texture(grain, u * 3.7).r) * (1.0 - k);
	ALBEDO = mix(mix(b, vec3(0.33, 0.35, 0.27), lichen * 0.4), m, k * 0.88);
	ROUGHNESS = mix(0.82, 1.0, k);
	NORMAL_MAP = texture(bark_n, u).rgb;
	NORMAL_MAP_DEPTH = 1.4;
	AO = mix(0.55, 1.0, clamp(wp.y * 0.6 + 0.2, 0.0, 1.0));
	AO_LIGHT_AFFECT = 0.2;
}

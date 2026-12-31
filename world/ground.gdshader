shader_type spatial;
// Three ground types mixed by noise. Each texture is laid down in overlapping, turned patches,
// so the pattern never shows a repeat.
#include "res://world/soil_detail.gdshaderinc"
uniform sampler2D a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D an : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D b : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bn : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
global uniform float wetness;
global uniform vec4 canopy_light;
varying vec3 wp;
varying highp vec2 nearby;
varying flat vec2 anchor;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Keep submillimetre detail precise even in distant chunks. Subtract
	// the two translations before adding the local vertex, never after.
	anchor = floor(CAMERA_POSITION_WORLD.xz * 4.0) * 0.25;
	nearby = VERTEX.xz + (MODEL_MATRIX[3].xz - anchor);
}
vec3 turned(sampler2D s, vec2 u, float k, vec2 dx, vec2 dy) {
	float t = k * 2.399;
	mat2 rot = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t)));
	// Rotate the anisotropic footprint with the sample, especially at ground level.
	return textureGrad(s, rot * u + vec2(k * 0.37, k * 0.71), rot * dx, rot * dy).rgb;
}
// Rotate before recombining coarse and fine coordinates. The rounded basis
// keeps the fractional offset exact at every quarter metre, even kilometres
// from the start where adjacent pixels can have identical world coordinates.
vec3 close_patch(sampler2D s, float scale, float k, vec2 dx, vec2 dy) {
	float t = k * 2.399;
	vec2 axis = round(vec2(cos(t), sin(t)) * (32.0 * scale)) / 64.0;
	mat2 rot = mat2(axis, vec2(-axis.y, axis.x));
	vec2 uv = rot * nearby + fract(rot * anchor) + fract(vec2(k * 0.37, k * 0.71));
	return textureGrad(s, uv, rot * dx, rot * dy).rgb;
}
vec3 patchy(sampler2D s, vec2 u, float n, vec2 dx, vec2 dy) {
	float l = n * 8.0; float i = floor(l); float f = smoothstep(0.25, 0.75, fract(l));
	return mix(turned(s, u, i, dx, dy), turned(s, u, i + 1.0, dx, dy), f);
}
void fragment() {
	vec2 u = wp.xz * 0.5;
	vec2 px = dFdx(nearby), py = dFdy(nearby);
	vec2 dx = px * 0.5, dy = py * 0.5;
	float cell = texture(grain, wp.xz * 0.03125).r;
	float n = texture(grain, wp.xz * 0.0625 + 0.3).r;
	float n2 = texture(grain, wp.xz * 0.0078125).r;
	float wet = 1.0 - smoothstep(0.02, 0.38, wp.y);
	// for eyes near the ground: crumbs of soil and leaf, finer the closer you are
	float dist = length(VERTEX);
	float close = 1.0 - smoothstep(0.12, 2.6, dist);
	vec3 ca = patchy(a, u, cell, dx, dy);
	vec3 cb = patchy(b, u * 0.75, cell, dx * 0.75, dy * 0.75);
	vec3 cc = patchy(c, u * 1.25, cell, dx * 1.25, dy * 1.25);
	float k = smoothstep(0.52, 0.68, n);
	float m = smoothstep(0.55, 0.70, n2 + (n - 0.5) * 0.4);
	vec3 col = mix(mix(ca, cb, k), cc, m);
	col = mix(col, cb * vec3(0.72, 0.66, 0.55), wet);
	vec3 green = vec3(0.10, 0.15, 0.045);
	col = mix(col, green * (0.4 + 3.0 * dot(col, vec3(0.33))), smoothstep(0.60, 0.74, texture(grain, wp.xz * 0.125 + 0.7).r) * 0.45 * (1.0 - wet));
	// the bed of the river: pale mud and sand, not red earth
	float sunk = 1.0 - smoothstep(-0.06, 0.0, wp.y);
	col = mix(col, dot(col, vec3(0.36, 0.48, 0.16)) * vec3(1.42, 1.30, 0.92), sunk * 0.75);
	vec3 grit = vec3(0.0);
	if (dist < 0.22) {
		grit = soil_relief(nearby, px, py, dist);
	}
	if (close > 0.0) {
		// each finer layer is measured against its own mean, so it adds shape and no haze
		float mean_a = max(0.001, dot(textureLod(a, u, 9.0).rgb, vec3(0.33)));
		float mean_b = max(0.001, dot(textureLod(b, u, 9.0).rgb, vec3(0.33)));
		float f0 = dot(close_patch(a, 2.7, 1.0, px, py), vec3(0.33)) / mean_a;
		float f1 = dot(close_patch(b, 7.0, 2.0, px, py), vec3(0.33)) / mean_b;
		float f2 = dot(close_patch(b, 29.0, 5.0, px, py), vec3(0.33)) / mean_b;
		vec3 soil = mix(vec3(0.17, 0.115, 0.065), vec3(0.17, 0.155, 0.105), sunk) * (0.6 + 0.4 * dot(col, vec3(3.0)));
		col = mix(col, mix(col, soil, 0.55) * clamp(0.3 + 0.7 * f0, 0.3, 1.8) * clamp(f1, 0.3, 2.2) * clamp(0.25 + 0.75 * f2, 0.3, 2.0), close * 0.95);
	}
	// A speck seen between leaf fragments picks up some of the mineral
	// colour. Keep pores visible on top of both light and dark litter.
	float mineral = (1.0 - smoothstep(0.005, 0.14, dist)) * (1.0 - sunk);
	vec3 loam = vec3(1.22, 0.88, 0.64) * (0.07 + dot(col, vec3(0.19)));
	col = mix(col, loam, mineral * 0.51);
	col *= clamp(1.0 + 1.81 * grit.z, 0.38, 1.82);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(grit.x, 0.0, grit.y) * 1.15);
	ALBEDO = col * mix(0.62, mix(0.34, 0.60, 1.0 - smoothstep(-0.3, 0.0, wp.y)), wet) * mix(1.0, 0.7, wetness) * (0.75 + 0.5 * n2);
	NORMAL_MAP = mix(turned(an, u, floor(cell * 8.0), dx, dy), texture(bn, u * 0.75).rgb, max(k, wet));
	if (close > 0.0) NORMAL_MAP = mix(NORMAL_MAP, close_patch(bn, 7.0, 2.0, px, py), close * 0.8);
	// a sun near the horizon would light only the sides of the crumbs that face it and leave the rest black
	NORMAL_MAP_DEPTH = 1.3 * mix(1.0, 0.22, canopy_light.a) * mix(0.45, 1.0, smoothstep(0.0, 0.45, dot(normalize(NORMAL), VIEW)));
	// open sky lights the soil from above, also while the sun is too low to reach it
	EMISSION = ALBEDO * canopy_light.rgb * mix(0.45, 1.1, close) * (1.0 - sunk);
	// wet soil shines in air; under water nothing does
	// a low sun may not turn every crumb into a mirror: rough, and weaker the flatter you look
	ROUGHNESS = mix(mix(mix(0.95, 0.78, wetness), 0.55, wet), 0.95, sunk);
	SPECULAR = mix(0.30, 0.02, sunk) * mix(0.25, 1.0, smoothstep(0.0, 0.5, dot(normalize(NORMAL), VIEW)));
	if (sunk > 0.0) {      // light bent by the waves dances over the river bed
		float g1 = texture(grain, wp.xz * 0.16 + vec2(TIME * 0.011, TIME * 0.007)).r;
		float g2 = texture(grain, wp.zx * 0.19 - vec2(TIME * 0.009, -TIME * 0.012)).r;
		float web = pow(1.0 - clamp(abs(g1 - g2) * 6.5, 0.0, 1.0), 2.6);
		ALBEDO *= 1.0 + web * 1.5 * smoothstep(0.10, 0.45, canopy_light.g) * sunk * exp(wp.y * 0.40);
	}
}

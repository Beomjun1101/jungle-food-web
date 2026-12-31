// Slopes in R/B, diffuse variation and pore occlusion in G. Filter all three
// together. At grazing angles the footprint can be hundreds of grains long.
uniform sampler2D sediment : repeat_enable, filter_linear_mipmap_anisotropic;

vec3 soil_band(vec2 p, vec2 dx, vec2 dy, mat2 axes) {
	vec3 grain_data = textureGrad(sediment, axes * p, axes * dx, axes * dy).rgb - vec3(0.5);
	return vec3((grain_data.rb * axes) / length(axes[0]), grain_data.g);
}

// Metres. Integer rotations and tile counts keep the pattern fixed across a
// quarter-metre change of origin. Resolve progressively smaller grains only
// near the eye. Supply derivatives from outside the distance branches.
vec3 soil_relief(vec2 p, vec2 dx, vec2 dy, float distance_m) {
	mat2 crumbs = mat2(vec2(48.0, 64.0), vec2(-64.0, 48.0));
	mat2 sand = mat2(vec2(336.0, -100.0), vec2(100.0, 336.0));
	mat2 silt = mat2(vec2(840.0, 1440.0), vec2(-1440.0, 840.0));
	vec3 detail = soil_band(p, dx, dy, crumbs);
	if (distance_m < 0.055) {
		detail += soil_band(p, dx, dy, sand) * (1.0 - smoothstep(0.007, 0.055, distance_m)) * 0.72;
	}
	if (distance_m < 0.009) {
		detail += soil_band(p, dx, dy, silt) * (1.0 - smoothstep(0.001, 0.009, distance_m)) * 0.52;
	}
	if (distance_m < 0.0018) {
		mat2 dust = mat2(vec2(6760.0, -3584.0), vec2(3584.0, 6760.0));
		detail += soil_band(p, dx, dy, dust) * (1.0 - smoothstep(0.00024, 0.0018, distance_m)) * 0.50;
	}
	return detail * (1.0 - smoothstep(0.035, 0.22, distance_m));
}

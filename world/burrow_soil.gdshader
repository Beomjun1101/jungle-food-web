shader_type spatial;
render_mode cull_disabled;
#include "res://world/soil_detail.gdshaderinc"
uniform sampler2D earth : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

uniform vec3 worker;
uniform vec2 axis = vec2(0.0,-1.0);
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	// The ring spans two UV units. Join the same grain at both ends.
	vec2 coord = UV * vec2(0.125, 0.10);
	vec2 dx = dFdx(coord), dy = dFdy(coord);
	float dist = length(VERTEX);
	float detail = 1.0;
	if (dist < 0.22) {
		vec3 relief = soil_relief(coord, dx, dy, dist);
		detail = clamp(1.0 + 1.53 * relief.z, 0.46, 1.74);
	}
	float silt = dot(texture(earth, UV * 0.52).rgb, vec3(0.33));
	float sand = dot(texture(earth, UV * 4.71 + vec2(0.15,0.37)).rgb, vec3(0.33));
	float grain = clamp((silt + 0.11) * (sand + 0.21) * (OUTPUT_IS_SRGB ? 3.8 : 8.2), 0.29, 1.08);
	vec3 clay = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	// Soft ground contact where the worker's abdomen and thorax obscure
	// the light. Narrower across the body than along the line of the legs.
	vec3 d = local - worker;
	vec2 axis_perp = vec2(-axis.y,axis.x);
	vec3 under = vec3(dot(d.xz, axis)*35.0, dot(d.xz, axis_perp)*64.0, d.y*70.0);
	float contact = 1.0-0.65*exp(-dot(under,under));
	ALBEDO = clay * mix(0.57,grain,0.65) * contact * detail;
	ROUGHNESS = 0.98;
	SPECULAR = 0.05;
}

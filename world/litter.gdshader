shader_type spatial;
render_mode cull_disabled;
// one dead leaf: rib, side veins, blotches of rot; every leaf has its own pattern
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
global uniform float wetness;
global uniform vec4 canopy_light;
global uniform float clear_near;
varying vec3 tint;
varying float own;
void vertex() {
	tint = COLOR.rgb;
	own = float(INSTANCE_ID) * 0.137;
	vec3 side = abs(NORMAL.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);   // this model has no tangents, and browser graphics would paint it black
	TANGENT = normalize(cross(NORMAL, side));
	BINORMAL = cross(NORMAL, TANGENT);
}
void fragment() {
	if (smoothstep(clear_near * 0.8, clear_near * 1.6, length(VERTEX)) < fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))))) discard;      // never a wall before your eye
	float side = abs(UV.x);
	float rib = 1.0 - smoothstep(0.02, 0.07, side);
	float vein = smoothstep(0.80, 1.0, sin((UV.y * 11.0 - side * 1.6) * 6.283)) * (1.0 - side) * (1.0 - rib);
	float rot = texture(grain, UV * vec2(0.13, 0.4) + own).r;
	float fine = texture(grain, UV * vec2(0.9, 2.6) + own * 2.0).r;
	vec3 col = tint * mix(0.62, 1.30, smoothstep(0.32, 0.68, rot)) * (0.7 + 0.6 * fine);
	col = mix(col, tint * 1.7, rib * 0.7 + vein * 0.35);
	if (rot < 0.24 && fine < 0.5 && side < 0.8 && fract(own * 1.7) < 0.3) discard;   // a few are half eaten
	ALBEDO = col * mix(1.0, 0.7, wetness);
	ROUGHNESS = mix(0.85, 0.52, wetness);
	NORMAL_MAP = vec3(0.5 + (fine - 0.5) * 0.5, 0.5 + vein * 0.25 - rib * 0.2, 1.0);
	BACKLIGHT = tint * 0.35;
	EMISSION = col * canopy_light.rgb * 0.12;
}

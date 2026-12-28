shader_type spatial;
render_mode specular_schlick_ggx, depth_draw_always, cull_disabled;
uniform sampler2D ripples : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
global uniform vec4 wind;
global uniform vec4 canopy_light;
global uniform float rainfall;
// rings that open where drops fall: every small square of water has its own beat
vec2 rings(vec2 p, float size, float off) {
	vec2 c = floor(p / size);
	vec2 r = fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3))) + off) * 43758.5453);
	float beat = TIME * (0.9 + 0.5 * r.x) + r.y * 7.0;
	if (fract(sin(floor(beat) * 12.9 + r.x * 78.2) * 43758.5) > rainfall * 1.1) return vec2(0.0);
	vec2 to = p - (c + 0.3 + 0.4 * r) * size;
	float d = length(to);
	float age = fract(beat);
	float edge = d - age * size * 0.32;
	return to / max(d, 0.001) * sin(edge * 90.0 / size * 0.32) * exp(-abs(edge) * 22.0 / size) * (1.0 - age);
}
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float t = TIME * 0.02;
	vec3 n = mix(texture(ripples, wp.xz * 0.125 + vec2(t, t * 0.6)).rgb, texture(ripples, wp.zx * 0.3125 - vec2(t * 1.4, t)).rgb, 0.5);
	if (rainfall > 0.02 && length(VERTEX) < 22.0) {
		vec2 ring = rings(wp.xz, 0.42, 0.0) + rings(wp.xz + 3.7, 0.29, 5.0) + rings(wp.xz + 9.1, 0.61, 9.0);
		n.xy = clamp(n.xy + ring * 0.42 * (1.0 - smoothstep(12.0, 22.0, length(VERTEX))), 0.0, 1.0);
	}
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 0.22 + 0.2 * wind.z;
	vec2 suv = SCREEN_UV + (n.xy - 0.5) * 0.03;
	float d = texture(depth_tex, suv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	d = d * 2.0 - 1.0;   // browser graphics count depth from -1 to 1
#endif
	vec4 p = INV_PROJECTION_MATRIX * vec4(suv * 2.0 - 1.0, d, 1.0);
	float deep = VERTEX.z - p.z / p.w;
	if (deep < 0.0) {       // the ripple reached for something above the water: look straight instead
		suv = SCREEN_UV;
		d = texture(depth_tex, suv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		d = d * 2.0 - 1.0;
#endif
		p = INV_PROJECTION_MATRIX * vec4(suv * 2.0 - 1.0, d, 1.0);
		deep = max(0.0, VERTEX.z - p.z / p.w);
	}
	// tea-coloured water: dead leaves stain it, as in real Amazon blackwater
	vec3 through = textureLod(screen, suv, 0.0).rgb * exp(-deep * vec3(0.75, 1.15, 2.3));
	// fine mud hangs in the river and sends light back
	through += vec3(0.125, 0.105, 0.048) * canopy_light.rgb * (1.0 - exp(-deep * 1.3));
	float fres = 0.03 + 0.97 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	float gaps = smoothstep(0.30, 0.85, texture(grain, (wp.xz + (n.xy - 0.5) * 3.0) * 0.03125).r);
	ALBEDO = vec3(0.012, 0.009, 0.004);
	EMISSION = through * (1.0 - fres) * 0.85 + canopy_light.rgb * (0.22 + 0.38 * gaps) * (fres * 1.7 + 0.04);
	ROUGHNESS = 0.05;
	SPECULAR = 0.5;
	ALPHA = clamp(deep * 14.0, 0.0, 1.0);
	if (!FRONT_FACING) {
		// from below: a bright round window to the sky, and a brown mirror around it
		float up = clamp(abs(dot(normalize(VIEW), NORMAL)) + (n.x + n.y - 1.0) * 0.25, 0.0, 1.0);
		float window = smoothstep(0.60, 0.74, up);
		EMISSION = mix(vec3(0.285, 0.28, 0.135) * (0.10 + 1.25 * canopy_light.g) * (0.75 + 0.7 * gaps), mix(textureLod(screen, suv, 0.0).rgb, canopy_light.rgb * (0.7 + 1.1 * gaps), 0.75) * vec3(1.0, 0.97, 0.68), window);
		ALPHA = 1.0;
	}
}

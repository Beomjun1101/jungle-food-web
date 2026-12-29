shader_type spatial;
render_mode specular_schlick_ggx, depth_draw_always, cull_disabled;
uniform sampler2D ripples : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
global uniform vec4 wind;
global uniform vec4 canopy_light;
global uniform float rainfall;
uniform sampler2D current_map : filter_linear, repeat_disable, hint_default_black;
uniform vec2 current_at = vec2(0.0);
uniform float force = 0.0;         // metres per second for a full step of the map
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
// swimmers part the water: waves run out from the shoulders in a V, and smaller ones follow behind
uniform vec4 wake_at[6];           // place, heading
uniform vec4 wake_by[6];           // speed, length, half width, strength
uniform int wake_count = 0;
vec3 wakes(vec2 p) {               // slope of the water, and white water
	vec3 sum = vec3(0.0);
	for (int i = 0; i < wake_count; i++) {
		vec2 f = wake_at[i].zw; vec4 by = wake_by[i];
		vec2 d = p - wake_at[i].xy;
		float back = by.y * 0.5 - dot(d, f);           // metres behind the nose
		float reach = by.y * 1.5 + by.x * 3.5;
		if (back < -by.y * 0.3 || back > reach) continue;
		vec2 r = vec2(-f.y, f.x);
		float side = dot(d, r);
		float arm = by.z * smoothstep(-by.y * 0.15, by.y * 0.35, back) + max(back, 0.0) * 0.36;
		float wide = clamp(0.64 * by.x * by.x, by.z * 0.8, 1.1);       // the length of a wave follows from the speed
		float e = (abs(side) - arm) / wide;
		float fade = by.w * (1.0 - smoothstep(0.25, 1.0, back / reach)) * smoothstep(-by.y * 0.3, 0.0, back);
		vec2 out_ = normalize(r * clamp(side / (by.z * 0.7), -1.0, 1.0) + f * 0.35);
		sum.xy += out_ * sin(e * 6.283) * exp(-e * e * 1.6) * fade;
		sum.xy += f * sin(back / wide * 6.283) * 0.35 * smoothstep(0.2, -0.6, e) * fade * smoothstep(by.y * 0.8, by.y * 1.2, back);
		sum.z += fade * exp(-e * e * 9.0) * smoothstep(1.4, 3.0, by.x) * (1.0 - smoothstep(0.0, by.y * 1.6, back));
	}
	return sum;
}
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float t = TIME * 0.02;
	// the current carries the ripples along. Two copies take turns, so nothing is ever stretched
	vec2 flow = (texture(current_map, (wp.xz - current_at) / 240.0 + 0.5).rg * (255.0 / 254.0) * 2.0 - 1.0) * force;
	float swift = length(flow);
	float beat = TIME * 0.22 + texture(grain, wp.xz * 0.011).r * 0.6;
	vec2 half_ = fract(vec2(beat, beat + 0.5));
	vec2 a = wp.xz - flow * (half_.x - 0.5) * 4.545;
	vec2 b = wp.xz - flow * (half_.y - 0.5) * 4.545;
	float turn = abs(half_.x * 2.0 - 1.0);
	vec3 n = mix(texture(ripples, a * 0.125).rgb, texture(ripples, b * 0.125 + 0.37).rgb, turn);
	n = mix(n, mix(texture(ripples, a.yx * 0.3125).rgb, texture(ripples, b.yx * 0.3125 + 0.61).rgb, turn), 0.45);
	n = mix(n, texture(ripples, wp.zx * 0.21 - vec2(t * 1.4, t)).rgb, 0.22 + 0.3 * (1.0 - smoothstep(0.0, 0.3, swift)));
	// pollen and foam gather in lines on moving water
	float scum = mix(texture(grain, a * 0.47).r * texture(grain, a * 1.6).r, texture(grain, b * 0.47 + 0.4).r * texture(grain, b * 1.6 + 0.2).r, turn);
	if (rainfall > 0.02 && length(VERTEX) < 22.0) {
		vec2 ring = rings(wp.xz, 0.42, 0.0) + rings(wp.xz + 3.7, 0.29, 5.0) + rings(wp.xz + 9.1, 0.61, 9.0);
		n.xy = clamp(n.xy + ring * 0.42 * (1.0 - smoothstep(12.0, 22.0, length(VERTEX))), 0.0, 1.0);
	}
	vec3 cut = wake_count > 0 ? wakes(wp.xz) : vec3(0.0);
	n.xy = clamp(n.xy + cut.xy * 0.38, 0.0, 1.0);
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 0.20 + 0.16 * wind.z + 0.34 * smoothstep(0.05, 0.9, swift) + 0.45 * min(1.0, length(cut.xy));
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
	float foam = smoothstep(0.30, 0.50, scum) * (smoothstep(0.25, 0.9, swift) * 0.24 + smoothstep(0.5, 0.05, deep) * 0.18) * (1.0 - smoothstep(18.0, 40.0, length(VERTEX)));
	foam = min(0.8, foam + cut.z * 0.7 * smoothstep(0.15, 0.6, texture(grain, wp.xz * 1.9).r));
	EMISSION = mix(EMISSION, canopy_light.rgb * vec3(0.95, 0.88, 0.70) * 0.8, foam);
	// the side of a wave that leans away from you mirrors more sky, the other side shows the dark water
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float lean = dot(cut.xy, normalize(wp.xz - eye.xz + 0.0001));
	EMISSION = EMISSION * (1.0 - 0.45 * clamp(-lean, 0.0, 1.0)) + canopy_light.rgb * 0.17 * clamp(lean, 0.0, 1.0);
	ROUGHNESS = 0.05 + foam * 0.5 + 0.16 * min(1.0, length(cut.xy));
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

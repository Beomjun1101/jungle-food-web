shader_type spatial;
render_mode cull_disabled;
// one dead leaf seen from very near: rib, side veins, the fine net between them, spots of rot, a darker
// margin and a paler back. The veins are drawn by rule, not from a picture, so they stay sharp at any distance.
uniform bool scrap = false;
uniform bool broad = false; // full-size fallen leaves use the same veins as the small fragments
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
global uniform float wetness;
global uniform vec4 canopy_light;
global uniform vec4 own_eye;        // where you see from, and how high above the ground
varying vec3 tint;
varying float own;
void vertex() {
	tint = COLOR.rgb;
	own = fract(float(INSTANCE_ID) * 0.618034);
	if (scrap) {
		// Each curled edge dries differently. Keep the tips and rib fixed.
		float curl = (own - 0.5) * UV.x;
		VERTEX.y *= 1.0 + 0.92 * curl;
		VERTEX.x *= 1.0 - 0.20 * curl;
	}
	// what lies on the ground is pressed flat before your eyes, so it is never a wall and never full of holes
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (broad) {
		// The forest stores a linear leaf colour with a half-strength instance tint.
		tint = COLOR.rgb * 2.0;
		if (OUTPUT_IS_SRGB) tint = max(1.055 * pow(tint, vec3(1.0 / 2.4)) - 0.055, vec3(0.0));
		own = INSTANCE_CUSTOM.z;
		float step_size = clamp(own_eye.w * 1.9, 0.001, 0.025);
		float press = 1.0 - smoothstep(step_size, step_size * 3.0, distance(at.xz, own_eye.xz));
		VERTEX.y *= 1.0 - 0.82 * press;
		at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}
	// A triangle may span many body lengths for a mite. Let both sides
	// settle underfoot, including when its centre has no vertex near the eye.
	float span = mix(broad ? 0.085 : 0.026, 0.0, smoothstep(0.003, 0.015, own_eye.w));
	float top = own_eye.y - own_eye.w * 0.55 + max(0.0, length(at.xz - own_eye.xz) - max(span, own_eye.w * 1.5)) * 0.5;
	if (at.y > top) VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(0.0, top - at.y, 0.0);
	vec3 side = abs(NORMAL.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);   // this model has no tangents, and browser graphics would paint it black
	TANGENT = normalize(cross(NORMAL, side));
	BINORMAL = cross(NORMAL, TANGENT);
}
// a thin line where x passes a whole number, never thinner than one dot and fading when it would be
float line(float x, float wide) {
	float w = fwidth(x);
	float d = abs(fract(x + 0.5) - 0.5);
	return (1.0 - smoothstep(wide * 0.5, wide * 0.5 + max(w, 0.02), d)) * clamp(1.0 - w * 1.6, 0.0, 1.0);
}
void fragment() {
	float side = abs(UV.x);
	float blot = texture(grain, UV * vec2(0.10, 0.35) + own).r;
	float fine = texture(grain, UV * vec2(0.55, 1.7) + own * 2.0).r;
	float hair = texture(grain, UV * vec2(2.7, 8.0) + own).r;
	float rib = 1.0 - smoothstep(0.006, 0.037, side * mix(0.76, 1.9, UV.y));
	// side veins leave the rib at a slant and bend towards the tip
	float s = UV.y * mix(8.0, 12.0, own) - side * 1.5 - side * side * 0.8 + sign(UV.x) * 0.18;
	s += 0.39 * (blot - 0.5) + 0.11 * sin(UV.y * 22.0 + own * 13.0);
	float vein = line(s, 0.10 * (1.15 - side)) * (1.0 - rib) * (1.0 - smoothstep(0.85, 1.0, side));
	// the net between them
	float fork = s * 3.0 - side * 3.5 + fine * 0.53;
	float net = max(line(fork, 0.06), line(fork + side * 11.0 + blot, 0.05)) * (1.0 - rib) * (1.0 - vein);
	vec3 col = tint * mix(0.60, 1.28, smoothstep(0.32, 0.68, blot)) * (0.72 + 0.32 * fine + 0.26 * hair);
	col = mix(col, tint * 0.55, smoothstep(0.44, 0.84, fine * 0.6 + blot * 0.5) * 0.45);      // spots, with soft edges: a hard edge would show the dots of the noise
	col *= mix(1.0, 0.62, smoothstep(0.81, 1.0, side + (fine - 0.5) * 0.16));                                       // the margin dries first
	col = mix(col, tint * 1.55 + 0.02, clamp(rib * 0.55 + vein * 0.32 + net * 0.13, 0.0, 0.8));
	if (!FRONT_FACING) {       // the back is paler and dull, and its veins stand out
		col = mix(col, vec3(dot(col, vec3(0.35, 0.45, 0.2))) * vec3(1.22, 1.04, 0.80), 0.55) * 1.12;
		NORMAL = -NORMAL;
	}
	// At ant height even a dry scrap used to catch a white reflection
	// across its whole width. Keep the veins visible in the shallow view.
	float facing = abs(dot(NORMAL, VIEW));
	SPECULAR = mix(0.09, 0.34, smoothstep(0.0, 0.56, facing));
	ALBEDO = col * mix(1.0, 0.7, wetness);
	ROUGHNESS = mix(0.86, FRONT_FACING ? 0.50 : 0.75, wetness);
	NORMAL_MAP = vec3(0.5 + (hair - 0.5) * 0.35, 0.5 + (fine - 0.5) * 0.3 + (vein * 0.22 + net * 0.08) * (FRONT_FACING ? -1.0 : 1.0), 1.0);
	BACKLIGHT = tint * 0.35 * (1.0 - vein * 0.5);
	EMISSION = col * canopy_light.rgb * 0.32;
}

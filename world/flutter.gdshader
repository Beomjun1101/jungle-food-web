shader_type spatial;
render_mode cull_disabled;
// The guide, resting insects on bark and free-flying butterflies share one wing.
// UV.x encodes the part. Only the two pairs of wings rotate about the thorax.
uniform bool flying = false;
uniform int pattern;
uniform vec3 base;
uniform vec3 mark;

void vertex() {
	if (flying && UV.x > 0.5) {
		float s = sign(VERTEX.x);
		float own = INSTANCE_CUSTOM.g;
		float beat = INSTANCE_CUSTOM.b > 0.5 ? 1.05 + 0.30 * sin(TIME * 1.5 + own * 9.0) : 0.35 + 0.85 * sin(TIME * (46.0 + own * 14.0) + own * 40.0);
		float turn = beat - atan(abs(NORMAL.x), NORMAL.y);
		vec2 pivot = vec2(0.025, UV.x > 2.5 ? 0.121 : 0.143);
		vec2 p = vec2(abs(VERTEX.x), VERTEX.y) - pivot;
		VERTEX.x = s * (pivot.x + p.x * cos(turn) - p.y * sin(turn));
		VERTEX.y = pivot.y + p.y * cos(turn) + p.x * sin(turn);
		NORMAL = vec3(-s * sin(beat), cos(beat), 0.0);
	}
}

const vec3 INK = vec3(0.075, 0.06, 0.07);
const vec3 CREAM = vec3(0.98, 0.92, 0.76);
float distance_to_spot(vec2 p, vec2 center) {
	return length((p - center) * vec2(1.0, 1.45));
}
vec3 eye(float r) {
	if (r < 0.13) return CREAM;
	if (r < 0.52) return INK;
	if (r < 0.68) return vec3(0.72, 0.46, 0.17);
	return r < 0.84 ? CREAM : INK;
}

// u runs out from the hinge, v follows the margin from front to back.
vec3 scales(vec2 p, bool hind, bool top) {
	float u = p.x, v = p.y;
	vec3 a = base.rgb, b = mark.rgb;
	float row = sin(v * 50.265);
	float seam = abs(fract(v * 8.0 + 0.5) - 0.5);
	float band = u + 0.22 * (v - 0.5);
	float wave = u + 0.025 * row;
	float r = distance_to_spot(p, vec2(0.70, 0.58));
	if (pattern == 0) { // Morpho
		if (!top) {
			float spot = length(vec2(u - 0.71, (fract(v * 4.0) - 0.5) * 0.36));
			if (spot < 0.093) return eye(spot / 0.093);
			return vec3(0.38, 0.24, 0.15) * (1.0 + 0.28 * cos(37.0 * wave));
		}
		if (u > 0.93 && seam > 0.38 && v < 0.62) return CREAM;
		if (wave > (hind ? 0.91 : 0.85) || v < 0.035) return b;
		return mix(a, vec3(0.27, 0.87, 1.0), 0.5 + 0.4 * cos(v * 8.0 + u * 3.0));
	}
	if (pattern == 1) { // Caligo
		if (top) return mix(b, a * 0.52, smoothstep(0.35, 0.84, wave));
		if (hind && r < 0.244) return eye(r / 0.244);
		float little = distance_to_spot(p, vec2(0.77, 0.32));
		if (!hind && little < 0.075) return eye(little / 0.075);
		return mix(a, CREAM, 0.32 + 0.15 * sin(64.0 * wave) + 0.14 * cos(19.0 * band));
	}
	if (pattern == 2) { // Postman
		if (!hind && abs(band - 0.62) < 0.113 && v > 0.075 && v < 0.85) return b;
		return hind && abs(wave - 0.60) < 0.042 ? CREAM : a;
	}
	if (pattern == 3) { // Sara longwing
		if (!hind && v < 0.85 && (abs(band - 0.57) < 0.079 || (abs(band - 0.78) < 0.042 && v < 0.61))) return b;
		return mix(a, INK, smoothstep(0.22, 0.72, u));
	}
	if (pattern == 4) { // Amber phantom
		if (hind && r < 0.105) return eye(r / 0.105);
		if (hind && wave > 0.59 && v > 0.41 && u < 0.94) return mix(b, CREAM, 0.27);
		return INK;
	}
	if (pattern == 5) { // Eighty-eight
		if (top) return abs(band - 0.76) < 0.06 ? vec3(0.12, 0.62, 0.81) : INK;
		if (!hind) return band < 0.59 ? b : (abs(band - 0.78) < 0.043 ? a : INK);
		vec2 q = abs((p - vec2(0.61, 0.55)) * vec2(1.0, 1.37));
		float loop = length((q - vec2(0.105, 0.154)) * vec2(1.0, 0.8));
		return (loop < 0.038 || abs(loop - 0.106) < 0.03 || abs(u - 0.89) < 0.034 || u > 0.963) ? INK : a;
	}
	if (pattern == 6) { // Cloudless sulphur
		if (!top && r < 0.056) return r < 0.041 ? CREAM : b * 0.56;
		return mix(a, b, smoothstep(0.85, 1.0, wave)) + vec3(0.0, 0.06, 0.04);
	}
	if (pattern == 7) { // Green urania
		if (hind && v > 0.45 && u > 0.84) return CREAM;
		return (sin(wave * 26.0 - 5.0 * v) > 0.42 && seam > 0.045) || abs(band - 0.59) < 0.06 ? b : a;
	}
	if (pattern == 8) { // White witch
		float bark = sin(wave * 49.0 + sin(v * 39.0)) + 0.43 * cos(band * 84.0);
		return mix(a, b, smoothstep(0.34, 1.12, bark) * 0.83);
	}
	if (pattern == 9) { // Malachite
		bool window = abs(band - 0.49) < 0.175 || (abs(wave - 0.80) < 0.068 && seam > 0.18);
		return window && seam > 0.065 && v > 0.065 && v < 0.93 ? b : a;
	}
	if (pattern == 10) { // Cracker
		float spots = length(vec2(u - 0.81, (seam - 0.5) * 0.15));
		if (hind && spots < 0.055) return eye(spots / 0.055);
		float moss = sin(48.0 * wave + 2.4 * sin(v * 25.0)) * cos(28.0 * v + u * 11.0);
		return moss > 0.22 ? b : (moss < -0.22 ? INK : a);
	}
	// Zebra-striped leafwing
	if (!top) return mix(vec3(0.38, 0.22, 0.11), CREAM, 0.25 * smoothstep(0.48, 0.53, v));
	return (v < 0.76 && cos(18.0 * band + 4.0 * v) > 0.38) || wave > 0.86 ? b : a;
}

void fragment() {
	vec3 pigment = COLOR.rgb;
	if (UV.x > 0.5) {
		bool hind = UV.x > 2.5;
		vec2 p = vec2(UV.x - (hind ? 3.0 : 1.0), UV.y);
		float vein = abs(fract(p.y * 8.0 + 0.5) - 0.5);
		if (pattern == 4 && p.x < 0.964 && p.y > 0.035 && p.y < 0.975 && vein > 0.024 &&
				!(hind && ((p.x > 0.56 && p.y > 0.41) || distance_to_spot(p, vec2(0.70, 0.58)) < 0.105))) discard;
		pigment = scales(p, hind, FRONT_FACING);
		pigment *= mix(0.58, 1.0, smoothstep(0.0, 0.035, vein));
	}
	ALBEDO = OUTPUT_IS_SRGB ? pigment : mix(pow((pigment + 0.055) / 1.055, vec3(2.4)), pigment / 12.92, lessThan(pigment, vec3(0.04045)));
	ROUGHNESS = 0.72;
	BACKLIGHT = ALBEDO * 0.28;
}

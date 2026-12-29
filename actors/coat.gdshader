shader_type spatial;
render_mode diffuse_burley;
// Every coat in the game. The pattern is worked out from the resting body, then shifted by "own",
// so no two animals of a species carry the same marks.
uniform vec3 back : source_color = vec3(0.6, 0.45, 0.28);
uniform vec3 belly : source_color = vec3(0.9, 0.85, 0.75);
uniform vec3 mark : source_color = vec3(0.05, 0.04, 0.03);
uniform vec3 second : source_color = vec3(0.6, 0.45, 0.28);   // face, throat, tail or wing colour
uniform vec3 skin : source_color = vec3(0.10, 0.07, 0.07);
uniform vec3 horn : source_color = vec3(0.12, 0.10, 0.08);
uniform vec3 iris : source_color = vec3(0.45, 0.28, 0.08);
uniform int pattern = 0;       // 0 plain 1 rosettes 2 spots 3 long stripes 4 bands 5 saddles 6 pale spots 7 net 8 patches 9 speckle
uniform float pattern_size = 0.03;
uniform float amount = 1.0;
uniform float scales = 0.0;    // size of scales in metres, 0 = none
uniform float fur = 0.0;       // length of fur in metres
uniform float strands = 520.0;
uniform float wetlook = 0.0;
uniform float slit = 0.0;
uniform float feather = 0.0;
uniform float rings = 0.0;     // ringed tail
uniform float ripple = 0.0;    // how far the soft edge of a fin waves, in metres
uniform int zone_count = 0;      // painted places of this species: ovals on the resting body, seen from the side or from above
uniform vec4 zone_at[24];        // from the side: height, length along the body; from above: away from the middle, length; then half sizes
uniform vec4 zone_col[24] : source_color;       // colour; a = where: 0 body 1 beak, claws and shell 2 wings, fins and tail feathers 3 everywhere 4 open wings only; +10 from above
uniform vec2 pattern_span = vec2(-99.0, 99.0);     // the pattern lies between these places along the body
uniform float flank = 0.0;       // 1 = the pattern only on the sides, -1 = only on the back, 2 = only below
uniform float core = 0.0;        // 1 = spots, bands and saddles have a middle in the second colour, rosettes a dark dot
uniform float ocelli = 0.0;      // round marks by turns left and right of a snake's spine: metres from one to the next; below 0 = rings along the spine
uniform float rows = 0.0;        // 1 = scales in straight rows, like the plates of a caiman; 2 = every second row shifted, like a large fish
uniform float bare = -99.0;      // the head in front of this place has no scales
uniform float vary = 0.0;        // how far one animal's ground colour lies from another's, towards the second colour
uniform float layer = 0.0;     // 0 = the body itself, up to 1 = tips of the fur
instance uniform vec4 own = vec4(0.0);   // seed, shade, warmth, dirt
varying vec3 rest;
varying float fl;
varying float upward;
varying float opened;      // 1 = this part of a wing is spread, 0 = folded against the body
vec3 h3(vec3 p) { p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6))); return fract(sin(p) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i).x, h3(i + vec3(1,0,0)).x, f.x), mix(h3(i + vec3(0,1,0)).x, h3(i + vec3(1,1,0)).x, f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)).x, h3(i + vec3(1,0,1)).x, f.x), mix(h3(i + vec3(0,1,1)).x, h3(i + vec3(1,1,1)).x, f.x), f.y), f.z);
}
vec3 cells(vec3 p) {   // nearest distance, second distance, cell number
	vec3 i = floor(p), f = fract(p); vec3 r = vec3(9.0, 9.0, 0.0);
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 g = vec3(float(x), float(y), float(z)); vec3 o = h3(i + g); float d = length(g + 0.15 + o * 0.7 - f);
		if (d < r.x) { r.y = r.x; r.x = d; r.z = o.x; } else if (d < r.y) r.y = d;
	}
	return r;
}
vec4 zoned(vec3 p, float where, float wave) {     // the colour painted here, a = how much
	vec4 c = vec4(0.0);
	for (int i = 0; i < zone_count; i++) {
		float w = zone_col[i].a;
		vec2 q = p.yz;
		if (w > 9.0) { if (upward < 0.15) continue; w -= 10.0; q.x = abs(p.x); }
		if (w < 2.5 && abs(w - where) > 0.5) continue;
		if (w > 3.5 && where != 2.0) continue;
		vec4 z = zone_at[i];
		float a = 1.0 - smoothstep(0.88, 1.04, length((q - z.xy) / z.zw) + wave);
		if (w > 3.5) a *= opened;
		c.rgb = mix(c.rgb, zone_col[i].rgb, a);
		c.a = a + c.a * (1.0 - a);
	}
	if (c.a > 0.0) c.rgb /= c.a;
	return c;
}
void vertex() {
	upward = NORMAL.y;
	rest = vec3(UV, UV2.x);
	opened = smoothstep(0.35, 0.6, abs(VERTEX.x) / max(abs(UV.x), 0.0001));
	fl = COLOR.a;
	float l = fur * fl;
	if (ripple > 0.0 && COLOR.b > 0.62 && COLOR.b < 0.9) {      // thin fins wave from root to edge; both sides of one move together
		float way = dot(NORMAL, vec3(0.31, 0.57, 0.76)) < 0.0 ? -1.0 : 1.0;
		VERTEX += NORMAL * way * ripple * COLOR.r * COLOR.r * sin(TIME * 5.2 + own.x * 40.0 - COLOR.a * 4.5 - COLOR.r * 1.8);
	}
	VERTEX += NORMAL * layer * l + vec3(0.0, -0.25, 0.55) * layer * layer * l;
}
void fragment() {
	float m = COLOR.b;
	if (layer > 0.0) {
		vec3 q = rest * strands;
		q += sin(q.yzx * 0.43 + 1.0) * 1.1 + sin(q.zxy * 0.17) * 1.7;      // hair does not grow in rows
		vec3 id = floor(q); vec3 rnd = h3(id);
		float d = length(fract(q) - 0.5 - (rnd - 0.5) * 0.35);
		float tall = 0.45 + 0.55 * rnd.y;
		float blur = clamp(length(fwidth(q)) * 0.7, 0.0, 1.0);   // far away, strands melt into soft fur
		if (fl < 0.12 || m > 0.1 || mix(d, 0.42, blur) > 0.62 * (1.0 - layer / tall)) discard;
	}
	vec3 seed = vec3(own.x * 17.0, own.x * 31.0, own.x * 7.0);
	vec3 p = rest;
	float wob = noise(p * 14.0 + seed);
	float low = COLOR.r;
	vec3 col = mix(back, belly, smoothstep(0.45, 0.85, low + (wob - 0.5) * 0.25));
	col = mix(col, second, smoothstep(0.55, 0.75, noise(p * 5.0 + seed + 3.0)) * 0.25 * (1.0 - core));
	col = mix(col, second, vary * fract(own.x * 13.7) * (1.0 - low));
	vec4 painted = zone_count > 0 && m < 0.35 ? zoned(p, 0.0, (wob - 0.5) * 0.16) : vec4(0.0);
	float k = 0.0;
	float heart = 0.0;
	if (pattern == 1) {
		vec3 q = p / pattern_size * vec3(1.0, 1.0, 0.72) + seed + noise(p / pattern_size * 0.7 + seed) * 0.5;
		vec3 c = cells(q);
		float limb = clamp(COLOR.g * 2.0 + smoothstep(0.35, 0.1, fl) , 0.0, 1.0);
		float ring = smoothstep(0.24, 0.30, c.x) * (1.0 - smoothstep(0.43, 0.50, c.x)) * smoothstep(0.30, 0.46, noise(q * 2.3));
		k = mix(ring, 1.0 - smoothstep(0.20, 0.30, c.x), limb * 0.8);
		k = max(k, core * (1.0 - limb) * step(0.3, c.z) * (1.0 - smoothstep(0.08, 0.13, c.x)));      // small dots inside, as a jaguar has
		col = mix(col, back * vec3(0.72, 0.60, 0.48), (1.0 - smoothstep(0.24, 0.32, c.x)) * (1.0 - limb) * 0.8 * step(low, 0.75));
	} else if (pattern == 2) {
		float d = cells(p / pattern_size * vec3(1.0, 1.0 - 0.8 * core, 1.0) + seed).x;
		k = 1.0 - smoothstep(0.24, 0.32, d); heart = 1.0 - smoothstep(0.12, 0.17, d);
	}
	else if (pattern == 3) k = smoothstep(0.35, 0.75, sin((p.x + sign(p.x) * (wob - 0.5) * pattern_size * 0.3) / pattern_size * 6.283 + 1.57) * 0.5 + 0.5);
	else if (pattern == 4) k = smoothstep(0.55, 0.75, sin((p.z + (wob - 0.5) * pattern_size * 0.7) / pattern_size * 6.283 + own.x * 6.0) * 0.5 + 0.5);
	else if (pattern == 5) { float s = abs(sin((p.z + (wob - 0.5) * pattern_size) / pattern_size * 3.1416 + own.x * 6.0)) - low * 0.75; k = smoothstep(0.1, 0.3, s); heart = smoothstep(0.55, 0.7, s); }
	else if (pattern == 6) { float row = 1.0 - smoothstep(0.22, 0.32, cells(p / pattern_size * vec3(1.0, 1.0, 0.8) + seed).x); k = row * step(0.12, low) * (1.0 - step(0.72, low)); }
	else if (pattern == 7 && rows < 1.5) { vec3 c = cells(p / pattern_size + seed); k = 1.0 - smoothstep(0.06, 0.16, c.y - c.x); }
	else if (pattern == 8) k = smoothstep(0.50, 0.56, noise(p / pattern_size + seed));
	else if (pattern == 9) k = smoothstep(0.55, 0.8, noise(p / pattern_size * 3.0 + seed)) * 0.7;
	if (pattern == 4) heart = smoothstep(0.90, 0.96, sin((p.z + (wob - 0.5) * pattern_size * 0.7) / pattern_size * 6.283 + own.x * 6.0) * 0.5 + 0.5);
	if (ocelli != 0.0) {      // dark ovals beside the spine, and small light-hearted ones low on the side
		float round_ = acos(clamp(upward, -1.0, 1.0));      // 0 on the spine, 1.57 on the side
		float along = p.z / abs(ocelli) + (p.x > 0.0 ? 0.0 : 0.42) + own.x * 5.0;
		vec3 r = h3(vec3(floor(along), sign(p.x), 4.0));
		k = 1.0 - smoothstep(0.88, 1.04, length(vec2((fract(along) - 0.5 + (r.x - 0.5) * 0.14) / (0.29 + 0.08 * r.y), (round_ - 0.58) / 0.42)) + (wob - 0.5) * 0.2);
		float ring = 0.0;
		if (ocelli < 0.0) {      // one row of dark rings, open to the second colour
			float o = length(vec2((fract(p.z / ocelli + own.x * 5.0) - 0.5) / 0.44, round_ / 0.85)) + (wob - 0.5) * 0.15;
			k = 1.0 - smoothstep(0.92, 1.04, o); ring = 1.0 - smoothstep(0.58, 0.68, o);
		}
		float d = length(vec2((fract(along * 1.25 + 0.3) - 0.5) / 0.30, (round_ - 1.62) / 0.30));
		k = max(k, 1.0 - smoothstep(0.88, 1.04, d));
		heart = max(ring, 1.0 - smoothstep(0.50, 0.64, d));
	}
	k *= smoothstep(pattern_span.x - 0.004, pattern_span.x + 0.004, p.z) * (1.0 - smoothstep(pattern_span.y - 0.004, pattern_span.y + 0.004, p.z));
	if (flank > 1.5) k *= smoothstep(0.1, -0.3, upward);
	else if (flank > 0.0) k *= 1.0 - smoothstep(0.45, 0.8, abs(upward));
	else if (flank < 0.0) k *= smoothstep(0.1, 0.5, upward);
	if (m < 0.35 && (core > 0.0 || ocelli != 0.0)) { float h = heart * k; col = mix(col, second, h); k *= 1.0 - h; }
	if (rings > 0.0) { float tail = smoothstep(0.30, 0.34, p.z); k = mix(k, smoothstep(0.35, 0.55, sin(p.z * 95.0 + own.x * 6.0) * 0.5 + 0.5), tail); }
	if (m < 0.35) col = mix(col, mark, k * amount);
	col = mix(col, mark, COLOR.g * 0.85 * (1.0 - step(0.35, m)));
	col = mix(col, painted.rgb, painted.a);
	float grainy = noise(p * 260.0 + seed);
	col *= 0.80 + 0.40 * grainy;
	col *= 0.86 + 0.28 * own.y;
	col = mix(col, col * vec3(1.14, 0.97, 0.80), own.z);
	col = mix(col, vec3(0.13, 0.085, 0.05), min(own.w, 1.0) * smoothstep(0.5, 0.9, COLOR.g + low * 0.4) * 0.5);
	col = mix(col, vec3(0.10, 0.075, 0.045), clamp(own.w - 1.0, 0.0, 1.0) * 0.75);      // the dead turn to soil
	float rough = mix(0.86, 0.32, wetlook);
	float spec = mix(0.25, 0.55, wetlook);
	NORMAL = normalize(NORMAL);
	if (scales > 0.0 && m < 0.35) {
		vec3 c;
		if (rows > 0.0) {      // across the back by x, down the sides by y; every second row lies between two others
			vec2 q = vec2(abs(upward) < 0.6 ? p.y : p.x, p.z) / scales;
			if (p.z < bare) c = vec3(0.0, 1.0, 0.5);        // the head is smooth
			else if (rows < 1.5) { vec2 f = abs(fract(q) - 0.5); c = vec3(0.0, (0.5 - max(f.x, f.y)) * 1.6, h3(vec3(floor(q), 3.0)).x); }
			else {      // round scales, each lying over the one behind it
				c = vec3(0.0, 0.0, 0.5);
				float first = floor(q.y * 2.0) - 1.0;
				for (int i = 0; i < 3; i++) {
					float row = first + float(i);
					float across = q.x + 0.5 * mod(row, 2.0);
					float d = length(vec2(fract(across) - 0.5, (q.y * 2.0 - row) * 0.5));
					if (d < 0.62) { c = vec3(0.0, (0.62 - d) * 1.1, h3(vec3(floor(across), row, 3.0)).x); break; }
				}
			}
		} else c = cells(p / scales);
		float e = smoothstep(0.02, 0.20, c.y - c.x);
		if (rows > 1.5 && pattern == 7) col = mix(col, mark, (1.0 - smoothstep(0.1, 0.34, c.y)) * amount * smoothstep(pattern_span.x - scales * 4.0, pattern_span.x + scales * 6.0, p.z));   // the net lies on the edges of the scales
		col *= mix(0.45, 1.0 + (c.z - 0.5) * 0.35, e);
		rough = mix(0.8, 0.42, e);
	}
	if (m > 0.12 && m <= 0.37) { col = mix(col, skin * (0.8 + 0.4 * grainy), smoothstep(0.12, 0.22, m)); rough = 0.38; }
	if (m > 0.37 && m <= 0.62) {
		float plates = 0.0;
		vec3 c = cells(p / 0.055 + 2.0);
		if (scales > 0.0) plates = smoothstep(0.03, 0.12, c.y - c.x);
		col = mix(horn, horn * mix(0.45, 1.25, plates), step(0.0001, scales)) * (0.75 + 0.5 * noise(p * 60.0 + seed));
		if (zone_count > 0) { vec4 z = zoned(p, 1.0, (wob - 0.5) * 0.1); col = mix(col, z.rgb * (0.85 + 0.3 * noise(p * 60.0 + seed)), z.a); }
		if (m > 0.55) {      // a plate of a tortoise shell: A runs from its edge to the middle, G lies on the seams
			col = horn * (0.80 + 0.4 * noise(p * 60.0 + seed)) * (1.0 + 0.10 * sin(COLOR.a * 42.0));      // rings of growth
			col = mix(col, second * (0.85 + 0.3 * grainy), smoothstep(0.42, 0.78, COLOR.a + (wob - 0.5) * 0.2));
			col *= 1.0 - 0.65 * COLOR.g;
		}
		rough = 0.45;
	}
	if (m > 0.62 && m < 0.9) {   // wings, fins and tail feathers: R runs along the edge, A across
		col = mix(back, second, smoothstep(0.35, 0.65, COLOR.r + (wob - 0.5) * 0.2));
		col = mix(col, mark, smoothstep(0.80, 0.92, COLOR.r) * 0.8 + COLOR.g * 0.8);
		if (zone_count > 0) { vec4 z = zoned(p, 2.0, (wob - 0.5) * 0.1); col = mix(col, z.rgb, z.a); }
		float quill = abs(fract(COLOR.a * 14.0) - 0.5);
		if (feather > 0.0) col *= 0.72 + 0.5 * smoothstep(0.02, 0.16, quill);
		col *= 0.88 + 0.24 * grainy;
		rough = 0.6;
		BACKLIGHT = col * 0.35;
	}
	if (m >= 0.9) {
		float look = COLOR.r;
		float iris_edge = smoothstep(0.80, 0.83, look);
		float pupil = smoothstep(0.945, 0.96, look - slit * abs(fract(COLOR.g) - 0.5) * 0.02);
		col = mix(vec3(0.05, 0.035, 0.03), iris * (0.7 + 0.6 * smoothstep(0.83, 0.95, look)), iris_edge);
		col = mix(col, vec3(0.004), pupil);
		rough = 0.06; spec = 0.7;
	}
	ALBEDO = col * mix(0.55, 1.0, layer > 0.0 ? layer : (fur > 0.0 && m < 0.1 && fl > 0.12 ? 0.35 : 1.0));
	ROUGHNESS = rough;
	SPECULAR = spec;
	if (fur > 0.0 && m < 0.1) { RIM = 0.25; RIM_TINT = 0.7; }
}

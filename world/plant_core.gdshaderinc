// One set of rules for every leaf, near or far. INSTANCE/UV2 data make each plant its own:
// own.x = age (yellowing), y = damage (insect holes), z = random phase, w = tint
// NEAR = single plants close to the eye; FAR = many plants melted into one mesh; CANOPY = treetops;
// PAINTED = colour comes from the model, not from a photograph
render_mode cull_disabled, diffuse_burley, world_vertex_coords;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float height_m = 0.6;
uniform float shine = 0.0;
uniform bool portrait = false;     // held still in the guide, out of reach of the player
uniform vec3 guide_tint = vec3(0.5);  // instance colour in the guide
uniform float wanted = 0.0;         // 1: you can eat this, and its edges are drawn bright (see Outlines)
global uniform vec4 wind;
global uniform vec4 near_life;      // where single plants replace the melted ones: place, radius
global uniform vec4 canopy_light;
global uniform vec4 own_eye;        // where you see from, and how high above the ground
global uniform float clear_near;    // leaves closer than this to the eye thin out
global uniform float wetness;
#ifndef PAINTED
uniform sampler2D tex : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
#ifndef FAR
uniform sampler2D nor : hint_normal, repeat_disable, filter_linear_mipmap_anisotropic;
#endif
#endif
varying vec4 own;
varying float up01;
varying float gleam;
varying vec3 paint;
void vertex() {
#ifdef FAR
	vec3 at = (MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz;
	float hm = CUSTOM0.w;
	own = vec4(floor(UV2.x / 256.0), mod(UV2.x, 256.0), floor(UV2.y / 256.0), mod(UV2.y, 256.0)) / 255.0;
	gleam = 1.0 - COLOR.a;
#else
	vec3 at = MODEL_MATRIX[3].xyz;
	float hm = height_m * length(MODEL_MATRIX[1].xyz);
	own = portrait ? vec4(0.0, 0.0, 0.4, 0.5) : INSTANCE_CUSTOM;
	gleam = shine;
#endif
#ifdef PAINTED
	// A baked mesh has no instance tint. Match the near mesh and the guide.
	vec3 pigment = COLOR.rgb;
#ifdef FAR
#ifndef CANOPY
	pigment *= 0.5;
#endif
#else
	pigment *= portrait ? guide_tint : vec3(0.5);
#endif
	paint = min(pigment * 1.6, vec3(0.85));
	if (OUTPUT_IS_SRGB) {
		vec3 srgb = mix(12.92 * paint, 1.055 * pow(paint, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), paint));
		paint = mix(paint, srgb, 0.72);
	}
#else
	paint = COLOR.rgb * 2.0;
#ifndef FAR
	if (portrait) paint *= guide_tint;
#endif
#endif
	vec3 rel = VERTEX - at;
#ifdef CANOPY
	// follow the trunk, which bends by the same rule (see trunk.gdshader and World.bend)
	float s = own.z * 91.0;
	float hh = max(rel.y, 0.0);
	rel.x += (sin(hh * 0.21 + s) - sin(s)) * 0.35 * own.y;
	rel.z += (cos(hh * 0.17 + s * 1.3) - cos(s * 1.3)) * 0.35 * own.y;
	float ph = own.z * 6.283 + dot(rel, vec3(3.1, 1.7, 2.3)) * 0.35;
	float t = TIME * 0.9;
	float amount = portrait ? 0.0 : 0.06;
	up01 = 1.0;
#else
	float h = clamp(rel.y / hm, 0.0, 1.5);
	up01 = h;
	if (portrait) h = 0.0;
#ifdef PAINTED
	// Rigid fruit and bracket fungi use U in 6..7. Their points of
	// attachment must not wave in the wind or follow the camera.
	if (UV.x >= 6.0 && UV.x <= 7.0) h = 0.0;
#endif
	// every plant leans and droops its own way
	rel.xz += vec2(sin(own.z * 40.0), cos(own.z * 57.0)) * 0.20 * h * h * hm;
	rel.y -= own.y * h * h * hm * 0.16;
	float ph = own.z * 6.283 + dot(rel, vec3(3.1, 1.7, 2.3)) * 0.8;
	float t = TIME * 1.6;
	float amount = (0.018 + 0.03 * hm) * h;
#endif
	rel += vec3(sin(t + ph) + 0.5 * sin(t * 2.3 + ph * 1.7), 0.35 * sin(t * 1.3 + ph), cos(t * 0.9 + ph * 1.3)) * wind.z * amount;
#if defined(FAR) && !defined(CANOPY)
	if (distance(at, near_life.xyz) < near_life.w) rel = vec3(0.0);   // the close version stands here now
#endif
	VERTEX = at + rel;
#if !defined(FAR) && !defined(CANOPY)
	if (!portrait) {
		// Bend from the foot. A common pressure for the whole clump keeps a
		// blade continuous even when one side is much closer to the camera.
		vec2 back = at.xz - CAMERA_POSITION_WORLD.xz;
		float room = max(clear_near * 5.0, 0.001);
		float span = room + min(hm * 0.45, room);
		float press = 1.0 - smoothstep(room * 0.24, span, length(back));
		float low = 1.0 - smoothstep(own_eye.w * 1.45, own_eye.w * 2.5 + 0.03, hm);
		vec2 away = back / max(length(back), 0.08 * room);
		float bend = press * smoothstep(0.0, 0.88, h);
		VERTEX.xz += away * bend * min(hm * 0.62, room * 0.8);
		VERTEX.y -= max(rel.y, 0.0) * low * press * 0.72;
		// Long overhanging leaves still clear the eye, without a hard height cut.
		float touch = 1.0 - smoothstep(clear_near, room, distance(VERTEX, CAMERA_POSITION_WORLD));
		VERTEX.y += (1.0 - low) * touch * room * 0.46 * smoothstep(0.0, 0.5, h);
	}
#endif
}
// an even scatter of thresholds, so near leaves thin out instead of blinking away
float scatter(vec2 p) { return fract(52.9829189 * fract(dot(floor(p), vec2(0.06711056, 0.00583715)))); }
void fragment() {
	vec3 col; float a = 1.0;
	vec2 on_leaf = UV;
#ifdef PAINTED
	// a blade is much longer than wide: without this its freckles turn into long threads, like cloth
	if (UV.x > 18.0) on_leaf = vec2((UV.x - 20.0) * 0.32, UV.y * 0.95 - abs(UV.x - 20.0) * 0.11);
#endif
	float g = texture(grain, on_leaf * 2.3 + own.z * 7.0).r;
#ifdef PAINTED
	col = paint * (0.76 + 0.48 * g);
#ifndef FAR
	if (UV.x >= 17.0 && UV.x <= 18.0) {
		// Stalks have a fibrous skin and a shaded base under the crown.
		float fibres = texture(grain, vec2((UV.x - 17.0) * 3.0, UV.y * 0.22 + own.z)).r;
		col *= (0.81 + 0.42 * fibres) * mix(0.71, 1.0, smoothstep(0.0, 0.15, up01));
	} else if (UV.x >= 14.0 && UV.x <= 15.0) {
		// Bark ridges on the small trunks in the understorey.
		float fibres = texture(grain, UV * vec2(8.0, 2.0)).r;
		col *= vec3(0.85, 0.65, 0.57) * (0.55 + 0.8 * fibres);
	} else if (UV.x > 18.0) {      // the blade of a leaf: a pale rib and side veins that lean forward
		float across = abs(UV.x - 20.0);
		float rib = 1.0 - smoothstep(0.02, 0.07, across);
		float w = (UV.y * 13.0 - across * 1.5);
		float vein = smoothstep(0.86, 1.0, cos(w * 6.283)) * (1.0 - across * 0.7);
		float swell = 0.5 + 0.5 * cos(w * 6.283 + 3.14);
		col = paint * (0.70 + 0.35 * g + 0.22 * swell);
		col = mix(col, col * vec3(1.9, 1.6, 1.7) + 0.01, max(rib * 0.8, vein * 0.4));
	}
#endif
#else
	vec4 c = texture(tex, UV);
	col = c.rgb * paint;
	a = c.a;
#endif
	float blend = scatter(FRAGCOORD.xy);
#if !defined(FAR) && !defined(CANOPY)
	// A long triangle can cross the lens even if all its vertices miss it.
	if (!portrait && dot(VERTEX, VERTEX) < clear_near * clear_near * (0.3 + blend)) discard;
#endif
#ifdef CANOPY
	vec3 flat_n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float side_on = abs(dot(flat_n, normalize(VERTEX)));
	if (side_on < 0.10 + 0.16 * blend) discard;      // a twig seen from its edge is only a line
#ifndef PAINTED
	vec2 px = fwidth(UV) * 2048.0;
	a *= 1.0 + 0.22 * max(0.0, log2(max(px.x, px.y)));   // far leaves keep their cover
	// At guide size, whole sprays fit in a few pixels. Keep fine leaves in the mipmaps.
	if (a < (portrait ? 0.18 : 0.40)) discard;
#endif
	col *= mix(vec3(0.86, 1.0, 0.84), vec3(1.14, 1.05, 0.88), own.w) * (0.86 + 0.28 * fract(own.z * 13.7));
	vec3 through = vec3(1.15, 1.35, 0.45);
#else
	// few plants are eaten, and those only here and there
	float eaten = max(0.0, own.y - 0.30);
#ifdef PAINTED
	// Only the leaf blade can be chewed through. A missing piece of a
	// narrow stem or petiole would leave its entire crown in the air.
	if (UV.x <= 18.0) eaten = 0.0;
#endif
	float bite = texture(grain, on_leaf * 5.3 + own.z * 3.0).r;
	float hole = smoothstep(0.90 - eaten * 0.30, 0.91 - eaten * 0.30, bite) * step(0.001, eaten);
	float rim = smoothstep(0.86 - eaten * 0.30, 0.90 - eaten * 0.30, bite) * step(0.001, eaten);
	vec3 fresh = col * mix(vec3(0.84, 1.0, 0.82), vec3(1.10, 1.05, 0.88), own.w);
	vec3 old = vec3(dot(col, vec3(0.4, 0.5, 0.1))) * vec3(1.45, 1.10, 0.45);
	col = mix(fresh, old, clamp(own.x * smoothstep(0.45, 0.80, g + own.x * 0.4 - 0.1) * 1.2, 0.0, 0.8));
	col = mix(col, vec3(0.22, 0.14, 0.06), rim * 0.7);
	col *= 0.84 + 0.32 * fract(own.z * 13.7);
	a *= 1.0 - hole;
	if (a < 0.42) discard;
	vec3 through = vec3(0.80, 0.98, 0.32);
#endif
	if (portrait) {
		// Give pale caps and stems a rounded outline even in the guide's fill light.
		col *= 0.62 + 0.38 * abs(dot(NORMAL, VIEW));
	}
	if (!FRONT_FACING) col = mix(col, vec3(dot(col, vec3(0.35, 0.5, 0.15))) * vec3(1.02, 1.18, 0.72), 0.35) * 1.18;   // the underside of a leaf is paler and dull
	ALBEDO = col;
#if !defined(FAR) && !defined(PAINTED)
	NORMAL_MAP = texture(nor, UV).rgb;
#endif
	ROUGHNESS = mix(FRONT_FACING ? 0.58 : 0.85, 0.30, wetness * float(FRONT_FACING));
	SPECULAR = 0.35;
#if defined(PAINTED) && !defined(FAR) && !defined(CANOPY)
	// Solid stems transmit far less light than a thin leaf.
	if (UV.x >= 17.0 && UV.x <= 18.0) through *= 0.51;
#endif
	BACKLIGHT = col * through;
	// light from the whole sky comes through leaves as well, so shade below them is green, never black
	EMISSION = col * gleam + col * through * canopy_light.rgb * (FRONT_FACING ? 0.14 : 0.30);
	AO = mix(0.62, 1.0, clamp(up01 * 1.5 + 0.1, 0.0, 1.0));
	AO_LIGHT_AFFECT = 0.15;
#if !defined(FAR) && !defined(CANOPY)
	if (wanted > 0.5) {
		float line;
#ifdef PAINTED
		float across = abs(UV.x - 20.0);
		if (UV.x > 18.0) line = smoothstep(0.98 - max(fwidth(across) * 2.2, 0.03), 1.0, across);
		else line = smoothstep(0.62, 0.86, 1.0 - abs(dot(NORMAL, VIEW)));
#else
		line = 1.0 - smoothstep(0.42, 0.42 + max(fwidth(a) * 1.6, 0.12), a);
#endif
		vec3 lime = wanted > 1.5 && length(VERTEX) < 14.0 ? vec3(1.0, 0.72, 0.08) : vec3(0.45, 1.0, 0.16);
		EMISSION = mix(EMISSION, lime * 0.9, line);
		ALBEDO = mix(ALBEDO, lime * 0.3, line);
	}
#endif
}

shader_type spatial;
render_mode cull_disabled;
// crumbs of soil, small stones, sticks and moss: rough stuff seen from very near
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D sediment : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool moss = false;
uniform bool bark = false;
global uniform float wetness;
global uniform vec4 canopy_light;
global uniform vec4 own_eye;        // where you see from, and how high above the ground
varying vec3 lp;
varying vec3 tint;
void vertex() {
	// Wrap the grain over the rounded shoulder of the stone. Stretch
	// the fibres along the twig instead of across its diameter.
	lp = VERTEX * 0.45;
	if (bark) lp = VERTEX * vec3(1.75, 0.18, 1.75);
	else if (!moss) lp = vec3(VERTEX.xz * (0.81 - VERTEX.y), 0.0);
	lp += vec3(fract(float(INSTANCE_ID) * 0.173));
	tint = COLOR.rgb;
	// what lies on the ground is pressed flat before your eyes, so it is never a wall and never full of holes
	// Under the frog, yield to its body. Compress whole tufts about their roots
	// rather than turning the tips into a solid plane across the camera.
	if (moss && VERTEX.y > 0.0) {
		float d = distance(MODEL_MATRIX[3].xz, own_eye.xz);
		VERTEX.y *= mix(0.16, 1.0, smoothstep(0.015, 0.045, d));
	}
	float high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	vec2 off = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - own_eye.xz;
	float top = own_eye.y - own_eye.w * 0.55 + max(0.0, length(off) - own_eye.w * 1.5) * 0.5;
	if (high > top) VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(0.0, top - high, 0.0);
}
void fragment() {
	float a = texture(grain, lp.xy + lp.z * vec2(-0.6, 0.8)).r;
	float b = texture(grain, (lp.zx + lp.y * vec2(0.72, 0.46)) * 6.0).r;
	vec3 col = tint * (0.28 + 0.80 * a + 0.65 * b);
	if (!moss) {
		vec2 detail = bark ? lp.xy * vec2(6.0, 2.0) + lp.z : lp.xy * 3.0;
		col *= 0.42 + 1.16 * texture(sediment, detail).g;
	}
	ALBEDO = col * mix(1.0, 0.75, wetness);
	ROUGHNESS = mix(0.95, 0.55, wetness * a);
	SPECULAR = mix(0.17, 0.29, wetness);
	if (!FRONT_FACING) NORMAL = -NORMAL;      // both sides of a thin shoot see the same sky
	EMISSION = ALBEDO * canopy_light.rgb * 0.54;
	BACKLIGHT = col * 0.5;
}

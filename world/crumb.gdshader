shader_type spatial;
render_mode cull_disabled;
// crumbs of soil, small stones, sticks and moss: rough stuff seen from very near
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool moss = false;
global uniform float wetness;
global uniform vec4 canopy_light;
global uniform vec4 own_eye;        // where you see from, and how high above the ground
varying vec3 lp;
varying vec3 tint;
void vertex() { lp = VERTEX * 0.45 + vec3(float(INSTANCE_ID) * 0.173); tint = COLOR.rgb;
	// what lies on the ground is pressed flat before your eyes, so it is never a wall and never full of holes
	// Under the frog, yield to its body. Compress whole tufts about their roots
	// rather than turning the tips into a solid plane across the camera.
	if (moss && VERTEX.y > 0.0) {
		float d = distance(MODEL_MATRIX[3].xz, own_eye.xz);
		VERTEX.y *= mix(0.22, 1.0, smoothstep(0.020, 0.048, d));
	}
	float high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	vec2 off = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz - own_eye.xz;
	float top = own_eye.y - own_eye.w * 0.55 + max(0.0, length(off) - own_eye.w * 1.5) * 0.5;
	if (high > top) VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(0.0, top - high, 0.0);
}
void fragment() {
	float a = texture(grain, lp.xy + lp.z * 0.7).r;
	float b = texture(grain, lp.zy * 4.1 + lp.x).r;
	vec3 col = tint * (0.35 + 0.8 * a + 0.55 * b);
	ALBEDO = col * mix(1.0, 0.75, wetness);
	ROUGHNESS = mix(0.95, 0.55, wetness * a);
	SPECULAR = 0.3;
	if (!FRONT_FACING) NORMAL = -NORMAL;      // both sides of a thin shoot see the same sky
	EMISSION = col * canopy_light.rgb * 0.42;
	BACKLIGHT = col * 0.5;
}

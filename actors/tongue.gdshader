shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// One mesh for every length: z runs from the mouth (0) to the tip (1). It leaves the mouth broad and soft,
// gets thin in the middle and ends in a sticky pad. All sizes in metres.
uniform float length_m = 0.05;
uniform float wide = 0.004;
uniform float bend = 0.0;      // how far the middle sags or arches
uniform float whip = 0.0;      // a wave that runs along it when it comes back
uniform float press = 0.0;    // the pad spreads as it sticks to prey
varying float along;
varying vec3 at;
void vertex() {
	float z = VERTEX.z; along = z;
	float r = mix(1.0, 0.42, smoothstep(0.0, 0.55, z)) + 0.75 * smoothstep(0.80, 0.93, z) * (1.0 - smoothstep(0.985, 1.0, z) * 0.9);
	vec2 q = VERTEX.xy * wide * r; q.y *= mix(0.45, 0.62, z);
	float contact = press * smoothstep(0.77, 0.95, z);
	q *= vec2(1.0 + 0.48 * contact, 1.0 - 0.34 * contact);
	float s = sin(z * PI);
	at = VERTEX;
	VERTEX = vec3(q.x + whip * s * sin(z * 9.0) * wide, q.y + bend * s + whip * s * cos(z * 7.0) * wide, -z * length_m);
	NORMAL = normalize(vec3(NORMAL.xy, 0.15 * (z - 0.5)));
}
void fragment() {
	float groove = (1.0 - smoothstep(0.0, 0.25, abs(at.x))) * step(0.0, at.y);
	float bumps = sin(at.x * 23.0 + along * 90.0) * sin(along * 140.0 - at.x * 9.0);
	vec3 pink = mix(vec3(0.34, 0.085, 0.085), vec3(0.62, 0.30, 0.28), along);
	ALBEDO = pink * (1.0 - groove * 0.22 + bumps * 0.05);
	ROUGHNESS = 0.13 + 0.10 * bumps;
	SPECULAR = 0.9;
	// thin wet flesh lets some light through
	EMISSION = pink * 0.03;
	NORMAL = normalize(NORMAL + vec3(bumps * 0.12, bumps * 0.08, 0.0));
}

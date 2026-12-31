shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Each limb, its joints, and its hairs carry one common hinge in UV and UV2.
// The rest of the mesh (including cargo) is fixed to the thorax.
uniform bool controlled = false;
uniform bool forest_trail = false;
uniform float stride = 0.0;
uniform float walk_phase = 0.0;
uniform float lift = 0.0;
uniform float clock_s = 0.0;
uniform float gloss = 0.46;
uniform float metal = 0.0;
uniform bool flying_species = false;
uniform float stroke = 0.64;
global uniform vec4 canopy_light;
varying vec3 pigment;
varying vec3 shell_pos;

mat2 hinge(float a) {
	float s = sin(a);
	float c = cos(a);
	return mat2(vec2(c,s),vec2(-s,c));
}

void vertex() {
	shell_pos = VERTEX;
	pigment = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		pigment = mix(pigment / 12.92, pow((pigment + 0.055) / 1.055,vec3(2.4)), step(vec3(0.04045),pigment));
	}
	float part = abs(UV2.y);
	if (part > 0.5) {
		vec3 origin = vec3(UV, UV2.x);
		float side = sign(origin.x);
		vec3 p = VERTEX - origin;
		float t = controlled ? clock_s : TIME + float(INSTANCE_ID) * 1.37;
		float air = controlled ? lift : float(flying_species);
		if (part < 1.5) {
			// The two tripods alternate. Feet on the recovery stroke lift clear.
			float phase = controlled ? walk_phase : t*13.0;
			float rate = controlled ? stride : 0.61;
			float half_step = sign(UV2.y);
			float stance = half_step * sin(phase);
			mat2 yaw = hinge(side * half_step * cos(phase) * rate * 0.31);
			mat2 raise = hinge(side * (max(0.0, stance) * 0.21 * rate + air * 0.23));
			p.xz = yaw * p.xz;
			p.xy = raise * p.xy;
			NORMAL.xz = yaw * NORMAL.xz;
			NORMAL.xy = raise * NORMAL.xy;
		} else if (part < 2.5) {
			// The two antennae probe independently, even during a pause.
			mat2 probe = hinge(side * (sin(t*5.4+side)*0.16 + sin(t*11.5)*0.055));
			p.xz = probe * p.xz;
			NORMAL.xz = probe * NORMAL.xz;
		} else {
			// Membranes and their veins follow the same wing root.
			mat2 open_wing = hinge(-side * air * 0.54);
			mat2 beat = hinge(side * air * (0.10 + stroke * sin(t * 56.0 + (part-3.0)*0.48)));
			p.xz = open_wing * p.xz;
			p.xy = beat * p.xy;
			NORMAL.xz = open_wing * NORMAL.xz;
			NORMAL.xy = beat * NORMAL.xy;
		}
		VERTEX = origin + p;
	}
}

void fragment() {
	// Narrow iridescent edges, a softer underside and very fine shell grain.
	float edge = 1.0 - abs(dot(NORMAL, VIEW));
	vec3 cell = floor(shell_pos * (forest_trail ? 310.0 : 130.0));
	float grain = fract(dot(fract(cell * vec3(0.113,0.253,0.271)), cell.yzx + 0.19));
	float shade = mix(0.79, 1.0, smoothstep(0.0, 0.21, shell_pos.y));
	ALBEDO = pigment * shade * (0.93 + grain * 0.12) + metal * edge * edge * vec3(0.02,0.11,0.16);
	METALLIC = metal;
	ROUGHNESS = gloss;
	EMISSION = pigment * canopy_light.rgb * 0.11;
	if (forest_trail) {
		// At ant height even the head of a passing worker fills the view.
		// Sky reflection falls away under the shell, where the soil blocks it.
		float close = 1.0 - smoothstep(0.10, 0.36, length(VERTEX));
		vec3 sky = normalize(mat3(VIEW_MATRIX) * vec3(0.36, 0.86, -0.27));
		float up = 0.5 + 0.5 * dot(NORMAL, sky);
		float reflected = max(0.0, dot(reflect(-VIEW, NORMAL), sky));
		float gloss_patch = pow(reflected, 8.0) * 0.10 + pow(reflected, 40.0) * 0.16;
		ALBEDO *= mix(1.0, 0.34 + 0.66 * up * up, close);
		EMISSION += canopy_light.rgb * gloss_patch * close;
	}
}

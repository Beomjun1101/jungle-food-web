shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// One shader for every leaf. INSTANCE_CUSTOM makes each plant its own:
// x = age (yellowing), y = damage (insect holes), z = random phase, w = tint
uniform sampler2D tex : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float height_m = 0.6;
uniform float glow_through = 1.0;
uniform float rough = 0.55;
uniform float cut = 0.42;
uniform bool canopy = false;
uniform float gain = 1.0;
uniform vec3 tone = vec3(1.0);     // the species' own shade
uniform bool painted = false;      // colour comes from the model, not a photograph
uniform float shine = 0.0;
global uniform vec4 wind;
varying vec4 own;
varying vec3 local;
void vertex() {
	own = INSTANCE_CUSTOM;
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = canopy ? 1.0 : clamp(VERTEX.y / height_m, 0.0, 1.5);
	float ph = own.z * 6.283 + dot(VERTEX, vec3(3.1, 1.7, 2.3)) * (canopy ? 0.35 : 0.8);
	// every plant leans and droops its own way
	if (!canopy) {
		vec2 lean = vec2(sin(own.z * 40.0), cos(own.z * 57.0)) * 0.22;
		VERTEX.xz += lean * h * h * height_m;
		VERTEX.y -= own.y * h * h * height_m * 0.18;
		VERTEX *= 1.0 + 0.10 * sin(VERTEX.x * 7.0 + own.z * 31.0);
	}
	else {
		// follow the trunk, which bends by the same rule (see trunk.gdshader)
		float s = own.z * 91.0;
		float hh = max(VERTEX.y, 0.0);
		VERTEX.x += (sin(hh * 0.21 + s) - sin(s)) * 0.35 * own.y;
		VERTEX.z += (cos(hh * 0.17 + s * 1.3) - cos(s * 1.3)) * 0.35 * own.y;
	}
	float t = TIME * (canopy ? 0.9 : 1.6);
	vec3 sway = vec3(sin(t + ph) + 0.5 * sin(t * 2.3 + ph * 1.7), 0.35 * sin(t * 1.3 + ph), cos(t * 0.9 + ph * 1.3));
	VERTEX += sway * wind.z * h * (canopy ? 0.10 : 0.018 + 0.03 * height_m);
	local = VERTEX;
	if (painted) {
		vec3 side = abs(NORMAL.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);   // this model has no tangents, and browser graphics would paint it black
		TANGENT = normalize(cross(NORMAL, side));
		BINORMAL = cross(NORMAL, TANGENT);
	}
}
void fragment() {
	vec4 c = painted ? vec4(COLOR.rgb * (0.72 + 0.56 * texture(grain, UV * 3.0 + own.z).r), 1.0) : texture(tex, UV) * vec4(tone, 1.0);
	float g = texture(grain, UV * 2.3 + own.z * 7.0).r;
	float hole = smoothstep(0.80 - own.y * 0.32, 0.84 - own.y * 0.32, g);
	vec3 fresh = c.rgb * mix(vec3(0.82, 1.0, 0.80), vec3(1.12, 1.06, 0.86), own.w);
	vec3 old = vec3(dot(c.rgb, vec3(0.4, 0.5, 0.1))) * vec3(1.35, 1.05, 0.42);
	float edge = smoothstep(0.35, 0.75, g + own.x * 0.5 - 0.15);
	vec3 col = mix(fresh, old, clamp(own.x * edge * 1.3, 0.0, 0.85));
	col = mix(col, vec3(0.16, 0.10, 0.05), smoothstep(0.70 - own.y * 0.32, 0.80 - own.y * 0.32, g) * 0.7);
	col *= gain;
	ALBEDO = col * (0.8 + 0.35 * fract(own.z * 13.7));
	ALPHA = c.a * (1.0 - hole * step(0.01, own.y) * float(!canopy));
	ALPHA_SCISSOR_THRESHOLD = cut;
	NORMAL_MAP = painted ? vec3(0.5, 0.5, 1.0) : texture(nor, UV).rgb;
	EMISSION = col * shine;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	BACKLIGHT = col * (painted ? vec3(0.55) : vec3(1.1, 1.35, 0.35)) * glow_through;
	AO = canopy ? 1.0 : mix(0.45, 1.0, clamp(local.y / height_m * 1.6 + 0.15, 0.0, 1.0));
	AO_LIGHT_AFFECT = 0.35;
}

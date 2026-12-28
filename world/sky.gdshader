shader_type sky;
uniform vec3 top : source_color = vec3(0.3, 0.5, 0.75);
uniform vec3 low : source_color = vec3(0.7, 0.78, 0.7);
uniform float stars = 0.0;
uniform float cloud = 0.4;
uniform float glow = 0.0;       // the band of light where the sun is just below the edge
uniform vec3 river : source_color = vec3(0.0);   // the colour of the water, for eyes under it
uniform float under = 0.0;
uniform vec4 haze : source_color = vec4(0.0);       // the colour of the mist between the trees, and how much of it hides the low sky
uniform float thickness = 0.0;    // thick mist hides the sky higher up
uniform vec2 drift = vec2(0.4, 0.1);
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float puffs(vec2 p) { return noise(p) * 0.53 + noise(p * 2.1 + 7.0) * 0.27 + noise(p * 4.3 + 3.0) * 0.13 + noise(p * 8.9) * 0.07; }
void sky() {
	float y = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 c = mix(low, top, pow(y, 0.55));
	vec3 lit = vec3(0.0);
	float d = 0.0;
	if (LIGHT0_ENABLED) {
		d = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		lit = LIGHT0_COLOR;
		c += lit * (pow(d, mix(900.0, 3500.0, stars)) * 3.0 * (1.0 - cloud) + pow(d, 24.0) * 0.12);
	}
	c += low * glow * exp(-y * 5.0) * 0.5;
	vec3 cell = floor(EYEDIR * 180.0);
	float s = step(0.9972, h(cell)) * smoothstep(0.7, 0.1, length(fract(EYEDIR * 180.0) - 0.5));
	c += s * stars * smoothstep(0.0, 0.3, y);
	vec2 p = EYEDIR.xz / (y + 0.18) * 1.3 + drift * TIME * 0.012;
	float n = puffs(p);
	float have = smoothstep(0.78 - cloud * 0.72, 1.0 - cloud * 0.62, n + 0.12);
	float thick = smoothstep(0.35, 0.95, n) * (0.35 + 0.65 * cloud);
	vec3 white = mix(low, top, 0.25) * 1.15 + lit * (0.10 + 0.25 * pow(d, 8.0)) * (1.0 - cloud * 0.8);
	c = mix(c, white * (1.0 - 0.55 * thick), have * smoothstep(0.0, 0.12, y + 0.04) * 0.92);
	// the forest never ends: beyond what is drawn stands a far wall of trees in the haze
	float turn = atan(EYEDIR.x, EYEDIR.z);
	float wall = 0.030 + 0.020 * noise(vec2(turn * 9.0, 1.0)) + 0.012 * noise(vec2(turn * 41.0, 5.0)) + 0.005 * noise(vec2(turn * 160.0, 9.0));
	vec3 trees = mix(vec3(dot(low, vec3(0.3, 0.5, 0.2))) * vec3(0.30, 0.40, 0.30), low, 0.42);
	c = mix(c, trees, smoothstep(wall + 0.004, wall - 0.002, EYEDIR.y));
	c = mix(c, haze.rgb, haze.a * exp(-y * mix(4.5, 0.9, thickness)));
	// under water: light comes from above and is lost below
	if (under > 0.5) c = river * mix(1.0, EYEDIR.y > 0.0 ? 1.7 : 0.30, pow(abs(EYEDIR.y), 0.8));
	COLOR = c;
}

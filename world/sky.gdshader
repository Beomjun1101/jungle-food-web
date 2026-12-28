shader_type sky;
uniform vec3 top : source_color = vec3(0.3, 0.5, 0.75);
uniform vec3 low : source_color = vec3(0.7, 0.78, 0.7);
uniform float stars = 0.0;
uniform float cloud = 0.4;
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void sky() {
	float y = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 c = mix(low, top, pow(y, 0.55) * (1.0 - cloud * 0.7));
	if (LIGHT0_ENABLED) {
		float d = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		c += LIGHT0_COLOR * (pow(d, 900.0) * 3.0 + pow(d, 24.0) * 0.12);
	}
	vec3 cell = floor(EYEDIR * 180.0);
	float s = step(0.9972, h(cell)) * smoothstep(0.7, 0.1, length(fract(EYEDIR * 180.0) - 0.5));
	COLOR = c + s * stars * (1.0 - cloud) * smoothstep(0.0, 0.3, y);
}

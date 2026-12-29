shader_type spatial;
render_mode cull_disabled;
// small fish: the wave of the swimming body runs from the head to the tail
uniform vec4 backs[4] : source_color;
uniform vec4 sides[4] : source_color;
uniform vec4 marks[4] : source_color;
uniform float deep[4];
global uniform vec4 canopy_light;
varying flat int look;
varying vec3 own;
void vertex() {
	look = int(INSTANCE_CUSTOM.y + 0.5);
	own = vec3(UV, INSTANCE_CUSTOM.w);
	VERTEX.y *= deep[look] / 0.31;
	float t = UV.x;
	VERTEX.x += sin(INSTANCE_CUSTOM.x - t * 4.5) * INSTANCE_CUSTOM.z * t * t * 2.0;
}
void fragment() {
	float up = own.y;
	vec3 col = mix(sides[look].rgb * 1.05, backs[look].rgb, smoothstep(0.66, 0.90, up));
	col = mix(vec3(0.72, 0.70, 0.62), col, smoothstep(0.08, 0.34, up));
	float stripe = smoothstep(0.10, 0.03, abs(up - 0.56)) * smoothstep(0.12, 0.2, own.x);
	col = mix(col, marks[look].rgb, look == 0 ? smoothstep(0.55, 0.40, up) * smoothstep(0.30, 0.42, own.x) : stripe * 0.75);
	col *= 0.86 + 0.14 * step(0.5, fract(own.x * 34.0 + step(0.5, fract(up * 14.0)) * 0.5));       // scales
	float eye = length((vec2(own.x, up) - vec2(0.115, 0.62)) * vec2(1.0, 0.24));
	if (up < 1.5) { col = mix(vec3(0.80, 0.74, 0.55), col, smoothstep(0.030, 0.036, eye)); col = mix(vec3(0.01), col, smoothstep(0.016, 0.021, eye)); }
	else col = mix(marks[look].rgb, vec3(0.55, 0.55, 0.45), 0.6);
	ALBEDO = col;
	ROUGHNESS = 0.32;
	METALLIC = 0.25;
	EMISSION = col * canopy_light.rgb * 0.45;
	BACKLIGHT = vec3(own.y > 1.5 ? 0.4 : 0.05);
}

shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
// daylight that falls through the moving surface and stands in the muddy water
uniform float room = 9.0;
global uniform vec4 canopy_light;
varying float fade;
varying float own;
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	vec2 to = mod(base.xz + TIME * vec2(0.03, 0.02) - CAMERA_POSITION_WORLD.xz, room) - room * 0.5;
	own = fract(float(INSTANCE_ID) * 0.618);
	vec2 side = normalize(vec2(-to.y, to.x) + 0.0001);
	float down = VERTEX.y;                       // 0 at the surface, -1 at the lower end
	vec3 at = vec3(CAMERA_POSITION_WORLD.x + to.x, 0.0, CAMERA_POSITION_WORLD.z + to.y);
	at.xz += side * VERTEX.x * (0.12 + 0.5 * own) * (1.0 - down * 0.8) + vec2(0.35, 0.18) * down * 3.0;
	at.y = down * (1.8 + 1.8 * own) - 0.02;
	float d = length(to);
	fade = smoothstep(0.6, 1.8, d) * (1.0 - smoothstep(2.6, room * 0.5, d));
	fade *= 0.45 + 0.55 * sin(TIME * (0.5 + own * 0.7) + own * 40.0);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0));
}
void fragment() {
	float edge = smoothstep(0.0, 0.5, UV.x) * smoothstep(1.0, 0.5, UV.x);
	float low = 1.0 - UV.y;
	ALBEDO = vec3(0.80, 0.86, 0.50) * canopy_light.rgb;
	float bright = smoothstep(0.10, 0.45, canopy_light.g);      // none at night
	ALPHA = clamp(fade, 0.0, 1.0) * edge * edge * low * low * smoothstep(0.0, 0.22, UV.y) * bright * 0.75;
}

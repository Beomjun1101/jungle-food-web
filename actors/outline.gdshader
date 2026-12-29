shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, depth_draw_never;
// a thin line round a body: the same shape a few dots larger, seen only where the body does not cover it
uniform vec4 line : source_color = vec4(0.72, 1.0, 0.45, 1.0);
uniform float floor_dots = 0.35;
uniform float dots = 2.6;
uniform float small = 0.0;         // 1 for the smallest animals: the line gets thinner where they look small
void vertex() {
	vec4 at = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	vec2 way = (PROJECTION_MATRIX * vec4(n, 0.0)).xy;
	// one body length in dots on the screen
	float tall = length(MODEL_MATRIX[0].xyz) * PROJECTION_MATRIX[1][1] / max(at.w, 0.001) * VIEWPORT_SIZE.y * 0.5;
	float wide = small > 0.5 ? clamp(tall * 0.014, floor_dots, dots) : dots;
	at.xy += way / max(length(way), 0.0001) * wide * 2.0 / VIEWPORT_SIZE * at.w;
	at.z += small * 0.00002 * at.w;
	POSITION = at;
}
void fragment() { ALBEDO = line.rgb; }

shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, blend_mix, depth_draw_never;
// Dots and bubbles, printed on top of the inked picture.
#include "res://shaders/pop.gdshaderinc"
void fragment() {
	vec4 c = pop(UV, FRAGCOORD.xy, 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))));
	ALBEDO = c.rgb; ALPHA = c.a;
}

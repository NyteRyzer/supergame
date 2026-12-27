shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Solid shapes. They write depth, so the ink pass outlines them like everything else.
#include "res://shaders/pop.gdshaderinc"
void fragment() {
	vec4 c = pop(UV, FRAGCOORD.xy, 0.0);
	if (c.a < 0.5) { discard; }
	ALBEDO = c.rgb;
}

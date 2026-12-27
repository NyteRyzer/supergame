shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
// An afterimage: the figure in one flat ink, its dots shrinking away.
#include "res://shaders/comic.gdshaderinc"
uniform vec4 tint : source_color = vec4(1.0);
uniform float k : hint_range(0.0, 1.0) = 0.0;
void fragment() { ALBEDO = tint.rgb; ALPHA = comic_dots(FRAGCOORD.xy, u_dot * 1.5, (1.0 - k) * 0.95) * step(k, 0.985); }

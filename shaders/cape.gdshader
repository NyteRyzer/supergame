shader_type spatial;
render_mode specular_disabled, cull_disabled;
#include "comic.gdshaderinc"
uniform vec3 outer : source_color = vec3(0.95, 0.44, 0.23);
uniform vec3 inner : source_color = vec3(0.55, 0.20, 0.12);
uniform vec3 trim : source_color = vec3(0.96, 0.9, 0.78);
uniform float glow = 0.0;
void fragment() {
	vec3 c = FRONT_FACING ? inner : outer;
	if (UV.y > 0.0) { c = mix(c, trim, step(UV.y, 1.0) * step(0.90, UV.y) ); }
	NORMAL = FRONT_FACING ? -NORMAL : NORMAL;
	ALBEDO = c;
	EMISSION = c * (glow * 0.8 + u_night * 0.08);
	ROUGHNESS = 1.0;
}
void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * comic_band(dot(NORMAL, LIGHT), ATTENUATION, FRAGCOORD.xy, u_dot) * 0.3183;
}

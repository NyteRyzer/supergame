shader_type spatial;
render_mode specular_disabled, cull_back;
#include "comic.gdshaderinc"
// Textured machines, pushed into the same two-tone comic light as everything else.
uniform sampler2D map : source_color, filter_linear_mipmap;
uniform float flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 c = texture(map, UV).rgb;
	float g = max(max(c.r, c.g), c.b);
	ALBEDO = mix(c, vec3(1.0, 0.98, 0.9), flash);
	EMISSION = c * step(0.85, g) * step(0.35, g - min(min(c.r, c.g), c.b)) * 0.8 + vec3(flash * 0.6);
	ROUGHNESS = 1.0;
}

void light() {
	float b = comic_band(dot(NORMAL, LIGHT), ATTENUATION, FRAGCOORD.xy, u_dot);
	DIFFUSE_LIGHT += LIGHT_COLOR * b * 0.3183;
}

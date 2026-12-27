shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
// Clear ice, printed after the ink pass: flat facets, a hard rim, and slanted shines.
varying vec3 wp;
void vertex() { wp = VERTEX; }
void fragment() {
	vec3 n = normalize(cross(dFdx(wp), dFdy(wp))); float facet = fract(abs(n.x) * 2.3 + abs(n.z) * 1.7);
	float shine = step(fract(wp.y * 0.62 + (abs(n.x) > abs(n.z) ? wp.z : wp.x) * 0.55 + facet), 0.13);
	ALBEDO = mix(facet > 0.5 ? vec3(0.45, 0.78, 0.92) : vec3(0.66, 0.90, 0.98), vec3(1.0), shine); ALPHA = mix(facet > 0.5 ? 0.50 : 0.38, 0.92, shine);
}

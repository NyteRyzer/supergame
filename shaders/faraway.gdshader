shader_type spatial;
render_mode specular_disabled, cull_back, shadows_disabled;
#include "comic.gdshaderinc"
#include "haze.gdshaderinc"
// Trees on the skyline: one flat colour each, folded away wherever the full trees are standing.
uniform float nearest = 200.0;
varying flat vec3 paint;
varying vec3 wp;
void vertex() {
	paint = COLOR.rgb;
	if (distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD) < nearest) { VERTEX = vec3(0.0); }
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	paint = mix(paint, vec3(0.92, 0.95, 1.0), step(0.5, normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y) * step(0.3, u_air.z) * 0.85);
}
void fragment() { ALBEDO = haze(paint, wp, CAMERA_POSITION_WORLD, 1.0); ROUGHNESS = 1.0; }
void light() { DIFFUSE_LIGHT += LIGHT_COLOR * comic_band(dot(NORMAL, LIGHT), 1.0, FRAGCOORD.xy, u_dot) * 0.3183; }

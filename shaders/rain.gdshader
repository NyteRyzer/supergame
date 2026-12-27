shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix, skip_vertex_transform;
// Rain or snow in a box that travels with the camera. Every drop wraps round inside it, so one small set of them is enough anywhere.
global uniform vec3 u_haze;
uniform vec3 box = vec3(34.0, 22.0, 34.0);
uniform vec3 fall = vec3(3.0, -26.0, 1.0);
uniform float amount = 1.0;
uniform float snow = 0.0;
uniform float floor_y = 0.0;
varying float fade;
varying float kind;
varying vec2 q;
void vertex() {
	vec4 r = INSTANCE_CUSTOM; vec3 cam = CAMERA_POSITION_WORLD; q = UV * 2.0 - 1.0; kind = r.w > 0.8 ? 1.0 : 0.0; fade = step(fract(r.w * 7.31), amount);
	vec3 v = snow > 0.5 ? vec3(fall.x * 0.5, -2.6 - r.w * 1.4, fall.z * 0.5) : fall * (0.85 + 0.3 * r.w);
	vec3 p = mod(r.xyz * box + v * TIME - cam, box) + cam - box * 0.5;
	if (snow > 0.5) { p.xz += vec2(sin(TIME * 1.3 + r.x * 40.0), cos(TIME * 1.1 + r.z * 40.0)) * 0.5; }
	if (kind > 0.5 && snow < 0.5) {      // where the drops land: little crowns on the ground
		float t = fract(TIME * 2.6 + r.y); float n = floor(TIME * 2.6 + r.y); vec2 c = fract(r.xz + vec2(n * 0.37, n * 0.61)) * 24.0; c = mod(c - cam.xz, 24.0) + cam.xz - 12.0;
		vec3 at = vec3(c.x, floor_y + 0.06, c.y); vec3 side = normalize(vec3((INV_VIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).x, 0.0, (INV_VIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).z) + 0.0001);
		at += side * q.x * 0.15 * (0.4 + t) + vec3(0.0, 1.0, 0.0) * (q.y + 1.0) * 0.09 * (1.0 - t); fade *= step(cam.y - floor_y, 40.0) * step(t, 0.6); VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	} else {
		vec3 to = normalize(cam - p); vec3 along = snow > 0.5 ? (INV_VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz : normalize(v); vec3 side = normalize(cross(along, to));
		float w = snow > 0.5 ? 0.035 + 0.045 * r.w : 0.011; float l = snow > 0.5 ? w : 0.42 + 0.35 * r.w;
		p += side * q.x * w + along * q.y * l; fade *= step(1.2, distance(p, cam)); VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	}
	if (fade < 0.5) { VERTEX = vec3(0.0, 0.0, 10.0); }
}
void fragment() {
	if (snow > 0.5 && dot(q, q) > 1.0) { discard; }
	if (kind > 0.5 && snow < 0.5 && abs(abs(q.x) - (q.y + 1.0) * 0.5) > 0.22) { discard; }
	ALBEDO = snow > 0.5 ? vec3(1.0) : mix(u_haze, vec3(1.0), 0.6); ALPHA = snow > 0.5 ? 0.95 : 0.55;
}

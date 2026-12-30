shader_type canvas_item;
// A photograph as a newspaper prints it: black dots on cream, with the loud colours left in.
uniform float cell = 3.4;
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float l = dot(t.rgb, vec3(0.30, 0.56, 0.14));
	vec2 px = UV / TEXTURE_PIXEL_SIZE;
	vec2 g = mat2(vec2(0.707, 0.707), vec2(-0.707, 0.707)) * px / cell;
	float d = length(fract(g) - 0.5) * 1.42;
	float aa = 0.18;
	float want = pow(clamp(l * 1.28 + 0.05, 0.0, 1.0), 0.78);
	float dotted = smoothstep(1.0 - want - aa, 1.0 - want + aa, 1.0 - d);
	float v = want > 0.86 ? 1.0 : want < 0.13 ? 0.0 : dotted;
	vec3 ink = mix(vec3(0.13, 0.10, 0.14), vec3(0.965, 0.937, 0.86), v);
	float mx = max(t.r, max(t.g, t.b)); float mn = min(t.r, min(t.g, t.b));
	float loud = smoothstep(0.34, 0.52, mx - mn) * step(t.b, t.r * 0.72);
	COLOR = vec4(mix(ink, mix(t.rgb, ink, 0.22), loud), t.a) * COLOR;
}

shader_type spatial;
render_mode specular_disabled, cull_back;
#include "comic.gdshaderinc"
#include "haze.gdshaderinc"
// Sign lettering, drawn from one texture of distance fields.
// COLOR is the paint, COLOR.a how much it is lit after dark (above .9: neon, always on).
// CUSTOM0: outline colour and second colour as whole numbers (one channel formats read right on every driver), outline width, effect.
// UV2 is the place within the lettering: x along the line, y from the foot (0) to the top (1) of a capital.
uniform sampler2D letters : repeat_disable, filter_linear_mipmap;
const vec2 SHEET = vec2(2048.0, 3072.0);
varying vec3 wp;
varying flat vec4 rim;
varying flat vec4 two;

vec3 unpack(float v) { return vec3(floor(v / 65536.0), floor(mod(v, 65536.0) / 256.0), mod(v, 256.0)) / 255.0; }

void vertex() {
	rim = vec4(unpack(CUSTOM0.x), CUSTOM0.z); two = vec4(unpack(CUSTOM0.y), CUSTOM0.w);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// lean toward the eye without moving on screen, so far signs never flicker into their boards
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); v.xyz *= 0.9985;
	POSITION = PROJECTION_MATRIX * v;
}

// pixels inside the outline of a letter, negative outside
float field(vec2 uv) { return (texture(letters, uv).r * 255.0 - 128.0) / 127.0 * 7.0; }

void fragment() {
	int fx = int(two.a + 0.5);
	vec2 g = fwidth(UV * SHEET); float fw = max(length(g) * 0.6, 0.05);
	float d = field(UV);
	float w = rim.a * 6.0;
	float fill = clamp(d / fw + 0.5, 0.0, 1.0);
	float cov = clamp((d + w) / fw + 0.5, 0.0, 1.0);
	vec3 body = COLOR.rgb;
	float lamp = COLOR.a > 0.9 ? mix(0.6, 1.0, u_night) : COLOR.a * u_night;
	float y = UV2.y;
	if (fx == 3) {         // a thin line inside the strokes
		body = mix(body, two.rgb, clamp((0.75 - abs(d - 2.1)) / fw + 0.5, 0.0, 1.0));
	} else if (fx == 4) {  // two colours, split across the middle
		body = mix(two.rgb, body, smoothstep(-0.02, 0.02, y - 0.46 + sin(UV2.x * 2.6) * 0.07));
	} else if (fx == 5) {  // three flat steps from one colour to the other
		body = mix(two.rgb, body, floor(clamp(y, 0.0, 0.999) * 4.0) / 3.0);
	} else if (fx == 6) {  // neon tube
		body = mix(body, vec3(1.0, 0.98, 0.93), clamp((d - 1.5) / fw + 0.5, 0.0, 1.0) * 0.8);
	} else if (fx == 7) {  // chasing bulbs
		float on = step(0.4, fract(UV2.x * 0.34 - TIME * 1.3));
		body = mix(two.rgb, body, on); lamp = mix(0.25, 1.0, on);
	} else if (fx == 8) {  // comic dots growing toward the foot
		vec2 q = fract(vec2(UV2.x + UV2.y, UV2.x - UV2.y) * 5.5) - 0.5;
		body = mix(two.rgb, body, smoothstep(-0.05, 0.05, length(q) - clamp(0.54 - y * 0.80, 0.0, 0.7)));
	} else if (fx == 9) {  // speed bars
		body = mix(body, two.rgb, step(y, 0.52) * step(0.5, fract(y * 7.5)));
	} else if (fx == 10) { // shine along the top
		body = mix(body, two.rgb, clamp((d - 1.4) / fw + 0.5, 0.0, 1.0) * step(0.52 + sin(UV2.x * 3.0) * 0.05, y));
	} else if (fx == 11) { // old paint, worn through in places
		vec2 q = floor(vec2(UV2.x, y) * 9.0); float h = fract(sin(dot(q, vec2(12.99, 78.23))) * 43758.5);
		if (h > 0.95 || fract(sin(dot(floor(vec2(UV2.x, y) * 23.0), vec2(39.3, 11.1))) * 9871.3) > 0.96) discard;
	}
	vec3 c = mix(rim.rgb, body, fill);
	if (fx == 1 || fx == 2) { // a drop shadow, or a solid block of shade
		float s = field(UV - vec2(2.4, 2.4) / SHEET);
		if (fx == 2) s = max(s, max(field(UV - vec2(1.2, 1.2) / SHEET), field(UV - vec2(3.7, 3.7) / SHEET)));
		float sc = clamp((s + w) / fw + 0.5, 0.0, 1.0);
		c = mix(two.rgb, c, cov); cov = max(cov, sc);
	}
	if (cov < 0.5) discard;
	ALBEDO = haze(c, wp, CAMERA_POSITION_WORLD, 1.0);
	EMISSION = ALBEDO * lamp * 0.95;
	ROUGHNESS = 1.0;
}

void light() {   // effect 12 sits behind glass, where no shadows fall
	float b = two.a > 11.5 ? 0.62 : comic_band(dot(NORMAL, LIGHT), ATTENUATION, FRAGCOORD.xy, u_dot);
	DIFFUSE_LIGHT += LIGHT_COLOR * b * 0.3183;
}

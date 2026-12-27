// Distance prints in flat steps toward the sky colour, like tinted background plates.
global uniform vec3 u_haze;
global uniform vec4 u_air;       // the weather: fog, wet ground, lying snow, cloud. 0 to 1 each
float haze_amount(vec3 p, vec3 cam) {
	float d = length(p - cam);
	float k = 1.0 - exp(-max(d - mix(90.0, 16.0, u_air.x), 0.0) / mix(1500.0, 150.0, u_air.x));
	return floor(k * 9.0 + 0.5) / 9.0;
}
vec3 haze(vec3 c, vec3 p, vec3 cam, float on) { return mix(c, u_haze, haze_amount(p, cam) * mix(0.88, 0.96, u_air.x) * on); }
float air_h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float air_n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(air_h(i), air_h(i + vec2(1, 0)), f.x), mix(air_h(i + vec2(0, 1)), air_h(i + vec2(1, 1)), f.x), f.y); }
// Puddles on the flat, and snow on anything that faces up. up is how far the surface faces the sky.
vec3 weathered(vec3 c, vec3 p, float up) {
	if (u_air.y > 0.01 && up > 0.9) {
		c *= 1.0 - 0.26 * u_air.y; float n = air_n(p.xz * 0.21) * 0.7 + air_n(p.xz * 0.9) * 0.3;
		c = mix(c, u_haze * 0.92, step(1.0 - 0.36 * u_air.y, n) * 0.62 + step(1.0 - 0.33 * u_air.y, n) * step(fract(p.x * 0.35 + p.z * 0.9), 0.18) * 0.30);
	}
	if (u_air.z > 0.01 && up > 0.45) {
		float n = air_n(p.xz * 0.55) * 0.55 + air_n(p.xz * 2.6) * 0.45;
		c = mix(c, vec3(0.92, 0.95, 1.0), step(1.02 - u_air.z * 0.92, n * 0.8 + up * 0.2));
	}
	return c;
}

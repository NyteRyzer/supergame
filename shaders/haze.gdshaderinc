// Distance prints in flat steps toward the sky colour, like tinted background plates.
global uniform vec3 u_haze;
float haze_amount(vec3 p, vec3 cam) {
	float d = length(p - cam);
	float k = 1.0 - exp(-max(d - 90.0, 0.0) / 1500.0);
	return floor(k * 9.0 + 0.5) / 9.0;
}
vec3 haze(vec3 c, vec3 p, vec3 cam, float on) { return mix(c, u_haze, haze_amount(p, cam) * 0.88 * on); }

shader_type spatial;
render_mode cull_disabled;
// Plasma ball: lightning crawling over dark glass.
#include "hat_common.gdshaderinc"

uniform vec3 glass : source_color = vec3(0.05, 0.01, 0.12);
uniform vec3 bolt : source_color = vec3(0.65, 0.25, 1.0);
uniform vec3 core : source_color = vec3(1.0, 0.85, 1.0);
uniform float bolt_scale = 1.7;
uniform float speed = 0.9;
uniform float power : hint_range(0.0, 4.0) = 1.6;

float arc(vec3 p, float seed) {
	p += (vec3(noise3(p * 3.0 + seed), noise3(p * 3.0 + seed + 4.0), noise3(p * 3.0 + seed + 8.0)) - 0.5) * 0.9;
	return abs(noise3(p + vec3(seed, TIME * speed, seed * 2.0)) - 0.5);
}

void vertex() {
	obj = VERTEX;
}

void fragment() {
	float d = min(arc(obj * bolt_scale, 1.0), arc(obj * bolt_scale * 1.3, 17.0));
	float hot = smoothstep(0.035, 0.005, d);
	float glow = smoothstep(0.2, 0.0, d);
	float surge = 0.7 + 0.3 * step(0.6, hash3(vec3(floor(TIME * 11.0), 1.0, 1.0)));

	ALBEDO = glass;
	ROUGHNESS = 0.15;
	EMISSION = ((bolt * glow * glow * 0.8 + core * hot) * surge + edge_glow(NORMAL, VIEW) * bolt) * power;
}

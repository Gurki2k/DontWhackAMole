shader_type spatial;
render_mode cull_disabled;
// Neon sign: dark hat, glowing tubes, a bad connection.
#include "hat_common.gdshaderinc"

uniform vec3 body : source_color = vec3(0.03, 0.02, 0.08);
uniform vec3 tube_a : source_color = vec3(1.0, 0.1, 0.6);
uniform vec3 tube_b : source_color = vec3(0.1, 0.9, 1.0);
uniform float brim_radius = 0.93;
uniform float crown_height = 0.4;
uniform float tube_width = 0.05;
uniform float stripes = 8.0; // tubes up the crown, 0 = none
uniform float whole : hint_range(0.0, 1.0) = 0.0; // 1 = the whole part is a tube
uniform float power : hint_range(0.0, 4.0) = 2.0;
uniform float flicker : hint_range(0.0, 1.0) = 0.75;

float tube(float d) {
	return smoothstep(tube_width, tube_width * 0.4, d) + 0.25 * smoothstep(tube_width * 4.0, 0.0, d);
}

float buzz(float seed) {
	float t = floor(TIME * 14.0) + seed * 31.0;
	float bad = step(0.72, hash3(vec3(floor(TIME * 0.9) + seed * 7.0, seed, 2.0)));
	return 1.0 - flicker * bad * step(0.45, hash3(vec3(t, seed, 5.0)));
}

void vertex() {
	obj = VERTEX;
}

void fragment() {
	float r = length(obj.xz);
	float ring = tube(abs(r - brim_radius));
	float top = tube(abs(obj.y - crown_height)) * step(r, 0.6);
	float side = abs(fract(atan(obj.z, obj.x) / TAU * stripes) - 0.5) / max(stripes, 0.01) * TAU * r;
	float bars = stripes > 0.0 ? tube(side) * step(r, 0.55) * step(obj.y, crown_height) : 0.0;

	vec3 glow = tube_a * max(ring, whole) * buzz(1.0) + tube_b * max(top, bars) * buzz(2.0) * (1.0 - whole);
	// white-hot middle
	glow += vec3(0.5) * smoothstep(0.95, 1.2, max(ring, max(top, bars)));

	ALBEDO = body;
	ROUGHNESS = 0.3;
	EMISSION = glow * power + edge_glow(NORMAL, VIEW) * tube_a * 0.35;
}

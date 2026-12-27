shader_type spatial;
render_mode cull_disabled;
// A window into space: stars and clouds that sit deep inside the hat.
#include "hat_common.gdshaderinc"

uniform vec3 space : source_color = vec3(0.02, 0.01, 0.07);
uniform vec3 cloud_a : source_color = vec3(0.75, 0.12, 0.75);
uniform vec3 cloud_b : source_color = vec3(0.12, 0.4, 1.0);
uniform float clouds : hint_range(0.0, 2.0) = 1.0;
uniform float star_scale = 5.0;
uniform float depth = 0.8; // how far inside the stars sit
uniform vec3 edge_tint : source_color = vec3(0.7, 0.45, 1.0);
uniform float edge : hint_range(0.0, 3.0) = 1.4;

varying vec3 eye; // camera, seen from the hat

float stars(vec3 p) {
	vec3 id = floor(p);
	float pick = hash3(id);
	vec3 spot = vec3(hash3(id + 1.3), hash3(id + 5.1), hash3(id + 9.7)) * 0.5 + 0.25;
	float twinkle = 0.65 + 0.35 * sin(TIME * (2.0 + pick * 5.0) + pick * 60.0);
	return smoothstep(0.3, 0.08, length(fract(p) - spot)) * step(0.62, pick) * twinkle;
}

void vertex() {
	obj = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec3 look = normalize(obj - eye);
	vec3 drift = vec3(TIME * 0.06, 0.0, TIME * 0.04);
	vec3 far = obj + look * depth + drift;
	float n = fbm(far * 1.6);
	float m = fbm(far * 2.3 + 11.0);
	vec3 col = space;
	col += cloud_a * smoothstep(0.42, 0.75, n) * clouds;
	col += cloud_b * smoothstep(0.45, 0.8, m) * clouds;
	col += vec3(1.0, 0.95, 0.85) * stars((obj + look * depth * 0.4 + drift) * star_scale);
	col += vec3(0.8, 0.9, 1.0) * stars(far * star_scale * 1.7) * 0.7;

	ALBEDO = vec3(0.0);
	ROUGHNESS = 0.6;
	EMISSION = col + edge_glow(NORMAL, VIEW) * edge * edge_tint;
}

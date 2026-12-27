shader_type spatial;
render_mode cull_disabled;
// Charred hat with glowing cracks, hotter towards the brim.
#include "hat_common.gdshaderinc"

uniform vec3 char_tint : source_color = vec3(0.05, 0.03, 0.03);
uniform vec3 hot : source_color = vec3(1.0, 0.3, 0.02);
uniform vec3 hottest : source_color = vec3(1.0, 0.85, 0.25);
uniform float crack_scale = 4.0;
uniform float heat : hint_range(0.0, 4.0) = 2.0;

void vertex() {
	obj = VERTEX;
}

void fragment() {
	float n = fbm(obj * crack_scale + vec3(0.0, -TIME * 0.15, 0.0));
	float near_brim = smoothstep(0.35, 1.0, length(obj.xz));
	float crack = smoothstep(0.06 + 0.1 * near_brim, 0.0, abs(n - 0.5));
	float pulse = 0.75 + 0.25 * sin(TIME * 3.0 + n * 12.0);
	vec3 lava = mix(hot, hottest, crack * crack) * crack * pulse;

	ALBEDO = char_tint * (0.6 + n);
	ROUGHNESS = 0.9;
	EMISSION = lava * heat + edge_glow(NORMAL, VIEW) * hot * 0.5;
}

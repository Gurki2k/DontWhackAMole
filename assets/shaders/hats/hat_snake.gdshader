shader_type spatial;
render_mode cull_disabled;
// Snakeskin: rows of diamond scales with a darker pattern over them.
#include "hat_common.gdshaderinc"

uniform vec3 light_tint : source_color = vec3(0.9, 0.78, 0.42);
uniform vec3 mid_tint : source_color = vec3(0.38, 0.46, 0.14);
uniform vec3 dark_tint : source_color = vec3(0.1, 0.11, 0.05);
uniform float around = 48.0; // scales around the hat, even number
uniform float rows = 18.0;
uniform vec3 edge_tint : source_color = vec3(0.7, 1.0, 0.4);
uniform float edge : hint_range(0.0, 2.0) = 0.4;

void vertex() {
	obj = VERTEX;
}

void fragment() {
	// around the hat, and along it from crown to brim
	vec2 p = vec2(atan(obj.z, obj.x) / TAU * around, (length(obj.xz) - obj.y) * rows);
	vec2 d = vec2(p.x + p.y, p.x - p.y) * 0.5;
	vec2 f = abs(fract(d) - 0.5) * 2.0;
	float gap = max(f.x, f.y);

	// big diamonds made of scales
	vec2 s = (floor(d) + 0.5);
	vec2 big = vec2(s.x + s.y, s.x - s.y);
	float m = abs(fract(big.x / 6.0) - 0.5) * 2.0 + abs(fract(big.y / 6.0) - 0.5) * 2.0;
	vec3 col = m < 0.6 ? light_tint : (m < 1.05 ? dark_tint : mid_tint);
	col *= 0.8 + 0.4 * hash3(vec3(s, 1.0));
	col *= mix(1.25, 0.35, smoothstep(0.6, 0.95, gap));

	ALBEDO = col;
	ROUGHNESS = 0.35;
	EMISSION = col * 0.15 + edge_glow(NORMAL, VIEW) * edge * edge_tint;
}

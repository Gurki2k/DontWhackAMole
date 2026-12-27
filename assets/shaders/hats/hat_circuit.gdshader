shader_type spatial;
render_mode cull_disabled;
// Dark plating with glowing circuit lines and pulses running along them.
#include "hat_common.gdshaderinc"

uniform vec3 plate : source_color = vec3(0.03, 0.06, 0.09);
uniform vec3 line_tint : source_color = vec3(0.1, 1.0, 0.75);
uniform vec3 pulse_tint : source_color = vec3(0.8, 1.0, 0.95);
uniform float cells = 3.2; // more = smaller circuits
uniform float power : hint_range(0.0, 4.0) = 1.4;

void vertex() {
	obj = VERTEX;
}

void fragment() {
	vec2 p = obj.xz * cells;
	vec2 id = floor(p);
	vec2 f = fract(p) - 0.5;
	// each cell bends the line one of two ways
	if (hash3(vec3(id, 3.0)) > 0.5) {
		f.x = -f.x;
	}
	vec2 corner = f.x + f.y > 0.0 ? f - 0.5 : f + 0.5;
	float d = abs(abs(corner.x) + abs(corner.y) - 0.5) * 0.7;
	float wire = smoothstep(0.13, 0.05, d);
	float node = smoothstep(0.24, 0.16, length(f)) * step(0.72, hash3(vec3(id, 8.0)));
	float pulse = smoothstep(0.8, 1.0, sin((obj.x + obj.z) * 5.0 - TIME * 5.0));

	ALBEDO = plate;
	METALLIC = 0.3;
	ROUGHNESS = 0.4;
	EMISSION = (mix(line_tint, pulse_tint, pulse) * max(wire, node) * (0.55 + pulse) + edge_glow(NORMAL, VIEW) * line_tint * 0.6) * power;
}

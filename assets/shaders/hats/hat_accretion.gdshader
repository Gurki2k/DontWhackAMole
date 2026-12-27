shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Glowing dust spiralling into a black hole. For a flat square plane.
#include "hat_common.gdshaderinc"

uniform vec3 inner : source_color = vec3(1.0, 0.92, 0.7);
uniform vec3 outer : source_color = vec3(1.0, 0.3, 0.05);
uniform float hole : hint_range(0.0, 1.0) = 0.56;
uniform float speed = 2.2;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float x = (r - hole) / (1.0 - hole);
	// inner dust goes round faster
	float spin = a + TIME * speed * (0.5 + 0.5 / max(r, 0.2)) * 0.5 + x * 3.0;
	float dust = noise3(vec3(cos(spin) * 2.2, sin(spin) * 2.2, r * 9.0));
	float amount = smoothstep(0.0, 0.08, x) * (1.0 - smoothstep(0.25, 1.0, x)) * (0.45 + dust);
	if (amount < 0.2) {
		discard;
	}
	ALBEDO = mix(outer, inner, smoothstep(0.55, 0.0, x) * dust * 1.5) * (0.6 + amount);
}

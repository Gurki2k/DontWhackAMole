shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled;
// Projection: scan lines, see-through, slips sideways now and then.
#include "hat_common.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.15, 0.75, 1.0);
uniform float lines = 11.0;
uniform float power : hint_range(0.0, 3.0) = 1.0;
uniform float slip = 0.18;

void vertex() {
	obj = VERTEX;
	float beat = floor(TIME * 12.0);
	float on = step(0.86, hash3(vec3(beat, 2.0, 3.0)));
	float band = step(0.5, hash3(vec3(floor(VERTEX.y * 5.0), beat, 1.0)));
	VERTEX.z += on * band * slip;
}

void fragment() {
	float line = 0.35 + 0.65 * step(0.45, fract(obj.y * lines - TIME * 0.8));
	float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.6);
	float bar = smoothstep(0.12, 0.0, abs(fract(obj.y * 0.4 - TIME * 0.35) - 0.5));
	float buzz = 0.85 + 0.15 * sin(TIME * 47.0);
	ALBEDO = tint * (0.22 + edge * 1.1 + bar * 0.6) * line * buzz * power;
}

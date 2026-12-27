shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Ring of flames for an open cylinder around the brim.
#include "hat_common.gdshaderinc"

uniform vec3 outer : source_color = vec3(1.0, 0.2, 0.02);
uniform vec3 middle : source_color = vec3(1.0, 0.55, 0.05);
uniform vec3 inner : source_color = vec3(1.0, 0.95, 0.45);
uniform float speed = 1.6;
uniform float licks = 3.5; // more = thinner flames
uniform float brim_curl = 0.38; // how far the brim turns up at the sides
uniform float curl_angle = 135.0; // which way the sides are, in degrees

void vertex() {
	obj = VERTEX;
	float a = atan(VERTEX.z, VERTEX.x) - radians(curl_angle);
	VERTEX.y += brim_curl * cos(a) * cos(a);
	VERTEX.xz *= 1.0 + 0.06 * sin(TIME * 5.0 + a * 3.0) * (1.0 - UV.y);
}

void fragment() {
	float up = 1.0 - UV.y * 2.0; // the side of a cylinder uses the top half of its texture
	float n = fbm(vec3(obj.x * licks, obj.y * licks * 0.7 - TIME * speed * 2.0, obj.z * licks));
	float fire = n * 1.35 - up * 0.85;
	if (fire < 0.12) {
		discard;
	}
	ALBEDO = fire < 0.26 ? outer : (fire < 0.55 ? middle : inner);
}

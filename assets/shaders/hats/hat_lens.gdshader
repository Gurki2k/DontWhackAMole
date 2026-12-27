shader_type spatial;
render_mode unshaded, cull_disabled;
// Picture on the round glasses lenses.
#include "hat_common.gdshaderinc"

uniform int picture : hint_enum("Hypno", "X-Ray", "Eye") = 0;
uniform vec3 back : source_color = vec3(0.03, 0.0, 0.08);
uniform vec3 front : source_color = vec3(1.0, 0.3, 0.9);
uniform vec3 extra : source_color = vec3(1.0);
uniform float speed = 1.0;

void vertex() {
	obj = VERTEX;
}

void fragment() {
	// -1..1 across each lens
	vec2 p = vec2(obj.x - sign(obj.x) * 1.5, obj.y) / 0.95;
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = TIME * speed;
	vec3 col = back;

	if (picture == 0) {
		float spiral = sin(a * 2.0 + r * 11.0 - t * 6.0);
		col = mix(back, front, step(0.0, spiral));
		col = mix(col, extra, step(r, 0.13));
	} else if (picture == 1) {
		vec2 g = abs(fract(p * 2.0) - 0.5);
		col += front * 0.28 * step(0.42, max(g.x, g.y));
		float beam = fract(t * 0.45) * 2.6 - 1.3;
		float behind = (p.y - beam) * 1.2;
		col += front * (step(abs(p.y - beam), 0.07) + 0.55 * step(0.0, behind) * max(0.0, 1.0 - behind));
		// a bone in the beam
		vec2 b = vec2(dot(p, vec2(0.8, 0.6)), dot(p, vec2(-0.6, 0.8)));
		float knob = min(length(vec2(abs(b.x) - 0.42, abs(b.y) - 0.13)) - 0.16, max(abs(b.x) - 0.45, abs(b.y) - 0.1));
		col = mix(col, extra, step(knob, 0.0) * (0.45 + 0.55 * clamp(1.0 - abs(behind), 0.0, 1.0)));
	} else {
		// looks somewhere new every second or so
		float k = floor(t * 0.9);
		vec2 was = vec2(hash3(vec3(k, 1.0, 2.0)), hash3(vec3(k, 4.0, 7.0))) - 0.5;
		vec2 next = vec2(hash3(vec3(k + 1.0, 1.0, 2.0)), hash3(vec3(k + 1.0, 4.0, 7.0))) - 0.5;
		vec2 q = p - mix(was, next, smoothstep(0.0, 0.15, fract(t * 0.9))) * vec2(0.8, 0.5);
		float iris = length(q);
		float rays = 0.75 + 0.35 * sin(atan(q.y, q.x) * 14.0);
		col = extra * (1.0 - 0.35 * smoothstep(0.6, 1.0, r));
		col = mix(col, front * rays, step(iris, 0.55));
		col = mix(col, back, step(0.48, iris) * step(iris, 0.55));
		col = mix(col, back, step(abs(q.x) * 2.6 + abs(q.y) * 0.9, 0.36));
		col = mix(col, vec3(1.0), step(length(q - vec2(-0.2, 0.22)), 0.11));
		float shut = smoothstep(0.93, 0.97, fract(t * 0.23)) * smoothstep(1.0, 0.985, fract(t * 0.23));
		col = mix(col, front * 0.35, step(1.05 - shut * 1.1, abs(p.y)));
	}
	ALBEDO = col;
}

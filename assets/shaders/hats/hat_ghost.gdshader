shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled;
// See-through and wobbly, fading in and out like smoke.
#include "hat_common.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.65, 1.0, 0.9);
uniform vec3 deep : source_color = vec3(0.25, 0.45, 0.9);
uniform float opacity : hint_range(0.0, 1.0) = 0.6;
uniform float wobble = 0.07;
uniform float smoke_scale = 2.4;

void vertex() {
	obj = VERTEX;
	VERTEX += vec3(sin(TIME * 2.5 + obj.z * 5.0), 0.0, cos(TIME * 2.0 + obj.x * 5.0)) * wobble;
}

void fragment() {
	float smoke = fbm(obj * smoke_scale + vec3(0.0, TIME * 0.3, -TIME * 0.7));
	float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.5);
	ALBEDO = mix(deep, tint, clamp(smoke * 1.3 + edge, 0.0, 1.0));
	ALPHA = clamp((smoothstep(0.25, 0.7, smoke) * 0.8 + edge) * opacity + 0.12, 0.0, 1.0);
}

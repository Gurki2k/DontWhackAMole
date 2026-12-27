shader_type spatial;
render_mode cull_disabled;
// Fur: the mesh drawn in layers, fewer hairs in each.
#include "hat_common.gdshaderinc"

uniform float layer : hint_range(0.0, 1.0) = 0.0; // 0 = skin, 1 = hair tips
uniform sampler2D tex : source_color, hint_default_white;
uniform vec3 tint : source_color = vec3(1.0);
uniform float coat_amount : hint_range(0.0, 1.0) = 0.0; // recolours the dark fur
uniform vec3 coat : source_color = vec3(1.0, 0.45, 0.05);
uniform vec3 stripe : source_color = vec3(0.05, 0.02, 0.02);
uniform float stripes = 5.0;
uniform float hair_length = 0.16;
uniform float hair_density = 22.0;
uniform float skin_light : hint_range(0.0, 0.3) = 0.05; // lifts black fur off a dark room
uniform float tip_light : hint_range(0.0, 3.0) = 0.7;
uniform vec3 edge_tint : source_color = vec3(0.45, 0.4, 1.0);
uniform float edge : hint_range(0.0, 2.0) = 0.4;
uniform float twitch = 0.18; // ear flick, 0 = still
uniform float twitch_every = 3.0;

void vertex() {
	obj = VERTEX;
	VERTEX += NORMAL * hair_length * layer;
	float t = fract(TIME / twitch_every) * twitch_every;
	float flick = sin(t * 28.0) * exp(-t * 7.0);
	VERTEX.x += flick * twitch * (VERTEX.z + 1.0) * 0.5;
}

void fragment() {
	vec3 cell = floor(obj * hair_density);
	if (layer > 0.0 && hash3(cell + 3.7) < layer * 0.95) {
		discard;
	}
	vec3 col = texture(tex, UV).rgb * tint + skin_light;
	float dark = 1.0 - smoothstep(0.15, 0.4, texture(tex, UV).r);
	float band = step(0.1, sin((obj.z + fbm(obj * 2.5) * 0.7) * stripes * 2.0));
	col = mix(col, mix(stripe, coat, band), dark * coat_amount);
	col *= 0.55 + tip_light * layer + 0.3 * hash3(cell);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	EMISSION = edge_glow(NORMAL, VIEW) * edge * edge_tint * layer;
}

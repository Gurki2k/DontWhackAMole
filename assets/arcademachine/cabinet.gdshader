shader_type spatial;
// Main cabinet. 0 = off, CabinetLook.gd drives the Live group.
#include "res://assets/shaders/hats/hat_common.gdshaderinc"

uniform sampler2D art : source_color, filter_linear_mipmap;
uniform vec3 paint : source_color = vec3(1.0); // multiplies the art

group_uniforms Gloss;
uniform float gloss : hint_range(0.0, 1.0) = 0.6;
uniform vec3 shine_tint : source_color = vec3(1.0, 0.85, 0.7);

group_uniforms Trim;
uniform float trim : hint_range(0.0, 4.0) = 0.0;
uniform vec3 trim_a : source_color = vec3(0.1, 0.75, 1.0);
uniform vec3 trim_b : source_color = vec3(1.0, 0.15, 0.75);
uniform float trim_width : hint_range(0.01, 0.08) = 0.035;

group_uniforms Stars;
uniform float stars : hint_range(0.0, 4.0) = 0.0;
uniform float stars_react : hint_range(0.0, 2.0) = 0.0; // extra glow from combo, fire and hits
uniform vec3 star_tint : source_color = vec3(1.0, 0.85, 0.35);
uniform float broken : hint_range(0.0, 1.0) = 0.0; // some stars flicker like old bulbs

group_uniforms Wear;
uniform float wear : hint_range(0.0, 1.0) = 0.0;
uniform vec3 under_paint : source_color = vec3(0.42, 0.24, 0.15);

group_uniforms Holes;
uniform float rims : hint_range(0.0, 1.0) = 0.0; // metal rings
uniform float hole_glow : hint_range(0.0, 3.0) = 0.0;
uniform vec3 hole_tint : source_color = vec3(0.45, 0.15, 1.0);

group_uniforms Live;
uniform float react : hint_range(0.0, 1.0) = 0.0; // how much the lights follow the game
uniform float phase = 0.0;
uniform float combo : hint_range(0.0, 1.0) = 0.0;
uniform float fire : hint_range(0.0, 1.0) = 0.0;
uniform float hit : hint_range(0.0, 1.0) = 0.0;

varying vec3 face; // which way this side points on the model

void vertex() {
	obj = VERTEX;
	face = NORMAL;
}

// distance to the middle of the nearest hole
float to_hole(vec2 p) {
	return min(min(length(p - vec2(0.0, 0.05)), length(p - vec2(0.0, -0.65))), length(vec2(abs(p.x) - 0.4, p.y + 0.3)));
}

vec3 live_color(vec3 calm) {
	vec3 flame = mix(vec3(0.9, 0.04, 0.0), vec3(1.0, 0.35, 0.0), noise3(vec3(obj.x * 6.0, obj.y * 5.0 - phase * 3.0, obj.z * 6.0)));
	vec3 col = mix(calm, flame, fire * react);
	return mix(col, vec3(0.9, 0.0, 0.02), hit * react);
}

void fragment() {
	vec3 tex = texture(art, UV).rgb;

	// stars and logo = where the art differs from what is around it
	vec3 around = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * TAU / 8.0;
		around += textureLod(art, UV + vec2(cos(a), sin(a)) * 0.016, 0.0).rgb / 8.0;
	}
	float logo = smoothstep(0.25, 0.5, tex.b);
	float star = max(smoothstep(0.1, 0.22, length(tex - around)) * smoothstep(0.5, 0.7, around.r) * step(0.3, tex.r), logo);

	vec3 col = tex * paint;
	col *= 1.0 - react * max(fire * 0.45, hit * 0.6); // dims so the lights stand out
	float rough = mix(1.0, 0.3, gloss);
	float metal = 0.5;
	vec3 glow = vec3(0.0);
	float is_black = 1.0 - smoothstep(0.05, 0.2, tex.r + tex.b);

	// worn paint: scratches, bare edges, dirt
	float side_edge = smoothstep(0.93, 1.0, abs(obj.x));
	float hole = to_hole(obj.xz);
	float on_top = step(0.6, face.y) * step(0.9, obj.y) * step(obj.y, 1.1);
	float scuff = fbm(obj * vec3(13.0, 9.0, 13.0));
	float scratch = smoothstep(0.77, 0.83, noise3(vec3(obj.x * 45.0 + obj.y * 12.0, obj.y * 3.0, obj.z * 5.0 + obj.x * 9.0)));
	float bare = smoothstep(0.72, 0.76, scuff + side_edge * 0.2 + on_top * smoothstep(0.34, 0.2, hole) * 0.16);
	bare = max(bare, scratch * smoothstep(0.5, 0.62, scuff) * 0.7) * wear * (1.0 - is_black);
	float dirt = (smoothstep(0.3, -1.0, obj.y) * 0.6 + on_top * smoothstep(0.4, 0.2, hole) * 0.5 + 0.35) * smoothstep(0.3, 0.75, fbm(obj * 3.0 + 7.0));
	col = mix(col, col * vec3(0.4, 0.3, 0.3), dirt * wear);
	col = mix(col, under_paint, bare);
	rough = mix(rough, 1.0, max(bare, dirt * wear));
	star *= 1.0 - bare;

	// laminate: ceiling lights sliding over the panels as the view moves
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float tube = smoothstep(0.06, 0.03, abs(fract(r.x * 1.3 + r.y * 0.45 + 0.5) - 0.5));
	float sweep = smoothstep(0.1, 0.0, abs(fract((obj.x + obj.y * 0.7 - obj.z) * 0.16 - TIME * 0.07) - 0.5));
	float coat = gloss * (1.0 - bare) * (1.0 - dirt * wear);
	float in_hole = step(hole, 0.215) * step(0.7, obj.y) * step(obj.y, 1.04) * (1.0 - on_top);
	coat *= 1.0 - max(in_hole, step(hole, 0.215) * step(0.6, face.y));
	glow += shine_tint * mix(tex, vec3(1.0), 0.2) * coat * (tube * 0.13 + sweep * 0.1 + edge_glow(NORMAL, VIEW) * 0.12) * (1.0 - is_black * 0.6);

	// metal rings
	float ring = smoothstep(0.196, 0.202, hole) * smoothstep(0.245, 0.238, hole) * on_top * rims;
	float lit = 0.5 + 0.5 * sin(atan(obj.z + 0.3, obj.x) * 3.0 + r.x * 6.0 + hole * 70.0);
	vec3 steel = mix(vec3(0.22, 0.2, 0.28), vec3(0.95, 0.92, 1.0), lit * lit);
	col = mix(col, mix(steel, vec3(0.3, 0.16, 0.1), wear * smoothstep(0.4, 0.65, scuff)), ring);
	metal = mix(metal, 0.4, ring);
	rough = mix(rough, 0.3, ring);
	star *= 1.0 - ring;

	float beat = mix(1.0, 0.75 + 0.25 * sin(phase * 4.0), react);
	float boost = 1.0 + react * combo * 0.5;

	// light down inside the holes
	glow += live_color(hole_tint) * in_hole * smoothstep(1.05, 0.72, obj.y) * hole_glow * beat * boost;
	glow += live_color(hole_tint) * on_top * smoothstep(0.36, 0.22, hole) * hole_glow * 0.18 * beat * boost;

	// backlit stars
	float mood = 0.7 + 0.3 * sin(phase * 2.0 + obj.x * 3.0 + obj.y * 2.0);
	float cell = hash3(floor(obj * 2.5) + 3.0);
	float dying = step(0.55, cell) * step(0.35, hash3(vec3(floor(TIME * 9.0), cell * 9.0, 1.0)));
	mood *= 1.0 - broken * dying * 0.85;
	glow += live_color(mix(star_tint, tex, logo)) * star * (stars + stars_react * react * max(combo, max(fire, hit))) * mood * boost;

	// neon strip along the edges of the side panels, with lights running up it
	float strip = smoothstep(trim_width, trim_width * 0.7, abs(abs(obj.x) - 0.92)) * step(abs(face.x), 0.5);
	float halo = smoothstep(0.12, 0.0, abs(abs(obj.x) - 0.92)) * step(abs(face.x), 0.5);
	float run = 0.55 + 0.45 * smoothstep(-0.2, 0.6, sin((obj.y - obj.z * 0.6) * 5.0 - phase * 3.0));
	vec3 neon = live_color(mix(trim_a, trim_b, smoothstep(-0.6, 2.4, obj.y)));
	float on_strip = strip * step(0.001, trim);
	col = mix(col, vec3(0.02), on_strip);
	glow *= 1.0 - on_strip;
	glow += (neon * strip * mix(0.85, run, max(react, 0.5)) + neon * halo * 0.3) * trim * boost;

	ALBEDO = col;
	METALLIC = metal;
	ROUGHNESS = rough;
	EMISSION = glow;
}

shader_type spatial;
render_mode cull_disabled;
// Everyday hat surface: leather, paint, fake metal and glass.
#include "hat_common.gdshaderinc"

group_uniforms Surface;
uniform vec3 tint : source_color = vec3(1.0);
uniform sampler2D tex : source_color, hint_default_white;
uniform float grain : hint_range(0.0, 1.0) = 0.0;
uniform float grain_scale = 8.0;
uniform float metal : hint_range(0.0, 1.0) = 0.0; // fake reflections, works in the dark
uniform float fade : hint_range(0.0, 1.0) = 0.0; // darker towards the bottom
uniform float roughness : hint_range(0.0, 1.0) = 0.8;

group_uniforms Wear;
uniform vec3 wear_tint : source_color = vec3(1.0);
uniform float wear : hint_range(0.0, 1.0) = 0.0; // scuffs
uniform float rim_wear : hint_range(0.0, 1.0) = 0.0; // rubbed outer edge
uniform float rim_radius = 1.0;

group_uniforms Stitches;
uniform float stitches = 0.0; // how many around, 0 = none
uniform vec3 stitch_tint : source_color = vec3(1.0, 0.85, 0.55);

group_uniforms Light;
uniform float glint : hint_range(0.0, 2.0) = 0.0; // shine that sweeps across
uniform float glint_every = 3.5; // seconds
uniform vec3 edge_tint : source_color = vec3(0.45, 0.4, 1.0);
uniform float edge : hint_range(0.0, 2.0) = 0.5;

void vertex() {
	obj = VERTEX;
}

void fragment() {
	vec3 col = tint * texture(tex, UV).rgb;
	float n = fbm(obj * grain_scale);
	col *= 1.0 + (n - 0.5) * 2.0 * grain;

	col = mix(col, wear_tint, smoothstep(0.58, 0.68, fbm(obj * 5.0 + 7.0)) * wear);
	float rubbed = smoothstep(rim_radius * 0.8, rim_radius, length(obj.xz) + (n - 0.5) * 0.25);
	col = mix(col, wear_tint, rubbed * rim_wear);

	col *= mix(1.0, smoothstep(-1.0, 0.5, obj.y), fade);

	if (stitches > 0.0) {
		float along = fract(atan(obj.z, obj.x) / TAU * stitches);
		col = mix(col, stitch_tint, step(along, 0.55));
	}

	// bright sky, dark horizon, warm floor
	vec3 r = reflect(-VIEW, NORMAL);
	float sky = mix(0.3, 1.2, smoothstep(-0.1, 0.12, r.y)) + 0.5 * smoothstep(0.35, 0.0, abs(r.y + 0.55));
	col *= mix(1.0, sky, metal);

	float sweep = fract(TIME / glint_every) * 8.0 - 2.0;
	float shine = smoothstep(0.22, 0.0, abs(obj.x * 0.8 + obj.y * 0.8 - sweep)) * glint;

	ALBEDO = col;
	ROUGHNESS = roughness;
	EMISSION = col * metal * 0.3 + shine * vec3(1.0, 0.95, 0.85) + edge_glow(NORMAL, VIEW) * edge * edge_tint;
}

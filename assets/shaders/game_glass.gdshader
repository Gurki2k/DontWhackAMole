shader_type spatial;
render_mode unshaded, blend_premul_alpha, shadows_disabled, depth_draw_never;
stencil_mode read, compare_not_equal, 1; // the wooden sign marks itself 1, so the glass stays off it
// CRT glass in front of the score and lives.
uniform float scanlines : hint_range(0.0, 1.0) = 0.14;
uniform float line_count = 70.0;
uniform float vignette : hint_range(0.0, 1.0) = 0.75;
uniform float corner : hint_range(0.0, 0.4) = 0.16;
uniform float band_strength : hint_range(0.0, 0.3) = 0.04;
uniform float shine : hint_range(0.0, 0.4) = 0.035;
uniform vec3 tint : source_color = vec3(0.45, 0.6, 1.0);

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	// bulge the edge and corners
	vec2 q = abs(c * vec2(1.0 + c.y * c.y * 0.05, 1.0 + c.x * c.x * 0.05)) - (1.0 - corner);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner;
	float outside = smoothstep(-0.02, 0.0, d);
	float edge = smoothstep(-0.45, 0.0, d);
	float line = 0.5 + 0.5 * sin(UV.y * line_count * TAU);
	float dark = max(outside, max(edge * edge * vignette, line * scanlines));
	float band = smoothstep(0.12, 0.0, abs(fract(UV.y - TIME * 0.12) - 0.5)) * band_strength;
	float gleam = smoothstep(0.1, 0.07, abs(UV.x * 0.6 + UV.y - 0.42)) + smoothstep(0.03, 0.015, abs(UV.x * 0.6 + UV.y - 0.6));
	ALBEDO = (tint * (band + 0.015) + vec3(1.0) * gleam * shine * (1.0 - UV.y * 0.6)) * (1.0 - outside);
	ALPHA = dark;
}

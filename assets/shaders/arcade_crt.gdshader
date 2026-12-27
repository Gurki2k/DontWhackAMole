shader_type spatial;
render_mode unshaded, shadows_disabled;
// Arcade screen, driven by ArcadeScreen.gd. Based on FoolsRules.

uniform sampler2D screen_tex : source_color, filter_linear, repeat_disable;

group_uniforms Look;
uniform vec2 screen_size = vec2(1120.0, 960.0);
uniform float brightness : hint_range(0.5, 3.0) = 1.0;
uniform float curvature : hint_range(0.0, 0.4) = 0.06; // ArcadeScreen.gd reads this for the pointer
uniform float corner_radius : hint_range(0.0, 0.3) = 0.05;
uniform float aberration : hint_range(0.0, 6.0) = 0.8; // colour fringe, in pixels
uniform float vignette : hint_range(0.0, 1.0) = 0.22;
uniform float flicker : hint_range(0.0, 0.1) = 0.015;
uniform float band_strength : hint_range(0.0, 0.3) = 0.05; // slow bright band rolling down
uniform float glass_shine : hint_range(0.0, 0.3) = 0.05;

group_uniforms Effects;
uniform float power : hint_range(0.0, 1.0) = 1.0;
uniform float static_amt : hint_range(0.0, 1.0) = 0.0;
uniform float roll : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	// bulging glass
	vec2 c = UV * 2.0 - 1.0;
	c *= vec2(1.0 + c.y * c.y * curvature, 1.0 + c.x * c.x * curvature);
	vec2 tube = c * 0.5 + 0.5;

	// rounded corners
	vec2 aspect = vec2(screen_size.x / screen_size.y, 1.0);
	vec2 q = abs((tube - 0.5) * aspect) - (0.5 * aspect - corner_radius);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner_radius;
	float glass = 1.0 - smoothstep(-0.004, 0.004, d);

	// switching on: a dot stretches into a line, then the line opens up
	vec2 open = vec2(smoothstep(0.0, 0.5, power), mix(0.008, 1.0, smoothstep(0.45, 1.0, power)));
	vec2 uv = (tube - 0.5) / max(open, vec2(0.001)) + 0.5;
	float lit = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0) * step(0.001, power);
	uv.y = fract(uv.y + roll);

	// colour fringe
	vec2 fringe = vec2(aberration / screen_size.x, 0.0);
	vec3 col = vec3(
		texture(screen_tex, uv + fringe).r,
		texture(screen_tex, uv).g,
		texture(screen_tex, uv - fringe).b);

	// channel-change static
	float snow = hash(floor(uv * screen_size * 0.25) + floor(TIME * 30.0) * 7.13);
	col = mix(col, vec3(snow), static_amt);

	float band = fract(tube.y - TIME * 0.12);
	col *= 1.0 + band_strength * smoothstep(0.85, 1.0, band);
	col *= 1.0 - flicker * (0.5 + 0.5 * sin(TIME * 50.0));
	vec2 v = tube * (1.0 - tube);
	col *= mix(1.0, clamp(pow(v.x * v.y * 16.0, 0.35), 0.0, 1.0), vignette);
	col += (1.0 - smoothstep(0.3, 1.0, power)) * 0.8; // hot white line while opening

	float shine = smoothstep(0.12, 0.0, abs(UV.x * 0.8 + UV.y - 0.5)) * glass_shine;
	ALBEDO = (col * brightness * lit + shine) * glass;
}

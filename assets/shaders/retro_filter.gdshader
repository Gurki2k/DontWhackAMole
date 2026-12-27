shader_type canvas_item;
render_mode unshaded;
// Pixel look for the whole picture. Based on FoolsRules.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;

group_uniforms Look;
uniform float rows : hint_range(120.0, 1080.0, 1.0) = 540.0; // picture height in fat pixels, lower = chunkier
uniform float color_steps : hint_range(4.0, 64.0, 1.0) = 14.0; // fewer = more retro
uniform float dither : hint_range(0.0, 1.0) = 0.8;
uniform float grit : hint_range(0.0, 0.2) = 0.035; // speckle that breaks up flat colours
uniform float brightness : hint_range(0.5, 2.0) = 1.2;
uniform float saturation : hint_range(0.0, 2.0) = 1.1;
uniform float aberration : hint_range(0.0, 2.0) = 0.2; // colour fringe, in fat pixels
uniform float vignette : hint_range(0.0, 1.0) = 0.15;
uniform float scanlines : hint_range(0.0, 1.0) = 0.14;

group_uniforms Effects;
uniform float power : hint_range(0.0, 1.0) = 1.0;
uniform float static_amt : hint_range(0.0, 1.0) = 0.0;

const float BAYER[16] = float[](
	 0.0,  8.0,  2.0, 10.0,
	12.0,  4.0, 14.0,  6.0,
	 3.0, 11.0,  1.0,  9.0,
	15.0,  7.0, 13.0,  5.0
);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;

	// switching off: the picture squashes to a line, then a dot
	vec2 open = vec2(smoothstep(0.0, 0.5, power), mix(0.008, 1.0, smoothstep(0.45, 1.0, power)));
	vec2 uv = (SCREEN_UV - 0.5) / max(open, vec2(0.001)) + 0.5;
	float lit = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0) * step(0.001, power);

	// whole screen pixels per fat pixel, so the grid stays even
	float size = max(1.0, round(res.y / rows));
	vec2 cell = floor(uv * res / size);
	vec2 at = (cell + 0.5) * size / res;
	vec2 fringe = vec2(aberration * size / res.x, 0.0);
	// average each fat pixel, so thin lines and small text don't drop out
	vec3 col = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		vec2 tap = at + (vec2(float(i % 2), float(i / 2)) - 0.5) * 0.5 * size / res;
		col += 0.25 * vec3(
			texture(screen_tex, tap + fringe).r,
			texture(screen_tex, tap).g,
			texture(screen_tex, tap - fringe).b);
	}
	col *= brightness;

	col = mix(vec3(dot(col, vec3(0.299, 0.587, 0.114))), col, saturation);
	col *= 1.0 + (hash(cell) - 0.5) * 2.0 * grit;
	ivec2 b = ivec2(cell) % 4;
	float threshold = (BAYER[abs(b.y) * 4 + abs(b.x)] + 0.5) / 16.0 - 0.5;
	col = floor(col * color_steps + 0.5 + threshold * dither) / color_steps;

	vec2 v = SCREEN_UV * (1.0 - SCREEN_UV);
	col *= mix(1.0, clamp(pow(v.x * v.y * 16.0, 0.35), 0.0, 1.0), vignette);
	col = mix(col, vec3(hash(floor(cell * 0.5) + floor(TIME * 30.0) * 7.13)), static_amt);
	col *= 1.0 - scanlines * step(size * 0.5, mod(FRAGCOORD.y, size)) * step(2.0, size);
	col += (1.0 - smoothstep(0.3, 1.0, power)) * 0.8;
	COLOR = vec4(clamp(col, 0.0, 1.0) * lit, 1.0);
}

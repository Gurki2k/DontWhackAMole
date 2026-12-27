shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, depth_draw_never;
// Bends whatever is behind it. Back half only.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform float pull : hint_range(0.0, 0.2) = 0.035;

void fragment() {
	float facing = abs(dot(NORMAL, VIEW));
	float ring = smoothstep(0.0, 0.35, facing) * (1.0 - smoothstep(0.35, 0.9, facing));
	vec2 dir = normalize(NORMAL.xy + 0.0001) * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, -1.0);
	ALBEDO = texture(screen_tex, SCREEN_UV + dir * ring * pull).rgb;
	ALPHA = smoothstep(0.0, 0.15, facing) * (1.0 - smoothstep(0.8, 0.95, facing));
}

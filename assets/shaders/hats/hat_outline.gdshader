shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Dark outline. Used as the next pass of a hat material.

uniform vec3 color : source_color = vec3(0.02, 0.01, 0.06);
uniform float width : hint_range(0.0, 12.0) = 5.0; // pixels at 1080p

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 dir = (PROJECTION_MATRIX * vec4(MODELVIEW_NORMAL_MATRIX * NORMAL, 0.0)).xy;
	dir *= VIEWPORT_SIZE;
	clip.xy += dir / max(length(dir), 0.0001) / VIEWPORT_SIZE * width * 2.0 * (VIEWPORT_SIZE.y / 1080.0) * clip.w;
	clip.z -= 0.0006 * clip.w; // a little further away, so it never shows through seams
	POSITION = clip;
}

void fragment() {
	ALBEDO = color;
}

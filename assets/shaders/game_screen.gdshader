shader_type spatial;
render_mode unshaded, shadows_disabled;
// Glowing picture behind the score and lives.
uniform vec3 dark : source_color = vec3(0.01, 0.005, 0.03);
uniform vec3 bright : source_color = vec3(0.05, 0.02, 0.09);
uniform vec3 grid_tint : source_color = vec3(0.4, 0.08, 0.5);
uniform vec2 half_size = vec2(1.0); // of the mesh

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 p = vec2(at.z, at.y) / half_size;
	vec3 col = mix(bright, dark, smoothstep(0.0, 1.3, length(p * vec2(0.9, 1.0))));
	// floor grid running towards the player
	float down = -p.y + 0.35;
	float depth = 0.25 / max(down, 0.02);
	vec2 g = abs(fract(vec2(p.x * depth * 5.0, depth * 4.0 + TIME * 0.35)) - 0.5);
	float line = smoothstep(0.43, 0.49, max(g.x, g.y)) * smoothstep(0.02, 0.5, down);
	col += grid_tint * line * 0.8;
	ALBEDO = col;
}

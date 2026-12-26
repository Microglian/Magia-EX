shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// The pattern differs as well as the colour, so that colour is never the only sign.
varying flat float pattern;
varying flat float is_cube;

void vertex() {
	pattern = INSTANCE_CUSTOM.x;
	is_cube = INSTANCE_CUSTOM.z;
	// Sides between two marked cells shrink to nothing.
	if (is_cube > 0.5 && ((int(INSTANCE_CUSTOM.y + 0.5) >> int(UV2.x + 0.5)) & 1) == 1) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec2 edge = abs(UV - 0.5);
	float border = smoothstep(0.42, 0.46, max(edge.x, edge.y));
	float fill = 0.30;
	if (pattern > 2.5) {
		// Dots.
		fill = 0.12 + 0.6 * step(length(fract(UV * 3.0) - 0.5), 0.22);
	} else if (pattern > 1.5) {
		// Cross.
		float arm = min(abs(edge.x - edge.y), 1.0);
		fill = 0.25 + 0.6 * step(arm, 0.05);
	} else if (pattern > 0.5) {
		// Stripes.
		fill = 0.2 + 0.45 * step(0.55, fract((UV.x + UV.y) * 3.0));
	}
	ALBEDO = COLOR.rgb;
	// The area is seen through its near and far sides, with units inside it.
	float strength = is_cube > 0.5 ? max(fill * 0.45, border * 0.5) : max(fill, border * 0.95);
	ALPHA = clamp(strength * COLOR.a, 0.0, 1.0);
}

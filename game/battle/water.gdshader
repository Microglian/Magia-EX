shader_type spatial;
render_mode unshaded, shadows_disabled;

// Flat water with bright ripples that drift along the river.
varying vec2 place;

void vertex() {
	place = VERTEX.xz;
}

void fragment() {
	float wave = sin(place.x * 2.6 - TIME * 1.3 + sin(place.y * 3.1 + TIME * 0.6) * 0.9);
	float ripple = smoothstep(0.86, 0.95, wave);
	vec3 deep = mix(vec3(0.07, 0.24, 0.44), vec3(0.10, 0.34, 0.56), 0.5 + 0.5 * sin(place.y * 1.7 + place.x));
	ALBEDO = mix(deep, vec3(0.62, 0.86, 1.0), ripple * 0.75);
}

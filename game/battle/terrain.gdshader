shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec3 wall_color : source_color = vec3(0.3, 0.3, 0.45);
uniform vec3 top_color : source_color = vec3(0.45, 0.45, 0.6);
uniform vec3 line_color : source_color = vec3(0.75, 0.8, 1.0);
uniform vec3 window_color : source_color = vec3(1.0, 0.8, 0.45);
uniform float windows : hint_range(0.0, 1.0) = 1.0;
// Terrain between the camera and these points is cut away.
uniform vec3 focus_point = vec3(0.0, -1000.0, 0.0);
uniform vec3 second_point = vec3(0.0, -1000.0, 0.0);

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = NORMAL;
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

// Fully open near the line of view, and a fine pattern of holes around that.
bool is_cut(vec3 here, vec3 to_focus, vec2 pixel) {
	float reach = length(to_focus);
	vec3 ray = to_focus / reach;
	float along = dot(here, ray);
	float aside = length(here - ray * along);
	if (along > reach - 0.75 || aside > 1.15) {
		return false;
	}
	return aside < 0.7 || mod(pixel.x + pixel.y, 2.0) < 0.5 || mod(pixel.x, 2.0) < 0.5;
}

void fragment() {
	vec3 here = world_position - CAMERA_POSITION_WORLD;
	vec2 pixel = floor(FRAGCOORD.xy / 2.0);
	if (is_cut(here, focus_point - CAMERA_POSITION_WORLD, pixel)
			|| is_cut(here, second_point - CAMERA_POSITION_WORLD, pixel)) {
		discard;
	}
	vec3 inside = world_position - world_normal * 0.01;
	float broken = COLOR.a;
	if (world_normal.y > 0.5) {
		vec2 edge = abs(fract(world_position.xz) - 0.5);
		float line = smoothstep(0.455, 0.485, max(edge.x, edge.y));
		ALBEDO = mix(top_color * COLOR.rgb, line_color, line * 0.55);
	} else {
		float across = abs(world_normal.x) > 0.5 ? world_position.z : world_position.x;
		vec2 cell = vec2(fract(across), fract(world_position.y));
		vec3 color = wall_color * COLOR.rgb * (0.8 + 0.2 * cell.y);
		vec2 pane = abs(fract(vec2(across * 2.0, world_position.y * 2.0)) - 0.5);
		float glass = step(max(pane.x * 1.3, pane.y), 0.3) * windows * (1.0 - broken);
		float lit = step(0.52, hash(floor(vec3(inside.x * 2.0, inside.y * 2.0, inside.z * 2.0))));
		color = mix(color, wall_color * 0.45, glass * (1.0 - lit));
		EMISSION = window_color * glass * lit * 0.85;
		// Terrain that can be destroyed has diagonal stripes.
		float stripe = step(0.72, fract((across + world_position.y) * 2.0));
		color = mix(color, line_color * 0.8, stripe * broken * 0.6);
		float seam = smoothstep(0.47, 0.5, abs(cell.y - 0.5));
		ALBEDO = mix(color, line_color, seam * 0.25);
	}
}

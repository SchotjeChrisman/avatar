shader_type sky;
// What the tiger reflects and is softly lit by: a warm room with a large window.
// Never seen itself.

float panel(vec3 direction, vec3 middle, vec2 size) {
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), middle));
	vec3 up = cross(middle, side);
	vec2 place = abs(vec2(dot(direction, side), dot(direction, up))) - size;
	return step(0.0, dot(direction, middle)) * smoothstep(0.04, -0.04, max(place.x, place.y));
}

void sky() {
	vec3 room = mix(vec3(0.20, 0.15, 0.12), vec3(0.62, 0.66, 0.74), smoothstep(-0.5, 0.9, EYEDIR.y));
	room += vec3(6.0, 5.6, 5.0) * panel(EYEDIR, normalize(vec3(-0.55, 0.6, 0.75)), vec2(0.24, 0.3));
	room += vec3(1.2, 1.4, 1.7) * panel(EYEDIR, normalize(vec3(0.9, 0.25, 0.4)), vec2(0.15, 0.4));
	COLOR = room;
}

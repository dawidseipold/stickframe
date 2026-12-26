shader_type canvas_item;
// Shows the effects a cut clip left behind (#234): takes the figure (its two shades and the black of
// the weapon) out of the picture, inside the box where the figure is.

uniform vec4 box; // left, top, right, bottom, in the picture's pixels
uniform vec4 near_shade;
uniform vec4 far_shade;

const float SAME = 0.5 / 255.0;

bool is_same(vec3 a, vec3 b) {
	return all(lessThan(abs(a - b), vec3(SAME)));
}

void fragment() {
	vec4 seen = texture(TEXTURE, UV);
	vec2 at = UV / TEXTURE_PIXEL_SIZE;
	bool inside = at.x >= box.x && at.y >= box.y && at.x < box.z && at.y < box.w;
	if (inside && (is_same(seen.rgb, vec3(0.0)) || is_same(seen.rgb, near_shade.rgb) || is_same(seen.rgb, far_shade.rgb))) {
		seen.a = 0.0;
	}
	COLOR = seen;
}

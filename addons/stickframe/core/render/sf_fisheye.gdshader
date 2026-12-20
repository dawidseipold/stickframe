shader_type canvas_item;
// Fisheye post pass (docs/CAMERA_DIRECTOR.md §2, #35): barrel distortion of a camera's image.
// strength 0 = untouched, 1 = strong barrel. The centre stays, the corners bend inwards; the edge is
// zoomed so no empty border shows. Nearest-friendly: it only moves where each pixel is read from.

uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float aspect = 1.7777;

vec2 barrel(vec2 uv) {
	vec2 p = (uv - 0.5) * vec2(aspect, 1.0);
	float r2 = dot(p, p);
	float k = strength * 0.6;
	// Scale so the corner of the frame still reads the corner of the image.
	float corner = dot(vec2(aspect * 0.5, 0.5), vec2(aspect * 0.5, 0.5));
	float fit = 1.0 / (1.0 + k * corner);
	p *= (1.0 + k * r2) * fit;
	return p / vec2(aspect, 1.0) + 0.5;
}

void fragment() {
	COLOR = texture(TEXTURE, barrel(UV));
}

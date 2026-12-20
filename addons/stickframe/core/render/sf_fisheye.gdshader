shader_type canvas_item;
// Lens post pass of a camera's image (docs/CAMERA_DIRECTOR.md §2-3, #35, #36):
// - strength: fisheye barrel distortion, 0 = untouched, 1 = strong. The centre stays, the corners
//   bend inwards; the edge is zoomed so no empty border shows. It only moves where each pixel is read
//   from, so nearest-filtered pixels stay pixels.
// - smear: the sideways smear of a whip pan, 0..1 (flat colour taps, no soft blur on still shots).
// - flash: a smash cut's flash, 0..1, mixes towards flash_colour.

uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float aspect = 1.7777;
uniform float smear : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_colour : source_color = vec4(1.0);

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
	vec2 uv = barrel(UV);
	vec4 c = texture(TEXTURE, uv);
	if (smear > 0.001) {
		vec4 sum = c;
		for (int i = 1; i <= 8; i++) {
			float o = float(i) / 8.0 * smear * 0.12;
			sum += texture(TEXTURE, uv + vec2(o, 0.0));
			sum += texture(TEXTURE, uv - vec2(o, 0.0));
		}
		c = sum / 17.0;
	}
	c.rgb = mix(c.rgb, flash_colour.rgb, clamp(flash, 0.0, 1.0));
	// A flash covers a transparent (green-screen) render too.
	c.a = mix(c.a, 1.0, clamp(flash, 0.0, 1.0));
	COLOR = c;
}

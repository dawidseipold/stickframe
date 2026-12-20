shader_type canvas_item;
// Flat silhouette of a fighter's sprite for impact frames (#33): every covered pixel in one colour
// (mode 0), or only its outline (mode 1, the ink frame). No blending: alpha is cut at 0.5.

uniform vec4 fill : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform int mode = 0;

void fragment() {
	float a = step(0.5, texture(TEXTURE, UV).a);
	if (mode == 1) {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float inside = step(0.5, texture(TEXTURE, UV + vec2(px.x, 0.0)).a) * step(0.5, texture(TEXTURE, UV - vec2(px.x, 0.0)).a)
			* step(0.5, texture(TEXTURE, UV + vec2(0.0, px.y)).a) * step(0.5, texture(TEXTURE, UV - vec2(0.0, px.y)).a);
		a *= 1.0 - inside;
	}
	COLOR = vec4(fill.rgb, a);
}

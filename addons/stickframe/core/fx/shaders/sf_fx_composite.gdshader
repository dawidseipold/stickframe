// Stickframe FX composite (docs/FX.md §2, issue #32): weapon trails behind, the pixel character
// (with its smear, made in the light pass) on top. Pixels stay pixels: no blending, no blur.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D character_tex : filter_nearest, repeat_disable;
uniform sampler2D trail_tex : filter_nearest, repeat_disable;
uniform bool use_trail = false;

void fragment() {
	ivec2 size = textureSize(character_tex, 0);
	ivec2 q = ivec2(floor(UV * vec2(size)));
	vec4 own = texelFetch(character_tex, q, 0);
	vec4 out_colour = own;
	if (out_colour.a < 0.5 && use_trail) {
		vec4 tr = texelFetch(trail_tex, q, 0);
		if (tr.a > 0.5) out_colour = vec4(tr.rgb, 1.0);
	}
	COLOR = out_colour.a > 0.5 ? vec4(out_colour.rgb, 1.0) : vec4(0.0);
}

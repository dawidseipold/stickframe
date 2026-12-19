// The blade's own smear (elongated in-between of the item, docs/FX.md §2): the area the blade swept
// since the previous drawing, filled with the item's flat colour, its old end broken into teeth of
// different lengths. Drawn in front of the power trail (wind, fire...).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://addons/stickframe/core/fx/shaders/sf_trail_common.gdshaderinc"

// Teeth across the blade at the old end.
uniform float teeth = 7.0;
// How uneven the teeth are.
uniform float jag = 0.7;
uniform vec4 blade_colour : source_color = vec4(0.02, 0.02, 0.02, 1.0);

void fragment() {
	float age = UV.x;
	float across = UV.y;
	float strength = COLOR.r;
	if (strength <= 0.001) {
		discard;
	}
	float d = float(sf_drawing());
	float tooth = floor(across * teeth);
	float h = sf_hash(vec3(tooth, d, float(seed) + 2.0));
	// The tip side sweeps further, so its teeth reach further back.
	float reach = strength * mix(1.0, h, jag) * mix(0.6, 1.0, across);
	if (age > reach) {
		discard;
	}
	ALBEDO = blade_colour.rgb;
}

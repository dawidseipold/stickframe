// Weapon trail style "wind" (plain steel): a fan of white streaks along the swing, each streak its
// own length with grey breaks and gaps, a bright leading edge. Changes on the stepped clock.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://addons/stickframe/core/fx/shaders/sf_trail_common.gdshaderinc"

// Streaks across the edge.
uniform float streaks = 22.0;
// Share of streaks left out.
uniform float gaps = 0.25;
// How ragged a streak's end is.
uniform float jag = 0.35;

void fragment() {
	float age = UV.x;
	float across = UV.y;
	float strength = COLOR.r;
	float d = float(sf_drawing());
	float band = floor(across * streaks);
	float h = sf_hash(vec3(band, d, float(seed)));
	float h2 = sf_hash(vec3(band * 1.7, d + 11.0, float(seed) + 3.0));
	// Longer streaks towards the tip, where the edge moves fastest.
	float reach = strength * mix(0.3, 1.0, h) * mix(0.55, 1.0, across);
	reach += jag * 0.25 * (sf_hash(vec3(band, floor(age * 12.0), d)) - 0.5);
	bool lead = age < 0.05 + 0.04 * across;
	if (!lead && (h2 < gaps || age > reach)) {
		discard;
	}
	float t = age / max(reach, 0.001);
	int top = colour_count - 1;
	int i = t < 0.35 ? top : t < 0.7 ? top - 1 : t < 0.9 ? top - 2 : 0;
	if (h > 0.8 && !lead) {
		i -= 1;
	}
	ALBEDO = sf_colour(lead ? top : i);
}

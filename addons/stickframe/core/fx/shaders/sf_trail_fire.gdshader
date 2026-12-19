// Weapon trail style "fire": flame tongues licking off the swept edge, hottest at the newest part,
// cooling to dark red at their ragged ends. Flat fire colours, stepped clock.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://addons/stickframe/core/fx/shaders/sf_trail_common.gdshaderinc"

// Flame tongues across the edge.
uniform float tongues = 9.0;
// How much longer a tongue's middle reaches than its sides.
uniform float lick = 0.45;

void fragment() {
	float age = UV.x;
	float across = UV.y;
	float strength = COLOR.r;
	float d = float(sf_drawing());
	float shift = sf_hash(vec3(d, float(seed), 7.0));
	float f = across * tongues + shift * 3.0;
	float cell = floor(f);
	float h = sf_hash(vec3(cell, d, float(seed)));
	float centre = 1.0 - abs(fract(f) - 0.5) * 2.0;
	float reach = strength * (0.35 + lick * centre * mix(0.5, 1.2, h));
	// Torn ends: blocks of the tongue drop out near its tip.
	float tear = sf_hash(vec3(cell, floor(age * 16.0), d + 5.0));
	if (age > reach || age > reach * 0.75 && tear < 0.45) {
		discard;
	}
	float t = age / max(reach, 0.001);
	int top = colour_count - 1;
	int i = top - int(floor(t * float(colour_count) * 0.999 + h * 0.6));
	ALBEDO = sf_colour(i);
}

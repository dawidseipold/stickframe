// Weapon trail style "fire": the swept edge burns. Flame tongues taper and tear into loose licks as
// they age, the older part of the ribbon rises like hot air, the newest part is the hottest. Flat
// fire colours on a stepped clock, so it reads as drawn fire, not a gradient.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://addons/stickframe/core/fx/shaders/sf_trail_common.gdshaderinc"

// Flame tongues across the edge.
uniform float tongues = 9.0;
// How much longer a tongue's middle reaches than its sides.
uniform float lick = 0.45;
// How far the oldest part rises (metres).
uniform float lift = 0.18;
// How much the tongues tear into loose pieces with age (0-1).
uniform float tear = 0.7;
// Pieces along a tongue.
uniform float pieces = 7.0;

void vertex() {
	VERTEX.y += lift * UV.x * UV.x;
}

void fragment() {
	float age = UV.x;
	float across = UV.y;
	float strength = COLOR.r;
	if (strength <= 0.001) {
		discard;
	}
	float d = float(sf_drawing());
	float shift = sf_hash(vec3(d, float(seed), 7.0));
	float f = across * tongues + shift * 3.0;
	float cell = floor(f);
	float h = sf_hash(vec3(cell, d, float(seed)));
	float side = abs(fract(f) - 0.5) * 2.0;
	float reach = strength * (0.35 + lick * (1.0 - side) * mix(0.5, 1.2, h));
	float t = age / max(reach, 0.001);
	// Tongues taper towards their ends.
	if (t > 1.0 || side > 1.0 - 0.6 * t * t) {
		discard;
	}
	// Older parts tear into loose licks.
	float piece = floor(age * pieces + h * 3.0);
	if (sf_hash(vec3(cell, piece, d + 5.0)) < tear * t * t) {
		discard;
	}
	float heat = 1.0 - t - 0.25 * side + 0.15 * (h - 0.5);
	int i = int(floor(clamp(heat, 0.0, 0.999) * float(colour_count)));
	ALBEDO = sf_colour(i);
}

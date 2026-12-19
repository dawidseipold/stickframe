// Weapon trail style "fire": the swept arc burns. A white-hot core right behind the blade, then
// yellow, orange and red towards the old end, a dark red rim on the tip side; the old end splits
// into tapering tongues that tear into loose licks and rise like hot air. Flat fire colours on a
// stepped clock, so it reads as drawn fire, not a gradient.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://addons/stickframe/core/fx/shaders/sf_trail_common.gdshaderinc"

// Flame tongues across the arc.
uniform float tongues = 5.0;
// How much longer a tongue's middle reaches than its sides.
uniform float lick = 0.5;
// How far the oldest part rises (metres).
uniform float lift = 0.18;
// How much the tongues tear into loose pieces with age (0-1).
uniform float tear = 0.75;
// Pieces along a tongue.
uniform float pieces = 5.0;
// Width of the dark rim on the tip side.
uniform float rim = 0.08;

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
	// A solid body first, tongues only past it.
	float body = strength * 0.4 * mix(0.85, 1.0, across);
	float reach = body + strength * lick * (1.0 - side) * mix(0.4, 1.0, h);
	if (age > reach) {
		discard;
	}
	float t = age / max(reach, 0.001);
	if (age > body) {
		float u = (age - body) / max(reach - body, 0.001);
		if (side > 1.0 - 0.8 * u) {
			discard;
		}
		float piece = floor(age * pieces * 3.0 + h * 3.0);
		if (sf_hash(vec3(cell, piece, d + 5.0)) < tear * u * u) {
			discard;
		}
	}
	float heat = 1.0 - t - 0.15 * side + 0.1 * (h - 0.5);
	int i = int(floor(clamp(heat, 0.0, 0.999) * float(colour_count)));
	if (across > 1.0 - rim) {
		i = min(i, 1);
	}
	ALBEDO = sf_colour(i);
}

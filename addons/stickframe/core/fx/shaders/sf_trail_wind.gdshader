// Weapon trail style "wind" (plain steel): a broad swept arc, brightest just behind the blade and
// cooling to grey towards its old end, edged by a darker rim on the tip side. The old end breaks
// into teeth and a few dry-brush gaps (kasure); band edges wander slowly, never hair-thin lines.
// Changes on the stepped clock.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://addons/stickframe/core/fx/shaders/sf_trail_common.gdshaderinc"

// Teeth across the old end.
uniform float teeth = 6.0;
// How uneven the teeth are.
uniform float jag = 0.55;
// Dry-brush gaps in the old part (0-1).
uniform float gaps = 0.35;
// Gap streaks across the arc.
uniform float streaks = 14.0;
// Width of the darker rim on the tip side (share of the width).
uniform float rim = 0.1;

float wander(float x, float d) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(sf_hash(vec3(i, d, float(seed))), sf_hash(vec3(i + 1.0, d, float(seed))), f);
}

void fragment() {
	float age = UV.x;
	float across = UV.y;
	float strength = COLOR.r;
	if (strength <= 0.001) {
		discard;
	}
	float d = float(sf_drawing());
	float tooth = floor(across * teeth);
	float h = sf_hash(vec3(tooth, d, float(seed) + 9.0));
	float reach = strength * mix(0.45, 1.0, across) * mix(1.0, 0.45 + 0.55 * h, jag) * (0.85 + 0.3 * wander(across * 3.0, d));
	float t = age / max(reach, 0.001);
	if (t > 1.0) {
		discard;
	}
	float streak = floor(across * streaks);
	if (t > 0.5 && sf_hash(vec3(streak, d + 3.0, float(seed))) < gaps * (t - 0.5) * 2.0) {
		discard;
	}
	int top = colour_count - 1;
	float band = t + 0.18 * (wander(across * 5.0 + 11.0, d) - 0.5);
	int i = band < 0.3 ? top : band < 0.6 ? top - 1 : band < 0.85 ? top - 2 : top - 3;
	if (across > 1.0 - rim * (1.0 - 0.5 * t)) {
		i = min(i, top - 2);
	}
	ALBEDO = sf_colour(i);
}

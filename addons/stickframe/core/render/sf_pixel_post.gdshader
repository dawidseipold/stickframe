// Stickframe pixel look, pass 2 (docs/RENDERING.md §3): one output pixel per factor × factor block
// of the light pass. A block is empty unless at least half of it is covered; an item or eye pixel
// wins when it covers more than half of the covered part; otherwise the mean light of the body
// pixels is dimmed, cut into `levels` steps and looked up in the character's ramp. No filtering,
// no anti-aliasing: every output pixel is one flat palette colour. An optional outline (#24) colours
// the empty pixels that touch the silhouette.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D light_pass : filter_nearest, repeat_disable;
uniform int factor = 4;
uniform int levels = 8;
uniform float light_power = 1.15;
uniform float light_scale = 0.88;
// The ramp: colours at fixed stops from darkest to brightest (SFPalette).
uniform vec4 ramp_colours[5];
uniform float ramp_stops[5];
uniform vec4 item_colour = vec4(0.02, 0.02, 0.02, 1.0);
uniform vec4 eye_colour = vec4(0.0, 0.0, 0.0, 1.0);
// Optional one-pixel outline around the silhouette (#24): an empty pixel next to a covered one.
uniform bool outline_enabled = false;
uniform vec4 outline_colour = vec4(0.0, 0.0, 0.0, 1.0);

const int MAX_FACTOR = 8;

vec4 ramp(float x) {
	for (int i = 0; i < 4; i++) {
		if (x <= ramp_stops[i + 1]) {
			float t = (x - ramp_stops[i]) / max(ramp_stops[i + 1] - ramp_stops[i], 1e-5);
			return mix(ramp_colours[i], ramp_colours[i + 1], clamp(t, 0.0, 1.0));
		}
	}
	return ramp_colours[4];
}

// Whether the block of [cell] counts as covered (at least half of its light-pass pixels).
bool is_covered(ivec2 cell, int f, ivec2 cells) {
	if (cell.x < 0 || cell.y < 0 || cell.x >= cells.x || cell.y >= cells.y) return false;
	int covered = 0;
	for (int j = 0; j < MAX_FACTOR; j++) {
		if (j >= f) break;
		for (int i = 0; i < MAX_FACTOR; i++) {
			if (i >= f) break;
			if (texelFetch(light_pass, cell * f + ivec2(i, j), 0).a >= 0.5) covered++;
		}
	}
	return covered * 2 >= f * f;
}

void fragment() {
	int f = clamp(factor, 1, MAX_FACTOR);
	ivec2 size = textureSize(light_pass, 0);
	ivec2 cell = ivec2(floor(UV * vec2(size / f)));
	int covered = 0;
	int items = 0;
	int eyes = 0;
	int body = 0;
	float light = 0.0;
	for (int j = 0; j < MAX_FACTOR; j++) {
		if (j >= f) break;
		for (int i = 0; i < MAX_FACTOR; i++) {
			if (i >= f) break;
			vec4 s = texelFetch(light_pass, cell * f + ivec2(i, j), 0);
			if (s.a < 0.5) continue;
			covered++;
			if (s.g > 0.9) {
				items++;
			} else if (s.g > 0.3) {
				eyes++;
			} else {
				body++;
				float v = pow(s.r, 1.0 / 2.2);
				light += clamp(pow(v, light_power) * light_scale, 0.0, 1.0);
			}
		}
	}
	if (covered * 2 < f * f) {
		COLOR = vec4(0.0);
		if (outline_enabled) {
			ivec2 cells = size / f;
			if (is_covered(cell + ivec2(1, 0), f, cells) || is_covered(cell - ivec2(1, 0), f, cells)
					|| is_covered(cell + ivec2(0, 1), f, cells) || is_covered(cell - ivec2(0, 1), f, cells)) {
				COLOR = vec4(outline_colour.rgb, 1.0);
			}
		}
	} else if (items * 2 > covered) {
		COLOR = vec4(item_colour.rgb, 1.0);
	} else if (eyes * 2 > covered || body == 0) {
		COLOR = vec4(eyes > 0 ? eye_colour.rgb : item_colour.rgb, 1.0);
	} else {
		float v = light / float(body);
		int step = min(levels - 1, int(v * float(levels)));
		COLOR = vec4(ramp((float(step) + 0.5) / float(levels)).rgb, 1.0);
	}
}

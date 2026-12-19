// Stickframe FX composite (docs/FX.md §2, issue #32): weapon trails behind, the pixel character
// on top, and the body smear made from the character's own pixels.
//
// Body smear: every body part's velocity comes from the nearest bone segment (projected joints and
// their velocities in art pixels per tick, from SFFxView). Behind a moving part's trailing edge,
// its pixels are pulled out into streaks across the motion: each streak (a band `streak_width`
// pixels wide across the motion) gets its own length from a seeded hash that changes on the stepped
// clock, some bands are gaps and some cut into the silhouette instead. The end of a streak takes
// the dark ramp colour. Pixels stay pixels: no blending, no blur.
shader_type canvas_item;
render_mode unshaded;

const int MAX_SEGMENTS = 40;

uniform sampler2D character_tex : filter_nearest, repeat_disable;
uniform sampler2D trail_tex : filter_nearest, repeat_disable;
uniform bool use_trail = false;

uniform bool smear_on = false;
uniform int segment_count = 0;
// xy = start joint, zw = end joint (art px, y down).
uniform vec4 segment_points[MAX_SEGMENTS];
// xy = start joint velocity, zw = end joint velocity (art px per tick).
uniform vec4 segment_velocities[MAX_SEGMENTS];
uniform float threshold = 1.6;
uniform float full_speed = 5.0;
uniform int max_length = 12;
uniform int max_cut = 2;
uniform int streak_width = 2;
uniform float gaps = 0.3;
uniform float dark_tail = 0.25;
uniform int drawing = 0;
uniform int seed = 1;
uniform vec4 item_colour = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 eye_colour = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 dark_colour = vec4(0.0, 0.0, 0.0, 1.0);

const float CUT_SHARE = 0.3;

float hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

ivec2 tex_size() {
	return textureSize(character_tex, 0);
}

vec4 pixel(ivec2 p) {
	ivec2 s = tex_size();
	if (p.x < 0 || p.y < 0 || p.x >= s.x || p.y >= s.y) return vec4(0.0);
	return texelFetch(character_tex, p, 0);
}

bool same(vec4 a, vec4 b) {
	return distance(a.rgb, b.rgb) < 0.004;
}

bool is_body(vec4 c) {
	return c.a > 0.5 && !same(c, item_colour);
}

// Velocity at art pixel centre `p` from the nearest bone segment.
vec2 velocity_at(vec2 p) {
	float best = 1e9;
	vec2 v = vec2(0.0);
	for (int i = 0; i < MAX_SEGMENTS; i++) {
		if (i >= segment_count) break;
		vec2 a = segment_points[i].xy;
		vec2 b = segment_points[i].zw;
		vec2 ab = b - a;
		float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-4), 0.0, 1.0);
		float d = distance(p, a + ab * t);
		if (d < best) {
			best = d;
			v = mix(segment_velocities[i].xy, segment_velocities[i].zw, t);
		}
	}
	return v;
}

float power_of(float speed) {
	return clamp((speed - threshold) / max(full_speed - threshold, 0.001), 0.0, 1.0);
}

// Band across the motion through pixel centre `p`, and its two hashes.
vec2 band_hashes(vec2 p, vec2 dir) {
	vec2 perp = vec2(-dir.y, dir.x);
	float band = floor(dot(p, perp) / float(max(streak_width, 1)));
	// Quantised direction so a band keeps its pattern while the direction wobbles a little.
	float heading = floor((atan(dir.y, dir.x) + 3.1416) / 0.5);
	return vec2(hash3(vec3(band, float(drawing), float(seed) + heading)), hash3(vec3(band * 1.37 + 5.0, float(drawing) + 17.0, float(seed))));
}

vec4 body_smear(ivec2 q, vec4 own) {
	vec2 qc = vec2(q) + 0.5;
	vec2 v = velocity_at(qc);
	float speed = length(v);
	float power = power_of(speed);
	if (power <= 0.0) return own;
	vec2 dir = v / speed;
	if (is_body(own)) {
		// Cut into the silhouette at the trailing edge.
		if (max_cut <= 0) return own;
		vec2 h = band_hashes(qc, dir);
		if (h.y < gaps || h.x >= CUT_SHARE) return own;
		int depth = int(round(float(max_cut) * power * (0.4 + 0.6 * h.x / CUT_SHARE)));
		for (int t = 1; t <= 12; t++) {
			if (t > depth) break;
			vec4 back = pixel(ivec2(floor(qc - dir * float(t))));
			if (!is_body(back)) return vec4(0.0);
		}
		return own;
	}
	if (own.a > 0.5) return own;
	// Empty pixel: is it inside the streak behind a trailing edge? Walk towards the motion.
	for (int t = 1; t <= 48; t++) {
		if (t > max_length) break;
		ivec2 p = ivec2(floor(qc + dir * float(t)));
		vec4 c = pixel(p);
		if (c.a < 0.5) continue;
		if (!is_body(c)) return own;
		vec2 pc = vec2(p) + 0.5;
		vec2 h = band_hashes(pc, dir);
		if (h.y < gaps || h.x < CUT_SHARE) return own;
		float pw = power_of(length(velocity_at(pc)));
		float len = float(max_length) * pw * mix(0.2, 1.0, (h.x - CUT_SHARE) / (1.0 - CUT_SHARE));
		if (float(t) > len) return own;
		bool tail = float(t) > len * (1.0 - dark_tail);
		return vec4(tail || same(c, eye_colour) ? dark_colour.rgb : c.rgb, 1.0);
	}
	return own;
}

void fragment() {
	ivec2 q = ivec2(floor(UV * vec2(tex_size())));
	vec4 own = pixel(q);
	vec4 out_colour = own;
	if (smear_on && segment_count > 0) {
		out_colour = body_smear(q, own);
	}
	if (out_colour.a < 0.5 && use_trail) {
		vec4 tr = texelFetch(trail_tex, q, 0);
		if (tr.a > 0.5) out_colour = vec4(tr.rgb, 1.0);
	}
	COLOR = out_colour.a > 0.5 ? vec4(out_colour.rgb, 1.0) : vec4(0.0);
}

// Stickframe FX composite (docs/FX.md §2, issue #32): weapon smears behind, the pixel character on
// top, and the body smear: wind streaks behind the trailing edge of the silhouette, the way the
// v44 prototype drew them (edge17), turned from scatter into gather so each pixel decides alone.
// Pixels stay pixels: no blending, no blur.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D character_tex : filter_nearest, repeat_disable;
uniform sampler2D trail_tex : filter_nearest, repeat_disable;
uniform bool use_trail = false;

// Joints on the art grid: xy = place (px), zw = speed since the previous drawing (px/tick).
uniform vec4 stations[32];
// Each joint's speed one drawing earlier (px/tick), for the bend of the streaks.
uniform vec2 station_before[32];
uniform int station_count = 0;
uniform float threshold = 2.0;
uniform float full_speed = 6.3;
uniform int tail = 7;
uniform int cut = 2;
uniform float wave = 0.6;
uniform float dark_end = 0.19;
uniform vec4 dark_colour : source_color = vec4(0.1, 0.05, 0.05, 1.0);
uniform vec4 item_colour : source_color = vec4(0.02, 0.02, 0.02, 1.0);
uniform vec4 eye_colour : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform int now_tick = 0;
// The whole character's travel (its anchor, px/tick): what a held item streaks with, since a weapon
// smear shows only the swing.
uniform vec2 travel = vec2(0.0);

// Fire power: simulated heat (fire_cells × fire_cells cells per art pixel) turned into pixel fire,
// and the heated blade (dark core, red-orange rim).
uniform bool use_fire = false;
uniform sampler2D fire_tex : filter_nearest, repeat_disable;
uniform int fire_cells = 2;
uniform float fire_stops[8];
uniform vec4 fire_colours[8] : source_color;
uniform int fire_colour_count = 0;
uniform vec4 rim_colours[2] : source_color;
uniform float blade_heat = 0.0;

const int MAX_TAIL = 32;
const int MAX_RUN = 28;

ivec2 tex_size() {
	return textureSize(character_tex, 0);
}

bool inside(ivec2 q) {
	ivec2 s = tex_size();
	return q.x >= 0 && q.y >= 0 && q.x < s.x && q.y < s.y;
}

vec4 at(ivec2 q) {
	return inside(q) ? texelFetch(character_tex, q, 0) : vec4(0.0);
}

bool same(vec3 a, vec3 b) {
	return all(lessThan(abs(a - b), vec3(0.01)));
}

bool is_item(ivec2 q) {
	vec4 c = at(q);
	return c.a > 0.5 && same(c.rgb, item_colour.rgb);
}

// Pixels that leave streaks: the body and held items (not the eyes).
bool is_body(ivec2 q) {
	vec4 c = at(q);
	return c.a > 0.5 && !same(c.rgb, eye_colour.rgb);
}

// Nearest joint to pixel q (its centre); returns its index.
int nearest(vec2 q) {
	float best = 1e20;
	int index = 0;
	for (int i = 0; i < 32; i++) {
		if (i >= station_count) break;
		vec2 d = stations[i].xy - q;
		float d2 = dot(d, d);
		if (d2 < best) {
			best = d2;
			index = i;
		}
	}
	return index;
}

// The streak of body pixel q (edge pixel facing away from the motion): x = how many pixels it
// reaches behind q (0 = none), y = how many it cuts into the body; motion = q's motion axis sign.
vec2 streak(ivec2 q, out ivec2 motion, out float bend) {
	motion = ivec2(0);
	bend = 0.0;
	int index = nearest(vec2(q) + 0.5);
	vec4 st = stations[index];
	bool item = is_item(q);
	vec2 v = item ? travel : st.zw;
	float speed = length(v);
	float power = clamp((speed - threshold) / max(full_speed, 0.001), 0.0, 1.0);
	if (power <= 0.0) return vec2(0.0);
	bool horizontal = abs(v.x) >= abs(v.y);
	ivec2 s = horizontal ? ivec2(int(sign(v.x)), 0) : ivec2(0, int(sign(v.y)));
	motion = s;
	// Only a trailing edge: the pixel behind must be empty.
	if (at(q - s).a > 0.5) return vec2(0.0);
	int run = 1;
	for (int k = 1; k < MAX_RUN; k++) {
		if (!is_body(q + s * k)) break;
		run++;
	}
	if (run < 3) return vec2(0.0);
	vec2 u0 = item ? travel : station_before[index];
	float acc = clamp((speed - length(u0)) / 8.3, -1.0, 1.0);
	float phase = float(now_tick) * 0.617 + float(index) * 0.93;
	float transverse = horizontal ? float(q.y) + 0.5 - st.y : float(q.x) + 0.5 - st.x;
	float u = transverse + wave * (2.5 * sin(phase) + 1.4 * sin(phase * 0.61 + acc));
	float w = 0.64 * cos(u * 2.31) + 0.36 * cos(u * 1.12 + phase * 0.47);
	float width = -0.43 - wave * (0.12 * sin(phase * 1.27) + 0.06 * acc);
	float inner = round(float(cut) * power * clamp((-w - 0.37) * 1.85, 0.0, 1.0));
	inner = min(inner, floor(float(run) * 0.45));
	float len = 0.0;
	if (w >= width) {
		len = round(float(tail) * power * clamp(0.19 + 0.79 * pow((w - width) / (1.0 - width), 1.4) + 0.12 * acc, 0.0, 1.0));
	}
	vec2 curve_v = horizontal ? vec2(u0.y - v.y, 0.0) : vec2(u0.x - v.x, 0.0);
	bend = clamp(curve_v.x / speed, -0.65, 0.65);
	return vec2(len, inner);
}

// Mean heat of the cells under art pixel p.
float fire_heat(ivec2 p) {
	float sum = 0.0;
	for (int j = 0; j < 4; j++) {
		if (j >= fire_cells) break;
		for (int i = 0; i < 4; i++) {
			if (i >= fire_cells) break;
			sum += texelFetch(fire_tex, p * fire_cells + ivec2(i, j), 0).r;
		}
	}
	return sum / float(fire_cells * fire_cells);
}

// Distance (1 or 2) from an item pixel to the item's outline, 0 when deeper inside.
int rim_depth(ivec2 p) {
	for (int r = 1; r <= 2; r++) {
		if (!is_item(p + ivec2(r, 0)) || !is_item(p - ivec2(r, 0)) || !is_item(p + ivec2(0, r)) || !is_item(p - ivec2(0, r))) {
			return r;
		}
	}
	return 0;
}

void fragment() {
	ivec2 size = tex_size();
	ivec2 p = ivec2(floor(UV * vec2(size)));
	vec4 own = texelFetch(character_tex, p, 0);
	vec4 out_colour = own;
	if (station_count > 0) {
		if (own.a > 0.5) {
			// Dark cuts into the trailing edge: look back along each axis for the edge pixel.
			if (is_body(p) && !is_item(p) && cut > 0) {
				for (int dir = 0; dir < 4; dir++) {
					ivec2 d = dir == 0 ? ivec2(1, 0) : dir == 1 ? ivec2(-1, 0) : dir == 2 ? ivec2(0, 1) : ivec2(0, -1);
					for (int t = 0; t < 8; t++) {
						if (t >= cut) break;
						ivec2 q = p - d * t;
						if (!is_body(q)) break;
						if (at(q - d).a > 0.5) continue;
						ivec2 m;
						float b;
						vec2 s = streak(q, m, b);
						if (m == d && float(t) < s.y) out_colour = vec4(0.0, 0.0, 0.0, 1.0);
						break;
					}
				}
			}
		} else {
			// A streak pixel: the first character pixel ahead along an axis is a body edge pixel
			// moving that way, and its streak reaches back this far.
			for (int dir = 0; dir < 4; dir++) {
				ivec2 d = dir == 0 ? ivec2(1, 0) : dir == 1 ? ivec2(-1, 0) : dir == 2 ? ivec2(0, 1) : ivec2(0, -1);
				for (int t = 1; t <= MAX_TAIL; t++) {
					if (t > tail) break;
					ivec2 q = p + d * t;
					if (!inside(q)) break;
					vec4 c = at(q);
					if (c.a < 0.5) continue;
					if (!is_body(q)) break;
					ivec2 m;
					float b;
					vec2 s = streak(q, m, b);
					if (m == d && float(t) <= s.x) {
						out_colour = float(t) > s.x * (1.0 - dark_end) ? vec4(dark_colour.rgb, 1.0) : vec4(c.rgb, 1.0);
					}
					break;
				}
				if (out_colour.a > 0.5) break;
			}
		}
	}
	if (use_fire && blade_heat > 0.3 && own.a > 0.5 && is_item(p)) {
		int r = rim_depth(p);
		if (r == 1) out_colour = vec4(rim_colours[0].rgb, 1.0);
		else if (r == 2 && blade_heat > 0.6) out_colour = vec4(rim_colours[1].rgb, 1.0);
	}
	if (out_colour.a < 0.5 && use_fire) {
		float h = fire_heat(p);
		int level = -1;
		for (int i = 0; i < 8; i++) {
			if (i >= fire_colour_count) break;
			if (h >= fire_stops[i]) level = i;
		}
		if (level >= 0) out_colour = vec4(fire_colours[level].rgb, 1.0);
	}
	if (out_colour.a < 0.5 && use_trail) {
		vec4 tr = texelFetch(trail_tex, p, 0);
		if (tr.a > 0.5) out_colour = vec4(tr.rgb, 1.0);
	}
	COLOR = out_colour.a > 0.5 ? vec4(out_colour.rgb, 1.0) : vec4(0.0);
}

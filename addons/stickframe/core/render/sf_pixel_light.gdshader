// Stickframe pixel look, pass 1 (docs/RENDERING.md §2): light written as a value, not a colour.
// Red = light (stored as pow(I, 2.2) so the post pass reads I back the same way the approved
// look tools did), green = part (0 body, 0.5 eye, 1 item). The post pass (sf_pixel_post) turns
// blocks of this into pixels of the character's ramp.
//
// Smear (docs/FX.md §2, issue #32, set by SFFxView): an elongated in-between. Each vertex knows
// where it was at a few moments back along the motion (its bones' or its item's past transforms);
// a fast vertex on the side facing away from the motion is pulled back along that path, by a
// length that differs per tooth across the motion, so the trailing edge breaks into a jagged smear
// of the body's own shaded colour. Slow parts never move.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

// The light is fixed to the character, not to the world or the camera: it comes from in front of
// him, from above and a little from his right, so turning him shows the other side in shadow.
uniform vec3 character_forward = vec3(1.0, 0.0, 0.0);
uniform vec3 character_right = vec3(0.0, 0.0, 1.0);
uniform float part = 0.0;
uniform float fill = 0.12;
uniform float key_strength = 0.6;
uniform float key_up = 0.7;
uniform float key_side = 0.35;
uniform vec2 key_range = vec2(-0.45, 0.95);
// Soft form light from the viewer's upper left (view space), so volumes read from every angle.
uniform float form_strength = 0.28;
uniform vec3 form_direction = vec3(-0.4, 0.6, 0.7);

// --- Smear ---
const int SMEAR_STRIDE = 32;
const int SMEAR_MAX_STEPS = 4;
uniform bool smear_on = false;
// Past moments along the motion (1-4); step j is j / smear_steps of the way back.
uniform int smear_steps = 4;
// World transforms taking a point from now to step j: smear_past[(j - 1) * 32 + index]. Index =
// bone for skinned meshes, smear_rigid_index for rigid ones (items, eyes).
uniform mat4 smear_past[128];
uniform int smear_rigid_index = -1;
// Ticks between now and the first step back (speeds are measured over it).
uniform float smear_step_time = 1.0;
// Metres per art pixel (speeds in art px per tick).
uniform float smear_pixel = 0.0256;
uniform float smear_threshold = 2.5;
uniform float smear_full = 8.5;
uniform float smear_tooth = 0.05;
uniform float smear_jag = 0.8;
uniform float smear_bias = 1.6;
uniform int smear_drawing = 0;
uniform int smear_seed = 1;
uniform vec3 smear_view = vec3(0.0, 0.0, 1.0);
// How much each index (bone, then rigid twins) may smear: anime keeps the head and torso readable
// and smears the hands, feet and weapon most.
uniform float smear_weight[32];
// Longest pull back (metres), so a smear never loses the part's shape.
uniform float smear_max = 0.4;

varying vec3 world_normal;

float smear_hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float smear_part_weight(uvec4 bones, vec4 weights) {
	if (smear_rigid_index >= 0) {
		return smear_weight[smear_rigid_index];
	}
	return smear_weight[int(bones.x)] * weights.x + smear_weight[int(bones.y)] * weights.y
		+ smear_weight[int(bones.z)] * weights.z + smear_weight[int(bones.w)] * weights.w;
}

mat4 smear_matrix(int step, uvec4 bones, vec4 weights) {
	int base = (step - 1) * SMEAR_STRIDE;
	if (smear_rigid_index >= 0) {
		return smear_past[base + smear_rigid_index];
	}
	return smear_past[base + int(bones.x)] * weights.x + smear_past[base + int(bones.y)] * weights.y
		+ smear_past[base + int(bones.z)] * weights.z + smear_past[base + int(bones.w)] * weights.w;
}

void vertex() {
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	if (smear_on && smear_steps > 0) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		uvec4 bones = BONE_INDICES;
		vec4 weights = BONE_WEIGHTS;
		float wsum = weights.x + weights.y + weights.z + weights.w;
		if (wsum > 0.0) weights /= wsum;
		vec3 path[SMEAR_MAX_STEPS + 1];
		path[0] = wp;
		int steps = min(smear_steps, SMEAR_MAX_STEPS);
		for (int j = 1; j <= SMEAR_MAX_STEPS; j++) {
			if (j > steps) break;
			path[j] = (smear_matrix(j, bones, weights) * vec4(wp, 1.0)).xyz;
		}
		vec3 v = (wp - path[1]) / max(smear_step_time, 0.001);
		float speed = length(v) / smear_pixel;
		float power = clamp((speed - smear_threshold) / max(smear_full - smear_threshold, 0.001), 0.0, 1.0);
		power *= smear_part_weight(bones, weights);
		if (power > 0.0) {
			vec3 dir = v / length(v);
			float trailing = clamp(-dot(normalize(world_normal), dir) * smear_bias, 0.0, 1.0);
			vec3 across_axis = cross(dir, smear_view);
			float across_len = length(across_axis);
			across_axis = across_len > 1e-4 ? across_axis / across_len : vec3(0.0, 1.0, 0.0);
			float tooth = floor(dot(wp, across_axis) / max(smear_tooth, 1e-4));
			float h = smear_hash(vec3(tooth, float(smear_drawing), float(smear_seed)));
			float amount = power * trailing * mix(1.0, h, smear_jag) * float(steps);
			int seg = min(int(floor(amount)), steps - 1);
			float f = clamp(amount - float(seg), 0.0, 1.0);
			vec3 p = mix(path[seg], path[seg + 1], f);
			float pulled = distance(p, wp);
			if (pulled > smear_max) {
				p = wp + (p - wp) * (smear_max / pulled);
			}
			VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
		}
	}
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 key_direction = normalize(normalize(character_forward) + vec3(0.0, key_up, 0.0) + normalize(character_right) * key_side);
	float key = dot(n, key_direction);
	float form = max(0.0, dot(normalize(NORMAL), normalize(form_direction)));
	float light = clamp(fill + key_strength * smoothstep(key_range.x, key_range.y, key) + form_strength * form, 0.0, 1.0);
	ALBEDO = vec3(pow(light, 2.2), part, 0.0);
}

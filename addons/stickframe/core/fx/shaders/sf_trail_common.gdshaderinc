// Shared by the trail styles (SFTrailStyle). Flat colours only: a style picks an index into
// `colours`, never blends. `now_tick` and `step_ticks` give the stepped clock (patterns change on
// twos by default), `seed` keeps every trail different but reproducible.
uniform vec4 colours[8];
uniform int colour_count = 4;
uniform int step_ticks = 2;
uniform int now_tick = 0;
uniform int seed = 1;

float sf_hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

int sf_drawing() {
	return now_tick / max(step_ticks, 1);
}

vec3 sf_colour(int i) {
	return colours[clamp(i, 0, max(colour_count - 1, 0))].rgb;
}

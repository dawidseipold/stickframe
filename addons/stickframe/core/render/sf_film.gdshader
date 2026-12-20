shader_type canvas_item;
// Film pass over a camera's picture (docs/CAMERA_DIRECTOR.md §4-5, #37): reads the screen behind it
// and applies, in this order, chromatic split, radial blur, grade (tint, LUT), threshold, negative,
// speed lines, grain, vignette, then the shutter on top. Every strength 0 = untouched.
// Deterministic: grain and speed lines come from seeds and the scene tick.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
// Read the drawn item's own texture instead of the screen (the renderer: keeps a transparent render's
// alpha, which a screen read loses).
uniform bool from_texture = false;
uniform float aspect = 1.7777;
uniform float tick = 0.0;
uniform float chromatic = 0.0;
uniform float radial_blur = 0.0;
uniform float grade = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform bool use_lut = false;
uniform sampler2D lut : filter_linear;
uniform float threshold = 0.0;
uniform float threshold_cut = 0.5;
uniform float negative = 0.0;
uniform float speed_lines = 0.0;
uniform vec4 speed_colour : source_color = vec4(1.0);
uniform float speed_seed = 1.0;
uniform float grain = 0.0;
uniform float grain_seed = 1.0;
uniform float vignette = 0.0;
uniform float shutter = 0.0;
uniform int shutter_shape = 1; // 0 iris, 1 blades
uniform int shutter_blades = 6;
uniform vec4 shutter_colour : source_color = vec4(0.0, 0.0, 0.0, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec3 apply_lut(vec3 c) {
	// A horizontal strip of N blocks of N x N (N = texture height).
	vec2 size = vec2(textureSize(lut, 0));
	float n = size.y;
	float b = clamp(c.b, 0.0, 1.0) * (n - 1.0);
	float b0 = floor(b);
	float b1 = min(b0 + 1.0, n - 1.0);
	vec2 inner = (clamp(c.rg, 0.0, 1.0) * (n - 1.0) + 0.5) / size;
	vec3 x0 = texture(lut, vec2(b0 * n / size.x, 0.0) + inner).rgb;
	vec3 x1 = texture(lut, vec2(b1 * n / size.x, 0.0) + inner).rgb;
	return mix(x0, x1, b - b0);
}

void fragment() {
	vec2 uv = from_texture ? UV : SCREEN_UV;
	vec2 centred = (UV - 0.5) * vec2(aspect, 1.0);
	vec4 base = from_texture ? texture(TEXTURE, uv) : texture(screen_texture, uv);
	vec3 c = base.rgb;
	// Transparent (green-screen) renders keep their alpha; only a closed shutter covers it.
	float alpha = base.a;
	if (chromatic > 0.001) {
		vec2 dir = (UV - 0.5) * chromatic * 0.012;
		c.r = from_texture ? texture(TEXTURE, uv + dir).r : texture(screen_texture, uv + dir).r;
		c.b = from_texture ? texture(TEXTURE, uv - dir).b : texture(screen_texture, uv - dir).b;
	}
	if (radial_blur > 0.001) {
		vec3 sum = c;
		for (int i = 1; i <= 10; i++) {
			vec2 p = mix(uv, vec2(0.5) + (uv - vec2(0.5)) * 0.85, float(i) / 10.0 * radial_blur);
			sum += from_texture ? texture(TEXTURE, p).rgb : texture(screen_texture, p).rgb;
		}
		c = sum / 11.0;
	}
	if (grade > 0.001) {
		vec3 graded = c * tint.rgb;
		if (use_lut) {
			graded = apply_lut(c);
		}
		c = mix(c, graded, grade);
	}
	if (threshold > 0.001) {
		float l = dot(c, vec3(0.299, 0.587, 0.114));
		vec3 two = l > threshold_cut ? vec3(1.0) : vec3(0.0);
		c = mix(c, two, threshold);
	}
	if (negative > 0.001) {
		c = mix(c, vec3(1.0) - c, negative);
	}
	if (speed_lines > 0.001) {
		float angle = atan(centred.y, centred.x);
		float r = length(centred);
		float slot = floor((angle + 3.14159) / 6.28318 * 90.0);
		float h = hash(vec2(slot, floor(tick * 0.5) + speed_seed));
		float inner = mix(0.95, 0.35, speed_lines) + h * 0.25;
		float on = step(0.55, h) * step(inner, r);
		c = mix(c, speed_colour.rgb, on);
	}
	if (grain > 0.001) {
		float g = hash(floor(FRAGCOORD.xy) + vec2(tick * 17.0, grain_seed * 31.0)) - 0.5;
		c += g * grain * 0.35;
	}
	if (vignette > 0.001) {
		float v = smoothstep(0.35, 1.0, length(centred) / (0.5 * length(vec2(aspect, 1.0))));
		c *= 1.0 - v * vignette;
	}
	if (shutter > 0.001) {
		float r = length(centred) / (0.5 * length(vec2(aspect, 1.0)));
		float open_r = 1.0 - shutter;
		float closed = 0.0;
		if (shutter_shape == 0) {
			closed = step(open_r, r);
		} else {
			// A polygon opening turned as it closes, like real blades.
			float n = float(max(shutter_blades, 3));
			float a = atan(centred.y, centred.x) + shutter * 1.2;
			float sector = 6.28318 / n;
			float local = mod(a, sector) - sector * 0.5;
			float edge = r * cos(local) / cos(sector * 0.5);
			closed = step(open_r, edge);
		}
		if (shutter >= 0.999) {
			closed = 1.0;
		}
		c = mix(c, shutter_colour.rgb, closed);
		alpha = max(alpha, closed);
	}
	COLOR = vec4(c, alpha);
}

#[compute]
#version 450
// Draws the explosion fluid (explosion_fluid.glsl) as pixel art (docs/FX.md §4, #174): one ray
// per art pixel through the volume, orthographic along the view. Hot gas glows (a fire ramp, its
// brightness rising with heat), soot absorbs and is lit by one light with a shadow march. The
// result is shaded into flat colour bands: fire colours by glow brightness, else smoke colours by
// the light the smoke gets, else transparent. One RGBA8 pixel per invocation.
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Vel { vec4 d[]; } vel;    // xyz velocity, w heat
layout(set = 0, binding = 1, std430) restrict readonly buffer Dens { vec2 d[]; } dens;  // soot, fuel
layout(set = 0, binding = 2, std430) restrict readonly buffer View { vec4 d[]; } view;
layout(set = 0, binding = 3, std430) restrict writeonly buffer Out { uint d[]; } outp;

layout(push_constant, std430) uniform Params {
	ivec4 dims;  // nx ny nz, image width
	ivec4 img;   // image height, fire colour count, smoke colour count, shadow steps
} P;

// view.d: 0 (pixel in cells, facing, origin x, origin y) 1 (source in cells xyz, step in cells)
// 2 (right xyz, smoke absorption per cell) 3 (up xyz, -) 4 (forward xyz, cell size m)
// 5 (glow start, glow full, glow power, core) 6 (light direction xyz, light) 7 (ambient,
// smoke threshold, glow, -) 8.. fire colours (rgb, stop), then smoke colours (rgb, stop).

int idx(ivec3 c) { return (c.z * P.dims.y + c.y) * P.dims.x + c.x; }

vec2 samp(vec3 g) {
	// trilinear (soot, heat) at grid point g (cell centres at integers)
	g = clamp(g, vec3(0.0), vec3(P.dims.xyz) - 1.001);
	ivec3 i = ivec3(floor(g)); vec3 f = g - vec3(i);
	vec2 r[8];
	for (int k = 0; k < 8; k++) {
		int j = idx(i + ivec3(k & 1, (k >> 1) & 1, (k >> 2) & 1));
		r[k] = vec2(dens.d[j].x, vel.d[j].w);
	}
	return mix(mix(mix(r[0], r[1], f.x), mix(r[2], r[3], f.x), f.y), mix(mix(r[4], r[5], f.x), mix(r[6], r[7], f.x), f.y), f.z);
}

float soot_at(vec3 g) {
	if (any(lessThan(g, vec3(0.0))) || any(greaterThan(g, vec3(P.dims.xyz) - 1.0))) return 0.0;
	return samp(g).x;
}

vec3 fire_ramp(float t) {
	// deep red -> red -> red-orange -> orange -> yellow -> white over heat 0..2 (white only hottest)
	vec3 c0 = vec3(0.30, 0.01, 0.0), c1 = vec3(0.85, 0.06, 0.0), c2 = vec3(1.0, 0.20, 0.01);
	vec3 c3 = vec3(1.0, 0.42, 0.04), c4 = vec3(1.0, 0.70, 0.18), c5 = vec3(1.0, 0.93, 0.70);
	float x = clamp(t, 0.0, 2.0) * 2.5;
	if (x < 1.0) return mix(c0, c1, x);
	if (x < 2.0) return mix(c1, c2, x - 1.0);
	if (x < 3.0) return mix(c2, c3, x - 2.0);
	if (x < 4.0) return mix(c3, c4, x - 3.0);
	return mix(c4, c5, x - 4.0);
}

uint pack(vec3 c) {
	uvec3 u = uvec3(clamp(c, 0.0, 1.0) * 255.0 + 0.5);
	return u.r | (u.g << 8) | (u.b << 16) | (255u << 24);
}

void main() {
	ivec2 px = ivec2(gl_GlobalInvocationID.xy);
	if (px.x >= P.dims.w || px.y >= P.img.x) return;
	vec4 v0 = view.d[0], v1 = view.d[1], v2 = view.d[2], v4 = view.d[4], v5 = view.d[5], v6 = view.d[6], v7 = view.d[7];
	vec3 right = v2.xyz, up = view.d[3].xyz, fwd = v4.xyz;
	float rx = (float(px.x) + 0.5 - v0.z) * v0.x * v0.y;
	float ry = (v0.w - (float(px.y) + 0.5)) * v0.x;
	vec3 o = v1.xyz + right * rx + up * ry;
	// box [-0.5, dims - 0.5] along the ray o + fwd * t
	vec3 lo = vec3(-0.5), hi = vec3(P.dims.xyz) - 0.5;
	vec3 inv = 1.0 / (fwd + vec3(equal(fwd, vec3(0.0))) * 1e-6);
	vec3 t0 = (lo - o) * inv, t1 = (hi - o) * inv;
	vec3 tmin = min(t0, t1), tmax = max(t0, t1);
	float tn = max(max(tmin.x, tmin.y), tmin.z), tf = min(min(tmax.x, tmax.y), tmax.z);
	int pi = px.y * P.dims.w + px.x;
	if (tf <= tn) { outp.d[pi] = 0u; return; }
	float ds = v1.w;
	float ds_m = ds * v4.w;
	vec3 L = normalize(v6.xyz);
	float sh_len = float(max(P.dims.x, max(P.dims.y, P.dims.z))) * 0.25;
	float sh_ds = sh_len / float(max(P.img.w, 1));
	float tr = 1.0, glow = 0.0, lit = 0.0;
	for (float t = tn + 0.5 * ds; t < tf; t += ds) {
		vec3 g = o + fwd * t;
		vec2 s = samp(g);
		if (s.x < 0.002 && s.y < 0.02) continue;
		float a = exp(-s.x * v2.w * ds);
		float heat = max(s.y, 0.0);
		float e = dot(fire_ramp(heat * v5.w), vec3(0.2126, 0.7152, 0.0722)) * smoothstep(v5.x, v5.y, heat) * v7.z * pow(heat, v5.z);
		glow += tr * e * ds_m;
		float od = 0.0;
		for (int j = 1; j <= P.img.w; j++) od += soot_at(g + L * sh_ds * float(j));
		lit += tr * (1.0 - a) * (v6.w * exp(-od * v2.w * sh_ds) + v7.x);
		tr *= a;
		if (tr < 0.004) break;
	}
	float alpha = 1.0 - tr;
	float fire = 1.0 - exp(-glow);
	uint colour = 0u;
	int nf = P.img.y, ns = P.img.z;
	if (nf > 0 && fire >= view.d[8].w) {
		for (int k = nf - 1; k >= 0; k--) {
			if (fire >= view.d[8 + k].w) { colour = pack(view.d[8 + k].rgb); break; }
		}
	} else if (ns > 0 && alpha >= v7.y) {
		float bright = lit / max(alpha, 1e-4);
		colour = pack(view.d[8 + nf].rgb);
		for (int k = ns - 1; k >= 0; k--) {
			if (bright >= view.d[8 + nf + k].w) { colour = pack(view.d[8 + nf + k].rgb); break; }
		}
	}
	outp.d[pi] = colour;
}

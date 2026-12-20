#[compute]
#version 450
// Explosion fluid (docs/FX.md §4, #174): stable fluids on a collocated 3D grid, driven by fast
// particles that carry velocity, heat and fuel (a particle flow source with initial velocity, as
// Mantaflow's), after GPU Gems 3 ch. 30. Velocity in cells per tick, one tick per step.
// Fields: velocity + heat (vec4), soot + fuel (vec2), pressure, divergence, curl.
// Modes: 8 particle splat, 10 character push, 0 sources/burning/forces, 1 curl, 2 vorticity
// confinement, 3 divergence, 4 Jacobi pressure pass, 5 subtract the pressure gradient, 6 advection.
layout(local_size_x = 4, local_size_y = 4, local_size_z = 4) in;

layout(set = 0, binding = 0, std430) restrict buffer VelA { vec4 d[]; } velA;
layout(set = 0, binding = 1, std430) restrict buffer VelB { vec4 d[]; } velB;
layout(set = 0, binding = 2, std430) restrict buffer DA { vec2 d[]; } dA;   // soot, fuel
layout(set = 0, binding = 3, std430) restrict buffer DB { vec2 d[]; } dB;
layout(set = 0, binding = 4, std430) restrict buffer PA { float d[]; } pA;
layout(set = 0, binding = 5, std430) restrict buffer PB { float d[]; } pB;
layout(set = 0, binding = 6, std430) restrict buffer Div { float d[]; } dv;
layout(set = 0, binding = 7, std430) restrict buffer Curl { vec4 d[]; } crl;
layout(set = 0, binding = 8, std430) restrict buffer Inj { ivec4 d[]; } inj;     // fixed-point velocity sum xyz, weight
layout(set = 0, binding = 9, std430) restrict buffer InjT { uint d[]; } injt;    // max temperature * 65535
layout(set = 0, binding = 10, std430) restrict buffer Parts { vec4 d[]; } parts; // pos.xyz r, vel.xyz temp (2 vec4 each)
layout(set = 0, binding = 11, std430) restrict buffer Caps { vec4 d[]; } caps;   // character capsules: (ax ay bx by), (radius vx vy -) in cells

layout(push_constant, std430) uniform Params {
	ivec4 dims;     // nx ny nz mode
	vec4 a;         // buoy_heat, buoy_soot, vort, cool
	vec4 b;         // noise seed offset, soot keep, particle count, pressure keep
	vec4 c;         // soot rate, injected soot, ground grip, wind x (cells/tick)
	vec4 e;         // turbulence, tick, turbulence scale (cells), capsule count
	vec4 f;         // burn rate, heat per burn, ignition temperature, injected fuel
} P;

const float FX = 1024.0;

int idx(ivec3 c) { return (c.z * P.dims.y + c.y) * P.dims.x + c.x; }
ivec3 clampc(ivec3 c) { return clamp(c, ivec3(0), P.dims.xyz - 1); }

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}
float vnoise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float n000 = hash13(i), n100 = hash13(i + vec3(1,0,0)), n010 = hash13(i + vec3(0,1,0)), n110 = hash13(i + vec3(1,1,0));
	float n001 = hash13(i + vec3(0,0,1)), n101 = hash13(i + vec3(1,0,1)), n011 = hash13(i + vec3(0,1,1)), n111 = hash13(i + vec3(1,1,1));
	return mix(mix(mix(n000,n100,f.x),mix(n010,n110,f.x),f.y),mix(mix(n001,n101,f.x),mix(n011,n111,f.x),f.y),f.z) * 2.0 - 1.0;
}
vec4 sv(vec3 g) {
	g = clamp(g, vec3(0.0), vec3(P.dims.xyz) - 1.001);
	ivec3 i = ivec3(floor(g)); vec3 f = g - vec3(i);
	vec4 c000 = velA.d[idx(i)], c100 = velA.d[idx(i + ivec3(1,0,0))], c010 = velA.d[idx(i + ivec3(0,1,0))], c110 = velA.d[idx(i + ivec3(1,1,0))];
	vec4 c001 = velA.d[idx(i + ivec3(0,0,1))], c101 = velA.d[idx(i + ivec3(1,0,1))], c011 = velA.d[idx(i + ivec3(0,1,1))], c111 = velA.d[idx(i + ivec3(1,1,1))];
	return mix(mix(mix(c000,c100,f.x),mix(c010,c110,f.x),f.y),mix(mix(c001,c101,f.x),mix(c011,c111,f.x),f.y),f.z);
}
vec2 sd(vec3 g) {
	g = clamp(g, vec3(0.0), vec3(P.dims.xyz) - 1.001);
	ivec3 i = ivec3(floor(g)); vec3 f = g - vec3(i);
	vec2 c000 = dA.d[idx(i)], c100 = dA.d[idx(i + ivec3(1,0,0))], c010 = dA.d[idx(i + ivec3(0,1,0))], c110 = dA.d[idx(i + ivec3(1,1,0))];
	vec2 c001 = dA.d[idx(i + ivec3(0,0,1))], c101 = dA.d[idx(i + ivec3(1,0,1))], c011 = dA.d[idx(i + ivec3(0,1,1))], c111 = dA.d[idx(i + ivec3(1,1,1))];
	return mix(mix(mix(c000,c100,f.x),mix(c010,c110,f.x),f.y),mix(mix(c001,c101,f.x),mix(c011,c111,f.x),f.y),f.z);
}
// MacCormack limiter range for density: min/max of the 8 corners
vec4 sd_range(vec3 g) {
	g = clamp(g, vec3(0.0), vec3(P.dims.xyz) - 1.001);
	ivec3 i = ivec3(floor(g)); vec2 lo = vec2(1e9), hi = vec2(-1e9);
	for (int k = 0; k < 8; k++) { vec2 v = dA.d[idx(i + ivec3(k & 1, (k >> 1) & 1, (k >> 2) & 1))]; lo = min(lo, v); hi = max(hi, v); }
	return vec4(lo, hi);
}
vec2 st_range(vec3 g) {
	g = clamp(g, vec3(0.0), vec3(P.dims.xyz) - 1.001);
	ivec3 i = ivec3(floor(g)); float lo = 1e9, hi = -1e9;
	for (int k = 0; k < 8; k++) { float v = velA.d[idx(i + ivec3(k & 1, (k >> 1) & 1, (k >> 2) & 1))].w; lo = min(lo, v); hi = max(hi, v); }
	return vec2(lo, hi);
}

void main() {
	int mode = P.dims.w;
	if (mode == 8) {
		// Particle splat: each particle writes its velocity and heat into the cells it covers.
		int k = int(gl_GlobalInvocationID.x);
		if (k >= int(P.b.z)) return;
		vec4 a = parts.d[k * 2], b = parts.d[k * 2 + 1];
		float r = a.w;
		ivec3 lo = clampc(ivec3(floor(a.xyz - r))), hi = clampc(ivec3(ceil(a.xyz + r)));
		for (int z = lo.z; z <= hi.z; z++) for (int y = lo.y; y <= hi.y; y++) for (int x = lo.x; x <= hi.x; x++) {
			float d = length(vec3(x, y, z) - a.xyz);
			if (d > r) continue;
			float w = 1.0 - d / r;
			int i = idx(ivec3(x, y, z));
			atomicAdd(inj.d[i].x, int(b.x * w * FX));
			atomicAdd(inj.d[i].y, int(b.y * w * FX));
			atomicAdd(inj.d[i].z, int(b.z * w * FX));
			atomicAdd(inj.d[i].w, int(w * FX));
			atomicMax(injt.d[i], uint(clamp(b.w * min(1.0, 1.6 * w), 0.0, 1.0) * 65535.0));
		}
		return;
	}
	ivec3 c = ivec3(gl_GlobalInvocationID);
	if (any(greaterThanEqual(c, P.dims.xyz))) return;
	int i = idx(c);
	if (mode == 10) {
		// The character's side silhouette (capsules in the x-y plane, whole depth) pushes the gas
		// with the body's speed; each capsule carries the push strength in its second vec4's w.
		vec4 v = velA.d[i];
		vec2 p = vec2(c.xy);
		for (int k = 0; k < int(P.e.w); k++) {
			vec4 seg = caps.d[k * 2], prm = caps.d[k * 2 + 1];
			vec2 ab = seg.zw - seg.xy;
			float h = clamp(dot(p - seg.xy, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
			float dist = length(p - seg.xy - ab * h);
			if (dist < prm.x) v.xy = mix(v.xy, prm.yz, prm.w);
		}
		velA.d[i] = v;
		return;
	}
	if (mode == 0) {
		// Apply particle flow (inflow: set temp and soot to at least the source, push velocity), forces.
		vec4 v = velA.d[i];
		vec2 sf = dA.d[i];
		float d = sf.x;
		ivec4 q = inj.d[i];
		if (q.w > 0) {
			float wsum = float(q.w) / FX;
			vec3 pv = vec3(q.xyz) / FX / wsum;
			float cover = clamp(wsum, 0.0, 1.0);
			v.xyz = mix(v.xyz, pv, cover);
			float t = float(injt.d[i]) / 65535.0;
			v.w = max(v.w, t);
			d = max(d, t * P.c.y);
			sf.y = max(sf.y, t * P.f.w);
		}
		inj.d[i] = ivec4(0); injt.d[i] = 0u;
		// soot forms while hot gas burns and cools (dark creases between glowing billows)
		if (v.w > P.f.z && sf.y > 0.0) {
			float burn = min(sf.y, P.f.x);
			sf.y -= burn;
			v.w = min(v.w + P.f.y * burn, 2.0);
			d += P.c.x * burn;
		}
		v.y += P.a.x * v.w - P.a.y * d * (1.0 - v.w);
		if (P.e.x > 0.0 && v.w > 0.02) {
			vec3 q = vec3(c) / P.e.z + vec3(P.b.x, 0.0, P.e.y * 0.03);
			vec3 n = vec3(vnoise(q), vnoise(q + 17.3), vnoise(q + 41.7));
			vec3 q2 = q * 2.3 + 5.1;
			n += 0.5 * vec3(vnoise(q2), vnoise(q2 + 17.3), vnoise(q2 + 41.7));
			v.xyz += P.e.x * min(v.w, 1.0) * n;
		}
		v.x = mix(v.x, P.c.w, 0.02 * min(d, 1.0)); // smoke drifts towards the wind speed
		if (c.y == 0) { v.y = max(v.y, 0.0); v.xz *= P.c.z; }
		velA.d[i] = v;
		dA.d[i] = vec2(d, sf.y);
	} else if (mode == 1) {
		vec4 L = velA.d[idx(clampc(c - ivec3(1,0,0)))], R = velA.d[idx(clampc(c + ivec3(1,0,0)))];
		vec4 B = velA.d[idx(clampc(c - ivec3(0,1,0)))], T = velA.d[idx(clampc(c + ivec3(0,1,0)))];
		vec4 K = velA.d[idx(clampc(c - ivec3(0,0,1)))], F = velA.d[idx(clampc(c + ivec3(0,0,1)))];
		vec3 w = 0.5 * vec3((T.z - B.z) - (F.y - K.y), (F.x - K.x) - (R.z - L.z), (R.y - L.y) - (T.x - B.x));
		crl.d[i] = vec4(w, length(w));
	} else if (mode == 2) {
		vec4 v = velA.d[i];
		if (all(greaterThan(c, ivec3(0))) && all(lessThan(c, P.dims.xyz - 1))) {
			vec3 n = 0.5 * vec3(crl.d[idx(c + ivec3(1,0,0))].w - crl.d[idx(c - ivec3(1,0,0))].w,
				crl.d[idx(c + ivec3(0,1,0))].w - crl.d[idx(c - ivec3(0,1,0))].w,
				crl.d[idx(c + ivec3(0,0,1))].w - crl.d[idx(c - ivec3(0,0,1))].w);
			n /= length(n) + 1e-5;
			v.xyz += P.a.z * cross(n, crl.d[i].xyz);
		}
		velB.d[i] = v;
	} else if (mode == 3) {
		vec4 C = velA.d[i];
		float L = c.x > 0 ? velA.d[idx(c - ivec3(1,0,0))].x : C.x;
		float R = c.x < P.dims.x - 1 ? velA.d[idx(c + ivec3(1,0,0))].x : C.x;
		float B = c.y > 0 ? velA.d[idx(c - ivec3(0,1,0))].y : -C.y;
		float T = c.y < P.dims.y - 1 ? velA.d[idx(c + ivec3(0,1,0))].y : C.y;
		float K = c.z > 0 ? velA.d[idx(c - ivec3(0,0,1))].z : C.z;
		float F = c.z < P.dims.z - 1 ? velA.d[idx(c + ivec3(0,0,1))].z : C.z;
		dv.d[i] = 0.5 * (R - L + T - B + F - K);
		pA.d[i] *= P.b.w;
	} else if (mode == 4) {
		float C = pA.d[i]; float s = 0.0;
		// open boundaries (p = 0) on the sides and top, closed ground
		s += c.x > 0 ? pA.d[idx(c - ivec3(1,0,0))] : 0.0;
		s += c.x < P.dims.x - 1 ? pA.d[idx(c + ivec3(1,0,0))] : 0.0;
		s += c.y > 0 ? pA.d[idx(c - ivec3(0,1,0))] : C;
		s += c.y < P.dims.y - 1 ? pA.d[idx(c + ivec3(0,1,0))] : 0.0;
		s += c.z > 0 ? pA.d[idx(c - ivec3(0,0,1))] : 0.0;
		s += c.z < P.dims.z - 1 ? pA.d[idx(c + ivec3(0,0,1))] : 0.0;
		pB.d[i] = (s - dv.d[i]) / 6.0;
	} else if (mode == 5) {
		float C = pA.d[i];
		float L = c.x > 0 ? pA.d[idx(c - ivec3(1,0,0))] : 0.0;
		float R = c.x < P.dims.x - 1 ? pA.d[idx(c + ivec3(1,0,0))] : 0.0;
		float B = c.y > 0 ? pA.d[idx(c - ivec3(0,1,0))] : C;
		float T = c.y < P.dims.y - 1 ? pA.d[idx(c + ivec3(0,1,0))] : 0.0;
		float K = c.z > 0 ? pA.d[idx(c - ivec3(0,0,1))] : 0.0;
		float F = c.z < P.dims.z - 1 ? pA.d[idx(c + ivec3(0,0,1))] : 0.0;
		vec4 v = velA.d[i];
		v.xyz -= 0.5 * vec3(R - L, T - B, F - K);
		if (c.y == 0) v.y = max(v.y, 0.0);
		velB.d[i] = v;
	} else if (mode == 6) {
		// Advect velocity+temperature and soot (MacCormack with limiter for temp and soot).
		vec4 v = velA.d[i];
		vec3 back = vec3(c) - v.xyz;
		vec4 s = sv(back);
		vec2 dn = sd(back);
		vec3 fwd = back + sv(back).xyz;
		vec2 err_d = 0.5 * (dA.d[i] - sd(fwd));
		float err_t = 0.5 * (v.w - sv(fwd).w);
		vec4 rd_ = sd_range(back); vec2 rt = st_range(back);
		vec2 dn2 = clamp(dn + err_d, rd_.xy, rd_.zw);
		float t2 = clamp(s.w + err_t, rt.x, rt.y);
		s.w = t2 * P.a.w;
		velB.d[i] = s;
		dB.d[i] = vec2(dn2.x * P.b.y, dn2.y);
	}
}

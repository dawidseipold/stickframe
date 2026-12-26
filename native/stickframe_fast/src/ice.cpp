// The ice attacks' grains and drawing: the loops of core/fx/sf_ice_sim.gd, number for number.
#include "gd.h"
using namespace gd;

namespace {
enum { SHARD, POWDER, GLINT };
const double DT = 1.0 / 60.0, GRAVITY = 9.8;

struct Lattice {
	std::vector<float> v;
	Lattice() : v(256 * 256) {
		for (int k = 0; k < 256 * 256; k++) {
			double h = std::sin((k % 256) * 127.1 + (k / 256) * 311.7) * 43758.5453;
			v[k] = (float)(h - std::floor(h));
		}
	}
};
double noise(double x, double y) {
	static const Lattice table;
	const float *L = table.v.data();
	int64_t ix = floori(x), iy = floori(y);
	double fx = x - ix, fy = y - iy;
	fx = fx * fx * (3.0 - 2.0 * fx);
	fy = fy * fy * (3.0 - 2.0 * fy);
	int64_t x0 = ix & 255, x1 = (ix + 1) & 255, r0 = (iy & 255) * 256, r1 = ((iy + 1) & 255) * 256;
	double a = L[r0 + x0] + ((double)L[r0 + x1] - L[r0 + x0]) * fx, b = L[r1 + x0] + ((double)L[r1 + x1] - L[r1 + x0]) * fx;
	return a + (b - a) * fy;
}

V3 rotated(V3 v, V3 a, double angle) {
	float an = (float)angle, c = std::cos(an), s = std::sin(an), t = 1 - c;
	Xf m;
	m.r[0].x = a.x * a.x + c * (1.0f - a.x * a.x);
	m.r[1].y = a.y * a.y + c * (1.0f - a.y * a.y);
	m.r[2].z = a.z * a.z + c * (1.0f - a.z * a.z);
	float p = a.x * a.y * t, q = a.z * s;
	m.r[0].y = p - q; m.r[1].x = p + q;
	p = a.x * a.z * t; q = a.y * s;
	m.r[0].z = p + q; m.r[2].x = p - q;
	p = a.y * a.z * t; q = a.x * s;
	m.r[1].z = p - q; m.r[2].y = p + q;
	return m.basis(v);
}
Xf read_xf(const double *d) {
	Xf m;
	for (int i = 0; i < 3; i++) m.r[i] = V3(d + i * 3);
	m.o = V3(d + 9);
	return m;
}

struct Draw {
	int64_t w, h;
	double px, ox, oy, facing;
	V3 vx, vy, vz, light;
	const uint8_t *pal;
	uint8_t *buf;
	std::vector<float> depth;
	std::vector<uint8_t> solid;

	V3 project(V3 p) const { return V3(ox + dot(vx, p) * facing / px, oy - dot(vy, p) / px, dot(vz, p)); }
	inline void put(int64_t i, int band) { memcpy(buf + i * 4, pal + band * 4, 4); }

	void fill(V3 wa, V3 wb, V3 wc, double face, double bias, bool ground, double fade, bool glint, bool fresh) {
		V3 p0 = project(wa), p1 = project(wb), p2 = project(wc);
		int64_t x0 = maxv<int64_t>(floori(minv(p0.x, minv(p1.x, p2.x))), 0), x1 = minv<int64_t>(ceili(maxv(p0.x, maxv(p1.x, p2.x))), w - 1);
		int64_t y0 = maxv<int64_t>(floori(minv(p0.y, minv(p1.y, p2.y))), 0), y1 = minv<int64_t>(ceili(maxv(p0.y, maxv(p1.y, p2.y))), h - 1);
		if (x0 > x1 || y0 > y1) return;
		double ax = p0.x, ay = p0.y, bx = p1.x, by = p1.y, cx = p2.x, cy = p2.y;
		double area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay);
		if (std::fabs(area) < 1e-6) return;
		double inv = 1.0 / area, dw0 = -(cy - by) * inv, dw1 = -(ay - cy) * inv;
		int flat = !ground && glint ? 6 : -1;
		for (int64_t y = y0; y <= y1; y++) {
			double py = y + 0.5, sx = x0 + 0.5;
			double w0 = ((bx - sx) * (cy - py) - (cx - sx) * (by - py)) * inv;
			double w1 = ((cx - sx) * (ay - py) - (ax - sx) * (cy - py)) * inv;
			double lo = 0.0, hi = (double)(x1 - x0);
			const V2 edges[3] = {V2(w0, dw0), V2(w1, dw1), V2(1.0 - w0 - w1, -dw0 - dw1)};
			for (const V2 &e : edges) {
				double ex = e.x, ey = e.y;
				if (std::fabs(ey) < 1e-9) { if (ex < -1e-6) hi = -1.0; }
				else if (ey > 0.0) lo = maxv(lo, std::ceil(-ex / ey - 1e-4));
				else hi = minv(hi, std::floor(-ex / ey + 1e-4));
			}
			if (hi < lo) continue;
			w0 += dw0 * lo; w1 += dw1 * lo;
			int64_t row = y * w;
			for (int64_t x = x0 + (int64_t)lo; x <= x0 + (int64_t)hi; x++, w0 += dw0, w1 += dw1) {
				double w2 = 1.0 - w0 - w1;
				if (w0 < -1e-5 || w1 < -1e-5 || w2 < -1e-5) continue;
				int64_t i = row + x;
				double z = w0 * p0.z + w1 * p1.z + w2 * p2.z;
				if (!(z > depth[i])) continue;
				double X = wa.x * w0 + wb.x * w1 + wc.x * w2, Y = wa.y * w0 + wb.y * w1 + wc.y * w2, Z = wa.z * w0 + wb.z * w1 + wc.z * w2;
				if (fade < 1.0 && noise(X * 6.0 + Y * 3.0, Z * 6.0 + Y * 3.0) > fade) continue;
				if (!ground && Y < -0.01) continue;  // nothing shows below the ground
				int band = flat;
				if (band < 0) {
					if (ground) {
						band = (int)clampv<int64_t>(floori((0.66 + 0.25 * noise(X * 5.0, Z * 5.0) + bias) * 6.0), 0, 5);
					} else {
						double sh = face * (0.6 + 0.4 * smoothstep(0.0, 0.8, Y));
						sh += 0.18 * smoothstep(0.74, 0.92, noise(X * 9.0 + Z * 7.0, Y * 1.5));
						if (Y < 0.12) sh += 0.5 * (1.0 - smoothstep(0.0, 0.12, Y));
						band = (int)clampv<int64_t>(floori((sh + bias) * 6.0), 0, 5);
					}
				}
				if (fresh && band < 5) band = 5;
				depth[i] = (float)z;
				solid[i] = 1;
				put(i, band);
			}
		}
	}

	void body(const float *tris, const float *normals, const uint8_t *inner, int64_t n, const Xf &m, double bias, bool ground, double fade) {
		const V3 *r = m.r;
		float c0 = r[1].y * r[2].z - r[1].z * r[2].y, c1 = r[1].z * r[2].x - r[1].x * r[2].z, c2 = r[1].x * r[2].y - r[1].y * r[2].x;
		float det = r[0].x * c0 + r[0].y * c1 + r[0].z * c2;
		if (det == 0) return;
		float s = 1.0f / det;
		Xf nb;  // inverse, transposed
		nb.r[0].x = c0 * s; nb.r[1].x = (r[0].z * r[2].y - r[0].y * r[2].z) * s; nb.r[2].x = (r[0].y * r[1].z - r[0].z * r[1].y) * s;
		nb.r[0].y = c1 * s; nb.r[1].y = (r[0].x * r[2].z - r[0].z * r[2].x) * s; nb.r[2].y = (r[0].z * r[1].x - r[0].x * r[1].z) * s;
		nb.r[0].z = c2 * s; nb.r[1].z = (r[0].y * r[2].x - r[0].x * r[2].y) * s; nb.r[2].z = (r[0].x * r[1].y - r[0].y * r[1].x) * s;
		V3 half = normalized(light + vz);
		for (int64_t i = 0; i < n; i++) {
			V3 q = normalized(nb.basis(V3(normals + i * 3)));
			if (dot(q, vz) < 0.0f) {
				if (!ground) continue;
				q.x = -q.x; q.y = -q.y; q.z = -q.z;
			}
			double diff = clampv<double>(dot(q, light), 0.0, 1.0);
			double fres = std::pow(1.0 - clampv<double>(dot(q, vz), 0.0, 1.0), 3.0);
			double spec = std::pow(clampv<double>(dot(q, half), 0.0, 1.0), 70.0);
			fill(m.at(V3(tris + i * 9)), m.at(V3(tris + i * 9 + 3)), m.at(V3(tris + i * 9 + 6)), 0.04 + 0.85 * diff + 0.28 * fres, bias, ground, fade, spec > 0.55, inner[i] != 0);
		}
	}

	void grains(const std::vector<Part> &parts, int64_t tick) {
		int64_t idx = 0;
		for (const Part &q : parts) {
			int64_t age = tick - q.born, life = q.life;
			if (age < 0 || age > life) continue;
			idx++;
			if (q.kind == GLINT && (age / 2) % 2 == 1) continue;
			if (q.kind == POWDER && (double)age > life * 0.6 && (age + idx) % 3 == 0) continue;
			int band = q.kind == SHARD ? (q.tone == 1 ? 3 : 1) : (q.kind == POWDER ? 5 : 6);
			V3 sp = project(q.p);
			int64_t n = maxv<int64_t>(1, roundi(q.size / px)), cx = floori(sp.x - (n - 1) * 0.5), cy = floori(sp.y - (n - 1) * 0.5);
			for (int64_t yy = maxv<int64_t>(cy, 0); yy < minv(cy + n, h); yy++)
				for (int64_t xx = maxv<int64_t>(cx, 0); xx < minv(cx + n, w); xx++)
					if (!(sp.z < depth[yy * w + xx])) put(yy * w + xx, band);
		}
	}

	void mist(const double *rows, int64_t n, int64_t tick) {
		if (n == 0) return;
		std::vector<uint8_t> thin(w * h), core(w * h);
		bool any = false;
		for (int64_t k = 0; k < n; k++) {
			const double *m = rows + k * 9;  // p, size, flat, seed, born, life
			int64_t age = tick - (int64_t)m[7], life_t = (int64_t)m[8];
			if (age < 0 || age > life_t) continue;
			double life = (double)age / (double)life_t, grow = 0.5 + 0.8 * minv(life * 3.0, 1.0), size = m[3], fl = m[4];
			V3 centre(m);
			if (fl < 0.5) centre = centre + V3(0, fl * size * grow * 0.4, 0);
			V3 sp = project(centre);
			double hw = size * grow * 0.5 / px, hh = fl * size * grow * 0.5 / px;
			if (hw < 0.5 || hh < 0.5) continue;
			V2 seed = V2(m[5], m[6]) * 50.0;
			double edge = 1.0 - clampv(maxv(0.0, life - 0.2) * 1.25, 0.0, 1.0) * 0.8;
			int64_t x0 = maxv<int64_t>(floori(sp.x - hw), 0), x1 = minv<int64_t>(ceili(sp.x + hw), w - 1);
			int64_t y0 = maxv<int64_t>(floori(sp.y - hh), 0), y1 = minv<int64_t>(ceili(sp.y + hh), h - 1);
			for (int64_t y = y0; y <= y1; y++) {
				double v = ((y + 0.5) - (sp.y - hh)) / (2.0 * hh), pv = v * 2.0 - 1.0;
				for (int64_t x = x0; x <= x1; x++) {
					double u = ((x + 0.5) - (sp.x - hw)) / (2.0 * hw), pu = u * 2.0 - 1.0, r = std::sqrt(pu * pu + pv * pv);
					if (r > edge) continue;
					int64_t i = y * w + x;
					if (sp.z < depth[i]) continue;
					if (r + 0.45 >= edge * 0.55)
						r += (noise(u * 5.0 + seed.x, v * 5.0 + seed.y) * 0.5 + noise(u * 11.0 + seed.x * 1.7, v * 11.0 + seed.y * 1.7) * 0.25) * 0.6;
					if (r > edge) continue;
					any = true;
					uint8_t &c = r < edge * 0.55 ? core[i] : thin[i];
					if (c < 255) c++;
				}
			}
		}
		if (!any) return;
		float cols[2][3];
		for (int k = 0; k < 3; k++) {
			float a = pal[5 * 4 + k] / 255.0f, b = pal[6 * 4 + k] / 255.0f;
			cols[0][k] = a;
			cols[1][k] = a + (b - a) * 0.6f;
		}
		for (int64_t i = 0; i < w * h; i++) {
			int cores = core[i], thins = thin[i];
			if (cores == 0 && thins == 0) continue;
			const float *col = cols[cores > 0];
			double a = cores >= 2 || (cores >= 1 && thins >= 2) ? 0.8 : (cores >= 1 || thins >= 2 ? 0.6 : 0.42);
			uint8_t *o = buf + i * 4;
			double da = o[3] / 255.0, out = a + da * (1.0 - a);
			for (int k = 0; k < 3; k++) {
				double dc = o[k] / 255.0;
				o[k] = (uint8_t)clampv<int64_t>(roundi((col[k] * a + dc * da * (1.0 - a)) / maxv(out, 1e-4) * 255.0), 0, 255);
			}
			o[3] = (uint8_t)clampv<int64_t>(roundi(out * 255.0), 0, 255);
		}
	}

	void outline(size_t least) {
		std::vector<uint8_t> seen(w * h), big(w * h);
		std::vector<int64_t> members;
		for (int64_t start = 0; start < w * h; start++) {
			if (!solid[start] || seen[start]) continue;
			members.assign(1, start);
			seen[start] = 1;
			for (size_t k = 0; k < members.size(); k++) {
				int64_t i = members[k], x = i % w, y = i / w;
				auto go = [&](int64_t j) { if (solid[j] && !seen[j]) { seen[j] = 1; members.push_back(j); } };
				if (x > 0) go(i - 1);
				if (x < w - 1) go(i + 1);
				if (y > 0) go(i - w);
				if (y < h - 1) go(i + w);
			}
			if (members.size() > least) for (int64_t i : members) big[i] = 1;
		}
		members.clear();
		for (int64_t i = 0; i < w * h; i++) {
			if (buf[i * 4 + 3] > 128) continue;
			int64_t x = i % w, y = i / w;
			if ((x > 0 && big[i - 1]) || (x < w - 1 && big[i + 1]) || (y > 0 && big[i - w]) || (y < h - 1 && big[i + w])) members.push_back(i);
		}
		for (int64_t i : members) { memcpy(buf + i * 4, pal, 3); buf[i * 4 + 3] = 255; }
	}
};
}  // namespace

// rows of 25 numbers: place, speed, kind, born, life, size, tone, floats?, drifts?, landed?, on a path?,
// path's from, to, axis and spin; their count. Returns how many there are.
void parts_add(Self *self, const void *const *a, void *ret) {
	Doubles rows(a[0]);
	int64_t n = to_int(a[1]);
	for (int64_t i = 0; i < n; i++) {
		const double *q = rows.r() + i * 25;
		Part p;
		p.p = V3(q); p.v = V3(q + 3);
		p.kind = (int)q[6]; p.born = (int)q[7]; p.life = (int)q[8]; p.size = q[9]; p.tone = (int)q[10];
		p.fl = q[11] != 0; p.drift = q[12] != 0; p.landed = q[13] != 0; p.path = q[14] != 0;
		p.from = V3(q + 15); p.to = V3(q + 18); p.axis = V3(q + 21); p.spin = q[24];
		self->parts.push_back(p);
	}
	ret_int(ret, (int64_t)self->parts.size());
}
void parts_clear(Self *self, const void *const *, void *) { self->parts.clear(); }

// tick, random numbers. One tick, then those that are over go.
void parts_step(Self *self, const void *const *a, void *ret) {
	int64_t tick = to_int(a[0]);
	Rng rng = {to_object(a[1])};
	size_t kept = 0;
	for (size_t i = 0; i < self->parts.size(); i++) {
		Part &q = self->parts[i];
		if (tick >= q.born) {
			if (q.path) {
				double u = clampv((double)(tick - q.born) / (double)q.life, 0.0, 1.0);
				V3 rel = q.from - q.to;
				if (std::fabs(q.spin) > 0.0) rel = rotated(rel, q.axis, q.spin * u * u * 6.283185307179586 * 0.5);
				q.p = q.to + rel * (1.0 - u * u * u);
			} else {
				V3 v = q.v;
				if (q.drift) v.x = (float)(v.x + std::sin(tick * 0.05 + q.p.z * 3.0) * 0.01);
				else if (q.fl) { v = v * 0.93; v.y = (float)(v.y - 0.6 * DT); }
				else { v = v * 0.985; v.y = (float)(v.y - GRAVITY * DT); }
				q.p = q.p + v * DT;
				if (q.p.y < 0.0f) {
					q.p.y = 0.0f;
					v = V3(v.x * 0.4, 0.0, v.z * 0.4);
					if (!q.landed) {
						q.landed = true;
						q.life = (int32_t)minv<int64_t>(q.life, tick - q.born + rng.range_i(12, 30));
					}
				}
				q.v = v;
			}
		}
		if (tick <= (int64_t)q.born + q.life) {
			if (kept != i) self->parts[kept] = q;
			kept++;
		}
	}
	self->parts.resize(kept);
	ret_int(ret, (int64_t)kept);
}

// triangles, [their count, grains, tick, grain size], transform, speed of the piece (x, z), random
// numbers. A piece bursts into shards and powder over its surface.
void parts_shatter(Self *self, const void *const *a, void *ret) {
	Vec3s tris(a[0]);
	Doubles nums(a[1]), place(a[2]), speed(a[3]);
	Rng rng = {to_object(a[4])};
	const double *N = nums.r();
	int64_t n = (int64_t)N[0], count = (int64_t)N[1];
	Xf xf = read_xf(place.r());
	double vx = speed.r()[0], vz = speed.r()[1];
	for (int64_t k = 0; k < count; k++) {
		int64_t t = rng.bits() % n;
		double u = rng.unit(), w = rng.unit();
		if (u + w > 1.0) { u = 1.0 - u; w = 1.0 - w; }
		const float *f = tris.r() + t * 9;
		V3 p0(f), p1(f + 3), p2(f + 6);
		Part q = {};
		q.p = xf.at(p0 + (p1 - p0) * u + (p2 - p0) * w);
		q.p.y = maxv(q.p.y, 0.01f);
		bool powder = rng.unit() < 0.3;
		double an = rng.unit() * 6.283185307179586, half = powder ? 0.5 : 1.0;
		V3 spread = V3(std::cos(an), 0.0, std::sin(an)) * rng.range(0.2, 1.4) * half;
		q.v = V3(vx * 0.4, rng.range(0.4, 1.8) * half, vz * 0.4) + spread;
		q.kind = powder ? POWDER : SHARD;
		q.born = (int32_t)N[2];
		q.life = (int32_t)(powder ? rng.range_i(30, 60) : rng.range_i(40, 80));
		q.size = N[3] * (powder ? 1.0 : rng.range(1.2, 2.6));
		q.tone = rng.bits() % 2;
		q.fl = powder;
		self->parts.push_back(q);
	}
	ret_int(ret, (int64_t)self->parts.size());
}

// an empty picture, [width, height, metres a pixel, origin, facing, view's axes, light, tick, outline from
// how many pixels (0 = none)], colours, bodies [triangles, normals, inner, ...], their numbers (transform,
// bias, ground?, fade, triangles), mist, its count. Returns the picture.
void ice_draw(Self *self, const void *const *a, void *ret) {
	Bytes image(a[0]), pal(a[2]);
	Doubles nums(a[1]), rows(a[4]), puffs(a[5]);
	List bodies(a[3]);
	const double *N = nums.r();
	Draw d;
	d.w = (int64_t)N[0]; d.h = (int64_t)N[1]; d.px = N[2]; d.ox = N[3]; d.oy = N[4]; d.facing = N[5];
	d.vx = V3(N + 6); d.vy = V3(N + 9); d.vz = V3(N + 12); d.light = V3(N + 15);
	int64_t tick = (int64_t)N[18], least = (int64_t)N[19], count = (int64_t)N[20];
	d.pal = pal.r();
	d.buf = image.w();
	d.depth.assign(d.w * d.h, -INFINITY);
	d.solid.assign(d.w * d.h, 0);
	for (int64_t i = 0; i < count; i++) {
		const double *q = rows.r() + i * 16;
		int64_t n = (int64_t)q[15];
		if (n == 0 || q[14] <= 0.0) continue;
		Vec3s tris(bodies.at(i * 3)), normals(bodies.at(i * 3 + 1));
		Bytes inner(bodies.at(i * 3 + 2));
		d.body(tris.r(), normals.r(), inner.r(), n, read_xf(q), q[12], q[13] != 0.0, q[14]);
	}
	d.grains(self->parts, tick);
	d.mist(puffs.r(), to_int(a[6]), tick);
	if (least > 0) d.outline((size_t)least);
	image.ret(ret);
}

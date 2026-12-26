// Trails, flames, bolts, drawn fire and smears of the stick model: the pixel loops of
// core/stick/sf_stick_fx.gd, sf_stick_skills.gd and sf_stick_blaze.gd, number for number.
#include "gd.h"
using namespace gd;

namespace {
struct Box {
	int64_t x0 = 0, y0 = 0, x1 = 0, y1 = 0;  // end not included
	bool any = false;
	void add(int64_t a, int64_t b, int64_t c, int64_t d) {
		if (!any) { x0 = a; y0 = b; x1 = c; y1 = d; any = true; return; }
		x0 = minv(x0, a); y0 = minv(y0, b); x1 = maxv(x1, c); y1 = maxv(y1, d);
	}
	Box grown(int64_t w, int64_t h, int64_t by, int64_t margin) const {
		Box r;
		r.any = any;
		r.x0 = maxv(x0 - by, margin); r.y0 = maxv(y0 - by, margin);
		r.x1 = minv(x1 + by, w - margin); r.y1 = minv(y1 + by, h - margin);
		return r;
	}
};
struct Field {
	int64_t w, h;
	std::vector<uint8_t> v;
	Box box;
	Field(int64_t pw, int64_t ph) : w(pw), h(ph), v(pw * ph) {}
	inline void put(int64_t x, int64_t y, double value) {
		uint8_t &z = v[y * w + x];
		int64_t n = minv<int64_t>(255, roundi(value));
		if (n > z) z = (uint8_t)n;
	}
	void soften(double amount) {
		std::vector<uint8_t> s = v;
		Box a = box.grown(w, h, 1, 1);
		for (int64_t y = a.y0; y < a.y1; y++)
			for (int64_t x = a.x0; x < a.x1; x++) {
				int64_t z = y * w + x;
				double b = (4 * s[z] + 2 * (s[z - w] + s[z + w] + s[z - 1] + s[z + 1]) + s[z - w - 1] + s[z + w + 1] + s[z - w + 1] + s[z + w - 1]) / 16.0;
				v[z] = (uint8_t)roundi(s[z] + amount * (b - s[z]));
			}
	}
};
inline void ink(uint8_t *img, int64_t z, const uint8_t *c) {
	img[z * 4] = c[0]; img[z * 4 + 1] = c[1]; img[z * 4 + 2] = c[2]; img[z * 4 + 3] = 255;
}

// The weapon between two drawings (SFStickFx._path): a, d, l, r of x, y, angle, reach, then dt, age.
const int SEG = 18;
struct At { double x, y, dx, dy, c, s, r, vx, vy, speed, tx, ty; };
At path(const double *g, double t) {
	const double *a = g, *d = g + 4, *l = g + 8, *r = g + 12;
	double dt = g[16], u = 1.0 - t;
	double p[4], v[4];
	for (int i = 0; i < 4; i++) {
		p[i] = a[i] + d[i] * t * t * (3.0 - 2.0 * t) + l[i] * t * u * u - r[i] * t * t * u;
		v[i] = (6.0 * t * u * d[i] + u * (1.0 - 3.0 * t) * l[i] + t * (3.0 * t - 2.0) * r[i]) * 1000.0 / dt;
	}
	At q;
	q.x = p[0]; q.y = p[1]; q.c = std::cos(p[2]); q.s = std::sin(p[2]); q.r = p[3];
	q.dx = v[0]; q.dy = v[1];
	q.vx = v[0] + v[3] * q.c - p[3] * v[2] * q.s;
	q.vy = v[1] + v[3] * q.s + p[3] * v[2] * q.c;
	q.speed = length(V2(q.vx, q.vy));
	q.tx = q.x + q.c * q.r; q.ty = q.y + q.s * q.r;
	return q;
}
double top_speed(const double *g) { return maxv(maxv(path(g, 0.0).speed, path(g, 0.5).speed), path(g, 1.0).speed); }

struct Flame { double x, y, speed, age, r, vx, vy, life, turb; };
void burn(uint8_t *img, const uint8_t *fig, int64_t w, int64_t h, const std::vector<Flame> &flames, const uint8_t *pal, int64_t npal, double amount) {
	if (flames.empty()) return;
	Field f(w, h);
	for (const Flame &q : flames) {
		double a = q.age, drag = (1.0 - std::exp(-a * 12.0)) / 12.0, u = a / q.life;
		double boost = minv(1.0, 380.0 / maxv(1.0, q.speed)) * 0.29 * drag;
		double x = q.x + q.vx * boost + a * (20.0 * q.turb) + std::sin(a * 29.0 + q.turb * 3.0) * u * 2.7;
		double y = q.y + q.vy * boost - 1.0 * (41.0 * a + 117.0 * a * a);
		double r = q.r * (1.0 - 0.82 * u), value = (1.0 - u) * (0.92 + minv(q.speed / 1800.0, 0.28));
		if (r <= 0.0 || value <= 0.0) continue;
		int64_t x0 = maxv<int64_t>(0, floori(x - r)), x1 = minv<int64_t>(w - 1, ceili(x + r));
		int64_t y0 = maxv<int64_t>(0, floori(y - r)), y1 = minv<int64_t>(h - 1, ceili(y + r));
		if (x0 > x1 || y0 > y1) continue;
		f.box.add(x0, y0, x1 + 1, y1 + 1);
		for (int64_t yy = y0; yy <= y1; yy++)
			for (int64_t xx = x0; xx <= x1; xx++) {
				double v = value * (1.0 - ((xx - x) * (xx - x) + (yy - y) * (yy - y)) / (r * r));
				if (v > 0.0) f.put(xx, yy, v * 255.0);
			}
	}
	if (!f.box.any) return;
	f.soften(amount);
	Box a = f.box.grown(w, h, 1, 0);
	for (int64_t yy = a.y0; yy < a.y1; yy++)
		for (int64_t xx = a.x0; xx < a.x1; xx++) {
			int64_t z = yy * w + xx, heat = f.v[z];
			if (heat <= 21 || fig[z * 4 + 3] > 0) continue;
			if (img[z * 4 + 3] > 0 && heat <= 226) continue;
			ink(img, z, pal + 3 * minv<int64_t>(npal - 1, floori(heat / 37.0)));
		}
}

double h01(int64_t seed, double i) {
	double x = std::sin((double)seed * 12.9898 + i * 78.233) * 43758.5453;
	return x - std::floor(x);
}
double hr(int64_t seed, double i, double lo, double hi) { return lo + (hi - lo) * h01(seed, i); }

void stamp(Field &f, V2 c, double r, double value) {
	double cx = c.x, cy = c.y;
	int64_t x0 = maxv<int64_t>(0, floori(cx - r)), x1 = minv<int64_t>(f.w - 1, ceili(cx + r));
	int64_t y0 = maxv<int64_t>(0, floori(cy - r)), y1 = minv<int64_t>(f.h - 1, ceili(cy + r));
	if (x0 > x1 || y0 > y1) return;
	f.box.add(x0, y0, x1 + 1, y1 + 1);
	double rr = maxv(0.25, r * r);
	for (int64_t yy = y0; yy <= y1; yy++)
		for (int64_t xx = x0; xx <= x1; xx++) {
			double d = ((xx + 0.5 - cx) * (xx + 0.5 - cx) + (yy + 0.5 - cy) * (yy + 0.5 - cy)) / rr;
			if (d < 1.0) f.put(xx, yy, value * (1.0 - d * d));
		}
}
V2 mix(V2 a, V2 b, double t) {
	float w = (float)t;
	V2 r;
	r.x = a.x + (b.x - a.x) * w; r.y = a.y + (b.y - a.y) * w;
	return r;
}
void line(Field &f, V2 a, V2 b, double r, double value) {
	int64_t steps = maxv<int64_t>(1, ceili((double)length(b - a) / maxv(0.5, r * 0.6)));
	for (int64_t i = 0; i <= steps; i++) stamp(f, mix(a, b, (double)i / steps), r, value);
}
std::vector<V2> jag(V2 a, V2 b, int64_t seed, double rough) {
	std::vector<V2> pts = {a, b};
	double len = length(b - a);
	int64_t depth = clampv<int64_t>(ceili(std::log(maxv(2.0, len / 3.0)) / std::log(2.0)), 1, 7);
	double amount = len * rough;
	for (int64_t level = 0; level < depth; level++) {
		std::vector<V2> next;
		for (size_t i = 0; i + 1 < pts.size(); i++) {
			V2 p0 = pts[i], p1 = pts[i + 1], d = p1 - p0, n;
			n.x = d.y; n.y = -d.x;
			n = normalized(n);
			next.push_back(p0);
			next.push_back((p0 + p1) * 0.5 + n * hr(seed, level * 97.0 + i, -1.0, 1.0) * amount);
		}
		next.push_back(pts.back());
		pts.swap(next);
		amount *= 0.5;
	}
	return pts;
}

// --- Drawn fire (SFStickBlaze) ---------------------------------------------------------------
enum { SLASH, BURST, JET, GROUND, PILLAR };
struct Blaze {
	int shape;
	double t, life, warp, sx, sy, floor_y;
	float back[6];
	bool smoke, over;
	double size, reach, wide, grow, emit, end;
	Noise noise;
	int64_t w, h;
	std::vector<float> when, out;

	V2 lookup(V2 at) const {
		int64_t x = roundi(at.x), y = roundi(at.y);
		if (x < 0 || y < 0 || x >= w || y >= h) return V2();
		double born = when[y * w + x];
		if (born < 0.0) return V2();
		double u = out[y * w + x], a = (t - born) / life;
		double edge = minv(1.0, (1.0 - u) * 9.0 + 0.55);
		double k = std::pow(clampv(born / maxv(1.0, end), 0.0, 1.0), 1.3);
		double full = 0.12 + (1.0 - 0.12) * k;
		double inside = 1.0 - (1.0 - u) / full;
		if (inside <= 0.0) return V2();
		return V2((0.3 + 1.0 * std::pow(inside, 0.7)) * edge - (1.0 - inside) * a * 0.55, a);
	}
	V2 shaped(V2 at) const {
		V2 qf;
		qf.x = back[0] * at.x + back[2] * at.y + back[4];
		qf.y = back[1] * at.x + back[3] * at.y + back[5];
		double qx = qf.x, qy = qf.y;
		switch (shape) {
			case BURST: {
				double angle = std::atan2(qf.y, qf.x);
				double spike = 0.62 + 0.75 * std::fabs(noise.at(std::cos(angle) * 34.0, std::sin(angle) * 34.0)) + 0.25 * noise.at(std::cos(angle) * 90.0 + 50.0, std::sin(angle) * 90.0);
				double open = 1.0 - std::exp(-t / grow);
				double u = length(qf) / maxv(1.0, reach * spike * open);
				if (u >= 1.0) return V2();
				double a = t / life, hole = clampv((a * 1.5 - u) * 1.6, 0.0, 1.0);
				return V2(1.45 * (1.0 - u * u * u) - hole, a);
			}
			case JET: {
				double tip = reach * (1.0 - std::exp(-t / grow)), s = qx / maxv(1.0, tip);
				if (s <= 0.0 || s >= 1.0) return V2();
				double half = wide * 0.5 * (0.22 + 0.78 * s) * std::sqrt(1.0 - std::pow(s, 5.0)) * (0.85 + 0.3 * std::sin(qx * 0.35 - t * 0.05));
				double u = std::fabs(qy) / maxv(0.5, half);
				if (u >= 1.0) return V2();
				return V2(1.4 * (1.0 - u * u), t / life * (1.35 - 0.6 * s));
			}
			case GROUND: {
				double speed = reach / maxv(1.0, grow), since = t - qx / speed;
				if (qx < 0.0 || qx > reach || since < 0.0 || qy < -1.0) return V2();
				double far = qx / reach;
				double tongue = 0.35 + 1.1 * std::fabs(noise.at(qx * 1.7, 300.0)) + 0.35 * far;
				double up = minv(1.0, since / 50.0) * (1.0 - 0.35 * clampv(since / life, 0.0, 1.0));
				double u = qy / maxv(1.0, wide * tongue * up);
				if (u >= 1.0) return V2();
				return V2(1.4 * (1.0 - u * u), since / life);
			}
			default: {
				double tall = reach * (1.0 - std::exp(-t / grow)), v = qy / maxv(1.0, tall);
				if (v >= 1.0 || qy < -1.0) return V2();
				double half = wide * 0.5 * (0.7 + 0.5 * std::exp(-qy / 7.0) - 0.4 * v) * std::sqrt(1.0 - v * v);
				double u = std::fabs(qx + std::sin(qy * 0.11 - t * 0.02) * 3.0 * size) / maxv(0.5, half);
				if (u >= 1.0) return V2();
				double off = maxv(0.0, t - minv(emit, life)) / 160.0;
				return V2(1.45 * (1.0 - u * u) * (1.0 - 0.35 * v), t / life * 0.45 + off * (1.4 - v));
			}
		}
	}
};
}  // namespace

// image, width, height, segments, their count, [life, threshold, radius, span, width share, cleaver,
// soften], three inks. Returns the image.
static void trail(Self *, const void *const *a, void *ret) {
	Bytes image(a[0]), inks(a[6]);
	int64_t w = to_int(a[1]), h = to_int(a[2]), n = to_int(a[4]);
	Doubles segs(a[3]), nums(a[5]);
	const double *N = nums.r();
	double life = N[0], threshold = N[1], RADIUS = N[2], SPAN = N[3], width = N[4], amount = N[6];
	bool cleaver = N[5] != 0.0;
	struct Mark { double x, y, dx, dy, speed, age, r; };
	std::vector<Mark> data;
	for (int64_t m = 0; m < n; m++) {
		const double *g = segs.r() + m * SEG;
		double dt = g[16], age = g[17];
		if (age >= life) break;
		double speed = top_speed(g);
		int64_t steps = minv<int64_t>(520, ceili(speed * dt / 410.0) + 1);
		if (speed <= threshold) continue;
		for (int64_t k = 0; k <= steps; k++) {
			double t = 1.0 - (double)k / steps, old = age + dt * (1.0 - t);
			if (old >= life) break;
			At q = path(g, t);
			if (q.speed <= threshold) continue;
			double power = clampv((q.speed - threshold) / (threshold * 0.95), 0.0, 1.0);
			double cross = std::fabs(q.vx * q.s - q.vy * q.c) / maxv(q.speed, 1.0);
			double radius = RADIUS * width / 100.0, span = q.r * cross * SPAN * width / 100.0;
			double intensity = 1.0 - old / life;
			double pulse = 1.0 + 0.22 * std::sin(16.0 * intensity + q.c * 2.0) + 0.18 * std::cos(8.0 * intensity + q.s * 3.0);
			if (cleaver) {
				double ww = span * (0.15 + 0.34 * intensity) * pulse;
				data.push_back({q.tx, q.ty, q.c * ww, q.s * ww, q.speed, old / 1000.0, radius * 0.68});
				if (cross > 0.38 && power > 0.15) {
					double off = (ww + 4.4) * (0.18 + 0.82 * intensity * std::sqrt(power));
					data.push_back({q.tx - off * q.c, q.ty - off * q.s, q.c * 1.6, q.s * 1.6, q.speed, old / 1000.0, 1.08});
				}
			} else {
				data.push_back({q.tx, q.ty, q.c * span, q.s * span, q.speed, old / 1000.0, radius});
			}
		}
	}
	Field f(w, h);
	for (const Mark &s : data) {
		double value = (1.0 - s.age * 1000.0 / life) * std::sqrt(clampv((s.speed - threshold) / (0.95 * threshold), 0.0, 1.0));
		double r = s.r * (0.23 + 0.82 * value), dx = -s.dx * (0.18 + 0.82 * value), dy = -s.dy * (0.18 + 0.82 * value);
		double x = s.x, y = s.y, dd = maxv(0.0001, dx * dx + dy * dy);
		int64_t x0 = maxv<int64_t>(0, floori(minv(x, x + dx) - r)), x1 = minv<int64_t>(w - 1, ceili(maxv(x, x + dx) + r));
		int64_t y0 = maxv<int64_t>(0, floori(minv(y, y + dy) - r)), y1 = minv<int64_t>(h - 1, ceili(maxv(y, y + dy) + r));
		if (x0 > x1 || y0 > y1 || r <= 0.0) continue;
		f.box.add(x0, y0, x1 + 1, y1 + 1);
		for (int64_t yy = y0; yy <= y1; yy++)
			for (int64_t xx = x0; xx <= x1; xx++) {
				double t = clampv(((xx - x) * dx + (yy - y) * dy) / dd, 0.0, 1.0);
				double ex = xx - x - dx * t, ey = yy - y - dy * t;
				double v = value * (1.0 - (ex * ex + ey * ey) / (r * r));
				if (v > 0.0) f.put(xx, yy, v * 255.0);
			}
	}
	if (f.box.any) {
		f.soften(amount);
		uint8_t *img = image.w();
		const uint8_t *I = inks.r();
		Box b = f.box.grown(w, h, 1, 0);
		for (int64_t yy = b.y0; yy < b.y1; yy++)
			for (int64_t xx = b.x0; xx < b.x1; xx++) {
				int64_t z = yy * w + xx, v = f.v[z];
				if (v <= 18 || img[z * 4 + 3] > 0) continue;
				if (cleaver && v <= 36) continue;
				ink(img, z, I + 3 * (cleaver ? (v > 148 ? 0 : (v > 78 ? 1 : 2)) : (v > 166 ? 0 : (v > 74 ? 1 : 2))));
			}
	}
	image.ret(ret);
}

// image, figure, width, height, segments (the first one is the still blade), their count, [energy,
// seconds, window ms, soften], palette, its size. Returns the image.
static void fire(Self *, const void *const *a, void *ret) {
	Bytes image(a[0]), figure(a[1]), pal(a[7]);
	int64_t w = to_int(a[2]), h = to_int(a[3]), n = to_int(a[5]);
	Doubles segs(a[4]), nums(a[6]);
	double energy = nums.r()[0], seconds = nums.r()[1], window = nums.r()[2], amount = nums.r()[3];
	std::vector<Flame> out;
	for (int64_t m = 0; m < n && energy > 0.0; m++) {
		const double *g = segs.r() + m * SEG;
		double dt = g[16], start = g[17], speed = top_speed(g), end = minv(window, start + dt);
		double sampling = clampv(750.0 / maxv(1.0, speed), 0.17, 10.0);
		for (double ms = start; ms < end; ms += sampling) {
			At q = path(g, 1.0 - (ms - start) / dt);
			double birth = seconds - ms * 0.001;
			for (int l = 0; l < 14; l++) {
				double u = 0.23 + 0.77 * l / 13.0, sd = l * 37.18 + birth * 13.0;
				double vx = q.dx * (1.0 - u) + q.vx * u, vy = q.dy * (1.0 - u) + q.vy * u;
				double wave = std::sin(sd + std::sin(birth * 10.0 + l * 0.9)) + std::cos(birth * 18.0 - l * 0.73);
				double turb = std::sin(sd * 0.35 + birth * 4.0) * 0.68 + std::sin(birth * 11.0 - l * 0.87) * 0.32;
				double life = clampv((0.165 + 0.054 * wave) * (0.72 + 0.36 * energy) / (1.0 + 0.00052 * minv(1800.0, speed)), 0.072, 0.35);
				if (ms * 0.001 >= life) continue;
				double r = (2.65 + energy * 1.39 + wave * 0.48) * (l == 13 ? 0.78 : 1.0) * (0.64 + 0.36 * minv(1.0, energy));
				out.push_back({q.x + q.c * q.r * u, q.y + q.s * q.r * u, length(V2(vx, vy)), ms * 0.001, r, vx, vy, life, turb});
			}
		}
	}
	burn(image.w(), figure.r(), w, h, out, pal.r(), to_int(a[8]), amount);
	image.ret(ret);
}

// image, figure, width, height, flames (nine numbers each), their count, soften, palette, its size.
static void flames(Self *, const void *const *a, void *ret) {
	Bytes image(a[0]), figure(a[1]), pal(a[7]);
	int64_t n = to_int(a[5]);
	Doubles rows(a[4]);
	std::vector<Flame> out;
	for (int64_t i = 0; i < n; i++) {
		const double *q = rows.r() + i * 9;
		out.push_back({q[0], q[1], q[2], q[3], q[4], q[5], q[6], q[7], q[8]});
	}
	burn(image.w(), figure.r(), to_int(a[2]), to_int(a[3]), out, pal.r(), to_int(a[8]), to_real(a[6]));
	image.ret(ret);
}

// image, figure, width, height, bolts (ten numbers each: disc?, x, y, x or radius, y, strength, seed,
// roughness, branches, share drawn), their count, size, over the figure?, four levels and colours.
static void bolts(Self *, const void *const *a, void *ret) {
	Bytes image(a[0]), figure(a[1]), bands(a[9]);
	int64_t w = to_int(a[2]), h = to_int(a[3]), n = to_int(a[5]);
	Doubles rows(a[4]), levels(a[8]);
	double size = to_real(a[6]);
	bool over = to_int(a[7]) != 0;
	Field f(w, h);
	for (int64_t i = 0; i < n; i++) {
		const double *q = rows.r() + i * 10;
		double power = q[5];
		if (power <= 0.0) continue;
		V2 p(q[1], q[2]);
		if (q[0] != 0.0) {
			if (q[3] <= 0.0) continue;
			stamp(f, p, q[3] * 1.8, 110.0 * power);
			stamp(f, p, q[3], 255.0 * power);
			continue;
		}
		V2 to(q[3], q[4]);
		int64_t seed = (int64_t)q[6];
		std::vector<V2> pts = jag(p, to, seed, q[7]);
		int64_t shown = maxv<int64_t>(2, ceili(pts.size() * q[9]));
		double core = maxv(0.9, 1.1 * size) * (0.6 + 0.4 * power), glow = 3.2 * size * power;
		for (int64_t k = 0; k < shown - 1 && k + 1 < (int64_t)pts.size(); k++) {
			line(f, pts[k], pts[k + 1], glow, 95.0 * power);
			line(f, pts[k], pts[k + 1], core, 255.0 * power);
		}
		for (int64_t k = 0; k < (int64_t)q[8]; k++) {
			int64_t s = (int64_t)(hr(seed, k * 3.1, 0.2, 0.8) * (shown - 1));
			if (s >= shown - 1) continue;
			V2 from = pts[s], along = to - p;
			float turn = (float)(hr(seed, k * 5.3, 0.4, 0.9) * (h01(seed, k * 7.7) < 0.5 ? 1.0 : -1.0));
			float sn = std::sin(turn), cs = std::cos(turn);
			V2 bent;
			bent.x = along.x * cs - along.y * sn; bent.y = along.x * sn + along.y * cs;
			std::vector<V2> twig = jag(from, from + bent * hr(seed, k * 2.9, 0.15, 0.35), seed + 101 * (k + 1), q[7] * 1.3);
			for (size_t j = 0; j + 1 < twig.size(); j++) {
				line(f, twig[j], twig[j + 1], glow * 0.6, 70.0 * power);
				line(f, twig[j], twig[j + 1], core * 0.75, 190.0 * power);
			}
		}
	}
	if (f.box.any) {
		f.soften(0.6);
		uint8_t *img = image.w();
		const uint8_t *fig = figure.r(), *B = bands.r();
		const double *L = levels.r();
		Box b = f.box.grown(w, h, 1, 0);
		for (int64_t yy = b.y0; yy < b.y1; yy++)
			for (int64_t xx = b.x0; xx < b.x1; xx++) {
				int64_t z = yy * w + xx, v = f.v[z];
				if (v < L[0] || (!over && fig[z * 4 + 3] > 0)) continue;
				int band = 0;
				for (int k = 0; k < 4; k++) if (v >= L[k]) band = k;
				memcpy(img + z * 4, B + band * 4, 4);
			}
	}
	image.ret(ret);
}

// image, figure, width, height, numbers (see SFStickBlaze._numbers), noise, blade's lines (five numbers
// each: from, to, when), their count, palette, its size. Returns the image, or null when nothing burns.
static void blaze(Self *, const void *const *a, void *ret) {
	int64_t w = to_int(a[2]), h = to_int(a[3]), lines = to_int(a[7]), npal = to_int(a[9]);
	Doubles nums(a[4]), rows(a[6]);
	Bytes pal(a[8]);
	const double *N = nums.r();
	const uint8_t *P = pal.r();
	Blaze b;
	b.shape = (int)N[0]; b.t = N[1]; b.life = N[2]; b.warp = N[3]; b.sx = (float)N[4]; b.sy = (float)N[5]; b.floor_y = N[6];
	b.smoke = N[7] != 0.0; b.over = N[8] != 0.0; b.size = N[9]; b.reach = N[10]; b.wide = N[11]; b.grow = N[12]; b.emit = N[13]; b.end = N[14];
	for (int i = 0; i < 6; i++) b.back[i] = (float)N[15 + i];
	b.noise.o = to_object(a[5]);
	b.w = w; b.h = h;
	const int64_t ROOM = 14;
	int64_t x0 = (int64_t)N[21], y0 = (int64_t)N[22], x1 = x0 + (int64_t)N[23], y1 = y0 + (int64_t)N[24];
	if (b.shape == SLASH) {
		b.when.assign(w * h, -1.0f);
		b.out.assign(w * h, 0.0f);
		Box box;
		for (int64_t i = 0; i < lines; i++) {
			const double *q = rows.r() + i * 5;
			V2 from(q[0], q[1]), to(q[2], q[3]);
			int64_t dots = ceili(length(to - from) * 1.4);
			for (int64_t d = 0; d <= dots; d++) {
				double share = (double)d / dots;
				V2 p = mix(from, to, share);
				int64_t x = roundi(p.x), y = roundi(p.y);
				if (x < 0 || y < 0 || x >= w || y >= h) continue;
				b.when[y * w + x] = (float)q[4];
				b.out[y * w + x] = (float)share;
				if (!box.any) box.add(x, y, x + 1, y + 1);
				else box.add(x, y, x, y);
			}
		}
		if (!box.any) return;
		int64_t mx = floori(b.sx), my = floori(b.sy);
		x0 = box.x0 + mx; x1 = box.x1 + mx; y0 = box.y0 + my; y1 = box.y1 + my;
	}
	x0 = maxv<int64_t>(0, x0 - ROOM); y0 = maxv<int64_t>(0, y0 - ROOM);
	x1 = minv(w, x1 + ROOM); y1 = minv(h, y1 + ROOM);
	if (x1 <= x0 || y1 <= y0) return;
	Bytes image(a[0]), figure(a[1]);
	uint8_t *img = image.w();
	const uint8_t *fig = figure.r();
	const uint8_t SMOKE[3] = {42, 22, 32};
	int64_t aw = x1 - x0, ah = y1 - y0;
	std::vector<float> heat(aw * ah, 0.0f);
	double climb = 95.0 * b.t * 0.001, loose = clampv(b.t / b.life, 0.0, 1.6), bend = b.warp * (0.35 + loose);
	for (int64_t yy = y0; yy < y1; yy++) {
		if (yy > b.floor_y + 1.0) break;
		for (int64_t xx = x0; xx < x1; xx++) {
			double nx = xx - b.sx * 0.7;
			double n1 = b.noise.at(nx, yy + climb, b.t * 0.06), n2 = b.noise.at(nx + 91.0, yy + climb * 1.3, b.t * 0.05 + 40.0);
			V2 at(xx - b.sx + n1 * bend, yy - b.sy + (n2 * 0.9 + 0.35 * loose) * bend);
			V2 got = b.shape == SLASH ? b.lookup(at) : b.shaped(at);
			if (got.x <= 0.0f) continue;
			double ag = got.y, eat = 0.5 + 0.75 * n2;
			double v = got.x - 0.55 * ag * ag - 0.4 * ag - eat * (0.12 + 0.8 * ag);
			if (v < 0.06) continue;
			heat[(yy - y0) * aw + xx - x0] = (float)v;
			int64_t z = yy * w + xx;
			if (fig[z * 4 + 3] > 0 && !b.over) continue;
			if (v >= 0.13) ink(img, z, P + 3 * clampv<int64_t>(floori((v - 0.13) / 0.125), 0, npal - 1));
			else if (b.smoke && ag > 0.35 && img[z * 4 + 3] == 0) ink(img, z, SMOKE);
		}
	}
	if (!b.over) {
		const int64_t R = 3;
		const uint8_t *glow = P + 3 * (npal - 2);
		const int64_t steps[4][2] = {{R, 0}, {-R, 0}, {0, R}, {0, -R}};
		for (int64_t yy = R; yy < ah - R; yy++)
			for (int64_t xx = R; xx < aw - R; xx++) {
				int64_t x = xx + x0, y = yy + y0, z = (y * w + x) * 4;
				if (fig[z + 3] == 0 || maxv(fig[z], maxv(fig[z + 1], fig[z + 2])) / 255.0f < 0.3) continue;
				for (const auto &s : steps) {
					if (heat[(yy + s[1]) * aw + xx + s[0]] >= 0.45 && fig[((y + s[1]) * w + x + s[0]) * 4 + 3] == 0) {
						for (int k = 0; k < 3; k++) {
							float own = fig[z + k] / 255.0f, to = glow[k] / 255.0f;
							img[z + k] = (uint8_t)roundi(clampv((own + (to - own) * 0.5f) * 255.0f, 0.0f, 255.0f));
						}
						float own = fig[z + 3] / 255.0f;
						img[z + 3] = (uint8_t)roundi(clampv((own + (1.0f - own) * 0.5f) * 255.0f, 0.0f, 255.0f));
						break;
					}
				}
			}
	}
	image.ret(ret);
}

// image, width, height, joints (x, y, speed, speed before), their count, [strength, time ms, out, in,
// margin], body colours (near, far). Returns the image.
static void smear(Self *, const void *const *a, void *ret) {
	Bytes image(a[0]), source(a[0]), cols(a[6]);
	int64_t w = to_int(a[1]), h = to_int(a[2]), n = to_int(a[4]);
	Doubles joints(a[3]), nums(a[5]);
	const double *J = joints.r(), *N = nums.r();
	const uint8_t *c = cols.r(), *d = c + 3;
	double strength = N[0], time_ms = N[1], OUT = N[2], IN = N[3];
	uint8_t *out = image.w();
	const uint8_t *src = source.r();
	float bx0 = (float)J[0], by0 = (float)J[1], bx1 = bx0, by1 = by0;
	for (int64_t i = 0; i < n; i++) {
		bx0 = minv(bx0, (float)J[i * 6]); bx1 = maxv(bx1, (float)J[i * 6]);
		by0 = minv(by0, (float)J[i * 6 + 1]); by1 = maxv(by1, (float)J[i * 6 + 1]);
	}
	// Rect2i(Rect2): corner and size are cut to whole numbers on their own.
	float m = (float)N[4];
	int64_t ax0 = (int64_t)(bx0 - m), ay0 = (int64_t)(by0 - m), ax1 = ax0 + (int64_t)(bx1 - bx0 + m * 2), ay1 = ay0 + (int64_t)(by1 - by0 + m * 2);
	ax0 = maxv<int64_t>(ax0, 0); ay0 = maxv<int64_t>(ay0, 0); ax1 = minv(ax1, w); ay1 = minv(ay1, h);
	auto ok = [&](int64_t x, int64_t y) { return x >= 0 && x < w && y >= 0 && y < h; };
	auto filled = [&](int64_t x, int64_t y) { return ok(x, y) && src[(y * w + x) * 4 + 3] > 0; };
	auto body = [&](int64_t z) { return src[z + 3] > 0 && (!memcmp(src + z, c, 3) || !memcmp(src + z, d, 3)); };
	for (int64_t y = ay0; y < ay1; y++)
		for (int64_t x = ax0; x < ax1; x++) {
			int64_t z = 4 * (y * w + x);
			if (!body(z)) continue;
			if (filled(x - 1, y) && filled(x + 1, y) && filled(x, y - 1) && filled(x, y + 1)) continue;
			double dist = INFINITY;
			const double *st = J;
			int64_t index = 0;
			for (int64_t i = 0; i < n; i++) {
				const double *g = J + i * 6;
				double q = (g[0] - x) * (g[0] - x) + (g[1] - y) * (g[1] - y);
				if (q < dist) { dist = q; st = g; index = i; }
			}
			double vx = st[2], vy = st[3], ux = st[4], uy = st[5], speed = length(V2(vx, vy));
			double power = clampv((speed - 120.0) / 380.0, 0.0, 1.0);
			if (power == 0.0) continue;
			bool flat = std::fabs(vx) >= std::fabs(vy);
			int64_t sx = flat ? (vx > 0) - (vx < 0) : 0, sy = flat ? 0 : (vy > 0) - (vy < 0);
			if (!ok(x - sx, y - sy) || src[4 * ((y - sy) * w + x - sx) + 3] > 0) continue;
			int64_t len = 1;
			while (len < 28 && ok(x + sx * len, y + sy * len) && body(4 * ((y + sy * len) * w + x + sx * len))) len++;
			if (len < 3) continue;
			double acc = clampv((speed - length(V2(ux, uy))) / 500.0, -1.0, 1.0);
			double phase = time_ms * 0.037 + index * 0.93, across = flat ? y - st[1] : x - st[0];
			double u = across + strength * (2.5 * std::sin(phase) + 1.4 * std::sin(phase * 0.61 + acc));
			double wave = 0.64 * std::cos(u * 2.31) + 0.36 * std::cos(u * 1.12 + phase * 0.47);
			double width = -0.43 - strength * (0.12 * std::sin(phase * 1.27) + 0.06 * acc);
			int64_t inner = roundi(IN * power * clampv((-wave - 0.37) * 1.85, 0.0, 1.0));
			for (int64_t t = 0; t < minv(inner, floori(len * 0.45)); t++) memset(out + 4 * ((y + t * sy) * w + x + t * sx), 0, 4);
			if (wave < width) continue;
			int64_t tail = roundi(OUT * power * clampv(0.19 + 0.79 * std::pow((wave - width) / (1.0 - width), 1.4) + 0.12 * acc, 0.0, 1.0));
			double slope = (flat ? vy : vx) / speed, curve = clampv((flat ? uy - vy : ux - vx) / speed, -0.65, 0.65);
			for (int64_t t = 1; t <= tail; t++) {
				int64_t shift = roundi(t * (slope + 0.35 * curve * t / tail));
				int64_t xx = x - t * sx - (flat ? 0 : shift), yy = y - t * sy - (flat ? shift : 0);
				if (!ok(xx, yy)) break;
				int64_t q = yy * w + xx;
				if (src[q * 4 + 3] > 0) break;
				ink(out, q, t > tail * 0.81 ? d : src + z);
			}
		}
	image.ret(ret);
}

void parts_add(Self *self, const void *const *args, void *ret);
void parts_step(Self *self, const void *const *args, void *ret);
void parts_shatter(Self *self, const void *const *args, void *ret);
void parts_clear(Self *self, const void *const *args, void *ret);
void ice_draw(Self *, const void *const *, void *);

void crystal_body(Self *self, const void *const *args, void *ret);
void crystal_fracture(Self *self, const void *const *args, void *ret);
void crystal_lowest(Self *self, const void *const *args, void *ret);

const Entry METHODS[] = {
	{"trail", 7, trail}, {"fire", 9, fire}, {"flames", 9, flames}, {"bolts", 10, bolts}, {"blaze", 10, blaze}, {"smear", 7, smear},
	{"parts_add", 2, parts_add}, {"parts_step", 2, parts_step}, {"parts_shatter", 5, parts_shatter}, {"parts_clear", 0, parts_clear},
	{"ice_draw", 7, ice_draw},
	{"crystal_body", 1, crystal_body}, {"crystal_fracture", 3, crystal_fracture}, {"crystal_lowest", 3, crystal_lowest},
};
const int METHOD_COUNT = sizeof(METHODS) / sizeof(METHODS[0]);

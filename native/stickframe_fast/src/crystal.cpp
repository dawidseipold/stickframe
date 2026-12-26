// Ice geometry: the loops of core/fx/sf_ice_crystal.gd, number for number.
#include "gd.h"
#include <algorithm>
using namespace gd;

namespace {
struct Pl {
	V3 n;
	float d;
	float to(V3 p) const { return dot(n, p) - d; }
};
struct Body {
	std::vector<V3> corners, tris, normals;
	std::vector<uint8_t> inner;
	float radius = 0;
};
inline V3 over(V3 a, float s) { V3 r; r.x = a.x / s; r.y = a.y / s; r.z = a.z / s; return r; }

std::vector<Pl> read_planes(const void *var) {
	List list(var);
	std::vector<Pl> out(list.size());
	for (size_t i = 0; i < out.size(); i++) {
		float v[4];
		to_plane(list.at(i), v);
		out[i] = {V3(v), v[3]};
	}
	return out;
}

// Geometry3D.compute_convex_mesh_points.
std::vector<V3> mesh_points(const std::vector<Pl> &p) {
	std::vector<V3> out;
	int count = (int)p.size();
	for (int i = count - 1; i >= 0; i--)
		for (int j = i - 1; j >= 0; j--) {
			V3 ij = cross(p[i].n, p[j].n);
			for (int k = j - 1; k >= 0; k--) {
				float denom = dot(ij, p[k].n);
				if (std::fabs(denom) < 0.00001f) continue;
				V3 at = over(cross(p[j].n, p[k].n) * p[i].d + cross(p[k].n, p[i].n) * p[j].d + ij * p[k].d, denom);
				bool out_of = false;
				for (int n = 0; n < count && !out_of; n++)
					out_of = n != i && n != j && n != k && p[n].to(at) > 0.00001f;
				if (!out_of) out.push_back(at);
			}
		}
	return out;
}
std::vector<V3> corners_of(const std::vector<Pl> &planes) {
	std::vector<V3> pts;
	for (V3 p : mesh_points(planes)) {
		bool dup = false;
		for (V3 q : pts) {
			V3 d = p - q;
			if (dot(d, d) < 1e-8) { dup = true; break; }
		}
		if (!dup) pts.push_back(p);
	}
	return pts;
}

Body body_of(const std::vector<Pl> &planes, const std::vector<V3> &pts, const uint8_t *inner, size_t inners, V3 offset) {
	Body b;
	if (pts.size() < 4) return b;
	for (V3 p : pts) {
		V3 q = p - offset;
		b.corners.push_back(q);
		b.radius = maxv(b.radius, std::sqrt(dot(q, q)));
	}
	std::vector<V3> face;
	std::vector<std::pair<double, V3>> round;
	for (size_t i = 0; i < planes.size(); i++) {
		face.clear();
		for (V3 p : pts)
			if (std::fabs(planes[i].to(p)) < 1e-4) face.push_back(p);
		if (face.size() < 3) continue;
		V3 c;
		for (V3 p : face) c = c + p;
		c = over(c, (float)face.size());
		V3 u = normalized(face[0] - c), v = cross(planes[i].n, u);
		round.clear();
		for (V3 p : face) round.push_back({std::atan2((double)dot(p - c, v), (double)dot(p - c, u)), p});
		std::sort(round.begin(), round.end(), [](const auto &a, const auto &d) { return a.first < d.first; });
		for (size_t k = 1; k + 1 < round.size(); k++) {
			b.tris.push_back(round[0].second - offset);
			b.tris.push_back(round[k].second - offset);
			b.tris.push_back(round[k + 1].second - offset);
			b.normals.push_back(planes[i].n);
			b.inner.push_back(i < inners && inner[i] != 0);
		}
	}
	return b;
}

// [corners, triangles (32-bit counts), radius, centre], corners, triangles, normals, flags.
void write(std::vector<uint8_t> &out, const Body &b, V3 centre) {
	auto put = [&](const void *data, size_t n) { const uint8_t *p = (const uint8_t *)data; out.insert(out.end(), p, p + n); };
	int32_t counts[2] = {(int32_t)b.corners.size(), (int32_t)b.normals.size()};
	put(counts, 8);
	put(&b.radius, 4);
	put(&centre, 12);
	put(b.corners.data(), b.corners.size() * 12);
	put(b.tris.data(), b.tris.size() * 12);
	put(b.normals.data(), b.normals.size() * 12);
	put(b.inner.data(), b.inner.size());
}
V3 centre_of(const std::vector<V3> &pts) {
	V3 c;
	for (V3 p : pts) c = c + p;
	return over(c, maxv(1.0f, (float)pts.size()));
}
void give(void *ret, const std::vector<uint8_t> &data) {
	Bytes out((int64_t)data.size());
	if (!data.empty()) memcpy(out.w(), data.data(), data.size());
	out.ret(ret);
}
}  // namespace

// planes. Its body around its own root.
void crystal_body(Self *, const void *const *a, void *ret) {
	std::vector<Pl> planes = read_planes(a[0]);
	std::vector<uint8_t> out;
	write(out, body_of(planes, corners_of(planes), nullptr, 0, V3()), V3());
	give(ret, out);
}

// planes, how many cells, random numbers. The bodies of its Voronoi cells, each around its centre
// (1 cell = the crystal whole, no numbers used).
void crystal_fracture(Self *, const void *const *a, void *ret) {
	std::vector<Pl> planes = read_planes(a[0]);
	int64_t count = to_int(a[1]);
	Rng rng = {to_object(a[2])};
	std::vector<uint8_t> out, inner;
	auto add = [&](const std::vector<Pl> &cell) {
		std::vector<V3> pts = corners_of(cell);
		if (pts.size() < 4) return;
		V3 cen = centre_of(pts);
		Body b = body_of(cell, pts, inner.data(), inner.size(), cen);
		if (!b.tris.empty()) write(out, b, cen);
	};
	if (count <= 1) {
		add(planes);
		give(ret, out);
		return;
	}
	std::vector<V3> pts = mesh_points(planes);
	if (pts.empty()) {
		give(ret, out);
		return;
	}
	V3 lo = pts[0], hi = pts[0];
	for (V3 p : pts) {
		lo.x = minv(lo.x, p.x); lo.y = minv(lo.y, p.y); lo.z = minv(lo.z, p.z);
		hi.x = maxv(hi.x, p.x); hi.y = maxv(hi.y, p.y); hi.z = maxv(hi.z, p.z);
	}
	std::vector<V3> seeds;
	for (int64_t tries = 0; (int64_t)seeds.size() < count && tries < count * 60; tries++) {
		double x = rng.range(lo.x, hi.x), y = rng.range(lo.y, hi.y), z = rng.range(lo.z, hi.z);
		V3 s(x, y, z);
		bool in = true;
		for (const Pl &p : planes) if (p.to(s) > 0.0f) { in = false; break; }
		if (in) seeds.push_back(s);
	}
	for (size_t i = 0; i < seeds.size(); i++) {
		std::vector<Pl> cell = planes;
		inner.assign(planes.size(), 0);
		for (size_t j = 0; j < seeds.size(); j++) {
			if (i == j) continue;
			V3 n = normalized(seeds[j] - seeds[i]);
			cell.push_back({n, dot(n, (seeds[i] + seeds[j]) * 0.5)});
			inner.push_back(1);
		}
		add(cell);
	}
	give(ret, out);
}

// corners, basis (nine numbers, by rows). The lowest corner's height.
void crystal_lowest(Self *, const void *const *a, void *ret) {
	Vec3s pts(a[0]);
	Doubles basis(a[1]);
	int64_t n = to_int(a[2]);
	V3 up(basis.r() + 3);
	double low = 1e9;
	for (int64_t i = 0; i < n; i++) low = minv(low, (double)dot(up, V3(pts.r() + i * 3)));
	ret_real(ret, low);
}

// The little of Godot's C interface this library needs (no godot-cpp).
#pragma once
#include "gdextension_interface.h"
#include <cmath>
#include <cstdint>
#include <cstring>
#include <vector>

namespace gd {
typedef struct { uint64_t v[3]; } Var;     // Variant, 24 bytes with 32-bit reals
typedef struct { uint64_t v[2]; } Packed;  // any Packed*Array
typedef struct { uint64_t v; } Name;       // StringName, String, Array

bool init(GDExtensionInterfaceGetProcAddress get, GDExtensionClassLibraryPtr lib);
void register_class();

// An argument read as a packed array; writing goes to a copy of its own, returned by [ret].
struct Bytes {
	Packed a;
	explicit Bytes(const void *var);
	explicit Bytes(int64_t size);
	~Bytes();
	const uint8_t *r() const;
	uint8_t *w();
	void ret(void *var);
};
struct Doubles {
	Packed a;
	explicit Doubles(const void *var);
	~Doubles();
	const double *r() const;
};
struct Vec3s {
	Packed a;
	explicit Vec3s(const void *var);
	~Vec3s();
	const float *r() const;
};
struct List {
	Name a;
	explicit List(const void *var);
	~List();
	const void *at(int64_t i) const;
	int64_t size() const;
};
int64_t to_int(const void *var);
double to_real(const void *var);
GDExtensionObjectPtr to_object(const void *var);
void to_plane(const void *var, float *to);  // normal, distance
void ret_int(void *var, int64_t v);
void ret_real(void *var, double v);

// RandomNumberGenerator, the very one the script uses, so the numbers stay in the same order.
struct Rng {
	GDExtensionObjectPtr o;
	double range(double lo, double hi) const;
	double unit() const;
	int64_t range_i(int64_t lo, int64_t hi) const;
	uint32_t bits() const;
};
struct Noise {
	GDExtensionObjectPtr o;
	double at(double x, double y) const;
	double at(double x, double y, double z) const;
};
}  // namespace gd

// GDScript's own arithmetic: 64-bit numbers, 32-bit vectors.
struct V2 {
	float x = 0, y = 0;
	V2() {}
	V2(double a, double b) : x((float)a), y((float)b) {}
};
inline V2 operator+(V2 a, V2 b) { V2 r; r.x = a.x + b.x; r.y = a.y + b.y; return r; }
inline V2 operator-(V2 a, V2 b) { V2 r; r.x = a.x - b.x; r.y = a.y - b.y; return r; }
inline V2 operator*(V2 a, double s) { float f = (float)s; V2 r; r.x = a.x * f; r.y = a.y * f; return r; }
inline float length(V2 a) { return std::sqrt(a.x * a.x + a.y * a.y); }
inline V2 normalized(V2 a) {
	float l = a.x * a.x + a.y * a.y;
	if (l != 0) { l = std::sqrt(l); a.x /= l; a.y /= l; }
	return a;
}
struct V3 {
	float x = 0, y = 0, z = 0;
	V3() {}
	V3(double a, double b, double c) : x((float)a), y((float)b), z((float)c) {}
	explicit V3(const float *p) : x(p[0]), y(p[1]), z(p[2]) {}
	explicit V3(const double *p) : x((float)p[0]), y((float)p[1]), z((float)p[2]) {}
};
inline V3 operator+(V3 a, V3 b) { V3 r; r.x = a.x + b.x; r.y = a.y + b.y; r.z = a.z + b.z; return r; }
inline V3 operator-(V3 a, V3 b) { V3 r; r.x = a.x - b.x; r.y = a.y - b.y; r.z = a.z - b.z; return r; }
inline V3 operator*(V3 a, double s) { float f = (float)s; V3 r; r.x = a.x * f; r.y = a.y * f; r.z = a.z * f; return r; }
inline float dot(V3 a, V3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
inline V3 cross(V3 a, V3 b) { V3 r; r.x = a.y * b.z - a.z * b.y; r.y = a.z * b.x - a.x * b.z; r.z = a.x * b.y - a.y * b.x; return r; }
inline V3 normalized(V3 a) {
	float l = a.x * a.x + a.y * a.y + a.z * a.z;
	if (l == 0) return V3();
	l = std::sqrt(l);
	a.x /= l; a.y /= l; a.z /= l;
	return a;
}
struct Xf {  // rows and origin
	V3 r[3], o;
	V3 basis(V3 v) const { V3 q; q.x = dot(r[0], v); q.y = dot(r[1], v); q.z = dot(r[2], v); return q; }
	V3 at(V3 v) const { V3 q; q.x = dot(r[0], v) + o.x; q.y = dot(r[1], v) + o.y; q.z = dot(r[2], v) + o.z; return q; }
};
inline int64_t floori(double v) { return (int64_t)std::floor(v); }
inline int64_t ceili(double v) { return (int64_t)std::ceil(v); }
inline int64_t roundi(double v) { return (int64_t)std::round(v); }
template <class T> inline T clampv(T v, T lo, T hi) { return v < lo ? lo : (v > hi ? hi : v); }
template <class T> inline T minv(T a, T b) { return a < b ? a : b; }
template <class T> inline T maxv(T a, T b) { return a > b ? a : b; }
inline double smoothstep(double a, double b, double x) {
	double s = clampv((x - a) / (b - a), 0.0, 1.0);
	return s * s * (3.0 - 2.0 * s);
}

struct Part {  // one shard, grain of powder or glint of an ice attack
	V3 p, v, from, to, axis;
	double size, spin;
	int32_t kind, born, life, tone;
	bool fl, drift, landed, path;
};
struct Self {
	std::vector<Part> parts;
};

typedef void (*Method)(Self *self, const void *const *args, void *ret);
struct Entry {
	const char *name;
	int args;
	Method call;
};
extern const Entry METHODS[];
extern const int METHOD_COUNT;

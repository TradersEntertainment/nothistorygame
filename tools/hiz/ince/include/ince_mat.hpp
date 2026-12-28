// HIZ ince katman: motorun değer türleri (real_t = float). Formüller motorun kendi sırasıyla yazıldı: sonuç bit bit aynı
// kalmalı (tests/_hiz44/sinama.gd motorla karşılaştırır). Çarp-topla birleştirme ve hızlı matematik kapalı derlenir.
#pragma once
#include <cmath>
#include <cstdint>
#include <cstring>
#include <type_traits>
#include <utility>

#ifndef _FORCE_INLINE_
#define _FORCE_INLINE_ __attribute__((always_inline)) inline
#endif
#define likely(x) __builtin_expect(!!(x), 1)
#define unlikely(x) __builtin_expect(!!(x), 0)

#define Math_PI 3.1415926535897932384626433833
#define Math_TAU 6.2831853071795864769252867666
#define CMP_EPSILON 0.00001
#define CMP_EPSILON2 (CMP_EPSILON * CMP_EPSILON)
#define UNIT_EPSILON 0.001

namespace godot {
typedef float real_t;
class Variant;
class String;

namespace Math {
_FORCE_INLINE_ float sqrt(float x) { return ::sqrtf(x); }
_FORCE_INLINE_ double sqrt(double x) { return ::sqrt(x); }
_FORCE_INLINE_ float sin(float x) { return ::sinf(x); }
_FORCE_INLINE_ double sin(double x) { return ::sin(x); }
_FORCE_INLINE_ float cos(float x) { return ::cosf(x); }
_FORCE_INLINE_ double cos(double x) { return ::cos(x); }
_FORCE_INLINE_ float atan2(float y, float x) { return ::atan2f(y, x); }
_FORCE_INLINE_ double atan2(double y, double x) { return ::atan2(y, x); }
// Motor acos/asin'i sınıra kırpar
_FORCE_INLINE_ float acos(float x) { return x < -1 ? (float)Math_PI : (x > 1 ? 0.0f : ::acosf(x)); }
_FORCE_INLINE_ float asin(float x) { return x < -1 ? (float)(-Math_PI / 2) : (x > 1 ? (float)(Math_PI / 2) : ::asinf(x)); }
_FORCE_INLINE_ double acos(double x) { return x < -1 ? Math_PI : (x > 1 ? 0.0 : ::acos(x)); }
_FORCE_INLINE_ double asin(double x) { return x < -1 ? -Math_PI / 2 : (x > 1 ? Math_PI / 2 : ::asin(x)); }
_FORCE_INLINE_ float abs(float x) { return ::fabsf(x); }
_FORCE_INLINE_ double abs(double x) { return ::fabs(x); }
_FORCE_INLINE_ float floor(float x) { return ::floorf(x); }
_FORCE_INLINE_ double floor(double x) { return ::floor(x); }
_FORCE_INLINE_ float ceil(float x) { return ::ceilf(x); }
_FORCE_INLINE_ double ceil(double x) { return ::ceil(x); }
// Çift duyarlıklı hâli eksik olan işlev GDScript sayısını önce float'a indiriyordu: roundi(-14.15 * 10) -141 yerine -142 (duruş tohumu değişti)
_FORCE_INLINE_ float round(float x) { return ::roundf(x); }
_FORCE_INLINE_ double round(double x) { return ::round(x); }
_FORCE_INLINE_ float lerp(float a, float b, float t) { return a + (b - a) * t; }
_FORCE_INLINE_ double lerp(double a, double b, double t) { return a + (b - a) * t; }
_FORCE_INLINE_ bool is_finite(float x) { return std::isfinite(x); }
_FORCE_INLINE_ bool is_finite(double x) { return std::isfinite(x); }
_FORCE_INLINE_ float snapped(float x, float adim) { return adim != 0 ? (float)(::floor((double)x / (double)adim + 0.5) * (double)adim) : x; }
_FORCE_INLINE_ double snapped(double x, double adim) { return adim != 0 ? ::floor(x / adim + 0.5) * adim : x; }
_FORCE_INLINE_ bool is_equal_approx(float a, float b, float tol) { return a == b || Math::abs(a - b) < tol; }
_FORCE_INLINE_ bool is_equal_approx(double a, double b, double tol) { return a == b || Math::abs(a - b) < tol; }
_FORCE_INLINE_ bool is_equal_approx(float a, float b) {
	if (a == b) return true;
	float tol = (float)CMP_EPSILON * Math::abs(a);
	if (tol < (float)CMP_EPSILON) tol = (float)CMP_EPSILON;
	return Math::abs(a - b) < tol;
}
_FORCE_INLINE_ bool is_equal_approx(double a, double b) {
	if (a == b) return true;
	double tol = CMP_EPSILON * Math::abs(a);
	if (tol < CMP_EPSILON) tol = CMP_EPSILON;
	return Math::abs(a - b) < tol;
}
_FORCE_INLINE_ bool is_zero_approx(float x) { return Math::abs(x) < (float)CMP_EPSILON; }
_FORCE_INLINE_ bool is_zero_approx(double x) { return Math::abs(x) < CMP_EPSILON; }
_FORCE_INLINE_ float sign(float x) { return x > 0 ? 1.0f : (x < 0 ? -1.0f : 0.0f); }
_FORCE_INLINE_ double sign(double x) { return x > 0 ? 1.0 : (x < 0 ? -1.0 : 0.0); }
} // namespace Math

// ---------------------------------------------------------------- Vector2
struct Vector2i;
struct [[nodiscard]] Vector2 {
	union {
		struct {
			real_t x, y;
		};
		real_t coord[2];
	};
	_FORCE_INLINE_ constexpr Vector2() : x(0), y(0) {}
	_FORCE_INLINE_ constexpr Vector2(real_t a, real_t b) : x(a), y(b) {}
	inline Vector2(const Vector2i &v);
	inline Vector2(const Variant &v);
	_FORCE_INLINE_ real_t &operator[](int64_t i) { return coord[i]; }
	_FORCE_INLINE_ const real_t &operator[](int64_t i) const { return coord[i]; }
	_FORCE_INLINE_ Vector2 operator+(const Vector2 &v) const { return Vector2(x + v.x, y + v.y); }
	_FORCE_INLINE_ Vector2 operator-(const Vector2 &v) const { return Vector2(x - v.x, y - v.y); }
	_FORCE_INLINE_ Vector2 operator*(const Vector2 &v) const { return Vector2(x * v.x, y * v.y); }
	_FORCE_INLINE_ Vector2 operator/(const Vector2 &v) const { return Vector2(x / v.x, y / v.y); }
	_FORCE_INLINE_ Vector2 operator*(real_t s) const { return Vector2(x * s, y * s); }
	_FORCE_INLINE_ Vector2 operator/(real_t s) const { return Vector2(x / s, y / s); }
	_FORCE_INLINE_ Vector2 operator-() const { return Vector2(-x, -y); }
	_FORCE_INLINE_ Vector2 &operator+=(const Vector2 &v) { return *this = *this + v; }
	_FORCE_INLINE_ Vector2 &operator-=(const Vector2 &v) { return *this = *this - v; }
	_FORCE_INLINE_ Vector2 &operator*=(real_t s) { return *this = *this * s; }
	_FORCE_INLINE_ Vector2 &operator*=(const Vector2 &v) { return *this = *this * v; }
	_FORCE_INLINE_ Vector2 &operator/=(real_t s) { return *this = *this / s; }
	_FORCE_INLINE_ bool operator==(const Vector2 &v) const { return x == v.x && y == v.y; }
	_FORCE_INLINE_ bool operator!=(const Vector2 &v) const { return x != v.x || y != v.y; }
	_FORCE_INLINE_ bool operator<(const Vector2 &v) const { return x == v.x ? y < v.y : x < v.x; }
	_FORCE_INLINE_ bool operator>(const Vector2 &v) const { return x == v.x ? y > v.y : x > v.x; }
	_FORCE_INLINE_ real_t length() const { return Math::sqrt(x * x + y * y); }
	_FORCE_INLINE_ real_t length_squared() const { return x * x + y * y; }
	_FORCE_INLINE_ void normalize() {
		real_t l = x * x + y * y;
		if (l != 0) {
			l = Math::sqrt(l);
			x /= l;
			y /= l;
		}
	}
	_FORCE_INLINE_ Vector2 normalized() const {
		Vector2 v = *this;
		v.normalize();
		return v;
	}
	_FORCE_INLINE_ real_t dot(const Vector2 &v) const { return x * v.x + y * v.y; }
	_FORCE_INLINE_ real_t cross(const Vector2 &v) const { return x * v.y - y * v.x; }
	_FORCE_INLINE_ real_t distance_to(const Vector2 &v) const { return Math::sqrt((x - v.x) * (x - v.x) + (y - v.y) * (y - v.y)); }
	_FORCE_INLINE_ real_t distance_squared_to(const Vector2 &v) const { return (x - v.x) * (x - v.x) + (y - v.y) * (y - v.y); }
	_FORCE_INLINE_ real_t angle() const { return Math::atan2(y, x); }
	_FORCE_INLINE_ real_t angle_to(const Vector2 &v) const { return Math::atan2(cross(v), dot(v)); }
	_FORCE_INLINE_ real_t angle_to_point(const Vector2 &v) const { return (v - *this).angle(); }
	_FORCE_INLINE_ Vector2 direction_to(const Vector2 &v) const { return Vector2(v.x - x, v.y - y).normalized(); }
	_FORCE_INLINE_ Vector2 lerp(const Vector2 &v, real_t t) const { return Vector2(Math::lerp(x, v.x, t), Math::lerp(y, v.y, t)); }
	_FORCE_INLINE_ Vector2 rotated(real_t a) const {
		real_t s = Math::sin(a), c = Math::cos(a);
		return Vector2(x * c - y * s, x * s + y * c);
	}
	_FORCE_INLINE_ Vector2 orthogonal() const { return Vector2(y, -x); }
	_FORCE_INLINE_ Vector2 abs() const { return Vector2(Math::abs(x), Math::abs(y)); }
	_FORCE_INLINE_ Vector2 clamp(const Vector2 &az, const Vector2 &cok) const { return Vector2((x < az.x ? az.x : (x > cok.x ? cok.x : x)), (y < az.y ? az.y : (y > cok.y ? cok.y : y))); }
	_FORCE_INLINE_ Vector2 limit_length(real_t len = 1.0f) const {
		const real_t l = length();
		Vector2 v = *this;
		if (l > 0 && len < l) {
			v /= l;
			v *= len;
		}
		return v;
	}
	_FORCE_INLINE_ Vector2 move_toward(const Vector2 &to, real_t d) const {
		Vector2 v = *this, vd = to - v;
		real_t len = vd.length();
		return len <= d || len < (real_t)CMP_EPSILON ? to : v + vd / len * d;
	}
	_FORCE_INLINE_ bool is_equal_approx(const Vector2 &v) const { return Math::is_equal_approx(x, v.x) && Math::is_equal_approx(y, v.y); }
	_FORCE_INLINE_ bool is_zero_approx() const { return Math::is_zero_approx(x) && Math::is_zero_approx(y); }
	_FORCE_INLINE_ bool is_finite() const { return Math::is_finite(x) && Math::is_finite(y); }
};
_FORCE_INLINE_ Vector2 operator*(real_t s, const Vector2 &v) { return v * s; }

struct [[nodiscard]] Vector2i {
	union {
		struct {
			int32_t x, y;
		};
		int32_t coord[2];
	};
	_FORCE_INLINE_ constexpr Vector2i() : x(0), y(0) {}
	_FORCE_INLINE_ constexpr Vector2i(int32_t a, int32_t b) : x(a), y(b) {}
	_FORCE_INLINE_ Vector2i(const Vector2 &v) : x((int32_t)v.x), y((int32_t)v.y) {}
	inline Vector2i(const Variant &v);
	_FORCE_INLINE_ int32_t &operator[](int64_t i) { return coord[i]; }
	_FORCE_INLINE_ const int32_t &operator[](int64_t i) const { return coord[i]; }
	_FORCE_INLINE_ Vector2i operator+(const Vector2i &v) const { return Vector2i(x + v.x, y + v.y); }
	_FORCE_INLINE_ Vector2i operator-(const Vector2i &v) const { return Vector2i(x - v.x, y - v.y); }
	_FORCE_INLINE_ Vector2i operator-() const { return Vector2i(-x, -y); }
	_FORCE_INLINE_ bool operator==(const Vector2i &v) const { return x == v.x && y == v.y; }
	_FORCE_INLINE_ bool operator!=(const Vector2i &v) const { return x != v.x || y != v.y; }
};
inline Vector2::Vector2(const Vector2i &v) : x((real_t)v.x), y((real_t)v.y) {}

// ---------------------------------------------------------------- Vector3
struct Vector3i;
struct [[nodiscard]] Vector3 {
	enum Axis { AXIS_X,
		AXIS_Y,
		AXIS_Z };
	union {
		struct {
			real_t x, y, z;
		};
		real_t coord[3];
	};
	_FORCE_INLINE_ constexpr Vector3() : x(0), y(0), z(0) {}
	_FORCE_INLINE_ constexpr Vector3(real_t a, real_t b, real_t c) : x(a), y(b), z(c) {}
	inline Vector3(const Vector3i &v);
	inline Vector3(const Variant &v);
	_FORCE_INLINE_ real_t &operator[](int64_t i) { return coord[i]; }
	_FORCE_INLINE_ const real_t &operator[](int64_t i) const { return coord[i]; }
	_FORCE_INLINE_ Vector3 operator+(const Vector3 &v) const { return Vector3(x + v.x, y + v.y, z + v.z); }
	_FORCE_INLINE_ Vector3 operator-(const Vector3 &v) const { return Vector3(x - v.x, y - v.y, z - v.z); }
	_FORCE_INLINE_ Vector3 operator*(const Vector3 &v) const { return Vector3(x * v.x, y * v.y, z * v.z); }
	_FORCE_INLINE_ Vector3 operator/(const Vector3 &v) const { return Vector3(x / v.x, y / v.y, z / v.z); }
	_FORCE_INLINE_ Vector3 operator*(real_t s) const { return Vector3(x * s, y * s, z * s); }
	_FORCE_INLINE_ Vector3 operator/(real_t s) const { return Vector3(x / s, y / s, z / s); }
	_FORCE_INLINE_ Vector3 operator-() const { return Vector3(-x, -y, -z); }
	_FORCE_INLINE_ Vector3 &operator+=(const Vector3 &v) { return *this = *this + v; }
	_FORCE_INLINE_ Vector3 &operator-=(const Vector3 &v) { return *this = *this - v; }
	_FORCE_INLINE_ Vector3 &operator*=(real_t s) { return *this = *this * s; }
	_FORCE_INLINE_ Vector3 &operator*=(const Vector3 &v) { return *this = *this * v; }
	_FORCE_INLINE_ Vector3 &operator/=(real_t s) { return *this = *this / s; }
	_FORCE_INLINE_ bool operator==(const Vector3 &v) const { return x == v.x && y == v.y && z == v.z; }
	_FORCE_INLINE_ bool operator!=(const Vector3 &v) const { return x != v.x || y != v.y || z != v.z; }
	_FORCE_INLINE_ bool operator<(const Vector3 &v) const { return x == v.x ? (y == v.y ? z < v.z : y < v.y) : x < v.x; }
	_FORCE_INLINE_ bool operator>(const Vector3 &v) const { return x == v.x ? (y == v.y ? z > v.z : y > v.y) : x > v.x; }
	_FORCE_INLINE_ real_t length_squared() const {
		real_t x2 = x * x, y2 = y * y, z2 = z * z;
		return x2 + y2 + z2;
	}
	_FORCE_INLINE_ real_t length() const { return Math::sqrt(length_squared()); }
	_FORCE_INLINE_ void normalize() {
		real_t k = length_squared();
		if (k == 0) {
			x = y = z = 0;
		} else {
			real_t l = Math::sqrt(k);
			x /= l;
			y /= l;
			z /= l;
		}
	}
	_FORCE_INLINE_ Vector3 normalized() const {
		Vector3 v = *this;
		v.normalize();
		return v;
	}
	_FORCE_INLINE_ real_t dot(const Vector3 &v) const { return x * v.x + y * v.y + z * v.z; }
	_FORCE_INLINE_ Vector3 cross(const Vector3 &v) const { return Vector3((y * v.z) - (z * v.y), (z * v.x) - (x * v.z), (x * v.y) - (y * v.x)); }
	_FORCE_INLINE_ real_t distance_to(const Vector3 &v) const { return (v - *this).length(); }
	_FORCE_INLINE_ real_t distance_squared_to(const Vector3 &v) const { return (v - *this).length_squared(); }
	_FORCE_INLINE_ real_t angle_to(const Vector3 &v) const { return Math::atan2(cross(v).length(), dot(v)); }
	_FORCE_INLINE_ real_t signed_angle_to(const Vector3 &v, const Vector3 &eksen) const {
		Vector3 c = cross(v);
		real_t a = Math::atan2(c.length(), dot(v));
		return c.dot(eksen) < 0 ? -a : a;
	}
	_FORCE_INLINE_ Vector3 direction_to(const Vector3 &v) const { return Vector3(v.x - x, v.y - y, v.z - z).normalized(); }
	_FORCE_INLINE_ Vector3 lerp(const Vector3 &v, real_t t) const { return Vector3(Math::lerp(x, v.x, t), Math::lerp(y, v.y, t), Math::lerp(z, v.z, t)); }
	Vector3 slerp(const Vector3 &v, real_t t) const;
	Vector3 rotated(const Vector3 &eksen, real_t aci) const;
	_FORCE_INLINE_ Vector3 move_toward(const Vector3 &to, real_t d) const {
		Vector3 v = *this, vd = to - v;
		real_t len = vd.length();
		return len <= d || len < (real_t)CMP_EPSILON ? to : v + vd / len * d;
	}
	_FORCE_INLINE_ Vector3 limit_length(real_t len = 1.0f) const {
		const real_t l = length();
		Vector3 v = *this;
		if (l > 0 && len < l) {
			v /= l;
			v *= len;
		}
		return v;
	}
	_FORCE_INLINE_ Vector3 project(const Vector3 &v) const { return v * (dot(v) / v.length_squared()); }
	_FORCE_INLINE_ Vector3 slide(const Vector3 &n) const { return *this - n * dot(n); }
	_FORCE_INLINE_ Vector3 reflect(const Vector3 &n) const { return n * 2.0f * dot(n) - *this; }
	_FORCE_INLINE_ Vector3 bounce(const Vector3 &n) const { return -reflect(n); }
	_FORCE_INLINE_ Vector3 abs() const { return Vector3(Math::abs(x), Math::abs(y), Math::abs(z)); }
	_FORCE_INLINE_ Vector3 clamp(const Vector3 &az, const Vector3 &cok) const { return Vector3((x < az.x ? az.x : (x > cok.x ? cok.x : x)), (y < az.y ? az.y : (y > cok.y ? cok.y : y)), (z < az.z ? az.z : (z > cok.z ? cok.z : z))); }
	_FORCE_INLINE_ Vector3 sign() const { return Vector3(Math::sign(x), Math::sign(y), Math::sign(z)); }
	_FORCE_INLINE_ Vector3 floor() const { return Vector3(Math::floor(x), Math::floor(y), Math::floor(z)); }
	_FORCE_INLINE_ Vector3 round() const { return Vector3(Math::round(x), Math::round(y), Math::round(z)); }
	_FORCE_INLINE_ Vector3 min(const Vector3 &v) const { return Vector3(x < v.x ? x : v.x, y < v.y ? y : v.y, z < v.z ? z : v.z); }
	_FORCE_INLINE_ Vector3 max(const Vector3 &v) const { return Vector3(x > v.x ? x : v.x, y > v.y ? y : v.y, z > v.z ? z : v.z); }
	_FORCE_INLINE_ Vector3 snapped(const Vector3 &a) const { return Vector3(Math::snapped(x, a.x), Math::snapped(y, a.y), Math::snapped(z, a.z)); }
	_FORCE_INLINE_ Vector3 snappedf(real_t a) const { return snapped(Vector3(a, a, a)); }
	_FORCE_INLINE_ Axis max_axis_index() const { return x < y ? (y < z ? AXIS_Z : AXIS_Y) : (x < z ? AXIS_Z : AXIS_X); }
	_FORCE_INLINE_ Axis min_axis_index() const { return x < y ? (x < z ? AXIS_X : AXIS_Z) : (y < z ? AXIS_Y : AXIS_Z); }
	_FORCE_INLINE_ bool is_equal_approx(const Vector3 &v) const { return Math::is_equal_approx(x, v.x) && Math::is_equal_approx(y, v.y) && Math::is_equal_approx(z, v.z); }
	_FORCE_INLINE_ bool is_zero_approx() const { return Math::is_zero_approx(x) && Math::is_zero_approx(y) && Math::is_zero_approx(z); }
	_FORCE_INLINE_ bool is_normalized() const { return Math::is_equal_approx(length_squared(), 1.0f, (real_t)UNIT_EPSILON); }
	_FORCE_INLINE_ bool is_finite() const { return Math::is_finite(x) && Math::is_finite(y) && Math::is_finite(z); }
};
_FORCE_INLINE_ Vector3 operator*(real_t s, const Vector3 &v) { return v * s; }

struct [[nodiscard]] Vector3i {
	union {
		struct {
			int32_t x, y, z;
		};
		int32_t coord[3];
	};
	_FORCE_INLINE_ constexpr Vector3i() : x(0), y(0), z(0) {}
	_FORCE_INLINE_ constexpr Vector3i(int32_t a, int32_t b, int32_t c) : x(a), y(b), z(c) {}
	_FORCE_INLINE_ Vector3i(const Vector3 &v) : x((int32_t)v.x), y((int32_t)v.y), z((int32_t)v.z) {}
	inline Vector3i(const Variant &v);
	_FORCE_INLINE_ int32_t &operator[](int64_t i) { return coord[i]; }
	_FORCE_INLINE_ const int32_t &operator[](int64_t i) const { return coord[i]; }
	_FORCE_INLINE_ Vector3i operator+(const Vector3i &v) const { return Vector3i(x + v.x, y + v.y, z + v.z); }
	_FORCE_INLINE_ Vector3i operator-(const Vector3i &v) const { return Vector3i(x - v.x, y - v.y, z - v.z); }
	_FORCE_INLINE_ bool operator==(const Vector3i &v) const { return x == v.x && y == v.y && z == v.z; }
	_FORCE_INLINE_ bool operator!=(const Vector3i &v) const { return x != v.x || y != v.y || z != v.z; }
};
inline Vector3::Vector3(const Vector3i &v) : x((real_t)v.x), y((real_t)v.y), z((real_t)v.z) {}

// ---------------------------------------------------------------- Vector4
struct [[nodiscard]] Vector4 {
	union {
		struct {
			real_t x, y, z, w;
		};
		real_t components[4];
	};
	_FORCE_INLINE_ constexpr Vector4() : x(0), y(0), z(0), w(0) {}
	_FORCE_INLINE_ constexpr Vector4(real_t a, real_t b, real_t c, real_t d) : x(a), y(b), z(c), w(d) {}
	inline Vector4(const Variant &v);
	_FORCE_INLINE_ real_t &operator[](int64_t i) { return components[i]; }
	_FORCE_INLINE_ const real_t &operator[](int64_t i) const { return components[i]; }
	_FORCE_INLINE_ Vector4 operator+(const Vector4 &v) const { return Vector4(x + v.x, y + v.y, z + v.z, w + v.w); }
	_FORCE_INLINE_ Vector4 operator-(const Vector4 &v) const { return Vector4(x - v.x, y - v.y, z - v.z, w - v.w); }
	_FORCE_INLINE_ Vector4 operator*(const Vector4 &v) const { return Vector4(x * v.x, y * v.y, z * v.z, w * v.w); }
	_FORCE_INLINE_ Vector4 operator/(const Vector4 &v) const { return Vector4(x / v.x, y / v.y, z / v.z, w / v.w); }
	_FORCE_INLINE_ Vector4 operator*(real_t s) const { return Vector4(x * s, y * s, z * s, w * s); }
	_FORCE_INLINE_ Vector4 operator/(real_t s) const { return *this * (1.0f / s); }
	_FORCE_INLINE_ Vector4 operator-() const { return Vector4(-x, -y, -z, -w); }
	_FORCE_INLINE_ bool operator==(const Vector4 &v) const { return x == v.x && y == v.y && z == v.z && w == v.w; }
	_FORCE_INLINE_ bool operator!=(const Vector4 &v) const { return !(*this == v); }
	_FORCE_INLINE_ real_t dot(const Vector4 &v) const { return x * v.x + y * v.y + z * v.z + w * v.w; }
	_FORCE_INLINE_ real_t distance_squared_to(const Vector4 &v) const { return (v - *this).length_squared(); }
	_FORCE_INLINE_ real_t distance_to(const Vector4 &v) const { return (v - *this).length(); }
	_FORCE_INLINE_ real_t length_squared() const { return dot(*this); }
	_FORCE_INLINE_ real_t length() const { return Math::sqrt(length_squared()); }
	_FORCE_INLINE_ Vector4 normalized() const {
		real_t k = length_squared();
		return k == 0 ? Vector4() : *this / Math::sqrt(k);
	}
	_FORCE_INLINE_ Vector4 abs() const { return Vector4(Math::abs(x), Math::abs(y), Math::abs(z), Math::abs(w)); }
	_FORCE_INLINE_ Vector4 lerp(const Vector4 &v, real_t t) const { return Vector4(Math::lerp(x, v.x, t), Math::lerp(y, v.y, t), Math::lerp(z, v.z, t), Math::lerp(w, v.w, t)); }
	_FORCE_INLINE_ bool is_equal_approx(const Vector4 &v) const { return Math::is_equal_approx(x, v.x) && Math::is_equal_approx(y, v.y) && Math::is_equal_approx(z, v.z) && Math::is_equal_approx(w, v.w); }
};
_FORCE_INLINE_ Vector4 operator*(real_t s, const Vector4 &v) { return v * s; }
struct [[nodiscard]] Vector4i {
	int32_t x, y, z, w;
	_FORCE_INLINE_ constexpr Vector4i() : x(0), y(0), z(0), w(0) {}
	_FORCE_INLINE_ constexpr Vector4i(int32_t a, int32_t b, int32_t c, int32_t d) : x(a), y(b), z(c), w(d) {}
	inline Vector4i(const Variant &v);
	_FORCE_INLINE_ bool operator==(const Vector4i &v) const { return x == v.x && y == v.y && z == v.z && w == v.w; }
	_FORCE_INLINE_ bool operator!=(const Vector4i &v) const { return !(*this == v); }
};

// ---------------------------------------------------------------- Rect2 / Plane / Color
struct [[nodiscard]] Rect2 {
	Vector2 position, size;
	Rect2() {}
	_FORCE_INLINE_ Rect2(real_t x, real_t y, real_t w, real_t h) : position(x, y), size(w, h) {}
	_FORCE_INLINE_ Rect2(const Vector2 &p, const Vector2 &s) : position(p), size(s) {}
	inline Rect2(const Variant &v);
	_FORCE_INLINE_ Vector2 get_end() const { return position + size; }
	_FORCE_INLINE_ Vector2 get_center() const { return position + (size * 0.5f); }
	_FORCE_INLINE_ bool has_point(const Vector2 &p) const { return !(p.x < position.x || p.y < position.y || p.x >= position.x + size.x || p.y >= position.y + size.y); }
	_FORCE_INLINE_ bool operator==(const Rect2 &r) const { return position == r.position && size == r.size; }
	_FORCE_INLINE_ bool operator!=(const Rect2 &r) const { return !(*this == r); }
};
struct [[nodiscard]] Rect2i {
	Vector2i position, size;
	Rect2i() {}
	_FORCE_INLINE_ Rect2i(int32_t x, int32_t y, int32_t w, int32_t h) : position(x, y), size(w, h) {}
	_FORCE_INLINE_ Rect2i(const Vector2i &p, const Vector2i &s) : position(p), size(s) {}
	inline Rect2i(const Variant &v);
	_FORCE_INLINE_ bool operator==(const Rect2i &r) const { return position == r.position && size == r.size; }
	_FORCE_INLINE_ bool operator!=(const Rect2i &r) const { return !(*this == r); }
};
struct [[nodiscard]] Plane {
	Vector3 normal;
	real_t d = 0;
	Plane() {}
	_FORCE_INLINE_ Plane(real_t a, real_t b, real_t c, real_t e) : normal(a, b, c), d(e) {}
	_FORCE_INLINE_ Plane(const Vector3 &n, real_t e = 0.0f) : normal(n), d(e) {}
	_FORCE_INLINE_ Plane(const Vector3 &n, const Vector3 &p) : normal(n), d(n.dot(p)) {}
	inline Plane(const Variant &v);
	_FORCE_INLINE_ real_t distance_to(const Vector3 &p) const { return normal.dot(p) - d; }
	_FORCE_INLINE_ Vector3 project(const Vector3 &p) const { return p - normal * distance_to(p); }
	_FORCE_INLINE_ bool operator==(const Plane &p) const { return normal == p.normal && d == p.d; }
	_FORCE_INLINE_ bool operator!=(const Plane &p) const { return !(*this == p); }
};
struct [[nodiscard]] Color {
	float r = 0, g = 0, b = 0, a = 1;
	_FORCE_INLINE_ Color() {}
	_FORCE_INLINE_ Color(float x, float y, float z, float w = 1.0f) : r(x), g(y), b(z), a(w) {}
	_FORCE_INLINE_ Color(const Color &c, float w) : r(c.r), g(c.g), b(c.b), a(w) {}
	inline Color(const Variant &v);
	_FORCE_INLINE_ Color operator+(const Color &c) const { return Color(r + c.r, g + c.g, b + c.b, a + c.a); }
	_FORCE_INLINE_ Color operator-(const Color &c) const { return Color(r - c.r, g - c.g, b - c.b, a - c.a); }
	_FORCE_INLINE_ Color operator*(const Color &c) const { return Color(r * c.r, g * c.g, b * c.b, a * c.a); }
	_FORCE_INLINE_ Color operator*(float s) const { return Color(r * s, g * s, b * s, a * s); }
	_FORCE_INLINE_ Color operator/(float s) const { return Color(r / s, g / s, b / s, a / s); }
	_FORCE_INLINE_ bool operator==(const Color &c) const { return r == c.r && g == c.g && b == c.b && a == c.a; }
	_FORCE_INLINE_ bool operator!=(const Color &c) const { return !(*this == c); }
	_FORCE_INLINE_ float get_luminance() const { return 0.2126f * r + 0.7152f * g + 0.0722f * b; }
	_FORCE_INLINE_ Color lerp(const Color &c, float t) const { return Color(Math::lerp(r, c.r, t), Math::lerp(g, c.g, t), Math::lerp(b, c.b, t), Math::lerp(a, c.a, t)); }
	Color srgb_to_linear() const; // üs alma motorun C kitaplığıyla: motora sorulur (ince.cpp)
	Color linear_to_srgb() const;
	String to_html(bool alfa = true) const;
	_FORCE_INLINE_ Color darkened(float t) const { return Color(r * (1.0f - t), g * (1.0f - t), b * (1.0f - t), a); }
	_FORCE_INLINE_ Color lightened(float t) const { return Color(r + (1.0f - r) * t, g + (1.0f - g) * t, b + (1.0f - b) * t, a); }
};

// ---------------------------------------------------------------- Quaternion
struct Basis;
struct [[nodiscard]] Quaternion {
	union {
		struct {
			real_t x, y, z, w;
		};
		real_t components[4];
	};
	_FORCE_INLINE_ constexpr Quaternion() : x(0), y(0), z(0), w(1) {}
	_FORCE_INLINE_ constexpr Quaternion(real_t a, real_t b, real_t c, real_t d) : x(a), y(b), z(c), w(d) {}
	Quaternion(const Vector3 &eksen, real_t aci);
	inline Quaternion(const Basis &b);
	inline Quaternion(const Variant &v);
	static Quaternion from_euler(const Vector3 &e);
	Vector3 get_euler(int64_t sira = 2) const;
	_FORCE_INLINE_ real_t &operator[](int64_t i) { return components[i]; }
	_FORCE_INLINE_ const real_t &operator[](int64_t i) const { return components[i]; }
	_FORCE_INLINE_ real_t dot(const Quaternion &q) const { return x * q.x + y * q.y + z * q.z + w * q.w; }
	_FORCE_INLINE_ real_t length_squared() const { return dot(*this); }
	_FORCE_INLINE_ real_t length() const { return Math::sqrt(length_squared()); }
	_FORCE_INLINE_ Quaternion operator+(const Quaternion &q) const { return Quaternion(x + q.x, y + q.y, z + q.z, w + q.w); }
	_FORCE_INLINE_ Quaternion operator-(const Quaternion &q) const { return Quaternion(x - q.x, y - q.y, z - q.z, w - q.w); }
	_FORCE_INLINE_ Quaternion operator-() const { return Quaternion(-x, -y, -z, -w); }
	_FORCE_INLINE_ Quaternion operator*(real_t s) const { return Quaternion(x * s, y * s, z * s, w * s); }
	_FORCE_INLINE_ Quaternion operator/(real_t s) const { return *this * (1.0f / s); }
	_FORCE_INLINE_ Quaternion operator*(const Quaternion &q) const {
		return Quaternion(w * q.x + x * q.w + y * q.z - z * q.y,
				w * q.y + y * q.w + z * q.x - x * q.z,
				w * q.z + z * q.w + x * q.y - y * q.x,
				w * q.w - x * q.x - y * q.y - z * q.z);
	}
	_FORCE_INLINE_ Quaternion &operator*=(const Quaternion &q) { return *this = *this * q; }
	_FORCE_INLINE_ bool operator==(const Quaternion &q) const { return x == q.x && y == q.y && z == q.z && w == q.w; }
	_FORCE_INLINE_ bool operator!=(const Quaternion &q) const { return x != q.x || y != q.y || z != q.z || w != q.w; }
	_FORCE_INLINE_ Quaternion normalized() const { return *this / length(); }
	_FORCE_INLINE_ bool is_normalized() const { return Math::is_equal_approx(length_squared(), 1.0f, (real_t)UNIT_EPSILON); }
	_FORCE_INLINE_ Quaternion inverse() const { return Quaternion(-x, -y, -z, w); }
	_FORCE_INLINE_ real_t angle_to(const Quaternion &q) const {
		real_t d = dot(q);
		return Math::acos(d * d * 2 - 1);
	}
	_FORCE_INLINE_ real_t get_angle() const { return 2 * Math::acos(w); }
	_FORCE_INLINE_ Vector3 get_axis() const {
		if (Math::abs(w) > 1 - (real_t)CMP_EPSILON) return Vector3(x, y, z);
		real_t r = ((real_t)1) / Math::sqrt(1 - w * w);
		return Vector3(x * r, y * r, z * r);
	}
	_FORCE_INLINE_ bool is_equal_approx(const Quaternion &q) const { return Math::is_equal_approx(x, q.x) && Math::is_equal_approx(y, q.y) && Math::is_equal_approx(z, q.z) && Math::is_equal_approx(w, q.w); }
	_FORCE_INLINE_ bool is_finite() const { return Math::is_finite(x) && Math::is_finite(y) && Math::is_finite(z) && Math::is_finite(w); }
	Quaternion slerp(const Quaternion &q, real_t t) const;
	Quaternion slerpni(const Quaternion &q, real_t t) const;
	_FORCE_INLINE_ Vector3 xform(const Vector3 &v) const {
		Vector3 u(x, y, z);
		Vector3 uv = u.cross(v);
		return v + ((uv * w) + u.cross(uv)) * ((real_t)2);
	}
	_FORCE_INLINE_ Vector3 xform_inv(const Vector3 &v) const { return inverse().xform(v); }
};
_FORCE_INLINE_ Quaternion operator*(real_t s, const Quaternion &q) { return q * s; }

// ---------------------------------------------------------------- Basis (satır öncelikli)
struct [[nodiscard]] Basis {
	Vector3 rows[3] = { Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1) };
	_FORCE_INLINE_ Basis() {}
	_FORCE_INLINE_ Basis(real_t xx, real_t xy, real_t xz, real_t yx, real_t yy, real_t yz, real_t zx, real_t zy, real_t zz) : rows{ Vector3(xx, xy, xz), Vector3(yx, yy, yz), Vector3(zx, zy, zz) } {}
	_FORCE_INLINE_ Basis(const Vector3 &x, const Vector3 &y, const Vector3 &z) : rows{ Vector3(x.x, y.x, z.x), Vector3(x.y, y.y, z.y), Vector3(x.z, y.z, z.z) } {}
	_FORCE_INLINE_ Basis(const Quaternion &q) { set_quaternion(q); }
	Basis(const Vector3 &eksen, real_t aci);
	inline Basis(const Variant &v);
	static Basis from_euler(const Vector3 &e, int64_t sira = 2);
	static _FORCE_INLINE_ Basis from_scale(const Vector3 &s) { return Basis(s.x, 0, 0, 0, s.y, 0, 0, 0, s.z); }
	static Basis looking_at(const Vector3 &hedef, const Vector3 &yukari = Vector3(0, 1, 0), bool model_onu = false);
	_FORCE_INLINE_ void set(real_t xx, real_t xy, real_t xz, real_t yx, real_t yy, real_t yz, real_t zx, real_t zy, real_t zz) {
		rows[0] = Vector3(xx, xy, xz);
		rows[1] = Vector3(yx, yy, yz);
		rows[2] = Vector3(zx, zy, zz);
	}
	_FORCE_INLINE_ void set_quaternion(const Quaternion &q) {
		real_t d = q.length_squared();
		real_t s = 2.0f / d;
		real_t xs = q.x * s, ys = q.y * s, zs = q.z * s;
		real_t wx = q.w * xs, wy = q.w * ys, wz = q.w * zs;
		real_t xx = q.x * xs, xy = q.x * ys, xz = q.x * zs;
		real_t yy = q.y * ys, yz = q.y * zs, zz = q.z * zs;
		set(1.0f - (yy + zz), xy - wz, xz + wy,
				xy + wz, 1.0f - (xx + zz), yz - wx,
				xz - wy, yz + wx, 1.0f - (xx + yy));
	}
	_FORCE_INLINE_ const Vector3 &operator[](int64_t i) const { return rows[i]; }
	_FORCE_INLINE_ Vector3 &operator[](int64_t i) { return rows[i]; }
	_FORCE_INLINE_ Vector3 get_column(int64_t i) const { return Vector3(rows[0][i], rows[1][i], rows[2][i]); }
	_FORCE_INLINE_ void set_column(int64_t i, const Vector3 &v) {
		rows[0][i] = v.x;
		rows[1][i] = v.y;
		rows[2][i] = v.z;
	}
	_FORCE_INLINE_ real_t tdotx(const Vector3 &v) const { return rows[0][0] * v[0] + rows[1][0] * v[1] + rows[2][0] * v[2]; }
	_FORCE_INLINE_ real_t tdoty(const Vector3 &v) const { return rows[0][1] * v[0] + rows[1][1] * v[1] + rows[2][1] * v[2]; }
	_FORCE_INLINE_ real_t tdotz(const Vector3 &v) const { return rows[0][2] * v[0] + rows[1][2] * v[1] + rows[2][2] * v[2]; }
	_FORCE_INLINE_ Basis operator*(const Basis &m) const {
		return Basis(m.tdotx(rows[0]), m.tdoty(rows[0]), m.tdotz(rows[0]),
				m.tdotx(rows[1]), m.tdoty(rows[1]), m.tdotz(rows[1]),
				m.tdotx(rows[2]), m.tdoty(rows[2]), m.tdotz(rows[2]));
	}
	_FORCE_INLINE_ Basis &operator*=(const Basis &m) { return *this = *this * m; }
	_FORCE_INLINE_ Basis operator*(real_t s) const { return Basis(rows[0][0] * s, rows[0][1] * s, rows[0][2] * s, rows[1][0] * s, rows[1][1] * s, rows[1][2] * s, rows[2][0] * s, rows[2][1] * s, rows[2][2] * s); }
	_FORCE_INLINE_ bool operator==(const Basis &m) const { return rows[0] == m.rows[0] && rows[1] == m.rows[1] && rows[2] == m.rows[2]; }
	_FORCE_INLINE_ bool operator!=(const Basis &m) const { return !(*this == m); }
	_FORCE_INLINE_ Vector3 xform(const Vector3 &v) const { return Vector3(rows[0].dot(v), rows[1].dot(v), rows[2].dot(v)); }
	_FORCE_INLINE_ Vector3 xform_inv(const Vector3 &v) const {
		return Vector3((rows[0][0] * v.x) + (rows[1][0] * v.y) + (rows[2][0] * v.z),
				(rows[0][1] * v.x) + (rows[1][1] * v.y) + (rows[2][1] * v.z),
				(rows[0][2] * v.x) + (rows[1][2] * v.y) + (rows[2][2] * v.z));
	}
	_FORCE_INLINE_ real_t determinant() const {
		return rows[0][0] * (rows[1][1] * rows[2][2] - rows[2][1] * rows[1][2]) -
				rows[1][0] * (rows[0][1] * rows[2][2] - rows[2][1] * rows[0][2]) +
				rows[2][0] * (rows[0][1] * rows[1][2] - rows[1][1] * rows[0][2]);
	}
	_FORCE_INLINE_ void transpose() {
		std::swap(rows[0][1], rows[1][0]);
		std::swap(rows[0][2], rows[2][0]);
		std::swap(rows[1][2], rows[2][1]);
	}
	_FORCE_INLINE_ Basis transposed() const {
		Basis b = *this;
		b.transpose();
		return b;
	}
	void invert();
	_FORCE_INLINE_ Basis inverse() const {
		Basis b = *this;
		b.invert();
		return b;
	}
	_FORCE_INLINE_ void orthonormalize() {
		Vector3 x = get_column(0), y = get_column(1), z = get_column(2);
		x.normalize();
		y = (y - x * (x.dot(y)));
		y.normalize();
		z = (z - x * (x.dot(z)) - y * (y.dot(z)));
		z.normalize();
		set_column(0, x);
		set_column(1, y);
		set_column(2, z);
	}
	_FORCE_INLINE_ Basis orthonormalized() const {
		Basis b = *this;
		b.orthonormalize();
		return b;
	}
	_FORCE_INLINE_ Vector3 get_scale_abs() const { return Vector3(get_column(0).length(), get_column(1).length(), get_column(2).length()); }
	_FORCE_INLINE_ Vector3 get_scale() const { return get_scale_abs() * Math::sign(determinant()); }
	_FORCE_INLINE_ void scale(const Vector3 &s) {
		rows[0] *= s.x;
		rows[1] *= s.y;
		rows[2] *= s.z;
	}
	_FORCE_INLINE_ Basis scaled(const Vector3 &s) const {
		Basis b = *this;
		b.scale(s);
		return b;
	}
	Quaternion get_quaternion() const;
	Quaternion get_rotation_quaternion() const;
	Vector3 get_euler(int64_t sira = 2) const;
	_FORCE_INLINE_ Basis rotated(const Vector3 &eksen, real_t aci) const { return Basis(eksen, aci) * (*this); }
	Basis slerp(const Basis &b, real_t t) const;
	_FORCE_INLINE_ bool is_equal_approx(const Basis &b) const { return rows[0].is_equal_approx(b.rows[0]) && rows[1].is_equal_approx(b.rows[1]) && rows[2].is_equal_approx(b.rows[2]); }
	_FORCE_INLINE_ bool is_finite() const { return rows[0].is_finite() && rows[1].is_finite() && rows[2].is_finite(); }
};
inline Quaternion::Quaternion(const Basis &b) { *this = b.get_quaternion(); }

// ---------------------------------------------------------------- AABB
struct [[nodiscard]] AABB {
	Vector3 position, size;
	_FORCE_INLINE_ AABB() {}
	_FORCE_INLINE_ AABB(const Vector3 &p, const Vector3 &s) : position(p), size(s) {}
	inline AABB(const Variant &v);
	_FORCE_INLINE_ bool operator==(const AABB &a) const { return position == a.position && size == a.size; }
	_FORCE_INLINE_ bool operator!=(const AABB &a) const { return !(*this == a); }
	_FORCE_INLINE_ Vector3 get_end() const { return position + size; }
	_FORCE_INLINE_ Vector3 get_center() const { return position + (size * 0.5f); }
	_FORCE_INLINE_ real_t get_volume() const { return size.x * size.y * size.z; }
	_FORCE_INLINE_ bool has_point(const Vector3 &p) const {
		if (p.x < position.x || p.y < position.y || p.z < position.z) return false;
		return !(p.x > position.x + size.x || p.y > position.y + size.y || p.z > position.z + size.z);
	}
	_FORCE_INLINE_ bool intersects(const AABB &a) const {
		return !(position.x >= (a.position.x + a.size.x) || (position.x + size.x) <= a.position.x || position.y >= (a.position.y + a.size.y) ||
				(position.y + size.y) <= a.position.y || position.z >= (a.position.z + a.size.z) || (position.z + size.z) <= a.position.z);
	}
	Vector3 get_endpoint(int64_t i) const;
	_FORCE_INLINE_ Vector3 get_support(const Vector3 &y) const {
		Vector3 s = position;
		if (y.x > 0.0f) s.x += size.x;
		if (y.y > 0.0f) s.y += size.y;
		if (y.z > 0.0f) s.z += size.z;
		return s;
	}
	_FORCE_INLINE_ int64_t get_shortest_axis_index() const {
		int64_t e = 0;
		real_t b = size.x;
		if (size.y < b) {
			e = 1;
			b = size.y;
		}
		return size.z < b ? 2 : e;
	}
	_FORCE_INLINE_ int64_t get_longest_axis_index() const {
		int64_t e = 0;
		real_t b = size.x;
		if (size.y > b) {
			e = 1;
			b = size.y;
		}
		return size.z > b ? 2 : e;
	}
	_FORCE_INLINE_ real_t get_longest_axis_size() const { return size[get_longest_axis_index()]; }
	_FORCE_INLINE_ real_t get_shortest_axis_size() const { return size[get_shortest_axis_index()]; }
	AABB expand(const Vector3 &p) const;
	AABB merge(const AABB &a) const;
	_FORCE_INLINE_ AABB grow(real_t g) const { return AABB(position - Vector3(g, g, g), Vector3(size.x + 2.0f * g, size.y + 2.0f * g, size.z + 2.0f * g)); }
	_FORCE_INLINE_ AABB abs() const { return AABB(Vector3(position.x + (size.x < 0 ? size.x : 0), position.y + (size.y < 0 ? size.y : 0), position.z + (size.z < 0 ? size.z : 0)), size.abs()); }
};

// ---------------------------------------------------------------- Transform3D
class PackedVector3Array;
struct [[nodiscard]] Transform3D {
	Basis basis;
	Vector3 origin;
	_FORCE_INLINE_ Transform3D() {}
	_FORCE_INLINE_ Transform3D(const Basis &b, const Vector3 &o = Vector3()) : basis(b), origin(o) {}
	_FORCE_INLINE_ Transform3D(const Vector3 &x, const Vector3 &y, const Vector3 &z, const Vector3 &o) : basis(x, y, z), origin(o) {}
	inline Transform3D(const Variant &v);
	_FORCE_INLINE_ bool operator==(const Transform3D &t) const { return basis == t.basis && origin == t.origin; }
	_FORCE_INLINE_ bool operator!=(const Transform3D &t) const { return !(*this == t); }
	_FORCE_INLINE_ Vector3 xform(const Vector3 &v) const { return Vector3(basis[0].dot(v) + origin.x, basis[1].dot(v) + origin.y, basis[2].dot(v) + origin.z); }
	_FORCE_INLINE_ Vector3 xform_inv(const Vector3 &p) const { return basis.xform_inv(p - origin); }
	AABB xform(const AABB &a) const;
	PackedVector3Array xform(const PackedVector3Array &a) const;
	_FORCE_INLINE_ Transform3D operator*(const Transform3D &t) const { return Transform3D(basis * t.basis, xform(t.origin)); }
	_FORCE_INLINE_ Transform3D &operator*=(const Transform3D &t) { return *this = *this * t; }
	_FORCE_INLINE_ Transform3D inverse() const {
		Basis b = basis.transposed();
		return Transform3D(b, b.xform(-origin));
	}
	_FORCE_INLINE_ Transform3D affine_inverse() const {
		Basis b = basis;
		b.invert();
		return Transform3D(b, b.xform(-origin));
	}
	_FORCE_INLINE_ Transform3D orthonormalized() const { return Transform3D(basis.orthonormalized(), origin); }
	_FORCE_INLINE_ Transform3D scaled(const Vector3 &s) const { return Transform3D(basis.scaled(s), origin * s); }
	_FORCE_INLINE_ Transform3D translated(const Vector3 &v) const { return Transform3D(basis, origin + v); }
	_FORCE_INLINE_ Transform3D translated_local(const Vector3 &v) const { return Transform3D(basis, origin + basis.xform(v)); }
	_FORCE_INLINE_ Transform3D rotated(const Vector3 &eksen, real_t aci) const {
		Basis b(eksen, aci);
		return Transform3D(b * basis, b.xform(origin));
	}
	Transform3D interpolate_with(const Transform3D &t, real_t c) const;
	_FORCE_INLINE_ Transform3D looking_at(const Vector3 &hedef, const Vector3 &yukari = Vector3(0, 1, 0), bool model_onu = false) const { return Transform3D(Basis::looking_at(hedef - origin, yukari, model_onu), origin); }
	_FORCE_INLINE_ bool is_equal_approx(const Transform3D &t) const { return basis.is_equal_approx(t.basis) && origin.is_equal_approx(t.origin); }
	_FORCE_INLINE_ bool is_finite() const { return basis.is_finite() && origin.is_finite(); }
};

static_assert(sizeof(Vector2) == 8 && sizeof(Vector3) == 12 && sizeof(Vector4) == 16 && sizeof(Quaternion) == 16 && sizeof(Color) == 16, "yerleşim");
static_assert(sizeof(Basis) == 36 && sizeof(Transform3D) == 48 && sizeof(AABB) == 24 && sizeof(Plane) == 16 && sizeof(Rect2) == 16, "yerleşim");
} // namespace godot

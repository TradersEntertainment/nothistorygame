// HIZ ince katman: satır içine girmeyen matematik (motorun formülleri, işlem sırası değişmez)
#include "ince_variant.hpp"

namespace godot {

Vector3 Vector3::rotated(const Vector3 &eksen, real_t aci) const { return Basis(eksen, aci).xform(*this); }
Vector3 Vector3::slerp(const Vector3 &v, real_t t) const {
	real_t k0 = length_squared(), k1 = v.length_squared();
	if (unlikely(k0 == 0.0f || k1 == 0.0f)) return lerp(v, t);
	Vector3 eksen = cross(v);
	real_t ek = eksen.length_squared();
	if (unlikely(ek == 0.0f)) return lerp(v, t);
	eksen /= Math::sqrt(ek);
	real_t b0 = Math::sqrt(k0);
	real_t b = Math::lerp(b0, Math::sqrt(k1), t);
	real_t aci = angle_to(v);
	return rotated(eksen, aci * t) * (b / b0);
}

Quaternion::Quaternion(const Vector3 &eksen, real_t aci) {
	real_t d = eksen.length();
	if (d == 0) {
		x = y = z = w = 0;
		return;
	}
	real_t sa = Math::sin(aci * 0.5f), ca = Math::cos(aci * 0.5f);
	real_t s = sa / d;
	x = eksen.x * s;
	y = eksen.y * s;
	z = eksen.z * s;
	w = ca;
}
Quaternion Quaternion::from_euler(const Vector3 &e) {
	real_t a1 = e.y * 0.5f, a2 = e.x * 0.5f, a3 = e.z * 0.5f;
	real_t c1 = Math::cos(a1), s1 = Math::sin(a1), c2 = Math::cos(a2), s2 = Math::sin(a2), c3 = Math::cos(a3), s3 = Math::sin(a3);
	return Quaternion(s1 * c2 * s3 + c1 * s2 * c3, s1 * c2 * c3 - c1 * s2 * s3, -s1 * s2 * c3 + c1 * c2 * s3, s1 * s2 * s3 + c1 * c2 * c3);
}
Vector3 Quaternion::get_euler(int64_t sira) const { return Basis(*this).get_euler(sira); }
Quaternion Quaternion::slerp(const Quaternion &q, real_t t) const {
	real_t c = dot(q), s0, s1;
	Quaternion h = q;
	if (c < 0.0f) {
		c = -c;
		h = -q;
	}
	if ((1.0f - c) > (real_t)CMP_EPSILON) {
		real_t aci = Math::acos(c);
		real_t s = Math::sin(aci);
		s0 = Math::sin((1.0 - t) * aci) / s;
		s1 = Math::sin(t * aci) / s;
	} else {
		s0 = 1.0f - t;
		s1 = t;
	}
	return Quaternion(s0 * x + s1 * h.x, s0 * y + s1 * h.y, s0 * z + s1 * h.z, s0 * w + s1 * h.w);
}
Quaternion Quaternion::slerpni(const Quaternion &q, real_t t) const {
	const Quaternion &f = *this;
	real_t d = f.dot(q);
	if (Math::abs(d) > 0.9999f) return f;
	real_t aci = Math::acos(d), st = 1.0f / Math::sin(aci), y = Math::sin(t * aci) * st, g = Math::sin((1.0f - t) * aci) * st;
	return Quaternion(g * f.x + y * q.x, g * f.y + y * q.y, g * f.z + y * q.z, g * f.w + y * q.w);
}

Basis::Basis(const Vector3 &e, real_t aci) {
	Vector3 k(e.x * e.x, e.y * e.y, e.z * e.z);
	real_t c = Math::cos(aci);
	rows[0][0] = k.x + c * (1.0f - k.x);
	rows[1][1] = k.y + c * (1.0f - k.y);
	rows[2][2] = k.z + c * (1.0f - k.z);
	real_t s = Math::sin(aci), t = 1 - c;
	real_t a = e.x * e.y * t, b = e.z * s;
	rows[0][1] = a - b;
	rows[1][0] = a + b;
	a = e.x * e.z * t;
	b = e.y * s;
	rows[0][2] = a + b;
	rows[2][0] = a - b;
	a = e.y * e.z * t;
	b = e.x * s;
	rows[1][2] = a - b;
	rows[2][1] = a + b;
}
#define KOF(r1, c1, r2, c2) (rows[r1][c1] * rows[r2][c2] - rows[r1][c2] * rows[r2][c1])
void Basis::invert() {
	real_t co[3] = { KOF(1, 1, 2, 2), KOF(1, 2, 2, 0), KOF(1, 0, 2, 1) };
	real_t det = rows[0][0] * co[0] + rows[0][1] * co[1] + rows[0][2] * co[2];
	real_t s = 1.0f / det;
	set(co[0] * s, KOF(0, 2, 2, 1) * s, KOF(0, 1, 1, 2) * s,
			co[1] * s, KOF(0, 0, 2, 2) * s, KOF(0, 2, 1, 0) * s,
			co[2] * s, KOF(0, 1, 2, 0) * s, KOF(0, 0, 1, 1) * s);
}
#undef KOF
Quaternion Basis::get_quaternion() const {
	const Basis &m = *this;
	real_t iz = m.rows[0][0] + m.rows[1][1] + m.rows[2][2];
	real_t u[4];
	if (iz > 0.0f) {
		real_t s = Math::sqrt(iz + 1.0f);
		u[3] = (s * 0.5f);
		s = 0.5f / s;
		u[0] = ((m.rows[2][1] - m.rows[1][2]) * s);
		u[1] = ((m.rows[0][2] - m.rows[2][0]) * s);
		u[2] = ((m.rows[1][0] - m.rows[0][1]) * s);
	} else {
		int i = m.rows[0][0] < m.rows[1][1] ? (m.rows[1][1] < m.rows[2][2] ? 2 : 1) : (m.rows[0][0] < m.rows[2][2] ? 2 : 0);
		int j = (i + 1) % 3, k = (i + 2) % 3;
		real_t s = Math::sqrt(m.rows[i][i] - m.rows[j][j] - m.rows[k][k] + 1.0f);
		u[i] = s * 0.5f;
		s = 0.5f / s;
		u[3] = (m.rows[k][j] - m.rows[j][k]) * s;
		u[j] = (m.rows[j][i] + m.rows[i][j]) * s;
		u[k] = (m.rows[k][i] + m.rows[i][k]) * s;
	}
	return Quaternion(u[0], u[1], u[2], u[3]);
}
Quaternion Basis::get_rotation_quaternion() const {
	Basis m = orthonormalized();
	if (m.determinant() < 0) m.scale(Vector3(-1, -1, -1));
	return m.get_quaternion();
}
Basis Basis::from_euler(const Vector3 &e, int64_t sira) {
	real_t c = Math::cos(e.x), s = Math::sin(e.x);
	Basis x(1, 0, 0, 0, c, -s, 0, s, c);
	c = Math::cos(e.y);
	s = Math::sin(e.y);
	Basis y(c, 0, s, 0, 1, 0, -s, 0, c);
	c = Math::cos(e.z);
	s = Math::sin(e.z);
	Basis z(c, -s, 0, s, c, 0, 0, 0, 1);
	switch (sira) { // EulerOrder: XYZ XZY YXZ YZX ZXY ZYX
		case 0: return x * (y * z);
		case 1: return x * z * y;
		case 3: return y * z * x;
		case 4: return z * x * y;
		case 5: return z * y * x;
		default: return y * x * z;
	}
}
Vector3 Basis::get_euler(int64_t sira) const { // yalnız YXZ (GDScript'in varsayılanı); çevrilen kod başkasını kullanmaz
	(void)sira;
	Vector3 e;
	real_t m12 = rows[1][2];
	if (m12 < (1 - (real_t)CMP_EPSILON)) {
		if (m12 > -(1 - (real_t)CMP_EPSILON)) {
			if (rows[1][0] == 0 && rows[0][1] == 0 && rows[0][2] == 0 && rows[2][0] == 0 && rows[0][0] == 1) {
				e.x = Math::atan2(-m12, rows[1][1]);
				e.y = 0;
				e.z = 0;
			} else {
				e.x = Math::asin(-m12);
				e.y = Math::atan2(rows[0][2], rows[2][2]);
				e.z = Math::atan2(rows[1][0], rows[1][1]);
			}
		} else {
			e.x = Math_PI * 0.5f;
			e.y = Math::atan2(rows[0][1], rows[0][0]);
			e.z = 0;
		}
	} else {
		e.x = -Math_PI * 0.5f;
		e.y = -Math::atan2(rows[0][1], rows[0][0]);
		e.z = 0;
	}
	return e;
}
Basis Basis::slerp(const Basis &h, real_t t) const {
	Quaternion a(*this), b(h);
	Basis r(a.slerp(b, t));
	for (int i = 0; i < 3; i++) r.rows[i] *= Math::lerp(rows[i].length(), h.rows[i].length(), t);
	return r;
}
Basis Basis::looking_at(const Vector3 &hedef, const Vector3 &yukari, bool model_onu) {
	Vector3 z = hedef.normalized();
	if (!model_onu) z = -z;
	Vector3 x = yukari.cross(z);
	if (x.is_zero_approx()) { // Vector3::get_any_perpendicular
		x = yukari.cross((Math::abs(yukari.x) <= Math::abs(yukari.y) && Math::abs(yukari.x) <= Math::abs(yukari.z)) ? Vector3(1, 0, 0) : Vector3(0, 1, 0)).normalized();
	}
	x.normalize();
	Vector3 y = z.cross(x);
	return Basis(x, y, z);
}

Vector3 AABB::get_endpoint(int64_t i) const {
	if (i < 0 || i > 7) return Vector3();
	return Vector3((i & 4) ? position.x + size.x : position.x, (i & 2) ? position.y + size.y : position.y, (i & 1) ? position.z + size.z : position.z);
}
AABB AABB::expand(const Vector3 &p) const {
	Vector3 b = position, s = position + size;
	for (int i = 0; i < 3; i++) {
		if (p[i] < b[i]) b[i] = p[i];
		if (p[i] > s[i]) s[i] = p[i];
	}
	return AABB(b, s - b);
}
AABB AABB::merge(const AABB &a) const {
	Vector3 b1 = position, b2 = a.position, s1 = size + b1, s2 = a.size + b2, b, s;
	for (int i = 0; i < 3; i++) {
		b[i] = (b1[i] < b2[i]) ? b1[i] : b2[i];
		s[i] = (s1[i] > s2[i]) ? s1[i] : s2[i];
	}
	return AABB(b, s - b);
}

AABB Transform3D::xform(const AABB &a) const {
	Vector3 en = a.position, bo = a.position + a.size, b, s;
	for (int i = 0; i < 3; i++) {
		b[i] = s[i] = origin[i];
		for (int j = 0; j < 3; j++) {
			real_t e = basis[i][j] * en[j], f = basis[i][j] * bo[j];
			if (e < f) {
				b[i] += e;
				s[i] += f;
			} else {
				b[i] += f;
				s[i] += e;
			}
		}
	}
	return AABB(b, s - b);
}
PackedVector3Array Transform3D::xform(const PackedVector3Array &a) const {
	PackedVector3Array r;
	int64_t n = a.size();
	r.resize(n);
	const Vector3 *k = a.ptr();
	Vector3 *h = r.ptrw();
	for (int64_t i = 0; i < n; i++) h[i] = xform(k[i]);
	return r;
}
Transform3D Transform3D::interpolate_with(const Transform3D &t, real_t c) const {
	Vector3 o0 = basis.get_scale(), o1 = t.basis.get_scale();
	Quaternion d0 = basis.get_rotation_quaternion(), d1 = t.basis.get_rotation_quaternion();
	Vector3 o = o0.lerp(o1, c);
	// set_quaternion_scale: köşegen ölçek, sonra dönüş soldan
	return Transform3D(Basis(d0.slerp(d1, c).normalized()) * Basis::from_scale(o), origin.lerp(t.origin, c));
}

} // namespace godot

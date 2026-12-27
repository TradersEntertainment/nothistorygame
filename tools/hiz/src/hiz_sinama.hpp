// HIZ 44: C++ matematiğinin motorunkiyle bit bit aynı olduğunun sınaması (HizYerel.sinama)
#pragma once
#include "hiz_yardimci.hpp"
#include <cstdlib>

namespace hiz {
static int kotu_n = 0;
static uint64_t rs_ = 88172645463325252ull;
static inline uint64_t rnd() {
	rs_ ^= rs_ << 13;
	rs_ ^= rs_ >> 7;
	rs_ ^= rs_ << 17;
	return rs_ >> 8;
}
static inline double r_u() { return (double)(rnd() % 1000003) / 1000003.0; }
static inline double r_f() { return (r_u() - 0.5) * 4.0; }
static inline Vector3 r_v3() { return Vector3((real_t)r_f(), (real_t)r_f(), (real_t)r_f()); }
static inline Vector2 r_v2() { return Vector2((real_t)r_f(), (real_t)r_f()); }
static inline Vector4 r_v4() { return Vector4((real_t)r_f(), (real_t)r_f(), (real_t)r_f(), (real_t)r_f()); }
static inline Quaternion r_q() { return Quaternion((real_t)r_f(), (real_t)r_f(), (real_t)r_f(), (real_t)r_f()).normalized(); }
static inline Basis r_b() { return Basis(r_q()); }
static bool ayni(const Variant &a, const Variant &b) {
	if (vt(a) != vt(b)) return false;
	PackedByteArray x = UtilityFunctions::var_to_bytes(a), y = UtilityFunctions::var_to_bytes(b);
	if (vt(a) == Variant::FLOAT) { // NaN ve -0 dışında bit
		double p = Al<double>::al(a), q = Al<double>::al(b);
		return p == q || (p != p && q != q);
	}
	return x == y;
}
static Variant kur(int tur, const Array &a) {
	const Variant *p[4];
	Variant r;
	for (int64_t i = 0; i < dz_n(a); i++) p[i] = &dz_oku(a, i);
	GDExtensionCallError h;
	gdi::gdextension_interface_variant_construct((GDExtensionVariantType)tur, r._native_ptr(), reinterpret_cast<GDExtensionConstVariantPtr *>(p), (int32_t)dz_n(a), &h);
	return r;
}
static void kotu(const char *ad, const Variant &a, const Variant &b) {
	kotu_n++;
	UtilityFunctions::print(String("HIZSINAMA FARK ") + String::utf8(ad), " C++=", UtilityFunctions::var_to_str(a), " motor=", UtilityFunctions::var_to_str(b));
}
} // namespace hiz

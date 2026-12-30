// HIZ 44: çevrilmiş GDScript işlevlerinin çalışma zamanı.
// Anlam GDScript ile aynıdır: float = double, int = int64, vektör bileşenleri float32; Dizi/Sözlük/Packed* başvuruyla paylaşılır.
// Betik üyeleri GDScript örneğinde kalır ve oradan okunup yazılır: örneğin üye dizisine doğrudan erişilir (sanal makinenin
// kendisi gibi). Dizinin yeri başta sonda betiğiyle güvenli okumayla bulunur ve doğrulanır (yerlesim_bul); bulunamazsa
// kütüphane kullanılmaz, oyun GDScript yoluyla çalışır.
#pragma once

#include <gdextension_interface.h>
#include <godot_cpp/godot.hpp>
#include <godot_cpp/variant/builtin_types.hpp>
#include <godot_cpp/variant/variant.hpp>
#include <godot_cpp/variant/variant_internal.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <godot_cpp/templates/hashfuncs.hpp>

#include <cmath>
#include <cstdint>
#include <cstring>
#include <type_traits>
#include <vector>
#ifdef HIZ_OLC
#include <x86intrin.h>
#endif

using namespace godot;
namespace gdi = godot::internal;

namespace hiz {

typedef void *N; // çıplak motor nesnesi (sahipsiz)

// --- Variant'ın iç düzeni (4.4: tür 4 bayt, veri +8). baslat() sınar; tutmazsa kütüphane yüklenmez. ---
_FORCE_INLINE_ int32_t vt(const Variant &v) { return *reinterpret_cast<const int32_t *>(&v); }
_FORCE_INLINE_ void *vd(const Variant &v) { return const_cast<char *>(reinterpret_cast<const char *>(&v)) + 8; }

extern GDExtensionVariantFromTypeConstructorFunc nesneden_variant;
extern bool hata_oldu;
void hata(const char *m);

_FORCE_INLINE_ N ham(const Variant &v) {
	if (vt(v) != Variant::OBJECT) return nullptr;
	GDObjectInstanceID id = *reinterpret_cast<const GDObjectInstanceID *>(vd(v)); // ObjData {id, obj}
	return id ? gdi::gdextension_interface_object_get_instance_from_id(id) : nullptr;
}
_FORCE_INLINE_ Variant nesne_v(N o) {
	Variant v;
	if (o) nesneden_variant(v._native_ptr(), &o);
	return v;
}

// Sayılan nesne (RefCounted): Variant sahipliği tutar
struct RO {
	Variant v;
	N p = nullptr;
	RO() {}
	RO(std::nullptr_t) {}
	explicit RO(N o) : v(nesne_v(o)), p(o) {}
	explicit RO(const Variant &x) : v(x), p(ham(x)) {}
	operator N() const { return p; }
};

// Packed dizi: Variant'ın içindeki paylaşılan dizi (GDScript'teki gibi başvuru)
template <class P>
struct PA {
	typedef std::remove_const_t<std::remove_pointer_t<decltype(((const P *)nullptr)->ptr())>> El;
	Variant v;
	P *p;
	PA() : v(P()) { bag(); }
	PA(const P &x) : v(x) { bag(); }
	explicit PA(const Variant &x) {
		if (vt(x) == (int)gdi::VariantInternalType<P>::type) v = x;
		else v = Variant((P)x);
		bag();
	}
	PA(const PA &o) : v(o.v), p(o.p) {}
	PA &operator=(const PA &o) {
		v = o.v;
		p = o.p;
		return *this;
	}
	void bag() { p = VariantInternal::get_internal_value<P>(&v); }
	_FORCE_INLINE_ const El *d() const { return *reinterpret_cast<El *const *>(reinterpret_cast<const char *>(p) + 8); }
	_FORCE_INLINE_ int64_t n() const {
		const El *x = d();
		return x ? (int64_t) * (reinterpret_cast<const uint64_t *>(x) - hiz_sayac::COW_BOY) : 0;
	}
};

// --- dizi erişimi ---
_FORCE_INLINE_ Variant *dz_veri(const Array &a) { return *reinterpret_cast<Variant **>(*reinterpret_cast<char *const *>(&a) + 16); }
_FORCE_INLINE_ int64_t dz_n(const Array &a) {
	Variant *d = dz_veri(a);
	return d ? (int64_t) * (reinterpret_cast<uint64_t *>(d) - hiz_sayac::COW_BOY) : 0;
}
const Variant &bos();
_FORCE_INLINE_ const Variant &dz_oku(const Array &a, int64_t i) {
	Variant *d = dz_veri(a);
	int64_t n = d ? (int64_t) * (reinterpret_cast<uint64_t *>(d) - hiz_sayac::COW_BOY) : 0;
	if (i < 0) i += n;
	if (unlikely(i < 0 || i >= n)) {
		hata("dizi dizini sınır dışı");
		return bos();
	}
	return d[i];
}
_FORCE_INLINE_ Variant &dz_yaz(const Array &a, int64_t i) {
	char *ap = *reinterpret_cast<char *const *>(&a);
	Variant *d = *reinterpret_cast<Variant **>(ap + 16);
	int64_t n = d ? (int64_t) * (reinterpret_cast<uint64_t *>(d) - hiz_sayac::COW_BOY) : 0;
	if (i < 0) i += n;
	if (unlikely(i < 0 || i >= n)) {
		hata("dizi dizini sınır dışı (yazma)");
		static Variant *cop = new Variant();
		return *cop;
	}
	if (likely(*(reinterpret_cast<uint64_t *>(d) - hiz_sayac::COW_SAYAC) == 1 && *reinterpret_cast<void **>(ap + 24) == nullptr)) return d[i];
	return const_cast<Array &>(a)[i];
}

// --- Variant → tür ---
template <class T>
_FORCE_INLINE_ const T &ic_oku(const T *p) { return *p; }
template <class T>
_FORCE_INLINE_ const T &ic_oku(const T *const *p) { return **p; } // havuzda tutulan büyük türler
template <class T>
struct Al {
	static T al(const Variant &v) {
		if (likely(vt(v) == (int)gdi::VariantInternalType<T>::type)) return *VariantInternal::get_internal_value<T>(&v);
		if (vt(v) == Variant::NIL) hata("boş değer türlü yere");
		return (T)v;
	}
};
template <>
struct Al<Variant> {
	_FORCE_INLINE_ static const Variant &al(const Variant &v) { return v; }
};
template <>
struct Al<bool> {
	_FORCE_INLINE_ static bool al(const Variant &v) {
		if (likely(vt(v) == Variant::BOOL)) return *reinterpret_cast<const bool *>(vd(v));
		return (bool)v;
	}
};
template <>
struct Al<int64_t> {
	_FORCE_INLINE_ static int64_t al(const Variant &v) {
		if (likely(vt(v) == Variant::INT)) return *reinterpret_cast<const int64_t *>(vd(v));
		if (vt(v) == Variant::FLOAT) return (int64_t) * reinterpret_cast<const double *>(vd(v));
		return (int64_t)v;
	}
};
template <>
struct Al<double> {
	_FORCE_INLINE_ static double al(const Variant &v) {
		if (likely(vt(v) == Variant::FLOAT)) return *reinterpret_cast<const double *>(vd(v));
		if (vt(v) == Variant::INT) return (double)*reinterpret_cast<const int64_t *>(vd(v));
		return (double)v;
	}
};
#define HIZ_ICTE(T, TT)                                                                         \
	template <>                                                                                 \
	struct Al<T> {                                                                              \
		_FORCE_INLINE_ static T al(const Variant &v) {                                          \
			if (likely(vt(v) == Variant::TT)) return *reinterpret_cast<const T *>(vd(v));       \
			hata(#T " bekleniyordu");                                                           \
			return (T)v;                                                                        \
		}                                                                                       \
	};
HIZ_ICTE(Vector2, VECTOR2)
HIZ_ICTE(Vector2i, VECTOR2I)
HIZ_ICTE(Vector3, VECTOR3)
HIZ_ICTE(Vector3i, VECTOR3I)
HIZ_ICTE(Vector4, VECTOR4)
HIZ_ICTE(Quaternion, QUATERNION)
HIZ_ICTE(Color, COLOR)
HIZ_ICTE(Plane, PLANE)
#undef HIZ_ICTE
#define HIZ_ICTE(T, TT, ISR)                                                          \
	template <>                                                                       \
	struct Al<T> {                                                                    \
		_FORCE_INLINE_ static T al(const Variant &v) {                                \
			if (likely(vt(v) == Variant::TT)) return ic_oku(reinterpret_cast<const T ISR>(vd(v))); \
			if (vt(v) == Variant::NIL) hata("boş değer türlü yere");                  \
			return (T)v;                                                              \
		}                                                                             \
	};
HIZ_ICTE(String, STRING, *)
HIZ_ICTE(StringName, STRING_NAME, *)
HIZ_ICTE(Array, ARRAY, *)
HIZ_ICTE(Dictionary, DICTIONARY, *)
HIZ_ICTE(Transform3D, TRANSFORM3D, *const *)
HIZ_ICTE(Basis, BASIS, *const *)
#undef HIZ_ICTE
template <>
struct Al<N> {
	_FORCE_INLINE_ static N al(const Variant &v) { return ham(v); }
};
template <>
struct Al<RO> {
	_FORCE_INLINE_ static RO al(const Variant &v) { return RO(v); }
};
template <class P>
struct Al<PA<P>> {
	_FORCE_INLINE_ static PA<P> al(const Variant &v) { return PA<P>(v); }
};

// --- tür → Variant ---
_FORCE_INLINE_ const Variant &V(const Variant &v) { return v; }
#define HIZ_V(T, TT)                              \
	_FORCE_INLINE_ Variant V(T x) {               \
		Variant r;                                \
		*reinterpret_cast<int32_t *>(&r) = Variant::TT; \
		std::memcpy(vd(r), &x, sizeof(x));        \
		return r;                                 \
	}
HIZ_V(bool, BOOL)
HIZ_V(int64_t, INT)
HIZ_V(double, FLOAT)
HIZ_V(const Vector2 &, VECTOR2)
HIZ_V(const Vector3 &, VECTOR3)
HIZ_V(const Quaternion &, QUATERNION)
HIZ_V(const Color &, COLOR)
#undef HIZ_V
#define HIZ_V(T, TT, KIP)                                                                          \
	_FORCE_INLINE_ Variant V(const T &x) {                                                         \
		Variant r;                                                                                 \
		if (unlikely((!hiz_sayac::kopya<KIP, 8>(vd(r), &x)))) return Variant(x);                      \
		*reinterpret_cast<int32_t *>(&r) = Variant::TT;                                            \
		return r;                                                                                  \
	}
HIZ_V(String, STRING, 1)
HIZ_V(StringName, STRING_NAME, 0)
HIZ_V(Array, ARRAY, 0)
HIZ_V(Dictionary, DICTIONARY, 0)
#undef HIZ_V
_FORCE_INLINE_ Variant V(N x) { return nesne_v(x); }
_FORCE_INLINE_ Variant V(const RO &x) { return x.v; }
template <class P>
_FORCE_INLINE_ Variant V(const PA<P> &x) { return x.v; }
template <class T, class = std::enable_if_t<!std::is_arithmetic<T>::value && !std::is_pointer<T>::value>>
_FORCE_INLINE_ Variant V(const T &x) { return Variant(x); }

// Yerinde yazım: hedef Variant kopya/yıkım gerektirmeyen türdeyse doğrudan
_FORCE_INLINE_ bool sade(int32_t t) {
	return t <= Variant::FLOAT || (t >= Variant::VECTOR2 && t <= Variant::VECTOR3I) || t == Variant::VECTOR4 || t == Variant::VECTOR4I ||
			t == Variant::PLANE || t == Variant::QUATERNION || t == Variant::COLOR;
}
_FORCE_INLINE_ void vy(Variant &h, const Variant &x);
#define HIZ_VY(T, TT)                                  \
	_FORCE_INLINE_ void vy(Variant &h, T x) {          \
		if (likely(sade(vt(h)))) {                     \
			*reinterpret_cast<int32_t *>(&h) = Variant::TT; \
			std::memcpy(vd(h), &x, sizeof(T));         \
		} else                                         \
			h = Variant(x);                            \
	}
HIZ_VY(bool, BOOL)
HIZ_VY(int64_t, INT)
HIZ_VY(double, FLOAT)
HIZ_VY(Vector3, VECTOR3)
HIZ_VY(Quaternion, QUATERNION)
#undef HIZ_VY
#define HIZ_VY(T, TT)                                       \
	_FORCE_INLINE_ void vy(Variant &h, const T &x) {        \
		if (likely(vt(h) == Variant::TT))                   \
			**reinterpret_cast<T **>(vd(h)) = x;            \
		else                                                \
			h = Variant(x);                                 \
	}
HIZ_VY(Transform3D, TRANSFORM3D)
HIZ_VY(Basis, BASIS)
#undef HIZ_VY
template <class T, class = std::enable_if_t<!std::is_arithmetic<T>::value>>
_FORCE_INLINE_ void vy(Variant &h, const T &x) { h = V(x); }

_FORCE_INLINE_ void vy_v(Variant &h, const Variant &x) { // h = x; yalın türlerde motora gitmeden
	if (likely(sade(vt(h)) && sade(vt(x))))
		std::memcpy(static_cast<void *>(&h), &x, sizeof(Variant));
	else
		h = x;
}

_FORCE_INLINE_ void vy(Variant &h, const Variant &x) { vy_v(h, x); }

// --- dize eşitliği ---
_FORCE_INLINE_ int64_t str_n(const String &a) { // sonlandırıcı dahil; boşta 0
	const char32_t *p = *reinterpret_cast<char32_t *const *>(&a);
	int64_t n = p ? (int64_t) * (reinterpret_cast<const uint64_t *>(p) - hiz_sayac::COW_BOY) : 0;
	return n > 1 ? n : 0;
}
_FORCE_INLINE_ int64_t str_boy(const String &a) {
	int64_t n = str_n(a);
	return n ? n - 1 : 0;
}
_FORCE_INLINE_ bool str_es(const String &a, const String &b) {
	const void *p = *reinterpret_cast<void *const *>(&a), *q = *reinterpret_cast<void *const *>(&b);
	if (p == q) return true;
	int64_t n = str_n(a);
	return n == str_n(b) && (n == 0 || !std::memcmp(p, q, n * 4));
}
_FORCE_INLINE_ bool sn_es(const StringName &a, const StringName &b) { return *reinterpret_cast<void *const *>(&a) == *reinterpret_cast<void *const *>(&b); }

// --- sözlük: 4.8 DictionaryPrivate + HashMap yerleşimi (duzen_sina doğrular). Karması bilinen anahtarla motora gitmeden bakılır ---
struct SzO {
	SzO *sonraki, *onceki;
	Variant k, v;
};
struct SzP {
	uint32_t say;
	Variant *salt;
	SzO **el;
	uint32_t *hs;
	SzO *bas, *son;
	uint32_t kap, n;
};
#define sz_asal hash_table_size_primes
_FORCE_INLINE_ uint32_t sz_mod(uint32_t n, uint32_t kap) { return fastmod(n, hash_table_size_primes_inv[kap], hash_table_size_primes[kap]); }
bool sz_es_yavas(const Variant &a, const Variant &b);
_FORCE_INLINE_ bool sz_es(const Variant &a, const Variant &b) {
	int32_t t = vt(a);
	if (likely(t == vt(b))) {
		if (t == Variant::STRING) return str_es(*reinterpret_cast<const String *>(vd(a)), *reinterpret_cast<const String *>(vd(b)));
		if (t == Variant::INT || t == Variant::STRING_NAME) return *reinterpret_cast<const int64_t *>(vd(a)) == *reinterpret_cast<const int64_t *>(vd(b));
	}
	return sz_es_yavas(a, b);
}
_FORCE_INLINE_ uint32_t sz_hi(int64_t x) { // hash_one_uint64
	uint64_t v = (uint64_t)x;
	v = (~v) + (v << 18);
	v = v ^ (v >> 31);
	v = v * 21;
	v = v ^ (v >> 11);
	v = v + (v << 6);
	v = v ^ (v >> 22);
	uint32_t h = (uint32_t)v;
	return h ? h : 1;
}
uint32_t sz_h(const Variant &k);
// Üretilen kodun sabit anahtarları: vk değer, vkh karma, vke o metni taşıyan ve sözlükte görülmüş dize (başvurusu bizde:
// işaretçisi tutuyorsa metin karşılaştırılmaz)
extern Variant *vk, *vke;
extern uint32_t *vkh;
extern uint8_t *vkm;
struct Sb {
	int n;
};
_FORCE_INLINE_ bool sz_es(const Variant &a, Sb s) {
	if (likely(vt(a) == Variant::STRING)) {
		const void *p = *reinterpret_cast<void *const *>(vd(a));
		if (likely(p && p == *reinterpret_cast<void *const *>(vd(vke[s.n])))) return true;
		if (vt(vk[s.n]) == Variant::STRING) {
			if (!str_es(*reinterpret_cast<const String *>(vd(a)), *reinterpret_cast<const String *>(vd(vk[s.n])))) return false;
			if (p && (vkm[s.n]++ & 31) == 0) vke[s.n] = a;
			return true;
		}
	}
	return sz_es(a, vk[s.n]);
}
_FORCE_INLINE_ SzP *sz_p(const Dictionary &d) { return *reinterpret_cast<SzP *const *>(&d); }
template <class K>
_FORCE_INLINE_ Variant *sz_bul(const Dictionary &d, const K &k, uint32_t h) {
	const SzP *p = sz_p(d);
	if (p->n == 0) return nullptr;
	uint32_t kap = p->kap, c = sz_asal[kap], y = sz_mod(h, kap), u = 0;
	while (true) {
		uint32_t g = p->hs[y];
		if (g == 0) return nullptr;
		if (g == h && sz_es(p->el[y]->k, k)) return &p->el[y]->v;
		uint32_t a = sz_mod(g, kap);
		if (u > (y >= a ? y - a : y + c - a)) return nullptr;
		if (++y == c) y = 0;
		u++;
	}
}
_FORCE_INLINE_ Variant *sz_bul(const Dictionary &d, int64_t k) { return sz_bul(d, V(k), sz_hi(k)); }
_FORCE_INLINE_ Variant *sz_bul(const Dictionary &d, Sb s) { return sz_bul(d, s, vkh[s.n]); }
_FORCE_INLINE_ Variant *sz_bul(const Dictionary &d, const Variant &k) { return sz_bul(d, k, sz_h(k)); }
template <class T>
_FORCE_INLINE_ void sz_yaz(const Dictionary &d, Variant *p, const Variant &k, const T &v) {
	if (!p)
		const_cast<Dictionary &>(d)[k] = V(v);
	else if constexpr (std::is_same<T, Variant>::value)
		vy_v(*p, v);
	else
		vy(*p, v);
}
template <class T>
_FORCE_INLINE_ void sz_yaz(const Dictionary &d, int64_t k, const T &v) { sz_yaz(d, sz_p(d)->salt ? nullptr : sz_bul(d, k), V(k), v); }
template <class T>
_FORCE_INLINE_ void sz_yaz(const Dictionary &d, Sb k, const T &v) { sz_yaz(d, sz_p(d)->salt ? nullptr : sz_bul(d, k), vk[k.n], v); }
template <class T>
_FORCE_INLINE_ void sz_yaz(const Dictionary &d, const Variant &k, const T &v) { sz_yaz(d, sz_p(d)->salt ? nullptr : sz_bul(d, k), k, v); }
_FORCE_INLINE_ int64_t sz_n(const Dictionary &d) { return sz_p(d)->n; }
_FORCE_INLINE_ void sz_sil(const Dictionary &d) {
	if (sz_p(d)->n != 0 || sz_p(d)->salt) const_cast<Dictionary &>(d).clear();
}
template <class K>
_FORCE_INLINE_ bool sz_at(const Dictionary &d, const K &k, const Variant &v) { // erase: anahtar yoksa motora gidilmez
	if (!sz_p(d)->salt && !sz_bul(d, k)) return false;
	return const_cast<Dictionary &>(d).erase(v);
}
// Array.has (StringLikeVariantComparator)
_FORCE_INLINE_ bool dz_var(const Array &a, const Variant &x) {
	const Variant *d = dz_veri(a);
	for (int64_t i = 0, n = dz_n(a); i < n; i++)
		if (sz_es(d[i], x)) return true;
	return false;
}

// --- motor çağrısı ---
template <class T>
struct Arg {
	const T &v;
	Arg(const T &x) : v(x) {}
	const void *p() const { return &v; }
};
template <>
struct Arg<bool> {
	uint8_t b;
	Arg(bool x) : b(x) {}
	const void *p() const { return &b; }
};
template <>
struct Arg<RO> {
	const RO &v;
	Arg(const RO &x) : v(x) {}
	const void *p() const { return &v.p; }
};
template <class P>
struct Arg<PA<P>> {
	const PA<P> &v;
	Arg(const PA<P> &x) : v(x) {}
	const void *p() const { return v.p; }
};
extern GDExtensionMethodBindPtr mb_unref;
template <class R>
struct Don {
	_FORCE_INLINE_ static R al(GDExtensionMethodBindPtr m, N o, const GDExtensionConstTypePtr *a) {
		R r{};
		gdi::gdextension_interface_object_method_bind_ptrcall(m, o, a, &r);
		return r;
	}
};
template <>
struct Don<void> {
	_FORCE_INLINE_ static void al(GDExtensionMethodBindPtr m, N o, const GDExtensionConstTypePtr *a) {
		gdi::gdextension_interface_object_method_bind_ptrcall(m, o, a, nullptr);
	}
};
template <>
struct Don<bool> {
	_FORCE_INLINE_ static bool al(GDExtensionMethodBindPtr m, N o, const GDExtensionConstTypePtr *a) {
		uint8_t r = 0;
		gdi::gdextension_interface_object_method_bind_ptrcall(m, o, a, &r);
		return r;
	}
};
template <>
struct Don<RO> {
	static RO al(GDExtensionMethodBindPtr m, N o, const GDExtensionConstTypePtr *a) {
		N r = nullptr;
		gdi::gdextension_interface_object_method_bind_ptrcall(m, o, a, &r);
		RO c(r);
		if (r) {
			uint8_t b;
			gdi::gdextension_interface_object_method_bind_ptrcall(mb_unref, r, nullptr, &b);
		}
		return c;
	}
};
template <class P>
struct Don<PA<P>> {
	static PA<P> al(GDExtensionMethodBindPtr m, N o, const GDExtensionConstTypePtr *a) {
		P r;
		gdi::gdextension_interface_object_method_bind_ptrcall(m, o, a, &r);
		return PA<P>(r);
	}
};
#ifdef HIZ_OLC // ölçüm derlemesi: çağrı başına sayı ve süre (HizYerel.olcu)
struct Olc {
	uint64_t n = 0, t = 0;
};
struct OlcS {
	Olc &o;
	uint64_t b;
	OlcS(Olc &x) : o(x), b(__rdtsc()) {}
	~OlcS() {
		o.n++;
		o.t += __rdtsc() - b;
	}
};
Olc &olc_ad(const char *tur, const String &ad);
extern Olc olc_oku, olc_bag;
#define OLC(x) OlcS olc_s_(x)
#else
#define OLC(x)
#endif
struct MB {
#ifdef HIZ_OLC
	Olc olc;
	MB *sonraki;
	static MB *ilk;
#endif
	const char *sinif, *ad;
	int64_t ozet;
	GDExtensionMethodBindPtr p = nullptr;
	MB(const char *s, const char *a, int64_t o) : sinif(s), ad(a), ozet(o) {
#ifdef HIZ_OLC
		sonraki = ilk;
		ilk = this;
#endif
	}
	GDExtensionMethodBindPtr bul();
	_FORCE_INLINE_ GDExtensionMethodBindPtr al() { return likely(p != nullptr) ? p : bul(); }
};
void bos_nesne(const char *ad);
template <class R, class... A>
_FORCE_INLINE_ R cg(MB &m, N o, const A &...a) {
	if (unlikely(!o)) {
		bos_nesne(m.ad);
		return R();
	}
	OLC(m.olc);
	return [&](auto &&...x) -> R {
		const GDExtensionConstTypePtr d[sizeof...(A) + 1] = { x.p()..., nullptr };
		return Don<R>::al(m.al(), o, d);
	}(Arg<A>(a)...);
}
// Node3D.set_position: motor her yazışta bütün alt ağacı "kirli" diye gezer. Bit bit aynı değer yeniden yazılıyorsa çağrılmaz.
// set_rotation'da yapılmaz: dönüş matrisle verilmişse aynı açının yazılması matrisi yeniden kurar (son basamakta fark; denendi)
#ifdef HIZ_OLC
extern Olc olc_ayni;
#endif
_FORCE_INLINE_ void cg_ayar(MB &yaz, MB &oku, N o, const Vector3 &v) {
	if (likely(o)) {
		const Vector3 e = cg<Vector3>(oku, o);
		if (!std::memcmp(&e, &v, sizeof(v))) {
			OLC(olc_ayni);
			return;
		}
	}
	cg<void>(yaz, o, v);
}
template <class R, class... A>
_FORCE_INLINE_ R cgs(MB &m, const A &...a) { // durağan motor işlevi
	return [&](auto &&...x) -> R {
		const GDExtensionConstTypePtr d[sizeof...(A) + 1] = { x.p()..., nullptr };
		return Don<R>::al(m.al(), nullptr, d);
	}(Arg<A>(a)...);
}
struct TK { // tekil (Engine, Time, ...)
	const char *ad;
	N p = nullptr;
	TK(const char *a) : ad(a) {}
	N al();
	operator N() { return likely(p != nullptr) ? p : al(); }
};

// --- betik örnekleri ---
// GDScriptInstance.members ve GDScript.static_variables'ın yeri (motor ikilisine göre başta ölçülür)
extern int64_t yer_ornek, yer_uye, yer_durgan;
extern uint64_t olum; // bağlı bir betik nesnesi her öldüğünde artar (önbellekteki işaretçiler geçersizleşir)
struct Ayna {
	N o = nullptr;
	Variant *u = nullptr; // üyeler
	int bno = 0; // betik no (M_x::ID)
	_FORCE_INLINE_ void tazele() { u = *reinterpret_cast<Variant **>(*reinterpret_cast<char **>((char *)o + yer_ornek) + yer_uye); }
	virtual bool turu(int id) const = 0;
	virtual ~Ayna() {}
};
void uye_oku(N o, const StringName &ad, Variant &c);
void uye_yaz(N o, const StringName &ad, const Variant &v);
Ayna *ayna_bul(N o); // nesnenin betiğine göre; yoksa nullptr
Ayna *ayna_yap(N o, N betik); // üretilmiş kod
bool yerlesim_bul(N betik); // sonda betiği (hiz_sonda.gd)
int uye_sirasi(N betik, const char *ad); // üyenin dizideki yeri; yoksa -1
template <class M>
_FORCE_INLINE_ M *mir(N o) {
	if (!o) return nullptr;
	Ayna *a = ayna_bul(o);
	if (!a || !a->turu(M::ID)) return nullptr;
	a->tazele();
	return static_cast<M *>(a);
}
template <class M>
_FORCE_INLINE_ N no(M *m) { return m ? m->o : nullptr; }

// Betik nesnesi tutan üye: aynı nesneyse bağ yeniden aranmaz
template <class M>
struct Onb {
	uint64_t id = 0, ol = 0;
	M *m = nullptr;
	_FORCE_INLINE_ M *al(const Variant &v) {
		if (vt(v) != Variant::OBJECT) return nullptr;
		uint64_t i = *reinterpret_cast<const uint64_t *>(vd(v));
		if (likely(i == id && ol == olum)) return m;
		return bul(v, i);
	}
	M *bul(const Variant &v, uint64_t i) {
		m = mir<M>(ham(v));
		id = i;
		ol = olum;
		return m;
	}
};
// Üye okuma: büyük/paylaşılan türler yerinden (kopyasız), küçükler değer olarak
void uye_turu_hatasi(const char *ad, const Variant &v);
template <class T>
struct Uy {
	typedef T R;
	_FORCE_INLINE_ static T al(Variant &v) { return Al<T>::al(v); }
};
#define HIZ_YERINDE(T, TT)                                                        \
	template <>                                                                   \
	struct Uy<T> {                                                                \
		typedef T &R;                                                             \
		_FORCE_INLINE_ static T &al(Variant &v) {                                 \
			if (likely(vt(v) == Variant::TT)) return *reinterpret_cast<T *>(vd(v)); \
			return yanlis(v);                                                     \
		}                                                                         \
		static T &yanlis(Variant &v) {                                            \
			uye_turu_hatasi(#T, v);                                               \
			static T *b = new T();                                                \
			*b = T();                                                             \
			return *b;                                                            \
		}                                                                         \
	};
HIZ_YERINDE(Array, ARRAY)
HIZ_YERINDE(Dictionary, DICTIONARY)
HIZ_YERINDE(String, STRING)
HIZ_YERINDE(StringName, STRING_NAME)
#undef HIZ_YERINDE
template <>
struct Uy<Variant> {
	typedef Variant &R;
	_FORCE_INLINE_ static Variant &al(Variant &v) { return v; }
};

bool bol_kapali(const char *ad); // -DHIZ_BOL: HIZ_KAPALI=a.b,c.d listesinde mi ("!" ile başlarsa: listede olmayanlar kapalı)
// --- betiğe geri çağrı ---
Variant cag_v(N o, const StringName &ad, const Variant **a, int n);
template <class... A>
Variant cag(N o, const StringName &ad, const A &...a) {
	const Variant d[sizeof...(A) + 1] = { V(a)..., Variant() };
	const Variant *p[sizeof...(A) + 1];
	for (size_t i = 0; i < sizeof...(A) + 1; i++) p[i] = &d[i];
	return cag_v(o, ad, p, (int)sizeof...(A));
}
Variant dcag_v(const Variant &v, const StringName &ad, const Variant **a, int n); // türü bilinmeyen değerin yöntemi
template <class... A>
Variant dcag(const Variant &v, const StringName &ad, const A &...a) {
	const Variant d[sizeof...(A) + 1] = { V(a)..., Variant() };
	const Variant *p[sizeof...(A) + 1];
	for (size_t i = 0; i < sizeof...(A) + 1; i++) p[i] = &d[i];
	return dcag_v(v, ad, p, (int)sizeof...(A));
}
Variant nesne_uye(N o, const StringName &ad); // o.get("ad")
Variant dal(const Variant &v, const StringName &ad); // v.ad
void dyaz(Variant &v, const StringName &ad, const Variant &d); // v.ad = d
Variant dizin(const Variant &v, const Variant &i); // v[i]
void dizin_yaz(Variant &v, const Variant &i, const Variant &d);
Variant islem(int op, const Variant &a, const Variant &b);
bool dogru(const Variant &v);
_FORCE_INLINE_ bool es_v(const Variant &a, const Variant &b) { // a == b
	int32_t t = vt(a);
	if (likely(t == vt(b))) switch (t) {
			case Variant::NIL: return true;
			case Variant::BOOL: return *reinterpret_cast<const bool *>(vd(a)) == *reinterpret_cast<const bool *>(vd(b));
			case Variant::INT:
			case Variant::STRING_NAME: return *reinterpret_cast<const int64_t *>(vd(a)) == *reinterpret_cast<const int64_t *>(vd(b));
			case Variant::FLOAT: return *reinterpret_cast<const double *>(vd(a)) == *reinterpret_cast<const double *>(vd(b));
			case Variant::STRING: return str_es(*reinterpret_cast<const String *>(vd(a)), *reinterpret_cast<const String *>(vd(b)));
			default: break;
		}
	return dogru(islem(Variant::OP_EQUAL, a, b));
}
bool betikten_mi(N o, N betik);
bool sinif_mi(N o, const char *ad);
N betik_al(const char *yol);
void betikleri_birak(); // kapanışta, bütün betik göstericileri bırakıldıktan sonra
N oto_al(const char *ad);

_FORCE_INLINE_ bool nil(const Variant &v) { return vt(v) == Variant::NIL || (vt(v) == Variant::OBJECT && !ham(v)); }

// --- matematik (motorun VariantUtilityFunctions tanımları) ---
_FORCE_INLINE_ double minf_(double a, double b) { return a < b ? a : b; }
_FORCE_INLINE_ double maxf_(double a, double b) { return a > b ? a : b; }
_FORCE_INLINE_ int64_t mini_(int64_t a, int64_t b) { return a < b ? a : b; }
_FORCE_INLINE_ int64_t maxi_(int64_t a, int64_t b) { return a > b ? a : b; }
_FORCE_INLINE_ double clampf_(double x, double a, double b) { return x < a ? a : (x > b ? b : x); }
_FORCE_INLINE_ int64_t clampi_(int64_t x, int64_t a, int64_t b) { return x < a ? a : (x > b ? b : x); }
_FORCE_INLINE_ double absf_(double x) { return std::fabs(x); }
_FORCE_INLINE_ int64_t absi_(int64_t x) { return x < 0 ? -x : x; }
_FORCE_INLINE_ double signf_(double x) { return x > 0 ? 1.0 : (x < 0 ? -1.0 : 0.0); }
_FORCE_INLINE_ int64_t signi_(int64_t x) { return x > 0 ? 1 : (x < 0 ? -1 : 0); }
_FORCE_INLINE_ double lerpf_(double a, double b, double t) { return a + (b - a) * t; }
double smoothstep_(double a, double b, double s);
_FORCE_INLINE_ double move_toward_(double a, double b, double d) { return std::fabs(b - a) <= d ? b : a + signf_(b - a) * d; }
_FORCE_INLINE_ double acos_(double x) { return x < -1 ? Math_PI : (x > 1 ? 0.0 : std::acos(x)); }
_FORCE_INLINE_ double asin_(double x) { return x < -1 ? (-Math_PI / 2) : (x > 1 ? (Math_PI / 2) : std::asin(x)); }
_FORCE_INLINE_ double deg_to_rad_(double x) { return x * (Math_PI / 180.0); }
_FORCE_INLINE_ double rad_to_deg_(double x) { return x * (180.0 / Math_PI); }
Quaternion q_yay(const Vector3 &a, const Vector3 &b); // Quaternion(Vector3, Vector3): godot-cpp'ninki motorunkinden eski
_FORCE_INLINE_ double fposmod_(double x, double y) {
	double v = std::fmod(x, y);
	if (((v < 0) && (y > 0)) || ((v > 0) && (y < 0))) v += y;
	v += 0.0;
	return v;
}
_FORCE_INLINE_ int64_t posmod_(int64_t x, int64_t y) {
	int64_t v = x % y;
	if (((v < 0) && (y > 0)) || ((v > 0) && (y < 0))) v += y;
	return v;
}
_FORCE_INLINE_ int64_t kalan_(int64_t a, int64_t b) { return b ? a % b : 0; }
_FORCE_INLINE_ int64_t bol_(int64_t a, int64_t b) { return b ? a / b : 0; }

// range() yineleyicisi yardımcıları üretilen kodda açılır
struct Yineleyici { // türü bilinmeyen değer üstünde for
	Variant v, it;
	bool var;
	int64_t di = -1; // dizide sıra (>= 0): her adımda boy yeniden sorulur, motorunki gibi
	Yineleyici(const Variant &x) : v(x) {
		if (likely(vt(v) == Variant::ARRAY)) {
			di = 0;
			var = dz_n(dizi()) > 0;
		} else
			bas();
	}
	_FORCE_INLINE_ const Array &dizi() const { return *reinterpret_cast<const Array *>(vd(v)); }
	_FORCE_INLINE_ Variant al() { return likely(di >= 0) ? dz_oku(dizi(), di) : al_(); }
	_FORCE_INLINE_ void ilerle() {
		if (likely(di >= 0))
			var = ++di < dz_n(dizi());
		else
			ilerle_();
	}

private:
	void bas();
	Variant al_();
	void ilerle_();
};

String bicim(const String &s, const Variant &v); // "..." % v (son sonuçlar önbellekte: her karede aynı anahtarlar kuruluyor)
String str_(const Variant &v); // str(v)
double aci_fark_(double a, double b); // angle_difference
_FORCE_INLINE_ double aci_ara_(double a, double b, double t) { return a + aci_fark_(a, b) * t; } // lerp_angle
// o.get("ad"), adı çeviride belli: betik değişkeniyse örnekten (gy: ad × betik → dizideki yer)
Variant nesne_uye_k(N o, const StringName &ad, const int *y);

} // namespace hiz

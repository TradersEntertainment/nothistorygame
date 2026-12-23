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
		return x ? (int64_t) * (reinterpret_cast<const uint64_t *>(x) - 1) : 0;
	}
};

// --- dizi erişimi ---
_FORCE_INLINE_ Variant *dz_veri(const Array &a) { return *reinterpret_cast<Variant **>(*reinterpret_cast<char *const *>(&a) + 16); }
_FORCE_INLINE_ int64_t dz_n(const Array &a) {
	Variant *d = dz_veri(a);
	return d ? (int64_t) * (reinterpret_cast<uint64_t *>(d) - 1) : 0;
}
const Variant &bos();
_FORCE_INLINE_ const Variant &dz_oku(const Array &a, int64_t i) {
	Variant *d = dz_veri(a);
	int64_t n = d ? (int64_t) * (reinterpret_cast<uint64_t *>(d) - 1) : 0;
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
	int64_t n = d ? (int64_t) * (reinterpret_cast<uint64_t *>(d) - 1) : 0;
	if (i < 0) i += n;
	if (unlikely(i < 0 || i >= n)) {
		hata("dizi dizini sınır dışı (yazma)");
		static Variant *cop = new Variant();
		return *cop;
	}
	if (likely(*(reinterpret_cast<uint32_t *>(d) - 4) == 1 && *reinterpret_cast<void **>(ap + 24) == nullptr)) return d[i];
	return const_cast<Array &>(a)[i];
}

// --- Variant → tür ---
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
_FORCE_INLINE_ Variant V(bool x) { return Variant(x); }
_FORCE_INLINE_ Variant V(int64_t x) { return Variant(x); }
_FORCE_INLINE_ Variant V(double x) { return Variant(x); }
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
_FORCE_INLINE_ void vy(Variant &h, const Variant &x) { h = x; }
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
template <class T, class = std::enable_if_t<!std::is_arithmetic<T>::value>>
_FORCE_INLINE_ void vy(Variant &h, const T &x) { h = V(x); }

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
bool betikten_mi(N o, N betik);
bool sinif_mi(N o, const char *ad);
N betik_al(const char *yol);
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
	Yineleyici(const Variant &x);
	Variant al();
	void ilerle();
};

String bicim(const String &s, const Variant &v); // "..." % v

} // namespace hiz

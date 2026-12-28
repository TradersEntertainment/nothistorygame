// HIZ 44: üretilen kodun kullandığı küçük yardımcılar
#pragma once
#include "hiz_cekirdek.hpp"

namespace hiz {

_FORCE_INLINE_ void dz_koy(Variant *h, const Variant &x) { vy_v(*h, x); }
_FORCE_INLINE_ void dz_koy(Variant *h, Variant &&x) { // yeni dizinin boş gözüne: geçicinin içeriği taşınır
	std::memcpy(static_cast<void *>(h), &x, sizeof(Variant));
	*reinterpret_cast<int32_t *>(&x) = Variant::NIL;
}
template <class... A>
_FORCE_INLINE_ Array dz(A &&...a) {
	Array r;
	if constexpr (sizeof...(A) > 0) {
		r.resize(sizeof...(A));
		Variant *d = dz_veri(r);
		(dz_koy(d++, std::forward<A>(a)), ...);
	}
	return r;
}
template <class K, class D, class... A>
_FORCE_INLINE_ void sz_ek(Dictionary &r, const K &k, const D &d, const A &...a) {
	r[k] = d;
	if constexpr (sizeof...(A) > 0) sz_ek(r, a...);
}
template <class... A>
_FORCE_INLINE_ Dictionary sz(const A &...a) {
	Dictionary r;
	if constexpr (sizeof...(A) > 0) sz_ek(r, a...);
	return r;
}
template <class P>
_FORCE_INLINE_ typename PA<P>::El pa_oku(const PA<P> &a, int64_t i) {
	int64_t n = a.n();
	if (i < 0) i += n;
	if (unlikely(i < 0 || i >= n)) {
		hata("packed dizin sınır dışı");
		return typename PA<P>::El();
	}
	return a.d()[i];
}
template <class P, class T>
_FORCE_INLINE_ void pa_yaz(const PA<P> &a, int64_t i, const T &x) {
	int64_t n = a.n();
	if (i < 0) i += n;
	if (unlikely(i < 0 || i >= n)) {
		hata("packed dizin sınır dışı (yazma)");
		return;
	}
	a.p->ptrw()[i] = (typename PA<P>::El)x;
}
_FORCE_INLINE_ Basis basis_stn(const Vector3 &x, const Vector3 &y, const Vector3 &z) {
	Basis b;
	b.set_column(0, x);
	b.set_column(1, y);
	b.set_column(2, z);
	return b;
}
Array tipli_dizi(int tur, const Array &a);
Array aralik(int64_t a, int64_t b, int64_t adim);

template <class M>
_FORCE_INLINE_ M *nn(M *m) { return likely(m != nullptr) ? m : M::bos(); }

bool sira_kur(N betik, const char *const *ad, int *y); // üyelerin dizideki yerleri
bool sira_kur_st(N betik, const char *const *ad, const int *sira, int *y); // durağanlar: bildirim sırası, değerle doğrulanır
Dictionary sabitler(N betik);
N ust_betik(N betik);
N ic_betik(N dis, const char *ad); // betiğin iç sınıfı (`class Ad:`)
N yeni_nesne(const char *sinif);
Variant sakla(const Variant &v); // giriş bitene dek canlı tut
Callable nesne_islev(N o, const StringName &ad);
// Array.sort_custom(lambda): motorun kendi sıralaması, karşılaştırma C++'ta
void dizi_sirala(const Array &a, bool (*f)(void *, const Variant &, const Variant &), void *v);
template <class F>
void dz_sirala(const Array &a, F f) {
	dizi_sirala(a, [](void *v, const Variant &x, const Variant &y) -> bool { return (*static_cast<F *>(v))(x, y); }, &f);
}
N yukle_kaynak(const String &yol);
_FORCE_INLINE_ bool deger_mi(const Variant &v) { return vt(v) < Variant::OBJECT; }

// GDScript → yerel geçişi
extern int derinlik;
void giris_bas();
void giris_son();
struct Giris {
	Giris() { giris_bas(); }
	~Giris() { giris_son(); }
};
bool duzen_sina(); // Variant/Array/Packed iç düzeni beklendiği gibi mi

} // namespace hiz

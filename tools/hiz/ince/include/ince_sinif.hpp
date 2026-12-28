// HIZ ince katman: motora sınıf kaydı ve giriş noktası (yalnız bu kitaplığın gerektirdiği kadar)
#pragma once
#include "ince_genel.hpp"

#include <new>
#include <vector>

#ifdef _WIN32
#define GDE_EXPORT __declspec(dllexport)
#else
#define GDE_EXPORT __attribute__((visibility("default")))
#endif

namespace godot {

enum ModuleInitializationLevel {
	MODULE_INITIALIZATION_LEVEL_CORE = GDEXTENSION_INITIALIZATION_CORE,
	MODULE_INITIALIZATION_LEVEL_SERVERS = GDEXTENSION_INITIALIZATION_SERVERS,
	MODULE_INITIALIZATION_LEVEL_SCENE = GDEXTENSION_INITIALIZATION_SCENE,
	MODULE_INITIALIZATION_LEVEL_EDITOR = GDEXTENSION_INITIALIZATION_EDITOR
};

class Object {
public:
	GDExtensionObjectPtr _owner = nullptr;
};
class RefCounted : public Object {
public:
	static const char *ince_ad() { return "RefCounted"; }
};

// D_METHOD("ad", "parametre", ...)
struct MethodDefinition {
	const char *ad;
	std::vector<const char *> par;
	template <class... A>
	MethodDefinition(const char *a, const A *...p) : ad(a), par{ p... } {}
};
#define D_METHOD(...) ::godot::MethodDefinition(__VA_ARGS__)

namespace ic {
template <class T>
struct Sade {
	typedef std::remove_cv_t<std::remove_reference_t<T>> t;
};
template <class T>
constexpr int tur_no() {
	typedef typename Sade<T>::t S;
	if constexpr (std::is_same<S, Variant>::value || std::is_void<S>::value)
		return Variant::NIL;
	else if constexpr (std::is_same<S, bool>::value)
		return Variant::BOOL;
	else if constexpr (std::is_integral<S>::value)
		return Variant::INT;
	else if constexpr (std::is_floating_point<S>::value)
		return Variant::FLOAT;
	else
		return internal::VariantInternalType<S>::type;
}
template <class T>
typename Sade<T>::t v_al(const void *v) {
	if constexpr (std::is_same<typename Sade<T>::t, Variant>::value)
		return *static_cast<const Variant *>(v);
	else
		return (typename Sade<T>::t) * static_cast<const Variant *>(v);
}
template <class T>
typename Sade<T>::t p_al(const void *v) { // ptrcall kodlaması: bool 1 bayt, tam sayı int64, kesirli double
	typedef typename Sade<T>::t S;
	if constexpr (std::is_same<S, bool>::value)
		return *static_cast<const uint8_t *>(v) != 0;
	else if constexpr (std::is_integral<S>::value)
		return (S) * static_cast<const int64_t *>(v);
	else if constexpr (std::is_floating_point<S>::value)
		return (S) * static_cast<const double *>(v);
	else
		return *static_cast<const S *>(v);
}
template <class S>
void p_ver(void *r, const S &x) {
	if constexpr (std::is_same<S, bool>::value)
		*static_cast<uint8_t *>(r) = x;
	else if constexpr (std::is_integral<S>::value)
		*static_cast<int64_t *>(r) = x;
	else if constexpr (std::is_floating_point<S>::value)
		*static_cast<double *>(r) = x;
	else
		*static_cast<S *>(r) = x;
}
template <class C, class R, class M, class... A>
struct Bag {
	M m;
	template <size_t... I>
	static void v_kos(M m, C *c, const GDExtensionConstVariantPtr *a, GDExtensionVariantPtr r, std::index_sequence<I...>) {
		if constexpr (std::is_void<R>::value)
			(c->*m)(v_al<A>(a[I])...);
		else
			*static_cast<Variant *>(r) = Variant((c->*m)(v_al<A>(a[I])...));
	}
	template <size_t... I>
	static void p_kos(M m, C *c, const GDExtensionConstTypePtr *a, GDExtensionTypePtr r, std::index_sequence<I...>) {
		if constexpr (std::is_void<R>::value)
			(c->*m)(p_al<A>(a[I])...);
		else
			p_ver<typename Sade<R>::t>(r, (c->*m)(p_al<A>(a[I])...));
	}
	static void cagri(void *u, GDExtensionClassInstancePtr o, const GDExtensionConstVariantPtr *a, GDExtensionInt n, GDExtensionVariantPtr r, GDExtensionCallError *h) {
		if (n != (GDExtensionInt)sizeof...(A)) {
			h->error = n < (GDExtensionInt)sizeof...(A) ? GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS : GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS;
			h->expected = (int32_t)sizeof...(A);
			return;
		}
		h->error = GDEXTENSION_CALL_OK;
		v_kos(static_cast<Bag *>(u)->m, static_cast<C *>(o), a, r, std::index_sequence_for<A...>());
	}
	static void pcagri(void *u, GDExtensionClassInstancePtr o, const GDExtensionConstTypePtr *a, GDExtensionTypePtr r) {
		p_kos(static_cast<Bag *>(u)->m, static_cast<C *>(o), a, r, std::index_sequence_for<A...>());
	}
};
void yontem_kaydet(const char *sinif, const MethodDefinition &d, void *veri, GDExtensionClassMethodCall c, GDExtensionClassMethodPtrCall p, int don, bool donus_var, bool sabit, const int *tur, int n);
void sinif_kaydet(const char *ad, const char *ust, GDExtensionClassCreateInstance2 ac, GDExtensionClassFreeInstance sil);
GDExtensionObjectPtr nesne_ac(const char *ad, const char *ust, void *c, bool bildir);
template <class C, class R, class M, class... A>
void yontem_bagla(const MethodDefinition &d, M m, bool sabit) {
	const int t[sizeof...(A) + 1] = { tur_no<A>()..., 0 };
	yontem_kaydet(C::ince_ad(), d, new Bag<C, R, M, A...>{ m }, &Bag<C, R, M, A...>::cagri, &Bag<C, R, M, A...>::pcagri, tur_no<R>(), !std::is_void<R>::value, sabit, t, (int)sizeof...(A));
}
} // namespace ic

struct ClassDB {
	template <class C, class R, class... A>
	static void bind_method(const MethodDefinition &d, R (C::*m)(A...)) { ic::yontem_bagla<C, R, decltype(m), A...>(d, m, false); }
	template <class C, class R, class... A>
	static void bind_method(const MethodDefinition &d, R (C::*m)(A...) const) { ic::yontem_bagla<C, R, decltype(m), A...>(d, m, true); }
	template <class C>
	static void register_class() {
		ic::sinif_kaydet(C::ince_ad(), C::ince_ust(), &C::ince_ac, &C::ince_sil);
		C::ince_bagla();
	}
};
#define GDREGISTER_CLASS(C) ::godot::ClassDB::register_class<C>()
#define GDCLASS(C, U)                                                                                      \
public:                                                                                                    \
	static const char *ince_ad() { return #C; }                                                            \
	static const char *ince_ust() { return #U; }                                                           \
	static void ince_bagla() { _bind_methods(); }                                                          \
	static GDExtensionObjectPtr ince_ac(void *, GDExtensionBool bildir) {                                  \
		C *c = new C();                                                                                    \
		return c->_owner = ::godot::ic::nesne_ac(#C, #U, c, bildir);                                       \
	}                                                                                                      \
	static void ince_sil(void *, GDExtensionClassInstancePtr c) { delete static_cast<C *>(c); }            \
                                                                                                           \
private:

struct GDExtensionBinding {
	typedef void (*Geri)(ModuleInitializationLevel l);
	class InitObject {
		GDExtensionInterfaceGetProcAddress al;
		GDExtensionClassLibraryPtr lib;
		GDExtensionInitialization *bas;

	public:
		InitObject(GDExtensionInterfaceGetProcAddress p, GDExtensionClassLibraryPtr l, GDExtensionInitialization *i) : al(p), lib(l), bas(i) {}
		void register_initializer(Geri g) const;
		void register_terminator(Geri g) const;
		void set_minimum_library_initialization_level(ModuleInitializationLevel l) const { bas->minimum_initialization_level = (GDExtensionInitializationLevel)l; }
		GDExtensionBool init() const;
	};
};
} // namespace godot

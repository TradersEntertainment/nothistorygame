// HIZ ince katman: motor işlevlerinin alınması, Variant, sınıf kaydı, giriş
#include "ince_sinif.hpp"

namespace godot {
namespace internal {
#define X(ad, Tur) GDExtensionInterface##Tur gdextension_interface_##ad = nullptr;
INCE_ARAYUZ(X)
#undef X
GDExtensionClassLibraryPtr library = nullptr;
} // namespace internal
using namespace internal;

namespace ic {
static GDExtensionVariantFromTypeConstructorFunc tur_v[Variant::VARIANT_MAX];
GDExtensionTypeFromVariantConstructorFunc v_tur[Variant::VARIANT_MAX];
} // namespace ic

// ---------------------------------------------------------------- Variant
void Variant::kopya_(const Variant &x) { gdextension_interface_variant_new_copy(_native_ptr(), x._native_ptr()); }
void Variant::yik_() { gdextension_interface_variant_destroy(_native_ptr()); }
void Variant::turden_(Type t, const void *x) {
	if (t == BOOL) {
		GDExtensionBool b = *static_cast<const bool *>(x);
		ic::tur_v[t](_native_ptr(), &b);
	} else
		ic::tur_v[t](_native_ptr(), const_cast<void *>(x));
}
Variant::Variant(const char *x) : Variant(String(x)) {}
Variant::operator bool() const { return booleanize(); }
Variant::operator int64_t() const {
	int64_t r = 0;
	ic::v_tur[INT](&r, _native_ptr());
	return r;
}
Variant::operator double() const {
	double r = 0;
	ic::v_tur[FLOAT](&r, _native_ptr());
	return r;
}
String Variant::get_type_name(Type t) {
	String s;
	gdextension_interface_variant_get_type_name((GDExtensionVariantType)t, s._native_ptr());
	return s;
}
bool Variant::booleanize() const { return gdextension_interface_variant_booleanize(_native_ptr()); }
bool Variant::operator==(const Variant &x) const {
	if (get_type() != x.get_type()) return false;
	bool ok = false;
	Variant r;
	evaluate(OP_EQUAL, *this, x, r, ok);
	return ok && r.booleanize();
}
void Variant::evaluate(const Operator &op, const Variant &a, const Variant &b, Variant &r, bool &ok) {
	GDExtensionBool g = 0;
	gdextension_interface_variant_evaluate((GDExtensionVariantOperator)op, a._native_ptr(), b._native_ptr(), r._native_ptr(), &g);
	ok = g;
}
void Variant::callp(const StringName &ad, const Variant **a, int n, Variant &r, GDExtensionCallError &h) {
	gdextension_interface_variant_call(_native_ptr(), ad._native_ptr(), reinterpret_cast<const GDExtensionConstVariantPtr *>(a), n, r._native_ptr(), &h);
}
Variant Variant::get_named(const StringName &ad, bool &ok) const {
	Variant r;
	GDExtensionBool g = 0;
	gdextension_interface_variant_get_named(_native_ptr(), ad._native_ptr(), r._native_ptr(), &g);
	ok = g;
	return r;
}
void Variant::set_named(const StringName &ad, const Variant &d, bool &ok) {
	GDExtensionBool g = 0;
	gdextension_interface_variant_set_named(_native_ptr(), ad._native_ptr(), d._native_ptr(), &g);
	ok = g;
}
bool Variant::iter_init(Variant &it, bool &ok) const {
	GDExtensionBool g = 0, v = gdextension_interface_variant_iter_init(_native_ptr(), it._native_ptr(), &g);
	ok = g;
	return v;
}
bool Variant::iter_next(Variant &it, bool &ok) const {
	GDExtensionBool g = 0, v = gdextension_interface_variant_iter_next(_native_ptr(), it._native_ptr(), &g);
	ok = g;
	return v;
}
Variant Variant::iter_get(const Variant &it, bool &ok) const {
	Variant r;
	GDExtensionBool g = 0;
	gdextension_interface_variant_iter_get(_native_ptr(), it._native_ptr(), r._native_ptr(), &g);
	ok = g;
	return r;
}

// ---------------------------------------------------------------- dizeler, Array, Dictionary
String::String(const char *x) { gdextension_interface_string_new_with_latin1_chars(_native_ptr(), x); }
String String::utf8(const char *x, int64_t n) {
	String s;
	gdextension_interface_string_new_with_utf8_chars_and_len(s._native_ptr(), x, n < 0 ? (GDExtensionInt)std::strlen(x) : n);
	return s;
}
StringName::StringName(const char *x) { gdextension_interface_string_name_new_with_latin1_chars(_native_ptr(), x, false); }
NodePath::NodePath(const char *x) : NodePath(String(x)) {}
Variant &Array::operator[](int64_t i) { return *static_cast<Variant *>(gdextension_interface_array_operator_index(_native_ptr(), i)); }
const Variant &Array::operator[](int64_t i) const { return *static_cast<const Variant *>(gdextension_interface_array_operator_index_const(_native_ptr(), i)); }
void Array::set_typed(uint32_t tur, const StringName &sinif, const Variant &betik) { gdextension_interface_array_set_typed(_native_ptr(), (GDExtensionVariantType)tur, sinif._native_ptr(), betik._native_ptr()); }
Variant &Dictionary::operator[](const Variant &i) { return *static_cast<Variant *>(gdextension_interface_dictionary_operator_index(_native_ptr(), i._native_ptr())); }
const Variant &Dictionary::operator[](const Variant &i) const { return *static_cast<const Variant *>(gdextension_interface_dictionary_operator_index_const(_native_ptr(), i._native_ptr())); }

namespace ic {
template <class T>
static bool yer_tut() { // VariantInternal'ın baktığı yer motorun kendi alıcısıyla aynı mı
	const T x{};
	Variant v(x);
	GDExtensionVariantGetInternalPtrFunc g = gdextension_interface_variant_get_ptr_internal_getter((GDExtensionVariantType)internal::VariantInternalType<T>::type);
	return g && v.get_type() == internal::VariantInternalType<T>::type && g(v._native_ptr()) == (void *)VariantInternal::get_internal_value<T>(&v);
}
template <class T>
static bool bos_sifir() { // motorun boş kurucusu bütün baytları sıfır mı bırakıyor (bizimki satır içi sıfır)
	alignas(8) uint8_t b[24];
	std::memset(b, 0xAB, sizeof(b));
	GDExtensionPtrConstructor k = gdextension_interface_variant_get_ptr_constructor((GDExtensionVariantType)internal::VariantInternalType<T>::type, 0);
	if (!k) return false;
	k(b, nullptr);
	const size_t bas = sizeof(T) == 16 && internal::VariantInternalType<T>::type >= Variant::PACKED_BYTE_ARRAY ? 8 : 0; // ilk 8 bayt kullanılmayan vekil
	for (size_t i = bas; i < sizeof(T); i++)
		if (b[i]) return false;
	return true;
}
bool duzen_tut() {
	return yer_tut<Vector2>() && yer_tut<Vector3>() && yer_tut<Vector4>() && yer_tut<Quaternion>() && yer_tut<Color>() && yer_tut<Plane>() && yer_tut<Rect2>() &&
			yer_tut<AABB>() && yer_tut<Basis>() && yer_tut<Transform3D>() && yer_tut<String>() && yer_tut<StringName>() && yer_tut<NodePath>() && yer_tut<Array>() && yer_tut<Dictionary>() && yer_tut<Callable>() &&
			yer_tut<PackedByteArray>() && yer_tut<PackedInt32Array>() && yer_tut<PackedInt64Array>() && yer_tut<PackedFloat32Array>() && yer_tut<PackedFloat64Array>() && yer_tut<PackedStringArray>() &&
			yer_tut<PackedVector2Array>() && yer_tut<PackedVector3Array>() && yer_tut<PackedColorArray>() && yer_tut<PackedVector4Array>() &&
			bos_sifir<String>() && bos_sifir<StringName>() && bos_sifir<NodePath>() && bos_sifir<Callable>() && bos_sifir<PackedByteArray>() && bos_sifir<PackedVector3Array>() && bos_sifir<PackedStringArray>();
}

// ---------------------------------------------------------------- sınıf kaydı
static std::vector<const char *> siniflar;
void sinif_kaydet(const char *ad, const char *ust, GDExtensionClassCreateInstance2 ac, GDExtensionClassFreeInstance sil) {
	StringName a(ad), u(ust);
	GDExtensionClassCreationInfo4 b;
	std::memset(static_cast<void *>(&b), 0, sizeof(b));
	b.is_exposed = true;
	b.create_instance_func = ac;
	b.free_instance_func = sil;
	gdextension_interface_classdb_register_extension_class4(library, a._native_ptr(), u._native_ptr(), &b);
	siniflar.push_back(ad);
}
GDExtensionObjectPtr nesne_ac(const char *ad, const char *ust, void *c, bool bildir) {
	StringName a(ad), u(ust);
	GDExtensionObjectPtr o = gdextension_interface_classdb_construct_object2(u._native_ptr());
	gdextension_interface_object_set_instance(o, a._native_ptr(), c);
	if (bildir) { // NOTIFICATION_POSTINITIALIZE (0)
		StringName s("Object"), n("notification");
		GDExtensionMethodBindPtr m = gdextension_interface_classdb_get_method_bind(s._native_ptr(), n._native_ptr(), notification_ozeti);
		int64_t ne = 0;
		GDExtensionBool ters = false;
		const GDExtensionConstTypePtr p[2] = { &ne, &ters };
		if (m) gdextension_interface_object_method_bind_ptrcall(m, o, p, nullptr);
	}
	return o;
}
static void ozellik(GDExtensionPropertyInfo &p, int tur, StringName *ad, StringName *sinif, String *ipucu) {
	p.type = (GDExtensionVariantType)tur;
	p.name = ad->_native_ptr();
	p.class_name = sinif->_native_ptr();
	p.hint = 0;
	p.hint_string = ipucu->_native_ptr();
	p.usage = 6 | (tur == Variant::NIL ? 131072 : 0); // PROPERTY_USAGE_DEFAULT; türsüzse NIL_IS_VARIANT
}
void yontem_kaydet(const char *sinif, const MethodDefinition &d, void *veri, GDExtensionClassMethodCall c, GDExtensionClassMethodPtrCall p, int don, bool donus_var, bool sabit, const int *tur, int n) {
	StringName s(sinif), ad(d.ad), bos;
	String ip;
	std::vector<StringName> adlar;
	for (int i = 0; i < n; i++) adlar.push_back(StringName(i < (int)d.par.size() ? d.par[i] : "a"));
	std::vector<GDExtensionPropertyInfo> pi(n + 1);
	std::vector<GDExtensionClassMethodArgumentMetadata> ust(n + 1, GDEXTENSION_METHOD_ARGUMENT_METADATA_NONE);
	for (int i = 0; i < n; i++) ozellik(pi[i], tur[i], &adlar[i], &bos, &ip);
	GDExtensionPropertyInfo r;
	ozellik(r, don, &bos, &bos, &ip);
	GDExtensionClassMethodInfo b;
	std::memset(static_cast<void *>(&b), 0, sizeof(b));
	b.name = ad._native_ptr();
	b.method_userdata = veri;
	b.call_func = c;
	b.ptrcall_func = p;
	b.method_flags = GDEXTENSION_METHOD_FLAG_NORMAL | (sabit ? GDEXTENSION_METHOD_FLAG_CONST : 0);
	b.has_return_value = donus_var;
	b.return_value_info = &r;
	b.return_value_metadata = GDEXTENSION_METHOD_ARGUMENT_METADATA_NONE;
	b.argument_count = (uint32_t)n;
	b.arguments_info = pi.data();
	b.arguments_metadata = ust.data();
	gdextension_interface_classdb_register_extension_class_method(library, s._native_ptr(), &b);
}

// Yerleşik yöntem / kurucu / işleç / genel işlev arama (ince_yerlesik.cpp)
GDExtensionPtrBuiltInMethod yontem(int t, const char *ad, int64_t oz) {
	StringName s(ad);
	return gdextension_interface_variant_get_ptr_builtin_method((GDExtensionVariantType)t, s._native_ptr(), oz);
}
GDExtensionPtrConstructor kurucu(int t, int n) { return gdextension_interface_variant_get_ptr_constructor((GDExtensionVariantType)t, n); }
GDExtensionPtrDestructor yikici(int t) { return gdextension_interface_variant_get_ptr_destructor((GDExtensionVariantType)t); }
GDExtensionPtrOperatorEvaluator islec(int op, int a, int b) { return gdextension_interface_variant_get_ptr_operator_evaluator((GDExtensionVariantOperator)op, (GDExtensionVariantType)a, (GDExtensionVariantType)b); }
GDExtensionPtrUtilityFunction genel(const char *ad, int64_t oz) {
	StringName s(ad);
	return gdextension_interface_variant_get_ptr_utility_function(s._native_ptr(), oz);
}
} // namespace ic
// Color'ın üs alan ve yazıya çeviren yöntemleri motorun kendi işlevinden (kendi C kitaplığının powf'u son bitte ayrışabilir)
#define RENK(R, ad, oz, CAG)                                                             \
	static const GDExtensionPtrBuiltInMethod f = ic::yontem(Variant::COLOR, #ad, oz); \
	R r;                                                                                  \
	CAG;                                                                                  \
	return r;
Color Color::srgb_to_linear() const { RENK(Color, srgb_to_linear, 3334027602, f(const_cast<Color *>(this), nullptr, &r, 0)) }
Color Color::linear_to_srgb() const { RENK(Color, linear_to_srgb, 3334027602, f(const_cast<Color *>(this), nullptr, &r, 0)) }
String Color::to_html(bool alfa) const {
	GDExtensionBool b = alfa;
	const GDExtensionConstTypePtr a[1] = { &b };
	RENK(String, to_html, 3429816538, f(const_cast<Color *>(this), a, r._native_ptr(), 1))
}
#undef RENK

// ---------------------------------------------------------------- giriş
static GDExtensionBinding::Geri geri_ac = nullptr, geri_kapat = nullptr;
static void seviye_ac(void *, GDExtensionInitializationLevel l) {
	if (geri_ac) geri_ac((ModuleInitializationLevel)l);
}
static void seviye_kapat(void *, GDExtensionInitializationLevel l) {
	if (geri_kapat) geri_kapat((ModuleInitializationLevel)l);
	if (l != GDEXTENSION_INITIALIZATION_SCENE) return;
	for (const char *ad : ic::siniflar) {
		StringName a(ad);
		gdextension_interface_classdb_unregister_extension_class(library, a._native_ptr());
	}
	ic::siniflar.clear();
}
void GDExtensionBinding::InitObject::register_initializer(Geri g) const { geri_ac = g; }
void GDExtensionBinding::InitObject::register_terminator(Geri g) const { geri_kapat = g; }
#if defined(INCE_IZ) && defined(_WIN32)
} // namespace godot
#include <windows.h>
#include <cstdio>
namespace godot {
// -DINCE_IZ -g ile: kitaplık içinde çökerse modüldeki yerler basılır (addr2line -Cfe hiz.dll YER)
static LONG CALLBACK cokme(EXCEPTION_POINTERS *e) {
	if (e->ExceptionRecord->ExceptionCode != EXCEPTION_ACCESS_VIOLATION) return EXCEPTION_CONTINUE_SEARCH;
	HMODULE m = nullptr;
	GetModuleHandleExA(6, (LPCSTR)&cokme, &m);
	const uintptr_t b = (uintptr_t)m, son = b + ((IMAGE_NT_HEADERS *)(b + ((IMAGE_DOS_HEADER *)b)->e_lfanew))->OptionalHeader.SizeOfImage;
	HMODULE r = nullptr;
	char ad[MAX_PATH] = "";
	GetModuleHandleExA(6, (LPCSTR)e->ContextRecord->Rip, &r);
	GetModuleFileNameA(r, ad, MAX_PATH);
	const char *kisa = std::strrchr(ad, '\\');
	std::fprintf(stderr, "INCE_IZ %s+%llx erisim=%llx", r ? (kisa ? kisa + 1 : ad) : "?", (unsigned long long)(e->ContextRecord->Rip - (uintptr_t)r), (unsigned long long)e->ExceptionRecord->ExceptionInformation[1]);
	std::fprintf(stderr, " iplik=%lu", GetCurrentThreadId());
	const uintptr_t *y = (const uintptr_t *)e->ContextRecord->Rsp, *ys = (const uintptr_t *)((NT_TIB *)NtCurrentTeb())->StackBase;
	for (int n = 0; y < ys && n < 40; y++) {
		if (*y > b && *y < son) std::fprintf(stderr, " %llx", (unsigned long long)(*y - b)), n++;
#ifdef INCE_IZ_HEP // başka modüllerin adresleri de
		else if (*y > 0x10000 && GetModuleHandleExA(6, (LPCSTR)*y, &r) && r) {
			GetModuleFileNameA(r, ad, MAX_PATH);
			kisa = std::strrchr(ad, '\\');
			std::fprintf(stderr, " %.8s+%llx", kisa ? kisa + 1 : ad, (unsigned long long)(*y - (uintptr_t)r)), n++;
		}
#endif
	}
	std::fprintf(stderr, "\n");
	std::fflush(stderr);
	return EXCEPTION_CONTINUE_SEARCH;
}
#endif
GDExtensionBool GDExtensionBinding::InitObject::init() const {
#if defined(INCE_IZ) && defined(_WIN32)
	HMODULE tut; // kitaplık boşaltılsa da yakalayıcı yerinde kalsın
	GetModuleHandleExA(5, (LPCSTR)&cokme, &tut);
	AddVectoredExceptionHandler(1, cokme);
#endif
#if defined(INCE_IZ) && defined(_WIN32)
	std::fprintf(stderr, "INCE_IZ açılış iplik=%lu\n", GetCurrentThreadId());
#endif
	library = lib;
	GDExtensionInterfacePrintError yaz = (GDExtensionInterfacePrintError)al("print_error");
#define X(ad, Tur)                                                                                        \
	if (!(gdextension_interface_##ad = (GDExtensionInterface##Tur)al(#ad))) {                             \
		if (yaz) yaz("HIZ ince katman: motor işlevi yok: " #ad, __func__, "ince.cpp", __LINE__, false); \
		return false;                                                                                     \
	}
	INCE_ARAYUZ(X)
#undef X
	GDExtensionGodotVersion v;
	gdextension_interface_get_godot_version(&v);
	for (int t = 1; t < Variant::VARIANT_MAX; t++) {
		ic::tur_v[t] = gdextension_interface_get_variant_from_type_constructor((GDExtensionVariantType)t);
		ic::v_tur[t] = gdextension_interface_get_variant_to_type_constructor((GDExtensionVariantType)t);
	}
	// Bellek düzenleri 4.4'e göredir: başka sürümde ya da düzen tutmazsa kitaplık açılmaz, oyun GDScript yoluyla çalışır
	const char *neden = v.major != ic::api_surum[0] || v.minor != ic::api_surum[1] ? "motor sürümü başka" : nullptr;
	if (!neden && !ic::yerlesik_bagla()) neden = "yerleşik işlevlerden biri yok";
	if (!neden && !ic::duzen_tut()) neden = "Variant'ın iç düzeni beklenen değil";
	if (neden) {
		yaz("HIZ ince katman açılmadı", neden, "ince.cpp", __LINE__, false);
		return false;
	}
	bas->initialize = seviye_ac;
	bas->deinitialize = seviye_kapat;
	return true;
}
} // namespace godot

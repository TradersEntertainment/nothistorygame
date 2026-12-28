// HIZ ince katman: Variant ve yerleşik sınıflar. Motorla yalnız gdextension_interface.h üstünden konuşur.
// Kopya / yıkım / küçük türler satır içinde yapılır; bunun için gereken bellek düzeni başta sınanır (hiz_sayac::acik): sınanana
// dek ve düzen tutmazsa her iş motorun kendi işlevine gider.
#pragma once
#include "ince_mat.hpp"

#include <gdextension_interface.h>
#include "hiz_sayac.hpp"

#include <cstddef>

namespace godot {

// --- motorun işlevleri (giriş noktasında doldurulur) ---
#define INCE_ARAYUZ(X)                                                         \
	X(mem_alloc, MemAlloc)                                                     \
	X(mem_free, MemFree)                                                       \
	X(print_error, PrintError)                                                 \
	X(get_godot_version, GetGodotVersion)                                      \
	X(variant_new_copy, VariantNewCopy)                                        \
	X(variant_destroy, VariantDestroy)                                         \
	X(variant_call, VariantCall)                                               \
	X(variant_evaluate, VariantEvaluate)                                       \
	X(variant_get, VariantGet)                                                 \
	X(variant_set, VariantSet)                                                 \
	X(variant_get_named, VariantGetNamed)                                      \
	X(variant_set_named, VariantSetNamed)                                      \
	X(variant_iter_init, VariantIterInit)                                      \
	X(variant_iter_next, VariantIterNext)                                      \
	X(variant_iter_get, VariantIterGet)                                        \
	X(variant_hash, VariantHash)                                               \
	X(variant_hash_compare, VariantHashCompare)                                \
	X(variant_booleanize, VariantBooleanize)                                   \
	X(variant_get_type_name, VariantGetTypeName)                               \
	X(variant_construct, VariantConstruct)                                     \
	X(get_variant_from_type_constructor, GetVariantFromTypeConstructor)        \
	X(get_variant_to_type_constructor, GetVariantToTypeConstructor)            \
	X(variant_get_ptr_internal_getter, GetVariantGetInternalPtrFunc)           \
	X(variant_get_ptr_operator_evaluator, VariantGetPtrOperatorEvaluator)      \
	X(variant_get_ptr_builtin_method, VariantGetPtrBuiltinMethod)              \
	X(variant_get_ptr_constructor, VariantGetPtrConstructor)                   \
	X(variant_get_ptr_destructor, VariantGetPtrDestructor)                     \
	X(variant_get_ptr_utility_function, VariantGetPtrUtilityFunction)          \
	X(string_new_with_latin1_chars, StringNewWithLatin1Chars)                  \
	X(string_new_with_utf8_chars_and_len, StringNewWithUtf8CharsAndLen)        \
	X(string_name_new_with_latin1_chars, StringNameNewWithLatin1Chars)         \
	X(array_operator_index, ArrayOperatorIndex)                                \
	X(array_operator_index_const, ArrayOperatorIndexConst)                     \
	X(array_set_typed, ArraySetTyped)                                          \
	X(dictionary_operator_index, DictionaryOperatorIndex)                      \
	X(dictionary_operator_index_const, DictionaryOperatorIndexConst)           \
	X(packed_byte_array_operator_index, PackedByteArrayOperatorIndex)          \
	X(packed_int32_array_operator_index, PackedInt32ArrayOperatorIndex)        \
	X(packed_int64_array_operator_index, PackedInt64ArrayOperatorIndex)        \
	X(packed_float32_array_operator_index, PackedFloat32ArrayOperatorIndex)    \
	X(packed_float64_array_operator_index, PackedFloat64ArrayOperatorIndex)    \
	X(packed_string_array_operator_index, PackedStringArrayOperatorIndex)      \
	X(packed_vector2_array_operator_index, PackedVector2ArrayOperatorIndex)    \
	X(packed_vector3_array_operator_index, PackedVector3ArrayOperatorIndex)    \
	X(packed_vector4_array_operator_index, PackedVector4ArrayOperatorIndex)    \
	X(packed_color_array_operator_index, PackedColorArrayOperatorIndex)        \
	X(object_method_bind_call, ObjectMethodBindCall)                           \
	X(object_method_bind_ptrcall, ObjectMethodBindPtrcall)                     \
	X(object_get_instance_binding, ObjectGetInstanceBinding)                   \
	X(object_set_instance, ObjectSetInstance)                                  \
	X(object_get_instance_id, ObjectGetInstanceId)                             \
	X(object_get_instance_from_id, ObjectGetInstanceFromId)                    \
	X(callable_custom_create2, CallableCustomCreate2)                          \
	X(global_get_singleton, GlobalGetSingleton)                                \
	X(classdb_construct_object2, ClassdbConstructObject2)                      \
	X(classdb_get_method_bind, ClassdbGetMethodBind)                           \
	X(classdb_register_extension_class4, ClassdbRegisterExtensionClass4)       \
	X(classdb_register_extension_class_method, ClassdbRegisterExtensionClassMethod) \
	X(classdb_unregister_extension_class, ClassdbUnregisterExtensionClass)
namespace internal {
#define X(ad, Tur) extern GDExtensionInterface##Tur gdextension_interface_##ad;
INCE_ARAYUZ(X)
#undef X
extern GDExtensionClassLibraryPtr library;
} // namespace internal

class String;
class StringName;
class Array;
class Dictionary;
class Object;

class Variant {
	alignas(8) uint8_t opaque[24]{};

public:
#include "ince_tur.hpp"

private:
	void kopya_(const Variant &x);
	void yik_();
	template <class T>
	_FORCE_INLINE_ void kur_(int32_t t, const T &x) { // içi Variant'ın kendinde duran türler
		if (likely(hiz_sayac::acik)) {
			*reinterpret_cast<int32_t *>(&opaque[0]) = t;
			std::memcpy(&opaque[8], &x, sizeof(T));
		} else
			turden_((Type)t, &x);
	}
	void turden_(Type t, const void *x);
	template <int KIP, class T>
	_FORCE_INLINE_ void paylas_(int32_t t, const T &x) {
		if (likely((hiz_sayac::kopya<KIP, 8>(&opaque[8], &x))))
			*reinterpret_cast<int32_t *>(&opaque[0]) = t;
		else
			turden_((Type)t, &x);
	}
	template <class T>
	T sayi_(Type t) const;

public:
	_FORCE_INLINE_ void *_native_ptr() const { return const_cast<uint8_t(*)[24]>(&opaque); }
	_FORCE_INLINE_ Variant() {}
	_FORCE_INLINE_ Variant(const Variant &x) {
		if (unlikely(!hiz_sayac::v_kopya(&opaque, &x.opaque))) kopya_(x);
	}
	_FORCE_INLINE_ Variant(Variant &&x) { std::swap(opaque, x.opaque); }
	_FORCE_INLINE_ ~Variant() {
		if (unlikely(!hiz_sayac::v_yik(&opaque))) yik_();
	}
	_FORCE_INLINE_ Variant &operator=(const Variant &x) {
		Variant y(x);
		std::swap(opaque, y.opaque);
		return *this;
	}
	_FORCE_INLINE_ Variant &operator=(Variant &&x) {
		std::swap(opaque, x.opaque);
		return *this;
	}
	_FORCE_INLINE_ Variant(bool x) { kur_(BOOL, x); }
	template <class T, std::enable_if_t<(std::is_integral<T>::value && !std::is_same<T, bool>::value) || std::is_enum<T>::value, int> = 0>
	_FORCE_INLINE_ Variant(T x) { kur_(INT, (int64_t)x); }
	template <class T, std::enable_if_t<std::is_floating_point<T>::value, int> = 0>
	_FORCE_INLINE_ Variant(T x) { kur_(FLOAT, (double)x); }
	template <class T>
	Variant(T *) = delete; // çıplak işaretçi bool'a dönüşmesin: nesne için hiz::nesne_v
	Variant(const char *x);
	_FORCE_INLINE_ Variant(const Vector2 &x) { kur_(VECTOR2, x); }
	_FORCE_INLINE_ Variant(const Vector2i &x) { kur_(VECTOR2I, x); }
	_FORCE_INLINE_ Variant(const Rect2 &x) { kur_(RECT2, x); }
	_FORCE_INLINE_ Variant(const Rect2i &x) { kur_(RECT2I, x); }
	_FORCE_INLINE_ Variant(const Vector3 &x) { kur_(VECTOR3, x); }
	_FORCE_INLINE_ Variant(const Vector3i &x) { kur_(VECTOR3I, x); }
	_FORCE_INLINE_ Variant(const Vector4 &x) { kur_(VECTOR4, x); }
	_FORCE_INLINE_ Variant(const Vector4i &x) { kur_(VECTOR4I, x); }
	_FORCE_INLINE_ Variant(const Plane &x) { kur_(PLANE, x); }
	_FORCE_INLINE_ Variant(const Quaternion &x) { kur_(QUATERNION, x); }
	_FORCE_INLINE_ Variant(const Color &x) { kur_(COLOR, x); }
	Variant(const AABB &x) { turden_(AABB_NO, &x); }
	Variant(const Basis &x) { turden_(BASIS, &x); }
	Variant(const Transform3D &x) { turden_(TRANSFORM3D, &x); }
	_FORCE_INLINE_ Variant(const String &x) { paylas_<1>(STRING, x); }
	_FORCE_INLINE_ Variant(const StringName &x) { paylas_<0>(STRING_NAME, x); }
	_FORCE_INLINE_ Variant(const Array &x) { paylas_<0>(ARRAY, x); }
	_FORCE_INLINE_ Variant(const Dictionary &x) { paylas_<0>(DICTIONARY, x); }
#define INCE_V(T, TT) \
	Variant(const class T &x) { turden_(TT, &x); }
	INCE_V(NodePath, NODE_PATH)
	INCE_V(RID, RID_NO)
	INCE_V(Callable, CALLABLE)
	INCE_V(Signal, SIGNAL)
	INCE_V(PackedByteArray, PACKED_BYTE_ARRAY)
	INCE_V(PackedInt32Array, PACKED_INT32_ARRAY)
	INCE_V(PackedInt64Array, PACKED_INT64_ARRAY)
	INCE_V(PackedFloat32Array, PACKED_FLOAT32_ARRAY)
	INCE_V(PackedFloat64Array, PACKED_FLOAT64_ARRAY)
	INCE_V(PackedStringArray, PACKED_STRING_ARRAY)
	INCE_V(PackedVector2Array, PACKED_VECTOR2_ARRAY)
	INCE_V(PackedVector3Array, PACKED_VECTOR3_ARRAY)
	INCE_V(PackedColorArray, PACKED_COLOR_ARRAY)
	INCE_V(PackedVector4Array, PACKED_VECTOR4_ARRAY)
#undef INCE_V

	operator bool() const;
	operator int64_t() const;
	operator double() const;
	operator int32_t() const { return (int32_t)operator int64_t(); }
	operator uint32_t() const { return (uint32_t)operator int64_t(); }
	operator uint64_t() const { return (uint64_t)operator int64_t(); }
	operator float() const { return (float)operator double(); }

	_FORCE_INLINE_ Type get_type() const { return (Type)*reinterpret_cast<const int32_t *>(&opaque[0]); }
	static String get_type_name(Type t);
	bool booleanize() const;
	bool operator==(const Variant &x) const;
	bool operator!=(const Variant &x) const { return !(*this == x); }
	static void evaluate(const Operator &op, const Variant &a, const Variant &b, Variant &r, bool &ok);
	void callp(const StringName &ad, const Variant **a, int n, Variant &r, GDExtensionCallError &h);
	template <class... A>
	Variant call(const StringName &ad, const A &...a);
	Variant get_named(const StringName &ad, bool &ok) const;
	void set_named(const StringName &ad, const Variant &d, bool &ok);
	bool iter_init(Variant &it, bool &ok) const;
	bool iter_next(Variant &it, bool &ok) const;
	Variant iter_get(const Variant &it, bool &ok) const;
};
static_assert(sizeof(Variant) == 24, "yerleşim");

namespace ic {
// tür -> Variant ve geri (motorun kurucuları)
extern GDExtensionTypeFromVariantConstructorFunc v_tur[];
_FORCE_INLINE_ GDExtensionTypeFromVariantConstructorFunc v_ture(int t) { return v_tur[t]; }
extern const uint32_t api_surum[2]; // API dökümünün alındığı motor (ince_yerlesik.cpp)
extern const int64_t notification_ozeti;
bool yerlesik_bagla();
GDExtensionPtrBuiltInMethod yontem(int t, const char *ad, int64_t oz);
GDExtensionPtrConstructor kurucu(int t, int n);
GDExtensionPtrDestructor yikici(int t);
GDExtensionPtrOperatorEvaluator islec(int op, int a, int b);
GDExtensionPtrUtilityFunction genel(const char *ad, int64_t oz);
bool duzen_tut();
} // namespace ic

#include "ince_yerlesik.hpp"
inline String operator+(const char *a, const String &b) { return String(a) + b; }

namespace internal {
template <class T>
struct VariantInternalType {};
#define X(T, TT)                                             \
	template <>                                              \
	struct VariantInternalType<T> {                          \
		static constexpr Variant::Type type = Variant::TT;   \
	};
X(bool, BOOL)
X(int64_t, INT)
X(double, FLOAT)
X(String, STRING)
X(Vector2, VECTOR2)
X(Vector2i, VECTOR2I)
X(Rect2, RECT2)
X(Rect2i, RECT2I)
X(Vector3, VECTOR3)
X(Vector3i, VECTOR3I)
X(Vector4, VECTOR4)
X(Vector4i, VECTOR4I)
X(Plane, PLANE)
X(Quaternion, QUATERNION)
X(AABB, AABB_NO)
X(Basis, BASIS)
X(Transform3D, TRANSFORM3D)
X(Color, COLOR)
X(StringName, STRING_NAME)
X(NodePath, NODE_PATH)
X(RID, RID_NO)
X(Callable, CALLABLE)
X(Signal, SIGNAL)
X(Dictionary, DICTIONARY)
X(Array, ARRAY)
X(PackedByteArray, PACKED_BYTE_ARRAY)
X(PackedInt32Array, PACKED_INT32_ARRAY)
X(PackedInt64Array, PACKED_INT64_ARRAY)
X(PackedFloat32Array, PACKED_FLOAT32_ARRAY)
X(PackedFloat64Array, PACKED_FLOAT64_ARRAY)
X(PackedStringArray, PACKED_STRING_ARRAY)
X(PackedVector2Array, PACKED_VECTOR2_ARRAY)
X(PackedVector3Array, PACKED_VECTOR3_ARRAY)
X(PackedColorArray, PACKED_COLOR_ARRAY)
X(PackedVector4Array, PACKED_VECTOR4_ARRAY)
#undef X
} // namespace internal

// Variant'ın içindeki değerin yeri. Büyük türler ayrı yerde (işaretçi), Packed*Array çok biçimli başvuru nesnesinin 16. baytında
// (4.4); üçü de açılışta motorun kendi alıcısıyla karşılaştırılır (ic::duzen_tut)
struct VariantInternal {
	template <class T>
	_FORCE_INLINE_ static T *get_internal_value(Variant *v) { return const_cast<T *>(get_internal_value<T>((const Variant *)v)); }
	template <class T>
	_FORCE_INLINE_ static const T *get_internal_value(const Variant *v) {
		constexpr int t = internal::VariantInternalType<T>::type;
		const char *p = reinterpret_cast<const char *>(v) + 8;
		if (t >= Variant::PACKED_BYTE_ARRAY) return reinterpret_cast<const T *>(*reinterpret_cast<const char *const *>(p) + 16);
		if (t == Variant::AABB_NO || t == Variant::BASIS || t == Variant::TRANSFORM3D) return *reinterpret_cast<const T *const *>(p);
		return reinterpret_cast<const T *>(p);
	}
};

#define X(T, TT) \
	inline T::T(const Variant &v) { ic::v_ture(Variant::TT)(this, v._native_ptr()); }
X(Vector2, VECTOR2)
X(Vector2i, VECTOR2I)
X(Rect2, RECT2)
X(Rect2i, RECT2I)
X(Vector3, VECTOR3)
X(Vector3i, VECTOR3I)
X(Vector4, VECTOR4)
X(Vector4i, VECTOR4I)
X(Plane, PLANE)
X(Quaternion, QUATERNION)
X(AABB, AABB_NO)
X(Basis, BASIS)
X(Transform3D, TRANSFORM3D)
X(Color, COLOR)
X(RID, RID_NO)
#undef X

template <class... A>
Variant Variant::call(const StringName &ad, const A &...a) {
	const Variant d[sizeof...(A) + 1] = { Variant(a)..., Variant() };
	const Variant *p[sizeof...(A) + 1];
	for (size_t i = 0; i < sizeof...(A) + 1; i++) p[i] = &d[i];
	Variant r;
	GDExtensionCallError h;
	callp(ad, p, (int)sizeof...(A), r, h);
	return r;
}

} // namespace godot

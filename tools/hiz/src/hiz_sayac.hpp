// HIZ 44: motorun değer türlerinin kopyası ve yıkımı satır içinde (başvuru sayacı). derle.py bunu godot-cpp'nin yamalı
// başlıklarına ekler. `acik` yalnız duzen_sina() yerleşimi doğrulayınca true olur; o ana dek (ve sayaç 1'e inince) motor çağrılır.
#pragma once
#include <cstdint>
#include <cstring>
namespace hiz_sayac {
// Godot 4.8 CowData: veriden once [sayac][kapasite][boy][bosluk], her biri 8 bayt (4.4: [sayac][boy]). Birim: uint64
constexpr int COW_BOY = 2, COW_SAYAC = 4;
extern bool acik;
template <class T>
inline __attribute__((always_inline)) bool art(T *s) {
	T c = __atomic_load_n(s, __ATOMIC_RELAXED);
	while (c)
		if (__builtin_expect(__atomic_compare_exchange_n(s, &c, c + 1, true, __ATOMIC_ACQ_REL, __ATOMIC_RELAXED), 1)) return true;
	return false;
}
// Son başvuru değilse eksiltir. Sonuncuysa dokunmaz (false): yıkımı motor yapar
template <class T>
inline __attribute__((always_inline)) bool az(T *s) {
	T c = __atomic_load_n(s, __ATOMIC_RELAXED);
	while (c > 1)
		if (__builtin_expect(__atomic_compare_exchange_n(s, &c, c - 1, true, __ATOMIC_ACQ_REL, __ATOMIC_RELAXED), 1)) return true;
	return false;
}
// KIP 0: sayaç nesnenin başında (Array, Dictionary, StringName; uint32) · 1: CowData (String; veri işaretçisi, sayaç 16 bayt
// önünde, uint64) · 2: Vector (Packed*Array; CowData işaretçisi 8. baytta)
template <int KIP>
inline __attribute__((always_inline)) char *isr(const void *o) {
	return *reinterpret_cast<char *const *>(static_cast<const char *>(o) + (KIP == 2 ? 8 : 0));
}
template <int KIP, int BOY>
inline __attribute__((always_inline)) bool kopya(void *h, const void *k) { // h boş kabul edilir
	if (__builtin_expect(!acik, 0)) return false;
	char *p = isr<KIP>(k);
	if (!p) {
		if (KIP == 0) return false;
	} else if (!(KIP == 0 ? art(reinterpret_cast<uint32_t *>(p)) : art(reinterpret_cast<uint64_t *>(p - 8 * COW_SAYAC))))
		return false;
	if (KIP == 2) std::memset(h, 0, 8); // yazma vekili
	std::memcpy(static_cast<char *>(h) + (KIP == 2 ? 8 : 0), &p, 8);
	return true;
}
template <int KIP>
inline __attribute__((always_inline)) bool yik(void *o) {
	char *p = isr<KIP>(o);
	if (!p) return true;
	return acik && (KIP == 0 ? az(reinterpret_cast<uint32_t *>(p)) : az(reinterpret_cast<uint64_t *>(p - 8 * COW_SAYAC)));
}
// Variant: tür numaralarının bit kümeleri (4.4)
constexpr uint64_t bit(int a) { return 1ull << a; }
constexpr uint64_t YALIN = bit(0) | bit(1) | bit(2) | bit(3) | bit(5) | bit(6) | bit(7) | bit(8) | bit(9) | bit(10) | bit(12) | bit(13) | bit(14) | bit(15) | bit(20) | bit(23);
constexpr uint64_t BASTA = bit(21) | bit(22) | bit(27) | bit(28); // StringName, NodePath, Dictionary, Array
constexpr uint64_t PAKET = 0x3FFull << 29; // Packed*Array: çok biçimli başvuru nesnesi, sayaç 8. baytta
inline __attribute__((always_inline)) bool v_kopya(void *h, const void *k) {
	if (__builtin_expect(!acik, 0)) return false;
	uint64_t b = 1ull << *static_cast<const int32_t *>(k);
	if (!(b & YALIN)) {
		char *p = *reinterpret_cast<char *const *>(static_cast<const char *>(k) + 8);
		if (!p) return false;
		if (b & BASTA) {
			if (!art(reinterpret_cast<uint32_t *>(p))) return false;
		} else if (b & bit(4)) {
			if (!art(reinterpret_cast<uint64_t *>(p - 8 * COW_SAYAC))) return false;
		} else if (b & PAKET) {
			if (!art(reinterpret_cast<uint32_t *>(p + 8))) return false;
		} else
			return false;
	}
	std::memcpy(h, k, 24);
	return true;
}
inline __attribute__((always_inline)) bool v_yik(void *o) {
	uint64_t b = 1ull << *static_cast<const int32_t *>(o);
	if (b & YALIN) return true;
	if (__builtin_expect(!acik, 0)) return false;
	char *p = *reinterpret_cast<char *const *>(static_cast<const char *>(o) + 8);
	if (!p) return false;
	if (b & BASTA) return az(reinterpret_cast<uint32_t *>(p));
	if (b & bit(4)) return az(reinterpret_cast<uint64_t *>(p - 8 * COW_SAYAC));
	if (b & PAKET) return az(reinterpret_cast<uint32_t *>(p + 8));
	return false;
}
} // namespace hiz_sayac

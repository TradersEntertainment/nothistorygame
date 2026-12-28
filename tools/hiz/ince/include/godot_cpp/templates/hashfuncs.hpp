// HIZ ince katman: motorun HashMap'inin boy çizelgesi (sozluk_sina motorla karşılaştırır)
#pragma once
#include "ince_mat.hpp"
namespace godot {
constexpr uint32_t HASH_TABLE_SIZE_MAX = 29;
constexpr uint32_t hash_table_size_primes[HASH_TABLE_SIZE_MAX] = { 5, 13, 23, 47, 97, 193, 389, 769, 1543, 3079, 6151, 12289, 24593, 49157, 98317, 196613, 393241,
	786433, 1572869, 3145739, 6291469, 12582917, 25165843, 50331653, 100663319, 201326611, 402653189, 805306457, 1610612741 };
struct TersBoy {
	uint64_t d[HASH_TABLE_SIZE_MAX];
	constexpr TersBoy() : d() {
		for (uint32_t i = 0; i < HASH_TABLE_SIZE_MAX; i++) d[i] = UINT64_C(0xFFFFFFFFFFFFFFFF) / hash_table_size_primes[i] + 1;
	}
	constexpr uint64_t operator[](uint32_t i) const { return d[i]; }
};
constexpr TersBoy hash_table_size_primes_inv;
_FORCE_INLINE_ uint32_t fastmod(uint32_t n, uint64_t c, uint32_t d) { // n % d (Lemire)
	return (uint32_t)(((unsigned __int128)(c * n) * d) >> 64);
}
} // namespace godot

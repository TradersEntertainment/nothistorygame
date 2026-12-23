// HIZ 44: GDScript'in gördüğü tek sınıf. Üretilen giriş işlevleri uretilen_giris.* içindedir.
#pragma once
#include "uretilen.hpp"

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>

namespace hiz {
bool uretilen_kur();
void uretilen_sil();
int sinama();
extern const char *const ozet[][2];

#ifdef HIZ_OLC
void olc_yazdir(bool sifirla);
#endif
class HizYerel : public RefCounted {
	GDCLASS(HizYerel, RefCounted)
	static void _bind_methods();
	static void uretilen_bagla();

public:
	bool baslat(); // iç düzeni sınar, betikleri ve sabitleri bağlar; false: kullanma
	Dictionary ozetler() const; // {betik yolu: kaynağın md5'i}
	int64_t sinama_kos() { return baslat() ? sinama() : -1; } // farklı çıkan işlem sayısı
#ifdef HIZ_OLC
	void olcu(bool sifirla) { olc_yazdir(sifirla); }
#endif
	bool hata_var() const { return hata_oldu; }
#include "uretilen_giris.hpp"
};
} // namespace hiz

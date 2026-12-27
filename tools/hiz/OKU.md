# Yerel (C++) yol: GDScript'ten C++'a çevirici

Kaynak GDScript kalır; `liste.txt`'teki sıcak işlevlerin C++'ı yayında üretilir (üretilen C++ depoya girmez).

1. Sabitler: `godot --headless --path . --script res://tools/hiz/sabit_dok.gd -- cikti=sabit.json $(git ls-files 'scripts/*.gd' | sed 's#^#res://#')`
2. Çeviri: `python3 tools/hiz/cevir.py --api <godot-cpp 4.4.1>/gdextension/extension_api.json --sabit sabit.json --cikti URET --ayrinti`
3. Derleme: `tools/hiz/src/*.cpp` + `URET/*.cpp`, `-std=c++17 -O2 -ffp-contract=off -fno-math-errno -fno-strict-aliasing` (hızlı matematik YOK), godot-cpp ile bağlanır.
4. Deneme: `GDERI_HIZ_KIT=/yol/libhiz.so` ile oyun; `GDERI_HIZ0=1` eski yol.

Ek derlemeler: `-DHIZ_OLC` (motor çağrısı başına süre + `HIZ_ORNEK` örnekleme profili), `-DHIZ_BOL` (`HIZ_KAPALI=g_deri._isle,...`
işlevleri GDScript'te koşar; `bol.py` ayrışan işlevi ikili arar).

Kurallar:
- Çevrilen betiklerden biri değişirse kitaplık bayattır (md5), oyun GDScript yoluna düşer: 1-3 yeniden koşulur.
- Çevrilemeyen işlev hata değildir (çıktıda sebebiyle listelenir), GDScript'te çağrılır.
- İç sınıf (`class Ad:`) `res://a.gd|Ad` diye yazılır; betiği dış betiğin sabitlerinden alınır. Listede olmayan işlevleri GDScript'te çağrılır.
- `set`'li üye GDScript'teki gibi: `get` yoksa düz okunur, yazınca set işlevi koşar (`Object::set`); `get` varsa okuyuş da devingendir.
- Çok satırlı lambda yalnız yerelde durup `ad.call(...)` ile çağrılıyorsa çevrilir (yakaladığı yerel sonradan değişiyorsa çevrilmez).
- Durağan değişken bir kez okunup saklanır; `scripts`, `tests` ya da `tools`'ta yazılanı her seferinde okunur. Bu yüzden çeviri koşarken `tests/*.gd` de yerinde olmalı.
- Betik üyelerine örneğin üye dizisinden erişilir; dizinin yeri başta `scripts/npc/hiz_sonda.gd` ile bulunup doğrulanır.
- Kapı: `tests/_hiz44/hiz.tscn ... mod=dok` ile iki yolun dökümü + `tests/_hiz44/kiyas.py`; matematik: `tests/_hiz44/sinama.gd`.

# Yerel (C++) yol: GDScript'ten C++'a çevirici

Kaynak GDScript kalır; `liste.txt`'teki sıcak işlevlerin C++'ı yayında üretilir (üretilen C++ depoya girmez).

1. Sabitler: `godot --headless --path . --script res://tools/hiz/sabit_dok.gd -- cikti=sabit.json $(git ls-files 'scripts/*.gd' | sed 's#^#res://#')`
2. Çeviri: `python3 tools/hiz/cevir.py --api <godot 4.8 --dump-extension-api>/gdextension/extension_api.json --sabit sabit.json --cikti URET --ayrinti`
3. Derleme: `tools/hiz/src/*.cpp` + `URET/*.cpp`, `-std=c++17 -O2 -ffp-contract=off -fno-math-errno -fno-strict-aliasing` (hızlı matematik YOK). `derle.py --godotcpp DİZİN` godot-cpp ile,
   `derle.py --ince --api extension_api.json --arayuz DİZİN` kendi ince katmanımızla bağlar (indirme gerekmez, aşağıda).
4. Deneme: `GDERI_HIZ_KIT=/yol/libhiz.so` ile oyun; `GDERI_HIZ0=1` eski yol.

Ek derlemeler: `-DHIZ_OLC` (motor çağrısı başına süre + `HIZ_ORNEK` örnekleme profili), `-DHIZ_BOL` (`HIZ_KAPALI=g_deri._isle,...`
işlevleri GDScript'te koşar; `bol.py` ayrışan işlevi ikili arar), `--ek="-g1 -DINCE_IZ"` (Windows, ince katman: kitaplık içinde
çökerse yerleri basar, `addr2line -Cfie hiz.dll YER` ile okunur).

İnce katman (`ince/`): godot-cpp'nin yerine geçen kendi C++ katmanımız; aynı başlık adları ve `godot::` adları, yalnız kullanılan yüzey.
Gereken iki dosyayı motor yazar: `godot --headless --dump-extension-api` ve `godot --headless --dump-gdextension-interface`.
- `ince_mat.*`: değer türleri. Formüller motorun işlem sırasıyla yazılıdır, sonuç bit bit aynı olmalı: bir satırı değiştiren `sinama.gd`'yi koşar.
  Çeviri yeni bir matematik yöntemi kullanırsa derleme "has no member" der: buraya eklenir (`uretilen_sinama.cpp` onu kendiliğinden sınar).
- `uret.py`: String, Array, Dictionary, Packed*Array yöntemlerini ve genel işlevleri API dökümünden çıkarır (kaynaklarda adı geçenleri). Elle ek gerekmez.
- `ince_variant.hpp`, `ince.cpp`: Variant, sınıf kaydı, giriş. Bellek düzeni açılışta motorun kendi alıcılarıyla karşılaştırılır; tutmazsa ya da
  motor sürümü API dökümününki değilse kitaplık açılmaz, oyun GDScript yoluyla çalışır.

Kurallar:
- Çevrilen betiklerden biri değişirse kitaplık bayattır (md5), oyun GDScript yoluna düşer: 1-3 yeniden koşulur.
- Çevrilemeyen işlev hata değildir (çıktıda sebebiyle listelenir), GDScript'te çağrılır.
- İç sınıf (`class Ad:`) `res://a.gd|Ad` diye yazılır; betiği dış betiğin sabitlerinden alınır. Listede olmayan işlevleri GDScript'te çağrılır.
- `set`'li üye GDScript'teki gibi: `get` yoksa düz okunur, yazınca set işlevi koşar (`Object::set`); `get` varsa okuyuş da devingendir.
- Çok satırlı lambda yalnız yerelde durup `ad.call(...)` ile çağrılıyorsa çevrilir (yakaladığı yerel sonradan değişiyorsa çevrilmez).
- Durağan değişken bir kez okunup saklanır; `scripts`, `tests` ya da `tools`'ta yazılanı her seferinde okunur. Bu yüzden çeviri koşarken `tests/*.gd` de yerinde olmalı.
- Betik üyelerine örneğin üye dizisinden erişilir; dizinin yeri başta `scripts/npc/hiz_sonda.gd` ile bulunup doğrulanır.
- Kapı: `tests/_hiz44/hiz.tscn ... mod=dok` ile iki yolun dökümü + `tests/_hiz44/kiyas.py`; matematik: `tests/_hiz44/sinama.gd`.
- Yeni bir betiği yerele geçirmek: işlevleri `liste.txt`'e, giriş işlevi `giris betik._process` satırıyla; betikte `var _yerel: Object = preload("res://scripts/npc/hiz.gd").al()`
  ve işlevin başında `if _yerel != null: _yerel.call(&"betik__process", self, delta); return`. Kanca yoksa çeviri hiç çağrılmaz. Kancanın üstünde kalan satırları GDScript koşar, C++ gövdesine girmez. Türü belli olmayan yerele `ipucu betik.işlev:değişken betik`.
- Savaş, oyuncu ve ışık betiklerinin kancaları kaynakta yok: `kanca.py AĞAÇ` koyar (`--dene` yalnız bakar), o ağacın çevirisi `liste_kancali.txt` ile yapılır (liste.txt'in yerine konur).
- `sort_custom(func…)` motorun kendi sıralamasıyla koşar (karşılaştırma C++'ta), eşit öğelerin sırası da aynı kalır.
- Bölüm kapısı: `tests/_hiz44/bolum.tscn` gerçek bölümü açar, seçilen betiklerin bütün üye değişkenlerini her karede özetler. Üç koşu (GDScript, GDScript, yerel; üçü de AYNI
  önbellekten; ısınma koşusu da tam uzunlukta olmalı, yoksa kalabalığın pişirdiği kişiler ortak rastgele diziyi her koşuda başka karede kaydırır) + `bolum_kiyas.py`: iki GDScript koşusunun aynı olduğu her değişken yerelde de bit bit aynı olmalı. Işık ve temas gölgesi tek başına: `hiz.tscn … isik=1`.
  Oyun kendi iki koşusunda aynı kalmıyor (gerçek saat, ses, ortak rastgele dizi); kıyas `belirlenimci.py` uygulanmış bir kopyada yapılır, kitaplık da o kopyadan üretilir.
  26 ve 30o'da 600 kare üç koşuda bit bit aynı (kişi sırası kapalı: `KISI_SIRA0=1`).
- İki koşu kıyaslanırken `user://gderi_ag` aynı durumda olmalı (ikisi de boş ya da ikisi de aynı dolu kopya).

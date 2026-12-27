# HIZ 44 durum: DURDU (23 Aralık 19:40 UTC, `DUR.md`). `DEVAM.md` görününce sürer; önce dalı çek

## Nerede kaldık
Karakter kodunun 353/355 sıcak işlevi, GDScript kaynağından üretilen C++ ile çalışıyor (`tools/hiz/`). Kitaplık yoksa ya da tutmuyorsa eski
yol aynen çalışır. Son kod kaydı `deae15691`; Windows kitaplığı ondan üretildi (`win/`).

| hedef | durum |
|---|---|
| yakın kişi ≤ 1/4 | `g_deri` aktarımı 0,21-0,26 kat (0,14-0,21 ms/kişi), kişinin bütün süresi 0,26-0,30 kat. `5f63230e6` ile, paylaşımlı Linux'ta. **Son kaydın süresi ve gerçek Windows ölçülmedi** |
| uzak / ekran dışı ≤ 1/20 | **tutmadı**, dalda değil: ekran dışı 1/12-1/15 (`097a3a8b2` hâli; düzeltilmiş hâli ölçülmedi). Yarım (`yarim/uzak_kisi/`) |
| en kötü kare ≤ 2× ortanca | **tutmadı** (`takilma.md`); kurulumu bölme işi yarım (`yarim/kurulum_butcesi/`) |
| görüntü aynı | tuttu: 158 model × bütün hareketler bit aynı, Windows 1100/1100 bit aynı, resim 33/33 kare 0 fark |
| 26 ve 13:city betik ≤ 5 ms (paketli) | **ölçülmedi** |
| sınama listesi, yerel ve kitaplıksız | bir önceki kayıtta (`5f63230e6`) ikisi de 10/10. **Son ağaçta tamamlanmadı:** yerel yolda 43o ve 13:city PASS, 26 ile klip_dongu DUR yüzünden yarıda kesildi, kalan altısı ve kitaplıksız liste hiç koşmadı |

**Alınabilirlik: iki kaydın da bir kapısı eksik.** `5f63230e6`: sınama listesi iki yolda 10/10, ama bit aynılık yalnız konuşma koşusunda (125 kare)
bakıldı. `deae15691`: eşdeğerlik kapısının tamamı geçti, sınama listesi yarım. Aralarında yalnız C++/araç değişikliği ve `birlesik44`'ün 6 satırı var.
Alınacak kayıt `deae15691`; önce aşağıdaki 1. adımın listesi bitmeli, o zaman `ALINABİLİR deae15691` yazılacak.

## Sıradaki üç adım
1. **Son ağacı doğrula, sonra ölç.** Araçlar: `araclar/OKU.md` (betiklerin başındaki `S=` yolunu değiştir).
   ```
   python3 tools/hiz/cevir.py --api $CPP/gdextension/extension_api.json --sabit sabit.json --cikti uretim --ayrinti
   python3 tools/hiz/derle.py --platform linux   --godotcpp $CPP --uretim uretim --cikti kit.so
   python3 tools/hiz/derle.py --platform windows --godotcpp $CPP --uretim uretim --cikti kit.dll
   GDERI_HIZ_KIT=kit.so J=2 araclar/liste.sh yerel .      # sonra GDERI_HIZ_KIT'siz bir kez daha
   KIT=kit.so araclar/oran.sh "yuru konus dur" 16 200      # yük 2'nin altındayken
   ```
   (`sabit.json`: `araclar/sabit.sh`. Hepsini tek seferde yapan `tools/hiz/yayin.sh ./godot` yazıldı ama **uçtan uca hiç koşulmadı**.)
2. **`wip/birlesik44`'ü al** (son alınan `db56218cd`; sonrasında `g_deri.gd` ve `g_deri_kumas.gd` değişti) → yeniden çevir, derle,
   `kapi158.sh` ile 158 model kapısı, `win/` altındaki DLL'i yenile. Betik değişince eski DLL "bayat" yazar ve GDScript yoluna düşer.
3. **`GOZ_HIZ_4.md` sırası:** `HIZ_IS_LISTESI.md` A1-A12, sonra çeviriciyi Person dışına genişlet, sonra iş parçacıkları. Hiçbirine başlanmadı.
   Öncesinde `yarim/` altındaki iki iş (aşağıda).

## Yarım işler (etkin değil; yama dosyası olarak duruyor)
**`yarim/kurulum_butcesi/`** (5 yama, taban `5f63230e6`; bugünkü ağaca `git am` ile temiz uygulanıyor). Ordugâh, mahalle dokusu ve yakın halk
kurulumu karelere bölünüyor. **Birleştirmeye hazır değil.**
- 23 (kare 9-480/560, yük 5-10, sayılar gürültülü; koşu boyları farklı): >150 ms kare 19 ve 16 → 2, en kötü kare 336 ve 273 → 178 ms
- **Ama başlık kartı kalktıktan sonra kötüleşiyor:** >50 ms kare 11 ve 24 → 45, en kötüsü 73 ve 114 → 157 ms. Kurulum 177 → 339 kareye uzuyor
- 31o (birer koşu, eskinin yükü bilinmiyor; son yamadan önceki kod): >150 ms kare 22 → 6. Kalanlar: 392 `Unclip.mesh_floor_y` ilk dizinleme ~380 ms,
  332 22 kişilik `GDeri._kur` ~800 ms, 27 `_doku_al` 216 ms
- Sınanan: PARSECHECK, `ordu_esit` (326 öğe), `doku_esit` (128 hücre) aynı. **Koşulmayan:** son kodla bütün bölümler, karma kıyası, 26, avlu duvarı
  ve yakın halk eşdeğerliği, aynı kodla iki koşunun aynılığı
- Sıradaki: bölüm testleri → karma kıyası → 23'ü yük 2'nin altında üçer kez (`arac/oyn.sh`, `arac/say.py 193 560 …`). Kart sonrası yine kötüyse
  `ordugah_yonetici.gd` `ORTULU_US` payı büyüsün

**`yarim/uzak_kisi/`** (3 yama, taban `941a3d990`; bugünkü ağaçta `g_deri.gd` **çakışıyor**: `git checkout 941a3d990 && git am …`, sonra birleştir).
Ekran dışındaki kişi seyrek işlenir, `GDERI_UZAK0=1` eski yol. **Birleştirmeye hazır değil.**
- **AÇIK KUSUR:** kamera kesmesinden 4 kare sonra yürüyen kişi tek karede 429 mm atlıyor (eskide 29 mm), ekranda görünür. Nedeni bilinmiyor; ilk iş bu
- Ekrana giriş karesinde poz eskisinden yürüyende ortalama 320, en çok 681 mm ayrı (pikseli hesaplanmadı)
- 26'daki "el eşyadan ayrılıyor": bir neden izle kanıtlandı (kalkan kaldırılışı ekran dışında hep baştan başlıyordu), ikincisi çıkarım. Eski yol da
  1 ve 2 satır veriyor. **Düzeltilmiş kodla 26 hiç koşulmadı**
- Ekranda görünen uzak kişi artık yalnız ≤ 6 pikselde seyrek (60 m ve ötesi 2488/2488 örnek bit aynı); 60 m'deki 197 → 90 µs kazancı büyük olasılıkla
  gitti, yeniden ölçülmedi. "Evreyi eskiyle aynı tut" denemesi tutmadı (`arac/ayni_evre_denemesi.diff.txt`)
- Koşulmayan: PARSECHECK, el_esya, klip_dongu, ayak_kayma, bütün bölümler, karma kıyası, süre
- Sıradaki: `arac/dok.sh t_yuru_e GDERI_UZAK0=1 sen=yuru n=8 kare=700 kam=tur`, aynısı `A=1` ile, `arac/surek.py` ile kıyas; sonra 26 iki koşu

## Bilinen kusurlar ve tuzaklar
- Kitaplıklı ve kitaplıksız oyun farklı rasgele evreden başlar (nesne kimliği). Kıyasta iki yola da `GDERI_HIZ_KIT` ver, eskisine ek `GDERI_HIZ0=1`.
- Windows ile Linux birbirine bit aynı değil (87 mm'ye kadar); yerel kod yokken de böyle. Neden aranmadı.
- `user://gderi_ag` önbelleği `g_deri.gd`'nin md5'ine bağlı: soğuk koşuyu soğukla, ısınmışı ısınmışla kıyasla.
- `941a3d990`'ın hız kazancı gösterilemedi (gürültü içinde); sonucu bit aynı.
- Paketleme: B seçildi, `release.yml`'e dokunulmadı (`YAYIN_ONERISI.md`). Defender, gerçek Windows, macOS denenmedi.
- **İçe aktarma izlenen dosyayı eziyor.** Taze klonda testler `--import` olmadan koşmuyor; kural listesi (`ajan_kurallari.md`) onu yasaklıyor, ben iki
  ağaçta koştum. Yan etkisi: `kol_tolga_kaftan_…_doku.jpg` depodaki 533 KB'lık hâlinden GLB'nin içindeki 2,3 MB'lık hâline dönüyor (geri
  alındı, gönderilmedi) ve ~1700 izlenmeyen dosya (94 MB) çıkıyor. `git add -A` kullanma, yalnız kendi dosyalarını ekle.
- Kör puan tablosu: bu ekipte yok (çıktı aynılığı ölçülüyor, görüntü puanlanmıyor).

---


UTC saat · ne yapıldı · önce/sonra süre · eşdeğerlik ölçüsü · kalan

- 16:32 · ölçüm düzeni kuruldu (`tests/_hiz44/`), taban tablosu `olcu.md` · kişi başı 0,69-0,92 ms (koşuda 1,3) · aynı kodun iki koşusu bit bit aynı · hızlandırma başlıyor

## Karar 1: yol (16:35)
- Ölçü süreyi ~100 işleve düz yayılmış gösteriyor: en büyük işlev %9. Elle birkaç çekirdek taşımak hedefin (1/4) yarısını bile vermez; 5-6 bin satırı elle C++'a yazmak ise başka ekipler aynı dosyayı değiştirdiği için her gün eskir.
- Seçilen yol, iki koldan:
  1. **GDScript içinde bedava olanlar** (küçük kayıtlar, bit bit aynı): B44 hemen alabilir, yerli kütüphanesi olmayan oyuncuya da yarar.
  2. **Çevirici** (`tools/hiz/`): GDScript kaynağından aynı işlevin C++'ını üreten araç. Kaynak tek kalır (GDScript); ekip dosyayı değiştirince C++ yeniden üretilir. Çevrilemeyen işlev GDScript'te kalır. Kütüphane yoksa ya da kaynağın özeti tutmuyorsa eski yol aynen çalışır.
- Kapı: iki yolun dökümü `kiyas.py` ile bit bit (en kötü 0,2 mm / 0,05°).
- 17:32 · **çevirici çalışıyor** (`tools/hiz/`, 298/299 sıcak işlev C++'ta; `kavrama._jest_yan` GDScript'te kalıyor) · makine paylaşımlıyken iki yol aynı anda koşturuldu: yürüyen 16 kişi 2,16 → 1,01 ms/kişi (**0,47**), duran 0,97 → 0,72 (0,74), konuşan 1,91 → 1,44 (0,76); sakin makine sayısı henüz ölçülmedi · eşdeğerlik: `karma` 8 kişi 1100 kare, `konus` 130, `dur` 80, `tirman` 160: **hepsi bit bit aynı** · sınama listesi yerel yolla: PARSECHECK 417, el_esya 0, klip_dongu 0 (158 model), AYAKKAYMA 0, 3, 10a, 12:nihat, 13:city, 43o PASS, SCRIPT ERROR 0; 26 ilk denemede dolu makinede 560 sn sınırına takıldı; sınırsız tekrarında iki yol da PASS, aynı outcome=26.1, SCRIPT ERROR 0 (aynı anda: yerel 404 sn, GDScript 536 sn) · kalan: 1/4 hedefi, 158 modelin dökümü, paketleme (Windows, macOS), kare görüntüsü farkı

## Karar 2: üyelere doğrudan erişim (17:05)
- İlk sürüm üyeleri `Object.get/set` ile okuyup yazıyordu: kişi başı karede 535 okuma + 215 yazma, motor çağrılarının %53'ü. Yerine örneğin üye dizisine doğrudan erişiliyor (sanal makinenin kendisi gibi): 0,56 → 0,41 ms/kişi (ölçüm derlemesi).
- Dizinin yeri sabit yazılmadı: başta `hiz_sonda.gd` örneğinde bilinen değerler güvenli okumayla (geçersiz adres çökertmez) aranır, ikinci bir sınıfta ve yazma/okuma ile doğrulanır. Tutmazsa kitaplık kullanılmaz, GDScript yolu sürer.

## Bulgu: eşdeğerlik sınamasında nesne kimliği
- Yüzün rasgele tohumu ve evreler `get_instance_id()`'den. Eski yol kitaplığı açıp nesnesini bırakınca kimlikler kayıyor, iki yol 9,5 mm'ye kadar ayrışmış görünüyordu; hesapta fark yoktu. Eski yol da artık nesneyi tutuyor (`hiz.gd` `_tut`).

- 17:45 · çeviricide genel kazançlar: sözlük okuma/yazma motora gitmeden (HashMap'e doğrudan bakış, sabit anahtarın karması hazır, varsayılan yalnız gerekince kurulur), `x in [sabitler]` dizi kurmuyor, dize eşitliği yerinde, `"%s_%d" % [...]` anahtarları önbellekte, `kisi.get("ad")` örnekten · işlemci süresi (iki yol aynı anda, 16 kişi): yürüyen **0,893 → 0,290 ms/kişi (0,32)**, konuşan **1,178 → 0,346 (0,29)** · eşdeğerlik: karma 8 kişi 1100 karenin 1100'ü bit bit aynı; matematik sınaması farklı=0 · yerleşim başta 700 anahtarla motorunkine karşı sınanıyor, tutmazsa GDScript yolu · kalan: 0,25 hedefi

- 18:20 · **birleşik ağaç + Windows kitaplığı** · `wip/birlesik44` (9bb53e770) alındı, yardımcıların GDScript kazançları ve takılma düzeltmeleri eklendi, birleşik dalla gelen işlevler (etek, kucak, eğim, temas, adım, kutu) yerel yola girdi: 343/346 işlev
  - Süre (işlemci, ms/kişi, 16 yakın kişi, iki yol aynı anda, bu makine): yürüyen 1,155→0,276 · 0,963→0,295 · 1,014→0,308 (**ortanca oran 0,30**); duran 1,034→0,235 (**0,23**, tek ölçüm); konuşan 1,363→0,523 (**0,38**, tek ölçüm). Hedef 0,25: duranda tuttu, yürüyen ve konuşanda **henüz değil**. Makine başka işlerle ortak, tek ölçüm ±%25 oynuyor
  - Eşdeğerlik (yerel / GDScript): Linux karma 8 kişi 1100/1100, konuşma 105/105, merdiven 155/155 kare bit aynı. Windows (resmî ikili, wine): düzenleyici karma 360/360, yayın çalıştırıcısı yürüyüş 105/105 bit aynı; matematik sınaması farklı=0. Linux yayın çalıştırıcısı 105/105
  - Windows ile Linux birbirine bit aynı DEĞİL (87 mm'ye kadar); aynı fark yerel kod hiç yokken de var, bu işten gelmiyor. Nedeni aranmadı
  - Sınama listesi yerel yolla 10/10: 3, 10a, 12:nihat, 13:city, 26, 43o, el_esya, klip_dongu (158 model), ayak_kayma, PARSECHECK; SCRIPT ERROR 0
  - Sınama listesi kitaplıksız (GDScript yolu, birleşik ağaç): 9/10 PASS; 26 önce 560 sn'lik takılma sınırına takıldı (makine yükü 9), 1700 sn sınırla yeniden koşuldu: 498 sn'de PASS
  - DLL: `docs/_kanit_hiz44/win/` (4.791.296 bayt, sha256 `7360e2dd…caf9a`; kullanım `win/OKU.md`). **Gerçek Windows'ta, ekranla ve Defender ile denenmedi**
  - Yolda bulunan iki Windows hatası: `C:\\…` yolu `.gdextension` içinde kaçış imi sayılıyordu; `autocrlf` md5 denetimini bozuyordu. İkisi de kitaplığı uyarıyla devre dışı bırakırdı
  - 158 model × bütün hareketler dökümü ve kare (resim) farkı: bu saatte ölçülmemişti; 19:30 kaydında
- 18:20 · **takılma kareleri** (`takilma.md`; birer koşu, başsız, çizim ve GPU ölçülmedi) · hedef (en kötü kare ≤ 2× ortanca) **beş bölümün hiçbirinde tam tutmadı**
  - Giden: 12'de kâğıt el değiştirirken 260-310 ms'lik 10-12 karelik dizi (en kötüsü 116), 13'te ordugâh kurulumu 853/874 → 131/184 (ikisi de soğuk), 20'de kalkan yüklemesi 581 → 73, kalabalık sohbetinin ve gedik onarımının ağaç taraması
  - Duran: toplu doğuşlar (20 kare 38 ve 362, 26 kare 823), 13 kare 105 (soğuk 835 → 867, değişmedi), 43o kare 3-16
  - **Kayıt iletilerinde düzeltme:** `13ab3c050`'deki "874 → 197 ms" ve "51,0 → 42,5 sn", `e0d5c27df`'deki "26 kare 9: 693 → 375" soğuk koşuyu sıcak koşuyla kıyaslıyor; kazanç olarak alınmamalı. `13ab3c050` ile `6fc95bd4e` birlikte alınmalı
  - `e0d5c27df` 20 ve 26'nın kurulumuna ~1,1 sn ekliyor (hesap, ölçüm değil)
- **ALINABİLİR** (GDScript, kitaplıksız yolda da kazanç; tabanla bit aynı): `29648ea7d`, `941a3d990`, `3c56dbd69`, `f14e05d1e`, `dd5925b4f`, `be2ed611b`; birlikte `13ab3c050`+`6fc95bd4e`. `e0d5c27df` nesne kimliklerini kaydırıyor: evreler sabitlenince (`tests/_hiz44/kimliksiz.py`) 1100/1100 aynı
- `941a3d990`'ın süresi: duran -%3, konuşan +%2 ölçüldü; gürültü içinde, **kazanç kanıtlanmadı**

- 19:30 · **eşdeğerlik kapısı bütünüyle koşuldu** · `wip/birlesik44` (db56218cd) alındı · yerel yolda 353/355 işlev (kalan ikisi `_sark_en_hesap`, `_yakin_evre`)
  - 158 model × dur, yürü, koş, dön, konuş, yürürken konuş, eşya, otur, taşı (`karma`, 1100 kare): 16/16 dilim, her karede **bit aynı**. 158 model × tırmanma (175 kare): 8/8 dilim bit aynı
  - Windows (resmî düzenleyici ikilisi, wine): karma 8 kişi 1100/1100 bit aynı, matematik sınaması farklı=0
  - Resim (1280×720, yazılımla çizim, gölge ve meşale ışığıyla): karma 22/22, tırmanma 11/11 kare **0/255 fark** (`hiz.tscn mod=kare`, `kare_kiyas.py`). Yalnız 8 ve 6 model; 158'in resmi çekilmedi
  - İlk resim kıyası HATA vermişti (194/255'e varan). Neden: kitaplığı yalnız yeni yola yüklüyordum, nesne kimlikleri kaydı, evreler ayrıldı. İki yol da yükleyince fark sıfır. Yani kitaplıklı ve kitaplıksız oyun birbirine göre **farklı rasgele evreden** başlar (kollar birkaç cm); iki açılış arasında nesne sayısı değiştiğinde eskiden de öyleydi
  - Sınama listesi, bir önceki kayıtta (5f63230e6): yerel yolla 10/10, kitaplıksız 10/10 PASS, SCRIPT ERROR 0 (26: 656 ve 677 sn, makine doluydu). Son ağaçta yeniden koşuyor
  - Ne değişti: dizi/sözlük/dize/`Variant` kopyası ve yıkımı motora gitmeden (yerleşim açılışta sınanır, tutmazsa GDScript yolu); sabit anahtarlar işaretçiyle bulunur; boş sözlük sorguları yerinde; aynı konum yeniden yazılmaz
  - Denenip bırakılan: aynı **dönüşün** yeniden yazılmasını atlamak (yazışların %18'i). Tırmanmada 0,0014 mm / 0,00025° fark çıkardı; kazancı ~%0,4'tü
  - Süre (`5f63230e6`, 16 yakın kişi, iki yol aynı anda, 2 tekrar, yük ~2-3): kare içinde `g_deri` aktarımı yürüyen 0,67 → 0,14-0,15 ms/kişi (0,21-0,22), konuşan 0,78-0,80 → 0,18-0,21 (0,23-0,26), duran 0,63 → 0,16 (0,25, tek ölçüm); kişinin bütün işlemci süresi 0,26-0,30 kat. Son kaydın süresi **henüz ölçülmedi** (makine dolu)
  - Yeni DLL `win/` altında: 7.712.256 bayt, sha256 `ce6af182…3a97b`
- 19:30 · **paketleme kararı: B** (kitaplık paketin içinde, ilk açılışta `user://hiz/<özet>/`). Tartı, denenen bozulma hâlleri ve `release.yml` önerisi: `YAYIN_ONERISI.md`. A (motorun içinde) sonuna kadar denenmedi; Defender ve gerçek Windows denenemedi
- 19:30 · **ekran dışı ve uzak kişi: hazır değil** (`097a3a8b2`, dalda yok). Ekran dışı 635 → 46 µs (1/15), 60 m 197 → 90 µs, gizli 11 µs. Ama 26'da el denetimi 1 yerine 3 ve 5 satır verdi, 60 m'de yürüyenin adım evresi kayıyor. Son durum yukarıda

## A maddeleri (ikinci hesap, gerçek Windows; 23 Aralık 21:00 UTC)
Liste: `HIZ_IS_LISTESI.md` A bölümü. Her madde ayrı kayıt: A2 · A3 · A4 · A5 · A6 · A7 · A8 · A9 · A11 · A12 (yalnız `_ic_ice_ayir` ve eşya araması; `rig.gd` parçası yapılmadı).
**A1 (`person.gd`) ve A10 (`unclip.gd`) yapılmadı:** ikisi de çevrilen dosyalardan; değişirse kitaplık bayat olur, bu makinede godot-cpp yok. Bulutta DLL yeniden derlenirken alınmalı.
- Değer eşitliği (`tests/_hiz44b/esitlik.tscn`): A2 `zemin_y`, `gecisler`, `kosu_yolu` · A4 `surf` · A5 `_run_pos` fark 0. A3: gizlenen parçanın çarpışması en geç 1,0 sn'de kapanıyor (eskiden 0,1 sn'de bir baştan yoklanıyordu)
- Sahne dökümü (`tests/_hiz44b/sahne_dok.gd`, 14 sn oyun, sabit adım, aynı tohum, yan yana koşu; kişi, tırmanan ve çoklu ağ dönüşümleri):
  - **43o, 23:** kişiler ve bütün çoklu ağlar bit aynı (yalnız parçacık benzeri 0. ağ ayrı; o, eski~eski'de de ayrı)
  - **26:** tırmananlar ve bütün çoklu ağlar bit aynı. Kişiler eski~eski'de de ayrışıyor (en çok 1,07–1,21 m, 28–33 kişi); eski~yeni bunun içinde (0,89–0,96 m). A5+A7 tek başına ve A8, A12 tek başına: kişiler de bit aynı
  - **18b:** kişi sırası koşudan koşuya kayıyor: eski~eski 1510, eski~yeni 648 farklı satır. Bit eşitlik söylenemez, fark eskinin kendi oynaklığının içinde
  - **31o** (24 Aralık, üç koşu yan yana, 14 sn, 15 kişi): 19401 satırın **hepsi bit aynı**; eski~eski 0, eski~yeni 0 farklı satır
- **Tuzak:** pencere odağını kaybeden koşu kendini duraklatıyor ve bambaşka döküm veriyor. Döküm ağacının `project.godot`'una `window/size/no_focus=true` konmalı
- Bölüm botları (24 Aralık, gerçek Windows, yeni DLL + A maddeleri): 26 (555 sn), 43o, 23, 18b, 31o **PASS**, `SCRIPT ERROR` 0. 43o dört koşu yan yanayken bir `YUKLEMEAUDIT_KESIN` satırı verdi (en uzun boşluk 7,2 sn, `solidify`); tek başına yinelendi: A maddeleriyle 6,5 sn, A maddeleri olmadan (`hw0`) yine 6,5 sn. Yani uyarı eskiden beri var, bu işin getirdiği bir şey değil; kaynağı `solidify` (açılışta katı zemin kurma)

### A maddelerinin ölçülen süresi (24 Aralık; gerçek Windows, yayın çalıştırıcısı, 1080p en yüksek, orta kare ms, 1. / 2. koşu)
| Bölüm | eski DLL (`7360e2dd`) | yeni DLL (`ce6af182`) | yeni DLL + A maddeleri |
|---|---|---|---|
| 26 | 58,6 / 62,8 | 58,3 / 56,4 | **57,0 / 56,3** |
| 43o | 27,0 / 25,8 | 27,9 / 26,8 | **26,2 / 24,9** |
| 12 | 10,1 / 10,1 | – | 10,0 (tek koşu) |
| 3 | 14,1 / 13,9 | – | 13,0 (tek koşu) |

- **A maddeleri yaklaşık 1–2 ms kazandırdı; listedeki umulan 7–15 ms'nin çok altında.** Koşular arası oynama da 1–4 ms olduğundan 26'daki kazanç gürültüden kesin ayrılmıyor.
- Yeni DLL gerçek Windows'ta açılıyor; 26 ve 43o'da eskisine göre belirgin fark ölçülmedi. 12 ve 3'te tek koşu var, yinelenmedi.
- 26 hâlâ ~17 FPS. Kalan yük kişi derisi (146 kişi) ve çizilen dünya; A listesiyle 60'a inmez.

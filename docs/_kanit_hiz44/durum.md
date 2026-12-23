# HIZ 44 durum: SÜRÜYOR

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
- 19:30 · **ekran dışı ve uzak kişi: hazır değil** (`097a3a8b2`, dalda yok). Ekran dışı 635 → 46 µs (1/15), 60 m 197 → 90 µs, gizli 11 µs. Ama 26'da el denetimi 1 yerine 3 ve 5 satır verdi, 60 m'de yürüyenin adım evresi kayıyor. Neden aranıyor

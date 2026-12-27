# G28 raporu: Tolga'nın eşyaları, top doldurma ve kendi modeli Tripo modelleriyle

Dal `wip/tolga28` (taban `wip/ist2-birlesik` e6ef7dd9f). Anahtar: `GDeri.acik()` (Ayarlar → "Yeni karakter
modelleri (deneme)", `GDERI`, `--gderi=`); oyuncu tarafı `preload` ile çağırır (DÜZELTME 2). Kapalıyken bütün
çağıranlar bugünkü prosedürel yolu kurar: yeni kodun tamamı `if EsyaModel.acik()` / `EsyaModel.degistir` (anahtar
kapalıyken hiçbir şey yapmadan döner) arkasında. Varsayılan açılmadı.

## 1. Hedef tablosu

| Hedef | Durum | Not |
|---|---|---|
| 1. Birinci şahıs kollar | **(c) — yapılmadı, model iste** | KARAR 3 karesi: Tripo elinin dokusu ~3,6 doku px/cm, oyuncu bakışında ~18,6 ekran px/cm (1 doku pikseli ≈ 5×5 ekran pikseli); parmaklar köşeli. Bugünkü `HandRig` kalır. `kare/karar3_*` |
| 2. Eşyalar gerçek modelle | TAMAM | 10 çanta + 3 cep eşyası, Telsiz-Kumanda, Büro makinesi; küp prosedürel ve iyileşti; açık kitap prosedürel, kapak rengi modelden |
| 3. Top doldurma | TAMAM (oyuncu + `cannon_crew.gd` + 17O/18B/arena) | barut, tapa, gülle, harbi, yığınlar, toplar; gülle ve harbi iki elde. Kepçe, fitil çubuğu, meşale oyuncu hedefi değil (DÜZELTME 25) |
| 4. Mini oyunlar | Kapsam dışı (KARAR 7) | faz C = `show_prop` + taşıma yükleri |
| 4. Taşıma | TAMAM | sepet, kova, küfe, kalas, testi; fıçı, ok sandığı, deri prosedürel (model iste) |
| 5. Oyuncunun kılıcı | G28b'ye kaldı (KARAR 10) | kalan listesinde |
| 6a. `_me_person` | TAMAM | altı kılık: `tolga`, `tolga_fessiz`, `tolga_pijama`, `tolga_kaftan`, `hikmet`, `nihat` (`gderi_model` metası) |
| 6b. `ShadowBody` | G28b'ye kaldı (KARAR 10) | kol kararı (c) olduğundan gölgedeki kol da bugünkü |
| 7. Anahtar | TAMAM | kapalı yol bugünkü gövde (`Items.prosedurel`), ayar satırı eklenmedi (KARAR 1) |

## 2. Eşya → model → tutuş

Tutuş tablosu (`HandRig.GRIPS`) değişmedi: model eski eşyanın kutusuna oturur (köken, eksen, boy; DÜZELTME 19), bu
yüzden tutuş, elden ele ölçekler, alev/şerit/ışık noktaları ve telefon ekranı eskisi gibi tutar.
Oturtma `EsyaModel.oturt`: eksen eşleme (model → eşya, model temel bileşenleri ve stüdyo karesiyle bulundu),
eşitlenen eksenler kutuya, kalanı tekdüze ölçek; taban ya da merkez hizası.

| Eşya (id) | Model | Eksen / oturtma | Ek | Kare |
|---|---|---|---|---|
| phone | `esya_telefon` | ekran +Y, çentik −Z; üst yüz eski ekran yüksekliğinde (kutu 0,16×0,032×0,3) | `PhoneScreen` aynı | `esya/phone_*` |
| lighter | `esya_cakmak_kirmizi` | dik, boy 0,19 | alev noktası aynı | `esya/lighter_*` |
| book | `esya_tarih_kitabi` | yatık, sırt −X; 0,3×0,06×0,4 | açık kitap kapağı `5584b8` | `esya/book_*` |
| chickpeas | `esya_leblebi_kesesi` | dik, en/derinlik eşit | "LEBLEBİ / ÇORUM" etiket levhası ön yüze oturur | `esya/chickpeas_*` |
| powerbank | `esya_powerbank` | uzunluk 0,22 | LED noktası aynı | `esya/powerbank_*` |
| tape | `esya_koli_bandi` | halka ekseni Y | şerit aynı | `esya/tape_*` |
| thermos | `esya_termos_kirmizi` | dik, boy 0,48 | | `esya/thermos_*` |
| selfie | `esya_selfie_kamerali` | modelde çapraz; ana eksen X, kamera +X | | `esya/selfie_*` |
| cologne | `esya_kolonya` | dik, boy 0,32 | | `esya/cologne_*` |
| cube | prosedürel | siyah gövde + 54 yuvarlatılmış çıkartma (KARAR 2) | dönüş aynı | `esya/cube_*` |
| spare_fez | `esya_yedek_fes` | dik | | stüdyo |
| guest_pass | `esya_misafir_izni` | dik, yüz +Z, mühür sağ altta (modelde) | 3 satır levhası | stüdyo |
| tezkire | `esya_tezkire_acik` | dik, yüz +Z | tuğra + 4 satır levhası | stüdyo |
| Telsiz-Kumanda | `esya_telsiz_kumanda2` | eski kumandanın kutusu, kırmızı düğme −Z ucunda üstte | `RedLight` düğmenin üstünde (`press_red`) | `esya/remote_*` |
| Büro makinesi | `esya_fotograf_makinesi` | objektif −Z | `Flash`, "Z-0", "ZAMAN BÜROSU", arka etiket yüzeye kaydırılır | stüdyo |
| powder / wad / ball | `esya_barut_torbasi` / `esya_tapa` / `esya_gulle` | köken ortada | | `top/*` |
| rammer | `esya_harbi` | ana ekseni Y, başı +Y, boy 2,6 | iki el sapta | `top/*` |
| yığınlar | `mekan2/gulle_yigini2`, torbalar, `esya_sepet` + tapalar | yere oturur | | `top/*` |
| 17O toplar | `esya_bombard_kizak` + `esya_bombard_namlu` | `Pivot`/`Muzzle` aynı, katı kutular gizli kalır | | `top/17o_*` |
| 18B / arena topu | `esya_top_kundak_kucuk` + `esya_top_namlu_kucuk` | `Pivot`/`Muzzle` aynı | | `top/18b_*` |
| show_prop | mektup, bıçak, meşale, ahşap tokmak, kalas, çay, fes, yüzük, ahize, tornavida, terlik, barut torbası | bkz. durum.md Faz C | | `esya/goster_once_sonra.jpg` |
| taşıma | sepet, kova, küfe, kalas, toprak testi | | | — |

Elde tutulan eşyanın gölgesi bugünkü gibi kapalı (gölgeyi `ShadowBody` atar).

## 3. Testler

Makine: 4 çekirdek, başsız Godot 4.4.1. Kanıt günlükleri `test/`.

| Test | GDERI=0 | GDERI=1 |
|---|---|---|
| `parse_check` | PASS (388 betik) | PASS |
| `_ist/esya_fizik` (ESYATEST) | PASS | — (anahtardan bağımsız) |
| python denetimleri (tween, anahtar, sonuç, dış başvuru, ses kuralı, inline) | hepsi PASS | — |
| `ladder_test` | PASS | PASS |
| Hedefli liste `MAXFPS=20`: garaj (`--autotest`, `=kick`, `=red`, `=next`), 17o ×4, 18b ×2, 20 ×9, 20o ×10, 22o ×6, 28o ×4, 29 ×2, 32o ×7, 33o ×3, 34o ×2 = 53 koşu | 53/53 PASS, denetim 0 | 53/53 PASS; ilk turda 51 `VISAUDIT meshhidden` (hepsi 20O/28O'da tokmak sehpasındaki harbi) → düzeltildi (aşağıda), 20o + 28o 14 koşu yeniden: 14/14 PASS, denetim 0 |
| Arena `=cannon`, `=osm_cannon` (HELDAUDIT/VISAUDIT elle arandı) | PASS, yok | PASS, yok |
| Tam paket (412 koşu) dört parça | koşulmadı | 37 koşu (bölüm 0–6, garaj) PASS, denetim 0; sonra durduruldu |

- `SCRIPT ERROR`, `HELDAUDIT`, `KAVRAMAAUDIT`, `WALKTHRU`, `ESYAAUDIT`, `YUKLEMEAUDIT_KESIN`: hedefli listede 0.
- VISAUDIT düzeltmesi: eğik modelin (harbi) dönüşü düğümdeydi, ağın kendi kutusu 1,9×1,4×1,5 m sayılıyordu. Dönüş
  artık köşelere pişirilir (sıkı kutu); harbi eski harbi gibi iki ağ (sap, baş) ve eski kesitte (sap ≤ 9 cm, baş
  18 cm; tekdüze ölçekte sap 16 cm kütük oluyordu). Denetime dokunulmadı.
- **Yapılmayan:** görevin istediği "bütün bölümler ×2, iki kipte, dört parça" (412 × 2 × 2 koşu). Bu makinede bir
  koşu ~6 dk (CPU'ya bağlı, 4 koşu paralel) → bir kip ~10 saat. Kapalı kip yeni kodun hiçbir dalına girmez (bütün
  değişiklikler `EsyaModel.acik()` arkasında; `Items.prosedurel` eski gövdenin aynısı); açık kipte değişen bütün
  kurulum yolları hedefli listede. Tam paket sahibinin CI'ında `GDERI=0|1 MAXFPS=20 SHARD=k SHARDS=4` ile koşulmalı.
- "Mini oyun bölümleri ×2" testi DÜZELTME 30 gereği yok.

## 4. Başarım ve yükleme

`tests/_tolga28/olcum.tscn` (başsız, CPU tarafı; aynı anda test paketi koşuyordu, sayılar gürültülü):

| | eski (GDERI=0) | yeni (GDERI=1) |
|---|---|---|
| Oyuncu kurulumu | 5,6–5,9 ms | 40–52 ms (kumanda modeli eşzamanlı; çanta modelleri iş parçacığında) |
| Eşya değişiminde en uzun kare (5 eşya × 2 tur) | 12,7 / 28,5 ms | 11,0 / 11,1 ms |
| Elde eşya üçgeni | 24–732 | 2 326–5 197 (küp 3 252) |

- Çantadaki eşyaların modelleri bölüm kurulurken iş parçacığında istenir (`EsyaModel.on_yukle`, DÜZELTME 34);
  ilk yükleme sırasıyla 360–760 ms (iş parçacığı + bekleme, test paketiyle CPU paylaşılırken).
- GPU kare maliyeti başsızda ölçülemedi (llvmpipe).
- `YUKLEMEAUDIT_KESIN`: hedefli listede iki kipte 0.

## 5. Hâlâ kötü olanlar

- Kol: Tripo kolu birinci şahısta kullanılamaz (yukarıda). Bugünkü el + model eşya: elin düz renkli, eşyanın dokulu
  olması iki dilin yan yana durması demek; birinci şahıs kol modeli gelince kapanır.
- Telefon modelinin arkasında halka tutacak var; kalınlık 3,2 cm'ye sıkıştırıldı, tutacak avuca doğru kalır.
- Powerbank modelinin kablosu var; kutu ortasına göre gövde ~3 cm sola kayık.
- Yazı levhaları (kese, izin, tezkire) dış noktaya dayanır; kâğıt dalgalı olduğu için levhanın bir köşesi yüzeyden
  1–2 mm açık kalabilir.
- Büro makinesinde "ZAMAN BÜROSU" yazısı objektifin altında kalıyor (eskisinde de).
- Ahşap tokmak (show_prop "hammer"): başı eski başın enine oturtuldu; sap avuçta kısa görünür.
- Yeni `.import` ve dokular (`assets/models/g/esya/*.import`, `*_Color_*.jpg`) depoda yok: `assets/models/g/`
  dokunulmaz olduğu için gönderilmedi; `--import` her makinede üretir. Üretilen doku ayarı `compress/mode=0`,
  `lossy_quality=0.7`; paket notundaki ayar (`compress/mode=1`, `0.9`) paket dalında verilmeli.
- 17O'nun yerdeki barut fıçıları ve 20'nin taşınan fıçısı prosedürel (gerçekçi fıçı modeli yok).

## 6. Model iste / animasyon iste

Model iste:
- birinci şahıs kol (yüksek ayrıntılı el ve kolluk; el ≥ 15 doku px/cm, parmak eklem başına ≥ 3 halka), dört Tolga
  kıyafeti + Hikmet + Nihat;
- Nihat'ın Paradoks Tarayıcısı, Nihat'ın kimlik kartı;
- tapa sepeti (bugün hasır sepet + tapalar);
- gerçekçi barut fıçısı (seri/`barut_fici`, `fici`, `gulle_yigini` çizgi film dilinde);
- düz kartvizit (`esya_kartvizit` bükük), döküm kepçesi (erimiş tunçlu), gazete, poliçe, Büro formu, peştemal, önlük,
  katlı kaftan, ok sandığı, dürülmüş deri, kırmızı kapaklı açık kitap.

Animasyon iste: yok (harbi vuruşu kamera uzayında sürülüyor).

Kalan (G28b): birinci şahıs kollar ve tırmanma elleri, kol salınımı, tekme bacağı, fitilli tüfek (`esya_fitilli_tufek`),
düello eli ve kılıcı (`silah_kilic`/`silah_spathion`), gölge modeli (`ShadowBody`), mini oyunlar (KARAR 7).

## 7. Ortak dosyalar (G27/G26b ile)

- `items.gd`: yalnız `build` (dallanır), `prosedurel` (eski gövde, yeni ad), `open_book` kapak rengi,
  `bureau_camera` sonu. `TOOLS` ve altı değişmedi.
- `scripts/level/mirror.gd`: GDeri modeli sonradan geldiği için aynanın katmanı bir kez daha uygulanır.
- `land_walls.gd`, `bogaz.gd`, `edirne_yard.gd` topları G26b'nin: Urban'ın büyük topu (20o/28o/32o) namlu ~8,2 m,
  çap ~2,1–2,7 m (boy/çap ≈ 3,5); `esya_bombard_namlu` boy/çap ≈ 4,1 (yakın; namlu ağzı Urban topunun geniş ağzından dar) — çevirme kararı G26b’nin.

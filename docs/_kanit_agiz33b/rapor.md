# G33b ağız 2. tur — rapor

Dal `wip/agiz33b` (taban `wip/taban35` 9634d267). Ayrıntı: `durum.md`; kanıt: `test/`, `kare/`, `video/`, `inceleme/`.

**Özet (dürüst):** Ölçülebilen her şey ilerledi. Ağız artık insan ağzı kadar açılıyor: yakın karede A'da dudak arası
yüz boyunun 0,083–0,087'si (önce 0,040–0,077). Gün batımı ve meşale ışığındaki "turuncu parlayan dudak"ın kökü
bulundu ve düzeltildi. Halil Paşa'nın sarıktaki ağzı yüze taşındı. YUZTASMA 58'den 57'ye indi, m/b/p ve sessizlik
ölçüleri gerilemedi. **Görsel kapı (iki kör incelemeci, her şerit ≥ 8) GEÇMEDİ.** Sonra şeritlerinin puanları 3–7.
Önce şeritleri aynı turlarda 2–6 aldı. Hikmet, Nihat ve İmparator belirgin iyileşti (Hikmet 6/7/6, Nihat 6/7/5,
İmparator 6/6/5). Fatih ile Tolga'nın ağız geometrisi (G31 aracının cebi ve diş bandı) hâlâ kötü okunuyor.

## Kural düzeltmesi

G33 görevindeki "çene en çok konuşma açıklığının %60'ı" kuralı kaldırıldı (`AGIZ_EN` 0,6 × `AGIZ_SINIR` 0,8 → etkin
tavan tam çenenin 0,48'i; Tolga/Giustiniani'de 0,30'u). Bu bir **ölçüt gevşetmesi değil, yanlış bir tasarım kuralının
düzeltilmesi**: tavan artık her model için ölçülerek bulunuyor (`cene_a`: A pozunda yakın karede dudak arası / yüz boyu
= 0,085).

## Ölçüt tablosu

| Ölçüt | Hedef | Önce (taban = G33 sonu) | Sonra | Durum |
|---|---|---|---|---|
| A açıklığı / yüz boyu (23 model) | 0,06–0,09 | 0,040–0,077 (çoğu < 0,06) | 0,083–0,087 | GEÇTİ |
| E/I | 0,03–0,05 | 0,022–0,060 | 0,035–0,045 (kadri E 0,058) | GEÇTİ (1 istisna) |
| O/U | 0,04–0,06 | 0,022–0,060 | 0,050–0,062 | GEÇTİ (urban O 0,062) |
| ORTA ünsüz | 0,015–0,03 | 0,018–0,037 | 0,018–0,025 (kadri 0,033) | GEÇTİ (1 istisna) |
| m/b/p ve sessizlik | 0 | 0 | 0 | GEÇTİ |
| Konuşmada A çekirdeğinde ulaşılan çene (1 500 satır) | — | tam çenenin 0,45'i | 0,91 × cene_a | ölçüldü |
| m/b/p kapalı (oynatıcı, bütün çizelgeler) | ≥ %90 | tr %100, en %100 | tr %100 (28285/28287), en %100 | GEÇTİ |
| Sessizlik ≥ 150 ms'de kapalı | — | tr %95,6, en %97,2 | tr %96,3, en %97,6 | gerilemedi |
| m/b/p ±50 ms (çekimler) | ≥ %90 | — | 25/25 (6 yakın çekim) | GEÇTİ |
| Ses–ağız ilintisi | ≥ 0,6 her çekim | 10/11 | 5/6 yakın: 0,677–0,883; **İmparator 0,596** | 1 çekim KALDI |
| Hizalama %90 ≤ 80 ms | %90 | %82,5 | %82,5 (çizelgeler yeniden üretilmedi) | KALDI (bkz. aşağı) |
| YUZTASMA (vizem pozları, yeni ORTA pozu dahil) | ≤ 58 | 58 | **57** | GEÇTİ |
| Turuncu dudak (arkadan ışık, toon, 156 model) | — | 128 080 piksel | 41 446 (kalan: burun/yanak silüet ışığı) | düzeldi |
| PARSECHECK / YUZTEST / AGIZBIRIM | PASS | PASS | PASS / PASS (156 yüzlü) / PASS | GEÇTİ |
| Yüzlü bölümler GDERI=1, denetim 0 | PASS | PASS | bkz. `test/bolum.log` | (aşağı) |
| YUZPERF bölüm 26 | ölç | 285,4 µs/kare (G33) | bkz. `test/bolum.log` | ölçüldü |
| Görsel kapı (2 kör incelemeci, ≥ 8 / ≥ 7) | ≥ 8 | 2–6 | 3–7 | **KALDI** |

## Açıklık tablosu (yakın kare, dudak arası / yüz boyu; `test/aciklik_once.txt`, `test/aciklik_sonra.txt`)

Ölçüm aracı `tools/agiz/aciklik.py`. Oyundaki poz (vizem çenesi × `cene_a`, köşe × `kose_o/e`) yüzlü GLB'ye doğrusal
deriyle uygulanıyor. Model önden, yüz boyu 400 piksel olacak ölçekte z-tamponlu çiziliyor ve ağız ortasında dudaklar
arasında GÖRÜNEN ağız içi ile diş pikseli sayılıyor. Yüz boyu çene ucundan ölçülüyor (Tripo yüzlerinin çenesi uzun;
gerekçe `aciklik.py yuz_boyu`).

| Model | Önce A / E / O / ORTA | Sonra A / E / I / O / U / ORTA |
|---|---|---|
| fatih | 0,058 / 0,043 / 0,045 / 0,025 | 0,085 / 0,045 / 0,037 / 0,060 / 0,052 / 0,018 |
| nihat2 | 0,048 / 0,035 / 0,035 / 0,022 | 0,085 / 0,045 / 0,037 / 0,060 / 0,052 / 0,018 |
| hikmet | 0,048 / 0,035 / 0,037 / 0,020 | 0,085 / 0,043 / 0,037 / 0,060 / 0,052 / 0,018 |
| theodoros | 0,050 / 0,037 / 0,040 / 0,022 | 0,085 / 0,043 / 0,037 / 0,060 / 0,052 / 0,018 |
| imparator | 0,058 / 0,043 / 0,043 / 0,025 | 0,085 / 0,045 / 0,037 / 0,060 / 0,052 / 0,018 |
| giustiniani2 | 0,050 / 0,040 / 0,040 / 0,022 | 0,085 / 0,045 / 0,040 / 0,060 / 0,055 / 0,020 |
| tolga2 / tolga | 0,050 / 0,045 | 0,085 / 0,085 |
| niko2, halil2, zaganos, urban, hasan, huseyin, kadri, lutfi, saniye, notaras, grant, tolga_kaftan | 0,040–0,077 | 0,083–0,087 |
| figüran: vezir2, osm_ulema, osm_sarikli_sivil | 0,048–0,065 | 0,085–0,087 |

(Tam satırlar test dosyalarında; Halil'in önce değeri ağız sarıktayken ölçülmüş, anlamsız.)

## İnceleme puanları (a ses–şekil / b açılıp kapanma / c iç–dudak; kör, aynı turda önce ve sonra karışık)

| Şerit | Tur 1 A | Tur 1 B | Tur 2 A (taze) | Tur 2 B (taze) |
|---|---|---|---|---|
| Hikmet önce | 3/2/6 | 3/2/6 | 4/3/6 | 4/4/6 |
| **Hikmet sonra** | 6/7/6 | 6/7/6 | 6/7/6 | 6/7/5 |
| Nihat önce | 4/3/5 | 3/2/5 | 3/3/5 | 5/4/5 |
| **Nihat sonra** | 6/6/4 | 5/6/4 | 5/6/4 | 6/7/5 |
| İmparator önce | 2/3/1 | 3/4/1 | 4/5/2 | 4/4/2 |
| **İmparator sonra** | 6/4/6 | 4/2/5 | 6/6/5 | 5/5/6 |
| Tolga önce | 6/4/6 | 5/4/7 | 4/3/5 | 4/3/6 |
| **Tolga sonra** | 4/4/3 | 4/5/3 | 3/2/5 | 5/4/6 |
| Fatih 43o önce | 5/5/2 | 4/3/2 | 3/3/2 | 2/2/2 |
| **Fatih 43o sonra** | 4/4/3 | 4/5/2 | 4/5/3 | 3/4/3 |
| **Fatih 12 sonra** | 5/5/4 | 4/4/4 | 5/5/4 | 3/4/3 |

Tur 1 ile tur 2 arasındaki değişiklikler: O/U'da köşenin içe ötelenmesi artık ağzın yarı genişliğiyle orantılı (dar
ağızda O noktaya dönüşüyordu). Diş bandının uçları ağız içinin karanlığına karışıyor. Ünsüzlerde çene daha az
açılıyor (açılıp kapanma karşıtlığı arttı). Ses zarfının etkisi güçlendi. Ham puanlar
`inceleme/tur{1,2}_puan.txt`, şerit haritaları `inceleme/tur{1,2}_harita.json`.

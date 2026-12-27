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
| Konuşmada A çekirdeğinde ulaşılan çene (1 500 satır; `test/dinamik.txt`) | — | tam çenenin 0,45'i | 0,89 × cene_a (A'nın %89'u) | ölçüldü |
| m/b/p kapalı (oynatıcı, bütün çizelgeler) | ≥ %90 | tr %100, en %100 | tr %100 (28285/28287), en %100 | GEÇTİ |
| Sessizlik ≥ 150 ms'de kapalı | — | tr %95,6, en %97,2 | tr %96,3, en %97,6 | gerilemedi |
| m/b/p ±50 ms (çekimler, `test/olc_*.txt`) | ≥ %90 | G33: çoğu tam | 31/34 (Giustiniani yakın 0/3, G33'te de 0/3) | GEÇTİ (%91) |
| Ses–ağız ilintisi | ≥ 0,6 her çekim | 10/11 | 8/10: 0,677–0,883; **İmparator yakın 0,596, Giustiniani oyun 0,568** (G33: 0,637 / 0,592) | 2 çekim KALDI |
| Hizalama %90 ≤ 80 ms | %90 | %82,5 | %82,5 (çizelgeler yeniden üretilmedi) | KALDI (bkz. aşağı) |
| YUZTASMA (vizem pozları, yeni ORTA pozu dahil) | ≤ 58 | 58 | **57** | GEÇTİ |
| Turuncu dudak (arkadan ışık, toon, 156 model) | — | 128 080 piksel | 41 446 (kalan: burun/yanak silüet ışığı) | düzeldi |
| PARSECHECK / YUZTEST / AGIZBIRIM | PASS | PASS | PASS / PASS (156 yüzlü) / PASS | GEÇTİ |
| Yüzlü bölümler GDERI=1 (1, 3, 9, 10a, 12, 12b, 13, 20, 26, 31o, 43o) | PASS, denetim 0 | PASS | 11/11 AUTOTEST PASS, denetim 0, SCRIPT ERROR 0 (`test/bolum.log`) | GEÇTİ |
| YUZPERF bölüm 26 | ölç | G33: ≈ 268 µs/kare, ≈ 55–65 µs/güncellenen yüz | ≈ 423 µs/kare, ≈ 85–100 µs/güncellenen yüz | ölçüldü (+%50/yüz) |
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

### Tur 3 (Giustiniani + 3 figüran) ve tur 4 (oyun kamerası)

| Şerit | A | B |
|---|---|---|
| Giustiniani önce | 3/3/3 | 3/3/2 |
| **Giustiniani sonra** | 4/6/3 | 4/5/3 |
| Figüran vezir2 önce / **sonra** | 9/6/7 / **9/6/7** | 7/4/4 / **8/5/5** |
| Figüran vezir2 (2.) **sonra** (önce şeridin kırpımı ağzı içermiyordu) | **9/6/7** | **8/6/6** |
| Figüran osm_ulema önce / **sonra** | 8/6/6 / **9/7/7** | 8/6/6 / **8/6/7** |
| Hikmet oyun kamerası önce / **sonra** | 3/2/6 / **6/8/4** | 4/3/5 / **6/7/4** |
| Nihat oyun kamerası önce / **sonra** | 4/3/7 / **5/4/7** | 4/3/6 / **5/5/6** |

Figüranlar konuşan gibi çırpmıyor (a 8–9). Ama "donuk/plastik dudak bandı" yüzünden b/c 5–7'de kalıyor (ağız kodu
bunu değiştirmez, model dokusu). Oyun kamerasında Hikmet artık bu uzaklıktan açıkça konuşuyor (b 7–8). Gece/uzak
ışıkta ise ağız içi "düz siyah delik" okunuyor.

## Hâlâ kötü olan

1. **Görsel kapı geçmedi (≥ 8 / ≥ 7).** En iyi sonra şeritleri 6/7/6 (Hikmet yakın), 6/8/4 (Hikmet oyun), 9/7/7
   (figüran). Kalan sorunların çoğu ağız GEOMETRİSİ, yani G31 aracının (`tools/yuz/yuz.py`) ürettiği cep ve diş bandı:
   - **Ağız köşeleri:** Fatih, Nihat ve Giustiniani'de köşede sivri gri/turuncu/siyah üçgenler var (cep köşe üçgenleri
     ve diş bandı uçları). Diş bandı uçlarının rengi karartıldı, ama cebin köşe üçgenleri geometri. Giustiniani'nin
     ağzı "keskin ters üçgen delik" gibi açılıyor.
   - **O/U yuvarlaklığı okunmuyor.** Köşe içe ötelemesi artık ağız genişliğine oranlı (eski sabit 0,26 ipd dar ağızlarda
     köşeleri ortada birleştirip O'yu noktaya çeviriyordu). Ama yalnız iki köşe kemiğiyle dudak "yuvarlak ve öne"
     biçimini almıyor; bıyık da üst dudağı örtüyor. Bunun için dudak halkası (üst/alt dudak orta kemikleri ya da
     blend shape) gerekiyor. Bu, yeni geometri ve yeni yüz aracı turu demek.
   - **Tolga:** dinlenmede de aralık duran kama biçimli bir yarık var ve sesle az değişiyor. Tolga'nın G31 cebi
     dinlenmede görünür; bu turda düzeltilmedi.
   - **Fatih:** diş bandı ayrık dişler gösteriyor (önizleme `kare/fatih_dis_bandi_onizleme.png`). Ama uzaktan hâlâ
     "çubuk" okunuyor; köşelerinde turuncu iç-deri üçgenleri var.
2. **m/b/p karelerinde açık ağız (incelemeciler):** çizelgenin KAPALI aralıkları ölçüde tam kapanıyor (oynatıcı %100;
   çekimlerde 31/34). Şeridin altındaki harf ise hizalamanın harf sınırlarından geliyor ve kısa m/b/p'de kare ile
   harf 1 kare kayabiliyor. Bazı A karelerinde ağız kapalı görünüyor. Kökü aynı: hizalama doğruluğu (%82,5 ≤ 80 ms).
3. **Hizalama %90 ≤ 80 ms KALDI (%82,5, değişmedi).** İkincil madde; bu turda çizelgeler yeniden üretilmedi. Sapan
   satırları inceledim: D24_T_TAKE_KID (fısıltı: araç ikinci "gel"i 0,86 s'ye koyuyor, el işareti 0,47 s) ve
   D7_EMP_FORM (araç satır boyunca giderek geç kalıyor). Hangisinin doğru olduğu ses dinlenmeden kesinleşmiyor.
   Modeli yeniden eğitmek bu turun süresine sığmadı.
4. **Ses–ağız ilintisi 2 çekimde 0,6 altında:** İmparator yakın 0,596 (G33 0,637), Giustiniani oyun 0,568
   (G33 0,592). İkisi de uzun, duraklı satırlar. Doğrusal çene eğrisi (kök eğri kalktı) düşük zarflı anlarda daha az
   açıyor.
5. **Çekim eksikleri:** Theodoros'un iki sahnesinde de yakın kare kullanılamadı: 10a'da kamera bir nesnenin içine
   giriyor, 23'te seçenek menüsü ağzın üstünde (`video/sonra/theodoros_*.mp4` var, şerit yok). Fatih'in ve Tolga'nın oyun
   kamerası çekimleri kullanılamıyor: Fatih ≈ 20 m uzakta ve seçenek menüsü önünde, Tolga sırtını dönük (G33'te de
   böyleydi). İmparator 12b oyun kamerası yazılım çiziciyle saatlerce sürdü, çekilmedi (G33'te de zaman aşımı).
   Önce şeritleri G33'ün son çekimlerinden (`video/once/`, aynı ağız kodu), yeni ve büyük kırpımla
   (`kare/once_yeni_kirpim/`).
6. **YUZTASMA 57 piksel (0 değil):** arkeolog_3024 dinlenme 14 ve rehber_2187b dinlenme 5 (G33'ten beri, köşesiz).
   Gerisi rehber_2187, s1977_erkek, vezir2 gibi modellerde küçük ünsüz açıklığında diş bandının dudak çokgeninden
   1–6 piksel taşması (yalnız çene; köşe sınırıyla inmiyor).
7. **halil2:** ağız yüze taşındı. Eski G31 kesiğinin sarıkta küçük açık kıymıkları kalıyor
   (`kare/halil2_sarik_once_sonra.png`).
8. **YUZPERF yüz başına ≈ +%50:** ağırlıklar her karede değiştiği için kemik yazımı daha sık (8 bölümde ölçüldü,
   `test/bolum.log`). Kare süresinin %1'inin altında.
9. **Kural notu:** bir kez `kill` sırasında desen kendi kabuğumu da durdurdu (zararsız). G33'ün bıraktığı geçici
   `.gdignore` yöntemini içe aktarmayı bölmek için `assets/models/g/{kadro,seri,ev3,esya}` üzerinde kullandım,
   sonra sildim. Hiçbiri kaydedilmedi.

## Dosyalar

- Kod: `scripts/npc/lip_sync.gd` (POZ, statik_poz, zarf), `scripts/npc/g_deri_yuz.gd` (cene_a, kose_g, yuvarlak_k,
  agiz_ic: tek doku noktası, dudak iç yüzü normal + renk, diş bandı), `scripts/npc/g_deri_yuz_veri.gd` (üretildi).
- Araçlar: `tools/agiz/aciklik.py`, `cene_a.py`, `statik_poz.py` (+ `.json`), `turuncu.py`, `kose_sinir.py` (kose_g),
  `tools/yuz/yuzsuz.py` (yeni), `tools/yuz/veri.py`, `sayfa.py`, `tasma_denetim.py`, `olcu.json`.
- GLB: `assets/models/g/kadro/halil2.glb` (yüzsüz kaynaktan elle nirengiyle yeniden yüz).
- Testler: `tests/_agiz33/birim.gd` (statik poz = JSON), `tests/_agiz33b/` (cek.sh, dinamik, ic_denetim, bolum.sh).

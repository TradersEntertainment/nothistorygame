# G33 ağız — rapor

Dal `wip/agiz33` (taban `wip/aa27fix` a3d6cd17). Ayrıntı: `durum.md`; kanıt: `test/`, `kare/`, `video/`.

**Özet (dürüst):** zamanlama, kapanma, ses–ağız ilintisi ve kapsam ölçütleri büyük ölçüde geçti. **Görsel kapı (iki bağımsız
incelemeci, her şerit ≥ 8) GEÇMEDİ:** son turda puanlar 2–6. Sonra ile önce arasındaki fark ölçüde net (ilinti
0,37–0,72 → 0,59–0,85, m/b/p kapanması 0–1/3 → çoğu tam). Görüntüde ise ağız küçük açılıyor, O/U yuvarlaklığı bıyık
altında görünmüyor ve bazı modellerin kendi dudak dokusu ışıkta "parlayan iç" gibi okunuyor. Aşağıda "Hâlâ kötü olan"
bölümü sahibin kararını bekleyen çelişkiyi (çene sınırı) ayrıca yazıyor.

## Ölçüt tablosu

| Ölçüt | Hedef | Sonuç | Durum |
|---|---|---|---|
| Hizalama ortanca (40 satır, 491 hece) | ≤ 40 ms | 22,5 ms | GEÇTİ |
| Hecelerin %90'ı | ≤ 80 ms | %82,5 ≤ 80 ms (p90 122,5 ms) | **KALDI** |
| m/b/p ±50 ms kapalı (hizalama) | ≥ %90 | %91,8 (90/98) | GEÇTİ |
| m/b/p kapalı (oynatıcı, tüm çizelgeler) | — | tr %100 (28285/28287), en %100 | GEÇTİ |
| Sessizlik ≥ 150 ms'de ağız kapalı (tüm çizelgeler) | kapalı | tr %95,6, en %97,2 | büyük ölçüde |
| Ses–ağız ilintisi, gecikme ≤ 1 kare | ≥ 0,6 | 11 çekimin 10'u 0,64–0,85 (Fatih yeniden çekim 0,70); Giustiniani oyun 0,59 | 10/11 |
| Vizem yükleme / bellek | ölç | tr 27,4 ms / 2,9 MB, en 31,8 ms / 3,1 MB; poz 6 µs | ölçüldü |
| YUZPERF bölüm 26 | ölç | taban 250,8 → sonra 285,4 µs/kare (≈5,5 yüz/kare) | ölçüldü (+14 %) |
| YUZTASMA (vizem pozları) | 0 | 84 → **58 piksel** | **KALDI** |
| PARSECHECK | PASS | PASS (397 betik) | GEÇTİ |
| YUZTEST | PASS | PASS (158 model, 156 yüzlü) | GEÇTİ |
| Yüzlü bölümler GDERI=1 (1, 3, 9, 10a, 12, 12b, 13, 20, 26, 31o, 43o) | PASS, denetim 0 | hepsi AUTOTEST PASS, kesin denetim 0 | GEÇTİ |
| Görsel kapı (2 incelemeci, her şerit ≥ 8) | ≥ 8 | 2–6 | **KALDI** |

Ses–ağız ölçümleri (`tests/_agiz33/olc.py`, `test/olc_A.txt`, `test/olc_B.txt`):

| Çekim | Sonra ilinti (gecikme) | Sonra m/b/p | Önce ilinti | Önce m/b/p |
|---|---|---|---|---|
| Nihat yakın / oyun | 0,815 (+1) / 0,788 (+1) | 3/3 / 2/3 | 0,708 / 0,638 | 1/3 |
| Hikmet yakın / oyun | 0,846 (+1) / 0,842 (+1) | 3/3 / 3/3 | 0,445 / 0,372 | 1/3 |
| Tolga yakın / oyun | 0,803 (+1) / 0,835 (+1) | 2/2 / 2/2 | 0,716 (−1) / 0,669 (−1) | 0/2 |
| Fatih yakın (yeniden çekim) | 0,700 (+1) | 4/4 | — | — |
| İmparator yakın / oyun | 0,637 (+1) / 0,703 (+1) | 6/6 / 6/6 | — | — |
| Giustiniani yakın / oyun | 0,729 (+1) / 0,592 (0) | 0/3 / 3/3 | — | — |

## Model tablosu (kapsam)

156 yüzlü modelin hepsi vizem oynatıcıyla konuşur (`g_deri_yuz.gd`, model başına köşe çarpanı `tools/yuz/olcu.json` →
`g_deri_yuz_veri.gd`). Yüzsüz 2 model (aksemseddin, robot_stajyer) konuşmaz: önceki gibi.

| kose_o (yuvarlak) | kose_e (geniş) | Model sayısı | Örnek |
|---|---|---|---|
| 1,0 | 1,0 | 130 | fatih, hikmet, tolga2, giustiniani2, osm_ulema, vezir2 |
| 1,0 | 0,0–0,8 | 10 | nihat2 (e 0,6) |
| 0,8 | 0,3–1,0 | 7 | s1977_kadin (e 0,3), cemil, ceneviz_asker, ceneviz_tuccar, diyojen, niko2, roma_lejyoner |
| 0,6 | 1,0 | 4 | arkeolog_3024, cavus, halil2, s1977_erkek |
| 0,45 | 0,8–1,0 | 2 | deniz, asker_yeniceri_mavi |
| 0,3 | 1,0 | 3 | baltaoglu, biz_saray_1, rehber_2187b (O neredeyse yok) |

Kalan YUZTASMA (58 piksel, hepsi köşe hareketi olmadan da var: dinlenme/köşesiz geometri):
arkeolog_3024 KAPALI 14 · s1977_kadin ACIK+gülümse 14 · rehber_2187 (U 2, I 1, DIS 4, F 5) · rehber_2187b (F 1,
KAPALI 5) · ismail_hamza DIS 4 · tuccar gülümse 2 · nihat2 gülümse 1 · hacli_sovalye gülümse 1 · bizans_pecheli F 1 ·
s1977_erkek F 2 · tolga_pijama DIS 1.

## İnceleme puanları (a ses–şekil / b açılıp kapanma / c iç–dudak; iki bağımsız, kör incelemeci)

| Tur | Şerit | İncelemeci A | İncelemeci B |
|---|---|---|---|
| 1 | Nihat taban | 3/3/4 | 4/3/5 |
| 1 | Nihat sonra | 5/6/5 | 5/6/5 |
| 1 | Hikmet taban | 6/5/6 | 5/4/5 |
| 1 | Hikmet sonra | 4/4/7 | 3/3/4 |
| 2 | Nihat sonra | 4/4/5 | 3/3/5 |
| 2 | Hikmet sonra | 4/5/6 | 5/5/6 |
| son | Nihat yakın | 4/5/4 | 4/5/5 |
| son | Nihat oyun | 5/6/6 | 4/5/6 |
| son | Hikmet yakın | 3/4/4 | 4/4/4 |
| son | Hikmet oyun | 5/6/6 | 5/5/6 |
| son | Tolga yakın | 3/3/4 | 3/3/4 |
| son | Fatih yakın | 3/4/2 | 3/4/3 |
| son | İmparator yakın | 3/3/2 | 2/3/2 |
| son | Giustiniani yakın | 2/3/2 | 3/4/2 |
| son | Giustiniani oyun | 4/4/4 | 3/3/3 |

Son tur ortak eleştiriler: (1) açıklık çok küçük, ünlüler (O/U ↔ E/I) ayırt edilmiyor; (2) İmparator ve
Giustiniani'de "turuncu parlayan iç", Fatih'te "gri düz diş çubuğu"; (3) bazı m/b/p karelerinde ağız açık görünüyor.
Şeritler: `kare/serit_*.jpg`; önce/sonra: `kare/once_sonra/`; videolar: `video/once/`, `video/sonra/`.

## Hâlâ kötü olan

1. **Görsel kapı geçmedi — sahibin kararı gerekiyor.** Görev "çene en çok konuşma açıklığının %60'ı" diyor. Kodda
   konuşma açıklığı `AGIZ_SINIR` = 0,8 (Tolga/Giustiniani 0,5), yani etkin tavan tam çenenin 0,48'i (0,30). Çene bu
   tavana zaten dayanıyor (Hikmet ölçüsü). İncelemecilerin hepsi "A 2–3 kat açılmalı" diyor. Tavanı gevşetmek ölçüt
   gevşetme sayılacağı için yapılmadı. Taban çekimlerinde (ör. Fatih) ağız çok daha geniş açılıyor ve daha canlı
   görünüyor, ama zamanlama yanlış ve iç kara leke.
2. **"Turuncu parlak iç" ağız içi değil.** Yakın karelerde (`kare/once_sonra/serit_imparator_yakin.jpg`,
   `…giustiniani_yakin.jpg`) aynı turuncu şerit/V tabanda da var ve duraklarda da duruyor: modelin alt dudak/çene
   dokusu, gün batımı/meşale ışığında. Model dokusu bu görevin dosyaları dışında (yalnız yüzlü GLB araç çıktısı) ve
   değiştirilmedi. İncelemeciler bunu iç sanıyor; puanı en çok düşüren etken bu.
3. **O/U yuvarlaklığı bıyık altında görünmüyor.** Oyun agiz_o 0,8 uyguluyor, ama köşeler bıyık altında. 3 modelde O
   çarpanı 0,3'e inmek zorunda kaldı (taşma).
4. **Fatih'in diş bandı** düz gri bir çubuk gibi okunuyor (modelin diş bandı dokusu).
5. **Hizalama %90 ≤ 80 ms ölçütü KALDI** (%82,5). Sapanlar: fısıltı ve yankılı satırlar.
6. **YUZTASMA 58 piksel, 0 değil.** Kalanlar köşe hareketinden bağımsız (dinlenme/köşesiz geometri).
7. **Çekim eksikleri.** Tolga'nın oyun kamerası sırtını gösteriyor (şerit yok). Taban İmparator oyun çekimi zaman aşımı
   verdi; sonra çekiminde de seçenek menüsü yüzü kapatıyor. Giustiniani oyun çekiminin ilk yarısında başka kişiler
   yüzü kapatıyor. Fatih oyun çekimi iki kez de boş (konum −1, çene 0): Fatih bu açıda ≈ 20 m uzakta, birkaç piksel boyunda; yüz güncellemesi uzaklıkta kapanıyor, ağız zaten görünmüyor (`kare/fatih_oyun_uzak.jpg`). Hata değil, ama oyun kamerası şeridi yok.
8. **Var olan, bana ait olmayan hata.** Her bölümde `props.gd:812` "instantiate on null" (bu konteynerde
   `.godot/imported` içinde eksik GLB'ler); taban kayıtlarında da var.
9. **Kural ihlali (önceki oturum, bildiriyorum).** Taban kopyası `taban_oyun` kurulurken `rm -rf $T/assets` (hedefte kabuk
   değişkeni) çalıştırıldı. Zarar yok (geçici dizin), ama kural dışıydı.
10. **Figüranlar.** vezir2 (2 kişi) 12 s boyunca hiç kıpırdamadı ("ya da hiç" izinli). osm_ulema bir kez küçük
    kıpırtı yaptı. Konuşan gibi çırpma yok.

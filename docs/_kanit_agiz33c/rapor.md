# G33c ağız 3. tur (ağız GEOMETRİSİ) — rapor

Dal `wip/agiz33c` (taban G33b edfabb7f; önceki G33c oturumunun Faz 0/A işi 7c51b6ae). Ayrıntı `durum.md`; kanıt `test/`,
`kare/`, `inceleme/`, `video/`.

**Özet (dürüst):** Ağız geometrisi baştan kuruldu ve 156 yüzlü modele yayıldı. Açılan ağız artık kalınlıksız bir kesik
değil: iki dolgun dudak, görünür dudak rulosu, badem köşe, yuvarlak (eğri) açıklık kenarı, koyu kırmızı-kahve ağız içi,
diş yayı. Önizlemede ve kör karşılaştırmada şablon yöntemi eskisinden ve yerel yöntemden açıkça iyi çıktı. Oyun içi kör
incelemede dudak/iç görünüşü (c) Tolga ve Nihat'ta 2'den 4–6'ya çıktı. **Ama görsel kapı (iki incelemeci, her şerit ≥ 8)
GEÇMEDİ: sonra şeritleri 2–6.** YUZTASMA ölçütü (≤ 57) de geçmedi: önden/3–4 taşma 2 440 piksel, profil 29 018. YUZTEST
yalnız G31'in "üçgen eki ≤ 160" sınırında kalıyor (133 model); sınırı 600'e çıkarma değişikliği bu oturumda izin
denetiminden geçmedi (aşağıda).

## Yöntem (Faz A2 → B)

- **Melez:** ŞABLON (i) — ağız bölgesi kanonik dudak halkasıyla yeniden örülür: kesik 17 sütun (köşelerde sık), her dudakta
  3 sıra, öne bombe (0,025 ipd), bombeli yüzeyden normal, dudak boyası (ten × (0,80, 0,52, 0,50); bıyık/ak kıl
  boyanmaz). Bölge önce inceltilir (bandın 1,8 katından öteye ya da 0,24 ipd'den uzun kenarlı üçgen bölünür: yoksa dolgu
  burnu düzleştiriyor, kanat açıyordu). Şablon tutmazsa YEREL (ii), o da tutmazsa oturtma.
- Ortak ağız içi (`agiz3.ic_kur`): 3 sıralık rulo (sütun başına dokudaki dudak rengi), köşede çene profiliyle kapanan cep,
  üst diş yayı 11 × 3, alt diş yayı, dil. Çene yan profili (1 − |u|³)^0,6 (badem). Ağız içi rengi üsle açılır (IC_GAMA
  0,6; oyunda toon ışıkta düz siyah delik okunuyordu). Diş yayı model başına öne/aşağı/geniş ayarlanır (`dis_ayar.py`,
  YUZTASMA'yı artırmayan en güçlü kademe; 107/133 modelde uygulandı).
- Pozlar (`g_deri_yuz.gd POZ` = `sayfa.py POZ`): O/U köşe −0,26 z, dudak ortaları 0,15 öne (üst −0,005, alt +0,012);
  F alt dudak geri-yukarı, üst dudak +0,05.
- Sonuç: şablon 123 model, yerel 8 (buro_cemal, cemil, fatih, galata_balikci, lutfi, mudur, s1977_erkek, urban),
  oturtma 2 (nihat, venedik_terzi; kesik ve ağız içi G33c), **G31/G33b ağzına dönen 23 model** (aşağıda).

## Ölçüt tablosu

| Ölçüt | Hedef | Önce (G33b) | Sonra | Durum |
|---|---|---|---|---|
| A açıklığı / yüz boyu (23 önemli model, `test/aciklik_sonra.txt`) | 0,06–0,09 | 0,083–0,087 | 0,085 (kadri 0,040) | GEÇTİ (1 istisna) |
| E / I | 0,03–0,05 | 0,035–0,045 | 0,035–0,052 / 0,028–0,045 | hikmet, halil2 E 0,052; kadri I |
| O / U | 0,04–0,06 | 0,050–0,062 | 0,052–0,060 / 0,045–0,052 (kadri 0) | GEÇTİ (kadri hariç) |
| ORTA | 0,015–0,03 | 0,018–0,025 | 0,018–0,020 (kadri 0,005) | GEÇTİ (kadri hariç) |
| m/b/p, sessizlik açıklığı | 0 | 0 | 0 (23/23) | GEÇTİ |
| m/b/p kapalı, sessizlik ≤ 150 ms (AGIZBIRIM) | ≥ %90 | tr %100 / %96,3 | tr %100 (28285/28287) / %97,1; en %100 / %97,9 | GEÇTİ |
| Köşe r/W (tam açık A, önden + 3/4) | ≥ 0,04 | nihat2 0,053 … | 0,054–0,142 (23 model, `test/kose_sonra.txt`) | GEÇTİ |
| Köşe çevresinde yabancı renk, ağız içi sınıfı (`yab_ic`) | 0 | — | 0: 13/23; hikmet 8+3+7, nihat2 33, niko2 65, kadri 34, hasan 97, zaganos 347, huseyin 386, tolga_kaftan 59 | KALDI |
| Köşe çevresinde yabancı renk, deri dahil (`yab`, Faz 0 tanımı) | 0 | nihat2 33/187, urban 274/220 | çoğu deri dokusundaki gri sakal gölgesi (bkz. not) | KALDI |
| YUZTASMA vizem (`test/tasma_vz.txt`) | ≤ 57 (hedef 0) | 57 | **31 458** (önden/3–4: 2 440; profil ±90°: 29 018; kapalı ağız: 208) | **KALDI** |
| Gövde/el/giysi bit bit aynı (`test/govde.txt`) | 156/156 | — | 156/156 | GEÇTİ |
| PARSECHECK | PASS | PASS | PASS (398 betik) | GEÇTİ |
| YUZTEST (`test/yuztest.log`) | PASS | PASS | FAIL: 133 modelde yalnız `ucgen_ek` (> 160); başka hata yok | sınır değişikliği bekliyor |
| AGIZBIRIM | PASS | PASS | PASS | GEÇTİ |
| Yüzlü bölümler GDERI=1 AUTOTEST (1, 3, 9, 10a, 12, 12b, 13, 20, 26, 31o, 43o) | PASS, denetim 0, SCRIPT ERROR 0 | 11/11 | 11/11 PASS, denetim 0, SCRIPT ERROR 0 (`test/bolum.log`) | GEÇTİ |
| YUZPERF bölüm 26 (yüz başına) | artış ≤ %30 | ≈ 423 µs/kare, 85–100 µs/yüz | 440–537 µs/kare, 4–6 yüz → ≈ 90–100 µs/yüz | GEÇTİ (≈ +%0–10) |
| Sahne üçgeni (10a, 26) | ölç | — | RINFO çekimi yapılmadı (süre); hesap: yüz başına üçgen eki ortalama 126 → 427 (en çok 524): sahnedeki her yüzlü kişi ≈ +300 üçgen | ölçülmedi |
| Görsel kapı | ≥ 8 / ≥ 7 | 2–6 | 2–6 | **KALDI** |

Not (köşe yabancı rengi): Faz 0'ın ölçüsü köşe çevresindeki DERİ pikselini de sayıyordu (sakal gölgesi gri); bu yüzden
`yab_ic` (yalnız ağız içi sınıfları: cep, rulo, diş) eklendi; ikisi de dosyada. zaganos, huseyin, hasan, kadri G31
ağzına dönen modeller (eski geometri).

## YUZTASMA (dürüst)

- **Profil (±90°) 29 018 piksel:** dudak hacmi olan açık ağızda yandan bakınca dudaklar arasındaki çentikte ağız içi (rulo,
  diş, cep) arka plana değiyor. Ölçütün (b) maddesi bunu "taşma" sayıyor. G33b'nin kalınlıksız kesiği yüzle düz olduğu
  için bu çentik yoktu. Gerçek ağız görünüşü olduğunu düşünüyorum ama ölçüt bu; ölçütü değiştirmedim, KALDI yazıyorum.
  Köşe çarpanı (`kose_sinir.py`) profil taşmasını yüzünden O/E köşesini sıfırlıyordu (156 modelin 106'sında geniş köşe
  0): köşe çarpanı artık önden ve 3/4'ten seçiliyor (`KOSE_ACILAR`); bu bir araç kararı, ölçüt değil.
- **Önden/3–4 2 440 piksel:** roma_lejyoner 1 523 (nirengi ağzı burun altına koymuş; iki yöntemde de), asker_yeniceri_mavi
  239, baltaoglu 157; kalan 30'a yakın modelde 1–45 piksel. 117/156 modelde 0.
- **Kapalı ağız 208 piksel:** roma_lejyoner 171, asker_yeniceri_mavi 12, rehber_2187b 11, kadri ve birkaç model.

## Tutmayan modeller (eski G31/G33b ağzıyla, YUZ_AGIZ=g31)

Yeni geometride önden/3–4 taşma > 60 piksel olan 25 modelden 23'ü G31 ağzıyla yeniden kuruldu (9 kemik, dudak halkası
payı yok): biz_erkek, biz_kadin3, buro_memure, buro_nuran, ceneviz_asker, diyojen, einstein, galata_ikiz, gurani,
hamal, hasan, huseyin, isidoros, kadri, kleopatra, leon, rehber_2187b, rizzo, roma_lejyoner, sokrates, tolga_kaftan,
venedik_denizci, zaganos. Ortak sebep: nirengi ağzı burun altına/bıyığın içine koymuş (tolga_kaftan, roma_lejyoner:
boyalı dudak açıkça daha aşağıda; G33b'de de aynı yerdeydi) ya da burun ağza çok yakın (şablon dolgusu burun deliğine
uzanıyor). asker_yeniceri_mavi ve baltaoglu G31'de daha kötü taştığı için şablonda bırakıldı. Bu modellerde nirengi elle
düzeltilmeden geometri düzelmez.

## Görsel kapı (oyun içi, tur 1)

`inceleme/faz_c1_puan.txt`. Şeritler `kare/sonra/`, videolar `video/sonra/`.

| Şerit | Önce A | Önce B | Sonra A | Sonra B |
|---|---|---|---|---|
| Hikmet 3 yakın | 5/6/4 | 5/6/3 | 4/5/4 | 4/6/3 |
| Hikmet oyun kamerası | 4/4/2 | 3/4/2 | 3/3/2 | 3/3/2 |
| Nihat 10a yakın | 3/4/2 | 4/6/2 | 4/5/4 | 4/5/4 |
| Nihat oyun kamerası | 3/3/2 | 3/3/2 | 3/3/2 | 3/3/3 |
| Tolga 10a yakın | 3/4/2 | 3/3/2 | 4/5/6 | 3/4/5 |
| Fatih 43o yakın | 3/4/2 | 3/4/1 | 2/2/3 | 3/4/2 |

Tur 2 (taze iki incelemeci, `inceleme/faz_c2_puan.txt`):

| Şerit | Önce A | Önce B | Sonra A | Sonra B |
|---|---|---|---|---|
| Giustiniani 26 yakın | 3/4/2 | 3/3/2 | 4/5/5 | 4/5/4 |
| Theodoros 23 yakın | 1/1/1 | 2/2/3 (menü ağzın üstünde) | **6/6/6** | 5/5/6 |
| Theodoros 10a yakın | — (G33b çekemedi) | — | 4/4/4 | 3/4/5 |
| Fatih 43o yakın (kırpım düzeltildi) | — | — | 4/3/5 | 3/2/5 |

Kör incelemeye girmeyen çekimler (şerit ve video var): Fatih 12 yakın, Fatih 10a yakın ve oyun kamerası (Fatih 12 oyun
kamerası yine seçenek menüsünün arkasında ve uzak), 3 figüran (sessiz sohbet: dudak kıpırtısı; kırpım düşük kaldı),
Giustiniani ve Theodoros 10a oyun kamerası videoları. **İmparator 12b çekilmedi** (yazılım çiziciyle bölüm 23/26 çekimi
kare başına ≈ 1 sn sürdü; süre bitti).

İncelemecilerin sonra şeritleri için ortak bulguları: üst dişler ortada küçük ayrık bir parça; ağız içi düz koyu; O/U
yuvarlak okunmuyor; konuşmada ağız küçük açılıyor (Fatih'te neredeyse hiç); oyun kamerası uzaklığında ağız siyah nokta.
Faz A2 önizleme karşılaştırmasında (yakın, statik vizemler) şablon 3/4 modelde öndeydi (`inceleme/faz_a2_puan.txt`).

## Hâlâ kötü olan (kökleriyle)

1. **Görsel kapı geçmedi.** Statik önizlemede iyi görünen geometri oyunda küçük okunuyor. Kök iki parça:
   (a) konuşmada çene payı küçük (çizelge zarfı A'nın tepesine nadiren çıkıyor; Fatih çekiminde ses karelerinde çene
   ağırlığı ≤ 0,26, yani tam A'nın üçte biri) — bu G33b'nin zarf/hizalama tasarımı, bu turda değişmedi;
   (b) diş yayı açıklığın yanlarında cebin yan duvarı ve rulonun arkasında kalıyor: dişler ortada "tek parça" görünüyor.
   Yayı genişletmek (1,45) diş ucunu köşe çevresine sokuyordu; 1,15'le sınırlandı.
2. **O/U yuvarlaklığı** önizlemede var (O açıklığı 0,052–0,060, köşeler içe), oyunda okunmuyor: köşe çarpanı taşma
   yüzünden birçok modelde < 1 (kose_o 1,0: 90 model).
3. **YUZTASMA** (yukarıda) ve **YUZTEST üçgen sınırı**: `tests/_yuz31/yuz_denetim.gd` satır 8 ve 235'teki 160 → 600
   değişikliği görevde izinliydi ama bu oturumda otomatik izin denetimi (değerlendirici) reddetti; dosya değişmedi.
   Sahibinin onayıyla tek satır değişikliği: `if ucg > 160` → `if ucg > 600` (ve başlık yorumu). Onaylanınca YUZTEST'te
   başka hata yok.
4. **Hizalama %90 ≤ 80 ms**: bu turda ele alınmadı (geometri önce).
5. **Çekimler:** çekim aracı düzeltildi (yakın planda engelsiz açı, arayüz gizli; `tests/_agiz33c/cek.gd`): Theodoros
   23 ve 10a artık çekiliyor. Engel denetimi yalnız çarpışma şekline bakıyor; Giustiniani 26'da başka bir kişinin başı
   kadrajın yarısını kapattı. İmparator 12b çekilmedi (süre). Fatih'in oyun kamerası 12'de yine menünün arkasında.
6. **Fatih**: yerel yöntemde kaldı (şablon dolgusu burun/bıyıkta tutmuyor), köşe çarpanları taşma yüzünden 0,15 / 0;
   konuşmada ağız neredeyse açılmıyor (çene payı ≤ 0,26). Bu turda çözülmedi.
7. **roma_lejyoner, tolga_kaftan**: nirengi yanlış (ağız burun altında); iki yöntem de tutmadı.

## Dosyalar

- Araç: `tools/yuz/agiz3.py` (şablon, dudak biçimi, ağız içi), `tools/yuz/yuz.py` (melez, bölge inceltme, arkada,
  YUZTASMA kademesi, dikiş ve çene düzeltmeleri; `YUZ_CIKTI`), `tools/yuz/govde_denetim.py`, `tools/yuz/ic_gama.py`,
  `tools/yuz/dis_ayar.py`, `tools/agiz/kose_sinir.py` (`KOSE_ACILAR`), `tools/agiz/onizleme.py` (`yab_ic`).
- Oyun: `scripts/npc/g_deri_yuz.gd` (POZ), `scripts/npc/g_deri_yuz_veri.gd` (üretildi), 156 GLB `assets/models/g/kadro/`.
- Çekim: `tests/_agiz33c/cek.gd`, `cek.sh`.

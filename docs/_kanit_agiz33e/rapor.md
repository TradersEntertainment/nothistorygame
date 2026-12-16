# G33e konuşan ağız 5. tur: rapor

Dal `wip/agiz33e` (taban `15c4053a` = G33d sonu). Ayrıntı `durum.md`; kanıt `test/`, `inceleme/`, `video/sonra/`.

**Özet (dürüst): görsel kapı GEÇMEDİ.** Fatih 43o'da "Edepli" içindeki kök (hizalayıcının yuttuğu ünlü) çizelge
tarafında genel bir kuralla düzeltildi; ağız içi rengi 133 modelde sınırlı doygunlukla derinliğe göre koyulaşan renge
çekildi (İmparator/Giustiniani'nin "parlak kırmızı diski" artık yok: c 3–4 → 5); sohbet eden figüran görünür konuşuyor
(b 3 → 5–6); uzak kamera için malzemede uzaklıkla artan ağız kontrastı var; Tolga2'nin dinlenme U'su köşe düzeltmesiyle
azaldı. Kör incelemede sonra şeritleri önceye göre çoğunlukla aynı ya da 1 puan iyi, ama hiçbir şerit üç ölçütte de iki
inceleyiciden ≥ 7 almadı. Uzak oyun kamerası (yüz 15–30 piksel) 2–3'te kaldı. Diş yayı (23 model), YUZTASMA ≤ 57 ve
nirengisi yanlış modellerin yeniden kurulması (roma_lejyoner, tolga_kaftan, G31 ağızlı 23 model) bu turda YAPILMADI.

## Ölçüt tablosu

| Ölçüt | Hedef | G33d sonu | G33e | Durum |
|---|---|---|---|---|
| PARSECHECK | PASS | PASS (398) | PASS (398) | GEÇTİ |
| YUZTEST (156, üçgen ≤ 600) | PASS | PASS | PASS hata=0 (`test/yuztest.log`) | GEÇTİ |
| AGIZBIRIM (statik_poz.json = oyun) | PASS | PASS | PASS, en_fark 0,0000 | GEÇTİ |
| Gövde bit denetimi | 156/156 | 156/156 | 156/156 (G33d GLB'lerine göre, `test/govde_faz_a.txt`) | GEÇTİ |
| Yüzlü bölümler GDERI=1 AUTOTEST | 11/11, denetim 0, SCRIPT ERROR 0 | 11/11 | 11/11 PASS, denetim 0, SCRIPT ERROR 0 (`test/bolum.log`) | GEÇTİ |
| YUZPERF (yüz başına, 26) | artış ≤ %30 | ≈ 82–99 µs/yüz | ≈ 63–73 µs/yüz | GEÇTİ |
| RINFO 10a/26 | önce\|sonra | 10a 129–394k, 26 3,26–8,42M | geometri/üçgen değişmedi (yalnız köşe rengi, UV, doku, malzeme) → aynı | ÖLÇÜLMEDİ (aynı) |
| Açıklık tablosu (yalnız alt sınır) | küçülmez | E 0,588 / I 0,505 | E 0,670 / I 0,505 (statik çene) | GEÇTİ |
| Ünlü çene ortancası (oyun) | ≥ 0,55 | 0,50–0,98 | 0,505–0,97; Theodoros 0,505, İmparator 0,531 (`test/genlik_faz_c.txt`) | 8/10 |
| a/e/o %90 | ≥ 0,85 | 0,99–1,00 | 0,975–1,00 | GEÇTİ |
| m/b/p ±50 ms kapalı | ≥ %90 | %100 | %100 (10/10 çekim) | GEÇTİ |
| Sessizlikte 150 ms kapalı | ≥ %90 | %100 (Fatih 12 4/5) | %100; Fatih 12 yakın 4/5 | GEÇTİ (1 çekim) |
| Ses–ağız ilintisi (video) | ≥ 0,6 | 0,67–0,81; Theo 0,47, İmp 0,50, F12 oyun 0,56 | 0,65–0,81; Theo 0,553, İmp 0,511, F12 oyun 0,560 | 7/10 |
| Simetri (köşe farkı ≤ %8) | | Tolga2 8,5 | Tolga2 köşe düzeltmesi (ölçülmedi: önizleme aracı oyun düzeltmesini içermiyor) | — |
| YUZTASMA vizem | ≤ 57 | 3 085 | 3 091 (önden/3–4 2 853, profil 42, kapalı 196; E çenesi +6) (`test/tasma_vz_sonra.txt`) | KALDI |
| Görsel kapı | her şerit ≥ 7 | 2–8 | 2–7 | **KALDI** |

## Puan tablosu (kör, inceleyici 7 · 8, a/b/c; `inceleme/faz_c_puan.txt`, harita `faz_c_harita.json`)

Önce = G33d sonu videoları (aynı kırpım, aynı t0, aynı şerit aracı; etiketler aynı dolgu çizelgesiyle).

| Şerit | Önce | Sonra |
|---|---|---|
| Hikmet 3 yakın | 7/7/6 · 6/7/6 | 7/7/6 · 6/7/6 |
| Hikmet 3 oyun kamerası | 3/3/3 · 3/3/3 | 3/3/3 · 3/3/3 |
| Nihat 10a | 6/7/4 · 5/6/4 | 7/7/5 · 6/7/4 |
| Fatih 43o | 5/5/4 · 5/5/5 | 6/6/3 · 6/6/5 |
| Fatih 12 oyun kamerası | 2/2/2 · 2/2/2 | 2/2/2 · 2/2/2 |
| Tolga 10a | 6/6/6 · 5/5/5 | 6/6/6 · 6/7/6 |
| Theodoros 23 | 5/6/5 · 5/6/4 | 6/7/5 · 4/6/4 |
| Giustiniani 26 | 6/6/4 · 7/7/3 | 6/6/5 · 7/7/5 |
| İmparator 12b | 6/6/4 · 4/4/3 | 6/6/5 · 4/4/5 |
| Figüran (osm_ulema, sohbet) | 6/3/5 · 6/3/4 | 5/6/4 · 4/5/3 |

Faz A ara kontrol (`inceleme/faz_a_puan.txt`): Fatih 43o 4/4/4 · 5/5/5 → 6/6/4 · 6/6/4; Fatih 12 oyun ve Hikmet oyun
değişmedi. "Doğal mı abartılı mı": "abartılı" yok; Giustiniani, İmparator, Nihat önce ve sonra "biraz abartılı".

## Yapılanlar

1. **Hizalama kökü** `tools/agiz/dolgu33e.py`: uzun (≥ 0,15 sn) ünsüz öbeği / dinlenme içindeki yüksek (≥ −11 dB) ve
   sesli (≥ 0,45) ≥ 40 ms parça yutulmuş ünlüdür → en yakın ünlünün vizemi. tr 1 561 / 5 817 satır, 2 248 parça (176 sn;
   `dolgu_tr.txt`). Fatih "Edepli" 0,67–0,72 sn artık E (önce ORTA ≤ 0,15). İngilizcede kaba yazım→ses hizalaması
   nedeniyle 4 668 satır tetikleniyordu: **İngilizce çizelge değiştirilmedi**.
2. **E/I:** vizem E çenesi 0,60 → 0,68.
3. **Fatih dudağı** `boya_sil.py kip=biyik2`: dikey gölgeli, az doygun, kenarda kıl korunan dudak; alt dudak altına gölge.
4. **Ağız içi** `tools/agiz/ic_renk33e.py` (133 G33c modeli): sonuç rengi hedefe (kızıl kahve, V 0,46 → 0,24, doygunluk
   ≤ 0,38; dil ayrı); doku noktası dişlerin nötr noktasına (uzakta mip karışmaz).
5. **Uzak kamera kontrastı** (`g_deri_yuz.gd uzak_malz/_uzak_yaz`, `g_deri.gd _malzeme` 3 satır): yüzlü model malzemesi
   aynı ayarlı ShaderMaterial; 1,3 → 3,2 m'de ağız içi × 0,42, diş × 1,25, dudak elipsi koyulaşır. Yakında aynen.
6. **Figüran sohbeti** (`g_deri_yuz.gd _sohbet`): konuşma öbekleri, hece salınımı, kişiye göre evre.
7. **Tolga2** (`KOSE_DUZELT`): dinlenme köşeleri sürekli aşağı (U düzelir).
8. **Çekim aracı** `tests/_agiz33e/cek.gd`: oyun kipinde arayüz gizli; figüran çekiminde chatting açık tutulur (oyunun
   ortam sohbeti eşsiz kişide hemen kapatıyordu).

## Hâlâ kötü olanlar (kökleriyle)

1. **Fatih (c) 3–5:** inceleyiciler ağzı "sakal üstüne yapıştırılmış koyu dikdörtgen/çıkartma" olarak görüyor: 3B ağız
   açıklığı sakal dokusunun ÖNÜNDE keskin kenarlı bir delik; kıl açıklığın kenarına binmiyor (geometri bıyık/sakal kılı
   taşımıyor), dişler küçük üst şerit, I/L'de yalnız yarık. Kök geometri: dudak rulosu düz renk, köşe keskin; sakallı
   modelde dudak kenarına kıl kartı / kenar yumuşatma (alfa) yok (tek görsel dil ve alfasız malzeme nedeniyle yapılmadı).
2. **Uzak oyun kamerası 2–3:** yüz 15–30 piksel, ağız 2–4 piksel. Kontrast terimi lekeyi koyulaştırdı ama açılıp
   kapanma piksel düzeyinde okunmuyor; kırpım küçültülemediği için (kural) daha fazla yapılamaz: kamera çerçevesi sorunu.
3. **O/U yuvarlaklığı:** iki inceleyici de O/Ü'de dudakların "öne çıkmadığını" yazdı (Hikmet, Giustiniani "büyük yuvarlak
   delik"). Kök: agiz_o pozunda dudak ortaları 0,17 ipd öne, ama köşe çarpanı (kose_o) YUZTASMA yüzünden çoğu modelde < 1.
4. **Dişler 23 modelde ortada küçük blok, YUZTASMA, nirengi:** yapılmadı (süre). Kökler G33d raporunda aynen geçerli.
5. **Theodoros / İmparator ilintisi 0,51–0,55:** satırlar i/ı/ü ağırlıklı ve kısık bölümlü; İmparator'da ünlü p25 0,21.
6. **Figüran:** osm_ulema'da sağ ağız köşesinde beyaz nokta (önce de var: tek diş köşesi dudak dışında); sohbet "sürekli
   çok açık" bulundu (SOHBET_CENE 0,35–0,75 biraz büyük).
7. **Yeni malzeme:** ShaderMaterial BaseMaterial3D ayarlarını elle kopyalar; malzemede saydamlık/normal doku vb. varsa
   (kadroda yok) eski malzeme kalır. Oyun çıkışında 1 shader sızıntı uyarısı (statik önbellek).

## Değişen GLB listesi (birleştirmede ana dalın theodoros yen dokusu yeniden uygulanmalı)

`assets/models/g/kadro/` altında 133 G33c modeli (yalnız ağız içi köşe rengi ve UV, `extras.g33e_ic`): `test/icrenk.txt`
satırlarındaki modeller (theodoros dahil). Ayrıca `fatih.glb` dokusu (biyik2). Geometri, ağırlık, üçgen değişmedi.

## Değişen dosyalar

`scripts/npc/g_deri_yuz.gd`, `scripts/npc/g_deri.gd` (yalnız `_malzeme` yüz malzemesi), `scripts/npc/lip_sync.gd` (E),
`assets/audio/voice/vizem_tr.res`, `tools/agiz/dolgu33e.py`, `ic_renk33e.py` (yeni), `boya_sil.py`, `statik_poz.json`,
`tests/_agiz33e/*` (yeni), `tests/_agiz33/serit.py` (etiketlerde dolgu).

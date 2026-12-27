# G33d konuşan ağız 4. tur (oyunda okunan konuşma): rapor

Dal `wip/agiz33d` (taban dd549464 = G33c sonu + YUZTEST üçgen eki sınırı 600; Faz 0/A fe5b623c; G33d-2 oturumu Faz B/C).
Ayrıntı `durum.md`; kanıt `test/`, `inceleme/`, `video/`, `kare/`.

**Özet (dürüst):** Ağız artık oyunda görünür açılıp kapanıyor. Açıklık stilize düzeye çıktı (A ≈ 0,125, O ≈ 0,10 yüz boyu),
alt dudak çeneyle iniyor, dişler 133 modelde yay hâlinde, dokuya boyalı sırıtma 17 modelde silindi, sakallılarda dudak
sakaldan ayrılıyor, Tolga'nın satır duygusundan gelen tek yanlı sırıtma konuşurken kısılıyor. Kör incelemede açılıp
kapanma (a/b) yakın şeritlerin çoğunda 7–8'e çıktı: Hikmet 7/7/6 · 8/8/7 (en iyi), Theodoros 7/8/5 · 7/8/4,
Giustiniani 4/5/4 → 7/7/4, İmparator 4/4/3 → 7/6/3. **Ama görsel kapı (her şerit iki inceleyiciden ≥ 7) GEÇMEDİ.**
(c) ağız içi/diş/dudak görünüşü 3–6'da kaldı. Uzak oyun kamerasında ağız hâlâ okunmuyor (2–3). Fatih yakın 6/5/4 ·
7/6/5'te kaldı (ara kontrolde de 6 olmadı).

## Ölçüt tablosu

| Ölçüt | Hedef | Önce (G33c) | Sonra (G33d) | Durum |
|---|---|---|---|---|
| Açıklık tablosu (EK 1: yalnız ALT sınır) | küçülmez; stilize A ≤ 0,13 | A 0,085, E ≤ 0,05, O 0,05–0,06 | A 0,110–0,125, E 0,070–0,080, I 0,062–0,072, O 0,087–0,107, U 0,065–0,083 (7 model, önizleme) | GEÇTİ |
| Ünlü çene ortancası (oyun) | ≥ 0,55 | 0,32–0,60 | 0,50–0,98 (Theodoros 0,504, İmparator 0,505) | 8/10 çekim |
| a/e/o %90 | ≥ 0,85 | 0,72–1,00 | 0,99–1,00 | GEÇTİ |
| m/b/p ±50 ms kapalı | ≥ %90 | %100 | %100 (çekimler), tr %100 (28287/28287, AGIZBIRIM) | GEÇTİ |
| Sessizlikte 150 ms kapalı | ≥ %90 | — | çekimlerde %100 (Fatih 12 yakın 4/5); AGIZBIRIM tr %99,1, en %98,9 | GEÇTİ (1 çekim) |
| Ses–ağız ilintisi | ≥ 0,6 | 0,57–0,84 | 0,67–0,81; Theodoros 0,47, İmparator 0,50, Fatih 12 oyun 0,56 | 7/10 |
| Simetri köşe farkı (önden) | ≤ %8 | Theodoros 9,0 | Fatih 1,2, Hikmet 1,6, Nihat2 3,6, Giustiniani2 1,5, İmparator 4,2, Theodoros 7,8, Tolga2 8,5 | 6/7 |
| Dişler orta %60'ta | ≥ %60 | 0,51–0,80 | 0,59–1,00 (Fatih 0,59) | ≈ GEÇTİ |
| Köşe r/W, AGIZBIRIM | G33c gerilemez | PASS | AGIZBIRIM PASS (`test/agizbirim.log`) | GEÇTİ |
| YUZTASMA vizem, yeni tanım | ≤ 57 (hedef 0) | 2 491 (önden/3–4 2 247, profil 48, kapalı 196) | 3 085 (önden/3–4 2 855, profil 34, kapalı 196); eski tanım 37 052 | **KALDI** |
| PARSECHECK | PASS | PASS | PASS (398) | GEÇTİ |
| YUZTEST (156, üçgen ≤ 600) | PASS | FAIL (üçgen 160) | **PASS hata=0** | GEÇTİ |
| Gövde bit denetimi | 156/156 | 156/156 | 156/156 (`test/govde.txt`) | GEÇTİ |
| Yüzlü bölümler GDERI=1 AUTOTEST | 11/11, denetim 0, SCRIPT ERROR 0 | 11/11 | 11/11 PASS, denetim 0, SCRIPT ERROR 0 (`test/bolum.log`) | GEÇTİ |
| YUZPERF (yüz başına) | artış ≤ %30 | 26: 460–680 µs / 4,5–12 yüz ≈ 55–100 µs/yüz | 26: 350–630 µs / 3,7–12 yüz ≈ 50–95 µs/yüz | GEÇTİ (artış yok) |
| RINFO sahne üçgeni 10a, 26 | önce\|sonra | — | 10a 129–394k, 26 3,26–8,42M (`test/rinfo.txt`); üçgen sayısı 156 GLB'nin hepsinde G33c ile birebir AYNI (bu tur köşe/üçgen eklemedi) → önce = sonra | ÖLÇÜLDÜ |
| Görsel kapı | her şerit ≥ 7 (hedef 8) | 1–7 | 2–8 (aşağıda) | **KALDI** |

## Genlik (oyun içi çekim, `test/genlik_faz_c.txt`; önce `test/genlik_once_oyun.txt`)

| Çekim | ünlü ortanca | a/e/o %90 | ünsüz ort. | m/b/p | ilinti (ses) | vcv |
|---|---|---|---|---|---|---|
| Hikmet 3 yakın | 0,60 → **0,75** | 1,00 | 0,28 → 0,17 | 3/3 | 0,84 → 0,81 | 0,38 → 0,21 |
| Hikmet 3 oyun | — → 0,98 | 1,00 | 0,17 | 3/3 | 0,80 | 0,42 |
| Nihat 10a | 0,44 → **0,66** | 1,00 | 0,25 → 0,17 | 3/3 | 0,73 → 0,72 | 0,70 → 0,10 |
| Fatih 43o | 0,40 → **0,59** | 0,72 → 1,00 | 0,21 → 0,16 | 4/4 | 0,58 → 0,67 | 0,56 → 0,23 |
| Fatih 12 yakın / oyun | 0,46 → 0,59 / 0,69 | 1,00 | 0,24 / 0,36 | 7/7 | 0,63 / 0,56 | 0,25 / 0,12 |
| Tolga 10a | 0,32 → **0,56** | 0,79 → 1,00 | 0,36 → 0,23 | 2/2 | 0,68 → 0,68 | 0,35 → 0,36 |
| Theodoros 23 | 0,33 → 0,50 | 0,84 → 0,99 | 0,26 → 0,16 | 5/5 | 0,57 → 0,47 | 0,75 → 0,23 |
| Giustiniani 26 (giustiniani2) | 0,50 → **0,58** | 0,99 → 1,00 | 0,45 → 0,22 | 3/3 | — → 0,72 | 0,32 → 0,31 |
| İmparator 12b | — → 0,51 | 1,00 | 0,27 | 6/6 | 0,50 | 0,14 |

Theodoros ve İmparator satırları i/ı/ü ağırlıklı: I/U çenesi A'nın 0,52/0,56'sı (açıklık I ≈ 0,065 yüz boyu) olduğu için
ünlü ortancası 0,50'de. İlintide Theodoros satırı uzun ve kısık bölümlü (Faz A'dan beri).

## Görsel kapı (`inceleme/faz_c_puan.txt`, harita `faz_c_harita.json`, şeritler `inceleme/faz_c/`, videolar `video/sonra/`)

| Şerit | Önce (G33c) | Sonra (G33d) |
|---|---|---|
| Hikmet 3 yakın | 6/6/4 · 6/7/4 | **7/7/6 · 8/8/7** |
| Hikmet 3 oyun kamerası | 3/3/2 · 2/2/3 | 3/3/2 · 3/3/3 |
| Nihat 10a | 7/7/6 · 6/7/5 | 7/7/5 · 6/7/4 |
| Fatih 43o | 5/3/5 · 6/4/5 | 6/5/4 · 7/6/5 |
| Fatih 12 oyun kamerası | 1/1/1 · 1/1/1 | 2/2/2 · 2/2/2 |
| Tolga 10a | 4/4/5 · 6/5/6 | 5/5/4 · 7/7/6 |
| Theodoros 23 | 7/7/6 · 7/7/6 | 7/8/5 · 7/8/4 |
| Giustiniani 26 | 4/5/4 · 4/6/3 | 7/7/4 · 7/7/4 |
| İmparator 12b (ilk kez çekildi) | 4/4/3 · 3/4/3 | 7/6/3 · 7/6/4 |
| Figüran (osm_ulema) | 3/2/5 · 6/3/5 | 3/2/5 · 6/3/6 |

Ara kontrol (Faz B, `inceleme/faz_b_puan.txt`): tur 2'de Tolga 6/7/6 · 6/6/6 (≥ 6), Fatih 6/6/5 · 5/5/4.
"Doğal mı abartılı mı" (EK 1): sonra şeritlerinin yarısı "biraz abartılı" (A karelerinde açıklık iri), hiçbiri "abartılı".

## Hâlâ kötü olanlar (kökleriyle)

1. **(c) ağız içi ve dudak görünüşü (3–6):** ağız içi "düz koyu delik" ya da Giustiniani2/İmparator'da "doymuş parlak
   kırmızı disk" (bu modellerin ağız içi dokusu kırmızı; derinlik degradesi ön duvarı × 1,3 açınca daha da kırmızı);
   İmparator ve Nihat2'de dudak çevresinde "ruj gibi koyu kırmızı halka" (önce şeritlerinde de var: G33c dudak boyası
   köşe rengi). Ağız içi rengi model başına doygunluk sınırıyla yeniden ayarlanmalı.
2. **Dişler 23 modelde G33c'deki gibi ortada küçük blok** (Theodoros, İmparator, Giustiniani, Niko, Ece...): bu
   modellerde her genişlik kademesi O/U/F pozunda dişi dudak dışına taşırıyor (YUZTASMA). Kök: dar ağızda O/U köşesi
   içe gelince yayın ucu dudak dışında kalıyor; yan dişleri köşe kemiğine bağlama kademesi 22 modelde yetti, bunlarda
   yetmedi. Çözüm yönü: O/U'da yayın yanlarını ayrıca geri itmek (poz başına diş ötelemesi) ya da dudak rulosunu
   yanlarda kalınlaştırmak.
3. **Uzak oyun kamerası okunmuyor (2–3):** yüz ≈ 30–40 piksel; ağız 2–4 piksel. Uzaklık artırımı (`UZAK_ARTI` 0,30)
   ünlüyü zaten tam A'ya taşıyor (Hikmet oyun ünlü ortancası 0,98), açıklık daha büyüyemez. Okunurluk için dudak/iç
   kontrastının uzaklıkla artması gerekiyor (doku değil malzeme parametresi; bu turda yapılmadı). Fatih 12 oyun
   şeridinde seçenek arayüzü yüzü kapatıyor: çekim aracı oyun kipinde arayüzü gizlemiyor (G33c'den beri).
4. **Fatih 43o (6/5/4 · 7/6/5):** (a) hizalama çizelgesinde "Edepli" içinde 0,53–0,77 sn ORTA/boşluk ve 0,2 sn gecikme
   (ses 0,65–0,70'te yüksek, çizelge p'yi 0,77'de veriyor): ağız kelime içinde 4 kare kapalıya yakın; HMM bu satırda
   kayıyor. (b) sakal üstünde dudak rengi düz bant ("yapıştırılmış, şişik"): doku boyası sakal kılını kapatınca kıl
   dokusu kayboluyor. (c) I açıklığı E kadar.
5. **Tolga2 (5/5/4 · 7/7/6):** 3B kesik dokudaki eski gülümsemeyi izlediği için hafif U biçiminde (orta–köşe 0,07 ipd);
   köşe farkı A'da %8,5. Nirengi elle düzeltilip ağız yeniden kurulmadan tam düzelmez.
6. **Figüran:** sohbet eden figürlerin çoğunda kıpırtı çok küçük (üç figürandan yalnız biri ağız açtı) — kıpırtı
   genliği bu turun kapsamında değiştirilmedi.
7. **YUZTASMA 3 085 (≤ 57 değil):** artışın kökü daha büyük O/U açıklığı (vz_O 166 → 349, vz_U 181 → 452; köşe
   çarpanı model başına 6 px paya izin veriyor, 104 modelde toplanıyor) ve roma_lejyoner (1 351, nirengi yanlış).
   Profil yeni tanımla 34 (eski tanımla 33 958).

## Tutmayan modeller

- **Nirengi yanlış, bu turda düzeltilmedi (süre):** roma_lejyoner, tolga_kaftan ve G31 ağzına dönen 23 model (biz_erkek,
  biz_kadin3, buro_memure, buro_nuran, ceneviz_asker, diyojen, einstein, galata_ikiz, gurani, hamal, hasan, huseyin,
  isidoros, kadri, kleopatra, leon, rehber_2187b, rizzo, roma_lejyoner, sokrates, tolga_kaftan, venedik_denizci,
  zaganos). Bunlarda dudak boyası da uygulanmadı (renk bıyığa/buruna düşüyordu); ayrıca azap2, fotrlu_1920,
  macar_elci, s2026_erkek, sipahi, sorucu_aga (sakallı/bıyıklı, 3B ağız bıyığın içinde).
- Fatih şablonda (G33c sonu); nirengi doğru.

## Değişen dosyalar

- Kod: `scripts/npc/g_deri_yuz.gd` (POZ agiz_ac, UZAK_*, KONUSMA_KOSE_IFADE), `g_deri_yuz_veri.gd` (üretilen),
  `lip_sync.gd` (Faz A + vizem çeneleri).
- Araçlar: `tools/agiz/boya_sil.py`, `dis33d.py`, `ic_derinlik.py`, `cene_sinir33d.py` (yeni), `cene_a.py`,
  `statik_poz.json`, `tools/yuz/sayfa.py`, `olcu.json`, `govde_denetim.py` (yüzlü kaynakta yüz kemiği ağırlıklı köşeler).
- **GLB (156, hepsi):** `assets/models/g/kadro/*.glb` yüzlü kadro (diş, ağız içi rengi; 25'inde doku; 22'sinde yan dişler
  köşe kemiği ağırlığı, macar_elci'de bir dikiş köşesi ağırlığı); izlenen doku kopyaları 14 `*_Color_*.jpg` (+ `.import` md5). **theodoros.glb dahil** (ana dalın yen içi
  dokusu birleştirmede yeniden uygulanmalı). Önceki oturumun yanlışlıkla kaydettiği Godot çeviri dosyaları
  (`docs/_kanit_agiz33d/test/**.translation`, `.csv.import`) silindi, `docs/_kanit_agiz33d/.gdignore` eklendi.

# G33e durum: BİTTİ

Dal `wip/agiz33e` (taban `15c4053a` = G33d sonu). Görev: konuşan ağız 5. tur — görsel kapı (ağız içi, dudak, diş, Fatih,
uzak kamera). `wip/aa27fix` G33e_ek.md: yok (Faz 0).

## Faz 0: TAMAM

- G33d kanıtları okundu (`rapor.md`, `durum.md`, `faz_c_puan.txt`, harita, şeritler K806 Fatih / K828 Hikmet tam boy).
- **Fatih 43o hizalama (önce):** `D43O_F_DARK_B` "Edepli kuş." çizelgesi: `0.27 E · 0.32 ORTA · 0.46 E · 0.53 ORTA ·
  0.77 KAPALI · 0.84 ORTA · 1.00 ORTA · 1.08 I · 1.17 ORTA · 1.40 U`. Ses enerjisi (hmm.ozellik, satır tepesine göre):
  0,67–0,73 sn −5…−2,6 dB (yüksek, sesli), 0,55–0,65 ve 0,77–0,83 sn −30…−42 dB (kapanma). **Kök:** zorlamalı hizalayıcı
  p'yi 0,53–1,00 sn'ye (470 ms) yaydı ve 0,66–0,73'teki yüksek ünlüyü yuttu; hizala.py uzun m/b/p'yi en sessiz 70 ms'de
  kapatıp önünü/arkasını ORTA yapıyor; oyunda ORTA çenesi UNSUZ_TAVAN 0,15 ile sınırlı → ses yüksekken ağız kapalıya
  yakın, p 0,77'de (~0,1–0,2 sn geç). **Aynı kök tarandı** (`tools/agiz/dolgu33e.py`): uzun (≥ 0,15 sn) ünsüz öbeği ya
  da dinlenme içinde yüksek (≥ −11 dB) ve sesli (≥ 0,45) ≥ 40 ms parça: tr 1 561 / 5 817 satırda 2 248 parça (176 sn;
  ortanca 60 ms). Örnek: "Bugün" n 0,33–0,57 (240 ms, ü'yü yutmuş), "kare" k 4,32–4,74.
- **Fatih dudak bandı (önce):** G33d `boya_sil.py kip=biyik`: dudak halkası düz tek renk (ten × 0,80/0,50/0,48 × 0,82,
  %85 karışım), kesik çizgisinden yukarı 0,07 / aşağı 0,07 ipd, kenarı 0,018 ipd'de sert; gölge profili yok, kıl dokusu
  bandın içinde %85 örtülü → "sakal üstüne yapıştırılmış düz bant". Doku çözünürlüğü dudakta ≈ 8 doku pikseli boy.
- **I/E (önce):** vizem çenesi E 0,60, I 0,52 (statik E 0,588 / I 0,505): Fatih'te açıklık farkı ≈ %15, şeritte ayırt
  edilmiyor.
- **Ağız içi (önce)**, sonuç rengi (doku noktası × köşe rengi, sRGB, rulo ön → cep): Hikmet (169,108,81) → (148,73,56);
  İmparator (161,104,85) → (91,56,48); Giustiniani2 (79,27,9) s 0,88 (doymuş kırmızı); Theodoros (65,50,31) → (54,40,31)
  (düz koyu kahve); Fatih (111,72,50) → (98,45,33). Kök: renk dudak doku noktasına bağlı (model başına çok farklı) ve
  derinlik degradesi zayıf (ön/dip farkı %10–40).
- **Uzak kamera kökü:** açıklık tam (G33d UZAK_ARTI), ama dudak/iç tenle aynı parlaklıkta + doku noktası mip'te
  çevresiyle karışıyor. Fatih 12 oyun: çekim aracı oyun kipinde arayüzü göstermişti.

## Faz A: TAMAM (Fatih ara kontrolde 6/6/4 · 6/6/4: ≥ 7 olmadı; kural gereği en iyisiyle sürüldü)

- **Hizalama/zarf kökü** `tools/agiz/dolgu33e.py` (yeni, çizelge sonrası): uzun ünsüz öbeği / dinlenme içindeki yüksek ve
  sesli ≥ 40 ms parçaya en yakın ünlünün vizemi. `vizem_tr.res` yeniden yazıldı (tr 1 561 satır, 2 248 parça, 176 sn;
  döküm `dolgu_tr.txt`). İngilizcede kaba yazım→ses hizalaması yüzünden 4 668 / 5 817 satır (1 156 sn) tetikleniyordu:
  İngilizce çizelge DEĞİŞMEDİ (risk). Fatih "Edepli": 0,67–0,72 sn E (önce ORTA, çene ≤ 0,15). Şerit etiketleri
  (`tests/_agiz33/serit.py`) ve genlik benzetimi (`tests/_agiz33e/genlik.py`) aynı dolguyu kullanır.
- **I/E:** vizem E çenesi 0,60 → 0,68 (I 0,52 aynen; açıklık tablosu yalnız alt sınır). `statik_poz.json` yenilendi.
- **Fatih dudak** `boya_sil.py kip=biyik2` (G33c dokusundan yeniden): dolgun, dikey gölgeli dudak (üst dudak kesiğe yakın
  koyu, alt dudak ortası parlak, altında sakala düşen gölge), az doygun (ten × 0,52/0,31/0,28, doygunluk × 0,62), bant
  kenarının dış %45'inde kıl pikseli korunur.
- **Ağız içi** `tools/agiz/ic_renk33e.py` (yeni, 133 G33c modeli): sonuç rengi (doku × köşe rengi) hedefe çekilir: ton
  kızıl kahve (HSV 0,025–0,04), V 0,46 (dudak arkası) → 0,24 (dip), doygunluk ≤ 0,38, dil ayrı (pembe-kahve). Doku noktası
  dişlerin açık nötr noktasına taşındı (koyu/doymuş dudak noktası: Theodoros, Giustiniani2; uzakta mip karışmaz). Oyunda
  ilk denemede (V 0,54 → 0,13) iç simsiyah, ikincide (0,80 → 0,36) parlak kırmızı okundu; sonuncusu arası.
- **Uzak kamera kontrastı** (`g_deri_yuz.gd` `uzak_malz`/`_uzak_yaz`, `g_deri.gd` `_malzeme` iki satır): yüzlü modelde
  BaseMaterial3D'nin aynı ayarlı ShaderMaterial eşi; 1,3 m'den 3,2 m'ye artan terimle ağız içi × 0,42, diş × 1,25, dudak
  elipsi (kişi başına her kare ağız kemiklerinden) × (0,62, 0,50, 0,48). Yakın planda terim 0.
- **Çekim aracı** `tests/_agiz33e/cek.gd`: oyun kipinde de arayüz gizli.
- **Figüran** (`g_deri_yuz.gd` `_sohbet`): sohbet eden figüran konuşma öbeği (1,6–3,4 sn) ↔ dinleme (1,2–3 sn); öbekte
  4–6 hece/sn, çene A'nın 0,35–0,75'i; evre kişiye göre rastgele.
- **Tolga2** (`KOSE_DUZELT`): dinlenme köşeleri sürekli aşağı (R −0,066, L −0,057 ipd): kesik U'su (0,07 ipd) düzleşir.
- Gövde bit denetimi G33d GLB'lerine göre 156/156 TAMAM (`test/govde_faz_a.txt`). PARSECHECK PASS.
- **Ara kontrol** (`inceleme/faz_a_puan.txt`): Fatih 43o 4/4/4 · 5/5/5 → **6/6/4 · 6/6/4**; Fatih 12 oyun ve Hikmet oyun
  değişmedi (2–3). Kök: (c) ağız sakal üstünde "koyu kırmızı çıkartma" (rulo ve iç doygun kırmızı, köşe keskin, dişler
  küçük şerit) → iç doygunluk 0,50 → 0,38 ve ton kahveye (bu sürümle Faz C). Uzak kamerada yüz 15–30 piksel: ağız birkaç
  piksel, kontrast lekeyi koyulaştırıyor ama açılıp kapanma piksel düzeyinde okunmuyor (geometri/çözünürlük sınırı).

## Faz B: TAMAM (kısmen; yapılmayanlar aşağıda)

- Yapılan: ağız içi rengi 133 G33c modelinin hepsine (`test/icrenk.txt`), Tolga2 köşe düzeltmesi, figüran sohbet
  genliği, içe aktarma (tam içe aktarma iki kez EXIT 137: `assets/audio/voice/.gdignore` geçici ile bir kez proje, sonra
  ses; `.gdignore` silindi, kaydedilmedi; `kol_tolga_kaftan_..._doku.jpg(.import)` geri alındı), YUZTEST PASS (156),
  gövde bit denetimi 156/156.
- YAPILMAYAN (süre/kapsam): diş yayı 23 model (poz başına diş ötelemesi yeni kemik ister; rulo kalınlaştırma YUZTASMA
  kademesiyle yeniden kurulum ister), YUZTASMA ≤ 57 (3 085 → 3 091; artış E çenesinden), roma_lejyoner / tolga_kaftan /
  G31 ağızlı 23 modelin nirengi düzeltmesi ve yeniden kurulumu (yuz.py + G33c/G33d araç zinciri).

## Faz C: TAMAM (görsel kapı geçmedi)

- Oyun içi çekimler (`tests/_agiz33e/cek.sh`, 30 kare/sn, sesli mp4 `video/sonra/`, CSV `test/cekim/`): Hikmet 3 (yakın +
  oyun), Nihat 10a, Fatih 43o, Fatih 12 (yakın + oyun), Tolga 10a, Theodoros 23, Giustiniani 26, İmparator 12b (yakın),
  figüran (osm_ulema; çekim aracı chatting'i açık tutar).
- 10 şerit çifti, iki taze kör inceleyici (`inceleme/faz_c_puan.txt`): kapı GEÇMEDİ (en iyi Hikmet 7/7/6, Nihat 7/7/5,
  Giustiniani 7/7/5; uzak kamera 2–3). Ayrıntı ve kökler `rapor.md`.
- Testler: PARSECHECK PASS, YUZTEST PASS hata=0, AGIZBIRIM PASS, 11 yüzlü bölüm AUTOTEST PASS denetim 0 SCRIPT ERROR 0,
  YUZPERF artış yok, genlik `test/genlik_faz_c.txt`, YUZTASMA 3 091 (KALDI).

# G33e durum: SÜRÜYOR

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

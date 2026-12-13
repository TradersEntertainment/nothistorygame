# G33 durum: SÜRÜYOR

Dal `wip/agiz33` (taban `wip/aa27fix` a3d6cd17). Rapor: `rapor.md` (sonda).

## Faz 0: kök doğrulama

Kodla doğrulanan kökler (taban):
1. **Zamanlama sesle hizalı değil — DOĞRU.** `g_deri_yuz.gd _unlu`: metnin ünlüleri satır süresine eşit aralıkla
   yayılıyor (`x = gecen / sure × ünlü_sayısı`), `sin(π·kesir)` ile her ünlüde tam aç-kapa. `_hedefler`:
   `ac = LipSync.level × (0,35 + 0,65 × hece)`: şiddet (tek değer, 120–3500 Hz, herkes aynı) × sahte ritim. Otomatik
   testte `LipSync.level = −1` → yalnız sahte ritim. Hece ritmi gerçek sesle ilgisiz: ölçü (hizalama aracının 40 satırı)
   için bkz. Faz A.
2. **Şekil tek boyutlu — DOĞRU.** `agiz_o` ve `agiz_e` ağırlıkları `ac × 1,6` ile çarpılıyor ve ÜÇÜ DE çeneyi döndürüyor
   (`POZ agiz_o Jaw −0,14`, `agiz_e Jaw −0,08`): çene toplamı baskın, köşe ötelemesi küçük. Kapalı dudak (m/b/p) yok.
   Her ünlüde `sin` tepeden sıfıra: kukla ağzı.
3. **Ağız içi kara leke — DOĞRU.** `tools/yuz/yuz.py`: cep köşeleri dokunun V 45–70 koyu kırmızı noktasına bakar ve köşe
   rengiyle #4a1a14 (kenar) / #2c0d0a (derin) hedeflenir; toon ışığında simsiyah. Diş bandı dar modellerde gizli,
   ötekilerde tek tük beyaz parça (G31c sahip karesi `docs/_kanit_yuz31c/kare/sahip_01_konusma_hikmet.jpg`).

## Faz A: TAMAM

Araç `tools/agiz/hizala.py` + `hmm.py` (numpy + ffmpeg, sinir ağı yok): MFCC 13 (c0 → satırın p95'ine göre enerji) +
seslilik (60–400 Hz özilinti tepesi) + Δ, 10 ms adım; soldan sağa HMM (ünlü/sessizlik 3, ünsüz 2 durum, köşegen Gauss,
öğrenilmiş kalma olasılığı), sözcük arasında isteğe bağlı sessizlik. Düz başlangıç + 8 tur Viterbi yeniden kestirim,
1 500 satırda (ölçüm satırları eğitime girmez). Modeller `tools/agiz/model_tr.npz`, `model_en.npz`.

- Çizelgeler: `VIZEM dil=tr kayit=5817 hata=0 bayt=2942901`, `VIZEM dil=en kayit=5817 hata=0 bayt=3090909`
  → `assets/audio/voice/vizem_tr.res` / `vizem_en.res` (sıkıştırılmış kaynak, ≈2,4 MB; dışa aktarım yalnız kaynak paketler).
  Yükleme: tr 17,8 ms, en 24,2 ms (`tools/agiz/res_yaz.gd` geri okuma ölçüsü).
- Doğruluk (40 satır, elle işaret `test/hizalama_el.txt`, sonuç `test/hizalama_olc.txt`):
  `HIZALAMA hece=491 ortanca=22.5 ms p90=122.5 ms le40=69.0% le80=82.5% kapali_mbp=90/98 (91.8%)`
  - ortanca ≤ 40 ms: **GEÇTİ** (22,5) · m/b/p ±50 ms ≥ %90: **GEÇTİ** (%91,8) · %90 ≤ 80 ms: **KALDI** (%82,5).
  - Sapan satırlar: D24_T_TAKE_KID (fısıltı, 737 ms), D7_EMP_FORM (~117 ms kayma), REACT_CLERK_LIGHTER (yankı),
    REACT_KID_BOOK; BUR_AMB_G2_1_1 ve D17E_M_AVLU'da elle işaretin kendisi büyük olasılıkla yanlış (dürüstlük için
    işaretler sonradan değiştirilmedi).

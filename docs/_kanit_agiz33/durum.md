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

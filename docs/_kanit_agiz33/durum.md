# G33 durum: BİTTİ

Dal `wip/agiz33` (taban `wip/aa27fix` a3d6cd17). Rapor: `rapor.md` (sonda).

## Faz 0: TAMAM (kök doğrulama)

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

Taban çekimleri `video/once/`, şeritleri `kare/once/`. Tabanın 2 kör incelemeci puanı (a/b/c): Nihat 3/3/4 ve 4/3/5,
Hikmet 6/5/6 ve 5/4/5. 40 satırlık deneme: Faz A doğruluk satırları.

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

## Faz B: TAMAM

Oynatıcı `scripts/npc/lip_sync.gd`: konum = `get_playback_position() + time_since_last_mix − gecikme`, ses yoksa
`hud.satir_konum()`, çizelge yoksa metinden doğal hece süreli yedek. 5 örnekli eşsesletim, geçiş 40–70 ms, KAPALI ≥ 1 kare
tam kapalı (≥ 45 ms), çene eğrisi `pow((x − 0,03)/0,97, 0,5)`, tavan konuşma açıklığının %60'ı (`AGIZ_EN`). Poz tablosu
(çene, yuvarlak, geniş) `lip_sync.gd POZ`; 2. turda ORTA 0,22, DIS 0,10. Dinleyen/figüran: seyrek küçük kıpırtı ya da hiç.
AGIZBIRIM PASS (`test/birim.log`): m/b/p kapalı tr/en %100, sessizlik ≥ 150 ms kapalı tr %95,6 / en %97,2;
yükleme tr 27,4 ms / en 31,8 ms; poz 6 µs.

## Faz C: TAMAM

Ağız içi koyu kırmızı-kahve (kenar/derin, alt sıra dil ipucu), diş bandı yalnız açılınca; yuvarlak/geniş yalnız köşe
(çenesiz), model başına köşe çarpanı (`tools/agiz/kose_sinir.py`, 156 model, `test/kose_sinir.txt`). YUZTASMA vizem:
84 → 58 piksel (`test/tasma_vz.txt`), 0 değil: kalanlar köşesiz/dinlenme geometrisi (rapor).

## Faz D: TAMAM (görsel kapı GEÇMEDİ)

Videolar `video/sonra/` + `video/once/` (30 fps, sesli), şeritler `kare/serit_*.jpg` ve `kare/once_sonra/`. Ses–ağız
ilintisi 11 çekimin 10'unda ≥ 0,6 (`test/olc_A.txt`, `olc_B.txt`). Testler: PARSECHECK PASS, YUZTEST PASS, 11 yüzlü
bölüm GDERI=1 PASS, kesin denetim 0 (`test/bolum_testleri.log`); YUZPERF `test/yuzperf.log`. Son kör inceleme: tüm
şeritler 2–6. ≥ 8 kapısı, sahibin kararını bekleyen çene tavanı çelişkisi ve model dokusu yüzünden geçmedi (rapor.md
"Hâlâ kötü olan"). Fatih oyun kamerası çekimi iki kez boş (konum −1): Fatih ≈ 20 m uzakta, yüz güncellemesi uzaklıkta kapalı (`kare/fatih_oyun_uzak.jpg`); yakın yeniden çekim ilinti 0,700, m/b/p 4/4 (`test/olc_fatih_yeniden.txt`).

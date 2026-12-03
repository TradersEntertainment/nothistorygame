# G31c durum: BİTTİ

Taban `wip/yuz31c-taban` (cb67df83); dal `wip/yuz31c`. Görev: `docs/_ajan/gorev/G31c_yuz.md`.

## Kurulum
- Godot 4.4.1 (başsız + xvfb), Python numpy/scipy/PIL. İçe aktarma G31b yolu: ilk koşu ses ve belge klasörleri geçici
  `.gdignore` ile; geçici dosyalar kayda girmez.
- `docs/_kanit_yuz31c/.gdignore`.

## Faz A–B (sürüyor; kod yazıldı, bütün kadro araç koşusu sürüyor)
- Kapak (`yuz.py`): ton = kapak üstü en yakın ten ile elmacık; doku noktası yüzün ten bölgesinden, hedeften açık + köşe
  rengi; kenar köşeleri çevre dokusu; normal = altındaki göz yüzeyi + üst deri; kirpik sırası 0,025 → 0,008 ipd; şakak
  0,82 → 0,92 (silüete değen dış sütun önce kısalır). Motor içi ölçüm `tests/_yuz31/yuz_kapak_olc.gd` (KAPAKTEST).
- Gece: TEXCOORD_1 (UV2) — deri/kapak = UV, cep/diş = ağız içi noktası, kirpik = en koyu nokta; `g_deri.gd`
  `emission_on_uv2` (yalnız UV2'li yüzeyde).
- Kontur: `assets/shaders/g_deri_kontur.gdshader` (COLOR_0 alfası 0–200 oran, 250–254 etiket = 0, 255 tam; maske ≈ 0'da
  parça atılır); `yuz.py kontur_maske` (kaş+0,2 ipd – alt dudak−0,35 ipd, elmacık içi 0,8 ipd, ön yarı, 0,25 ipd geçiş).
  Denetim `tests/_yuz31/yuz_kontur_olc.gd` (KONTURTEST). tolga2/imparator/giustiniani2: yüzde koyu piksel 0.
- İmparator elle ağız nirengisi dokudaki dudak çizgisine (y 371 → 391).
- Diş bandı: #cfc4b0, uçlara %40 koyu, üstte dudak gölgesi, 9 sütun × 3 sıra, uçlar elips, yarı genişlik 0,55.
- Konuşma: dudak sınırı 0,6, model başına `konusma` çarpanı (`_uygula`'da 1'e kırpılır).
- İfade: POZ genliği büyüdü; kaş ve köşe payları genişledi; `tools/yuz/ifade_olc.py`.

## Faz A: TAMAM (ölçütlerin bir kısmı tutmadı — rapor "hâlâ kötü")
- Kapak: bütün kadro yeniden; 107 modelde kırpma açık (fatih örtü %68 < %70, niko2 örtü %46–49 ve kavis: kırpma KAPALI,
  rapor). Motor içi KAPAKTEST (`test/kapak.txt`, önden gündüz 214 göz): kirpik ≤ 2 px 214/214, kenar ≤ %10 84/214,
  ΔE ≤ 6 üst 18/214, elmacık 0/214 (kapak ışıklı elmacıktan medyan 27 L koyu) — TUTMADI.
- Gece: UV2 (YUZTEST uv2=1 bütün yüzlülerde), `emission_on_uv2`; kare `kare/sahip_gece/`.
## Faz B: TAMAM
- İmparator: elle ağız nirengisi dudak çizgisinde (kare sahip_07). Diş bandı yeni biçim. Kontur gölgelendiricisi + maske
  (`tools/yuz/kontur_maske.py` ile yan 0,95 / alt 0,5 ipd; parça < 0,3 maskede atılır). KONTURTEST (`test/kontur.txt`):
  önemli 20 × 2 açı, 29/40 bakışta yüzde koyu piksel 0; kalan 11'de büyük düşüş (hikmet 18 929 → 959, cavus 6 354 → 2 233);
  çizim çağrısı aynı (2 | 2).
## Faz C: TAMAM
- Konuşma: dudak sınırı 0,6 (roma_lejyoner 0,45: perde kayması), çarpan (varsayılan 1/(0,27 × tam açık %), hikmet 2,25,
  tolga2/imparator 2,35). Sesli kare ortalaması (`test/sahip.txt`): %0,92–1,30.
- İfade: kaş payı seyrek ağda (`kas_pay`), üzgün iç uç 0,7 rad, kızgın büyüdü; ağız köşesi G31b (büyütmek YUZTASMA'yı
  bozdu). `test/ifade_olc.txt`. Duygu karşılaştırması `kare/duygu_karsilastirma.jpg`.
- YUZTASMA: araç döngüsünde çene açısı = oyundaki açı; `perde_al.py` (G31b perdesi, yalnız iyileştirirse; 86 model).
  Toplam 509 → 362 piksel: 103 model 0, 46 küçük (1–6), 5 büyük (arkeolog_3024 178, rehber_2187b 34, fesli_efendi 25,
  s1977_kadin 24, tuccar 14).

## Faz D: TAMAM
- Kanıt: `kare/sahip_01..10` (G31b ile aynı replik/açı, gündüz; `kare/sahip_gece/` 01..08), `kare/once_sonra/` (G31b | G31c),
  `kare/kirpma/kirpma_hepsi_*.jpg` (107 kırpmalı model: önden kapalı | 3/4 kapalı | gece), `kare/ifade/onemli20/` (10 poz ×
  2 açı), `kare/duygu_karsilastirma.jpg` (tolga2, giustiniani2, fatih × kızgın | mutlu | üzgün, aynı replik), `kare/kontur/`.
- Testler: PARSECHECK PASS; YUZTEST PASS hata=0 model=156 yuzlu=154; YUZTASMA FAIL 362 px; KAPAKTEST FAIL; KONTURTEST FAIL
  (29/40); bölümler 24/25 PASS (31o `=next` önceden de FAIL, GDERI=0'da da); başarım `test/basarim_*`.
- Rapor: `rapor.md` (hedef tablosu, model tablosu, hâlâ kötü olanlar).
- Not: kap bir kez yeniden başladı; gönderilmiş kayıt etkilenmedi, kalan bölüm koşuları yeniden koşuldu.

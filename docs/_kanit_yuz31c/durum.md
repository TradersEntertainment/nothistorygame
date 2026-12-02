# G31c durum: SÜRÜYOR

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

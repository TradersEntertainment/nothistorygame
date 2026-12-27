# G31c rapor — yüz düzeltmesi ikinci tur (göz kapağı, dişler, İmparator'un ağzı, yüzdeki çizgiler, konuşma, ifadeler)

Dal `wip/yuz31c` (taban `wip/yuz31c-taban` cb67df83). İlerleme: `durum.md`. Kareler `kare/`, ölçümler `test/`.
Özet: yüzdeki kontur çizgileri, İmparator'un ağzı, gece diş ışıması, konuşma genliği ve kaş ifadeleri belirgin düzeldi;
**göz kapağı rengi (ΔE ölçütü), YUZTASMA = 0 ve tam açık ağızda köşedeki lacivert üçgen tutmadı** (aşağıda "hâlâ kötü").

## Hedef tablosu

| Madde | Durum | Ölçü / kanıt |
|---|---|---|
| 1. Kapak rengi: kaş altı/elmacık teninden, köşe rengiyle | **YAPILDI** — ton: kapağın üstündeki en yakın ten (boyalı kırışık gölgesi değil) + elmacık; doku noktası yüz teninden, hedeften açık; kenar köşeleri çevre dokusu; normal = altındaki göz yüzeyi | `kare/kirpma/kirpma_hepsi_*.jpg`, `kare/sahip_08_goz_kirpma.jpg`, `kare/once_sonra/sahip_08_goz_kirpma.jpg` |
| 1. ΔE ≤ 6, L ≤ 8 (çizilmiş karede, DÜZELTME 8) | **TUTMADI** — önden gündüz 214 göz: kapak üstü ΔE ≤ 6 18/214 (medyan 15,7), elmacık 0/214 (medyan 29,4; kapak ışıklı elmacıktan medyan 27 L koyu). Gece: üst 67/214, elmacık 3/214 | `test/kapak.txt` (KAPAKTEST FAIL) |
| 1. Kenar kontrastı ≤ %10 | **KISMEN** — 84/214 (medyan %12) | `test/kapak.txt` |
| 1. Kirpik çizgisi ince (≤ 1–2 px, 1600×900) | **TAMAM** — sıra 0,025 → 0,008 ipd; 214/214 ≤ 2 px | `test/kapak.txt` |
| 1. 3/4'te şakak ucu, asılı plaka yok, YUZTASMA kapak 0 | **TAMAM** — şakak 0,82 → 0,92, silüete değen dış sütun önce kısalır; YUZTASMA kapak (b) bütün modellerde 0 | `test/yuztasma.txt` |
| 1. Fatih ve niko2 kırpma | **TUTMADI, kırpma KAPALI** — fatih sağ göz örtü %68 (eşik %70; 3/4 silüet ↔ örtü çatışması); niko2 örtü %46–49, kavis −0,002 (dinlenme konumu kaş altının önüne düşüyor; menteşe yarıçapı 0,35 ipd denendi → taşma). Yarım kapak yok | `test/kapak_denetim.txt` |
| 2. İmparator'un ağzı dudak çizgisinde | **TAMAM** — elle nirengi y 371 → 391 (dokudaki dudak çizgisi; ≈ 0,36 ipd aşağı, görevin tahmini 0,10–0,15'ten fazla — doku bunu gösteriyor), açıklık dudak genişliğinin tamamı boyunca (mercek); "kedi bıyığı" kontur çizgileri yok | `kare/sahip_07_uzgun_imparator.jpg`, `kare/once_sonra/sahip_07_*.jpg`, `kare/kontur/kontur_imparator.jpg` |
| 2. Perde kayması (yeni nirengiyle) | **TAMAM** — 0,08 sınırı içinde (YUZTEST) | `test/yuzaudit.txt` |
| 3. Diş bandı: ≤ #cfc4b0, uçlara %40 koyu, üstte dudak gölgesi, kavisli alt kenar ≥ 5 parça, genişlik ≤ %60, yuvarlak uç | **TAMAM** — 9 sütun (8 parça) × 3 sıra, yarı genişlik 0,55, uçlar elips; diş bandı olmayan 34 modelde (dokuda açık nötr nokta yok) uygulanmaz, ağız içi rengi ve gece kuralı uygulanır | `kare/sahip_0*`, `kare/ifade/onemli20/` |
| 4. Yüzde siyah çizgi (kontur) | **BÜYÜK ÖLÇÜDE** — kontur `ShaderMaterial` (`assets/shaders/g_deri_kontur.gdshader`), COLOR_0 alfası maske (0–200 oran, 250–254 = 0, 255 tam); maske araçta nirengiyle (kaş + 0,2 ipd – alt dudak − 0,5 ipd, göz ortasından yan 0,95 ipd, ön yarı, 0,25 ipd geçiş); maske < 0,3'te parça atılır (z-çekişmesi). Önemli 20 × 2 açı: 29/40 bakışta yüzde koyu piksel 0; kalan 11 bakışta büyük düşüş (hikmet 18 929 → 959, nihat 15 789 → 91, cavus 6 354 → 2 233: bıyık uçları maske dışında) | `test/kontur.txt` (KONTURTEST FAIL), `kare/kontur/kontur_<ad>.jpg` (önce \| sonra; önden, 3/4) |
| 4. Silüet konturu yerinde | **TAMAM** — yüz bölgesi dışında silüet kontur pikseli eskinin %93–100'ü (önden %97–100); yüz profili (3/4'te burun/dudak) maske bölgesinde bilerek inceldi (`yuz_profil_*`) | `test/kontur.txt` |
| 4. Çizim çağrısı | **TAMAM** — aynı (her bakışta 2 \| 2); ek yüzey/MeshInstance yok | `test/kontur.txt` `cizim_a/c` |
| 5. Konuşma ortalaması %0,8–1,2 (sesli kareler) | **KISMEN** — dudak sınırı 0,45 → 0,6, model başına çarpan (`g_deri_yuz.gd _uygula`, 1'e kırpılır). Gerçek sesle: gündüz %0,97–1,29, gece %0,92–1,30; hikmet (1,24–1,29), imparator (1,23–1,27), mutlu fatih (1,24–1,30) hedefin biraz üstünde | `test/sahip.txt` `konusma_sesli` |
| 6. İfadeler okunur; köşe ≥ 0,06, kaş iç ucu ≥ 0,05 ipd | **KISMEN** — kaş: seyrek ağda payın düştüğü bulundu (imparator Kas en çok 0,14 → 0,82), üzgün iç uç 0,25 → 0,7 rad, kızgın büyüdü: önemli 20'de kaş iç ucu ölçütü 19/20 (oyundaki duygu ağırlığıyla da). Ağız köşesi G31b'de kaldı (büyütmek YUZTASMA'yı bozdu): önemli 20'de gülümse köşesi oyundaki ağırlıkla 16/20, pozun kendisinde 19/20; üzgün köşe (aşağı ≥ 0,06) oyundaki ağırlıkla 3/20, pozda 14/20. Bütün kadroda otomatik nirengili modeller (genlik 0,7) çoğunlukla tutmuyor | `test/ifade_olc.txt` (duygu ağırlığı), `test/ifade_olc_tam.txt` (poz), `kare/duygu_karsilastirma.jpg`, `kare/sahip_09/10` |
| 7. Gece: diş ışımaz, ağız içi koyu kırmızı-kahve | **TAMAM** — TEXCOORD_1 (deri/kapak = UV, cep/diş = ağız içi noktası, kirpik = en koyu nokta), `g_deri.gd` `emission_on_uv2` (yalnız UV2'li yüzey); içe aktarmada korunduğu YUZTEST `uv2=1` | `kare/sahip_gece/`, `kare/once_sonra/gece_sahip_07_*.jpg` |
| 8. YUZTASMA → 0 | **TUTMADI (iyileşti)** — 509 → 362 piksel; 103 model 0 (G31b 108), 46 küçük 1–6 px (G31b 40), 5 büyük (G31b 6): arkeolog_3024 178 (176), rehber_2187b 34 (35), fesli_efendi 25 (25), s1977_kadin 24 (92), tuccar 14 (28); ece 88 → 5 | `test/yuztasma.txt` |

## Değişenler
- `tools/yuz/yuz.py`: kapak tonu (`ten_uv`, kapak üstü en yakın ten + elmacık, kenar = çevre dokusu, normal), kirpik
  0,008 ipd, şakak 0,92 + dış sütun kısalması, `kapak_r` (model başına menteşe), diş bandı (3 sıra × 9 sütun, her sıra deri
  arkasında), `DUDAK_SINIR` 0,6 (`dudak_sinir` model başına), `kas_pay`, `kontur_maske`, UV2, taşma döngüsünde çene açısı
  = `cene_ayar.ayarla` (oyundaki açı), extras/olcu: `goz3`, `agiz3`, `kas3`, kapak başvuruları.
- Yeni araçlar: `kontur_maske.py` (alfa maskesini yeniden yazar), `kas_agirlik.py` (kaş ağırlığı, aynı kural),
  `perde_al.py` (G31b perde yerleşimi — yalnız YUZTASMA'yı iyileştirirse; 86 modelde alındı; neden: taşma döngüsü yola duyarlı,
  G31b'nin aracı aynı kaynakla bugün koşunca da topcubasi'de 204 px veriyor), `ifade_olc.py`.
- `cene_ayar.py` (`ayarla`, sınır 0,6), `kapak_denetim.py` (renk ölçütü motor içine taşındı), `sarim.py` (etiket 250–254),
  `veri.py` (`konusma`), `sayfa.py` POZ (kaşlar).
- Oyun: `g_deri.gd` yalnız kontur ve gece emisyonu satırları; `g_deri_yuz.gd` POZ (kaşlar) + `konusma` çarpanı;
  `g_deri_yuz_veri.gd` (üretildi); yeni `assets/shaders/g_deri_kontur.gdshader`. Konuşma/ifade seçim kodu değişmedi.
- Testler: `yuz_denetim.gd` (uv2, maske, etiket aralığı), yeni `yuz_kapak_olc.gd` (KAPAKTEST), `yuz_kontur_olc.gd`
  (KONTURTEST + çizim çağrısı), `sahip.gd` (sesli kare ölçüsü, duygu 3×3).

## Model → yüz (156 model: 154 yüzlü; 107 kırpma açık)
Perde: "G31b" = `perde_al` ile G31b'nin perde yerleşimi. Konuşma çarpanı `g_deri_yuz_veri.gd`.

| Model | Nirengi | Kırpma | Üçgen | Çene (tam açık) | Diş | YUZTASMA | Perde | Konuşma çarpanı |
|---|---|---|---|---|---|---|---|---|
| ajan | oto | yok (gözlük) | +70 | 1.45% | var | 0 | yeni | 2.55 |
| aksemseddin | **yüz yok** (ağız Head ağırlıklı değil) | – | – | – | – | – | – | – |
| arkeolog_3024 | oto | yok (taşma) | +76 | 1.36% dar | var | 178 | yeni | 2.72 |
| asir | oto | var | +142 | 1.16% dar | var | 0 | G31b | 3.00 |
| asker_yeniceri | elle | yok (taşma) | +76 | 1.29% dar | var | 1 | G31b | 2.88 |
| asker_yeniceri_mavi | oto | yok (örtü) | +142 | 1.45% | var | 1 | G31b | 2.55 |
| asker_yeniceri_yesil | oto | var | +148 | 1.34% dar | var | 4 | yeni | 2.75 |
| astronot | elle | var | +148 | 1.45% | var | 0 | yeni | 2.55 |
| azap | oto | var | +144 | 1.45% | var | 0 | G31b | 2.55 |
| azap2 | oto | var | +144 | 1.45% | var | 1 | G31b | 2.55 |
| balikci | elle | var | +144 | 1.45% | var | 0 | G31b | 2.55 |
| baltaoglu | oto | yok (taşma) | +70 | 1.45% | var | 0 | G31b | 2.55 |
| biz_cocuk | oto | yok (kavis) | +146 | 1.45% | var | 1 | yeni | 2.55 |
| biz_erkek | oto | yok (örtü,kavis) | +112 | 1.45% | **yok** | 0 | yeni | 2.55 |
| biz_erkek2 | oto | var | +144 | 1.45% | var | 0 | yeni | 2.55 |
| biz_erkek3 | oto | yok (örtü) | +142 | 1.45% | var | 2 | yeni | 2.55 |
| biz_erkek4 | oto | var | +144 | 1.19% dar | var | 0 | G31b | 3.00 |
| biz_kadin | elle | var | +142 | 1.45% | var | 0 | G31b | 2.55 |
| biz_kadin2 | oto | yok (taşma) | +72 | 1.45% | var | 1 | G31b | 2.55 |
| biz_kadin3 | oto | var | +148 | 0.93% dar | var | 2 | yeni | 3.00 |
| biz_kesis | oto | yok (örtü,kavis) | +114 | 1.45% | **yok** | 0 | G31b | 2.55 |
| biz_mizrakci | oto | var | +148 | 1.02% dar | var | 0 | yeni | 3.00 |
| biz_muhafiz | oto | var | +142 | 1.45% | var | 2 | G31b | 2.55 |
| biz_okcu | oto | var | +114 | 1.45% | **yok** | 0 | G31b | 2.55 |
| biz_papaz | elle | var | +112 | 1.45% | **yok** | 0 | yeni | 2.55 |
| biz_saray_1 | oto | var | +146 | 1.45% | var | 0 | G31b | 2.55 |
| biz_saray_2 | oto | var | +142 | 1.45% | var | 1 | G31b | 2.55 |
| bizans_pecheli | oto | yok (kavis) | +144 | 1.45% | var | 0 | yeni | 2.55 |
| buro_cemal | oto | var | +148 | 1.23% dar | var | 0 | G31b | 3.00 |
| buro_hatice | oto | yok (gözlük) | +40 | 1.45% | **yok** | 1 | G31b | 2.55 |
| buro_memur | oto | var | +148 | 1.45% | var | 0 | yeni | 2.55 |
| buro_memure | oto | yok (gözlük) | +74 | 1.45% | var | 1 | yeni | 2.55 |
| buro_nuran | oto | var | +116 | 1.45% | **yok** | 0 | yeni | 2.55 |
| buro_riza | oto | yok (gözlük) | +72 | 1.45% | var | 1 | yeni | 2.55 |
| buro_sabri | oto | yok (gözlük) | +72 | 1.45% | var | 1 | yeni | 2.55 |
| cavus | elle | var | +116 | 1.10% dar | **yok** | 0 | yeni | 3.00 |
| cayci | oto | var | +148 | 1.45% | var | 0 | G31b | 2.55 |
| cemil | elle | var | +144 | 1.45% | var | 0 | G31b | 2.55 |
| ceneviz_asker | oto | var | +146 | 1.45% | var | 0 | G31b | 2.55 |
| ceneviz_tuccar | elle | var | +144 | 1.45% | var | 0 | yeni | 2.55 |
| cengiz | elle | yok (örtü,kavis) | +146 | 1.45% | var | 0 | yeni | 2.55 |
| curie | elle | var | +144 | 1.32% dar | var | 0 | yeni | 2.80 |
| deniz | oto | yok (gözlük) | +68 | 1.45% | var | 0 | G31b | 2.55 |
| dervis | oto | yok (örtü,kavis) | +112 | 1.45% | **yok** | 0 | G31b | 2.55 |
| deveci | oto | var | +146 | 1.45% | var | 0 | G31b | 2.55 |
| diyojen | oto | yok (taşma) | +42 | 1.44% dar | **yok** | 4 | yeni | 2.57 |
| dragan | oto | yok (kavis) | +114 | 1.45% | **yok** | 0 | G31b | 2.55 |
| ece | elle | yok (taşma) | +86 | 1.45% | var | 3 | yeni | 2.55 |
| edirneli_kadin | oto | var | +148 | 1.24% | var | 0 | G31b | 2.99 |
| edison | elle | var | +146 | 1.45% | var | 0 | yeni | 2.55 |
| einstein | oto | var | +144 | 1.45% | var | 0 | yeni | 2.55 |
| evliya | oto | var | +144 | 1.45% | var | 0 | yeni | 2.55 |
| fatih | oto | yok (örtü) | +144 | 1.45% | var | 0 | yeni | 2.55 |
| fesli_efendi | oto | var | +114 | 1.45% | **yok** | 25 | G31b | 2.55 |
| firuz | elle | yok (örtü,kavis) | +148 | 1.44% dar | var | 0 | G31b | 2.57 |
| fotrlu_1920 | oto | var | +142 | 1.42% dar | var | 0 | yeni | 2.60 |
| gagarin | oto | var | +114 | 1.08% dar | **yok** | 3 | yeni | 3.00 |
| galata_balikci | oto | var | +148 | 1.45% | var | 0 | yeni | 2.55 |
| galata_ikiz | oto | var | +140 | 1.45% | var | 0 | G31b | 2.55 |
| galata_noter | elle | yok (gözlük) | +70 | 1.25% dar | var | 1 | G31b | 2.96 |
| galata_sarapci | oto | var | +148 | 1.45% | var | 0 | G31b | 2.55 |
| galileo | elle | yok (örtü,kavis) | +148 | 1.28% dar | var | 5 | G31b | 2.88 |
| giustiniani | elle | var | +144 | 1.45% | var | 0 | yeni | 2.55 |
| giustiniani2 | elle | var | +148 | 1.38% dar | var | 1 | G31b | 2.68 |
| grant | oto | var | +112 | 1.45% | **yok** | 0 | G31b | 2.55 |
| gurani | oto | yok (taşma) | +70 | 1.24% dar | var | 1 | G31b | 2.98 |
| hacli_sovalye | oto | yok (örtü,kavis) | +148 | 0.86% dar | var | 0 | G31b | 3.00 |
| halil | elle | var | +144 | 1.40% dar | var | 0 | G31b | 2.65 |
| hamal | oto | var | +114 | 1.45% | **yok** | 1 | yeni | 2.55 |
| hasan | oto | var | +148 | 1.45% | var | 0 | yeni | 2.55 |
| hikmet | elle | yok (gözlük) | +72 | 1.45% | var | 0 | yeni | 2.25 |
| hikmet_genc | oto | yok (gözlük) | +42 | 1.45% | **yok** | 0 | yeni | 2.55 |
| huseyin | oto | var | +146 | 1.45% | var | 0 | yeni | 2.55 |
| imparator | elle | var | +146 | 1.45% dar | var | 2 | yeni | 2.35 |
| isidoros | elle | var | +148 | 1.24% dar | var | 1 | G31b | 3.00 |
| ismail_hamza | oto | var | +146 | 1.45% | var | 0 | yeni | 2.55 |
| kadri | oto | var | +146 | 1.39% dar | var | 0 | yeni | 2.66 |
| kanuni | elle | var | +142 | 1.45% | var | 0 | yeni | 2.55 |
| karaca_bey | oto | var | +112 | 1.45% | **yok** | 1 | G31b | 2.55 |
| kasim | oto | yok (taşma) | +76 | 1.45% | var | 0 | G31b | 2.55 |
| kleopatra | oto | var | +144 | 1.24% dar | var | 0 | G31b | 2.99 |
| kolomb | oto | var | +148 | 1.01% dar | var | 0 | G31b | 3.00 |
| kukuletali | elle | yok (örtü,kavis) | +110 | 1.45% | **yok** | 1 | yeni | 2.55 |
| kurye | oto | var | +146 | 1.45% | var | 2 | G31b | 2.55 |
| latin_halk_1 | oto | var | +110 | 1.20% dar | **yok** | 0 | G31b | 3.00 |
| latin_halk_2 | oto | yok (örtü,kavis) | +110 | 1.45% | **yok** | 0 | G31b | 2.55 |
| latin_kaptan_c | oto | var | +112 | 1.45% | **yok** | 0 | yeni | 2.55 |
| latin_kaptan_v | oto | var | +116 | 1.34% dar | **yok** | 0 | G31b | 2.76 |
| leon | oto | var | +108 | 1.45% | **yok** | 2 | G31b | 2.55 |
| leonardo | elle | var | +146 | 1.45% | var | 0 | yeni | 2.55 |
| lutfi | oto | var | +146 | 1.45% | var | 0 | G31b | 2.55 |
| macar_elci | oto | var | +146 | 1.41% dar | var | 0 | G31b | 2.63 |
| marcopolo | oto | var | +144 | 1.45% | var | 0 | G31b | 2.55 |
| mimarsinan | oto | var | +148 | 1.32% dar | var | 0 | G31b | 2.81 |
| minotto | oto | var | +116 | 1.45% | **yok** | 0 | G31b | 2.55 |
| mozart | oto | var | +144 | 1.45% | var | 0 | yeni | 2.55 |
| mudur | oto | var | +142 | 1.45% | var | 0 | G31b | 2.55 |
| napolyon | elle | var | +148 | 1.44% dar | var | 0 | yeni | 2.57 |
| nasreddin | oto | var | +146 | 1.45% | var | 0 | yeni | 2.55 |
| newton | oto | var | +144 | 1.45% | var | 0 | G31b | 2.55 |
| nihat | elle | yok (gözlük) | +76 | 1.16% dar | var | 0 | yeni | 3.00 |
| niko | elle | var | +110 | 1.45% | **yok** | 0 | yeni | 2.55 |
| niko2 | elle | yok (örtü,kavis) | +114 | 1.45% | **yok** | 0 | G31b | 2.55 |
| notaras | oto | var | +112 | 1.45% | **yok** | 1 | G31b | 2.55 |
| novo_madenci | oto | yok (taşma) | +44 | 1.45% | **yok** | 5 | yeni | 2.55 |
| ordu_pazarci | oto | yok (örtü) | +146 | 1.45% | var | 0 | yeni | 2.55 |
| osm_cocuk | oto | yok (örtü) | +144 | 1.45% | var | 0 | G31b | 2.55 |
| osm_esir | oto | var | +144 | 1.45% | var | 0 | yeni | 2.55 |
| osm_kalpak | oto | var | +114 | 1.00% dar | **yok** | 0 | G31b | 3.00 |
| osm_sarikli_er | oto | var | +148 | 1.11% dar | var | 1 | G31b | 3.00 |
| osm_sarikli_sivil | oto | var | +146 | 1.45% | var | 2 | yeni | 2.55 |
| osm_ulema | oto | var | +144 | 1.45% | var | 0 | yeni | 2.55 |
| osmanli_isci | oto | var | +144 | 1.45% | var | 0 | G31b | 2.55 |
| radu | elle | var | +146 | 1.14% dar | var | 0 | G31b | 3.00 |
| rehber_2187 | oto | var | +152 | 1.45% | var | 2 | G31b | 2.55 |
| rehber_2187b | oto | yok (taşma) | +70 | 1.45% | var | 34 | G31b | 2.55 |
| rizzo | oto | var | +110 | 1.15% dar | **yok** | 0 | G31b | 3.00 |
| robot_stajyer | **yüz yok** (göz arası 0.008) | – | – | – | – | – | – | – |
| roma_lejyoner | oto | yok (kavis) | +144 | 0.62% dar | var | 0 | G31b | 3.00 |
| roma_senator | oto | var | +148 | 1.45% dar | var | 0 | yeni | 2.56 |
| s1977_cocuk | oto | var | +146 | 1.45% | var | 0 | G31b | 2.55 |
| s1977_erkek | oto | var | +144 | 1.27% dar | var | 0 | yeni | 2.92 |
| s1977_kadin | oto | yok (taşma) | +68 | 1.45% | var | 24 | yeni | 2.55 |
| s2026_erkek | oto | var | +146 | 1.45% | var | 0 | yeni | 2.55 |
| s2026_kadin | oto | var | +144 | 1.45% | var | 0 | G31b | 2.55 |
| saniye | oto | yok (gözlük) | +72 | 1.45% | var | 1 | G31b | 2.55 |
| sehzade | oto | var | +142 | 1.45% | var | 1 | yeni | 2.55 |
| sehzade2 | oto | var | +146 | 1.45% | var | 0 | G31b | 2.55 |
| servis_soforu | elle | var | +146 | 1.45% | var | 0 | yeni | 2.55 |
| sezar | oto | var | +148 | 1.34% dar | var | 0 | G31b | 2.77 |
| sfrancis | oto | var | +132 | 1.45% | **yok** | 0 | yeni | 2.55 |
| shakespeare | oto | var | +142 | 1.45% | var | 3 | yeni | 2.55 |
| sipahi | oto | yok (örtü) | +140 | 1.45% | var | 1 | G31b | 2.55 |
| sokrates | oto | yok (taşma) | +72 | 1.37% dar | var | 4 | G31b | 2.70 |
| sorucu_aga | oto | yok (taşma) | +68 | 1.45% | var | 0 | G31b | 2.55 |
| tellal | elle | var | +148 | 1.35% dar | var | 0 | G31b | 2.74 |
| tesla | oto | var | +146 | 1.43% dar | var | 1 | G31b | 2.58 |
| theodoros | oto | var | +142 | 1.45% | var | 0 | yeni | 2.55 |
| tolga | elle | var | +140 | 1.45% | var | 0 | yeni | 2.55 |
| tolga2 | elle | var | +144 | 1.45% | var | 0 | G31b | 2.35 |
| tolga_fessiz | oto | var | +140 | 1.45% | var | 0 | yeni | 2.55 |
| tolga_kaftan | oto | var | +144 | 1.34% dar | var | 3 | G31b | 2.77 |
| tolga_pijama | oto | var | +152 | 1.45% | var | 0 | G31b | 2.55 |
| topcubasi | oto | var | +142 | 1.45% | var | 0 | G31b | 2.55 |
| tuccar | oto | yok (taşma) | +40 | 1.45% | **yok** | 14 | yeni | 2.55 |
| ulak | oto | var | +146 | 1.45% | var | 1 | G31b | 2.55 |
| urban | oto | var | +146 | 1.45% | var | 0 | yeni | 2.55 |
| usta_mahmud | oto | var | +144 | 1.45% | var | 6 | G31b | 2.55 |
| venedik_denizci | oto | var | +142 | 1.45% | var | 0 | yeni | 2.55 |
| venedik_terzi | oto | yok (gözlük) | +74 | 1.45% | var | 2 | G31b | 2.55 |
| vezir | oto | var | +140 | 1.45% | var | 1 | G31b | 2.55 |
| vezir2 | oto | var | +142 | 1.45% | var | 1 | G31b | 2.55 |
| vlad | oto | yok (örtü,kavis) | +112 | 1.33% dar | **yok** | 0 | G31b | 2.78 |
| vlad_cocuk | elle | var | +114 | 1.16% dar | **yok** | 3 | G31b | 3.00 |
| yakovos | elle | var | +116 | 1.07% dar | **yok** | 0 | yeni | 3.00 |
| zaganos | oto | var | +144 | 1.45% | var | 0 | G31b | 2.55 |

## Testler
- **PARSECHECK PASS** (393 betik) `test/parse.txt`.
- **YUZTEST PASS hata=0 model=156 yuzlu=154** `test/yuzaudit.txt` (uv2=1, maske > 0 hepsinde).
- **YUZTASMA_TOPLAM FAIL** piksel=362 (sıfır 103, küçük 46, büyük 5) `test/yuztasma.txt`.
- **KAPAKTEST FAIL** (yukarıda) `test/kapak.txt`; araç denetimi `test/kapak_denetim.txt` (107 ok).
- **KONTURTEST FAIL** (29/40 bakış 0) `test/kontur.txt`.
- **IFADETEST** (bilgi) `test/ifade_olc*.txt`.
- **Bölümler** (`test/bolumler_gderi.txt`): GDERI=1 ×1 varsayılan + `=next`: 3, 12, 13, 20, 26, 26o, 30o, 31o, 9, 6 — 19/20
  PASS; **31o `=next` FAIL (err=5)**: yüz kapalıyken (GDERI_YUZ0=1) ve GDERI=0'da (kadro modeli yok) da FAIL — önceden var,
  bu işle ilgisiz. GDERI=0: 1, 3, 9, 13, 26 PASS. SCRIPT ERROR 0.
- **Başarım** (`test/basarim_yuzperf_*.txt`, 26, başsız): yüz güncellemesi 1 → 15–79 µs/kare (G31b 320 µs); işlem süresi
  kare başına 13–14 ms ↔ 14–15 ms (gürültü içinde); çizim çağrısı değişmez.

## Hâlâ kötü olanlar
- **Kapak rengi (ΔE)**: motor içinde kapak, ışıklı elmacıktan ~27 L koyu; kapak üstü tenle medyan ΔE 15,7. Toon ışığında
  kapak normali elmacık kadar ışık almıyor; köşe rengi yalnız koyultabildiği için kapak dokudan açık tutulamıyor. Görünüş:
  bordo/gri "oyuk" yok, ten renginde, ama yakın planda düz ve hafif solgun bir yama gibi; üst kenar deri kesişiminde tırtıklı
  (`kare/kirpma/`). Kenar kontrastı 84/214.
- **Ağız tam açıkken köşede lacivert üçgen** (tolga2 sahip_04): cep, açıklığın üst köşelerini örtmüyor; kafanın iç arka
  yüzlerinin konturu görünüyor. Konuşma çarpanıyla ağız daha sık tam açıldığı için daha sık görünür. Düzeltme aracın perde
  biçiminde (köşe sırası yukarı/içe) ve bütün kadronun yeniden koşmasını gerektiriyor; yapılmadı.
- **İmparator'da açık gözün iç köşesinde ten rengi benek** (sahip_07): kapak kök sırası 3/4'e yakın bakışta iç köşedeki
  girintiden görünüyor (G31b'de aynı yerde koyu benek vardı; artık ten renginde).
- **YUZTASMA ≠ 0**: 51 model (5 büyük, yukarıda). Çoğu ağız kapalı `uzgun`/`gulumse` 45°'de köşede.
- **Fatih ve niko2'de kırpma yok** (örtü/kavis); önemli 20'den iki ana karakter.
- **Kontur**: cavus'un bıyık uçları, hikmet'in gözlük sapı, kadri/biz_kadin'de az sayıda piksel; Fatih'in sarığında ve
  şapka/miğferlerde iç kontur çizgileri (yüz maskesi dışı, G31b'de de var).
- **Ağız köşesi ifadesi**: gülümse/üzgün köşe kayması G31b'de kaldı; oyundaki duygu ağırlığıyla ve otomatik nirengili
  modellerde 0,06 ipd tutmuyor. Okunurluk esas olarak kaşlardan (`kare/duygu_karsilastirma.jpg`, `sahip_09`).
- **Konuşma**: hikmet, imparator, mutlu fatih sesli ortalaması %1,23–1,30 (hedef ≤ %1,2).
- Ortam: kap bir kez yeniden başladı (çalışma ve gönderilmiş kayıt etkilenmedi); bölüm testlerinin son dört koşusu yeniden
  koşuldu. İçe aktarma G31b yolu (geçici `.gdignore`, kayda girmedi).

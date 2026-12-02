# G29 Faz 0: ev modelleri ölçü tablosu

Kaynak: `tests/_ev29/olcum.tscn` (godot --headless, `-- sinif=1`), tablo `tests/_ev29/olcum_tablo.py`. Oyundaki ölçü: ev2 katalog `gercek` ölçeğiyle (GModel.gercek_hedef, `ref`), ev3 ölçek 1.
Saçak: çatı ızgarasında (9×9 aşağı ışın) kenar sırasının ortancası; sırt: en yüksek; düz: üst yüzeylerin %20–%80 aralığı < 0,5 m. Yüz: dört yönden yarı yükseklikte (≤ 1,5 m) ortadan ışınla cephe düzlemi (model ekseninde).
Pencere/kapı noktaları ev2'de geometriden ölçülemez (doku resmi); ev3'te pencere levhaları ışınla cephe yüzüne çekilir (`IstEvModel.cephe_z`).

## ev3 (v2 şehri için asıl girdi)

| ad | en×boy×derin (m) | saçak | sırt | düz | kaynak (v, tip) | üye | oran |
|---|---|---|---|---|---|---|---|
| ev3_004 | 10.90×7.65×9.80 | 6.15 | 7.64 |  | 6.0 sira | 1 | {'x_y': 0.99, 'z_y': 1.051} |
| ev3_010 | 4.90×5.25×7.80 | 3.75 | 5.24 |  | 4.0 sira | 1 | {'x_y': 0.961, 'z_y': 1.05} |
| ev3_020 | 4.90×6.30×9.80 | 3.59 | 4.82 |  | 7.0 sira | 3 | {'x_y': 1.038, 'z_y': 1.093} |
| ev3_022 | 4.90×8.70×7.11 | 6.58 | 8.70 |  | 0.0 sira | 1 | {'x_y': 0.956, 'z_y': 0.987} |
| ev3_025 | 4.20×5.98×8.96 | 5.93 | 5.93 | evet | 27.0 sira~dam | 1 | {'x_y': 1.014, 'z_y': 1.088} |
| ev3_026 | 4.90×7.64×9.80 | 6.24 | 7.41 |  | 25.0 sira | 3 | {'x_y': 1.065, 'z_y': 1.155} |
| ev3_037 | 5.20×3.59×6.90 | 3.51 | 3.51 | evet | 46.0 sira~dam | 3 | {'x_y': 0.986, 'z_y': 0.991} |
| ev3_038 | 5.90×6.31×7.80 | 3.70 | 5.31 |  | 46.0 sira | 2 | {'x_y': 0.963, 'z_y': 1.019} |
| ev3_047 | 5.20×4.09×8.90 | 3.58 | 3.58 | evet | 12.0 sira | 1 | {'x_y': 1.106, 'z_y': 1.019} |
| ev3_048 | 5.90×5.24×9.80 | 3.78 | 5.22 |  | 10.0 sira | 2 | {'x_y': 1.013, 'z_y': 1.116} |
| ev3_058 | 6.52×6.30×10.90 | 3.75 | 4.88 |  | 15.0 sira | 1 | {'x_y': 0.985, 'z_y': 1.067} |
| ev3_059 | 5.90×5.24×10.80 | 4.04 | 5.24 |  | 13.0 sira | 2 | {'x_y': 0.996, 'z_y': 1.052} |
| ev3_063 | 5.90×8.70×11.10 | 6.52 | 7.81 |  | 45.0 sira | 1 | {'x_y': 0.99, 'z_y': 1.061} |
| ev3_064 | 5.90×7.64×11.90 | 6.20 | 7.41 |  | 43.0 sira | 2 | {'x_y': 1.01, 'z_y': 1.088} |
| ev3_067 | 5.20×5.98×8.45 | 5.98 | 5.98 | evet | 55.0 sira~dam | 2 | {'x_y': 1.041, 'z_y': 1.042} |
| ev3_068 | 5.90×8.70×8.90 | 6.23 | 8.69 |  | 55.0 sira | 3 | {'x_y': 1.028, 'z_y': 1.087} |
| ev3_071 | 5.90×8.70×10.11 | 6.52 | 7.70 |  | 30.0 sira | 1 | {'x_y': 0.964, 'z_y': 1.043} |
| ev3_072 | 5.90×8.70×10.80 | 6.32 | 8.70 |  | 28.0 sira | 2 | {'x_y': 0.987, 'z_y': 1.071} |
| ev3_074 | 5.90×11.40×11.80 | 9.03 | 10.19 |  | 61.0 sira | 3 | {'x_y': 1.013, 'z_y': 1.043} |
| ev3_084 | 6.90×6.30×8.80 | 3.71 | 6.30 |  | 49.0 sira | 3 | {'x_y': 0.974, 'z_y': 1.009} |
| ev3_093 | 6.20×4.08×9.90 | 3.63 | 4.08 | evet | 18.0 sira | 1 | {'x_y': 1.008, 'z_y': 0.954} |
| ev3_094 | 6.90×6.30×10.80 | 3.60 | 6.30 |  | 16.0 sira | 2 | {'x_y': 0.989, 'z_y': 1.057} |
| ev3_100 | 6.90×7.64×11.80 | 6.29 | 7.39 |  | 34.0 sira | 3 | {'x_y': 1.028, 'z_y': 1.139} |
| ev3_102 | 6.90×8.70×7.80 | 6.09 | 8.70 |  | 1.0 sira | 1 | {'x_y': 0.932, 'z_y': 0.994} |
| ev3_106 | 6.90×8.70×8.11 | 6.28 | 7.60 |  | 60.0 sira | 1 | {'x_y': 0.958, 'z_y': 0.931} |
| ev3_107 | 6.20×5.98×8.18 | 5.80 | 5.87 | evet | 58.0 sira~dam | 2 | {'x_y': 1.08, 'z_y': 1.074} |
| ev3_108 | 6.90×8.70×8.80 | 6.37 | 7.66 |  | 58.0 sira | 2 | {'x_y': 0.963, 'z_y': 1.028} |

## ev2 (32 serbest model; istem ölçüsü ile oyundaki ölçü)

| ad | tür | kat | istem uzun×kısa×boy | oyunda x×y×z (m) | boy farkı | kısa kenar farkı | saçak | sırt | düz | yüz +z/−z/+x/−x | üçgen |
|---|---|---|---|---|---|---|---|---|---|---|---|
| ev1_dar_moloz | sira | 1.0 | 8.0×4.0×4.3 | 8.00×10.04×6.58 | +133% | +64% | 9.05 | 10.04 |  | 2.82/-2.88/3.16/-3.19 | 3233 |
| ev1_genis_tastugla | sira | 1.0 | 10.0×8.0×4.5 | 7.73×7.50×10.00 | +67% | -3% | 4.51 | 7.28 |  | 4.54/-4.9/3.14/-3.34 | 3735 |
| ev1_kerpic_dam | dam | 1.0 | 6.0×5.0×3.6 | 6.00×4.66×5.13 | +29% | +3% | 4.45 | 4.64 | evet | 2.47/-2.47/2.44/-2.91 | 2682 |
| ev1_orta_badana | sira | 1.0 | 9.0×6.0×4.3 | 7.52×5.72×9.00 | +33% | +25% | 4.15 | 5.52 |  | 4.29/-4.34/2.19/-3.32 | 2948 |
| ev1_orta_dam | dam | 1.0 | 7.0×7.0×4.0 | 5.44×4.92×7.00 | +23% | -22% | 4.32 | 4.73 | evet | 2.49/-3.4/2.1/-2.58 | 3192 |
| ev2_dar_badana | sira | 2.0 | 9.0×4.5×7.2 | 9.00×10.15×6.02 | +41% | +34% | 7.81 | 9.94 |  | 2.87/-2.87/3.13/-3.98 | 4331 |
| ev2_dar_tastugla | sira | 2.0 | 8.0×4.0×7.2 | 8.00×10.51×5.74 | +46% | +44% | 9.51 | 10.50 |  | 2.54/-2.54/2.56/-3.79 | 4558 |
| ev2_genis_balkon | sira | 2.0 | 10.0×7.0×7.5 | 7.81×8.63×10.00 | +15% | +12% | 7.05 | 8.62 |  | 4.67/-4.67/2.77/-3.38 | 5019 |
| ev2_genis_tastugla | sira | 2.0 | 11.0×8.0×7.5 | 8.89×10.14×11.00 | +35% | +11% | 8.78 | 10.05 |  | 5.03/-5.03/3.46/-3.46 | 4732 |
| ev2_kisa | sira | 2.0 | 6.0×5.0×7.0 | 6.00×5.98×4.70 | -15% | -6% | 4.75 | 5.98 |  | 2.22/-2.21/2.14/-2.27 | 3076 |
| ev2_kisa_ahsap | sira | 2.0 | 7.0×6.0×7.0 | 7.00×8.00×6.34 | +14% | +6% | 6.98 | 8.00 |  | 2.96/-2.94/2.36/-2.9 | 3236 |
| ev2_kose | kose | 2.0 | 8.0×7.0×7.4 | 7.62×8.83×8.00 | +19% | +9% | 7.43 | 8.49 |  | 3.01/-2.98/2.96/-3.03 | 4681 |
| ev2_orta_ahsap | sira | 2.0 | 10.0×6.0×7.2 | 9.58×10.85×10.00 | +51% | +60% | 9.19 | 10.84 |  | 4.72/-4.75/2.73/-3.77 | 3587 |
| ev2_orta_moloz | sira | 2.0 | 9.0×6.0×7.2 | 9.00×9.85×8.54 | +37% | +42% | 8.37 | 9.84 |  | 3.96/-3.96/2.7/-3.79 | 3966 |
| ev2_orta_siva | sira | 2.0 | 9.0×6.0×7.2 | 9.00×9.14×7.96 | +27% | +33% | 7.49 | 9.14 |  | 3.72/-3.71/2.82/-3.89 | 4395 |
| ev2_teras | dam | 2.0 | 9.0×6.0×6.7 | 8.15×8.96×9.00 | +34% | +36% | 7.82 | 8.35 |  | 4.3/-4.34/2.69/-3.87 | 3795 |
| ev2k_ambar_ev | zanaat | 1.0 | 10.0×8.0×4.8 | 10.00×6.52×8.43 | +36% | +5% | 5.07 | 6.51 |  | 4.0/-4.0/2.77/-4.65 | 2926 |
| ev2k_demirci_ev | zanaat | 1.0 | 8.0×6.0×4.5 | 8.00×6.37×6.31 | +42% | +5% | 4.54 | 5.91 |  | 2.73/-2.4/3.24/-3.8 | 3676 |
| ev2k_dukkan_ev_1 | dukkan | 2.0 | 9.0×6.0×7.2 | 8.42×10.57×9.00 | +47% | +40% | 8.91 | 10.46 |  | 4.27/-4.25/2.72/-3.65 | 5039 |
| ev2k_dukkan_ev_2 | dukkan | 2.0 | 10.0×5.0×7.2 | 9.72×11.97×10.00 | +66% | +94% | 9.90 | 11.93 |  | 4.41/-4.4/2.59/-4.39 | 4869 |
| ev2k_firin | zanaat | 1.0 | 8.0×6.0×4.5 | 7.03×6.59×8.00 | +46% | +17% | 4.47 | 6.60 |  | 3.64/-2.23/0.81/-2.75 | 3746 |
| ev2k_han | han | 2.0 | 12.0×10.0×7.8 | 9.84×9.93×12.00 | +27% | -2% | 8.27 | 9.56 |  | 5.69/-5.69/4.13/-4.33 | 5703 |
| ev2k_harap_1 | harap | 2.0 | 9.0×6.0×7.0 | 9.00×9.60×8.66 | +37% | +44% | 7.67 | 9.56 |  | 4.09/-4.03/3.28/-4.03 | 4101 |
| ev2k_harap_2 | harap | 1.0 | 8.0×6.0×3.5 | 8.00×7.91×5.68 | +126% | -5% | 5.35 | 7.69 |  | 2.67/-2.73/3.04/-3.4 | 3574 |
| ev2k_konak | konak | 2.0 | 12.0×12.0×7.5 | 12.00×5.85×10.83 | -22% | -10% | 5.27 | 5.81 |  | 5.04/-5.16/5.72/-5.46 | 5815 |
| ev2k_kule_ev | kule | 3.0 | 10.0×5.0×9.8 | 10.00×13.48×8.79 | +38% | +76% | 12.10 | 13.34 |  | 4.14/-3.94/2.99/-3.89 | 4562 |
| ev2k_kulube_1 | kulube | 1.0 | 5.0×4.0×3.4 | 4.19×5.06×5.00 | +49% | +5% | 4.47 | 4.97 |  | 2.37/-2.33/1.54/-2.0 | 2460 |
| ev2k_kulube_2 | kulube | 1.0 | 6.0×5.0×3.4 | 5.42×7.02×6.00 | +106% | +8% | 5.85 | 7.01 |  | 2.48/-2.48/1.43/-1.98 | 2556 |
| ev2k_kulube_3 | kulube | 1.0 | 6.0×6.0×3.2 | 6.00×4.97×4.43 | +55% | -26% | 4.32 | 4.84 | evet | 1.99/-1.97/1.76/-2.82 | 2599 |
| ev2k_latin_evi_1 | latin | 3.0 | 11.0×6.0×9.8 | 11.00×17.19×9.92 | +75% | +65% | 15.90 | 17.18 |  | 4.42/-4.49/4.93/-5.06 | 4793 |
| ev2k_latin_evi_2 | latin | 3.0 | 12.0×7.0×9.8 | 11.33×14.16×12.00 | +44% | +62% | 12.70 | 14.03 |  | 5.67/-5.67/3.78/-3.78 | 5200 |
| ev2k_yanik_ev | harap | 2.0 | 9.0×6.0×6.5 | 6.78×8.61×9.00 | +32% | +13% | 7.23 | 8.56 |  | 4.25/-3.99/2.63/2.63 | 4181 |

## ev2 → eski dünya ve özel yerler (±%12, eksen başına; ya hep ya hiç)

Hedef ölçüler kurucu kodundan (cephe × derinlik × çatı dahil yükseklik). Model ekseni bilinmediği için iki yatay yön de denendi.

| yer | hedef C×D×Y | en iyi ev2 | fark (cephe, derin, boy) | ±%12 |
|---|---|---|---|---|
| CityHouses v0 (uzak şehir, Haliç, Galata görünüşü, CityPlan) | 4.0×6.0×9.3 | ev2k_kulube_2 (x cephe) | +36%, +0%, -25% | tutmaz |
| CityHouses v1 (uzak şehir, Haliç, Galata görünüşü, CityPlan) | 6.0×6.0×9.3 | ev2_kisa_ahsap (x cephe) | +17%, +6%, -14% | tutmaz |
| CityHouses v2 (uzak şehir, Haliç, Galata görünüşü, CityPlan) | 6.0×8.0×12.8 | ev2_dar_tastugla (z cephe) | -4%, +0%, -18% | tutmaz |
| CityHouses v3 (uzak şehir, Haliç, Galata görünüşü, CityPlan) | 8.0×6.0×9.3 | ev1_dar_moloz (x cephe) | +0%, +10%, +7% | TUTAR |
| CityHouses v4 (uzak şehir, Haliç, Galata görünüşü, CityPlan) | 4.0×6.0×6.2 | ev2_kisa (z cephe) | +18%, +0%, -4% | tutmaz |
| CityHouses v5 (uzak şehir, Haliç, Galata görünüşü, CityPlan) | 8.0×8.0×12.8 | ev2k_dukkan_ev_1 (x cephe) | +5%, +12%, -17% | tutmaz |
| CityHouses v6 (uzak şehir, Haliç, Galata görünüşü, CityPlan) | 10.0×8.0×9.6 | ev2_orta_moloz (x cephe) | -10%, +7%, +2% | TUTAR |
| ByzCity._house (hub meydanı) saçak 6.2 | 5.5×5.7×8.0 | ev2k_kulube_2 (x cephe) | -1%, +5%, -12% | tutmaz |
| ByzCity._house (hub meydanı) saçak 7.0 | 5.5×5.7×8.8 | ev2k_kulube_2 (x cephe) | -1%, +5%, -20% | tutmaz |
| ByzCity._house (hub meydanı) saçak 6.6 | 5.5×5.7×8.4 | ev2k_kulube_2 (x cephe) | -1%, +5%, -16% | tutmaz |
| ByzCity._house (hub meydanı) saçak 7.4 | 5.5×5.7×9.2 | ev2_kisa_ahsap (z cephe) | +15%, +23%, -13% | tutmaz |
| fallen_city._house (31o) L5.00 h6.0 | 5.0×6.0×7.5 | ev2k_kulube_2 (x cephe) | +8%, +0%, -6% | TUTAR |
| fallen_city._house (31o) L5.00 h7.6 | 5.0×6.0×9.1 | ev2k_kulube_2 (x cephe) | +8%, +0%, -23% | tutmaz |
| fallen_city._house (31o) L6.25 h6.0 | 6.2×6.0×7.5 | ev2k_kulube_2 (z cephe) | -4%, -10%, -6% | TUTAR |
| fallen_city._house (31o) L6.25 h7.6 | 6.2×6.0×9.1 | ev2_kisa_ahsap (x cephe) | +12%, +6%, -12% | tutmaz |
| fallen_city._house (31o) L7.50 h6.0 | 7.5×6.0×7.5 | ev2_kisa_ahsap (x cephe) | -7%, +6%, +7% | TUTAR |
| fallen_city._house (31o) L7.50 h7.6 | 7.5×6.0×9.1 | ev1_dar_moloz (x cephe) | +7%, +10%, +10% | TUTAR |
| galata.gd ön sıra Kit.house 4m 2 kat | 4.0×6.0×8.4 | ev2_kisa (z cephe) | +18%, +0%, -29% | tutmaz |
| galata.gd ön sıra Kit.house 4m 3 kat | 4.0×6.0×11.6 | ev2k_kulube_2 (x cephe) | +36%, +0%, -39% | tutmaz |
| galata.gd ön sıra Kit.house 6m 2 kat | 6.0×6.0×8.4 | ev2_kisa_ahsap (x cephe) | +17%, +6%, -5% | tutmaz |
| galata.gd ön sıra Kit.house 6m 3 kat | 6.0×6.0×11.6 | ev2_kisa_ahsap (x cephe) | +17%, +6%, -31% | tutmaz |
| galata.gd ön sıra Kit.house 8m 2 kat | 8.0×6.0×8.4 | ev2k_harap_2 (x cephe) | +0%, -5%, -6% | TUTAR |
| galata.gd ön sıra Kit.house 8m 3 kat | 8.0×6.0×11.6 | ev2_dar_tastugla (x cephe) | +0%, -4%, -9% | TUTAR |
| galata.gd house_face 5.0×6.5 | 5.0×7.0×8.0 | ev2k_harap_2 (z cephe) | +14%, +14%, -1% | tutmaz |
| galata.gd house_face 5.0×10.5 | 5.0×7.0×12.0 | ev2_dar_tastugla (z cephe) | +15%, +14%, -12% | tutmaz |
| galata.gd house_face 7.5×6.5 | 7.5×7.0×8.0 | ev2_kisa_ahsap (x cephe) | -7%, -9%, +0% | TUTAR |
| galata.gd house_face 7.5×10.5 | 7.5×7.0×12.0 | ev1_dar_moloz (x cephe) | +7%, -6%, -16% | tutmaz |
| petrion._house h3.2 | 8.0×7.0×4.7 | ev1_orta_badana (z cephe) | +12%, +7%, +22% | tutmaz |
| petrion._house h6.4 | 8.0×7.0×7.9 | ev2_kose (z cephe) | +0%, +9%, +12% | TUTAR |

Yer özeti (ya hep ya hiç: yerin bütün ev ölçüleri tutmalı):

- `CityHouses`: 2/7 ölçü tutar → prosedürel kalır
- `ByzCity._house`: 0/4 ölçü tutar → prosedürel kalır
- `fallen_city._house`: 4/6 ölçü tutar → prosedürel kalır
- `galata.gd`: 3/10 ölçü tutar → prosedürel kalır
- `petrion._house`: 1/2 ölçü tutar → prosedürel kalır

## v2 sınıfları (IstEvModel.sinif: cephe|saçak|derinlik|tip|over|çatı|merdiven)

Bütün v2 varyantları × tipler: 1092 (v, tip) → 481 sınıf. Şehirde kullanılan alt küme (kit: 363 → 171) şehir kurulunca `EV29 model_iste` satırlarıyla basılır (docs/_kanit_ev29/harita.md).

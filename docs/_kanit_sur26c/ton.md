# G26c ton eşitlemesi (DÜZELTME 7: tek SUR_TON / doygunluk; ΔRGB ≤ %6, gündüz ve gece aynı karede)

Ölçüm: `tests/_sur26c/sur_kare.tscn -- ton=1 [gece=1]`. Kamera Marmara dilimi (v2, `marmara_suru_73`) kule önünde, 22 m
denizden, 2 m yükseklikte; aynı karede model kulenin deniz yüzünden 12 nokta, yanındaki prosedürel gövdenin (sur_doku) deniz
yüzünden 12 nokta, her biri 9×9 piksel ortalaması. Örnek noktaları kareye işaretli: `kare/marmara/sonra_ton_gunduz.jpg`,
`sonra_ton_gece.jpg` (kırmızı: kule, mavi: gövde). Ölçüt: max |ΔR,ΔG,ΔB| / gövde parlaklığı ≤ 0,06; gece neredeyse siyah yüzde
(parlaklık < 0,1) mutlak fark ≤ 0,03.

Not: ilk ölçümlerde (aşağıdaki 1–4) örnek noktaları ekranda kaymıştı (`unproject_position` proje gerdirme tabanında, kare
pencere ölçüsünde); 5'ten itibaren ölçekli. 1–4 yalnız tarihçe.

| # | kural | SUR_TON | SUR_DOY | kule | gövde | fark | sonuç |
|---|---|---|---|---|---|---|---|
| önce | prosedürel kule (deniz suru kalemi), taban kodu | — | — | b19a72 | b59869 | %5,8 | PASS (bugünkü) |
| 5 | model GorselDil'den muaf (`birlik_yok`), çarpansız | 1,0 · 1,0 · 1,0 | 1,0 | decaa5 | ba9663 | %45,8 | FAIL (model soluk gri-krem, gövde sıcak bej) |
| 6 | muaf | 0,84 · 0,75 · 0,60 | 1,0 | c79f5d | ba9663 | %9,3 | FAIL |
| 7 | muaf | **0,78 · 0,71 · 0,635** | 1,0 | bb9765 | ba9663 | **%1,9** | PASS |
| 7 gece | muaf, gece ek çarpanı yok, emisyon (ay tabanı) var | 0,78 · 0,71 · 0,635 | 1,0 | 060813 | 020306 | mutlak 0,05 | FAIL (model ay ışığı tabanıyla parlıyor, gövde simsiyah) |
| 8 gece | emisyonsuz, SUR_GECE 1,0 | | | 02040b | 020306 | mutlak 0,02 | (mavi fazla) |
| 9 gece | emisyonsuz, **SUR_GECE 0,9 · 0,8 · 0,55** | | | 020306 | 020306 | mutlak 0,000 | PASS |
| son gündüz | 7 + 9 (son kod; kareler `sonra_*`) | 0,78 · 0,71 · 0,635 | 1,0 | b69262 | bb9864 | %4,4 | PASS |

Kural notu: v2'nin görsel dil kuralı ("tas": doygunluk tavanı 0,34, parlaklık 0,2–0,8) model dokusunu gri-kreme çekiyordu;
prosedürel sur taşı kendi gölgelendiricisinde (sur_doku) daha sıcak ve doygun. Kural altında SUR_TON çarpanı neredeyse etkisiz
(mavi 0,77 → 0,62 düşürülünce ölçülen mavi yalnız %5 düştü). Bu yüzden kit modelleri kuraldan muaf; tek ton kitin kendi
malzemesinde (`SurKit._kit_mat_of`): albedo × SUR_TON (GModel `ton` anahtarı), gece × SUR_GECE. Model dokusunun kendisi
(taş blokları, tuğla hatılı, pencere) değişmez.

Gece notu: prosedürel sur bu açıda (deniz yüzü, ay arkada) gece neredeyse siyah çiziliyor (bugünkü durum); model aynı
ortam ışığını alır, ayrıca ay tabanı (emisyon) almaz.

# G29b "model iste" (dosyaya eklenerek büyür; her eklemede gönderilir)

Biçim: ad · ölçü · tarif · temsilci · neden. Oturtma kuralı ev3 ile aynı (taban ortası, zemin y≈0, cephe +z, ölçek 1).

## Faz 0 — ByzCity meydan evleri (hub: 6, 10h, 12b, 13, 23, 24; KARARLARIM 4)

Kaynak: `scripts/level/byz_city.gd:762` `_house(pos, length=5.5, depth=5.0, height, front, idx)`, `_build_street` (`:898`) `heights = [6.2, 7.0, 6.6, 7.4]`, cadde boyunca iki sıra × 4 ev.
Çarpışma: zemin kat kutusu 5,5 (cephe) × 3,0 × 5,0; üst kat kutusu cumbalı (+0,7 sokağa) 5,5 × (H−3,0) × 5,7; kiremit prizma H → H+1,8 (sırt cephe+cumba ortasında). Saçak çıkıntısı 0,5 (görüntü).
Neden: ev3'te 5,5 m cepheli sınıf yok; en yakın ev3 sınıfı `5.0|5.8|…`/`6.0|5.8|…` üst kat bandı 2,8 m — 7,0/7,4 m evlerde üst bant 4,0/4,4 m (eğme %20 sınırını aşar: +%43/+%57). 6,2 ve 6,6 m evler sınırda (+%7/+%21). Hub'da ya hep ya hiç: dört yükseklik de gerekli.

| ad | ölçü (cephe × derinlik × saçak; sırt) | tarif | temsilci |
|---|---|---|---|
| byz_ev_62 | 5,5 × 5,0 (+0,7 cumba) × 6,2; sırt 8,0 | taş zemin kat (kesme taş, iki tuğla bant), sıvalı cumbalı üst kat (ahşap payandalı, 2 kemerli kepenkli pencere), saçaklı oluklu kiremit beşik, mahya cepheye paralel; sokak kapısı zeminde ortada | `byz_city.gd` idx 0 (sol sıra, z=10) |
| byz_ev_66 | 5,5 × 5,0 (+0,7) × 6,6; sırt 8,4 | aynı dil, sıva rengi farklı (gül kurusu) | idx 2 |
| byz_ev_70 | 5,5 × 5,0 (+0,7) × 7,0; sırt 8,8 | aynı dil, üst kat 4,0 m (iki pencere sırası değil, yüksek tek kat) | idx 1 |
| byz_ev_74 | 5,5 × 5,0 (+0,7) × 7,4; sırt 9,2 | aynı dil, üst kat 4,4 m, cumbada üç pencere | idx 3 |

Kare: `ev_kare` temsilci karesi hub sahnesinde alınamadı (ev_kare yalnız v2 dünyası kurar); ölçü yukarıdaki kod satırlarından. Faz B'de pakete gelirse aynı eğme koduyla bağlanır.

## Faz A/D — eğme sınırına ya da sondaya sığmayan sınıflar (ev3 kiti 171 tamamken; son tablo; `docs/_kanit_ev29b/egme_sinif.json`)

Tarif: sınıfın temsilci prosedürel evi "aynı biçim, gerçekçi", oturtulmuş (taban ortası, cephe +z, ölçek 1). Ölçü = çarpışma: cephe L × derinlik D, saçak H; çıkma 0,7 varsa üst kat (kat çizgisi 3,0 m) sokağa 0,7 m taşar; kiremitte sırt H+1,6. Eğme sınırı (KARARLARIM 2): gövde %20, kısa bant 0,35 m, çatı %45. Neden sütunu: mevcut modelin araç satırı (`egme_satirlar.txt`).

| sınıf (L\|H\|D\|tip\|çıkma\|çatı\|merdiven) | (v, tip) | ev (B24) | mevcut model → neden | istek |
|---|---|---|---|---|
| 5.0\|3.4\|6.0\|dukkan\|0.7\|kiremit\|- | 46/dukkan 47/dukkan 48/dukkan | 247 | ev3_032 en=0.042  ust_kat=-0.53 ust_kat=-0.53 ust_kat=-0.53 | ev3_032 düzeltmesi ya da yeni: cephe 5.0 × derinlik 6.0, saçak 3.4, çıkma 0,7 (çıkmanın altı 3,0 m) |
| 7.0\|3.4\|7.0\|dukkan\|0.7\|kiremit\|- | 52/dukkan 53/dukkan 54/dukkan | 182 | ev3_134 en=0.039  ust_kat=-0.52 ust_kat=-0.52 ust_kat=-0.52 | ev3_134 düzeltmesi ya da yeni: cephe 7.0 × derinlik 7.0, saçak 3.4, çıkma 0,7 (çıkmanın altı 3,0 m) |
| 5.0\|3.4\|9.0\|teras\|0.0\|teras\|m | 13/teras 14/teras 15/teras | 118 | ev3_060 z_zemin +20% z_ust +20% | ev3_060 düzeltmesi ya da yeni: cephe 5.0 × derinlik 9.0, saçak 3.4 |
| 4.0\|3.4\|8.0\|dukkan\|0.7\|kiremit\|- | 7/dukkan 8/dukkan | 47 | ev3_015 cikma -0.71m y2 +0.51m | ev3_015 düzeltmesi ya da yeni: cephe 4.0 × derinlik 8.0, saçak 3.4, çıkma 0,7 (çıkmanın altı 3,0 m) |
| 7.0\|3.4\|10.0\|dukkan\|0.0\|duz\|- | 21/dukkan | 31 | ev3_123 en=0.033  ek=0.19 | ev3_123 düzeltmesi ya da yeni: cephe 7.0 × derinlik 10.0, saçak 3.4 |
| 8.0\|3.4\|10.0\|sira\|0.7\|duz\|- | 24/sira | 26 | ev3_159 z_ust +24% cikma +1.96m | ev3_159 düzeltmesi ya da yeni: cephe 8.0 × derinlik 10.0, saçak 3.4, çıkma 0,7 (çıkmanın altı 3,0 m) |
| 6.0\|8.5\|11.0\|dukkan\|0.0\|kiremit\|- | 66/dukkan | 12 | ev3_113 en=0.038  ust_kat=0.16 ek=0.28 | ev3_113 düzeltmesi ya da yeni: cephe 6.0 × derinlik 11.0, saçak 8.5 |
| 5.0\|3.4\|9.0\|dukkan\|0.7\|duz\|- | 15/dukkan | 7 | ev3_052 en=0.029  dam=0.17 | ev3_052 düzeltmesi ya da yeni: cephe 5.0 × derinlik 9.0, saçak 3.4, çıkma 0,7 (çıkmanın altı 3,0 m) |
| 7.0\|8.5\|12.0\|kule\|0.0\|mazgal\|m | 67/kule 68/kule 69/kule | 6 | ev3_148 en=0.137  dam=0.1 dam=0.1 dam=0.1 | ev3_148 düzeltmesi ya da yeni: cephe 7.0 × derinlik 12.0, saçak 8.5 |
| 4.0\|3.4\|8.0\|kule\|0.0\|mazgal\|m | 8/kule 7/kule 9/kule | 1 | ev3_019 z_zemin +24% z_ust +24% | ev3_019 düzeltmesi ya da yeni: cephe 4.0 × derinlik 8.0, saçak 3.4 |
| doku\|4.0\|4.0\|2.2\|kulube\|kiremit | -1/doku:4.0:4.0:2.2:1:kulube | 0 | ev3_009 z_zemin -20%; ev3_028 x -21% z_zemin -34% | mahalle dokusu evi 4.0×4.0, saçak 2.2 (kulube, kiremit çatı); `mahalle_doku.gd` _oge_kur |
| doku\|7.0\|6.0\|3.4\|kulube\|duz | -1/doku:7.0:6.0:3.4:3:kulube | 0 | ev3_027 x +40% y1 +54%; ev3_008 x +73% z_zemin +20% z_ust +20% y1 +52% | mahalle dokusu evi 7.0×6.0, saçak 3.4 (kulube, duz çatı); `mahalle_doku.gd` _oge_kur |

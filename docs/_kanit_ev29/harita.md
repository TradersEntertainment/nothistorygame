# G29 Faz 0: evlerin haritası (yer → kurucu → varyantlar → sayı)

Kaynak: kod okuması (DÜZELTME 11 satırları) + Bölüm 24 başsız koşusu (`EV29`/`ISTEVLER2` satırları, `tests/_ev29/harita.py`).

## Eski dünya ve özel yerler

| yer (bölümler) | kurucu | varyant / ölçü | sayı | not |
|---|---|---|---|---|
| Uzak şehir (SiegeField, 17o–26 kuşatma) | `siege_field.gd:690` → `CityHouses.build` (`city_houses.gd:55-121`, kendi MultiMesh'i) | `CityHouses.VARIANTS` 7 örnek (cephe 4–10 m, derinlik 6–8 m, 1–3 kat × 3,12 m) | `CityPlan.houses_in` (yüzlerce) | `IstSehir.houses` eski dünyada kapalı (`sehir.gd:829, 834`); ev kutuları `CityPlan.in_house`'u besler |
| Haliç / Galata görünüşü / Khalkedon | `horn_world.gd:178, 256, 1103, 1141`, `galata_view.gd` | aynı `CityHouses` | yüzlerce | Khalkedon yalnız uzak kutu (`Scenery.scatter`) |
| Hub meydanı (6, 7, 10h, 12b, 13) | `byz_city.gd:762` `_house` (900-901) | 10 ev, 5,5 × 5 (+0,7 cumba), saçak 6,2/6,6/7,0/7,4, sırt +1,8 | 8 (iki sıra × 4) + `fd.house_face` cepheleri (1616) | hub karesinde v2 evleri + `far_hub` ile birlikte görünür (DÜZELTME 11) |
| Galata (27) | `galata.gd:196-222` `Kit.house` (ön sıra), 341 `house_face` (kutu + cephe) | ön sıra 4/6/8 m × 2–3 kat; arka kutu 5–7,5 × 6,5–10,5 | ~14 + ~20 | Ceneviz evleri; `ist/galata_yapi.gd:249` (v2 Galata) |
| Yanık şehir (31o sokak) | `fallen_city.gd:159` `_house` | L 5–7,5, D 6, h 6–7,6; is / yanık (çatısız) / çökük | ~16 | oyun: moloz, ateş, görünmez sınır kutuları |
| 31o yanık ev (oyun odası) | `chapter31o.gd:419` `_build_burnt_house` | oyuk iç oda, pencere ve delik ölçüleri oyuna bağlı | 1 | oyun seti: model konamaz |
| Petrion (yanan ev bölümü) | `petrion.gd:92, 162` | 8 × 7, h 3,2 / 6,4; yanan ev oyuk (oda, cumba, pencere) | ~16 | oyun seti (yangın odası) |
| v2 Haliç mahallesi | `ist/halic_mahalle.gd:11` | kendi ölçüleri | — | v2 içi, ya hep ya hiç v2 ile |
| v2 güneybatı | `ist/guneybati.gd:625` | kendi ölçüleri | — | v2 içi |
| v2 harabe | `IstEvler.build_harabe` (`sehir.gd:1206, 3638`) | yıkık duvar | — | ev değil (harabe); prosedürel |
| v2 mahalle dokusu | `mahalle_doku.gd:1237` (çiftlik: 7 × 6 × 3,4 teras/kulübe), 1243 (bağ kulübesi 4 × 4 × 2,2) | YENI dışı ölçüler | doku başına | `ev3` sınıfı yok → "model iste" |
| Kit evleri (genel) | `kit.gd:362`, `city_stream.gd:279`, `scenery.gd:222` | Quaternius köy evi | — | eski dünya |
| Kum havuzu | `scripts/kum/katalog.gd:397` (`IstEvler.mesh/shapes`) | v2 örnekleri | — | şehirle aynı eşleme (IstEvModel açıksa) |

## v2 şehri

## Bölüm 24: v2 şehri (IstSehir, sokak.gd dizicisi)

- `EV29 v2 etkin=false bayrak=kural model=0 anahtar=308 eksik_anahtar=308 ev=8336 modelli=0`
- `ISTEVLER2 ev=8324 doku=139 meydan=87 hucre=753`

299 (v, tip) → 144 sınıf, 8324 ev. Tip başına ev: sira 3044, dukkan 1914, kulube 1413, teras 1297, harap 168, firin 164, demirci 154, latin 65, konak 49, kule 32, sira~dam 12, ambar 10, han 2

| sınıf (cephe\|saçak\|derin\|tip\|over\|çatı\|merdiven) | (v, tip) üyeleri | ev sayısı |
|---|---|---|
| 4.0\|2.2\|5.0\|kulube\|0.0\|kiremit\|- | 70/kulube 71/kulube | 924 |
| 4.0\|2.2\|5.0\|kulube\|0.0\|duz\|- | 72/kulube | 488 |
| 5.0\|3.4\|6.0\|sira\|0.7\|kiremit\|- | 46/sira 47/sira | 437 |
| 5.0\|3.4\|6.0\|teras\|0.0\|teras\|m | 46/teras 47/teras 48/teras | 327 |
| 6.0\|5.8\|7.0\|dukkan\|0.7\|kiremit\|- | 58/dukkan 59/dukkan 60/dukkan | 326 |
| 5.0\|3.4\|6.0\|dukkan\|0.7\|kiremit\|- | 46/dukkan 47/dukkan 48/dukkan | 247 |
| 4.0\|5.8\|8.0\|sira\|0.7\|kiremit\|- | 25/sira 26/sira 27/sira | 240 |
| 5.0\|5.8\|7.0\|sira\|0.7\|kiremit\|- | 55/sira 56/sira 57/sira | 239 |
| 4.0\|3.4\|8.0\|sira\|0.7\|kiremit\|- | 7/sira 8/sira 9/sira | 236 |
| 5.0\|3.4\|6.0\|sira\|0.7\|duz\|- | 46/sira~dam 48/sira 48/sira~dam | 211 |
| 6.0\|3.4\|7.0\|sira\|0.7\|kiremit\|- | 49/sira 50/sira 51/sira | 197 |
| 6.0\|5.8\|9.0\|dukkan\|0.7\|kiremit\|- | 31/dukkan 32/dukkan 33/dukkan | 184 |
| 6.0\|3.4\|7.0\|teras\|0.0\|teras\|m | 49/teras 50/teras 51/teras | 182 |
| 7.0\|3.4\|7.0\|dukkan\|0.7\|kiremit\|- | 52/dukkan 53/dukkan 54/dukkan | 182 |
| 7.0\|3.4\|7.0\|teras\|0.0\|teras\|m | 52/teras 53/teras 54/teras | 173 |
| 5.0\|3.4\|8.0\|teras\|0.0\|teras\|m | 10/teras 11/teras 12/teras | 171 |
| 6.0\|3.4\|9.0\|dukkan\|0.7\|kiremit\|- | 16/dukkan 17/dukkan 18/dukkan | 143 |
| 6.0\|5.8\|7.0\|sira\|0.7\|kiremit\|- | 58/sira 59/sira | 131 |
| 6.0\|3.4\|9.0\|teras\|0.0\|teras\|m | 16/teras 17/teras 18/teras | 121 |
| 6.0\|3.4\|7.0\|dukkan\|0.7\|kiremit\|- | 49/dukkan 50/dukkan | 120 |
| 5.0\|3.4\|9.0\|teras\|0.0\|teras\|m | 13/teras 14/teras 15/teras | 118 |
| 6.0\|5.8\|9.0\|sira\|0.7\|kiremit\|- | 31/sira 32/sira 33/sira | 103 |
| 7.0\|5.8\|10.0\|dukkan\|0.7\|kiremit\|- | 37/dukkan 38/dukkan 39/dukkan | 101 |
| 5.0\|3.4\|8.0\|sira\|0.7\|kiremit\|- | 10/sira 11/sira | 98 |
| 6.0\|5.8\|10.0\|sira\|0.7\|kiremit\|- | 34/sira 35/sira 36/sira | 98 |
| 5.0\|3.4\|9.0\|sira\|0.7\|kiremit\|- | 13/sira 14/sira | 96 |
| 7.0\|3.4\|7.0\|sira\|0.7\|kiremit\|- | 52/sira 53/sira | 95 |
| 8.0\|3.4\|10.0\|dukkan\|0.7\|kiremit\|- | 22/dukkan 23/dukkan 24/dukkan | 93 |
| 5.0\|5.8\|9.0\|sira\|0.7\|kiremit\|- | 28/sira 29/sira | 88 |
| 8.0\|5.8\|11.0\|dukkan\|0.7\|kiremit\|- | 40/dukkan 41/dukkan 42/dukkan | 85 |
| 7.0\|3.4\|10.0\|teras\|0.0\|teras\|m | 19/teras 20/teras 21/teras | 79 |
| 7.0\|5.8\|10.0\|sira\|0.7\|kiremit\|- | 37/sira 38/sira 39/sira | 79 |
| 7.0\|3.4\|10.0\|sira\|0.7\|kiremit\|- | 19/sira 20/sira 21/sira | 78 |
| 8.0\|3.4\|10.0\|teras\|0.0\|teras\|m | 22/teras 23/teras 24/teras | 77 |
| 6.0\|5.8\|10.0\|dukkan\|0.7\|kiremit\|- | 34/dukkan 35/dukkan | 76 |
| 7.0\|3.4\|10.0\|dukkan\|0.7\|kiremit\|- | 19/dukkan 20/dukkan | 75 |
| 6.0\|3.4\|9.0\|sira\|0.7\|kiremit\|- | 16/sira 17/sira | 70 |
| 6.0\|3.4\|7.0\|dukkan\|0.0\|duz\|- | 51/dukkan | 68 |
| 6.0\|5.8\|7.0\|sira\|0.0\|kiremit\|- | 60/sira | 67 |
| 8.0\|5.8\|11.0\|sira\|0.7\|kiremit\|- | 40/sira 41/sira 42/sira | 62 |
| 7.0\|3.4\|7.0\|sira\|0.7\|duz\|- | 54/sira | 60 |
| 8.0\|3.4\|10.0\|sira\|0.7\|kiremit\|- | 22/sira 23/sira | 60 |
| 5.0\|5.8\|10.0\|sira\|0.7\|kiremit\|- | 43/sira 44/sira | 55 |
| 5.0\|3.4\|8.0\|sira\|0.7\|duz\|- | 12/sira | 52 |
| 4.0\|3.4\|8.0\|teras\|0.0\|teras\|m | 7/teras 8/teras 9/teras | 49 |
| 4.0\|3.4\|8.0\|dukkan\|0.7\|kiremit\|- | 7/dukkan 8/dukkan | 47 |
| 6.0\|5.8\|10.0\|dukkan\|0.0\|kiremit\|- | 36/dukkan | 41 |
| 5.0\|3.4\|9.0\|sira\|0.0\|kiremit\|- | 15/sira | 38 |
| 6.0\|3.4\|7.0\|firin\|0.0\|kiremit\|- | 49/firin 51/firin | 37 |
| 6.0\|3.4\|9.0\|sira\|0.7\|duz\|- | 18/sira | 35 |
| 5.0\|5.8\|9.0\|sira\|0.0\|kiremit\|- | 30/sira | 34 |
| 7.0\|3.4\|10.0\|dukkan\|0.0\|duz\|- | 21/dukkan | 31 |
| 6.0\|3.4\|7.0\|demirci\|0.0\|kiremit\|- | 49/demirci 51/demirci | 30 |
| 5.0\|3.4\|6.0\|harap\|0.7\|kiremit\|- | 46/harap 47/harap 48/harap | 29 |
| 5.0\|5.8\|10.0\|sira\|0.0\|kiremit\|- | 45/sira | 27 |
| 8.0\|3.4\|10.0\|sira\|0.7\|duz\|- | 24/sira | 26 |
| 7.0\|8.5\|12.0\|dukkan\|0.7\|kiremit\|- | 67/dukkan 68/dukkan 69/dukkan | 25 |
| 10.0\|5.8\|12.0\|konak\|0.7\|kiremit\|- | 79/konak 80/konak | 22 |
| 6.0\|8.5\|11.0\|dukkan\|0.7\|kiremit\|- | 64/dukkan 65/dukkan | 22 |
| 7.0\|3.4\|7.0\|firin\|0.0\|duz\|- | 52/firin 54/firin | 20 |
| 5.0\|8.5\|10.0\|sira\|0.7\|kiremit\|- | 61/sira 62/sira 63/sira | 17 |
| 4.0\|5.8\|8.0\|harap\|0.7\|kiremit\|- | 25/harap 26/harap 27/harap | 15 |
| 7.0\|3.4\|7.0\|demirci\|0.0\|duz\|- | 52/demirci 54/demirci | 15 |
| 6.0\|3.4\|9.0\|firin\|0.0\|duz\|- | 16/firin 18/firin | 14 |
| 6.0\|5.8\|7.0\|harap\|0.7\|kiremit\|- | 58/harap 59/harap 60/harap | 14 |
| 4.0\|3.4\|8.0\|demirci\|0.0\|kiremit\|- | 7/demirci 9/demirci | 13 |
| 4.0\|3.4\|8.0\|dukkan\|0.7\|duz\|- | 9/dukkan | 13 |
| 5.0\|3.4\|8.0\|dukkan\|0.7\|kiremit\|- | 10/dukkan 11/dukkan 12/dukkan | 13 |
| 5.0\|3.4\|9.0\|harap\|0.7\|kiremit\|- | 13/harap 14/harap | 13 |
| 5.0\|5.8\|10.0\|harap\|0.7\|kiremit\|- | 43/harap 44/harap 45/harap | 13 |
| 6.0\|3.4\|9.0\|demirci\|0.0\|duz\|- | 16/demirci 18/demirci | 13 |
| 7.0\|3.4\|10.0\|demirci\|0.0\|kiremit\|- | 19/demirci 21/demirci | 13 |
| 4.0\|3.4\|8.0\|harap\|0.7\|kiremit\|- | 7/harap 8/harap 9/harap | 12 |
| 5.0\|3.4\|6.0\|firin\|0.0\|duz\|- | 46/firin 48/firin | 12 |
| 6.0\|3.4\|7.0\|demirci\|0.0\|duz\|- | 50/demirci | 12 |
| 6.0\|8.5\|11.0\|dukkan\|0.0\|kiremit\|- | 66/dukkan | 12 |
| 7.0\|3.4\|10.0\|firin\|0.0\|kiremit\|- | 19/firin 21/firin | 12 |
| 7.0\|3.4\|7.0\|firin\|0.0\|kiremit\|- | 53/firin | 12 |
| 10.0\|5.8\|12.0\|konak\|0.0\|kiremit\|- | 81/konak | 11 |
| 5.0\|5.8\|7.0\|latin\|0.0\|kiremit\|- | 55/latin 56/latin 57/latin | 11 |
| 6.0\|8.5\|11.0\|kule\|0.0\|mazgal\|m | 64/kule 65/kule 66/kule | 11 |
| 4.0\|5.8\|8.0\|latin\|0.0\|kiremit\|- | 25/latin 26/latin 27/latin | 10 |
| 5.0\|3.4\|6.0\|demirci\|0.0\|duz\|- | 46/demirci 48/demirci | 10 |
| 6.0\|3.4\|9.0\|demirci\|0.0\|kiremit\|- | 17/demirci | 10 |
| 5.0\|3.4\|6.0\|firin\|0.0\|kiremit\|- | 47/firin | 9 |
| 5.0\|5.8\|7.0\|harap\|0.7\|kiremit\|- | 55/harap 56/harap 57/harap | 9 |
| 5.0\|5.8\|9.0\|harap\|0.7\|kiremit\|- | 28/harap 29/harap 30/harap | 9 |
| 6.0\|3.4\|7.0\|firin\|0.0\|duz\|- | 50/firin | 9 |
| 6.0\|3.4\|9.0\|firin\|0.0\|kiremit\|- | 17/firin | 9 |
| 6.0\|5.8\|7.0\|latin\|0.0\|kiremit\|- | 58/latin 59/latin 60/latin | 9 |
| 7.0\|8.5\|12.0\|sira\|0.7\|kiremit\|- | 67/sira 68/sira 69/sira | 9 |
| 12.0\|5.8\|12.0\|konak\|0.0\|kiremit\|- | 84/konak | 8 |
| 12.0\|5.8\|12.0\|konak\|0.7\|kiremit\|- | 82/konak 83/konak | 8 |
| 5.0\|3.4\|6.0\|demirci\|0.0\|kiremit\|- | 47/demirci | 8 |
| 5.0\|3.4\|8.0\|harap\|0.7\|kiremit\|- | 10/harap 11/harap 12/harap | 8 |
| 6.0\|8.5\|11.0\|sira\|0.7\|kiremit\|- | 64/sira 65/sira 66/sira | 8 |
| 8.0\|3.4\|10.0\|firin\|0.0\|duz\|- | 22/firin 24/firin | 8 |
| 5.0\|3.4\|9.0\|dukkan\|0.7\|duz\|- | 15/dukkan | 7 |
| 6.0\|3.4\|7.0\|harap\|0.7\|kiremit\|- | 49/harap 50/harap | 7 |
| 6.0\|3.4\|9.0\|harap\|0.7\|kiremit\|- | 16/harap 17/harap 18/harap | 7 |
| 7.0\|3.4\|10.0\|demirci\|0.0\|duz\|- | 20/demirci | 7 |
| 7.0\|3.4\|7.0\|harap\|0.7\|kiremit\|- | 53/harap 54/harap | 7 |
| 5.0\|5.8\|10.0\|latin\|0.0\|kiremit\|- | 43/latin 44/latin 45/latin | 6 |
| 5.0\|5.8\|7.0\|sira\|0.7\|duz\|- | 55/sira~dam 56/sira~dam | 6 |
| 5.0\|8.5\|10.0\|latin\|0.0\|kiremit\|- | 61/latin 62/latin 63/latin | 6 |
| 6.0\|8.5\|11.0\|latin\|0.0\|kiremit\|- | 64/latin 65/latin 66/latin | 6 |
| 7.0\|3.4\|10.0\|firin\|0.0\|duz\|- | 20/firin | 6 |
| 7.0\|3.4\|10.0\|harap\|0.7\|kiremit\|- | 19/harap 20/harap 21/harap | 6 |
| 7.0\|3.4\|7.0\|demirci\|0.0\|kiremit\|- | 53/demirci | 6 |
| 7.0\|8.5\|12.0\|kule\|0.0\|mazgal\|m | 67/kule 68/kule | 6 |
| 8.0\|3.4\|10.0\|demirci\|0.0\|duz\|- | 22/demirci 24/demirci | 6 |
| 4.0\|3.4\|8.0\|firin\|0.0\|kiremit\|- | 7/firin 9/firin | 5 |
| 5.0\|5.8\|9.0\|latin\|0.0\|kiremit\|- | 28/latin 29/latin 30/latin | 5 |
| 6.0\|3.4\|7.0\|kule\|0.0\|mazgal\|m | 49/kule 50/kule 51/kule | 5 |
| 7.0\|5.8\|10.0\|ambar\|0.0\|kiremit\|- | 37/ambar 38/ambar 39/ambar | 5 |
| 7.0\|5.8\|10.0\|harap\|0.7\|kiremit\|- | 38/harap 39/harap | 5 |
| 8.0\|3.4\|10.0\|demirci\|0.0\|kiremit\|- | 23/demirci | 5 |
| 5.0\|3.4\|6.0\|kule\|0.0\|mazgal\|m | 46/kule 47/kule 48/kule | 4 |
| 5.0\|3.4\|8.0\|firin\|0.0\|duz\|- | 10/firin 12/firin | 4 |
| 6.0\|5.8\|10.0\|harap\|0.7\|kiremit\|- | 34/harap 36/harap | 4 |
| 7.0\|3.4\|7.0\|kule\|0.0\|mazgal\|m | 52/kule 53/kule 54/kule | 4 |
| 8.0\|3.4\|10.0\|firin\|0.0\|kiremit\|- | 23/firin | 4 |
| 8.0\|3.4\|10.0\|harap\|0.7\|kiremit\|- | 22/harap 24/harap | 4 |
| 8.0\|5.8\|11.0\|harap\|0.7\|kiremit\|- | 40/harap | 4 |
| 4.0\|3.4\|8.0\|demirci\|0.0\|duz\|- | 8/demirci | 3 |
| 5.0\|3.4\|9.0\|dukkan\|0.7\|kiremit\|- | 13/dukkan | 3 |
| 6.0\|5.8\|10.0\|latin\|0.0\|kiremit\|- | 34/latin 36/latin | 3 |
| 6.0\|5.8\|7.0\|sira\|0.7\|duz\|- | 58/sira~dam 59/sira~dam | 3 |
| 6.0\|5.8\|9.0\|latin\|0.0\|kiremit\|- | 31/latin 33/latin | 3 |
| 7.0\|5.8\|10.0\|latin\|0.0\|kiremit\|- | 37/latin 38/latin | 3 |
| 7.0\|8.5\|12.0\|latin\|0.0\|kiremit\|- | 67/latin 69/latin | 3 |
| 8.0\|5.8\|11.0\|ambar\|0.0\|kiremit\|- | 40/ambar | 3 |
| 10.0\|5.8\|12.0\|han\|0.0\|kiremit\|- | 80/han 81/han | 2 |
| 4.0\|3.4\|8.0\|firin\|0.0\|duz\|- | 8/firin | 2 |
| 5.0\|3.4\|9.0\|demirci\|0.0\|duz\|- | 14/demirci | 2 |
| 6.0\|5.8\|9.0\|harap\|0.7\|kiremit\|- | 31/harap 33/harap | 2 |
| 4.0\|3.4\|8.0\|ambar\|0.0\|kiremit\|- | 7/ambar | 1 |
| 4.0\|3.4\|8.0\|kule\|0.0\|mazgal\|m | 8/kule | 1 |
| 4.0\|5.8\|8.0\|sira\|0.7\|duz\|- | 27/sira~dam | 1 |
| 5.0\|2.2\|6.0\|kulube\|0.0\|kiremit\|- | 73/kulube | 1 |
| 5.0\|3.4\|8.0\|demirci\|0.0\|duz\|- | 12/demirci | 1 |
| 5.0\|3.4\|9.0\|firin\|0.0\|duz\|- | 14/firin | 1 |
| 5.0\|3.4\|9.0\|kule\|0.0\|mazgal\|m | 13/kule | 1 |
| 7.0\|3.4\|7.0\|ambar\|0.0\|kiremit\|- | 52/ambar | 1 |


Not: koşu c_* düzeltmesinden önce; `anahtar=308` içinde 9 çatı rotası parçası (c_*) var (kapsam dışı, DÜZELTME 8). Evler: 299 (v, tip).

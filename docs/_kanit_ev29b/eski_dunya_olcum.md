# G29b Faz B: eski dünya ve özel yerler — ölçüm tablosu (KARARLARIM 3: yalnız tablo + model iste; bağlama G29c)

Hedef ölçüler kod okumasından (G29 `harita.md`; `city_houses.gd:20` VARIANTS [bölme×2, derinlik×2, kat×3,12], `byz_city.gd:898`, `fallen_city.gd:126,139`, `galata.gd:196-222`, `petrion.gd:92`). En yakın ev3 sınıfı: çatı ve çıkma uyumlu, eksen başına en büyük oran farkı en küçük olan (eğme gövde sınırı %20, KARARLARIM 2). DÜZELTME 12 eski dünya ölçütü (ayak izi ±0,15, toplam boy ±0,30) eğmeden sonra sondayla ölçülecek (G29c: kurucu başına "kutu listesi + hedef düzlemler" genel girişi).

| yer | örnek | ölçü (cephe × derinlik × saçak) | en yakın ev3 sınıfı (L\|H\|D\|tip\|çıkma\|çatı) | en büyük eksen farkı | %20 |
|---|---|---|---|---|---|
| CityHouses/CityPlan (uzak şehir, Haliç, Galata görünüşü) | VARIANTS[0] | 4.0 × 6.0 × 6.24 | 4.0\|5.8\|6.0\|sira\|0.0\|kiremit (ev3_022) | +8 % | TUTAR |
| CityHouses/CityPlan (uzak şehir, Haliç, Galata görünüşü) | VARIANTS[1] | 6.0 × 6.0 × 6.24 | 6.0\|5.8\|7.0\|latin\|0.0\|kiremit (ev3_105) | +14 % | TUTAR |
| CityHouses/CityPlan (uzak şehir, Haliç, Galata görünüşü) | VARIANTS[2] | 6.0 × 8.0 × 9.36 | 5.0\|8.5\|10.0\|latin\|0.0\|kiremit (ev3_073) | +20 % | TUTAR |
| CityHouses/CityPlan (uzak şehir, Haliç, Galata görünüşü) | VARIANTS[3] | 8.0 × 6.0 × 6.24 | 10.0\|5.8\|8.0\|dukkan\|0.0\|kiremit (ev3_003) | +25 % | TUTMAZ → model iste |
| CityHouses/CityPlan (uzak şehir, Haliç, Galata görünüşü) | VARIANTS[4] | 4.0 × 6.0 × 3.12 | 5.0\|3.4\|6.0\|ambar\|0.0\|kiremit (ev3_029) | +20 % | TUTAR |
| CityHouses/CityPlan (uzak şehir, Haliç, Galata görünüşü) | VARIANTS[5] | 8.0 × 8.0 × 9.36 | 6.0\|8.5\|11.0\|dukkan\|0.0\|kiremit (ev3_113) | +33 % | TUTMAZ → model iste |
| CityHouses/CityPlan (uzak şehir, Haliç, Galata görünüşü) | VARIANTS[6] | 10.0 × 8.0 × 6.24 | 10.0\|5.8\|8.0\|dukkan\|0.0\|kiremit (ev3_003) | +8 % | TUTAR |
| ByzCity hub (6/7/10h/12b/13) | _house h=6.2 | 5.5 × 5.0 × 6.20 +0.7 çıkma | 6.0\|5.8\|6.0\|dukkan\|0.7\|kiremit (ev3_101) | +17 % | TUTAR |
| ByzCity hub (6/7/10h/12b/13) | _house h=6.6 | 5.5 × 5.0 × 6.60 +0.7 çıkma | 6.0\|5.8\|6.0\|dukkan\|0.7\|kiremit (ev3_101) | +17 % | TUTAR |
| ByzCity hub (6/7/10h/12b/13) | _house h=7.0 | 5.5 × 5.0 × 7.00 +0.7 çıkma | 6.0\|5.8\|6.0\|dukkan\|0.7\|kiremit (ev3_101) | +21 % | TUTMAZ → model iste |
| ByzCity hub (6/7/10h/12b/13) | _house h=7.4 | 5.5 × 5.0 × 7.40 +0.7 çıkma | 6.0\|5.8\|6.0\|dukkan\|0.7\|kiremit (ev3_101) | +28 % | TUTMAZ → model iste |
| fallen_city / 31o | _house L=5.00 h=6.0 | 5.0 × 6.0 × 6.00 | 5.0\|5.8\|7.0\|latin\|0.0\|kiremit (ev3_066) | +14 % | TUTAR |
| fallen_city / 31o | _house L=5.00 h=6.8 | 5.0 × 6.0 × 6.80 | 5.0\|5.8\|7.0\|latin\|0.0\|kiremit (ev3_066) | +17 % | TUTAR |
| fallen_city / 31o | _house L=5.00 h=7.6 | 5.0 × 6.0 × 7.60 | 4.0\|5.8\|6.0\|sira\|0.0\|kiremit (ev3_022) | +31 % | TUTMAZ → model iste |
| fallen_city / 31o | _house L=6.25 h=6.0 | 6.2 × 6.0 × 6.00 | 6.0\|5.8\|7.0\|latin\|0.0\|kiremit (ev3_105) | +14 % | TUTAR |
| fallen_city / 31o | _house L=6.25 h=6.8 | 6.2 × 6.0 × 6.80 | 6.0\|5.8\|7.0\|latin\|0.0\|kiremit (ev3_105) | +17 % | TUTAR |
| fallen_city / 31o | _house L=6.25 h=7.6 | 6.2 × 6.0 × 7.60 | 5.0\|5.8\|7.0\|latin\|0.0\|kiremit (ev3_066) | +31 % | TUTMAZ → model iste |
| fallen_city / 31o | _house L=7.50 h=6.0 | 7.5 × 6.0 × 6.00 | 10.0\|5.8\|8.0\|dukkan\|0.0\|kiremit (ev3_003) | +25 % | TUTMAZ → model iste |
| fallen_city / 31o | _house L=7.50 h=6.8 | 7.5 × 6.0 × 6.80 | 10.0\|5.8\|8.0\|dukkan\|0.0\|kiremit (ev3_003) | +25 % | TUTMAZ → model iste |
| fallen_city / 31o | _house L=7.50 h=7.6 | 7.5 × 6.0 × 7.60 | 10.0\|5.8\|8.0\|dukkan\|0.0\|kiremit (ev3_003) | +31 % | TUTMAZ → model iste |
| galata.gd ön sıra (Kit.house) | L=4 kat=2 | 4.0 × 6.0 × 6.24 | 4.0\|5.8\|6.0\|sira\|0.0\|kiremit (ev3_022) | +8 % | TUTAR |
| galata.gd ön sıra (Kit.house) | L=4 kat=3 | 4.0 × 6.0 × 9.36 | 5.0\|8.5\|10.0\|latin\|0.0\|kiremit (ev3_073) | +40 % | TUTMAZ → model iste |
| galata.gd ön sıra (Kit.house) | L=6 kat=2 | 6.0 × 6.0 × 6.24 | 6.0\|5.8\|7.0\|latin\|0.0\|kiremit (ev3_105) | +14 % | TUTAR |
| galata.gd ön sıra (Kit.house) | L=6 kat=3 | 6.0 × 6.0 × 9.36 | 5.0\|8.5\|10.0\|latin\|0.0\|kiremit (ev3_073) | +40 % | TUTMAZ → model iste |
| galata.gd ön sıra (Kit.house) | L=8 kat=2 | 8.0 × 6.0 × 6.24 | 10.0\|5.8\|8.0\|dukkan\|0.0\|kiremit (ev3_003) | +25 % | TUTMAZ → model iste |
| galata.gd ön sıra (Kit.house) | L=8 kat=3 | 8.0 × 6.0 × 9.36 | 6.0\|8.5\|11.0\|dukkan\|0.0\|kiremit (ev3_113) | +45 % | TUTMAZ → model iste |
| petrion.gd | 8×7 h=3.2 | 8.0 × 7.0 × 3.20 | 7.0\|3.4\|7.0\|ambar\|0.0\|kiremit (ev3_131) | +14 % | TUTAR |
| petrion.gd | 8×7 h=6.4 | 8.0 × 7.0 × 6.40 | 10.0\|5.8\|8.0\|dukkan\|0.0\|kiremit (ev3_003) | +20 % | TUTAR |

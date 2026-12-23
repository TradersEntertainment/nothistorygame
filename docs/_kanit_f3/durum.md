# F3 durum: SÜRÜYOR
Dal `wip/f3-lagim44`. Saatler UTC.

| Saat | Ne bitti | Puan | Hâlâ kötü |
|---|---|---|---|
| 23 Ara 17:50 | Belgeler okundu, Godot 4.4.1 + bpy 5.3.1 kuruldu, içe aktarma bitti. Kare aracı `tests/_cevre/lagim_kare.*`; yedi "önce" karesi + `osm_giris` `kare/once/` altında | eski: 2,5–3 | her şey: düz levha duvar, kutu kiriş, kutu yemek |
| 23 Ara 18:15 | **İlk görünen adım.** Ortak parça takımı (`assets/models/g/lagim3`, tek malzeme) ve `scripts/level/lagim_kit.gd`. 10L'nin tüneli, desteği, kazı yüzü, giriş kuyusu, karşı odası ve sofrası yenilendi. Kareler `kare/tur1/`. PARSECHECK PASS; 10l (4), 21 (3), 21o (2), 9 `=lagim` hepsi PASS, SCRIPT ERROR 0, VISAUDIT 0 | eleştirmen turu yapılmadı | kare aracında üçgen bütçeyi aşıyor: giris 265 bin, karsi 331 bin, masa 379 bin (sınır 200 bin; gölgeli lamba her şeyi ikinci kez çizdiriyor). `yuz` fazla parlak ve düz; `tunel`de yakın duvar tek ton. Çatlak henüz `_unsupported`a bağlı değil. 21 ve 21o hâlâ eski görünümde. Oyun içi çizim sayısı ölçülmedi. Paket payı 27.6 MB (doku 21.0 + model 6.6), sınır 25 MB |

## Ölçü (doğrusal parlaklık, %1/5/25/50/75/95/99) — önce
| kare | %1 | %5 | %25 | %50 | %75 | %95 | %99 | çizim | üçgen |
|---|---|---|---|---|---|---|---|---|---|
| giris | 0,0037 | 0,0040 | 0,0131 | 0,0204 | 0,0288 | 0,0392 | 0,0799 | 21 | 27 bin |
| tunel | 0,0016 | 0,0024 | 0,0116 | 0,0222 | 0,0382 | 0,0491 | 0,0552 | 34 | 24 bin |
| yuz | 0,0207 | 0,0250 | 0,0346 | 0,0430 | 0,0491 | 0,0574 | 0,0639 | 14 | 15 bin |
| karsi | 0,0025 | 0,0056 | 0,0215 | 0,0457 | 0,0772 | 0,0872 | 0,0976 | 12 | 32 bin |
| masa | 0,0074 | 0,0192 | 0,0668 | 0,1107 | 0,1331 | 0,7251 | 0,7994 | 25 | 45 bin |

(Kare aracında arayüz ve kol yok; çizim sayısı oyundaki RINFO'dan küçüktür. Oyun içi sayı her adımda ayrıca ölçülecek.)

## Ölçü — tur 1 (10L, aynı araç)
| kare | %1 | %5 | %25 | %50 | %75 | %95 | %99 | çizim | üçgen |
|---|---|---|---|---|---|---|---|---|---|
| giris | 0,0011 | 0,0046 | 0,0229 | 0,0604 | 0,1159 | 0,2533 | 0,4618 | 57 | 265 bin |
| tunel | 0,0013 | 0,0034 | 0,0135 | 0,0240 | 0,0382 | 0,0692 | 0,1153 | 51 | 197 bin |
| yuz | 0,0031 | 0,0141 | 0,0618 | 0,1270 | 0,2473 | 0,4431 | 0,5988 | 23 | 110 bin |
| karsi | 0,0010 | 0,0016 | 0,0148 | 0,0477 | 0,0859 | 0,1432 | 0,2331 | 54 | 331 bin |
| masa | 0,0011 | 0,0030 | 0,0205 | 0,0699 | 0,1692 | 0,3172 | 0,5570 | 45 | 379 bin |

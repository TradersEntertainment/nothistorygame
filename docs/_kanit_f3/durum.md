# F3 durum: SÜRÜYOR
Dal `wip/f3-lagim44`. Saatler UTC.

| Saat | Ne bitti | Puan | Hâlâ kötü |
|---|---|---|---|
| 23 Ara 17:50 | Belgeler okundu, Godot 4.4.1 + bpy 5.3.1 kuruldu, içe aktarma bitti. Kare aracı `tests/_cevre/lagim_kare.*`; yedi "önce" karesi + `osm_giris` `kare/once/` altında | eski: 2,5–3 | her şey: düz levha duvar, kutu kiriş, kutu yemek |

## Ölçü (doğrusal parlaklık, %1/5/25/50/75/95/99) — önce
| kare | %1 | %5 | %25 | %50 | %75 | %95 | %99 | çizim | üçgen |
|---|---|---|---|---|---|---|---|---|---|
| giris | 0,0037 | 0,0040 | 0,0131 | 0,0204 | 0,0288 | 0,0392 | 0,0799 | 21 | 27 bin |
| tunel | 0,0016 | 0,0024 | 0,0116 | 0,0222 | 0,0382 | 0,0491 | 0,0552 | 34 | 24 bin |
| yuz | 0,0207 | 0,0250 | 0,0346 | 0,0430 | 0,0491 | 0,0574 | 0,0639 | 14 | 15 bin |
| karsi | 0,0025 | 0,0056 | 0,0215 | 0,0457 | 0,0772 | 0,0872 | 0,0976 | 12 | 32 bin |
| masa | 0,0074 | 0,0192 | 0,0668 | 0,1107 | 0,1331 | 0,7251 | 0,7994 | 25 | 45 bin |

(Kare aracında arayüz ve kol yok; çizim sayısı oyundaki RINFO'dan küçüktür. Oyun içi sayı her adımda ayrıca ölçülecek.)

# F3 durum: SÜRÜYOR
Dal `wip/f3-lagim44`. Saatler UTC.

| Saat | Ne bitti | Puan | Hâlâ kötü |
|---|---|---|---|
| 23 Ara 17:50 | Belgeler okundu, Godot 4.4.1 + bpy 5.3.1 kuruldu, içe aktarma bitti. Kare aracı `tests/_cevre/lagim_kare.*`; yedi "önce" karesi + `osm_giris` `kare/once/` altında | eski: 2,5–3 | her şey: düz levha duvar, kutu kiriş, kutu yemek |
| 23 Ara 18:15 | **İlk görünen adım.** Ortak parça takımı (`assets/models/g/lagim3`, tek malzeme) ve `scripts/level/lagim_kit.gd`. 10L'nin tüneli, desteği, kazı yüzü, giriş kuyusu, karşı odası ve sofrası yenilendi. Kareler `kare/tur1/`. PARSECHECK PASS; 10l (4), 21 (3), 21o (2), 9 `=lagim` hepsi PASS, SCRIPT ERROR 0, VISAUDIT 0 | eleştirmen turu yapılmadı | kare aracında üçgen bütçeyi aşıyor: giris 265 bin, karsi 331 bin, masa 379 bin (sınır 200 bin; gölgeli lamba her şeyi ikinci kez çizdiriyor). `yuz` fazla parlak ve düz; `tunel`de yakın duvar tek ton. Çatlak henüz `_unsupported`a bağlı değil. 21 ve 21o hâlâ eski görünümde. Oyun içi çizim sayısı ölçülmedi. Paket payı 27.6 MB (doku 21.0 + model 6.6), sınır 25 MB |
| 23 Ara 18:54 | **İkinci adım: üç bölüm de tek takımda.** 21o lağımı, giriş kuyusu, baskın gediği; 21 lağımı, Osmanlı lağımı ve barutu, sorgu odası (ızgaralı tavan kapağından soğuk ışık, taş ayak, fıçı, sıra masa) yeni parçalarla. Kazı duvarı ve çamur dokusu baştan yazıldı (oval "parmak izi" ve tekrar eden ayak izi kalktı), kısa tahtalar toprağa gömüldü, taşlar yuvasına oturdu, muhafızlara ayrı duruş verildi. Kareler `kare/tur2` (1. eleştiri), `kare/tur3` (2. eleştiri). PARSECHECK PASS (415); 10l (4), 21 (3), 21o (2), 9 `=lagim` PASS; SCRIPT ERROR 0; VISAUDIT/KAVRAMAAUDIT/ESYAAUDIT 0 | aşağıdaki çizelge | adamların duruşu ve üstlerindeki kaynaksız dolgu ışığı, direklerin simsiyah yan yüzü, sofrada ekmek içi ve kalın örtü, yerdeki çanakların kara disk gibi okunması. Çatlak karesi, göçük ve ateş sahneleri yeni hâlde gözle denetlenmedi. `sorgu` 227 bin üçgen (sınır 200 bin). Oyun içi RINFO ölçülmedi |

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

## Ölçü — tur 3 kareleri (üç bölüm, aynı araç)
| kare | %1 | %5 | %25 | %50 | %75 | %95 | %99 | çizim | üçgen |
|---|---|---|---|---|---|---|---|---|---|
| giris | 0,0010 | 0,0010 | 0,0043 | 0,0134 | 0,0406 | 0,1358 | 0,3313 | 41 | 145 bin |
| tunel | 0,0010 | 0,0019 | 0,0051 | 0,0086 | 0,0157 | 0,0601 | 0,1417 | 37 | 120 bin |
| yuz | 0,0013 | 0,0054 | 0,0249 | 0,0619 | 0,1918 | 0,3473 | 0,4380 | 16 | 59 bin |
| karsi | 0,0010 | 0,0010 | 0,0070 | 0,0190 | 0,0420 | 0,1430 | 0,2732 | 32 | 116 bin |
| masa | 0,0010 | 0,0019 | 0,0194 | 0,0517 | 0,0901 | 0,2027 | 0,3907 | 21 | 134 bin |
| osmanli | 0,0010 | 0,0014 | 0,0086 | 0,0197 | 0,0360 | 0,0905 | 0,1493 | 29 | 128 bin |
| osm_giris | 0,0011 | 0,0030 | 0,0268 | 0,0909 | 0,2006 | 0,3723 | 0,7751 | 21 | 102 bin |
| sorgu | 0,0009 | 0,0009 | 0,0124 | 0,0426 | 0,0830 | 0,1649 | 0,3721 | 176 | 227 bin |

Aynı araçla "önce": çizim/üçgen osmanli 37/21 bin, osm_giris 7/18 bin, sorgu 408/566 bin; orta değer osmanli 0,0051, osm_giris 0,0043, sorgu 0,0181.
`giris`, `karsi`, `masa` dışındaki 10L karelerinde de çizim sayısı "önce"den birkaç fazla (tunel 34→37, yuz 14→16; giris 21→41, karsi 12→32); 250 sınırının çok altında ama "hiçbir karede öncekinden çok çizim" koşulu 10L'de tutmuyor. Açık iş.

## Kör eleştiri (Opus 5.6, her turda yeni ikişer kişi; KARAR_10 sayılma kuralı)
| tur | eleştirmen | c1 / c2 / c3 / c4 / c5 | sayılır mı | giris | tunel | yuz | karsi | masa | osmanli | sorgu |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | A | 9 / 7,5 / 8 / 6,5 / 3 | hayır (kayma farkı 1,0) | 6,5 | 6,5 | 6 | 6 | 5,5 | 7 | 7 |
| 1 | B | 8,5 / 8 / 8,5 / 7 / 3 | **evet** | 7 | 6,5 | 6 | 6,5 | 6 | 6 | 6 |
| 2 | A | 8,5 / 7,5 / 8,5 / 7,5 / 3,5 | hayır (c2 = c4, fark 1,0) | 7 | 7 | 7 | 6,5 | 6,5 | 7 | 6,5 |
| 2 | B | 8,5 / 7,5 / 8 / 6 / 3,5 | hayır (fark 1,0) | 6,5 | 6,5 | 7 | 6 | 5,5 | 6,5 | 6 |

Hiçbir kare 8'e ulaşmadı; donmuş kare yok.

# G29b "model iste" yanıtı (paket dalı `wip/gmekan-paket`)

Hepsi oturtulmuş (taban ortası, zemin y≈0, cephe +z, ölçek 1), doku 1024, katalogda `durum: onayli`.

## Faz 0: ByzCity meydan evleri (kategori `byzev`)
byz_ev_62, byz_ev_66, byz_ev_70, byz_ev_74 (`assets/models/g/byzev/`), AABB çatı saçağı ve bacayı içerir.

## Faz A: eğme sınırına sığmayan 12 sınıf (kategori `ev3`, eski modelin yanında İKİNCİ model; eskisi silinmedi)
Her yeni model sınıfın temsilci prosedürel evinden "aynı biçim, gerçekçi" yeniden üretildi; istemde ölçü açıkça (cephe, derinlik,
saçak, çıkma 0,7, sırt +1,6) verildi. Kıyas sayfaları `docs/_ajan/ev3/sayfa_b_*.jpg` (prosedürel | model).

| yeni | sınıf | temsilci | eski |
|---|---|---|---|
| ev3_200 | 7.0\|3.40\|7.0\|dukkan\|0.70\|kiremit\|false | 52/dukkan | ev3_134 |
| ev3_201 | 5.0\|3.40\|9.0\|teras\|0.00\|teras\|true | 13/teras | ev3_060 |
| ev3_202 | 4.0\|3.40\|8.0\|dukkan\|0.70\|kiremit\|false | 7/dukkan | ev3_015 |
| ev3_203 | 8.0\|3.40\|10.0\|sira\|0.70\|duz\|false | 24/sira | ev3_159 |
| ev3_204 | 7.0\|3.40\|10.0\|demirci\|0.00\|kiremit\|false | 19/demirci | ev3_122 |
| ev3_205 | 6.0\|8.50\|11.0\|dukkan\|0.00\|kiremit\|false | 66/dukkan | ev3_113 |
| ev3_206 | 6.0\|3.40\|9.0\|demirci\|0.00\|kiremit\|false | 17/demirci | ev3_087 |
| ev3_207 | 5.0\|3.40\|9.0\|dukkan\|0.70\|duz\|false | 15/dukkan | ev3_052 |
| ev3_208 | 7.0\|8.50\|12.0\|kule\|0.00\|mazgal\|true | 67/kule | ev3_148 |
| ev3_209 | 8.0\|3.40\|10.0\|demirci\|0.00\|kiremit\|false | 23/demirci | ev3_153 |
| ev3_210 | 4.0\|3.40\|8.0\|kule\|0.00\|mazgal\|true | 7/kule | ev3_019 |
| ev3_211 | 5.0\|3.40\|9.0\|demirci\|0.00\|kiremit\|false | 13/demirci | ev3_051 |
| ev3_212 | 5.0\|3.40\|6.0\|dukkan\|0.70\|kiremit\|false | 46/dukkan (47, 48 de) | ev3_212 (yeni üretim, 247 ev) |

Yapılmayan: `7.0|3.40|10.0|dukkan` (21/dükkân, 31 ev): Tripo kredisi bitti. Prosedürel kalır; kredi gelince üretilir.

## Faz A: mahalle dokusu kulübeleri (kategori `ev3`)
| ad | sınıf | uyeler | AABB (konum / boyut) |
|---|---|---|---|
| doku_44 | doku\|4.0\|4.0\|2.2\|kulube\|kiremit | [-1, "doku:4.0:4.0:2.2:1:kulube"] | (−2,3; 0; −2,3) / (4,6; 3,8; 4,68): saçak 0,3, kapı basamağı +0,38 |
| doku_76 | doku\|7.0\|6.0\|3.4\|kulube\|duz | [-1, "doku:7.0:6.0:3.4:3:kulube"] | (−3,65; 0; −3,15) / (7,3; 4,25; 6,525): dam kenarı 0,15, baca 4,25, basamak +0,38 |

Kaynak ölçüler `mahalle_doku.gd` kulübesinin ölçüsüyle aynı (duvar L×D×H, kiremitte sırt +1,6, düz damda baca).
Eğme tablonu yeni modellerle yeniden üret; tutmayan kalırsa model_iste.md'ye yine yaz.

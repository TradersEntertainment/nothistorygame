# F1 durum: SÜRÜYOR
Dal `wip/f1-ordugah44`. Kareler `docs/_kanit_f1/kare/`, kare aracı `tests/_cevre/ordugah_kare.tscn` (BOLUM=…, YALNIZ=…).

## Önce (birlesik44 tabanı), 16:42–16:56 UTC
İki taze kör eleştirmen, çapalar karışık ve adsız. İki oturum da sayılıyor: sıra doğru, çapa kaymaları A 0,0 / −0,25 / −0,25 / −0,5, B −0,25 / −0,5 / −0,25 / 0 (fark 0,5).

| kare | A | B | çizim | üçgen |
|---|---|---|---|---|
| giris | 4,00 | 4,00 | 1.547 | 3.372.516 |
| mutfak | 4,25 | 4,75 | 1.403 | 3.202.726 |
| mutfak_yan | 4,00 | 3,75 | 4.103 | 6.684.573 |
| dokum | 4,50 | 5,00 | 1.763 | 4.258.145 |
| akis (ek) | 4,50 | 5,00 | 2.006 | 4.605.736 |
| top | 5,50 | 5,75 | 1.339 | 2.887.420 |
| otag | 4,00 | 4,50 | 1.041 | 2.289.127 |
| gece | 3,75 | 4,50 | 446 | 1.677.769 |
| esir | 2,25 | 2,25 | 907 | 1.227.454 |
| siper (8y) | 2,25 | 2,50 | 1.468 | 3.645.733 |

Çizim/üçgen kendi kare aracımla ölçüldü. Görev yazısındaki bütçe sayıları (meydan 2.450, mutfak 2.580, dökümhane 4.320) başka araçtandır; karşılaştırma hep aynı araçla yapılır.
İkisinin de ilk yazdıkları: daire duman, düz kahverengi ocak kutusu ve sarı levha, havada duran DÖKÜMHANE yazısı, beyaz kazan ve beyaz çuvallar, düz tente, düz tabela ve direk, topak ağaç, dikenli ot, kutu gövdeli figürler, esir alanı ve siper pazarı baştan sona düz kutu.

## Kararlar
- Gök, ağaç, duman ve alev Haliç ekibinin (`wip/halic39`) parçaları, değiştirilmeden. Gök, `env.sky`'a dokunmadan uzak perdeye çizilir (`isik.gd` göğün renklerini okuyor).
- Işık `wip/batarya40`'ın `dis_isik.gd`'si, dosya aynen. Onun `isik.gd`/`look.gd` değişiklikleri ortak dosya olduğu için ALINMADI.
- `scripts/chapter10b.gd` `wip/kolel43` sürümü. Kalıbın görünen gövdesi benim parçam (kolel43 kalıbı yakında bulanık); tutuş noktaları ve pota aynen.
- `scripts/level/stage.gd`: yalnız `grip_hold`'a iki seçimli değer eklendi (`lean`, `_tut`), çünkü kolel43'ün 10b'si altı değerle çağırıyor. Birleşince kolel43'ünki geçerli.
- `ORDUGAH0=1` ortam değişkeni yeni parçaları kapatır, eski hâl kurulur.

## Akış
- 17:05 UTC · Gök, ağaç, duman ve ot bağlandı (bölüm 6, 10b, 11). Puanı henüz ölçülmedi. giris üçgeni 3.372.516 → 3.518.412 arttı; ağaç uzaklık eşiğiyle düşürülecek.
- 17:05 UTC · Ocak ve tabela pişti; kalıp, çukur, vinç, takım askısı pişiyor. Mutfak parçaları modellendi, pişmedi.

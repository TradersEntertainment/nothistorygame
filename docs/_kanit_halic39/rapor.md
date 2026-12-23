# H39 raporu: Bölüm 18B, Haliç

Dal `wip/halic39`. Kareler `kare/turN/`, başlangıç `once/`. Paketlere geri bildirim ayrı: `geri_bildirim.md`.

## Ne yapıldı
Mevzinin arkasındaki eski dünya 18B'de gizlendi, yerine öbür ekiplerin parçaları kuruldu (`scripts/world/ist/halic3d.gd`). Eski düğümler silinmedi: çarpışma, yürüyüş, replik ve denge eski düğümlerde duruyor. `--halic3d=0` eski görünüşü açar.

| Bölge | Eski | Yeni |
|---|---|---|
| Saray | turuncu kutu | P12 Tekfur, Blakherna ve altı uzak anıt |
| Yan surlar | soluk, başka taş | mevzinin sur ailesi; uzakta sade kademesi (`uzak_sur.glb`) |
| Su | şerit desen | P8 suyu: dalga, yansıma, köpük; ok ve taş halkası |
| Karşı kıyı | boş tepe | P10 zemin, P11 ordugâh, köprü ve gemiler, P9 ağaç |
| Şehir | pastel kutu evler | P4 evler, bahçe, patika, insan ve hayvan |
| Mevzi eşyası | beyaz-mavi çuval, sepet, eski sehpa | yeni barut torbası, tokmak sehpası, dipte harç ve temas gölgesi |

## Kökler
- **Beyaz çizgiler (tekne, mazgal kenarı).** Su gölgelendiricisi komşu derinliği `max` ile seçiyordu; bu çizicide derinlik ters. `min` doğrusu.
- **Suyun yarısı çamur (kayik).** Sur yansıması taşın kendi renginde düz bir örtüydü. Yansıma koyuldu ve göğe bakan dalga yüzleriyle bölündü.
- **Oyuncak askerler.** Kalabalık 150 m ötesinde eski ağa geçiyordu, sadeleşmiş kademelerde de doku kayıyordu. `uzak_kisi.gd` aynı modelin rengini köşeye yazıyor.
- **Direklerin dibinden kopuk koyuluk.** Eğik direk eşiği (0,90) yüzünden leke, gövdenin ortasının altına konuyordu.
- **Tepede uzayan bulutlar.** Bulut şeridi 60 dereceye kadar çıkıyor, geniş objektif onu uzatıyordu. Şerit iki kat sıklaştırıldı, ufka indi.
- **Pembe duvar (yan, sol).** Uzak sur parçasının iç yüzü düz bir dokuydu. İç yüze de taş yüz kaplandı.
- **Görünmeyen koyunlar.** Hayvanın toynak ışını eski arazinin görünmez çarpışmasını buluyor, hayvanı yerin altına indiriyordu.
- **Kırmızı yay ve tuğla.** Doku doygunluğu bu ışıkta patlıyordu; ikisi de yalnız 18B'de kısıldı. Tuğlaya ayrıca harç bulaşığı ve is kondu.
- **Suda sur okunmuyordu (kayik).** Yansıma artık çizilen karenin kendisinden okunuyor (`ayna_ekran`): kemer, kapı ve kule suya olduğu gibi döner, dalgayla kırılır.
- **Üç kopya okçu.** Aynı model, aynı yüz; kaftan ve külah dokudan üç renge boyandı (`kaftan.py`). Işıkları birleşik dalın kişi ışığından.

## Bilinçli hile: konsol gölgesi
Deniz yüzündeki konsolların gölgesi gerçek güneşten değil, `dis_isik.gd` içindeki `konsol_golge` hesabından gelir. Gerçek güneş duvarı o kadar sıyırır ki gölgeler 6 m iner, birbirine karışır ve duvarı baştan başa örter; konsollar gölgesiz okunuyordu. Hesap aynı yandan, ama duvara daha karşıdan gelen bir güneş kullanır: 1 m çıkıntı 1,25 m yana, 1,05 m aşağı gölge düşürür (gerçeği 3,1 ve 2,4 m). Yalnız perde duvarının denize bakan yüzünde geçerlidir; kule ve öbür yüzler motorun gölge haritasını kullanır.

## Sahneleme (davranış değil, yer)
Modeller, yüzler ve giysiler aynı. Şunlar değişti:
- Köprüdeki üç adamın yeri ve duruşu, kayıklardaki kürekçiler.
- Surdaki nöbetçiler diş taşının arkasından en yakın mazgal boşluğuna, en çok 1,3 m kaydırıldı.
- Ordugâhın modelsiz sivilleri oyunun hazır Osmanlı tiplerini aldı.
- Surun arkasındaki bahçeye yedi kişi, yedi koyun ve bir öküz kondu.

## Kare aracı
`sur_kare.gd`'ye `sehir` ve `kopru` kameraları eklendi. Üç küçük kural daha var:
- `HIZLI=1` bekleme sırasında çizimi kapatır.
- `boydan` durağı, objektife asker yapışmasın diye yedi komşu yerden ilk boş olanı seçer; ok beklendikten sonra bir kez daha bakar.
- Araç, 30 m içinde uçan ok kalmayana dek en çok 900 kare bekler. Donmuş karede ok havada asılı çubuk gibi duruyordu.

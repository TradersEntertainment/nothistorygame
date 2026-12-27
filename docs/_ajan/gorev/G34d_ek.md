# G34d ek 1 (16 Ara ~11:45, ana oturum)

El-kol K1 alanının son çürütücüsü (sına 3) bitti; ayakla ilgili bulguları SENİN alanında (taban 8e61ee542'de bu davranış var):

1. **Konuşarak duruşta ve konuşurken sık dur-yürüde ayak kayması arttı** (konuşan artık katman 1'de, Tripo walk -> idle
   geçişinin kayması konuşanlara da geçti). Çürütücünün ölçüsü (`tests/_w19k1/gecis.tscn`, `senaryo=yuru bosluk=0.3`,
   15 fps; tabanın HEAD'i ff6dec27c -> birleşik): konuşarak duruş biz_erkek 14,9 -> 52,2 cm, nihat2 26,8 -> 30,8 cm; sık
   dur-yürü 44/38/44 -> 102/101/82 cm (walk -> idle karesinde 4,6–17,2 cm/kare); duruş + satır sonu 13/27/16 -> 34/55/19.
   Senin Faz A'daki dayanaklı kilit/salınım payı bunu çözüyorsa ölçüyle göster (aynı senaryo, ağ tabanı ölçünle); çözmüyorsa
   duruşta (walk -> idle karışımı) kök senin alanında: kilit karışım boyunca tutulmalı.
2. **Konuşarak yürüme periyodu** 1,00–1,08 sn (K1 ölçütü 1,13 ± 0,05; konuşmasız Tripo walk ile aynı): hız eşlemesi
   (`speed_scale`, kadans) senin; adım uzunluğu/kadans doğal ve kaymasız kalacak biçimde bak, gerekmiyorsa gerekçeyi yaz.
3. **Test:** `katman()` artık `_w2k` (kol katmanı) okuyor; `tests/_karakter/ayak_kayma.gd` alt bedeni katman 1'de olan
   `kol_ayri` kişileri katman 1 saymıyor. ayak_kayma alt beden ağırlığına (`_w2`) baksın (ör. `katman_alt()` ekle; yalnız
   test ve bu küçük okuyucu, kol satırlarına dokunma).

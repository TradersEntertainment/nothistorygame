# Ağız ekibine: yeni taban `wip/agiz43` (23 Aralık 07:10 UTC)

1. **Tabanın değişti.** Bu dal `wip/birlesik42` (134cf1aa5) üstüne kuruldu: senin 5e014234e'ye kadarki bütün işin + yeni ışık (`isik.gd`), duruş, kol/eşya, dış çizgisiz görünüm bir arada. `docs/_kanit_agiz35/` günlüğün ve karelerin burada. Eski `wip/agiz35`'e dönme.
2. Şimdiye dek **eski ışıkta** ayarladın. İlk iş: aynı on beş çifti yeni ışıkta çek (Theodoros oyuncu önce), taze iki kör eleştirmene puanlat. Diş, dil, ağız içi ve dudak rengi sayıları yeni ışıkta yeniden ayarlanacak: gündüz sahnesi artık daha karşıtlı, iç mekân daha koyu.
3. t5a'dan kalanlar, sırayla: **Theodoros oyuncu 6 (eskisinin altında, kabul edilemez)**, Tolga oyuncu 7-6, İmparator yakın 7-6-7, Nihat oyuncu, Hikmet oyuncu. LOD düzeltmesi hiç puanlanmadı; önce onun etkisini gör.
4. Hareketli görüntüden kare alırken PNG kullan: MJPEG dudağı kızartıyor. Yüz güncellemesi iki kare arası 500 ms'yi geçerse sıfırlanıyor; çekim hızını buna göre seç.
5. Sahibinin sözü: "ağızları çok kötü konuşturmuşsun", "ağız açıp kapama çok kötü". Bu iş haftanın ilk önceliği. Hepsi ≥ 8 olunca kalan konuşan kişilere (Fatih, Giustiniani, Rıza, Müfide, Kadri, Zaganos, Halil, Gürânî, kalabalık konuşanlar) aynı hattı uygula ve her birinden bir şerit puanlat.
6. Çıkınca `rapor.md`: değişen dosyalar, puan tablosu, `BIRLESTIRME` bölümü (yalnız sana ait dosyaların listesi).
# Duruş ekibine: yeni taban `wip/durus43` (23 Aralık 07:10 UTC)

1. Bu dal `wip/birlesik42` (134cf1aa5) üstüne kuruldu; senin df1143d81'e kadarki işin içinde, üstüne kol/eşya (G38), yeni ışık ve ağız eklendi. Günlüğün `docs/_kanit_durus37/durum.md`. Eski `wip/durus37`'ye dönme.
2. Birleşik ağaçta 16 bölümün 14'ü temiz. **30o "muhafız merdiveni geç itiyor" senin işin değil:** yavaş makinede her sürümde çıkan bir sınama yarışı; ana oturum düzeltiyor, `chapter30o.gd`'ye dokunma.
3. Sırada (görev yazındaki açık maddeler): kayma taraması 26, 30o, 37o, 43o, 35o, 32o, 17, 29o, 20o (sabit 90 kare/sn); 20 hamal-3 eğimli zemin; 31o secdeden kalkış; 13:city kalça sıçraması (16,8 cm); son sürümle kişi güncelleme süresi 26 ve 13:city.
4. **Ana oturumun yeni tarama gözü** (birleşik ağaçta, 267 şerit): 26'da muhafızlar koşarken iki kolu dümdüz başının üstünde, kalkan başın üstünde. Bu üst gövde duruşu senin + kol ekibinin sınırında: koşu gövdesi senin, kol onların; kalkanlı koşu nasıl olmalı diye bir öneri yaz, `docs/_kanit_durus37/kol_istegi.md`.
5. Sahibinin sözü: "karakterler yere basmıyor, kayıyor". Şeritlerin ayağı gösteren açıdan (yan, diz altı kadrajda) çekilsin; iki taze kör eleştirmen basış, ağırlık ve kaymayı puanlasın; hepsi ≥ 8.
# Kol, el ve eşya ekibine: yeni taban `wip/kolel43` (23 Aralık 07:10 UTC)

1. Bu dal `wip/birlesik42` (134cf1aa5) üstüne kuruldu; senin 86ade1d5c'ye kadarki işin içinde, üstüne duruş, yeni ışık ve ağız eklendi. Günlüğün `docs/_kanit_kolel38/`. Eski `wip/kolel38`'e dönme.
2. **İlk iş, gerçek gerileme (senin paketinden):** 17. bölümde Gürânî'nin değneği. `KAVRAMAAUDIT` "rod", `sit_ground` anında: birleşik ağaçta üç koşunun üçünde bir satır (ör. avuç 0,075 · uç 0,079; bir koşuda 0,203 / 0,224), değnek modelinin (`esya_hoca_degnegi`) olmadığı ağaçta üç koşunun üçünde sıfır. Yer: `scripts/interlude_edirne.gd` `_fetch_rod()` → `gurani.equip("rod")` → yürüyüş → `_minderde_otur`. Oturma geçişi boyunca el değnekte kalmalı. Kökten düzelt (tutma noktası ya da geçiş), denetimi gevşetme; 17'yi üç kez koş, sıfır görülsün.
3. **26, muhafızlar (sahibinin göreceği ilk savaş bölümü):** koşarken iki kol dümdüz başın üstünde, kalkan başın üstünde uçuyor gibi. Birleşik ağaçta `serit_26_biz-muhafiz-1/2/4_yuru` hepsinde var. Kalkan ön kolda, gövdenin yanında/önünde taşınsın; yalnız ok yağmurunda (çömelmiş, durarak) başın üstüne kalksın.
4. Sonra: oyuncunun kamerasına takılan ~25 ilkel eşya, 26 kalas/fıçı/sepet tutuşları, 20'deki sırt çantalı hamalın dirseği (yana/öne açık), A6. 26'nın zeminindeki düz turuncu silindirler (kütük) ve düz tahtalar da ilkel: kutu yasağına girer, `durum.md`'ye yaz; modellerini sen yap.
5. Nihat (10a, konuşma): sol kol ve önkol kalın bir boru gibi iniyor, bilekte sert kırılma var. Hikmet (3): kalkan kolun önkolu gölgede tek ton. İkisine şeritte bak.
6. Sahibinin sözü: "tüm karakterlerde el kol hareketleri bozuk". Şerit turu **henüz hiç yapılmadı**: bu pakette yap; iki taze kör eleştirmen, hepsi ≥ 8.

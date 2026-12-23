# G35 rapor: gerçek ağız (22 Aralık)

> **Bu rapor 22 Aralık hâlidir (eski ışık).** Yeni ışıktaki puanlar, kusurlar ve devir: `durum.md`'nin başı.

## Sonuç

Yedi yüze (Hikmet, Nihat, Fatih, Tolga, Theodoros, İmparator, Giustiniani) Blender'da kodla modellenmiş gerçek ağız takıldı:
hacimli dudak, tek tek dişler, diş eti, dil, aydınlık ağız içi, hacimli bıyık ve 13 ağız şekli. Öbür modellerin ağzı değişmedi.

**Kapı (iki kör eleştirmenden a, b, c için ≥ 8) tam geçilmedi:** on dört şeritten üçü geçti.

| Yüz | Yakın: yeni | Yakın: eski | Oyuncu 1080: yeni | Oyuncu 1080: eski |
|---|---|---|---|---|
| Hikmet | **8-8-8, 8-8-8 geçti** | 5-4-2, 4-4-3 | 8-8-7, 8-8-8 | 7-7-4, 5-5-3 |
| Nihat | 8-8-8, 9-8-7 | 5-4-2, 5-5-2 | 8-7-7, 7-7-7 | 6-5-4, 4-4-4 |
| Fatih | **8-8-8, 8-8-8 geçti** | 6-6-4, 7-7-5 | 8-8-7, 7-7-6 | 4-4-3, 3-3-2 |
| Giustiniani | 9-8-8, 8-8-7 | 6-5-2, 6-6-3 | **8-8-8, 8-8-8 geçti** | 6-6-3, 5-5-3 |
| Theodoros | 7-7-7, 8-7-8 | 6-5-4, 6-5-3 | 8-7-7, 6-6-6 | 7-6-4, 6-6-4 |
| Tolga | 7-6-7, 8-7-7 | 5-5-3, 4-4-2 | 8-7-7, 7-7-7 | 6-6-5, 6-6-4 |
| İmparator | 7-7-6, 7-6-6 | 6-6-3, 6-6-3 | 7-7-7, 7-6-5 | 7-7-5, 6-6-4 |

Hikmet oyuncu 2560×1440: 8-8-7, 8-7-8 (eski 7-7-4, 5-5-3), geçmedi.

Üç şeritte kapıya tek puan kaldı: Nihat yakın, Giustiniani yakın, Hikmet oyuncu (üçünde de bir c). Her hücre o şeridin son ölçümüdür;
son sürümün o pencerede farklı davrandığı bütün oyuncu şeritleri son sürümle yeniden çekilip puanlandı (23. ölçüm).

**Puan ne kadar güvenilir:** aynı ağzın puanı turdan tura ±1 oynuyor (her çekimde baş açısı, her turda eleştirmen değişiyor).
Hikmet yakın, düzeltilmiş çekimle yapılan on bir ölçümün beşinde (7, 8, 9, 16, 18) geçti, altısında geçmedi. Nihat yakın 7. ölçümde
geçmişti, 18.'de geçmedi. "Geçti" sözü "sınırda" diye okunmalı; Giustiniani oyuncu ve Fatih yakın yalnız birer kez geçti.

## Bakılacak kareler

- `kare/<ad>_yakin_once_sonra.jpg`: yedi yüz, üstte eski, altta yeni, aynı cümlenin ardışık 16 karesi (30 kare/sn).
- `kare/<ad>_oyuncu.jpg`: yedi yüz, oyuncunun gördüğü boy.
- `kare/sekiller_<ad>.jpg`: sekiz ağız şekli, önden ve 3/4. `duran/duran_<ad>.jpg`: on iki şekil, önden, 3/4, yandan, 0,6 m ve
  2,2 m, gündüz ve loş.
- `kare/hikmet_konusma.mp4`, `kare/nihat_konusma.mp4`: tam cümle, yakın plan, önce/sonra yan yana, oyunun kendi sesiyle. Son iki
  zamanlama düzeltmesinden önce çekildiler; Hikmet'in cümlesinde iki yerde 10–15 ms fark eder, Nihat'ınkinde hiç.

## Bütün kör ölçümler

İki eleştirmenin a-b-c puanı. İlk altı ölçüm hatalı saatle çekildi (aşağıda), onlar `durum.md`'de.

| Ölçüm | Hikmet yakın | Nihat yakın | Fatih yakın | Tolga yakın | Hikmet oyuncu | Nihat oyuncu |
|---|---|---|---|---|---|---|
| 7 | 8-8-8, 8-8-8 | 8-8-8, 9-8-8 | – | – | 8-7-7, 8-8-7 | 8-7-7, 7-7-7 |
| 8 | 8-8-8, 8-8-8 | 8-8-8, 8-7-7 | – | – | 7-7-6, 8-8-7 | 8-7-7, 7-7-7 |
| 9 | 8-8-8, 8-8-8 | 8-8-7, 8-8-7 | – | – | 8-8-7, 8-8-7 | 8-7-7, 8-8-7 |
| 10 | 7-7-8, 8-8-7 | 8-8-7, 8-8-7 | – | – | 8-8-7, 8-7-7 | 8-7-7, 7-7-7 |
| 11 | 8-8-8, 8-7-8 | 8-8-7, 8-8-8 | 7-7-7, 8-7-8 | 7-6-7, 7-6-7 | 8-8-7, 8-8-7 | 8-8-7, 8-7-7 |
| 12 | – | – | 7-7-7, 8-8-7 | 7-6-6, 7-7-6 | – | – |
| 13 | 8-8-8, 7-7-7 | 9-8-8, 8-8-7 | 8-7-7, 8-7-7 | 8-7-7, 7-6-7 | 7-7-7, 8-8-7 | 7-7-7, 7-7-7 |
| 14 | 8-8-8, 8-8-7 | 9-8-8, 8-8-7 | 8-7-8, 8-7-7 | 8-7-7, 7-7-6 | 8-8-7, 8-8-7 | 8-7-7, 7-7-6 |
| 15 | 8-8-8, 8-8-7 | 8-8-7, 8-8-7 | 8-8-8, 8-7-7 | 8-7-7, 7-6-6 | 7-7-6, 7-7-6 | 7-7-7, 7-7-7 |
| 16 | 8-9-8, 8-8-8 | 8-8-7, 8-8-8 | 8-8-7, 8-7-7 | 7-7-6, 8-7-7 | 7-7-7, 8-8-7 | 7-7-7, 7-7-7 |
| 17 | 8-8-8, 8-8-7 | 8-8-7, 8-8-7 | 8-8-7, 8-8-7 | 7-7-6, 7-7-6 | 8-8-7, 7-8-6 | 8-7-7, 7-7-7 |
| 18 | 8-8-8, 8-8-8 | 8-8-8, 9-8-7 | 8-8-8, 8-8-8 | 7-7-7, 7-7-6 | 8-8-7, 7-7-7 | 8-7-7, 7-7-7 |
| 19 | – | – | – | 7-6-7, 8-7-7 | – | – |
| 23 | – | – | – | – | 8-8-7, 8-8-8 | – |

- Theodoros yakın: 19'da 7-7-7, 8-7-8. Giustiniani yakın: 19'da 7-7-6, 8-7-6; 22'de 9-8-8, 8-8-7.
- İmparator yakın: 19 ve 20'de 7-6-6, 7-6-6; 21'de 7-7-6, 7-6-6.
- Fatih oyuncu: 21'de 7-7-6, 7-7-6; 23'te 8-8-7, 7-7-6. Tolga oyuncu: 21'de 7-7-7, 6-6-7; 23'te 8-7-7, 7-7-7.
- Theodoros oyuncu: 22'de 7-7-6, 6-6-6; 23'te 8-7-7, 6-6-6. Giustiniani oyuncu: 22'de 8-7-7, 7-7-6; 23'te 8-8-8, 8-8-8.
- İmparator oyuncu: 22'de **6-5-6, 6-5-6 (aynı turda eski ağız 7-7-4, 7-7-4: a ve b'de gerileme)**; kökü bulunup düzeltildi, 23'te
  7-7-7, 7-6-5 (eski 7-7-5, 6-6-4).
- Hikmet 2560×1440: 22'de 8-8-7, 7-7-7; 23'te 8-8-7, 8-7-8.

## Bulunan kökler

1. **Ölçü saati.** Yüz sistemi iki güncelleme arasında duvar saatiyle 500 ms geçerse kendini sıfırlıyor (duraklatma koruması).
   Yazılım çizicide her kare bundan uzun sürdüğü için 1–6. ölçümlerde ağız her karede sıfırdan başladı. Oyun hızında bu olmaz.
   Çekim aracı düzeltildi, "önce" de aynı düzeltmeyle yeniden çekildi.
2. **"Ağız yana kayık."** Yama merkezi burun ekseninden kaçıktı (modelde en çok 1,5 mm, Tolga). Yedi yüzde ölçülüp düzeltildi.
   Kalan "yana kayık" notları 3/4 bakışın perspektifi (tahmin).
3. **Bıyık altındaki testere dişi.** Tutam dalgası sütun aralığından sıktı; seyreltildi. Aynı sürümde dişler de sarıdan kırık beyaza
   çekildi; Fatih ve Nihat'ın c puanı bu sürümde yükseldi (hangisinden, ayrı ölçülmedi).
4. **o'da çift dudak halkası.** Dudak ile ağız içi arasında renk basamağı vardı; geçiş kesintisiz oldu.
5. **o/ü'den hemen önce dudağın yayılması ve kısa ünlünün yutulması.** Zamanlama zincirinde iki hataydı.
6. **b/m/p tutuşu öndeki kısa ünlüyü yiyordu** ("saymadım", "Nihat Bey"). Pay önce arkadaki ünsüzden alınıyor.
7. **Uzakta açık-kapalı-açık-kapalı titreme** ("saymadım"). Uzak kamerada ünlüler büyütülüp ünsüzler küçültülüyor; iki ünlü arasındaki
   50 ms'lik d kapalı okunuyordu. Kısa ara ünsüzde ağız artık kapanmıyor. Yalnız uzaklık payıyla çalışır, yakın plan değişmedi.

4–7 yalnız yamalı ağızda; eski modellerin kullandığı `poz()` / `poz_ek()` aynen duruyor.

## Hâlâ kötü olan

- **Oyuncu uzaklığı, c.** Ağız 15–30, dudak 2–3 piksel. Kısık karelerde diş ile dudak tek soluk banda karışıyor. Parlak ışıkta
  (Theodoros, Tolga) dudak tene karışıyor.
- **Tek karede açılma.** Kapalıdan geniş a'ya ara kare yok; eleştirmenler bunu neredeyse her yüzde yazıyor. Kısa ünlünün ilk karesi hâlâ
  neredeyse kapalı.
- 39 m/b/p'nin 6'sı 90 ms'nin, 3'ü 70 ms'nin altında (en kısası 42 ms; eski ağızda 19'u 90 ms'nin altındaydı). Ek 1'deki "≥ 90 ms" bu
  altısında tutmuyor: iki yandaki ünlü de kısa.
- **İmparator:** ağız içi bu ışıkta fazla parlak kırmızı, bıyık "yapıştırılmış" bulunuyor, geniş a'da ağız içinin bir yanı düz.
- **Tolga:** ü'de üst dudağın üstündeki boyalı bıyık gölgesi esniyor; "terlikle"de l-i-k-l birbirine benziyor.
- **Giustiniani yakın:** alt dişler ve dil 3/4 bakışta eğik. Dili genişletmek denendi, dil yanaktan çıktı, geri alındı.
- **Theodoros:** ü'de yuvarlaklık okunmuyor, ı boyunca altı kare aynı duruş.

## Denetimler (son sürüm)

Ağa bakan denetimler (gövde, sınama, söküm, LOD) son GLB'lerle koşuldu; ondan sonra yalnız zamanlama kodu değişti. Öbürleri en son
kodla yinelendi.

| Denetim | Sonuç |
|---|---|
| PARSECHECK | PASS, 401 betik |
| AGIZBIRIM | PASS, hata 0 |
| m/b/p açık kare (`_agiz33h/zaman.tscn`) | 0 / 290 |
| Gövde bit denetimi | 7/7, köşe ve üçgen farkı 0 |
| Sınama (dikiş, delik, perde kayması) ve söküm | 7/7 PASS, 7/7 |
| LOD taraması | 7/7 PASS (Giustiniani: 5.970 → 2.352 → 1.176 → 588 üçgen) |
| Bölüm 3, 12, 14, 23 `--autotest` | PASS, SCRIPT ERROR 0. 23'te iki ESYAAUDIT özet satırı var (`sorun=0`), eski sürümde de aynı |
| Net üçgen artışı | kişi başına 4.450–5.552 (sınır 6.000) |
| GLB artışı | kişi başına 0,78–1,11 MB (sınır 1,2) |
| **YUZTEST** | **FAIL:** 158 modelde yedi hata, hepsi yamalı yedi yüzde ve yalnız `renk/perde` |

YUZTEST'in `renk/perde` ölçütü eski ağdaki ağız cebini arıyor; yeni ağızda o parça yok. Denetim dosyasına dokunulmadı, gevşetilmedi.
Yamalı yüzler için ek dal önerisi `yuztest_oneri.diff`'te. Depo dışı kopyada sınandı: yedi yamalı yüz ve iki eski model PASS; daha önce
bilerek bozulan yama (iç halka 4 mm kaymış) HATA verdi. Öneri karışım şekillerini okuduğu için `--headless` değil `xvfb` + `opengl3` ister.

## Yöntem

- Kareler görünümden kayıpsız PNG. Önce ve sonra aynı replik, kamera, ışık ve kırpım kuralıyla çekildi. Şerit: 24 ardışık kare, 30 kare/sn.
- Kırpım boyu "önce"ninki; merkez iki sürümde aynı kuralla ağza oturuyor.
- Eleştirmenler her turda yeni alt ajandı, sürümü bilmedi; önce/sonra rastgele kodlarla karışık, iki eleştirmene ters sırayla verildi.
  İstem aynıydı. Aynı cümlenin iki şeridi yan yana geldiği için eleştirmen bir çift olduğunu görebiliyor, hangisinin yeni olduğunu değil.
- `kare/` altındaki oyuncu şeritleri 700 KB sınırı için 12 kare ve dar kırpım; puanlanan şerit 24 kare ve tam kırpımdı.
- Fatih'in 43o bölümündeki oyuncu görüntüsünde yüz kapalı, görev gereği bölüm 12 kullanıldı.

## Birleştirme

- `python tools/agiz35/yama.py <model>` (ayarlar `tools/agiz35/ayar.json`). Araç aynı girdiden bit bit aynı GLB'yi üretiyor (Tolga ve
  Giustiniani'de sınandı). Başka dalda yenilenen gövde GLB'si gelirse araç onun üstünde yeniden koşulmalı.
- `yuztest_oneri.diff` uygulanana kadar YUZTEST yedi yüzde FAIL verir.

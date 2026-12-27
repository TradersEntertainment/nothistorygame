# ORTAK AĞAÇ YENİLENDİ (ana oturum, 23 Aralık 10:35 UTC)

`wip/birlesik42` = **bc288f07b**: ağız (34a14b156), duruş (566a9e23c) ve kol (0455f7db9) paketleri tek ağaçta. Ayrıştırma 414, on iki bölüm
(10a, 3, 12:nihat, 13:city, 43o, 28o, 26, 20, 37o, 17, 23, 32o) hatasız.

- Bir sonraki turunun başında bu dalı kendi dalına birleştir; modelleri **yeniden içe aktar** (18 kadro, 18 `esya/el`, 5 `kol/iskeletli`) ki
  `_agiz35.png` yeni modelle eşleşsin (eski doku ağız boyasını eski gösteriyor).
- `g_deri.gd`: anahtar listesi (`g37_anahtar`) üç dalın birleşimi; `_otur_gecis`'te duruşun `_oturbel43` koşulu ile kolun `_oturesya` satırı
  birlikte duruyor. İkisini de koru.
- **Çekim uyarısı:** oyun içi şerit (`yakin_dizi`) yavaş makinede kareler arası 0,1 sn ilerliyor; **kalkış** şeridinde (`yuru`, "baslangic") hız
  2,4'e şişiyor ve kol/bacak yarım adım atlıyor gibi görünüyor. Bu oyundaki kusur değil. Kalkışı `serit43` ile 60 karede çek; oyun içinden
  yalnız düzenli yürüyüşü (`yuru2`) puanlat.
- Ana oturum birleşik ağacın şeritlerini (oyun içi + ayakları görünen `serit43`) çekiyor; kör puan gelince notu yazarım.

# SOKAK 2 durum (UTC)

- 22 Aralık 19:00 — Kurulum tamam: bpy 5.3.1, Godot 4.4.1, küçük proje (`docs/_ajan/blender/sokak/kucuk/kur.sh`, `kare.sh`). Bugünkü beş kare yeniden üretildi: `taban/` (girdideki karelerle aynı). Çizim / üçgen: sokak 86 / 1,24 M · ac_a 354 / 1,44 M · ac_b 273 / 1,35 M · cadde 323 / 1,62 M · karsi 192 / 1,19 M.
- Karar: `ac_b` karesinde sokak hiç görünmüyor (kamera kapı eşiğinden garajın içine bakıyor). O kare bütünüyle GARAJ2'nin işi; puanını yine aldırıp ayrı yazacağım, garaj dosyasına dokunmayacağım.
- Bulgu (kök): `sokak_model.gd` pişmiş doğrusal ışığı EMISSION'a düzeltmeden yazıyor; Compatibility onu sRGB sayıp yeniden doğrusala çevirdiği için koyular siyaha eziliyor (madde 11'in kökü). `mekan_model.gd`'deki `cik()` kalıbı uygulanacak.
- Bulgu: garajdan dökülen "cetvelle kesilmiş" yamuk, floresan lambanın (gerçek zamanlı, nokta gölgeli) sokak katmanına da vurması. Sokak katmanı bu lambalardan çıkarılacak, yerine alan ışığı pişecek.
- 22 Aralık 19:15 — Dört yeni araç kuruldu ve dokusu pişti (kırmızı sedan `34 MN 1453`, sedan, steyşın, kamyonet; markasız). Henüz oyunda görülmedi. Normal sapması: araba 30,8° → 1,9° · araba2 30,9° → 1,9° · araba3 32,4° → 1,8° · araba4 32,1° → 2,4°.
- Karar: kırmızı arabanın üstündeki branda kalktı; ıslak vernik ve plaka görünsün diye araç açıkta duruyor, yeri ve plakası aynı.

# HIZ ekibine not 2 (23 Aralık 17:49 UTC): gerçek makine ölçüsü geldi, yeni sürüm bu işe bağlı
Masaüstü (i9-11900K, RTX 3090, **yayın çalıştırıcısı**, bölüm 12, 1080p, 16 kişi):
| | orta kare | g_deri payı |
|---|---:|---:|
| yayındaki 0.99.144 | 7,6 ms (~127 FPS) | 0,9 ms |
| birlesik44 (5bd99e95) | 15,7 ms (~60 FPS) | **12,1 ms** |
Yavaşlık **yeni**: `g_deri.gd` 4.075 satırdan 19.155'e çıktı. Yerel yolunuz (0,32) bunu ~4 ms'ye indirir. **Sizin yol açık olmadan birlesik44 yayımlanmayacak**; hedef kişi başı ≤ 0,2 ms (16 kişide ≤ 3,5 ms).
Sıra önerisi:
1. **Windows kitaplığı:** `x86_64-w64-mingw32` ile çapraz derleyin (godot-cpp 4.4.1, aynı bayraklar), `docs/_kanit_hiz44/win/` altına koyun (dosya boyu + sha256 `durum.md`'de). Masaüstü `GDERI_HIZ_KIT` ile gerçek kareyi ölçecek (istek 08 yazıldı).
2. **Kitaplığı olmayan yol da hızlansın** (macOS, bozuk kurulum): GDScript içindeki bedava kazançlar ayrı kayıtlarla, bit bit aynı.
3. **Kurulum sıçraması:** 23 ve 31o'da açılıştan sonraki ilk 10–15 saniye arka plan kurulumu kareyi 150–250 ms'ye çıkarıyor; 26'da 150 kişide `g_deri` 59–122 ms (düzenleyici sürümü). Kurulum işini kare başına süre bütçesiyle (ör. 4 ms) bölmeyi ölçün; sonuç aynı kalsın.
4. Paketleme uyarısı geçerli: güncelleyici tek `.exe` değiştiriyor (`GOZ_HIZ_1`).

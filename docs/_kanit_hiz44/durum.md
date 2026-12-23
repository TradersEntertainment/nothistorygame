# HIZ 44 durum: SÜRÜYOR

UTC saat · ne yapıldı · önce/sonra süre · eşdeğerlik ölçüsü · kalan

- 16:32 · ölçüm düzeni kuruldu (`tests/_hiz44/`), taban tablosu `olcu.md` · kişi başı 0,69-0,92 ms (koşuda 1,3) · aynı kodun iki koşusu bit bit aynı · hızlandırma başlıyor

## Karar 1: yol (16:35)
- Ölçü süreyi ~100 işleve düz yayılmış gösteriyor: en büyük işlev %9. Elle birkaç çekirdek taşımak hedefin (1/4) yarısını bile vermez; 5-6 bin satırı elle C++'a yazmak ise başka ekipler aynı dosyayı değiştirdiği için her gün eskir.
- Seçilen yol, iki koldan:
  1. **GDScript içinde bedava olanlar** (küçük kayıtlar, bit bit aynı): B44 hemen alabilir, yerli kütüphanesi olmayan oyuncuya da yarar.
  2. **Çevirici** (`tools/hiz/`): GDScript kaynağından aynı işlevin C++'ını üreten araç. Kaynak tek kalır (GDScript); ekip dosyayı değiştirince C++ yeniden üretilir. Çevrilemeyen işlev GDScript'te kalır. Kütüphane yoksa ya da kaynağın özeti tutmuyorsa eski yol aynen çalışır.
- Kapı: iki yolun dökümü `kiyas.py` ile bit bit (en kötü 0,2 mm / 0,05°).

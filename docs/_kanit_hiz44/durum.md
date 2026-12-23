# HIZ 44 durum: SÜRÜYOR

UTC saat · ne yapıldı · önce/sonra süre · eşdeğerlik ölçüsü · kalan

- 16:32 · ölçüm düzeni kuruldu (`tests/_hiz44/`), taban tablosu `olcu.md` · kişi başı 0,69-0,92 ms (koşuda 1,3) · aynı kodun iki koşusu bit bit aynı · hızlandırma başlıyor

## Karar 1: yol (16:35)
- Ölçü süreyi ~100 işleve düz yayılmış gösteriyor: en büyük işlev %9. Elle birkaç çekirdek taşımak hedefin (1/4) yarısını bile vermez; 5-6 bin satırı elle C++'a yazmak ise başka ekipler aynı dosyayı değiştirdiği için her gün eskir.
- Seçilen yol, iki koldan:
  1. **GDScript içinde bedava olanlar** (küçük kayıtlar, bit bit aynı): B44 hemen alabilir, yerli kütüphanesi olmayan oyuncuya da yarar.
  2. **Çevirici** (`tools/hiz/`): GDScript kaynağından aynı işlevin C++'ını üreten araç. Kaynak tek kalır (GDScript); ekip dosyayı değiştirince C++ yeniden üretilir. Çevrilemeyen işlev GDScript'te kalır. Kütüphane yoksa ya da kaynağın özeti tutmuyorsa eski yol aynen çalışır.
- Kapı: iki yolun dökümü `kiyas.py` ile bit bit (en kötü 0,2 mm / 0,05°).
- 17:32 · **çevirici çalışıyor** (`tools/hiz/`, 298/299 sıcak işlev C++'ta; `kavrama._jest_yan` GDScript'te kalıyor) · makine paylaşımlıyken iki yol aynı anda koşturuldu: yürüyen 16 kişi 2,16 → 1,01 ms/kişi (**0,47**), duran 0,97 → 0,72 (0,74), konuşan 1,91 → 1,44 (0,76); sakin makine sayısı henüz ölçülmedi · eşdeğerlik: `karma` 8 kişi 1100 kare, `konus` 130, `dur` 80, `tirman` 160: **hepsi bit bit aynı** · sınama listesi yerel yolla: PARSECHECK 417, el_esya 0, klip_dongu 0 (158 model), AYAKKAYMA 0, 3, 10a, 12:nihat, 13:city, 43o PASS, SCRIPT ERROR 0; **26 yerel yolla 560 sn'de bitmedi (zaman aşımı), nedeni aranıyor** · kalan: 1/4 hedefi, 158 modelin dökümü, paketleme (Windows, macOS), kare görüntüsü farkı

## Karar 2: üyelere doğrudan erişim (17:05)
- İlk sürüm üyeleri `Object.get/set` ile okuyup yazıyordu: kişi başı karede 535 okuma + 215 yazma, motor çağrılarının %53'ü. Yerine örneğin üye dizisine doğrudan erişiliyor (sanal makinenin kendisi gibi): 0,56 → 0,41 ms/kişi (ölçüm derlemesi).
- Dizinin yeri sabit yazılmadı: başta `hiz_sonda.gd` örneğinde bilinen değerler güvenli okumayla (geçersiz adres çökertmez) aranır, ikinci bir sınıfta ve yazma/okuma ile doğrulanır. Tutmazsa kitaplık kullanılmaz, GDScript yolu sürer.

## Bulgu: eşdeğerlik sınamasında nesne kimliği
- Yüzün rasgele tohumu ve evreler `get_instance_id()`'den. Eski yol kitaplığı açıp nesnesini bırakınca kimlikler kayıyor, iki yol 9,5 mm'ye kadar ayrışmış görünüyordu; hesapta fark yoktu. Eski yol da artık nesneyi tutuyor (`hiz.gd` `_tut`).

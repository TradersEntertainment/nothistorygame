# Yeni sürüm nasıl çıkar (Windows, Linux/Steam Deck, Mac)

Oyunun paketi (`GercekTarihBuDegil.pck`) bütün sistemlerde aynıdır; yalnız motor dosyası değişir.

## Sıra
1. Paketi üret (`arac/ara_aday.sh`), `VERSION`'ı önce artır.
2. Linux ve Mac için bir kez: resmî `Godot_v4.4.1-stable_export_templates.tpz` dosyasını indir (godotengine/godot, sürüm 4.4.1-stable; 1.206.040.900 bayt).
3. `bash installer/yayin/hazirla.sh 0.99.146 "0.99.146: kısa ad" [şablon.tpz]`
   Kurucuyu derler, motorları çıkarır, `kurulum.json`'u yazar, bütün kurucu denemelerini koşar. Hiçbir şeyi yayınlamaz.
   `ONCEKI=<yayındaki pck>` verilirse oyuncunun kaç MB indireceğini, `ESKI_KURUCU=<yayındaki Setup>` verilirse eskiden geçişi de dener.
4. Gerçek boyda prova: `python installer/yayin/yayin.py sunucu 8917`, sonra kurucuyu `--klasor <boş> --kaynak http://127.0.0.1:8917/kurulum.json --acma` ile aç.
5. `python installer/yayin/yayin.py yukle`: parçaları **taslak** ön sürüme koyar.
6. Sahibinin izniyle: taslağı aç, `kurulum.json`'u sitede `data/kurulum.json` yap, `GercekTarihBuDegil-Kur.sh`'i `data/` altına koy (`.desktop` onu oradan alır), `data/changelog.json` satırı, indirme düğmeleri.
7. En son ana dala `VERSION`.

Sıra önemli: `kurulum.json` siteye konduğu anda kurulu oyunlar güncellenir; parçalar o sırada açık olmalı.

## kurulum.json
| Alan | Kim okur |
|---|---|
| `surum`, `ad` | herkes |
| `calistir`, `dosyalar[]` (üstte) | yalnız 1.0 kurucu (0.99.145 ile dağıtılan) |
| `platformlar.{windows,linux,mac}` = `{calistir, dosyalar[], kurucu?}` | 2.0 kurucular; yoksa Windows üstteki listeyi okur |
| `kurucu` | kurulu `Baslat.exe` kendini bununla yeniler (linux'ta `platformlar.linux.kurucu` → `kur.py`) |

`dosyalar[]` = `{ad, yer?, boy, parcalar: [{url, boy, sha256}]}`. Parça en çok 500 MB (GitHub sınırı 2 GB). `yer` yalnız Mac'te: `.app` içindeki klasör.

**Köprü:** 1.0 kurucu farkı bilmez, her güncellemede 5,6 GB indirir. Üstteki listede yalnız yeni kurucu (`Kurucu2.exe`) durursa 1.0 onu indirip açar, o da yalnız değişen kısmı alır ve `Baslat.exe`'nin yerine geçer. Kapatmak: `yayin.py hazirla … --koprusuz` (o zaman eskiler bir kez daha tamamını indirir).

## Yalnız değişen kısım nasıl iner
Paketin başında bir dizin var: her içeriğin yeri, boyu, md5'i. Kurucu yeni paketin dizinini (3-4 MB) indirir, kurulu paketinkiyle karşılaştırır, aynı içerikleri yerelden kopyalar, ötekileri `Range` ile indirir. Yeni paket yan dosyada (`.indir`) kurulur; her 500 MB'lık parçanın sha256'sı tutunca yerine geçer. Tutmazsa önce yalnız md5'i tutmayan içerikler, o da olmazsa o parçanın tamamı iner. Geçici olarak paket kadar (5,5 GB) boş yer ister.
Bunun için `kurulum.json`'a hiçbir şey eklenmez; paketin biçimi değişirse (Godot 4.5+) kurucu kendiliğinden tam indirmeye döner, `kurucu/Fark.cs` ve `linux/kur.py` birlikte yenilenir.

## Elle bakılacaklar (burada sınanamadı)
- **Steam Deck:** masaüstü kipinde `GercekTarihBuDegil-Kur.desktop`'a çift tık; oyunun açılması; güncelleme penceresi (zenity); "Add to Steam".
- **Mac:** `GercekTarihBuDegil-Kur.command`. İmzasız olduğu için ilk açılışta **sağ tık → Aç**; yeni macOS'ta olmazsa Sistem Ayarları → Gizlilik ve Güvenlik → **Yine de Aç**. python3 ister (`xcode-select --install`). Güncelleme için aynı dosya yeniden açılır.

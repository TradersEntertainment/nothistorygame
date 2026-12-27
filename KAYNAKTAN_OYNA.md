# Son hâli kaynaktan oynamak (dal `wip/asci44`, ARA HÂL)

Bu dal oyunun üzerinde çalışılan en yeni hâlidir: yeni Fatih ve Tolga, 1815 (Napolyon) uğrağı, yeni Türkçe sesler.
Yayındaki sürüm değildir; yarım yerler vardır. Yayındaki sürüm: [Releases](https://github.com/TradersEntertainment/nothistorygame/releases/latest).

**Gerekenler:** Windows, 25 GB boş disk, Git ve [Godot 4.4.1 (standart)](https://godotengine.org/download/archive/4.4.1-stable/).

1. Dalı indir (bütün geçmişi değil, yalnız son hâli):
   `git clone --depth 1 -b wip/asci44 https://github.com/TradersEntertainment/nothistorygame.git`
2. Klasörün içinde `KAYNAKTAN_OYNA.bat` dosyasını aç, Godot'nun .exe yolunu sorunca yapıştır.
   İlk açılışta modeller ve dokular içe aktarılır; uzun sürer (yarım saati bulabilir), pencere kapanmasın.
   Sonraki açılışlar kısa sürer.

Bir bölümü doğrudan açmak: `KAYNAKTAN_OYNA.bat 12` (12: Sultan'ın otağı, 17: Zaman Bürosu ve 1815 kapısı, 24o: açık ordugâh).

Bilinen eksikler: İngilizce konuşmalar daha eski seslerle · ilk açılış yavaş · 32o ve 34o'da deneme botu birer hata yapıyor (bölümler bitiyor).

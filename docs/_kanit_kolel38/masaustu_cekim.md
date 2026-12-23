# Ekran kartlı bilgisayarda şerit çekimi (kol, el, eşya)

Dal: `wip/kolel43` · Godot 4.4.1 · Python 3 ve Pillow (`pip install pillow`) · yaklaşık 10 GB boş yer

Çekim, oyunu kendi kendine oynatır ve seçilen kişinin hareketini 12 karelik şeritlere döker. Oyun penceresi açılır;
çekim sürerken pencere simge durumuna küçültülmesin.

## Tek komut (ayrı bir klonda)

Araç `project.godot` ve `hud.gd` dosyalarına geçici satır ekler. Bu yüzden çalışma klasöründe değil, yeni bir klonda
çalıştırılır; o klondan hiçbir şey kaydedilmez.

```
git clone --depth 1 --branch wip/kolel43 https://github.com/tradersentertainment/nothistorygame cekim_kolel43
cd cekim_kolel43
python tools/hareket37/masaustu_cekim.py --godot "C:\...\Godot_v4.4.1-stable_win64_console.exe"
```

Yalnız bazı bölümler için adlarını sona yaz: `... --godot "..." 10a 12:nihat 23`

Çıktı: klonun yanındaki `serit_kolel43` klasöründe `serit_<bölüm>_<kişi>_<an>_<açı>.jpg`. Bana gereken yalnız bu
`serit_*.jpg` dosyaları (`kare/` klasörü gerekmez): `docs/_kanit_kolel38/masaustu/` altına konup bu dala gönderilsin.

## Bölümler ve kişiler

Süreler bu ortamın ekran kartsız çekiminden ölçülmüştür; bölümün kendi akışı beklendiği için ekran kartıyla da
birkaç dakikanın altına inmez.

| Bölüm | Bakılan | Buradaki süre |
|---|---|---|
| 10a | Nihat, Fatih, iç oğlanı | 5 dk |
| 12:nihat | Nihat, form gösterme | 4 dk |
| 3 | Hikmet (tepsi), Rıza, Müfide | 7 dk |
| 43o | Fatih | 8 dk |
| 20 | hamallar, Giustiniani | 9 dk |
| 26 | fıçı, sepet, kalas, muhafız, mızrakçı, tokmakçı | 8 dk |
| 23 | İsmail, imparator, Theodoros, Giustiniani, Minotto, Notaras | 11 dk |
| 28o | Fatih, Urban, halatçılar | 14 dk |
| 13:city | kadınlar, erkekler, keşiş | ölçülmedi |
| 10g:fatih | Fatih'in aldığı mektup (yalnız bu yolda oynanır) | ölçülmedi |
| 10z | Fatih'in tabağı | 21 dk (tabak bölümün 10. dakikasından sonra) |

## Araçsız tek bölüm

Klonda araç bir kez çalıştıysa (geçici satırlar eklenmişse):

```
PACE=1 YAKINDIZI=/tam/yol/cikti DIZI_BOLUM=10a DIZI_KIM=nihat,fatih DIZI_ACI=oyun,on34,yan \
  godot --path . --rendering-driver opengl3 --resolution 1600x900 -- --chapter=10a --autotest
python tools/hareket37/serit.py /tam/yol/cikti 10a
```

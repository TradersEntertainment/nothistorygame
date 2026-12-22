# SOKAK 2 — garajın önündeki mahalle sokağı (Bölüm 1, gece 03.00, yağmur sonrası): 5,5'ten 8'e (22 Aralık)

Oyun: "Gerçek Tarih Bu Değil" (Godot 4.4.1, `gl_compatibility`, birinci şahıs). Sokak Blender'da kodla çizildi, ışığı pişti ve oyunun içinde. Bugünkü hâli `docs/_kanit_sokak2/girdi/bugun_a…d.jpg` (a `sokak`: garajın içinden, b `ac_a`: tamirhanenin karşısı, c `cadde`: boydan, d `karsi`: karşı sıra). İki kör eleştirmen **4,5 / 5,5 / 6 / 6–6,5** verdi; tam metin `girdi/elestiri_1.md`: önce onu baştan sona oku, her maddesi yapılacak listenin parçasıdır. **Geçme notu her karede 8.** Hava ve renk beğenildi (turuncu–lacivert gece, ıslak zemin, cumbalı ev, telli gökyüzü): onu koru.

## Senin işin: model, doku, pişmiş ışık, yerleşim ve `sokak_model.gd` (kaynak `docs/_ajan/blender/sokak/`: `sokak.py`, `sokak2.py`, `malz2.py`, `gece.py`, `yerlesim.py`, `pisir_sokak.py`, `yansi.py`, `hepsi.sh`, `ikinci.sh`)
1. **Arabalar baştan (engel; dört karenin üçünde ilk görülen kusur).** 1970–90'ların yerli sedanlarını andıran, markasız iki üç gövde (sedan, steyşın, küçük kamyonet). Lastik kalın ve yanaklı, jant dolu (arkada disk), üst üçte biri çamurluğun içinde, çamurluk içi kapalı ve koyu; gövde yere göre doğru yükseklikte; tampon gövdeye bağlı; cam yarı saydam, içeride koltuk ve direksiyon silueti, camda cephe yansıması; vernikli ıslak boya, damla; altında temas karartısı. Kırmızı araba (plaka `34 MN 1453`) oyunda önemli: yeri ve plakası kalır. `araba2` geçen araba olarak da kullanılır (`disari()`: `g._car`).
2. **Asfalt (engel):** turuncu iri benek ve ölü siyah lekeler gider. Küçük, düşük karşıtlıklı, uzaklıkla silinen tane; büyük ölçekte ton farkı, yama, tekerlek izi, yağ lekesi, ince çatlak. **Su birikintisi su gibi okunur:** sınırı yumuşak, içinde cephe, pencere ve lamba yansır, kenarında ince parlak hat; ıslak ama susuz yerde geniş uzamış yansıma. Kopuk yansıma kıymığı, düz kesik kenar kalmaz.
3. **Garajdan dökülen ışık (engel):** cetvelle kesilmiş yamuk yerine geniş yarı gölgeli, kapıdan 2–3 m sonra sıfırlanan ışık; rengi makinenin turkuazına çalar; ıslak zeminde halkanın turkuaz yansıması. (Garajın içi ve kepenk GARAJ2 ekibinin: `wip/garaj-atolye`; onların dosyalarına dokunma, gerekeni rapora yaz.)
4. **Sokağın sonu (engel):** düz gri kutu yerine kaçış noktasına yakışan bir bitiş: sokak hafif kıvrılıp kaybolur, köşede ışıklı bir apartman, arkada tepeye tırmanan evler, uzakta bir minare ve kubbe silueti, pus.
5. **Bakkalın üstündeki duvar (engel):** cam mozaik (BTB) kaplama altın pullu tel gibi parlıyor. Mozaik taneleri düşük karşıtlıkla okunsun, parlama tek geniş ve yumuşak lekede toplansın. Kökü gölgelendiricide: ince kabartmadan yansıma. Hazır çözüm `docs/_ajan/gorev/BURO2_ek2.md` ve `scripts/level/mekan_model.gd` (sakin yansıma normali, 3. basamak kabartmadan pürüz payı): aynı kalıbı `sokak_model.gd`'ye uygula.
6. **Pencereler ve vitrinler:** beyaz kâğıt değil oda: perde, avize, saksı ve dolap silueti, içeri derinlik (paralaks ya da arkada sığ oda), sıcak sarı ve taşmayan parlaklık, her pencere başka. **Bakkal bakkal gibi:** raflarda paket, şişe, konserve biçimleri, tezgâh, terazi, buzdolabı ışığı; dükkândan dükkâna başka. Vitrinin ışığı kaldırıma, kasalara, tenteye, konteynere vurur.
7. **Mavi şeritler:** pencere ve kapı girintilerinin yan yüzleri düz mavi parlıyor: duvar malzemesi, kuytu karartısı.
8. **Ağaç:** gerçek taç hacmi (yaprak kümeleri dala bağlı, siluet dolu, alttan lamba ışığı); havada kıymık yok.
9. **Rögar kapağı:** dökme demir, kabartmalı, çerçeveli, ıslak. **Garaj eşiği** ve yakın kaldırım: doku yoğunluğu 3–4 kat; karo ıslak, derzde su, yaprak, izmarit, kırık karo; kaldırım bu kadar açık krem değil.
10. **Tekrar:** sağdaki ve soldaki cephe kümeleri birbirinin kopyası (aynı berber, kapı, payanda): cephe başına renk, dükkân türü, kepenk rengi, balkon eşyası değişir. **Tabelalar okunur** (harf–zemin parlaklık farkı en az 4:1, payandanın arkasında kalmaz).
11. **Kapı ile garaj arasındaki dikey yarık** (c karesi, 100–115, 350–590) kapanır. **Koyu yerler** siyaha çökmez: lacivert gök dolgusu.
12. **Yaşam:** kedi (var olan yerleri ve arabanın kaputu), çöp poşeti, park etmiş bisiklet ya da moped, balkonda çamaşır, camda televizyon mavisi. Hareketli canlı ekleme: yalnız duran nesne.

## Bağlayıcı kök: `docs/_ajan/gorev/BURO2_ek2.md`
Pahlı düz yüzlerin köşe normalleri pahla ortalanıyordu ("yastık" yüz). `pisir_sokak.py` pişirmeden önce `agirlikli_bl.uygula(o)` çağırsın; her grupta `sapma` ≤ 5° (kumaş, yaprak, araba kaportası, torna hariç), satırını `durum.md`'ye yaz. **Işığı da yeni normalle yeniden pişir.**

## Değişmeyenler
Yol, kaldırım, garaj kapısı, bina cephe düzlemleri ve çarpışmalar (`garage.gd` `_build_outside`, `garage_street.gd`), yatak odasının penceresinden görünen karşı sıra (`yatak_model.gd` bu sokağı kullanır: `kur(root, sec)` imzası ve `sec` anahtarları kalır). `mekan_model.gd`, `garaj_model.gd`, `yatak_model.gd`, bölüm dosyaları değişmez.

## Nasıl
- Kaynakları `/root/is/blender/` altına kopyala (betikler bu yolu kullanır). Pişirme sırası `sokak/hepsi.sh` → `ikinci.sh` → `yansi.py` → `paket.py` (çıkış bu deponun `assets/models/g/mekan_b1/sokak/`'ı). Yalnız değişen modelleri tam boy pişir; önce küçük boyda (512) dene.
- Python 3.13 + `pip install bpy==5.3.1 numpy scipy pillow` (gerekirse `uv`). `mathutils`'ten önce `import bpy`.
- Godot 4.4.1 linux: `https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_linux.x86_64.zip`. Bütün oyunu içe aktarma; **küçük proje** kur: kalıbı `docs/_ajan/blender/buro/kucuk/` (büro ekibinin çalışan örneği). Kamera ve kare betiği `tests/_cevre/garaj_kare.gd`, `DISARI=1` ile (`YALNIZ` adla: sokak, ac_a, ac_b, cadde, karsi). Değerlendirme beş kamera.
- Boyut: `mekan_b1/sokak` toplamı 85 MB; en çok %15 artar. Bugün 71–301 çizim, 1,2–1,6 milyon üçgen: aşma (tekrar eden binalar çoklu ağ olabilir).

## Kurallar
- **Geçme notu 8/10:** üretimde görev almamış iki Opus 5.6 eleştirmen (kendi alt ajanların; yalnız tam boy kareye bakarlar; ölçek: 10 = yüksek bütçeli canlandırma filmi karesi, 8 = oyuncu "çok güzel" der, gözü hiçbir hataya takılmaz) **beş kamerada** da en az 8 verene dek sürdür; her tura yeni eleştirmen. Kareleri sen de tam boy aç. Kötüyse kötü yaz.
- KUTU YASAĞI (düz kutu, silindir, koni görünen hiçbir şey yok), HAVADA DURAN HİÇBİR ŞEY OLMAZ, TEK GÖRSEL DİL, görsel indirim yok. Hazır model, hazır fotoğraf, ücretli hizmet, gerçek marka yok.
- Yalnız bu depo, yalnız `wip/sokak-atolye` dalı. PR yok, başka dal yok, zamanlayıcı yok, denetim susturma yok. Yardımcı ajan serbest (en çok 4 aynı anda, Opus 5.6).
- Uzun işleri arka plana al ve böl; her doğrulanmış adımda kaydet + gönder. Kanıt `docs/_kanit_sokak2/` (kareler JPG 1600 × 900; .blend gönderme).
- `docs/_kanit_sokak2/durum.md`: her adımda bir satır (UTC saat, ne bitti, iki eleştirmenin puanları, hâlâ kötü olan). Bitince son satır `SOKAK2: BİTTİ`. Sahte ölçüm yazma.

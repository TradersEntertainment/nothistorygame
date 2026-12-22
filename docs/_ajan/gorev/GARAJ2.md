# GARAJ 2 — Hikmet'in atölyesi (Bölüm 1–2, gece): 5,6'dan 8'e (22 Aralık)

Oyun: "Gerçek Tarih Bu Değil" (Godot 4.4.1, `gl_compatibility`, birinci şahıs). Oda Blender'da kodla çizildi, ışığı pişti ve oyunun içinde. Bugünkü hâli `docs/_kanit_garaj2/girdi/bugun_a…d.jpg` (a oyuncu, b sol, c sag, d kapi). İki kör eleştirmen **6,5 / 6–6,5 / 5,5 / 3,5–4** verdi; tam metin `girdi/elestiri_1.md`: önce onu baştan sona oku, her maddesi yapılacak listenin parçasıdır. **Geçme notu her karede 8.**

Sahne: emekli mucit Hikmet'in garajında ev yapımı zaman makinesi (Zamanatör 3000) çalışır. Oyunun ilk büyük mekânı: oyuncu buraya girince "vay" demeli. Sıcak tezgâh lambası ile turkuaz makine arasındaki karşıtlık sahnenin kalbi.

## Senin işin: model, doku, pişmiş ışık (kaynak `docs/_ajan/blender/garaj/`: `sahne.py`, `malz.py`, `kit.py`, `pisir.py`, `hepsini_pisir.sh`, `yansima.py`)
1. **Kepenk (engel):** duvardaki gerçek açıklığa otursun: betonarme lento, sarma kutusu, yanlarda U ray (dilim uçları rayın içinde biter), altta lastik takozlu kalın alt çıta yere değer, ortada kol, kilit, asma zincir. Kanatlar oyunda açılır (`Kanat0…6` kopyalanır, `garage.gd` hareket ettirir): kinematik ve konumlar aynı kalır; açık hâl (`outside`) da doğru dursun.
2. **Ayna (engel):** rafın arkasındaki duvarda çerçevesiz, iri pikselli yansıma. Yeri ve kodu `garage.gd` + `mirror.gd`: gerçek ayna olarak okunsun (çerçeve, köşesi kırık/sırlı kenar, asıldığı çivi), çözünürlüğü ekrana göre yeterli, raf arkasında kalıyorsa rafın eşyası önünden çekilir. Oyun o aynayı kullanıyorsa işlevi aynı kalır.
3. **Lamba (engel):** yeşil abajurun içi ışıldar, ampul görünür, tezgâhta kenarı yumuşak sıcak havuz, duvarda ılık hale (pişmiş ışıkta 2–3 kat güç). Gölgelendiricinin hazır "lamba" özelliği var (`mekan_model.gd` içinde `uniform vec3 lamba`; büroda `buro_model.gd` kullanıyor): aynı kalıpla `garaj_model.gd`'ye ekle.
4. **Raf köşesi (engel) ve koyu yerler:** makinenin turkuazı ve lambanın sekmesi raflara, zemine, lastiklere ulaşsın; siyaha çöken yer kalmasın (tavan köşeleri, raf altı, lastik yığını). Kepenk köşesine ikinci küçük ışık nedeni (kepenk altından sızan sokak lambası, prizdeki gece lambası).
5. **Yazılar dokuya basılır:** bobindeki "YÜKSEK GERİLİM" kelepçeli sarı emaye levha (yıldırım simgesi); patent afişi yeniden dizilir (üstte başlık, altta çizim, sağ altta dolu kaşe); 1977 takvimi gerçek kâğıt (koyu bantta yıl, kıvrım, gölge); mantar panonun notları okunur el yazısı ve makine eskizi, kâğıttan taşmaz. Oyunun Label3D'leri (`garage.gd` 231, 254, 297 ve pano notları) `garaj_model.gd`'de gizlenir. Dil Türkçe; oyun İngilizce de çalışıyor: afiş ve levhanın İngilizce dokusu da hazır olsun (`tr()` anahtarı varsa ona bağla, yoksa rapora yaz).
6. **Boş çerçeve bilerek boş** (gizli sonda içine fotoğraf gelir; `frame_inner`). Boş ama "eksik doku" değil: sararmış arka mukavva, dört köşede fotoğraf köşebendi, ortada solmamış dikdörtgen iz, altta küçük pirinç plaka, camda hafif yansıma. `frame_inner`'ın işlevi kalır.
7. **Tezgâh:** çekmeceler kuşaktaki yuvaya oturur (3–4 mm aralık, kızak); tahta 5–6 geniş kalas (budak, yağ lekesi, çentik; tarama çizgisi yok); lambanın altında çalışma öbeği (açık devre, havya, vidalar, eskiz, çay bardağı); kahverengi silindir gerçek koli bandı makarası. Takım panosu ile mantar pano üst üste binmez.
8. **Raflar yaşanmış:** kırk yılın yığını; arkalı önlü, üst üste, etiketli kavanozlar, kablo yumakları, eski dergiler, lambalar. Oyunun toplanan/kullanılan eşyalarının yeri (termos, limonata/şişe, küp, telefon) açık kalır: `garage.gd` ve `chapter1.gd`'den oku.
9. **Boş yarı** (kepenk tarafı zemin ve sağ duvar): bisikletin altına ve sağ duvara işe yarar eşya (el arabası, kış lastiği, tente, asılı hortum, merdiven), zeminde yağ lekesi ve su birikintisi; yürüme alanı ve çarpışma değişmez.
10. **Duvar–tavan birleşimi** (d karesi sol üst, yırtık kenar) düzelir; kirişler oturur.
11. **Halka gölgeleri** arka duvarda keskin ve koyu: gölge uzakta yumuşar, koyuluğu yarıya iner, halkaların silueti duvardan ayrılır.

Kişiler (Hikmet'in ışığı) bende: `kisi_isik.gd`'yi değiştirme; Hikmet'in duruş yeri ve konuşma kamerası değişmez. Ama makineden gelen turkuazın kişiye de vurması için `garaj_model.gd`'de gereken lamba ayarını yapabilirsin (yer, güç, katman; rapora yaz).

## Bağlayıcı kök (yeni bulundu): `docs/_ajan/gorev/BURO2_ek2.md`
Pahlı düz yüzlerin köşe normalleri pahla ortalanıyordu ("yastık" yüz). `pisir.py` pişirmeden önce `agirlikli_bl.uygula(o)` çağırsın; her grupta `sapma` ≤ 5° (kumaş, torna hariç), satırını `durum.md`'ye yaz. **Işığı da yeni normalle yeniden pişir.**

## Değişmeyenler
Oda ölçüsü, çarpışmalar, makinenin hareketli parçaları (halkalar `rings`, `lever`, `_needles`, `fluoro_tube`, `_core`, `_beacon_ball`), etkileşim yerleri `garage.gd` sabitlerinde: aynen kalır. `mekan_model.gd` bende (değişiklik gerekiyorsa rapora yaz); `garaj_model.gd` senin. `garage.gd` ve bölüm dosyaları değişmez.

## Nasıl
- Kaynakları `/root/is/blender/` altına kopyala (betikler bu yolu kullanır). Pişirme sırası `garaj/hepsini_pisir.sh` → `gi_temiz.py`/`yansima.py` → `paket.py` (çıkış bu deponun `assets/models/g/mekan_b1/garaj/`'ı). Yalnız değişen grupları tam boy pişir; önce küçük boyda (512) dene.
- Python 3.13 + `pip install bpy==5.3.1 numpy scipy pillow` (gerekirse `uv`). `mathutils`'ten önce `import bpy`.
- Godot 4.4.1 linux: `https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_linux.x86_64.zip`. Bütün oyunu içe aktarma; **küçük proje** kur: kalıbı `docs/_ajan/blender/buro/kucuk/` (büro ekibinin çalışan örneği). Kamera ve kare betiği `tests/_cevre/garaj_kare.gd` (`YALNIZ` adla: oyuncu, hikmet, sol, sag, panel, kapi). `oyuncu` kamerasında kişi makineyi kapatıyorsa değerlendirme için bir de kişisiz kare çek.
- Boyut: `mekan_b1/garaj` toplamı 76 MB; en çok %15 artar. Üçgen toplamı ≤ 2,2 milyon ekranda, çizim ≤ 460 (bugünkü `kapi` karesi); azaltabiliyorsan azalt.

## Kurallar
- **Geçme notu 8/10:** üretimde görev almamış iki Opus 5.6 eleştirmen (kendi alt ajanların; yalnız tam boy kareye bakarlar; ölçek: 10 = yüksek bütçeli canlandırma filmi karesi, 8 = oyuncu "çok güzel" der, gözü hiçbir hataya takılmaz) **altı kamerada** da en az 8 verene dek sürdür; her tura yeni eleştirmen. Kareleri sen de tam boy aç. Kötüyse kötü yaz.
- KUTU YASAĞI (düz kutu, silindir, koni görünen hiçbir şey yok), HAVADA DURAN HİÇBİR ŞEY OLMAZ, TEK GÖRSEL DİL, görsel indirim yok. Hazır model, hazır fotoğraf, ücretli hizmet yok.
- Yalnız bu depo, yalnız `wip/garaj-atolye` dalı. PR yok, başka dal yok, zamanlayıcı yok, denetim susturma yok. Yardımcı ajan serbest (en çok 4 aynı anda, Opus 5.6).
- Uzun işleri arka plana al ve böl; her doğrulanmış adımda kaydet + gönder. Kanıt `docs/_kanit_garaj2/` (kareler JPG 1600 × 900; .blend gönderme).
- `docs/_kanit_garaj2/durum.md`: her adımda bir satır (UTC saat, ne bitti, iki eleştirmenin puanları, hâlâ kötü olan). Bitince son satır `GARAJ2: BİTTİ`. Sahte ölçüm yazma.

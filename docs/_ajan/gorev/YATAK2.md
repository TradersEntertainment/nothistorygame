# YATAK 2 — Tolga'nın yatak odası (Bölüm 1, gece 03.00): 6'dan 8'e (22 Aralık)

Oyun: "Gerçek Tarih Bu Değil" (Godot 4.4.1, `gl_compatibility`, birinci şahıs). Oda Blender'da kodla çizildi, ışığı pişti ve oyunun içinde. Bugünkü hâli `docs/_kanit_yatak2/girdi/bugun_a…d.jpg`. İki kör eleştirmen **6,5 / 5–5,5 / 6,5 / 5,5** verdi; tam metin `girdi/elestiri_1.md`: önce onu baştan sona oku, her maddesi yapılacak listenin parçasıdır. **Geçme notu her karede 8.**

Sahne: Tolga (günümüz, sigortacı) yatakta uyanır, komodinde telefon çalar (kırmızı rakamlı saat 03.00), pencereye bakar, kalkar, terliğini giyer, kapıdan çıkar (`scripts/chapter1.gd` 299–420, `scripts/level/bedroom.gd`). Lambalar kapalı; ışık pencereden (sodyum sokak lambası + mavi gece göğü) ve telefondan gelir.

## Senin işin: model, doku, pişmiş ışık (kaynak `docs/_ajan/blender/yatak/`: `oda.py`, `isik.py`, `bake.py`, `takim2.sh`; ortak çanta `garaj/kit.py`)
1. **Yerdeki "bulut" lekesi (engel):** parke cilası pencereyi küçük ve bulanık panoramadan yansıtıyor. Panorama daha büyük ve keskin olsun, yansıma pencere biçiminde (kayıtlı, perdeli) okunsun; parke pürüzü 0,45–0,6; pürüzde leke yok.
2. **Kumaşlar baştan, kumaş benzetimiyle** (`benzet.py` ya da kendi çözücün; Blender'ın kumaşı da olur): battaniye (diz izi, çapraz çekme, üst üste iki üç büyük kat, kalın dikişli etek; çizgi ağla birlikte kıvrılır, zikzak yok, alttaki ağ dışarı vurmaz), çarşaf katı (ince, iki katman), yastık (kılıf ağzı, dikiş, baş çöküntüsü), sandalyedeki **ceket** (iki omuz, devrik yaka, vatka, sarkan kollar, içi astarlı ve okunur; kravat yakanın altından geçer), **bez çanta** (asılı torba: sapın çektiği V kıvrımı, dipte torbalanma), **çamaşır** (tek tek tişört, çorap, havlu).
3. **Yazı ve baskı:** çerçeveli belge, afişteki "İSTANBUL", takvim: düz mürekkep, kontursuz ve kabartmasız, en az iki kat doku yoğunluğu.
4. **Boyalı parçalar** (kartonpiyer, süpürgelik, pervaz): benekli gürültü kalksın; temiz yarı mat boya, kir yalnız köşede ve altta. Kapının göbekleri gerçek derinlikte (çizgi değil).
5. **Sokak lambası ışığı** gün batımı değil sodyum lambası: daha dar, doygun turuncu, kenarında pencere kaydı ve perde gölgesi; odaya hafif sekmeli. Mavi pay ağaran gün gibi değil, gece göğü.
6. **Telefon ve saat sahnenin odağı:** saat yatağa dönük, rakamlar okunur ve taşmaz; telefonun ışığı komodine, duvara, yastığa vurur (telefon ışığı `bedroom.gd` `phone_light`, oyunda yanıp söner: pişmiş ışığa katma, yalnız düzeni ve gereken gücü rapora yaz ve `yatak_model.gd`'de uygula).
7. **Eşya:** yerdeki kırmızı kitap üçte bir küçülür, kapağı, sırtı, ezik köşesi olur; komodinde gerçek su bardağı; dolabın altına, sağ alt köşeye okunur küçük eşya (çorap, şarj kablosu); koyu köşeler bir durak açılır.
8. **Pencere:** duvar–çerçeve arasındaki turuncu tırtık (ışık sızması) kapanır; çerçeve patlamaz; karşı cephe gece gibi okunur (`sokak_model.gd` cephesi oyunun sokağıyla ortaktır, onu değiştirme: yalnız odadan görünen pencere camı, perde ve gece ayarı `yatak_model.gd` içinde).
9. **Duvardaki kaynağı belirsiz parıltı** (yatağın üstü): mat boyada panorama yansıması; pürüz 0,85 üstü.
10. **Kenar tırtığı:** korniş, dolap kenarı, parke derzi: ince parçalar en az 6 mm, pahlı; derz kabartmada, ayrı ince çizgi değil.

## Bağlayıcı kök (yeni bulundu): `docs/_ajan/gorev/BURO2_ek2.md`
Pahlı düz yüzlerin köşe normalleri pahla ortalanıyordu ("yastık" yüz). `bake.py` pişirmeden önce `agirlikli_bl.uygula(o)` çağırsın; her grupta `sapma` ≤ 5° (kumaş, torna hariç), satırını `durum.md`'ye yaz. **Işığı da yeni normalle yeniden pişir.**

## Değişmeyenler
Oda ölçüsü, kapı, pencere, yatak, komodin, terlik, telefon yerleri ve çarpışmalar `bedroom.gd` sabitlerinde: aynen kalır. `mekan_model.gd` bende (değişiklik gerekiyorsa rapora yaz); `yatak_model.gd` senin.

## Nasıl
- Kaynakları `/root/is/blender/` altına kopyala (betikler bu yolu kullanır). Pişirme sırası `yatak/hepsi.sh` + `takim2.sh` → `isikla.py yatak …` → `pano.py` → `paket.py` (çıkış bu deponun `assets/models/g/mekan_b1/yatak/`'ı). Yalnız değişen grupları tam boy pişir; önce küçük boyda (512) dene.
- Python 3.13 + `pip install bpy==5.3.1 numpy scipy pillow` (gerekirse `uv`). `mathutils`'ten önce `import bpy`.
- Godot 4.4.1 linux: `https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_linux.x86_64.zip`. Bütün oyunu içe aktarma; **küçük proje** kur: kalıbı `docs/_ajan/blender/buro/kucuk/` (büro ekibinin çalışan örneği). Kamera ve kare betiği `tests/_cevre/yatak_kare.gd` (YALNIZ numarayla: 1 yatış, 2 telefon, 3 pencere, 4 ayakta, 5 kapı, 6 masa, 7 yatak). `7_yatak` kamerası ceketin dibinde kalıyor: sandalyenin önüne al.
- Boyut: `mekan_b1/yatak` toplamı bugünkünü %15'ten çok aşmasın; üçgen toplamı ≤ 320 bin.

## Kurallar
- **Geçme notu 8/10:** üretimde görev almamış iki Opus 5.6 eleştirmen (kendi alt ajanların; yalnız tam boy kareye bakarlar; ölçek: 10 = yüksek bütçeli canlandırma filmi karesi, 8 = oyuncu "çok güzel" der, gözü hiçbir hataya takılmaz) **yedi kamerada** da en az 8 verene dek sürdür; her tura yeni eleştirmen. Kareleri sen de tam boy aç. Kötüyse kötü yaz.
- KUTU YASAĞI (düz kutu, silindir, koni görünen hiçbir şey yok), HAVADA DURAN HİÇBİR ŞEY OLMAZ, TEK GÖRSEL DİL, görsel indirim yok. Hazır model, hazır fotoğraf, ücretli hizmet yok.
- Yalnız bu depo, yalnız `wip/yatak-atolye` dalı. PR yok, başka dal yok, zamanlayıcı yok, denetim susturma yok. Yardımcı ajan serbest (en çok 4 aynı anda, Opus 5.6).
- Uzun işleri arka plana al ve böl; her doğrulanmış adımda kaydet + gönder. Kanıt `docs/_kanit_yatak2/` (kareler JPG 1600 × 900; .blend gönderme).
- `docs/_kanit_yatak2/durum.md`: her adımda bir satır (UTC saat, ne bitti, iki eleştirmenin puanları, hâlâ kötü olan). Bitince son satır `YATAK2: BİTTİ`. Sahte ölçüm yazma.

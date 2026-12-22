# BÜRO 2 — Zaman Bürosu, Denetçi Nihat'ın odası: 6'dan 8'e (22 Aralık)

Oyun: "Gerçek Tarih Bu Değil" (Godot 4.4.1, `gl_compatibility`, birinci şahıs). Oda Blender'da kodla çizildi, ışığı pişti ve oyunun içinde. Bugünkü hâli `docs/_kanit_buro2/girdi/bugun_k1…k4.jpg`, eski oyun `eski_oyun_*.jpg`. İki kör eleştirmen **ortalama 6** verdi; tam metin `girdi/elestiri_1.md`. **Geçme notu her karede 8.** Oda zamansız bir "Zaman Bürosu": 1930'lardan 1970'lere eşya bilerek karışık; tek bir on yıla çekme.

## Senin işin: model, doku, pişmiş ışık (kaynak `docs/_ajan/blender/buro/ofis.py`, `isik.py`)
1. **Kirişler** duvara gerçekten girsin (korniş kirişin çevresinden döner ya da kiriş taş/ahşap konsola oturur). Küt ve boşlukta biten uç kalmasın.
2. **Minderler ve yastıklar:** köşe kulağı, dikiş, biye, oturma çökmesi, kıvrım; sedir minderi düğmeli ve kumaş. Şimdi biçimsiz kütle.
3. **Portmanto:** palto omuzundan askıya asılı, içi boş kumaş gibi sarkık (kollar aşağıda, etek kıvrımlı); şapka kendi çengelinde; şemsiye ve bastonlar yere basan bir şemsiyelikte.
4. **Perde bağları:** duvardaki topuza dolanan kordon ve püskül; hiçbir parça boşlukta bitmez.
5. **Pirinç boru:** ilk bakışta pnömatik posta olarak okunsun: gövde soba gibi değil istasyon gibi (camlı kapak, basınç göstergesi, "KAPSÜL" plakası, yanında kapsül yuvası). Arkasındaki perdeli kurucu portresini ikiye bölmesin: etkileşim yerlerini `scripts/level/bureau.gd`'den oku; kaydırırsan kapsülün çıkış yeri de kayar (gereken kod farkını rapora yaz ve uygula).
6. **Bankacı lambası:** camın kalınlığı, iç yüzü, ampulü; ışığı **pişmiş ışığa eklensin** (sümende ve lambride ılık havuz). Abajur tek renk levha gibi yanmasın (kenarı koyu, ampul önü açık).
7. **Masa üstü:** büyüteç camı altındaki ahşabı büyütülmüş göstersin; daktilonun kâğıdının yazılı yüzü koltuğa baksın, gövdesi siyah leke değil (koyu yeşil emaye, kenar ışığı, tuşlar okunur); evrak sepetinde kâğıt telin içine girmesin; yazılar kesik çizgi değil daktilo satırı; fincan, tabak, ıstampa altında temas karartısı.
8. **Parke:** çıtalar dar ve düz (kenar pahı en çok 0,5 mm), kiremit gibi kabarık değil; cila sürekli.
9. **Boş duvarlar:** sağ (batı) ve sol duvara duvara asılı ya da mobilya üstünde işe yarar eşya: mantar pano (iğneli notlar, kırmızı ip), anahtar askılığı, evrak rafı, çevirmeli telefon, klasör yığını, çerçeveler. Yürüme alanı ve çarpışma değişmez.
10. **Takvim** yaprağı dolu (oyunda ne yazdığını `bureau.gd` `_of_cal`'dan oku; Label3D varsa altına boş bırakma kuralını koru); **duvar saati** rakamları gerçek rakam, akrep ve yelkovan görünür.
11. **Doku titreşimi:** pirinç ve deride piksel boyunda kabartma/pürüz gürültüsü yansımayı kumluyor. Metal ve deri kabartmasının en ince bandını yumuşat (desen ≥ 4 doku pikseli), pürüz değişimi geniş lekeler hâlinde.
12. **Koyu yerler:** masa önü, masa altı, arka lambri, küre ayağı siyaha çökmesin (pişmiş ışıkta ampul sekmesi ve pencere payı yeterli mi bak; mobilya boyası gerekirse bir ton açık). Borunun duvardaki gölgesi mor değil ılık okunmalı.

Gölgelendirici (kumlanma, lamba), kişinin ışığı ve ayak altı gölgesi **bende**; `mekan_model.gd` ve `buro_model.gd`'yi değiştirme (değişiklik gerekiyorsa rapora yaz; yeni parça adı eklenirse `buro_model.gd`'ye yalnız o satırı ekle). Dalı arada bir `git pull` et: yenisini oraya koyuyorum.

## Nasıl
- Kaynakları `/root/is/blender/` altına kopyala (betikler bu yolu kullanır); görseller `desen.py`'den yeniden üretilir ya da `.jpg`'den `.png`'ye çevrilir. Pişirme: `pisir2.py buro ofis <grup> <boy>` → `isikla.py buro …` (`buro/isik_takim.sh`) → `pano.py` → `paket.py` (çıkış yolunu bu deponun `assets/models/g/mekan_b1/buro/`'suna ayarla). Yalnız değişen grupları (oda, mob, esya, takvim) yeniden pişir; ışıkta hepsi sahnede olur. Pişirme uzun: önce küçük boyda (512) dene, kareyi beğenince tam boy.
- Python 3.13 + `pip install bpy==5.3.1 numpy scipy pillow` (gerekirse `uv`). `mathutils`'ten önce `import bpy`.
- Godot 4.4.1 linux: `https://github.com/godotengine/godot/releases/download/4.4.1-stable/Godot_v4.4.1-stable_linux.x86_64.zip`. Bütün oyunu içe aktarmak uzun; **küçük proje** kur (aynı `res://` yolları): `mekan_b1/buro`, `mekan_model.gd` ve `buro_model.gd`'deki kurulumun sade kopyası, glow + adjustment açık (`look.gd` değerleri). Kameralar `tests/_cevre/buro_kare.gd` içindekilerle birebir: oyuncu, giris, pencere, masa, dolap, geri.
- Boyut: `mekan_b1/buro` toplamı bugünkü 115 MB'ı aşmasın. Üçgen: bugünkü 515 bin toplamı aşma.

## Kurallar
- **Geçme notu 8/10:** üretimde görev almamış iki Opus 5.6 eleştirmen (kendi alt ajanların; yalnız tam boy kareye bakarlar, ölçek: 10 = yayınlanmış en iyi canlandırma üsluplu AAA, 8 = böyle bir oyunda hiç sırıtmayacak) altı karede de en az 8 verene dek sürdür. Kareleri sen de tam boy aç. Kötüyse kötü yaz.
- KUTU YASAĞI (düz kutu, silindir, koni görünen hiçbir şey yok), HAVADA DURAN HİÇBİR ŞEY OLMAZ, TEK GÖRSEL DİL, görsel indirim yok. Hazır model, hazır fotoğraf, ücretli hizmet yok.
- Yalnız bu depo, yalnız `wip/buro-atolye` dalı. PR yok, başka dal yok, zamanlayıcı yok, denetim susturma yok. Yardımcı ajan serbest (en çok 4 aynı anda, Opus 5.6).
- Uzun işleri arka plana al ve böl; her doğrulanmış adımda kaydet + gönder. Kanıt `docs/_kanit_buro2/` (kareler JPG 1600 × 900, .blend gönderme).
- `docs/_kanit_buro2/durum.md`: her adımda bir satır (UTC saat, ne bitti, iki eleştirmenin puanları, hâlâ kötü olan). Bitince son satır `BURO2: BİTTİ`. Sahte ölçüm yazma.

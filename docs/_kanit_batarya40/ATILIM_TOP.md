# ATILIM · TOP dev top mevzisi (B40, 23 Aralık)

**Kök neden:** Top, ahşap ve sepet 8 düzeyinde; arkaları kâğıt: bulut kesme şekil, sur tek değerde gri şerit, sağ ova boş. Son dört turun kazancı 0,1–0,2'de kaldı.

**Tur 7 ara kaydınız (`ffe9a9835`, 13:07) bu yazının yarısını yapmış:** Haliç göğü takılı, `bat_bulut*` silinmiş, sura ikinci geçiş (güneş görmeyen yüz soğuk ve koyu, kulelerin duvara düşen gölgesi, dip koyuluğu, 200 m'den sonra solan tuğla kuşağı) yazılmış. Aşağıdaki sayılar tur 6 karelerindendir: **önce tur 7 karelerini çekip 1, 2, 3 ve 5'i ölçün, tutanı kapatın.**

Kareler: `docs/_kanit_batarya40/kare/tur6/`. Süren tur 7 (yeni zemin, Haliç göğü, sade bölük, sur geçişi) kesilmez; aşağıdakiler onun üstüne gelir.

## İşler (sırayla)
1. **Haliç göğü: takıldı, yalnız denetle.** Oyun deposu `wip/halic39`, `assets/models/g/halic/gok/`; akşam ve gece rengi `gok_gun.json` kalıbıyla. Dosyalar Haliç'in kendi yolunda durduğu için birleşmede ikinci kopya olmaz; gök 1,7 MB, mevzi 25,3 MB, toplam 27,0 (sınır 30).
   Kanıt: `kapak.jpg`, `boydan.jpg`, `kuyruk.jpg`: düz beyaz, keskin kenarlı bulut; `aksam.jpg` ve `gece.jpg`'de aynı kesik şekil.
   **Bitti:** bulut içinde parlaklık sapması 3–5 → ≥ 15 (Haliç 17–21); alt yüzü 185–205; `bat_bulut*` 0 dosya; gündüz ve akşam bulutu aynı şekilde değil.
2. **Kulenin iki yüzü ayrılsın: önce geçiş, sonra gerekirse güneş; güneş yana değil duvara doğru.**
   Güneş (−34°, −58°) zaten duvarın dikine 58° yandan geliyor. Kamera kulenin **ön** yüzünü (güneş payı 0,44) ve hiç güneş görmeyen **sağ** yanını (0) görüyor. Daha yana çevirmek ön yüzü söndürür: −73°'de pay 0,24'e iner ve `sur_golge_mal` onu gölge sayar, −90°'de sur tümden gölgede kalır; bu, tur 5'te düzelttiğiniz kök kusurdur.
   Sıra: (a) tur 7 karesinde ölç. (b) Tutmazsa ikinci geçişte gölge yüzün payını (0,50) ve `golge_r`'yi koyult. (c) Yine tutmazsa `GUNES`'in yatay açısını −58 → −50, −44, −38 dene, tutan ilkini al. −38'den öteye gitme: kulenin duvardaki gölgesi yarım kule eninin altına iner. Yükseklik ve enerji aynı kalır.
   Kanıt: `boydan.jpg` ve `kapak.jpg`'de kule ön/yan oranı 1,03–1,54 (yeniden ölçüm: dört köşe kulelerde 1,5–1,7, sekizgen ikisinde en açık/en koyu 1,2 ve 1,75).
   **Bitti:** kule ön/yan ≥ 1,8, sekizgen kulelerde en açık/en koyu yüz ≥ 1,6; her kulenin duvara düşen gölgesi en az yarım kule eninde; topun kameraya bakan yüzü bugünkünden %10'dan çok kararmaz; dört bölümde aynı yön (`GUNES` tek sabit, kendiliğinden öyle).
3. **Sur şeridinin değeri sizin, silueti P13'ün.**
   - *Siz (kitten):* dip, gölge yüz ve tuğla kuşağı. Tur 7 geçişi üçünü de yapıyor; kalan iş ölçmek.
   - *P13 (bir satır yazın, siz dokunmayın):* dikey koyu çizgiler `sur_doku.gd`'nin akıntısıdır (satır 464–471, `aki` ve `aki2`), dışarıdan ayarı yok; P13 oraya uzaklıkla azalan bir pay koyar. Üst çizgi `surlar.gd` `_parapet_x`'te kuruluyor ve bütün kara suru bölümlerini değiştirir. Eksik diş payı bugün %7 (`< 0.8`, 11'de), hedef ≥ %25; çöküntü zaten var (14 m'den uzun parçaların %45'inde 4–12 m'lik alçak korkuluk), 130 m'den okunması için boyu değil **derinliği** artar. Çarpışma tam boy kalır. Tam gedik (`gedik` seçeneği) öyküye ve geçişe bağlıdır, süs için açılmaz.
   **Bitti (sizin payınız):** tuğla kuşağının karşıtlığı 200 m'den sonra yarıya; dip koyuluğu karede okunuyor; P13'e üç sayıyla (akıntı yarıya, eksik diş ≥ %25, çöküntü derinliği) satır yazıldı.
4. **`boydan.jpg`'nin sağ ovası (950–1600 × 370–620) boş.** Bir siper hattı ve iki toz bulutu; askerler siperin **içinde** ve kenarda.
   Bu alan topun önüdür: karede x −50…+13, topun namlu hattı |x| < 34 (kit dumanı bile orada boş bırakıyor). Oyuncu topu oradan ateşliyor, açıkta duran asker kendi topunun önünde durmuş olur. Bu yüzden: siper 30–60 m ötede, toprağı 1,2 m'den alçak, içindekiler omuzdan yukarısı görünür; ayakta duran kişi yalnız |x| ≥ 34'te. Toz siperin üstünde alçakta kalır, nişanı örtmez.
   Siper `bat_toprak`/`tabya` ağından, adamlar bölüğün donmuş kalıbından (`bolluk_giydir`); yeni model yok. Üç giysi tonu, iki duruş, düzensiz aralık; en az üçü dönük ya da iş yapıyor.
   **Bitti:** bu alanda siper + 6–10 kişi + 2 toz; yan yana üç aynı duruş yok; namlu hattında ayakta kişi 0; 20o, 28o, 32o, 37o testleri PASS; yakın mevzi üçgeni artmaz (tur 2'de 118 bin, tur 3 ve 4'te +8,4, +4,7 ve +7,5 bin eklendi, yani ~139 bin; yeniden ölç, asıl sınır 60 bin zaten aşık), ova ekinin tamamı ≤ 25 bin üçgen, ≤ 4 çizim.
5. **Gölgedeki toprak sıcak kahve ve kabartılı.** Tur 7 zemini gelince yalnız şu iki karede denetle: `agiz.jpg` (sol alt, bugün zift gibi) ve `siper.jpg`.
   **Bitti:** gölgeli toprakta K/M ≥ 1,3; güneş/gölge 2,3–3,4; is yalnız namlu önündeki 2–3 m'lik yelpazede; ayak ve tekerlek izi kabartma haritasında da var; fıçı, gülle yatağı ve tahtanın dibinde 3–10 cm toprak yığını.

Sayılar tur 6 karelerinde ölçüldü; güneş açısı hesaplandı, şerit değerleri çizilmedi.

## Artık yapılmayacak
- Dev top, kızak, ahşap siperlik, sepet, halat, tahta: dondu. Yeni iş eşyası da yok.
- Urban'ın, topçuların ve yeniçerilerin duruşu, yüzü, kumaşı: ortak karakter ağacından gelecek. Siz yalnız yer ve bakışı değiştirirsiniz.
- Kendi bulutunu pişirmek; sur yüzünü ve üst çizgisini yeniden örmek; zemine çakıl gürültüsü eklemek.
- Aynı turda beşten çok işe başlamak; tek tek leke, kıymık ve piksel kovalamak (yalnız 8'e takılan karede).

## Puanlama
- **Kareler:** sekiz kare aynı adla `kare/tur8/`; karşı eş `kare/tur6/` (tur 7 öne geçerse tur 7).
- **İki ayrı soru:** "karenin bütünü" ve "kişileri saymadan yer". Kişiler başka ekipte düzeliyor; ikinci puan yer işinin bitip bitmediğini söyler. Kabul yine bütün karenin puanıyladır; yeni duruşlar gelince kareler yeniden çekilir.
- **Sıra:** önce arka planı en çok görünen üç kare (`boydan`, `kapak`, `kuyruk`). Bunlar iki gözde ≥ 0,5 ilerlemeden sekizi birden puanlatma.
- **Komşudan arındırma:** gök Haliç'in, sur yüzü P13'ün: kusur orada da görünüyorsa sahibine bir satır; yalnız sizin karede görünüyorsa sizin kurulumunuzdur.
- **Gürültü:** aynı eleştirmen eskiyi ve yeniyi adsız, yan yana görür; en az iki kare çifti, iki eleştirmen. İlerleme = ikisinde de aynı yönde ≥ 0,5. Tur başına 0,1–0,2 ilerleme sayılmaz. İki turda 0,5 kazanamayan iş durur.
- **Çapa:** adsız `namlu.jpg` (8,5), `sehir.jpg` (8), `tur14_den_ev55.jpg` (7). Biri 0,5'ten çok kayarsa oturum sayılmaz.
- **Kabul aynı:** iki taze kör eleştirmen, her kare ≥ 8. Gevşetilmez.

## Sınama (çürütücü, 23 Aralık)
**Değişen**
- Baş ve madde 1: Haliç göğü ve `bat_bulut*` silmesi tur 7 ara kaydında yapılmış; iş denetime indi.
- Madde 2: yön tersti. Güneşi daha yana almak ön yüzü karartır, 20–35° ile oran 1,0–1,3'e düşer (hesap); duvara doğru −38°'de 1,8 ve yarım kule enli gölge birlikte tutuyor.
- Madde 3: diş ve çöküntü `surlar.gd`'nin, dikey çizgiler `sur_doku.gd`'nin; ikisi de P13'ün; "P13'ü bekleme" ile "dişlerin %25'i eksik" çelişiyordu. Çöküntü zaten kodda var.
- Madde 4: istenen askerler namlu hattının ortasına düşüyordu; yer ve boy sınırı kondu.
**Yeniden ölçülen, tutan:** eski bulutun iç sapması 2,9–5,2, Haliç'inki 17,1 · kule oranı · namlu hattı ile sağ ovanın çakışması kamera hesabıyla · paket 25,3 + 1,7 MB · üçgen sayıları `durum.md`'den.
**Ölçülmedi:** K/M ≥ 1,3 ve güneş/gölge 2,3–3,4 (tur 7 zemini bekleniyor); 25 bin üçgenlik ova payı önerimdir.

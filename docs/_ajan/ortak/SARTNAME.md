# ŞARTNAME — Yeni İstanbul kiti (IST3D)

Oyun: *Gerçek Tarih Bu Değil* (Godot 4.4.1, gl_compatibility, birinci şahıs). Tarih: 22 Aralık 2026. Bu belge üç bağımsız tasarımın ve üç haritanın **hâkim kararıdır**; bundan sonra tek geçerli belge budur.
Etiketler: **[Ö]** ölçüldü, **[K]** koddan okundu, **[H]** ölçülen birimden hesaplandı, **[T]** tahmin ya da hedef. `/hakem` işaretli ölçümler bu belge yazılırken yapıldı (`/root/is/w21/ist/dene_hakem/`); `/çürütme` işaretliler sonraki bağımsız çürütme turunda (`/root/is/w21/ist/dene_curutme/`). O turda değişenler belgenin sonunda listelidir; paketlere giden dosyalar artık **`/root/is/w21/ist/canta/`** klasöründedir (eski `dene_hakem/ref/` kullanılmaz: kabartması ters).
Kısaltmalar: `G` = tasarim_goruntu.md, `S` = tasarim_sigma.md, `U` = tasarim_uretim.md; `HS/HŞ/HA` = harita_sur / harita_sehir / harita_acik. Oyun dosyaları `/root/is/w19/kapi/cevA/` altındadır (salt okunur).

---

## 0. Karar, tek sayfa

1. **Taş, tuğla, kiremit ve döşeme gerçek geometridir.** Doku yalnız malzemenin yüzünü taşır; derz, taş kenarı ve hatıl dokuda yoktur. Görsel ölçü `devir/atolye/hedef_on_oyuncu.jpg` ve `hedef_on_tas.jpg`: iri, yumuşak kırık kenarlı taş, **sakin yüzey**, derin temiz harç.
2. **Tek kütüphane** (24 katman), **tek gölgelendirici**, üç malzeme (`ist_kit`, `ist_kumas`, `ist_temas`). Hiçbir parça kendi atlasını getirmez.
3. **Işık veridir, renk değildir.** Köşede iki sayı durur: gökten gelen pay ve yerden seken pay. Saat değişince yalnız GUN tablosunun satırı değişir. Güneş, ay ve ateş canlıdır.
4. **Kademeler aynı taş listesinden** çıkar; geçiş `visibility_parent` ile bire bir yer değiştirir (üst üste binme ve boşluk yok, [Ö /hakem]).
5. **Çarpışma, yürüme yolu, yerleşim planı ve tohumlar değişmez.** Kit yalnız görünen ağı değiştirir.
6. **Örnek bölge: Bölüm 31o, Romanos iç kapısının şehir yüzü ve arkasındaki yanık cadde.** İlk altı karede 7 ev, kapı, iki kapı kulesi. Bayrak kapalı kalır; yalnız sahibine gösterilir.
7. **Kara suru, evler, zemin ve malzeme aynı sürümde açılır.** Ayrı ayrı geliştirilir.
8. Geçme notu **8/10** (iki bağımsız Opus 5.6 eleştirmen, yalnız kareye bakar).

---

## 1. Hâkim tablosu: konu konu seçim

| Konu | G (önce görüntü) | S (önce sığma) | U (üretim, güvenlik) | **Karar ve dayanağı** |
|---|---|---|---|---|
| Taş nerede? | geometri, 149 üç/m² yakın | dokuda + 32 üç/m² kabartma | dokuda + 45 üç/m² | **G.** Hedef kareler geometri ister; U'nun ve S'nin yakın kareleri "resim yapıştırılmış" okunuyor (`dene_uretim/kare_C_1m.jpg`, `dene_sigma/kare/kabartma_sur15.jpg`). S'nin 32/m² yoğunluğu **orta kademe** olarak yaşar (G'nin orta kademesi 30/m², aynı sayı) |
| Yüzey gürültüsü | ince karşıtlık 0,24–0,27 | 0,08–0,10 | 0,15 | **Üçü de olduğu gibi geçmez.** Hedefte tek taş yüzünde 0,05–0,08 [Ö /hakem `gurultu.py`; ölçek "taş 0,45 m" kabulüyle, T]. Sayılı üst sınır §3.4 |
| Doku yoğunluğu | 512 px/m, 1024² = 2,0 m | 410, 2,5 m | 410–819, 2048² | **G.** Desen dokuda olmadığından küçük kare yeter; 48–50 MB. U'nun 2048²'leri 92–123 MB |
| Dolaylı ışık | parça başına 3 yönlü gök haritası (UV2 atlası) | köşede iki sayı (gök, yer) | köşede tek sayı | **S.** Ortak atlas olmadığı için bulut atölyeleri birbirini beklemez. G'nin itirazı (cephede köşe verisi kaba) ölçüldü: düzgün 0,5 m ızgara ort. hata 0,028; **uyarlı bölme 36 m² cephede ~760 üçgenle 0,013**; G'nin haritası 8 px/m'de 0,010 [Ö /hakem `dortlu.py`, `uyarli.py`]. Fark göze görünmez, bölme kuralı §2.4. Dünya haritası çarpımı ayrıca ölçüldü ve düzeltildi, §4 |
| Sur modülü | 5,0 × 2,5, esnetilir | 2,5 × 2,5, kırpılır | 2,5 × tam boy | **G.** Kırpma taşı ortadan keser; esnetme en çok %7. Marmara 3,4 ve Galata 2,3 dönemi korunur (S'nin 2,5'e çekmesi reddedildi: kapı ve kule ölçüleri dönemden türüyor) |
| Yakın kademe düzeni | oyuncuyla gezen halka (denenmemiş) | 20 m parça, 30 m sınır | belirsiz | **Yeni:** yerinde duran 10 m dilimler + `visibility_parent`. 34 kamera konumunda siluet pikseli her kademede aynı, iki kademe hiç üst üste binmedi, gidiş-dönüş payı çalıştı [Ö /hakem `hlod/`] |
| Ev | 292 hazır ağ | 292 hazır ağ | oyunda modülden derleme | **G+S.** 292 farklı (ölçü, tip) doğrulandı; 8.312 ev [Ö /hakem]. En sık 50 tür evlerin %63'ü, 150 tür %95'i: üretim sırası budur |
| Gün tablosu | `global uniform` | tek dosya, malzemeye yazılır | uygulama işlevi | **S.** `project.godot` değişmez; üç malzemeye yazmak yeter |
| Klasör, bayrak | `assets/ist3d` | aynı + `liste.json`, md5 | aile bayrağı, bildirge | **S+U** birleşti, §6 |
| Örnek bölge | 23, Romanos, "önce" kareleri hazır | **31o** | Romanos + hub caddesi | **S.** G ve U yanlış: `byz_city.gd:59` `BOLUNEN` listesi 6, 7, 10h, 12b, 13, 23, 24'te hub caddesini kapıdan ~430 m içeri taşıyor (`sur_set_hub.gd:157 SARAY_OFS`). G'nin "hazır" 23 kareleri 9 Aralık'tan, bu taşımadan önce. Romanos'un ardında 30 m'de 0 ev var [Ö `dene_sigma/yer.txt`] |
| Yayma | – | 2+3+4 aynı sürüm | aynı | **S+U**, §8 |
| Çok kişili üretim | – | – | sözleşme sıfırıncı gün donar, var olan dosyaya yalnız koordinatör dokunur | **U**, §9–10 |

**Bu belge yazılırken bulunan ve üç tasarımda da olmayan tuzak [Ö /hakem `ref/sina2.gd`]:** Compatibility çizicisi `CUSTOM0`'ı RGBA8 biçiminde verirken gölgelendiriciye **yalnız x kanalını** geçiriyor; y ve z 0, w 1 geliyor. G ve S'nin "köşede 4 küçük sayı" planı bu yüzden sessizce bozulurdu. Çözüm: CUSTOM0 = **tek float** içinde 24 bitlik tam sayı. Tek ağ, MultiMesh ve sıkıştırılmış ağla sınandı, dört değer de doğru geldi.

---

## 2. (a1) Parça listesi

### 2.1 Ortak kurallar
- Üçgen sütunları: **k0** yakın / **k1** orta / **k2** uzak. Kalın = ölçüldü, kalanı üst sınır [T].
- Kabartma: çarpışma düzleminden dışarı **en çok +1 cm**, derz **−5 cm** (içeri). Döşemede +1 / −3 cm. Ev cephesinde söve/denizlik/kepenk gibi öğeler ≤15 cm (`HŞ §12.6`).
- **k0** yalnız oyuncunun yaklaştığı yüzdedir: surda kaide + iki sıra (6,25 m), tepede korkuluk, diş ve yol (sur üstünde yürünür). Aradaki yüz her uzaklıkta k1'dir.
- Bir sıranın sınır taşları bütün çeşitlerde aynıdır: herhangi iki çeşit yan yana dikişsizdir.
- Yatay esnetme en çok %7. Kırpma yok. Uçlar köşe zinciri, kule ya da söveyle kapanır.
- Hiçbir kademede dik prizma ev, silindir kule, düz levha tente yoktur (KUTU YASAĞI k2'de de geçerli).

### 2.2 Sur ailesi (ölçü kaynağı `scripts/world/ist/surlar.gd:83` dims, `HS §2–3`)

| Parça (dosya kökü) | Ölçü, m | Çeşit | k0 / k1 / k2 |
|---|---|---|---|
| Kara yüzü `sur_yuz25` (4 taş sırası ~0,52 + 5 sıra tuğla hatıl ~0,42) | 5,0 × 2,5 | 6 sağlam + 3 onarım + 2 çatlak | **1.850 / 377** / 2 (uzak sayfa) |
| Yarım yüz `sur_yari25` | 2,5 × 2,5 | 3 | 950 / 190 / 2 |
| Kaide `sur_kaide125` (zemine 0,30 gömülü etek dâhil) | 5,0 × 1,25 | 2 + yarım | 900 / 190 / 2 |
| Tepe sırası `sur_tepe075`, silme `sur_silme025` | 5,0 × 0,75 / 0,25 | 2 + yarım | 550 / 110 / 2 |
| Köşe zinciri `sur_kose05` (iki yüzlü, 0,5 + 0,5) | 0,5 × 2,5 | 2 | 420 / 90 / 4 |
| Diş + harpuşta `sur_dis` | kara 1,0 × 0,6 × 0,45, adım 1,8; Blakherna 1,1/1,9; Marmara 0,95 × 0,8; Haliç 0,8 × 0,75/1,6 | 5 (2 kırık) | 240 / 40 / 12 |
| Korkuluk `sur_kork18` (iç, dış, üst yüz) | 1,8 × 1,2 × 0,45 | 3 | 420 / 60 / 6 |
| Mazgal yuvası `sur_mazgal` (0,5 m gerçek derinlik, taş lento) | 0,5 × 1,1 | 2 | 260 / 40 / 0 |
| Yol döşemesi `sur_yol`, basamak `sur_basamak` (0,26) | 2,5 × 4,1 ve 1,7; 5 basamak | 3 + 2 | 750 / 130 / 2 |
| Marmara yüzü `deniz_yuz34` | 5,0 × 3,4 | 4 | 2.400 / 480 / 2 |
| Haliç yüzü `halic_yuz48` (atölye işi, §2.6) | 5,0 × 4,8 | 3 + 1 onarım | 3.500 / 700 / 2 |
| Galata yüzü `galata_yuz23` (5 sıra 0,46, hatılsız) | 5,0 × 2,3 | 4 | 1.600 / 330 / 2 |
| Kule takımı `kule_<ad>` (yüzler modülden, 14 özel parça: konsol, kapı 2,2 × 3,0, teras kenarı…) | iç 9 × 11,15 × 19; kapı kulesi 13,5 × 13,75 × 19; dış 4,5 × 6,6 × 13; Marmara 8 × 7,6 × 14,5; Haliç 7 × 7 × 14; Blakherna 8 × 8 × 17; Galata 7 m, R 8,2 | 10 plan | yoğunlukla sınırlı: k0 ≤160 üç/m² (yalnız alt 6,25 m ve tepe takımı), k1 ≤32 üç/m², k2 ≤250. İç kule ≈55.000 / 24.000, kapı kulesi ≈75.000 / 33.000 [H; iç kule çevresi 40,3 m, kapı kulesi 54,5 m] |
| Kapı takımı `kapi_<ad>` (söve, kemer taşları, tonoz, eşik, kanat, demir) | 9 kara kapısı `surlar.gd:1377-1388` (2,6 × 2,8 … 6,4 × 5,2); deniz 3; Galata 3,2 × 3,4 | 13 | 22.000 / 4.500 / 150 (koridor ve dış kapı hariç) |
| Hendek yüzü, set (0,9 × 1,6), köprü | 5,0 × 3,0 | 3 + 2 + 2 | 1.400 / 260 / 4 |
| Gedik ucu, moloz çekirdek kesiti | 2,5 × 2,5; gedik 8,0 | 3 + 3 | 2.200 / 350 / 20 |
| Sur dibi: düşmüş taş, ot, etek | 0,3–2,5 | 8 | 60–400 / 0–60 / 0 |

Yükseklik dökümü (0,12 = Romanos kesiminin taban kayması [Ö `olcu_31o.json`]): iç sur 12,0 = 1,25 + 4 × 2,5 + 0,75 · kapı kulesi 19,0 = (1,25 + 4 × 2,5 + 0,75, surla aynı kotlar) + 0,25 silme + 2 × 2,5 + 1,25 + 0,50 teras kuşağı · dış sur 8,5 = 0,5 + 3 × 2,5 + 0,5 · Marmara 12,0 = 3 × 3,4 + 1,8 · Galata 10,0 = 4 × 2,3 + 0,8.

### 2.3 Sokak ve açık alan

| Parça | Ölçü, m | Çeşit | k0 / k1 / k2 |
|---|---|---|---|
| Döşeme `yol_doseme25` | 5,0 × 2,5 | 4 + 2 kırık | **1.850** / 300 / 2 |
| Kenar bandı `yol_kenar075` (oluk, bordür, evle birleşen kir ve ot) | 5,0 × 0,75 | 3 + eşik | 700 / 120 / 2 |
| Toprak yol `yol_toprak25`, geçiş kenarı | 5,0 × 2,5 | 3 + 2 | 400 / 80 / 2 |
| Moloz yığını `enkaz_*`, yanık kiriş, kırık küp, devrik araba | kutusuna uyan ölçü (`olcu_31o.json`) | 8 | 800–2.500 / 200 / 30 |
| Kuyu, çeşme, tezgâh (üstü **1,0**), tente (üstü **2,2**), ip, çit | `HŞ §2.2` | 12 | 900–3.000 / 200–400 / 40 |
| Çadır: asker Ø4 × 3,5; çatma 5 × 3,6; kıl 7 × 3,8 × 1,75; divan 9 × 5,6; paşa 12 × 8 × 4,5; sayebân 8 × 6,2; otağ Ø14 × 9,5 | `HA §4.2` | 7 tip × 2 yıpranma | 1.500–14.000 / 400–2.500 / 40–250 |
| Zokak (otağ perdesi) dilimi, köşe, kapı | 3,0 (+0,5) yüksek, 4 m | 3 + 1 + 1 | 500 / 60 / 6 |
| Siper sepeti Ø1,28 × 1,6; sedde dilimi taban 3,7 tepe 1,85; kazık çit; mantlet | 5 m parça | 3 + 3 + 3 + 2 | 900 / 120 / 12 |
| Kuşatma kulesi, mancınık | 4,8 × 4,8 × 14,2; 9 × 12 × 16 | 1 + 1 | 14.000 / 2.500 / 300 |
Büyük top bu kitin dışındadır (`devir/toplar/GOREV_2.md`); kit yalnız malzeme katmanını paylaşır.

### 2.4 Evler
**Bir ev = bir ağ.** 292 (v, tip) ağı Blender'da `plan()` çıktısından üretilir; plan ve çarpışma gövdeleri döküldü: `canta/ev_plan_292.json` [Ö /çürütme]. (Eski `dene_hakem` dökümünde 212 dışbükey çatı gövdesinin noktaları yoktu; yenisinde `tur: disbukey, noktalar` var.) Ev başına dört duvar ortalama **141 m²**, en çok 323 m²; çatı planı ortalama 56 m² [Ö /çürütme].

| | Değer |
|---|---|
| Cephe / derinlik / saçak | 4, 5, 6, 7, 8, 10, 12 / 5…12 / 2,2 · 3,4 · 5,8 · 8,5 [Ö] |
| Duvar biçimi, plandaki `bicim` numarası (ev adedi) | **0** taş-tuğla şeritli 1.382 · **1** badana 1.380 · **2** sıva 1.505 · **3** ahşap iskeletli 1.010 · **4** moloz/kerpiç 3.035 [Ö] |
| Çatı | kiremit 5.849 · teras 1.297 · düz dam 1.134 · mazgal 32 [Ö]; çıkmalı (0,7) ev 4.838 |
| Öğeler (evin ağına gömülü, ayrı parça değil) | pencere 6 (0,6 × 0,95 + yarım daire; yuva 0,16–0,25) · kepenk 4 · kapı 5 · dükkân ağzı 4 (gerçek iç derinlik 0,5) · çıkma kirişi/payanda 3 · saçak 3 · oluklu kiremit 2 · baca 3 · köşe taşı 2 |
| Üçgen | k0 ort. ≤9.000, en çok 16.000 · k1 ≤900 · k2 ≤120 |
| Yanık cadde evleri (31o, 26) | 15 ev, 5–7,5 × 6 × 6–7,6; isli 3, yanık 7, çökük 5 [Ö `olcu_31o.json`]; k0 ≤16.000 / k1 1.600 / k2 160 |

**Evde taş nerede geometridir (bütçe bunu zorlar):** §9.4 boyundaki ev taşı ~10 tane/m² eder; iki basamak pahla ~200 üç/m² ister [H]. Bütün eve yapılsa 28.000 üçgendir. Bu yüzden:
- **k0'da tek tek taş/tuğla:** zemin katın sokak yüzü (biçim 0 ve 4), dört köşe zinciri, söve, denizlik, kemer, sıvanın döküldüğü yerler, yanık ve çökük evlerde bütün kırık ağızlar ve kesitler.
- **k0'da kalan duvar:** sıva ve badana düz yüz + köşe bölme (aşağıda, ~21 üç/m²); biçim 0 ve 4'ün üst kat ve yan yüzleri tek halkalı taş (≤60 üç/m²); ahşap iskelet her zaman geometri. Kiremit: oluk sırası geometri, tek tek kiremit yalnız saçak ağzı ve mahyada.
- **k1'de duvar deseni uzak sayfadan okunur** (§3.1, katman 31): sayfa gözü, k0'ın kullandığı aynı 5,0 × 2,5 örgü modülünün üstten pişmişidir; yerleri aynıdır. 25 m'de ekranda 1 m ≈ 31 piksel, sayfada 102 piksel: yeter [H]. Açıklık, çıkma, saçak ve köşe k1'de de geometridir.
k0 → k1 geçişi evin en görünür riskidir ve altı karede hiç görünmez (yedi evin hepsi 25 m içinde): P4 bunu ayrı kareyle kanıtlar.

**Köşe bölme kuralı (ışığın doğru görünmesi buna bağlı):** cephe önce 1 m'lik hücrelere bölünür; hücre ortası ile dört köşe ortalaması arasındaki gök payı farkı 0,05'i aşarsa hücre dörde bölünür, 0,10 m altına inilmez. Açıklık kenarı, saçak altı, çıkma altı ve yer çizgisi her zaman kenar taşır. Beklenen yoğunluk ~21 üç/m² cephe [Ö /hakem].

### 2.5 Kademeler
| | Nerede | Nasıl çizilir |
|---|---|---|
| k0 | sur ve döşeme: 10 m'lik dilimin merkezi ≤16 m, yalnız kaide + iki sıra (6,25 m) ve tepe takımı; ev ≤25 m; **yerinde parça: 11 m + parçanın yarı köşegeni** (kule altı 18 m) | paylaşılan ağ örneği; döşemede eğilmiş ağ |
| k1 | 16–60 m (ev 25–110 m); k0 dilimin üst sıraları da her zaman k1 | 10 m dilim, iş parçacığında birleşik tek ağ, ~3.600 üç; ev 48 m hücre |
| k2 | 60–300 m (ev 110–430 m) | 30 m grup; sur: düz yüz + **uzak sayfa** (aynı modüllerin üstten pişirilmiş 512 × 256 px görüntüsü, bütün çeşitler tek 4096 × 2048 sayfada, §3.1) |
| siluet | >300 m | bugünkü uzak birleştirme; `world1453.gd:512` ShaderMaterial'ı atıyor, bu yüzden köşe rengi + StandardMaterial |
Pay (margin): 2 m (k0/k1), 4 m (k1/k2). Uzaklığı motor ağ kutusunun **merkezinden, 3 boyutlu** ölçer [Ö /hakem]. Bu yüzden yarı köşegeni 9 m'yi aşan hiçbir parça tek k0 düğümü olmaz: kapı kulesi `_alt` (y ≤6,37, k0+k1), `_ust` (yalnız k1) ve `_tepe` (y ≥18,62, k0+k1) diye üçe, kapı ardı koridoru ikiye bölünür. Bölünmezse kamera 2'den 5 m uzaktaki kule yüzü k1 kalıyordu (merkezi 16,7 m) [H].
**Gölge gövdesi `_g`:** ayrı düğümdür, `SHADOWS_ONLY`, `visibility_parent` **taşımaz**, kendi görünme sınırı gölge uzaklığıdır. Yüzü çarpışma düzleminin **5 cm gerisindedir (derz tabanı)**. 2 cm geride durursa derzin 3 cm önünde kalır ve bütün derzleri simsiyah yapar: derzi 3 cm olan örnek modülde, gövde derzin 3 cm önündeyken, 2,5 m'den bakışta yüzeyin %33'ü sahte gölgeye girdi; derzin 1 cm önünde ya da gerisinde %0 (oyunun gölge ayarı: bias 0,04, normal bias 1,2, 45 m, 2 dilim) [Ö /çürütme `icea/golge.gd`].

### 2.6 Haliç atölyesiyle uzlaşma
`devir/atolye/GOREV_1.md` sürüyor ve bölüm 18b'nin kutularına göre çalışıyor (duvar tepesi 9,62; kuleler 6,2 × 6,2 × 14,6; panel 5,0 × 4,8; panel ≤6 bin üçgen; kendi 2048 atlası). Karar: **geometrisi alınır, atlası alınmaz.** Teslimde istenecek: taş listesi (JSON: her taşın köşeleri, katmanı, tonu) ve parça ağları; ağ §9 sözleşmesine çevrilir (UV metre/2, katman, köşe ışığı). Şehrin Haliç suru 9,0 m olduğundan üst sıra aynı taş listesinden 0,6 m kısa üretilir. Açılışı deniz dalgasıdır (§8, dalga 4).

---

## 3. (a2) Malzeme

### 3.1 Kütüphane
İki `Texture2DArray`, **24 katman, 1024² = 2,0 m = 512 px/m**, ve üç küçük doku.

| Doku | İçerik | Biçim | Boy |
|---|---|---|---|
| `ist_renk` | renk (sRGB; pişmiş gölge ve ışık yok) | BC1 | 16,8 MB [H] |
| `ist_nrk` | R,G eğim (+U, +V) · B pürüz · A kuytu | BC3 | 33,6 MB [H] |
| `ist_ince` | R,G eğim · B parlaklık; 0,5 m, 1024² (2048 px/m) | BC3 | 1,4 MB |
| `ist_makro` | R ton · G akıntı · B leke; 16 m, 512² | BC1 | 0,2 MB |
| `ist_palet` | 128 × 1 boya rengi, sıkıştırmasız | RGBA8 | – |
| `uzak_renk`, `uzak_nrk` (uzak sayfa) | yüz modüllerinin üstten pişmişi; **4096 × 2048, göz 512 × 256 px = 5,0 × 2,5 m**, 8 sütun × 8 satır; satır 0–3 sur ailesi (P2), satır 4–7 ev örgüleri (P4) | BC1 + BC3 | 16,8 MB [H] |

İki dizi 4 × 6 sayfadan `2d_array_texture` olarak içe aktarılır. Sınandı [Ö /çürütme `icea/`]: 24 katman, satır satır sırada, BC1 ve BC3, mip'li, Compatibility'de doğru okunuyor. Tuzak: sınıfı `CompressedTexture2DArray`'dir, `as Texture2DArray` **null** verir; değişkeni `TextureLayered` yaz.
Katman numaraları, ortalama renkler ve palet **donmuştur**: `canta/ref/katman_palet.json`. **Katman 31 = uzak sayfa** (doku dizisinde yeri yoktur; o üçgen UV2 ile sayfadan okur).
0 kirec_a · 1 kirec_b · 2 kirec_c · 3 moloz · 4 mermer · 5 tugla_a · 6 tugla_b · 7 harc · 8 doseme_a · 9 doseme_b · 10 siva_a · 11 siva_b · 12 siva_c · 13 kerpic · 14 tahta · 15 kiris · 16 yanik · 17 kiremit · 18 toprak · 19 camur · 20 ot · 21 demir · 22 kumas · 23 hasir. 10, 11, 12, 14, 17, 22 **nötr gri**dir (ortalama sRGB 0,80); rengi paletten alır. Palet `evler.gd:25-34`'daki bugünkü ev renkleri + yanık cadde + kumaş, 47 kayıt.

### 3.2 Bir katman ne gösterir
**Derzsiz tek yüz**: kireç katmanında taş sırası, tuğla katmanında tuğla dizisi yoktur; ikisi de tek taşın/tuğlanın yüzüdür. Harç ayrı katmandır. Kiremit katmanı tek kiremidin yüzüdür. Döşeme katmanı tek plakadır. Hepsi 2,0 m'de dikişsizdir.

### 3.3 Tekrar nasıl kırılır (sırayla)
1. Her taş, tuğla ve plaka **kendi rastgele UV kaymasını ve tonunu** alır (doku taşın içinden akar, desen hiç tekrarlanmaz). Bu, taş geometri olduğu için serbesttir.
2. Modül çeşitleri; komşu aynı çeşit yan yana gelmez.
3. Örnek tonu `INSTANCE_CUSTOM.x`.
4. 16 m'lik makro ton (±%8), dünya konumundan.
5. Köşe verisi: kir, nem/yosun. Yer çizgisi, saçak altı, eşik altı, su izi.
6. Az sayıda temas şeridi (`ist_temas`): is dili, su izi, kopuk sıva kenarı. Çıkartma levhası yasak.

### 3.4 Sakinlik sınırı (geçme şartı)
Tek taş yüzünden kırpılıp 260 px/m'ye indirilen parçada (düz ışık, `gurultu.py`) sapma/ortalama:

| | Hedef kareler | G | S | U | **Sınır** |
|---|---|---|---|---|---|
| ince (<1,2 cm) | 0,05–0,08 | 0,24–0,27 (yakın), 0,09 (4 m) | 0,08–0,10 | 0,15 | **≤0,09** |
| orta (1,2–5 cm) | 0,05–0,13 | 0,06–0,11 | 0,05–0,07 | 0,10–0,11 | ≤0,13 |
| iri (>5 cm) | 0,14–0,27 | 0,11–0,15 | 0,04–0,13 | 0,14–0,24 | ≥0,12 |
[Ö /hakem; kırpıkların ölçeği taş genişliğinden tahmin edildi, bu yüzden sayı ±%20 okunur.] Yani ince kum yarıya iner, iri biçim (taş başına ton, aşınmış kenar, su izi) öne geçer. Normal haritası RMS eğimi ≤0,30. Yüzey karanlık delik sayısı: taş başına 5–25 küçük gözenek, kümeli; benek yok.

### 3.5 Tek gölgelendirici
`ist3d.gdshader`; çalışan arayüz örneği `canta/ref/ist3d.gdshader` (`sina.gd` ile sınandı, 9 satır DOGRU, sıkıştırılmış köşe biçiminde de [Ö /çürütme]). `ist_kit` opak; `ist_kumas` aynı kod, `cull_disabled` + rüzgâr (`gevşeklik`); `ist_temas` aynı kod, saydam, `COLOR.a` saydamlık (üç tür de derlendi ve çizildi [Ö /çürütme `tur/`]). Üçdüzlemli izdüşüm yok, dış çizgi yok, dünya konumundan UV yok. Yüzey başına en çok 5 doku okuması.

---

## 4. (a3) Işık

**Canlı:** güneş/ay (tek DirectionalLight3D, gölgeli), meşale, ateş, patlama.
**Veri:** köşede `COLOR.r` = gökten gelen pay, `COLOR.g` = yerden seken pay (0–1; parlaklık değil oran). Üstüne sahne başına bir **dünya kapanma haritası** (`ist_dunya`, RGBA8): **R** zemindeki (yatay yüz) gök payı · **A** dik yüzün **önündeki** gök payı: o yüzün kendi yapısı yok sayılır, sonuç 0,5'e bölünür (önü boş duvar = 1) · **G** açılma yüksekliği/32 m: payın 1'e vardığı kot · **B** güneş gören zemin payı. Dar sokak ve sur dibi buradan kararır; parçalar yerinden habersiz pişer.

```
pay     = mix( mix(R, A, 1 − |Ny|), 1, t² ),   t = clamp(yükseklik / (G·32), 0, 1)
dolaylı = ( mix(gok_ufuk, gok_ust, 0,25 + 0,35·Ny) · COLOR.r · pay · gök düzeltmesi
          + (yer_sekme + yangin) · COLOR.g · dünya.b·yer düzeltmesi ) · kuytu
EMISSION = cik( dog(renk) · dolaylı )        ALBEDO = renk (sRGB)
```
**Neden A var [Ö /çürütme `canta/dunya/dunya_sina3.py`, 30 nokta, gerçek ışınla karşılaştırma]:** yalnız R kullanılınca duvarın kendi gölgesi iki kez sayılıyordu (önü bomboş duvarın dibi 0,50 yerine 0,29). Eski formül 31o'nun sur, kapı ve ev yüzlerinde ortalama 0,105, en çok 0,297 yanılıyor; bu formül 0,017 ve 0,101. Haritanın **doku hâli** de ölçüldü (0,5 m/px, doğrusal süzme, `canta/dunya/dunya_harita.py`): köşe yüzden **0,15 m** öne bakınca ort. 0,022, en çok 0,100. Önceki 1,5 m'lik öne bakış karşı yapının değerini okuyordu (evle sur arası 1,15 m): ort. 0,077, en çok 0,457; ev 1 ve 9'un üstünde kalan sur yüzü koca bir kara leke olurdu.
Düzeltme = kabartma normaline göre `clamp((1,15 ± Np.y)/(1,15 ± Ng.y); 0,4; 1,7)`: gölgede de kabartma okunur (S'nin denemesi). `ambient_light_disabled`: ortam ışığı iki kez girmez.

**GUN tablosu** (`scripts/world/ist/ist3d_gun.gd`, tek yer). Güneş satırları bugünkü koddan (`HA §2`) [K], üç ortam rengi **başlangıç değeri** [T]; P5 eski sahneyle aynı kamerada ortalama parlaklığa (±%10) oturtur. Renkler doğrusal.

| Kip | Güneş dönüşü, renk, enerji | gok_ust | gok_ufuk | yer_sekme | Poz / sis | Gölge |
|---|---|---|---|---|---|---|
| sabah | (−14; 168) ffcf98 1,15 | .22 .30 .44 | .50 .40 .30 | .20 .16 .12 | .90 / .0035 | 60 m |
| gunduz | (−48; 150) fff4e0 1,20 | .30 .40 .58 | .44 .46 .48 | .30 .26 .20 | .92 / .003 | 45 m |
| gunduz + duman (31o, 26) | (−48; 150) ffd8a8 1,15 | .30 .33 .38 | .42 .38 .32 | .28 .23 .17 | .92 / .006 | 45 m |
| ikindi | (−16; 230) ffd7a6 1,10 | .24 .32 .48 | .50 .42 .32 | .24 .19 .13 | .92 / .003 | 60 m |
| aksam | (−9; −95) ff9a5a 1,30 | .16 .18 .34 | .48 .30 .22 | .18 .12 .08 | .90 / .0035 | 60 m |
| gece | (−38; −150) 9fb4ff 0,55 | .030 .040 .085 | .040 .050 .090 | .010 .012 .020 | 1,1 / .012 | **22 m** (değişmez; `night.gd:41-51`, 60 m'de ~6 M üçgen) |
| firtina | (−50; 150) c8d0dc 0,12 | .20 .22 .26 | .26 .28 .30 | .08 .08 .08 | .90 / .012; `islak` 0,8 | 45 m |
Yangın ayrı kip değil: `yangin` rengi yerden seken paya eklenir (örnek .25 .10 .03), yanına canlı ışık. Bölüm yalnız kip adı ve en çok güneşin yatay yönünü verir.

**Kapsam:** aynı veri her saatte çalışır; saat başına yeniden pişirme yoktur. Kanıtı: örnek bölgenin iki kamerası aynı dosyalarla `aksam` ve `gece` kipinde de çekilir.
**Gölge:** k0, k1 ve k2 gölge atmaz; gölgeyi yalnız `_g` gövdesi atar (§2.5: ayrı düğüm, 5 cm geride). `BoxMesh` gölge gövdesi yasak (KUTU denetimi).
**Karakterler:** yüz, doku ve gölgelendirici aynı kalır. Ortam rengi (Environment) ve `kisi_isik.gd` çarpanı `k` aynı GUN satırından gelir; `k` bütün kişiler için **tek sayıdır** [K], oyuncunun yerindeki dünya haritası R'siyle 0,3 sn yumuşar: açık 1,0 / sokak ~0,7 / geçit ~0,4 [T]. Kit de karakter de lambert + GGX: aynı güneşte parlaklık oranı tutar.

---

## 5. (a4) Başarım ve boyut

| Kare başına | Bugün | Sınır |
|---|---|---|
| Örnek bölge, kamera 1 (yeni kit payı) | bütün kare 214 çizim, 172 bin üçgen (v2 şehri olmadan) [Ö /çürütme] | ≤220 bin üçgen, ≤120 çizim |
| Sokak (v2, göz hizası) | 424 çizim, 0,88 M üçgen (`HŞ §2.5`) | ≤600, ≤1,3 M |
| Kara suru kesimi | 148–188 çizim [Ö] | ≤188 |
| Haliç 96 m | 353 yüzey | ≤40 çizim |
| Hub bölümü 23 | 3.437 çizim, 4,69 M (`docs/PERF.md`) | çizim artmaz; üçgen ≤5 M |
| Oyun sınırı | 6.000 çizim / 5 M üçgen | değişmez |
| Dilim kurma, ana iş parçacığı | sur 657 ms, ev hücresi 13,7 ms | ≤6 ms |

Örnek karede beklenen yük, kamera 1 [H]: duvar 27 m uzakta olduğundan bütünü **k1**: iki kule yüzü 28 bin + kollar 9 bin + kapı ve koridor 14 bin; **yedi evin yedisi de** 25 m içinde (en uzağı 23,9 m): ~110 bin; yakın döşeme 14 modül + bant 30 bin; enkaz 17 bin; toplam ~210 bin. Kapı önünde (kamera 2, 3, 6) kule altı ve kapı k0'a geçer (+53 bin), ama kadrajda yalnız 1 ve 9 numaralı evler kalır: ~130 bin. Yakın evler birleştirilmez (120 düğüm 1 ms, birleştirme 773 ms [Ö, S]).

**Ekran belleği (yalnız şehir bölümleri):** 50,3 + 1,6 + 16,8 + dünya haritası 8 = **~77 MB** [H].
**Paket:**

| Kalem | MB |
|---|---|
| Dokular (yukarıdaki, dünya haritası dâhil) | 77 [H] |
| Evler: 292 × (9.000 × 14 B + 900 × 21 B + 120 × 25 B) | 44 (`_g` dâhil) [H; birim **13,4 ve 21 bayt/üçgen ölçüldü**, sıkıştırılmış `.res`, /hakem] |
| Kule 10 + kapı 13 + yüzler | 19 [H] |
| Sokak, enkaz, ordugâh, eski dünya evleri | 12 [T] |
| **Toplam** | **~152; sert tavan 160** |
| Aynı sürümde çıkacak: ev2 + ev3 + g/sur | −228 yerelde; pakettekini CI'nin WebP adımı değiştirir, ölçülmedi. Üçü de bugün kapalıdır (`sur_kit.gd` `KABUL := []`; ev3 ve ev2 eşlenmiyor, `ev_model.gd`), silinmeleri "eksik parça → eski hâl" yolunu bozmaz [K /çürütme] |

Exe bugün 1.631 MB → kapı ≤1.800, Setup ≤1.700 (`devir/PAZAR_LISTESI.md:119`). macOS iki doku biçimi taşıyor (`export_presets.cfg:136-137`): orada +50 MB. Henüz yayımlanmamış oda modelleri (`mekan_b1`) 443 MB: **kit + odalar + eski evler birlikte sığmaz**; eski evler kitle aynı sürümde silinir.
Pay 8 MB'dir, dardır. Taşarsa sırayla: taş dışı katmanlar 512² (−~20 MB [H]), kule çeşidi azaltma. Kademe mesafesi, gölge ve ışık kısılmaz.

**Ölçülmedi:** gerçek ekran kartında kare süresi. Bütün süreler yazılım çizicisiyle. Örnek bölgenin kabulünde sahibinin makinesi ya da eşdeğeri şarttır (§11).

---

## 6. (a5) Yükleyici

```
assets/ist3d/doku/ist_renk.png, ist_nrk.png (4 × 6 katman sayfası → 2d_array_texture), ist_ince.png, ist_makro.png, ist_palet.png, uzak_renk.png, uzak_nrk.png
assets/ist3d/sur|kapi|kule|ev|yol|enkaz|esya|ordu/<parça>_k<0|1|2>.res      ArrayMesh, tek yüzey
assets/ist3d/dunya/<bölge>.png + <bölge>.json                          kapanma haritası ve çerçevesi
assets/ist3d/liste.json                                                ad, bölge, ölçü, üçgen, md5 (yalnız sınamada), plan md5
scripts/world/ist/ist3d.gd            bayrak, liste denetimi, malzemeler, dizme, kademe
scripts/world/ist/ist3d_gun.gd        GUN tablosu
scripts/world/ist/ist3d.gdshader (+ _kumas, _temas)
```
- **Klasör `assets/ist3d/`**, `assets/models/g` değil: CI oradaki her dokuyu WebP'ye çeviriyor (`.github/workflows/release.yml:59-92`).
- Dışa aktarma `.i3d` dosyasını almaz (`export_presets.cfg:10` yalnız `VERSION`); oyuna `.res` girer. Çevirme aracı koordinatörde.
- **Bayrak:** `const IST3D := {"cadde": false, "kara": false, "sehir": false, "deniz": false, "galata": false, "eski": false, "ordu": false, "anit": false}`; `--ist3d=cadde` açar, `--ist3d=0` hepsini kapatır. Önce/sonra aynı yapıdan çekilir. `malzeme` ve `gun` ayrı bayrak değildir; açılan ilk bölgeyle gelir.
- **Eksik parça:** bölge kurulmadan önce `liste.json`daki bütün parçalar denetlenir: **oyunda** `ResourceLoader.exists` + ev planı md5'i (plan sözlüğünden, dosyadan değil). Dosya md5'i yalnız CI sınamasında bakılır: dışa aktarılan oyunda kaynak PNG yoktur, yalnız içe aktarılmışı vardır; ~900 dosyanın özeti ≤6 ms kuralına da sığmaz. Biri tutmazsa **bölgenin tamamı eski hâliyle** kurulur, `push_error("IST3D EKSIK <bölge>/<parça>")` yazılır, denetim kırmızı olur. Yarım bölge kurulamaz.
- Kit düğümleri `no_bake` (yoksa `props.gd:672 bake_static` UV'yi siler) ve `birlik_yok` (yoksa `gorsel_dil.gd:354` ikinci kez boyar) metasını taşır.
- `dunya/*.png` içe aktarma ayarı: sıkıştırmasız, mip'siz, **`process/fix_alpha_border=false`** (yoksa A = 0 olan yerde RGB değiştirilir).

| Bugünkü işlev [K] | Yeni |
|---|---|
| `surlar.gd:197 _s`, `:498 _run_ic` | çarpışma aynı (`carp_only`, `:40`), görünen yüz `sur_yuz25` dizimi. **`carp_only` yalnız `_s` (`:202`) ve `:796`'yı susturur**; kule ağı (`sur_kule.gd`), etek (`sur_oturtma_ag.gd:552`), ayrıntı (`surlar_ayrinti.gd`), `_wedge`, `_d` ve doğrudan `Props`/`Scenery` çağrıları ayrıca kapatılır [K /çürütme] |
| `:299 _parapet_x`, `:347 _parapet_z`, `:259 _stairs_x`, `:978 _wall_niches` | korkuluk, diş, basamak, mazgal |
| `:60 _kit_ic`, `:71 _kit_dis` (hazır yuva) | kule takımı |
| `surlar_kapi.gd:248 build`, `:332 _facade`; `sur_oyun_parca.gd:585 KapiKanat` | kapı takımı (kanat çarpışması aynı) |
| `surlar.gd:1003 _build_moat`, `:1167 _gedik`; `sur_zemin.gd` | hendek, gedik, zemin |
| `evler.gd:804 _mesh_kur`; **`plan` :224 ve `shapes` :824 değişmez** | hazır ev ağı |
| `sehir.gd:948 _mesh_for`, `:3785-3935` birleştirme | k1/k2 iş parçacığında |
| `mahalle_doku.gd:386 _zemin_mat`, yol ağı | `yol_*` modülleri; v2 sokakları ~7 m'lik kırık çizgilerdir [Ö /hakem], modül köşeleri sokak eksenine **bükülür** |
| `fallen_city.gd:159 _house`, `:106 _ground`, `_row`, `_street_clutter`, `_church`, `_palace`; `chapter31o.gd:419 _build_burnt_house` (oynanan ev) | yanık cadde takımı. Rastgele sıra bozulmasın diye çağrılar aynen kalır, yalnız çizim susar: `dressing.gd:29 _sessiz` kalıbı bunu zaten yapıyor [K /çürütme] |
| `fallen_city.gd:360 _skyline` (yalnız v2 olmayan şehir: **bölüm 26**, `chapter26.gd:1948, 3251`): 140 ilkel ev, 14 duman sütunu, Ayasofya maketi | ev k2 dizimi, P5 dumanı, siluet |
| `byz_city.gd:762`, `petrion.gd:92`, `level/galata.gd:196`, `sehir.gd:836`, Edirne | aynı ev kiti |
| `deniz_set.gd`, `blak_set.gd`, `galata_sur.gd`, `galata_kule.gd`, `land_walls.gd` (menü, arena) | kendi dalgasında |

**Çarpışmanın aynı kaldığının kanıtı**
1. Yeni sınama `tests/_ist/ist3d_carp.tscn`: bölge bayrak kapalı ve açık iki kez kurulur; her `CollisionShape3D`'nin türü, ölçüsü, dünya dönüşümü, katmanı ve grubu sıralanıp özetlenir. Satırlar **birebir eşit** olmalı.
2. Eski satırlar aynen: `SURSOZLESME PASS kalem=13 kesim=8` · `SUROYUN nokta=519 havada=0 gomuk=0 katida=0` · `WALKTHRU OZET yol=7 tamam=7 takilma=0 dusme=0` · `HALICSONDA OZET carp=661 karma=3854034809` · `MARMARASONDA OZET carp=1837 karma=2250736444` · `ESYATEST PASS`. (Bu akışta koşulmadı; `HS §10`.)
3. Yeni `IST3DYUZ`: 0,25 m ızgarada ışınla görünen yüz − çarpışma yüzü: sur **−6…+1 cm**, yürünen yüz −3…+1 cm, ev dışarı ≤15 cm (içeri serbest: pencere yuvası, yanık evin açık içi). Kapı boşluğunda oyuncu boyuna (y ≤2,2) giren ağ köşesi 0.
4. `havada_denetim`, `birlik_denetim`, `cati_hareket` ve bölgenin bölümlerinin otomatik koşusu.

---

## 7. (a6) Örnek bölge: Bölüm 31o, yanık cadde

**Neden burası:** sur + kapı + sokak aynı karede yalnız burada (§1). Sur kesimi gerçek Romanos kesimidir (`chapter31o.gd:206`), yani buradaki kapı ve kule 6, 7, 8y, 10h, 12b, 13, 23, 24'te aynen kullanılır; cadde 26 ile ortaktır.
**Çerçeve (31o):** x sur boyunca, y yukarı, **şehir −z**; kapı ortası x 0; iç surun şehir yüzü z −4,00.

Ölçüler [Ö, oyundan döküldü: `canta/olcu_31o.json`, `olcu_31o_sur.json`]:

| Yapı | Çarpışma ölçüsü |
|---|---|
| İç sur | z −4,00…+1,00; tepe y 12,12; korkuluk 12,12–13,32 (şehir yanı z −4,00…−3,55; ova yanı 0,55…1,00) |
| Kapı boşluğu | x ±2,50; y 0,12…4,72; bütün kalınlık boyunca |
| Açık kanatlar | \|x\| 2,36–2,86; y 0,12–4,52; z −3,42…−0,91 |
| Kapı kuleleri, alt gövde (y 0,12–12,15) | \|x\| 3,30–17,00; şehir yüzü z −4,25 |
| Kapı kuleleri, üst kat (y 12,15–18,62) | \|x\| 3,40–16,90; şehir yüzü z −4,15; yan kapı z −2,60…−0,40, y 12,15–15,15; teras 18,62–19,12; korkuluk 19,12–20,32, 0,46 dışarıda (z −4,61; \|x\| 2,94–17,36) |
| Duvar kolları | \|x\| 17,00–30,00, z −4,00 |
| Kapı ardı koridoru | duvarlar \|x\| 2,50–3,70, z 1,00–16,00, tepe 9,22; dış surun şehir yüzü z 16,00 |
| Yürünen zemin üstü | caddede y 0,01; kapı içinde y 0,10 (z −3,85…+0,85); koridorda y 0,00 |
| Cadde | x ±4,50; \|x\| ≥5'te sur dibi eteği 0,30–0,76'dan z −9,9'da 0,1'e iner (408 üçgen, `canta/etek_31o.json` [Ö /çürütme]) |

| Ev (kameraya giren 7) | Yan | z | Boy | Yükseklik | Hâl |
|---|---|---|---|---|---|
| 1 | sol (x −4,5) | −12,90…−5,40 | 7,497 | 7,543 | yanık |
| 2 | sol | −21,34…−14,27 | 7,067 | 7,281 | yanık |
| 3 | sol | −28,07…−22,71 | 5,354 | 6,548 | isli, çatılı |
| 9 | sağ (x +4,5) | −10,98…−5,40 | 5,576 | 7,245 | yanık |
| 10 | sağ | −19,21…−12,48 | 6,726 | 6,701 | isli, çatılı |
| 11 | sağ | −25,61…−20,50 | 5,108 | 7,374 | yanık |
| 12 | sağ | −32,37…−27,24 | 5,127 | çarpışma 2,744 | çökük |
Derinlik hepsinde 6,0 (|x| 4,5–10,5). Kamerada görünen bütün küçük eşya (sancak, kapı, pencere demiri, saksı, çuval, sepet, küp, tahta, is) yer ve ölçüsüyle: `canta/cadde_esya_31o.json`, 527 kayıt, `ev01…ev15` ve `cadde` etiketli [Ö /çürütme]. Sahipleri §10'daki **kapsam tablosundadır**.
Kalan 8 ev, oynanan yanık ev (x 4,5–11,5; z −80,6…−72,2; `chapter31o.gd:28-36`), kilise (z −33,5…−46,5) ve saray (z −56…−72) **dalga 1b**'dir: kamerada görünmezler ama oyuncu görebilir; onlar bitmeden bayrak açılmaz.

**Altı kamera** (dikey görüş 70°, 1920 × 1080; hepsi oyunda ışınla sınandı: katı içinde değil, göz boyu 1,61–1,69 (`dok5.gd`); kilise ve saray karede değil (`kamera.py`) [Ö /hakem]):

| # | Göz → bakış | Neyi sınar |
|---|---|---|
| 1 ana | (0,8; 1,70; −31,0) → (0; 6,0; −4) | sur + kapı + sokak bir arada |
| 2 kapı | (−1,4; 1,62; −8,2) → (1,5; 2,6; −4) | kemer, söve, kanat, eşik |
| 3 taş | (3,6; 1,62; −4,65) → (4,1; 1,5; −4,25) | taş yüzü 0,4 m'den |
| 4 cephe | (3,6; 1,62; −17,6) → (4,5; 1,9; −16,4) | pencere, söve, sıva 0,9 m'den |
| 5 saçak | (0; 1,62; −27,5) → (−4,5; 4,6; −23,5) | çıkma/saçak altı, kiremit ağzı |
| 6 ek yeri | (2,2; 1,62; −7,6) → (4,4; 0,15; −4,9) | duvar, ev ve yerin buluştuğu çizgi |
Ek, puanlanmaz: 7 kuleler (−2,6; 1,62; −20) → (5; 12; −4) · 8 tonoz (0,3; 1,62; −5) → (−1,2; 4,2; −1).

**Önce/sonra:** sekiz kamera bugünkü oyunda **yeniden** çekilir (eldeki `tasima13` kareleri başka açılardan). `canta/once/kam1…7.jpg` yalnız bakış içindir: 1280 × 720, v2 şehri ve kişiler yok; sahibine "önce" diye gönderilmez. Aynı kamera, aynı kişiler, aynı saat. 1 ve 2 ayrıca `aksam` ve `gece`. Sahibine önce 1, 2, 4 gider, sonra kalanı.

**İkinci kanıt, "deneme sokağı":** yanık cadde sağlam evi göstermez. Bu yüzden gerçek v2 planından 5 m'lik bir sokağın 10 bitişik evi de üretilir (`canta/deneme_sokagi.json`; v2 konumu (−291,7; −82,1), beş duvar biçiminin beşi, 5 iki katlı ev [Ö]). İki kare: göz hizası boyunca ve çatıdan. Oyunda gerçek yer olduğu için "önce" karesi de çekilir. 292 evin onayı buradan çıkar.

---

## 8. (a7) Yayma sırası

| Dalga | İçerik | Bayrak | Açılınca değişen bölümler | Açılma şartı |
|---|---|---|---|---|
| 0 | önce kareleri, çarpışma özeti, `perf_run` tabanı | – | – | – |
| **1** | örnek bölge (31o, z > −34) + deneme sokağı | `cadde` kapalı | hiçbiri | §11, **sahibinin onayı** |
| 1b | caddenin kalanı, kilise, saray, oynanan yanık ev, 26'nın ardındaki siluet | `cadde` | 31o, 26 | 2 ve 3 ile birlikte |
| 2 | kara suru: iç + dış yüz, kuleler, 9 kapı, hendek, gedik, sur eşyası, `LandWalls` (menü, arena) | `kara` | kara suru bölümleri, hub, serbest dünya | sur sözleşmeleri, k0/k1/k2 birlikte |
| 3 | şehir: 292 ev + v2 zemini + çarşı eşyası + ByzCity | `sehir` | 6b, 7, 8y, 10h, 11, 12b, 13, 23, 24 | `cati_hareket`; 12 tip tam |
| 4 | deniz surları, Haliç, Blakherna, rıhtım | `deniz` | 4, 17, 18b, 19, 19o, 29, 29o, 30, 30o, 38o | özet satırları aynen |
| 5 | Galata | `galata` | 10g, 13, 17o, 27 | havada duran diş 0 |
| 6 | eski dünya evleri, Petrion, Edirne | `eski` | 24b, 25, 27, 39o, 44b … | `sehir.gd:836` kapısı, ipucu işaretleri yerinde |
| 7 | ordugâh: **üç kurucu birden** (`camp_day`, `siege_field`, `ordugah*`) + top | `ordu` | 0, 6–13, 16, 20–22, 24o–28o, 32o, 37o, 43o | biri eksikse kapalı |
| 8 | kiliseler, forumlar, hipodrom, Ayasofya kabuğu; kalan eski modeller silinir (ev2, ev3, g/sur 2 + 3 sürümünde gitmişti) | `anit` | kalan | tam oynatma, paket ölçümü |

**1b, 2 ve 3 tek sürümde açılır.** Surdan şehir, sokaktan sur görünür; ayrı açılırsa iki dil yan yana gelir. 4 ve 5'in uzaktan görünen siluetleri de o sürümde yeni malzemenin rengine çekilir. Ordugâh sur bölümlerinin arka planında olduğundan 7'nin sepet siperi ve siper seddi 2 ile birlikte **üretilir**; yetişmezse 2'nin açılışı bekler.
Dalga 2–3'ün ev üretim sırası: en sık 50 tür, sonra 100, sonra 142. Üretim parça parça, açılış tek seferde.

---

## 9. (b) Ortak sözleşme

Bu bölüm **her pakete eklenir**. İki yardımcı birbirini görmeden aynı elden çıkmış parça üretsin diye buradaki hiçbir ad, sayı ve kanal değiştirilmez.

### 9.1 Eksen, birim, başlangıç noktası
- Metre. Godot ekseni: **x sağ, y yukarı, +z dışarı** (yapının dış yüzünün baktığı yön). Dosya zaten Godot eksenindedir; Blender'da çalışan (x, y, z) → (x, z, −y) çevirir ve üçgen yönünü ters çevirir.
- Üçgen yönü: dıştan bakınca **saat yönü**. `ist_yaz.py` tersini reddeder.
- Yüz modülü: sol alt köşe (0; 0; 0), x 0…5, y 0…2,5; **z 0 = çarpışma yüzü**.
- Döşeme modülü: x 0…5 sokak ekseni boyunca, z −1,25…+1,25; y 0 = çarpışma üstü.
- Köşe zinciri: köşe çizgisi x 0 z 0; bir kolu +x, öbürü −z yönünde 0,5 m.
- Ev: taban ortası (0; 0; 0), **+z cephe**, cephe düzlemi z = D/2.
- "Yerinde" parçalar (kapı takımı, kule yüzleri, enkaz): doğrudan 31o çerçevesinde, başlangıç (0; 0; 0). **Tek istisna kapı kanadı:** başlangıcı menteşe çizgisidir; 31o'daki yeri ve iki pozu `parcalar.json` → `pozlar` alanındadır.

### 9.2 Köşe verisi
| Kanal | Anlam | Nötr |
|---|---|---|
| `UV` | **metre / 2,0**, parçanın kendi ekseninde; +V aşağı. Her taş, tuğla, plaka rastgele kayma alır (0–1). Ahşapta damar U boyunca. Normalden UV türetme yasak (pahta doku burkulur [Ö, U]) | – |
| `UV2` | yalnız katman **31** olan üçgenlerde (k2 yüzler, evin k1 örgü duvarı): uzak sayfa, 0–1. Göz (sütun s, satır r): u = (s + x/5)/8, v = (r + 1 − y/2,5)/8; göz kenarından 2 piksel içeride kal. Karışık ağda öbür üçgenlerin UV2'si 0 | – |
| `COLOR.r` | gök payı: köşeden yarımküreye kosinüs ağırlıklı ≥64 ışın; göğe kaçan oran | – |
| `COLOR.g` | yer payı: y = 0 düzlemine çarpan oran | – |
| `COLOR.b` | kir / is, 0–1 | 0 |
| `COLOR.a` | ton: 0,5 nötr; 0 = %−20, 1 = %+20. Taş başına 0,35–0,65. `ist_temas`ta saydamlık | 0,5 |
| `CUSTOM0` | tek float = `katman (0–23, 31) + 32·palet + 4096·nem + 262144·gevşeklik` (5 + 7 + 6 + 6 bit) | palet 0, nem 0 |
| `INSTANCE_CUSTOM` | x örnek tonu (0 = verilmedi = nötr), y tohum, z ve w boş | – |

Işık pişirme kuralı: ışın parçanın kendisine çarparsa payının 0,15'i r'ye, 0,15'i g'ye eklenir (dip siyahlaşmasın). Işın yüzeyden 1 cm önde başlar. Işınlarının %60'ından çoğu 3 cm içinde arka yüze çarpan köşe **gömülüdür**; değerini en yakın açık köşeden alır (S'nin `dene_sigma/duzelt.py` kuralı; yoksa siyah leke çıkar). Pişerken sahnede yalnız parçanın kendisi ve y = 0'da sonsuz zemin bulunur; komşu yapı **konmaz** (onu dünya haritası taşır). Tek istisna: k0 yüz modülü iki yanına ve üstüne kendi kopyalarını koyup pişer (kenarda dikiş kalmasın).
MultiMesh: `use_colors` ve `use_custom_data` ikisi de açık, renk beyaz (yoksa siyah çıkar [Ö, S]).

### 9.3 Dosya, ad, kademe
- Teslim biçimi `.i3d`; yazıcı `ist_yaz.py`, okuyucu `ist_oku.gd` (ikisi de çalışıyor, `canta/ref/`). Kendi yazıcını yazma.
- Ad: `<aile>_<parça><ölçü>_<çeşit>_k<kademe>.i3d`; küçük harf, Türkçe karaktersiz. Aileler `sur, deniz, halic, galata, kule, kapi, ev, yol, enkaz, ordu, esya`. Gölge gövdesi `_g`. **Çeşit adı `k` + rakam olamaz** (kademe ekiyle karışır); kırık çeşit `kr1`, onarım `o1`, is `i1`. Örnek: `sur_yuz25_a_k0.i3d`, `ev31_03_k1.i3d`.
- Her parça **tek yüzey, tek malzeme**. Farklı malzeme = farklı katman numarası.
- k0 ve k1 aynı taş listesinden: k1'de taş 4 köşeli yüz + 1 pah halkası, derz düz zemin; taşların yeri ve tonu k0 ile aynı. Evde k1 örgüsü uzak sayfadandır (§2.4); sayfa gözü de aynı taş listesinden pişer, kayması aynıdır.
- Her paketin yanında `parcalar.json`, biçimi §9.7. Taş listesi zorunludur; uzak sayfa ve yeni ölçüler ondan üretilir.

### 9.4 Biçim dili (hedef karelerden)
- Taş boyu: surda sıra 0,46–0,56, en 0,45–1,05. Kapı ve kule köşesinde 0,50–0,75 × 0,45–0,60. Ev duvarında 0,18–0,32 × 0,22–0,55. Tuğla 0,26–0,36 × 0,045–0,052, derz 0,028–0,035.
- Kenar: 14–26 mm yumuşak kırık pah, en az 2 basamak (k0); köşe oynaması ≤14 mm; taşların onda birinde bir köşe kırık. Dümdüz çizgi ve bıçak kenar yok, balon kenar da yok.
- Derz: 14–30 mm, −20…−50 mm içeride, harç yüzü hafif çukur ve açık renk.
- Taş yüzü: 3–8 mm çok yumuşak dalga (geometride, taş başına 2–4 tümsek), küçük gözenek dokuda.
- Üretim çekirdeği `devir/blender/top/tasci.py` (`blok`, `bol`, `orgu`, `harpusta`, `yol`, `ot`; `malz2.py`, `malz.py`, `kit.py`'yi ister, yolları kodda sabit: `devir/blender/{garaj,sokak,top}` → `/root/is/blender/{garaj,sokak,top}`): topların mevzileri ve Haliç aynı çekirdeği kullanıyor. Yeni taş yöntemi yazılmaz; gerekiyorsa bu dosya kopyalanıp genişletilir.
- Ahşap: kiriş kenarı pahlı, uç yarıkları gerçek, tahta araları 4–10 mm. Demir: dövme yüz, perçin kabartma.
- Kumaş: sarkma ve kırışık geometride; kalınlığı görünen kenar dikişi.
- Kir anlamlıdır: yerden 0–0,6 m sıçrama, eşik ve saçak altında su izi, pencere üstünde is dili. Rastgele leke yok.
- Doygunluk: karakterlerle aynı dil (animasyon filmi). Kireç taşı sıcak gri-bej, tuğla kiremit kırmızısı. Yüzeyin ortalama sRGB'si ≤0,64, en koyusu ≥0,10.

### 9.5 Gölgelendirici arayüzü (donmuş adlar)
`ist_renk, ist_nrk` (sampler2DArray, `source_color` **yazılmaz**), `ist_ince, ist_makro, ist_palet, ist_dunya, uzak_renk, uzak_nrk` (sampler2D), `ist_dunya_xf` (mat4: dünya m → u, yükseklik, v), `gok_ust, gok_ufuk, yer_sekme, yangin` (vec3, doğrusal), `islak, ince_guc` (float), `hata_ayikla` (0 kapalı, 1 köşe rengi, 2 katman/ton/nem, 3 palet, 4 normal).
Teğet akışı yoktur; normal, UV türevinden kurulur. `ist_nrk.rg` yüksekliğin **+U ve +V yönündeki eğimidir** (0,5 düz). **Teğet çatısının işareti zorunludur:** `s = inversesqrt(…) · (dot(cross(dFdx(VERTEX), dFdy(VERTEX)), N) < 0 ? −1 : 1)`. Compatibility çizicisi y eksenini çevirerek çizer; işaret olmadan **bütün kabartma ters döner**: tümsek taş çukur okunur, ışık alttan geliyor gibi olur. Önceki örnek böyleydi; kubbe sınamasında dışa bakan yön 0/6, düzeltilmişinde önden, yan yatık, yerde ve aynalı UV'de 6/6 [Ö /çürütme `ref0/kubbe2.gd`]. Sınama artık `canta/ref/sina.gd`'nin içindedir: `KUBBE disa_bakan=8/8`, `ISIK ust > alt`, `UZAK` ve altı `KANAL` satırı DOGRU olmalı; son satır `SINA GECTI`. (Eski "0,71 / 0,29" kanıtı geçersizdir: o ağda kubbenin ortası karenin köşesine düşüyordu.)

### 9.6 Ön izleme
Oyun deposu gerekmez. Katman dokusu gelene kadar herkes `katman_palet.json`daki düz renk ve pürüzü kullanır; böylece ayrı atölyelerin kareleri yan yana konabilir. Cycles ön izleme güneşi: GUN `gunduz`, 1920 × 1080, dikey görüş 70°, hem 12 m hem 1 m. Godot 4.4.1 varsa `ref/` projesi aynı ağı oyunun çizicisinde gösterir ve o kare esas alınır.

### 9.7 Paketler arası dosya biçimi (donmuş)
P6 yalnız bunları okur; fazladan alan serbesttir, eksik alan hatadır.
```
parcalar.json  {"paket":"p2","parca":[{"ad":"sur_yuz25_a","aile":"sur","yerinde":false,
                 "alt":[0,0,-0.05],"ust":[5,2.5,0.01],
                 "kademe":{"k0":{"dosya":"sur_yuz25_a_k0.i3d","ucgen":1850,"alan":25.3,"md5":"…"},"k1":{…},"g":{…}},
                 "malzeme":"kit|kumas|temas","taslar":"taslar/sur_yuz25_a.json",
                 "plan_md5":"… (yalnız ev)","pozlar":{"acik":{"yer":[x,y,z],"donus_y":0},"kapali":{…}}}]}
dizim_*.json   {"cerceve":"31o","ornek":[{"ad":"sur_yuz25_a","yer":[x,y,z],"donus_y":derece,"olcek":[sx,1,1],"ton":0.0-1.0,"grup":"duvar31_sag"}]}
               dönüşüm = taşı(yer) · y ekseninde döndür(donus_y) · ölçekle(olcek); "ad" kademesiz ve paketinin parcalar.json'unda bulunur
gun.json       {"gunduz":{"gunes_donus":[-48,150],"gunes_renk":"fff4e0","gunes_enerji":1.2,"gok_ust":[r,g,b],"gok_ufuk":[…],"yer_sekme":[…],
                 "yangin":[0,0,0],"poz":0.92,"sis":0.003,"golge_m":45,"islak":0,"kisi_k":1.0}, …}   yedi satır, §4 tablosu (sabah, gunduz, gunduz_duman, ikindi, aksam, gece, firtina); renkler doğrusal
dunya_*.json   {"png":"dunya_31o.png","x":[-32,32],"z":[-96,20],"y0":0,"px_m":0.5}
               piksel sütunu 0 = en küçük x, satırı 0 = en küçük z; u = (x − x0)/(x1 − x0), v = (z − z0)/(z1 − z0), yükseklik = y − y0
taslar/*.json  {"tas":[{"kose":[[x,y],…4-6],"katman":0,"palet":0,"ton":0.5,"uv":[du,dv]}]}
```
Yer tutucu ağla başlayan P6, teslim gelince yalnız dosyayı değiştirir; kod değişmez.

---

## 10. (c) İş paketleri

**Birinci dalga:** P1–P5 aynı anda başlar, birbirini beklemez, birbirinin dosyasına dokunmaz. P6 yer tutucu ağlarla aynı gün başlar, teslimler geldikçe gerçek ağa döner. P0 kısa bir hazırlıktır; P1–P5'i durdurmaz.
Bulut paketleri yalnız kendi klasörüne yazar: `devir/ist3d/pN/{arac,cikti,kareler}` ve `devir/ist3d/pN/durum.md`. Dal: her pakete ayrı `wip/ist3d-pN` (gönderme iznini koordinatör görev metninde verir). Var olan oyun dosyasına yalnız P6 dokunur, o da çalışma kopyasında.
Her pakete eklenecek ortak çanta (`devir/ist3d/ortak/`) = **`/root/is/w21/ist/canta/` klasörünün tamamı** (hazır, 1,6 MB; betikleri kendi klasörüne göre çalışır) + bu belgenin **tamamı** + iki hedef kare + `devir/blender/{garaj,sokak,top}` (tasci.py'nin istediği dosyalar). İçindekiler: `ref/` (yazıcı, okuyucu, düzeltilmiş gölgelendirici, `sina`, katman ve palet), `olcu_31o.json`, `olcu_31o_sur.json`, `ev_plan_292.json`, `deneme_sokagi.json`, `etek_31o.json`, `cadde_esya_31o.json`, `kamera.py`, `gurultu.py` (artık kare ve kırpık alır), `kademe/` (`visibility_parent` örneği), `dunya/` (harita formülü ve ölçümü), `once/` (bugünkü görünüş), üç harita (`HS`, `HŞ`, `HA` göndermeleri için).
**`devir/ist3d/` altında 15:46'da konmuş kopya bu düzeltmelerden öncekidir** (ters kabartmalı gölgelendirici, eski ev bütçesi, noktasız çatılar) ve `GOREV_P1…P5.md` paket metinlerini eski hâliyle taşır; koordinatör üçünü de bu belge ve `canta/` ile değiştirmeden paket teslim alınmaz.

**Kapsam tablosu: karede görünen her şeyin tek sahibi** (yerler `cadde_esya_31o.json`, `olcu_31o_sur.json`)

| Öğe | Sahibi |
|---|---|
| Kule yüzü, kule dibindeki kemerli niş ve yuvası, tepe takımı, kule bayrağı ve direği | P2 |
| Kapı gözü, kemer, oda, kanat, eşik (z −4,00…−3,85 ve +0,85…+1,00), geçitteki küçük taşlar, koridor, dış kapı | P3 |
| Evler, içleri, kapı kanadı ve eşik taşı, pencere demiri, saksı, kepenk, is dili, evlere asılı sancak ve direği (bez `ist_kumas`) | P4 |
| Döşeme, kenar bandı, toprak ve etek, ot/çalı/küçük taş, enkaz, araba, küp, çuval, sepet, tahta, bez parçası, yerdeki is, alev ve duman | P5 |
| Dizme, ışık bağlama, `Vfx` yerine P5 parçacığı | P6 |
| **İzinli istisna (mor boyanmaz):** gök, z > 18,5 ve \|x\| > 30 ötesindeki arazi, kişiler ve ellerindeki eşya | – |
Ortak ortam: Python 3.13, `bpy==5.3.1 numpy scipy pillow`; tek dosya ≤8 MB; karelere tam boy bakmadan teslim yok; iki eleştirmenden 8 almadan teslim yok; ölçülmeyen sayı "tahmin" diye yazılır.

### P0 — Taban ve ortak çanta (koordinatör)
- **Girdi:** oyun ağacı, `canta/`.
- **İş:** çantayı `canta/`dan kur. Kamera 1 ve 3'ün gerçek 31o karesinde \|x\| > 30'da ne göründüğünü yaz (sur parçası orada bitiyor; çürütme kareleri v2 şehri olmadan çekildi, bilinmiyor): yapı varsa sahibini kapsam tablosuna ekle. Sekiz kameranın "önce" karelerini 31o'da çek (`tests/_ist/tasima13_kare.gd` kalıbı, kamera listesi §7); iki kareyi deneme sokağında. Çarpışma özetinin tabanını al, `perf_run` ile 31o, 26, 23'ün çizim/üçgenini yaz. Sınama satırlarını (§6) bugünkü ağaçta bir kez koş.
- **Çıktı:** `devir/ist3d/ortak/`, `devir/ist3d/once/*.jpg` (1920 × 1080), `devir/ist3d/once/taban.txt`.
- **Kanıt:** kareler tam boy açılıp bakıldı; taban satırları dosyada.
- **Bağlı:** yok.

### P1 — Malzeme kütüphanesi ve gölgelendirici
- **Girdi:** `katman_palet.json` (24 katmanın adı, ortalama rengi, pürüzü; 47 palet kaydı), `ref/ist3d.gdshader`, hedef kareler.
- **İş:** 24 katmanın her biri için 1024² renk (sRGB, ışıksız) ve 1024² eğim-pürüz-kuytu; 2,0 m'de dikişsiz; **derzsiz tek yüz**; ortalama rengi tablodan ≤%5 sapar. Ayrıca `ist_ince` (0,5 m), `ist_makro` (16 m), `ist_palet` (128 × 1). Renk ile kabartma aynı yükseklik alanından çıkar. Katmanları 4 × 6 sayfaya diz (sol üst 0, satır satır). Gölgelendiricinin gövdesini iyileştir: ıslaklık, kir/nem karışımı, yakında ince katman, uzakta titremeyi önleme; **ad, kanal ve birim değişmez**; teğet işareti, katman 31 dalı ve `pay` formülü (§4) aynen kalır. `ist_kumas` ve `ist_temas` türlerini aynı koddan çıkar. Yöntem: numpy ve gerekirse Blender pişirme (eldeki örnekler `devir/blender/kut/`). Hazır fotoğraf kütüphanesi kullanılmaz.
- **Çıktı:** `p1/cikti/{ist_renk,ist_nrk}.png` (4096 × 6144; tek dosya sınırı için gerekirse katman başına ayrı PNG + dizme betiği), `ist_ince.png`, `ist_makro.png`, `ist_palet.png`, `ist3d.gdshader` + iki tür, `olcum.txt`.
- **Kanıt:** (1) bütün katmanlar için sakinlik ölçümü §3.4 sınırlarında; (2) 3 × 3 döşenmiş karede dikiş görünmez; (3) her katmanın pahlı bir taş/tahta/kumaş örneğinde 0,5 m ve 3 m'den tam boy karesi, gündüz ve gece; (4) `sina.gd` iki koşuda da (`--sikisik` ile ve olmadan) `SINA GECTI`; `ist_kumas` ve `ist_temas` aynı ağla çiziliyor; (5) iki eleştirmen: "hedef taşla aynı dünyadan mı" ≥8.
- **Bağlı:** ortak çanta. **Teslim sırası:** önce 0, 5, 7, 8, 10 (örnek kare bunlarla kurulur), sonra kalanı.

### P2 — Sur yüzü ailesi ve kapı kulelerinin şehir yanı
- **Girdi:** §9; `olcu_31o_sur.json`; `tasci.py`.
- **İş A, yeniden kullanılan modüller:** `sur_yuz25_{a,b,c,d}` sağlam, `_o1` onarım yamalı, `_i1` is yalamış; `sur_yari25_{a,b}`; `sur_kaide125_{a,b}` + yarım (zemin altına 0,30 etek); `sur_tepe075_{a,b}` + yarım; `sur_silme025`; `sur_kose05_{a,b}`; `sur_dis_{a..e}` (d, e kırık) 1,0 × 0,6 × 0,45; `sur_kork18_{a,b,c}`; `sur_mazgal_a`. Her biri k0 ve k1; gölge gövdesi modül başına değil **yapı başınadır** (`duvar31_{sag,sol}_g`, `kule31_*_g`, yüzü 5 cm geride, §2.5). Dönem: altta 4 taş sırası, üstte 5 sıra tuğla hatıl; hatıl bütün çeşitlerde aynı yükseklikte; yan sınır taşları ortak.
- **İş B, yerinde:** `kule31_sag`, `kule31_sol` (31o çerçevesi); her biri üç dosya: `_alt` (y ≤6,37; k0, k1), `_ust` (6,37–18,62; yalnız k1), `_tepe` (≥18,62; k0, k1). Dipteki kemerli niş (bugün `sur_kule.gd` `_kemer`, kamera 3'te görünür) gerçek derinlikte; terasta direk ve sancak (bez ayrı parça, `ist_kumas`). Biçim: alt gövde |x| 3,30–17,00, z −4,25, y −0,30…12,12 (döküm 0,12 + 1,25 + 4 × 2,5 + 0,75; hatıllar duvarla aynı kotta; en 0,6 zincir + 5 + 5 + 2,5 + 0,6 zincir); 12,12–12,37 silme, 0,10'luk geri çekilmeyi örter; üst kat |x| 3,40–16,90, z −4,15, y 12,37…18,62 (2 × 2,5 + 1,25; en 0,5 + 12,5 + 0,5), 18,62–19,12 teras kuşağı; alt gövdede kapı ve duvar yanına dönen 0,25'lik yan yüz, üst katta iki yan yüzün tamamı (z −4,15…+5,35; kapı boşluğu z −2,60…−0,40, y 12,15–15,15, 0,5 m derin karanlık yuva); 19,12'de konsollar, korkuluk (0,46 dışarıda, y 19,12–20,32) ve dişler. İki kule birbirinin aynası değildir. Duvar kolu 17,00–30,00 (13,0 = 5 + 5 + 2,5, %4 esnetme), z −4,00: `dizim_duvar31.json` (modül adı, konum, esnetme ≤%7), tepede korkuluk + diş (adım 1,8).
- **İş C, uzak sayfa:** bütün yüz çeşitlerinin üstten pişmiş 512 × 256 gözü (renk ışıksız; eğim, pürüz, kuytu), sayfanın 0–3. satırları, aynı ailenin gözleri yan yana (uzakta karışan komşu aynı renktir); `_k2` ağı katman 31 + UV2 ile (§9.2). Pişirme betiği `sayfa_pisir.py` girdi olarak parça adı ve taş listesi alır; P4 kendi gözlerini aynı biçimde kendi yazar.
- **Dokunma:** kapı gözü P3'ündür: |x| <3,30 (y ≤12,15), |x| <3,40 (12,15 < y ≤13,92). Daha yukarısı, kule korkuluğunun |x| 2,94'e taşan yanı dâhil, P2'nindir.
- **Çıktı:** `p2/cikti/*.i3d`, `uzak_sur_{renk,nrk}.png` (4096 × 1024), `parcalar.json`, `dizim_duvar31.json`, `taslar/`.
- **Kanıt:** (1) yüz modülü k0 ≤2.000, k1 ≤400 üçgen; bir kapı kulesinin şehir yanı (~415 m² [H]) k0 toplamı ≤25.000, k1 toplamı ≤14.000; `_g` ≤400; (2) 4 çeşidin 16 yan yana ikilisinde sınır köşe farkı ≤1 mm ve dikişsiz kare; (3) z taraması −6…+1 cm; (4) k0/k1 yan yana aynı kamerada 16 m'den, taşlar yer değiştirmiyor; (5) 12 m × 12 m duvar + kule köşesi 12 m, 3 m, 0,5 m'den tam boy; (6) sakinlik ölçümü; (7) iki eleştirmen ≥8.
- **Bağlı:** ortak çanta (doku gelene kadar düz renk).

### P3 — Romanos kapı takımı
- **Girdi:** §9; `olcu_31o_sur.json`; `tasci.py`. Çerçeve 31o; bütün parçalar yerinde.
- **İş:** kapı gözünün tamamı, |x| ≤3,30 (y 12,15 üstünde ≤3,40), y −0,30…13,92, yüz z −4,00: söve taşları (0,55–0,75), **gerçek kama taşlı yarım daire kemer** (açıklık 5,0; üzengi y 2,22; tepe 4,72; taşlar birbirine değer, üstünde 0,16 tuğla sıra), kemer üstü örgü ve hatıllar kule hatıllarıyla aynı kotta (kaide üstü y 1,37, dönem 2,5), tepede korkuluk ve dişler. İçeride ön kemer yalnız z −4,00…−3,55; ardında **kapı odası** (z −3,55…−0,85): açık kanatlar için iki yanda 0,40 derin yuva, basık tonoz (üzengi 4,62, sehim 0,9); sonra z −0,85…+1,00 ikinci kemer. Eşik taşı, tekerlek izi, mil yuvaları, sürgü deliği. İki kanat, **çarpışmalarıyla aynı yerde** (|x| 2,36–2,86; y 0,12–4,52; z −3,42…−0,91): 0,27 tahta, dövme kuşak, iri çivi, halka. Kapı ardı koridoru: iç yüzler x ±2,50, z 1,00–16,00, tepe 9,22; sonunda dış surun kapısı (|x| ≤3,70, z 16,00…18,50 = 2,5 m kalın, y 0–8,62, açıklık 5,0 × 4,6; iç yan yüzler, tavan ve zemin dâhil; bugün üstünde korkuluk yoktur, |x| <2,5'te eklenmez [K /çürütme]), sade. Eşik taşları z −4,00…−3,85 ve +0,85…+1,00 (döşeme bu iki çizgide biter, P5) ve geçitteki küçük taşlar da bu paketindir.
- **Sınır:** oyuncunun geçtiği hacme (|x| <2,50; y 0,12–2,20) hiçbir ağ köşesi giremez; kemer ancak 2,22'den sonra daralır.
- **Çıktı:** `kapi_romanos_{yuz,oda,kanat_sol,kanat_sag,koridor_on,koridor_arka,dis}` için `_k0`, `_k1`, `_g` `.i3d`, `parcalar.json`. Kanat başlangıcı menteşe çizgisindedir (§9.1 istisnası); iki poz `parcalar.json` → `pozlar`.
- **Kanıt:** (1) kapı takımı (yüz, oda, iki kanat) k0 ≤22.000, k1 ≤4.500; koridor ve dış kapıyla birlikte k0 ≤45.000, k1 ≤14.000 (koridorun iki yüzü 276 m²'dir: y ≤3,75 tam k0, üstü k1 yoğunluğu [H]); (2) hacim sınaması 0 köşe; kapı boşluğundan taşma 0; (3) kanat yuvasına girer, örgüyle kesişme 0; (4) kamera 2 ve 8'in tam boy karesi, gündüz ve gece (kapı odasında tek meşale); (5) kemer taşları arasında ışık sızmaz; (6) iki eleştirmen ≥8: "kapı taşıyor mu, kutu mu".
- **Bağlı:** ortak çanta. P2 ile ortak sınır: |x| = 3,30 (üstte 3,40); P3'ün örgüsü kule yan yüzünün 2 cm içine girer, kule örgüsü kapı gözüne girmez.

### P4 — Ev üreteci: yanık cadde evleri ve deneme sokağı
- **Girdi:** §2.4, §9; `olcu_31o.json` (`evler`), `ev_plan_292.json`, `deneme_sokagi.json`.
- **İş A:** tek üreteç `ev_uret.py`: girdi bir plan sözlüğü (L, D, H, gf, bicim (0–4, anlamı §2.4), cati, over, kepenk, baca, sundurma, merdiven, renkler) + hâl (sağlam, isli, yanık, çökük); çıktı k0, k1, k2, `_g`. Duvar yüzü **taş taş ya da sıva altından taş çıkan** örgü; neresi tek tek taş, neresi değil §2.4'te yazılıdır (hepsi taş taş yapılırsa bütçe üç kat aşılır). Beş biçim × 3 çeşit 5,0 × 2,5 örgü modülü hem k0'ı döşer hem uzak sayfanın 4–7. satırlarına pişer; k1 duvarı o gözden okur; pencere yuvası 0,16–0,25; söve, denizlik, kepenk gerçek; çıkmada kiriş uçları ve payanda; saçakta alt-üst kiremit; köşede zincir. Renk paletten, sıra numarası planın rengine en yakın kayıt.
- **İş B, yanık cadde:** 1, 2, 3, 9, 10, 11, 12 numaralı evler (§7). Isli: çatılı, pencere üstünde is dili. Yanık: çatı yok, duvar başı düzensiz kırık, kömürleşmiş kiriş uçları, içi görünür (karanlık oda, düşmüş döşeme), pencerelerden köz ışığı için boş yer. Çökük: 2,744 m'ye kadar yıkık örgü kesiti (iki yüz + moloz çekirdek), dişler çarpışma üstünden ≤0,5 m taşar. Kırık kapı kanadı eşikte. Kapı, pencere, demir, saksı ve sancak bugünkü yerlerinde (`cadde_esya_31o.json`, `ev01…ev12`); sancak bezi ayrı parça `ev31_sancak_{kirmizi,yesil}` (`ist_kumas`) + dizim. Kamera 4, ev 10'un kapısını (z −16,21) ve üstündeki demirli açıklığı (z −16,10; y 1,9) görür: söve, demir ve sıva tam orada en ayrıntılı hâlinde olur. Dört yüz de yapılır (evle sur arasındaki 1,4 m'lik aralık ve yan aralıklar görünür).
- **İş C, deneme sokağı:** 10 sağlam ev, planlarına birebir (pencere, kapı, çıkma, tente yerleri `HŞ §2.2` tablosu: pencere merkezi y 4,35 / 7,05 / tek katta 1,9; kapı 1,1 × 1,9 + kemer; tezgâh üstü 1,0; tente ve sundurma üstü 2,2). Bitişik uçta yan düzlemden (x = ±L/2) dışarı **hiçbir şey** taşmaz.
- **Çıktı:** `ev31_{01,02,03,09,10,11,12}_k*.i3d` + `_g`, `dizim_ev31.json`, `uzak_ev_{renk,nrk}.png` (4096 × 1024), `ev_<v>_<tip>_k*.i3d` (on ev), `ev_uret.py`, `parcalar.json` (plan md5'i dâhil).
- **Kanıt:** (1) k0 ≤16.000, sağlam on evin ortalaması ≤9.000; k1 ≤1.600 (yanık) / 900; k2 ≤160 / 120; **(1b) k0 ve k1 aynı kamerada yan yana 25 m'den, k1 ve k2 110 m'den, iki ev için: taş sırası, renk ve parlaklık yerinde kalır** (altı karede k1 ev hiç görünmez, bu yüzden burada ayrıca puanlanır); (2) ağ, çarpışma kutusunun dışına ≤0,15 (saçak ve çıkma payı hariç); (3) köşe ışığı denetimi: rastgele 200 noktada pişen değer − ışın değeri ort. ≤0,02, p95 ≤0,06; (4) kamera 4 ve 5'in eşdeğeri, deneme sokağı göz hizası ve çatıdan, tam boy; (5) havada/iç içe 0; (6) iki eleştirmen ≥8.
- **Bağlı:** ortak çanta. Zemin, moloz ve sokak eşyası P5'in.

### P5 — Cadde zemini, enkaz ve ışık verisi
- **Girdi:** §4, §9; `olcu_31o.json` (`carpisma_fallen` kutuları), `olcu_31o_sur.json`; duman puf'ları `devir/blender/top/duman.py`.
- **İş A, zemin:** `yol_doseme25_{a,b,c,d}` + `_kr1` kırık, `yol_kenar075_{a,b,c}`. Cadde x ±4,50, z +16…−34 (kapı içinden dış kapıya kadar): caddede ortada üç sıra döşeme (x −3,75…3,75), iki yanda 0,75 kenar bandı (oluk, bordür, evle birleşen kir, ot, küçük moloz); kapı ve koridorda (x ±2,50) iki sıra, kenar bandı yok; dış kapının içindeki zemin (z 16,00–18,50) P3'ün. Plaka 0,45–0,90, sırtı hafif bombeli, tekerlek izi iki hat. Üst yüz çarpışma üstünden +0 … +0,01 (cadde y 0,01; kapı içi 0,10; koridor 0,00; geçişler eşik taşında), derz −0,03. `dizim_yol31.json`. Yan aralıkların zemini: `yol_toprak25`. **Sur dibi eteği yeniden yapılır:** `yol_etek31` (yerinde), `canta/etek_31o.json`'daki 408 çarpışma üçgeninin üstüne oturan yeni görünür toprak (−3…+1 cm), ev taban dikdörtgenlerinde kesik (bugünkü etek ev 1 ve 9'un içine ~0,6 m giriyor ve içleri görünür); üstünde ot, çalı ve küçük taş (`esya_ot_*`, `esya_cali_*`, `esya_tas_*`; düz levha ot yok). Eski etek ağı gizlenir, çarpışması kalır.
- **İş B, enkaz:** z > −34'teki yedi yan aralığın moloz yığını (en 0,9, y ≤1,1; görünmez sınır kutuları aynı kalır), çökük ev 12'nin önündeki yığın (kutu 4,527 × 0,6 × 1,0), dört küçük yığın (1,4 × 0,5 × 1,0), devrik araba (1,6 × 1,2 × 2,6; (−3,00; 0,6; −22,05), 8,6°), kırık küpler, düşmüş kirişler, çuval, sepet, saçılmış bez ve tahta (`cadde_esya_31o.json` `cadde` kayıtları, z > −34; aynı yer ve dönüş, `dizim_esya31.json`). Her yığın kendi çarpışma kutusunu doldurur, ondan ≤0,15 taşar. Yığın = ayrı ayrı görünen taş, tuğla, kiremit parçası ve kiriş; dibi toprağa gömülü.
- **İş C, duman, alev ve is:** bugünkü balon duman, damla biçimli alev, evin önündeki siyah yuvarlak ve yerdeki on köşeli siyah daireler yerine puf dokusu (2 çeşit, 512²) ve alev dokusu (8 karelik, 512²) + parçacık ayar tablosu; is dilleri `ist_temas` şeridi.
- **İş D, ışık verisi:** `gun.json` (§4 tablosu, §9.7 biçimi, 31o satırı kalibre edilmiş) ve `dunya_31o.png` + `.json`: x −32…32, z −96…+20, 0,5 m/px (128 × 232), RGBA8. Kutulardan numpy ışınıyla, Blender'sız; çalışan başlangıç kodu `canta/dunya/dunya_harita.py` (A ve G; R ve B eklenir). Aynı betik başka bölge için de çalışır. Kanallar (§4):
  - **R**: y 0,02'de yukarı bakan yüzün gök payı. **B**: güneş gören zemin payı, 3 m yumuşak.
  - **A, G**: her açık piksel için en yakın yapının yüzünden dışarı bakan yön n alınır; **o yapı (sur + kapı + kuleler tek yapı; her ev ayrı) yok sayılır**; n yönlü dik yüzün gök payı y 0,3 · 2 · 4 · 6 · 8 · 10 · 12 · 16'da ölçülür (÷0,5). A = y 0,3'teki pay; G = `A + (1−A)·t²` eğrisini y ≤14 ölçümlerine en az kareyle oturtan yükseklik (0,5–32 m, ÷32).
  - Yapının içinde kalan pikseller en yakın açık pikselin değerini alır (yüze 2 cm'den yakın piksel de dolu sayılır; gölgelendirici yüzden 0,15 m öne bakar, doğrusal süzer; doldurulmazsa duvar yanlış yapının değerini okur).
- **Çıktı:** `yol_*`, `enkaz_*`, `esya_*`, `puf_*.png`, `alev.png`, `duman.json`, `gun.json`, `dunya_31o.*`, `dizim_yol31.json`, `dizim_esya31.json`, `parcalar.json`.
- **Kanıt:** (1) döşeme k0 ≤2.000, k1 ≤330; (2) y taraması −3…+1 cm; (3) enkazda havada parça 0; (4) dünya haritasının dört kanalının gri görüntüsü; haritadan **gölgelendiricinin okuduğu gibi** (0,15 m öne, doğrusal süzme) okunan payın gerçek ışınla farkı `dunya_harita.py`'nin 25 noktasında ort. ≤0,03, en çok ≤0,12 (bugün 0,022 / 0,100); (5) 1,7 m göz boyundan 12 m'lik döşeme, kenar bandı 1 m'den, moloz 2 m'den tam boy; (6) aynı sahne `gunduz+duman`, `aksam`, `gece`; (7) iki eleştirmen ≥8.
- **Bağlı:** ortak çanta. Bitki için P9'un (`devir/ist3d/GOREV_P9.md`) otu hazır olursa o kullanılır; ayrı ot dili üretilmez.

### P6 — Yükleyici, birleştirme ve kanıt (oyun kopyasında)
- **Girdi:** P1–P5'in `cikti/` klasörleri; §4–§7; oyun kaynağının ayrı çalışma kopyası.
- **İş:** `.i3d` → `.res` çevirici; `ist3d.gd`, `ist3d_gun.gd`; `liste.json`. Yalnız bu paket var olan dosyalara dokunur: `fallen_city.gd` (`_house`, `_ground`, `_street_clutter` görünen kısmı atlar, çarpışma ve rastgele sayı sırası aynı akar), `surlar.gd`, `surlar_kapi.gd`, `sur_kule.gd`, `surlar_ayrinti.gd`, `sur_oturtma_ag.gd`, `sur_oyun_parca.gd` (KapiKanat) — hepsinde yalnız 31o kesiminin **çizimi** susar, çarpışma ve rastgele sıra aynı akar (`carp_only` tek başına yetmez, §6) —, `chapter31o.gd` (GUN satırı). Dilim ve kademe düzeni §2.5; `visibility_parent` kalıbı `canta/kademe/a.gd`; `_g` düğümleri bu zincirin dışındadır (§2.5). Uzak sayfa: P2 ve P4'ün yarım sayfalarını alt alta koyup `uzak_renk.png`, `uzak_nrk.png` yapar. Eski etek, ot ve sur dibi taşı gizlenir (yenisi P5'te).
  Kapsam sınaması `IST3DKAPSAM`: kit dışındaki her görünen ağ mor çizilir; altı karede §10 kapsam tablosundaki izinli istisna dışında mor piksel **0** olmalı.
- **Çıktı:** yama (`p6/ist3d.patch`), `assets/ist3d/`, `tests/_ist/ist3d_{carp,yuz,kapsam,kare}.tscn`, sekiz "sonra" karesi, ikişer `aksam`/`gece`, `olcum.txt`.
- **Kanıt:** §11'in 1–8 maddeleri, satır satır.
- **Bağlı:** başlamak için hiçbiri (yer tutucu ağ: `ref/hazirla.py`); bitirmek için P0–P5.

### P7 — Caddenin kalanı (dalga 1b; örnek onaylanınca)
- **İş:** 4–8 ve 13–15 numaralı evler (P4 üreteciyle), kilise (cephe (−4,5; 0; −40), gövde 10 × 8 × 12 + kubbe, kapısı açık), saray cephesi ((4,5; 0; −64), 9 × 11 × 15, kemerli, devrik sütunlu revak; bölümün tırmanma çıkıntısı `chapter31o.gd:451` aynı yerde), cadde sonu ve z −34…−94 zemini, dünya haritası aynı. **Oynanan yanık ev** (`chapter31o.gd:28-36, 419-480`): x 4,5–11,5, z −80,6…−72,2, oda tabanı y 3,40, üst duvar 3 m, ön duvarda delik ve pencere (z −77,6), içeri uzanan iki kiriş (3,2; 4,42; −69,6) → (5,6; 3,48; −74,6); bugün tamamı `Props.box`. Oyuncu içine girer, yani iç yüzleri k0'dır; çarpışma kutuları, çıkıntı ve kiriş yürüyüşü aynı kalır. **Bölüm 26'nın farkları:** zemini 70 × 52 m (z −94…−42) ve ardında `_skyline` (140 ilkel ev, 14 duman sütunu, Ayasofya maketi); üçü de yenilenmeden `cadde` 26'da açılmaz.
- **Dosyalar:** `devir/ist3d/p7/`. **Kanıt:** P4 ve P5 ile aynı + 26 ve 31o'nun otomatik koşusu, IST3DKAPSAM bütün cadde boyunca 10 m'de bir. **Bağlı:** P4, P5, P6, sahibinin onayı.

Sonraki dalgaların paketleri aynı kalıptadır: Y2a kara suru kalan modüller + dış sur, Y2b dokuz kapı ve kuleler, Y2c hendek + gedik + sur eşyası, Y3a evler 1–150, Y3b evler 151–292 + ByzCity, Y3c v2 zemini (bükülen modül) + çarşı eşyası, Y4 deniz (Haliç atölyesinin çıktısı), Y5 Galata, Y6 eski dünya, Y7 ordugâh, Y8 anıtlar. Metinleri örnek onaylandıktan sonra, örnekten çıkan düzeltmelerle yazılır.

---

## 11. (d) Kabul ölçütü

**Örnek bölge ancak hepsi birden sağlanırsa geçer; ortalama alınmaz.**
1. **İki bağımsız kör eleştirmen** (Opus 5.6, üretimde görev almamış; yalnız tam boy kareler ve hedef iki kare, kod ve açıklama yok): altı karenin **her birinde ikisi de ≥8/10**. Sorular: taşlar hedefle aynı dünyadan mı; kutu ya da ilkel biçim var mı; havada ya da iç içe duran var mı; tekrar seçiliyor mu; gürültü var mı; kişi ile duvar aynı ışıkta mı; oyunda mı, malzeme denemesinde mi hissediliyor. 7'nin altında tek not turu düşürür.
2. Kutu/ilkel, havada, iç içe: **0** (`havada_denetim`, `birlik_denetim` ve gözle).
3. `IST3DKAPSAM` altı karede 0 (istisna yalnız §10 kapsam tablosunun son satırı); `IST3D EKSIK` satırı yok.
4. Çarpışma özeti açık = kapalı; §6'daki altı eski satır aynen; `IST3DYUZ` sınır içinde. Denetim gevşetilmez, istisna listesi eklenmez.
5. Sakinlik §3.4 sınırlarında (kamera 3 ve 4'ten kırpık).
6. Başarım: 31o'da çizim bugünkünden çok değil, üçgen artışı ≤0,4 M; ana iş parçacığında tek iş ≤6 ms. **Gerçek ekran kartında** kare süresi bugünkünün ≤1,15 katı; ölçülemezse "ölçülmedi" diye yazılır ve bayrak açılmaz.
7. Aynı dosyalarla `aksam` ve `gece` kareleri de ≥8.
8. 31o ve 26'nın otomatik koşusu geçer; yüzler ve karakter dokuları bayt bayt aynı.
9. Sahibi altı önce/sonra çiftini ve deneme sokağını gördü ve **kendisi** onayladı. Eleştirmen notu onay yerine geçmez.

Dürüstlük: sahibine "malzemesi yeni, biçimi eski" parça **yeni diye gösterilmez**. Karede eski kalan bir şey varsa kare gönderilmez.

---

## 12. Bilinmeyenler ve tuzaklar

- Gerçek ekran kartında kare süresi ölçülmedi. Doku dizisinin içe aktarılması 128² katmanla sınandı (boy hesapla birebir: 262.884 bayt); 1024² katmanla denenmedi.
- `pay` formülü (§4) nokta nokta ölçüldü, ama tam sahnede kare olarak görülmedi. En zayıf yeri, 1,2 m önünde ev duran sur yüzünün orta yüksekliği (y 6: gerçek 0,14, formül 0,24). P6'nın ilk karesi bunu sınar; olmazsa dünya haritasına yükseklik katmanı eklenir, köşe verisi değişmez.
- Döşemeyi sokağa bükme denenmedi; örnek cadde düz olduğundan örneği durdurmaz. İlk dönemeçli v2 sokağında sınanır.
- Uzak sayfanın okunması sınandı (`sina.gd` UZAK satırı); **görünüşü denenmedi**: evin k1 duvarı buna dayanır (P2 iş C, P4 kanıt 1b). Tutmazsa k1 ev bütçesi ~3.500 üçgene çıkar ve ev paketi ~15 MB büyür; tavan aşılır, karar koordinatöründür. `world1453.gd:512` uzakta ShaderMaterial'ı atar.
- Kapı odası tonozu çarpışma tavanından (4,72) yukarı çıkar: görünen yüz çarpışmanın gerisindedir, oyuncu yetişemez. Kural ihlali değildir; `IST3DYUZ` bu bölgeyi "geride" sayar, dışarı taşma sayılmaz.
- Kulenin çarpışması iki parçadır: alt gövde z −4,25, üst kat z −4,15 (0,10 geri). Silme bu farkı örter; bu ölçü haritalarda yoktu, dökümden çıktı.
- 31o'da |x| ≥5'te sur dibi eteğinin çarpışması evlerin içine giriyor; çarpışma aynı kalır, görünen toprak ev kenarında kesilir (P5). Ev k0 ağı yere kadar iner.
- Yanık ve çökük evlerin çarpışması dolu kutudur: içleri görünür ama girilemez. Kırık duvar ağzı çarpışmanın 0,15'inden dışarı taşmaz; içeri doğru serbesttir.
- Bitki (P9) ve deniz/gök (P8) paketleri bu belgeden sonra açıldı ve kendi gölgelendiricileri var. "Tek gölgelendirici, tek kütüphane" kuralının iki istisnasıdır; ama **ışığı aynı `gun.json`'dan ve aynı `ist_dunya`'dan almak zorundadır**, yoksa ağaç akşam ve gece duvardan ayrı düşer. Görev metinlerinde bu şart bugün yazılı değildir [K /çürütme].
- Oda modelleri (443 MB) ile kitin aynı pakete girme sırası sahibinin kararıdır (§13).

## 13. Sahibine sorulacaklar
1. Örnek yer olarak 31o'daki yanık cadde ve yanında sağlam evli deneme sokağı uygun mu?
2. Görsel hedef `hedef_on_tas.jpg` (yumuşak kenarlı, sakin, animasyon filmi dili) mi kalsın, daha gerçekçi mi olsun?
3. Hangi bilgisayarda hız ölçelim; en zayıf desteklenecek ekran kartı ne?
4. Paket 2 GB'a yaklaşıyor: yeni şehirle birlikte kullanılmayan eski ev modellerini silmemize ve odaların başka sürümde gelmesine izin var mı?
5. macOS paketi iki doku biçimi taşıyor; tek biçime inersek yalnız kitin dokularından ~50 MB kazanılır (oda dokularının payı ölçülmedi). Eski Intel Mac'ler desteklensin mi?
6. Romanos kapısının ardında açık dünyada ev yok (30 m içinde 0). Tarihe uygun birkaç ev eklemek yerleşim ve çarpışma değişikliğidir; ister misin?

## 14. Kanıt dosyaları
`/root/is/w21/ist/dene_hakem/`: `olcu_31o.json`, `olcu_31o_sur.json` (oyundan ölçü dökümü) · `ev_plan_292.json`, `deneme_sokagi.json` · `uyarli.py`, `dortlu.py` (köşe ışığı hatası) · `gurultu.py` (sakinlik) · `kamera.py`, `dok/dok5.gd` (kamera sınaması) · `hlod/` (kademe geçişi) · `ref/` (**eski**; yerine `canta/ref/`).
`/root/is/w21/ist/dene_curutme/`: `ref0/` (ters kabartmanın kanıtı, `kubbe2`) · `icea/` (doku dizisi içe aktarma; `golge.gd` gölge gövdesi) · `tur/` (kumaş ve temas türleri) · `isik/` (dünya haritası ölçümü) · `dok/` (oyun dökümü ve kareler) · `SARTNAME_once.md` (düzeltmeden önceki belge).
`/root/is/w21/ist/canta/`: paketlere giden dosyaların tek geçerli hâli.

---

## ÇÜRÜTÜCÜ DÜZELTMELERİ (22 Aralık, bağımsız tur)

Düzeltmeden önceki belge: `dene_curutme/SARTNAME_once.md`. Aşağıdakilerin hepsi metne işlendi.

| # | Ne yanlıştı | Kanıt | Düzeltme (yeri) |
|---|---|---|---|
| 1 | Örnek gölgelendirici bütün kabartmayı **ters** çiziyordu; "0,71 / 0,29 sınandı" kanıtı geçersizdi (kubbe karenin köşesindeydi) | [Ö] `ref0/kubbe2.gd`: 0/6 → işaretle 6/6, dört duruşta | işaret eklendi, sınama `sina.gd`'ye girdi (§9.5, §3.5, `canta/ref`) |
| 2 | Işık formülü duvarın kendi gölgesini iki kez sayıyordu | [Ö] 30 nokta: ort. hata 0,105, en çok 0,297 | A kanalı, yeni G ve t² eğrisi: 0,017 / 0,101; öne bakış 1,5 → 0,15 m, doku hâlinde 0,022 / 0,100 (§4, P5 İş D, gölgelendirici) |
| 3 | Gölge gövdesi yüzün 2 cm gerisinde, derz 5 cm: bütün derzler simsiyah gölgeleniyordu. "k1 görünmezken gölge atar" aynı düğümle olamaz | [Ö] `icea/golge.gd`: gövde derzin 3 cm önünde %33 sahte gölge, 1 cm önünde %0 | `_g` ayrı düğüm, 5 cm geride (§2.5, §4, P2, P6) |
| 4 | Ev bütçesi kendi biçim diliyle çelişiyordu: ortalama 141 m² duvar, ~200 üç/m² taş, 4.500 üçgen | [Ö] plan dökümü, [H] | nerede taş geometridir yazıldı; k0 ort. ≤9.000, en çok 16.000; k1 duvarı uzak sayfadan (§2.4, P4) |
| 5 | Kule (25.000 / 4.500) ve kapı (16.000 / 2.800) bütçesi istenen yoğunluğa yetmiyordu | [H] iç kule 766 m² × 30 = 23.000; koridor yüzü tek başına 276 m² | yoğunluk sınırı + yeni toplamlar (§2.2, P2, P3) |
| 6 | Uzaklık kutu merkezinden ölçüldüğü için yerinde duran büyük parça 5 m'den bile k1 kalırdı | [H] kule merkezi 16,7 m | parça bölme ve "11 m + yarı köşegen" (§2.5) |
| 7 | Uzak sayfanın gölgelendiricide ve yazıcıda yeri yoktu; ev için de göz ayrılmamıştı | [K] | `uzak_renk/uzak_nrk`, katman 31, göz formülü, 4096 × 2048; okuması [Ö] sınandı (§3.1, §9.2, P2, P4) |
| 8 | `ev_plan_292.json`'da 212 çatı gövdesinin noktaları yoktu; `bicim` numaralarının anlamı yazılı değildi | [Ö] yeni döküm, uyuşmazlık 0 | `canta/ev_plan_292.json`, §2.4 |
| 9 | Çanta kendi başına çalışmıyordu (sabit yollar, eksik dosyalar, haritalara gönderme) | [K] | `canta/` hazırlandı ve temiz klasörde koşuldu (§10) |
| 10 | Altı karede görünen pek çok şeyin sahibi yoktu (sancak, kule nişi ve bayrağı, ot, çuval, sepet, demir, saksı, alev, geçit taşı): IST3DKAPSAM hiçbir zaman 0 olamazdı | [Ö] 527 kayıt, kareler `canta/once` | kapsam tablosu ve izinli istisna (§10, §11.3) |
| 11 | Sur dibi eteği "eski biçime yeni malzeme" alıyordu: §11'in dürüstlük kuralına aykırı; P5 ile de çakışıyordu | [K][Ö] etek ev 1 ve 9'un içine giriyor | yeni `yol_etek31`, P5'in (P5, P6) |
| 12 | Dalga 1b oynanan yanık evi ve bölüm 26'nın `_skyline`'ını unutuyordu | [K] `chapter31o.gd:419`, `fallen_city.gd:59, 360`, `chapter26.gd:1948, 3251` | §6, §8, P7 |
| 13 | P6'nın dosya listesi eksikti; `carp_only` yalnız iki yeri susturur | [K] `surlar.gd:202, 796` | §6, P6 |
| 14 | Oyunda dosya md5'i bakmak dışa aktarmada çalışmaz ve ≤6 ms'e sığmaz | [K][H] | oyunda varlık + plan md5'i, md5 yalnız CI'da (§6) |
| 15 | Kamera 1 yükü yanlış sayılmıştı: duvar 27 m'de (k1), 25 m içinde 4 değil 7 ev var | [H] ölçülmüş yerlerden uzaklık | §5: ~210 bin beklenen, ≤220 bin sınır |
| 16 | Paketler arası JSON biçimi tanımsızdı; P2/P5'in çıktısını P6 okuyamazdı | – | §9.7 |
| 17 | `_k1` hem kademe hem "kırık" demekti | – | `_kr1` (§9.3, P5) |
| 18 | Küçükler: dış kapı kalınlığı ve korkuluğu, eşik sahibi, P2/P3 sınırının üst ucu, eski modellerin silinme sürümü, kanat başlangıcı, `TextureLayered` ve `fix_alpha_border` tuzakları | [K][Ö] | ilgili bölümler |

**Doğru çıkanlar (sınandı):** CUSTOM0'ın yalnız x kanalı geçtiği ve tek float çözümü (tek ağ, MultiMesh, sıkıştırılmış); §6'daki işlev satırları; kapı, kule, sur ve koridor ölçüleri; çarpışmanın görünen ağdan ayrı olduğu; kameraların oynanan caddede olduğu; gündüz ve gece ışığının şehir yüzüne vurduğu, akşam yalnız sıyırdığı; BOLUNEN gerekçesi; doku dizisinin BC1/BC3 içe aktarılması ve boyu; ev2, ev3 ve g/sur'un bugün kapalı olduğu.

**Sınanmayanlar:** gerçek ekran kartında süre; tam sahne karesi; k1 evin görünüşü; §6'daki altı eski sınama satırı (P0 koşacak); 31o'da |x| > 30'da karede ne kaldığı.

# G33c durum: BİTTİ (görsel kapı GEÇMEDİ; YUZTASMA ve YUZTEST üçgen sınırı KALDI — rapor.md)

Dal `wip/agiz33c` (taban `wip/agiz33b` edfabb7f). Görev: konuşan ağız 3. tur — ağız GEOMETRİSİ (dudak kalınlığı, köşe,
diş yayı, dudak halkası).

## Faz 0: TAMAM

- G33b kanıtları okundu (rapor, durum, kare/sonra, inceleme, test). Önce şeritleri = G33b sonu: `kare/once/` (G33b
  `kare/sonra/` kopyası; aynı kırpım).
- **Kaynak bulgusu:** sığ klonda yüzsüz kaynak yok; olcu.json "kaynak" kayıtlarındaki eski sürümler (ör. Fatih "disk" →
  0.99.135) bugünkü modelden FARKLI ve G31'den sonra gövdeye/ele yapılan düzeltmeleri içermiyor. Bu yüzden yüzsüz kaynak
  bütün 156 modelde şimdiki yüzlü GLB'den `tools/yuz/yuzsuz.py` ile geri kuruluyor. yuzsuz.py'de iki hata düzeltildi:
  (1) `[:tri0]` G31'in dudak yolunu bölerken tri0'dan SONRA eklediği deri üçgenlerini de atıyordu (kaynakta kesik
  boyunca delik); artık yalnız ek alanlar (perde/diş/kapak/rulo/dil) atılır. (2) kaynaştırma anahtarında normal vardı;
  G31 alt dudak kopyalarının normali ters çevrildiği için kaynamıyordu (kesik kaynakta kalıyordu).
- **G31 normal hatası (yeni bulgu):** yuz.py yaz_glb ek köşelerin x>0 normalini çeviriyordu; alt dudak kopyaları (deri)
  de ek köşe sayıldığı için alt dudak kenarının normali GERİYE dönüyordu (G33b'nin "turuncu dudak iç yüzü" bulgusunun bir
  kökü). G33c'de yalnız etiketli ek köşeler çevrilir.
- **Ölçü araçları:** `tools/agiz/onizleme.py` (oyun pozlarıyla Python yakın kare: köşe normali aradeğerli ışık, cull
  kapalı gibi arka yüz normali; vizem şeridi; KÖŞE ÖLÇÜSÜ: r/W uç eğrilik yarıçapı / ağız genişliği, uç açısı, köşe
  çevresinde (0,15 W) gri/beyaz/turuncu/diş pikseli), `tools/agiz/kesik_olc.py` (kesik ↔ boyalı dudak: dokudan önden
  ışınla sütun profili; kırmızı alanın ortasına uzaklık / kalınlık, koyu çizgiye uzaklık).
- Önce ölçüleri (G33b GLB'leri, önemli 20 + 3 figüran): `test/kose_once.txt`, `test/kesik_once.txt`.
  Boyalı dudak kırmızısı Tripo dokularının çoğunda deriden ayırt edilemiyor (23 modelin 6'sında bulundu); bulunanlarda
  G33b kesiği kırmızının ortasından 0,11–0,56 kalınlık sapmış (lutfi 0,56, saniye 0,41, halil2 0,34, notaras 0,31).
  Köşe: nihat2 uç açısı 30–35°, köşe çevresinde yabancı renk 33/187 px; halil2 228/210, urban 274/220, huseyin 171/175,
  tolga_kaftan 161/252, saniye 127/113 (diş bandı uçları ve gri iç deri).
- **YUZTEST kısıtı:** `tests/_yuz31/yuz_denetim.gd` (dokunulamaz) üçgen eki ≤ 160 ve IFADE = 9 ister. Göz kapağı
  geometrisi (≈ 100 üçgen) oyunda hiç görünmüyor (`g_deri_yuz.gd KIRPMA=false`, 0.99.138'den beri); ağız bütçesi için
  G33c'de kurulmuyor (`YUZ_KAPAK=1` geri kurar). Dudak halkası pozları (F, m/b/p) IFADE dışında sürülür.

## Faz A: TAMAM

- İki yaklaşım (`tools/yuz/agiz3.py`, ortak ağız içi `ic_kur`: 2 sıralık dudak rulosu, köşede ortak köşelerle kapanan
  cep, diş yayı, alt diş yayı, dil; dudak halkası kemikleri DudakUst/DudakAlt):
  - (i) **şablon** (`yeniden_or(sablon=…)`): dudak bölgesi kaldırılıp kanonik dudak halkasıyla (kesik, dudak ortası,
    dudak sınırı sıraları) örülür, bölge kenarına kulak kırpmayla kaynar; UV adası üçgen başına.
  - (ii) **yerel** (`kesik_yerlestir`): boyalı dudak çizgisi ağa KENAR olarak yerleştirilir (çizginin kestiği üçgenler
    bölünür; çizgi üstündeki köşeler yola girer; dikişte iki UV), kesik 9–10 parçaya yoğunlaşır (köşelerde sık); tutmazsa
    yedek: kesik yolu çizgiye oturtulur.
- Kör karşılaştırma (2 incelemeci, `inceleme/faz_a_puan.txt`, kareler `kare/faz_a/`): yerel 3/5 modelde, şablon 2/5'te
  (birinde şablon tutmamıştı) önde; c ortalaması eşit (≈ 4). **Seçim: yerel (ii)** — şablon YUZTEST üçgen bütçesini
  aşıyor (190–204 > 160), bölge dolgusu bazı ağlarda kapanmıyor; yerel 140–160'ta ve sağlam.
- İnceleme bulguları düzeltildi: F/MBP'de diş dudaktan görünüyordu (üst diş daha içte, kesici ucu yukarıda; agiz_f /
  agiz_m pozları geriye itmiyor; YUZTASMA vz_F / vz_KAPALI pozları artık dudak halkasıyla denetleniyor); O/U yuvarlak
  (dudak ortaları öne VE üst yukarı / alt aşağı); üst diş 9 sütun, dişler arası koyu ve kesici uçları dalgalı; Fatih'te
  açıklığa sarkan deri dikeni (kesiğe çok yakın ama kesikte olmayan köşe yarım çene alıyordu: artık çevre üçgenlerinin
  yanına göre tam alt ya da üst).

## Faz A2: TAMAM

Görevin EK'i: "üçgen eki ≤ 160" kalite kapısı değil, G31 tasarım sınırı. Bütçe 600 (araç `UCGEN_EN`) ile yeniden tartım.

- **Şablon (i) yeniden yapıldı** (`agiz3.yeniden_or` + `dudak_bicim`, `yuz.py`): kesik 17 sütun (köşelerde sık), her
  dudakta 3 sıra (kalınlığın 0,3 / 0,66 / 1,0'ı; kalınlık boyalı kırmızıdan ya da üst 0,11 / alt 0,14 ipd, üst ≤ 0,28 ×
  burun–ağız). Sıralar öne bombelenir (0,03 ipd · sin(π f^0,7); kesik iki dolgun dudağın arasındaki kıvrımda),
  normaller bombeli yüzeyden kurulur, dudak boyası köşe renginde (ten × (0,80, 0,52, 0,50); doku teninden uzak renk —
  bıyık, ak kıl — boyanmaz; boyalı kırmızısı olan dokuda × 0,35).
- **Bölge inceltme** (`bolge_incelt`): bölgeye giren, bandın 1,8 katından öteye uzanan ya da 0,24 ipd'den uzun kenarlı
  üçgenler (ve bölgeyle kenar paylaşan uzun üçgenler) önce en uzun kenarından bölünür; bant içindeki sınır köşeleri de
  bölgeye alınır. Yoksa bölge burun deliğine / bıyığa dek uzanıyor, kulak kırpma dolgusu burnu düzleştiriyordu (hikmet:
  köşeli burun, kara çentik) ya da kavisli yüzeyin önüne kanat açıyordu (fatih).
- **UV**: ada dışı doğrusal uzatma adanın UV kutusunda kırpılır (fatih: atlas kenarında u > 1 sarıyordu).
- **Ortak ağız içi** (iki yöntemde aynı, `ic_kur`): rulo 3 sıra ve görünür kalınlıkta, sütun başına dokudaki dudak rengi ×
  boya (≤ hedef); üst diş yayı 11 sütun × 3 sıra (gölge / orta / kesici ucu, ayrım 0,72, kirli beyaz 212,202,182, uç
  kesiğin 0,095 ipd altı), alt diş yayı çene profiliyle.
- **Çene yan profili** `cene_profil` = (1 − |u|³)^0,6: eski (1 − |u|^2,6)^(1/2,6) süper-elipsi köşenin hemen yanında payı
  0,58'e çıkarıp açıklığı dik kenarlı kutu yapıyordu; (1 − u²)^0,62 dar ağızda (giustiniani2) alt kenarı V yapıyordu.
- **Pozlar** (`sayfa.py POZ` = `g_deri_yuz.gd POZ`): agiz_o köşe −0,26 z, dudak ortaları 0,15 öne, üst +0,04 / alt −0,03
  (O/U yuvarlak, büzülüp öne); agiz_f alt dudak geri-yukarı (−0,05, 0,04), üst dudak +0,05 (üst diş ucu alt dudakta).
- **Yerel (ii)**: kesik en az 16 parça (`YEREL_PARCA`), aynı ağız içi.
- **Kör karşılaştırma 1** (`inceleme/faz_a2_puan.txt`, `kare/faz_a2/kor_sablon_yerel.jpg`): şablon 3/4 modelde önde
  (hikmet, tolga2, giustiniani2); nihat2'de yerel önde (şablonda çene dolgusu UV hatası — düzeltildi).
- **SEÇİM: MELEZ** — şablon (i); dolgu bir kez büyümeden tutmazsa YEREL (ii), o da tutmazsa oturtma. 5 zor modelde
  şablon: hikmet, tolga2, giustiniani2, nihat2; fatih yerel (şablon dolgusu ancak bölge büyüyünce tutuyor, o zaman burun/
  bıyıkta kanat ve çentik). Son önizleme `kare/faz_a2/sablon_son.jpg`. Köşe ölçüsü (önizleme, tam açık A): giustiniani2
  r/W 0,156/0,166 (3/4: 0,107/0,343), nihat2 0,078/0,102 (0,088/0,139), yabancı piksel 0 (önce nihat2 33/187).
- Oyun içi şeritler Faz B'nin GLB'leriyle (aynı yöntem) Faz C'de çekildi (A2'de ayrı içe aktarma turu yapılmadı: tam
  içe aktarma bu kapta bir kez bellek yetmezliğiyle düştü).
- **YUZTEST üçgen sınırı:** `tests/_yuz31/yuz_denetim.gd` satır 8/235'teki 160 → 600 değişikliği bu oturumda otomatik izin
  denetiminden geçmedi (reddedildi); dosya değişmedi. Sahibinin onayıyla yapılacak; o zamana dek YUZTEST üçgen eki
  satırında KALIR (şablon modellerde ek 230–480).

## Faz B: TAMAM

- **Araç koşusu** (melez, YUZTASMA döngüsüyle, 4 paralel): 156/156 yüzlü model; şablon 138, şablon tutmayıp yerel 12
  (buro_cemal, cemil, fatih, galata_balikci, galata_ikiz, gurani, isidoros, lutfi, mudur, roma_lejyoner, s1977_erkek,
  urban), yerel de tutmayıp oturtma 4 (leon, nihat, rehber_2187b, venedik_terzi). Üçgen eki 184–524 (sınır 600).
  Yüzsüz kaynak her modelde şimdiki (G33b) GLB'den `yuzsuz.py` ile. Kap bir kez yeniden başladı; yarım kalan 35 model
  yeniden koşuldu.
- **Gövde bit denetimi** (`tools/yuz/govde_denetim.py`, yeni): Head/yüz ağırlığı olmayan her köşenin konum, normal, UV,
  eklem, ağırlığı ve o köşelerin üçgenleri yüzsüz kaynakla BİREBİR aynı: 156/156 TAMAM (`test/govde.txt`).
- **Faz B'de bulunan ve düzeltilen kökler:**
  - `arkada` (ağız içini derinin arkasına iten ışın) 5 ışının EN ÖNÜNÜ alıyordu: çukur yüzeyde (dudak altı, bıyık altı)
    diş ve cep dinlenmede derinin önünde kalıyordu (hamal, venedik_denizci). Artık 9 ışının en gerisi.
  - Diş üstü burun altına çıkıyordu (burnu ağza yakın modeller): üst dudak bandının 0,6'sıyla sınırlı. Diş yayı yarı
    genişliği 0,64 → 0,50, yanlara kaçış 0,22 → 0,30 ipd (O'da köşeler içe gelince dişler dudak dışında kalıyordu).
  - YUZTASMA kademesi artık G33c ağız içine de işliyor (cep derinliği / yan genişliği × 1 / 0,7 / 0,5 / 0,35).
  - Rulo ve cep köşeye çene profiliyle incelir; rulonun 0. sırası derinin 0,012 ipd gerisinde (dinlenmede z çakışması).
  - YUZTEST dikis (5 model): kesik köşesinin üst ve alt kopyası köşede çenesiz ama biri DudakUst alıyordu; kesik
    köşeleri ve alt kopyaları çene payı < 0,03 iken dudak ortası payı almaz.
  - YUZTEST çene (4 model): araç `dar` ve açıklığı kur()'un kestiriminden yazıyordu; artık ayarlanan açıdan
    (cene_ayar.py), 156 model yeniden ayarlandı.
  - O pozu açıklığı 0,062–0,070'e çıkmıştı: dudak ortası O ötelemeleri (0,15 öne; üst −0,005, alt +0,012).
- **Köşe çarpanı** (`kose_sinir.py`): profil (±90°) taşması köşe her kıpırdadığında değiştiği için 156 modelin 106'sında
  geniş (E/I) köşeyi 0'a indiriyordu; köşe çarpanı artık önden ve 3/4'ten (0°, ±45°) seçilir (`KOSE_ACILAR`). Sonuç:
  kose_o 1,0 90 model, kose_e 1,0 111 model. `cene_a` yeniden ölçüldü (16 modelde tam çene yetmiyor).
- İçe aktarma: tam içe aktarma bu kapta 4 kez bellek yetmezliğinden (EXIT 137) düştü; `assets/audio/voice` geçici
  `.gdignore` ile bir kez bütün proje, sonra ses ayrı içe aktarıldı (ikisi de EXIT 0); `.gdignore` silindi, kaydedilmedi.
  İçe aktarma her seferinde izlenen `kol_tolga_kaftan_..._doku.jpg(.import)` dosyasını değiştiriyor: geri alındı.

## Faz C: TAMAM (kapı geçmedi)

- Oyun içi çekimler (`tests/_agiz33c/cek.sh`, 30 kare/sn, sesli mp4 `video/sonra/`, şeritler `kare/sonra/`): Hikmet 3,
  Nihat 10a, Fatih 43o, Tolga 10a, Giustiniani 26, Theodoros 10a ve 23 (ilk kez kullanılabilir), Fatih 12 ve 10a,
  3 figüran; yakın ve oyun kamerası. İmparator 12b çekilmedi (süre).
- Çekim sırasında bulunan ve düzeltilen: toon ışıkta ağız içi düz siyah (`IC_GAMA`, `ic_gama.py`); dişler ortada tek
  parça (`dis_ayar.py`, model başına YUZTASMA'yı artırmayan kademe, genişlik ≤ 1,15).
- Kör inceleme tur 1 ve 2 (her turda iki taze incelemeci): `inceleme/faz_c1_puan.txt`, `faz_c2_puan.txt`. En iyi sonra
  şeridi 6/6/6 (Theodoros 23). Kapı (≥ 8 / ≥ 7) geçmedi; kökler rapor.md "Hâlâ kötü olan".
- Testler: PARSECHECK PASS, AGIZBIRIM PASS, 11 yüzlü bölüm AUTOTEST PASS (denetim 0, SCRIPT ERROR 0), YUZTEST yalnız
  üçgen eki sınırında (izin bekliyor), YUZTASMA 31 458 (önden 2 440, profil 29 018).

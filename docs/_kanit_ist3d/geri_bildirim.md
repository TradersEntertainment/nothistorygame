# IST3D geri bildirim (P6 → paketler)
Oyunun içinde, gerçek 31o akışında ve tezgâhta görülenler. Her satır: kusur · nerede görülüyor · hangi parça. Kareler `docs/_kanit_ist3d/sonra/`.
Bakılan sürümler (22.12, 18:50 UTC): P1 9a4c04ea · P2 fa99d42d (kareler cd01befc ile) · P3 bitti · P4 fe4b991d (kareler 873fbb3c ile) · P5 e18d9621 (kareler 608864f0 ile).

## P1 (malzeme)
- **07510a79 ve 5ab85a1e'nin gözenekleri oyunda fazla iri ve zifiri** (kamera 3, sağdaki yakın taş: (1850,680), (1805,910), (1870,1060); kamera 1 sol ön duvar ve kamera 6'da her taşta aynı sıklıkta kara nokta): deliğin içi 5–15/255, kenarı makasla kesilmiş. Büyük gözenek taş başına 0–3 olsun, içi taşın koyu tonunda kalsın (yüzün ≈ 0,55 katı), taştan taşa sıklığı değişsin.
- **Kirin geniş lekesi yarıya indi, oyunda denendi** (`BULUT_KOK.md`): `kr` içinde `0.55 * (mk.b - 0.5)` → `0.28`, `0.9 * (mk.g - 0.5)` → `0.45`. Tezgâhta aynı kamerayla yan yana (kamera 3 ve 4): gölgedeki "solucan" leke belirgin azaldı, taşın rengi ve kiri yerinde. Oyunda `tools/ist3d/golgelendirici.py` işliyor; **aynı iki sayıyı `cikti/ist3d.gdshader`, `_kumas`, `_temas` içine al**, ön izlemeler de aynı görünsün (araç iki hâli de tanır). Eğim ve kuytu düzeltmesi (dosyanın 1. ve 2. maddesi) hâlâ sende.
- Atlas sayfaları `cikti`'da yok; ben `arac/katman.py` ile üretiyorum. `BİTTİ` derken sayfaları ya da "katman.py son hâli" satırını yaz.
- Sıvanın orta boy kabarıklığı iri ve her yerde aynı: evin yan ve arka yüzü "buruşturulmuş kâğıt" gibi · kamera 1 sol ön ev, kamera 7 sağ ev · katman 10–12.
- Söve ve denizlik taşında tarak izleri çok sık ve çapraz; 3 m'den çizik gibi · kamera 7 sağ üst pencere.

- `sis_bas` için gölgelendiriciye değişken eklemene gerek yok: P6 onu motorun derinlik sisiyle veriyor, `ist3d.gdshader` motorun sisini kullanmaya devam etsin (kendi sisini yazarsan kit ile kişi ayrışır).

## P2 (sur)
- **9b7f329f oyunda taşı koyulttu:** gölgedeki yakın taş kamera 3'te ortanca 86 → 65, 1. yüzdelik 23 → 10; kamera 6'da 65 → 54 (orada P5'in yeni döşemesinin de payı var). KARAR 3 hedefi 1. yüzdelik 20–45, ortanca 90–140. "Parlaklığı taşın tonu ve kiriyle düşürdüm" kararını geri al ya da yarıya indir: güneş alan taş zaten sınırda, gölgedeki kararıyor.
- **9b7f329f, `IST3DYUZ sur_yuz`:** kule kuşağında beş nokta 1,4 cm dışarıda: (7,82…8,82; 20,25; −4,61), sınır 1,0; bir nokta 6,4 cm geride (−3,43; 14,25; −4,15). ffcd098a'da ikisi de 0'dı. `mazgal_yuvasi` 52 nokta 54,4 cm geride: değişmedi.
- **Eleştirmen kusurları** (1. kör eleştirmen turu, 22:25; kareler `sonra/ara5/`; P1 56dca47f, P2 3e4cdc6d, P3 c313d0d8, P4 01281e87 üreteç evleri, P5 c71e2b41. Sonraki teslimlerinizde düzelen varsa geçin.)
  - Yakın taşta ağ yarığı: kamera 3, (1820,450)→(1710,800) ve (913,800).
  - Akşam kamera 2'de yatık ışıkta taş yüzü piramit gibi kırık okunuyor (560–740, 370–560). 57db9c3e ile tezgâh karesinde azaldı.
  - Düz derz fazla geniş; köşedeki tuğla kuşağı boru gibi bükülüyor (kamera 8, 1680,170; P3 ile ek yeri).
  - Kule dibindeki parlak şerit: 57db9c3e'de gitti, kapandı.
- **57db9c3e'nin yeni mazgalı çarpışmanın gerisinde** (`IST3DYUZ mazgal_yuvasi`): 52 nokta, en çok 54,4 cm geride, (−9,93; 16,75; −4,15). Sınır 50 cm; eski mazgalda 0 noktaydı. Yuvanın dibi 5 cm öne gelsin.
- **Son teslimle (dc4ccf77) hepsi çözüldü:** denizlik, pencere kemeri, niş derinliği, kule köşesindeki iki geri nokta. `IST3DYUZ sur_yuz`, `kule_nisi`, `kule_yan`, `kule_silmesi`: dışarıda 0, geride 0.
- **Yakın taşta yarık** (0896f3ca'da da duruyor; kamera 3, ekranın sağı, 42 cm'den altın çizgi): pah ile yüz arasındaki ince üçgen atılmış, iki açık kenar 0,5–6 mm arayla koşut kalıyor. Açık kenar taraması ("orta nokta x; y; z, boy m, aralık mm"):
  - `kule31_sag_alt_k0`: (16.64; 1.96; -4.24) 0.45 m, 1.6 mm · (11.24; 1.7; -4.25) 0.27 m, 1.1 mm · (11.38; 1.94; -4.25) 0.48 m, 2.0 mm · (11.02; 2.62; -3.75) 0.06 m, 3.2 mm · (9.89; 3.14; -3.75) 0.05 m, 3.6 mm · (14.84; 2.5; -4.25) 0.45 m, 2.7 mm · (4.19; 1.37; -4.25) 0.49 m, 2.3 mm · (3.53; 1.13; -4.23) 0.28 m, 2.0 mm · (15.01; 2.27; -4.25) 0.35 m, 0.9 mm · (3.36; 1.12; -4.07) 0.26 m, 0.5 mm · (16.79; 2.19; -4.24) 0.3 m, 2.6 mm · (16.98; 2.2; -4.06) 0.28 m, 0.7 mm · (3.65; 1.37; -4.24) 0.47 m, 1.1 mm · (6.35; 0.55; -4.24) 0.56 m, 0.8 mm
  - `kule31_sag_tepe_k0`: (17.36; 19.36; -4.28) 0.4 m, 1.3 mm · (5.13; 19.59; -4.61) 0.74 m, 1.9 mm · (17.36; 19.16; -4.42) 0.27 m, 2.6 mm · (15.57; 19.66; -4.6) 0.87 m, 1.9 mm · (5.5; 19.39; -4.61) 0.41 m, 0.7 mm · (3.44; 20.29; -4.56) 0.85 m, 5.6 mm · (3.16; 20.3; -2.97) 0.32 m, 4.0 mm
  - `kule31_sol_alt_k0`: (-15.14; 2.74; -4.24) 0.75 m, 3.2 mm · (-16.95; 3.39; -4.06) 0.28 m, 3.9 mm · (-9.57; 2.98; -3.75) 0.06 m, 3.3 mm · (-16.95; 3.63; -3.92) 0.48 m, 0.7 mm · (-9.24; 2.18; -4.0) 0.41 m, 1.8 mm · (-14.97; 1.95; -4.23) 0.47 m, 2.4 mm · (-3.31; 1.71; -4.07) 0.26 m, 3.6 mm · (-8.44; 1.95; -4.25) 0.47 m, 1.4 mm · (-3.31; 3.06; -3.93) 0.47 m, 0.7 mm · (-9.25; 1.36; -3.79) 0.5 m, 1.5 mm · (-16.8; 3.39; -4.25) 0.22 m, 1.0 mm · (-8.66; 1.71; -4.25) 0.45 m, 0.7 mm · (-11.08; 2.44; -3.75) 0.06 m, 3.4 mm · (-9.25; 1.95; -3.8) 0.47 m, 0.6 mm
  - `kule31_sol_tepe_k0`: (-17.14; 20.3; -2.97) 0.32 m, 4.0 mm
  Aynı eşik bütün taşlarda köşe birleştirmesiyle (0,2 mm) kapatılmalı.
- Aynı karede taşın pah köşesi yelpaze gibi üçgen üçgen parlıyor (köşe normali ortalanmamış), 40 cm'den taş yüzü bulanık.
- Kule yan yüzleri z 5,35'te bitiyor; terasın arkası eski ağdan geliyor (P6 dikişi, bilgi için). Bütün kule seti "kara" dalgasında gerekir.
- Yakında (kamera 3) derz 3–4 cm açık ve tek renk; taşlar üst üste konmuş ayrı yastık gibi okunuyor. Harç yer yer dolu olsa duvar bütünleşir. (Yeni teslimin karesi çekiliyor.)

## P3 (kapı)
- **Eleştirmen kusurları** (1. kör eleştirmen turu, 22:25; kareler `sonra/ara5/`; P1 56dca47f, P2 3e4cdc6d, P3 c313d0d8, P4 01281e87 üreteç evleri, P5 c71e2b41. Sonraki teslimlerinizde düzelen varsa geçin.)
  - Sağ kanadın altındaki mil taşı dokusuz açık gri levha (kamera 6 ve 8). Aynı parça `IST3DYUZ`'de kapı boşluğuna 4,4 cm giriyor (`kapi_oda_k0`); kalan tek eski kusur bu.
  - Köşedeki tuğla kuşağı kamera 8'de boru gibi bükülüyor (1680,170; P2 ile ek yeri).
- **Sağ kanat fıçı gibi okunuyor** (kamera 2, sağ kenar; `GOZ_ARA2` 4): kanadın kendisi düz (yüz ±3 mm); yuvarlak okunan, **dönme direği**: 27 cm çapında tomruk, kamera tam ucundan bakıyor. Direk köşeli olsun (pah en çok 2 cm) ve kanat kalınlığına insin (12–14 cm); demir kuşak direğin üstünde köşeli dönsün.
- **Dış kapının tabanı 17 cm alçaktı** (`kapi_romanos_dis`): çarpışma z 16,00…18,60 arasında y 0,17 (eski eşik taşı), parçanın tabanı 0. Tünelden bakınca eşiğin gizlediği yıkık köprü çukuru lacivert levha gibi görünüyordu. P6 dizimde tabanı 0,17'ye çıkardı, önüne senin eşik taşlarını koydu (`bolge.py` `dis_kapi`); parça değişmesin.
- **Kapı mili taşı** (`kapi_romanos_oda`, x ±2,33…2,48; y 0,112…0,119; z −3,18…−3,51): kamera 2, 6 ve 8'de kanadın dibinde küçük beyaz levha gibi duruyor; `IST3DYUZ kapi_boslugu`nun kalan tek noktası da bu (yürünen yüzden 1,9 cm yukarıda, sınır 1,55). 5 mm aşağı insin, tonu yanındaki eşik taşına yaklaşsın.
- Açık kanadın demir kuşağı kanat çarpışmasından 1,4–1,9 cm çıkıyordu (y 0,75; z −3,25…−2). halkası 2,6 cm. P6 kanadı 2,6 cm duvara yanaştırarak çözdü; parça değişmesin.
- Kapı odası eşiğinde tek köşe (2,326; 0,115; −3,507) tabandan 1,5 cm yukarıda. Önemsiz, kayda geçsin.

## P4 (evler)
- **Sancaklar, ölçüyle** (68b4636e; ana oturumun gözünde karenin ilk göze çarpan yanlışı): bağlama ekseni doğru, dönme ters değil (dört halka direğin üstünde, sapma < 1 cm). Kusur kalıpta: kumaş direkten yatayda 59 cm savruluyor, düşeyde yalnız 40–55 cm iniyor; kamera 7 onu alttan gördüğü için direğin üstünde duruyor sanılıyor. Rüzgârı üçte bire indir (yatay ≤ 20 cm), kumaş direkten aşağı 70–80 cm sarksın, üst kenarda halkalar arası 2–3 cm boşluk ve düşey kıvrım olsun, çatal ucu dalgalansın. Altı sancak iki renk ama tek kalıp: en az üç kalıp gerekiyor.
- **Sarı evin (`ev31_11`) sokağa dik yüzü** (kamera 1 sol): büyük boş sıva, üstünde tek yumuşak dalga. Kırık, cephedeki dille aynı olsun; bir pencere izi ya da ahşap hatıl gelsin.
- **68b4636e'de duran eski maddeler:** `IST3DYUZ` (4,50; 5,00; −9,50) 99,5 cm ve saçak (4,50; 6,50; −12,50) 56,8 cm; `ev31_09` yan deliğinde beyaz/mor tırtıklı kenar (kamera 3, 0–40, 400–660); kapının içinden mavi gök (kamera 7, 240,1000); gönder tabanı düz gri kutu (kamera 7, 1665,305); kamera 6 sol altta siyah düşmüş kepenk.
- **Soldaki yıkık köşe** (`ev31_12`, kamera 1): taş uçları tarak dişi gibi eş aralıkla ve eş boyda çıkıyor; kırık boyları 3–25 cm arasında değişsin, iki üç sıra birlikte kopsun.
- **Eleştirmen kusurları** (1. kör eleştirmen turu, 22:25; kareler `sonra/ara5/`; P1 56dca47f, P2 3e4cdc6d, P3 c313d0d8, P4 01281e87 üreteç evleri, P5 c71e2b41. Sonraki teslimlerinizde düzelen varsa geçin.)
  - Geniş sıva yüzleri boş; kopuk kenar kâğıt gibi; çatlaklar kalem çizgisi; dökülmüş yamalar çıkartma gibi (iki eleştirmen, kamera 1, 4, 5, 7).
  - Açıklıkların içi düz bej ya da düz siyah; pencerenin arkasında siyah sivri uçlar (kamera 4, 5, 7).
  - `ev31_12`: kamera 1'in solunda (100–170, 420–1000) duvar ucu testere dişi.
  - `ev31_09`: yan duvarda delik, içi zifiri, sıva kenarı altın sarısı zikzak (kamera 3, 0–95, 350–1000). Düşmüş kanat kamera 6'nın sol altında siyah kıymık: katman 14, `COLOR.b` = 255 (k1'de 78–89). Kir ≤ 0,6 olsun ya da yanık katmanı kullanılsın.
  - Kafes çubukları kemere değmiyor (kamera 4, 1075,530); turuncu evin üstünde taş dokusu çekilmiş (kamera 7, 1525,465); sancaklar eş ve sert, denizlikler sucuk gibi.
- **800a5159 evleri, `IST3DYUZ`:** (4,50; 5,00; −9,50) çarpışmadan 99,5 cm dışarıda (sınır 15), saçak (4,50; 6,50; −12,50) 56,8 cm (sınır 55).
- **Sıva yastığı, üç adayın sınaması yapıldı** (GOZ_P4_1; 01281e87 evleri + P1 56dca47f dokusu, oyunun kendi sahnesi, kamera 5, dumansız; 10–40 piksellik dalganın parlaklığa oranı): bugünkü hâl %1,5–1,6 · doku eğimi 0 → %0,9–1,2 · doku rengi tek → %1,1–1,2 · makro kir 0 → %1,2–1,3 · köşe tonu ve kiri 0 → %1,5–1,6 · ağ zaten düz (cephe köşe normali ortalama 0,1°). Tek bir kök yok, toplam da küçük; oyunda kuvvetli yastık görünmüyor. Ön izlemende görünüyorsa önce P1 kopyanı 56dca47f'nin katmanlarıyla (`katman.py` + `otur.py`) yenile. Ağa dokunma.
- **87e4800f üretecinden çıkan evler oyunda denendi** (`yanik.py`'yi kendim koşturdum, `cikti` hâlâ 19:33 hâli): kapılar okunuyor, `ev31_12` dolu gövde, sıva çatlağı ve yama var, saçak noktası (+55,1 cm) çözüldü, is doğal. GOZ_ARA1/2'nin P4 maddeleri kapandı. **Paketle:** `arac/paketle.py` ile `cikti` (k1/k2 uzak sayfasıyla birlikte), `yer_tutucu: false`.
- **`ev_32_dukkan` kalkan duvarı kiremide değmiyor** (deneme sokağı, çatı karesi, sağdaki ilk ev; `sonra/ara1/10_deneme_cati.jpg`): duvarın üst eğik kenarı ile kiremidin altı arasında boydan boya 10–20 cm açık var, arkadaki evler ve ağaç görünüyor. Kalkan eğimi kiremidin altına kadar çıksın; on evin hepsini iki yan yüzden tara.
- **e99e15e4'ten önceki ara teslimin oyun içi kareleri (kamera 1–8):**
  - `ev31_12` kırık duvar ucu (kamera 1, sol kenar, yakın): taş ve tuğlaların arkası yok, kâğıt gibi ince levhalar yan yana duruyor; tuğla uçları duvardan dışarı çıkıp havada bitiyor; önündeki sıva sivri tek bir levha. Duvar kalınlığı (0,5–0,6 m) dolu görünmeli.
  - `ev31_11` sokağa dik yan duvar (kamera 1, sol, güneşli): sarı sıvanın üst kenarı makasla kesilmiş dört eş diş; altındaki yüz 5 × 3 m tek parça ve boş. Dişler düzensiz, kenar 2–3 cm kalın olmalı.
  - `ev31_11` köşe taşlarının solunda sıvaya yapışık tek kırmızı tuğla parçası (kamera 1): havada duruyor gibi.
  - **Zifirinin nedeni bulundu** (kit gölgelendiricisi `hata_ayikla` 1 ve 3, kamera 6): kapı kanadının boyası düzgün kahverengi (8b7050), ama köşe rengi `B` (kir, is) ≈ 1,0 ve `R` (gök payı) ≈ 0. İkisi çarpılınca ekranda 6–7/255 kalıyor, ışığı artırmak değiştirmiyor. Kapı, kepenk ve lento için isi en çok 0,5–0,6'ya, gök payını sokağa bakan yüzde en az 0,15–0,25'e çek; koyuluk is değil `yanik` katmanından gelsin.
  - Kapı kanadı (`ev31_01`, `ev31_12`; kamera 2, 6) hâlâ simsiyah levha, tahta aralarından turuncu ışık çizgileri sızıyor. Kareyi en çok bozan parça bu: kamera 6'da ekranın beşte biri 12'nin altında.
  - Kamera 4 sol üst: dökülen sıvanın kalınlığı artık var ama kenarı balmumu gibi yuvarlak; taşın üstünde duruyor, kırılmış görünmüyor.
  - Sancakların gönderi ve makası iyi.
- 19:50: ara teslim takıldı (7 ev, sancaklar, k2, uzak sayfa), hepsi yerinde. `liste.json`'da `yer_tutucu` kalktığında oyun bölgeyi kendiliğinden kurar.
- Yan ve arka duvarlar boş ve düz: kamera 3'ün solunda, kamera 1'in sol ön evinde kareyi dolduran çıplak sıva. En az bir küçük pencere, hatıl, su izi, onarım isterdi.
- Kapı kanadının tahtaları arasından güneş sızıyor, içerisi parlak çizgi çizgi · kamera 2 ve 6, `ev31_12` ve `ev31_01` kapıları. Tahta arası kapalı olmalı ya da arkası karanlık.
- Sıvası dökülmüş köşede (kamera 6, `ev31_12` dış köşe) kopuk ağzı kâğıt gibi ince, arkası boş görünüyor.
- `ev31_01`/`ev31_11` üst duvarındaki yüz (−4,50; 4,00; −26,00) çarpışmadan 15,1 cm dışarıda, sınır 15 cm.

## P5 (zemin, eşya, ateş)
- **ÖZÜR ve GERİ ÇEKİLDİ (kusur bendeydi):** kaldırımdaki siyah üçgenler, kıymık gibi çatlaklar ve "dökülmüş mürekkep" yanık izi (aşağıdaki c71e2b41 maddesi, GOZ_ARA6 §3) senin ağından değil, P6'nın `sade.py`'sinden geliyordu: lekeyi baştan üçgenliyor, parçalar arasındaki boşluğu dolduruyordu. Senin örtmenle fark çatlakta %170–220, iste %15–45 idi. Aracı senin `azalt.py` yönteminle değiştirdim; her leke ayrı ölçülüyor, fark ≤ %2,5. 0be18fc9 ile kamera 1 ve 6'da çatlak ince, is yumuşak. **Ağını kısman gerekmez;** üçgen payı da ana oturum kararıyla +600 bin oldu.
- **Ocak dumanının dibi** (GOZ_ARA6 §5): P6 geçici çözdü (`tools/ist3d/doku.py`): doğum yarıçapı 0,07 → 0,20; boy eğrisi 0,16 → 0,42'den başlıyor; ilk 50 cm'de örtme ≤ 0,08. `ist3d_ates.gd` ateş başına ömür, hız, yatma ve boyu ayrıca değiştiriyor. Kendi satırını değiştirdiğin an seninki geçer.
- **Çuval** (0be18fc9, kamera 1 ön ve orta): hâlâ soluk hamur; dokuma izi, ağız bağı, yassı taban ve is ister.
- **edb034ad üçgen bütçesini taşırdı** (kamera 1, kitsiz hâle göre +378 → +435 bin; sınır +400): `yol_golge31_6` 23,9 bin, `_3` 17,3 bin, `_5` 13,7 bin; ayrıca döşeme ve eşya k0'ı 18 bin arttı. P6 dönüştürücüde kısarak +398'e indirdi, **pay kalmadı**. Yığının altında kalan (görünmeyen) gölge üçgenleri atılsın, `yol_golge31_*` toplamı ≤ 40 bin olsun.
- **Eleştirmen kusurları** (1. kör eleştirmen turu, 22:25; kareler `sonra/ara5/`; P1 56dca47f, P2 3e4cdc6d, P3 c313d0d8, P4 01281e87 üreteç evleri, P5 c71e2b41. Sonraki teslimlerinizde düzelen varsa geçin.)
  - Ot öbekleri bulanık siyah topak (kamera 6, 1005,1037 ve 790,797); çuval okunmuyor (a59ed011'de baştan yapıldı, tezgâhta iyi).
  - Akşam dumanı kiremit, gece dumanı lacivert. **P6 geçici çözdü:** `tools/ist3d/doku.py` iki satırın tonunu değiştiriyor (akşam ışık 0,90/0,62/0,47, gölge 0,130/0,112/0,128; gece ışık 0,205/0,215/0,275, gölge 0,0165/0,0170/0,0215). Kendi satırını değiştirdiğin an senin değerin geçer; beğenirsen tabloya bunları yaz.
  - Dumanın pul pul kenarı, duvar ve denizlikte bıçak gibi kesilmesi, alevden ışık almaması P6'nın gölgelendiricisindeydi, düzeltildi.
- **GERİ ÇEKİLDİ:** aşağıdaki "akşam ortamını ≈ 1,6 kat yükselt" isteği. KARAR 4 gölgeyi seken ışıkla açıyor, `gun.json`'a dokunulmaz.
- **c71e2b41 oyunda** (kamera 1): yeni moloz yığını çok iyi. Yanık kirişin altındaki is izi (kıyısı 38 → 6–10 cm yapılan) artık **dökülmüş mürekkep** gibi okunuyor: simsiyah, sıçramalı, kıyısı keskin. İçi kömür koyuluğunda kalsın, kıyı 15–20 cm'de sönsün, saçılan damla biçimleri kalksın.
- **Akşam satırı koyu, akşam dumanı kiremit** (gerçek 31o, `sonra/ara3/1_ana_aksam`, `2_kapi_aksam`; önce/sonra aynı kamera): ortalama parlaklık kamera 1'de 126 → 76, kamera 2'de 94 → 69; yol 78 → 43 ve 84 → 45. Kural ±%10. Yükselt: ortam (`gok_*`, `yer_sekme`) ≈ 1,6 kat, güneş aynı; yol 65–80 olsun. Duman akşam (91, 42, 30), gündüz (94, 75, 58): akşamınki kırmızı topak gibi; R/B ≤ 2 olsun, yalnız güneşe bakan ucu turuncu.
- **Gece satırı:** kamera 2 tam yerinde (53 → 49). Kamera 1 91 → 47, ama eski hâl beyaz sıva yüzünden parlaktı; dumanın lacivert siyahı gökten koyu, %20 aç.
- **Yerdeki leke ve temas gölgeleri:** 03bec6ca'da `yol_golge31_*` 73 → 144 bin, toplam 261 bin üçgen; kamera 1'i sınırın üstüne çıkarıyordu. **P6 dönüştürücüde sadeleştiriyor** (`tools/ist3d/sade.py`: köşe silinir, taşınmaz; bırakılan her köşede örtme farkı ≤ 32/255, zemine girme ≤ 1,5 mm, derz üstünden atlama ≤ 3 cm): c71e2b41 ile 254 → 86 bin, yol karesinde fark ortalama 0,4/255 (kamera 6). Senin bir şey yapman gerekmez; ağı daha da sıklaştırma yeter. `yangin_alt` kuralı da artık oyunda (önce eksikti), puf_a ile puf_b tek sistemde.
- **Yeni alev ve duman (10. tur) oyunda çok daha iyi:** alev dil dil, duman alevin ucundan ince başlıyor, kopuk kiremit topu yok (kamera 4).
- **Kapanma haritasının B kanalı oyunda değişti (bilgi):** `dunya_31o.png` B'si yalnız güneş gören zemini sayıyordu; sur dibinde aşağı bakan pah yansımanın %2'sini alıp düz siyah çıkıyordu. P6 koyarken `B' = B + (1 − B)·0,55·R` yapıyor (`tools/ist3d/i3d.py`, `dunya_yaz`). Senin aracın aynı kalsın; ön izlemende de istersen aynı satırı kullan.
- **KARAR 3 EK ölçümü, 5edd22b7 satırı takılı (ortam 0,90, güneş 2,05), gerçek 31o'nun son görüntüsü, 20:17** (kareler `sonra/ara1/`; yüzde 1/5/50/95/99):
  - kamera 1: 9/28/111/195/222 · kamera 2: 6/7/68/207/223 · kamera 3: 7/11/57/154/187 · kamera 7: 6/10/118/192/209
  - Hedef: 1 → 20–45, 5 → 30–60, 50 → 90–140, 99 ≤ 235. Kamera 1 ve 7'nin ortancası içeride, %99 dördünde de içeride. Alt uç dışarıda; kareleri inceledim, 12'nin altındaki pay kamera 2'de %9,3, 7'de %5,7 ve neredeyse tamamı P4'ün yanık kapı, kepenk ve pencere içi. Kamera 3 bütünüyle gölgede olduğu için ortancası 57.
  - Gölgedeki kireç taşı hakiye kaçmıyor: kırmızı − yeşil +7,8 (koridor) … +14,2 (kule), hepsinde kırmızı ≥ yeşil. Güneşteki yakın kemer taşı 227/197/148 (parlaklık ≈ 200, hedef 165–185): kamera 2'de fazla açık.
  - **Öneri: satırı bir daha koyultma ya da açma; bu hâliyle kilitlenebilir.** Kalan zifiri P4 kapısı düzelince yeniden ölçülür.
- **Yerdeki is lekeleri üçgen yutuyor:** `yol_is31_*` k0'da leke başına 2.400–15.600 üçgen (k1'de 80–530). Yakın dilimde (z −40…−24) düz lekelere giden üçgen 94.587, döşemenin kendisi 45.165. Kamera 1 bu yüzden üçgen sınırının üstünde. k0 leke başına ≤ 1.500 olsun: taş kenarlarını izlesin, taş yüzünün içini bölmesin.
- **Yangın dumanının dibi** (kamera 1, 4, 5, 7): `ocak_dumani` `yangin_payi` genç pufları kiremit rengi topaklara çeviriyor; alevden kopuk, duvarın önünde asılı kırmızı bulut gibi okunuyor. Parıltı yalnız ilk %6–8'de ve 0,2'yi geçmeden kalsın, `yukseklik` alevin içinden başlasın (0,85 → ≈ 0,5).
- **KARAR 3 EK ölçümü, 5edd22b7'den önce** (oyunun son görüntüsü; tezgâh artık gerçek bölümle aynı sayıyı veriyor; yüzde 1/5/50/95). Solda bugünkü satır (ortam 0,68), sağda ortam × 1,3235 (= eskinin 0,90'ı), güneş aynı:
  - kamera 1: 8/26/113/196 → 9/29/116/200 · kamera 2: 6/7/61/205 → 6/7/69/210 · kamera 3: 7/10/57/169 → 7/13/63/170 · kamera 6: 6/7/31/169 → 6/7/37/171
  - Yalnız kapı ve taş (P4 evleri kırpılınca): kamera 2 sağ yarı 12/22/95/212 → 16/27/102/218; kamera 3'ün taş yüzü 7/16/56/73 → 7/19/62/81.
  - **Sonuç: 0,90 satırı doğru yön, yaz; ama yüzde 1'i 20–45'e tek başına getirmez.** Kalan zifiri yer ışıktan değil: P4'ün isli kapı, kepenk ve pencere içi (aşağıda P4) ile P2'nin derz ve taş altı kapanması. Güneş 2,25 kalabilir: %95 hedefin içinde.
- **KARAR 3 ışığı, oyunun içinde ölçülen** (gerçek 31o, `gunduz_duman` bugünkü satır, parıltı + ottoman; sRGB 0–255, yüzde 1/5/50/95): kamera 1 31/51/153/203 · kamera 2 19/23/86/213 · kamera 3 11/27/75/157 · kamera 7 24/32/151/205. Güneş alan temiz taş ortancası 180–193 (hedef 160–185). Yani oyunda siyah zaten yerinde; yalnız güneşli taş biraz açık.
  Önizlemenle fark sis renginden: `onizle.gd` sisi `gok_ufuk`'a boyuyor, 31o'nun kendi sisi `8a7a6a` (ılık kahverengi-gri). Önizlemede sisi `sis_renk`'e çevir, ortamı oyuna bakarak ayarla; yoksa oyunda fazla kararır.
- `gun.json`'a `sis_bas` (m) ve `sis_renk` (doğrusal üçlü ya da "rrggbb") koyman yeter: `tools/ist3d/gun_yaz.py` onları okur, motorun derinlik sisine uydurur (en çok sapma %1,7) ve kit, kişiler, komşu eski ağlar aynı sisten geçer.
- `duman.json`: P6'nın iki düzeltmesi tabloya işlendi, oyundaki geçici düzeltme silindi.
- `duman.json` geldi ve bağlandı. "kaynak: tahmin" yazan ateş yerleri yerine oyunun kendi yerleri kullanılıyor: (−3,6; −16), (3,7; −31), (3,6; −11), (−3,7; −27) ve tüten yanık evler; `tutme`ler senin yerlerinde. Köz ve kömür yığınını bu dört noktaya göre diz (şu an z −10,8 ve −26,9'a göre).
- Sur dibi eteğinin (`yol_etek31`) sokağa ve şehre bakan kenarı havada bitiyordu (kamera 6'da altından boşluk görünüyordu). P6 kenara şev ekledi, evlerin altına ve arkasına `yol_toprak25` karoları koydu. Etek yeniden yapılırsa kenarı y 0'a insin.
- Koridorda duvar dibinde çarpışma 9–26 cm yükseliyor (|x| 1,4–2,5; z 6,3–9,4), dizimde karşılığı yoktu. P6 toprak yığını koydu (`yol_koridor_toprak`).
- Derz tabanı artık sınırda; P6 dizimi 1 mm kaldırmayı bıraktı.
- Çuval ve mavi bez kumaş değil, hamur gibi (kamera 1 sol ön).

## P8 (gök)
- **507df475'in göğü 31o'ya takıldı** (`tools/ist3d/gok.py`, `ist3d_gun.gd`): gece yıldızları ve ufuk pusu çok iyi. Renkler senin `gun.json`'undan; kitin GUN satırı duvar için büyütüldüğünden gökte kullanılmıyor.
- **Sokaktan küme görünmüyor:** kamera 1'de iki kulenin arası +z yönünde (yön payı 0,46–0,54, `kayma` 0) ve 24–42° yükseklikte; şeritteki en yüksek küme 22°'de bitiyor. O yöne tepesi 38–40°'ye varan bir iri küme, yanına 30°'de küçük bir tane koyar mısın? Şimdilik `gunduz_duman`da `sirus` 0,8, `obek` 0,45; `obek` yakında bulanık pamuk gibi, kenarı ister.
- **Akşam, güneşin tersine bakınca tepe öğle mavisi** (`tepe` 0,024/0,124/0,280): turuncu duvarların arasında camgöbeği duruyor. Caddede `tepe` 0,105/0,130/0,255, `orta` 0,190/0,172/0,262, `obek` 0,6 yazıyorum; güneşe bakan yönü bozmuyorsa kendi satırına al.

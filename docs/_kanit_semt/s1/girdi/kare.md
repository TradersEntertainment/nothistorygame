# Bugünkü kareler: semt semt göz hizası ve 60 m tepe

23 Aralık 2026. Proje: `/home/user/nothistorygame` çalışma ağacı (değiştirilmedi), v2 şehri (`IstDunya.build`), gündüz, 960×540, yazılımla çizim (gl_compatibility).
Kareler `/root/is/w23/semt/kare/<semt>_goz.jpg` ve `_tepe.jpg`; montaj `sayfa_1.jpg` … `sayfa_14.jpg`. Araç: `/root/is/w23/semt/arac/semt_kare.gd`, `liste.txt`, `liste3.txt`.

Puan tek gözün (benim) puanıdır, kör eleştirmen puanı değildir; montaj boyunda (640×360) verildi, seçilen kareler tam boyda açıldı. 8 = hedef.

## Özet

| Bölge | Semt | Göz | Tepe | Semt puanı |
|---|---|---|---|---|
| Surların içi | 38 | 3,2 | 3,8 | 3,5 |
| Galata | 5 | 3,3 | 3,7 | 3,6 |
| Karşı kıyılar ve köyler | 12 | 1,5 | 2,0 | 1,6 |
| Kız Kulesi | 1 | 2,0 | 2,5 | 2,0 |
| Hepsi | 56 | 2,8 | 3,4 | 3,1 |

Hiçbir semt 5'in üstünde değil. Surların içinde semtleri ayıran şey yalnız anıtlar; sokak karesinden semt adı çıkmıyor.

## Kareleri bozan ortak kökler

1. **LOD boşluğu, doğrulandı.** Uçuş yüksekliğinde kameranın altındaki ve önündeki evler hiç çizilmiyor; merdivenleri ve tenteleri yerde kalıyor. Yakın ev ağı hücre merkezine 70 m'de bitiyor (`sehir.gd:828`, `:1029`; 48 m hücre), orta ağ 144 m'lik hücrenin merkezine 70 m'de başlıyor (`sehir.gd:3844`). İki merkez farklı olduğu için arada ev kalmıyor. Orta ağın başlangıcını 0 yapınca evler geri geldi: `kare/kanit_lod_bosluk.jpg` (sol bugünkü, sağ düzeltmeli; Vlanga ve Mangana). Aynı koşul yerde de sağlanabilir (tahmin, ayrıca çekilmedi). Yeni kit bu katmanlara takılırsa aynı delik onda da açılır.
2. **Haliç surunun içi boş.** Venedik, Amalfi/Pisa ve Neorion'da evler çizilmediği için değil, hiç kurulmadığı için yok (orta ağı açmak kareyi değiştirmedi; `kare/kanit_ev_verisi.jpg`, mavi nokta = ev kaydı). 130 m içindeki ev: Amalfi 2, Neorion 5, Venedik 12, Vlanga 113. Neden (tahmin): liman öğelerinin 20–50 m yarıçaplı daireleri ev kurulmasını engelliyor (`sehir.gd:3503-3519`).
3. **Karşı kıyı evi tek ağ:** 6×5 m penceresiz kutu (`dunya.gd:763`, "ev"), 836 kopya. Çatının tek yüzü görünüyor, duvarlar yuvarlak gölgeleniyor. 12 köyün hepsi bu.
4. **Kandilli denizde:** merkezi (6600, 7800) suya düşüyor (`geo.gd:618`), köy kurulmuyor.
5. **Mokios iki yerde:** mahalle kaydı (-3670, -70) (`geo.gd:665`), yapı başka yerde; adın olduğu yerde ev var.
6. **Kara surunun iç dibinde bembeyaz yırtıklar** (Blakherna, Kariye, Deuteron, Lykos, Studios). Nedeni araştırılmadı.
7. **Her karede tekrar edenler:** gökte dört kanatlı pervane biçimli duman, siyah altlı çokgen ağaç, testere kenarlı zemin yamaları, neon yeşil kutu otlar, metre boyunda taş dokusu, penceresiz dev duvarlar, turuncu anıtların bej evlerle uyuşmaması.

## Tablo

| Semt | Göz | Tepe | Puan | Ayırt ediliyor mu | Kusur | Sayfa |
|---|---|---|---|---|---|---|
| Galata: çarşı meydanı | 3 | 4 | **3,5** | kısmen | Meydan bomboş dev döşeme, kenarında üç beş düz duvarlı ev; tepeden yapıların çoğu turuncu, evlerle aynı dünyadan değil. | 1 |
| Galata: Pera yamacı | 4 | 4 | **4** | hayır | Sokak dolu ama surların içindeki evlerin aynısı (aynı taş, aynı tezgâh kutusu); Ceneviz yüksek kagir evi hiç yok. | 1 |
| Galata: iskele | 3,5 | 3,5 | **3,5** | kısmen | Sokakta sur ile evin arası gri koridor; tepeden rıhtımın çevresinde suyun üstünde beyaz, sivri kenarlı levhalar yüzüyor. | 1 |
| Galata: sur dibi | 2,5 | 3 | **3** | hayır | Ön planda havada duran iki duvar parçası, neon yeşil-sarı kutular ve kapkara top ağaçlar; tepeden seyrek ev, çıplak toprak. | 1 |
| Galata Kulesi çevresi | 3,5 | 4 | **4** | evet (kule) | Kule tek başına semti tanıtıyor ama sıcak turuncu-pembe, arkasındaki sur bej; kulenin dibinde bomboş zemin ve düz sarı üçgen levha. | 2 |
| Sfendone | 2,5 | 4,5 | **3,5** | evet (Hipodrom ucu) | Sokakta dev boş sıva duvar, yolun ortasına gömülü taş dilimler, dev yeşil çokgen; tepeden Hipodrom iyi okunuyor. | 2 |
| Augustaion / Ayasofya önü | 4,5 | 5 | **5** | evet | Ayasofya güçlü ama cephesi lekeli kil gibi, önündeki servi simsiyah, döşeme çizgileri dev ve tekdüze. | 2 |
| Chalkoprateia | 3 | 4,5 | **4** | hayır | Yolun solu pencere ve kapısı olmayan upuzun düz duvar; ağaçlar siyah gölgeli top; bakırcı çarşısını anlatan tek şey yok. | 2 |
| Neorion | 2,5 | 2 | **2** | hayır | Haliç surunun içi bomboş kahverengi arsa (evler kurulmamış), üstünde birkaç pembe çatılı yalnız kutu. | 3 |
| Venedik mahallesi | 3 | 2 | **2,5** | hayır | Mahallenin ortası çıplak toprak; sokakta ev taşları metre boyunda, tezgâhlar düz kutu; Venedik'i anlatan hiçbir şey yok. | 3 |
| Amalfi / Pisa iskeleleri | 3,5 | 1,5 | **2** | hayır | Tepeden karenin yarısı düz kahverengi boşluk: 130 m içinde 2 ev; iskele mahallesi yok. | 3 |
| Vlanga | 3,5 | 2,5 | **3** | hayır | Tepeden yakın evler hiç çizilmiyor, merdiven ve tenteleri yerde kalıyor (LOD boşluğu); sokak düzgün ama herhangi bir yer. | 3 |
| Kontoskalion | 3 | 3,5 | **3** | hayır | Karenin sol üstünü siyah altlı dev çokgen ağaç kaplıyor; tezgâhlar boş kutu, üstünde yeşil diskler. | 4 |
| Kontoskalion limanı | 2 | 3 | **2,5** | hayır | Liman yok: düz sur duvarı ve bir iki iskele; ön plandaki kayıkta kürekçiler başı küp olan kutular. | 4 |
| Konstantin Forumu | 3 | 5 | **4** | evet (sütun) | Tepeden sütunlu yuvarlak meydan hemen tanınıyor; sokakta zemin yamalı lekeler, meydanın revakı ve çevre yapısı yok. | 4 |
| Mese çarşısı | 5 | 5 | **5** | evet (revak) | En okunaklı cadde: revak ve ucunda sütun; ama yolun ortasında anlamsız taş kutu, dükkân gözleri boş mor levha. | 4 |
| Tauri (Theodosius Forumu) | 3 | 4,5 | **4** | evet (tepeden) | Tepeden meydan ve sütunlar okunuyor ama takın kalanları kırıntı; sokakta yerde uzun düz bej levha ve boş cepheler. | 5 |
| Zeugma (Unkapanı) | 4 | 4 | **4** | hayır | Sokak dolu, ama zemin üç ayrı doku yamasıyla kesiliyor, ortada neon yeşil kutu; iskele semti olduğu anlaşılmıyor. | 5 |
| Pantokrator | 2,5 | 4,5 | **3,5** | tepeden (kilise) | Sokakta manastır görünmüyor, iki yan düz sarı bahçe duvarı; tepeden üç kubbeli kilise turuncu ve düz. | 5 |
| Havariyun (Ayii Apostoli) | 3,5 | 4,5 | **4** | evet (kilise, kemer) | Beş kubbeli kilise ve kemer tepeden belirgin; meydan zemini testere kenarlı çıplak yamalar. | 5 |
| Havariyun nekropolü | 4,5 | 4,5 | **4,5** | evet | Kilise ve kemer aynı karede güzel; ama mezarlık yok, boş tahta askı ve tezgâh iskeleti duruyor. | 6 |
| Petra | 4 | 4,5 | **4** | hayır | Yokuşlu sokak dolu ve derin; sağdaki dükkân ağzı kapkara boşluk, zemin tek gri levha. | 6 |
| Fener | 3 | 4,5 | **4** | tepeden (manastır) | Tepeden avlulu manastır semti tanıtıyor; sokakta evler seyrek, zemin sarı/kahve/gri üç yama. | 6 |
| Blakherna | 3 | 3,5 | **3,5** | evet (saray) | Saray tek parça oyuncak gibi, çevresi bomboş; surun iç dibinde bembeyaz yırtıklar parlıyor. | 6 |
| Kariye (Khora) | 3,5 | 4 | **4** | tepeden (kilise) | Kilise ve avlusu tanınıyor ama çevresi dev boş meydan; sur dibinde bembeyaz şerit, sokakta manastırdan iz yok. | 7 |
| Psamathia | 3 | 3 | **3** | hayır | Tepeden evsiz geniş toprak, üstünde merdiven basamakları açıkta; sokakta kaba dev taşlı kutu evler. | 7 |
| Studios | 2 | 3 | **2,5** | hayır | Karenin solunu dev siyah-yeşil çokgen kapatıyor; Studios bazilikası küçük bir kırıntı, semti tanıtmıyor. | 7 |
| Xerolophos | 3,5 | 4,5 | **4** | evet (sütun, sarnıç) | Tepeden Arkadius sütunu ve çukur bostan iyi; sokakta sağ üstte dev siyah çokgen ağaç, zeminde kesik döşeme kenarı. | 7 |
| Deuteron | 4 | 4,5 | **4** | kısmen (seyrek, yeşil) | Seyrek yeşil doku farklı okunuyor; sokakta odun yığını turuncu altıgen çubuklar, çimen sınırı düz kesik. | 8 |
| Aksaray (Bous) | 3,5 | 4,5 | **4** | tepeden (boğa) | Tepeden boğa heykelli meydan var; sokak standart ev sırası, tezgâhta tek renk toplar. | 8 |
| Kyparission | 3 | 4 | **3,5** | hayır | Sol yanı boydan boya düz sarı duvar, sağ yanı dev taş kutu; tepeden ucu bucağı belirsiz aynı çatılar, servilik yok. | 8 |
| Mangana | 3 | 2,5 | **3** | hayır | Tepeden evler çizilmiyor, sokak ortada kalıyor (LOD boşluğu); sokakta turuncu odun yığını ve boş yamaç. | 8 |
| Mangana / Akropolis bahçeleri | 3,5 | 2,5 | **3** | kısmen (bahçe) | Bembeyaz çiftlik çiti ve çizgi film koyunu 1453 değil bugünün oyuncağı gibi; tepeden bahçe yerine çıplak toprak. | 9 |
| Arkadianai | 3 | 4 | **3,5** | hayır | Deniz suru dibinde pencerelik oyuncak kulübe ve siyah ağaçlar; Ayasofya'nın ardı düz dev döşeme. | 9 |
| Hormisdas | 3,5 | 4 | **4** | tepeden (Sergios) | Sergios ve Bakkhos tepeden güçlü, ama çevresi evsiz; sokakta sur önünde iki küçük kutu ev. | 9 |
| Lykos bostan şeridi | 3,5 | 4,5 | **4** | evet (bostan, seyrek ev) | Bostan ve seyrek ev karakteri tek ayırt edilen boş semt; ağaçlar siyah altlı top, yerde neon yeşil şeritler. | 9 |
| Hipodrom | 4 | 4,5 | **4,5** | evet | Dikilitaş ve oturma sıraları okunuyor; zemin tek düz sarı, ot diye yeşil üçgen koniler, teras üstleri fıstık yeşili. | 10 |
| Büyük Saray harabeleri | 2,5 | 3 | **3** | kısmen | Harabe diye dağınık düz taş levhalar ve top ağaçlar; saray büyüklüğü hissi veren tek duvar yok. | 10 |
| Bukoleon | 2,5 | 3 | **2,5** | hayır | Denizden bakınca saray cephesi seçilmiyor, tekdüze sur şeridi; tepeden de saray yok. | 10 |
| Aetios çukur bostanı | 3 | 4 | **3,5** | tepeden | Tepeden çukur bostan okunuyor; içeriden zemin düz tuğla kırmızısı, tek tek serpilmiş ot ve top ağaç. | 10 |
| Aspar çukur bostanı | 2,5 | 4 | **3,5** | tepeden | Duvar üstü fıstık yeşili düz şerit; içeriden düz koyu duvar ve boş çimen, bostan yok. | 11 |
| Mokios çukur bostanı | 3 | 4 | **3** | hayır | Adın durduğu yerde bostan yok, evler var; sarnıç başka yere kurulmuş (iki kayıt birbirini tutmuyor). | 11 |
| Langa bostanı | 3 | 4 | **3,5** | kısmen (açık alan) | Yarısı çıplak kahverengi boş alan, tek küçük tarla yaması; ağaçlar düz çokgen. | 11 |
| Kız Kulesi | 2 | 2,5 | **2** | evet (biçimden) | Dokusuz, penceresiz düz bej kutular; kayalık, dalga, iskele yok, su üstünde maket gibi yüzüyor. | 11 |
| Üsküdar | 1,5 | 2 | **1,5** | hayır | Penceresiz, kapısız şişkin kutular ve havada kalan tek çatı levhası; sokak, iskele, kıyı yaşamı yok. | 12 |
| Kadıköy (Khalkedon) | 1,5 | 2 | **1,5** | hayır | Aynı kutu ev çayıra rastgele saçılmış; bir kısmının çatısı eksik, kilise ya da liman yok. | 12 |
| Haydarpaşa | 1,5 | 1,5 | **1,5** | hayır | Boş çayırda bir avuç kutu; çatılar duvardan kopuk ve tek yüzlü. | 12 |
| Eyüp (Kosmidion) | 1,5 | 2 | **1,5** | hayır | Kosmidion manastırı yok, yamaçta penceresiz kutular; ağaç bir evin içinden çıkıyor. | 12 |
| Hasköy | 1,5 | 1,5 | **1,5** | hayır | Bomboş yamaçta dört beş kutu; kıyı çizgisi sert, hiç yaşam yok. | 13 |
| Kasımpaşa | 2 | 3 | **2,5** | evet (kızak, ordugâh) | Kızak yolu ve Osmanlı çadırları ayırt ettiriyor; ama yol kopuk, köy evleri dokusuz kutu. | 13 |
| Beşiktaş (Diplokionion) | 1,5 | 2,5 | **2** | kısmen (donanma) | Çifte Sütun yok; kıyıda penceresiz kutular, evlerden biri suya giriyor. | 13 |
| Ortaköy | 1,5 | 2 | **1,5** | hayır | Koca dokusuz duvar kareyi dolduruyor, çevresi boş çayır; köy değil on kutu. | 13 |
| Kuzguncuk | 1,5 | 2 | **1,5** | hayır | Dik yamaçta yere eğreti konmuş kutular, çatı duvardan kopuk; sırtın gölgesi simsiyah. | 14 |
| Beylerbeyi | 1 | 2 | **1,5** | hayır | Kareyi tek turuncu düz duvar ve simsiyah yamaç kaplıyor; köy okunmuyor. | 14 |
| Arnavutköy | 1,5 | 2 | **1,5** | hayır | Önde kocaman dokusuz bej kutu; çayır bandı yol kenarında düz dikey yeşil şerit olarak kesiliyor. | 14 |
| Kandilli | 1 | 1 | **1** | yok | Köy hiç yok: merkezi denizin ortasına düşüyor, ev kurulmamış, yalnız kıyı ve çalı. | 14 |

## Sınırlar

- Yakın insan katmanı (`IstHayatYakin`) kapalıydı: açınca makinede bellek bitti. Karelerdeki kişiler yalnız `IstHayat`'ın durağan kişileri; oyunda sokak daha kalabalık.
- Ön pişirme kapalıydı (`IstSehir.on_pisirme = false`); aynı ağlar akışta kuruluyor, görüntüye etkisi beklenmez (tahmin).
- Göz karesinin yerini araç seçti: semtin içinde en uzun görüş ve en çok ev olan sokak noktası. Bukoleon, Kontoskalion limanı ve Kız Kulesi denizden; Hipodrom ve Augustaion elle verilen noktadan.
- Augustaion, Hipodrom, Pera, Kontoskalion limanı ve Üsküdar'ın ilk göz kareleri kötü kadraj yüzünden yeniden çekildi; tabloda yeni kareler var.
- İlk denemelerim belleği doldurdu. Bu sırada çekirdek iki yabancı Godot sürecini de öldürdü: 25961 (`cekim_t2.tscn`, bölüm 18b) ve 10390 (1920×1080 pencereli çekim, `fes`/`sapka` ailesinden, tahmin). Sonraki koşularda önce benim sürecim ölecek biçimde ayarlandı.

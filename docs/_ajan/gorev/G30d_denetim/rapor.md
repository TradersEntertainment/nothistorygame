# G30c görsel denetim raporu (hayvanlar, üçüncü tur)

Karar: **DÜZELT**

Yöntem: 74 önce|sonra çiftinin tamamına yakını ve SONRA karelerinin tam boyları (1600×900) incelendi; şüpheli yerler kırpılıp büyütüldü (`/root/is/g30c/fable/k_*.jpg`, `m_*.jpg`). Piksel konumları tam boy SONRA karesine göredir. Kod okunmadı; kök sütunu yardımcının `durum.md` açıklamasına ve görüntüye dayanan tahmindir.

Genel hüküm: G30b'nin ret sebeplerinden dördü gerçekten düzelmiş (yatan öküz artık yarı ayakta değil, zincir halkalı ve sarkık, beyaza patlama yok, kutu öküz ve Quaternius atı kalkmış). Ama boyunduruk hâlâ önden yüzü çerçeveliyor, 28o karesinde iç içe girme ve kutu araba duruyor, bu turda eklenen iki yeni nesne (ok uzantısı, kütük dokusu) kendi başına üslup kırığı yaratıyor ve üç konuda kanıt karesi iddiayı göstermiyor.

---

## 1. Yatan deve

| Kare | Görünen | Ağırlık | Önceye göre | Olası kök |
|---|---|---|---|---|
| `studyo/sonra_yat_deve_yan` | Boyun/göğüs parçası ile yük arasında kara üçgen boşluk (≈ x 555-620, y 455-510): gövde ikiye ayrılmış gibi, içi görünüyor | AĞIR | Daha iyi (önce bütün gövde buruşuktu) ama delik yeni biçimde duruyor | Katlanan ön bacak üst parçası göğüsten ayrılıyor ya da kalan ters/eksik üçgen |
| `studyo/sonra_yat_deve_yan` | Bacak hiç okunmuyor: deve bacaksız bir gövde gibi yere yapışık; katlı diz, ayak görünmüyor. Yük torbasının altında yere doğru sivri üçgen (≈ x 660-700, y 550-610) | ORTA | Daha iyi (önce tek bacak üstünde havadaydı) | Bacak köşeleri gövdenin altına/içine katlanıyor; sivri üçgen yük saçağının "yere oturtma" kırpması |
| `studyo/sonra_yat_deve_on` | Göğsün önünde dik duran yassı levha (≈ x 800-840, y 500-640), bir yüzü simsiyah; yanında ikinci kara yarık | AĞIR | Daha iyi ama hâlâ bozuk | Katlanan ön bacağın üst parçası sıfır kalınlıkta levhaya dönüşmüş, arka yüzü kara |
| `studyo/sonra_yat_deve_34`, `_on` | Yakından bütünüyle köşeli, yüzeyler kırık cam gibi; kalın kara dış çizgi her kırığı vurguluyor | ORTA | Aynı tür, daha az | Katman 0 = 1149 üçgen, köşe renkli (yardımcı da kabul ediyor) |
| hepsi | Yular ucundaki püskül boynun altında yere değmeden asılı (≈ yan karede x 485-500, y 595-615) | HAFİF | Aynı | Model |

Not: "karın 0,3 cm, ters üçgen 0" ölçüleri doğru olabilir ama görüntüdeki kara boşlukları açıklamıyor; ölçüt görüneni yakalamıyor.

## 2. Yatan öküz

| Kare | Görünen | Ağırlık | Önceye göre | Olası kök |
|---|---|---|---|---|
| `sonra_yat_okuz_yan`, `_arka34`, `sonra_kosum_yat_yan` | Kuyruk sağrıdan dümdüz geriye-aşağı çubuk gibi uzanıyor, püskül yerden yukarıda asılı (koşumlu yan karede ≈ x 1180-1290, y 495-570; gölgesi ayrı düşüyor) | ORTA (HAVADA kuralı) | Çok daha iyi (önce direk gibi dikti) | Kuyruk "sarkık ve yana" açısı yetersiz; uç yere değmiyor, yerçekimi yok |
| `sonra_kosum_yat_yan`, `sonra_yat_okuz_yan` | Katlı ön ve arka bacakta dikiş gibi kara çizgiler ve köşeli "kutu" diz (≈ x 815-925, y 545-615 ve x 990-1060, y 560-620); arka toynak karnın altından öne doğru çıkıyor | ORTA | Daha iyi (önce arka bacak dik, sağrı havada) | Tam katlı bacakta deri kendi üstüne biniyor; yardımcının kabul ettiği 37 ters üçgen dışarıdan da çizgi olarak görünüyor ("görünmüyor" iddiası yanlış) |
| `sonra_yat_okuz_on`, `_ayakta` | Önden top gibi gövde + baş; baş ve boyun ayaktaki ile aynı düz duruşta, yatan hayvan gevşekliği yok | HAFİF | Daha iyi | Yalnız bacak ve kuyruk kemikleri yatış alıyor |
| `sonra_yat_okuz_34` | Gövde yerde, sağrı/cidago dengeli; "yarı ayakta" kusuru GİDERİLMİŞ | — | Düzeldi | — |

## 3. Koşumlu yatış

| Kare | Görünen | Ağırlık | Önceye göre | Olası kök |
|---|---|---|---|---|
| `sonra_kosum_yat_on` | İki öküzün yüzü de altıgen ahşap çerçevenin tam ortasında, tablo gibi; çerçevenin alt çıtası yerde | AĞIR (G30b ret sebebi, yardımcı da "hâlâ kötü" diye yazmış) | Aynı | Kol halkası geniş yassı tahta ve boyun kesitinden büyük; yatınca baş öne uzanıp halkanın düzlemine giriyor |
| `sonra_kosum_yat_yan` | Kol boynun önünde yerden sırtın üstüne kadar dik direk; boyunduruk kirişi sırtın epey üstünde, yatan hayvana göre fazla yüksek | ORTA | Daha iyi (önce gömülü/havada) | Boyunduruk yatışta yalnız 4 cm oynuyor, kol boyu sabit |
| `sonra_kosum_yat_yan` | Öküzün sırtındaki boyunduruk gölgesi merdiven basamaklı | HAFİF | Aynı | Gölge çözünürlüğü |
| `bolum/35o_sonra_yat_*` (5 kare) | Hiçbirinde yatan öküz yok: öküzler gündüz ayakta. Bölüm içinde koşumlu yatış KANITLANMAMIŞ | AĞIR (kanıt eksiği) | — | Otomatik oyun 240 sn'de geceye varmıyor (yardımcı kabul ediyor) |
| `35o_sonra_yat_boyunduruk_yan`, `_yakin`, `_yat_kagni_zincir` | Öküzün karnının altında, bacaklarının arasında doygun turuncu odun/havuç yığını (yan karede ≈ x 1060-1150, y 620-700): hayvan nesnenin içinde duruyor | ORTA (iç içe) | Daha kötü (önce orada kuru dal vardı, yığın yolun kenarındaydı) | Rastgele serpiştirilen süs nesnesi konvoy yolunu hesaba katmıyor; rng sırası kaymış olabilir |

## 4. Zincir

| Kare | Görünen | Ağırlık | Önceye göre | Olası kök |
|---|---|---|---|---|
| `35o_sonra_boyunduruk_yakin`, `sonra_takim_yakin` | Halkalı, sarkık, boyunduruk ortasındaki kelepçeden çıkıyor: "düz çubuk" kusuru GİDERİLMİŞ | — | Düzeldi | — |
| `sonra_renk_okuz_*` (yakın) | Halkalar altıgen somun gibi köşeli, hepsi aynı yöne bakıyor (ardışık halkalar 90° dönmüyor gibi) | HAFİF | Daha iyi | Düşük dilimli torus |
| `35o_sonra_boyunduruk_yan` | Çiftler arası kısa açıklıkta zincir neredeyse yatay düz (≈ x 320-420, y 450) | HAFİF | Daha iyi | Kısa açıklıkta %14 sarkma birkaç cm |
| `28o_sonra_hayvan1_yan` | Kızak zinciri kızaktan öküzün arka bacak/incik hizasına gidiyor (≈ x 1000-1250, y 595-605), boyunduruğa değil; neredeyse düz | ORTA | Biraz daha iyi | Zincir çiftin arasından geçiyor ama alçak; bağ noktası görünmüyor |
| `2_sonra_kizak_on` | Kızaktan boyunduruğa giden bağ dümdüz, kalın, mavi-siyah damalı çubuk (≈ x 650,650 → 800,385), sarkma yok | ORTA (önceden de vardı; yardımcı "değişmedi" diyor) | Aynı | Bölüm 2 ipi bu turun dışında bırakılmış |
| `sonra_renk_okuz_*`, `sonra_stud_c8a878` | Renk karelerinde öküzün önünden dikey zincir geçiyor; stüdyo karesinde zincir boşlukta asılı | HAFİF (kanıt kirliliği, oyun değil) | — | Stüdyo sahnesi temizlenmemiş |

## 5. Kağnı oku

| Kare | Görünen | Ağırlık | Önceye göre | Olası kök |
|---|---|---|---|---|
| `35o_sonra_kagni_zincir` (≈ x 695-860, y 515-565), `35o_sonra_boyunduruk_yan` (≈ x 865-1090, y 480-580), `sonra_takim_ok` | Kağnının kendi okunun ucuna eklenmiş ayrı bir silindir çubuk: dokusu benekli/gürültülü (kağnının düz el boyaması ahşabına benzemiyor), ek yerinde belirgin kırık açı var (kağnının oku yerde yatay, uzantı oradan yukarı kalkıyor), kalınlık da farklı | AĞIR (KUTU YASAĞI: prosedürel çubuk; TEK GÖRSEL DİL) | Karışık: ok artık boyunduruğa ulaşıyor (iyi), ama eklenen parça göze batan yeni bir kusur | Üç düzlemli eşleme dokuyu çok sık döşüyor; uzantı modelin okuyla aynı doğrultuda değil, uç noktasından menteşeli |
| `35o_sonra_kagni_zincir` | Uzantı yakındaki öküzün sağrısına saplanıyor gibi bitiyor (≈ x 695, y 520); kağnının ok ucundaki ayak hâlâ yerde | ORTA | — | Çubuk çiftin arasından geçiyor, kamera açısında sağrıya giriyor görünüyor; oku kaldırmak yerine uzatma seçilmiş |

## 6. Boyunduruk

| Kare | Görünen | Ağırlık | Önceye göre | Olası kök |
|---|---|---|---|---|
| `2_sonra_hayvan1_34` (≈ x 690-1140, y 290-520), `sonra_takim_on`, `sonra_takim_kol_on`, `28o_sonra_hayvan0_34` | Önden bakınca her öküzün yüzü geniş yassı altıgen çerçevenin içinde; bölüm 2'de çerçeve kemik beyazı olduğu için koyu öküzde daha da bağırıyor | AĞIR (G30b ret sebebi aynen duruyor) | Yer olarak biraz daha iyi (yanaktan boyna inmiş), görünüş olarak aynı ya da daha kötü | Kol halkası tahta genişliğinde, boyundan büyük; öküz başını alçak taşıyor; sorun konumdan çok halkanın biçimi |
| `35o_sonra_kagni_zincir` (≈ x 225-270, y 640-675), `35o_sonra_boyunduruk_yakin` | Kolun alt çıtası gerdanın altından öne doğru çıkıntı yapıyor: yandan "L/kanca" hâlâ okunuyor | ORTA | Daha iyi (yanaktan gerdan altına inmiş) | Alt çıta +5 cm sarkıtılmış, ucu açıkta |
| `2_sonra_hayvan1_34`, `2_sonra_hayvan1_yan`, `28o_sonra_hayvan1_yan` | Boyunduruk güneşte kemik/plastik beyazı; bölüm 2'nin sıcak turuncu kerestesinin ve 28o'nun yanında yabancı duruyor | ORTA | Turuncu gitti (iyi), bu kez fazla soluk | Doygunluk 0,45 ve ton 35o kağnısına göre ayarlanmış; öbür bölümlerin ahşabına uymuyor |
| `sonra_takim_yan`, `35o_sonra_boyunduruk_yan` | Yandan kol boynun ortasında dik tahta; girme görünmüyor. "Kol boyna giriyor" kusuru GİDERİLMİŞ | — | Düzeldi | — |

## 7. Renk / don

| Kare | Görünen | Ağırlık | Önceye göre | Olası kök |
|---|---|---|---|---|
| `35o_sonra_hayvan0_*`, `hayvan1_*` | Beyaz öküz artık krem, patlama yok: GİDERİLMİŞ | — | Düzeldi | — |
| `35o_sonra_kagni_zincir`, `35o_sonra_boyunduruk_yan`, `28o_sonra_hayvan1_yan` | Açık kahve öküz doygun zencefil/turuncu-kahve; 35o'nun soluk toprağında yapay duruyor | ORTA (G30b'deki "turuncu" şikâyetinin hafifi) | Önce gri-kahveydi; şimdi fazla sıcak | Koyu donda kırmızı +%18 ve koyultma payı |
| `35o_sonra_hayvan0_yan`, `boyunduruk_yakin` | Öncedeki kara/gri manda donu (4a3a2a) kızıl kahveye dönmüş; koşuda artık koyu/siyah hayvan yok, çeşit azalmış | HAFİF | Farklı | Ton 37,8° → 29,7° kaydırması |
| `sonra_renk_okuz_c8a878`, `_b89868`, `_f2e6d0` | Üç açık don birbirinin aynı | ORTA (yardımcı kabul ediyor) | Aynı | Don çarpanı açma sınırında kırpılıyor |
| `28o_sonra_suru`, `_suru_yakin` | Sürünün neredeyse tamamı aynı soluk gri-bej; "gerçek don tonları" iddiası karede görünmüyor; boyundurukları beyaz | ORTA | Daha iyi (krem çizgi film gitti, doku geldi) | Uzak katmanda don çarpanı ve sis rengi yıkıyor |
| hepsi | Öküzlerde kalın lacivert dış çizgi var, insanlarda ve kağnıda yok | HAFİF (önceden de vardı) | Aynı | Hayvan gölgelendiricisi |

## 8. 28o sürü ve topçu arabası

| Kare | Görünen | Ağırlık | Önceye göre | Olası kök |
|---|---|---|---|---|
| `28o_sonra_suru_yakin` | Süslü çadırın kapısından öküz gövdesi çıkıyor (≈ x 1010-1080, y 620-700); soldaki beyaz çadırın eteğinden öküz başı çıkıyor (≈ x 95-135, y 690-725), bir çift çadırın arkasında yarı gömülü (≈ x 230-340, y 585-650) | AĞIR (iç içe) — **önceden de vardı, hâlâ kötü** | Aynı | Sürü ızgarası çadır konumlarını dışlamıyor |
| `28o_sonra_suru` | Aynı kusur uzaktan: çadır (≈ x 350-490, y 580-715) ve (≈ x 790-910, y 460-590) sürünün ortasında, çiftler çadıra değiyor | AĞIR — **önceden de vardı** | Aynı | Aynı |
| `28o_sonra_suru_yakin` | Gülle arabasının kasasında, güllelerin arasında bir sürü öküzünün sırtı görünüyor (≈ x 1195-1340, y 720-785) | AĞIR (iç içe) — **önceden de vardı** | Aynı | Araba sürü alanının içine konmuş |
| `28o_sonra_suru_yakin` (≈ x 1050-1400, y 700-900), `28o_sonra_topcu_araba1`, `_suru` | Gülle arabasının kendisi kutu: düz turuncu levhalar, disk tekerlek, köşeli beyaz küreler, dokusuz | AĞIR (KUTU YASAĞI) — **önceden de vardı**; bu tur yalnız öküzünü değiştirmiş | Aynı | `_gunners_camp` Dressing kutuları |
| `28o_sonra_topcu_araba1` (≈ x 515-630, y 520-600), `_topcu_araba2`, `_suru` (≈ x 1110-1235, y 625-720) | Arabanın yeni öküzleri: koyu kahve, dokusuz görünen düz yüzeyler, bacak uçları sivri, altlarında gölge yok (yere basmıyor gibi), ok ince düz çubuk. Araba düz turuncu, öküz koyu: aynı nesnede iki üslup | AĞIR | Daha iyi (beyaz kutu hayvan gitti) ama sorun bitmedi | En uzak pişmiş katman yakın mesafede kullanılıyor; Dressing ağı gölge düşürmüyor |
| `28o_sonra_hayvan0_34` | Aynı karede üç ayrı öküz görünüşü: önde dokulu kahraman çift, arkada soluk bej sürü, sağda (≈ x 1160-1280, y 330-400) kapkara-kahve düz çift | ORTA (TEK GÖRSEL DİL) | Daha iyi | Üç ayrı kod yolu, üç ayrı renk/katman ayarı |
| `28o_sonra_hayvan0_34`, `_hayvan1_yan` | Kızak kütükleri: yan yüzde enine kaplan şeritleri, alın yüzünde benekli gürültü (yan karede ≈ x 1250-1600, y 420-610); kızak tabanı düz turuncu tahta (kutu) | AĞIR | Tartışmalı: önce dokusuz düzdü, şimdi bozuk dokulu | Üç düzlemli eşleme silindirde düzlem geçişlerinde şerit yapıyor; ölçek çok sık |
| `28o_sonra_suru_yakin` | Sürüdeki bütün çiftler aynı duruşta, kopya; boyunduruk çerçeveleri beyaz altıgen | HAFİF | Aynı | Çoklu ağ örneklemesi |

## 9. Bölüm 2: at sırası ve kızak

| Kare | Görünen | Ağırlık | Önceye göre | Olası kök |
|---|---|---|---|---|
| `2_sonra_at_sirasi` | Önce ve sonra kareleri aynı bakış değil (önce: atlar yakında, gemi arkada; sonra: başka yön, atlar uzakta, yarısı selvi ve çalının arkasında). Karşılaştırma yapılamıyor, iddia doğrulanamıyor | AĞIR (kanıt) | — | Kare aracı at düğümünü bulamayıp başka bakış kurmuş olabilir |
| `2_sonra_at_sirasi` (≈ x 725-1010, y 350-580) | İki at birbirinin içine girmiş (gövdeler üst üste), ön bacaklar yeşil çalının içinde; atlar tek ton koyu kahve, eyer ve koşum aynı renk, ayrıntı okunmuyor | AĞIR (iç içe) | İç içelik önce yoktu (atlar yan yana ayrıktı); üslup olarak daha iyi | Pişmiş at aynı kazığa iki kez ve çok yakın konmuş; çalı serpiştirmesi at alanını dışlamıyor |
| `2_sonra_hayvan1_34` (≈ x 380-500, y 390-580) | Selvinin arkasındaki at düz kahve, dokusuz görünüyor; yanındaki dokulu öküzlerle aynı dilde değil | ORTA | Daha iyi (Quaternius gitti) | Pişmiş at köşe renkli katmanda, doku yok |
| `2_sonra_kizak_on` (≈ x 0-730, y 580-900), `2_sonra_hayvan1_yan` (≈ x 1180-1420, y 480-600) | Kızak kütükleri benekli gürültü dokusu, alınları düz krem ve halkasız; hemen yanındaki kızak yolunun düz turuncu kütükleriyle aynı karede iki ahşap üslubu | AĞIR (TEK GÖRSEL DİL) | Tartışmalı; kendi içinde dokulu ama çevresine uymuyor | Kağnı dokusu bölüm 2'nin düz boyalı kerestesine yabancı |
| `2_sonra_kizak_on` | Kütüklerin üstünde beyaz düz tahta çıtalar (≈ x 10-215, y 800-840 ve x 410-555, y 610-635), dokusuz kutu | ORTA (önceden de vardı) | Aynı | `_sled_model` |
| `2_sonra_kizak_arka` | Öküzler kalabalığın tam ortasında; adamın eli öküzün sırtında, arkadaki yeniçeri öküzlerin arasında (≈ x 590-660, y 240-300). Sağ altta düz krem küp sandıklar (≈ x 1310-1520, y 465-705) | HAFİF / küpler ORTA (önceden de vardı, hayvan değil) | Aynı | — |
| `2_sonra_hayvan1_34` | Ölçek: öküz cidagosu yanındaki adamın göğüs-omuz hizasında; makul | — | Aynı | — |

## 10. 35o kağnı ve top

| Kare | Görünen | Ağırlık | Önceye göre | Olası kök |
|---|---|---|---|---|
| `35o_sonra_kagni_top` | Namlu ağzı artık ilk kağnının korkuluğunda değil; soldaki işçi topun dışında: GİDERİLMİŞ | — | Düzeldi | — |
| `35o_sonra_kagni_top` (≈ x 1150-1195, y 345-420) | Topun arka ucunun hemen dibinde bir işçi, başı kulpla aynı hizada; içinde değil ama değiyor görünüyor | HAFİF | Aynı | Top 0,7 m geri alınınca arka uç işçiye yaklaşmış |
| `35o_sonra_kagni_top` | Çekme halatları yerde keskin köşeli zikzak beyaz çizgi (≈ x 1050-1600, y 690-890), halat gibi değil | ORTA (önceden de vardı) | Aynı | Çok parçalı düz doğru halat |
| `35o_sonra_yat_kagni_top` | Sakallı usta ile işçi üst üste (tam boyda ≈ x 1940-2060 → küçültülmüş çiftte sağ yarı x 975-1030, y 230-300); yerde düz mavi su çokgenleri | HAFİF (hayvan değil) | Farklı | Sahne zamanlaması |

## 11. Bölüm 24

| Kare | Görünen | Ağırlık | Önceye göre | Olası kök |
|---|---|---|---|---|
| `24_sonra_topcu_araba0/1/2`, `uzak_70`, `uzak_300`, `hayvan0_*` | Karelerin hepsi yoğun sis; hiçbirinde hayvan ya da topçu arabası görünmüyor. "24'te kutu hayvan 0" görüntüyle doğrulanamıyor, yalnız metin dökümüne dayanıyor | ORTA (kanıt) | Aynı | Bölüm 24 sisli; kare açıları 28o'dan kopyalanmış, 24'te karşılığı yok |
| `24_sonra_oyuncu` | Önce ve sonra oyuncu karesi farklı bakış | HAFİF | — | — |

---

## Yardımcının iddialarından doğrulanmayanlar

1. "Yatan öküzde ters üçgen dışarıdan görünmüyor": diz kıvrımlarında kara çizgi olarak görünüyor.
2. "Koşumlu yatış kabul karesi stüdyoda": bölüm karesi yok; 35o `yat_*` kareleri gündüz ve ayakta.
3. "Bütün sonra karelerinde tek üslup": döküm kutu/prosedürel hayvan saymıyor olabilir ama gülle arabası, kızak tabanı, kütük dokusu ve ok uzantısı aynı karede ikinci bir dil.
4. "28o sürü gerçek don tonları": karede tek ton.
5. "Bölüm 2 at sırası": sonra karesi başka bakıştan, karşılaştırılamıyor.
6. "24": kareler boş.

## Gerçekten düzelenler

Yatan öküzün gövdesi yerde ve sağrı dengeli; kuyruk artık dik değil; zincir halkalı ve sarkık, boyunduruk ortasından çıkıyor; ok boyunduruğa ulaşıyor; boyunduruk kolu yandan boyna girmiyor ve yanaktan boyna inmiş; açık don beyaza patlamıyor; turuncu boyunduruk gitti; 28o beyaz kutu öküz ve bölüm 2 Quaternius atı kalktı; top namlusu korkuluktan, işçi topun içinden çıktı.

---

## EN ÖNEMLİ 8 (sırayla)

1. **Boyunduruk hâlâ yüzü çerçeveliyor** (`2_sonra_hayvan1_34`, `sonra_takim_on`, `sonra_kosum_yat_on`): G30b'nin açık ret sebebi; kemik beyazı renk daha da görünür kılmış. Konumu değil halkanın biçimini (dar, yuvarlak kesitli kol) değiştirmek gerek.
2. **28o sürüde iç içe girme** (`28o_sonra_suru_yakin`): öküz çadır kapısından ve eteğinden çıkıyor, bir öküz gülle arabasının kasasında. Önceden de vardı, dokunulmamış.
3. **Gülle arabası kutu, yeni öküzleri düz/sivri/gölgesiz** (`28o_sonra_topcu_araba1`, `_suru`): KUTU YASAĞI ve tek karede üç öküz üslubu.
4. **Ok uzantısı** (`35o_sonra_kagni_zincir`, `_boyunduruk_yan`, `sonra_takim_ok`): farklı dokulu, kırık açılı prosedürel çubuk; sağrıya saplanıyor görünüyor.
5. **Kütük dokusu** (`28o_sonra_hayvan1_yan`, `2_sonra_kizak_on`): kaplan şeritli/benekli; bölüm 2'nin düz turuncu kerestesiyle aynı karede iki dil; kızak tabanı ve çıtalar kutu.
6. **Yatan deve** (`sonra_yat_deve_yan`, `_on`): gövdede kara boşluk, kara yüzlü dik levha, sivri üçgen, bacak okunmuyor.
7. **Kanıt eksikleri**: 35o'da koşumlu yatış karesi yok (öküzler ayakta, üstelik odun yığınının içinde); bölüm 2 at sırası karesi başka bakış ve atlar birbirinin ve çalının içinde; 24 kareleri sis.
8. **Yatan öküz artıkları ve renk**: kuyruk dümdüz ve ucu havada, diz kıvrımında kara çizgiler; kahve don turuncuya kaymış, üç açık don aynı, sürü tek ton.

# Komşu kusurları (tek liste, P6 tutar)
Kaynak: ara 11 ve ara 12 kör turları (R, Q), tezgâh ölçüleri. "Açık" iki ara sürerse sahibine yeniden yazılır.

| # | Sahip | Kare | Kusur | Tarih | Durum |
|---|---|---|---|---|---|
| 1 | P1 | 3_tas | Yakın taş kil gibi: iri yontu yüzü az, tane eşit (`ince_kis` 0,55 → 0,10, `yon_guc` 1,15 → 1,9 tezgâhta belirgin iyi geldi; P1 gövdesine öneri) | 23 Ara | açık |
| 2 | P1/P5 | 1, 2, 5 | Gölgede döşemenin güneş/gölge oranı 5,2–5,8 (istenen 3,5–4,5); kalan kol `skm` / `ack` | 23 Ara | açık (P5 yazdı) |
| 3 | P2 | 2, 7, 8 | Tuğla kuşakları düz koyu bant; uzaktan çizgi | 23 Ara | açık |
| 4 | P2 | 1, 7 | Taş sırası düzenli yineleniyor (aynı boy, aynı aralık) | 23 Ara | açık |
| 5 | P4 | 4, 5, 1 | Dökülen sıvanın ağzında kalınlık yok, yama kenarı çizgi | 23 Ara | açık |
| 6 | P4 | 1 | `ev31_11_12` kalkan duvarı (sol üst) düz, taş yüzleri tek düzlem; (215, 404)'te kare delik | 23 Ara | açık |
| 7 | P4 | 1, 5 | Cephe boyaları doygun (turuncu, mavi-yeşil), geniş sıva alanı boş | 23 Ara | açık |
| 8 | P4 | 4 | Örülü nişte tuğlalar silindir gibi (`ev31_03`, (−4,54; 1,66; −23,49)) | 23 Ara | açık |
| 9 | P4 | 5, 6 | Mavi lento, daire-artı işareti, tek kiriş, kömür ucu | 23 Ara | oyunda geçici kapandı (`ev_son.py`); P4 kendi parçasında yapınca kalkar |
| 10 | P4 | 1, 2 | İs lekesi mavi-siyah | 23 Ara | oyunda geçici kapandı (`doku.py` `is_isit`) |
| 11 | P5 | 1, 5 | Oluk ve bordür cetvel gibi düz | 23 Ara | P5 kapattı (a732c70d), ara12b'de alınacak |
| 12 | P5 | 1, 2 | Gölgede derz dipsiz siyah yarık (`yol_derzk31`) | 23 Ara | açık (P5'in 39. tur notu) |
| 13 | P6 | 1 | Sağ öndeki ateş güneşli duvarın önünde kayboluyor | 23 Ara | kapandı (gölgeye taşındı) |
| 14 | P6 | 1, 2, 6, 7 | Kemerin ucu soluk, boş | 23 Ara | kapandı (`varis.py`: yol, dut, iki servi, beş çadır, çit, ince duman) |
| 15 | P6 | 1 | Cadde boş, insan yok | 23 Ara | kapandı (`ist3d_halk.gd`: altı kişi, bir eşek) |
| 16 | P6 (P3'ten) | 1, 7 | Kapı üstü dişleri başlıksız | 23 Ara | kapandı (`kapi_bas.py`: sekiz dişe başlık, başlıksız 0) |
| 17 | P6 (P3'ten) | 2, 8 | Kapı kanadının mil aralığı; kemer ağzı taşları bindirme | 23 Ara | açık |
| 18 | P6 | 1_gece, 7_gece | Gece dumanı hacimsiz | 23 Ara | karnı ateşten ışık alıyor; ara 12a'da bakılacak |
| 19 | P4 | 4_cephe | Kapı açıklığının içi karışık (raf, testi, duvar iç içe); iki göz de "mekân okunmuyor" (950,820) | 23 Ara | açık, `4_cephe`yi 6,5'te tutan iki kusurdan biri |
| 20 | P4 | 4_cephe | Dökük sıvanın ardındaki taşlar dev, düz; derzleri simsiyah, geniş, harçsız (330,460) | 23 Ara | açık, öbürü |
| 21 | P4 | 5_sacak | Sağ alttaki sıva kırığının içi düz bej, örgü yok (1785,970); kırık ağzı kâğıt kesiği | 23 Ara | açık |
| 22 | P1 | 3_tas | Yeni gövdede taş yüzünde ince kumlu gürültü (B); yontu ölçeği her taşta aynı, "dövme bakır" (8, 11, 6) | 23 Ara | açık |
| 23 | P6 | 8, 2 | Tonoz ile ön kemer dikişi testere dişli; tuğla şeridi birden bitiyor | 23 Ara | sürüyor |
| 24 | P6 | 2, 6, 7, 8 | Pencere ve kapı üstü ardı bordo levha | 23 Ara | kapandı (ara 12b: gündüz dumanı kızıllanmıyor, levha nötr sıva) |
| 25 | P6 | 1_gece | Sağ üçte bir kapkara (ateş sola geçince) | 23 Ara | kapandı (ara 12b: ev meşalesi, iki gözde +0,5) |
| 26 | P6 | 7_gece, 1_gece | Duman kulenin önünde kara delik | 23 Ara | hafifledi (ara 12b); yangının kızıllığı kısıldı, yeniden bakılacak |
| 27 | P6 | 3_tas | Taş üst kenarında yırtık şerit; toprakta siyah tahta; uzaktaki eski sur düz | 23 Ara | sürüyor |
| 28 | P2 | derleme | `cikti/parcalar.json` tur 33'te kalmış: 76 md5 tutmuyor, `sur_dis_f`/`sur_dis_g` yok; dizim onları kullandığı için birleştirme duruyor | 23 Ara | kapandı (P2 6faabd06, 118 özet tutuyor) |
| 29 | P2 | 3_tas, 7, 1 | Yan yana cetvelle kesilmiş düz taş ile kabarık taş (1085,405), (890,400); kapı ve kule örgüsü fazla düzgün, yıpranmasız | 23 Ara | kapandı (tur 35 ağı; 3_tas iki gözde +1 / +0,5) |
| 30 | P4 | 1, 5, 2 | Ev cepheleri kutu: geniş boş sıva, cetvel gibi köşe, yapıştırılmış kırık; iki gözün de ortak 1. kusuru (+0,4 bekliyorlar) | 23 Ara | ara 15: P4'ün 15. tur paketi (7f2e389f) oyunda, tur W'de bakılacak |
| 31 | P8 | 7_aksam, 7_gece | Bulut pul pul, eşit boyda fırça lekesi; damga tekrarı | 23 Ara | açık |
| 32 | P5 | 6, 2 | Döşeme "dövülmüş plastik" gibi eş pürüzlü (B); geçitte küçük taşlar üst üste | 23 Ara | açık; tur 42 zeminiyle yeniden bakılacak |
| 33 | P2 | 2, 2_aksam | Sağ kulenin köşesinde (x 3,6; y 4,0) kırık taşın yeri koyu üçgen yama okunuyor, iki gözde de; kırık yüz (moloz katmanı) konmalı, altındaki harç düzlemi görünüyor | 23 Ara | ara 15: P6 üç deliğe kırık taş oturttu (`bolge.KOPUK`); P2 asıl parçada düzeltince kalkar |
| 34 | P1 | 3_tas | Kireç katmanındaki kıvrık fosil çizgisi yakın taşta "tel, saç" okunuyor (iki göz) | 23 Ara | P6 o taşın doku yerini kaydırdı; doku P1'in |
| 35 | P6 | 1, 2, 7 | Duman topak topak ve sert kıyılı, gece kulenin önünde kara oyuk; gündüz yıkık evin üstünde gece göğü gibi | 23 Ara | sürüyor (ara 14) |
| 36 | P6 | 2, 7 akşam/gece | Meşale kemerin tuğla kuşağına biniyor, alevi küçük ve yassı | 23 Ara | sürüyor (ara 14: kule yüzüne alındı) |
| 37 | P6 | 2, 7 akşam/gece | Meşale yeniçerinin tam üstünde: "külahı yanıyor" (iki göz) | 23 Ara | ara 15: nöbetçi 80 cm kaydı |
| 38 | P6 | 3_tas, 2 | Köşedeki hazır döküntü taşları yarı saydam; duvar dibi cetvel gibi; siyah kalem çatlak | 23 Ara | ara 15: yuvarlak bloklar, dip toprağı, çatlak taşın gölgesi renginde |
| 39 | P6 | 8_tonoz | Kanat üst köşesi kemer taşında, menteşe ucu ve üzengi "havada biten levha" | 23 Ara | ara 15: üzengi pahlı tek taş |
| 40 | P4 | 2, 6 | Kapının arka tahtası evin eğriliğine uymuyor, öndeki tahtaları 2–4 mm deliyor (koyu üçgen) | 23 Ara | P6 2 cm içeri aldı; P4 paketinde düzeltmeli |
| 41 | P4, P1 | 4, 5 | Sakin sıva kireç katmanı 2'yle veriliyor: gölgelendirici onu taş sayıp keski izi basıyor. P6 palet 70'i sıva imi yaptı; doğrusu ayrı bir sıva katmanı | 23 Ara | açık |

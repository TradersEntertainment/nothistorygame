extends Node3D
## G25 "DERİ" KATMANI: yordamsal bebeğin (Person / Soldier / Hikmet, CharKit parçaları + Rig) üstüne kadro modeli
## (assets/models/g/kadro/<ad>.glb: Tripo biped iskelet, 41 kemik, T-poz dinlenme, +X'e bakar) giydirir.
## Bebeğin ağları GİZLENİR, pivotları kalır: oyun mantığı, eklentiler (alet, kalkan, yük), look_at, Unclip, denetimler
## pivotlara bakmayı sürdürür. Model rig.body pivotunun çocuğudur (yürüyüş inişi, oturma, eğilme gövdeyle gelir).
##
## Hareket iki katman:
##   1. Gövde animasyonu: kişi yalnız yürüyor/koşuyor/duruyorsa (iş, jest, kilit, kalkan, eşya, konuşma yok) modelin kendi
##      walk/run/idle/standing_relax/look_around animasyonu (yürüyüş hızı Rig.speed'den; doğal hız modelden ölçülür).
##   2. Rig aktarımı: geri kalan her şey. Pivot dönüşleri kemiklere aktarılır (T-poz → "kollar aşağı" başvuru pozu başta
##      bir kez); kol ve bacak iki kemikli IK ile bebeğin el/bilek noktasına uzanır (eşya pivotta kalır, el ona gider).
##   Aktarım karenin EN SONUNDA (RenderingServer.frame_pre_draw; başsızda bir sonraki karenin process_frame'i): Rig'den
##   sonra pivot yazan tween'ler, OarGrip, Slipway, Yığılma, Gunner... yazdıktan sonra okunur. Kişinin _process'inden
##   hemen sonra (bu düğüm kişinin çocuğu) pivotlar kaydedilir; kare sonunda farklıysa dış yazar var: katman 2.
##   İki katman arası 0,2 sn karışım.
## Bayrak: varsayılan KAPALI (bugünkü bebekler). GDERI=1 ortam değişkeni ya da --gderi=1 kullanıcı argümanı modelleri
## açar; GDERI=0 / --gderi=0 kapatır (önce/sonra kareleri).
## Modeli olmayan kişi bugünkü bebekle kalır (uyarı satırı "GDERI yok ...").

const Isik := preload("res://scripts/npc/kisi_isik.gd")
const KisiAo := preload("res://scripts/npc/kisi_ao.gd")
const Esleme := preload("res://scripts/npc/g_deri_esleme.gd")
const Kavrama := preload("res://scripts/npc/kavrama.gd")
const KolKalkan := preload("res://scripts/npc/kol_kalkan.gd")
## G31 yüz (konuşma, ifade, göz kırpma): çalışma kodu ayrı dosyada; burada yalnız kancalar
const Yuz := preload("res://scripts/npc/g_deri_yuz.gd")
const Kumas43 := preload("res://scripts/npc/g_deri_kumas.gd")
const Kucak := preload("res://scripts/npc/g_deri_kucak.gd")
const Cesit := preload("res://scripts/npc/g_deri_cesit.gd")
const AyakDenet := preload("res://scripts/npc/ayak_denet.gd")
const GAyak := preload("res://scripts/npc/g_ayak.gd")
const Durus := preload("res://scripts/npc/g_deri_durus.gd")
const Hiz := preload("res://scripts/npc/hiz.gd")
var _yerel: Object = Hiz.al()      # HIZ 44: yerel (C++) yol; null: aşağıdaki GDScript aynen
## Çimdikte parmak uçlarının kâğıt kenarından içeri girişi (m). 1,2 cm'de uçlar kenarı ancak yalıyor, kıvrık parmaklar
## kâğıdın altında yumruk gibi kalıyordu (0.99.141 Fable: "kâğıt parmakta değil, elin üstünde havada").
const CIMDIK_ICERI := 0.03
## Okunan yaprakta (Rig.hold_item read, _oku_cimdik) parmak uçlarının kenardan en az girişi (m). Çimdik noktası
## CIMDIK_ICERI'deyken 9 cm'lik kartvizitte iki elin uçları 3 cm arayla kartın altında üst üste biniyordu (3, Hikmet)
const OKU_ICERI := 0.012
## Okuma çimdiğinde bilek en çok OKU_BILEK kırılır; aşanın en çok OKU_SAPMA'sı uçların yüzlere tam değmesinden ödünle
## karşılanır (rad: 30° ve 20°)
const OKU_BILEK := 0.52
const OKU_SAPMA := 0.35
## Okunan yaprakta çimdiğin yan kenar boyunca yeri: ortadan aşağı, kenar boyunun bu katı kadar (alt kenardan %20 yukarıda)
const OKU_ALT := 0.3
## Bundan küçük okunan kart (en uzun kenar, m) tek elle okunur (_kucuk_okunan)
const OKU_KUCUK := 0.12
## Okunan yaprağın göze bakan yüzünün normali, eşya düğümünün (gövde çatısı) uzayında: Rig.hold_item read'in -55°
## eğimindeki yatık yaprağın (kartvizit, poliçe, tezkire) +y yüzü
const OKU_YUZ := Vector3(0.0, 0.5736, -0.8192)
## Okunan eşyanın omuzların ortasından inişi ve üst kenarının omuzlardan en az aşağıda kalışı (omuz yüksekliği başına)
const OKU_INIS := 0.09
const OKU_UST := 0.04
## İnce okunan yaprakta (kalınlığı OKU_INCE'den az: form, kartvizit) üst kenar omuzdan değil başın kemiğinden ölçülür: en
## az OKU_BAS kadar altında (m). inceleme15 (10a/12 Fatih ve Nihat okuma, iki puanlayıcı 5–6: "kâğıt bel hizasında"):
## omuzlardan OKU_UST × omuz yüksekliği + yarı boy inen formun ortası 1,25 m'deydi (omuz 1,43, baş 1,50), alt kenarı kemerin
## altında (1,13); baştan 3 cm'de orta 1,31, alt kenar kemerin üstünde. Kitap, telefon, 1 cm'lik oturan/bekleyen kâğıdı ve
## mühürlü mektup (1,2 cm) OKU_UST'te kalır: kitap çocukta yüzü örtüyordu (Edirne), mektup OKU_INIS'le zaten göğüste
const OKU_BAS := 0.03
const OKU_INCE := 0.008
## Model malzemesi/ölçü sürümü (kalabalık önbelleği bunu okur: Faz C)
const SURUM := 2
## Katmanlar arası karışım süresi (sn)
const KARISIM := 0.2
## W19 K1 (adım 1; sahibi: "el kol hareketleri bozuk"): ayakta duranın katman 2'den 1'e dönüşü (satır sonu, tepki ve eşya
## bitişi) ve konuşmaya giriş (1'den 2'ye, kilitsiz) uzun karışımla. KARISIM 0,2 doğrusalda (15 fps'te 3 kare) satır sonunda
## el jest pozundan Tripo idle'a 2,3-4,0 m/s, satır başında 1,3-2,2 m/s çakılıyordu (st/deneme, fatih/nihat2/biz_erkek4/
## asker_yeniceri/buro_riza; w18 jo_once3 2,8-4,2). 0,45 sn smoothstep: ağırlık eğrisi ilk ve son karede hızsız. Tepki,
## stamp, eşya ve iş girişi 0,2'de kalır (0,5 sn'lik genel girişte stamp el tepesi 1,84 m'den 1,11'e iniyordu, w18 dv x1);
## yürümeye geçen alt bedenin dönüşü de 0,2 (bebek yürüyüşüyle Tripo walk'ın karışımı uzarsa ayak kayar). KARISIM'a bağlı
## öbür işler (_ayak_ek, _hip_ofs, boşta klip geçişi) değişmez. Kapatma: GDERI_GECIS0=1
const KARISIM_21 := 0.45
const KARISIM_KONUS := 0.45
## W19 K1 (tur 2): ayakta, kol dinlenmesi beklendikten sonra kolların 2->1 karışımı. Bebeğin dinlenme kolunda el Tripo idle
## elinden ~18 cm önde: 0,45 sn smoothstep'te satır sonu kare başı 0,025/0,026 boy (ölçüt <= 0,022; w19 k1v2 nihat2 son1,
## asker son3)
const KARISIM_KOL21 := 0.6
## W19 K1: satır bittiğinde bebeğin kolu jestten dinlenmeye inene dek (jest ağırlığı sönmüş, kol yanda, dirsek açık) KOLLAR
## katman 2'de kalır (_w2k), en çok bu kadar sn: önce katman 0,2 sn'de dönüyor, bebeğin kolu henüz jestteyken (jr 0,78) Tripo
## idle'a karışıyordu (w18 d g0 #64-#67). 1,5 sn'de bebeğin dik sarkık kolu görünüyordu (w18 dv g1s #72-#78); jest ağırlığı
## JEST_SONUS 0,9'da söner. Alt beden (bacak zincirleri, Pelvis, bacak bükülmeleri, model yüksekliği) beklemez, HEAD'deki
## gibi hemen katman 1'e döner: tüm beden beklediğinde satırdan sonraki <=1,45 sn içinde yürüyenin 2->1'i yürüme başına
## kayıyor, _ayak_kilit geç açılıyordu (el 2,6-3,2 -> 3,2-4,3 m/s, ayak 15,6-20,7 -> 24,3-33,1 cm; w19 k1v1
## st/m_p_yuru30_nihat2). Gövde (Waist, omurga, boyun, baş, köprücük) kollarla bekler: yalnız kollar beklediğinde omurga ve
## köprücük Tripo'ya dönerken bebek yerel kolu omuzla birlikte savruluyor, satır sonu el 0,45'ten 0,85-0,91 m/s'ye çıkıyordu
## (w19 k1 st2/p3_konus fatih 5,07-5,33 ve 5,87-6,07, iki ayrı tepe)
const KOL_DINLEN_EN := 1.0
static var _GECIS := not OS.has_environment("GDERI_GECIS0")
## W19 K1 (adım 2): yürürken konuşan katman 1'de (Tripo walk; Rig yürüyüşte jest yapmaz, yürüyüş dalı jestten önce döner).
## Katman 2'de bebeğin salınımı modele geçiyordu: kadans 1,5 kat hızlı (kol periyodu 0,76 sn, Tripo 1,13), kol gövdeye
## yapışık (yana 0-3°, Tripo 13-20°), dirsek donuk; konuşma başlayınca kol 0,2 sn'de daralıp ritmi değişiyordu (w18 b dyn
## t0_biz_erkek4 yuru_konus). Kapatma GDERI_YURUKONUS0=1
static var _YURUKONUS := not OS.has_environment("GDERI_YURUKONUS0")
## W19 K1 (tur 2, adım 2): yürürken konuşup konuşarak duranın alt bedeni (bacak, Pelvis) satır boyunca katman 1'de kalır,
## yalnız gövde, baş ve kollar katman 2'ye geçer (kol_ayri yolu). Duruşta alt beden 1->2'ye geçince Tripo walk->idle (29 cm)
## üstüne bebek ayağı ile Tripo ayağı arasındaki karışım (~9 cm) ve katman 2 bacak IK açılması (15 cm) biniyordu: konuşarak
## duruşta ayak 21,3/31,0 -> 37,0/53,7 cm (w19 k1v2 st/p_yuru_b0.3, biz_erkek4/nihat2). Böyle duruş konuşmasız duruşla kare
## kare aynı: 52,4/30,9 cm, HEAD'in konuşmasız duruşu da 52,4/30,9 (w19 k1 st3/r2_yuru_b3, st3/a_sessiz; HEAD'in konuşan
## 21,3'ü adım 2'nin kaldırdığı bebek yürüyüşünden). Kapatma GDERI_KONUSDUR0=1
static var _KONUSDUR := _GECIS and _YURUKONUS and not OS.has_environment("GDERI_KONUSDUR0")
## W19 K1 (tur 2, adım 2): yürüyen konuşan yalnız yürüme klibi yer hızını karşılayabilen modelde katman 1'e geçer (klibin
## doğal hızı m/sn). Fatih'in walk klibinde kök kayması var (doğal hız 0,07 m/sn; 158 modelin öbürleri 0,85-1,36, w18 b
## esik_hepsi.txt): Tripo walk 2,2 kat tavanda döner, döngü sonunda iki ayak 2,5-2,8 m geri sıçrar (w19 k1v2 p_yuru, 2,3 sn'de
## 667 cm; HEAD'deki bebek yürüyüşüyle ~10 cm). Böyle model konuşarak yürürken HEAD gibi katman 2'de; adım 9 klibi onarınca
## doğal hız düzelir, istisna kendiliğinden açılır
const YURU_DOGAL_EN := 0.5
## Başvuru: kişinin baş kemiği hizası = rig.head pivotu − bu kadar (Person 1,58 → 1,43; Hikmet 1,50 → 1,35)
const BAS_ALT := 0.15
## Yordamsal bebeğin bileği ile tabanı arası (Ayak.TABAN)
const RIG_TABAN := 0.0765
## G27 kafa tepesi kestirimi (olcek_olc ölçümü, 92 model): Tripo modelleri en üst noktası 1 birime gelecek biçimde
## ölçeklenmiş; şapkasız (ya da yalnız saçlı) modellerde tepe / Head kemiği yüksekliği 1,19–1,23. Oran KAFA_SAPKA'yı
## aşıyorsa tepe şapkadır (börk 1,39, kavuk 1,37, fes 1,25, taç 1,24): şapkasız tepe = Head × KAFA_ORAN. Çocuk
## modellerinde baş gövdeye göre iri: KAFA_ORAN_COCUK.
const KAFA_ORAN := 1.215
const KAFA_ORAN_COCUK := 1.28
## Çocuk modelinin boyu yetişkin hedefinin bu kadarı (kuran dosyanın kişi ölçeği ayrıca uygulanır: Radu 0,86)
const COCUK_BOY := 0.8
const KAFA_SAPKA := 1.235
## Bebeğin kafa tepesi baş pivotunun bu kadar üstünde (CharKit.face: r 0,2 × baş y oranı ≈1,06; person.gd)
const BEBEK_KAFA := 0.212
## Yürüme / koşma eşikleri (m/sn, 1,8 m kişi): Rig'in yürüme eşiği 0,35; koşuya geçiş modelin doğal hızlarının ortası
const YURU_ESIK := 0.35
const YAVAS_ESIK := 0.12
const KOSU_ESIK := 1.55
## W19Y (plan adım 10) KOŞUYA GEÇİŞ modelin kendi doğal yürüme hızına bağlı (KOSU_ESIK yalnız GDERI_ESIK0 geri dönüşü): walk'tan
## run'a v > KOSU_GIR × v_walk, [KOSU_ESIK_ALT, KOSU_ESIK_UST] içinde; run'dan walk'a giriş eşiğinin KOSU_CIK / KOSU_GIR'i
## (histerezis). Eski sabit eşik ölçeğin içindeki ŞAPKA boyuna bağlıydı (yetişkinin şapkasız boyu hep ~1,79 m): 158 modelin 79'u
## Stage.approach'ın 1,6 m/sn'sinde run'ı 0,50 hızla oynatıyordu (ağır çekim koşu: üst kol öne-arka 88°, dirsek 18-109°; w18 b
## esik_hepsi.txt). 2,0 × v_walk'ta (158 model: eşik 1,71-2,72 m/sn; klip_dongu) walk oynatma hızı en çok 2,0, eşiğin üstünde run
## en az 0,56; kıskaç _v_walk bozuk ölçülürse (Fatih'in kök kaymalı klibi 0,07 m/sn) eşiğin çökmesini önler. Karşılaştırma _v_suz ile
const KOSU_GIR := 2.0
const KOSU_CIK := 1.75
const KOSU_ESIK_ALT := 1.7
## Üst sınır planın 2,8'i değil 2,72: 158 modelin ölçütü eşik <= 2,72; v_walk'ı 1,37 olan iki model (asker_yeniceri_mavi, kasim)
## 2,0 ×'te 2,74'te kalıyordu. 2,72'de bu ikisinde walk en çok 1,98 hız, run girişte >= 0,55 (klip_dongu)
const KOSU_ESIK_UST := 2.72
## Eşik karşılaştırmasının hızı Rig.speed'in V_SUZ_T (sn) zaman sabitli süzülmüşü: Rig.speed sabit 1,6 m/sn'lik yaklaşmada
## 1,33-2,02 oynuyor (w18 bv); oynatma hızı (speed_scale) ham hızla kalır
const V_SUZ_T := 0.3
## W19Y (adım 10) HIZLI GİRİŞ: ham hız (Rig.speed; oynatma hızı da onunla) giriş eşiğini aşınca süzgeç beklenmez. Yalnız
## süzgeçle 2,4'e hızlanan 27-40 kare walk'ı 2,04-2,19'da, çocuk 2,0'a hızlanırken 22-36 kare 2,07-2,20'de oynatıyordu (yv2
## yv2_kos/cocuk_sabit; HEAD 4-7 kare). walk'ın oynatma hızı en çok KOSU_GIR (2,0; planın walk <= 2,0 ölçütü her karede); eşiği
## aşan hız walk'ta "aşım" olarak birikir (hız - eşik, saniyeyle; eşiğin altında geri söner) ve KOSU_ASIM'ı geçince run. Bu sürede
## ayak aşım kadar kayar (KOSU_ASIM 3 cm < ayak ölçütünün 5 cm'i). Aşımsız (ham hız eşiği geçer geçmez) giriş titreşimli 2,0'da
## (Rig.speed std ~0,2, eşik 2,19-2,35) beş modelde walk<->run 4-6 kez, el 0,23-0,30 boy/kare (w19 y olc4/titre); 3,5'e
## hızlanırken aşım 3 karede dolar
const KOSU_ASIM := 0.03
## W19Y (adım 10) KALIŞ: walk<->run değişiminden sonra KOSU_KALIS sn ters değişim yok (durma ayrı). Çocukta (v_walk 0,85-0,94)
## 1,6 m/sn eşiğe yakın: titreşimli hızda walk<->run gidip gelip el sıçratıyordu (yv2 kos2 cocuk: 4-5 geçiş, el 0,39-0,46 boy)
const KOSU_KALIS := 0.8
## Boşta klipleri (kalça sabitleme _hip_sabitle ve boşta geçişi bunlara). W19Y (plan adım 11) çeşit klipleri ölçülüp
## ALINMADI: wait (101/158) ölçülen 83 modelin hepsinde eller belde (bilek kalçanın 0,13-0,21 boy yanında), üst kol
## 32-33° yana açık ve 6 sn kıpırtısız: "kollar açık" (üst kol 25-35°) ve "donuk" şikâyetinin ta kendisi (w19 y
## olc/wait_poz.txt). fold_arms (25/158) kendi içinde kolları ~1 sn'de kavuşturur: 10 kişi 40 sn'de fold_arms'a giriş/
## çıkışta el hızı 1,54-1,86 m/sn (öbür geçişler 0,8 sn karışımla ortanca 0,32, maks 0,40), klip uzun (12 sn tutuş) olduğundan sahip
## modellerin zamanının %67'si kollar kavuşuk geçti ve kavuşukken yürümeye/konuşmaya 0,2 sn'lik çıkış çözülme sıçraması
## doğurur (w19 y olc/bk_sonra.txt). Kavuşuk tutuş (3,3-14,2 sn) el hızı 0,01-0,03 m/sn: idle'ın p95'i 0,11, look_around'ın
## 0,24-0,27; uzun karışımla yalnız tutuş evresine girilse de kollar "donuk" kalır. scratch (±90° savrulma) ve agree (jest)
## de havuza girmez
const BOSTA := ["idle", "standing_relax", "look_around"]
## W19Y (adım 11) BOŞTA HAVUZU: seçimde süren klip dışarıda kaldığı için uzun vadede seçilme payı p ∝ w(1-w); ağırlıklar
## payları idle ve standing_relax 0,375'er, look_around 0,25 (HEAD 1/3: baş ve gövde dönüşüyle en hareketli klip;
## w18 a önerisi) yapacak biçimde çözüldü
const BOS_AGIRLIK := {"idle": 0.4, "standing_relax": 0.4, "look_around": 0.2}
## W19Y (adım 11) BOŞTA GEÇİŞİ: klipler arası karışım (klip saniyesi). HEAD'de 0,2 sn karışım + rastgele evreye atlama ve
## aynı klibin kendine sarması: 10 kişi 40 sn'de klip değişiminden sonraki 1 sn'de göğse göre el hızı ortanca 1,04, maks
## 1,69 m/sn. Plandaki 0,8 sn (w18 a) üç yerleşimde ortanca 0,30-0,33 (ölçüt <= 0,3); 1,0 sn: 0,27-0,28, maks 0,44-0,49.
## Godot 4.4 karıştırıcısı dönüşleri dinlenme pozuna göre sırayla çarptığı için iki klip arası karışım yolu iki klibin
## dışına taşar (el ~2 cm) ve karışım ortasında yeni play() örneklerin sırasını değiştirip tek karede sıçratır (1,5-3 m/sn):
## boşta klibi karışım bitmeden değişmez (_bos_t en az (BOS_KARISIM + 0,5) / hız)
const BOS_KARISIM := 1.0
## Yeni klibe girilecek evre klibin ilk EVRE_ILK'inden seçilir (kalan süre karışımdan uzun olsun, bitişe çarpmasın)
const EVRE_ILK := 0.6
## Klip seçiminde yanındaki (KOMSU_R m içinde) katman 1 kişilerin oynattığı klipler, başka seçenek kaldıkça seçilmez
const KOMSU_R := 2.5
## Kalıcı geri dönüş bayrakları (W19Y): GDERI_DONGU0 (adım 9 döngü düzeltmesi), GDERI_ESIK0 (adım 10 eşik: eski sabit
## 1,55 × ölçek/1,8, ham hızla), GDERI_GECIS0 (adım 11 bütünüyle: HEAD geçişi ve seçimi), GDERI_BOSCESIT0 (yalnız
## havuz: üçlü eşit ağırlıkla, geçiş yeni), GDERI_KOSUCIKIS0 (adım 13: koşudan çıkış hep KARISIM), GDERI_DIKIS0 (adım 9
## yalnız açık döngü dikişinin yeniden zamanlanması), GDERI_HIZLIGIR0 (adım 10 yalnız hızlanırken aşımla koşuya giriş ve walk 2,0 tavanı),
## GDERI_KOSUKALIS0 (adım 10 yalnız walk<->run kalış süresi), GDERI_KOMSUERTE0 (adım 11 yalnız komşu klipleri doluyken geçişi
## erteleme), GDERI_LASONUM0 (adım 11 yalnız look_around üst kol sönümü), GDERI_SALINIM0 (katman 1'de bebek gövdesinin adım
## salınımı modelden çıkarılmaz). Hepsi birlikte HEAD davranışı
static var _dongu0 := OS.has_environment("GDERI_DONGU0")
static var _esik0 := OS.has_environment("GDERI_ESIK0")
static var _gecis0 := OS.has_environment("GDERI_GECIS0")
static var _boscesit0 := OS.has_environment("GDERI_BOSCESIT0")
static var _kosucikis0 := OS.has_environment("GDERI_KOSUCIKIS0")
static var _hizligir0 := OS.has_environment("GDERI_HIZLIGIR0")
static var _kosukalis0 := OS.has_environment("GDERI_KOSUKALIS0")
## Koşudan çıkış karışımının KARISIM'a en büyük çarpanı (adım 13, _cikis_karisim)
const KOSU_CIKIS_EN := 2.5
## W19Y (adım 13) HIZLI DURUŞ: koşarken süzülmüş hız ham hızın KOSU_DUR_ORAN katını aşarsa (koşudan ani duruşta 0,13 sn'de;
## 3,5 -> 1,0 m/sn ani yavaşlamada oran en çok 1,83, 3,5 -> 1,25'te 1,64) run'ın evresi dondurulur (run'ın kendi oynatma hızı 0;
## AnimationPlayer.speed_scale ve onun formülü değişmez) ve boşta klibine KOSU_DUR_KARISIM sn'lik tek karışımla geçilir. Önceki
## sürüm run'ı duruşa dek 0,50 hızda sürdürüyordu: yv2 kosdur şeritlerinde "ağır çekim koşu", kollar 0,3-0,5 sn koşu pozunda
const KOSU_DUR_ORAN := 2.0
## Dondurulmuş koşu pozundan boşta klibine karışım (sn). Doğrusal karışımda dirseğin %90 -> %10 inişi 0,8 × karışım (plan
## adım 13 ölçütü >= 0,4 sn). 0,5'te kol_dinamik kos_ani/dur2 (5 model, iniş tepeden ölçülünce) 0,37-0,43 sn: boşta klibinin
## kendi kıpırtısıyla sınırın altına düşüyordu; 0,6'da 0,8 × 0,6 = 0,48. El yolu (koşu pozundan sarkığa ~0,3-0,4 m) kare başı
## <= 0,02 boy
const KOSU_DUR_KARISIM := 0.6
## Seyreltme sınırları (m): 12 m'ye dek her kare, 22'ye dek 2, 45'e dek 3, 90'a dek 6, ötesi 10 karede bir
const SEYREK_YAKIN := 22.0
const SEYREK_UZAK := 45.0

static var _etkin := -1
## >0 iken yeni giydirme yok (kalabalık pişirme, portre ikizi)
static var kapali := 0
static var _hepsi: Array = []
static var _bagli := false
static var _bassiz := DisplayServer.get_name() == "headless"
static var _sahne: Dictionary = {}
static var _onden: Dictionary = {}      # on_yukle(cesitte=false): _kur'un load()'u diske gitmesin diye tutulan modeller
static var _hiz: Dictionary = {}
static var _malz: Dictionary = {}
static var _uyarildi: Dictionary = {}
## Ölçüm: kurulan model sayısı ve kurulum süresi (asker_olcum)
static var kurulan := 0
static var kurulum_us := 0
## Ölçüm: son karenin aktarım süresi (kare sonu, bütün modeller; µs)
static var son_us := 0
static var _son_top := 0
static var _son_say := 0
static var _tam_say := 0


## Son okumadan beri kare başına ortalama aktarım süresi (ms) ve sıfırlar (ölçüm)
static func son_ort_ms() -> float:
	var v := float(_son_top) / maxf(float(_son_say), 1.0) / 1000.0
	if OS.has_environment("GDERI_DBG"):
		print("GDERI son: kare=%d tam_hesap/kare=%.1f" % [_son_say, float(_tam_say) / maxf(float(_son_say), 1.0)])
	_tam_say = 0
	_son_top = 0
	_son_say = 0
	return v

var kisi: Node3D
var rig: Rig
var ad := ""
var model: Node3D
var skel: Skeleton3D
var ap: AnimationPlayer
var _etek43: Array = []      # KUMAŞ 43 etek kemikleri (g_deri_kumas.gd etek_iskelet)
var olcek := 1.0
var _gizli: Array = []
var _hazir := false
var _w2 := 1.0          # katman 2 ağırlığı (1: tam Rig aktarımı)
var _k1 := false
var _dis_t := 0.0       # dış yazar görüldü: bu kadar sn katman 2
var _dinlen_bekle := 0.0  # W19 K1: katman 1'e dönmeden bebeğin kolunun dinlenmesi beklenen süre (KOL_DINLEN_EN'de doyar)
var _w2k := 1.0           # W19 K1: kol ve gövdenin katman 2 ağırlığı (_w2 alt beden; _w2k >= _w2, yalnız 2->1'de geride kalır)
var _alt_kem := {}        # W19 K1: _w2 ile karışan kemikler (bacak zincirleri, Pelvis, bacak bükülmeleri); öbürleri (gövde, baş, kol) _w2k ile
var _kol_son := {}        # W19 K1: kolların son aktarım hedefi (kemik -> yerel dönüş)
var _kol_don := {}        # W19 K1: kol beklerken yürüme başladı: kolun dondurulan hedefi (boşsa canlı)
var _yuru_t := 0.0        # W19 K1: Rig yürüyüş salınımı kurduktan sonra bu kadar sn "yürüyor" sayılır
var _konus_yuru := false  # W19 K1 (tur 2): bu konuşmada katman 1'de yürüdü (durunca alt beden katman 1'de kalır)
var _alt_k1 := false      # W19 K1 (tur 2): _k1_mi'yi yalnız konuşma tuttu ve _konus_yuru: alt beden katman 1'de
var _kay_q := {}          # W19 K1 (tur 2): k1 düştüğü karede kolların son hedefi (canlı bebeğe _kay_w ile karışır)
var _kay_w := 0.0
var _anim := ""
var _bos_t := 0.0
var _bos_hiz := 1.0      # W19Y (adım 11): kişi başına boşta klip hızı (kalabalıkta aynı klip aynı hızda dönmesin)
var _v_suz := -1.0       # W19Y (adım 10): koşu eşiği karşılaştırmasının süzülmüş hızı (m/sn; <0: kurulmadı)
var _kosu_gecis_t := 9.0     # W19Y (adım 10): son walk<->run değişiminden beri (KOSU_KALIS)
var _kos_dur := false    # W19Y (adım 13): hızlı duruş sürüyor (run dondurulup boşta klibine geçildi)
var _gecis_t := 9.0      # W19Y (adım 13): son klip değişiminden beri (sn; dondurma yalnız karışım bitmişken)
var _asim := 0.0         # W19Y (adım 10): walk'ta giriş eşiğinin aşımı (m; KOSU_ASIM)
var _son_dt := 0.0       # W19Y: son güncellemenin dt'si (_kosu_mu'nun aşım birikimi)
var _rng := RandomNumberGenerator.new()
var _snap := PackedFloat32Array()
var _pivs: Array = []
var _qbs := Quaternion.IDENTITY     # iskelet uzayı → gövde (rig.body) uzayı (yalnız dönme)
var _b := {}                        # kemik adı → indeks
var _grest: Array = []              # kemik → küresel dinlenme (iskelet uzayı)
var _zincir: Array = []             # kol/bacak zincirleri
var _bas_i := -1
var _boyun_i := -1
var _hip_i := -1
var _root_i := -1
var _ayak_taban := 0.05             # model: bilek kemiği–taban (model birimi)
## G37 İKİ AYAĞIN AYRI TABANI: iskelet elle konmuş eklemlerle kurulu; bilek kemiğinin tabana uzaklığı iki ayakta farklı (158 kadro
## modelinin 48'inde 1,6-4,7 cm; Nihat sağ 0,9 sol 5,1). Ayak hesabı iki ayağa da sol bileğin yüksekliğini veriyordu: bir taban
## yürüyüşün bütün basışında 3-6 cm havada, o bacağın dizi bükük (inişte 40°, öbürü 8°: topallama); adımda ayak yere tek karede
## 7 cm düşüyordu. GDERI_IKITABAN0=1: eskisi
static var _ikitaban37 := not OS.has_environment("GDERI_IKITABAN0")

func ayak_taban(kemik: int) -> float:
	return (_grest[kemik] as Transform3D).origin.y if _ikitaban37 and kemik >= 0 and _grest.size() > kemik else _ayak_taban


## Kişinin sol ("l") ya da sağ ayağının taban payı (dünya m); ayak_denet ve GAyak bunu kullanır
func ayak_taban_yan(yan: String) -> float:
	for z: Dictionary in _zincir:
		if z["tur"] == "bacak" and z["yan"] == yan:
			return ayak_taban(z["kem"][2]) * _dunya_olcek()
	return _ayak_taban * _dunya_olcek()


## Klibin en alçak ayağı kendi dinlenme tabanından ne kadar aşağıda (model birimi; eksi: aşağıda)
## HIZ 44: klip ve model başına sabit; her karede dört metin anahtarı kurulup sözlükte aranıyordu
var _ktf_an := ""
var _ktf := 0.0

func _klip_taban_fark() -> float:
	if _ktf_an != _anim or _ktf_an == "":
		_ktf = _klip_taban_fark_ic()
		_ktf_an = _anim
	return _ktf


func _klip_taban_fark_ic() -> float:
	var l: int = _b["L_Foot"]
	var r: int = _b["R_Foot"]
	if not _ikitaban37:
		return minf(_hip_ort.get("@ayak_%s_%d" % [_anim, l], _ayak_taban), _hip_ort.get("@ayak_%s_%d" % [_anim, r], _ayak_taban)) - _ayak_taban
	return minf(float(_hip_ort.get("@ayak_%s_%d" % [_anim, l], ayak_taban(l))) - ayak_taban(l), float(_hip_ort.get("@ayak_%s_%d" % [_anim, r], ayak_taban(r))) - ayak_taban(r))
var _kalca_m := 0.44                # model: kalça yüksekliği (model birimi)
var _kalca_r := 0.66                # bebek: bacak pivotu yüksekliği (gövde uzayı)
var _yazilan: PackedInt32Array      # katman 2'de dinlenmeye çekilen kemikler
var _model_y0 := 0.0
var _seyrek := 1
var _bas_cocuk := -1
var _seyrek_t := 0.0
var _kare := 0
var _faz := 0
var _acc := 0.0
var _guncel := true
var _ton := 0           # figüran ton çeşidi (Esleme.TONLAR; 0 nötr)
var _ces := 0           # figüranın kumaş dokusu (g_deri_cesit.gd; 0 modelin kendi dokusu)
var _zorla := false     # poz_aktar: görünürlük/seyreltme atlanır
## G44 GÖRÜNÜR: gizliyken animasyon ilerliyor, aktarım yapılmıyordu; seyreltilen kişi yeniden görününce sırası gelene dek (5 kareye
## kadar) ham pozla çiziliyordu (yük taşıyanın dirseği 35-50° yanlış; 37o'da 110 kez). Görünen kişi o karede tam güncellenir; atlanan
## karede poz değişmediğinden dirsek ve etek kemikleri de yalnız tam karede hesaplanır. GDERI_GORUNUR0=1: eskisi
static var _gorunur44 := not OS.has_environment("GDERI_GORUNUR0")
var _gizliydi := true
var _bas_y0 := 0.0      # baş pivotunun ayaktaki (model başına çekilmiş) yüksekliği
var _imza := 0.0
var _son_imza := -1e9
var _ilk_yazim := true
var _rest_yazildi := false
var _hip_rest := false
var _hip_rest_p := Vector3.ZERO
var _yazilan_q: Array = []
var _boyun_q := Quaternion.IDENTITY
var _bas_rest_q := Quaternion.IDENTITY
var _v_walk := 0.9
var _v_run := 2.2
var _hip_ort: Dictionary = {}
var _hip_ofs := Vector3.ZERO
var _ayak_ek := 0.0
## Katman 1 ayak kilidi: basan ayağın dünya noktası (yoksa INF) ve bırakılırken kalan fark
var _kilit: Array = [Vector3.INF, Vector3.INF]
## G34 YERE BASMA (scripts/npc/g_ayak.gd): bacaklar modelin animasyonundan + ayak kilidi/yordamsal adım/zemin uyumu.
## _wa: bacakların animasyondan gelme ağırlığı (1: animasyon + GAyak; 0: bebeğin bacakları: oturma, çömelme, binme, iş
## pozu, sahne betiğinin oynattığı bacak). Katman 1'de hep 1. GDERI_AYAK34=0: eski yol (karşılaştırma).
var _ga = null
var _wa := 0.0
var _vel34 := Vector3.ZERO      # kişinin kendi hızı (ebeveyn uzayı; kökün konumundan, 0,08 sn yumuşatma)
var _v34 := 0.0
var _lp34 := Vector3.INF
var _f_adim := 1.0              # yürüyüşte adım boyu çarpanı (yavaşta kısa adım)
var _yon34 := 0.0               # adımın doğrultusu: kişinin önüne göre hızın açısı (yan yürüyüş)
var _don34 := 0.0               # G34b: kökün dikey eksende dönüş hızı (rad/sn): yerinde dönen seyrek kişi her karede
var _yaw34 := NAN
static var _ayak34 := OS.get_environment("GDERI_AYAK34") != "0"
static var _dbg34 := OS.get_environment("AYAK34DBG") == "1"
## Başarım (AYAK34PERF=1): beş saniyede bir "AYAK34PERF" satırı: karenin betik süresi (Performance.TIME_PROCESS, ms),
## GAyak + bacak IK süresi (µs/kare), GAyak'lı kişi ve ışın sayısı (kare başına)
static var _perf34 := OS.get_environment("AYAK34PERF") == "1"
static var _p34 := {"us": 0, "n": 0, "kare": 0, "proc": 0.0, "t0": 0, "f": -1}


static func _perf34_tick(us: int) -> void:
	var f := Engine.get_process_frames()
	if f != int(_p34["f"]):
		_p34["f"] = f
		_p34["kare"] += 1
		_p34["proc"] += Performance.get_monitor(Performance.TIME_PROCESS)
		var now := Time.get_ticks_msec()
		if int(_p34["t0"]) == 0:
			_p34["t0"] = now
		elif now - int(_p34["t0"]) >= 5000:
			var k := maxf(1.0, float(_p34["kare"]))
			print("AYAK34PERF kare=%d proc_ms=%.3f ayak_us=%.1f kisi=%.2f isin=%.2f" % [_p34["kare"], float(_p34["proc"]) * 1000.0 / k,
				float(_p34["us"]) / k, float(_p34["n"]) / k, float(GAyak.isin_say) / k])
			_p34["kare"] = 0
			_p34["proc"] = 0.0
			_p34["us"] = 0
			_p34["n"] = 0
			_p34["t0"] = now
			GAyak.isin_say = 0
	_p34["us"] += us
	if us > 0:
		_p34["n"] += 1
var _wa_ilk := true
var _bacak_neden := ""
var _bebek_yuru_t := 0.0      # bebeğin son yürüdüğü kareden beri (bacakları adım pozundan dinlenmeye dönerken)
var _son_ayak_q: Array = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _son_ayak: Array = [Vector3.INF, Vector3.INF]     # son aktarımdan sonra modelin bilekleri (dünya): GAyak başlangıcı


## Tanı (AYAK34DBG=1): her aktarımda bir satır: kip, katmanlar, animasyon, hız, iki ayağın taban–zemin farkı ve hedefe uzaklığı
static var _dbg34_ad := OS.get_environment("AYAK34DBG_AD")

func _ayak34_dbg(ne: String) -> void:
	if _dbg34_ad != "" and not ad.begins_with(_dbg34_ad):
		return
	var sat := "A34 f=%d dt=%.3f sy=%d pz=%s " % [Engine.get_process_frames(), get_process_delta_time(), _seyrek, str(get_tree().paused)]
	sat += "%s %s n=%s t=%.2f w2=%.2f wa=%.2f an=%s v=%.2f f=%.2f" % [ne, String(kisi.name), _bacak_neden, Time.get_ticks_msec() / 1000.0, _w2, _wa, _anim, _v34, _f_adim]
	if _ga != null:
		sat += " kip=%d bas=%s adim=[%.2f,%.2f] pel=%.3f isin=%s lw=[%.3f,%.3f] ek=[%.3f,%.3f] zs=[%.3f,%.3f] pel=%s" % [_ga.kip, str(_ga.bas), _ga.adim[0], _ga.adim[1], _ga.pel,
			str(_ga.isin), _ga.dbg_lw[0], _ga.dbg_lw[1], (_ga.ek[0] as Vector3).length(), (_ga.ek[1] as Vector3).length(), _ga.zs[0], _ga.zs[1], str(_ga.dbg_pel)]
	for s in 2:
		var p := ayak_konumu("l" if s == 0 else "r")
		var tb := p - Vector3(0, ayak_taban_yan("l" if s == 0 else "r"), 0)
		var zy := Unclip.floor_y(kisi, tb, 0.6, 1.2)
		var hd := -1.0
		if _ga != null and _ga.kip != 0:
			hd = p.distance_to(_ga.hedef_w(s))
		sat += " | %s y=%+.3f xz=(%.3f,%.3f) hd=%.3f" % ["L" if s == 0 else "R", tb.y - zy, tb.x, tb.z, hd]
	sat += " | bas_y=%.3f govde_y=%.3f model_y=%.3f kok_y=%.3f" % [(skel.global_transform * skel.get_bone_global_pose(_bas_i).origin).y,
		rig.body.position.y, model.position.y, kisi.global_position.y]
	print(sat)
var _kilit_ek: Array = [Vector3.ZERO, Vector3.ZERO]
## Geri alma (ya hep ya hiç): gizlenen ağların ilk görünürlüğü, ele taşınan eşyalar [düğüm, eski ebeveyn, yerel xf]
var _gorunur0: Array = []
var _tasinan: Array = []
var _bas_p0 := Vector3.ZERO
var _kumas0 = null
var _yuz = null          # G31 yüz (Yuz) ya da null (yüz yok)


static func acik() -> bool:
	if _etkin < 0:
		# 0.99.137 (sahibinin kararı 2 Aralık: "oyundan eski karakterleri görmek istemiyorum"): yeni modeller HER ZAMAN
		# açık; Ayarlar'daki anahtar kalktı. Eski bebekler yalnız iç geri dönüş yolu: GDERI=0 ya da --gderi=0 (testler,
		# karşılaştırma kareleri). Eski hâl yedek dalda: yedek/eski-karakterler-0.99.136.
		_etkin = 1
		if OS.get_environment("GDERI") == "0":
			_etkin = 0
		for a in OS.get_cmdline_user_args():
			if a == "--gderi=0":
				_etkin = 0
			elif a == "--gderi=1":
				_etkin = 1
	return _etkin == 1


## Kanca: kişi kurulup Rig yapıldıktan sonra tek çağrı. Model çözümü (spk metası add_child'dan sonra konabildiği için)
## ve kurulum kişinin ilk _process'ine ertelenir; gizlenecek ağların listesi ŞİMDİ alınır (sonradan eklenen eşya görünür).
static func giydir(n: Node3D, r: Rig) -> void:
	if not acik() or kapali > 0 or r == null or r.body == null:
		return
	if (n.has_meta("portrait_double") and not n.has_meta("gderi_portre")) or n.has_meta("gderi_yok"):
		return
	var g = (load("res://scripts/npc/g_deri.gd") as GDScript).new()
	g.name = "GDeri"
	g.kisi = n
	g.rig = r
	# Kurulurken eline verilmiş eşya (esya_tur) bebeğin parçası değildir: 2'nin yağcıları kovasız, yumrukları boş duruyordu
	g._gizli = n.find_children("*", "MeshInstance3D", true, false).filter(func(m: Node) -> bool:
		while m != n and m != null:
			if m.has_meta("esya_tur"):
				return false
			m = m.get_parent()
		return true)
	_kayit.append(g)
	n.add_child(g)
	# Oynanırken sahneye giren kişi modelini aynı karenin sonunda giyer: ilk _process'e kalınca bir kare eski kukla çiziliyordu
	# (sahibi: "arada askerler silikleşip yok oluyor saliselik"). Perde açıkken kurulum eskisi gibi. GDERI_KUKLA1=1: eskisi
	if not KUKLA1 and not LoadingScreen.nabiz_acik():
		g._kare_sonu.call_deferred()


static var KUKLA1 := OS.has_environment("GDERI_KUKLA1")

func _kare_sonu() -> void:
	if _hazir or not is_inside_tree() or is_queued_for_deletion() or not can_process() or not is_instance_valid(kisi) or not kisi.is_visible_in_tree():
		return
	_aynasiz(true)
	_kur()
	if is_instance_valid(self) and not is_queued_for_deletion():
		_aynasiz(false)


## ---------------------------------------------------------------------------------------------------------------------
## G27 Faz 0 SAHNE BAŞINA YA HEP YA HİÇ (G25b görsel denetim 11): bir sahnede (current_scene) modeli olmayan ADLI bir
## konuşan varsa o sahnenin bütün kişileri eski bebekte kalır (iki üslup aynı karede olmaz). Adlı: SPK_GENEL/SPK_TIPI
## dışındaki "spk", tasarlanmış yüz (YUZ) ya da Hikmet. Ayrık: "bilerek" eski kalanlar (Hitler) ve Büro konukları
## (bekleme salonu kendi grubudur: konuklar model giyer, Hitler kuralı tetiklemez). Karar sahnenin ilk kurulumunda
## bütün bekleyen GDeri düğümlerine bakılarak verilir; sonradan gelen modelsiz adlı sahneyi geri alır (giyilmiş
## modeller çıkarılır, bebek ağları geri açılır).
const BURO_KONUK := ["SPK_NAPOLEON", "SPK_CLEOPATRA", "SPK_CAESAR", "SPK_LEONARDO", "SPK_EINSTEIN", "SPK_GENGHIS",
	"SPK_COLUMBUS", "SPK_SULEYMAN", "SPK_GUIDE", "SPK_ROBOT", "SPK_ARCHAEOLOGIST", "SPK_MARCOPOLO", "SPK_GALILEO",
	"SPK_CURIE", "SPK_MOZART", "SPK_NASREDDIN", "SPK_SHAKESPEARE", "SPK_TESLA", "SPK_EDISON", "SPK_NEWTON",
	"SPK_SOCRATES", "SPK_DIOGENES", "SPK_EVLIYA", "SPK_HITLER", "SPK_SINAN", "SPK_GAGARIN"]
static var _kayit: Array = []
## sahne örnek kimliği → "" (modelli) ya da sahneyi eski bırakan adlının satırı
static var _sahne_karar: Dictionary = {}


static func _sahne_id(n: Node) -> int:
	var t := n.get_tree() if n.is_inside_tree() else Engine.get_main_loop() as SceneTree
	return t.current_scene.get_instance_id() if t and t.current_scene else 0


## Kişi modeli olmayan adlı mı (sahneyi eski bırakır). Dönüş: "" değil ise neden.
static func _adli_eksik(n: Node3D) -> String:
	# ASCI 44 (sahibi, 24 Aralık: "bir sahnede eski askerleri gördüm"): tek kişinin modeli eksik diye bütün sahne eski kuklaya
	# dönmez (1977 sokağı: üç esnaf yüzünden herkes kuklaydı). Eksik olan "GDERI yok" satırında görünür. GDERI_HEPHIC=1: eskisi
	if not OS.has_environment("GDERI_HEPHIC"):
		return ""
	if n.has_meta("gderi_yok") or (n.has_meta("portrait_double") and not n.has_meta("gderi_portre")):
		return ""
	var spk := str(n.get_meta("spk", "")) if n.has_meta("spk") else ""
	if spk in BURO_KONUK:
		return ""
	var adli := n is Hikmet
	if spk != "" and not spk in Esleme.SPK_GENEL and not Esleme.SPK_TIPI.has(spk):
		adli = true
	if not adli and n is Person and Esleme.YUZ.has(str((n as Person).face_id)):
		adli = true
	if not adli:
		return ""
	if str(Esleme.SPK_NEDEN.get(spk, "")) == "bilerek":
		return ""
	var c := Esleme.coz(n)
	if str(c[0]) != "":
		return ""
	return "%s@%s (%s)" % [spk if spk != "" else str(n.get("face_id")), String(n.name), str(c[1])]


## Bu sahne eski bebekte mi kalır (kalabalık pişirme de sorar: model mi bebek mi pişecek)
static func sahne_eski(n: Node = null) -> bool:
	if not acik():
		return false
	var t := Engine.get_main_loop() as SceneTree
	var sid := _sahne_id(n if n else t.root)
	if not _sahne_karar.has(sid):
		_sahne_karar[sid] = ""
		var temiz: Array = []
		for g in _kayit:
			if is_instance_valid(g) and is_instance_valid(g.kisi):
				temiz.append(g)
				if g.kisi.is_inside_tree() and _sahne_id(g.kisi) == sid and str(_sahne_karar[sid]) == "":
					_sahne_karar[sid] = _adli_eksik(g.kisi)
		_kayit = temiz
		if str(_sahne_karar[sid]) != "":
			print("GDERI hephic eski sahne=%s neden=%s" % [_sahne_adi(t), _sahne_karar[sid]])
	return str(_sahne_karar[sid]) != ""


static func _sahne_adi(t: SceneTree) -> String:
	if t == null or t.current_scene == null:
		return "?"
	var s := t.current_scene.scene_file_path.get_file()
	if t.current_scene.get_script():
		s += "/" + str(t.current_scene.get_script().resource_path.get_file())
	return s + "#" + str(GameState.current_chapter)


## Sonradan gelen modelsiz adlı: sahne eskiye döner, giyilmiş bütün modeller geri alınır
static func _sahne_geri(sid: int, neden: String) -> void:
	_sahne_karar[sid] = neden
	var t := Engine.get_main_loop() as SceneTree
	var say := 0
	for g in _hepsi.duplicate():
		if is_instance_valid(g) and is_instance_valid(g.kisi) and g.kisi.is_inside_tree() and _sahne_id(g.kisi) == sid \
				and not str(g.kisi.get_meta("spk", "")) in BURO_KONUK:
			g.geri_al()
			say += 1
	print("GDERI hephic geri sahne=%s neden=%s geri_alinan=%d" % [_sahne_adi(t), neden, say])


## Modeli çıkarır, bebeği eski hâline döndürür (ya hep ya hiç)
func geri_al() -> void:
	if model == null:
		return
	for n in _dinlenen:
		if is_instance_valid(n) and n.has_meta("gd_dinlen"):
			n.transform = n.get_meta("gd_dinlen")
			n.remove_meta("gd_dinlen")
	_dinlenen.clear()
	_yuk_geri()      # W19 FX-C: karına yanaştırılan yük bebeğin yerine
	for n in _silahlar:
		if is_instance_valid(n):      # silahı sahne silmiş olabilir (tipli parametre serbest kalmış nesneyi reddeder)
			Kavrama.model_sok(n)
	_silahlar.clear()
	for k in _gizli.size():
		var mi = _gizli[k]
		if is_instance_valid(mi) and k < _gorunur0.size():
			(mi as MeshInstance3D).visible = _gorunur0[k]
	for t: Array in _tasinan:
		var c: Node3D = t[0]
		if is_instance_valid(c) and is_instance_valid(t[1]):
			c.get_parent().remove_child(c)
			(t[1] as Node).add_child(c)
			c.transform = t[2]
	_tasinan.clear()
	rig.head.position = _bas_p0
	rig.kumas = _kumas0
	rig._kumas_bakti = false
	rig.body.scale = Vector3.ONE
	if _ayna_n != null and is_instance_valid(_ayna_n):
		_ayna_n.scale.x = 1.0          # model kalktı: bebek kendi (eski) yönünde
		_ayna_d = 0
	rig.model_kol = false
	rig.kalkan_modelde = false
	_kolk = null
	var tk = kisi.get("_tucked")
	if tk is Node3D and is_instance_valid(tk) and (tk as Node3D).has_meta("gd_koltuk"):
		(tk as Node3D).transform = (tk as Node3D).get_meta("gd_koltuk")
	var tl = kisi.get("_tools")
	if tl is Array:
		for t in tl:
			if is_instance_valid(t) and (t as Node3D).has_meta("gd_okuma"):
				(t as Node3D).position = (t as Node3D).get_meta("gd_okuma")
	model.queue_free()
	model = null
	_hepsi.erase(self)
	kisi.set_meta("gderi_yok", true)
	queue_free()


## G25b: kurulumu hemen yap (ilk _process'i beklemeden). Kalabalık pişirme ve portre ikizi için: kişi ağaçta olmalı,
## görünür olması gerekmez. Model giydiyse GDeri düğümü, yoksa null.
static func hemen(n: Node3D) -> Node3D:
	var g = n.get_node_or_null("GDeri")
	if g == null:
		return null
	if not g._hazir:
		g._kur()
	return g if is_instance_valid(g) and g.model != null and not g.is_queued_for_deletion() else null


## G25b: kişi kurulmadan önce model giyecek mi (kostüm/eşya kararı: fig_costume.gd). Meta add_child'dan önce konmalı.
static func giyecek_mi(n: Node3D) -> bool:
	if not acik() or kapali > 0 or n.has_meta("gderi_yok") or (n.has_meta("portrait_double") and not n.has_meta("gderi_portre")):
		return false
	return str(Esleme.coz(n)[0]) != ""


## G25b pişirme girişi: Rig pivotlarını kemiklere görünürlüğe ve seyreltmeye bakmadan aktarır, iskeleti hemen günceller
## (kişi görünmez kurulur: _son() görünmeyende döner)
func poz_aktar() -> void:
	if model == null:
		return
	_guncel = true
	_seyrek = 1
	_w2 = 1.0
	_w2k = 1.0
	_ilk_yazim = true
	_rest_yazildi = false
	_zorla = true
	_son()
	if _kolk == null:      # pişirmede tek yazım var ve kalkanın modeli onun içinde takılıyor: kol kalkanı ardından
		_kolk = KolKalkan.yokla(self, null)
		if _kolk != null:
			_aynasiz(true)
			_kolk.uygula()
			_aynasiz(false)
	_zorla = false
	skel.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)


## SAĞ EL (0.99.141): bebeğin "sağ" kolu +X'te, kişi +Z'ye bakar: bebek ve onu izleyen modeller solaktı (kılıç sol elde,
## yay sağ elde). Gövde x'te aynalanır (rig.body.scale.x < 0): bebeğin "sağ" kolu ve eşyası kişinin anatomik sağında
## görünür. GDeri'nin bütün hesabı (kavrama, IK, dinlenme kuralları) aynasız gövdede yapılır (kare başında ayna kalkar,
## sonunda geri konur): gövde uzayındaki her şey aynı kalır, yalnız dünyada çapraz çarpımla kurulan yönler ters dönerdi
## (kılıç dinlenmesi kolu başın üstüne kaldırıyordu). ŞİMDİLİK İSTEĞE BAĞLI (GDERI_AYNA=1): aynalıyken mızrak saplama,
## tırmanma ve 17e değneğinde KAVRAMAAUDIT (avuç 2–6 cm) kalıyor; kökü bulunup denetim 0 olunca varsayılan açılır.
static var AYNA := OS.has_environment("GDERI_AYNA")


var _ayna_n: Node3D = null


## Ayna kişinin kökü ile bebeğin gövdesi arasındaki ayrı bir düğümdür (GDeriAyna): gövdeye her karede basis/transform yazan
## kodlar (LimbAnim, düşme, tırmanma, duruş) aynayı silmez.
func _ayna_kur() -> void:
	if not AYNA or rig == null or not is_instance_valid(rig.body) or _ayna_n != null:
		return
	var par := rig.body.get_parent()
	if par == null:
		return
	var ay := Node3D.new()
	ay.name = "GDeriAyna"
	par.add_child(ay)
	par.move_child(ay, rig.body.get_index())
	rig.body.reparent(ay, false)
	_ayna_n = ay


var _ayna_d := 0

## Aynasız pencere (iç içe çağrılabilir: _son, poz_aktar, _kur içinden): girişte ayna kalkar, en dıştaki çıkışta geri konur
func _aynasiz(gir: bool) -> void:
	if _ayna_n == null or not is_instance_valid(_ayna_n):
		return
	if gir:
		_ayna_d += 1
		_ayna_n.scale.x = 1.0
	else:
		_ayna_d = maxi(0, _ayna_d - 1)
		if _ayna_d == 0:
			_ayna_n.scale.x = -1.0 if model != null else 1.0


## İŞLENEN KARE: motorun kare sayısı, bu kişinin işlemediği kareler (duraklatma, donan dünya) düşülmüş. "Son hesaptan bu yana
## geçen süre" bununla ölçülür: motorun sayısıyla duraklatmada geçen kareler de sayılıyor, oyun sürünce ilk karede süre 0,25 sn'ye
## kırpılıp geçişin ortasındaki kol 13-23° atlıyordu
var _durak_k := 0
var _pr_kare := -1

func _kare_no() -> int:
	var k := Engine.get_process_frames()
	# Sürme karesinde kişinin _process'inden önce de sorulabilir: işlenmeyen kareler burada da düşülür
	return k - _durak_k - (maxi(k - _pr_kare - 1, 0) if _pr_kare >= 0 else 0)


func _process(delta: float) -> void:
	if _yerel != null:
		_yerel.call(&"g_deri__process", self, delta)
		return
	var pk := Engine.get_process_frames()
	if _pr_kare >= 0:
		_durak_k += maxi(pk - _pr_kare - 1, 0)
	_pr_kare = pk
	_isledi = true
	# Katman 1 (animasyon karıştırıcısı) yereldir; aynasız pencere yalnız kurulumda (ölçüler) ve _son'da gerekir
	var kurulum := not _hazir
	if kurulum:
		_aynasiz(true)
	_isle(delta)
	if kurulum:
		_aynasiz(false)


func _isle(delta: float) -> void:
	if not _hazir:
		_kur()
		return
	if not is_instance_valid(kisi) or model == null:
		return
	if _otur37:
		_otur_bak()      # animasyon ilerlemeden: iskelette hâlâ son çizilen poz var
	# G31: yüz kendi uzaklık/görünürlük kapısıyla, seyreltmeden ve "pivot kıpırdamadı" dönüşünden bağımsız
	if _yuz != null and (_seyrek == 1 or _seyrek == 2 or not _yuz._sifir or _yuz.kartta()):
		_yuz.guncelle(delta)
	_dis_t = maxf(0.0, _dis_t - delta)
	# W19 K1 (adım 2): yürüyüş 0,25 sn tutulur (durup konuşmaya geçişte katmanlar arasında gidip gelmesin)
	_yuru_t = 0.25 if rig.yuruyor else maxf(0.0, _yuru_t - delta)
	# Seyreltme: kameradan uzaktaki kişide iskelet her karede değil (yarım saniyede bir uzaklık ölçülür); görünmeyende dur
	# W19 K1 (tur 3): görünmezken (seyrek 0) görünür olan kişi bu karede yeniden ölçülür. Seyrek 0,5 sn'de bir ölçüldüğünden
	# sahneye giren konuşan 0,44 sn donuk kalıp jest pozuna tek karede atlıyordu (w19 k1 serit/s4_10a nihat konus D10A_N_01:
	# #0-#5 sy=0 jr 0,32 -> 1,0 görünmez, #5 -> #6 el yandan karına)
	if _GECIS and _seyrek == 0 and _seyrek_t > 0.0 and kisi.is_visible_in_tree():
		_seyrek_t = 0.0
	_seyrek_t -= delta
	if _seyrek_t <= 0.0:
		_seyrek_t = 0.5
		_seyrek = _seyrek_hesap()
		_cati_kontrol()
	_kare += 1
	_acc += delta
	_bbk_acc += delta
	if _em_kalan > 0.0:
		# W19M onarım 2 (çürütücü mv2): tepki klibinin süresi her karede akar. Görünmeyen (_seyrek 0) ya da seyreltilen kişide
		# aşağıdaki dönüşten sonra sayılınca klip kişi görünene dek bitmiyor, Rig.emote'u bekleyen sahne takılıyordu (mv2
		# gizle: gizlenen nihat2'de await emote() 7,56 sn'de, kişi açılınca döndü; gizlenmeyende 4,09)
		_tepki_guncelle(delta)
	_guncel = _seyrek > 0 and (_kare + _faz) % _seyrek == 0
	_guncel = _guncel or _ayak34_kipirdadi()      # G34b: seyrek karede kök kıpırdadıysa bu kare de güncellenir (ayaklar kökle katı kaymasın)
	if not _guncel and _yassi_tutulan():
		_guncel = true      # W19 FX-C: yassı taşınan eşya (tepsi) seyrek karede bebeğin koluyla kaymasın (_yassi_tutulan)
	_guncel = _guncel or _alet_oynadi()      # W20 FX-E: sallanan alet seyrek karede elden kopmasın
	if _gizliydi and _gorunur44 and kisi.is_visible_in_tree():
		_guncel = true
		_son_imza = INF
	if _guncel and FX3E_ALETKARE:
		_alet_yaz()
	if not _guncel:
		return
	_kaydet()      # yalnız güncellenen karede: kopyayı bu karenin _dis_yazar'ı okur, buraya dek pivotlara yazan yok
	# Görsel denetim (YAKINKARE + YAKINKONUS=<model adı başı>): o kişi konuşurken bir kez sahne içi yakın kare
	if _yakin_konus != "" and ad.begins_with(_yakin_konus) and kisi.get("talking") == true:
		YakinKare.iste(kisi, "konus", 1.0)
	var dt := _acc
	_acc = 0.0
	_hiz34(dt)
	_bacak_kuyruk_isle(dt)
	# W19 K1 (tur 2): konuşurken katman 1'de yürüdü mü (yürürken konuşan; durunca alt beden katman 1'de kalır)
	var konus: bool = kisi.get("talking") == true or kisi.get("chatting") == true
	if _KONUSDUR and konus and _yuru_t > 0.0 and _w2 <= 0.0 and _yuru_klip_iyi():
		_konus_yuru = true
	var k1_once := _k1
	var k1 := _k1_mi()
	_k1 = k1
	_suz_guncelle(dt)      # W19Y: katman 2'deyken de (katman 1'e dönüşte eski değer kalmasın)
	# Başka bir neden katman 2 istedi (eşya, tepki, iş) ya da kişi bütünüyle katman 1'e döndü: konuşarak duruş biter
	if (not k1 and not _alt_k1) or (not konus and _w2k <= 0.0):
		_konus_yuru = false
	var hedef := 0.0 if k1 else 1.0
	# W19 K1 (tur 3): geçiş bu güncellemede başladı (k1 değişti): ağırlıklar seyreltilmiş güncellemeler arasında birikmiş dt'yi
	# değil yalnız bu karenin delta'sını alır, seyrek değeri de hemen yeniden ölçülür (kamera konuşana kesince eski uzaklıkla
	# 0,5 sn'ye dek seyrek kalıyordu). Oyun içi şeritte satır başında w2 tek adımda 0 -> 0,55 (dt ~0,25 sn; w19 k1v2 s 3
	# riza konus #0-#1, jest görünmeden 0,37'ye kalkmış)
	var dt_w := dt
	if _GECIS and k1 != k1_once:
		dt_w = minf(dt, delta)
		_seyrek_t = 0.0
	# Alt beden: konuşarak duran katman 1'de (kollar hedef ile 2'ye)
	var hedef_alt := 0.0 if _alt_k1 else hedef
	_w2 = move_toward(_w2, hedef_alt, dt_w / (_karisim_sure(hedef_alt, _w2) if _GECIS else KARISIM))
	if _GECIS:
		# W19 K1 (tur 2): k1 düştü (konuşma, eşya, tepki) ama kollar katman 2'de bekliyordu ya da donmuş hedefteydi: bebeğin
		# kolu o anda tek karede yeni poza atlayabilir (hold_item tutuş pozu lerp'siz; donmuş hedeften canlıya geçiş). Kaynak
		# son hedeften canlıya KARISIM'da karışır (_son_ic). Satır sonundan 0,3 sn sonra ele eşya: el 1/15 sn'de 24 cm
		# (3,66 m/s; HEAD'de o an w2 0,33 olduğundan 1,1-1,6; w19 k1v2 kenar)
		# Yalnız lerp'siz kaynaklarda (eşya tutuşu, donmuş hedef): konuşma, stamp ve tepki kendi lerp'iyle kalkar (karışım
		# yalnız geciktirirdi: satır sonundan 0,2 sn sonra stamp el tepesi 6,9 -> 8,1 m/s)
		if not k1 and k1_once and _w2k > 0.0 and not _kol_son.is_empty() \
				and (not _kol_don.is_empty() or rig._holding[0] or rig._holding[1]):
			_kay_q = _kol_son.duplicate()
			_kay_w = 1.0
		else:
			_kay_w = maxf(0.0, _kay_w - dt / KARISIM)
		_bk_ilerle(dt)      # W20 FX-E onarım: bırakış karışımı
		# W19 K1: kollar ve gövde satır sonunda bebeğin kolu dinlenene dek katman 2'de (alt beden beklemez); 1->2'de birlikte
		var hk := hedef
		if not k1:
			_dinlen_bekle = 0.0
		elif _w2k > 0.0 and not _kol_dinlende(dt):
			hk = 1.0
		_w2k = maxf(move_toward(_w2k, hk, dt_w / _karisim_sure(hk, _w2k, true)), _w2)
		# Kol beklerken yürüme başladı: Rig'in yürüyüş dalı bebeğin kolunu tek karede jestten salınıma atar (lerp yok); kalan
		# karışım bir önceki karenin kol hedefinden (donmuş) Tripo walk'a gider (_son_ic)
		if not k1 or _w2k <= 0.0:
			_kol_don.clear()
		elif rig.speed >= YURU_ESIK and _kol_don.is_empty():
			_kol_don = _kol_son.duplicate()
	else:
		_w2k = _w2
	# W19 K1: Rig bebeğin kolunun görünmediğini bilir (katman 1'de kıpırdanma yok: konuşma/tepki girişinde gizli poz açığa çıkıyordu).
	# Tur 2: katman 1'e dönerken de (k1, kollar dinlenmeyi bekliyor) kıpırdanma başlamaz: başlarsa kol beklemesi kesiliyor, kol
	# jestten (jr 0,48) Tripo'ya karışıyordu (satır sonu el 0,51 -> 0,76 m/s, 5,1 cm/kare; st3/r1_konus fatih son3)
	rig.katman1 = _GECIS and (_w2k <= 0.0 or k1)
	# G34: katman 2'de de ayakta/yürürken bacaklar animasyondan (üst gövde bebekten)
	_bebek_yuru_t = 0.7 if rig.yuruyor else maxf(0.0, _bebek_yuru_t - dt)
	if k1:
		_bacak_neden = "k1"
	var wa_h := 1.0 if _ayak34 and (k1 or _bacak_anim_mi()) else 0.0
	# Animasyon bacağına geçiş anında (GAyak ayakları modelin son karedeki ayaklarından kilitler: karışım ayağı kaydırırdı);
	# bebeğin bacağına (oturma, çömelme…) dönüş 0,2 sn karışımla
	_wa = wa_h if (_wa_ilk or wa_h > _wa) else move_toward(_wa, wa_h, dt / KARISIM)
	_wa_ilk = false
	_kol_anlik()
	if _w2 >= 1.0 and _wa <= 0.0:
		if ap.is_playing():
			ap.pause()
		return
	_animasyon(dt)
	ap.advance(dt)
	if _kalca37:
		_ho_t += dt * absf(ap.speed_scale)
		var ho: Vector3 = _hip_ort.get(_anim, Vector3.ZERO)
		_hip_ofs = ho if _ho_s <= 0.0 else _ho0.lerp(ho, clampf(_ho_t / _ho_s, 0.0, 1.0))
	_cikis_karis(dt)
	_rest_yazildi = false
	_hip_rest = false


## W19M4 (birleşik ağaç): G34'te bacaklar animasyondan iken (_wa > 0) AnimationPlayer süreç adımında kollar dahil BÜTÜN
## kemikleri ham klibe yazar; elden ele vermede kol karışımı (_el_karis, _el_hedef_karis) başlangıcını iskeletten "önceki
## karenin son pozu" diye okuyunca ham boşta klibini alıyordu: alanın eli devir anında 0,8 m aşağı atlayıp 4 karede eşyaya geri
## çıkıyordu (oyun 12:repair, iç oğlanı). advance'tan önce (iskelet hâlâ çizilen son pozda) devirdeki kişinin kolları saklanır.
## GDERI_KOLANLIK0=1: eskisi
static var _kol_anlik0 := OS.has_environment("GDERI_KOLANLIK0")


## W20 FX-E onarım BIRAKIŞ KARIŞIMI (çürütücü engel: 3 Hikmet tepsiyi bırakınca kol TEK KAREDE tepsiden kalçanın yanına sıçrıyor,
## bilek 18 cm, parmak ucu 30 cm; 60 kare/sn çekim). Kök genel: eşyayı tutan kolun hedefi eşya IK'sinden gelir, bebeğin
## (görünmeyen) kolu başka pozda olabilir; eşya elden çıktığı karede IK biter, hedef bebeğin pozuna atlar. _kay_w yalnız k1
## düşerken, _el_karis yalnız devirde. Şimdi: eşya IK'si biten kol, son çizilen hedefinden (kol, bükülme, el kemikleri, parmaklar)
## yeni hedefe bileğin yoluna göre BK_HIZ ortalama hızla karışır (BK_SURE en az / en çok). Yolu BK_YOL'dan kısa bırakışta
## karışım yok. GDERI_FX3E0=1 / GDERI_FX3EBIRAK0=1: eski yol (tek karede)
static var FX3E_BIRAK := not OS.has_environment("GDERI_FX3E0") and not OS.has_environment("GDERI_FX3EBIRAK0")
const BK_HIZ := 0.36
const BK_SURE := Vector2(0.18, 0.6)
const BK_YOL := 0.012
const ERIM_PAY := 0.3
static var _bkis0 := OS.has_environment("GDERI_BKIS0")
var _bk := {}      # yan → {w, sure, q: {kemik: hedef}, p0/p1: {parmak: dönüş}}

func _bk_suruyor() -> bool:
	return not _bk.is_empty()


func _bk_ilerle(dt: float) -> void:
	for y in _bk.keys():
		var k: Dictionary = _bk[y]
		if k["w"] <= 0.0:
			_bk.erase(y)      # son kare (w 0) yazıldı
		else:
			k["w"] = maxf(0.0, float(k["w"]) - dt / float(k["sure"]))


## Eşyayı tutan elin parmakları (bırakınca _rahat aynı karede yazar)
func _bk_parmak_al(z: Dictionary) -> void:
	var p := {}
	for i: int in _bk_parmaklar(z):
		p[i] = skel.get_bone_pose_rotation(i)
	z["bk_p"] = p


func _bk_parmaklar(z: Dictionary) -> PackedInt32Array:
	if not z.has("bk_pk"):
		var on := skel.get_bone_name(z["kem"][0]).substr(0, 2)
		var l := PackedInt32Array()
		for i in skel.get_bone_count():
			var nm := skel.get_bone_name(i)
			if nm.begins_with(on) and _parmak_kemigi(nm):
				l.append(i)
		z["bk_pk"] = l
	return z["bk_pk"]


func _bk_basla(z: Dictionary, g0: Quaternion, g1: Quaternion, wk: float) -> void:
	_bk.erase(z["yan"])
	var kem: Array = z["kem"]
	if not _GECIS or wk < 0.5 or not _kol_don.is_empty() or _kay_w > 0.0 or not _kol_son.has(kem[0]) or not _kol_son.has(kem[1]) \
			or not z.has("bk_p") or kisi.get("_devir_veren") == true or float(kisi.get("_el_karis") if kisi.get("_el_karis") != null else 0.0) > 0.0:
		return
	var e0: Quaternion = (z["par_q"] as Quaternion) * (_kol_son[kem[0]] as Quaternion)
	var e1: Quaternion = e0 * (_kol_son[kem[1]] as Quaternion)
	var o1: Vector3 = z["off1"]
	var o2: Vector3 = z["off2"]
	var yol := ((e0 * o1 + e1 * o2) - (g0 * o1 + g1 * o2)).length() * skel.global_transform.basis.get_scale().x
	if yol < BK_YOL:
		return
	var on := skel.get_bone_name(kem[0]).substr(0, 2)
	var q := {}
	for i: int in _kol_son:
		if skel.get_bone_name(i).begins_with(on):
			q[i] = _kol_son[i]
	_bk[z["yan"]] = {"w": 1.0, "sure": clampf(yol / BK_HIZ, BK_SURE.x, BK_SURE.y), "q": q, "p0": z["bk_p"], "z": z}


func _bk_karis(i: int, q: Quaternion) -> Quaternion:
	for y in _bk:
		var k: Dictionary = _bk[y]
		if (k["q"] as Dictionary).has(i):
			return q.slerp(k["q"][i], smoothstep(0.0, 1.0, float(k["w"])))
	return q


## Parmaklar: bırakılan tutuştan rahat ele (yalnız _rahat pozunda; el bu arada başka şey tutarsa karışım biter)
func _bk_parmak() -> void:
	for y in _bk.keys():
		var k: Dictionary = _bk[y]
		var z: Dictionary = k["z"]
		if z.get("ik_bu", false):
			_bk.erase(y)
			continue
		if z.get("kv_poz", "") != "rahat":
			# G38: el bıraktığı işten koltuktaki kitaba gidiyor (17 Mehmed, kalemden kitaba): varana dek kabza yazılmış
			# sayılmaz, parmaklar da onunla kapanır (devirde yaklaşan elin kuralı; ilk karede kapanıyordu)
			if str(z.get("kv_tur", "")) != "koltuk" or not z.has("kv_t"):
				continue
			if float(k["w"]) > 0.0:
				z["kv_t"] = -9
		var p0: Dictionary = k["p0"]
		if not k.has("p1"):
			var p1 := {}
			for i: int in p0:
				p1[i] = skel.get_bone_pose_rotation(i)
			k["p1"] = p1
		var w := smoothstep(0.0, 1.0, float(k["w"]))
		for i: int in p0:
			skel.set_bone_pose_rotation(i, (k["p1"][i] as Quaternion).slerp(p0[i], w))
## Anlık görüntü yalnız çizim aktarımı (_son_ic) iskeleti yeniden yazana dek geçerli: seyreltilen karede (_isle güncellemez)
## iskelet zaten son çizilen pozdadır, el_cizilen iki güncelleme eski görüntüyü değil iskeleti okur (e6 incelemesi)
var _anlik_gecerli := false

func _kol_anlik() -> void:
	if _kol_anlik0 or skel == null or not _kol_anlik_gerek():
		return
	var f := _kare_no()
	for z: Dictionary in _zincir:
		if z["tur"] != "kol":
			continue
		var kem: Array = z["kem"]
		var hp := skel.get_bone_global_pose(kem[2])
		z["an_f"] = f
		z["an_q"] = [skel.get_bone_pose_rotation(kem[0]), skel.get_bone_pose_rotation(kem[1]), skel.get_bone_pose_rotation(kem[2])]
		z["an_H"] = hp.origin
		z["an_q2"] = Quaternion(hp.basis.orthonormalized())
		z["an_p"] = skel.get_bone_global_pose(kem[1]).origin - (z["s"] as Vector3)
		z["an_W"] = skel.global_transform * hp.origin
	_anlik_gecerli = true


func _kol_anlik_gerek() -> bool:
	var ek = kisi.get("_el_karis")
	if ek == null:
		return false
	if float(ek) > 0.0 or kisi.get("_devir_veren") == true or float(kisi.get("_uzan_w")) > 0.0 or float(kisi.get("_devir_w")) > 0.0:
		return true
	return rig != null and is_instance_valid(rig._held)


## Karışım başlangıcının saklanan kol pozu (_kol_anlik) bu güncelleme döngüsündense o (başsızda aktarım bir sonraki karede)
func _kol_anlik_taze(z: Dictionary) -> bool:
	return not _kol_anlik0 and z.has("an_q") and int(z["an_f"]) >= _kare_no() - 1


## Kameraya uzaklığa göre kaç karede bir güncellenir (0: hiç, görünmüyor). Yarım saniyede bir: bebeğin başına sonradan
## eklenen ağlar (ölü gözleri "DeadEyes", şapka çıkarınca kalan takke) gizlenir: baş modelindir
func _seyrek_hesap() -> int:
	var bas_say := rig.head.get_child_count()
	if bas_say != _bas_cocuk:
		_bas_cocuk = bas_say
		for mi in rig.head.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).visible and not _gizli.has(mi):
				(mi as MeshInstance3D).visible = false
				_gizli.append(mi)
				_gorunur0.append(true)
	if not kisi.is_visible_in_tree():
		return 0
	if _yuz != null and _yuz.kartta():
		return 1      # konuşma kartında: kart kamerası dibinde, seyrek karede yüz kesik kesik oynuyordu
	var kam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if kam == null:
		return 1
	var d := kam.global_position.distance_to(kisi.global_position)
	if d < SEYREK_YAKIN * 0.55:
		return 1
	if _ayak34 and d < 25.0 and (_v34 > 0.15 or _don34 > 0.1) and _wa > 0.0:
		return 1      # G34: yakında yürüyen/koşan (G34b: ve yerinde dönen) her karede (seyrek karede model kökle katı gidiyor, basan ayak kayıp geri sıçrıyordu)
	if d < SEYREK_YAKIN:
		return 2
	if d < SEYREK_UZAK:
		return 3
	if d < SEYREK_UZAK * 2.0:
		return 6
	return 10


## W19 adım 12: tepkide (Rig.emote) modelin kendi Tripo klibi, katman 1'de. Bebeğin tween'iyle (katman 2) aynı tepki
## kuklalaşıyordu; Tripo klipleri hiç kullanılmıyordu (158 modelde agree 125, greet_01 103, laugh_01 47, fold_arms 25; w18 d).
## Yalnız katman 1'e uygun (konuşmayan, eli boş, işsiz, duran) kişide; yoksa Rig'in tween'i. GDERI_TEPKIKLIP0=1 kapatır.
static var TEPKI_KLIP := not OS.has_environment("GDERI_TEPKIKLIP0")
## Tepki -> [klip adları (ilk bulunan), en uzun süre sn]. laugh_01 iki büklüm gülme (3,4 sn, 60-70° öne eğilme, w18 dv):
## yalnız güçlü gülmede ("kahkaha"); "güler" bebeğin gülmesi. victory_celebration doğal sonuna dek (3,2 sn'de kollar baş
## üstündeyken kesilince çıkış 8,5 m/s, w18 d e2)
const TEPKI_KLIPLER := {
	"wave": [["greet_01"], 3.0], "nod": [["agree"], 2.6], "kahkaha": [["laugh_01"], 3.4],
	"arms_cross": [["fold_arms"], 3.6], "surprise": [["afraid"], 2.2],
	"cheer": [["victory_celebration", "cheer"], 6.0],
}
## Kalça XZ yolu (m) bundan genişse klip o modelde kullanılmaz: fatih greet_01 kişiyi 1,5 m geri götürüp 2,7 m yürütüyor,
## laugh_01 yeniçeride 0,85 m (w18 d e2); kalça kilidi yolu siler ama bacaklar yerinde adım atar (w18 dv k1)
const TEPKI_KALCA_YOL := 0.3
## Omuz ortası kalçaya göre öne/arkaya bundan çok kayıyorsa da kullanılmaz (m; klibin oynanacak bölümünde): laugh_01 iki
## büklüm eğilme (fatih omuz 0,43, yeniçeri 0,59 m öne), victory_celebration çömelme 0,25 m (stüdyo q1_e2). Ölçüt klip boyunca
## omuz z < 0,1 m; klip boşta pozdan başladığı için 0,03 m pay: 0,1 ile yeniçeri fold_arms (klipte 0,093) stüdyoda 0,101-0,108
const TEPKI_GOVDE_YOL := 0.07
## Klibe giriş ve klipten çıkış karışımı (sn). Çıkış 0,6: 0,4 ile victory_celebration çıkışı 8,5 m/s (w18 d e2)
const TEPKI_GIRIS := 0.3
## G38: klip başına oynatma hızı. agree'de sağ el ham klipte de 13-14°/kare (400°/sn) dönüyor (el_tepki): %76 hızla en çok 12.
## Klibin aynı yeri oynar (süre hızla bölünür). GDERI_KALKIK0=1: 1,0
const TEPKI_HIZ := {"agree": 0.76}
const TEPKI_CIKIS := 0.6
## Klip sürerken kişi konuşmaya başlar ya da katman 1'e uygunluğu biterse klip en geç bu kadar sonra biter (sn)
const TEPKI_KES := 0.4
## W19M onarım (çürütücü mv1 küçük): yürümeye başlayınca klip o karede biter ve yürüyüşe KARISIM'la geçer (önceden TEPKI_KES
## kadar daha oynuyor, sonra 0,6 sn karışıyordu: kişi yerinde el sallayarak kayıyordu). GDERI_TEPKIYURU0=1: eski
static var TEPKI_YURU_KES := not OS.has_environment("GDERI_TEPKIYURU0")
var _em_klip := ""
var _em_kalan := 0.0
## W19M onarım 2 (çürütücü mv2: fatih fold_arms çıkışı tek karede 7,2 cm): AnimationPlayer'ın çıkış karışımı doğrusal; el hızı
## karışımın ilk karesinde 0'dan 1,5 m/s'ye çıkıp son karesinde 2,2 m/s'den 0'a iniyordu (stüdyo p_e30 kare 889-907: 5,1 ...
## 7,2 cm/kare, sonra 0). Boşta klibine çıkışta kemikler klibin (kendi zamanında akmayı sürdüren) pozundan AnimationPlayer'ın boşta
## pozuna smoothstep ağırlıkla kayar: hız iki uçta sürekli. Tepe hız ortalamanın 1,5 katı: TEPKI_CIKIS_SN 0,8 (fold_arms'ta el
## ~0,9 m gider: tepe ~1,7 m/s, 5,6 cm/kare). Yürümeye çıkış (TEPKI_YURU_KES) eski karışımda. GDERI_KLIPCIKIS0=1: doğrusal 0,6
static var TEPKI_CIKIS_YUMUSAK := not OS.has_environment("GDERI_KLIPCIKIS0")
const TEPKI_CIKIS_SN := 0.8
var _cik_klip := ""
var _cik_pos := 0.0
var _cik_t := 0.0
var _cik_iz: Array = []


func _cikis_bas(klip: String, pos: float) -> void:
	_cik_klip = klip
	_cik_pos = pos
	_cik_t = 0.0
	_cik_iz = []
	var an := ap.get_animation(klip)
	if an == null:
		_cik_klip = ""
		return
	for i in an.get_track_count():
		var tt := an.track_get_type(i)
		if tt != Animation.TYPE_ROTATION_3D and tt != Animation.TYPE_POSITION_3D:
			continue
		var bi := skel.find_bone(String(an.track_get_path(i).get_concatenated_subnames()))
		if bi >= 0:
			_cik_iz.append([tt == Animation.TYPE_ROTATION_3D, i, bi])


## _isle'de AnimationPlayer'dan sonra: klibin pozundan (zamanı akar, son karesinde durur) bu karenin boşta pozuna
func _cikis_karis(dt: float) -> void:
	if _cik_klip == "":
		return
	_cik_t += dt
	var u := _cik_t / TEPKI_CIKIS_SN
	if u >= 1.0 or not _anim in BOSTA or not ap.has_animation(_cik_klip):
		_cik_klip = ""
		return
	var s := smoothstep(0.0, 1.0, u)
	var an := ap.get_animation(_cik_klip)
	var tc := minf(_cik_pos + _cik_t, an.length)
	for e: Array in _cik_iz:
		var bi: int = e[2]
		if e[0]:
			skel.set_bone_pose_rotation(bi, an.rotation_track_interpolate(e[1], tc).slerp(skel.get_bone_pose_rotation(bi), s))
		else:
			skel.set_bone_pose_position(bi, an.position_track_interpolate(e[1], tc).lerp(skel.get_bone_pose_position(bi), s))
## W19 adım 12 (G34 bölgesine tek dokunuş, _hip_sabitle): tepki klibinde kalça XZ boşta gibi kilitlenir. GDERI_KLIPKALCA0=1
## yalnız bu dokunuşu kapatır (GDERI_KALCASALIN0 tabanda vardı: boşta kalça kilidinin tamamını kapatır)
static var KLIP_KALCA := not OS.has_environment("GDERI_KLIPKALCA0")


static func _tepki_hiz(k: String) -> float:
	return float(TEPKI_HIZ.get(k, 1.0)) if _kalkik else 1.0


## Rig._emote_yeni sorar: tür için klip oynatılacaksa süresi (sn), yoksa 0 (Rig kendi tween'iyle oynar)
func tepki_klip(kind: String) -> float:
	if not TEPKI_KLIP or ap == null or not _hazir or not TEPKI_KLIPLER.has(kind):
		return 0.0
	if _w2 > 0.0 or rig.speed >= YURU_ESIK or not _k1_mi():
		return 0.0
	var e: Array = TEPKI_KLIPLER[kind]
	for k: String in e[0]:
		if not ap.has_animation(k):
			continue
		if float(_hip_ort.get("@yol_" + k, 1e9)) * olcek > TEPKI_KALCA_YOL:
			continue
		var uz := ap.get_animation(k).length
		var sure := minf(float(e[1]), uz)
		var ust: PackedFloat32Array = _hip_ort.get("@ust_" + k, PackedFloat32Array())
		var en := 1e9 if ust.is_empty() else 0.0
		for i in ust.size():
			if i <= (ust.size() - 1) * sure / maxf(uz, 0.001) + 1.0:
				en = maxf(en, ust[i])
		if en * olcek > TEPKI_GOVDE_YOL:
			continue
		_em_klip = k
		_em_kalan = sure / _tepki_hiz(k)
		return _em_kalan
	return 0.0


## W19M onarım 1 (çürütücü mv1 engeli; G34 bölgesi, en küçük dokunuş): katman 2'de bacak, kilit (tepki, devir) sürerken
## bebeğin bileğine IK ile, kilitsiz duruşta bebeğin bacak açılarıyla (FK) yazılır; iki yerin farkı 12-17 cm (nihat2 FK ayağı
## 17 cm önde). Tepki kilidi kalkınca kişi katman 2'de kalıyor (kolun dönüşü _dis_t'yi 0,3 sn tazeler, sonra w2 0,2 sn'de
## iner): iki ayak tek karede öne fırlayıp 0,3 sn orada duruyordu (stüdyo mv1 p_e30: 9 tepkinin 9'unda 12-21 cm; tabanda da
## kilit bırakılınca 3 kare FK'ye atlayıp geri dönüyordu, a_e30). Kilit kalkınca bacak, kişi katman 1'e inene dek (w2 0) IK'da
## kalır; inmeyip katman 2'de kalırsa (konuşuyor) kuyruk BACAK_KUYRUK sn sonra biter (tabandaki kilit sonu geçişi).
## GDERI_BACAKKUYRUK0=1 kapatır.
static var BACAK_KUYRUK_ACIK := not OS.has_environment("GDERI_BACAKKUYRUK0")
## Kuyruk: kolun dönüşünün _dis_t tutuşu (0,3) + katman inişi (KARISIM 0,2; adım 1'in KARISIM_21'i 0,45) payıyla 0,8 sn
const BACAK_KUYRUK := 0.8
var _bacak_kuyruk := false
var _bk_t := 0.0


## _isle'den karede bir (katman ağırlığı güncellenmeden önce): kilit varken kuyruk kurulur, katman 1'e inilince ya da
## BACAK_KUYRUK dolunca biter
func _bacak_kuyruk_isle(dt: float) -> void:
	if not BACAK_KUYRUK_ACIK:
		return
	if rig.lock > 0 or rig.emote_hazir > 0:
		_bk_t = BACAK_KUYRUK
	elif _w2 <= 0.0:
		_bk_t = 0.0
	else:
		_bk_t = maxf(0.0, _bk_t - dt)
	_bacak_kuyruk = _bk_t > 0.0


## Klip sürüyor mu (Rig bekler; bitince tepki kilitsiz biter)
func tepki_suruyor() -> bool:
	return _em_kalan > 0.0


func _tepki_guncelle(dt: float) -> void:
	_em_kalan -= dt
	if TEPKI_YURU_KES and rig.speed >= YURU_ESIK:
		_em_kalan = 0.0
	if kisi.get("talking") == true or kisi.get("chatting") == true or rig.speed >= YURU_ESIK or not _k1_mi():
		_em_kalan = minf(_em_kalan, TEPKI_KES)
	if _em_kalan <= 0.0:
		_em_kalan = 0.0


## Katman 1 koşulu: yalnız yürüyen/koşan/duran, eli boş, dik, işsiz kişi
const K1_IM := ["armed", "shoulder_load", "yigilma", "grip_lean", "geri_yuru"]

func _k1_mi() -> bool:
	_alt_k1 = false
	if not kisi.is_processing() or _dis_t > 0.0:
		return false
	if rig.lock != 0 or rig.activity != "" or rig.shield_up != 0 or rig.beam_arm or not rig._durus.is_empty():
		return false
	if rig.emote_hazir > 0:
		return false        # W19M onarım 2: tepkinin hazırlığı (Rig.EMOTE_HAZIR: katman 2'ye geçiş bekleyişi kilitten önce)
	if rig._holding[0] or rig._holding[1] or rig.tuck_l:
		return false
	for m in K1_IM:
		if kisi.has_meta(m):
			return false
	if kisi is Soldier and (kisi as Soldier).pose != "stand":
		return false
	if kisi.has_method("is_busy") and kisi.is_busy():
		return false
	if kisi.get("work_focus") != null and int(kisi.get("work_focus")) > 0:
		return false
	if absf(kisi.rotation.x) > 0.05 or absf(kisi.rotation.z) > 0.05:
		return false
	if absf(rig.body.rotation.z) > 0.3 or absf(rig.body.rotation.x) > 0.4 or _govde_fk_y() < -0.1:
		return false
	# W19 K1 (adım 2): yürürken konuşan katman 1'de. Konuşma koşulu en sonda (tur 2): öbür koşullar tutuyorsa katman 2'yi
	# yalnız konuşma istiyor; bu konuşmada yürüdüyse alt beden katman 1'de kalır (_alt_k1)
	if (kisi.get("talking") == true or kisi.get("chatting") == true) \
			and not (_YURUKONUS and _yuru_t > 0.0 and _yuru_klip_iyi()):
		_alt_k1 = _konus_yuru
		return false
	return true


## W19 K1 (tur 2): Tripo walk klibi yer hızını karşılayabiliyor mu (doğal hızı YURU_DOGAL_EN'den az olan klip kök kaymalı)
func _yuru_klip_iyi() -> bool:
	return _v_walk * maxf(_dunya_olcek(), 0.01) >= YURU_DOGAL_EN


## W19 K1 (adım 1): karışım süresi (w: _w2 ya da kol: _w2k). 2->1: ayakta duran KARISIM_21, yürümeye geçen alt beden
## KARISIM. Kollar yürürken de KARISIM_21: kaynakları donmuş hedef (_kol_don); 0,2 sn'de el yürüme başında 2,7-5,1 m/s,
## 0,45'te 1,2-2,8 m/s (0,7'de 1,2-2,7; w19 k1 st2/p_yuru_b0*, biz_erkek4/nihat2/fatih, HEAD 2,6-3,2). 1->2: kilitsiz ve
## işsiz konuşma/sohbet girişi KARISIM_KONUS (jest girişi); tepki, stamp, eşya, iş girişi KARISIM. Tur 2: ayakta kolların
## 2->1'i KARISIM_KOL21; yürürken 1->2 (bebek yürüyüşü ile Tripo walk'ın karışımı, ör. kök kaymalı klipte konuşarak yürüyen)
## HEAD gibi KARISIM: iki yürüyüşün karışımı uzarsa ayak kayar
func _karisim_sure(hedef: float, w: float, kol := false) -> float:
	var yuruyor := rig.speed >= YURU_ESIK
	if hedef < w:
		if kol:
			return KARISIM_21 if yuruyor else KARISIM_KOL21
		return KARISIM if yuruyor else KARISIM_21
	if not yuruyor and (kisi.get("talking") == true or kisi.get("chatting") == true) and rig.lock == 0 and rig.activity == "":
		return KARISIM_KONUS
	return KARISIM


## W19 K1 (adım 1): katman 1 koşulu sağlandığında bebeğin kolu dinlenmede mi (jest ağırlığı sönmüş, kol yanda ve dik, dirsek
## açık)? Değilse katman 2 sürer (en çok KOL_DINLEN_EN). Yürümeye geçende ve süren kıpırdanmada beklenmez. Bir kez
## sağlanınca katman 1 koşulu düşene dek sağlanmış sayılır (kol salınımıyla gidip gelmesin)
func _kol_dinlende(dt: float) -> bool:
	if _dinlen_bekle >= KOL_DINLEN_EN or rig.speed >= YURU_ESIK or rig._fid_left > 0.0:
		return true
	_dinlen_bekle += dt
	if rig.jest_agirlik("r") > 0.05 or rig.jest_agirlik("l") > 0.05:
		return false
	for e: Array in [[rig.arm_r, rig.elbow_r, 1.0], [rig.arm_l, rig.elbow_l, -1.0]]:
		var a: Node3D = e[0]
		var el: Node3D = e[1]
		if a == null:
			continue
		if absf(a.rotation.x) > 0.3 or absf(a.rotation.z - rig.arm_rest_z * float(e[2])) > 0.25:
			return false
		if el != null and el.rotation.x < -0.55:
			return false
	_dinlen_bekle = KOL_DINLEN_EN
	return true


## G34: bebeğin gövdesinin FK yüksekliği (Ayak IK'sı eğimde/basamakta gövdeyi indirir: o iniş çömelme değildir; 26
## merdivenin üstünde kişi katman 2'ye düşüp bebeğin bacaklarına geçiyordu)
func _govde_fk_y() -> float:
	var ay = rig.ayak
	if ay != null and ay._has_w and is_equal_approx(rig.body.position.y, ay._w_by):
		return ay._fk_by
	return rig.body.position.y


## Modelin dünya ölçeği (olcek × bebek gövdesinin dünya ölçeği: kişinin ölçeği ve çocukta gövde küçültmesi dahil)
func _dunya_olcek() -> float:
	return olcek * rig.body.global_basis.get_scale().y if rig.body.is_inside_tree() else olcek * kisi.scale.y * rig.body.scale.y


const YURU_KOS := ["walk", "run"]

func _animasyon(delta: float) -> void:
	var sc := maxf(_dunya_olcek(), 0.01)
	var v := rig.speed
	var ad_ := ""
	var hiz := 1.0
	if _em_kalan > 0.0 and _em_klip != "":
		# G34 bölgesi (_animasyon, speed_scale), W19 adım 12: tepki klibi kendi hızıyla (speed_scale 1), girişte TEPKI_GIRIS
		# karışımı; klip sürerken yürüme/boşta seçimi yapılmaz (erken dönüş)
		_cik_klip = ""
		if _anim != _em_klip:
			ap.speed_scale = _tepki_hiz(_em_klip)
			ap.play(_em_klip, TEPKI_GIRIS)
			_hip_pay(TEPKI_GIRIS)
			_anim = _em_klip
		return
	var geri := false
	var f_hedef := 1.0
	var h_ham := -1.0       # hızın animasyonun doğal hızına oranı (yürü/koş); kadans = h_ham / adım boyu
	var yon_once := _yon34
	if _ayak34:
		# G34 HIZ EŞLEMESİ: kişinin kendi hızı (Rig.speed 0,17 sn gecikmeli: kalkış/duruşta ayak kayıyordu); adım hızın
		# doğrultusunda (yan yürüyüşte yanlamasına, 100°'den geride geri geri); yavaşta adım kısalır (en çok %45), kadans
		# adım boyuyla: basan ayak dünyada tam hızla geri gider
		v = _v34
		_yon34 = 0.0
		var aci_ham := 0.0
		if v > 0.05:
			var fw := kisi.basis.z
			var a := atan2(fw.x, fw.z)
			var b := atan2(_vel34.x, _vel34.z)
			var aci := wrapf(b - a, -PI, PI)
			aci_ham = aci
			# G43: köşede kök döndü, süzülmüş hız birkaç kare daha eski yönde: "geri geri yürüyor" sayılıyor, döngü 4-6 kare tersine
			# sarıp basma maskesini bozuyordu. Yürürken geri yürüyüşe ancak GERI_BEKLE sn sürerse geçilir
			_geri_t = _geri_t + delta if absf(aci) > 1.75 else 0.0
			if absf(aci) > 1.75 and (not _yongor43 or _anim not in YURU_KOS or ap.speed_scale < 0.0 or _geri_t > GERI_BEKLE):
				geri = true
				aci = wrapf(aci - PI, -PI, PI)
			_yon34 = clampf(aci, -1.6, 1.6)
		if _itki43 and _anim in BOSTA and v > YAVAS_ESIK * 0.5 and (absf(aci_ham) > 1.0 or _itki_t > 0.0):
			if _itki_p == Vector3.INF:
				_itki_p = kisi.position
			_itki_t += delta
			if _itki_t < ITKI_T and _itki_p.distance_to(kisi.position) < ITKI_M * kisi.scale.y:
				v = 0.0
				geri = false
				_yon34 = 0.0
		elif _itki_t > 0.0 and v < YAVAS_ESIK * 0.5:
			_itki_t = 0.0
			_itki_p = Vector3.INF
		if _eylem37 and _kok_durdu():
			v = 0.0      # G37: kök durdu; kalan yol yürüyüş döngüsüyle değil GAyak'ın son adımlarıyla (ey_kalan)
	# G34: yavaş yürüyüş de yürüme döngüsüyle (kısa adım, kadans adım boyuyla); boşta animasyonu yalnız gerçekten dururken
	# (0,12 m/sn altı: yerinde kıpırdama, dönüş GAyak'ın yordamsal adımıyla)
	var yuru_esik := YURU_ESIK if not _ayak34 else (YAVAS_ESIK * 0.7 if _anim == "walk" else YAVAS_ESIK)
	if _kosu_mu(v, sc, yuru_esik if _durkes else YURU_ESIK):
		ad_ = "run"
		hiz = clampf(v / (_v_run * sc), 0.5, 2.0)
		if _ayak34:
			# Koşu: animasyonun iki katından hızlı koşuda adım da uzar (en çok %60; sahne betiğinin hızlı koşturması)
			var h := v / maxf(_v_run * sc, 0.01)
			f_hedef = clampf(h / 2.0, 1.0, 1.6)
			if _kadans43:
				f_hedef = _kos_boyu(v, h, sc)
			hiz = clampf(h / f_hedef, 0.5, 2.5)
			h_ham = h
	elif v > yuru_esik or (_anim in YURU_KOS and _yolda()):
		ad_ = "walk"
		hiz = clampf(v / (_v_walk * sc), 0.35, 2.2)
		if _ayak34:
			var h := v / maxf(_v_walk * sc, 0.01)
			f_hedef = (clampf(_insan_adimi(v, h, sc), 0.3, YURU_BOY_EN) if _kadans43 else clampf(h, 0.3, 1.0)) * (float(YURU_BOY.get(ad, 1.0)) if _tip37 else 1.0)
			hiz = clampf(h / f_hedef, 0.3, 2.2)
			h_ham = h
	else:
		_bos_t -= delta
		if not _gecis0:
			hiz = _bos_hiz
		if _anim in BOSTA and _bos_t > 0.0:
			ad_ = _anim
		else:
			ad_ = _bos_sec() if _anim in BOSTA else "idle"
			var an := ap.get_animation(ad_)
			_bos_t = (an.length if an else 8.0) / maxf(hiz, 0.1)
			if ad_ == _anim and not _gecis0:
				_bos_t = BOS_ERTE * (0.75 + 0.5 * _rng.randf())      # komşular öbür klipleri oynatıyor: ertelendi
	if ad_ == "walk" and not _hizligir0 and not _esik0:
		hiz = minf(hiz, KOSU_GIR)      # W19Y (adım 10): walk en çok 2,0 hızda; eşiği kısa aşan hız koşuya geçirmez (KOSU_ASIM)
	if _kos_dur and ad_ == "run":
		# W19Y (adım 13): hızlı duruş (_kosu_mu): run'ın evresi dondurulup boşta klibine (aşağıda _cikis_karisim)
		hiz = _bos_hiz if not _gecis0 else 1.0
		_bos_t -= delta
		ad_ = _anim if _anim in BOSTA else "idle"
	if not ap.has_animation(ad_):
		ad_ = "idle"
	# Merdivende adım kısa (GAyak önde basamak görünce): tam adımda salınan ayak iki basamak yukarıya uzanıyordu
	if _ayak34 and _ga != null and ad_ == "walk":
		f_hedef *= lerpf(1.0, 0.6, float(_ga.merdiven))
	# Adım boyu ve doğrultusu yumuşak değişir (sahne betiğinin kesik kesik hızı salınan ayağı bir karede sıçratıyordu)
	var ky := clampf(delta / 0.25, 0.0, 1.0)
	_f_adim = lerpf(_f_adim, f_hedef, ky)
	_yon34 = lerp_angle(yon_once, _yon34, ky)
	if _ayak34 and ad_ in YURU_KOS and h_ham > 0.0:
		hiz = clampf(h_ham / maxf(_f_adim, 0.3), 0.3, 2.5)      # kadans yumuşak adım boyuyla: basan ayak tam hızla
		if ad_ == "walk" and not _hizligir0 and not _esik0:
			hiz = minf(hiz, KOSU_GIR)      # W19Y (adım 10) G34 kadansından sonra da: walk en çok 2,0 hızda
		if _kalkis37 and _ga != null and ad_ == "walk" and _anim == "walk" and _gecis_t < KALKIS_T and v > 0.1:
			# Kalkışta (dönerek, birden hızlanarak) basılı ayak klibin evinden geride kaldıysa salınan ayak erken basar: döngü
			# farkı KALKIS_YET sn'de kapatacak kadar hızlanır (öne geçtiyse yavaşlar)
			hiz *= clampf(1.0 + float(_ga.gecikme) / maxf(v * KALKIS_YET, 0.05), 0.75, KALKIS_HIZ)
		elif _donadim43 and _ga != null and ad_ == "walk" and _anim == "walk" and _don_yakin > 0.0:
			# G43 YÜRÜRKEN DÖNÜŞTE KADANS: geri dönen kişinin hızı sıfırdan geçiyor, döngü ağırlaşıyor (2 sn'lik adım); salınan ayak
			# inemeden basılı ayak evinden kopuyor, iki ayak da gövdenin gerisine düşüyordu. İnsan dönerken kısa ve sık adım atar
			_don_kat = move_toward(_don_kat, clampf(1.0 + float(_ga.gecikme) / 0.4, 0.95, DON_KAT_EN), delta * 3.0)
			hiz = maxf(hiz, DON_KADANS) * _don_kat
			_don_yakin -= delta
		else:
			_don_kat = 1.0
	ap.speed_scale = -hiz if geri else hiz
	_gecis_t += delta
	if ad_ != _anim or not ap.is_playing():
		var gecis := _anim != ad_
		# G34 bölgesi (_animasyon), W19 adım 12: tepki klibinden çıkış TEPKI_CIKIS ile. W19M onarım 2: boşta klibine çıkışta
		# karışımı AnimationPlayer değil _cikis_karis yapar (smoothstep; TEPKI_CIKIS_YUMUSAK)
		var cik := _anim == _em_klip and _em_klip != "" and not (TEPKI_YURU_KES and ad_ in YURU_KOS)
		var yumusak := cik and gecis and TEPKI_CIKIS_YUMUSAK and ad_ in BOSTA
		if yumusak:
			_cikis_bas(_em_klip, ap.current_animation_position)
		if cik and gecis:
			ap.play(ad_, 0.0 if yumusak else TEPKI_CIKIS)
			_hip_pay(TEPKI_CIKIS)
			if ad_ in BOSTA:
				ap.seek(_rng.randf() * ap.current_animation_length * 0.5, true)
		elif gecis and ad_ in BOSTA and _anim != "" and not _gecis0:
			# W19Y (adım 11): yeni klip şimdiki poza en yakın evresinden; boşta klipleri arası uzun karışım, klip bitmeden
			# (karışım bitişte tamamlanır) değişir
			var ks := BOS_KARISIM if _anim in BOSTA else _cikis_karisim(v)
			ap.play(ad_, ks)
			_hip_pay(ks)
			var t0 := _yakin_evre(ad_)
			ap.seek(t0, true)
			_bos_t = maxf(ap.current_animation_length - t0 - BOS_KARISIM, BOS_KARISIM + 0.5) / maxf(hiz, 0.1)
		else:
			var kr := _cikis_karisim(v) if gecis and _anim != "" else 0.0
			var ue := -1.0
			if _kosuevre37 and gecis and not geri and ad_ in YURU_KOS and _anim in YURU_KOS and ap.current_animation == _anim:
				ue = _evre_tasi(_anim, ad_)
				if ue >= 0.0:
					kr = maxf(kr, KOSU_KARISIM * maxf(absf(ap.speed_scale), 0.3))
			ap.play(ad_, kr)
			if ue >= 0.0:
				ap.seek(ue * ap.current_animation_length, true)
			if gecis:
				_hip_pay(kr)
			if gecis and ad_ in BOSTA:
				ap.seek(_rng.randf() * ap.current_animation_length * 0.5, true)
			elif gecis and _kalkis37 and _ayak34 and _ga != null and not geri and ad_ in YURU_KOS and _anim not in YURU_KOS:
				var u0 := _kalkis_evre(ad_)
				if u0 >= 0.0:
					ap.seek(u0 * ap.current_animation_length, true)
		if gecis:
			_gecis_t = 0.0
			if ad_ in YURU_KOS and _anim in YURU_KOS:
				_kosu_gecis_t = 0.0
		_anim = ad_
	var la_h := 1.0 if _anim == "look_around" and not _la_ort.is_empty() else 0.0
	_la_w = move_toward(_la_w, la_h, delta / (BOS_KARISIM if la_h > 0.0 or _anim in BOSTA else KARISIM))


## G37 YÜRÜYÜŞE KALKIŞ: döngü hep 0. evreden (bir ayak salınımın ortasında) başlıyordu. Hangi ayağın geride, hangisinin adımda
## olduğuna bakılmadığından adımdaki ayak yeniden salınıyor (yarım saniye havada), basılı ayak 50 cm geride kalıp sürükleniyor,
## leğen 5-6 cm çöküyordu (hamal: 90,7 -> 85,1). Kalkan ayak adımdaki ayaktır (kaldığı yerden), yoksa gidiş yönünde geride
## olan; evre o ayağın salınımının başından. -1: maske yok. GDERI_KALKIS0=1: eskisi
static var _kalkis37 := not OS.has_environment("GDERI_KALKIS0")
const KALKIS_U := 0.22      # salınımın bu anından (ayak yerden yeni kalkmış)
const KALKIS_T := 0.9
const KALKIS_YET := 0.16
const KALKIS_HIZ := 1.9

func _kalkis_evre(an_ad: String) -> float:
	var yon := Vector3(_vel34.x, 0.0, _vel34.z)
	yon = yon.normalized() if yon.length() > 0.01 else kisi.global_transform.basis.z.normalized()
	var s := -1
	var u := KALKIS_U
	for i in 2:
		if float(_ga.adim[i]) >= 0.0:
			s = i
			u = clampf(float(_ga.adim[i]), KALKIS_U, 0.85)
	if s < 0:
		if _ga.son[0] == Vector3.INF or _ga.son[1] == Vector3.INF:
			return -1.0
		s = 0 if (_ga.son[0] as Vector3).dot(yon) < (_ga.son[1] as Vector3).dot(yon) else 1
	for z: Dictionary in _zincir:
		if z["tur"] != "bacak" or (0 if z["yan"] == "l" else 1) != s:
			continue
		var mk: PackedByteArray = _hip_ort.get("@basma_%s_%d" % [an_ad, z["kem"][2]], PackedByteArray())
		var n := mk.size()
		# En uzun salınım dilimi: başı ve boyu
		var en := 0
		var bas := -1
		for i in n:
			if mk[i] == 0 and mk[(i + n - 1) % n] == 1:
				var k := 0
				while k < n and mk[(i + k) % n] == 0:
					k += 1
				if k > en:
					en = k
					bas = i
		if bas >= 0:
			return fposmod((float(bas) + u * float(en)) / float(n), 1.0)
	return -1.0


## G37 YÜRÜYÜŞ TİPİ: herkes aynı adım boyu ve kadansla yürüyordu. Adım boyu kişinin klibinin katı; kadans hızdan çıkar (kısa adım
## sık, uzun adım ağır), basan ayak yine tam hızla geri gider. Kadın 0,88; yaşlı ve din adamı 0,8; asker 1,06; hükümdar ve
## soylu 1,04. Listede olmayan 1. GDERI_TIP0=1: eskisi
static var _tip37 := not OS.has_environment("GDERI_TIP0")
static var YURU_BOY := _yuru_boy()

static func _yuru_boy() -> Dictionary:
	var d := {}
	for a: String in ["biz_kadin", "biz_kadin2", "biz_kadin3", "edirneli_kadin", "saniye", "ece", "deniz", "kleopatra", "curie",
			"buro_hatice", "buro_memure", "buro_nuran", "s1977_kadin", "s1977_kadin_b", "s1977_teyze", "s1977_kiz", "s1977_gelin", "s2026_kadin", "s2026_kadin_b"]:
		d[a] = 0.88
	for a: String in ["hikmet", "aksemseddin", "biz_kesis", "biz_papaz", "dervis", "gurani", "halil", "halil2", "isidoros",
			"osm_ulema", "theodoros", "sokrates", "galileo", "leonardo", "nasreddin", "evliya"]:
		d[a] = 0.8
	for a: String in ["asker_yeniceri", "asker_yeniceri_kirmizi", "asker_yeniceri_mavi", "asker_yeniceri_yesil", "azap", "azap2", "azap3a", "azap3b", "azap3c", "biz_mizrakci", "biz_muhafiz",
			"biz_mizrakci2", "biz_muhafiz2", "biz_okcu2", "osm_okcu", "biz_okcu", "sipahi", "cavus", "ceneviz_asker", "giustiniani", "giustiniani2", "karaca_bey", "roma_lejyoner"]:
		d[a] = 1.06
	for a: String in ["fatih", "imparator", "notaras", "minotto", "zaganos", "kanuni", "sezar"]:
		d[a] = 1.04
	return d


## G43 KADANS: insan hızlanınca hem adımı uzar hem sıklaşır. Yürüyüşte adım boyu yavaşta hızla doğru orantılı kısalıyor (kadans
## sabit: 0,6 m/sn'de yarım adımla aynı telaş), hızlıda hiç uzamıyordu (2 m/sn'de iki kat hızlı oynayan kısa adım). Koşuda tersi:
## adım klibinki, kadans hızla iniyordu (2 m/sn'de saniyede 1,7 adım: havada asılı ağır çekim hamle; sağlıklı koşu 2,6-3).
## Yürüyüşte adım boyu ~ hızın YURU_USTU'nca kuvveti; koşuda sıklık hızdan (KOS_SIK), adım kalan. GDERI_KADANS0=1: eskisi
static var _kadans43 := not OS.has_environment("GDERI_KADANS0")
const YURU_USTU := 0.55
const YURU_BOY_EN := 1.35
const KOS_SIK := 2.45           # adım/sn, hız 0'a uzatılmış; her m/sn'de KOS_SIK_V artar (2 m/sn: 2,7; 3,6: 2,9)
const KOS_SIK_V := 0.12
var _kos_adim := 0              # koşu klibindeki adım sayısı (iki bacağın salınımı; ilk koşuda sayılır)

func _kos_boyu(v: float, h: float, sc: float) -> float:
	if _kos_adim == 0:
		for z: Dictionary in _zincir:
			if z["tur"] != "bacak":
				continue
			var mk: PackedByteArray = _hip_ort.get("@basma_run_%d" % z["kem"][2], PackedByteArray())
			for i in mk.size():
				if mk[i] == 0 and mk[(i + mk.size() - 1) % mk.size()] == 1:
					_kos_adim += 1
		if _kos_adim == 0:
			_kos_adim = -1
	if _kos_adim < 0:
		return clampf(h / 2.0, 1.0, 1.6)
	# Kısa boylu (çocuk) sık adım atar: sıklık ~ boyun kareköküyle ters
	var hb := sc / maxf(olcek, 0.01)
	var sik := (KOS_SIK + KOS_SIK_V * v / hb) / sqrt(maxf(hb, 0.3))
	var klip_sik := float(_kos_adim) / maxf(ap.get_animation("run").length, 0.01)
	return clampf(h * klip_sik / sik, 0.4, 1.6)


## G43 İNSAN ADIMI: adım boyu modelin klibindeki hızından türüyordu; klibi uzun adımlı modeller (yeniçeri, mızrakçı) 1,3-2 m/sn'de
## insandan %7-14 uzun atıyor, 2 m/sn'de arka ayak kalçanın 65 cm gerisine kalıp bacak yetişmeyince parmak bir karede 3,4 cm
## sürünüyordu. Adım = kök(0,39 v) m (1,75 m boyda; boyun 0,75'inci kuvvetiyle). GDERI_ADIMBOY0=1: eskisi
static var _adimboy43 := not OS.has_environment("GDERI_ADIMBOY0")
const ADIM_W := 0.39
var _yur_adim := 0              # yürüyüş klibindeki adım sayısı

func _insan_adimi(v: float, h: float, sc: float) -> float:
	if not _adimboy43 or _v_walk < 0.3:
		return pow(h, YURU_USTU)
	if _yur_adim == 0:
		for z: Dictionary in _zincir:
			if z["tur"] == "bacak":
				var mk: PackedByteArray = _hip_ort.get("@basma_walk_%d" % z["kem"][2], PackedByteArray())
				for i in mk.size():
					if mk[i] == 0 and mk[(i + mk.size() - 1) % mk.size()] == 1:
						_yur_adim += 1
		if _yur_adim == 0:
			_yur_adim = -1
	if _yur_adim < 0:
		return pow(h, YURU_USTU)
	var klip := _v_walk * sc * ap.get_animation("walk").length / float(_yur_adim)      # klibin kendi adımı (m)
	var boy := 1.03 * sc / maxf(olcek, 0.01)      # 1,8 m / 1,75 m × kişinin ölçeği
	return sqrt(ADIM_W * v) * pow(boy, 0.75) / maxf(klip, 0.05)


## G37 YÜRÜYÜŞ <-> KOŞU EVRESİ (31o azap2, 2,2 -> 1,7 m/sn): yeni klip bacakların evresine bakmadan 0'dan başlıyor, basan ayak
## salınana karışıyor, çömelik koşu pozu 0,07 sn'de dimdik kalkıyordu. Yeni klip, basan (yoksa inmek üzere olan) ayağın eski
## klipteki evresinden başlar ve KOSU_KARISIM gerçek saniyede karışır. Hız çıkış eşiğinin KOSU_YAVAS katının altına inince
## kalış süresi (KOSU_KALIS) beklenmez: koşu klibi 1,7 m/sn'de ağır çekim hamle olarak sürüyordu. GDERI_KOSUEVRE0=1: eskisi
static var _kosuevre37 := not OS.has_environment("GDERI_KOSUEVRE0")
const KOSU_YAVAS := 0.9
const KOSU_KARISIM := 0.3

## Maskenin en uzun salınımı: x başı, y boyu (dilim); yoksa (-1, 0)
static func _salinim_dilimi(mk: PackedByteArray) -> Vector2i:
	var n := mk.size()
	var en := Vector2i(-1, 0)
	for i in n:
		if mk[i] == 0 and mk[(i + n - 1) % n] == 1:
			var k := 0
			while k < n and mk[(i + k) % n] == 0:
				k += 1
			if k > en.y:
				en = Vector2i(i, k)
	return en

func _evre_tasi(eski: String, yeni: String) -> float:
	var u := ap.current_animation_position / maxf(ap.current_animation_length, 0.01)
	var en := -1.0
	var cik := -1.0
	for z: Dictionary in _zincir:
		if z["tur"] != "bacak":
			continue
		var ma: PackedByteArray = _hip_ort.get("@basma_%s_%d" % [eski, z["kem"][2]], PackedByteArray())
		var mb: PackedByteArray = _hip_ort.get("@basma_%s_%d" % [yeni, z["kem"][2]], PackedByteArray())
		var a := _salinim_dilimi(ma)
		var b := _salinim_dilimi(mb)
		if a.x < 0 or b.x < 0 or a.y >= ma.size() or b.y >= mb.size():
			return -1.0
		var n := float(ma.size())
		var d := fposmod(u * n - float(a.x), n)
		var salinan := d < float(a.y)
		var f := d / float(a.y) if salinan else (d - float(a.y)) / (n - float(a.y))
		# Basan ayak önce gelir (iki ayak da basıyorsa yeni basan); havadaysa inişe en yakın olan
		var deg := f if salinan else 3.0 - f
		if deg > en:
			en = deg
			var m := float(mb.size())
			cik = fposmod((float(b.x) + (f * float(b.y) if salinan else float(b.y) + f * (m - float(b.y)))) / m, 1.0)
	return cik


## W19Y (plan adım 13) KOŞUDAN ÇIKIŞ karışımı: run'dan walk/boşta klibine KARISIM × clamp(süzülmüş hız / hız, 1, 2.5).
## kol_dinamik kos_ani (3,5 m/sn'den doğal sönüşle duruş, rig.speed exp(-6t)): 0,2 sn karışımda run kolu (dirsek ~90°, el
## önde) boşta pozuna kare başı 0,062-0,099 boy iniyordu (ölçüt <= 0,05). Yavaş yavaşlamada oran ~1: karışım kısa kalır
## (sabit ×2,5 reddedildi: durduktan sonra kol havada kalır). Hızlı duruşta (_kos_dur) run'ın kendi oynatma hızı 0'a
## alınır (AnimationPlayer.play aynı klipte karışımsız: evre yerinde kalır, ortak speed_scale'e dokunulmaz) ve donmuş koşu
## pozundan boşta klibine KOSU_DUR_KARISIM gerçek saniyede geçilir (oynatıcının karışımı speed_scale hızıyla tükenir).
## Yalnız önceki karışım bitmişken (walk->run karışımı sürerken dondurma o karışımı keserdi)
func _cikis_karisim(v: float) -> float:
	if _anim != "run" or _kosucikis0 or _v_suz < 0.0:
		return KARISIM
	if _kos_dur and _gecis_t > KARISIM * KOSU_CIKIS_EN and ap.current_animation == "run":
		ap.play("run", 0.0, 0.0)
		return KOSU_DUR_KARISIM * maxf(ap.speed_scale, 0.1)
	return KARISIM * clampf(_v_suz / maxf(v, 0.05), 1.0, KOSU_CIKIS_EN)


## W19Y: süzülen değerler (her güncellemede, katman 2'de de): eşiğin hızı _v_suz (adım 10), kalış sayacı, bebek gövdesi
## yüksekliğinin ortalaması (_govde_duzelt)
func _suz_guncelle(dt: float) -> void:
	_v_suz = rig.speed if _v_suz < 0.0 else lerpf(_v_suz, rig.speed, 1.0 - exp(-dt / V_SUZ_T))
	_son_dt = dt
	_kosu_gecis_t += dt
	var by := rig.body.position.y
	_govde_y = by if _govde_y == INF else lerpf(_govde_y, by, 1.0 - exp(-dt / GOVDE_SUZ_T))
	_govde_h = move_toward(_govde_h, 1.0 if (_anim == "walk" or _anim == "run") else 0.0, dt / KARISIM)


## W19Y (adım 10): koşu mu? Eşik modelin doğal yürüme hızından (giriş KOSU_GIR × v_walk; çıkış girişin KOSU_CIK / KOSU_GIR'i),
## süzülmüş hızla (_v_suz); ham hız yürüme eşiğinin altındaysa koşu yok (süzülmüş hız duruşta geriden gelir). Çıkış eşiği
## girişle birlikte ölçeklenir: KOSU_ESIK_ALT'a dayanan çocukta (giriş 1,71-1,74) planın 1,75 × v_walk'ı da 1,70'e
## kıskaçlanıp histerezis 0,01-0,04 m/sn'ye iniyordu (yv2: titreşimli 1,6'da walk<->run 4-5 kez)
## G43 KOŞUDAN İNİŞ: hız yürüyüşe düştükten sonra süzülmüş hız eşiği 0,3 sn geç geçiyor, koşu klibi 1,1 m/sn'de ağır çekim
## sürüyordu: arka ayak parmak ucunda bekliyor, iki topuk birden kalkık (kör tur 2: 28o Urban). Ham hız çıkış eşiğinin
## KOSINIS_K katının altında KOSINIS_T sn kalırsa beklemeden yürüyüşe geçilir. GDERI_KOSINIS0=1: eskisi
static var _kosinis43 := not OS.has_environment("GDERI_KOSINIS0")
const KOSINIS_K := 0.85
const KOSINIS_T := 0.05
var _kosinis_t := 0.0

func _kosu_mu(v: float, sc: float, taban := YURU_ESIK) -> bool:
	if _esik0:
		return v > KOSU_ESIK * sc / 1.8
	# W19Y4: hızlı duruş durumu çağıranın walk eşiğinin (taban; G34'te YAVAS_ESIK) altına dek sürer: YURU_ESIK'te bırakılınca
	# sönen hız (0,12–0,35) duruştan 3–4 kare sonra 2 kare walk seçtiriyordu (ayak 9–14 cm/kare sıçrıyordu)
	if v <= taban:
		_kos_dur = false
		_asim = 0.0
		return false
	# W19Y (adım 13): koşarken hızla duruyor (süzülmüş hız ham hızın KOSU_DUR_ORAN katından büyük): run dondurulup boşta
	# klibine geçilir (_animasyon), hız yeniden artana dek (oran düşer) walk/run seçilmez
	_kos_dur = (_anim == "run" or _kos_dur) and not _kosucikis0 and _v_suz > KOSU_DUR_ORAN * v and not _yolda()
	if _kos_dur:
		return true
	# Kıskaç sınırları 1,8 m'lik kişinin: bebeğin dünya boyuyla (sc / olcek; çocukta COCUK_BOY) ölçeklenir. Mutlak 1,7 m/sn
	# küçük kişide walk'ı eşikte 2,0'ın üstünde oynatırdı (yv2: KOSU_ESIK_ALT ölçeklenmiyor)
	var hb := sc / maxf(olcek, 0.01)
	var e_gir := clampf(_v_walk * sc * KOSU_GIR, KOSU_ESIK_ALT * hb, KOSU_ESIK_UST * hb)
	var esik := e_gir * (KOSU_CIK / KOSU_GIR if _anim == "run" else 1.0)
	if _anim != "run" and not _hizligir0:
		_asim = maxf(0.0, _asim + (v - e_gir) * _son_dt)
		if _asim > KOSU_ASIM:
			# Hızlanıyor (yukarıda): süzülmüş hız da ham hıza çekilir ki bir sonraki karede çıkış eşiğinin altında kalıp walk'a dönmesin
			_v_suz = maxf(_v_suz, v)
			_asim = 0.0
			return true
	else:
		_asim = 0.0
	if _kosinis43 and _anim == "run":
		_kosinis_t = _kosinis_t + _son_dt if v < esik * KOSINIS_K else 0.0
		if _kosinis_t > KOSINIS_T:
			_kosinis_t = 0.0
			_v_suz = v
			return false
	if _anim in YURU_KOS and _kosu_gecis_t < KOSU_KALIS and not _kosukalis0 \
			and not (_kosuevre37 and _anim == "run" and _v_suz >= 0.0 and _v_suz < esik * KOSU_YAVAS):
		return _anim == "run"
	# Boştan (hızlı duruştan hemen sonra yeniden yürüyen) süzülmüş hız eski koşu hızında kalmış olabilir: ham hızdan büyük alınmaz
	var vs := v if _v_suz < 0.0 else (_v_suz if _anim in YURU_KOS else minf(_v_suz, v))
	return vs > esik


## W19Y AYAK (G34 bölgesine en küçük dokunuş: _son_ic'te iki model.position.y atamasının ardından birer satır). Model bebeğin
## gövdesine (rig.body) bağlı; katman 1'de bebeğin yordamsal yürüyüşü Tripo klibinin adımından bağımsız iki şey katıyor:
## (1) yükseklik: Rig'in adım salınımı (|sin| × 0,035 × genlik) ve Ayak IK'sının leğen inişi body.position.y'yi ~2,3 Hz'de
## 1,6 cm oynatıyor (tolga 0,9 m/sn: -0,7..-2,4 cm): basan ayak temas boyunca 1-2 cm gömülüp kalkıyor; (2) eğim: öne eğilme
## (0,06 + koşu × 0,14) × genlik rad (1,6 m/sn'de 1,8°, 3,5'te 4,6°; Tripo klibinin kendi eğikliğine ek) ve yalpa
## (±0,035 × genlik rad, bebeğin adım evresinde): ayak kilidi (_ayak_kilit) iskelet uzayında ölçtüğünden öndeki (inen) ayak
## dünyada d × eğim kadar (koşuda ~3,6 cm) erken yere değip kilitlenmeden ilerliyor. Sonuç G25 ayak_kayma tolga 0,9: ayak en
## alçağın 0,8-1,3 cm üstünde kilitlenmeden kare başı 4,6 cm ilerliyor, 9,2 cm (HEAD'de 8 sn'de bir; adım 9'un klip evresi
## kaymasıyla 3 sn'lik pencereye %30 düşüyordu; w19 y olc3/tani_bob). Model katman 1'de gövdenin yalnız yönünü (y ekseni)
## alır: eğim modelin dönüşünden ve konumundan geri alınır; yüksekliğin GOVDE_SUZ_T süzgeçli ortalaması kalır (eğim/basamakta
## Ayak'ın yavaş inişi modeli taşır), adım frekansındaki kısmı çıkarılır (2,3 Hz'de %14'ü kalır). k: düzeltmenin ağırlığı
## (katman 1'de 1, geçişte 1 - w, katman 2'de 0: bebeğin gövdesi ve eşyaları modelle aynı yerde kalır), yalnız yürüyüş/koşu
## klibinde (_govde_h, KARISIM'la girer/çıkar): boşta bebeğin nefesi ve ağırlık aktarması modelde HEAD'deki gibi kalır
const GOVDE_SUZ_T := 0.5
var _govde_y := INF
var _govde_k := 0.0
var _govde_h := 0.0
static var _salinim0 := OS.has_environment("GDERI_SALINIM0")

func _govde_duzelt(k: float) -> void:
	k *= _govde_h
	if _salinim0 or (k <= 0.0 and _govde_k <= 0.0):
		return
	_govde_k = k
	var b := rig.body
	var tq := Quaternion(Vector3.UP, b.rotation.y).inverse() * Quaternion(b.basis.orthonormalized())
	var cq := Quaternion.IDENTITY.slerp(tq.inverse(), clampf(k, 0.0, 1.0))
	var sal := 0.0 if _govde_y == INF else (b.position.y - _govde_y) / maxf(b.scale.y, 0.01)
	model.basis = Basis(cq) * Basis(Vector3.UP, -PI * 0.5).scaled(Vector3.ONE * olcek)
	model.position = cq * Vector3(0.0, model.position.y - sal * k, 0.0)


## W19Y (adım 11, plan "ölçümden sonra gerekirse Upperarm'a %30-40 sönüm") LOOK_AROUND KOL SÖNÜMÜ: look_around'da üst kollar
## klibin kendi ortalama yerel dönüşüne LA_SONUM kadar çekilir. Gövde dönüşünde sarkan sol kol göğse göre 0,5-0,76 m/sn
## savruluyordu: bos_kol (10 kişi, 40 sn, üç yerleşim) hv > 0,5 karesi yüklemeden sonra 61/71/78, hepsi look_around'da sol el
## (ölçüt BK_SICRA <= 60). Ağırlık (_la_w) boşta karışımı (BOS_KARISIM) boyunca girer/çıkar, yürüyüşe geçişte KARISIM'la söner
const LA_SONUM := 0.35
var _la_ort := {}        # kemik indeksi -> look_around'ın ortalama yerel dönüşü
var _la_w := 0.0
static var _lasonum0 := OS.has_environment("GDERI_LASONUM0")

func _la_ort_kur() -> void:
	var an: Animation = ap.get_animation("look_around") if ap.has_animation("look_around") else null
	if an == null or _lasonum0:
		return
	for y in ["L_Upperarm", "R_Upperarm"]:
		if not _b.has(y):
			continue
		var iz := -1
		for i in an.get_track_count():
			if an.track_get_type(i) == Animation.TYPE_ROTATION_3D and str(an.track_get_path(i)).ends_with(":" + y):
				iz = i
		if iz < 0:
			continue
		var top := Vector4.ZERO
		var q0 := Quaternion.IDENTITY
		for k in 64:
			var q := an.rotation_track_interpolate(iz, an.length * float(k) / 64.0)
			if k == 0:
				q0 = q
			if q.dot(q0) < 0.0:
				q = -q
			top += Vector4(q.x, q.y, q.z, q.w)
		_la_ort[_b[y]] = Quaternion(top.x, top.y, top.z, top.w).normalized()


func _la_sonum() -> void:
	if _la_w <= 0.0:
		return
	for bi: int in _la_ort:
		skel.set_bone_pose_rotation(bi, skel.get_bone_pose_rotation(bi).slerp(_la_ort[bi], LA_SONUM * _la_w))


## W19Y (adım 11): sıradaki boşta klibi: süren klip ve yandaki komşuların klipleri dışında, havuz ağırlığıyla. Öbür
## kliplerin hepsini yanındakiler oynatıyorsa ve kendi klibini kimse oynatmıyorsa geçiş BOS_ERTE sn ertelenir (en çok
## BOS_ERTE_EN kez): yv1 bos_serit'te üç figüranın geçişi aynı karede tetiklenince üçüncüsü (iki klip komşularda) komşu
## dışlamasız ikinci tura düşüp 2,2 m ötedeki komşusuyla aynı klibi seçiyordu. Ertelemeler bitince en uzaktaki kullananın klibi
const BOS_ERTE := 3.0
const BOS_ERTE_EN := 2
var _bos_erte := 0
static var _komsuerte0 := OS.has_environment("GDERI_KOMSUERTE0")

func _bos_sec() -> String:
	if _gecis0:
		return BOSTA[_rng.randi() % BOSTA.size()]
	var komsu := {}          # klip -> onu oynatan en yakın komşunun uzaklığının karesi
	var p := kisi.global_position
	for g in _hepsi:
		if g != self and is_instance_valid(g) and g._w2 < 1.0 and g._anim in BOSTA and is_instance_valid(g.kisi):
			var d2: float = g.kisi.global_position.distance_squared_to(p)
			if d2 < KOMSU_R * KOMSU_R:
				komsu[g._anim] = minf(float(komsu.get(g._anim, INF)), d2)
	var aday: Array = []
	var top := 0.0
	for k: String in BOSTA:
		if k != _anim and not komsu.has(k) and ap.has_animation(k):
			aday.append([k, 1.0 if _boscesit0 else float(BOS_AGIRLIK[k])])
			top += float(aday[-1][1])
	if not aday.is_empty():
		_bos_erte = 0
		var r := _rng.randf() * top
		for e: Array in aday:
			r -= float(e[1])
			if r <= 0.0:
				return str(e[0])
		return str(aday[aday.size() - 1][0])
	if not _komsuerte0 and _anim in BOSTA and not komsu.has(_anim) and _bos_erte < BOS_ERTE_EN:
		_bos_erte += 1
		return _anim
	_bos_erte = 0
	var en := ""
	var en_d := -1.0
	for k: String in BOSTA:
		if k != _anim and ap.has_animation(k):
			var d: float = komsu.get(k, INF)
			if _komsuerte0:
				d = _rng.randf()
			if d > en_d:
				en_d = d
				en = k
	if en != "":
		return en
	return _anim if _anim in BOSTA else "idle"


## W19Y (adım 11): şimdiki poza en yakın evre (_poz_iz_olc'un 65 örneklik izinde, klibin ilk EVRE_ILK'i içinde).
## En iyi 3'ten rastgele seçim geçiş ortancasını 0,30'dan 0,32'ye çıkarıyordu (bos_kol); yan yana kişileri _bos_hiz ve
## komşu klibini dışlama ayırır
func _yakin_evre(an_ad: String) -> float:
	var an := ap.get_animation(an_ad)
	var iz: Array = (_poz_iz.get(ad, {}) as Dictionary).get(an_ad, [])
	if iz.size() < 2 or an == null:
		return _rng.randf() * (an.length if an else 1.0) * 0.5
	var su := _poz_izi()
	var adaylar: Array = []
	var n := iz.size()
	for i in maxi(1, int(n * EVRE_ILK)):
		var pz: PackedVector3Array = iz[i]
		var d := 0.0
		for j in pz.size():
			d += (pz[j] - su[j]).length_squared()
		adaylar.append([d, i])
	adaylar.sort_custom(func(a, b): return a[0] < b[0])
	var sec: Array = adaylar[0]
	return float(sec[1]) / float(n - 1) * an.length


## W19Y (adım 11): boşta kliplerinin 65 örneklik poz izi (_yakin_evre), model başına bir kez (döngü düzeltmesinden sonra).
## _olc_anim'den ayrı (o işlev G34'ün: ayak izleri, kök hareketi)
static var _poz_iz := {}

func _poz_iz_olc() -> void:
	if _gecis0 or _poz_iz.has(ad):
		return
	var o := {}
	for an_ad in BOSTA:
		var an := ap.get_animation(an_ad) if ap.has_animation(an_ad) else null
		if an == null:
			continue
		ap.play(an_ad)
		var iz: Array = []
		for k in 65:
			ap.seek(an.length * float(k) / 64.0, true)
			iz.append(_poz_izi())
		o[an_ad] = iz
	ap.stop()
	_poz_iz[ad] = o


## W19Y (adım 11) poz izi: iki el kalçanın kendi çerçevesinde (kalçanın konumu ve dönüşü çıkmış: gövdesi dönen klipte el
## dönüş kadar uzak sayılmasın) + kalçanın iskelete göre yönü (gövde dönüşü, iki ekseni 0,1 ağırlıkla)
func _poz_izi() -> PackedVector3Array:
	var hp := skel.get_bone_global_pose(_hip_i)
	var hb := hp.basis.orthonormalized()
	var ters := hb.inverse()
	return PackedVector3Array([ters * (skel.get_bone_global_pose(_b["L_Hand"]).origin - hp.origin),
		ters * (skel.get_bone_global_pose(_b["R_Hand"]).origin - hp.origin), hb.x * 0.1, hb.z * 0.1])


## Kişinin _process'i (Rig.update) bitti: pivotların bu andaki hâli. Kare sonunda farklıysa dış yazar var.
func _kaydet() -> void:
	var k := 0
	for p: Node3D in _pivs:
		var q := p.quaternion
		_snap[k] = q.x
		_snap[k + 1] = q.y
		_snap[k + 2] = q.z
		_snap[k + 3] = q.w
		k += 4
	var bp := rig.body.position
	_snap[k] = bp.y


const IMZA_ALAN := ["_uzan_w", "_devir_w", "_el_karis"]

func _dis_yazar() -> bool:
	var k := 0
	var dis := false
	var imza := 0.0
	# HIZ 44: imza yalnız katman 2 tamken (_w2 1) karşılaştırılır; saf katman 1'de hesaplanmaz (INF: sonraki karşılaştırma tutmaz)
	var im := _w2 > 0.0 or _w2k > 0.0
	for p: Node3D in _pivs:
		var q := p.quaternion
		if im:
			imza += q.x * (k + 1) + q.y * (k + 2) + q.z * (k + 3) + q.w
		if not dis and absf(_snap[k] - q.x) + absf(_snap[k + 1] - q.y) + absf(_snap[k + 2] - q.z) + absf(_snap[k + 3] - q.w) > 0.002:
			dis = true
		k += 4
	var by := rig.body.position.y
	if not im:
		_imza = INF
		return dis or absf(_snap[k] - by) > 0.002
	# W19 adım 16: elden ele vermede bebek kolu dururken model eli uzanma (_uzan_w), tutuş uzatması (_devir_w) ve kol karışımıyla
	# (_el_karis) kıpırdar: imzada yoksa katman 2'de hesap atlanıyor, el yerinde kalıyordu (stüdyo v10)
	for ad in IMZA_ALAN:
		var v = kisi.get(ad)
		if v != null:
			imza += float(v) * (11.0 + ad.length())
	# W19M onarım (Ö1): eldeki eşyanın düğümü bebek pivotları dururken de kayar (alanın elinde Person.receive_from'un tutuşa
	# kayması, verende _devir_uzat): imzada yoksa alanın eli eşyadan 15 cm geride donuyordu (stüdyo vp3, telefon). Yalnız
	# devirde (verenin uzatışı, alandaki kayma ve dönüş): her zaman sayılınca okuma tutuşunda da hesap her karede yenilenip
	# Nihat'ın sağ bileği 6° kıvrılıyordu (oku_kare: bilek -10 -> -16, avuç yukarı 12-14 -> 18; w17 tutuşu birebir kalmalı)
	var hn = rig._held
	if DEVIR_UZAT_ACIK and hn != null and is_instance_valid(hn) and (kisi.get("_devir_veren") == true \
			or (hn as Node3D).has_meta("devir_kay") or (hn as Node3D).has_meta("devir_q")):
		var ht: Transform3D = (hn as Node3D).transform
		imza += ht.origin.dot(Vector3(13.0, 17.0, 19.0)) + ht.basis.x.dot(Vector3(23.0, 29.0, 31.0)) + ht.basis.y.dot(Vector3(37.0, 41.0, 43.0))
	# W20 FX-E onarım (#5): masaya konan tepsinin yeri/eğimi (fxe_koy) ve avucun kayışı (fxe_el) bebek dururken değişir
	# (Chapter3.tepsi_koy2 B-C): imzada yokken katman 2 hesabı atlanıyor, tepsi ve el ilk karede donuyordu (stüdyo dbg:
	# B'nin ilk karesinden sonra _yassi_yerlestir hiç çağrılmadı, tepsi bebeğin elinde 58,8° eğik)
	if FXE_YATAY and hn != null and is_instance_valid(hn) and (hn as Node3D).has_meta("fxe_koy"):
		var ky: Array = (hn as Node3D).get_meta("fxe_koy")
		imza += (ky[0] as Vector3).dot(Vector3(47.0, 53.0, 59.0))
		for i in range(1, ky.size()):
			imza += float(ky[i]) * (61.0 + i * 6.0)
		imza += float((hn as Node3D).get_meta("fxe_el", 0.0)) * 83.0
	# W22: elden ele geçen eşyanın devri (gd_devir) zamanla ilerler; bebek pivotları dururken imzada yoksa katman 2 hesabı
	# atlanıyor, alanın eli devrin ilk karesinde donuyordu
	if hn != null and is_instance_valid(hn) and (hn as Node3D).has_meta("gd_devir"):
		imza += 101.0 + float(((hn as Node3D).get_meta("gd_devir") as Dictionary).get("t", 0.0)) * 89.0
	if GOVDE_KAT and (rig.gk != Vector3.ZERO or _gk != Vector3.ZERO):
		imza += rig.gk.dot(Vector3(109.0, 113.0, 127.0)) + _gk.dot(Vector3(131.0, 137.0, 139.0)) + _gk_v.dot(Vector3(149.0, 151.0, 157.0))
	if not _hm.is_empty():
		imza += float(_hm["k"]) * 103.0 + float(_hm["h"]) * 107.0      # G38: dürtüşün fazı
	_imza = imza + by * 7.0 + kisi.global_position.y * 3.0
	return dis or absf(_snap[k] - by) > 0.002


## ---------------------------------------------------------------------------------------------------------------------
## Kurulum

## HIZ 44: oyun sırasında doğacak kişilerin modelleri sahne kurulurken (yükleme perdesi altında) hazırlanır: GLB, boy ve oran
## ölçüleri, ağ imzası; silahlar Kavrama.MODEL anahtarı. Yoksa hepsi ilk göründükleri karede yüklenir (20: hücumun ilk
## karesi 0,7 sn, ilk Osmanlı kalkanı 0,5 sn). Kişi kurulmaz, rastgele sayı çekilmez.
## cesitte=false: model yalnız bellekte tutulur, _sahne'ye (oyunda doğan figüranın çeşit havuzu, g_deri_cesit.gd) ilk giyilişinde
## girer: önden yüklemek kimin neyi giyeceğini değiştirmez.
static func on_yukle(adlar: Array, silahlar := [], cesitte := true) -> void:
	if not acik():
		return
	for a0: String in adlar:
		var a := Esleme.guncel(a0)      # takma ad (tolga → tolga2) değil, giyilecek dosya
		if a == "" or _sahne.has(a) or (not cesitte and _onden.has(a)):
			continue
		var ps := load("res://assets/models/g/kadro/%s.glb" % a) as PackedScene
		if ps == null:
			continue
		(_sahne if cesitte else _onden)[a] = ps
		var n := ps.instantiate()
		oran(n.find_children("*", "Skeleton3D", true, false)[0], a)
		n.free()
		_glb_imza(a)
		LoadingScreen.nabiz("gderi_on")
	for k: String in silahlar:
		Kavrama.model_yukle(k)
		LoadingScreen.nabiz("gderi_on")


static func onden_bosalt() -> void:
	_onden.clear()


## Ağaçta olup modeli daha kurulmamış kişi var mı (ilk _process'ini bekleyen). Kapalı bekletilen (yanına gidilince açılan
## şehir halkı) sayılmaz. GameState'in bölüm ortası perdesi bunun bitmesini bekler.
static func giyinen_var() -> bool:
	for g in _kayit:
		if is_instance_valid(g) and not g._hazir and g.is_inside_tree() and g.can_process() and not g.is_queued_for_deletion():
			return true
	return false


func _kur() -> void:
	_hazir = true
	if not is_instance_valid(kisi) or not kisi.is_inside_tree():
		queue_free()
		return
	var t0 := Time.get_ticks_usec()
	var c := Esleme.coz(kisi)
	ad = str(c[0])
	if ad == "":
		_yok_satiri(kisi, str(c[1]))
		# Ya hep ya hiç: modelsiz adlı sonradan geldiyse sahnedeki modeller geri alınır
		var eks := _adli_eksik(kisi)
		if eks != "" and acik():
			var sid := _sahne_id(kisi)
			if str(_sahne_karar.get(sid, "")) == "":
				_sahne_geri(sid, eks)
		queue_free()
		return
	if sahne_eski(kisi) and not str(kisi.get_meta("spk", "")) in BURO_KONUK:
		_yok_satiri(kisi, "sahne eski: " + str(_sahne_karar.get(_sahne_id(kisi), "")))
		ad = ""
		queue_free()
		return
	_ton = Esleme.ton(Esleme.tohum(kisi)) if bool(c[2]) else 0
	# ÇEŞİT: yan yana aynı adam durmasın (model, kumaş rengi, boy komşulara göre)
	var ces := Cesit.sec(kisi, ad, Esleme.son_aday, Esleme.tohum(kisi), bool(c[2]) and not Esleme._konusan(kisi), _sahne)
	ad = ces[0]
	_ces = ces[1]
	var ps: PackedScene = _sahne.get(ad)
	if ps == null:
		ps = load("res://assets/models/g/kadro/%s.glb" % ad) as PackedScene
		if ps == null:      # model yüklenemedi: yarım kurulmaz, eski bebek görünür kalır
			_yok_satiri(kisi, "yuklenemedi=" + ad)
			ad = ""
			queue_free()
			return
		_sahne[ad] = ps
	model = ps.instantiate() as Node3D
	model.name = "GDeriModel"
	model.set_meta("birlik_yok", true)
	model.set_meta("gderi", ad)
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	ap = model.find_children("*", "AnimationPlayer", true, false)[0]
	var orn := oran(skel, ad)
	LoadingScreen.nabiz("gderi_model")      # dolu makinede tek kişinin giydirilmesi 1,3–1,8 sn: adımların arasında da perde canlı kalır
	_kol_k = float(orn["kol_k"])
	_el_k = float(orn["el_k"])
	_bas_k = float(orn["bas_k"])
	_sirt = Durus.al(skel, ad)      # dokunulmamış iskeletten
	_yat_d = Durus.derin(skel, ad)
	_yen_iskelet()
	_dirsek_iskelet()
	_etek43 = Kumas43.etek_iskelet(model, skel, ad)      # KUMAŞ 43: eteğin diz altını taşıyan iki kemik (veri istemiyorsa boş)
	_etek_agirlik()
	LoadingScreen.nabiz("gderi_ag")
	_kucuk_iskelet()
	if _sirt:
		_sirt.iskelet(skel)
	_dik_govde()      # G37: geriye yaslanık dinlenme pozu ve klipler (_grest'ten ve klip ölçülerinden önce)
	_dirsek_bul()
	for i in skel.get_bone_count():
		_b[skel.get_bone_name(i)] = i
		_grest.append(skel.get_bone_global_rest(i))
	var bas_y: float = (_grest[_b["Head"]] as Transform3D).origin.y
	if OS.has_environment("GDERI_OLCEK0"):
		olcek = maxf(rig.head.position.y - BAS_ALT, 0.3) / bas_y
	else:
		# G27 BOY: modelin (şapkasız) kafa tepesi bebeğin kafa tepesine (baş pivotu + yüz küresinin üst yarıçapı)
		olcek = maxf(rig.head.position.y + BEBEK_KAFA, 0.4) / maxf(float(oran(skel, ad)["tepe"]), 0.1)
		# G27 (G25b 12, "12 yaşındaki Mehmed yetişkin boyunda"; sahibin notu: sehzade2 çocuk boyu ~0,8): bebeğin çocuğu
		# yetişkin boyunda, yalnız başı iri (Person child: baş × 1,32). Çocuk modeli yetişkin boyunun COCUK_BOY'u.
		# 0.99.138 (sahibi, 17e: "kitap havada"): yalnız model küçülünce bebeğin elleri ve eşyaları yetişkin yerinde
		# kalıyordu (koltuk altındaki kitap omuz hizasında havada, eldeki eşyaya kol yetişmiyor). Bebeğin gövdesi de
		# (ayak tabanından) aynı oranda küçülür: eller, eşyalar ve baş noktası modelle çakışır.
		if ad in Esleme.COCUK_MODEL and not OS.has_environment("GDERI_COCUK0"):
			rig.body.scale = Vector3.ONE * COCUK_BOY
		elif ad in Esleme.COCUK_MODEL:
			olcek *= COCUK_BOY
		elif _asker_beden():
			olcek *= BOY_ASKER
		if not ad in Esleme.COCUK_MODEL:
			olcek *= float(ces[2])
	rig.model_kol = true
	_ayna_kur()
	model.rotation.y = -PI * 0.5
	model.scale = Vector3.ONE * olcek
	rig.body.add_child(model)
	_model_y0 = model.position.y
	_malzeme()
	LoadingScreen.nabiz("gderi_malzeme")
	# Kurucunun gizlenen ağlara verdiği görünürlük menzili modele de (Büro konukları: 24 m'den öte çizilmez)
	var menzil := 0.0
	_bas_p0 = rig.head.position
	_kumas0 = rig.kumas
	for mi in _gizli:
		_gorunur0.append(is_instance_valid(mi) and (mi as MeshInstance3D).visible)
		if is_instance_valid(mi):
			(mi as MeshInstance3D).visible = false
			menzil = maxf(menzil, (mi as MeshInstance3D).visibility_range_end)
	if menzil > 0.0:
		for n in model.find_children("*", "GeometryInstance3D", true, false):
			(n as GeometryInstance3D).visibility_range_end = menzil
	# Gizli ağda giysi kumaşı boşa çalışmasın
	rig.kumas = null
	rig._kumas_bakti = true
	_hazirla()
	_yuz = Yuz.new()
	if not _yuz.kur(self) and not Yuz._olc:
		_yuz = null
	LoadingScreen.nabiz("gderi_yuz")
	var el_yan := str(kisi.get_meta("el_esya", EL_ESYA.get(str(kisi.get_meta("spk", "")), "")))
	if el_yan != "":
		_kok_esyasi_ele(el_yan)
	if str(kisi.get_meta("spk", "")) in DIRSEK_ESYA:
		_dirsek_esyasi_ele()
	# Baş pivotu modelin başına: portre/kamera/denetim baş noktası rig.head'i okur
	var bas_g := _govde((_grest[_bas_i] as Transform3D).origin)
	rig.head.position = Vector3(rig.head.position.x, bas_g.y + 0.09 * olcek / 1.8, rig.head.position.z)
	_bas_y0 = rig.head.position.y
	for an in ["idle", "walk", "run", "standing_relax", "look_around"]:
		if ap.has_animation(an):
			ap.get_animation(an).loop_mode = Animation.LOOP_LINEAR
			if not _dongu0:
				_dongu_duzelt(ap.get_animation(an), an)
	_dik_klip()
	_rng.seed = hash(Vector3i(roundi(kisi.global_position.x * 10.0), 0, roundi(kisi.global_position.z * 10.0)))
	_dogal_hiz()
	if not _dongu0:
		for an in ["idle", "walk", "run", "standing_relax", "look_around"]:
			if ap.has_animation(an):
				_dikis_zamanla(ap.get_animation(an), an)
	_la_ort_kur()
	_poz_iz_olc()
	ap.play("idle")
	ap.seek(_rng.randf() * ap.current_animation_length, true)
	ap.pause()
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_faz = _rng.randi() % 4
	if not _gecis0:
		_bos_hiz = 0.85 + 0.3 * _rng.randf()
	_w2 = 1.0
	_w2k = 1.0
	_hepsi.append(self)
	if not _bagli:
		_bagli = true
		if DisplayServer.get_name() == "headless":
			(Engine.get_main_loop() as SceneTree).process_frame.connect(_tum)
		else:
			RenderingServer.frame_pre_draw.connect(_tum)
			# G43: iskelete bakan öbür dinleyiciler (isik.gd temas gölgesi, yüz) son pozdan SONRA çalışır. Işık katmanı oyun
			# açılırken bağlandığından önce çalışıyor, lekeyi klibin düzeltilmemiş ayağına koyuyordu (koşuda 0,9 m önde)
			for bg: Dictionary in RenderingServer.frame_pre_draw.get_connections():
				var cb: Callable = bg["callable"]
				if cb != Callable(_tum):
					RenderingServer.frame_pre_draw.disconnect(cb)
					RenderingServer.frame_pre_draw.connect(cb, int(bg["flags"]))
	# G34: bacak kaynağı ilk karede belli (kurulumdan sonraki ilk aktarım bebeğin bacağıyla yapılınca ayak 6 cm gömük
	# başlıyordu)
	if _ayak34 and _bacak_anim_mi():
		_wa = 1.0
		_wa_ilk = false
	# W19 adım 18 (onarım 2): yen hazırlığı (çan köşeleri, kutu durakları; ~18 ms) kurulum karesinde: ilk görünen karede
	# takılma yapıyordu (çürütücü tv2)
	if not _yen.is_empty() and not _yen_hazir:
		_yen_hazirla()
	kurulan += 1
	kurulum_us += Time.get_ticks_usec() - t0
	# W20 (12b YUKLEMEAUDIT): sahnedeki kişilerin kurulumu sahne hazır olduktan sonraki İLK karede topluca yapılır (perde
	# 2 kare daha açık); ağ önbelleği sıcakken (_etek_kur yok) bu karede hiç nabız yoktu: 12b'de 4,0–4,8 sn tek boşluk
	# (model başına ilk yükleme 0,2–0,43 sn). Kişi başına nabız: pencere iletileri işlenir, saat çarkı döner
	LoadingScreen.nabiz("gderi_kur")
	if not _uyarildi.has("+" + ad):
		_uyarildi["+" + ad] = true
		print("GDERI giydi %s (%s)" % [ad, c[1]])
	_son()


## "GDERI yok" satırı (G25b, K4): eski bebekte kalan kişi; sınıf, düğüm yolu, konuşan, tip, sahne ve neden. Aynı
## sahnede aynı nedenle aynı adlı (sayı ekleri atılmış) kişiler bir kez yazılır.
static func _yok_satiri(n: Node3D, neden: String) -> void:
	var sinif := str(n.get_script().get_global_name()) if n.get_script() else n.get_class()
	var tree := n.get_tree()
	var sahne := ""
	if tree and tree.current_scene:
		sahne = tree.current_scene.scene_file_path.get_file()
		if tree.current_scene.get_script():
			sahne += "/" + str(tree.current_scene.get_script().resource_path.get_file())
	var bolum := str(GameState.current_chapter)
	var ad_kok := String(n.name).rstrip("0123456789").trim_suffix("@").replace("@", "")
	var anahtar := "%s|%s|%s|%s|%s" % [sinif, neden, sahne, bolum, ad_kok]
	if _uyarildi.has(anahtar):
		return
	_uyarildi[anahtar] = true
	var yol := str(n.get_path()) if n.is_inside_tree() else String(n.name)
	print("GDERI yok %s yol=%s spk=%s tip=%s face=%s hat=%s bolum=%s sahne=%s (%s)" % [sinif, yol,
		str(n.get_meta("spk", "")), str(n.get_meta("gderi_tip", "")), str(n.get("face_id")), str(n.get("hat")), bolum,
		sahne, neden])


## W22 DURAKLATMA: _tum ağacın sinyaline (process_frame / frame_pre_draw) bağlı, duraklatmada da çalışır; kişinin kökü durduğu
## hâlde klip burada elle ilerlediğinden kalça kökten uzaklaşıyordu (G36'nın 13 gözlemi: yürüyen kişinin gövdesi menüde yürüyor).
## Duraklatılmış ağaçta işlemesi duran kişi son pozunda kalır; ilk pozunu henüz almamış olan bir kez yazılır (bebek görünmesin).
## Duraklatmada da işleyen (PROCESS_MODE_ALWAYS) kişi eskisi gibi. GDERI_DURAKLAT0=1: eski yol
static var _duraklat := not OS.has_environment("GDERI_DURAKLAT0")

## G37 DURAKLATMA KARESİ: duraklatma kişinin işlemesinden SONRA başlarsa (animasyon o karede ilerledi) "duraklatıldı, geç"
## kuralı o karenin düzeltmesini atlar ve kişi duraklatma boyunca ham klip pozunda kalabilir. Bu, kodun okunmasından çıkan
## bir açık; 13:city ölçümündeki 16,8 cm'lik sıçramanın kökü bu değil _hip_pay'di. Kural artık duraklatmaya değil işlemeye
## bakar: son yazımdan beri işlemesi çalışan kişi bir kez yazılır, çalışmayan olduğu pozda kalır. GDERI_DEVAM0=1: eskisi
static var _devam37 := not OS.has_environment("GDERI_DEVAM0")
var _isledi := false

static func _tum() -> void:
	var t0 := Time.get_ticks_usec()
	var durdu := _duraklat and not _devam37 and (Engine.get_main_loop() as SceneTree).paused
	for g in _hepsi:
		if is_instance_valid(g):
			if durdu and not g._ilk_yazim and is_instance_valid(g.kisi) and not (g.kisi as Node).can_process():
				continue
			if _devam37 and _duraklat and not g._isledi and not g._ilk_yazim:
				continue
			g._isledi = false
			g._son()
	son_us = Time.get_ticks_usec() - t0
	_son_top += son_us
	_son_say += 1


## G25b: kurucunun kişinin KÖKÜNE taktığı elde tutulan eşya (Büro: rehberin bayrak sopası, arkeoloğun fırçası; bebeğin
## eli o noktada durur, modelin eli durmaz): modelin el kemiğine taşınır. Sapın el kemiğine en yakın noktası avuca gelir.
const EL_ESYA := {"SPK_GUIDE": "r", "SPK_ARCHAEOLOGIST": "r"}

func _kok_esyasi_ele(yan: String) -> void:
	var parcalar: Array = []
	for c in kisi.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).visible and not _gizli.has(c):
			parcalar.append(c)
	if parcalar.is_empty():
		return
	var el_i := -1
	for z: Dictionary in _zincir:
		if z["tur"] == "kol" and z["yan"] == yan:
			el_i = z["kem"][2]
	if el_i < 0:
		return
	skel.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)
	var el_g := skel.global_transform * skel.get_bone_global_pose(el_i).origin
	# Sap: en uzun parça; avuç noktası sapın eksenine en yakın nokta
	var sap: MeshInstance3D = parcalar[0]
	for c: MeshInstance3D in parcalar:
		if c.get_aabb().get_longest_axis_size() > sap.get_aabb().get_longest_axis_size():
			sap = c
	var ab := sap.get_aabb()
	var ek := ab.get_longest_axis_index()
	var u := Vector3.ZERO
	u[ek] = ab.size[ek] * 0.5
	var o := ab.get_center()
	var a := sap.global_transform * (o - u)
	var b := sap.global_transform * (o + u)
	var tut := Geometry3D.get_closest_point_to_segment(el_g, a, b)
	var kay := el_g - tut
	var ba := BoneAttachment3D.new()
	ba.name = "GDeriEl"
	skel.add_child(ba)
	ba.bone_idx = el_i
	ba.global_transform = skel.global_transform * skel.get_bone_global_pose(el_i)
	for c: MeshInstance3D in parcalar:
		var g := c.global_transform
		g.origin += kay
		_tasinan.append([c, c.get_parent(), c.transform])
		c.get_parent().remove_child(c)
		ba.add_child(c)
		c.global_transform = g


## ---------------------------------------------------------------------------------------------------------------------
## G25b ETEK AĞIRLIĞI (model kusuru, kodda; model dosyası değişmez): uzun giysili modellerde pelerin/kaftan/cüppe köşelerinin
## üçte biri–yarısı bacak kemiklerine bağlı; oturunca etek bacaklarla gerilip yere çadır gibi yayılıyor, yürürken bacağın
## içinden geçiyor. Yükleme anında (model başına bir kez, önbellekli) bacak ekseninden uzak köşelerin bacak ağırlığı
## kaydırılır: uyluk grubundan Pelvis'e (en çok %65), baldır grubundan aynı yanın uyluğuna (en çok %80). Bacağa yakın
## köşeler (pantolon, çizme) dokunulmaz. Ölçüt kemik eksenine uzaklık (model birimi; bacak yarıçapı ≈0,05–0,07):
## uylukta 0,09→0,17, baldırda 0,075→0,15 arası yumuşak geçiş. İçe aktarılmış ağ yerinde değişmez: yeni ArrayMesh
## (LOD'ları yeniden üretilir).
const ETEK := ["imparator", "halil", "isidoros", "lutfi", "notaras", "theodoros", "minotto", "aksemseddin", "zaganos",
	"baltaoglu", "biz_papaz", "biz_kesis", "dervis", "biz_kadin", "edirneli_kadin", "saniye", "kanuni",
	"evliya", "nasreddin", "sezar", "sokrates", "diyojen", "galileo", "leonardo", "kleopatra", "curie", "sehzade", "radu",
	"firuz", "deveci", "urban", "napolyon", "newton", "shakespeare", "mozart", "kolomb", "marcopolo", "cengiz",
	# 0.99.140: sonradan gelen uzun giysililer (liste eski adlarla kalmıştı: şehzadenin yeni modeli sehzade2 ve Gürânî
	# oturunca kaftan bacaklarla açılıp çadır gibi geriliyor, Tripo'nun kara boyadığı iç yüz görünüyordu: 17e ders karesi)
	"gurani", "fatih", "vezir", "osm_ulema", "mimarsinan", "tolga_kaftan", "roma_senator", "sfrancis", "s1977_gelin"]
const ETEK_UYLUK := [0.09, 0.17, 0.65]
const ETEK_BALDIR := [0.075, 0.15, 0.8]
static var _etek_ag := {}


const IceIz := preload("res://scripts/npc/ice_iz.gd")
static var _glb_md5 := {}

## G31: modelin GLB imzası (boyut + md5; dışa aktarılmış oyunda kaynak yoksa yüz verisinin özeti)
static func _glb_imza(a: String) -> String:
	if not _glb_md5.has(a):
		var yol := "res://assets/models/g/kadro/%s.glb" % a
		var s := str(Yuz.Veri.M.get(a, {})).md5_text()
		# W19 adım 18 (çürütücü tv1) + 26 Aralık: iz, .glb'nin değil yüklenen içe aktarılmış ağındır (ice_iz.gd): .glb yenilenip
		# içe aktarma bitmeden koşan oyun eski ağı yeni anahtarla yazıyor, kişiler paramparça görünüyordu
		var iz := IceIz.iz(yol)
		if iz != "":
			s += "-" + iz
		elif FileAccess.file_exists(yol):
			s += "-" + FileAccess.get_md5(yol)
		_glb_md5[a] = s
	return _glb_md5[a]


## Uzun giysili mi: yeniden üretilen modelin adı eskisinin adıyla da aranır (sehzade2 → sehzade, rehber_2187b → rehber_2187)
static func etekli(a: String) -> bool:
	if a in ETEK:
		return true
	for e: String in Esleme.YENISI:
		if str(Esleme.YENISI[e]) == a and e in ETEK:
			return true
	var kok := a.rstrip("0123456789")
	return kok != a and kok in ETEK


func _etek_agirlik() -> void:
	var etek := etekli(ad) and not OS.has_environment("GDERI_ETEK0")
	var en := en_carpan()
	var dissiz := Yuz.agiz_dar(ad)
	var el := not OS.has_environment("GDERI_EL0")
	var bp := _basparmak_acik()
	var yamali := Yuz.Yama.dugum(model) != null
	if not etek and en == 1.0 and not dissiz and not el and not bp and _sirt == null and _el_k >= 0.999 and _bas_k >= 0.999:
		return
	for c in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null:
			continue
		# G31 (DÜZELTME 3): anahtar GLB içeriğini de kapsar (yüz aracı GLB'yi yerinde değiştirir)
		var key := "%s|%s|%d|%.3f|%s|%d|%d|%.3f|%.3f|%d|a%d" % [ad, mi.name, int(etek), en, _glb_imza(ad), int(dissiz), int(el), _el_k,
			_bas_k, int(bp), Yuz.AGIZ_IC_SURUM]
		# W19 adım 18: yen sarkıtma ağırlıkları ağa girer (dışa aktarılmış oyunda kod özeti boş: anahtar ayrı)
		if not _yen.is_empty() and mi == _yen_mi:
			key += "|yen%d" % _yen.size()
		if FX3E_TEN and TEN.has(ad):
			key += "|ten"
		if Kumas43.imza(ad) != "":
			key += "|k43" + Kumas43.imza(ad)
		if OMUZ_DUZ:
			key += "|omuz2"
		elif omuz_yum():
			key += "|omuz1"
		if DIRSEK_ARA:
			key += ("|dirsek5" if DIS_YEN else "|dirsek2") + ("k13" if DIRSEK_KAT else "")
		if _sirt:
			key += Durus.anahtar(ad)
		# G35: ağız yaması (karışım şekilli ağ) kendi yolundan: baş ölçeği + LOD, şekiller korunur
		var yama := Yuz.Yama.mi_mi(mi)
		if yama:
			key += "|yama%d" % Yuz.Yama.SURUM
		elif yamali:
			key += "|yamali"
		mi.set_meta("ag_imza", key)      # kendi gölgesinin anahtarı da bundan (_malzeme)
		var yeni: Mesh = _etek_ag.get(key)
		if yeni == null:
			yeni = _ag_diskten(key, mi)
			if yeni == null and yama:
				var kk := _kucuk_k()
				yeni = Yuz.Yama.ag(mi.mesh, mi.skin, skel, (func(v, bo, we, bone_of, m): _kucuk_ag(v, bo, we, bone_of, m, kk)) \
					if kk.min() < 0.999 else null)
				if yeni == null:          # başsız koşu: yama kaynak ağla
					continue
				_ag_diske(key, yeni, mi.mesh)
			elif yeni == null:
				yeni = _etek_kur(mi, etek, en, dissiz, el, _kucuk_k())
				_ag_diske(key, yeni, mi.mesh)
				# Soğuk önbellekte (güncellemeden sonraki ilk yükleme) model başına ~0,3–0,6 sn: pencere iletileri işlensin
				LoadingScreen.nabiz("gderi")
			_etek_ag[key] = yeni
		mi.mesh = yeni


## ---------------------------------------------------------------------------------------------------------------------
## G27 EN (sahibinin isteği, 1 Aralık): gerçekçi oranlı modeller oyunun iri bebeklerinin ve dünyasının yanında ince kalıyor.
## Hip'ten yukarı gövde ve kollar yatayda EN kat kalınlaşır; baş ve bacaklar değişmez (yüz basıklaşmaz, duruş genişlemez).
## Ağda (etekle aynı tek geçiş ve önbellek): gövde köşeleri omurga ekseninden yatayda (kalçadan göğse yumuşak artış, boyundan
## başa sönüş), kol köşeleri kemik ekseninden dik yönde açılır. Omuz eklemleri (Upperarm kemikleri) gövdeyle birlikte
## dışa ötelenir (poz konumu; kol ağı kemikle gelir, el IK'sının omuz noktası da güncellenir). Çarpan gövde tipine göre
## iki değer: yetişkin erkek EN_ERKEK, kadın ve çocuk EN_INCE.
const EN_ERKEK := 1.15
const EN_INCE := 1.08
## 0.99.137 (sahibi 2 Aralık: "askerler biraz daha geniş olmalı, %10-15 kadar, hâlâ inceler"): asker modelleri EN_ERKEK'in
## %12 fazlası. Saf aralığı (GDERI=1) aynı oranda açılır (Squad/Crowd dizilimleri: SAF_ARALIK).
const EN_ASKER := 1.29
## Sahibi (2 Aralık): "hem genişlemeli hem uzamalılar": asker modelleri bebeğin kafa tepesinden %5 uzun (≈1,79 → 1,88 m)
const BOY_ASKER := 1.05
const ASKER_MODEL := ["asker_yeniceri", "asker_yeniceri_kirmizi", "asker_yeniceri_mavi", "asker_yeniceri_yesil", "azap", "azap2", "azap3a", "azap3b", "azap3c", "sipahi", "cavus",
	"biz_mizrakci", "biz_muhafiz", "biz_okcu", "biz_mizrakci2", "biz_muhafiz2", "biz_okcu2", "osm_okcu", "ceneviz_asker", "osm_kalpak", "hacli_sovalye", "roma_lejyoner", "hasan",
	"giustiniani", "giustiniani2", "topcubasi", "zaganos", "karaca_bey", "osm_sarikli_er", "kasim", "theodoros"]
const EN_INCE_MODEL := ["biz_kadin", "edirneli_kadin", "saniye", "ece", "deniz", "kleopatra", "curie", "rehber_2187",
	"biz_cocuk", "sehzade", "radu", "sehzade2", "osm_cocuk", "rehber_2187b", "buro_hatice", "buro_nuran"]
## Kolu dikine genişlemeyen modeller: yenleri zaten bol. asker_yeniceri'de üst kolun yeni (köşelerin kemik ekseninden
## ortanca uzaklığı) 11,5 cm (asker_yeniceri_mavi 8,1, Nihat 9,8); EN_ASKER'in kola dik itişiyle 14,8 cm oluyordu, kol
## kemikten %29 şişip "balon" gibi okunuyordu (0.99.144 inceleme7, iç oğlanı formu Sultan'a götürürken). Gövde ve omuzlar
## yine EN_ASKER kadar genişler
const EN_KOL_YOK := ["asker_yeniceri"]


## 0.99.135 (G27 Faz 0 denetimi 6: Nihat ve Galata soyluları 1,15 ile hâlâ ince). Asker dışı yetişkin erkeklerde çarpan
## modelin kendi gövde eninden: göğüs ve bel bandında (boyun %70–78 ve %58–64'ü) gövde kemiklerine bağlı köşelerin yatay
## eni / boy = m; çarpan 0,222 / m, en az EN_ERKEK, en çok 1,38 (Fable 20:10: 0,212 / 1,30 ile Nihat ve Galata hâlâ dar).
## Ölçüm aracı /root/is/kv/govde_en.py (kadro paketi değişince yeniden). Askerler ve listede olmayanlar EN_ERKEK.
const EN_MODEL := {"ajan": 1.38, "asir": 1.21, "balikci": 1.35, "baltaoglu": 1.23, "biz_saray_1": 1.26,
	"biz_saray_2": 1.22, "buro_cemal": 1.38, "buro_riza": 1.29, "buro_sabri": 1.28, "cayci": 1.17,
	"ceneviz_tuccar": 1.28, "dervis": 1.28, "deveci": 1.18, "edison": 1.16, "einstein": 1.16, "evliya": 1.26,
	"galata_ikiz": 1.28, "galata_noter": 1.34, "huseyin": 1.32, "kurye": 1.38, "latin_halk_1": 1.38,
	"latin_halk_2": 1.19, "latin_kaptan_c": 1.31, "lutfi": 1.37, "mimarsinan": 1.21, "minotto": 1.19, "mozart": 1.25,
	"mudur": 1.24, "napolyon": 1.28, "nihat": 1.38, "nihat2": 1.0, "niko": 1.38, "niko2": 1.38, "notaras": 1.31, "osm_sarikli_sivil": 1.28,
	"osm_ulema": 1.21, "robot_stajyer": 1.38, "sfrancis": 1.32, "shakespeare": 1.31, "tellal": 1.31, "tesla": 1.28,
	"theodoros": 1.37, "venedik_denizci": 1.35, "vlad": 1.22}
## Asker modelini giyen asker olmayan kişi: kuran dosya kişiye set_meta("gderi_sivil", true) yazar (add_child'dan ÖNCE).
## EN_ASKER almaz, yetişkin erkek EN'ini alır (boy BOY_ASKER kalır: tutuş yükseklikleri değişmez). Otağdaki iç oğlanı
## asker_yeniceri giyer; 0.99.144 inceleme15 (10a/12_icoglani_goster_2oyuncu, arkadan yakın): EN_ASKER 1,29 omuz eklemlerini
## (_omuz_genislet) 3,4 %H dışa, sırtı göğüs hizasında %29 açıyordu; üst kol arkadan baş eninden geniş, dirsekte "kütük"
## gibi bitiyordu. EN 1,15 ile omuz eklemleri arası 30,2 → 27,0 %H; kol yine EN_KOL_YOK (kalınlığı değişmez), kol–gövde
## boşluğu açılmaz (dirsek ve üst kol ortası hizasında en büyük boşluk 0,4 %H, önce de 0,4; dinlenme, gösterme, yürüyüş).
## Yeniçeri kalabalığı (meta yok) EN_ASKER'de kalır.
const SIVIL_META := "gderi_sivil"


## ORAN 44 (sahibi 24 Aralık: "insanlar çok kötü fark ediyor musun"). Üst üste binen üç düzeltme herkesi gorile çevirmişti: gövde
## ve omuz eni ×1,15-1,38, baş ×0,86-0,95, kol ×1,12+. Yan yana galeride (arac/galeri.sh) modelin kendi çizilmiş oranı açık ara
## iyi: genişletmenin beşte biri kalır (askerler yine az iri), baş küçültülmez, kol yalnız gerektiği kadar uzar. GDERI_ORAN44=0: eskisi
static var ORAN44 := OS.get_environment("GDERI_ORAN44") != "0"
static var EN_PAY := 0.2 if ORAN44 else 1.0
func en_carpan() -> float:
	return 1.0 + (_en_carpan_eski() - 1.0) * EN_PAY


## Asker boyu ve eni alır mı: listede ya da katalogdaki satırında "beden": "asker" (yeni er yalnız katalogla gelir)
func _asker_beden() -> bool:
	return ad in ASKER_MODEL or str((Esleme.katalog().get(ad, {}) as Dictionary).get("beden", "")) == "asker"


func _en_carpan_eski() -> float:
	if OS.has_environment("GDERI_OLCEK0"):
		return 1.0
	if ad in EN_INCE_MODEL:
		return EN_INCE
	if OS.has_environment("GDERI_EN_TEK"):
		return EN_ERKEK
	if _asker_beden() and not (is_instance_valid(kisi) and kisi.has_meta(SIVIL_META)):
		return maxf(EN_ASKER, float(EN_MODEL.get(ad, 0.0)))
	return float(EN_MODEL.get(ad, EN_ERKEK))


## Kol kemik grubu (Upperarm/Forearm ve bükülmeleri; el ve parmak hariç: avuç ve kavrama ölçüsü değişmez)
static func _kol_kemigi(nm: String) -> bool:
	return (nm.begins_with("L_") or nm.begins_with("R_")) and (nm.contains("Upperarm") or nm.contains("Forearm"))


static func _govde_kemigi(nm: String) -> bool:
	return nm.begins_with("Spine") or nm.begins_with("Neck") or nm.contains("Clavicle") or nm == "Pelvis" or nm == "Waist"


## G38 KOL KALINLIĞI (GOZ_43_1 md. 8 "balon üst kol"): EN çarpanı kolu da aynı oranda şişiriyordu; yeni zaten bol modelde üst kol
## baştan geniş bir balona dönüyordu (üst kolun yarı eni / boy, çarpandan sonra: Rıza %6,1, Hikmet 6,2, Theodoros 8,2; 158 modelin
## ortancası 6,3; ceketli iri kolda ~4,5-5). Çarpan kolun kendi kalınlığına göre: yarı en en çok KOL_YARICAP, modelin kendi kolu hiç
## inceltilmez. Yarı en: kol boyunca 4 dilimde 4 yönde karşılıklı dış genişliğin yarısının ortancası (köşelerin ortanca uzaklığı içe
## kalan köşelerle küçük çıkıyordu). Dirsekte basamak olmasın diye bütün kol aynı çarpanı (en küçüğünü) alır. GDERI_KOLEN0=1: eskisi (EN)
static var KOL_EN := not OS.has_environment("GDERI_KOLEN0")
const KOL_YARICAP := Vector2(0.05, 0.045)      # üst kol, ön kol (yarı en / boy)

var _kol_kat := {}      # kemik -> çarpan; ağın bütün yüzeylerinden bir kez (iki yüzeyli modelde ek yeri açılmasın)

func _kol_en(mesh: Mesh, bone_of: Array, m: Transform3D, seg: Dictionary, en: float, boy: float) -> Dictionary:
	if not KOL_EN or en <= 1.0 or seg.is_empty() or boy <= 0.0:
		return {}
	var yr := {}      # "L_u" -> dilim × yön başına [en küçük, en büyük]
	var grup := {}
	for bi: int in seg:
		var nm := skel.get_bone_name(bi)
		grup[bi] = nm.substr(0, 2) + ("u" if nm.contains("Upperarm") else "o")
	for si in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(si)
		if arr.size() <= Mesh.ARRAY_WEIGHTS or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array) or not (arr[Mesh.ARRAY_WEIGHTS] is PackedFloat32Array):
			continue
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var bpv := bo.size() / maxi(v.size(), 1)
		for k in v.size():
			var top := {}
			var bag := -1
			for j in bpv:
				var w := we[k * bpv + j]
				var bi: int = bone_of[bo[k * bpv + j]] if w > 0.0 and bo[k * bpv + j] < bone_of.size() else -1
				if grup.has(bi):
					top[grup[bi]] = float(top.get(grup[bi], 0.0)) + w
					bag = bi
			if bag < 0:
				continue
			for g: String in top:
				if float(top[g]) > 0.6 and grup[bag] == g:
					var a: Vector3 = seg[bag][0]
					var e: Vector3 = (seg[bag][1] as Vector3) - a
					var p := m * v[k] - a
					var t := p.dot(e) / e.length_squared()
					if t > 0.2 and t < 0.8:
						if not yr.has(g):
							var bos := PackedFloat32Array()
							bos.resize(48)
							yr[g] = bos
						var u1 := e.cross(Vector3.BACK).normalized()
						var u2 := e.cross(u1).normalized()
						var r := p - e * t
						var x := Vector2(r.dot(u1), r.dot(u2))
						var dl := clampi(int((t - 0.2) / 0.15), 0, 3)
						var kb: PackedFloat32Array = yr[g]
						for an in 4:
							var q := x.dot(Vector2.from_angle(an * PI / 4.0))
							var ix := (dl * 4 + an) * 3
							kb[ix] = minf(kb[ix], q) if kb[ix + 2] > 0.0 else q
							kb[ix + 1] = maxf(kb[ix + 1], q) if kb[ix + 2] > 0.0 else q
							kb[ix + 2] += 1.0
						yr[g] = kb
	var k := en      # iki kol aynı çarpanı alır (az köşeli yende iki yanın ölçüsü ayrı düşüyordu)
	for y: String in ["L_", "R_"]:
		for i in 2:
			var kb: PackedFloat32Array = yr.get(y + ("u" if i == 0 else "o"), PackedFloat32Array())
			var r: Array = []
			for ix in range(0, kb.size(), 3):
				if kb[ix + 2] >= 4.0:
					r.append((kb[ix + 1] - kb[ix]) * 0.5)
			if r.size() >= 4:
				r.sort()
				k = minf(k, clampf(KOL_YARICAP[i] * boy / maxf(r[r.size() / 2], 1e-6), 1.0, en))
	var out := {}
	for bi: int in seg:
		out[bi] = k
	if OS.has_environment("GDERI_DBG"):
		print("GDERI kol_en %s en=%.2f kol=%.2f" % [ad, en, k])
	return out


func _en_uygula(v: PackedVector3Array, bo: PackedInt32Array, we: PackedFloat32Array, bone_of: Array, m: Transform3D, en: float, mesh: Mesh) -> void:
	var bpv := bo.size() / maxi(v.size(), 1)
	if bpv == 0:
		return
	var o := model_olcu(skel, ad)
	var kalca: float = o["kalca"]
	var boyun: float = o["boyun"]
	var bas: float = o["bas"]
	var sp := skel.get_bone_global_rest(maxi(skel.find_bone("Spine01"), skel.find_bone("Hip"))).origin
	var omuz_y := skel.get_bone_global_rest(skel.find_bone("L_Upperarm")).origin.y
	var mi_ := m.affine_inverse()
	# Kemik başına tür: 1 gövde, 2 kol (segment uçları)
	var tur := {}
	var seg := {}
	for bi in skel.get_bone_count():
		var nm := skel.get_bone_name(bi)
		if _govde_kemigi(nm):
			tur[bi] = 1
		elif _kol_kemigi(nm) and not ad in EN_KOL_YOK:
			tur[bi] = 2
			var yan := nm.substr(0, 2)
			var a := skel.get_bone_global_rest(skel.find_bone(yan + ("Upperarm" if nm.contains("Upperarm") else "Forearm"))).origin
			var b := skel.get_bone_global_rest(skel.find_bone(yan + ("Forearm" if nm.contains("Upperarm") else "Hand"))).origin
			seg[bi] = [a, b]
	if _kol_kat.is_empty():
		_kol_kat = _kol_en(mesh, bone_of, m, seg, en, bas / 0.86)      # baş kemiği boyun %86'sında (başlık boya sayılmaz)
	for k in v.size():
		var p := m * v[k]
		var d := Vector3.ZERO
		for j in bpv:
			var w := we[k * bpv + j]
			if w <= 0.0:
				continue
			var bi: int = bone_of[bo[k * bpv + j]] if bo[k * bpv + j] < bone_of.size() else -1
			var t: int = tur.get(bi, 0)
			if t == 1:
				var f := smoothstep(kalca, lerpf(kalca, omuz_y, 0.45), p.y) * (1.0 - smoothstep(omuz_y, lerpf(boyun, bas, 0.7), p.y))
				d += Vector3(p.x - sp.x, 0.0, p.z - sp.z) * (en - 1.0) * f * w
			elif t == 2:
				var s: Array = seg[bi]
				var c := Geometry3D.get_closest_point_to_segment(p, s[0], s[1])
				d += (p - c) * (float(_kol_kat.get(bi, en)) - 1.0) * w
		if d != Vector3.ZERO:
			v[k] = mi_ * (p + d)


## G38 KOL BAŞI (GOZ_43_1 md. 8: Nihat "omuz başında sivri kumaş çıkıntısı"; model kusuru, kodda). T duruşunda kol başının üstündeki
## dikiş büzgüsü bir köşe halkasıdır; kol aşağı inince halka eklemin çevresinde dışa döner ve omuz çizgisinde sivri bir basamak
## kalır. Eklemin çevresinde (modele göre yarıçap) köşe yerleri ve kemik ağırlıkları komşularıyla yumuşatılır (kaynaşık köşelerle: dikiş
## açılmaz), normaller yeniden kurulur. Çevrimdışı ölçümle kusurlu çıkan modeller. GDERI_OMUZYUM0=1: eskisi
const OMUZ_YUM := {"nihat2": 0.095, "nihat": 0.095, "theodoros": 0.095, "hamal": 0.095, "hikmet": 0.095, "buro_riza": 0.14}      # yarıçap / boy
static var OMUZ_YUM_ACIK := not OS.has_environment("GDERI_OMUZYUM0")

func omuz_yum() -> bool:
	return OMUZ_YUM_ACIK and ad in OMUZ_YUM


## G38 (kör tur, Nihat boşta/konuşma: "dirsekte köşe"): aynı yumuşatma dirsek çevresinde; T duruşundaki yen katı kol inince dışa sivri bir
## kabartı oluyordu. Yarıçap / boy
const DIRSEK_DUZ := {"nihat2": 0.13, "nihat": 0.13}

func _omuz_yumusat(v: PackedVector3Array, nrm: PackedVector3Array, idx: PackedInt32Array, bo: PackedInt32Array, we: PackedFloat32Array,
		bpv: int, m: Transform3D, dirsek := false) -> void:
	var boy: float = float(model_olcu(skel, ad)["bas"]) / 0.86
	var r := float((DIRSEK_DUZ if dirsek else OMUZ_YUM)[ad]) * boy
	var mr := []
	for yan in ["L_", "R_"]:
		if dirsek:
			mr.append(skel.get_bone_global_rest(skel.find_bone(yan + "Forearm")).origin)
			continue
		var a := skel.get_bone_global_rest(skel.find_bone(yan + "Upperarm")).origin
		mr.append(a + (skel.get_bone_global_rest(skel.find_bone(yan + "Forearm")).origin - a).normalized() * 0.02 * boy)
	# Kaynaşık köşeler (dikişte aynı yerde birden çok köşe): bölge ve bir komşu halkası
	var no := {}                  # yer → sıra
	var kim: Array[PackedInt32Array] = []
	var yer: Array[Vector3] = []
	var g: PackedFloat32Array = []
	var ag: Array[Dictionary] = []
	var sira := PackedInt32Array()
	sira.resize(v.size())
	sira.fill(-1)
	for k in v.size():
		var p := m * v[k]
		var d := minf(p.distance_to(mr[0]), p.distance_to(mr[1]))
		if d > r * 1.5:
			continue
		var y := Vector3i((p / boy * 1e5).round())
		if not no.has(y):
			no[y] = yer.size()
			yer.append(p)
			kim.append(PackedInt32Array())
			g.append(clampf((r - d) / (r * 0.5), 0.0, 1.0))
			var w := {}
			for j in bpv:
				if we[k * bpv + j] > 0.0:
					w[bo[k * bpv + j]] = float(w.get(bo[k * bpv + j], 0.0)) + we[k * bpv + j]
			ag.append(w)
		sira[k] = no[y]
		kim[no[y]].append(k)
	var kom: Array[Dictionary] = []
	for i in yer.size():
		kom.append({})
	var uc := PackedInt32Array()
	for t in range(0, idx.size() - 2, 3):
		var a := sira[idx[t]]
		var b := sira[idx[t + 1]]
		var c := sira[idx[t + 2]]
		if a < 0 or b < 0 or c < 0 or a == b or b == c or a == c:
			continue
		uc.append_array(PackedInt32Array([a, b, c]))
		for e: Array in [[a, b], [b, c], [c, a]]:
			kom[e[0]][e[1]] = true
			kom[e[1]][e[0]] = true
	for tur in 12:
		var yeni: Array[Dictionary] = []
		for i in yer.size():
			if g[i] <= 0.0 or kom[i].is_empty():
				yeni.append(ag[i])
				continue
			var f := 0.5 * g[i]
			var w := {}
			for b in ag[i]:
				w[b] = float(ag[i][b]) * (1.0 - f)
			for q in kom[i]:
				for b in ag[q]:
					w[b] = float(w.get(b, 0.0)) + float(ag[q][b]) * f / kom[i].size()
			yeni.append(w)
		ag = yeni
	for tur in 5:
		var yy := yer.duplicate()
		for i in yer.size():
			if g[i] <= 0.0 or kom[i].is_empty():
				continue
			var o := Vector3.ZERO
			for q in kom[i]:
				o += yer[q]
			yy[i] = yer[i].lerp(o / kom[i].size(), 0.5 * g[i])
		yer = yy
	var nn: Array[Vector3] = []
	nn.resize(yer.size())
	nn.fill(Vector3.ZERO)
	for t in range(0, uc.size(), 3):
		var q := (yer[uc[t + 2]] - yer[uc[t]]).cross(yer[uc[t + 1]] - yer[uc[t]])
		for j in 3:
			nn[uc[t + j]] += q
	var ters := m.affine_inverse()
	for i in yer.size():
		if g[i] <= 0.0:
			continue
		var sirali := ag[i].keys()
		var w: Dictionary = ag[i]
		sirali.sort_custom(func(a, b): return w[a] > w[b])
		var top := 0.0
		for j in mini(bpv, sirali.size()):
			top += float(w[sirali[j]])
		var n0 := (ters.basis * nn[i]).normalized()
		for k in kim[i]:
			v[k] = ters * yer[i]
			if n0.dot(nrm[k]) > 0.0:      # astarın ters yüzü kendi normalini korur
				nrm[k] = nrm[k].lerp(n0, g[i]).normalized()
			for j in bpv:
				bo[k * bpv + j] = sirali[j] if j < sirali.size() else 0
				we[k * bpv + j] = float(w[sirali[j]]) / maxf(top, 1e-6) if j < sirali.size() else 0.0


## GOZ_K43_KOL2 md. 2 (azap2 halat çekerken "omuzda zırh plakası gibi sivri kat, balon üst kol"; ölçü: 158 modelin hepsinde): Tripo ağı kol
## T duruşundayken yontar, oyunda kol hep aşağıda ya da öndedir. Eklemin çevresindeki büzgüler kol inince omuzdan kopuk bir
## top, arada derin oyuk ve omuz çizgisinde sivri uç oluyor. Omuz bölgesi kolun oyunda durduğu yerde düzeltilir: ağırlıklar
## komşularla yumuşatılır, kol sarkık duruşa (OMUZ_BAK) çevrilir, köşeler hacmi koruyan yumuşatmayla (Taubin) düzlenir, sonra
## dinlenme duruşuna geri taşınır. Yalnız kolun etkilediği köşeler; eklemden OMUZ_R × boy ötede söner; ağın açık kenarı yerinde
## kalır (üç halka içinde söner), yoksa pelerin ve askı altında yarık büyür. Ağla birlikte diskte önbellekli. GDERI_OMUZDUZ0=1: eskisi (yalnız OMUZ_YUM modelleri)
static var OMUZ_DUZ := not OS.has_environment("GDERI_OMUZDUZ0")
const OMUZ_R := 0.125
const OMUZ_BAK := Vector2(0.25, 0.2)      # sarkık duruş: aşağı + bu kadar dışa ve öne
## Omzunda sert ya da dikişli ayrıntı olanlar (zırh pulu, apolet, eklem, kabarık yen): biçim eritilmez, yalnız ağırlıklar yumuşar
const OMUZ_SERT := ["roma_lejyoner", "sipahi", "giustiniani", "giustiniani2", "napolyon", "robot_stajyer", "latin_kaptan_c", "galata_sarapci"]

func _omuz_duzelt(v: PackedVector3Array, nrm: PackedVector3Array, idx: PackedInt32Array, bo: PackedInt32Array, we: PackedFloat32Array,
		bpv: int, bone_of: Array, m: Transform3D) -> void:
	var boy: float = float(model_olcu(skel, ad)["bas"]) / 0.86
	var ua := [skel.find_bone("L_Upperarm"), skel.find_bone("R_Upperarm")]
	var fa := [skel.find_bone("L_Forearm"), skel.find_bone("R_Forearm")]
	if ua.min() < 0 or fa.min() < 0:
		return
	var ters := m.affine_inverse()
	var sol := skel.get_bone_global_rest(ua[0]).origin - skel.get_bone_global_rest(ua[1]).origin
	sol = Vector3(sol.x, 0.0, sol.z).normalized()
	var on := sol.cross(Vector3.UP)
	for s in 2:
		var yan := "L_" if s == 0 else "R_"
		var a := skel.get_bone_global_rest(ua[s]).origin
		var ek := (skel.get_bone_global_rest(fa[s]).origin - a).normalized()
		var c := a + ek * 0.02 * boy
		var r := OMUZ_R * boy
		var kol := {}      # bu yanın kol kemikleri (bağ sırası)
		for b in bone_of.size():
			var bn := skel.get_bone_name(bone_of[b]) if bone_of[b] >= 0 else ""
			if bn.begins_with(yan) and (_kol_kemigi(bn) or bn.contains("Hand") or bn.contains("Thumb") or bn.contains("Index")
					or bn.contains("Middle") or bn.contains("Ring") or bn.contains("Pinky")):
				kol[b] = true
		# Kaynaşık köşeler (dikişte aynı yerde birden çok köşe)
		var no := {}
		var kim: Array[PackedInt32Array] = []
		var yer := PackedVector3Array()
		var g := PackedFloat32Array()
		var ag: Array[Dictionary] = []
		var sira := PackedInt32Array()
		sira.resize(v.size())
		sira.fill(-1)
		for k in v.size():
			var p := m * v[k]
			var d := p.distance_to(c)
			if d > r * 1.6:
				continue
			var y := Vector3i((p / boy * 1e5).round())
			if not no.has(y):
				no[y] = yer.size()
				yer.append(p)
				kim.append(PackedInt32Array())
				g.append(smoothstep(0.0, 1.0, clampf((r - d) / (r * 0.45), 0.0, 1.0)))
				var w := {}
				for j in bpv:
					if we[k * bpv + j] > 0.0:
						w[bo[k * bpv + j]] = float(w.get(bo[k * bpv + j], 0.0)) + we[k * bpv + j]
				ag.append(w)
			sira[k] = no[y]
			kim[no[y]].append(k)
		var n := yer.size()
		if n < 8:
			continue
		var kom: Array[Dictionary] = []
		for i in n:
			kom.append({})
		var uc := PackedInt32Array()
		for t in range(0, idx.size() - 2, 3):
			var i0 := sira[idx[t]]
			var i1 := sira[idx[t + 1]]
			var i2 := sira[idx[t + 2]]
			if i0 < 0 or i1 < 0 or i2 < 0 or i0 == i1 or i1 == i2 or i0 == i2:
				continue
			uc.append_array(PackedInt32Array([i0, i1, i2]))
			kom[i0][i1] = true
			kom[i0][i2] = true
			kom[i1][i0] = true
			kom[i1][i2] = true
			kom[i2][i0] = true
			kom[i2][i1] = true
		# Açık kenar: tek üçgenli kenarın uçları 0, komşuları 1/3, 2/3 (bölgenin kendi sınırı sayılmaz)
		var kn := {}
		for t in range(0, uc.size(), 3):
			for j in 3:
				var e0 := mini(uc[t + j], uc[t + (j + 1) % 3])
				var e1 := maxi(uc[t + j], uc[t + (j + 1) % 3])
				kn[e0 * n + e1] = int(kn.get(e0 * n + e1, 0)) + 1
		var halka := {}
		for e: int in kn:
			if kn[e] == 1 and maxf(yer[e / n].distance_to(c), yer[e % n].distance_to(c)) < r * 1.3:
				halka[e / n] = 0
				halka[e % n] = 0
		var uclar := halka.keys()
		for h in [1, 2]:
			var yeni_uc := []
			for i: int in uclar:
				for q: int in kom[i]:
					if not halka.has(q):
						halka[q] = h
						yeni_uc.append(q)
			uclar = yeni_uc
		for i: int in halka:
			g[i] *= halka[i] / 3.0
		var ic := PackedInt32Array()      # bölgedeki köşeler
		var kl: Array[PackedInt32Array] = []
		for i in n:
			if g[i] > 0.0 and not kom[i].is_empty():
				ic.append(i)
				kl.append(PackedInt32Array(kom[i].keys()))
		for tur in 14:
			var yeni: Array[Dictionary] = ag.duplicate()
			for q in ic.size():
				var i := ic[q]
				var f := 0.5 * g[i]
				var w := {}
				var es: Dictionary = ag[i]
				for b in es:
					w[b] = float(es[b]) * (1.0 - f)
				var pay := f / kl[q].size()
				for h in kl[q]:
					var hw: Dictionary = ag[h]
					for b in hw:
						w[b] = float(w.get(b, 0.0)) + float(hw[b]) * pay
				yeni[i] = w
			ag = yeni
		# Kolun payı (yazılacak ilk bpv kemikten) ve sarkık duruş
		var dis := sol if s == 0 else -sol
		var R := Basis(Quaternion(ek, (Vector3.DOWN + dis * OMUZ_BAK.x + on * OMUZ_BAK.y).normalized()))
		var kar: Array[Basis] = []
		var poz := PackedVector3Array()
		poz.resize(n)
		for i in n:
			var es: Dictionary = ag[i]
			var sr := es.keys()
			if sr.size() > bpv:
				sr.sort_custom(func(x, y): return es[x] > es[y])
				sr.resize(bpv)
				var kisa := {}
				for b in sr:
					kisa[b] = es[b]
				ag[i] = kisa
				es = kisa
			var top := 0.0
			var wk := 0.0
			for b in es:
				top += es[b]
				if kol.has(b):
					wk += es[b]
			wk /= maxf(top, 1e-6)
			var B := Basis(R.x * wk + Vector3.RIGHT * (1.0 - wk), R.y * wk + Vector3.UP * (1.0 - wk), R.z * wk + Vector3.BACK * (1.0 - wk))
			kar.append(B)
			poz[i] = a + B * (yer[i] - a)
			g[i] *= clampf(wk * 8.0, 0.0, 1.0)
		for tur in (0 if ad in OMUZ_SERT else 60):
			var kt := 0.5 if tur % 2 == 0 else -0.52
			var yp := poz.duplicate()
			for q in ic.size():
				var i := ic[q]
				if g[i] <= 0.0:
					continue
				var o := Vector3.ZERO
				for h in kl[q]:
					o += poz[h]
				yp[i] = poz[i] + (o / kl[q].size() - poz[i]) * kt * g[i]
			poz = yp
		for q in ic.size():
			var i := ic[q]
			if g[i] > 0.0:
				yer[i] = a + kar[i].inverse() * (poz[i] - a)
		var nn := PackedVector3Array()
		nn.resize(n)
		for t in range(0, uc.size(), 3):
			var q := (yer[uc[t + 2]] - yer[uc[t]]).cross(yer[uc[t + 1]] - yer[uc[t]])
			for j in 3:
				nn[uc[t + j]] += q
		for i in ic:
			var es: Dictionary = ag[i]
			var sr := es.keys()
			sr.sort_custom(func(x, y): return es[x] > es[y])
			var top := 0.0
			for b in sr:
				top += es[b]
			var n0 := (ters.basis * nn[i]).normalized()
			for k in kim[i]:
				if g[i] > 0.0:
					v[k] = ters * yer[i]
					if n0.dot(nrm[k]) > 0.0:      # astarın ters yüzü kendi normalini korur
						nrm[k] = nrm[k].lerp(n0, g[i]).normalized()
				for j in bpv:
					bo[k * bpv + j] = sr[j] if j < sr.size() else 0
					we[k * bpv + j] = float(es[sr[j]]) / maxf(top, 1e-6) if j < sr.size() else 0.0


## Omuz eklemleri gövdenin genişlemesiyle dışa (göğüs hizasında gövdenin aldığı ötelemenin aynısı)
func _omuz_genislet() -> void:
	var en := en_carpan()
	if en == 1.0:
		return
	var sp := skel.get_bone_global_rest(maxi(skel.find_bone("Spine01"), skel.find_bone("Hip"))).origin
	for yan in ["L_", "R_"]:
		var ua := skel.find_bone(yan + "Upperarm")
		var par := skel.get_bone_parent(ua)
		if ua < 0 or par < 0:
			continue
		var g := skel.get_bone_global_rest(ua).origin
		var dv := Vector3(g.x - sp.x, 0.0, g.z - sp.z) * (en - 1.0)
		var pb := skel.get_bone_global_rest(par).basis.orthonormalized()
		skel.set_bone_pose_position(ua, skel.get_bone_rest(ua).origin + pb.inverse() * dv)
		for z: Dictionary in _zincir:
			if z["tur"] == "kol" and z["kem"][0] == ua:
				z["s"] = (z["s"] as Vector3) + dv


## G27 kurulum maliyeti: yeniden kurulan ağ (en + etek, LOD'lu) user:// önbelleğinde (kalabalık önbelleği gibi); malzemeler
## kaydedilmez (GLB'nin dokuları kopyalanmasın), yüklenince özgün ağdan atanır. Anahtar: model, ağ, geçişler, SURUM ve bu
## dosyanın md5'i (kod değişince eski ağ okunmaz).
const AG_DIZIN := "user://gderi_ag"
static var _ag_tuz := ""

static func _ag_yol(key: String) -> String:
	if _ag_tuz == "":
		var kod := FileAccess.get_md5("res://scripts/npc/g_deri.gd")
		# W19 adım 18: dışa aktarılmış oyunda betik ikili (.gdc): .gd özeti boştu, kod değişikliği önbelleği geçersiz kılmıyordu
		if kod == "" and not OS.has_environment("GDERI_AGIMZA0"):
			kod = FileAccess.get_md5("res://scripts/npc/g_deri.gdc")
		_ag_tuz = str(SURUM) + kod + str(Engine.get_version_info()["string"])
	return AG_DIZIN.path_join((key + _ag_tuz).md5_text() + ".res")


func _ag_diskten(key: String, mi: MeshInstance3D) -> Mesh:
	if OS.has_environment("GDERI_AG0"):
		return null
	var yol := _ag_yol(key)
	if not FileAccess.file_exists(yol):
		return null
	var m := ResourceLoader.load(yol, "", ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
	if m == null or m.get_surface_count() != mi.mesh.get_surface_count():
		return null
	# G31: köşe sayısı kaynakla aynı değilse (eski GLB'nin ağı) okunmaz. Etek astarı köşe ekler (kopya köşeler dizinin
	# sonunda): kayıtlı ağın kaynak köşe sayısı üst veride ("kaynak_len"). Eskiden uzun giysili her modelde ağ sayısı tutmuyor,
	# önbellek hiç okunmuyor, etek her yüklemede yeniden kuruluyordu (tam142: ilk kare 1,9 → 4,8 sn, YUKLEMEAUDIT_KESIN)
	var kaynak: PackedInt32Array = m.get_meta("kaynak_len", PackedInt32Array())
	for si in m.get_surface_count():
		var n: int = kaynak[si] if si < kaynak.size() else m.surface_get_array_len(si)
		if n != mi.mesh.surface_get_array_len(si):
			return null
	for si in m.get_surface_count():
		m.surface_set_material(si, mi.mesh.surface_get_material(si))
	return m


static func _ag_diske(key: String, m: Mesh, kaynak: Mesh) -> void:
	if OS.has_environment("GDERI_AG0") or not m is ArrayMesh \
			or IceIz.yeni("res://assets/models/g/kadro/%s.glb" % key.get_slice("|", 0)):
		return
	var kopya := (m as ArrayMesh).duplicate() as ArrayMesh
	for si in kopya.get_surface_count():
		kopya.surface_set_material(si, null)
	var n := PackedInt32Array()
	for si in kaynak.get_surface_count():
		n.append(kaynak.surface_get_array_len(si))
	kopya.set_meta("kaynak_len", n)
	DirAccess.make_dir_recursive_absolute(AG_DIZIN)
	ResourceSaver.save(kopya, _ag_yol(key))


## dissiz (0.99.138, Fable: Tolga yüzlülerde ağız açılınca tek tük beyaz "diş kırığı"): diş bandı köşelerinin (COLOR_0
## alfası 252) dokusu ağız içi köşelerinin (253) ortalama doku noktasına çekilir; diş ağız içi rengine karışır.
## 0.99.140 EL TENİ (17e: hocanın, Vlad'ın, şehzadenin elleri güneşte bembeyaz; Fable: "eldiven gibi"): Tripo dokusunda el
## açık pembe ten (L* ≈ 58, yüz ≈ 45: yüzde doku gölgesi var). Güneşte toon ışığı açık teni doyuruyor (güneşsiz kare ten
## rengi, güneşli kare beyaz: deneme sahnesi tests/_karakter/el_beyaz). El ve parmak kemiklerine ağırlıklı köşelerin rengi
## EL_TON'a çekilir (köşe rengi albedoyu çarpar; ağırlıkla yumuşak, bilekte geçiş dikişsiz; alfa = kontur maskesi korunur).
const EL_TON := Color(0.78, 0.72, 0.68)
const EL_KEMIK := ["Hand", "Finger", "Thumb", "Index", "Middle", "Ring", "Pinky"]

## W20 FX-E onarım TEN IŞIĞI (20 hamal-1 on34, çürütücü engel: "ön kol turuncu"; 3 Hikmet: tepside eller koyu kahve, bırakınca tek
## karede açık). Kök: Tripo kol dokusuna T-pozun tepe ışığı pişmiş. Ölçü (E/model/ton2.py, doku × T-poz köşe normalinin düşeyi):
## hamal üst kol alt yüz (109, 64, 28), üst yüz (188, 145, 111); hikmet el (99, 50, 32) / (234, 167, 133). Kol inip bükülünce o alt
## yüz ışığa ve kameraya döner: aynı kolda iki ten. Pişmiş ışık geri alınır: köşe başına çarpan = (kolun tek teni / o normaldeki ölçülen
## ten)^TEN_GUC, ağın CUSTOM0'ında; gölgelendirici (_ten_malz) dokuyu çarpar. 8 bitlik COLOR 1'i aşamadığından ayrı kanal; biçimi
## RGB_FLOAT (uyumluluk çizicisi RGBA8 özel kanalın yalnız ilk bileşenini bağlıyor: bütün model kırmızı oluyordu). Bant, manşet, sakal gibi deri olmayan doku (o normalde beklenen tenden belirgin koyu) çarpılmaz, renk tonu tenin
## ötesine (maviye) kaymaz. Yalnız ölçülmüş modeller; öbürleri değişmez. ten: istenen ten (modelin yüzünün ortancası: hamal 176, 126,
## 92; hikmet 164-199, 120-143, 96-120); el: aynı ten bölü EL_TON (köşe rengi elde ayrıca çarpar). Uzay: uyumluluk çizicisi
## (projenin tek çizicisi) source_color dokuyu gölgelendiriciye sRGB değeriyle veriyor (ölçüldü: 0,5 -> 0,5), çarpan da sRGB'de; kol/el tabloları T-poz normal düşeyi -0,857 .. 0,857 (7 dilim), yan başına [L, R]. GDERI_FX3E0=1 / GDERI_FX3ETEN0=1: kapalı
static var FX3E_TEN := not OS.has_environment("GDERI_FX3E0") and not OS.has_environment("GDERI_FX3ETEN0")
const TEN_GUC := 0.85
const TEN := {
	"hamal": {"ten": [180, 128, 90], "el": [231, 178, 132],
		"kol_t": [[[109, 64, 28], [134, 88, 46], [156, 110, 68], [165, 118, 77], [167, 121, 83], [168, 124, 86], [168, 128, 97]],
			[[110, 63, 25], [127, 80, 38], [169, 118, 73], [199, 145, 96], [218, 169, 121], [224, 177, 129], [223, 180, 137]]],
		"el_t": [[[120, 72, 35], [120, 71, 36], [127, 78, 43], [135, 89, 56], [148, 102, 70], [168, 122, 88], [172, 133, 103]],
			[[121, 73, 37], [125, 73, 35], [136, 83, 45], [154, 101, 61], [177, 123, 83], [209, 153, 110], [225, 172, 128]]]},
	"hikmet": {"el": [233, 180, 152],
		"el_t": [[[99, 50, 32], [111, 59, 40], [139, 82, 57], [171, 111, 83], [207, 143, 114], [226, 161, 129], [234, 167, 133]],
			[[99, 50, 32], [109, 55, 38], [127, 74, 51], [158, 102, 74], [169, 112, 84], [177, 120, 91], [191, 132, 101]]]},
}


static func _ten_rgb(c: Array) -> Vector3:
	return Vector3(c[0], c[1], c[2]) / 255.0


## Köşe başına ten çarpanı (dizi CUSTOM0, RGB_FLOAT). Astar köşeleri de eklendikten sonra çağrılır
func _ten_isigi(arr: Array, bone_of: Array, skin: Skin) -> void:
	var t: Dictionary = TEN[ad]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	if n.is_empty() or we.is_empty():
		return
	var bpv := bo.size() / n.size()
	# Bağ → tablo sırası (0/1 kol L/R, 2/3 el L/R; -1 yok)
	var tab: Array = []
	for bol: String in ["kol", "el"]:
		for y in 2:
			var l: Array = []
			if t.has(bol + "_t"):
				var h := _ten_rgb(t["ten"] if bol == "kol" else t["el"])
				for c: Array in t[bol + "_t"][y]:
					var q := _ten_rgb(c)
					l.append(Vector3(pow(h.x / q.x, TEN_GUC), pow(h.y / q.y, TEN_GUC), pow(h.z / q.z, TEN_GUC)))
			tab.append(l)
	var bag := PackedInt32Array()
	for b in skin.get_bind_count():
		var bn := skel.get_bone_name(bone_of[b]) if bone_of[b] >= 0 else str(skin.get_bind_name(b))
		var k := -1
		if bn.begins_with("L_") or bn.begins_with("R_"):
			var y := 0 if bn.begins_with("L_") else 1
			if _kol_kemigi(bn):
				k = y
			else:
				for e: String in EL_KEMIK:
					if bn.contains(e):
						k = 2 + y
		bag.append(k if k >= 0 and not (tab[k] as Array).is_empty() else -1)
	var out := PackedFloat32Array()
	out.resize(n.size() * 3)
	for i in n.size():
		var m := Vector3.ZERO
		var top := 0.0
		var u := clampf((n[i].normalized().y + 0.857) / 0.2857, 0.0, 6.0)
		var a := mini(int(u), 5)
		for j in bpv:
			var k := bag[bo[i * bpv + j]]
			var w := we[i * bpv + j]
			if k < 0 or w <= 0.0:
				continue
			m += (tab[k][a] as Vector3).lerp(tab[k][a + 1], u - a) * w
			top += w
		m += Vector3.ONE * maxf(1.0 - top, 0.0)
		for e in 3:
			out[i * 3 + e] = m[e]
	arr[Mesh.ARRAY_CUSTOM0] = out


## Yuz.uzak_malz gölgelendiricisinin ten çarpanlı eşi (yüz dosyası değişmez; kod oradan türer, uzak_kisi onu da kişiye kopyalar)
static func _ten_malz(m: Material, t: Dictionary) -> Material:
	if not (m is ShaderMaterial) or (m as ShaderMaterial).shader != Yuz._uzak_sh.get("kod"):
		return m
	var sh: Shader = Yuz._uzak_sh.get("ten")
	if sh == null:
		var k: String = (m as ShaderMaterial).shader.code
		# Yüz gölgelendiricisinin kendi vertex()'i var (G35): çarpan onun başına girer; ikinci bir vertex() derlemeyi düşürüyor,
		# hamal dokusuz düz renk çiziliyordu (13, 20, 26)
		var kose := "	ten_m = CUSTOM0.r > 0.0 ? CUSTOM0.rgb : vec3(1.0);\n"
		if k.contains("void vertex() {"):
			k = k.replace("void vertex() {", "varying vec3 ten_m;\nvoid vertex() {\n" + kose)
		else:
			k = k.replace("void fragment() {", "varying vec3 ten_m;\nvoid vertex() {\n" + kose + "}\nvoid fragment() {")
		k = k.replace("void fragment() {", """uniform vec3 ten_kol = vec3(0.7, 0.5, 0.35);
uniform float ten_guc = 0.85;
vec3 ten_isik(vec3 c) {
	// Bu normalde beklenen ten (kırmızı kanal); ondan belirgin koyu doku (bant, manşet, kıl) ten değildir
	float bek = ten_kol.r / pow(max(ten_m.r, 0.01), 1.0 / ten_guc);
	float g = smoothstep(0.58, 0.8, c.r / max(bek, 0.001));
	vec3 y = c * mix(vec3(1.0), ten_m, g);
	float r = max(c.r, 0.0001);
	y.g = min(y.g, y.r * max(c.g / r, ten_kol.g / ten_kol.r * 1.06));
	y.b = min(y.b, y.r * max(c.b / r, ten_kol.b / ten_kol.r * 1.08));
	return y;
}
void fragment() {""")
		k = k.replace("	albedo_tex *= COLOR;", "	albedo_tex.rgb = ten_isik(albedo_tex.rgb);\n	albedo_tex *= COLOR;")
		k = k.replace("emission_uv2 ? UV2 : UV).rgb;", "emission_uv2 ? UV2 : UV).rgb;\n		emission_tex = ten_isik(emission_tex);")
		sh = Shader.new()
		sh.code = k
		Yuz._uzak_sh["ten"] = sh
	var sm := (m as ShaderMaterial).duplicate() as ShaderMaterial
	sm.shader = sh
	var h := _ten_rgb(t.get("ten", t["el"]))
	sm.set_shader_parameter("ten_kol", h)
	sm.set_shader_parameter("ten_guc", TEN_GUC)
	return sm


func _etek_kur(mi: MeshInstance3D, etek := true, en := 1.0, dissiz := false, el := false, ks := [1.0, 1.0, 1.0]) -> Mesh:
	var skin := mi.skin
	var bind_of := {}            # kemik indeksi → bağ sırası
	var bone_of: Array = []
	for b in skin.get_bind_count():
		var bi := skin.get_bind_bone(b)
		if bi < 0:
			bi = skel.find_bone(skin.get_bind_name(b))
		bind_of[bi] = b
		bone_of.append(bi)
	var pelvis_b: int = bind_of.get(skel.find_bone("Pelvis"), bind_of.get(skel.find_bone("Hip"), -1))
	# Bağ sırası → [tür ("u"/"b"), yan, segment başı, segment sonu, hedef bağ]
	var grup := {}
	for yan in ["L_", "R_"]:
		var th := skel.find_bone(yan + "Thigh")
		var ca := skel.find_bone(yan + "Calf")
		var ft := skel.find_bone(yan + "Foot")
		var p_th := skel.get_bone_global_rest(th).origin
		var p_ca := skel.get_bone_global_rest(ca).origin
		var p_ft := skel.get_bone_global_rest(ft).origin
		for nm in ["Thigh", "ThighTwist01", "ThighTwist02"]:
			var bi := skel.find_bone(yan + nm)
			if bind_of.has(bi):
				grup[bind_of[bi]] = ["u", p_th, p_ca, pelvis_b]
		for nm in ["Calf", "CalfTwist01", "CalfTwist02"]:
			var bi := skel.find_bone(yan + nm)
			if bind_of.has(bi):
				# Baldırdan aktarılan etek ağırlığı uyluğun diz ucundaki bükülme kemiğine (yoksa uyluğa): bağdaşta o kemik sarkar
				# (_baldir_sarkit); ana uyluğa giden etek ucu oturuşta uylukla öne fırlıyordu (Radu, Lütfi: kucağın önünde kopuk parça)
				grup[bind_of[bi]] = ["b", p_ca, p_ft, bind_of.get(skel.find_bone(yan + "ThighTwist02"), bind_of.get(th, pelvis_b))]
	var ayak_bag := {}              # astar: ayakkabı/çizme köşeleri dokunulmaz
	for b in skin.get_bind_count():
		var bn := skel.get_bone_name(bone_of[b]) if bone_of[b] >= 0 else str(skin.get_bind_name(b))
		if bn.contains("Foot") or bn.contains("Toe"):
			ayak_bag[b] = true
	# Ağ uzayı → iskelet uzayı (dinlenme: her bağ için aynı)
	var m := Transform3D.IDENTITY
	for b in skin.get_bind_count():
		if bone_of[b] >= 0:
			m = skel.get_bone_global_rest(bone_of[b]) * skin.get_bind_pose(b)
			break
	var out := ArrayMesh.new()
	for si in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(si)
		# yük altında yarım yüklenmiş kaynakta yüzey dizisi boş gelebilir (QA: tam136, tam139)
		if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			continue
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var bpv := bo.size() / maxi(v.size(), 1)
		var v_ilk := v.duplicate()      # kumaş verisi köşeyi GLB'deki yerinden tanır (g_deri_kumas.gd uygula)
		# W19 adım 18: çan ağırlığı yen evrelerine (EN'den önce: rampa özgün konumla)
		if not _yen.is_empty() and bpv > 0 and mi == _yen_mi:
			_yen_agirlik(v, bo, we, bone_of, m)
		if en != 1.0:
			if si == 0:
				_kol_kat = {}
			_en_uygula(v, bo, we, bone_of, m, en, mi.mesh)
			arr[Mesh.ARRAY_VERTEX] = v
		if bpv > 0 and (omuz_yum() or OMUZ_DUZ) and arr[Mesh.ARRAY_INDEX] is PackedInt32Array and arr[Mesh.ARRAY_NORMAL] is PackedVector3Array:
			var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			if OMUZ_DUZ:
				_omuz_duzelt(v, nrm, arr[Mesh.ARRAY_INDEX], bo, we, bpv, bone_of, m)
			else:
				_omuz_yumusat(v, nrm, arr[Mesh.ARRAY_INDEX], bo, we, bpv, m)
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = nrm
		if bpv > 0 and DIRSEK_ARA and DIRSEK_DUZ.has(ad) and arr[Mesh.ARRAY_INDEX] is PackedInt32Array and arr[Mesh.ARRAY_NORMAL] is PackedVector3Array:
			var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			_omuz_yumusat(v, nrm, arr[Mesh.ARRAY_INDEX], bo, we, bpv, m, true)
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = nrm
		# Başparmak ağırlığı el küçültmesinden önce: küçültme parmak kemiklerine bağlı ağırlığı bilekte de tam uyguluyordu,
		# Thumb1'e bağlı manşet köşeleri dinlenmede ele doğru çekilip katlanıyordu (sarkan manşet yaprağı)
		if bpv > 0 and _basparmak_acik():
			_basparmak_agirlik(v, bo, we, bpv, bind_of, m)
		if ks.min() < 0.999:
			_kucuk_ag(v, bo, we, bone_of, m, ks)
			arr[Mesh.ARRAY_VERTEX] = v
		var bo0 := bo.duplicate()        # astar için yeniden ağırlıklamadan önceki bacak bağı
		var we0 := we.duplicate()
		if etek and pelvis_b >= 0 and bpv > 0:
			for k in v.size():
				var w := {}
				var degisti := false
				for j in bpv:
					var bb := bo[k * bpv + j]
					var ww := we[k * bpv + j]
					if ww <= 0.0:
						continue
					if grup.has(bb):
						var gr: Array = grup[bb]
						var esik: Array = ETEK_UYLUK if gr[0] == "u" else ETEK_BALDIR
						var d := Geometry3D.get_closest_point_to_segment(v[k], gr[1], gr[2]).distance_to(v[k])
						var f: float = smoothstep(esik[0], esik[1], d) * esik[2]
						if f > 0.0 and gr[3] >= 0:
							w[gr[3]] = w.get(gr[3], 0.0) + ww * f
							ww *= 1.0 - f
							degisti = true
					w[bb] = w.get(bb, 0.0) + ww
				if not degisti:
					continue
				var sirali := w.keys()
				sirali.sort_custom(func(a, b): return w[a] > w[b])
				var top := 0.0
				for j in mini(bpv, sirali.size()):
					top += w[sirali[j]]
				for j in bpv:
					if j < sirali.size():
						bo[k * bpv + j] = sirali[j]
						we[k * bpv + j] = w[sirali[j]] / maxf(top, 1e-6)
					else:
						bo[k * bpv + j] = 0
						we[k * bpv + j] = 0.0
		if etek and pelvis_b >= 0 and bpv > 0 and not OS.has_environment("GDERI_YUMUSAT0") \
				and arr[Mesh.ARRAY_INDEX] is PackedInt32Array:
			_etek_yumusat(v, arr[Mesh.ARRAY_INDEX], bo, we, bpv, grup, pelvis_b)
		arr[Mesh.ARRAY_BONES] = bo
		arr[Mesh.ARRAY_WEIGHTS] = we
		var asil := v.size()
		if dissiz and arr[Mesh.ARRAY_COLOR] is PackedColorArray and arr[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
			var cl: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
			var ic := Vector2.ZERO
			var ic_n := 0
			for k in cl.size():
				if absi(roundi(cl[k].a * 255.0) - 253) == 0:
					ic += uv[k]
					ic_n += 1
			if ic_n > 0:
				ic /= float(ic_n)
				for k in cl.size():
					if roundi(cl[k].a * 255.0) == 252:
						uv[k] = ic
				arr[Mesh.ARRAY_TEX_UV] = uv
		# G33: ağız içi cebi dudak dokusundan koyu kırmızı-kahve, alt yüzü dil (Yuz.agiz_ic; geometri değişmez)
		if bpv > 0 and Yuz.Yama.dugum(model) == null:
			Yuz.agiz_ic(arr, bo, we, bpv, bind_of.get(skel.find_bone("Jaw"), -1), ad)
		if el and bpv > 0:
			var el_b := {}
			for b in skin.get_bind_count():
				var bn := skel.get_bone_name(bone_of[b]) if bone_of[b] >= 0 else str(skin.get_bind_name(b))
				for e in EL_KEMIK:
					if bn.contains(e):
						el_b[b] = true
						break
			var cl: PackedColorArray
			if arr[Mesh.ARRAY_COLOR] is PackedColorArray and (arr[Mesh.ARRAY_COLOR] as PackedColorArray).size() == v.size():
				cl = arr[Mesh.ARRAY_COLOR]
			else:
				cl = PackedColorArray()
				cl.resize(v.size())
				cl.fill(Color(1, 1, 1, 1))
			for k in v.size():
				var h := 0.0
				for j in bpv:
					if el_b.has(bo[k * bpv + j]):
						h += we[k * bpv + j]
				if h > 0.001:
					var t := Color(1, 1, 1).lerp(EL_TON, minf(h, 1.0))
					var c := cl[k]
					cl[k] = Color(c.r * t.r, c.g * t.g, c.b * t.b, c.a)
			arr[Mesh.ARRAY_COLOR] = cl
		# Astar en son (köşe çoğaltır: öbür adımların köşe dizileri eski boyda kalmasın)
		if etek and bpv > 0 and not OS.has_environment("GDERI_ASTAR0"):
			if OS.has_environment("GDERI_ASTARIZ"):
				print("ASTARAD ", ad)
			_etek_astar(arr, mi.mesh.surface_get_material(si), grup, bpv, bo0, we0, pelvis_b, ayak_bag)
		# Kol astarı da en son, etek astarından sonra (etek astarı köşe ekler; bu adım dizileri arr'dan yeniden okur)
		if bpv > 0 and not OS.has_environment("GDERI_KOLASTAR0"):
			_kol_astar(arr, mi.mesh.surface_get_material(si), bone_of, m)
		if FX3E_TEN and bpv > 0 and TEN.has(ad):
			_ten_isigi(arr, bone_of, skin)      # W20 FX-E onarım: pişmiş T-poz ışığı
		if DIRSEK_ARA and bpv > 0:
			_dirsek_bol(arr, bone_of, m)
		# KUMAŞ 43: giysinin içinden çıkan bacak ve astar (ağırlık, gizli yüz, astar rengi; veri tools/model/kumas43.py;
		# köşe ekleyebilir, en son). GDERI_KUMAS0=1: eskisi
		if Kumas43.imza(ad) != "":
			var bag := PackedStringArray()
			for b in skin.get_bind_count():
				bag.append(skel.get_bone_name(bone_of[b]) if bone_of[b] >= 0 else str(skin.get_bind_name(b)))
			Kumas43.uygula(arr, ad, bag, bpv, v_ilk)
		# G44: dik duruş alanı kumaşın son köşe ve ağırlıklarıyla (kumaş verisi köşeleri özgün yerlerinden tanır). Eklenen köşe (astar kopyası,
		# dirsek ve kumaş bölmesi) alanla gider ama modelin kendi astarının payını almaz: kopya zaten içeride
		if _sirt and bpv > 0:
			var vd: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nd: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] is PackedVector3Array else PackedVector3Array()
			_sirt.ag(skel, vd, nd, arr[Mesh.ARRAY_BONES], arr[Mesh.ARRAY_WEIGHTS], bone_of, m,
					arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array(), asil)
			arr[Mesh.ARRAY_VERTEX] = vd
			if nd.size() == vd.size():
				arr[Mesh.ARRAY_NORMAL] = nd
		# LOD'lar UV'li üretilir, en uzak basamaklar UV'siz (g_deri_pisir.lod_dizinleri_kisi: UV'siz basamak dikişleri
		# kaynaştırıp yeni Fatih'i 3–9 m'de bronza boyuyordu)
		var lods: Dictionary = load("res://scripts/npc/g_deri_pisir.gd").lod_dizinleri_kisi(arr)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], lods,
				Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT if arr[Mesh.ARRAY_CUSTOM0] != null else 0)
		out.surface_set_material(out.get_surface_count() - 1, mi.mesh.surface_get_material(si))
		out.surface_set_name(out.get_surface_count() - 1, mi.mesh.surface_get_name(si))
	return out


## W19 (plan adım 18, onarım 1) YEN SARKITMA: Theodoros'un geniş (çan) yenleri Tripo'da T-pozun yerçekimine göre biçilmiş;
## ön kolla katı döndükleri için kol inince ya da öne gelince çan yatay bir kumaş şeridi olarak gövdeye ve L kalçadaki
## parşömen kutusuna uzanıyordu (çürütücü tv1, 10a konuşma: L yen dudağı kutuya 10/24 karede 2,9 cm). Modelde sabit
## döndürme (yen_sarkit L70) kökü çözmedi: 150 karelik tarama (10a, 23, tepki stüdyosu, okuma; w19/t arac2/pol4.py) her
## karede kutudan uzak tek L açısını +140° buldu ama o açıda dinlenmede L yeni 63 cm'ye açılıyor (özgün 44, R 43,5: "kol
## çok açık"); L+90/R-90 simetrik (50/52 cm) ama 10a konuşmada 13/24 kare kutuda; L70 dinlenmede L'yi ~5 cm dışa itip
## simetriyi bozuyordu (önden 227/224 -> 258/224 px). Çanın yönü POZA bağlı olmalı.
## Çözüm: ön kolun bükülme kemiğine (ForearmTwist02, ekseni ön kol) bağlı YEN_EVRE yen kemiği (kendi ekseni çevresinde
## dönen kardeşler, k. evre φ·k/YEN_EVRE). Çan köşelerinin ön kol/el ağırlığı yen_sarkit'in rampasıyla (dirsekte 0, t 0,45'te
## tam; bilekte eksene yakın et ve el dönmez) evrelere aktarılır (_yen_agirlik, ağ kurulurken). Her karede φ:
##   hedef 0 (Tripo yönü: dinlenme silueti ve bütün kutusuz pozlar özgünle aynı, simetrik); kutuya giren açılar yasak:
##   kutu çanın yoluna girince çan en yakın serbest açıya itilir, kutu çekilince kritik sönümlü yayla (YEN_OMEGA) 0'a
##   döner, dönüşte yasak bölgenin sınırında durur (kutu iki kapsülle örtülür, çan köşeleri ön kol çerçevesinde silindirik
##   koordinatla: yasak açı aralıkları analitik).
##   Hedef olarak yerçekimine sarkıtma (her karede çanı aşağı döndürmek) denendi, bırakıldı: okumada ve jestte ön kollar
##   karnın 10-15 cm önünde yatayken sarkan çan karnı ve kemeri kesiyordu (R -25..-50 sabit dönüşte kemer çevresinde kırık
##   yeşil parçalar, w19/t ok/m_s70_25.jpg). Yerçekimi yalnız kutudan kaçışın yanını seçer (YEN_YERCEKIM).
## GDERI_YENSARK0=1: kapalı (kemik, bağ, ağırlık eklenmez; ağ önbelleği anahtarı da eskisi).
## Kutu (GDeri ağ uzayı, döküm tests/_w19t/ag_dok + arac2/deg.py, 315 köşe, özgün GLB'den renkle seçim tv1 kutu_olc ile
## aynı; boy 47,8 cm): yassı (kesit ~5 × 3 cm). İki paralel kapsül: merkez çizgisi, eksen (aşağı), t aralığı, iki çizginin
## merkezden kayması (kesitin geniş yönünde), yarıçap. Uydurma bütün kutu köşelerini 0,0202 birimde örter (tek kapsül en iyi
## 0,0292; eksen çevresinde 0,0316). Tek kalın kapsülle 10a konuşma #03'te bütün açılar yasak çıkıp çan kutuda kalıyordu
## (6 köşe 1,9 cm), gerçek LBS taramasında +52..+84 ve +120..+160 serbestti (arac2/yen_kaba.py).
## Kutu kalça ile bel arasında bükülür (ağırlıkları ThighTwist/Spine/Waist): çizgiler her karede kutu köşelerinin kendi
## derisiyle taşınır (_yen_hazirla: YEN_KUTU_DURAK durak × iki yan; durak noktası = o bant-yan köşelerinin deri ağırlıklı
## ortalaması + dinlenmedeki kayması). Yarıçap 0,0225: 101 pozda (10a oyun içi 53, tepki stüdyosu 48) kutu köşelerinin
## çizgilere en büyük uzaklığı 0,0217 (bant ortalamalı 3 durakla 0,0322: 10a'da 34/315 köşe dışarıda kalıyor, serbest
## sanılan açıda çan köşesi kutuya 0,6-1,4 cm giriyordu; arac2/yen_sim.py, kap_kont2)
const YEN_SARK := {"theodoros": [Vector3(0.0918, 0.4412, -0.0772), Vector3(0.041, -0.962, -0.268), -0.110, 0.125,
	Vector3(-0.00502, 0.00331, -0.01264), 0.0225]}
## MODEL BAĞI (onarım 2; çürütücü tv2 küçük: "kutu sabitleri elle oturtulmuş, modele bağlı denetimsiz"): YEN_SARK
## seçiminin (durak başına, iki yan) köşe sayısı toplamı ve ortası (ağ uzayı) yüklemede ölçülür (GDERI_YENIMZAYAZ=1
## yazar). Sapma (sayı YEN_IMZA_PAY[0] oran, orta YEN_IMZA_PAY[1] ağ birimi) modelin değiştiği demek: uyarı ve yen
## sarkıtma kapalı (yanlış yerdeki kutuyla çarpışma hesaplamaktansa özgün davranış)
const YEN_SARK_IMZA := {"theodoros": [814, Vector3(0.08125, 0.454265, -0.075486)]}
const YEN_IMZA_PAY := [0.05, 0.005]
## Kutu çizgisinin durak sayısı (uçlar dahil): 3 durakla bükülen kutunun örtüsü 0,0229, 5 ile 0,0217
const YEN_KUTU_DURAK := 5
## Evre sayısı: komşu evreler arası açı φ/YEN_EVRE; LBS'nin iki evre arasındaki köşede kesik daralması cos(φ/2/YEN_EVRE)
## (φ 120°'de 3 evre: %6, rampada t 0,2-0,45; tek evrede %50: dirsekte boru çöküyordu)
const YEN_EVRE := 3
## yen_sarkit.py ile aynı rampa (ön kol boyu birimi, dirsekten): ölçüsü orada (dikiş ayrılan 0; bilek derisi elle hizalı)
const YEN_T_RAMPA := Vector2(-0.05, 0.45)
const YEN_BILEK_T := Vector2(0.85, 1.0)
const YEN_BILEK_R := Vector2(0.25, 0.4)
const YEN_T_EL := 1.05
## Yay açısal hızı (rad/sn, kritik sönüm): ~0,6 sn'de yerleşir (kumaş gecikmesi; 15 fps ölçümde kare başına en çok ~25°)
const YEN_OMEGA := 8.0
## Çanın dönebileceği en büyük açı (rad, iki yana; 160°): 10a konuşmada kutunun serbest bıraktığı açılar +52..+84 ve
## +120..+160 (arac2/yen_kaba.py, #03)
const YEN_ACI_EN := 2.8
## Yasak açı çizelgesinin adımı (rad, 2°)
const YEN_ADIM := 0.0349
## Kutu kapsülü örneklemesi: çizgi parçası (iki durak arası) başına örnek (örnek küreleri kapsülü √(ρ² + (aralık/2)²) ile
## örter; aralık 0,0147 birim: 3 durak × 8 örnekle aynı sıklık, yarıçap 0,0237). Pay yok: kapsüller kutu köşelerini zaten
## örter; ölçüt kutuya > 0,5 cm giren köşe 0 (tv1 kutu_olc). 101 pozda her 4°'lik serbest açıda kaba kuvvet LBS ile giren
## köşe 0 (iki yan, yen_sim.py TUM)
const YEN_KUTU_BOL := 4
## Çan köşesi sayılan en küçük uzaklık (ön kol boyu birimi, EN'den önce; ölçüdeki yen sınıfıyla aynı: r > 0,3). İç boru ve
## bilek eti (r < 0,25) çanın ağzının içinde kalır: 0,25 (EN'li) ile çanın ağzı kutunun üstünü örttüğünde (el kutunun
## üstünde) iç köşeler bütün açıları yasaklayıp çanı kutuda bırakıyordu (arac2/yen_tani3.py)
const YEN_R_EN := 0.3
## Çan köşesi sayılan en küçük yen ağırlığı (evrelerin toplamı); kalanı (üst kol sızıntısı 0,03-0,10, bilekte el) her karede
## gerçek pozuyla eklenir: ihmal edilince 10a konuşmada çan köşesinin yeri 9,6 cm'ye dek yanlış çıkıyordu (arac2/yen_tani2)
const YEN_WY_EN := 0.5
## Kısıta giren en küçük dönüş payı (f/wy: köşenin çanın açısıyla dönme oranı). Rampanın dirsek ucundaki köşeler (t < ~0,17)
## φ'nin ancak üçte birince döner: kutuya değmeleri dönüşsüz özgün derinin dirsek temasıdır, onları kurtarmak için çan
## 2,5-3 katı açıyla savrulur. Gülme (tepki stüdyosu laugh): tek dirsek köşesi (t 0,16, pay 0,33; kutu zarfında 3 mm)
## -100..+56'yı yasaklayıp L çanını -100°'ye (kanat gibi yukarı) itiyordu; gerçek taramada bütün açılarda ölçü sınıfı
## giren 0. 0,4 ile laugh serbest, 101 pozun hiçbir serbest açısında giren yok (yen_sim.py FMIN)
const YEN_PAY_EN := 0.4
## Takılı çanın bekleme süresi (sn): hedef açı serbest, arası kutuyla kapalı. Tepki stüdyosunda (laugh_2, wave_2) çan
## kutunun öbür yanında -96°'de (kanat gibi yukarı) kalıyordu, hedef 0 serbestken; yayın zaman sabiti 1/YEN_OMEGA'nın iki
## katı: jestte kutunun kısa geçişinde çan sallanmaz, kol çekilince düşer
const YEN_TUZAK_SN := 0.25
## SÜREKLİ KAÇIŞ (_yen_kacis; GDERI_YENKACIS0=1 eskisi): temas yanı aralığı (hücre), temastayken itişe ters ucun cezası
## (hücre, 20°) ve kaçılmayan dar cebin genişliği (hücre, 8°). Benzetim (w19/t arac4/pol_sim.py): ceza 10 ile 30 aynı
## sonucu veriyor; cep 0 ile 4 60 fps'te aynı, 4 cep kapanınca doğan geçişleri önlüyor
const YEN_TEMAS_HUCRE := 2
const YEN_TEMAS_CEZA := 10
const YEN_CEP := 4
static var YEN_KACIS0 := OS.has_environment("GDERI_YENKACIS0")
static var YEN_TEKRAR0 := OS.has_environment("GDERI_YENTEKRAR0")
## Serbest dönüşün (yay) en büyük hızı (rad/sn; GDERI_YENHIZ0=1 kapatır): 60 fps'te kare başına 6° (çürütücü tv2
## ölçütü "60 fps'te kare başına en çok ~6°"). Kritik sönümlü yayın tepe hızı ω·x0/e: yalnız |x0| > 122°'den
## dönüşte bağlar. Stüdyo 60 fps birak'ta L 134,5°'den dönüş kare başına 7,4° ölçüldü (w19/t st/f60)
const YEN_HIZ_EN := TAU
static var YEN_HIZ0 := OS.has_environment("GDERI_YENHIZ0")
## Kanıt atlamanın aralık payı (hücre)
const YEN_DENE_PAY := 3
## Kaçışta yerçekimi ağırlığı (rad / birim): itilen çan iki yandaki en yakın serbest açıdan bedeli küçük olana geçer;
## bedel = yol (şimdiki açıdan oraya + oradan hedefe, rad) + YEN_YERCEKIM·(1 − s), s = çan köşelerinin ortalama radyal
## kaymasının yerçekimi yönüne izdüşümü / boyu (+1 çan tam aşağı sarkık, −1 tam yukarı). Yalnız yolla 10a konuşmada (L eli
## kutunun üstünden kalkarken) çan kutunun "yukarı" yanına -48° (s −0,52) ve -124°'ye (s −0,92) kaçıp kanat gibi kalkıyor,
## sonraki karede +120'ye savruluyordu (w19/t arac2/bk/y10g konus2 #1-#3). Kare dizisi benzetimi (Python eşi, y10g, y10f,
## okuma, tepki stüdyosu 48 poz): 0,68'den büyük ağırlık bu kareleri aşağı yana (+96, +106; s +0,9) alıyor (benzetimde
## 0,8 ile tepki stüdyosu jest0_1 tek pozda -120'ye kalkıyordu). Okumada L çanı kutunun dışına aşağı sarkıyor (+121,5;
## yalnız yolla -36°: el üstünde kalkık astar); kemerin/kutunun önü açık, KESISIM sol diğer geçiş 162 -> 136 mm
## (w19/t ok/pm_iz3)
const YEN_YERCEKIM := 1.2
## Ağırlığın evre dışı payının kaydırabileceği en büyük uzaklık (ağ birimi; kaba eleme için, üst sınır)
const YEN_KAYMA_EN := 0.08
## Durgun kısa yolun denendiği en büyük |φ| (rad, ~11°): ötesinde δ (0,19·|φ|) kanıtı hep başarısız kılar
const YEN_DURGUN_ACI := 0.2
## Durgun kısa yolun öbek ızgarası (ağ birimi, ~16 cm dünya) ve kayan nokta payı (_yen_hucre_bos)
const YEN_OBEK := 0.08
const YEN_OBEK_PAY := 1e-4
## Yasak çizelgesinin aday ızgarası (_yen_yasak). Başarım (yen_olc stüdyosu, --fixed-fps 15, 420 güncelleme; w19/t olc/sure*):
## ızgarasız (yükseklik sırası + evre dışı payın en büyük kayması kadar pencere) kare başına 3950 köşe-örnek yinelemesi,
## yalnız ~190'ı aralık üretiyordu; _yen_guncelle ortalama 2,4-3,1 ms, en çok 10 ms (bütün GDeri işinin ~%85'i).
## Hücre rk·(1 + YEN_IZ_PAY): |fark| < rk iken komşu hücre garantisi kayan nokta yuvarlamasına karşı paylı.
## Anahtar = (satır + OF)·EN + sütun + OF, girdi = anahtar·K + köşe (PackedInt64Array, yerel sıralama + bsearch)
const YEN_IZ_PAY := 0.001
const YEN_IZ_OF := 1000
const YEN_IZ_EN := 2048
const YEN_IZ_K := 4096
## TOPLAMA (onarım 3; GDERI_YENTOPLA0=1 eskisi). Çürütücü tv3 ENGEL: kutu çanın açısını kapatınca (cep kapanması, kolun
## hızlı inişi) çan tek karede 60-118° öbür uca ışınlanıyordu. Ölçü (t4 arac/topla_sim.py, 60 fps stüdyo dökümü): bu
## karelerin çoğunda el kutunun üstünde, kutu çizgisi ön kol eksenine 2,6-4,5 cm (ağ) yakın ve bilek hizasında; çan yalnız
## radyal toplanınca (eksene doğru) yasak bölge küçülmüyor, büyüyor (iç köşeler kutuya giriyor). Çanı ön kol boyunca dirseğe
## doğru sıkıştırmak (yen yukarı itilmiş gibi) bilek hizasındaki kutuyu bütünüyle bırakıyor; kolun kutuya yandan hızla
## indiği karelerde (tepki surprise) radyal toplama işe yarıyor. Biçim tek değişkenle: açıklık s (1 = özgün); evre
## kemiklerinin hepsine aynı ölçek (radyal sr, eksen sy) ve pivot y0'a göre kayma: sy = lerp(YEN_BICIM.x, 1, s),
## sr = lerp(YEN_BICIM.y, 1, s); köşe yüksekliği sy·wy·t + (1 − sy)·wy·y0 + c'.y, eksene uzaklığı sr·wy·r (çizelge aynı
## formülle düzey başına). YEN_BICIM.z = y0 (ForearmTwist02 çerçevesi, ağ birimi; çan t −0,029..0,064).
## s < 0 derin toplama: s = −1'de YEN_BICIM_EN (kol kutunun yanından hızla geçerken, tepki surprise: kutunun yasak bloğu
## ön kol çerçevesinde 20°/kare dönüyor, (0,5, 0,6)'da bile); s = −2'de YEN_BICIM_SIKI (onarım 4: radyal 0,12 altın iç kol
## ağzını sivri uca çeviriyordu; eksen 0,25, radyal 0,3). Yalnız
## kutu ön kol yüzeyine 1-2 cm'ye geldiğinde (animasyonda kol kutuya değiyor; (0,3, 0,2)'de bile yasak) son çare: yoksa çan
## kutunun içinde kalıyordu (60 fps surprise k39-44: 16 köşe, 1,1 cm)
const YEN_BICIM := Vector3(0.5, 0.6, -0.05)
const YEN_BICIM_EN := Vector2(0.4, 0.3)
const YEN_BICIM_SIKI := Vector2(0.25, 0.3)
## Denenen açıklık düzeyleri (azalan; ara s'de iki komşu düzeyde de serbest olmalı)
const YEN_DUZEY: Array[float] = [1.0, 0.75, 0.5, 0.25, 0.0, -0.5, -1.0, -2.0]
## Toplanmış çanın kayma penceresi (TÜNEL ve TOPLAMA adımları): kare başına en çok YEN_ITIS_HIZ·dt (rad; 840°/sn = 60
## fps'te 7 hücre, 14°). Açık çanın süpürülmüş yoldan itişinde pencere yok (onarım 5)
const YEN_ITIS_HIZ := 14.66
## Açılma hızı (1/sn): s en çok YEN_ACILMA·dt artar (0→1 ~0,17 sn, −2→1 0,5 sn; 3/sn ile shrug sonunda kol kutunun yanında
## sarkarken yen 1 sn kısa kalıyordu); kapanma (toplanma) gerektiğinde anında
const YEN_ACILMA := 10.0
static var YEN_TOPLA0 := OS.has_environment("GDERI_YENTOPLA0")
## TUZAK GEÇİŞİ (onarım 6; GDERI_YENTG0=1 onarım 5 yolu). Tuzak: çan yerinde açılamıyor ve en derin düzeyde (en toplu
## biçim) s=1'de serbest hiçbir hücreye süpürülmüş yol yok (60 fps tepki shrug k1: s=1'de serbest yalnız +150..+160°, en
## derin blok −4..+154°; 15 fps ara_arms_cross k4-k5). Onarım 5 burada çanı 25 kare toplu tutuyordu (60 fps) ya da kutunun
## yanlış yanında yana açık bırakıyordu (15 fps, ~1,5 sn); eski yol açık çanı tek karede 244-292° ışınlıyordu. Kural:
## en derin düzeye YEN_TG_KAPANMA (1/sn; 60 fps 3 kare) ile toplan, en derin biçimde kutuyu en çok 2 karede geç (kare başına
## YEN_TG_GECIS·dt; daha uzunsa yarı yarıya), hedefte YEN_TG_ACILMA (1/sn; −2 → 1 60 fps 5 kare) ile açıl. Hedef: s=1'de ve
## en derinde serbest ilk hücreden o yanda bütün düzeylerde serbest ilk hücre (açılırken kutuya girmez); iki yan varsa
## _yen_kacis_bedel (uzaklık + yerçekimi). Geçiş başlayınca yön değişmez.
const YEN_TG_KAPANMA := 60.0
const YEN_TG_ACILMA := 36.0
const YEN_TG_GECIS := 78.54
static var YEN_TG0 := OS.has_environment("GDERI_YENTG0")
## Aynı karede ikinci yen güncellemesi (tepki başlangıcı: _son ikinci kez) adımı yinelemez: karenin ilk çağrısından önceki
## durum geri yüklenip son pozla tek adım (GDERI_YENKARE0=1 eskisi)
static var YEN_KARE0 := OS.has_environment("GDERI_YENKARE0")
const YEN_KANIT_SEYREK := Vector2i(2, 4)
static var YEN_KANITSEYREK0 := OS.has_environment("GDERI_YENKANITSEYREK0")

var _yen: Array[Dictionary] = []     # yan başına: tw, kem, boy, phi, v, ilk + çan dizileri (_yen_hazirla)
var _yen_mi: MeshInstance3D = null
var _yen_hazir := false
var _yen_kare := -1
var _yen_kutu: Array = []            # durak × yan: [kayma, [[kemik, Σw·v/N, Σw/N], ...]] (_yen_hazirla)
var _yen_kk := PackedInt32Array()    # kutu kemikleri; durak başına girdiler _yen_kb[g].._yen_kb[g+1]: yerel kemik, nokta, ağırlık
var _yen_kl := PackedInt32Array()
var _yen_kp := PackedVector3Array()
var _yen_kw := PackedFloat32Array()
var _yen_kb := PackedInt32Array()
var _yen_bag := {}                   # kemik → bağ pozu (yen ağının derisi)
static var _yen_skin := {}
static var _yen_sifir := PackedByteArray()
## Poz imzası (_yen_atla): yen hesabının dayandığı kemikler (iki yanın ForearmTwist02'si, evre dışı ağırlığın kemikleri,
## kutu çizgilerinin kemikleri; _yen_hazirla) ve son yen güncellemesindeki küresel pozları. GDERI_YENIMZA0=1: eskisi
## (atlanan karede yalnız yay oynarken)
var _yen_kare_dt := 0.0
## Karenin ilk güncellemesinden önce saklanan politika durumu (YEN_KARE0)
const YEN_DURUM := ["phi", "v", "s", "temas", "temas_g", "tuzak", "ilk", "oynak", "_y1_on", "_g_on", "tg_yon", "tg_ac"]
var _yen_imza_kem := PackedInt32Array()
var _yen_imza_son: Array[Transform3D] = []
static var YEN_IMZA0 := OS.has_environment("GDERI_YENIMZA0")


static func yen_acik(a: String) -> bool:
	return YEN_SARK.has(a) and not _o44_yensark0


## Kemikler (iskelet örneğe özgü) ve bağlar (Skin paylaşımlı: model ve ağ başına bir kez kopyalanır, _kucuk_iskelet gibi).
## Adlar "Forearm" içerir: EN (_en_uygula) ve kol astarı onları ön kol sayar.
func _yen_iskelet() -> void:
	_yen.clear()
	if not yen_acik(ad):
		return
	var mi: MeshInstance3D = null
	for c in model.find_children("*", "MeshInstance3D", true, false):
		if (c as MeshInstance3D).mesh != null and (c as MeshInstance3D).skin != null:
			mi = c as MeshInstance3D
			break
	if mi == null:
		return
	var key := "%s|%s" % [ad, mi.name]
	var sk: Skin = _yen_skin.get(key)
	var yeni := sk == null
	if yeni:
		sk = mi.skin.duplicate()
	for yan in ["L_", "R_"]:
		var tw := skel.find_bone(yan + "ForearmTwist02")
		var fa := skel.find_bone(yan + "Forearm")
		var el := skel.find_bone(yan + "Hand")
		if tw < 0 or fa < 0 or el < 0:
			continue
		var bag := -1
		for b in sk.get_bind_count():
			var bi := sk.get_bind_bone(b)
			if bi < 0:
				bi = skel.find_bone(sk.get_bind_name(b))
			if bi == tw:
				bag = b
				break
		if bag < 0:
			continue
		var kem := PackedInt32Array()
		for e in YEN_EVRE:
			var nm: String = yan + "ForearmYen%d" % (e + 1)
			var bi := skel.get_bone_count()
			skel.add_bone(nm)
			skel.set_bone_parent(bi, tw)
			skel.set_bone_rest(bi, Transform3D.IDENTITY)
			skel.reset_bone_pose(bi)
			kem.append(bi)
			if yeni:
				sk.add_named_bind(nm, sk.get_bind_pose(bag))
		var boy := skel.get_bone_global_rest(fa).origin.distance_to(skel.get_bone_global_rest(el).origin)
		_yen.append({"yan": yan, "tw": tw, "kem": kem, "boy": boy, "phi": 0.0, "v": 0.0, "tuzak": 0.0, "ilk": true})
	if yeni:
		_yen_skin[key] = sk
	mi.skin = sk
	_yen_mi = mi


## Çan köşelerinin ön kol/el zinciri ağırlığı evrelere (_etek_kur'da, EN'den önce: rampa özgün konumla, yen_sarkit gibi).
## Evre 0 = eski ağırlık; s = YEN_EVRE × rampa, köşe ⌊s⌋ ve ⌊s⌋+1. evreler arasında; zincir dışı ağırlık (üst kol) yerinde.
func _yen_agirlik(v: PackedVector3Array, bo: PackedInt32Array, we: PackedFloat32Array, bone_of: Array, m: Transform3D) -> void:
	var bpv := bo.size() / maxi(v.size(), 1)
	for ys: Dictionary in _yen:
		var yan: String = ys["yan"]
		var yb := PackedInt32Array()
		for bi: int in ys["kem"]:
			var b := bone_of.find(bi)
			if b < 0:
				break
			yb.append(b)
		if yb.size() < YEN_EVRE:
			continue
		var E := skel.get_bone_global_rest(skel.find_bone(yan + "Forearm")).origin
		var H := skel.get_bone_global_rest(skel.find_bone(yan + "Hand")).origin
		var boy := E.distance_to(H)
		if boy < 1e-6:
			continue
		var ax := (H - E) / boy
		var zincir := {}
		for b in bone_of.size():
			var bi: int = bone_of[b]
			if bi < 0 or yb.has(b):
				continue
			var nm := skel.get_bone_name(bi)
			if nm.begins_with(yan + "Forearm") or nm.begins_with(yan + "Hand"):
				zincir[b] = true
		for k in v.size():
			var d := m * v[k] - E
			var t := d.dot(ax) / boy
			if t <= YEN_T_RAMPA.x or t > YEN_T_EL:
				continue
			var r := (d - ax * d.dot(ax)).length() / boy
			var g := smoothstep(YEN_T_RAMPA.x, YEN_T_RAMPA.y, t) \
					* (1.0 - smoothstep(YEN_BILEK_T.x, YEN_BILEK_T.y, t) * (1.0 - smoothstep(YEN_BILEK_R.x, YEN_BILEK_R.y, r)))
			if g <= 1e-4:
				continue
			var pay := 0.0
			for j in bpv:
				if zincir.has(bo[k * bpv + j]):
					pay += we[k * bpv + j]
			if pay <= 1e-4:
				continue
			var s := g * YEN_EVRE
			var e0 := mini(int(s), YEN_EVRE - 1)
			var a := s - e0
			var w := {}
			for j in bpv:
				var b := bo[k * bpv + j]
				var ww := we[k * bpv + j]
				if ww <= 0.0:
					continue
				if not zincir.has(b):
					w[b] = w.get(b, 0.0) + ww
				elif e0 == 0:
					w[b] = w.get(b, 0.0) + ww * (1.0 - a)
			if e0 > 0:
				w[yb[e0 - 1]] = w.get(yb[e0 - 1], 0.0) + pay * (1.0 - a)
			w[yb[e0]] = w.get(yb[e0], 0.0) + pay * a
			var sirali := w.keys()
			sirali.sort_custom(func(x, y): return w[x] > w[y])
			var top := 0.0
			for j in mini(bpv, sirali.size()):
				top += w[sirali[j]]
			for j in bpv:
				if j < sirali.size() and w[sirali[j]] > 0.0:
					bo[k * bpv + j] = sirali[j]
					we[k * bpv + j] = w[sirali[j]] / maxf(top, 1e-6)
				else:
					bo[k * bpv + j] = 0
					we[k * bpv + j] = 0.0


## İlk güncellemede son ağdan (önbellekten de gelebilir): çan köşeleri ön kol bükülme kemiğinin çerçevesinde (t ekseni
## boyunca, r eksene uzaklık, θ eksen çevresinde açı; dikiş kopyaları bir kez), yen ağırlığı wy ve dönüş payı f (Σ evre
## ağırlığı × k/YEN_EVRE); evre dışı ağırlıklı köşelerin ağ konumu ve kemikleri (her karede gerçek pozla). Sıra wy·t'ye göre
## (köşenin yerel yüksekliği: eksen çevresinde dönüşle değişmez). Kutu: iki çizgide YEN_KUTU_DURAK durak; durak noktası kutu
## silindirindeki o bant-yan köşelerinin deri ağırlıklı ortalaması (üst Spine01/Waist, alt ThighTwist02/Calf) + kayma.
func _yen_hazirla() -> void:
	_yen_hazir = true
	if not is_instance_valid(_yen_mi) or _yen_mi.mesh == null or _yen_mi.skin == null or not YEN_SARK.has(ad):
		_yen.clear()
		return
	var sk := _yen_mi.skin
	var bag_kemik := PackedInt32Array()
	_yen_bag.clear()
	for b in sk.get_bind_count():
		var bi := sk.get_bind_bone(b)
		if bi < 0:
			bi = skel.find_bone(sk.get_bind_name(b))
		bag_kemik.append(bi)
		if bi >= 0:
			_yen_bag[bi] = sk.get_bind_pose(b)
	var yen_bag := {}
	for i in _yen.size():
		var kem: PackedInt32Array = _yen[i]["kem"]
		for e in kem.size():
			var b := bag_kemik.find(kem[e])
			if b >= 0:
				yen_bag[b] = [i, float(e + 1) / YEN_EVRE]
	var kd: Array = YEN_SARK[ad]
	var km: Vector3 = kd[0]
	var ke: Vector3 = (kd[1] as Vector3).normalized()
	var t0: float = kd[2]
	var t1: float = kd[3]
	var secim: float = (kd[4] as Vector3).length() + float(kd[5])
	var en := 1.0 if ad in EN_KOL_YOK else en_carpan()
	var hvn := (kd[4] as Vector3).normalized()
	var kw: Array = []
	for n in YEN_KUTU_DURAK * 2:
		kw.append({})
	var ksay := PackedInt32Array()
	ksay.resize(YEN_KUTU_DURAK * 2)
	var korta := PackedVector3Array()
	korta.resize(YEN_KUTU_DURAK * 2)
	var cn: Array = []
	for i in _yen.size():
		cn.append({})
	for si in _yen_mi.mesh.get_surface_count():
		var arr := _yen_mi.mesh.surface_get_arrays(si)
		if arr.size() <= Mesh.ARRAY_WEIGHTS or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array) \
				or not (arr[Mesh.ARRAY_BONES] is PackedInt32Array) or not (arr[Mesh.ARRAY_WEIGHTS] is PackedFloat32Array):
			continue
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var bpv := bo.size() / maxi(v.size(), 1)
		if bpv == 0:
			continue
		for k in v.size():
			var d := v[k] - km
			var tt := d.dot(ke)
			if tt >= t0 and tt <= t1 and (d - ke * tt).length() < secim:
				var yi := 0 if (d - ke * tt).dot(hvn) > 0.0 else 1
				for n in YEN_KUTU_DURAK:
					if absf(tt - lerpf(t0, t1, float(n) / (YEN_KUTU_DURAK - 1))) <= (t1 - t0) * 0.5 / (YEN_KUTU_DURAK - 1):
						var g := n * 2 + yi
						ksay[g] += 1
						korta[g] += v[k]
						for j in bpv:
							var w := we[k * bpv + j]
							var bi: int = bag_kemik[bo[k * bpv + j]] if bo[k * bpv + j] < bag_kemik.size() else -1
							if w > 0.0 and bi >= 0:
								var a: Vector4 = kw[g].get(bi, Vector4.ZERO)
								kw[g][bi] = a + Vector4(v[k].x, v[k].y, v[k].z, 1.0) * w
			var wy := [0.0, 0.0]
			var fy := [0.0, 0.0]
			for j in bpv:
				var b := bo[k * bpv + j]
				if yen_bag.has(b):
					var yy: Array = yen_bag[b]
					wy[yy[0]] += we[k * bpv + j]
					fy[yy[0]] += we[k * bpv + j] * float(yy[1])
			for i in mini(_yen.size(), 2):
				if wy[i] < YEN_WY_EN or fy[i] < YEN_PAY_EN * wy[i]:
					continue
				var q: Vector3 = (_yen_bag[_yen[i]["tw"]] as Transform3D) * v[k]
				var r := Vector2(q.x, q.z).length()
				var boy: float = _yen[i]["boy"]
				if r < YEN_R_EN * en * boy:
					continue
				var ob := PackedInt32Array()
				var ow := PackedFloat32Array()
				if wy[i] < 0.999:
					for j in bpv:
						var b := bo[k * bpv + j]
						if we[k * bpv + j] > 0.0 and not yen_bag.has(b) and b < bag_kemik.size() and bag_kemik[b] >= 0 \
								and _yen_bag.has(bag_kemik[b]):
							ob.append(bag_kemik[b])
							ow.append(we[k * bpv + j])
				var wyi: float = wy[i] if not ob.is_empty() else 1.0
				(cn[i] as Dictionary)[Vector3i((q * 1e5).round())] = [q, float(fy[i]), wyi, v[k], ob, ow]
	# MODEL BAĞI (onarım 2): kutu seçiminin köşe sayısı ve ortası YEN_SARK_IMZA ile karşılaştırılır (GDERI_YENBAG0=1 atlar)
	var ksay_top := 0
	var korta_top := Vector3.ZERO
	for g in YEN_KUTU_DURAK * 2:
		ksay_top += ksay[g]
		korta_top += korta[g]
	var kimza: Array = YEN_SARK_IMZA.get(ad, [])
	var kort := korta_top / maxf(float(ksay_top), 1.0)
	if not kimza.is_empty() and not OS.has_environment("GDERI_YENBAG0") and (absf(float(ksay_top) / float(kimza[0]) - 1.0) > YEN_IMZA_PAY[0] \
			or kort.distance_to(kimza[1]) > YEN_IMZA_PAY[1]):
		if not _uyarildi.has("yenimza" + ad):
			_uyarildi["yenimza" + ad] = true
			push_warning("GDERI yen %s: YEN_SARK kutu seçimi %d köşe, orta %s; beklenen %d, %s (model değişmiş): yen sarkıtma kapalı"
				% [ad, ksay_top, str(kort), int(kimza[0]), str(kimza[1])])
		_yen.clear()
		return
	if OS.has_environment("GDERI_YENIMZAYAZ"):
		print("GDERI YENIMZA %s %d %s" % [ad, ksay_top, str(kort)])
	for i in _yen.size():
		var ql: Array = (cn[i] as Dictionary).values()
		ql.sort_custom(func(x, y): return (x[0] as Vector3).y * float(x[2]) < (y[0] as Vector3).y * float(y[2]))
		var wts := PackedFloat32Array()
		var ts := PackedFloat32Array()
		var rs := PackedFloat32Array()
		var ths := PackedFloat32Array()
		var wys := PackedFloat32Array()
		var ks := PackedFloat32Array()
		var pis := PackedInt32Array()
		var pv := PackedVector3Array()
		var pb: Array = []
		var pw: Array = []
		var wrs := PackedFloat32Array()
		var wq := PackedVector3Array()
		var vm := PackedVector3Array()
		var rfk := 0.0
		var rmax := 0.0
		var mort := Vector3.ZERO
		for e: Array in ql:
			var q: Vector3 = e[0]
			var wyi: float = e[2]
			mort += Vector3(q.x, 0.0, q.z) * wyi / float(ql.size())
			wts.append(q.y * wyi)
			ts.append(q.y)
			rs.append(Vector2(q.x, q.z).length())
			ths.append(atan2(q.x, q.z))
			wys.append(wyi)
			ks.append(wyi / maxf(float(e[1]), 0.02))
			wrs.append(wyi * rs[rs.size() - 1])
			wq.append(q * wyi)
			vm.append(e[3])
			rfk = maxf(rfk, wyi * rs[rs.size() - 1] / ks[ks.size() - 1])
			if (e[4] as PackedInt32Array).is_empty():
				pis.append(-1)
			else:
				pis.append(pv.size())
				pv.append(e[3])
				pb.append(e[4])
				pw.append(e[5])
			rmax = maxf(rmax, rs[rs.size() - 1])
		var ys := _yen[i]
		ys["wt"] = wts
		ys["t"] = ts
		ys["r"] = rs
		ys["th"] = ths
		ys["wy"] = wys
		ys["k"] = ks
		ys["pi"] = pis
		ys["pv"] = pv
		ys["wr"] = wrs
		# Evre dışı ağırlığın kemikleri yan başına yerel dizine (kare başına kemik başına bir matris; köşe başına sözlük yok)
		var cb := PackedInt32Array()
		var adim := 1
		for kb: PackedInt32Array in pb:
			adim = maxi(adim, kb.size())
		var pbf := PackedInt32Array()
		var pwf := PackedFloat32Array()
		pbf.resize(pv.size() * adim)
		pbf.fill(-1)
		pwf.resize(pv.size() * adim)
		for j in pv.size():
			var kb: PackedInt32Array = pb[j]
			var kpw: PackedFloat32Array = pw[j]
			for e in kb.size():
				var l := cb.find(kb[e])
				if l < 0:
					l = cb.size()
					cb.append(kb[e])
				pbf[j * adim + e] = l
				pwf[j * adim + e] = kpw[e]
		ys["cb"] = cb
		ys["pbf"] = pbf
		ys["pwf"] = pwf
		ys["padim"] = adim
		if wts.size() >= YEN_IZ_K:
			ys["wt"] = PackedFloat32Array()
		# Durgun kısa yolun öbekleri (_yen_hucre_bos): ağ uzayında YEN_OBEK'lik ızgara hücreleri; öbek başına üyeler, merkez
		# (sınır kutusunun ortası), yarıçap ve yerel kemik başına en büyük evre dışı ağırlık
		var obek := {}
		for k in vm.size():
			var g := Vector3i((vm[k] / YEN_OBEK).floor())
			if not obek.has(g):
				obek[g] = PackedInt32Array()
			var uy: PackedInt32Array = obek[g]
			uy.append(k)
			obek[g] = uy
		var ob_uye: Array = []
		var ob_qc := PackedVector3Array()
		var ob_mc := PackedVector3Array()
		var ob_ro := PackedFloat32Array()
		var ob_w: Array = []
		var Q: Transform3D = _yen_bag[_yen[i]["tw"]]
		for g in obek:
			var uy: PackedInt32Array = obek[g]
			var lo := Vector3(INF, INF, INF)
			var hi := -lo
			for k in uy:
				lo = lo.min(vm[k])
				hi = hi.max(vm[k])
			var c := (lo + hi) * 0.5
			var ro := 0.0
			var wm := PackedFloat32Array()
			wm.resize(cb.size())
			for k in uy:
				ro = maxf(ro, vm[k].distance_to(c))
				if pis[k] >= 0:
					for e in adim:
						var l := pbf[pis[k] * adim + e]
						if l >= 0:
							wm[l] = maxf(wm[l], pwf[pis[k] * adim + e])
			ob_uye.append(uy)
			ob_mc.append(c)
			ob_qc.append(Q * c)
			ob_ro.append(ro)
			ob_w.append(wm)
		ys["wq"] = wq
		ys["rfk"] = rfk
		ys["ob_uye"] = ob_uye
		ys["ob_mc"] = ob_mc
		ys["ob_qc"] = ob_qc
		ys["ob_ro"] = ob_ro
		ys["ob_w"] = ob_w
		ys["rmax"] = rmax
		ys["m"] = mort
		# Evre dışı köşelerin (ağ uzayı) merkezi ve yarıçapı (_yen_hp)
		var pa := Vector3(INF, INF, INF)
		var pb2 := -pa
		for q in pv:
			pa = pa.min(q)
			pb2 = pb2.max(q)
		var pc := (pa + pb2) * 0.5 if not pv.is_empty() else Vector3.ZERO
		var pr := 0.0
		for q in pv:
			pr = maxf(pr, q.distance_to(pc))
		ys["pc"] = pc
		ys["pr"] = pr
	# Durak-yan öbeği: deri ağırlıklı ortalama Σ_j M_j·(Σ w_ij·v_i)/N doğrusal: kemik başına Σw·v/N ve Σw/N saklanır;
	# kayma = çizgi noktası − öbeğin dinlenme ortası (kemik dönüşlerinin ağırlıklı toplamıyla taşınır)
	_yen_kutu.clear()
	for g in YEN_KUTU_DURAK * 2:
		if ksay[g] == 0:
			_yen_kutu.clear()
			break
		var l: Array = []
		for bi: int in kw[g]:
			if _yen_bag.has(bi):
				var a: Vector4 = kw[g][bi] / float(ksay[g])
				l.append([bi, Vector3(a.x, a.y, a.z), a.w])
		var hp := km + ke * lerpf(t0, t1, float(g >> 1) / (YEN_KUTU_DURAK - 1)) + (kd[4] as Vector3) * (1.0 - 2.0 * (g % 2))
		_yen_kutu.append([hp - korta[g] / float(ksay[g]), l])
	# Kare başına düz diziler (onarım 2, başarım): durak noktası Σ_e (M_e·v_e + o_e·w_e) + (Σ_e w_e·B_e)·kayma =
	# Σ_e w_e·M_e·((v_e + w_e·kayma) / w_e): kemik başına tek dönüşüm, sözlük yok (eskisi kare başına ~85 us)
	_yen_kk = PackedInt32Array()
	_yen_kl = PackedInt32Array()
	_yen_kp = PackedVector3Array()
	_yen_kw = PackedFloat32Array()
	_yen_kb = PackedInt32Array([0])
	for kn: Array in _yen_kutu:
		for e: Array in kn[1]:
			var w: float = e[2]
			if w <= 0.0:
				continue
			var l := _yen_kk.find(int(e[0]))
			if l < 0:
				l = _yen_kk.size()
				_yen_kk.append(int(e[0]))
			_yen_kl.append(l)
			_yen_kp.append(((e[1] as Vector3) + (kn[0] as Vector3) * w) / w)
			_yen_kw.append(w)
		_yen_kb.append(_yen_kl.size())
	_yen_imza_kem.clear()
	for ys: Dictionary in _yen:
		for b: int in [ys["tw"]] + Array(ys.get("cb", PackedInt32Array())):
			if not b in _yen_imza_kem:
				_yen_imza_kem.append(b)
	for kn: Array in _yen_kutu:
		for e: Array in kn[1]:
			if not int(e[0]) in _yen_imza_kem:
				_yen_imza_kem.append(int(e[0]))


## Kare başına (_guncelle'de, iskelet bildiriminden önce: kol pozu bu karenin son hâli)
func _yen_guncelle() -> void:
	if not _yen_hazir:
		_yen_hazirla()
		if _yen.is_empty():
			return
	var kare := _kare_no()
	var dt := clampf(float(kare - _yen_kare) * get_process_delta_time(), 0.0, 0.25) if _yen_kare >= 0 else 0.0
	if kare == _yen_kare and not YEN_KARE0:
		# Aynı karede ikinci çağrı (YEN_KARE0): karenin ilk çağrısından önceki durumla, son pozla yeniden (tek adım)
		dt = _yen_kare_dt
		for ys: Dictionary in _yen:
			var onc: Dictionary = ys.get("_kare_onc", {})
			for k in onc:
				ys[k] = onc[k]
	elif not YEN_KARE0:
		_yen_kare_dt = dt
		for ys: Dictionary in _yen:
			var onc := {}
			for k in YEN_DURUM:
				if ys.has(k):
					onc[k] = ys[k]
			ys["_kare_onc"] = onc
	_yen_kare = kare
	# Bu karenin kemik dönüşümleri (iskelet pozu × bağ) ve kutunun iki çizgisi (eksen ± kayma; iskelet uzayı)
	var mats := {}
	var h1 := PackedVector3Array()
	var h2 := PackedVector3Array()
	var Ms: Array[Transform3D] = []
	for b in _yen_kk:
		Ms.append(_yen_mat(mats, b))
	for g in _yen_kb.size() - 1:
		var a := Vector3.ZERO
		for e in range(_yen_kb[g], _yen_kb[g + 1]):
			a += (Ms[_yen_kl[e]] * _yen_kp[e]) * _yen_kw[e]
		if g % 2 == 0:
			h1.append(a)
		else:
			h2.append(a)
	var hat: Array = [h1, h2]
	for ys: Dictionary in _yen:
		var G := skel.get_bone_global_pose(ys["tw"])
		var Bo := G.basis.orthonormalized()
		# Biçim değişmişken (s < 1) durgun kanıt yok: kanıt özgün çanın geometrisiyle
		var yasak := _yen_yasak(ys, Bo, G.origin, hat, mats,
			_yen_durgun(ys, dt) if YEN_TOPLA0 or float(ys.get("s", 1.0)) >= 1.0 else Vector2i(-1, -1))
		ys["asagi"] = Bo.transposed() * (skel.global_basis.inverse() * Vector3.DOWN).normalized()
		if YEN_TOPLA0:
			_yen_adim(ys, 0.0, dt, yasak)
		else:
			_yen_adim_t(ys, dt, yasak)
			ys["_y1_on"] = yasak if ys["_kanit"] == null else null
			ys["_g_on"] = ys["_g"]
		var phi: float = ys["phi"]
		var kem: PackedInt32Array = ys["kem"]
		var sc: float = ys.get("s", 1.0)
		var bicim := sc != float(ys.get("_s_kem", 1.0)) or sc < 1.0
		ys["_s_kem"] = sc
		var b2 := _yen_bicim(sc)
		var sy := b2.x
		var sr := b2.y
		for e in kem.size():
			skel.set_bone_pose_rotation(kem[e], Quaternion(Vector3.UP, phi * float(e + 1) / YEN_EVRE))
			if bicim:
				skel.set_bone_pose_scale(kem[e], Vector3(sr, sy, sr))
				skel.set_bone_pose_position(kem[e], Vector3(0.0, (1.0 - sy) * YEN_BICIM.z, 0.0))
	_yen_imza_son = _yen_imza()


func _yen_mat(mats: Dictionary, bi: int) -> Transform3D:
	if not mats.has(bi):
		mats[bi] = skel.get_bone_global_pose(bi) * (_yen_bag[bi] as Transform3D)
	return mats[bi]


## Kutuya giren φ açıları (YEN_ADIM'lık çizelge, -YEN_ACI_EN..+YEN_ACI_EN). Kutu iki paralel kapsül (YEN_SARK); her çizgi
## örneklenir, örnek küreleri kapsülü örter (yarıçap √(ρ² + (aralık/2)²)). Köşe i'nin yerel yeri c'_i + wy_i·Rot(α)·q_i
## (c'_i: evre dışı ağırlığın bu karedeki payı; α = φ·f_i/wy_i); örnek b'ye uzaklığı R'den küçükse, d = b − c'_i ile
## cos(α + θ_i − θ_d) > ((wy·t_i − d_y)² + wy²·r_i² + |d_xz|² − R²) / (2·wy·r_i·|d_xz|): α (ve φ) aralığı analitik.
## Hiçbir dönüşle kurtulamayan köşe (her açıda içeride) sayılmaz: dönüş onu çözemez, öbür köşelerin kısıtını kilitlemesin.
func _yen_yasak(ys: Dictionary, Bo: Basis, o: Vector3, hat: Array, mats: Dictionary, durgun := Vector2i(-1, -1)) -> PackedByteArray:
	ys["_kanit"] = null
	ys["_g"] = null
	var wts: PackedFloat32Array = ys.get("wt", PackedFloat32Array())
	if wts.is_empty() or (hat[0] as PackedVector3Array).size() < 2:
		var bos := PackedByteArray()
		bos.resize(roundi(2.0 * YEN_ACI_EN / YEN_ADIM) + 1)
		return bos
	var ters := Transform3D(Bo, o).affine_inverse()
	var aralik := (hat[0] as PackedVector3Array)[0].distance_to((hat[0] as PackedVector3Array)[1]) / YEN_KUTU_BOL
	var rk0 := sqrt(pow(float((YEN_SARK[ad] as Array)[5]), 2.0) + pow(aralik * 0.5, 2.0))
	# ERKEN ELEME (onarım 2, başarım): durak noktaları ön kol çerçevesine; kutu çizgisinin hiçbir parçası çanın silindirine
	# (yükseklik [wt_ilk − pay, wt_son + pay], eksenden rmax + pay: aşağıdaki örnek süzgecinin aynısı) değmiyorsa çizelge boş.
	# Örnekler çerçevede doğrusal ara değerle (dönüşüm doğrusal: önce dönüştürüp ara değer almak aynı noktayı verir)
	var pay := rk0 + YEN_KAYMA_EN
	var ya := wts[0] - pay
	var yb := wts[wts.size() - 1] + pay
	var rr := float(ys["rmax"]) + pay
	var hl: Array[PackedVector3Array] = []
	var yakin_var := false
	for h: PackedVector3Array in hat:
		var t := PackedVector3Array()
		t.resize(h.size())
		for q in h.size():
			t[q] = ters * h[q]
		hl.append(t)
		for q in t.size() - 1:
			if not yakin_var and _yen_parca_yakin(t[q], t[q + 1], ya, yb, rr):
				yakin_var = true
	if not yakin_var:
		ys["_son_tam"] = PackedByteArray()
		return _yen_bos()
	var orn: Array[Vector3] = []
	for t: PackedVector3Array in hl:
		for q in t.size() - 1:
			for u in YEN_KUTU_BOL:
				orn.append(t[q].lerp(t[q + 1], float(u) / YEN_KUTU_BOL))
		orn.append(t[t.size() - 1])
	var cb: PackedInt32Array = ys["cb"]
	var ml: Array[Transform3D] = []
	for b in cb:
		ml.append(_yen_mat(mats, b))
	# TOPLAMA: düzey çizelgeleri (_yen_duzey) ve önceki karenin çizelgesi bu girdilerle sonradan hesaplanabilir
	ys["_g"] = [Bo, o, orn, rk0, ml]
	# KANIT ATLAMA (onarım 2, başarım; GDERI_YENTEKRAR0=1 kapatır): önceki karede kanıt başarısız olduysa ve o karenin tam
	# çizelgesinde bu aralıkta yasak hücre varsa çan kutuya dayalı: kanıt yine başarısız olup boşa iş. Kanıt yalnız kısa
	# yol: atlamak tam çizelgeye gider, sonuç aynı
	if durgun.x >= 0 and not YEN_TEKRAR0 and bool(ys.get("_kb", false)):
		var son: PackedByteArray = ys.get("_son_tam", PackedByteArray())
		for j in range(maxi(durgun.x - YEN_DENE_PAY, 0), mini(durgun.y + YEN_DENE_PAY, son.size() - 1) + 1):
			if son[j] == 1:
				durgun = Vector2i(-1, -1)
				break
	# KANIT SEYRELTME (onarım 3, başarım; GDERI_YENKANITSEYREK0=1 kapatır): kanıt üst üste YEN_KANIT_SEYREK.x kez başarısız
	# olduysa (kol kutuya yakın, çizelge temiz ama sınır kanıtlayamıyor) yalnız her YEN_KANIT_SEYREK.y'nci karede denenir.
	# Kanıt yalnız kısa yol: atlamak tam çizelgeye gider, sonuç aynı (60 fps jest: kanıt denemesi ~140 µs, 173/176 başarısız)
	if durgun.x >= 0 and not YEN_KANITSEYREK0 and int(ys.get("_kb_n", 0)) >= YEN_KANIT_SEYREK.x \
			and int(ys["_kb_n"]) % YEN_KANIT_SEYREK.y != 0:
		ys["_kb_n"] = int(ys["_kb_n"]) + 1
		durgun = Vector2i(-1, -1)
	if durgun.x >= 0:
		# KANIT YENİDEN KULLANIMI (onarım 2, başarım; GDERI_YENTEKRAR0=1 kapatır): aynı hücre aralığı için önceki kanıtın
		# boşluğu (köşe-örnek uzaklığı − eşik, en küçüğü), o günden beri örneklerin en büyük kayması + çan köşelerinin en
		# büyük kayması + örnek yarıçapı değişiminden büyükse her köşe her örnekten hâlâ eşikten uzak: çizelge aynı.
		# Örnek kayması <= durakların en büyük kayması (örnekler duraklar arası doğrusal). Köşe (evre dışı kemik e, ağırlık
		# toplamı <= 1; v = c + u, |u| <= ρ): |Δ(T_e·v)| <= |ΔT_e·c| + ||ΔL_e||·ρ, ||ΔL_e||·ρ <= √Σ_k |Δ(T_e·(c + ρ·e_k)) − ΔT_e·c|²
		var hp := _yen_hp(ys, hl, Bo, o, ml)
		if not YEN_TEKRAR0 and ys.get("_ar", Vector2i(-9, -9)) == durgun:
			var onc: PackedVector3Array = ys["_hp"]
			var nd := 0
			for t in hl:
				nd += t.size()
			var mk := 0.0
			for q in nd:
				mk = maxf(mk, hp[q].distance_to(onc[q]))
			var mv := 0.0
			for q in range(nd, hp.size(), 4):
				var dc := hp[q] - onc[q]
				var f := 0.0
				for k in range(1, 4):
					f += (hp[q + k] - onc[q + k] - dc).length_squared()
				mv = maxf(mv, dc.length() + sqrt(f))
			if mk + mv + absf(rk0 - float(ys["_rk"])) < float(ys["_bosluk"]):
				ys["_son_tam"] = PackedByteArray()
				ys["_kanit"] = [Bo, o, orn, rk0, ml]
				return _yen_bos()
		var bosluk := _yen_hucre_bos(ys, Bo, o, orn, rk0, ml, durgun)
		ys["_kb"] = bosluk < 0.0
		ys["_kb_n"] = int(ys.get("_kb_n", 0)) + 1 if bosluk < 0.0 else 0
		if bosluk >= 0.0:
			ys["_ar"] = durgun
			ys["_hp"] = hp
			ys["_bosluk"] = bosluk
			ys["_rk"] = rk0
			ys["_son_tam"] = PackedByteArray()
			ys["_kanit"] = [Bo, o, orn, rk0, ml]
			return _yen_bos()
	ys["_ar"] = Vector2i(-9, -9)
	var tam := _yen_yasak_tam(ys, Bo, o, orn, rk0, ml)
	ys["_son_tam"] = tam
	return tam


## Kanıt yeniden kullanımının yoklama noktaları (ön kol çerçevesinde, _yen_hucre_bos'un köşe dönüşümüyle aynı): kutu
## durakları; evre dışı kemik başına dönüşümün çan köşelerinin merkezindeki noktası ve merkezden üç eksende ρ ötedeki
## noktalar (ρ: köşelerin merkeze en büyük uzaklığı)
func _yen_hp(ys: Dictionary, hl: Array[PackedVector3Array], Bo: Basis, o: Vector3, ml: Array[Transform3D]) -> PackedVector3Array:
	var hp := PackedVector3Array()
	for t in hl:
		hp.append_array(t)
	var c: Vector3 = ys["pc"]
	var r: float = ys["pr"]
	var BoT := Bo.transposed()
	for M in ml:
		hp.append(BoT * (M * c - o))
		hp.append(BoT * (M * (c + Vector3(r, 0.0, 0.0)) - o))
		hp.append(BoT * (M * (c + Vector3(0.0, r, 0.0)) - o))
		hp.append(BoT * (M * (c + Vector3(0.0, 0.0, r)) - o))
	return hp


## Boş çizelge (paylaşılan; yazılmaz)
func _yen_bos() -> PackedByteArray:
	if _yen_sifir.size() != roundi(2.0 * YEN_ACI_EN / YEN_ADIM) + 1:
		_yen_sifir.resize(roundi(2.0 * YEN_ACI_EN / YEN_ADIM) + 1)
	return _yen_sifir


## [a, b] parçasının [ya, yb] yükseklik dilimine düşen kısmı y ekseninden en çok rr uzaklıkta mı (xz düzleminde)
static func _yen_parca_yakin(a: Vector3, b: Vector3, ya: float, yb: float, rr: float) -> bool:
	if (a.y < ya and b.y < ya) or (a.y > yb and b.y > yb):
		return false
	var t0 := 0.0
	var t1 := 1.0
	if absf(b.y - a.y) > 1e-9:
		var ta := (ya - a.y) / (b.y - a.y)
		var tb := (yb - a.y) / (b.y - a.y)
		t0 = maxf(0.0, minf(ta, tb))
		t1 = minf(1.0, maxf(ta, tb))
	var p := a.lerp(b, t0)
	var q := a.lerp(b, t1)
	var e := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, Vector2(p.x, p.z), Vector2(q.x, q.z))
	return e.length() <= rr


## DURGUN KISA YOL: φ, yay adımının sonu ve hedef (0) hücreleri arasındaki bütün hücreler boşsa _yen_adim'in sonucu (açı, hız,
## takılma) çizelgenin geri kalanından bağımsızdır: boş çizelgeyle birebir aynı. Aralık boş kanıtı: her köşenin aralık
## boyunca bütün yerleri her yakın örnekten rk'dan uzak. Köşe yeri α = 0'da p_i = wy·q_i + cp_i; aralıktaki dönüşle en çok
## δ = (wy·r/k)_en · max|φ| kayar. Öbek sınırı (Q = ön kol bağı, Rel_e = ters·M_e katı): üye i için
## |p_i − Q(c)| ≤ ρ + Σ_e w_ie·|Rel_e(c) − Q(c)| (ağırlıklar toplamı 1): öbeğin küresi örneklerden uzaksa üyelerine bakılmaz.
## Kanıtlanamazsa (yakın köşe ya da her açıda içeride sayılmayan köşe) -1 (tam çizelge). Kanıtlanırsa BOŞLUK (>= 0): kanıtın
## her adımındaki en küçük pay (örnek ile süzgeç sınırı / öbek küresi / köşe arası uzaklık − eşik); _yen_yasak göreli hareket
## bunun yarısını aşmadıkça kanıtı yeniden kullanır
func _yen_hucre_bos(ys: Dictionary, Bo: Basis, o: Vector3, orn: Array[Vector3], rk: float, ml: Array[Transform3D],
		ar: Vector2i) -> float:
	var wts: PackedFloat32Array = ys["wt"]
	var rmax: float = ys["rmax"]
	var pay := rk + YEN_KAYMA_EN
	var yakin: Array[Vector3] = []
	var bosluk := INF
	for b in orn:
		var dis := maxf(Vector2(b.x, b.z).length() - rmax - pay, maxf(wts[0] - pay - b.y, b.y - wts[wts.size() - 1] - pay))
		if dis <= 0.0:
			yakin.append(b)
		else:
			bosluk = minf(bosluk, dis)
	if yakin.is_empty():
		return bosluk
	var fmax := maxf(absf(-YEN_ACI_EN + (ar.x - 0.5) * YEN_ADIM), absf(-YEN_ACI_EN + (ar.y + 0.5) * YEN_ADIM))
	var esik := rk + float(ys["rfk"]) * fmax + YEN_OBEK_PAY
	var ters := Transform3D(Bo, o).affine_inverse()
	var rel: Array[Transform3D] = []
	for M in ml:
		rel.append(ters * M)
	var uye: Array = ys["ob_uye"]
	var mc: PackedVector3Array = ys["ob_mc"]
	var qc: PackedVector3Array = ys["ob_qc"]
	var obro: PackedFloat32Array = ys["ob_ro"]
	var obw: Array = ys["ob_w"]
	var wq: PackedVector3Array = ys["wq"]
	var pis: PackedInt32Array = ys["pi"]
	var pv: PackedVector3Array = ys["pv"]
	var pbf: PackedInt32Array = ys["pbf"]
	var pwf: PackedFloat32Array = ys["pwf"]
	var adim: int = ys["padim"]
	var BoT := Bo.transposed()
	# Öbek küreleri (yarıçap + esik) ve hepsinin sınır kutusu: kutunun dışındaki örnekler hiçbir öbeğe yakın değil
	var obr := PackedFloat32Array()
	obr.resize(uye.size())
	var alt := Vector3(INF, INF, INF)
	var ust := -alt
	for K in uye.size():
		var R := obro[K] + esik
		var wm: PackedFloat32Array = obw[K]
		for l in rel.size():
			if wm[l] > 0.0:
				R += wm[l] * (rel[l] * mc[K]).distance_to(qc[K])
		obr[K] = R
		alt = alt.min(qc[K] - Vector3(R, R, R))
		ust = ust.max(qc[K] + Vector3(R, R, R))
	var yk0: Array[Vector3] = []
	for b in yakin:
		if b.x > alt.x and b.y > alt.y and b.z > alt.z and b.x < ust.x and b.y < ust.y and b.z < ust.z:
			yk0.append(b)
		else:
			bosluk = minf(bosluk, maxf(maxf(maxf(alt.x - b.x, b.x - ust.x), maxf(alt.y - b.y, b.y - ust.y)),
				maxf(alt.z - b.z, b.z - ust.z)))
	if yk0.is_empty():
		return bosluk
	for K in uye.size():
		var yk: Array[Vector3] = []
		var sinir := obr[K] * obr[K]
		for b in yk0:
			var d2 := b.distance_squared_to(qc[K])
			if d2 < sinir:
				yk.append(b)
			else:
				bosluk = minf(bosluk, sqrt(d2) - obr[K])
		if yk.is_empty():
			continue
		var e2 := esik * esik
		for i: int in uye[K]:
			var p := wq[i]
			var j := pis[i]
			if j >= 0:
				var c := Vector3.ZERO
				var top := 0.0
				for e in adim:
					var l := pbf[j * adim + e]
					if l < 0:
						break
					c += (ml[l] * pv[j]) * pwf[j * adim + e]
					top += pwf[j * adim + e]
				p += BoT * (c - o * top)
			for b in yk:
				var d2 := p.distance_squared_to(b)
				if d2 <= e2:
					return -1.0
				bosluk = minf(bosluk, sqrt(d2) - esik)
	return bosluk


## Bu karenin yay adımının (hedef 0, _yen_adim ile aynı) dokunduğu hücre aralığı: φ, adım sonu ve hedef hücrelerini kapsar.
## Aralık YEN_DURGUN_ACI'dan genişse (ya da ilk karede) boş aralık (-1): kısa yol denenmez
func _yen_durgun(ys: Dictionary, dt: float) -> Vector2i:
	if bool(ys["ilk"]) or _o44_yendurgun0:
		return Vector2i(-1, -1)
	var phi: float = ys["phi"]
	var v: float = ys["v"]
	var yeni := clampf((phi + (v + YEN_OMEGA * phi) * dt) * exp(-YEN_OMEGA * dt), -YEN_ACI_EN, YEN_ACI_EN)
	var n := roundi(2.0 * YEN_ACI_EN / YEN_ADIM) + 1
	var ih := clampi(roundi(YEN_ACI_EN / YEN_ADIM), 0, n - 1)
	var i0 := clampi(roundi((phi + YEN_ACI_EN) / YEN_ADIM), 0, n - 1)
	var i1 := clampi(roundi((yeni + YEN_ACI_EN) / YEN_ADIM), 0, n - 1)
	var a := Vector2i(mini(ih, mini(i0, i1)), maxi(ih, maxi(i0, i1)))
	if maxf(absf(phi), absf(yeni)) > YEN_DURGUN_ACI:
		return Vector2i(-1, -1)
	return a


## Tam hesap (rk: örnek küresi yarıçapı; ml: evre dışı kemiklerin bu karedeki deri matrisleri)
func _yen_yasak_tam(ys: Dictionary, Bo: Basis, o: Vector3, orn: Array[Vector3], rk: float, ml: Array[Transform3D],
		sy := 1.0, sr := 1.0) -> PackedByteArray:
	var n := roundi(2.0 * YEN_ACI_EN / YEN_ADIM) + 1
	var yasak := PackedByteArray()
	yasak.resize(n)
	var wts: PackedFloat32Array = ys["wt"]
	var ts: PackedFloat32Array = ys["t"]
	var rs: PackedFloat32Array = ys["r"]
	var ths: PackedFloat32Array = ys["th"]
	var wys: PackedFloat32Array = ys["wy"]
	var ks: PackedFloat32Array = ys["k"]
	var pis: PackedInt32Array = ys["pi"]
	var rmax: float = ys["rmax"]
	var yakin: Array[Vector3] = []
	var pay := rk + YEN_KAYMA_EN
	for b in orn:
		if Vector2(b.x, b.z).length() <= rmax + pay and b.y >= wts[0] - pay and b.y <= wts[wts.size() - 1] + pay:
			yakin.append(b)
	if yakin.is_empty():
		return yasak
	var pv: PackedVector3Array = ys["pv"]
	var pbf: PackedInt32Array = ys["pbf"]
	var pwf: PackedFloat32Array = ys["pwf"]
	var adim: int = ys["padim"]
	var wrs: PackedFloat32Array = ys["wr"]
	var BoT := Bo.transposed()
	var cp := PackedVector3Array()
	# Aynı karenin düzey çizelgeleri (TOPLAMA) evre dışı payı bir kez hesaplar (girdi dizisi aynı nesne)
	if is_same(ys.get("_cp_orn"), orn):
		cp = ys["_cp"]
	else:
		cp.resize(pv.size())
		for j in pv.size():
			var c := Vector3.ZERO
			var top := 0.0
			for e in adim:
				var l := pbf[j * adim + e]
				if l < 0:
					break
				c += (ml[l] * pv[j]) * pwf[j * adim + e]
				top += pwf[j * adim + e]
			cp[j] = BoT * (c - o * top)
		ys["_cp_orn"] = orn
		ys["_cp"] = cp
	# Izgara (yükseklik × eksenden uzaklık; hücre rk·(1 + YEN_IZ_PAY)): köşe i, H_i = wy·t + cp.y satırında ve
	# [wy·r − |cp_xz|, wy·r + |cp_xz|] aralığının sütunlarında durur. Aralık üreten çift için |H_i − b.y| < rk ve
	# | |b_xz − cp_xz| − wy·r | < rk gerekir (aşağıdaki c < 1 koşulunun gereği): örnek yalnız kendi hücresinin ±1 komşularına
	# bakar. Yasak çizelgesi eskisiyle aynı; yalnız boşa yineleme gider
	var nv := wts.size()
	var hc := 1.0 / (rk * (1.0 + YEN_IZ_PAY))
	var ent := PackedInt64Array()
	# Köşe yüksekliği H_i = wy·t + cp.y (= aşağıdaki dy'nin köşe yanı): sorguda önce |H_i − b.y| < rk sınanır (ucuz), ızgaraya
	# yalnız yakın örneklerin yükseklik aralığına (± rk) düşen köşeler girer (onarım 2, başarım; çizelge aynı)
	var hs := PackedFloat32Array()
	hs.resize(nv)
	var bya := INF
	var byb := -INF
	for b in yakin:
		bya = minf(bya, b.y)
		byb = maxf(byb, b.y)
	var y0k := (1.0 - sy) * YEN_BICIM.z
	for i in nv:
		var h := wts[i] if sy == 1.0 else sy * wts[i] + y0k * wys[i]
		var s := 0.0
		if pis[i] >= 0:
			var c := cp[pis[i]]
			h += c.y
			s = Vector2(c.x, c.z).length()
		hs[i] = h
		if h <= bya - rk or h >= byb + rk:
			continue
		var sat := (floori(h * hc) + YEN_IZ_OF) * YEN_IZ_EN + YEN_IZ_OF
		for col in range(floori((sr * wrs[i] - s) * hc), floori((sr * wrs[i] + s) * hc) + 1):
			ent.append((sat + col) * YEN_IZ_K + i)
	ent.sort()
	var damga := PackedInt32Array()
	damga.resize(nv)
	damga.fill(-1)
	var fk := PackedInt32Array()
	fk.resize(n + 1)
	for bi in yakin.size():
		var b := yakin[bi]
		var c0 := floori(Vector2(b.x, b.z).length() * hc) + YEN_IZ_OF
		var r0 := floori(b.y * hc) + YEN_IZ_OF
		for sat in range(r0 - 1, r0 + 2):
			var k := ent.bsearch((sat * YEN_IZ_EN + c0 - 1) * YEN_IZ_K)
			var son := (sat * YEN_IZ_EN + c0 + 2) * YEN_IZ_K
			while k < ent.size() and ent[k] < son:
				var i := ent[k] % YEN_IZ_K
				k += 1
				var dy := hs[i] - b.y
				if absf(dy) >= rk or damga[i] == bi:
					continue
				damga[i] = bi
				var w := wys[i]
				var d := b
				if pis[i] >= 0:
					d = b - cp[pis[i]]
				var wr := sr * w * rs[i]
				var rd := Vector2(d.x, d.z).length()
				var c := (dy * dy + wr * wr + rd * rd - rk * rk) / maxf(2.0 * wr * rd, 1e-9)
				if c < 1.0 and c > -1.0:
					var a := acos(c)
					var o2 := atan2(d.x, d.z) - ths[i]
					var kk := ks[i]
					# Fark dizisine (n + 1; çizelge sonda önek toplamıyla) aralık başına sabit iş: üç sarmal kopya, yalnız
					# çizelgeye değenler. Satır içi (onarım 2, başarım): işlev çağrısıyla kare başına ~550 çağrıydı; çizelge aynı
					for m in 3:
						var oo := o2 + TAU * float(m - 1)
						var lo := (oo - a) * kk
						var hi := (oo + a) * kk
						if hi < -YEN_ACI_EN - YEN_ADIM or lo > YEN_ACI_EN + YEN_ADIM:
							continue
						var j0 := maxi(ceili((lo + YEN_ACI_EN) / YEN_ADIM - 0.5), 0)
						var j1 := mini(floori((hi + YEN_ACI_EN) / YEN_ADIM + 0.5), n - 1)
						if j1 >= j0:
							fk[j0] += 1
							fk[j1 + 1] -= 1
	var acik := 0
	for j in n:
		acik += fk[j]
		if acik > 0:
			yasak[j] = 1
	return yasak


## Yay adımı + yasak açılar: önceki açı serbestse yay yasak bölgenin sınırında durur (hız 0). Kutu önceki açının üstüne
## geldiyse bloğun bir ucuna geçer (_yen_kacis: SÜREKLİ KAÇIŞ). Hepsi yasaksa açı kalır.
## GDERI_YENKACIS0=1: onarım 1'in kaçışı (iki uçtan _yen_kacis_bedel'i küçük olan + takılınca YEN_TUZAK_SN sonra bölgenin
## hedef yanına ışınlama).
func _yen_adim(ys: Dictionary, hedef: float, dt: float, yasak: PackedByteArray) -> void:
	var phi: float = ys["phi"]
	var v: float = ys["v"]
	var yeni := hedef
	if bool(ys["ilk"]):
		phi = hedef
		v = 0.0
		ys["ilk"] = false
	else:
		var x := phi - hedef
		var e := exp(-YEN_OMEGA * dt)
		var c := v + YEN_OMEGA * x
		yeni = hedef + (x + c * dt) * e
		v = (v - YEN_OMEGA * c * dt) * e
		# Hız sınırı (YEN_HIZ_EN): sınırlı adımın ucu yay adımıyla φ arasında, _yen_durgun aralığı onu kapsar
		if not YEN_HIZ0 and absf(yeni - phi) > YEN_HIZ_EN * dt:
			var sy := signf(yeni - phi)
			yeni = phi + sy * YEN_HIZ_EN * dt
			v = sy * YEN_HIZ_EN
	yeni = clampf(yeni, -YEN_ACI_EN, YEN_ACI_EN)
	var n := yasak.size()
	var tuzak := 0.0
	if yasak.count(1) > 0:
		var i0 := clampi(roundi((phi + YEN_ACI_EN) / YEN_ADIM), 0, n - 1)
		var ih := clampi(roundi((hedef + YEN_ACI_EN) / YEN_ADIM), 0, n - 1)
		if yasak[i0] == 1:
			var j := -1
			if YEN_KACIS0:
				var ja := i0
				while ja >= 0 and yasak[ja] == 1:
					ja -= 1
				var jb := i0
				while jb < n and yasak[jb] == 1:
					jb += 1
				var ma := _yen_kacis_bedel(ys, i0, ja, ih) if ja >= 0 else INF
				var mb := _yen_kacis_bedel(ys, i0, jb, ih) if jb < n else INF
				if ja >= 0 and (ma < mb or (ma == mb and ih < i0)):
					j = ja
				elif jb < n:
					j = jb
			else:
				j = _yen_kacis(ys, i0, yasak)
			yeni = -YEN_ACI_EN + j * YEN_ADIM if j >= 0 else phi
			v = 0.0
		else:
			var i1 := clampi(roundi((yeni + YEN_ACI_EN) / YEN_ADIM), 0, n - 1)
			var i := i0
			var adim := signi(i1 - i0)
			while i != i1 and yasak[i + adim] == 0:
				i += adim
			if i != i1:
				yeni = -YEN_ACI_EN + i * YEN_ADIM
				v = 0.0
		# Takılı (hedef serbest, arası kapalı): süre itişlerle sıfırlanmaz; dolunca bölgenin hedef yanındaki ilk serbest açıya
		var iy := clampi(roundi((yeni + YEN_ACI_EN) / YEN_ADIM), 0, n - 1)
		if YEN_KACIS0 and yasak[ih] == 0 and yasak[iy] == 0 and iy != ih and yasak.slice(mini(iy, ih), maxi(iy, ih) + 1).count(1) > 0:
			tuzak = float(ys.get("tuzak", 0.0)) + dt
			if tuzak >= YEN_TUZAK_SN:
				var yon := 1 if ih > iy else -1
				var j := iy
				while yasak[j] == 0:
					j += yon
				while yasak[j] == 1:
					j += yon
				yeni = -YEN_ACI_EN + j * YEN_ADIM
				v = 0.0
				tuzak = 0.0
	ys["tuzak"] = tuzak
	ys["oynak"] = absf(yeni - phi) > 1e-5 or absf(v) > 1e-4 or tuzak > 0.0
	ys["phi"] = yeni
	ys["v"] = v
	# Temas: yeni açının bir yanında (YEN_TEMAS_HUCRE hücre içinde) yasak hücre varsa o yan (-1 alt, +1 üst); iki yanda ya da
	# hiçbirinde yoksa 0 (_yen_kacis bir sonraki karede itişin yönünü buradan bilir)
	# Çizelge durgun kanıttan geldiyse (boş; yalnız kanıt aralığı biliniyor) temas ertelenir: kaçış gerekirse _yen_kacis
	# kanıt karesinin girdileriyle tam çizelgeyi o zaman hesaplar (seyrek; her karede kanıt aralığını genişletmek kanıtı
	# başarısız kılıp tam çizelgeyi 0,72'den 1,23 kare başına çıkarıyordu)
	ys["temas_g"] = ys.get("_kanit")
	ys["temas"] = _yen_temas(yasak, yeni) if ys["temas_g"] == null else 0


static func _yen_temas(yasak: PackedByteArray, aci: float) -> int:
	var n := yasak.size()
	if n == 0 or yasak.count(1) == 0:
		return 0
	var iy := clampi(roundi((aci + YEN_ACI_EN) / YEN_ADIM), 0, n - 1)
	var alt := false
	var ust := false
	for q in range(1, YEN_TEMAS_HUCRE + 1):
		alt = alt or (iy - q >= 0 and yasak[iy - q] == 1)
		ust = ust or (iy + q < n and yasak[iy + q] == 1)
	return -1 if alt and not ust else (1 if ust and not alt else 0)


## SÜREKLİ KAÇIŞ (onarım 2): kutu çanın açısını örttüğünde (φ'nin hücresi yasak) çan bloğun bir ucuna geçer.
## Çürütücü tv2: onarım 1'in bedeli (yol |i0−j| + |j−hedef| + yerçekimi) j hedefle φ arasındayken her j için |i0−hedef|'e
## eşitti; kutunun öbür yanındaki uzak uç (58° öte) 2° ötedeki yakın uçla berabere kalıyor, seçimi yerçekimi yapıyordu: el
## kutunun üstündeyken (konuşma jesti 0) çan tek karede kutunun İÇİNDEN 50-58° ışınlanıp nefesle geri dönüyordu (60 fps
## stüdyo jest0_0 k26 137,5 -> 79,5, k64 97,5 -> 153,5; jest0_2 k25, k45; 10a koşu 2 konus2 #4 -> #5 +57°).
## Kural: (1) çan önceki karede bir bloğun kenarındaysa (ys.temas) kutu onu itiyor demektir: itiş yönündeki uç, öbür uç
## YEN_TEMAS_CEZA hücre cezalı (blok iki yandan büyüse de yakın uç kazanır); (2) temas yoksa (blok çanın üstünde yeni
## belirdi: düşük kare hızında tek karede) bedel = uzaklık + YEN_YERCEKIM·(1 − s): iki uç yakın uzaklıktaysa aşağı sarkan
## yan (10a 7,5 fps k218: -110..112 bloğunda -112 (s −0,98, çan dimdik yukarı) ile +114 (s +0,80) arasında yalnız uzaklık
## 1 hücreyle yukarıyı seçiyordu); (3) genişliği YEN_CEP hücreden dar serbest cebe kaçılmaz (kapanınca çan yine bloğun
## içinde kalıp uzak uca geçmek zorunda kalıyordu: 60 fps jest0_0 k25-k26 1 hücrelik cep 80°).
## Takılmada ışınlama (YEN_TUZAK_SN) yok: o da kutunun içinden geçişti; çan kutu çekilene dek bloğun kenarında durur.
## Çevrimdışı benzetim (w19/t arac4/pol_sim.py; tam çizelge izi GDERI_YENDURGUN0=1; GECIS = önceki ve şimdiki çizelgede
## ikisinde de yasak hücrelerin üstünden geçen kare): stüdyo 60 fps jest 0,3,0 GECIS 4 -> 0 (en büyük |Δφ| 58° -> 14°,
## kutunun itişi); 15 fps jest 0-4,0,3 4 -> 2; 10a oyun içi (7,5 fps, 647 güncelleme) 15 -> 3; tepki 1 -> 1; yürüme 0.
## Kalanlar SIKIŞMA: iki yasak bloğun arasındaki cep kapanıyor, iki uç da uzak; katı koni için sürekli çıkış yok
func _yen_kacis(ys: Dictionary, i0: int, yasak: PackedByteArray) -> int:
	var ka := _yen_kenar(yasak, i0, -1, YEN_CEP)
	var kb := _yen_kenar(yasak, i0, 1, YEN_CEP)
	if ka < 0 and kb < 0:
		ka = _yen_kenar(yasak, i0, -1, 1)
		kb = _yen_kenar(yasak, i0, 1, 1)
	var tm := int(ys.get("temas", 0))
	if ys.get("temas_g") != null:
		var g: Array = ys["temas_g"]
		tm = _yen_temas(_yen_yasak_tam(ys, g[0], g[1], g[2], g[3], g[4]), -YEN_ACI_EN + i0 * YEN_ADIM)
	var ba := INF
	var bb := INF
	if tm != 0:
		if ka >= 0:
			ba = float(i0 - ka + (YEN_TEMAS_CEZA if tm == -1 else 0))
		if kb >= 0:
			bb = float(kb - i0 + (YEN_TEMAS_CEZA if tm == 1 else 0))
	else:
		if ka >= 0:
			ba = _yen_kacis_bedel(ys, i0, ka, ka)
		if kb >= 0:
			bb = _yen_kacis_bedel(ys, i0, kb, kb)
	if kb < 0:
		return ka
	if ka >= 0 and ba < bb:
		return ka
	return kb


## i0'dan yon yönünde, ardından en az cep hücre serbest (ya da çizelge sonuna dek serbest) gelen ilk serbest hücre; yoksa -1
func _yen_kenar(yasak: PackedByteArray, i0: int, yon: int, cep: int) -> int:
	var n := yasak.size()
	var j := i0
	while j >= 0 and j < n:
		if yasak[j] == 1:
			j += yon
			continue
		var q := j
		var w := 0
		while q >= 0 and q < n and yasak[q] == 0 and w < cep:
			q += yon
			w += 1
		if w >= cep or q < 0 or q >= n:
			return j
		j = q
	return -1


## Kaçış bedeli (rad): i0'dan j'ye ve j'den ih'ye yol + YEN_YERCEKIM·(1 − s_j); s_j çanın j açısında ne kadar aşağı
## sarktığı (ortalama radyal kaymanın yerçekimine izdüşümü / boyu). _yen_kacis ih = j ile çağırır (yalnız uzaklık)
func _yen_kacis_bedel(ys: Dictionary, i0: int, j: int, ih: int) -> float:
	var m: Vector3 = ys.get("m", Vector3.ZERO)
	var sj := 0.0
	if m.length() > 1e-6 and ys.has("asagi"):
		sj = (Basis(Vector3.UP, -YEN_ACI_EN + j * YEN_ADIM) * m).dot(ys["asagi"]) / m.length()
	return float(absi(i0 - j) + absi(j - ih)) * YEN_ADIM + YEN_YERCEKIM * (1.0 - sj)


## TOPLAMA politikası (onarım 3-5; GDERI_YENTOPLA0=1 ile _yen_adim). Çürütücü tv3: itiş/kaçış çanı tek karede 60-118°
## öbür uca, kutunun içinden ışınlıyordu (60 fps jest0_5 k21, tepki surprise k46, facepalm k68; 15 fps cep kapanması).
## Biçim (toplama, s < 1) YALNIZ açık çanın yolu kutunun içinden geçecekse (GECIS: hücre bu düzeyde şimdi VE önceki karede
## yasak) değişir. Kural:
## (1) φ'nin hücresi s_up'ta (açılma adımı sonrası açıklık) serbestse eski yay adımı (yasak hücrede durur), s = s_up.
## (2) Değilse hedef uç j eski kaçış kuralıyla (_yen_kacis: temas yönü, dar cep, yerçekimi) s_up maskesinde. İTİŞ: yol
##     hücrelerinin her biri s_up'ta şimdi ya da önceki karede serbestse (süpürülmüş yol: kutu bu karede geldi) çan j'ye
##     gider; pencere yok (onarım 5: 2700°/sn penceresi yürüyüşte yetmiyordu, kutunun yasak bloğu kare başına >22 hücre
##     kayıyor). (3) Yoksa öbür yanın kenarı aynı koşulla, (4) yoksa j yolunda geçilen en uzak serbest hücre (cep).
## (5) TÜNEL (onarım 5): j'ye yolun tümü bir alt düzeyde serbest (şimdi ya da önceki karede) ise en sığ böyle düzeyde
##     pencere R (YEN_ITIS_HIZ·dt) içinde j'ye doğru. Kutu açı sınırına dayanınca (yasak blok 0. hücreden) çan toplanmış
##     kalıp sınırda bekliyordu (15 fps ara_arms_cross sonrası shrug/wave/facepalm 71 kare, φ −100°, yen yana fırlamış).
## (6) TOPLAMA (onarım 3): alt düzeylerde yol hücreleri o düzeyde serbest olmak koşuluyla pencere ve hedef içinde en uzak
##     hücre; adım yoksa yerinde kalmak o düzeyde serbestse kalır.
## (7) Hiçbir düzeyde olmuyorsa en derin düzeyde pencere dışı TEMAS İTİŞİ: hedef yönünde (yoksa ters) yalnız süpürülmüş
##     yoldan ilk serbest hücre; o da yoksa yerinde kalır (İÇERDE: kutudan geçerek ışınlanmaktansa en toplu biçimde değer).
## Çevrimdışı benzetim (t4 arac/sim5.py u3 = bu kural; stüdyo dökümü, tam çizelge her karede): s<1 kare (L) 60 fps
## hepsi 109 -> 50 (yürüme 30 -> 0, cheer 29 -> 3, surprise 0; kalanlar eski yolun GECIS yaptığı jest1_1/jest3_6/
## arms_cross/shrug/point olaylarından), 15 fps 89 -> 17 (wave 28 -> 0, facepalm 25 -> 0), 60 fps surprise 20 -> 0;
## GECIS 0, en büyük |Δφ| 73,6° (60 fps; eski yolun serbest itişleri 71,4°), 116,5° (15 fps; eski 116,5°)
## TUZAK GEÇİŞİ (onarım 6, _yen_tg; YEN_TG_*): (1) başarısızken çan toplu ise ya da açık çanda (2)-(4) başarısızsa ve en
## derin düzeyde s=1'de serbest hiçbir hücreye süpürülmüş yol yoksa: toplan, en derin biçimde ≤2 karede geç, hızlı açıl
## (t4 arac/sim6.py v0; 60 fps shrug s<1 26 -> 7 kare, 15 fps arms_cross çıkışı yana açık ~1,5 sn -> 3 kare; öbür klipler aynı)
func _yen_adim_t(ys: Dictionary, dt: float, y1: PackedByteArray) -> void:
	ys["_lvt"] = {}
	ys["_lvt_on"] = {}
	var n := y1.size()
	var phi: float = ys["phi"]
	var v: float = ys["v"]
	var s: float = ys.get("s", 1.0)
	if bool(ys["ilk"]):
		# Onarım 4: ilk karede çan en yakın serbest açıda, açık (toplanmış başlamaz)
		var ia := _yen_kenar(y1, roundi(YEN_ACI_EN / YEN_ADIM), -1, 1)
		var ib := _yen_kenar(y1, roundi(YEN_ACI_EN / YEN_ADIM), 1, 1)
		var i00 := roundi(YEN_ACI_EN / YEN_ADIM)
		var ii := ia if ib < 0 or (ia >= 0 and i00 - ia <= ib - i00) else ib
		ys["ilk"] = false
		ys["phi"] = -YEN_ACI_EN + ii * YEN_ADIM if ii >= 0 and not YEN_TOPLA0 else 0.0
		ys["v"] = 0.0
		ys["s"] = 1.0
		ys["tuzak"] = 0.0
		ys["oynak"] = false
		ys["tg_yon"] = 0
		ys["tg_ac"] = false
		ys["temas_g"] = ys.get("_kanit")
		ys["temas"] = _yen_temas(y1, float(ys["phi"])) if ys["temas_g"] == null else 0
		return
	var e := exp(-YEN_OMEGA * dt)
	var c0 := v + YEN_OMEGA * phi
	var yeni := (phi + c0 * dt) * e
	v = (v - YEN_OMEGA * c0 * dt) * e
	if not YEN_HIZ0 and absf(yeni - phi) > YEN_HIZ_EN * dt:
		var sg := signf(yeni - phi)
		yeni = phi + sg * YEN_HIZ_EN * dt
		v = sg * YEN_HIZ_EN
	yeni = clampf(yeni, -YEN_ACI_EN, YEN_ACI_EN)
	var tg_ac: bool = ys.get("tg_ac", false) and not YEN_TG0
	var s_up := minf(1.0, s + (YEN_TG_ACILMA if tg_ac else YEN_ACILMA) * dt)
	var i0 := clampi(roundi((phi + YEN_ACI_EN) / YEN_ADIM), 0, n - 1)
	ys["tg_ac"] = false
	var serbest := _yen_serbest(ys, i0, s_up, y1)
	if not YEN_TG0 and (int(ys.get("tg_yon", 0)) != 0 or (not serbest and s < 1.0)) and _yen_tg(ys, dt, y1, i0, phi, s):
		return
	ys["tg_yon"] = 0
	if serbest:
		var i1 := clampi(roundi((yeni + YEN_ACI_EN) / YEN_ADIM), 0, n - 1)
		var i := i0
		var ad := signi(i1 - i0)
		while i != i1 and _yen_serbest(ys, i + ad, s_up, y1):
			i += ad
		if i != i1:
			yeni = -YEN_ACI_EN + i * YEN_ADIM
			v = 0.0
		_yen_sonuc(ys, phi, yeni, v, s_up, y1, true)
		ys["tg_ac"] = tg_ac and s_up < 1.0
		return
	var M := y1 if s_up >= 1.0 else _yen_maske(ys, s_up, y1)
	var j := _yen_kacis(ys, i0, M)
	if j < 0:
		j = i0
	var yon := 1 if j > i0 else -1
	# (2) İTİŞ: süpürülmüş yoldan j'ye
	var yol := _yen_supur(ys, i0, j, s_up, y1)
	if yol.x == 1 and j != i0:
		_yen_sonuc(ys, phi, -YEN_ACI_EN + j * YEN_ADIM, 0.0, s_up, y1, true)
		return
	# (3) Öbür yanın kenarı
	var j2 := _yen_kenar(M, i0, -yon, YEN_CEP)
	if j2 < 0:
		j2 = _yen_kenar(M, i0, -yon, 1)
	if j2 >= 0 and _yen_supur(ys, i0, j2, s_up, y1).x == 1:
		_yen_sonuc(ys, phi, -YEN_ACI_EN + j2 * YEN_ADIM, 0.0, s_up, y1, true)
		return
	# (4) Cep
	if yol.y >= 0:
		_yen_sonuc(ys, phi, -YEN_ACI_EN + yol.y * YEN_ADIM, 0.0, s_up, y1, true)
		return
	# Tuzak geçişi (açık çan; toplu çan yukarıda denetlendi)
	if not YEN_TG0 and s >= 1.0 and _yen_tg(ys, dt, y1, i0, phi, s):
		return
	var R := maxi(1, floori(YEN_ITIS_HIZ * dt / YEN_ADIM + 1e-6))
	var duzey: Array[float] = []
	for l: float in YEN_DUZEY:
		if l < s_up - 1e-6:
			duzey.append(l)
	# (5) TÜNEL
	for sc: float in duzey:
		if _yen_supur(ys, i0, j, sc, y1).x == 1 and _yen_serbest(ys, j, sc, y1):
			var c := i0 + yon * mini(R, absi(j - i0))
			while c != i0 and not _yen_serbest(ys, c, sc, y1):
				c -= yon
			if c != i0:
				_yen_sonuc(ys, phi, -YEN_ACI_EN + c * YEN_ADIM, 0.0, sc, y1, true)
				return
			break
	# (6) TOPLAMA
	for sc: float in duzey:
		var best := -1
		var c := i0
		while true:
			c += yon
			if c < 0 or c >= n or absi(c - i0) > R or (c - j) * yon > 0 or not _yen_serbest(ys, c, sc, y1):
				break
			best = c
		if best >= 0:
			_yen_sonuc(ys, phi, -YEN_ACI_EN + best * YEN_ADIM, 0.0, sc, y1, true)
			return
		if _yen_serbest(ys, i0, sc, y1):
			_yen_sonuc(ys, phi, phi, 0.0, sc, y1, false)
			return
	# (7) En derin düzeyde temas itişi (pencere dışı; yalnız süpürülmüş yol), yoksa İÇERDE
	var sd: float = duzey[duzey.size() - 1] if not duzey.is_empty() else s_up
	for yy: int in [yon, -yon]:
		var c := i0
		while true:
			c += yy
			if c < 0 or c >= n or (yy == yon and (c - j) * yon > 0):
				break
			if _yen_serbest(ys, c, sd, y1):
				_yen_sonuc(ys, phi, -YEN_ACI_EN + c * YEN_ADIM, 0.0, sd, y1, true)
				return
			if not _yen_serbest_on(ys, c, sd, y1):
				break
	_yen_sonuc(ys, phi, phi, 0.0, sd, y1, false)


## TUZAK GEÇİŞİ adımı (YEN_TG_*): tuzaksa toplanma, geçiş ya da geçişin sürmesi yapılıp true; değilse false (kural sürer)
func _yen_tg(ys: Dictionary, dt: float, y1: PackedByteArray, i0: int, phi: float, s: float) -> bool:
	var n := y1.size()
	var sd: float = YEN_DUZEY[YEN_DUZEY.size() - 1]
	var tg_yon: int = ys.get("tg_yon", 0)
	# Erişim: en derinde i0'dan iki yana, s=1'de ve en derinde serbest ilk hücreye kadar süpürülmüş yol var mı
	var xc: Array[int] = [-1, -1]
	for q in 2:
		var yy := -1 if q == 0 else 1
		var c := i0
		var yol := true
		while true:
			c += yy
			if c < 0 or c >= n:
				break
			if y1[c] == 0 and _yen_serbest(ys, c, sd, y1):
				if yol:
					return false
				xc[q] = c
				break
			if yol and not _yen_serbest(ys, c, sd, y1) and not _yen_serbest_on(ys, c, sd, y1):
				yol = false
	# Tuzak: hedef (o yanda bütün düzeylerde serbest ilk hücre; yoksa ilk aday), yön bedeli
	var hc := -1
	var hy := 0
	var eb := INF
	for q in 2:
		if xc[q] < 0:
			continue
		var yy := -1 if q == 0 else 1
		var h := xc[q]
		var c := h
		while c >= 0 and c < n and y1[c] == 0:
			var tum := true
			for l: float in YEN_DUZEY:
				if not _yen_serbest(ys, c, l, y1):
					tum = false
					break
			if tum:
				h = c
				break
			c += yy
		var b := _yen_kacis_bedel(ys, i0, h, h) + (0.0 if tg_yon == 0 or tg_yon == yy else 100.0)
		if b < eb:
			eb = b
			hc = h
			hy = yy
	if hc < 0:
		return false
	if s > sd + 1e-6:
		# Toplanma: s en çok YEN_TG_KAPANMA·dt azalır; hücre bu biçimde yasaksa pencere içinde en yakın serbest hücre
		var sn := maxf(sd, s - YEN_TG_KAPANMA * dt)
		var c := i0
		if not _yen_serbest(ys, c, sn, y1):
			var R := maxi(1, floori(YEN_ITIS_HIZ * dt / YEN_ADIM + 1e-6))
			for q in range(1, R + 1):
				if i0 + hy * q >= 0 and i0 + hy * q < n and _yen_serbest(ys, i0 + hy * q, sn, y1):
					c = i0 + hy * q
					break
				if i0 - hy * q >= 0 and i0 - hy * q < n and _yen_serbest(ys, i0 - hy * q, sn, y1):
					c = i0 - hy * q
					break
		_yen_sonuc(ys, phi, -YEN_ACI_EN + c * YEN_ADIM, 0.0, sn, y1, false)
		ys["tg_yon"] = 0
		ys["tg_ac"] = true
		return true
	# Geçiş: en derin biçimde, en çok iki karede
	var Rx := maxi(1, floori(YEN_TG_GECIS * dt / YEN_ADIM + 1e-6))
	var d := absi(hc - i0)
	var cx := hc if d <= Rx else i0 + hy * ceili(d / 2.0)
	_yen_sonuc(ys, phi, -YEN_ACI_EN + cx * YEN_ADIM, 0.0, sd, y1, false)
	ys["tg_yon"] = 0 if cx == hc else hy
	ys["tg_ac"] = cx == hc
	return true


## i0'dan hj'ye süpürülmüş yol (her hücre sc'de şimdi ya da önceki karede serbest; ikisinde yasak = kutunun içinden geçiş):
## x = 1 vardıysa, y = yolda geçilen en uzak şimdi serbest hücre (yoksa −1)
func _yen_supur(ys: Dictionary, i0: int, hj: int, sc: float, y1: PackedByteArray) -> Vector2i:
	var yy := signi(hj - i0)
	var c := i0
	var son := -1
	while c != hj:
		c += yy
		if _yen_serbest(ys, c, sc, y1):
			son = c
		elif not _yen_serbest_on(ys, c, sc, y1):
			return Vector2i(0, son)
	return Vector2i(1, son)


## _yen_adim_t'nin sonucu: durum ve temas (tm: yeni açının s maskesinde temas yanı; değilse 0)
func _yen_sonuc(ys: Dictionary, phi: float, yeni: float, v: float, sn: float, y1: PackedByteArray, tm: bool) -> void:
	ys["tuzak"] = 0.0
	ys["oynak"] = absf(yeni - phi) > 1e-5 or absf(v) > 1e-4 or sn < 1.0
	ys["phi"] = yeni
	ys["v"] = v
	ys["s"] = sn
	ys["temas_g"] = ys.get("_kanit") if sn >= 1.0 else null
	if not tm:
		ys["temas"] = 0
	elif ys["temas_g"] == null:
		ys["temas"] = _yen_temas(y1 if sn >= 1.0 else _yen_maske(ys, sn, y1), yeni)
	else:
		ys["temas"] = 0


## Açıklık s'nin biçimi: (sy eksen boyu, sr radyal) ölçeği
static func _yen_bicim(s: float) -> Vector2:
	if s >= 0.0:
		return Vector2(lerpf(YEN_BICIM.x, 1.0, s), lerpf(YEN_BICIM.y, 1.0, s))
	if s >= -1.0:
		return Vector2(YEN_BICIM.x, YEN_BICIM.y).lerp(YEN_BICIM_EN, -s)
	return YEN_BICIM_EN.lerp(YEN_BICIM_SIKI, minf(-s - 1.0, 1.0))


## Açıklık s'yi çevreleyen iki düzeyin (YEN_DUZEY) ikisinde de c hücresi serbest mi
func _yen_serbest(ys: Dictionary, c: int, s: float, y1: PackedByteArray) -> bool:
	if s >= 1.0:
		return y1[c] == 0
	var hi := 1.0
	var lo: float = YEN_DUZEY[YEN_DUZEY.size() - 1]
	for l: float in YEN_DUZEY:
		if l >= s - 1e-6:
			hi = l
		if l <= s + 1e-6 and l > lo:
			lo = l
	if _yen_duzey(ys, hi, y1)[c] == 1:
		return false
	return lo == hi or _yen_duzey(ys, lo, y1)[c] == 0


## s'de yasak hücreler (iki komşu düzeyin birleşimi)
func _yen_maske(ys: Dictionary, s: float, y1: PackedByteArray) -> PackedByteArray:
	var m := PackedByteArray()
	m.resize(y1.size())
	for c in y1.size():
		m[c] = 0 if _yen_serbest(ys, c, s, y1) else 1
	return m


## Düzey l'nin çizelgesi (karede bir kez; girdiler _yen_yasak'ın sakladığı ys._g; kutu uzaksa boş)
func _yen_duzey(ys: Dictionary, l: float, y1: PackedByteArray) -> PackedByteArray:
	if l >= 1.0:
		return y1
	var lvt: Dictionary = ys["_lvt"]
	if lvt.has(l):
		return lvt[l]
	var g = ys.get("_g")
	var t := _yen_bos()
	if g != null:
		var b2 := _yen_bicim(l)
		t = _yen_yasak_tam(ys, g[0], g[1], g[2], g[3], g[4], b2.x, b2.y)
	lvt[l] = t
	return t


## Önceki karede c hücresi s açıklığında serbest miydi (süpürülmüş yol; düzey çizelgeleri önceki karenin girdileriyle)
func _yen_serbest_on(ys: Dictionary, c: int, s: float, y1: PackedByteArray) -> bool:
	if s >= 1.0:
		return _yen_y1_on(ys, y1)[c] == 0
	var hi := 1.0
	var lo: float = YEN_DUZEY[YEN_DUZEY.size() - 1]
	for l: float in YEN_DUZEY:
		if l >= s - 1e-6:
			hi = l
		if l <= s + 1e-6 and l > lo:
			lo = l
	for l: float in ([hi] if lo == hi else [hi, lo]):
		var t: PackedByteArray
		if l >= 1.0:
			t = _yen_y1_on(ys, y1)
		else:
			var lvt: Dictionary = ys["_lvt_on"]
			if not lvt.has(l):
				var g = ys.get("_g_on")
				var b2 := _yen_bicim(l)
				lvt[l] = _yen_bos() if g == null else _yen_yasak_tam(ys, g[0], g[1], g[2], g[3], g[4], b2.x, b2.y)
			t = lvt[l]
		if t[c] == 1:
			return false
	return true


## Önceki karenin s=1 çizelgesi (kanıt karesiyse o karenin girdileriyle şimdi hesaplanır; ilk karede bu karenin)
func _yen_y1_on(ys: Dictionary, y1: PackedByteArray) -> PackedByteArray:
	var y = ys.get("_y1_on")
	if y != null:
		return y
	var g = ys.get("_g_on")
	if g == null:
		return y1
	var t := _yen_yasak_tam(ys, g[0], g[1], g[2], g[3], g[4])
	ys["_y1_on"] = t
	return t


## Yen yayı oturmadıysa (açı bu karede değişti, hız var ya da takılma süresi işliyor) katman 2'nin "pivotlar kıpırdamadı"
## atlaması çanı yolda dondurur: tepki stüdyosu arms_cross'ta duruş sabitken L çanı +52°'de kalıyordu (hedef 0 serbest,
## güncelleme 33 kare hiç çağrılmadı)
func _yen_oynak() -> bool:
	for ys: Dictionary in _yen:
		if bool(ys.get("oynak", false)):
			return true
	return false


## Atlanan karede (katman 2'nin kemikleri zaten doğru) yalnız yen kemikleri ilerler. Atlamayı bütünüyle kaldırmak katman 2'yi
## (süzgeçleriyle) fazladan karelerde koşuyordu: okumada R bileği -27°'den -23°'ye, avuç yüksekliği 16'dan 13'e kayıyordu
## (--fixed-fps 60, GDERI_YENSARK0=1 ile -27; w19/t ok/ff_on, ff_off)
##
## POZ İMZASI (onarım 1): iskelet son yen güncellemesinden beri yen hesabı olmadan değiştiyse de yen bir kez güncellenir.
## Kök: GDeri'nin seyreltmesi (_seyrek) görünürlüğü yarım saniyede bir okur; kişi gizlenince o pencerede _isle animasyonu
## ilerletir ama _son (görünmüyor) aktarımı ve yeni yapmaz, kişi yeniden görününce _seyrek 0 kaldığı sürece (_guncel yok)
## _son hiç çalışmaz: iskelet yensiz ham pozda kalır. 10a'da arşiv gizlenip toplantıda gösterilince (chapter10a
## archive.visible) Theodoros'un ilk iki karesi (aynı yerel poz) L çanı φ = 0'da kutunun içinde: tv1 kutu_olc 8 köşe
## 3,1 cm (w19/t arac2/bk/y10n yuru #00-#01). Bake pozu iskelete yazılıp _guncel kapalı bırakılınca (w19/t ölçüm projesi
## tests/_w19t/yen_tekrar.gd donuk=1; tam çizelge -72..32): eskisi φ 0 yasak hücrede, imzayla 33,5°. yalniz_poz: yalnız
## imza değiştiyse (seyreltilen, görünür karede: _son; ayna yalnız o zaman kaldırılır: _yen_imza_degisti iskelet uzayında)
func _yen_atla(yalniz_poz := false) -> void:
	if _yen.is_empty():
		return
	if not _yen_imza_degisti() and (yalniz_poz or not _yen_oynak()):
		return
	_yen_guncelle()
	if not _bassiz:
		skel.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)


func _yen_imza() -> Array[Transform3D]:
	var a: Array[Transform3D] = []
	for b in _yen_imza_kem:
		a.append(skel.get_bone_global_pose(b))
	return a


func _yen_imza_degisti() -> bool:
	return not YEN_IMZA0 and (not _yen_hazir or _yen_poz_degisti())


func _yen_poz_degisti() -> bool:
	if _yen_imza_son.size() != _yen_imza_kem.size():
		return true
	for i in _yen_imza_kem.size():
		if not skel.get_bone_global_pose(_yen_imza_kem[i]).is_equal_approx(_yen_imza_son[i]):
			return true
	return false


## 0.99.144 BİLEKTE BAŞPARMAK AĞIRLIĞI (inceleme11, konuşma yan kareleri: "manşet elin altında ayrı sarkıyor, bilek kırık"):
## Tripo kurulumunda başparmağın ilk kemiği (Thumb1, tarak kemiği) kökü bileğin ötesinde (Nihat'ta ön kol boyunun %12'si),
## boyu ön kolun %15'i; ama bilek ve manşet köşelerinin %10–40'ı ona bağlı, kökün üç kemik boyu gerisine dek (nihat2,
## asker_yeniceri, fatih: tests/_karakter/bilek_agirlik). Başparmak döndükçe (rahat el, jest, kart ve çimdik tutuşu) bu
## köşeler sürükleniyor, manşet bilekten kopuk bir yaprak gibi sarkıyordu. Başparmak kökünün gerisindeki köşelerin Thumb1
## ağırlığı ebeveyni Hand'e aktarılır (kök çevresinde yumuşak geçiş: kemik boyu biriminde BASPARMAK_KOK); başparmağın
## kendi eti (kökten ileride) değişmez. GDERI_BASPARMAK0=1: eskisi.
const BASPARMAK_KOK := [-0.2, 0.3]


func _basparmak_acik() -> bool:
	return not OS.has_environment("GDERI_BASPARMAK0")


func _basparmak_agirlik(v: PackedVector3Array, bo: PackedInt32Array, we: PackedFloat32Array, bpv: int, bind_of: Dictionary,
		m: Transform3D) -> void:
	for y in ["L_", "R_"]:
		var t1 := skel.find_bone(y + "Thumb1")
		var t2 := skel.find_bone(y + "Thumb2")
		var hb := skel.find_bone(y + "Hand")
		if t1 < 0 or t2 < 0 or hb < 0 or not bind_of.has(t1) or not bind_of.has(hb):
			continue
		var b1: int = bind_of[t1]
		var bh: int = bind_of[hb]
		var a := skel.get_bone_global_rest(t1).origin
		var dt := skel.get_bone_global_rest(t2).origin - a
		var l2 := dt.length_squared()
		if l2 < 1e-12:
			continue
		for k in v.size():
			var j1 := -1
			var jh := -1
			var jz := -1
			for j in bpv:
				var ww := we[k * bpv + j]
				if ww <= 0.0:
					if jz < 0:
						jz = j
					continue
				if bo[k * bpv + j] == b1:
					j1 = j
				elif bo[k * bpv + j] == bh:
					jh = j
			if j1 < 0:
				continue
			var s := (m * v[k] - a).dot(dt) / l2
			var g := 1.0 - smoothstep(float(BASPARMAK_KOK[0]), float(BASPARMAK_KOK[1]), s)
			if g <= 0.0:
				continue
			var w1 := we[k * bpv + j1]
			if jh < 0 and jz < 0:
				# Boş yuva yok: başparmak yuvası bütünüyle ele geçer (yalnız kökün açıkça gerisinde)
				if g >= 0.5:
					bo[k * bpv + j1] = bh
				continue
			var tasi := w1 * g
			we[k * bpv + j1] = w1 - tasi
			if jh >= 0:
				we[k * bpv + jh] += tasi
			else:
				bo[k * bpv + jz] = bh
				we[k * bpv + jz] = tasi


## 0.99.140 ETEK AĞIRLIĞI YUMUŞATMA: bacakla leğen arasında paylaştırılan etek köşelerinde komşu köşelerin ağırlıkları çok
## farklı kalıyordu; bağdaşta uyluk öne-dışa yatay dönünce kumaş üçgenleri gerilip kucakta sivri, yırtık parçalar gibi
## duruyordu (17e 06_seated, 08_write; ayakta etek ucunda koyu çentikler). Kalçanın altında bacak/leğen kemiğine bağlı etek
## köşelerinin ağırlıkları ağ komşularıyla YUMUSAT_TUR kez ortalanır. Aynı konumdaki köşeler (UV dikişi kopyaları) tek
## düğüm sayılır: dikişte yarık açılmaz. Bacak eksenine yakın köşeler (şalvar, çizme) ve ayağa bağlı olanlar dokunulmaz.
const YUMUSAT_TUR := 6
const YUMUSAT_EKSEN := 0.075

static func _etek_yumusat(v: PackedVector3Array, ix: PackedInt32Array, bo: PackedInt32Array, we: PackedFloat32Array,
		bpv: int, grup: Dictionary, pelvis_b: int) -> void:
	var parca: Array = []
	var kalca_y := -INF
	for bb in grup:
		var gr: Array = grup[bb]
		var pr := [gr[1], gr[2]]
		if not parca.has(pr):
			parca.append(pr)
		if gr[0] == "u":
			kalca_y = maxf(kalca_y, (gr[1] as Vector3).y)
	# Konum kaynağı: aynı konumdaki köşeler bir düğüm
	var dugum := PackedInt32Array()
	dugum.resize(v.size())
	var anahtar := {}
	var temsil: Array[int] = []
	for k in v.size():
		var ak := Vector3i(roundi(v[k].x * 10000.0), roundi(v[k].y * 10000.0), roundi(v[k].z * 10000.0))
		if not anahtar.has(ak):
			anahtar[ak] = temsil.size()
			temsil.append(k)
		dugum[k] = anahtar[ak]
	var n := temsil.size()
	# Hangi düğümler yumuşar
	var oynak := PackedByteArray()
	oynak.resize(n)
	for d in n:
		var k := temsil[d]
		if v[k].y > kalca_y:
			continue
		var gw := 0.0
		var bacak := false
		for j in bpv:
			var bb := bo[k * bpv + j]
			if grup.has(bb):
				gw += we[k * bpv + j]
				bacak = true
			elif bb == pelvis_b:
				gw += we[k * bpv + j]
		if not bacak or gw < 0.6:
			continue
		var enk := INF
		for pr: Array in parca:
			enk = minf(enk, Geometry3D.get_closest_point_to_segment(v[k], pr[0], pr[1]).distance_to(v[k]))
		if enk > YUMUSAT_EKSEN:
			oynak[d] = 1
	# Komşuluk (düğüm düzeyinde)
	var komsu: Array = []
	komsu.resize(n)
	for d in n:
		komsu[d] = {}
	for t in ix.size() / 3:
		for a in 3:
			var da := dugum[ix[t * 3 + a]]
			if oynak[da] == 0:
				continue
			for b in 3:
				if a != b:
					(komsu[da] as Dictionary)[dugum[ix[t * 3 + b]]] = true
	# Düğüm ağırlıkları (sözlük)
	var agir: Array = []
	agir.resize(n)
	for d in n:
		var k := temsil[d]
		var w := {}
		for j in bpv:
			if we[k * bpv + j] > 0.0:
				w[bo[k * bpv + j]] = float(w.get(bo[k * bpv + j], 0.0)) + we[k * bpv + j]
		agir[d] = w
	for tur in YUMUSAT_TUR:
		var yeni: Array = agir.duplicate()
		for d in n:
			if oynak[d] == 0:
				continue
			var top := {}
			var say := 1.0
			for b in agir[d]:
				top[b] = float(agir[d][b])
			for e in komsu[d]:
				say += 1.0
				for b in agir[e]:
					top[b] = float(top.get(b, 0.0)) + float(agir[e][b])
			for b in top:
				top[b] = float(top[b]) / say
			yeni[d] = top
		agir = yeni
	# Geri yaz: en büyük bpv ağırlık, normalize; düğümün bütün kopyalarına
	for k in v.size():
		var d := dugum[k]
		if oynak[d] == 0:
			continue
		var w: Dictionary = agir[d]
		var sirali := w.keys()
		sirali.sort_custom(func(a, b): return w[a] > w[b])
		var top := 0.0
		for j in mini(bpv, sirali.size()):
			top += float(w[sirali[j]])
		for j in bpv:
			if j < sirali.size():
				bo[k * bpv + j] = sirali[j]
				we[k * bpv + j] = float(w[sirali[j]]) / maxf(top, 1e-6)
			else:
				bo[k * bpv + j] = 0
				we[k * bpv + j] = 0.0


## 0.99.140 ETEK ASTARI (model kusuru, kodda): Tripo eteğin görünmeyen iç yüzünü (eteğin altı, bacaklar arası kapak) kara
## boyamış (bacaklar arasındaki kıvrımı da gölgede); oturunca, bağdaşta ya da diz çökünce bu yüz açılıp kucakta kara bir
## çanak gibi görünüyordu (17e ders). Kalçanın altında bacak/leğen kemiğine bağlı ve dokusu eteğin dış yüzünün ortancasından
## çok koyu köşeler kumaşın kendi renginde, biraz koyu (astar) olur: UV dış yüzün ortanca parlaklıktaki noktasına, köşe rengi
## %80. Ayağa bağlı ve bileğin altındaki köşeler (ayakkabı, çizme) dokunulmaz.
const ASTAR_KOYU := 0.45
const ASTAR_TON := 0.8
const ASTAR_TABAN := 0.15      # kalça yüksekliğinin bu kesrinin altında (bilek) yalnız bacaktan uzak etek ucu
const ASTAR_KUMAS := 0.1       # astar rengi bacak ekseninden bu kadar uzak dış yüzden (etek kumaşı)
## 0.99.144 (yeni Fatih): yeşil iç entarinin gölgeli ortası koyu sayılıp dış kaftanın turuncusuyla boyanıyor, yeşil etekte
## turuncu testere dişleri çıkıyordu. Doygun (> ASTAR_DOYGUN) ve tonu eteğin baskın tonundan ASTAR_TON_FARK'tan uzak köşe
## başka bir kumaşın kendi koyusudur, astar olmaz; siyaha yakın (en parlak kanalı ≤ ASTAR_KARA) ya da baskın tonun koyusu
## köşeler eskisi gibi astar olur. ASTAR_KARA 5/255 iken (11,6,3) gibi kara köşelerin oransal doygunluğu sıkıştırma gürültüsüyle
## 0,5'i aşıyor, Zaganos/Theodoros'un kara iç yüzü astardan düşüp kucakta kara üçgen bırakıyordu (kod incelemesi)
const ASTAR_DOYGUN := 0.5
const ASTAR_TON_FARK := 50.0 / 360.0
const ASTAR_KARA := 0.08
const ASTAR_ORT := 128         # ortalama dokunun en küçük kenarı (piksel)

static func _etek_astar(arr: Array, malz: Material, grup: Dictionary, bpv: int, bo: PackedInt32Array, we: PackedFloat32Array,
		pelvis_b: int, ayak_bag: Dictionary) -> void:
	if not (malz is BaseMaterial3D) or (malz as BaseMaterial3D).albedo_texture == null:
		return
	if not (arr[Mesh.ARRAY_TEX_UV] is PackedVector2Array) or not (arr[Mesh.ARRAY_NORMAL] is PackedVector3Array):
		return
	var img := (malz as BaseMaterial3D).albedo_texture.get_image()
	if img == null or img.is_empty():
		return
	if img.is_compressed():
		img.decompress()
	var iw := img.get_width()
	var ih := img.get_height()
	# Desenli dış yüz (pul zırh, kara çizgili kumaş): köşenin tek pikseli iki pulun arasındaki kara çizgiye düşünce o köşe "kara iç
	# yüz" sayılıp kaftanın düz rengine boyanıyordu (21o Zağanos'un zırh eteğinde mavi ve gri üçgen delikler). Dışa bakan
	# köşenin koyuluğu çevresinin ortalamasıyla ölçülür
	var ort := img.duplicate() as Image
	while mini(ort.get_width(), ort.get_height()) > ASTAR_ORT:
		ort.shrink_x2()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	# Bacak eksenleri (uyluk ve baldır parçaları) ve kalça yüksekliği
	var parca: Array = []
	var kalca_y := -INF
	for bb in grup:
		var gr: Array = grup[bb]
		var pr := [gr[1], gr[2]]
		if not parca.has(pr):
			parca.append(pr)
		if gr[0] == "u":
			kalca_y = maxf(kalca_y, (gr[1] as Vector3).y)
	var aday: Array[int] = []        # kalçanın altında, bacak ya da leğen kemiğine bağlı köşeler
	var lum := PackedFloat32Array()
	var aday_c := PackedColorArray()
	var dis_l: Array = []             # dış yüz: [parlaklık, köşe]
	for k in v.size():
		if v[k].y > kalca_y:
			continue
		var gw := 0.0
		var aw := 0.0
		for j in bpv:
			var bb := bo[k * bpv + j]
			if grup.has(bb) or bb == pelvis_b:
				gw += we[k * bpv + j]
			elif ayak_bag.has(bb):
				aw += we[k * bpv + j]
		if gw < 0.5 or aw > 0.05:
			continue
		var eks := Vector3.INF
		var enk := INF
		for pr: Array in parca:
			var q := Geometry3D.get_closest_point_to_segment(v[k], pr[0], pr[1])
			var dq := q.distance_squared_to(v[k])
			if dq < enk:
				enk = dq
				eks = q
		# Bileğin altında (etek ucu) yalnız bacak ekseninden uzak köşe (çizme konçu, paça seçilmez)
		if v[k].y < kalca_y * ASTAR_TABAN and enk < ASTAR_KUMAS * ASTAR_KUMAS:
			continue
		var t := Vector2(fposmod(uv[k].x, 1.0) * (iw - 1), fposmod(uv[k].y, 1.0) * (ih - 1))
		var c := img.get_pixel(int(t.x), int(t.y))
		var l := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
		var eksen_yon := (eks - v[k]).normalized()
		var iceri := nr[k].y < -0.35 or nr[k].dot(eksen_yon) > 0.35
		# Kalçanın altında bacak/leğen kemiğine bağlı her koyu köşe: dış yüzde de olsa (bacaklar arası kıvrım, Tripo gölgede
		# boyamış) oturunca kucak olur. Ayak bileğinin altı ve ayağa bağlı köşeler (ayakkabı, çizme) seçilmez.
		aday.append(k)
		var l2 := l
		if not iceri:
			var o := ort.get_pixel(int(fposmod(uv[k].x, 1.0) * (ort.get_width() - 1)), int(fposmod(uv[k].y, 1.0) * (ort.get_height() - 1)))
			l2 = maxf(l, o.r * 0.3 + o.g * 0.59 + o.b * 0.11)
		lum.append(l2)
		aday_c.append(c)
		if not iceri and nr[k].dot(eksen_yon) < -0.3 and enk > ASTAR_KUMAS * ASTAR_KUMAS:
			dis_l.append([l, k, int(c.r * 3.99) * 16 + int(c.g * 3.99) * 4 + int(c.b * 3.99), c])      # eteğin dış yüzü (bacak ekseninden uzak: şalvar değil)
	if dis_l.size() < 20:
		return
	dis_l.sort_custom(func(a, b): return a[0] < b[0])
	var orta: Array = dis_l[dis_l.size() / 2]
	var esik: float = float(orta[0]) * ASTAR_KOYU
	# Astar rengi eteğin baskın renginden (kaba renk kutusu en kalabalık olan; içinde ortanca parlaklık): ortanca parlaklık
	# tek başına kuşağa ya da kürk yakaya düşebiliyordu (Halil'in kucağı ahşap gibi kahverengi)
	var say := {}
	for d: Array in dis_l:
		say[d[2]] = int(say.get(d[2], 0)) + 1
	var bas_kutu: int = dis_l[0][2]
	for kt in say:
		if int(say[kt]) > int(say[bas_kutu]):
			bas_kutu = kt
	var secilen: Array = []
	for d: Array in dis_l:
		if d[2] == bas_kutu:
			secilen.append(d)
	var astar_uv := uv[int((secilen[secilen.size() / 2] as Array)[1])]
	var bas_renk := Color(0, 0, 0)
	for d: Array in secilen:
		bas_renk += d[3] as Color
	bas_renk = bas_renk / float(secilen.size())
	var koyu := {}
	var renkli := 0
	var ton_kapisi := not OS.has_environment("GDERI_ASTARTON0")
	# Beyaz togada mor bant (doygunluk 0,2-0,45) kara iç yüz sayılıp beyaza boyanıyor, bant paramparça görünüyordu (14 Sezar):
	# renksiz kumaşta daha az doygun renk de başka kumaştır
	var doygun := 0.18 if bas_renk.s < 0.2 and not OS.has_environment("GDERI_ASTARBEYAZ0") else ASTAR_DOYGUN
	for i in aday.size():
		if lum[i] < esik:
			var c := aday_c[i]
			var mx := maxf(c.r, maxf(c.g, c.b))
			if ton_kapisi and mx > ASTAR_KARA and (mx - minf(c.r, minf(c.g, c.b))) / mx > doygun:
				var dh := absf(c.h - bas_renk.h)
				if minf(dh, 1.0 - dh) > ASTAR_TON_FARK:
					renkli += 1
					continue
			koyu[aday[i]] = true
	var komsu_dus := 0
	if ton_kapisi and not OS.has_environment("GDERI_ASTARKOMSU0") and not koyu.is_empty():
		komsu_dus = _astar_komsu(arr, koyu, img, bas_renk)
	var az := _astar_yaz(arr, koyu, astar_uv)
	if OS.has_environment("GDERI_ASTARIZ") and (int(az[0]) > 0 or komsu_dus > 0):
		print("ASTARIZ aday=%d koyu=%d renkli=%d komsu_dus=%d astar=%d yeni=%d dis=%d" % [aday.size(), koyu.size(), renkli, komsu_dus,
			az[0], az[1], dis_l.size()])


## KOMŞU KUMAŞ KAPISI (yeni Fatih, yürürken; G34b şeritleri): dış kaftanı turuncu, önü açık, altında yeşil iç entari olan
## modelde iç entarinin bacaklar arasındaki en koyu (siyaha yakın) yüzü astar sayılıp dış kaftanın düz turuncusuyla
## boyanıyordu; yürürken bacaklar açılınca arkada büyük, kenarı testere dişli turuncu bir zar görünüyordu (astarsız hâli
## gölgede koyu yeşil, doğal). Koyu bölge ağda bağlı parçalara ayrılır (aynı konumdaki dikiş kopyaları birleşik); her
## parçanın çevresindeki koyu olmayan köşelerin (ASTAR_KOMSU halka) rengi sayılır: çoğunluğu eteğin baskın tonundan uzak,
## doygun başka bir kumaşsa parça o kumaşın kendi gölgesidir, astar olmaz (bütün parça birden: sınırda diş kalmaz).
## Döner: astardan düşen köşe sayısı. GDERI_ASTARKOMSU0=1 eskisi.
const ASTAR_KOMSU := 3

static func _astar_komsu(arr: Array, koyu: Dictionary, img: Image, bas_renk: Color) -> int:
	if not (arr[Mesh.ARRAY_INDEX] is PackedInt32Array):
		return 0
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var iw := img.get_width()
	var ih := img.get_height()
	# Komşuluk: üçgen kenarları + aynı konumdaki kopyalar (UV dikişi)
	var kom: Array = []
	kom.resize(v.size())
	for k in v.size():
		kom[k] = []            # Array (başvuru): PackedInt32Array kopyalanır, eklenen kaybolur
	for t in ix.size() / 3:
		for j in 3:
			var a := ix[t * 3 + j]
			var b := ix[t * 3 + (j + 1) % 3]
			(kom[a] as Array).append(b)
			(kom[b] as Array).append(a)
	var yer := {}
	for k in v.size():
		var anah := Vector3i(roundi(v[k].x * 1e4), roundi(v[k].y * 1e4), roundi(v[k].z * 1e4))
		if yer.has(anah):
			var o: int = yer[anah]
			(kom[o] as Array).append(k)
			(kom[k] as Array).append(o)
		else:
			yer[anah] = k
	var gorulen := {}
	var dus := 0
	for bas in koyu.keys():
		if gorulen.has(bas):
			continue
		# Koyu parça (taşma: yalnız koyu köşeler)
		var parca: Array[int] = [bas]
		gorulen[bas] = true
		var i := 0
		while i < parca.size():
			for n: int in kom[parca[i]]:
				if koyu.has(n) and not gorulen.has(n):
					gorulen[n] = true
					parca.append(n)
			i += 1
		# Çevre halkaları (koyu olmayan köşeler)
		var halka := {}
		var on: Array[int] = parca.duplicate()
		var ici := {}
		for k in parca:
			ici[k] = true
		for r in ASTAR_KOMSU:
			var sonraki: Array[int] = []
			for k in on:
				for n: int in kom[k]:
					if not ici.has(n):
						ici[n] = true
						halka[n] = true
						sonraki.append(n)
			on = sonraki
		var ayni := 0
		var baska := 0
		for n in halka:
			var t := Vector2(fposmod(uv[n].x, 1.0) * (iw - 1), fposmod(uv[n].y, 1.0) * (ih - 1))
			var c := img.get_pixel(int(t.x), int(t.y))
			var mx := maxf(c.r, maxf(c.g, c.b))
			if mx <= ASTAR_KARA * 2.0:
				continue
			var dh := absf(c.h - bas_renk.h)
			if (mx - minf(c.r, minf(c.g, c.b))) / mx > ASTAR_DOYGUN and minf(dh, 1.0 - dh) > ASTAR_TON_FARK:
				baska += 1
			else:
				ayni += 1
		if OS.has_environment("GDERI_ASTARIZ"):
			print("ASTARKOMSU parca=%d halka=%d ayni=%d baska=%d bas_ton=%.2f" % [parca.size(), halka.size(), ayni, baska, bas_renk.h])
		if baska > ayni:
			for k in parca:
				koyu.erase(k)
			dus += parca.size()
	return dus


## Astar yazımı (etek ve kol astarı ortak): köşelerinin en az ikisi koyu olan üçgenler astar olur (UV astar_uv, köşe
## rengi × ASTAR_TON). Döner: [astar köşesi, çoğaltılan köşe]
static func _astar_yaz(arr: Array, koyu: Dictionary, astar_uv: Vector2) -> Array:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	if not (arr[Mesh.ARRAY_INDEX] is PackedInt32Array):
		return [0, 0]
	if not (arr[Mesh.ARRAY_COLOR] is PackedColorArray) or (arr[Mesh.ARRAY_COLOR] as PackedColorArray).size() != v.size():
		var c1 := PackedColorArray()
		c1.resize(v.size())
		c1.fill(Color(1, 1, 1, 1))
		arr[Mesh.ARRAY_COLOR] = c1
	# Astar üçgen başına: köşelerinin en az ikisi koyu olan üçgen astar olur. Köşe başına UV değiştirmek karışık üçgende
	# UV'yi dokunun öbür ucuna dek süpürüyordu (cüppe eteğinde desen lekeleri). Astar üçgeniyle başka üçgenin paylaştığı
	# köşe çoğaltılır: sınır keskin, doku bozulmaz.
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var astar_ucg := PackedByteArray()
	astar_ucg.resize(ix.size() / 3)
	var baska := {}         # astar olmayan üçgende de kullanılan köşe
	for t in ix.size() / 3:
		var say_k := int(koyu.has(ix[t * 3])) + int(koyu.has(ix[t * 3 + 1])) + int(koyu.has(ix[t * 3 + 2]))
		astar_ucg[t] = 1 if say_k >= 2 else 0
		if say_k < 2:
			for j in 3:
				baska[ix[t * 3 + j]] = true
	var vn := v.size()
	var kopya := {}         # özgün köşe → astar köşesi (kendisi ya da sona eklenen kopyası)
	var yeni: Array[int] = []
	for t in ix.size() / 3:
		if astar_ucg[t] == 0:
			continue
		for j in 3:
			var k := ix[t * 3 + j]
			if not kopya.has(k):
				if baska.has(k):
					kopya[k] = vn + yeni.size()
					yeni.append(k)
				else:
					kopya[k] = k
			ix[t * 3 + j] = kopya[k]
	if kopya.is_empty():
		return [0, 0]
	# Çoğaltılan köşeler her köşe dizisinin sonuna eklenir (adım = dizi boyu / köşe sayısı)
	for ai in Mesh.ARRAY_MAX:
		if ai == Mesh.ARRAY_INDEX or arr[ai] == null:
			continue
		var dz = arr[ai]
		if not (dz is PackedVector3Array or dz is PackedVector2Array or dz is PackedColorArray or dz is PackedFloat32Array \
				or dz is PackedInt32Array or dz is PackedByteArray):
			continue
		if dz.size() % vn != 0:
			continue
		var adim: int = dz.size() / vn
		for k in yeni:
			for st in adim:
				dz.append(dz[k * adim + st])
		arr[ai] = dz
	arr[Mesh.ARRAY_INDEX] = ix
	var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var cl: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	for k in kopya:
		var h: int = kopya[k]
		uv2[h] = astar_uv
		var c0 := cl[h]
		cl[h] = Color(c0.r * ASTAR_TON, c0.g * ASTAR_TON, c0.b * ASTAR_TON, c0.a)
	arr[Mesh.ARRAY_TEX_UV] = uv2
	arr[Mesh.ARRAY_COLOR] = cl
	return [kopya.size(), yeni.size()]


## 0.99.144 KOL ASTARI (model kusuru, kodda; ETEK ASTARI'nın eşi): Tripo yenin ucundaki halka yüzünü (bileğe bakan, yen ile
## bilek arasındaki kapak) kara boyamış (nihat2: parlaklık 0,02–0,10). Konuşma jestinde ön kol bakana uzanınca yen ağzı kara
## bir delik görünüyordu (10a ve 17 Nihat). Bu yanın ön kol/el kemiklerine bağlı (el ağırlığı < KOL_ASTAR_EL), el kemiğinin
## yerinden ön kol boyunun KOL_ASTAR_BOY'u kadar geride, normali ele dönük ve dokusu yenin dış yüzünün baskın renginin
## ortancasından çok koyu (× KOL_ASTAR_KOYU, en çok KOL_ASTAR_TAVAN) köşeler astar olur (_astar_yaz, × ASTAR_TON). Astar
## rengi baskın renk kutusundan ya da (daha açıksa) baskın renk tonundan (parlaklıktan bağımsız: T-pozda gölgeli alt yüz ayrı
## kutuya düşmez). Dış yüz elin teni rengindeyse (yensiz kol: saat, bilezik) astar yok.
const KOL_ASTAR_BOY := 0.3
const KOL_ASTAR_EL := 0.6
const KOL_ASTAR_KOYU := 0.6
const KOL_ASTAR_TAVAN := 0.15
const KOL_ASTAR_TEN := 0.15
## Koyu kapak köşelerinin yarısından çoğunun doygunluğu ((en büyük − en küçük kanal) / en büyük; koyu renkte mutlak fark
## küçük kalır) bundan büyükse o yan boyanmaz: renkli iç yen (iç oğlanının lacivert iç entarisi) modelin kendi tasarımı;
## yalnız renksiz kara kapak astar olur (lacivert kapakta üçgen başına seçim testere dişi bırakıyordu)
const KOL_ASTAR_RENK := 0.3
## inceleme7 (17 Nihat, yen ağzında gri diş): üçgen başına astar sınırı üçgen kenarlarını izliyordu; tek koyu köşeli üçgen
## boyanınca astar gömlek manşetine bir üçgen sırası taşıp testere dişi bırakıyor, boyanmayınca kara diş kalıyordu.
## Karışık üçgen (koyu ve açık köşeli) dokunun kara–açık sınırından bölünür: koyu köşeden açık köşeye kenar boyunca doku
## KOL_ASTAR_ORNEK kez örneklenir, parlaklığın kesme eşiğini ilk geçtiği yerde yeni köşe. Koyu parça astar, açık parça
## özgün doku: sınır dokunun kendi sınırını izler. Kenar noktası iki üçgende ortak (çatlak açılmaz); kemik ağırlıkları iki
## ucun karışımı (en büyük bpv tanesi). Kesme eşiği koyu eşiğin KOL_ASTAR_KES katı, astar ile koyu eşiğin ortasından büyük
## değil (kara kapakla yen arasındaki koyu geçiş de astarda kalır; açık süs boyanmaz).
const KOL_ASTAR_ORNEK := 24
const KOL_ASTAR_KES := 1.5
## Yen içi düz ve koyu: yalnız ele dönük kapak boyanınca geniş yenin (Tercüman Lütfi, 10h) içinde boyanmamış kara üçgenler
## kalıyordu. Kapağa bitişik, yüzü içeri dönük (dışa bakan bilek silindiri değil) kara köşeler de astara katılır; yen astarı
## dış yüzün KOL_ASTAR_TON katı (etek astarından koyu: yenin içine ışık girmez)
const KOL_ASTAR_TON := 0.5
const KOL_ASTAR_IC := 1.0

func _kol_astar(arr: Array, malz: Material, bone_of: Array, m: Transform3D) -> void:
	if not (malz is BaseMaterial3D) or (malz as BaseMaterial3D).albedo_texture == null:
		return
	if not (arr[Mesh.ARRAY_TEX_UV] is PackedVector2Array) or not (arr[Mesh.ARRAY_NORMAL] is PackedVector3Array) \
			or not (arr[Mesh.ARRAY_BONES] is PackedInt32Array) or not (arr[Mesh.ARRAY_WEIGHTS] is PackedFloat32Array):
		return
	var img := (malz as BaseMaterial3D).albedo_texture.get_image()
	if img == null or img.is_empty():
		return
	if img.is_compressed():
		img.decompress()
	var iw := img.get_width()
	var ih := img.get_height()
	var grp := _kucuk_grup(skel)
	for g in 2:
		var kok: String = KUCUK_KOK[g]
		var hb := skel.find_bone(kok)
		var fb := skel.find_bone(kok.replace("Hand", "Forearm"))
		if hb < 0 or fb < 0:
			continue
		var H := skel.get_bone_global_rest(hb).origin
		var F := skel.get_bone_global_rest(fb).origin
		var boy := F.distance_to(H)
		if boy < 1e-5:
			continue
		var ax := (H - F) / boy
		# Bağ sırası → 1: bu elin alt ağacı, 2: bu yanın ön kolu (Forearm, ForearmTwist01/02)
		var tur := {}
		for b in bone_of.size():
			var bi: int = bone_of[b]
			if bi < 0:
				continue
			if grp[bi] == g:
				tur[b] = 1
			elif skel.get_bone_name(bi).begins_with(kok.substr(0, 2) + "Forearm"):
				tur[b] = 2
		# Diziler her yanda yeniden okunur: öbür yanın astarı köşe ekler
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var bpv := bo.size() / maxi(v.size(), 1)
		if bpv == 0:
			return
		var aday: Array[int] = []        # yen ucunda ele dönük kapak
		var ic_l := {}                    # yenin içeri dönük yüzü: köşe → parlaklık
		var lum := PackedFloat32Array()
		var renk := PackedFloat32Array()  # kapak köşesinin doygunluğu ((en büyük − en küçük kanal) / en büyük)
		var dis_l: Array = []             # yenin dış yüzü: [parlaklık, köşe, renk kutusu, ton kutusu, renk]
		var ten := Color(0, 0, 0, 0)      # elin teni (avuç, parmaklar): renk toplamı, a = sayı
		for k in v.size():
			var wh := 0.0
			var wf := 0.0
			for j in bpv:
				var tt: int = tur.get(bo[k * bpv + j], 0)
				if tt == 1:
					wh += we[k * bpv + j]
				elif tt == 2:
					wf += we[k * bpv + j]
			if wh + wf < 0.5:
				continue
			var p := m * v[k]
			var t := (p - H).dot(ax)
			var n := (m.basis * nr[k]).normalized()
			var kapak := t > -KOL_ASTAR_BOY * boy and t < 0.05 * boy and wh < KOL_ASTAR_EL and n.dot(ax) > 0.5
			var dis := not kapak and wf >= 0.5 and t > -0.7 * boy and t < -0.25 * boy \
					and n.dot((p - Geometry3D.get_closest_point_to_segment(p, F, H)).normalized()) > 0.3
			var el_ten := wh >= 0.95 and t > 0.2 * boy
			var ic := not kapak and not dis and t > -KOL_ASTAR_IC * boy and t < 0.1 * boy and wh < KOL_ASTAR_EL \
					and n.dot((p - F - ax * (p - F).dot(ax)).normalized()) < 0.25
			if not kapak and not dis and not el_ten and not ic:
				continue
			var c := img.get_pixel(int(fposmod(uv[k].x, 1.0) * (iw - 1)), int(fposmod(uv[k].y, 1.0) * (ih - 1)))
			var l := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
			if kapak:
				aday.append(k)
				lum.append(l)
				var cmx := maxf(c.r, maxf(c.g, c.b))
				renk.append((cmx - minf(c.r, minf(c.g, c.b))) / cmx if cmx > 0.03 else 0.0)
			elif ic:
				ic_l[k] = l
			elif dis:
				var s := maxf(c.r + c.g + c.b, 0.03)
				dis_l.append([l, k, int(c.r * 3.99) * 16 + int(c.g * 3.99) * 4 + int(c.b * 3.99),
					int(c.r / s * 7.99) * 8 + int(c.g / s * 7.99), c])
			else:
				ten += Color(c.r, c.g, c.b, 1.0)
		if dis_l.size() < 20 or aday.is_empty():
			continue
		# Eşik baskın renk kutusundan; astar rengi o kutunun ya da baskın tonun ortancası, hangisi açıksa
		var orta := _kol_astar_orta(dis_l, 2)
		var orta2 := _kol_astar_orta(dis_l, 3)
		var esik := minf(float(orta[0]) * KOL_ASTAR_KOYU, KOL_ASTAR_TAVAN)
		if ten.a > 0.0:
			var tn := Vector3(ten.r, ten.g, ten.b) / ten.a
			var c1: Color = orta[4]
			var c2: Color = orta2[4]
			if (Vector3(c1.r, c1.g, c1.b) - tn).length() < KOL_ASTAR_TEN or (Vector3(c2.r, c2.g, c2.b) - tn).length() < KOL_ASTAR_TEN:
				continue
		if float(orta2[0]) > float(orta[0]):
			orta = orta2
		var koyu := {}
		var renkli := 0
		for i in aday.size():
			if lum[i] < esik:
				koyu[aday[i]] = true
				if renk[i] > KOL_ASTAR_RENK:
					renkli += 1
		# Koyu kapağın çoğu renkliyse (lacivert iç yen) tasarımdır: o yan boyanmaz
		if renkli * 2 > koyu.size():
			if OS.has_environment("GDERI_ASTARIZ"):
				print("KOLASTARIZ ad=%s yan=%s renkli kapak, astar yok (koyu=%d renkli=%d)" % [ad, kok.substr(0, 1), koyu.size(), renkli])
			continue
		if not koyu.is_empty() and not ic_l.is_empty():
			_kol_astar_ic(arr, koyu, ic_l, esik)
		# Karışık üçgenler dokunun kara–açık sınırından bölünür (_astar_kes)
		var kes := minf(esik * KOL_ASTAR_KES, (esik + float(orta[0])) * 0.5)
		var az := _astar_kes(arr, koyu, uv[int(orta[1])], img, kes, KOL_ASTAR_TON)
		if OS.has_environment("GDERI_ASTARIZ"):
			print("KOLASTARIZ ad=%s yan=%s aday=%d koyu=%d astar=%d yeni=%d dis=%d esik=%.3f kes=%.3f astar_l=%.3f" % [ad,
				kok.substr(0, 1), aday.size(), koyu.size(), az[0], az[1], dis_l.size(), esik, kes, float(orta[0])])


## koyu'ya, ona üçgenlerle (aynı yerdeki köşeler bir sayılır) bitişik kara iç yüz köşelerini ekler
static func _kol_astar_ic(arr: Array, koyu: Dictionary, ic_l: Dictionary, esik: float) -> void:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	if not (arr[Mesh.ARRAY_INDEX] is PackedInt32Array):
		return
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var yer := {}                  # köşe yeri → oradaki kara köşeler
	for k: int in ic_l:
		if float(ic_l[k]) < esik:
			var a: Array = yer.get_or_add(v[k].snapped(Vector3.ONE * 0.0001), [])
			a.append(k)
	var kom := {}                  # yer → komşu yerler
	for ti in ix.size() / 3:
		var q: Array[Vector3] = []
		var say := 0
		for j in 3:
			var k := ix[ti * 3 + j]
			q.append(v[k].snapped(Vector3.ONE * 0.0001))
			if koyu.has(k) or (ic_l.has(k) and float(ic_l[k]) < esik):
				say += 1
		if say < 2:
			continue
		for j in 3:
			var a: Array = kom.get_or_add(q[j], [])
			a.append(q[(j + 1) % 3])
			a.append(q[(j + 2) % 3])
	var kuyruk: Array[Vector3] = []
	var gorulen := {}
	for k: int in koyu:
		var p := v[k].snapped(Vector3.ONE * 0.0001)
		if not gorulen.has(p):
			gorulen[p] = true
			kuyruk.append(p)
	while not kuyruk.is_empty():
		var p: Vector3 = kuyruk.pop_back()
		for k: int in yer.get(p, []):
			koyu[k] = true
		for r: Vector3 in kom.get(p, []):
			if not gorulen.has(r) and yer.has(r):
				gorulen[r] = true
				kuyruk.append(r)


static func _astar_kes(arr: Array, koyu: Dictionary, astar_uv: Vector2, img: Image, kes: float, ton := ASTAR_TON) -> Array:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	if not (arr[Mesh.ARRAY_INDEX] is PackedInt32Array) or not (arr[Mesh.ARRAY_TEX_UV] is PackedVector2Array):
		return [0, 0]
	var vn := v.size()
	if not (arr[Mesh.ARRAY_COLOR] is PackedColorArray) or (arr[Mesh.ARRAY_COLOR] as PackedColorArray).size() != vn:
		var c1 := PackedColorArray()
		c1.resize(vn)
		c1.fill(Color(1, 1, 1, 1))
		arr[Mesh.ARRAY_COLOR] = c1
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var tarif: Array = []          # yeni köşe çiftleri: [koyu uç, açık uç, t]; köşe vn + 2i özgün, vn + 2i + 1 astar
	var kenar := {}                # Vector2i(küçük, büyük) → [özgün, astar]
	var astar_k := {}              # yerinde astar olan özgün (koyu) köşeler
	var out := PackedInt32Array()
	for ti in ix.size() / 3:
		var i3: Array[int] = [ix[ti * 3], ix[ti * 3 + 1], ix[ti * 3 + 2]]
		var d: Array[bool] = [koyu.has(i3[0]), koyu.has(i3[1]), koyu.has(i3[2])]
		var nd := int(d[0]) + int(d[1]) + int(d[2])
		if nd == 0:
			out.append_array(PackedInt32Array(i3))
			continue
		if nd == 3:
			out.append_array(PackedInt32Array(i3))
			for k in i3:
				astar_k[k] = true
			continue
		if nd == 1:
			# Koyu köşe A, sıra (A, B, C) üçgenin dönüş yönünde: astar (A, P, Q), özgün dörtgen (P, B, C, Q)
			var r := d.find(true)
			var a := i3[r]
			var b := i3[(r + 1) % 3]
			var c := i3[(r + 2) % 3]
			var p := _astar_kes_nokta(a, b, kenar, tarif, vn, uv, img, kes)
			var q := _astar_kes_nokta(a, c, kenar, tarif, vn, uv, img, kes)
			astar_k[a] = true
			out.append_array(PackedInt32Array([a, p[1], q[1], p[0], b, c, p[0], c, q[0]]))
		else:
			# Açık köşe C, sıra (A, B, C): astar dörtgen (A, B, R, Q), özgün (Q, R, C)
			var r := d.find(false)
			var c := i3[r]
			var a := i3[(r + 1) % 3]
			var b := i3[(r + 2) % 3]
			var q := _astar_kes_nokta(a, c, kenar, tarif, vn, uv, img, kes)
			var rr := _astar_kes_nokta(b, c, kenar, tarif, vn, uv, img, kes)
			astar_k[a] = true
			astar_k[b] = true
			out.append_array(PackedInt32Array([a, b, rr[1], a, rr[1], q[1], q[0], rr[0], c]))
	if astar_k.is_empty():
		return [0, 0]
	# Yeni köşeler her köşe dizisinin sonuna (adım = dizi boyu / köşe sayısı), iki ucun arası
	var bo_ai := Mesh.ARRAY_BONES
	var we_ai := Mesh.ARRAY_WEIGHTS
	for ai in Mesh.ARRAY_MAX:
		if ai == Mesh.ARRAY_INDEX or ai == we_ai or arr[ai] == null:
			continue
		var dz = arr[ai]
		if not (dz is PackedVector3Array or dz is PackedVector2Array or dz is PackedColorArray or dz is PackedFloat32Array \
				or dz is PackedInt32Array or dz is PackedByteArray):
			continue
		if dz.size() % vn != 0:
			continue
		var adim: int = dz.size() / vn
		if ai == bo_ai and arr[we_ai] is PackedFloat32Array and (arr[we_ai] as PackedFloat32Array).size() == dz.size():
			var we: PackedFloat32Array = arr[we_ai]
			for tf: Array in tarif:
				var ka: int = tf[0]
				var kb: int = tf[1]
				var t: float = tf[2]
				var w := {}
				for j in adim:
					w[dz[ka * adim + j]] = float(w.get(dz[ka * adim + j], 0.0)) + we[ka * adim + j] * (1.0 - t)
					w[dz[kb * adim + j]] = float(w.get(dz[kb * adim + j], 0.0)) + we[kb * adim + j] * t
				var sira: Array = w.keys()
				sira.sort_custom(func(x, y): return float(w[x]) > float(w[y]))
				var top := 0.0
				for j in adim:
					if j < sira.size():
						top += float(w[sira[j]])
				for kopya in 2:
					for j in adim:
						if j < sira.size() and top > 0.0:
							dz.append(int(sira[j]))
							we.append(float(w[sira[j]]) / top)
						else:
							dz.append(0)
							we.append(0.0)
			arr[ai] = dz
			arr[we_ai] = we
			continue
		for tf: Array in tarif:
			var ka: int = tf[0]
			var kb: int = tf[1]
			var t: float = tf[2]
			for kopya in 2:
				if dz is PackedVector3Array:
					var x: Vector3 = (dz[ka] as Vector3).lerp(dz[kb], t)
					dz.append(x.normalized() if ai == Mesh.ARRAY_NORMAL and x.length() > 1e-6 else x)
				elif dz is PackedVector2Array:
					dz.append((dz[ka] as Vector2).lerp(dz[kb], t))
				elif dz is PackedColorArray:
					dz.append((dz[ka] as Color).lerp(dz[kb], t))
				elif dz is PackedFloat32Array and ai == Mesh.ARRAY_TANGENT and adim == 4:
					var ta := Vector3(dz[ka * 4], dz[ka * 4 + 1], dz[ka * 4 + 2]).lerp(
							Vector3(dz[kb * 4], dz[kb * 4 + 1], dz[kb * 4 + 2]), t)
					ta = ta.normalized() if ta.length() > 1e-6 else Vector3(dz[ka * 4], dz[ka * 4 + 1], dz[ka * 4 + 2])
					dz.append_array(PackedFloat32Array([ta.x, ta.y, ta.z, dz[ka * 4 + 3]]))
				else:
					var kk := ka if t < 0.5 else kb
					for st in adim:
						dz.append(dz[kk * adim + st])
		arr[ai] = dz
	arr[Mesh.ARRAY_INDEX] = out
	var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var cl: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var hepsi: Array = astar_k.keys()
	for i in tarif.size():
		hepsi.append(vn + i * 2 + 1)
	for h: int in hepsi:
		uv2[h] = astar_uv
		var c0 := cl[h]
		cl[h] = Color(c0.r * ton, c0.g * ton, c0.b * ton, c0.a)
	arr[Mesh.ARRAY_TEX_UV] = uv2
	arr[Mesh.ARRAY_COLOR] = cl
	return [hepsi.size(), tarif.size() * 2]


## Koyu a ile açık b arasındaki kenarın kesme köşeleri [özgün, astar] (kenar başına bir kez; ikinci üçgen aynısını alır).
## t: a'dan b'ye, doku parlaklığının kesme eşiğini ilk geçtiği örneğin bir yarım adım gerisi; geçmezse b (t = 1).
static func _astar_kes_nokta(a: int, b: int, kenar: Dictionary, tarif: Array, vn: int, uv: PackedVector2Array, img: Image,
		kes: float) -> Array:
	var key := Vector2i(mini(a, b), maxi(a, b))
	if kenar.has(key):
		return kenar[key]
	var iw := img.get_width()
	var ih := img.get_height()
	var t := 1.0
	for s in range(1, KOL_ASTAR_ORNEK + 1):
		var f := float(s) / float(KOL_ASTAR_ORNEK)
		var u := uv[a].lerp(uv[b], f)
		var c := img.get_pixel(int(fposmod(u.x, 1.0) * (iw - 1)), int(fposmod(u.y, 1.0) * (ih - 1)))
		if c.r * 0.3 + c.g * 0.59 + c.b * 0.11 >= kes:
			t = f - 0.5 / float(KOL_ASTAR_ORNEK)
			break
	var o := vn + tarif.size() * 2
	tarif.append([a, b, t])
	var r := [o, o + 1]
	kenar[key] = r
	return r


## dis_l içinde ks sütunundaki en kalabalık kutunun ortanca parlaklıktaki öğesi
static func _kol_astar_orta(dis_l: Array, ks: int) -> Array:
	var say := {}
	for d: Array in dis_l:
		say[d[ks]] = int(say.get(d[ks], 0)) + 1
	var bas_kutu: int = dis_l[0][ks]
	for kt in say:
		if int(say[kt]) > int(say[bas_kutu]):
			bas_kutu = kt
	var secilen: Array = []
	for d: Array in dis_l:
		if d[ks] == bas_kutu:
			secilen.append(d)
	secilen.sort_custom(func(a, b): return a[0] < b[0])
	return secilen[secilen.size() / 2]


## G25b KOL BOYU (model kusuru, kodda): modellerin omuz–bilek boyu bebeğinkinden ≈%12 kısa (eşyalı oyun pozlarında el eşyaya
## yetişmiyor, asılı eşyada kol %25'e dek geçici uzuyordu). Kol kemikleri ÖLÇEKLENMEZ (tekdüze ölçek kolu kalınlaştırır):
## ön kol, el ve bükülme kemiklerinin dinlenme konumu kemik ekseni (+Y) boyunca KOL_UZUN kat ötelenir; deri iki kemik
## arasında boyuna gerilir, kalınlık değişmez. IK boyları (a, b, off1, off2) aynı katla çarpılır. Animasyonlar yalnız Hip'e
## konum yazar: öteleme kalıcıdır.
const KOL_UZUN := 1.12

## Sahibi (7 Ara: "herkesin el ve vücudu çok orantısız, özellikle Nihat'ın"). 157 modelin dinlenme ölçüsü (şapkasız boy H):
## omuz–bilek kolu medyan %27,4 (insanda ~%32), el (bilek–orta parmak ucu) medyan %12,9 (insanda ~%10,8), baş (tepe–çene)
## medyan ~%16 (insanda ~%13); Nihat kol %24, el %14,5, Fatih el %18, Halil el %16. Tek KOL_UZUN herkese aynı katı
## veriyordu (Nihat'ın kolu yine kısa). Model başına: kol KOL_HEDEF'e uzar (konumla, kalınlaşmaz; en çok KOL_EN_COK), el
## EL_HEDEF'e (en az EL_EN_AZ), yetişkinin başı BAS_HEDEF'e (en az BAS_EN_AZ; çocuk başı iri kalır) küçülür. Küçültme
## dinlenme düzenlemesidir (_kucuk_iskelet): alt ağacın kemikleri köküne (bilek, boyun tepesi) doğru, köşeler ağda
## (_kucuk_ag, önbellekli), deri bağları; kavrama ölçüleri (Kavrama.el_bilgi) dinlenmeden okunduğu için kendiliğinden uyar,
## avuç/parmak kalınlığı el_k ile. Başı küçülen modelin kafa tepesi alçalır: boy ölçeği yeni tepeden (oran()["tepe"]).
const KOL_HEDEF := 0.31
const KOL_EN_COK := 1.32
const EL_HEDEF := 0.112
const EL_EN_AZ := 0.72
const BAS_HEDEF := 0.145
static var BAS_EN_AZ := 1.0 if ORAN44 else 0.86
static var KOL_EN_AZ := 1.06 if ORAN44 else KOL_UZUN
## Küçültülen alt ağaçların kökleri (sırası _kucuk_k ile aynı)
const KUCUK_KOK := ["L_Hand", "R_Hand", "Head"]
static var _oran := {}
static var _kucuk_skin := {}
var _kol_k := KOL_UZUN
var _el_k := 1.0
var _bas_k := 1.0

## {kol_k, el_k, bas_k, kol, el, bas (oranlar boya göre), tepe (küçülmüş kafa tepesi, model birimi)}. Dokunulmamış
## iskeletten bir kez (ad başına).
static func oran(sk: Skeleton3D, ad: String) -> Dictionary:
	if _oran.has(ad):
		return _oran[ad]
	var olc := model_olcu(sk, ad)
	var o := {"kol_k": KOL_UZUN, "el_k": 1.0, "bas_k": 1.0, "kol": 0.0, "el": 0.0, "bas": 0.0, "tepe": float(olc["tepe_kafa"])}
	_oran[ad] = o
	if OS.has_environment("GDERI_ORAN0"):
		return o
	var taban := INF
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null:
			taban = minf(taban, mi.get_aabb().position.y)
	var tepe: float = float(olc["tepe_kafa"])
	var H: float = tepe - (taban if taban < INF else 0.0)
	if H < 0.1:
		return o
	var kol := 0.0
	var el := 0.0
	var n := 0
	for y in ["L_", "R_"]:
		var u := sk.find_bone(y + "Upperarm")
		var f := sk.find_bone(y + "Forearm")
		var h := sk.find_bone(y + "Hand")
		var m4 := sk.find_bone(y + "Middle4")
		if u < 0 or f < 0 or h < 0 or m4 < 0:
			continue
		var pu := sk.get_bone_global_rest(u).origin
		var pf := sk.get_bone_global_rest(f).origin
		var ph := sk.get_bone_global_rest(h).origin
		kol += pu.distance_to(pf) + pf.distance_to(ph)
		el += ph.distance_to(sk.get_bone_global_rest(m4).origin) * 1.12      # orta parmağın ucu son kemiğin ötesinde
		n += 1
	if n > 0:
		o["kol"] = kol / n / H
		o["el"] = el / n / H
		o["kol_k"] = clampf(KOL_HEDEF * KOL_EN_AZ / KOL_UZUN / maxf(o["kol"], 0.01), KOL_EN_AZ, KOL_EN_COK)
		o["el_k"] = clampf(EL_HEDEF / maxf(o["el"], 0.01), EL_EN_AZ, 1.0)
	# Baş: tepe–çene; çene çene kemiğinin (Jaw: ağız hizası) altında, tepeye uzaklığının %35'i kadar
	var jaw := sk.find_bone("Jaw")
	var hb := sk.find_bone("Head")
	if jaw >= 0 and hb >= 0 and not ad in Esleme.COCUK_MODEL:
		var jy := sk.get_bone_global_rest(jaw).origin.y
		o["bas"] = (tepe - jy) * 1.35 / H
		o["bas_k"] = clampf(BAS_HEDEF / maxf(o["bas"], 0.01), BAS_EN_AZ, 1.0)
		var hy := sk.get_bone_global_rest(hb).origin.y
		o["tepe"] = hy + (tepe - hy) * float(o["bas_k"])
	return o


## Kemik → küçültme grubu (KUCUK_KOK sırası; kökün kendisi dahil), yoksa -1
static func _kucuk_grup(sk: Skeleton3D) -> PackedInt32Array:
	var kok: Array = []
	for nm in KUCUK_KOK:
		kok.append(sk.find_bone(nm))
	var g := PackedInt32Array()
	g.resize(sk.get_bone_count())
	for i in sk.get_bone_count():
		g[i] = -1
		var p := i
		while p >= 0:
			var k := kok.find(p)
			if k >= 0:
				g[i] = k
				break
			p = sk.get_bone_parent(p)
	return g


func _kucuk_k() -> Array:
	return [_el_k, _el_k, _bas_k]


## Dinlenme düzenlemesi: grup köklerinin altındaki kemikler köke doğru k katına (yerel konum × k: her biri köke göre
## ölçeklenir), deri bağları yeni dinlenmeye (bağ' = G'⁻¹ · G · bağ: dinlenmede deri köşesi yerinde), ağ köşeleri
## _etek_kur'da (_kucuk_ag). Bağlar model ve katsayı başına bir kez kopyalanır (GLB'nin Skin'i paylaşımlı).
func _kucuk_iskelet() -> void:
	var ks := _kucuk_k()
	if ks.min() >= 0.999:
		return
	var grp := _kucuk_grup(skel)
	var eski := {}
	for i in skel.get_bone_count():
		var g := grp[i]
		if g >= 0 and float(ks[g]) < 0.999 and skel.get_bone_name(i) != KUCUK_KOK[g]:
			eski[i] = skel.get_bone_global_rest(i)
	for i: int in eski:
		var r := skel.get_bone_rest(i)
		r.origin *= float(ks[grp[i]])
		skel.set_bone_rest(i, r)
		skel.reset_bone_pose(i)
	skel.set_meta("el_k", _el_k)
	for c in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.skin == null:
			continue
		var key := "%s|%s|%.3f|%.3f" % [ad, mi.name, _el_k, _bas_k]
		var s: Skin = _kucuk_skin.get(key)
		if s == null:
			s = mi.skin.duplicate()
			for b in s.get_bind_count():
				var bi := s.get_bind_bone(b)
				if bi < 0:
					bi = skel.find_bone(s.get_bind_name(b))
				if eski.has(bi):
					s.set_bind_pose(b, skel.get_bone_global_rest(bi).affine_inverse() * (eski[bi] as Transform3D) * s.get_bind_pose(b))
			_kucuk_skin[key] = s
		mi.skin = s


## 0.99.144 BİLEK SÖNÜMÜ (ön kol boyunun kesri): el kemiğinin KENDİSİNE bağlı ağırlığın küçülmesi el kemiğinin yerinden
## (bilek) ele doğru bu boyda 0'dan tama çıkar; parmak ve avuç kemiklerine bağlı ağırlık hep tam küçülür (kemik dinlenmeleri
## gibi). Yen ucu ve gömlek manşeti Hand'e %30–60 bağlı: yanda duran el kemiğine doğru çekilip eziliyor, bilek teni yen
## ağzını doldurmuyordu (10a/17 Nihat, el_k 0,75: uçtan bakışta bilek teni −%33, yen kenarı 3,7 mm kayık). Avuç ve parmaklar
## aynı oranda küçük kalır.
const KUCUK_BILEK := 0.15

## Köşeler (grup alt ağacına bağlı ağırlık kadar) grup köküne doğru k katına (ağ uzayında; _kucuk_iskelet'in eşi)
func _kucuk_ag(v: PackedVector3Array, bo: PackedInt32Array, we: PackedFloat32Array, bone_of: Array, m: Transform3D, ks: Array) -> void:
	var bpv := bo.size() / maxi(v.size(), 1)
	if bpv == 0:
		return
	var mi_ := m.affine_inverse()
	var grp := _kucuk_grup(skel)
	var bag_grup := {}
	var bag_kok := {}             # grubun kök kemiğine (Hand, Head) bağlı bağlar
	for b in bone_of.size():
		var bi: int = bone_of[b]
		if bi >= 0 and grp[bi] >= 0 and float(ks[grp[bi]]) < 0.999:
			bag_grup[b] = grp[bi]
			if skel.get_bone_name(bi) == KUCUK_KOK[grp[bi]]:
				bag_kok[b] = true
	var merkez: Array = []
	var eksen: Array = []         # el grubunda bilek ekseni (ön kol → el, ağ uzayı; sönümün sonunda (p − merkez)·eksen = 1)
	for nm in KUCUK_KOK:
		var kb := skel.find_bone(nm)
		merkez.append(mi_ * skel.get_bone_global_rest(kb).origin if kb >= 0 else Vector3.INF)
		var fb: int = skel.find_bone(str(nm).replace("Hand", "Forearm")) if str(nm).ends_with("Hand") else -1
		if kb >= 0 and fb >= 0:
			var d := mi_.basis * (skel.get_bone_global_rest(kb).origin - skel.get_bone_global_rest(fb).origin)
			eksen.append(d / maxf(d.length_squared() * KUCUK_BILEK, 1e-9))
		else:
			eksen.append(Vector3.ZERO)
	for i in v.size():
		var ws := [0.0, 0.0, 0.0]
		var wk := [0.0, 0.0, 0.0]
		for j in bpv:
			var w := we[i * bpv + j]
			var b := bo[i * bpv + j]
			if w > 0.0 and bag_grup.has(b):
				if bag_kok.has(b):
					wk[bag_grup[b]] += w
				else:
					ws[bag_grup[b]] += w
		var p := v[i]
		for g in 3:
			if merkez[g] == Vector3.INF:
				continue
			var sk := 1.0
			if eksen[g] != Vector3.ZERO:
				sk = smoothstep(0.0, 1.0, (v[i] - (merkez[g] as Vector3)).dot(eksen[g] as Vector3))
			var wg: float = float(ws[g]) + float(wk[g]) * sk
			if wg > 0.0:
				p += ((merkez[g] as Vector3) - v[i]) * ((1.0 - float(ks[g])) * minf(wg, 1.0))
		v[i] = p


func _kol_uzat() -> void:
	if OS.has_environment("GDERI_KOL0"):
		return
	for yan in ["L_", "R_"]:
		for nm in ["UpperarmTwist02", "Forearm", "ForearmTwist02", "Hand"]:
			var bi := skel.find_bone(yan + nm)
			if bi >= 0:
				skel.set_bone_pose_position(bi, skel.get_bone_rest(bi).origin * _kol_k)
	for z: Dictionary in _zincir:
		if z["tur"] == "kol":
			z["a"] = z["a"] * _kol_k
			z["b"] = z["b"] * _kol_k
			z["off1"] = (z["off1"] as Vector3) * _kol_k
			z["off2"] = (z["off2"] as Vector3) * _kol_k


## Geçici kol uzaması (eşya kolun eriminin dışında): kalıcı KOL_UZUN üstüne u kat, yalnız kemik konumlarıyla
func _kol_konum(z: Dictionary, u: float) -> void:
	var k := (1.0 if _o44_kol0 else _kol_k) * u
	if not z.has("kk44"):
		var l := PackedInt32Array()      # HIZ 44: kemikler bir kez aranır
		var y := skel.get_bone_name(z["kem"][0]).substr(0, 2)
		for nm in ["UpperarmTwist02", "Forearm", "ForearmTwist02", "Hand"]:
			var bi := skel.find_bone(y + nm)
			if bi >= 0:
				l.append(bi)
		z["kk44"] = l
	for bi: int in (z["kk44"] as PackedInt32Array):
		skel.set_bone_pose_position(bi, skel.get_bone_rest(bi).origin * k)


## G25b: Büro konuklarının dirseğe takılı simge eşyası (Edison'un ampulü, Newton'un elması, Sokrates'in asası...): bebeğin eli
## o noktadadır, modelin eli değil (katman 1'de kendi animasyonuyla oynar). Eşya modelin avucuna taşınır: bebeğin el
## noktasına göre konumu korunur, el kemiğine takılır (elle birlikte gider).
const DIRSEK_ESYA := ["SPK_SHAKESPEARE", "SPK_COLUMBUS", "SPK_CURIE", "SPK_GALILEO", "SPK_TESLA", "SPK_EDISON",
	"SPK_SOCRATES", "SPK_DIOGENES", "SPK_NEWTON", "SPK_EVLIYA"]

func _dirsek_esyasi_ele() -> void:
	skel.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)
	# 0.99.138: oturan konukta Rig._holding'e bakılmaz. Dirsekteki simge eşyası bebeği zaten "tutuyor" yapar (Rig ilk
	# karede işlenince) ve taşıma atlanır; ayaktakinde eşya bebeğin dirseğinde kalır, kavrama (IK) modelin elini oraya
	# götürür (Kolomb'un haritası, Shakespeare'in tüyü böyle iyi). Oturanda el kendi oturuşunda kalıyordu: Galileo'nun
	# dürbünü avuçtan 23 cm (ESYAEL taraması). Oturanın eşyası modelin eline taşınır.
	var otur := str(rig.activity).begins_with("sit")
	for z: Dictionary in _zincir:
		if z["tur"] != "kol" or (rig._holding[0 if z["yan"] == "l" else 1] and not otur):
			continue
		var el: Node3D = z["piv"][1]
		var parcalar: Array = []
		for c in el.get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).visible and not _gizli.has(c):
				parcalar.append(c)
		if parcalar.is_empty() or not el.has_meta("hand"):
			continue
		var bebek_el: Vector3 = el.global_transform * (el.get_meta("hand") as Vector3)
		var av: Array = avuc(z["yan"])
		var model_el: Vector3 = ((av[0] as Vector3) + (av[1] as Vector3)) * 0.5
		# G27: parmaklı elde eşya avucun içine (avuç ortasından avuç normali yönünde yarıçap + avuç kalınlığı; merkezi
		# oraya) ve parmaklar çevresine kapanır (G25b denetimi: "eşya açık elde"). Yarıçap eşyanın en kısa yarı boyu.
		var b: Dictionary = z.get("kv_b", {})
		if not b.is_empty():
			var kutu := AABB()
			for k in parcalar.size():
				var mi := parcalar[k] as MeshInstance3D
				var wa: AABB = mi.global_transform * mi.get_aabb()
				kutu = wa if k == 0 else kutu.merge(wa)
			var r := clampf(minf(kutu.size.x, minf(kutu.size.y, kutu.size.z)) * 0.5, 0.012, 0.045)
			var hg := skel.get_bone_global_pose(z["kem"][2])
			var n_s := (hg.basis.orthonormalized() * (Basis(b["hq0"] as Quaternion).inverse() * (b["n0"] as Vector3))).normalized()
			var av_g: Vector3 = skel.global_transform * skel.get_bone_global_pose(b["avuc_i"]).origin
			var n_w := (skel.global_basis * n_s).normalized()
			model_el = av_g + n_w * (r + Kavrama.avuc_yari(b))
			bebek_el = kutu.get_center()
			var olc := skel.global_transform.basis.get_scale().x
			Kavrama.parmak_yaz(skel, b, "guc", r / olc, olc)
			z["kv_poz"] = "sabit"
		var ba := BoneAttachment3D.new()
		ba.name = "GDeriDirsek" + str(z["yan"])
		skel.add_child(ba)
		ba.bone_idx = z["kem"][2]
		ba.global_transform = skel.global_transform * skel.get_bone_global_pose(z["kem"][2])
		for c: MeshInstance3D in parcalar:
			var g := c.global_transform
			g.origin += model_el - bebek_el
			_tasinan.append([c, el, c.transform])
			el.remove_child(c)
			ba.add_child(c)
			c.global_transform = g


## G27 BOY VE EN ölçüleri (model başına bir kez, önbellekli; iskelet uzayı, model birimi, dinlenme pozu). Köşe =
## (kemik küresel dinlenmesi × Skin bağ pozu) × köşe, baskın kemikten. Döner: bas, boyun (Head/Neck kemik y), tepe
## (Head'e ≥ %50 ağırlıklı köşelerin en üstü: şapka dahil), tepe_kafa (şapkasız kafa tepesi: KAFA_ORAN), ust (ağın en
## üstü), omuz (iki Upperarm arası), govde_x / govde_z (göğüs hizasında gövde köşelerinin yatay genişlikleri), kalca.
static var _olcu: Dictionary = {}

## Başlığı alçak ya da Head kemiği yüksek olduğundan oranla seçilemeyen başlıklı modeller (paket d56a2754; katalog
## tarifinden): tepe/Head 1,20–1,27, şapkasızlar 1,19–1,22. Bunlarda da kafa tepesi Head × oran (en çok ağın tepesi).
const SAPKALI_MODEL := ["biz_mizrakci2", "biz_okcu2", "osm_okcu", "azap2", "azap3a", "azap3b", "azap3c", "biz_saray_2", "galata_ikiz", "galata_sarapci", "latin_kaptan_c", "latin_kaptan_v",
	"latin_halk_1", "osm_cocuk", "sehzade2", "s1977_dayi", "s1977_teyze"]

static func model_olcu(sk: Skeleton3D, ad: String) -> Dictionary:
	if _olcu.has(ad):
		return _olcu[ad]
	var bas_i := sk.find_bone("Head")
	var boyun_i := sk.find_bone("NeckTwist02")
	if boyun_i < 0:
		boyun_i = sk.find_bone("NeckTwist01")
	var bas_y := sk.get_bone_global_rest(bas_i).origin.y
	var boyun_y := sk.get_bone_global_rest(maxi(boyun_i, 0)).origin.y
	var kalca_y := sk.get_bone_global_rest(sk.find_bone("Hip")).origin.y
	var lu := sk.get_bone_global_rest(sk.find_bone("L_Upperarm")).origin
	var ru := sk.get_bone_global_rest(sk.find_bone("R_Upperarm")).origin
	# Baş grubu: Head ve altındakiler (parmak yok); gövde grubu: omurga (Spine*, Pelvis) ve köprücük dışı
	var bas_grup := {}
	var govde_grup := {}
	for i in sk.get_bone_count():
		var nm := sk.get_bone_name(i)
		var p := i
		while p >= 0:
			if p == bas_i:
				bas_grup[i] = true
				break
			p = sk.get_bone_parent(p)
		if nm.begins_with("Spine") or nm == "Pelvis" or nm == "Hip" or nm == "Waist":
			govde_grup[i] = true
	var tepe := -1e9
	var ust := -1e9
	var gx := Vector2(1e9, -1e9)
	var gz := Vector2(1e9, -1e9)
	var gogus_y := lerpf(kalca_y, boyun_y, 0.72)
	var bant := (boyun_y - kalca_y) * 0.12
	for c in sk.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null:
			continue
		var skin := mi.skin
		var bx: Array = []
		var bb: PackedInt32Array = []
		for b in skin.get_bind_count():
			var bi := skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(skin.get_bind_name(b))
			bb.append(bi)
			bx.append(sk.get_bone_global_rest(maxi(bi, 0)) * skin.get_bind_pose(b))
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			# yük altında yarım yüklenmiş kaynakta yüzey dizisi boş gelebilir (QA: tam136, tam139)
			if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var bpv := bo.size() / maxi(v.size(), 1)
			if bpv == 0:
				continue
			for k in v.size():
				var en_j := 0
				var bas_w := 0.0
				var govde_w := 0.0
				for j in bpv:
					var w := we[k * bpv + j]
					if w > we[k * bpv + en_j]:
						en_j = j
					var kb := bb[bo[k * bpv + j]]
					if bas_grup.has(kb):
						bas_w += w
					if govde_grup.has(kb):
						govde_w += w
				var p: Vector3 = (bx[bo[k * bpv + en_j]] as Transform3D) * v[k]
				ust = maxf(ust, p.y)
				if bas_w >= 0.5:
					tepe = maxf(tepe, p.y)
				if govde_w >= 0.6 and absf(p.y - gogus_y) < bant:
					gx = Vector2(minf(gx.x, p.x), maxf(gx.y, p.x))
					gz = Vector2(minf(gz.x, p.z), maxf(gz.y, p.z))
	var oran: float = KAFA_ORAN_COCUK if ad in Esleme.COCUK_MODEL or ad in ["sehzade2", "osm_cocuk"] else KAFA_ORAN
	var tepe_kafa := tepe
	if tepe > bas_y * maxf(KAFA_SAPKA, oran + 0.02):
		tepe_kafa = bas_y * oran
	elif ad in SAPKALI_MODEL:
		tepe_kafa = minf(tepe, bas_y * oran)
	var o := {"bas": bas_y, "boyun": boyun_y, "tepe": tepe, "tepe_kafa": tepe_kafa, "ust": ust, "omuz": lu.distance_to(ru),
		"govde_x": gx.y - gx.x, "govde_z": gz.y - gz.x, "kalca": kalca_y}
	_olcu[ad] = o
	return o


## Gece: sahnedeki görünür güneş(ler)in (DirectionalLight3D) yere düşen enerjisi (enerji × aşağı bakış) ve ortam
## ışığı düşükse. Sahne başına bir kez (sahne örneği kimliğiyle önbellekli).
const GECE_ESIK := 0.35
const GECE_DOLGU := 0.32
const KONTUR := preload("res://assets/shaders/g_deri_kontur.gdshader")
static var _gece_s: Dictionary = {}

func _gece() -> bool:
	if OS.has_environment("GDERI_GECE0"):
		return false
	var t := get_tree()
	var sc := t.current_scene if t else null
	var sid := sc.get_instance_id() if sc else 0
	if _gece_s.has(sid):
		return _gece_s[sid]
	var gun := 0.0
	var kok: Node = sc if sc else t.root
	for n in kok.find_children("*", "DirectionalLight3D", true, false):
		var dl := n as DirectionalLight3D
		if dl.is_visible_in_tree() and not dl.sky_mode == DirectionalLight3D.SKY_MODE_SKY_ONLY:
			gun = maxf(gun, dl.light_energy * maxf(0.0, -dl.global_basis.z.y))
	var env: Environment = get_viewport().world_3d.environment if get_viewport() and get_viewport().world_3d else null
	if env == null:
		for n in kok.find_children("*", "WorldEnvironment", true, false):
			env = (n as WorldEnvironment).environment
	var amb := env.ambient_light_energy if env else 1.0
	var g := gun < GECE_ESIK and amb < 0.9
	_gece_s[sid] = g
	if g:
		print("GDERI gece dolgu sahne=%s gunes=%.2f ortam=%.2f" % [sc.scene_file_path.get_file() if sc else "?", gun, amb])
	return g


## İskelet uzayındaki nokta → gövde (rig.body) uzayı
func _govde(p: Vector3) -> Vector3:
	return rig.body.to_local(skel.to_global(p))


func _malzeme() -> void:
	var sc := olcek * kisi.scale.x * rig.body.scale.x
	var gece := _gece()
	var anahtar := "%s|%d|%s|%d|%d|%d" % [ad, roundi(sc * 20.0), Props.outlines, _ton, int(gece), _ces] + Isik.ek()
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.set_meta("birlik_yok", true)
		mi.set_meta("gderi", ad)
		for i in mi.mesh.get_surface_count():
			var k := "%s|%s|%d" % [anahtar, mi.name, i]
			var m: Material = _malz.get(k)
			if m == null:
				var src := mi.get_active_material(i) as BaseMaterial3D
				var mm: BaseMaterial3D = src.duplicate() if src else StandardMaterial3D.new()
				if _ton > 0:
					mm.albedo_color = mm.albedo_color * (Esleme.TONLAR[_ton] as Color)
				if _ces > 0 and mm.albedo_texture and mm.albedo_texture.resource_path.get_file().begins_with(ad + "_Color"):
					var cd := Cesit.doku(ad, _ces)
					if cd != null:      # yoksa kendi dokusu kalır (asla dokusuz)
						mm.albedo_texture = cd
				mm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
				mm.vertex_color_use_as_albedo = true      # 0.99.140: el teni (EL_TON) köşe renginde; rengi olmayan ağda beyaz
				mm.specular_mode = BaseMaterial3D.SPECULAR_TOON
				# 0.99.139: parıltı yarı yarıya (0,5 → 0,2). Çizgi film parıltısı güneşe dönük ten yüzeyini (avuç, el sırtı)
				# beyaza patlatıyordu: el yüzden belirgin beyaz, "eldiven gibi" (17e Fable denetimi); doku rengi tendi
				mm.metallic_specular = 0.2
				mm.roughness = 0.9
				mm.metallic = 0.0
				mm.cull_mode = BaseMaterial3D.CULL_DISABLED
				# Karakter malzemesi gibi: gölge almaz (şapka gölgesinde yüz kararmasın), hafif kenar ışığı
				mm.disable_receive_shadows = true
				mm.rim_enabled = true
				mm.rim = 0.12          # 0.99.139: 0,22 ince parmakları baştan sona açıyordu (el yüzden soluk)
				mm.rim_tint = 0.5
				Isik.uygula(mm)
				# G27 GECE DOLGU IŞIĞI (G25b denetimi 11): bebeğin düz renkleri gecede okunur kalıyor, dokulu model kara
				# siluete dönüyordu. Gece sahnesinde dokunun kendisi hafif ışır (tek malzeme, ek ışık yok).
				if gece and mm.albedo_texture != null and not mm.emission_enabled:
					mm.emission_enabled = true
					mm.emission = Color.WHITE
					mm.emission_texture = mm.albedo_texture
					mm.emission_energy_multiplier = GECE_DOLGU
					mm.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
					# G31c (DÜZELTME 5): yüzlü kadro ağı emisyonu UV2'den okur (tools/yuz/yuz.py: deri/kapak = UV, ağız içi
					# ve diş = ağız içi doku noktası, kirpik = en koyu nokta): diş bandı gecede ışımaz
					if mi.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_TEX_UV2:
						mm.emission_on_uv2 = true
				if Props.outlines and not mm.emission_enabled:
					# G31c (DÜZELTME 1): kontur gölgelendiricide; köşe başına genişlik maskesi (COLOR_0 alfası; yüz bölgesi 0)
					var o := ShaderMaterial.new()
					o.shader = KONTUR
					o.set_shader_parameter("renk", Props.OUTLINE_COLOR)
					# Kontur nesne uzayında büyür: ölçekli modelde kalınlık ölçeğe bölünür
					o.set_shader_parameter("buyume", Props.OUTLINE_WIDTH / maxf(sc, 0.01))
					mm.next_pass = o
				m = mm
				# G33e: yüzlü modelde uzak kamera ağız kontrastı (g_deri_yuz.gd uzak_malz; yalnız yüz/ağız malzemesi)
				# G35: ağız yamalı modelde yama kendi gölgelendiricisini alır, yüz olağan (toon) malzemede kalır
				if Yuz.Yama.mi_mi(mi):
					m = Yuz.Yama.malzeme(mm)
				elif Yuz.Veri.M.has(ad) and Yuz.Yama.dugum(model) == null:
					m = Yuz.uzak_malz(mm)
				if FX3E_TEN and TEN.has(ad):
					m = _ten_malz(m, TEN[ad])
				# G36: kendi gölgesi (köşe başına, iş parçacığında pişer). Köşe NUMARASIYLA okunur, anahtarında yalnız köşe sayısı vardı:
				# model ya da ağı değiştiren geçiş yenilenince eski gölge yeni ağa karışıyordu (Şehzade'nin yanağında köşeli leke,
				# Hikmet ve Nihat'ın yeni duruşunda lekeli gövde). Ağın kendi imzası girer: GLB özeti + bütün geçişler
				KisiAo.iste(m, "%s%s_%s" % [ad, Yuz.Yama.ao_ek(mi), str(mi.get_meta("ag_imza", _glb_imza(ad))).md5_text().left(12)], model, mi, i,
					not IceIz.yeni("res://assets/models/g/kadro/%s.glb" % ad))
				_malz[k] = m
			mi.set_surface_override_material(i, Yuz.uzak_kisi(m))


## Kemik indeksleri, başvuru ("kollar aşağı") pozu, zincirler, pivot listesi
func _hazirla() -> void:
	_qbs = Quaternion((rig.body.global_basis.inverse() * skel.global_basis).orthonormalized())
	_bas_i = _b["Head"]
	_boyun_i = _b["NeckTwist02"]
	_hip_i = _b["Hip"]
	_root_i = _b["Root"]
	var asagi := (_qbs.inverse() * Vector3.DOWN).normalized()
	# Bebeğin sol (-x) kolu hangi model kolu: iskelet uzayından gövde uzayına çevrilmiş omuz konumunun işaretiyle
	var l_x := _govde((_grest[_b["L_Upperarm"]] as Transform3D).origin).x
	var rig_l := rig.arm_l.position.x
	var es := {"l": "L_" if signf(l_x) == signf(rig_l) else "R_", "r": "R_" if signf(l_x) == signf(rig_l) else "L_"}
	for yan in ["l", "r"]:
		var m: String = es[yan]
		var arm: Node3D = rig.arm_l if yan == "l" else rig.arm_r
		var el: Node3D = rig.elbow_l if yan == "l" else rig.elbow_r
		var leg: Node3D = rig.leg_l if yan == "l" else rig.leg_r
		var kn: Node3D = rig.knee_l if yan == "l" else rig.knee_r
		if arm and el:
			_zincir.append(_zincir_kur("kol", [arm, el, el.get_node_or_null("Wrist")], [m + "Upperarm", m + "Forearm", m + "Hand"], asagi, yan))
		if leg and kn:
			_zincir.append(_zincir_kur("bacak", [leg, kn, kn.get_node_or_null("Ankle")], [m + "Thigh", m + "Calf", m + "Foot"], asagi, yan))
	_kol_uzat()
	_omuz_genislet()
	_el_hazirla()
	_pivs = [rig.head]
	for z: Dictionary in _zincir:
		for p in z["piv"]:
			if p != null:
				_pivs.append(p)
	_snap.resize(_pivs.size() * 4 + 1)
	_ayak_taban = (_grest[_b["L_Foot"]] as Transform3D).origin.y
	_kalca_m = (_grest[_hip_i] as Transform3D).origin.y
	_kalca_r = rig.leg_l.position.y if rig.leg_l else 0.66
	# Katman 2'de dinlenmeye çekilecekler: animasyonun dokunduğu, zincirde olmayan kemikler
	var zk := {}
	for z: Dictionary in _zincir:
		for i in z["kem"]:
			zk[i] = true
	zk[_bas_i] = true
	# G31: yüz kemikleri dinlenmeye çekilmez (g_deri_yuz yazar)
	for i in skel.get_bone_count():
		if Yuz.yuz_kemigi(skel.get_bone_name(i)):
			zk[i] = true
	# G27 (DÜZELTME 2): parmak ve avuç kemikleri dinlenmeye çekilmez (rahat el ve kavrama pozu ayrı yazılır, kalır)
	for i in skel.get_bone_count():
		if _parmak_kemigi(skel.get_bone_name(i)):
			zk[i] = true
	for i in skel.get_bone_count():
		if not zk.has(i):
			_yazilan.append(i)
			_yazilan_q.append(skel.get_bone_rest(i).basis.get_rotation_quaternion())
	# W19 K1: alt beden (_w2 ile karışır): bacak zincirleri ve zincir dışı alt kemikler (Pelvis, bacak bükülmeleri); gövde
	# (Waist, omurga, boyun, köprücük), baş, kol zinciri ve burulma kemikleri _w2k ile (kolun omzu kolla birlikte döner)
	_alt_kem = {}
	for z: Dictionary in _zincir:
		if z["tur"] == "bacak":
			for i in z["kem"]:
				_alt_kem[i] = true
	for i in _yazilan:
		var nm := skel.get_bone_name(i)
		if not (nm.begins_with("Spine") or nm.begins_with("Neck") or nm.contains("Clavicle") or nm == "Waist" \
				or _kol_kemigi(nm)):
			_alt_kem[i] = true
	_hip_rest_p = skel.get_bone_rest(_hip_i).origin
	_boyun_q = Quaternion((_grest[_boyun_i] as Transform3D).basis.orthonormalized())
	_bas_rest_q = Quaternion((_grest[_bas_i] as Transform3D).basis.orthonormalized())


func _zincir_kur(tur: String, piv: Array, adlar: Array, asagi: Vector3, yan: String) -> Dictionary:
	var kem: Array = []
	for a in adlar:
		kem.append(_b[a])
	var g0: Transform3D = _grest[kem[0]]
	var g1: Transform3D = _grest[kem[1]]
	var g2: Transform3D = _grest[kem[2]]
	var yon := (g1.origin - g0.origin).normalized()
	var q := Quaternion(yon, asagi)
	var d: Array = []
	for i in 3:
		d.append(q * Quaternion((_grest[kem[i]] as Transform3D).basis.orthonormalized()))
	var par := skel.get_bone_parent(kem[0])
	return {"tur": tur, "yan": yan, "piv": piv, "kem": kem, "d": d,
		"par_q": Quaternion((_grest[par] as Transform3D).basis.orthonormalized()),
		"s": g0.origin, "a": g0.origin.distance_to(g1.origin), "b": g1.origin.distance_to(g2.origin),
		"off1": skel.get_bone_rest(kem[1]).origin, "off2": skel.get_bone_rest(kem[2]).origin,
		# El kemiğinin kendi uzayında önkol doğrultusu (avucun yönü)
		"el_yon": g2.basis.orthonormalized().inverse() * (g2.origin - g1.origin).normalized()}


## Modelin doğal yürüme/koşu hızı (model birimi/sn): basan ayağın geriye kayma hızı (animasyon yerinde)
func _dogal_hiz() -> void:
	if not _hiz.has(ad):
		_hiz[ad] = _olc_anim()
		if OS.has_environment("GDERI_DBG"):
			print("GDERI olcu %s walk=%.3f run=%.3f hip=%s" % [ad, _hiz[ad][0], _hiz[ad][1], str(_hiz[ad][2])])
	var o: Array = _hiz[ad]
	_v_walk = o[0]
	_v_run = o[1]
	_hip_ort = o[2]


## W19Y (plan adım 9) DÖNGÜ DÜZELTMESİ, çalışma zamanında (kaynak GLB'lere, Fatih'inkine de dokunulmaz; paylaşılan Animation
## kaynağında bir kez, meta ile). Godot'nun glTF içe aktarması Tripo kliplerine (anahtarlar 1/30'dan başlıyor) t=0'a ikinci
## anahtarın kopyasını ekliyor ve uzunluğu son anahtara eşitliyor: kapalı döngülü walk her turda 1/30 sn donuyor (2,3667),
## açık döngülü run son kareden ilk kareye bir kare aralığını atlıyor (Hip'e göre el/önkol adımı dikişte ortancanın 4,9-5,9
## katı; klip_dongu, 158 modelin hepsinde). Her izde t<DT anahtarları atılır, kalanlar DT öne kayar, t=0'a DT'deki değer
## yazılır; döngü açıksa (ilk ve son poz farklı) uzunluk = son + DT. Son anahtarlar BÜKÜLMEZ (w18 B: bükme hareketi bozuyor).
## Hip'in yatay kök kayması boyun KOK_KAYMA_EN'inden büyükse (yerinde olmayan klip: Fatih'in yeniden üretilen walk/run'ı
## 1,98/3,80 boy ilerleyip başa ışınlanıyor, ölçülen doğal hızı 0,07 m/sn: walk 2,2 hız tavanında) doğrusal çıkarılır.
const DONGU_DT := 1.0 / 30.0
const KOK_KAYMA_EN := 0.05
## f43 KÖK KAYMASI İSKELET UZAYINDA (inceleme: Fatih "çömelik, geniş dizli, emekler gibi"; yürürken her 2,3 sn'de bir bacak
## 45 cm yana açılıyordu). Tripo kliplerinde Root kemiği de dönüyor (walk'ta 5,2°; bütün kadroda aynı iz). Fatih'in kök
## kaymalı walk'ında Hip izinin (Root uzayında) yanal değerleri bu dönüşün 1,57 birimlik ileri kaymayı yana çevirmesini
## dengeliyor: ham klipte kalçanın iskelet uzayındaki yanal yolu 0,031 birim (6 cm). Kayma Root'un DİNLENME dönüşüyle Hip
## izinden çıkarılınca denge bozuluyor, kalan yanal salınım 0,19 birim (36 cm; klibin ikinci yarısında kalça ve iki ayak
## birlikte yana kayıyor, basan ayak kilitli kalınca öbür bacak yana açılıyordu). Şimdi kayma her anahtarda Root'un o
## anki (animasyondaki) dönüşüyle iskelet uzayında çıkarılır: kalçanın yolu ham klibinki eksi doğrusal kayma.
## GDERI_KOKDON0=1: eskisi (dinlenme dönüşüyle)
static var _kokdon := not OS.has_environment("GDERI_KOKDON0")

func _dongu_duzelt(an: Animation, an_ad: String) -> void:
	if an == null or an.has_meta("gderi_dongu"):
		return
	an.set_meta("gderi_dongu", true)
	# Önkoşul: dönüş izlerinin çoğunda 0 ve DT'deki anahtar özdeş (içe aktarmanın eklediği kopya)
	var ozdes := 0
	var say := 0
	for i in an.get_track_count():
		if an.track_get_type(i) != Animation.TYPE_ROTATION_3D or an.track_get_key_count(i) < 3:
			continue
		say += 1
		if absf(an.track_get_key_time(i, 0)) < 0.0001 and absf(an.track_get_key_time(i, 1) - DONGU_DT) < 0.0001 \
				and (an.track_get_key_value(i, 0) as Quaternion).angle_to(an.track_get_key_value(i, 1)) < 0.0002:
			ozdes += 1
	var kaydir := say > 0 and ozdes * 2 >= say
	var hip_iz := -1
	for i in an.get_track_count():
		var ty := an.track_get_type(i)
		if ty == Animation.TYPE_POSITION_3D and str(an.track_get_path(i)).ends_with(":Hip"):
			hip_iz = i
		if not kaydir or (ty != Animation.TYPE_ROTATION_3D and ty != Animation.TYPE_POSITION_3D and ty != Animation.TYPE_SCALE_3D):
			continue
		var n := an.track_get_key_count(i)
		if n < 2:
			continue
		var v0: Variant
		if ty == Animation.TYPE_ROTATION_3D:
			v0 = an.rotation_track_interpolate(i, DONGU_DT)
		elif ty == Animation.TYPE_POSITION_3D:
			v0 = an.position_track_interpolate(i, DONGU_DT)
		else:
			v0 = an.scale_track_interpolate(i, DONGU_DT)
		var zaman: Array = []
		var deger: Array = []
		for k in n:
			var t := an.track_get_key_time(i, k)
			if t > DONGU_DT - 0.0001:
				zaman.append(t - DONGU_DT)
				deger.append(an.track_get_key_value(i, k))
		if zaman.is_empty() or float(zaman[0]) > 0.0001:
			zaman.push_front(0.0)
			deger.push_front(v0)
		while an.track_get_key_count(i) > 0:
			an.track_remove_key(i, 0)
		for k in zaman.size():
			an.track_insert_key(i, zaman[k], deger[k])
	# Hip kök kayması: iz Hip'in ebeveyni (Root, z yukarı) uzayında; iskelet uzayında yatay bileşen, boya (baş kemiği) göre
	if hip_iz >= 0 and an.track_get_key_count(hip_iz) >= 2:
		var m := an.track_get_key_count(hip_iz)
		var t0 := an.track_get_key_time(hip_iz, 0)
		var t1 := an.track_get_key_time(hip_iz, m - 1)
		var par := skel.get_bone_parent(_hip_i)
		var pb: Basis = (_grest[par] as Transform3D).basis if par >= 0 else Basis.IDENTITY
		var d := pb * ((an.track_get_key_value(hip_iz, m - 1) as Vector3) - (an.track_get_key_value(hip_iz, 0) as Vector3))
		var boy := maxf((_grest[_b["Head"]] as Transform3D).origin.y, 0.01)
		# f43: Root'un dönüş izi varsa her anahtarın Root dönüşü (iskelet uzayında); yoksa dinlenme dönüşü (eskisi gibi)
		var kok_iz := -1
		if _kokdon and par >= 0:
			for i in an.get_track_count():
				if an.track_get_type(i) == Animation.TYPE_ROTATION_3D and an.track_get_key_count(i) >= 2 \
						and str(an.track_get_path(i)).ends_with(":" + skel.get_bone_name(par)):
					kok_iz = i
		var pbt: Array = []
		if kok_iz >= 0:
			var ppar := skel.get_bone_parent(par)
			var pp: Basis = (_grest[ppar] as Transform3D).basis if ppar >= 0 else Basis.IDENTITY
			var rs := skel.get_bone_rest(par).basis.get_scale()
			for k in m:
				pbt.append(pp * (Basis(an.rotation_track_interpolate(kok_iz, an.track_get_key_time(hip_iz, k)).normalized()) * Basis.from_scale(rs)))
			d = (pbt[m - 1] as Basis) * (an.track_get_key_value(hip_iz, m - 1) as Vector3) - (pbt[0] as Basis) * (an.track_get_key_value(hip_iz, 0) as Vector3)
		if Vector2(d.x, d.z).length() > KOK_KAYMA_EN * boy and t1 > t0:
			push_warning("GDERI %s/%s: Hip kök kayması %.2f boy doğrusal çıkarıldı (kaynak klip yerinde değil)" % [ad, an_ad, Vector2(d.x, d.z).length() / boy])
			# AÇIK DÖNGÜDE (run) klibin yolu son anahtarda bitmez: son -> ilk aralığın yolu da vardır ve ilk anahtar δ kadar sonraya
			# alınır (_dikis_zamanla). Yalnız anahtarlar arasındaki yol çıkarılınca Fatih'in kalçası her turda bir karede 6,3 cm
			# atlıyordu. Dikişteki hız iki komşu aralığınkinin ortası sayılır. GDERI_KOKDIKIS0=1: eskisi
			var de := _dikis_payi(an, t1) if kaydir and not _kokdikis0 and not _dikis0 and _acik_dongu(an, t1) else -1.0
			if de >= 0.0:
				var yp := func(k: int) -> Vector3: return (pbt[k] if kok_iz >= 0 else pb) * (an.track_get_key_value(hip_iz, k) as Vector3)
				var v_son: Vector3 = (yp.call(m - 1) - yp.call(m - 2)) / maxf(an.track_get_key_time(hip_iz, m - 1) - an.track_get_key_time(hip_iz, m - 2), 0.001)
				var v_ilk: Vector3 = (yp.call(1) - yp.call(0)) / maxf(an.track_get_key_time(hip_iz, 1) - t0 - de * DONGU_DT, 0.001)
				d += (v_son + v_ilk) * 0.5 * (1.0 + de) * DONGU_DT
			var dy := pb.inverse() * Vector3(d.x, 0.0, d.z)
			for k in m:
				var w := (an.track_get_key_time(hip_iz, k) - t0) / (t1 - t0)
				if de >= 0.0:
					w = (an.track_get_key_time(hip_iz, k) - t0 + (de * DONGU_DT if k == 0 else 0.0)) / (t1 - t0 + DONGU_DT)
				if kok_iz >= 0:
					# f43: iskelet uzayında çıkarılır, anahtarın kendi Root dönüşüyle Hip izine geri çevrilir
					var bk: Basis = pbt[k]
					var gk := bk * (an.track_get_key_value(hip_iz, k) as Vector3) - Vector3(d.x, 0.0, d.z) * w
					an.track_set_key_value(hip_iz, k, bk.inverse() * gk)
				else:
					an.track_set_key_value(hip_iz, k, (an.track_get_key_value(hip_iz, k) as Vector3) - dy * w)
	if not kaydir:
		return
	var acik := false
	var son := 0.0
	for i in an.get_track_count():
		var ty := an.track_get_type(i)
		var n := an.track_get_key_count(i)
		if n < 2 or (ty != Animation.TYPE_ROTATION_3D and ty != Animation.TYPE_POSITION_3D and ty != Animation.TYPE_SCALE_3D):
			continue
		son = maxf(son, an.track_get_key_time(i, n - 1))
		var a: Variant = an.track_get_key_value(i, 0)
		var b: Variant = an.track_get_key_value(i, n - 1)
		if ty == Animation.TYPE_ROTATION_3D:
			acik = acik or (a as Quaternion).angle_to(b) > 0.0035
		elif ty == Animation.TYPE_POSITION_3D:
			acik = acik or (a as Vector3).distance_to(b) > 0.002
	an.length = son + (DONGU_DT if acik else 0.0)
	if acik:
		an.set_meta("gderi_dikis_son", son)


## W19Y (adım 9) AÇIK DÖNGÜ DİKİŞİ: kaynak run klibinin ilk karesi zamanda yanlış yerde. Basan ayak (dikiş sağ ayağın
## basışının ortasında) son aralıkta (son -> ilk) 6,6-7,6 m/sn, ilk aralıkta (ilk -> 2.) 2,1-2,4 m/sn, basışın geri kalanında
## 3,5-4,7 gidiyor; kollar da öyle (L_Forearm son->ilk 28°, ilk->2. 1,8°; el adımı dikişte ortancanın 2,1 katı, sonra 0,83):
## kare eksik değil (çeyrek periyot 9,4 kare, 38 kare döngü tutarlı), hareket dikişe yığılmış (w19 y: basan ayağın klip
## içi hız profili ve 30 fps anahtar adımı / ortanca ölçümü). İlk anahtar (bütün izlerde aynı) DONGU_DT'nin δ'sı kadar sonraya alınır: son -> ilk aralığı (1 + δ)·DT,
## ilk -> 2. aralığı (1 - δ)·DT olur; δ iki aralıktaki kol/bacak dönüş toplamını eşitleyen değer (biz_erkek4 run 0,47).
## Poz değerleri DEĞİŞMEZ (bükme yok; w18 B'nin son 8 anahtarı bükmesi reddedildi), yalnız bir anahtarın zamanı. Godot'nun
## döngü aradeğeri ilk anahtar 0'da değilse sondan ilke sarar (Animation::_interpolate, loop_wrap). Doğal hız ölçüsünden
## (_olc_anim) SONRA yapılır: basan ayağın hız ortancası dikişteki iki örnek yer değiştirince run'da %2-4 yükseliyor
## (biz_kadin2 4,63 -> 4,80 m/sn; oynatma hızı ve G34'ün ayak kilidi bu ölçüye göre), dikiş onarımı oynatma hızını değiştirmesin
const DIKIS_KEMIK := ["L_Upperarm", "R_Upperarm", "L_Forearm", "R_Forearm", "L_Thigh", "R_Thigh", "L_Calf", "R_Calf"]
## δ üst sınırı: ilk aralık en az 0,4·DT kalsın (iki aralığın hızı eşitlenince bile)
const DIKIS_KAYDIR_EN := 0.6
## Bundan küçük δ'da dokunulmaz (döngüsü zaten düzgün klip; boşta kliplerinde iki aralık da ~0)
const DIKIS_KAYDIR_AZ := 0.1
static var _dikis0 := OS.has_environment("GDERI_DIKIS0")
static var _kokdikis0 := OS.has_environment("GDERI_KOKDIKIS0")

## Döngünün son pozu ilk pozundan farklı mı
func _acik_dongu(an: Animation, son: float) -> bool:
	for i in an.get_track_count():
		if an.track_get_type(i) == Animation.TYPE_ROTATION_3D and an.track_get_key_count(i) >= 2 \
				and an.rotation_track_interpolate(i, 0.0).angle_to(an.rotation_track_interpolate(i, son)) > 0.0035:
			return true
	return false

## İlk anahtarın δ'sı (0: dokunulmaz)
func _dikis_payi(an: Animation, son: float) -> float:
	var d_son := 0.0
	var d_ilk := 0.0
	for i in an.get_track_count():
		if an.track_get_type(i) != Animation.TYPE_ROTATION_3D or an.track_get_key_count(i) < 3:
			continue
		if not str(an.track_get_path(i)).get_slice(":", 1) in DIKIS_KEMIK:
			continue
		var q0 := an.rotation_track_interpolate(i, 0.0)
		d_son += an.rotation_track_interpolate(i, son).angle_to(q0)
		d_ilk += q0.angle_to(an.rotation_track_interpolate(i, DONGU_DT))
	if d_son + d_ilk < 0.0001:
		return 0.0
	var de := clampf((d_son - d_ilk) / (d_son + d_ilk), 0.0, DIKIS_KAYDIR_EN)
	return 0.0 if de < DIKIS_KAYDIR_AZ else de

func _dikis_zamanla(an: Animation, an_ad: String) -> void:
	if an == null or _dikis0 or not an.has_meta("gderi_dikis_son") or an.has_meta("gderi_dikis"):
		return
	an.set_meta("gderi_dikis", true)
	var de := _dikis_payi(an, float(an.get_meta("gderi_dikis_son")))
	if de <= 0.0:
		return
	for i in an.get_track_count():
		var ty := an.track_get_type(i)
		if (ty != Animation.TYPE_ROTATION_3D and ty != Animation.TYPE_POSITION_3D and ty != Animation.TYPE_SCALE_3D) \
				or an.track_get_key_count(i) < 2 or absf(an.track_get_key_time(i, 0)) > 0.0001 \
				or an.track_get_key_time(i, 1) <= de * DONGU_DT + 0.0001:
			continue
		var v: Variant = an.track_get_key_value(i, 0)
		an.track_remove_key(i, 0)
		an.track_insert_key(i, de * DONGU_DT, v)
	if OS.has_environment("GDERI_DBG"):
		print("GDERI dikis %s/%s δ=%.2f" % [ad, an_ad, de])


## ---------------------------------------------------------------------------------------------------------------------
## G37 DİK GÖVDE (sahibi: "geriye yaslanık duruyorlar"). Ölçü (kadro GLB'leri): dinlenme pozunda kalça bileklerin 8-16 cm önünde,
## omuzlar kalçadan geride (kalça -> omuz ortası nihat2 -9,3°, buro_riza -7,7°, asker_yeniceri -7,2°, biz_kesis -5,4°): iki eğim
## birbirini dengeliyor. Tripo'nun boşta/yürüme klipleri bacakları dikleştiriyor ama gövdenin dinlenmedeki geriye payını bırakıyor
## (nihat2 idle -8,7°): omuzlar topuğun 6 cm gerisinde. Model onarımı, çalışma zamanında: geriye yatıklığın eşiği aşan kısmı belde
## (Waist) ve omurgada (Spine01) yarı yarıya geri alınır; boyun ve köprücükler aynı açıyla geri döner (baş, bakış ve kolların
## yönü DEĞİŞMEZ, yalnız omuzlarla birlikte öne gelirler). Dinlenme pozu (katman 2) ve kliplerin izleri (katman 1) aynı eşikle:
## iki katmanda gövde aynı dikey. Öne eğik modele/klibe dokunulmaz (δ >= 0). GDERI_DIK0=1: eskisi
static var _dik0 := OS.has_environment("GDERI_DIK0")
const DIK_DUR := -0.02      # ayakta en çok bu kadar geri (rad, -1,1°)
const DIK_YURU := 0.03      # yürürken/koşarken en az bu kadar öne
const DIK_EN := 0.2
## Boşta klibi 15 sn'de bir ortalamadan 3,5° geri, 4,5° öne sallanıyor (bütün modellerde aynı): geri ucunda omuzlar 4,5° geride kalıp
## kişi "geriye yaslanık" okunuyordu. Geri yatış bu sınırda yumuşakça durur, öne salınım aynı kalır
const DIK_GERI := -0.035
const DIK_KEMIK := ["Waist", "Spine01", "NeckTwist01", "L_Clavicle", "R_Clavicle"]
var _dik_d := 0.0             # dinlenmeye uygulanan düzeltme (rad; profil önbelleğinin anahtarında)
var _dik_g := {}              # onarımdan ÖNCEKİ dinlenmede kemiğin ebeveyninin küresel dönüşü (klip izleri aynı eksende)
var _dik_on := Vector3.ZERO   # modelin önü (iskelet uzayı)
var _sirt: RefCounted         # G44: modelin dik duruş alanı (Durus; yoksa null)
var _yat_d := -Vector2.ONE    # G44: sırtın ve karnın kalçadan derinliği (Durus.derin), modelin inişi (dünya)
var _yat_in := 0.0

func _dik_govde() -> void:
	if _dik0:
		return
	var ix := {}
	for n in DIK_KEMIK + ["Hip", "L_Thigh", "R_Thigh", "L_Upperarm", "R_Upperarm", "L_Foot", "R_Foot", "L_ToeBase", "R_ToeBase"]:
		ix[n] = skel.find_bone(n)
		if int(ix[n]) < 0:
			return
	var o := func(n: String) -> Vector3: return skel.get_bone_global_rest(ix[n]).origin
	var f: Vector3 = o.call("L_ToeBase") - o.call("L_Foot") + o.call("R_ToeBase") - o.call("R_Foot")
	f.y = 0.0
	if f.length() < 0.001:
		return
	_dik_on = f.normalized()
	for n: String in DIK_KEMIK:
		_dik_g[n] = Quaternion(skel.get_bone_global_rest(skel.get_bone_parent(ix[n])).basis.orthonormalized())
	var g: Vector3 = (o.call("L_Upperarm") + o.call("R_Upperarm") - o.call("L_Thigh") - o.call("R_Thigh")) * 0.5
	_dik_d = clampf(DIK_DUR - atan2(g.dot(_dik_on), g.y), 0.0, DIK_EN)
	if _dik_d < 0.002:
		_dik_d = 0.0
		return
	for n: String in DIK_KEMIK:
		var r := skel.get_bone_rest(ix[n])
		var q := _dik_ek(n, _dik_d)
		skel.set_bone_rest(ix[n], Transform3D(Basis(q) * r.basis, r.origin))
		skel.set_bone_pose_rotation(ix[n], (q * skel.get_bone_pose_rotation(ix[n])).normalized())


## Kemiğin yerel dönüşünün önüne gelen ek (ebeveyninin dinlenme çerçevesinde): bel ve omurgada d/2 öne, boyun ve köprücükte d geri
func _dik_ek(n: String, d: float) -> Quaternion:
	var pq: Quaternion = _dik_g[n]
	var a := d * 0.5 if n in ["Waist", "Spine01"] else -d
	return (pq.inverse() * Quaternion(Vector3.UP.cross(_dik_on).normalized(), a) * pq).normalized()


## Kliplerin izleri (paylaşılan Animation kaynağında bir kez, meta ile): klibin kendi ortalama eğikliğinden
func _dik_klip() -> void:
	if _dik0 or _dik_g.is_empty():
		return
	for an_ad in ap.get_animation_list():
		var an := ap.get_animation(an_ad)
		if an.has_meta("gderi_dik"):
			continue
		var iz := _klip_iz(an)
		var top := 0.0
		var N := 24 if an_ad == "idle" else 16
		var eg := PackedFloat32Array()
		for k in N:
			var t := an.length * (float(k) + 0.5) / N
			var gv := Vector3.ZERO
			for y in ["L_", "R_"]:
				gv += (_klip_fk(an, iz, t, y + "Upperarm") - _klip_fk(an, iz, t, y + "Thigh")) * 0.5
			eg.append(atan2(gv.dot(_dik_on), gv.y))
			top += eg[k]
		var d := clampf((DIK_YURU if an_ad in ["walk", "run"] else DIK_DUR) - top / N, 0.0, DIK_EN)
		an.set_meta("gderi_dik", d)
		if OS.has_environment("GDERI_DBG"):
			print("GDERI dik %s/%s ort=%.1f° d=%.1f° (dinlenme %.1f°)" % [ad, an_ad, rad_to_deg(top / N), rad_to_deg(d), rad_to_deg(_dik_d)])
		var sinir: bool = an_ad == "idle" and Array(eg).min() + d < DIK_GERI
		if d < 0.002 and not sinir:
			continue
		for n: String in DIK_KEMIK:
			if not iz.has(n + "|r"):
				continue
			var q := _dik_ek(n, d)
			var i: int = iz[n + "|r"]
			for k in an.track_get_key_count(i):
				if sinir:
					var u := fposmod(an.track_get_key_time(i, k) / an.length * N - 0.5, float(N))
					var e := lerpf(eg[int(u) % N], eg[(int(u) + 1) % N], u - floorf(u)) + d
					var x := DIK_GERI - e
					q = _dik_ek(n, d + (x + sqrt(x * x + 0.0001)) * 0.5)
				an.track_set_key_value(i, k, (q * (an.track_get_key_value(i, k) as Quaternion)).normalized())


## Klipte t anında kemiğin iskelet uzayındaki yeri (izlerden; AnimationPlayer oynatılmaz)
func _klip_fk(an: Animation, iz: Dictionary, t: float, kemik: String) -> Vector3:
	var i := skel.find_bone(kemik)
	var p := Vector3.ZERO
	while i >= 0:
		var n := skel.get_bone_name(i)
		var r := skel.get_bone_rest(i)
		var o := an.position_track_interpolate(iz[n + "|p"], t) if iz.has(n + "|p") else r.origin
		var q := an.rotation_track_interpolate(iz[n + "|r"], t) if iz.has(n + "|r") else r.basis.get_rotation_quaternion()
		p = o + q * p
		i = skel.get_bone_parent(i)
	return p


## Model başına bir kez: doğal yürüme/koşu hızı (basan ayağın temasın ortasındaki geriye kayma hızının ortancası) ve
## her animasyonun Hip yatay ötelemesinin ortalaması (dinlenmeye göre; yalnız bu sabit fark çıkarılır, adım içindeki
## salınım kalır: kalça ileri-geri gitmezse basan ayak kayar)
func _olc_anim() -> Array:
	var vs: Array = [0.9 / 1.8, 2.2 / 1.8]
	var ort := {}
	var ayaklar := [_b["L_Foot"], _b["R_Foot"]]
	var hip_r: Vector3 = (_grest[_hip_i] as Transform3D).origin
	var omz := [_b["L_Upperarm"], _b["R_Upperarm"]]
	var omuz_r: Vector3 = ((_grest[omz[0]] as Transform3D).origin + (_grest[omz[1]] as Transform3D).origin) * 0.5 - hip_r
	for an_ad in ap.get_animation_list():
		var an := ap.get_animation(an_ad)
		ap.play(an_ad)
		var n := 64
		var dt := an.length / n
		var izler: Array = [[], []]
		var hs := Vector3.ZERO
		var h_en := Vector2(1e9, 1e9)
		var h_cok := Vector2(-1e9, -1e9)
		var hip_iz: Array = []
		var ust := PackedFloat32Array()
		# W19 FX-B: yürüyüş/koşu klibinde uylukların öne-arka açı farkı (R - L), kol salınımının evresi için (_kol_salla)
		var fz := PackedFloat32Array()
		var fz_ol := _fxb and an_ad in ["walk", "run"]
		var fz_on := (_qbs.inverse() * Vector3.BACK).normalized()
		var fz_as := (_qbs.inverse() * Vector3.DOWN).normalized()
		for s in n + 1:
			ap.seek(s * dt, true)
			if fz_ol and s < n:
				var vl := skel.get_bone_global_pose(_b["L_Calf"]).origin - skel.get_bone_global_pose(_b["L_Thigh"]).origin
				var vr := skel.get_bone_global_pose(_b["R_Calf"]).origin - skel.get_bone_global_pose(_b["R_Thigh"]).origin
				fz.append(atan2(vr.dot(fz_on), vr.dot(fz_as)) - atan2(vl.dot(fz_on), vl.dot(fz_as)))
			var hg := skel.get_bone_global_pose(_hip_i).origin
			var h := hg - hip_r
			hs += Vector3(h.x, 0.0, h.z)
			hip_iz.append(Vector3(h.x, 0.0, h.z))
			h_en = Vector2(minf(h_en.x, h.x), minf(h_en.y, h.z))
			h_cok = Vector2(maxf(h_cok.x, h.x), maxf(h_cok.y, h.z))
			var u := (skel.get_bone_global_pose(omz[0]).origin + skel.get_bone_global_pose(omz[1]).origin) * 0.5 - hg - omuz_r
			ust.append(absf(u.x))
			for f in 2:
				izler[f].append(skel.get_bone_global_pose(ayaklar[f]).origin)
		ort[an_ad] = hs / float(n + 1)
		if fz.size() == n:
			# W19 FX-B: baskın harmonik (Tripo walk klibinde döngüde iki çift adım var: birinci harmonik zayıf): fark ~
			# cos(2π h konum / uzunluk - evre); evre 0'da sağ uyluk en önde
			var en_g := -1.0
			for h in range(1, 4):
				var fc := 0.0
				var fs := 0.0
				for s in n:
					fc += fz[s] * cos(TAU * h * s / n)
					fs += fz[s] * sin(TAU * h * s / n)
				var g := 2.0 * sqrt(fc * fc + fs * fs) / n
				if g > en_g:
					en_g = g
					ort["@faz_" + an_ad] = atan2(fs, fc)
					ort["@fazh_" + an_ad] = h
					ort["@fazg_" + an_ad] = g
		# W19 adım 12 (tepki klibi seçimi, model birimi): kalçanın XZ yolunun genişliği; omuz ortasının kalçaya göre
		# dinlenmeden öne/arkaya (+X: model öne bakar) kayması, n + 1 örnekte (klipte kalça kilitli: kalan omuz kayması bu)
		ort["@yol_" + an_ad] = (h_cok - h_en).length()
		ort["@ust_" + an_ad] = ust
		# G34: kök hareketi gömülü animasyon (yeniden üretilen Fatih: yürüyüşte kalça bir döngüde 1,5 birim ileri gidip
		# başa dönüyordu; ortalaması çıkarılınca gövde her adımda ±0,75 birim öne-arkaya fırlıyordu): kalça yatayda sabitlenir
		ort["@kok_" + an_ad] = (h_cok - h_en).length() > 0.25
		if ort["@kok_" + an_ad]:
			# Ayak izleri kalçaya göre (yerinde yürüyüş gibi): basan ayağın geri kayma hızı buradan ölçülür
			for f in 2:
				for s in n + 1:
					izler[f][s] = (izler[f][s] as Vector3) - (hip_iz[s] as Vector3)
		for f in 2:
			var am := 1e9
			for p: Vector3 in izler[f]:
				am = minf(am, p.y)
			ort["@ayak_%s_%d" % [an_ad, ayaklar[f]]] = am
			# G34: basma maskesi (döngünün 64 diliminde ayak en alçak noktasının 1,2 birim-cm içinde mi): yürüyüşte basma
			# animasyonun zamanından okunur (düşük kare hızında en alçak an kaçırılıyor, ayak hiç basmıyordu)
			var mk := PackedByteArray()
			mk.resize(n)
			for s in n:
				mk[s] = 1 if (izler[f][s] as Vector3).y < am + 0.012 else 0
			if _maske37:
				_maske_kapat(mk)
				if _inis37 and an_ad in ["walk", "run"]:
					_maske_kirp(mk, izler[f])
			ort["@basma_%s_%d" % [an_ad, ayaklar[f]]] = mk
		var k := ["walk", "run"].find(an_ad)
		if k < 0:
			continue
		var hizlar: Array = []
		for f in 2:
			var iz: Array = izler[f]
			var miny := 1e9
			for p: Vector3 in iz:
				miny = minf(miny, p.y)
			for s in n:
				var a: Vector3 = iz[s]
				var b: Vector3 = iz[s + 1]
				if a.y < miny + 0.006 and b.y < miny + 0.006:
					hizlar.append(Vector2(b.x - a.x, b.z - a.z).length() / dt)
		if hizlar.size() >= 3:
			hizlar.sort()
			vs[k] = hizlar[hizlar.size() / 2]
	ap.stop()
	return [vs[0], vs[1], ort]


## G37 anahtarları: kapatma değişkenleri pişmiş kalabalığın önbellek tuzuna girer (GDeriPisir.tuz)
static func g37_anahtar() -> String:
	var s := "g37"
	for a in ["DIK", "DURUS", "ERIM", "MASKE", "TABAN", "KALKIS", "BIRAK", "OTUR", "INIS", "DEVAM", "KALCAILK", "DONHIZ", "UZAKTABAN", "KOSUEVRE",
			"BEL", "TIP", "EYLEM", "BACAKGEC", "IKITABAN", "DONYAY", "UCUS", "KADANS", "BASUFUK", "YURUDON", "ONCU", "OTURBEL", "KESIK", "SERIT", "YOL",
			"YEREIN", "TIRMAN", "CANLI", "SEKME", "DONADIM", "BAGDAS", "KALKGEC", "LEKEYUZ", "YATOTUR", "ITIS", "DONSABIT", "ADIMYUK", "DONKADANS", "YONGOR",
			"ITKI", "EGIL", "PARMAKDUZ", "OTURESYA", "KOLKALKAN", "KALKANKOSU", "IDEALYON", "HAMLE", "GOVDEKAT", "ELDILI", "KOLEN", "ALTKUCAK", "KALASKENAR",
			"OMUZYUM", "KIVIRDUZ", "OKUSALLA", "GOGUSDON", "KOSUEL", "SALLA43", "HALAT", "DIRSEKARA", "ONDEKAVUS", "HALATCEK", "YAPRAKUST", "DIRSEKUC",
			"BILEKEN", "BILEKGOZ", "HALATGOVDE", "OMUZDUZ", "DISYEN", "DUZKALAN", "DIZYON", "ADIMGOR", "DURGEC", "POZDEVIR", "ISSON", "BKIS", "KOKDIKIS", "SAVUR", "DURIN", "SARKEL", "CANOMUZ", "DIZDIN",
			"ADIMTOPUK", "AGIRLIK", "BEKLE", "TOPUKGEC", "INERAYAK", "ADIMBOY", "KIRPHEP", "KALKADIM", "KOSINIS", "TEMAS", "SANDIKALT", "DAVUL", "DIRSEKKAT", "ISAGIR", "EGIMDUR", "EGIMTABAN", "YOKUS", "DIKSIRT", "YATYER", "GORUNUR"]:      # ekiplerin birleşimi
		s += "0" if OS.has_environment("GDERI_%s0" % a) else "1"
	return s


## G37 BASMA MASKESİ: topuk vuruşunda bilek eşiğin (1,2 birim-cm) çevresinde oynuyor, maskede bir-iki dilimlik boşluk açılıyordu
## (hamal walk sol ayak: 0,33 basma, 0,35 salınım, 0,37 basma): ayak basıp bir karede kalkıyor, bırakılan fark sönene dek 0,2 sn
## 40° bükük dizle havada bekleyip yeniden basıyordu (her döngüde). Döngüde MASKE_AZ dilimden kısa boşluk ve tek başına basma
## komşusuna katılır. GDERI_MASKE0=1: eskisi
static var _maske37 := not OS.has_environment("GDERI_MASKE0")
const MASKE_AZ := 5      # dilim (64'te; döngünün %8'i)

## Topuk vuruşu erken: bilek eşiğe indiğinde ayak gövdeye göre hâlâ öne gidiyordu (tellalın son salınım karesi 9,5-12 cm):
## basan ayak o hızla birden duruyordu. Basma, ayağın öne gidişi bitince başlar (en çok KIRP_EN dilim)
const KIRP_EN := 6
## Klipte ayak başına iki basış var; yalnız ilki kırpılıyordu: ayak iki adımda bir öne giderken kilitleniyor, basışın sonunda
## kalçanın 65 cm gerisinde kalıp sürünüyordu (yeniçeri, Urban). GDERI_KIRPHEP0=1: eskisi
static var _kirphep43 := not OS.has_environment("GDERI_KIRPHEP0")

static func _maske_kirp(mk: PackedByteArray, iz: Array) -> void:
	var n := mk.size()
	var bas := []
	for i in n:
		if mk[i] == 1 and mk[(i + n - 1) % n] == 0:
			bas.append(i)
	for i: int in (bas if _kirphep43 else bas.slice(0, 1)):
		for k in KIRP_EN:
			var a := (i + k) % n
			if mk[(a + 1) % n] == 0 or (iz[(a + 1) % n] as Vector3).x - (iz[a] as Vector3).x <= 0.0:
				break
			mk[a] = 0


static func _maske_kapat(mk: PackedByteArray) -> void:
	var n := mk.size()
	for deger in [1, 0]:      # önce basma içindeki boşluklar dolar, sonra yalnız kalan kısa basmalar silinir
		if not mk.has(deger) or not mk.has(1 - deger):
			return
		var bas := mk.find(deger)
		var i := 0
		while i < n:
			if mk[(bas + i) % n] == deger:
				i += 1
				continue
			var u := 0
			while i + u < n and mk[(bas + i + u) % n] != deger:
				u += 1
			if u < MASKE_AZ:
				for k in u:
					mk[(bas + i + k) % n] = deger
			i += u


## ---------------------------------------------------------------------------------------------------------------------
## Kare sonu: aktarım ve karışım


## HIZ 44: her karede sorulan ortam anahtarları bir kez okunur (OS.has_environment çağrısı ~0,2 µs, her seferinde sistem sorgusu)
static var _o44_kavrama0 := OS.has_environment("GDERI_KAVRAMA0")
static var _o44_binis0 := OS.has_environment("GDERI_BINIS0")
static var _o44_jestsapma0 := OS.has_environment("GDERI_JESTSAPMA0")
static var _o44_diz0 := OS.has_environment("GDERI_DIZ0")
static var _o44_sarkik0 := OS.has_environment("GDERI_SARKIK0")
static var _o44_sark0 := OS.has_environment("GDERI_SARK0")
static var _o44_buriz := OS.has_environment("BURIZ")
static var _o44_jwyum0 := OS.has_environment("GDERI_JWYUM0")
static var _o44_dizgin_ik0 := OS.has_environment("GDERI_DIZGIN_IK0")
static var _o44_ideal0 := OS.has_environment("GDERI_IDEAL0")
static var _o44_dinlen0 := OS.has_environment("GDERI_DINLEN0")
static var _o44_goster_alt := OS.has_environment("GDERI_GOSTER_ALT")
static var _o44_burulma0 := OS.has_environment("GDERI_BURULMA0")
static var _o44_kalas0 := OS.has_environment("GDERI_KALAS0")
static var _o44_kalcasalin0 := OS.has_environment("GDERI_KALCASALIN0")
static var _o44_kol0 := OS.has_environment("GDERI_KOL0")
static var _o44_yensark0 := OS.has_environment("GDERI_YENSARK0")
static var _o44_yendurgun0 := OS.has_environment("GDERI_YENDURGUN0")
static var _o44_sark_u := float(OS.get_environment("GDERI_SARK_U")) if OS.get_environment("GDERI_SARK_U") != "" else SARK_UYLUK

var _son_kare := -1
static var _yakin_konus := OS.get_environment("YAKINKONUS") if OS.has_environment("YAKINKARE") else ""     # son aktarımın karesi (KAVRAMAAUDIT yalnız o aktarımda yazılmış kabzayı ölçer)

## Son hesaptan bu yana geçen süre (sn): seyreltilen kişide yaylar tek karelik süreyle 2-10 kat yavaş ilerliyordu; aynı
## karede ikinci çağrıda (poz_aktar) 0. Duraklatma ve gizlenme sayılmaz (en çok _seyrek kare)
var _sdt := 0.0
var _sdt_kare := -1

func _son() -> void:
	if _yerel != null:
		_yerel.call(&"g_deri__son", self)
		return
	# Bu karede iş yoksa (görünmüyor, seyreltme) ayna kaldırılıp konmaz: kalabalıkta her kişide iki dönüşüm yayılımı olurdu
	if model == null or not is_instance_valid(kisi):
		return
	_donus_yumusat()      # W20 FX-F: kökün ani dönüşü gövdede doğal hızla (GAyak bu karenin gövdesini okur)
	var gor := kisi.is_visible_in_tree()
	if not _zorla and (not _guncel or not gor):
		_gizliydi = _gizliydi or not gor
		_goster_yapistir()
		# W19 adım 18 (onarım 1): seyreltilen ama görünen karede iskelet yensiz değiştiyse yen (_yen_atla); ayna (iki dönüşüm
		# yayılımı) yalnız o zaman kaldırılır
		if not _yen.is_empty() and gor and _yen_imza_degisti():
			_aynasiz(true)
			_yen_atla(true)
			_aynasiz(false)
		if gor and not _gorunur44:
			if not _dirsek.is_empty() and _dirsek_don() and not _bassiz:
				skel.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)
			if not _etek43.is_empty():
				_etek43_atla()
		if AyakDenet.kayma_acik():
			AyakDenet.gderi(self, get_process_delta_time())
		return
	_gizliydi = false
	var kr := Engine.get_process_frames()
	_sdt = float(mini(kr - _sdt_kare, maxi(_seyrek, 1))) * get_process_delta_time()
	_sdt_kare = kr
	if not _on_yaz.is_empty():
		_onculuk_geri()      # yalnız iskelet bu karede yeniden hesaplanıyorsa (seyreltilen karede öncülük çizilen pozda kalır)
	_aynasiz(true)
	_son_ic()
	# Canlı duruş dönmeyen kişide de her kare; yürümeye geçince _can_w sönene dek
	if _oncu43 and (_don_ofs != 0.0 or _on_a != Vector2.ZERO \
			or (_canli43 and _ga != null and (_can_w > 0.0 or (_ga.kip == 1 and _seyrek <= 1)))):
		_onculuk(_sdt)
	if _og_t >= 0.0:
		_otur_gecis(_sdt)
	if _bagdas43 and (_serili or _og_t >= 0.0 or rig.activity in Rig.BAGDAS):
		_etek_ser()
	if absf(rig.bel_egim) > 0.01:
		if _bel37:
			_bel_egil(rig.bel_egim, rig.bel_cok)
		elif rig.body != null:
			rig.body.rotation.x = rig.bel_egim * 0.67
	_yassi_el_izle()      # W19 FX-C: tepsi çizilen eli izler (K1 geçişinde kol IK hedefinde değil)
	_anlik_gecerli = false
	if _otur37:
		_og_gx = skel.global_transform if skel != null else Transform3D.IDENTITY
		if _oturesya:
			_og_esya_yaz()
	_aynasiz(false)
	if FX3E_CIZ:
		_ciz_model()
	# G34 AYAKKAYMA: modelin bu karede çizilecek pozunda ayak–gerçek zemin (scripts/npc/ayak_denet.gd)
	if AyakDenet.kayma_acik():
		AyakDenet.gderi(self, get_process_delta_time())


## G43 DÖNÜŞE ÖNCÜLÜK: gövde dönerken baş, omuz ve leğen tek parçaydı (kapı gibi dönen heykel). İnsan önce bakar, omuz izler,
## leğen ve ayak en son gelir. Kalan dönüşün (_don_ofs) ON_GOVDE payı bel ve omurgaya, ON_BAS payı boyun ve başa, gövdeninkinden
## hızlı bir yayla eklenir; dönüş bitince kendiliğinden söner. Eli eşyada ya da hedefte olanın yalnız başı öncülük eder.
## Ek dönüş kemiklerden her karenin başında geri alınır (_onculuk_geri): ham poz bozulmaz. GDERI_ONCU0=1: eskisi
static var _oncu43 := not OS.has_environment("GDERI_ONCU0")
const ON_GOVDE := 0.34
const ON_GOVDE_EN := 0.42
const ON_BAS := 0.4
const ON_BAS_EN := 0.5
const ON_W := 14.0
var _on_a := Vector2.ZERO      # yazılan öncülük (gövde, baş; rad)
var _on_v := Vector2.ZERO
var _on_yaz: Array = []        # [kemik, yazılan yerel dönüş, ham yerel dönüş]
var _on_kem: Array = []        # [[gövde kemikleri], [boyun ve baş]]

func _onculuk_geri() -> void:
	if skel != null:
		for y: Array in _on_yaz:
			if absf(skel.get_bone_pose_rotation(y[0]).dot(y[1])) > 0.9999995:
				skel.set_bone_pose_rotation(y[0], y[2])
	_on_yaz.clear()


## G43 CANLI DURUŞ: duran kişinin ağırlığı 9-15 sn'de bir bacaktan öbürüne yalnız 1,6 cm geçiyor, omuz ve göğüs hiç eşlik
## etmiyordu: gövde tek parça, kıpırtısız (GOZ_43_1 madde 7). Artık nefeste göğüs açılıp kapanır (CAN_NEFES, 3,2-4,6 sn'de bir);
## ağırlık bir bacağa geçince o yanın omzu iner (CAN_OMUZ, leğenin tersine), baş dik kalır. Eli bir şeye bağlı (IK) kişide ve
## uzakta yok. GDERI_CANLI0=1: eskisi
static var _canli43 := not OS.has_environment("GDERI_CANLI0")
const CAN_NEFES := 0.024
## G44 OMUZ: 0,055 klibin kendi eğimine binince omuz çizgisi 8,4°, boyun 6° yana yatıyordu ve yerinde dönerken de sürüyordu (kör tur:
## "gövde yana eğik bitiyor, bir omuz yüksek"). Artık yarısı; ayak adımdayken ağırlık iki ayakta, omuz düzelir (CAN_AD), adım bitince
## yavaşça döner (CAN_AD_DON). GDERI_CANOMUZ0=1: eskisi
static var _canomuz44 := not OS.has_environment("GDERI_CANOMUZ0")
static var CAN_OMUZ := 0.028 if _canomuz44 else 0.055
const CAN_AD := 0.15
const CAN_AD_DON := 1.4
var _can_o := 1.0
const CAN_BAS := 0.8
var _can_w := 0.0
var _can_t := -1.0
var _can_per := 4.0

## Gövdenin eklenen eğimi: x öne (rad), y yana (rad, artı: gövdenin +x yanı kalkar). _durus_u artıyken ağırlık -x yanındaki
## (bebeğin solu) bacakta: o yanın omzu iner
func _canli(dt: float) -> Vector2:
	if not _canli43 or _ga == null:
		return Vector2.ZERO
	var ac: bool = _ga.kip == 1 and not _ga.ucuz and _seyrek <= 1 and not (rig.activity in Rig.SEATED)
	var tut := false
	if _w2 > 0.0:
		for z: Dictionary in _zincir:
			tut = tut or (z["tur"] == "kol" and bool(z.get("ik_var", false)))
	# Eli bir şeye uzanan kişide eğim kol karışımıyla (KARISIM) birlikte biter: el tuttuğundan ayrı kalmasın
	_can_w = move_toward(_can_w, 1.0 if ac and not tut else 0.0, dt / (KARISIM if tut else 0.8))
	if _can_w <= 0.0:
		return Vector2.ZERO
	if _can_t < 0.0:
		_can_t = _rng.randf() * 10.0
		_can_per = _rng.randf_range(3.2, 4.6)
	_can_t += dt
	var u := fposmod(_can_t / _can_per, 1.0)
	# Alış %42, veriş %58
	var n := 0.5 - 0.5 * cos(PI * u / 0.42) if u < 0.42 else 0.5 + 0.5 * cos(PI * (u - 0.42) / 0.58)
	if _canomuz44:
		var ad_ := float(_ga.adim[0]) >= 0.0 or float(_ga.adim[1]) >= 0.0
		_can_o = move_toward(_can_o, 0.0 if ad_ else 1.0, dt / (CAN_AD if ad_ else CAN_AD_DON))
	return Vector2(-CAN_NEFES * (n - 0.35), CAN_OMUZ * _durus_u * smoothstep(0.0, 1.0, _can_o)) * smoothstep(0.0, 1.0, _can_w)


func _onculuk(dt: float) -> void:      # dt 0: yay ilerlemez, geri alınan son değer yeniden yazılır
	if skel == null:
		return
	var h := Vector2.ZERO
	if _don_ofs != 0.0 and not (rig.activity in Rig.SEATED):
		var elde := false
		if _w2 > 0.0:
			for z: Dictionary in _zincir:
				elde = elde or (z["tur"] == "kol" and bool(z.get("ik_var", false)))
		h = Vector2(0.0 if elde else clampf(-_don_ofs * ON_GOVDE, -ON_GOVDE_EN, ON_GOVDE_EN), clampf(-_don_ofs * ON_BAS, -ON_BAS_EN, ON_BAS_EN))
	# Kritik sönümlü yay (tam çözüm)
	var e := exp(-ON_W * dt)
	var y := _on_a - h
	var b := _on_v + y * ON_W
	_on_a = h + (y + b * dt) * e
	_on_v = (_on_v - b * ON_W * dt) * e
	var can := _canli(dt)
	if h == Vector2.ZERO and _on_a.length() < 0.003 and _on_v.length() < 0.05:
		_on_a = Vector2.ZERO
		_on_v = Vector2.ZERO
		if can == Vector2.ZERO:
			return
	if _on_kem.is_empty():
		_on_kem = [[], []]
		for n: String in ["Waist", "Spine01", "Spine02"]:
			if skel.find_bone(n) >= 0:
				(_on_kem[0] as Array).append(skel.find_bone(n))
		for n: String in ["NeckTwist01", "Head"]:
			if skel.find_bone(n) >= 0:
				(_on_kem[1] as Array).append(skel.find_bone(n))
	var yuk := (_qbs.inverse() * Vector3.UP).normalized()
	for g in 2:
		var l: Array = _on_kem[g]
		var a := _on_a[g] / maxf(float(l.size()), 1.0)
		if absf(a) < 1e-5 and can == Vector2.ZERO:
			continue
		var q := Quaternion(yuk, a)
		if can != Vector2.ZERO:
			# Baş dengede kalır: gövdenin eğiminin CAN_BAS'ı boyunda geri alınır
			var c := can * ((1.0 if g == 0 else -CAN_BAS) / maxf(float(l.size()), 1.0))
			q = q * Quaternion((_qbs.inverse() * Vector3.RIGHT).normalized(), c.x) * Quaternion((_qbs.inverse() * Vector3.BACK).normalized(), c.y)
		for i: int in l:
			var par := skel.get_bone_parent(i)
			var pq := Quaternion(skel.get_bone_global_pose(par).basis.orthonormalized()) if par >= 0 else Quaternion.IDENTITY
			var ham := skel.get_bone_pose_rotation(i)
			var yeni := (pq.inverse() * q * pq * ham).normalized()
			skel.set_bone_pose_rotation(i, yeni)
			_on_yaz.append([i, skel.get_bone_pose_rotation(i), ham])
	if not _bassiz:
		skel.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)


## G37 OTURUP KALKMA: yere/tabureye oturan kişinin işi değişince model bağdaş pozundan ayaktaki bebeğin pozuna tek karede geçiyordu
## (31o cemaati: kalça bir karede +47 cm, ayakta duruş 0,2 sn'de tamam; ayaklar yerde 50 cm süpürülüyordu). Geçiş OTUR_T sürer:
## eski pozdan yenisine karışım, kalkışta önce ayaklar sırayla yerine basar, kalça sonra yükselir, gövde öne eğilip doğrulur;
## oturuşta tersi. Bacak iki kemikli IK ile ayağa bağlı. Yalnız elde eşyası olmayan, yerinde duran, yakın kişi.
## GDERI_OTUR0=1: eskisi
static var _inis37 := not OS.has_environment("GDERI_INIS0")      # basma maskesinin başı (_maske_kirp) ve GAyak salınım payı
static var _otur37 := not OS.has_environment("GDERI_OTUR0")
static var _oturbel43 := not OS.has_environment("GDERI_OTURBEL0")      # bkz. _otur_gecis
const OTUR_IS := ["sit", "sit_ground", "doze"]
const OTUR_T := 0.95
const OTUR_EGIM := 0.42      # kalkarken gövdenin en çok öne eğimi (rad)
var _og_is := ""             # önceki karenin işi
var _og_kk := Vector3.INF    # önceki karede kök
var _og_gx := Transform3D.IDENTITY      # son çizilen karede iskeletin yeri (bebek gövdesi bu karede inmeye başladı bile)
var _og_v := 0.0             # kökün hızı: hemen yürüyen kişi çabuk toparlanır
var _og_t := -1.0
var _og_bag := false         # G43: yere bağdaş (tabureden uzun sürer, etek geçişte de dizden aşağı sarkar)
const OTUR_T_YER := 1.35
## G43: yatan kişi doğrulup oturuyor (31o: kirişin altından çıkan azap). Bölüm kökü tek karede dikleştiriyor; geçiş yer değişimi
## yüzünden atlanıyor, kişi bir kare ayakta dikilip 0,3 sn'de yere düşüyordu. Artık yattığı pozdan doğrulur. GDERI_YATOTUR0=1: eskisi
static var _yatotur43 := not OS.has_environment("GDERI_YATOTUR0")
var _og_yat := false
var _og_kalk := false        # kalkıyor (yoksa oturuyor)
var _og_q: Array = []        # geçiş başındaki yerel kemik dönüşleri
var _og_hip := Vector3.ZERO  # geçiş başında kalça kemiği (kökün uzayı)
var _og_a: Array = []        # geçiş başında ayak bilekleri [yer, dönüş] (kökün uzayı; s = 0 kişinin solu)
var _og_kok := Transform3D.IDENTITY      # geçiş başında kök: kalkarken henüz kalkmamış ayak dünyada orada durur
var _og_diz: Array = []      # geçiş başında diz yönü (iskelet uzayı)

func _otur_bak() -> void:
	var a: String = rig.activity
	var once := _og_is
	_og_is = a
	var kk := kisi.global_position
	var kay := kk.distance_to(_og_kk) if _og_kk != Vector3.INF else INF
	_og_kk = kk
	if _og_t >= 0.0:
		_og_v = lerpf(_og_v, minf(kay / maxf(get_process_delta_time(), 1e-3), 4.0), 0.3)
	if a == once or _ilk_yazim or _seyrek != 1 or skel == null or _ga == null and a != "":
		return
	var otu := a in OTUR_IS
	_og_yat = _yatotur43 and otu and _og_gx != Transform3D.IDENTITY \
		and _og_gx.basis.y.normalized().dot(skel.global_basis.y.normalized()) < 0.6
	if kay > (2.0 if _og_yat else 0.3):
		return
	if otu == (once in OTUR_IS) or not (otu or a == "") or not (once in OTUR_IS or once == ""):
		return
	if rig._held != null and is_instance_valid(rig._held):
		return
	var ki := kisi.global_transform.affine_inverse()
	var gx := _og_gx
	_og_q = []
	for i in skel.get_bone_count():
		_og_q.append(skel.get_bone_pose_rotation(i))
	_og_hip = ki * (gx * skel.get_bone_global_pose(_b["Hip"]).origin)
	for z: Dictionary in _zincir:
		if z["tur"] == "kol":
			z.erase("og_rel")
			var ox: Array = z.get("og_x", [])
			if ox.size() == 2 and is_instance_valid(ox[0]):
				var eg: Transform3D = gx * skel.get_bone_global_pose(z["kem"][2])
				z["og_rel"] = [ox[0], Transform3D(eg.basis.orthonormalized(), eg.origin).affine_inverse() * (ox[1] as Transform3D)]
	_og_a = [null, null]
	_og_diz = [Vector3.ZERO, Vector3.ZERO]
	for z: Dictionary in _zincir:
		if z["tur"] == "bacak":
			var s := 0 if z["yan"] == "l" else 1
			var t2: Transform3D = ki * gx * skel.get_bone_global_pose(z["kem"][2])
			_og_a[s] = [t2.origin, Quaternion(t2.basis.orthonormalized())]
			var t0 := skel.get_bone_global_pose(z["kem"][0]).origin
			_og_diz[s] = (skel.get_bone_global_pose(z["kem"][1]).origin - t0).normalized()
			if _og_yat:
				_og_diz[s] = (skel.global_basis.inverse() * (gx.basis * (_og_diz[s] as Vector3))).normalized()
	if _og_a[0] == null or _og_a[1] == null:
		return
	if _og_yat:      # kök dikleşti; kalçanın dönüşü dünyada eski (yatık) hâlinden başlasın
		var hy: int = _b["Hip"]
		var hu := skel.get_bone_parent(hy)
		var ug := skel.global_basis * (skel.get_bone_global_pose(hu).basis if hu >= 0 else Basis.IDENTITY)
		_og_q[hy] = Quaternion(ug.orthonormalized()).inverse() * Quaternion((gx.basis * skel.get_bone_global_pose(hy).basis).orthonormalized())
	_og_kalk = not otu
	_og_bag = _bagdas43 and ((a if otu else once) in Rig.BAGDAS)
	_og_v = 0.0
	_og_kok = kisi.global_transform
	_og_t = 0.0


## Geçiş karesi: iskelette bu karenin hedef pozu yazılı (_son_ic)
func _otur_gecis(dt: float) -> void:
	_og_t += dt / (OTUR_T_YER if _og_bag else OTUR_T) * (1.0 + 1.5 * clampf(_og_v / 1.2, 0.0, 1.0))
	_son_imza = INF      # hedef poz her karede yeniden yazılır (karışmış poz taban olmasın)
	_hip_rest = false    # kalça kemiğinin yeri de
	# G43: bel ve omurga da (zincir dışı kemikler tam katman 2'de yalnız bir kez yazılıyor): geçişin bele eklediği öne eğim her
	# karede öncekinin üstüne biniyor, bağdaş kuran 35° kambur ve elleri zeminin içinde kalıyordu
	_rest_yazildi = _rest_yazildi and not _oturbel43
	# Bağdaşta eteği taşıyan baldır/uyluk bükülme kemikleri (_baldir_sarkit) klipte yazılmıyor: karışmış poz taban oluyor, ayağa
	# kalkan kişinin etek ve paçası dizden yana açık kalıyordu. Katman 1 dalı onları her karede dinlenmeye döndürür
	_sarkik = _sarkik or _oturbel43
	if _oturesya:
		_rest_yazildi = false      # G38: aşağıdaki karışım dinlenmedeki kemiklere (omurga, köprücük) de yazıyor; yazılmış
		# sayılınca bir sonraki karede yenilenmiyor, karışım üst üste biniyor, geçiş bitince de öyle kalıyordu (köprücük 45°)
	if _og_t >= 1.0 or skel == null:
		_og_t = -1.0
		_og_q = []
		return
	var u := _og_t
	var v := u if _og_kalk else 1.0 - u      # 0: oturuyor, 1: ayakta
	var ki := kisi.global_transform.affine_inverse()
	var k := kisi.global_transform
	var gx := skel.global_transform
	var gi := gx.affine_inverse()
	var hb: int = _b["Hip"]
	var h1 := ki * (gx * skel.get_bone_global_pose(hb).origin)
	var a1: Array = [null, null]
	var d1: Array = [Vector3.ZERO, Vector3.ZERO]
	for z: Dictionary in _zincir:
		if z["tur"] == "bacak":
			var s := 0 if z["yan"] == "l" else 1
			var t2: Transform3D = ki * gx * skel.get_bone_global_pose(z["kem"][2])
			a1[s] = [t2.origin, Quaternion(t2.basis.orthonormalized())]
			d1[s] = (skel.get_bone_global_pose(z["kem"][1]).origin - skel.get_bone_global_pose(z["kem"][0]).origin).normalized()
	# Gövde ve kollar eski pozdan yenisine; öne eğim kalça yükselirken en çok
	var e := smoothstep(0.0, 1.0, u)
	var eller := _og_el_planla(gx) if _oturesya else []
	for i in mini(_og_q.size(), skel.get_bone_count()):
		skel.set_bone_pose_rotation(i, (_og_q[i] as Quaternion).slerp(skel.get_bone_pose_rotation(i), e))
	# Kalça: ayaklar basana dek alçakta, sonra yükselir (oturuşta tersi)
	var ey := smoothstep(0.28, 1.0, v)
	var o0 := _og_hip if _og_kalk else h1
	var o1 := h1 if _og_kalk else _og_hip
	var hp := o0.lerp(o1, smoothstep(0.1, 0.9, v))
	hp.y = lerpf(o0.y, o1.y, ey)
	var pi := skel.get_bone_parent(hb)
	var pt := skel.get_bone_global_pose(pi) if pi >= 0 else Transform3D.IDENTITY
	skel.set_bone_pose_position(hb, pt.affine_inverse() * (gi * (k * hp)))
	var wb: int = _b["Waist"]
	var yan := (_qbs.inverse() * Vector3.RIGHT).normalized()      # kişinin yan ekseni (+ dönüş öne eğer)
	var wg := Quaternion(skel.get_bone_global_pose(wb).basis.orthonormalized())
	var wl := skel.get_bone_pose_rotation(wb)
	skel.set_bone_pose_rotation(wb, wl * (wg.inverse() * Quaternion(yan, (0.0 if _og_yat else OTUR_EGIM) * sin(PI * smoothstep(0.1, 1.0, v))) * wg))
	var gqi := Quaternion(gx.basis.orthonormalized()).inverse()
	var kq := Quaternion(k.basis.orthonormalized())
	var on := (_qbs.inverse() * Vector3.BACK).normalized()
	for z: Dictionary in _zincir:
		if z["tur"] != "bacak":
			continue
		var s := 0 if z["yan"] == "l" else 1
		var kem: Array = z["kem"]
		var A: Array = _og_a[s] if _og_kalk else a1[s]
		if _og_kalk:
			var ko := ki * _og_kok
			A = [ko * (A[0] as Vector3), Quaternion(ko.basis.orthonormalized()) * (A[1] as Quaternion)]
		var B: Array = a1[s] if _og_kalk else _og_a[s]
		var ue := smoothstep(0.02 + 0.26 * s, 0.36 + 0.26 * s, v)
		# G43: yere bağdaşta ayaklar kalça daha yüksekken öne geçer; kalça yere indiğinde ayak hâlâ altındaydı, ikinci dizin çözümü
		# arkaya dönüyor, etek arkadan yukarı fırlıyordu
		if _og_bag and not _og_kalk:
			ue = smoothstep(0.25 + 0.25 * s, 0.6 + 0.25 * s, v)
		var p := (A[0] as Vector3).lerp(B[0], ue) + Vector3(0.0, 0.05 * sin(PI * ue), 0.0)
		var q := (A[1] as Quaternion).slerp(B[1], ue)
		var pg := Quaternion(skel.get_bone_global_pose(skel.get_bone_parent(kem[0])).basis.orthonormalized())
		var t0 := skel.get_bone_global_pose(kem[0])
		var g0 := Quaternion(t0.basis.orthonormalized())
		var g1 := Quaternion(skel.get_bone_global_pose(kem[1]).basis.orthonormalized())
		var dy: Vector3 = (_og_diz[s] as Vector3).lerp(d1[s], e) + on * 0.35
		var r := _ik(z, g0, g1, gi * (k * p), 1.0, t0.origin, dy)
		skel.set_bone_pose_rotation(kem[0], pg.inverse() * (r[0] as Quaternion))
		skel.set_bone_pose_rotation(kem[1], (r[0] as Quaternion).inverse() * (r[1] as Quaternion))
		skel.set_bone_pose_rotation(kem[2], (r[1] as Quaternion).inverse() * (gqi * kq * q))
	# G43: geçişte baldırla dönen etek kumaşı kucağa ters dönüyordu; dizden aşağı sarkar (ayakta zaten dinlenme yönünde)
	if _og_bag and etekli(ad):
		_baldir_sarkit(smoothstep(0.0, 0.2, 1.0 - v) if not _og_kalk or v > 0.5 else 1.0)
	_og_el_tasi(gx, eller, e)
	_guncelle()


## G38 (17e, Gürânî'nin değneği): oturup kalkma geçişi kolun kemiklerini eski pozdan yenisine karıştırıyor, elde tutulan eşya
## (bebeğin dirseğinin çocuğu) ve kavrama hedefi ise yeni pozdaki yerindeydi: el değnekten 7-20 cm ayrılıyor, 0,95 sn'de
## yetişiyordu (KAVRAMAAUDIT rod is=sit_ground). Geçişte eşyayı çizilen el taşır: eşyanın ele göre yeri geçişin başındakinden
## (son çizilen kare) yeni tutuştakine kayar, kavrama hedefi eşyayla gider. Eşya sonraki aktarımın başında bebeğin elindeki
## yerine döner (_kay_esya_geri). GDERI_OTURESYA0=1: eskisi
static var _oturesya := not OS.has_environment("GDERI_OTURESYA0")

## Elinde eşya olan kolların çizilen karedeki eşya yeri (geçiş başlarsa eşyanın ele göre yeri bundan)
func _og_esya_yaz() -> void:
	if _seyrek != 1:
		return
	for z: Dictionary in _zincir:
		if z["tur"] != "kol":
			continue
		var n := _og_esya(z)
		if n != null:
			z["og_x"] = [n, n.global_transform]
		elif z.has("og_x"):
			z.erase("og_x")


## Kolun bu karede kavradığı eşya (bebeğin o elinin çocuğu); yoksa null
func _og_esya(z: Dictionary) -> Node3D:
	if not z.get("ik_bu", false) or not z.has("kv_e"):
		return null
	var e: Array = z["kv_e"]
	if e.size() < 2 or not is_instance_valid(e[1]) or not (e[1] is Node3D):
		return null
	var n: Node3D = e[1]
	return n if is_instance_valid(z["piv"][1]) and (z["piv"][1] as Node3D).is_ancestor_of(n) and n.is_visible_in_tree() else null


## [kol, eşya, elin hedef pozu (dünya), eşyanın hedef yeri]: kemikler karışmadan önce
func _og_el_planla(gx: Transform3D) -> Array:
	var c := []
	for z: Dictionary in _zincir:
		if z["tur"] != "kol":
			continue
		var n := _og_esya(z)
		if n == null or (rig._held != null and n == rig._held):
			continue
		var t: Transform3D = gx * skel.get_bone_global_pose(z["kem"][2])
		var el := Transform3D(t.basis.orthonormalized(), t.origin)
		var b: Dictionary = z.get("kv_b", {})
		var av := el.affine_inverse() * (gx * skel.get_bone_global_pose(b["avuc_i"]).origin) if b.has("avuc_i") else Vector3.ZERO
		c.append([z, n, el, n.global_transform, av])
	return c


## Eşyanın ele göre yeri a'dan b'ye (e: 0..1): el sapı bırakmaz. Kavranan nokta (avucun karşısında, sapın ekseninde) elde
## neredeyse sabittir; sap onun çevresinde döner ve boyunca kayar. Dönüşümü bütün olarak karıştırınca (interpolate_with) uzun
## sapın kökü yay çizmeden kayıyor, sap avuçtan 3-8 cm çıkıyordu
func _og_rel_karis(z: Dictionary, a: Transform3D, b: Transform3D, av: Vector3, e: float) -> Transform3D:
	var t: Dictionary = Kavrama.TABLO.get(str((z["kv_e"] as Array)[0]), {})
	var qa := a.affine_inverse() * av
	var qb := b.affine_inverse() * av
	if t.has("eksen") and str(t.get("tur", "")) not in ["kalkan", "duz"]:
		var ek: Vector3 = (t["eksen"] as Vector3).normalized()
		var o: Vector3 = t.get("o", Vector3.ZERO)
		qa = o + ek * (qa - o).dot(ek)
		qb = o + ek * (qb - o).dot(ek)
	var x := a.interpolate_with(b, e)
	x.origin = (a * qa).lerp(b * qb, e) - x.basis * qa.lerp(qb, e)
	return x


func _og_el_tasi(gx: Transform3D, eller: Array, e: float) -> void:
	for c: Array in eller:
		var z: Dictionary = c[0]
		var n: Node3D = c[1]
		var t: Transform3D = gx * skel.get_bone_global_pose(z["kem"][2])
		var rel: Transform3D = (c[2] as Transform3D).affine_inverse() * (c[3] as Transform3D)
		var o: Array = z.get("og_rel", [])
		if o.size() == 2 and is_instance_valid(o[0]) and o[0] == n:
			rel = _og_rel_karis(z, o[1], rel, c[4], e)
		var x0 := n.transform
		n.global_transform = Transform3D(t.basis.orthonormalized(), t.origin) * rel
		if n.has_meta(KAY_ESYA_META):
			x0 = (n.get_meta(KAY_ESYA_META) as Array)[0]
		n.set_meta(KAY_ESYA_META, [x0, n.basis, n.get_parent()])
		if not n in _kalk_tasinan:
			_kalk_tasinan.append(n)
		_ciz(n)
		var Dw := n.global_transform * (c[3] as Transform3D).affine_inverse()
		if z.has("kv_P"):
			z["kv_P"] = Dw * (z["kv_P"] as Vector3)
		for k in ["kv_A", "kv_N"]:
			if z.has(k):
				z[k] = (Dw.basis * (z[k] as Vector3)).normalized()
		if z.has("hedef_w"):
			z["hedef_w"] = Dw * (z["hedef_w"] as Vector3)


## G37 BELDEN EĞİLME (31o rükû, 26 Fatih'in yerden toprak alışı): sahne bebeğin bütün gövdesini öne çevirince model bileklerden
## kaskatı devriliyordu (topuklar havada, baş 1,3 m önde). Sahne artık Rig.bel_egim (rad, + öne) ve bel_cok (kalçanın
## alçalması, m) verir: ayaklar yerinde kalır, kalça geri kayıp dengeyi tutar, gövde kalçadan (BEL_KALCA payı) ve belden
## katlanır, bacaklar IK ile ayağa bağlı, kollar omuzdan aşağı sarkar. GDERI_BEL0=1: eskisi (bebeğin gövdesi çevrilir)
static var _bel37 := not OS.has_environment("GDERI_BEL0")
const BEL_KALCA := 0.72
const BEL_GERI := 0.15

func _bel_egil(a: float, cok: float) -> void:
	if skel == null:
		return
	_son_imza = INF
	_hip_rest = false
	_rest_yazildi = _rest_yazildi and not _oturbel43
	var k := kisi.global_transform
	var gx := skel.global_transform
	var gi := gx.affine_inverse()
	var hb: int = _b["Hip"]
	var yan := (_qbs.inverse() * Vector3.RIGHT).normalized()
	var on := (_qbs.inverse() * Vector3.BACK).normalized()
	var ayak := {}
	for z: Dictionary in _zincir:
		if z["tur"] == "bacak":
			var kem: Array = z["kem"]
			ayak[z["yan"]] = [skel.get_bone_global_pose(kem[2]),
					(skel.get_bone_global_pose(kem[1]).origin - skel.get_bone_global_pose(kem[0]).origin).normalized()]
	var kol := {}
	for n: String in ["L_Upperarm", "R_Upperarm"]:
		if _b.has(n):
			kol[_b[n]] = Quaternion(skel.get_bone_global_pose(_b[n]).basis.orthonormalized())
	var sc := _dunya_olcek() / 1.8 if _dunya_olcek() > 0.1 else 1.0
	var hd := gx * skel.get_bone_global_pose(hb).origin
	hd += k.basis.z.normalized() * (-BEL_GERI * sin(a) * sc) - k.basis.y.normalized() * ((cok + 0.02 * absf(sin(a))) * sc)
	var pi := skel.get_bone_parent(hb)
	var pt := skel.get_bone_global_pose(pi) if pi >= 0 else Transform3D.IDENTITY
	skel.set_bone_pose_position(hb, pt.affine_inverse() * (gi * hd))
	for c: Array in [[hb, a * BEL_KALCA], [_b["Waist"], a * (1.0 - BEL_KALCA)]]:
		var g := Quaternion(skel.get_bone_global_pose(c[0]).basis.orthonormalized())
		skel.set_bone_pose_rotation(c[0], skel.get_bone_pose_rotation(c[0]) * (g.inverse() * Quaternion(yan, c[1]) * g))
	for b: int in kol:
		var pg := Quaternion(skel.get_bone_global_pose(skel.get_bone_parent(b)).basis.orthonormalized())
		skel.set_bone_pose_rotation(b, pg.inverse() * (kol[b] as Quaternion))
	for z: Dictionary in _zincir:
		if z["tur"] != "bacak":
			continue
		var kem: Array = z["kem"]
		var h: Transform3D = ayak[z["yan"]][0]
		var pg := Quaternion(skel.get_bone_global_pose(skel.get_bone_parent(kem[0])).basis.orthonormalized())
		var t0 := skel.get_bone_global_pose(kem[0])
		var r := _ik(z, Quaternion(t0.basis.orthonormalized()), Quaternion(skel.get_bone_global_pose(kem[1]).basis.orthonormalized()),
				h.origin, 1.0, t0.origin, (ayak[z["yan"]][1] as Vector3) + on * 0.35)
		skel.set_bone_pose_rotation(kem[0], pg.inverse() * (r[0] as Quaternion))
		skel.set_bone_pose_rotation(kem[1], (r[0] as Quaternion).inverse() * (r[1] as Quaternion))
		skel.set_bone_pose_rotation(kem[2], (r[1] as Quaternion).inverse() * Quaternion(h.basis.orthonormalized()))
	_guncelle()


## W20 FX-F ANİ DÖNÜŞ (alan F; 3 Hikmet chapter3.gd:513 `hikmet.rotation.y = -PI / 2`, face_toward, Person.leave: kişinin kökü
## tek karede 90° dönüyor, model de onunla; basan ayaklar dünyaya kilitli kalıp bacaklar burulup adım ancak sonra geliyordu).
## Kökün dikey eksende bir karede DON_SICRA'dan çok VE DON_SICRA_HIZ'dan hızlı dönüşü görsel gövdeye (rig.body: modeli, bebeği
## ve eldeki eşyaları taşır) ters fark olarak yazılır, fark DON_T zaman sabitiyle (en çok DON_HIZ, en az DON_HIZ_ALT) söner:
## 90° ≈ 0,45 sn. Gövdenin dönüşünü GAyak görür (yaw_hiz, _fwd: rig.body): yerinde dönüş adımları (G34c DÖNÜŞ SIRASI), kayma
## yok. Tween'le dönen kök (5 rad/sn'ye dek) ve küçük düzeltmeler dokunulmaz. Işınlanma (kök bir karede DON_ISIN'dan çok),
## yatık kişi, gövdeye başkası yazınca (tırmanma, durus_kit, oturma) fark hemen bırakılır. GDERI_FXF0=1: eskisi
static var _fxf := not OS.has_environment("GDERI_FXF0")
const DON_SICRA := 0.3
const DON_SICRA_HIZ := 8.0
const DON_T := 0.14
const DON_HIZ := 5.0
const DON_HIZ_ALT := 0.8
## G37: yerinde dönüş bir adımın süresine uyar (120°: 0,45 sn → 0,8 sn). Adım 0,28 sn sürüyor; gövde o sürede 75° dönünce basan
## bacak burulup dizler ve bilekler birbirine giriyordu (en küçük bilek arası 2-4 cm → 8-11 cm). GDERI_DONHIZ0=1: eskisi
static var _donhiz37 := not OS.has_environment("GDERI_DONHIZ0")
const DON_HIZ37 := 3.2
const DON_T37 := 0.2
## G37 DÖNÜŞ YAYI: gövde ilk karede tam hızla (3,2-7 rad/sn) dönmeye başlıyor, ayak daha kalkmadan bacak burulup diz kırılıyor,
## leğen çöküyordu (12 Nihat konuşmaya dönerken "çömeliyor", 3 Hikmet yürüyüş başında tek karede 45°). Fark artık kritik
## sönümlü yayla kapanır (hız sıfırdan başlar): yerinde 90° ≈ 0,65 sn, yürürken 0,4 sn; kök 2,5 rad/sn'den hızlı dönerse girer.
## GAyak kalan dönüşü bilir (don_kalan): öncü ayak baştan dönüşün ilerisine basar. GDERI_DONYAY0=1: eskisi
static var _donyay37 := not OS.has_environment("GDERI_DONYAY0")
const DON_W := 7.0
const DON_W_AZ := 4.5
const DON_W_YURU := 11.0
const DON_TEPE := 3.4         # rad/sn, yerinde dönüşün en yüksek hızı (yay sıklığı buna göre)
const DON_GIR := 2.5
## G43 YÜRÜRKEN DÖNÜŞ: sahne betiği köşede kökü tek karede 90-180° çeviriyor; yürüyende yay sıklığı sabitti (11): 90°'de tepe hız
## 360°/sn, gövde iki şerit karesinde 50-100° savruluyordu (26 mızrakçı, 20 Bizanslı, 3 Hikmet). İnsan yürürken 90°'yi iki adımda
## (0,5-0,6 sn, tepe ~240°/sn) döner; koşan daha çabuk. Görünen gövdenin yolu da köşeyi yayla alır (_eylem). GDERI_YURUDON0=1: eskisi
static var _yurudon43 := not OS.has_environment("GDERI_YURUDON0")
const DON_TEPE_YURU := 4.2
const DON_TEPE_KOS := 0.7      # 1,4 m/sn üstünde her m/sn için
const DON_W_YURU_AZ := 5.0
## G43 DÖNÜŞÜN TEPE HIZI SABİT (13:city erkek4, 3 Müfide, 28o Urban: 130-180° dönüş 0,45-0,5 sn'de): yayın sıklığının alt sınırı
## olduğundan dönüş büyüdükçe gövde hızlanıyordu (180°'de 210-330°/sn); ayaklar yetişemiyor, diz içe kırılıyor, ağırlık basan
## ayağın dışında kalıyordu. İnsan yerinde ~150°/sn, yürürken ~240°/sn döner; büyük dönüş daha çok adım, daha çok süredir.
## İvmelen, tepe hızda dön, sonda yavaşla. GDERI_DONSABIT0=1: eskisi (yay)
static var _donsabit43 := not OS.has_environment("GDERI_DONSABIT0")
const DON_YER_TEPE := 2.7
const DON_KAPAN := 6.0        # 1/sn: sona yaklaşırken hız kalan açıyla orantılı

static var _donadim43 := not OS.has_environment("GDERI_DONKADANS0")
const DON_KADANS := 0.85
const DON_KAT_EN := 1.35
var _don_yakin := 0.0         # yürürken dönüyor (ya da az önce döndü): kalan sn
var _don_kat := 1.0

func _don_ilerle(ofs: float, dt: float) -> float:
	if absf(ofs) > 0.35:
		_don_yakin = 0.35
	var tepe := lerpf(DON_YER_TEPE, DON_TEPE_YURU, clampf((_don_v - DON_YURU_V) / 0.8, 0.0, 1.0)) + DON_TEPE_KOS * maxf(_don_v - 1.4, 0.0)
	var n := maxi(1, ceili(dt * 60.0))
	var h := dt / n
	for i in n:
		_don_w = move_toward(_don_w, -signf(ofs) * minf(tepe, 0.2 + absf(ofs) * DON_KAPAN), tepe * 6.5 * h)
		var y := ofs + _don_w * h
		if y * ofs <= 0.0 and absf(_don_w) < 1.0:
			_don_w = 0.0
			return 0.0
		ofs = y
	return ofs


var _don_w := 0.0             # görünen gövdenin dönüş hızı (rad/sn)
var _don_en := 0.0            # bu dönüşün en büyük farkı

## Görünen gövdenin köke yetişmek için daha döneceği açı (rad)
func don_kalan() -> float:
	return -_don_ofs if _donyay37 else 0.0
const DON_ISIN := 0.8
## W20 FX-F ONARIM (çürütücü curut1/s3 serit_3_hikmet_yuru_tamyan: yürüyüş başında yengeç + bacak açılması 70-80 cm + hamle):
## kök anında dönüp YENİ yöne yürürken gövde 0,45 sn eski yöne bakıyordu; adım doğrultusu (_yon34) kökün önüne göre
## hesaplandığından klip adımı gövdenin önüne (eski yöne) atıyor, kök yana gidiyor, kilitli ayak yanda kalıyordu. Onarım:
## (a) adım doğrultusu görünen gövdeye göre (_animasyon: yana yürürken adım yana; geri geri yürüyüşe dönmez, yana adım en çok
## 92°), (b) kök yürürken (_don_v > DON_YURU_V) gövde ilk adımda döner (DON_HIZ_YURU / DON_T_YURU: 90° ≈ 0,27 sn; insanın
## yürümeye dönerek başlaması: dönüş adımı 0,25-0,35 sn), (c) sıçrama yalnız açısal hızla tanınır (DON_SICRA_HIZ_F; kare
## hızından bağımsız: person.gd lerp_angle(delta*8) 90° dönüşü 12,6 rad/sn ile 15/30/60 fps'te aynı yakalanır).
## GDERI_FXFO0=1: 1. tur FX-F (onarımsız); GDERI_FXF0=1: hepsi eskisi
static var _fxfo := _fxf and not OS.has_environment("GDERI_FXFO0")
const DON_SICRA_HIZ_F := 10.0
const DON_SICRA_EN_AZ := 0.02
const DON_HIZ_YURU := 7.0
const DON_T_YURU := 0.1
const DON_YURU_V := 0.3
const DON_V_T := 0.08
var _don_yaw := INF
var _don_pos := Vector3.INF
var _don_ofs := 0.0
var _don_v := 0.0
var _don_kare := -1

var _don_gz := Vector3.INF

func _donus_yumusat() -> void:
	if not _fxf or rig == null or rig.body == null:
		return
	if _fxfo and _don_kare == Engine.get_process_frames():
		return      # W20 FX-F onarım: _son() bir karede iki kez (zorla) çağrılınca fark iki kez sönmesin, hız sıfır ölçülmesin
	_don_kare = Engine.get_process_frames()
	var b := rig.body
	var gb := kisi.global_basis
	var dt := get_process_delta_time()
	var p := kisi.global_position
	if _don_ofs == 0.0 and _don_w == 0.0 and _don_en == 0.0 and _fxfo and _donyay37 and gb.z == _don_gz and p == _don_pos and rig.yaw_ofs == 0.0:
		# HIZ 44: kök geçen kareden beri kıpırdamadı, sönen fark yok: aşağıdaki hesap yalnız hız ortalamasını değiştirir
		if dt > 0.0:
			_don_v = lerpf(_don_v, 0.0, clampf(dt / DON_V_T, 0.0, 1.0))
		return
	_don_gz = gb.z
	var yaw := atan2(gb.z.x, gb.z.z)
	# Gövdenin dikey ekseni bizim yazdığımızda ya da sıfırda mı (başka yazan yok)
	var bizim := _don_ofs != 0.0 and absf(b.rotation.y - _don_ofs) < 1e-3
	var serbest := bizim or absf(b.rotation.y) < 1e-4
	var ofs := 0.0
	if _fxfo and _don_pos != Vector3.INF and dt > 0.0:
		# W20 FX-F onarım: kökün yatay hızı (süzülmüş; ışınlanma sayılmaz; dönüş karesinin ilerlemesi de sayılır)
		var vv := Vector2(p.x - _don_pos.x, p.z - _don_pos.z).length() / dt if p.distance_to(_don_pos) < DON_ISIN else 0.0
		_don_v = lerpf(_don_v, minf(vv, 8.0), clampf(dt / DON_V_T, 0.0, 1.0))
	if serbest and _don_yaw != INF and dt > 0.0 and gb.y.normalized().y > 0.95 and p.distance_to(_don_pos) < DON_ISIN \
			and kisi.is_visible_in_tree():
		var d := wrapf(yaw - _don_yaw, -PI, PI)
		var sicra := absf(d) > DON_SICRA_EN_AZ and absf(d) / dt > DON_SICRA_HIZ_F if _fxfo \
				else absf(d) > DON_SICRA and absf(d) / dt > DON_SICRA_HIZ
		if _donyay37 and _fxfo:
			# "geri_yuru": gövdeyi sahne döndürüyor (pota, sedye); elindeki eşya kökle döner, gövde geride kalırsa el bırakıyordu
			sicra = absf(d) / dt > DON_GIR and absf(d) > 0.004
			if kisi.has_meta("geri_yuru"):
				sicra = false
				d = 0.0
			if bizim or sicra:
				ofs = wrapf((_don_ofs if bizim else 0.0) - d, -PI, PI)
				_don_en = maxf(_don_en, absf(ofs))
			if _donsabit43 and (bizim or sicra):
				ofs = _don_ilerle(ofs, dt)
			elif bizim or sicra:
				var yu := _don_v > DON_YURU_V
				var yw := DON_W_YURU if yu else clampf(DON_TEPE * 2.718 / maxf(_don_en, 0.01), DON_W_AZ, DON_W)
				if yu and _yurudon43:
					yw = clampf((DON_TEPE_YURU + DON_TEPE_KOS * maxf(_don_v - 1.4, 0.0)) * 2.718 / maxf(_don_en, 0.01), DON_W_YURU_AZ, DON_W_YURU)
				# ofs'' = -w² ofs - 2w ofs' (kök bu karede yerine geçti; tam çözüm)
				var e := exp(-yw * dt)
				var bb := _don_w + yw * ofs
				var yeni := (ofs + bb * dt) * e
				_don_w = (_don_w - yw * bb * dt) * e
				ofs = yeni
				if absf(ofs) < 0.002 and absf(_don_w) < 0.05:
					ofs = 0.0
			else:
				_don_w = d / dt
			if ofs == 0.0:
				_don_en = 0.0
		elif bizim or sicra:
			# Gövde dünyada yerinde kalır (fark kökün dönüşü kadar büyür), sonra doğal hızla döner; W20 FX-F onarım: kök
			# yürürken ilk adımda (DON_HIZ_YURU)
			var yuru := _fxfo and _don_v > DON_YURU_V
			ofs = wrapf((_don_ofs if bizim else 0.0) - d, -PI, PI)
			ofs = move_toward(ofs, 0.0, clampf(absf(ofs) / (DON_T_YURU if yuru else (DON_T37 if _donhiz37 else DON_T)), DON_HIZ_ALT,
					DON_HIZ_YURU if yuru else (DON_HIZ37 if _donhiz37 else DON_HIZ)) * dt)
			if absf(ofs) < 0.002:
				ofs = 0.0
	_don_yaw = yaw
	_don_pos = p
	if serbest and (ofs != 0.0 or bizim):
		var once := b.rotation.y
		b.rotation.y = ofs
		# W20 FX-F onarım: fark çizimden hemen önce (frame_pre_draw) yazılıyor; Godot dönüşüm bildirimlerini süreç adımında
		# topladığından gövdenin (model, eşya) yeni dönüşü RenderingServer'a ancak gelecek karede gidiyordu (_ciz): dönüş
		# karesinde kökün anlık dönüşü olduğu gibi çiziliyor, bir sonraki karede gövde eski yöne geri sıçrıyordu (stüdyo
		# xvfb 15 kare/sn: 90 -> 180 -> 117°; çürütücünün "hamle"si). Başsızda aktarım süreç adımında: zaten aynı karede
		if _fxfo and absf(once - ofs) > 1e-5:
			_ciz(b)
	_don_ofs = ofs
	rig.yaw_ofs = ofs


const EL_RAHAT := ["rahat", "sabit"]
const EL_OKUR := ["okuma", "cimdik"]

func _son_ic() -> void:
	if model == null or not is_instance_valid(kisi):
		return
	if not _zorla and (not _guncel or not kisi.is_visible_in_tree()):
		return
	_son_kare = Engine.get_process_frames()
	_devir_uzat_bak()
	if rig._held != null and is_instance_valid(rig._held) and rig._held.has_meta("devir_q"):
		rig._devir_don(get_process_delta_time(), true)      # W19M onarım (Ö4): devirde alınan eşyanın dönüşü (Rig._devir_don)
	if _dis_yazar():
		_dis_t = 0.3
		if _w2 < 1.0 and _k1:
			pass
	# W19 K1 (adım 1): karışım ağırlığı yumuşak basamak (_w2 doğrusal kalır: eşik denetimleri onu okur); doğrusal ağırlık
	# geçişin ilk ve son karesinde hızı birden açıp kesiyordu. w <= 0 ve w >= 1 dalları değişmez
	var w := smoothstep(0.0, 1.0, _w2) if _GECIS else _w2
	# W19 K1: kol ve gövdenin ağırlığı (satır sonunda kol dinlenene dek alt bedenin gerisinde kalır; öbür durumlarda w)
	var wk := smoothstep(0.0, 1.0, _w2k) if _GECIS else w
	var kol_ayri := w <= 0.0 and wk > 0.0
	# Katman 2'de pivotlar (ve eşyalar) son yazımdan beri kıpırdamadıysa kemikler zaten doğru: hesap yok
	_kolk = KolKalkan.yokla(self, _kolk)      # koldaki kalkan modelin kolunda (kol_kalkan.gd)
	if w >= 1.0 and absf(_imza - _son_imza) < 1e-6 and not _ilk_yazim and _wa <= 0.0 and not _bk_suruyor() and not _bbk_canli() \
			and (_kolk == null or not _kolk.canli()):
		_goster_yapistir()
		_yen_atla()
		if not _etek43.is_empty():
			_etek43_atla()
		return
	_son_imza = _imza
	_ilk_yazim = false
	_tam_say += 1
	_kay_esya_geri()
	if _yat_in != 0.0:
		_yat_in = 0.0
		model.position.z = 0.0
	if _dis_t > 0.0 and _k1:
		# Dış yazar bu karede başladı: karışım buradan başlar (sıçrama yok)
		w = maxf(w, 0.0)
	# Katman 1: Hip yatay ötelemesi dinlenmeye; baş Rig'den (sokak gözü)
	var dt := get_process_delta_time()
	if w <= 0.0:
		if not kol_ayri:      # kol ve gövde katman 2'deyken gövde katılımı sürer (wk ile söner)
			_gk_birak()
		_la_sonum()      # W19Y (adım 11): look_around üst kol sönümü (yalnız kol kemikleri; aşağıdaki kalça/ayak işinden bağımsız)
		_hip_sabitle(dt)
		preload("res://scripts/npc/klip_duzelt.gd").kare(self, dt)      # G34b: klibin ölçülmüş öne eğikliği ve kalça inişi (scripts/npc/klip_duzelt.gd)
		_govde_dengele(dt)      # W20 FX-A GÖVDE DENGESİ (yalnız bel; bacaklar ve leğen klibin)
		# Animasyonun en alçak ayağı dinlenme tabanından alçak/yüksekse model o kadar kalkar/iner (gömük/havada ayak yok)
		_ayak_ek = lerpf(_ayak_ek, -_klip_taban_fark() * olcek, clampf(dt / KARISIM, 0.0, 1.0))
		model.position.y = _model_y0 + _ayak_ek
		_govde_duzelt(1.0)      # W19Y (G34 bölgesi, tek satır): bebek gövdesinin adım salınımı ve eğimi modelde yok
		rig.head.position.y = _bas_y0
		if _ayak34:
			# G34: ayak dünyaya basar (kilit, yordamsal adım, zemin); leğen alçak ayağın zeminine
			var pel := _ayak34_hazir(dt, 0.0)
			var yk := pel / maxf(rig.body.global_basis.get_scale().y, 0.01)
			model.position.y += yk
			rig.head.position.y += yk
			_ayak34_uygula(1.0)
			if _dbg34:
				_ayak34_dbg("k1")
		else:
			_ayak_kilit(dt)
		if rig.stare_t > 0.0:
			_bas_ekle()
		_kol_salla(true)      # W19 FX-B: yürürken/koşarken serbest kol salınımı (bacaklar son halinde)
		# W20 FX-D KOL AYRI: kollar katman 2'de beklerken (alt beden katman 1) kolların sarkıtması ve ELLER ÖNDE karışımdan sonra
		# (_kol_sark(false), _fxd_onde(false)) uygulanıyor; burada da uygulanınca karışımın tabanı girişte ham klipten
		# düzeltilmiş klibe sıçrıyor, çıkışta ikinci geçiş kesiliyordu: el tek karede taban (W19 K1) 8°, dirsek bükümüyle
		# nihat2 16-21°, ELLER ÖNDE ile fatih 43-69° dönüyordu (kol_olc KO_BI el_d, olc/gc_*.txt). Kol ayrıda yalnız bir kez
		if _fxd0 or not kol_ayri:
			_kol_sark(true)
		_burulma_k1()
		if not kol_ayri:
			_fxd_onde(true)      # W20 FX-D ELLER ÖNDE (kaftan): burulma taşımasından sonra (katman 2'deki sırayla aynı: geçişte el ön kola göre sıçramasın)
		# W19 K1 (G34 bölgesi; yalnız dönüş koşulu): kollar bekliyorsa ("kol ayrı") alt beden katman 1'de yazıldı, aşağıda
		# yalnız gövde, baş ve kollar wk ile karışır (bacak zinciri atlanır, model ve baş yüksekliği bu değerlere geri konur)
		if not kol_ayri:
			if _sarkik and _oturbel43:
				_baldir_sarkit(0.0)
			_guncelle()
			_son_ayak_kaydet()
			return
	var k1_y := Vector2(model.position.y, rig.head.position.y)
	# Karışımın tabanı katman 1 dalındaki düzeltmelerin hepsinden aynı sırayla geçer: eksik kalan, geçişin ilk karesinde yok olup
	# gövdeyi sıçratıyordu (koşan Fatih göğüs 21°, baş 18 cm; dönüşte tersi)
	if w > 0.0 and minf(w, wk) < 1.0:
		preload("res://scripts/npc/klip_duzelt.gd").kare(self, dt)
	if w > 0.0 and wk < 1.0:
		_la_sonum()
		_govde_dengele(dt)      # W20 FX-A: karışımın tabanı katman 1'inkiyle aynı (geçişte gövde sıçramasın)
		if rig.stare_t > 0.0:
			_bas_ekle()
		_kol_salla(true)      # göğüs dönüşü, kol salınımı, bilek; ön kolun burulmasını aşağıda _burulma_k1 taşır (sıra katman 1'inki)
	if not _fxd0 and w > 0.0 and wk < 1.0:
		# W20 FX-D BİLEK GEÇİŞİ (#37 tepki başı bilek dönmesi): katman 1 klibin ön kol burulmasını ele ve bükülme kemiklerine
		# taşır (_burulma_k1); katman 2 karışımı ise taban olarak iskeletteki ham klip pozunu (taşımasız) alıyordu. Geçişin
		# ilk karesinde (w2 0,07-0,17) el ön kola göre tek karede klibin burulması kadar dönüyordu (kol_olc bpen nihat2 L
		# 13,8°, fatih L 13,6-14,9°/kare, sonraki kareler 1-6°; bilek düzeltmesi kapalıyken 33,8°), konuşma sonunda (w -> 0)
		# tersi. Karışımın tabanı katman 1'inkiyle aynı: önce taşıma
		_burulma_k1()
	var hedef := {}
	# Başvuru: gövde uzayındaki pivot dönüşü → iskelet uzayı
	var qi := _qbs.inverse()
	var hq := qi * rig.head.quaternion * _qbs
	_gk_uygula(hedef, qi)
	# G27 (G25b denetimi 2: kazan başındaki yeniçerinin çenesi göğsüne gömülü): bebeğin iri başı gövdesinin önünde
	# serbestçe eğilir; modelde aynı açı çeneyi göğse sokuyordu. Baş dönüşü BAS_EN'de sınırlanır.
	# Yalnız eğilme (salınım) sınırlanır; dikey eksen çevresindeki dönüş (bakış) serbest
	var btw := Quaternion(0.0, hq.y, 0.0, hq.w)
	if btw.length() > 0.001:
		btw = btw.normalized()
		var bsw := hq * btw.inverse()
		if bsw.w < 0.0:
			bsw = -bsw
		if bsw.get_angle() > BAS_EN:
			hq = Quaternion.IDENTITY.slerp(bsw, BAS_EN / bsw.get_angle()) * btw
	hedef[_bas_i] = (_gk_q * _boyun_q).inverse() * (hq * _bas_rest_q)
	# Oturan/çömelen: model kalçası bebeğinkinden yüksek; kök aşağı (bacak IK'sı ayağı bebeğin bileğine götürür)
	# Yalnız oturma/çömelme işinde (Ayak'ın eğimde kalçayı birkaç cm indirmesi çöküş değil)
	var cokus := clampf(-rig.body.position.y / 0.22, 0.0, 1.0) if (rig.activity in Rig.SEATED or rig.activity in COKUS_IS) else 0.0
	var y_ek := -(_kalca_m * olcek - _kalca_r) * cokus
	model.position.y = lerpf(_model_y0 + _ayak_ek, _model_y0 + y_ek, w)      # klibin taban payı da w ile söner
	_govde_duzelt(1.0 - w)      # W19Y (G34 bölgesi, tek satır): katman 1 düzeltmesi geçişte söner, katman 2'de yok
	# G25b: baş pivotu modelin inişini izler (oturan/çömelende portre, kamera ve bakış noktası modelin başında)
	rig.head.position.y = _bas_y0 + y_ek * w
	_yat_indir(w)
	if _wa > 0.0 and not kol_ayri:      # W19 K1 birleşimi: kol ayrıyken leğen ve ayak katman 1 dalında hazırlandı (iki kez ilerletilmez)
		# G34 ALT GÖVDE AYRIMI: ayakta/yürürken bacaklar animasyondan + ayak kilidi (üst gövde aşağıda bebekten). Leğenin
		# inişi kollardan ÖNCE (kol IK'sı eşyaya dünyada uzanır; model sonradan kaysa el kabzadan ayrılırdı)
		_hip_sabitle(dt)
		var pel2 := _ayak34_hazir(dt, w) * _wa
		var yk2 := pel2 / maxf(rig.body.global_basis.get_scale().y, 0.01)
		model.position.y += yk2
		rig.head.position.y += yk2
	elif _wa <= 0.0 and _yat_in == 0.0 and _durus_acik >= 0 and (_durus_acik == 1 or _durus_yt < DURUS_YUM):
		var kon := Vector2.ZERO if _salinim0 or _govde_k <= 0.0 else Vector2(model.position.x, model.position.z)
		kon += _durus_yumusat(dt, Vector2.ZERO, false)
		model.position.x = kon.x
		model.position.z = kon.y
	var skel_inv := skel.global_transform.affine_inverse()
	_omuz_kalas_yerlestir()
	_kalkan_yerlestir()
	_hamle_yerlestir(skel_inv)
	for z: Dictionary in _zincir:
		if z["tur"] == "bacak" and (_wa >= 1.0 or kol_ayri):
			continue      # G34: bacak aşağıda (_ayak34_uygula) animasyondan + ayak kilidinden; W19 K1: kol ayrıyken katman 1'de yazıldı
		if _kolk != null and z["yan"] == "l" and z["tur"] == "kol" and _kolk.surer():
			_bk.erase("l")
			continue      # kalkanı taşıyan kol: bütün yazımlardan sonra (_guncelle) kol_kalkan.gd
		var piv: Array = z["piv"]
		var d: Array = z["d"]
		var r0: Quaternion = (piv[0] as Node3D).quaternion.normalized()
		if z["tur"] == "kol" and not _o44_kavrama0:
			# G27 (G25b: Büro konukları A-pozunda): bebeğin kolu iri gövdesinden dinlenmede arm_rest_z kadar açık durur;
			# modelin gövdesi ince, aynı açı modelde kolları yana açıyordu. Dinlenme açıklığı aktarımda geri alınır.
			r0 = Quaternion(Vector3.BACK, rig.arm_rest_z * KOL_KAPA * (1.0 if z["yan"] == "l" else -1.0)) * r0
		var r1: Quaternion = r0 * (piv[1] as Node3D).quaternion.normalized()
		var r2: Quaternion = r1 * ((piv[2] as Node3D).quaternion.normalized() if piv[2] != null else Quaternion.IDENTITY)
		var g0: Quaternion = (qi * r0 * _qbs) * d[0]
		var g1: Quaternion = (qi * r1 * _qbs) * d[1]
		var g2: Quaternion = (qi * r2 * _qbs) * d[2]
		# IK: el bebeğin avucuna (eşya pivotta), ayak bebeğin bileğine
		var hdf := Vector3.INF
		var esya := false
		var bk_once: bool = FX3E_BIRAK and z["tur"] == "kol" and z.get("ik_bu", false)      # W20 FX-E onarım: önceki karede eşyadaydı
		if bk_once:
			_bk_parmak_al(z)
		var pole := Vector3.ZERO
		var kel := _omuz_kalas_el(z, skel_inv)
		if kel.is_empty():
			kel = _kalkan_el(z, skel_inv)
		if kel.is_empty() and not _hm.is_empty():
			kel = _hamle_el(z, skel_inv, g0, g1, g2)
		if not kel.is_empty():
			# W19 kapı A43: omuzdaki kalası sağ el omzun önünde alttan tutar (_omuz_kalas_yerlestir); başın üstündeki kalkanı
			# el(ler) alttan tutar (_kalkan_yerlestir); uzakta da
			hdf = kel[0]
			g2 = kel[1]
			pole = kel[2]
			esya = true
		elif _seyrek > 2:
			# W17B: uzakta (kamera SEYREK_YAKIN'dan uzak) IK yok; binicinin eli de bebeğin açılarına dönerdi: taban 22 m'de
			# eller 51 cm'den 76 cm'ye sıçrıyordu, dizgin (40 m'ye dek çizilir) izliyordu. Dizgin eli burada da hedefinde (uzak
			# ve yakın 18,5 cm). Ölçü (aynı süreç): _son uzak IK'sız 0,053 → 0,095 ms; üç karede bir
			if z["tur"] == "kol" and rig.activity == "ride" and kisi.get_parent() is Horse and not _tutuyor(z):
				if z.get("kv_poz", "") != "dizgin":
					_dizgin_tut(z)
				var dh := _dizgin_hedef(z, skel_inv)
				if not dh.is_empty():
					hdf = dh[0]
					g2 = dh[1]
					pole = dh[2]
		elif z["tur"] == "kol" and _uzanma(z["yan"]) > 0.01:
			# 0.99.140: Person.reach_to: el uzanılan noktaya (bebeğin kol açısından değil), dirsek aşağıda
			var el_u: Node3D = piv[1]
			var bas_u: Vector3 = el_u.global_transform * (el_u.get_meta("hand", Vector3.ZERO) as Vector3)
			hdf = skel_inv * bas_u.lerp(kisi.get("_uzan_hedef") as Vector3, _uzanma(z["yan"]))
			var erim_u := (float(z["a"]) + float(z["b"])) * 0.97
			var omuz_u: Vector3 = z["s"]
			if (hdf - omuz_u).length() > erim_u:
				hdf = omuz_u + (hdf - omuz_u).normalized() * erim_u      # erimin dışında: o yöne tam uzanır
			pole = skel_inv.basis * (-rig.body.global_basis.y.normalized() + rig.body.global_basis.x.normalized() * (-0.4 if z["yan"] == "l" else 0.4))
		elif z["tur"] == "kol" and _goster_yaprak(z) != null:
			# 0.99.144: gösterilen yaprak kart gibi tutulur (_goster_tutus). Öbür dallardan önce: Rig eldeki eşyayı 12 karede
			# bir sayar, konuşma el hareketi kolu oynatır; bu arada el kâğıdı bırakıp açılıyordu (12, Nihat)
			var gy := _goster_tutus(z, skel_inv)
			hdf = gy[0]
			g2 = gy[1]
			pole = gy[2]
			esya = true
			# W19M onarım 3: devirde kol karışımı hedefte (KAVRAMAAUDIT)
			var ekh := _el_hedef_karis(z, hdf, g2, pole)
			if not ekh.is_empty():
				hdf = ekh[0]
				g2 = ekh[1]
				pole = ekh[2]
		elif z["tur"] == "kol" and rig._held_read and is_instance_valid(rig._held) and rig._held.is_visible_in_tree() \
				and not (z["yan"] == "l" and _kucuk_okunan()):
			# Ayakta okunan kitap/mektup (Rig.hold_item read): iki el kenarlarında, alt yarıda (tek avuç altta, uzaktan
			# kitap havada görünüyordu: 17e kütüphane)
			var hn: Node3D = rig._held
			# tam144 (10a, Nihat'ın formu): eşya bu karede göğsün önüne yerleşir. Yerleştirme kollardan sonra çalıştığı için
			# eline aldığı ilk karede form bebeğin elindeydi: model kolu ona erimin sonuna dek (×1,18) uzanıyordu
			_okunan_yerlestir(hn)
			var hk := _esya_kutu(hn)
			var hc: Vector3 = hk[0]
			var hb: Vector3 = hk[1]
			# Kitap göğsün önünde ortada (_okunan_yerlestir): bebeğin sol kolunun zinciri kitabın o yandaki kenarına
			var ux := hn.global_basis.x.normalized()
			var yanw := skel.global_basis * (_koltuk_cati()[0] as Vector3)
			var isaret := 1.0 if (ux.dot(yanw) > 0.0) == (z["yan"] == "l") else -1.0
			var hx := Vector3(hb.x * 0.46 * isaret, -hb.y * 0.15, -hb.z * 0.1)
			hdf = skel_inv * (hn.global_transform * (hc + hx))
			# 0.99.139: dirsek aşağıda ve hafif geride (okuyan kollarını gövdesine yaslar); dirseği yana çeken kutup "tavuk
			# kanadı" yapıyordu (17e kütüphane karesi). tur8: kavramadan önce (okuma çimdiği bileği bu dirseğe göre düz tutar)
			var bb := rig.body.global_basis
			pole = skel_inv.basis * (ux * isaret * 0.3 - bb.y.normalized() - bb.z.normalized() * 0.3)
			# 0.99.139: eller kitabın iki dış kenarını kavrar (başparmak sayfada, parmaklar kapağın altında): eller kitabın
			# alt köşelerinde boşta sarkıyordu (17e Fable denetimi). Kenar, kitabın kendi uzayında (eğik çocuk düğümü)
			var kb: Dictionary = z.get("kv_b", {})
			var kit := hn.get_child(0) as Node3D if hn.get_child_count() > 0 else null
			if not kb.is_empty() and kit != null:
				var kk := _esya_kutu(kit)
				var kc: Vector3 = kk[0]
				var ks: Vector3 = kk[1]
				var kx := kit.global_basis.x.normalized()
				var isr := 1.0 if (kx.dot(yanw) > 0.0) == (z["yan"] == "l") else -1.0
				var olc := skel.global_transform.basis.get_scale().x
				# tam144: kalınlık, x dışındaki iki eksenin incesi (yatık açık kitap: y; dik tutulan kâğıt, form, telefon: z); el
				# öbür eksen boyunca uzanan kenarı kavrar. Kitaba göre yazılmıştı: kâğıtta kabza ekseni sayfaya dik, yarıçapı
				# kâğıdın boyundan (3 cm) çıkıyordu (parmaklar sayfa düzleminde kıvrılıyordu)
				var sk3 := kit.global_basis.get_scale()
				var t_ax := 1 if ks.y * sk3.y <= ks.z * sk3.z else 2
				var e_ax := 3 - t_ax
				var r_k := clampf(ks[t_ax] * sk3[t_ax] * 0.5, 0.008, 0.03)
				var ofs := Vector3(ks.x * 0.5 * isr, 0.0, 0.0)
				ofs[e_ax] = -ks[e_ax] * 0.08
				var kenar := kit.global_transform * (kc + ofs)
				var P := kenar - kx * isr * r_k
				var A := (kit.global_basis.y if e_ax == 1 else kit.global_basis.z).normalized() * -1.0
				var s_w := skel.global_transform * (z["s"] as Vector3)
				var fd := (P - (s_w + Vector3.DOWN * 0.25 * olc + kx * isr * 0.08 * olc)).normalized()
				var hkv: Array
				if _yaprak(kit).size != Vector3.ZERO:
					# tam144: ince yaprak (form, kâğıt, mektup, telefon) okur gibi tutulur: başparmak okunan yüzde, parmaklar
					# arkada, yan kenarın ortasının altında (_oku_kart; kart tutuşu kurulamayan elde çimdik). Kalın kabza ile iki
					# yumruk kâğıdı sıkıyordu
					hkv = _oku_kart(z, kb, kit, skel_inv, isr, pole)
					if hkv.is_empty():
						hkv = _cimdik(z, kb, kit, skel_inv, hdf, olc, pole)
				else:
					z["kv_tur"] = "okuma"
					hkv = _kavra_son(z, kb, skel_inv * P, (skel_inv.basis * A).normalized(), (skel_inv.basis * fd).normalized(),
						r_k / maxf(olc, 0.0001), olc, (skel_inv.basis * (-kx * isr)).normalized(), Vector3.ZERO)
				if ((hkv[0] as Vector3) - (z["s"] as Vector3)).length() <= (z["a"] + z["b"]) * 0.99:
					hdf = hkv[0]
					g2 = hkv[1]
				else:
					# Erim dışı: el kenara gider ama kavramaz (parmaklar rahat); uygulanmayan kabza KAVRAMAAUDIT'te ölçülmez
					# (denetimin kuralı: "bu karede kavrama hedefi yazılmış, IK erim içinde")
					z["kv_tur"] = ""
					z.erase("kv_t")
			if FXE_KAY2 and KAY_ESYA and _kay_w > 0.0 and z["yan"] == "l":
				# W20 FX-E onarım (#7a): K1 geçiş karışımında okunanı sağ el taşır (_kay_esya_tasi); sol el eski pozundan kenara
				# yaklaşıyor, henüz tutmuyor: kabza yazılmaz, parmaklar açık (devirde yaklaşan elin kuralı)
				z["kv_tur"] = ""
				z.erase("kv_t")
			if kisi.get("_el_yaklas") == true:
				# W19M onarım 3: devirde alanın eli kenarına yaklaşır (Person.DEVIR_YAKLAS; KAVRAMAAUDIT)
				var ekh := _el_hedef_karis(z, hdf, g2, pole, true)
				if not ekh.is_empty():
					hdf = ekh[0]
					g2 = ekh[1]
					pole = ekh[2]
			esya = true
			if not z.get("kv_tur", "") in EL_OKUR and not z.get("kv_poz", "") in EL_RAHAT:
				_rahat(z)
		elif z["tur"] == "kol" and _okuma_kitabi() != null:
			# Bağdaşta kucakta açık kitap: kitap modelin inişi kadar iner (_okuma_yerlestir), iki el kitabın iki kenarında
			var ok := _okuma_kitabi()
			var kk := _esya_kutu(ok)
			var kc: Vector3 = kk[0]
			var kb: Vector3 = kk[1]
			var kx := Vector3.ZERO
			kx[0] = kb.x * 0.42 * (-1.0 if z["yan"] == "l" else 1.0)
			if rig.activity == "write" and z["yan"] == "r":
				# Yazan el: kalemin ucu sağ sayfanın ortasında küçük satırlar çizer, el kalem boyu kadar yukarıda
				var tz := GameState.play_time      # duraklatmada akmaz (sürünce el atlamasın)
				kx[0] = kb.x * (0.2 + 0.05 * sin(tz * 1.3))
				kx[2] = kb.z * 0.12 * sin(tz * 0.45)
				_yazi_ucu = ok.global_transform * (kc + kx + Vector3(0, kb.y * 0.5, 0))
				kx[1] = kb.y * 0.5 + 0.1
			# Kitabın yerel x'i kişinin sağına bakar (bebeğin gövdesinde kurulu): sol el -x kenarında
			hdf = skel_inv * (ok.global_transform * (kc + kx))
			pole = skel_inv.basis * (rig.body.global_basis.x * (-1.0 if z["yan"] == "l" else 1.0) - rig.body.global_basis.y * 0.5)
			esya = true
			if not z.get("kv_poz", "") in EL_RAHAT:
				_rahat(z)
		elif z["tur"] == "kol" and _tufek() != null:
			var th := _tufek_el(z, skel_inv)
			if not th.is_empty():
				hdf = th[0]
				g2 = th[1]
				pole = th[2]
				esya = true
		elif z["tur"] == "kol" and _halat_var():
			var hh := _halat_tut(z, skel_inv)
			if not hh.is_empty():
				hdf = hh[0]
				pole = hh[1]
				esya = true
				if hh.size() > 2:
					g2 = hh[2]
				elif z.get("kv_poz", "") != "rahat":
					_rahat(z)
		elif z["tur"] == "kol" and z["yan"] == "r" and rig.activity == "aim" and _yay_solda():
			# 0.99.140 OKÇU: sol el yayı ileri tutar, sağ el kirişi yanağa çeker (çene altı, yay elinin doğrultusunda).
			# Bebeğin "aim" pozunda sağ kol öne uzanıyordu: modelde yay tek elle tutuluyor, germe okunmuyordu (17e 20_archery)
			# 0.99.141: çeken el modelin baş kemiğine göre çene hizasında, yüzün önünde ve çeken omuz yanında (birim: omuz–baş
			# arası). Bebeğin başı ile yay elinin arasından ölçülünce çocuk modelde hedef boynun içine düşüyor, çeken kol
			# gövdenin içinde kayboluyordu; kirişin ucu yüzde boşta kalıyordu (Fable: okçuda V tepesi yüzde, el yok)
			var gxs := skel.global_transform
			var hb: Vector3 = gxs * skel.get_bone_global_pose(_bas_i).origin
			var omz: Vector3 = gxs * skel.get_bone_global_pose(z["kem"][0]).origin
			var yay_el := el_konumu("l")
			var ileri := Vector3(yay_el.x - hb.x, 0.0, yay_el.z - hb.z).normalized()
			var yan_v := Vector3(omz.x - hb.x, 0.0, omz.z - hb.z)
			yan_v = (yan_v - ileri * yan_v.dot(ileri)).normalized()
			var u := maxf(omz.distance_to(hb), 0.05)
			var cek := hb + ileri * 0.5 * u + yan_v * 0.3 * u - Vector3.UP * 0.1 * u
			hdf = skel_inv * cek
			# Dirsek okun doğrultusunda geride, çene hizasının biraz altında. Eski kutup (-gövde x) yay tarafıydı (bebeğin sağ
			# kolu +X'te): dirsek göğsün önüne giriyor, önden çeken kol görünmüyordu (0.99.141 okçu yakın karesi). Kutbun "dışa"
			# payı büyük olunca omuz→el doğrultusunda kalıp düşüyor, geriye yalnız yukarı kalıyordu: dirsek başın üstüne
			# kalkıyor, ön kol yüzü örtüyordu (0.99.143 ilk deneme)
			pole = skel_inv.basis * (yan_v * 0.3 - ileri * 1.0 - Vector3.UP * 0.1)
			esya = true
		elif z["tur"] == "kol" and rig.activity == "whittle" and _yont_ucler() != null:
			# 0.99.140 YONTMA: sol el sopayı kucağın üstünde dibinden tutar, sopa öne-sağa-aşağı uzanır; sağ el bıçakla sopanın
			# uç yarısında kendinden dışarı çeker. Bebeğin kol açıları modelde sopayı yüz hizasına kaldırıyor, bıçak sopaya
			# değmiyordu (c21 21_vlad_whittle: "tüfek tutar gibi")
			var yu: Array = _yont_ucler()
			hdf = skel_inv * (yu[0] if z["yan"] == "l" else yu[1])
			var bbx := rig.body.global_basis
			pole = skel_inv.basis * (bbx.x.normalized() * (1.0 if z["yan"] == "l" else -1.0) * 0.0 + _yont_sag() * (-1.0 if z["yan"] == "l" else 1.0) - bbx.y.normalized() * 0.8)
			esya = true
			if not z.get("kv_poz", "") in EL_RAHAT:
				_rahat(z)
		elif z["tur"] == "kol" and z["yan"] == "l" and rig.tuck_l and _koltuk_esya() != null:
			# Koltuk altında eşya: el kalçanın yanına, dirsek dışa; üst kol eşyanın kalınlığı kadar gövdeden açık
			var kh := _koltuk_hedef(z)
			hdf = kh[0]
			pole = kh[1]
			var kt: Array = kh[2]
			if not kt.is_empty():
				# 0.99.139: avuç kitabın ön yüzünde, parmaklar uzak kenara (bebeğin sarkık bileğinin yönü değil: el kitabın
				# altından aşağı sarkıyordu, 17e)
				hdf = kt[0]
				g2 = kt[1]
			elif not z.get("kv_poz", "") in EL_RAHAT:
				_rahat(z)
		elif z["tur"] == "kol":
			var el: Node3D = piv[1]
			var yassi := false
			if z["yan"] == "r":
				_gosterilen_yerlestir()
				yassi = _yassi_yerlestir(z, skel_inv)      # W19 FX-C: yassı taşınan eşya (tepsi) modelin taşıma yerinde
			elif _tepsi_iki_mi():
				yassi = _yassi_yerlestir(z, skel_inv)      # W20 FX-E (3. tur): iki elle tutulan tepside sol el de
			# W19 FX-C: Rig._holding 12 karede bir yenilenir: ele yeni alınan tepside el o arada bebeğin tutuş pozunu izliyor,
			# tepsiye gitmiyordu. Yerleştirilen yassı eşya tutulmuş sayılır (el kavramayla tepsiye gider)
			esya = _tutuyor(z) or yassi
			# G27 (G25b denetimi 8, yatma pozunda havadaki kollar): duruş pozlarında (DurusKit: el dizde, başın altında,
			# yerde) el de bebeğin avucuna gider; yalnız dönüş aktarımında modelin uzun kolu başın önünde çaprazlanıyordu
			if el.has_meta("hand") and (esya or rig.activity in IS_KOL or kisi.get("_carried") != null or not rig._durus.is_empty()):
				hdf = skel_inv * (el.global_transform * (el.get_meta("hand") as Vector3))
				if _yat_in != 0.0 and not esya:
					hdf = _yat_el(z, hdf, skel_inv)
				if esya:
					hdf += _devir_uzat(z, hdf, skel_inv)
					# G27 KAVRAMA: tabloda olan eşyada el kabzaya (avuç ortası, bilek yönü, parmaklar); yoksa eski tutuş
					var kv := _kavrama(z, el, skel_inv, hdf)
					if yassi and _tepsi_iki_mi():
						kv = _tepsi_el(z, skel_inv)
					if kv.is_empty():
						hdf = _tutus(z, el, hdf, skel_inv)
					else:
						hdf = kv[0]
						g2 = kv[1]
						pole = kv[2]
						var yak: bool = kisi.get("_el_yaklas") == true
						if yak or TUT_HEDEF_KARIS:
							# W19M onarım 3: devirde alanın eli eşyaya yaklaşır (Person.DEVIR_YAKLAS; KAVRAMAAUDIT)
							# W19 e7 (#44): eşya kavrayan kolda öbür karışımlar da (verenin okumadan uzatmaya geçişi, DEVIR_KOL)
							# hedefte: kemik slerp'i (_el_karis) eli son çizilen poza çekerken kavrama hedefi yeni tutuşta
							# kalıyordu; karışımın ilk karesinde el çimdikten 1-2,6 cm (12/leblebi başsız ~%30 KAVRAMAAUDIT)
							var ekh := _el_hedef_karis(z, hdf, g2, pole, yak)
							if not ekh.is_empty():
								hdf = ekh[0]
								g2 = ekh[1]
								pole = ekh[2]
			var tutun := false      # W20 FX-F onarım: tırmanan el basamağı kavradı (parmaklar kavramada, _rahat yazmaz)
			if not esya and el.has_meta("hand") and _tirmanis():
				var bt := _basamak_tut(z, el, skel_inv)
				hdf = bt[0]
				if bt.size() > 1:
					g2 = bt[1]
					tutun = true
			z["tutun"] = tutun
			if not esya and el.has_meta("hand"):
				var ie := _iki_el(z, el, skel_inv)
				if ie.is_empty() and kisi.get("_carried") != null:
					ie = _kucak(z, el, skel_inv, hdf)
				if not ie.is_empty():
					esya = true
					hdf = ie[0]
					g2 = ie[1]
					if FX3E_KUCAK and ie.size() > 2:
						pole = ie[2]      # W20 FX-E: kucakta dirsek kutbu hiç okunmuyordu (dirsek klibin düzleminde kalıyordu)
			if TEMAS and not esya and not tutun:
				var te := _temas_el(z, skel_inv)
				if not te.is_empty():
					esya = true
					hdf = te[0]
					pole = te[1]
					if te.size() > 2:
						g2 = te[2]
					elif not z.get("kv_poz", "") in ["rahat", "sabit"]:
						_rahat(z)
			if not esya and rig.activity == "ride" and kisi.get_parent() is Horse:
				# 0.99.144 inceleme13 (28o Fatih atta, iki ajan 4/4: "el düz ve parmaklar açık, dizgini kavramıyor, dizgin
				# avucun altından geçiyor"): dizgin (Horse._dizgin_guncelle) avucun ortasına gelir; el onu yumrukla kavrar
				if z.get("kv_poz", "") != "dizgin":
					_dizgin_tut(z)
				var dh := _dizgin_hedef(z, skel_inv)
				if not dh.is_empty():
					hdf = dh[0]
					g2 = dh[1]
					pole = dh[2]
			elif not esya and not tutun and not z.get("kv_poz", "") in EL_RAHAT and (_fxd0 or z.get("kv_poz", "") != "acik"):
				_rahat(z)      # W20 FX-D: açık el (irkilme) _fxd_parmak'ın; W20 FX-F: basamağı kavrayan elin parmakları kavramada
			# 0.99.144 JEST (17 Nihat, "penguen"): konuşma jestinde (Rig.JEST_MODEL) bilek düz (bebeğin bileği jestte 0,36 rada
			# dek geriye bükülüyor, modelde el ön koldan kırık duruyordu); üst kol kendi ekseninde döner (dirsek yerinde kalır,
			# ön kol dışa açılır), avuç ön kol ekseninde yukarı döner (aşağıda burulma kemiklerine paylaşılır). Eşya/IK yoksa.
			# W19 birleşik (k2v3 ÖNEMLİ, ağırlık uçurumu): emote kilidi bitince ya da konuşurken durunca yayın dönüş ağırlığı
			# tek karede 0->1 (dönüş sonunda 1->0) oluyor, bilek düzleştirme/burulma/sapma anahtarlanıp el ön kola göre
			# 20-33 derece tek karede dönüyordu (psoh_q fatih 32,633; proj_ykq 7,233). Yalnız el yönelimi için ağırlık
			# zamanla sınırlı değişir (_jw_yumusat); kol sarkıtma (_kol_sark/_sark) ham ağırlıkta kalır.
			var jw := _jw_yumusat(z["yan"], rig.jest_agirlik(z["yan"]))
			var jw_konus := jw
			# W20 FX-D BURULMA: burulma/avuç yayın kendi kanalı (jest_ek, ω JP_OM 11) zaten jestin ilerleyişini izler; ayrıca el
			# ağırlığıyla (ω × 0,6, üstüne _jw_yumusat) çarpılınca kalkışta iki kez sönüyordu: dirsek %65 bükükken burulma %25
			# (t 0,2 sn), %84'te %50 (0,3 sn). Bükülen ön kol içe dönmeden dışa bakıyor, el kalçanın yanından yana süpürüyordu
			# (12 nihat on34, W19 FX-A kalan 5). Burulma ağırlığı jw'nin BURUL_W'de doyan smoothstep'i
			var jek_w := jw if _fxd0 else smoothstep(0.0, BURUL_W, jw)
			# G38: modele özel sabit avuç payı (fatih 0,43 rad) yayı izlemez; BURUL_W'de doyan ağırlıkla 2-3 karede açılıyordu (laugh
			# dönüşü L 13,1°/kare). Kendi payı jestin bütün ağırlığı boyunca açılır
			var jek := rig.jest_kol(z["yan"]) * Vector2(1.0, 1.0 if _fx3a0 else JEST_AVUC_KAT) * jek_w \
				+ Vector2(0.0, float(JEST_AVUC.get(ad, 0.0))) * (smoothstep(0.0, 1.0, jw) if _kalkik else jek_w)
			if not _fx3a0:
				jek.y = minf(jek.y, JEST_AVUC_EN)
			if rig.activity == "ride" and kv_dizgin_ok(z) and not _o44_binis0:
				# Binici (dizgin elde): bilek düz, ön kol içe döner (üst kol kendi ekseninde): eller eğerin önünde yaklaşır
				jw = 1.0
				jek = Vector2(BINIS_BURULMA, 0.0)
			if not esya and hdf == Vector3.INF and jw > 0.0:
				var jyon := -1.0 if z["yan"] == "r" else 1.0
				var jbq: Quaternion = (piv[2] as Node3D).quaternion.normalized() if piv[2] != null else Quaternion.IDENTITY
				g2 = (qi * (r1 * jbq.slerp(Quaternion.IDENTITY, jw)) * _qbs) * d[2]
				var jtq := Quaternion((g0 * (z["off1"] as Vector3)).normalized(), jek.x * jyon)
				g0 = jtq * g0
				g1 = jtq * g1
				g2 = Quaternion((g1 * (z["off2"] as Vector3)).normalized(), jek.y * jyon) * jtq * g2
				if jw_konus > 0.0 and not _o44_jestsapma0:
					g2 = g2 * _jest_sapma(z, jw_konus)
		# W19M onarım (G34 bölgesi, tek dokunuş: `or _bacak_kuyruk`): kilit kalkınca bacak katman 1'e inene dek IK'da kalır
		elif piv[2] != null and (cokus > 0.02 or absf(rig.body.position.y) > 0.01 or rig.activity != "" or rig.lock > 0 or rig.yuruyor \
				or absf(rig.body.rotation.x) > 0.15 or absf((piv[0] as Node3D).rotation.x) > 0.12 or _bacak_kuyruk):
			var ank: Node3D = piv[2]
			var tw := ank.global_transform * Vector3(0, -RIG_TABAN, 0)
			hdf = skel_inv * tw + Vector3(0, ayak_taban(z["kem"][2]) if z["tur"] == "bacak" else _ayak_taban, 0)
			if z["tur"] == "bacak" and cokus > 0.3 and not _o44_diz0:
				# 0.99.140: oturuşta diz bebeğin dizinin yönünde. Bağdaşta bebeğin bileği modelin kalçasının dibine düşüyordu
				# (modelin uyluğu uzun, baldırı uyluğundan da uzun): iki kemikli çözüm dizi kalçanın arkasına ve havaya atıyor,
				# kaftan arkaya gerilip Tripo'nun kara boyadığı iç yüzü açılıyordu (17e ders karesi). Bağdaşta ayak, bebeğin uyluk
				# ve baldır yönleri modelin kendi kemik boylarıyla izlenerek bulunur; diz o yönde.
				var kn_g := (piv[1] as Node3D).global_position
				var ut := skel_inv.basis * (kn_g - (piv[0] as Node3D).global_position)
				pole = ut
				if rig.activity in Rig.BAGDAS:
					var bt := skel_inv.basis * (tw - kn_g)
					if ut.length() > 0.0001 and bt.length() > 0.0001:
						hdf = (z["s"] as Vector3) + ut.normalized() * float(z["a"]) * 0.97 + bt.normalized() * float(z["b"]) * 0.97
						if _bagdas43:
							var yk := (skel_inv.basis * Vector3.UP).normalized()
							hdf += _dik_on * (BAGDAS_CAPRAZ if z["yan"] == "l" else -BAGDAS_CAPRAZ) / maxf(_dunya_olcek(), 0.01)
							g2 = _bagdas_ayak(z["yan"] == "l", bt.normalized(), yk, d[2]).slerp(g2, 1.0 - smoothstep(0.3, 0.8, cokus))
		var kem: Array = z["kem"]
		var uzat := 1.0
		# Erimin dışındaki el hedefi: kol tek karede IK'den bebeğin açılarına (ya da tersine) dönünce ön kol 40-55° sıçrıyordu
		# (iterken, yük alırken el tam erim sınırında). Sınırın ERIM_PAY ötesine dek düz kol hedefe bakar, açılara yumuşak geçer
		var erim_o: float = (hdf - (z["s"] as Vector3)).length() / float(z["a"] + z["b"]) if hdf != Vector3.INF else 9.0
		if hdf != Vector3.INF and (esya or z["tur"] == "bacak" or erim_o <= (1.0 if _bkis0 or _tirmanis() else 1.0 + ERIM_PAY)):
			# Eşya kolun eriminin dışında (asılı kova, buhurdan): kol en çok %18 uzar (el eşyadan kopmasın; konumla, kalınlaşmaz)
			if esya:
				uzat = clampf((hdf - (z["s"] as Vector3)).length() / ((z["a"] + z["b"]) * 0.995), 1.0, UZAT_EN)
			var sonuc := _ik(z, g0, g1, hdf, uzat, Vector3.INF, pole)
			if esya:
				z["hedef_w"] = skel.global_transform * hdf
				z["ik_arg"] = [g0, g1, hdf, uzat, pole, g2]
			elif z["tur"] == "kol" and erim_o > 1.0:
				var we := 1.0 - smoothstep(1.0, 1.0 + ERIM_PAY, erim_o)
				sonuc = [g0.slerp(sonuc[0], we), g1.slerp(sonuc[1], we)]
			g0 = sonuc[0]
			g1 = sonuc[1]
		z["ik_bu"] = hdf != Vector3.INF and esya
		if z["ik_bu"] and not _bk.is_empty():
			_bk.erase(z["yan"])      # W20 FX-E onarım: bırakıp hemen yeniden tutan el (0 mızraklılar) karışımın eski pozuna çekilmesin
		# W19E: katman 2'de herhangi bir IK hedefi (uzanma, gösterme, eşya, dizgin): sarkıtma bu kola dokunmaz (_kol_sark3)
		z["ik_var"] = hdf != Vector3.INF
		if z["tur"] == "kol" and (uzat != 1.0 or z.get("uzat", 1.0) != 1.0):
			# G27 (G25b denetimi 1, gerilmiş kol): uzama kemik ölçeğiyle değil (tekdüze ölçek kolu kalınlaştırıyordu: çekiçli
			# demircinin kolu gövde kalınlığındaydı), KOL_UZUN gibi konumla: ön kol ve el kemik ekseni boyunca ötelenir
			z["uzat"] = uzat
			_kol_konum(z, uzat)
		if z["tur"] == "kol":
			# 0.99.144 burulma dağıtımı: ön kol dirsekte kendi ekseninde dönmez, elin ön kol eksenindeki dönüşü bükülme
			# kemiklerine paylaşılır (bilekte sıkılmış bez yok)
			g1 = _onkol_salinim(z, g0, g1)
			_burulma_dagit(z, g1.inverse() * g2, hedef)
		hedef[kem[0]] = (z["par_q"] as Quaternion).inverse() * g0
		hedef[kem[1]] = g0.inverse() * g1
		hedef[kem[2]] = g1.inverse() * g2
		if z["tur"] == "kol":
			_el_karis(z, kem, hedef)
			if bk_once and not z["ik_bu"]:
				_bk_basla(z, g0, g1, wk)
			# İşin el hedefi (yük, kürek, uzanma) açılırken ve kapanırken de: kol tek karede bebeğin açısından hedefe 45-55°,
			# bırakınca 30-88° dönüyordu. GDERI_BKIS0=1: eskisi
			var is_ik := 2 if z["ik_bu"] else (1 if z["ik_var"] else 0)
			if not _bkis0 and _tirmanis():
				_bk.erase(z["yan"])      # tırmanan el basamaktan basamağa kendi geçişiyle gider
			elif not _bkis0 and is_ik == 1 and z["yan"] == "l" and rig.tuck_l:
				pass      # koltuk altındaki eşyayı kol taşır: geciken el kitabı 0,2 sn havada bırakıyordu (17 şehzade); işten gelen elin geçişi (_bk_parmak) sürer
			elif not _bkis0 and is_ik < 2 and int(z.get("ik_is", is_ik)) + is_ik == 1:
				z["bk_p"] = {}
				_bk_basla(z, g0, g1, wk)
			z["ik_is"] = is_ik
	# Zincir dışı kemikler (omurga, köprücük, bükülme kemikleri) dinlenmeye: tam katman 2'de yalnız bir kez (animasyon
	# yazmadıkça yerinde kalırlar)
	if w < 1.0 or not _rest_yazildi or _wa > 0.0:
		if _wa > 0.0:
			_parmak34_mi(-1)      # HIZ 44: liste kurulu olsun; aşağıda kemik başına işlev çağrısı yok
		for j in _yazilan.size():
			var i := _yazilan[j]
			if hedef.has(i):
				continue      # aşağıda yazılır: iki kez karışınca gövde katılımı başlarken/biterken ağırlık atlıyordu (omurga 2,4°, baş 2 cm)
			var q: Quaternion = _yazilan_q[j]
			# W19 K1: gövde ve kol bükülmeleri kollarla (wk), alt beden w ile
			var wi := w if _alt_kem.has(i) else wk
			if wi < 1.0:
				q = skel.get_bone_pose_rotation(i).slerp(q, wi)
			if _wa > 0.0 and _parmak34.has(i):
				# G34d: bacak animasyondan (GAyak) iken parmak da animasyonun (dinlenmedeki düz parmak, burun aşağı ayakta 5 cm zemine giriyordu)
				q = q.slerp(skel.get_bone_pose_rotation(i), _wa)
			skel.set_bone_pose_rotation(i, q)
		_rest_yazildi = w >= 1.0
	for i: int in hedef:
		var q: Quaternion = hedef[i]
		# W19 K1: kol, baş ve burulma kemikleri wk ile; kol beklerken yürüme başladıysa donmuş hedefle
		var wi := w
		if not _alt_kem.has(i):
			wi = wk
			if _GECIS:
				q = _kol_don.get(i, q)
				# W19 K1 (tur 2): k1 düştüğü karenin hedefinden canlı bebeğe (_isle; sıçramasız giriş)
				if _kay_w > 0.0 and _kay_q.has(i):
					q = q.slerp(_kay_q[i], smoothstep(0.0, 1.0, _kay_w))
				q = _bk_karis(i, q)
				_kol_son[i] = q
		if wi < 1.0:
			q = skel.get_bone_pose_rotation(i).slerp(q, wi)
		skel.set_bone_pose_rotation(i, q)
	if not _bk.is_empty():
		_bk_parmak()
	if kol_ayri:
		# W19 K1: alt beden katman 1 dalında yazıldı (_hip_sabitle, _ayak_kilit, _ayak_ek); onun model ve baş yüksekliği
		model.position.y = k1_y.x
		rig.head.position.y = k1_y.y
		_kol_salla(false)      # W19 FX-B (bacaklar katman 1'de, klipten)
		_kol_sark(false)
		_fxd_onde(false)      # W20 FX-D ELLER ÖNDE
		_tutus_son(wk)
		_kay_esya_tasi(false)
		if _sarkik and _oturbel43:
			_baldir_sarkit(0.0)
		_guncelle()
		_son_ayak_kaydet()
		return
	_baldir_sarkit(smoothstep(0.3, 0.8, cokus) * w if rig.activity in Rig.BAGDAS and etekli(ad) else 0.0)
	if w >= 1.0:
		_hip_ilk = true
	if w < 1.0:
		if _wa <= 0.0:
			_hip_sabitle(dt)
		# Kalça da w kadar dinlenmede: w 1'e varınca (ya da 1'den ayrılınca) tek karede 2-12 cm atlıyordu
		skel.set_bone_pose_position(_hip_i, skel.get_bone_pose_position(_hip_i).lerp(_hip_rest_p, w))
	elif not _hip_rest or _wa > 0.0:
		skel.set_bone_pose_position(_hip_i, _hip_rest_p)
	_hip_rest = w >= 1.0 and _wa <= 0.0
	_kilit = [Vector3.INF, Vector3.INF]
	if _wa > 0.0:
		_ayak34_uygula(_wa)
	elif _ga != null and _ga.kip != 0:
		_ga.sifirla()
	if _dbg34:
		_ayak34_dbg("k2")
	_kalk_son = 0.0
	if cokus > 0.02:
		_zemin_tut(y_ek * w, w)
	_bb_kilit()      # W20 (#63 2a): bebeğin bacağında basan ayak yerinde kalır, uzaklaşınca adım atar
	_kol_salla(false, _wa)      # W19 FX-B: bacaklar klipten (_wa) olduğu kadar
	_kol_sark(false)
	_fxd_onde(false)      # W20 FX-D ELLER ÖNDE
	_tutus_son(wk)
	_kay_esya_tasi(_kalk_son > 0.0)
	_guncelle()
	_son_ayak_kaydet()
	if rig.tuck_l:
		_koltuk_yerlestir()
	var okk := _okuma_kitabi()
	if okk != null:
		_okuma_yerlestir(okk)
		if rig.activity == "write":
			_kalem_yerlestir()
	if rig.activity == "whittle":
		_yont_yerlestir()
	elif _yont_kopya != null:
		_yont_bitir()
	if rig._held_read and is_instance_valid(rig._held):
		_okunan_yerlestir(rig._held)
		# W20 FX-E onarım (#7a): okunan eşya denetimden (_guncelle) SONRA burada planlanan yerine yeniden konuyordu: karışımda
		# kabza ve denetim çizilen sağ elle taşınmış eşyayı görüyor, ekranda ise eşya plandaydı (çizim sonrası ölçü, xvfb
		# kay_kare oyun=1: sağ el formdan karışımda 11,7 cm, durağanda 3,0 cm). Aynı taşıma çizilen karede de uygulanır
		if FXE_KAY2 and _kay_tasinan == rig._held:
			rig._held.global_transform = _kay_dw * rig._held.global_transform
			_ciz(rig._held)
	_goster_ele()
	_kiris_guncelle()
	# Kemiğe bağlı eşyalar (eldeki silah, bayrak sopası): iskelet bu karede güncellendi, onlar da bu karede çizilsin (_ciz)
	if not _bassiz:
		for c in skel.get_children():
			if c is BoneAttachment3D:
				_ciz(c)


## 0.99.141: nişanda (aim, yay solda) kiriş sağ elin işaret ve orta parmağının ikinci boğumuna gerilir; nişan bitince düz.
## Elin son hâli (IK'dan sonra) kullanılır.
func _kiris_guncelle() -> void:
	var w: Node3D = null
	for z: Dictionary in _zincir:
		if z["tur"] == "kol" and z["yan"] == "l" and str(z.get("kv_tur", "")) == "bow":
			var e: Array = z.get("kv_e", [])
			if e.size() > 1 and is_instance_valid(e[1]) and (e[1] as Node3D).has_meta("gderi_silah"):
				var m: Array = (e[1] as Node3D).get_meta("gderi_silah")
				if is_instance_valid(m[0]):
					w = m[0]
	if w == null:
		return
	var cek: bool = rig.activity == "aim" and _yay_solda() and rig._holding[0]
	if not cek:
		if w.get_meta("kiris_cekili", false):
			Kavrama.kiris_cek(w, null)
			w.set_meta("kiris_cekili", false)
		return
	# Kişinin sağ kolunun kemik öneki (modelde "L_"/"R_" adları kişinin sağ/soluyla ters olabilir)
	var y := ""
	var el_i := -1
	for z: Dictionary in _zincir:
		if z["tur"] == "kol" and z["yan"] == "r":
			el_i = z["kem"][2]
			y = skel.get_bone_name(el_i).substr(0, 2)
	if el_i < 0:
		return
	var gx := skel.global_transform
	var n := 0
	var p := Vector3.ZERO
	for b in [y + "Index2", y + "Middle2"]:
		var i := skel.find_bone(b)
		if i >= 0:
			p += gx * skel.get_bone_global_pose(i).origin
			n += 1
	if n == 0:
		p = gx * skel.get_bone_global_pose(el_i).origin
		n = 1
	Kavrama.kiris_cek(w, p / n)
	w.set_meta("kiris_cekili", true)


## 0.99.140 BAĞDAŞTA ETEK (17e 06_seated, 08_write; Fable c21/c24): uzun giysilide baldırın önünde sarkan kumaş baldır
## bükülme kemiklerine bağlı; bağdaşta baldır yatay dönünce kumaşın "önü" yukarı döner, kucakta duvar gibi kalkıyor, iç
## yüzü (gölgede) koyu levhalar gibi görünüyordu. Bağdaşta bu kemikler ayaktaki duruşlarında (dik) kalır: kumaş dizden
## aşağı sarkar, kucakta kabarmaz. Baldırın kendisi ve ayak gerçek pozda (ayak kumaşın altından görünür). Kalkınca dinlenmeye.
const SARK_KEMIK := ["CalfTwist01", "CalfTwist02"]
const SARK_UYLUK := 1.0           # uyluğun diz ucundaki bükülme kemiği de sarkar (leğen ucundaki kucağı taşır, kalır)
var _sarkik := false

func _baldir_sarkit(k: float) -> void:
	if _o44_sarkik0:
		k = 0.0
	if k <= 0.0 and not _sarkik:
		return
	var ku := _o44_sark_u
	var adlar: Array = []
	for yan in ["L_", "R_"]:
		for nm in SARK_KEMIK:
			adlar.append([yan + nm, 1.0])
		if ku > 0.0:
			for nm in ["ThighTwist02"]:
				adlar.append([yan + nm, ku])
	if k <= 0.0:
		if _sarkik:
			for a: Array in adlar:
				var bi := skel.find_bone(a[0])
				if bi >= 0:
					skel.set_bone_pose_rotation(bi, skel.get_bone_rest(bi).basis.get_rotation_quaternion())
			_sarkik = false
		return
	_sarkik = true
	for a: Array in adlar:
		var bi := skel.find_bone(a[0])
		if bi < 0:
			continue
		var par := skel.get_bone_parent(bi)
		var par_q := skel.get_bone_global_pose(par).basis.orthonormalized().get_rotation_quaternion()
		var hedef_q := skel.get_bone_global_rest(bi).basis.orthonormalized().get_rotation_quaternion()
		var rest_l := skel.get_bone_rest(bi).basis.get_rotation_quaternion()
		skel.set_bone_pose_rotation(bi, rest_l.slerp(par_q.inverse() * hedef_q, k * float(a[1])))


## G44 YATAN YERE DEĞER: DurusKit'in sırtüstü pozunda kalça bebeğin kalınlığına (29 cm) göre duruyor; modelin sırtı ince
## olduğundan 158 modelde yerden ortanca 10 cm havadaydı, kalın pelerinliler ise yere gömülüydü. Model, sırtının ölçülmüş derinliği
## (_yat_d) kadar yere iner ya da kalkar; eller onunla gelir ve karnına değer. Bebek (ayak hedefi, POSEAUDIT) oynamaz. GDERI_YATYER0=1: eskisi
static var _yatyer := not OS.has_environment("GDERI_YATYER0")
const YAT_EN := 0.25
const YAT_BOHCA := 0.6
const YAT_EL := 0.03      # avuç ortasının karın yüzeyinden yüksekliği

func _yat_indir(w: float) -> void:
	if rig.activity != "sirt_uzan" or not _yatyer or _yat_d.x <= 0.0:
		return
	var up := kisi.global_basis.y.normalized()
	var yatik := smoothstep(0.7, 0.98, rig.body.global_basis.z.normalized().dot(up)) * w
	if yatik <= 0.0:
		return
	var gx := skel.global_transform
	var h := (gx * skel.get_bone_global_pose(_hip_i).origin - kisi.global_position).dot(up)
	_yat_in = clampf(h - _yat_d.x * gx.basis.get_scale().y, -YAT_EN, YAT_EN) * yatik
	model.position.z = -_yat_in / maxf(rig.body.global_basis.get_scale().y, 0.01)
	# başın altındaki bohça bebeğin yükseğe duran başına göre 17 cm; inen başın altında ezilir
	var bohca: Node3D = (rig._durus.get("props", {}) as Dictionary).get("holder")
	if bohca != null:
		bohca.scale.y = lerpf(1.0, YAT_BOHCA, yatik)


## Karnın üstündeki el: bebeğin karnı kalın, ince modelde el 10-18 cm havada duruyordu. Kol yetişmezse el aynı yükseklikte omuza
## doğru kayar (erim dışındaki hedefte IK yapılmıyor, el bebeğin açısıyla havada kalıyordu)
func _yat_el(z: Dictionary, hdf: Vector3, skel_inv: Transform3D) -> Vector3:
	var up := kisi.global_basis.y.normalized()
	var gx := skel.global_transform
	var y := (gx * hdf - kisi.global_position).dot(up)
	var karin := (_yat_d.x + _yat_d.y) * gx.basis.get_scale().y + YAT_EL
	hdf -= skel_inv.basis * (up * maxf(_yat_in, y - karin))
	var u := (skel_inv.basis * up).normalized()
	var v: Vector3 = hdf - z["s"]
	var dik := u * v.dot(u)
	var er := (float(z["a"]) + float(z["b"])) * 0.97
	return (z["s"] as Vector3) + dik + (v - dik).limit_length(sqrt(maxf(er * er - dik.length_squared(), 0.0)))


## G27 (G25b denetimi 3, diz çökme ve oturmada toprağa gömülme): model kalçası bebeğinkinden yüksek, uyluğu uzun; kök
## kalça farkı kadar inince diz ve kalça yere giriyordu. Yazımdan sonra dizlerin (yarıçap DIZ_R), ayak tabanlarının ve
## kalçanın (KALCA_R) en alçağı kişinin zemininin altındaysa model o kadar kalkar (en çok inişin kendisi kadar).
const DIZ_R := 0.05
var _kalk_son := 0.0
const KALCA_R := 0.1

## G43 BAĞDAŞ YERE OTURUR (ana oturumun gözü, GOZ_D43_2): ayaklar burun aşağı zeminin 10-35 cm içindeydi, iki baldır iç içe,
## uzun giyside dizden sarkan kumaş ayaktaki gibi dimdik iniyor, zeminin 50 cm altında bitiyordu (kaftan yerde kesik).
## Ayak baldırın doğrultusunda, dış kenarının üstüne yatar (sırtı öne bakar); bir baldır öbürünün önünden geçer; kumaş yere
## değince boyu diz yüksekliğine toplanır, etek ucu yerde kalır (_etek_ser). GDERI_BAGDAS0=1: eskisi
static var _bagdas43 := not OS.has_environment("GDERI_BAGDAS0")
const BAGDAS_CAPRAZ := 0.055
const BAGDAS_DIZ_R := 0.08
const BAGDAS_AYAK_R := 0.05
const BAGDAS_KALCA_R := 0.135
var _serili := false

func _bagdas_ayak(sol: bool, bt: Vector3, yk: Vector3, dinl: Quaternion) -> Quaternion:
	var t := bt - yk * bt.dot(yk)
	if t.length() < 0.01:
		return dinl
	t = (t.normalized() + _dik_on * 0.35).normalized()
	var u := t.cross(-yk if sol else yk).normalized()
	var ry := Vector3.UP
	var yeni := Basis(u.cross(t), u, t)
	var eski := Basis(ry.cross(_dik_on).normalized(), ry, _dik_on)
	return Quaternion((yeni * eski.transposed()).orthonormalized()) * dinl


func _etek_ser() -> void:
	var acik := (_og_t >= 0.0 or rig.activity in Rig.BAGDAS) and etekli(ad)
	var var_mi := false
	var sc := maxf(_dunya_olcek(), 0.01)
	var gx := skel.global_transform
	for yan: String in ["L_", "R_"]:
		for nm: String in ["ThighTwist02", "CalfTwist01"]:
			var bi := skel.find_bone(yan + nm)
			if bi < 0:
				continue
			var s := 1.0
			if acik:
				var t := gx * skel.get_bone_global_pose(bi)
				var boy: float = (_grest[bi] as Transform3D).origin.y
				var h := (t.origin.y - kisi.global_position.y) / sc
				# Kemik ekseni (y) ne kadar dikse kumaş o kadar aşağı sarkıyor; yatay bacağın kumaşı kısalmaz
				s = lerpf(1.0, clampf(h / maxf(boy, 0.05), 0.05, 1.0), smoothstep(0.5, 0.9, absf(t.basis.y.normalized().y)))
			if s < 0.999:
				var_mi = true
			if s < 0.999 or _serili:
				skel.set_bone_pose_scale(bi, Vector3(1.0, s, 1.0))
	if var_mi or _serili:
		_serili = var_mi
		if not _bassiz:
			skel.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)


func _zemin_tut(inis: float, w: float) -> void:
	var bag := _bagdas43 and rig.activity in Rig.BAGDAS
	var gx := skel.global_transform
	var sc := _dunya_olcek()
	var zemin := kisi.global_position.y
	var en := 1e9
	for z: Dictionary in _zincir:
		if z["tur"] != "bacak":
			continue
		# G43: bağdaşta diz ve ayak yan yatar; etin kalınlığı bilekten tabana değil, dizden ve bilekten dışa ölçülür
		en = minf(en, (gx * skel.get_bone_global_pose(z["kem"][1]).origin).y - (BAGDAS_DIZ_R if bag else DIZ_R))
		en = minf(en, (gx * skel.get_bone_global_pose(z["kem"][2]).origin).y - (BAGDAS_AYAK_R if bag else ayak_taban(z["kem"][2]) * sc))
	en = minf(en, (gx * skel.get_bone_global_pose(_hip_i).origin).y - (BAGDAS_KALCA_R if bag else KALCA_R))
	var acik := zemin - en
	if acik > 0.0:
		var kalk := minf(acik, absf(inis) + (0.1 if bag else 0.02))
		_kalk_son = kalk
		var gx0 := skel.global_transform
		# kalk dünya birimi; model ve baş pivotu bebeğin gövdesinin yerel biriminde (kişi/çocuk ölçeği)
		var yk := kalk / maxf(rig.body.global_basis.get_scale().y, 0.01)
		model.position.y += yk
		rig.head.position.y += yk
		if w >= 1.0:
			_kol_yeniden(gx0)


## ---------------------------------------------------------------------------------------------------------------------
## 0.99.138 KOLTUK ALTI (Person.tuck; sahibi, 17e: "kitap havada, kimse eşya tutmuyor"): eşya bebeğin sol kol pivotuna
## bebek ölçüsünde bağlıydı; model onu bilmiyordu (kitap gizli bebeğin koltuğunda, modelin yanında havada). Şimdi eşya her
## yazımda modelin sol üst kolu ile gövdesinin arasına konur (kalınlığı gövde yüzeyinden dışa, boyu üst kol boyunca);
## sol el kalçanın yanına iner, dirsek dışa: üst kol eşyanın dışından geçer.

## Bağdaş kurmuş okuyanın kucağındaki açık kitap (Person.set_activity("read_ground") kurar; bebeğin gövdesinde)
func _okuma_kitabi() -> Node3D:
	if rig.activity != "read_ground" and rig.activity != "write":      # 0.99.140: yazarken de defter kucakta
		return null
	var tl = kisi.get("_tools")
	if tl is Array and not (tl as Array).is_empty() and is_instance_valid(tl[0]) and (tl[0] as Node3D).visible:
		return tl[0]
	return null


## 0.99.140 PABUÇ: ayağın üstüne deri pabuç kabuğu (17e: şehzade basamaktaki kırmızı pabuçlarını giyer). Pabuç modeli tek
## parça çift olduğundan ayağa takılamıyor; köşe rengiyle boyamak sarı mestin üstünde turuncu bir burun yapıyordu (c21
## 10_shoes_on). Ayak/parmak kemiğine ağırlıklı (≥ PABUC_AGIRLIK) üçgenler kopyalanır, normal yönünde PABUC_KAT kadar
## kabartılır, aynı iskelete aynı deriyle bağlanır (ayakla yürür); malzeme dokunun parlaklığını pabuç rengiyle boyar (deri
## dokusu kalır, tek görsel dil). Bir kez kurulur; pabuc_cikar() kaldırır.
const PABUC_AGIRLIK := 0.55
const PABUC_KAT := 0.006
const PABUC_SHADER := """shader_type spatial;
render_mode diffuse_toon, specular_toon, cull_back;
uniform sampler2D doku : source_color, filter_linear_mipmap;
uniform vec4 renk : source_color;
void fragment() {
	vec3 c = texture(doku, UV).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	ALBEDO = renk.rgb * (0.55 + l * 0.9);
	ROUGHNESS = 0.75;
	SPECULAR = 0.2;
}
"""
var _pabuc: Array[MeshInstance3D] = []

func pabuc_giy(renk: Color) -> void:
	if model == null or skel == null or not _pabuc.is_empty():
		return
	var sh := Shader.new()
	sh.code = PABUC_SHADER
	for c in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null or mi.has_meta("pabuc"):
			continue
		var ayak_b := {}
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			var bn := skel.get_bone_name(bi) if bi >= 0 else str(mi.skin.get_bind_name(b))
			if bn.contains("Foot") or bn.contains("Toe"):
				ayak_b[b] = true
		if ayak_b.is_empty():
			continue
		var yeni := ArrayMesh.new()
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			if not (arr[Mesh.ARRAY_INDEX] is PackedInt32Array) or not (arr[Mesh.ARRAY_NORMAL] is PackedVector3Array):
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var bpv := bo.size() / maxi(v.size(), 1)
			if bpv == 0:
				continue
			var ayakta := PackedByteArray()
			ayakta.resize(v.size())
			for k in v.size():
				var h := 0.0
				for j in bpv:
					if ayak_b.has(bo[k * bpv + j]):
						h += we[k * bpv + j]
				ayakta[k] = 1 if h >= PABUC_AGIRLIK else 0
			var eski_yeni := {}
			var nv := PackedVector3Array()
			var nn := PackedVector3Array()
			var nuv := PackedVector2Array()
			var nbo := PackedInt32Array()
			var nwe := PackedFloat32Array()
			var nix := PackedInt32Array()
			var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] is PackedVector2Array else PackedVector2Array()
			for t in ix.size() / 3:
				if ayakta[ix[t * 3]] == 0 or ayakta[ix[t * 3 + 1]] == 0 or ayakta[ix[t * 3 + 2]] == 0:
					continue
				for j in 3:
					var k := ix[t * 3 + j]
					if not eski_yeni.has(k):
						eski_yeni[k] = nv.size()
						nv.append(v[k] + nr[k] * PABUC_KAT)
						nn.append(nr[k])
						nuv.append(uv[k] if k < uv.size() else Vector2.ZERO)
						for q in bpv:
							nbo.append(bo[k * bpv + q])
							nwe.append(we[k * bpv + q])
					nix.append(eski_yeni[k])
			if nix.is_empty():
				continue
			var na: Array = []
			na.resize(Mesh.ARRAY_MAX)
			na[Mesh.ARRAY_VERTEX] = nv
			na[Mesh.ARRAY_NORMAL] = nn
			na[Mesh.ARRAY_TEX_UV] = nuv
			na[Mesh.ARRAY_BONES] = nbo
			na[Mesh.ARRAY_WEIGHTS] = nwe
			na[Mesh.ARRAY_INDEX] = nix
			var bicim := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if bpv == 8 else 0
			yeni.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na, [], {}, bicim)
			var sm := ShaderMaterial.new()
			sm.shader = sh
			var src := mi.get_active_material(si)
			if src is BaseMaterial3D and (src as BaseMaterial3D).albedo_texture != null:
				sm.set_shader_parameter("doku", (src as BaseMaterial3D).albedo_texture)
			sm.set_shader_parameter("renk", renk)
			yeni.surface_set_material(yeni.get_surface_count() - 1, sm)
		if yeni.get_surface_count() == 0:
			continue
		var p := MeshInstance3D.new()
		p.name = "Pabuc"
		p.set_meta("pabuc", true)
		p.mesh = yeni
		p.skin = mi.skin
		p.layers = mi.layers
		mi.get_parent().add_child(p)
		p.transform = mi.transform
		p.skeleton = p.get_path_to(mi.get_node(mi.skeleton))
		_pabuc.append(p)


func pabuc_cikar() -> void:
	for p in _pabuc:
		if is_instance_valid(p):
			p.queue_free()
	_pabuc.clear()


## Person.reach_to ağırlığı bu kol için (0: uzanmıyor)
func _uzanma(yan: String) -> float:
	var w = kisi.get("_uzan_w")
	if w == null or float(w) <= 0.0:
		return 0.0
	return float(w) if bool(kisi.get("_uzan_sol")) == (yan == "l") else 0.0


## 0.99.140 ÇATI ALTI (17e: hocanın değnekli eli, şehzadenin kitaplı eli bembeyaz): karakter malzemesi gölge almaz (şapka
## gölgesi yüzü karartmasın), bu yüzden köşkün çatısı altında da tam güneş görüyordu; güneşe dönük avuç beyaza patlıyordu.
## Sahne çatılı iç mekânları kaydeder (cati_ekle); kişi oradayken ağları CATI_KATMAN'a geçer ve güneş o katmanı aydınlatmaz
## (lambalar ve ortam ışığı aydınlatır); dışarı çıkınca geri döner.
const CATI_KATMAN := 1 << 16
static var _cati: Array = []          # [WeakRef sahip, AABB dünya]
var _catida := false

static func cati_ekle(sahip: Node, kutu: AABB, gunes: DirectionalLight3D) -> void:
	_cati.append([weakref(sahip), kutu])
	if gunes:
		gunes.light_cull_mask &= ~CATI_KATMAN


func _cati_kontrol() -> void:
	if _cati.is_empty() and not _catida:
		return
	_cati = _cati.filter(func(c): return (c[0] as WeakRef).get_ref() != null)
	var p := kisi.global_position + Vector3.UP
	var ic := false
	for c in _cati:
		if (c[1] as AABB).has_point(p):
			ic = true
			break
	if not ic and not _catida:
		return
	if ic != _catida:
		print("GDERICATI %s ic=%s" % [ad, str(ic)])
	_catida = ic
	for g in kisi.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if ic:
			if gi.layers == 1:
				gi.layers = CATI_KATMAN
				gi.set_meta("cati", true)
		elif gi.has_meta("cati"):
			gi.layers = 1
			gi.remove_meta("cati")


## 0.99.140 SARKIK KOL (sahibi, 17e: "kollar açık A-pozu"; Radu ve Vlad'ın boşta duruşu, Vlad'ın yürüyüşü): bazı modellerin
## kendi boşta/yürüme animasyonunda (Tripo iskeleti) üst kol gövdeden 25-35° yana açık; bebek aktarımında da iri bebeğin
## dinlenme açıklığı kalabiliyor. Boşta ayakta/yürürken (iş, el hareketi, eşya, IK yok) üst kolun gövde düzlemindeki
## yana açıklığı KOL_SARK_EN'i aşarsa omuzdan o kadar gövdeye döndürülür (öne-arkaya salınım korunur).
const KOL_SARK_EN := 0.18          # ≈10° (0.99.140: 0,24 Vlad'ı ve Radu'yu A-pozuna yakın bırakıyordu; 0,15 altı uzun giysilide denendi, el kaftana girmiyor)

func _kol_sark(katman1: bool) -> void:
	if not _sark_eski:
		_kol_sark3(katman1)
		return
	# Gövde tepkisi (eğilme, baş sallama) kolları tutmaz: Halil eğilirken kolları yana açılıyordu (17e 04, 19)
	if rig.lock - rig.emote_govde > 0 or rig.activity != "" or rig.tuck_l or rig._held_read or _o44_sark0:
		return
	var skel_inv := skel.global_transform.affine_inverse()
	var down := -(skel_inv.basis * rig.body.global_basis.y).normalized()
	var fwd := (skel_inv.basis * rig.body.global_basis.z).normalized()
	var hip: Vector3 = skel.get_bone_global_pose(_hip_i).origin
	for z: Dictionary in _zincir:
		# Katman 1'de IK yok: ik_bu son katman 2 yazımından kalmış olabilir (Vlad yontmadan kalkınca kolları açık kalıyordu)
		if z["tur"] != "kol" or rig._holding[0 if z["yan"] == "l" else 1] or (not katman1 and z.get("ik_bu", false)):
			continue
		# 0.99.144: konuşma jestinde kol bilerek açık (Rig.JEST_MODEL): sarkıtma jest ağırlığı kadar gevşer (17 Nihat'ın jest
		# yapan kolu 17-28° içe çekiliyor, dirseği gövdeye giriyordu). Katman 1'de bebek jesti aktarılmaz.
		var jw := 0.0 if katman1 else rig.jest_agirlik(z["yan"])
		if jw >= 1.0:
			continue
		var ua: int = z["kem"][0]
		var gp := skel.get_bone_global_pose(ua)
		# Omuz → bilek çizgisi (yalnız üst kol değil: Vlad'ta üst kol sarkık, ön kol dışa açıktı)
		var d := skel.get_bone_global_pose(z["kem"][2]).origin - gp.origin
		var dp := d - fwd * d.dot(fwd)
		if dp.length() < 0.001:
			continue
		dp = dp.normalized()
		var dis := gp.origin - hip
		dis -= fwd * dis.dot(fwd) + down * dis.dot(down)
		if dis.length() < 0.001 or dp.dot(dis.normalized()) <= 0.0:
			continue                  # kol gövdeye doğru ya da önde/arkada: dokunma
		var a := dp.angle_to(down)
		if a <= KOL_SARK_EN:
			continue
		var eks := dp.cross(down)
		if eks.length() < 0.0001:
			continue
		var q := Quaternion(eks.normalized(), (a - KOL_SARK_EN) * (1.0 - jw))
		var yeni := q * gp.basis.orthonormalized().get_rotation_quaternion()
		var par := skel.get_bone_parent(ua)
		var pq := skel.get_bone_global_pose(par).basis.orthonormalized().get_rotation_quaternion() if par >= 0 else Quaternion.IDENTITY
		skel.set_bone_pose_rotation(ua, (pq.inverse() * yeni).normalized())


## W19 FX-B KOL SALINIMI (alan B; kusurlar.md: yürüyen/koşan kişide kollar A-pozunda, "penguen", salınımsız ya da tek karede
## savruluyor). Ölçü (fx/B olc/once_*.csv, kol_dinamik 1,25 ve 3,5 m/sn, altı model): Tripo walk klibinde üst kol öne-arka
## yalnız -18..+10° (geriye kayık), dirsek 5-26° (düz, "robot"); run klibinde kol 55-62° yana açılıyor, öne-arka 100°, dirsek
## sarkıtmanın (1) adımıyla 1/30 sn'de 99 -> 29 -> 62°; katman 2'de bebeğin kol salınımı (Rig, sin(_walk_phase)) klibin
## bacaklarından bağımsız evrede, dirseği düz. Yeni yol (iki katmanda, bacaklar son hallerindeyken, _kol_sark'tan önce): serbest
## kol (eşyasız, IK'sız; iş, tepki kilidi, kalkan, fener, koltuk altı yok) omuzdan sarkaç gibi KARŞI bacakla salınır. Evre klibin
## oynatma yerinden (_olc_anim "@faz_<klip>": uyluk farkının baskın harmoniği, Tripo walk/run döngüsünde h=2; klip değişince
## evre sürekli, fark SALLA_EVRE_T'de söner), genlik hızla; dirsek yürürken ~20-30°, koşarken ~65-90° (öne giden kolda
## daha bükük), el koşuda göğüs hizasının altında. Hedef bebek gövdesinin eksenlerinde (katman 2 aktarımıyla aynı:
## qi * r * _qbs * d) kurulur, köprücüğün ATASININ (göğüs) dinlenmeden dönüşüyle taşınır (klibin köprücüğü walk'ta kolu
## 10-13° geri çekiyordu); el kemiğinin yereli değişmez (burulma dağıtımı aynı). Ağırlık yürüyüş/koşu
## başında SALLA_GIRIS'te açılır, durunca SALLA_CIKIS'te söner; kol başına engel (IK, kalkan...) SALLA_KOL_T'de, eldeki eşya
## (tutuş) hemen. GDERI_FXB0=1: eski davranış (salınım yok, sarkıtma ve klip ölçüsü eskisi gibi)
static var _fxb := not OS.has_environment("GDERI_FXB0")
## Ön kolun koronal izdüşüm oranı (izdüşüm / boy) bu aralıkta: sarkıtmanın (1) ve bilek düzeltmesi 0 -> tam (_kol_sark3)
const FXB_IZD := Vector2(0.35, 0.7)
## G38 KALKIK ÖN KOL (kök, "tepki başında bilek dönmesi"): sarkıtmanın dirsek ve bilek düzeltmesi ön kolu koronal düzlemde üst kola
## koşut yapar; kapısı (kol_g) yalnız omuz-bilek çizgisine bakıyordu. Klip dirseği büküp ön kolu kaldırınca (agree) çizgi hâlâ aşağı,
## ön kolun koronal açısı ise 90°'yi geçip dönüyor: düzeltme ön kolu her karede başka yana çeviriyordu. Ölçü (tests/_k38/el_tepki,
## 30 fps, nihat2 "nod"): el ön kola göre 31,6°/kare, dünyada 39,6° (ham klip 12 / 16°; sarkıtma kapalıyken 13). Düzeltme sarkan
## kolun: dirseğin gerçek (3B) bükümü bu aralıkta söner (derece; boşta 20-45°). GDERI_KALKIK0=1: eskisi
const KALKIK_DIRSEK := Vector2(50.0, 80.0)
static var _kalkik := not OS.has_environment("GDERI_KALKIK0")
## G38: düzeltmenin (ön kol r1, bilek rw) kendi dönüş hızı (rad/sn; 30 fps'te 4°/kare): düzeltme klibin hareketine kendinden hız
## katmaz. Boştaki düzeltme yavaş değişir (< 1°/kare), dokunulmaz. Kol 0,4 sn işlenmediyse (tepki kilidi, eşya) doğrudan hedef
const DUZ_DON_HIZ := deg_to_rad(120.0)
var _duz_iz := {}


func _duz_sinir(ad_k: String, q: Quaternion, dt: float, kare: int) -> Quaternion:
	if not _kalkik:
		return q
	var e: Array = _duz_iz.get(ad_k, [])
	if not e.is_empty() and kare - int(e[1]) <= 12:
		var o: Quaternion = e[0]
		var d := o.angle_to(q)
		var en := DUZ_DON_HIZ * dt      # dt: son işlemeden bu yana geçen süre
		if d > en and d > 1e-5:
			q = o.slerp(q, en / d)
	_duz_iz[ad_k] = [q, kare]
	return q


## Hız sınırlı düzeltmenin (r1 ön kol, rw bilek) o koldaki kalanı: ağırlık 0,2 sn'de sıfıra iniyor, sınırlayıcı ise düzeltmeyi
## DUZ_DON_HIZ ile söndürüyor; döngü yalnız ağırlığa bakıp çıkınca kalan (nihat2 bilek 14,5°, fatih sol el 12°) yürüyüşten konuşmaya
## ya da kilide geçişin son karesinde bir anda bırakılıyordu. Kalan sönene dek kol işlenir. GDERI_DUZKALAN0=1: eskisi
static var _duzkalan0 := OS.has_environment("GDERI_DUZKALAN0")

func _duz_kalan(kb: Array, kare: int) -> bool:
	if _duzkalan0 or not _kalkik:
		return false
	for k in 2:
		var e: Array = _duz_iz.get(kb[6 + k], [])
		if not e.is_empty() and kare - int(e[1]) <= 12 and 1.0 - absf((e[0] as Quaternion).w) > 1e-6:
			return true
	return false


## Rad/sn: salınan kolda taban bulunmayınca yumuşatılmış tabanın inişi
const SALLA_TABAN_INIS := 0.5
## W20 FX-F KOŞU KOLU YANA AÇIK (alan F; koşuda abd 33-39°: kol_dinamik k0 asker_yeniceri L4..37 R6..38, nihat2 5..33, hikmet R 31):
## geçici iz (kaldırıldı; fx2/F olc/k0.log): öne salınan kolda el gövdenin önünde (aynı derinlikte gövde yok: taban -INF), kolun koronal açısı
## -30° (ön kol öne-içe), ama uyluk yanındaki evrenin tabanı (+8°) yumuşak alt sınır olarak SALLA_TABAN_INIS (0,5 rad/sn) ile
## sönüyordu: kol her öne salınışta 27-37° dışa itiliyordu (asker 87, nihat2 82 karede > 10°; taban varken itme en çok 13,7°).
## Gövde yokken (taban -INF) alt sınır SALLA_TABAN_BOS ile söner (taban 0,06 sn'de bir tazelenir: bayat -INF en çok 4 kare).
## Çıkış (koşudan duruşa: Giustiniani "dirsek 2 karede bükükten sarkığa"; k0 dur2 sol dirsek 74 -> 37° 0,17 sn'de): salınım
## sönerken koşu/yürüyüş karışımı (_sl_k) donar (dirsek koşu bükümünde kalır, yalnız ağırlık söner) ve ağırlık SALLA_CIKIS_F'de
## söner. GDERI_FXF0=1: eskisi
const SALLA_TABAN_BOS := 4.0
const SALLA_CIKIS_F := 0.55
const SALLA_GIRIS := 0.4
const SALLA_CIKIS := 0.3
const SALLA_KOS_T := 0.25
const SALLA_KOL_T := 0.15
const SALLA_EVRE_T := 0.2
## Rad: kolun öne en çok gidişi karşı uyluğun en önde oluşundan bu kadar sonra (adım döngüsünün ~%4'ü)
const SALLA_GECIK := 0.25
## G43: yürüyüş ve koşu kol salınımının insan ölçüsü; GDERI_SALLA430=1 eskisi
static var _salla43_0 := OS.has_environment("GDERI_SALLA430")
## G43 GÖĞÜS KOLLA DÖNER (GOZ_SALLA43 md. 2): yürürken ve koşarken omuzlar kalçaya ters, öne giden kolla birlikte döner (rad; yürüyüş,
## koşu). Klibin kendi dönmesi ölçülür (omuz çizgisi, yürüyen ortalamasına göre), hedefe eksik kalan bel ve omurgaya paylaşılır; boyun
## ters döner, baş baktığı yönü korur. GDERI_GOGUSDON0=1: eskisi
static var GOGUS_DON := not OS.has_environment("GDERI_GOGUSDON0")
const GOGUS_ACI := Vector2(0.09, 0.16)
const GOGUS_PAY := {"Waist": 0.3, "Spine01": 0.35, "Spine02": 0.35}
var _gd_i := PackedInt32Array()
var _gd_ort := INF
var _gd_yaz := {}        # kemik -> [yazılan, klipteki] (anahtarsız kemikte önceki düzeltme üstünde durmasın)
## G43 KOŞU ELİ (GOZ_SALLA43 md. 1): koşarken el düz ve parmaklar bitişikti ("karate"). Gevşek yarım yumruk (rahat kıvrımın KOS_KAT
## katı; _fxd_parmak), bilek adımla BILEK_SAL (rad; yürüyüş, koşu) oynar. GDERI_KOSUEL0=1: eskisi
static var KOSU_EL := not OS.has_environment("GDERI_KOSUEL0")
const KOS_KAT := 2.5
const BILEK_SAL := Vector2(0.06, 0.12)
var _sl_w := 0.0
var _sl_k := 0.0
var _sl_psi := 0.0
var _sl_ofs := 0.0
var _sl_klip := ""
var _sl_kare := -1
var _sl_dt := 0.0
## Kol başına (yan harfi) salınan kolun yumuşatılmış gövde tabanı (rad; _kol_sark3)
var _sl_taban := {}

var _sl_ca44 := "?"
var _sl_f44 = null
var _sl_h44 := 1.0

func _kol_salla(katman1: bool, bacak_w := 1.0) -> void:
	if not _fxb:
		return
	var kare := _kare_no()
	var dt := clampf(float(kare - _sl_kare) * get_process_delta_time(), 0.0, 0.25) if _sl_kare >= 0 else 0.0
	_sl_kare = kare
	# Karışımın tabanı için çağrıldıysa aynı karede katman 2 çağrısı da var: kol engelinin süresini o ilerletir
	_sl_dt += dt
	var kol_dt := 0.0 if katman1 and _w2k > 0.0 else _sl_dt
	_sl_dt -= kol_dt
	var ca := ap.current_animation
	if ca != _sl_ca44:
		_sl_ca44 = ca      # HIZ 44: klip başına bir kez aranır
		_sl_f44 = _hip_ort.get("@faz_" + ca, null)
		_sl_h44 = float(_hip_ort.get("@fazh_" + ca, 1))
	var f0 = _sl_f44
	if f0 != null and ap.current_animation_length > 0.0:
		var teta := TAU * _sl_h44 * ap.current_animation_position / ap.current_animation_length - float(f0)
		if ca != _sl_klip:
			# Klip değişti (walk <-> run, yeniden başlama): evre sürekli, aradaki fark söner
			_sl_ofs = wrapf(_sl_psi - teta, -PI, PI) if _sl_w > 0.0 else 0.0
			_sl_klip = ca
		_sl_ofs *= exp(-dt / SALLA_EVRE_T)
		_sl_psi = teta + _sl_ofs
	var acik := (_anim == "walk" or _anim == "run") and not _kos_dur and f0 != null \
			and (rig.activity == "" or (rig.activity in KOSU_POZ_KOL and _kosu_pozu())) \
			and not rig._held_read and rig.lock - rig.emote_govde <= 0 and rig.shield_up <= 0      # W20 FX-F onarım: koşu pozu
	var hw := 1.0 if acik else 0.0
	_sl_w = move_toward(_sl_w, hw, dt / (SALLA_GIRIS if hw > _sl_w else (SALLA_CIKIS_F if _fxf else SALLA_CIKIS)))
	if not _fxf or hw > 0.0 or _sl_w <= 0.0:      # W20 FX-F: sönerken koşu bükümü donar
		_sl_k = move_toward(_sl_k, 1.0 if _anim == "run" else 0.0, dt / SALLA_KOS_T)
	var gw := smoothstep(0.0, 1.0, _sl_w) * clampf(bacak_w, 0.0, 1.0)
	var vh := _v34 if _ayak34 else rig.speed
	var k := smoothstep(0.0, 1.0, _sl_k)
	var qi := _qbs.inverse()
	if katman1 and GOGUS_DON:
		_gogus_don(gw, k, dt)
	for z: Dictionary in _zincir:
		if z["tur"] != "kol":
			continue
		var yi := 0 if z["yan"] == "l" else 1
		# W20 FX-F onarım: basamağı kavrayan el de tutan sayılır (salınım o kolda hemen 0). Merdivene koşudan (KOSU_POZ_KOL
		# salınımı açık) tırmanmaya geçişte kol salınımı SALLA_KOL_T boyunca kavramanın üstüne yazılıyor, el basamaktan
		# kayıyordu: oyun içi sonra2/s26g KAVRAMAAUDIT esya=basamak yeniçeri el=l avuc 1,2 uc 1,7 cm (KVDBG hp 1,77 cm)
		var tut: bool = rig._holding[yi] or (not katman1 and (z.get("ik_bu", false) or z.get("tutun", false)))
		var engel: bool = tut or (not katman1 and z.get("ik_var", false)) or (yi == 0 and (rig.tuck_l or rig.arm_shield != null)) \
				or (yi == 1 and (rig.beam_arm or rig._held != null))
		var wa := 0.0 if tut else move_toward(float(z.get("sl_a", 0.0)), 0.0 if engel else 1.0, kol_dt / SALLA_KOL_T)
		z["sl_a"] = wa
		var jw := 0.0 if katman1 else minf(rig.jest_agirlik(z["yan"]), 1.0) * clampf(_w2, 0.0, 1.0)
		var w := gw * smoothstep(0.0, 1.0, wa) * (1.0 - jw)
		z["sl_w"] = w
		if w <= 0.0:
			continue
		var kem: Array = z["kem"]
		var d: Array = z["d"]
		# +1: bu kol önde (modelin sol kolu sağ uyluk öndeyken öne)
		var dk := cos(_sl_psi - SALLA_GECIK) * (1.0 if int(kem[0]) == int(_b["L_Upperarm"]) else -1.0)
		# Yürüyüş ortası öne (+0,06): oyun içi yandan şeritte (fx/B oyun/s13 biz_erkek4 1,1 m/sn) öne salınımın ucunda kol dikeyde
		# kalıyordu (kol_dinamik gövdeye göre -26..+2°), el kalçanın önüne geçmiyordu; insan yürüyüşünde öne ~+8-10°, geriye
		# ~-20-25°, dirsek önde ~35-45°, arkada ~15-20°
		var gen := lerpf(clampf(0.06 + 0.17 * vh, 0.10, 0.36), clampf(0.30 + 0.06 * vh, 0.38, 0.55) if _salla43_0 else clampf(0.36 + 0.07 * vh, 0.44, 0.64), k)
		var fi := lerpf(0.06, -0.08, k) + gen * dk
		var ep := lerpf(0.36 + 0.06 * clampf(vh, 0.0, 2.5) + 0.18 * dk, 1.35 + 0.20 * dk, k)
		if not _salla43_0:
			# G43: iki kol da hep öndeydi (yürürken üst kol +20/-13°, önde ön kol 54°; koşarken geri kolun dirseği gövdeyi
			# geçmiyordu). İnsan ölçüsü: yürürken öne 9-12°, geriye 20-25°, dirsek arkada ~10°, önde ~25-30°; koşarken
			# öne ~20°, geriye ~50°, dirsek arkada ~95-100°, önde ~80°. dk: +1 kol önde
			fi = lerpf(-0.10, -0.28, k) + gen * dk
			ep = lerpf(0.30 + 0.04 * clampf(vh, 0.0, 2.5) + 0.16 * dk, 1.58 - 0.12 * dk, k)
		var al := lerpf(0.06, 0.12, k)
		var be := lerpf(0.20, 0.15, k)
		# Bebek gövdesinde: +Z ön, kolun yanı x işaretiyle (l: -x); +x dönüşü kolu geriye, dirseği arkaya büker
		var sx := -1.0 if yi == 0 else 1.0
		var ra := Quaternion(Vector3.RIGHT, -fi) * Quaternion(Vector3.BACK, sx * al) * Quaternion(Vector3.UP, -sx * be)
		var re := ra * Quaternion(Vector3.RIGHT, -ep)
		var par := skel.get_bone_parent(kem[0])
		var pq := skel.get_bone_global_pose(par).basis.orthonormalized().get_rotation_quaternion() if par >= 0 else Quaternion.IDENTITY
		# Göğüs çerçevesi (köprücüğün ebeveyni; dinlenmeden dönüşü): gövdenin eğilip burulmasıyla taşınır. Köprücüğün kendi
		# dönüşü alınmaz: walk klibinde köprücük kolu dinlenmeden 10-13° geriye, run'da 1-20° arası çekiyordu (fx/B olc iz ölçüsü)
		var gp := skel.get_bone_parent(par) if par >= 0 else -1
		var cq := Quaternion.IDENTITY
		if gp >= 0:
			cq = skel.get_bone_global_pose(gp).basis.orthonormalized().get_rotation_quaternion() \
				* Quaternion((_grest[gp] as Transform3D).basis.orthonormalized()).inverse()
		elif par >= 0:
			cq = pq * (z["par_q"] as Quaternion).inverse()
		var t0 := (cq * (qi * ra * _qbs) * (d[0] as Quaternion)).normalized()
		var t1 := (cq * (qi * re * _qbs) * (d[1] as Quaternion)).normalized()
		var g0 := skel.get_bone_global_pose(kem[0]).basis.orthonormalized().get_rotation_quaternion()
		var g1 := skel.get_bone_global_pose(kem[1]).basis.orthonormalized().get_rotation_quaternion()
		var n0 := g0.slerp(t0, w)
		var n1 := g1.slerp(t1, w)
		if not katman1 and _w2k < 1.0 and (_w2 <= 0.0 or not _fxd0):
			# Karışımın tabanı ön kolun burulmasını ele taşımış (_burulma_k1); ön kol yeniden burulunca el o açı kadar fazla dönüyor,
			# geçişin başında ve sonunda ön kol tek karede 29-42° atlıyordu (koşan Fatih, Hikmet)
			n1 = n1.slerp(_onkol_salinim(z, n0, n1), 1.0 - smoothstep(0.0, 1.0, _w2k))
		skel.set_bone_pose_rotation(kem[0], (pq.inverse() * n0).normalized())
		skel.set_bone_pose_rotation(kem[1], (n0.inverse() * n1).normalized())
		if KOSU_EL and katman1:      # geçişte karışımın tabanı içerir, wk ile söner
			# Bilek kolun gerisinden gelir: öne giderken geri kalır, geriye giderken öne sarkar
			var bs := sin(_sl_psi - SALLA_GECIK - 0.5) * (1.0 if int(kem[0]) == int(_b["L_Upperarm"]) else -1.0)
			var ekn := (n1.inverse() * (cq * (qi * Vector3.RIGHT))).normalized()
			_gd_dondur(kem[2], Quaternion(ekn, bs * lerpf(BILEK_SAL.x, BILEK_SAL.y, k) * w))


## Kemiğin ebeveyn uzayında (soldan) döndürülmesi; klip bu karede yazmadıysa önceki düzeltme geri alınır
func _gd_dondur(i: int, q: Quaternion) -> void:
	var y0 := skel.get_bone_pose_rotation(i)
	var e: Array = _gd_yaz.get(i, [])
	if not e.is_empty() and absf(y0.dot(e[0])) > 0.9999995:
		y0 = e[1]
	var y1 := (q * y0).normalized()
	_gd_yaz[i] = [y1, y0]
	skel.set_bone_pose_rotation(i, y1)


func _gogus_don(gw: float, k: float, dt: float) -> void:
	if gw <= 0.0:
		_gd_ort = INF
		if not _gd_yaz.is_empty():
			for i: int in _gd_yaz:      # sönünce anahtarsız kemikte iz kalmasın
				var e: Array = _gd_yaz[i]
				if absf(skel.get_bone_pose_rotation(i).dot(e[0])) > 0.9999995:
					skel.set_bone_pose_rotation(i, e[1])
			_gd_yaz.clear()
		return
	if _gd_i.is_empty():
		for nm: String in GOGUS_PAY:
			_gd_i.append(skel.find_bone(nm))
		_gd_i.append(skel.find_bone("NeckTwist01"))
	if _gd_i.has(-1):
		return
	for i in _gd_i:      # ölçü klibin pozundan
		var e: Array = _gd_yaz.get(i, [])
		if not e.is_empty() and absf(skel.get_bone_pose_rotation(i).dot(e[0])) > 0.9999995:
			skel.set_bone_pose_rotation(i, e[1])
		_gd_yaz.erase(i)
	# Omuz çizgisinin gövdeye göre dönmesi (+: modelin sol omzu önde)
	var o := _qbs * (skel.get_bone_global_pose(int(_b["L_Upperarm"])).origin - skel.get_bone_global_pose(int(_b["R_Upperarm"])).origin)
	var sol := 1.0 if o.x > 0.0 else -1.0
	var a := atan2(o.z, absf(o.x))
	_gd_ort = a if _gd_ort == INF else lerpf(_gd_ort, a, 1.0 - exp(-dt / 0.8))
	var h := cos(_sl_psi - SALLA_GECIK) * lerpf(GOGUS_ACI.x, GOGUS_ACI.y, k)
	var f := (h - (a - _gd_ort)) * gw
	# Bebek gövdesinde +y dönüşü +x'i geriye götürür: sol omuz +x'teyse öne gitmesi -y
	var ek := (_qbs.inverse() * Vector3.UP).normalized()
	var n := 0
	for nm: String in GOGUS_PAY:
		var pq := Quaternion(skel.get_bone_global_pose(skel.get_bone_parent(_gd_i[n])).basis.orthonormalized())
		_gd_dondur(_gd_i[n], Quaternion((pq.inverse() * ek).normalized(), -sol * f * float(GOGUS_PAY[nm])))
		n += 1
	var bq := Quaternion(skel.get_bone_global_pose(skel.get_bone_parent(_gd_i[3])).basis.orthonormalized())
	_gd_dondur(_gd_i[3], Quaternion((bq.inverse() * ek).normalized(), sol * f))


## W19E SARKIK KOL (plan adım 7; w18 A _kol_sark3 + AV tabanı). Sahibi: "tüm karakterlerde el kol hareketleri bozuk".
## Ölçü (HEAD, el_kam katman 1, 10 model, 30 fps): omuz->bilek açısı 120 karenin 86-120'sinde 10,3°'de çivili (p99 = maks =
## KOL_SARK_EN: klibin yana salınımı düz çizgi), el bacaktan 9-19 cm açık (A-pozu: _omuz_genislet omzu EN kadar dışa
## ötelerken kalça ve bacak genişlemiyor), ön kol dışa açık, el "C"; Fatih'in sağ eli kaftanın içinde (AV_ICINDE maks %62),
## asker R %30, osm_ulema R %38. Yeni yol: (1) ön kol üst kola koşut (koronal düzlemde, SARK_F_PAY içinde yumuşak),
## (2) bilek el çerçevesinde ve koronal düzlemde BILEK_HEDEF ± BILEK_PAY (katman 1 ve 2), (3) TABAN: el, parmak ve bilek
## ucu köşeleri (kemik yerelinde ORNEK_VOX seyreltilmiş) POZDAKİ kalça/bacak/etek yüzünün TABAN_PAY dışında
## (_sark_taban_aci; gövde DERİ GRUBU başına grubun karışık dinlenme çerçevesinde önceden genleşmiş alanda okunur: yürürken
## salınan uyluk ve kaftan eteği de doğru yerde; örnekler kolun varacağı yerde, son düzeltmeyle döndürülüp okunur); kolun
## yeri DAYANAK'ın (tabanın tepesini tutar, yavaş iner; yürürken tepeye hemen çıkar, DAYANAK_TUT inmez) SARK_ORT üstü,
## klibin yana salınımı kendi ortalamasına göre üstte SARK_SAL (yürürken YURU_SAL kazançla); taban sert alt sınır, model
## tavan (KOL_TAVAN: orta ve taban en çok bu + TAVAN_YUM, son açı en çok bu + SARK_SAL; tavan tabanı kırpınca el bilekten
## dışa) üst sınır; uygulanan düzeltme kare başı DUZ_HIZ + klibin kendi hızıyla sınırlı (titreme ve sıçrama yok). El
## gövdenin önünde/arkasındaysa (aynı derinlikte yüz yok, dayanak yok) w18 A'nın model başına tavanı. Kilit
## (emote), katman 2 kıpırdanması ve KOL_SERBEST klipleri başlarken hedef hemen 0 (uygulanan düzeltme DUZ_HIZ ile söner),
## bitince SARK_RAMPA'da açılır; iş, okuma ve koltuk altında (w17 yolları) eskisi gibi hemen kapanır. Kalkık kola (emote,
## jest), öne/arkaya yatay uzanan kola ve katman 2'de IK hedefi olan kola (uzanma, eşya, gösterme, dizgin) dokunmaz.
## Geri dönüş: GDERI_SARK30=1 eski _kol_sark; GDERI_SARKTABAN0=1 tabansız (w18 A tavanı); GDERI_SARKRAMPA0=1 rampasız;
## GDERI_BILEKDUZ0=1 bilek düzeltmesiz; GDERI_BILEKK20=1 katman 2'de bilek düzeltmesiz; GDERI_SARKHIZ0=1 düzeltme hız
## sınırı yok; GDERI_SARKTAVAN0=1 tavansız; GDERI_SARK0=1 sarkıtma yok.
static var _sark_eski := OS.has_environment("GDERI_SARK30")
## W19 FX-A: AYAKTA KOL ÖNDE (sagital). Ölçü (tests/_fxa/kol_olc, 6 model, katman 1 boşta): sarkıtmadan sonra kol omuz->bilek
## fatih 13/13°, nihat2 R 16,6°, hikmet R 13,3° (A pozu); FXA_IZ izi: tabanı bağlayan örnek nihat2 R'de bilek ucunun kalça
## merkezinin 6-7 cm ARKASINDA ceketin arka/yan açılımı, fatih R'de parmak ucunun kaftan eteğinin yan açılımı. Tripo boşta
## klibinde sağ kol kalçanın arkasında sarkıyor (bilek kalça merkezinin nihat2 -3,6, riza -3,1, kadin2 -1,6 cm önünde; sol
## kollar +0,5..+5). _kol_sark3 yalnız koronal döndürüyordu: eteğe/ceket arkasına değen kolu ancak dışa açabiliyordu. Yeni:
## ayakta kol omuz çevresinde (yan eksen) öne döner, bileğin yürüyen ortalaması kalça merkezinin KOL_ON_HEDEF önüne (yalnız
## öne; en çok KOL_ON_EN), KOL_ON_HIZ ile; taban (_sark_taban_aci) kolun öne alınmış yerinde okunur, kol tabana göre içe
## iner. Klibin ileri-geri salınımı (ortalamaya göre) korunur. Yürürken (yürüyüş ağırlığı) ve jest/tepki/eşyada söner.
## GDERI_FXA0=1: eskisi (sagital düzeltme yok)
static var _fxa0 := OS.has_environment("GDERI_FXA0")
## M: bileğin kalça merkezine göre öndeki hedef yeri (ortalama; insan duruşunda el uyluğun yanında, kalça çizgisinin önünde)
const KOL_ON_HEDEF := 0.05
## Rad (2,6°; elde ~2,4 cm): W19 FX-A ayakta kolun yavaş salınımının genliği ve dönemi (sn; sağ kol 0,82 katı)
const KOL_SAL_GEN := 0.045
const KOL_SAL_DONEM := 3.4
## M: W19 FX-A ayakta ön kol (yen) örneklerinin taban boşluğu (el ve bilek TABAN_PAY, parmak TABAN_PAY_PARMAK)
const TABAN_PAY_ONKOL := 0.01
## Rad (11,5°): en çok öne dönüş
const KOL_ON_EN := 0.2
## Rad/sn: öne dönüşün değişim hızı
const KOL_ON_HIZ := 0.35
## W20 FX-D DİRSEK: ayakta sarkan kolda dirsek hafif bükük (sagital, ön kol dirsek çevresinde öne). Tripo boşta klibinde ve
## bebeğin dinlenme pozunda dirsek düze yakın: kol omuzdan bileğe tek çubuk, el uyluğun YANINDA (taban kolu giysinin en geniş
## yerinde tutuyor: fatih/nihat2 "A pozu", konuşurken jest yapmayan kol "manken"). İnsan duruşunda dirsek 15-25° bükük, ön kol
## öne iner, el uyluğun önüne gelir (giysi önde daralır, taban kolu içe bırakır). Ön kolun sagital bükümü (üst kola göre)
## DIRSEK_HEDEF'in altındaysa eksik pay en çok DIRSEK_EN, DIRSEK_HIZ ile eklenir; r1'e katılır (ön kol, bilek, taban örnekleri
## ve hafif güncelleme onunla). Ağırlık gerek_f x (1 - yürüyüş): jestte, tepkide, yürürken söner. Yavaş salınım dirseğe de
## (DIRSEK_SAL x kol salınımı: kol öne giderken dirsek biraz daha bükülür; tek çubuk sallanması değil)
## Ölçü (kol_olc boşta, headless, GDERI_FXD0 -> bu; olc/ayar t0 -> t5): üst kol (uab) fatih R 12,7 -> 7,0°, nihat2 R
## 12,3 -> 8,6, hikmet R 10,2 -> 6,1; omuz->bilek (abd) fatih R 14,1 -> 8,2, nihat2 R 13,7 -> 9,9; dirsek 25-30 -> 33°;
## bilek kalçanın 4-6 -> 11-15 cm önünde; el giysi içinde %0 (önce %0), ön kol (yen) içinde aynı (±2). Ön kolu koronal
## içe büken deneme (t2: -0,15 rad) kolu düzeltmedi: taban üst kolu dışa itiyor (uab +3°), alınmadı
const DIRSEK_HEDEF := 0.6
const DIRSEK_EN := 0.32
const DIRSEK_HIZ := 0.6
const DIRSEK_SAL := 0.8
## W20 FX-D: öne dönüş hedefi ve sınırı (KOL_ON_HEDEF / KOL_ON_EN yerine). Önde giysi daralır (ceket/hırka eteği ve kaftan
## kalçanın yanında en geniş): taban kolu içe bırakır. 5 cm / 0,2 rad ile Nihat R tabanı 0,17-0,27 rad (kol 13-17°)
const KOL_ON_HEDEF_D := 0.1
const KOL_ON_EN_D := 0.3
## W20 FX-D ÖNE KAÇIŞ (onarım; A pozu kalıntısının GENEL kökü). Tripo boşta klibi leğeni sağa kaydırıyor (kontrapposto, bütün
## modellerde aynı klip): R omuzu kalça merkezine L'den 5-9 cm yakın (d_son yan: nihat2 R/L omuz 23,6/31,1 cm, hikmet 22,9/
## 29,9, fatih 22,3/25,0); gövde/giysi yarı genişliği bilek hizasında iki yanda ~27 cm. L kol dikey sarkınca giysiye değmiyor,
## R kolu taban (giysi) YANA açarak çözüyordu: omuz->bilek 8-11° dışa, dirsek düz, el eteğin dışında, kolla ceket arasında
## boşluk ("A pozu"; dirsek bükümü ve öne alma yetmedi: önde de ceket/kaftan geniş). İnsan bu duruşta kolu yana açmaz: dirsek
## bükülür, üst kol içe döner, el kalçanın/uyluğun ÖNÜNE gelir (orada gövde daralır). Kol başına integral denetçi: ayakta
## boşta son omuz->bilek koronal açısı KAC_ESIK'i aşınca kaçış payı (0..1) KAC_HIZ ile artar, KAC_BANT altına inince KAC_DUS
## ile azalır; pay üst kolu kendi ekseninde içe döndürür (KAC_IC), dirsek bükümüne (KAC_DIRSEK) ve öne almaya (KAC_ON) ekler.
## Ön kol kuralları (koşutluk, dirsek bükümü, bilek) üst kolun döndüğü çerçevede; taban kolun VARACAĞI yerde (dönüş dahil)
## okunur. Jestte/tepkide/yürürken ağırlıkla söner, pay kişi ve kol başına saklanır (durum silinse de)
const KAC_ESIK := 0.09
const KAC_BANT := 0.03
const KAC_HIZ := 1.2
const KAC_DUS := 0.25
const KAC_OLC := 0.05
const KAC_IC := 0.5
const KAC_DIRSEK := 0.35
const KAC_ON := 0.04
## Sn: kaçışta el gövdenin önüne çıkıp taban kalkınca (yakında gövde yok) dinlenme yerinin KAC_ESIK'e inme süresi
const KAC_INIS_T := 0.8
## Denetçi yürüyüş ağırlığı (dur[6]) bunun altına inince işler: duruştan ~0,35 sn sonra (0,1'de ~0,45). KAC_HIZ 0,6 ve 0,1 ile
## yürüyüşten duran nihat2'nin R kolu duruştan 1,3 sn sonra abd 2,8° (0,5 sn'de 9,7°): oyun şeritleri çoğu kez duruştan 1-1,5 sn
## sonra çekiliyor, 10a bos tam34'te el hâlâ uyluğun yanında (olc/kh0.txt -> kh1.txt)
const KAC_YW := 0.3
## Sn: kaçış işlerken (kac > 0) dinlenme yeri inen tabanı DINLENME_T (1 sn) yerine kac ile buna doğru izler. Doğuşta (kac 0,
## taban kolu 20° iter) ve duruşta kol 1 sn'lik zaman sabitiyle iniyordu: nihat2 R abd doğuştan 1,2 sn sonra 8,0-8,4°, 1,8 sn'de
## 2,5-3,0 (KAC_HIZ 1,2 ya da 2,0 fark etmiyor: olc/sp1, sp2); oyunda şeritler sahne başından 1,2-1,3 sn sonra (10a bos)
const KAC_DIN_T := 0.35
static var _kac0 := OS.has_environment("GDERI_FXDKAC0")
var _fxd_kac := {}
## W20 FX-D KAÇIŞ KATMANI (onarım 2): pay katman 1 (Tripo klibi) ve katman 2 (rig) için ayrı saklanır, uygulanan pay kolun
## katman 2 payıyla (_w2k) ikisinin karışımı; denetçi yalnız saf katmanda (_w2k <= KACK_SAF ya da >= 1 - KACK_SAF) o katmanın
## payını öğrenir. Bandın çok altında (a + c < KAC_ESIK - KAC_BANT - KAC_OLC) pay KAC_DUS2'ye dek hızlı azalır. Tek pay
## katman 1'de (idle) öğrenilip konuşmada (katman 2, rig dinlenme pozu: dirsek zaten bükük, kol zaten içte) ve look_around'da
## aynen uygulanıyordu: 12 D12_N_03 jest yapmayan L el kasık önünde avuç yukarı, ön kol yatay, sonra uyluğa düşüyor; stüdyo
## (kol_olc klip=look_around@0.5 konus=3) nihat2 L kac 0,40 -> 0,80, katman 2'de h 0,34, öne 25 cm, avuç yukarı 0,43 (olc2/
## kare_la1); R kolu look_around'da abd -5..-6° (içte) iken pay 0,25/sn'de sönüyordu (0,57 -> 0,46 / 0,5 sn)
const KAC_DUS2 := 1.2
const KACK_SAF := 0.05
static var _kackat0 := OS.has_environment("GDERI_FXDKACK0")
## W20 FX-D KOL ÖNE KATMANI (onarım 3): W19 FX-A öne dönüşü (ps, dur[14]) ve gelen bileğin ileri yeri ortalaması (onm, dur[15],
## SARK_ORT_T 1,5 sn) tek durumdu. Katman 1'de look_around'da gelen L bilek kalça hizasında (on -1,6 cm): ps tavanda (0,30).
## Konuşma başında katman 2'nin rig dinlenmesinde bilek zaten önde; onm 1,5 sn geriden geldiği için ph tavanda kalıyor, ps
## KOL_ON_HIZ'la ancak sonra iniyordu: jest yapmayan el kasık/uyluk önünde, ön kol öne, avuç yukarı (12 D12_N_03 on34 0,77 sn
## boyunca; stüdyo kare_la2 w2 1,00'de L ps 0,300, öne 24,7 cm, h 0,30, avuç yukarı 0,32). Şimdi katman 1 durumu dur[14]/[15]'te
## yalnız saf katman 1'de (_w2k <= KACK_SAF), katman 2 durumu _fxd_on2'de yalnız saf katman 2'de öğrenilir (ortalama ilk saf karede
## gelen yerden başlar); uygulanan öne dönüş ikisinin _w2k karışımı. DİRSEK bükümü (dur[16]) de aynı: katman 1'in eksik bükümü
## (en çok DIRSEK_EN + kaçış) DIRSEK_HIZ'la ~0,5 sn katman 2'ye taşınıyordu (stüdyo la4: L ön kol katman 2'de 0,7 sn öne-yukarı,
## öne 17,7 -> 10,6 cm). Saf katman 1'de katman 2 durumları (kaçış payı dahil) silinir: doğuşta katman 2'de öğrenilen pay (la5: L
## kac2 0,36, dirsek 0,18) konuşma başına taşınıyordu. GDERI_FXDONK0=1: tek durum (eski)
static var _onk0 := OS.has_environment("GDERI_FXDONK0")
var _fxd_fb2 := {}      # yan harfi -> katman 2 dirsek bükümü (rad)
var _fxd_on2 := {}      # yan harfi -> [katman 2 öne dönüşü (rad), katman 2 gelen bilek ileri ortalaması (m), son saf katman 2 karesi]


## W20 FX-A DURUŞ (çürütücü 2: 12 bos tam34 Nihat "penguen", iki dirsek 45-60° bükük, eller eteğin önünde; konuşurken jest yapmayan
## kol 12-16 cm önde, avuç yukarı "tepsi"). FX-D A pozunu (kol yana 8-11° açık) kolu ÖNE alıp dirseği bükerek kapatmıştı: dirsek
## hedefi 0,6 rad (34°), kaçış payı üstüne 0,35 rad'a dek, öne 10-14 cm; aynı pay katman 2'de rig dinlenmesine de ekleniyordu.
## Ayakta rahat insanda dirsek 20-30°, el uyluğun yanı-önünde, kol omuzdan neredeyse dikey. İkinci onarım (çürütücü 3: "siluet aynı,
## üst kol açık"): sağ kolun açıklığının kökü gövdenin devrikliğiydi (_govde_dengele), öne ve bükük durmasının kökü (i) dirsek düzeltmesinin
## yalnız bükmesi, (ii) öne hedefinin dirsek düzeltmesinden ÖNCEKİ bileği ölçmesi, (iii) el örneğinin giysiden 2,5 cm ayrık tutulması,
## (iv) kaçış payının ceketi kaftan gibi sayması. Şimdi dirsek iki yöne düzelir, hedef bileğin son yeri, etekli giysi (_dur_etek) ayrı.
## GDERI_FX3A0=1: eskisi
## W20 FX-E (3. tur): bütün değişikliklerin ana bayrağı (statik sıra: kullananlardan önce)
static var _fx3e := not OS.has_environment("GDERI_FX3E0")
static var _fx3a0 := OS.has_environment("GDERI_FX3A0")
static var DUR_DIRSEK := DIRSEK_HEDEF if _fx3a0 else 0.36
static var DUR_ON := KOL_ON_HEDEF_D if _fx3a0 else 0.05
static var DUR_KAC_ESIK := KAC_ESIK if _fx3a0 else 0.11
## Cekette/hırkada (_dur_etek 0) kaçış payının dirseğe ve üst kolun içe dönüşüne katkısı (rad, tam kaçışta)
const DUR_KAC_DIRSEK := 0.1
const DUR_KAC_IC_C := 0.15
## Bileğin omuz çizgisinden en çok öne yeri (m; iri göbeklide kalça kemiği omzun önünde), katman 1'de kolun geri dönebileceği pay
## (rad) ve dirseğin DÜZLEŞEBİLECEĞİ pay (rad): Tripo boşta klibi dirseği 40-50° bükük getirir, düzeltme yalnız büküyordu
const DUR_OMUZ_ON := 0.09
const DUR_GERI1 := 0.15
const DUR_DUZLES := 0.3
## Etekli giyside (_dur_etek 1: kaftan, cübbe) hedefler: kol yanda duramaz, bir ölçü önde ve bükük
## G38 ETEKLİ DURUŞ (43o Fatih boşta: dirsek 35-38°, eller kalçanın 15-19 cm önünde "uyurgezer"): kaftanın yan genişliği kolu en az
## 10-12° açar; kaçış payı kolu yine öne alıp bükerek kapatmaya çalışıyordu (KAC_DIRSEK 0,35 rad, DUR_KAC_ON 6 cm). Kaftanlı
## insanda kol kumaşa yaslanıp aşağı sarkar. Ölçü (_fxa/kol_olc boşta, eski -> yeni): fatih dirsek 38/35 -> 24/24°, öne 15/16 ->
## 6/10 cm, omuz-bilek 6/7 -> 11/13°; biz_kadin R 41 -> 23°, 20 -> 10 cm; minotto 34/32 -> 23/24°; theodoros, notaras, osm_ulema
## 24-31 -> 18-23°; el giysi içinde %0 (kesiş L 6 -> 0), ön kol içeride aynı ya da az. GDERI_ETEKDUR0=1: eskisi
static var _etekdur0 := OS.has_environment("GDERI_ETEKDUR0")
static var DUR_ETEK_ON := 0.07 if _etekdur0 else 0.05
static var DUR_ETEK_DIRSEK := 0.42 if _etekdur0 else 0.3
static var DUR_ETEK_KAC_DIRSEK := KAC_DIRSEK if _etekdur0 else 0.1
const DUR_KAC_IC := 0.3
## M: tam kaçışta (kaftan) kol ayrıca bu kadar öne (kaçış payının küpüyle: ceketlide söner)
static var DUR_KAC_ON := 0.06 if _etekdur0 else 0.02


## Katman 2'de (konuşma) jest yapmayan kol: öne dönüşün ortalaması dirsek bükümünden ÖNCEKİ bilekten okunur, büküm bileği 4-6 cm
## daha öne götürür; rig dinlenmesinin nefes salınımı da eklenince el kalçanın 11-19 cm önünde kalıyor, avuç yukarı görünüyordu
## (3 Rıza D3_R_13 tam34). Hedef bileğin son yeridir (_dur_fbon düşülür), gerekirse kol en çok DUR_GERI (rad) GERİ döner
const DUR_GERI := 0.25


## W20 FX-A: gövde köşesinin kol zinciri payı bundan büyükse kolun tabanına girmez (kolun taşıdığı kumaş)
const KUMAS_KOL_PAY := 0.15
## W20 FX-A UZUN ÜÇGEN: gövde alanı ve yan profil yalnız KÖŞELERDEN pişiyordu. Etek ve paça el hizasında 10-70 cm'lik üçgenlerdir
## (158 kadro modelinin 96'sında yüzeyin %10'undan çoğu > 9 cm kenarlı; biz_kadin2 eteğinin kalçadan 25-30 cm aşağısında hiç köşe
## yok): taban orada gövde bulamıyor (-INF), kol iner inmez el eteğin içine giriyordu (kadin2 sağ el 54 anın 40'ında; birR'de el
## yüksekte ve önde olduğundan görünmüyordu). Üçgenin içi de alan hücresi adımıyla örneklenir. GDERI_UCGEN0=1: yalnız köşeler
static var _ucgen := not _fx3a0 and not OS.has_environment("GDERI_UCGEN0")
## M: bundan kısa kenarlı üçgenin köşeleri alanı zaten doldurur (TABAN_ERIS genleşmesi)
const UCGEN_EN_AZ := 0.03
var _dur_fbon := {}      # yan harfi -> dirsek düzeltmesinin bileği öne taşıdığı pay (iskelet birimi, önceki kare)


## Kaçış payının dirsek bükümüne katkısı (rad)
func _dur_kac_dirsek(kac: float) -> float:
	return kac * KAC_DIRSEK if _fx3a0 else lerpf(kac * DUR_KAC_DIRSEK, kac * kac * DUR_ETEK_KAC_DIRSEK, _dur_etek())


## W20 FX-A DURUŞ: giysi kalçadan aşağı açılıyor mu (kaftan, cübbe, uzun elbise: 1; ceket, hırka, kısa gömlek: 0). Dinlenme
## profilinden: kalçanın 20-32 cm altındaki yan genişliğin kalça hizasındakine oranı. Açılan etekte kol yanda ancak 10-14° açık
## durur: kaçış payı eskisi gibi (kol öne, dirsek bükük); cekette yalnız küçük pay (dirsek düz, el yanda)
var _dur_etek_k := -1.0
func _dur_etek() -> float:
	if _dur_etek_k >= 0.0:
		return _dur_etek_k
	if _sark_o.is_empty():
		_sark_profil()
	var izg: Dictionary = _sark_o.get("izg", {})
	if izg.is_empty():
		return 0.0
	var ws := float(_sark_o.get("ws", 1.0))
	var hb := float(_sark_o.get("hb", 0.01 / ws))
	var kal := 0.0
	var alt := 0.0
	for k: Vector2i in izg:
		var h := (float(k.x) + 0.5) * hb * ws
		if absf(h) < 0.05:
			kal = maxf(kal, float(izg[k]))
		elif h < -0.2 and h > -0.32:
			alt = maxf(alt, float(izg[k]))
	_dur_etek_k = smoothstep(0.92, 1.05, alt / maxf(kal, 1e-4)) if kal > 0.0 else 0.0
	return _dur_etek_k


## W19 FX-A öne dönüş hedefi (W20 FX-D KOL ÖNE KATMANI: iki katmanda aynı kural)
static func _fxa_on_ph(hed: float, onm: float, hh: float, en: float, w: float, yur: bool, geri := 0.0) -> float:
	if hh <= 1e-3 or yur:
		return 0.0
	return clampf(atan2(hed - onm, hh), -geri, en) * w


static var _sark_taban := not OS.has_environment("GDERI_SARKTABAN0")
static var _sark_rampa := not OS.has_environment("GDERI_SARKRAMPA0")
static var _bilek_duz := not OS.has_environment("GDERI_BILEKDUZ0")
static var _bilek_k2 := not OS.has_environment("GDERI_BILEKK20")
static var _sark_hiz := not OS.has_environment("GDERI_SARKHIZ0")
static var _sark_tavan := not OS.has_environment("GDERI_SARKTAVAN0")
## GDERI_SARK0 (sarkıtma yok) çağrı başına ortamdan okunmasın
static var _sark_yok := OS.has_environment("GDERI_SARK0")
## GDERI_KIPIR0=1: eski kıpırdanma kapısı (yalnız _fid_left > 0; konuşmada donan süre katman 2'yi kapatır)
static var _kipir_eski := OS.has_environment("GDERI_KIPIR0")
## GDERI_BILEKW0=1: bilek düzeltmesi eskisi gibi _sark_w ile (kıpırdanmada da kapanır)
static var _bilek_eski := OS.has_environment("GDERI_BILEKW0")
## Kollar bilerek gövdede olan boşta klipleri (eller arkada kenetli, kollar kavuşturulmuş): sarkıtma, taban ve bilek kapalı
const KOL_SERBEST := ["wait", "fold_arms"]
## Sn: sarkıtma ağırlığının 0 -> 1 süresi. Tepki (emote) bitince tam güçle açılan sarkıtma kolu tek karede 90-100 cm
## taşıyordu (w18 CV jo_em0; el_kam HEAD 30 fps'te 91-116 cm/kare)
const SARK_RAMPA := 0.5
## Sn: W19E4 tepki başında bilek düzeltmesinin sönme süresi. GDERI_BILEKKAPAN0=1: eskisi (tek karede kapanır)
const BILEK_KAPAN_T := 0.2
static var _bilek_kapan := not OS.has_environment("GDERI_BILEKKAPAN0")
## W19E4: bileğin koronal yan sapma düzeltmesi (vücudun ön ekseni çevresinde dönüş) ele yalnız SALINIM olarak uygulanır: el
## ekseninin vardığı yön aynı, el kendi ekseninde dönmez. El öne bakarken ön eksen çevresindeki dönüş elin kendi burulmasıydı;
## izdüşüm kısalınca açı kararsız, konuşma sonu inen jest elinde el kare başı 13 / 15 / 24° dönüyordu (birleşik 45 sn sohbet
## nihat2 R t 20,7; bununla 8,4). Söndürme (izdüşüm oranıyla) jest bileklerini bozuyordu (|bsap| 2 -> 10-32°): salınım yönü
## korur. GDERI_BILEKSAL0=1: eskisi
static var _bilek_sal := not OS.has_environment("GDERI_BILEKSAL0")
## W19Y4: hızlı duruş walk eşiğine dek sürer (GDERI_DURKES0=1: eskisi, YURU_ESIK'te biter)
static var _durkes := not OS.has_environment("GDERI_DURKES0")
## Rad (3°): ön kolun koronal düzlemde üst kola göre en çok sapması (klipte dirsekten dışa açılan ön kol eli "C" gibi açıyordu)
const SARK_F_PAY := 0.05
## Rad (3,4°): w18 A tavanının üstünde yumuşak salınım payı (tanh; klibin yana hareketi kesilmez)
const SARK_YUM := 0.06
## M: w18 A tavan hesabında bilek ile kalça/bacak/etek dış yüzü arası boşluk (A HEDEF)
const SARK_PAY := 0.012
## M: w18 A tavanında dış yüz aranırken bileğin derinliğine göre ön-arka bant (kalça ve etek bileğin hizasında)
const SARK_DERIN := 0.07
## M: taban boşluğu (avuç ve bilek). 2,0 cm ile asker sol eli tek örnekte %39 / 5 cm kaftanın içindeydi (w18 AV k/t1)
const TABAN_PAY := 0.025
## W20 FX-A DURUŞ: ayakta el örneğinin payı (m): elin kendi kalınlığı örnekte zaten var, 2,5 cm eli etekten ayrık tutuyordu
const DUR_TABAN_PAY := 0.012
## M: parmak örnekleri (avuç boğumunun altı) için boşluk. TABAN_PAY ile Fatih'in sağ parmak uçları kaftanın etek açılımına
## (kalçanın 29-31 cm altında, 26-36 cm yanda) değince kol 21-29°'ye açılıyordu ("kol çok açık"); parmak ucu kumaşa değer, girmez
const TABAN_PAY_PARMAK := 0.008
## M: taban kol örnekleri kemik yerelinde bu boy hücre başına eksenden en uzak köşe (kol başına 150-270 aday). Önceki
## "ön kol ekseni çevresinde 8 dilim x 3 kuşak, dilim başına en uzak köşe" dinlenmede seçiliyordu: parmak kıvrılınca elin en
## iç köşesini 1,4-3,7 cm kaçırıyordu (kdbg: asker L ayakta %30, yürürken %65 el kaftanda). 1 cm ile aynı sonuç, iki kat aday
const ORNEK_VOX := 0.015
## M: gövde alanı hücresi (yükseklik ve derinlik 1,5 cm). Alan hücre merkezlerinde, sorgu çift doğrusal ara değerle: taban
## örnek kare kare kayarken basamaksız değişir (hücre sınırında sıçrama yok)
const TABAN_HB := 0.015
const TABAN_ZB := 0.015
## M: gövde noktasının kol örneğine yükseklik/derinlikçe TABAN_ZP0 yakını tam sayılır, ötesi TABAN_EGIM eğimle içe düşer
## (yuvarlak yüz), TABAN_ERIS'ten uzağı sayılmaz (orada 1,5 x 3,5 = 5,3 cm içeride: pencereye girip çıkması tabanı oynatmaz).
## Kesik ±1 kova (2-4 cm) ve 45° düşüşte biz_kadin2 R'nin 3,3 cm üstündeki etek noktası kova sınırında girip çıkınca taban
## 0,25 rad, el tek karede 10 cm (3,1 m/sn) atlıyordu; eğim 2,5'te derinlikçe salınan ön kolun tabanı oynuyor, 1'de uzak
## etek/kalça noktası kolu açıyordu; ±6 cm bantta sarkan elin 6-16 cm arkasındaki kalça/kaftan eteği (nihat2 R) kolu 17°'ye
## açıyordu: derinlikte de eğim. Düşüş kemik başına alanda ÖNCEDEN pişer (_sark_alan): sorgu örnek başına dört okuma
const TABAN_ZP0 := 0.01
const TABAN_EGIM := 1.5
const TABAN_ERIS := 0.045
## M: tabana yalnız her kuşağın en içteki örneğinden bu kadar dıştakilere dek örnekler girer (dıştaki köşe gövdeye içteki
## değmeden değmez); (yükseklik, derinlik) hücresi başına yalnız en içteki (kol başı 44 -> 29 örnek). 4 cm ile aynı iç oranı
const TABAN_ICTE := 0.025
## M: aday kümesi her yenilemede (ADAY_SURE / ADAY_ACI) kuşağın en içteki örneğinden TABAN_ICTE + bu kadar dıştakilerle
## daraltılır; aradaki seçimler yalnız bunlardan (el yenilemeler arasında 30°'den az döner: 4 cm yarıçapta < 2 cm kayma)
const ADAY_GENIS := 0.03
## Gövde deri grubunun en az hücresi; azı en yakın büyük gruba katılır (model başına yan başı 13-22 grup -> 6-10; asker
## kalça-uyluk %33/%67 grupları 41-45 hücre, uyluk-sağ uyluk ön etek 1-11)
const GRUP_EN_AZ := 8
## Sn / rad: iç örnek seçimi (_sark_ornek_sec) en geç EL_YEREL_SURE'de bir, el (düzeltilmiş) iskelet uzayında seçimden beri
## EL_YEREL_ACI'dan çok döndüyse hemen; aday kümesi (bütün örneklerden daraltma) ADAY_SURE / ADAY_ACI ile. Önceki "8 / 32
## karede bir" boşta duranda da çağrı başı 100-160 us'lik seçimi her ikinci tam tabanda yapıyordu (geçici PROF izi: kişi-kare
## başı ~30 us) ve kare sayısına bağlıydı. Parmak pozu sarkık elde durağan: seçimi değiştiren elin gövdeye göre dönüşü
const EL_YEREL_SURE := 1.2
const EL_YEREL_ACI := deg_to_rad(8.0)
const ADAY_SURE := 2.0
const ADAY_ACI := deg_to_rad(20.0)
## Rad: elin YAN EKSEN (omuz-kalça yatay yanı, tabanın derinlik ekseni) çevresindeki dönüşü için seçim ve aday eşikleri. O eksen
## çevresinde dönüş örneklerin yan (iç-dış) sırasını değiştirmez (en içteki aynı kalır); yürüyüşte kolun ileri-geri salınımı tam
## bu dönüş: geçici PROF izi (maliyet yuru=1, 20 kişi) tam tabanların %53-61'inde seçim (çağrı başı 100-140 us; kişi-kare
## başı 145-200 us'nin yarısı) -> %22 (kişi-kare 101 us). Seçimde saklanan yükseklik aralığı 45°'de merkeze göre en çok 8,5 cm
## eskir (pay TABAN_ERIS + 8 cm); kaldıraç tersi en çok %13 eskir (taban her güncellemede kolun varacağı yerde yeniden okunur).
## Aday kümesi el yerelinde: yan eksen çevresinde dönüşte geçerli kalır (parmak pozu değişirse ADAY_SURE). Yürüyüş el içeride
## %0 (olc3/t16yA/B). GDERI_SARKBUKUM0=1: eski toplam açı eşiği
const EL_YAN_ACI := deg_to_rad(45.0)
const ADAY_YAN_ACI := deg_to_rad(90.0)
static var _sark_bukum := not OS.has_environment("GDERI_SARKBUKUM0")
## Sn: ayakta (katman 1 ya da 2, geçiş dahil) kol başına tam taban en geç TABAN_SURE'de bir (kişi başına +%0-21 kaydırma:
## aynı karede başlayan kalabalık zamanla ayrışır); arada son taban. Elin kola göre duruşu (bilek ve orta parmak kökü, omuz
## çevresinde klibin koronal açısı geri alınarak, kalçaya göre) son tam tabandan beri TABAN_KAYMA'dan çok değiştiyse hemen
## (inen jest kolu, el öne/arkaya gidince taban eskir: önceki sürümde konuşma sonu theodoros L %11 / 9 cm kaftandaydı). Yürürken
## TABAN_SURE_YURU (kaftan eteği 2 karede 0 -> 0,2 rad iter, dayanak tepeyi tutar). Önceki "4 karede bir, yalnız katman 1 ve
## seyreltme 1" ev2 ölçüsünde: boşta kişi başı ~90 us (+%41), seyreltme 2'de her güncellemede tam taban (+%50-60), katman 2'de
## her kare tam taban, kolda 4 karelik basamak (p99 = maks)
const TABAN_SURE := 0.3
const TABAN_SURE_YURU := 0.06
const TABAN_KAYMA := 0.006
## Rad/sn: ayakta tabanın son iki tam hesabı arasındaki hızı (TABAN_HIZ_EN'e dek) arada sürdürülür (inişte yarısı) ve tam taban
## aralığı 1 + |hız| / TABAN_HIZ_OLC'ye bölünür: klip eli gövdeye doğru götürürken (t2dA asker R t 12,6-14: taban 1,3 sn'de
## 2,8 -> 8,9°, 4-8 karede bir hesapla kol eski tabanın 0,6° altında, el %13 gövdede; fatih R t 12,2-12,6 %11)
const TABAN_HIZ_OLC := 0.05
const TABAN_HIZ_EN := 0.6
## Ayakta duran kollarda karede en çok bu kadar tam taban (yürüyen kol sayılmaz, hiç tabanı olmayan kol hep hesaplanır); fazlası
## bir sonraki kareye kalır (son taban). ev2: konuşma aç/kapa geçişinde 40 kolun hepsi aynı karede tam taban + örnek seçimi
## yapıyordu (geçici PROF: tek kare 14,4 ms; en uzun kare HEAD 9,3/12,5 -> 20,0/29,4 ms)
const TABAN_BUTCE := 8
## Sn: W19E4 adil bütçe. Bu kadar süredir tam taban almamış ayakta kol bütçeden muaf (kol başına en çok TABAN_ZORLA'da bir
## bütçe dışı hesap: 60 kolda saniyede en çok 100). Bütçe sırası: önceki karede geri çevrilen kollar önce (aşağıda)
const TABAN_ZORLA := 0.6
## M: taban örneğine alınan ön kol köşesinin eksene en büyük uzaklığı (w18 A tavanında ortanca yarıçapın üst sınırı). Geniş yen
## (theodoros, osm_ulema: iç yanda 10-11 cm, el_kam'da bilek hizasında 20-30 cm sarkan kumaş) örneğe girince taban kolu
## 20-26° açıyordu ("kol çok açık"); kumaşın kumaşa değmesi görünmüyor, elin kaftana girmesi görünüyor. Dar kolluk 3-5 cm
const SARK_YEN := 0.06
## Rad (-5,7°): kol ortasının alt sınırı. Omzu kalçasından geniş modelde (sipahi, azap, asker: omuz kalçadan 31-33 cm, bacak
## dış yüzü 18-25 cm) kol omuzdan hafif içe sarkar, daha içe değil
const SARK_EN_ALT := -0.10
## Rad (1,1°; 0,55 m kolda ~1 cm): kolun ortalama yeri dayanağın bu kadar üstünde (bilek-bacak boşluğu ~ TABAN_PAY + 1 cm).
## 0,04 ile (ve üstte 0,06 pay) kol HEAD'den 5-11° açık kalıyordu (fatih R 21,6°, osm_ulema R 21°)
const SARK_ORT := 0.02
## Rad (2,3°): ortanın üstünde ve (taban yokken) altında klibin yana salınımına yumuşak pay
const SARK_SAL := 0.04
## Sn: klip açısının yürüyen ortalaması (salınım bu ortalamaya göre alınır)
const SARK_ORT_T := 1.5
## Rad/sn: dayanağın (kol ortasının dayandığı taban) çıkış ve iniş hızı. Önceki sürümde orta doğrudan tabanı izliyordu: taban
## bulunamayan karede (yürürken el uyluğun önünde/arkasında; ev1 tam hesabın %0-49'u) 0,3 rad/sn iniyor, kol içe çekiliyor,
## uyluk yeniden bulununca taban sıçrıyordu (ev1 yürüyüş: kare başı kol açısı sıçraması en çok 6,5-12,5°, HEAD <= 1,14°; el
## gövdede en çok %9-95). Dayanak tabanın tepesini tutar (yürüyüş adımının en geniş anı), taban yokken yerinde kalır, yavaş
## iner: kol adım boyunca uyluğa göre durur, gövdeyle birlikte pompalanmaz
const DAYANAK_YUK := 0.5
const DAYANAK_INIS := 0.05
## Sn: yürürken dayanak tabanın tepesine hemen çıkar ve bu kadar inmez (adım döngüsü ~1 sn). DAYANAK_YUK ile tepeye hiç
## ulaşmıyordu (fatih R tepe 0,205, dayanak 0,16-0,176): kolun içe salınımı uyluğun/kaftanın gelişine denk gelince taban her
## adımda 2-2,5° itiyordu (olc2/t12yA fatih R 27 kare > 1,5°/kare; t14yA asker L el %28 -> %12)
const DAYANAK_TUT := 1.2
## Yürürken klibin yan salınımının kazancı. Ön kol üst kola koşut olunca (SARK_F_PAY) klibin yan salınımı 0,17-0,37 rad'a
## büyüyordu, dışa salınım klip hızıyla geçip kare başı 2° sıçratıyordu (t14yA fatih R 19 kare > 1,5° -> t15yA 2)
const YURU_SAL := 0.5
## Sn: yürüyüş ağırlığının (YURU_SAL kazancı ve dayanağa göre alt pay) 0 <-> 1 geçişi
const YURU_GECIS := 0.5
## Yürüyüş ağırlığının bu değerinde kol yürüyüş yerine varmış olur (ayakta yerinden); yürüyüş ağırlığı dolana dek tam taban
## her güncellemede. Yürüyüşe geçişte tek kare kol sıçraması fatih L 3,46° (olc3/t8yA; HEAD 2,50, önceki yama 2,92) -> 2,05
## (t16yA). GDERI_SARKYURUYER0=1: yürüyüş ağırlığıyla doğrusal geçiş, taban TABAN_SURE_YURU'da bir
const YURU_YER_W := 0.5
static var _sark_yuruyer := not OS.has_environment("GDERI_SARKYURUYER0")
## Rad (2,9°): yürürken kol ortası dayanağın bu kadar daha üstünde. Yürüyüş başında ilk adımın uyluğu/kaftanı ayakta sarkan
## kola taban olarak tek karede 3-4° itiyordu (olc2/syB2 biz_erkek4 L t 3,66 4,3°, asker L 3,8°); HEAD yürürken 10,3°
const YURU_PAY := 0.05
## Rad (14,3°): kolun ortası ve tabanı en çok KOL_TAVAN; klibin dışa salınımı bunun üstüne SARK_SAL (en çok 16,6°: plan adım
## 7 Fatih R için 16°'ye dek açılmayı kabul ediyor). Tavansız taban kaftanı etekten açılan Fatih'in sağ kolunu 22-26°'ye açıyordu
## (ev1 t=1,7 kırpımı ve olc2/t3dA_tv0: el kaftanın görünen kenarından 5-10 cm uzakta, "kol çok açık"); osm_ulema R 21,4,
## nihat2 R 18,8-19,5°. Tavanın üstündeki taban uygulanmaz (parmak ucu kaftan eteğine değer). w18 A'nın model başına
## dinlenme tavanı (en, -2..10°) tavan olarak kullanılamadı: asker R ve nihat2 R'de gerçek taban 13-16° iken en + 4° kolu
## 8-12°'de tutup eli kaftana %74 soktu (olc2/t2dA). Tavanın üstü TAVAN_YUM içine yumuşak (rad, 2,3°): sert tavanda Fatih R
## kolu 14,3°'de çivileniyordu (ev1 ölçüsüyle 16,6'da nmx 30 kare, olc2/t5dA)
## TAVAN_YUM 0,06 (taban en çok 17,8°): 0,04 ile Fatih R kolu 16,6°'de 24 kare çivili, el kaftanda %18 (olc2/t22dA); 0,06 ile
## 6 kare / %16 (t23dA)
const KOL_TAVAN := 0.25
const TAVAN_YUM := 0.06
## Rad/sn: uygulanan düzeltmenin (omuzda) kare başı değişimi en çok DUZ_HIZ x dt + klibin o kare kendi açı değişimi. Taban
## sıçraması, katman geçişi ya da tepki başı/sonu düzeltmeyi tek karede taşımaz (30 fps'te 1,1°, 0,55 m kolda ~1 cm/kare);
## klip kolu hızla içe/dışa götürürken düzeltme onu aynı hızla izleyebilir. Taban hız sınırından SONRA uygulanır: sınır tabanı
## da kırpınca (ara sürüm: düzeltme -15,7 -> -13,8° kırpıldı, taban -9,4 istiyordu) yürüyen elin %46-81'i kaftandaydı
const DUZ_HIZ := 0.6
## Rad: omuz->bilek koronal açısı 0,9 (52°) üstünde sarkıtma söner, 1,4'te (80°) yok: kalkık kol (emote, jest) çekilmez;
## tam güçte kalkık kol tek karede yanlara iniyordu
const SARK_KALK := Vector2(0.9, 1.4)
## Kolun aşağıya bakışı (omuz->bilek birim yönü · aşağı) 0 -> SARK_ASKI arasında sarkıtma açılır: öne/arkaya yatay uzanan
## kolda koronal açı tanımsız (izdüşüm kısalıyor), sarkıtma orada sıçratıyordu. Eski "kol gövdeye doğru: dokunma" koşulunun
## yerine (içe giren kolu artık taban dışarı alıyor)
const SARK_ASKI := 0.3
## Sarkık elin yan sapması (el ekseni Hand->Middle1 ile ön kol arası, + parmaklar dışa / radyal). Tripo klibinde L_Hand
## anahtarsız: sapma modelin bind elinden (koronal nihat2 +22°, asker +18°, azap +29° dışa "kovboy"; fatih -21° içe). Hedef
## parmaklar hafif içe (uyluğa) ve hafif ulnar
const BILEK_HEDEF := deg_to_rad(-4.0)
const BILEK_PAY := deg_to_rad(6.0)
## Tavan tabanı kırpınca bilek dışa (en çok BILEK_TAVAN_EK = 11,5°, BILEK_TAVAN_HIZ rad/sn ile): parmak ucu eteğin üstüne biner,
## kol açılmaz. Önceki orantılı kural (kırpılan pay x BILEK_TAVAN_K) tabanı bilek açılmış elle ölçtüğünden kararlı durumda payın
## yarısından çoğunu bırakıyordu (ev2 fatih R el %16 / 2,8 cm; geçici DBS izi: ham parmak tabanı 19,3°, kol 17,5°, bek en çok
## 7,4°). TÜMLEYEN kural: her tam tabanda parmak örneklerinin tabanı (ham) son kol açısının ne kadar üstündeyse, o kadarı
## kaldıraç oranıyla (omuz-parmak ucu / bilek-parmak ucu yüksekliği, _sark_ornek_sec) bileğe eklenir (BILEK_TAB_K ile, aşmasın);
## yalnız tavan tabanı kırparken artar, kırpma yokken ya da parmak dışarıdayken azalır. GDERI_BILEKTUM0=1: eski orantılı kural
const BILEK_TAVAN_K := 3.0
const BILEK_TAVAN_EK := 0.2
const BILEK_TAVAN_HIZ := 0.5
const BILEK_TAB_K := 0.8
static var _bek_tum := not OS.has_environment("GDERI_BILEKTUM0")
## AYAKTA KOL YERİ (GDERI_SARKDINLEN0=1: önceki dayanak + son tavan formülü). ev2: kol açısı 5/20 kolda p99 = maks (fatih L
## 16,40, fatih R 17,51, hikmet R 16,04, nihat2 R 16,45, osm R 16,59); iki kök (geçici DBS izi): (1) dayanak her tam tabanda
## basamakla çıkıyor, kol 4 kare aynı açıda (hikmet R 14,60 -> 15,20 -> 15,72 -> 16,04); (2) son yumuşak tavan (u/sqrt(1+u²),
## 16,6°) ve SARK_SAL doyumu klibin boştaki dışa hareketini (x = klip - ortalaması, R kollarında p99 6,7-9,8°) 0,03-0,17'ye
## eziyor; taban tavanın üstündeyse (fatih R) kol taban sert sınırında çivili. Yeni yol: taban (önbellekli) TABAN_YUMUSAT_T ile
## yumuşatılır (tbs); kolun dinlenme yeri R, tbs + SARK_ORT'a DINLENME_T ile yaklaşır (tavanın üstü yumuşak); kol = R + salınım
## ile tbs + SARK_ALT'ın düzgün büyüğü (taban hızla yükselince kolu taban iter, salınım tabana binmez: çift sayım yok); dışa
## salınım SARK_SAL x ln(1 + x / SARK_SAL) (doymaz: türev 7°'de 0,25), içe salınım tabana yumuşak; dinlenme yeri klip
## ortalamasının üstündeyse salınım kazancı 1 / (1 + fark / SARK_SAL) (kaftanı geniş Fatih R'de klibin 10°'lik dışa hareketi
## kolu tabanın 4° üstüne atmasın). Sert taban sınırı TABAN_TOL eksiğiyle (önbellek basamağı kolu çivilemesin; TABAN_PAY içinde)
static var _sark_dinlen := not OS.has_environment("GDERI_SARKDINLEN0")
## Sn: önbellekli tabanın yumuşatma süresi (30 fps'te 3 kare)
const TABAN_YUMUSAT_T := 0.1
## Sn: inen tabanın yumuşatma süresi (kol tabandan ayrılırken; yükselen taban TABAN_YUMUSAT_T ve sert sınırla hemen iter).
## Klip eli kalçanın en geniş yerinden öne/arkaya götürünce taban 0,13 sn'de 3,9° iniyor, tabana yaslı kol bir güncellemede 2,7°
## içe düşüyordu (olc3/t8s16B biz_kadin2 L t 3,19; seyrek 2 kare başı en çok 2,8°, önceki yama 1,6, HEAD 0,5). İnen taban elin
## gövdeye girmesine yol açmaz. GDERI_SARKINIS0=1: iniş de TABAN_YUMUSAT_T
const TABAN_INIS_T := 0.35
static var _sark_inis := not OS.has_environment("GDERI_SARKINIS0")
## Sn: kolun dinlenme yerinin tabana yaklaşma süresi (klip ortalaması SARK_ORT_T ile aynı ölçek)
const DINLENME_T := 1.0
## Rad (0,57°; ~0,6 cm): taban kolu ittiğinde kolun tabanın üstündeki payı
const SARK_ALT := 0.01
## Rad: düzgün büyük (smooth max) yumuşaklığı
const SARK_EPS := 0.006
## Rad (0,3°): ayakta sert taban sınırının payı (yumuşatılmış taban önbellek basamağının ardından en çok bu kadar geride)
const TABAN_TOL := 0.005
## Rad (20°): ayakta son açının güvenlik tavanı (üstü SARK_SAL ölçeğinde ln yumuşak; ölçülen kollarda değmez)
const KOL_SON := 0.35
var _sark_bek := {}
var _sark_w := 1.0
## Bilek düzeltmesinin ağırlığı: _sark_w gibi tepki ve KOL_SERBEST'te kapanır, SARK_RAMPA'da açılır; kıpırdanma onu KAPATMAZ
## (kıpırdanma yalnız üst kol ve dirseği oynatır, bilek düz kalabilir). _sark_w'ye bağlıyken konuşma sonunda süren kıpırdanma
## (yarıda kalan kıpırdanma konuşma bitince kalan süresini oynar) bileği tek karede ham bırakıyordu: jest geçişinde azap L
## rud -34 / flx -19, |bsap| 30,6°; katman 1'de SARK_RAMPA boyunca ham (asker L 16,5°, hikmet L 15,5°)
var _bilek_w := 1.0
## W19 FX-A: ön kol koronal düzeltmesinin (r1) ve ayakta öne dönüş salınımının ağırlığı: tepki (kilit) başında _sark_w tek
## karede 0'a iniyor, r1 hız sınırsız olduğundan ön kol tek karede düzeltmesiz klip/bebek açısına sıçrıyordu (kol_olc
## emote=3.0:surprise, H:hikmet L t 3,325->3,358: üst kol 1,1->2,2° ama omuz->bilek -0,4->12,7°, dirsek 20->28°; taban da
## 2,5->12,5°). Söner BILEK_KAPAN_T'de (bilek düzeltmesiyle birlikte), açılır _sark_w ile. GDERI_FXA0=1: _sark_w
var _sark_wf := 1.0
var _sark_kare := -1
## Kıpırdanma süreci (Rig._fid_left) en son azaldığı kare ve önceki değeri: konuşma kıpırdanmayı yarıda keserse süre donar
## (Rig._fidget çağrılmaz), "_fid_left > 0" konuşma boyunca doğru kalıyordu
var _fid_son := 0.0
var _fid_t := -100.0
## Sn: bu kişinin sarkıtma saati (kare sayısına bağlı sabitler yerine)
var _sark_saat := 0.0
## Ayakta tam taban bütçesi (TABAN_BUTCE): bu karede yapılan tam taban sayısı
static var _sark_butce_kare := -1
static var _sark_butce_n := 0
## W19E4: adil bütçe sırası. Önceki karede bütçeden geri çevrilen kollar (_sark_bekle_once) bu karede önce: geri çevrilmemiş
## kol yalnız onlara yer kalırsa alır; geri çevrilen kolun tabanı inmez (son tam tabanın iniş hızı sürdürülmez). ev3 kalabalık
## (30 kişi, 60 kol, konuşma geçişleri): sabit işlem sırasında öndeki kişilerin kolları (her kare TABAN_KAYMA) bütçeyi her
## kare bitiriyor, sondakiler saniyelerce eski tabanla kalıyordu, iniş hızı da sürdürülünce el kaftana/gövdeye giriyordu
## (birleşik ağaç: theodoros R %88 / 4,4 cm, asker R %73 / 7,3 cm; bütçesiz %0). GDERI_SARKADIL0=1: eski (sıra yok)
static var _sark_bekle_once := 0
static var _sark_bekle_simdi := 0
static var _sark_bekle_hizmet := 0
static var _sark_adil := not OS.has_environment("GDERI_SARKADIL0")
## Bütçeden geri çevrilen kollar (yan harfi -> true)
var _sark_red := {}
## W19E4: GDERI_SARKGEC0=1: uygulanan düzeltmenin kare başı sınırına klibin açı değişimi gerek değişirken de eklenir (eski)
static var _sark_gec := not OS.has_environment("GDERI_SARKGEC0")
## Sn (30 fps'te 3 kare): kıpırdanma süresi bu kadar süredir azalmıyorsa donmuş sayılır (seyreltmede 2-3 karede bir
## güncellenen kişi de sayılsın). ev1 sdB azap: konuşma başında yarıda kalan kıpırdanma _fid_left 0,38'de donmuştu; katman 2 konuşma boyunca
## kapalıydı (_sark_w 0, konuşma başı geçişinde bilek ham: azap L |bsap| 24°). Bununla jest bileği ortancası asker L 3,0 ->
## 1,0°, hikmet L 6,4 -> 1,7° (u1dA); konuşma sonu tepesi _bilek_w ile gitti
const FID_DONUK_T := 0.1
var _sark_en := {}
## Kol başına durum: [dayanak (rad, -INF yok), uygulanan düzeltme (rad), klip açısı, son kare, klip açısı ortalaması,
## yürüyüşte dayanağın tutma süresi (sn), yürüyüş ağırlığı, yumuşatılmış taban, dinlenme yeri, bilek açılımı hedefi, omuz / ön
## kol / el düzeltmesi ebeveyn çerçevesinde (null: yok; _sark_hafif_yaz)]
var _sark_dur := {}
## W19 FX-A: durum yeniden kurulurken öne dönüşün ilk değeri (yan harfi -> [rad, ileri ortalama])
var _fxa_on_ilk := {}
var _fxd_fb_ilk := {}      # W20 FX-D: yeni durum dizisinin dirsek bükümü (dur[16])
var _fxd_sark_k1 := true  # W20 FX-D: son tam sarkıtma güncellemesi katman 1'de mi (bkz. _sark_hafif_yaz)


## W19 FX-A: kişi ve kol başına salınım evresi (sn; örnek kimliğinden, belirlenimci)
func _fxa_sal_evre(y: String) -> float:
	return float((get_instance_id() / 7) % 1009) / 1009.0 * KOL_SAL_DONEM * 3.0 + (1.3 if y == "R" else 0.0)
## Kol başına taban: [taban (rad, -INF yok), kare, taban, iç örnekler (el yerelinde, ön kol yerelinde), seçim saati, boşluk,
## kaldıraç tersi, merkez (el yerelinde), yarıçap, yükseklik aralığı, en iç yan, en büyük kaldıraç tersi, son bağlayan grup,
## bütün örnekler (el yerelinde, kuşak; ön kol yerelinde, kuşak), yenileme saati, seçimdeki el dönüşü, yenilemedeki el dönüşü,
## parmak örneği bayrakları, parmak kaldıraç oranı, parmak tabanı (ham), son tam taban saati, el duruşu imzası (bilek, orta
## parmak), taban hızı (rad/sn)] (_sark_ornek_sec, _sark_taban_aci)
var _sark_tab := {}
const _E_SECQ := 18
const _E_ADQ := 19
const _E_PF := 20
const _E_LEV := 21
const _E_PT := 22
const _E_TT := 23
const _E_SW := 24
const _E_SM := 25
const _E_RT := 26
const _E_N := 27
static var _sark_prof := {}
## Bu kişinin profili (_sark_profil: model ve EN başına; her çağrıda anahtar biçimlemesi olmasın)
var _sark_o := {}
## Gövde deri grubu dizisinin alanları (_sark_profil "gov_L/R")
const _G_A := 0
const _G_B := 1
const _G_T := 2
const _G_AI := 3
const _G_BI := 4
const _G_C := 5
const _G_R := 6
const _G_Q := 7
const _G_F := 8
const _G_TP := 9
const _G_NZ := 10
const _G_NH := 11
const _G_HY := 12
const _G_FM := 13

## W19E HAFİF GÜNCELLEME (ev2 maliyet: boşta 6 m'de kişi başı ~90 us, +%41; geçici PROF: kol yolu kişi-kare başı 76 us, bunun
## ~50'si tabandan bağımsız okuma/hesap): ayakta, katman 1'de, ağırlıklar tamken (yürüme, tepki, rampa, eşya, iş yok) iki
## güncellemeden birinde kol yolu hesaplanmaz; bir önceki (tam) güncellemenin düzeltmeleri ebeveyn çerçevesinde (omuz:
## köprücük; ön kol: üst kolun, el: ön kolun animasyon çerçevesi) bu karenin animasyon pozuna yeniden uygulanır. Klip altta
## kendi hızıyla oynar (donukluk yok); düzeltme iki güncellemede bir değişir (dinlenme yeri DINLENME_T, taban TABAN_SURE
## ölçeğinde değişiyor). Süreye bağlı her şey (dt, saat) yalnız tam güncellemede ilerler. GDERI_SARKHAFIF0=1: hep tam yol
static var _sark_hafif := not OS.has_environment("GDERI_SARKHAFIF0")
## Rad (0,4°): tabanın son iki tam hesabı arası hızıyla hafif güncellemenin atladığı sürede değişimi bunun üstündeyse hafif yok
## (atlanan 1/30 sn'de 0,2 rad/sn, 1/60 sn'de 0,4 rad/sn). Sabit 0,2 rad/sn eşik seyrek 2'de Fatih R ve osm_ulema R'de p99 = maks
## veriyordu (t14s16), 0,1 rad/sn her yerde boşta kişi-kare 48 -> 59 us (geçici PROF)
const HAFIF_TABAN_ADIM := 0.0067
## Sn: hafif güncelleme yalnız son tam güncellemeden en çok bu kadar sonra: düzeltme en çok iki güncelleme (<= 0,08 sn) tutulur,
## tam güncelleme 12,5 Hz'in altına inmez (30 fps seyreltme 1 ve 60 fps seyreltme 1-2'de hafif var; 30 fps seyreltme 2'de ve
## 15 fps'te yok). Önceki kare sayısı kuralı fps'e bağımlıydı. 0,07 sn'de (30 fps seyreltme 2'de de hafif) düzeltme 0,13 sn
## tutuluyor, klibin salınımı kolu bu sürede tam kazançla götürüp tam güncellemede geri alınıyordu: seyrek 2 ayakta basamak
## (ev2 basamak.py) 13 / 13 (önceki yama 4 / 3), kare başı en çok 1,22 / 1,79°, k1 bsap +2,1 (olc3/t18s16A/B). 0,04 ile
## t19s16A/B: basamak 2 / 1, kare başı en çok 1,11 / 1,02°, bsap <= +2,0; seyrek 1 (30 fps) koşusu birebir aynı (t19dA = t18dA);
## seyrek 2 boşta kişi-kare 38,4 -> 43,8 us (geçici PROF)
const HAFIF_ARA := 0.04
## Hafif güncellemenin uygulandığı son tam güncelleme karesi (tam -> hafif -> tam sırası)
var _sark_hafif_k := -1

func _sark_hafif_yaz(katman1: bool, kare: int) -> bool:
	if not _sark_hafif or not katman1 or _seyrek > 2 or _sark_kare < 0 or _sark_hafif_k == _sark_kare:
		return false
	# W20 FX-D: son tam güncelleme katman 2'deydiyse (ön kolun burulması karışımdan önce ele taşınmıştı: BİLEK GEÇİŞİ) onun
	# ebeveyn çerçevesindeki düzeltmeleri katman 1 pozuna uymaz: katman 1'in ilk iki karesinde el ön kola göre 30°/kare
	# gidip geliyordu (kol_olc bpen nihat2 L 0,958/0,992; GDERI_SARKHAFIF0=1 ile 1,1°)
	if not _fxd0 and not _fxd_sark_k1:
		return false
	var ara := float(kare - _sark_kare) * get_process_delta_time()
	if ara > HAFIF_ARA:
		return false
	if _sark_w < 1.0 or _bilek_w < 1.0 or _anim == "walk" or _anim == "run" or _anim in KOL_SERBEST:
		return false
	if rig.lock - rig.emote_govde > 0 or rig.activity != "" or rig.tuck_l or rig._held_read:
		return false
	# Her kol bir önceki tam güncellemede hesaplanmış olmalı (yoksa tam yol: kolu başlatır ya da bırakır)
	var dl: Array = []
	for z: Dictionary in _zincir:
		if z["tur"] != "kol":
			continue
		if rig._holding[0 if z["yan"] == "l" else 1]:
			return false
		var kb: Array = z.get("s3", [])
		if kb.is_empty():
			return false
		var dur: Array = _sark_dur.get(kb[0], [])
		if dur.size() < 13 or int(dur[3]) != _sark_kare:
			return false
		# Taban hızla değişirken (klip eli kalçanın geniş yerine götürüyor) tam yol: hafif güncelleme tabanı bir güncelleme geç
		# görür, seyrek 2'de tam hesap 4 karede bire düşüp kol tek güncellemede 1,5-2,7° itiliyordu (olc3/t8s16B)
		var et: Array = _sark_tab.get(kb[0], [])
		if et.size() >= _E_N and absf(float(et[_E_RT])) * ara > HAFIF_TABAN_ADIM:
			return false
		dl.append([z["kem"], dur])
	_sark_hafif_k = _sark_kare
	for e: Array in dl:
		var kem: Array = e[0]
		var dur: Array = e[1]
		for i in 3:
			if dur[10 + i] != null:
				skel.set_bone_pose_rotation(kem[i], ((dur[10 + i] as Quaternion) * skel.get_bone_pose_rotation(kem[i])).normalized())
	return true


## W20 FX-D: bayrak (GDERI_FXD0=1: alan D'nin bütün değişiklikleri kapalı, 1. tur + 23 davranışı)
static var _fxd0 := OS.has_environment("GDERI_FXD0")
## W20 FX-D AÇIK EL: irkilmede (Rig "surprise" kalkış ve tutuşu: Rig.irk_acik) eller açılır. 3 Hikmet D3_H_17 şeridinde göğse gelen el ve öbürü
## "gevşek yumruk"tu: parmaklar rahat kıvrımda (Kavrama.RAHAT, işaret 16/22/12 ... serçe 26/32/14°) kaldı, irkilen elin
## açılması yoktu. Kıvrım katı ACIK_KAT'a ACIK_T'de iner (kalkışla), tepki bitince ACIK_DON_T'de rahata döner (kare başı
## en çok ~4°: sıçrama yok). Yalnız eşyasız, kavramasız elde (kv_poz rahat/acik)
const ACIK_KAT := 0.3
const ACIK_T := 0.25
const ACIK_DON_T := 0.5
## W20 FX-A JEST ELİ: konuşurken jest yapan el rahat kıvrımda kalıyordu, bel önüne kalkınca "gevşek yumruk" okunuyor (12 D12_N_03
## on34 #6-#11, 3 D3_R_13 tam34; çürütücü 2 ve 3: "yarı yumruk"). Anlatan insanın eli açıktır: parmaklar jest ağırlığıyla
## Kavrama "jest" pozuna (kademeli kıvrım, yelpaze, ayrık başparmak) geçer, jest bitince ACIK_DON_T'de rahata döner. GDERI_FX3A0=1: eskisi
var _fxd_parmak_k := -1
## İNSAN: ayakta sohbet duruşunda (Rig.HALK_POZ) anlatan el yumruktu, boksör gibi okunuyordu. Bu etkinliklerde el jest eli gibi
## açılır; göğü gösteren elde işaret parmağı uzanır. {etkinlik: [anlatan yanlar, biçim]}. GDERI_SOHBETEL0=1: eskisi
const SOHBET_EL := {"sohbet_el": ["r", Vector3.ZERO], "sohbet_iki_el": ["lr", Vector3.ZERO], "goge_isaret": ["r", Vector3(0, 0, 1)]}
var _t_sohbet := 0.0
static var _sohbetel0 := OS.has_environment("GDERI_SOHBETEL0")


func _fxd_parmak() -> void:
	var kare := _kare_no()
	if _fxd0 or kare == _fxd_parmak_k:
		return
	var dt := clampf(float(kare - _fxd_parmak_k) * get_process_delta_time(), 0.0, 0.25) if _fxd_parmak_k >= 0 else 0.0
	_fxd_parmak_k = kare
	var irk: bool = rig.irk_acik > 0
	_t_sohbet += dt * 1.7
	for z: Dictionary in _zincir:
		if z["tur"] != "kol":
			continue
		var kp: String = z.get("kv_poz", "")
		var k := float(z.get("fxd_ak", 1.0))
		if (kp != "rahat" and kp != "acik") or rig._holding[0 if z["yan"] == "l" else 1] or (z.get("kv_b", {}) as Dictionary).is_empty():
			z["fxd_ak"] = 1.0
			continue
		var h := ACIK_KAT if irk else 1.0
		if not irk and not _fx3a0:
			# W20 FX-A JEST ELİ: anlatan el açılır (jest ağırlığıyla; katman 2 payı kadar)
			h = 1.0 - smoothstep(0.25, 0.85, minf(rig.jest_agirlik(z["yan"]), 1.0) * clampf(_w2k, 0.0, 1.0))
			if Rig.EL_DILI:
				# G38 EL DİLİ: el vurguda açılır, vurgular arasında gevşer; biçim (kesme, cımbız, işaret) 0,2 sn'de geçer
				var yi := 0 if z["yan"] == "r" else 1
				h = lerpf(h, 1.0, 0.3 * (1.0 - rig.jest_vur[yi]))
				var bh := Vector3.ZERO
				var bc: int = rig.jest_bicim[yi]
				if bc > 0:
					bh[bc - 1] = 1.0
				var bs: Vector3 = z.get("jbic", Vector3.ZERO)
				z["jbic"] = bs.move_toward(bh, dt / 0.2)
		if not _sohbetel0 and SOHBET_EL.has(rig.activity) and (SOHBET_EL[rig.activity][0] as String).contains(
				z["yan"] if not rig.halk_ayna else ("l" if z["yan"] == "r" else "r")):
			h = 0.2 + 0.18 * (0.5 + 0.5 * sin(_t_sohbet + float(get_instance_id() % 63) * 0.1))      # söze göre biraz açılıp gevşer
			z["jbic"] = (z.get("jbic", Vector3.ZERO) as Vector3).move_toward(SOHBET_EL[rig.activity][1], dt / 0.2)
		var kos := 0.0 if irk or not KOSU_EL else float(z.get("sl_w", 0.0)) * smoothstep(0.0, 1.0, _sl_k)      # G43 KOŞU ELİ
		h = lerpf(h, KOS_KAT, kos)
		k = move_toward(k, h, dt * (1.0 - ACIK_KAT if irk or _fx3a0 else 1.0) / (ACIK_T if h < k else ACIK_DON_T) * (2.0 if h > 1.0 or k > 1.0 else 1.0))
		z["fxd_ak"] = k
		if absf(k - 1.0) < 0.001:
			if kp == "acik":
				_rahat(z)
			continue
		var kq := snappedf(k, 0.05)
		var bq: Vector3 = Vector3.ZERO if irk else (z.get("jbic", Vector3.ZERO) as Vector3).snappedf(0.05)
		if kp == "acik" and is_equal_approx(float(z.get("fxd_akq", -1.0)), kq) and bq.is_equal_approx(z.get("jbicq", Vector3.ZERO)):
			continue
		z["fxd_akq"] = kq
		z["jbicq"] = bq
		Kavrama.parmak_yaz(skel, z["kv_b"], "acik" if irk or _fx3a0 or k > 1.0 else "jest", kq, skel.global_transform.basis.get_scale().x, 0.0, bq)
		z["kv_poz"] = "acik"


## W20 FX-D ELLER ÖNDE (kaftan dinlenme duruşu; 1. kusur "A pozu kalıntısı"). Geniş etekli kaftanda (Fatih) giysi tabanı
## sarkan kolu eteğin en geniş yerinde tutuyor: dirsek bükümü ve öne almayla bile omuz->bilek 9-11° dışa, el eteğin dış
## kenarında, ön kollar gövdeden ayrık (kol_olc d_son; stüdyo olc/kare_son p0_08, 10a bos2 oyun şeridi: "A pozu"). İnce
## giysilide (ceket, entari) taban kolu içe bırakıyor, orada sorun yok. "Eller arkada" denendi, alınmadı: kaftanın sırtı
## dinlenme derisinde kalça ekleminin 26-32 cm arkasında (bel ile kürek arası hep; ön yüz +10-12 cm), eller sırta varınca
## kollar 80° geride, önden kolsuz görünüyor (olc/kare_a1). Ayakta boşta, iki eli boş, iş/tepki/yürüyüş yokken eller önde
## kavuşur: bilekler kalça ekleminin ONDE_YUK üstünde, giysinin ön yüzünün (kalça bandında orta çizgiye yakın en ön köşe)
## ONDE_DERIN önünde, orta çizgiden ONDE_YAN yanda (sağ el ONDE_UST daha önde: üstte); kol iki kemikli IK, dirsek dışa ve
## hafif geriye. Ağırlık ONDE_GIR sn'de 0 -> 1 (smoothstep), yürüyüş/tepki/iş/eşya/kıpırdanmada ONDE_CIK sn'de söner;
## konuşurken jest yapan kol jest ağırlığı kadar çıkar, jest yapmayan önde kalır. Ön yüz dinlenme derisinden (_sark_profil
## ızgarası), kalça kemiğiyle taşınır
const ONDE_MODEL := ["fatih"]
static var _onde0 := OS.has_environment("GDERI_FXDONDE0")
const ONDE_GIR := 1.2
const ONDE_CIK := 0.45
const ONDE_YUK := 0.0
const ONDE_DERIN := 0.06
const ONDE_YAN := 0.05
const ONDE_UST := 0.02
const ONDE_BANT := Vector3(-0.06, 0.06, 0.1)
# Dirsek yönü (IK kutbu): dışa x, geriye y. Geriye 1 / dışa 0,3 denendi: üst kollar kaftanın içine giriyor (onkol_ic %17/%36,
# olc/kare_m3), alınmadı
const ONDE_DIRSEK := Vector2(1.0, 0.3)
var _fxd_ow := 0.0
var _fxd_onde_k := -1
var _fxd_onde_d := INF
## W20 FX-D ELLER ÖNDE ÇEŞİT (onarım; çürütücü önemli: "Fatih'e özgü örtü, tek donmuş poz, konuşurken sol kol hiç
## kıpırdamıyor, eller kavuşmuyor"). A pozunun genel kökü artık ÖNE KAÇIŞ'ta (bütün kişiler; Fatih GDERI_FXDONDE0=1 ile
## abd L 5,0 / R 4,1°, olc/kare_f1): ELLER ÖNDE örtü değil, Fatih'in dinlenme çeşitlerinden biri. Kişi başına belirlenimci
## (adının özeti) sürelerle ONDE_SURE önde kavuşuk, ONDE_BOS salık (kaçışla sarkan, salınan kollar) dönüşür; süre yalnız
## boşta akar. Konuşurken (talking/chatting) bırakılır: jest yapmayan kol da sarkıp salınır; susunca ONDE_SUS sn sonra
## (satır arası kısa duraklarda inip kalkmasın) yeniden kavuşabilir. Kavuşukken bilekler nefesle ONDE_NEFES (yukarı, öne
## m; dönem sn) oynar. GDERI_FXDONDEC0=1: eski tek kalıcı poz
const ONDE_SURE := Vector2(9.0, 18.0)
const ONDE_BOS := Vector2(2.0, 4.5)      # iki kol da sarkık kaldığı süre (4-9 iken her dört kişiden biri dümdüz duruyordu)
const ONDE_SUS := 1.5
const ONDE_NEFES := Vector3(0.007, 0.006, 4.3)
## G38 (kör tur, 10a/43o Fatih boşta: "bilekler kırık, eller birbirini kavramıyor, iç içe"): yalnız bilekler hedefleniyor, eller klibin
## dönüşüyle aşağı sarkıp üst üste biniyordu. Şimdi sol avuç giysinin ön yüzünde, sağ el sol elin sırtına kapanır (araları iki yarım el
## kalınlığı); parmaklar ön kolun doğrultusunda içe-aşağı, avuçlar gövdeye. KAVUS: avuçların orta çizgiden yanı (sol, sağ), giysiden
## pay, iki el arası pay, kalçadan yükseklik (m). GDERI_ONDEKAVUS0=1: eskisi
static var _ondekavus := not OS.has_environment("GDERI_ONDEKAVUS0")
const KAVUS_YAN := Vector2(0.0, 0.025)
const KAVUS_PAY := 0.012
const KAVUS_ARA := 0.004
const KAVUS_YUK := 0.03
static var _ondec0 := OS.has_environment("GDERI_FXDONDEC0")
var _fxd_onde_durum := -1
var _fxd_onde_kalan := 0.0
var _fxd_onde_sus := 0.0
var _fxd_onde_t := 0.0
var _fxd_onde_rng: RandomNumberGenerator = null


const ONDE_IM := ["armed", "shoulder_load", "grip_lean", "yigilma"]
## ASCI 44 DOĞAL DURUŞ, EL DURUŞLARI: [sol, sağ]; "on" önde kavuşuk, "bel" kalçada, "kusak" karnın önünde, "" salık
## "gog" kollar göğüste kavuşuk, "koyun" el yeleğin içinde
const EL_TUR := [["on", "on"], ["", "bel"], ["bel", ""], ["", "kusak"], ["kusak", ""], ["bel", "bel"], ["gog", "gog"], ["koyun", ""], ["", "on"]]      # "l" kişinin anatomik sağı (AYNA kapalıyken)
const EL_PAY := [0.25, 0.18, 0.15, 0.13, 0.1, 0.07, 0.12]
## Eski bebeğin bu etkinlikleri yeni kişilerde bozuktu: "arms_folded" elleri yüzün önünde havada tutuyor, "hands_behind" kolları
## sırtın içine sokup önden kolsuz gösteriyordu. İkisi de buradaki el duruşlarına bağlanır
const EL_AKT := {"arms_folded": 6, "hands_behind": 0, "hand_in_coat": 7, "goge_bak": 5}
const GOG_YUK := 0.31
const EL_YOK := ["robot"]
## Bol yenli abada dirsek yana çıkınca yen şiş bir boru gibi okunuyor (10 derviş): bu modellerde bel/kuşak duruşu yok, eller önde
const EL_BOLYEN := ["dervis"]
## Sırtında uzun pelerin olanın geriye giden dirseği pelerini delip arkadan görünüyordu (31o, 32o'nun kır sakallıları): bel ve kuşak
## duruşu yok, öbürlerinde dirsek yana ve biraz öne bakar
const EL_PELERIN := ["biz_erkek"]      # kumas/<ad>.json'da "pelerin"i olmayan kısa pelerinli
const PELERIN_ON := 0.25
var _el_pel := -1

func _el_pelerinli() -> bool:
	if _el_pel < 0:
		_el_pel = 1 if ad in EL_PELERIN or not Kumas43._pelerin_par(ad).is_empty() else 0
	return _el_pel == 1


const BEL_ACI := 0.66          # rad
const BEL_YUK := 0.13          # m, kalça ekleminin üstünde
const KUSAK_YUK := 0.1
var _el_tur := 0
var _el_on := {}
## ASCI 44 (sahibi: "dimdik boş duran asker olmasın"): bir elinde yay, mızrak ya da kılıç olanın boş eli yanında dümdüz sarkıyordu; artık
## belinde ya da kuşağında durur, ara sıra iner. Kalkanlı, törende tam dik duran ve iki eli dolu olan değişmez. Karede görülene dek kapalı: GDERI_TEKEL1=1 açar
static var _tekel44 := OS.has_environment("GDERI_TEKEL1")
const TEK_EL := {"l": [1, 3], "r": [2, 4]}      # eşyayı tutan kol -> öbür elin EL_TUR sıraları
var _tek := ""

func _el_tur_sec() -> void:
	if _tek != "":
		_el_tur = TEK_EL[_tek][_fxd_onde_rng.randi() % 2]
		return
	if not _dogal44 or (ad in ONDE_MODEL and not kisi.has_meta("el_tur")):
		return
	if OS.has_environment("GDERI_ELTUR"):      # deneme: herkes aynı el duruşunda
		_el_tur = int(OS.get_environment("GDERI_ELTUR"))
		return
	if kisi.has_meta("el_tur"):      # sahne belirler (otağda yan yana duran devlet adamları aynı duruşta olmasın)
		_el_tur = int(kisi.get_meta("el_tur"))
		return
	var x := _fxd_onde_rng.randf()
	for i in EL_PAY.size():
		x -= float(EL_PAY[i])
		if x <= 0.0:
			_el_tur = i if i in [0, 6] or not (ad in EL_BOLYEN or _el_pelerinli()) else 0
			return


## Giysinin ön yüzü (model birimi, kalçadan öne): yükseklik h (m) çevresindeki bant, orta çizgiye yakın köşeler
func _el_on_d(h: float) -> float:
	if not _el_on.has(h):
		var ws := float(_sark_o.get("ws", 1.0))
		var izg: Dictionary = _sark_o.get("izg", {})
		var hb := float(_sark_o.get("hb", 0.01 / ws))
		var zb := float(_sark_o.get("zb", 0.02 / ws))
		var en := -INF
		for k: Vector2i in izg:
			if absf((float(k.x) + 0.5) * hb * ws - h) <= 0.05 and float(izg[k]) * ws <= 0.13:
				en = maxf(en, float(k.y + 1) * zb)
		_el_on[h] = en if en > -INF else 0.14 / ws
	return _el_on[h]


func _fxd_onde(katman1: bool) -> void:
	if _fxd0 or _onde0 or not (ad in ONDE_MODEL or (_dogal44 and not ad in EL_YOK)):
		return
	var kare := _kare_no()
	if kare != _fxd_onde_k:
		var dt := clampf(float(kare - _fxd_onde_k) * get_process_delta_time(), 0.0, 0.25) if _fxd_onde_k >= 0 else 0.0
		_fxd_onde_k = kare
		var akt: int = EL_AKT.get(rig.activity, -1) if _dogal44 else -1
		if akt < 0 and _dogal44 and rig.activity == "" and kisi.has_meta("halka_el"):      # sohbet halkasında dinleyen: herkes ayrı duruşta, kollar boş sarkmaz
			akt = int(kisi.get_meta("halka_el"))
			if ad in ONDE_MODEL or (akt in [1, 2, 3, 4, 5] and (ad in EL_BOLYEN or _el_pelerinli())):
				akt = 0
		# HUZURDA DURUŞ: "eller_onde" metası olan kişi hep kavuşuk durur ("iki" iki el önde, "sag" yalnız sağ el önde); konuşma, eşya, yürüyüş çözer
		if akt < 0 and _dogal44 and rig.activity == "" and kisi.has_meta("eller_onde"):
			akt = 8 if str(kisi.get_meta("eller_onde")) == "sag" else 0
		var ok: bool = (rig.activity == "" or akt >= 0) and not rig.tuck_l and not rig._held_read and not rig._holding[0] \
			and not rig._holding[1] and rig.lock - rig.emote_govde <= 0 and rig.emote_hazir <= 0 and _anim != "walk" \
			and _anim != "run" and rig.speed <= YURU_ESIK and not (katman1 and _anim in KOL_SERBEST) \
			and not (not katman1 and rig._fid_left > 0.0)
		var silahli := _tekel44 and _dogal44 and kisi.has_meta("armed") and rig.arm_shield == null
		var tek := ""
		if silahli:
			ok = ok and rig.activity == ""
			akt = -1
		if not _ondec0:
			# W20 FX-D ELLER ÖNDE ÇEŞİT: _kol_sark/_k1_mi'nin kalkan, kiriş, tutulan eşya ve taşıma koşulları da
			ok = ok and rig.shield_up == 0 and not rig.beam_arm and rig._held == null
			for m in ONDE_IM:
				ok = ok and (not kisi.has_meta(m) or (silahli and m == "armed"))
			# Eli halatta, merdivende, eşyada olan (etkinliği boş olsa da) kişinin kolları kendi tutuşunda kalır
			if ok and _halat_var():
				ok = false
			if ok and not katman1:
				for z: Dictionary in _zincir:
					if z["tur"] == "kol" and (z.get("ik_bu", false) or z.get("tutun", false)):
						if silahli and tek == "" and not z.get("tutun", false):
							tek = z["yan"]
							continue
						ok = false
						break
			if silahli:
				ok = ok and tek != "" and not (ad in EL_BOLYEN or ad in ONDE_MODEL or _el_pelerinli())
				if ok and tek != _tek and _fxd_ow > 0.0:
					ok = false      # eşya öbür ele geçti: kol önce iner
				elif ok and tek != _tek:
					_tek = tek
					if _fxd_onde_rng != null:
						_el_tur_sec()
			var konus: bool = kisi.get("talking") == true or kisi.get("chatting") == true
			_fxd_onde_sus = 0.0 if konus else _fxd_onde_sus + dt
			_fxd_onde_t += dt
			if _fxd_onde_durum < 0:
				_fxd_onde_rng = RandomNumberGenerator.new()
				_fxd_onde_rng.seed = hash(str(kisi.name) + ad)
				_fxd_onde_durum = 1 if _fxd_onde_rng.randf() < (0.88 if _dogal44 else 0.5) else 0
				_el_tur_sec()
				if akt >= 0:
					_fxd_onde_durum = 1
					_el_tur = akt
				if _dogal44 and _fxd_onde_durum == 1:
					_fxd_ow = 1.0 if ok and not konus else 0.0      # sahne açılırken zaten öyle duruyor
					if _fxd_ow > 0.0:
						_fxd_onde_sus = ONDE_SUS      # suskunluk sayacı 0'dan başlayınca eller bir kez inip kalkıyordu
				var ilk := ONDE_SURE if _fxd_onde_durum == 1 else ONDE_BOS
				_fxd_onde_kalan = _fxd_onde_rng.randf_range(ilk.x * 0.5, ilk.y)
			if akt >= 0:
				_fxd_onde_durum = 1
				_fxd_onde_kalan = maxf(_fxd_onde_kalan, 2.0)
				if _el_tur != akt:
					if _fxd_ow <= 0.0:
						_el_tur = akt
					else:
						ok = false      # önce kollar iner, sonra yeni duruşa geçer
			elif ok and not konus:
				_fxd_onde_kalan -= dt
				if _fxd_onde_kalan <= 0.0:
					_fxd_onde_durum = 1 - _fxd_onde_durum
					if _fxd_onde_durum == 1 and _fxd_ow <= 0.0:
						_el_tur_sec()
					var ar := ONDE_SURE if _fxd_onde_durum == 1 else ONDE_BOS
					_fxd_onde_kalan = _fxd_onde_rng.randf_range(ar.x, ar.y)
			ok = ok and _fxd_onde_durum == 1 and _fxd_onde_sus >= ONDE_SUS
		_fxd_ow = move_toward(_fxd_ow, 1.0 if ok else 0.0, dt / (ONDE_GIR if ok else ONDE_CIK))
	if _fxd_ow <= 0.0:
		return
	if _sark_o.is_empty():
		_sark_profil()
	var ws := float(_sark_o.get("ws", 1.0))
	if _fxd_onde_d == INF:
		var izg: Dictionary = _sark_o.get("izg", {})
		var hb := float(_sark_o.get("hb", 0.01 / ws))
		var zb := float(_sark_o.get("zb", 0.02 / ws))
		var en := -INF
		for k: Vector2i in izg:
			var h := (float(k.x) + 0.5) * hb * ws
			if h >= ONDE_BANT.x and h <= ONDE_BANT.y and float(izg[k]) * ws <= ONDE_BANT.z:
				en = maxf(en, float(k.y + 1) * zb)
		_fxd_onde_d = en if en > -INF else 0.12 / ws
	var skel_inv := skel.global_transform.affine_inverse()
	var up := (skel_inv.basis * rig.body.global_basis.y).normalized()
	var fwd := (skel_inv.basis * rig.body.global_basis.z).normalized()
	var hip := skel.get_bone_global_pose(_hip_i).origin
	var ow := smoothstep(0.0, 1.0, _fxd_ow)
	var yaz: Array = []
	for z: Dictionary in _zincir:
		if z["tur"] != "kol":
			continue
		var ev: Array = EL_TUR[_el_tur]
		var yer_: String = ev[0] if z["yan"] == "l" else ev[1]
		if yer_ == "" or (not katman1 and z.get("ik_bu", false)):
			continue
		var jw := 0.0 if katman1 else minf(rig.jest_agirlik(z["yan"]), 1.0) * clampf(_w2k, 0.0, 1.0)
		var w := ow * (1.0 - jw)
		if w <= 1e-4:
			continue
		var kem: Array = z["kem"]
		var g0 := skel.get_bone_global_pose(kem[0])
		var g1 := skel.get_bone_global_pose(kem[1])
		# Kolun kendi dış yönü (omuzun kalçaya göre yanı): yan adı ile iskelet ekseni arasındaki işaret modelden modele değişebilir
		var dis := g0.origin - hip
		dis -= up * dis.dot(up) + fwd * dis.dot(fwd)
		if dis.length() < 1e-5:
			continue
		dis = dis.normalized()
		var ust := ONDE_UST if z["yan"] == "r" else 0.0
		var p := hip + up * (ONDE_YUK / ws) + fwd * (_fxd_onde_d + (ONDE_DERIN + ust) / ws) + dis * (ONDE_YAN / ws)
		if not _ondec0:
			# W20 FX-D ELLER ÖNDE ÇEŞİT: nefes (iki el birlikte, kavuşuk kalır)
			var nf := sin(TAU * _fxd_onde_t / ONDE_NEFES.z)
			p += up * (ONDE_NEFES.x * nf / ws) + fwd * (ONDE_NEFES.y * sin(TAU * _fxd_onde_t / ONDE_NEFES.z + 1.1) / ws)
		var q0 := g0.basis.orthonormalized().get_rotation_quaternion()
		var q1 := g1.basis.orthonormalized().get_rotation_quaternion()
		var kutup := dis * ONDE_DIRSEK.x - fwd * ONDE_DIRSEK.y
		var el_q: Variant = null
		var kb: Dictionary = z.get("kv_b", {})
		if _ondekavus and not kb.is_empty():
			# El ön kolun ucunda (dirsekten avuca), avuç gövdeye; bilek avucun yerinden geri hesaplanır
			var yk := Kavrama.avuc_yari(kb)
			var on_ := KAVUS_PAY + yk + (2.0 * yk + KAVUS_ARA if z["yan"] == "r" else 0.0)
			var c := hip + up * (KAVUS_YUK / ws) + fwd * (_fxd_onde_d + on_ / ws) + dis * ((KAVUS_YAN.y if z["yan"] == "r" else KAVUS_YAN.x) / ws)
			c += p - (hip + up * (ONDE_YUK / ws) + fwd * (_fxd_onde_d + (ONDE_DERIN + ust) / ws) + dis * (ONDE_YAN / ws))      # nefes
			var fy := c - _oku_dirsek(z, c + dis * (0.07 / ws) + up * (0.03 / ws), kutup)
			fy = (fy - fwd * fy.dot(fwd)).normalized()
			var ky := (-fwd).cross(fy) * float(kb["s"])
			el_q = (Quaternion((Basis(ky, fy, -fwd) * Basis(kb["k0"], kb["f0"], kb["n0"]).inverse()).orthonormalized()) * (kb["hq0"] as Quaternion)).normalized()
			p = c - Basis(el_q as Quaternion) * (kb["avuc_l"] as Vector3)
		if yer_ != "on":
			if kb.is_empty():
				continue
			var pay := KAVUS_PAY + Kavrama.avuc_yari(kb)
			var ic := -fwd      # avucun baktığı yön (gövdeye)
			var parmak := Vector3.ZERO
			var c2: Vector3
			if yer_ == "bel":
				# El belde: avuç kalça kemiğinin ön köşesinde, parmaklar karna doğru ve aşağı sarar, dirsek yana ve geriye
				var yn := _sark_dis(_sark_o, BEL_YUK / ws, 0.0)
				var ony := _el_on_d(BEL_YUK)
				if yn < 0.0:
					continue
				# Belin kesiti elips sayılır (yan yn, ön ony): önden yana 38 derecedeki nokta ve oradaki yüzey yönü
				var nr := (dis * (cos(BEL_ACI) / yn) + fwd * (sin(BEL_ACI) / ony)).normalized()
				c2 = hip + up * (BEL_YUK / ws) + dis * (yn * cos(BEL_ACI)) + fwd * (ony * sin(BEL_ACI)) + nr * (pay / ws)
				ic = (-nr - up * 0.15).normalized()
				parmak = up.cross(nr) * (-1.0 if up.cross(nr).dot(dis) > 0.0 else 1.0) - up * 0.75
				kutup = dis * 0.75 - fwd * 0.85      # dirsek yana değil geriye (12b yazıcı: iki kol kanat gibi açıktı)
			elif yer_ == "gog":
				# Kollar göğüste kavuşuk: ön kollar göğsün önünde çapraz, el öbür kolun dirsek üstünde; sağ kol üstte
				var sag: bool = z["yan"] == "r"
				var gy := GOG_YUK + (0.035 if sag else -0.015)
				# Alttaki el öbür kolun altına sokulu (parmak uçları kalın yenin içinden kırpık kırpık çıkıyordu: azap3a, 10a)
				c2 = hip + up * ((gy - (0.0 if sag else 0.02)) / ws) + fwd * (_el_on_d(GOG_YUK) + (pay + (0.075 if sag else -0.02)) / ws) - dis * ((0.115 if sag else 0.085) / ws)
				parmak = -dis + up * (0.18 if sag else 0.05) - fwd * 0.25
				kutup = dis * 0.9 - up * 0.8 + fwd * 0.25
			elif yer_ == "koyun":
				c2 = hip + up * (GOG_YUK / ws) + fwd * (_el_on_d(GOG_YUK) + pay * 0.6 / ws) - dis * (0.01 / ws)
				parmak = -dis
				kutup = dis - up * 0.5
			else:
				# El kuşakta: avuç karnın önünde, başparmak kuşağa takılı gibi; öbür kol salık
				c2 = hip + up * (KUSAK_YUK / ws) + fwd * (_el_on_d(KUSAK_YUK) + pay / ws) + dis * (0.075 / ws)
				parmak = -dis * 0.86 - up * 0.42
				kutup = dis * 0.6 - fwd * 0.8      # dirsek yana değil geriye, gövdenin yanına (yana açık dirsek raf gibi duruyordu)
			c2 += up * (ONDE_NEFES.x * 0.6 * sin(TAU * _fxd_onde_t / ONDE_NEFES.z) / ws)
			var fy2 := (parmak - ic * parmak.dot(ic)).normalized()
			var ky2 := ic.cross(fy2) * float(kb["s"])
			el_q = (Quaternion((Basis(ky2, fy2, ic) * Basis(kb["k0"], kb["f0"], kb["n0"]).inverse()).orthonormalized()) * (kb["hq0"] as Quaternion)).normalized()
			p = c2 - Basis(el_q as Quaternion) * (kb["avuc_l"] as Vector3)
		if _el_pelerinli() and kutup.dot(fwd) < PELERIN_ON:
			kutup += fwd * (PELERIN_ON - kutup.dot(fwd))
		var r := _ik(z, q0, q1, p, 1.0, g0.origin, kutup)
		var n0 := q0.slerp(r[0], w)
		var n1 := q1.slerp(r[1], w)
		var par := skel.get_bone_parent(kem[0])
		var pq := skel.get_bone_global_pose(par).basis.orthonormalized().get_rotation_quaternion() if par >= 0 else Quaternion.IDENTITY
		yaz.append([kem[0], (pq.inverse() * n0).normalized()])
		# BURULMA: en kısa yay IK'sı ön kolu üst kola göre kendi ekseninde de döndürüyor (katman 1'de sürekli -30..-34°,
		# katman geçişinde -108°; 10a VISAUDIT_ADAY burulma fatih l dirsek -93). Katman 2 karışımının yolu: ön kolun o dönüşü
		# kaldırılır (_onkol_salinim, dirsek menteşe), el küresel yerinde kalır, elin ön kola göre dönüşü bükülme kemiklerine
		# (_burulma_dagit). Görünüş aynı (el, dirsek, bilek yeri değişmez), deri dönüşü ön kol boyunca yayılır
		var g2 := n1 * skel.get_bone_pose_rotation(kem[2])
		if el_q != null:
			g2 = g2.slerp(el_q as Quaternion, w)
		n1 = n1.slerp(_onkol_salinim(z, n0, n1), w)
		var lh := (n1.inverse() * g2).normalized()
		yaz.append([kem[1], (n0.inverse() * n1).normalized()])
		yaz.append([kem[2], lh])
		var tw := {}
		_burulma_dagit(z, lh, tw)
		for i: int in tw:
			yaz.append([i, skel.get_bone_pose_rotation(i).slerp(tw[i], w)])
	for e: Array in yaz:
		skel.set_bone_pose_rotation(e[0], e[1])


## GDERI_ISSON0=1: işe girince kol düzeltmesi hemen silinir (eskisi)
static var _isson0 := OS.has_environment("GDERI_ISSON0")

func _kol_sark3(katman1: bool) -> void:
	_fxd_parmak()
	if _sark_yok:
		return
	var kare := _kare_no()
	if _sark_hafif_yaz(katman1, kare):
		return
	var dt := clampf(float(kare - _sark_kare) * get_process_delta_time(), 0.0, 0.25) if _sark_kare >= 0 else 0.0
	_sark_kare = kare
	_sark_saat += dt
	_fxd_sark_k1 = katman1
	# İş, okuma, koltuk altı: eskisi gibi hemen kapalı (atlı dizgin ve okuma tutuşu birebir); gövde tepkisi (eğilme, baş
	# sallama) kolları tutmaz (17e 04, 19)
	# Yürürken iş verilince kalan düzeltme tek karede silinmez, tepkideki gibi söner (paltosuna el sokan: bilek 24-33°)
	var is_son: bool = not _isson0 and rig.activity != "" and not rig.tuck_l and not rig._held_read and not _sark_dur.is_empty()
	if (rig.activity != "" or rig.tuck_l or rig._held_read) and not is_son:
		_sark_w = 0.0
		_bilek_w = 0.0
		_sark_dur.clear()
		return
	# Tepki (kilit), katman 2 kıpırdanması ve KOL_SERBEST: hedef hemen 0, uygulanan düzeltme DUZ_HIZ + klip hızıyla söner. 0,5 sn
	# rampayla sönerken orta eşlemesi kalkan kolu aşağı tutuyordu (ev1: tepki başı tek kare bilek sıçraması HEAD 37-41 / 47-52
	# cm, yama 51-55 / 57-61 cm). Bitince SARK_RAMPA'da açılır. Kıpırdanma yalnız süresi işlerken (FID_DONUK_T)
	var fl: float = rig._fid_left
	if fl > 0.0 and fl < _fid_son:
		_fid_t = _sark_saat
	_fid_son = fl
	var kipir := fl > 0.0 and (_kipir_eski or _sark_saat - _fid_t <= FID_DONUK_T)
	var kapali := is_son or rig.lock - rig.emote_govde > 0 or (not katman1 and kipir) or (katman1 and _anim in KOL_SERBEST)
	var bkapali := kapali if _bilek_eski else is_son or rig.lock - rig.emote_govde > 0 or (katman1 and _anim in KOL_SERBEST)
	if kapali or not _sark_rampa:
		_sark_w = 0.0 if kapali else 1.0
	else:
		_sark_w = move_toward(_sark_w, 1.0, dt / SARK_RAMPA)
	if bkapali and _sark_rampa and _bilek_kapan:
		# W19E4: tepki (kilit) başında bilek düzeltmesi BILEK_KAPAN_T'de söner (kalkan kolda kol_g onu zaten kapatır). Tek
		# karede kapanınca el ön kola göre klibin ham bileğine sıçrıyordu (birleşik ağaç 45 sn sohbet: nihat2 R t 8,933
		# tepki başı el ön kola göre 23,7°/kare, fatih R 33,833 19,7°)
		_bilek_w = move_toward(_bilek_w, 0.0, dt / BILEK_KAPAN_T)
	elif bkapali or not _sark_rampa:
		_bilek_w = 0.0 if bkapali else 1.0
	else:
		_bilek_w = move_toward(_bilek_w, 1.0, dt / SARK_RAMPA)
	if _fxa0 or _sark_w >= _sark_wf:
		_sark_wf = _sark_w
	else:
		_sark_wf = move_toward(_sark_wf, _sark_w, dt / BILEK_KAPAN_T)
	if _sark_w <= 0.0 and _bilek_w <= 0.0 and _sark_wf <= 0.0 and _sark_dur.is_empty():
		return
	var skel_inv := skel.global_transform.affine_inverse()
	var up := (skel_inv.basis * rig.body.global_basis.y).normalized()
	var down := -up
	var fwd := (skel_inv.basis * rig.body.global_basis.z).normalized()
	var hip: Vector3 = skel.get_bone_global_pose(_hip_i).origin
	var yur := _anim == "walk" or _anim == "run"
	if _sark_butce_kare != kare:
		_sark_butce_kare = kare
		_sark_butce_n = 0
		_sark_bekle_once = _sark_bekle_simdi
		_sark_bekle_simdi = 0
		_sark_bekle_hizmet = 0
	# Önce iki kolun bütün okumaları ve hesabı (iskelete yazmadan: kare başı tek iskelet güncellemesi), en sonda yazım
	var yaz: Array = []
	for z: Dictionary in _zincir:
		if z["tur"] != "kol":
			continue
		var kem: Array = z["kem"]
		# Kol başına sabit bilgi (yan harfi, el/parmak kemikleri): her kare dize birleştirmesi ve sözlük araması olmasın
		var kb: Array = z.get("s3", [])
		if kb.is_empty():
			kb = _sark_kol_bilgi(z)
		var y: String = kb[0]
		# Eldeki eşya; katman 2'de IK hedefi (uzanma, eşya, gösterme, dizgin): dokunulmaz. Katman 1'de IK yok: ik_var son katman
		# 2 yazımından kalmış olabilir (Vlad yontmadan kalkınca kolları açık kalıyordu). ev1: eşyayı alırken uzanan kola
		# (Person.reach_to, esya yok) dokunuluyordu, okuma tutuşu (run.sh nihat form sağ el) bundan iz taşıyordu
		# Eşyasız el hedefi (iş, uzanma) yeni açıldıysa kalan düzeltme tek karede silinmez, söner (bilek 19-28°)
		var ik_son: bool = not katman1 and z.get("ik_var", false)
		if rig._holding[0 if z["yan"] == "l" else 1] or (ik_son and (_isson0 or z.get("ik_bu", false) or not _sark_dur.has(y))):
			_sark_dur.erase(y)
			continue
		var g0 := skel.get_bone_global_pose(kem[0])
		var g1 := skel.get_bone_global_pose(kem[1])
		var g2 := skel.get_bone_global_pose(kem[2])
		var sh := g0.origin
		var el := g1.origin
		var wr0 := g2.origin
		var dis := sh - hip
		dis -= fwd * dis.dot(fwd) + down * dis.dot(down)
		var d0 := wr0 - sh
		if dis.length() < 1e-4 or d0.length() < 1e-5:
			continue
		dis = dis.normalized()
		var eks := down.cross(dis).normalized()        # + dönüş: aşağıdan dışa
		var dk0 := d0 - fwd * d0.dot(fwd)
		var a0 := atan2(dk0.dot(dis), dk0.dot(down))
		var kol_g := (1.0 - smoothstep(SARK_KALK.x, SARK_KALK.y, absf(a0))) * smoothstep(0.0, SARK_ASKI, d0.normalized().dot(down))
		# 0.99.144: konuşma jestinde kol bilerek açık: sarkıtma jest ağırlığı kadar gevşer. Katman 1'de jest aktarılmaz; katman
		# geçişinde (0 < w2 < 1) jest yalnız w2 payında (kemikler anim ile katman 2 hedefinin w2 karışımı): konuşma bitince jw
		# tek karede 0'a düşmez, w2 ile söner. Önceki sürümde kapı (1 - jw) w2 sönerken tam jw sayıyor, katman 1'e geçişte tek
		# karede 0,26'dan 1'e çıkıyordu (kol 7° içe, el 1,9-3,0 m/sn; HEAD 0,56-0,90)
		# W19 FX-A KOL AYRI: kolların katman 2 payı _w2k (yürürken konuşup duranda alt beden katman 1'de, _w2 = 0, kollar
		# katman 2'de; satır sonunda kol dinlenene dek _w2k > _w2). jw _w2 ile 0 kalıyor, sarkıtma jest yapan kolu tam
		# ağırlıkla tabana indiriyordu: 10a nihat konus2 (D10A_N_INTRO, w2 0) jest eli kalça hizasında yana açık, dirsek az
		# bükük; stüdyo (kol_olc yuru=1.5,3.4 konus=3,6) nihat2 jl 0,93-0,97'de R abd +12,4..+12,9°, dirsek 80-85° (aynı
		# jest w2 = 1'de -16..-21°, 100-108°). GDERI_FXA0=1: eskisi (_w2)
		var jw := 0.0 if katman1 else minf(rig.jest_agirlik(z["yan"]), 1.0) * clampf(_w2 if _fxa0 else _w2k, 0.0, 1.0)
		var ikk := 0.0 if ik_son else 1.0
		var gerek := (1.0 - jw) * _sark_w * kol_g * ikk
		var gerek_f := (1.0 - jw) * _sark_wf * kol_g * ikk      # W19 FX-A: r1 ve salınım (yukarıda _sark_wf)
		# Bilek: katman 1'de tam; katman 2'de jest dışı payı (jest elini _jest_sapma düzeltir). Karışımda (0 < w2 < 1) anim pozu
		# ham bileği getiriyordu: ev1 jest bileği tepeleri konuşma başı/sonu geçişinde (azap L rud -34 / flx -19, |bsap| 31°)
		# Katman 2'de jest payı da (jest bileği _jest_sapma ile zaten 0 ± 2°: burada BILEK_PAY içinde, dokunulmuyor): konuşma
		# başı/sonu geçişinde (jw 0,5-0,8) ham klip bileği (1 - w2) payıyla geliyor, (1 - jw) ağırlıkla azap L |bsap| 30,6°'ydi
		var gb := _bilek_w * kol_g * (1.0 if katman1 or _bilek_k2 else 0.0) * ikk
		var dur: Array = _sark_dur.get(y, [])
		var sur := not dur.is_empty() and kare - int(dur[3]) <= 12
		if gerek <= 0.0 and gb <= 0.0 and gerek_f <= 0.0 and (not sur or (absf(float(dur[1])) < 1e-4 and (dur.size() < 16 or absf(float(dur[14])) < 1e-4))) \
				and not _duz_kalan(kb, kare):
			_sark_dur.erase(y)
			continue
		var q0 := g0.basis.orthonormalized().get_rotation_quaternion()
		var q1 := g1.basis.orthonormalized().get_rotation_quaternion()
		var q2 := g2.basis.orthonormalized().get_rotation_quaternion()
		var m0 := skel.get_bone_global_pose(kb[3]).origin if int(kb[3]) >= 0 else wr0
		# W19 FX-A: ayakta kol öne (sagital, omuz çevresinde yan eksende): bileğin yürüyen ortalaması kalça merkezinin KOL_ON_HEDEF
		# önüne. Aşağıdaki bütün hesap (ön kol, bilek, taban, yazım) öne alınmış kolla
		var ps := 0.0
		var pqs := Quaternion.IDENTITY
		var ptr := Transform3D.IDENTITY
		var sal_d := 0.0      # W20 FX-D: bu karenin kol salınımı (dirsek de onunla)
		var kac := 0.0 if _fxd0 or _kac0 else float(_fxd_kac.get(y, 0.0))      # W20 FX-D ÖNE KAÇIŞ payı
		var w2a := clampf(_w2 if _fxa0 else _w2k, 0.0, 1.0)
		if not (_fxd0 or _onk0) and w2a <= KACK_SAF:
			# W20 FX-D KOL ÖNE KATMANI: saf katman 1'de katman 2 durumları silinir; her katman 2 dönemi (konuşma, tepki) kendi
			# pozundan sıfırdan öğrenir (doğuşta/önceki dönemde öğrenilen pay sonraki konuşmanın başına taşınmasın)
			_fxd_kac.erase(kb[8])
			_fxd_on2.erase(y)
			_fxd_fb2.erase(y)
		if not (_fxd0 or _kac0 or _kackat0):
			kac = lerpf(kac, float(_fxd_kac.get(kb[8], 0.0)), w2a)      # W20 FX-D KAÇIŞ KATMANI: katman 1/2 payları karışımı
		if not _fxa0:
			var on_h := (wr0 - hip).dot(fwd)
			var onm := float(dur[15]) if sur and dur.size() > 15 else on_h
			var hh := (sh - wr0).dot(up)
			var yw0 := float(dur[6]) if sur else (1.0 if yur else 0.0)
			var hed := (KOL_ON_HEDEF if _fxd0 else KOL_ON_HEDEF_D + kac * KAC_ON if _fx3a0 else lerpf(DUR_ON, DUR_ETEK_ON + kac * KAC_ON + kac * kac * kac * DUR_KAC_ON, _dur_etek())) / float(_sark_o.get("ws", 1.0))
			var en_o := KOL_ON_EN if _fxd0 else KOL_ON_EN_D
			var geri1 := 0.0
			if not (_fxd0 or _fx3a0):
				# W20 FX-A DURUŞ: hedef bileğin SON yeri: dirsek düzeltmesinin bileği öne/arkaya taşıdığı pay (önceki kare) düşülür;
				# iri göbekli modelde kalça kemiği omzun 5-8 cm önünde (nihat2): hedef omuz çizgisinden DUR_OMUZ_ON'dan öne geçmez
				hed = minf(hed, (sh - hip).dot(fwd) + (DUR_OMUZ_ON + _dur_etek()) / float(_sark_o.get("ws", 1.0))) - float(_dur_fbon.get(y, 0.0)) * (1.0 - _dur_etek())
				geri1 = DUR_GERI1
			var ps1 := float(dur[14]) if sur and dur.size() > 15 else 0.0
			var onk := not (_fxd0 or _onk0)      # W20 FX-D KOL ÖNE KATMANI
			if not onk or w2a <= KACK_SAF:
				onm = lerpf(onm, on_h, 1.0 - exp(-dt / SARK_ORT_T))
				ps1 = move_toward(ps1, _fxa_on_ph(hed, onm, hh, en_o, gerek * (1.0 - yw0), yur, geri1), KOL_ON_HIZ * dt)
			ps = ps1
			if onk:
				var k2o: Array = _fxd_on2.get(y, [])
				if w2a >= 1.0 - KACK_SAF:
					# katman 2'ye yeniden girişte (son saf katman 2 karesinden 12 kare sonra) ortalama gelen yerden yeniden başlar
					var yeni := k2o.is_empty() or kare - int(k2o[2]) > 12
					var onm2 := on_h if yeni else lerpf(float(k2o[1]), on_h, 1.0 - exp(-dt / SARK_ORT_T))
					var ps2 := move_toward(0.0 if k2o.is_empty() else float(k2o[0]), _fxa_on_ph(hed, onm2, hh, en_o,
							gerek * (1.0 - yw0), yur, 0.0 if _fx3a0 else DUR_GERI),
							KOL_ON_HIZ * dt)
					k2o = [ps2, onm2, kare]
					_fxd_on2[y] = k2o
				ps = lerpf(ps1, 0.0 if k2o.is_empty() else float(k2o[0]), w2a)
			if sur and dur.size() > 15:
				dur[14] = ps1
				dur[15] = onm
			else:
				_fxa_on_ilk[y] = [ps1, onm]
			# W19 FX-A SALINIM: ayakta kol omuz çevresinde yavaş ileri-geri salınır (nefes/ağırlık aktarımı; kol başına ayrı dönem
			# ve evre, kişi başına evre). Tripo boşta klibinde bilek 0,8 sn'de göğse göre yalnız 0,7-1,5 cm oynuyordu (KO_SALIN,
			# 12 karelik şeritte "kaskatı/donuk"). Ağırlık gerek x (1 - yürüyüş): jestte, tepkide, yürürken söner
			if hh > 1e-3 and not yur:
				var t_s := _sark_saat + _fxa_sal_evre(y)
				var don := KOL_SAL_DONEM * (1.0 if y == "L" else 0.82)
				sal_d = KOL_SAL_GEN * (sin(TAU * t_s / don) + 0.35 * sin(TAU * t_s / (0.53 * don) + 1.7)) * gerek_f * (1.0 - yw0)
				ps += sal_d
			if absf(ps) > 1e-5:
				pqs = Quaternion(down.cross(fwd).normalized(), ps)
				ptr = Transform3D(Basis(pqs), sh - pqs * sh)
				el = ptr * el
				wr0 = ptr * wr0
				m0 = ptr * m0
				q0 = pqs * q0
				q1 = pqs * q1
				q2 = pqs * q2
		# W19 FX-B: salınan kol (_kol_salla) ve ön kolun koronal izdüşümü. Bükük ön kol öne/arkaya uzanınca (koşu) izdüşüm
		# kısalır, (1) ve bilek düzeltmesinin açısı kararsızlaşıyordu: kol_dinamik run'da dirsek 1/30 sn'de 99 -> 29 -> 62°
		# (GDERI_SARK0'da düzgün). İzdüşüm oranı FXB_IZD aralığında düzeltmeleri söndürür; salınan kolda (1) yok (ön kolun
		# düzlemi salınımın kendisi)
		var slw := float(z.get("sl_w", 0.0)) if _fxb else 0.0
		var izd := 1.0
		if _fxb:
			var fa := wr0 - el
			var fal := fa.length()
			if fal > 1e-5:
				izd = smoothstep(FXB_IZD.x, FXB_IZD.y, (fa - fwd * fa.dot(fwd)).length() / fal)
				if _kalkik and (el - sh).length() > 1e-5:
					izd *= 1.0 - smoothstep(KALKIK_DIRSEK.x, KALKIK_DIRSEK.y, rad_to_deg((el - sh).angle_to(fa)))      # G38 KALKIK ÖN KOL
		# W20 FX-D ÖNE KAÇIŞ: üst kol kendi ekseninde içe döner (kaç x KAC_IC; ağırlık dirsek bükümüyle aynı). İskeletin (anim)
		# pozu öne dönüş gibi taşınır (taban, bilek, yazım bununla); ön kol kuralları (koşutluk, dirsek bükümü, bilek) üst kolla
		# dönen çerçevede (fwd_a, dis_a): bükülen ön kol öne-içe, el kalçanın/uyluğun önüne
		var fwd_a := fwd
		var dis_a := dis
		var eks_a := eks
		var qtw := Quaternion.IDENTITY
		var ttw := Transform3D.IDENTITY
		var yw_k := float(dur[6]) if sur else (1.0 if yur else 0.0)
		var tw := kac * (KAC_IC if _fx3a0 else lerpf(DUR_KAC_IC_C, lerpf(DUR_KAC_IC, KAC_IC, kac * kac), _dur_etek())) * gerek_f * (1.0 - yw_k) * (1.0 - slw)
		if tw > 1e-4 and (el - sh).length() > 1e-5:
			var ua := (el - sh).normalized()
			qtw = Quaternion(ua * (1.0 if ua.cross(fwd).dot(dis) < 0.0 else -1.0), tw)
			ttw = Transform3D(Basis(qtw), sh - qtw * sh)
			wr0 = ttw * wr0
			m0 = ttw * m0
			q0 = qtw * q0
			q1 = qtw * q1
			q2 = qtw * q2
			fwd_a = (qtw * fwd).normalized()
			dis_a = (qtw * dis).normalized()
			eks_a = down.cross(dis_a).normalized()
		else:
			tw = 0.0
		# (1) ön kol üst kola koşut (koronal düzlemde), sapma SARK_F_PAY içinde yumuşak; dirsek çevresinde r1
		var r1 := Quaternion.IDENTITY
		var wr := wr0
		# W20 FX-D DİRSEK: ön kol dirsek çevresinde öne (sagital büküm DIRSEK_HEDEF'e); r1'in ilk parçası. Eksik büküm (ağırlıksız)
		# DIRSEK_HIZ ile izlenir, ağırlık (gerek_f, yürüyüş, izdüşüm, salınan kol) uygulamada çarpılır: jest kalkarken büküm
		# ağırlıkla birlikte söner (jestin pozuna eklenmez), dur silinince uygulanan pay zaten 0
		var rfb := Quaternion.IDENTITY
		if not _fxd0:
			var yw1 := float(dur[6]) if sur else (1.0 if yur else 0.0)
			var fb_h := 0.0
			var us := el - sh
			var fs := wr0 - el
			us -= dis_a * us.dot(dis_a)
			fs -= dis_a * fs.dot(dis_a)
			if us.length() > 1e-5 and fs.length() > 1e-5:
				var bk := atan2(fs.dot(fwd_a), fs.dot(down)) - atan2(us.dot(fwd_a), us.dot(down))
				fb_h = clampf((DUR_DIRSEK if _fx3a0 else lerpf(DUR_DIRSEK, DUR_ETEK_DIRSEK, _dur_etek())) + _dur_kac_dirsek(kac) + DIRSEK_SAL * sal_d - bk, 0.0 if _fx3a0 else -DUR_DUZLES, DIRSEK_EN + _dur_kac_dirsek(kac))
			var fbu := fb_h
			if sur and dur.size() > 16:
				fbu = float(dur[16])
				if _onk0 or w2a <= KACK_SAF:      # W20 FX-D KOL ÖNE KATMANI: katman 1 bükümü yalnız saf katman 1'de izlenir
					fbu = move_toward(fbu, fb_h, DIRSEK_HIZ * dt)
				dur[16] = fbu
			else:
				_fxd_fb_ilk[y] = fbu
			if not _onk0:
				# W20 FX-D KOL ÖNE KATMANI: katman 2 bükümü ayrı (rig dinlenmesinde dirsek zaten bükük); uygulanan ikisinin karışımı
				var fb2 := float(_fxd_fb2.get(y, 0.0))
				if w2a >= 1.0 - KACK_SAF:
					fb2 = move_toward(fb2, fb_h, DIRSEK_HIZ * dt)
					_fxd_fb2[y] = fb2
				fbu = lerpf(fbu, fb2, w2a)
			var fb := fbu * gerek_f * (1.0 - yw1) * izd * (1.0 - slw)
			if absf(fb) > 1e-5:
				rfb = Quaternion(down.cross(fwd_a).normalized(), fb)
				r1 = rfb
				wr = el + rfb * (wr0 - el)
			_dur_fbon[y] = (wr - wr0).dot(fwd)
		if gerek_f > 0.0:
			var u := el - sh
			var f := wr - el
			u -= fwd_a * u.dot(fwd_a)
			f -= fwd_a * f.dot(fwd_a)
			if u.length() > 1e-5 and f.length() > 1e-5:
				var sap := atan2(f.dot(dis_a), f.dot(down)) - atan2(u.dot(dis_a), u.dot(down))
				var d1 := (SARK_F_PAY * tanh(sap / SARK_F_PAY) - sap) * gerek_f * izd * (1.0 - slw)
				if absf(d1) > 1e-4:
					r1 = Quaternion(eks_a, d1) * rfb
					wr = el + r1 * (wr0 - el)
		if _kalkik:
			r1 = _duz_sinir(kb[6], r1, dt, kare)
			wr = el + r1 * (wr0 - el)
		# (3) omuz->bilek çizgisi (bilekten önce: durum ve bilek açılımı hedefi için)
		var d := wr - sh
		d -= fwd * d.dot(fwd)
		if d.length() < 1e-5:
			continue
		var a := atan2(d.dot(dis), d.dot(down))
		if not sur:
			dur = [-INF, 0.0, a, kare, a, 0.0, 1.0 if yur else 0.0, -INF, -INF, 0.0, null, null, null, gerek]
			# W19 FX-A: [14] öne dönüş (rad), [15] bileğin ileri yerinin yürüyen ortalaması
			var ilk: Array = _fxa_on_ilk.get(y, [0.0, 0.0])
			dur.append_array([ilk[0], ilk[1]])
			# W20 FX-D: [16] dirsek bükümü (rad)
			dur.append(float(_fxd_fb_ilk.get(y, 0.0)))
		# (2) bilek: el bileğin çevresinde rw
		var rw := Quaternion.IDENTITY
		if gb > 0.0 and _bilek_duz:
			# Tavan tabanı kırpınca (kaftan eteği kol açısının tavanından geniş: Fatih R parmak uçları eteğin açılımına giriyordu) el
			# bilekten dışa açılır (bek): parmak ucu eteğin üstüne biner, kol açılmaz. Hedef tam tabanda güncellenir (aşağıda)
			var bek := 0.0
			if _bek_tum:
				bek = float(dur[9])
			else:
				var et0: Array = _sark_tab.get(y, [])
				if _sark_tavan and et0.size() > 2 and float(et0[2]) > KOL_TAVAN:
					var t0 := float(et0[2])
					bek = minf((t0 - KOL_TAVAN - TAVAN_YUM * tanh((t0 - KOL_TAVAN) / TAVAN_YUM)) * BILEK_TAVAN_K, BILEK_TAVAN_EK)
			bek = move_toward(float(_sark_bek.get(y, 0.0)), bek, BILEK_TAVAN_HIZ * dt)
			_sark_bek[y] = bek
			rw = _bilek_duzle(kb, m0, el, wr, wr0, r1 * qtw * pqs, dis_a, down, fwd_a, eks_a, gb * izd, bek, r1)
		rw = _duz_sinir(kb[7], rw, dt, kare)
		var rh := rw * r1
		var a_y := a
		var tb := -INF
		var tb_ham := -INF
		var tam := false
		if gerek > 0.0:
			# Taban kolun VARACAĞI yerde okunur: örnekler son uygulanan düzeltmeyle (cp) omuz çevresinde döndürülür. Klibin
			# açısında okununca (yürüyüşte klip kolu 15-21° açıyor, düzeltme 17° içe) el uyluğun yanına inince altındaki
			# kaftan pencereye girmiyor, taban boş ya da eksik kalıyordu (DTB: kare 222-228 taban yok, el %65 kaftanda)
			var cp := float(dur[1]) if sur else 0.0
			# Uzakta (seyreltme >= 3, IK'nın da kapandığı SEYREK_YAKIN ötesi) taban hesaplanmaz: dayanak yerinde kalır
			if _sark_taban and _seyrek < 3:
				var et: Array = _sark_tab.get(y, [])
				# Tam taban ne zaman (TABAN_SURE, TABAN_KAYMA, TABAN_BUTCE): arada son tam tabanın açısı
				var tamla := not sur or et.size() < _E_N or kare <= int(et[1])
				var ws := float(_sark_o.get("ws", 1.0))
				var ri := Quaternion(eks, -a)
				var imw := ri * (wr0 - sh) + (sh - hip)
				var imm := ri * (m0 - sh) + (sh - hip)
				var gecen := 0.0
				if not tamla:
					gecen = _sark_saat - float(et[_E_TT])
					if yur:
						# Yürüyüşe geçişte (yürüyüş ağırlığı dolana dek) her güncellemede: ilk adımın uyluğu/kaftanı tabanı iki
						# karede -24 -> 15° çıkarıyor, ara kare görülmeyince kol tek karede 4,2° itiliyordu (t9yA fatih L t 3,29)
						tamla = gecen >= (TABAN_SURE_YURU if float(dur[6]) >= 1.0 or not _sark_yuruyer else 0.0) or gecen < 0.0
					else:
						var hz := absf(float(et[_E_RT]))
						tamla = gecen >= TABAN_SURE * (1.0 + 0.07 * float(_faz) + (0.0 if y == "L" else 0.03)) / (1.0 + hz / TABAN_HIZ_OLC) \
								or gecen < 0.0 \
								or (imw - (et[_E_SW] as Vector3)).length() * ws > TABAN_KAYMA \
								or (imm - (et[_E_SM] as Vector3)).length() * ws > TABAN_KAYMA
						if tamla:
							tamla = _sark_butce_izin(y, gecen)
				if tamla:
					var v_on := float(et[0]) if et.size() >= _E_N else -INF
					var t_on := float(et[_E_TT]) if et.size() >= _E_N else -INF
					# Kol örneklerinin bu karedeki yeri: ön kol dirsek çevresinde r1, el ve parmaklar bilek çevresinde rh ile taşınmış
					var cf := Transform3D(Basis(r1), el - r1 * el)
					var ch := Transform3D(Basis(rh), wr - rh * wr0)
					if absf(ps) > 1e-5 or tw > 0.0:
						# W19 FX-A: örnekler iskeletin (anim) pozundan okunur: önce öne dönüş (W20 FX-D: sonra üst kolun iç dönüşü)
						cf = cf * (ttw * ptr)
						ch = ch * (ttw * ptr)
					if absf(cp) > 1e-5:
						var rq := Quaternion(eks, cp)
						var rp := Transform3D(Basis(rq), sh - rq * sh)
						cf = rp * cf
						ch = rp * ch
					# Parmak tabanı ayrıca (bilek açılımı için) yalnız tavan bölgesinde ya da bilek açıkken
					var ayri := _bek_tum and (float(_sark_bek.get(y, 0.0)) > 0.0 or (et.size() > 0 and float(et[0]) > KOL_TAVAN - 0.03))
					tb_ham = _sark_taban_aci(y, sh, hip, up, fwd, dis, a + cp, cf, ch, ayri)
					et = _sark_tab[y]
					var hz := 0.0
					if not yur and v_on > -INF and tb_ham > -INF and _sark_saat - t_on > 0.02 and _sark_saat - t_on < 3.0 * TABAN_SURE:
						hz = clampf((tb_ham - v_on) / (_sark_saat - t_on), -TABAN_HIZ_EN, TABAN_HIZ_EN)
					et[_E_RT] = hz
					et[_E_TT] = _sark_saat
					et[_E_SW] = imw
					et[_E_SM] = imm
					tam = true
					if not yur:
						_sark_butce_n += 1
					_sark_red.erase(y)
				else:
					tb_ham = float(et[0])
					# Ayakta son tam tabanın hızı sürdürülür (inişte yarısı: taban inişi durursa el gövdeye girmesin)
					if not yur and tb_ham > -INF:
						var hz := float(et[_E_RT])
						# Bütçeden geri çevrilen kolun tabanı inmez (W19E4)
						if _sark_adil and _sark_red.has(y):
							hz = maxf(hz, 0.0)
						tb_ham += (hz if hz > 0.0 else 0.5 * hz) * clampf(gecen, 0.0, TABAN_SURE)
				tb = tb_ham
				if _sark_tavan and tb > KOL_TAVAN:
					tb = KOL_TAVAN + TAVAN_YUM * tanh((tb - KOL_TAVAN) / TAVAN_YUM)
			# Yumuşatılmış taban (ayakta; yürürken taban kendisi: yürüyüş yolu ölçülüp kabul edildi)
			var tbs := float(dur[7])
			if tb > -INF:
				tbs = tb if tbs == -INF or yur or not _sark_dinlen else lerpf(tbs, tb, 1.0 - exp(-dt / (TABAN_INIS_T if tb < tbs and _sark_inis else TABAN_YUMUSAT_T)))
			elif kac > 0.0 and not yur and _seyrek < 3 and tbs > DUR_KAC_ESIK - SARK_ORT:
				# W20 FX-D ÖNE KAÇIŞ: el gövdenin önüne çıktı, yakında gövde yok (taban kalktı): dinlenme yeri eski tabanda
				# donmasın, KAC_ESIK'e iner (gövdeye yeniden değerse taban iter)
				tbs = lerpf(tbs, DUR_KAC_ESIK - SARK_ORT, (1.0 - exp(-dt / KAC_INIS_T)) * kac)
			dur[7] = tbs
			# Dayanak: tabanın tepesini tutar (DAYANAK_YUK ile çıkar, DAYANAK_INIS ile iner); taban yokken yerinde
			# Yürürken: uyluk/kaftan tabanı adımda 1-3 kare tepe yapar; DAYANAK_YUK ile dayanak tepeye hiç ulaşmıyor (fatih R
			# tepe 0,205, dayanak 0,16-0,176), kolun içe salınımı tepeye denk gelince taban her adımda 2-2,5° itiyordu. Yürürken
			# dayanak tepeye hemen çıkar ve DAYANAK_TUT boyunca (bir adım döngüsünden uzun) inmez: kol önceki adımın tepesinde
			var ref := float(dur[0])
			if tb > -INF:
				if ref == -INF:
					ref = tb
				elif tb > ref:
					ref = tb if yur else minf(tb, ref + DAYANAK_YUK * dt)
				elif float(dur[5]) <= 0.0:
					ref = maxf(tb, ref - DAYANAK_INIS * dt)
				if yur and tb >= ref:
					dur[5] = DAYANAK_TUT
			dur[5] = maxf(float(dur[5]) - dt, 0.0)
			dur[0] = ref
			dur[4] = lerpf(float(dur[4]), a, 1.0 - exp(-dt / SARK_ORT_T))
			if ref > -INF:
				# Kolun ortası dayanağın SARK_ORT üstü (tavanın üstü yumuşak); klibin yana salınımı (açının kendi yürüyen
				# ortalamasına göre farkı) ortaya taşınır: üstte SARK_SAL, altta tabana (yoksa SARK_SAL) uzaklık kadar paya
				# yumuşak (x / sqrt(1 + x²): tanh gibi doymaz, salınımın tepesi düz çizgi olmaz). Kol gövdeye göre durur,
				# salınım kalır (p99 maks'a çivilenmez)
				# Yürüyüş ağırlığı (yw) YURU_GECIS'te değişir (kazanç, alt pay ve YURU_PAY tek karede değişmesin)
				var yw := move_toward(float(dur[6]), 1.0 if yur else 0.0, dt / YURU_GECIS)
				dur[6] = yw
				var orta := maxf(ref + SARK_ORT + YURU_PAY * yw, SARK_EN_ALT)
				if _sark_tavan and orta > KOL_TAVAN:
					orta = KOL_TAVAN + TAVAN_YUM * tanh((orta - KOL_TAVAN) / TAVAN_YUM)
				var x := (a - float(dur[4])) * lerpf(1.0, YURU_SAL, yw)
				# Yürürken taban adım adım gelip gider (uyluk/kaftan eli 2 karede 0 -> 0,2 rad iter): taban yokken alt pay
				# SARK_SAL olunca kol dayanağın altına sarkıyor, uyluk gelince taban tek karede 1-2,5° itiyordu (fatih R 27 kare
				# > 1,5°/kare). Yürürken alt pay dayanağa (tutulan tepe) göre
				var k := SARK_SAL
				if x < 0.0:
					var k0 := SARK_SAL if tb == -INF else maxf(orta - tb, 0.01)
					k = lerpf(k0, maxf(orta - maxf(tb, ref), 0.01), yw)
				var a_k := orta + x / sqrt(1.0 + (x / k) * (x / k))
				# Son açı da tavanın SARK_SAL üstüne yumuşak (en çok 16,6°): orta tavanın üstüne (TAVAN_YUM) çıkınca klibin dışa
				# salınımı onun da üstüne biniyordu (nihat2 R, Fatih R ve L k1 18,3-18,7°; ev1 "kol çok açık" 18,8). x / sqrt(1 + x²):
				# tanh'la Fatih L 35 kare tavanda çiviliydi (0,05° içinde). Ayakta (aşağıda) kullanılmaz: salınımı eziyordu
				if _sark_tavan and a_k > KOL_TAVAN:
					var uu := (a_k - KOL_TAVAN) / SARK_SAL
					a_k = KOL_TAVAN + SARK_SAL * uu / sqrt(1.0 + uu * uu)
				a_y = a_k
				if _sark_dinlen and tbs > -INF and yw < 1.0:
					# Ayakta: dinlenme yeri R (yumuşatılmış taban + SARK_ORT'a DINLENME_T ile; tavanın üstü yumuşak)
					var rt := tbs + SARK_ORT
					# W20 FX-D ÖNE KAÇIŞ: kaçış işlerken inen dinlenme yeri KAC_DIN_T'ye doğru hızlanır
					var din_t := DINLENME_T if kac <= 0.0 or rt >= float(dur[8]) else lerpf(DINLENME_T, KAC_DIN_T, kac)
					var rr := rt if float(dur[8]) == -INF else lerpf(float(dur[8]), rt, 1.0 - exp(-dt / din_t))
					dur[8] = rr
					if _sark_tavan and rr > KOL_TAVAN:
						rr = KOL_TAVAN + TAVAN_YUM * tanh((rr - KOL_TAVAN) / TAVAN_YUM)
					# Salınım: dinlenme yeri klip ortalamasının üstündeyse kazanç düşer (geniş giyside çift sayım yok); dışa ln
					# yumuşak, içe tabana yumuşak
					var xs := (a - float(dur[4])) / (1.0 + maxf(rr - float(dur[4]), 0.0) / SARK_SAL)
					var sw: float
					if xs >= 0.0:
						sw = SARK_SAL * log(1.0 + xs / SARK_SAL)
					else:
						var kl := maxf(rr - tbs, SARK_ALT)
						sw = xs / sqrt(1.0 + (xs / kl) * (xs / kl))
					# Taban iterken (tbs + SARK_ALT, salınımın bir kısmıyla: kaftana yaslanan el de nefesle oynar) düzgün büyük
					var q := tbs + SARK_ALT - rr + (0.5 * sw if sw >= 0.0 else 0.8 * SARK_ALT * tanh(sw / (0.8 * SARK_ALT)))
					var a_st := rr + 0.5 * (sw + q + sqrt((sw - q) * (sw - q) + SARK_EPS * SARK_EPS))
					var cs := maxf(KOL_SON, tbs + SARK_ALT + SARK_SAL)
					if a_st > cs:
						a_st = cs + SARK_SAL * log(1.0 + (a_st - cs) / SARK_SAL)
					# Ayakta -> yürüyüş yeri geçişi yürüyüş ağırlığının ilk yarısında (0,25 sn): ilk adımın kaftanı/uyluğu kola
					# yürüyüşe başlamadan 0,29 sn sonra değiyor; yw ile doğrusal geçişte kol yolun yarısındaydı, taban tek karede
					# 3,4° itiyordu (olc3/t15yA fatih L t 3,29; HEAD 2,5)
					a_y = lerpf(a_st, a_k, smoothstep(0.0, YURU_YER_W, yw) if _sark_yuruyer else yw)
			elif a > 0.0:
				# El gövdenin önünde/arkasında (aynı derinlikte gövde yok, dayanak yok) ya da taban kapalı: w18 A tavanı. Omuz
				# ötelemesi kadar içe kaydırılır (klibin salınımı korunur), model başına tavanın üstü yumuşak
				var en := _sark_en_hesap(y, z)
				a_y = maxf(a - (KOL_SARK_EN - en), 0.0)
				if a_y > en:
					a_y = en + SARK_YUM * tanh((a_y - en) / SARK_YUM)
		if slw > 0.0 and gerek > 0.0:
			# W19 FX-B: salınan kolun yeri salınımın kendisi (a). Ayakta tutulan dayanak (yürüyüşe 9-10° taşınıyordu: iz
			# olc/iz1.log biz_erkek4 R ref 9,8°, yürüyüşte taban 0-4° iken kol 13-16°) ve YURU_PAY kolu A-pozunda tutuyordu.
			# Gövde tabanı yumuşak alt sınır: yükselen taban hemen, inen TABAN_INIS_T ile, yokken SALLA_TABAN_INIS ile söner
			var ft := float(_sl_taban.get(y, -INF))
			if tb > -INF:
				ft = tb if ft == -INF or tb > ft else lerpf(ft, tb, 1.0 - exp(-dt / TABAN_INIS_T))
			elif ft > -INF:
				ft = ft - (SALLA_TABAN_BOS if _fxf else SALLA_TABAN_INIS) * dt if ft > a - 0.2 else -INF      # W20 FX-F: gövde yok
			_sl_taban[y] = ft
			var a_m := a
			if ft > -INF:
				var ab := ft + SARK_ALT
				a_m = 0.5 * (a + ab + sqrt((a - ab) * (a - ab) + SARK_EPS * SARK_EPS))
			a_y = lerpf(a_y, a_m, slw)
		elif _fxb:
			_sl_taban.erase(y)
		var c := (a_y - a) * gerek
		if sur and _sark_hiz:
			# W19E4: klibin kendi açı değişimi sınıra yalnız gerek sabitken ya da düzeltme sönerken eklenir. Gerek değişirken
			# (konuşma sonu katman 2 -> 1 karışımı, tepki sonu SARK_RAMPA, kol inerken kol_g) karışımın / klibin büyük açı
			# değişimi düzeltmeyi tek karede devreye sokuyor, ikisi aynı yöne ekleniyordu: ev3 konuşma sonu tek kare bilek
			# HEAD en çok 13,8 -> 18,0 cm (asker L abd -26,9 -> -10,7°, HEAD -15,5), tepki sonu sarkıtma +3..+10 cm
			var m := DUZ_HIZ * dt
			var g_on := float(dur[13]) if dur.size() > 13 else gerek
			if not _sark_gec or absf(gerek - g_on) < 1e-3 or absf(c) <= absf(float(dur[1])):
				m += absf(a - float(dur[2]))
			c = clampf(c, float(dur[1]) - m, float(dur[1]) + m)
		# Taban sert alt sınır, hız sınırından sonra (el gövdeye girmez); ayakta TABAN_TOL payıyla (önbellek basamağı kolu çivilemesin)
		if tb > -INF:
			var tol := TABAN_TOL * (1.0 - float(dur[6])) if _sark_dinlen else 0.0
			c = maxf(c, (tb - tol - a) * gerek)
		if not (_fxd0 or _kac0) and not yur and float(dur[6]) < KAC_YW and gerek > 0.5 and _seyrek < 3:
			# W20 FX-D ÖNE KAÇIŞ denetçisi: son omuz->bilek koronal açısı (a + c) KAC_ESIK'i aşıyorsa pay artar, KAC_BANT altına
			# inince azalır (arada tutulur: taban her güncellemede kolun varacağı yerde okunur, salınım payı oynatmasın)
			var ke := a + c - DUR_KAC_ESIK
			# W20 FX-D KAÇIŞ KATMANI: yalnız saf katmanda, o katmanın payı (karışımda ölçülen açı iki pozun karışımı)
			var kk := y
			var saf := true
			if not _kackat0:
				kk = y if w2a < 0.5 else y + "2"
				saf = w2a <= KACK_SAF or w2a >= 1.0 - KACK_SAF
			var kv := float(_fxd_kac.get(kk, 0.0)) if not _kackat0 else kac
			if ke > 0.0:
				kv = minf(kv + KAC_HIZ * dt * minf(ke / KAC_OLC, 1.0), 1.0)
			elif ke < -KAC_BANT:
				var eb := (-ke - KAC_BANT) / KAC_OLC
				kv = maxf(kv - KAC_DUS * dt * minf(eb, 1.0) - (0.0 if _kackat0 else KAC_DUS2 * dt * clampf(eb - 1.0, 0.0, 1.0)), 0.0)
			if saf:
				_fxd_kac[kk] = kv
			if _kackat0:
				kac = kv
		# Bilek açılımı hedefi (TÜMLEYEN): tam tabanda parmak tabanı son kol açısının üstündeyse kaldıraç oranıyla eklenir; yalnız
		# tavan kırparken artar
		if tam and _bek_tum:
			var et2: Array = _sark_tab[y]
			var pt := float(et2[_E_PT])
			var bh := 0.0
			if pt > -INF and float(et2[_E_LEV]) > 0.0:
				var e := pt - (a + c)
				if e > 0.0:
					e *= smoothstep(0.0, 0.01, tb_ham - tb)
				bh = clampf(float(_sark_bek.get(y, 0.0)) + e * float(et2[_E_LEV]) * BILEK_TAB_K, 0.0, BILEK_TAVAN_EK)
			dur[9] = bh
		dur[1] = c
		dur[2] = a
		dur[3] = kare
		if dur.size() > 13:
			dur[13] = gerek
		_sark_dur[y] = dur
		# Yazım (yerel dönüşler; omuz dönüşü ön kol ve el yerelini değiştirmez). Düzeltmeler ebeveyn çerçevesinde de saklanır
		# (dur[10..12]; hafif güncelleme yerel animasyon pozunun önüne çarpar)
		dur[10] = null
		dur[11] = null
		dur[12] = null
		if absf(c) > 1e-5 or absf(ps) > 1e-5 or tw > 0.0:
			var par := skel.get_bone_parent(kem[0])
			var pq := skel.get_bone_global_pose(par).basis.orthonormalized().get_rotation_quaternion() if par >= 0 else Quaternion.IDENTITY
			yaz.append([kem[0], (pq.inverse() * (Quaternion(eks, c) * q0)).normalized()])
			# W19 FX-A: q0 öne dönüşü içerir; hafif güncellemede ebeveyn çerçevesinde öne dönüş de (W20 FX-D: üst kolun iç dönüşü de)
			dur[10] = (pq.inverse() * Quaternion(eks, c) * qtw * pqs * pq).normalized()
		if r1 != Quaternion.IDENTITY:
			yaz.append([kem[1], (q0.inverse() * (r1 * q1)).normalized()])
			dur[11] = (q0.inverse() * r1 * q0).normalized()
		if rw != Quaternion.IDENTITY:
			yaz.append([kem[2], ((r1 * q1).inverse() * (rh * q2)).normalized()])
			dur[12] = ((r1 * q1).inverse() * rw * (r1 * q1)).normalized()
	for w: Array in yaz:
		skel.set_bone_pose_rotation(w[0], w[1])


## W19E4: ayakta kolun tam taban isteği bütçeye sığıyor mu (adil sıra; TABAN_ZORLA muafiyeti)
func _sark_butce_izin(y: String, gecen: float) -> bool:
	if not _sark_adil:
		return _sark_butce_n < TABAN_BUTCE
	var onc := _sark_red.has(y)
	var izin := gecen >= TABAN_ZORLA
	if not izin:
		if onc:
			izin = _sark_butce_n < TABAN_BUTCE
		else:
			izin = _sark_butce_n + maxi(_sark_bekle_once - _sark_bekle_hizmet, 0) < TABAN_BUTCE
	if izin:
		if onc:
			_sark_bekle_hizmet += 1
	elif not onc:
		_sark_red[y] = true
		_sark_bekle_simdi += 1
	else:
		_sark_bekle_simdi += 1
	return izin


## W19E: kolun sabit bilgisi (zincir sözlüğünde önbellek): [yan harfi, el, ön kol, orta parmak kökü, işaret kökü, serçe kökü]
func _sark_kol_bilgi(z: Dictionary) -> Array:
	var y := skel.get_bone_name(z["kem"][0]).substr(0, 1)
	var kb := [y, int(_b.get(y + "_Hand", -1)), int(_b.get(y + "_Forearm", -1)), int(_b.get(y + "_Middle1", -1)),
		int(_b.get(y + "_Index1", -1)), int(_b.get(y + "_Pinky1", -1)), y + "r1", y + "rw", y + "2"]
	z["s3"] = kb
	return kb


## Model başına yumuşak tavan (rad): bilek kalça/bacak/etek dış yüzüne (deri profilinden, bilek yüksekliğinin ±5 cm'sinde en
## geniş) kol yarıçapı + SARK_PAY olacak açı. Omuz _omuz_genislet ötelemesiyle (dinlenmede); kişi başına bir kez.
func _sark_en_hesap(y: String, z: Dictionary) -> float:
	if _sark_en.has(y):
		return _sark_en[y]
	var o := _sark_profil()
	var ws: float = o["ws"]
	var L := float(z["a"]) + float(z["b"])
	var omuz := func(yy: String) -> Vector3:
		var ua := skel.find_bone(yy + "_Upperarm")
		var par := skel.get_bone_parent(ua)
		return skel.get_bone_global_rest(par) * skel.get_bone_pose_position(ua) if par >= 0 else skel.get_bone_global_rest(ua).origin
	var sh: Vector3 = omuz.call(y)
	var sh2: Vector3 = omuz.call("R" if y == "L" else "L")
	var hip0: Vector3 = o["hip0"]
	var upv: Vector3 = o["upv"]
	var L_sw := L * 0.97
	var h_w := (sh - hip0).dot(upv) - L_sw
	var lat := ((sh - sh2) - upv * (sh - sh2).dot(upv)).length() * 0.5
	var dis_uc := -1e9
	for dh in [-0.05, -0.025, 0.0, 0.025, 0.05]:
		dis_uc = maxf(dis_uc, _sark_dis(o, h_w + dh / ws, 0.0))
	var a := KOL_SARK_EN
	if dis_uc > -1e8:
		a = asin(clampf((dis_uc + float(o["r_%s_w" % y]) + SARK_PAY / ws - lat) / L_sw, -0.5, 0.5))
	_sark_en[y] = clampf(a, -0.05, KOL_SARK_EN)
	return _sark_en[y]


## Dinlenme derisinden gövde profili (model ve EN başına bir kez, önbellekli): kalçaya göre yükseklik x derinlik ızgarasında
## iki yanın dış ucu (gövde kemikleri / gövde + bacak + etek) ve kolun dirsek/bilek kesit yarıçapı. İki yan simetrik (yanal
## mutlak değer): tek yandaki kılıf/kese/kuşak ucu bir kolu açmasın.
## W19E: anahtar (_sark_anahtar) görünür deri ağlarını ve dünya ölçeğini de kapsar; profil diskte de (user://, PROF_SURUM):
## ev2 gec ölçüsünde yeni model türünün ilk kişisi profil kurulumunda (bütün köşeler GDScript'te) +40-57 ms takılıyordu.
## GDERI_AG0=1 ya da GDERI_SARKDISK0=1: disk önbelleği yok
func _sark_profil() -> Dictionary:
	var key := _sark_anahtar()
	if _sark_prof.has(key):
		_sark_o = _sark_prof[key]
		return _sark_o
	var disk := not OS.has_environment("GDERI_AG0") and not OS.has_environment("GDERI_SARKDISK0")
	# W20 FX-A: KUMAS_KOL_PAY profilin içeriğini değiştirir: GDERI_FX3A0 yolda da olmalı (bayraklı koşunun yazdığı profil bayraksız
	# koşuda okunuyor, biz_kadin2'nin kolu 2,5 yerine 11° açılıyordu)
	var yol := _ag_yol("sark|" + ("fx3a0|" if _fx3a0 else ("ucg|" if _ucgen else "kum|")) + key).get_basename() + ".prof"
	if disk and FileAccess.file_exists(yol):
		var f := FileAccess.open(yol, FileAccess.READ)
		var v: Variant = f.get_var() if f else null
		if v is Dictionary and int((v as Dictionary).get("prof_surum", -1)) == PROF_SURUM:
			var od: Dictionary = v
			od["bel"] = {}
			_sark_prof[key] = od
			_sark_o = od
			return od
	var ws := maxf(_dunya_olcek(), 0.01)     # model birimi -> m
	var hip0: Vector3 = (_grest[_hip_i] as Transform3D).origin
	var lo := (_grest[_b["L_Upperarm"]] as Transform3D).origin
	var ro := (_grest[_b["R_Upperarm"]] as Transform3D).origin
	var skel_inv0 := skel.global_transform.affine_inverse()
	var upv := (skel_inv0.basis * rig.body.global_basis.y).normalized()
	var ileri := (skel_inv0.basis * rig.body.global_basis.z).normalized()
	var yan := lo - ro
	yan -= upv * yan.dot(upv) + ileri * yan.dot(ileri)
	yan = yan.normalized()
	var izg := {}
	var hb := 0.01 / ws
	var zb := 0.02 / ws
	var kolr := {"L_w": [], "R_w": []}
	# W19E: taban örnekleri (_sark_taban_aci). Kol: ön kolun bilek ucu, el ve parmak köşeleri, baskın kemiğin yerelinde
	# ORNEK_VOX hücresi başına eksenden en uzak köşe, 3 boy kuşağıyla (bilek, avuç, parmak). Gövde: o yandaki kalça, bacak ve
	# etek köşeleri, DERİ GRUBU başına grubun dinlenme çerçevesinde yükseklik x derinlik hücresi başına en dış köşe (sorguda
	# kol örneği grubun karışık dinlenme çerçevesine geri taşınır: yürürken salınan uyluğun ve kaftan eteğinin elin yanındaki
	# noktaları bulunur; ev1: kalçaya göre dinlenme anahtarlı tek ızgarada yürüyüşte tam hesabın %0-49'unda gövde yoktu)
	var orn := {}
	var tab := {}
	var gozk := {}
	for yy in ["L", "R"]:
		if _b.has(yy + "_Forearm") and _b.has(yy + "_Hand") and _b.has(yy + "_Middle1"):
			gozk[yy] = _goz_duzlem(yy)
		if _b.has(yy + "_Forearm") and _b.has(yy + "_Hand"):
			var e0 := skel.get_bone_global_rest(_b[yy + "_Forearm"]).origin
			var h0 := skel.get_bone_global_rest(_b[yy + "_Hand"]).origin
			var axl := (h0 - e0).normalized()
			var e1 := axl.cross(ileri).normalized()
			orn[yy] = {"e": e0, "h": h0, "ax": axl, "L": e0.distance_to(h0), "e1": e1, "e2": axl.cross(e1), "kol": {}, "gov": {}}
	for c in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null or not mi.visible:
			continue
		var skin := mi.skin
		var bt: Array = []
		var bn: Array = []
		var bix: Array = []
		for b in skin.get_bind_count():
			var bi := skin.get_bind_bone(b)
			if bi < 0:
				bi = skel.find_bone(skin.get_bind_name(b))
			bn.append(skel.get_bone_name(bi) if bi >= 0 else "")
			bix.append(bi)
			bt.append(skel.get_bone_global_rest(bi) * skin.get_bind_pose(b) if bi >= 0 else Transform3D())
		var bkol := PackedFloat32Array()      # W20 FX-A: bağın kol zincirinde olması (üst kol, ön kol, el)
		for nm: String in bn:
			bkol.append(1.0 if (nm.begins_with("L_") or nm.begins_with("R_")) and (nm.contains("Upperarm") or nm.contains("Forearm") \
					or nm.ends_with("Hand")) else 0.0)
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if not (arr[Mesh.ARRAY_BONES] is PackedInt32Array):
				continue
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var bpv := bo.size() / maxi(v.size(), 1)
			if bpv == 0:
				continue
			var ugrp: Array = []      # W20 FX-A UZUN ÜÇGEN: gövde köşesinin deri grubu (null: gövdenin değil), dinlenmede yeri
			var uyer := PackedVector3Array()
			if _ucgen:
				ugrp.resize(v.size())
				uyer.resize(v.size())
			var gyer := PackedVector3Array()      # görünen eksen (_goz_kesit): kol köşesinin dinlenmedeki yeri ve sınıfı
			var gsin := PackedByteArray()
			gyer.resize(v.size())
			gsin.resize(v.size())
			for k in v.size():
				var p := Vector3.ZERO
				var enw := -1.0
				var enn := ""
				var enb := -1
				var w2 := 0.0
				var b2 := -1
				var kolp := 0.0      # W20 FX-A: kol zincirinin payı
				for j in bpv:
					var w := we[k * bpv + j]
					if w <= 0.0:
						continue
					p += ((bt[bo[k * bpv + j]] as Transform3D) * v[k]) * w
					kolp += w * bkol[bo[k * bpv + j]]
					if w > enw:
						w2 = enw
						b2 = enb
						enw = w
						enn = bn[bo[k * bpv + j]]
						enb = bix[bo[k * bpv + j]]
					elif w > w2:
						w2 = w
						b2 = bix[bo[k * bpv + j]]
				if (enn.begins_with("L_") or enn.begins_with("R_")) and (enn.contains("Forearm") or enn.ends_with("Hand") \
						or (_parmak_kemigi(enn) and not enn.contains("Thumb"))):
					gyer[k] = p
					gsin[k] = (0 if enn.begins_with("L_") else 2) + (1 if enn.contains("Forearm") else 2)
				if (enn.begins_with("L_") or enn.begins_with("R_")) and orn.has(enn.substr(0, 1)) \
						and (enn.ends_with("Hand") or enn.contains("Forearm") or _parmak_kemigi(enn)):
					var ko: Dictionary = orn[enn.substr(0, 1)]
					var rv: Vector3 = p - (ko["e"] as Vector3)
					var tw: float = rv.dot(ko["ax"]) / float(ko["L"])
					if tw > 0.8:
						rv -= (ko["ax"] as Vector3) * rv.dot(ko["ax"])
						# Kuşak: 0 bilek (ön kol ucu), 1 avuç (el kemiği), 2 parmak (başparmak dahil: avucun önünde gövdeye bakan
						# başparmak ucu avuç kuşağındaydı, Fatih R'de kaftan eteğine değip kolu 22-25°'ye açıyordu)
						var kus := 2 if _parmak_kemigi(enn) or tw >= 1.35 else (0 if tw < 1.0 else 1)
						var rr := rv.length()
						var kk: Dictionary = ko["kol"]
						var lp := skel.get_bone_global_rest(enb).affine_inverse() * p
						var dk := Vector4i(enb, int(floor(lp.x * ws / ORNEK_VOX)), int(floor(lp.y * ws / ORNEK_VOX)), int(floor(lp.z * ws / ORNEK_VOX)))
						if rr * ws < (SARK_YEN if kus == 0 else 0.12) and (not kk.has(dk) or float(kk[dk][0]) < rr):
							kk[dk] = [rr, enb, lp, kus]
				if enn == "" or enn.begins_with("Head") or enn.begins_with("Neck") or _parmak_kemigi(enn) or enn.ends_with("Hand"):
					continue
				if (enn.begins_with("L_") or enn.begins_with("R_")) and (enn.contains("Upperarm") or enn.contains("Forearm") or enn.contains("Clavicle")):
					# Bilek kesit yarıçapı: dinlenmede ön kolun bilek ucundaki köşelerin kemik eksenine uzaklığı
					if enn.contains("Forearm"):
						var yy := enn.substr(0, 2)
						var e := (_grest[_b[yy + "Forearm"]] as Transform3D).origin
						var h := (_grest[_b[yy + "Hand"]] as Transform3D).origin
						var tw := (p - h).dot((h - e).normalized())
						if tw > -0.15 * e.distance_to(h) and tw < 0.02 * e.distance_to(h):
							(kolr[yy.substr(0, 1) + "_w"] as Array).append((p - Geometry3D.get_closest_point_to_segment(p, e, h)).length())
					continue
				# W20 FX-A: kolla birlikte taşınan kumaş (koldan sarkan şal ucu, pelerin kenarı) kolu itmez, kol onu taşır: taban değil.
				# Onarılmış biz_kadin2'de (tools/model/kumas_sarkit.py) uyluk yanında sarkan şal uçları kolu 14-17° yana itiyordu
				if kolp >= KUMAS_KOL_PAY and not _fx3a0:
					continue
				if _ucgen:
					ugrp[k] = _sark_grup(enb, enw, b2, w2, tab)
					uyer[k] = p
				var d := p - hip0
				var q := Vector3(d.dot(upv), absf(d.dot(yan)), d.dot(ileri))
				var key2 := Vector2i(int(floor(q.x / hb)), int(floor(q.z / zb)))
				izg[key2] = maxf(float(izg.get(key2, -1e9)), q.y)
				var gy := "L" if d.dot(yan) > 0.0 else "R"
				if orn.has(gy) and q.x * ws > -0.6 and q.x * ws < 0.15 and enb >= 0:
					var gk := Vector2i(int(floor(q.x * ws / TABAN_HB)), int(floor(q.z * ws / TABAN_ZB)))
					var gg: Dictionary = (orn[gy]["gov"] as Dictionary).get_or_add(_sark_grup(enb, enw, b2, w2, tab), {})
					if not gg.has(gk) or float(gg[gk][0]) < q.y * ws:
						gg[gk] = [q.y * ws, p]
			if _ucgen and arr[Mesh.ARRAY_INDEX] is PackedInt32Array:
				_sark_ucgen(arr[Mesh.ARRAY_INDEX], uyer, ugrp, bo, we, bpv, bix, [hip0, upv, ileri, yan, ws, hb, zb], izg, orn, tab)
			if arr[Mesh.ARRAY_INDEX] is PackedInt32Array:
				_goz_kesit(arr[Mesh.ARRAY_INDEX], gyer, gsin, gozk, ws)
	var o := {"ws": ws, "hip0": hip0, "upv": upv, "izg": izg, "hb": hb, "zb": zb, "bel": {}}
	# Dinlenme iskelet uzayından dinlenme anahtarına (m): yükseklik, ileri, yan
	var f0b := Basis(upv * ws, ileri * ws, yan * ws).transposed()
	var f0 := Transform3D(f0b, -(f0b * hip0))
	for yy in orn:
		# Kol örnekleri kemik başına (yerel noktalar, kuşak): kol2 elin altı (bilek çevresinde taşınır; kare başı el kemiği
		# yerelinden), kol1 ön kolun altı (dirsek çevresinde)
		var kg := {}
		for e: Array in (orn[yy]["kol"] as Dictionary).values():
			var b: int = e[1]
			if not kg.has(b):
				kg[b] = [[], []]
			(kg[b][0] as Array).append(e[2])
			(kg[b][1] as Array).append(e[3])
		var k1: Array = []
		var k2: Array = []
		for b: int in kg:
			var g := [b, PackedVector3Array(kg[b][0]), PackedInt32Array(kg[b][1])]
			if _ata_mi(b, _b[yy + "_Hand"]):
				k2.append(g)
			elif _ata_mi(b, _b[yy + "_Forearm"]):
				k1.append(g)
		o["kol1_" + yy] = k1
		o["kol2_" + yy] = k2
		# Gövde DERİ GRUBU başına ALAN (_sark_alan): grup = baskın iki kemik ve aralarındaki ağırlık (üçte bir adımla; bükülme
		# kemikleri asıl kemiğine katılır). Kalça/etek köşeleri çoğunlukla Spine01 ile uyluk arasında %50-75 karışık (asker
		# 200+ köşe): tek baskın kemikle katı taşınınca yürürken uyluk 20° salındığında etek noktası 4 cm yanlış derinlikte
		# kalıyor, taban 4,5 cm eksik çıkıyor, elin %20-38'i kaftandaydı (olc2/t6yA). Grubun dinlenme çerçevesinde (yükseklik,
		# ileri) hücre merkezlerinde gövdenin o yandaki en dış yeri (m), TABAN_EGIM düşüşüyle TABAN_ERIS'e dek genleşmiş
		# Küçük grup (GRUP_EN_AZ hücreden az) en yakın büyük gruba katılır: aynı kemik çiftinin öbür ağırlığı, yoksa ağır yanın
		# kemiğinin tek grubu (kare başı grup sayısı: maliyet)
		var gd: Dictionary = orn[yy]["gov"]
		var kl := gd.keys()
		kl.sort_custom(func(p: Vector3i, q: Vector3i) -> bool: return (gd[p] as Dictionary).size() < (gd[q] as Dictionary).size())
		for gk: Vector3i in kl:
			var gg: Dictionary = gd[gk]
			if gg.size() >= GRUP_EN_AZ or gk.x == gk.y:
				continue
			var aday := [Vector3i(gk.x, gk.y, 3 - gk.z), Vector3i(gk.y, gk.y, 0) if gk.z == 2 else Vector3i(gk.x, gk.x, 0),
				Vector3i(gk.x, gk.x, 0) if gk.z == 2 else Vector3i(gk.y, gk.y, 0)]
			for c: Vector3i in aday:
				if c != gk and gd.has(c) and (gd[c] as Dictionary).size() >= GRUP_EN_AZ:
					var hg: Dictionary = gd[c]
					for hk: Vector2i in gg:
						if not hg.has(hk) or float(hg[hk][0]) < float(gg[hk][0]):
							hg[hk] = gg[hk]
					gd.erase(gk)
					break
		var sg := 1.0 if yy == "L" else -1.0
		var gl: Array = []
		for gk: Vector3i in gd:
			var gg: Dictionary = gd[gk]
			var mrk := Vector3.ZERO
			for hk: Vector2i in gg:
				mrk += gg[hk][1] as Vector3
			mrk /= float(gg.size())
			var rad := 0.0
			for hk: Vector2i in gg:
				rad = maxf(rad, (gg[hk][1] as Vector3).distance_to(mrk))
			var al := _sark_alan(gg)
			# Dinlenme iskelet uzayından alan dizinine: (yükseklik / hücre - h0 - 0,5, ileri / hücre - z0 - 0,5, yan x o yan)
			var qd := Transform3D(Basis.from_scale(Vector3(1.0 / TABAN_HB, 1.0 / TABAN_ZB, sg)),
				Vector3(-float(al[0]) - 0.5, -float(al[2]) - 0.5, 0.0))
			# Grup dizisi (_G_*): kemikler, ağırlık, dinlenmelerinin tersi, merkez (dinlenme), yarıçap (m), dizin dönüşümü,
			# alan, satır tepesi, nz, nh, yükseklik aralığı (m), en dış değer
			gl.append([gk.x, gk.y, float(gk.z) / 3.0, skel.get_bone_global_rest(gk.x).affine_inverse(),
				skel.get_bone_global_rest(gk.y).affine_inverse(), mrk, rad * ws, qd * f0, al[4], al[5], al[3], al[1], al[6], al[7]])
		o["gov_" + yy] = gl
	for kk in kolr:
		# Kesitin ortancası (koltuk altı/gövde köşeleri dilime girebildiği için 12 cm üstü atılır). W19E: en çok SARK_YEN
		# (geniş yen/kolluk dış şişkinliği tavanı açmasın; değmeyi her kare taban örnekleri denetler)
		var a: Array = (kolr[kk] as Array).filter(func(x): return x * ws < 0.12)
		a.sort()
		o["r_" + kk] = minf(float(a[a.size() / 2]) if a.size() > 5 else 0.04 / ws, SARK_YEN / ws)
	for yy: String in gozk:
		o["goz_" + yy] = _goz_eksen(yy, gozk[yy], ws)
	if disk and not IceIz.yeni("res://assets/models/g/kadro/%s.glb" % ad):
		o["prof_surum"] = PROF_SURUM
		DirAccess.make_dir_recursive_absolute(AG_DIZIN)
		var f := FileAccess.open(yol, FileAccess.WRITE)
		if f:
			f.store_var(o)
			f.close()
	_sark_prof[key] = o
	_sark_o = o
	return o


## Kol/el ekibi GÖRÜNEN BİLEK (kör tur a1/a2: Fatih, Nihat, Hikmet, Rıza "el bilekten geriye kırık"). Ölçü (kadro, dinlenme pozu):
## Tripo'nun el kemiği (Hand -> Middle1) görünen elden 2-44°, ön kol kemiği görünen ön koldan 0-39° sapıyor, yana ve modele göre
## değişerek. Bilek düzeltmesi kemiğe göre 7° yapıyordu, göz 30-40° görüyordu (Fatih). Eksenler artık ağın gerçek kesitlerinin
## ortasından: ön kolda 5, elde 4 düzlem. Geniş yende (yarı en > GOZ_YEN) ön kol ekseni kemikte kalır. GDERI_BILEKGOZ0=1: eskisi
static var BILEK_GOZ := not OS.has_environment("GDERI_BILEKGOZ0")
const GOZ_ONKOL := [0.55, 0.65, 0.75, 0.86, 0.96]
const GOZ_EL := [0.1, 0.3, 0.6, 0.9]
const GOZ_YEN := 0.085      # m
const GOZ_EN := 25.0        # derece: kemikten en çok (ön kol; el 1,6 katı)

## Düzlemler: [nokta, normal, e1, e2, en az, en çok (e1, e2 üzerinde), sınıf]
func _goz_duzlem(yy: String) -> Array:
	var o := func(n: String) -> Vector3: return skel.get_bone_global_rest(_b[yy + n]).origin
	var e: Vector3 = o.call("_Forearm")
	var h: Vector3 = o.call("_Hand")
	var m: Vector3 = o.call("_Middle1")
	var l: Array = []
	for i in GOZ_ONKOL.size() + GOZ_EL.size():
		var el := i >= GOZ_ONKOL.size()
		var a := h if el else e
		var b := m if el else h
		var n := (b - a).normalized()
		var e1 := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		l.append([a.lerp(b, GOZ_EL[i - GOZ_ONKOL.size()] if el else GOZ_ONKOL[i]), n, e1, n.cross(e1), Vector2.INF, -Vector2.INF, 2 if el else 1])
	return l


func _goz_kesit(ix: PackedInt32Array, yer: PackedVector3Array, sinif: PackedByteArray, gozk: Dictionary, ws: float) -> void:
	for t in range(0, ix.size() - 2, 3):
		var s0 := sinif[ix[t]]
		if s0 == 0 or sinif[ix[t + 1]] == 0 or sinif[ix[t + 2]] == 0:
			continue
		var yy := "L" if s0 <= 2 else "R"
		if not gozk.has(yy) or (sinif[ix[t + 1]] <= 2) != (s0 <= 2) or (sinif[ix[t + 2]] <= 2) != (s0 <= 2):
			continue
		var s1 := maxi(maxi(s0, sinif[ix[t + 1]]), sinif[ix[t + 2]]) - (0 if s0 <= 2 else 2)
		var s2 := mini(mini(s0, sinif[ix[t + 1]]), sinif[ix[t + 2]]) - (0 if s0 <= 2 else 2)
		for d: Array in gozk[yy]:
			if s1 != int(d[6]) or s2 != s1:      # el düzleminde yalnız el, ön kol düzleminde yalnız ön kol üçgeni
				continue
			var u: Array[float] = [0.0, 0.0, 0.0]
			for j in 3:
				u[j] = (yer[ix[t + j]] - (d[0] as Vector3)).dot(d[1])
			for j in 3:
				var a := u[j]
				var b := u[(j + 1) % 3]
				if (a < 0.0) == (b < 0.0):
					continue
				var q := yer[ix[t + j]].lerp(yer[ix[t + (j + 1) % 3]], a / (a - b)) - (d[0] as Vector3)
				if q.length() * ws > 0.2:
					continue
				var p := Vector2(q.dot(d[2]), q.dot(d[3]))
				d[4] = (d[4] as Vector2).min(p)
				d[5] = (d[5] as Vector2).max(p)


## Dönen: [ön kol yakın (ForearmTwist01 yerelinde), uzak (ForearmTwist02 yerelinde), el ekseni (Hand yerelinde)]; ölçülemezse kemik
func _goz_eksen(yy: String, l: Array, ws: float) -> Array:
	var g := func(n: String) -> Transform3D: return skel.get_bone_global_rest(_b[yy + n])
	var e: Vector3 = (g.call("_Forearm") as Transform3D).origin
	var h: Vector3 = (g.call("_Hand") as Transform3D).origin
	var m: Vector3 = (g.call("_Middle1") as Transform3D).origin
	var orta: Array = []
	var yen := 0.0
	for d: Array in l:
		if (d[4] as Vector2).x > 1e8:
			orta.append(null)
			continue
		var c := ((d[4] as Vector2) + (d[5] as Vector2)) * 0.5
		orta.append((d[0] as Vector3) + (d[2] as Vector3) * c.x + (d[3] as Vector3) * c.y)
		if int(d[6]) == 1:
			yen = maxf(yen, ((d[5] as Vector2) - (d[4] as Vector2)).length() * 0.35 * ws)
	var ort := func(a: Array) -> Variant:
		a = a.filter(func(x): return x != null)
		return null if a.is_empty() else a.reduce(func(x, y): return x + y) / float(a.size())
	var yk: Variant = ort.call(orta.slice(0, 2))
	var uz: Variant = ort.call(orta.slice(3, 5))
	if yk == null or uz == null or yen > GOZ_YEN:
		yk = e.lerp(h, 0.6)
		uz = e.lerp(h, 0.91)
	var fo := _goz_sinir((uz as Vector3) - (yk as Vector3), h - e, deg_to_rad(GOZ_EN))
	uz = (yk as Vector3) + fo
	var ek := m - h
	var bas: Variant = orta[5] if orta[5] != null else orta[6]
	if bas != null and orta[8] != null:
		ek = _goz_sinir((orta[8] as Vector3) - (bas as Vector3), m - h, deg_to_rad(GOZ_EN * 1.6))
	var t1 := "_ForearmTwist01" if _b.has(yy + "_ForearmTwist01") else "_Forearm"
	var t2 := "_ForearmTwist02" if _b.has(yy + "_ForearmTwist02") else t1
	return [(g.call(t1) as Transform3D).affine_inverse() * (yk as Vector3), (g.call(t2) as Transform3D).affine_inverse() * (uz as Vector3),
		((g.call("_Hand") as Transform3D).basis.inverse() * ek).normalized(), _b[yy + t1], _b[yy + t2], _b[yy + "_Hand"]]


static func _goz_sinir(a: Vector3, k: Vector3, en: float) -> Vector3:
	var x := k.angle_to(a)
	if x <= en:
		return a
	return Quaternion(k.cross(a).normalized(), en) * k.normalized() * a.length()


## Şimdiki pozda (iskelet) görünen el ve ön kol yönü; [] ölçü yok
func _goz_yon(y: String) -> Array:
	var g: Array = _sark_o.get("goz_L" if y == "L" else "goz_R", []) if BILEK_GOZ else []
	if g.is_empty():
		return []
	return [(skel.get_bone_global_pose(g[5]).basis * (g[2] as Vector3)).normalized(),
		(skel.get_bone_global_pose(g[4]) * (g[1] as Vector3) - skel.get_bone_global_pose(g[3]) * (g[0] as Vector3)).normalized()]


## W19E: profil anahtarı: model, EN, dünya ölçeği (profil eşikleri metre), GLB imzası, ağı değiştiren giydirme geçişleri
## (_etek_agirlik anahtarındakiler) ve görünür deri ağları (ad, yüzey köşe sayıları). ev2: "ad|EN" anahtarı yalnız görünür
## ağlardan kuruluyordu, aynı modelin başka görünür ağlı kişisi ilkinin profilini alıyordu
const PROF_SURUM := 2      # 2: goz_L, goz_R (görünen el ve ön kol ekseni)

func _sark_anahtar() -> String:
	var s := "%s|%.3f|%.4f|%s|%d|%d|%d|%.3f|%.3f|%d" % [ad, en_carpan(), maxf(_dunya_olcek(), 0.01), _glb_imza(ad),
		int(etekli(ad) and not OS.has_environment("GDERI_ETEK0")), int(Yuz.agiz_dar(ad)), int(not OS.has_environment("GDERI_EL0")),
		_el_k, _bas_k, int(_basparmak_acik())]
	if _dik_d > 0.0:
		s += "|dik%.4f" % _dik_d      # G37: profil onarılmış dinlenme pozundan
	for c in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null or not mi.visible:
			continue
		s += "|" + str(mi.name)
		for si in mi.mesh.get_surface_count():
			s += ":%d" % mi.mesh.surface_get_array_len(si)
	return s


## W20 FX-A UZUN ÜÇGEN: gövde üçgenlerinin içi yan profile (izg) ve deri gruplarının alanına (orn[yan]["gov"]) işlenir. Her TABAN_HB
## yükseklik satırında üçgenin yatay kesiti, kesit boyunca TABAN_ZB adımla (hücre başına bir örnek: ince uzun üçgende de az). Köşeler
## aynı gruptaysa satır da onda; değilse üç satırda bir, kesitin ortasında köşelerin ağırlıklarından ara değerle (köşedeki kural).
## Yeni grup açılmaz (_sark_es_grup): sorgu maliyeti grup sayısıyla artar
func _sark_ucgen(ix: PackedInt32Array, yer: PackedVector3Array, kg: Array, bo: PackedInt32Array, we: PackedFloat32Array, \
		bpv: int, bix: Array, c: Array, izg: Dictionary, orn: Dictionary, tab: Dictionary) -> void:
	var ws: float = c[4]
	var ihb := 1.0 / (float(c[5]) * ws)
	var izb := 1.0 / (float(c[6]) * ws)
	# Metre: (yükseklik, ileri, yan)
	var fb := Basis((c[1] as Vector3) * ws, (c[2] as Vector3) * ws, (c[3] as Vector3) * ws).transposed()
	var q: PackedVector3Array = Transform3D(fb, -(fb * (c[0] as Vector3))) * yer
	var es := {"L": {}, "R": {}}
	var en2 := UCGEN_EN_AZ * UCGEN_EN_AZ
	for t in range(0, ix.size() - 2, 3):
		var ka := ix[t]
		var kb := ix[t + 1]
		var kc := ix[t + 2]
		if kg[ka] == null or kg[kb] == null or kg[kc] == null:
			continue
		# Yüksekliğe göre sıralı: a altta, c üstte
		if q[ka].x > q[kb].x:
			var x := ka
			ka = kb
			kb = x
		if q[kb].x > q[kc].x:
			var x := kb
			kb = kc
			kc = x
			if q[ka].x > q[kb].x:
				x = ka
				ka = kb
				kb = x
		var a := q[ka]
		var b := q[kb]
		var d := q[kc]
		if d.x < -0.6 or a.x > 0.15 or (a.distance_squared_to(b) < en2 and b.distance_squared_to(d) < en2 and a.distance_squared_to(d) < en2):
			continue
		var tek: bool = kg[ka] == kg[kb] and kg[kb] == kg[kc]
		var grp: Vector3i = kg[ka]
		var son := -99
		for i in range(int(floor(maxf(a.x, -0.6) / TABAN_HB)), int(floor(minf(d.x, 0.15) / TABAN_HB)) + 1):
			var h := clampf((float(i) + 0.5) * TABAN_HB, a.x, d.x)
			# Kesitin iki ucu: a-d kenarında (f), a-b ya da b-d kenarında (g)
			var f := (h - a.x) / (d.x - a.x) if d.x - a.x > 1e-6 else 0.0
			var alt := h <= b.x and b.x - a.x > 1e-6
			var g := (h - a.x) / (b.x - a.x) if alt else ((h - b.x) / (d.x - b.x) if d.x - b.x > 1e-6 else 0.0)
			var p0 := a.lerp(d, f)
			var p1 := a.lerp(b, g) if alt else b.lerp(d, g)
			var l0 := Vector3(1.0 - f, 0.0, f)
			var l1 := Vector3(1.0 - g, g, 0.0) if alt else Vector3(0.0, 1.0 - g, g)
			if not tek and i - son >= 3:
				son = i
				var ag := {}
				for j in 3:
					var lj := (l0[j] + l1[j]) * 0.5
					if lj <= 0.0:
						continue
					var k0 := (ka if j == 0 else (kb if j == 1 else kc)) * bpv
					for m in bpv:
						var w := we[k0 + m] * lj
						if w > 0.0:
							var kk := _sark_asil(bix[bo[k0 + m]], tab)
							ag[kk] = float(ag.get(kk, 0.0)) + w
				var b1 := -1
				var w1 := 0.0
				var b2 := -1
				var w2 := 0.0
				for kk: int in ag:
					var w: float = ag[kk]
					if w > w1:
						b2 = b1
						w2 = w1
						b1 = kk
						w1 = w
					elif w > w2:
						b2 = kk
						w2 = w
				grp = _sark_grup(b1, w1, b2, w2, tab)
			if p0.y > p1.y:
				var x := p0
				p0 = p1
				p1 = x
				x = l0
				l0 = l1
				l1 = x
			var dz := p1.y - p0.y
			for j in range(int(floor(p0.y / TABAN_ZB)), int(floor(p1.y / TABAN_ZB)) + 1):
				var u := clampf(((float(j) + 0.5) * TABAN_ZB - p0.y) / dz, 0.0, 1.0) if dz > 1e-5 else 0.5
				var s := p0.lerp(p1, u)
				var dy := absf(s.z)
				var k2 := Vector2i(int(floor(h * ihb)), int(floor(s.y * izb)))
				if float(izg.get(k2, -1e9)) * ws < dy:
					izg[k2] = dy / ws
				var gy := "L" if s.z > 0.0 else "R"
				if not orn.has(gy):
					continue
				var gov: Dictionary = orn[gy]["gov"]
				var eg: Dictionary = es[gy]
				if not eg.has(grp):
					eg[grp] = _sark_es_grup(grp, gov)
				var gg: Dictionary = gov.get_or_add(eg[grp], {})
				var gk := Vector2i(i, j)
				if not gg.has(gk) or float(gg[gk][0]) < dy:
					var l := l0.lerp(l1, u)
					gg[gk] = [dy, yer[ka] * l.x + yer[kb] * l.y + yer[kc] * l.z]


## W20 FX-A UZUN ÜÇGEN: köşelerin açtığı gruplardan en yakını: kendisi, aynı kemik çiftinin öbür ağırlığı, ağır / hafif kemiğin tek
## grubu, ağır kemiğin en büyük grubu; hiçbiri yoksa kendisi
func _sark_es_grup(g: Vector3i, gov: Dictionary) -> Vector3i:
	if gov.has(g):
		return g
	var agir := g.y if g.z == 2 else g.x
	var hafif := g.x if g.z == 2 else g.y
	for c: Vector3i in [Vector3i(g.x, g.y, 3 - g.z), Vector3i(agir, agir, 0), Vector3i(hafif, hafif, 0)]:
		if gov.has(c):
			return c
	var en := g
	var n := 0
	for k: Vector3i in gov:
		if (k.x == agir and k.z < 2) or (k.y == agir and k.z != 1):
			if (gov[k] as Dictionary).size() > n:
				n = (gov[k] as Dictionary).size()
				en = k
	return en


## W19E: gövde köşesinin deri grubu: Vector3i(A, B, B'nin üçte bir ağırlığı); bükülme kemiği (…Twist01/02) asıl kemiğine
## katılır (ayakta dinlenmede kalır: aynı dönüşüm), tek kemik ya da ağırlığı < 1/6 ikinci kemik: (A, A, 0)
func _sark_grup(b1: int, w1: float, b2: int, w2: float, tab: Dictionary) -> Vector3i:
	var a := _sark_asil(b1, tab)
	if b2 < 0 or w2 <= 0.0:
		return Vector3i(a, a, 0)
	var b := _sark_asil(b2, tab)
	if b == a:
		return Vector3i(a, a, 0)
	if b < a:
		var x := a
		a = b
		b = x
		var y := w1
		w1 = w2
		w2 = y
	var t := roundi(w2 / (w1 + w2) * 3.0)
	if t <= 0:
		return Vector3i(a, a, 0)
	if t >= 3:
		return Vector3i(b, b, 0)
	return Vector3i(a, b, t)


func _sark_asil(b: int, tab: Dictionary) -> int:
	if tab.has(b):
		return tab[b]
	var c := b
	while c >= 0 and skel.get_bone_name(c).contains("Twist"):
		c = skel.get_bone_parent(c)
	tab[b] = c if c >= 0 else b
	return tab[b]


## b kemiği ata kemiğin kendisi ya da altında mı
func _ata_mi(b: int, ata: int) -> bool:
	while b >= 0:
		if b == ata:
			return true
		b = skel.get_bone_parent(b)
	return false


## W19E: hücre (yükseklik, derinlik dizini) -> o yanın en dış yeri (m) sözlüğünden genleşmiş alan: her hücre merkezinde
## en dış - TABAN_EGIM x (yükseklik ve derinlik farkının TABAN_ZP0 aşanı), TABAN_ERIS penceresinde; boş hücre -1.
## [h0, nh, z0, nz, alan, satır çifti tepesi, yükseklik aralığı (m), en dış]
func _sark_alan(gg: Dictionary) -> Array:
	var rh := ceili(TABAN_ERIS / TABAN_HB - 1e-4)
	var rz := ceili(TABAN_ERIS / TABAN_ZB - 1e-4)
	var hk0 := 1 << 20
	var hk1 := -(1 << 20)
	var zk0 := 1 << 20
	var zk1 := -(1 << 20)
	for gk: Vector2i in gg:
		hk0 = mini(hk0, gk.x)
		hk1 = maxi(hk1, gk.x)
		zk0 = mini(zk0, gk.y)
		zk1 = maxi(zk1, gk.y)
	var hy := Vector2(hk0 * TABAN_HB, (hk1 + 1) * TABAN_HB)
	# Kenarda bir hücre -1 dolgu (çift doğrusal okumada dört köşe hep alanın içinde)
	var h0 := hk0 - rh - 1
	var z0 := zk0 - rz - 1
	var nh := hk1 - hk0 + 3 + 2 * rh
	var nz := zk1 - zk0 + 3 + 2 * rz
	var dh := PackedFloat32Array()
	for i in rh + 1:
		dh.append(TABAN_EGIM * maxf(i * TABAN_HB - TABAN_ZP0, 0.0))
	var dzz := PackedFloat32Array()
	for i in rz + 1:
		dzz.append(TABAN_EGIM * maxf(i * TABAN_ZB - TABAN_ZP0, 0.0))
	var g1 := PackedFloat32Array()
	g1.resize(nh * nz)
	g1.fill(-1.0)
	for gk: Vector2i in gg:
		var v: float = gg[gk][0]
		var j := gk.y - z0
		var i0 := gk.x - h0
		for di in range(-rh, rh + 1):
			var ix := (i0 + di) * nz + j
			g1[ix] = maxf(g1[ix], v - dh[absi(di)])
	var f := PackedFloat32Array()
	f.resize(nh * nz)
	f.fill(-1.0)
	for i in nh:
		for j in nz:
			var v := g1[i * nz + j]
			if v <= -0.5:
				continue
			for dj in range(maxi(-rz, -j), mini(rz, nz - 1 - j) + 1):
				var ix := i * nz + j + dj
				f[ix] = maxf(f[ix], v - dzz[absi(dj)])
	# Satır çifti (i, i + 1) başına en büyük değer: sorguda üst sınırla eleme
	var tp := PackedFloat32Array()
	tp.resize(nh)
	tp.fill(-1.0)
	for i in nh:
		for j in nz:
			tp[i] = maxf(tp[i], f[i * nz + j])
	for i in nh - 1:
		tp[i] = maxf(tp[i], tp[i + 1])
	var fm := -1.0
	for v in tp:
		fm = maxf(fm, v)
	return [h0, nh, z0, nz, f, tp, hy, fm]


## W19E: taban açısı (rad): bu karede kol örneklerinin her biri aynı yükseklik/derinlikteki gövde yüzünün en az TABAN_PAY
## dışında kalsın diye omuz->bilek açısının inebileceği en küçük değer (a: şimdiki açı; -INF: yakında gövde yok). Kol
## örnekleri baskın kemikleriyle katı taşınır (cf: ön kol, ch: el düzeltmesi; eklem çevresinde 1 cm altı sapma); hangi
## örneklerin gövdeye bakan iç örnekler olduğu EL_YEREL_SURE / EL_YEREL_ACI ile seçilir (_sark_ornek_sec). Gövde deri grubu başına:
## örnek grubun karışık (doğrusal deri) dinlenme çerçevesine taşınıp grubun genleşmiş alanında (çift doğrusal) okunur:
## yürürken salınan uyluk ve uyluk-kalça arası etek de doğru derinlikte (ev1: dinlenme anahtarlı tek ızgarada yürüyüşte tam
## hesabın %0-49'unda gövde yoktu). Seyreltme 2'de her güncellemede (ev1: eski önbellek tabanı donduruyordu). El_kam/ev1
## AV_ICINDE ile aynı tanım (hücrede gövdenin dış ucundan içeride kalan el köşesi). ayri: parmak örneklerinin tabanı ayrıca
## (et[_E_PT]; bilek açılımı, _kol_sark3)
func _sark_taban_aci(y: String, sh: Vector3, hip: Vector3, up: Vector3, fwd: Vector3, dis: Vector3, a: float, \
		cf: Transform3D, ch: Transform3D, ayri := false) -> float:
	var o := _sark_o if not _sark_o.is_empty() else _sark_profil()
	if not o.has("kol2_" + y):
		return -INF
	var kare := Engine.get_process_frames()
	var ws: float = o["ws"]
	# Bu karenin kalçaya göre (yükseklik, ileri, yan) çerçevesi, metre
	var fb := Basis(up, fwd, dis).transposed() * ws
	var fr := Transform3D(fb, -(fb * hip))
	var mh := ch * skel.get_bone_global_pose(_b[y + "_Hand"])
	var mf := cf * skel.get_bone_global_pose(_b[y + "_Forearm"])
	var et: Array = _sark_tab.get(y, [])
	# İç örnek seçimi: en geç EL_YEREL_SURE'de bir ya da el seçimden beri EL_YEREL_ACI'dan çok döndüyse
	var qh := mh.basis.get_rotation_quaternion()
	if et.size() < _E_N or _sark_saat - float(et[5]) >= EL_YEREL_SURE or _sark_saat < float(et[5]) \
			or _sark_don_asti(qh, et[_E_SECQ], dis, EL_YEREL_ACI, EL_YAN_ACI):
		et = _sark_ornek_sec(y, o, fr, (sh - hip).dot(up) * ws, mh, mf, cf, ch, qh, et, dis)
		_sark_tab[y] = et
	et[0] = -INF
	et[1] = kare
	et[2] = -INF
	et[_E_PT] = -INF
	var pay: PackedFloat32Array = et[6]
	if pay.is_empty():
		return -INF
	var pfl: PackedByteArray = et[_E_PF]
	var ics: PackedVector3Array = mh * (et[3] as PackedVector3Array)
	ics.append_array(mf * (et[4] as PackedVector3Array))
	var kal: PackedFloat32Array = et[7]
	var mrk: Vector3 = mh * (et[8] as Vector3)
	var mq := fr * mrk
	var hs: Vector2 = et[10] + Vector2(mq.x, mq.x)
	# Grup elemesi için örneklerin bu karedeki en iç yanı (boşluk dahil) ve en büyük kaldıraç tersi
	var lic: float = mq.z - float(et[11])
	var kmx: float = et[12]
	var gl: Array = o["gov_" + y]
	var ng := gl.size()
	var ilk: int = et[13] if int(et[13]) < ng else 0
	var dd := -INF
	var ddp := -INF
	var sk := {}
	for q in ng:
		var gi := (ilk + q) % ng
		var gb: Array = gl[gi]
		# Yükseklik elemesi: grubun dinlenme yükseklik aralığı örneklerinkiyle (TABAN_ERIS ve 5 cm devinim payıyla: yürürken
		# uyluk ucu 3-4 cm kalkar) örtüşmüyorsa; üst sınır elemesi: grubun en dış değeri (3 cm kalça devinimi payıyla) en içteki
		# örneği bile şimdiki tabandan öteye itemiyorsa okunmaz (parmak tabanı ayrıca isteniyorsa onunkinden)
		var hy: Vector2 = gb[_G_HY]
		if hy.x > hs.y or hy.y < hs.x or (float(gb[_G_FM]) + 0.03 - lic) * kmx <= (ddp if ayri else dd):
			continue
		var ka: int = gb[_G_A]
		var kb: int = gb[_G_B]
		if not sk.has(ka):
			sk[ka] = skel.get_bone_global_pose(ka) * (gb[_G_AI] as Transform3D)
		var m: Transform3D = sk[ka]
		if kb != ka:
			if not sk.has(kb):
				sk[kb] = skel.get_bone_global_pose(kb) * (gb[_G_BI] as Transform3D)
			var mb: Transform3D = sk[kb]
			var t: float = gb[_G_T]
			m = Transform3D(Basis(m.basis.x.lerp(mb.basis.x, t), m.basis.y.lerp(mb.basis.y, t), m.basis.z.lerp(mb.basis.z, t)),
				m.origin.lerp(mb.origin, t))
		# Küre elemesi yan uzaklığı saymaz (alan yalnız yükseklik ve derinliğe bağlı): klip kolu 15-21° açıkken uyluk grubu
		# "uzak" diye elenip taban boş kalıyordu (asker L yürürken kare 222-228)
		var gm := m * (gb[_G_C] as Vector3) - mrk
		if (gm - dis * gm.dot(dis)).length() * ws > float(gb[_G_R]) + float(et[9]) + TABAN_ERIS + TABAN_HB:
			continue
		var rk: PackedVector3Array = ((gb[_G_Q] as Transform3D) * m.affine_inverse()) * ics
		var f: PackedFloat32Array = gb[_G_F]
		var tp: PackedFloat32Array = gb[_G_TP]
		var nz: int = gb[_G_NZ]
		var nh1 := float(int(gb[_G_NH]) - 1)
		var nz1 := float(nz - 1)
		for i in rk.size():
			var r := rk[i]
			if r.x < 0.0 or r.y < 0.0 or r.x >= nh1 or r.y >= nz1:
				continue
			var ii := int(r.x)
			if (tp[ii] - r.z + pay[i]) * kal[i] <= (ddp if ayri and pfl[i] == 1 else dd):
				continue
			var jj := int(r.y)
			var k := ii * nz + jj
			var c00 := f[k]
			var c01 := f[k + 1]
			var c10 := f[k + nz]
			var c11 := f[k + nz + 1]
			if minf(minf(c00, c01), minf(c10, c11)) < -0.5:
				continue
			var fv := r.y - jj
			var d := (lerpf(lerpf(c00, c01, fv), lerpf(c10, c11, fv), r.x - ii) - r.z + pay[i]) * kal[i]
			if d > dd:
				dd = d
				et[13] = gi
			if ayri and pfl[i] == 1 and d > ddp:
				ddp = d
	if dd > -INF:
		et[0] = a + dd
		et[2] = a + dd
	if ddp > -INF:
		et[_E_PT] = a + ddp
	return et[0]


## W19E: el (iskelet uzayında) q0'dan q'ya, yan eksen e çevresindeki bükümü dışında esik'ten, büküm yan_esik'ten çok döndü mü
## (EL_YAN_ACI); GDERI_SARKBUKUM0=1: toplam açı esik ile
func _sark_don_asti(q: Quaternion, q0: Quaternion, e: Vector3, esik: float, yan_esik: float) -> bool:
	var r := q * q0.inverse()
	if not _sark_bukum:
		return r.get_angle() > esik
	var p := e * Vector3(r.x, r.y, r.z).dot(e)
	var tw := Quaternion(p.x, p.y, p.z, r.w)
	if tw.length_squared() < 1e-12:
		return true
	tw = tw.normalized()
	var sw := r * tw.inverse()
	return 2.0 * acos(clampf(absf(sw.w), 0.0, 1.0)) > esik or 2.0 * acos(clampf(absf(tw.w), 0.0, 1.0)) > yan_esik


## W19E: tabanın iç örnek seçimi (EL_YEREL_SURE / EL_YEREL_ACI): kol örneklerini (el ve ön kol kemiği yerelinde; aday kümesi
## ADAY_SURE / ADAY_ACI ile yenilenir: parmak pozu sarkık elde durağan) bu karenin çerçevesine taşır, her kuşağın (bilek, avuç,
## parmak) en içtekinden TABAN_ICTE'ye dek olanları saklar; boşluk, kaldıraç tersi (omuz yüksekliği - örnek yüksekliği), ağırlık
## merkezi, yarıçap, yükseklik aralığı, parmak bayrakları ve parmak kaldıraç oranı ile
func _sark_ornek_sec(y: String, o: Dictionary, fr: Transform3D, shh: float, mh: Transform3D, mf: Transform3D, \
		cf: Transform3D, ch: Transform3D, qh: Quaternion, et: Array, dis: Vector3) -> Array:
	var mhi := mh.affine_inverse()
	var mfi := mf.affine_inverse()
	var saat := _sark_saat
	var yeni := et.size() < _E_N or saat - float(et[17]) >= ADAY_SURE or saat < float(et[17]) or _sark_don_asti(qh, et[_E_ADQ], dis, ADAY_ACI, ADAY_YAN_ACI)
	if yeni:
		var hl := PackedVector3Array()
		var hk := PackedInt32Array()
		for e: Array in o["kol2_" + y]:
			hl.append_array((mhi * ch * skel.get_bone_global_pose(e[0])) * (e[1] as PackedVector3Array))
			hk.append_array(e[2])
		var fl := PackedVector3Array()
		var fk := PackedInt32Array()
		for e: Array in o["kol1_" + y]:
			fl.append_array((mfi * cf * skel.get_bone_global_pose(e[0])) * (e[1] as PackedVector3Array))
			fk.append_array(e[2])
		if et.size() < _E_N:
			et = [-INF, Engine.get_process_frames(), -INF, null, null, saat, null, null, null, 0.0, null, 0.0, 0.0, 0, hl, hk, [fl, fk],
				saat, qh, qh, PackedByteArray(), 0.0, -INF, -INF, Vector3.ZERO, Vector3.ZERO, 0.0]
		else:
			et[14] = hl
			et[15] = hk
			et[16] = [fl, fk]
		et[17] = saat
		et[_E_ADQ] = qh
	var hl: PackedVector3Array = et[14]
	var fl: PackedVector3Array = et[16][0]
	var qs: PackedVector3Array = mh * hl
	qs.append_array(mf * fl)
	var ks: PackedInt32Array = (et[15] as PackedInt32Array).duplicate()
	ks.append_array(et[16][1])
	var nh := hl.size()
	var qv: PackedVector3Array = fr * qs
	var lmin := [INF, INF, INF]
	for i in qv.size():
		lmin[ks[i]] = minf(lmin[ks[i]], qv[i].z - (TABAN_PAY if ks[i] < 2 else TABAN_PAY_PARMAK))
	if yeni:
		# Yenilemede aday kümesi daraltılır: kuşağının en içtekinden TABAN_ICTE + ADAY_GENIS'ten dıştaki örnekler sonraki
		# seçimlere girmez (el yenilemeler arasında 30°'den az döner: 4 cm yarıçapta < 2 cm yan kayma; seçim maliyeti)
		var h2 := PackedVector3Array()
		var k2 := PackedInt32Array()
		var f2 := PackedVector3Array()
		var g2 := PackedInt32Array()
		for i in qv.size():
			if qv[i].z - (TABAN_PAY if ks[i] < 2 else TABAN_PAY_PARMAK) < float(lmin[ks[i]]) + TABAN_ICTE + ADAY_GENIS:
				if i < nh:
					h2.append(hl[i])
					k2.append(ks[i])
				else:
					f2.append(fl[i - nh])
					g2.append(ks[i])
		et[14] = h2
		et[15] = k2
		et[16] = [f2, g2]
	var sh_ := PackedVector3Array()
	var sf := PackedVector3Array()
	var ph := PackedFloat32Array()
	var pf := PackedFloat32Array()
	var kh := PackedFloat32Array()
	var kf := PackedFloat32Array()
	var bh := PackedByteArray()
	var bf := PackedByteArray()
	var pmin := INF
	var mrk := Vector3.ZERO
	var hs := Vector2(INF, -INF)
	var lmn := INF
	var kmx := 0.0
	var n := 0
	# Bu karenin (yükseklik, derinlik) hücresi (alanın hücresi) ve pay başına yalnız en içteki örnek: alan yalnız (yükseklik,
	# derinlik)'e bağlı, aynı hücrede dıştaki örnek tabanı belirlemez (yürürken kol başı 44 örnek x 3,3 grup -> maliyet)
	var hc := {}
	for i in qv.size():
		var l := qv[i].z - (TABAN_PAY if ks[i] < 2 else TABAN_PAY_PARMAK)
		if l >= float(lmin[ks[i]]) + TABAN_ICTE:
			continue
		var hk := Vector3i(int(floor(qv[i].x / TABAN_HB)), int(floor(qv[i].y / TABAN_ZB)), 0 if ks[i] < 2 else 1)
		if not hc.has(hk) or qv[int(hc[hk])].z > qv[i].z:
			hc[hk] = i
	var sec: Array = hc.values()
	for i: int in sec:
		var p := TABAN_PAY if ks[i] < 2 else TABAN_PAY_PARMAK
		if not _fx3a0 and i < nh and ks[i] < 2 and _anim != "walk" and _anim != "run":
			p = DUR_TABAN_PAY
		# W19 FX-A: ön kol (yen) örneği ayakta kumaşa yaslanır (TABAN_PAY_ONKOL): yenin cekete/kaftana değmesi görünmüyor, elin
		# girmesi görünüyor (SARK_YEN notu). 2,5 cm ile ön kolun dirsek ucu ceket/kaftan yanından 2,5 cm uzak tutuluyor, kol
		# 1,5-2° fazla açılıyordu (FXA_IZ: nihat2 R, fatih R, hikmet R tabanını ön kol örneği bağlıyor)
		if i >= nh and ks[i] < 2 and not _fxa0 and _anim != "walk" and _anim != "run":
			p = TABAN_PAY_ONKOL if _fx3a0 else 0.0
		var l := qv[i].z - p
		var k := 1.0 / maxf(shh - qv[i].x, 0.05)
		if i < nh:
			sh_.append(hl[i])
			ph.append(p)
			kh.append(k)
			bh.append(1 if ks[i] == 2 else 0)
		else:
			sf.append(fl[i - nh])
			pf.append(p)
			kf.append(k)
			bf.append(1 if ks[i] == 2 else 0)
		if ks[i] == 2:
			pmin = minf(pmin, qv[i].x)
		mrk += qs[i]
		hs = Vector2(minf(hs.x, qv[i].x), maxf(hs.y, qv[i].x))
		lmn = minf(lmn, l)
		kmx = maxf(kmx, k)
		n += 1
	ph.append_array(pf)
	kh.append_array(kf)
	bh.append_array(bf)
	et[3] = sh_
	et[4] = sf
	et[5] = saat
	et[6] = ph
	et[7] = kh
	et[_E_PF] = bh
	et[_E_SECQ] = qh
	# Parmak kaldıraç oranı: en alttaki parmak örneğinin omuz ve bilek yüksekliğine uzaklığı oranı (kol açısı -> bilek açısı)
	var wrh := (fr * mh.origin).x
	et[_E_LEV] = (shh - pmin) / maxf(wrh - pmin, 0.03) if pmin < INF else 0.0
	if n == 0:
		return et
	mrk /= float(n)
	var rad := 0.0
	for i: int in sec:
		rad = maxf(rad, qs[i].distance_to(mrk))
	var mq := fr * mrk
	# Yükseklik aralığı merkeze göre (TABAN_ERIS + 5 cm devinim payı + kare arası kayma için 3 cm)
	var pd := TABAN_ERIS + 0.08
	et[8] = mhi * mrk
	et[9] = rad * float(o["ws"])
	et[10] = Vector2(hs.x - mq.x - pd, hs.y - mq.x + pd)
	et[11] = mq.z - lmn
	et[12] = kmx
	return et


## W19E: gövdenin (dinlenme profili) o yandaki dış ucu: yükseklik h (kalçaya göre, model birimi) ±2 hücre, derinlik z
## ±SARK_DERIN; hücre uçlarının üst çeyreği (tek tük köşe açmasın). Hücre başına önbellekli
func _sark_dis(o: Dictionary, h: float, z: float) -> float:
	var hb: float = o["hb"]
	var zb: float = o["zb"]
	var hi := int(floor(h / hb))
	var zi := int(floor(z / zb))
	var bel: Dictionary = o["bel"]
	var key := Vector2i(hi, zi)
	if bel.has(key):
		return bel[key]
	var izg: Dictionary = o["izg"]
	var zn := int(ceil(SARK_DERIN / 0.02))
	var ler: Array = []
	for a in range(hi - 2, hi + 3):
		for b in range(zi - zn, zi + zn + 1):
			var deg := float(izg.get(Vector2i(a, b), -1e9))
			if deg > -1e8:
				ler.append(deg)
	var sonuc := -1e9
	if ler.size() >= 3:
		ler.sort()
		sonuc = float(ler[int(ler.size() * 0.75)])
	bel[key] = sonuc
	return sonuc


## Sarkık elin bilek düzeltmesi (bileğin çevresinde dünya dönüşü döner; el ve parmaklar ön kol düzeltmesi r1 ile taşınmış,
## bilek wr'de): önce el çerçevesinde radyal/ulnar sapma, sonra koronal yan sapma (el ekseni Hand->Middle1 ile ön kol arası)
## BILEK_HEDEF çevresinde BILEK_PAY içine yumuşak (hedefe göre: her kare aynı sonuç, birikmez). Avucu uyluğa bakan sarkık
## elde radyal/ulnar sapma sagital düzlemdedir, koronal düzeltme görmez; el_kam k1 rud (tohum 7) asker L -24°, azap L -24°,
## nihat2 L -29°, hikmet L -28°, biz_kadin2 R -27° (el bileğinden bacağa/geriye kırık)
func _bilek_duzle(kb: Array, m0: Vector3, el: Vector3, wr: Vector3, wr0: Vector3, r1: Quaternion, dis: Vector3, down: Vector3, \
		fwd: Vector3, eks: Vector3, gerek: float, ek := 0.0, r1p = null) -> Quaternion:
	if int(kb[3]) < 0:
		return Quaternion.IDENTITY
	# W19 FX-A: r1 iskeletten okunan yönlere (öne dönüş dahil), r1p öne dönmüş konumlara (m0, wr0) uygulanır
	var rpz: Quaternion = r1 if r1p == null else r1p
	var m := wr + rpz * (m0 - wr0)
	var ony := wr - el      # ön kolun yönü
	var gz := _goz_yon(str(kb[0]))
	if not gz.is_empty():
		# Görünen eksenler (ağ kesitleri); boyları kemiklerinki
		m = wr + r1 * (gz[0] as Vector3) * (m - wr).length()
		ony = r1 * (gz[1] as Vector3) * ony.length()
	if SARK_EL:
		var on := ony.dot(fwd)
		var as_ := ony.dot(down)
		if as_ > 0.0 and absf(on) > 1e-6:
			ony = Quaternion(down.cross(fwd).normalized(), -SARK_EL_EN * tanh(SARK_EL_K * atan2(on, as_) / SARK_EL_EN)) * ony
	var rw := Quaternion.IDENTITY
	var ii: int = kb[4]
	var pi: int = kb[5]
	if ii >= 0 and pi >= 0:
		var ax := (m - wr).normalized()
		var yv := r1 * (skel.get_bone_global_pose(ii).origin - skel.get_bone_global_pose(pi).origin)
		yv -= ax * yv.dot(ax)
		var fa := ony.normalized()
		if yv.length() > 1e-5 and fa.length() > 0.5:
			yv = yv.normalized()
			var rud := atan2(-fa.dot(yv), fa.dot(ax))
			var dr := (BILEK_HEDEF + BILEK_PAY * tanh((rud - BILEK_HEDEF) / BILEK_PAY) - rud) * gerek
			if absf(dr) > 1e-4:
				rw = Quaternion(ax.cross(yv).normalized(), dr)
				m = wr + rw * (m - wr)
	var f := ony
	var h := m - wr
	f -= fwd * f.dot(fwd)
	h -= fwd * h.dot(fwd)
	if f.length() < 1e-5 or h.length() < 1e-5:
		return _bilek_en(rw, m - wr, ony, gerek)
	var sap := atan2(h.dot(dis), h.dot(down)) - atan2(f.dot(dis), f.dot(down))
	var hd := BILEK_HEDEF + ek
	var d := (hd + BILEK_PAY * tanh((sap - hd) / BILEK_PAY) - sap) * gerek
	if absf(d) < 1e-4:
		return _bilek_en(rw, m - wr, ony, gerek)
	var q := Quaternion(eks, d)
	if _bilek_sal:
		# W19E4: yalnız salınım (el ekseni q'nun götürdüğü yöne en kısa yaydan; ekseni çevresindeki pay atılır)
		var a := m - wr
		if a.length() > 1e-6:
			a = a.normalized()
			q = Quaternion(a, (q * a).normalized())
	return _bilek_en((q * rw).normalized(), q * (m - wr), ony, gerek)


## Kol/el ekibi (kör tur a1/a2, 10a Fatih: "ön kol öne giderken el bilekten geriye kırılıyor"): yukarıdaki iki düzeltme yana sapmayı
## sınırlıyor; avucu geriye bakan sarkık elde (Fatih) bükülme sagital düzlemde ve 35-40° kalıyordu. Elin ön kolla açısı yumuşak
## BILEK_EN ile sınırlı. GDERI_BILEKEN0=1: eskisi
## G44 SARKAN EL: hedef ön kolun kendisiydi: ön kolu öne eğik duran kişide (Hikmet, Nihat) el de aynı çizgide ileri uzanıyordu
## (kör tur: "el sarkmak yerine ileri uzanıyor"). Gevşek el ağırlığıyla düşeye döner: hedef eksen ön kolun öne eğiminin SARK_EL_K
## katı (en çok SARK_EL_EN) düşeye yaklaşır, düşeyi geçmez (geriye kırılmaz). GDERI_SARKEL0=1: eskisi
static var SARK_EL := not OS.has_environment("GDERI_SARKEL0")
const SARK_EL_K := 0.6
const SARK_EL_EN := deg_to_rad(20.0)
static var BILEK_ENI := not OS.has_environment("GDERI_BILEKEN0")
const BILEK_EN := deg_to_rad(13.0)

func _bilek_en(rw: Quaternion, a: Vector3, f: Vector3, gerek: float) -> Quaternion:
	if not BILEK_ENI or a.length() < 1e-6 or f.length() < 1e-6:
		return rw
	var ac := a.angle_to(f)
	var d := (ac - BILEK_EN * tanh(ac / BILEK_EN)) * gerek
	var ek := a.cross(f)
	if d < 1e-3 or ek.length() < 1e-9:
		return rw
	return (Quaternion(ek.normalized(), d) * rw).normalized()


## 0.99.140 YAZMA: kalem modelin sağ avucunda, ucu sayfadaki yazı noktasında (avuçtan sayfaya doğrultulur). Kalem bebeğin
## dirseğinde kurulur; burada dünyada serbest bırakılıp her yazımda avuca konur.
var _yazi_ucu := Vector3.INF

func _kalem_yerlestir() -> void:
	var tl = kisi.get("_tools")
	if not (tl is Array) or (tl as Array).size() < 2 or not is_instance_valid(tl[1]):
		return
	var pen := tl[1] as Node3D
	var av: Array = avuc("r")
	if (av[0] as Vector3) == Vector3.INF or _yazi_ucu == Vector3.INF:
		return
	pen.top_level = true
	var avuc_o: Vector3 = ((av[0] as Vector3) + (av[1] as Vector3)) * 0.5
	var y := (avuc_o - _yazi_ucu)
	if y.length() < 0.01:
		return
	y = y.normalized()
	var x := y.cross(rig.body.global_basis.z.normalized())
	if x.length() < 0.01:
		x = y.cross(Vector3.FORWARD)
	x = x.normalized()
	var sc := rig.body.global_basis.get_scale().y
	pen.global_transform = Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3.ONE * sc), avuc_o)
	_ciz(pen)


## Sol el yay tutuyor mu (Kavrama tablosunda "bow")
func _yay_solda() -> bool:
	for z: Dictionary in _zincir:
		if z["tur"] == "kol" and z["yan"] == "l":
			return str(z.get("kv_tur", "")) == "bow" and rig._holding[0]
	return false


## 0.99.140 YONTMA noktaları (dünya): [sol el (sopanın dibi), sağ el (bıçak sopanın uç yarısında)]; sopa yönü _yont_yon.
## Kucak dizlerin ortasından (iskeletin son hâli), yön gövdeden: öne, sağa, aşağı.
var _yont_yon := Vector3.ZERO

func _yont_sag() -> Vector3:
	var f := rig.body.global_basis.z.normalized()
	return f.cross(Vector3.UP).normalized()


func _yont_ucler():
	var tl = kisi.get("_tools")
	if not (tl is Array) or (tl as Array).size() < 2 or not is_instance_valid(tl[1]):
		return null
	var gx := skel.global_transform
	var dizler: Array = []
	for z: Dictionary in _zincir:
		if z["tur"] == "bacak":
			dizler.append(gx * skel.get_bone_global_pose(z["kem"][1]).origin)
	if dizler.size() < 2:
		return null
	var k := rig.body.global_basis.get_scale().y
	var f := rig.body.global_basis.z.normalized()
	f.y = 0.0
	f = f.normalized()
	var sag := f.cross(Vector3.UP).normalized()
	var kucak: Vector3 = ((dizler[0] as Vector3) + (dizler[1] as Vector3)) * 0.5
	var sol_el := kucak - sag * 0.07 * k - f * 0.02 * k + Vector3.UP * 0.12 * k
	_yont_yon = (f * 0.8 + sag * 0.45 - Vector3.UP * 0.3).normalized()
	if kisi.has_meta("yont_yuzey"):
		# Önünde iş kütüğü: sopa kütüğün üstünde yontulur (kucakta eller kütüğün arkasında kalıyordu, c24 21_vlad_whittle)
		var yy: float = float(kisi.get_meta("yont_yuzey")) + 0.07
		if sol_el.y < yy:
			sol_el.y = yy
			sol_el += f * 0.1 * k
			_yont_yon = (f * 0.85 + sag * 0.45 - Vector3.UP * 0.08).normalized()
	var tz := GameState.play_time      # duraklatmada akmaz (sürünce el atlamasın)
	var ph := fmod(tz * 0.9, 1.0)
	var push := smoothstep(0.0, 0.7, ph) if ph < 0.7 else 1.0 - (ph - 0.7) / 0.3
	var sag_el := sol_el + _yont_yon * (0.26 + 0.12 * push) * k + Vector3.UP * 0.035 * k - sag * 0.02 * k
	return [sol_el, sag_el]


## Sopa sol avuçta dibinden, _yont_yon boyunca; bıçak sağ avuçta, ağzı sopa boyunca uca doğru (ağzı sopaya değer).
## Sopa bebeğin dirseğinde kuruludur ve düğümüne dönüşüm yazılınca da eski yerinde çiziliyordu (aynı dönüşümle kurulan taze
## kopya doğru yerde: tanı yont.sh, 0.99.140). Bu yüzden sopanın ağları kişinin yanına kopyalanır (bebeğinki gizlenir), kopya
## her yazımda yerleşir; yontulan ucun büyümesi (Person._tip ölçeği) kopyaya aktarılır. İş bitince kopya silinir.
var _yont_kopya: Node3D
var _yont_uc_kopya: Node3D

func _yont_yerlestir() -> void:
	var tl = kisi.get("_tools")
	if not (tl is Array) or (tl as Array).size() < 2 or _yont_yon == Vector3.ZERO:
		return
	var sc := rig.body.global_basis.get_scale().y
	var sag := _yont_sag()
	var av_l: Array = avuc("l")
	var av_r: Array = avuc("r")
	if is_instance_valid(tl[1]) and (av_l[0] as Vector3) != Vector3.INF:
		var st := tl[1] as Node3D
		if not is_instance_valid(_yont_kopya):
			_yont_kopya = Node3D.new()
			_yont_kopya.name = "YontSopa"
			kisi.add_child(_yont_kopya)
			var tip = kisi.get("_tip")
			for c in st.get_children():
				if c is Node3D:      # gerçek sopa modeli MeshInstance3D değil bir kök düğüm: kopyalanmıyor, yontan elinde sopasız kalıyordu
					var d := (c as Node3D).duplicate() as Node3D
					_yont_kopya.add_child(d)
					d.transform = (c as Node3D).transform
					if c == tip:
						_yont_uc_kopya = d
			st.visible = false
		var y := _yont_yon
		var x := y.cross(Vector3.UP)
		if x.length() < 0.01:
			x = sag
		x = x.normalized()
		var o := ((av_l[0] as Vector3) + (av_l[1] as Vector3)) * 0.5 + y * 0.05 * sc      # −0,04'te sopanın dibi bilekten geçiyordu
		_yont_kopya.global_transform = Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3.ONE * sc), o)
		_ciz(_yont_kopya)
		var tip2 = kisi.get("_tip")
		if is_instance_valid(_yont_uc_kopya) and tip2 is Node3D:
			_yont_uc_kopya.scale = (tip2 as Node3D).scale
	if is_instance_valid(tl[0]) and (av_r[0] as Vector3) != Vector3.INF:
		var kn := tl[0] as Node3D
		kn.top_level = true
		var z := _yont_yon
		var yy := Vector3.UP - z * Vector3.UP.dot(z)
		yy = yy.normalized() if yy.length() > 0.01 else sag
		var o2 := ((av_r[0] as Vector3) + (av_r[1] as Vector3)) * 0.5
		kn.global_transform = Transform3D(Basis(yy.cross(z).normalized(), yy, z).scaled(Vector3.ONE * kn.global_basis.get_scale().x), o2)
		_ciz(kn)


func _yont_bitir() -> void:
	if is_instance_valid(_yont_kopya):
		_yont_kopya.queue_free()
	_yont_kopya = null
	_yont_uc_kopya = null


## Kitap modelin dizlerinin üstünde, biraz önde (model bebekten alçakta oturur; kitap bebeğin kucağında havada kalıyordu).
## Yazımdan sonra (_guncelle ardından) kemiklerin son hâliyle; eller bir sonraki yazımda kenarlarına gider.
func _okuma_yerlestir(ok: Node3D) -> void:
	if not ok.has_meta("gd_okuma"):
		ok.set_meta("gd_okuma", ok.position)
	var gx := skel.global_transform
	var dizler: Array = []
	for z: Dictionary in _zincir:
		if z["tur"] == "bacak":
			dizler.append(gx * skel.get_bone_global_pose(z["kem"][1]).origin)
	if dizler.size() < 2:
		return
	var k := rig.body.global_basis.get_scale().y
	var orta: Vector3 = ((dizler[0] as Vector3) + (dizler[1] as Vector3)) * 0.5
	var hedef := orta + rig.body.global_basis.y.normalized() * 0.07 * k + rig.body.global_basis.z.normalized() * 0.05 * k
	if rig.activity == "write":
		# 0.99.140: yazan defteri kucağının önünde, hafif solunda tutar (sağ el sayfaya yetişir). Dizler bağdaşta yanda: diz
		# ortası ya da sol diz defteri gövdenin yanına, eller arkaya gidiyordu (17e ders karesi)
		var gb := rig.body.global_basis
		var ust := gb.y.normalized()
		var govde := rig.body.global_position
		var yer := govde - ust * (govde - kisi.global_position).dot(ust)      # gövdenin altında zemin
		hedef = yer + gb.z.normalized() * 0.24 * k + ust * (maxf((orta - yer).dot(ust), 0.0) + 0.1 * k) \
			+ gb.x.normalized() * 0.04 * k
	ok.position = rig.body.to_local(hedef)
	_ciz(ok)


## W20 FX-E (3. tur, #3a KÖK: "tepsi ellerin üstünde/altında yüzüyor", 3:hikmet bırakış, bütün taşınan eşyalar): eşya aynı
## karede çiziliyordu (_ciz), modelin KENDİSİ değil. Model kökü (yere basma/çömelme: model.position.y) çizimden hemen önce
## yazılıyor; kemikler ve eşya yeni yerle çiziliyor, derinin MeshInstance3D dönüşümü RenderingServer'a bir sonraki karede
## gidiyordu: çizilen gövde, eller ve ayaklar bir önceki karenin kök yüksekliğindeydi. Ölçü (tests/_fxe/tepsi_yuru izle=1, 10
## kare/sn): kök bir karede en çok 4,3 cm oynuyor, el tepsiden o kadar ayrı çiziliyor, işlemcide el–tepsi arası 0,1 cm.
## Şimdi kişinin görünen bütün parçaları (deri, kemiğe takılı aksesuar, omuzdaki kalas, kucaktaki yük, eldeki alet: hepsi bu
## aktarımda yerleşiyor) aynı karede gönderilir; yalnız deri gönderilince omuz kalası bir kare geride, avucun 12 cm üstünde
## kalıyordu. Gizli bebeğin parçaları listeye girmez; liste CIZ_TAZE karede bir ve eldeki / kucaktaki eşya değişince yenilenir;
## dönüşümü değişmeyen parça için iş yok. GDERI_FX3ECIZ0=1: eski
static var FX3E_CIZ := not OS.has_environment("GDERI_FX3E0") and not OS.has_environment("GDERI_FX3ECIZ0")
const CIZ_TAZE := 12
var _cz_ls: Array = []
var _cz_kare := -1
var _cz_im := 0
func _ciz_model() -> void:
	if _bassiz or not kisi.is_inside_tree():
		return
	var k := Engine.get_process_frames()
	var ta = kisi.get("_carried")
	var im: int = (rig._held.get_instance_id() if is_instance_valid(rig._held) else 0) ^ (ta.get_instance_id() if is_instance_valid(ta) else 0)
	if k >= _cz_kare or im != _cz_im:
		_cz_im = im
		_cz_kare = k + CIZ_TAZE + int(get_instance_id() % 5)
		_cz_ls = kisi.find_children("*", "VisualInstance3D", true, false).filter(func(c): return (c as Node3D).is_visible_in_tree())
	for c in _cz_ls:
		if is_instance_valid(c) and (c as Node3D).is_inside_tree():
			(c as Node3D).force_update_transform()


## Çizimden hemen önce (frame_pre_draw, _tum) yerleşen eşya bu karede çizilsin. Godot dönüşüm bildirimlerini süreç adımında
## toplar (SceneTree flush_transform_notifications): çizimden önce yazılan dönüşüm RenderingServer'a ancak bir sonraki karede
## gidiyordu. Deri bu karede (iskelet _guncelle'de hemen güncellenir), eşya bir önceki karenin yerinde çiziliyordu: yavaş
## karede (xvfb, 2 kare/sn) 12'de Nihat'ın formu elden 3–5 cm kopuk görünüyordu, işlemcideki yeri doğruydu (0.99.144
## inceleme10, YAKINIZ izi). Başsızda aktarım süreç adımının başında: bildirimler aynı karede gider
func _ciz(n: Node) -> void:
	if _bassiz or n == null or not is_instance_valid(n) or not n.is_inside_tree():
		return
	if n is Node3D:
		(n as Node3D).force_update_transform()
	for c in n.find_children("*", "VisualInstance3D", true, false):
		(c as Node3D).force_update_transform()


## Okunan eşya küçük kart mı (kartvizit; en uzun kenarı OKU_KUCUK'tan kısa yaprak): tek elle (sağ, bebeğin okuma kolu) okunur,
## sol kol bebeğin rahat kolunu izler. İki el 9 cm'lik kartın iki yan kenarını tutunca kartı örtüyordu (3, Hikmet; inceleme10:
## "kart ellerin içinde kayboluyor")
func _kucuk_okunan() -> bool:
	var hn: Node3D = rig._held
	if hn == null or not is_instance_valid(hn) or hn.get_child_count() == 0:
		return false
	var kit := hn.get_child(0) as Node3D
	if kit == null:
		return false
	var yk := _yaprak(kit)
	if yk.size == Vector3.ZERO:
		return false
	var sc := kit.global_basis.get_scale()
	return maxf(maxf(yk.size.x * sc.x, yk.size.y * sc.y), yk.size.z * sc.z) < OKU_KUCUK


## Ayakta okunan (Rig.hold_item read): kitap bebeğin sağ elinde yana kayıktı; iki elle tutulduğu için göğsün önünde,
## omuzların ortasında, biraz aşağıda (iskeletin son hâliyle; eller bir sonraki yazımda kenarlara)
## W19 FX-C: okunan yaprak kol IK'sının çerçevesinde yerleşir. Kol dalında (_son_ic döngüsü) iskelet henüz katman 1'in
## (Tripo klibi) pozundaydı: klipte omuzlar 9-10 cm alçak (Fatih standing_relax: omuz ortası 1,35 m; son poz 1,44 m), yaprak
## o alçak yere kuruldu ve eller ona çözüldü; kare sonundaki yerleştirme (_son_ic, son poz) yaprağı 8-9 cm yukarı, 3-7 cm
## öne taşıdı. Eller kâğıdın alt köşelerinin altında yumruk, kâğıt havada ("tepsi/yumruk"; 10a Fatih konus, oku_kare
## avuc_alt -6,1 cm, parmak uçları kenardan 3-9 cm dışarıda). Katman 2'de üst gövde dinlenmededir: omuz = IK'nın omuz
## dayanağı (z["s"]), baş = baş kemiğinin dinlenme yeri; iki yerleştirme aynı yeri verir. GDERI_FXC0=1: eski yol
static var FXC_OKU_IK := not OS.has_environment("GDERI_FXC0")
## W20 FX-E onarım (#4): okunan ince yaprağın yana dönüşü (rad). GDERI_FXE0=1 / GDERI_FXEOKUYAW0=1: eski yol (tam karşı)
static var _okubas0 := OS.has_environment("GDERI_OKUBAS0")
static var FXE_OKUYAW := not OS.has_environment("GDERI_FXE0") and not OS.has_environment("GDERI_FXEOKUYAW0")
const OKU_YAW := 0.42
## G38 (GOZ_43_1 md. 9: "Fatih okurken 12 karede neredeyse donuk"): yüksek sesle okuyan kâğıdı sözün vuruşlarıyla oynatır.
## Rig._konus_esya'nın saati ve ağırlığı (konuşurken açılır) okunan eşyada kullanılmıyordu: yaprağı bu işlev yerleştirir.
## Dönüş (rad: öne yatış, yana) ve kayma (omuz yüksekliğine oran). GDERI_OKUSALLA0=1: donuk
static var OKU_SALLA := not OS.has_environment("GDERI_OKUSALLA0")
const OKU_SALLA_ACI := Vector2(0.1, 0.07)
const OKU_SALLA_YER := Vector3(0.01, 0.018, 0.012)

func _okunan_yerlestir(hn: Node3D) -> void:
	var gx := skel.global_transform
	var omuz: Array = []
	for z: Dictionary in _zincir:
		if z["tur"] == "kol":
			if FXC_OKU_IK:
				omuz.append(gx * (z["s"] as Vector3))      # W19 FX-C: IK'nın omuz dayanağı (son pozdaki omuz)
			else:
				omuz.append(gx * skel.get_bone_global_pose(z["kem"][0]).origin)
	if omuz.size() < 2:
		return
	var orta: Vector3 = ((omuz[0] as Vector3) + (omuz[1] as Vector3)) * 0.5
	var gb := rig.body.global_basis
	# tur8: dik kurulan yaprak (form, kâğıt, mektup, telefon: XY, yüzü +z) -55° eğimle yüzünü öne ve yukarı veriyordu: okuyan
	# onu 62–70° yandan, neredeyse kenarından görüyor, bilekler 90–100° kırılıyordu (10a, 10l Nihat'ın, 15 Hikmet'in formu).
	# Böyle yaprak yarım döner: +z yüzü yatık karttaki gibi göze bakar (OKU_YUZ), üst kenarı yukarıda kalır
	var bq := gb
	var kit := hn.get_child(0) as Node3D if hn.get_child_count() > 0 else null
	var ince := false
	if kit != null:
		if FXE_KIVIR and not kit.has_meta("fxe_kivrik"):
			_esya_kutu(hn)      # W20 FX-E: okuma yeri düz kutudan
		_yaprak_kivir(kit)      # W20 FX-E
		var yk := _yaprak(kit)
		if yk.size != Vector3.ZERO:
			var nl := Vector3.ZERO
			nl[yk.get_shortest_axis_index()] = 1.0
			var nf := (kit.transform.basis * nl).normalized()
			if absf(nf.dot(OKU_YUZ)) < 0.7:
				bq = gb * Basis((nf + OKU_YUZ).normalized(), PI)
			var yb := yk.size * kit.global_basis.get_scale()
			ince = yb[yb.min_axis_index()] < OKU_INCE
			if ince and FXE_OKUYAW:
				# W20 FX-E onarım (#4): ince yaprak (form, kâğıt, mektup) iki elle tam karşıya, yüzü göze dik tutuluyordu: yandan
				# (yakın kare yan, s43 10a/43o) yaprağın yalnız kenarı görünüyor, "cetvel/rulo" okunuyordu (çürütücü: yan ~5/10).
				# Okuyan kâğıdı biraz yana çevirir: gövdenin dikeyi çevresinde OKU_YAW (yandan yüzün/sırtın sin(OKU_YAW)'ı görünür)
				bq = Basis(gb.y.normalized(), OKU_YAW) * bq
	# 0.99.139: iniş ve öne uzaklık omuz yüksekliğiyle orantılı (göğsün altı, bir karış önde). Sabit 0,3 m çocukta kitabı
	# bele indiriyordu, kollar aşağı uzanıp dirsekler açılıyordu (17e 12_read)
	# tur8: iniş 0,15'ten OKU_INIS'e: kartvizit göbek hizasında, gözün 40 cm altındaydı (3, Hikmet; inceleme7). Göğüs
	# hizasında; uzun yaprağın ya da kitabın üst kenarı omuzların en az OKU_UST kadar altında kalır (yüzü örtmez). İnce
	# yaprağın üst kenarı başın kemiğinin OKU_BAS altında (göğüs; formun alt kenarı kemerin üstünde)
	var oy := maxf(orta.y - kisi.global_position.y, 0.6)
	var yuk := gb.y.normalized()
	var hk := _esya_kutu(hn)
	var yari := 0.0
	for i in 3:
		yari += absf(bq[i].dot(yuk)) * (hk[1] as Vector3)[i] * 0.5
	var ust := OKU_UST * oy
	if ince and _bas_i >= 0 and not _okubas0:
		# W19 FX-C: baş kemiğinin son pozdaki yeri (katman 2'de boyun dinlenmede; kol dalında iskelet klip pozunda)
		var bas_o: Vector3 = (_grest[_bas_i] as Transform3D).origin if FXC_OKU_IK else skel.get_bone_global_pose(_bas_i).origin
		ust = orta.dot(yuk) - ((gx * bas_o).dot(yuk) - OKU_BAS)
	var inis := maxf(OKU_INIS * oy, ust + yari + (bq * (hk[0] as Vector3)).dot(yuk))
	var hedef := orta - yuk * inis + gb.z.normalized() * 0.25 * oy
	if OKU_SALLA and rig._ke_w > 0.0:
		# Sıra: yaprağın kendi yeri çevresinde küçük dönüş, sonra kayma (eller kenarları IK ile izler)
		var t: float = rig._ke_t
		var ph := float(kisi.get_instance_id() % 997) * 0.37
		var w := smoothstep(0.0, 1.0, rig._ke_w)
		var vur := sin(t * 2.3 + ph * 1.7) * 0.6 + sin(t * 1.05 + ph) * 0.4
		bq = (Basis(yuk, sin(t * 1.3 + ph) * OKU_SALLA_ACI.y * w) * Basis(gb.x.normalized(), vur * OKU_SALLA_ACI.x * w)) * bq
		hedef += (yuk * vur * OKU_SALLA_YER.y + gb.x.normalized() * sin(t * 0.9 + ph) * OKU_SALLA_YER.x
			+ gb.z.normalized() * sin(t * 1.5 + ph * 0.5) * OKU_SALLA_YER.z) * w * oy
	var esk := hn.global_transform
	hn.global_transform = Transform3D(bq, hedef)
	if hn.has_meta("gd_devir"):
		_devir_karis(hn, gx, esk)
	_ciz(hn)


## W19M onarım (Ö1, çürütücü mv1: 12'de iç oğlanı→Fatih telefon/küp devrinde eller 0,53-0,60 m aralı, eşya aradan süzülüyordu).
## Verenin uzatması (_devir_w) yalnız gösterilen yaprağın tutuşundaydı (_goster_tutus); kavranan eşyayı (telefon, küp, kumanda)
## bebeğin kolu taşıyor, bebek kolu buluşmaya yetişmeyince (kürsüdeki alan) eşya 0,2 m geride kalıyordu (stüdyo vp1: el arası
## 0,197, küp 0,287). Uzatan verende (Person._devir_veren) eşyanın düğümü bebeğin elinden buluşmaya _devir_w kadar kayar (model
## kolunun eriminde: gösterme tutuşundaki uzatmanın aynısı); el eşyayı kavramayı sürdürür. Düğümün yeri her karede kayıtlı
## yerinden kurulur, devir bitince (ya da vazgeçilince) geri konur. Dönen değer: el hedefinin kayması (iskelet uzayı).
## GDERI_DEVIRUZAT0=1: eski yol
static var DEVIR_UZAT_ACIK := not OS.has_environment("GDERI_DEVIRUZAT0")
## W19M onarım 2 (Ö4 kalıntısı): uzatan verenin elindeki eşya çizilen karede (frame_pre_draw) dönüyordu: 12:repair kumanda
## devrinde kare başı 16,1° (dt 0,052) ve 17,0° (dt 0,051), 12:nihat'ta 15,6° (dt 0,06); _process'te aynı karelerde 0,0-0,1°
## (Rig dik tutuyor). Kök: _uzat'ın kol tween'i Rig.update'ten sonra işliyor. GDERI_VERENDIK0=1: eski yol
static var VEREN_DIK := not OS.has_environment("GDERI_VERENDIK0")
var _du_hn: Node3D = null
var _du_p0 := Vector3.ZERO

func _devir_uzat(z: Dictionary, H: Vector3, skel_inv: Transform3D) -> Vector3:
	var dw = kisi.get("_devir_w")
	if not DEVIR_UZAT_ACIK or z["yan"] != "r" or dw == null or float(dw) <= 0.0 or kisi.get("_devir_veren") != true:
		return Vector3.ZERO
	var hn: Node3D = rig._held
	if hn == null or not is_instance_valid(hn) or rig._held_read or not hn.get_parent() is Node3D:
		return Vector3.ZERO
	if _du_hn != hn:
		_du_hn = hn
		_du_p0 = hn.position
	var ek := (skel_inv * (kisi.get("_devir_hedef") as Vector3) - H) * float(dw)
	var erim := (float(z["a"]) + float(z["b"])) * 0.97
	var s: Vector3 = z["s"]
	var Hy := H + ek
	if (Hy - s).length() > erim:
		ek += s + (Hy - s).normalized() * erim - Hy
	var par := hn.get_parent() as Node3D
	hn.position = _du_p0 + par.global_basis.inverse() * (skel.global_basis * ek)
	if VEREN_DIK and not hn.has_meta("devir_q"):
		# Rig eşyayı gövdeye _process'te dikler; verenin kolunu _uzat tween'i ondan sonra döndürüyor, çizilen eşya o karenin
		# kol dönüşü kadar yatık kalıyordu. Kavramadan (_kavrama eşyanın dönüşünü okur) önce bu karenin kolunda yeniden dikilir
		hn.basis = rig.held_basis().scaled(hn.basis.get_scale())
	return ek


## Uzatılan eşya düğümü: devir bitti, vazgeçildi ya da eşya elden çıktıysa kayıtlı yerine
func _devir_uzat_bak() -> void:
	if _du_hn == null:
		return
	var dw = kisi.get("_devir_w")
	if is_instance_valid(_du_hn) and _du_hn == rig._held and dw != null and float(dw) > 0.0 and kisi.get("_devir_veren") == true:
		return
	if is_instance_valid(_du_hn):
		_du_hn.position = _du_p0
	_du_hn = null


## W19 adım 16 (Person._el_karis): elden ele vermede kolun dalı değişir (uzanma → tutuş, okuma kenarları; verende tutuş →
## bebeğin kolu). Kol kemikleri devir anındaki pozlarından (yeni _el_karis_no'da alınan görüntü) bu karenin pozuna kayar
func _el_karis(z: Dictionary, kem: Array, hedef: Dictionary) -> void:
	var ek = kisi.get("_el_karis")
	if ek == null:
		return
	# W19M onarım 3: okuyan verenin sol eli sağ el yeni tutuşuna yaklaşırken kenarda kalır (Person._el_sol_tut); karışım
	# tek kolda olabilir (Person._el_karis_yan)
	var tut: bool = z["yan"] == "l" and kisi.get("_el_sol_tut") == true
	var ekf := 1.0 if tut else float(ek)
	var yf = kisi.get("_el_karis_yan")
	if ekf <= 0.0 or (not tut and yf != null and str(yf) != "" and str(yf) != str(z["yan"])):
		return
	var no := int(kisi.get("_el_karis_no"))
	if int(z.get("ek_no", -1)) != no:
		z["ek_no"] = no
		if _kol_anlik_taze(z):
			z["ek_q"] = (z["an_q"] as Array).duplicate()
		else:
			z["ek_q"] = [skel.get_bone_pose_rotation(kem[0]), skel.get_bone_pose_rotation(kem[1]), skel.get_bone_pose_rotation(kem[2])]
		# Elin kayma boyunca döneceği açı (omuzun üstündeki çerçeveye göre): _devir_karis süreyi buna göre uzatır
		var q0: Quaternion = (z["ek_q"][0] as Quaternion) * (z["ek_q"][1] as Quaternion) * (z["ek_q"][2] as Quaternion)
		var q1: Quaternion = (hedef[kem[0]] as Quaternion) * (hedef[kem[1]] as Quaternion) * (hedef[kem[2]] as Quaternion)
		z["ek_aci"] = q0.normalized().angle_to(q1.normalized())
	if int(z.get("ekh_t", -1)) == Engine.get_process_frames():
		return          # bu kol bu karede hedefte karıştı (_el_hedef_karis): kemik slerp'i yok
	var qs: Array = z["ek_q"]
	for i in 3:
		hedef[kem[i]] = (qs[i] as Quaternion).slerp(hedef[kem[i]] as Quaternion, 1.0 - ekf)


## W19M onarım 3 (KAVRAMAAUDIT; tests/run_tests.sh `grep -q "^KAVRAMAAUDIT " && fail=1`): devirde kavrama hedefi yazılan kolda
## kemikler anlık görüntüden slerp'le kayıyordu (_el_karis): el yazılan hedefte değildi. Başsız --chapter=10a --autotest'te
## gösterme çimdiğinde Nihat avuç 0,11-0,18 m, iç oğlanı 0,12 m (kavrama ölçümü: el hedeften 2-21 cm, dönüşü 0,3-1,5 rad; taban 0
## satır). Gösterilen yaprak elin gerçek pozundan yerleşir (_goster_ele): denetim burada "IK hedefe vardı mı"yı ölçer.
## Karışım hedefte yapılır: elin hedefi (yer, dönüş) ve dirsek kutbu karışımın başındaki elden kavrama hedefine kayar, IK bu
## hedefe çözer; denetimin kavrama hedefi (kv_P, kv_A, kv_H, kv_q) aynı dönüşümle bu hedefe taşınır. Dönen: [el, dönüş, kutup]
## ya da boş (karışım yok). GDERI_ELHEDEF0=1: eski yol (kemik slerp'i)
static var EL_HEDEF_KARIS := not OS.has_environment("GDERI_ELHEDEF0")
## W19 e7 (#44): genel eşya kavramasında (_kavrama) karışım hedefte; GDERI_TUTKARIS0=1: eskisi (yalnız yaklaşan alanda)
static var TUT_HEDEF_KARIS := not OS.has_environment("GDERI_TUTKARIS0")

## W19M onarım 3 (Person.receive_from): alanın sağ eli devirde eşyadan kurulan tutuşa mı geçer (gösterilen yaprak değil)
func devir_esya_tutus() -> bool:
	for z: Dictionary in _zincir:
		if z["tur"] == "kol" and z["yan"] == "r":
			return _goster_yaprak(z) == null
	return false

## esya: tutuş eşyadan kurulur (okuma kenarları, düz avuç, eşya çimdiği; Person.receive_from DEVIR_YAKLAS): yaklaşan el henüz
## tutmuyor, kavrama hedefi taşınmaz, bu karede kavrama sayılmaz (kv_t silinir; eşya o sürede buluşmada verenin elinde durur).
## Karışım bitince el tutuşta, KAVRAMAAUDIT eşyaya göre ölçer
func _el_hedef_karis(z: Dictionary, hdf: Vector3, g2: Quaternion, pole: Vector3, esya := false) -> Array:
	var ek = kisi.get("_el_karis")
	if not EL_HEDEF_KARIS or ek == null or float(ek) <= 0.0 or hdf == Vector3.INF:
		return []
	var yf = kisi.get("_el_karis_yan")
	if yf != null and str(yf) != "" and str(yf) != str(z["yan"]):
		return []
	var no := int(kisi.get("_el_karis_no"))
	var kem: Array = z["kem"]
	if int(z.get("ekh_no", -1)) != no:
		# Karışımın başı: iskelet önceki karenin son pozunda (hedef sözlüğü döngüden sonra yazılır)
		z["ekh_no"] = no
		if _kol_anlik_taze(z):
			z["ekh_H"] = z["an_H"]
			z["ekh_q"] = z["an_q2"]
			z["ekh_p"] = z["an_p"]
		else:
			var hp0 := skel.get_bone_global_pose(kem[2])
			z["ekh_H"] = hp0.origin
			z["ekh_q"] = Quaternion(hp0.basis.orthonormalized())
			z["ekh_p"] = skel.get_bone_global_pose(kem[1]).origin - (z["s"] as Vector3)
	var w := 1.0 - float(ek)
	var H1: Vector3 = (z["ekh_H"] as Vector3).lerp(hdf, w)
	var q1: Quaternion = (z["ekh_q"] as Quaternion).slerp(g2.normalized(), w).normalized()
	var p0: Vector3 = (z["ekh_p"] as Vector3).normalized()
	var p1 := pole.normalized() if pole.length() > 0.0001 else p0
	var pl := p0.lerp(p1, w)
	if pl.length() < 0.0001:
		pl = p1
	if esya:
		z.erase("kv_t")
		z["ekh_t"] = Engine.get_process_frames()
		return [H1, q1, pl]
	# Kavrama hedefi elin hedefiyle birlikte taşınır: x → H1 + q1·q⁻¹·(x − H) (iskelet uzayı)
	var dq := q1 * g2.normalized().inverse()
	var gx := skel.global_transform
	var gi := gx.affine_inverse()
	if z.has("kv_P"):
		z["kv_P"] = gx * (H1 + dq * (gi * (z["kv_P"] as Vector3) - hdf))
	if z.has("kv_A"):
		z["kv_A"] = (gx.basis * (dq * (gi.basis * (z["kv_A"] as Vector3)))).normalized()
	if z.has("kv_N"):
		z["kv_N"] = (gx.basis * (dq * (gi.basis * (z["kv_N"] as Vector3)))).normalized()
	if z.has("kv_H"):
		z["kv_H"] = H1
	if z.has("kv_q"):
		z["kv_q"] = q1
	z["ekh_t"] = Engine.get_process_frames()
	return [H1, q1, pl]


## W19 adım 16 (Person.receive_from): elden ele geçen eşya bu karedeki tutuşuna (n'nin az önce yazılan dünya dönüşümü)
## çerçeveye (cer: el kemiği ya da iskelet) göre yerel dönüşümünü kaydırarak varır: başlangıç, GDeri'nin onu ilk yerleştirdiği
## karedeki yeri (esk). Süre en az Person.DEVIR_SN, büyük açıda açısal hız tepesi Person.DEVIR_ACI_HIZ'ı aşmaz
## el: çerçeve el kemiği; eşya elin çevresinde döner (eşyanın elde kalan noktası başla son arasında kayar, elin yerinde
## durur). Kendi ortası çevresinde dönen yaprağın kenarı yarım turda elden 16 cm açılıyordu (stüdyo v18r)
static var DEVIR_SINIR := not OS.has_environment("GDERI_DEVIRSINIR0")

func _devir_karis(n: Node3D, cer: Transform3D, esk: Transform3D, el := false) -> void:
	var d: Dictionary = n.get_meta("gd_devir")
	var ci := cer.affine_inverse()
	var hedef := ci * n.global_transform
	if not d.has("r0"):
		# esk: Person'ın devirde kaydettiği dünya yeri (Rig gösterilen eşyanın düğümünü her karede gövdeye dikler: devir
		# GDeri'den sonraki karede olunca bu kareye gelene dek yaprak 180° dönmüş oluyordu, stüdyo v17r)
		d["r0"] = ci * (d["esk"] as Transform3D if d.has("esk") else esk)
		var aci := Quaternion((d["r0"] as Transform3D).basis.orthonormalized()).angle_to(Quaternion(hedef.basis.orthonormalized()))
		if d.get("el", false):
			# Elin kendi dönüşü de eşyayı döndürür (_el_karis): dünyadaki dönüş en çok ikisinin toplamı (yarım tur üstü yok)
			var ea := 0.0
			for z: Dictionary in _zincir:
				if z["tur"] == "kol" and int(z.get("ek_no", -1)) == int(kisi.get("_el_karis_no")):
					ea = maxf(ea, float(z.get("ek_aci", 0.0)))
			aci = minf(aci + ea, PI)
		d["sure"] = maxf(float(d.get("en", Person.DEVIR_SN)), 1.5 * aci / Person.DEVIR_ACI_HIZ)
		d["t"] = -float(d.get("bek", 0.0))          # W19M onarım 3: alanın elleri yaklaşırken (Person.DEVIR_YAKLAS) eşya durur
		if d.get("el", false) and kisi.has_method("_el_karis_bas"):
			# Alanın kolu da aynı sürede kayar: gösterilen yaprak alanın elinde 180° döner (yüzü karşıya); el DEVIR_KOL'da,
			# yaprak elin çerçevesinde 1,35 sn'de dönünce ikisi toplanıp yaprak kare başı 26° dönüyordu (stüdyo v11)
			kisi._el_karis_bas(float(d["sure"]))
	# Okunan eşya karede birkaç kez yerleşir (iki kolun dalı ve _son_ic): süre karede bir kez ilerler (yoksa kayma tek karede
	# biterdi: okuyan alanda kâğıt bir karede 29°, 14 cm; stüdyo v7o)
	var f := Engine.get_process_frames()
	if int(d.get("f", -1)) != f:
		d["f"] = f
		d["t"] = float(d["t"]) + maxf(_sdt, get_process_delta_time())
		d["q_once"] = d.get("q_son")
	var w := smoothstep(0.0, 1.0, float(d["t"]) / float(d["sure"]))
	if w >= 1.0 and not DEVIR_SINIR:
		n.remove_meta("gd_devir")
		return
	var r0: Transform3D = d["r0"]
	var ara := r0.interpolate_with(hedef, w) if w < 1.0 else hedef
	if el and w < 1.0:
		var a := (r0.affine_inverse() * Vector3.ZERO).lerp(hedef.affine_inverse() * Vector3.ZERO, w)
		ara.origin = -(ara.basis * a)
	var x := cer * ara
	if DEVIR_SINIR:
		# W19M onarım (Ö4, çürütücü mv1: oyunda 10a Nihat'ın okumadan gösterme tutuşuna geçişinde yaprak 17-23°, 12'de iç
		# oğlanının elinde 19-29°/kare (1/15 sn) dönüyordu). Süre yalnız yaprağın ele göre dönüşünü sınırlıyordu; elin kendi
		# dönüşü (kol dalı değişirken, kol inerken) üstüne biniyordu. Dünyadaki dönüş kare başı Person.DEVIR_ACI_HIZ × dt'yi
		# (15 fps'te 13,4°) ve Person.DEVIR_KARE_EN'i (oyun yakalamasında dt 0,1 sn'yi aşan kareler) aşmaz; el çerçevesinde
		# yaprağın elde kalan noktası yerinde kalır. Sınır yetişemezse kayma bitmez: eşya tutuşa varınca biter (sonda tek
		# kare atlama yok). GDERI_DEVIRSINIR0=1: eski yol
		var sc := x.basis.get_scale()
		var qx := x.basis.orthonormalized().get_rotation_quaternion()
		var qo = d.get("q_once")
		var kalan := 0.0
		if qo != null:
			var aci := (qo as Quaternion).angle_to(qx)
			var en := minf(Person.DEVIR_ACI_HIZ * maxf(maxf(_sdt, get_process_delta_time()), 1.0 / 120.0), Person.DEVIR_KARE_EN)
			if aci > en:
				var pv := x.affine_inverse() * cer.origin if el else Vector3.ZERO
				qx = (qo as Quaternion).slerp(qx, en / aci)
				kalan = aci - en
				var b2 := Basis(qx).scaled(sc)
				x = Transform3D(b2, cer.origin - b2 * pv) if el else Transform3D(b2, x.origin)
		d["q_son"] = qx
		if w >= 1.0 and kalan < 0.02:
			n.remove_meta("gd_devir")
	n.global_transform = x


## Küçük kart (kartvizit; _kucuk_okunan) tek elle, gösterilen yaprağın kart tutuşunun aynası (_goster_tutus, okuyan kip):
## başparmak okunan yüzde alttan, işaret ile orta kartın arkasında yukarı, avuç okuyana dönük, ön kol aşağıdan; kart
## çenenin altında, bir karış önde, okuyan elin yanına kayık, yüzü göze dönük. 0.99.144 inceleme11 (iki ajan, 3 Hikmet
## 6/6–7): kart göğsün önünde 55° yatık, yan kenarından çimdikle tutuluyordu: önden yatay ince şerit, yandan "yumruğun
## içinde sigara gibi"; alttan çimdikte de parmak sırası kartı çapraz kesiyordu (orta parmak kartı deliyor, yüzük ile serçe
## okunan yüzün önünde; tests/_karakter/kesisim.gd)
const OKU_KART_INIS := 0.06
const OKU_KART_ON := 0.22
const OKU_KART_YAN := 0.05

## [kartın ortasının hedefi, okunan yüzün normali (göze)] iskelet uzayında; dis: okuyan kolun dış yanı
func _kart_oku_hedef(asagi: Vector3, ileri: Vector3, dis: Vector3) -> Array:
	var omuz := Vector3.ZERO
	var n := 0
	for z: Dictionary in _zincir:
		if z["tur"] == "kol":
			omuz += skel.get_bone_global_pose(z["kem"][0]).origin
			n += 1
	var orta := omuz / maxf(n, 1)
	var gx := skel.global_transform
	var oy := maxf((gx * orta).y - kisi.global_position.y, 0.6) / maxf(gx.basis.get_scale().x, 0.0001)
	var yuk := -asagi
	var T := orta - yuk * OKU_KART_INIS * oy + ileri * OKU_KART_ON * oy + dis * OKU_KART_YAN * oy
	var goz := orta + yuk * 0.2 * oy + ileri * 0.06 * oy
	if _bas_i >= 0:
		goz = skel.get_bone_global_pose(_bas_i).origin + yuk * 0.05 * oy + ileri * 0.07 * oy
	return [T, (goz - T).normalized()]


## 0.99.141 (Fable: kadın mektup, işçi formu; oyunda 9'da paşanın mektubu, 12'de Nihat'ın formu, el değiştirmeler):
## gösterilen (okunmayan) ince yaprak bebeğin elinin ortasındaydı; kâğıdın yarısı ön kolun üstüne yatıyor, yenin içinden
## geçiyordu. Yaprak bir kez elin ötesine kayar: dirseğe bakan kenarı avuçta (çimdik o kenarı tutar), gövdesi bilekten
## öteye uzanır. Dönen eşya (spin) ve okunan eşya (_okunan_yerlestir) dokunulmaz.
func _gosterilen_yerlestir() -> void:
	var hn := rig._held
	if hn == null or not is_instance_valid(hn) or rig._held_read or hn.get_child_count() == 0:
		return
	if rig._held_tw != null and rig._held_tw.is_valid():
		return
	var m := hn.get_child(0) as Node3D
	if m == null or int(m.get_meta("gd_goster", -1)) == hn.get_instance_id():
		return
	m.set_meta("gd_goster", hn.get_instance_id())
	var k := _yaprak(m)
	if k.size == Vector3.ZERO:
		return
	# Rig.hold_item: eşya dirseğin altında, düğümün +y'si dirseğe doğru. Kutunun dirseğe en yakın kenarı elin 1,2 cm üstüne
	var ust := -INF
	for i in 8:
		ust = maxf(ust, (m.transform * k.get_endpoint(i)).y)
	m.position.y -= ust - 0.012


## W19 FX-C: elde taşınan yassı eşya (tepsi, tabak, sini; Rig.hold_item, okunmayan, dönmeyen) modelin kendi çerçevesinde
## taşıma yerine konur. Eşya bebeğin dirseğinin çocuğudur; bebeğin "göster" kolu (omuz -0,9, dirsek -0,95) eşyayı modelin
## kolunun boyuna göre çok öne koyuyordu: model kolu omuzdan öne dümdüz uzanıyor ("robot kol"), tepsi ele alındığı karede
## kolun dönüşüyle 30-45° yatık görünüyordu (3, Hikmet çay tepsisi; kusurlar.md 3). Gerçek garson tutuşu: üst kol gövdenin
## yanında hafif önde, dirsek ~90°, ön kol yatay, el tepsinin altında ortada, tepsi yatay. Taban (en geniş yatay ağ) alt
## yüzünün ortası avucun üstüne gelir; düğüm gövdeye dik (Rig'in dikliği). Kavrama (_kavrama "duz") el hedefini tepsinin
## altından kurar. GDERI_FXC0=1: eski yol
static var FXC_YASSI := not OS.has_environment("GDERI_FXC0")
## Üst kolun dikeyden öne açısı (rad) ve dirseğin dışa payı (omuz–el boyu başına); ön kol yatay
const YASSI_UST_ON := 0.3
const YASSI_DIS := 0.04
## Avuç ortasının bilekten ön kol doğrultusunda uzaklığı (ön kol boyu başına) ve tabanın avuç üstündeki payı (m)
const YASSI_AVUC := 0.22
const YASSI_PAY := 0.012
## Ele alınan yassı eşyanın tutuş yerinden taşıma yerine kayma süresi (sn); bu karede yerleştirilen düğüm ve başlangıcı
const YASSI_GECIS := 0.3
var _yassi_n = null
var _yassi_w := 1.0
var _yassi_0 := Transform3D()

## Eşya yassı taşınan mı: en geniş yatay alanlı ağın kalınlığı en dar yanının YASSI_ORAN'ından az, dar yanı en az 12 cm.
## Döner: [tabanın alt yüzünün ortası (düğüm uzayı)] ya da boş; düğüm başına önbellek
const YASSI_ORAN := 0.2
func _yassi_taban(hn: Node3D) -> Array:
	var m := hn.get_child(0) as Node3D if hn.get_child_count() > 0 else null
	if m == null:
		return []
	if m.has_meta("_fxc_yassi"):
		return m.get_meta("_fxc_yassi")
	var inv := hn.global_transform.affine_inverse()
	var sc := hn.global_basis.get_scale()
	var en_alan := 0.0
	var sonuc: Array = []
	for c in [m] + m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var a := mi.get_aabb()
		var ab := AABB()
		for i in 8:
			var q: Vector3 = inv * (mi.global_transform * a.get_endpoint(i))
			ab = AABB(q, Vector3.ZERO) if i == 0 else ab.expand(q)
		var bx := ab.size * sc
		var alan := bx.x * bx.z
		if alan > en_alan:
			en_alan = alan
			var dar := minf(bx.x, bx.z)
			if dar >= 0.12 and bx.y < dar * YASSI_ORAN:
				sonuc = [Vector3(ab.get_center().x, ab.position.y, ab.get_center().z)]
			else:
				sonuc = []
	if IKI_EL_YUK and not m.has_meta("iki_el_tepsi") and not m.has_meta("tek_el"):
		var yk := _yuk_kutu(m, inv, sc)
		if yk.size() > 1:
			m.set_meta("iki_el_tepsi", yk[1])
			if sonuc.is_empty():
				sonuc = [yk[0]]
	m.set_meta("_fxc_yassi", sonuc)
	return sonuc


## Elde taşınan geniş, yatık yük (katlı kaftan, bohça, sini, tepsi) tek elle tutulmaz: Tercüman Lütfi'nin katlı kaftanı (10h) sağ
## elinin üstünde havada duruyor, öbür eli yanında boşlukta kalıyordu. Görünen ağların birleşik kutusu en az IKI_EL_EN boyunda,
## IKI_EL_DAR eninde ve eninin yarısından alçaksa yük iki avucun üstündedir (_tepsi_el). Tek elde kalması istenen eşyada "tek_el"
## metası. Döner: [tabanın ortası (düğüm uzayı), yarı boy (m)] ya da boş
const IKI_EL_EN := 0.27
const IKI_EL_DAR := 0.2
static var IKI_EL_YUK := not OS.has_environment("GDERI_IKIELYUK0")

func _yuk_kutu(m: Node3D, inv: Transform3D, sc: Vector3) -> Array:
	var ab := AABB()
	var var_mi := false
	for c in [m] + m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var g: Node = mi
		var gizli := false
		while g is Node3D and g != m.get_parent():
			gizli = gizli or not (g as Node3D).visible
			g = g.get_parent()
		if gizli:
			continue
		var a := mi.get_aabb()
		for i in 8:
			var q: Vector3 = inv * (mi.global_transform * a.get_endpoint(i))
			ab = ab.expand(q) if var_mi else AABB(q, Vector3.ZERO)
			var_mi = true
	if not var_mi:
		return []
	var b := ab.size * sc
	var dar := minf(b.x, b.z)
	var en := maxf(b.x, b.z)
	if en < IKI_EL_EN or dar < IKI_EL_DAR or b.y > dar * 0.62 or b.y < 0.012:
		return []
	return [Vector3(ab.get_center().x, ab.position.y, ab.get_center().z), minf(b.x * 0.5, 0.26)]


## W20 FX-E (3. tur, #3c): sallanan iş aletinin kişisi her karede güncellenir. Alet bebeğin dirseğinin çocuğu; seyreltilen
## (atlanan) karede modelin eli son çizilen yerde kalırken alet bebeğin koluyla gidiyordu: 20 hamal-3 (kameraya 13+ m) balta
## eline 30 cm uzakta, havada (c2 hamal-2 tamyan #06). Alet, son yazılan kareden beri kişiye göre ALET_OYNA'dan çok yol aldıysa
## bu kare atlanmaz; duran alette seyreltme sürer. GDERI_FX3E0=1 / GDERI_FX3EALETKARE0=1: eski
static var FX3E_ALETKARE := _fx3e and not OS.has_environment("GDERI_FX3EALETKARE0")
const ALET_OYNA := 0.012
var _alet_yer: Array = []

func _alet_uclari() -> Array:
	var l: Array = []
	var ts = kisi.get("_tools")
	if ts is Array:
		var ters := (kisi as Node3D).global_transform.affine_inverse()
		for t in ts:
			if is_instance_valid(t) and t is Node3D and (t as Node3D).is_visible_in_tree():
				var g: Transform3D = ters * (t as Node3D).global_transform
				l.append(g.origin)
				l.append(g.origin + g.basis.y.normalized() * 0.5)      # aletin uzak ucu (sap +Y)
	return l


func _alet_yaz() -> void:
	var ts = kisi.get("_tools")
	if ts is Array and not (ts as Array).is_empty():
		_alet_yer = _alet_uclari()


func _alet_oynadi() -> bool:
	if not FX3E_ALETKARE or _seyrek <= 0 or _alet_yer.is_empty() or not kisi.is_visible_in_tree():
		return false
	var l := _alet_uclari()
	if l.size() != _alet_yer.size():
		return not l.is_empty()
	for i in l.size():
		if (l[i] as Vector3).distance_to(_alet_yer[i]) > ALET_OYNA:
			return true
	return false


## W19 FX-C: yassı taşınan eşyayı tutan görünür kişi her karede güncellenir. Eşya bebeğin dirseğinin çocuğu; seyreltilen
## (atlanan) karede model eli son çizilen pozda kalırken tepsi bebeğin görünmeyen koluyla (Rig.hold_item kol tween'i) kayıyordu:
## s4/a3 yuru2 #0 tepsi uyluk hizasında, #1 göğüs hizasında, model eli belde avuç aşağı (iki karede elden kopuk)
func _yassi_tutulan() -> bool:
	if not FXC_YASSI or _seyrek <= 0 or not kisi.is_visible_in_tree():
		return false
	var hn := rig._held
	if hn == null or not is_instance_valid(hn) or rig._held_read or not hn.is_visible_in_tree():
		return false
	return not _yassi_taban(hn).is_empty()


## W20 FX-E (#5): masaya inen tepsi yatay kalır (gövdenin öne eğilişini almaz). GDERI_FXE0=1 / GDERI_FXEYATAY0=1: eski yol
static var FXE_YATAY := not OS.has_environment("GDERI_FXE0") and not OS.has_environment("GDERI_FXEYATAY0")

## W20 FX-E (3. tur, #3a: 3 Hikmet'in çay tepsisi; çürütücü 2 "el/manşet tepsinin yüzeyini deliyor, 12/12 kare; bırakırken yen ve
## bilek tepsiyi deliyor"). Ölçülen kök: tek avuçlu garson tutuşunda ön kol yatay ve tepsinin ALTINDA boydan boya geçiyordu;
## avucun yarı kalınlığı 2,5 cm, Hikmet'in hırka yeni ise bilek çevresinde 6 cm yarıçaplı: yen tepsinin 17 cm'lik diskini alttan
## üste deliyor (tasi_kare tepsi: yüzeyin üstünde kalan yen köşesi). Şimdi tepsi iki elle, iki yanından tutulur: avuçlar tepsinin
## kişiye yakın iki köşesinin altında (merkezden TEPSI_EL_R × yarıçap, TEPSI_EL_ACI geride), parmaklar altta öne-içe açık, baş
## parmaklar dışta; ön kollar diskin DIŞINDAN ve aşağıdan gelir, dirsekler gövdenin yanında ~90°. Tepsi karnın TEPSI_KARIN
## önünde, dirsekten TEPSI_YUK yukarıda. Eşya bunu "iki_el_tepsi" metasıyla ister (Chapter3 çay tepsisi). Bırakış
## Chapter3.tepsi_koy3 (fxe_koy, fxe_el). GDERI_FX3E0=1 / GDERI_FX3ETEPSI0=1: tek avuç
static var FX3E_TEPSI := _fx3e and FXC_YASSI and FXE_YATAY and not OS.has_environment("GDERI_FX3ETEPSI0")
const TEPSI_EL_R := 0.92
const TEPSI_EL_ACI := 0.55      # avucun yandan geriye (kişiye) açısı (rad)
const TEPSI_EL_ICE := 0.5       # parmakların önden içe açısı (rad)
const TEPSI_KARIN := 0.05
const TEPSI_YUK := 0.07
var _yassi_kare := -1
var _yassi_son := false

func _tepsi_iki_mi() -> bool:
	if not FX3E_TEPSI:
		return false
	var hn := rig._held
	if hn == null or not is_instance_valid(hn) or hn.get_child_count() == 0 or rig._held_read:
		return false
	if IKI_EL_YUK and not hn.get_child(0).has_meta("_fxc_yassi"):
		_yassi_taban(hn)
	return hn.get_child(0).has_meta("iki_el_tepsi")


func _kol_z(yan: String) -> Dictionary:
	for z: Dictionary in _zincir:
		if z["tur"] == "kol" and z["yan"] == yan:
			return z
	return {}


## İki elle tutulan tepside bu kolun el hedefi: [bilek, dönüş, dirsek kutbu] (iskelet uzayı)
func _tepsi_el(z: Dictionary, skel_inv: Transform3D) -> Array:
	var b: Dictionary = z.get("kv_b", {})
	var hn := rig._held
	var tb := _yassi_taban(hn)
	if b.is_empty() or tb.is_empty():
		return []
	var olc := skel.global_transform.basis.get_scale().x
	var tx := hn.global_transform
	var yuk := tx.basis.y.normalized()
	var on := tx.basis.z.normalized()
	var x := tx.basis.x.normalized()
	var s_w := skel.global_transform * (z["s"] as Vector3)
	var yan := x if (s_w - tx.origin).dot(x) >= 0.0 else -x
	var R: float = float(hn.get_child(0).get_meta("iki_el_tepsi")) * TEPSI_EL_R
	var fd := (on * cos(TEPSI_EL_ICE) - yan * sin(TEPSI_EL_ICE)).normalized()
	var alt := tx * (tb[0] as Vector3) + (yan * cos(TEPSI_EL_ACI) - on * sin(TEPSI_EL_ACI)) * R - yuk * 0.004
	# Bırakış: eller parmak yönünün tersine (geriye ve dışa) kayar, tepsinin altından çıkar
	alt -= fd * float(hn.get_meta("fxe_el", 0.0))
	# G38: el çekilirken tabanın altında yalnız aşağı kıvrık parmak uçları kalır; avuç o kadar kalkar, uçlar tabana değer
	alt += yuk * float(hn.get_meta("fxe_kalk", 0.0))
	z["kv_tur"] = "duz"
	z["kv_yassi"] = true
	var r_s := 0.25 / olc
	var yk := (skel_inv.basis * yuk).normalized()
	var fdk := (skel_inv.basis * fd).normalized()
	var bb := rig.body.global_basis.orthonormalized()
	var pole := skel_inv.basis * (-bb.y + yan * 0.3 - bb.z * 0.45)
	var son := _kavra_son(z, b, skel_inv * alt + yk * r_s, fdk.cross(yk).normalized(), fdk, r_s, olc, yk, pole)
	if _kay_w > 0.0 and z["yan"] == "l":
		z.erase("kv_P")      # karışımda tepsiyi sağ el taşır, sol el yaklaşır (okunan eşyanın kuralı, FXE_KAY2)
	return son


## İki elle tutulan tepsinin merkezi m (tabanın ortası, dünya) olsa kolların erimine göre en büyük bilek uzaklığı (1 = dümdüz
## kol). Chapter3.tepsi_koy3 çömelmeyi bununla bulur
func tepsi_erim(m: Vector3, on: Vector3, r: float) -> float:
	var en := 0.0
	var gx := skel.global_transform
	var olc := gx.basis.get_scale().x
	for z: Dictionary in _zincir:
		if z["tur"] != "kol":
			continue
		var s_w := gx * (z["s"] as Vector3)
		var x := Vector3.UP.cross(on).normalized()
		var yan := x if (s_w - m).dot(x) >= 0.0 else -x
		var fd := (on * cos(TEPSI_EL_ICE) - yan * sin(TEPSI_EL_ICE)).normalized()
		var w := m + (yan * cos(TEPSI_EL_ACI) - on * sin(TEPSI_EL_ACI)) * r * TEPSI_EL_R - fd * 0.08 - Vector3(0, 0.03, 0)
		en = maxf(en, (w - s_w).length() / ((float(z["a"]) + float(z["b"])) * olc))
	return en


func _yassi_yerlestir(z: Dictionary, skel_inv: Transform3D) -> bool:
	if FX3E_TEPSI and _tepsi_iki_mi():
		# Karede bir kez (iki kol da çağırır)
		if _yassi_kare != Engine.get_process_frames():
			_yassi_kare = Engine.get_process_frames()
			_yassi_son = _yassi_yerlestir2(_kol_z("r"), skel_inv)
		return _yassi_son
	return _yassi_yerlestir2(z, skel_inv)


func _yassi_yerlestir2(z: Dictionary, skel_inv: Transform3D) -> bool:
	if not FXC_YASSI or z.is_empty() or z["yan"] != "r":
		return false
	var hn := rig._held
	if hn == null or not is_instance_valid(hn) or rig._held_read or not hn.is_visible_in_tree() \
			or (rig._held_tw != null and rig._held_tw.is_valid()) or hn.has_meta("devir_q") or hn.has_meta("gd_devir") \
			or kisi.get("_devir_veren") == true or float(kisi.get("_el_karis") if kisi.get("_el_karis") != null else 0.0) > 0.0 \
			or _yassi_taban(hn).is_empty():
		_yassi_n = null
		return false
	var tb := _yassi_taban(hn)
	var bb := rig.body.global_basis.orthonormalized()
	var asagi := (skel_inv.basis * -bb.y).normalized()
	var ileri := (skel_inv.basis * bb.z).normalized()
	var s: Vector3 = z["s"]
	var hp: Vector3 = (_grest[_hip_i] as Transform3D).origin
	var dis := s - hp
	dis -= asagi * dis.dot(asagi) + ileri * dis.dot(ileri)
	dis = dis.normalized() if dis.length() > 0.0001 else Vector3.ZERO
	var a: float = z["a"]
	var b: float = z["b"]
	# Dirsek: omzun altında üst kol boyu, YASSI_UST_ON kadar öne, biraz dışa; el (avuç ortası) dirsekten ön kol boyu öne
	var E := s + (asagi * cos(YASSI_UST_ON) + ileri * sin(YASSI_UST_ON)) * a + dis * YASSI_DIS * (a + b)
	var avuc := E + ileri * b * (1.0 + YASSI_AVUC)
	var T := skel.global_transform * avuc + bb.y * YASSI_PAY * 2.0
	if _tepsi_iki_mi():
		# W20 FX-E (3. tur): gövdenin ortasında, karnın önünde, dirseğin biraz üstünde
		var gx := skel.global_transform
		var olc := gx.basis.get_scale().x
		var r_t := float(hn.get_child(0).get_meta("iki_el_tepsi"))
		var gv := _kuc_govde_on((skel_inv.basis * bb.y).normalized(), (skel_inv.basis * bb.x).normalized(), ileri, olc)
		var kalca := gx * hp
		var yc := (gx * s - kalca).dot(bb.y) - a * olc * cos(YASSI_UST_ON) + TEPSI_YUK
		var on_u := 0.1
		for ib in range(int(floorf((yc - 0.1) / KUC_BANT)), int(floorf((yc + 0.08) / KUC_BANT)) + 1):
			if gv.has(ib):
				on_u = maxf(on_u, maxf(float(gv[ib][0]), float(gv[ib][1])))
		T = kalca + bb.y * yc + bb.z * (on_u + TEPSI_KARIN + r_t)
	var Tl: Vector3 = tb[0]
	var xb := bb.scaled(hn.global_basis.get_scale())
	var hedef := Transform3D(xb, T - xb * Tl)
	# Ele alındığı yerden (bebeğin tutuş pozu, yürüme başında göğüs önü) taşıma yerine YASSI_GECIS'te kayar: yerleştirme
	# tek karede olunca el donmuş/bebek pozunda göğüste, tepsi 25 cm aşağıda belde kalıyordu (s2/a3 yuru2 #0-#2). Başlangıç
	# iskelet uzayında tutulur (yürürken dünyada geride kalmaz)
	var gi := skel.global_transform.affine_inverse()
	if not is_instance_valid(_yassi_n) or _yassi_n != hn:
		_yassi_n = hn
		_yassi_w = 0.0
		_yassi_0 = gi * hn.global_transform
		if _tepsi_iki_mi():
			# W20 FX-E (3. tur): bardaklı tepsi ele alındığı ilk kareden yatay (bebeğin tutuş dönüşü eğik)
			_yassi_0 = gi * Transform3D(xb, hn.global_transform * Tl - xb * Tl)
	_yassi_w = minf(1.0, _yassi_w + get_process_delta_time() / YASSI_GECIS)
	if _yassi_w < 1.0:
		var t0 := skel.global_transform * _yassi_0
		var k := smoothstep(0.0, 1.0, _yassi_w)
		var q := Quaternion(t0.basis.orthonormalized()).slerp(Quaternion(xb.orthonormalized()), k)
		hedef = Transform3D(Basis(q).scaled(hn.global_basis.get_scale()), t0.origin.lerp(hedef.origin, k))
	if hn.has_meta("fxe_koy"):
		# W20 FX-E (#5, chapter3 _tepsi_koy): bırakılacak tepsi taşıma yerinden masaya iner (tabanın altı masanın üstünde,
		# yatay); el tepsinin altında kalır
		var ky: Array = hn.get_meta("fxe_koy")
		var hk := Transform3D(xb, (ky[0] as Vector3) - xb * Tl)
		if FXE_YATAY:
			# Öne eğilen gövdenin tabanı (bb) tepsiyi 34-38° yatırıyordu (stüdyo tepsi_kare yan 1,10: bardaklar dökülecek
			# açıda, tepsinin yarısı sandığın içinde): iniş boyunca tepsi gövdenin yalnız yönünü (yaw) alır, yatay kalır
			var fz := bb.z
			fz.y = 0.0
			if fz.length() > 0.01:
				fz = fz.normalized()
				var lb := Basis(Vector3.UP.cross(fz).normalized(), Vector3.UP, fz).scaled(hn.global_basis.get_scale())
				hedef = Transform3D(lb, hedef.origin + hedef.basis * Tl - lb * Tl)
				hk = Transform3D(lb, (ky[0] as Vector3) - lb * Tl)
		if FXE_YATAY and ky.size() > 3 and float(ky[2]) != 0.0:
			# W20 FX-E onarım (Chapter3.tepsi_koy2 B-C): tepsi uzak kenarının (masada) üstünde eğik, yakın yanı kalkık
			var fz2 := bb.z
			fz2.y = 0.0
			if fz2.length() > 0.01:
				fz2 = fz2.normalized()
				var lb2 := Basis(Vector3.UP.cross(fz2).normalized(), Vector3.UP, fz2).scaled(hn.global_basis.get_scale())
				var bt := Basis(Vector3.UP.cross(fz2).normalized(), float(ky[2])) * lb2
				var sc2 := maxf(hn.global_basis.get_scale().x, 0.001)
				var uzak: Vector3 = (ky[0] as Vector3) + fz2 * float(ky[3])
				hk = Transform3D(bt, uzak - bt * (Tl + Vector3(0, 0, float(ky[3]) / sc2)))
		hedef = hedef.interpolate_with(hk, smoothstep(0.0, 1.0, clampf(float(ky[1]), 0.0, 1.0)))
	hn.global_transform = hedef
	_ciz(hn)
	# W20 FX-E onarım: masaya oturan tepsi (fxe_koy tam ağırlık) çizilen eli izlemez; el tepsiye gider
	_yassi_iz = [] if FXE_YATAY and hn.has_meta("fxe_koy") and float((hn.get_meta("fxe_koy") as Array)[1]) >= 0.999 else [hn, z]
	return true


## W19 FX-C: taşıma yeri kolun IK hedefidir; kol o karede hedefi çizmiyorsa (K1 geçişi: yürüme başında donmuş kol hedefi
## _kol_don, _kay_w karışımı, wk < 1 Tripo karışımı, _el_karis) tepsi taşıma yerinde, el başka yerde kalıyordu: 3'te Hikmet
## yürümeye başlarken tepsi boş elin 25 cm altında havada (s2/a3 yuru2 #1-#2). Aktarım bitince elin çizilen bileği ile IK
## hedefi arasındaki fark kadar tepsi kaydırılır (yatay kalır): tepsi her karede çizilen eli izler
var _yassi_iz: Array = []
func _yassi_el_izle() -> void:
	if _yassi_iz.is_empty():
		return
	var hv = _yassi_iz[0]
	var z: Dictionary = _yassi_iz[1]
	_yassi_iz = []
	if not is_instance_valid(hv) or hv != rig._held or not z.get("ik_bu", false) or not z.has("hedef_w"):
		return
	var hn := hv as Node3D
	var el := skel.global_transform * skel.get_bone_global_pose(z["kem"][2]).origin
	var d: Vector3 = el - (z["hedef_w"] as Vector3)
	if d.length() > 0.002:
		hn.global_position += d
		_ciz(hn)


## W19 k23 (KAVRAMAAUDIT, 23 İsmail'e verilen kartvizit; başsız birN 2/4, kalasL+f31 2/2): K1 geçiş karışımında (_kay_w,
## W19 K1 tur 2) eşyayı yeni alan kolun kemikleri bir önceki karenin hedefinden (_kay_q) kavramaya kayar; eşya (Rig.hold_item
## kabı, gizli bebeğin elinde) ve onun üstündeki kavrama hedefi (kv_P) ise yeni tutuştaydı. Karışımın ilk karesinde (_kay_w 1)
## el eski pozda, kart 0,54 m ötede havadaydı (izli koşular t2-t4, f=26: el (-22,83, 0,89, -14,08), kart (-22,44, 1,27, -14,09));
## yavaş karede (dt >= KARISIM) w2 aynı karede 1'e vardığından KAVRAMAAUDIT o kareyi ölçebiliyordu (1 sn'lik saat o kareye
## denk gelince). Eşya çizilen elle taşınır: el kemiğinin çizilen dönüşümü ile IK'nın hedeflediği dönüşüm (ik_arg) arasındaki
## katı dönüşüm eşyaya ve onun üstündeki kavrama hedefine (kv_P, kv_A, hedef_w; iskelet uzayında kv_H, kv_q) birlikte
## uygulanır. Eşyanın dirseğe göre yerel dönüşümü bir sonraki aktarımın başında geri konur (_kay_esya_geri): bebeğin elini
## izlemeyi sürdürür, karışım söndükçe fark sıfıra iner. Tepsi (FX-C _yassi_el_izle), okunan (_okunan_yerlestir), gösterilen
## yaprak (_goster_ele) ve devirdeki eşya (Person.receive_from) kendi yollarında; model kalkan karede (_kol_yeniden) kol
## hedefe çözülür, karışım yok. GDERI_KAYESYA0=1: eski yol
static var KAY_ESYA := not OS.has_environment("GDERI_KAYESYA0")
## W20 FX-E (#7a): tepsi (FX-C yassı) ve gösterilen yaprak da çizilen elle taşınır. İkisi kendi yollarında çizilen elden
## yerleşiyordu (yaprak _goster_ele, tepsi _yassi_el_izle) ama bu ikisi KAVRAMAAUDIT'ten (_guncelle) SONRA çalışıyor, kavrama
## hedefi (kv_P) de planlanan tutuşta kalıyordu: karışım karesinde el eşyadan "ayrılmış" ölçülüyor (12:nihat iç oğlanı f=110
## avuç 8,5 cm, GDERI_YOKLA1), aynı karede eşya bir kare geç ele geliyordu. Şimdi aynı katı dönüşüm (çizilen · plan⁻¹) bu
## eşyalara ve kavrama hedeflerine de denetimden önce uygulanır; sonra kendi yolları çizilen elden aynı yere koyar.
## GDERI_FXE0=1 / GDERI_FXEKAY0=1: eski yol
static var FXE_KAY_TUM := not OS.has_environment("GDERI_FXE0") and not OS.has_environment("GDERI_FXEKAY0")
## W20 FX-E onarım (#7a, çürütücü önemli 5): POZİTİF DENETİM (tests/_fxe/kay_kare konus=1: satır sonundan 0,3 sn sonra ele
## eşya, karışım gerçekten başlıyor; her kare KAVRAMAAUDIT koşulları) tur 1'in gösterilen yaprak payının ETKİSİZ olduğunu
## gösterdi: döngü kabzanın eşyasını kv_e'den arıyor, gösterme tutuşu (_goster_tutus) kv_e yazmıyor, yaprak hiç taşınmıyordu
## (60 fps: karışımın denetlenebilir 5 karesinde avuç 21 cm, 3 fps 32 cm). Okunan (iki el, _held_read) baştan dışarıdaydı
## (60 fps avuç 17 cm). Şimdi: gösterilen yaprak kv_e'siz de (yaprak tutulan düğümün içinde) taşınır; okunan eşyayı karışımda
## SAĞ el taşır (eşya ve sağ kabza çizilen sağ elle), sol el o sürede kenara YAKLAŞIR: kavramaz, parmaklar açık (_rahat),
## kabzası yazılmaz (devirde yaklaşan elin kuralı, _el_hedef_karis esya); karışım bitince kenarı kavrar.
## GDERI_FXE0=1 / GDERI_FXEKAY0=1 / GDERI_FXEKAY20=1: tur 1 yolu
static var FXE_KAY2 := FXE_KAY_TUM and not OS.has_environment("GDERI_FXEKAY20")
const KAY_ESYA_META := "gd_kay_x"
var _kay_tasinan: Node3D = null
## W20 (#58): model kalkınca onunla taşınan eşyalar (_kol_yeniden); sonraki aktarımın başında geri konur
var _kalk_tasinan: Array[Node3D] = []
## W20 FX-E onarım (#7a): bu karede taşınan eşyaya uygulanan dünya dönüşümü (okunan eşya denetimden sonra _okunan_yerlestir ile
## yeniden yerleşir; çizilen karede de aynı taşıma uygulanır)
var _kay_dw := Transform3D.IDENTITY

func _kay_esya_geri() -> void:
	# W20 (#58): model kalkınca (_kol_yeniden) onunla taşınan eşyalar da geri konur
	if not _kalk_tasinan.is_empty():
		var kl := _kalk_tasinan
		_kalk_tasinan = []
		for k in kl:
			if is_instance_valid(k):
				_esya_geri_koy(k)
	if _kay_tasinan == null:
		return
	var n = _kay_tasinan
	_kay_tasinan = null
	if is_instance_valid(n):
		_esya_geri_koy(n)


## Eşya bu arada silinmiş olabilir (24o: kalkışta taşınan eşya bir sonraki aktarımdan önce serbest): çağıran geçerliliğe bakar
func _esya_geri_koy(n: Node3D) -> void:
	if n.has_meta(KAY_ESYA_META):
		# Yalnız konum geri konur; dönüşü Rig.update her karede held_basis() ile yeniden yazar (bir kare eski dönüşü geri
		# koymak eşyayı bir kare eski yöne çeviriyordu: çürütücü, f=27 el 10 cm / kart-el 56°). Rig dönüşü yazmadıysa (taşınan
		# dönüş duruyorsa) eski dönüş de geri konur
		var kx: Array = n.get_meta(KAY_ESYA_META)
		if kx.size() > 2 and kx[2] != n.get_parent():
			n.remove_meta(KAY_ESYA_META)      # bu arada başka ele/yere geçti: eski yerel konum yeni ebeveynde anlamsız
			return
		n.position = (kx[0] as Transform3D).origin
		if n.basis.is_equal_approx(kx[1] as Basis):
			n.basis = (kx[0] as Transform3D).basis
		n.remove_meta(KAY_ESYA_META)


func _kay_esya_tasi(kalkti: bool) -> void:
	if not KAY_ESYA or _kay_w <= 0.0 or kalkti:
		return
	var hv = rig._held
	if hv == null or not is_instance_valid(hv) or (rig._held_read and not FXE_KAY2):
		return
	var n := hv as Node3D
	if n.has_meta("devir_q") or n.has_meta("devir_kay") or n.has_meta("gd_devir") or kisi.get("_devir_veren") == true:
		return
	if not FXE_KAY_TUM and not _yassi_iz.is_empty() and _yassi_iz[0] == n:
		return
	for z: Dictionary in _zincir:
		if z["tur"] != "kol" or not z.get("ik_bu", false) or not z.has("ik_arg"):
			continue
		# W20 FX-E onarım: kabza damgası (kv_t) yalnız otomatik testte yazılır; oyunda bu taşıma hiç çalışmıyordu (eşya karışımda
		# planlanan tutuşta, el eski pozdan geliyordu; şeritler ve CI hep otomatik testte: görülen oyunla aynı değildi). Oyunda
		# kolun bu karede eşya IK'sı yazılmış olması (ik_bu) yeter; otomatik testte kabza da bu karede yazılmış olmalı
		if int(z.get("kv_t", -9)) != _son_kare and (GameState.autotest or not FXE_KAY2):
			continue
		if not FXE_KAY_TUM and int(z.get("gy_t", -1)) == _son_kare:
			continue      # gösterilen yaprak: _goster_ele elden yerleştirir
		var e: Array = z.get("kv_e", [])
		var kendi := false      # W20 FX-E onarım: kabzanın eşyası kv_e'siz bilinir (gösterilen yaprak, okunanın sağ eli)
		if FXE_KAY2:
			if rig._held_read:
				kendi = z["yan"] == "r"
			elif int(z.get("gy_t", -1)) == _son_kare:
				var gy := _goster_yaprak(z)
				kendi = gy != null and (gy == n or n.is_ancestor_of(gy))
			if rig._held_read and not kendi:
				continue
		if not kendi and (e.size() < 2 or not is_instance_valid(e[1]) or not (e[1] == n or n.is_ancestor_of(e[1]))):
			continue
		var ia: Array = z["ik_arg"]
		var hp := skel.get_bone_global_pose(z["kem"][2])
		var cizilen := Transform3D(hp.basis.orthonormalized(), hp.origin)
		var plan := Transform3D(Basis((ia[5] as Quaternion).normalized()), ia[2] as Vector3)
		var D := cizilen * plan.affine_inverse()
		var dq := D.basis.get_rotation_quaternion()
		if D.origin.length() * olcek < 0.0005 and dq.get_angle() < 0.002:
			return
		var gx := skel.global_transform
		var Dw := gx * D * gx.affine_inverse()
		var x0 := n.transform
		_kay_tasinan = n
		_kay_dw = Dw
		if FX3E_TEPSI and _tepsi_iki_mi() and z.has("kv_P"):
			# W20 FX-E (3. tur): iki elle tutulan tepsi elin yalnız YERİNİ izler: çizilen elin dönüşü tepsiyi bardaklarla
			# 50° yatırıyordu (3 yürüyüşün ilk iki karesi, stüdyo tepsi_yuru #0)
			n.global_position += Dw * (z["kv_P"] as Vector3) - (z["kv_P"] as Vector3)
		else:
			n.global_transform = Dw * n.global_transform
		if not n.has_meta(KAY_ESYA_META):
			n.set_meta(KAY_ESYA_META, [x0, n.basis])
		else:
			n.set_meta(KAY_ESYA_META, [(n.get_meta(KAY_ESYA_META) as Array)[0], n.basis])
		_ciz(n)
		if z.has("kv_P"):
			z["kv_P"] = Dw * (z["kv_P"] as Vector3)
		if z.has("kv_A"):
			z["kv_A"] = (Dw.basis * (z["kv_A"] as Vector3)).normalized()
		if z.has("hedef_w"):
			z["hedef_w"] = Dw * (z["hedef_w"] as Vector3)
		if z.has("kv_H"):
			z["kv_H"] = D * (z["kv_H"] as Vector3)
		if z.has("kv_q"):
			z["kv_q"] = (dq * (z["kv_q"] as Quaternion)).normalized()
		return


func _koltuk_esya() -> Node3D:
	var tk = kisi.get("_tucked")
	if tk is Node3D and is_instance_valid(tk) and (tk as Node3D).is_visible_in_tree():
		return tk
	return null


## Eşyanın kendi uzayında ağlarının kutusu (önbellek metada): [merkez, boyut]
static func _esya_kutu(n: Node3D) -> Array:
	if n.has_meta("gd_kutu"):
		return n.get_meta("gd_kutu")
	var inv := n.global_transform.affine_inverse()
	var ab := EsyaModel.yaprak(n)      # G38: modelli yaprakta düz levha
	var ilk := ab.size == Vector3.ZERO
	for m in (([n] if n is MeshInstance3D else []) + n.find_children("*", "MeshInstance3D", true, false) if ilk else []):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var la := mi.get_aabb()
		var xf: Transform3D = inv * mi.global_transform
		for i in 8:
			var p := xf * la.get_endpoint(i)
			if ilk:
				ab = AABB(p, Vector3.ZERO)
				ilk = false
			else:
				ab = ab.expand(p)
	var r := [ab.get_center(), ab.size]
	n.set_meta("gd_kutu", r)
	return r


## İskelet uzayında koltuk düzlemi: [yan (bebeğin sol kolunun yanı), ön, gövde ekseni noktası (kalça x/z), gövde yarı eni,
## kol yarıçapı]
func _koltuk_cati() -> Array:
	# Bebeğin sol kolunu süren zincirin omzu: modelin L_/R_ adı bebeğin soluna ayna olabilir (_hazirla eşlemesi)
	var lu := Vector3.ZERO
	var ru := Vector3.ZERO
	for z: Dictionary in _zincir:
		if z["tur"] == "kol":
			if z["yan"] == "l":
				lu = z["s"]
			else:
				ru = z["s"]
	var yan := Vector3(lu.x - ru.x, 0.0, lu.z - ru.z).normalized()
	var on := skel.global_basis.inverse() * rig.body.global_basis.z
	on.y = 0.0
	on = (on - yan * on.dot(yan)).normalized()
	var hp: Vector3 = (_grest[_hip_i] as Transform3D).origin
	var o := model_olcu(skel, ad)
	var en: float = o["govde_x"] if absf(yan.x) >= absf(yan.z) else o["govde_z"]
	return [yan, on, hp, en * 0.5, float(o["omuz"]) * 0.12]


## 0.99.139: koltuktaki kitap göğse bastırılır (_gogus_kitap); sol ön kol kitabın alt yarısını önden sarar, el öbür
## kenarı kavrar, dirsek gövdenin yanında aşağıda.
func _koltuk_hedef(z: Dictionary) -> Array:
	var g := _gogus_kitap(_koltuk_esya())
	if g.is_empty():
		return [Vector3.INF, Vector3.ZERO, []]
	var yan: Vector3 = g["yan"]
	var on: Vector3 = g["on"]
	var L: Vector3 = g["L"]
	var C: Vector3 = g["C"]
	var r: float = g["r"]
	var gw: float = g["w"]
	var gt: float = g["t"]
	var gl: float = g["l"]
	var H: Vector3 = C - yan * (gw * 0.42) + on * (gt * 0.5 + r * 0.9) - L * (gl * 0.18)
	var s: Vector3 = z["s"]
	var erim: float = (z["a"] + z["b"]) * 0.97
	if (H - s).length() > erim:
		H = s + (H - s).normalized() * erim
	var pole := yan * 0.7 - Vector3.UP - on * 0.2
	# Avuç kitabın ön yüzünde, uzak kenara yakın: _kucak'taki düz yan gibi yüzeye teğet büyük yarıçaplı silindir (parmaklar
	# hafif kıvrık, yüzeye girmez); eksen kitabın boyu (başparmak yukarı), avuç kitaba, parmaklar ön kolun yönünde uzak kenara
	var b: Dictionary = z.get("kv_b", {})
	if b.is_empty():
		return [H, pole, []]
	var olc := skel.global_transform.basis.get_scale().x
	var R := 0.4 / maxf(olc, 0.0001)
	var fd := (-yan + on * 0.4 + L * 0.25).normalized()
	z["kv_tur"] = "koltuk"
	# G38: kol kitabın uzak kenarına yetişmeyince el, kabzası yazılı ama tutulmayan bir yere (H) gidiyordu: avuç kapaktan
	# 1,7 cm, parmaklar 2,5 cm uzakta. El kapağın üstünde omza doğru, yetiştiği ilk yere kayar
	for i in (5 if _oturesya else 1):
		var yuzey := C + on * (gt * 0.5) - yan * (gw * (0.3 - 0.14 * i)) - L * (gl * (0.1 - 0.05 * i))
		var h := _kavra_son(z, b, yuzey - on * R, L, fd, R, olc, -on, Vector3.ZERO)
		if ((h[0] as Vector3) - s).length() <= erim:
			return [H, pole, [h[0], h[1]]]
	return [H, pole, []]


## Göğse bastırılan kitabın yeri (iskelet uzayında): kapağı öne, uzun kenarı dik ve tepesi hafif gövdeye yatık, bebeğin
## sol yanına kaymış, arka kapağı göğsün önünde. Kol ile gövde arasına dik konan kitap önden ince kırmızı bir çubuk gibi
## görünüyordu (17e yürüyüş karesi). Döner: {xf (dünya), C, yan, on, L, t, w, l, r} ya da boş.
func _gogus_kitap(esya: Node3D) -> Dictionary:
	if esya == null:
		return {}
	var z := {}
	for zz: Dictionary in _zincir:
		if zz["tur"] == "kol" and zz["yan"] == "l":
			z = zz
	if z.is_empty():
		return {}
	var c := _koltuk_cati()
	var yan: Vector3 = c[0]
	var on: Vector3 = c[1]
	var hp: Vector3 = c[2]
	var h: float = c[3]
	var r: float = c[4]
	var o := model_olcu(skel, ad)
	var der: float = float(o["govde_z"] if absf(yan.x) >= absf(yan.z) else o["govde_x"]) * 0.5
	var s: Vector3 = z["s"]
	var isc := esya.global_basis.get_scale()
	var kutu := _esya_kutu(esya)
	var c_loc: Vector3 = kutu[0]
	var boy: Vector3 = kutu[1]
	var ks: float = maxf(skel.global_basis.get_scale().x, 0.0001)
	# Eşyanın eksenleri: en ince = kalınlık (öne), en uzun = boy (yukarı), orta = en (yana)
	var ix := [0, 1, 2]
	ix.sort_custom(func(a: int, b: int) -> bool: return boy[a] * isc[a] < boy[b] * isc[b])
	var ti: int = ix[0]
	var wi: int = ix[1]
	var li: int = ix[2]
	var t := boy[ti] * isc[ti] / ks
	var w := boy[wi] * isc[wi] / ks
	var l := boy[li] * isc[li] / ks
	var egim := deg_to_rad(12.0)
	var L := (Vector3.UP * cos(egim) - on * sin(egim)).normalized()
	var T := (on * cos(egim) + Vector3.UP * sin(egim)).normalized()
	var W := L.cross(T).normalized()
	var C := Vector3(hp.x, lerpf(hp.y, s.y, 0.6), hp.z) + on * (der + t * 0.5 + 0.015 / ks) + yan * (h * 0.3)
	var gb := skel.global_basis.orthonormalized()
	var cols := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	cols[ti] = (gb * T).normalized() * isc[ti]
	cols[wi] = (gb * W).normalized() * isc[wi]
	cols[li] = (gb * L).normalized() * isc[li]
	var B := Basis(cols[0], cols[1], cols[2])
	if B.determinant() < 0.0:
		cols[wi] = -cols[wi]
		B = Basis(cols[0], cols[1], cols[2])
	var Cw := skel.global_transform * C
	return {"xf": Transform3D(B, Cw - B * c_loc), "C": C, "yan": yan, "on": T, "L": L, "t": t, "w": w, "l": l, "r": r}


func _koltuk_yerlestir() -> void:
	var esya := _koltuk_esya()
	if esya == null:
		return
	if not esya.has_meta("gd_koltuk"):
		esya.set_meta("gd_koltuk", esya.transform)
	var g := _gogus_kitap(esya)
	if not g.is_empty():
		esya.global_transform = g["xf"]
		_ciz(esya)


## Model kalkınca eşya tutan kol yeniden çözülür (el kabzada kalır; önceden el kalkış kadar yukarı kayıyordu: çömelen okçu,
## mızraklı ve kalkanlı, G27 KAVRAMAAUDIT is=crouch)
## W20 (#58, 26 KAVRAMAAUDIT spear is=crouch): çömelme ve oturmada model, bacakları bebeğinkinden uzun olduğu için yere
## girmesin diye kalkar (_zemin_tut; 26'da 17-34 cm). Eşya bebeğin elinde (dünyada) kalıyor, kol ona yeniden çözülüyordu:
## bebeğin omuz üstünde tuttuğu mızrağın kabzası modelin omzuna düşüyor, kol tümüyle katlanıp el omzun içine giriyordu
## (erim payı 0,13-0,36; denetime denk gelen karede parmak ucu 1 cm). Bebeğin ön kolunda tutulan eşya (kv_e) model kalkınca
## onunla taşınır: kol bebeğin tuttuğu gibi kalır, kavrama hedefi eşyayla birlikte kayar. Devirdeki, gösterilen, okunan
## eşya ve tepsi kendi yollarında; omuz kalası ve baş üstü kalkan _tutus_son'da. GDERI_KALKESYA0=1: eski yol
static var KALK_ESYA := not OS.has_environment("GDERI_KALKESYA0")

func _kalk_esya(z: Dictionary) -> Node3D:
	if not KALK_ESYA or int(z.get("kv_t", -9)) != _son_kare or int(z.get("gy_t", -1)) == _son_kare:
		return null
	var e: Array = z.get("kv_e", [])
	if e.size() < 2 or not is_instance_valid(e[1]) or not (e[1] is Node3D) or str(z.get("kv_tur", "")) != str(e[0]):
		return null      # bu karenin tutuşu o eşyadan kurulmadı (iki elli alet, kucak, çimdik): eski yol
	var n: Node3D = e[1]
	var el: Node3D = z["piv"][1]
	if not is_instance_valid(el) or not el.is_ancestor_of(n):
		return null
	if n.has_meta("devir_q") or n.has_meta("devir_kay") or n.has_meta("gd_devir") or kisi.get("_devir_veren") == true:
		return null
	if n == rig.get("_held") and rig._held_read:
		return null
	if not _yassi_iz.is_empty() and _yassi_iz[0] == n:
		return null
	return n


func _kol_yeniden(gx0: Transform3D) -> void:
	var inv := skel.global_transform.affine_inverse()
	var Dw := skel.global_transform * gx0.affine_inverse()
	for z: Dictionary in _zincir:
		if z["tur"] != "kol" or not z.get("ik_bu", false) or not z.has("ik_arg"):
			continue
		var a: Array = z["ik_arg"]
		if z.has("kv_gx"):
			z["kv_gx"] = skel.global_transform     # denetim kalkmış iskeletle ölçer (kabza dünyada yerinde)
		var ke := _kalk_esya(z)
		if ke != null:
			# W20 (#58): eşya modelle birlikte kalkar; kol pozu yeniden çözülmez
			if not ke in _kalk_tasinan:
				var x0 := ke.transform
				ke.global_transform = Dw * ke.global_transform
				if not ke.has_meta(KAY_ESYA_META):
					ke.set_meta(KAY_ESYA_META, [x0, ke.basis, ke.get_parent()])
				else:
					ke.set_meta(KAY_ESYA_META, [(ke.get_meta(KAY_ESYA_META) as Array)[0], ke.basis, ke.get_parent()])
				_kalk_tasinan.append(ke)
				_ciz(ke)
			if z.has("kv_P"):
				z["kv_P"] = Dw * (z["kv_P"] as Vector3)
			if z.has("kv_A"):
				z["kv_A"] = (Dw.basis * (z["kv_A"] as Vector3)).normalized()
			if z.has("kv_N"):
				z["kv_N"] = (Dw.basis * (z["kv_N"] as Vector3)).normalized()
			if z.has("hedef_w"):
				z["hedef_w"] = Dw * (z["hedef_w"] as Vector3)
			continue
		# Model kalkınca kabza omuza göre aşağıda kalır: kolun erimi yeniden (eski uzama ile el kabzaya yetişmiyordu)
		var hdf: Vector3 = inv * (gx0 * (a[2] as Vector3))
		var uzat := clampf((hdf - (z["s"] as Vector3)).length() / ((z["a"] + z["b"]) * 0.995), 1.0, UZAT_EN)
		if absf(uzat - float(a[3])) > 1e-4:
			z["uzat"] = uzat
			_kol_konum(z, uzat)
		var sonuc := _ik(z, a[0], a[1], hdf, uzat, Vector3.INF, a[4])
		var g0: Quaternion = sonuc[0]
		var g1: Quaternion = sonuc[1]
		var g2: Quaternion = a[5]
		var tw := {}
		g1 = _onkol_salinim(z, g0, g1)
		_burulma_dagit(z, g1.inverse() * g2, tw)
		var kem: Array = z["kem"]
		skel.set_bone_pose_rotation(kem[0], (z["par_q"] as Quaternion).inverse() * g0)
		skel.set_bone_pose_rotation(kem[1], g0.inverse() * g1)
		skel.set_bone_pose_rotation(kem[2], g1.inverse() * g2)
		for i: int in tw:
			skel.set_bone_pose_rotation(i, tw[i])


## G38 DİRSEK (G38 A4: 20/26 hamalın kalkık çıplak ön kolu "ucu düz kesilmiş levha"; kör tur: Nihat, Müfide "dirsek keskin köşeli, düz
## levha"). Ölçülen kök: Tripo kolunda dirseğin çevresinde 2-3 köşe halkası var (kenarlar önkol boyunun 0,2-0,5'i) ve iki kemikli
## doğrusal karışım 100° bükülmede dış yüzü eklemden 0,57 yarıçapa çekiyor: halkaların arasında düz bir kesit kalıyor. Çözüm bütün
## modellerde aynı: (1) dirseğin iki yanında DIRSEK_BOLGE x önkol içinde DIRSEK_KENAR'dan uzun kenarlar bölünür (_dirsek_bol; dikişin
## iki yanı aynı yerden), yeni köşe komşu normallerin teğet düzlemlerine yuvarlanır; (2) kol başına bir ara kemik (<yan>ForearmDirsek,
## Upperarm'ın altında) üst kol ile ön kolun bükülmeleri dahil TAM ORTASINA döner (_dirsek_don: yalnız yerel pozlar, küresel hesap yok):
## bükülme iki yarım adımda, dış yüz yay çizer. GDERI_DIRSEKARA0=1: eskisi (bölme de ara kemik de yok)
static var DIRSEK_ARA := not OS.has_environment("GDERI_DIRSEKARA0")
static var DIRSEK_BOLGE := 0.5 if OS.has_environment("GDERI_DIRSEKKAT0") else 0.62
const DIRSEK_KENAR := 0.11
const DIRSEK_GECIS := 0.22
## Dirsek ucu (kör tur a1/a2: "dirsek lastik hortum gibi, kemik okunmuyor"): yarım açılı ara kemik düzgün bir yay çiziyordu. Gerçek
## dirsekte dış yüz gönyenin köşesine yakındır (yarıçap / cos(yarı açı)): ara kemik açıortay boyunca dışa kayar.
## DIRSEK_UC: gönye payı; DIRSEK_R: yen yarıçapı / ön kol boyu
const DIRSEK_UC := 0.8
const DIRSEK_R := 0.24
## GDERI_DIRSEKUC0=1: ara kemik kaymaz, dış yen ön kolu izler
static var DIRSEK_UCU := not OS.has_environment("GDERI_DIRSEKUC0")
## Dirsekte biten geniş dış yen (Fatih'in kaftanı): ön kolu değil ara kemiği izler; yarıçapı ön kolunkinin bu katlarından büyük olan
## köşe dış yendir (yumuşak geçiş). İzleyince ağzı dirsek içinde kama gibi katlanıyordu
const DIRSEK_YEN := Vector2(1.35, 1.6)
## GOZ_K43_KOL2 md. 3 (Fatih: "yen ucunda doku gerilip bulanıklaşıyor, altın şerit yumru"): kaftanın geniş yeni ayrı bir kabuktur, dirseği
## 0,45 ön kol boyu geçer; iç yen onun içinden başlar. Yarıçap ölçüsü geniş yenin kendisini de saydığı için kural hiç işlemiyor,
## yen %98 ön kolun burulan kemiğine bağlı kalıyordu: avuç dönünce yen burgu gibi bükülüp geriliyordu. Şimdi ayrı kabuk ağdan
## bulunur (_dis_yen) ve ön kolun burulmayan kemiğine bağlanır: bükülme yanındaki ön yüzü ön kolla gider, arka yüzü geride kalıp sarkar;
## üst koldan geçiş uzun bir bölgeye yayılır (dirsek ardındaki kumaş 3,0 yerine 2,0 kat uzuyor; ağız açık, astar içeride).
## GDERI_DISYEN0=1: eskisi
static var DIS_YEN := not OS.has_environment("GDERI_DISYEN0")
const DIS_YEN_PAY := Vector2(0.6, 1.0)      # ön kolun payı: yenin arka yüzü / bükülme yanındaki ön yüzü
const DIS_YEN_UST := Vector2(-0.6, 0.1)     # üst koldan ara kemiğe geçiş (ön kol boyu; dirsek 0)
## GOZ_K43_KOL3 md. 2-3 DİRSEK KATI ("dirsek içi eriyor, yen boru gibi C kıvrılıyor, desen iki kat uzuyor, kıvrımda kara delik"): geçiş
## kolun her yanında aynı uzunluktaydı: iç yüzdeki kumaş kısacık yayda eziliyor, dış yüzdeki 3-4 kat geriliyordu. Şimdi geçişin
## boyu bükülme yönüne göre değişir (Vector3: iç yüz, yanlar, dış yüz; ön kol boyu): iç yüzde üst kol ile ön kol düz kalıp açıortayda
## keskin bir katla birleşir (fazla kumaş içeride gizlenir), dış yüzde uzama bütün bölgeye yayılır. İç yüz KAT_KENAR'a dek bölünür.
## Bol yende (yarıçap KAT_BOL) katın iki yanına ikinci bir oluk: bükülünce ara kemiğin payı derinleştirir. GDERI_DIRSEKKAT0=1: eskisi
static var DIRSEK_KAT := not OS.has_environment("GDERI_DIRSEKKAT0")
const KAT_GECIS := Vector3(0.05, 0.4, 0.48)
const KAT_YAN := Vector2(0.25, 0.85)            # iç yüz geçişinin başladığı ve bittiği yer (1: tam bükülme yanı, 0: yan)
const KAT_KENAR := 0.06                         # iç yüzde kol boyunca en uzun kenar
const KAT_BOL := Vector2(0.24, 0.36)
const KAT_OLUK := Vector4(0.1, 0.29, 0.055, 0.12)     # olukların yeri (yanda, içte), yarı genişliği (ön kol boyu), ara kemiğin payı
const KAT_DIS := 0.85                           # ayrı dış yenin dirsek ucundaki yüzü ön kolu bu payla izler (geride sarkar)
const KISA_AZ := 0.055                          # yen ağzı sayılan halka duvarın en az ortalama kalınlığı (ön kol boyu)
const KISA_KAT := 0.28                          # ağzın içteki yeri kolun yarıçapının bu katından yakınsa kata girer
const KAT_NORMAL := 0.012                       # oluğun dinlenme normallerindeki derinliği (ön kol boyu)
var _dirsek: Array[Array] = []      # [ara, üst kol bükülmeleri 1-2, ön kol, ön kol bükülmesi 1, dinlenme tersi (üst), (ön)]
static var _dirsek_skin := {}

## Ara kemikler ve bağları (_yen_iskelet gibi: iskelet örneğe özgü, Skin model ve ağ başına bir kez kopyalanır)
func _dirsek_iskelet() -> void:
	if not DIRSEK_ARA:
		return
	var kem: Array[Vector2i] = []      # (ara, üst kol)
	for yan in ["L_", "R_"]:
		var ua := skel.find_bone(yan + "Upperarm")
		var fa := skel.find_bone(yan + "Forearm")
		if ua < 0 or fa < 0 or mini(skel.find_bone(yan + "ForearmTwist01"), skel.find_bone(yan + "UpperarmTwist02")) < 0:
			continue
		var bi := skel.get_bone_count()
		skel.add_bone(yan + "ForearmDirsek")
		skel.set_bone_parent(bi, ua)
		skel.set_bone_rest(bi, Transform3D(Basis.IDENTITY, skel.get_bone_rest(fa).origin))
		skel.reset_bone_pose(bi)
		kem.append(Vector2i(bi, ua))
	for c in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if kem.is_empty() or mi.mesh == null or mi.skin == null or Yuz.Yama.mi_mi(mi):
			continue
		var key := "%s|%s|%d" % [ad, mi.name, mi.skin.get_bind_count()]
		var sk: Skin = _dirsek_skin.get(key)
		if sk == null:
			sk = mi.skin.duplicate()
			for k in kem:
				for b in mi.skin.get_bind_count():
					var bi := sk.get_bind_bone(b)
					if (bi if bi >= 0 else skel.find_bone(sk.get_bind_name(b))) == k.y:
						sk.add_named_bind(skel.get_bone_name(k.x), skel.get_bone_rest(k.x).affine_inverse() * sk.get_bind_pose(b))
						break
			_dirsek_skin[key] = sk
		mi.skin = sk


## Dirsekte ya da az sonra biten, iç yenden ayrı dış yen kabuğunun köşeleri (yoksa boş): kol köşelerinin bağlı parçaları (kaynaşık yerlerle)
func _dis_yen(v: PackedVector3Array, idx: PackedInt32Array, bo: PackedInt32Array, we: PackedFloat32Array, bpv: int, yan: String,
		bone_of: Array, f0: Vector3, ek: Vector3, boy: float) -> Dictionary:
	var kb := {}
	for b in bone_of.size():
		var nm := skel.get_bone_name(bone_of[b]) if bone_of[b] >= 0 else ""
		if nm.begins_with(yan) and (_kol_kemigi(nm) or nm.contains("Hand")):
			kb[b] = true
	var no := {}
	var kok := PackedInt32Array()
	var sira := PackedInt32Array()
	sira.resize(v.size())
	sira.fill(-1)
	for k in v.size():
		var p := 0.0
		for j in bpv:
			if kb.has(bo[k * bpv + j]):
				p += we[k * bpv + j]
		if p <= 0.5 or (v[k] - f0).dot(ek) > boy * 1.05:
			continue
		var y := Vector3i((v[k] / boy * 2e4).round())
		if not no.has(y):
			no[y] = kok.size()
			kok.append(kok.size())
		sira[k] = no[y]
	var bul := func(i: int) -> int:
		while kok[i] != i:
			kok[i] = kok[kok[i]]
			i = kok[i]
		return i
	for t in range(0, idx.size() - 2, 3):
		var a := sira[idx[t]]
		var b := sira[idx[t + 1]]
		var c := sira[idx[t + 2]]
		if a < 0 or b < 0 or c < 0:
			continue
		a = bul.call(a)
		kok[bul.call(b)] = a
		kok[bul.call(c)] = a
	var par := {}      # kök → [en az s, en çok s, köşe]
	for k in v.size():
		if sira[k] < 0:
			continue
		var q: int = bul.call(sira[k])
		var s := (v[k] - f0).dot(ek) / boy
		var o: Array = par.get(q, [INF, -INF, 0])
		par[q] = [minf(o[0], s), maxf(o[1], s), int(o[2]) + 1]
	var ic := false
	var dis := {}
	for q: int in par:
		var o: Array = par[q]
		if o[2] >= 40 and o[1] > 0.8 and o[0] > -0.45:
			ic = true
		elif o[2] >= 40 and o[0] < -0.4 and o[1] > 0.15 and o[1] < 0.75:
			dis[q] = true
	var cik := {}
	if ic and not dis.is_empty():
		for k in v.size():
			if sira[k] >= 0 and dis.has(bul.call(sira[k])):
				cik[k] = true
	return cik


## Dirsek çevresinde kenar bölme ve ağırlık (_etek_kur'un sonunda: astarlar ve köşe kanalları hazır; yeni köşeler dizilerin sonunda)
func _dirsek_bol(arr: Array, bone_of: Array, m: Transform3D) -> void:
	var bag := {}
	for b in bone_of.size():
		bag[bone_of[b]] = b
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	if not (arr[Mesh.ARRAY_INDEX] is PackedInt32Array and arr[Mesh.ARRAY_NORMAL] is PackedVector3Array):
		return
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var bpv := bo.size() / maxi(v.size(), 1)
	var ters := m.affine_inverse()
	# Bölünen köşelerin öbür kanalları: [dizi sırası, köşe başına eleman]
	var kanal: Array[Vector2i] = []
	for t in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_CUSTOM0]:
		if arr[t] != null and arr[t].size() >= v.size() and arr[t].size() % v.size() == 0:
			kanal.append(Vector2i(t, arr[t].size() / v.size()))
		elif arr[t] != null:
			return
	var bolundu := false
	var normal_degisti := false
	for yan: String in ["L_", "R_"]:
		var ara: int = bag.get(skel.find_bone(yan + "ForearmDirsek"), -1)
		if ara < 0:
			continue
		var ust: Array[int] = []
		var on: Array[int] = []
		for nm in ["UpperarmTwist02", "Upperarm", "UpperarmTwist01"]:
			ust.append(int(bag.get(skel.find_bone(yan + nm), -1)))
		for nm in ["ForearmTwist01", "Forearm", "ForearmTwist02"]:
			on.append(int(bag.get(skel.find_bone(yan + nm), -1)))
		if ust[0] < 0 or on[0] < 0:
			continue
		var u0 := ters * skel.get_bone_global_rest(skel.find_bone(yan + "Upperarm")).origin
		var f0 := ters * skel.get_bone_global_rest(skel.find_bone(yan + "Forearm")).origin
		var h0 := ters * skel.get_bone_global_rest(skel.find_bone(yan + "Hand")).origin
		var boy := f0.distance_to(h0)
		var ek := ((f0 - u0).normalized() + (h0 - f0).normalized()).normalized()
		var dy := _dis_yen(v, idx, bo, we, bpv, yan, bone_of, f0, ek, boy) if DIS_YEN else {}
		# Bölgedeki köşeler: köşe → [eksendeki yer / boy, ağırlıklar {bağ: pay}, dış yen kabuğu mu]
		var ic := {}
		for k in v.size():
			var d := v[k] - f0
			var s := d.dot(ek) / boy
			if (absf(s) >= DIRSEK_BOLGE and not (s > DIS_YEN_UST.x and dy.has(k))) or (d - ek * s * boy).length() > 0.8 * boy:
				continue
			var w := {}
			var kol := 0.0
			for j in bpv:
				var p := we[k * bpv + j]
				if p > 0.0:
					var b := bo[k * bpv + j]
					w[b] = float(w.get(b, 0.0)) + p
					if b in ust or b in on:
						kol += p
			if kol > 0.6:
				ic[k] = [s, w, dy.has(k)]
		# Ön kolun kendi yarıçapı (dış yen bittikten sonra)
		var yc: Array[float] = []
		for k: int in ic:
			if float(ic[k][0]) > DIRSEK_BOLGE * 0.7 and not ic[k][2]:
				var d := v[k] - f0
				yc.append((d - ek * d.dot(ek)).length())
		yc.sort()
		var r_on := yc[int(yc.size() * 0.85)] if yc.size() > 6 else INF
		# Bükülme yanı: modelin önü (ağ uzayı)
		var one := Vector3.ZERO
		if not dy.is_empty() or DIRSEK_KAT:
			var sol := skel.get_bone_global_rest(skel.find_bone("L_Upperarm")).origin - skel.get_bone_global_rest(skel.find_bone("R_Upperarm")).origin
			one = (ters.basis * Vector3(sol.x, 0.0, sol.z).cross(Vector3.UP)).normalized()
			one = (one - ek * one.dot(ek)).normalized()
			if OS.has_environment("GDERI_DBG") and not dy.is_empty():
				print("GDERI dis yen %s %s kose=%d" % [ad, yan, dy.size()])
		var dis := PackedInt32Array()      # bölgeye değmeyen üçgenler aynen
		var uc := PackedInt32Array()
		for t in range(0, idx.size() - 2, 3):
			if ic.has(idx[t]) or ic.has(idx[t + 1]) or ic.has(idx[t + 2]):
				uc.append_array(idx.slice(t, t + 3))
			else:
				dis.append_array(idx.slice(t, t + 3))
		# Kolun ortası (kemik yenin iç duvarına yakın olabiliyor: Nihat) ve çevredeki yer: 1 bükülme yanı, -1 dirsek ucu
		var yny := ek.cross(one)
		var mrk: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]      # kolun kendisi, ayrı dış yen
		var yar: Array[float] = [0.0, 0.0]                          # yarıçapı (ön kol boyu)
		for t in 2 if DIRSEK_KAT else 0:
			var x: Array[float] = []
			var y: Array[float] = []
			for k: int in ic:
				if absf(ic[k][0]) < 0.35 and ic[k][2] == (t == 1):
					x.append((v[k] - f0).dot(one))
					y.append((v[k] - f0).dot(yny))
			if x.size() > 7:
				x.sort()
				y.sort()
				var j := int(x.size() * 0.04)
				mrk[t] = one * (x[j] + x[-1 - j]) * 0.5 + yny * (y[j] + y[-1 - j]) * 0.5
				yar[t] = (x[-1 - j] - x[j] + y[-1 - j] - y[j]) * 0.25 / boy
		# Dirsekte biten sıvalı yen (işçi, çaycı) kolla tek parça olabiliyor: kolu çepeçevre saran, bileğe bakan halka duvar yenin ağzıdır.
		# Ağzın bükülme yanı kata giriyorsa yen ön kolu izlemez, eski yumuşak geçişle ara kemikte biter: [ağzın yeri, orta yarıçap] × 12 dilim
		var agiz: Array[Vector2] = []
		if DIRSEK_KAT and dy.is_empty() and yar[0] > 0.0:
			var dik: Array[Array] = []      # [dilim, s, yarıçap aralığı, orta yarıçap]
			for t in range(0, idx.size() - 2, 3):
				if not (ic.has(idx[t]) and ic.has(idx[t + 1]) and ic.has(idx[t + 2])):
					continue
				var a := v[idx[t]] - f0 - mrk[0]
				var b := v[idx[t + 1]] - f0 - mrk[0]
				var c := v[idx[t + 2]] - f0 - mrk[0]
				if (c - a).cross(b - a).normalized().dot(ek) < 0.6:
					continue
				var o := (a + b + c) / 3.0
				var r3 := [(a - ek * a.dot(ek)).length() / boy, (b - ek * b.dot(ek)).length() / boy, (c - ek * c.dot(ek)).length() / boy]
				dik.append([posmod(int(floor(atan2(o.dot(yny), o.dot(one)) / TAU * 12.0 + 0.5)), 12), o.dot(ek) / boy, r3.max() - r3.min(), (r3.max() + r3.min()) * 0.5])
			var en := KISA_AZ
			for h in 9:
				var s0 := 0.05 * h
				var gen: Array[float] = []
				var yer: Array[Vector3] = []
				gen.resize(12)
				yer.resize(12)
				for q in dik:
					if absf(q[1] - s0) < 0.09:
						gen[q[0]] = maxf(gen[q[0]], q[2])
						yer[q[0]] += Vector3(q[1], q[3], 1.0) * float(q[2])
				var ort := 0.0
				var bos := 0
				for q in gen:
					ort += q / 12.0
					bos += int(q < 0.03)
				if bos > 1 or ort <= en:
					continue
				en = ort
				agiz.clear()
				for q in 12:
					var y: Vector3 = yer[q] + (yer[(q + 1) % 12] + yer[(q + 11) % 12]) * 0.5
					agiz.append(Vector2(y.x, y.y) / maxf(y.z, 1e-6))
			if not agiz.is_empty():
				var icte := (agiz[0].x + agiz[1].x + agiz[11].x) / 3.0
				if OS.has_environment("GDERI_DBG"):
					print("GDERI agiz %s %s ic=%.2f yar=%.2f en=%.3f" % [ad, yan, icte, yar[0], en])
				if icte > yar[0] * KISA_KAT:
					agiz.clear()
		var on_c := func(k: int) -> float:
			var q := v[k] - f0 - mrk[int(ic[k][2])]
			return (q - ek * q.dot(ek)).normalized().dot(one)
		for tur in 5 if DIRSEK_KAT else 4:
			# Yer başına normal (dikişte ve astarda aynı yerdeki köşeler: işaret farkı yok sayılır)
			var nk := {}
			for k: int in ic:
				var y := Vector3i((v[k] / boy * 1e5).round())
				var q: Vector3 = nk.get(y, Vector3.ZERO)
				nk[y] = q + (n[k] if q.dot(n[k]) >= 0.0 else -n[k])
			var orta := {}
			var ilk := v.size()
			var ciftler: Array[Vector2i] = []
			var yeni := PackedInt32Array()
			for t in range(0, uc.size(), 3):
				var c := [uc[t], uc[t + 1], uc[t + 2]]
				var o := [-1, -1, -1]
				var say := 0
				for e in 3:
					var a: int = c[e]
					var b: int = c[(e + 1) % 3]
					if not ic.has(a) or not ic.has(b):
						continue
					# İç yüzde kol boyunca sık (kat keskin, oluk okunur); çevre boyunca eski aralık yeter
					var sik := DIRSEK_KAT and absf(float(ic[a][0]) - float(ic[b][0])) > KAT_KENAR and minf(absf(ic[a][0]), absf(ic[b][0])) < KAT_OLUK.y + KAT_OLUK.z \
							and maxf(on_c.call(a), on_c.call(b)) > 0.3
					if v[a].distance_to(v[b]) <= DIRSEK_KENAR * boy and not sik:
						continue
					var y := Vector2i(mini(a, b), maxi(a, b))
					if not orta.has(y):
						orta[y] = ilk + ciftler.size()
						ciftler.append(y)
					o[e] = orta[y]
					say += 1
				if say == 0:
					yeni.append_array(c)
				elif say == 3:
					yeni.append_array([c[0], o[0], o[2], o[0], c[1], o[1], o[2], o[1], c[2], o[0], o[1], o[2]])
				elif say == 1:
					var e: int = 0 if o[0] >= 0 else (1 if o[1] >= 0 else 2)
					yeni.append_array([c[e], o[e], c[(e + 2) % 3], o[e], c[(e + 1) % 3], c[(e + 2) % 3]])
				else:
					var e: int = 0 if o[0] < 0 else (1 if o[1] < 0 else 2)
					var q: int = o[(e + 1) % 3]
					var p: int = o[(e + 2) % 3]
					yeni.append_array([p, q, c[(e + 2) % 3], c[e], c[(e + 1) % 3], q, c[e], q, p])
			uc = yeni
			if ciftler.is_empty():
				break
			bolundu = true
			for y in ciftler:
				var a := v[y.x]
				var b := v[y.y]
				var c := (a + b) * 0.5
				var na: Vector3 = (nk[Vector3i((a / boy * 1e5).round())] as Vector3).normalized()
				var nb: Vector3 = (nk[Vector3i((b / boy * 1e5).round())] as Vector3).normalized()
				var p := c - (na * (c - a).dot(na) + nb * (c - b).dot(nb)) * 0.375
				var k := v.size()
				v.append(p)
				n.append((n[y.x] + n[y.y]).normalized())
				for g in kanal:
					for j in g.y:
						var q: Variant = arr[g.x][y.x * g.y + j]
						var r: Variant = arr[g.x][y.y * g.y + j]
						arr[g.x].append(q if g.x == Mesh.ARRAY_TANGENT and j == 3 else (q + r) * 0.5)
				var w := {}
				for z: int in [y.x, y.y]:
					for b2: int in ic[z][1]:
						w[b2] = float(w.get(b2, 0.0)) + float(ic[z][1][b2]) * 0.5
				var dyi: bool = ic[y.x][2] and ic[y.y][2]
				var si := (p - f0).dot(ek) / boy
				ic[k] = [si if dyi else clampf(si, -DIRSEK_BOLGE, DIRSEK_BOLGE), w, dyi]
				for j in bpv:
					bo.append(0)
					we.append(0.0)
		# Kol payı dirsekten uzaklığa göre üst kol / ara / ön kol; öbür kemiklerin payı ve bölgenin ucu aynen
		for k: int in ic:
			var s: float = ic[k][0]
			var w: Dictionary = ic[k][1]
			var dyen: bool = ic[k][2]
			var g := 1.0 if dyen else 1.0 - clampf((absf(s) - DIRSEK_BOLGE * 0.8) / (DIRSEK_BOLGE * 0.2), 0.0, 1.0)
			var pu := 0.0
			var pf := 0.0
			for b in ust:
				pu += float(w.get(b, 0.0))
			for b in on:
				pf += float(w.get(b, 0.0))
			var top := pu + pf
			var hu := (1.0 - smoothstep(-DIRSEK_GECIS, 0.0, s)) * top
			var hf := smoothstep(0.0, DIRSEK_GECIS, s) * top
			var dk := v[k] - f0
			if DIRSEK_KAT:
				# t: üst koldan (0) ara kemikten (0,5) geçip ön kola (1), neredeyse doğrusal: uzama bölgeye eşit yayılır
				var c: float = on_c.call(k)
				var gec := lerpf(KAT_GECIS.y, KAT_GECIS.x, smoothstep(KAT_YAN.x, KAT_YAN.y, c)) if c > KAT_YAN.x else lerpf(KAT_GECIS.y, KAT_GECIS.z, smoothstep(0.0, 1.0, KAT_YAN.x - c))
				var x := clampf(s / gec * 0.5 + 0.5, 0.0, 1.0)
				var t := lerpf(smoothstep(0.0, 1.0, x), x, 0.5)
				if dyen:
					t *= lerpf(DIS_YEN_PAY.y, KAT_DIS, smoothstep(0.2, 0.9, -c))
				# Dirsekte biten sıvalı yen (işçi) ön kolu izlemez: eski yumuşak geçişle ara kemikte biter, ağzı kata girmez
				var kisa := 0.0
				if not agiz.is_empty():
					var q := dk - mrk[0]
					var da := fposmod(atan2(q.dot(yny), q.dot(one)) / TAU * 12.0, 12.0)
					var ay := agiz[int(da) % 12].lerp(agiz[(int(da) + 1) % 12], da - floorf(da))
					kisa = 1.0 if s < ay.x - 0.07 else (0.0 if s > ay.x + 0.09 else smoothstep(0.88, 1.0, (q - ek * q.dot(ek)).length() / (boy * ay.y)))
				hu = lerpf(maxf(1.0 - 2.0 * t, 0.0) * top, hu, kisa)
				hf = maxf(2.0 * t - 1.0, 0.0) * top * (1.0 - kisa)
				# İkinci kat: katın iki yanında, dirsek ucuna doğru birleşen oluk (yalnız bol kumaşta)
				var bol := smoothstep(KAT_BOL.x, KAT_BOL.y, yar[int(dyen)]) * smoothstep(0.15, 0.5, c) * (1.0 - kisa)
				if bol > 0.01 and not (s > 0.0 and dyen and s > KAT_OLUK.y):
					var u := (absf(s) - lerpf(KAT_OLUK.x, KAT_OLUK.y, smoothstep(0.1, 0.9, c))) / KAT_OLUK.z
					var h := exp(-u * u) * bol
					hu *= 1.0 - KAT_OLUK.w * h if s < 0.0 else 1.0
					hf *= 1.0 - KAT_OLUK.w * h if s > 0.0 else 1.0
					var eg := -2.0 * u * h * KAT_NORMAL / KAT_OLUK.z * signf(s) * signf(n[k].dot(dk - ek * dk.dot(ek)))
					n[k] = (n[k] + ek * eg).normalized()
					normal_degisti = true
			elif dyen:
				hu = (1.0 - smoothstep(DIS_YEN_UST.x, DIS_YEN_UST.y, s)) * top
				hf = minf(hf * lerpf(DIS_YEN_PAY.x, DIS_YEN_PAY.y, smoothstep(-0.8, 0.6, (dk - ek * dk.dot(ek)).normalized().dot(one))), top - hu)
			elif DIRSEK_UCU:
				hf *= 1.0 - smoothstep(DIRSEK_YEN.x, DIRSEK_YEN.y, (dk - ek * dk.dot(ek)).length() / r_on)
			for j in 3:
				if ust[j] >= 0:
					var oran := float(w.get(ust[j], 0.0)) / pu if pu > 0.1 else float(j == 0)
					w[ust[j]] = lerpf(float(w.get(ust[j], 0.0)), hu * oran, g)
				if on[j] >= 0:
					var oran := float(j == 1) if dyen and on[1] >= 0 else float(w.get(on[j], 0.0)) / pf if pf > 0.1 else float(j == 0)
					w[on[j]] = lerpf(float(w.get(on[j], 0.0)), hf * oran, g)
			w[ara] = maxf(top - hu - hf, 0.0) * g
			var sirali := w.keys()
			sirali.sort_custom(func(a, b): return w[a] > w[b])
			var tt := 0.0
			for j in mini(bpv, sirali.size()):
				tt += float(w[sirali[j]])
			for j in bpv:
				var var_ := j < sirali.size() and float(w[sirali[j]]) > 0.0
				bo[k * bpv + j] = sirali[j] if var_ else 0
				we[k * bpv + j] = float(w[sirali[j]]) / maxf(tt, 1e-6) if var_ else 0.0
		dis.append_array(uc)
		idx = dis
	arr[Mesh.ARRAY_BONES] = bo
	arr[Mesh.ARRAY_WEIGHTS] = we
	if bolundu or normal_degisti:
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_INDEX] = idx


func _dirsek_bul() -> void:
	_dirsek.clear()
	for yan in ["L_", "R_"]:
		var k: Array = [skel.find_bone(yan + "ForearmDirsek"), skel.find_bone(yan + "UpperarmTwist01"), skel.find_bone(yan + "UpperarmTwist02"),
				skel.find_bone(yan + "Forearm"), skel.find_bone(yan + "ForearmTwist01")]
		if k.min() < 0:
			continue
		var r := func(i: int) -> Quaternion: return skel.get_bone_rest(k[i]).basis.get_rotation_quaternion()
		k.append((r.call(1) * r.call(2)).inverse())
		k.append((r.call(3) * r.call(4)).inverse())
		var el := skel.get_bone_global_rest(k[3]).affine_inverse() * skel.get_bone_global_rest(skel.find_bone(yan + "Hand")).origin
		k.append(el.normalized())
		k.append(el.length() * DIRSEK_R * DIRSEK_UC)
		_dirsek.append(k)


## true: ara kemik kıpırdadı. Eşitlik is_equal_approx: iç çarpımda 0,9999999 eşiği tek duyarlıklı sayının hata payındaydı, kıpırdamayan
## dirsek de "kıpırdadı" sayılıyordu (atlanan karelerin %25'i)
func _dirsek_don() -> bool:
	var oynadi := false
	for k: Array in _dirsek:
		var ki: int = k[0]
		var fi: int = k[3]
		var fq := skel.get_bone_pose_rotation(fi)
		var u := skel.get_bone_pose_rotation(k[1]) * skel.get_bone_pose_rotation(k[2]) * (k[5] as Quaternion)
		var f := fq * skel.get_bone_pose_rotation(k[4]) * (k[6] as Quaternion)
		var q := u.normalized().slerp(f.normalized(), 0.5)
		var p := skel.get_bone_pose_position(fi)
		# Dirsek ucu: üst kolun ve ön kolun yönü arasındaki açının yarısı → açıortay boyunca dışa
		if DIRSEK_UCU:
			var a := p.normalized()
			var b := fq * (k[7] as Vector3)
			var yari := sqrt(clampf((1.0 + a.dot(b)) * 0.5, 0.2, 1.0))
			p += (a - b).normalized() * float(k[8]) * (1.0 / yari - 1.0)
		if not q.is_equal_approx(skel.get_bone_pose_rotation(ki)) or not p.is_equal_approx(skel.get_bone_pose_position(ki)):
			skel.set_bone_pose_rotation(ki, q)
			skel.set_bone_pose_position(ki, p)
			oynadi = true
	return oynadi


## KUMAŞ 43: aktarım atlanan karede etek kemikleri bacağın son pozuna uyar (değişmediyse iş yok)
func _etek43_atla() -> void:
	if Kumas43.etek_guncelle(skel, _etek43, kisi.global_position.y) and not _bassiz:
		skel.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)


## KUCAK ÖRTÜSÜ (g_deri_kucak.gd): bağdaşa ya da iskemleye yerleşince konur, kalkmaya başlayınca kaldırılır
var _kucak_on := ""

func _kucak_sina() -> void:
	var otur := ""
	if _og_t < 0.0:
		if rig.activity == "sit":
			otur = ad + "_isk"
		elif rig.activity in Rig.BAGDAS and rig.body.position.y < -0.187:
			otur = ad
	if otur != _kucak_on:
		if _kucak_on != "":
			Kucak.uygula(model, _kucak_on, false, false, Color.WHITE)
		_kucak_on = otur
		if otur != "":
			Kucak.uygula(model, otur, true, _gece(), (Esleme.TONLAR[_ton] as Color) if _ton > 0 else Color.WHITE, _ces)


func _guncelle() -> void:
	if _kolk != null:
		_kolk.uygula()
	if not _dirsek.is_empty():
		_dirsek_don()
	# W19 adım 18: yen sarkıtma kol pozunun son hâliyle, iskelet güncellenmeden önce
	if not _yen.is_empty():
		_yen_guncelle()
	if not _etek43.is_empty():
		Kumas43.etek_guncelle(skel, _etek43, kisi.global_position.y)
	if Kucak.ACIK:
		_kucak_sina()
	# Çizim öncesinde (frame_pre_draw) yazılan poz bu karede çizilsin: iskelet hemen güncellenir. Başsızda aktarım
	# karenin başında (process_frame): ertelenen güncelleme aynı karede zaten çalışır, ikinci kez yapılmaz.
	if not _bassiz:
		skel.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)
	if GameState.autotest:
		_denetim_t -= get_process_delta_time()
		if _denetim_t <= 0.0:
			_denetim_t = 1.0
			_denetle()
			_kavrama_denetle()


## KAVRAMAAUDIT (KARAR 2; G27): yalnız _seyrek == 1, görünür, bu karede kavrama hedefi yazılmış (IK erim içinde) elde.
##   avuc: avuç ortasının kabza silindirinin yüzeyinden uzaklığı (avuç yarı kalınlığı çıkarılır) > 1,5 cm
##   uc: dört parmağın uçlarından birinin silindir yüzeyinden uzaklığı (parmak yarı kalınlığı çıkarılır) > 1 cm
## Ölçüm kalibrasyon silindirinden (eksen + yarıçap), ağdan değil. Kişi ve tür başına bir satır; susturulmaz.
const KAVRAMA_AVUC := 0.015
const KAVRAMA_UC := 0.01

func _kavrama_denetle() -> void:
	if _seyrek != 1 or not kisi.is_visible_in_tree():
		return
	# Ölçülmez: katman karışımında (animasyonla yarı yarıya),
	# yığılan/düşen/yatan kişide (Yığılma, ölüm: kollar düşüş fiziğinde)
	if _w2 < 1.0 or kisi.has_meta("yigilma") or absf(rig.body.rotation.x) > 0.6 or absf(rig.body.rotation.z) > 0.6 \
			or absf(kisi.rotation.x) > 0.3 or absf(kisi.rotation.z) > 0.3 or (kisi.get_parent() is Duelist and kisi.get_parent().get("state") in [Duelist.St.DEAD, Duelist.St.DOWN]):
		return
	var gx := skel.global_transform
	for z: Dictionary in _zincir:
		# Kabza son aktarımda yazılmamışsa (o aktarımda el başka hedefteydi) eski kabza yeni pozla ölçülmez
		if z["tur"] != "kol" or not z.has("kv_P") or int(z.get("kv_t", -9)) != _son_kare:
			continue
		if float(z.get("uzat", 1.0)) >= UZAT_EN - 0.001:
			continue          # erim dışı (kol en çok uzadı): el kabzaya yetişemez; GDERIAUDIT_ADAY el ölçer
		# Kabza kavrama karesinde dünyaya yazıldı: kemikler de o karenin iskelet dönüşümüyle ölçülür (arada betikle
		# ışınlanan kişide eski kabza yeni yerdeki elle karşılaştırılmasın; 19 ship_ok, 7 byz: metrelerce sahte fark)
		var o := kavrama_olc(z, z.get("kv_gx", gx))
		if o[0] > KAVRAMA_AVUC or o[1] > KAVRAMA_UC:
			_kavrama_satir(z, o[0], o[1])


## [avuç, en kötü parmak ucu] kabza silindirinin yüzeyinden (m); denetim ve kavrama_kare ölçümü
func kavrama_olc(z: Dictionary, gx: Transform3D) -> Array:
	var b: Dictionary = z["kv_b"]
	var P: Vector3 = z["kv_P"]
	var A: Vector3 = z["kv_A"]
	var r: float = z["kv_r"]
	var eks := func(q: Vector3) -> float:
		var d := q - P
		return (d - A * d.dot(A)).length()
	var y := skel.get_bone_name(z["kem"][2]).substr(0, 2)
	if str(z.get("kv_tur", "")) == "cimdik":
		# Çimdik: iki ucun ortası çimdik noktasında (avuç sütunu); her uç yaprağın kendi yüzünde (parmak yarı kalınlığı)
		var ii := skel.find_bone(y + "Index4")
		var ti := skel.find_bone(y + "Thumb4")
		if ii < 0 or ti < 0:
			return [0.0, 0.0]
		var iu := gx * skel.get_bone_global_pose(ii).origin
		var tu := gx * skel.get_bone_global_pose(ti).origin
		var d_c := ((iu + tu) * 0.5).distance_to(P)
		var d_y := 0.0
		for u: Vector3 in [iu, tu]:
			d_y = maxf(d_y, absf(absf((u - P).dot(A)) - r - Kavrama.parmak_yari(b)))
		return [d_c, d_y]
	var av: Vector3 = gx * skel.get_bone_global_pose(b["avuc_i"]).origin
	if str(z.get("kv_tur", "")) in ["kalas", "kalkan_ust"] and z.has("kv_N"):
		# Omuz kalası (yassı, geniş): silindir değil dikdörtgen kesit (en × kalınlık). Avuç ve parmak uçları kesitin
		# yüzeyinden ölçülür (içine giren eksi; en kenarından taşan parmak havada sayılır)
		var Nk: Vector3 = z["kv_N"]
		var en: float = z.get("kv_en", 0.11)
		var yuz := func(q: Vector3) -> float:
			var d := q - P
			var a := absf(d.dot(A))
			var c := absf(d.dot(Nk))
			var dx := maxf(a - en, 0.0)
			var dy := maxf(c - r, 0.0)
			if dx > 0.0 or dy > 0.0:
				return Vector2(dx, dy).length()
			return -minf(en - a, r - c)
		var dk_av := absf(float(yuz.call(av)) - Kavrama.avuc_yari(b))
		var dk_uc := 0.0
		for p in ["Index", "Middle", "Ring", "Pinky"]:
			var i := skel.find_bone(y + p + "4")
			if i >= 0:
				dk_uc = maxf(dk_uc, absf(float(yuz.call(gx * skel.get_bone_global_pose(i).origin)) - Kavrama.parmak_yari(b)))
		return [dk_av, dk_uc]
	var d_av: float = absf(eks.call(av) - r - Kavrama.avuc_yari(b))
	var d_uc := 0.0
	for p in ([] if str(z.get("kv_tur", "")) == "duz" else ["Index", "Middle", "Ring", "Pinky"]):
		var i := skel.find_bone(y + p + "4")
		if i >= 0:
			d_uc = maxf(d_uc, absf(eks.call(gx * skel.get_bone_global_pose(i).origin) - r - Kavrama.parmak_yari(b)))
	return [d_av, d_uc]


func _kavrama_satir(z: Dictionary, d_av: float, d_uc: float) -> void:
	var tur := str(z.get("kv_tur", "iki_el"))
	var k := "kv|%s|%s|%s" % [tur, z["yan"], str(kisi.get_path()).get_file()]
	if _denetim_bildi.has(k):
		return
	_denetim_bildi[k] = true
	# tam143/t144: 26'da mızraklı Bizans askerinde seyrek (28 koşuda 3), izli 38 koşuda hiç çıkmadı: ayrıntı her zaman yazılır
	var el := skel.global_transform * skel.get_bone_global_pose(z["kem"][2]).origin
	print("KVDBG uzat=%.3f kalk=%.3f w2=%.2f seyrek=%d kv_t=%d kare=%d el_hedef=%.4f body_rx=%.2f body_y=%.2f kisi_sc=%s olcek=%.3f" % [float(z.get("uzat", 1.0)), _kalk_son, _w2, _seyrek,
		int(z.get("kv_t", -1)), Engine.get_process_frames(), el.distance_to(z.get("hedef_w", el)), rig.body.rotation.x, rig.body.position.y, kisi.global_basis.get_scale(), olcek])
	# 0.99.143: CI 0.99.142'de 26 mızraklıda bir kez (el_hedef 1,5 cm, avuç tam, parmak ucu 1,2 cm); izli 28 koşuda çıkmadı.
	# Sonraki çıkışta kök: el dönüşü hedeften (aci), bilek hedeften (hp), omuz IK'nın varsaydığı yerden (om), köprücük
	# dinlenme dönüşünden (pq) ne kadar sapıyor; katman bayrakları
	var hg := skel.get_bone_global_pose(z["kem"][2])
	var ua := skel.get_bone_global_pose(z["kem"][0])
	var par := skel.get_bone_parent(z["kem"][0])
	var pq := Quaternion(skel.get_bone_global_pose(par).basis.orthonormalized()).angle_to(z["par_q"]) if par >= 0 else -1.0
	print("KVDBG aci=%.4f hp=%.4f om=%.4f pq=%.4f rest=%s hip=%s imza=%.6f anim=%s seyrek=%d" % [
		Quaternion(hg.basis.orthonormalized()).angle_to(z.get("kv_q", Quaternion.IDENTITY)),
		hg.origin.distance_to(z.get("kv_H", hg.origin)) * olcek, ua.origin.distance_to(z["s"]) * olcek, pq,
		str(_rest_yazildi), str(_hip_rest), _imza - _son_imza, _anim, _seyrek])
	print("KAVRAMAAUDIT esya=%s kisi=%s@%s el=%s avuc=%.3f uc=%.3f is=%s" % [tur, ad, str(kisi.get_path()).get_file(), z["yan"],
		d_av, d_uc, rig.activity])


## GDERIAUDIT (aday): mevcut denetimler pivotları ölçer, modeli değil. Satırlar listelenir, testi düşürmez.
##   ayak: dik duran/yürüyen kişide model tabanı bebeğin tabanından > 8 cm yukarıda / > 6 cm aşağıda
##   kalca: katman 1'de Hip'in kökten yatay uzaklığı > 15 cm
##   el: eşya tutan elin IK hedefinden uzaklığı > 6 cm
##   bas: modelin baş kemiği rig.head'den > 25 cm
var _denetim_t := 1.0
var _denetim_bildi := {}

func _denetle() -> void:
	var gx := skel.global_transform
	var ad_k := "%s@%s" % [ad, str(kisi.get_path()).get_file()]
	var kosu := katman() == 1 and _anim == "run"
	# G34: takılma karesinde (yükleme, > 0,25 sn) ölçülmez (bir önceki karenin pozu, süreklilik yok)
	if not kosu and rig.activity == "" and rig.lock == 0 and absf(kisi.rotation.x) < 0.1 and absf(kisi.rotation.z) < 0.1 \
			and absf(rig.body.rotation.x) < 0.3 and rig.body.position.y > -0.1 and get_process_delta_time() <= 0.25:
		# G34: başvuru GERÇEK zemin (Unclip.floor_y: tabanın altındaki görünen zemin); bulunamazsa bebeğin tabanı
		var fark := 1e9
		var rig_alt := 1e9
		for z: Dictionary in _zincir:
			if z["tur"] == "bacak":
				var p := gx * skel.get_bone_global_pose(z["kem"][2]).origin
				var tb := p - Vector3(0, ayak_taban(z["kem"][2]) * _dunya_olcek(), 0)
				var zy := Unclip.floor_y(kisi, tb, 0.6, 1.2)
				if not is_nan(zy):
					fark = minf(fark, tb.y - zy)
				var ank: Node3D = z["piv"][2]
				if ank:
					rig_alt = minf(rig_alt, tb.y - (ank.global_transform * Vector3(0, -RIG_TABAN, 0)).y)
		if fark > 1e8:
			fark = rig_alt if rig_alt < 1e8 else 0.0
		if fark > 0.08:
			_aday("ayak_havada", ad_k, fark)
		elif fark < -0.06:
			_aday("ayak_gomuk", ad_k, fark)
	if katman() == 1 and not kosu:
		# Modelin dinlenmedeki Hip'i kökün tam üstünde değil: o fark çıkarılır
		var hr: Vector3 = (_grest[_hip_i] as Transform3D).origin
		hr.y = 0.0
		var h := gx * skel.get_bone_global_pose(_hip_i).origin - gx.basis * hr
		var d := Vector2(h.x - kisi.global_position.x, h.z - kisi.global_position.z).length()
		if d > 0.15:
			_aday("kalca", ad_k, d)
	for z: Dictionary in _zincir:
		if z["tur"] == "kol" and z.get("ik_bu", false) and rig._holding[0 if z["yan"] == "l" else 1]:
			var el := gx * skel.get_bone_global_pose(z["kem"][2]).origin
			var d := el.distance_to(z["hedef_w"])
			if d > 0.06:
				_aday("el", ad_k, d)
	var bd := (gx * skel.get_bone_global_pose(_bas_i).origin).distance_to(rig.head.global_position)
	if katman() == 2 and bd > 0.25:
		_aday("bas", ad_k, bd)
	_esya_denetle(gx, ad_k)
	_burulma_denetle(ad_k)


## ---------------------------------------------------------------------------------------------------------------------
## 0.99.144 BURULMA (sahibinin karesi, 9 Aralık: Nihat'ın formu gösteren sağ kolu sıkılmış bez gibi burulmuş, el ön koldan
## kopuk). Modelin ön kol derisi ForearmTwist01/02'ye, eli Hand'e bağlı; bükülme kemikleri dinlenmede kalınca elin ön kol
## eksenindeki bütün dönüşü bilekte toplanıyordu (bilek 150–180°). Şimdi:
##   ön kol üst kola göre kendi ekseninde dönmez (dirsek menteşe): o dönüş ele geçer, bilek yeri aynı kalır;
##   elin ön kol eksenindeki dönüşü bükülme kemiklerine paylaşılır: dirsek ucundaki BURULMA_PAY[0], ortadaki BURULMA_PAY[1];
##   bilekte kalan 1 − BURULMA_PAY[1] (gerçek ön kolda da dönüş kol boyunca yayılır).
## Denetim (VISAUDIT_ADAY burulma): omuz (üst kol köprücüğe göre), dirsek (ForearmTwist01 UpperarmTwist02'ye göre), bilek
## (Hand ForearmTwist02'ye göre) kendi ekseni çevresinde dinlenmeye göre > BURULMA_ESIK. BURIZ=1: her denetimde iz satırı.
## GDERI_BURULMA0=1: eski davranış (önce kareleri).
const BURULMA_PAY := [0.2, 0.6]
const BURULMA_ESIK := 1.5
const BURULMA_AD := ["omuz", "dirsek", "bilek"]


## Kolun bükülme kemikleri ve dinlenme bilgisi (yoksa ya da beklenen hiyerarşi değilse boş: dağıtım yapılmaz)
func _tw_bilgi(z: Dictionary) -> Dictionary:
	if z.has("tw"):
		return z["tw"]
	var t := {}
	var kem: Array = z["kem"]
	var y := skel.get_bone_name(kem[0]).substr(0, 2)
	var f1 := skel.find_bone(y + "ForearmTwist01")
	var f2 := skel.find_bone(y + "ForearmTwist02")
	if not OS.has_environment("GDERI_BURULMA0") and f1 >= 0 and f2 >= 0 and skel.get_bone_parent(f1) == kem[1] \
			and skel.get_bone_parent(f2) == f1 and skel.get_bone_parent(kem[2]) == kem[1]:
		var ax := skel.get_bone_rest(kem[2]).origin
		if ax.length() > 1e-6:
			ax = ax.normalized()
			var r1 := skel.get_bone_rest(f1).basis.get_rotation_quaternion()
			t = {"f1": f1, "f2": f2, "ax": ax, "ax2": r1.inverse() * ax,
				"l1_0": skel.get_bone_rest(kem[1]).basis.get_rotation_quaternion(),
				"lh_0": skel.get_bone_rest(kem[2]).basis.get_rotation_quaternion(),
				"r1": r1, "r2": skel.get_bone_rest(f2).basis.get_rotation_quaternion()}
	z["tw"] = t
	return t


## Bir dönmenin eksen çevresindeki payı (swing–twist; rad, −π..π)
static func _tw_aci(q: Quaternion, ax: Vector3) -> float:
	var p := Vector3(q.x, q.y, q.z).dot(ax)
	if absf(p) < 1e-7 and absf(q.w) < 1e-7:
		return 0.0
	return wrapf(2.0 * atan2(p, q.w), -PI, PI)


## Ön kolun (küresel g1) üst kola (g0) göre kendi eksenindeki dönüşü kaldırılır; bilek yeri aynı (eksen el kemiğinin yeri)
func _onkol_salinim(z: Dictionary, g0: Quaternion, g1: Quaternion) -> Quaternion:
	var t := _tw_bilgi(z)
	if t.is_empty():
		return g1
	var d := (t["l1_0"] as Quaternion).inverse() * (g0.inverse() * g1)
	var a := _tw_aci(d.normalized(), t["ax"])
	if absf(a) < 1e-5:
		return g1
	return (g1 * Quaternion(t["ax"] as Vector3, -a)).normalized()


## Elin (yerel lh: ön kola göre) ön kol eksenindeki dönüşü bükülme kemiklerine: hedef sözlüğüne yazılır
func _burulma_dagit(z: Dictionary, lh: Quaternion, hedef: Dictionary) -> void:
	var t := _tw_bilgi(z)
	if t.is_empty():
		return
	var d := lh.normalized() * (t["lh_0"] as Quaternion).inverse()
	var a := _tw_aci(d.normalized(), t["ax"])
	var a1 := a * float(BURULMA_PAY[0])
	var a2 := a * (float(BURULMA_PAY[1]) - float(BURULMA_PAY[0]))
	hedef[t["f1"]] = (Quaternion(t["ax"] as Vector3, a1) * (t["r1"] as Quaternion)).normalized()
	hedef[t["f2"]] = (Quaternion(t["ax2"] as Vector3, a2) * (t["r2"] as Quaternion)).normalized()


## Katman 1 (animasyon): aynı dağıtım animasyonun yazdığı pozdan
func _burulma_k1() -> void:
	for z: Dictionary in _zincir:
		if z["tur"] != "kol":
			continue
		var t := _tw_bilgi(z)
		if t.is_empty():
			continue
		var kem: Array = z["kem"]
		var l1 := skel.get_bone_pose_rotation(kem[1])
		var lh := skel.get_bone_pose_rotation(kem[2])
		var a := _tw_aci(((t["l1_0"] as Quaternion).inverse() * l1).normalized(), t["ax"])
		if absf(a) > 1e-4:
			var qa := Quaternion(t["ax"] as Vector3, a)
			l1 = (l1 * qa.inverse()).normalized()
			lh = (qa * lh).normalized()
			skel.set_bone_pose_rotation(kem[1], l1)
			skel.set_bone_pose_rotation(kem[2], lh)
		var h := {}
		_burulma_dagit(z, lh, h)
		for i: int in h:
			skel.set_bone_pose_rotation(i, h[i])


## Kemiğin (i) başvuruya (p; varsayılan ebeveyni) göre kendi ekseni (+Y) çevresindeki dönüşü, dinlenmedeki ilişkiye göre
func _burulma(i: int, p := -2) -> float:
	var par := skel.get_bone_parent(i) if p == -2 else p
	if par < 0 or i < 0:
		return 0.0
	var l := Quaternion(skel.get_bone_global_pose(par).basis.orthonormalized()).inverse() \
		* Quaternion(skel.get_bone_global_pose(i).basis.orthonormalized())
	var l0 := Quaternion(skel.get_bone_global_rest(par).basis.orthonormalized()).inverse() \
		* Quaternion(skel.get_bone_global_rest(i).basis.orthonormalized())
	var d := l0.inverse() * l
	if absf(d.y) < 1e-6 and absf(d.w) < 1e-6:
		return PI
	return wrapf(2.0 * atan2(d.y, d.w), -PI, PI)


func _burulma_denetle(ad_k: String) -> void:
	if katman() != 2 or _seyrek != 1 or not kisi.is_visible_in_tree():
		return
	var iz := _o44_buriz
	for z: Dictionary in _zincir:
		if z["tur"] != "kol":
			continue
		var kem: Array = z["kem"]
		var y := skel.get_bone_name(kem[0]).substr(0, 2)
		var u2 := skel.find_bone(y + "UpperarmTwist02")
		var f1 := skel.find_bone(y + "ForearmTwist01")
		var f2 := skel.find_bone(y + "ForearmTwist02")
		var ac: Array = [rad_to_deg(_burulma(kem[0])),
			rad_to_deg(_burulma(f1, u2) if f1 >= 0 and u2 >= 0 else _burulma(kem[1])),
			rad_to_deg(_burulma(kem[2], f2) if f2 >= 0 else _burulma(kem[2]))]
		if iz:
			print("BURIZ kisi=%s yan=%s omuz=%.0f dirsek=%.0f bilek=%.0f is=%s esya=%s poz=%s" % [ad_k, z["yan"], ac[0], ac[1], ac[2],
				rig.activity, str(z.get("kv_tur", "")) if z.get("ik_bu", false) else "-", str(z.get("kv_poz", ""))])
		for k in 3:
			if absf(ac[k]) > rad_to_deg(BURULMA_ESIK):
				var kk := "burulma%s%s%d" % [ad_k, z["yan"], k]
				if not _denetim_bildi.has(kk):
					_denetim_bildi[kk] = true
					var sahne: String = str(kisi.get_tree().current_scene.name) if kisi.get_tree().current_scene else ""
					print("VISAUDIT_ADAY burulma sahne=%s kisi=%s yan=%s kemik=%s aci=%.0f is=%s esya=%s" % [sahne, ad_k, z["yan"],
						BURULMA_AD[k], ac[k], rig.activity, str(z.get("kv_tur", "")) if z.get("ik_bu", false) else "-"])


## 0.99.138 ESYAEL (sahibi: "oyunda hiç kimse eşyaları tutmuyor"): bebeğin kollarına (üst kol ve dirsek pivotları)
## bağlı görünür eşya modelin elinde mi; koltuk altındaki eşya modelin üst kolunda mı; bağdaştaki okuyanın kitabı iki
## elinden birine değiyor mu. Ölçü: eşyanın görünür ağlarının dünya kutusuna el kemiğinden (koltukta üst kol ekseninden)
## uzaklık > ESYAEL_ESIK (dünya, kişinin/çocuğun ölçeğiyle). İki ardışık denetimde (2 sn) sürerse aday: geçişte (el
## eşyaya uzanırken) satır çıkmaz. Yalnız yakın (_seyrek 1), görünür, katman 2'deki kişide (eli dolu kişi katman 2'dedir).
const ESYAEL_ESIK := 0.08
var _esyael_once := {}


func _esya_denetle(gx: Transform3D, ad_k: String) -> void:
	var simdi := {}
	if _seyrek == 1 and katman() == 2 and kisi.is_visible_in_tree():
		var k := rig.body.global_basis.get_scale().y
		var koltuk := _koltuk_esya()
		var okuma := _okuma_kitabi()
		var eller: Array = []
		for z: Dictionary in _zincir:
			if z["tur"] == "kol":
				eller.append(gx * skel.get_bone_global_pose(z["kem"][2]).origin)
		for z: Dictionary in _zincir:
			if z["tur"] != "kol":
				continue
			var kem: Array = z["kem"]
			var el := gx * skel.get_bone_global_pose(kem[2]).origin
			# El: bilekten parmak uçlarına (avuç boyunca 9 cm, ölçekli) en yakın nokta
			var hg := gx * skel.get_bone_global_pose(kem[2])
			var el_uc := el + (hg.basis * (z["el_yon"] as Vector3)).normalized() * 0.09 * k
			var piv: Array = z["piv"]
			for kok: Node3D in [piv[0], piv[1]]:
				for c in kok.get_children():
					if not c is Node3D or c == piv[1] or String(c.name) in ["Wrist", "Baked"] or not (c as Node3D).visible:
						continue
					var ab := _gorunur_kutu(c)
					if ab.size == Vector3.ZERO:
						continue
					var d: float
					if c == koltuk:
						var s := gx * skel.get_bone_global_pose(kem[0]).origin
						var e := gx * skel.get_bone_global_pose(kem[1]).origin
						d = 1e9
						for i in 9:
							d = minf(d, _kutu_uzak(ab, s.lerp(e, i / 8.0)))
					else:
						d = 1e9
						for i in 5:
							d = minf(d, _kutu_uzak(ab, el.lerp(el_uc, i / 4.0)))
					if d > ESYAEL_ESIK * k:
						simdi["%s/%s" % [ad_k, _esya_adi(c)]] = d
		if okuma != null:
			var ab := _gorunur_kutu(okuma)
			var d := 1e9
			for e: Vector3 in eller:
				d = minf(d, _kutu_uzak(ab, e))
			if d > ESYAEL_ESIK * k:
				simdi["%s/okuma_kitabi" % ad_k] = d
	for a: String in simdi:
		if _esyael_once.has(a):
			_aday("esya_havada", a, simdi[a])
	_esyael_once = simdi


## Düğümün görünür, gizlenmemiş (bebeğin kendi ağları değil) ağlarının dünya kutusu; yoksa boş
func _gorunur_kutu(n: Node3D) -> AABB:
	var ab := AABB()
	var ilk := true
	for m in ([n] if n is MeshInstance3D else []) + n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or _gizli.has(mi):
			continue
		var la := mi.get_aabb()
		var xf := mi.global_transform
		for i in 8:
			var p := xf * la.get_endpoint(i)
			if ilk:
				ab = AABB(p, Vector3.ZERO)
				ilk = false
			else:
				ab = ab.expand(p)
	return ab


static func _kutu_uzak(ab: AABB, p: Vector3) -> float:
	var q := p.clamp(ab.position, ab.end)
	return q.distance_to(p)


static func _esya_adi(c: Node) -> String:
	for m in ["esya_tur", "tool_kind"]:
		if c.has_meta(m):
			return str(c.get_meta(m))
	return String(c.name).replace("@", "")


func _aday(tur: String, kim: String, deger: float) -> void:
	var k := tur + kim
	if _denetim_bildi.has(k):
		return
	_denetim_bildi[k] = true
	print("GDERIAUDIT_ADAY tur=%s kisi=%s deger=%.3f katman=%d is=%s" % [tur, kim, deger, katman(), rig.activity])


## Eli eşyaya götüren kol işleri (eşyasız da: iki el yükte/kürekte/kazanda)
const UZAT_EN := 1.18
## Bebeğin kol dinlenme açıklığının (Rig.arm_rest_z) aktarımda geri alınan payı
const KOL_KAPA := 1.0
## Modelde baş dönüşünün üst sınırı (rad)
const BAS_EN := 0.55
const COKUS_IS := ["crouch", "kneel", "sit_ground", "doze", "lean_down"]
const IS_KOL := ["carry", "push", "row", "dig", "sweep", "saw", "stir", "hammer", "chop", "paint", "haul"]


## ---------------------------------------------------------------------------------------------------------------------
## G27 PARMAKLAR VE KAVRAMA (kavrama.gd). Rahat el _kur'da bir kez; kavrama pozu tutuş değişince bir kez (parmak kemikleri
## animasyonsuz ve _yazilan dışında: yazılan poz kalır). El hedefi her yazımda eşyanın o anki yerinden (eşya pivotta
## kalır, el ona gider: KARAR 1).
## Sırtında kendi kalkanı olan modeller: elindeki bebek kalkanı kaldırılır (G25b denetimi 14)
const KALKAN_SIRT := ["sipahi"]
## Latin/Bizans tarafı (kalkan modeli: Bizans kalkanı; öbürleri Osmanlı söğüt kalkanı)
const KALKAN_LATIN := ["giustiniani", "giustiniani2", "ceneviz_asker", "leon", "imparator", "venedik_denizci", "notaras", "theodoros", "minotto"]
var _silahlar: Array = []


static func _parmak_kemigi(nm: String) -> bool:
	if not (nm.begins_with("L_") or nm.begins_with("R_")):
		return false
	var k := nm.substr(2)
	return k.begins_with("Avuc") or k.begins_with("Thumb") or k.begins_with("Index") or k.begins_with("Middle") \
		or k.begins_with("Ring") or k.begins_with("Pinky")


## El bilgileri ve rahat el. Katalogda parmağı kapalı el ("parmak": {"sag"/"sol": false}; Halil) bugünkü gibi kalır.
func _el_hazirla() -> void:
	var pm: Dictionary = (Esleme.katalog().get(ad, {}) as Dictionary).get("parmak", {})
	for z: Dictionary in _zincir:
		if z["tur"] != "kol":
			continue
		var y := skel.get_bone_name(z["kem"][2]).substr(0, 2)
		# GDERI_KAVRAMA0: önce kareleri (G25b: parmaksız el, eski tutuş)
		var izin := bool(pm.get("sag" if y == "R_" else "sol", true)) and not OS.has_environment("GDERI_KAVRAMA0")
		z["kv_b"] = Kavrama.el_bilgi(skel, ad, y) if izin else {}
		z["kv_poz"] = ""
		_rahat(z)


## Konuşma jestinde avucun ek dönüşü (rad, ön kol ekseninde; Rig.JEST_MODEL avucuna eklenir). inceleme15 ölçüsü: fatih.glb'nin
## avuç normali dinlenmede öbür modellerinkinden ~20–25° ters yuvarlanmış; aynı jest avucu Fatih'te aşağı-dışa çeviriyordu
## (yukarı bileşen −0,05), tek tip artış ise Nihat/Theodoros'ta avucu göğe çeviriyordu ("su avuçlama", 0,85).
const JEST_AVUC := {"fatih": 0.43}
## W20 FX-A JEST ELİ: anlatan elin avucu (JEST_MODEL 0,42 = 24°) göğse bakıyordu (nihat2 avuç normali öne -0,81, yukarı 0,48): elin
## yalnız sırtı görünüyordu. Katı: 0,42 -> 0,71 rad (yukarı 0,65); "kesme" jestlerinde (avuç 0) değişmez
const JEST_AVUC_KAT := 1.7
## Rad: jestte avucun ön kol ekseninde en büyük dönüşü (Fatih'in ek 0,43'üyle 1,14 olup avuç göğe bakıyordu)
const JEST_AVUC_EN := 0.9
## W20 FX-D: burulma ağırlığının doyduğu jest ağırlığı (bkz. katman 2 jest burulması)
const BURUL_W := 0.45
## El yönelimi ağırlığının en büyük değişim hızı (1/sn): 0->1 en az 1/JW_YON_HIZ sn (bkz. _jw_yumusat)
const JW_YON_HIZ := 6.0
var _jw_yum := {}


## Konuşma jesti ağırlığını el yönelimi için zamanla sınırlar (GDERI_JWYUM0=1 eskisi: ham ağırlık). Zincir 0,5 sn'den
## uzun işlenmediyse (katman 1, eşya) hedefe atlar.
func _jw_yumusat(yan: String, h: float) -> float:
	if _o44_jwyum0:
		return h
	var t: float = rig._t
	var d: Array = _jw_yum.get(yan, [])
	if d.is_empty() or t - float(d[1]) > 0.5 or t < float(d[1]):
		_jw_yum[yan] = [h, t]
		return h
	var v := move_toward(float(d[0]), h, (t - float(d[1])) * JW_YON_HIZ)
	_jw_yum[yan] = [v, t]
	return v


## Konuşma jestinde bileğin dinlenmedeki radyal sapmasının geri alınması (avuç normali çevresinde; w: konuşma jesti ağırlığı,
## binicide 0). inceleme15 kökü: fatih.glb'nin eli dinlenmede ön kola göre 14–16° başparmak yönüne kırık (öbür modellerde ≤ 1°);
## jestte bilek düz yazılınca bu kırık kalıyor, kalkık el bilekten kırık görünüyordu
## W19E (plan adım 6): dinlenme sapması iki eksende (radyal/ulnar ve avuç yanına bükülme) işaretli, yumuşak (tanh) hedefe çekilir.
## GDERI_JESTIKI0=1: eski tek yönlü (yalnız radyal sapma kaldırılır).
static var _jest_iki := not OS.has_environment("GDERI_JESTIKI0")
## Radyan: jest elinde radyal/ulnar sapma hedefi. Plandaki -4 ± 6° (katman 1 BILEK_HEDEF) jestte yetmedi: tanh doyumunda
## bilek -10° ulnar / -9° geride kalıyor, öne uzanan ön kolda koronal sapma (el_kam bsap) nihat2 L -27°, azap L 19°, asker L
## 17° (ölçüt |bsap| <= 12°). -2 ± 3°'te dinlenmesi -28° olan hikmet L'de rud -5, öne uzanan ön kolun koronal izdüşümünde
## |bsap| medyan 16,9° (ev1 pdA). 0 ± 2°: rud dinlenme sapması ne olursa -2..0
const JEST_BILEK_HEDEF := 0.0
const JEST_BILEK_PAY := deg_to_rad(2.0)
## Radyan: avuç yanına bükülme (- geriye). Dinlenme pozunda bilek -16..-31° geriye kırık (asker L -18, nihat2 L -22, azap L
## -31; el ön koldan kopuk görünüyordu). +2 ± 4°: ölçülen flx -2..-3° (çok hafif geride, düz ama donuk değil)
const JEST_BUK_HEDEF := deg_to_rad(2.0)
const JEST_BUK_PAY := deg_to_rad(4.0)

func _jest_sapma(z: Dictionary, w: float) -> Quaternion:
	var b: Dictionary = z.get("kv_b", {})
	if b.is_empty():
		return Quaternion.IDENTITY
	if not b.has("jest_sap"):
		b["jest_sap"] = []
		var km: Array = z["kem"]
		var y := str(b["id"]).get_slice("|", 1)
		var mi := skel.find_bone(y + "Middle1")
		var ii := skel.find_bone(y + "Index1")
		var pi := skel.find_bone(y + "Pinky1")
		if mi >= 0 and ii >= 0 and pi >= 0:
			var bil := skel.get_bone_global_rest(km[2]).origin
			var f := (bil - skel.get_bone_global_rest(km[1]).origin).normalized()
			var h := (skel.get_bone_global_rest(mi).origin - bil).normalized()
			var yv := (skel.get_bone_global_rest(ii).origin - skel.get_bone_global_rest(pi).origin).normalized()
			var sap := atan2(-f.dot(yv), f.dot(h))
			var n: Vector3 = b["n0"]
			var sg := signf(n.cross(h).dot(yv))
			var hb: Basis = (b["hg"] as Transform3D).basis
			b["jest_sap"] = [(hb.inverse() * n).normalized(), -sg * maxf(sap, 0.0)]
			if _jest_iki:
				# W19E: sapma el eksenine dik radyal yönle (eski yv el eksenine eğikti: nihat2 L -10° ölçülüyordu, gerçekte -24°)
				# ve avuç yanına bükülme ile; ikisi de yumuşak hedefe. Jest elinde bilek kırıktı (el_kam jw > 0,8: nihat2 L
				# ulnar -24 / geriye -25°, azap L -22 / -34°, asker L -18 / -22°)
				var yr := (yv - h * yv.dot(h)).normalized()
				var pa := h.cross(yr).normalized()
				if pa.dot(n) < 0.0:
					pa = -pa
				var rud := atan2(-f.dot(yr), f.dot(h))
				var flx := atan2(-f.dot(pa), f.dot(h))
				var dr := JEST_BILEK_HEDEF + JEST_BILEK_PAY * tanh((rud - JEST_BILEK_HEDEF) / JEST_BILEK_PAY) - rud
				var dfl := JEST_BUK_HEDEF + JEST_BUK_PAY * tanh((flx - JEST_BUK_HEDEF) / JEST_BUK_PAY) - flx
				b["jest_sap"] = [(hb.inverse() * h.cross(yr)).normalized(), dr, (hb.inverse() * h.cross(pa)).normalized(), dfl]
	var ws: Array = b["jest_sap"]
	if ws.is_empty():
		return Quaternion.IDENTITY
	if ws.size() > 2:
		return Quaternion(ws[2], float(ws[3]) * w) * Quaternion(ws[0], float(ws[1]) * w)
	return Quaternion(ws[0], float(ws[1]) * w)


## W20 FX-F ONARIM (madde 4; çürütücü curut1/s26 serit_26_sipahi-3_yuru_tam34 #5-#11, asker-yeniceri-1_yuru_tam34: "eller
## basamağı kavramıyor, yumruklar merdivenin yanında havada"; 1. tur kapı s43/a26 A/B "tırmanırken el basamağı kavramıyor"):
## ClimbAnim bebeğin avucunu GERÇEK basamağa koyuyor (Rig.reach), ama GDeri'de tırmanma işi (climb_a/climb_b) eli bebeğin
## avucuna götüren işlerden (IS_KOL, eşya, duruş) değildi: modelin kolu bebeğin kol AÇILARINI alıyor, modelin kol boyu
## bebeğinkinden farklı olduğundan el basamaktan 10-25 cm açıkta, havada kalıyordu. Tırmanırken (ClimbAnim bağlı, açık) el
## bebeğin avucuna gider; avuç basamağın üstündeyse (eksene BASAMAK_TUT'tan yakın) el basamağı Kavrama'yla güç tutuşunda
## kavrar (avuç merdivene, parmaklar basamağın üstünden sarar; KAVRAMAAUDIT ölçer); basamaklar arasında (bırakıp uzanırken)
## el avucun yolunu izler. Erim dışında kol avuca doğru uzanır (kavramaz). GDERI_FXFO0=1 / GDERI_FXF0=1: eskisi
const BASAMAK_R := 0.03
const BASAMAK_TUT := 0.07

func _tirmanis() -> bool:
	if not _fxfo:
		return false
	var ca := kisi.get_node_or_null("ClimbAnim")
	return ca != null and str(ca.get("state")) != "off" and not bool(ca.get("paused"))


## [hedef] ya da [hedef, el dönüşü] (iskelet uzayı)
func _basamak_tut(z: Dictionary, el: Node3D, skel_inv: Transform3D) -> Array:
	var ca := kisi.get_node_or_null("ClimbAnim")
	var pw: Vector3 = el.global_transform * (el.get_meta("hand") as Vector3)
	var s: Vector3 = z["s"]
	var erim: float = (z["a"] + z["b"]) * 0.99
	var b: Dictionary = z.get("kv_b", {})
	if not b.is_empty() and str(ca.get("state")) == "climb" and not bool(ca.get("rope")) and not bool(ca.get("sliding")):
		var o: Vector3 = ca.get("_o")
		var u: Vector3 = ca.get("_u")
		var f: Vector3 = ca.get("_f")
		var r: Vector3 = ca.get("_r")
		var r0: float = ca.get("rung0")
		var gp: float = maxf(float(ca.get("gap")), 0.05)
		var c := o + u * (r0 + roundf(((pw - o).dot(u) - r0) / gp) * gp)
		var P := c + r * (pw - c).dot(r)      # basamağın ekseninde avuca en yakın nokta
		if pw.distance_to(P) < BASAMAK_TUT:
			var olc := skel.global_transform.basis.get_scale().x
			var fd := (P - skel.global_transform * s).normalized()       # parmaklar omuzdan basamağa (ön kol yönü)
			z["kv_tur"] = "basamak"
			var h := _kavra_son(z, b, skel_inv * P, (skel_inv.basis * r).normalized(), (skel_inv.basis * fd).normalized(),
				BASAMAK_R / maxf(olc, 0.0001), olc, (skel_inv.basis * (-f - u * 0.3)).normalized(), Vector3.ZERO)
			var uzk := ((h[0] as Vector3) - s).length()
			if uzk <= erim and uzk >= absf(float(z["a"]) - float(z["b"])) + 0.001:
				return [h[0], h[1]]
			# Erim dışı (uzak ya da omzun dibinde: kol iki kemiğin farkından yakına katlanamaz, el 2,6 cm açıkta "tutuyordu"; 26'da
			# merdivene yeni geçen er): kavrama uygulanmaz, KAVRAMAAUDIT'te ölçülmez (denetimin kuralı)
			z["kv_tur"] = ""
			z.erase("kv_t")
	var hp := skel_inv * pw
	if (hp - s).length() > erim:
		hp = s + (hp - s).normalized() * erim
	return [hp]


func _rahat(z: Dictionary) -> void:
	var b: Dictionary = z.get("kv_b", {})
	if not b.is_empty():
		Kavrama.parmak_yaz(skel, b, "rahat", 0.0, skel.global_transform.basis.get_scale().x)
	z["kv_poz"] = "rahat"


## Dizginin yarıçapı (m): parmaklar ince deri kayışın (Horse._tup 0,009) çevresinde yumruk olur
const DIZGIN_R := 0.011
## Binicide ön kolun içe dönüşü (rad, üst kolun kendi ekseninde; jest burulmasıyla aynı yol, dışa +): 28o'da eller omuz
## genişliğinde açıktı (inceleme14 "tavuk kanadı"); dizginde eller eğerin önünde birbirine yaklaşır
const BINIS_BURULMA := -0.35


## W17B DİZGİN TUTUŞU (28o "direksiyon tutuşu", inceleme15: eller omuz genişliğinde, yüksek, asimetrik; ön kollar paralel
## ileri). ride dalında elin IK hedefi yoktu: el bebeğin açılarından aktarılıyordu (eller 51 cm ayrık, biri kaşın 12 cm
## üstünde, dirsek 93°/110°: modelin dinlenmedeki sağ-sol ön kol farkı tek dönmeli aktarımda kalıyor). Yumruk atın eyer
## kaşının önünde iki yanda simetrik hedefe IK ile gider; bilek dinlenmedeki gibi düz, başparmak üstte, dizgin yumruğun
## içinden (Horse._dizgin_guncelle). Hedef binicinin kökünde (eyerle iner-kalkar; atın kökünde sabitken yürüyüşte kol
## 152°'ye geriliyordu). GDERI_DIZGIN_IK0=1: eski aktarım.
## Yumruk ortalarının orta hattan uzaklığı (m): aralarında 16 cm (W16B ölçüsü 18,8 cm; kabul 15-20)
const DIZGIN_YARI := 0.08
## Görünen elin ortası (DIZGIN_EL_ORTA) kaşın bu kadar altında (m). 0: kaş hizasında; Fatih'te el ekseni (bilekten 4,5 cm)
## kaşın 1,7 cm altında (0,015'te yumruk ortasıyla 4,1 cm altı; kabul -5..+2)
const DIZGIN_KAS_ALT := 0.0
## Yumruk omzun en az bu kadar altında (m). at_sipahi'nin (Fatih dışında bütün atlılar) kaşı oturmanın 35 cm üstünde,
## binicinin omzunun yalnız 24 cm altında (sultan atı: 23,5 cm, omzun 32 cm altı): kaşa göre konan eller göğse kalkıyordu
## (Karaca el-omuz 17-21 cm, ön kol yukarı eğik). Eller kaşın 3 cm altına iner (kaşın önü boş: ön yüzü 4 cm'de 18 cm düşer)
const DIZGIN_OMUZ_ALT := 0.27
## Yumruk kaşın en çok bu kadar önünde (m); omuzdan bileğe erim DIZGIN_ERIM'i aşarsa 1 cm adımla kaşa yaklaşır, en çok
## DIZGIN_ON_EN'e dek (at_sipahi'de kaşın 10 cm önü kolu 140-150°'ye geriyordu; W16B kuralı erim yetmeyince yumruğu kaşın
## 4 cm üstüne kaldırıyordu)
const DIZGIN_ON := 0.10
const DIZGIN_ON_EN := 0.03
## Kolların erim oranı eşitlenirken yumruk en çok bu kadar öne/geri (m; kabul: yumruklar arası ileri-geri ≤ 2 cm); kaşın
## DIZGIN_ON_EN önünden geriye geçmez (Karaca'nın kısa sağ kolu yumruğu kaşın 1,8 cm önüne çekiyordu, başparmağın ucu at_sipahi
## eyerinin 25 cm genişliğindeki ön kaşının içindeydi)
const DIZGIN_ON_FARK := 0.015
## Omuzdan bileğe en çok kolun (üst + ön kol) bu kesri: dirsek ~115°'den gergin değil
const DIZGIN_ERIM := 0.84
## Dizginin yumruktaki ekseni dikeyden öne (derece): başparmak üstte, boğum hattı dik
const DIZGIN_EGIM := 25.0
## Dirsek kutbu: aşağı, biraz geri (DIZGIN_KUTUP_GERI) ve dışa. Dışa payı kol başına _dizgin_hedef bulur (dirsek
## DIZGIN_DIRSEK_X'te); DIZGIN_KUTUP_YAN yalnız çözüm yoksa (sabit payla iki dirsek ayrı kalıyordu: 0 / 0,1 / 0,2 / 0,3 →
## dirsekler arası 3,2 / 3,6 / 4,1 / 4,1 cm; kol başına çözümle 0,1 cm)
const DIZGIN_KUTUP_GERI := 0.35
const DIZGIN_KUTUP_YAN := 0.1
## Dirseğin omuzdan dışa uzaklığı (m; eksi: içe), binicinin kök çerçevesinde; iki kolda aynı. Dirsek gövdenin yanında, omuz
## ekleminin hafif içinde (taban bebek pozu +0,3..+1,2 cm; "kol çok açık" geri gelmesin)
const DIZGIN_DIRSEK_X := -0.015
## Öbür el eşya tutuyorsa (36b mızraklı atlı) iki dizgin bu elde (Horse): yumruk orta hatta bu kadar yaklaşır (m)
const DIZGIN_TEK_YARI := 0.04
## Görünen elin ortası yumrukla (dizgin ekseni) bilek arasında bu kesirde; kaş/omuz hizası ve iki elin eşitliği bu noktaya
## göre. Karaca'nın (at_sipahi) sağ el kemiği boğumlara göre 2,3 cm işaret parmağı yanında (boğumların el eksenine uzaklığı
## sol +1,8..-4,0, sağ -0,4..-6,4 cm; Fatih iki elde +6,3..+0,4): yumruklar aynı yükseklikteyken bilekler 2,4 cm farklıydı
## (eller_dy -2,2). Modelden modele bilek yumruğun altında (Fatih 2,6 cm) ya da üstünde (sipahi 2-3 cm): yumruk kaşta iken
## el kaşın 2,6 cm altı / 3 cm üstü. Kaş/omuz hizasında yalnız yukarı düzeltilir: at_sipahi'de yumruk kaşın 3-4 cm önünde
## (erim sınırı), başparmağın ucu yumruğun 5 cm gerisinde; sipahiyi 1,2 cm indirmek başparmağı kaşa sokuyor, dirseği
## 124°'den 138°'ye geriyordu
const DIZGIN_EL_ORTA := 0.5
## Bu yükseklik düzeltmeleri en çok (m; modelin elleri aşırı farklıysa yumruklar birbirinden uzaklaşmasın)
const DIZGIN_DY_EN := 0.015
var _dz_kare := -1
var _dz_orta := Vector3.INF


## Yumrukların ortası (binicinin kök yereli, x = 0): iki kol için ORTAK (her kolun kendi erimiyle kayan hedef at_sipahi'de
## elleri 4,2 cm farklı yüksekliğe koyuyordu). Karede bir kez.
func _dizgin_orta(h: Horse) -> Vector3:
	var kare := Engine.get_process_frames()
	if kare == _dz_kare and not _zorla:
		return _dz_orta
	_dz_kare = kare
	_dz_orta = Vector3.INF
	var kas := h.eyer_kasi()
	if kas == Vector3.INF:
		return _dz_orta
	# eyerin oturma noktası kökün (_ride_dy, _ride_dz) üstünde/önünde (Horse.mount, _oturus_olc)
	var kl := kas - Vector3(0.0, h.eyer - h._ride_dy, h.eyer_z - h._ride_dz)
	var kinv := kisi.global_transform.orthonormalized().affine_inverse() * skel.global_transform
	var olc := skel.global_transform.basis.get_scale().x
	var kollar: Array = []
	var omuz_y := INF
	for z: Dictionary in _zincir:
		if z["tur"] == "kol" and not (z.get("kv_b", {}) as Dictionary).is_empty():
			kollar.append(z)
			omuz_y = minf(omuz_y, (kinv * (z["s"] as Vector3)).y)
	if kollar.is_empty():
		return _dz_orta
	var y := minf(kl.y - DIZGIN_KAS_ALT, omuz_y - DIZGIN_OMUZ_ALT)
	# bileğin yumruğa göre yeri (binicinin kök yereli): önceki karede kurulan elden (_dizgin_hedef "dz_bilek"); ilk karede
	# omuzdan yumruğa doğrultuda el boyu (bilek → avucun ortası + dizginin yarıçapı) kadar geride
	var bilek: Array[Vector3] = []
	var omuz: Array[Vector3] = []
	var boy := PackedFloat32Array()
	for z: Dictionary in kollar:
		var sg := 1.0 if z["yan"] == "r" else -1.0
		omuz.append(kinv * (z["s"] as Vector3))
		boy.append((float(z["a"]) + float(z["b"])) * olc)
		if z.has("dz_bilek"):
			bilek.append(z["dz_bilek"])
		else:
			var b: Dictionary = z["kv_b"]
			var el_boy := (((b["avuc_g"] as Vector3) - (b["hg"] as Transform3D).origin).length() + (DIZGIN_R + Kavrama.avuc_yari(b)) / maxf(olc, 0.0001)) * olc
			bilek.append((Vector3(sg * DIZGIN_YARI, y, kl.z + DIZGIN_ON) - omuz[-1]).normalized() * el_boy)
	var bilek_y := 0.0
	for i in kollar.size():
		bilek_y += bilek[i].y / kollar.size()
	y += clampf(bilek_y * DIZGIN_EL_ORTA, 0.0, DIZGIN_DY_EN)
	var dy := PackedFloat32Array()
	for i in kollar.size():
		kollar[i]["dz_dy"] = clampf((bilek[i].y - bilek_y) * DIZGIN_EL_ORTA, -DIZGIN_DY_EN, DIZGIN_DY_EN)
		dy.append(kollar[i]["dz_dy"])
	var dz := DIZGIN_ON
	while dz > DIZGIN_ON_EN + 0.001:
		var sigar := true
		for i in kollar.size():
			var sg := 1.0 if kollar[i]["yan"] == "r" else -1.0
			if (Vector3(sg * DIZGIN_YARI, y + dy[i], kl.z + dz) - bilek[i] - omuz[i]).length() > boy[i] * DIZGIN_ERIM:
				sigar = false
		if sigar:
			break
		dz -= 0.01
	_dz_orta = Vector3(0.0, y, kl.z + maxf(dz, DIZGIN_ON_EN))
	# Kolların erim oranı eşit (yumruk kolun kendi ileri-geri payıyla, en çok DIZGIN_ON_FARK): modelin ön kolları farklı
	# boyda (Fatih 34 / 31,5 cm); aynı z'deki yumruklarda bir kol 99°, öbürü 112° bükük, üst kollar 15° farklı öndeydi
	var oran := PackedFloat32Array()
	for i in kollar.size():
		kollar[i]["dz_ek"] = 0.0
		var sg := 1.0 if kollar[i]["yan"] == "r" else -1.0
		oran.append((Vector3(sg * DIZGIN_YARI, y + dy[i], _dz_orta.z) - bilek[i] - omuz[i]).length() / boy[i])
	if kollar.size() == 2:
		var hedef := (oran[0] + oran[1]) * 0.5
		for i in 2:
			var sg := 1.0 if kollar[i]["yan"] == "r" else -1.0
			var v := Vector3(sg * DIZGIN_YARI, y + dy[i], _dz_orta.z) - bilek[i] - omuz[i]
			var L := hedef * boy[i]
			var k2 := L * L - v.x * v.x - v.y * v.y
			if k2 > 0.0:
				kollar[i]["dz_ek"] = clampf(sqrt(k2) - v.z, maxf(-DIZGIN_ON_FARK, kl.z + DIZGIN_ON_EN - _dz_orta.z), DIZGIN_ON_FARK)
	return _dz_orta


## Dizgin elinin IK hedefi: [el kemiği konumu (iskelet uzayı), küresel dönme, dirsek kutbu]; at modelsiz/eyersizse ya da el
## bilgisi yoksa [] (eski aktarım ve BINIS_BURULMA)
func _dizgin_hedef(z: Dictionary, skel_inv: Transform3D) -> Array:
	var h := kisi.get_parent() as Horse
	var b: Dictionary = z.get("kv_b", {})
	if h == null or b.is_empty() or _o44_dizgin_ik0:
		return []
	var orta := _dizgin_orta(h)
	if orta == Vector3.INF:
		return []
	var hx := kisi.global_transform.orthonormalized()
	var hb := hx.basis
	var sg := 1.0 if z["yan"] == "r" else -1.0
	var up := hb.y
	var fw := hb.z
	var yan := hb.x * sg
	var yari := DIZGIN_TEK_YARI if rig._holding[1 if z["yan"] == "l" else 0] else DIZGIN_YARI
	var P_w := hx * (orta + Vector3(sg * yari, float(z.get("dz_dy", 0.0)), float(z.get("dz_ek", 0.0))))
	var e := deg_to_rad(DIZGIN_EGIM)
	var A_w := (up * cos(e) + fw * sin(e)).normalized()
	var olc := skel.global_transform.basis.get_scale().x
	var P := skel_inv * P_w
	var A := (skel_inv.basis * A_w).normalized()
	var kg := DIZGIN_KUTUP_GERI
	var pole := skel_inv.basis * (-up - fw * kg + yan * DIZGIN_KUTUP_YAN)
	var r_s := DIZGIN_R / maxf(olc, 0.0001)
	# Bilek dinlenmedeki gibi düz (el ön kolun doğrultusunda); boğum hattı (işaret → serçe) dizgin ekseninde: başparmak üstte.
	# Kavrama.el_hedef kullanılmaz (W16B: bilek 35-38° kırık çıkıyordu): dönme doğrudan kurulur
	var hq0: Quaternion = b["hq0"]
	var FD0 := (Basis(hq0) * (z["el_yon"] as Vector3)).normalized()
	var k0: Vector3 = b["k0"]
	var k0p := (k0 - FD0 * k0.dot(FD0)).normalized()
	var b0 := Basis(FD0, k0p, FD0.cross(k0p))
	var hg: Transform3D = b["hg"]
	var off0: Vector3 = ((b["avuc_g"] as Vector3) - hg.origin) + (b["n0"] as Vector3) * (r_s + Kavrama.avuc_yari(b) / olc)
	var H := P
	var q := Quaternion.IDENTITY
	# Dirsek omzun DIZGIN_DIRSEK_X dışında (iki kolda aynı): modelin kol boyları sağ-sol farklı (Fatih üst kol 27 / 28,6,
	# ön kol 34 / 31,5 cm), aynı kutupla bir dirsek omzun 1,5 cm içinde öbürü 4,8 cm içindeydi (kutbun yan payı farkı
	# değiştirmiyordu: 0 → 0,3 için 3,2 → 4,1 cm). Kutbun yan payı kolun kendi dirseğinden bulunur (iki deneme, kesen;
	# bilek her turda yenilenir)
	var pinv := hx.affine_inverse() * skel.global_transform
	var sx := absf((pinv * (z["s"] as Vector3)).x)
	var p0 := skel_inv.basis * (-up - fw * kg)
	var py := skel_inv.basis * yan
	for it in 3:
		var y0 := absf((pinv * _oku_dirsek(z, H, p0)).x) - sx
		var y1 := absf((pinv * _oku_dirsek(z, H, p0 + py * 0.4)).x) - sx
		if absf(y1 - y0) > 0.002:
			pole = p0 + py * clampf((DIZGIN_DIRSEK_X - y0) * 0.4 / (y1 - y0), -0.6, 0.8)
		var fd := (H - _oku_dirsek(z, H, pole)).normalized()
		var upv := (A - fd * A.dot(fd)).normalized()
		var b1 := Basis(fd, upv, fd.cross(upv))
		var R := (b1 * b0.inverse()).orthonormalized()
		q = (Quaternion(R) * hq0).normalized()
		H = P - R * off0
	z["dz_bilek"] = pinv * P - pinv * H
	var s: Vector3 = z["s"]
	var erim := (float(z["a"]) + float(z["b"])) * 0.97
	if (H - s).length() > erim:
		H = s + (H - s).normalized() * erim
	return [H, q, pole]


## Kol dizgini tutuyor mu (binicinin parmak pozu dizgin)
func kv_dizgin_ok(z: Dictionary) -> bool:
	return z.get("kv_poz", "") == "dizgin"


## Dizginin yumruktaki ucu (küresel): [serçenin altında yumruktan çıktığı yer, yumruğun içindeki eksen noktası]; kol dizgin
## tutmuyorsa []. Horse dizgini buraya çizer: bilekten 4,5 cm'lik el ekseni noktasına çizilen dizgin yakın elin sırtında
## bitiyordu (28o 1on34, Karaca)
func dizgin_ucu(yan: String) -> Array:
	for z: Dictionary in _zincir:
		if z["tur"] != "kol" or z["yan"] != yan:
			continue
		var b: Dictionary = z.get("kv_b", {})
		if b.is_empty() or not kv_dizgin_ok(z):
			return []
		var olc := maxf(skel.global_transform.basis.get_scale().x, 0.0001)
		var k: Vector3 = b["k0"]
		var c: Vector3 = (b["avuc_g"] as Vector3) + (b["n0"] as Vector3) * ((DIZGIN_R + Kavrama.avuc_yari(b)) / olc)
		if not b.has("dz_serce"):
			# serçe kökünün dizgin eksenindeki yeri (dinlenme), serçenin yarı kalınlığı kadar altı
			var si := skel.find_bone(skel.get_bone_name(z["kem"][2]).substr(0, 2) + "Pinky1")
			b["dz_serce"] = ((skel.get_bone_global_rest(si).origin - c).dot(k) if si >= 0 else -0.03 / olc) \
				- Kavrama.parmak_yari(b) / olc
		var xf := skel.global_transform * skel.get_bone_global_pose(z["kem"][2]) * (b["hg"] as Transform3D).affine_inverse()
		return [xf * (c + k * float(b["dz_serce"])), xf * c]
	return []


func _dizgin_tut(z: Dictionary) -> void:
	var b: Dictionary = z.get("kv_b", {})
	if not b.is_empty():
		var olc := skel.global_transform.basis.get_scale().x
		Kavrama.parmak_yaz(skel, b, "guc", DIZGIN_R / maxf(olc, 0.0001), olc)
	z["kv_poz"] = "dizgin"


## Kol eşya tutuyor mu: Rig'in 12 karede bir baktığı _holding; pişirmede (poz_aktar) o an dirseğin çocuklarından
func _tutuyor(z: Dictionary) -> bool:
	var i := 0 if z["yan"] == "l" else 1
	if not _zorla:
		return rig._holding[i]
	var el: Node3D = z["piv"][1]
	var wr := el.get_node_or_null("Wrist")
	for c in el.get_children():
		if c != wr and c is Node3D and String(c.name) != "Baked" and (c as Node3D).visible and not c.has_meta("not_held"):
			return true
	return false


## Tablodaki eşya için el hedefi: [el kemiği konumu (iskelet uzayı), küresel dönme, dirsek yönü]; tabloda yoksa []
func _kavrama(z: Dictionary, el: Node3D, skel_inv: Transform3D, hdf_bebek: Vector3) -> Array:
	var b: Dictionary = z.get("kv_b", {})
	if b.is_empty():
		return []
	if _kolk != null and z["yan"] == "l" and _kolk.acik():
		return []      # kalkanın tutamağı kolla gelir (kol_kalkan.gd)
	# Anahtar yalnız çocuk sayısıysa bırakıp yeniden tutan kişide (sayı aynı) silinmiş eşya aranıyor, el yenisini sarmıyordu:
	# en son takılanın kimliği de katılır
	var n := el.get_child_count()
	if n > 0:
		n += 64 * int(el.get_child(n - 1).get_instance_id())
	if z.get("kv_n", -1) != n:
		z["kv_n"] = n
		z["kv_e"] = Kavrama.esya_bul(el, rig, _gizli)
	var e: Array = z["kv_e"]
	if e.is_empty() or not is_instance_valid(e[1]):
		# 0.99.135: eşya elden çıktı (verildi, bırakıldı): eski kavrama noktası denetime kalmasın (bölüm 3'te Hikmet çay
		# bardağını verince iki kare boyunca "avuç 38 cm" yanlış KAVRAMAAUDIT)
		z.erase("kv_P")
		return []
	var node: Node3D = e[1]
	if not el.is_ancestor_of(node):
		# Eşya elden düştü (Duelist.drop_weapons): el bırakır, parmaklar açılır
		if z.get("kv_poz", "") != "rahat":
			_rahat(z)
		z.erase("kv_P")
		return []
	if e[0] == "shield" and ad in KALKAN_SIRT:
		# Kalkanın ağları gizlenir (kalabalık pişiricisi ağın kendi görünürlüğüne bakar), bağlama düğümü de
		for c in node.find_children("*", "MeshInstance3D", true, false):
			(c as MeshInstance3D).visible = false
		node.visible = false
		z["kv_n"] = -1
		return []
	var t: Dictionary = Kavrama.TABLO[e[0]]
	z["kv_tur"] = str(e[0])
	# Hedef 3: eşyanın gerçek modeli (yordamsal ağ gizlenir, model aynı düğümün çocuğu)
	if not node.has_meta("gderi_silah") and not _o44_kavrama0:
		var mk := str(e[0])
		if mk == "shield":
			mk = "shield_biz" if (ad.begins_with("biz_") or ad in KALKAN_LATIN) else "shield_osm"
		elif mk == "sword" and (ad.begins_with("biz_") or ad in KALKAN_LATIN):
			mk = "sword_biz"
		if Kavrama.model_tak(node, mk) != null:
			_silahlar.append(node)
	if str(e[0]) == "arac":
		t = Kavrama.arac_tablo(node, t)      # W20 FX-E onarım: sapın görünen kalınlığı
	var x0 = node.get_meta("gd_dinlen") if node.has_meta("gd_dinlen") else null
	if x0 != null:
		node.transform = x0          # bebeğin kendi yeri: dinlenme yönü her yazımda ondan kurulur
	if t.has("egim") and node.rotation.x < float(t["egim"]):
		node.rotation.x = float(t["egim"])
	_dinlen(z, str(e[0]), node, el, t)
	if str(e[0]) == "bow" and z["yan"] == "l":
		_yay_kaldir(z, node, x0 != null)
	var gx := skel.global_transform
	var olc := gx.basis.get_scale().x
	var xf := skel_inv * node.global_transform
	var r_s: float = float(t["r"]) * node.global_transform.basis.get_scale().x / olc
	var ek: Vector3 = t["eksen"]
	var A := (xf.basis * ek).normalized()
	var fd := (skel_inv.basis * (el.global_basis * Vector3.DOWN)).normalized()
	var P: Vector3
	var n_ist := Vector3.ZERO
	var pole := Vector3.ZERO
	if t["tur"] == "kalkan":
		P = xf * (t["nokta"] as Vector3)
		n_ist = (xf.basis * Vector3.BACK).normalized()
	elif t["tur"] == "duz" and _cimdik_mi(node):
		return _cimdik(z, b, node, skel_inv, hdf_bebek, olc)
	elif t["tur"] == "duz":
		# Eşyanın dünya kutusunun altının ortası; avuç yukarı; boğum hattı ön kola dik ve yatay
		var kutu := AABB()
		var ilk := true
		for c in node.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			if mi.is_visible_in_tree() and mi.mesh:
				var wa: AABB = mi.global_transform * mi.get_aabb()
				kutu = wa if ilk else kutu.merge(wa)
				ilk = false
		if ilk:
			return []
		# Yassı eşya (tepsi, tabak, katlı kaftan): avuç altta düz, parmaklar açık. İnce sap çapında kavrayış parmakları
		# tepsinin içinden bardakların arasına büküyordu (0.99.142: gösterilen eşya gövdeye göre dik)
		var genis := minf(kutu.size.x, kutu.size.z)
		# Dolu gövdeli kutu eşya da (Büro'nun makinesi, "dolu_taban"): el altından tutar. Ortadan 4 cm aşağısı gövdenin içi:
		# parmaklar objektiften dışarı çıkıyordu (17)
		if kutu.size.y < genis * 0.45 or (node.get_child_count() > 0 and node.get_child(0).has_meta("dolu_taban")):
			r_s = maxf(r_s, genis * 0.8 / olc)
			z["kv_yassi"] = true
		# Dönen/çapraz eşyada kutunun altı boşlukta kalabilir: ortadan en çok 4 cm aşağısı
		var alt := kutu.get_center() - Vector3(0, minf(kutu.size.y * 0.5, 0.04), 0)
		if bool(z.get("kv_yassi", false)):
			# Yassı eşyanın altı gerçekten altta (bardaklı tepside kutunun ortası yüksekte: avuç tepsinin içinde kalıyordu)
			alt = kutu.get_center() - Vector3(0, kutu.size.y * 0.5 + 0.004, 0)
		var ytb: Array = _yassi_taban(node) if FXC_YASSI and node == rig._held else []
		if not ytb.is_empty():
			# W19 FX-C: bardaklı tepside kutu bardaklarla yüksek (yassı sayılmıyordu): avuç tepsinin tabanının 1,5 cm içinde,
			# parmaklar tabanın üstünden geçiyordu (3, Hikmet #4, #10). Avuç tabanın (en geniş yatay ağ) alt yüzünün altında
			z["kv_yassi"] = true
			r_s = maxf(r_s, genis * 0.8 / olc)
			var ytb0: Vector3 = ytb[0]
			if FXE_YATAY and node.has_meta("fxe_el"):
				# W20 FX-E onarım (Chapter3.tepsi_koy2 C): tepsi masaya bırakılırken avuç tepsinin (eğik) tabanının altından
				# yakın kenara ve dışına kayar (tepsinin yerelinde -z, kişiye doğru)
				ytb0 += Vector3(0, 0, -float(node.get_meta("fxe_el")) / maxf(node.global_basis.get_scale().z, 0.001))
			alt = node.global_transform * ytb0 - Vector3(0, 0.004, 0)
		var yuk := (skel_inv.basis * Vector3.UP).normalized()
		P = skel_inv * alt + yuk * r_s          # silindir merkezi kutunun altının r üstünde: avuç tam altta
		# Parmaklar yatay (ön kolun yataydaki izi): ön kol öne-yukarı kalkınca parmaklar dikiliyor, avuç arkaya dönüyor,
		# parmaklar tepsiyi/kaftanı delip üstten çıkıyordu (0.99.142)
		var fd_y := fd - yuk * fd.dot(yuk)
		if fd_y.length() > 0.1:
			fd = fd_y.normalized()
		A = fd.cross(yuk)
		if A.length() < 0.1:
			A = (skel_inv.basis * Vector3.RIGHT).normalized()
		A = A.normalized()
		n_ist = yuk
		if not ytb.is_empty():
			# W19 FX-C: tepsiyi taşıyan kolun dirseği gövdenin yanında, aşağıda, biraz geride ve dışta (garson tutuşu). Kutupsuz
			# IK dirseği klibin kolundan alıyordu: üst kol dikeyden 58°, dirsek öne-yukarı (stüdyo tepsi1)
			var ilr := (skel_inv.basis * rig.body.global_basis.z).normalized()
			var ds: Vector3 = (z["s"] as Vector3) - (_grest[_hip_i] as Transform3D).origin
			ds -= yuk * ds.dot(yuk) + ilr * ds.dot(ilr)
			pole = -yuk - ilr * 0.35 + (ds.normalized() * 0.35 if ds.length() > 0.0001 else Vector3.ZERO)
	else:
		var o: Vector3 = t.get("o", Vector3.ZERO)
		var pa := xf * (o + ek * float(t["a"]))
		var pb := xf * (o + ek * float(t["b"]))
		if t["sec"] == "ideal":
			# Uzun sap: dirsek bükük, el kalça hizasının önünde (sap avuçtan geçer, uç yukarı); dirsek geride ve dışta
			var asagi := (skel_inv.basis * Vector3.DOWN).normalized()
			var ileri := (skel_inv.basis * rig.body.global_basis.z).normalized()
			var s: Vector3 = z["s"]
			var boy: float = z["a"] + z["b"]
			# 0.99.135 (G27 Faz 0 denetimi 4, "tavuk kanadı"): el kalça ile göğüs arasında, dirsek geride-aşağıda ve gövdeye
			# yakın (önceden yana-yukarı açılıyordu: dış payı 0,5)
			var ideal_p := s + asagi * boy * 0.78 + ileri * boy * 0.26
			P = Geometry3D.get_closest_point_to_segment(ideal_p, pa, pb)
			var dis := Vector3(0, 0, signf(s.z))
			pole = -ileri * 0.8 + asagi * 0.6 + dis * 0.15
			var fd_b := fd
			fd = (ileri + asagi * 0.6).normalized()
			# 0.99.140: bebeğin eli kalkınca (değneği başının üstüne kaldırıp indirme, işaret) model eli bebeğin eline gider;
			# "ideal" tutuş eli hep kalça hizasında tutuyordu: hocanın değneği hiç kalkmıyor, Tolga'ya inmiyordu (17e 09_swing)
			# G38: işaret tersti: bebeğin eli AŞAĞIDAYKEN (sarkık kol: duran, yürüyen mızraklı) tutuş bebeğin eline iniyor, modelin
			# kısa kolu dümdüz gerilip (uzama 1,18) saptan 1-3 cm ayrı kalıyordu; el kalkınca ise kalkmıyordu. GDERI_IDEALYON0=1: eskisi
			var kalk := clampf(((hdf_bebek - ideal_p) if _idealyon else (ideal_p - hdf_bebek)).dot(-asagi) / (boy * 0.5), 0.0, 1.0)
			if kalk > 0.0 and not _hm_kur and not _o44_ideal0:
				P = P.lerp(Geometry3D.get_closest_point_to_segment(hdf_bebek, pa, pb), kalk)
				pole = pole * (1.0 - kalk)
				fd = fd.lerp(fd_b, kalk).normalized()
			if KABZA_ERIM:
				P = _kabza_erim(P, pa, pb, s, boy * KABZA_ERIM_EN)
		else:
			P = Geometry3D.get_closest_point_to_segment(hdf_bebek, pa, pb)
			if FX3E_VURDIR and node == rig.is_alet:
				var gy := rig.body.global_basis.orthonormalized()
				pole = skel_inv.basis * (gy * Vector3(VURDIR.x * (-1.0 if z["yan"] == "l" else 1.0), VURDIR.y, VURDIR.z))
			elif node.has_meta("dirsek_kutbu"):      # gövde uzayında (DrumBeat)
				pole = skel_inv.basis * (rig.body.global_basis.orthonormalized() * (node.get_meta("dirsek_kutbu") as Vector3))
	if _hm_kur:
		return [P, A, fd, r_s, olc, pole]      # G38: yalnız dinlenme tutuşu soruluyor (_hamle_yerlestir)
	return _kavra_son(z, b, P, A, fd, r_s, olc, n_ist, pole)


## G38 MIZRAK DÜRTÜŞÜ (MizrakHamle; mızrak düğümünün "hamle" metası [ağırlık, h, aşağı eğim]). Sap modelin omzunun yanından
## hedefe uzanan düz bir çizgide gidip gelir; arka el dibe yakın kavrar ve iter, ön el (kalkansız) sapa kılavuzluk eder: sap ön
## avucun içinden kayar. Dinlenmedeki dik mızraktan bu duruşa ağırlıkla geçilir: el sap boyunca dibe kayar, sap öne iner.
## Ölçüler modelin omzuna ve kol boyuna göredir (kısa kollu ile iri aynı duruşu alır).
const MizrakHamle := preload("res://scripts/npc/mizrak_hamle.gd")
var _hm := {}
var _hm_kur := false
const HAMLE_GERI := -0.42      # arka elin çizgi üstündeki yeri (kol boyunun katı; h −1 ile 1 arası)
const HAMLE_ILERI := [0.52, 0.7]      # iki elle, tek elle
const HAMLE_ON_EL := 0.8       # ön elin nöbetteki yeri: arka elden ileride (kol boyunun katı)
const HAMLE_DIP := [-0.22, 0.3]# arka elin sapta tuttuğu yer (mızrağın yereli, m): iki elle dibe yakın; tek elle dengede

func _hamle_yerlestir(skel_inv: Transform3D) -> void:
	_hm = {}
	var zr := {}
	var zl := {}
	for z: Dictionary in _zincir:
		if z["tur"] == "kol":
			if z["yan"] == "r":
				zr = z
			else:
				zl = z
	if zr.is_empty() or zl.is_empty() or not MizrakHamle.ACIK:
		return
	var el: Node3D = zr["piv"][1]
	var node := el.get_node_or_null("Spear") as Node3D
	if node == null or not node.has_meta("hamle") or not node.is_visible_in_tree():
		return
	var m: Array = node.get_meta("hamle")
	var k: float = m[0]
	if k <= 0.0 or not el.has_meta("hand"):
		return
	# Dinlenme tutuşu: bu karenin dik mızrağı ve elin yeri
	_hm_kur = true
	var d := _kavrama(zr, el, skel_inv, skel_inv * (el.global_transform * (el.get_meta("hand") as Vector3)))
	_hm_kur = false
	if d.size() < 6:
		return
	var gx := skel.global_transform
	var olc := gx.basis.get_scale().x
	var L := (float(zr["a"]) + float(zr["b"])) * olc
	var h: float = m[1]
	var a := h * 0.5 + 0.5
	var egim: float = m[2]
	var B := kisi.global_basis.orthonormalized()
	var up := B.y
	var f := B.z
	var S: Vector3 = gx * (zr["s"] as Vector3)
	var Sl: Vector3 = gx * (zl["s"] as Vector3)
	var S0: Vector3 = _grest_omuz(zr)
	var Sl0: Vector3 = _grest_omuz(zl)
	var yan := (S0 - Sl0)
	yan -= up * yan.dot(up)
	var yari := yan.length() * 0.5
	yan = B.x * signf(B.x.dot(yan) + 1e-5)
	var iki: bool = rig.arm_shield == null and rig.shield_node == null and kisi.get("_carried") == null
	# Eksen: aşağı eğim ve biraz içe (sap gövdeyi çaprazlar, ucu orta hatta); geride ucu biraz kalkık
	var e := egim - 0.08 * (1.0 - a)
	var ax := (f * cos(e) - up * sin(e) - yan * (0.2 if iki else 0.05)).normalized()
	# Çizginin nöbetteki noktası: omzun altında (eğimli dürtüşte yukarıda, düz talimde göğüs altında), mızraklı yanda
	var dikk := clampf(egim / 0.6, 0.0, 1.0)
	var orta := (S0 + Sl0) * 0.5
	var C := orta + yan * yari * (lerpf(1.35, 0.3, smoothstep(0.15, 1.0, a)) if iki else 1.45) - up * L * lerpf(0.62, 0.42, dikk) + f * L * lerpf(0.16, 0.42, dikk)
	var G := C + ax * L * lerpf(HAMLE_GERI, HAMLE_ILERI[0 if iki else 1], a)
	var v := G - S
	var en := L * 0.95
	if v.length() > en:
		G = S + v.normalized() * en
	if iki:
		# Tam uzanışta ön el de yetişsin: yetişmiyorsa sap geri gelir (kol uzamaz)
		for q in 3:
			if (G + ax * L * 0.24 - Sl).length() <= L * 0.96:
				break
			G -= ax * L * 0.04
	# Dinlenmeden geçiş: tutuş noktası sapta dibe kayar, eksen en kısa yaydan iner
	var xr := node.global_transform
	var olm := xr.basis.get_scale().y
	var ax0 := xr.basis.y.normalized()
	var P0: Vector3 = gx * (d[0] as Vector3)
	var s0 := (P0 - xr.origin).dot(ax0) / olm
	var s1: float = HAMLE_DIP[0 if iki else 1]
	var axk := ax0.slerp(ax, k).normalized() if ax0.dot(ax) > -0.999 else ax
	var Gk := P0.lerp(G, k)
	var sk := lerpf(s0, s1, k)
	node.global_transform = Transform3D(Basis(Quaternion(ax0, axk)) * xr.basis, Gk - axk * sk * olm)
	_ciz(node)
	# Ön el: omzunun önünde sapa en yakın yer; itişte arka el yaklaşır (sap avuçtan kayar), arada en az bir el eni
	var Fp := Gk + axk * L * HAMLE_ON_EL
	if iki:
		var ist := Sl + f * L * 0.52 - up * L * 0.55
		var t := clampf((ist - Gk).dot(axk), L * 0.24, L * 1.3)
		for q in 8:
			if (Gk + axk * t - Sl).length() <= L * 0.95 or t <= L * 0.24:
				break
			t = maxf(t - L * 0.07, L * 0.24)
		Fp = Gk + axk * t
	_hm = {"k": k, "h": h, "node": node, "G": Gk, "ax": axk, "F": Fp, "iki": iki, "r": float(d[3]) * olc, "L": L, "yan": yan, "up": up, "f": f,
		"pole0": d[5], "fd0": d[2]}


## Kolun omuz eklemi gövde dikken (kişinin kökünde; gövdenin dönmesi ve eğilmesi çıkmış), dünyada
func _grest_omuz(z: Dictionary) -> Vector3:
	return rig.body.get_parent_node_3d().global_transform * (rig.body.global_transform.affine_inverse() * (skel.global_transform * (z["s"] as Vector3)))


func _hamle_el(z: Dictionary, skel_inv: Transform3D, g0: Quaternion, g1: Quaternion, g2: Quaternion) -> Array:
	if z["tur"] != "kol":
		return []
	var sol: bool = z["yan"] == "l"
	if sol and not bool(_hm["iki"]):
		return []
	var b: Dictionary = z.get("kv_b", {})
	if b.is_empty():
		return []
	var k: float = _hm["k"]
	var olc := skel.global_transform.basis.get_scale().x
	var ax: Vector3 = _hm["ax"]
	var up: Vector3 = _hm["up"]
	var f: Vector3 = _hm["f"]
	var yan: Vector3 = _hm["yan"]
	var P: Vector3 = _hm["F"] if sol else _hm["G"]
	var S: Vector3 = skel.global_transform * (z["s"] as Vector3)
	z["kv_tur"] = "spear"
	# Dirsekler: arka kolunki geride ve dışta, ön kolunki aşağıda; parmaklar ön kolun doğrultusunda
	var a := clampf(float(_hm["h"]) * 0.5 + 0.5, 0.0, 1.0)
	var pole_w := (-f * lerpf(0.8, 0.3, a) + yan * 0.45 - up * lerpf(0.35, 0.9, a)) if not sol else (-up * 0.9 - yan * 0.4)
	var dirsek := S + (P - S) * 0.45 + pole_w.normalized() * float(_hm["L"]) * 0.25
	var fd := (P - dirsek).normalized()
	var r := float(_hm["r"]) / olc
	var kv := _kavra_son(z, b, skel_inv * P, (skel_inv.basis * ax).normalized(), (skel_inv.basis * fd).normalized(), r, olc, Vector3.ZERO,
		(skel_inv.basis * pole_w).normalized())
	if not sol:
		if k < 1.0:
			# Dinlenme tutuşundan: el hep sapta, yönü ve dirseği ağırlıkla döner
			var fdk := (_hm["fd0"] as Vector3).lerp((skel_inv.basis * fd).normalized(), k).normalized()
			kv = _kavra_son(z, b, skel_inv * P, (skel_inv.basis * ax).normalized(), fdk, r, olc, Vector3.ZERO,
				((_hm["pole0"] as Vector3).normalized()).lerp((skel_inv.basis * pole_w).normalized(), k))
		return kv
	if k < 1.0:
		# Ön el boştaki yerinden sapa uzanır (son çeyrekte kavrar)
		var s: Vector3 = z["s"]
		var e0 := s + g0 * (z["off1"] as Vector3)
		var H0 := e0 + g1 * (z["off2"] as Vector3)
		var u := (H0 - s).normalized()
		var pb := (e0 - s) - u * (e0 - s).dot(u)
		if k < 0.75:
			if z.get("kv_poz", "") != "rahat":
				_rahat(z)
		z.erase("kv_t")
		var kk := smoothstep(0.1, 1.0, k)
		return [H0.lerp(kv[0], kk), g2.normalized().slerp((kv[1] as Quaternion).normalized(), kk),
			(pb.normalized() if pb.length() > 0.001 else (kv[2] as Vector3)).lerp(kv[2], kk)]
	return kv


static var _idealyon := not OS.has_environment("GDERI_IDEALYON0")

## W20 FX-E onarım (20 hamal): vuran kolun dirsek kutbu verilmiyordu; _ik onu bebeğin üst kolunun omuz–bilek doğrusuna dik
## izinden alıyordu. Vuruşta üst kol o doğruya neredeyse koşut: iz ~1-3 cm, işareti nefesle değişiyor. Aynı vuruş pozunda dirsek
## kimi vuruşta omzun 25 cm önünde (ön kol dimdik aşağı), kimi vuruşta altında; arada bir karede 13,4 cm atlıyordu (oyun 20,
## IS_KOL=2). Kutup gövdeye bağlı sabit: dışa, aşağı, geri (hiçbir vuruş pozunda omuz–bilek doğrusuna koşut değil).
## GDERI_FX3E0=1 / GDERI_FX3EVURDIR0=1: eski yol
static var FX3E_VURDIR := not OS.has_environment("GDERI_FX3E0") and not OS.has_environment("GDERI_FX3EVURDIR0")
const VURDIR := Vector3(0.45, -1.0, -0.5)      # gövdenin yereli; x dışa


## W20 (#58, 26 KAVRAMAAUDIT spear is=crouch): bebek mızrağı omzunun hizasında tutunca (çömelmiş sur mızraklısı, "ideal"
## tutuşun kalk dalı) kabza noktası modelin omzunun 13-15 cm yanına düşüyordu (kol boyunun %23'ü): kol tümüyle katlanıyor,
## el omzun içine giriyor, IK o bükümde 1 cm şaşıyordu (parmak ucu > KAVRAMA_UC). Uzun sapta el sap boyunca kayabilir:
## kabza noktası omuzdan en az KABZA_ERIM_EN × (üst kol + ön kol) uzakta, sapın üstünde en yakın noktaya kayar (dirsek
## içte ≈ 50°). Ayakta ve yürürken nokta zaten uzakta (değişmez). GDERI_KABZAERIM0=1: eski yol
static var KABZA_ERIM := not OS.has_environment("GDERI_KABZAERIM0")
const KABZA_ERIM_EN := 0.42

static func _kabza_erim(P: Vector3, pa: Vector3, pb: Vector3, s: Vector3, r: float) -> Vector3:
	if (P - s).length() >= r:
		return P
	var d := pb - pa
	var l2 := d.length_squared()
	if l2 < 1e-8:
		return P
	var t0 := clampf((P - pa).dot(d) / l2, 0.0, 1.0)
	# |pa + d·t − s|² = r²
	var w := pa - s
	var bq := d.dot(w)
	var disk := bq * bq - l2 * (w.length_squared() - r * r)
	var uzak := pa if (pa - s).length() > (pb - s).length() else pb
	if disk < 0.0:
		return uzak
	var kok := sqrt(disk)
	var en := -1.0
	for t: float in [(-bq - kok) / l2, (-bq + kok) / l2]:
		if t >= 0.0 and t <= 1.0 and (en < 0.0 or absf(t - t0) < absf(en - t0)):
			en = t
	if en < 0.0:
		return uzak
	return pa + d * en


## 0.99.135 (G27 Faz 0 denetimi 1, 3 ve 4: meşale yüze giriyor, kılıç göbeğe yatıyor, mızrak öne yatık ve dibi havada).
## Bebeğin kılıcı ön kola sabit ve ucu yukarı-içe (bebekte kısa namlu omza yaslanır; modelin gerçek boy namlusu gövdeyi ve
## yüzü kesiyordu); meşale "egim" ile içe yatıyordu; mızrak ön kolla öne yatıyordu. Ön kol aşağı sarkarken (dur, yürü, koş)
## eşya gövdeye göre sabit yönde durur:
##   kılıç ve balta: ucu/ağzı öne, yataydan 26° aşağı ve 12° dışa (bileğin doğal bükümü; daha dik namlu yere değiyor, el
##   yetişmiyordu);
##   meşale: dik, 12° öne ve 14° dışa (alev başı gövdeden ve yüzden uzak);
##   mızrak: dik (4° öne), omzun 22 cm önünde ve 7 cm dışında; dururken dibi yerde, yürürken taşınır.
## Tutuş noktasının çevresinde döner (el aynı noktayı kavrar); modelin kolu o noktaya yetişmiyorsa (geniş omuz, uzun bebek
## kolu) nokta omza doğru çekilir: kol gerilmez. Ön kol kalktıkça (dövüş, nişan, başın üstünde meşale) bebeğin yönüne
## yumuşakça döner; Rig kilitliyse (LimbAnim dövüşü) hiç dönmez. Bebek düğümünün yerel dönüşümü saklanır ve her yazımda
## ondan başlanır; geri_al geri koyar.
## Fable ikinci göz (20:10): koşan yeniçerinin kılıç ucu yere yakındı → 64°; Cenevizlinin kabzası beldeki okluğa değiyordu
## → kılıç 4 cm dışa; balta başı dikken yüz hizasındaydı → kılıç gibi ağzı öne-aşağı; koşan mızrakçının kolu öne gergin, dibi yere
## yakındı → yürürken sap omza yakın (12 cm önde) ve dibi yerden en az 35 cm yukarıda.
## [öne/yukarıdan açı (°), dışa açı (°), uç yukarı mı, mızrak mı, dışa pay (m)]
const DINLEN := {"sword": [64.0, 12.0, false, false, 0.04], "spathion": [64.0, 12.0, false, false, 0.04],
	"torch": [12.0, 14.0, true, false, 0.0], "axe": [64.0, 12.0, false, false, 0.03], "spear": [4.0, 3.0, true, true, 0.0]}
const DINLEN_ERIM := 0.93
## Dururken dik mızrağın omuzdan ileri payı (m). 0,22 iken kol öne uzanıyor, nöbetçi mızrağı "uzaktan" tutuyordu (KARAR 12, 5. kör tur)
static var MIZRAK_ON := 0.22 if OS.has_environment("GDERI_MIZRAKON0") else 0.13
var _dinlenen: Array = []

## G38 GÖVDE KATILIMI (GOZ_43_1 md. 5-6: "tokmakta gövde, omuz, kalça katılmıyor"; "konuşurken omuz ve gövde katılsın"): katman 2'de
## modelin beli ve omurgası hep dinlenmedeydi, hareketi yalnız kol yapıyordu. Rig.gk (rad, gövdenin yerelinde: x öne eğilme, y
## dönme, z yana yatma) bel, alt ve üst omurgaya paylaşılır; omuz eklemleri, köprücük ve boyun onunla taşınır. Eldeki eşya ve
## hedefe giden el yerinde kalır (IK yeni omuzdan çözülür), baş baktığı yönü korur. Yay süzgeci: hedef sıçrasa da gövde sıçramaz.
## GDERI_GOVDEKAT0=1: eskisi
static var GOVDE_KAT := not OS.has_environment("GDERI_GOVDEKAT0")
const GK_KEM := ["Waist", "Spine01", "Spine02"]
const GK_PAY := [0.3, 0.65, 1.0]
const GK_EN := 0.6
var _gk := Vector3.ZERO        # süzülmüş açı
var _gk_v := Vector3.ZERO
var _gk_q := Quaternion.IDENTITY
var _gk_i := PackedInt32Array()
var _gk_ilk := -1      # gövde katılımının ilk yazıldığı kare

func _gk_uygula(hedef: Dictionary, qi: Quaternion) -> void:
	if not GOVDE_KAT:
		return
	var h: Vector3 = rig.gk
	if h == Vector3.ZERO and _gk == Vector3.ZERO:
		return
	var w := rig.gk_hiz
	var d := minf(_sdt, 0.05 * maxf(_seyrek, 1.0))      # aynı karede ikinci çağrıda 0 (_zorla)
	# Eşik sönümlü yay (tam çözüm)
	var x := _gk - h
	var c := _gk_v + x * w
	var e := exp(-w * d)
	_gk = h + (x + c * d) * e
	_gk_v = (_gk_v - c * (w * d)) * e
	if _gk_ilk < 0:
		_gk_ilk = Engine.get_process_frames()
	if _zorla and _gk_ilk == Engine.get_process_frames():
		# Pişirme (kurulduğu karede poz_aktar) tek yazımdır: yay beklenmez, gövde hedefine oturur (sonuç kare süresine bağlı kalmasın)
		_gk = h
		_gk_v = Vector3.ZERO
	if h == Vector3.ZERO and _gk.length() < 0.0015 and _gk_v.length() < 0.01:
		_gk_birak()
		return
	if _gk_i.is_empty():
		for nm: String in GK_KEM:
			_gk_i.append(skel.find_bone(nm))
	if _gk_i.has(-1):
		return
	var g := _gk.limit_length(GK_EN)
	var q_t := Quaternion.from_euler(g)
	var onceki_o := Vector3.ZERO      # önceki kemiğin yeni ve dinlenmedeki kökü, dönüşü
	var onceki_r := Vector3.ZERO
	var onceki_q := Quaternion.IDENTITY
	var par := skel.get_bone_parent(_gk_i[0])
	var par_q := Quaternion((_grest[par] as Transform3D).basis.orthonormalized())
	for k in 3:
		var R: Transform3D = _grest[_gk_i[k]]
		var q := qi * Quaternion.IDENTITY.slerp(q_t, float(GK_PAY[k])) * _qbs
		var o := R.origin if k == 0 else onceki_o + onceki_q * (R.origin - onceki_r)
		var gq := q * Quaternion(R.basis.orthonormalized())
		hedef[_gk_i[k]] = par_q.inverse() * gq
		par_q = gq
		onceki_o = o
		onceki_r = R.origin
		onceki_q = q
	_gk_q = onceki_q
	for z: Dictionary in _zincir:
		if z["tur"] == "kol":
			if not z.has("s0"):
				z["s0"] = z["s"]
				z["par_q0"] = z["par_q"]
			z["s"] = onceki_o + onceki_q * ((z["s0"] as Vector3) - onceki_r)
			z["par_q"] = onceki_q * (z["par_q0"] as Quaternion)


## Gövde dinlenmeye döndü (ya da katman 1 aldı): omuz ve köprücük başvuruları eski yerine, omurga bir kez yeniden yazılır
func _gk_birak() -> void:
	if _gk_q == Quaternion.IDENTITY and _gk == Vector3.ZERO:
		return
	_gk = Vector3.ZERO
	_gk_v = Vector3.ZERO
	_gk_q = Quaternion.IDENTITY
	_rest_yazildi = false
	for z: Dictionary in _zincir:
		if z.has("s0"):
			z["s"] = z["s0"]
			z["par_q"] = z["par_q0"]


## W19 FX-C: sur mızraklısı (spear_loop) dürtmeden dönerken mızrağı kendi yazar (meta "fxc_karis" = onun ağırlığı); dinlenme
## o kadar zayıflar. Ön kol 55-95° arasındayken yarı ağırlıklı dinlenme yatık sapın dibini yere/omzun önüne çekiyordu (eksen
## boyu kayma 1/max(eks.y, 0,2) katı): el saptan 4 karede 15 cm ayrılıyordu (stüdyo mz4 f=94-99). GDERI_FXC0=1: eski yol
static var FXC_DINLEN := not OS.has_environment("GDERI_FXC0")
## W20 FX-E (#6, 26 mızraklı taş atışı): dinlenme ağırlığı ön kolun o anki açısının saf işleviydi (55°-95° arası); throw_up
## pozu iki kolu bir iki karede başın üstüne kaldırınca ağırlık 1'den 0'a düşüyor, mızrak dinlenme dikinden ön kolun
## doğrultusuna kare başı ~50° savruluyordu (stüdyo/şerit 26 biz_mizrakci). Ağırlık zamanla sınırlı değişir (DINLEN_GECIS
## sn'de 0 ile 1 arası; açı ağırlığı, FX-C fxc_karis çarpanı ayrı ve yumuşatılmaz). GDERI_FXE0=1 / GDERI_FXEDINLEN0=1: eski yol
static var FXE_DINLEN := not OS.has_environment("GDERI_FXE0") and not OS.has_environment("GDERI_FXEDINLEN0")
const DINLEN_GECIS := 0.4

func _dinlen_yumusat(node: Node3D, w: float) -> float:
	var sn := GameState.play_time      # oyun saati: duraklatmada akmaz (eşya elden ele geçer, kişinin kendi sayacı olmaz)
	if not node.has_meta("gd_dn_w"):
		node.set_meta("gd_dn_w", w)
		node.set_meta("gd_dn_sn", sn)
		return w
	var dt := clampf(sn - float(node.get_meta("gd_dn_sn")), 0.0, 0.5)
	node.set_meta("gd_dn_sn", sn)
	var ws := move_toward(float(node.get_meta("gd_dn_w")), w, dt / DINLEN_GECIS)
	node.set_meta("gd_dn_w", ws)
	return ws

static var _mzkos0 := OS.has_environment("GDERI_MZKOS0")

func _dinlen(z: Dictionary, tur: String, node: Node3D, el: Node3D, t: Dictionary) -> void:
	if not DINLEN.has(tur) or _o44_dinlen0:
		return
	var govde := rig.body.global_basis.orthonormalized()
	var asagi := -govde.y
	var on_kol := (el.global_basis * Vector3.DOWN).normalized()
	var aci := acos(clampf(on_kol.dot(asagi), -1.0, 1.0))
	# Dolu kola dokunmayan tepkide (Rig.dik_kilit) kilit sayılmaz: meşale selamda, gülmede ön kolla 60°'ye yatıyordu
	var w := 0.0 if rig.lock > rig.dik_kilit else 1.0 - smoothstep(deg_to_rad(55.0), deg_to_rad(95.0), aci)
	# ASCI 44 (26: hücumda uçlar yere bakıyordu): koşu adımının bir yarısında (run_a) ve sıçrayışta ön kol 100°'yi geçer, ağırlık 0'a
	# düşer, sap ön kolun ardına, yere dönerdi. Koşan mızraklı sapı hep omzunun önünde, gövdesiyle birlikte öne yatık taşır
	var kos_mz := tur == "spear" and rig.lock <= rig.dik_kilit and (rig.activity in KOSU_POZ or rig.activity == "leap" or (rig.yuruyor and rig.activity == ""))
	if (kos_mz or (tur == "spear" and rig.activity == "crouch" and rig.lock <= rig.dik_kilit)) and not _mzkos0:      # siperde çömelen de dik tutar
		w = 1.0
	# W20 FX-E: yumuşatılan ağırlık yalnız dönüşte; kaydırma (sap dibini yere/omza çekme) ham ağırlığı aşmaz. Kaydırma
	# dinlenme yönündeki sapa göre kurulmuş (eksen boyu 1/max(eks.y, 0,2)); kol başın üstündeyken yumuşak ağırlıkla
	# uygulanınca sap 90 cm/kare kayıyor, el saptan 77 cm ayrılıyordu (tests/_fxe/mizrak_atis f=13-19)
	var w_kay := w
	if FXE_DINLEN:
		w = _dinlen_yumusat(node, w)
		w_kay = minf(w, w_kay)
	if _hm_kur:
		w = 1.0      # G38: dürtüşe geçişin başlangıcı hep dik mızrak (bebeğin ön kolu o arada kalkıyor)
		w_kay = 1.0
	if FXC_DINLEN and node.has_meta("fxc_karis"):
		var fk := 1.0 - clampf(float(node.get_meta("fxc_karis")), 0.0, 1.0)
		w *= fk
		w_kay *= fk
	if w <= 0.001:
		if node.has_meta("gd_dinlen"):
			node.remove_meta("gd_dinlen")
		return
	if not node.has_meta("gd_dinlen"):
		_dinlenen.append(node)
	node.set_meta("gd_dinlen", node.transform)
	var d: Array = DINLEN[tur]
	var mizrak := bool(d[3])
	var ileri := govde.z
	var dis := govde.x * signf(govde.x.dot(el.global_position - rig.body.global_position) + 1e-4)
	var a := deg_to_rad(float(d[0]))
	var b := deg_to_rad(float(d[1]))
	if node.has_meta("tam_dik"):      # törende nöbetçi: mızrak tam dik
		a = 0.0
		b = 0.0
	var dik := (Vector3.UP if tur == "torch" else -asagi) if bool(d[2]) else asagi      # meşale eğilen gövdeyle yatmaz
	var hedef := (dik * cos(a) + ileri * sin(a)).normalized()
	hedef = (hedef * cos(b) + dis * sin(b)).normalized()
	var ek: Vector3 = t["eksen"]
	var simdi := (node.global_basis * ek).normalized()
	if simdi.dot(hedef) < -0.999:
		return
	var q := Quaternion.IDENTITY.slerp(Quaternion(simdi, hedef), w)
	var o: Vector3 = t.get("o", Vector3.ZERO)
	var pg := node.global_transform * (o + ek * (float(t["a"]) + float(t["b"])) * 0.5)
	var bq := Basis(q)
	node.global_transform = Transform3D(bq * node.global_basis, pg + bq * (node.global_position - pg))
	_ciz(node)
	var omuz: Vector3 = skel.global_transform * (z["s"] as Vector3)
	var kayma := Vector3.ZERO
	if mizrak:
		# Sap omzun önünden ve biraz dışından dik iner; dururken dibi yerde (yürürken/koşarken taşınır, yere sürtmez)
		var eks := (node.global_basis * ek).normalized()
		var alt := INF
		for c in node.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			if mi.mesh == null or not mi.is_visible_in_tree():
				continue
			# Kutunun sap boyunca en alttaki köşesi (sekiz köşe tek tek dönüştürülmez)
			var gt := mi.global_transform
			alt = minf(alt, ((gt * mi.get_aabb().get_support(-(eks * gt.basis))) - node.global_position).dot(eks))
		if alt == INF:
			return
		var dip := node.global_position + eks * alt
		var yer_y := kisi.global_position.y
		var dur_w := 0.0 if rig.yuruyor or (kos_mz and not _mzkos0) else 1.0
		var onceki := float(z.get("dn_yer", dur_w))
		var ms := Time.get_ticks_msec()
		var dt := clampf((ms - int(z.get("dn_ms", ms))) / 1000.0, 0.0, 0.5)
		z["dn_ms"] = ms
		var yer_w := move_toward(onceki, dur_w, dt * 3.0)
		z["dn_yer"] = yer_w
		var hedef_dip := omuz + ileri * lerpf(0.12, MIZRAK_ON, yer_w) + dis * 0.07
		hedef_dip.y = dip.y
		var yatay := hedef_dip - dip
		yatay -= eks * yatay.dot(eks)
		kayma = yatay
		# Dururken dibi yerde; yürürken/koşarken en az 35 cm yukarıda (bebeğin yüksekliği daha yukarıdaysa o)
		var hedef_y := lerpf(maxf(dip.y, yer_y + 0.35), yer_y, yer_w)
		kayma += eks * ((hedef_y - dip.y) / maxf(eks.y, 0.2))
	else:
		# Modelin kolu tutuş noktasına yetişmiyorsa nokta omza doğru çekilir (kol en çok %18 uzuyor, gergin görünüyordu)
		var erim := (float(z["a"]) + float(z["b"])) * skel.global_transform.basis.get_scale().x * DINLEN_ERIM
		var v := pg - omuz
		if v.length() > erim:
			kayma = omuz + v.normalized() * erim - pg
		kayma += dis * float(d[4])
	node.global_position += kayma * w_kay


## G27 Faz C ÇİMDİK: ince yaprak (mektup, form, tezkire; en ince yanı < 1,2 cm, en uzunu < 40 cm) avuçta değil, başparmak
## ile işaretin uçları arasında, bebeğin avucuna en yakın kenarından (kenardan 1,2 cm içeride). Eşya pivotta (KARAR 1).
## Kutu eşyanın kendi uzayında (dönen/eğik eşyada da yaprağın düzlemi bilinir); düğüm başına önbellekli.
func _cimdik_mi(node: Node3D) -> bool:
	var k := _yaprak(node)
	return k.size.x > 0.0

func _yaprak(node: Node3D) -> AABB:
	if node.has_meta("_gd_yaprak"):
		return node.get_meta("_gd_yaprak")
	var kutu := EsyaModel.yaprak(node)      # G38: modelli yaprakta düz levha
	var ilk := kutu.size == Vector3.ZERO
	var inv := node.global_transform.affine_inverse()
	for c in (node.find_children("*", "MeshInstance3D", true, false) if ilk else []):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		var a := mi.get_aabb()
		for i in 8:
			var q: Vector3 = inv * (mi.global_transform * a.get_endpoint(i))
			kutu = AABB(q, Vector3.ZERO) if ilk else kutu.expand(q)
			ilk = false
	var sc := node.global_transform.basis.get_scale()
	var boy := kutu.size * sc
	var ince := boy[boy.min_axis_index()]
	var uzun := boy[boy.max_axis_index()]
	# Kalınlık sınırı 1,6 cm: mühürlü mektup (yaprak 6 mm + mühür) 1,2 cm'yi aşıp yumrukla alttan tutuluyordu, mühür
	# parmakların arasında kalıyordu (0.99.143 Fable)
	if ilk or ince > 0.016 or uzun > 0.4 or boy[3 - boy.min_axis_index() - boy.max_axis_index()] < 0.05:
		kutu = AABB()
	node.set_meta("_gd_yaprak", kutu)
	return kutu


## ---------------------------------------------------------------------------------------------------------------------
## 0.99.144 GÖSTERİLEN YAPRAK (sahibinin karesi, 9 Aralık: Nihat formu gösterirken sağ kolu sıkılmış bez gibi burulmuş).
## Rig.hold_item ile gösterilen ince yaprak (form, mektup, kâğıt; okunmayan, dönmeyen) kart gibi tutulur: alttan (telefon
## gösterir gibi); başparmak ön yüzde (karşıdakine dönük, alt kenardan GOSTER_ALT içeride), işaret ile orta arkada yukarı
## (GOSTER_KOSE), yüzük ve serçe kıvrık (Kavrama.kart_poz); ön kol aşağıdan gelir; yaprak göğüs hizasında, önde,
## karşıdakine dönük (üstü biraz geriye yatık).
## El hedefi dirsekten kurulur, bebeğin kol açısından değil (bebeğin "göster" pozunda ön kol bileğe göre 150–180° dönüyordu):
## dirsek omzun altında öne, ön kol elin dinlenme doğrultusundan GOSTER_BILEK kadar avuç yanına (bilek bükümü sınırlı), el
## yaprağın çerçevesinde kart_poz'un dönmesinde; yaprak elin yerinden.
## Yaprak elin gerçek pozundan yerleşir: el nereye vardıysa kâğıt orada, iki parmak ucunun arasında; model güncellenmeyen
## karelerde de (seyreltme, başka dal) ele yapışık kalır (12: konuşma el hareketinde kâğıt elden kopup havada kalıyordu).
## 0.99.144 (inceleme5, iki ajan): kâğıt göbek/kuşak hizasındaydı, yüzü 37° yere bakıyordu (oyuncunun gözünden yassı şerit),
## el önden kâğıdın ardında kayboluyordu, iç oğlanında dirsek yana açıktı.
## 0.99.144 inceleme7: el alt dış köşede havada pençe, yalnız işaretin ucu kâğıda değiyordu; başparmak önden görünmüyor,
## ön kol kâğıdın ardında kalıyordu (yaprağın ortası omuzdan 19–22 cm dışta, yüzü 18° yere bakıyordu, ön kol önden bakışa
## 17°: yen "kara top"); Nihat'ta bilek 39° bükük (benzetim)
## Yaprağın yüzü kolun yanına bu kadar dönük (rad). Yan kenardan tutuşta 0,3'te ön kol önden bakışa paralel kalıyordu (0,5);
## alttan tutuşta 0,5 yaprağı gövdenin yanına taşıyordu
const GOSTER_DONUK := 0.3
## Alıcı biliniyorsa (kişinin "goster_alici" metası: otağda formu Sultan'a götüren iç oğlanı, 12'de formu gösteren Nihat)
## yazılı yüz GOSTER_DONUK yerine alıcıya döner, gövdenin önünden GOSTER_ALICI_EN…GOSTER_ALICI_COK (rad, kolun yanına +)
## aralığında. inceleme15 (10a_icoglani_goster_3yan: "Sultan'a değil kameraya yarı dönük"): sabit 0,3 rad yüzü gövdenin
## önünden 17° yana çeviriyordu (GOSOLC yuz_ileri -17; önde 22° yandaki alıcıya 42°). Gövdenin öbür yanındaki alıcıya
## (eksi) dönülmez: -0,35'te yaprağın iç kenarı geriye döner, yaprak göğsün içinde kayboluyordu (goster_kare alici=1.2,3;
## otağda iç oğlanı formu alırken Sultan bu yanda kalabilir). En az GOSTER_ALICI_EN: alıcı tam öndeyken (otağda iç oğlanı
## Sultan'ın karşısında) yüz 0'da yandan karede (YakinKare yan) yaprak yumruktan dikilen ince bir şerit gibiydi (w17 sınama:
## "form yumruğa saplanmış"); 0,15'te yazılı yüz alıcıdan 8–9° döner (GOSOLC yuz_alici 8; önce 41–43), yandan yüzü seçilir
const GOSTER_ALICI_EN := 0.15
const GOSTER_ALICI_COK := 0.6
## Yaprağın üst yönü yukarı − karşıya × YATIK: üstü tutana doğru 7° geriye yatık (−0,32'de karşıdakine yatık, yüzü 18° yere
## bakıyordu)
const GOSTER_YATIK := 0.12
## Dirsek omzun altından öne bu kadar (derece); dışa en çok GOSTER_DIRSEK_DIS (derece), yaprağın ortası başın altına (gövdenin
## orta hattı) gelecek kadar. Eski kutup (dışa 0,35) dirseği omuzdan 8 cm dışa açıyordu (kabarık yenli iç oğlanında "tavuk
## kanadı")
const GOSTER_DIRSEK := 45.0
const GOSTER_DIRSEK_DIS := 8.0
## Yandan tutuşta dirsek omzun altından öne bu kadar (derece). inceleme12 (iki ajan, 12 ve 10a gösterme 5–6/10: "kol düz kalın
## boru, dirsek bükülmüyor", "parmaklar yazının üstünde"): 45°'de el göbek hizasında, ön kol öne uzanıyordu; 20°'de dirsek
## gövdenin yanında, ön kol öne-yukarı (yandan dirsek ~90° bükük), yaprak göğüs hizasında
const GOSTER_DIRSEK_YAN := 20.0
## Ön kol elin dinlenme doğrultusundan avuç yanına bu kadar (derece): el ön kolun doğrultusunda, bilek geride. Alttan
## tutuşta 30°'de bilek yaprağın alt kenarına yakın kalıyor, kalın yen (Nihat) kâğıdın alt iç köşesinden öne çıkıyordu
const GOSTER_BILEK := 40.0
## Başparmağın ucu yaprağın alt kenarından ve dış kenarından içeride (m; dar ya da kısa yaprakta kenarın payıyla sınırlı:
## alttan %30, yandan %45). Alttan tutuşta başparmak alt kenarın ortasına yakın; parmaklar arkada yaprağın içinde kalır
const GOSTER_ALT := 0.04
const GOSTER_YAN := 0.11
## Koltuk altında eşya varsa (Person.tuck, sol koltuk; bugün yalnız Edirne'de Mehmed'in kitabı) yaprağın iç kenarı ondan
## bu kadar uzak (m; eski 0,16 çimdikten ölçülüyordu, çimdikten iç kenara 0,13 m)
const GOSTER_KOLTUK_AYIR := 0.03
## Üst kenar en çok omuz ekleminden başın köküne (Head) yolun bu payı kadar yukarıda: çenenin altı (çocuk, kısa boyun,
## uzun yaprak yüzü örtmesin)
const GOSTER_UST := 0.4
## Tepsi, tabak gibi taşınan eşya yaprak değildir (3: Hikmet'in çay tepsisi çimdikle tutuluyordu): yaprakta en uzun kenar
## sınırı ve yaprağın bütün ağları yaprağın doğrudan çocuğu (bardak gibi iç içe düğümü olan eşya taşınır, gösterilmez)
const GOSTER_EN_UZUN := 0.35
## Parmakların yaprağın düzlemindeki yönü (derece): içe (0, gövdenin ortasına) → yukarı (90). inceleme9: içe (0) tutuşta
## başparmak önde, avuç karşıya dönüktü; bilek 68° burulup dirsek yana açılıyor, el önden kâğıdın yanında yassı koyu kürek
## gibi görünüyordu (Nihat 4, iç oğlanı 3). Yukarıya yakın: el kâğıdın altından tutar, ön kol aşağıdan gelir (bilek −25°)
const GOSTER_KOSE := 82.0
## 0.99.144 inceleme11 (iki ajan, 12 ve 10a gösterme kareleri 4–6/10: "kâğıt avuçta / parmak uçlarında dengede, başparmak
## kıstırması yok"): alttan tutuşta başparmak alt kenardan yalnız 1 cm içerideydi (el derisi orta düzlemi hemen altında
## kesiyor), el kâğıdın altında, avucu karşıya dönük duruyordu. Gösterilen yaprak dış yan kenarından tutulur: parmaklar
## ön yüzde (karşıdakine dönük; işaret ile orta yüzde, yüzük ve serçe kenarı sarar), başparmak arkada; parmaklar içe ve
## GOSTER_KOSE_YAN kadar yukarı, avuç tutana dönük (okuma kart tutuşunun eli: _oku_kart). Başparmağın izi dış kenarda, alt
## kenardan GOSTER_YAN_ALT × boy yukarıda (0,45'te parmaklar yazılı yüzün ortasını örtüyordu; 0,25'te orta, yüzük ve serçe
## alt kenarın 2,0 / 4,6 / 7,0 cm altında havadaydı: inceleme15). Kavrama.GOSTER_ACI ile birlikte tarandı (goster_kare GOSOLC,
## Nihat / iç oğlanı): 0,30–0,35 × 60–70°'de serçe ucu alt kenarın 0,5–0,7 cm altında, iç oğlanının ortası kenarda kalıyordu;
## 0,40 × 70°'de orta, yüzük, serçe uçları alt kenarın 1,4–2,2 / 2,4–2,8 / 0,8–1,0 cm üstünde, işaret yazının altındaki boş
## kısımda. Alt köşe serçe/yüzük kökünün 1,2–1,6 cm yanında kalır (önce yaprak elin 12 cm altına uzanıyordu); kenardan
## içerilik ve kayma elin derisinden (_kart_kenar). Ön kol elin
## doğrultusundan GOSTER_BILEK_YAN kadar elin sırtına (bilek avuca bükük; ön kol aşağıdan-dıştan gelir). Okunan küçük
## kartta alttan tutuş kalır
const GOSTER_YANDAN := true
const GOSTER_KOSE_YAN := 5.0
const GOSTER_YAN_ALT := 0.40
## Yan tutuşta yaprak başparmağın izi yükseldiğince (GOSTER_YAN_ALT 0,25 → 0,40: GOSTER_YAN_KALDIR_ORAN × boy) ve parmak
## yönü 75'ten 70°'ye dönünce (el döner, yaprak ~4 cm iner: GOSTER_YAN_KALDIR) kaldırılır: el yaprakta yukarı kayar, yaprak
## göğüs hizasında kalır (GOSOLC kagit_orta Nihat 1,30–1,32, iç oğlanı 1,29–1,30, önceki gibi; kaldırmadan 1,16–1,25:
## iç oğlanının formu zaten "alçak" bulunmuştu)
const GOSTER_YAN_KALDIR_ORAN := 0.15
const GOSTER_YAN_KALDIR := 0.04
const GOSTER_BILEK_YAN := -30.0


## Okunan küçük kart da dış yan kenarından (OKU_YANDAN): başparmak okunan yüzde, işaret ile orta arkada içe, yüzük ve serçe
## kıvrık; avuç kartın ortasına dönük. inceleme12 (iki ajan, 3 Hikmet 5–6/10): alttan tutuşta kart parmak uçlarında
## dengedeydi (uçlar üst kenardan 3 cm taşıyor, başparmak kartın dışında), parmaklar pençe gibi, bilek geriye sert kırık.
## Başparmağın izi dış kenarın ortasında (OKU_YAN_ALT × boy)
const OKU_YANDAN := true
const OKU_YAN_ALT := 0.5


## Gösterilen yaprak dış yan kenarından mı tutuluyor (GOSTER_YANDAN; okunan kartta OKU_YANDAN)
func _goster_yan_tutus() -> bool:
	if _o44_goster_alt:
		return false
	return OKU_YANDAN if rig._held_read else GOSTER_YANDAN


## Yan tutuşta başparmağın izinin alt kenardan yüksekliği (yaprağın boyuna oranı)
func _yan_alt() -> float:
	return OKU_YAN_ALT if rig._held_read else GOSTER_YAN_ALT


## Gösterilen yaprağın kart_poz kipi: yandan gösterilende "goster" (Kavrama.GOSTER_PARMAK), okunan küçük kartta ve alttan
## tutuşta "" (KART_PARMAK; Hikmet'in kartviziti değişmez)
func _goster_kip() -> String:
	return "goster" if _goster_yan_tutus() and not rig._held_read else ""


## Yan tutuşta elin çerçevesinde (kart_poz uzayı) yaprağın içe ve yukarı yönleri: [Mh, Uh]; s_k (_goster_tutus) yaprağın
## yukarısının kn × km'ye göre işareti
static func _goster_eksen_el(kp: Dictionary, th: float, s_k: float) -> Array:
	var kn: Vector3 = kp["n"]
	var km: Vector3 = kp["m"]
	var kpw := kn.cross(km)
	return [(km * cos(th) - kpw * (s_k * sin(th))).normalized(), (km * sin(th) + kpw * (s_k * cos(th))).normalized()]

## Yaprağın üstünde duran küçük parça (10a imza nüshasının dolma kalemi; "yaprak_ustu" metası): yaprağı tepsi saydırmaz.
## Kalem kendi modelini alınca form yumrukla tutuluyordu (kör tur a1/a2: "kâğıt yumruğun içinden geçiyor"). GDERI_YAPRAKUST0=1: eskisi
static var YAPRAK_UST := not OS.has_environment("GDERI_YAPRAKUST0")

static func _yaprak_ustu(c: Node, m: Node) -> bool:
	while c != null and c != m:
		if c.has_meta("yaprak_ustu"):
			return true
		c = c.get_parent()
	return false


func _goster_yaprak(z: Dictionary) -> Node3D:
	if z["yan"] != "r" or _o44_burulma0 or (z.get("kv_b", {}) as Dictionary).is_empty():
		return null
	var hn := rig._held
	if hn == null or not is_instance_valid(hn) or hn.get_child_count() == 0 or not hn.is_visible_in_tree():
		return null
	# Okunan eşyadan yalnız tek elle okunan küçük kart (_kart_oku_hedef)
	if rig._held_read and not _kucuk_okunan():
		return null
	if rig._held_tw != null and rig._held_tw.is_valid():
		return null
	var m := hn.get_child(0) as Node3D
	if m == null:
		return null
	if m.has_meta("_gd_goster_yok"):
		return null
	var k := _yaprak(m)
	if k.size == Vector3.ZERO:
		return null
	var boy := k.size * m.global_basis.get_scale()
	var tepsi := boy[boy.max_axis_index()] > GOSTER_EN_UZUN
	if not tepsi:
		var gm := m.get_node_or_null("GModel")      # G38: eşyanın kendi modeli iç içe düğüm sayılmaz
		for c in m.find_children("*", "Node3D", true, false):
			if gm != null and (c == gm or gm.is_ancestor_of(c)):
				continue
			if YAPRAK_UST and _yaprak_ustu(c, m):
				continue
			if not c is MeshInstance3D or c.get_parent() != m:
				tepsi = true
				break
	if tepsi:
		m.set_meta("_gd_goster_yok", true)
		return null
	# Bu elde kart tutuşu kurulamıyorsa (başparmak yaprağın düzlemini aşamıyor) eşya sıradan tutulur
	Kavrama.parmak_olc(skel, z["kv_b"])
	if Kavrama.kart_poz(z["kv_b"], skel.global_transform.basis.get_scale().x, float(_goster_olcu(m)[4]), false, 0.0,
			_goster_kip()).is_empty():
		return null
	return m


## Sağ kolun hedefi: [bilek (iskelet uzayı), elin küresel dönmesi, dirsek kutbu]
func _goster_tutus(z: Dictionary, skel_inv: Transform3D) -> Array:
	var m := _goster_yaprak(z)
	var b: Dictionary = z["kv_b"]
	var gx := skel.global_transform
	var olc := gx.basis.get_scale().x
	var io := 1.0 / maxf(olc, 0.0001)
	var s: Vector3 = z["s"]
	var a: float = z["a"]
	var gb := rig.body.global_basis.orthonormalized()
	var asagi := (skel_inv.basis * Vector3.DOWN).normalized()
	var ileri := skel_inv.basis * gb.z
	ileri = (ileri - asagi * ileri.dot(asagi)).normalized()
	var dis := _goster_dis(z, skel_inv, asagi, ileri)
	# Yaprağın çerçevesi: N ön yüzün normali (karşıdakine, GOSTER_DONUK kadar kolun yanına), U üst yönü, M düzlemde dış
	# kenardan gövdenin ortasına doğru. Okunan küçük kartta N göze, kartın ortası _kart_oku_hedef'te
	var oku := rig._held_read
	var T := Vector3.ZERO
	var U: Vector3
	var N: Vector3
	if oku:
		var kh := _kart_oku_hedef(asagi, ileri, dis)
		T = kh[0]
		N = kh[1]
		U = (-asagi - N * (-asagi).dot(N)).normalized()
	else:
		var don := _goster_donuk(skel_inv, s, asagi, ileri, dis)
		var yon := (ileri * cos(don) + dis * sin(don)).normalized()
		U = (-asagi - yon * GOSTER_YATIK).normalized()
		N = (yon - U * yon.dot(U)).normalized()
	var M := -dis
	M = (M - N * M.dot(N) - U * M.dot(U)).normalized()
	var ol := _goster_olcu(m)
	var kip := _goster_kip()
	var kp := Kavrama.kart_poz(b, olc, float(ol[4]), false, 0.0, kip)
	var tur := "kart_goster" if kip == "goster" else "kart"
	if z.get("kv_poz", "") != tur or absf(float(z.get("kv_rs", -1.0)) - float(ol[4])) > 0.0001:
		Kavrama.parmak_yaz(skel, b, tur, float(ol[4]), olc)
		z["kv_poz"] = tur
		z["kv_rs"] = float(ol[4])
	# El yaprağın çerçevesinde: kart_poz'un normali başparmağın yanına (alttan tutuşta ön yüz N, yan tutuşta arka −N),
	# parmakların yönü KM (kenardan içe M, th kadar yukarı U)
	var yandan := _goster_yan_tutus()
	var kn: Vector3 = kp["n"]
	var km: Vector3 = kp["m"]
	var th := deg_to_rad(GOSTER_KOSE_YAN if yandan else GOSTER_KOSE)
	# Okunan kartta başparmak okunan yüzde (N göze): parmaklar arkada, yazıyı örtmez
	var Nt := -N if yandan and not oku else N
	var KM := (M * cos(th) + U * sin(th)).normalized()
	var R := (Basis(Nt, KM, Nt.cross(KM)) * Basis(kn, km, kn.cross(km)).inverse()).orthonormalized()
	# Alttan tutuşun çerçevesi (_goster_alt_olc, _goster_yan, _goster_ele) s_k = −1'e göre yazılı: okunan kartta (yaprağın
	# yüzü göze, el aynı) gerçek işaret +1 ama kartın yeri o çerçeveyle doğrulandı (Hikmet, KESISIM 0,2 cm); +1'de kart elden
	# ayrılıyordu
	var s_k := signf(Nt.cross(KM).dot(U) + 1e-6) if yandan else -1.0
	z["gy_s"] = s_k
	var hg: Transform3D = b["hg"]
	var nokta: Vector3 = kp["nokta"]
	var yan_ic := 0.0
	if yandan:
		# Başparmağın izi dış kenarda, alttan GOSTER_YAN_ALT × boy; içerilik ve kayma elin derisinden
		ol[2] = float(ol[0]) * _yan_alt()
		var eh := _goster_eksen_el(kp, th, s_k)
		var kk := _kart_kenar(b, kp, olc, float(ol[4]), float(ol[2]), float(ol[0]) - float(ol[2]), eh[0], eh[1])
		z["gy_kk"] = kk
		yan_ic = kk.x
		nokta += kn * (kk.y * io)
	else:
		# Alt kenar elin derisinden (el kart pozunda: parmaklar yazıldıktan sonra)
		ol[2] = _goster_alt(z, kp, ol).x
		yan_ic = _goster_yan(b, kp, ol)
	# Ön kol: elin dinlenmedeki ön kol doğrultusu GOSTER_BILEK kadar avuç yanına (el ön kolun doğrultusunda kalır; yan
	# tutuşta GOSTER_BILEK_YAN, elin sırtına)
	var fa := ((_grest[z["kem"][2]] as Transform3D).origin - (_grest[z["kem"][1]] as Transform3D).origin).normalized()
	var n0: Vector3 = b["n0"]
	var fp := (n0 - fa * n0.dot(fa)).normalized()
	var bilek := deg_to_rad(GOSTER_BILEK_YAN if yandan else GOSTER_BILEK)
	var on_kol := R * (fa * cos(bilek) + fp * sin(bilek)) * float(z["b"])
	# Dirsekten yaprağın ortasına: ön kol, elden başparmağın izine, oradan ortaya (alttan ol[2], dış kenardan yan_ic içeride)
	var ofs := on_kol + R * (nokta - hg.origin) + U * ((float(ol[0]) * 0.5 - float(ol[2])) * io) \
		+ M * ((float(ol[1]) * 0.5 - yan_ic) * io)
	# Dirsek omzun altında öne GOSTER_DIRSEK (yandan GOSTER_DIRSEK_YAN); yaprağın ortası başın altına gelecek kadar dışa (en çok GOSTER_DIRSEK_DIS)
	var lam := 0.0
	if _bas_i >= 0:
		var hl := (_grest[_bas_i] as Transform3D).origin.dot(dis) - (s + ofs).dot(dis)
		lam = clampf(asin(clampf(hl / maxf(a, 0.0001), -1.0, 1.0)), 0.0, deg_to_rad(GOSTER_DIRSEK_DIS))
	var kap := deg_to_rad(GOSTER_DIRSEK_YAN if yandan else GOSTER_DIRSEK)
	var E := s + ((asagi * cos(kap) + ileri * sin(kap)) * cos(lam) + dis * sin(lam)) * a
	var H := E + on_kol
	var C := E + ofs
	var pole := (E - s).normalized()
	if oku:
		# Okunan kart: el, kartın ortası hedefte olacak yerde; dirsek IK'dan (aşağıda, gövdenin yanında, biraz geride). Ön kol
		# kartın altından gelir, bilek geriye bükülür (avuç okuyana); sabit ön kol doğrultusuyla kol hedefe yetişmiyor, kart
		# ağzın önüne çıkıyordu (göze 25 cm)
		C = T
		H = T - (ofs - on_kol)
		pole = (asagi + dis * 0.3 - ileri * 0.2).normalized()
	if yandan and not oku:
		# Yaprak göğüs hizasında kalır (GOSTER_YAN_KALDIR)
		var kaldir := U * ((float(ol[0]) * GOSTER_YAN_KALDIR_ORAN + GOSTER_YAN_KALDIR) * io)
		H += kaldir
		C += kaldir
	var kt := _koltuk_esya()
	if kt != null:
		# Koltuk altındaki eşyanın yana yarı genişliği + pay: yaprağın iç kenarı onun dışında (önceden dosyanın içinden geçiyordu)
		var kk := _esya_kutu(kt)
		var kc: Vector3 = skel_inv * (kt.global_transform * (kk[0] as Vector3))
		var ks: Vector3 = kk[1]
		var kb := kt.global_basis
		var yari := 0.0
		for i in 3:
			yari += absf((skel_inv.basis * (kb[i] * ks[i])).dot(dis)) * 0.5
		var dd := (C - kc).dot(dis) - float(ol[1]) * 0.5 * io * absf(M.dot(dis))
		var ayir := yari + GOSTER_KOLTUK_AYIR * io
		if dd < ayir:
			C += dis * (ayir - dd)
			H += dis * (ayir - dd)
	# W19 adım 16: elden ele vermede (Person.receive_from/_uzat) tutan el, tutuş bozulmadan buluşma noktasına uzatılır (kol
	# erimi içinde). Uzanma dalı (_uzan_w) tutuşu kapatıp eli bebeğin bileğine döndürüyordu: kâğıt tek karede 76° (stüdyo v1)
	var dw = kisi.get("_devir_w")
	if dw != null and float(dw) > 0.0 and not oku:
		var ek := (skel_inv * (kisi.get("_devir_hedef") as Vector3) - H) * float(dw)
		var erim := (a + float(z["b"])) * 0.97
		var Hy := H + ek
		if (Hy - s).length() > erim:
			ek += s + (Hy - s).normalized() * erim - Hy
		H += ek
		C += ek
	# Üst kenar çenenin altında (_goster_ust_sinir)
	var tas := (C + U * (float(ol[0]) * 0.5 * io)).dot(-asagi) - _goster_ust_sinir(z, asagi)
	if tas > 0.0:
		# W19 adım 16: devirde veren eşyayı yüksekteki alana (kürsüdeki Fatih) kaldırır: çene sınırı uzatma ağırlığıyla söner.
		# Sınır sürerken iç oğlanının eli göğüste kalıyor, eller 0,22 m aralı buluşuyordu (stüdyo vy3r)
		var serbest := clampf(float(dw), 0.0, 1.0) if dw != null and not oku else 0.0
		H += asagi * tas * (1.0 - serbest)
	var q := (Quaternion(R) * (b["hq0"] as Quaternion)).normalized()
	z["kv_tur"] = "cimdik"
	z["gy_t"] = Engine.get_process_frames()
	if GameState.autotest and m != null:
		var k := _yaprak(m)
		var ni := k.get_shortest_axis_index()
		# kavrama_olc iki ucun ortasını ölçer: hedef pozda işaret ile başparmağın uçlarının ortasının orta düzlemdeki izi
		# Orta düzlem kemiklerin kart pozundan (kp nokta; _oku_kart gibi): elin derisinden kayma (yan tutuşta kk.y) uçların
		# kemik ölçüsüne girmez
		var orta := ((kp["uc_i"] as Vector3) + (kp["uc_t"] as Vector3)) * 0.5
		orta -= kn * (orta - (kp["nokta"] as Vector3)).dot(kn)
		z["kv_P"] = gx * (H + R * (orta - hg.origin))
		z["kv_A"] = (gx.basis * N).normalized()
		z["kv_r"] = k.size[ni] * m.global_basis.get_scale()[ni] * 0.5
		z["kv_t"] = Engine.get_process_frames()
		z["kv_gx"] = gx
		z["kv_q"] = q
		z["kv_H"] = H
	# Dirsek kutbu dirseğin kendi yönü (aşağıda, gövdenin yanında; "tavuk kanadı" yok)
	return [H, q, pole]


## Gösterilen yaprağın yazılı yüzünün gövdenin önünden kolun yanına (dis) dönüşü (rad): alıcı ("goster_alici" metası)
## biliniyorsa ona yatay yön (GOSTER_ALICI_EN…COK'ta), yoksa GOSTER_DONUK. s: omuz (iskelet uzayı)
func _goster_donuk(skel_inv: Transform3D, s: Vector3, asagi: Vector3, ileri: Vector3, dis: Vector3) -> float:
	var al = kisi.get_meta("goster_alici") if kisi.has_meta("goster_alici") else null
	if not is_instance_valid(al) or not (al is Node3D) or not (al as Node3D).is_inside_tree():
		return GOSTER_DONUK
	var to := skel_inv * (al as Node3D).global_position - s
	to -= asagi * to.dot(asagi)
	if to.length() < 0.0001:
		return GOSTER_DONUK
	return clampf(atan2(to.dot(dis), to.dot(ileri)), GOSTER_ALICI_EN, GOSTER_ALICI_COK)


## Gösterilen yaprağın ölçüsü (m): [dikey kenar (uzun), yatay kenar, başparmak ucunun alt kenardan içeriliği, dış kenardan
## içeriliği, kalınlık]; dar ya da kısa yaprakta içerilik kenarın payıyla sınırlı. Okunan kart yatık durur (uzun kenarı
## yatay; yazısı okunur)
func _goster_olcu(m: Node3D) -> Array:
	var k := _yaprak(m) if m != null else AABB()
	var ex := _goster_eksen(k)
	if ex.is_empty():
		return [0.29, 0.21, GOSTER_ALT, GOSTER_YAN, 0.004]
	var sc := m.global_basis.get_scale()
	var l := k.size[ex[0]] * sc[ex[0]]
	var w := k.size[ex[1]] * sc[ex[1]]
	return [l, w, minf(GOSTER_ALT, l * 0.3), minf(GOSTER_YAN, w * 0.45), k.size[ex[2]] * sc[ex[2]]]


## Yaprağın eksenleri (yerel dizin): [yukarı, yatay, normal]; gösterilende uzun kenar yukarı, okunan kartta yatay
func _goster_eksen(k: AABB) -> Array:
	var li := k.get_longest_axis_index()
	var ni := k.get_shortest_axis_index()
	var mi := 3 - li - ni
	if k.size == Vector3.ZERO or mi < 0 or mi > 2 or mi == li:
		return []
	return [mi, li, ni] if rig._held_read else [li, mi, ni]


## Başparmak ucunun dış kenardan içeriliği (m): parmaklar yaprağın arkasında, dış kenarı aşmadan; başparmak ve parmaklar
## iç kenardan da içeride (en az Kavrama.KART_YAN). Alttan tutuşta parmaklar başparmağın dış yanında: ol[3]'te (alt
## kenarın ortası) dış kenardan 2–5 cm taşıyorlardı, önden açık "dur" avucu gibi görünüyordu (0.99.144 inceleme10: Nihat
## ve iç oğlanı 3–4/10). Dar yaprakta iki sınır sığmazsa ortası
const GOSTER_PARMAK_PAY := 0.008

func _goster_yan(b: Dictionary, kp: Dictionary, ol: Array) -> float:
	var w := float(ol[1])
	var yan := float(ol[3])
	var pe: PackedVector3Array = kp.get("parmak", PackedVector3Array())
	if pe.is_empty():
		return yan
	var olc := skel.global_transform.basis.get_scale().x
	var th := deg_to_rad(GOSTER_KOSE)
	var kn: Vector3 = kp["n"]
	var km: Vector3 = kp["m"]
	# Yaprağın içe yönü elin dinlenme çerçevesinde (_goster_ele'nin Mw'si)
	var Mk := (km * cos(th) + kn.cross(km) * sin(th)).normalized()
	var nokta: Vector3 = kp["nokta"]
	var dis := 0.0
	var ic := 0.0
	for p in pe:
		dis = maxf(dis, (nokta - p).dot(Mk))
		ic = maxf(ic, (p - nokta).dot(Mk))
	var pay := Kavrama.kart_parmak_yari(b, olc) + GOSTER_PARMAK_PAY
	var en_az := dis * olc + pay
	var en_cok := w - maxf(ic * olc + pay, Kavrama.KART_YAN)
	if en_az <= en_cok:
		return clampf(yan, en_az, en_cok)
	return (en_az + en_cok) * 0.5


## Alt kenarın başparmak ucundan içeriliği ve yaprağın normal boyunca kayması (m), modelin el derisinden. 0.99.144
## inceleme11 (iki ajan, yandan yakın kare 4–5/10): kâğıdın alt kenarı başparmağın kökünün ve avucun derisinin içinden
## geçiyordu (tırtıklı kesişim). kart_poz başparmağın kemiklerini kenarın KART_YAN içinden denetler, oyun kenarı
## GOSTER_ALT'a koyuyordu; derinin kalınlığı (başparmak kökü, işaretin kök boğumu, kıvrık yüzük, kalın başparmak
## yastığı) ölçülmüyordu (Nihat'ta başparmağın ucu işaretin kök boğumunun yalnız 7 mm üstünde; iç oğlanında başparmak
## yastığı kâğıda batıyordu). Kart pozundaki el derisinden (el ve parmak kemiklerine bağlı üçgenler, elin dinlenme
## çerçevesinde): (1) kayma: kâğıdın üstündeki başparmak derisi orta düzlemin önünde, öbür el derisi arkasında
## (GOSTER_ORTA_PAY; yüzlere değmek dokunmadır, orta düzlemi aşan deri öbür yüzden görünür) kalacak kadar normal boyunca
## (sığmazsa ortası; en çok GOSTER_KAYMA); (2) alt kenar: derinin orta düzlemi kestiği, başparmağın izinin altında
## kalan her nokta kâğıdın dışında, alt kenarın GOSTER_DERI_PAY altında; en
## çok GOSTER_ALT, en az GOSTER_ALT_EN_AZ. İki tur (kayma kâğıdın altta kapladığı yere göre). Model, el, ölçek ve yaprak
## ölçüsü başına bir kez (el kart pozundayken).
const GOSTER_ALT_EN_AZ := 0.008
const GOSTER_DERI_PAY := 0.002
const GOSTER_KAYMA := 0.004
const GOSTER_ORTA_PAY := 0.0005
static var _goster_alt_bellek := {}

## [alt kenarın içeriliği (m, en çok ol[2]), normal boyunca kayma (m; + ön yüze, başparmak yanına)]
func _goster_alt(z: Dictionary, kp: Dictionary, ol: Array) -> Vector2:
	var b: Dictionary = z["kv_b"]
	var olc := skel.global_transform.basis.get_scale().x
	var key := "%s|%.4f|%.4f|%.4f|%.4f" % [str(b.get("id", "")), olc, float(ol[0]), float(ol[1]), float(ol[4])]
	if not _goster_alt_bellek.has(key):
		var t0 := Time.get_ticks_usec()
		var d := _goster_alt_olc(b, kp, ol, olc)
		_goster_alt_bellek[key] = d
		if GameState.autotest:
			print("GDERI_GOSTERALT %s alt=%.3f kayma=%.4f ust=%.3f ms=%.1f" % [str(b.get("id", "")), d.x, d.y, float(ol[2]),
				(Time.get_ticks_usec() - t0) / 1000.0])
	var v: Vector2 = _goster_alt_bellek[key]
	return Vector2(minf(v.x, float(ol[2])), v.y)


func _goster_alt_olc(b: Dictionary, kp: Dictionary, ol: Array, olc: float) -> Vector2:
	var io := 1.0 / maxf(olc, 0.0001)
	var y := str(b.get("id", "")).get_slice("|", 1)
	var hi: int = b.get("hand_i", -1)
	if hi < 0 or y == "":
		return Vector2(GOSTER_ALT, 0.0)
	# Yaprağın çerçevesi elin dinlenme konumunda (kart_poz'un uzayı; _goster_ele'deki gibi): P başparmağın ucunun orta
	# düzlemdeki izi, kn normal (ön yüze), Mw içe, Uw yukarı; kenarlar P'den dışa yan, içe w − yan, aşağı alt
	var th := deg_to_rad(GOSTER_KOSE)
	var kn: Vector3 = kp["n"]
	var km: Vector3 = kp["m"]
	var kpw := kn.cross(km)
	var Mw := (km * cos(th) + kpw * sin(th)).normalized()
	var Uw := (km * sin(th) - kpw * cos(th)).normalized()
	var P: Vector3 = kp["nokta"]
	var yan := _goster_yan(b, kp, ol) * io
	var w := float(ol[1]) * io
	var l := float(ol[0]) * io
	var pay := GOSTER_DERI_PAY * io
	var pm := GOSTER_ORTA_PAY * io
	# El derisi kâğıdın çerçevesinde (x içe, y yukarı, z normal); bas: en çok bağlı el kemiği başparmak
	var deri := _el_derisi(b)
	var dv: PackedVector3Array = deri["v"]
	var dt: PackedByteArray = deri["t"]
	var tri: PackedInt32Array = deri["u"]
	var vx := PackedVector3Array()
	var bas := PackedByteArray()
	vx.resize(dv.size())
	bas.resize(dv.size())
	for i in dv.size():
		var r := dv[i] - P
		vx[i] = Vector3(r.dot(Mw), r.dot(Uw), r.dot(kn))
		bas[i] = 1 if dt[i] == 1 else 0
	if vx.is_empty():
		return Vector2(GOSTER_ALT, 0.0)
	var alt := GOSTER_ALT_EN_AZ * io
	var d := 0.0
	for tur in 2:
		# (1) Kayma: kâğıdın kapladığı yerde (alt kenardan üst kenara, iki yan kenar arası) başparmak önde, öbürü arkada
		var A := INF
		var Bm := -INF
		for i in vx.size():
			var q := vx[i]
			if q.x <= -yan or q.x >= w - yan or q.y < -alt or q.y > l - alt:
				continue
			if bas[i] == 1:
				A = minf(A, q.z - pm)
			else:
				Bm = maxf(Bm, q.z + pm)
		d = clampf(0.0, Bm, A) if Bm <= A else (A + Bm) * 0.5
		d = clampf(d, -GOSTER_KAYMA * io, GOSTER_KAYMA * io)
		# (2) Alt kenar: derinin iki yüzü kestiği, başparmağın izinin altındaki yerler kâğıdın dışında
		alt = GOSTER_ALT * io
		for t in range(0, tri.size(), 3):
			for yz: float in [d]:
				var kes: Array = []
				for e in 3:
					var p0 := vx[tri[t + e]]
					var p1 := vx[tri[t + (e + 1) % 3]]
					if (p0.z < yz) != (p1.z < yz):
						kes.append(p0.lerp(p1, (p0.z - yz) / (p0.z - p1.z)))
				if kes.size() < 2:
					continue
				for k in 5:
					var q: Vector3 = (kes[0] as Vector3).lerp(kes[1], k / 4.0)
					if q.y < 0.0 and q.x > -yan and q.x < w - yan:
						alt = minf(alt, -q.y - pay)
		alt = maxf(alt, GOSTER_ALT_EN_AZ * io)
	return Vector2(clampf(alt * olc, GOSTER_ALT_EN_AZ, GOSTER_ALT), d * olc)


## El derisi: el ve parmak kemiklerine bağı 0,05'ten çok köşeler, elin dinlenme çerçevesinde (b["hg"]; kart_poz ve
## cimdik_poz'un uzayı), parmakların iskeletteki şu anki pozuyla. {"v": köşeler, "t": en çok bağlı el kemiği (0 öbür,
## 1 başparmak, 2 işaret), "u": üçü de elde olan üçgenler (v dizinleri)}
func _el_derisi(b: Dictionary) -> Dictionary:
	if Kavrama._kh_acik:
		return Kavrama.kh_el_derisi(self, b)
	var vx := PackedVector3Array()
	var tur := PackedByteArray()
	var tri := PackedInt32Array()
	var y := str(b.get("id", "")).get_slice("|", 1)
	var hi: int = b.get("hand_i", -1)
	if hi < 0 or y == "":
		return {"v": vx, "t": tur, "u": tri}
	var el := {hi: true}
	for i in skel.get_bone_count():
		var bn := skel.get_bone_name(i)
		if bn.begins_with(y) and (bn.contains("Thumb") or bn.contains("Index") or bn.contains("Middle") or bn.contains("Ring") \
				or bn.contains("Pinky") or bn.contains("Avuc")):
			el[i] = true
	var donus: Transform3D = (b["hg"] as Transform3D) * skel.get_bone_global_pose(hi).affine_inverse()
	# El dışındaki kemikler (ön kol, bükülme kemikleri) ele göre dinlenmede: deri bilek pozundan bağımsız. Çağıranlar deriyi
	# pozsuz anahtarla saklıyor (_kart_deri vb.); o anki ön kol pozu bileğin derisini ilk aramanın pozunda donduruyordu
	var dinlen: Transform3D = (b["hg"] as Transform3D) * skel.get_bone_global_rest(hi).affine_inverse()
	for mi: MeshInstance3D in skel.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or not mi.mesh is ArrayMesh or not mi.visible:
			continue
		var bx: Array[Transform3D] = []
		var bel := PackedByteArray()
		for j in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(j)
			if bi < 0:
				bi = skel.find_bone(mi.skin.get_bind_name(j))
			if bi < 0:
				bx.append(Transform3D())
			elif el.has(bi):
				bx.append(donus * skel.get_bone_global_pose(bi) * mi.skin.get_bind_pose(j))
			else:
				bx.append(dinlen * skel.get_bone_global_rest(bi) * mi.skin.get_bind_pose(j))
			var bt := 0
			if el.has(bi):
				var bn := skel.get_bone_name(bi)
				bt = 2 if bn.contains("Thumb") else (3 if bn.contains("Index") else 1)
			bel.append(bt)
		if bel.count(0) == bel.size():
			continue
		for s in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(s)
			var V: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var B = ar[Mesh.ARRAY_BONES]
			var W = ar[Mesh.ARRAY_WEIGHTS]
			if V.is_empty() or B == null or W == null:
				continue
			var bpv: int = (B as PackedInt32Array).size() / V.size()
			var es := {}
			for i in V.size():
				var ew := 0.0
				var bw := 0.0
				var bt := 0
				for j in bpv:
					var bj: int = B[i * bpv + j]
					var w0: float = W[i * bpv + j]
					if bj < bel.size() and bel[bj] > 0:
						ew += w0
						if w0 > bw:
							bw = w0
							bt = bel[bj]
				if ew < 0.05:
					continue
				var p := Vector3.ZERO
				for j in bpv:
					var w0: float = W[i * bpv + j]
					if w0 > 0.0:
						p += (bx[B[i * bpv + j]] * V[i]) * w0
				es[i] = vx.size()
				vx.append(p)
				tur.append(1 if bt == 2 else (2 if bt == 3 else 0))
			var ix = ar[Mesh.ARRAY_INDEX]
			var it: PackedInt32Array = ix if ix != null else PackedInt32Array(range(V.size()))
			for t in range(0, it.size() - 2, 3):
				if es.has(it[t]) and es.has(it[t + 1]) and es.has(it[t + 2]):
					tri.append(es[it[t]])
					tri.append(es[it[t + 1]])
					tri.append(es[it[t + 2]])
	return {"v": vx, "t": tur, "u": tri}


## Yaprağın üst kenarının sınırı (iskelet uzayı, −asagi boyunca): omuz ekleminden başın köküne yolun GOSTER_UST'ü
func _goster_ust_sinir(z: Dictionary, asagi: Vector3) -> float:
	if _bas_i < 0:
		return INF
	var om: Vector3 = z["s"]
	var bas: Vector3 = (_grest[_bas_i] as Transform3D).origin
	return om.dot(-asagi) + maxf((bas - om).dot(-asagi), 0.0) * GOSTER_UST


## Kolun dış yanı (iskelet uzayı, birim; yatay ve ileriye dik): bebeğin bu kolunun omzu gövdenin hangi yanındaysa
func _goster_dis(z: Dictionary, skel_inv: Transform3D, asagi: Vector3, ileri: Vector3) -> Vector3:
	var bx := rig.body.global_basis.x.normalized()
	var arm: Node3D = z["piv"][0]
	var dw := bx * signf((arm.global_position - rig.body.global_position).dot(bx) + 1e-4)
	var d := skel_inv.basis * dw
	d = d - asagi * d.dot(asagi) - ileri * d.dot(ileri)
	return d.normalized() if d.length() > 1e-5 else (skel_inv.basis * dw).normalized()


## W20 FX-E (#4, 10a/43o Fatih'in okuduğu kâğıt, 12 Nihat'ın gösterdiği form): yaprak (Props kutuları: 4-6 mm kalın
## düz levha) yandan bakınca tek çizgi, "yumrukta çubuk" görünüyordu (s43/a10a fatih konus yan 5/10). Gerçek kâğıt yan
## kenarlarından tutulunca enine hafifçe kavislenir. Yaprak ilk okunduğunda/gösterildiğinde ağları (ve yazı şeritleri)
## yerel x boyunca yay olur: kenarlar (tutulan yanlar) yerinde, orta yazılı yüzün tersine KIVIR_DERIN kadar. Tutuş
## hesapları düz kutudan (önbellek bükmeden önce alınır: _yaprak, _esya_kutu); paylaşılan ağa dokunulmaz (kopya).
## GDERI_FXE0=1 / GDERI_FXEKIVIR0=1: düz
static var FXE_KIVIR := not OS.has_environment("GDERI_FXE0") and not OS.has_environment("GDERI_FXEKIVIR0")
const KIVIR_DERIN := 0.12       # kavis derinliği / yaprağın eni (21 cm'de 2,5 cm)
const KIVIR_DILIM := 16
## G38 (GOZ_43_1 md. 9, 12 Nihat'ın formu "parmaklar kâğıdın aynı yüzünde"): tutuş düz levhaya göre kuruluyor ama kavis
## kenardan başlıyordu; başparmağın 3 cm içerideki yerinde kâğıt 1,3 cm geride ve 18° yatık, arkadaki başparmağın ucu yüzden
## çıkıyordu. Şimdi tutulan şerit (KIVIR_TUT) düz: iki elle okunanda yalnız orta kavisli, tek elle gösterilende serbest yan
## geriye sarkar. Yaprak elden ele geçip tutuşu değişince özgün ağdan yeniden bükülür. GDERI_KIVIRDUZ0=1: eski kavis
static var KIVIR_DUZ := not OS.has_environment("GDERI_KIVIRDUZ0")
const KIVIR_TUT := [0.045, 0.065]      # düz şerit (m): iki elle okunan, tek elle gösterilen
const KIVIR_ORTA := 0.07               # iki elle okunanda kavis / en

## tutan: 0 iki yandan (okunan), ±1 yalnız o yandan; ek: kavislenen eksen (0 yerel x, 1 yerel y)
func _yaprak_kivir(node: Node3D, tutan := 0, ek := 0) -> void:
	if not FXE_KIVIR or node == null or not is_instance_valid(node):
		return
	var kip := (tutan + 2) * 10 + ek if KIVIR_DUZ else 1
	if int(node.get_meta("fxe_kivrik", 0)) == kip:
		return
	node.set_meta("fxe_kivrik", kip)
	if not KIVIR_DUZ:
		ek = 0
	var k := _yaprak(node)
	_esya_kutu(node)
	if k.size == Vector3.ZERO or k.get_shortest_axis_index() != 2:
		return
	var W := k.size[ek] * 0.5
	if W < 0.03:
		return
	var cx := k.get_center()[ek]
	var c := KIVIR_DERIN * k.size[ek]
	if KIVIR_DUZ and tutan == 0:
		c = KIVIR_ORTA * k.size[ek]
	if EsyaModel.yaprak(node).size.z > 0.007:
		c *= 0.35      # G38: mühürlü zarf iki kat kâğıt, serttir (modelde %12 kavis onu oluk gibi büküyordu)
	# Kavisin başladığı yer (u: ortadan kenara −1…1): iki yandan tutulanda |u| < ic, tek yandan tutulanda tutan · u < ic
	var ic := (W - float(KIVIR_TUT[0 if tutan == 0 else 1]) / maxf(node.global_basis.get_scale()[ek], 0.0001)) / W
	if KIVIR_DUZ and (ic < 0.35 if tutan == 0 else ic < -0.6):
		c = 0.0        # kartvizit gibi küçük yaprak düz
	var inv := node.global_transform.affine_inverse()
	for ch in node.find_children("*", "MeshInstance3D", true, false):
		var mi := ch as MeshInstance3D
		if mi.mesh == null:
			continue
		if not mi.has_meta("fxe_ham"):
			mi.set_meta("fxe_ham", mi.mesh)
		var src: Mesh = mi.get_meta("fxe_ham")
		if c == 0.0:
			mi.mesh = src
			continue
		if src is BoxMesh:
			var bm := (src as BoxMesh).duplicate() as BoxMesh
			if ek == 0:
				bm.subdivide_width = KIVIR_DILIM
			else:
				bm.subdivide_height = KIVIR_DILIM
			src = bm
		elif not src is ArrayMesh and not src is PrimitiveMesh:
			continue
		var to_l := inv * mi.global_transform
		var from_l := to_l.affine_inverse()
		var am := ArrayMesh.new()
		for si in src.get_surface_count():
			var arr := src.surface_get_arrays(si)
			if arr.size() <= Mesh.ARRAY_NORMAL or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				continue
			var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var N = arr[Mesh.ARRAY_NORMAL]
			var nv := N is PackedVector3Array and (N as PackedVector3Array).size() == V.size()
			for i in V.size():
				var p := to_l * V[i]
				var u := clampf((p[ek] - cx) / W, -1.0, 1.0)
				var f := 0.0        # kavisin eğimi (dz/d ek)
				if not KIVIR_DUZ:
					p.z -= c * (1.0 - u * u)
					f = 2.0 * c * u / W
				elif tutan == 0:
					if absf(u) < ic:
						p.z -= c * 0.5 * (1.0 + cos(PI * u / ic))
						f = c * 0.5 * PI / (ic * W) * sin(PI * u / ic)
				else:
					var t := maxf(0.0, (ic - u * tutan) / (ic + 1.0))
					p.z -= c * t * t
					f = 2.0 * c * t / ((ic + 1.0) * W) * tutan
				V[i] = from_l * p
				if nv:
					var n := (to_l.basis * (N as PackedVector3Array)[i]).normalized()
					n[ek] -= f * n.z
					n = n.normalized()
					N[i] = (from_l.basis * n).normalized()
			arr[Mesh.ARRAY_VERTEX] = V
			if nv:
				arr[Mesh.ARRAY_NORMAL] = N
			if arr.size() > Mesh.ARRAY_TANGENT:
				arr[Mesh.ARRAY_TANGENT] = null
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var sm := src.surface_get_material(si)
			if sm != null:
				am.surface_set_material(am.get_surface_count() - 1, sm)
		if am.get_surface_count() > 0:
			mi.mesh = am


## Yaprak elin gerçek pozundan (Kavrama.kart_poz el kemiğinin çerçevesinde): normali ön yüze (başparmak yanı), dış
## kenarı başparmağın aştığı yanda; başparmağın ucunun orta düzlemdeki izi alt kenardan ol[2], dış kenardan ol[3] içeride.
## Yerleşim elin kemiğine göre saklanır: model bu karede güncellenmese de yaprak ele yapışık kalır (_goster_yapistir).
## (0.99.144: yaprak işaret ile başparmağın uçlarından kuruluyordu, uçlar 3 cm aralıkta kâğıt havadaydı)
func _goster_ele() -> void:
	for z: Dictionary in _zincir:
		if z["tur"] != "kol" or z["yan"] != "r":
			continue
		var m := _goster_yaprak(z)
		if m == null:
			z.erase("gy_m")
			continue
		if not KIVIR_DUZ:
			_yaprak_kivir(m)      # W20 FX-E
		if int(z.get("gy_t", -1)) != _son_kare:
			# Bu güncellemede tutuş yazılmadı (uzanma, katman geçişi): yaprak elin son tutuşunda kalır
			_goster_yapistir()
			continue
		var b: Dictionary = z["kv_b"]
		var gx := skel.global_transform
		var y := skel.get_bone_name(z["kem"][2]).substr(0, 2)
		var hp := skel.get_bone_global_pose(z["kem"][2])
		var Ra := Basis(Quaternion(hp.basis.orthonormalized()) * (b["hq0"] as Quaternion).inverse())
		var k := _yaprak(m)
		# li: yukarı (alt kenardan) eksen, mi: yatay eksen (_goster_eksen)
		var ex := _goster_eksen(k)
		if ex.is_empty():
			continue
		var li: int = ex[0]
		var mi: int = ex[1]
		var ni: int = ex[2]
		var sc := m.global_basis.get_scale()
		var ol := _goster_olcu(m)
		var kp := Kavrama.kart_poz(b, gx.basis.get_scale().x, float(ol[4]), false, 0.0, _goster_kip())
		var yandan := _goster_yan_tutus()
		var ga: Vector2
		var yan_ic := 0.0
		if yandan:
			var kk: Vector2 = z.get("gy_kk", Vector2(OKU_KENAR_EN, 0.0))
			ga = Vector2(float(ol[0]) * _yan_alt(), kk.y)
			yan_ic = kk.x
		else:
			ga = _goster_alt(z, kp, ol)
			yan_ic = _goster_yan(b, kp, ol)
		ol[2] = ga.x
		var hg: Transform3D = b["hg"]
		var n := (gx.basis * (Ra * (kp["n"] as Vector3))).normalized()
		var iy := gx.basis * (Ra * (kp["m"] as Vector3))
		iy = iy - n * iy.dot(n)
		if iy.length() < 1e-5:
			continue
		iy = iy.normalized()
		# Parmaklar yaprağın düzleminde içe-yukarı (GOSTER_KOSE; yan tutuşta GOSTER_KOSE_YAN): yaprağın içe (Mw) ve yukarı
		# (Uw) yönleri elin yönünden; s_k yukarının n × iy'ye göre işareti (_goster_tutus)
		var th := deg_to_rad(GOSTER_KOSE_YAN if yandan else GOSTER_KOSE)
		var s_k := float(z.get("gy_s", -1.0))
		var kpw := n.cross(iy)
		var Mw := iy * cos(th) - kpw * (s_k * sin(th))
		var Uw := iy * sin(th) + kpw * (s_k * cos(th))
		# Kâğıt normal boyunca elin derisine göre kaydırılır (_goster_alt: başparmak önde, parmaklar arkada)
		var P := gx * (hp.origin + Ra * ((kp["nokta"] as Vector3) + (kp["n"] as Vector3) * (ga.y / gx.basis.get_scale().x) - hg.origin))
		var cols: Array = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
		cols[li] = Uw
		# Yazılı yüz (yerel +ni) karşıdakine: alttan tutuşta başparmağın yanı, yan tutuşta parmakların yanı
		cols[ni] = -n if yandan and not rig._held_read else n
		cols[mi] = (cols[(mi + 1) % 3] as Vector3).cross(cols[(mi + 2) % 3])
		var B := Basis(cols[0] * sc.x, cols[1] * sc.y, cols[2] * sc.z)
		var yerel := k.get_center()
		yerel[li] = k.position[li] + float(ol[2]) / maxf(sc[li], 0.0001)
		var tutan := signf((cols[mi] as Vector3).dot(-Mw) + 1e-4)
		if KIVIR_DUZ and mi < 2 and ni == 2:
			_yaprak_kivir(m, int(tutan), mi)
		yerel[mi] += tutan * (k.size[mi] * 0.5 - yan_ic / maxf(sc[mi], 0.0001))
		var esk := m.global_transform
		m.global_transform = Transform3D(B, P - B * yerel)
		if m.has_meta("gd_devir"):
			_devir_karis(m, gx * hp, esk, true)
		_ciz(m)
		z["gy_m"] = m
		z["gy_rel"] = (gx * hp).affine_inverse() * m.global_transform
		if GameState.autotest:
			_kart_parmak_denetle(z, m, k, ni, li, mi, y, -1.0 if yandan and not rig._held_read else 1.0)
		# Görsel denetim karesi, el kâğıdı alıp tutuşa oturduktan sonra (alırken ilk saniyede el ve kâğıt döner). Gösterme
		# kısa sürebilir (Handover.take_from 0,9 sn gösterip verir): kol 0,35 sn'de oturur, kare 0,65 sn'de
		YakinKare.iste(kisi, "oku" if rig._held_read else "goster", 1.0 if rig._held_read else 0.45)


## GDERIAUDIT_ADAY kart_parmak / kart_basparmak (testi düşürmez; KAVRAMAAUDIT yalnız işaret ile başparmağın uçlarını ölçer):
## orta, yüzük ya da serçenin ucu yaprağın izdüşümünün içinde ve yüzeyi ön yüzden taşıyor; başparmak arkadan öne yaprağın
## kenarının dışından değil içinden geçiyor (kâğıt elin içinden geçer, olcut.md)
func _kart_parmak_denetle(z: Dictionary, m: Node3D, k: AABB, ni: int, li: int, mi: int, y: String, ts := 1.0) -> void:
	var kim := "%s@%s" % [ad, str(kisi.get_path()).get_file()]
	var inv := m.global_transform.affine_inverse() * skel.global_transform
	var sc := m.global_basis.get_scale()
	var c := k.get_center()[ni]
	var py := Kavrama.kart_parmak_yari(z["kv_b"], skel.global_transform.basis.get_scale().x)
	for p: String in ["Middle", "Ring", "Pinky"]:
		var i := skel.find_bone(y + p + "4")
		if i < 0:
			continue
		var q: Vector3 = inv * skel.get_bone_global_pose(i).origin
		# Yerel ts·ni başparmağın yanı (_goster_ele cols[ni]; yan tutuşta başparmak arkada): ucun yüzeyinin o yüzden taşması (m)
		var d := (q[ni] - c) * ts * sc[ni] + py - k.size[ni] * sc[ni] * 0.5
		if d > 0.0 and _izdusum_ici(q, k, li, mi):
			_aday("kart_parmak", kim + "/" + p, d)
	# Başparmak arkadan öne: kemikleri arası parça orta düzlemi izdüşümün içinde kesiyorsa kâğıdı deliyor
	var once := Vector3.INF
	for j in range(1, 5):
		var i := skel.find_bone(y + "Thumb%d" % j)
		if i < 0:
			once = Vector3.INF
			continue
		var q: Vector3 = inv * skel.get_bone_global_pose(i).origin
		if once != Vector3.INF and (once[ni] - c) * (q[ni] - c) < 0.0:
			var x := once.lerp(q, (c - once[ni]) / (q[ni] - once[ni]))
			if _izdusum_ici(x, k, li, mi):
				var e_l := minf(x[li] - k.position[li], k.end[li] - x[li]) * sc[li]
				var e_m := minf(x[mi] - k.position[mi], k.end[mi] - x[mi]) * sc[mi]
				_aday("kart_basparmak", kim, minf(e_l, e_m))
		once = q


static func _izdusum_ici(q: Vector3, k: AABB, li: int, mi: int) -> bool:
	return q[li] > k.position[li] and q[li] < k.end[li] and q[mi] > k.position[mi] and q[mi] < k.end[mi]


## Gösterilen yaprak elin son tutuşundaki yerinde (el kemiğine göre): bebeğin dirseği kıpırdasa da model o karede
## güncellenmese de
func _goster_yapistir() -> void:
	if _kolk != null:
		_kolk.yapis()
	for z: Dictionary in _zincir:
		if z["tur"] != "kol" or not z.has("gy_m"):
			continue
		var m = z["gy_m"]
		if not is_instance_valid(m) or _goster_yaprak(z) != m:
			z.erase("gy_m")
			continue
		if (m as Node3D).has_meta("gd_devir"):
			continue        # W19 adım 16: elden ele kayan yaprak (_devir_karis); eski tutuşa yapışınca tek karede 180° dönüyordu
		(m as Node3D).global_transform = skel.global_transform * skel.get_bone_global_pose(z["kem"][2]) * (z["gy_rel"] as Transform3D)
		_ciz(m)


## kutup != 0 (okunan yaprak; okuma dalının dirsek kutbu, iskelet uzayı): çimdik _oku_cimdik'le kurulur
func _cimdik(z: Dictionary, b: Dictionary, node: Node3D, skel_inv: Transform3D, hdf_bebek: Vector3, olc: float, kutup := Vector3.ZERO) -> Array:
	var k := _yaprak(node)
	var ni := k.get_shortest_axis_index()
	var ax: Array = [0, 1, 2]
	ax.erase(ni)
	var xf := node.global_transform
	var gx := skel.global_transform
	var el_y: Vector3 = xf.affine_inverse() * (gx * hdf_bebek)
	var mer := k.get_center()
	# En yakın kenar: düzlemdeki iki eksenden, el noktasının kenara uzaklığı en küçük olanı. Gösterilen yaprakta (Rig.hold_item
	# okumadan) kolun tarafındaki dış kenar: bebeğin eli kâğıdın gövde ortasına bakan kenarındaydı, kâğıt kolun önüne düşüp
	# ön kolu örtüyor, el bileksiz kopuk görünüyordu (0.99.142 Fable)
	var latw := Vector3.ZERO
	if is_instance_valid(rig._held) and not rig._held_read and (node == rig._held or rig._held.is_ancestor_of(node)):
		var bx := rig.body.global_basis.x.normalized()
		latw = bx * signf((gx * hdf_bebek - rig.body.global_position).dot(bx))
	var en_d := 1e9
	var q := mer
	var ic := Vector3.ZERO
	for a: int in ax:
		for sgn: float in [-1.0, 1.0]:
			var kenar := mer[a] + sgn * k.size[a] * 0.5
			var d := absf(el_y[a] - kenar)
			if latw != Vector3.ZERO:
				var dis_y := Vector3.ZERO
				dis_y[a] = sgn
				d = -(xf.basis * dis_y).normalized().dot(latw)
			if d < en_d:
				en_d = d
				var o: int = ax[0] if a == ax[1] else ax[1]
				q = mer
				q[a] = kenar - sgn * CIMDIK_ICERI / xf.basis.get_scale()[a]
				q[o] = clampf(el_y[o], mer[o] - k.size[o] * 0.35, mer[o] + k.size[o] * 0.35)
				# Okunan yaprak yan kenarın alt yarısından tutulur (OKU_ALT): ortadan tutulan uzun formun alt yarısı ön kola
				# iniyordu (10a Fatih 3yan), küçük kartviziti eller ortadan örtüyordu (3 Hikmet; inceleme10)
				var ey := Vector3.ZERO
				ey[o] = 1.0
				var kenar_yon := (xf.basis * ey).normalized()
				if kutup != Vector3.ZERO and absf(kenar_yon.dot(Vector3.UP)) > 0.5:
					q[o] = mer[o] - signf(kenar_yon.dot(Vector3.UP)) * k.size[o] * OKU_ALT
				ic = Vector3.ZERO
				ic[a] = -sgn
	var N := Vector3.ZERO
	N[ni] = 1.0
	var Nw := (xf.basis * N).normalized()
	# İşaret dışta (gövdeden uzak yüzde), başparmak içte
	var dis := (rig.body.global_basis.z + rig.body.global_basis.x * (1.0 if z["yan"] == "l" else -1.0) + Vector3.UP * 0.5).normalized()
	if Nw.dot(dis) < 0.0:
		Nw = -Nw
	var Pw := xf * q
	var Fw := (xf.basis * ic).normalized()
	var Ns := (skel_inv.basis * Nw).normalized()
	var Fs := (skel_inv.basis * Fw).normalized()
	var ara := _oku_ara(b, k.size[ni] * xf.basis.get_scale()[ni]) if kutup != Vector3.ZERO else 0.0
	# 0,0001: cimdik_poz önbellek anahtarının çözünürlüğü (%.4f); _oku_cimdik el hedefini aynı ara'yla kurar. Parmaklar
	# el hedefinden önce yazılır: _oku_cimdik elin derisini bu pozla ölçer (_oku_deri)
	if z.get("kv_poz", "") != "cimdik" or absf(float(z.get("kv_rs", -1.0)) - ara) > 0.0001:
		Kavrama.parmak_yaz(skel, b, "cimdik", ara, olc)
		z["kv_poz"] = "cimdik"
		z["kv_rs"] = ara
	var h: Array
	if kutup != Vector3.ZERO:
		# Okunan yaprak: kenarın orta düzlemdeki noktasından (CIMDIK_ICERI geri alınır; uçların girişini _oku_cimdik kurar)
		h = _oku_cimdik(z, b, skel_inv * (Pw - Fw * CIMDIK_ICERI), Ns, Fs, k.size[ni] * xf.basis.get_scale()[ni], olc, kutup)
		Pw = gx * (h[2] as Vector3)
	else:
		h = Kavrama.el_hedef_cimdik(b, olc, skel_inv * Pw, Ns, Fs)
	z["kv_tur"] = "cimdik"
	if latw != Vector3.ZERO:
		YakinKare.iste(kisi, "goster")
	elif is_instance_valid(rig._held) and rig._held_read and (node == rig._held or rig._held.is_ancestor_of(node)):
		YakinKare.iste(kisi, "oku", 1.0)
	if GameState.autotest:
		z["kv_P"] = Pw
		z["kv_A"] = Nw
		z["kv_r"] = k.size[ni] * xf.basis.get_scale()[ni] * 0.5
		z["kv_t"] = Engine.get_process_frames()
		z["kv_gx"] = gx
	return [h[0], h[1], Vector3.ZERO]


## tur8 okuma çimdiği (Rig.hold_item read): başparmak okunan yüzde, işaret arkada, iki ucun yastığı yüzlere değer. Çimdik
## ekseni normale hizalıyken (el_hedef_cimdik) çimdik pozunun aralığı kâğıdın kalınlığından büyük olan elde (Hikmet: 2,2–3 cm)
## uçlar yüzlerden 0,2–0,7 cm uzakta kalıyor, kart parmak uçlarında havada duruyordu; parmaklar kenardan dümdüz içe
## bakınca bilek 40°'ye dek kırılıyordu (3, kartvizit; inceleme7). Burada uçların ekseni normalle acos(temas/aralık) açı yapar;
## el ön kolun doğrultusunda (bilek düz): dirsek IK'nın kutupla bulacağı yerden (_oku_dirsek) kestirilir, ön kol ekseni
## çevresindeki iki çözümden işaretin ucu kenara düşeni seçilir (öbüründe işaret kâğıdın ortasına uzanıyordu); uçlar
## kenardan en az OKU_ICERI içeride. Düz bilekle olmuyorsa bilek en çok OKU_BILEK kırılır, artanın en çok OKU_SAPMA'sı
## temastan ödünle. kenar: yan kenarın orta düzlemdeki noktası, N: başparmaktan işarete normal, F: kenardan içe (iskelet
## uzayı); kal: kalınlık (m). Döner: [el kemiğinin konumu, küresel dönme, iki ucun ortası]
func _oku_cimdik(z: Dictionary, b: Dictionary, kenar: Vector3, N: Vector3, F: Vector3, kal: float, olc: float, kutup: Vector3) -> Array:
	var cp := Kavrama.cimdik_poz(b, olc, _oku_ara(b, kal))
	var hg: Transform3D = b["hg"]
	var ara: float = cp["aralik"]
	var u: Vector3 = cp["u"]
	var T: Vector3 = (cp["nokta"] as Vector3) - u * (ara * 0.5)
	var temas := (2.0 * Kavrama.parmak_yari(b) + kal) / olc
	var c := clampf(temas / maxf(ara, 0.000001), 0.0, 1.0)
	var e_s := (hg.basis.orthonormalized() * (z["el_yon"] as Vector3)).normalized()
	var ic_m := OKU_ICERI / olc
	var P := kenar + F * ic_m
	var H := P
	var R := Quaternion.IDENTITY
	var yer := temas
	for _i in 4:
		var d := (H - _oku_dirsek(z, H, kutup)).normalized()
		var R0 := Quaternion(e_s, d)
		var u1 := R0 * u
		var up := u1 - d * u1.dot(d)
		var B := up.dot(N)
		var C := d.cross(up).dot(N)
		var f0 := atan2(C, B)
		var da := acos(clampf((c - u1.dot(d) * d.dot(N)) / maxf(sqrt(B * B + C * C), 0.000001), -1.0, 1.0))
		var R1 := (Quaternion(d, f0 + da) * R0).normalized()
		var R2 := (Quaternion(d, f0 - da) * R0).normalized()
		R = R1 if (R1 * u).dot(F) <= (R2 * u).dot(F) else R2
		var ru := R * u
		var dlt := acos(clampf(ru.dot(N), -1.0, 1.0)) - acos(c)
		var ver := minf(maxf(absf(dlt) - OKU_BILEK, 0.0), OKU_SAPMA)
		var eks := ru.cross(N)
		if absf(dlt) > ver + 0.0001 and eks.length() > 0.000001:
			R = (Quaternion(eks.normalized(), dlt - signf(dlt) * ver) * R).normalized()
		ru = R * u
		# Uçlar kâğıttan aralıklıysa (aralık < temas) ikisi de eşit gömülür
		yer = minf(temas, ru.dot(N) * ara)
		P = kenar + F * maxf(ic_m, ic_m - ru.dot(F) * ara)
		H = P - N * (yer * 0.5) - R * (T - hg.origin)
	# 0.99.144: uçların yeri parmak yastığının tahmini kalınlığından (Kavrama.parmak_yari); Hikmet'in kartında başparmağın
	# derisi kartın orta düzlemini 2,9 mm aşıp arka yüzden çıkıyor, işaret arka yüzden 5,7 mm açıkta kalıyordu (3,
	# inceleme11 sonrası, tests/_karakter/kesisim.gd). El, kartın kapladığı yerdeki derisine göre normal boyunca kayar:
	# başparmak ön yüzde, öbür parmaklar arka yüzde (sığmazsa ortası; en çok OKU_KAYMA)
	var s := _oku_deri_kayma(b, olc, _oku_ara(b, kal), H, R, kenar, P, N, F, kal / olc)
	H += N * s
	return [H, (R * (b["hq0"] as Quaternion)).normalized(), P - N * (yer * 0.5 - s) + R * u * (ara * 0.5)]


const OKU_KAYMA := 0.006
const OKU_DERI_R := 0.06
static var _oku_deri_bellek := {}

## Okuma çimdiğinde elin normal (N, başparmaktan işarete) boyunca kayması (iskelet uzayı birimi): kenarın içindeki
## (F yanı) başparmak derisi yaprağın ön yüzünün (−N) önünde, öbür el derisi arka yüzün ardında. El derisi çimdik pozunda
## (model, ölçek ve uç aralığı başına bir kez; uçların ortasından OKU_DERI_R içindeki köşeler) elin dinlenme uzayında
func _oku_deri_kayma(b: Dictionary, olc: float, ara: float, H: Vector3, R: Quaternion, kenar: Vector3, P: Vector3,
		N: Vector3, F: Vector3, kal_s: float) -> float:
	var key := "%s|%.4f|%.4f" % [str(b.get("id", "")), olc, ara]
	if not _oku_deri_bellek.has(key):
		var t0 := Time.get_ticks_usec()
		var cp := Kavrama.cimdik_poz(b, olc, ara)
		var orta: Vector3 = cp["nokta"]
		var r2 := pow(OKU_DERI_R / maxf(olc, 0.0001), 2.0)
		var deri := _el_derisi(b)
		var dv: PackedVector3Array = deri["v"]
		var dt: PackedByteArray = deri["t"]
		var bv := PackedVector3Array()
		var ov := PackedVector3Array()
		for i in dv.size():
			if dv[i].distance_squared_to(orta) > r2:
				continue
			if dt[i] == 1:
				bv.append(dv[i])
			else:
				ov.append(dv[i])
		_oku_deri_bellek[key] = [bv, ov]
		if GameState.autotest:
			print("GDERI_OKUDERI %s ara=%.4f bas=%d obur=%d ms=%.1f" % [str(b.get("id", "")), ara, bv.size(), ov.size(),
				(Time.get_ticks_usec() - t0) / 1000.0])
	var bel: Array = _oku_deri_bellek[key]
	var bv: PackedVector3Array = bel[0]
	var ov: PackedVector3Array = bel[1]
	if bv.is_empty():
		return 0.0
	var hg: Transform3D = b["hg"]
	var Ri := R.inverse()
	var Nl := Ri * N
	var Fl := Ri * F
	var El := hg.origin + Ri * (kenar - H)
	var Pl := hg.origin + Ri * (P - H)
	var e0 := El.dot(Fl)
	var p0 := Pl.dot(Nl)
	var yk := kal_s * 0.5
	# s ≤ A: başparmak −N yanında, ön yüzün önünde; s ≥ Bm: öbürü +N yanında, arka yüzün ardında
	var A := INF
	for v: Vector3 in bv:
		if v.dot(Fl) > e0:
			A = minf(A, -yk - (v.dot(Nl) - p0))
	if A == INF:
		return 0.0
	var Bm := -INF
	for v: Vector3 in ov:
		if v.dot(Fl) > e0:
			Bm = maxf(Bm, yk - (v.dot(Nl) - p0))
	var s := clampf(0.0, Bm, A) if Bm <= A else (A + Bm) * 0.5
	var sn := OKU_KAYMA / maxf(olc, 0.0001)
	return clampf(s, -sn, sn)


## tur8 inceleme8 (12 ve 10a, Fatih formu okurken): çimdik pozunda uçların aralığı kâğıt + iki parmak yastığından büyük
## değilse (Fatih 1,5 cm, Theodoros 1,4 cm; kâğıtla temas 1,7 cm) çimdik ekseni normale tam hizalanmak zorundaydı: el
## kâğıda dik dönüyor, bilek okuyana 9 cm yaklaşıyor, kıvrık orta/yüzük/serçe kâğıdın içinden ön yüze çıkıyordu (ezik el).
## Böyle elde çimdik okumada açılır: temas/aralık OKU_C (Nihat, Hikmet: 0,6–0,77; el kenarda, parmaklar arkada).
## Döner: istenen uç aralığı (m; 0 = çimdik pozu olduğu gibi)
const OKU_C_EN := 0.85
const OKU_C := 0.65
func _oku_ara(b: Dictionary, kal: float) -> float:
	var temas := 2.0 * Kavrama.parmak_yari(b) + kal
	var olc := skel.global_transform.basis.get_scale().x
	var ara0 := float(Kavrama.cimdik_poz(b, olc)["aralik"]) * olc
	if temas / maxf(ara0, 0.000001) <= OKU_C_EN:
		return 0.0
	return temas / OKU_C


## ---------------------------------------------------------------------------------------------------------------------
## 0.99.144 OKUNAN YAPRAĞIN KART TUTUŞU (Rig.hold_item read; form, mektup, kâğıt). inceleme11 (iki ajan, 10a Fatih ve
## Nihat "3yan" 5–6): okuma çimdiğinde eller kâğıdın alt yanlarında iki yumruk, yandan "mumu alttan tutan iki yumruk"
## gibiydi. Çimdikte başparmak ile işaretin ekseni kâğıdın normaline acos(temas/aralık) açıyla bağlı, bilek düz: parmak
## sırası kâğıdı çapraz kesiyordu (Hikmet: boğum sırası normale 0,79), orta, yüzük, serçe kâğıdı delmesin diye avuca
## kıvrılıyordu. Burada kart tutuşu (Kavrama.kart_poz okuma kipi, "kart_oku" pozu) yan kenarda: başparmak okunan yüzde
## kenardan içeride, işaretin yastığının karşısında, uç boğumu hafif bükük; dört parmak arkada, kenardan içe. Kenardan
## içerilik ve normal boyunca kayma elin derisinden (_kart_deri). Kart tutuşu kurulamayan elde [] (çimdiğe düşer).
## inceleme13 (üç ajan, 4–7/10; sabit köşe −30°, başparmağın izi ortadan 0,12 × yarı boy aşağıda): orta, yüzük ve serçe
## kâğıdın alt kenarının 2–3 cm altında sarkıyordu (OKUOLC yüzük/serçe kenardan −0,4…−2,2 cm dışarıda), 3/4 bakışta bilek
## ~70° aşağı kırıktı, iki el ayna gibi aynıydı. Eski yorum yanlıştı: köşe açısı ARTI iken parmaklar içe ve YUKARI, EKSİ
## iken içe ve AŞAĞI döner. +30°'de uçlar 7–10 cm içerideydi ama avuç ve başparmak kökü kâğıdın içinden geçiyordu
## (KESISIM 8,6 cm); 0°'de el "tepsi" gibiydi. Düz parmaklarla avuç kâğıda koşuttu: öne uzanan ön kolla bilek 50–90°
## bükülüyordu. Şimdi parmak köklerinin bükülmesi (OKU_BUKUM_ADAY; Kavrama.kart_poz okuma kipi), köşe açısı (OKU_KOSE_*)
## ve başparmak izinin ortadan inişi (OKU_INIS_ORAN × yarı boy) el başına aranır (_oku_kart_ara)
## inceleme15 (10a/12 Fatih okuma 1on34 5–6, 3yan 6: "yumruk", "kâğıt yumruğun içinden şiş gibi geçiyor"): Fatih'te sağ
## elde 70°, solda 80–90° seçiliyordu (kıvrım işaret 73/66/32, toplam ~170°). 80 ve 90 çıkarıldı; 20–30 Fatih'in bileğini
## kırıyordu (w16 b30: sol bilek 39–87°, puan 29–50)
const OKU_BUKUM_ADAY := [40.0, 55.0, 70.0]
const OKU_KOSE_EN := -10.0
const OKU_KOSE_COK := 30.0
const OKU_KOSE_ADIM := 5.0
## 0,6 çıkarıldı (11 Aralık): Fatih'te arama alt köşeyi seçiyordu; iki el kâğıdın altından "tepsi" gibi görünüyordu.
## 12 Aralık: 0,12–0,35'te de (köşe 70°'ye dek) arama parmakları yukarı-içe koyuyordu, avuçlar 40–45° yukarı bakıyor,
## önden kâğıdı alttan taşıyor gibiydi (inceleme14). Şimdi ortanın üstü de (eksi) aranır, köşe en çok OKU_KOSE_COK; avucu
## yukarı bakan aday OKU_P_AVUC_YUKARI'yla cezalanır
const OKU_INIS_ORAN := [-0.25, -0.1, 0.12, 0.35]
## Uzun yaprakta (OKU_UZUN; form) iniş adayları. inceleme15 (10a/12 Fatih "3yan" 6: "kâğıt yumruktan şiş gibi geçiyor"):
## yan kenarı saran el yandan yumruk gibi görünür; başparmak izi ortanın 0,12–0,35 × yarı boy altındayken 29 cm'lik formun
## alt ucu yumruğun altından 2,5–2,8 cm çıkıyordu (oku_kare YAN2OLC alt_tasma; yandan kâğıt yumruğun üstünden girip altından
## çıkar). 0,55–0,65'te alt uç yumrukta biter (Fatih yakın sol el 0,65'i seçer: alt_tasma 0,8; sağ el 0,55). Parmak ucu
## kenarın dışına çıkan aday OKU_P_UC_DIS'le elenir (0,65'te sağ serçe 0,5 cm dışarıdaydı)
const OKU_INIS_ORAN_UZUN := [-0.25, -0.1, 0.12, 0.35, 0.55, 0.65]
## İki elin doğal ayrılığı: sol elde köşe +OKU_AYRI_KOSE°, iniş +OKU_AYRI_INIS × yarı boy; sağ elde eksi
const OKU_AYRI_KOSE := 3.0
const OKU_AYRI_INIS := 0.04
const OKU_KENAR_EN := 0.012
const OKU_KENAR_EN_COK := 0.035
## Kenar içeriliği ve normal boyunca kayma (_oku_kart_ara, aday başına elin derisinden, _kart_deri): kenar OKU_KENAR_BASAMAK
## basamaklarından yaprağın kapladığı yerde başparmak derisi orta düzlemin önünde, öbür deri ardında kalan en dışı, o
## kaymada derinin (başparmak ile avucun arasındaki ağ dahil) orta düzlemi kestiği dış yerlerin de dışında; kayma
## (gösterilen yapraktaki GOSTER_KAYMA yerine) en çok OKU_KART_KAYMA. Okunan yaprak eşyanın yerinde durur, kayan el
## olduğundan geniş kayma görünmez. Ölçüm: Nihat'ın başparmak yastığı kök bükülmesi 40–60°'de kart_poz'un orta düzleminin
## 4,7–9,8 mm altına iniyordu (yastık kart_parmak_yari'dan kalın), ±4 mm'de kırpılan kayma başparmağı kâğıda sokuyordu
## (KESISIM 3,2–6,6 cm, Thumb3); Theodoros'ta yenin ele az bağlı köşeleri yaprağın boyunda 24–34 cm önde "öbür deri" sayılıp
## kaymayı +4 mm'ye itiyordu (KESISIM 5,2 cm; şimdi yalnız düzleme yakın köşeler). Kenar ile kayma _kart_kenar'la (başka
## bölgeden, iki turda) yeniden ölçülünce içerilik 2,2–2,3 cm'den 1,2 cm'ye iniyor, başparmak kâğıda giriyordu (KESISIM
## 1,3–1,4 cm)
const OKU_KENAR_BASAMAK := [0.035, 0.03, 0.025, 0.021, 0.018, 0.015, 0.012]
const OKU_KART_KAYMA := 0.012
const OKU_KART_Z := 0.04
## _oku_kart_ara puanı (küçük iyi): en dar kenar basamağında da derinin yanlış yanda kalması (mm başına OKU_P_DELME),
## o kaymada derinin orta düzlemi yaprağın içinde ya da kenarlarına GOSTER_DERI_PAY'dan yakın kesmesi (en derin kesişim
## artı pay, cm başına OKU_P_KESIT), parmak uçlarının kenarlardan OKU_UC_IC'ten az içeride olması (cm başına OKU_P_UC),
## avuç ortasının yan ya da alt kenarın avuç yarı genişliği kadar dışında olmaması (cm başına OKU_P_AVUC); bilek: avuca
## bükülme OKU_BILEK_AVUC'u, geriye bükülme OKU_BILEK_GERI'yi, yana sapma OKU_BILEK_YAN'ı aşınca derece başına
## OKU_P_BILEK; erim dışı el OKU_P_ERIM; başparmağın ucu işaretin yastığından (kart_poz "karsi_cm") OKU_KARSI'dan uzaksa cm başına OKU_P_KARSI
const OKU_UC_IC := 0.01
## Uzun kenarı OKU_UZUN'dan uzun yaprak (form): iniş adayları OKU_INIS_ORAN_UZUN, kenar dışı uç OKU_P_UC_DIS. Yan kenardan
## 3,5 cm içerilik şartı (w17 ilk tur) denendi ve çıkarıldı: 70°'lik kavrayışı (uçlar kenara yakın) eliyor, 55°'lik düz
## parmaklı el avucu yukarı köşenin altına giriyordu (Fatih önden "tepsi": avuc_yuk 25 → 40 sapma cezasıyla; 70°'de 17–19)
const OKU_UZUN := 0.25
## Uzun yaprakta kâğıdın DIŞINDA kalan parmak ucu (kenardan dışarıda, cm) ayrıca OKU_P_UC_DIS: 0,55–0,65 inişte Hikmet'in
## sol eli yüzük ile serçe uçları alt kenarın 0,7 / 1,9 cm dışında havada kalan adayı seçebiliyordu (OKU_P_UC'la eksik
## içerilik yalnız 6/cm). Dışarıdaki uç kâğıdı tutmayan parmaktır: kesişim gibi cezalanır. Mektupta (kısa) yok: Hikmet'in sol eli serçeyi içeri almak için bileği -63°'den -80°'ye büküyordu
const OKU_P_UC_DIS := 30.0
## Uzun yaprakta kâğıdın alt ucunun elin en alt noktasının altına taşması cm başına OKU_P_ALT_TASMA (YAN2OLC alt_tasma).
## inceleme15 3yan "şiş": Nihat'ın yakın sol eli 0,35'i 0,55'e 0,3 puanla yeğliyordu (alt_tasma 2,7 → -0,2, sapma -53 → -48)
const OKU_P_ALT_TASMA := 1.0
const OKU_P_DELME := 5.0
const OKU_P_KESIT := 30.0
const OKU_P_UC := 6.0
const OKU_P_AVUC := 1.5
const OKU_BILEK_AVUC := 5.0
const OKU_BILEK_GERI := 20.0
const OKU_BILEK_YAN := 10.0
const OKU_P_BILEK := 0.3
const OKU_P_ERIM := 100.0
## Avucun yukarı bakması (avuç normalinin yatayın üstündeki açısı) OKU_AVUC_YUKARI'yı aşınca derece başına OKU_P_AVUC_YUKARI.
## inceleme14 (iki ajan 4–6/10, "tepsi"; 12 Aralık): okunan yaprak geriye yatık (yüzü göze), parmaklar arka yüzde ve avuç
## yaprağa yarı koşutken avuç 43° yukarı ve öne bakıyordu, yaprak alttan taşınıyor gibiydi. Gerçek okuyan yaprağı yan
## kenarlarından tutar, avuçlar birbirine bakar, parmaklar kenardan dolanıp arka yüze geçer (bukum 80–90°, köşe ~0)
const OKU_AVUC_YUKARI := 15.0
const OKU_P_AVUC_YUKARI := 1.0
const OKU_KARSI := 0.02
const OKU_P_KARSI := 1.5
## Seçim el başına saklanır (z["ok_sec"]); yaprağın ölçüsü OKU_SEC_PAY'dan (m), yan kenarının ortası omza göre
## OKU_SEC_YER'den (m) az kaydıysa, yüzü ve içe yönü OKU_SEC_ACI'dan az döndüyse yeniden aranmaz (yaprak ele alındığı ilk
## karede daha yerine oturmamıştı: o karenin seçimi oturmuş yaprakta bileği 25–35° fazla büküyordu). Ortak önbellek (model,
## el, ölçek, kalınlık) anahtarında ölçü 5 mm'lik, yer OKU_SEC_YER'lik, yönler 0,1'lik basamakta: basamak sınırında titreyen
## ölçü tutuşu oynatmaz
const OKU_SEC_PAY := 0.003
const OKU_SEC_YER := 0.02
const OKU_SEC_ACI := 6.0
static var _kart_kenar_bellek := {}
static var _oku_kart_bellek := {}
static var _kart_deri_bellek := {}

## kutup: okuma dalının dirsek kutbu (iskelet uzayı; bileğin düzlüğü _oku_dirsek'le ölçülür)
func _oku_kart(z: Dictionary, b: Dictionary, kit: Node3D, skel_inv: Transform3D, isr: float, kutup: Vector3) -> Array:
	var k := _yaprak(kit)
	if k.size == Vector3.ZERO:
		return []
	var xf := kit.global_transform
	var sc := kit.global_basis.get_scale()
	var ni := (k.size * sc).min_axis_index()
	if ni == 0:
		return []
	var ui := 3 - ni
	var gx := skel.global_transform
	var olc := gx.basis.get_scale().x
	var io := 1.0 / maxf(olc, 0.0001)
	var kal := k.size[ni] * sc[ni]
	Kavrama.parmak_olc(skel, b)
	# Yaprağın çerçevesi (dünya): Nw okunan yüz (göze), KMw yan kenardan içe, Uw düzlemde yukarı
	var nl := Vector3.ZERO
	nl[ni] = 1.0
	var Nw := (xf.basis * nl).normalized()
	var c_w := xf * k.get_center()
	var goz := kisi.global_position + Vector3.UP * 1.6
	if _bas_i >= 0:
		goz = gx * skel.get_bone_global_pose(_bas_i).origin
	if Nw.dot(goz - c_w) < 0.0:
		Nw = -Nw
	var KMw := -(xf.basis * Vector3.RIGHT) * isr
	KMw = (KMw - Nw * KMw.dot(Nw)).normalized()
	var ul := Vector3.ZERO
	ul[ui] = 1.0
	var Uw := xf.basis * ul
	Uw = (Uw - Nw * Uw.dot(Nw) - KMw * Uw.dot(KMw)).normalized()
	var u_is := 1.0
	if Uw.y < 0.0:
		Uw = -Uw
		u_is = -1.0
	var N := (skel_inv.basis * Nw).normalized()
	var KM := (skel_inv.basis * KMw).normalized()
	var Us := (skel_inv.basis * Uw).normalized()
	var yari_h := k.size[ui] * sc[ui] * 0.5
	var gen := k.size[0] * sc[0]
	var s_y := signf((N.cross(KM)).dot(Us) + 1e-6)
	# Yan kenarın ortası (iskelet uzayı); metre başına içe (dKM) ve başparmağın izinin inişiyle aşağı (dU) kayma
	var kenar_l := k.get_center()
	kenar_l[0] += isr * k.size[0] * 0.5
	var P0 := skel_inv * (xf * kenar_l)
	var dKM := skel_inv.basis * KMw
	var ul0 := Vector3.ZERO
	ul0[ui] = -u_is / maxf(sc[ui], 0.0001)
	var dU := skel_inv.basis * (xf.basis * ul0)
	# El başına tutuş: [parmak köklerinin bükülmesi (derece), köşe açısı (rad), başparmak izinin ortadan inişi (m),
	# [kenar içeriliği, kayma] (m)]; aranır (_oku_kart_ara) ya da saklanandan (ölçü OKU_SEC_PAY'dan az değiştiyse)
	var boy := Vector2(gen, yari_h * 2.0)
	var kim := "%s|%.4f|%.4f" % [str(b.get("id", "")), olc, kal]
	var yer := (P0 - (z["s"] as Vector3)) * olc
	var sec: Array = z.get("ok_sec", [])
	var esik := cos(deg_to_rad(OKU_SEC_ACI))
	if sec.size() != 6 or str(sec[0]) != kim or (sec[1] as Vector2).distance_to(boy) > OKU_SEC_PAY \
			or (sec[3] as Vector3).distance_to(yer) > OKU_SEC_YER or (sec[4] as Vector3).dot(N) < esik \
			or (sec[5] as Vector3).dot(KM) < esik:
		var key := "%s|%d|%d|%d,%d,%d|%d,%d,%d|%d,%d,%d" % [kim, roundi(boy.x / 0.005), roundi(boy.y / 0.005),
			roundi(yer.x / OKU_SEC_YER), roundi(yer.y / OKU_SEC_YER), roundi(yer.z / OKU_SEC_YER),
			roundi(N.x * 10.0), roundi(N.y * 10.0), roundi(N.z * 10.0), roundi(KM.x * 10.0), roundi(KM.y * 10.0), roundi(KM.z * 10.0)]
		if not _oku_kart_bellek.has(key):
			_oku_kart_bellek[key] = _oku_kart_ara(z, b, olc, kal, gen, yari_h, N, KM, Us, s_y, P0, dKM, dU, kutup,
				(skel_inv.basis * Vector3.UP).normalized())
			# Arama parmakları adayların pozlarına yazdı: seçilen poz aşağıda yeniden yazılır
			z["kv_poz"] = ""
		sec = [kim, boy, _oku_kart_bellek[key], yer, N, KM]
		z["ok_sec"] = sec
	var se: Array = sec[2]
	if se.is_empty():
		return []
	var bk: float = se[0]
	var th: float = se[1]
	var asa: float = se[2]
	var kk: Vector2 = se[3]
	var kp := Kavrama.kart_poz(b, olc, kal, true, bk)
	if z.get("kv_poz", "") != "kart_oku" or absf(float(z.get("kv_rs", -1.0)) - kal) > 0.0001 \
			or absf(float(z.get("kv_okb", -1.0)) - bk) > 0.01:
		Kavrama.parmak_yaz(skel, b, "kart_oku", kal, olc, bk)
		z["kv_poz"] = "kart_oku"
		z["kv_rs"] = kal
		z["kv_okb"] = bk
	var kn: Vector3 = kp["n"]
	var km: Vector3 = kp["m"]
	var KMf := (KM * cos(th) + Us * sin(th)).normalized()
	var R := (Basis(N, KMf, N.cross(KMf)) * Basis(kn, km, kn.cross(km)).inverse()).orthonormalized()
	var P := P0 + dU * asa + dKM * kk.x
	var hg: Transform3D = b["hg"]
	var nokta: Vector3 = (kp["nokta"] as Vector3) + kn * (kk.y * io)
	var H := P - R * (nokta - hg.origin)
	var q := (Quaternion(R) * (b["hq0"] as Quaternion)).normalized()
	z["kv_tur"] = "cimdik"
	if GameState.autotest:
		var orta := ((kp["uc_i"] as Vector3) + (kp["uc_t"] as Vector3)) * 0.5
		orta -= kn * (orta - (kp["nokta"] as Vector3)).dot(kn)
		z["kv_P"] = gx * (H + R * (orta - hg.origin))
		z["kv_A"] = Nw
		z["kv_r"] = kal * 0.5
		z["kv_t"] = Engine.get_process_frames()
		z["kv_gx"] = gx
	YakinKare.iste(kisi, "oku", 1.0)
	return [H, q]


## Okunan yaprağın kart tutuşunun araması (model, el ve yaprak ölçüsü başına bir kez; _oku_kart). Parmak köklerinin
## bükülmesi (OKU_BUKUM_ADAY; her biri Kavrama.kart_poz okuma kipinde, deri o pozda) × köşe açısı th (OKU_KOSE_EN…
## OKU_KOSE_COK, OKU_KOSE_ADIM) × başparmak izinin ortadan inişi (OKU_INIS_ORAN × yarı boy), elin ayrılığı eklenmiş
## (OKU_AYRI_*). Adayın kenar içeriliği ile kayması elin orta düzleme yakın derisinden (_kart_deri; OKU_KENAR_BASAMAK);
## aday o kenarda kalan yanlış yandaki deriden, parmak uçlarından, avuç ortasından, bilekten ve başparmağın işarete
## karşıtlığından puanlanır (OKU_P_*). Bilek: hedefteki ön kol (dirsek _oku_dirsek'ten; _oku_cimdik'in düz bileği gibi)
## ile el (bilekten orta parmağın köküne) arası avuca (+) bükülme ve başparmak yanına sapma, dinlenmedeki açılardan farkı
## (tests/_karakter/jest_kare.gd ölçüsü).
## N, KM, Us: yaprağın okunan yüzü, yan kenardan içe ve yukarı (iskelet uzayı); P0: yan kenarın ortası; dKM, dU: metre
## başına içe ve aşağı kayma. Döner: [bukum (derece), th (rad), iniş (m), Vector2(içerilik, kayma) (m)]; kart tutuşu
## hiçbir bükülmede kurulamazsa boş
func _oku_kart_ara(z: Dictionary, b: Dictionary, olc: float, kal: float, gen: float, yari_h: float,
		N: Vector3, KM: Vector3, Us: Vector3, s_y: float, P0: Vector3, dKM: Vector3, dU: Vector3, kutup: Vector3,
		yuk: Vector3) -> Array:
	var t0 := Time.get_ticks_usec()
	var io := 1.0 / maxf(olc, 0.0001)
	var hg: Transform3D = b["hg"]
	var y := str(b.get("id", "")).get_slice("|", 1)
	var gk := func(n: String) -> Vector3:
		var i := skel.find_bone(y + n)
		return skel.get_bone_global_rest(i).origin if i >= 0 else hg.origin
	# Elin dinlenmedeki çerçevesi (jest_kare._aci): h0 bilekten orta parmağın köküne, y0 serçeden işarete, v0 avuç yanı
	var h0: Vector3 = ((gk.call("Middle1") as Vector3) - hg.origin).normalized()
	var y0: Vector3 = ((gk.call("Index1") as Vector3) - (gk.call("Pinky1") as Vector3)).normalized()
	var v0 := h0.cross(y0).normalized()
	if ((gk.call("Thumb1") as Vector3) - hg.origin).dot(v0) < 0.0:
		v0 = -v0
	# Avucun yarı genişliği: işaret ile serçenin kökleri arasının yarısı
	var aw: float = (gk.call("Index1") as Vector3).distance_to(gk.call("Pinky1")) * 0.5
	var e_s := (hg.basis.orthonormalized() * (z["el_yon"] as Vector3)).normalized()
	var buk0 := rad_to_deg(atan2(-e_s.dot(v0), e_s.dot(h0)))
	var sap0 := rad_to_deg(atan2(-e_s.dot(y0), e_s.dot(h0)))
	var erim := (float(z["a"]) + float(z["b"])) * 0.99
	var s: Vector3 = z["s"]
	var ayri := 1.0 if z["yan"] == "l" else -1.0
	var pay := GOSTER_DERI_PAY * io
	var pm := GOSTER_ORTA_PAY * io
	var k_cok := OKU_KART_KAYMA * io
	var g_l := gen * io
	# Kenar basamakları (iskelet birimi, dıştan içe) ve basamak başına başparmak / öbür derinin uç yükseklikleri
	var sinir := PackedFloat32Array()
	for L: float in OKU_KENAR_BASAMAK:
		sinir.append(L * io)
	var nb := sinir.size()
	var ba := PackedFloat32Array()
	var bb := PackedFloat32Array()
	ba.resize(nb)
	bb.resize(nb)
	var kes_x := PackedFloat32Array()
	var kes_y := PackedFloat32Array()
	var en: Array = []
	var en_p := INF
	var t_dongu := 0
	var n_kesit := 0
	var uzun := maxf(gen, yari_h * 2.0) >= OKU_UZUN
	var oran_l: Array = OKU_INIS_ORAN_UZUN if uzun else OKU_INIS_ORAN
	# HIZ 44: aynı arama, elemeli (Kavrama.kh_oku_ara; GDERI_HIZ0=1: aşağıdaki)
	if Kavrama._kh_acik:
		en = Kavrama.kh_oku_ara(self, z, b, {"olc": olc, "kal": kal, "yari_h": yari_h, "N": N, "KM": KM, "Us": Us, "s_y": s_y, "P0": P0,
			"dKM": dKM, "dU": dU, "kutup": kutup, "yuk": yuk, "hg": hg, "h0": h0, "y0": y0, "v0": v0, "aw": aw, "buk0": buk0,
			"sap0": sap0, "erim": erim, "s": s, "ayri": ayri, "pay": pay, "pm": pm, "k_cok": k_cok, "g_l": g_l, "sinir": sinir,
			"uzun": uzun, "oran_l": oran_l})
		en_p = float(en[14]) if not en.is_empty() else INF
	for bk: float in ([] if Kavrama._kh_acik else OKU_BUKUM_ADAY):
		var kp := Kavrama.kart_poz(b, olc, kal, true, bk)
		if kp.is_empty():
			continue
		# Deri bu bükülmenin pozunda (orta düzleme yakın köşeler)
		Kavrama.parmak_yaz(skel, b, "kart_oku", kal, olc, bk)
		var dk := _kart_deri(b, kp, olc, "kart_oku%.0f|%.4f" % [bk, kal])
		var dr: PackedVector3Array = dk[0]
		var dz: PackedFloat32Array = dk[1]
		var db: PackedByteArray = dk[2]
		var tr: PackedVector3Array = dk[3]
		var tz: PackedFloat32Array = dk[4]
		var tmn: PackedFloat32Array = dk[5]
		var tmx: PackedFloat32Array = dk[6]
		var t1 := Time.get_ticks_usec()
		n_kesit += dr.size()
		var kn: Vector3 = kp["n"]
		var km: Vector3 = kp["m"]
		var nokta: Vector3 = kp["nokta"]
		var Bh := Basis(kn, km, kn.cross(km)).inverse()
		var uclar: PackedVector3Array = kp.get("uclar", PackedVector3Array())
		var avuc: Vector3 = (b["avuc_g"] as Vector3) - nokta
		# Başparmak işaretin yastığının karşısında değilse (bükülmenin tümünde aynı)
		var p_karsi := maxf(0.0, float(kp.get("karsi_cm", 0.0)) - OKU_KARSI * 100.0) * OKU_P_KARSI
		var xs := PackedFloat32Array()
		var ys := PackedFloat32Array()
		xs.resize(dr.size())
		ys.resize(dr.size())
		var txs := PackedFloat32Array()
		var tys := PackedFloat32Array()
		txs.resize(tr.size())
		tys.resize(tr.size())
		var th_d := OKU_KOSE_EN
		while th_d <= OKU_KOSE_COK + 0.001:
			var th := deg_to_rad(th_d + OKU_AYRI_KOSE * ayri)
			var eh := _goster_eksen_el(kp, th, s_y)
			var Mh: Vector3 = eh[0]
			var Uh: Vector3 = eh[1]
			for i in dr.size():
				xs[i] = dr[i].dot(Mh)
				ys[i] = dr[i].dot(Uh)
			for i in tr.size():
				txs[i] = tr[i].dot(Mh)
				tys[i] = tr[i].dot(Uh)
			var KMf := (KM * cos(th) + Us * sin(th)).normalized()
			var R := (Basis(N, KMf, N.cross(KMf)) * Bh).orthonormalized()
			var h := R * h0
			var nv := R * v0
			var yv := R * y0
			for oran: float in oran_l:
				var asa := (oran + OKU_AYRI_INIS * ayri) * yari_h
				var a_l := (yari_h - asa) * io
				var u_l := (yari_h + asa) * io
				# Kenar basamakları (dıştan içe): her basamakta yaprağın kapladığı yerdeki (kenardan, alt ve üst kenardan
				# GOSTER_DERI_PAY payla) başparmak derisinin en alçağı ve öbür derinin en yükseği; köşe yalnız içinde kaldığı
				# en dar basamağa yazılır, basamağın kümesi o ve daha dar basamaklarınki
				for j in nb:
					ba[j] = INF
					bb[j] = -INF
				for i in xs.size():
					if ys[i] < -a_l - pay or ys[i] > u_l + pay or xs[i] > g_l:
						continue
					var x := -xs[i] - pay
					if x >= sinir[0]:
						continue
					var j := 0
					while j + 1 < nb and x < sinir[j + 1]:
						j += 1
					if db[i] == 1:
						ba[j] = minf(ba[j], dz[i])
					else:
						bb[j] = maxf(bb[j], dz[i])
				for j in range(nb - 2, -1, -1):
					ba[j] = minf(ba[j], ba[j + 1])
					bb[j] = maxf(bb[j], bb[j + 1])
				# En dış uygun basamak: başparmak derisi düzlemin önünde, öbürü ardında (GOSTER_ORTA_PAY), kayma sınırda
				var ic := sinir[nb - 1]
				var dd := 0.0
				var delme := 0.0
				for j in nb:
					var A := ba[j] - pm
					var Bm := bb[j] + pm
					if Bm <= A and A >= -k_cok and Bm <= k_cok:
						ic = sinir[j]
						dd = clampf(clampf(0.0, Bm, A), -k_cok, k_cok)
						delme = 0.0
						break
					if j == nb - 1:
						dd = clampf((A + Bm) * 0.5 if Bm > A else clampf(0.0, Bm, A), -k_cok, k_cok)
						delme = maxf(0.0, Bm - A) + maxf(0.0, -k_cok - A) + maxf(0.0, Bm - k_cok)
				# Derinin o kaymadaki orta düzlemi kestiği yerler (başparmak ile avucun arasındaki ağ dahil): yan kenar dıştaki
				# kesişimlerin GOSTER_DERI_PAY dışında (_kart_kenar gibi); kes: yaprağın içinde ya da kenarlarına paydan yakın
				# kalan en derin kesişim, pay eklenmiş (kenarda kesen pay kadar sayılır). Ölçü dinlenmedeki elin derisinden,
				# oyunda bilek bükülünce başparmak kökünün derisi birkaç mm kayar: Hikmet mektupta (sol el, kenar en dar
				# basamakta) aramada alt köşenin 0,5 mm'den az içinden geçen başparmak kökü oyunda köşeyi kesiyordu (KESISIM
				# 0,3 cm, L_Thumb1)
				var ic_k := ic
				var kes := 0.0
				for ti in tmn.size():
					if tmn[ti] >= dd or tmx[ti] < dd:
						continue
					var t := ti * 3
					for e in 3:
						var i0 := t + e
						var i1 := t + (e + 1) % 3
						if (tz[i0] < dd) == (tz[i1] < dd):
							continue
						var f := (tz[i0] - dd) / (tz[i0] - tz[i1])
						var qx := lerpf(txs[i0], txs[i1], f)
						var qy := lerpf(tys[i0], tys[i1], f)
						if qy < -a_l - pay or qy > u_l + pay:
							continue
						if qx < 0.0:
							ic_k = minf(ic_k, -qx - pay)
						kes_x.append(qx)
						kes_y.append(qy)
				ic = maxf(ic_k, sinir[nb - 1])
				for i in kes_x.size():
					kes = maxf(kes, minf(minf(kes_x[i] + ic, g_l - ic - kes_x[i]), minf(kes_y[i] + a_l, u_l - kes_y[i])) + pay)
				kes_x.clear()
				kes_y.clear()
				# Parmak uçları kenarlardan en az OKU_UC_IC içeride (uzun yaprakta dışarıdaki uç ayrıca OKU_P_UC_DIS)
				var uc := 0.0
				var uc_dis := 0.0
				for u: Vector3 in uclar:
					var ux := (u - nokta).dot(Mh) + ic
					var uy := (u - nokta).dot(Uh)
					var kenar := minf(minf(ux, g_l - ux), minf(uy + a_l, u_l - uy))
					uc += maxf(0.0, OKU_UC_IC * io - kenar)
					if uzun:
						uc_dis += maxf(0.0, -kenar)
				# Avuç ortası yan ya da alt kenarın avuç yarı genişliği kadar dışında
				var av := maxf(0.0, minf(avuc.dot(Mh) + ic + aw, avuc.dot(Uh) + a_l + aw))
				# Bilek: hedefteki ön kol (dirsekten bileğe) elin çerçevesinde, dinlenmeden farkı
				var H := P0 + dU * asa + dKM * (ic * olc) - R * (nokta + kn * dd - hg.origin)
				var d := (H - _oku_dirsek(z, H, kutup)).normalized()
				var buk := rad_to_deg(atan2(-d.dot(nv), d.dot(h))) - buk0
				var sap := rad_to_deg(atan2(-d.dot(yv), d.dot(h))) - sap0
				var bil := maxf(0.0, buk - OKU_BILEK_AVUC) + maxf(0.0, -buk - OKU_BILEK_GERI) + maxf(0.0, absf(sap) - OKU_BILEK_YAN)
				var a_yuk := rad_to_deg(asin(clampf(nv.normalized().dot(yuk), -1.0, 1.0)))
				# Uzun yaprakta kâğıdın alt ucunun elin en alt noktasının (bilek, parmak kemikleri) altına taşması
				var tasma := 0.0
				if uzun:
					var w_alt := (hg.origin - nokta).dot(Uh)
					for q: Vector3 in (kp["parmak"] as PackedVector3Array):
						w_alt = minf(w_alt, (q - nokta).dot(Uh))
					tasma = maxf(0.0, w_alt + a_l)
				var p := (delme * olc * 1000.0 * OKU_P_DELME + (kes * OKU_P_KESIT + uc * OKU_P_UC + uc_dis * OKU_P_UC_DIS + tasma * OKU_P_ALT_TASMA + av * OKU_P_AVUC) * olc * 100.0 + bil * OKU_P_BILEK
					+ maxf(0.0, a_yuk - OKU_AVUC_YUKARI) * OKU_P_AVUC_YUKARI + p_karsi + (OKU_P_ERIM if (H - s).length() > erim else 0.0))
				if p < en_p:
					en_p = p
					en = [bk, th, asa, Mh, Uh, delme * olc, uc * olc, av * olc, buk, sap, ic * olc, kp, dd * olc, kes * olc]
			th_d += OKU_KOSE_ADIM
		t_dongu += Time.get_ticks_usec() - t1
	if en.is_empty():
		return []
	# Kenar içeriliği ve kayma kazananın derisinden (o kenarda ve kaymada başparmak önde, öbür deri arkada)
	var kk := Vector2(float(en[10]), float(en[12]))
	if GameState.autotest:
		print("GDERI_OKUKART %s bukum=%.0f kose=%.0f inis=%.3f ic=%.3f kayma=%.4f delme=%.1fmm kes=%.1fcm uc=%.1fcm avuc=%.1fcm bilek=%.0f sapma=%.0f puan=%.2f ms=%.1f (aday %.1f, deri %d)" % [
			str(b.get("id", "")), float(en[0]), rad_to_deg(float(en[1])), float(en[2]), kk.x, kk.y,
			float(en[5]) * 1000.0, float(en[13]) * 100.0, float(en[6]) * 100.0, float(en[7]) * 100.0, float(en[8]), float(en[9]), en_p,
			(Time.get_ticks_usec() - t0) / 1000.0, t_dongu / 1000.0, n_kesit])
	return [en[0], en[1], en[2], kk]


func kart_deri_var(b: Dictionary, olc: float, tur: String) -> bool:
	return _kart_deri_bellek.has("%s|%.4f|%s" % [str(b.get("id", "")), olc, tur])


## Elin derisinin (_el_derisi; parmaklar o anki pozda) kart_poz'un orta düzlemine (n, başparmağın izinden geçen) yakın
## köşeleri ve üçgenleri, izden göreli (elin dinlenme çerçevesinde). Köşeler: başparmağınkiler düzlemin en çok
## OKU_KART_KAYMA + GOSTER_ORTA_PAY önüne, öbürleri ardına kadar (daha uzaktakiler hiçbir kaymada yanlış yanda kalmaz),
## düzleme OKU_KART_Z'den yakın (yenin ele az bağlı uzak köşeleri sayılmaz). Üçgenler: köşeleri düzleme OKU_KART_Z'den yakın,
## o kayma aralığında düzlemi kesebilenler (üçer köşe). Döner: [köşeler, düzleme uzaklık, başparmak mı (1/0), üçgen
## köşeleri, düzleme uzaklıkları, üçgen başına en alçak ve en yüksek]. Model, el, ölçek ve poz türü başına bir kez (el o
## pozdayken; tur pozu belirleyen her şeyi taşır: kart_poz'un pozu yaprağın kalınlığına da bağlı)
func _kart_deri(b: Dictionary, kp: Dictionary, olc: float, tur: String) -> Array:
	var key := "%s|%.4f|%s" % [str(b.get("id", "")), olc, tur]
	if _kart_deri_bellek.has(key):
		return _kart_deri_bellek[key]
	if Kavrama._kh_acik:
		_kart_deri_bellek[key] = Kavrama.kh_kart_deri(self, b, kp, olc, tur, OKU_KART_KAYMA, GOSTER_ORTA_PAY, OKU_KART_Z)
		return _kart_deri_bellek[key]
	var io := 1.0 / maxf(olc, 0.0001)
	var kn: Vector3 = kp["n"]
	var P: Vector3 = kp["nokta"]
	var deri := _el_derisi(b)
	var dv: PackedVector3Array = deri["v"]
	var dt: PackedByteArray = deri["t"]
	var tri: PackedInt32Array = deri["u"]
	var sinir := (OKU_KART_KAYMA + GOSTER_ORTA_PAY) * io
	var uzak := OKU_KART_Z * io
	var hz := PackedFloat32Array()
	hz.resize(dv.size())
	var r := PackedVector3Array()
	var zs := PackedFloat32Array()
	var bs := PackedByteArray()
	for i in dv.size():
		var q := dv[i] - P
		var z := q.dot(kn)
		hz[i] = z
		var bas := dt[i] == 1
		if absf(z) > uzak or (bas and z > sinir) or (not bas and z < -sinir):
			continue
		r.append(q)
		zs.append(z)
		bs.append(1 if bas else 0)
	var tr := PackedVector3Array()
	var tz := PackedFloat32Array()
	var tmn := PackedFloat32Array()
	var tmx := PackedFloat32Array()
	for t in range(0, tri.size(), 3):
		var z0 := hz[tri[t]]
		var z1 := hz[tri[t + 1]]
		var z2 := hz[tri[t + 2]]
		var mn := minf(z0, minf(z1, z2))
		var mx := maxf(z0, maxf(z1, z2))
		if maxf(-mn, mx) > uzak or mn > sinir or mx < -sinir:
			continue
		for e in 3:
			tr.append(dv[tri[t + e]] - P)
			tz.append(hz[tri[t + e]])
		tmn.append(mn)
		tmx.append(mx)
	var sonuc := [r, zs, bs, tr, tz, tmn, tmx]
	_kart_deri_bellek[key] = sonuc
	return sonuc


## Kart tutuşunda (okunan yaprak, gösterilen yaprağın yan tutuşu) kenardan içerilik ve normal boyunca kayma (m):
## [içerilik, kayma (+ başparmak yanı)]. Elin kart pozundaki derisinden (_el_derisi; kart_poz'un çerçevesinde x içe Mh,
## y kenar boyunca yukarı Uh, z kn): kâğıdın kapladığı yerde (x > −içerilik, y ∈ [−alt, üst]) başparmak derisi orta
## düzlemin kendi yanında, öbürü öbür yanında (_goster_alt_olc gibi); kenar, derinin orta düzlemi kestiği yerlerin dışında.
## Model, ölçek, kalınlık ve çerçeve başına bir kez
func _kart_kenar(b: Dictionary, kp: Dictionary, olc: float, kal: float, alt: float, ust: float, Mh: Vector3, Uh: Vector3) -> Vector2:
	var key := "%s|%.4f|%.4f|%.3f|%.3f|%.2f,%.2f,%.2f|%.2f,%.2f,%.2f|%s" % [str(b.get("id", "")), olc, kal, alt, ust,
		Mh.x, Mh.y, Mh.z, Uh.x, Uh.y, Uh.z, str(kp.get("kip", ""))]
	if _kart_kenar_bellek.has(key):
		return _kart_kenar_bellek[key]
	var t0 := Time.get_ticks_usec()
	var io := 1.0 / maxf(olc, 0.0001)
	var kn: Vector3 = kp["n"]
	var P: Vector3 = kp["nokta"]
	var deri := _el_derisi(b)
	var dv: PackedVector3Array = deri["v"]
	var dt: PackedByteArray = deri["t"]
	var tri: PackedInt32Array = deri["u"]
	var vx := PackedVector3Array()
	vx.resize(dv.size())
	for i in dv.size():
		var r := dv[i] - P
		vx[i] = Vector3(r.dot(Mh), r.dot(Uh), r.dot(kn))
	var a_l := alt * io
	var u_l := ust * io
	var pay := GOSTER_DERI_PAY * io
	var pm := GOSTER_ORTA_PAY * io
	var ic := OKU_KENAR_EN_COK * io
	var d := 0.0
	for tur in 2:
		var A := INF
		var Bm := -INF
		for i in vx.size():
			var q := vx[i]
			if q.x <= -ic or q.y < -a_l or q.y > u_l:
				continue
			if dt[i] == 1:
				A = minf(A, q.z - pm)
			else:
				Bm = maxf(Bm, q.z + pm)
		d = clampf(0.0, Bm, A) if Bm <= A else (A + Bm) * 0.5
		d = clampf(d, -GOSTER_KAYMA * io, GOSTER_KAYMA * io)
		ic = OKU_KENAR_EN_COK * io
		for t in range(0, tri.size(), 3):
			var kes: Array = []
			for e in 3:
				var p0 := vx[tri[t + e]]
				var p1 := vx[tri[t + (e + 1) % 3]]
				if (p0.z < d) != (p1.z < d):
					kes.append(p0.lerp(p1, (p0.z - d) / (p0.z - p1.z)))
			if kes.size() < 2:
				continue
			for j in 5:
				var q: Vector3 = (kes[0] as Vector3).lerp(kes[1], j / 4.0)
				if q.x < 0.0 and q.y > -a_l and q.y < u_l:
					ic = minf(ic, -q.x - pay)
		ic = maxf(ic, OKU_KENAR_EN * io)
	var sonuc := Vector2(clampf(ic * olc, OKU_KENAR_EN, OKU_KENAR_EN_COK), d * olc)
	_kart_kenar_bellek[key] = sonuc
	if GameState.autotest:
		print("GDERI_KARTKENAR %s ic=%.3f kayma=%.4f ms=%.1f" % [str(b.get("id", "")), sonuc.x, sonuc.y,
			(Time.get_ticks_usec() - t0) / 1000.0])
	return sonuc


## Okuma çimdiğinde dirseğin IK'daki yeri (_ik'in kutuplu dalı; kol _son_ic'teki gibi erime göre en çok UZAT_EN uzar)
func _oku_dirsek(z: Dictionary, h: Vector3, kutup: Vector3) -> Vector3:
	var s: Vector3 = z["s"]
	var to := h - s
	var k := clampf(to.length() / ((z["a"] + z["b"]) * 0.995), 1.0, UZAT_EN)
	var a: float = z["a"] * k
	var b: float = z["b"] * k
	var d := clampf(to.length(), absf(a - b) + 0.001, a + b - 0.0005)
	var u := to.normalized()
	var ca := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var p := kutup - u * kutup.dot(u)
	return s + u * ca * a + p.normalized() * sqrt(1.0 - ca * ca) * a


func _kavra_son(z: Dictionary, b: Dictionary, P: Vector3, A: Vector3, fd: Vector3, r_s: float, olc: float, n_ist: Vector3, pole: Vector3) -> Array:
	var h := Kavrama.el_hedef(b, P, A, fd, r_s, olc, n_ist)
	# Yassı eşya (Kavrama "duz" dalı, tepsi/tabak): düz el; bayrak her karede o dalda yeniden konur
	var poz := "yassi" if bool(z.get("kv_yassi", false)) else "guc"
	z["kv_yassi"] = false
	# Parmak pozu yalnız tutuş (yarıçap) değişince (KARAR 7)
	if z.get("kv_poz", "") != poz or absf(float(z.get("kv_rs", -1.0)) - r_s) > 0.0005:
		Kavrama.parmak_yaz(skel, b, poz, r_s, olc)
		z["kv_poz"] = poz
		z["kv_rs"] = r_s
	if GameState.autotest:
		z["kv_P"] = skel.global_transform * P
		z["kv_A"] = (skel.global_basis * A).normalized()
		z["kv_r"] = r_s * olc
		z["kv_t"] = Engine.get_process_frames()
		z["kv_gx"] = skel.global_transform
		z["kv_q"] = h[1]
		z["kv_H"] = h[0]
	return [h[0], h[1], pole]


## G27 (G25b denetimi 2, "kürek sapı ellerde değil"): iki elle tutulan aletler (Items "two": kürek, süpürge, tokmak,
## barut kepçesi, manivela) kişinin KÖKÜNÜN çocuğudur, dirseğin değil: Rig bunları "eldeki eşya" saymaz (DÜZELTME 8).
## Üst el aletin kökünde (avucun ortası), alt el sapta Items._grip2_point'te; sap avuçtan geçer, başparmak işe doğru.
const IKI_EL_R := 0.02

func _iki_el(z: Dictionary, el: Node3D, skel_inv: Transform3D) -> Array:
	var b: Dictionary = z.get("kv_b", {})
	if b.is_empty():
		return []
	var n := kisi.get_child_count()
	if z.get("ie_n", -1) != n:
		z["ie_n"] = n
		z["ie_t"] = null
		for c in kisi.get_children():
			if c is Node3D and str(c.get_meta("tool_mode", "")) == "two":
				z["ie_t"] = c
	var t = z["ie_t"]
	# Alet başkasına geçtiyse (çocuk sayısı aynı kalabilir) önbellek eskimiştir
	if t == null or not is_instance_valid(t) or (t as Node3D).get_parent() != kisi or not (t as Node3D).is_visible_in_tree():
		if t != null:
			z["ie_n"] = -1
		return []
	var tn := t as Node3D
	var ust := "l" if bool(tn.get_meta("tool_left", false)) else "r"
	if z["yan"] == ust:
		_iki_el_on(tn)
	var Pw := tn.global_position
	if z["yan"] != ust:
		var arm: Node3D = z["piv"][0]
		Pw = Items._grip2_point(tn, arm.global_position)
	var olc := skel.global_transform.basis.get_scale().x
	z["kv_tur"] = "iki_el"
	var A := (skel_inv.basis * tn.global_basis.z).normalized()
	var fd := (skel_inv.basis * (el.global_basis * Vector3.DOWN)).normalized()
	# G38: parmaklar görünen sapın o noktadaki kalınlığına kapanır, avuç sapın kendi ortasına oturur (tek 2 cm'di)
	var r_ie := IKI_EL_R
	var sl: Array = tn.get_meta("gderi_silah", [])
	if not sl.is_empty() and is_instance_valid(sl[0]):
		var ks := Kavrama.kesit(sl[0], "arac_" + str(tn.get_meta("tool_kind", "")), tn.to_local(Pw).z)
		if not ks.is_empty():
			Pw = tn.global_transform * (ks[0] as Vector3)
			r_ie = float(ks[1]) * tn.global_basis.z.length()
	return _kavra_son(z, b, skel_inv * Pw, A, fd, r_ie / olc, olc, Vector3.ZERO, Vector3.ZERO)


## Öne eğilen kişide (süpürür, kazar) sapın üst ucu bebeğin ince karnına göre 26 cm önde sabitti: modelin karnı onu ve iki eli
## yutuyor, süpürge kadının önünde tek başına duruyordu (31o, 42b). Karnın o anki önü ölçülür, uç onun önünde kalır (Items okur)
const IKI_EL_PAY := 0.065
var _ie_kemik := -2

func _iki_el_on(tn: Node3D) -> void:
	if _grest.is_empty():
		return
	if _ie_kemik == -2:
		_ie_kemik = -1
		for a in ["Spine01", "Waist", "Spine02", "Hip"]:
			if _ie_kemik < 0:
				_ie_kemik = skel.find_bone(a)
	if _ie_kemik < 0:
		return
	var kb := kisi.global_transform
	var olc := kb.basis.y.length()
	var ileri := kb.basis.z.normalized()
	var gx := skel.global_transform
	var kalca := gx * (_grest[_hip_i] as Transform3D).origin
	var y := kb.origin.y + 1.0 * olc
	var on := _karin_on("iki_el", AABB(Vector3(-1.0e4, y - 0.12, -1.0e4), Vector3(2.0e4, 0.24, 2.0e4)), kb.basis.x.normalized(), ileri, kalca)
	if on < 0.0:
		return
	var P := gx.affine_inverse() * (Vector3(kalca.x, y, kalca.z) + ileri * on)
	var gz := kisi.to_local(gx * (skel.get_bone_global_pose(_ie_kemik) * (_grest[_ie_kemik] as Transform3D).affine_inverse() * P)).z + IKI_EL_PAY / olc
	var eski: float = tn.get_meta("tool_on_z", gz)
	tn.set_meta("tool_on_z", clampf(lerpf(eski, gz, 0.15), 0.0, 0.62))


## G38 TÜFEK (Soldier "handgun", Gunner): tüfek kişinin KÖKÜNÜN çocuğu ve bebeğin omuz yerinde duruyordu; modelin omzu, kolu
## başka yerde olduğundan tüfek göğsün önünde havada, eller boşta kalıyordu. Dipçik modelin omzuna dayanır (tüfeğin durduğu
## yandaki omuz), o yandaki el kabzayı üstten, öbür el ön kundağı alttan kavrar. Yön tüfeğin kendi yönü (nişan aynı).
## "tufek" meta'sı (Blades.tufek): [dipçik, kabza, ön kundak] yerel z. Yeni tüfek (çakmaklı, süngülü) yalnız bu işaretle tutulur: kalınlık
## modelden ölçülür. Aynı ölçülü iki ayrı model varsa "tufek_ad" ile ayrılır. GDERI_TUFEK0=1: eski yol
static var TUFEK := not OS.has_environment("GDERI_TUFEK0")
var _tuf: Node3D = null
var _tuf_n := -1

func _tufek() -> Node3D:
	if not TUFEK:
		return null
	var n := kisi.get_child_count()
	if n != _tuf_n or (_tuf != null and not is_instance_valid(_tuf)):
		_tuf_n = n
		_tuf = null
		for c in kisi.get_children():
			if c is Node3D and c.has_meta("tufek"):
				_tuf = c
	if _tuf == null or _tuf.get_parent() != kisi or not _tuf.is_visible_in_tree():
		return null
	return _tuf


func _tufek_el(z: Dictionary, skel_inv: Transform3D) -> Array:
	var b: Dictionary = z.get("kv_b", {})
	var g := _tufek()
	if g == null or b.is_empty():
		return []
	var m: Array = g.get_meta("tufek")
	var gx := skel.global_transform
	var bx := g.global_basis.x.normalized()
	var by := g.global_basis.y.normalized()
	var bz := g.global_basis.z.normalized()
	# Dipçiğin omzu: bebeğin tüfeği koyduğu yan (yerel x işareti)
	var x0: float = g.get_meta("tufek_x", g.position.x)
	g.set_meta("tufek_x", x0)
	var kx := kisi.global_basis.x.normalized() * signf(x0)
	var omz: Vector3 = Vector3.ZERO
	var dip_yan := ""
	var en := -INF
	for q: Dictionary in _zincir:
		if q["tur"] == "kol":
			var p: Vector3 = gx * (q["s"] as Vector3)
			if p.dot(kx) > en:
				en = p.dot(kx)
				omz = p
				dip_yan = q["yan"]
	var olc := gx.basis.get_scale().x
	var kol := (float(z["a"]) + float(z["b"])) * olc
	if Engine.get_process_frames() != int(g.get_meta("tufek_t", -1)):
		g.set_meta("tufek_t", Engine.get_process_frames())
		# Dipçik omuz başının iç yanında, önünde ve biraz üstünde (yanak kundakta)
		g.global_position = omz - kx * 0.07 * kol + by * 0.045 * kol + bz * (0.12 * kol - float(m[0]) * g.scale.z)
	var kabza: bool = z["yan"] == dip_yan
	var zl: float = m[1] if kabza else m[2]
	var P := g.global_transform * Vector3(0, 0, zl)
	var r := 0.026
	var ks := Kavrama.kesit(g, "tufek%s%s" % [g.get_meta("tufek_ad", ""), m], zl, true)      # omuz yüksekliği iki kez ekleniyordu: tüfekçinin elleri başının üstündeydi
	if not ks.is_empty():
		P = g.global_transform * (ks[0] as Vector3)
		r = float(ks[1]) * g.global_basis.z.length()
	z["kv_tur"] = "iki_el"
	# Kabza eli arkadan-üstten (avuç içe-aşağı), ön el alttan (avuç yukarı); dirsekler aşağıda
	var omuz_w: Vector3 = gx * (z["s"] as Vector3)
	var fd := (P - (omuz_w - by * 0.5 * kol)).normalized()
	var n_ist := (-kx * 0.9 - by * 0.3) if kabza else (by * 1.0 + kx * 0.25)
	if not kabza:
		fd = (kx * 0.75 + bz * 0.55 + by * 0.15).normalized()
	var pole := skel_inv.basis * ((kx * 0.55 if kabza else -kx * 0.15) - by)
	return _kavra_son(z, b, skel_inv * P, (skel_inv.basis * bz).normalized(), (skel_inv.basis * fd).normalized(), r / olc, olc,
		(skel_inv.basis * n_ist).normalized(), pole)


## G38 TEMAS (Stage.grip, Stage.grip_hold): iten, çeken, kapı açan, bilek yakalayan, gülle taşıyan. Bebeğin eli noktaya IK ile gidiyor,
## modelin kolu yalnız bebeğin açılarını alıyordu: 2'de kadırgayı itenlerin elleri kirişin 20 cm üstünde havadaydı. Tutulan çubuk
## (Rig.temas) avuca oturur, parmaklar kalınlığına kapanır. İten elde bilek geriye bükük, avuç çubuğun arkasında; çekende avuç üstte.
## Dirsek aşağıda, biraz dışta. Kol yetmiyorsa el noktaya doğru uzanır, kavramaz. GDERI_TEMAS0=1: eskisi
static var TEMAS := not OS.has_environment("GDERI_TEMAS0")
const TEMAS_ERIM := 1.0      # kol boyunun bu katından uzaktaki nokta kavranmaz
const TEMAS_IT := Vector2(0.72, 0.7)      # iten elin parmak yönü: ön kol, yukarı

## [hedef, dirsek kutbu] ya da [hedef, dirsek kutbu, el dönüşü] (iskelet uzayı); tutmuyorsa boş
func _temas_el(z: Dictionary, skel_inv: Transform3D) -> Array:
	var b: Dictionary = z.get("kv_b", {})
	var t: Array = rig.temas[0 if z["yan"] == "l" else 1]
	if b.is_empty() or t.is_empty() or Engine.get_process_frames() - int(t[5]) > 1:
		return []
	var P: Vector3 = t[1]
	var A: Vector3 = t[2]
	var N: Vector3 = t[4]
	if t[0] != null:
		if not is_instance_valid(t[0]) or not (t[0] as Node3D).is_inside_tree():
			return []
		var fx := (t[0] as Node3D).global_transform
		P = fx * P
		A = fx.basis * A
		N = fx.basis * N
	var gx := skel.global_transform
	var olc := gx.basis.get_scale().x
	var kx := kisi.global_basis.orthonormalized()
	var omuz: Vector3 = gx * (z["s"] as Vector3)
	var dis := kx.x * signf((omuz - kisi.global_position).dot(kx.x))
	var pole := skel_inv.basis * (dis * 0.45 - Vector3.UP)
	var r: float = t[3]
	var kol := (float(z["a"]) + float(z["b"])) * olc
	var uz := P.distance_to(omuz)
	if uz - r > kol * TEMAS_ERIM:
		return [skel_inv * (omuz + (P - omuz).normalized() * kol * 0.98), pole]
	var Ps := skel_inv * P
	var fd := (gx.basis * (Ps - _oku_dirsek(z, Ps, pole))).normalized()
	if t[6]:
		fd = (fd * TEMAS_IT.x + Vector3.UP * TEMAS_IT.y).normalized()
		if N == Vector3.ZERO:
			N = kx.z
	if N == Vector3.ZERO:      # dikey çubuk iki yandan, avuçlar birbirine bakarak; yatay olan üstten
		N = kx.z * 0.5 - dis * 0.75 if absf(A.normalized().y) > 0.75 else -Vector3.UP * 0.8 - dis * 0.6
	N = N.normalized()
	if A.length() < 0.001:
		A = (fd - N * fd.dot(N)).cross(N)
		if A.length() < 0.05:
			A = kx.x
	A = A.normalized()
	z["kv_tur"] = "temas"
	var h := _kavra_son(z, b, Ps, (skel_inv.basis * A).normalized(), (skel_inv.basis * fd).normalized(), r / olc, olc,
			(skel_inv.basis * N).normalized(), pole)
	return [h[0], pole, h[1]]


## G38 HALAT (Soldier "haul": 28o kızağı çeken bölük, kadırga kızağının halatçıları ve frencileri, 37o kancacıları): bebeğin
## eli halata gidiyordu (Soldier._grip_rope) ama modelin kolu yalnız bebeğin kol açılarını alıyordu: halat ellerin bir karış
## yanından, altından geçiyordu. İki el halatın üstünde: halata uzak omuzun eli önde (yüke doğru), öbürü kalçanın yanında,
## yumruklar arası en az HALAT_ARA; avuçlar içe, başparmaklar yüke doğru, dirsekler aşağıda. Kol yetmiyorsa el halata doğru
## uzanır, kavramaz. GDERI_HALAT0=1: eskisi
const HALAT_R := 0.03
const HALAT_ON := 0.62      # öndeki elin omuz ortasından yüke doğru uzaklığı (kol boyu payı)
static var HALAT_ARKA := 0.33
const HALAT_ARA := 0.16     # iki yumruk arası en az (m)
const HALAT_ERIM := 0.96
## Dirsek kutbu [dışa, aşağı]: öndeki ve arkadaki kol. Arkadaki dirsek dışa-yukarı kalkar: halat kolla gövdenin arasından
## geçer (aşağıdayken yenin içinden geçiyordu: 2–6 cm; şimdi 7–14 cm, tests/_k38/halat.tscn kutup=1)
static var HALAT_KUTUP := [Vector2(0.45, 1.0), Vector2(1.0, -0.8)]
## Kör tur 28o ("çekme eforu yok, dirsek kanat gibi, iki el karında üst üste"): öndeki kol yüke uzanır, arkadaki el kalçada, dirseği
## halatın dışından GERİYE gider (kutup: dışa, aşağı, geri). GDERI_HALATCEK0=1: eskisi
static var HALAT_CEK := not OS.has_environment("GDERI_HALATCEK0")
static var HALAT_KUTUP3 := [Vector3(0.45, 1.0, 0.0), Vector3(0.8, 0.4, 1.1)]
static var HALAT_ON2 := 0.82
static var HALAT_ARKA2 := 0.2
static var HALAT_ARA2 := 0.26
## GOZ_K43_KOL2 md. 1: çekiş gövdesinde (Soldier._cekis_govde) öndeki kol yüke neredeyse düz (HALAT_DUZ × kol), arkadaki el omzunun
## altında, kalçanın önünde (HALAT_KALCA); dirsekler gövdeye yakın: öndeki aşağıda, arkadaki geride. Eller arası 45–60 cm
static var HALAT_DUZ := 0.97
static var HALAT_KALCA := 0.2
static var HALAT_CAPRAZ := 0.22      # halatın avuçta çaprazlığı en çok (rad); 0,3 iken yeniçerinin sol serçe ucu halattan 1,2 cm açıktı (28o, 37o, 2)
static var HALAT_KUTUP4 := [Vector3(0.1, 1.0, 0.0), Vector3(-0.4, 0.75, 1.0)]      # arkadaki dirsek gövdenin yanında: halat ön kolun dışından geçer

## Çekişte halat gövdenin önünden geçer: modelin göbeğinin gövde ekseninden önü (m, gövde uzayı), halatın yükseklik bandında. Model
## başına bir kez ölçülür (Soldier._cekis_govde gövdeyi halattan bu kadar açar)
static var _gobek := {}

func hazir_mi() -> bool:
	return skel != null and not _grest.is_empty()


## Omuzdan bileğe kol boyu (m): bölüm, elle tutulacak şeye ne kadar yaklaşacağını modelden okur
func kol_boyu() -> float:
	if skel == null or _grest.is_empty():
		return 0.52
	var o: Array[Vector3] = []
	for a in ["R_Upperarm", "R_Forearm", "R_Hand"]:
		o.append((_grest[skel.find_bone(a)] as Transform3D).origin)
	return (o[0].distance_to(o[1]) + o[1].distance_to(o[2])) * skel.global_transform.basis.get_scale().x


func gobek_on(y: float) -> float:
	if skel == null or _grest.is_empty():
		return 0.16      # model henüz kurulmadı
	if not _gobek.has(ad):
		var gb := rig.body.global_transform.affine_inverse() * skel.global_transform
		var kalca := gb * (_grest[_hip_i] as Transform3D).origin
		var en := _karin_on("cekis", AABB(Vector3(-1, y - 0.12, -1), Vector3(2, 0.32, 2)), Vector3.RIGHT, Vector3.BACK, kalca, gb)
		_gobek[ad] = en + kalca.z if en > 0.0 else 0.16
	return _gobek[ad]


func _halat_var() -> bool:
	return Soldier.HALAT and kisi is Soldier and (kisi as Soldier).pose == "haul" and (kisi as Soldier).rope.size() >= 2


## [hedef, dirsek kutbu] ya da [hedef, dirsek kutbu, el dönüşü] (iskelet uzayı)
func _halat_tut(z: Dictionary, skel_inv: Transform3D) -> Array:
	var b: Dictionary = z.get("kv_b", {})
	var par := kisi.get_parent_node_3d()
	var ip: Array = (kisi as Soldier).rope
	var a: Vector3 = par.to_global(ip[0]) if par else ip[0]
	var ab: Vector3 = (par.to_global(ip[1]) if par else ip[1]) - a
	var ln := ab.length()
	if b.is_empty() or ln < 0.05:
		return []
	var gx := skel.global_transform
	var olc := gx.basis.get_scale().x
	var u := ab / ln      # yükten serbest uca
	var by := Vector3.UP
	var bx := kisi.global_basis.x.normalized()
	var om := {}
	var orta := Vector3.ZERO
	for q: Dictionary in _zincir:
		if q["tur"] == "kol":
			om[q["yan"]] = gx * (q["s"] as Vector3)
			orta += (om[q["yan"]] as Vector3) * 0.5
	if om.size() < 2:
		return []
	var uzak := func(p: Vector3) -> float: return (p - a - u * (p - a).dot(u)).length()
	var obur := "l" if z["yan"] == "r" else "r"
	var onde: bool = uzak.call(om[z["yan"]]) > uzak.call(om[obur])
	var kol := (float(z["a"]) + float(z["b"])) * olc
	var t0 := (orta - a).dot(u)
	var on_k := HALAT_ON2 if HALAT_CEK else HALAT_ON
	var ara := HALAT_ARA2 if HALAT_CEK else HALAT_ARA
	var t := t0 - kol * (on_k if onde else HALAT_ARKA2 if HALAT_CEK else HALAT_ARKA)
	# Kolun yetiştiği aralık (halatın omza en yakın noktasının iki yanı); öndeki el kısalırsa arkadaki de geriye çekilir
	var ben: Vector3 = om[z["yan"]]
	var dik: float = uzak.call(ben)
	var erim := kol * HALAT_ERIM
	var s0 := (ben - a).dot(u)
	var yarim := sqrt(maxf(erim * erim - dik * dik, 0.0))
	if onde:
		t = maxf(t, s0 - yarim)
	else:
		var ob: Vector3 = om[obur]
		var od: float = uzak.call(ob)
		var ot := maxf(t0 - kol * on_k, (ob - a).dot(u) - sqrt(maxf(erim * erim - od * od, 0.0)))
		t = clampf(maxf(t, ot + ara), s0 - yarim, s0 + yarim)
	var govde := HALAT_CEK and Soldier.HALAT_GOVDE
	if govde:
		if onde:
			t = s0 - sqrt(maxf(kol * kol * HALAT_DUZ * HALAT_DUZ - dik * dik, 0.0))
		else:
			t = clampf(s0 - HALAT_KALCA, s0 - yarim, s0 + yarim)
	var P := a + u * clampf(t, 0.0, ln)
	var yan := bx if (ben - orta).dot(bx) > 0.0 else -bx
	var ku: Vector2 = HALAT_KUTUP[0 if onde else 1]
	var pole := skel_inv.basis * (yan * ku.x - by * ku.y)
	if HALAT_CEK:
		var k3: Vector3 = (HALAT_KUTUP4 if govde else HALAT_KUTUP3)[0 if onde else 1]
		var dy := yan - u * yan.dot(u)
		pole = skel_inv.basis * ((dy.normalized() if dy.length() > 0.05 else yan) * k3.x - by * k3.y + u * k3.z)
	# Yük salınırken bir karelik erim aşımı eli halattan koparmasın: tutan el kolun uzayabildiği yere dek tutar
	if P.distance_to(ben) > (kol * UZAT_EN if z.get("halat_y", 0.0) != 0.0 else maxf(erim, kol * HALAT_DUZ if govde else 0.0) + 0.02):
		z["halat_y"] = 0.0
		return [skel_inv * (ben + (P - ben).normalized() * erim), pole]
	z["kv_tur"] = "halat"
	# El yönü: parmaklar ön kolun ucunda (gerçek dirsekten), avuç aşağı ve içe. Eskiden dirsek yerine omzun altı alınıyordu: arka
	# elde halata çok yakın, yön karesi karesine işaret değiştirip eli 180° döndürüyordu (kör tur 28o azap2-5). Seçilen yön korunur
	var Ps := skel_inv * P
	var As := (skel_inv.basis * -u).normalized()
	var fd := (Ps - _oku_dirsek(z, Ps, pole)).normalized()
	var ni := (skel_inv.basis * (-(yan - u * yan.dot(u)) - by * 0.8)).normalized()
	var uyum := (fd - As * fd.dot(As)).cross(As).dot(ni) * float(b["s"])
	var isaret: float = z.get("halat_y", 0.0)
	if isaret == 0.0 or uyum * isaret < -0.45:
		isaret = 1.0 if uyum >= 0.0 else -1.0
	z["halat_y"] = isaret
	var A := As * isaret
	if govde:
		# Ön kol halata yatık gelir (30-50°): halat avuçtan çapraz geçer, bilek yalnız kalanı kadar bükülür (halata dik tutan el 60° kırılıyordu)
		var k := fd.cross(A)
		if k.length() > 0.05:
			A = A.rotated(k.normalized(), clampf(PI * 0.5 - fd.angle_to(A), -HALAT_CAPRAZ, HALAT_CAPRAZ))
	var h := _kavra_son(z, b, Ps, A, fd, HALAT_R * 0.72 / olc, olc, Vector3.ZERO, pole)      # ipi sıkan el: parmak ucu 1 mm açıkta kalıyordu
	if govde and GameState.autotest:
		z["kv_A"] = -u * isaret
	return [h[0], pole, h[1]]


## G27 Faz C KUCAK TUTUŞU (Hedef 2: çuval, sepet, sandık, fıçı, toprak sepeti): Person.carry yükü gövdenin önünde
## (bebeğin pivotunda; KARAR 1), kollar yanlarından sarar. Model eli yükün kendi yanında: avuç içe (yükün ortasına), boğum
## hattı dikey, parmaklar ön kol yönünde yüzeyi izler. Yüzey, yükün o yanına teğet dikey silindir: yuvarlak yükte (sepet,
## toprak sepeti, çuval) yükün yarıçapı, düz yanlıda (sandık, yan yatık fıçı) büyük yarıçap (parmaklar hafif kıvrık,
## yüzeye girmez). Yükseklik bebeğin avucundan, yükün yanının orta bölgesine sınırlı. Omuz yükü (kalas) ve iki elin
## arasında taşınan sini (Person "between_hands") bebeğin avucunda kalır.
const KUCAK_R := {"basket": 0.21, "earth": 0.24, "sack": 0.2, "crate": 0.5, "barrel": 0.5}
## W19 FX-C: Person.carry yükü bebeğin gövdesinin (yarıçap 0,25) önüne koyar; kadro modelinin karnı daha içeride: çuval/fıçı
## karından bir ön kol boyu önde duruyor, kollar dümdüz öne uzanıyordu (13 biz-kesis, 26 biz-erkek). Yük, modelin karnının
## (dinlenme ağında, yükün yükseklik bandında, orta çizgide en öndeki köşe) KUCAK_PAY önüne yanaşır (yalnız geriye; bebeğin
## yeri metada, model çıkınca geri). GDERI_FXC0=1: eski yol
static var FXC_KUCAK := not OS.has_environment("GDERI_FXC0")
const KUCAK_PAY := 0.02
const KUCAK_ALT := ["sack", "basket", "earth", "barrel"]
const KUCAK_FICI_R := 0.21     # W20 FX-E: dik fıçının yarıçapı (model 0,41 m çaplı)
## W20 FX-E onarım (#3, çürütücü önemli 6: 26 hamal sepeti, 20 toprak sepeti): el sepetin dış yüzünde düz, parmaklar kenarı
## aşmıyordu; hamalın göğsü/gömleği sepetin içinden görünüyordu (karın yalnız orta çizginin ±14 cm'inde ölçülüyor, gömleğin
## yanları sayılmıyordu; yük yalnız geriye yanaşıyordu). Modelli sepet (esya_sepet: kulp yerel z'de, ağız toplam boyun
## SEPET_AGIZ'ında, kenar halkası ~2 cm) ağzının yan kenarından tutulur; karın SEPET_BANT'ta ölçülür, yük SEPET_PAY önüne
## (gerekirse ileri) yanaşır. GDERI_FXE0=1 / GDERI_FXESEPET0=1: eski yol
static var FXE_SEPET := not OS.has_environment("GDERI_FXE0") and not OS.has_environment("GDERI_FXESEPET0")
const SEPET_AGIZ := 0.44
## G38: sandık iki alt yan kenarından ALTTAN tutulur (avuç yukarı, parmaklar ileri ve içe, sandığın altında; dirsek gövdenin yanında,
## ~100° bükük). Eskiden avuçlar yan yüzün ortasına yapışıktı, üst kol öne 68° kalkıyordu (26 sandıkçı). GDERI_SANDIKALT0=1: eskisi
static var SANDIK_ALT := not OS.has_environment("GDERI_SANDIKALT0")
const SANDIK_IC := 0.045      # avucun ortası, sandığın yan yüzünden içeride (m)
const SEPET_KENAR_R := 0.02
const SEPET_PAY := 0.04
const SEPET_BANT := 0.22

func _sepet_mi(yuk: Node3D) -> bool:
	return FXE_SEPET and FXC_KUCAK and str(yuk.get_meta("esya_tur", "")) == "esya_sepet" \
			and str(yuk.get_meta("yuk_tur", "")) in ["basket", "earth"]
var _karin := {}      # yük türü → karnın kalça ekseninden önü (m)
var _yuk_kayan: Node3D = null


## Ağın köşeleri, en ağır kemiğiyle dinlenme pozunda (iskelet uzayı). Aynı ağı aynı kemik bağıyla giyenler ortak kullanır:
## her taşıyıcıda ağ yeniden okunup köşe köşe ağırlık aranıyordu (sahneye giren ikinci sandıkçıda da takılma)
static var _karin_kose := {}      # ağın kimliği → [kemik bağları, yüzey başına köşeler]

static func _karin_koseler(ag: Mesh, bx: Array) -> Array:
	var kim := ag.get_instance_id()
	if _karin_kose.has(kim) and _karin_kose[kim][0] == bx:
		return _karin_kose[kim][1]
	var hepsi: Array = []
	for si in ag.get_surface_count():
		var arr := ag.surface_get_arrays(si)
		if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			continue
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var bpv := bo.size() / maxi(v.size(), 1)
		if bpv == 0:
			continue
		for k in v.size():
			var en_j := 0
			for j in bpv:
				if we[k * bpv + j] > we[k * bpv + en_j]:
					en_j = j
			v[k] = (bx[bo[k * bpv + en_j]] as Transform3D) * v[k]
		hepsi.append(v)
	if _karin_kose.size() >= 24:
		_karin_kose.clear()
	_karin_kose[kim] = [bx, hepsi]
	return hepsi


## Karnın kalça ekseninden ileri uzaklığı (m), yükün dünya kutusunun yükseklik bandında, orta çizginin ±14 cm'inde; bir kez
func _karin_on(tur: String, kutu: AABB, yan: Vector3, ileri: Vector3, kalca: Vector3, uzay := Transform3D()) -> float:
	if _karin.has(tur):
		return _karin[tur]
	var gx := skel.global_transform if uzay == Transform3D() else uzay
	var en := -INF
	var y0 := kutu.position.y + 0.04
	var y1 := kutu.end.y - 0.04
	var yan_en := SEPET_BANT if tur.ends_with("|sepet") else 0.14
	for c in skel.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null or not mi.visible:
			continue
		var skin := mi.skin
		var bx: Array = []
		for b in skin.get_bind_count():
			var bi := skin.get_bind_bone(b)
			if bi < 0:
				bi = skel.find_bone(skin.get_bind_name(b))
			bx.append(skel.get_bone_global_rest(maxi(bi, 0)) * skin.get_bind_pose(b))
		for v: PackedVector3Array in _karin_koseler(mi.mesh, bx):
			for w: Vector3 in gx * v:
				if w.y < y0 or w.y > y1 or absf((w - kalca).dot(yan)) > yan_en:
					continue
				en = maxf(en, (w - kalca).dot(ileri))
	var r := en if en > -INF else -1.0
	_karin[tur] = r
	return r


## Yükü karna yanaştırır: döner dünya kayması (yük, kutusu ve ortası o kadar kayar)
func _yuk_yanastir(yuk: Node3D, kutu: AABB, mer: Vector3, yan: Vector3, ileri: Vector3) -> Vector3:
	var kalca := skel.global_transform * (_grest[_hip_i] as Transform3D).origin
	var sepet := _sepet_mi(yuk)
	var on := _karin_on(str(yuk.get_meta("yuk_tur", "")) + ("|sepet" if sepet else ""), kutu, yan, ileri, kalca)
	if on < 0.0:
		return Vector3.ZERO
	# Yükün arka yüzü (ortasından geriye; kutunun köşeleri ileri eksene izdüşer)
	var arka := 0.0
	for i in 8:
		arka = minf(arka, (kutu.get_endpoint(i) - mer).dot(ileri))
	var fark := (on + (SEPET_PAY if sepet else KUCAK_PAY) - arka) - (mer - kalca).dot(ileri)
	if fark > -0.005 and not (sepet and fark > 0.005):
		return Vector3.ZERO
	if not yuk.has_meta("fxc_p0"):
		yuk.set_meta("fxc_p0", yuk.position)
		_yuk_kayan = yuk
	yuk.global_position += ileri * fark
	return ileri * fark


## W20 FX-E (#3, 26 hamal sepeti, 13 keşiş çuvalı, 20 toprak sepeti): kucak yükü yürürken bebeğin pivotunda sabit, eller onun
## yanlarında: kollar ve yük 12 karede kıpırtısız (şeritte "donuk kol"). Gerçek taşıyanda yük her adımda gövdeyle birlikte
## iner kalkar (adım başına bir, ~1,5 cm) ve adım yanına hafifçe yalpalar; eller yükle gider (kollar adımla oynar). Yük, yürüyüş
## evresinden (_sl_psi, klibin uyluk evresi) karede bir kez kaydırılır (yerine _yuk_geri koyar); ağırlık hızla açılır.
## GDERI_FXE0=1 / GDERI_FXESALLA0=1: eski yol
static var FXE_SALLA := not OS.has_environment("GDERI_FXE0") and not OS.has_environment("GDERI_FXESALLA0")
static var SALLA_YUK_DIK := 0.022 if not OS.has_environment("GDERI_ALTKUCAK0") else 0.014      # G38: ağır yük adımla belirgin iner
const SALLA_YUK_YAN := 0.009
const SALLA_YUK_GECIS := 0.3
var _yuk_sw := 0.0
var _yuk_sf := -1

func _yuk_salla(yuk: Node3D, yan: Vector3) -> Vector3:
	var f := _kare_no()
	if int(yuk.get_meta("fxe_salla_f", -1)) == f:
		return Vector3.ZERO      # öbür kol bu karede kaydırdı (mer zaten kaymış yerden)
	yuk.set_meta("fxe_salla_f", f)
	var dt := clampf(float(f - _yuk_sf) * get_process_delta_time(), 0.0, 0.25) if _yuk_sf >= 0 else 0.0
	_yuk_sf = f
	var yuru := rig.speed >= YURU_ESIK and (_anim == "walk" or _anim == "run")
	_yuk_sw = move_toward(_yuk_sw, clampf(rig.speed / 1.2, 0.0, 1.0) if yuru else 0.0, dt / SALLA_YUK_GECIS)
	if _yuk_sw <= 0.0005:
		return Vector3.ZERO
	var w := smoothstep(0.0, 1.0, _yuk_sw)
	# Adım başına bir iniş (uyluk evresinin iki katı; tabana basınca en alçak), adım yanına yalpa (evrenin kendisi)
	var d := Vector3.UP * (cos(2.0 * _sl_psi) * SALLA_YUK_DIK * w) + yan * (sin(_sl_psi) * SALLA_YUK_YAN * w)
	if not yuk.has_meta("fxc_p0"):
		yuk.set_meta("fxc_p0", yuk.position)
		_yuk_kayan = yuk
	yuk.global_position += d
	return d


func _yuk_geri() -> void:
	if FX3E_KUCAK and is_instance_valid(_yuk_kayan) and _yuk_kayan.has_meta("fx3e_t0"):
		_yuk_kayan.transform = _yuk_kayan.get_meta("fx3e_t0")
		_yuk_kayan.remove_meta("fxc_p0")
	if is_instance_valid(_yuk_kayan) and _yuk_kayan.has_meta("fxc_p0"):
		_yuk_kayan.position = _yuk_kayan.get_meta("fxc_p0")
		_yuk_kayan.remove_meta("fxc_p0")
	_yuk_kayan = null


## W20 FX-E (3. tur, #3b: 26 biz-erkek fıçısı, 13 keşiş çuvalı; çürütücü 2 "fıçı kol boyu önde, kollar dümdüz, eller açık
## yapışık") KUCAKLAMA. Ölçülen kökler: (1) _yuk_salla ve _yuk_yanastir yükü her karede yerinden KAYDIRIYOR, eski yerine
## hiç koymuyordu (_yuk_geri yalnız model çıkarken): salınım birikiyor, fıçı yürürken 12 karede 17 cm yükseliyor, 8 cm yana
## kayıyor, gövdeden uzaklaşıyordu (tasi_kare biz_erkek k0-k3: yük y 0,71 → 0,88, eller 1,11'de sabit); (2) _tum kucak dalı
## _kucak'ın dirsek kutbunu (ie[2]) hiç okumuyordu: dirsek klibin düzleminde; (3) yük dik, gövdeye yalnız eteğin en öndeki
## noktasında değiyor (göğüs 10+ cm geride), el yükün tam yanında: bilek omuzdan 45 cm önde, kol gergin.
## Şimdi: yük her karede kendi yerinden (bebeğin gövdesindeki ilk dönüşümü) yeniden kurulur. Gövdenin önü (dinlenme ağı,
## yükseklik × yanal bant) ile yükün arkası (kendi ağından yarıçap) birbirine YASLANIR: yük göğse doğru en çok KUC_YASLI_EN
## yatar, gövdeye en az iki yerde değer (en öndeki yer aranır). Eller yükün yüzeyinde yandan öne dolanır: el yeri (yandan öne
## açı, yükseklik) dirsek KUC_DIRSEK bükülecek, ön kol yükün içinden geçmeyecek biçimde bir kez aranır; dirsek aşağıda ve
## dışta. GDERI_FX3E0=1 / GDERI_FX3EKUCAK0=1: 2. tur yolu
static var FX3E_KUCAK := _fx3e and FXC_KUCAK and not OS.has_environment("GDERI_FX3EKUCAK0")
const KUC_SAR := ["sack", "barrel"]       # kollarla sarılan yükler (sepet/toprak ağzından, sandık yanlarından tutulur)
const KUC_BANT := 0.02                    # yükseklik bandı (m)
const KUC_AZ := 24                        # yükün çevresinde yarıçap dilimi
const KUC_YAN := [0.0, 0.04, 0.08, 0.12]  # gövde önünün yanal bantları (m)
const KUC_YASLI_EN := 0.3                 # yükün göğse en çok yatışı (rad)
const KUC_YAKIN := 0.008                  # yatış uğruna yükün en çok uzaklaşması (m)
const KUC_PAY := 0.004                    # gövde ile yük arası (m)
const KUC_DIRSEK := 80.0                  # istenen dirsek bükülmesi (derece)
## G38 ALTTAN KUCAK (GOZ_43_1 md. 3 ve 10): sepet ağzının kenarına üstten basan elin bileği ters dönüyordu (manşette kara oyuk), başparmak
## ucu hasırın içinden çıkıyordu; fıçı ve çuval yalnız iki yandan sıkılıyordu, ağırlığı taşıyan el yoktu. Şimdi sepet iki elle
## yandan-alttan kucaklanır; fıçı ve çuvalda bir el dibin altına girer, öbürü yandan sarar (hangisi: kişiden). El, yüzeyin aşağı
## dönen yerinde avuç yukarı-içe yatar. Yük tabana basınca iner, el ve dirsek onunla gider. GDERI_ALTKUCAK0=1: eskisi
static var ALT_KUCAK := not OS.has_environment("GDERI_ALTKUCAK0")
const ALTK_SEPET := Vector4(0.45, 0.42, 0.5, 0.12)      # yandan öne açı, sepet gövdesinde yükseklik payı (dipten), avucun yukarı yatışı (rad), tutuş yarıçapı (m)
const ALTK_DIP := Vector4(0.75, 0.015, 0.95, 0.075)     # dipteki el: açı, dipten yükseklik (m), yatış, yarıçap
const ALTK_DIPTE := 0.2
const KUC_ONKOL := 0.045                  # ön kolun (yen dahil) yarı kalınlığı (m)
static var _kuc_govde := {}               # model → gövdenin önü (dinlenme ağı)
static var _kuc_yuk := {}                 # yük türü → yarıçap tablosu
static var _kuc_yer := {}                 # model|yük → [ileri (m, kalçadan), yatış (rad)]
static var _kuc_el := {}                  # model|yük|yan → [açı (rad), yükseklik (m)]
var _kuc_kare := -1
var _kuc_d := {}


static func _kuc_kol_kem(nm: String) -> bool:
	return _kol_kemigi(nm) or nm.contains("Hand") or _parmak_kemigi(nm) or nm.contains("Head") or nm.contains("Neck")


## Gövdenin önü: dinlenme ağında kol kemikleri dışındaki köşelerin kalçaya göre [bant → yanal bant → en ileri] (m)
func _kuc_govde_on(yk: Vector3, yn: Vector3, il: Vector3, olc: float) -> Dictionary:
	var key := "%s|%.4f" % [ad, olc]
	if _kuc_govde.has(key):
		return _kuc_govde[key]
	var t := {}
	var h0 := (_grest[_hip_i] as Transform3D).origin
	for c in skel.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null or not mi.visible:
			continue
		var bx: Array[Transform3D] = []
		var kol := PackedByteArray()
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = skel.find_bone(mi.skin.get_bind_name(b))
			bx.append(skel.get_bone_global_rest(maxi(bi, 0)) * mi.skin.get_bind_pose(b))
			kol.append(1 if bi < 0 or _kuc_kol_kem(skel.get_bone_name(bi)) else 0)
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			if arr.size() <= Mesh.ARRAY_WEIGHTS or arr[Mesh.ARRAY_BONES] == null or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var bpv := bo.size() / maxi(v.size(), 1)
			for k in (v.size() if bpv > 0 else 0):
				var en := k * bpv
				for j in range(k * bpv + 1, k * bpv + bpv):
					if we[j] > we[en]:
						en = j
				if kol[bo[en]] == 1:
					continue
				var q := (bx[bo[en]] * v[k] - h0) * olc
				var ya := absf(q.dot(yn))
				var o := q.dot(il)
				if ya > 0.14 or o < 0.0:
					continue
				var b := int(floorf(q.dot(yk) / KUC_BANT))
				var yb := mini(int(ya / 0.04), KUC_YAN.size() - 1)
				if not t.has(b):
					t[b] = PackedFloat32Array([-1.0, -1.0, -1.0, -1.0])
				var sat: PackedFloat32Array = t[b]
				if o > sat[yb]:
					sat[yb] = o
					t[b] = sat
	_kuc_govde[key] = t
	return t


## Yükün kendi ağından ölçüsü (yük düğümünün uzayında, m): orta (kutunun ortası), yari (yarı yükseklik), r[bant][dilim]:
## eksene (yerel +y) en uzak köşe. Tür başına bir kez
func _kuc_yuk_olc(yuk: Node3D) -> Dictionary:
	var sc := yuk.global_basis.get_scale()
	var key := "%s|%s|%.3f" % [str(yuk.get_meta("yuk_tur", "")), str(yuk.has_meta("fici_dik")), sc.x]
	if _kuc_yuk.has(key):
		return _kuc_yuk[key]
	var inv := yuk.global_transform.affine_inverse()
	var v := PackedVector3Array()
	for m in yuk.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var x := inv * mi.global_transform
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			if arr.is_empty() or arr[Mesh.ARRAY_VERTEX] == null:
				continue
			for q: Vector3 in arr[Mesh.ARRAY_VERTEX]:
				v.append((x * q) * sc)
	if v.is_empty():
		return {}
	var ab := AABB(v[0], Vector3.ZERO)
	for q in v:
		ab = ab.expand(q)
	var o := ab.get_center()
	var n := maxi(1, int(ceilf(ab.size.y / KUC_BANT)))
	var r: Array[PackedFloat32Array] = []
	for i in n:
		var s := PackedFloat32Array()
		s.resize(KUC_AZ)
		r.append(s)
	for q in v:
		var d := q - o
		var b := clampi(int((q.y - ab.position.y) / KUC_BANT), 0, n - 1)
		var a := posmod(int(roundf(atan2(d.z, d.x) / TAU * KUC_AZ)), KUC_AZ)
		r[b][a] = maxf(r[b][a], Vector2(d.x, d.z).length())
	# Boş dilim ve bantlar (seyrek ağ): komşu dilimlerden, sonra komşu banttan
	for b in n:
		var s := r[b]
		for tur in KUC_AZ:
			var bos := false
			for a in KUC_AZ:
				if s[a] <= 0.001:
					var g := maxf(s[posmod(a - 1, KUC_AZ)], s[(a + 1) % KUC_AZ])
					if g > 0.001:
						s[a] = g
					else:
						bos = true
			if not bos:
				break
		r[b] = s
	for b in n:
		if r[b][0] <= 0.001:
			for d in range(1, n):
				for e: int in [b - d, b + d]:
					if e >= 0 and e < n and r[e][0] > 0.001:
						r[b] = r[e].duplicate()
						break
				if r[b][0] > 0.001:
					break
	var sonuc := {"orta": o, "yari": ab.size.y * 0.5, "r": r, "key": key}
	_kuc_yuk[key] = sonuc
	return sonuc


## Yükün ekseninden h yükseklikte (ortadan, m), yerel yön açısı a'da yüzeyin uzaklığı (m; en yakın üç bandın en dışı)
static func _kuc_r(yo: Dictionary, h: float, a: float) -> float:
	var r: Array = yo["r"]
	var b := clampi(int((h + float(yo["yari"])) / KUC_BANT), 0, r.size() - 1)
	var f := fposmod(a / TAU * KUC_AZ, KUC_AZ)
	var a0 := int(f) % KUC_AZ
	var a1 := (a0 + 1) % KUC_AZ
	var en := 0.0
	for e in range(maxi(0, b - 1), mini(r.size(), b + 2)):
		en = maxf(en, lerpf(r[e][a0], r[e][a1], f - floorf(f)))
	return en


## Yükün gövdeye yaslandığı yer: [yük ortasının kalçadan ilerisi (m), göğse yatışı (rad)]. yc: yükün ortasının kalçadan
## yüksekliği (m). Her yatışta yük gövdeye değene dek yanaşır; en yakın durandan KUC_YAKIN'dan çok uzaklaşmayan en yatık duruş seçilir
func _kuc_yasla(gv: Dictionary, yo: Dictionary, yc: float, yon: float, yatis: float) -> Vector2:
	var key := "%s|%s|%.2f" % [ad, yo["key"], yc]
	if _kuc_yer.has(key):
		return _kuc_yer[key]
	var en := Vector2(INF, 0.0)
	var puan := INF
	var yari: float = yo["yari"]
	var t := 0.0
	while t <= yatis + 0.001:
		var c := -INF
		var h := -yari + KUC_BANT * 0.5
		while h < yari:
			for i in KUC_YAN.size():
				var x: float = KUC_YAN[i] + 0.02
				# Yükün arkasında (−ileri), x yanalda yüzeyin eksene uzaklığı
				var R := maxf(_kuc_r(yo, h, yon + PI - 0.1), _kuc_r(yo, h, yon + PI + 0.1))
				if R <= x:
					continue
				var D := sqrt(R * R - x * x)
				var b := int(floorf((yc + h * cos(t) - D * sin(t)) / KUC_BANT))
				if gv.has(b) and float(gv[b][i]) > 0.0:
					c = maxf(c, float(gv[b][i]) + h * sin(t) + D * cos(t))
			h += KUC_BANT
		# En yakın duruştan KUC_YAKIN'dan çok uzaklaştırmayan en çok yatış: yük hem karna hem göğse değer
		if c > -INF and c <= puan + KUC_YAKIN:
			puan = minf(puan, c)
			en = Vector2(c + KUC_PAY, t)
		t += 0.03
	_kuc_yer[key] = en
	return en


## Yükü bu karede yerine koyar (karede bir kez): bebeğin gövdesindeki ilk dönüşümünden, yaslanma + adım salınımı.
## Döner: {mer, eks (yükün ekseni, yukarı), on (ileri), yan, yo (ölçü)} ya da boş (sarılan yük değil / ölçülemedi)
func _kuc_yerlestir(yuk: Node3D) -> Dictionary:
	var f := Engine.get_process_frames()
	if _kuc_kare == f and not _kuc_d.is_empty() and _kuc_d["yuk"] == yuk:
		return _kuc_d
	_kuc_kare = f
	_kuc_d = {"yuk": yuk, "sar": false}
	if not yuk.has_meta("fx3e_t0"):
		yuk.set_meta("fx3e_t0", yuk.transform)
	yuk.transform = yuk.get_meta("fx3e_t0")
	yuk.remove_meta("fxc_p0")
	_yuk_kayan = yuk
	var sepet := _sepet_mi(yuk)
	if not sepet and not str(yuk.get_meta("yuk_tur", "")) in KUC_SAR:
		return _kuc_d
	var yo := _kuc_yuk_olc(yuk)
	if yo.is_empty():
		return _kuc_d
	var gx := skel.global_transform
	var olc := gx.basis.get_scale().x
	var bb := rig.body.global_basis.orthonormalized()
	var si := gx.basis.inverse()
	var gv := _kuc_govde_on((si * bb.y).normalized(), (si * bb.x).normalized(), (si * bb.z).normalized(), olc)
	var kalca := gx * (_grest[_hip_i] as Transform3D).origin
	# Yükün ortası dirsek hizasında (bebeğin koyduğu yükseklik, modelin dirseğinin en çok 8 cm altı / 2 cm üstü)
	var zs: Vector3 = _zincir[0]["s"]
	var ua := 0.25
	for z: Dictionary in _zincir:
		if z["tur"] == "kol":
			zs = z.get("s0", z["s"])      # jestin gövde katılımı (_gk_uygula) yükü oynatmasın
			ua = float(z["a"]) * olc
			break
	var dirsek := (gx * zs - kalca).dot(bb.y) - ua * 0.97
	var sc := yuk.global_basis.get_scale()
	var orta_l: Vector3 = yo["orta"]
	var yb := yuk.global_basis.orthonormalized()
	var yc := clampf((yuk.global_position + yb * orta_l - kalca).dot(bb.y), dirsek - 0.08, dirsek + 0.02)
	if sepet:
		# Sepetin ağzı (elin tuttuğu kenar) dirseğin 2 cm altında; sepet gövdeyle birlikte dik (toprağı dökülmez)
		yc = dirsek - 0.02 + (0.5 - SEPET_AGIZ) * 2.0 * float(yo["yari"])
	elif ALT_KUCAK:
		# G38: dibi elle tutulan uzun yük (fıçı) göğse kaldırılır: dip, dirseğin en çok ALTK_DIPTE altında (kol gerilmeden yetişir)
		yc = maxf(yc, dirsek - ALTK_DIPTE + float(yo["yari"]))
	yc = snappedf(yc, 0.01)
	var yerel_on := yb.inverse() * bb.z
	var yer := _kuc_yasla(gv, yo, yc, atan2(yerel_on.z, yerel_on.x), 0.0 if sepet else KUC_YASLI_EN)
	if yer.x == INF:
		return _kuc_d
	var eg := Basis(bb.x, -yer.y)
	var b2 := eg * yb
	var mer := kalca + bb.y * yc + bb.z * yer.x
	yuk.global_transform = Transform3D(Basis(b2.x * sc.x, b2.y * sc.y, b2.z * sc.z), mer - b2 * orta_l)
	if FXE_SALLA:
		yuk.remove_meta("fxe_salla_f")
		mer += _yuk_salla(yuk, bb.x)
	_ciz(yuk)      # çizimden hemen önce yerleşti: aynı karede çizilsin (_ciz_model ile aynı kök)
	_kuc_d = {"yuk": yuk, "sar": not sepet or ALT_KUCAK, "sepet": sepet, "yer": true, "mer": mer, "eks": (eg * bb.y).normalized(), "on": (eg * bb.z).normalized(), "yan": bb.x,
		"yo": yo, "b": b2, "yatis": yer.y}
	return _kuc_d


## Sarılan yükte elin kabzası: a yandan öne açı, h ortadan yükseklik. Döner: [P (dünya), eksen, parmak yönü, yarıçap, normal]
func _kuc_kabza(d: Dictionary, isr: float, a: float, h: float, yat := 0.0, r_yat := 0.0) -> Array:
	var yo: Dictionary = d["yo"]
	var b2: Basis = d["b"]
	var yan: Vector3 = (d["yan"] as Vector3) * isr
	var on: Vector3 = d["on"]
	var nokta := func(aa: float) -> Vector3:
		var r := yan * cos(aa) + on * sin(aa)
		var l := b2.inverse() * r
		return r * _kuc_r(yo, h, atan2(l.z, l.x))
	var p: Vector3 = nokta.call(a)
	var p0: Vector3 = nokta.call(a - 0.3)
	var p1: Vector3 = nokta.call(a + 0.3)
	var tg := (p1 - p0).normalized()
	var eks: Vector3 = d["eks"]
	var n := eks.cross(tg).normalized()
	if n.dot(p) < 0.0:
		n = -n
	# Yerel eğrilik yarıçapı: üç noktanın çemberi
	var k := p0.distance_to(p1)
	var ok := maxf((p - (p0 + p1) * 0.5).dot(n), 0.002)
	var r_e := clampf((k * k * 0.25 + ok * ok) / (2.0 * ok), 0.1, 0.4)
	if yat > 0.0:
		# G38 ALTTAN KUCAK: yüzey burada aşağı döner; avuç yukarı-içe yatar
		var n2 := (n * cos(yat) - eks * sin(yat)).normalized()
		return [(d["mer"] as Vector3) + eks * h + p - n2 * r_yat, (eks * cos(yat) + n * sin(yat)).normalized(), tg, r_yat, n2]
	return [(d["mer"] as Vector3) + eks * h + p - n * r_e, eks, tg, r_e, n]


## Sarılan yükün kolu: [bilek, el dönüşü, dirsek kutbu] (iskelet uzayı)
func _kuc_kol(z: Dictionary, b: Dictionary, d: Dictionary, skel_inv: Transform3D) -> Array:
	var gx := skel.global_transform
	var olc := gx.basis.get_scale().x
	var yan: Vector3 = d["yan"]
	var s_w := gx * (z["s"] as Vector3)
	var isr := 1.0 if (s_w - (d["mer"] as Vector3)).dot(yan) >= 0.0 else -1.0
	var kutup := skel_inv.basis * (Vector3.DOWN + yan * isr * 0.75 - (d["on"] as Vector3) * 0.25)
	var key := "%s|%.4f|%s|%s" % [ad, olc, (d["yo"] as Dictionary)["key"], z["yan"]]
	# G38 ALTTAN KUCAK: [istenen açı, yükseklik, yatış, yarıçap, dirsek]; boş: yandan saran el
	var alt: Array = []
	if ALT_KUCAK:
		var yari: float = (d["yo"] as Dictionary)["yari"]
		if d.get("sepet", false):
			alt = [ALTK_SEPET.x, -yari + 2.0 * yari * SEPET_AGIZ * ALTK_SEPET.y, ALTK_SEPET.z, ALTK_SEPET.w, 70.0]
		elif z["yan"] == ("l" if hash(ad) % 3 > 0 else "r"):
			alt = [ALTK_DIP.x, -yari + ALTK_DIP.y, ALTK_DIP.z, ALTK_DIP.w, 50.0]
			key += "|dip"
		if not alt.is_empty():
			kutup = skel_inv.basis * (Vector3.DOWN * 0.45 + yan * isr * 0.7 - (d["on"] as Vector3) * 0.75)
	if not _kuc_el.has(key):
		var en := Vector2.ZERO
		var puan := INF
		var eks: Vector3 = d["eks"]
		var h := -0.16 if alt.is_empty() else float(alt[1]) - 0.03
		while h <= (0.05 if alt.is_empty() else float(alt[1]) + 0.031):
			var a := -0.2
			while a <= 1.05:
				var kb := _kuc_kabza(d, isr, a, h) if alt.is_empty() else _kuc_kabza(d, isr, a, h, alt[2], alt[3])
				var hd := Kavrama.el_hedef(b, skel_inv * (kb[0] as Vector3), (skel_inv.basis * (kb[1] as Vector3)).normalized(),
						(skel_inv.basis * (kb[2] as Vector3)).normalized(), float(kb[3]) / olc, olc, (skel_inv.basis * -(kb[4] as Vector3)).normalized())
				var W: Vector3 = hd[0]
				var uz := (W - (z["s"] as Vector3)).length()
				var ta: float = z["a"]
				var tb: float = z["b"]
				var bk := 180.0 - rad_to_deg(acos(clampf((ta * ta + tb * tb - uz * uz) / (2.0 * ta * tb), -1.0, 1.0)))
				var E := _oku_dirsek(z, W, kutup)
				var gir := 0.0
				for i in 5:
					var q := gx * E.lerp(W, 0.1 + 0.2 * i) - (d["mer"] as Vector3)
					var hh := q.dot(eks)
					var ra := q - eks * hh
					var l := (d["b"] as Basis).inverse() * ra
					gir = maxf(gir, _kuc_r(d["yo"], hh, atan2(l.z, l.x)) + KUC_ONKOL - ra.length())
				# Bilek kırılması: ön kol ile parmak yönü arası
				var bil := rad_to_deg((gx.basis * (W - E)).angle_to(kb[2]))
				var ist_a := 0.6 if alt.is_empty() else float(alt[0])
				var ist_h := -0.07 if alt.is_empty() else float(alt[1])
				var pu := pow((bk - (KUC_DIRSEK if alt.is_empty() else float(alt[4]))) / 25.0, 2.0) + pow(gir / 0.02, 2.0) \
						+ pow((a - ist_a) / 0.6, 2.0) + pow((h - ist_h) / (0.09 if alt.is_empty() else 0.03), 2.0) \
						+ pow(maxf(0.0, bil - 25.0) / 20.0, 2.0) + (100.0 if uz > (ta + tb) * 0.97 else 0.0)
				if pu < puan:
					puan = pu
					en = Vector2(a, h)
				a += 0.1
			h += 0.03
		_kuc_el[key] = en
	var e: Vector2 = _kuc_el[key]
	var kb := _kuc_kabza(d, isr, e.x, e.y) if alt.is_empty() else _kuc_kabza(d, isr, e.x, e.y, alt[2], alt[3])
	z["kv_tur"] = "kucak"
	return _kavra_son(z, b, skel_inv * (kb[0] as Vector3), (skel_inv.basis * (kb[1] as Vector3)).normalized(),
			(skel_inv.basis * (kb[2] as Vector3)).normalized(), float(kb[3]) / olc, olc, (skel_inv.basis * -(kb[4] as Vector3)).normalized(), kutup)


func _kucak(z: Dictionary, el: Node3D, skel_inv: Transform3D, hdf_bebek: Vector3) -> Array:
	var b: Dictionary = z.get("kv_b", {})
	var c = kisi.get("_carried")
	if b.is_empty() or c == null or not is_instance_valid(c) or (c as Node3D).has_meta("between_hands") or kisi.has_meta("shoulder_load") \
			or rig.activity != "carry" or hdf_bebek == Vector3.INF:
		return []
	var yuk := c as Node3D
	var yerli := false      # yük bu karede gövdeye yaslanmış yerinde (W20 FX-E 3. tur; sepet: elleri aşağıdaki kenar tutuşu)
	if FX3E_KUCAK:
		var kd := _kuc_yerlestir(yuk)
		if kd["sar"]:
			return _kuc_kol(z, b, kd, skel_inv)
		yerli = kd.has("yer")
	var kutu := AABB()
	var ilk := true
	var yan := rig.body.global_basis.x.normalized()
	var ileri := rig.body.global_basis.z.normalized()
	var mer := yuk.global_position
	# Yükün yanı: köşeleri gövdenin yan eksenine izdüşür (dönük kutuda dünya kutusu yanıltır)
	var e_yan := 0.0
	for m in yuk.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var a := mi.get_aabb()
		for i in 8:
			var k: Vector3 = mi.global_transform * a.get_endpoint(i)
			e_yan = maxf(e_yan, absf((k - mer).dot(yan)))
			kutu = AABB(k, Vector3.ZERO) if ilk else kutu.expand(k)
			ilk = false
	if ilk or e_yan < 0.05:
		return []
	var gx := skel.global_transform
	var olc := gx.basis.get_scale().x
	if FXE_SALLA and not yerli:
		var sl := _yuk_salla(yuk, yan)
		mer += sl
		kutu.position += sl
	if FXC_KUCAK and not yerli:
		var kay := _yuk_yanastir(yuk, kutu, mer, yan, ileri)
		mer += kay
		kutu.position += kay
	var el_w := gx * hdf_bebek
	var isr := signf((el_w - mer).dot(yan))
	if isr == 0.0:
		isr = 1.0 if z["yan"] == "l" else -1.0
	var r := float(KUCAK_R.get(str(yuk.get_meta("yuk_tur", "")), 0.3))
	if yuk.has_meta("fici_dik"):
		r = KUCAK_FICI_R      # W20 FX-E: dik fıçının yanı yuvarlak (Person.carry FXE_FICI)
	# Yanın orta bölgesi (üst ve alt kenardan uzak); ön–arka: yükün ortası ile bebeğin avucu arasında
	var y := clampf(el_w.y, kutu.position.y + kutu.size.y * 0.3, kutu.end.y - kutu.size.y * 0.3)
	var on := clampf((el_w - mer).dot(ileri), -0.05, 0.08)
	if FXC_KUCAK and str(yuk.get_meta("yuk_tur", "")) in KUCAK_ALT:
		# W19 FX-C: yuvarlak yük (çuval, sepet, fıçı) karna yakın, dirsek hizasında sarılır: üst kol gövdenin yanında sarkar,
		# dirsek ~90° bükük, ön kol yükün yanını sarar (dirsek kutbu aşağıda, geride, dışta). Bebeğin eli yükün üst kenarında:
		# model eli üstten %30'da, kol öne yatay uzanıyordu (13 biz-kesis); alt yarıya inince kol dümdüz gerildi (stüdyo kucak2)
		var omz: Vector3 = gx * (z["s"] as Vector3)
		y = clampf(omz.y - float(z["a"]) * olc * 0.97, kutu.position.y + kutu.size.y * 0.3, kutu.end.y - kutu.size.y * 0.3)
		on = clampf(on, -0.05, 0.0)
	var yuzey := mer + yan * isr * e_yan + ileri * on
	yuzey.y = y
	var ice := -yan * isr
	if _sepet_mi(yuk):
		# W20 FX-E onarım (#3): sepet ağzının kenarından tutulur: avuç kenarın üstünde, parmaklar içe kıvrılıp kenarı sarar
		# (başparmak dışta); kenar yükün yanında ileri uzanan ince yatay çubuk (SEPET_KENAR_R)
		var kenar := mer + yan * isr * (e_yan - SEPET_KENAR_R) + ileri * on
		kenar.y = kutu.position.y + kutu.size.y * SEPET_AGIZ - SEPET_KENAR_R
		z["kv_tur"] = "kucak"
		var A2 := (skel_inv.basis * ileri).normalized()
		var kutup2 := skel_inv.basis * (Vector3.DOWN * 0.4 - ileri * 0.5 - ice * 0.8)
		return _kavra_son(z, b, skel_inv * kenar, A2, (skel_inv.basis * ice).normalized(), SEPET_KENAR_R / olc, olc,
				(skel_inv.basis * Vector3.DOWN).normalized(), kutup2)
	if SANDIK_ALT and str(yuk.get_meta("yuk_tur", "")) == "crate":
		var fw := (ileri * 0.75 + ice * 0.66).normalized()
		var alt := mer + yan * isr * (e_yan - SANDIK_IC) + ileri * clampf(on, -0.06, 0.0)
		alt.y = kutu.position.y
		z["kv_tur"] = "kucak"
		return _kavra_son(z, b, skel_inv * (alt + Vector3.UP * r), (skel_inv.basis * Vector3.UP.cross(fw)).normalized(), (skel_inv.basis * fw).normalized(),
				r / olc, olc, (skel_inv.basis * Vector3.UP).normalized(), skel_inv.basis * (Vector3.DOWN - ileri * 0.5 - ice * 0.3))
	var Pw := yuzey + ice * r
	z["kv_tur"] = "kucak"
	var A := (skel_inv.basis * Vector3.UP).normalized()
	var fd := (skel_inv.basis * (el.global_basis * Vector3.DOWN)).normalized()
	var kutup := Vector3.ZERO
	if FXC_KUCAK and str(yuk.get_meta("yuk_tur", "")) in KUCAK_ALT:
		kutup = skel_inv.basis * (Vector3.DOWN - ileri * 0.35 - ice * 0.35)
	return _kavra_son(z, b, skel_inv * Pw, A, fd, r / olc, olc, (skel_inv.basis * ice).normalized(), kutup)


## W19 kapı A43 (26 hamal; benim şerit incelemem): Person.carry("plank") kalası bebek ölçüsünde omuz hizasına koyar
## (0,3 / 1,43) ve bebeğin sağ kolunu başın üstünden kalasa indirir (Rig._carry_arms arm_r −2,75, dirsek −1,7). Modelin omzu
## bebeğinkinden alçak ve içeride, kolu uzun: kalas yüzün/ağzın içinden geçiyor, el bebeğin avucuna giderken dirsek başın
## üstüne kalkıyordu (hamal, keşiş, Nihat stüdyoda aynı). Kalas her karede modelin GERÇEK omuz tepesine (dinlenme ağından
## ölçülür, köprücükle döner) gövdeye koşut konur; iç kenarı boynun/başın (ve sakalın) dışında; arkada sırt yükü (hamalın
## çantası) varsa arka ucu onu aşacak kadar kalkar. Sağ el kalası omzun önünde alttan destekler (avuç yukarı, parmaklar
## ileri), dirsek aşağıda-önde. Sol kol serbest (bebeğin sarkık sol kolu). Uzakta (seyrek) da: yalnız bu kolda IK.
## Ortak omuz yükleri (_carried olmayan: 24, 30o, saldırı merdiveni) _ortak_yuk'te. GDERI_KALAS0=1 eskisi.
static var KALAS_KENAR := not OS.has_environment("GDERI_KALASKENAR0")
const KALAS_ON := 0.3        # el (avuç ortası), omuz ekleminin önünde (m)
const KALAS_PAY := 0.012     # kalasın altı ile omuz tepesi arası (giysiye gömülmez; m)
const KALAS_ARALIK := 0.015  # kalasın iç kenarı ile boyun/baş arası (m)
const KALAS_EGIM_EN := 0.35  # arka ucun en çok kalkışı (rad)
const KALAS_EGIM_TABAN := 0.2  # ön uç hep biraz aşağıda (rad): öndeki uç yüz hizasında değil göğüs önünde (önden bakışta yüzü
                               # örtüyordu, stüdyo "boy" karesi)
var _kalas_tut: Array = []   # bu karede [tutuş noktası (dünya), yan eksen, yarı kalınlık, boy ekseni, üst normal, yarı en] ya da boş
static var _omuz_tepe_s := {}

## Dinlenme ağında omuz ölçüsü (iskelet uzayı, kemik kökene göre), model+kemik başına bir kez:
## {"w": omuz yarı eni, "neck": [[y, yanal]...] boyun/baş köşeleri (gövde yanında), "govde": [[yanal, y, z]...] boyun dışı
## köşeler (omzun çevresinde)}. Yanal: orta çizgiden omuz yanına (+), z: kemik kökene göre ileri (+Z modelin önü değilse
## çalışma anında çevrilir).
static func _omuz_tepe(sk: Skeleton3D, ad: String, kemik: int) -> Dictionary:
	var key := "%s|%d" % [ad, kemik]
	if _omuz_tepe_s.has(key):
		return _omuz_tepe_s[key]
	var S := sk.get_bone_global_rest(kemik).origin
	# Yanal eksen iki omuz ekleminden (bazı modellerin iskeleti yana dönük: yanal +x değil)
	var orta_n := (sk.get_bone_global_rest(sk.find_bone("L_Upperarm")).origin + sk.get_bone_global_rest(sk.find_bone("R_Upperarm")).origin) * 0.5
	var lat := Vector3(S.x - orta_n.x, 0.0, S.z - orta_n.z)
	var w := lat.length()
	if w < 0.001:
		return {}
	lat /= w
	var f0 := Vector3.UP.cross(lat)
	var boyun_i := sk.find_bone("NeckTwist01")
	if boyun_i < 0:
		boyun_i = sk.find_bone("Head")
	var neck_grup := {}
	for i in sk.get_bone_count():
		var p := i
		while p >= 0:
			if p == boyun_i:
				neck_grup[i] = true
				break
			p = sk.get_bone_parent(p)
	var neck: Array = []
	var govde: Array = []
	for c in sk.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null or not mi.visible:
			continue
		var skin := mi.skin
		var bx: Array = []
		var bb: PackedInt32Array = []
		for b in skin.get_bind_count():
			var bi := skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(skin.get_bind_name(b))
			bb.append(bi)
			bx.append(sk.get_bone_global_rest(maxi(bi, 0)) * skin.get_bind_pose(b))
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var bpv := bo.size() / maxi(v.size(), 1)
			if bpv == 0:
				continue
			for k in v.size():
				var en_j := 0
				var nw := 0.0
				for j in bpv:
					var wj := we[k * bpv + j]
					if wj > we[k * bpv + en_j]:
						en_j = j
					if neck_grup.has(bb[bo[k * bpv + j]]):
						nw += wj
				var p: Vector3 = (bx[bo[k * bpv + en_j]] as Transform3D) * v[k]
				var dy := p.y - S.y
				var dz := (p - S).dot(f0)
				if dy < -0.4 * w or dy > 2.2 * w or absf(dz) > 1.6 * w:
					continue
				var ly := (p - orta_n).dot(lat)
				if nw >= 0.5:
					neck.append(Vector3(ly, dy, dz))
				elif ly > -0.1 * w and ly < 2.0 * w:
					govde.append(Vector3(ly, dy, dz))
	var o := {"w": w, "neck": neck, "govde": govde, "lat": lat, "f0": f0}
	_omuz_tepe_s[key] = o
	return o


## Kalasın yeri (iskelet dinlenme uzayı, kemik kökene göre, model birimi): [orta çizgi yanalı, altının yüksekliği, arka
## ucun kalkışı (rad, ileri +z için; ileri −z ise ayrı)] — ölçüden bir kez, yön işaretine göre önbellekte
func _kalas_yer(ol: Dictionary, olc: float, on_isaret: float) -> Array:
	var key := "kalas_yer%d" % int(on_isaret)
	if ol.has(key):
		return ol[key]
	var w: float = ol["w"]
	var yari := 0.11 / olc
	var pay := KALAS_PAY / olc
	var ara := KALAS_ARALIK / olc
	var govde: Array = ol["govde"]
	# Omuz tepesi kemik sütununda; o yükseklikte boyun/baş (sakal, başlık) yanal yarı eni: kalasın iç kenarı onun dışında
	var ust := 0.0
	for p: Vector3 in govde:
		if absf(p.x - w) < 0.3 * w and p.z * on_isaret > -0.5 * w and p.z * on_isaret < 0.8 * w and p.y < 1.0 * w:
			ust = maxf(ust, p.y)
	var ic := 0.0
	for p: Vector3 in ol["neck"]:
		if p.y > ust - 0.1 * w and p.y < ust + 0.06 / olc + 0.5 * w and absf(p.z) < 1.2 * w:
			ic = maxf(ic, p.x)
	# Yanal adaylar içten dışa: kalas, eni boyunca omzun tepesine (önde 0,8 w, arkada 0,5 w) oturur; daha gerideki sırt yükü
	# (hamalın çanta rulosu) ancak arka ucun kalkışıyla aşılabiliyorsa kalkış gerekir. Kalkışı tabandan az aşan ilk aday;
	# yoksa kalkışı en küçük olan (Fable/stüdyo: rulonun üstüne oturan kalas yüz hizasına çıkıyordu)
	var o0 := clampf(ic + ara + yari, 0.75 * w, 1.45 * w)
	var en: Array = []
	var k := 0
	while k < 12:
		var orta := minf(o0 + 0.06 * w * k, 1.45 * w)
		var u2 := 0.0
		for p: Vector3 in govde:
			var zz: float = p.z * on_isaret
			if absf(p.x - orta) < yari and zz > -0.5 * w and zz < 0.8 * w and p.y < 1.0 * w:
				u2 = maxf(u2, p.y)
		var alt := u2 + pay
		var egim := 0.0
		for p: Vector3 in govde:
			var zz: float = p.z * on_isaret
			if zz <= -0.5 * w and absf(p.x - orta) < yari and p.y > alt - 0.02 / olc:
				egim = maxf(egim, atan2(p.y - alt + 0.02 / olc, -zz))
		var r := [orta - w, alt, clampf(egim, KALAS_EGIM_TABAN, KALAS_EGIM_EN)]
		if en.is_empty() or egim < float(en[3]):
			en = r + [egim]
		if egim <= KALAS_EGIM_TABAN + 0.1 or orta >= 1.45 * w:
			break
		k += 1
	var r2 := (en as Array).slice(0, 3)
	ol[key] = r2
	return r2


func _omuz_kalas() -> Node3D:
	if not kisi.has_meta("shoulder_load") or _o44_kalas0:
		return null
	var c = kisi.get("_carried")
	if c == null and kisi.has_meta("omuz_yuk"):
		c = kisi.get_meta("omuz_yuk")
	if c == null or not is_instance_valid(c) or not c is Node3D or str((c as Node3D).get_meta("yuk_tur", "")) != "plank" \
			or not (c as Node3D).is_visible_in_tree():
		return null
	return c as Node3D


## Her karede kolların IK'sından önce: kalası modelin sağ omzunun tepesine koyar, sağ elin tutuşunu hazırlar
func _omuz_kalas_yerlestir() -> void:
	_kalas_tut = []
	_demet_sina()
	var c := _omuz_kalas()
	if c == null:
		_ortak_yuk()
		return
	var zr: Dictionary = {}
	for z: Dictionary in _zincir:
		if z["tur"] == "kol" and z["yan"] == "r":
			zr = z
	if zr.is_empty():
		return
	# Kalasın ağı c'nin çocuğu (prosedürel kutu ya da EsyaModel.agi_degistir'in model düğümü; ikisi de kutunun uzayında)
	var mi: Node3D = null
	for ch in c.get_children():
		if ch is Node3D and (ch is MeshInstance3D or not (ch as Node).find_children("*", "MeshInstance3D", true, false).is_empty()):
			mi = ch
			break
	if mi == null:
		return
	var kk := _esya_kutu(mi)
	var kc: Vector3 = kk[0]
	var kb: Vector3 = kk[1]
	if kb.z < 0.5:
		return
	var kem: int = zr["kem"][0]
	var gx := skel.global_transform
	var olc := gx.basis.get_scale().x
	var ol := _omuz_tepe(skel, ad, kem)
	if ol.is_empty():
		return
	var bb := rig.body.global_basis
	var ileri := Vector3(bb.z.x, 0.0, bb.z.z).normalized()
	var on_sk := skel.global_basis.inverse() * bb.z
	var yer := _kalas_yer(ol, olc, 1.0 if on_sk.dot(ol["f0"]) >= 0.0 else -1.0)
	# Kemik kökü ve kökene göre kayma: köprücükle (ebeveyn) döner (omuz silkmesi/eğilme)
	var S := skel.get_bone_global_pose(kem).origin
	var par := skel.get_bone_parent(kem)
	# Kalastan kalın yük (çalı demeti) o kadar dışarıda durur: iç yanı boyna ve yüze girmesin
	var kalin := maxf(0.0, kb.x * mi.transform.basis.get_scale().x * 0.5 - 0.11)
	var d := (ol["lat"] as Vector3) * (float(yer[0]) + kalin / olc) + Vector3.UP * float(yer[1])
	if par >= 0:
		d = (skel.get_bone_global_pose(par).basis.orthonormalized() * skel.get_bone_global_rest(par).basis.orthonormalized().inverse()) * d
	var Tw := gx * (S + d)                      # kalasın alt orta çizgisi, omzun üstünde (dünya)
	var dis := Vector3(bb.x.x, 0.0, bb.x.z)
	dis = (dis - ileri * dis.dot(ileri)).normalized()
	var egim: float = yer[2]
	# Arka ucun kalkışı: kalasın yerel +z'si (ileri) aşağı döner
	var Bc := Basis(dis, Vector3.UP, ileri) * Basis(Vector3.RIGHT, egim)
	Bc = Bc.scaled(c.global_basis.get_scale())
	# Kalas ağı c'nin içinde eğik ve kaymış (Person.carry: (0,0,−0,15), −4°): c'nin kökü hizasındaki alt orta nokta
	var Lm := mi.transform
	var p0 := Lm.affine_inverse() * Vector3.ZERO
	var alt_l := Lm * Vector3(kc.x, kc.y - kb.y * 0.5, p0.z)
	c.global_transform = Transform3D(Bc, Tw - Bc * alt_l)
	# Tutuş: omuz ekleminin KALAS_ON önünde, kalasın orta düzleminde (kalasın kendi ekseni boyunca)
	var cx := c.global_transform * Lm
	var u_w := (cx.basis * Vector3.BACK).normalized()
	if u_w.dot(ileri) < 0.0:
		u_w = -u_w
	var O_w := cx * Vector3(kc.x, kc.y, p0.z)
	var t := ((gx * S + ileri * KALAS_ON) - O_w).dot(ileri) / maxf(u_w.dot(ileri), 0.2)
	var Pw := O_w + u_w * t
	# Kalasın üst normali (eğimli: arka ucu kalkık) ve yarı eni (gerçek ağdan)
	var N := (cx.basis * Vector3.UP).normalized()
	var dis_k := (cx.basis * Vector3.RIGHT)
	_kalas_tut = [Pw, dis, kb.y * 0.5 * cx.basis.get_scale().y, u_w, N, kb.x * 0.5 * dis_k.length()]
	if kalin > 0.0:      # el, kalın yükü dış alt yanından ince bir çubuk gibi kavrar (yarıçapı avuca sığmaz)
		var rk: float = _kalas_tut[2] - 0.03
		_kalas_tut = [Pw - ileri * 0.05 + (dis * 0.72 - N * 0.69) * rk, dis, 0.028, u_w, N, 0.028]


## ORTAK OMUZ YÜKÜ (24 sedye, 30o ve saldırı merdiveni): yük kişinin değil sahnenin düğümü; bebeğin kolu omzun üstüne kalkıyor, modelin eli
## sırığın yanında açık avuçla havada kalıyordu. Yakındaki ağlar omuz ekleminin önünde gövdeye dik düzlemle kesilir: kesitin
## ortası sırığın yeri, eni ve yüksekliği kalınlığı; el kalası kavradığı gibi kavrar. Bir kez aranır, sırık yürürken ağıyla
## birlikte izlenir; uzaklaşırsa yeniden aranır. GDERI_ORTAKYUK0=1 eskisi.
static var _ortakyuk0 := OS.has_environment("GDERI_ORTAKYUK0")
var _ory := {}
var _ory_t := 0
var _ory_say := 0
var _demet: Node3D = null
var _demet_bak := 0


func _ortak_yuk() -> void:
	if _ortakyuk0 or not kisi.has_meta("shoulder_load") or rig.activity != "carry" or kisi.get("_carried") != null:
		return
	var kem := -1
	for z: Dictionary in _zincir:
		if z["tur"] == "kol" and z["yan"] == "r":
			kem = z["kem"][0]
	if kem < 0:
		return
	var S := skel.global_transform * skel.get_bone_global_pose(kem).origin
	var bb := rig.body.global_basis
	var ileri := Vector3(bb.z.x, 0.0, bb.z.z).normalized()
	var dis := Vector3.UP.cross(ileri)
	var n = _ory.get("n")
	if n == null or not is_instance_valid(n) or not (n as Node3D).is_visible_in_tree():
		_ory = {}
		if Time.get_ticks_msec() < _ory_t or _ory_say > 30:
			return
		_ory_t = Time.get_ticks_msec() + 600 + _faz * 40
		_ory_say += 1
		_ory = _ortak_ara(S, ileri, dis)
		if _ory.is_empty():
			_ory = _ortak_ara(S, ileri, dis, true)
		if _ory.is_empty():
			return
		n = _ory["n"]
	var T := (n as Node3D).global_transform
	var O: Vector3 = T * (_ory["p"] as Vector3)
	var u := (T.basis * (_ory["u"] as Vector3)).normalized()
	if u.dot(ileri) < 0.0:
		u = -u
	if u.dot(ileri) < 0.7:
		_ory = {}
		return
	var Pw := O + u * (((S + ileri * float(_ory["on"])) - O).dot(ileri) / u.dot(ileri))
	if (Pw - S).length() > 0.62 or (Pw - S).dot(dis) < -0.16:
		_ory = {}
		return
	_ory_say = 0
	_kalas_tut = [Pw, dis, _ory["ry"], u, (Vector3.UP - u * u.y).normalized(), _ory["rx"]]


## yassi: sırık bulunamadıysa eni YASSI_EN'e, yüksekliği YASSI_BOY'a dek olan yük (omuzdaki kalas) da sayılır; el dış kenarını kavrar
const YASSI_EN := 0.5
const YASSI_BOY := 0.15
const YASSI_KENAR := 0.035      # kenarda elin sardığı payın yarısı

func _ortak_ara(S: Vector3, ileri: Vector3, dis: Vector3, yassi := false) -> Dictionary:
	var F := Transform3D(Basis(dis, Vector3.UP, ileri), S)
	var Fi := F.affine_inverse()
	var en := {}
	var enu := INF
	for id in RenderingServer.instances_cull_aabb(AABB(S - Vector3(0.5, 0.35, 0.5), Vector3(1.0, 0.8, 1.0)), kisi.get_world_3d().scenario):
		var mi := instance_from_id(id) as MeshInstance3D
		if mi == null or mi.mesh == null or mi.skin != null or not mi.is_visible_in_tree():
			continue
		var kis := false      # kişinin, öbür insanların ve oyuncunun parçaları yük değildir
		var e: Node = mi
		while e != null and not kis:
			kis = e is Person or e is Soldier or e is CollisionObject3D
			e = e.get_parent()
		if kis:
			continue
		var yz := mi.mesh.get_faces()
		if yz.size() > 60000:
			continue
		var M := Fi * mi.global_transform
		var ks: Array[Array] = []
		for z0: float in [0.27, 0.34, 0.2, 0.42, 0.12]:
			var k := _kesit(yz, M, z0, yassi)
			if k.size != Vector2.ZERO:
				ks.append([z0, k])
				if ks.size() == 2:
					break
		if ks.size() < 2:
			continue
		var a: Rect2 = ks[0][1]
		var b: Rect2 = ks[1][1]
		var dz: float = float(ks[1][0]) - float(ks[0][0])
		var eg := (b.get_center() - a.get_center()) / dz
		var uz := a.get_center().distance_to(Vector2(0.1, 0.05))
		if eg.length() > 0.8 or uz >= enu:
			continue
		enu = uz
		if a.size.x > 0.2:
			a = Rect2(a.end.x - YASSI_KENAR * 2.0, a.position.y, YASSI_KENAR * 2.0, a.size.y)
		var Mi := mi.global_transform.affine_inverse()
		en = {"n": mi, "p": Mi * (F * Vector3(a.get_center().x, a.get_center().y, ks[0][0])),
			"u": Mi.basis * (F.basis * Vector3(eg.x, eg.y, 1.0).normalized()), "rx": maxf(a.size.x * 0.5, 0.015), "ry": maxf(a.size.y * 0.5, 0.015),
			"on": minf(ks[0][0], KALAS_ON)}
	if GameState.autotest or OS.has_environment("GDERI_ORYYAZ"):
		print("ORTAKYUK %s %s" % [ad, "yok" if en.is_empty() else "%s x=%.2f y=%.2f r=%.3f/%.3f" % [(en["n"] as Node).name,
				(Fi * ((en["n"] as Node3D).global_transform * (en["p"] as Vector3))).x, (Fi * ((en["n"] as Node3D).global_transform * (en["p"] as Vector3))).y, en["rx"], en["ry"]]])
	return en


## Üçgenlerin z = z0 düzlemiyle kesiti: omza en yakın kümenin kutusu (yanal, yükseklik); sırık kalınlığında değilse boş
static func _kesit(yz: PackedVector3Array, M: Transform3D, z0: float, yassi := false) -> Rect2:
	var pt := PackedVector2Array()
	for t in range(0, yz.size(), 3):
		var q := [M * yz[t], M * yz[t + 1], M * yz[t + 2]]
		var uc: Array[Vector2] = []
		for i in 3:
			var a: Vector3 = q[i]
			var b: Vector3 = q[(i + 1) % 3]
			if (a.z < z0) != (b.z < z0):
				var p := a.lerp(b, (z0 - a.z) / (b.z - a.z))
				uc.append(Vector2(p.x, p.y))
		if uc.size() == 2 and minf(uc[0].x, uc[1].x) < 0.6 and maxf(uc[0].x, uc[1].x) > -0.16 and absf(uc[0].y) < 0.5:
			pt.append_array([uc[0], (uc[0] + uc[1]) * 0.5, uc[1]])
			if yassi:      # geniş yüzün köşeleri birbirinden uzak: kenar boyunca sık nokta, yoksa küme kopuyordu
				for i in range(1, ceili(uc[0].distance_to(uc[1]) / 0.025)):
					pt.append(uc[0].move_toward(uc[1], i * 0.025))
	if pt.size() < 6:
		return Rect2()
	var ilk := 0
	for i in pt.size():
		if pt[i].distance_squared_to(Vector2(0.1, 0.05)) < pt[ilk].distance_squared_to(Vector2(0.1, 0.05)):
			ilk = i
	var r := Rect2(pt[ilk], Vector2.ZERO)
	for tur in 8:
		var g := r.grow(0.03)
		var y := r
		for p in pt:
			if g.has_point(p):
				y = y.expand(p)
		if y == r:
			break
		r = y
	if yassi:
		return r if r.size.x > 0.05 and r.size.x < YASSI_EN and r.size.y < YASSI_BOY else Rect2()
	return r if maxf(r.size.x, r.size.y) < 0.2 and maxf(r.size.x, r.size.y) > 0.015 else Rect2()


## ÇALI DEMETİ (32o hendek dolduranlar): demet kişinin çocuğu, ensesinde enine duruyor, yüzünün önünden geçiyor, iki kol boşta
## sarkıyordu. Sağ omza boyuna alınır, sağ el tutar (kalas gibi); sahne demeti gizleyince (hendeğe atınca) kol iner.
func _demet_sina() -> void:
	if _demet == null:
		if _demet_bak > 90 or _ortakyuk0 or rig.activity != "":
			return
		_demet_bak += 1
		if _demet_bak % 30 != 1:
			return
		for c in kisi.get_children():
			if c is Node3D and str(c.get_meta("esya_ad", "")).ends_with("cali_demeti"):
				_demet = c
				break
		if _demet == null:
			return
		var y := Node3D.new()
		y.name = "OmuzYuku"
		y.set_meta("yuk_tur", "plank")
		y.position = Vector3(0.3, 1.43, 0.0)
		kisi.add_child(y)
		var a := Node3D.new()
		a.rotation.y = 0.22      # ön ucu dışa: çalılar yüzün önüne gelmesin
		y.add_child(a)
		_demet.reparent(a, false)
		_demet.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.62, 0.95, 0.62)), Vector3(0, 0, -0.3))
		kisi.set_meta("omuz_yuk", y)
	if not is_instance_valid(_demet):
		_demet_bak = 99
		_demet = null
		kisi.remove_meta("shoulder_load")
		return
	if _demet.visible and rig.activity == "":
		kisi.set_meta("shoulder_load", true)
		rig.activity = "carry"
	elif not _demet.visible and rig.activity == "carry":
		kisi.remove_meta("shoulder_load")
		rig.activity = ""


## Sağ elin kalas tutuşu: [bilek hedefi, el dönüşü, kutup] (iskelet uzayı) ya da boş
func _omuz_kalas_el(z: Dictionary, skel_inv: Transform3D) -> Array:
	if _kalas_tut.is_empty() or z["tur"] != "kol" or z["yan"] != "r":
		return []
	var b: Dictionary = z.get("kv_b", {})
	if b.is_empty():
		return []
	var olc := skel.global_transform.basis.get_scale().x
	var Pw: Vector3 = _kalas_tut[0]
	var dis: Vector3 = _kalas_tut[1]
	var yk: float = _kalas_tut[2]
	var bb := rig.body.global_basis
	var ileri := Vector3(bb.z.x, 0.0, bb.z.z).normalized()
	var u_w: Vector3 = _kalas_tut[3]
	var N: Vector3 = _kalas_tut[4]
	if KALAS_KENAR:
		# G38 KALAS KENARI (GOZ_43_1 md. 10: "avuç altta düz"): el kalası omzun önünde dış kenarından kavrar: avuç kenara, parmaklar üstten
		# içe, başparmak alttan kapanır; ön kol dik, bilek düz (altta tepsi tutar gibi bilek 90° geri kırılıyordu)
		var rk := maxf(yk, 0.018)
		z["kv_tur"] = "kenar"
		z.erase("kv_duz")
		var Pk := Pw + dis * (float(_kalas_tut[5]) - rk)
		return _kavra_son(z, b, skel_inv * Pk, (skel_inv.basis * u_w).normalized(), (skel_inv.basis * N).normalized(), rk / olc, olc,
				(skel_inv.basis * -dis).normalized(), skel_inv.basis * (Vector3.DOWN + dis * 0.6 - ileri * 0.15))
	z["kv_tur"] = "kalas"
	z["kv_yassi"] = true
	# Avuç kalasın alt yüzüne koşut (eğimli kalasta yatay değil: parmak uçları alt yüzden ayrılıyor ya da içine giriyordu):
	# boğum hattı kalasın eni boyunca, parmaklar kalasın boyunca ileri, avuç normali kalasın üst normali
	var A := (skel_inv.basis * dis).normalized()
	var fd := (skel_inv.basis * u_w).normalized()
	var n_ist := (skel_inv.basis * N).normalized()
	var pole := skel_inv.basis * (-Vector3.UP + ileri * 0.25 + dis * 0.35)
	var h := _kavra_son(z, b, skel_inv * Pw, A, fd, yk / olc, olc, n_ist, pole)
	z["kv_duz"] = [Pw, N, yk]
	if GameState.autotest:
		z["kv_N"] = N
		z["kv_en"] = float(_kalas_tut[5])
	return h


## Kolların ve kalçanın son yazımından sonra (aynı karede): kalas son omuza, kalkan son başın üstüne konur; tutan kol(lar)
## ona son omuzdan yeniden çözülür. Kollar katman 2'de omurga ve köprücük dinlenmedeyken (zincir dışı kemikler döngüden
## sonra dinlenmeye yazılır) ve omuz dinlenme yerindeyken çözülür; kalas ise döngüden önce animasyonun omzuna konuyordu:
## yürürken ikisi 10-15 cm ayrı (el kalasın altında havada, avuç 0,1 m). Yürürken leğen de kollardan sonra dinlenme yerine
## döner (omuz ve el 1-4 cm birlikte kayar).
func _tutus_son(wk: float) -> void:
	if _kalas_tut.is_empty() and _kalkan_tut.is_empty():
		return
	if not _kalas_tut.is_empty():
		_omuz_kalas_yerlestir()
	if not _kalkan_tut.is_empty():
		_kalkan_yerlestir()
	if _kalas_tut.is_empty() and _kalkan_tut.is_empty():
		return
	for z: Dictionary in _zincir:
		if z["tur"] != "kol":
			continue
		var kem: Array = z["kem"]
		var donuk := false
		for i in kem:
			if _kol_don.has(i):
				donuk = true      # yürüme başında donmuş kol hedefi (K1 geçişi): o karelerde dokunulmaz
		if donuk:
			continue
		var skel_inv := skel.global_transform.affine_inverse()
		var kel := _omuz_kalas_el(z, skel_inv)
		if kel.is_empty():
			kel = _kalkan_el(z, skel_inv)
		if kel.is_empty():
			continue
		var par := skel.get_bone_parent(kem[0])
		var par_q := Quaternion(skel.get_bone_global_pose(par).basis.orthonormalized()) if par >= 0 else Quaternion.IDENTITY
		var S := skel.get_bone_global_pose(kem[0]).origin
		var g0 := Quaternion(skel.get_bone_global_pose(kem[0]).basis.orthonormalized())
		var g1 := Quaternion(skel.get_bone_global_pose(kem[1]).basis.orthonormalized())
		var hdf: Vector3 = kel[0]
		var g2: Quaternion = kel[1]
		var uzat := clampf((hdf - S).length() / ((float(z["a"]) + float(z["b"])) * 0.995), 1.0, UZAT_EN)
		var sonuc := _ik(z, g0, g1, hdf, uzat, S, kel[2])
		g0 = sonuc[0]
		g1 = sonuc[1]
		if uzat != 1.0 or z.get("uzat", 1.0) != 1.0:
			z["uzat"] = uzat
			_kol_konum(z, uzat)
		z["hedef_w"] = skel.global_transform * hdf
		g1 = _onkol_salinim(z, g0, g1)
		var h := {}
		_burulma_dagit(z, g1.inverse() * g2, h)
		h[kem[0]] = par_q.inverse() * g0
		h[kem[1]] = g0.inverse() * g1
		h[kem[2]] = g1.inverse() * g2
		for i: int in h:
			var q: Quaternion = h[i]
			if wk < 1.0:
				q = skel.get_bone_pose_rotation(i).slerp(q, wk)
			skel.set_bone_pose_rotation(i, q)
		if wk >= 0.99:
			_duz_parmak(z)


## Yassı tutuşta (kalasın ya da başın üstündeki kalkanın altında düz el) dört parmak kökü, parmak ucu eşyanın alt yüzüne
## değecek açıda: modelin dinlenme parmakları avuç düzleminde değil (düz parmağın ucu alt yüzden 1,4-2,1 cm ayrık ya da içinde:
## Nihat, keşiş). Kök eklemin bükülme açısı iki denemeden doğrusal bulunur (ucun yüze uzaklığı açıyla neredeyse doğrusal;
## kökten uca kiriş ~8 cm). z["kv_duz"]: [orta düzlem noktası (dünya), üst normal, yarı kalınlık].
func _duz_parmak(z: Dictionary) -> void:
	var b: Dictionary = z.get("kv_b", {})
	var dz: Array = z.get("kv_duz", [])
	if b.is_empty() or dz.size() < 3 or not b.has("eklem"):
		return
	var P: Vector3 = dz[0]
	var N: Vector3 = dz[1]
	var hedef_d: float = -float(dz[2]) - Kavrama.parmak_yari(b)
	var gx := skel.global_transform
	var y := skel.get_bone_name(z["kem"][2]).substr(0, 2)
	for e: Array in b["eklem"]:
		if int(e[5]) != 1 or not str(e[4]) in ["Index", "Middle", "Ring", "Pinky"]:
			continue
		var uc := skel.find_bone(y + str(e[4]) + "4")
		if uc < 0:
			continue
		var kok: int = e[0]
		var q0: Quaternion = e[1]
		var ax: Vector3 = e[2]
		skel.set_bone_pose_rotation(kok, q0)
		var e0 := ((gx * skel.get_bone_global_pose(uc).origin) - P).dot(N) - hedef_d
		skel.set_bone_pose_rotation(kok, q0 * Quaternion(ax, deg_to_rad(15.0)))
		var e1 := ((gx * skel.get_bone_global_pose(uc).origin) - P).dot(N) - hedef_d
		var a := 0.0
		if absf(e1 - e0) > 1e-5:
			a = clampf(-e0 * 15.0 / (e1 - e0), -25.0, 60.0)
		skel.set_bone_pose_rotation(kok, q0 * Quaternion(ax, deg_to_rad(a)))


## W19 kapı (26, muhafız ok yağmurunda siperde koşuyor): başın üstündeki kalkan (Rig.shield_up; BattleExtras.overhead_shield).
## Bebek kollarını dik yukarı uzatıp (×1,2) kalkanı uzamış bebek elinin üstüne koyuyordu; modelin kolları ona uzanınca
## dümdüz havadaydı, kalkan başın ~30-40 cm üstünde (puanlayıcılar: "iki kol başın üstünde dümdüz", 1/10). Kalkan modelin
## başının (kavuk/miğfer dahil: ölçünün "tepe"si) KALKAN_PAY üstüne, hafif öne eğik (Rig'in açısı) konur; el(ler) kalkanın alt
## yüzünden yassı tutar, dirsekler bükük ve dışa. Alt yüz kalkanın kendi ağından ölçülür (kavisli kalkan, kayış, göbek).
const KALKAN_PAY := 0.04          # başın tepesi ile kalkanın alt yüzü (ortada) arası (m)
const KALKAN_ON := 0.07           # kalkanın ortası başın tepesinin önünde (m)
const KALKAN_EGIM := 0.2          # kalkanın öne eğimi (rad)
const KALKAN_EL_YAN := 0.6        # iki elde el, kalkan yarıçapının bu oranında yanda
const KALKAN_HUCRE := 0.025       # alt yüz ızgarası (kalkanın yerel biriminde)
const KALKAN_ARA := 12            # kalkışın iki hesabı arası en çok (kare; en seyrek kişi 10)
var _kolk = null                    # koldaki kalkanın sürücüsü (kol_kalkan.gd) ya da null
var _kolk_ust: Array = []           # başın üstündeki kalkanın son yeri [düğüm, iskelet uzayında dönüşüm]
var _kalkan_tut: Array = []       # bu karede [kalkan düğümü, ızgara, baş üstü boşluğu (m)] ya da boş


func _kalkan_yerlestir() -> void:
	_kalkan_tut = []
	if rig.shield_up <= 0 or _bas_i < 0:
		return
	var n: Node3D = rig.shield_node
	if n == null or not is_instance_valid(n) or not n.is_visible_in_tree():
		return
	var iz := _kalkan_izgara(n)
	if iz.is_empty():
		return
	var gx := skel.global_transform
	# Başın tepesi (dünya): baş kemiği + dinlenmedeki tepe yüksekliği (şapka dahil; küçültülen başta bas_k kadar), başın dönüşüyle
	var hr := skel.get_bone_global_rest(_bas_i)
	var tepe_ust: float = (float(model_olcu(skel, ad)["tepe"]) + (_sirt.U if _sirt else 0.0) - hr.origin.y) * float(oran(skel, ad)["bas_k"])
	var hp := skel.get_bone_global_pose(_bas_i)
	var don := hp.basis.orthonormalized() * hr.basis.orthonormalized().inverse()
	var T := gx * (hp.origin + don * Vector3(0, tepe_ust, 0))
	var bb := rig.body.global_basis
	var ileri := Vector3(bb.z.x, 0.0, bb.z.z).normalized()
	var dis := Vector3(bb.x.x, 0.0, bb.x.z).normalized()
	var sc := bb.get_scale().y
	# Yüz (+Z) yukarı, öne eğik (önden gelen oka; Rig._shield_arms 0,12) ve başın biraz önünde: dirsekler öne gelir (kalkan
	# tam tepede ve yatayken kollar dik yukarı kalkıyordu); yerel +Y geriye, +X kişinin sağına
	var B := Basis(dis, Vector3.UP, ileri) * Basis.from_euler(Vector3(-PI * 0.5 + KALKAN_EGIM, 0.0, 0.0))
	var L := Vector3(float(iz["cx"]), float(iz["cy"]), float(iz["z_orta"]))
	var hedef := T + Vector3.UP * KALKAN_PAY * sc + ileri * KALKAN_ON * sc
	var Bs := B.scaled(n.global_basis.get_scale())
	# Düğümün dönüşü B·duz: levha uzayındaki nokta B ile dünyaya (levhanın normali B'nin +Z'si)
	var hx := Transform3D(Bs * (iz["duz"] as Basis), hedef - Bs * L)
	if n.has_meta("kalkan_kalk"):
		# G38: ön koldaki kalkan başın üstüne kayarak kalkar (BattleExtras.kalkan_kaldir); eller kalkanla gider
		var kf := _kare_no()
		var kg := kf - int(n.get_meta("kalkan_f", kf))
		if not n.has_meta("kalkan_x0") or kg > KALKAN_ARA:
			# Yeni kaldırış ya da yarıda kesilmiş (siper bitti, kişi gizlendi): kalkanın şimdiki yerinden
			n.set_meta("kalkan_x0", gx.affine_inverse() * n.global_transform)
			n.set_meta("kalkan_t", 0.0)
			kg = 0
		n.set_meta("kalkan_f", kf)
		n.set_meta("kalkan_t", float(n.get_meta("kalkan_t")) + float(kg) * get_process_delta_time())      # seyreltilen kareler de
		var kw := smoothstep(0.0, 1.0, float(n.get_meta("kalkan_t")) / maxf(float(n.get_meta("kalkan_kalk")), 0.01))
		if kw >= 1.0:
			for m in ["kalkan_kalk", "kalkan_x0", "kalkan_t", "kalkan_f"]:
				n.remove_meta(m)
		else:
			hx = (gx * (n.get_meta("kalkan_x0") as Transform3D)).interpolate_with(hx, kw)
			hx.origin += ileri * KALKAN_YAY * sc * sin(PI * kw)      # başın önünden dolanır (içinden geçiyordu)
	n.global_transform = hx
	_kolk_ust = [n, gx.affine_inverse() * hx]      # ön kola inerken buradan kayar (kol_kalkan.gd)
	_kalkan_tut = [n, iz, (n.global_transform * L - T).dot(Vector3.UP)]


## Kalkanın alt yüzü: levhanın düzlemine çevrilmiş (aşağıda) yerel xy ızgarasında her hücrenin en alttaki noktası; düğüm başına
## bir kez (görünür ağlardan: model takılınca yordamsal ağlar gizli). Üçgenler örneklenir (az köşeli modelde köşelerle ızgara
## boş kalıyordu). Levhanın normali alan ağırlıklı üçgen normallerinden: Bizans kalkanı modeli kalibrede yüz ekseninden ~22°
## dönük (+Z değil), yatay konunca bir kenarı 16 cm aşağıda, öbürü yukarıdaydı (eğik kalkan; o yandaki kol erimin ötesine
## uzuyordu). "duz": yerelden levha uzayına dönüş (levha normali +Z).
func _kalkan_izgara(n: Node3D) -> Dictionary:
	if n.has_meta("gd_kalkan_iz"):
		return n.get_meta("gd_kalkan_iz")
	var ters := n.global_transform.affine_inverse()
	var ucg := PackedVector3Array()
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.name == &"KalkanKayis":
			continue
		var xf := ters * mi.global_transform
		for si in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var arr := mi.mesh.surface_get_arrays(si)
			if arr.size() <= Mesh.ARRAY_INDEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ix = arr[Mesh.ARRAY_INDEX]
			if ix is PackedInt32Array and (ix as PackedInt32Array).size() >= 3:
				for t in (ix as PackedInt32Array).size() / 3:
					ucg.append(xf * v[ix[t * 3]])
					ucg.append(xf * v[ix[t * 3 + 1]])
					ucg.append(xf * v[ix[t * 3 + 2]])
			else:
				for t in v.size() / 3 * 3:
					ucg.append(xf * v[t])
	if ucg.size() < 3:
		return {}
	var nt := Vector3.ZERO
	for t in ucg.size() / 3:
		var cr := (ucg[t * 3 + 1] - ucg[t * 3]).cross(ucg[t * 3 + 2] - ucg[t * 3])
		nt += cr * signf(cr.z) if absf(cr.z) > 1e-9 else Vector3.ZERO
	if nt.length() < 1e-9 or nt.normalized().z < 0.5:
		nt = Vector3.BACK
	var don := KolKalkan.ceyrek(n)      # Osmanlı kalkanı kolda çeyrek dönük (kulpu yatay modellenmiş): başın üstünde de öyle, kalkarken dönmez
	var duz := Basis(Vector3.BACK, don) * Basis(Quaternion(nt.normalized(), Vector3.BACK))
	var alt := {}
	var mn := Vector3(INF, INF, INF)
	var mx := -mn
	for t in ucg.size() / 3:
		var a := duz * ucg[t * 3]
		var b := duz * ucg[t * 3 + 1]
		var c := duz * ucg[t * 3 + 2]
		var m := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / (KALKAN_HUCRE * 0.7)), 1, 16)
		for i in m + 1:
			for j in m + 1 - i:
				var p := a + (b - a) * (float(i) / m) + (c - a) * (float(j) / m)
				mn = mn.min(p)
				mx = mx.max(p)
				var k := Vector2i(floori(p.x / KALKAN_HUCRE), floori(p.y / KALKAN_HUCRE))
				if p.z < float(alt.get(k, INF)):
					alt[k] = p.z
	var c0 := (mn + mx) * 0.5
	var R := maxf(mx.x - mn.x, mx.y - mn.y) * 0.5
	var iz := {"alt": alt, "cx": c0.x, "cy": c0.y, "R": R, "duz": duz, "don": don, "mn": mn, "mx": mx}
	iz["z_orta"] = _kalkan_alt(iz, Vector2(c0.x, c0.y), R * 0.35)
	if float(iz["z_orta"]) == INF:
		iz["z_orta"] = mn.z
	n.set_meta("gd_kalkan_iz", iz)
	return iz


## Alt yüzün en alt noktası (levha uzayında z), xy'nin r yakınındaki hücrelerde; yoksa INF
func _kalkan_alt(iz: Dictionary, xy: Vector2, r: float) -> float:
	var alt: Dictionary = iz["alt"]
	var en := INF
	var k0 := Vector2i(floori((xy.x - r) / KALKAN_HUCRE), floori((xy.y - r) / KALKAN_HUCRE))
	var k1 := Vector2i(floori((xy.x + r) / KALKAN_HUCRE), floori((xy.y + r) / KALKAN_HUCRE))
	for i in range(k0.x, k1.x + 1):
		for j in range(k0.y, k1.y + 1):
			var k := Vector2i(i, j)
			if not alt.has(k):
				continue
			var m := Vector2((i + 0.5) * KALKAN_HUCRE, (j + 0.5) * KALKAN_HUCRE)
			if m.distance_to(xy) <= r + KALKAN_HUCRE * 0.71:
				en = minf(en, float(alt[k]))
	return en


## Başın üstündeki kalkanı tutan el: [bilek hedefi, el dönüşü, kutup] (iskelet uzayı) ya da boş. İki elde (shield_up 2) eller
## yarıçapın KALKAN_EL_YAN oranında iki yanda, tek elde (1) yalnız sol el ortaya yakın. Avuç yukarı, alt yüze düz; parmaklar
## içe ve hafif geriye (tepside olduğu gibi), dirsek dışa ve öne.
func _kalkan_el(z: Dictionary, skel_inv: Transform3D) -> Array:
	if _kalkan_tut.is_empty() or z["tur"] != "kol":
		return []
	var iki := rig.shield_up >= 2
	if z["yan"] == "r" and not iki:
		return []
	var b: Dictionary = z.get("kv_b", {})
	if b.is_empty():
		return []
	var n: Node3D = _kalkan_tut[0]
	var iz: Dictionary = _kalkan_tut[1]
	var R: float = iz["R"]
	var sg := 1.0 if z["yan"] == "r" else -1.0
	var xy := Vector2(float(iz["cx"]) + sg * (KALKAN_EL_YAN if iki else 0.15) * R, float(iz["cy"]) - 0.1 * R)
	var zu := _kalkan_alt(iz, xy, KALKAN_HUCRE * 1.2)
	if zu == INF:
		zu = float(iz["z_orta"])
	# Alt yüzün yerel eğimi (yan ve ileri komşu noktalardan; kayış/göbek tümseğinde en çok 25°)
	var dd := 0.05 * maxf(R / 0.3, 0.5)
	var e := PackedFloat32Array()
	for o: Vector2 in [Vector2(dd, 0), Vector2(-dd, 0), Vector2(0, dd), Vector2(0, -dd)]:
		var zz := _kalkan_alt(iz, xy + o, KALKAN_HUCRE * 1.2)
		e.append(zu if zz == INF else zz)
	var Nl := Vector3(-(e[0] - e[1]) / (2.0 * dd), -(e[2] - e[3]) / (2.0 * dd), 1.0).normalized()
	if Nl.z < cos(deg_to_rad(25.0)):
		Nl = Vector3(Nl.x, Nl.y, 0.0).normalized() * sin(deg_to_rad(25.0)) + Vector3(0, 0, cos(deg_to_rad(25.0)))
	var di: Basis = (iz["duz"] as Basis).inverse()
	var nb := n.global_basis.orthonormalized()
	var N := (nb * (di * Nl)).normalized()
	var olc := skel.global_transform.basis.get_scale().x
	var yk := 0.004
	var Pw := n.global_transform * (di * Vector3(xy.x, xy.y, zu)) + N * yk
	var bb := rig.body.global_basis
	var ileri := Vector3(bb.z.x, 0.0, bb.z.z).normalized()
	var dis := Vector3(bb.x.x, 0.0, bb.x.z).normalized()
	var fdw := -dis * sg * 0.85 - ileri * 0.35
	fdw = (fdw - N * fdw.dot(N)).normalized()
	var Aw := N.cross(fdw).normalized()
	z["kv_tur"] = "kalkan_ust"
	z["kv_yassi"] = true
	# dirsek aşağı-öne (BURIZ ölçümü: omuz burulması 138-153° → 105-129°, dirsek kemeri aynı)
	var pole := skel_inv.basis * (dis * sg * 0.3 + ileri * 0.6 - Vector3.UP)
	var h := _kavra_son(z, b, skel_inv * Pw, (skel_inv.basis * Aw).normalized(), (skel_inv.basis * fdw).normalized(), yk / olc, olc,
		(skel_inv.basis * N).normalized(), pole)
	z["kv_duz"] = [Pw, N, yk]
	if GameState.autotest:
		z["kv_N"] = N
		z["kv_en"] = R * n.global_basis.get_scale().x
	# G38: kalkan kalkarken eller son pozlarından kalkana kayar (Person._el_karis; BattleExtras.kalkan_kaldir)
	var ekh := _el_hedef_karis(z, h[0], h[1], h[2])
	if ekh.is_empty():
		return h
	# Parmakların değeceği yüz de elle gider (_duz_parmak; yoksa yoldaki parmaklar kalkanın son yerine uzanıyordu)
	var dq := (ekh[1] as Quaternion) * (h[1] as Quaternion).normalized().inverse()
	var gx := skel.global_transform
	z["kv_duz"] = [gx * ((ekh[0] as Vector3) + dq * (skel_inv * Pw - (h[0] as Vector3))), (gx.basis * (dq * (skel_inv.basis * N))).normalized(), yk]
	return ekh


const KALKAN_YAY := 0.34      # kalkan kalkarken öne doğru yayın yüksekliği (m)

## Uzun eşya (mızrak, kürek sapı, sopa): bebeğin avucu modelin kolunun yetmediği yerdeyse el eşyanın ekseni boyunca
## yetişilen en yakın noktayı tutar (eşya yerinde kalır). Kısa eşyada avuç noktası kalır (kol en çok uzanır).
func _tutus(z: Dictionary, el: Node3D, hdf: Vector3, skel_inv: Transform3D) -> Vector3:
	var s: Vector3 = z["s"]
	var erim: float = (z["a"] + z["b"]) * 0.97
	if (hdf - s).length() <= erim:
		return hdf
	# Eşyanın ekseni dirsek uzayında önbellekte (dirseğin çocukları değişince yeniden ölçülür)
	var n := el.get_child_count()
	if z.get("tut_n", -1) != n:
		z["tut_n"] = n
		z["tut_u"] = _esya_ekseni(el)
	var u: PackedVector3Array = z["tut_u"]
	if u.size() < 2:
		return hdf
	var xf := skel_inv * el.global_transform
	var a := xf * u[0]
	var b := xf * u[1]
	if a.distance_to(b) < 0.25 / maxf(olcek, 0.01):
		return hdf
	# Eksen üstünde, avuç noktasına en yakın yerden erim küresine en yakın nokta
	var p0 := Geometry3D.get_closest_point_to_segment(hdf, a, b)
	var en := p0
	var en_f := 1e9
	for k in 17:
		var p := a.lerp(b, k / 16.0)
		var f := maxf((p - s).length() - erim, 0.0) + (p - p0).length() * 0.05
		if f < en_f:
			en_f = f
			en = p
	return en


## Elde tutulan en uzun parçanın kendi (yerel) en uzun ekseninin uçları, dirsek uzayında (eğik sapta dünya kutusu ekseni
## sapın dışına düşer). Uzun parça yoksa boş.
func _esya_ekseni(el: Node3D) -> PackedVector3Array:
	var wr := el.get_node_or_null("Wrist")
	var en_uz := 0.0
	var uclar := PackedVector3Array()
	var inv := el.global_transform.affine_inverse()
	for c in el.get_children():
		if c == wr or not c is Node3D or not (c as Node3D).visible or c.has_meta("not_held") or c is MeshInstance3D and _gizli.has(c):
			continue
		for m in ([c] if c is MeshInstance3D else []) + c.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if not mi.visible or _gizli.has(mi) or mi.mesh == null:
				continue
			var la := mi.get_aabb()
			var xf: Transform3D = inv * mi.global_transform
			for e in 3:
				var ev := Vector3.ZERO
				ev[e] = la.size[e]
				var w := xf.basis * ev
				if w.length() > en_uz:
					en_uz = w.length()
					var o := la.position + la.size * 0.5
					uclar = PackedVector3Array([xf * (o - ev * 0.5), xf * (o + ev * 0.5)])
	return uclar


## İki kemikli IK (iskelet uzayı): zincirin kökü dinlenmedeki yerinde, uç hedefe; diz/dirsek aktarılan pozun düzleminde
func _ik(z: Dictionary, g0: Quaternion, g1: Quaternion, hdf: Vector3, k := 1.0, s_ := Vector3.INF, pole_ist := Vector3.ZERO) -> Array:
	var s: Vector3 = z["s"] if s_ == Vector3.INF else s_
	var a: float = z["a"] * k
	var b: float = z["b"] * k
	var e0: Vector3 = s + g0 * (z["off1"] as Vector3) * k
	var u0: Vector3 = e0 + g1 * (z["off2"] as Vector3) * k
	var to := hdf - s
	var dist := clampf(to.length(), absf(a - b) + 0.001, a + b - 0.0005)
	if to.length() < 0.0001:
		return [g0, g1]
	var u := to.normalized()
	var cos_a := clampf((a * a + dist * dist - b * b) / (2.0 * a * dist), -1.0, 1.0)
	var sin_a := sqrt(1.0 - cos_a * cos_a)
	var pole := (e0 - s) - u * (e0 - s).dot(u)
	# G27: istenen dirsek yönü (uzun sapı rahat tutan kolda dirsek geride ve dışta)
	if pole_ist != Vector3.ZERO:
		var pi_ := pole_ist - u * pole_ist.dot(u)
		if pi_.length() > 0.05:
			pole = pi_
	if pole.length() < 0.0001:
		pole = (u0 - s).cross(u).cross(u)
		if pole.length() < 0.0001:
			return [g0, g1]
	pole = pole.normalized()
	var e := s + u * cos_a * a + pole * sin_a * a
	var q1 := Quaternion((e0 - s).normalized(), (e - s).normalized())
	var n0 := q1 * g0
	var n1 := q1 * g1
	var u1 := e + n1 * (z["off2"] as Vector3) * k
	var t := s + u * dist
	var q2 := Quaternion((u1 - e).normalized(), (t - e).normalized())
	return [n0, q2 * n1]


## KATMAN 1 AYAK KİLİDİ: yerinde yürüyen animasyonda basan ayak tam sabit gitmez (topuk basışı, hız kestirimi): ayak
## animasyonun en alçak noktasına indiği an dünyada kilitlenir, kalkana dek bacak iki kemikli IK ile oraya uzanır;
## kalkınca fark 0,12 sn'de söner. Kilit bacak boyunu aşarsa (dönüş, ışınlanma) bırakılır.
const KILIT_ESIK := 0.012
const KILIT_BIRAK := 0.025
const KILIT_SON := 0.12

func _ayak_kilit(dt: float) -> void:
	var dur := rig.speed <= YURU_ESIK
	var gx := skel.global_transform
	var gi := gx.affine_inverse()
	var k := 0
	for z: Dictionary in _zincir:
		if z["tur"] != "bacak":
			continue
		var kem: Array = z["kem"]
		var par := skel.get_bone_parent(kem[0])
		var pg := skel.get_bone_global_pose(par)
		var t0 := skel.get_bone_global_pose(kem[0])
		var t1 := skel.get_bone_global_pose(kem[1])
		var t2 := skel.get_bone_global_pose(kem[2])
		var ayak := t2.origin
		var min_y: float = _hip_ort.get("@ayak_%s_%d" % [_anim, kem[2]], 0.0)
		var yerde := ayak.y < min_y + (KILIT_ESIK if _kilit[k] == Vector3.INF else KILIT_BIRAK) and not dur
		var hdf := Vector3.INF
		if yerde:
			if _kilit[k] == Vector3.INF:
				_kilit[k] = gx * ayak
			hdf = gi * (_kilit[k] as Vector3)
			hdf.y = ayak.y
			# Bacak yetmiyorsa topuk kalkar: yatay kilit kalır, hedef bacak boyuna sığacak kadar yükselir
			var boy: float = (z["a"] + z["b"]) * 0.998
			var yat := Vector2(hdf.x - t0.origin.x, hdf.z - t0.origin.z).length()
			if (hdf - t0.origin).length() > boy and yat < boy:
				hdf.y = maxf(hdf.y, t0.origin.y - sqrt(boy * boy - yat * yat))
			if yat >= boy or Vector2(hdf.x - ayak.x, hdf.z - ayak.z).length() > 0.25:
				_kilit[k] = Vector3.INF
				hdf = Vector3.INF
			else:
				_kilit_ek[k] = hdf - ayak
		else:
			_kilit[k] = Vector3.INF
			var ek: Vector3 = _kilit_ek[k]
			if ek.length() > 0.0005:
				_kilit_ek[k] = ek.move_toward(Vector3.ZERO, ek.length() * clampf(dt / KILIT_SON, 0.0, 1.0) + 0.0005)
				hdf = ayak + (_kilit_ek[k] as Vector3)
		if hdf != Vector3.INF:
			var g0 := Quaternion(t0.basis.orthonormalized())
			var g1 := Quaternion(t1.basis.orthonormalized())
			var g2 := Quaternion(t2.basis.orthonormalized())
			var r := _ik(z, g0, g1, hdf, 1.0, t0.origin)
			skel.set_bone_pose_rotation(kem[0], Quaternion(pg.basis.orthonormalized()).inverse() * r[0])
			skel.set_bone_pose_rotation(kem[1], (r[0] as Quaternion).inverse() * r[1])
			skel.set_bone_pose_rotation(kem[2], (r[1] as Quaternion).inverse() * g2)
		k += 1


## ---------------------------------------------------------------------------------------------------------------------
## G34 YERE BASMA (sahibi: "karakterler yere basmıyor kayıyor"). Ayrıntı scripts/npc/g_ayak.gd.

## G37 GÖVDE EYLEMSİZLİĞİ. Sahne betikleri kişiyi çoğu yerde doğrusal tween'le yürütüyor (Handover, sokağa yaklaşma, iç oğlanı):
## kök tek karede 0'dan 1,4 m/sn'ye çıkıyor, tek karede duruyor. Duran gövde öndeki ayağın 30-40 cm gerisinde kalıyor, kişi
## geriye yaslı yarım hamlede bekleyip ön ayağını geri çekiyordu (12 Nihat yürüyüşten duruşa: iki kör eleştirmen 4/4).
## Görünen gövde (rig.body: model, bebek, eldeki eşya) kökü kritik sönümlü yayla izler: yürürken 2v/ω geride (en çok EY_GERI),
## kök durunca aradaki yolu yavaşlayarak kapatır ve öndeki ayağın üstüne gelir. Çarpışma ve oyun kökte kalır. Dikey eksen
## karışmaz. Işınlanma, yatık kişi, gövde konumuna başka yazan (tırmanma, duruş takımı, dayanma) varken bırakılır.
## Hız ve adım boyu da artık görünen gövdeninki (0,08 sn süzgeç gerekmez). GDERI_EYLEM0=1: eskisi
static var _eylem37 := not OS.has_environment("GDERI_EYLEM0")
const EY_W := 8.5
const EY_GERI := 0.28
const EY_ISIN := 0.6
const EY_DUR := 0.04      # kök bu kadar süredir kıpırdamıyorsa durmuştur (fizik karesi çizim karesinden seyrek olabilir)
## G43 TİTREYEN KÖK: kalabalıkta koşanların kökünü (battle_extras, Unclip) itişme kare kare 5-40 cm yana ya da geri atıyor, yol
## kapanınca birkaç kare durduruyor. Yay sertliği anlık hızdan hesaplanınca o sıçramada sertleşip gövdeyi de sıçratıyor, klip
## yarım saniyede 6-9 kez yürü/koş/dur değiştiriyordu (26: dakikada 245 titreme). Sertlik artık EY_SUZ sn'lik net hızdan;
## son EY_KESIK_T sn içinde durup yeniden yürümüş kök ancak EY_KESIK_DUR sn kıpırdamazsa durmuş sayılır. GDERI_KESIK0=1: eskisi
static var _kesik43 := not OS.has_environment("GDERI_KESIK0")
const EY_SUZ := 0.1
const EY_HIZ_EN := 7.0        # tek karelik itiş (24 m/sn) süzgeci doldurmasın
const EY_KESIK_T := 1.0
const EY_KESIK_DUR := 0.24
var _ey_us := Vector3.ZERO    # kökün süzülmüş (net) hızı
var _ey_kesik := 0.0          # > 0: kök yakınlarda durup yeniden yürüdü (kalan süre)
var _ey_yurudu := false       # son yarım saniyede yürüdü

## Kök yürüyor ama görünen gövde geri dönüşte ya da itişte bir an yavaşladı (en çok EY_YOLDA sn): bu bir duruş değil, klip
## yürüyüşte kalır (yavaş ve kısa adım); eskiden koş -> dur -> yürü -> koş gidiyordu
const EY_YOLDA := 0.35
var _ey_yavas_t := 0.0

func _yolda() -> bool:
	return _kesik43 and _eylem37 and _ayak34 and not _kok_durdu() and _ey_yavas_t < EY_YOLDA and _ey_us != Vector3.ZERO


func _kok_durdu() -> bool:
	return _ey_dur_t >= (EY_KESIK_DUR if _kesik43 and _ey_kesik > 0.0 else EY_DUR)


var _ey_dur_t := 0.0
var _ey_p := Vector3.INF      # görünen gövdenin yeri (ebeveyn uzayı)
var _ey_v := Vector3.ZERO
var _ey_kok := Vector3.INF
var _ey_ofs := Vector2.ZERO   # gövdeye son yazılan (kişi uzayı x, z)
var _ey_brk := Vector2.ZERO   # başka yazar gövdeyi alırken yürüyüşten kalan ötelememiz
var _ey_dis := Vector2.ZERO   # başkasının son yazdığı öteleme
var _ey_par := 0

## Görünen gövdenin köke göre yeri (ebeveyn uzayı)
func govde_kok() -> Vector3:
	if _ey_ofs == Vector2.ZERO:
		return kisi.position
	return kisi.position + kisi.basis * Vector3(_ey_ofs.x, 0.0, _ey_ofs.y)


## Kök durdu, gövde aradaki yolu kapatıyor: kalan yol (ebeveyn uzayı). Yürüyorsa ya da duruyorsa sıfır.
## GAyak son adımları kökün duracağı yerdeki duruş evine atar (öndeki ayak sonradan geri çekilmez)
func ey_kalan() -> Vector3:
	if not _eylem37 or not _kok_durdu() or _ey_ofs == Vector2.ZERO:
		return Vector3.ZERO
	return kisi.position - govde_kok()


func _eylem(dt: float, p: Vector3) -> bool:
	var b := rig.body
	if b == null or dt <= 0.0:
		return false
	var par := kisi.get_parent()
	var pid := par.get_instance_id() if par != null else 0
	var bizim := absf(b.position.x - _ey_ofs.x) < 1e-4 and absf(b.position.z - _ey_ofs.y) < 1e-4
	var bos := absf(b.position.x) < 1e-4 and absf(b.position.z) < 1e-4
	if not bizim and not bos:
		var yer := Vector2(b.position.x, b.position.z)
		if _ey_brk != Vector2.ZERO and rig.lock == 0 and yer == _ey_dis and yer.distance_to(_ey_brk) < 0.1:
			# Yazan işini bitirip gövdeyi aldığı yere koydu (3 tepsi: yürüyüş kapanırken devraldı): öteleme yine bizim, yay
			# kapatır. Yoksa gövde kökün 27 cm gerisinde kalıyordu
			_ey_ofs = yer
			_ey_brk = Vector2.ZERO
			_ey_par = pid
			_ey_kok = p
			_ey_p = govde_kok()
			_ey_v = Vector3.ZERO
			_ey_dur_t = EY_DUR      # kök duruyor (yürüyorsa sonraki karede sıfırlanır)
			rig.govde_ofs = _ey_ofs
			return true
		_ey_dis = yer
		# Gövdenin yerini başkası yazıyor
		if _ey_ofs != Vector2.ZERO:
			_ey_brk = _ey_ofs if _ey_us != Vector3.ZERO else Vector2.ZERO
		_ey_p = Vector3.INF
		_ey_ofs = Vector2.ZERO
		rig.govde_ofs = Vector2.ZERO
		_ey_us = Vector3.ZERO      # _yolda(): eski yürüyüş sürüyor sayılmasın
		if Rig.EGIL43:
			# Kökün durduğu yine sayılır (eski duruş değil, bu karenin yolu): sayaç donunca durup eğilen kişi iş boyunca (1,7 sn)
			# yürüme klibinde, bir ayağı parmak ucunda öbürü havada kalıyordu
			var yol := Vector2(p.x - _ey_kok.x, p.z - _ey_kok.z).length() if _ey_kok != Vector3.INF else 0.0
			_ey_kok = p
			_ey_dur_t = _ey_dur_t + dt if yol < 0.02 * dt else 0.0
			_ey_v = Vector3.ZERO
			_ey_kesik = 0.0
		else:
			_ey_dur_t = 0.0      # _kok_durdu(): eski duruş da sayılmasın (hız kökün kendi hızından)
		return false
	_ey_brk = Vector2.ZERO      # gövde yine bizim: eski devralış kaydı sonraki yazarda sayılmasın
	var kok := _ey_kok
	_ey_kok = p
	if _ey_p == Vector3.INF or pid != _ey_par or dt > 0.4 or kisi.basis.y.normalized().y < 0.95 \
			or Vector2(p.x - kok.x, p.z - kok.z).length() > maxf(EY_ISIN, 6.0 * dt):
		_ey_par = pid
		_ey_p = p
		_ey_v = Vector3.ZERO
		_ey_us = Vector3.ZERO
		if _ey_ofs != Vector2.ZERO:
			_ey_ofs = Vector2.ZERO
			b.position.x = 0.0
			b.position.z = 0.0
		rig.govde_ofs = Vector2.ZERO
		return true
	var u := Vector3(p.x - kok.x, 0.0, p.z - kok.z) / dt
	var dur := u.length() < 0.02
	_ey_kesik = maxf(_ey_kesik - dt, 0.0)
	if not dur and _ey_dur_t >= EY_DUR and _ey_yurudu:
		_ey_kesik = EY_KESIK_T      # durduktan hemen sonra yeniden yürüdü
	_ey_dur_t = _ey_dur_t + dt if dur else 0.0
	_ey_yurudu = not dur or (_ey_yurudu and _ey_dur_t < 0.5)
	_ey_us = _ey_us.lerp(u.limit_length(EY_HIZ_EN), 1.0 - exp(-dt / EY_SUZ))
	_ey_yavas_t = _ey_yavas_t + dt if _ey_v.length() < 0.3 else 0.0
	var w := maxf(EY_W, 2.0 * maxf((_ey_us if _kesik43 else u).length(), _ey_v.length()) / EY_GERI)
	# x'' = -w²(x - kök) - 2w x', kök dt boyunca u hızında: tam çözüm (kare hızından bağımsız)
	var ger := u * (2.0 / w)
	var y0 := Vector3(_ey_p.x - kok.x, 0.0, _ey_p.z - kok.z) + ger
	var y1 := (_ey_v - u) + y0 * w
	var e := exp(-w * dt)
	var yon := (y0 + y1 * dt) * e - ger
	_ey_v = (_ey_v - u - y1 * w * dt) * e + u
	if yon.length_squared() < 1e-6 and _ey_v.length_squared() < 1e-4 and u == Vector3.ZERO:
		yon = Vector3.ZERO
		_ey_v = Vector3.ZERO
	_ey_p = Vector3(p.x + yon.x, p.y, p.z + yon.z)
	var y := kisi.basis.inverse() * yon
	var o := Vector2(y.x, y.z)
	if o != _ey_ofs:
		b.position.x = o.x
		b.position.z = o.y
		_ey_ofs = Vector2(b.position.x, b.position.z)
	rig.govde_ofs = _ey_ofs
	return true


## Kişinin kendi hızı: kökün (ebeveyn uzayında) konum farkı, 0,08 sn yumuşatma. Rig.speed 0,17 sn yumuşatılıyor:
## kalkışta ve duruşta animasyon kişinin gerisinde kalıyor, basan ayak kayıyordu.
func _hiz34(dt: float) -> void:
	var p := kisi.position
	if _eylem37 and _eylem(dt, p):
		_vel34 = _ey_v
	elif _lp34 != Vector3.INF and dt > 0.0:
		var d := Vector3(p.x - _lp34.x, 0.0, p.z - _lp34.z)
		if d.length() < 2.0:
			_vel34 = _vel34.lerp(d / dt, clampf(dt / 0.08, 0.0, 1.0))
		else:
			_vel34 = Vector3.ZERO
	_lp34 = p
	_v34 = _vel34.length()
	if dt > 0.0:
		if not is_nan(_kyuru_y):
			_kyuru_vy = lerpf(_kyuru_vy, clampf((p.y - _kyuru_y) / dt, -20.0, 20.0), clampf(dt / 0.08, 0.0, 1.0))
		_kyuru_y = p.y
	var yaw := kisi.rotation.y
	if dt > 0.0 and not is_nan(_yaw34):
		_don34 = lerpf(_don34, absf(wrapf(yaw - _yaw34, -PI, PI)) / dt, clampf(dt / 0.08, 0.0, 1.0))
	_yaw34 = yaw
	if _ayak34 and (_v34 > 0.15 or _don34 > 0.1) and _seyrek > 1:
		_seyrek_t = 0.0      # G34b: yürümeye başlayan seyrek kişi bir sonraki karede her kareye geçer (seyrekte model kökle katı gidiyor, basan ayak kayıyordu; seyreltme yarım saniyede bir ölçülüyordu)


## G34b: seyreltilmiş (her karede güncellenmeyen) kişide kök son güncellemeden beri yatayda 1 cm'den çok kıpırdadı ya da
## döndü mü (yakında, ışın menzilinde ve bacaklar animasyondan). Seyrek karede model kökle katı gidiyor, basan ayak kayıyordu;
## seyreltme yarım saniyede bir ölçüldüğü için yürümeye başlayan kişi 3–4 kare böyle kalıyordu
func _ayak34_kipirdadi() -> bool:
	if _ayak34 and _wa <= 0.0 and _seyrek > 1 and _seyrek <= 3 and _lp34 != Vector3.INF and (_kyuru or _bbk):
		# W20 (#64): bacağı bebekten gelen seyrek kişi yürütülmeye başlayınca (betik tween'i) hızı 2–3 kare geç ölçülüyor, o
		# sürede modeli kökle katı kayıyordu (30o: v34 0,00 yazarken kök 1,3 m/sn)
		var pk := kisi.position
		return Vector2(pk.x - _lp34.x, pk.z - _lp34.z).length() > 0.01
	if not _ayak34 or _seyrek <= 1 or _wa <= 0.0 or _lp34 == Vector3.INF or _ga == null or not _ga.isin:
		return false
	var p := kisi.position
	return Vector2(p.x - _lp34.x, p.z - _lp34.z).length() > 0.01 or (not is_nan(_yaw34) and absf(wrapf(kisi.rotation.y - _yaw34, -PI, PI)) > 0.01)


## Katman 2'de bacaklar animasyondan mı (ayakta duran ya da yürüyen: konuşan, jest yapan, eşya taşıyan, bakan)? Bacağı
## gerçekten kullananlar bebekten: oturma, çömelme/diz çökme, binme, yatma, tırmanma, duruş takımı, eğilen/devrilen
## gövde ve bebeğin bacağını sahne betiğinin oynattığı her şey (tekme, adım pozu, iş duruşu: bacak FK'si dik değil).
## W20 FX-F ONARIM (madde 5; çürütücü curut1/s26 serit_26_sipahi-1_yuru2_tam34 #5-#11, sipahi-3_yuru_tam34 #0-#3, v 1,1 m/sn:
## ayaklar bitişik, adım yok, kayıyor; GDERI_FXF0 tabanında da log ayak_kayma ADAY 0,38-0,65 m, kayma_hiz 3,3): hücumda merdivene
## koşan (assault.gd _climber_step yaklaşma, gun_range, 30o, rout, night_army) Rig.activity'si "run_a"/"run_b" koşu pozu
## (Crowd'un pişmiş koşanından kalma), kişi tırmanan diye "climber" iminde. _bacak_anim_mi climber imi ve iş yüzünden bacağı
## bebeğe veriyordu: bebek yürürken (Rig yürüyüş dalı, koşu pozu yürürken hiç uygulanmaz) kısa genlikli yordamsal salınım,
## GAyak'sız; ayak yere basmıyor, kök 1,1 m/sn kayıyor. Koşu pozu + yürüyor + merdivende değil (ClimbAnim yok): bacak klipten
## (walk/run hızla, GAyak kilidi) ve kol salınımı klibin evresinde (_kol_salla). GDERI_FXFO0=1 / GDERI_FXF0=1: eskisi
const KOSU_POZ := ["run_a", "run_b", "run_m", "run_ta", "run_tb", "run_tm"]
const KOSU_POZ_KOL := ["run_a", "run_b", "run_m"]

func _kosu_pozu() -> bool:
	return _fxfo and rig.yuruyor and rig.activity in KOSU_POZ and kisi.get_node_or_null("ClimbAnim") == null


## W20 (#64) KÖKÜ YÜRÜYEN KİŞİ (sahibi: "yere basmıyor, kayıyor"). Bütün bölümlerin oyuncu hızında taraması (--fixed-fps 90) kalan
## gerçek kaymaların tek kökünü gösterdi: kişiyi sahne betiği yerde yürütüyor (tween, konvoy, hücum; gövde 1,3–4 m/sn) ama Rig
## yürüyüş dalına girmiyor (lock: Stage.grip_hold, emote, iş; "climber"/"grip_lean" imi; koşu dışı iş) → bacak bebekten alınıyor,
## bebeğin bacağı duruyor: buz pateni (35o halat ekibi 12 kişi 3,7 m/sn, 26/28o/30o/31o/37o hücum ve devriye). Bacağın kaynağını
## Rig'in durumu değil KÖKÜN GERÇEK HIZI belirler: kişi dik, ayağının altında zemin var, bacağı kullanan bir işte değil ve yatayda
## KYURU_GIR'den hızlı gidiyorsa bacak klipten (walk/run hızla, GAyak kilidi); kollar ve eldeki eşya bebekten kalır.
## GDERI_KYURU0=1: eskisi
static var _kyuru := not OS.has_environment("GDERI_KYURU0")
const KYURU_GIR := 0.55
const KYURU_CIK := 0.3
## Zemin: kökün altında en çok bu kadar (m) boşluk; ışın KYURU_ISIN sn'de bir (yalnız imli kişide)
const KYURU_ZEMIN := 0.3
const KYURU_ISIN := 0.12
var _kyuru_on := false
var _kyuru_zt := -1.0
var _kyuru_zv := false
var _kyuru_y := NAN
var _kyuru_vy := 0.0

func _kok_yuruyor() -> bool:
	if not _kyuru or not _ayak34:
		return false
	if _v34 < (KYURU_CIK if _kyuru_on else KYURU_GIR) or not _kyuru_uygun():
		_kyuru_on = false
		return false
	_kyuru_on = true
	return true


func _kyuru_uygun() -> bool:
	if rig.activity in Rig.SEATED or rig.activity in COKUS_IS or rig.activity in Rig.Ayak.KAPSAM_DISI \
			or rig.activity.begins_with("climb") or not rig._durus.is_empty() or Rig.DurusKit.var_mi(rig.activity):
		return false
	if kisi is Soldier and not (kisi as Soldier).pose in ["stand", "haul", "push"]:
		return false      # halatçı (28o) geri geri, ırgat iterek yürür: kollar pozundan, adım klipten
	if absf(kisi.rotation.x) > 0.2 or absf(kisi.rotation.z) > 0.2 or absf(rig.body.rotation.x) > 0.65 \
			or absf(rig.body.rotation.z) > 0.3 or _govde_fk_y() < -0.12:
		return false
	for m in ["corpse", "airborne", "yigilma", "carried"]:
		if kisi.has_meta(m):
			return false
	if kisi.get_parent() is Horse or kisi.get_node_or_null("ClimbAnim") != null:
		return false
	if not (kisi.has_meta("climber") or kisi.has_meta("no_ground") or kisi.has_meta("grip_lean")):
		return true
	# Zemini betiğin bildiği (imli) kişi: gerçekten yerde mi (tırmanırken, gemi küpeştesinde, ipte değil)
	if absf(_kyuru_vy) > 0.8 * _v34:
		return false
	var t := Time.get_ticks_msec() * 0.001
	if _kyuru_zt < 0.0 or t - _kyuru_zt > KYURU_ISIN:
		_kyuru_zt = t
		var kp := kisi.global_position
		var zy := Unclip.floor_y(kisi, kp, 0.5, KYURU_ZEMIN)
		_kyuru_zv = not is_nan(zy) or not is_nan(Unclip.mesh_floor_y(kisi, kp, 0.3, KYURU_ZEMIN))
	return _kyuru_zv


## G43 EĞİLİRKEN AYAK YERİNDE: öne eğilen, dizini kıran (tepsi/yük koyan, selam veren) kişinin bacağı 0,2 sn'de bebeğin bacağına
## geçiyordu: modelin ayakları bebeğinkinin yerine sürünüyor (3 Hikmet 9 cm, lab 13-94 cm), taban zemine giriyordu. Bebeğin
## iki ayağı da kendi yerinde basılıysa (yalnız diz ve kalça bükülüyor) ayakları GAyak kilitli tutmayı sürdürür, son toplanma
## adımı da biter; leğen bebeğinki kadar iner. Ayağı yerinden oynatan (tekme, diz çökme, adım pozu) iş yine bebeğindir.
## GDERI_EGIL0=1: eskisi
const EGIL_EN := 0.75         # rad, gövde en çok bu kadar yatıkken
const EGIL_INIS := 0.22       # m (bebek), kalça en çok bu kadar inikken
var _egil_inis := 0.0         # kalçanın inişi (bebek birimi)

func _egil_basar() -> bool:
	_egil_inis = 0.0
	if not Rig.EGIL43 or rig.leg_l == null or rig.leg_r == null or rig.knee_l == null or rig.knee_r == null:
		return false
	var e := rig.body.rotation.x
	if e < -0.2 or e > EGIL_EN or absf(rig.body.rotation.z) > 0.12:
		return false
	var by := _govde_fk_y()
	var h := rig.leg_l.position.y
	var kalca := by + h * cos(e)
	if h - kalca > EGIL_INIS or h - kalca < -0.05:
		return false
	# Kazan, süpüren, testere çekenin iki ayağı hep yerde: kürek bastırırken bebeğin dizi büküldükçe ayağı "kalktı" sayılıyor, bacak
	# her vuruşta bebeğe geçip geri geliyor, kalça bir karede 3-4 cm atıyordu
	if _isagir43 and rig.lock == 0 and rig.activity in ISA_ADIM:
		_egil_inis = maxf(h - kalca, 0.0)
		return true
	var ay = rig.ayak
	for i in 2:
		var leg: Node3D = rig.leg_l if i == 0 else rig.leg_r
		var kn: Node3D = rig.knee_l if i == 0 else rig.knee_r
		var lr := leg.rotation
		var kr := kn.rotation.x
		if ay != null and ay._has_w:
			lr = ay._fk_leg[i]
			kr = ay._fk_knee[i]
		if absf(lr.z) > 0.2 or absf(lr.y) > 0.35:
			return false
		if _bebek_yuru_t > 0.0:
			continue      # yürüyüş yeni bitti: bebeğin bacağı adım pozundan dönüyor
		var l1 := -kn.position.y
		var t1 := e + lr.x
		var t2 := t1 + kr
		var z := rig.body.position.z - _ey_ofs.y + h * sin(e) - l1 * (sin(t1) + sin(t2))
		var y := kalca - l1 * (cos(t1) + cos(t2)) - (h - 2.0 * l1)
		if absf(z) > 0.17 or absf(y) > 0.07:
			return false
	_egil_inis = maxf(h - kalca, 0.0)
	return true


## Duruş evinin iskelet dönüşümü: gövdenin eğikliği ve kalçanın geri gidişi olmadan (ayaklar kişinin altında kalır)
func _dik_iskelet(gx: Transform3D) -> Transform3D:
	var b := rig.body
	var dik := Transform3D(Basis(Vector3.UP, b.rotation.y) * Basis.from_scale(b.scale), Vector3(_ey_ofs.x, 0.0, _ey_ofs.y))
	return (b.get_parent() as Node3D).global_transform * dik * b.global_transform.affine_inverse() * gx


## G37 BACAK GEÇİŞİ: bacak bebekten (sahne betiği, oturma, çömelme) klibe dönerken havadaki ayak bulunduğu yerden adımla iner
## (GAyak: baslangic); betiğin savurduğu bacak bitene dek betiğindir. GDERI_BACAKGEC0=1: eskisi
static var _bacakgec37 := not OS.has_environment("GDERI_BACAKGEC0")
const BACAK_BETIK := 0.4
const BACAK_IM := ["climber", "corpse", "no_ground", "airborne", "yigilma", "grip_lean"]
const YALIN_IS := ["", "carry"]

func _bacak_anim_mi() -> bool:
	_bacak_neden = ""
	if _kok_yuruyor():
		_bacak_neden = "kok"
		return true
	if rig.activity in Rig.SEATED or rig.activity in COKUS_IS or rig.activity in Rig.Ayak.KAPSAM_DISI:
		_bacak_neden = "1"
		return false
	if not rig._durus.is_empty() or Rig.DurusKit.var_mi(rig.activity):
		_bacak_neden = "2"
		return false
	var kosu_poz := _kosu_pozu()
	for m in BACAK_IM:
		if kisi.has_meta(m) and not (kosu_poz and m == "climber"):      # W20 FX-F onarım: merdivene koşan yerde koşar
			_bacak_neden = "3"
			return false
	if kisi is Soldier and (kisi as Soldier).pose != "stand":
		_bacak_neden = "4"
		return false
	if absf(kisi.rotation.x) > 0.05 or absf(kisi.rotation.z) > 0.05:
		_bacak_neden = "5"
		return false
	if _og_t >= 0.0 and _og_kalk:
		_bacak_neden = "kalkis"      # G37: oturduğu yerden kalkıyor: ayaklar baştan ayaktaki yerine basar (_otur_gecis)
		return true
	if _egil_basar():
		_bacak_neden = "egil"
		return true
	if absf(rig.body.rotation.x) > 0.12 or absf(rig.body.rotation.z) > 0.12 or _govde_fk_y() < -0.06:
		_bacak_neden = "6"
		return false
	var par := kisi.get_parent()
	if par is Horse:
		_bacak_neden = "7"
		return false
	if rig.yuruyor:
		_bacak_neden = "yuru:" + rig.activity
		return rig.activity in YALIN_IS or kosu_poz
	# Bebeğin bacak FK'si (Ayak IK'sının yazdığından önceki) dik mi. Yürüyüş yeni bittiyse bebeğin bacağı adım pozundan
	# dinlenmeye dönüyordur (sahne betiği değil)
	if _bebek_yuru_t > 0.0:
		return true
	# Kendi duruşu bacağı kullanmayan iş (yük taşıma) ve iskeleti elle oynatılmayan kişi: bebeğin yük duruşunun bacak açısı
	# sahne betiği değil
	var ay = rig.ayak
	if rig.lock == 0 and rig.activity in YALIN_IS:
		if _bacakgec37:
			# G37: sahne betiği bacağı açıkça savuruyorsa (Hikmet'in makineye tekmesi) bacak betiğin; gövde eğikliğine (0,12) bakan
			# eski kural tekmenin ortasında bacağı klibe veriyordu: bacak tek karede yere iniyordu
			for i in 2:
				var bl: Node3D = rig.leg_l if i == 0 else rig.leg_r
				if bl != null and absf(ay._fk_leg[i].x if ay != null and ay._has_w else bl.rotation.x) > BACAK_BETIK:
					_bacak_neden = "9"
					return false
		return true
	for i in 2:
		var leg: Node3D = rig.leg_l if i == 0 else rig.leg_r
		var kn: Node3D = rig.knee_l if i == 0 else rig.knee_r
		if leg == null or kn == null:
			continue
		var lr := leg.rotation
		var kr := kn.rotation.x
		if ay != null and ay._has_w:
			lr = ay._fk_leg[i]
			kr = ay._fk_knee[i]
		if absf(lr.x) > 0.18 or absf(lr.z) > 0.15 or kr > 0.25:
			_bacak_neden = "8"
			return false
	return true


## Animasyonun bacak verisi (iskelette şu an animasyonun pozu, kalça _hip_sabitle'den geçmiş) → GAyak hedefleri.
## dinlenme: katman 2'nin payı (kalça sonra dinlenmeye döner: taban düzlemi dinlenmedeki ayaklar). Dönüş: leğenin inişi (dünya m).
func _ayak34_hazir(dt: float, dinlenme: float) -> float:
	var t0 := Time.get_ticks_usec() if _perf34 or GAyak.prof else 0
	var pel := _ayak34_hazir_ic(dt, dinlenme)
	if _perf34:
		_perf34_tick(Time.get_ticks_usec() - t0)
	if GAyak.prof:
		GAyak._pr_ekle("hazir_top", Time.get_ticks_usec() - t0)
	return pel


var _a44: Array = [[], []]

func _ayak34_hazir_ic(dt: float, dinlenme: float) -> float:
	if _ga == null:
		_ga = GAyak.new(self)
	var gx := skel.global_transform
	var gq := Quaternion(gx.basis.orthonormalized())
	var sc := _dunya_olcek()
	var ev: Array = [Vector3.ZERO, Vector3.ZERO]
	var evq: Array = [Quaternion.IDENTITY, Quaternion.IDENTITY]
	var kalk: Array = [0.0, 0.0]
	var basma: Array = [null, null]
	var kalca: Array = [Vector3.ZERO, Vector3.ZERO]
	var erim := 1.0
	var amin := 1e9
	var yuru := _anim == "walk" or _anim == "run"
	var hc := gx * skel.get_bone_global_pose(_hip_i).origin
	var dur37 := _durus37 and not yuru
	_ga.durus = dur37
	_ga.durus_inis = 0.0
	var egik: bool = dur37 and _bacak_neden == "egil"
	if _durus37:
		gx = _durus_sal(dt, dur37, gx)
		hc = gx * skel.get_bone_global_pose(_hip_i).origin
	var gd := _dik_iskelet(gx) if egik else gx
	# W20 FX-F onarım: adım doğrultusu GÖRÜNEN gövdeye göre (kök anında dönüp yürürken gövde _don_ofs kadar eski yönde: adım
	# kökün önüne atılınca kök yana gidiyor, kilitli ayak yanda kalıp bacaklar 70-80 cm açılıyordu; curut1/s3). Gövdenin farkı
	# kendisi yumuşak (süzülmez); yana adım en çok 92°
	var yon34 := clampf(wrapf(_yon34 - _don_ofs, -PI, PI), -1.6, 1.6) if _fxfo and _don_ofs != 0.0 else _yon34
	yon34 = _yon_gorunen(dt, yon34, yuru)
	var yon := Quaternion(Vector3.UP, yon34) if absf(yon34) > 0.01 else Quaternion.IDENTITY
	for z: Dictionary in _zincir:
		if z["tur"] != "bacak":
			continue
		var s := 0 if z["yan"] == "l" else 1
		var kem: Array = z["kem"]
		var t0 := skel.get_bone_global_pose(kem[0])
		var t1 := skel.get_bone_global_pose(kem[1])
		var t2 := skel.get_bone_global_pose(kem[2])
		var tb_s := ayak_taban(kem[2])
		_ga.tbs[s] = tb_s * sc
		var kl: Array = _a44[s]      # HIZ 44: [klip, "@ayak_", "@basma_"]: klip başına bir kez aranır
		if kl.is_empty() or kl[0] != _anim:
			kl = [_anim, _hip_ort.get("@ayak_%s_%d" % [_anim, kem[2]], tb_s), _hip_ort.get("@basma_%s_%d" % [_anim, kem[2]], PackedByteArray())]
			_a44[s] = kl
		var my: float = kl[1]
		amin = minf(amin, my - tb_s)
		kalk[s] = t2.origin.y - my
		var mk: PackedByteArray = kl[2]
		_ga.sal_u[s] = -1.0
		if yuru and mk.size() > 0 and ap.current_animation == _anim and ap.current_animation_length > 0.0:
			var u := fposmod(ap.current_animation_position / ap.current_animation_length, 1.0)
			basma[s] = mk[mini(int(u * mk.size()), mk.size() - 1)] == 1
			if not basma[s]:
				_ga.sal_u[s] = _sal_ilerle(mk, u)      # G34d: salınımın ilerlemesi (taban payı)
		if _dbg34 and OS.get_environment("AYAK34DBG2") == "1":
			print("A34K s=%d an=%s pos=%.3f y=%.4f my=%.4f yan=%s kem=%s hip=%s" % [s, _anim, ap.current_animation_position, t2.origin.y, my, z["yan"], skel.get_bone_name(kem[2]), str(skel.get_bone_global_pose(_hip_i).origin)])
		var a := gx * t2.origin
		if yuru:
			# Adım boyu ve doğrultusu hızla eşlenir (kalçanın altına göre)
			var d := a - hc
			var dy := d.y
			d.y = 0.0
			d = (yon * d) * _f_adim
			a = Vector3(hc.x + d.x, hc.y + dy, hc.z + d.z)
		ev[s] = a
		evq[s] = gq * Quaternion(t2.basis.orthonormalized())
		if yuru and _taban37:
			evq[s] = gq * _klip_taban(s, kem[2]) * Quaternion(t2.basis.orthonormalized())
		# Katman 2'de kalça sonra dinlenmeye döner: uyluk başı dinlenmedeki yerinde (erim ona göre)
		kalca[s] = gx * t0.origin.lerp(z["s"], dinlenme)
		erim = (float(z["a"]) + float(z["b"])) * sc * 0.985
		_ga.boy[s] = (float(z["a"]) + float(z["b"])) * sc
		z["a34"] = [Quaternion(t0.basis.orthonormalized()), Quaternion(t1.basis.orthonormalized()), Quaternion(t2.basis.orthonormalized())]
		if dur37 or (_durus37 and not _durgec0 and _durus_a > 0.0):
			var de := _durus_ev(z, s)
			if dur37:
				ev[s] = gx * (de[0] as Vector3) - _durus_w
				evq[s] = gq * (de[1] as Quaternion)
				if egik:
					ev[s] = gd * (de[0] as Vector3) - _durus_w
					evq[s] = Quaternion(gd.basis.orthonormalized()) * (de[1] as Quaternion)
				kalk[s] = 0.0
			# Bacağın dayanak pozu (uyluk ve baldırın kendi eksenindeki dönüşü) dururken dinlenmeden, yürürken klipten: geçişte
			# tek karede değişince baldır 15-35° dönüyordu. Duruşun ağırlığıyla (0,4 sn) karışır. GDERI_DURGEC0=1: eskisi
			var wd := 1.0 if _durgec0 else smoothstep(0.0, 1.0, _durus_a)
			if wd >= 1.0:
				z["a34"] = de[2]
			else:
				for i in 3:
					z["a34"][i] = (z["a34"][i] as Quaternion).slerp(de[2][i], wd)
			# Parmak dinlenmede: boşta klibi parmağı oynatıyor, duran tabanın düzlemi (GAyak._duzle) ona göre 25-30° dönüyordu
			if not z.has("ck44"):
				var cl: Array = []      # HIZ 44: parmak kemikleri ve dinlenme dönüşleri bir kez
				for c in skel.get_bone_children(kem[2]):
					cl.append([c, skel.get_bone_rest(c).basis.get_rotation_quaternion()])
				z["ck44"] = cl
			for ck: Array in z["ck44"]:
				skel.set_bone_pose_rotation(ck[0], _ga.parmak_bekle(s, skel.get_bone_pose_rotation(ck[0]).slerp(ck[1], _durus_a), dt))
	if amin > 1e8:
		amin = 0.0
	var duz_w := ((gd if egik else gx) * Vector3(0.0, amin * (1.0 - dinlenme), 0.0)).y
	var kam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var kd := kam.global_position.distance_to(kisi.global_position) if kam != null else 1e9
	var isin := kam != null and kisi.is_visible_in_tree() and GAyak.isin_izin(kd)
	if _ga.kip == 0 and _son_ayak[0] != Vector3.INF:
		_ga.baslangic = _son_ayak.duplicate()
		_ga.baslangic_q = _son_ayak_q.duplicate()
	_ga.basma = basma
	if dur37 and _anim == _em_klip and _em_klip != "":
		# Tepki klibinin çömelmesi (korku, gülme): kalçanın dinlenmedekinden fazla inişi (ilk 2 cm sayılmaz)
		_ga.durus_inis = maxf(0.0, ((_grest[_hip_i] as Transform3D).origin.y - skel.get_bone_global_pose(_hip_i).origin.y) * sc - 0.02)
	if egik:
		_ga.durus_inis = maxf(_ga.durus_inis, _egil_inis * rig.body.global_basis.get_scale().y)
	_egim_durus(ev, dur37)
	return _ga.hazirla(dt, yuru, ev, evq, kalk, duz_w, kalca, erim, isin, kd)


## G43 EĞİMDE DURUŞ: yana eğimli yerde duran kişinin ayakları düz yerdeki gibi yan yanaydı, 18°'lik toprakta iki ayak arasında
## 13 cm fark, yukarıdaki diz 50° bükük kalıyordu (20: kazık çakan hamal; kör tur 2). İnsan ayaklarını eğimin yatay çizgisine
## dizer: aşağıdaki ayağı yokuş yukarı, yukarıdakini aşağı kaydırır, gerekirse açıklığı daraltır. Eğim kişi yerine yerleşince
## bir kez dört noktadan okunur (basamak ve kenar değil, yalnız eğik yüzey). GDERI_EGIMDUR0=1: eskisi
static var _egimdur43 := not OS.has_environment("GDERI_EGIMDUR0")
const EGD_FARK := 0.035        # m, iki ayağın kabul edilen yükseklik farkı
const EGD_ON := 0.22           # m, iki ayağın en çok ileri-geri açıklığı
const EGD_YAN := 0.17          # m, iki ayağın en az yan açıklığı
var _egd_yer := Vector3.INF
var _egd_yaw := 0.0
var _egd_g := Vector2.ZERO     # yüzeyin eğimi (dünya x, z: metre başına yükseliş)

func _egim_durus(ev: Array, dur: bool) -> void:
	if not _egimdur43:
		return
	if not dur:
		_egd_yer = Vector3.INF
		return
	var kok := rig.body.global_position
	var on := rig.body.global_basis.z
	on = Vector3(on.x, 0.0, on.z).normalized()
	var sol := Vector3(on.z, 0.0, -on.x)
	var ol := maxf(rig.body.global_basis.get_scale().y, 0.01)
	if _egd_yer == Vector3.INF or _egd_yer.distance_to(kok) > 0.1 * ol:
		if not _ga.isin or not _ga.bas[0] or not _ga.bas[1]:
			return
		_egd_yer = kok
		_egd_g = Vector2.ZERO
		var y := []
		var egik_n := 0
		for k in 4:
			var pw := kok + (on * (0.15 if k < 2 else -0.15) + sol * (0.15 if k % 2 == 0 else -0.15)) * ol
			var z: Array = _ga._isin(_ga._pi * pw, (_ga._pi * kok).y)
			if not z[2]:
				return
			y.append((_ga._pt * Vector3(0.0, float(z[0]), 0.0)).y)
			egik_n += 1 if (z[1] as Vector3).y < 0.995 else 0
		if egik_n < 3 or absf(float(y[0]) - float(y[1]) - float(y[2]) + float(y[3])) > 0.06 * ol:
			return
		var e_on := (float(y[0]) + float(y[1]) - float(y[2]) - float(y[3])) / (0.6 * ol)
		var e_yan := (float(y[0]) + float(y[2]) - float(y[1]) - float(y[3])) / (0.6 * ol)
		_egd_g = Vector2(on.x, on.z) * e_on + Vector2(sol.x, sol.z) * e_yan
	if _egd_g == Vector2.ZERO:
		return
	var ge := _egd_g.x * on.x + _egd_g.y * on.z
	var gy := _egd_g.x * sol.x + _egd_g.y * sol.z
	var ac := (ev[0] as Vector3) - (ev[1] as Vector3)
	if ac.dot(sol) < 0.0:
		sol = -sol      # s 0 hangi yandaysa oraya
		gy = -gy
	var a0 := ac.dot(on)
	var w0 := ac.dot(sol)
	var lim := EGD_FARK * ol
	var f := gy * w0 + ge * a0
	if absf(f) <= lim or w0 <= 0.0:
		return
	lim *= signf(f)
	var a := a0
	var w := w0
	if absf(ge) > 0.04:
		var ae := maxf(EGD_ON * ol, absf(a0))
		a = clampf((lim - gy * w0) / ge, -ae, ae)
	if absf(gy * w + ge * a) > absf(lim) + 0.001 and absf(gy) > 0.04:
		w = clampf((lim - ge * a) / gy, minf(EGD_YAN * ol, w0), w0)
	var kay := (on * (a - a0) + sol * (w - w0)) * 0.5
	ev[0] = (ev[0] as Vector3) + kay
	ev[1] = (ev[1] as Vector3) - kay


## G43 ADIMIN DOĞRULTUSU GÖRÜNEN GÖVDENİN YOLUNDAN: köşede kök tek karede dönünce kökün hızı yeni yöne, gövde eski yöne bakıyor;
## adım gövdeye göre tek karede 90° yana dönüyor, inmek üzere olan ayak yerde 12-24 cm savruluyordu (lab kose: Bizanslı 24 cm/kare,
## Hikmet 15-18). Görünen gövde ise köşeyi yayla alır (_eylem): adım onun kendi hızının doğrultusunda. GDERI_YONGOR0=1: eskisi
static var _yongor43 := not OS.has_environment("GDERI_YONGOR0")
## G43 KISA İTİLME: yanından geçen biri kişiyi 20-30 cm geri/yana itince yürüme klibi 0,2 sn'liğine açılıyor, kişi önce olduğu
## yere çömelip (diz 40°) sonra adım atıyordu (10a, 12 Nihat). Duran kişi geriye ya da yana ITKI_M'den az giderse yürüme klibi
## açılmaz: gövde yerine geçer, ayaklar GAyak'ın duruş adımıyla (bir iki geri adım) yetişir. GDERI_ITKI0=1: eskisi
static var _itki43 := not OS.has_environment("GDERI_ITKI0")
const ITKI_T := 0.6
const ITKI_M := 0.4
var _itki_t := 0.0
var _itki_p := Vector3.INF
const YONGOR_T := 0.1
const GERI_BEKLE := 0.2
var _geri_t := 0.0
var _yon_gor := INF

func _yon_gorunen(dt: float, eski: float, yuru: bool) -> float:
	if not (_yongor43 and _eylem37) or not yuru or _ga.vel.length() < 0.12:
		_yon_gor = eski if not yuru or _yon_gor == INF else _yon_gor
		return _yon_gor
	var par := kisi.get_parent() as Node3D
	var on := rig.body.global_basis.z
	if par != null:
		on = par.global_basis.inverse() * on
	var hed := wrapf(atan2(_ga.vel.x, _ga.vel.z) - atan2(on.x, on.z), -PI, PI)
	if ap.speed_scale < 0.0:
		hed = wrapf(hed - PI, -PI, PI)
	hed = clampf(hed, -1.6, 1.6)
	_yon_gor = hed if _yon_gor == INF else lerpf(_yon_gor, hed, clampf(dt / YONGOR_T, 0.0, 1.0))
	return _yon_gor


## G37 SABİT DURUŞ (sahibi: "dizleri bükük duruyorlar"). Ölçü (tests/_g37/durus.gd, 60 fps, 20 sn): duran kişide en düz diz bile
## 20-36°, bükük diz 27-60°, leğen 4-6 cm alçak, durduğu yerde saniyede üçe varan adım. Kökler: (1) bacak erimi 0,985 (0,985 boy =
## diz 20°: erim sınırındaki bacak hiç düzelmiyor, leğen onun için iniyordu); (2) boşta klibinin ayakları kalçaya göre 13-16
## birim-cm (25-30 cm) geziyor (klip kalçayı oynatıyor, _hip_sabitle onu kilitleyince gezinti ayağa geçiyor): GAyak'ın "ev"i
## yürüyor, kişi durmadan adım atıyor; (3) klibin leğen yatıklığı ve iskeletin iki yanının boy farkı öbür dizi kırıyor.
## Boşta klibinde bacak klipten DEĞİL: ayak evleri modelin dinlenmesindeki (yontulmuş) ayakta duruş, yerinde sabit; ağırlık
## yavaşça bir bacaktan öbürüne geçer (DURUS_SAL yana), taşıyan bacağın dizi DIZ_TASI, gevşek bacağınki DIZ_GEVSEK; leğenin
## yüksekliği ve yatıklığı bu iki açıdan çözülür (GAyak._durus_pel). Gövde, baş ve kollar klipten. GDERI_DURUS0=1: eskisi
static var _durus37 := not OS.has_environment("GDERI_DURUS0")
const DIZ_TASI := 0.1            # rad (5,7°)
const DIZ_GEVSEK := 0.22         # rad (12,6°)
static var DURUS_SAL := 0.016 if OS.has_environment("GDERI_CANLI0") else 0.026         # m, ağırlığın yana kayması (G43 CANLI: 1,6 -> 2,6 cm)
const DURUS_ON := 0.035          # m, bilekler kalçanın bu kadar gerisinde (ağırlık çizgisi ayak ortasından geçer)
const DURUS_YAN_AZ := 0.075      # m, bileğin orta çizgiden uzaklığı
const DURUS_YAN_EN := 0.13
const DURUS_FARK := 0.05         # m, iki ayağın ileri-geri farkının yarısı en çok
const DURUS_ACIK := 0.32         # rad, ayak ucunun dışa açıklığı en çok
var _durus_v := []               # kişinin [süresi, evresi, gevşek diz payı, ayak öne payı, açıklık payı]
var _durus_t := 0.0
var _durus_u := 0.0              # ağırlık: +1 sol (s = 0) bacakta, -1 sağda
static var _durgec0 := OS.has_environment("GDERI_DURGEC0")
var _durus_a := 0.0              # duruşun ağırlığı (yürürken söner)
var _durus_w := Vector3.ZERO     # salınımın dünyadaki ötelemesi
var _durus_oz := {}              # s -> [ev (iskelet uzayı), ayak dönüşü, [uyluk, baldır, ayak dönüşleri]]
var _durus_pi := -2
var _durus_yaz := []

## Ağırlık aktarımı ve modelin yana ötelemesi (iki katmanda da; gövde, kollar ve baş birlikte). Dönüş: yeni iskelet dönüşümü
static var _adimyuk43 := not OS.has_environment("GDERI_ADIMYUK0")
var _adim_yuk := 0.0          # adımda gövdenin yana kayması (gövdenin x'i, dünya m)
## G43 AĞIRLIK BASAN AYAKTA: kayma yalnız gövdenin yanınaydı; yerinde dönerken basan ayak gövdenin önünde/arkasında kalıyor, kalça iki
## ayağın gerisinde arkaya devriliyor gibiydi (kör tur 2: 10a Nihat, 28o Urban). Gövde yatay düzlemde, hangi yanındaysa basan ayağın
## ortasına kayar; dönüş sürerken iki adım arasında da son basan ayakta kalır. GDERI_AGIRLIK0=1: eskisi (yalnız yana)
static var _agirlik43 := not OS.has_environment("GDERI_AGIRLIK0")
## Ölçü kökten değil kalçadan: modelin kalçası kökün 1-14 cm önünde (hikmet 5, nihat2 13, yeniçeri 14 cm)
const AGIRLIK_K := 0.75
const AGIRLIK_EN := 0.11      # m
var _adim_yuk_v := Vector3.ZERO      # dünya m
## Kaymanın hızı da süzülür (kritik sönümlü yay). Tek aşamalı süzgeç ilk karede en hızlıydı: ayak her yeniden basışında gövde 4-5
## karede 9-12 cm yana zıplıyordu (9 kazan karıştıran Kadri). GDERI_YUKYAY0=1: eskisi
static var _yukyay44 := not OS.has_environment("GDERI_YUKYAY0")
const AGIRLIK_W := 13.0       # 1/sn: %90'ı 0,30 sn
const AGIRLIK_W_IS := 7.5     # iş başında: %90'ı 0,52 sn
var _adim_yuk_h := Vector3.ZERO      # dünya m/sn

## G43 İŞTE AĞIRLIK: ayakta çalışan (çekiç, balta, testere, kürek, süpürge, kepçe) kişinin kolları işliyor, kalçası ve dizleri
## milim oynamıyordu (kör tur 2: 20 hamallar "bacaklar donuk"). Ellerin kendi yavaş ortalamasından sapması bacağa geçer: el inerken
## dizler çöker, kalkarken doğrulur; kalça elin gittiği yönün tersine az kayar. Dönüş: (yan m, diz rad, ön m), gövde uzayında.
## GDERI_ISAGIR0=1: eskisi
static var _isagir43 := not OS.has_environment("GDERI_ISAGIR0")
const ISA_IS := ["hammer", "chop", "saw", "dig", "sweep", "stir", "paint", "push", "row", "haul"]
const ISA_DIZ := 1.5           # rad / m
const ISA_KAY := 0.24
const ISA_ADIM := ["hammer", "chop", "saw", "dig", "sweep"]      # bir ayağı önde duran işler
const ISA_ACIK := 0.12         # m, öndeki / arkadaki ayağın ortadan uzaklığı
var _isa_adim := false

func is_basinda() -> bool:
	return rig.activity in ISA_IS
var _isa_ort := Vector3.INF
var _isa := Vector3.ZERO

func _is_agirlik(dt: float, dur: bool) -> Vector3:
	if not _isagir43:
		return Vector3.ZERO
	var h := Vector3.ZERO
	if dur and rig.activity in ISA_IS and rig.elbow_r != null and rig.elbow_l != null:
		var ters := rig.body.global_transform.affine_inverse()
		var el := ters * (rig.elbow_r.global_transform * Vector3(0.0, -0.3, 0.0)) * 0.6 + ters * (rig.elbow_l.global_transform * Vector3(0.0, -0.3, 0.0)) * 0.4
		if _isa_ort == Vector3.INF:
			_isa_ort = el
		_isa_ort = _isa_ort.lerp(el, 1.0 - exp(-dt / 1.0))
		var d := (el - _isa_ort).limit_length(0.35)
		h = Vector3(-d.x * ISA_KAY, clampf(-d.y * ISA_DIZ, -0.14, 0.34), -d.z * ISA_KAY)
	else:
		_isa_ort = Vector3.INF
	_isa = _isa.lerp(h, 1.0 - exp(-dt / 0.13))      # 0,07: her çekiç vuruşunda baş karede 2,4 cm atıyordu
	if h == Vector3.ZERO and _isa.length() < 0.0003:
		_isa = Vector3.ZERO
	return _isa


## KALÇA SIÇRAMASI: duruş katmanı (bacak klipten + ayak kilidi) işin ortasında bebeğin bacağına geçip dönünce (kürek, testere,
## süpürge: diz ya da gövde eşiği aşılıyor) kalçanın yana kayması tek karede kalkıyor, gövde ve baş 12-19 cm sıçrıyordu. Fark
## DURUS_YUM sn'de yumuşakça erir. IS_SAL: iş başındaki kişi (Kadri kazanda) ağırlığını daha az gezdirir, eli alette kalır
const DURUS_YUM := 0.7
const IS_SAL := 0.5
var _is_sal := 1.0
var _durus_ofs := Vector2.ZERO      # son karede verilen öteleme (gövdenin x, z'si)
var _durus_fark := Vector2.ZERO
var _durus_yt := 9.0
var _durus_acik := -1

func _durus_yumusat(dt: float, yeni: Vector2, acik: bool) -> Vector2:
	if _durus_acik != int(acik):
		if _durus_acik >= 0:
			_durus_fark = _durus_ofs - yeni
			_durus_yt = 0.0
		_durus_acik = int(acik)
	_durus_yt += dt
	_durus_ofs = yeni + _durus_fark * (1.0 - smoothstep(0.0, DURUS_YUM, _durus_yt))
	return _durus_ofs


func _durus_sal(dt: float, dur: bool, gx: Transform3D) -> Transform3D:
	if _durus_v.is_empty():
		var r := RandomNumberGenerator.new()
		r.seed = hash([ad, Vector3i(roundi(kisi.global_position.x * 10.0), 0, roundi(kisi.global_position.z * 10.0))])
		_durus_v = [r.randf_range(9.0, 15.0), r.randf() * TAU, r.randf_range(-0.04, 0.05), r.randf_range(-0.012, 0.018), r.randf_range(-0.06, 0.06)]
		if _dogal44:
			_durus_v[0] = r.randf_range(16.0, 28.0)
			_durus_v[2] = r.randf_range(0.14, 0.3)
			# [5] ağırlığın durduğu yan (+1 sol), [6] boştaki ayağın öne payı (m), [7] ucunun dışa payı (rad), [8] omuz dönüşü, [9] baş yatması
			_durus_v.append_array([1.0 if r.randf() < 0.5 else -1.0, r.randf_range(0.045, 0.115), r.randf_range(0.1, 0.34), r.randf_range(-0.13, 0.13), r.randf_range(-0.07, 0.07)])
		if not _durgec0 and dur:
			_durus_a = 1.0      # yeni kurulan kişi baştan duruyor (geçiş yok)
	_durus_t += dt
	_durus_a = move_toward(_durus_a, 1.0 if dur else 0.0, dt / 0.4)
	var x := clampf(sin(TAU * _durus_t / float(_durus_v[0]) + float(_durus_v[1])) * 1.8, -1.0, 1.0)
	if _dogal44:
		# İki bacağa eşit yaslanan kişi nöbetçi gibi dimdik görünüyordu: ağırlık çoğu zaman kişinin kendi yanında kalır, ara sıra öbürüne geçer
		x = float(_durus_v[5]) * clampf(0.6 + 1.7 * sin(TAU * _durus_t / float(_durus_v[0]) + float(_durus_v[1])), -0.85, 1.0)
	_durus_u = sin(x * PI * 0.5) * smoothstep(0.0, 1.0, _durus_a)
	var isa := _is_agirlik(dt, dur)
	for s in 2:
		var tasi := (1.0 + (_durus_u if s == 0 else -_durus_u)) * 0.5
		if DIZ_DIN:
			_diz_v[s] = _diz_ayakta(s, maxf(0.0, lerpf(DIN_GEVSEK + float(_durus_v[2]), DIN_TASI, tasi) + isa.y))
			_ga.diz_h[s] = (_diz_v[s] as Vector2).length()
		else:
			_ga.diz_h[s] = maxf(0.05, lerpf(DIZ_GEVSEK + float(_durus_v[2]), DIZ_TASI, tasi) + isa.y)
	var sol := 0.0
	for z: Dictionary in _zincir:
		if z["tur"] == "bacak" and z["yan"] == "l":
			sol = signf(_govde(z["s"]).x)
	# _govde_duzelt modelin x'ini her karede yeniden yazar; bebek salınımı yokken (erken dönüş) x bir öncekinin ötelemesini taşır
	var x0 := 0.0 if _salinim0 or _govde_k <= 0.0 else model.position.x
	# G43 ADIMDA AĞIRLIK: yerinde adımda (dönüş, toplanma) gövde basan ayağın üstüne kayar; ortada kalınca bir ayak havadayken
	# boşlukta duruyor gibiydi (28o Urban: "ağırlık ayağın üstünde değil"). GDERI_ADIMYUK0=1: eskisi
	var yuk := 0.0
	var z0 := 0.0 if _salinim0 or _govde_k <= 0.0 else model.position.z
	var yuk_yer := Vector3.ZERO
	if _adimyuk43 and _agirlik43:
		var hv0: bool = float(_ga.adim[0]) >= 0.0
		var hv1: bool = float(_ga.adim[1]) >= 0.0
		var bsa := -1
		if dur and hv0 != hv1:
			bsa = 1 if hv0 else 0
		elif dur and not hv0 and (absf(_ga.yaw_hiz) > 0.3 or absf(don_kalan()) > 0.1):
			bsa = _ga._son_adim
		var yv := Vector3.ZERO
		if bsa >= 0 and _ga.bas[bsa]:
			var ol := maxf(rig.body.global_basis.get_scale().y, 0.01)
			var bz := rig.body.global_basis.z
			bz = Vector3(bz.x, 0.0, bz.z).normalized()
			# Kalçanın kaymasız yeri (erken dönüşte modelin konumu önceki karenin kaymasını taşır)
			var kal := gx * skel.get_bone_global_pose(_hip_i).origin - rig.body.global_basis * Vector3(model.position.x - x0, 0.0, model.position.z - z0)
			yv = _ga.hedef_w(bsa) + bz * DURUS_ON * ol - kal
			yv.y = 0.0
			if _ga.kalan.length() > 0.03:
				yv -= bz * yv.dot(bz)      # yürüyüşten yeni duran: gövdenin ilerisini son adım çözer
			yv = (yv * AGIRLIK_K).limit_length(AGIRLIK_EN * ol)
		if _yukyay44:
			var w := AGIRLIK_W_IS if rig.activity in ISA_IS else AGIRLIK_W
			var e := exp(-w * dt)
			var f := _adim_yuk_v - yv
			var j := (_adim_yuk_h + f * w) * dt
			_adim_yuk_v = yv + (f + j) * e
			_adim_yuk_h = (_adim_yuk_h - j * w) * e
		else:
			_adim_yuk_v = _adim_yuk_v.lerp(yv, 1.0 - exp(-dt / (0.07 if yv != Vector3.ZERO else 0.13)))
		if yv == Vector3.ZERO and _adim_yuk_v.length() < 0.0005:
			_adim_yuk_v = Vector3.ZERO
			_adim_yuk_h = Vector3.ZERO
		yuk_yer = rig.body.global_basis.inverse() * _adim_yuk_v
	elif _adimyuk43:
		var bx := rig.body.global_basis.x.normalized()
		if dur and (float(_ga.adim[0]) >= 0.0) != (float(_ga.adim[1]) >= 0.0):
			var bs := 1 if float(_ga.adim[0]) >= 0.0 else 0
			var bp: Variant = _ga.p_bas[bs]
			if bp is Vector3 and (bp as Vector3) != Vector3.INF:
				yuk = clampf(((bp as Vector3) - rig.body.global_position).dot(bx) * 0.55, -0.075, 0.075)
		_adim_yuk = lerpf(_adim_yuk, yuk, 1.0 - exp(-dt / (0.07 if yuk != 0.0 else 0.13)))
		if absf(_adim_yuk) < 0.0005 and yuk == 0.0:
			_adim_yuk = 0.0
	_is_sal = move_toward(_is_sal, IS_SAL if is_basinda() else 1.0, dt / 0.8)
	model.position.x = x0 + sol * _durus_u * _is_sal * (DOGAL_SAL if _dogal44 else DURUS_SAL) * (gx.basis.get_scale().y / maxf(olcek, 0.01)) / maxf(rig.body.global_basis.get_scale().y, 0.01) \
			+ _adim_yuk / maxf(rig.body.global_basis.get_scale().x, 0.01) + yuk_yer.x + isa.x
	model.position.z = z0 + yuk_yer.z + isa.z
	var yo := _durus_yumusat(dt, Vector2(model.position.x - x0, model.position.z - z0), true)
	model.position.x = x0 + yo.x
	model.position.z = z0 + yo.y
	var g2 := skel.global_transform
	_durus_w = rig.body.global_basis * Vector3(model.position.x - x0, 0.0, model.position.z - z0)
	return g2


## G44 AYAKTA DİZ, MODELİN KENDİ DÜZ BACAĞINDAN (kör tur: Nihat "kalça geride, dizler bükük"). Ölçü (158 model): düz çizilmiş bacakta
## bile diz kemiği kalça -> bilek çizgisinden -15..+16° sapıyor (Nihat2 iki yanda -6,5°: geride); büküm kemikten sayılınca öne 11°
## ağda 18° görünüyordu. Artık hedef = dinlenmedeki sapma + öne görünen büküm (DIN_TASI taşıyan, DIN_GEVSEK gevşek bacakta); leğenin
## yüksekliği de aynı açıdan. Vektör: x öne, y yana (rad). DIN_AZ'dan küçükse yana dolanır: tam düz bacakta diz yönü zıplamaz.
## GDERI_DIZDIN0=1: eskisi
static var DIZ_DIN := not OS.has_environment("GDERI_DIZDIN0")
const DIN_TASI := 0.045         # rad (2,6°)
const DIN_GEVSEK := 0.14         # rad (8°)
const DIN_AZ := 0.045
static var _diz_din := {}        # model -> [sol, sağ] dinlenmedeki sapma
var _diz_v := [Vector2.ZERO, Vector2.ZERO]

func _diz_ayakta(s: int, one: float) -> Vector2:
	if not _diz_din.has(ad):
		var l := [Vector2.ZERO, Vector2.ZERO]
		var on := (_qbs.inverse() * Vector3.BACK).normalized()
		for z: Dictionary in _zincir:
			if z["tur"] != "bacak":
				continue
			var a0 := (_grest[z["kem"][0]] as Transform3D).origin
			var a1 := (_grest[z["kem"][1]] as Transform3D).origin
			var a2 := (_grest[z["kem"][2]] as Transform3D).origin
			var u := (a2 - a0).normalized()
			var pl := (a1 - a0) - u * (a1 - a0).dot(u)
			var fw := (on - u * on.dot(u)).normalized()
			if pl.length() > 1e-5:
				l[0 if z["yan"] == "l" else 1] = Vector2(pl.dot(fw), pl.dot(u.cross(fw))).normalized() * (a1 - a0).angle_to(a2 - a1)
		_diz_din[ad] = l
	var v: Vector2 = (_diz_din[ad] as Array)[s] + Vector2(one, 0.0)
	if v.length() < DIN_AZ:
		v.y = sqrt(DIN_AZ * DIN_AZ - v.x * v.x) * (-1.0 if v.y < 0.0 else 1.0)
	return v


## Duruştaki ayak evi: dinlenme pozunun ayağı (yanı ve açıklığı sınırlı), kalçanın biraz gerisinde; bir kez hesaplanır
func _durus_ev(z: Dictionary, s: int) -> Array:
	var isd: bool = _isagir43 and rig.activity in ISA_ADIM
	if isd != _isa_adim:
		_isa_adim = isd
		_durus_oz.clear()
	if _durus_oz.has(s):
		return _durus_oz[s]
	var sc := maxf(_dunya_olcek(), 0.01)
	var th: Array = [Vector3.ZERO, Vector3.ZERO]
	var ay: Array = [Vector3.ZERO, Vector3.ZERO]
	var kk: Array = [[], []]
	for y: Dictionary in _zincir:
		if y["tur"] == "bacak":
			var i := 0 if y["yan"] == "l" else 1
			kk[i] = y["kem"]
			th[i] = (_grest[y["kem"][0]] as Transform3D).origin
			ay[i] = (_grest[y["kem"][2]] as Transform3D).origin
	var on := (_qbs.inverse() * Vector3.BACK).normalized()
	var yan := ((th[0] as Vector3) - (th[1] as Vector3))
	yan -= on * yan.dot(on)
	_ga.rol0 = yan.y / maxf(Vector2(yan.x, yan.z).length(), 0.01)
	yan.y = 0.0
	yan = yan.normalized()
	var orta := ((th[0] as Vector3) + (th[1] as Vector3)) * 0.5
	var ort_on := (((ay[0] as Vector3) + (ay[1] as Vector3)) * 0.5 - orta).dot(on)
	var isr := 1.0 if s == 0 else -1.0
	var a: Vector3 = ay[s]
	var y_ := clampf((a - orta).dot(yan) * isr, DURUS_YAN_AZ / sc, DURUS_YAN_EN / sc) * isr
	var o_ := clampf((a - orta).dot(on) - ort_on + isr * float(_durus_v[3]) / sc, -DURUS_FARK / sc, DURUS_FARK / sc) - DURUS_ON / sc
	if isd:
		o_ -= isr * ISA_ACIK / sc      # sağ elle çalışan: sol ayak önde, sağ ayak (s 0: vuran elin yanı) geride
		y_ += isr * 0.02 / sc
	var bos := _dogal44 and not isd and (s == 0) == (float(_durus_v[5]) < 0.0)      # ağırlık taşımayan ayak: önde, ucu dışa
	if _dogal44 and not isd:
		o_ += (float(_durus_v[6]) if bos else -0.018) / sc
		y_ += isr * (0.012 if bos else -0.02) / sc
	var yer := Vector3(orta.x, a.y, orta.z) + yan * y_ + on * o_
	# Ayak ucunun açıklığı: dinlenmedeki yön (bilek -> parmak kökü), dışa en çok DURUS_ACIK
	var qf := Quaternion((_grest[kk[s][2]] as Transform3D).basis.orthonormalized())
	var par := skel.get_bone_children(kk[s][2])
	var qy := Quaternion.IDENTITY
	if not par.is_empty():
		var b: Vector3 = (_grest[par[0]] as Transform3D).origin - a
		var aci := atan2(b.dot(yan) * isr, b.dot(on))
		var h := clampf(aci + isr * float(_durus_v[4]), 0.05, DURUS_ACIK) + (float(_durus_v[7]) if bos else 0.0)
		# yan ekseni önden dışa dönüş: dikey eksende
		qy = Quaternion(Vector3.UP, (h - aci) * isr * signf(Vector3.UP.cross(on).dot(yan)))
	var q0 := Quaternion((_grest[kk[s][0]] as Transform3D).basis.orthonormalized())
	var q1 := Quaternion((_grest[kk[s][1]] as Transform3D).basis.orthonormalized())
	_durus_oz[s] = [yer, qy * qf, [q0, q1, qf]]
	return _durus_oz[s]


## Leğenin yatıklığı (GAyak._durus_pel'in çözdüğü): yalnız Pelvis kemiği (uyluk başları); gövde (Waist) Hip'ten gelir, oynamaz
func _durus_legen(wa: float) -> void:
	if _durus_pi < -1:
		_durus_pi = skel.find_bone("Pelvis")
	if _durus_pi < 0:
		return
	var y0 := skel.get_bone_pose_rotation(_durus_pi)
	if not _durus_yaz.is_empty() and absf(y0.dot(_durus_yaz[0])) > 0.9999995:
		y0 = _durus_yaz[1]      # klip bu karede yazmadı: önceki yatıklık üstünde duruyor
	_durus_yaz = []
	var a: float = _ga.rol * wa
	if absf(a) < 1e-4:
		skel.set_bone_pose_rotation(_durus_pi, y0)
		return
	var on := (_qbs.inverse() * Vector3.BACK).normalized()
	var k: Array = [Vector3.ZERO, Vector3.ZERO]
	for z: Dictionary in _zincir:
		if z["tur"] == "bacak":
			k[0 if z["yan"] == "l" else 1] = z["s"]
	var isr := signf(on.cross((k[0] as Vector3) - (k[1] as Vector3)).y)
	var pq := Quaternion(skel.get_bone_global_pose(skel.get_bone_parent(_durus_pi)).basis.orthonormalized())
	var y1 := (pq.inverse() * Quaternion(on, a * isr) * pq * y0).normalized()
	_durus_yaz = [y1, y0]
	skel.set_bone_pose_rotation(_durus_pi, y1)


## G37 KLİBİN AYAK EĞİMİ (sahibi: "yere basmıyor, dizleri bükük"). Ölçü (kadro GLB'leri, basışın ortası, ayak kalçanın altında):
## klipler ayak kemiğini her modelde aynı mutlak eğimde tutuyor, modelin kendi (yontulmuş, tabanı düz) ayağına göre burun aşağı:
## hikmet 9-10°, buro_riza 5-10°, fatih 14°, imparator 13°, biz_kadin2 16-17°, minotto 17-21°. Basan ayak bütün basış boyunca
## parmak ucundaydı (Hikmet'in bileği yerden 12,4 cm, düz ayakta 5,5), diz o kadar bükük kalıyordu (45-50°). Klip başına bir kez
## ölçülür: basışın ortasında tabanı zemine yaslayan dönüş; yürüme/koşu boyunca ayak kemiğine eklenir (topuk vuruşu ve parmak
## itişi aynı farkla durur). GDERI_TABAN0=1: eskisi
static var _taban37 := not OS.has_environment("GDERI_TABAN0")
static var _klip_tab := {}      # "model|klip" -> [dönüş, dönüş] (iskelet uzayı)

var _ktb_an := ""
var _ktb: Array = []

func _klip_taban(s: int, ayak: int) -> Quaternion:
	if _ktb_an == _anim and not _ktb.is_empty():
		return _ktb[s]
	var k := ad + "|" + _anim
	if not _klip_tab.has(k):
		_klip_tab[k] = _klip_taban_olc(ap.get_animation(_anim) if ap.has_animation(_anim) else null, _anim)
	_ktb = _klip_tab[k]
	_ktb_an = _anim
	return _klip_tab[k][s] if not (_klip_tab[k] as Array).is_empty() else Quaternion.IDENTITY


func _klip_taban_olc(an: Animation, an_ad: String) -> Array:
	var sonuc: Array = [Quaternion.IDENTITY, Quaternion.IDENTITY]
	if an == null or _ga == null:
		return sonuc
	var iz := _klip_iz(an)
	var on := (_qbs.inverse() * Vector3.BACK).normalized()
	for z: Dictionary in _zincir:
		if z["tur"] != "bacak":
			continue
		var s := 0 if z["yan"] == "l" else 1
		var f: int = z["kem"][2]
		var par := skel.get_bone_children(f)
		var mk: PackedByteArray = _hip_ort.get("@basma_%s_%d" % [an_ad, f], PackedByteArray())
		if par.is_empty() or mk.is_empty() or not _ga._taban_ok(s):
			continue
		# Basma dilimlerinden ayağın kalçaya en yakın (öne-arkaya) olduğu altısı
		var aday: Array = []
		for i in mk.size():
			if mk[i] == 1:
				var t := an.length * float(i) / mk.size()
				var kal := (_klip_fk(an, iz, t, "L_Thigh") + _klip_fk(an, iz, t, "R_Thigh")) * 0.5
				aday.append([absf((_klip_fk(an, iz, t, skel.get_bone_name(f)) - kal).dot(on)), t])
		aday.sort_custom(func(a, b): return a[0] < b[0])
		var top := Vector3.ZERO
		var n := mini(6, aday.size())
		for i in n:
			var t: float = aday[i][1]
			var q := _klip_fq(an, iz, t, f)
			var pn := skel.get_bone_name(par[0]) + "|r"
			var pq := an.rotation_track_interpolate(iz[pn], t) if iz.has(pn) else skel.get_bone_rest(par[0]).basis.get_rotation_quaternion()
			var c: Quaternion = (_ga._duzle(s, q, Vector3.UP, pq) as Quaternion) * q.inverse()
			if c.w < 0.0:
				c = -c
			top += c.get_axis() * c.get_angle() if c.get_angle() > 0.0001 else Vector3.ZERO
		if n > 0:
			top /= n
			top.y = 0.0
			sonuc[s] = Quaternion(top.normalized(), minf(top.length(), 0.6)) if top.length() > 0.001 else Quaternion.IDENTITY
	if OS.has_environment("GDERI_DBG"):
		print("GDERI taban %s/%s %.1f° %.1f°" % [ad, an_ad, rad_to_deg((sonuc[0] as Quaternion).get_angle()), rad_to_deg((sonuc[1] as Quaternion).get_angle())])
	return sonuc


func _klip_iz(an: Animation) -> Dictionary:
	var iz := {}
	for i in an.get_track_count():
		var ty := an.track_get_type(i)
		if ty == Animation.TYPE_ROTATION_3D or ty == Animation.TYPE_POSITION_3D:
			iz[str(an.track_get_path(i)).get_slice(":", 1) + ("|r" if ty == Animation.TYPE_ROTATION_3D else "|p")] = i
	return iz


## Klipte t anında kemiğin iskelet uzayındaki dönüşü
func _klip_fq(an: Animation, iz: Dictionary, t: float, i: int) -> Quaternion:
	var q := Quaternion.IDENTITY
	while i >= 0:
		var n := skel.get_bone_name(i) + "|r"
		q = (an.rotation_track_interpolate(iz[n], t) if iz.has(n) else skel.get_bone_rest(i).basis.get_rotation_quaternion()) * q
		i = skel.get_bone_parent(i)
	return q.normalized()


## G34d: ayak kemiğinin çocuğu (parmak) mı (bacak zincirlerinin)
var _parmak34 := {}

func _parmak34_mi(i: int) -> bool:
	if _parmak34.is_empty():
		_parmak34[-1] = true
		for z: Dictionary in _zincir:
			if z["tur"] == "bacak":
				for c in skel.get_bone_children((z["kem"] as Array)[2]):
					_parmak34[c] = true
	return _parmak34.has(i)


## G34d: basma maskesinde (1 basma) u evresinin içinde bulunduğu salınım diliminin ilerlemesi (0..1; geri oynatmada da evre)
func _sal_ilerle(mk: PackedByteArray, u: float) -> float:
	var n := mk.size()
	var x := u * n
	var i := mini(int(x), n - 1)
	var geri := 0
	while geri < n and mk[posmod(i - geri - 1, n)] == 0:
		geri += 1
	var ileri := 0
	while ileri < n and mk[posmod(i + ileri + 1, n)] == 0:
		ileri += 1
	if geri + ileri + 1 >= n:
		return -1.0
	var r := (float(geri) + (x - float(i))) / float(geri + ileri + 1)
	return clampf(1.0 - r if ap.speed_scale < 0.0 else r, 0.0, 1.0)


## G34c DİZ: animasyonun bacağı düz (ya da az bükük) iken IK bacağı bükünce (leğen indi, ayak basamakta) diz düzlemi
## belirsizdi: diz animasyonun dize kalan küçük sapmasına göre yana/İÇE bükülüyordu (boşta duran Nihat2'nin sol dizi 20–45°
## bükük, ayağa göre 95° içe; dönüşte "dizler içe"). Animasyonun dizi uyluk boyunun %35'inden az sapmışsa diz yönü gövdenin
## önüne doğru karışır (diz ayak ucunun üstünde). dyon: GAyak.diz_yonu'nun sonucu (ZERO: animasyonun düzlemi); iskelet
## uzayında.
func _diz34(dyon: Vector3, diz: Vector3, hedef_yon: Vector3, a: float, gx: Transform3D) -> Vector3:
	if hedef_yon.length() < 0.0001:
		return dyon
	var u := hedef_yon.normalized()
	var kd: Vector3 = dyon / 20.0 if dyon != Vector3.ZERO else diz
	var pl := kd - u * kd.dot(u)
	var esik := 0.35 * a
	if pl.length() >= esik:
		return dyon
	var fw: Vector3 = gx.basis.inverse() * rig.body.global_basis.z
	fw -= u * fw.dot(u)
	if fw.length() < 0.0001:
		return dyon
	var w := 1.0 - pl.length() / esik
	var yon := (pl.normalized() * (1.0 - w) if pl.length() > 0.0001 else Vector3.ZERO) + fw.normalized() * w
	return yon.normalized() * 20.0 if yon.length() > 0.0001 else dyon


## DİZ GERİYE DÖNMEZ: diz yönü uyluğun kalça -> hedef ayak çizgisine dik payından alınıyordu. Bacağı düz ve aşağı duran kliple
## (boşta) ayağı önde kalan kişide (yürürken duran) bu pay geriyi gösterir: öndeki diz bir karede 9-44 cm arkaya geçip 0,3 sn kuş
## bacağı gibi geriye bükülü kalıyordu. Klibin bacağı bütün olarak (ayağın burgusuyla) hedefe çevrilir, dizin KENDİ kalça -> bilek
## çizgisinden sapması alınır; sapma azsa (düz bacak) diz gövdenin önüne. GDERI_DIZYON0=1: eskisi
static var _dizyon0 := OS.has_environment("GDERI_DIZYON0")

func _diz_yon(z: Dictionary, g0: Quaternion, g1: Quaternion, burgu: Quaternion, hedef_yon: Vector3, gx: Transform3D, ayakta := 0.0) -> Vector3:
	var a := float(z["a"])
	var e0 := burgu * (g0 * (z["off1"] as Vector3))
	var b0 := e0 + burgu * (g1 * (z["off2"] as Vector3))
	if hedef_yon.length() < 0.0001 or b0.length() < 0.0001:
		return Vector3.ZERO
	var u := hedef_yon.normalized()
	var kd := Quaternion(b0.normalized(), u) * e0
	var pl := kd - u * kd.dot(u)
	var fw: Vector3 = gx.basis.inverse() * rig.body.global_basis.z
	fw -= u * fw.dot(u)
	if fw.length() < 0.0001:
		return pl * 20.0
	var w := clampf(1.0 - pl.length() / (0.35 * a), 0.0, 1.0)
	var yon := (pl / (0.35 * a) + fw.normalized() * w).normalized()
	if DIZ_DIN and ayakta * _durus_a > 0.0:
		var v: Vector2 = (_diz_v[0 if z["yan"] == "l" else 1] as Vector2).normalized()
		fw = fw.normalized()
		yon = yon.lerp(fw * v.x + u.cross(fw) * v.y, smoothstep(0.0, 1.0, _durus_a) * ayakta)
		if yon.length() < 0.05:
			yon = fw
	return yon.normalized() * 20.0


func _son_ayak_kaydet() -> void:
	for z: Dictionary in _zincir:
		if z["tur"] == "bacak":
			_son_ayak[0 if z["yan"] == "l" else 1] = skel.global_transform * skel.get_bone_global_pose(z["kem"][2]).origin
			_son_ayak_q[0 if z["yan"] == "l" else 1] = Quaternion((skel.global_transform.basis * skel.get_bone_global_pose(z["kem"][2]).basis).orthonormalized())


## W20 (#63 2a) BEBEK BACAĞINDA BASAN AYAK (sahibi: "yere basmıyor, kayıyor"). Bacak bebekten gelirken (_wa < 1: iş, tekme, hamle,
## çömelme, tutunma, betiğin yürüttüğü yavaş yer değiştirme) GAyak kapalı; bebeğin duruşu değişince ya da kök kayınca yere BASAN
## ayak yerde sürükleniyordu (3 hologram Hikmet'in tekmesinde destek ayağı 0,13–0,18 m; 26 düellocu hamlesi 0,17; 30o mazgal
## mızraklıları 0,1–0,33: klip bacağından bebeğinkine 0,2 sn'lik karışım). Son poz üstünde: yerdeki ayak EBEVEYN uzayında
## kilitlenir; bebeğin ayağı kilitten BBK_ESIK'ten çok uzaklaşınca ayak KALKIP yeni yerine basar (BBK_T'lik kavis, inişe dek
## kökün gideceği yer hesaba katılır). Öbür ayak havadayken (tekme) destek ayağı BBK_EN'e dek yerinde kalır. İki kemikli IK
## yalnız fark varken; ayağın yönü (dikey eksen) de kilitte. GDERI_BBKILIT0=1: eskisi
static var _bbk := not OS.has_environment("GDERI_BBKILIT0")
## G43 SEVİNÇ SEKMESİ (20o top ekibi, 6-13 cm): sevinen kişi yerden 5 cm sekiyor, "airborne" imi ayak kilidini bütün tepki boyunca
## kapatıyordu; klip bacağından bebeğinkine karışımda iki ayak yerde sürünüyordu. Sekmede kilit açık: ayak ya yerinde ya havada.
## GDERI_SEKME0=1: eskisi
static var _sekme43 := not OS.has_environment("GDERI_SEKME0")
const BBK_ESIK := 0.07
const BBK_EN := 0.26
const BBK_ACI := 0.45
const BBK_T := 0.26
const BBK_H := 0.055
const BBK_TEMAS := 0.045
const BBK_SON := 0.07
var _bbk_acc := 0.0
var _bbk_k := [Vector3.INF, Vector3.INF]                      # kilitli bilek (ebeveyn uzayı); INF yok
var _bbk_q := [Quaternion.IDENTITY, Quaternion.IDENTITY]      # kilitte çizilen ayak dönüşü (ebeveyn uzayı)
var _bbk_u := [-1.0, -1.0]                                    # adımın ilerlemesi (< 0 yok)
var _bbk_a := [Vector3.ZERO, Vector3.ZERO]                    # adımın çıkış yeri
var _bbk_qa := [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _bbk_h := [0.0, 0.0]
var _bbk_ek := [Vector3.ZERO, Vector3.ZERO]                   # havalanan ayakta sönen fark
var _bbk_zp := [Vector3.INF, Vector3.INF]                     # zemin ışınının atıldığı yer
var _bbk_zy := [NAN, NAN]
var _bbk_zt := [0.0, 0.0]
var _bbk_lp := Vector3.INF
var _bbk_ly := 0.0
var _bbk_par := -1

const BBK_IM := ["corpse", "airborne", "yigilma", "carried", "no_ground"]

func _bbk_uygun() -> bool:
	if not _bbk or not _ayak34 or _seyrek < 1 or _seyrek > 3 or kisi == null:
		return false
	if rig.activity in Rig.SEATED or rig.activity in Rig.Ayak.KAPSAM_DISI or rig.activity.begins_with("climb"):
		return false
	for m in BBK_IM:
		if kisi.has_meta(m) and not (_sekme43 and m == "airborne" and kisi.has_meta("sekme")):
			return false
	if kisi.get_parent() is Horse or kisi.get_node_or_null("ClimbAnim") != null:
		return false
	return absf(kisi.rotation.x) < 0.2 and absf(kisi.rotation.z) < 0.2


## Duran bebekte (imza aynı) de çalışması gerekiyor mu: adım sürüyor, fark sönüyor ya da kök son çizimden beri kıpırdadı
func _bbk_canli() -> bool:
	if not _bbk or not _ayak34 or _seyrek < 1 or _seyrek > 3 or _bbk_lp == Vector3.INF:
		return false
	return float(_bbk_u[0]) >= 0.0 or float(_bbk_u[1]) >= 0.0 or (_bbk_ek[0] as Vector3).length() > 0.002 or (_bbk_ek[1] as Vector3).length() > 0.002 \
			or kisi.position.distance_to(_bbk_lp) > 0.002 or absf(wrapf(kisi.rotation.y - _bbk_ly, -PI, PI)) > 0.01


func _bbk_sifirla() -> void:
	_bbk_k = [Vector3.INF, Vector3.INF]
	_bbk_u = [-1.0, -1.0]
	_bbk_ek = [Vector3.ZERO, Vector3.ZERO]
	_bbk_lp = Vector3.INF


func _bbk_zemin(s: int, w: Vector3) -> float:
	var t := Time.get_ticks_msec() * 0.001
	var zp: Vector3 = _bbk_zp[s]
	if zp == Vector3.INF or Vector2(zp.x - w.x, zp.z - w.z).length() > 0.06 or absf(zp.y - w.y) > 0.25 or t - float(_bbk_zt[s]) > 0.3:
		_bbk_zp[s] = w
		_bbk_zt[s] = t
		_bbk_zy[s] = Unclip.floor_y(kisi, w, 0.35, 0.35)
	var zy: float = _bbk_zy[s]
	return kisi.global_position.y if is_nan(zy) and not kisi.has_meta("climber") else zy


func _bb_kilit() -> void:
	var dt := _bbk_acc
	_bbk_acc = 0.0
	if not _bbk:
		return
	if _wa >= 1.0 or not _bbk_uygun():
		if _bbk_lp != Vector3.INF:
			_bbk_sifirla()
		return
	var par := kisi.get_parent() as Node3D
	var px := par.global_transform if par != null else Transform3D.IDENTITY
	var pi_ := px.affine_inverse()
	var pq := Quaternion(px.basis.orthonormalized())
	var par_id := par.get_instance_id() if par != null else 0
	if par_id != _bbk_par or dt > 0.4 or (_bbk_lp != Vector3.INF and _bbk_lp.distance_to(kisi.position) > 0.6):
		_bbk_sifirla()
	_bbk_par = par_id
	_bbk_lp = kisi.position
	_bbk_ly = kisi.rotation.y
	var gx := skel.global_transform
	var gi := gx.affine_inverse()
	var gq := Quaternion(gx.basis.orthonormalized())
	var sc := _dunya_olcek()
	var olc := sc / maxf(olcek, 0.001)
	var zl: Array = [{}, {}]
	var p := [Vector3.ZERO, Vector3.ZERO]
	var q := [Quaternion.IDENTITY, Quaternion.IDENTITY]
	var tem := [false, false]
	for z: Dictionary in _zincir:
		if z["tur"] != "bacak":
			continue
		var s := 0 if z["yan"] == "l" else 1
		var t2 := gx * skel.get_bone_global_pose(z["kem"][2])
		zl[s] = z
		p[s] = pi_ * t2.origin
		q[s] = (pq.inverse() * Quaternion(t2.basis.orthonormalized())).normalized()
		var zy := _bbk_zemin(s, t2.origin)
		var ac := t2.origin.y - ayak_taban(z["kem"][2]) * sc - zy
		tem[s] = not is_nan(zy) and ac < BBK_TEMAS * olc and ac > -0.25 * olc
	if (zl[0] as Dictionary).is_empty() or (zl[1] as Dictionary).is_empty():
		return
	for s in 2:
		var ps: Vector3 = p[s]
		var qs: Quaternion = q[s]
		var hd := ps
		var hq := qs
		if float(_bbk_u[s]) >= 0.0:
			# Adım: çıkış yerinden bebeğin ayağının inişteki yerine
			_bbk_u[s] = float(_bbk_u[s]) + dt / BBK_T
			var u := minf(float(_bbk_u[s]), 1.0)
			var e := smoothstep(0.0, 1.0, u)
			var a: Vector3 = _bbk_a[s]
			var ileri := (_vel34 * BBK_T * (1.0 - u)).limit_length(0.25 * olc)
			hd = a.lerp(ps + ileri, e)
			hd.y = lerpf(a.y, ps.y, e) + float(_bbk_h[s]) * sin(PI * u)
			hq = (_bbk_qa[s] as Quaternion).slerp(qs, e)
			if u >= 1.0:
				_bbk_u[s] = -1.0
				_bbk_ek[s] = Vector3.ZERO
				_bbk_k[s] = hd if tem[s] else Vector3.INF
				_bbk_q[s] = hq
		elif tem[s]:
			if _bbk_k[s] == Vector3.INF:
				_bbk_k[s] = ps + (_bbk_ek[s] as Vector3)      # havadan inen ayak çizildiği yere basar
				_bbk_q[s] = qs
			_bbk_ek[s] = Vector3.ZERO
			var k: Vector3 = _bbk_k[s]
			var d := Vector2(k.x - ps.x, k.z - ps.z).length()
			# Dikey eksende kilitteki yön; eğim ve parmak ucu bebeğin (güncel) ayağından
			var fq := (_bbk_q[s] as Quaternion) * qs.inverse()
			var yaw := 2.0 * atan2(fq.y, fq.w)
			yaw = wrapf(yaw, -PI, PI)
			hd = Vector3(k.x, ps.y, k.z)
			hq = (Quaternion(Vector3.UP, yaw) * qs).normalized()
			var z: Dictionary = zl[s]
			var bas_p := skel.get_bone_global_pose(z["kem"][0]).origin
			var uzak := (gi * (px * hd) - bas_p).length() > (float(z["a"]) + float(z["b"])) * 0.998
			var o := 1 - s
			var ob_adim: float = _bbk_u[o]
			var serbest: bool = (ob_adim < 0.0 or ob_adim > 0.7) and (bool(tem[o]) or ob_adim > 0.7)
			if (d > BBK_ESIK * olc or absf(yaw) > BBK_ACI or (uzak and d > 0.02 * olc)) and (serbest or d > BBK_EN * olc):
				_bbk_a[s] = hd
				_bbk_qa[s] = hq
				_bbk_h[s] = BBK_H * olc * clampf(maxf(d / (0.2 * olc), absf(yaw) / 1.2), 0.4, 1.0)
				_bbk_u[s] = 0.0
				_bbk_k[s] = Vector3.INF
		else:
			if _bbk_k[s] != Vector3.INF:
				var kf: Vector3 = _bbk_k[s]
				_bbk_ek[s] = Vector3(kf.x - ps.x, 0.0, kf.z - ps.z)
				_bbk_k[s] = Vector3.INF
			_bbk_ek[s] = (_bbk_ek[s] as Vector3) * exp(-dt / BBK_SON)
			hd = ps + (_bbk_ek[s] as Vector3)
		if hd.distance_to(ps) < 0.0015 and absf(hq.dot(qs)) > 0.99999:
			continue
		var zz: Dictionary = zl[s]
		var kem: Array = zz["kem"]
		var t0 := skel.get_bone_global_pose(kem[0])
		var g0 := Quaternion(t0.basis.orthonormalized())
		var g1 := Quaternion(skel.get_bone_global_pose(kem[1]).basis.orthonormalized())
		var hdf := gi * (px * hd)
		var pg := Quaternion(skel.get_bone_global_pose(skel.get_bone_parent(kem[0])).basis.orthonormalized())
		var r := _ik(zz, g0, g1, hdf, 1.0, t0.origin, 
				_diz34(Vector3.ZERO, g0 * (zz["off1"] as Vector3), hdf - t0.origin, float(zz["a"]), gx) if _dizyon0 \
				else _diz_yon(zz, g0, g1, Quaternion.IDENTITY, hdf - t0.origin, gx))
		var g2 := (gq.inverse() * pq * hq).normalized()
		skel.set_bone_pose_rotation(kem[0], (pg.inverse() * (r[0] as Quaternion)).normalized())
		skel.set_bone_pose_rotation(kem[1], ((r[0] as Quaternion).inverse() * (r[1] as Quaternion)).normalized())
		skel.set_bone_pose_rotation(kem[2], ((r[1] as Quaternion).inverse() * g2).normalized())


## Bacak IK'sı GAyak'ın dünya hedeflerine (bilek, ayak dönüşü). wa < 1: bebeğin bacağıyla karışım (geçiş).
func _ayak34_uygula(wa: float) -> void:
	if _ga == null:
		return
	var t0 := Time.get_ticks_usec() if _perf34 or GAyak.prof else 0
	_ayak34_uygula_ic(wa)
	if _perf34:
		_p34["us"] += Time.get_ticks_usec() - t0
	if GAyak.prof:
		GAyak._pr_ekle("ik", Time.get_ticks_usec() - t0)


func _ayak34_uygula_ic(wa: float) -> void:
	var gx := skel.global_transform
	var gi := gx.affine_inverse()
	var gqi := Quaternion(gx.basis.orthonormalized()).inverse()
	if _durus37:
		_durus_legen(wa)
	for z: Dictionary in _zincir:
		if z["tur"] != "bacak":
			continue
		var s := 0 if z["yan"] == "l" else 1
		var kem: Array = z["kem"]
		var pg := Quaternion(skel.get_bone_global_pose(skel.get_bone_parent(kem[0])).basis.orthonormalized())
		var t0 := skel.get_bone_global_pose(kem[0])
		var ar: Array = z.get("a34", [])
		var g0: Quaternion = ar[0] if ar.size() >= 2 else Quaternion(t0.basis.orthonormalized())
		var g1: Quaternion = ar[1] if ar.size() >= 2 else Quaternion(skel.get_bone_global_pose(kem[1]).basis.orthonormalized())
		var q2: Quaternion = gqi * (_ga.hedef_qw(s) as Quaternion)
		var hdf := gi * (_ga.hedef_w(s) as Vector3)
		var dyon: Vector3
		if _dizyon0:
			dyon = _ga.diz_yonu(g0 * (z["off1"] as Vector3), q2, ar[2] if ar.size() == 3 else q2)
			dyon = _diz34(dyon, g0 * (z["off1"] as Vector3), hdf - t0.origin, float(z["a"]), gx)
		else:
			dyon = _diz_yon(z, g0, g1, _ga.diz_burgu(q2, ar[2]) if ar.size() == 3 else Quaternion.IDENTITY, hdf - t0.origin, gx,
					1.0 if float(_ga.adim[s]) < 0.0 else clampf(absf(float(_ga.adim[s]) - 0.5) * 6.0 - 2.0, 0.0, 1.0))
		var r := _ik(z, g0, g1, hdf, 1.0, t0.origin, dyon)
		var l0: Quaternion = pg.inverse() * (r[0] as Quaternion)
		var l1: Quaternion = (r[0] as Quaternion).inverse() * (r[1] as Quaternion)
		var l2: Quaternion = (r[1] as Quaternion).inverse() * q2
		if wa < 1.0:
			l0 = skel.get_bone_pose_rotation(kem[0]).slerp(l0, wa)
			l1 = skel.get_bone_pose_rotation(kem[1]).slerp(l1, wa)
			l2 = skel.get_bone_pose_rotation(kem[2]).slerp(l2, wa)
		skel.set_bone_pose_rotation(kem[0], l0)
		skel.set_bone_pose_rotation(kem[1], l1)
		skel.set_bone_pose_rotation(kem[2], l2)
		_ga.ik_hata[s] = (gx * skel.get_bone_global_pose(kem[2]).origin).distance_to(_ga.hedef_w(s)) if wa >= 1.0 else 0.0
		if _dbg34 and OS.get_environment("AYAK34DBG2") == "1":
			print("A34IK s=%d hdf=%s t0=%s a=%.3f b=%.3f sc=%.3f gxs=%s erim=%.3f after=%s" % [s, str(gi * (_ga.hedef_w(s) as Vector3)), str(t0.origin), z["a"], z["b"], _dunya_olcek(), str(gx.basis.get_scale()), ((gi * (_ga.hedef_w(s) as Vector3)) - t0.origin).length(), str(skel.get_bone_global_pose(kem[2]).origin)])
	_ga.bitir()


## Hip'in yatay ötelemesi: animasyonun ortalama farkı (animasyona göre sabit, run ≈0,43 birim) çıkarılır, adım
## içindeki salınım kalır; katmanlar/animasyonlar arası geçişte fark yumuşakça değişir (sıçrama yok).
## Ayakta boşta (BOSTA) salınım da kalkar, kalça ayakların üstünde kalır: yeniden üretilen Fatih'in boşta animasyonlarında
## kalça bir yandan öbürüne dünyada ~30 cm gidiyordu (idle -0,035..0,139 birim; Nihat2/Hikmet'te sabit). 43o'da kare
## salınımın ucuna düşünce gövde 25 cm yana kaymış, sarkan kol gövdeye göre yana açık görünüyordu (sahibi: "çok açık").
## Yürüyüş ve koşuda adım içindeki salınım kalır (kalça ileri-geri gitmezse basan ayak kayar).
var _bos_w := 0.0
## G37 KALÇA PAYI KLİP GEÇİŞİYLE (13:city, tests/_w22/duraklat: 16,8 cm): klibin kalça payı (21-25 cm) 0,2 sn'lik üstel eğriyle
## izleniyordu; iskelet ise klipler arasında AnimationPlayer'ın doğrusal karışımıyla geçiyor. İkisi tutmadığından yeni kurulan,
## bebek pozundan klibe dönen ya da duruştan yürüyüşe geçen kişinin kalçası kökten 5-19 cm kayık çiziliyordu. Pay artık klip
## geçişiyle aynı süre ve saatte ilerler (_hip_pay); kalça dinlenmedeyken boşta kilidi (_bos_w) tam başlar. GDERI_KALCAILK0=1
static var _kalca37 := not OS.has_environment("GDERI_KALCAILK0")
var _hip_ilk := true
var _ho0 := Vector3.ZERO     # geçiş başındaki pay
var _ho_t := 0.0
var _ho_s := 0.0             # klip geçişinin süresi (0: hemen)

func _hip_pay(sure: float) -> void:
	_ho0 = _hip_ofs
	_ho_t = 0.0
	_ho_s = sure if _anim != "" else 0.0



## W20 FX-A GÖVDE DENGESİ (çürütücü 3: Nihat "penguen", silueti bozan üst kol açıklığı). Tripo boşta klibi leğeni sağa itip gövdeyi
## sola devirir (kontrapposto): omuzların ortası kalça merkezinden dinlenmedekine göre 2-5 cm sola kayar (tests/_fxa/govde_olc:
## nihat2 R omuz kalçadan 23,1 cm, L 31,6; hikmet 22,6/30,2). Sağ kol kalçanın/ceket eteğinin üstüne iner, eteği aşmak için
## yana 12-14° açılır (kaçış payı bunu ancak kolu öne alıp dirseği 36-45° bükerek kapatıyordu). İnsanda o leğen duruşunu omurga
## karşılar: omuzlar ayakların üstünde kalır. Gövde belden (Waist) fazlalık kadar geri yatar (baş da onunla dikleşir).
## Fazlalığın yürüyen ortalaması kullanılır: klibin gövde salınımı kalır. Yürürken/koşarken söner.
## GDERI_FX3A0=1: yok
## Omuz ortasının dinlenmede kalçaya göre yan kaçıklığının sayılan payı (Tripo iskeletinde T pozda da 0,5-1 cm var)
const DENGE_OFS := 0.5
const DENGE_EN := 0.08
const DENGE_T := 1.2
var _denge_w := 0.0
var _denge := INF
var _denge_ofs := INF
var _denge_bel := -2
var _denge_yaz := []      # [yazılan bel dönüşü, düzeltmesiz bel dönüşü]

func _govde_dengele(dt: float) -> void:
	if not _dogal44:
		_govde_dengele0(dt)
		return
	# Klibin yazmadığı kemikte önceki ek duruyor: önce geri al (birikmesin)
	for i: int in _dg_yaz:
		var y: Array = _dg_yaz[i]
		if absf(skel.get_bone_pose_rotation(i).dot(y[0])) > 0.9999995:
			skel.set_bone_pose_rotation(i, y[1])
	_dg_yaz.clear()
	_govde_dengele0(dt)
	_dogal_govde()


## ASCI 44 DOĞAL DURUŞ (sahibi: "insanların duruşları dimdik, daha doğal olsun"). Boşta klibinde iki ayak yan yana, omuzlar terazi, kollar
## iki yanda sarkıyordu. Şimdi ağırlık kişinin kendi yanındaki bacakta: kalça oraya kayar, boştaki ayak önde ve dışa dönük, dizi kırık
## (_durus_sal, _durus_ev); bel kalçayı karşılar, omuz taşıyan yanda alçalır, gövde az döner, baş yana yatar (burası); el belde, kuşakta
## ya da önde kavuşuk (_fxd_onde). Kişinin yerinden belirlenir: yan yana iki kişi aynı durmaz. GDERI_DOGAL0=1: eskisi
static var _dogal44 := not OS.has_environment("GDERI_DOGAL0")
const DOGAL_SAL := 0.046      # m, kalçanın taşıyan bacağa kayması
const DOGAL_ROL := [["Waist", 0.065], ["Spine01", -0.055], ["Spine02", -0.09], ["NeckTwist01", 0.035]]
var _dg_yaz := {}             # kemik -> [yazılan, eksiz]
var _dg_i := {}

func _dogal_govde() -> void:
	if _durus_v.size() < 10 or _durus_a <= 0.0:
		return
	var w := smoothstep(0.0, 1.0, _durus_a)
	var on := (_qbs.inverse() * Vector3.BACK).normalized()
	var yuk := (_qbs.inverse() * Vector3.UP).normalized()
	var don := float(_durus_v[8]) * w
	for e: Array in DOGAL_ROL:
		_dg_ek(e[0], Quaternion(on, float(e[1]) * _durus_u))
	_dg_ek("Spine01", Quaternion(yuk, don))
	_dg_ek("NeckTwist01", Quaternion(yuk, -don * 0.55))
	_dg_ek("Head", Quaternion(on, float(_durus_v[9]) * w))


func _dg_ek(kemik: String, q: Quaternion) -> void:
	if not _dg_i.has(kemik):
		_dg_i[kemik] = skel.find_bone(kemik)
	var i: int = _dg_i[kemik]
	if i < 0:
		return
	var par := skel.get_bone_parent(i)
	var pq := Quaternion(skel.get_bone_global_pose(par).basis.orthonormalized()) if par >= 0 else Quaternion.IDENTITY
	var y0 := skel.get_bone_pose_rotation(i)
	var y1 := (pq.inverse() * q * pq * y0).normalized()
	_dg_yaz[i] = [y1, _dg_yaz[i][1] if _dg_yaz.has(i) else y0]
	skel.set_bone_pose_rotation(i, y1)


func _govde_dengele0(dt: float) -> void:
	if _fx3a0:
		return
	var yur := _anim == "walk" or _anim == "run"
	_denge_w = move_toward(_denge_w, 0.0 if yur else 1.0, dt / 0.4)
	if _denge_w <= 0.0:
		return
	var l := int(_b.get("L_Upperarm", -1))
	var r := int(_b.get("R_Upperarm", -1))
	if _denge_bel < -1:
		_denge_bel = skel.find_bone("Waist")
	if l < 0 or r < 0 or _denge_bel < 0:
		return
	var yan := (_qbs.inverse() * Vector3.RIGHT).normalized()
	var on := (_qbs.inverse() * Vector3.BACK).normalized()
	var yuk := (_qbs.inverse() * Vector3.UP).normalized()
	if _denge_ofs == INF:
		_denge_ofs = (((_grest[l] as Transform3D).origin + (_grest[r] as Transform3D).origin) * 0.5 - (_grest[_hip_i] as Transform3D).origin).dot(yan)
	var hip := skel.get_bone_global_pose(_hip_i).origin
	var om := (skel.get_bone_global_pose(l).origin + skel.get_bone_global_pose(r).origin) * 0.5 - hip
	var fz := atan2(om.dot(yan) - _denge_ofs * DENGE_OFS, maxf(om.dot(yuk), 0.01))
	_denge = fz if _denge == INF else lerpf(_denge, fz, 1.0 - exp(-dt / DENGE_T))
	var a := clampf(_denge, -DENGE_EN, DENGE_EN) * smoothstep(0.0, 1.0, _denge_w)
	if absf(a) < 1e-4:
		return
	# + a: omuzlar sağdan (yan eksi) geri; ön eksen çevresinde. Baş gövdeyle gelir: klipte gövdenin devrilmesiyle baş da
	# yana yatıktı (olc/bas.jpg), aynı dönüş onu da dikleştirir
	var q := Quaternion(on, a)
	var pq := Quaternion.IDENTITY
	var par := skel.get_bone_parent(_denge_bel)
	if par >= 0:
		pq = Quaternion(skel.get_bone_global_pose(par).basis.orthonormalized())
	# Bel bu karede klipten yazılmadıysa (anahtarsız) önceki düzeltme üstünde duruyor: tabanı geri al
	var y0 := skel.get_bone_pose_rotation(_denge_bel)
	if not _denge_yaz.is_empty() and absf(y0.dot(_denge_yaz[0])) > 0.9999995:
		y0 = _denge_yaz[1]
	var y1 := (pq.inverse() * q * pq * y0).normalized()
	_denge_yaz = [y1, y0]
	skel.set_bone_pose_rotation(_denge_bel, y1)


## Klibin kök hareketi var mı (HIZ 44: klip başına bir kez aranır)
var _kk_an := "?"
var _kk := false

func _kok_klip() -> bool:
	if _kk_an != _anim:
		_kk_an = _anim
		_kk = bool(_hip_ort.get("@kok_" + _anim, false))
	return _kk


func _hip_sabitle(delta: float) -> void:
	var hedef: Vector3 = _hip_ort.get(_anim, Vector3.ZERO)
	if not _kalca37:
		_hip_ofs = _hip_ofs.lerp(hedef, clampf(delta / KARISIM, 0.0, 1.0))
	# G34 bölgesi, W19 adım 12 (tek dokunuş): tepki klibi de boşta sayılır, kalça XZ dinlenmeye kilitlenir (klibin salınımı ve
	# küçük kök kayması: fatih greet_01 omuz z -1,52..1,65 -> 0,01..0,07 m, w18 dv k1). Kendi bayrağı GDERI_KLIPKALCA0
	var bos := ((_anim in BOSTA or (KLIP_KALCA and _anim == _em_klip and _em_klip != "")) and not _o44_kalcasalin0) \
			or _kok_klip()
	if _kalca37 and _hip_ilk:
		_bos_w = 1.0      # önceki karede kalça dinlenmedeydi
	_hip_ilk = false
	_bos_w = move_toward(_bos_w, 1.0 if bos else 0.0, delta / KARISIM)
	var rb := skel.get_bone_pose_rotation(_root_i)
	var rp := skel.get_bone_pose_position(_root_i)
	var c := rp + rb * skel.get_bone_pose_position(_hip_i)
	c -= _hip_ofs
	if _bos_w > 0.0:
		var hr: Vector3 = (_grest[_hip_i] as Transform3D).origin
		c.x = lerpf(c.x, hr.x, _bos_w)
		c.z = lerpf(c.z, hr.z, _bos_w)
	skel.set_bone_pose_position(_hip_i, rb.inverse() * (c - rp))


func _bas_ekle() -> void:
	var hq := _qbs.inverse() * rig.head.quaternion * _qbs
	var pg := Quaternion(skel.get_bone_global_pose(_boyun_i).basis.orthonormalized())
	var loc := skel.get_bone_pose_rotation(_bas_i)
	skel.set_bone_pose_rotation(_bas_i, pg.inverse() * hq * pg * loc)


## Model giyili mi (denetimler, testler)
func giyili() -> bool:
	return model != null


## Modelin el kemiğinin dünya konumu (yan: "l"/"r" bebeğin kolu)
## 0.99.143 OKÇU: nişanda yay çeken elin (çene) hizasına kalkar. Bebeğin "aim" pozunda yay göğüs hizasındaydı: takılı ok
## çeneden yaya ~30° aşağı yatıyordu. Yay düğümü yalnız kaldırılır (ebeveyn uzayında ek; dinlenme dönüşümü her kare yeniden
## yazılıyorsa ek zaten silinmiştir, yazılmıyorsa önceki ek geri alınır, birikmez); kol erimi aşılmaz.
func _yay_kaldir(z: Dictionary, yay: Node3D, yeniden_yazildi: bool) -> void:
	var par := yay.get_parent() as Node3D
	if par == null:
		return
	var once: Vector3 = yay.get_meta("gd_yay_ek", Vector3.ZERO)
	if not yeniden_yazildi:
		yay.position -= once
	yay.set_meta("gd_yay_ek", Vector3.ZERO)
	if rig.activity != "aim":
		return
	var gx := skel.global_transform
	var hb: Vector3 = gx * skel.get_bone_global_pose(_bas_i).origin
	var omz: Vector3 = gx * skel.get_bone_global_pose(z["kem"][0]).origin
	var u := maxf(omz.distance_to(hb), 0.05)
	var g := yay.global_position
	var dy := clampf(hb.y - 0.1 * u - 0.02 - g.y, 0.0, 0.3)
	if dy < 0.005:
		return
	var hedef := g + Vector3(0, dy, 0)
	var erim := (float(z["a"]) + float(z["b"])) * gx.basis.get_scale().x * 0.95
	if hedef.distance_to(omz) > erim:
		hedef = omz + (hedef - omz).normalized() * erim
	var ek := par.global_transform.basis.inverse() * (hedef - g)
	yay.position += ek
	yay.set_meta("gd_yay_ek", ek)


## W19Y5 (#38, Person._devir_bulus): kolun omzu (dünya; katman 2'de iskelet omzu) ve erimi (dünya; üst + ön kol boyu)
func omuz_erim(yan: String) -> Array:
	for z: Dictionary in _zincir:
		if z["tur"] == "kol" and z["yan"] == yan:
			var gx := skel.global_transform
			return [gx * (z["s"] as Vector3), (float(z["a"]) + float(z["b"])) * absf(gx.basis.get_scale().x)]     # aynada (GDERI_AYNA) ölçek x eksi
	return [Vector3.INF, 0.0]


## W19Y5 (#38): elin çizilen (son karede ekrana giden) yeri. _isle'de animasyon ilerleyince (_wa > 0) iskelet çizilene dek ham
## klip pozunu tutar: Person.receive_from işlemde el_konumu okuyunca oturan Fatih'in eli dizindeki klip yerinden (x +0,58,
## y 1,46) okunuyor, alanın uzanma hedefi eşyadan 0,3 m sapıyordu (oyun x12r: geri alma devirlerinde sahiplik karesinde el
## aralığı 0,22-0,30). Taze anlık görüntü (_kol_anlik, ilerletmeden önce) varsa o; yoksa el_konumu
func el_cizilen(yan: String) -> Vector3:
	for z: Dictionary in _zincir:
		if z["tur"] == "kol" and z["yan"] == yan:
			if _anlik_gecerli and _kol_anlik_taze(z) and z.has("an_W"):
				return z["an_W"]
			break
	return el_konumu(yan)


func el_konumu(yan: String) -> Vector3:
	for z: Dictionary in _zincir:
		if z["tur"] == "kol" and z["yan"] == yan:
			return skel.global_transform * skel.get_bone_global_pose(z["kem"][2]).origin
	return Vector3.INF


## Modelin avucu (dünya): el kemiği başından kemik doğrultusunda 9 cm'lik parça [baş, uç] (parmak kemiği yok)
func avuc(yan: String) -> Array:
	for z: Dictionary in _zincir:
		if z["tur"] == "kol" and z["yan"] == yan:
			var h: int = z["kem"][2]
			var g := skel.global_transform * skel.get_bone_global_pose(h)
			var yon: Vector3 = (g.basis * (z["el_yon"] as Vector3)).normalized()
			return [g.origin, g.origin + yon * 0.09]
	return [Vector3.INF, Vector3.INF]


func ayak_konumu(yan: String) -> Vector3:
	for z: Dictionary in _zincir:
		if z["tur"] == "bacak" and z["yan"] == yan:
			return skel.global_transform * skel.get_bone_global_pose(z["kem"][2]).origin
	return Vector3.INF


## W19 K1: satır sonunda kollar ve gövde katman 2'de beklerken (_w2k > 0, alt beden katman 1'de) 2: bebeğin kolu görünür
## (Rig jest planı "katman 1 = bebek kolu görünmez" diye okur; _w2k bayrak kapalıyken _w2)
func katman() -> int:
	return 1 if _w2k <= 0.0 else 2


func _exit_tree() -> void:
	_hepsi.erase(self)
	# W19 K1: GDeri kalkınca bebeğin kolu yeniden görünür: Rig kıpırdanmayı yeniden açar
	if rig != null and is_instance_valid(rig):
		rig.katman1 = false


func _enter_tree() -> void:
	if model != null and not self in _hepsi:
		_hepsi.append(self)

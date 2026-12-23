# SEMTLER · merkez, doğu, Marmara yüzü, Lykos ve sarnıçlar (23 Aralık, salt okuma)

Okunan ağaç: `/home/user/nothistorygame` (çalışma kopyası). Kısaltmalar: (e, n) = Ayasofya kubbesinden gerçek metre; "dünya" = oyun konumu, `x = e·0,35`, `z = −n·0,35` (`geo.gd:12-13`). Aralıklar `geo.gd:366 mahalle()` işlevinin 25 m'lik örneklemesinden (Python eşi; kıyı arazi taramasıyla değil çokgenle kesildi, kıyıda birkaç hektar oynar). "Tahmin" yazmayan her kod sözü dosya:satırla okundu. 1453 kimliği `docs/ISTANBUL_1453.md` §4, §6, §7 ve `docs/ISTANBUL_YERLER.csv`'den; orada olmayan yakıştırma "tasarım" diye işaretli.

---

## 0. Önce bunu oku: semtler neden birbirine benziyor

1. **Semtin adı hiçbir görsel karara girmiyor.** `mahalle()` ad, tür, yoğunluk döndürüyor; kuran bütün dosyalar yalnız türü okuyor: `sokak.gd:905-946` (`_tur/_alt/_serit/_yog`), `hayat_veri.gd:57`, `hayat_yakin.gd:356`, `ayrinti_sokak.gd:50`, `dunya.gd:451, 630`. Tek yer farkı Latin şeridi (`sokak.gd:949`). Yani Psamathia, Xerolophos, Deuteron, Aksaray, Kyparission aynı ev çekilişinden (`sokak.gd:1212 _sec`), aynı yama listesinden (`:1819 _doku`), aynı sokak eşyasından (`ayrinti_sokak.gd:15 SEC`), aynı yedi avlu ağacından (`mahalle_doku.gd:504 AVLU_AGAC`) ve aynı zemin renginden (`mahalle_doku.gd:373 _renk`, yalnız yol sınıfı) çıkıyor.
2. **Duvar biçimi rastgele:** `evler.gd:233  bicim := tohum % 5`. Semtin duvar malzemesi (taş-tuğla, badana, sıva, ahşap, kerpiç) hiçbir yerde ağırlıklı değil.
3. **Şehrin batısı yanlış dolu.** Mese'nin iki batı kolu baştan sona "çarşı": hattın 70 m yakını yoğunluk 0,95, üç katlı dükkân (110,6 ha, yarımadanın %7,7'si). Bu şerit Studios Manastırı'nın, Diomedes'in ve Altın Kapı'nın içinden geçiyor: 1453'te tarla olan yer bugün Kapalıçarşı sıklığında. Belgeye göre seyrek/boş (`ISTANBUL_1453.md:19`): Altın Kapı–Yedikule, Tauri–Arkadius arası, Xerolophos, Marmara yamaçları, Lykos. Kodda batı "sık" türün alt sınırına (0,60) çakılı; `_tur` bunu "orta"ya çeviriyor (`sokak.gd:913`), bostan yalnız rastgele adalarda ve Lykos şeridinde.
4. **Bütün forumlar aynı sekiz eşyayla doluyor:** `sokak.gd:1657-1658` (`FORUM_IDS`, `FORUM_SET`: dördü pazar köşesi). Yalnız ortadaki sütun değişiyor.
5. **Mahalle kilisesi 150 m'de bir** (`sokak.gd:1786 KILISE_ARA`), semte bakmadan üç tipten rastgele (`:1811`).

### Önerilen kanca: SEMT PROFİLİ (tek tablo, tek okuyucu)
Yeni dosya `scripts/world/ist/semt_profil.gd` (ad tasarım): `static func al(ad: String, tur: String) -> Dictionary`. Bir ekip yazar, semt ekipleri yalnız kendi satırlarını doldurur. Okuma noktaları:

| Nerede | Bugün | Profilden gelecek |
|---|---|---|
| `geo.gd:366 mahalle()`, `:659 MAH_OZEL`, `:671 MAH_AD` | ad + tür + yoğunluk | eksik adlar (§3), Mese kolunun üç kesimi, semt başına yoğunluk alt sınırı |
| `sokak.gd:1212 _sec` | tür → kat, tip | kat payı, tip payı, harap payı |
| `evler.gd:233` ve `ornekler()` `:67` | `tohum % 5` | duvar biçimi ağırlığı (kitte her (v, tip) ağının biçimi sabit; seçim biçime göre süzülür: tahmin) |
| `sokak.gd:1819 _doku`, `:1951 _ogeler`, `:1789 _kilise_yerleri` | tür → yama | yama payları (bostan, bağ, buğday, harabe türü), kilise tipi ve sıklığı |
| `sokak.gd:1660 _eser_meydan_doldur`, `:1549 _meydanlar` | tek FORUM_SET | forum başına küme listesi |
| `ayrinti_sokak.gd:15 SEC`, `:27 MEYDAN_SEC` | tür → eşya | semtin mesleği |
| `mahalle_doku.gd:504 AVLU_AGAC` (`:710`, `:1256`) | yedi ağaç | semtin iki üç ağacı |
| `mahalle_doku.gd:146 _zt`, `:373 _renk` | yol sınıfı | döşeme türü: plak, kırık plak, toprak, basamak |
| `hayat_yakin.gd:32 TARGET`, `:34 WEIGHT` | tür → kalabalık | kim dolaşıyor (keşiş, asker, balıkçı, bostancı, hamal) |

**Ayırt edilme ilkesi (her satırda beş işaret):** uçuştan okunan bir **siluet**, bir **duvar/çatı rengi**, bir **zemin**, bir **meslek**, bir **bitki**. Aşağıdaki "imza" satırları budur; adı saklı karede semti bu beş işaretten bilmek mümkün olmalı.

---

## 1. Ortak yeni parçalar (birden çok semt ister; önce bunlar)
Kısa kodlar aşağıdaki satırlarda kullanılıyor. "Hazır" = `refs/koy/semt_p*` `cikti/` içinde var; hazır olması 8 aldığı anlamına gelmez.

| Kod | Parçalar | Hazır olan | Eksik |
|---|---|---|---|
| **EV** | 292 (plan, tip) ağı | P4: 10 sağlam ev (13, 9, 44, 50, 55, 56 sıra · 22, 31, 32 dükkân · 49 fırın) + 7 yanık ev | 282 ağ; teras, kulübe, konak, han, latin, ambar, demirci, harap, kule tiplerinin hiçbiri yok |
| **SOKAK** | döşeme, kenar, toprak, basamak | P5 `yol_doseme25` (6+2), `yol_kenar075`, `yol_toprak25` | Mese'nin iri mermer plağı, basamaklı yokuş, otlu kırık döşeme, avlu taşı |
| **REVAK** | Mese ve forum revağı | yok | sütun + kaide + başlık + kemer + üst örtü; sağlam / yarı yıkık / yalnız sütun; araya örülmüş dükkân duvarı |
| **ÇARŞI** | dükkân ağzı, tezgâh, tente, tabela, mal yığını | P5 çuval, küp, sepet, araba | tezgâh, tente, fırın, terazi, kasap askısı, mum sehpası, ikona rafı, dokuma |
| **AVLU** | duvar, kapı, kuyu, küp, kümes, ip, çardak | P9 asma, ağaçlar | hepsi |
| **BOSTAN** | tarh, ark, kuyu çıkrığı, kuru taş duvar, çit, bekçi kulübesi, gübre yığını, kovan | P9 ağaç, asma, ot; P10 toprak | hepsi (P9'un karışık bostan sahnesi yalnız bitki) |
| **HARABE** | çatısız duvar, tonoz, kemer, devrik sütun, başlık, mozaik zemin parçası | P12 `kilise_yikik`, `polyeuktos`, `buyuk_saray` (bütün yapı); P5 `enkaz_*` | tek tek dizilen parçalar |
| **MANASTIR** | avlu duvarı, revak, hücre dizisi, fiale, simandron çatkısı, haçlı taş, lahit | P12 `kilise_hac`, `kilise_tek` | hepsi |
| **SARNIÇ** | duvar dilimi, köşe, çökük dilim, merdiven, su izi, kamışlı birikinti | yok | hepsi; Mokios, Aspar, Aetios'u ve Lykos'u tek takım çözer |
| **DENİZ SURU** | `deniz_yuz34`, kule 8 × 7,6 × 14,5, diş, 3 deniz kapısı, gömülü sütun gövdesi, dalgakıran kayası | şartnamede yazılı (`SARTNAME.md` §2.2), P2 teslimlerinde **yok** | hepsi |
| **LİMAN** | rıhtım taşı, ahşap iskele, palamar babası, kayıkhane, kızak, ağ sehpası, kasa, sandal, batık tekne | P11 gemi, köprü; P8 su, köpük | hepsi |
| **YOKSUL** | kerpiç kulübe, saman çatı, ağıl, samanlık, mülteci bezliği | P11 `cadir_barinak`, `cadir_can` (yakıştırma) | hepsi |

---

## 2. Semtler

### A. Birinci tepe: Ayasofya, Augustaion, Akropolis, saraylar

**A1 · Ayasofya çevresi ve Patrikhane** (koddaki ad: "Ayasofya çevresi")
- *Yer:* merkez (−64, 159); e −625…500, n −475…625; 73,6 ha. Dünya (−22, −56), x −219…175, z −219…166. Tür "sık", yoğunluk 0,88 (`geo.gd` Ayasofya'ya < 650 m kuralı).
- *Bugün:* Ayasofya kendi kabuğu ×1,5 (`sehir.gd:1905-1925`, `:2393 _make_aya`; G-model); atrium, vaftizhane, skeuophylakion, patrikhane, Khalke revakı (`sehir.gd:2077`, `sehir_eser.gd aya_cevre`); üç konak/han evi "patrikhane" (`sokak.gd:1748`); Aya İrini `hipodrom_aug.gd:273` (70, 95); Milion `:200` (−250, −25); çevresi sıradan "sık" ev.
- *1453:* minaresiz büyük kurşun kubbe, yağmurla kararmış sarımsı-pembe sıva ve kırmızı tuğla, 1317 payandaları; kiliseye yapışık mumcu, buhur, ikona dükkânları; kapıda dilenci ve keşiş, birlik kararından sonra yarı boş cemaat; fiale; patrikhane avlusunda kilise görevlileri; kubbede güvercin, martı.
- *İmza (tasarım):* siluet kubbe + kurşun; duvar kireçli açık sıva; zemin yıpranmış mermer plak; meslek mum ve ikona; bitki servi.
- *Hazır:* P12 `ayasofya` (8 alan kareler var), `ayairini` (8/8), P9 servi. *Yeni:* patrikhane konağı ve avlu kapısı, vaftizhane, skeuophylakion, fiale, mumcu barakası dizisi (ÇARŞI), avlu duvarı; dip çevresi (P12 EK 3 istiyor).
- *Görünüş:* 24 (yürünür, avlu; puan 5/5), 25, 26, 31o (`ISTANBUL_PLAN.md` §3); 7 ve 11'de yan görev konma yeri ("aya", `baglama.gd PERCH_ESLE`): 0 m. 13'te uçuş (eski dünya).

**A2 · Meydan (Ayasofya oyun alanı)**
- *Yer:* dünya dikdörtgeni x −118…−63, z −25…25 (`sehir.gd:2884 _meydan_rect`); gerçek e −337…−180, n −71…71.
- *Bugün:* v2'de döşeme `sehir.gd:2055` (`ESER.meydan`); bölümde eski kurucu `byz_city.gd:977-1109` (Ayasofya cephesi), `:1299` tırmanma, `:648` zemin, `:885` cadde, `:1882` hayat. 24'ün gördüğü cephe "tek tuğla dokulu düz kutu".
- *1453:* narteks önü atrium kalıntısı, revak sütunları, imparatorluk kapısı; ortada ayin alayı; merdivende dilenciler.
- *Hazır:* P12 `ayasofya`; P5 döşeme. *Yeni:* REVAK (atrium), fiale, narteks kapısı yakın kademesi, SOKAK iri mermer plak.
- *Görünüş:* 24 yürünür (3 m), 25, 26, 31o; 7/11 uçuş inişi.

**A3 · Augustaion, Milion, Khalke, Zeuksippos** (Augustaion adı `geo.gd MAH_AD`'da var, **hiç üretilmiyor**: "Ayasofya çevresi" yutuyor)
- *Yer:* Augustaion yapısı (−60, −95), dünya (−21, 33); Zeuksippos (−170, −185); Khalke (−45, −150); Milion (−250, −25), dünya (−88, 9). Meydan ~100 × 60 m. CSV Augustaion (−84, −67).
- *Bugün:* `hipodrom_aug.gd:103` (sütun + atlı heykel), `:200` Milion; `hipodrom_saray.gd:157` Khalke, `:213` Zeuksippos; hepsi kutu dilinde. Ölçek 0,45 ve 0,5 (`sehir.gd:1344 GENIS`).
- *1453:* mermer döşemesi sökülmüş, yarısı bostan meydan; ~35 m sütunda bronz atlı İustinianos; kırık dört kemerli Milion; harap Khalke kapısı; yazıtlı boş heykel kaideleri; hamam yıkıntısı.
- *İmza:* tek dev sütun + atlı; açık mermer, otlu derz.
- *Hazır:* P12 `iustinianos_sutunu` (heykel plastik okunuyor, EK 3'te). *Yeni:* Milion, Khalke, Zeuksippos, kaide dizisi, REVAK, HARABE.
- *Görünüş:* 24 kareye girer (25–100 m, tahmin); 7/11 uçuş ve iniş; "gorev" eserleri.

**A4 · Mangana / Akropolis bahçeleri (Sarayburnu)**
- *Yer:* çember (380, 420) r 160 (`geo.gd MAH_OZEL`); 8,1 ha; dünya (133, −147). Burun ucu CSV (336, 823), dünya (118, −288).
- *Bugün:* "seyrek/meyve", yoğunluk 0,4 → `_tur` "orta" yapıyor (`sokak.gd:911`): bahçe olacak yer orta sık ev; yama %80 "bahce". Kendi yapısı yok.
- *1453:* eski akropolis teraslarında zeytinlik ve servi; yıkık tapınak ve saray duvarı; iki denizi birden gören boş burun; dipte Mangana arsenalinin yıkıntısı; deniz surunda nöbetçi ateşi; önünde zincir.
- *İmza:* yeşil burun, koyu servi dizisi, beyaz kırık sütun; ev yok.
- *Hazır:* P9 zeytin, servi, defne, erguvan; P10 arazi, yamaç; P12 Kız Kulesi (karşıda, sürüyor). *Yeni:* HARABE, teras duvarı, Mangana manastırı/arsenali yıkıntısı, Hodegon şapeli, DENİZ SURU.
- *Görünüş:* 7/11 uçuş; denizden gelen her kare (17, 19: tahmin) ve 13'te silüet.

**A5 · Mangana** (adlar: "Mangana" liman 5,7 ha, "Mangana" sık 3,2 ha, "deniz suru dibi (Mangana)" 2,6 ha)
- *Yer:* liman (232, 757), sık (271, 652), sur dibi (479, 488); dünya (81…168, −265…−171).
- *Bugün:* "liman" türü: iki üç katlı ambar, han, halat ve kasa (`_sec` liman dalı; `ayrinti_sokak.gd:18`); Sarayburnu'nun ucunda böyle bir liman yok.
- *1453:* harap silah deposu, zincir başındaki Eugenios kulesi, kıyı nöbeti, zincir yakınında Kardinal İsidoros'un adamları (`ISTANBUL_1453.md:83`).
- *Yeni/gerekli:* tür "liman" → "harabe + sur dibi"; A4'ün takımı, DENİZ SURU, nöbet ocağı.
- *Görünüş:* 7/11 uçuş; deniz kareleri.

**A6 · Arkadianai, Ahırkapı, Hodegon** (kodda yalnız "deniz suru dibi (Arkadianai)" 5,7 ha)
- *Yer:* (397, −126), e 175…575, n −450…200; dünya (139, 44). Ahırkapı yapısı (109, −568), dünya (38, 199). Hodegon CSV (−42, −567): kodda **yok**.
- *Bugün:* sur dibi evleri (`_sec` "sur_dibi": kule tipi %35); `marmara_kiyi.gd:132` Ahırkapı (küçük kapı, çeşme); deniz suru dilimleri `marmara_sur.gd:82` (`sehir.gd:2642 _hatlar_v2`).
- *1453:* dik yamaçta dar basamaklı sokak, 12–15 m deniz suru, içine gömülü eski sütun gövdeleri, saray ahırı kapısı, körlerin şifa aradığı Hodegon kaynağı (genel bilgi), dalgakıran kayaları.
- *İmza:* basamaklı yokuş + surun üstünden deniz.
- *Yeni:* DENİZ SURU, basamaklı SOKAK, Hodegon ayazması, ahır kapısı. *Hazır:* P8 su, P9 incir, kapari.
- *Görünüş:* 7/11 uçuş ve iniş; denizden.

**A7 · Hipodrom**
- *Yer:* çember (−378, −289) r 150; 7,1 ha; yapı (−400, −300), dünya (−140, 105), ölçek 0,45 (≈ 200 × 58 dünya m).
- *Bugün:* `hipodrom.gd:21 catalog`, `:172` tribün, `:220` sfendon, `:251` carceres, `:286` spina, `:362` kathisma, `:398` hayvanlar. Kutu basamak.
- *1453:* taşı sökülmüş tribünler, ortada ot ve koyun; pembe granit Dikilitaş; üç yılan başı **yerinde** tunç Yılanlı Sütun; levhaları sökülmüş çıplak örme sütun; güneyde ayakta kemerler, serçe yuvası; top oynayan çocuk (tasarım).
- *İmza:* üç ayrı sütun çizgisi, uzun boş çayır.
- *Hazır:* P12 `dikili_tas`, `orme_dikili`, `yilanli_sutun` (7–7,5), `hipodrom_spina`, `hipodrom_otur*` (**2,5/2**, düzeltiliyor), `hipodrom_sfendon`; P9 ot, papatya. *Yeni:* kathisma, carceres kemerleri, sökülmüş taş yuvaları, çoban ve sürü yeri, P10 patika.
- *Görünüş:* 7/11 uçuş ve iniş; 24 ve 25 arkası (tahmin); 13 eski dünya (`world1453.gd:25` "hippodrome").

**A8 · Sfendone**
- *Yer:* (−619, −501), e −825…−400, n −675…−275; 11,9 ha, "sık" 0,92; dünya (−217, 175).
- *Bugün:* sıradan sık ev; Küçük Ayasofya bu adın içinde (`hipodrom_aug.gd:405`, (−487, −657), dünya (−170, 230)).
- *1453:* Hipodrom'un dev kavisli alt yapısı mahallenin duvarı; kemer gözlerine yerleşmiş ahır ve atölye; dik yamaç; sekizgen, dilimli kubbeli Sergios ve Bakkhos; aşağıda deniz.
- *İmza:* ev sırasının arkasında 15–20 m'lik tuğla kemerler.
- *Hazır:* P12 `hipodrom_sfendon`. *Yeni:* göz içi atölye modülü, Küçük Ayasofya, basamaklı SOKAK.
- *Görünüş:* 7/11 uçuş ve iniş.

**A9 · Büyük Saray harabeleri**
- *Yer:* çember (−120, −520) r 300; 21,6 ha; dünya (−45, 171). Yapı (−90, −400), dünya (−31, 140), ölçek 0,34; Nea (−30, −360). CSV (−235, −311), altı teras, ~16 ha, kıyıya 33 m iniş.
- *Bugün:* `hipodrom_saray.gd:73` saray, `:259` Nea; arada `_doku` harabe yamaları (`harabe_tonoz/kemer/sutun/sarmasik`), yoğunluk 0,05 → en az 0,12.
- *1453:* altı teras hâlinde inen çatısız salonlar, zindan olarak kullanılan tonozlar, mozaik döşeme kalıntısı, incir ve sarmaşık, taş taşıyan araba izi, Ceneviz ve Katalan nöbetçiler.
- *İmza:* tuğla tonoz ağızları teras teras; yeşil, evsiz.
- *Hazır:* P12 `buyuk_saray` (yeniden örüldü, puan bekliyor); P9 incir, sarmaşık, defne; P5 enkaz. *Yeni:* HARABE takımı (çevreyi doldurmak için), teras duvarı, mozaik parçası, zindan ağzı, Nea.
- *Görünüş:* 7/11 uçuş ve iniş ("gorev").

**A10 · Bukoleon** (özel alan `MAH_OZEL`'de var, **hiç üretilmiyor**: Büyük Saray çemberi önce geliyor, merkezi denizde)
- *Yer:* yapı (−437, −846) Marmara suruna çekiliyor; dünya ≈ (−153, 296). CSV (−370, −678). Alan merkezi (−90, −830) yapıdan 347 m uzakta.
- *Bugün:* `marmara_bukoleon.gd:25` (cephe, tünel kapı, aslanlar, iskele).
- *1453:* denize bakan üç büyük mermer pencere ve sütunlu balkon, harap; altında imparator rıhtımı, aslan heykelleri; mermer parçaları suda.
- *Hazır:* P12 `bukoleon`. *Yeni:* rıhtım ve dalgakıran (LİMAN), iki yanda DENİZ SURU.
- *Görünüş:* 7/11 uçuş; denizden 100–300 m.

**A11 · Hormisdas ve Sophianai (Iulianos) limanı**
- *Yer:* "Hormisdas" sık 1,6 ha (−627, −669), dünya (−219, 234); "deniz suru dibi (Hormisdas)" 3,8 ha (−579, −730). Liman kaydı (−420, −930) sura çekiliyor, dünya ≈ (−168, 274) (tahmin). CSV kapı (−655, −812).
- *Bugün:* `marmara_liman.gd:326 build_sophia` (kalıntı havuz); kayıkhane `marmara_kiyi.gd:291`.
- *1453:* yarı dolmuş yuvarlak havuz, çamurda batık kaburga, kırık mendirek, küçük deniz kapısı, birkaç balıkçı.
- *İmza:* sığ yeşil su ve batık tekne.
- *Hazır:* P8 su, P11 gemi (kaburgaya kaynak). *Yeni:* LİMAN, DENİZ SURU, kamış.
- *Görünüş:* 7/11 uçuş ve iniş.

**A12 · Chalkoprateia (bakırcılar)**
- *Yer:* (−527, 446), e −675…−375 (tahmin); 4,2 ha, sık 0,92; dünya (−184, −156). Ad merkezi (−300, 250) "Ayasofya çevresi"nin içinde kalıyor; adı taşıyan parça batıda küçük bir artık.
- *Bugün:* sıradan sık ev; Latin şeridine girebiliyor (`sokak.gd:949`).
- *1453:* bakırcı ocakları, asılı kazan ve kandil, isli dükkân ağzı, Meryem kilisesi (Chalkoprateia bazilikası) kalıntısı, Yerebatan'ın sokaktaki kuyu ağızları.
- *İmza:* parlak bakır, isli duvar, kıvılcım.
- *Yeni:* bakırcı dükkânı ve ocağı (ÇARŞI), kuyu ağzı, bazilika apsisi. *Hazır:* P4 dükkânlar (3), P12 `kilise_tek`.
- *Görünüş:* 7/11 uçuş ve iniş.

### B. Mese ve forumlar

**B1 · Mese çarşısı** (tek ad, 110,6 ha)
- *Yer:* hattın 70 m yakını; (−230, −30) → Konstantin → Tauri → çatal (−1900, 520) → kuzey kolu Harisios'a, güney kolu Altın Kapı'ya. Dünya x −1706…−61, z −901…612.
- *Bugün:* dilimler `forumlar.gd:172 _mese` (`sehir.gd:2642 _hatlar_v2`); yol 15 m (`sokak.gd:26`); `_sec` "carsi": %30 üç kat, %62 iki kat, %45 dükkân; kalabalık hedefi 46.
- *1453:* üç ayrı hâl. **Doğu** (Milion–Tauri): plak döşeme, kesik revak, sütun aralarına örülmüş dükkân, ekmekçi, kasap, aktar, sarraf. **Orta** (Tauri–Bous): revakın yalnız sütunları, aralarda bostan ve harabe. **Batı kolları:** surlara giden toprak yol, iki yanda taş duvar, bağ, tek tük han ve şapel.
- *İmza:* doğuda gölgeli revak ve tente; batıda iki taş duvar arası boş yol.
- *Hazır:* P5 döşeme, P4 dükkân 3 + fırın 1. *Yeni:* REVAK, ÇARŞI, SOKAK (iri plak, otlu kırık), BOSTAN duvarı; `geo.gd`'de üç kesim.
- *Görünüş:* 7/11 iniş ve yürüyüş; hub caddesi (6, 7, 24) aynı dilden; 31o'nun arkası.

**B2 · Konstantin Forumu**
- *Yer:* mahalle (−877, 43), e −1200…−600, n −400…450; 30,9 ha, sık 0,91. Yapı (−756, −11), dünya (−265, 4), ölçek 0,6.
- *Bugün:* `forumlar.gd:301 _konstantin`, `:360 _forum_dolgu`; çevresinde `FORUM_SET`.
- *1453:* oval meydan (~160 × 130 m), demir çemberli porfir sütun, tepede haç; iki katlı revakın yarısı; halkın son gün meleği beklediği yer; mumcu, duacı, kürkçü, sarraf.
- *İmza:* koyu kırmızı sütun, yuvarlak meydan.
- *Hazır:* P12 `konstantin_sutunu` (gündüz 8/8). *Yeni:* oval REVAK, anıtsal kapı takı, dua kümesi (kandil, ikona), döşeme halkası.
- *Görünüş:* 7/11 yan görev konması ("column"): 0 m; 13 eski dünya.

**B3 · Tauri (Theodosius Forumu)** + "Tauri manastırı", "Tauri harabeleri"
- *Yer:* mahalle (−1579, 286), e −2150…−1075, n −175…775; 58,6 ha, sık 0,81. Yapı (−1554, 211), dünya (−544, −74), ölçek 0,6. Anemodoulion (−1660, 300).
- *Bugün:* `forumlar.gd:398 _tauri`, `:824 _anemodoulion`.
- *1453:* gözyaşı/tavus gözü desenli dev sütunlu devrik zafer takı; içi merdivenli kabartmalı sütun; hayvan pazarı (tahmin; belgede "harap"); Bozdoğan'ın doğu ucu ve su terazisi; geniş boş meydan.
- *İmza:* desenli kırık sütunlar, arkada kemer.
- *Hazır:* P12 `theodosius_sutunu` (8/8), `zafer_taki` (8–8,5), `bozdogan_goz/uc`. *Yeni:* rüzgâr kulesi, HARABE, hayvan çiti, yalak; REVAK kırığı.
- *Görünüş:* 7/11 uçuş ve iniş ("gorev").

**B4 · Philadelphion ve Kapitolion** (kodda semt adı **yok**; Tauri ve Mese'nin içinde)
- *Yer:* (−1739, 545), dünya (−609, −191); (−1800, 470), dünya (−630, −165); Mese'nin çatalı.
- *Bugün:* `forumlar.gd:704`, `:770`; ölçek 0,5.
- *1453:* yol çatalı; sökülmüş porfir heykelin boş kaidesi (dört imparator 1204'ten beri Venedik'te; genel bilgi); dört ayaklı takın iki ayağı; yönü soran kervan, küçük han.
- *Hazır:* P12 `zafer_taki` parçaları (yakıştırma). *Yeni:* tetrapylon ayağı, kaide, han (EV), yol ayrımı küreği/haçlı taş.
- *Görünüş:* 7/11 uçuş ve iniş.

**B5 · Amastrianon** (semt adı **yok**; "Mese çarşısı")
- *Yer:* (−2370, 100), dünya (−830, −35); ~52 × 42 m.
- *Bugün:* `forumlar.gd:451`; ölçek 0,5.
- *1453:* at ve hayvan pazarı, idam yeri ünü; kırık heykel kaideleri, alçak kaplumbağa ve kuş heykelleri (kaynak: genel bilgi, tahmin); Lykos'a inen çamurlu alan.
- *İmza:* direklere bağlı atlar, samanlı çamur.
- *Yeni:* hayvan pazarı takımı (direk, yalak, çit, saman), kırık kaide dizisi, HARABE. *Hazır:* P5 araba, çuval; P10 çamur.
- *Görünüş:* 7/11 uçuş ve iniş.

**B6 · Aksaray (Bous)** + "Aksaray bostanı"
- *Yer:* mahalle (−2477, −85), e −3000…−2000, n −750…525; 67,7 ha, 0,68 → "orta"; bostan 4,1 ha (−2672, −590). Forum yapısı (−2705, −11), dünya (−947, 4). CSV (−2260, 156): yapı 475 m batıda.
- *Bugün:* `forumlar.gd:499 _bovis`; köprü `guneybati.gd:833` (−3150, −500).
- *1453:* Lykos'un çukurunda ıslak zemin, dere ve taş köprü, bostanlar; tunç öküz başı yok, kaidesi var; harap meydan, tabakhane (tasarım).
- *İmza:* dere, söğüt/kamış, ıslak kara toprak.
- *Hazır:* P9 dut, incir, otlar; P8 su; P10 toprak. *Yeni:* köprü ve dere yatağı (**Lykos suyu yeni dilde yok**), BOSTAN, deri sehpaları.
- *Görünüş:* 7/11 uçuş ve iniş.

**B7 · Xerolophos ve Arkadius Forumu** + "Xerolophos bağı", "deniz suru dibi (Xerolophos)"
- *Yer:* (−3547, −330), e −4475…−2750, n −775…175; 63,1 ha, 0,62; bağ 2,3 ha (−3521, −163); sur dibi 6,7 ha (−3146, −803). Sütun (−3419, −678), dünya (−1197, 237). CSV sütunu (−3100, −89): 670 m ayrı.
- *Bugün:* `forumlar.gd:550 _arkadius`; değirmen `guneybati.gd:796` (−3350, −650); çevresi orta sık ev.
- *1453:* yedinci tepenin çıplak sırtında tek başına ~50 m'lik sarmal kabartmalı sütun; çevresi bağ ve kuru taş duvar; tepeden iki deniz.
- *İmza:* boş bağ sırtında tek dev sütun; şehrin en kolay tanınan yeri olabilir.
- *Hazır:* P9 asma, badem; P12 `marcianus/theodosius` sütun üreteci (yöntem). *Yeni:* **Arkadius sütunu (P12'de yok)**, BOSTAN, bağ evi; evlerin çoğu kalkmalı.
- *Görünüş:* 7/11 uçuşunda uzaktan her yerden; "gorev" konması 0 m.

### C. Marmara yüzü

**C1 · Vlanga** + "Vlanga harabeleri", "Vlanga bostanı", "deniz suru dibi (Vlanga)"
- *Yer:* (−1628, −368), e −2075…−1175, n −625…−125; 35,2 ha, sık 0,80; harabe 1,5; bostan 0,3; sur dibi 6,4 ha (−1701, −633). Dünya (−570, 129). Myrelaion (−1890, −400), dünya (−662, 140). CSV Yahudi mahallesi (−2856, −1068): denizde, kodda yok.
- *Bugün:* sık ev; `forumlar.gd:620 _myrelaion` (0,55).
- *1453:* dericiler (genel bilgi), eski Yahudi mahallesi (`ISTANBUL_1453.md:136`: "eski Vlanga"); dere ağzına yakın ıslak bostan; yüksek tonoz üstünde tuğla kubbeli Myrelaion, altında sarnıç.
- *İmza:* gerilmiş deri sehpaları, boya teknesi, tuğla kubbe.
- *Yeni:* Myrelaion, deri/boya takımı, sarnıç ağzı, DENİZ SURU. *Hazır:* P12 `kilise_hac` (ölçü başka), P4 ev.
- *Görünüş:* 7/11 uçuş ve iniş.

**C2 · Langa bostanı (dolmuş Eleutherios/Theodosius limanı)**
- *Yer:* çember (−2250, −560) r 165; 7,7 ha; dünya (−788, 196). Kurulan yapı (−2540, −700): çemberin 322 m batısında, dışında. CSV (−2335, −434) ~400 × 200 m.
- *Bugün:* `marmara_liman.gd:186 build_langa`; alan "bostan".
- *1453:* deniz surunun **içinde** kalmış düz, kara topraklı liman çukuru; marul, lahana, salatalık tarhları, su dolabı, arklar; eski rıhtım taşları tarlanın kenarı; Şehzade Orhan'ın adamlarının (`ISTANBUL_1453.md:83`) bekçi ateşi.
- *İmza:* dümdüz yeşil dikdörtgen tarhlar, çevresinde rıhtım duvarı.
- *Hazır:* P9, P10. *Yeni:* BOSTAN (en büyük kullanım yeri), rıhtım kalıntısı, su dolabı, DENİZ SURU.
- *Görünüş:* 7/11 uçuş (tarh deseni uçuştan okunur), iniş.

**C3 · Kontoskalion (Kadırga)** + "Kontoskalion limanı", "Kontoskalion bostanı", "deniz suru dibi (Kontoskalion)"
- *Yer:* mahalle (−1027, −459), 9,7 ha, 0,88; liman alanı merkezi (−1200, −700) denizde olduğundan yalnız **0,6 ha**; havuz yapısı (−941, −650), dünya (−329, 228): alandan 264 m. Sur dibi 4,0 ha.
- *Bugün:* `marmara_liman.gd:16` (havuz, mendirek, tezgâh; "cukur"); Marmara donanma parçası `gemiler.gd:42`.
- *1453:* tek işleyen Marmara limanı: zincirli/parmaklıklı ağızdan girilen kapalı havuz (genel bilgi), kısmen dolu, küçük tekneler ve bir iki kadırga (belge: "kısmen dolu, küçük tekne"), kızakta iskelet, zift kazanı, kereste, kürekçi evleri.
- *İmza:* sur içinde su + direk ormanı + zift dumanı.
- *Hazır:* P11 `gemi`, `gemi_su`; P8 su; P5 duman, alev. *Yeni:* LİMAN (en çok burada), gemi iskeleti, kızak, liman kapısı, DENİZ SURU.
- *Görünüş:* 7/11 uçuş ve iniş.

**C4 · Psamathia (Samatya)** + "Psamathia bağı", "Psamathia manastırı", "deniz suru dibi (Psamathia)"
- *Yer:* (−4341, −477), e −4850…−3675, n −1125…150; 82,4 ha, 0,61; bağ 3,1 (−3970, −691); manastır 2,1 (−4734, −606); sur dibi 1,2 (−3931, −1126). Dünya (−1519, 167). Ad merkezi (−3800, −900).
- *Bugün:* orta sık ev; Andreas `guneybati.gd:355` (−3940, −570); balıkçı köyü `:650` kaydı (−3671, −1215) denizde, `_to_land` (`sehir.gd:1896`) ≈ (−3946, −1101)'e çekiyor; Peribleptos kaydı (−3050, −1250) da denizde ≈ (−3050, −839)'a, gerçek yerinden (CSV −3822, −979) ~785 m doğuya düşüyor; balıkçı `marmara_kiyi.gd:222`, ağ sehpası `:365`.
- *1453:* deniz surunun önünde kumsal, kamış ve ahşap balıkçı kulübesi, asılı ağ, kurutulan balık, çekilmiş kayık; yamaçta bağlar arasında büyük tuğla ve taş Peribleptos; küçük köy, geri kalanı bağ.
- *İmza:* ağ + kayık + bağ yamacı.
- *Hazır:* P9 asma, incir, nar; P11 tekne; P8 su. *Yeni:* balıkçı takımı (LİMAN), Peribleptos, Andreas, MANASTIR, BOSTAN, YOKSUL, DENİZ SURU; yoğunluk 0,60 → ~0,25.
- *Görünüş:* 7/11 uçuş ve iniş.

**C5 · Studios** + "Studios bağı", "Studios manastırı", "Studios harabeleri", "deniz suru dibi (Studios)"
- *Yer:* (−4636, −1132), e −4900…−4200, n −1700…−575; 32,0 ha, 0,61; bağ 3,2; manastır adası 1,4; sur dibi 6,3 (−4431, −1550). Yapı (−4368, −1345), dünya (−1529, 471): "Mese çarşısı" şeridinin içinde.
- *Bugün:* `guneybati.gd:162 _b_studios`; `:451` Diomedes (−4600, −1450); çevresi çarşı evi.
- *1453:* ahşap çatılı uzun 5. yüzyıl bazilikası, avlusu ve sarnıcı; hücre dizileri, yazıcı odası, manastır bahçesi, simandron; deniz surunda J. Contarini ve keşiş nöbeti (`:83`); Narlıkapı.
- *İmza:* yüksek avlu duvarı, uzun kiremit çatı, sıra sıra bahçe.
- *Hazır:* P12 `studios` (7,5–8). *Yeni:* MANASTIR (en büyük kullanım yeri), Diomedes, BOSTAN, DENİZ SURU; çarşı şeridini buradan kaldırmak.
- *Görünüş:* 7/11 uçuş ve iniş ("gorev").

**C6 · Altın Kapı ve Yedikule bostanları** (semt adı **yok**; "Mese çarşısı" + "sur dibi (Studios)")
- *Yer:* kapı (−4797, −1679), dünya (−1679, 588); bostanlar CSV (−4495, −1512), dünya (−1573, 529); e −4900…−4300, n −1750…−1300 (öneri).
- *Bugün:* `surlar.gd:1407 build_altin_kapi` (içerideki kale `guneybati.gd:710` atlanıyor, `YER2 skip`).
- *1453:* iki dev mermer kule, örülmüş üç kemer; 1391'de yıkılan kalenin duvar kalıntısı (Yedikule hisarı YOK); içeride geniş tarlalar, sur dibinde marul bostanı, eşekli bostancı, boş törensel yol.
- *İmza:* beyaz mermer kule + dümdüz tarla.
- *Hazır:* P12 `altin_kapi`; P2/P13 sur; P9, P10. *Yeni:* BOSTAN, kale yıkıntısı (HARABE), Mermer Kule (`marmara_kiyi.gd:18`) ve DENİZ SURU köşesi.
- *Görünüş:* 7/11 uçuş ve iniş; ova yüzünden sur bölümlerinin güney ufku.

**C7 · Deniz suru dibi ve Marmara suru (şerit)** (adlar: "deniz suru dibi (…)" Arkadianai 5,7 · Mangana 2,6 · Hormisdas 3,8 · Kontoskalion 4,0 · Vlanga 6,4 · Aksaray 3,4 · Xerolophos 6,7 · Psamathia 1,2 · Studios 6,3 ha)
- *Yer:* Sarayburnu (437, 843) → Mermer Kule (−4837, −1772); surun 70 m içi; dünya z −295…620.
- *Bugün:* `marmara_sur.gd:82 build_run`, `:234 _yeni_gorunus`, `:331 _gate`, `:388 _tower`; evler "sur_dibi" (gabyon ve gülle yığını **kara suruyla aynı**, `ayrinti_sokak.gd:24`).
- *1453:* 12–15 m, içine mermer sütun gövdeleri gömülmüş, deniz tuzu ve yosun lekeli, tek sıra; az asker; küçük kapılar, ağ kurutan aileler, kaya dalgakıran.
- *Yeni:* DENİZ SURU; sur dibi eşya listesi ikiye ayrılmalı (kara: gülle, harç, iskele; deniz: ağ, kayık, fıçı, seyrek nöbet).
- *Görünüş:* 7/11 uçuş ve iniş; 17, 19, 19o deniz kareleri (`sea_walls.gd`; hangi sur yüzü olduğu doğrulanmadı).

### D. Batı tepeleri, Lykos, sarnıçlar

**D1 · Kyparission** + "Kyparission bostanı", "Kyparission meyve bahçesi"
- *Yer:* (−3366, 391), e −4400…−2650, n −150…1025; **101,8 ha**, 0,60; meyve 1,8; bostan 1,8. Dünya (−1178, −137). Lips yapısı (−2957, 1013) Havariyun sınırında.
- *Bugün:* orta sık ev; kendi yapısı yok. Şehrin en büyük iki adsız ev denizinden biri.
- *1453:* ad "servilik": Lykos'a bakan servili manastır tepeleri, mezarlık, meyve bahçesi, aralarda 6–10 evlik köyler.
- *İmza:* koyu servi öbekleri + badem/erik çiçeği.
- *Hazır:* P9 servi, badem, erik, kiraz; P12 `kilise_tek/hac/yikik`. *Yeni:* MANASTIR, mezarlık takımı, BOSTAN, YOKSUL; yoğunluk ~0,2.
- *Görünüş:* 7/11 uçuş; saray hub'ının güney ufku.

**D2 · Deuteron** + "Deuteron bostanı", "Deuteron harabeleri", "sur dibi (Deuteron)"
- *Yer:* (−3813, 1038), e −4775…−3150, n 175…1975; **101,2 ha**, 0,60; harabe 1,1; bostan 0,2; sur dibi 6,6 (−4661, 787). Dünya (−1335, −363).
- *Bugün:* orta sık ev; kendi yapısı yok; saray hub'ı (dünya (−1240, −296)) bunun içinde.
- *1453:* Lykos'un kuzey yamacı: buğday tarlası, tuğla harabeler, asker ve mülteci ailelerin barınağı, sura taş ve su taşıyan yol.
- *İmza:* yeşil ekin + bez barınak + sur silueti.
- *Hazır:* P11 `cadir_barinak`; P9 otlar; P5 araba. *Yeni:* YOKSUL, ekin örtüsü (buğday), HARABE, BOSTAN duvarı.
- *Görünüş:* 6, 7, 13, 23, 24 saray hub'ının ardı (25–100 m; v2 yalnız 10h ve 12b'de açık, `baglama.gd:47`); 7/11 uçuş.

**D3 · Lykos vadisi ve şeridi** ("Lykos köy mahallesi" 34,2 · "Lykos bostanları" 40,1 · "Lykos harabeleri" 10,4 · "Lykos bağları" 8,1 · "Lykos mezarlığı" 6,2 · "Lykos manastırı" 4,7 ha)
- *Yer:* şerit Romanos (−4837, 889) – Pempton (−4199, 1823) ardında 150–250 dünya m; e −4875…−3500, n 300…2400; bostanlar dere boyunca (−2225, −225)'e iner. Dünya merkez (−1478, −424).
- *Bugün:* `geo.gd:425-540` (74 dünya m'lik hücreler: köy %30, bostan %27, bağ %15, harabe %14, manastır %7, mezarlık %7); `sokak.gd:2022 _serit_meydan`; `kiliseler_harap.gd`. Şehrin **1453'e en yakın** semti: öbür batı semtlerine örnek.
- *1453:* çukur, ıslak dere yatağı, menfezden giren su; surun hemen ardında bostan ve bağ; harap kilise; top sesine rağmen işleyen köylü; taş ve kütük taşıyanlar.
- *İmza:* dere + eğimli bağ + surun kırık dişleri ufukta.
- *Hazır:* P13/P2 sur, P9, P10, P12 `kilise_yikik`, P5 enkaz. *Yeni:* dere yatağı ve menfez, BOSTAN, YOKSUL, mezarlık, MANASTIR; harap kilise kurucusunun yeni dilde eşi.
- *Görünüş:* en yakından görülen semt: 0, 20, 21, 22, 26o, 28o, 31o, 32o, 36b, 37o, 41o, 42b, 43o sur içi (çoğu eski dünya `WallRear`); 10h, 12b v2 hub ardı; 8y.

**D4 · Sur dibi (kara)** ("sur dibi (Studios)" 12,8 · "(Kariye)" 11,6 · "(Psamathia)" 7,6 · "(Deuteron)" 6,6 ha)
- *Yer:* iç surun 110 m içi, güney ucu (−4930, −1076) … kuzey (−3650, 2400); dünya x ≈ −1760…−1280.
- *Bugün:* `_sec` "sur_dibi" (%40 iki kat, ilk ev %35 kule), yoğunluk 0,75; eşya gülle, gabyon, harç (`ayrinti_sokak.gd:24`).
- *1453:* duvara yaslı baraka ve asker barınağı, onarım iskelesi, harç teknesi, gülle parçaları, kazan ve ateş, kadınların taş taşıma sırası. Güneyde (Pege–Altın Kapı) sakin, bostanlı; ortada kaynayan.
- *İmza:* surun gölgesi + iskele + duman.
- *Hazır:* P2 iç yüz, kule; P5 enkaz, alev, duman; P11 barınak. *Yeni:* onarım iskelesi, sur dibi barakası (YOKSUL), kule kapısı önü; kesim başına yoğunluk.
- *Görünüş:* 21 gece (4,5/3,5: "bomboş karanlık"), 6 gündüz, 12b sur üstü, 10h, 23; 0 m.

**D5 · Mokios sarnıcı**
- *Yer:* çember (−3670, −70) r 120, 4,4 ha, dünya (−1285, 24). **Yapı (−3600, −450), dünya (−1260, 158): 386 m güneyde**; bostan alanı duvarsız, duvar evlerin arasında. CSV (−3806, 189), 170 × 147 m.
- *Bugün:* `guneybati.gd:485 _b_mokios`, ölçek 0,45, derinlik ≥ 5 m.
- *1453:* 10–15 m derin kare çukur; almaşık taş-tuğla duvar, sarkan incir ve kapari; dipte sebze tarhları, kuyu çıkrığı, meyve ağaçları; dibe inen merdiven; tepede Aziz Mokios Kilisesi yıkıntısı (genel bilgi).
- *İmza:* yere gömülü bahçe (üç sarnıcın ortak imzası); ayrımı: Mokios = **sebze + su dolabı**.
- *Hazır:* P9, P10. *Yeni:* SARNIÇ, BOSTAN; yeri birleştirmek.
- *Görünüş:* 7/11 uçuş ve iniş ("gorev").

**D6 · Aspar sarnıcı**
- *Yer:* çember (−2705, 1930) r 105, 3,2 ha; yapı (−2705, 1915), dünya (−947, −670). CSV (−2546, 1913), 152 × 152 × 10 m; yapı kaydı 152 × 97.
- *Bugün:* `kemer.gd:217 build_aspar` (0,45).
- *1453:* kare, duvarı sağlam; ayrım (tasarım) = **meyve bahçesi**: badem, erik, nar; içinde birkaç kulübe; tepeden Haliç.
- *Hazır/yeni:* D5 ile aynı takım.
- *Görünüş:* 7/11 uçuş ve iniş.

**D7 · Aetios sarnıcı**
- *Yer:* çember (−3335, 1880) r 125, 4,9 ha; yapı (−3420, 1880), dünya (−1197, −658). CSV (−3428, 2135), 244 × 85 × 15 m.
- *Bugün:* `kuzeybati_semt.gd:23` (0,45).
- *1453:* uzun ince dikdörtgen, en derin; ayrım (tasarım) = **otlak ve sazlık**: dipte su birikintisi, kamış, koyun; bir yanı çökük; Harisios yolunun kenarı.
- *Hazır/yeni:* D5 ile aynı takım + çökük dilim, kamış.
- *Görünüş:* 7/11 uçuş ve iniş; kuzeybatı hub kareleri değil.

**D8 · Ada adları** ("<semt> bostanı / bağı / meyve bahçesi / harabeleri / manastırı")
- *Yer:* 420 m'lik ızgarada rastgele elipsler (`geo.gd:539 _ada`), Mese'ye > 140 m; ≈ 30 ha. Üretilenler: Aksaray, Konstantin Forumu, Kyparission, Vlanga, Deuteron, Kontoskalion bostanı; Studios, Psamathia, Xerolophos bağı; Kyparission meyve bahçesi; Tauri, Vlanga, Studios, Deuteron harabeleri; Psamathia, Tauri, Studios manastırı.
- *Bugün:* yama payları `sokak.gd:1915` (`_alt`), manastır/mezarlık tek model (`mahalle_doku.gd:1244-1247`).
- *1453:* semtler arasındaki asıl doku budur; batıda ada değil, **zemin** olmalı.
- *Yeni:* BOSTAN, HARABE, MANASTIR; semtinin ağacını ve taşını taşır (profil).
- *Görünüş:* 7/11.

### E. Hub'lar (ByzCity)

**E1 · Romanos hub'ı (sur parçası)**
- *Yer:* `byz_city.gd SUR_RECT` (hub yereli x 18…38, z −48…22); v2 `SurHub.hub_v2()` (`sur_set_hub.gd:76`); kök dünya (−1660, −296), iç surun şehir yüzü (−1689, −312) (`docs/_kanit_lykos21` ölçümü); gerçek (−4743, 846).
- *Bugün:* `byz_city.gd:2016-2202` (`_build_walls`, `_yeni`, `_build_gate`), nöbet yeri `:302`; `sur_set_hub.gd`.
- *1453:* Giustiniani'nin karargâhı: kapı ardı meydanı, zırh onaran, su ve ok dağıtan, yaralı taşıyan; Ceneviz ve kartallı sancak.
- *Hazır:* P2, P3, P5, P11 sancak, eşya. *Yeni:* kapı içi meydan döşemesi, silah sehpası, yaralı köşesi, YOKSUL baraka.
- *Görünüş:* 6, 7, 10h (gece), 12b (akşam), 13, 23, 24; 0–20 m. Puan 5,5/5 (10h dış), 7,5/7 (12b sur üstü).

**E2 · Saray avlusu, kançılarya, meydan, cadde** (IC_RECT)
- *Yer:* hub'dan `SARAY_OFS (−400, 0, 130)`; v2 dünya (−1239,6, −295,7) = gerçek (−3542, 845), Deuteron içinde; 64 × 70 m.
- *Bugün:* `byz_city.gd:2203 _build_palace`, `:1909 _build_chancery`, `:885 _build_street`, `:762 _house`, `:1882 _build_life`, `:1528 _build_fill`; uzak eşi `:363 far_hub`, `sehir.gd:2468 _make_hub_saray`.
- *1453:* böyle bir saray yok (oyunun kurgusu); en yakın gerçek: kuşatmada imparatorun sur ardı karargâhı. Görüntü: Tekfur dilinde tuğla-mermer kemerli cephe, avluda ordu çadırı, kâtipler, dilekçe bekleyen halk.
- *Hazır:* P12 `tekfur` (≥ 8; cephe dili buradan), P4, P5; iç mekân F2'de. *Yeni:* küçük saray cephesi, sütunlu avlu, cadde tezgâhları (ÇARŞI).
- *Görünüş:* 6, 7, 10h, 13, 23, 24: en uzun yürünen Bizans yeri. `byz_huzur` kare payı 5,90 (4,5/4,5: "baklava desenli karton"), `byz_cadde` 2,52 (6,5/6,5), `byz_kancilarya` 1,49 (3/3). **Bu listenin birinci önceliği.**

### F. Sınır komşuları (öbür okuyucunun, burada yalnız sınır)
Havariyun 72,2 ha (−2665, 1098) · Havariyun nekropolü · Pantokrator 42,1 ha · Kariye 37,1 ha · Neorion, Venedik mahallesi, Amalfi/Pisa iskeleleri, Zeugma, Petra, Fener, Blakherna: `halic_kuzey.md`. Bölgemde olup o listeye de girebilenler: Aspar, Aetios, Chalkoprateia. Markianos sütunu (−2560, 900), Polyeuktos (−2285, 801), Lips (−2957, 1013) Havariyun'a bağlı.

---

## 3. Boşluklar ve çelişkiler

1. Semt adı hiçbir görsel karara girmiyor (§0).
2. Mese'nin batı kolları çarşı sıklığında; Studios, Diomedes, Altın Kapı bunun içinde.
3. Batı semtleri 0,60'a çakılı; 1453'ün köy + bostan manzarası yalnız Lykos şeridinde. Kapsadığı alan: Kyparission, Deuteron, Psamathia, Aksaray, Xerolophos, Studios ≈ 448 ha, yarımadanın %31'i.
4. Hiç üretilmeyen adlar: Bukoleon, Augustaion. Artık kalan adlar: Kontoskalion limanı 0,6 ha, Hormisdas 1,6 ha, Chalkoprateia 4,2 ha, Arkadianai (yalnız sur dibi).
5. Kodda adı olmayan semtler: Milion/Khalke, Philadelphion, Amastrianon, Arkadius Forumu, Myrelaion, Altın Kapı/Yedikule bostanları, Sophianai, Hodegon/Ahırkapı, Peribleptos, Yahudi mahallesi, Patrikhane.
6. Alan ile yapı ayrı yerde: Mokios 386 m, Langa 322 m, Bukoleon 347 m, Kontoskalion 264 m; Arkadius ile CSV 670 m, Bous ile CSV 475 m, Myrelaion ile CSV 431 m.
7. Denizde yazılıp kaydırılan yapılar: Peribleptos (≈ 785 m sapma), Psamathia köyü, balıkçı, ağ sehpası, kıyı kayaları (karaya çekiliyor), Sophia limanı, kayıkhane.
8. `FORUM_SET` tek; `kapitolion` ve `anemodoulion` FORUM_IDS'te yok.
9. Sur dibi eşya listesi kara ve deniz için aynı: Marmara'da da gülle ve gabyon.
10. Kimsenin üstünde olmayan yapılar: Arkadius sütunu, Myrelaion, Küçük Ayasofya, Milion, Khalke, Zeuksippos, Nea, Philadelphion, Kapitolion, Amastrianon, Bous, Anemodoulion, Peribleptos, Andreas, Diomedes, üç sarnıç, Kontoskalion, Sophia, Langa, Mermer Kule, Ahırkapı, Hodegon, değirmen, Lykos köprüsü. (P12 EK 3 yalnız Kız Kulesi, Üsküdar ve 8'in altında kalan kendi anıtlarını kapsıyor.)
11. Marmara suru yüzü ve kulesi şartnamede P2 satırı (`SARTNAME.md` §2.2), P2 tesliminde yok.
12. Lykos deresi yeni dilde yok: su, yatak, menfez, köprü.
13. v2 şehri varsayılan olarak yalnız 7, 11, 10h, 12b, 8y, 31o ve 6'nın hub'ında; 13, 23, 24 `--ist2-deneme` ister (`baglama.gd:41-47`). Sur içi bölümlerin çoğu eski dünyada (`World1453`, `WallRear`): semt işi v2'ye yazılırsa oralarda **görünmez**.
14. EV: 292'den 10 sağlam ev var. Semt imzasının duvar ve çatı ayağı P4'e bağlı; beklemeden başlanabilecek işler: BOSTAN, SARNIÇ, HARABE, REVAK, LİMAN, MANASTIR, AVLU.

## 4. Öncelik önerisi (bu bölge)
1. **E2, E1, D4, D3**: en uzun yürünen, en düşük puanlı.
2. **A1–A3**: 24'te yürünür, 7/11'de iniş; Ayasofya kabuğu hazır.
3. **Ortak takımlar**: BOSTAN + HARABE + SARNIÇ + MANASTIR (batının tamamı), REVAK + ÇARŞI (Mese ve forumlar), LİMAN + DENİZ SURU (Marmara yüzü).
4. **Profil tablosu + yoğunluk ve Mese kesimleri** (`geo.gd`, tek ekip): yeni parça beklemeden semtleri ayırır; uçuşta en büyük fark buradan gelir.
5. **Tekil anıtlar**: Arkadius sütunu (silüet), Küçük Ayasofya, Myrelaion, Peribleptos, Milion, Khalke.

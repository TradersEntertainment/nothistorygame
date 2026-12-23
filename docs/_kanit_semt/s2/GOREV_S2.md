# SEMT · paket S2 — HALİÇ'İN İKİ YAKASI: zincirden Blakhernai'ye, Galata sırtından Eyüp'e (23 Aralık)

Oyun: "Gerçek Tarih Bu Değil" (1453 İstanbul, nisan sonu, Godot 4.4.1, `gl_compatibility`, birinci şahıs; oyuncu yürüyor, 7 ve 11'de şehrin üstünden uçuyor). Sahibinin isteği tek cümle: **her semt yapılacak.** Haliç on üç bölümden görünür ve bugün en zayıf yerdir: suru içi bomboş kahverengi arsa (130 m içinde Amalfi 2, Neorion 5, Venedik 12 ev; Vlanga'da 113), karşı kıyı penceresiz kutu (Hasköy, Eyüp 1,5). Sen Haliç'in güney yakasının bütün semtlerini, dördüncü ve beşinci tepeyi ve kuzey yakayı kuruyorsun. Buradaki işin özelliği: **burun buruna bakılan yerlerin hepsi ESKİ dünyada** (39o, 38o, 30, 17, 19, 29, 18, 2, 17o). Yalnız yeni şehri güzelleştirmek bu bölümlerde hiçbir şey değiştirmez.

**İki kol, ayrı dosyalar.** Kol A = eski dünyada oynanan yerler, Galata ve kuzey yaka (1.–5. öbek; `profil_s2a.gd`, `yer_s2a.gd`, sahip olduğun `scripts/level/*` ve `horn_world.gd`). Kol B = yeni şehrin suru içi kıyısı ve tepeleri (6.–10. öbek; `profil_s2b.gd`, `yer_s2b.gd`; `scripts/level/*`'a dokunmaz). Kollar aynı dosyaya yazmaz. Tek oturumda önce A'nın 1.–3. öbeği, sonra iki kol yan yana (ayrı yardımcı ajanlar). Ana oturum yer açılınca Kol B'yi ikinci bir oturuma verebilir; `durum.md`'yi iki kol için ayrı başlıkla tut ki devredilebilsin.

- Depo: oyun deposu. Dal `wip/semt-halic`, dalın temeli `wip/ist3d-oyun`; S1 `kanca-1a`'yı gönderince o kayıt dala alınır, 1b maddeleri geldikçe eklenir. Parça kaynağı `mstrbought` (salt oku): `wip/ist3d-p4, -p5, -p9, -p10, -p11, -p12, -p14, -p15, -p16, -p17`.
- Kanıt klasörün: `docs/_kanit_semt/s2/`.

## Girdi (ana oturum dala koyar: `docs/_kanit_semt/s2/girdi/`)
`merkez_guney.md`, `halic_kuzey.md`, `dis_kiyilar.md`, `kit.md`, `yol.md`, `kare.md` (altı okuyucu raporu: yer, kod satırı, 1453 kimliği, hazır parça) · `kare/` (56 yerin bugünkü göz ve tepe kareleri) · `arac/` (`semt_kare.gd`, `.tscn`, `kos.sh`, `liste*.txt`, `mont.py`) · `hk_ara/*.py` (yer hesapları) · `dis_kiyilar_harita.jpg` · `capa/c1…c5.jpg` · `ortak/` (aşağıdaki dosyalar) · bu görev yazısı. Biri yoksa `durum.md`'ye yaz, elindekiyle başla.
Raporlardaki yollar (`/root/is/…`) ana makinenindir; sende karşılığı `girdi/` altındadır. Kod satırları d37de785a kaydındandır; dalında kaymış olabilir, işlev adıyla ara.
`girdi/ortak/` boşsa `mstrbought` deposundan `git show origin/<dal>:<yol>` ile alınır (yerler 23 Aralık 16:00 UTC'de bakıldı):

| Dosya | Dal : yol |
|---|---|
| `KARAR_9_ATILIM.md`, `KARAR_10.md` (puanı nasıl okuyoruz) | `wip/ist3d-p12` : `devir/ist3d/p12/` |
| `KARAR_7_GUNES.md`, `KARAR_8_TAS_BASVURU.md`, `GOREV_P12.md` | `wip/ist3d-p12` : `devir/ist3d/` |
| `havada.py`, `kor_set.py`, `ELESTIRI_SORUSU.md`, `KILAVUZ.md` | `wip/ist3d-p12` : `devir/ist3d/p12/arac/` |
| `kapi2.py` | `wip/ist3d-p1` : `devir/ist3d/p1/arac/` |
| kilitli `gun.json` | `wip/ist3d-p5` : `devir/ist3d/p5/cikti/` |
| `GOZ_P14_1.md` | `wip/ist3d-p14` : `devir/ist3d/p14/` |
| `ev_uret.py` | `wip/ist3d-p4` : `devir/ist3d/p4/arac/` |
| `ist_yaz.py`, `ist_oku.gd`, `ev_plan_292.json` | her dalda : `devir/ist3d/ortak/` |

## Ortak kanca: `kanca-1` sözleşmesi (üç semt ekibinde aynı)
Yazan: yalnız S1. Klasör `scripts/world/ist/semt/`. İki parça gelir: **1a** = bu bölümdeki dosyalar, bütün imzalar tam, bayraklar kapalı, veri boş; `ortak_al`, önbellek imzası ve çarpışma sınaması da 1a'dadır. **1b** = oyunun eski dosyalarındaki okuma noktaları, madde madde. **S2 ve S3 1a gelince yer dizmeye başlar, 1b'yi beklemez.** 1a'dan sonra eski ad ve imza bozulmaz; yalnız yeni alan eklenir ve `docs/_kanit_semt/s1/kanca.md`'ye yazılır.

| Dosya | İçerik | Yazan |
|---|---|---|
| `semt_bayrak.gd` | `acik(semt: String) -> bool`, `arsa_acik() -> bool`, `yer_acik() -> bool`, `imza() -> Array` (açık semtler sıralı, iki yerleşim bayrağı, kit sürümü, bütün `profil_*` ve `yer_*` dosyalarının `res://` yolu; hepsi kapalıyken **boş dizi**). Komut satırı: `--semt=ad,ad` · `--semt=hepsi` · `--semt=0`; `--semt-arsa=1`; `--semt-yer=1`. Varsayılanların HEPSİ kapalı | S1 |
| `semt_profil.gd` | `al(ad: String, tur := "") -> Dictionary`; satır yoksa `{}` döner ve bugünkü görünüş kalır. `"X bostanı"`, `"sur dibi (X)"`, `"deniz suru dibi (X)"` gibi türemiş adları X'in satırına çözer; çözemediği adı bir kez `SEMT ADSIZ <ad>` diye yazar | S1 |
| `profil_s1.gd`, `profil_s2a.gd`, `profil_s2b.gd`, `profil_s3.gd` | `const P := {"<semt adı>": {…}}` | her kol kendisininkini |
| `semt_kit.gd` | `ag(ad: String, k: int) -> Mesh` (ist3d ailesi, `.res`) · `dugum(ad: String, k: int) -> Node3D` (P12, P14 ve P17'nin çok yüzeyli parçası) · `ek(ad: String) -> Dictionary` (alev ve ışık yeri, bayrak yeri, su düzeyi, konma ve çarpışma kutusu: `parcalar.json`'dan) · `var_mi(ad) -> bool`. Parça `assets/ist3d/ortak/<paket>/` altından yüklenir. Eksikte `push_error("SEMT EKSIK <semt>/<parça>")` ve o semtin TAMAMI eski hâliyle kalır | S1 |
| `semt_kur.gd` | v2'de yer kayıtlarını dizer (MultiMesh, 48 m hücre); `gizle(id: String)` tekil eserin eski çizimini `layers = 0` ile kapatır, çarpışması kalır | S1 |
| `yer_s1.gd`, `yer_s2a.gd`, `yer_s2b.gd`, `yer_s3.gd` | `const YER := [{…}]` | her kol kendisininkini |
| `semt_eski.gd` | aynı kayıtları eski dünyaya dizer (kuralı aşağıda); eski çizimi `layers = 0` ile kapatır. `visible = false` YASAK: yürüyüş çarpışması kapanır | S1 |
| `ozel_<ad>.gd` | semte özel küçük kurucu, `static func kur(ebeveyn: Node3D, bolum: String) -> void`; `semt_kur` adıyla bulup çağırır | her kol kendisininkini |
| `tests/_ist/semt_carp.gd`, `.tscn` | v2 şehrinin BÜTÜN çarpışması: hücre hücre açar, evleri, eserleri, avlu ve eşyayı satıra döker, sıralar, karmasını alır. `SEMTCARP OZET carp=… karma=…`, semt başına bir satır; `--once=<dosya>` ile fark: `eklenen= silinen= degisen=` | S1 |

**Profil alanları** (hepsi isteğe bağlı): `duvar` {tas_tugla, badana, siva, ahsap, moloz} ağırlık · `ton` renkler · `cati_ton` · `zemin` {plak, kirik_plak, doseme, toprak, camur, basamak} ağırlık · `agac` adlar · `esya` {ad: ağırlık} · `meydan` küme adları · `kilise` {hac, tek, yikik, sapel} · `kir` 0–1 · `is` 0–1 · `kandil` 0–1 (gece yanan pencere payı) · `kisi` {tip: ağırlık} · yalnız `--semt-yer` ile okunan: `yogunluk`, `kat`, `tip`, `yama`.
**Yer kaydı:** `{"id", "semt", "e", "n", "donus_y" (derece, v2'ye göre), "parca", "k" (en yakın kademe), "bolum": [] (boş = v2'de hep), "eski": true|false, "bolge": "" , "yerel": [x, y, z, donus], "carp": "yok"|"ekle", "tarih": "" | "donanma" | "kizak"}`. Yer bir kez gerçek (e, n) metreyle yazılır: v2'de `x = e·0,35`, `z = −n·0,35`.
- `carp: "yok"` yalnız iki hâlde: parça eski bir katının tam üstüne oturuyor (yüz farkı ölçü sınırında) ya da oyuncunun içinden geçemeyeceği yerde. İçinden yürünüp geçilen kazan, tezgâh, duvar olmaz: öyle parça `"ekle"` yazılır ve `--semt-arsa` arkasına girer.

**Eski dünya kaydırma değildir (ölçüldü).** `CityGeo.real_to_world` bir bükmedir: doğu yönü yere göre −67°…−127° döner, ölçek gerçeğin 0,15–0,62'si olur (v2'de her yerde 0,35). v2 dönüşü eski dünyada yanlış yöne bakar; 1:1 iki komşu parça iç içe geçer; kıyıdakiler suya düşer: Petrion (−2340, 2170) → (−787, −721), Zeugma → (−846, −991), Venedik → (−720, −1268), oysa kıyı `x = −700` (`world1453.gd:17`). Onun için:
- **Yürünen ya da burun buruna bakılan yer** `bolge` + `yerel` ile yazılır: `World1453.region(bolge)` içindeki yerel nokta ve dönüş. `region()` bilmediği adda sessizce birim dönüşüm döndürür: `semt_eski` önce `World1453.REGIONS.has(bolge)` sorar, yoksa hata yazar.
- `real_to_world` yalnız **uzaktan görünen tek yapı** içindir. Dönüş aynı yerdeki türevden bulunur: parçanın ön yönü (e, n) düzleminde 5 m ileri taşınır, iki nokta çevrilir, aradaki açı alınır. Parça ölçeklenmez, aynalanmaz.
- `semt_eski` her kayıtta sınar ve bağırır: `SEMTESKI SU <id>` (su üstünde) · `SEMTESKI IC <id> <öbürü>` (başka kayda ya da duran yapıya 1 m'den çok giriyor). Sayılar 0 olmadan o bölge açılmaz.

### Görünüş, arsa ve yerleşim ÜÇ ayrı bayraktır
- **`--semt` yalnız GÖRÜNÜŞTÜR.** Ev yeri, ayak izi, kat, çatı biçimi, çıkma, kapı, merdiven, rastgele sıra (RNG çağrı sırası) aynı kalır. Duvar biçimi seçimi yalnız malzemeye işler: `evler.gd:233`'teki `bicim` çıkmayı ve çarpışmayı da belirlediği için ona DOKUNULMAZ, ayrı bir görünüş alanı kullanılır.
- **`--semt-arsa` bugün BOŞ duran yere yeni yapı koyar** (Haliç suru içindeki kahverengi arsa, köylerin yeni evi, meydana kuyu). Var olan hiçbir katı şekle dokunmaz. Açılma şartı: `SEMTCARP … silinen=0 degisen=0`, `flight_check` ve 7 ile 11'in otomatik koşusu temiz, konma ve kalkış noktalarının 6 m çevresi boş. Şartı tutarsa oyunda açılması önerilir.
- **`--semt-yer` var olan YERLEŞİMİ oynatır ya da seyreltir:** yoğunluk, Mese'nin üç kesimi, köy, liman ve alan yerleri. Ana oturum onaylayana dek kapalı kalır. Var olan katı şekil sessizce silinmez: her fark `SEMTCARP eklenen=N silinen=N degisen=N` satırıyla ve nedeniyle yazılır.
- Kabul kareleri `--semt` ve `--semt-arsa` açıkken çekilir: oyuna girecek hâl odur. `--semt-yer` ile bir ek kare çekilir, puanı ayrı yazılır.

## Dosya sahipliği (çakışma olmasın)
| Dosyalar | Tek yazar |
|---|---|
| `geo.gd, sehir.gd, sokak.gd, evler.gd, ev_model.gd, mahalle_doku.gd, ayrinti_sokak.gd, hayat_veri.gd, hayat_yakin.gd, dunya.gd, baglama.gd` (`scripts/world/ist/`), `scripts/world/{world1453,city_houses,landmarks1453}.gd`, `scripts/level/{byz_city,city_panorama}.gd`, `scripts/world/ist/semt/` ortak dosyaları, `assets/ist3d/ortak/**`, `tools/ist3d/ortak_al.*`, `tests/_ist/semt_carp.*` | **S1** |
| `scripts/level/{petrion,blachernae,sea_walls,horn,slipway}.gd`, `scripts/level/galata.gd` yalnız `_build_far_shore` (620–668) ve `_fatih_point` (698–726), `scripts/world/horn_world.gd` | **S2** |
| `scripts/level/{bogaz,thrace_road}.gd`, `scripts/chapter19.gd` yalnız deniz ufku (`:421` çevresi) | **S3** |
| `ist3d*.gd`, `tools/ist3d/` (ortak_al dışında), `scripts/level/{fallen_city,zemin}.gd`, `scripts/world/ist/sur_set_sahne.gd`, kara suru (`surlar*.gd`, `sur_*.gd`), ana menü ve arenanın eski suru (`title_backdrop.gd`, `LandWalls`) | **P6** (salt oku) |
| `halic3d.gd` ve 18b'nin bütünü | **Haliç ekibi** (salt oku) |
| ordugâh dosyaları (`ordugah*.gd`), çadır, batarya, asker, sur önü | **F1** (beklemede; salt oku) |

**Tabloda olmayan dosyaya kimse yazmaz** (`forumlar, kemer*, hipodrom*, halic*, kuzeybati*, marmara*, guneybati*, galata*, kiliseler*, gemiler*, sehir_eser, ayrinti_api, ayrinti_set, bitki_yama, chapter31o, sea_battle` ve gerisi). Oradaki değişiklik `ozel_<ad>.gd` + eski çizimi gizlemeyle yapılır.
Başkasının dosyasında değişiklik gerekiyorsa kendi dalında `docs/_kanit_semt/s2/istek.md`'ye yaz: dosya:satır, istenen fark, neden. S1 öbür iki dalın `istek.md`'sini her teslimden önce okur ve uygular. P6'dan istenen aynı dosyada `P6:` başlığı altına yazılır; ana oturum iletir. Beklerken işine devam et.
**`assets/ist3d/ortak/**` ve `surum.json`'ı yalnız S1 gönderir.** S2 ve S3 `ortak_al`'ı kendi ağacında çalıştırabilir, çıktısını kayda almaz (`.git/info/exclude`): iki dalda aynı ikili dosya birleşmeyi kilitler. Bir parça bekliyorsan `istek.md`'ye adını yaz.
**Birleşme sırası** (ana oturum yapar): `wip/birlesik44` → `wip/halic39` → `wip/ist3d-oyun` → S1 → S2 → S3. `byz_city, city_houses, slipway, thrace_road, chapter19, sur_set_sahne` bu üç daldan en az birinde de değişiyor (okuyucu raporu): böyle dosyaya tek kanca satırı konur, kod yeni dosyadadır.

## Beklerken ve sonra
**Beklemeden başla** (1a gelene dek): iki kolun profil ve yer verisi, kamera yerleri, semt başına bugünkü 3 kare, her eski dünya bölgesinin düğüm listesi, hazır parçalar (P5 döşeme, P9 ağaç, P11 kayık-fıçı-köprü, P12 anıt, P14 rıhtım) ile dizim denemesi. **Yer tutucu kutu konmaz**: parçası gelmeyen yer eski hâliyle kalır.

## Kimlik (ayırt edilme sınavında eleştirmene verilen tablo)
Beş işaret: **siluet · duvar ve çatı · zemin · meslek ve insan · bitki.**

| Semt | Kimlik |
|---|---|
| Blakhernai (saray, Meryem harabesi, Anemas; Brakhionion, İsaakios Angelos kulesi, Gyrolimne posternası, Blakhernai Kapısı) | sura yaslı bakımsız büyük saray, yüksek tek sıra sur ve iri burçlar; birinin yüzünde sıra sıra devşirme sütun gövdesi · taş-tuğla şerit, bir kanadı çökük · taş döşeli teras · Venedikli arbaletçi, kırmızı-altın aslan ve kartal sancak · servi |
| Ayvansaray iskelesi | kara suruyla deniz surunun birleştiği yosunlu köşe kulesi · sur taşı · çamur düzlüğü, alçak taş rıhtım · saray kayığı, dalyan kazığı · sazlık |
| Kaligaria (Eğrikapı içi) | sokağın ucunda Tekfur'un üç katlı desenli cephesi, yanda sura gömülü küçük kapı · moloz ve ahşap · dik basamak, lağım ağzı ve toprak yığını · ayakkabıcı: ip ip çizme, gergide deri · bitki yok |
| Khora (Kariye) ve Kharisios Kapısı'nın iç meydanı | altı küçük kubbeli kilise; tepede iki kuleli kapı ve önünde eğri küçük meydan · moloz, tek kat, seyrek · toprak, bostan · ikon alayı, siyah cüppeli keşiş, mülteci bezliği; kapıda nöbet ve gülle arabası · badem çiçeği |
| Aetios sarnıcı | uzun, çok derin gömülü dikdörtgen · beş sıra tuğla beş sıra taş, bir yanı çökük · dipte su birikintisi ve otlak · koyun, inen rampa · kamış, sarkan incir |
| Petra | çıplak kaya set, uzun manastır duvarı · taş · oyma basamak · hastane, keşiş · setlerde bağ ve badem |
| Pammakaristos | setin ucunda iki ayrı kubbe kümesi · beyaz badana hücre sırası ve süslü tuğla · düzgün taş avlu · rahibe, arı kovanı, yedek askerin atları · asma, erik |
| Balat (Kynegos) | üç kemerli büyük deniz kapısı · badanalı tek kat · çamur, sura dek gelen su · balıkçı: damda ağ, tuzlu balık fıçısı · bitki yok |
| Phanarion (Fener) | suya giren kulenin tepesinde ateş sepeti · birbirine değen ahşap çıkmalar · dar basamaklı sokak · kayıkçı, ağ onaran · sarmaşık |
| Petrion | iç duvarla çevrili hisar mahallesi, düz dar cadde · bitişik sağlam taş-tuğla evler, mavi kapı ve oyma balık, ikon nişi · düz taş cadde, ortada kuyu · kapalı pencere, bez perde, kimse yok · asmalı avlu |
| Ayakapı (Ag. Theodosia) | surun ardında kör yüksek bodrumlu kale gibi kilise · sıvalı ev · kapıdan kiliseye tek düz yokuş · şifa bekleyenler, mum satıcısı · gül dalı, çınar |
| Aspar sarnıcı | kare gömülü çukur, duvarı sağlam · çevrede harap konak duvarı · ortada tek patika · bahçıvan, koyun sürüsü · çiçekli meyve ağaçları |
| Platea (Cibali) | geniş düz kıyı, taşla örülmüş kapı · kıyıya paralel ahşap ev · düz toprak · fıçıcı: çember ve yarım fıçı, Venedikli nöbetçi kulübesi · dut |
| Zeugma (Unkapanı) | içeri bükülen küçük koy, kıyıda tomruk salı · ahşap ev, taş ambar · çamur ve saman · bıçkıcı, kantarcı, katır ve öküz ahırı · bitki yok |
| Zeyrek (Pantokrator, Pantepoptes) | teras üstünde yan yana üç kilise, kurşun kubbe dizisi · koyu kırmızı girintili tuğla, kemerli dev istinat duvarı · basamaklı yokuş · keşiş, hastane, kapıya çakılı bildiri önünde kalabalık · çınar |
| Havariyun ve nekropolü | haç planlı beş kubbeli dev kilise, yuvarlak mozole · evlere devşirilmiş oymalı mermer · kırık geniş döşeme, açıkta porfir lahitler · yedek asker, mezar bekçisi · servi grubu |
| Vefa ve Bozdoğan eteği | mahallenin üstünden geçen iki katlı su kemeri · kemer gözüne yaslanmış nemli moloz ev · yosunlu taş, yalak · çamaşırcı, kitap ve mum satan · incir, sarmaşık |
| Mese kuzey kolu | iki yanında bostan duvarı olan geniş boş tören yolu, devrik sütun · harap revak, kapalı dükkân · ortası taş, kenarı toprak, tekerlek izi · gülle ve ekmek taşıyan araba · tek tük servi |
| Vigla (Drungaris) | kapı üstünde fenerli karakol · isli taş depo · kömür karası zemin · odun istifi, hamal · bitki yok |
| Venedik mahallesi | alçak iç duvar, kapıda kanatlı aslan levhası, kırmızı-altın bayrak · dar kesme taş cephe, ikiz sivri kemerli pencere · düzgün taş, avlulu depo · silahlı tüccar, balya ve sandık · avluda tek çınar |
| Perama | surla su arasında dar kalabalık rıhtım, kayık kuyruğu · taş ambar · ıslak taş, akan oluk · balık tezgâhı, sarraf terazisi, martı · bitki yok |
| Amalfi | beyaz leke: badanalı düz damlı birkaç ev, küçük kiremitli şapel · dıştan merdiven · taş avlu, boş arsada moloz · küp dizisi, kiracı Rum esnaf · incir |
| Pisa | iki renk taş bantlı küçük kilise, kule-ev · taş · taş · yün balyası, boya küpü, zambaklı bayrak · servi |
| Neorion (Horaia) | kemerli gemi evlerinden ayakta kalan iki üç göz · harap mermer rıhtım, yarı gömülü · kum ve sığ yeşil su · kalafatçı: zift kazanı, gemi kaburgası, hurda çapa · kamış |
| Terk Ceneviz iskelesi | çatısız taş ambar, içinde büyümüş ağaç, suda çürük kazık sırası · kırık haçlı arma · moloz · bez barınakta mülteci aile · incir, sarmaşık |
| Prosphorion ve Eugenios (zincirin güney ucu) | suya giren tek iri kule, demir zincir ve yüzer tomruk dizisi, ardında dizili karakalar · iri sur taşı, çıkrık evi · otlu eski liman çukuru · zincir nöbetçisi, Kardinal'in askerleri · yaban zeytini |
| Kastellion (zincirin kuzey ucu) | suyun kıyısında alçak, geniş, köşeli hisar, dibinden suya giren zincir · açık gri düzgün kesme taş, Ceneviz haçı arması · taş rıhtım, halat babası · tarafsız Ceneviz nöbetçisi, seyreden tüccar · bitki yok |
| Galata · kule çevresi | yokuşun tepesinde yuvarlak dev taş kule, dibinde küçük meydan · dar yüksek İtalyan evi, sivri kemer · dik taş merdiven · bekçi, sucu · asma, tek servi |
| Galata · çarşı ve loca | kemerli açık loca ve kare çan kulesi · bakımlı taş cephe, renkli tente · düzgün taş meydan, ortada haç sütunu · noter, balıkçı, şarapçı tezgâhı · çınar |
| Galata · iskele ve vinç | ayaklı ahşap vinç, yan yana karaka bordaları · kapıları denize açılan taş ambar · ıslak taş rıhtım, halat, balya · hamal, kaptan, gümrükçü · bitki yok |
| Galata · Pera yamacı | surun üst kapısından inen dimdik basamaklı sokak, altta Haliç · bitişik ev, dış merdiven, küçük bahçe duvarı · merdiven sokak, orta oluk · çamaşır asan, keşiş · incir, dut |
| Galata · sur dibi ve hendek | dişli düz sur, kare kuleler, önünde kuru hendek ve kalas köprü · gri taş, haçlı arma levhası · hendekte ot, dışında mezarlık · tek nöbetçi, keçi · bağ, kapari |
| Pera bağları ve tarlaları | taraçalı bağ yamacı, taş bağ kulesi, üstünde açık tarla · kuru taş duvar · sürülmüş kızıl toprak · bağcı, çoban · asma, badem |
| Kasımpaşa ve Pınarlar Vadisi | kuru karada direkli kadırga ormanı · krem keçe çadır, taze kereste · çamur, yağ lekesi, talaş · gemi ustası, öküzcü, topçu · dere boyu söğüt, kesik kütük |
| Kızak yolu (başı Tophane kıyısında) ve Zağanos yamacı | koruyu yaran yağlı tomruk yolu, tepede bir kadırga; aşağıda Boğaz kumsalı · yontulmuş kalas · çiğnenmiş toprak, kabuk · öküz koşumu, ırgat, davulcu · iki yanda meşe koru, kütükler |
| Hasköy (Pikridion) | suya uzanan fıçı köprüsünün başı, fıçı dağları · alçak kerpiç-taş ev, küçük tek nefli kilise · balçık kıyı · fıçıcı, halatçı, balıkçı · dut, kamış |
| Eyüp (Kosmidion) | tepede yıkık surlu manastır, çökmüş kubbe · tuğla-taş yıkıntı, birkaç bağ evi · otlu eski mezarlık, pınar ayağı · dervişler (31o), yoksa kimse · yarık yaşlı çınar, servi |
| Haliç ucu (Kydaris–Barbyses) | iki kıvrımlı derenin birleştiği düz sazlık · tek su değirmeni, kırık köprü ayağı · balçık, ıslak çayır · at ve koyun otlatan çoban · kamış, söğüt, kavak |

## Yer ve iş (eleştirmene verilmez; ayrıntı `halic_kuzey.md` §2–§5, `dis_kiyilar.md` §1.2–1.7)
Eski dünya sütunu `bolge` + `yerel` ile yazılır (sözleşme, "Eski dünya kaydırma değildir"); v2 yerleri gerçek (e, n)'dir.

| Sıra | Kol | Öbek | Bölümler | Yer ve bugün kuran | Alınacak parça |
|---|---|---|---|---|---|
| 1 | A | **Petrion caddesi** (oynanan) | 39o 1–3 m gece; 38o şafak | eski dünya bölge "petrion", yerel cadde −z boyunca (`petrion.gd:42–275`); v2 (−2340, 2170) | P4 sağlam ev, P15 #2, 6, 12; P17-A kilise. HOUSE_L 8, HALF 4,5, ROOM_Y 3 aynen: kapı, dam ve cumba tırmanılıyor |
| 2 | A | **Zincirin iki ucu ve rıhtım**: Prosphorion–Eugenios, **Kastellion**, Neorion, terk iskele, Bonus kapısı | 4b 17 19 19o 29 29o, 1–10 m gece; Kastellion 10g, 13, 27'den | `sea_walls.gd:14–60`, `horn_world.gd:657–790`, `halic_zincir.gd` (uzak uçta yalnız bir baba var, :148); v2 (−220, 700), (−520, 790), (−353, 760), Kastellion (−504, 1434); eski dünya `chain_s` (−700, −1500), `chain_n` (−930, −1480), bölge "horn_chain" | P16 #5, 6, 14 (karaka); P17-A iki kule ve zincir; P14 tersane |
| 3 | A | **Blakhernai, Ayvansaray, sur dibi (Blakherna)** | 30 30o gece 1–2 m; 18, 18b ardı | `blachernae.gd`, `horn_world.gd:855–930`; v2 (−3150, 3200). Dört sur parçası (CSV, ±150 m; oyundaki yeri Blakherna hattına oturur): Brakhionion (−3528, 3014), Blakhernai Kapısı (−3512, 2925), İsaakios Angelos kulesi (−3428, 3225), Gyrolimne (−3318, 3380) | P12 blakherna; P16 #9 (Komnenos burcu, İsaakios kulesi, örülü poterna); P17-A; P15 #9, 13 |
| 4 | A | **Galata'nın oyuna dizilmesi.** Sahibi sensin; P14'ün parçası `ADAY` oldukça beş yere ayrı ayrı dizilir: iskele ve vinç → çarşı ve loca → sur dibi ve hendek → kule çevresi → Pera yamacı | 10g 13 27 yürünür; 7 11 konma | eski dünya bölge "galata" (`scripts/level/galata.gd`; yürünen kısım çarpışmasıyla durur, çizimi dışarıdan gizlenir); v2 `galata*.gd` | P14'ün yer listesi, P12 kule, P16 #14 gemi |
| 5 | A | **Kuzey yaka**: Kasımpaşa, kızak yolu ve **Tophane kıyısındaki başı**, Hasköy, Eyüp | 2 17o 18 31o (ikinci evre) | `slipway.gd:335–1707, 2780`, `horn.gd:272`, `chapter31o.gd:926–995` (dışarıdan gizle, dosyaya dokunma); kızak yolunun başı v2'de (200, 2020), kodun yolu korunur (CSV Dolmabahçe'den başlatıyor: S3) | P16 #6, 7, 10, 11; P11 kadırga, köprü; P17-A Kosmidion |
| 6 | B | **Suru içi boş kıyı**: Vigla, Venedik, Perama, Amalfi, Pisa | 7 11 konma; 10g, 27'den 200–280 m | v2 (−1380, 1120) … (−690, 820); Venedik modeli bugün bir semt doğuda (`halic_mahalle.gd:145`, YER2) | P14 Ceneviz evi (pencere ve levha değişir), P15 #5, 7; P17-C |
| 7 | B | **Balat, Phanarion, Ayakapı, Platea, Zeugma**, Haliç suru dış şeridi | 38o 18 18b 2 uzak; 7 11 | v2 (−2700, 2800) … (−1650, 1500) | P16 #5; P15 #2, 7, 13 |
| 8 | B | **Tepeler**: Zeyrek, Havariyun ve nekropol, Vefa ve Kalenderhane, Petra, Pammakaristos, Khora ve **Kharisios Kapısı içi**, Kaligaria (Eğrikapı içi, Kerkoporta), sur dibi (Kariye), Mese kuzey kolu | 7 11 | `kemer.gd:84–221`, `kuzeybati_*.gd`; Kharisios (−3647, 2565), Kaligaria Kapısı (−3354, 2827), Kerkoporta (−3350, 2882) | P12, P17-B, C, D, E; P15 #10, 13; P16 #4 |
| 9 | B | **Aetios, Aspar** (yanında Pulcheria sarnıcının ağzı); Havariyun manastırı; Kariye bostanı, Fener bağı, Blakherna bağı, Zeugma bostanı | 7 11 | (−3420, 1880), (−2705, 1915), Pulcheria (−2520, 1824) | P16 #1–3, 8; P15 #6 |
| 10 | B | **Pera bağları ve tarlaları, Haliç ucu, 10g/27'nin karşı kıyısı ve Fatih'in burnu** | 10g 27 200–280 m; 7 11 | `level/galata.gd` `_build_far_shore`, `_fatih_point` (yeşil toplar ve küre tepeler, 4/4; bu tek dosyayı Kol A yazar, Kol B isteğini ona verir); (−2850, 6200) | P16 #2, 3, 11; P10 |

**Haliç kapıları** (yeri oyundaki yeridir, taşınmaz; biçim P16 #5; CSV ile kod yerleri ayrı, geçerli olan kod):

| Kapı | Gerçek (e, n), oyunda | Biçim | Semt satırı |
|---|---|---|---|
| Koiliomene, Ag. Anastasia | kodda kapı yok; CSV (−3209, 3358), (−2957, 3136) | iki örülmüş gözlük iz, yalnız yüz (yeni geçit açılmaz) | Ayvansaray |
| Balat (Kynegos) | (−2592, 2581) | üç kemerli | Balat |
| Fener | (−2348, 2288) | tek kemer, fenerli kule | Phanarion |
| Petrion | (−2324, 2256) | tek kemer, iç duvar | Petrion |
| Yeni Ayakapı | (−2122, 2173) | tek kemer, küçük | Ayakapı |
| Ayakapı (Ag. Theodosia) | (−1748, 1793) | tek kemer, adak nişi | Ayakapı |
| Cibali, Platea (kodda "Unkapanı Perama") | (−1765, 1820), (−1761, 1814) | örülmüş | Platea |
| Ayazma | kodda yok; CSV (−1537, 1746) | yalnız çeşme ve iz | Zeugma |
| Odun Kapı | (−1498, 1349) | tek kemer, isli | Vigla |
| Zindan Kapı (Drungaris) | (−1221, 1092) | tek kemer, fenerli | Vigla |
| Hikanatissa (Balıkpazarı) | (−1009, 1072) | tek kemer, ıslak eşik | Perama |
| Neorion (Horaia) | (−769, 949) | mermer söveli | Neorion |
| Bonus | kodda yok; CSV (−336, 878), Eugenios kulesinin dibi | yalnız iz | Prosphorion |
| Eugenios (Yalıköşkü) | (−436, 847) | tek kemer, zincir nöbetçisi | Prosphorion |

**Gemiler:** `gemiler.gd`'ye kimse yazmaz. Zincirin ardındaki filo, Haliç iskeleleri ve Galata rıhtımındaki karaka ve koglar P16 #14 ile, kadırgalar P11 ile yeni çizimi alır; yeri, sayısı, yürünür güvertesi aynı kalır (S3: Boğaz ve Marmara filoları). Eski dünyada aynı tekneler `landmarks1453.gd` `ship_mesh`'ten gelir: S1'e `istek.md`.

Bitişik küçük adlar da senindir: sur dibi (Blakherna, Kariye) · Blakherna bağı, Kariye bostanı, Fener bağı, Zeugma bostanı · Havariyun manastırı · Lips, Polyeuktos ve Markianos sütununun çevresi · yukarıdaki kapı tablosu · Eyüp bağları · Pınarlar Vadisi · Pera tarlaları · Galata'nın arkasındaki Yahudi evleri (yeri belirsiz, CSV "Pera tarafı": ayrı mahalle ya da yapı kurulmaz, `durum.md`'ye not). Santa Maria Draperis (1453'teki yeri belirsiz) ve Taşkızak tersanesi (1453'te yok) **bilerek yapılmaz**. Semtin alanı içindeki bu adlar komşu semtin profilini taşır; ayrı kimlik satırı istemez ama boş kalmaz, `t60` karelerinden en az birinde görünür.

Notlar:
- Kapıların yerini **taşıma** (sokak ağı değişir). `halic_kuzey.md` §4 önerisi yalnız kayıt olarak durur; kapı biçimi bugünkü yerinde değişir.
- **Kara surunun kapıları** (Kharisios, Kaligaria, Kerkoporta) P17-E'den gelir. Kapı, yanındaki sur yüzü P6'nın kara suru dalgasıyla yeni dile geçmeden açılmaz: iki dil yan yana durmaz. Çarpışma `surlar.gd`'de kalır; çizim `ozel_kapi_<ad>.gd` ile.
- Surun önündeki hendek ve ova senin değil (P13, F1).
- `_city_east` (`horn_world.gd:232`: bütün doğu yarısı, evler ve 22 rastgele kilise) ve `_porticoes` (:408, kutu başlıklı revak) senindir: ufuktaki ev ağı S3'ün siluetiyle, Mese revakı P15 #8'in k1'iyle değişir. Çarpışma ve ev yeri aynı kalır.
- Eski dünyanın düz bej Kız Kulesi (`horn_world.gd:1083`) senin dosyandadır; yerine geçecek kayıt S3'ün `yer_s3.gd`'sindedir (P12'nin parçası), sen yalnız eski çizimin düğümünü adlandırıp gizlenebilir yaparsın (tek satır).
- Eugenios kulesi eski dünyada yuvarlak (r 7), v2'de kareye benzer; modelin yeri (−150, 790) zincir hattının başından (−379, 816) 230 m ayrı. Eski dünyada bugünkü ayak izi korunur; v2'de kule zincirin başına alınacaksa `--semt-yer` arkasında.
- Aspar'ın ölçüsü kodda 152 × 97, belgede 152 × 152: bugünkü ayak izi kalır.
- Silinecek dönem hataları: Venedik'in sokak lambaları (`halic_mahalle.gd:187`), Amalfi'nin çini kubbesi (`:362`), Vigla'daki debbağ mahallesi (`:469`; yerine odun iskelesi), Balat'ın amfisi (`kuzeybati_saray.gd:151`). Bu dosyalar S1'in listesinde değildir; değişiklik `istek.md`'ye değil, `ozel_<ad>.gd` + eski çizimi gizleme yoluyla yapılır. Çarpışmaları kalır; görünmez çarpışma boşlukta kalıyorsa yerine aynı ayak izinde yeni parça konur.
- 22 Nisan'dan önceki sayfada kuzey kıyıda gemi, kızak ve köprü yok; donanma ve köprü parçaları tarih anahtarına bağlanır.

## Eski dünyada kurma yolu
1. Bölge bölge ilerle: "petrion" → "horn_chain" → "blachernae" → "horn_wall_o" → "galata" → "slipway", "springs" → "horn_bridge" → "eyup". Yerler bölgenin yerelinde yazılır; v2'den çevirme YOK (Petrion, Venedik, Perama, Zeugma çevrilince Haliç'in içine düşüyor).
2. Kalıp `wip/halic39` dalındaki `scripts/world/ist/halic3d.gd`'dir (oku, değiştirme): eski dünya aynen kurulur, çizimi `layers = 0` olur, yeni parça üstüne dizilir. Kod `semt_eski.gd`'den gelir.
3. Görünen yüz çarpışandan ayrılmasın: bölge başına `IST3DYUZ` benzeri sınama yaz (`SEMTYUZ <bölge> kotu=0`; sınırlar: duvar −6…+1 cm, basılan yüz −3…+1 cm). Kürek, yüzme, merdiven, köprü mesafeleri ve süreli görevler değişmez: bölümün otomatik koşusu geçer.
4. **18b'nin kendisi Haliç ekibinindir.** 18'in kıyısı ve köprü başı senin; 18b'nin gördüğü yamaç (Balat, Petra, Blakhernai) için parçaların hazır olunca `istek.md`'ye `Haliç:` başlığıyla yer listesini yaz.
5. `slipway.gd`'yi `wip/birlesik44` ve `wip/halic39` da değiştiriyor: içine en az satır koy, yeni kod yeni dosyada.
6. 4b kendi suyunu ve şehrini kurar (`sea_walls.gd:54–60`): aynı rıhtım parçaları orada da dizilir.

## Bağlayıcı ölçüler
- **Mevcut çarpışma, yürünen yüzey, tırmanma, senaryo yerleri, replik, denge değişmez.** Bu satırlar her teslimde aynen çıkar (`docs/_kanit_ist3d/` ve `tests/_ist/`): `IST3DCARP OZET PASS fark=0` · `IST3DYUZ PASS kötü=0` · `IST3DKAPSAM PASS mor=0` · `SURSOZLESME PASS kalem=13 kesim=8` · `SUROYUN nokta=519 havada=0 gomuk=0 katida=0` · `WALKTHRU OZET yol=7 tamam=7 takilma=0 dusme=0` · `HALICSONDA OZET carp=661 karma=3854034809` · `MARMARASONDA OZET carp=1837 karma=2250736444` · `ESYATEST PASS` · `havada_denetim` · `birlik_denetim` · `cati_hareket` · PARSECHECK · VISAUDIT · SCRIPT ERROR 0. Satırları işe başlamadan kendi ağacında bir kez al (`once.txt`): farklı çıkarsa taban budur ve öyle yazılır. Sınama gevşetilmez, istisna eklenmez.
- **Bu satırlar şehrin evlerini ÖLÇMEZ** (`HALICSONDA` yalnız Haliç suru, `MARMARASONDA` Marmara suru ve iki kıyı, `IST3D*` yalnız 31o caddesi, `cati_hareket` düz zemin). Onun için ayrıca: `SEMTCARP OZET` (bayraklar kapalıyken `once.txt` ile aynı; `--semt` açıkken de aynı) · `cati_sehir -- --is=bot` · `sur23_karma` · `tur15_karma` · `sur23_rng` · `city_check` · `walk_check` · `flight_check` · dokunduğun her bölümün otomatik koşusu.
- **Önbellek sınaması:** aynı makinede kapalı → açık → kapalı. Birinci ve üçüncü koşunun çarpışma satırları ve karesi birebir aynı çıkar; çıkmazsa bir önbellek imzası eksiktir.
- **Yük** (yazılım çizicisinde sayı; süre değil): göz hizası karesinde şehrin payı ≤ 600 çizim ve ≤ 1,3 M üçgen; bütün kare ≤ 6.000 çizim ve ≤ 5 M üçgen; uçuş karesi bugünkünden (292–791 çizim, 0,7–2,2 M üçgen) çok değil. Ana iş parçacığında tek iş ≤ 6 ms. Yeni parça eskinin YERİNE geçer, üstüne eklenmez.
- **Kademe:** ortak kit k0 ≤ 25 m, k1 25–110, k2 110–430; anıt k0 ≤ 60 (en yakın yüzünden), k1 ≤ 250, k2 ötesi. k0 uzaklığı 48 m'lik hücrenin merkezinden ölçülmez (yarı köşegeni 34 m): k0 hücresi ≤ 16 m ya da en yakın yüze uzaklık. Bir kademe ancak yerini alan **gerçekten sahnedeyken** gizlenir. Sınama: 20, 40, 60 ve 90 m'den düz uçuş dizisi; ardışık iki karede görünen ev sayısı azalmaz.
- **Paket:** semt ekibi yeni doku üretmez; kendi ağları ≤ 1 MB. Dokular `assets/ist3d` altında durur (`assets/models/g` yayında kayıplı WebP olur: `release.yml:59–92`).
- **Tek deniz, tek akşam:** su her yerde 18B'nin suyudur (`wip/halic39`, `halic3d.gd`); akşamın açık alandaki ortam çarpanı P12'nin düzeltmesidir (`GOZ_P14_1.md` md. 2 ve 4).
- **Tarih anahtarı:** 22 Nisan'dan önceki sayfada Haliç'te Osmanlı gemisi ve kızak yok (`Landmarks1453.fleet_in_horn`; `IstOrdugah.tarih`). Yeni parçalar bu anahtara bağlanır.

## Kanıt kareleri (1920 × 1080; bütün kameralar TEK açılışta çekilir)
- **Genişlik turu: semt başına 3 kare** (`g1` gündüz, `t60` gündüz, `g1` gece). Bir semt iki gözde ≥ 7,5'e gelene dek yalnız bunlar çekilir.
- **Kapanış turu: semt başına 9 kare** (`g1`, `g2`, `t60`; her biri `gunduz`, `aksam`, `gece`). Kabul dokuz karenin hepsiyle verilir.
- `g1`, `g2`: göz hizası 1,7 m, iki ayrı yön; **en az biri semtin tek anıtını göstermez** (sokağın kendisi semti anlatmalı). `t60`: 60 m yukarıdan, 45° eğik.
- Oyuncunun varamadığı yerde (tabloda "uzak" yazar) `g1/g2` oyuncunun varabildiği en yakın noktadan çekilir; nokta kare adına yazılır.
- Eski dünyada görünen semtte ek olarak o bölümün kendi oyun kamerasından iki kare.
- Kamera yerleri ilk turda `docs/_kanit_semt/s2/kamera.json`'a yazılır ve değişmez. Araç başlangıcı: `girdi/arac/semt_kare.gd` (yolları uyarlanır; her semt için oyunu yeniden açmaz, listedeki bütün kameraları sırayla gezer). Ad: `<semt>_<g1|g2|t60|bolumNN>_<gunduz|aksam|gece>.jpg`.
- Ayar: glow ve adjustment AÇIK, güneş `KARAR_7`, ışık yalnız P5'in kilitli `gun.json`'ı; P12'nin akşam düzeltmesi dışında çarpan konmaz.

## Kabul (hepsi birden)
1. **İki taze kör Opus 5.6 eleştirmen**, üretimde görev almamış, yalnız tam boy kare: **her karede ikisi de ham puanla ≥ 8/10.** Ortalama alınmaz. Soru metni P12'nin `ELESTIRI_SORUSU.md`'si; Y notu "semtin dokusu" için sorulur (gök, su ve tek büyük anıt sayılmaz).
2. **Kör set ≤ 20 görüntü, bir set bir semt** (genişlik turunda en çok üç semt): adsız ve karışık yeni kareler, **önceki en iyi turun aynı kareleri**, beş çapa (`capa/c1…c5`: 8,5 · 8 · 8 · 7 · 3). Kapanışta iki set: gündüz ve akşam (6 yeni + 6 eski + 5 çapa), gece (3 + 3 + 5).
3. **Puan `KARAR_10`'a göre okunur:** oturum, çapa sırası doğru (c1–c3 > c4 > c5) ve kaymaların birbirinden farkı ≤ 0,8 ise sayılır. Çapaları ortalama 0,3'ten çok yüksek verenin fazlası düşülür; düşük verenin puanı yükseltilmez. İlerleme = aynı gözün eski–yeni farkı, iki gözde ≥ 0,5 (0,4 ile ≥ 0,6 da olur); değilse geri al. Geçen kare dondurulur. İki turda ilerlemeyen kusur bırakılır; sıradaki tur iki eleştirmenin de İLK yazdığı kusurdan başlar. Tur başına 5–8 kusur.
4. **Ayırt edilme sınavı.** Her semtten bir göz ve bir tepe karesi, dosya adı ve yazı silinmiş, karışık; oturum başına en çok 10 semt, birbirine benzeyenler aynı oturuma konur. Taze iki eleştirmene yalnız bu dosyanın kimlik tablosu verilir (yer ve parça sütunları olmadan). Hangi kare hangi semt? **Her eleştirmende doğru eşleme ≥ %80.** İki gözün de tanıyamadığı semt, puanı kaç olursa olsun geri döner. Karışan çift yazılır; ikisinden zayıf olanın iki işareti güçlendirilir. Üç paket bitince ana oturum üç tablodan karışık 20 semtle aynı sınavı bir kez daha açar.
5. Kutu, havada duran, iç içe geçen: 0. Yer tutucu: 0.
6. Kendi gözünle her kareyi tam boy aç. Eleştirmen notu sahibinin onayı yerine geçmez; bayrakları ana oturum açar.

## Sıra ilkesi
**Önce genişlik.** Tablodaki HER semt ilk hâlini alır (profil + uzaktan siluet + zemin + iz yapı) ve bir kez çekilir. Ancak bundan sonra öncelik sırasıyla ≥ 8'e çıkarılır. Hiçbir semt "sonra bakarız" diye boş bırakılmaz; bitmeyen semt `durum.md`'de adıyla ve puanıyla durur.
**Parça iki basamakta gelir.** P15, P16 ve P17 `TESLIM.md`'ye önce `ADAY` satırı yazar (sayı sınavı ve ekibin kendi gözü geçti, kör puan daha yok): adayı bayrak arkasında hemen diz. Sonraki sürüm aynı adla, aynı ayak izi ve ek yerleriyle gelir, dizim değişmez. `KABUL` satırı (iki gözde ≥ 8) yalnız bayrağın oyunda açılması için gerekir.

## Yasaklar
- KUTU YASAĞI; havada duran hiçbir şey; ikinci bir görsel dil; yer tutucu küp ya da düz renk levha.
- Dönem hatası: minare ve cami (Üsküdar'daki Osmanlı mescidi hariç), Eyüp türbesi, kavuklu mezar taşı, Yedikule hisarı, yalı, Selimiye, Fenerli konakları, Pammakaristos'ta Patrikhane, Balat'ta Yahudi mahallesi, sokak lambası, çini kubbe, lale, domates, mısır, patates.
- main'e göndermek, PR açmak, oturum ve zamanlayıcı araçları, Tripo ve ücretli hizmet, ses, internetten görsel ya da hazır model, izin istemi doğuran komut. Kaynak ve yazı aramak serbest. `mstrbought` deposu salt okunur.
- Ses, replik, `strings.csv`, denge, karakter yüzü ve giysisi değişmez.
- Var olan kapıların yeri değişmez (sokak ağı kapılardan çıkar); kapının yalnız biçimi değişir.

## Kurulum ve çalışma
- Godot 4.4.1 linux; `xvfb-run -a -s "-screen 0 1920x1080x24" godot --path <proje> --rendering-driver opengl3 --audio-driver Dummy`. Oyun deposunun kendi kuralı: `docs/_ajan/ajan_kurallari.md`.
- `docs/.gdignore` dalda yoksa önce onu koy: yoksa içe aktarma binlerce kanıt karesini de işler (masaüstünde bir saati geçti).
- Ölçülmüş (960 × 540, yazılımla): şehrin yüklenmesi 105–127 sn, kare başına 3–53 sn. 16 GB'ta yakın insan katmanı (`IstHayatYakin`) açılınca bellek bitti: aynı anda TEK ekranlı Godot; kişi katmanı ayrı koşuda.
- Türkçe çalış ve yaz. Soru sorma; kararı bu yazının ilkesiyle ver, `docs/_kanit_semt/s2/durum.md`'ye yaz (UTC saat · ne bitti · A/B puanı · hâlâ kötü olan). Sahte ölçüm yazma; ölçmediğini "ölçülmedi" diye yaz.
- Sık kaydet ve gönder, yalnız kendi dalına. Kanıt kareleri `docs/_kanit_semt/s2/`: yalnız önceki en iyi tur ve son tur, toplam ≤ 60 MB, JPG; ara kareler gönderilmez.
- Yardımcı ajan serbest: aynı anda en çok 4, hepsi Opus 5.6; aynı dosyaya iki ajan yazmaz. Önerilen bölüşme: ajan başına 3–5 komşu semt, her semt kendi `ozel_<ad>.gd` dosyasında.
- `[bilgi]` ve `[tahmin]` etiketli kimlik işareti yapılmadan önce yazılı kaynakta aranır; bulunmazsa sade tutulur ve `durum.md`'ye "dayanak bulunamadı" yazılır.
- Bitince son satır `<KOD>: BİTTİ` ya da `<KOD>: KALAN <semtler, puanlarıyla>`.

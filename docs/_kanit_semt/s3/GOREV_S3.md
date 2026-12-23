# SEMT · paket S3 — MARMARA, BATI TEPELERİ, DIŞ KIYILAR VE UFUK (23 Aralık)

Oyun: "Gerçek Tarih Bu Değil" (1453 İstanbul, nisan sonu, Godot 4.4.1, `gl_compatibility`, birinci şahıs; oyuncu yürüyor, 7 ve 11'de şehrin üstünden uçuyor). Sahibinin isteği tek cümle: **her semt yapılacak.** Sen şehrin Marmara yüzünü, batı tepelerini, bütün karşı kıyı köylerini ve ufku kuruyorsun. Bugün batı tepeleri birbirinin aynı ev denizi (1453'te bostan, bağ ve manastırdı), liman yerinde düz duvar var, on iki köyün hepsi aynı penceresiz kutunun 836 kopyası (ortalama 1,6), Kandilli hiç kurulmuyor. Buraya oyuncu çoğunlukla **yukarıdan ve uzaktan** bakar; yürünen istisnalar: Üsküdar'daki form ve Kız Kulesi (konulur), 33o Boğazkesen ve 7/11'in konma noktaları.

- Depo: oyun deposu. Dal `wip/semt-marmara`, dalın temeli `wip/ist3d-oyun`; S1 `kanca-1a`'yı gönderince o kayıt dala alınır, 1b maddeleri geldikçe eklenir. Parça kaynağı `mstrbought` (salt oku): `wip/ist3d-p4, -p5, -p8, -p9, -p10, -p11, -p12, -p15, -p16, -p17`.
- Kanıt klasörün: `docs/_kanit_semt/s3/`.

## Girdi (ana oturum dala koyar: `docs/_kanit_semt/s3/girdi/`)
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
Başkasının dosyasında değişiklik gerekiyorsa kendi dalında `docs/_kanit_semt/s3/istek.md`'ye yaz: dosya:satır, istenen fark, neden. S1 öbür iki dalın `istek.md`'sini her teslimden önce okur ve uygular. P6'dan istenen aynı dosyada `P6:` başlığı altına yazılır; ana oturum iletir. Beklerken işine devam et.
**`assets/ist3d/ortak/**` ve `surum.json`'ı yalnız S1 gönderir.** S2 ve S3 `ortak_al`'ı kendi ağacında çalıştırabilir, çıktısını kayda almaz (`.git/info/exclude`): iki dalda aynı ikili dosya birleşmeyi kilitler. Bir parça bekliyorsan `istek.md`'ye adını yaz.
**Birleşme sırası** (ana oturum yapar): `wip/birlesik44` → `wip/halic39` → `wip/ist3d-oyun` → S1 → S2 → S3. `byz_city, city_houses, slipway, thrace_road, chapter19, sur_set_sahne` bu üç daldan en az birinde de değişiyor (okuyucu raporu): böyle dosyaya tek kanca satırı konur, kod yeni dosyadadır.

## Beklerken ve sonra
**Beklemeden başla** (1a gelene dek): `profil_s3.gd` ve `yer_s3.gd` verisi, kamera yerleri, semt başına bugünkü 3 kare, şehir siluetinin pişirilmesi (3. öbek; ordugâh ve sur bölümleri onu bekliyor), köy başına düzlük (`IstGeo.duzle`) hesabı, hazır parçalarla (P9, P10, P11, P12) dizim denemesi, 33o. **Yer tutucu kutu konmaz**: parçası gelmeyen yer eski hâliyle kalır.

## Kimlik (ayırt edilme sınavında eleştirmene verilen tablo)
Beş işaret: **siluet · duvar ve çatı · zemin · meslek ve insan · bitki.** (uzak) = oyuncu oraya varamaz.

| Semt | Kimlik |
|---|---|
| Sfendone ve Küçük Ayasofya | ev sırasının ardında 15–20 m'lik kavisli tuğla kemerler; dilimli kubbeli sekizgen kilise · kemer gözüne yerleşmiş atölye ve ahır · dik basamaklı sokak · nalbant, arabacı · incir |
| Bukoleon | denize bakan üç büyük mermer pencere, sütunlu balkon, aslan heykelleri · soluk mermer, yıkık · imparator rıhtımı, suda mermer parçaları · tek nöbetçi, kayık · kapari |
| Hormisdas ve Sophianai | yarı dolmuş yuvarlak havuz, kırık mendirek · alçak ev, küçük deniz kapısı · çamur, sığ yeşil su, batık tekne kaburgası · birkaç balıkçı · kamış |
| Kontoskalion (Kadırga) | sur içinde kapalı havuz, direkler ve zift dumanı · kürekçi evi, tersane sundurması · kereste, talaş · gemi ustası, kalafatçı, kürekçi · bitki yok |
| Vlanga (Myrelaion; eski Yahudi mahallesinin izi) | yüksek tonoz üstünde küçük tuğla kubbe · alçak ev, boya sundurması, arada boş kalmış avlular · ıslak taş, renkli su izi · debbağ ve boyacı: gergide deri, ipte kumaş · dut |
| Langa bostanı | deniz surunun içinde dümdüz yeşil dikdörtgen tarhlar, çevresinde eski rıhtım duvarı · yalnız bekçi kulübesi · kara toprak ve arklar · bostancı, su dolabı, bekçi ateşi · marul, lahana, hıyar yatağı |
| Aksaray (Bous) | çukurda dere ve taş köprü, boş kaideli harap meydan · alçak ev, tabakhane · ıslak kara toprak · deri sehpası, sakalar · söğüt, dut |
| Xerolophos (Arkadius) | çıplak sırtta tek başına dev kabartmalı sütun, iki denizin görüntüsü · bir iki bağ evi, kuru taş duvar · açık renk sürülmüş toprak · bağcı · omca sıraları, badem |
| Mokios sarnıcı | kare gömülü bahçe, tepesinde kilise yıkıntısı · almaşık taş-tuğla iç duvar · sebze tarhları, inen merdiven · su dolabı, bostancı · kapari, incir |
| Kyparission | koyu servi öbekleri arasında küçük manastır ve mezarlık · altı on evlik köy, taş duvar · çayır, patika · keşiş, mezar bekçisi · servi, erik ve badem çiçeği |
| Psamathia (Peribleptos, Andreas) | denize inen bağ yamacı, üstünde büyük tuğla kilise · ahşap balıkçı kulübesi · kumsal, çekilmiş kayık · ağ kurutan, balık asan · asma, nar, kamış |
| Studios (Diomedes) | yüksek avlu duvarı ardında uzun kiremitli bazilika · hücre dizisi · sıra sıra manastır bahçesi · keşiş, yazıcı, simandron · zeytin, bahçe otu |
| Mese'nin güney batı kolu (Bous–Altın Kapı) | dümdüz uzayan tören yolu, ucunda iki beyaz kule · iki yanda yarım boy taş duvar, tek han, yol kenarında yıkık kemer · geniş boş toprak, ortada tek sıra kalmış taş · tek tük eşekli, keşiş · duvar ardında bağ, dut |
| Altın Kapı bostanları | iki dev beyaz mermer kule, örülmüş üç kemer · ev yok, kale yıkıntısı · dümdüz tarla, boş tören yolu · eşekli bostancı · marul tarhı, tek servi |
| Marmara suru dibi | içine mermer sütun gövdeleri gömülmüş tek sıra yüksek deniz suru · yaslanmış kulübe · kum, dalgakıran kayası · ağ kurutan aile, seyrek nöbetçi, fıçı · yosun, kapari |
| Üsküdar | tek kısa minareli küçük mescit, kervan iskelesi · kerpiç-ahşap alçak ev, saz ve kiremit karışık dam · kumlu sahil yolu, hayvan izi · deveci, nalbant, at salı · çınar, servi, arkada bağ |
| Kız Kulesi (Damalis) | denizin ortasında tek başına kare kuleli kaya adacığı, çevresinde alçak dişli duvar · yamalı moloz ve tuğla hatıl, ahşap sundurma · ıslak yosunlu kaya, küçük taş iskele · iki üç nöbetçi, ateş sepeti, bağlı kayık · bitki yok |
| Haydarpaşa koyu (uzak) | köy değil koy: geniş ıslak çayır ve at sürüsü · iki çoban barakası · koyu çamur, bataklık · çoban · kamış, söğüt |
| Khalkedon (uzak) | iki koy arası düz burun, ortasında çökmüş büyük kilise · yıkıntıya yaslanmış kerpiç ev · buğday ve bağ düzlüğü · rençber · zeytin, servi |
| Kuzguncuk (uzak) | tek duvarında parlak kiremit kalmış kilise yıkığı · sıkışık ahşap üst katlı ev · dar dere ağzı · kiremitçi, kayık çeken · erguvan, dut |
| Beylerbeyi (uzak) | taraçalı yamaçta küçük haçlı kilise · pembe tuğla bahçe duvarı · taraça · bahçıvan · mor erguvan, fıstık çamı |
| Ortaköy (uzak) | dere ağzında tek kubbeli küçük manastır · beyaz badana, kırmızı kiremit · kum dili · ağ kurutan balıkçı · çınar, söğüt |
| Arnavutköy (uzak) | taşı sökülmüş kilisenin yarım apsisi · gri moloz, tahta baraka · dik kaya burnu, köpüklü akıntı · taş çeken mavna · maki, defne |
| Kandilli (uzak) | dik burunda gözcü kulübesi ve ateş direği · iki üç koyu ahşap ev · kaya, akıntı · kılavuz kayıkçı · sık servi ve çam |
| Rumeli Hisarı (uzak; 33o'da içinde) | yamaca tırmanan yeni sur ve üç dev kule · açık renk taze taş · moloz, kıyıda toplar · taşçı, topçu · çevresi kesilmiş çıplak yamaç |
| Anadolu Hisarı (uzak) | tek kare iç kule, alçak dış sur · koyu, eski taş · dere ağzı çayırı · küçük garnizon, kayıkçı · söğüt, çınar |
| Diplokionion (Beşiktaş) ve Dolmabahçe vadisi | yan yana iki yüksek antik sütun, önünde direk ormanı · birkaç taş balıkçı evi · çakıl kumsal, kızak izi · kalafatçı, kürekçi · meşe koru, incir |
| Anadolu tepeleri (uzak) | yuvarlak Çamlıca sırtı, sırta çıkan kervan yolu · kerpiç bağ evi · şerit şerit bağ ve tarla · deve katarı · fıstık çamı öbeği |
| Trakya ovası ve boş köyler | damı yanmış kapısı açık köy, tüten ambar · kararmış kerpiç, saz · hasat edilmemiş buğday, araba izli yol · odun kesen, sürü güden · meşe koru, gelincik |
| Pege (Balıklı) | servi korusu içinde küçük kubbeli manastır, taş ayazma havuzu · tuğla-taş, sökülmüş kurşun · ıslak basamak · saka, su nöbetçisi · servi |
| Adalar (uzak) | her adanın kendi sırt çizgisi: çift kambur, tek diş, düz · tepede manastır lekesi · kızıl kıyı kayası · – · koyu çam |
| Ufuk ve Boğaz sırtları (uzak) | kat kat dört ton sırt, en arkada solgun dağ · – · ince tarla yamaları · uzak duman · ağaç çizgisi |

## Yer ve iş (eleştirmene verilmez; ayrıntı `merkez_guney.md` C ve D, `dis_kiyilar.md`)
| Sıra | Öbek | Görünüş | Yer (gerçek e, n) ve bugün kuran | Alınacak parça |
|---|---|---|---|---|
| 1 | **Üsküdar çekirdeği**: form 12'nin çevresinde ~60 m yürünen k0 yer (8–12 ev, meydan, kuyu, yalak, iskele başı, ahır) **+ Kız Kulesi'nin yerleştirilmesi** | 7, 11'de ikisine de konulur, 1,7 m göz, 360°, gündüz ve gece; kule 17, 19, 19o, 29, 29o'dan da görünür | form (2900, 1900), `sehir.gd:4015–4017`; uzak kıyı şeridi P12'nin (`uskudar.json`). Kule v2 (2005, 1390), `dunya.gd:851` (S1); eski dünya `damalis` (−560, −2072), `horn_world.gd:1083` (S2) | P12 Kız Kulesi (üç boy: v2, eski dünya, uzak); P16 #6, 10; P15 #4, 6; P12 mescit |
| 2 | **33o Boğazkesen** | içinde yürünür | `bogaz.gd:174–450` (kutu hisar, 14 prizma ev) | P17-A Rumeli Hisarı; P16 #6, 10; P15 #9 iskele |
| 3 | **Ufuk ve şehir silueti**: Adalar, Boğaz sırtları, Anadolu ve Trakya tepeleri; **eski dünyanın yedi tepesi** ve şehirsiz sur bölümlerinin ufku | her açık hava karesinin üst çizgisi; 19'da güverteden, 35o'da yoldan; bütün ordugâh, Galata, Haliç bölümlerinden şehir | `dunya.gd:1104–1113`, `chapter19.gd:421` (düz silindir adalar), `thrace_road.gd:528` (küre tepeler), `landmarks1453.gd:907` (yedi yarım küre tepe; bağlayan S1) | P16 #13, 11; P8 göğünün renk tablosu; P12 ve P17 k2'leri |
| 4 | **Diplokionion ve Dolmabahçe vadisi** (Ortaköy sınırına dek kıyı; Tophane–Kabataş S2'nin) | 7, 11 sınırında; 29, 29o kıyısı; 17, 19'dan ~425 m | (2377, 3823), `ordugah.gd:221`, `sea_battle.gd:412` | P17-C sütunlar; P16 #6, 10; P11 gemi |
| 5 | **Xerolophos, Studios, Altın Kapı, Mokios, Mese'nin güney batı kolu** (siluetler) | uçuşta uzaktan her yerden | (−3419, −678), (−4368, −1345), (−4797, −1679), (−3600, −450) | P17-B, E (Pege, Ksylokerkos, Rhegion), P12, P16 #1, 2, 3, 8; P15 #9, 10 |
| 6 | **Marmara limanları ve surları**: Kontoskalion, Hormisdas–Sophianai, Bukoleon, Langa, suru dibi şeridi | 7, 11; 17, 19 denizden | `marmara_*.gd`; (−941, −650), (−420, −930), (−437, −846), (−2540, −700) | P16 #1, 6, 9; P12 bukoleon; P15 #7 |
| 7 | **Sfendone, Vlanga, Aksaray (Lykos'un su değirmeni ve köprüsüyle: `guneybati.gd:38`), Psamathia, Kyparission** | 7, 11 konma | (−619, −501), (−1628, −368), (−2477, −85), (−4341, −477), (−3366, 391) | P17-B; P15 #2, 4, 7, 10; P16 #1–3, 11 |
| 8 | **Khalkedon, Kuzguncuk, Haydarpaşa** (140–490 m), **Pege, Trakya'da üç boş köy** | uçuş ve sur üstü | `dunya.gd:612–800`, `geo.gd:611` | P16 #3, 10, 11, 12; P17-C |
| 9 | **Ortaköy, Beylerbeyi, Arnavutköy, Kandilli, iki hisarın v2 silueti** (0,5–2,3 km) | siluet | aynı; Rumeli (6385, 8496), Anadolu (7340, 8170) | P16 k2; P17 k2 |

**Kapılar** (yeri oyundaki yeridir, taşınmaz; deniz kapısı biçimi P16 #9'un a tek kemer, b lentolu, c örülmüş; işaretler `[tahmin]`: dayanak bulunmazsa sade kalır):

| Kapı | Gerçek (e, n), oyunda | Biçim ve iz | Semt satırı |
|---|---|---|---|
| Aslan (Boukoleon) | (−225, −767) | a; iki yanında aslan heykeli, mermer rıhtım | Bukoleon |
| Demir Kapı (Sophiae) | (−440, −780) | b; demir kaplı kanat | Hormisdas–Sophianai |
| Kontoskalion | (−601, −777) | a; geniş, zincirli havuz ağzı | Kontoskalion |
| Yenikapı | (−2357, −818) | a; dar | Langa |
| Davutpaşa (Ag. Aemilianos) | (−2846, −838) | b; kilise duvarına bitişik | Aksaray, deniz suru dibi |
| Narlıkapı (kodda bu ad) | (−3075, −847) | b; önünde ağ | Marmara suru dibi |
| Psamatya (kodda bu ad) | (−4273, −1476) | a; manastıra çıkan basamak, nar ağacı | Studios |
| Altın Kapı, Tabakkapı (kodda aynı nokta) | (−4857, −1698) | P12; Tabakkapı ayrı yapılmaz | Altın Kapı bostanları |
| Yedikule posternası | (−4861, −1687) | küçük, örülmüş | Altın Kapı bostanları |
| Ksylokerkos (Belgratkapı) | (−4947, −1481) | P17-E; örülü | sur dibi (Studios) |
| 2. Askerî Kapı (Deuteron Kapısı) | (−4953, −1447) | örülmüş | sur dibi (Studios) |
| Pege (Silivrikapı) | (−4969, −1353) | P17-E; ayazma yoluna açılır | sur dibi (Psamathia) |
| 3. Askerî Kapı | (−5027, −839) | örülmüş | sur dibi (Psamathia) |
| Rhegion (Mevlanakapı) | (−4963, −499) | P17-E; iki kule arası | sur dibi (Psamathia) |

Kodda Narlıkapı ile Psamatya yer değiştirmiş görünüyor (nar bahçesi Studios'un dibindedir) ve Pege, 2. Askerî, Ksylokerkos gerçekte 130 m içine sıkışık. **Ad ve yer değişmez** (`hayat_veri.gd` adı metinle eşliyor); işaret, kapının durduğu semte göre seçilir. Kara suru kapısı, yanındaki sur yüzü yeni dile geçmeden (P6 kara suru dalgası) açılmaz; çarpışma `surlar.gd`'de kalır, çizim `ozel_kapi_<ad>.gd` ile.

Bitişik küçük adlar da senindir: Aksaray, Vlanga, Kontoskalion, Kyparission bostanları · Studios, Psamathia, Xerolophos bağları · Kyparission meyve bahçesi · Vlanga ve Studios harabeleri · Psamathia ve Studios manastırları · deniz suru dibi (Hormisdas, Kontoskalion, Vlanga, Aksaray, Xerolophos, Psamathia, Studios) · sur dibi (Studios, Psamathia) · eski Yahudi mahallesi (Vlanga; yeri belirsiz, kesin yapı kurulmaz) · Tabakkapı · Lykos değirmeni ve köprüsü (P16 #11) · Mermer Kule · Studios yakınındaki küçük kale (−4621, −1234; ordugâhın içinde, F1 başlayınca devret).

Notlar:
- **Kız Kulesi'nin yeri** için bütün sorumluluk sendedir: P12 yalnız modeli yapar. `yer_s3.gd`'ye iki kayıt girer (v2; eski dünya, çarpışma ayak izi ve basılan yüzü aynı). Form 10'un konma yüzü ve yüksekliği milim oynamaz; model yüksekse taban kayaya gömülür, alçaksa kaya altına eklenir. Kareler: kayıktan 25 m, 120 m, 500 m ve 60 m yukarıdan; arkasında Üsküdar ya da Sarayburnu görünür, suda yansıma ve ıslak kuşak vardır (`GOZ_P12_1`, `GOZ_P14_1`). `t60` yerine 60 m yukarısı, `g2` yerine 120 m kullanılır.
- **Tek kutu ev kalkar.** `_karsi_kiyilar` (`dunya.gd:612`) içindeki "ev" örneklerinin yerini köy listesi alır; dosya S1'indir, gereken fark `istek.md`'ye. Köy başına ≤ 12 çizim, uzaktan ≤ 25 bin üçgen; Üsküdar çekirdeği konunca ≤ 60 çizim, ≤ 250 bin üçgen.
- **Kıyı her yerde aynı yamaç şeridi.** Köyün altına düzlük, dere ağzı, kumsal ya da kaya burnu ver; köyler ancak böyle ayrılır.
- **Form 12'nin katı kapağı ve yüksekliği batırılmaz**; form otağdan 2.982 m, uçuş menzili 3.000 m: yeri oynatma.
- Batı semtlerinin yoğunluğunu ve Mese kollarını düşürmek `--semt-yer` işidir (S1'in kancası). Kapalı hâlde bile semt ayırt edilmeli: çatı tonu, avlu ağacı, bahçe örtüsü, eşya.
- Üç sarnıç, üç ayrı yer: Mokios senin (sebze, su dolabı); Aetios ve Aspar S2'nin.
- Peribleptos kaydı denize düşüyor ve ~785 m doğuya çekiliyor: gerçek yeri (−3822, −979); taşıma `--semt-yer`.
- Khalkedon, Boğaz köyleri ve adaların kilise bilgileri `[bilgi]` etiketlidir: yapmadan önce yazılı kaynakta ara.
- **Şehir silueti: bir pişirme aracı, iki kesim.** v2 şehrinden çevrim dışı pişen tek birleşik ağ (tepe çizgisi, dam kümeleri, büyük anıtların k2'si, tepe sırtında ağaç çizgisi; kutu ev ve yarım küre tepe yok). *(a) sur kesimi* (0 20 20o 21 22 22o 25 son 26 26o 28o 32o 36b 37o 41o 42b'de şehir hiç kurulmuyor): sur üstünden doğuya bakış; ≤ 24 bin üçgen, 1 çizim; çağıran satır P6'nın `sur_set_sahne.gd`'sinde: `istek.md` → `P6:`. Surun içinden bakınca yakın sokak kurulmaz, siluet yeter (tahmin; karede boş arsa görünürse `durum.md`'ye yaz). *(b) eski dünya kesimi*: aynı şehrin tepeleri `World1453` yerlerine göre dizilmiş hâli (v2 ağı bükülmüş yere aynen konulmaz: her tepe ve anıt kümesi kendi noktasına `real_to_world` ile taşınır, kendi biçimini korur); ≤ 16 bin üçgen, 1 çizim, bölge bölge kapanabilir. Bağlayan S1 (`skyline` yerine) ve S2 (`_city_east` ufku). İki kesim birlikte ≤ 0,9 MB; kaba gelirse önce dam kümesi sayısı düşer. Kabul kareleri: 43o ovasından ve 10g'den şehir, 22'de sur üstünden doğu.
- Sur bölümlerinde menzil içinde kalan ordugâh ve sur önü F1 ile P13'ündür; ana menü ve arena P6'nın.
- Osmanlı ordugâhı (surun batısı, Zağanos kolu, Galata bataryası, Diplokionion'daki çadırlar) F1'indir; köy, bağ, iskele, manastır, sütun, dere senin.
- `thrace_road.gd`'yi `wip/birlesik44` de değiştiriyor: yalnız ufuk işlevine dokun, yeni kod yeni dosyada.
- Eski dünyada senden görünenler: 17, 19, 19o, 29, 29o'dan Üsküdar (~640 m), Kız Kulesi, Khalkedon; `horn_world.gd:1083–1155` S2'nindir, gizleme `semt_eski` ile dışarıdan yapılır.
- **Therapia (Tarabya) yapılmaz:** (6133, 13944) oyunun arazisinin dışındadır (n en çok 11.000); ufuk çizgisinde ayrı işaret de istenmez.
- Boğaz ve Marmara filoları: `gemiler.gd`'ye kimse yazmaz; karaka P16 #14, kadırga P11. Yer, sayı ve yürünür güverte aynı kalır.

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
- Kamera yerleri ilk turda `docs/_kanit_semt/s3/kamera.json`'a yazılır ve değişmez. Araç başlangıcı: `girdi/arac/semt_kare.gd` (yolları uyarlanır; her semt için oyunu yeniden açmaz, listedeki bütün kameraları sırayla gezer). Ad: `<semt>_<g1|g2|t60|bolumNN>_<gunduz|aksam|gece>.jpg`.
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
- Türkçe çalış ve yaz. Soru sorma; kararı bu yazının ilkesiyle ver, `docs/_kanit_semt/s3/durum.md`'ye yaz (UTC saat · ne bitti · A/B puanı · hâlâ kötü olan). Sahte ölçüm yazma; ölçmediğini "ölçülmedi" diye yaz.
- Sık kaydet ve gönder, yalnız kendi dalına. Kanıt kareleri `docs/_kanit_semt/s3/`: yalnız önceki en iyi tur ve son tur, toplam ≤ 60 MB, JPG; ara kareler gönderilmez.
- Yardımcı ajan serbest: aynı anda en çok 4, hepsi Opus 5.6; aynı dosyaya iki ajan yazmaz. Önerilen bölüşme: ajan başına 3–5 komşu semt, her semt kendi `ozel_<ad>.gd` dosyasında.
- `[bilgi]` ve `[tahmin]` etiketli kimlik işareti yapılmadan önce yazılı kaynakta aranır; bulunmazsa sade tutulur ve `durum.md`'ye "dayanak bulunamadı" yazılır.
- Bitince son satır `<KOD>: BİTTİ` ya da `<KOD>: KALAN <semtler, puanlarıyla>`.

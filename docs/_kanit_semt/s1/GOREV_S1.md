# SEMT · paket S1 — OMURGA VE MERKEZ: ortak kanca, saray mahallesi, Romanos, Lykos, Ayasofya, Mese (23 Aralık)

Oyun: "Gerçek Tarih Bu Değil" (1453 İstanbul, nisan sonu, Godot 4.4.1, `gl_compatibility`, birinci şahıs; oyuncu yürüyor, 7 ve 11'de şehrin üstünden uçuyor). Sahibinin isteği tek cümle: **her semt yapılacak.** Bugün surların içindeki 38 yerin ortalaması 3,5 ve sokak karesinden semt adı çıkmıyor. Kök koddadır: `mahalle()` semtin adını döndürüyor ama hiçbir görsel karar bu adı okumuyor; bütün semtler aynı ev çekilişinden, aynı eşyadan, aynı yedi ağaçtan çıkıyor. Sen iki iş yapıyorsun: **(1)** bu kökü kapatan ortak kancayı yazmak (öbür iki semt ekibi ona bağlı), **(2)** oyuncunun en çok yürüdüğü merkezi kurmak.

**İki kol, ayrı dosyalar.** Kol A omurga: `kanca-1a`, `kanca-1b`, şehir dalgası. Kol B merkez semtleri: dokuz öbek (`profil_s1.gd`, `yer_s1.gd`, `ozel_*`). Kollar aynı dosyaya yazmaz. Tek oturumda sıra şudur: 1a → Kol B'nin birinci ve ikinci öbeği 1b ile yan yana (ayrı yardımcı ajanlar) → gerisi. Ana oturum yer açılınca Kol B'yi ikinci bir oturuma verebilir; `durum.md`'yi iki kol için ayrı başlıkla tut ki devredilebilsin.

- Depo: oyun deposu. Dal `wip/semt-omurga`, dalın temeli `wip/ist3d-oyun` (P6; kit yükleyicisi oradadır). Parça kaynağı `mstrbought` (salt oku): `wip/ist3d-p4, -p5, -p9, -p10, -p11, -p12, -p14, -p15, -p16, -p17`.
- Kanıt klasörün: `docs/_kanit_semt/s1/`.

## Girdi (ana oturum dala koyar: `docs/_kanit_semt/s1/girdi/`)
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
Başkasının dosyasında değişiklik gerekiyorsa kendi dalında `docs/_kanit_semt/s1/istek.md`'ye yaz: dosya:satır, istenen fark, neden. S1 öbür iki dalın `istek.md`'sini her teslimden önce okur ve uygular. P6'dan istenen aynı dosyada `P6:` başlığı altına yazılır; ana oturum iletir. Beklerken işine devam et.
**`assets/ist3d/ortak/**` ve `surum.json`'ı yalnız S1 gönderir.** S2 ve S3 `ortak_al`'ı kendi ağacında çalıştırabilir, çıktısını kayda almaz (`.git/info/exclude`): iki dalda aynı ikili dosya birleşmeyi kilitler. Bir parça bekliyorsan `istek.md`'ye adını yaz.
**Birleşme sırası** (ana oturum yapar): `wip/birlesik44` → `wip/halic39` → `wip/ist3d-oyun` → S1 → S2 → S3. `byz_city, city_houses, slipway, thrace_road, chapter19, sur_set_sahne` bu üç daldan en az birinde de değişiyor (okuyucu raporu): böyle dosyaya tek kanca satırı konur, kod yeni dosyadadır.

## Kol A · birinci iş: `kanca-1`
### 1a (öbür iki ekip bunu bekliyor; başka her şeyden önce)
1. `docs/.gdignore` dalda var mı bak; yoksa ilk kayıt odur (boş dosya).
2. Sözleşmedeki bütün dosyalar, imzalar tam, veri boş, bayraklar kapalı.
3. **Önbellek imzası.** Altı imzanın hiçbiri `--semt`'i, profil ve yer dosyalarını bilmiyor: `sokak.gd:478` (`ob_imza`; `ayrinti_sokak.gd:95`, `mahalle_doku.gd:595` ve `hayat_veri.gd:169` onu içine alır), `mahalle_doku.gd:167` ve `evler.gd:716` (kendi imzaları). Altısına da `SemtBayrak.imza()` eklenir; boş diziyken diziye HİÇ girmez, bugünkü önbellek geçerli kalır. Paketli oyunda `.gd`'nin md5'i okunamaz; `IstSokak.onbellek_imza` bunu `VERSION` ile çözer: yolları ona düz `res://` metni olarak ver.
4. `tests/_ist/semt_carp.gd/.tscn` ve bugünkü `once.txt`. Sınama başsız koşar, hücreleri sırayla açıp kapatır (hepsi birden 16 GB'a sığmayabilir: ölç).
5. `tools/ist3d/ortak_al.py`: `mstrbought` dallarındaki bitmiş takımları (`TESLIM.md`'nin `ADAY` ya da `KABUL` satırı, kayıt no) `assets/ist3d/ortak/<paket>/` altına alır, `surum.json`'a kayıt numarasını ve sınıfı yazar. İki yol: `.i3d` → `.res` (ArrayMesh; köşe düzeni SARTNAME §9.2), `.glb` → `.scn` (P12, P14, P17). Köşe rengi ve ikinci UV 8 bitten düşürülmez, motorun kendi LOD üretimi kapalıdır, kullanılan ağ ve doku sıkıştırma ayarı `surum.json`'da yazılı durur. Dalı temiz çeken biri bölgeyi kurabilmeli.
Kapı: bayraklar kapalıyken çarpışma satırları ve aynı kameradan kare bugünkünün aynısı; kapalı → açık → kapalı sınaması. Bitince kayıt numarasını `docs/_kanit_semt/s1/kanca.md`'ye yaz (`KANCA 1a <kayıt>`) ve gönder.

### 1b (her madde ayrı kayıt; `kanca.md`'ye `KANCA 1b-<no> <kayıt>`)
1. **Semt adları**: `geo.gd` `MAH_AD` (:671) ve `MAH_OZEL` (:659). Kuzeyin 21 merkezi `halic_kuzey.md` §4'te; eksik adlar: Augustaion, Bukoleon, Milion–Khalke, Philadelphion, Amastrianon, Arkadius Forumu, Myrelaion, Altın Kapı bostanları, Sophianai, Hodegon–Ahırkapı, Peribleptos, Kaligaria, Balat, Phanarion, Pammakaristos, Petrion, Ayakapı, Platea, Vefa, Vigla, Perama, Amalfi, Pisa, Prosphorion. **`yerler()` (`YERLER_HAM`) adlarına DOKUNMA:** `hayat_veri.gd:664, 774, 1017` metinle eşliyor ("otağı", "Khora", "Hipodrom"). Ad değişimi yerleşimi değiştirmez (`_ada` hücreden çekiliyor): `SEMTCARP` ile kanıtla. Tür ya da daire değiştiren her şey `--semt-yer` arkasındadır.
2. **Okuma noktaları** (profil yoksa bugünkü değer; RNG sırası değişmez): `sokak.gd` `_doku` (:1819), `_kilise_yerleri` (:1789), `_eser_meydan_doldur` (:1660; tek `FORUM_SET` :1657 yerine forum başına küme), `ayrinti_sokak.gd` `SEC` (:15) ve `MEYDAN_SEC` (:27; sur dibi listesi kara ve deniz diye ayrılır), `mahalle_doku.gd` `_renk` (:373), `_zt` (:146), `AVLU_AGAC` (:504), `hayat_yakin.gd` `TARGET`/`WEIGHT` (:32–34). Çekiliş sonucu değişecekse yeni, ayrı tohumlu bir sayaç kullan.
3. **Ev duvarının ve damının tonu.** Bugün takılacak yer yok: `_mesh_for` (`sehir.gd:948`) türün bütün evlerine tek ağ verir, `_merge_groups` (:3859) onları birleştirir, uzak katman tek malzemeyle örtülür. **Anahtara (`"ev|v|tip"`) semt adı EKLENMEZ:** `key.split` ile okuyan yerler çok (`ev_model.gd`'de on yer, `evler.gd:751`, `sehir.gd:950, 974`). Ton örnek başınadır: birleşen ağda köşe rengi (`_merge_groups` ve uzak birleştirme, evin yerinden `mahalle()` → profil), MultiMesh'te örnek rengi. Duvarın MALZEMESİ (tuğladan sıvaya) yalnız kit evleriyle değişir (`semt_ev.gd`).
4. **LOD boşluğu** (kanıtlandı, `girdi/kare/kanit_lod_bosluk.jpg`). Üç neden bir arada: yakın ağ 48 m hücrenin merkezine 70 m'de biter; orta ağ 144 m hücrenin merkezine 70 m'de başlar; yakın hücre uzaklık yerdekinin üstüne yükseklik cezası (×1,5) eklenip 150 m'nin altındaysa kurulur (`_plan`), yani uçarken hiç kurulmayabilir. `visibility_parent` tek başına YETMEZ. Çözüm: yakına düşen orta katman da 48 m hücrede kurulur ve bir hücrenin ortası ancak **yakın eşi sahneye girince** gizlenir, yakın eş inince geri açılır (`_cell_up` / `_cell_down`). 48 m'lik orta hücre çizim sayısını büyütürse yalnız 0–216 m'de kullan, ötesi 144 m kalsın. Bu onarım bayraksız girer (yalnız çizim); sınaması "Kademe" maddesindeki uçuş dizisidir, önce/sonra kareleri konur.
5. **Beyaz yırtıklar**: kara surunun iç dibinde (Blakherna, Kariye, Deuteron, Lykos, Studios) bembeyaz şeritler var, nedeni bilinmiyor. Kökünü bul ve kapat (bayraksız).
6. **Boş arsa** (`--semt-arsa`): Haliç suru içinde eserlerin çevresindeki `r + 4` m daireler ev kurulmasını engelliyor (`_sehir_dokusu_v2`, `sehir.gd:3503–3520`; neden tahmin, önce doğrula). O daireleri küçültmek sokak ağını ve komşu evleri kaydırabilir: küçültme yerine boş yere AYRI, kendi tohumlu yeni yapı listesi kur (`silinen=0 degisen=0`). Açılan yeri S2 doldurur.
7. **Yer düzeltmeleri** (`--semt-yer`): Mese'nin üç kesimi (doğu çarşı · orta harap revak · batı kolları boş yol), batı semtlerinin yoğunluğu 0,60 → 0,20–0,25, Mokios alanı yapının yerine (386 m ayrı), Langa (322 m), Bukoleon (347 m), Kontoskalion limanı (264 m), köyler: Kandilli (6720, 7120), Kosmidion (−3881, 4326), Kasımpaşa (−1150, 2560), Haydarpaşa (3500, −1300), Anadolu Hisarı (7340, 8170), Ortaköy 150 m kuzeye, Arnavutköy 80 m batıya. Kapıların yeri sokak ağını değiştirir: **taşıma**, `kanca.md`'ye not düş.
8. **`enabled` tuzağı** (`sehir.gd:832`, `:1475`): aynı bölüm, önce v2'li bölüm oynandıysa başka evle açılıyor. Oturum sırasından bağımsız yap ve hangi hâli seçtiğini yaz (varsayılan: v2 bölümünden çıkarken geri kapanır; hep açık tutmak ev çarpışmasını değiştirir, ana oturumun kararıdır).
9. **Eski dünyanın uzak şehri** (ordugâh, Galata, Haliç ve Ayasofya bölümlerinin ufku; bugün kimsenin değil): `Landmarks1453.skyline` (`landmarks1453.gd:907`; yedi yarım küre tepe, kutu evler) yerine S3'ün pişirdiği **yedi tepe silueti** bağlanır (≤ 1 çizim; `free` ve `keep` süzgeci aynen kalır: bölümün kendi alanı kesilir). `_quay` (:585), `_harbor` (:534), `_cistern` (:274) ve öbür küçük eserler `semt_eski` ile yeni parçayı alır. `_city_east` ve `_porticoes` S2'nindir (`horn_world.gd`).

## Kol A · ikinci iş: şehir dalgası (evler ve sokak zemini)
P6'nın `docs/_kanit_ist3d/YAYILMA_PLANI.md` dalga 3'ü (`sehir` bayrağı: `_mesh_for` kapısından kit evleri, sokak modülleri) bu paketle sana geçer; plan aynen uygulanır, kodu `semt/semt_ev.gd`'de durur. Başlamadan P6'nın dalına bak: bu dalgaya başlamışsa üstüne kur, ikinci kez yazma. P6 cadde, kara suru ve kişilerde kalır.
- **Kapı:** P4'ten tek ev iki kör gözde ≥ 8 almadan ev çoğaltılmaz. O güne dek göz hizası kareleri bu yüzden 8 alamayabilir; tepeden kareler, bostan, meydan, anıt çevresi ve boş alanlar ilerler. `durum.md`'de "eve bağlı" diye ayır.
- **Yakın ev payı sayıyla bölündü** (P4 ile P15'in yazısında aynı): yakın kademe (k0) yalnız en çok kullanılan 100 tür; ≤ 45'i P15'in, ≤ 55'i P4'ün. Öbür türlerin evi en yakın türün ölçeklenmiş hâliyle çizilir; yüz farkı 15 cm'yi aşarsa o tür listeye alınır, en az kullanılan çıkar.
- Kit eksikse ev tek tek değil, **tür olarak** eski hâline düşer; aynı sokakta iki dil görünmesin diye bir semt ancak kendi türlerinin hepsi hazırsa açılır.
- `hayat_veri.gd:347–445` kandil, çamaşır ve pencere ışığını evin yüzüne göre koyar: kit evine `cephe_z` ve `ust_y` ver, yoksa havada kalır. Kit sürümü önbellek imzalarına 1a'nın 3. maddesiyle girer.
- Şehir ölçeğinde kapanma haritası (`ist_dunya`) yok; yalnız 31o'nunki var. Onsuz dar sokak kararmaz: en çok bir 2048² doku, hesapla ve dene.

## Kol B: semtler
### Kimlik (ayırt edilme sınavında eleştirmene verilen tablo)
Beş işaret: **siluet · duvar ve çatı · zemin · meslek ve insan · bitki.**

| Semt | Kimlik |
|---|---|
| Saray mahallesi (hub: avlu, kançılarya, meydan, cadde) | tuğla-mermer kemerli alçak saray cephesi, damında ordu çadırı · onarımlı, yamalı taş-tuğla · yıpranmış avlu döşemesi, cadde tezgâhları · kâtip, dilekçe bekleyen halk, nöbetçi · tek yaşlı servi, asma |
| Romanos kapısı içi ve cadde | surun iki kulesi arasında kapı ağzı · iri sur taşı, yaslanmış baraka · çiğnenmiş toprak, gülle izi · zırh onaran, ok ve su dağıtan, yaralı taşıyan; Ceneviz ve kartallı sancak · bitki yok |
| Sur içi meydanı (42b) | iç surun 20 m gerisinde talim meydanı, ardında alçak köy damları · kerpiç, bez barınak · sıkışmış toprak, samanlı köşe · talim yapan gönüllü, okçu hedefi · seyrek ot, tek dut |
| Lykos vadisi (köy, bostan, bağ, harabe, manastır, mezarlık) | çukurda kıvrılan dere, ufukta kırık sur dişleri ve yarık kapı (Pempton) · tek kat kerpiç köy evi, harap küçük kilise · ıslak kara toprak, tarh ve ark · bostancı, taş taşıyan köylü · omca sıraları, incir, kamış |
| Deuteron ve sur dibi | sur silueti altında açık yamaç, tek tek tuğla harabe · bez barınak, saman dam · buğday tarlası, araba izi · mülteci aile, su taşıyan asker · yeşil ekin, badem |
| Ayasofya çevresi ve Patrikhane | minaresiz dev kurşun kubbe · kireçli açık sıva, kiliseye yapışık baraka · yıpranmış mermer plak · mumcu, ikonacı, dilenci, keşiş · servi |
| Meydan (Ayasofya önü) | narteks cephesi ve yarım kalmış atrium revakı · kızıl tuğla, mermer söve · geniş mermer döşeme, otlu derz · ayin alayı, güvercin · bitki yok |
| Augustaion, Milion, Khalke, Zeuksippos | tek dev sütunda bronz atlı, dört kemerli kırık Milion · sökülmüş mermer, çıplak tuğla · yarısı bostan olmuş taş meydan, boş heykel kaideleri, köşede yere açılan sarnıç merdiveni (Yerebatan'ın ağzı) · seyrek geçen, taş toplayan, kovayla su çeken · otlar, incir |
| Akropolis bahçeleri (Sarayburnu) | iki denizi gören boş yeşil burun, beyaz kırık sütun · ev yok, taraça duvarı · çayır ve taş set · nöbetçi ateşi, çoban · zeytinlik ve servi dizisi |
| Mangana | yıkık silah deposunun kemerleri, manastır duvarı · isli taş, çökük tonoz · moloz ve ot · nöbetçi, birkaç İtalyan asker · defne, sarmaşık |
| Arkadianai, Ahırkapı, Hodegon | denize inen dik basamaklı sokak, deniz surunun üstünden ufuk · dar taş ev, surda gömülü sütun gövdeleri · taş basamak · ayazma kuyruğu, seyis · kapari, incir |
| Hipodrom | uzun boş çayır ve üç ayrı sütun (dikili taş, tunç yılanlı, çıplak örme) · taşı sökülmüş tribün · ot ve patika · koyun güden çoban, top oynayan çocuk · papatya, ot |
| Büyük Saray harabeleri | teras teras tuğla tonoz ağızları · çatısız salon, mozaik kırığı · moloz, taş arabası izi · taş söken işçi, tek nöbetçi · incir, sarmaşık her yerde |
| Chalkoprateia | dar sokakta ocak kıvılcımı, sokak ortasında sarnıç ağzı · isli duvar, geniş dükkân ağzı · kararmış taş · bakırcı, asılı kazan ve kandil · bitki yok |
| Mese, doğu kesimi (Milion–Tauri) | düz geniş cadde, iki yanda gölgeli revak, ucunda sütun · sütun arası örülmüş dükkân, renkli tente · iri mermer plak · ekmekçi, sarraf, kasap, aktar · bitki yok |
| Mese, orta kesim (Tauri–Bous) | revakın yalnız sütunları kalmış geniş yol · arada bostan duvarı ve yıkıntı · kırık plak, kenarı toprak · araba, katır, kapalı dükkân · çınar |
| Konstantin Forumu | yuvarlak meydanda demir çemberli koyu kırmızı sütun, tepede haç · iki katlı revakın yarısı · halka döşeme · dua eden kalabalık, mumcu, kürkçü · bitki yok |
| Tauri (Theodosius Forumu, Anemodoulion) | damla desenli dev kırık sütunlar ve kabartmalı sütun, arkada su kemeri · devrik mermer bloklar · geniş boş çayırlaşmış meydan · hayvan pazarı, yalak · ot, tek çınar |
| Philadelphion ve Kapitolion | yolun çatalında dört ayaklı takın iki ayağı, boş porfir kaide · küçük han · iki yöne ayrılan taş yol · yön soran kervan, hancı · dut |
| Amastrianon | alçak kırık heykel kaideleri · ahşap çit, saman yığını · çamur · direğe bağlı atlar, celep · bitki yok |

### Yer ve iş (eleştirmene verilmez)
| Semt | Yer (gerçek e, n; hub'larda dünya) | Bugün kuran | Alınacak parça | Görünüş | Sıra |
|---|---|---|---|---|---|
| Saray mahallesi | v2 dünya (−1240, −296), 64 × 70 m | `byz_city.gd:762–1909, 2203`; uzak eşi `:363`, `sehir.gd:2468` | P15 #1, 2, 5; P12 tekfur dili | 6b 7b 10h 13 23 24 yürünür; gece 10h | 1 |
| Romanos içi | v2 dünya (−1660, −296) | `byz_city.gd:2016–2202`, `sur_set_hub.gd` | P2, P3, P5, P15 #9 | 6b 7b 8y 10h 12b 31o, 26 | 2 |
| Lykos; Pempton ve 4. Askerî Kapı'nın içi | e −4875…−3500, n 300…2400; Pempton (−4199, 1823), 4. Askerî Kapı (−4866, 358) | `geo.gd:425–540`, `sokak.gd:2022` | P16 #1–4, 11; P15 #4, 9, 10; P17-E Pempton | 8y, 10h, 12b, 31o; kalkıştan ilk 350 m | 3 |
| Deuteron, sur dibi (Deuteron) | (−3813, 1038) | genel | P16 #2, 4, 12; P15 #9 | hub ardı 25–100 m | 4 |
| Ayasofya, Meydan, Augustaion; **Yerebatan'ın yer üstü ağzı** | (−64, 159); (−60, −95); Milion (−250, −25); Yerebatan (−185, −56), eski dünya `cistern` (−590, −1378) | `sehir.gd:1905–2077`, `byz_city.gd:885–1109`, `hipodrom_aug.gd`, `hipodrom_saray.gd`, `landmarks1453.gd:274` | P12, P17-A, P15 #2, 6 (sarnıç merdiveni), 8 | 24 25 26 31o 44b yürünür; 7, 11 konma | 5 |
| 42b meydanı | iç surun 20 m içi | şehir YOK (`sur_set_sahne.gd:10, 279`) | P16 #12, 10; P15 #9 | 42b yürünür, sabah | 6 |
| Mese doğu, Konstantin, Tauri, Philadelphion, Amastrianon | (−756, −11) … (−2370, 100) | `forumlar.gd:172–824` | P15 #5, 8; P12 sütunları; P17-C | 7, 11 uçuş ve konma | 7 |
| Hipodrom (Binbirdirek ve Theodosius sarnıcının ağzı kenarında), Büyük Saray, **Nea** | (−400, −300); (−90, −400); Binbirdirek (−470, −122); Theodosius sarnıcı (−622, −145); Nea `hipodrom_saray.gd:259` | `hipodrom*.gd` | P12; P16 #4; P17-B Nea; P15 #6 | 7, 11; 24, 25 arkası | 8 |
| Akropolis, Mangana, Arkadianai (kapılarıyla), Chalkoprateia, Mese orta | (380, 420); (232, 757); (397, −126); (−527, 446); (−1900, 520)–(−2705, −11) | genel, `marmara_kiyi.gd:132` | P16 #4, 9; P15 #2, 7 | 7, 11; denizden | 9 |

**Kapılar** (yeri oyundaki yeridir, taşınmaz; biçim P16 #9'un üç küçük deniz kapısı a tek kemer, b lentolu, c örülmüş; iz sütunu ilk satır dışında `[tahmin]`: dayanak bulunmazsa sade kalır):

| Kapı | Gerçek (e, n), oyunda | Biçim ve iz | Öbek |
|---|---|---|---|
| Aziz Romanos | (−4837, 889) | P3 (bitti) | Romanos |
| Pempton (Sulukule) | (−4199, 1823) | P17-E; gülle yarası, onarım kerestesi | Lykos |
| 4. Askerî Kapı | (−4866, 358) | c; duvarla kapalı | Lykos |
| Doğu Kapısı (Ag. Barbara) | (518, 301) | a; iki yanında mermer kule yüzü | Mangana |
| Değirmenkapı | (462, −145) | b; önünde değirmen taşı | Mangana |
| Demirkapı | (347, −304) | a; demir kaplı kanat | Arkadianai |
| Balıkhane | (195, −443) | b; ağ ve sepet | Arkadianai |
| Ahırkapı | (−15, −661) | P17-C | Arkadianai |

Bitişik küçük adlar da senindir: Konstantin Forumu bostanı · Tauri manastırı ve harabeleri · Deuteron bostanı ve harabeleri · deniz suru dibi (Arkadianai, Mangana) · Lykos'un altı alt adı · Semt adaları kuralı (`_ada` geo.gd:539: her ada kendi semtinin ağacını ve taşını taşır) · kapalı sarnıçların ağızları (**iç mekân F2'nin**: Yerebatan'ın içi 44. bölümün `cistern.gd`'sidir, dokunma).

**Surun önü (Mesoteikhion, hendek, ova) senin değildir:** kara surunun ova yüzü P13'ün, ordugâh F1'in; ikisi de bekliyor. Sen surun şehir yanından sorumlusun.

### Eski dünyada görünürlük
- **Ordugâh bölümleri (6a 9 10 10b 10z 13 16 24o 25 43o) ve menzilleri şehri yalnız ufukta görür:** 1b-9'daki siluetle. Kabule bu bölümlerden bir ufuk karesi girer (43o'nun ovası, gündüz).
- **Üçüncü bir Kız Kulesi, Galata ve zincir** `city_panorama.gd`'dedir (`_bosphorus` :1000). Onu kuran iki yer var: `camp_day.gd:1167` (yalnız `in_world` kapalıyken) ve `byz_city.gd:1716` (yalnız `part == "all"`; ağaçta bu değeri veren bölüm bulunamadı). Bugün hiçbir bölümde görünmüyor olabilir (tahmin): bir sayaç satırıyla ölç. Görünüyorsa kule P12'nin parçasını, Galata P14'ün k2'sini alır, çarpışma silindiri kalır; görünmüyorsa dokunma, `durum.md`'ye yaz.
- **Ayasofya bölümleri (24 ikinci yarı, 25, 26, 31o sonu, 44b; bölge "byz_aya")** eski dünyadadır: yeni meydan orada görünmez. Önce `semt_eski` ile aynı parçaları diz. Bölümleri v2'ye taşımak (`baglama.gd` `donusum()`; alan 64 × 76 m ister, ayrılan 55 × 50: `sehir.gd:2884`) ayrı bir deneme bayrağıdır (`--semt=ayasofya_v2`), beş bölümün otomatik koşusu geçmeden önerilmez.
- **42b**: şehir hiç kurulmuyor. Kendi küçük kurucunu yaz (`ozel_surici42b.gd`); `sur_set_sahne.gd`'de gereken tek satır P6'dan istenir (`istek.md` → `P6:`).
- **26 caddesi** `fallen_city.gd`'dir, P6'nındır; 140 ilkel siluet evin yerine senin uzak ağını önerir, `istek.md`'ye yazarsın.
- `byz_city.gd`, `city_houses.gd`: **`wip/birlesik44` dalı bu iki dosyayı da değiştiriyor.** İçine en az satır koy: her işlevin başına tek kanca satırı, yeni kod yeni dosyada.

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
- Kamera yerleri ilk turda `docs/_kanit_semt/s1/kamera.json`'a yazılır ve değişmez. Araç başlangıcı: `girdi/arac/semt_kare.gd` (yolları uyarlanır; her semt için oyunu yeniden açmaz, listedeki bütün kameraları sırayla gezer). Ad: `<semt>_<g1|g2|t60|bolumNN>_<gunduz|aksam|gece>.jpg`.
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
- Türkçe çalış ve yaz. Soru sorma; kararı bu yazının ilkesiyle ver, `docs/_kanit_semt/s1/durum.md`'ye yaz (UTC saat · ne bitti · A/B puanı · hâlâ kötü olan). Sahte ölçüm yazma; ölçmediğini "ölçülmedi" diye yaz.
- Sık kaydet ve gönder, yalnız kendi dalına. Kanıt kareleri `docs/_kanit_semt/s1/`: yalnız önceki en iyi tur ve son tur, toplam ≤ 60 MB, JPG; ara kareler gönderilmez.
- Yardımcı ajan serbest: aynı anda en çok 4, hepsi Opus 5.6; aynı dosyaya iki ajan yazmaz. Önerilen bölüşme: ajan başına 3–5 komşu semt, her semt kendi `ozel_<ad>.gd` dosyasında.
- `[bilgi]` ve `[tahmin]` etiketli kimlik işareti yapılmadan önce yazılı kaynakta aranır; bulunmazsa sade tutulur ve `durum.md`'ye "dayanak bulunamadı" yazılır.
- Bitince son satır `<KOD>: BİTTİ` ya da `<KOD>: KALAN <semtler, puanlarıyla>`.

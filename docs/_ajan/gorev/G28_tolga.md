**BU GÖREV ONAYLIDIR. Onay ya da soru beklemeden HEMEN başla, sonuna kadar kendi başına çalış, bitince rapor ver. Kimseye soru sorma; takılırsan bulduğunu rapora yaz ve en iyi kararla devam et. Dal oluşturmak, her adımda kaydetmek ve yalnız kendi dalına (`wip/tolga28`) göndermek önceden onaylıdır.**

# G28 (Opus): Tolga'nın birinci şahıs kolları, eşyaları, top doldurma ve mini oyunlar gerçek modellerle

Depo: `TradersEntertainment/nothistorygame` (yerelde klonla). Taban: **`wip/ist2-birlesik` 625edc72c** (0.99.135 + G27'nin bütün kayıtları: parmaklar, rahat el, kavrama, kalibrasyon aracı ve tablosu + G26b mekânları). Kendi dalın: `wip/tolga28` (tabandan aç, yalnız buraya gönder). Godot 4.4.1'i kendin kur (başsız; `--import`, sonra `res://tests/parse_check.tscn`).

## Neden
- Sahibinin isteği (1 Aralık): "Tolga'nın eşyaları, top doldurma oyunları vs, oralarda hep gerçek görüntü gibi olsun istiyorum; her şey artık Tripo sayesinde."
- Bugün oyuncunun gördüğü her şey ilkel parçalardan:
  - Birinci şahıs el `HandRig` (`scripts/player/hand_rig.gd`): kutu avuç, kapsül parmaklar, eşyaya göre elle yazılmış tutuş tablosu (`GRIPS`). Sol el `free_rig` aynısı (`player.gd:1641`).
  - `Items.build(id)` (`scripts/level/items.gd:88`): garajın 10 eşyası (telefon, çakmak, kitap, leblebi, powerbank, bant, termos, selfie çubuğu, kolonya, küp) ve cepteki 3 eşya (yedek fes, misafir izni, tezkire) `Props` kutu ve silindirleri. `bureau_camera`, `camera_print`, `open_book` da öyle.
  - Telsiz-Kumanda (`player.gd:1800` `_build_hand`), Nihat'ın kimlik kartı (`show_badge`) ve tarayıcısı (`_build_scanner`).
  - Top doldurma (`scripts/combat/cannon_crew.gd`): barut, tapa ve gülle `_item_mesh` (`:970`) silindir ve küre; harbi `_rammer_mesh` (`:986`) iki silindir; malzeme yığınları `_spawn_supply` (`:993`).
  - Oyuncunun üçüncü şahıs modeli (`_me_person`, `player.gd:2039`: ayna, fotoğraf kipi) ve yalnız gölge atan gövde (`scripts/player/shadow_body.gd`: 14 kemikli ~450 üçgen) prosedürel.
  - Oyuncunun kılıcı `Blades.kilij/spathion` (`duel.gd:868,879,1442,1449`).

## Girdiler (benden, paket dalı `wip/gkadro-paket`; başlarken `git fetch`, son hâlini birleştir; izlenmeyen `.uid` çakışırsa yalnız çakışan yerel `.uid`'leri sil)
- Kadro (parmaklı, 83 kemik): `tolga`, `hikmet`, `nihat` ve Tolga'nın üç kıyafeti `tolga_fessiz`, `tolga_pijama`, `tolga_kaftan` (yüzü Tolga'nın çiziminden, aynı adam). `kadro_katalog.json`'daki `parmak` bayraklarına bak.
- Eşya (`assets/models/g/esya/`, `esya_katalog.json`): garaj ve cep eşyalarının hepsi (`esya_telefon`, `esya_cakmak`, `esya_kitap`, `esya_leblebi`, `esya_powerbank`, `esya_koli_bandi`, `esya_termos`, `esya_selfie_cubugu`, `esya_kolonya`, `esya_zaman_kupu`, `esya_yedek_fes`, `esya_misafir_karti`, `esya_tezkire`), top doldurma (`esya_barut_torbasi`, `esya_tapa`, `esya_gulle`, `esya_harbi`, `esya_barut_kepcesi`, `esya_fitil_cubugu`, `esya_mesale`, `esya_fitilli_tufek`), ayrıca `esya_telsiz_kumanda`, `esya_fotograf_makinesi`, `esya_ok`, `esya_nisan_hedefi`, `esya_kazan`, `esya_mangala`, `esya_mangala_tasi`, `esya_kayik_kuregi`, `esya_kova`, `esya_sepet`, `esya_mektup`, `esya_kartvizit`, `esya_fener`, `esya_el_feneri`.
- Silah (`assets/models/g/silah/`): `silah_kilic` (balçaklı kilij), `silah_kilic_kin`, `silah_spathion`, `silah_yay`, `silah_sadak`, kalkanlar.
- Seri (`assets/models/g/seri/`): `sahi_top`, `barut_fici`, `fici`, `gulle_yigini`.
- G27'den: kalibrasyon aracı ve tablosu (kabza merkezi, uzun eksen, uç yönü, gerçek boy, kabza yarıçapı), kıvırma ekseni, başparmak IK, iki el kavrama.

## Hedef
1. **Birinci şahıs kollar (en önemli).**
   - El ve kol, oynanan karakterin kendi Tripo modelinden gelir: Tolga (o anki kıyafeti: fesli, fessiz, pijama, kaftan), Hikmet, Nihat. Kol ve kollukta doku, kıyafetle aynı; avuç ve parmaklar gerçek.
   - Model yalnız kol ve el olarak çizilir (gövde, baş ve bacaklar birinci şahısta görünmez; ağırlığı kol kemiklerinde olan köşeler; kesik kenar kamera görüşünde kalmaz).
   - `HandRig`'in arayüzü (`pose`, `press`, `curl`, `attach`, `restyle`) ve kamera yerleşimi (`_hand_base`) aynı kalır; çağıranlar değişmez. İçi yeni kollara bağlanır. Sol el (`free_rig`, tutunma ve taşıma) aynısı.
   - Her eşyanın tutuşu G27'nin kalibrasyonu ve kavramasıyla: parmaklar eşyayı sarar, başparmak IK, eşya avuçta oturur (iç içe yok, havada yok). Basma (`press`: çakmak, telefon, deklanşör) başparmak ya da işaret parmağıyla.
   - Yürüme, koşu, zıplama, tırmanma ve taşıma sırasında kol salınımı bugünkü his kuralıyla (`hareket_his.gd`, `carry.gd`).
2. **Eşyalar gerçek modelle.**
   - `Items.build(id)` aynı kimliklerle Tripo modelini döndürür (ölçek ve eksen kalibrasyondan). `hit_size`, `name_key`, `comment_key`, `CHAPTER_HOLD` aynı.
   - Eşyadaki yazılar (Büro makinesindeki "Z-0", "ZAMAN BÜROSU"; tezkire, misafir izni) bugünkü `Props.label` yazılarıyla modelin yüzeyine oturtulur. Tripo modelinde yazı yok.
   - Açılan kitap (`open_book`, `flip_pages`) ve baskı (`camera_print`): model kapağın dokusu ve rengiyle uyumlu; sayfa çevirme aynı kalır.
   - Telsiz-Kumanda `esya_telsiz_kumanda`; Büro makinesi `esya_fotograf_makinesi`.
3. **Top doldurma (mini oyunların en önemlisi).**
   - Barut torbası, tapa, gülle, harbi, barut kepçesi, fitil çubuğu ve meşale gerçek modelle. Gülle iki elle ve ağır taşınır (bugünkü `speed_mult` 0,6). Harbi iki elle, sıkıştırma vuruşlarında eller sapta kayar.
   - Malzeme yığınları: barut fıçısı, gülle yığını, tapa sepeti modelle; yere oturur.
   - Top modeli (`sahi_top` ya da bölümün topu) bölümde prosedürelse ve oranı tutuyorsa modelle (namlu ağzı, falya, kundak bugünkü noktalarda kalır). Tutmuyorsa rapora "model iste".
   - NPC top mürettebatının aletleri G27'nin işi (`_crew_tool` → `Items.attach_tool`); sen yalnız oyuncunun elindekiler ve sahnedeki malzemeler.
   - `GunDrill` arayüzü, adımlar, denge ve süreler aynı.
4. **Öteki mini oyunlar ve el işleri:**
   - Okçuluk (`minigame_archery.gd`, Hasan'la): yay `silah_yay` sol elde, ok `esya_ok` sağ elde, hedef `esya_nisan_hedefi`, sadak.
   - Kadri'nin kazanı: `esya_kazan`. Mangala (Konstantinos'la): `esya_mangala` tahtası + `esya_mangala_tasi` taşları (MultiMesh), taşlar çukurlara oturur.
   - Kayık küreği (Bölüm 17, `row_meter`): `esya_kayik_kuregi` iki elde. Pazarlık: şarap fıçısı `fici`.
   - Fitilli tüfek (Bölüm 20): `esya_fitilli_tufek` nişanda omuzda, iki elle.
   - Taşıma (`Carry`): kova, sepet, fener, mektup modelle.
5. **Oyuncunun kılıcı:** `Blades.kilij/spathion` oyuncu için `silah_kilic`/`silah_spathion` modeli, gerçek boy, G27 kavramasıyla. Düello vuruşları, isabet ve çarpışma kutuları aynı.
6. **Oyuncunun üçüncü şahıs modeli ve gölgesi:**
   - `_me_person` (ayna, fotoğraf kipi, oyuncunun kendini gördüğü ara sahneler): kıyafete göre Tripo modeli (fesli, fessiz, pijama, kaftan; Hikmet, Nihat).
   - `ShadowBody`: aynı modeli yalnız gölge atacak biçimde kullan (kollar eldeki eşyaya uzansın). Kare maliyeti bugünkünden belirgin büyükse eskisi kalır ve rapora ölçüm yazılır.
7. **Anahtar:** hepsi aynı ayarın arkasında: `GDeri.acik()` (Ayarlar → "Yeni karakter modelleri (deneme)"). Kapalıyken bugünkü yol bit bit aynı. Varsayılanı açma; bu karar benim.

## Dışında
- NPC'lerin elleri, eşyaları ve dövüşü G27'nin. Dokunma: `scripts/npc/`, `Items.attach_tool/tool_model/_tool_pose/_two_hands/_grip2_point`, `Soldier`, `Assault`, `WaveRunner`, `Duelist`, `Melee`.
- Surlar, mekânlar ve şehir evleri G26b/G29'un. Dokunma: `scripts/world/`, `level/` dünya kurucuları, `gmodel*.gd`, `gorsel_dil.gd`.
- `assets/models/g/` altında üretim ya da değişiklik yok; modeller benden gelir ("model iste" satırı).
- Replik, ses, müzik, denge ve bölüm akışı değişmez.

## Kanıt (tam boy kareler, `docs/_kanit_tolga28/kare/`)
- Her eşya: oyuncunun gerçek bakışı (1920×1080), dinlenme ve kullanma anı; önce/sonra aynı karede.
- Top doldurma: her adım (barut, tapa, gülle, sıkıştırma, nişan, ateş), iki bölümde.
- Her mini oyun: oyunun anı + birinci şahıs el.
- Ayna ve fotoğraf kipi: dört Tolga kıyafeti, Hikmet, Nihat. Gölge: güneşte yürürken ve eşya tutarken.
- `sahip_*`: sahibine gösterilecek 10 kare.

## Testler (hepsi rapora, çıktılarıyla)
- Parse PASS.
- Bütün bölümler ×2, iki kipte (`GDERI=0` ve `GDERI=1`): `tests/run_tests.sh`, `MAXFPS=20`, dört parça. Fail 0, denetim 0 (eldeki eşya denetimleri, `VISAUDIT`, `KAVRAMAAUDIT` dahil).
- Top doldurma bölümleri (17o, 18b, 20o, 28o, 32o, 33o, 34o, arena) bütün çeşitleriyle ×2, iki kipte. Mini oyun bölümleri ×2.
- Başarım: birinci şahıs kol derisi + gölge modelinin kare maliyeti önce|sonra; yükleme süresi; YUKLEMEAUDIT_KESIN 0.

## Kurallar
- GÖRSEL İNDİRİM YASAK; KUTU YASAĞI; HAVADA DURAN HİÇBİR ŞEY OLMAZ; TEK GÖRSEL DİL.
- **Yasaklar:**
  - oturum, zamanlayıcı, bildirim ve ajan açma araçları; `pkill`/`killall` (yalnız `kill <pid>`); ses üretimi; PR;
  - `main`'e ya da başka dala gönderim;
  - görev dışı dosya düzenleme;
  - izin istemi doğuran komutlar; `.git/` ya da `.gitignore` yazma; `git config`; `git clean`; `sudo` (apt-get dışında); `rm/mv/cp -r` hedefinde kabuk değişkeni; `bash -c` ve `until`/`while`-`sleep` döngüleri;
  - denetim susturma.

## Fazlar (her biri `docs/_kanit_tolga28/durum.md`'de `## Faz X: TAMAM`, kaydet ve gönder)
- A: birinci şahıs kollar (bütün kıyafetler) + garaj ve cep eşyaları + Telsiz-Kumanda + Büro makinesi + kitap.
- B: top doldurma + fitilli tüfek + oyuncunun kılıcı.
- C: mini oyunlar (okçuluk, kazan, mangala, kürek, pazarlık) + taşıma eşyaları.
- D: ayna, fotoğraf kipi, gölge + tam doğrulama + rapor. Rapor bitince durum.md'nin İLK satırı `# G28 durum: BİTTİ`.

## Rapor (`docs/_kanit_tolga28/rapor.md`)
1. Hedef tablosu.
2. Eşya → model → tutuş tablosu (kare).
3. Testler.
4. Başarım ve yükleme.
5. Hâlâ kötü olanlar.
6. "Model iste" ve "animasyon iste" listeleri.

## Süre
2–3 gün.

## DÜZELTMELER (danışman incelemesi, kod okuması; yukarıdakilerle çelişirse bunlar geçerli)

Kanıtlar `/home/user/nothistorygame` (`wip/ist2-birlesik`, fae8e091f) ve `/root/is/kadro_paket/assets/models/g/` içindendir; yollar depo köküne göredir. Hiçbir şey çalıştırılmadı; hepsi kod ve dosya okumasıdır.

### A. Taban, anahtar, paket

**1. Satır numaraları ve taban kayacak.**
- Sorun: G25b bu dalda birleşmemiş (`origin/wip/karakter25b` HEAD'in atası değil); G27 de yok. Yazıdaki satırlar bugünkü dala göre: `_build_hand` `player.gd:1803` (yazıda 1800), `_me_person` `:2038` (yazıda 2039); ötekiler tutuyor (`items.gd:88`, `cannon_crew.gd:970/986/993`, `duel.gd:868/879/1442/1449`, `player.gd:2311/2620`).
- Düzeltme: Yürütücü satıra değil işlev adına gitsin. İlk iş olarak tabanda işlev adlarını `grep` ile doğrulayıp `durum.md`'ye yazsın.

**2. `GDeri.acik()` bu adla çağrılamaz; Ayarlar'da böyle bir anahtar yok.**
- Sorun: `scripts/npc/g_deri.gd` `class_name` taşımıyor (`:1`; 25b'de de öyle). `person.gd:122` onu `preload` ile alıyor.
- Sorun: `acik()` yalnız `GDERI` ortam değişkenine ve `--gderi=` argümanına bakıyor, sonucu statik `_etkin`'de saklıyor (`g_deri.gd:123-136`).
- Sorun: "Yeni karakter modelleri (deneme)" metni `scripts/ui`, `scripts/autoload`, `i18n` içinde yok; 25b'de de yok.
- Düzeltme: Oyuncu tarafında `const GDeri_ := preload("res://scripts/npc/g_deri.gd")` ve `GDeri_.acik()` kullanılır. Ayar satırı yazıdan çıkarılır ya da KARAR 1'e göre eklenir.
- Düzeltme: Anahtar süreç boyunca sabittir; önce/sonra kareleri iki ayrı koşudan alınır.

**3. Yazının saydığı modellerin bir kısmı pakette yok.**
- Sorun: Kadroda yalnız `tolga`, `hikmet`, `nihat` var. `tolga_fessiz`, `tolga_pijama`, `tolga_kaftan` ne yerel pakette ne `origin/wip/gkadro-paket`'te (ed3774bb) var.
- Sorun: Eşya kataloğunda (47 eşya + 2 silah) şunlar yok: `esya_telsiz_kumanda`, `esya_fotograf_makinesi`, `esya_ok`, `esya_nisan_hedefi`, `esya_kazan`, `esya_mangala`, `esya_mangala_tasi`, `esya_kayik_kuregi`.
- Sorun: `esya_kurek` kayık küreği değil, demir bel küreği (istem: "An iron spade shovel").
- Sorun: Nihat'ın Paradoks Tarayıcısı, kimlik kartı, `show_prop`'un çoğu türü ve "tapa sepeti" için model yok. `seri/kazan.glb` depoda var.
- Düzeltme: Başlarken paket kataloğu ile yazıdaki liste karşılaştırılır; eksikler `durum.md`'ye "model iste" diye yazılır. Eksik modelin eşyası prosedürel kalır. `esya_kurek` kürek yerine kullanılmaz.

**4. Bazı modeller oyundaki eşyayla aynı şey değil.**
- Sorun: Oyundaki eşya ile modelin istemi çelişiyor:

| Oyunda | Kanıt | Model istemi |
|---|---|---|
| `cube`: Rubik küpü, katmanları döner | `items.gd:143-151`, `player.gd:2982-2987` | `esya_zaman_kupu`: tunç ve cam, mavi ışıklı aygıt |
| `guest_pass`: Theodoros'un mühürlü parşömeni | `items.gd:157-162` | `esya_misafir_karti`: plastik kartlık, mavi boyun askısı |
| `book`: mavi kapaklı lise tarih kitabı | `items.gd:98-101`, `open_book` `:195` | `esya_kitap`: pirinç köşeli eski deri kitap |
| `chickpeas`: "LEBLEBİ / ÇORUM" yazılı kese kâğıdı | `items.gd:102-121` | `esya_leblebi`: kâğıt külah |
| `tezkire`: açık kâğıt, tuğra ve satırlar | `items.gd:163-174` | `esya_tezkire`: kapalı, bağlı, boş |
| `lighter` kırmızı, `thermos` kırmızı (çanta rengi `COLORS` `:65-76`) | | çelik çakmak, çelik termos |
| `selfie`: ucunda koli bantlı eski kamera | `items.gd:130-138` | `esya_selfie_cubugu`: telefon kıskaçlı |

- Düzeltme: KARAR 2 çıkana dek bu yedi eşyada model takılmaz. Öbür eşyalar (telefon, powerbank, bant, kolonya, yedek fes) ilerler.

**5. Modeller eksene oturmuş gelmiyor.**
- Sorun: Katalog kutuları bazı modellerin eğik durduğunu gösteriyor: `esya_telefon` 0,26 × 1,0 × 0,45 (telefonun kalınlığı bu olamaz), `esya_harbi` 1,0 × 0,72 × 0,78 (istem 4 cm kalınlık diyor), `esya_kartvizit` 1,0 × 0,54 × 0,78, `esya_fitil_cubugu` 0,52 × 1,0 × 0,14.
- Düzeltme: Ölçek ve eksen kutudan değil köşelerin ana eksenlerinden bulunur (G27'nin `profil2.py` yolu). Telefonda ekran yüzü için düzlem oturtulur. Düzgün çıkmayan model rapora "model iste".

### B. Birinci şahıs kollar

**6. Asıl kalite riski: el modelinin ayrıntısı birinci şahıs için çok düşük.**
- Sorun: `tolga.glb` tek ağ, tek yüzey, 10 358 köşe, bütün gövdeye tek 1024×1024 JPEG (135 KB). Sağ elin parmak bölgesi 557 köşe (`kadro_katalog.json` `parmak.sag_kose`).
- Sorun: El kameradan 0,4 m ötede duruyor (`_hand_base`, `player.gd:62`) ve 1080p'de birkaç yüz piksel kaplıyor. Dokunun ele düşen payı bunun çok altında; bulanık ve köşeli çıkması beklenir (çıkarım).
- Düzeltme: Faz A'nın ilk işi tek kare olsun: Tolga'nın sağ kolu + telefon, oyuncunun gözünden 1920×1080, bugünkü elle yan yana. KARAR 3 bu kareye göre verilir. Kare kötüyse rapora "model iste: birinci şahıs kol" yazılır ve kalan faz A işi eşyalarla sürer.

**7. Model tek parça; "yalnız kol ve el" kendiliğinden olmaz.**
- Sorun: Tek yüzey olduğu için gövde gizlenemez. `Items`/`Props` içinde hazır bir kırpma yok. GDeri'nin etek kalıbı `scripts/npc/` içinde, yani yasak.
- Düzeltme: `scripts/player/` altında yeni dosyada, ağırlığı kol zincirinde (`Clavicle`/`Upperarm` ve altı, parmaklar, `Avuc`) olan üçgenlerden yeni `ArrayMesh` kurulur. Sonuç model ve kıyafet başına önbelleğe alınır. Kesik kenar omuzda kalır.
- Düzeltme: Ağa `extra_cull_margin` verilir (poz dinlenmeden çok uzak).

**8. Bugünkü el bir kol değil, kamera uzayında yüzen bir el; gerçek kol bu noktalara yetişmez.**
- Sorun: Omuz sahte ve sabit: `FREE_SHOULDER = (-0.2, -0.45, 0.12)` (`player.gd:1172`), sağda aynası (`:3226`).
- Sorun: `hold_both` eli x ±0,45, y −0,42…0,05, z −0,75…−0,3 kutusuna sıkıştırıyor (`:3212`). Köşe noktası omuza ~1,0 m; gerçek kol ~0,6 m + el (`shadow_body.gd` UARM 0,29, FARM 0,27).
- Düzeltme: Omuz sabit alınmaz, elin konumundan türetilir (yüzen omuz). Dirsek aşağı-geri hedeflenir. Kol uzatılmaz.

**9. Kameraya doğru uzanan kol ekranı kapatır; geniş açıda el büyür.**
- Sorun: `camera.near = 0.05` (`player.gd:172`). Görüş açısı ayarı 60–100° (`game_menu.gd:746`).
- Sorun: Kod bunu iki kez yaşamış: "Kenara yakın çizilen el (geniş açı) devleşiyordu" (`player.gd:1287`); "kameraya doğru uzansa ekranı kütük gibi kapatıyordu" (`handgun.gd:414`).
- Sorun: Telefon ve kitap tutuşunda el ekran ortasına kalkar (`hand_rig.gd:33-38`, `root`); önkol görüşe girer.
- Düzeltme: Kol kareleri 60°, 72° ve 100°'de alınır. Önkol yakın düzlemi kesiyorsa dirsek hedefi aşağı çekilir. Yakın düzlem ve oyuncunun görüş açısı değiştirilmez.

**10. Bilek dönüşü büküm kemiklerine dağıtılmazsa kolluk burulur.**
- Sorun: Tutuşlar arasında avuç 260° dönüyor: el sıkışma `z −80`, avuç yukarı `z 180` (`hand_rig.gd:26-51`). İskelette `ForearmTwist01/02` ve `UpperarmTwist01/02` var.
- Düzeltme: Bilek rulosu iki önkol büküm kemiğine paylaştırılır. Kanıt kareleri: telefon (avuç yukarı) ve termos (el sıkışma) arası geçiş.

**11. `HandRig` arayüzü yazıdaki beş işlevden geniş.**
- Sorun: Dışarıdan okunan alanlar: `palm` (`player.gd:1258,1435,1647,3165,3168,3194,3231`), `thumb[1]` (`:1835`; `press_red` `_thumb == null` ise döner, `:1892`), `socket` (`chapter22o.gd:641-642`), `grip` (`player.gd:3166`), `rig_override` ve `socket` (`tests/hand_gallery.gd`).
- Sorun: Sol el aynayla kurulu: `free_rig.scale = Vector3(-1, 1, 1)` (`player.gd:1644`). Gerçek sol kolda ayna olmaz.
- Düzeltme: `HandRig`'e dokunulmaz. `scripts/player/` altında `HandRig`'den türeyen yeni sınıf yazılır; `palm`, `socket`, `fingers`, `thumb` düğümleri görünmez hedef olarak kalır, kemikler onlardan sürülür. `player.gd`'de yalnız `HandRig.new` satırları anahtara göre dallanır. Kapalı yol böylece bit bit aynı kalır.

**12. Kol düğümü kameranın doğrudan çocuğu olursa `HELDAUDIT` düşer.**
- Sorun: `Hud._held_audit` kameranın görünür her çocuğunu sayar; yalnız `leg`, `hand`, `free_hand` ve `transient` metalılar muaf (`hud.gd:2494-2518`).
- Sorun: Ara sahne kamerasında gizleme yalnız kameranın altındaki ağlara uygulanır (`_vm_sync`, `player.gd:209-237`).
- Düzeltme: Kol ağları `hand` ve `free_hand` düğümlerinin altında durur (her kol kendi kırpılmış ağı). `hud.gd`'ye muafiyet eklenmez, `transient` metası kullanılmaz.

**13. Gölge, kontur ve ışık.**
- Sorun: Eldeki her şey gölge atmaz; gölgeyi `ShadowBody` atar (`player.gd:1623-1627`, `:2622-2625`). `chapter34o.gd:239` `free_hand` altındaki ağların gölgesini ayrıca kapatıyor.
- Sorun: Eldeki eşyaların konturu soyulur (`Props.strip_outlines`). GDeri malzemesi kontur ekler, gölge almaz, iki yüzlü çizer (`g_deri.gd:390-425`).
- Düzeltme: Kol ağları `cast_shadow = OFF`. Kol malzemesi GDeri kalıbının kontursuz kopyası olur (toon, `roughness 0.9`). Gölge alıp almayacağı kareyle seçilir ve rapora yazılır.

**14. Kıyafet değişimi yalnız pijamada haber veriyor.**
- Sorun: `set_pyjama` `restyle` çağırır (`player.gd:1582-1598`). Kaftan için kol rengi hiç değişmez (`_sleeve_color`, `:1601-1604`); kaftan değişimi yalnız `_last_kaftan`'da izlenir (`:259-267`).
- Sorun: Fes kolu değiştirmez; `tolga` ile `tolga_fessiz` kolları aynıdır.
- Düzeltme: Kol modeli anahtarı `hand_style | pyjama | kaftan` olur; fes anahtara girmez. Kaftan değişince kol yeniden kurulur. Pijama ve takım modelleri bölüm 1'de önceden yüklenir.

**15. Nihat'ta `HandRig` yok.**
- Sorun: `hand_style == "nihat"` iken `_build_scanner` çalışır ve `rig` null kalır (`player.gd:1809-1811`, `:1839-1856`). El bir top, başparmak bir silindir. `select_item` Tolga dışında hemen döner (`:2597`).
- Düzeltme: Nihat'ın kolu yeni sınıfla kurulur; tarayıcı prosedürel kalır ve `socket`'e takılır. `scanner_screen`, `_thumb`, `_red_light` alanları korunur. Tarayıcı ve kimlik kartı için "model iste".

**16. Yazıda geçmeyen başka birinci şahıs el ve kol parçaları var.**
- Sorun:
  - düelloda kılıcı tutan el bir top (`duel.gd:872`); kalkanı tutan el yok (`:877-883`);
  - fitilli tüfekte iki el top, önkollar silindir (`handgun.gd:153,157,179-190,410-427`);
  - tırmanmada ayrı bir el çifti (`traversal.gd:574-583`);
  - tekme bacağı (`player.gd:1908-1932`);
  - "iki el" kolluğu `BothSleeve` (`:3169-3176`) ve sol kolluk `FreeSleeve` (`:1612-1628`).
- Düzeltme: Düello ve tüfek elleri faz B'ye, tırmanma elleri faz A'ya alınır; hepsi aynı kol sınıfını kullanır. Model açıkken `BothSleeve` ve `FreeSleeve` kurulmaz. Bacak için KARAR 9.

**17. Kol salınımı `hareket_his.gd` ya da `carry.gd`'de değil.**
- Sorun: Salınım `player.gd` `_animate_hands` (`:1102-1167`) ve `_animate_free_hand` (`:1180-1261`) içinde; `hand` ve `free_hand` düğümlerine yazılır. `hareket_his.gd` yalnız `hava()` katsayısını verir; `Carry` yalnız `free_hold` yazar (`carry.gd:101-107`).
- Düzeltme: Bu iki işleve dokunulmaz. Yeni kol `hand`/`free_hand` dönüşümünü kare sonunda okur. `hand_gesture` tween'leri (`:2808-2872`) de aynı düğüme yazar.

**18. G27'nin kavraması oyuncuya doğrudan uymaz.**
- Sorun: G27 KARAR 1'e göre eşya Rig pivotunda kalır, el eşyaya gider; ölçüm GDeri'nin `_son()` içindedir. Oyuncuda Rig yok; eşya `socket`'e takılır (`hand_rig.gd:202-208`).
- Sorun: Kalibrasyon tablosu `scripts/npc/` altında olacak; G28'e yasak.
- Düzeltme: G27'den yalnız salt okunur parçalar alınır (kıvırma ekseni, yarıçaptan açı, başparmak sarma, kalibrasyon satırları). Çağrılabilir statik işlev değilse mantık `scripts/player/`'a kopyalanır ve rapora yazılır.
- Düzeltme: Oyuncuya özel satırlar `scripts/player/` altındaki ayrı tabloda tutulur. Parmak pozu tutuş değişince bir kez hesaplanır; her karede CCD yok.
- Düzeltme: `KAVRAMAAUDIT` oyuncu elini ölçmez. İstenirse `tests/hand_gallery.gd` genişletilerek ayrı ölçüm yapılır; yeni satır `run_tests.sh` süzgecine eklenir.

### C. Eşyalar

**19. `Items.build`'in döndürdüğü düğümün ölçüsü, kökeni ve ekseni değişemez.**
- Sorun: Çağıranlar eski ölçüye göre yazılmış:
  - tutuş tablosu `s`, `grip`, `rot` (`hand_rig.gd:26-51`);
  - `show_prop` ölçekleri 0,3/0,45/0,5 (`player.gd:2314`);
  - elden ele 0,6 (`handover.gd:97`, `chapter9.gd:933`, `chapter4.gd:446`, `chapter6.gd:1200,1566`, `chapter12.gd:298,516`), 0,8 (`chapter12.gd:509`);
  - garaj rafları ve `hit_size` (`garage.gd:705-714`);
  - eşyaya eklenen parçalar: çakmak alevi `(0, 0.24, 0)` (`player.gd:2957`), kese ağzı `(0, 0.23, 0)` (`:2902`), bant şeridi (`:3013`), powerbank ışığı (`:3020`), küp dönüşü (`:2986`);
  - telefon ekranı 0,14 × 0,26, `y = 0.0245` (`phone_screen.gd:37-48`).
- Sorun: Eşyalar bilerek gerçeğinden büyük (`items.gd:3`). Tripo modeli ortalanmış ve en uzun kenarı 1 birim.
- Düzeltme: Her model, eski prosedürel eşyanın kutusuna oturtulur: köken tabanda, aynı eksenler, aynı boyutlar. Düğüm adı `Item_<id>` kalır. Yazıdaki "ölçek kalibrasyondan" cümlesi bu anlama gelir; gerçek boy kullanılmaz.

**20. `Props.strip_outlines` dokulu malzemeyi düz renge çevirir ya da konturu hiç soymaz.**
- Sorun: İşlev `material_override`'da `next_pass` görürse malzemeyi yalnız `albedo_color` ile yeniden kurar (`props.gd:400-407`): doku gider.
- Sorun: `Props.model` konturu yüzey malzemesine koyar (`props.gd:807-832`); `strip_outlines` bunu görmez ve kontur elde kalır.
- Sorun: Çağrılar: `player.gd:2320,2383,2508,2621`, `chapter12.gd:300,513,518`, `tests/hand_gallery.gd`.
- Düzeltme: `Items` modeli kendi yükleyicisiyle kurar: yüzey malzemesi dokulu, toon, kontursuz. `props.gd`'ye dokunulmaz.

**21. `Items.build` NPC'nin eline ve garaj rafına da gider.**
- Sorun: `Rig.hold_item` modeli dirsek pivotuna koyar ve döndürür (`rig.gd:1424-1448`). Çağıranlar: `chapter24o.gd:455`, `chapter4.gd:448`, `chapter6.gd:1585,1602`, `chapter12.gd:674`, `handover.gd:42,86`, `interlude_edirne.gd:943`.
- Sorun: G27 KARAR 11 "`Items.build` gövdesi değişmez" diyor (kendisi için). Model açıkken G27 de aynı eşyayı GDeri tarafında modele çevirirse çift model çıkar.
- Düzeltme: KARAR 5. Önerilen yol: `build` modeli döndürür ve köke `esya_tur` metası (katalog adı) yazar; G27 yalnız kavramayı yapar, model takmaz.

**22. `open_book`, `flip_pages`, `bureau_camera`, `camera_print` düğüm adlarına bağlı.**
- Sorun: `flip_pages` `"Flip"` çocuğunu arar ve sırt ekseninde döndürür (`items.gd:214-224`). `person.gd:624,712` NPC için aynı kitabı kullanır.
- Sorun: `tests/cam_check.gd:71` `"CameraPrint"` arar. Makinenin flaş penceresi `"Flash"` adlı (`items.gd:244-245`). Baskı makinenin yereline göre konur (`player.gd:2503-2531`).
- Sorun: `bureau_camera` NPC elinde de durur (`chapter17.gd:1335-1338`). `esya_fotograf_makinesi` pakette yok.
- Düzeltme: Açık kitap prosedürel kalır; yalnız kapak rengi kapalı kitap modeline uydurulur. `Flip`, `Flash`, `CameraPrint`, `BureauCamera` adları ve yerel eksenler korunur. Makine modeli gelene dek prosedürel kalır.

**23. Yazılar `Label3D`; eğri yüzeye oturmaz.**
- Sorun: `Props.label` düz, tek yüzlü `Label3D` kurar (`props.gd:527-549`). Tripo yüzeyi düz değil; yazı ya gömülür ya havada kalır.
- Düzeltme: Yazı, modelin düz yüzüne oturtulan ince bir levhanın üstüne konur (telefondaki ekran dörtgeni gibi). Düz yüz yoksa eşya prosedürel kalır ve rapora yazılır.

**24. `show_prop`'un 26 türü ve bölümlerin kendi eşyaları yazıda yok.**
- Sorun: `show_prop` içinde elle kurulmuş türler: `card`, `tolga_card`, `book`, `letter`, `cube`, `pole`, `sehzade_notebook`, `newspaper`, `policy`, `towel`, `ring`, `form`, `knife`, `powder`, `torch`, `handset`, `hammer`, `ladle`, `screwdriver`, `plank`, `slipper`, `apron`, `kaftan`, `fez`, `tea`, `towel_pole` (`player.gd:2111-2305`).
- Sorun: Kameraya eşya ekleyen 37 dosya var. Taşınan yükleri `Carry` değil bölümler kurar (`chapter20.gd:859-868`, `chapter22o.gd:936-952`, `chapter20o.gd:367-369`, `chapter29.gd`).
- Düzeltme: Modeli olanlar eşlenir: `letter` → `esya_mektup`, `card`/`tolga_card` → `esya_kartvizit` + yazı levhası, `knife` → `esya_bicak`, `torch` → `esya_mesale`, `hammer` → `esya_cekic`, `ladle` → `esya_kepce`, `plank` → `esya_kalas`, `tea` → `esya_cay_bardagi`, `fez` → `esya_yedek_fes`. Kalanlar "model iste".
- Düzeltme: Bölüm dosyalarında yalnız oyuncunun taşıdığı yükün kurulduğu satırlar değişir.

### D. Top doldurma, tüfek, kılıç

**25. Oyuncu kepçe, fitil çubuğu ve meşale tutmuyor; gülleyi tek elle taşıyor.**
- Sorun: Oyuncunun eline gelenler yalnız `powder`, `wad`, `ball`, `rammer` (`cannon_crew.gd:390-408`). Kepçe NPC tayfanın aletidir (`_crew_tool`, `:1100-1113`). Ateşte fitil yerine parlayan bir top belirir (`:636-639`).
- Sorun: Taşırken yalnız sol el tutar (`free_hold`, `:400,405`); sağ el boş durur. Tokmak vuruşunda eldeki tokmak 0,4 sn gizlenir, dünyada ayrı bir kopya namluya girip çıkar (`:449-463`).
- Düzeltme: Yazıdan kepçe, fitil çubuğu ve meşale oyuncu hedefi olarak çıkarılır. Gülle ve harbi için `player.hold_both` kullanılır.
- Düzeltme: Vuruşta kopya yerine eldeki harbi kamera uzayında ileri-geri sürülür; `_cooldown` ve tween süreleri aynı kalır. Olmazsa rapora "animasyon iste".

**26. Top modelleri ve malzemelerin çoğu yasak dosyalarda kurulu.**
- Sorun: Toplar: `level/land_walls.gd:1135-1190` (20o, 28o, 32o), `level/bogaz.gd:353-360`, `level/edirne_yard.gd:366-377` (34o), `chapter18b.gd:142-156`, `chapter17o.gd:157-166`, `arena.gd:354-360`.
- Sorun: `CannonCrew` yalnız `spawn` listesindeki malzemeyi kurar: 17o, 20o, 28o, 32o'da yalnız `wad`; 18b ve 34o'da `powder`, `wad`; 33o ve arenada üçü de. Kalan yığınlar seviye dosyalarında.
- Sorun: Tokmak sehpası (`cannon_crew.gd:101-110`), ateşteki gülle (`:655`), makaradaki gülle (`:478-481`) ve tayfanın güllesi `CrewBall` (`:1133-1137`) da bu dosyada. `cannon_crew.gd` G27'nin izinli listesinde yok.
- Düzeltme: `cannon_crew.gd`'nin tamamı G28'indir (`_crew_tool` satırları hariç). `_item_mesh`, `_rammer_mesh`, `_spawn_supply`, uçan gülle, makara güllesi, `CrewBall` modele çevrilir.
- Düzeltme: Seviye dosyalarındaki toplar ve yığınlar için KARAR 6. Namlu `Pivot`'un çocuğu olarak kurulu ve `Muzzle` `(0, 0, -4.62)`'de (`land_walls.gd:1188-1190`); `sahi_top.glb` tek parça ağ (namlu ayrı dönemez).

**27. "Fitilli tüfek (Bölüm 20)" eksik; tüfek altı bölümde.**
- Sorun: `Handgun` yalnız `GunRange` içinde kurulur (`gun_range.gd:46`). `GunRange.run` çağıranlar: `chapter19o.gd:438`, `chapter20.gd:823`, `chapter20o.gd:549`, `chapter22o.gd:1161`, `chapter29o.gd:538`, `chapter30.gd:141`.
- Sorun: Tüfeğin gövdesi, serpantini, barut boynuzu, harbisi ve gülle taneleri tek tek kurulu ve doldurma animasyonu bu parçaları ayrı ayrı sürüyor (`handgun.gd:106-196,332-400`).
- Düzeltme: `esya_fitilli_tufek` yalnız gövdenin yerini alır; `Serpentine`, `_match`, `_horn`, `_rod`, `_muzzle` düğümleri kalır ve modele hizalanır. `_vm.scale = 0.8` ve `_pose()` değerleri değişmez. Kanıt bu altı bölümden.

**28. Oyuncunun kılıcı: gerçek boy pozları bozar; `Blades` gövdesi ortak.**
- Sorun: `sword_pivot.scale = 0.62`, kalkan 0,55 (`duel.gd:874,882`); on beş poz bu boya göre yazılmış (`:887-927`).
- Sorun: `Blades.kilij/spathion/shield` NPC'lerde de çağrılır (`duelist.gd:121-136`). Talimde `TrainingYard.woodify` bütün ağların `material_override`'ını tek renk yapar (`training_yard.gd:375-382`).
- Sorun: `duel.gd:1442,1449` oyuncunun üçüncü şahıs ikizidir (`Person` + Rig + `LimbAnim`); G27'nin yoludur. İkiz `PROCESS_MODE_DISABLED` ile bekler (`:1456`); GDeri kurulumu ilk `_process`'e ertelendiği için model hiç giyilmeyebilir.
- Düzeltme: `blades.gd` değişmez. Model `duel.gd` `_build_sword` içinde, anahtar açıkken takılır ve bugünkü görünür boya ölçeklenir. `sword_pivot` düğümü, `blade` metası ve pozlar aynı kalır. Tahta kılıçta `woodify` sonucu kareyle denetlenir.
- Düzeltme: İkizde G27'nin kancası kullanılır; ikizin modeli giyip giymediği bitirici karesiyle doğrulanır.

### E. Mini oyunlar ve taşıma

**29. Dört mini oyun da düz 2B çizim; 3B sahne yok.**
- Sorun: `minigame_archery/cauldron/haggle/mangala.gd` `MiniGame` denetimidir ve `draw_rect`/`draw_line` ile çizer. Oyuncu donar, fare görünür (`player.gd:3039-3066`). Yay, ok, hedef, kazan, tahta, taş birer 2B şekil.
- Sorun: Dünyadaki karşılıkları seviye dosyalarında: `camp_day.gd:535,813,822`, `byz_city.gd:486,2235`, `galata.gd:579-580`. `camp_day.gd` G26'nın.
- Sorun: `RowMeter`, `KickMeter`, `BalanceMeter` de 2B göstergedir. Kürek `scripts/npc/oar_grip.gd`'de kurulur (yasak); oyuncunun eli `oar_hold` ile sapa gider (`player.gd:1266-1274`; 17, 19o, 29o, 38o, 44b).
- Düzeltme: Hedef 4'ün okçuluk, kazan, mangala, pazarlık ve kürek maddeleri bu hâliyle yapılamaz; KARAR 7. Karar çıkana dek faz C yalnız taşıma yüklerini kapsar.

**30. "Mini oyun bölümleri ×2" diye bir test yok.**
- Sorun: Mini oyunlar yalnız `mg:` etkileşimiyle açılır (`player.gd:298-299`). `run_tests.sh`'te mini oyunu açan koşu yok.
- Düzeltme: Bu satır testlerden çıkarılır. KARAR 7'ye göre gerekirse ayrı deneme sahnesi `tests/` altına yazılır.

### F. Üçüncü şahıs model ve gölge

**31. `_me_person` için eşleme `scripts/npc/` içinde; yasak listeyle çelişiyor.**
- Sorun: `_me_person` `Person.new` döndürür (`player.gd:2038-2054`); GDeri onu zaten giydirir (`person.gd:368`). Bugün yalnız fesli, koyu ceketli Tolga ve fötrlü Nihat model alır (`g_deri_esleme.gd:43-46,107-112`). Pijama, kaftan, fessiz ve Hikmet (yüzü sözlük) almaz.
- Sorun: 25b'de `gderi_model` metası doğrudan model adı verir (`origin/wip/karakter25b:scripts/npc/g_deri_esleme.gd`, `_coz` başı).
- Düzeltme: `_me_person` içinde, anahtar açıkken ve dosya varken `set_meta("gderi_model", "<ad>")` yazılır (`add_child`'dan önce). `scripts/npc/`'ye dokunulmaz. Tabanda meta adı doğrulanır.
- Düzeltme: Selfie çubuğu `me`'ye silindir olarak eklenir (`player.gd:2567`); G27 kancası yoksa öyle kalır.

**32. Gölge modeli 20 kat üçgen; başsızda ölçülemez.**
- Sorun: `ShadowBody` ~450 üçgen, 14 kemik, tek çizim (`shadow_body.gd:8`). Model 9 519 üçgen, 83 kemik; yönlü ışıkta her gölge diliminde yeniden çizilir.
- Sorun: `ShadowBody` kolları ele ve taşınan şeye kendi yönelimiyle uzatır (`:310-383`); bu iskelete yeniden yazılmalı. Çift gölge denetimi `face_id`'ye bakar (`:230-246`).
- Sorun: G25 raporu pencereli süreyi "llvmpipe sınırında, anlamlı değil" diye yazdı (G27 DÜZELTME 23).
- Düzeltme: Ölçülecek olan: iskelet güncelleme süresi (ms), üçgen ve çizim sayısı (`RenderingServer.get_rendering_info`, sanal ekranda). GPU süresi "ölçülemedi" diye yazılır. KARAR 8'deki eşik aşılırsa eskisi kalır.

### G. Testler ve başarım

**33. Top doldurma listesi doğru; arena koşuları denetim süzgecinden geçmiyor.**
- Sorun: `CannonCrew` kuran bölümler 17o, 18b, 20o, 28o, 32o, 33o, 34o ve arena; hepsi `drill.bind` ile fiziksel kipte (`chapter17o.gd:364` … `chapter34o.gd:1204`).
- Sorun: Arena `run()` dışında koşar: `MAXFPS` uygulanmaz, `HELDAUDIT`/`VISAUDIT` aranmaz (`run_tests.sh:201-206`). Topu yalnız `=cannon` ve `=osm_cannon` çeşitleri kullanır.
- Sorun: Otomatik testte `_take` ve `_load` aynı karede çağrılır (`cannon_crew.gd:831-840`); eldeki eşya hiç çizilmez.
- Düzeltme: Komut: `GDERI=0|1 MAXFPS=20 SHARD=k SHARDS=4 tests/run_tests.sh`, k = 0..3. Arena çıktısında `HELDAUDIT` ve `VISAUDIT` elle aranır.
- Düzeltme: Adım kareleri `trailer` bayrağıyla (`_auto_paced`, `:857-903`) ya da elle alınır.

**34. Yükleme ve çizim yükü.**
- Sorun: `select_item` modeli o anda kurar (`player.gd:2620`). GLB'nin ilk yüklemesi 45–90 ms sınıfında (G26 DÜZELTME 24); eşya değişiminde takılma olur. `YUKLEMEAUDIT` yalnız kurulum penceresini ölçer.
- Sorun: Her eşya 3 400–5 700 üçgen ve kendi 1024 dokusu. Garajda on eşya birden kurulur (`garage.gd:705`).
- Düzeltme: Çantadaki eşyaların ve oynanan karakterin kol modelinin kaynakları bölüm kurulurken yüklenir. Kol kırpma sonucu önbelleğe alınır. Raporda eşya değişim anının en uzun kare süresi önce|sonra verilir.
- Düzeltme: Yeni `.import` dosyalarında G27 paket notundaki doku ayarı kullanılır (`compress/mode=1`, `lossy_quality=0.9`).

**35. G27 ile ortak dosyalar.**
- Sorun: `scripts/level/items.gd` iki görevde de değişir (G27: `tool_model`/`attach_tool`; G28: `build` ve öteki eşya işlevleri). `tests/run_tests.sh` ve bölüm betikleri de öyle.
- Düzeltme: G28 `items.gd`'de yalnız `build`, `open_book`, `bureau_camera`, `camera_print` gövdelerine dokunur; `TOOLS` ve altına dokunmaz. `run_tests.sh`'e yalnız ekleme yapar.
- Düzeltme: Yazının "Dışında" bölümüne eklenir: `scripts/npc/oar_grip.gd`, `scripts/level/props.gd`, `scripts/ui/hud.gd` denetimleri, `scripts/combat/blades.gd`.

## KARARLARIM (danışmanın "karar gerekli" maddelerinin cevabı; en son söz bunlardır)

1. **Ayarlar anahtarı:** 0.99.135'te ben ekliyorum (tabanda var). Satır: Ayarlar → "Yeni karakter modelleri (deneme)", ayar anahtarı `gderi`. `g_deri.gd`'de `acik()` ayarı okur: ortam değişkeni ya da `--gderi=` varsa onlar önce gelir. Sen ayar satırı ekleme; oyuncu tarafında `preload` ile `acik()` kullan (DÜZELTME 2).
2. **Uyuşmayan yedi eşya:** (a) Oyundaki eşyaya uyan yeni modeller üretiliyor (paket dalına gelecek; adlar):
   - `esya_cakmak_kirmizi`, `esya_termos_kirmizi`, `esya_tarih_kitabi`, `esya_leblebi_kesesi`, `esya_misafir_izni`, `esya_tezkire_acik`, `esya_selfie_kamerali`.
   - Parşömen, tezkire ve kese yazısızdır: yazılar ve tuğra bugünkü prosedürel çizgilerle, modelin düz yüzüne oturan levhanın üstüne konur (DÜZELTME 23).
   - Rubik küpü prosedürel kalır (katmanları döner). Siyah plastik gövde ve yuvarlatılmış kenarlı çıkartmalarla iyileştir; KUTU YASAĞI'nın istisnasıdır, çünkü eşyanın kendisi küp. `esya_zaman_kupu`, `esya_misafir_karti`, `esya_kitap`, `esya_leblebi`, `esya_tezkire`, `esya_cakmak`, `esya_termos`, `esya_selfie_cubugu` oyuncu eşyası olarak kullanılmaz.
   - Yeni modeller gelmeden başlarsan bu eşyalar prosedürel kalır; paket gelince alırsın.
3. **Birinci şahıs kol kalitesi:** Danışmanın önerisi. Faz A'nın ilk işi tek kare: Tolga'nın sağ kolu + telefon, 72°, 1920×1080, bugünkü elle yan yana. Karar kriteri:
   - Parmaklar ve kolluk keskin, doku bulanık değil, köşelilik göze batmıyor → (a) yürür.
   - Kötüyse → (c): bugünkü el kalır, yalnız eşyalar modele geçer. Rapora "model iste: birinci şahıs kol" yaz (ölçüm: elin ekrandaki piksel boyu, dokunun ele düşen payı). Ben yüksek ayrıntılı sürümü üretip ikinci tura veririm.
   - Karede (a) ile (c) arasında kalırsan (c)'yi seç.
4. **Eksik modeller:** Şunlar üretiliyor ve paket dalına gelecek:
   - `tolga_fessiz`, `tolga_pijama`, `tolga_kaftan`;
   - `esya_telsiz_kumanda2` (oyundakinin aynısı: siyah TV kumandası gri telsizin üstünde, iki kahverengi koli bandı, uçta kırmızı düğme; `esya_telsiz_kumanda` sarı telsizli ve gümüş bantlı ilk denemedir, kullanılmaz), `esya_fotograf_makinesi`, `esya_ok`, `esya_nisan_hedefi`, `esya_kazan`, `esya_mangala`, `esya_mangala_tasi`, `esya_kayik_kuregi`;
   - `esya_yuzuk`, `esya_ahize`, `esya_tornavida`, `esya_terlik`, `esya_sehzade_defteri`;
   - top parçaları `esya_bombard_namlu`, `esya_bombard_kizak`, `esya_top_namlu_kucuk`, `esya_top_kundak_kucuk`.
   Görev bunlar pakete girdikten sonra açılır; yine de biri eksikse o eşya prosedürel kalır ("model iste").
5. **NPC elindeki çanta eşyası:** (a). `Items.build` modeli döndürür (anahtar açıkken) ve köke `esya_tur` metası yazar. NPC elinde G27 yalnız kavrar, model takmaz. Bunu G27'ye de yazdım.
6. **Toplar ve yığınlar:** Danışmanın önerisi.
   - Sen yalnız `cannon_crew.gd`'nin kurduklarını ve `chapter17o.gd`, `chapter18b.gd`, `arena.gd`'deki topları ve yığınları çevirirsin.
   - Bu üç dosyadaki topta namlu `esya_top_namlu_kucuk` ya da `esya_bombard_namlu`, kızak ve kundak ayrı modeller. Namlu `Pivot`'un çocuğu, `Muzzle` noktası namlu ağzına hizalı. Nişan dönüşü, ateş ve isabet aynı kalır.
   - `land_walls.gd`, `bogaz.gd`, `edirne_yard.gd` topları G26b'nin. Rapora ölçülü not yaz.
7. **Mini oyunlar:** (c) bu görevde kapsam dışı; (b) ayrı görev (3B okçuluk, kazan, mangala, pazarlık). Kürek G27'nin (`oar_grip.gd`). Faz C yalnız taşıma yükleri ve `show_prop` eşlemesi (DÜZELTME 24).
8. **Gölge modeli eşiği:** Danışmanın önerisi: iskelet güncellemesi ≤ +0,15 ms/kare ve gölge geçişine eklenen üçgen ≤ 10 000.
9. **Tekme bacağı:** Danışmanın önerisi (faz B).
10. **Kapsam:** Bu görev (G28):
    - A: kollar ve tırmanma elleri, çanta, cep ve kumanda eşyaları;
    - B: top doldurma (oyuncu + `cannon_crew.gd` + üç bölüm dosyasındaki toplar ve yığınlar) ve tekme bacağı;
    - C: `show_prop` ve taşıma yükleri;
    - D: ayna ve fotoğraf kipi (`gderi_model` metası), tam doğrulama, rapor.
    
    İkinci tura (G28b) kalanlar: fitilli tüfek, düello eli ve kılıcı, gölge modeli. Bunları yalnız A–D bittiyse ve süre kaldıysa yap; yapmadıklarını raporda "kalan" listesine yaz.


## SON DURUM (2 Aralık, açılış)
- Taban birleşik 625edc72c. Ayarlar → "Yeni karakter modelleri (deneme)" 0.99.135'te yayında (varsayılan kapalı).
- G27 kapandı (oturumu durdu). NPC kavraması tamam: `Kavrama.TABLO/MODEL`, `g_deri.gd` `_kavrama`, `_dinlen` (dur/yürü/koşta
  eşya gövdeye göre doğal yön: kılıç ucu öne-aşağı, mızrak dik ve dibi yerde, meşale yüzden uzak), kucak ve çimdik tutuşu.
  Bunlar `scripts/npc/` altında: dokunma, yalnız oku ve kalibrasyonu (`Kavrama.TABLO` eşya uzayı değerleri, `tests/_model/silah_profil`)
  birinci şahıs için örnek al.
- Uzun koşuları (tam paket) arka planda başlatıp turunu bitirme: bekleme betiğiyle sonucu alana dek aynı turda kal ya da her
  fazın sonunda durum.md'ye yaz ve gönder (önceki iki yardımcı turları yarıda kesilince durdu; yazılmamış iş kaybolur).
- Yeni eşya modeli gerekirse rapora "model iste" satırı yaz ve o eşyayı bugünkü hâliyle bırak; Tripo isteği yapma.

**BU GÖREV ONAYLIDIR. Onay ya da soru beklemeden HEMEN başla, sonuna kadar kendi başına çalış, bitince rapor ver. Kimseye soru sorma; takılırsan bulduğunu rapora yaz ve en iyi kararla devam et. Dal oluşturmak, her adımda kaydetmek ve yalnız kendi dalına (`wip/karakter25b`) göndermek önceden onaylıdır.**

# G25b (Opus): Kadro modelleri her yerde — kalan karakterler, figüranlar, kalabalık; açmaya hazırla

Depo: `TradersEntertainment/nothistorygame` (yerelde klonla). Taban: `wip/ist2-birlesik` = **8f50a61d9** (0.99.133 + G24 anıt modelleri + G25 GDeri katmanı, GDeri varsayılan KAPALI). Kendi dalın: `wip/karakter25b` (tabandan aç, yalnız buraya gönder). Modeller ayrı dalda gelir: `wip/gkadro-paket` (= ed3774bb: 69 karakter + `asker_yeniceri`, `assets/models/g/kadro/kadro_katalog.json`; ara ara güncellenir: `git merge origin/wip/gkadro-paket`, sonra `godot --headless --import`).

## Neden
- G25 (`wip/karakter25`, rapor `docs/_kanit_karakter25/rapor.md`; tabanda birleşik) GDeri "deri" katmanını kurdu. Adlı 18 kişi ve 7 genel tip modelle, figüranların çoğu ve bütün kalabalık eski bebekte. Aynı karede iki üslup var (`kare/bolum_12b`: İmparator yeni, Sfrancis eski).
- Sahibinin kararı (1 Aralık): modeller **"hepsi bitince açılsın"**. Birleşik dalda `GDeri.acik()` varsayılanı kapalı; açmak için `--gderi=1` kullanıcı argümanı ya da `GDERI=1` ortam değişkeni.
- Bu görevin işi: oyunda eski bebek kalmaz (listeli istisnalar dışında), kalabalık da modelle; `GDERI=1` ile her şey temiz ve tek görsel dil kanıtlı hâle gelir. Varsayılanı açmayı ben yaparım (eksik modeller gelince), sen açmazsın.

## Elde olan (doğrula)
- `scripts/npc/g_deri.gd`, `scripts/npc/g_deri_esleme.gd`: kanca, iki katman (kendi animasyonu / Rig aktarımı), eller (kol IK), ayak kilidi, seyreltme, GDERIAUDIT adayı. Testler `tests/_karakter/el_esya`, `ayak_kayma` (run_tests.sh'te `--gderi=1` ile), `vitrin`.
- Pakette G25'in görmediği 36 yeni model:
  - Büro konukları: napolyon, kleopatra, sezar, leonardo, einstein, cengiz, kolomb, shakespeare, kanuni, tesla, edison, sokrates, diyojen, newton, evliya, marcopolo, galileo, curie, mozart, nasreddin.
  - Gelecekten: rehber_2187, robot_stajyer, arkeolog_3024.
  - 1453: sehzade, radu, firuz.
  - Sivil/işçi ve modern tipler: ajan, cayci, cemil, deniz, hamal, kurye, mudur, ceneviz_tuccar …
  - Kesin liste `kadro_katalog.json`; her kaydın `rol`, `tarif` ve `animasyonlar` alanı var.
- Gelecek paketler (sırası belli değil, Tripo anahtarı bekleniyor): gagarin, vlad, gurani, cavus, mimarsinan; yeniden çizilen fatih, hikmet, hasan, huseyin, niko, kadri, tellal, ordu_pazarci, tuccar, servis_soforu, asir. Gelince eşle.
- Hitler'in modeli olmayacak (üretici içerik politikası); eski bebekte kalır, rapora yaz.

## Hedef
1. **Adlılar:** paketteki her model bölüm betiklerindeki kişisine bağlanır (`spk` > `face` > başlık, G25 kuralı). Büro konukları `fig_costume.gd`/Büro sahnelerinde. Her bağlama için tam boy önce/sonra kare.
2. **Figüranlar (kimliği olmayan kişiler):**
   - Bölüm betiklerinde ve dünya kurucularında kişiye `set_meta("gderi_tip", "<model_adı>")` eklenir. İzin yalnız bu meta satırı içindir, başka değişiklik yok.
   - Kural tablosu taraf × dönem × rol: 1453 Bizans sivili/askeri/din adamı, Osmanlı askeri/işçisi/ulema, Ceneviz/Venedik, 1977/2026 sivilleri, Büro memurları. Aynı tipte birden çok model varsa konumdan tohumla seçilir.
   - G25'in "bilerek eşlenmeyenler" listesi (başlıksız sivil, sarıklı Person figüran, vezirler, kalpak, hood, berretta/condottiero, Sfrancis) tek tek çözülür. Model yoksa rapora **"model iste"** satırı yazılır (ad, görünüş, bölüm, kare); ben üretirim. Bilinen eksikler: Sfrancis (skiadion), Macar elçi (kalpak), otağ vezirleri, kukuletalı adam.
3. **Kalabalık (Faz C):**
   - Kapsam: `Crowd`, `PoseCrew`, `NightArmy`, `wall_crowd`, `rout`, `siege_field`, `assault`, `hayat_yakin_govde`, `ordugah_kisi`.
   - Yöntem: her model × poz (ayakta, poz değiştiren kareler, dört karelik koşu) için iskeletsiz pişmiş ağ önbelleği → MultiMesh. Bugünkü katmanlar (yakın tam kişi / orta poz / uzak donmuş) ve hücre düzeni aynı kalır.
   - Yakın–uzak geçişi sıçramasız: aynı yer, eşlenen poz.
   - Başarım: `scenes/kum/asker_olcum.tscn` 250/1000 kişi, önce|sonra; kare süresi en çok +%15, üçgen ve çizim çağrısı raporda.
4. **Model kusurları (kod tarafında; modeller değişmez):**
   - Oturan uzun etek: bacak kemiklerine bağlı etek tepe noktalarının ağırlığı yükleme anında kalça/omurgaya kaydırılır (önbellekli). Kanıt: `is_03_oturan`, imparator yürüyüş.
   - Kol boyu: kol kemik dinlenme ölçeği %10–15; el–eşya testi.
   - İş animasyonları: a2'deki dig, chop, shovel, lift_heavy, sit, rolün işinde kullanılır. Kanıt: aletin elde durduğu kareler. Kanıtlanamayan iş Rig aktarımında kalır.
5. **Açmaya hazırlık (varsayılanı AÇMA):** `GDERI=1` ile tam paket temiz, eski bebekte kalan her kişi listeli (kim, nerede, neden: model bekleniyor / model iste / bilerek). Varsayılanı açma kararı benim, bütün modeller gelince veririm; sen `g_deri.gd` varsayılanına dokunma.

## Kanıt (tam boy kareler, `docs/_kanit_karakter25b/kare/`)
- Her bölümden göz hizası (0,5–3 m) ve oyuncunun gerçek bakışı: önce (`--gderi=0`) ve sonra (`--gderi=1`).
- `sahip_*`: sahibine gösterilecek 6–8 kare (Büro konukları, Romanos meydanı, ordugâh kalabalığı, gece suru, oturan imparator, iş yapan işçi).

## Testler (hepsi rapora, çıktılarıyla)
- Parse PASS; `--gderi=1` ve `--gderi=0` ile bütün bölümler ×2 (`tests/run_tests.sh`, `MAXFPS=20`, dört parça); fail 0, denetim 0.
- Sözleşme altılısı birebir; ZFIGHT, CITYCHECK 24/31o, menüye dönüş 2/2.
- `el_esya`, `ayak_kayma`, GDERIAUDIT adayları; yükleme süresi (`tests/load_time.gd` 24/13/31o/26) önce|sonra.

## Kurallar
- **GÖRSEL İNDİRİM YASAK:** model bir yerde bugünkünden kötü görünüyorsa (kare kanıtıyla) o eşleme çıkar, rapora "kötü" diye yazılır.
- KUTU YASAĞI, HAVADA DURAN HİÇBİR ŞEY OLMAZ, TEK GÖRSEL DİL.
- Replik, ses, denge ve bölüm akışı değişmez. Sözleşme altılısı (SURSOZLESME 13/8, SUROYUN, WALKTHRU, ESYATEST, HALICSONDA 661, MARMARASONDA 1837) birebir.
- **İzinli dosyalar:**
  - `scripts/npc/g_deri*.gd`, `person.gd`, `soldier.gd`, `hikmet.gd`, `rig.gd` (yalnız kanca/erişimci);
  - kalabalık kurucuları `crowd.gd`, `pose_crew.gd`, `night_army.gd`, `wall_crowd.gd`, `rout.gd`, `siege_field.gd`, `assault.gd`, `hayat_yakin_govde.gd`, `ordugah_kisi.gd` (yalnız pişirme/MultiMesh yolu);
  - `fig_costume.gd`;
  - bölüm betikleri ve dünya kurucuları YALNIZ `gderi_tip` meta satırı için;
  - yeni testler `tests/_karakter/`, `docs/_kanit_karakter25b/`.
- **Yasaklar:**
  - oturum, zamanlayıcı, bildirim ve ajan açma araçları; `pkill`/`killall` (yalnız `kill <pid>`); ses üretimi; PR;
  - `main`'e ya da başka dala gönderim; görev dışı dosya düzenleme; `assets/models/g/` altında dosya üretme ya da değiştirme (modeller benden gelir);
  - izin istemi doğuran komutlar; `.git/` ya da `.gitignore` yazma; `git config`; `git clean`; `sudo` (apt-get dışında); `rm`/`mv`/`cp -r` hedefinde kabuk değişkeni;
  - denetim susturma.

## Fazlar (her biri `docs/_kanit_karakter25b/durum.md`'de `## Faz X: TAMAM`, kaydet ve gönder)
- A: adlılar + figüran `gderi_tip` tablosu + "model iste" listesi.
- B: kalabalık (Faz C) + başarım.
- C: etek, kol, iş animasyonları.
- D: açmaya hazırlık + `GDERI=1` ile tam doğrulama + rapor. Rapor bitince durum.md'nin İLK satırı `# G25b durum: BİTTİ`.

## Rapor (`docs/_kanit_karakter25b/rapor.md`)
1. Hedef maddeleri tablosu (TAMAM/KISMEN/YOK + not).
2. Eşleme tabloları: adlı; figüran tipi kuralı; kalan eski bebekler ve nedeni.
3. "Model iste" listesi.
4. Test tablosu (çıktı satırlarıyla).
5. Başarım ve yükleme önce|sonra.
6. Hâlâ kötü olanlar (dürüst).
7. Açmaya hazırlık: eski bebekte kalanların listesi ve açmanın neyi beklediği.

## Süre
2–3 gün. Fazlar sırayla; her faz sonunda kaydet ve gönder.

## DÜZELTMELER (danışman, kodla doğrulandı; yukarıdakilerle çelişirse BUNLAR geçerli)
1. **Taban ve sayılar.** HEAD `8f50a61d9` (36 yeni modelin içe aktarma dosyaları dahil). Paket `ed3774bbc` birleşik, katalogda 70 kayıt. G25'te genel tip 6 model (`g_deri_esleme.gd:43-49`), adlı 18.
2. **İzinli dosyaların doğru yolları:** `scripts/npc/crowd.gd`, `scripts/npc/rig.gd`, `scripts/npc/hikmet.gd`, `scripts/level/pose_crew.gd`, `night_army.gd`, `rout.gd`, `siege_field.gd`, `assault.gd`, `fig_costume.gd`, `scripts/combat/wall_crowd.gd`, `scripts/world/ist/hayat_yakin_govde.gd`, `ordugah_kisi.gd`. Ayrıca gerekenler: `tests/run_tests.sh`, `scripts/kum/asker_olcum.gd`, yeni `.gd.uid` dosyaları.
3. **`rout.gd` ve `wall_crowd.gd` pişirmez:** gerçek `Soldier` kurar (`rout.gd:27,66`; `wall_crowd.gd:81,114`), GDeri'yi kendiliğinden giyer; `wall_crowd` yalnız figür–asker geçiş noktası (`:42-46,106`). Asıl eksik pişiriciler: `scripts/level/siege_chaos.gd:202-212`, `scripts/world/ist/hayat_yakin.gd:449-450`.
4. **Faz A'da kalabalığı koruyan erteleme, bayrak değil.** `GDeri.kapali` (`g_deri.gd:39,143`) hiç yazılmıyor. `giydir` yalnız düğüm ekler (`:147-152`), kurulum ilk `_process`'te (`:155-158`); `Crowd._bake` aynı çağrıda kurup siler (`crowd.gd:135-178`).
   - Faz C kancası: `crowd.gd:137` ile `:143` arası, `n.get_node_or_null("GDeri")` üstünde eşzamanlı kurulum ve poz aktarımı.
   - Engel: `_bake` kişiyi `visible=false` yapar (`crowd.gd:130`), `_son()` görünmeyende döner (`g_deri.gd:561`). Görünürlüğe bakmayan bir pişirme girişi gerekir.
5. **İskeletsiz ağ: deriyi elle uygula.** `bake_mesh_from_current_skeleton_pose` başsızda T-poz verebilir (doğrulanamadı). Testler başsız koşup `user://crowd_cache`'e yazar (`crowd.gd:116-124`), pencereli oyun aynı dosyayı okur. Doğrusu: `Skeleton3D.get_bone_global_pose × Skin.get_bind_pose` ile köşeleri GDScript'te dönüştür. `ARRAY_BONES` Skin bağ sırasıdır, kemik indeksi değil.
6. **Malzeme uyuşmuyor.**
   - `_bake` UV taşımaz, tek yüzey ve köşe rengi üretir (`crowd.gd:138-184`); `Crowd.material()` köşe renkli (`:192-193`, `char_kit.gd:521-527`). Modeller tek ağ, 1024² dokulu.
   - Pişmiş ağı kendi `material_override`'ıyla çizenler: `pose_crew.gd:121`, `night_army.gd:140`, `ordugah_kisi.gd:71,187`, `assault.gd:158,357,803,932`, `siege_field.gd:1125`, `siege_chaos.gd:212`, `hayat_yakin.gd:450`, `asker_olcum.gd:252-279`, `kum/katalog.gd:474`, `tests/_ist/durus_kare.gd:150`.
   - `Crowd.material()` ok ve taşta da kullanılıyor (`pose_crew.gd:243`, `rout.gd:177`, `wall_crowd.gd:206`): değiştirilmez, yeni işlev gerekir.
7. **Önbellek tuzu.** Tuz yalnız `soldier/person/char_kit/rig` özetleri (`crowd.gd:95-102`); şehir ikizi kendi özetini ekler (`hayat_yakin_govde.gd:300-303`). Eklenecekler: `g_deri*.gd`, `GDeri.SURUM` (`g_deri.gd:22`), GLB'nin `bayt` değeri ve `acik()` durumu. Yoksa `--gderi=0/1` koşuları birbirinin ağını okur.
8. **Kalabalıkta model seçimi tanımsız.**
   - Anahtar kaftan rengi, başlık, silah ve poz (`crowd.gd:24,56,77`); `NightArmy` 6 renk (`night_army.gd:28-29`), ordugâh 22 tip (`ordugah_kisi.gd:19-42`).
   - Model renk almaz: Osmanlı kalabalığı üç modelin kopyasına iner (GÖRSEL İNDİRİM riski).
   - `_sec` konumdan tohumlar (`g_deri_esleme.gd:120-121`); pişirmede konum hep (0,0,0), hep aynı aday çıkar.
   - Seçim spec'ten yapılmalı (silah `bow` → `biz_okcu`, `spear_shield` → `biz_muhafiz`).
9. **Kalabalık pozları GDeri'de sınanmamış.** DurusKit pozları `bagdas`, `diz_ustu`, `sirt_uzan`, `kazma`, `balta` (`ordugah_kisi.gd:23-37`, `hayat_yakin_govde.gd:315`). GDeri kök inişini yalnız `Rig.SEATED`/`COKUS_IS` için yapar (`g_deri.gd:597,740`; `rig.gd:660`). Her poz için pişmiş kare iste. Koşu `run_a/m/b` + `crouch` (`night_army.gd:138`).
10. **Geçiş noktaları:**
    - `Crowd.place` yakın/uzak 150 m (`crowd.gd:243-247`); uzak siluet silindir figür (`assault.gd:128,164`).
    - Ordugâh orta katmanı hafif figür (`ordugah_kisi.gd:76-105`); şehir ikizi (`hayat_yakin.gd:511-516`).
    - `PoseCrew.suppress` (`pose_crew.gd:63-73`), `rear_life.gd:100`, `WallCrowd._convert` (`wall_crowd.gd:40-110`), `NightArmy._torch_tip` (`night_army.gd:156-164`).
11. **`gderi_tip` kodda yok.** Sıra çocuk → `spk` → `face` → başlık (`g_deri_esleme.gd:70-100`); `SPK_GENEL`'de olmayan `spk` hemen döner (`:72-76`, ~40 değer). `gderi_tip` en başta, Person/Soldier/Hikmet için ortak okunur; değeri **tip anahtarıdır** (aday listesi), model adı değil.
12. **Meta `add_child`'dan ÖNCE konur.** Faz C'nin eşzamanlı pişirmesi ve `gderi_yok`/`portrait_double` denetimi `_ready` anında okur (`g_deri.gd:145`; `crowd.gd:61`, `portrait_studio.gd:149`).
13. **Tablo güdümlü figüranlar.** Çoğu sözlük tablosundan döngüyle kurulur: `byz_city.gd:549`, `city_stream.gd:239`, `ayasofya.gd:744`, `monday.gd:452,477`, `street1977.gd:561,598`, `bureau.gd:2663-2674`. Sözlüğe anahtar EKLENMEZ: `Person._init` tohumu `hash(str(p))`'den alır (`person.gd:70-72`), eski bebeğin görünüşü değişir.
14. **Havuz gövdelerinde konumdan tohum kararsız.** Şehir gövdesi görünmez ve `PROCESS_MODE_DISABLED` kurulur (`hayat_yakin.gd:436-441`); tohum `idx` ya da `p["n"]` (`hayat_yakin_govde.gd:54`). `set_process(false)` yüzünden katman 1 çalışmaz (`g_deri.gd:218`).
15. **Figüran envanteri.** `Person.new` 341, `Soldier.new` 121, `Hikmet.new` 16 çağrı (105 dosya); `set_meta("spk")` 210 çağrı.
    - En çok `spk`'siz kuranlar: `chapter26.gd` 27 (5 spk), `level/slipway.gd` 15 (4), `level/byz_city.gd` 13 (2), `chapter13.gd` 11 (0), `chapter33o.gd` 13 (7), `chapter17o.gd` 8 (2), `level/otag_hall.gd` 6 (0), `chapter31o.gd` 14 (9), `level/camp_day.gd` 11 (6), `chapter22o.gd` 7 (2).
    - Havuzlar: `hayat_yakin_govde.gd:118` (58 gövde), `city_life.gd:588,608`, `rear_life.gd:100`, `stage.gd:837`.
16. **Adlı eşlemede eksikler (82 `spk`'nin 40'ı tabloda yok).**
    - Paketteki modelle bağlanacaklar: `SPK_FIRUZ` (`chapter33o.gd:677-678`), `SPK_MANAGER` → mudur (`monday.gd:434-435`), `SPK_CEMIL` (`hardware_store.gd`), `SPK_NECMI` → cayci (`bureau.gd:2539-2541`), `SPK_ZEKI` → kurye (`:2240-2242`), `SPK_COWORKER_A` → deniz (doğrula).
    - Radu çocuk kurulur (`interlude_edirne.gd:446-450`, 0,86) ve "çocuk → model yok" kuralına takılır (`g_deri_esleme.gd:70-71`). `sehzade`, `biz_cocuk` için de bu kural kalkar; kareyle kanıtla.
17. **Büro konukları `bureau.gd:3874-3935`'te (`_fg_build`) kurulur** (tablo `:3703-3728`), `fig_costume.gd`'de değil.
    - `spk` `add_child`'dan önce konuyor (`:3879`); model `SPK_AD`'ye satırla bağlanır.
    - `FigCostume.dress` (`:3911`) ve isim kartı (`:3915-3920`) kancadan sonra eklenir, GDeri bunları gizlemez: kostüm modelin üstünde kalır. Düzeltme `fig_costume.gd:15`'te (model giyilecekse atla) ya da GDeri'de.
    - Köke takılı bayrak sopası ve fırça (`:3903-3908`) modelin elinde durmaz.
    - `visibility_range_end = 24` (`:3929-3934`) sonradan kurulan modele uygulanmaz.
    - Oturanlar `:3700`. Çağ hayaletlerinde (`:2663-2670`) lejyoner `helm` → `biz_mizrakci` yanlış dönem.
18. **Dönem ayrımı.** Person'da dönem yok, yalnız kurucu dosya bilir (`street1977.gd`, `monday.gd`, `byz_city.gd`). Pakette genel 1977/2026 sivili yok (modern 7 model adlı kişi). Bu figüranlar "model iste"ye gider; bu beklenen sonuçtur.
19. **Açma.**
    - Fatih, Hikmet, Hasan, Hüseyin, Niko, Kadri, Gagarin, Sinan, Vlad henüz modelsiz.
    - Portre unutulmuş: konuşma kutusu eski bebeği gösterir (`portrait_studio.gd:140-150`, `g_deri.gd:145`); ayna/fotoğraf gövdesi de öyle (`player.gd:2038-2054`).
    - Açma tek satır (`g_deri.gd:127`). CI `release.yml:64` bayraksız koşar, açılınca modelle koşar.
20. **Tam paket GDeri açık nasıl koşar.**
    - `run()` kullanıcı argümanı eklemez (`run_tests.sh:73`); ortam değişkeni geçer: `GDERI=1 MAXFPS=20 SHARD=k SHARDS=4 tests/run_tests.sh`.
    - G25 testleri `--gderi=1`'i kendileri verir (argüman ortamı ezer).
    - `GDERI yok`/`GDERIAUDIT_ADAY` satırları `run()` süzgecinde yok (`:77`).
    - Satır `g_deri.gd:316`'da basılır, süreç başına tekilleşir, kişi adı/bölüm içermez (`get_class()` "Node3D"). Satıra düğüm yolu ve `spk` eklenmeli.
21. **Test komutları:**
    - Sözleşme altılısı `tests/_ist/gmodel24_testler.sh denetim`; CITYCHECK `CITYCHECK_CH=24,31o` (`city_check.gd:27-30`).
    - Menü dönüşü pakette 26 ve 20o (`run_tests.sh:370`); 24/31o `MR_AFTER=60`.
    - Yükleme `res://tests/load_time.tscn -- --only=chapter26`. ZFIGHT yalnız `SHARD=0`.
    - Kanca dosyası değişince önbellek yeniden pişer: yükleme ölçümü ikinci koşudan alınır.
22. **Etek ağırlığı.**
    - Yöntem: `surface_get_arrays` ile `ARRAY_BONES`/`ARRAY_WEIGHTS` oku, yeni `ArrayMesh` kur, model adına göre statik sözlükte sakla. İçe aktarılmış ağı yerinde değiştirme; LOD/gölge ağını yeniden üret.
    - Köşelerin üçte biri–yarısı bacak kemiklerinde (imparator 3656/6907, halil 3399/10314). Etek köşesini bacaktan ayıran ölçüt gerekir: model listesi + kemik eksenine uzaklık.
    - Hepsi kalçaya kayarsa etek katı çan olur: oturma ve yürüme ikisi de kareyle kanıtlanır.
23. **Kol boyu.** Dinlenme ölçeği görünür sonuç vermez. Mekanizma `set_bone_pose_scale` (`g_deri.gd:639-642`); kalıcı %10–15 için IK boyları da çarpılır (`z["a"]`, `z["b"]`, `off1/off2`: `:489-490,632,748,807-810`). Tekdüze ölçek kolu kalınlaştırır.
24. **İş animasyonları yalnız işçi rolündeki 7 modelde** (urban, topcubasi, osmanli_isci, deveci, hamal, balikci, asker_yeniceri); `sit` modern rolde de var. "a2" paketleyicinin ikinci animasyon paketi. Alet dirsek pivotunda: pivotu el kemiğine taşıyan ters aktarım gerekir. Süreler uzun (dig 16,4 sn).
25. **Başarım.**
    - Kipler `tam/donuk/poz/kosu` (`asker_olcum.gd:15`). `tam` kipte G25 +%24 (250) ve +%34–48 (1000) ölçtü.
    - Kalabalık kiplerinde başsız kare süresi ağdan bağımsız; pencereli ölçüm yazılım GL sınırında.
    - Ölçülebilenler: xvfb'de çizim çağrısı ve üçgen, başsızda kurulum ve işlem süresi.
    - `kosu` kipi kendi malzemesini atar (`:252-279`).

## KARARLARIM (düzeltmelerdeki açık soruların cevabı; bunlar geçerli)
- **K1 (6, 3):** Kalabalık dokulu yüzeyle çizilir (yakın katman 0–150 m; köşe rengine indirgeme yok). İzin listesine eklenenler, yalnız pişmiş ağ/malzeme/çizim yolu için: `siege_chaos.gd`, `hayat_yakin.gd`, `asker_olcum.gd`, `kum/katalog.gd`, `tests/_ist/durus_kare.gd`. `rout.gd` ve `wall_crowd.gd`'ye dokunulmaz; gerçek asker kurdukları için kendiliğinden giyerler. Kareyle göster.
- **K2 (13):** Tablo güdümlü kurucularda tabloya ayrı bir `tip` alanı eklenebilir ve döngüde tek `set_meta("gderi_tip", …)` satırı yazılabilir. `p` sözlüğüne anahtar EKLENMEZ.
- **K3 (19):** Varsayılanı açmak bu görevin işi değil. Açmaya hazırla; eksik modeller gelince ben açarım. `portrait_studio.gd` izinli: konuşma kutusunda modelin portresi. Ayna/fotoğraf gövdesi (`player.gd`) için yalnız rapor.
- **K4 (20):** Tam doğrulama `GDERI=1` ortamıyla koşulur. `GDERI yok` satırına düğüm yolu ve `spk` eklenir. `run_tests.sh` izinli; yalnız G25 testleri ve `GDERI yok`/`GDERIAUDIT_ADAY` sayımı için.
- **K5 (8):** Kalabalık modeli spec'ten (silah/başlık/taraf) ve kişi sırasından seçilir. Çeşit kod tarafında malzeme tonuyla verilir. Kalabalık tekdüze kalıyorsa kareyle rapora yaz, "model iste"ye ek asker çeşitleri ekle; ben üretirim.
- **K6 (16, 17):** Listedeki adlılar bağlanır; çocuk kuralı radu/sehzade/biz_cocuk için kalkar (kareyle). Büro konuklarında `FigCostume.dress` model giyilince atlanır. Bayrak sopası ve fırça modelin eline (pivot → el); `visibility_range_end` modele de uygulanır.
- **K7 (24):** İş animasyonları yalnız işçi rolündeki modellerde; ötekiler Rig aktarımında kalır.
- **K8 (25):** Başarım ölçütü: xvfb çizim çağrısı ve üçgen, başsız kurulum ve işlem süresi, önce|sonra tablosu. Kare süresi sahibinin makinesinde ölçülür; +%15 hedefi kalabalık kipleri içindir.
- **K9 (10):** Uzak siluet (silindir) ve ordugâh hafif figürü eski kalabilir (tek renk siluet). Yakın ve orta katman modelle; geçişin kare kanıtı istenir.

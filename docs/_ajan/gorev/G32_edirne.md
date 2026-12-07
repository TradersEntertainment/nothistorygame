**BU GÖREV ONAYLIDIR. Onay ya da soru beklemeden HEMEN başla, sonuna kadar kendi başına çalış, bitince rapor ver. Kimseye soru sorma; takılırsan bulduğunu rapora yaz ve en iyi kararla devam et. Dal oluşturmak, her adımda kaydetmek ve yalnız kendi dalına (`wip/edirne32`) göndermek önceden onaylıdır.**

# G32 (Opus): Edirne Eski Sarayı gerçek modellerle (Bölüm 17e "Arıza")

Depo: `TradersEntertainment/nothistorygame` (yerelde klonla). Taban: **`wip/edirne32-taban` = `6e43617b982b58eca35d1ef7676de5f10aab58af`** (0.99.139 yayını + 0.99.140 karakter/eşya düzeltmeleri `1937494d1` + Edirne model paketi `assets/models/g/edirne/edirne_*.glb` 29 model, katalog kayıtları `assets/models/g/katalog.json`). Girdiler: `docs/_kanit_edirne32/model_durum.md` (kabul/ret, ölçüler) ve `docs/_kanit_edirne32/kare_bulgulari_c13.md` (benim 31 karelik öğe öğe incelemem; ÇEVRE maddeleri senin). Dal: `wip/edirne32` (tabandan aç).

## Neden
Sahibi 17e karelerinde hâlâ hata olduğunu söyledi. Karakter ve eşya hataları 0.99.139 ve 0.99.140'ta bende (kitap modeli, okuma ve yazma pozu, nişangâh, Vlad'ın bıçağı, su sıçraması, birinci şahıs el, yarasa gölgesi, yana açık kollar, soluk eller). Kalan büyük kusur ÇEVRE: `scripts/level/edirne_palace.gd` (1021 satır) baştan sona eski prosedürel kalemle kurulu. Gerçekçi karakter modellerinin yanında iki ayrı görsel dil oluşuyor (TEK GÖRSEL DİL ihlali, GÖRSEL İNDİRİM YASAK):
- **Ağaçlar:** çınar tepesi düz koyu çokgen levha; servi koni; meyve ağaçları top üstüne top.
- **Şimşir:** kara konturlu yuvarlak öbeklerin dizisi ("sosis").
- **Zemin:** düz tek renk açık yeşil (çim dokusu yok).
- **Havuz:** fıskiye düz beyaz sekizgen levha.
- **Köşkler:** kutu sütun, düz kiremit prizma.
- **Kütüphane:** raflar kara konturlu, kitaplar renkli kutucuklar; gök küresi noktalı top; usturlap levha; sedir kırmızı kutu + sarı yastık kutuları; masadaki kitaplar kutu.
- **Dershane:** rahleler ve minderler kutu.
- **Rehine avlusu:**
  - Vlad'ın taburesi kutu, kütüğü sekizgen silindir;
  - sopa demeti kara konturlu çubuk yelpazesi;
  - mangal turuncu silindir;
  - rehine odaları beyaz kutu, kapıları düz dikdörtgen;
  - nişan tahtası levha.
- **Ufuk:** Eski Cami, Üç Şerefeli, Muradiye kutu ve küre.

## Elindeki modeller (taban dalında, `GModel.koy` ile; katalogda gerçek ölçü `gercek` ve `ref`)
- **Bahçe:** `edirne_cinar` (13 m), `edirne_servi` (9 m), `edirne_nar_agaci` (3 m), `edirne_elma_agaci` (3,8 m), `edirne_simsir_bordur` (2 × 0,55 × 0,5 m parça), `edirne_lale_tarhi` (2,6 × 1,4), `edirne_gul_tarhi` (3 × 1,2), `edirne_asma_cardagi` (3,5 × 3,5 × 2,7), `edirne_tas_seki` (2 m), `edirne_fiskiye` (AYRI süs havuzu: 3 m sekizgen mermer havuz + ortada fıskiye; genişliği 3 m olacak biçimde ölçekle. Tolga'nın düştüğü büyük havuzun İÇİNE KOYMA: bahçede kendi yerine), `edirne_bakir_sini`. `edirne_nar_agaci` YOK (üretiliyor; gelirse paket dalına eklerim, gelmezse yerine `edirne_elma_agaci`).
- **Kütüphane ve dershane:** `edirne_kitaplik` (1,8 × 2,3 × 0,4: kitaplar Osmanlı usulü yatık), `edirne_yazi_masasi` (1,6 × 0,7 × 0,72), `edirne_gok_kuresi` (1,2), `edirne_usturlap_askisi` (1,5), `edirne_kandillik`, `edirne_harita_levhasi`, `edirne_kursu_mushaf`, `edirne_divit_hokka`, `edirne_minder`, `edirne_sedir_yastikli` (2,2 × 0,8), `edirne_hat_levhasi`; önceden olanlar: `otag_ici_rahle`, `otag_ici_buyuk_hali`, `otag_ici_hali2`, `otag_ici_sedir`.
- **Rehine avlusu:** `edirne_kutuk_tabure` (0,45), `edirne_yontma_kutugu` (1 m), `edirne_sopa_demeti` (1,2), `edirne_ok_sadagi`; önceden olanlar: `esya_nisan_hedefi` (1,3), `otag_ici_mangal`.
- **Yapı ve ufuk:** `edirne_avlu_duvari` (4 m parça, 4,6 m boy), `edirne_rehine_odalari` (8 × 4 × 3,5), `edirne_eski_cami`, `edirne_uc_serefeli_insaat`; önceden olan `edirne_saray_kapisi`.
- Pakete girmeyen ya da reddedilen ad varsa durum notu: `docs/_kanit_edirne32/model_durum.md` (taban dalında; ben yazdım). Reddedilen modeli KULLANMA.
- Modelin yoksa ya da zayıfsa: `docs/_kanit_edirne32/model_iste.md` (ad, ölçü, tarif, neden). Kredi bende; ben üretir, paket dalına koyarım. Sen o sırada öbür alanlarla ilerle.

## Hedef (oda/alan başına HEP YA DA HİÇ: bir alanda hem model hem eski kutu aynı türden kalmaz)
1. **Bahçe avlusu:**
   - çınarlar, serviler, nar ve elma ağaçları, şimşir bordürler (yolların kenarında, geçişler açık), lale ve gül tarhları, asma çardağı (altında `edirne_sedir_yastikli` ve `edirne_bakir_sini`), taş sekiler, fıskiye;
   - zemin oyunun ortak zemin kitaplığıyla (`scripts/level/zemin.gd`: çim, yol aşınması, ağaç dibi), düz tek renk kalmaz;
   - taş yollar `set_pattern(... "flagstone")` yerine dokulu ve kenarı çimle birleşen.
2. **Havuz:** mermer kenar dokulu (tek görsel dil). Ortadaki eski fıskiye (beyaz sekizgen "mantar masa" + üst üste saydam toplar `_jet`) KALKAR: yerine havuzun kenar mermeriyle aynı malzemeden küçük lale/tomurcuk ağızlı fıskiye başı (dokulu, kontursuz) ve ince, saydam, küçük damlalı su sütunu (parçacık; kameraya yakın solar, `Vfx._yakin_sol` gibi). Çarpışma, su yüksekliği, Tolga'nın düşüp çıkma yolu (`interlude_edirne.gd` `_wade_out`, `RIM_H`, `WATER_Y`) DEĞİŞMEZ.
3. **Duvarlar:** `edirne_avlu_duvari` parçaları (4 m), köşelerde ve kapıda düzgün birleşim; çarpışma kutuları bugünkü gibi (görünmez katı + görünen model). Saray kapısı modeli.
4. **Dershane köşkü:**
   - yükseltilmiş ahşap döşeme, sütunlar ve saçak dokulu;
   - iç: halı, minderler (`edirne_minder`), rahleler (`otag_ici_rahle`), hat levhası;
   - hocanın değneği ve sahne noktaları (`HOCA_SPOT`, `MEHMED_DERS`, `TOLGA_DERS`) aynı.
5. **Kütüphane köşkü:**
   - raflar `edirne_kitaplik`;
   - masa `edirne_yazi_masasi`, üstünde kapalı ciltler (`esya_kitap`, `esya_sehzade_defteri`), açık kitap (`esya_acik_kitap_kirmizi`), divit ve hokka;
   - gök küresi ve usturlap modeli (şehzadenin döndürdüğü halka/ağ varsa model parçası ya da gizli pivot);
   - kandillik, harita levhası, kürsüde mushaf, sedir, halı.
   - **Korunacak sahne noktaları:**
     - `palace.shelf_book` (raftaki İskendernâme): şehzade uzanıp alır, bir rafta durur, görünür bir kırmızı meşin cilt;
     - `LIB_TABLE`, `ASTRO_*`, `GLOBE_*`, `SHELF_STAND`;
     - pencere ışığı.
6. **Rehine avlusu:**
   - Vlad `edirne_kutuk_tabure`'de oturur;
   - önünde `edirne_yontma_kutugu`, yanına yaslı `edirne_sopa_demeti`;
   - mangal (`otag_ici_mangal`; `light_brazier` ateşi yerinde), nişan hedefi (`esya_nisan_hedefi`), ok sadağı, rehine odaları modeli.
   - `VLAD_SPOT`, `LOG`, `BRAZIER`, `BUTT`, Radu'nun okları (tahtaya saplanma noktası) aynı.
   - Yerdeki eski kutu talaşlar (`_courtyard` "Talaş") kalkar; yontarken düşen talaş Person'da (0.99.139: bıçağın ağzından kıvrık halka) kalır.
7. **Ufuk:** Eski Cami ve yapımdaki Üç Şerefeli model, ölçüye ve uzaklığa uygun; Muradiye ve şehir damları için modelin yoksa uzak siluet tek görsel dilde (kontursuz, dokulu) ya da `model_iste.md`.
8. **Yarasa (28_bat):** YAPILDI (0.99.140, bende: duvarda düz siluet gölge). Dokunma.
9. **Bahçedeki okuma halısı ve MAVİ KUTU minder** (`_garden` "Okuma halısı ve minder"): halı dokulu (`otag_ici_hali2` ya da dokulu kilim), minder `edirne_minder`. Kutu kalmaz.
10. **Vlad'ın yontma kütüğü** (`edirne_yontma_kutugu`, 1 × 0,45 m) Vlad oturuşuna göre: eski sekizgen kütük oturan çocuğun göğsüne kadar çıkıyordu (c13 karesi 21); kütüğün üstü oturan çocuğun dizi hizasında.

## Kanıt (tam boy, `docs/_kanit_edirne32/kare/`, xvfb 1600×900 `--rendering-driver opengl3`)
- 17e canlı çekimi, önce|sonra (aynı anlar):
  `--chapter=17 --shots=<dizin> --flag=shots17:edirne_live --flag=shots_variant:edirne_legend --bag=phone,book,selfie,cube`.
  31 karenin hepsi.
- Her alan için ayrıca göz hizası (1,6 m) ve 0,5–3 m yakın kareler: havuz kenarı, çınar altı, şimşir, köşk içi, kütüphane masası, raf, Vlad'ın köşesi.
- `sahip_*`: sahibine 8–10 kare.
- Her karede kontrol listesi: KUTU, havada/gömük, iç içe, kara kontur, iki üslup, ölçek (insan boyuna göre), kara boşluk, doygun renk, özdeş kopya dizisi (ağaçlar döndürülüp ölçeklenerek çeşitlenir).

## Testler
- Parse PASS.
- 17'nin üç çeşidi ×3 (`MAXFPS=20`):
  - `--chapter=17 --autotest=edirne_policy`;
  - `--chapter=17 --autotest=edirne_none`;
  - `--chapter=17 --autotest=edirne_legend --bag=phone,book,selfie,cube`.
- VISAUDIT, WALKTHRU, ZFIGHT, GDERIAUDIT esya_havada, AYAKAUDIT: hepsi 0. Yükleme süresi önce|sonra (`YUKLEMEAUDIT`).
- Tam paket `tests/run_tests.sh` dört parça. Paket sürerken çalışma ağacında düzenleme YOK.

## Kurallar
- GÖRSEL İNDİRİM YASAK; KUTU YASAĞI; HAVADA DURAN HİÇBİR ŞEY OLMAZ; TEK GÖRSEL DİL; oda/alan başına hep ya da hiç.
- Replik, ses, sahne akışı, sahne noktaları, denge DEĞİŞMEZ. Çarpışmalar ancak modelle uyumlu olacak kadar değişir; yürüme yolları açık kalır (WALKTHRU).
- **Yasaklar:**
  - oturum, zamanlayıcı, bildirim ve ajan açma araçları;
  - Tripo ya da başka model üretim isteği; ses üretimi; PR;
  - `pkill`/`killall` (yalnız `kill <pid>`);
  - `main`'e ya da başka dala gönderim;
  - görev dışı dosya düzenleme; izin istemi doğuran komutlar;
  - `.git/` ya da `.gitignore` yazma; `git config`; `git clean`;
  - `sudo` (apt-get dışında);
  - `rm/mv/cp -r` hedefinde kabuk değişkeni;
  - `bash -c`; `until`/`while`-`sleep` döngüleri;
  - denetim susturma, ölçüt gevşetme.
- **Düzenlenebilir:** `scripts/level/edirne_palace.gd`, `scripts/interlude_edirne.gd` (YALNIZ saray nesnelerine yapılan başvurular: `palace.*` alanları; yerleşim noktaları sabit kalır. Bu dosyanın karakter/eşya kısımlarını ben de düzenliyorum: birleşmede çakışma olmasın diye karakter ve eşya satırlarına, `_bat_*`, `_fetch_rod`, `fez` bloklarına DOKUNMA), yeni `scripts/level/edirne_*.gd` yardımcıları, `tests/_edirne32/` ve kanıt dosyaları.
- **Dokunulmaz:** `scripts/npc/*`, `scripts/player/*`, `scripts/world/gmodel.gd`, `katalog.json`, `scripts/level/zemin.gd` (yalnız kullan), `props.gd`, `items.gd`, öbür bölümler.

## Fazlar (her biri `docs/_kanit_edirne32/durum.md`'de `## Faz X: TAMAM`, kaydet ve gönder)
- **0:** önce kareleri (31 + yakınlar), model ölçü tablosu (katalog `gercek` ↔ oyunda), yerleşim planı (alan × model × konum).
- **A:** bahçe + havuz + duvarlar + zemin.
- **B:** dershane + kütüphane.
- **C:** rehine avlusu + ufuk + yarasa.
- **D:** tam doğrulama + rapor. Rapor bitince durum.md'nin İLK satırı `# G32 durum: BİTTİ`.

## Rapor (`docs/_kanit_edirne32/rapor.md`)
1. Alan → yapılan → kare.
2. Model → kullanıldı/kullanılmadı ve nedeni.
3. Testler (çıktılarıyla).
4. Yükleme süresi ve çizim/üçgen önce|sonra.
5. Hâlâ kötü olanlar.
6. Model iste.

## Süre
1 gün.

## DÜZELTMELER (danışman incelemesi, 7 Aralık; BAĞLAYICIDIR, yukarıdakiyle çelişirse bu geçerli)
**Kapsam (hep ya da hiç: aşağıdakilerin hepsi senin; "kutu kalmadı" ancak bunlar da bitince yazılır):**
1. Dershane içi: İznik çini kuşağı (45° kutular), iki kafesli pencere (eğik çıtalar), lacivert tavandaki 117 altın "yıldız" kutusu, köşe kitaplığı ve kutu kitapları, halka avize (+ "yumurta" lambalar), hocanın postu ve rahlesi, rahlelerdeki kutu açık kitaplar, değnek rafı, taş basamak.
2. Kütüphane içi: yıldızlı tavan ve iki halka madalyon, 9 revzen (`d.glow` kutuları), doğu kafesli penceresi `_window`, harita altındaki sandık ve tomarlar, masadaki eğik kitap sehpası ve açık Rumca kitap, kamış kalemler, rıhdan, açık cephe kirişi ve altın çizgi, giriş basamağı, halıdaki altın baklava.
3. Köşk kabukları (dershane, kütüphane; sıva duvar, sütun ve dikmeler, saçak, `Props.prism` kiremit çatı): modeli yok. KARAR: dokulu prosedürel kabul (sıva, ahşap, kiremit dokusu; kontursuz; düz renk yok; oyunun zemin/doku kitaplığından ya da üretilen dokuyla). Tavan: kutu yıldızlar kalkar; boyalı ahşap tavan dokusu (tek düzlem, desenli doku). Pencere kafesleri: alfa dokulu tek düzlem (çıta kutuları kalkar). Revzen: renkli cam dokulu düzlem. Avize: `edirne_kandillik` modeli (iki odada).
4. `palace.notebook` (masadaki defter; şu an üç kutu + yassı top): `EsyaModel.kur("esya_sehzade_defteri", ...)` ile; düğüm ve konumu aynı.
5. Etiketler: "RABBİ ZİDNÎ İLMÂ" etiketi kalkar, yerine `edirne_hat_levhasi` (yazısı modelde). Masadaki "ŞEHNÂME" etiketi kalkar (cilt modeli).
6. Harita: `edirne_harita_levhasi` konursa `_map_mat`, `NotebookArt.map_texture` ve `_process`'teki harita güncellemesi ve harita çubukları temizlenir (tek harita).
7. Kapı ve duvar: kiremit duvar başlığı kutuları, kemer kutusu, prizma alınlık, 18 çivi topu, kanat çizgisi: kapı `edirne_saray_kapisi` modeliyle; duvar başlığı duvar parçasında.
8. Bahçe: `_flower_bed` taş kenar topları ve toprak tümseği tarh modeliyle kalkar; güney duvarındaki 8 gül tarhı `edirne_gul_tarhi`; çardaktaki üzüm salkımı topları ve sinideki ibrik/bardak kutuları (sini modeliyle; ibrik yoksa kalkar ya da `model_iste`). Duvar dibindeki 9 servi: özdeş dizi olmasın: aralık 2,4–3,2 m, boy %85–110, Y dönüşü rastgele (tohumlu).
9. Havuz dibi düz `6a8a8a` kutu ve dış zemin (1400 × 1400 düz `a89a72`): dokulu. Zemin: `zemin.gd` "trakya" yöresi (bahçe çimi, yol aşınması, ağaç dibi).
10. Rehine avlusu: mangal kömürleri ve `light_brazier`'deki köz topları: model mangalın içine oturan köz (dokulu, ışıyan); nişan tahtası ayakları ve kara göbek topu: `esya_nisan_hedefi`.
11. Ufuk: `Scenery.hills`, Muradiye tepesi (70 m'lik top), 260 `house_mesh` dam, `cypress_mesh`, duman sütunları: tepeler dokulu arazi ya da uzak siluet (kontursuz); damlar için katalogdaki `edirne_edirne_evi` kullanılabilir (seyrek, uzak); servi `edirne_servi`.
12. Katalogda başka paketlerden `edirne_*` kayıtları var (`edirne_karli_*`, `edirne_saray_kapisi2`, döküm takımı): YALNIZ `model_durum.md` kabul listesindekiler + `edirne_edirne_evi` (uzak dam) + `edirne_saray_kapisi`. Karlılar KULLANILMAZ (yaz sahnesi).
13. `GMODEL=0` ya da model eksik (`GModel.koy` null): eski prosedürel parça yedek olarak kurulur (bugünkü kod), ama varsayılanda (modeller açık) hiçbir alan iki üsluplu kalmaz.
14. Interlude'un saraya eklediği eşyalar (ızgara çubukları, şişler, poliçe kâğıdı, çentikler, ok ve yay) BENDE; senin raporunda "bende" diye geçsin.

**Düzeltmeler:**
15. `esya_kitap`, `esya_sehzade_defteri`, `esya_acik_kitap_kirmizi` GModel kataloğunda değil: `EsyaModel.kur(ad, AABB, {...})` ile kurulur.
16. `edirne_nar_agaci` listeden çıktı; yerine `edirne_elma_agaci` (boy %80–95) ya da paket dalına gelirse onu kullan.
17. Süs havuzu (`edirne_fiskiye`): ölçek ESASI genişlik 3,0 m (katalogdaki boy 0,9 değil). Yer: bahçenin batı yarısında, yürüme çizgilerinin dışında, büyük havuzdan ≥ 6 m; WALKTHRU ile doğrula.
18. Ölçüsüz kayıtlar için hedef: kapı açıklığı 3,6 × 3,4 m, kemer 5,6 × 6,2 m; mangal ağzı 0,56 m yükseklikte, çarpışma ≤ 0,6 × 0,6 m; rahle boyu 0,35 m; kütüphane sediri derinliği ≤ 0,6 m.
19. Yarasa Faz C'de YOK (yapıldı). Ancak gölge eski rehine yapısının yüzüne sabit (`_bat_shadow`: x = -WALL_X + 3,42, y 2,0, z -5,6; ≈1,8 × 0,9 m). Rehine odaları modelini yerleştirirken düz duvar yüzü bu noktada kalsın; kalmıyorsa `_bat_shadow` içindeki YALNIZ `wall_x` ve `bat.position` satırını yeni yüze güncelle (izin).
20. Kütük: interlude sini, poliçe, mühür ve çentikleri `LOG + 0,665–0,68` ve `y 0,5, z +0,245`'e koyuyor. KARAR: kütüğün üstü bugünkü yükseklikte (≈0,66) kalır: yontma kütüğü iki kısa takoz/kütük üstünde (dokulu, model parçası ya da `edirne_kutuk_tabure` ölçekli) ya da kütük modeli yüksekliği 0,66 olacak biçimde; Vlad'ın oturuşu ve elleri buna göre. Hedef 10'daki "diz hizası" cümlesi İPTAL.
21. ZFIGHT: `tests/zfight_check.gd` çalışma anında kurulan sarayı taramaz. `tests/_edirne32/` altında `EdirnePalace.new()` üstünde eş düzlem/örtüşen yüzey denetimi yaz (aynı düzlemde ±2 mm üst üste iki görünür yüzey = hata); 0.
22. Esya havada: `GDERI=1 GDERILISTE=1` ile koş; `GDERIAUDIT_ADAY esya_havada` satırları 0.
23. Tam paket: `SHARDS=4 SHARD=0..3 GDERI=1 MAXFPS=20 GODOT=<godot> bash tests/run_tests.sh` (dört parça ayrı süreç). Parse: `godot --headless --path . res://tests/parse_check.tscn` → `PARSECHECK PASS`. Parça çıkış kodu ve `FAIL` satırları ikisi de okunur (süre ölçen STREETCHECK yükte düşebilir: tek başına yeniden ölç, rapora yaz).
24. Çınar: 4 çınar (`TREES`) kalır; yakın kare "çınar altı" gövde ve gölge göz hizasında, taç yakın planda olmasın.
25. Parça ölçüleri: duvar parçaları boyca ±%15 ölçeklenebilir, köşede bindirme gizli; kalınlık 0,8'e ölçeklenir. Şimşir 2 m parçalar bindirerek dizilir (son parça kısaltılmaz, bindirilir), geçişler açık. Kitaplık: yan yana birimler; yükseklik oda yüksekliğine göre en çok 2,6 m (oran korunarak).
26. Masa (`edirne_yazi_masasi` 1,6 × 0,7): uzun ekseni eski masa gibi kuzey-güney; masadaki eşya konumları (palace alanları: Şehnâme, defter, açık kitap, divit) yeni masanın üstüne taşınır (masadan taşmaz), çarpışma kutusu masaya göre.
27. Sedir: çardak altında `edirne_sedir_yastikli`; kütüphane pencere altında `otag_ici_sedir` (derinlik ≤ 0,6; `ASTRO_SPOT` yolunda ≥ 0,8 m açıklık).

**Riskler (sahne akışı bozulmasın):**
28. Interlude'un kullandığı `palace.rod`, `palace.shelf_book`, `palace.notebook`, `palace.astro`, `palace.light_brazier()` aynı ad, aynı konum, `visible` ve `global_position` çalışır. `palace.astro` altında `Rete` ve `Rule` adlı düğümler KALIR (`_spin_astro` döndürür; usturlap modelinin halkası ayrı pivotlu düğüm olarak), disk `ASTRO_STAND + 1,25 m` yüksekliğinde.
29. `shelf_book`: rafta, zeminden ≈0,8 m, `SHELF_STAND.x` hizasında; yeni kitaplıkta bir raf bu yükseklikte olsun; kitap rafa oturur (havada/gömük değil). Raftaki cilt `esya_sehzade_defteri` boyunda.
30. Rehine odaları modeli 8 m: batı duvarında boşluk kalmasın (iki birim ya da birim + avlu duvarı); `BRAZIER`, `RADU_WATCH`, `RADU_TRAY`, `COOK_SPOT` çevresinde ≥ 0,8 m yürüme açıklığı (WALKTHRU, insolid 0).
31. Mangal: ızgara `BRAZIER + 0,64`, alev `+0,52`, kıvılcım `+0,7`, buhar `+0,75` sabit: model ağzı bunlara göre. Nişan: oklar `BUTT + (±0,3; 1,0 ± 0,25; z +0,17)`'ye saplanır: hedef yüzü bu düzlemde, merkezi 1,0 m.
32. Minder: `edirne_minder` 0,18 → oturma minderleri en çok 0,06–0,08 kalınlığa basılır (oturanlar `FLOOR_H`'de sabit, gömülmez). Vlad'ın taburesi 0,34 m yüksekliğe ölçeklenir.
33. Basamaklar (dershane z 11,0–11,5 üst y 0,15; kütüphane x 12,5–13,0 üst y 0,15), sütunlar (x ±1,6; yol x 0,6), pabuç noktası (0,4; 0,15; 11,15) geometride aynı.
34. Kapı modeli içeri 1 m'den fazla taşmaz (muhafızlar `GATE + (±2,4; 0; 1,2)`, Halil `GATE_IN` z −15,5). Büyük havuzun yeni fıskiye başı çarpışma eklemez; `_jet` döngüsü fıskiyeyle birlikte kalkar.
35. Kütüphane doğu duvarı: sedir/usturlap/küre arasında şehzade yolu açık. Çınar taçları köşk saçaklarına girmez.
36. Yükleme: ≈30 GLB ilk yüklemede `YUKLEMEAUDIT_KESIN` yapabilir. İZİN: `scripts/chapter17.gd` ya da `scripts/interlude_edirne.gd`'de YALNIZ sarayı kurmadan önce `GModel.on_yukle([...])` (ya da eşdeğeri) çağrısı eklenebilir; yükleme denetimi 0.

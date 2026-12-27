**BU GÖREV ONAYLIDIR. Onay ya da soru beklemeden HEMEN başla, sonuna kadar kendi başına çalış, bitince rapor ver. Kimseye soru sorma; takılırsan bulduğunu rapora yaz ve en iyi kararla devam et. Dal oluşturmak, her adımda kaydetmek ve yalnız kendi dalına (`wip/kum_d1`) göndermek önceden onaylıdır.**

# KUM HAVUZU D1 (Opus): mini editör — düz ovada 15 varlık, adlı nokta, tetik hacmi, `.kum` v1

Depo: `TradersEntertainment/nothistorygame` (yerelde klonla). Taban: `wip/ist2-birlesik`in bu görev yazısını içeren kaydı (3f8ae324 = D0 + bu yazı). Kendi dalın: `wip/kum_d1` (tabandan aç, yalnız buraya gönder).

## Neden
Oyun sahibi bir "kum havuzu" istiyor:
- oyundaki her şey koyulabilir bir varlık olacak;
- oyuncu ve biz bu varlıkları koyup taşıyacak, kaydedip yükleyeceğiz;
- bütün bölümler ileride bu sistemle, sabit bir haritada kurulacak.

Plan `devir/KUM_HAVUZU_PLANI.md`'de (mstrbought deposunda; özeti aşağıda). Bu ilk adımın (D1) amacı, aracın çekirdeğini küçük ama sağlam kurmak: düz bir ovada varlık koy, taşı, döndür, sil, kaydet, yükle.

D0'ın çıktılarını oku:
- `docs/_kum/D0_OZET.md`;
- `docs/_kum/VARLIK_ENVANTERI.md`: dört sınıf ve **ilk 15 varlık önerisi**;
- `docs/_kum/BOLUM_MATRISI.md`;
- `docs/_kum/DAVRANIS_ENVANTERI.md`;
- ölçüm sahnesi `scenes/kum/asker_olcum.tscn` (`scripts/kum/asker_olcum.gd`): ova, RTS kamerası ve arayüz kalıbı oradan alınır.

## Bugünkü yapı (doğrula)
- **Gizli menü:** başlık ekranında "yarat" (`scripts/ui/hud.gd` `CREATOR_CODE`) → `CreatorMenu` (`scripts/ui/creator_menu.gd`). "kum" bölümü ve ilk kart (`asker_olcum`) D0'da eklendi (`C_KUM`, `_section("kum", ...)`). `tests/creator_check.gd`'nin `SECTIONS` listesinde "kum" var. Kartın kapağı ZORUNLU (`assets/art/covers/*.png`, 1920×1080).
- **Ova:** `asker_olcum.gd` `_dunya()`:
  - gök, güneş ve `PlaneMesh` zemin;
  - zemin malzemesi `Zemin.kutu_zemin(gm, Color("5f6e36"), "ordugah", …)` ile kurulur. Düz levhada köşe rengi yok; ipucu verilmezse zemin beyaz çıkar.
  - Çarpışma `WorldBoundaryShape3D`.
  - Sahneye eklenen her `WorldEnvironment` ve `DirectionalLight3D`'ye ortak görünüm (`Look`) kendiliğinden uygulanır.
- **Varlık kurucuları** (envanterdeki "ilk 15"; her birinin imzasını ve bağımlılığını OKUYARAK doğrula):
  - Çadır: `scripts/world/ist/ordugah_cadir.gd` `mesh(kind)`. Türler ve bugünkü yerleşimi `ordugah_kit.gd`'de (`tent_mesh/tent_lod`).
  - Ev tipleri: `scripts/world/ist/evler.gd` `build_sira_ev / build_dukkanli_ev / build_kule_ev / build_kulube (host, k, lod, tohum)` (`:108-125`, `ev(...)`).
  - Ağaç: bitki kit kimlikleri (`IstSehir.catalog_all()` sonrası `IstSehir.KITS`; `scripts/world/ist/bitki.gd` `catalog()`).
  - Eşya: `scripts/level/kit.gd` `Kit.prop(parent, ad, pos, yaw, scale)`. 91 CC0 model (`assets/models/props/*.gltf`): Barrel, Crate_Wooden, Stall_Empty, Stall_Cart_Empty, Banner_1…
  - At: `Kit.horse(...)` / `scripts/npc/horse.gd`.
  - Merdiven: `scripts/level/ladder.gd` (`Ladder`).
  - Asker: `Crowd.ottoman / Crowd.byzantine` pişmiş figür (`scripts/npc/crowd.gd`). Tam karakter `Soldier` / `Person` ölçüm sahnesindeki gibi.
  - Top: ortak kurucu YOK. Bölümlere gömülü: `scripts/arena.gd:344 _build_gun`, `chapter29o.gd:527`, `chapter30.gd:119`, `level/bogaz.gd:345`, `level/edirne_yard.gd:360`. Birini (öneri `arena.gd`) `scripts/kum/` altına KOPYALA; görünüş birebir aynı kalır. Bölüm dosyasına dokunma.

## Hedef
### 1. Kum çekirdeği (`scripts/kum/`)
1. **`katalog.gd` (`KumKatalog`):** her varlık bir kayıt.
   - Alanlar: `kimlik`, `ad` (tr/en), kategori, sınıf (tekil / serpme / anıt / bağlam), kurucu (mevcut fonksiyonu sarar), ayak izi, yerleşme kuralı (zemine otur, eğim sınırı), çarpışma, LOD, ayarlar (taraf, renk, boy, tohum), simge.
   - **Kural:** bir varlık = bir kök düğüm + kendi çarpışması. Seçim AABB ile. Düzenlemede birleştirme/pişirme yok.
   - İlk 15 varlık kayıtlı olur. Envanterdeki listeden sapma olursa gerekçesi rapora yazılır.
   - Simgeler: varlığın kendi önizlemesinden üretilir (SubViewport, 128×128), elle çizim yok.
2. **`belge.gd` (`KumBelge`):** `.kum` v1 okuma, yazma, doğrulama.
   - Biçim JSON:
     ```
     {"surum": 1, "set": "ova", "varliklar": [{"kimlik": "v0001", "kayit": "cadir_buyuk", "konum": [x, y, z], "yaw": 0.0, "olcek": 1.0, "tohum": 123, "ayar": {}}],
      "noktalar": [{"ad": "baslangic", "tur": "baslangic", "konum": [..], "yaw": 0.0}],
      "tetikler": [{"ad": "kapi_onu", "konum": [..], "boyut": [..], "yaw": 0.0}], "goc": {}}
     ```
   - Yalnız JSON türleri. `str_to_var` / `var_to_str` YASAK.
   - Sayılar mm'ye yuvarlanır; anahtar sırası sabit. Aynı belge her yazışta aynı baytları verir.
   - Bilinmeyen `kayit` sessizce atlanmaz: hata satırı basar, yükleme sürer, raporlanır.
   - `goc` (kimlik göç tablosu) boş da olsa okunur ve uygulanır.
3. **`yukleyici.gd` (`KumSahne`):** bir belgeden sahne ağacı kurar. Her varlık kendi kök düğümü + çarpışması.
   - Adlı nokta arayüzü: `sahne.nokta("ad") -> Transform3D`.
   - Tetik arayüzü: `sahne.tetik("ad")` sinyali (oyuncu ya da `persons` grubundan biri girince).
   - Olmayan bir ada başvuru YÜKSEK SESLE hata verir (`push_error` + `KUMREF eksik=ad` satırı).
   - Belirlenim: aynı belge → aynı statik ağaç. Karma testi var (aşağıda).

### 2. Editör sahnesi `scenes/kum/editor.tscn` (Player'sız)
- **Ova:** D0'ın ovası. Ortak bir `scripts/kum/ova.gd`'ye çıkarılırsa `asker_olcum.gd` da onu kullanır; ölçüm sahnesinin davranışı aynı kalır, testi geçer.
- **Kamera (RTS):**
  - WASD/oklar kaydırır, tekerlek yakınlaştırır, Q/E döndürür;
  - orta tuşla sürüklenir;
  - "F": seçili varlığa odaklanır;
  - "G": göz hizası önizlemesi (1,7 m, fareyle bakış; Esc ile geri).
- **Palet:** sol panelde 15 varlık, simge + ad, kategoriye göre.
- **Koy:** seçili varlığın hayaleti (yarı saydam) fare altında zemine oturur; sol tık koyar.
  - Shift: aynı varlıktan art arda koyar.
  - Zemine oturtma kaydın kuralıyla: ayak izinin en alçak köşesi zemine. HAVADA DURAN YOK.
- **Seçim ve düzenleme:**
  - tıkla seç (AABB ışın testi);
  - sürükle taşı (zemin üstünde);
  - R / Shift+R ile ±15° döndür;
  - Del sil;
  - Ctrl+Z / Ctrl+Y geri al ve yinele, en az 50 adım;
  - seçili varlığın tohumu ve ayarları sağ panelde.
- **Adlı nokta:** "Nokta" aracıyla konur.
  - Türler: başlangıç, konuşmacı yeri, bakış hedefi, doğma.
  - Ad yazılır; sahnede işaret direği ve ad etiketi görünür. Etiket yalnız editörde; oyun kurulumunda görünmez.
- **Tetik hacmi:** "Tetik" aracıyla kutu çizilir (iki tık ya da sürükle), adı yazılır. Editörde yarı saydam çerçeve.
- **Kaydet / yükle:**
  - F5 kaydeder (`user://kum/deneme.kum`), F9 yükler;
  - "Farklı kaydet / Aç" için basit dosya listesi (`user://kum/`);
  - çıkışta kaydedilmemiş değişiklik uyarısı.
- **Menü:** CreatorMenu'nün "kum" bölümüne "Kum Havuzu (deneme)" kartı.
  - Kapak editörün kendi karesinden, 1920×1080.
  - Dizeler `i18n/strings.csv`'ye yalnız EKLENİR (`UI_KUM_ED_*`; TR + EN); yeniden içe aktarılır.
- Esc ana menüye döner (kaydedilmemişse sorar).

### 3. Testler
- **`tests/_kum/katalog_denetim.tscn`:** her varlık düz zeminde tek başına kurulur ve şunlar denetlenir:
  - havada/gömük: en alçak nokta zeminden ±2 cm;
  - çarpışma ile görsel kutunun uyumu: kesişim ≥ %70; bilinçli farklar kayıtta not;
  - üçgen, çizim ve kurma süresi yazılır (bütçe aşımı satırı: üçgen > 60 bin ya da kurma > 50 ms);
  - aynı tohum iki kez → aynı ağaç karması.
  - Çıktı: `KUMKATALOG PASS/FAIL` + varlık başına satır.
- **`tests/_kum/belge_gidisdonus.tscn`:**
  - altın belge (`tests/_kum/altin.kum`, 15 varlığın hepsi + 4 nokta + 2 tetik) yüklenip yazılınca bayt bayt aynı;
  - kurulan ağacın karması iki kurulumda aynı;
  - tohumlu rastgele 200 varlıklık belge: yaz → oku → yaz aynı;
  - eksik ada başvuru `KUMREF` hatası verir.
  - Çıktı: `KUMBELGE PASS/FAIL`.
- **Editör `--autotest`:** bot 15 varlık + 2 nokta + 1 tetik koyar, birini taşır, birini döndürür, birini siler, geri alır, kaydeder, temizler, yükler ve karmayı karşılaştırır.
  - Çıktı: `KUMEDITOR PASS` + `AUTOTEST PASS`.
- **Paket:** `tests/run_tests.sh`'e TEK blok, yalnız bir parçada (D0'ın asker ölçümü bloğu kalıbı: `{ [ -z "${SHARD:-}" ] || [ "$SHARD" = "1" ]; }`).
- `tests/creator_check.gd` PASS (yeni kartın kapağı ve alt satırı var).

## Kurallar (kesin)
Türkçe çalış, Türkçe yaz. Godot 4.4.1, gl_compatibility, prosedürel GDScript.
- **Sahibinin kuralları:**
  - KUTU YASAĞI;
  - HAVADA DURAN HİÇBİR ŞEY OLMAZ (gömük de yok);
  - TEK GÖRSEL DİL;
  - GÖRSEL İNDİRİM YASAK: editörde konan her varlık oyundaki görünüşünün AYNISI (aynı kurucu, aynı malzeme, aynı dış hat).
- `Person`, `Duelist`, `Melee`, `Props` DEĞİŞMEZ; gerekirse yeni sınıf yazılır. Bölüm dosyaları (`scripts/chapter*.gd`) ve dünya kurucuları (`scripts/world/*`, `scripts/level/*`) değişmez; sarmalayıcılar `scripts/kum/` altında.
- Kum çekirdeği çekirdek koddur: açık, belgelenmiş arayüz (dosya başında ## açıklama), sınıf adları `Kum*`.
- **Sur sözleşmesi ve sondalar aynı kalır** (dokunmadığın hâlde her kayıttan önce bak):
  - `tests/_ist/sur_sozlesme.tscn` → `SURSOZLESME PASS kalem=13 kesim=8`;
  - `tests/_ist/sur_oyun_denetim.tscn` → `SUROYUN nokta=519 havada=0 gomuk=0 katida=0`;
  - `tests/_ist/esya_fizik.tscn` → `ESYATEST PASS`.
- Ana menü değişmez. Kum havuzu D3'ten önce yalnız gizli menüde.

## Doğrulama (çıktılar `docs/_kanit_kum_d1/testler/`)
1. Ayrıştırma PASS (`res://tests/parse_check.tscn`). Sözleşme üçlüsü aynı.
2. `KUMKATALOG PASS`, `KUMBELGE PASS`, editör `--autotest` ×2 PASS.
3. Ölçüm sahnesi `--autotest` PASS (ova ortaklaştırıldıysa). `tests/creator_check.tscn` PASS.
4. Kısa paket: `QUICK=1 tests/run_tests.sh` fail = 0.
5. **Kareler** (TAM BOY, `kare/`):
   - palet ve hayalet;
   - 15 varlık ovada göz hizasında (1,7 m) ve tepeden;
   - her varlık yakından (0,5–3 m) tek tek: havada/gömük yok, oyundakiyle aynı;
   - adlı noktalar ve tetik;
   - kaydet → yükle sonrası aynı kare.
   - Sahibine en iyi 3 kare `kare/sahip_*.jpg`. Kareler DALA KAYDEDİLİR.

## Kanıt → `docs/_kanit_kum_d1/`
- `rapor.md`:
  - her hedef maddesi TAMAM / KISMEN / YAPILMADI;
  - `.kum` v1 şeması;
  - katalog alanları ve 15 kaydın tablosu (üçgen, kurma ms, çarpışma);
  - değişen dosya listesi;
  - "hâlâ kötü olanlar" (dürüst);
  - D2/D3 için öneriler.
- `durum.md`: her kayıtta güncel; iş bitince ilk satırı `# KUM D1 durum: BİTTİ`.

## Dosya sahipliği
Aynı anda başka yardımcı yok.
- **SEN:**
  - `scripts/kum/*` (yeni; `asker_olcum.gd` yalnız ova ortaklaştırması için);
  - `scenes/kum/*`, `tests/_kum/*`;
  - `scripts/ui/creator_menu.gd` (yalnız "kum" bölümüne kart);
  - `i18n/strings.csv` (yalnız `UI_KUM_ED_*` satırları EKLE) ve içe aktarılmış `.translation` dosyaları;
  - `tests/run_tests.sh` (yalnız bir blok);
  - `assets/art/covers/kum_editor.png`.
- **Kimsenin değiştirmediği:** bölüm dosyaları, `scripts/world/*`, `scripts/level/*`, `scripts/npc/*`, `scripts/combat/*`, `project.godot`, `VERSION`, `.github/*`, ses dosyaları.

## KESME SIRASI
Hedef 10–16 saat.
1. Oku ve doğrula: envanter, kurucuların imzaları, ölçüm sahnesi. → `durum.md` + ara kayıt (ilk 40 dakikada).
2. Çekirdek: katalog (önce 5 varlık) + belge + yükleyici + `KUMBELGE` testi → kaydet.
3. Editör: ova, kamera, palet, koy/seç/taşı/döndür/sil, geri al → kaydet.
4. 15 varlığın tamamı + `KUMKATALOG` testi → kaydet.
5. Adlı nokta, tetik, kaydet/yükle, menü kartı, `--autotest` → kaydet.
6. Kareler, rapor, kısa paket.

Her adımın sonunda ayrıştırma ve o ana dek yazılan testler geçer; bozuk ara kayıt bırakma.

## Dayanıklılık ve yasaklar
- **Kayıt:**
  - Her adımın sonunda ve en geç 20 dakikada bir kaydet + gönder (yarım da olsa; kareler dahil).
  - `durum.md` her kayıtta güncel.
  - Kayıt iletisine model adı yazma.
- **Süreçler:**
  - Arka plan işleri ≤ 10 dakika; aynı anda en çok 4 süreç.
  - Bitti bildirimi gelmezse çıktı dosyasını kendin oku.
- **Kurulum:**
  - Godot 4.4.1 linux x86_64 resmi sürümü `~/is/godot/godot` (indir).
  - `timeout 900 ~/is/godot/godot --headless --path . --import`.
  - Pencereli kare: `xvfb-run -a -s "-screen 0 1920x1080x24" ~/is/godot/godot --path . --resolution 1920x1080 …`.
  - xvfb yoksa `sudo apt-get install -y xvfb` (sudo YALNIZ apt-get için).
- **Yasak araçlar ve işler:**
  - Oturum/tetikleyici/zamanlama/bildirim/ajan başlatma araçlarını KULLANMA.
  - PR açma. Yalnız kendi dalına gönder; geçmişi yeniden yazma, zorla gönderme yok; main'e dokunma.
  - `pkill`/`killall` yok (yalnız `kill <pid>`).
  - Ses üretme. Denetim susturma, eşik gevşetme yok.
- **İzin kutusu çıkarabilecek komut yok:**
  - `rm -rf`/`rm -r`/`mv`/`cp -r` hedefinde kabuk değişkeni kullanma (tam yolu elle yaz); silmeyi heredoc zincirine gömme.
  - `bash -c '…'` ya da `until/while … sleep` bekleme döngüsü yazma.
  - Geçici dosyalar yalnız `~/is/` altında.
  - `.git/` içine ve `.gitignore`'a yazma; `git config` ve `git clean` kullanma.
- **Kayda eklenmeyenler:** Godot'nun ürettiği `.import`/`.translation` yan dosyaları (bu görevde değiştirdiğin dizelerin `.translation`'ı HARİÇ) ve ilgisiz `.uid`'ler kayda girmez. Yeni `.gd` dosyalarının `.uid`'si eklenir.
- **Disk:** Payı sınırlı; ham kare yığınlarını iş bitince sil.

## DÜZELTMELER (danışman incelemesi, kod okumasıyla; yukarıdakiyle çelişirse BU BÖLÜM geçerli)

**A. Taban ve depo**
1. D0 tabanda: `wip/ist2-birlesik` = 3f8ae324 (ölçüm sahnesi, `kum_olcum.png` kapağı, envanterler kayıtlı; `creator_check` PASS, 70 kart).
2. Kapakların `.png.import` dosyaları izleniyor: `kum_editor.png` ve `kum_editor.png.import` kayda girer. PNG eklendikten sonra `--import` yeniden koşulur (`creator_check` `ResourceLoader.exists` kullanır).
3. **Paket bloğu:** D0 bloğu parça 2'de ve `LIST` korumalı (`run_tests.sh`: `if [ "${LIST:-0}" != "1" ] && { [ -z "${SHARD:-}" ] || [ "$SHARD" = "2" ]; }; then`).
   - D1 bloğu bu kalıbı aynen kullanır (öneri parça 1) ve parça çıkışından önce durur.
   - QUICK'te de koşar; blok toplamı 5 dakikanın altında kalmalı.
4. **Paketin kapsamadıkları:**
   - `parse_check` yalnız `res://scripts`'i gezer; `tests/_kum/*.gd` hataları orada görünmez. D1 bloğu `SCRIPT ERROR|Parse Error` da arasın.
   - `sur_sozlesme` ve `sur_oyun_denetim` pakette yok; elle koşulur.
   - `check_keys.py` yalnız tam yazılmış `"UI_…"` dizgilerini görür; anahtarlar tam adla yazılsın (`tr("UI_KUM_ED_" + x)` değil).

**B. Kurucular (imza ve bağımlılık)**
5. **Çadır:** `ordugah_cadir.gd:32 mesh(kind)` yalnız BİRİM ölçekli ağ verir; malzeme, ölçek ve çarpışma yok.
   - Doğru sarmalayıcı: `ekle(host, kind, xf, renk, lod, ad)` (`:641`) + `Basis().scaled(Vector3(sx, 1, sz))`.
   - Ölçüler `_tur`'un `sx/sz` alanlarında (`:103-128`; büyük 8×5,5, paşa 12×8). Türler: koni, can, catma, buyuk, pasa, otag, kil, barinak; LOD önekleri `orta_`, `uzak_`.
   - Taban y = 0,1 (`:18`): oba 0,1 m aşağı koyar (`ordugah_oba.gd:195`), otağ +0,06 (`ordugah_otag.gd:42`). Katalog testi en alçak köşeyi ölçüp kayda yazar.
   - Çarpışmayı sarmalayıcı kurar (örnek `ordugah_yerleske.gd:38 solid_box`). Kumaş gölgelendiricisi köşeyi oynatır: AABB ve karma duran ağdan.
6. **Evler:** `build_*` tek başına kurulur ama `ev()` onlarca `Props.solid` gövdesi üretir.
   - Önerilen yol, şehirde görünen pişmiş ağ: `mesh(v, tip, lod)` (`evler.gd:680`) + `shapes(v, tip)` (`:824`). Seçim rapora yazılır.
   - Disk önbelleği `user://ist_onbellek/ev/`; testte `IST_ONBELLEK=yok` (`sokak.gd:256-264`).
   - `IstSehir.v2` statik bayrağı pencere yüksekliğini ve önbellek yolunu değiştirir (`evler.gd:503, 718`). Sarmalayıcı bayrağı açıkça kurar ve geri alır (kalıp `surlar.gd:423-425`). Sabit harita v2 olduğu için `true`.
   - `build_kule_ev` ve `build_kulube` `k`'yi yok sayar: bu kayıtlarda `olcek` kilitli.
7. **Ağaç:** `catalog_all()` bütün `ist` modüllerini yükler; kullanma.
   - Doğrudan `BitkiKit.dugum(tur, lod, olcek, kati)` (`scripts/level/bitki_kit.gd:625`) ya da `IstBitki.build_<tur>(host, k, lod)` (`bitki.gd:270-279`).
   - Tohum etkisiz (ağ türe göre sabit); çeşitlilik `yaw` ve `olcek` ile.
   - Çarpışma yalnız gövde silindiri.
8. **Eşya:** `Kit.prop` çarpışma eklemez ve oyunda hiç çağrılmıyor.
   - Oyunun yolu `Dressing.model("Ad#renk")` → `Kit.prop_parts` (`kit.gd:107`): görünüş aynı, sancak rengi bununla.
   - Çarpışma `Props.solid_model(inst)` ile (yalnız çağrılır, `Props` değişmez).
   - `toon` malzeme ilk kurulumdaki `Props.outlines`'a göre önbelleğe alınır.
9. **At:** tek görsel dil için oyunun binek atı `Horse.new(coat, cloth)` (`scripts/npc/horse.gd:27`, kutu parça yok) kullanılır, `Kit.horse` (FBX) değil.
   - Karma canlandırma durumunu içermez.
   - Çarpışmayı sarmalayıcı ekler (ölçü örneği `kit.gd:215-219`).
10. **Merdiven:** `Ladder.new(height, tilt, color)` (`ladder.gd:16`); gövde `_ready`'de kurulur.
    - AABB ve simge ağaca eklendikten sonra alınır; hayalet de ağaçta olur.
    - Maskesi `0xFFFFFFFF` olan `Area3D` taşır; seçim ve çarpışma ölçümünde sayılmaz.
    - Düz ovada yatık durup üstü boşta kalmasın: kayıtta "bir yüzeye yaslanır" notu ve `egim`/`boy` ayarı. Ovada YERE YATIK konur (havada duran yok).
11. **Asker:** `Crowd.ottoman/byzantine` yalnız `ArrayMesh` verir.
    - Sarmalayıcı `MeshInstance3D` + `material_override = Crowd.material()` + gölge kurar.
    - Çarpışma `place(..., solid=true)` kutusu: 0,5 × min(boy, 1,75) × 0,44.
    - İlk pişirme ≈ 0,1 sn ve `user://crowd_cache`'e yazar: bütçe ikinci kurulumdan ölçülür.
    - Karmaya köşe baytları girmez; yalnız kayıt kimliği, yuvarlanmış dönüşüm ve ayarlar.
12. **Top:** `arena.gd:344` doğru; kopyalanacak görsel yalnız `:349-362` (kundak, iki teker, `Pivot`, namlu, `Muzzle`).
    - `CannonCrew` kopyalanmaz.
    - Çarpışmayı sarmalayıcı ekler.
    - Görsel `Props.box/cyl`: "birebir aynı görünüş" kuralı geçerli, rapora yazılır.

**C. Ova, kamera, menü**
13. **Ova ve kamera:** Ova `ova.gd`'ye çıkarılırsa şunlar korunur: `Zemin.yore("ordugah", sahne_koku)` (çıkışta geri alınır), `_gunes/_cam/_kok`, "Ova" adı, 900 m levha.
    - RTS kamerası için ayrı `KumKamera` yazılır; ölçüm sahnesinin kamera koduna dokunulmaz.
    - Ölçüm `--autotest`'i yeniden koşulur.
14. **Çıkış ve test kalıbı:**
    - Ana menü `res://scenes/main.tscn`, `GameState.change_scene` ile.
    - Editör testi `AUTOTEST PASS chapter=kum_editor` basar ve `get_tree().quit(kod)` ile biter; argümanlar `_arg()` kalıbıyla.
15. **Menü kartı:** `scene`+`setup` çifti tekil. `sub` boş olamaz, `UI_` ile başlayamaz, `^\d+[a-zA-Z]?$` olamaz. Kart "kum" bölümünde ve en sonda.

**D. Belge, tetik, testler**
16. **JSON bayt eşitliği:**
    - Godot `JSON` bütün sayıları `float` okur: `surum` ve `tohum` yazarken `int`'e çevrilir.
    - Sayılar elle biçimlenir (`"%.3f"`, `-0.000` → `0.000`); anahtar sırası elle yazılır. `JSON.stringify`'a güvenilmez.
    - `yaw` DERECE saklanır.
    - Editör bellekte yuvarlanmış değeri tutar; sahne belgeden kurulur.
17. **Tetik:** `Person` ve `Soldier` `Node3D`'dir; `Area3D.body_entered` onları görmez.
    - Tetik `persons` ve `soldiers` üyelerini ve "player" grubunu (CharacterBody3D) konumla, fizik karesinde yoklar.
18. **Hata satırları:** `push_error` testi düşürmez (paket yalnız `SCRIPT ERROR` arar). `KUMREF eksik=ad` `print` ile de basılır ve test bu satırı arar. Kasıtlı hata içeren test kendi PASS/FAIL satırıyla değerlendirilir.
19. **Genel durumlar:**
    - `Props.outlines` kalite ayarından gelir; karma malzeme içermez.
    - `Props.share_meshes`'e dokunulmaz.
    - `Look` ertelenmiş uygulanır: kare almadan önce en az 2 kare beklenir.
    - `Unclip.settle` otomatik testte çalışmaz.
    - GameState otomatik testte `persons` için "havada" denetimi yapar.
20. **Başsız koşu:** `SubViewport` görüntüsü yoktur.
    - Simge üretimi `DisplayServer.get_name() == "headless"` iken atlanır; testler simgeye bağlı olmaz.
    - Hayalet tonu `material_overlay` ile verilir (gölgelendiricili malzemelerde `material_override` görünüşü bozar); pencereli karede doğrulanır.
21. **Dosya yarışı:** Editör `--autotest` sahibinin `user://kum/deneme.kum` dosyasını ezmez. Ayrı ad (`user://kum/_oto_<pid>.kum`) kullanır, bitince siler.

**E. Kurallar, süre, sıra**
22. **Kuralların açılımı:**
    - Eksik çarpışmaları `scripts/kum/` sarmalayıcısı ekler.
    - Seçim çerçevesi, tetik kutusu ve nokta direği editör yardımcısıdır (oyunda görünmez): KUTU YASAĞI'ndan muaf.
23. **Süre:** 10–16 saat alt sınırda; ilk içe aktarma okuma sırasında arka planda başlatılır.
    - Yetişmezse kesilecekler, sırayla:
      a. dosya listesi yerine yalnız F5/F9;
      b. tetikte yalnız iki tık;
      c. sağ panelde yalnız tohum;
      d. "G" önizlemede sabit bakış.
    - Çekirdek, üç test ve 15 kayıt KESİLMEZ.
24. **Sıra:** `KUMKATALOG` testi 2. adıma alınır (ilk 5 varlıkla). Kart, kapakla aynı kayıtta eklenir.

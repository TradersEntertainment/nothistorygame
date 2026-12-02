**BU GÖREV ONAYLIDIR. Onay ya da soru beklemeden HEMEN başla, sonuna kadar kendi başına çalış, bitince rapor ver. Kimseye soru sorma; takılırsan bulduğunu rapora yaz ve en iyi kararla devam et. Dal oluşturmak, her adımda kaydetmek ve yalnız kendi dalına (`wip/kol28b`) göndermek önceden onaylıdır.**

# G28b (Opus): Birinci şahıs kollar gerçek modelle (parmak iskeletli), Tolga'nın kalan elde-tutulanları

Depo: `TradersEntertainment/nothistorygame` (yerelde klonla). Taban: **`wip/aa27fix` (görev yazısının kaydı; 656edb09 + bu yazı)** (0.99.136 + G28 eşyaları + ikinci karakter dalgası + G26c; 0.99.137 adayı). Kendi dalın: `wip/kol28b` (tabandan aç, yalnız buraya gönder). Godot 4.4.1'i kendin kur (başsız; `--import`, sonra `res://tests/parse_check.tscn`). Blender için `pip install bpy` (Blender'ın Python modülü; paket kayıtlarına erişim açık) ya da Blender 4.2 LTS ikili dosyası.

## Neden
- Sahibinin isteği: "her şey artık Tripo sayesinde gerçek", "tam bir AA çalışma". G28 Tolga'nın eşyalarını gerçek modele geçirdi (0.99.136'da varsayılan açık), ama birinci şahıs el bugün çizgi film `HandRig`: düz renk avuç, silindir parmaklar. Aynı karede gerçekçi eşya + oyuncak el = iki üslup (G28 rapor §5).
- G28 KARAR 3: kişi modelinin eli birinci şahısta kullanılamaz (3,6 doku px/cm, köşeli parmak). Bu yüzden yalnız ön kol + el modelleri üretildi.

## Girdiler (paket dalı `wip/gmekan-paket` 24a40d09 ve sonrası; her faz başında `git fetch` + birleştir)
- `assets/models/g/kol/`: `kol_tolga` (siyah redingot kolu), `kol_tolga_pijama` (açık mavi-beyaz çizgili), `kol_tolga_kaftan` (kızıl-kahve kaftan kolu redingotun üstünde), `kol_hikmet` (kahve hırka + pijama manşeti, bilekte koli bandı), `kol_nihat` (gri 1920 takım + beyaz manşet). Her biri ~29 bin üçgen, doku 4096 JPEG (küçültülmedi). İskeletsiz, dinlenme pozunda düz açık el, ön kol dirsekten bileğe. Ağ birim kutuya sıkıştırılmış ve eksen hizalı DEĞİL (DÜZELTME 1). Katalog `kol` kategorisi.
- Bugünkü el: `scripts/player/hand_rig.gd` (`HandRig`: `pose(g)`, `press(v)`, `curl(c)`, `attach(model)`, `GRIPS` tablosu: avuç dönüşü `rig`, parmak açıları `fingers` [kök, uç], `spread`, `thumb` [4], soket `at/rot/s/grip`), `scripts/player/player.gd` (`_update_focus` sağ el `rig`, `_build_free_hand` sol el `free_rig` = sağın x aynası, `_animate_free_hand`, `_sleeve_color/_cuff_color`, `hand_style` tolga/hikmet/nihat, kıyafet: pijama/kaftan/fes), `scripts/player/esya_model.gd` (G28 eşya oturtma; tutuş tablosu değişmeden).
- Kişi modelleri ve parmak nakli (G27): `assets/models/g/kadro/` (mixamo parmaklı, 65 kemik): yalnız kemik adları ve kıvrım eksenleri için örnek.

## Hedef
1. **Kol iskeleti (Blender, `tools/kol/`):** her kol modeline iskelet: ön kol (dirsek→bilek), bilek/avuç, 4 parmak × 3 boğum, başparmak × 3 boğum. Kemikler modelin gerçek parmak eksenlerine oturur (eklem çizgisi ve parmak ortası ağdan ölçülür; elle sabit sayı değil). Otomatik ağırlık + boğum sınırlarında elle düzeltme; parmak kıvrılınca deri kırılmadan, el sırtı ezilmeden bükülür. Çıktı `assets/models/g/kol/iskeletli/<ad>.glb` (iskelet + deri, doku aynı). Yön: oyunun HandRig yereli (sağ el; parmaklar −Z, el sırtı +Y, başparmak −X; bilek orijinde).
2. **`HandRig` model kipi:** `GModel.acik()` iken `HandRig` görünen eli kol modeliyle kurar; arayüz (`pose/press/curl/attach`, `fingers/thumb/palm/socket` düğümleri ya da eşdeğerleri) ve `GRIPS` açıları AYNI anlamda çalışır: her `fingers[i][0..1]` ve `thumb[0..2]` açısı ilgili kemiğe uygulanır, üçüncü boğum ikincisini oranla izler. Kapalıyken bugünkü prosedürel el bit bit aynı.
   - Kıyafet ve kişi: `hand_style` + kıyafet durumu → kol modeli (tolga/pijama/kaftan, hikmet, nihat). Kıyafet değişince el yeniden kurulur.
   - Sol el (`free_rig`): sağ modelin aynası (ağ ve iskelet aynalanır, sargı düzeltilir; negatif ölçekle bırakılmaz).
   - Soket ve tutuş: her `GRIPS` girdisi model elde yeniden ölçülür (`at`, `rot`, `s`, `grip`); eşya avuçta oturur, parmaklar eşyayı sarar, eşyanın içine girmez (parmak ucu–eşya yüzeyi ≤ 4 mm, iç içe ≤ 2 mm; ölçüm betiği). G28'in eşya modelleri ve prosedürel kalanlar (küp, açık kitap) ikisi de.
   - Işık ve renk: kol modeli oyunun görünüş katmanında (Look, sis, gece) doğru tonda; dış hat yok (model eşyalarla aynı kural).
3. **Kol hareketi:** yürürken/koşarken hafif kol salınımı (bugünkü el hareketinin ölçüsünde, başı döndürmeyen); tırmanma, tutunma, kulaç, savrulma (`_animate_free_hand`) model elle; tekme (`kick`) varsa bacak modeli gerekmez ama tekme anında el/kol tutarlı.
4. **Kalan elde-tutulanlar (G28 §6 "Kalan"):** fitilli tüfek (`esya_fitilli_tufek`/`2`), düello kılıcı (`silah_kilic` / `silah_spathion`) oyuncu elinde model; iki el tutuşu (harbi, gülle) model ellerle. Bölüm 20 (fitilli tüfek), 30/33o (düello), 17o/18b/arena (top doldurma).
5. **Gölge (`ShadowBody`):** model kollar açıkken gölgedeki kol ve el biçimi modelle uyumlu (kemikler aynı; gerekirse yalnız kol kemiklerinin uzunluğu). Ayrı karakter gölge modeli bu görevde yok.

## Dışında
- NPC'ler ve kişi modelleri (`scripts/npc/`, GDeri), surlar, evler (G29), mekânlar. Eşya modellerinin kendisi (`EsyaModel` oturtması) değişmez; yalnız tutuş soketi model ele göre.
- `assets/models/g/` altında yeni model üretimi yok (Tripo yasak); gereken model "model iste" satırı. İskeletli kol çıktısı `assets/models/g/kol/iskeletli/` serbest (kendi ürettiğin türev).
- Replik, ses, müzik, denge ve bölüm akışı değişmez.

## Kanıt (tam boy kareler, `docs/_kanit_kol28b/kare/`)
- Her kol modeli × her `GRIPS` tutuşu: önce (prosedürel) | sonra (model), oyuncu kamerasından (1920×1080, oyunun FOV'u) ve 0,3 m yan yakın planda.
- Sol el: tutunma, kulaç, yumruk (`curl` −85), açık el.
- Fitilli tüfek nişan, düello kılıcı, harbi ve gülle iki elle.
- Yürüme/koşma kol salınımı: 6 karelik dizi.
- Gece (Bölüm 20 ya da 31o) ve iç mekân (Büro) ışığında el.
- Doku yoğunluğu ölçümü: oyuncu bakışında elin doku px/cm (G28 KARAR 3 yöntemi), hedef ≥ 15.
- `sahip_*`: sahibine 10 kare.

## Testler (hepsi rapora, çıktılarıyla)
- Parse PASS. ESYATEST PASS. `ladder_test`.
- Hedefli bölümler `MAXFPS=20` hem varsayılan hem `GMODEL=0`: garaj (`--autotest`, `=kick`, `=red`, `=next`), 1, 2, 3, 5, 8y, 10a, 14, 17o ×4, 18b ×2, 20 ×9, 20o, 22o, 26, 28o, 29, 30, 32o, 33o, 34o, arena (`=cannon`, `=osm_cannon`, düello).
- Tam paket `tests/run_tests.sh` dört parça (GDERI=0). Fail 0, denetim 0 (`VISAUDIT`, `HELDAUDIT`, `ESYAAUDIT`, `ALETAUDIT`, `HAREKETAUDIT`).
- Başarım: birinci şahıs el çizim ve üçgen önce|sonra; ilk kurulum süresi (kıyafet değişimi dahil).

## Kurallar
- GÖRSEL İNDİRİM YASAK; KUTU YASAĞI; HAVADA DURAN HİÇBİR ŞEY OLMAZ; TEK GÖRSEL DİL.
- **Yasaklar:** oturum, zamanlayıcı, bildirim ve ajan açma araçları; Tripo ya da başka model üretim isteği; `pkill`/`killall` (yalnız `kill <pid>`); ses üretimi; PR; `main`'e ya da başka dala gönderim; görev dışı dosya; izin istemi doğuran komutlar; `.git/` ya da `.gitignore` yazma; `git config`; `git clean`; `sudo` (apt-get dışında); `rm/mv/cp -r` hedefinde kabuk değişkeni; `bash -c` ve `until`/`while`-`sleep` döngüleri; denetim susturma ve ölçüt gevşetme.
- Uzun koşuyu arka planda bırakıp turunu bitirme; her faz sonunda durum.md'ye yaz ve gönder.

## Fazlar (her biri `docs/_kanit_kol28b/durum.md`'de `## Faz X: TAMAM`, kaydet ve gönder)
- 0: paket birleştirme; kol modellerinin ölçüsü (uzunluk, avuç eni, parmak boyları) ile `HandRig` sabitlerinin karşılaştırması; doku yoğunluğu; iskelet planı.
- A: tek kol (`kol_tolga`) iskeletli + `HandRig` model kipi + 3 tutuş (kumanda, telefon, termos) + sol el; kanıt.
- B: beş kol, bütün tutuşlar, kıyafet geçişleri, kol salınımı, tırmanma.
- C: fitilli tüfek, düello kılıcı, iki el tutuşları, gölge.
- D: tam doğrulama + rapor. Rapor bitince durum.md'nin İLK satırı `# G28b durum: BİTTİ`.

## Rapor (`docs/_kanit_kol28b/rapor.md`)
1. Hedef tablosu (madde → sonuç → kare). 2. Kol → iskelet → ölçü tablosu; tutuş → soket. 3. Testler. 4. Başarım. 5. Hâlâ kötü olanlar. 6. "Model iste" listesi.

## Süre
1,5–2 gün.

## DÜZELTMELER (danışman incelemesi, kod okuması; yukarıdakilerle çelişirse bunlar geçerli)

1. **Sorun:** Kol modelleri: doku 4096×4096 JPEG; ağ birim kutuda (uzun eksen Z ±0,5, metre değil); eksen hizalı değil (`kol_tolga` YZ'de çapraz, `kol_tolga_pijama` üç eksende); `kol_hikmet`'te başparmak +X, `kol_nihat`'ta −X (el yönü ya da sağ/sol tutarsız); Hikmet/Nihat/kaftan'da parmak araları ~3 mm. **Düzeltme:** Faz 0'da zorunlu ölç-ve-düzelt: ana eksen (PCA), el ucu, avuç yönü, sağ/sol, gerçek ölçek (avuç eni → `PALM_W` 0,078). Sol çıkan model aynalanır.
2. **Sorun:** Nihat'ta `HandRig` yok: `rig = null`, el `_build_scanner` ile top + kutu (player.gd:46, 1810-1811, 1846-1863); `_thumb` ayrı düğüm (1858-1861, 1906); `if rig` dalları Nihat'ta bilerek atlanıyor (1436, 2658, 3195). **Düzeltme:** KARARLARIM 2.
3. **Sorun:** Kaftanın birinci şahıs kolu bugün yok: `_sleeve_color` yalnız pijama/hikmet/nihat (player.gd:1602-1605); kaftan izleme `_kare_adim`'de ve autotest/`shots_dir` altında atlanıyor (257); kaftan `fez` bayrağına bağlı (hud.gd:916-919). Kaftanlı bölümler (`has_kaftan`): 6, 7, 10g, 10h, 12, 13, 15, 16. **Düzeltme:** kaftan kolu yeni davranış; `wears_kaftan()` değişimine autotest'te de çalışan açık bir kanca; hedefli listeye 6 ve 12.
4. **Sorun:** Bilek burulması: `palm` `rig` açısıyla döner (z −80, z 180: hand_rig.gd:26, 33, 159), kolluk `HandRig` kökünde sabit (87-100); derili modelde bilekte 180° şeker sarması olur. **Düzeltme:** ön kola 2–3 burulma kemiği ya da bütün kolun avuçla dönmesi. Ölçüt: z 180 tutuşlarında (phone/book/tape/cube) bilek kesiti alanı ≥ %85.
5. **Sorun:** Model dirseğin altında kesik; oyun kolu omza uzatıyor: `FreeSleeve` 0,34 m (player.gd:1625), `BothSleeve` 0,36 m (3205), `FREE_SHOULDER` (1174), el z −0,75'e kadar (3243). **Düzeltme:** ölçüt "kesik uç hiçbir karede görünmez" (FOV 60–100: game_menu.gd:746). KARARLARIM 3.
6. **Sorun:** Tüfek ve düelloda `HandRig` yok. Tüfek: iki top el + iki silindir kol, `_vm.scale` 0,8 (handgun.gd:153-160, 178-195). Düello: tek top yumruk, `sword_pivot.scale` 0,62, kalkanda el yok (duel.gd:862-881); düello kameradaki `hand`/`free_hand`'i gizler (duel.gd:236-243). **Düzeltme:** bu ikisinde `HandRig` ölçekli pivotun DIŞINDA yeniden kurulur. KARARLARIM 5.
7. **Sorun:** Bölüm listesi. 33o'da düello yok. Düello: 20, 22o, 26, 29, 30, 30o + arena. Tüfek: 19o, 20, 20o, 22o, 26, 26o, 29o, 30 + arena `=gun`, `=osm_gun`. Arena çeşitleri (run_tests.sh:203): `"" =osm =mods =cannon =osm_cannon =gun =osm_gun =gunner =osm_gunner` (kılıç = `""`/`=osm`). `esya_fitilli_tufek2` depoda yok (yalnız `esya_fitilli_tufek`). **Düzeltme:** listeyi buna göre koş; "30/33o" → "30/30o".
8. **Sorun:** test satırı: "garaj" ile "1" aynı koşu; `--chapter=0` var (115-116); `SHARDS` varsayılanı 8 (61-62); `traversal_test` (335) yok; el değiştirme 11 ve 13'te (chapter11.gd:487-491, chapter13.gd:1081). **Düzeltme:** tam paket `SHARD=0..3 SHARDS=4`; hedeflilere `traversal_test`, 0, 11, 13.
9. **Sorun:** "Arayüz aynı" eksik: bölümler `rig.socket.global_position` okur (22o:646, 28o:851/895, 29o:373, 33o:605, 35o:1005, 37o:810, 38o:1534); oyuncu `rig.palm`'ı hazır bayrağı sayar ve doğrudan yazar (1259, 1648, 3198), `rig.thumb[1]`'i alır (1842). **Düzeltme:** `palm`, `socket`, `fingers[i][0..1]`, `thumb[0..2]` gerçek Node3D kalır; kemikler her karede bunlardan okunur. GRIPS `thumb` verisi 4 değerdir (düğüm dizisi 3).
10. **Sorun:** "açılar aynı anlamda" ile "her tutuş yeniden ölçülür (`at, rot, s, grip`)" çelişir; `s` değişirse eşyanın ekran boyu ve `EsyaModel` oturtması değişir (esya_model.gd:8); açılar 2 boğumlu 36+34 mm parmağa göre (hand_rig.gd:14-16). **Düzeltme:** `GRIPS`'e dokunma; ayrı `GRIPS_MODEL` (yalnız fark alanları), `s` sabit; el modeli `PALM_W`'ye ölçeklenir.
11. **Sorun:** malzeme ve denetim tuzakları: `strip_outlines` `material_override`'ı düz renge çevirir (props.gd:400-407); HELDAUDIT kamerada `hand`/`free_hand`/`leg` dışındaki görünür çocuğu hata sayar (hud.gd:2502-2518); `_vm_sync` kamera altını katmana taşır (player.gd:206-238); kol gölgesini `ShadowBody` atar; `hand_rig.gd` GorselDil kişi listesinde (gorsel_dil.gd:578). **Düzeltme:** yüzey malzemesi `EsyaModel._malzeme` kalıbıyla (esya_model.gd:589-605); kol `hand`/`free_hand` altında, gölgesiz, `extra_cull_margin` verilmiş; GorselDil kuralı (kişi mi, ayrı mı) raporda seçilir.
12. **Sorun:** sol el bugün `free_rig.scale = (-1,1,1)` (player.gd:1645); ikinci aynalı GLB 4096 dokuyu kopyalar. **Düzeltme:** aynalı ağ çalışma anında bir kez üretilir ve önbelleğe alınır (köşe x, normal, sargı, ters bağlama matrisleri); doku ortak. Hikmet'in koli bandı ve Nihat'ın kol düğmesi iki elde görünmesi kabul (raporda).
13. **Sorun:** yükleme takılması ölçütsüz (`HandRig._ready` eş zamanlı, hand_rig.gd:72; kıyafet değişimi oyun içinde, chapter1.gd:952). **Düzeltme:** kıyafet kolları bölüm başında ön yüklenir; değişim karesi ≤ 50 ms; YUKLEMEAUDIT yeni satır yok. İçe aktarımda `generate_lods` el için kapalı, doku VRAM sıkıştırmalı.
14. **Sorun:** deri kalitesi ve ≤ 4 mm / ≤ 2 mm yöntemi tanımsız. **Düzeltme:** betik ölçütleri: (a) bir parmağın köşesinde komşu parmak kemiği ağırlığı = 0; (b) `curl(-85)` ve her tutuşta kenar uzaması ≤ 1,5×; (c) parmak ucu–eşya dışbükey kabuğu mesafesi; (d) manşet/kaftan ağzından el çıkmaz.
15. **Sorun:** kareler başsız çekilmez. **Düzeltme:** `xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 …` (tests/_tolga28/kol_kare.gd:4-6); `tests/hand_gallery.gd` ve `tests/_tolga28/el_kare.gd` tutuş galerisi model kipine genişletilir.
16. **Sorun:** Hikmet bugün mavi pijama (kol 5b7fb3, gövde 7fa7d6: player.gd:1605, 2071), `kol_hikmet` kahve hırka. **Düzeltme:** Hikmet'in kadro modeliyle (`assets/models/g/kadro/hikmet.glb`) karşılaştır; uymuyorsa Hikmet prosedürel elde kalır ve "model iste".
17. **Sorun:** `ShadowBody` 14 kemik, el tek tüp (shadow_body.gd:21-28, 209-214), `pl.hand`/`pl.free_hand` dönüşümünü okur (366-374). **Düzeltme:** Hedef 5 daralır: bilek noktası model bileğiyle çakışır; `FARM`/`HAND` model ölçüsüne çekilir.
18. **Sorun:** tekme bacağı kutu + silindir (player.gd:1916-1939). **Düzeltme:** bacak bu görevde prosedürel kalır; rapora "model iste".

## KARARLARIM (danışmanın "karar gerekli" maddelerinin cevabı; en son söz bunlardır)
1. **İskelet aracı:** numpy betiği (`tools/kol/iskelet.py`; depodaki `tools/model/glb.py` `oku/acc/ekle/yaz` ve `tools/model/parmak_nakil.py` kalıbı): köşeleri konumla kaynat, parmakları kesit adalarından ayır, eklem düzlemlerini kesit daralmasından ölç, ağırlığı yüzey boyu (jeodezik) mesafeyle ver, `JOINTS_0/WEIGHTS_0` + skin yaz. Blender (pip `bpy==4.2.0` ya da ikili) yalnız ölçütler (DÜZELTME 14) tutmazsa yedek.
2. **Nihat:** tam model el + tarayıcı tutuşu (`esya_paradoks_tarayici` modeli, `scanner_screen` korunur), Faz B'nin sonunda; tarayıcı modeli kötüyse yalnız sol el + kolluk.
3. **Kesik kol ucu:** model kolluğun dokusundan (manşetten dirseğe doğru) devam eden kol borusu; ölçüt DÜZELTME 5. Tutmayan uzanma karelerinde eski prosedürel kolluk modelin rengine boyanır; rapora "model iste: dirsek + üst kol".
4. **Doku:** Faz 0 ölçümü (oyuncu bakışında doku px/cm) 2048'de ≥ 15 tutuyorsa türev 2048; tutmuyorsa 4096 kalır (VRAM sıkıştırmalı).
5. **Tüfek/düello:** yalnız tutan el(ler) model + model silah (`esya_fitilli_tufek`, `silah_kilic`/`silah_spathion`); kalkan eli, tüfek doldurma (boynuz, harbi) rapora "kalan".

**BU GÖREV ONAYLIDIR. Onay ya da soru beklemeden HEMEN başla, sonuna kadar kendi başına çalış, bitince rapor ver. Kimseye soru sorma; takılırsan bulduğunu rapora yaz ve en iyi kararla devam et. Dal oluşturmak, her adımda kaydetmek ve yalnız kendi dalına (`wip/hayvan30`) göndermek önceden onaylıdır.**

# G30 (Opus): Hayvanlar gerçek modellerle — at, öküz, manda, deve, katır, eşek, keçi, koyun, köpek, kedi, tavuk

Depo: `TradersEntertainment/nothistorygame` (yerelde klonla). Taban: **`wip/hayvan30-taban`** (= 0.99.137 yayın adayı `wip/aa27fix` 94d7eac27 + bu yazı `docs/_ajan/gorev/G30_hayvan.md`). Dal: `wip/hayvan30` (tabandan aç).

## Neden
- Sahibi (1–2 Aralık): "her şey artık Tripo sayesinde gerçek", "tam bir AA çalışma", "GÖRSEL İNDİRİM YASAK", "oyundan eski karakterleri görmek istemiyorum". İnsanlar 0.99.137'de her zaman gerçek modelle (GDeri, iskeletli, yakında ve uzak kalabalıkta). Hayvanlar hâlâ prosedürel (`CanliKit` gövdesi, kesit halkaları); gerçek insanların yanında iki görsel dil.
- 13 hayvan modeli üretildi, pakette ve katalogda (`assets/models/g/hayvan/*.glb`, katalog kategori `hayvan`, durum `onayli`) ama oyunda HİÇ kullanılmıyor.
  - İskeletli + yürüme animasyonlu (GLB içinde `Skin` ve `preset:quadruped:walk`): `at_sipahi`, `at_sultan`, `at_yuk`, `deve`, `esek`, `katir`, `keci`, `kopek`, `koyun`, `manda`, `okuz`.
  - İskeletsiz (Tripo iskeleti başarısız): `kedi`, `tavuk`.

## Kodda bugün (kendin doğrula; satır numaraları yaklaşık)
- Sınıflar: `scripts/npc/horse.gd` (`Horse`, binek; `mount(person)`, `speed` ile adım; 8 dosyada `Horse.new`), `ox.gd` (`Ox`), `goat.gd` (`Goat`), `chicken.gd` (`Chicken`, 14 dosya), `cat.gd` (`Cat`). Hepsi `CanliKit` (`scripts/world/ist/canli_kit.gd`) gövdesi kurar.
- `CanliKit.tanim(tur)`: tür başına gerçek ölçü (H omuz/sağrı yüksekliği, L gövde boyu, W, D), renk ve post çeşitleri. Model ölçeğinin hedefi BUDUR (aynı tür aynı boyda kalsın; binicinin eyer yüksekliği, araba oku, ağıl ve kapı ölçüleri buna göre kurulu).
- Uzak/çoklu hayvan: `IstHayatMesh.hayvan(yuklu)` (`hayat_mesh.gd:68`) → `IstHayat` "hayvan" katmanı (MultiMesh, 520 m'ye dek), `hayat_yakin_govde.gd`, ordugâh (`ordugah_oba.gd`, `ordugah_yapi*.gd`, `ordugah_yerleske.gd`), `hipodrom.gd`, `slipway.gd`, `scenery.gd`, `chapter10/16/28o.gd`.
- Kalabalığın modelli pişirme kalıbı: `scripts/npc/g_deri_pisir.gd` (G25b; Rig pozu kemiklere, iskeletsiz tek ağa elle derileme, `user://crowd_cache`, malzeme her açılışta modelden). Hayvanların uzak/çoklu ağı aynı kalıpla pişer.
- `GModel` (`scripts/world/gmodel.gd`: `kur`, `koy`, `pismis_ag`, `kutu`, `var_mi`) ve katalog: imzalara dokunma; `katalog.json` düzenlenmez (gerçek ölçü tablosu senin yeni dosyanda).

## Hedef
1. **Ortak katman** `scripts/npc/hayvan_model.gd` (`HayvanModel`): tür → model adı, gerçek ölçü (`CanliKit.tanim` H/L'den), yön (+Z bakar, `Person` gibi), yürüme animasyonu hızı (adım uzunluğu ölçülür: ayak kaymasız; `tests/_karakter/ayak_kayma` kalıbı), durma pozu (yürüme döngüsünün dört ayak yerde karesi + soluma/kuyruk/baş için kemik üstüne küçük ek dönüş), ölüm/yatma gerekiyorsa poz. Açma/kapama: `HAYVAN=0` / `--hayvan=0` (varsayılan AÇIK); model yoksa o tür prosedürel.
2. **Yakın hayvanlar** (`Horse`, `Ox`, `Goat`, `Cat`, `Chicken` ve `CanliKit`'i yakın kuran yerler) modelle:
   - Arayüz aynı kalır (çağıranlar değişmez): `speed`, `mount`, yürüme/durma, takip, kaçma, otlama.
   - **At:** eyer ve örtü modelin parçası mı ölç; değilse eyer/örtü/dizgin modelin sırtına oturan ayrı parça (prosedürel değil: `esya_*` modeli varsa o; yoksa gerçekçi malzemeli kurulum, KUTU YASAĞI). Binici (GDeri) eyerde oturur, bacakları atın iki yanında, elleri dizginde; `ride` pozu at modeline göre ayarlanır. Sultan'ın atı `at_sultan`, sipahi `at_sipahi`, yük/araba `at_yuk`.
   - **Araba/kağnı:** öküz/manda/at arabası çeken hayvan araba okuna bağlı, adımı arabayla eş. `okuz_arabasi` modeli katalogda varsa onunla aynı karede ölçü ve bağlantı (boyunduruk `edirne_okuz_boyunduruk`).
   - **Kedi, tavuk (iskeletsiz):** tüm gövde hareketi (seke seke yürüme, gagalama: gövde öne eğilir; kedi: yürürken gövde salınımı, otururken pozu yok → oturan kedi gerekmiyorsa yalnız ayakta). Kötü görünüyorsa prosedürel kalır ve rapora yazılır (ya hep ya hiç: aynı karede iki dil olmasın; o türün hepsi aynı kalır).
3. **Uzak ve çoklu hayvanlar** modelden pişer: `IstHayatMesh.hayvan`, ordugâh ve hipodrom hayvanları, `Scenery` sürüleri. `g_deri_pisir` kalıbı (durma pozu ve iki yürüme karesi), LOD'lu ağ, önbellek tuzu model baytından. Çizim çağrısı bugünkünden en çok %20 fazla; üçgen bütçesi raporda.
4. **Ölçek ve oturma:** her türde model boyu `tanim` H'si ±%5; ayaklar zeminde (eğimde dört ayak ayrı ayrı yere değmese bile gövde eğime göre döner; `AyakHayvan` eğim kuralı neyse o); havada ya da gömük 0.
5. **Denetim:** VISAUDIT'i hayvanlara genişlet (float/gömük/iç içe; bugün `VISAUDIT_ADAY float ... Horse` satırları var: 26/26o gedik rampasında at 0,7–0,84 m havada). ADAY satırları kökten düzelir; denetim yalnız ADAY'dan KESİN'e çıkarılırsa tam pakette 0 olmalı.

## Kanıt (tam boy kareler, `docs/_kanit_hayvan30/kare/`; motor içi, xvfb, `--rendering-driver opengl3`)
- Her tür: önce (prosedürel) / sonra (model), yan ve 3/4, insan modeliyle (GDERI=1) aynı karede, yürüme döngüsünden 4 kare.
- Bölüm kareleri (göz hizası ve oyuncunun gerçek bakışı): 26/26o (Giustiniani'nin atı, gedik), 28o (ordugâh: develer, katırlar), 8y (keçiler, pazar), Edirne ara bölümü (öküz arabası, döküm), 34o/35o/36b/32o (atlılar), 10/16 (sürüler), İstanbul gezisi (hayvan katmanı, 70 m ve 300 m), tavuklu ve kedili bir sokak.
- Binici yakın planı: eyer, bacaklar, eller.
- Ayak kayması: yürüyen at ve öküzün yerdeki ayak izi (4 kare üst üste).
- `sahip_*`: sahibine 8–10 kare.

## Testler (hepsi rapora, çıktılarıyla)
- Parse PASS. Sözleşme altılısı birebir: SURSOZLESME 13/8, SUROYUN 519/0/0/0, WALKTHRU 7/7, ESYATEST, HALICSONDA 661, MARMARASONDA 1837.
- Hayvanlı bölümler bütün çeşitleriyle ×2 (`MAXFPS=20`, GDERI=1): Horse/Ox/Goat/Chicken/Cat kullanan her bölüm (listeyi `grep` ile çıkar, rapora yaz) + 10, 16, 28o, 8y, Edirne, İstanbul gezisi.
- `HAYVAN=0` ile aynı bölümler ×1 (eski yol bozulmadı).
- CITYCHECK 24/31o, STREETCHECK, ZFIGHT 0, GORUNMEZZEMIN 0, DONUKAUDIT 0.
- Tam paket `tests/run_tests.sh` dört parça, GDERI=1 (çalışma ağacında paket sürerken düzenleme yapma: QA dersi, tam139).
- Başarım: hayvanlı 6 bölümde çizim, üçgen, video belleği, yükleme (soğuk/ılık) önce|sonra; YUKLEMEAUDIT_KESIN 0.

## Kurallar
- GÖRSEL İNDİRİM YASAK; KUTU YASAĞI; HAVADA DURAN HİÇBİR ŞEY OLMAZ; TEK GÖRSEL DİL (aynı karede hem model hem prosedürel hayvan yok); TARİH (1453: Osmanlı ordugâhında deve ve katır var; Bizans tarafında at, eşek, keçi; tavuk ve kedi her yerde).
- **Yasaklar:**
  - oturum, zamanlayıcı, bildirim ve ajan açma araçları; Tripo ya da başka model üretim isteği; ses üretimi; PR;
  - `pkill`/`killall` (yalnız `kill <pid>`);
  - `main`'e ya da başka dala gönderim; görev dışı dosya düzenleme;
  - izin istemi doğuran komutlar; `.git/` ya da `.gitignore` yazma; `git config`; `git clean`; `sudo` (apt-get dışında); `rm/mv/cp -r` hedefinde kabuk değişkeni; `bash -c` ve `until`/`while`-`sleep` döngüleri;
  - denetim susturma, ölçüt gevşetme.
- Gereken model ya da yeniden iskelet benden: `docs/_kanit_hayvan30/model_iste.md` satırı (ad, ölçü, tarif, neden). Kredi şu an yok; istekler sonraki üretime kalır, sen o tür için prosedürelde kal.
- Uzun koşuları arka planda başlatıp turunu bitirme: sonucu alana dek aynı turda kal ya da her fazın sonunda durum.md'ye yaz ve gönder.
- Dokunulmaz: `scripts/npc/g_deri*.gd`, `person.gd`, `soldier.gd`, `crowd.gd` (yalnız hayvanı Crowd kuruyorsa tek satırlık çağrı, rapora yaz), `scripts/player/`, `scripts/combat/`, surlar, evler, `gmodel.gd`, `katalog.json`, replik/ses/müzik/denge.

## Fazlar (her biri `docs/_kanit_hayvan30/durum.md`'de `## Faz X: TAMAM`, kaydet ve gönder)
- 0: envanter (hayvan nerede, hangi sınıfla, yakın mı çoklu mu; tablo), 13 modelin ölçümü (boy, yön, kemik adları, animasyon uzunluğu, adım), `HayvanModel` + at ve öküz pilotu (stüdyo kareleri + 26 ve Edirne kareleri).
- A: bütün yakın hayvanlar (binici, araba dahil) + denetim genişletmesi.
- B: uzak/çoklu hayvanlar (pişirme, LOD, önbellek) + başarım.
- C: tam doğrulama + rapor. Rapor bitince durum.md'nin İLK satırı `# G30 durum: BİTTİ`.

## Rapor (`docs/_kanit_hayvan30/rapor.md`)
1. Hedef tablosu (madde → sonuç → kare).
2. Tür → model → ölçek, animasyon, nerede kullanılıyor; prosedürel kalanlar ve nedeni.
3. Testler. 4. Başarım, yükleme, disk. 5. Hâlâ kötü olanlar. 6. "Model iste" listesi.

## Süre
2,5–3 gün (danışman: ~35 kurulum yeri, 4 çoklu sistem).

## DÜZELTMELER (danışman incelemesi, kod okuması; yukarıdakilerle çelişirse bunlar geçerli)

1. **Hayvan denetimi zaten var:** `tests/_denetim17/denetim17.gd:240` float/sunk ölçer, `KESIN["hayvan"]=false` (:12). Eksik olan iç içe denetimi. `_lowest` (:141-171) `mesh.get_faces()` kullanır: derili ağda bağ pozunu ölçer. Grup yalnız `canli_kit.gd:863` ve `hipodrom.gd:416`'da eklenir; `_owner_of` (:126) `AyakEgim` ebeveyni varsayar. → Bu dosya düzenlenebilir; eşikler (0,15 / −0,10) SABİT; model kökü `hayvanlar` grubuna girer; en alçak nokta kemik pozundan (CPU derileme) ölçülür. Bu iş Faz 0'da. Sonunda `KESIN["hayvan"]=true` ve tam pakette 0.
2. **Ölçek hedefi çağrı yerindeki etkin H:** çağıranlar `tanim` H'sini eziyor: at 1,66 (`horse.gd:35`; `SADDLE_Y=1.42` buna göre, :7), öküz 1,48 (`ox.gd:36`), 1,5 (`slipway.gd:2621`), kedi 0,34 (`chapter16.gd:128`), katman eşeği 1,0 (`hayat_mesh.gd:72`). H cidago (omuz) yüksekliği; katalog kutusu başı da içerir ve uzun eksen 1'e normalize. → Hedef: çağrı yerindeki etkin H, modelin cidagosundan ölçülür (±%5).
3. **Kedi ve tavuk:** katalogda ikisi y'de ortalı (ayak 0'da değil); kedi boyu 1,0, uzunluğu 0,63 (`katalog.json:8131-8144`): büyük olasılıkla oturan poz. `Chicken` hikâye karakteri: `flapping`, `follow`, `yard`, `peck()`, `_caught` (`chicken.gd:9-116`), kanat ayrı pivotta çırpar (:47); `Unclip._is_char` (`unclip.gd:58`), `gorsel_dil.gd:576`, `portrait_studio.gd:144` onu kişi sayar. → KARARLARIM 2.
4. **Arayüz listesi (korunacak):** `Ox`: `lie()/lying`, `bellow()`, `lean`, `name_key`, `OxBody` çarpışması, hız konum farkından (`ox.gd:20-80`). `Goat`: `bounds`, `chase`, `follow`, `caught`, `zemin`. `Horse`: `mount`, `speed`, eğim. Yatma pozu zorunlu (`denetim17.gd:230`, 35o `camp_oxen`).
5. **"Çağıranlar değişmez"in istisnaları:** `chapter28o.gd:1148-1160` `_bake_ox` gövde çocuklarını `Props.bake_static` ile pişirir (derili modeli bozar); `kum/katalog.gd:447` çarpışmayı görsel AABB'den çıkarır. Bu iki yer düzenlenebilir; eski alanlar (`_body/_head/...`) boş bırakılmaz, ya kaldırılır ya modelle doldurulur.
6. **Don ve örtü:** çağrılar yalnız renk verir: `Horse.new(Color("e4e0d8"))` (26:1788, 28o:144, 32o:1265, `sea_battle.gd:437`); en az 10 don, 3 örtü (`kum/katalog.gd:438-439`, 34o:1116, 36b:852); öküzde 6 post (`thrace_road.gd:496`). → KARARLARIM 3.
7. **26'daki ata Sultan biner** (`chapter26.gd:1790-1792`; 26o aynı dosyayı genişletir): kanıt satırı "26/26o Sultan'ın atı".
8. **Binici:** `ride` pozu `rig.gd:665-673` ve :819-826'da. İzin: yalnız `rig.gd`'nin `ride` dalları. Binici `Horse`'un çocuğu kalır (eğime girmez, `horse.gd:70-84`); `q is Horse` atası arayan yerler bozulmaz: `game_state.gd:628,778`, `person.gd:927`, `unclip.gd:502`, `hud.gd:2826`, `ayak.gd:286`. Eyer kemiğe bağlı, sallanma biniciye geçer; `sea_battle.ride_in` (at −1,15 m suda) kanıta. Ölçüt: eyer–kalça ve el–dizgin boşluğu ≤ 2 cm.
9. **Araba ve boyunduruk:** `okuz_arabasi` ve `edirne_okuz_boyunduruk` hiçbir `.gd`'de geçmiyor; `interlude_edirne.gd`'de hayvan yok. Konvoy `thrace_road.gd:531-557`'de (35o): boyunduruk ve araba `Props.box`. 28o:1072 boyunduruğu da kutu. Kızak öküzü ayrı kurulum (`slipway.gd:2620-2655`, kendi `_tick_ox`). → Kanıtta "Edirne" yerine 35o konvoyu ve kızak. Kutu boyunduruk ve araba kapsamda (KARARLARIM 4): katalogdaki modellerle (`okuz_arabasi`, `edirne_okuz_boyunduruk`) değiştirilir, çarpışma aynı.
10. **Envantere girecek yerler:** `kum/katalog.gd:442`, `sea_battle.gd:437` (29/29o), `thrace_road.gd:498,536`, `camp_day.gd:490,981`, `galata.gd:523`, `monday.gd:267`, `portrait_studio.gd:144`, `tools/trailer/trailer.gd:1163,1271`, `chapter10.gd:208` (deve), `chapter16.gd:128` (kedi): yakın ve eklemli. `hayat_yakin_govde.gd:246-291` (`animal()` + `animate()`, `legs` metası). **Ayrıntı kitaplığı** `ayrinti_b.gd:52-85`: kutu/küreden durağan kedi, köpek, tavuk, keçi, eşek, öküz, koyun (`ayrinti_set.gd:26-39`; üçüncü görsel dil, KUTU YASAĞI). Testler: `tests/_canli/sonda_kare.gd`, `tests/_fizik/ayak_sahne.gd`, `ayak_gez.gd`.
11. **Kuşlar kapsam dışı** (martı/güvercin modeli yok: `thief_gull.gd:6`, `hayat_mesh.gd:87`).
12. **`IstHayatMesh.hayvan`:** tek eşek ağı bütün dört ayaklıları temsil eder; yüz −Z, köşe alfa kodu, bacak/baş `ist_insan` gölgelendiricisiyle canlanır (`hayat_mesh.gd:64-74`). Üç katman: hayvan 500, yüklü 300, tavuk 200 örnek (`hayat.gd:80-82`). → Tür başına ağ (en az eşek/katır/at, yüklü katır, keçi/koyun), dokulu yeni gölgelendirici (ya da köşe rengine pişmiş doku), yürüme iki kare arasında örnek başına seçim (`INSTANCE_CUSTOM` ya da iki MultiMesh); yöntem ve çizim/üçgen ölçümü rapora.
13. **Ordugâh/hipodrom:** `bld_ekle` hayvanı Bld'nin köşe renkli tek ağına katar (`canli_kit.gd:946-967`); dokulu model katılamaz. 28o uzak sürü bilerek düşük ayrıntılı (:1092-1094, tam model uzakta "siyah benek", üçgen +%11..28). Kit katmanları ≤ 1400/300/90 üçgen (`canli_kit.gd:14`), modeller 3000–8500. → Katman başına üçgen tavanı 1500/400/120 (LOD üretimi); "+%20 çizim" 28o, 10, 16, İstanbul gezisinde ölçülür; `pismis_hayvan` ve `hayvan_noktalari` kancası korunur.
14. **Pişirme ve önbellek:** `deri_ekle` (`g_deri_pisir.gd:64`) `g.skel/g.model` bekler; dosya dokunulmaz → derileme yeni dosyaya (örn. `scripts/npc/hayvan_pisir.gd`) kopyalanır. Tuz `Crowd._cache_path`'te (`crowd.gd:133-139`, dokunulmaz) → hayvan anahtarının içine (`hayat_yakin_govde.gd:302-305` kalıbı: betik md5 + model baytı).
15. **`CanliKit` sınıf adı değil** (`preload`, `canli_kit.gd:2-3`). `GModel._sablon_of` (:119) Array döndürür, iskelet/animasyon taşımayabilir → iskeletli model için GLB sahnesi doğrudan örneklenir (`AnimationPlayer`, `Skeleton3D`); bayrak `GModel.acik()` (:47) kalıbıyla (`HAYVAN=0`). `HAYVAN=1` + `GMODEL=0` → hayvan da kapalı; `GDERI` hayvanı etkilemez.
16. **Yük varyantı:** `at_yuk` eni 0,59, `at_sipahi` 0,36; eşek 0,63, katır 0,70: yük/semer gömülü olabilir. Faz 0'da ölç; yüksüz eşek ya da araba atı yoksa `model_iste.md`.
17. **Ölçütler:** ayak kayması ≤ 3 cm/adım; eyer–kalça ve el–dizgin ≤ 2 cm; üçgen tavanı (madde 13); "kötü görünüyor" kararı sende değil: kare + rapor, prosedürelde kalma gerekçesi yazılır.
18. **Faz sırası (yeniden):** Faz 0: envanter, 13 modelin ölçümü, denetim onarımı (madde 1), tür başına git/kal tablosu, at + öküz pilotu (yakın + uzak, başarım). Sonra tür tür ilerle (her tür yakın ve uzak BİRLİKTE: aynı karede iki dil olmasın). Faz A: binek ve yük (at, katır, eşek, deve). Faz B: sığır ve küçükbaş (öküz, manda, keçi, koyun, köpek) + araba/boyunduruk + kızak. Faz C: ayrıntı kitaplığı (madde 10) + tam doğrulama + rapor (`# G30 durum: BİTTİ`).

## KARARLARIM (en son söz bunlardır)
1. **Ya hep ya hiç tür bazında:** bir tür modele geçiyorsa yakın + uzak + ayrıntı kitaplığı birlikte; uzak bütçe tutmazsa o tür tümüyle prosedürel kalır (raporda).
2. **Tavuk ve kedi prosedürel kalır** (iskeletsiz model kullanılmaz); `model_iste.md`'ye "iskeletli kedi (yürüyen + oturan) ve tavuk (kanat kemikli)" satırı.
3. **Don ve örtü:** model dokusu çağrının rengine boyanır (ton çarpanı, `g_deri_pisir.ton_rengi` kalıbı; doku desenini koruyarak); Sultan'ın atı (`face=="fatih"` binici ya da `Horse.new(...)`'a yeni seçmeli parametre) `at_sultan` dokusuyla boyasız.
4. **Boyunduruk, araba ve ayrıntı kitaplığı hayvanları G30'da** (Faz B ve C).

**BU GÖREV ONAYLIDIR. Onay ya da soru beklemeden HEMEN başla, sonuna kadar kendi başına çalış, bitince rapor ver. Kimseye soru sorma; takılırsan bulduğunu rapora yaz ve en iyi kararla devam et. Dal oluşturmak, her adımda kaydetmek ve yalnız kendi dalına (`wip/aa27`) göndermek önceden onaylıdır.**

# G27 (Opus): AA karakter: parmaklar, eşya kavrama, dövüş, eşyaların gerçek modelleri (NPC'ler)

Depo: `TradersEntertainment/nothistorygame` (yerelde klonla). Taban: `wip/ist2-birlesik`'in şimdiki ucu (399a5a088: G25b + parmaklı paket + ayar anahtarı; üstünde bu görev yazısının kaydı). Kendi dalın: `wip/aa27` (tabandan aç, yalnız buraya gönder). Godot 4.4.1'i kendin kur (başsız; `--import`, sonra `res://tests/parse_check.tscn`).

## FAZ 0'IN İLK İKİ İŞİ — SAHİBİNİN İSTEĞİ (1 Aralık 13:45, en son söz)
Sahibi: "Nihat ve tüm askerler vs çok ince olmuş, oyuna göre bizim eski karakterlerin yanında ufacık kalmışlar… bir de kılıçları, mızrakları, kalkanları tam tutmuyorlar."
1. **Boy ve en (her şeyden önce).**
   - Kök: `g_deri.gd` `_kur`: `olcek = (rig.head.position.y - BAS_ALT) / bas_y` modelin Head kemiğini bebeğin baş noktasının 0,15 m altına koyuyor.
   - Bebeğin başı iri: baş düğümü 1,58 m, yüz yarıçapı 0,2 m, tepe ≈ 1,78 m (`person.gd:184`, `CharKit.face(..., 0,2 ...)`). Modelin tepesi ≈ 1,65 m'de kalıyor; gerçekçi oranlar yüzünden de ince.
   - Düzeltme:
     - **Boy:** modelin kafa tepesi (şapkasız; Head kemiğine ağırlıklı köşelerin en üstü, dinlenme pozunda) bebeğin kafa tepesine eşit olur. Çocuklarda ve kısa adlılarda (bebeğin kendi boyu) aynı kural; çocuk istisnası bebeğin boyunu izler.
     - **En:** modelin omuz genişliği ve gövde kalınlığı oyunun dünyasına göre ince. Yatay çarpan (x ve z, Hip'ten yukarı tek çarpan ya da yalnız gövde ve kollar) [1,0; 1,25] aralığında seçilir. Kareyle karar ver: bebekle yan yana, kapı, merdiven ve masa yanında, göz hizasında.
       - Çarpan herkese aynı (gövde tipine göre en çok iki değer).
       - Yüz basıklaşmamalı: baş kemiği altı çarpanı geri alabilir.
   - Sonra: ayak tabanı yerde (gömülme/havada yok), el–eşya mesafeleri, kol boyu uzatması (`KOL_UZUN`), IK boyları ve etek ağırlıkları yeni ölçekle yeniden doğrulanır.
   - Kanıt (`kare/faz0/olcek_*`):
     - önce/sonra yan yana: Nihat (Büro), yeniçeri sırası, Bizans mızrakçıları, Galata kalabalığı;
     - her biri bir bebeğin ve bir kapının yanında, göz hizasında ve 3 m'den.
2. **Kılıç, mızrak, kalkan elde (Faz A'nın asker kısmı Faz 0'a çekildi).**
   - Bütün askerlerin silahları parmaklarla kavranır:
     - kılıç ve yatağan: güç tutuşu, başparmak sarar;
     - mızrak ve teber: iki el ya da tek el, sap avuç içinden geçer, uç yukarı;
     - kalkan: kayışından ön kolda ve tutamağından avuçta;
     - yay: sol el kabzada.
   - Eşya elin önünde havada ya da elin içinden geçerek DURMAZ. Zırhlının sırtındaki model kalkanı varken elinde ikinci kalkan olmaz.
   - Dinlenme, yürüyüş, koşu, dövüş pozlarında kanıt: yakın plan (el, dört açı) + tam boy, en az 6 asker türü.
   - Kalibrasyon aracı ve tablosu (Faz A'nın ilk maddesi) bu iş için şimdi yapılır.

## FAZ 0 — ÖNCE BU (1 Aralık 13:30, en son söz): G25b görsel denetim düzeltmeleri
Sahibi bir ordugâh karesinde büyütülmüş bir çadırı yakaladı. G25b'nin 96 karesini danışmana tam boy denetlettim; yargı: "bu hâliyle deneme anahtarı arkasında bile sahibine açılmamalı". Liste: `docs/_ajan/gorev/G25b_gorsel_denetim.md` (kareler `docs/_kanit_karakter25b/kare/`). Anahtar (Ayarlar → "Yeni karakter modelleri (deneme)") sahibine sen Faz 0'ı bitirince açılacak (0.99.135); bu yüzden Faz 0 her şeyden önce gelir.
- Düzeltilecek (listedeki 1–14 ve küçük kusurlar; kendi alanındaki her şey):
  - gerilmiş kol (çekiç animasyonu kemik ölçeği); baş gövdeye göçmesi; diz çökme ve oturmada toprağa gömülme (kök yüksekliği);
  - kalkanın içinden geçen kol; T-poz okçu (yay çekme pozu ya da havuzdan çıkar); oturan pelerin ve etek; yatma pozunda havadaki kollar;
  - eşyaların ele bağlanması: kalkan, yay, kılıç, kürek, bayrak (Büro rehberinin bayrağı dik), elma, kitap, tüy kalem, meşale; zırhlının sırtındaki kendi kalkanı varken elindeki eski bebek kalkanı kaldırılır;
  - Bölüm 17 Edirne'de havada asılı kahverengi kare;
  - **sahne başına ya hep ya hiç**: bir sahnede modeli olmayan adlı bir konuşan varsa o sahnenin kişileri eski kalır, ya da herkes model olur. Bilerek eski kalan Hitler bu kuralı Büro'da tetiklemez (Büro konukları ayrı tutulur);
  - gece sahnelerinde modellere dolgu ışığı (kara siluet olmasın);
  - kalabalıkta renk ve yüz çeşidi (yeniçeri kaftan tonları);
  - kontur kalınlığı eşit; Büro konuklarına dinlenme pozu (A-poz değil); yırtık ağ (Sokrates) ve yanmış el ve ten dokuları (gen, cle) için ya düzelt ya "model iste".
- Benden gelecek modeller (paket dalı `wip/gkadro-paket`, parmaklı; gelince eşle, gelmezse o kişi eski kalır):
  - `sehzade2` (12 yaşında Mehmed, çocuk oranlı, sivri ve kürklü başlık YOK; çocuk boyu ~0,8);
  - `azap2` (yetişkin, gerçekçi; eski `azap` çizgi film çocuğu gibiydi);
  - `rehber_2187b` (pembe saçlı rehber; eski model kimlik değiştirmişti);
  - `osm_cocuk` (Osmanlı çocuğu, börklü; 31o'daki "Noel Baba şapkalı" çocuk yerine);
  - ilk dalga 17 kişi: `galata_balikci`, `galata_sarapci`, `galata_noter`, `galata_ikiz`, `latin_kaptan_c`, `latin_kaptan_v`, `latin_halk_1`, `latin_halk_2`, `biz_saray_1`, `biz_saray_2`, `buro_riza`, `buro_cemal`, `buro_sabri`, `buro_hatice`, `buro_nuran`, `osm_ulema`, `vezir2`;
  - Tolga'nın kıyafetleri `tolga_fessiz`, `tolga_pijama`, `tolga_kaftan` (G28 kullanır; sen yalnız eşleme kancasını bozma).
- Kanıt: sahip_4–sahip_8 ve denetimdeki her kusurlu karenin önce/sonra hâli yeniden çekilir (`docs/_kanit_aa27/kare/faz0/`). Kareleri bitirince kendin kontrol listesiyle denetle: ölçek, kara boşluk, iki üslup, gömülme ve havada, eşya elde mi, tarih, renk, tekrar.
- Testler: `GDERI=0` ve `GDERI=1` tam paket (dört parça), `el_esya`, `ayak_kayma`. Faz 0 bitince durum.md'ye `## Faz 0: TAMAM` yaz, kaydet ve gönder; ben birleştirip 0.99.135'i çıkaracağım. Sonra Faz A'dan devam.
- Not: "bekleniyor" adlılar (Fatih, Hasan, Hüseyin, Niko, Kadri, Gagarin, Sinan, Vlad, Gurani, Çavuş, şoför) ve Macar elçi, kukuletalı, vezir, Sfrancis artık eşli (taban 399a5a08). Hikmet'in modeli var (`hikmet`) ama yüzü sözlük; eşleyebilirsen eşle.

## Neden
- Sahibinin isteği (1 Aralık): "Hepsinin eline eşyaları tam oturuyor mu dikkat et, mükemmel odaklan; oyun içinde sırıtmasınlar… savaşma sahnelerinde yeteri kadar eklemleri olsun; tam bir AA çalışma bekliyorum."
- Bugün karakter derisi (GDeri, G25/G25b; `scripts/npc/g_deri*.gd`) Tripo v1.0 iskeleti kullanıyor: 41 kemik, parmak yok. El tek parça bir eldiven; eşya elin önünde ya da üstünde duruyor, parmaklar sarmıyor.
- Silah modelleri (`assets/models/g/silah/`, 8 adet) oyunda kullanılmıyor. Yeni eşya modelleri (`assets/models/g/esya/`, 51 adet) yeni geldi.

## Benim pilotum (çalışıyor; tam boy kareler `docs/_ajan/gorev/G27_kanit/`)
1. **Parmak nakli** (`tools/model/parmak_nakil.py`):
   - Her karakterin aynı Tripo modelinden bir de v3.0 mixamo iskeleti (65 kemik, parmaklı) ürettim. İki iskeletin ağı birebir aynı: köşe sırası ve indeks aynı, ölçek farkı %0,2.
   - Nakil v3.0'dan 40 parmak kemiğini ve parmak bölgesinin ağırlıklarını oyundaki v1.0 GLB'ye taşır. Öbür 41 kemik, adları, öteki ağırlıklar ve bütün animasyonlar (a1 + a2) aynen kalır.
   - Yeni kemik adları: `L_`/`R_` + `Thumb|Index|Middle|Ring|Pinky` + `1..4`. 1–3 eklemlerdir (1 kök), 4 uçtur (ağırlıksız, IK ucu). Ebeveyn `L_Hand`/`R_Hand`.
   - Bu yüzden GDeri'nin kemik adları ve animasyonları değişmez; yalnız parmaklar eklenir.
2. **Otomatik kıvırma ekseni** (`tests/_model/parmak_pilot.gd`, `_kivirma_hazirla`):
   - Her eklemde dünya ekseni = parmak yönü × avuç normali. Pozitif açı parmağı avuca doğru büker. Eksen kemiğin dinlenme uzayına çevrilir.
   - Tripo kemiklerinin yerel eksenleri parmaktan parmağa farklı. Sabit bir eksen kullanma; pilotta denendi, işaret parmağı yana büküldü.
   - Avuç normali T-pozda aşağı. Boğum hattı serçeden işarete; parmak yönü bilekten orta parmak köküne.
3. **Silah kalibrasyonu ve yerleşim** (`_silah_yerlestir`):
   - Kalibrasyon: kabza merkezi (eşyanın kendi uzayında), uzun eksen ve uç yönü, en ekseni, gerçek boy (m), kabza yarıçapı.
   - Yerleşim: kabza avuç ortasına konur, avuç normali yönünde (avuç kalınlığı + r) kadar. Uzun eksen boğum hattına (serçeden işarete), en ekseni parmak yönüne hizalanır.
   - Tripo modelleri en uzun kenarı 1 birim gelir; gerçek boy kalibrasyondan gelir. Spathion 0,9 m; pilottan önce 1,8 m çıkıyordu.
4. **Kavrama ve başparmak IK** (`_kavra`, `_bas_ik`):
   - Dört parmak: kök, orta ve uç eklem açıları ~65/85/45° (1,7 cm yarıçaplı kabza).
   - Başparmak: CCD ile, uç kabzanın altından dolanır (kalan ≤ 0,2 mm).
   - Sonuç (kareler): İmparator spathion'u dinlenmede ve yürürken gerçekçi kavrıyor; dört parmak deri sargıyı sarıyor, topuz ve balçak yerinde.
5. **Araçlar:**
   - `tests/_model/parmak_tani.tscn`: iskelet ölçüsü, el ve parmak eksenleri, silah kutuları.
   - `tools/model/profil2.py`: eşyanın uzun ekseni boyunca dilim genişlikleri; kabza, balçak ve namlu bulmak için.
   - `tests/_model/esya_kare.tscn`: eşya stüdyo kareleri.

## Girdiler (benden, paket dalı `wip/gkadro-paket`)
- Faz A'ya başlarken `git fetch origin wip/gkadro-paket`, son hâlini birleştir. İzlenmeyen `.uid` çakışırsa yalnız çakışan yerel `.uid`'leri sil.
- Kadro: `assets/models/g/kadro/*.glb`, ~85 karakter (yeniçeri dahil), hepsi parmaklı; `kadro_katalog.json`.
- Eşya: `assets/models/g/esya/*.glb`, 51 adet; `esya_katalog.json` (ad, istem, üçgen, kutu). Kalibrasyon yok; senin işin.
- Silah: `assets/models/g/silah/*.glb`, 8 adet, zaten tabanda.
- Paket gecikirse pilot modeli (`docs/_ajan/gorev/G27_kanit/imparator_parmakli.glb`) ve var olan modellerle başla.

## Hedef
1. **Parmaklar GDeri'de.**
   - **Rahat el:** boşta parmaklar hafif kıvrık (kök 15–25°, orta 20–30°, uç 10–15°, başparmak hafif içe). Her karede animasyonun üstüne uygulanır; yalnız yakın LOD'da ve görünürken.
   - **Kalabalık:** pişmiş ve uzak katmanda parmak güncellemesi yok (G25b `g_deri_pisir.gd`); bütçe korunur.
   - **Animasyon:** Tripo animasyonları parmak kemiğine dokunmaz. Gerekirse animasyona göre jest (selam, işaret) eklenir.
2. **Kavrama sistemi** (yeni dosya, ör. `scripts/npc/kavrama.gd` + kalibrasyon tablosu `scripts/npc/esya_tutus.gd` ya da JSON).
   - **Tutuş türleri:**
     - güç (silindir; açılar kabza yarıçapına göre): kılıç, yatağan, balta, çekiç, satır, bıçak, kazma, kürek, süpürge, meşale, harbi, tokmak;
     - iki el (ikinci el IK ile sapın üstünde, doğal aralıkta): mızrak, teber, harbi, barut kepçesi, fitilli tüfek, kürek, kazma, kalas;
     - kanca: kova, fener, kandil, sepet kulpu;
     - çimdik: mektup, kartvizit, tezkire, misafir kartı, telefon;
     - düz: kitap, kalkan iç kayışı (kalkan sol önkol + el);
     - kucak: çuval, barut torbası, gülle, çömlek (iki el yanlardan).
   - **Kalibrasyon** her eşya ve silah için: gerçek boy (m), kabza noktası, uzun eksen ve uç yönü, en ekseni, kabza yarıçapı, tutuş türü, ikinci el noktası. Her satır kareyle doğrulanır (pilot `el` kareleri kalıbı: üst, avuç, ön, uç).
   - **Denetim** (yeni sonda/denetim, `^KAVRAMAAUDIT `), her karede:
     - kabza ile avuç ortası arası ≤ 1,5 cm;
     - parmak uçlarının kabza yüzeyine uzaklığı ≤ 1 cm;
     - eşya elden kopmaz, havada durmaz, ele ya da gövdeye gömülmez.
     - Denetim satırı sayılır; susturulmaz.
3. **Eşyaların gerçek modeli (NPC'ler).**
   - Kapsam: G25b'nin `_kok_esyasi_ele`, `_dirsek_esyasi_ele`, `EL_ESYA`; Rig aletleri (`Items.attach_tool`, `tool_model`, `_tool_pose`, `_two_hands`, `_grip2_point`); askerlerin silahları (`Soldier`, `Assault`, `WaveRunner`, `Duelist`, `Melee`).
   - Model katmanı açıkken (`--gderi=1`) `silah_*` ve `esya_*` modelleri gelir, parmaklar sarar. Prosedürel alet ya da silah yalnız modeli olmayan şey için kalır.
   - Eski bebek (GDeri yok) yolu bit bit aynı kalır.
4. **Dövüş.**
   - Dövüş sahnelerinde (20, 22, 26, 26o, 0, 30, 31o, 36b, 43o, 10h, 8y, 13, 24) model askerler silahlarını kavrayarak dövüşür.
   - Vuruş, kalkan, düşüş ve yaralanma pozlarında el ile silah doğru durur; düşen askerin silahı elden düşer ya da elde kalır, havada kalmaz.
   - **Eklem kalitesi:** dirsek, omuz, kalça ve diz büyük açılarda deri çökmez, kol ve bacak incelmez (kareyle). Gerekirse ağırlık düzeltmesi, GDeri'nin etek kalıbıyla; çalışma anında ve önbellekli.
   - **Animasyonlar:** Tripo v1.0 dövüş animasyonları (slash, hurt, hit_to_body_01, fall, flee_01) ve oyunun Rig dövüş pozları. Eksik olan için rapora "animasyon iste" satırı (kim, ne, hangi sahne); onları ben üretirim.
5. **Kanıt "aynı karede":** model askerler surların ve mekânların önünde (G26 ayrı çalışıyor). Oyuncunun gerçek bakışından da kare alınır.

## Dışında
- Oyuncu (Tolga) birinci şahıs eli, Tolga'nın eşyaları ve mini oyunlar ayrı görev (G28). Dokunma: `scripts/player/`, `Items.build` ve oyuncu yolu, mini oyun sahneleri.
- Surlar ve mekânlar G26'nın (`wip/mekan26`, çalışıyor). Dokunma: `scripts/world/`, `level/` dünya kurucuları, `gmodel*.gd`, `gorsel_dil.gd`.
- `assets/models/g/` altında üretim ya da değişiklik yok; modeller benden gelir.

## Kanıt (tam boy kareler, `docs/_kanit_aa27/kare/`)
- Her tutuş türü × en az 2 karakter: yakın plan (el, dört açı) + tam boy; dinlenme, yürüyüş, koşu, iş/dövüş anı.
- Dövüş sahnelerinden en az 8 kare: oyuncunun gerçek bakışı + yakın.
- Önce/sonra: G25b hâli (parmaksız) ile senin hâlin aynı karede.
- `sahip_*`: sahibine gösterilecek 8 kare.

## Testler (hepsi rapora, çıktılarıyla)
- Parse PASS.
- Bütün bölümler ×2, iki kipte: varsayılan (GDeri kapalı) ve `--gderi=1`. `tests/run_tests.sh`, `MAXFPS=20`, dört parça. Fail 0, denetim 0 (`KAVRAMAAUDIT` dahil).
- G25 ve G25b testleri (el_esya, ayak_kayma, GDERISAYIM vb.) PASS.
- Yükleme süresi ve başarım önce|sonra: yakın 30 kişilik sahne, parmak güncellemesinin kare maliyeti. YUKLEMEAUDIT_KESIN 0.

## Kurallar
- GÖRSEL İNDİRİM YASAK; KUTU YASAĞI; HAVADA DURAN HİÇBİR ŞEY OLMAZ; TEK GÖRSEL DİL.
- Replik, ses, denge ve bölüm akışı değişmez.
- GDeri varsayılanını açma; bu karar benim.
- **Yasaklar:**
  - oturum, zamanlayıcı, bildirim ve ajan açma araçları; `pkill`/`killall` (yalnız `kill <pid>`); ses üretimi; PR;
  - `main`'e ya da başka dala gönderim;
  - görev dışı dosya düzenleme;
  - izin istemi doğuran komutlar; `.git/` ya da `.gitignore` yazma; `git config`; `git clean`; `sudo` (apt-get dışında); `rm/mv/cp -r` hedefinde kabuk değişkeni;
  - denetim susturma.

## Fazlar (her biri `docs/_kanit_aa27/durum.md`'de `## Faz X: TAMAM`, kaydet ve gönder)
- 0: G25b görsel denetim düzeltmeleri (yukarıdaki FAZ 0; önce bu).
- A: parmaklar + rahat el + kalibrasyon aracı ve tablosu (8 silah + 51 eşya) + güç ve iki el kavrama (askerler, kareler).
- B: dövüş sahneleri (silah, kalkan, düşüş) + eklem kalitesi.
- C: NPC eşyaları (işçiler, satıcılar, Büro konukları, aletler) + kanca, çimdik, düz ve kucak tutuşları.
- D: tam doğrulama + rapor. Rapor bitince durum.md'nin İLK satırı `# G27 durum: BİTTİ`.

## Rapor (`docs/_kanit_aa27/rapor.md`)
1. Hedef tablosu.
2. Kalibrasyon tablosu (eşya → tutuş, kare).
3. Testler.
4. Başarım ve yükleme.
5. Hâlâ kötü olanlar.
6. "Model iste" ve "animasyon iste" listeleri.

## Süre
2–3 gün.

## DÜZELTMELER (danışman incelemesi, kod okuması; yukarıdakilerle çelişirse bunlar geçerli)

Kanıtlar `origin/wip/karakter25b` (116bf42e3) dalındandır; `g_deri.gd` satırları o sürüme göredir. Hiçbir şey çalıştırılmadı; hepsi kod okumadır.

### A. GDeri gerçekte nasıl çalışıyor (yazının varsayımlarıyla çelişenler)

**1. Eşya ele takılmıyor; el eşyaya gidiyor. Pilot bunun tersini yapıyor.**
- Sorun: Pilot silahı el kemiğine `BoneAttachment3D` ile takıyor (`parmak_pilot.gd:89-96,216-251`). GDeri'de silah Rig'in dirsek pivotunda kalır; modelin bileği iki kemikli IK ile bebeğin `hand` meta noktasına gider (`g_deri.gd:896-924`).
- IK'nın uca getirdiği nokta bilek kemiğidir, avuç ortası değil. Elin yönü Rig bilek pivotundan gelir, eşyadan değil (`:892-895,931`).
- Bugünkü hata payı 6 cm (`:1005-1010`; `tests/_karakter/el_esya.gd:8`). Yazının 1,5 cm hedefi bu mimaride kendiliğinden çıkmaz.
- Doğrusu: yazı hangi yolu istediğini söylemeli (KARAR 1). Önerim eşyayı pivotta bırakmak; gerekçesi KARAR 1'de.

**2. Parmak kemikleri katman 2'de her karışımda dinlenmeye çekilir.**
- Sorun: Zincir dışındaki bütün kemikler `_yazilan` listesine girer (`:742-751`) ve `w < 1` iken her karede, tam katman 2'de bir kez dinlenmeye yazılır (`:934-941`). 40 parmak kemiği de bu listeye düşer; rahat el ve kavrama pozu silinir.
- `poz_aktar` da `_rest_yazildi = false` yapar (`:178-189`): pişmiş kalabalıkta parmaklar dümdüz T-poz çıkar.
- Doğrusu: parmak kemikleri `_yazilan` dışında tutulur, pozları ayrı yazılır. Yazıdaki "GDeri değişmez; yalnız parmaklar eklenir" cümlesi yanıltıcı.

**3. Tripo dövüş animasyonları oyunda hiç oynatılmıyor.**
- Sorun: GDeri yalnız `idle/walk/run/standing_relax/look_around` oynatır (`:32,279-306,397`). Silahlı kişi katman 1'e hiç giremez: `_holding` (`:259`), `armed` metası (`:263`), `rig.lock` (`:257`).
- Dövüş, `LimbAnim` ile Rig pivotlarına yazılan Quaternius kliplerinden gelir (`limb_anim.gd:1-7`; `duelist.gd:44,138-145`). Modele Rig aktarımıyla geçer.
- `slash/hurt/hit_to_body_01/fall/flee_01` 70 modelin yalnız 11'inde var (`kadro_katalog.json`): giustiniani, zaganos, leon, biz_mizrakci, biz_okcu, biz_muhafiz, ceneviz_asker, azap, sipahi, firuz, asker_yeniceri.
- G25b iş animasyonlarını (dig/chop) "oyunun aletli işleriyle uyuşmuyor" diye kanıtla reddetti (`docs/_kanit_karakter25b/durum.md`, Faz C).
- Doğrusu: Hedef 4'ün animasyon maddesi "dövüş pozları Rig/LimbAnim aktarımıyla gelir; Tripo klipleri kullanılmaz" olmalı. Kullanılacaksa ayrı karar (KARAR 6).

**4. Sol/sağ eşlemesi addan okunamaz.**
- Sorun: Bebeğin `"r"` kolunun modelde `R_` mi `L_` mi olduğu omuz konumunun işaretinden çözülür (`:718-721`).
- Doğrusu: parmak kemikleri zincirin el kemiğinin (`z["kem"][2]`) ön ekinden türetilir. `"r" → R_Index1` diye sabit yazılmaz.

**5. Pilotun ölçeği GDeri'ninkiyle aynı değil.**
- Sorun: Pilot boyu kutu yüksekliğinden 1,8 m'ye ölçekler, metre→iskelet birimi için `/BOY_M` kullanır (`parmak_pilot.gd:12,83,231-233`). GDeri baş kemiği yüksekliğinden ölçekler ve kişinin kendi ölçeği de var (`:368-369,671`; çocuklar, Hikmet).
- Doğrusu: kabza yarıçapı, avuç kalınlığı ve silah boyu `olcek × kisi.scale` ile çevrilir.
- Ek: `_kol_uzat` el kemiğinin poz konumunu 1,12 kat öteler (`:613-628`). Pilot `get_bone_global_rest` ile yerleştiriyor (`:219-223`); GDeri'de poz kullanılmalı.

**6. Pilot yalnız sağ eli, tek karakteri, tek silahı denedi.**
- Sorun: `_kivirma_hazirla("Right")`, `_bas_ik` ve `_silah_yerlestir` sağ ele sabit (`parmak_pilot.gd:85,186,217`). Sol el (kalkan, yay, iki el tutuşun ikinci eli) ve öbür modeller denenmedi.
- Doğrusu: Faz A'nın ilk işi sol el ve en az 5 farklı gövdede (zırhlı, etekli, çocuk, kadın, işçi) eksen doğrulaması olmalı.

**7. Uzun eşyada tutuş noktası sabit değil.**
- Sorun: Kol yetmezse `_tutus` eli eşyanın en uzun ekseni boyunca kaydırır (`:1032-1060`); kol %25'e dek uzar (`:916-928`). Mızrak, kürek ve teberde "kabza noktası" kalibrasyonu tek nokta olamaz.
- Doğrusu: uzun eşyada kalibrasyon "sap ekseni + izinli aralık + yarıçap" olur; denetim eksene uzaklığı ölçer.

**8. İki elli aletlerde GDeri bugün "eşya tutuyor" saymıyor.**
- Sorun: `two` kipindeki alet kişinin kökünün çocuğudur (`items.gd:423-426`); `rig._holding` yalnız dirsek çocuklarına bakar (`rig.gd:326-344`). IK yalnız iş `IS_KOL` içindeyse ve erim içindeyse çalışır; `_tutus` ve uzama yok (`g_deri.gd:904-915,1027`).
- `rammer`, `powder_ladle`, `handspike` aletlerinin işi boş (`items.gd:275-281`): bunlarda IK hiç devreye girmez.
- Fitilli tüfek (`handgun`) da kişinin köküne takılır, elde değildir (`soldier.gd:384-393`).
- Doğrusu: yazı bu üç durumu "bugün el eşyada değil; önce IK kapsamı genişletilir" diye adlandırmalı.

**9. Denetim "her karede ≤ 1,5 cm" olarak ölçülemez.**
- Sorun (seyreltme): 12 m'den öte iskelet 2–10 karede bir güncellenir (`:33-35,228-250`); 22 m'den öte kol IK'sı hiç yok (`:899`).
- Sorun (başsız): aktarım bir sonraki karenin `process_frame`'inde çalışır (`:409-414`). Dışarıdan ölçen sonda 20 FPS'te savrulan kılıçta bir karelik gecikmeyi hata sanar.
- Sorun (kaba ölçüt): bugünkü `GDERIAUDIT_ADAY el` saniyede bir ölçer, eşiği 6 cm, testi düşürmez (`:962-965,1005-1021`).
- Doğrusu: `KAVRAMAAUDIT` GDeri'nin içinde, `_son()` biter bitmez, yalnız `_seyrek == 1` ve görünür kişide ölçülür. "Uç–kabza yüzeyi" ağdan değil kalibrasyon silindirinden hesaplanır.

**10. Model kararı kuşanma anında belli değil.**
- Sorun: `giydir` `_ready` sonunda çağrılır, model çözümü ilk `_process`'e ertelenir (`:143-155,192-195`). `StoryDuel.make` `spk` metasını kişi kurulduktan sonra koyar (`story_duel.gd:118`).
- Doğrusu: silah ve eşya modeli `equip` içinde değil, GDeri'de (`_kur` ve dirsek çocuk sayısı değişince) takılır.
- Kılıç, kalkan, yay ve balta düğümleri adsız (`soldier.gd:362-383,406-411`). `equip`/`give_tool` yalnız bir meta (ör. `esya_tur`) ekler; alet düğümünde `tool_kind` zaten var (`items.gd:403`). Bu, eski bebek yolunu bit bit aynı bırakır.

**11. `Blades` oyuncuyla ortak.**
- Sorun: `Blades.kilij/spathion/shield` oyuncunun birinci şahıs kılıcını da kurar (`duel.gd:868,879,1442,1449`). `Items.build` oyuncunun elindeki eşyadır (`player.gd:2311,2620`) ve NPC'nin `Rig.hold_item`'ına da gider.
- Doğrusu: `Blades` ve `Items.build` gövdeleri değişmez; takas GDeri tarafında görsel olarak yapılır. Yazının "Dışında" bölümüne `scripts/combat/blades.gd` ve `duel.gd` eklenmeli.

### B. Silahlar ve dosya/işlev adları

**12. Kapsam listesindeki adlar doğru ama eksik ve bir kısmı yanlış sınıfta.**

| Ad | Durum | Kanıt |
|---|---|---|
| `_kok_esyasi_ele`, `_dirsek_esyasi_ele`, `EL_ESYA` | var; `DIRSEK_ESYA` yazıda eksik | `g_deri.gd:457-498,634-662` |
| `Items.attach_tool`, `tool_model`, `_tool_pose`, `_two_hands`, `_grip2_point` | var | `items.gd:293,392,468,516,535` |
| `Soldier.equip` / `give_tool` | var | `soldier.gd:347,421` |
| `Person.equip` / `give_tool` | yazıda yok; kandil, fener, haç, buhurdan, değnek, yay, kalkan burada | `person.gd:1238,653` |
| `Duelist` | silah `Blades` ile kendi `_ready`'sinde; gövde `Person` | `duelist.gd:105,121-136` |
| `Melee`, `WaveRunner` | silah kurmaz; `Duelist` üretir | `melee.gd:493-509,710-721`; `wave_runner.gd:193-200` |
| `Assault` | çoğu pişmiş siluet ve MultiMesh; yalnız merdiven ekipleri gerçek `Soldier` | `assault.gd:128,575,1260` |

Yazıda olmayan silah kuran yerler:
- `combat/wall_crowd.gd:81-97`, `wall_guard.gd:30-34`, `gunner.gd:136`, `trespass.gd`.
- `level/battle_extras.gd:129,263`, `garrison.gd`, `night_army.gd`, `petrion.gd`, `rout.gd`, `fallen_city.gd`, `sea_battle.gd`.
- `world/city_life.gd` (4), `world/ist/hayat_yakin_govde.gd` (2), `world/rear_life.gd`.
- `chapter26.gd` (9), `chapter8y.gd:637-687`, `chapter30o.gd` (4), `chapter21.gd` (4).
- `Crowd.ottoman/byzantine` pişirme (`crowd.gd:38-44,74-81`).

**13. Model açıkken silahlı kişilerin bir kısmı zaten eski bebekte.**
- Sorun: `Person` sarıklıysa model yok: `PERSON_SAPKA`'da `turban` yok (`g_deri_esleme.gd:100-103`). `Melee._fresh_ally` üçte bir sarıklı dost üretir (`melee.gd:712-714`); `look_of` Soldier'ın sarığını aynen taşır (`:481-490`).
- Adlı `SPK_HASAN/HUSEYIN/NIKO/FATIH/KADRI` "bekleniyor" (`:35-38`).
- Doğrusu: dövüş karelerinde iki üslup çıkar. Yazı "modeli olmayan düellocu rapora 'model iste'" demeli ya da Duelist gövdesine `gderi_tip` verilmesine izin vermeli (dövüş dosyasına tek satır).

**14. Silah eşlemesi yazıda yok; pakette kılıç (kilij) yok.**
- Sorun: 8 model: `bizans_kalkan, kalkan, mizrak, sadak, spathion, teber, yatagan, yay` (`assets/models/g/katalog.json`). Oyunun türleri: `spear, sword(kilij), shield, bow, handgun, torch, axe` (`soldier.gd:347-411`).
- Açıkta kalanlar: kilij → yatağan mı (KARAR 4), fitilli tüfek, meşale, balta. `teber` ve `sadak`'ın bugün karşılığı yok.
- Uzun eksen modele göre değişir: spathion, yatağan, yay ve mızrakta Z; teber ve kalkanlarda Y (katalog `kutu_*`).
- Mızrağın kutusu Y'de 0,77 birim: model eğik ya da uç geniş. `profil2.py` ile bakılmalı.

**15. Oyundaki silahlar bilerek abartılı boyda.**
- Sorun: Düellocu kılıcı 1,25 kat (`duelist.gd:128`), mızrak 2,7 m (`soldier.gd:358`), kalkan 0,8 kat (`:372`). "Gerçek boy" silueti ve okunurluğu değiştirir.
- Sur mazgallarından taşan mızrak ve kalkan duruşları (`rig.arm_shield`, `rig.gd:362-388`) bu boylara göre ayarlı.
- Doğrusu: KARAR 5.

**16. Düşen silah yolu bugün `Blades` düğümünü taşıyor.**
- Sorun: `drop_weapons` `sword`/`shield` düğümünü sahneye `reparent` eder (`duelist.gd:701-727`); `withdraw` da öyle (`:459-466`). Yığılma (`yigilma.gd`) metası katman 2'yi zorlar (`g_deri.gd:263`).
- Doğrusu: model aynı düğümün çocuğuysa düşme kendiliğinden çalışır. Kemiğe takılırsa bu iki işlev ve `el_esya` testi yeniden yazılmalı.

### C. Bölüm listesi

**17. Liste dövüş listesi değil; G26'nın sur listesine benziyor.**

| Bölüm | Gerçek | Kanıt |
|---|---|---|
| 20, 26, 26o, 36b | kılıç dövüşü (`WaveRunner`) | `chapter20/26/26o/36b.gd` |
| 30 | kılıç dövüşü (`StoryDuel`) | `chapter30.gd` |
| 0, 22 | hücum arka planı (`Assault`, `WallFight`, `Garrison`), düello yok | `chapter0.gd`, `chapter22.gd` |
| 8y | silahlı nöbetçiler, dövüş yok | `chapter8y.gd:637-687` |
| 24 | bir `equip`, dövüş yok | `chapter24.gd:149` |
| 31o | fetih sonrası (`FallenCity`, `Crowd.place`) | `chapter31o.gd` |
| 43o | `DroneDefense`, düello yok | `chapter43o.gd` |
| 10h, 13 | dövüş sistemi yok | grep boş |

Eksik gerçek dövüş bölümleri:
- 20o, 21o, 30o, 37o (`WaveRunner`).
- 22o, 29 (`StoryDuel`).
- 41o, 42b (talim, `Duelist.new`).
- `scenes/arena.tscn` (`run_tests.sh:201`).

Silahlı kalabalık ve nöbetçi bölümleri: 30o, 38o (`WallGuard`), 32o.

Doğrusu: liste ikiye ayrılır: "düello" (20, 20o, 21o, 22o, 26, 26o, 29, 30, 30o, 36b, 37o, 41o, 42b, arena) ve "silahlı kalabalık" (0, 22, 8y, 31o, 32o, 38o, 43o).

### D. Testler

**18. Paket `--gderi=1` ile koşturulamaz.**
- Sorun: `run()` argümanları olduğu gibi geçirir (`run_tests.sh:73`); araya bayrak sokan değişken yok. Model ortam değişkeniyle açılır (`g_deri.gd:131-134`).
- Doğrusu: `GDERI=1 MAXFPS=20 SHARD=k SHARDS=4 tests/run_tests.sh`, k = 0..3. Varsayılan 8 parça (`:60-62`).
- G25b yorumu "son adım varsayılanı açar" diyor (`g_deri.gd:129`) ve durum dosyası hâlâ "SÜRÜYOR". "Kapalı" kip de açıkça `GDERI=0` ile koşulmalı.

**19. `KAVRAMAAUDIT` satırı paketin süzgecinde yok.**
- Sorun: `run()` yalnız belirli önekleri gösterir ve düşürür (`:77`). Yeni satır eklenmezse "denetim 0" boş yere doğru çıkar.
- Doğrusu: `run_tests.sh`'e gösterme ve `fail=1` satırı eklenir (yalnız ekleme; G26 da aynı dosyaya ekliyor).

**20. `GDERISAYIM` test değil.**
- Sorun: Bilgi satırıdır, düşürmez (`:80-84`).
- Doğrusu: "önce|sonra `yok=` ve `aday=` artmamalı" denmeli. Ayrıntı için `GDERILISTE=1`.

**21. G25/G25b testlerinin gerçek adları.**
- Pakette: `tests/_karakter/el_esya.tscn` (`ELESYA SONUC`) ve `ayak_kayma.tscn` (`AYAKKAYMA SONUC`); yalnız `SHARD=2`'de, `--fixed-fps 60 -- --gderi=1` (`:215-218`).
- Paket dışı kare sahneleri: `buro_konuk`, `is_anim_kare`, `kalabalik_kare`, `poz_kare`, `vitrin`.
- Ölçüm: `scenes/kum/asker_olcum.tscn` (`KUMOLCUM … gderi= kemik= gderi_ort_ms=`).
- Tuzak: `el_esya` eşyayı dirsek pivotunda arar (`el_esya.gd:87-100`). Eşya kemiğe taşınırsa ölçüm sayısı sessizce düşer ve `hata=0` kalır. `olcum=` sayısı da (G25b'de 136) rapora yazılmalı.

**22. Pilot dosyaları ve araçlar depoda yok.**
- Sorun: `tests/_model/parmak_pilot.*`, `parmak_tani.*`, `esya_kare.*` yerelde izlenmiyor (`git status: ??`). `tools/model/` dizini yok; araçlar `/root/is/parmak/arac/` altında.
- `parmak_nakil.py` `glb.py`'ye ve sabit yola bağlı (`parmak_nakil.py:7,9`); numpy ister. Yazı `glb.py`'yi hiç saymıyor.
- Yerelde `docs/_ajan/gorev/G27_kanit/` ve `assets/models/g/esya/` de yok. Kadro bugün 70 model, parmaksız (`origin/wip/gkadro-paket` ed3774bb).
- Doğrusu: taban commit'ine pilot, `glb.py` dahil araçlar (yol düzeltilmiş) ve kanıt kareleri girmeli. "Paket gelmediyse" yolu tek modelle (`imparator_parmakli.glb`) sınırlı kalır; yazı bunu söylemeli.

**23. "Yakın 30 kişilik sahne" ölçümü yok; başsızda deri maliyeti görünmez.**
- Sorun: Mevcut ölçüm 250 ve 1000 kişi (`asker_olcum.gd:800-823`). G25 raporu pencereli süreyi "llvmpipe sınırında, anlamlı değil" diye yazdı (`docs/_kanit_karakter25/rapor.md:145`).
- Doğrusu: yeni sahne `tests/_karakter/` altına. Ölçülecek olan `GDeri.son_ort_ms()` ile `tam_hesap/kare` (`GDERI_DBG`, `g_deri.gd:58-65`). GPU deri maliyeti "ölçülemedi" diye yazılır.

### E. Pişmiş kalabalık

**24. Model silah pişmiş kalabalıkta beyaz çıkar.**
- Sorun: Pişirici bebekten kalan eşyaları köşe rengiyle, UV'yi beyaz şeride koyarak ekler (`crowd.gd:185-214`; `g_deri_pisir.gd:8-11,18`). Dokulu GLB silahın rengi kaybolur.
- Doğrusu: KARAR 3.

**25. Kalabalık önbelleği yeni dosyaları bilmiyor.**
- Sorun: Tuz yalnız `soldier/person/char_kit/rig`, üç `g_deri*` dosyası ve kadro `bayt` değerlerinden oluşur (`crowd.gd:133-141`; `g_deri_pisir.gd:27-40`). `items.gd` yalnız `tool:` anahtarında var (`crowd.gd:28-29`).
- `kavrama.gd`, kalibrasyon tablosu, silah GLB'leri ve `blades.gd` değişince `user://crowd_cache` eski ağı verir; önce/sonra kareleri yanlış çıkar.
- Doğrusu: yeni dosyalar `tuz()` listesine eklenir ya da `SURUM` artırılır (`g_deri.gd:22`). Parmaklı kadro geldiğinde katalogdaki `bayt` güncel olmalı.

**26. "Pişmişte parmak güncellemesi yok" doğru; "parmak pozu yok" olmamalı.**
- Sorun: Pişmiş ağ 150 m'ye dek yakın katmandır (`crowd.gd:10`). `WallCrowd` aynı figürü canlı askere çevirir (`wall_crowd.gd:40-97`). Düz parmakla pişen el, canlısının yanında sırıtır.
- Doğrusu: pişirme anında kavrama ya da rahat el pozu bir kez yazılır; çalışma anı maliyeti sıfırdır. (Madde 2 çözülmeden olmaz.)

### F. Dosya çakışması (G26)

**27. Yazıdaki yasaklar G27'nin kendi işini engelliyor; G26 ile gerçek çakışma dar.**
- G26'nın yasakları zaten G27 alanını boş bırakıyor: `scripts/npc/`, `assault.gd`, `night_army.gd`, `pose_crew.gd`, `siege_chaos.gd`, `hayat_yakin*.gd`, `fig_costume.gd`, `ordugah_kisi.gd`, `Items` (`G26_mekan.md:298-299`).
- G27 yazısı `scripts/world/` ve "`level/` dünya kurucuları"nı yasaklıyor. Oysa silah kuşandıran `world/city_life.gd`, `hayat_yakin_govde.gd`, `rear_life.gd`, `ordugah_kisi.gd` ve `level/garrison.gd`, `battle_extras.gd` oralarda.
- Önerilen İZİNLİ liste:
  - `scripts/npc/` tamamı (yeni `kavrama.gd`, tablo dahil);
  - `scripts/combat/` içinde `duelist.gd`, `wall_crowd.gd`, `wall_guard.gd`, `gunner.gd`, `trespass.gd`, `drill.gd`: yalnız meta ve kanca satırı;
  - `scripts/level/items.gd`: yalnız `tool_model`/`attach_tool` meta satırı; `build` gövdesi değil;
  - `level/fig_costume.gd`, `assault.gd`, `night_army.gd`, `siege_chaos.gd`, `pose_crew.gd`, `garrison.gd`, `battle_extras.gd`, `petrion.gd`, `rout.gd`, `fallen_city.gd`, `sea_battle.gd`;
  - `world/city_life.gd`, `world/rear_life.gd`, `world/ist/hayat_yakin*.gd`, `ordugah_kisi.gd`: yalnız kişi ve eşya satırları;
  - bölüm betiklerinde yalnız `equip`/`give_tool`/`gderi_tip` satırları;
  - `tests/_karakter/`, `tests/_model/`, `tools/model/`, `docs/_kanit_aa27/`;
  - `tests/run_tests.sh`: yalnız ekleme.
- Önerilen YASAK liste:
  - `scripts/world/gmodel*.gd`, `gorsel_dil.gd`, sur kurucuları (`surlar*.gd`, `sur_kule.gd`, `sur_oyun*.gd`, `eski_sur.gd`), `world1453.gd`;
  - `level/camp_day.gd`, `camp.gd`, `night.gd`, `dressing.gd`, `scenery.gd`, `zemin.gd`, `otag_hall.gd`, `bureau.gd`, `edirne_*.gd`, `street2026.gd`, `hardware_store.gd`, `garage.gd`;
  - `chapter10a.gd`, `chapter21.gd`, `chapter21o.gd` (G26 izinli dosyaları);
  - `scripts/player/`, `combat/duel.gd`, `combat/blades.gd` gövdeleri, `Items.build`.
- Gerçek kesişimler:
  - `camp_day.gd:560` (`Items.tool_model("axe")`) ve `otag_hall.gd`'deki tek `equip`: dokunulmaz, GDeri tarafı halleder.
  - `chapter21.gd`'deki 4 `equip`: aynı.
  - `run_tests.sh`: iki taraf da yalnız ekler; birleşmede elle çözülür.
- Eşya modelini yüklemek için `Props.model` (`props.gd:807`) ya da GDeri'nin kendi malzeme kalıbı (`g_deri.gd:670-707`) kullanılır. `gmodel.gd` düzenlenmez.

### G. Başarım

**28. 41→81 kemiğin bedeli ve seyreltme kuralı yazıda sayısız.**
- Bugünkü ölçü: 250 kişi, 10 250 kemik, aktarım 2,8 ms/kare, kare +%24 (`docs/_kanit_karakter25/rapor.md:137-141`).
- Kemikle doğrusal büyüyen kalemler (çıkarım, ölçülmedi):
  - iskelet güncellemesi ve deri matrisi yüklemesi; katman 1'de her güncellemede bütün kemikler kirlenir, yaklaşık 2 kat;
  - karışım karelerinde `_yazilan` döngüsü 34→74 kemik (`:934-941`);
  - `_olc_anim` kurulumu: model başına bir kez, animasyon × 65 örnek (`:793-835`);
  - pişirmede bağ sayısı (`g_deri_pisir.gd:65-70`).
- Pilotun başparmak IK'sı pahalı: 16 tur × 3 kemik; her adım `get_bone_global_pose` ile bütün iskeleti yeniden hesaplatır (`parmak_pilot.gd:193-209`). Her karede, 30 kişide kabul edilemez.
- Önerilen kural:
  - parmak pozu (model, eşya, el) başına bir kez, el kemiği uzayında hesaplanır ve önbelleğe alınır;
  - yalnız tutuş değişince (dirsek çocuk sayısı, `:1038-1041` kalıbı) ve `_seyrek == 1` iken (12 m içi) yeniden yazılır;
  - rahat el `_kur`'da bir kez yazılır. Animasyon parmak izine dokunmadığı için poz kalır; "her karede uygulanır" cümlesi kaldırılmalı.
- Bütçe önerisi: yakın 30 kişide aktarım artışı ≤ %15; 250 kişide ≤ +0,5 ms; kurulum (kişi başı) ≤ +%10.
- Yükleme: eşya modeli başına ilk yükleme 45–90 ms sınıfında (G26 DÜZELTME 24). 59 model tabloda tembel yüklenmeli.

## KARAR GEREKLİ

1. **Eşya nerede durur?**
   - (a) Rig pivotunda kalır, model aynı düğümün çocuğu olur. El IK'sı avuç ortasını kabzaya, bilek yönünü kabza eksenine götürecek biçimde inceltilir.
   - (b) El kemiğine `BoneAttachment` ile taşınır (pilot gibi).
   - Öneri: (a). Düşen silah, `rig._holding`, pişirme, `el_esya` ve Unclip aynen çalışır. (b) yalnız mantığı olmayan simge eşyada kalır (`EL_ESYA`, `DIRSEK_ESYA`).
2. **Denetim eşiği ve kapsamı.**
   - Öneri: 1,5 cm yalnız `_seyrek == 1`, görünür, IK erim içinde; uzun sapta eksene uzaklık. Uzakta bugünkü 6 cm adayı kalır.
3. **Pişmiş kalabalıkta silah.**
   - (a) prosedürel silah kalır;
   - (b) model silah, köşe rengi dokudan örneklenerek pişer;
   - (c) silah dokusu kalabalık atlasına eklenir.
   - Öneri: (b). Tek malzeme ve çizim çağrısı korunur, canlı askerle aynı siluet olur.
4. **Kilij için model.**
   - Yatağan (1453 için dönem dışı) mı, yeni `silah_kilic` mi? Fitilli tüfek, meşale ve balta için de aynı soru.
   - Öneri: model gelene dek prosedürel kalır, rapora "model iste"; yatağan kullanılmaz.
5. **Silah boyu.**
   - Gerçek boy (0,9 m) mı, oyunun okunur boyu (1,25 kat kılıç, 2,7 m mızrak) mı?
   - Öneri: kalibrasyon bugünkü prosedürel boyu hedefler; gerçek boy ayrı sütun olur. Siluet, mazgal ve kalkan duruşları bozulmaz.
6. **Tripo dövüş klipleri.**
   - Öneri: kullanılmaz; dövüş Rig/LimbAnim aktarımında kalır. Yalnız 11 modelde varlar ve oyunun vuruş zamanlamasıyla bağları yok.
7. **Rahat el.**
   - Öneri: `_kur`'da bir kez; pişmişte de bir kez. Her kare değil.
8. **Modeli olmayan düellocular (sarıklı, adlı).**
   - Öneri: Duelist gövdesine tarafına göre `gderi_tip` (`osm_asker`/`biz_asker`) izni; adlılar "bekleniyor" kalır.
9. **G25b bitmeden başlama.**
   - `durum.md` hâlâ "SÜRÜYOR", Faz D yok; varsayılan bayrak akıbeti belirsiz.
   - Öneri: taban G25b raporu çıktıktan sonra sabitlenir. İlk iş olarak parmaklı kadro ile G25b ölçütleri (`el_esya`, `ayak_kayma`, `KUMOLCUM`) yeniden koşulur ve taban sayıları yazılır.
10. **Eklem ağırlık düzeltmesi.**
    - "Etek kalıbıyla" denmiş; o kalıp ağı yeniden kurar ve LOD'u çalışma anında üretir (`g_deri.gd:533-605`).
    - Öneri: tek geçişte, etekle aynı önbellekte (`_etek_ag`) birleştirilir; hangi modellere uygulanacağı liste olarak verilir.

## Genel değerlendirme

Yazının hedefi net, pilot da sağlam bir başlangıç. Ama yazı pilotun mimarisini (silah ele takılı, tek el, kendi ölçeği, her karede CCD) GDeri'ye taşınabilir sayıyor. GDeri tersine kurulu: eşya pivotta, el eşyaya gider, silahlı kişi hep Rig aktarımındadır, zincir dışı kemikler dinlenmeye çekilir.

Bu haliyle yardımcı büyük olasılıkla üç yerde takılır:
- parmak pozunun silinmesi (madde 2);
- ölçülemeyen 1,5 cm denetimi (madde 9);
- pişmiş kalabalıkta beyaz silah ve eski önbellek (madde 24, 25).

Ayrıca bölüm listesi dövüş listesi değil, test komutu çalışmaz, pilot dosyaları depoda yok ve `scripts/world/` yasağı işin bir kısmını kapatıyor.

KARAR 1, 3, 4, 5 ve 9 yazıya işlenmeden başlatılmamalı. Bunlar işlenirse kapsam 2–3 günde ancak Faz A ve B'ye yeter; Faz C'deki 51 eşya kalibrasyonu ayrı tur olarak düşünülmeli.

## KARARLARIM (en son söz bunlardır; yukarıdaki "KARAR GEREKLİ" maddelerinin cevabı)

1. **Eşya Rig pivotunda kalır** (DÜZELTME 1, seçenek a). Model, bugünkü prosedürel eşyanın bulunduğu düğümün çocuğu olur; düşen silah, `rig._holding`, pişirme, `el_esya` ve Unclip aynen çalışır. El IK'sı inceltilir: avuç ortası kabzaya, bilek yönü kabza eksenine gelir. Parmak pozu el kemiğine yazılır. `BoneAttachment` yalnız mantığı olmayan simge eşyalarda (`EL_ESYA`, `DIRSEK_ESYA`) kullanılabilir. Pilotun geometrisi (otomatik kıvırma ekseni, kalibrasyon, kabza–avuç ilişkisi, başparmak sarma) bu yönde uygulanır: el eşyaya gider, eşya ele gitmez.
2. **Denetim** (`KAVRAMAAUDIT`): GDeri'nin içinde, `_son()` biter bitmez; yalnız `_seyrek == 1`, görünür ve IK erim içindeki kişide. Eşikler:
   - avuç ortası ile kabza ekseni (uzun sapta izinli aralık içinde eksene uzaklık) ≤ 1,5 cm;
   - parmak uçları kalibrasyon silindirinin yüzeyine ≤ 1 cm.
   Uzakta bugünkü 6 cm adayı kalır. `run_tests.sh` süzgecine gösterme ve `fail=1` satırı eklenir (DÜZELTME 19).
3. **Pişmiş kalabalıkta silah:** model silah pişer, köşe rengi dokudan örneklenir (seçenek b). Tek malzeme ve çizim çağrısı korunur. Pişirme anında rahat el ya da kavrama pozu bir kez yazılır (DÜZELTME 26). Önbellek tuzuna yeni dosyalar (kavrama, tablo, silah GLB'leri) eklenir ya da `SURUM` artırılır (DÜZELTME 25).
4. **Kılıç (kilij):** yatağan 1453 için dönem dışı; kullanılmaz. `silah_kilic` (ve kını `silah_kilic_kin`) modelini üretiyorum; pakete gelir. Gelene dek kilij prosedürel kalır.
   - Fitilli tüfek: `esya_fitilli_tufek` (yeniden üretildi). Meşale: `esya_mesale`. Balta: `esya_balta`. Teber ve sadak kareyle uygunsa kullanılır.
   - Mızrağın kutusu tuhaf (Y 0,77); `profil2.py` ile bak. Kötüyse "model iste".
5. **Silah boyu:** kalibrasyon bugünkü oyun boyunu hedefler (düellocu kılıcı 1,25 kat, mızrak 2,7 m, kalkan 0,8 kat; DÜZELTME 15). Siluet, mazgal ve kalkan duruşları bozulmaz. Tabloda gerçek boy ayrı sütun.
6. **Tripo dövüş klipleri kullanılmaz;** dövüş Rig/LimbAnim aktarımında kalır (DÜZELTME 3). Eksik poz ya da hareket için rapora "animasyon iste" satırı.
7. **Rahat el** `_kur`'da bir kez, pişmişte de bir kez yazılır; her karede değil. Parmak kemikleri `_yazilan` dışında tutulur (DÜZELTME 2). Kavrama pozu (model, eşya, el) başına bir kez hesaplanır ve önbelleğe alınır. Yalnız tutuş değişince ve `_seyrek == 1` iken yeniden yazılır. Her karede CCD yok (DÜZELTME 28).
8. **Modeli olmayan düellocu:** Duelist gövdesine tarafına göre `gderi_tip` (`osm_asker` / `biz_asker`) verilebilir; bu, dövüş dosyasına tek satır. Adlılar "bekleniyor" kalır. Sarıklı Person (`PERSON_SAPKA`'da `turban` yok) ve öbür modelsiz tipler rapora "model iste" (tip, kaç kişi, hangi bölüm); onları üretirim.
9. **Taban:** G25b birleştikten sonraki `wip/ist2-birlesik` (yukarıda). İlk iş: parmaklı kadro paketini al, G25b ölçütlerini (`el_esya` `olcum=`/`hata=`, `ayak_kayma`, `KUMOLCUM`, `GDERISAYIM yok=/aday=`) yeniden koş ve taban sayıları rapora yaz.
10. **Eklem ağırlık düzeltmesi:** tek geçişte, etekle aynı önbellekte (`_etek_ag`); hangi modellere uygulandığı liste olarak rapora.
11. **Dosyalar:** DÜZELTME 27'deki İZİNLİ ve YASAK listeleri aynen geçerli. Ayrıca yasak: `scripts/combat/blades.gd` ve `duel.gd` gövdeleri, `Items.build` (oyuncu ve G28 için). İzinli dosyalarda yalnız tarif edilen satırlar değişir.
12. **Bölümler:** DÜZELTME 17'deki iki liste geçerli. Düello: 20, 20o, 21o, 22o, 26, 26o, 29, 30, 30o, 36b, 37o, 41o, 42b, arena. Silahlı kalabalık: 0, 22, 8y, 31o, 32o, 38o, 43o. Kanıt kareleri bu listelerden.
13. **Testler** (DÜZELTME 18–21):
    - `GDERI=1 MAXFPS=20 SHARD=k SHARDS=4 tests/run_tests.sh` ve `GDERI=0` ile aynısı (k = 0..3).
    - `el_esya` `olcum=` sayısı düşmemeli; `GDERISAYIM` `yok=`/`aday=` artmamalı.
14. **Başarım bütçesi:**
    - yakın 30 kişide aktarım artışı ≤ %15; 250 kişide ≤ +0,5 ms; kişi başı kurulum ≤ +%10;
    - eşya modelleri tembel yüklenir;
    - ölçüm sahnesi `tests/_karakter/` altına; GPU deri maliyeti başsızda "ölçülemedi" diye yazılır.
15. **Kapsam ve süre:** A ve B öncelikli. C'deki 51 eşya kalibrasyonu eksiksiz yapılır; süre 3–4 güne uzayabilir, bu kabul. Yarıda kalan kalibrasyon rapora "kalan" listesiyle.
16. **Pilot ve araçlar tabanda:**
    - `tests/_model/parmak_pilot.*`, `parmak_tani.*`, `esya_kare.*`;
    - `tools/model/glb.py`, `parmak_nakil.py`, `profil2.py` (yollar düzeltilmiş, numpy ister);
    - kanıt kareleri `docs/_ajan/gorev/G27_kanit/`.
    Pilotun sağ ele sabit yerleri ve kendi ölçeği GDeri'ye taşınırken DÜZELTME 4–6'ya göre genelleştirilir. Faz A'nın ilk işi sol el ve en az 5 farklı gövdede (zırhlı, etekli, çocuk, kadın, işçi) eksen doğrulamasıdır.

## PAKET NOTU (1 Aralık 07:10; `wip/gkadro-paket` 78f99aa5, en son söz)
- 86 kadro modeli (yeniçeri dahil) parmaklı. Kemik sayısı 83: eski 41 + 40 parmak (`L_|R_` + `Thumb|Index|Middle|Ring|Pinky` + `1..4`; 4 ağırlıksız uç) + 2 ağırlıksız **avuç ortası** kemiği `L_Avuc`/`R_Avuc` (v3 bileği ile orta parmak kökünün ortası, v3 bilek yönelimi; ebeveyn `L_Hand`/`R_Hand`).
- **Avuç kemiğini kullan.** Bazı modellerde (ör. Fatih: geniş yenli kaftan) v1 `R_Hand` bileği yenin içinde, gerçek elin gerisinde kalıyor. Kavrama, IK hedefi ve denetim avuç ortasını `R_Avuc`'tan alır, v1 bileğinden değil. Parmak yönü bilekten değil parmak zincirinden (`Middle1 → Middle4`) hesaplanır (`tests/_model/parmak_pilot.gd` ve `parmak_denetim.gd` düzeltildi).
- **Katalogdaki `parmak` alanı** (`kadro_katalog.json`): `{"nakil", "sag_kose", "sol_kose", "sag", "sol"}`. `sag`/`sol` false olan elde parmak pozu UYGULANMAZ; el bugünkü gibi kalır. Şu an yalnız **Halil**, iki el: kürk yen kapakları yüzünden otomatik iskelet parmakları bileğin gerisine koyuyor; üç deneme ve yeni model aynı sonucu verdi.
- **Fatih:** modelin parmakları ikişer kaynaşık, el ayrıntısı düşük; kavrama kısmen görünür. Yakın planda kötüyse rapora "model iste" (Fatih el).
- **Denetim:** `tests/_model/parmak_denetim.tscn`, iki el yumruk, üç açı; 86/86 PASS. Taban karşılaştırması için kareler `docs/_kanit_aa27/` altına alınabilir.
- **Eşya kataloğu** `assets/models/g/esya/esya_katalog.json`: 47 eşya + `silah_kilic` (15. yy kilij, balçaklı) + `silah_kilic_kin` (kın). Modeller `assets/models/g/silah/`. Her kayıtta `kalibrasyon: null`; doldurmak senin işin.
- **Dokular:** `assets/models/g` dokuları yayında kayıplı WebP 0,9 olarak içe aktarılır (iş akışı adımı; 0.99.134'te paket 2 GB sınırını aşıyordu). Yeni eklenen modelin `.import`'u kayıpsız gelse de yayında düzelir; yerelde de aynı ayarı kullan (`compress/mode=1`, `lossy_quality=0.9`, `detect_3d/compress_to=0`).

## EK NOT (1 Aralık 12:30; G28 ile sınır, en son söz)
- **Çanta eşyaları (`Items.build`) G28'in.** Anahtar açıkken `Items.build` Tripo modelini döndürecek ve köke `esya_tur` metası (katalog adı) yazacak. NPC elinde (`Rig.hold_item`: `chapter4/6/12/24o`, `handover.gd`, `interlude_edirne.gd`) sen yalnız kavrarsın: bu eşyaya ikinci bir model TAKMA; `esya_tur` metası varsa kalibrasyonu ondan bulursun. `Items.build` gövdesine yine dokunma.
- **`cannon_crew.gd` G28'in**; senin olan yalnız `_crew_tool` satırları (tayfanın aletleri `Items.attach_tool` yolundan).
- **Kayık küreği:** `esya_kurek` kayık küreği değil, bel küreğidir. Kayık küreği `esya_kayik_kuregi` adıyla pakete gelecek; `oar_grip.gd` (sende) onu kullanır. Gelmediyse kürek bugünkü gibi kalır.
- **Ayarlar anahtarı tabanda:** Ayarlar → "Yeni karakter modelleri (deneme)" (ayar `gderi`, varsayılan kapalı). `acik()` önce `GDERI` ortam değişkenine ve `--gderi=` argümanına, yoksa ayara bakar. Testlerde `GDERI=0|1` aynen geçerli.
- **Pakete yeni gelecekler** (tümü parmaklı ya da kalibrasyonsuz eşya): `tolga_fessiz`, `tolga_pijama`, `tolga_kaftan` ve 24 yeni eşya. Bunların NPC tarafı (ör. bir NPC'nin elindeki fotoğraf makinesi, `chapter17.gd:1335`) senin kavrama tablona girer.

**BU GÖREV ONAYLIDIR. Onay ya da soru beklemeden HEMEN başla, sonuna kadar kendi başına çalış, bitince rapor ver. Kimseye soru sorma; takılırsan bulduğunu rapora yaz ve en iyi kararla devam et. Dal oluşturmak, her adımda kaydetmek ve yalnız kendi dalına (`wip/yuz31`) göndermek önceden onaylıdır.**

# G31 (Opus): Karakter yüzleri — konuşurken ağız, yüz ifadeleri, göz kırpma

Depo: `TradersEntertainment/nothistorygame` (yerelde klonla). Taban: **`wip/b137` 18036cdd9** (0.99.137 adayı: yeni karakter modelleri HER ZAMAN açık, G28b model kollar, askerler %12 geniş). Kendi dalın: `wip/yuz31` (tabandan aç, yalnız buraya gönder). Godot 4.4.1'i kendin kur (başsız; `--import`, sonra `res://tests/parse_check.tscn`). Python + numpy + scipy kur (pip).

## Neden
Sahibi (2 Aralık): "konuşurlarken ağızları oynamıyor", "yüz ifadeleri de yok".
- Karakterler Tripo modeli: `assets/models/g/kadro/*.glb`, 141 model + kadro8'den 7 model daha gelecek. Her birinde 83 eklemli vücut iskeleti var (Mixamo adları: `Head`, `NeckTwist01/02`, parmaklar, `R_Avuc`/`L_Avuc`) ve gövde animasyonları var. YÜZ İSKELETİ YOK: çene, göz kapağı, kaş kemiği ya da biçim (morph) hedefi yok. Tripo'nun iskeleti yüz vermiyor; modeller yeniden üretilmeyecek, yüz kendi aracımızla eklenecek. Önceki örnek: G28b, kol modellerine parmak iskeletini numpy ile ekledi (`tools/kol/iskelet.py`, `olc.py`, `ortak.py`). Aynı yaklaşım.
- Eski bebekte ağız seslendirmeyle oynuyordu: `scripts/npc/lip_sync.gd` (`LipSync.level/mouth`: Voice veri yolundaki sesin anlık şiddeti), `person.gd:873` `mouth_open`, `talking` bayrağı, `chatting`. Yeni modelde bu değeri alacak bir ağız yok. GDeri modeli bebeğin yerine giyer: `scripts/npc/g_deri.gd` (kurulum, etek, en çarpanı ağı yeniden kurar, kemik sürme), eşleme `g_deri_esleme.gd`.

## Hedef
1. **Yüz iskeleti/biçimleri (araç, `tools/yuz/`):** her kadro modeline şunlar eklenir:
   - çene kemiği `Jaw` (Head'in çocuğu) ve alt yüz köşelerine ağırlık;
   - morph hedefleri (glTF morph target → Godot blend shape):
     - `agiz_ac` (çene açık; ses şiddeti), `agiz_o` (yuvarlak: o/u/ö/ü), `agiz_e` (yayvan: e/i/ı);
     - `gulumse` (dudak köşeleri yukarı-dışa, yanak), `uzgun` (köşeler aşağı);
     - `kas_kalk` (iki kaş yukarı: şaşkınlık/soru), `kas_cat` (kaşlar aşağı-içe: kızgın);
     - `goz_kirp` (göz kapakları kapanır);
     - kişi başına bir de `alay` (tek dudak köşesi; komedi oyunu).
   - Yüz bulma ölçümle yapılır: `Head` ağırlıklı köşeler, ön yön (Head kemiğinin ileri ekseni ve burnun çıkıntısı), dokudan gözler (ak/koyu), kaşlar (koyu bant), dudaklar (kırmızı-kahve bant) UV üstünde. Ağız çizgisi, göz çizgileri ve kaş bandı köşelere eşlenir.
   - Sakal, bıyık, miğfer yanağı ve peçeli yüzler: sakal çeneyle iner; miğferin yanak parçası oynamaz (Head katı). Yüz bulunamayan model rapora "yüz yok" diye yazılır (ör. robot, astronot kaskı).
   - Çıktı: aynı GLB'ye morph hedefleri ve Jaw (yeni dosya `assets/models/g/kadro/<ad>.glb` üzerine; doku aynı). Ölçüler `tools/yuz/olcu.json`'a.
2. **GDeri ağ yolu morph'u korur.** GDeri ağı yeniden kurarken (etek, `en_carpan` genişletme, ayna, pişirme) blend shape'ler kaybolmamalı: `surface_get_blend_shape_arrays` ile taşınır ve aynı köşe dönüşümü (en, etek) morph farklarına da uygulanır. Pişmiş kalabalık (`GDeriPisir`, `Crowd`) yüzsüz kalabilir (uzak).
3. **Konuşma (dudak senkronu):**
   - `talking` olan modelde `agiz_ac` = `LipSync.mouth` (sesin şiddeti; mevcut ölçü). Ek olarak replik metninden ünlü dizisi (Türkçe a/e/ı/i/o/ö/u/ü; İngilizce yaklaşık): satır süresine yayılır, `agiz_o`/`agiz_e` karışımı.
   - Ses yoksa (test, ses kapalı) metne göre ritmik.
   - Konuşmayan ama `chatting` olan figüran hafif oynar.
   - Kapanış: satır bitince ağız 0,15 sn'de kapanır.
4. **İfadeler:**
   - Göz kırpma: herkes, 2–6 sn'de bir, 0,12 sn; konuşurken biraz sık.
   - Replik başına duygu etiketi:
     - Önce kuralla: `!` → heyecan/kızgın (kişiye göre), `?` → kaş kalk, `...` → üzgün/düşünceli, gülme sözcükleri ("ha ha", "hah", "heh") → gülümse.
     - Sonra elle tablo: `i18n/` replik anahtarı → duygu, en çok konuşan 15 kişi için önemli sahneler (Tolga, Hikmet, Nihat, Fatih, Giustiniani, Hasan, Konstantin…). Tablo dosyası `scripts/npc/yuz_duygu.gd` (ya da json).
   - Animasyon jestleriyle uyum: `laugh_01` → gülümse, `angry_01` → kaş çat.
   - Dinlerken: konuşana bakan kişi hafif tepki (kaş kalkar, küçük gülümseme; her satırda değil).
4b. **Boyalı ifade (sahibi: "bu adam hep sırıtıyor, herkesin ortama göre surat ifadesi olmalı"):** bazı modellerin dokusunda ifade BOYALI (Giustiniani: geniş sırıtma, dişler dokuda). Morph boyalı dişi silmez.
   - Faz 0'da bütün modeller taranır: dudak arasında açık renkli diş bölgesi, dudak köşelerinin yüksekliği, kaşların konumu (doku + geometri).
   - Liste `docs/_kanit_yuz31/model_iste.md`: ad, neden (sırıtma / açık ağız / kızgın kaş …), yakın kare. Hemen gönder; ben nötr yüzle (ağız kapalı, rahat kaş) yeniden ürettirip `wip/gkadro-paket`'e koyarım, her fazın başında birleştir.
   - O gelene dek: boyalı sırıtan modelde `gulumse` ağırlığı 0, `uzgun`/`kas_cat` sınırlı (yüz bozulmasın).
4c. **Ortama göre ifade (asıl istek):** yalnız noktalama değil, sahne bağlamı da belirler.
   - Bölüm/sahne duygu tablosu (`scripts/npc/yuz_duygu.gd`): sahne kipi → varsayılan yüz. Örnekler: savaş/hücum → gergin ve kararlı (kaş hafif çatık, ağız sıkık); kayıp ve ölüm → üzgün; şaka/Büro → rahat, ara ara gülümseme; korku/kaçış → kaş kalk; zafer → gülümseme.
   - Kaynak: bölüm dosyalarının durum değişkenleri (dalga, alarm, kayıp) ve repliklerin duygusu. Satır etiketi sahne varsayılanının üstüne biner.
   - Figüranlar da sahneye uyar (savaşta gülen asker olmaz).
5. **Görünüş:** abartısız, gerçekçi ölçek (komedi ama yüz kauçuk olmasın). Dokunun yırtılması, dişin içinden kafatası görünmesi yok: ağız açılınca iç ağız koyu (ağız içi küçük bir koyu yüz ya da `agiz_ac`'ta dudak arası koyu dokuya düşmeli). Kare kanıtı şart.
6. **Başarım:** blend shape'ler yalnız ≤ 15 m ve ekranda görünen kişilerde güncellenir; ötekiler 0. Bölüm başına çizim/üçgen değişmez; işlemci süresi ölçülür (önce|sonra, 26 ve 13 gibi kalabalık bölümler).

## Dışında
- Gövde iskeleti ve animasyonlar, kavrama (`kavrama.gd`), el/kol modelleri (`hand_rig.gd`), eşyalar, mekânlar, evler: dokunma.
- Seslendirme dosyaları değişmez; yeni ses üretilmez. Replik metni ve denge değişmez.
- Hitler eski bebek kalır (bilerek).
- Tripo ya da başka model üretimi YASAK; gerekiyorsa "model iste" satırı.

## Kanıt (tam boy kareler, `docs/_kanit_yuz31/kare/`)
- Model başına ifade sayfası (otomatik): nötr, `agiz_ac`, `agiz_o`, `agiz_e`, `gulumse`, `uzgun`, `kas_kalk`, `kas_cat`, `goz_kirp`. Önden ve 3/4, yakın (yüz ekranın yarısı). Önce 20 önemli karakter, sonra hepsi (montaj sayfaları).
- Oyun içi: konuşan karakter yakın planda, 6 karelik dizi (ağız açılıp kapanıyor). Bölümler: 1 (Hikmet), 3 (Büro), 9 (Fatih/Çandarlı), 26 (Giustiniani), 31o.
- Göz kırpma ve ifade anı kareleri.
- `sahip_*`: sahibine 10 kare.

## Testler
- Parse PASS. GDERI=1 ile bölümler ×1: 0, 1, 3, 5, 9, 12, 13, 14, 17, 21, 24, 26, 31o, 44b.
- Tam paket `tests/run_tests.sh` dört parça (GDERI=1); fail 0, denetim 0.
- `GDERI=0` ile 5 bölüm: eski bebek bozulmadan.
- Yeni test: `tests/_yuz31/` ifade sayfası ve morph sayısı denetimi (`YUZAUDIT model=… morph=9 jaw=1`).

## Kurallar
- GÖRSEL İNDİRİM YASAK; TEK GÖRSEL DİL; yüz gerçekçi kalır.
- **Yasaklar:**
  - oturum, zamanlayıcı, bildirim ve ajan açma araçları; Tripo ya da başka model üretimi; ses üretimi; PR;
  - `pkill`/`killall` (yalnız `kill <pid>`);
  - `main`'e ya da başka dala gönderim; görev dışı dosya düzenleme;
  - izin istemi doğuran komutlar; `.git/` ya da `.gitignore` yazma; `git config`; `git clean`; `sudo` (apt-get dışında); `rm/mv/cp -r` hedefinde kabuk değişkeni; `bash -c` ve `until`/`while`-`sleep` döngüleri;
  - denetim susturma, ölçüt gevşetme.
- Uzun koşuları arka planda başlatıp turunu bitirme: sonucu alana dek aynı turda kal ya da her fazın sonunda durum.md'ye yaz ve gönder.

## Fazlar (her biri `docs/_kanit_yuz31/durum.md`'de `## Faz X: TAMAM`, kaydet ve gönder)
- 0: yüz bulma aracı 5 modelde (fatih, giustiniani, tolga, hikmet, asker_yeniceri); ifade sayfaları; yöntem kararı (morph mı, kemik mi, karışık mı).
- A: bütün modeller (araç) + GDeri morph taşıma + ağız (LipSync) + göz kırpma; oyun içi konuşma kareleri.
- B: duygu etiketleri (kural + tablo), dinleyici tepkileri, jest uyumu.
- C: tam doğrulama + rapor. Bitince durum.md'nin İLK satırı `# G31 durum: BİTTİ`.

## Rapor (`docs/_kanit_yuz31/rapor.md`)
Hedef tablosu; model → yüz bulundu mu, morph listesi; testler; başarım; hâlâ kötü olanlar; "model iste".

## Süre
1–1,5 gün.

## DÜZELTMELER (danışman incelemesi, kod okuması; yukarıdakilerle çelişirse bunlar geçerli)
1. **Taban:** `wip/b137` (bu yazının eklendiği kayıt). 0.99.137 değişiklikleri (EN_ASKER/BOY_ASKER, Yaratıcı Menüsü düğmesi, G28b kolları, G29 kodu, Osmanlı kalkanı) içinde.
2. **Morph kaybı:** `g_deri.gd:~933` `add_surface_from_arrays(..., arr, [], lods)` morph'ları düşürür; `en_carpan` ≥ 1,08 olduğundan bütün modeller bu yoldan geçer. Godot morph dizilerini FARK değil MUTLAK konum verir; `_en_uygula` doğrusal değil (p.y'ye bağlı). Morph kalırsa: öteleme `d` taban köşeden bir kez hesaplanır, aynı `d` her morph konumuna eklenir; yeni ağda `add_blend_shape` + `blend_shape_mode` kopyalanır; morph dizisi yalnız VERTEX/NORMAL/TANGENT.
3. **Disk önbelleği:** `_ag_yol` tuzu (~822-825) GLB içeriğini kapsamaz; `_ag_diskten` yalnız yüzey sayısına bakar. Anahtara GLB boyutu/md5 eklenir, yüklemede şekil/kemik sayısı karşılaştırılır; geliştirirken `GDERI_AG0=1`.
4. **Başarım (gl_compatibility):** blend shape'li her örnek ağırlık 0 olsa da iskelet değişince ek geçişten geçer (Faz 0'da ölç). Morph kullanılırsa iki ağ: herkes morph'suz ağda; morph'lu ağ yalnız ≤ 15 m + görünür + konuşan/ifadeli kişide `mi.mesh` değiştirilerek takılır. Ölçüm `tests/perf_run.sh` (xvfb, kare süresi) 13 ve 26'da.
5. **Kemik sürme:** zincirde olmayan kemik `_yazilan`'a girer ve katman 2'de dinlenmeye yazılır (~1248-1254, 1478); konuşan kişi hep katman 2'de. Yüz kemikleri `_parmak_kemigi` gibi `zk`'ya eklenir; yüzün KENDİ güncellemesi (kendi uzaklık kapısı) `_guncelle`'den önce; görünürlük/seyreltme ve "pivot kıpırdamadı" erken dönüşleri yüzü durdurmamalı.
6. **Kim konuşuyor:** `talking` zaten doğru kişide (`hud.gd` ~1703-1708, ~3009, ~3034, `find_speaker` ~2189, bölümlerde ~80 `x.talking = true`). Eksik olan replik anahtarı ve ses konumu: `hud.gd`'ye TEK küçük ek: okunabilir "şimdiki satır" (konuşan, anahtar, `_voice.get_playback_position()`, süre). Konuşan sahnede yokken en yakın kişi konuşur gibi yapar (~3034): onda yalnız ağız, duygu yok.
7. **İfade sistemi zaten var:** `Rig.mood_of` (`rig.gd` ~130-166: sahne notu, noktalama, `_STERN`), `MOODS` (~61-70), hud `rig.mood`'a yazar (~3011-3016, 3036-3040), göz kırpma `_blink_t`/`_eyes_shut` (~406-413). YENİ KURAL YAZILMAZ: `rig.mood` ve Rig'in göz durumu yüz kemiği/şekil ağırlığına eşlenir (ölü/uyuyan = göz kapalı). Elle tablo yalnız üstüne yazar. Hazır kaynak: `docs/voice/INLINE.json` 421 replikte duygu etiketi (`[shouting]`, `[dry]`, `[alarmed]`…): `docs/` dışa aktarılmaz, `yuz_duygu.gd`'ye PİŞİRİLİR. Hedef 4c'deki sahne varsayılanı `rig.mood`'u besleyecek biçimde (sahne notu kalıbıyla).
8. **Jest uyumu maddesi çıkar:** GDeri yalnız idle/walk/run/standing_relax/look_around oynatır; `laugh_01`/`angry_01` oyunda yok. Uyum `rig.mood` üzerinden.
9. **Portre kartı:** yüzün en yakın göründüğü yer. Kart ikizi GDeri giyiyor (`portrait_studio.gd` ~150-158), `talking` ikize yazılıyor (~173-176), park edilince `PROCESS_MODE_DISABLED` (~170). Hedef ve kanıta "portre kartında ağız/ifade/kırpma" eklenir; uzaklık kapısı ikizin SubViewport kamerasına göre (`g_deri.gd` ~375 gibi); park dönüşünde ağırlıklar sıfırlanır.
10. **Yüz bulma:** doku parça parça atlas (baş bölgesinde ~190–315 UV adası, 1024² gövde dokusu: göz ≈ 6–10 px); UV bandı yok. Yöntem: üçgen rengiyle önden ortografik çizim (`tools/kol/ortak.py` `ciz`, `yuz_renk`) + geometri (burun ucu = baş bandında en büyük +X, çene, profil çukurları) + oran ön bilgisi; sonra her modelin ön karesine BAKIP `olcu.json`'a elle nirengi düzeltmesi. Ön yön +X. Fark kaynaklı konum başına (`ortak.py` `kaynat`), yoksa dikiş açılır.
11. **Topoloji eki şart:** baş bölgesi 736–1505 üçgen, ağız kapalı tek deri, göz kapağı geometrisi büyük olasılıkla yok. Dudak çizgisinde köşe ikileme + koyu iç yama; kapak için dinlenmede çökük ten rengi yama. Ölçüt: model başına ≤ +60 üçgen, çizim aynı. Faz 0 bunu 5 modelde kareyle kanıtlamadan A'ya geçilmez.
12. **GLB yazımı:** `tools/kol/iskelet.py` GLB'yi sıfırdan yazar ve animasyonları düşürür: KULLANMA. Doğru kalıp `tools/model/parmak_nakil.py` (yerinde kemik ekleme). Kurallar:
    - Jaw (ve öteki yüz kemikleri) Head düğümünün çocuğu; IBM = bağ dünya matrisinin tersi; `skins.joints` sonuna; animasyon kanalı gerekmez.
    - Köşe başına 4 etki: baş köşelerinin 52–200'ü dolu: en küçüğü at, yeniden normalle.
    - Morph kullanılırsa: `targets` POSITION + NORMAL farkı, `mesh.extras.targetNames`, seyrek accessor.
    - Araç tekrar koşulabilir (eski yüz kemikleri/targets sökülür ya da temiz git kopyasından başlanır); kadro8'in 7 modeli de (paket dalından gelince).
    - 71 GLB'de `.import` yok (varsayılan); şekil/kemik sayısı Godot içinde denetlenir.
13. **Ölçütler:** `LipSync.level` autotest'te −1 (`lip_sync.gd:21`): sesli yol başsızda sınanmaz → bir sesli satır autotest kapalı, pencereli xvfb koşusunda (`tests/layout_run.sh` kalıbı). Sayısal: GDeri'nin kurduğu ağda yüz kemiği/şekil sayısı = kaynak; dikiş açılması 0; `agiz_ac` çene inişi boyun %1,5–3'ü; Head ağırlığı < 0,5 köşede fark 0 (sakal hariç); satır bitince 0,15 sn'de ağırlık < 0,02. Satır: `YUZAUDIT model=… yontem=… sekil=N jaw=1|yuz_yok`; test `run_tests.sh:220-231` kalıbıyla pakete. `run_tests.sh:218`'deki "GDeri varsayılan kapalı" notunu düzelt (artık her zaman açık).
14. **Önbellek tuzu:** `g_deri.gd` md5'i ağ ve kalabalık (`g_deri_pisir.gd` ~33-35) önbelleklerinin tuzunda; katalog `bayt` kalabalık tuzunda. Çalışma kodu yeni dosyada (`scripts/npc/g_deri_yuz.gd`); `g_deri.gd`'de yalnız kancalar (morph taşıma, kemik ayrımı, çağrı). `EN_*`/`BOY_*` sabitlerine dokunulmaz. Katalogda `bayt` güncellenmez; yüz bilgisi ayrı alanda.
15. **Dışında (ek):** `scripts/world/ist/` (G29b); `g_deri_pisir.gd`, `crowd.gd`; `person.gd`/`soldier.gd`/`hikmet.gd` `_mouth` kodu (GDERI=0 bebeği); `rig.gd` `MOODS`/`mood_of` (salt okuma); `hud.gd`'de 6. maddedeki ek dışında her şey; `i18n/strings.csv`, `docs/voice/INLINE.json` (salt okuma); `assets/models/g/kol/`, `tools/kol/`, `tools/model/parmak_nakil.py`; `.import` dosyalarını elle düzenleme. "Sahne eski" (ya hep ya hiç) sahnelerde yüz olmaması hata sayılmaz.

## KARARLARIM (en son söz bunlardır)
1. **Yöntem: kemik ağırlıklı.** Jaw + 2 dudak köşesi + 2 kaş + 2 göz kapağı (≈ 7 kemik). `agiz_ac/o/e`, `gulumse`, `uzgun`, `alay`, kaşlar bu kemiklerle (adlar yukarıdaki şekil adlarıyla aynı "poz" olarak tanımlanır). Morph yalnız kemikle çıkmayan şekil için ve yalnız DÜZELTME 4'teki iki ağ düzeniyle.
2. **Göz kırpma:** kapak yaması elle doğrulanan önemli karakterlerde (en az 20) ve portre kartında. Otomatik kapak yaması geometri denetiminden geçen ötekilerde de açılır; geçmeyende kırpma yok (kötü kırpma hiç olmamasından kötü).
3. **Kapsam ve süre: 2 gün.** Faz A'da 20 önemli karakter (Tolga, Hikmet, Nihat, Fatih, Giustiniani, Konstantin/imparator, Hasan, Halil, Zaganos, Notaras, Niko, Eudokia, Yakovos, Theodoros, Kadri, Tellal, Hüseyin, Grant, Karaca Bey, Çavuş) elle doğrulanmış tam set; kalanlar otomatik, düşük genlikli (en az Jaw + ağız + kaş). Tutmayan model "yüz yok" (eski hâliyle, raporda).
4. **GLB yerinde değişir;** fazlar arasında tekrar tekrar kaydetme: 5 pilot bir kez, sonra hepsi tek kayıt.

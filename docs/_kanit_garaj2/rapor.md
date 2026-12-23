# GARAJ2 raporu (ana oturuma)

## Senden istenenler / bilmen gerekenler
- **`mekan_model.gd` değişmedi, değişiklik de istemiyorum.** `garaj_model.gd` gölgelendiricisini `MM.KOD_IC` metninden türetiyor (`_yerine`). `KOD_IC`'de şu satırlar değişirse `push_error` basar: `vec3 L = (…is0…is1…is2…)`, `L = doy(L);`, `vec3 g = LIGHT_COLOR`, `(L + dolgu * o.r)`, `varying float kes;`.
- **`mirror.gd` değişti (geriye uyumlu).** Yeni `oran` (varsayılan 0,5 = eski davranış), `dik` ve `eskit()` (kırık köşe, kenarda dökülmüş sır, pahlı kenar). `dik` açıkken yansıma kamerası cama dik bakar ve yakın düzlemi camın kendisidir: kepenk açıkken komşu bina aynayı simsiyah kapatıyordu, artık sokak görünüyor; kapı karesinde çizim 348 → 298. Yalnız garaj `eskit()` çağırıyor; başka aynalar aynı.
- **tr() anahtarı yok:** "YÜKSEK GERİLİM / TEHLİKE — DOKUNMA" levhası. Türkçe ve İngilizce dokusu hazır (`levha_renk`, `levha_en_renk`; dil `en` ise İngilizcesi yüklenir). Koli, kavanoz, dergi, not, "HEDEF YIL", GÜÇ/FAZ/DEVİR yazıları yalnız Türkçe: eşyanın kendi yazısı sayıldı.
- **Yazı tipleri OFL** (Oswald, Caveat, Patrick Hand, Courier Prime); yalnız dokuya basıldı, oyuna yazı tipi dosyası eklenmedi.

## Kişi ışığı (garajda)
`kisi_isik.gd` değişmedi. Ayarlar `garaj_model.gd` içinde:
| Lamba | Yer | Renk | Güç |
|---|---|---|---|
| floresan (oyunun) | oyunun yeri | `cfdde6` × 0,72 | oyunun gücü (titremesi aynı) |
| tezgâh spotu (oyunun) | −3,20 · 1,97 · −0,36 | aynı | aynı |
| TezgahKisi | −2,6 · 1,7 · 0 | `ffa850` | 2,6 (parıltı 0,35) |
| MakineKisi | 0,75 · 1,85 · −0,75 | `4fe6cc` | 5,0 × makinenin gücü (parıltı 0,25) |

Bunlar pişmiş ağlara değmez (katman 15/14). Kişinin yerdeki gölgesi garajda YOK: `wip/isik36`'nın `temas_golge.gd` / `temas_esya.gd` dosyalarından gelecek (birleştirmede `isik.gd` bağlar). Kanıt kareleri bu iki dosya yalnız küçük deneme projesine konarak çekildi.

## Bilerek değiştirilenler
- Tezgâh lambası (−3,20 · 2,06 · −0,36)'ya kaydı: abajur ve ampul oyuncu karesinde bütün görünür.
- Rafta/tezgâhta duran dört oyun eşyasının **yalnız görünüşü** garajda küçültüldü (zeka küpü 0,62; koli bandı 0,66; termos 0,80; kolonya 0,85). Etkileşim kutuları ve yerleri aynı; eldeki hâlleri değişmedi.
- Makinenin çekirdeği (`_core`) aynı düğüm; malzemesi düz beyaz yerine kaynayan nane ışığı.
- Kepenk önünde yerde tebeşir çizimi: makinenin taslağı ve 1453 – 1977 – 2026 çizgisi (yalnız rakam, çeviri gerekmez). Hikâye açısından sakıncası varsa `malz2.py: zemin2()` içindeki "tebeşir" satırları silinip `zemin` yeniden pişirilir.

## Değiştirilemeyenler
- Hikmet'in durduğu yer ve konuşma kamerası sabit; oyuncu karesinde makinenin sol yarısını örtüyor.
- Hikmet'in gözlerinin gözlük ardında koyu kalması ve kollarının duruşu kadro modelinin işi (bu görevin dışında).

## Kepenk açık hâl (yalnız Bölüm 1, `outside = true`)
- Sokağın ışığı eşikten girer (gölgelendiricide açıklığın katı açısı + sokak lambasının kepenk çıtasıyla kesilen şeridi, kolilerin gölgesi); eşiğin içi ıslaktır ve karşı yakayı yansıtır.
- Lambanın yeri ve yansıma görüntüsü sokağın kendi dosyalarından okunur: önce 2. sürüm (`sokak/sokak2.json`, `sokak/yn_cephe.webp`), yoksa ilk sürüm (`yerlesim.json`, `yansi_karsi.exr`). İkisi de yoksa uyarı yazar, ışık girmez.
- SOKAK 2'nin `cephe` modeli garajın içine taşıyordu; ana oturumun notuna göre SOKAK 2 bunu kendi modelinde giderdi (644bc1c6d). Buradaki kareler taşmanın yalnız deneme projesinde kırpıldığı kopyayla çekildi; birleştirmede kırpma satırı yok.

## Doku sıklığı (GARAJ2_ek1, madde 6)
`siklik.py`: altı kameranın gördüğü yüzlerde sıklık × uzaklık = "1 m'den px/m" (hedef 600, panel 1200), ekran alanıyla ağırlıklı.
Eski `SIKLIK` günlük satırı dörtgenlerin yalnız ilk üçgenini sayıyordu, yaklaşık √2 kat düşük gösteriyordu; düzeltildi.
Ölçüm (en seyrek %10 / ortanca): `sag`: raf eşyası 1169/1400, makine 825/1160, panel 1385/2401 · `panel`: panel 1269/2153, raf eşyası 1212/1426, makine 789/1002. Tavan 537/552 (hedefin biraz altında, düz yüzey).

## Tur 3'te eklenenler (`garaj_model.gd`)
- **Dış hat:** ibre yeni ağ (kontursuz), duran eşyanın `next_pass`'i yalnız garajdaki kopyada kalkar; `Props._materials` ortaklığına dokunulmaz.
- **Kenar dişi:** pişmiş yüzeylerin ekran parlaklığı 0,82'den sonra 1,12'ye yumuşak doyar (`KOD_IC`'in garajdaki türevinde; `mekan_model.gd` değişmedi). Tüp, oluk, ampul ve krom kenarı artık yumuşuyor.
- **Halkaların gölgesi:** çekirdekten bakınca her halka bir büyük çemberdir; gölgelendirici makinenin ışığını o doğrultularda azaltır (zemin, duvar, tavan, ön duvar). Ek lamba ve gölge haritası yok.
- **Duran eşya:** rafta ve tezgâhta duran eşya oyunun lambaları yerine odanın ışığıyla çizilir (tezgâh/raf lambasının sıcağı, floresan, makine; dibi koyulaşır). Elde tutulan eşya ayrı düğümdür, değişmez.

## Tur 4'te eklenenler (`garaj_model.gd`)
- **Dış hat taraması:** görünen ağlarda `next_pass` sayısı **0** (`garaj_kare2.gd` her çekimde `DISHAT` satırını yazar). Son kalan floresan tüpüydü: `garage.gd` titreme sırasında konturlu ortak malzemeyi her seferinde yeniden koyuyor, garaj kopyası kontursuz eşiyle değiştiriyor.
- **İç halka görünüşte 40° yatık** (`YATIK`). Düğümü ve dönüşü aynı; yalnız görünen ağ yatırıldı. Kod bu halkayı z çevresinde döndürüyor, ekseni hep yandan bakıyordu: önden yalnız kenarı, düz bir çubuk görünüyordu.
- **Küre:** hale kürenin tam ortasından geçtiği için arkadaki yarıyı ayrıca boyuyor, küre çift görünüyordu; hale arkaya alındı.
- **Kareler:** `garaj_kare2.gd` halkaları her çekimde aynı açıda tutar, turlar karşılaştırılabilir. Açılar oyunda geçilen açılardır; oyunda halkalar dönmeyi sürdürür.
- **Zeminde kilim ve iş bezi:** 7 mm (bez en çok 4 cm), çarpışmaları yok, yürüme alanı değişmedi.

## Tur 4'ün devamında eklenenler (`garaj_model.gd`, 23 Aralık sabah)
- **Ton ayarı (`_ortam`)**: garajın kendi ortamı `kendi_tonu` işareti alır (yatak odasındaki kalıbın aynısı), ton eşleme AgX olur; pozlama, kontrast ve doygunluk dosyanın başındaki `POZ`, `KONTRAST`, `DOYGUN`. Neden: ışık Blender'da AgX ile kuruldu, oyunun Filmic + ortak renk düzeltmesi gölgeyi açıp sıcakla turkuazı birbirine karıştırıyordu. **Bölüm 1'de sokak da aynı ortamdan görünür:** birleştirmede `sokak`, `ac_a`, `ac_b` karelerine bir kez bakılmalı.
- **Dönen halkalar ve kol (`KOD_METAL`)**: standart malzeme yerine odanın yansıması + tüp, tezgâh, raf ve çekirdek lambaları.
- **Lambaların parıltısı**: pişmiş yüzeylerde pirinç, cila ve boya artık lambaları göze göre yansıtır; gücü ve gölgesi pişmiş ışıktan gelir (ek lamba yok).

## Tur 4'ün üçüncü bölümünde eklenenler (23 Aralık, öğleden önce)
- **SOKAK'a not — kapı üstü saçağı ters yatmış.** `S_cephe` ağının dört üçgeni (x −1,275…1,275 · y 3,12…3,27 · z 1,87…3,05) dışarı değil garajın içine uzanıyor, tavanda kırmızı üçgen olarak görünüyordu. Sokağın 273bd5c8 paketinde de var. Garaj kodu (`_cephe_bak`) odanın hacmine giren `S_cephe` pikselini çizmiyor; sokak düzelttiğinde bu kesim zararsız biçimde boşa çalışır. Asıl düzeltme sokağın modelinde olmalı.
- **Delikli kepenk:** kapalı kepengin beşinci diliminde üç sıra delik; sokak lambası bunlardan içeri süzülür (`_huzme`: üç toplamalı perde, `yarik_iz`: yerdeki izler). Yalnız `outside = false`.
- **Söve sacı:** kepenk açıkken ray ile sokağın cephesi arasında kalan ışıksız siyah şerit çelik sacla kaplandı.
- **`mirror.gd`:** kırık köşede yansıma kayması 0,020 → 0,005, çatlak çizgisi piksel boyuna göre.
- **Ayak altı lekesi** (`wip/isik36`, `temas_golge.gd`): garajdayken kişinin taban lekesi 0,72 ile çarpılır (`TEMAS`), eşyanınki ve yönlü gövde gölgesi olduğu gibi kalır. Yalnız "Temas" düğümünün malzemesi geçici değişir, garajdan çıkınca geri alınır.
- **Tezgâhtaki eşyanın gölgesi:** asma lambanın ters yönüne uzanan yumuşak dörtgen (`_golge`), eşyanın çocuğu; eşya alınınca gider.
- **Priz kıvılcımı** (`_strip_sparks`) bilye yerine uçuş yönünde uzayan, sönen sıcak iz; sayısı ve zamanı değişmedi.
- **Çekim yöntemi:** resmî kareler `--fixed-fps 60` ve 880 karelik çizimsiz ısınmayla çekiliyor (`kucuk/kare2.sh`). Yazılımsal GL'de tek kare saniyeler sürdüğü için kişinin duruş geçişi yarıda yakalanıyor, ayaklar çapraz görünüyordu. Oyundaki duruş bu değildir: 15 sn'lik ölçümde ayak arası 20–38 cm, hiç çaprazlanmıyor.
- **Doku atlası:** boru ve torna parçaları kendi şeridiyle açılır (`kit.py: kuv`), görünmeyen büyük yüzler atılır, boş yer en yakın renkle doldurulur. Sıklık (ortanca px/m): makine 354 → 534, sol eşya 353 → 424, sağ eşya 328 → 415, ön duvar 462 → 522.

## Tur 5'te eklenenler (23 Aralık, öğle)
- **Kişi ışığı:** `TezgahKisi` ve `MakineKisi`'nin rengi yumuşatıldı (turuncu ve yeşil lekeler bunlardandı), makinenin payı 5,0 → 3,2; oyuncunun yanından göz hizasında zayıf bir dolgu eklendi (`DolguKisi`). Üçünün de gölge haritası yok, yakadaki kırık gölge bu yüzden 0. Kişi modeli ve yüz dokusu değişmedi.
- **Ayak altı lekesi:** `TEMAS` 0,72 → 0,45; eşyanınki 0,72, yönlü gövde gölgesi 0,55 ile çarpılır (yalnız garajdayken). Tur 4 karelerinde bu ayar hiç uygulanmıyordu: kod "Temas" düğümünü altı denemeden sonra aramayı bırakıyor, çekim sahnesi ise düğümü ısınmadan sonra ekliyordu. Artık aramayı sürdürür.
- **Başıboş beyaz pikseller:** göz, yüzey ve lamba aynı doğruya düşünce `pow`'un tabanı eksiye geçiyordu; iki yerde taban 0–1'e kıstırıldı.
- **Zekâ küpü:** çıkartmaları ters sarımlı, arka yüz elenince küp simsiyah çiziliyordu; duran eşyanın gölgelendiricisi iki yüzü de çizer. Koli bandının ucu duvara döndü, çakmak küçüldü (yalnız görünüş).
- **Delikli kepenk:** deliğin içi boşluk sayılır, ışığı sokak lambasına yakınlığa ve deliğe göre değişir, altıda biri tıkalıdır; yerdeki iz ve havadaki demet aynı delikleri izler (`delik_pay`).
- **Eşik ışığı:** sokak lambasının yanı sıcak, öteki uç serin ve loş.
- **Halkalar:** pah gerçek geometri, normal dokusu kapalı (`kabart_guc` 0); üstte elektrotla, altta göbekle halka arasında titreyen ark (`_ark`).
- **Çekim:** `oyuncu` ve `hikmet` karelerinde Hikmet oyundaki bir konuşma anında durur (bölüm 3, `D3_H_17`: oyuncuya bakar, planlı el hareketi). `JEST=0` eski bekleme duruşunu çeker. Yeri ve kamera aynı.
- **Blender:** vantilatör kanadı krem boya, raf dikmesinde seyrek aşınma, okunur koli yazıları, panelde iri yazılar ve bombeli lambalar, kepenk yarığında fırça fitil, kutuda üretici levhası, sağ sövede emaye uyarı, yerde tebeşir kutusu ve yarım kalmış iş (tornavida, somun, vida), raf duvarına serin ve sıcak iki zayıf dolgu lambası (`isik.py`, listenin sonunda).

## Tur 6'da eklenenler (23 Aralık, öğleden sonra)
- **Işığın düzeni değişti** (`GOZ_ODALAR_6.md`): ana ışık çekirdeğin camgöbeği, ikincisi tezgâh lambasının sıcak havuzu, üçüncüsü kapı lambası. Floresanın pişmiş payı `FL` 0,30; az ışıklı yer `DERIN` 0,70 payla ayrıca koyulur (havuzun içi değişmez); tavana makineden gelen turkuaz 0,30. Lambaların gücü `isik.py`'de. Titreme, sönme ve makinenin ısınması aynı katmanlardan sürer.
- **Çekirdek:** hale iki kat geniş, küre biraz daha parlak, halkaların metalinde payı 4,6 → 7,0.
- **Kesik parlak ve siyah kenarlar:** ışıyan parçalar ayrı yüzeyde (köşe rengi 0; `ayri`), gömülü siyah pikseller ve 6 mm'den ince yüzler pakette düzeltilir (`ince.py`), ince yerde parıltı kısılır (`ince`).
- **Makine:** baklavalı sacın kabartması ve ışık oluğunun kesiti gölgelendiricide (`sac`); doku 4 pikselde bulanıyordu. Turkuaz ışık altında pirincin yansıması nötre çekildi (asit yeşili parlıyordu).
- **Kişi ışığı:** üç yön ayrı: `TezgahKisi` yandan ve yukarıdan sıcak, `MakineKisi` arkadan turkuaz kenar, `DolguKisi` önden zayıf dolgu. Floresanın kişiye düşen payı 0,72 → 0,33. Duruş ve ellere dokunulmadı (ortak ağaçta çözülüyor).
- **Ayak altı lekesi:** `TEMAS` 0,55, yönlü gövde gölgesi 0,85.
- **Kapı:** havadaki huzme 0,15 → 0,028; eşikteki sokak ışığı yarıya indi ve kenarı yumuşadı; zemindeki su birikintisi ayna yerine nemli leke.
- **`mirror.gd`:** çatlak artık camın içindeki koyu, ince çizgi.
- **Eşya:** selfie çubuğu rafın boyunca kısa yatar (yalnız görünüş; etkileşim kutusu aynı).
- **Çekim:** kareler `kucuk/tur6.sh` ile kişisiz çekilir; kişili ikisi `kisili/` altında yalnız denetim içindir.

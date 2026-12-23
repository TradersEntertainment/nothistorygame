# QA dersleri: bölüm bölüm denetimde bulunan hata türleri ve kontrol listesi

Her bölüm denetiminde ve her düzeltmede bu listeyi baştan uygula. Yeni bir hata türü bulunca buraya ekle
(ne oldu, nasıl anlaşıldı, nasıl önlenir). Bölüm 1 ve 2 denetimlerinden (v0.99.35-36) çıkarıldı.

## 1. Kamera ve kadraj
- **Oyuncuyu bir noktaya taşırken zemini gerçek, görünen çarpışma yüzeyinden ölç.** Seviyenin çizim işlevi (ör.
  `Slipway.surface_h`) tek haritada (World1453) dünyanın arazisiyle uyuşmaz: Bölüm 2'de oyuncu kıyı yerine su altındaki
  kuma iniyordu; kamera su yüzünün altında kalınca gök "gece" gibi lacivert görünüyordu. Görünmeyen çarpışma kutularını
  atla (`hud._is_visible_occluder`, `hud._is_person_part` → `chapter2._ground_y`).
- **Kameranın baktığı yönde ne var, kareye bakarak doğrula.** Bölüm 2 zincir sahnesinde oyuncu kütük hattının tam
  ekseni üzerine kondu: kamera kütüklerin oluşturduğu tüpün içinden karanlığa bakıyordu. Uzun bir nesneye (zincir,
  duvar, gemi) yanından ve çapraz bakılır.
- **Seçilen yerin üstü ve önü boş mu**: fizik ışını yalnız çarpışması olan nesneleri görür; tezgâh damı, sundurma gibi
  çarpışmasız modeller için görünen nesnelerin sınır kutusuna da bak (`chapter2._spot_clear`).
- **Yamaçta yan yana duranlar**: dik arazide yan yana konan iki karakter arasında metrelerce yükseklik farkı olur;
  yükseklik çizgisi boyunca diz, düzlüğü (en çok ~0,6 m fark) kontrol et.
- **Konuşan kadrajda olmalı.** Replik söyleyen karakter sahnede yoksa (Bölüm 2.2: Hasan ile Hüseyin hiç yaratılmamıştı)
  ya da kameranın arkasında kalıyorsa düzelt. Önceki turlarda "TUTMAMIŞ" diye dönen bulguların çoğu bu türdendi.
- **Replik ekrandakiyle çelişmesin**: "Arkamda bir gemi var" derken gemi önde; "kimse görmedi" derken askerler
  Tolga'ya bakıyor (HUD konuşanı oyuncuya çevirir: birbirlerine bakacaklarsa `look_target` ver).

## 2. Animasyon: her hareketin bir hareketi olsun
- Kullanıcı notu (Bölüm 2): "Zincire tutunma animasyonu yok; elimiz hep dimdik duran çubuk gibi." Birinci şahıs elin
  kendi hareketi olmalı: nefes, yürüme/koşma salınımı, bakışla gecikme, zıplama/düşme, suda kulaç, uzanıp tutunma.
- Senaryoda bir eylem anlatılıyorsa (tutunur, tırmanır, düşer, uzatır, verir, alır) ekranda o hareket görünmeli.
  Kontrol: replik ya da sahne notunda fiil var mı → `player` tarafında karşılığı (`reach_grab`, `flail`, `show_prop`,
  `hand_gesture`) çağrılıyor mu.
- Karartmayla geçilen hareketler (kıyıya çıkış) için en azından karartma olmalı; göz önünde ışınlanma olmaz.
- Oyuncuyu yürütmek gerekirse tween'le kaydırma: `move_mode = "script"` + `script_velocity` (adım sesi, kafa ve el
  salınımı gelir; Bölüm 4 `_walk_to`).
- Denge (zincir, ip): `player.balance_arms(eğim)`, bitince `balance_arms(INF)`; düşüşte `flail` + çığlık + su sesi.
- Eşya göstermek (`show_prop`, `show_badge`): sol el eşyayı tutar; kart, kitap, çay havada asılı durmaz (v0.99.37).
- Karakterler arası eşya: verilen şey alanın elinde görünür (`rig.hold_item`, okurken `read = true`); taşınan şey
  taşıyanın elinde yürür (Hikmet'in çay tepsisi), havada süzülmez.
- Yürüyen karakter gideceği yöne döner (`face_toward`); sabit açıyla geri geri yürümez. Bölümlerde ortak yardımcı
  (Bölüm 3: `_walk_hikmet`).
- Sahne notundaki fiil (eğilir, süpürür, bırakır, telsize atılır) bir `emote` ya da hareketle karşılanır.
- Birinci şahıs kol: kolluk omuzdan ele doğru yönelmeli (`Player.FREE_SHOULDER`); sabit açılı kol uzanınca kolluğun ağzı
  kameraya döner. Ekranın kenarına yakın çizilen el geniş açıda devleşir: uzanma noktası ortaya yakın sıkıştırılır.
- Hazır araçlar: `player.reach_grab(nokta)` / `release_grab()` (sol el uzanır, tutunur), `player.flail(sn)` (kollar
  savrulur), suda sol el kendiliğinden kulaç atar; sağ el nefes alır, yürürken/koşarken salınır, bakışla gecikir.
- Eşya alışverişi iki yönlü (Bölüm 6): Tolga'nın verdiği eşya karşıdakinin eline uçar ve repliği boyunca orada durur
  (`_hand_to`, `_pass_to`: Person `receive_item`, Soldier `rig.hold_item`); karşıdakinin verdiği şey önce onun elinde
  görünür, Tolga'ya gelir, sonra Tolga'nın elindedir (`_take_from`: kaftan, önlük, mektup). Yalnız gösterilen eşya
  Tolga'nın elinde kalır (`show_prop`). Konuşma menüsünden ve sağ tıktan giden iki yol da aynı yardımcıdan geçmeli:
  biri jestli, öteki jestsiz kalıyordu.
- Repliğin söylediği nesne elde olmalı: "tepsiyi al" diyorsa tepsi otağ yolunda Tolga'nın elinde (`hold_model`),
  "izin elimde" diyorsa izin görünür, "kitabı bıraktım" derken kitap hâlâ elde olmamalı (`drop_prop`).
- Toplanan şey bir anda kaybolmaz: yüzük alınır (uzan, tut, elde göster), keçi yakalanıp sahibine götürülür.
- Yeni jestler: `hand_gesture("write")` (yazar), `hand_gesture("throw")` (atar; leblebi yere saçılır); Sinerji `peck()`.
- Bölüm 7: karakter emote "cross_self" (haç çıkarır), birinci şahıs "(Eğiliyor)" = `duck`; form `show_prop("form")` ve
  `receive_item(.., read=true)` ile doldurulur. "(Hologram) ..." notları konuşanın (Nihat) değil hologramın işi:
  hud bunları birinci şahıs jestine çevirmez; hologram izin işini yapar (karıştırır, okur, sarar, mühürler).
- Birinci şahıs el bölüm başında açılmalı (`player.show_remote(true)`; eli boşsa `set_holding_remote(false)`):
  Bölüm 8'de hiç açılmamıştı, bütün jestler ve gösterilen eşyalar elsiz/havada kalıyordu.
- Rafından alınan eşya: el uzanır, eşya bir an elde görünür, sonra sepete iner (Bölüm 8 `_take_in_hand`).
- Konuşanla oyuncu arasına başka bir NPC girdiyse onu yana çektir (`_clear_line`), ama hedef noktanın boş olduğunu
  denetle (rafın içine itiyordu).
- Elinde eşya tutan karakterin "read" jesti kâğıt üretmez (küpü çeviren Hüseyin'in elinde kâğıt beliriyordu).
- İz/kanıt nesnesi okunan metinle aynı olmalı (metin "kartvizit", yerde kabuk duruyordu).
- Bölüm 9: "Bu mektup" diyen karakter mektubu elinde tutar; kabulde uzatır, Tolga alır; "geri ver" denince Tolga
  geri verir. Bir eşyanın kimde olduğu bayrakla tutulur ve sonraki replik ona göre seçilir ("Mektup hâlâ bende").
- Bir denemede (menü, açı hesabı, toprağa kulak, selam) Tolga'nın da bir hareketi olsun: telefon elde, çömelme,
  eğilme; kabulde verilen eşya (önlük) elden geçer, imza atılınca yazma jesti.
- Bir hayvanın "kovalıyor/peşimden geliyor" denmesi davranışla tutmalı: keçi yalnız kaçıyordu (`Goat.follow`
  eklendi); kovalanan karakter de yerinde durmasın, ara ara kaçsın.
- Uzun nesne (termos, kolonya) birinci şahısta küçük ve sağ altta gösterilir: ekranın ortasını boydan kapatıyordu.
- Eşya alışverişi için ortak yardımcı: `Handover.take_from` / `pass_to` / `release` (scripts/level/handover.gd; modeller
  letter/kaftan/form/item_model). Yeni bölümde kopyalama yapma, bunu kullan (Bölüm 10'un yedi dalında eşyalar elden
  geçmiyordu: mektup, kaftan, powerbank, leblebi, form, kalem, tepsi, tabak, kepçe).
- Telsiz-Kumanda Bölüm 1'den sonra cepte (kullanıcı: "bölüm bitmiş hâlâ elinde kumanda var, saçma"). El boş görünür;
  telsiz notlu replikte (`radio_listen`), kırmızı düğmede ya da oyuncu seçince çıkar. Bir şeyi sürekli elde tutmak
  doğal değil: elde yalnız o an kullanılan eşya dursun.
- Sahne yönergesinden ibaret replik ("(Formu alır, okur. Üç dakika.)") bir karakterin balonunda mırıltıyla okunur:
  ya gerçek replik yap (Tolga'nın fısıltısı) ya da animasyona çevir.

## 3. Zamanlama ve ses
- **Bark sırası HUD'da (v0.99.37):** `hud.bark` çalan bir ayak üstü sözün sesini bekler (en çok 3,5 sn), `hud.say` da
  başlamadan bekler (en çok 3 sn); hemen söylenmesi gereken (çığlık, darbe) `bark(..., true)`. `cut_voice` bekleyen
  bayat sözleri düşürür. Bölüm 3 ses denetimi kesilmelerin çoğunun tek kökten geldiğini gösterdi.
- **Bark'lar birbirini keser.** Aynı karede iki `hud.bark` → ilki duyulmaz. Sonrakini öncekinin ses süresine bağla
  (`_voice_len`, `_delayed_bark`). Önemli satır (garanti uyarısı) sürerken tökezleme repliği atlanır.
- **Duraklatma**: `await get_tree().process_frame` döngüleri menü açıkken de döner; döngü başında
  `get_tree().paused` kontrolü yap. Bekleme süreleri `create_timer(s, false)` (duraklatmada durur).
- **İstem zamanlaması fiziğe uysun**: halat istemi geçerli sıçrama aralığından önce çıkıyordu (erken basan tökezliyor).
- Metin değişince: `docs/voice/INLINE.json` güncelle, değişen anahtarı seslendirme listesine ekle (ses eski metinle
  kalır; altyazı ile ses ayrışır).
- Kayıtlı ama hiç çalınmayan replik (ölü anahtar): ya kullan ya not et. Tersi de var: çalınan ama hiç
  seslendirilmemiş replik (Bölüm 3 Samimi yolunun dört satırı) mırıltıyla geçer; seslendirme listesine ekle.
- Samimi an: tasarım "sessizlik" diyorsa müzik ve ortam da susar (Bölüm 5: itirafta tek ney, sessizlikte hiçbir şey).
- Seslerin sonundaki uzun sessiz kuyruklar ölü hava yapar (ffmpeg silenceremove ile kırpılır).
- Eylemin sesi: mühür, kâğıt, kapı, asansör, çay. Altyazı "gıcırdar" diyorsa ses de gıcırdasın.
- Uyarı ve darbe sözleri (atış uyarısı, "Ay!") `bark(..., true)`: sıra beklerse olaydan sonra gelir (Bölüm 4 rıhtım).
- Dal başına ortam: aynı bölüm dosyası iki yere gidiyorsa (4a ordugâh / 4b deniz surları) sahne `set_meta("ambience")`
  ve `Audio.step_surface` dala göre verilmeli; yoksa denizde ordugâh gecesi, taşta çim adımı çalar.

## 3b. Hikâye bağları
- **Bir bölümün sonucu sonraki bölümlerde okunmalı.** Bölüm 5'in 5.1/5.2 sonuçları (bodrum, yedek kumanda) hiçbir
  yerde kullanılmıyordu; `tests/check_consequences.py` izin listesine eklenen bayraklar "sonra bağlanacak" demektir,
  her bölüm denetiminde bu listeye bak.
- Karakterin elinde ne var: Telsiz-Kumanda Tolga'dayken Hikmet'in elinde de aynısı duruyordu. Eşya kimdeyse yalnız
  onda görünür (`player.set_holding_remote`).
- Hitap: "evlât" yalnız Tolga'ya; Nihat'a "Nihat Bey".

## 3c. Dal mantığı (Bölüm 6)
- Bir sonucu iki ayrı yoldan veren tasarımda (6a.4: pazarın üç işi ya da Kadri'nin termos takası) sonraki bölümler
  sonuca değil olayın bayrağına bakmalı (`goat_caught`): "keçiyi bile sigortaladın" keçisiz yolda söylenmez.
- Aynı yardımcı iki dalda çağrılıyorsa (telsiz çağrısı 6a ve 6b) replik dalın yerini anmamalı ("otağa gidiyorum"
  surların içinde): dal başına anahtar.
- Sağ tık (eşya kullan) yolu konuşmadaki kapıları (izin, sıra) atlamamalı: `_on_item_used` aynı kapıları denetler.
- Bir koşula bağlı şaka (Sinerji "tavuk kokuyor") koşul yoksa nötr sürüme düşmeli.
- Tanık "buraya gelmedi" demeden önce Tolga'nın o kişiye bir şey gösterip göstermediğine bak (`GameState.showed`):
  yol açılıp tamamlanmamış olabilir (Bölüm 7: Kadri, Urban). Bölüm 4 sonucu da tanıklık sayılır (4a.3 bulaşık).
- İkinci konuşma repliği (…_AGAIN) ilk konuşmada ne olduğuna göre: form verilmeden "kâğıdın bende", çay içilmeden
  "çay bitti" denmez.
- Kartlar ve daktilo metni (`hud.card`, `hud.typewriter`) `line_variant`'tan geçmez: fes/varyant gereken metni
  `GameState.line_variant(KEY)` ile çöz (rapor kartı "Fes: kırmızımsı").
- Aynı yere atıf yapan iki sahne aynı mekânı kullanmalı (Bölüm 6 zindanı ile Bölüm 7 zindanı ayrı yerdeydi).
- Seçenek etiketindeki süre ("1 saat") oyunun düştüğü süreyle aynı olmalı (sohbetin kendi maliyeti de sayılır).
- Değişken bir değeri (saat, sayaç) anan sabit metin yazma: garaj kartı "07:10" diyordu, oyun saati başkaydı.
  Kartı/repliği değerden üret (Bölüm 8 UI_CH8_GARAGE %s, %d).
- Bir ipucu yalnız bu oyunda var olan şeyleri anmalı (Cemil kaldırılmış parçaları da tarif ediyordu): parça başına
  kısa anahtar, yalnız gerekenler söylenir.
- Önceki bölümde saklanan/kurtarılan bir nesneyi (5.1 bodrumdaki anten) sonraki bölüm yeniden istemeden önce
  metinde gerekçe olsun ("anten paslanmış").
- Aynı sonuca iki yoldan gelinirse (8.2: geç kalma ya da yakalanma) sonraki bölüm nedeni okur (ch8_reason).
- Bir eşyanın kaynağı birden fazlaysa (kaftan: tüccar ya da termos takası) kaynağı bayrağa yaz (`kaftan_src`);
  başka bir bayraktan tahmin etme (goat_caught).
- Açılış repliği bir yer söylüyorsa ("Mutfakta sabah", "çadırında uyandım") oyuncu orada başlar.
- Başka bir karaktere yönlendiren replik ("Paşa seni bekliyor") o karakter yokken söylenmez; gidilmiş, reddedilmiş
  ya da hiç gelmemiş durum için ayrı replik.
- Bir kez verilmesi gereken karar (Fatih'e mektup sözü, Merak +1) tekrar konuşmada yeniden sunulmaz; sonradan başka
  bir dal seçilirse söz düşer ve sayaç geri alınır. "Dur, bir düşüneyim" reddetmek değildir.
- Aynı kişiyle ikinci karşılaşma tanışmayı baştan oynamaz (kapı muhafızları: kısa AGAIN repliği).
- Rastgele seçilen bir şeyi (Ağa'nın üçüncü sorusu) anan replik sabit olmasın: deveci "deveyi soruyor" diyordu, soru
  otağ direği ya da kavuk da olabiliyordu. Otomatik test hep aynı seçeneği kullanıyorsa öteki seçenekleri elle oku.
- Aynı ödül iki yerde "ilk kez" diye anılıyorsa (iki "bilmiyorum") ikincisi için ayrı replik; sayaç bir kez artar.
- Bir yolda yazılan bayrak sonraki bölümün açılış cümlesini değiştirir: elçi töreninden gelen için "üç soruya da
  cevap verdin" denmez (ch10_envoy); "huzurdan çıktınız" yalnız huzurdan gelene (Siege.gate from).
- Tanışma (`meet`) yalnız gerçekten yüz yüze tanışılan yolda yazılır (10L geri çekilmede Grant "görmediğimiz Frenk").
- Not ile anahtar kelime eşleşmesi alt dizeye takılabilir: "küpeşte" içinde "küp" Rubik küpünü gösteriyordu.
- 8.4'te Hikmet 1453'te: telsiz konuşmaları kapanmaz, "_H1453" replikleri çalar (yazılmış ama ölüydü).

## 4. Arayüz
- Seçim kutusu açıkken HEDEF ve Tarih Defteri kartı saklanır (çok satırlı seçim yukarı çıkınca üst üste biniyordu);
  satırlar koyu ve opak (`_choice_style`), parlak gökyüzünde okunur.
- Tarih Defteri kartı sağda: solda konuşan karakteri örtüyordu.
- Yazı tiplerinde olmayan karakter (emoji, ✓ ★ ⏱ ▮ ◆) kutu çıkar; test makinesinde sistem yazı tipinden gelip
  oyuncunun makinesinde gelmeyebilir. Oyunla gelen yedekler: assets/fonts/ui_symbols.ttf (DejaVu) ve ui_emoji.ttf
  (Noto Color Emoji), GameState._font_fallbacks. Yeni bir sembol ya da emoji eklersen bu iki dosyayı yeniden
  alt kümele (fontTools subset; emoji içe aktarımında disable_embedded_bitmaps=false). Yüklenen Font'u bellekte tut:
  bırakılan kaynak yeniden yüklenince yedeksiz gelir (kalın yazıda emoji kutu çıkıyordu).
- Bir gösterge (`set_chase`) kovalamaca değilse müziği değiştirmemeli (Bölüm 7 tarayıcısı bütün bölüm kovalamaca
  müziği çaldırıyordu): `set_chase(.., chase, music=false)`.
- "Elde" satırı ve bildirimler karartmanın altında çizilir (siyah karede parlak kalıyordu); altyazı ise üstünde kalır.
- Tam ekran katman (Yönetmelik Duvarı) altyazıyı ve QTE yazısını örtmemeli; süreli QTE kalan süreyi gösterir.
- Bir sesli replik bark ile çalınıp ardından `say` gelirse bark sesi en çok 3 sn beklenir: uzun anlatım (hologram)
  `say` olmalı, yoksa kesilir.
- Telsiz notlu replikler ("(Telsiz)", "(Büro telsizi)") hud'da otomatik bip ve cızırtı çalar; elle eklemeye gerek yok.
- Sahne zemini `set_meta("steps", ...)` ile seçilir (Bizans dalında çimen adımı çalıyordu); açık alanda bölüm
  tablosundaki iç mekân ortamı (floresan) `set_meta("ambience")` ile ezilir.
- Biçimli replik (`tr(KEY) % arg`) seslendirilemez: yer adı repliğin içinde olacak şekilde ayrı anahtarlar yaz.
- Duraklatma menüsü açıkken kovalamaca sayaçları akmamalı (`get_tree().paused` kontrolü; `create_timer(s, false)`).
- Kolla oynanınca tuş yazıları: `GameState.tr_pad(KEY)` ve `KEY_PAD` çevirisi. Yeni bir istem eklerken ikisini de yaz.
- `tr()` dışında sabit metin olmasın ("Fes: ✓").
- Kartta da varyant: fes kapalıyken "fesli adam" yazmasın (`GameState.line_variant`).
- HUD öğeleri fesin altında okunmuyor: üst ortaya bir şey koyarken fes şeridini ve "Elde" satırını hesaba kat.
- Seçim satırları 520 px'te kalır ve uzun seçenek alt satıra iner (`autowrap_mode`): Bölüm 9 onay seçeneği sağdan
  taşıp kesiliyordu. Yine de seçenek metnini kısa tut.
- Tarih Defteri sayfası konuşma sürerken toplanmaz (kart konuşanın üstünde açılıyordu).
- E ile bakılan her nesnenin istemi olsun (keçi, top, mektup askeri sessizdi).
- "Kalan deneme" gibi sayaçlar replikten önce güncellenir.

## 5. Denetim süreci
- Oyuncu tarafındaki "anında yap" kapıları `GameState.autotest` değil `Player._instant()` (PACE'te jestler oynar);
  bölüm betiklerinde de animasyonu atlayan `if GameState.autotest` kapıları PACE'i hesaba katmalı.
- PACE çekiminde seçimler 1,2 sn ekranda kalıp testin seçimini yapar (önceden süresiz seçimde sonsuza dek bekliyordu).
- Otomatik test karelerinde jestler, el hareketleri ve bazı eşyalar görünmez (`hud._fast()`): animasyon denetimi için
  `PACE=1` ile çek (`PACE=1 rshot.sh AD --chapter=N --autotest`), replikler gerçek hızda akar.
- Öldürülen tween `finished` sinyali yaymaz: `kill()` edilebilecek bir tweeni `await tw.finished` ile beklemek oyunu
  dondurur (Bölüm 3 sabotajı). `while tw.is_valid() and tw.is_running()` ile bekle.
- Ajanların "bozuk kare", "karanlık" gibi iddialarını kareye kendin bakarak doğrula (Bölüm 2 dalış karesi sualtıydı,
  bozuk değildi). Kaynağını bulmadan düzeltme: karanlık gök iki ayrı nedenden (su altı kamera, kütük tüpü) çıktı.
- Düzeltmeden sonra aynı sahneyi yeniden çek ve kareye bak; testin geçmesi görüntünün doğru olduğu anlamına gelmez.
- Rastgeleliğe bağlı test botları kararsızdır: varsayılan yolda `seed()` ile sabitle (34o). Bilinen kararsızlar:
  34o `=bad` (kayma bazen olmuyor), 6 `byzclimb` ve 24 RearLife "float" (yük altında). Yük altında düşen testi tek başına
  ve değişiklik olmadan (`git stash`) da çalıştırıp karşılaştır.
- CI'da görülen VISAUDIT personhidden: konuşmadan önce oyuncuyu konuşana çevir (29o Baltaoğlu).
- Arka planda bekleme döngüsünde `pgrep -f "[r]shot.sh"` kendi komut satırını da yakalar (kilitlenir): beklenen
  işi PID ile bekle. Aynı sebeple `pkill -f` komutu çalıştıran kabuğu da öldürür: süreçleri PID ile durdur (iki kez
  oldu; `pkill -f` hiç kullanma).
- Arka planda çekim sürerken betik dosyasına yarım bir düzenleme yazılırsa o sırada başlayan çekim derlenemez:
  toplu düzenlemeden sonra önce PARSE, sonra çekim başlat.
- Ses ajanının "sonda 3 sn sessizlik" bulgusu anahtarsız da düzelir: `ffmpeg -nostdin` ile sondaki sessizliği kırp
  (döngüde `-nostdin` yoksa ffmpeg okunan listeyi yutar). Yanlış sesle üretilmiş kayıt (Urban sesiyle Tolga
  repliği) yeniden üretilene dek silinir: yanlış ses, sessizlikten kötüdür.
- Otomatik testte bot konuşulacak kişinin yanına konur (`_auto_stand_near`): uzaktan konuşulan çekimde kadraj bulgusu
  gerçek mi test kaynaklı mı ayırt edilemiyordu.
- Yaklaşma noktası başka bir kişinin dibinde olmasın; konuşanın yanında duran figüran (kukuletalı adam) kadrajın
  yarısını örtüyordu: figüranı konuşanın arkasına al. Muhafızlar dahil herkese yaklaşılır (kapı replikleri pazardan
  çekiliyordu).
- Ajanlar eski derlemenin karelerine bakarken kod değişmiş olabilir: rapordaki bulguyu güncel koda göre ele ve
  düzeltmeden sonra yeni adla (eski klasörü silmeden) yeniden çek.
- Ölü anahtarlar (eski tasarım kalıntısı, seslendirilmiş ama hiç çalmayan) silinir: strings, voice_gain, VOICE_MAP,
  CONSISTENCY ve mp3'leri birlikte.
- docs/voice/*.csv satır sonları CRLF: Python'da metin kipinde açıp yazmak bunları LF'ye çevirir ve bütün dosya
  değişmiş görünür (v0.99.40'ta 9000 satırlık fark). Bu dosyaları `newline=''` ile ya da bayt olarak düzenle;
  commit'ten önce `git diff --stat` ile beklenmedik büyüklükte fark var mı bak.
- strings.csv değişince çeviri dosyaları (i18n/strings.*.translation, depoda) kendiliğinden yenilenmez: çekimden ve
  commit'ten önce `godot --headless --import --path .` çalıştır. Yoksa yerel çekimde yeni anahtar ham çıkar
  ("Elde: UI_HELD_POCKET"); CI testten önce import ettiği için yayın etkilenmez ama yerel kareler yanıltır.
- Yeni `class_name` eklenince yerel global sınıf önbelleği yenilenmeli (`--import` ya da `--editor --quit`); yoksa
  PARSE "Identifier not declared" der.
- Kod çok değiştiyse yarıda kalan çekim toplusunu durdur (süreç grubu: `kill -- -PGID`; `timeout` her çekimi ayrı
  grupta açar) ve güncel kodla baştan çek: karışık derlemenin karelerine bakan ajan eski hatayı yeniden yazar.
- Ses ajanının listesindeki baş/son sessizlik `tails.py`/`heads.py` çıktısından topluca kırpılır (≥1,2 sn).
- Değişiklik olmadan geçen ama değişiklikle düşen bir test (Bölüm 20 d=0 "overlap") "kararsız" sayılmaz: `git stash`
  ile karşılaştır; zamanlama kayınca gizli bir hata ortaya çıkıyor olabilir. Kalabalıkta kök neden: aynı yöne aynı
  hızda yürüyen iki ayrı yürüyen (iki devriyenin reisi) itişmeyle ayrılmıyordu; aynı devriyenin iki eri reis dönünce
  yer değiştirirken kesişiyordu. Çözüm: biri bir an durur; erler kademeli (1,6 / 2,3 m).
- Elde gösterilen eşya (show_prop) ekranın ortasını kapatmasın: kâğıt, uzun eşya ve büyük nesne sağ altta ve küçük.
  Elde sürekli tutulan alet (kepçe, kazma) de küçük ve sağ altta.
- Konuşan kadrajda değilse ona dönülür (`camera.is_position_in_frustum` ile; arkadan bağıran Kadri).
- Bir sahnede yalnız ses veren iş (fitil, döküm, barut) görsel de olsun: kıvılcım, kalıp ağzında dolan bronz, el.
- CI'da iki kez çıkan VISAUDIT "kararsız" değildir (30 float: v0.99.39 ve v0.99.43). Yerelde çıkmıyorsa noktayı ölç
  (o koordinatta aşağı ışınla altındaki gövdeleri yazdır) ve hareket kodunu oku: düellocunun adımı vardığı zemini
  hesaplıyor ama uygulamıyordu, yükseklik 0,3 sn'de bir düzeliyordu. Denetim kuralını gevşetmek yerine (bir denemede
  2, 4, 17o, 37o, 39o'da yeni yanlış alarmlar çıktı) hareketi düzelt; yerelde CI paketinin tamamını
  (`QUICK=1 tests/run_tests.sh`) çalıştır, hızlı liste her şeyi kapsamaz.
- Ertelenmiş çağrıya (`call_deferred`) giden düğüm o arada silinebilir: alıcı fonksiyonun parametresi türlü
  (`w: WorldEnvironment`) olursa Godot "Cannot convert argument 1 from Object to Object" basar. Parametre türsüz,
  içeride `is_instance_valid` ve `is` ile denetle (Bölüm 11, gece kurulurken her koşuda).
- Sahne eylemi eşleştirmesi alt dizeyle yapılır: "ağlar" anahtarı "bağlar"ı da yakalıyordu (Nihat form bağlarken
  ağladı). Fiil anahtarlarının başına boşluk koy ya da sözcük sınırına bak.
- Ekranı kaplayan bir panel (`move_to_front`) QTE talimatını ve altyazıyı da örter: paneli talimat düğümünün altına
  koy (`move_child(w, qte.get_index())`).
- Seçim menüsü kolda en çok 6 tuş: eşya listesi menüyü uzatıyorsa önce sözlü seçenekleri say, eşyaları kalan yere
  öncelik sırasıyla (eldeki, verilebilen, kalanlar) koy. Sınır otomatik testin seçtiği eşyayı düşürürse sonuç değişir
  (11 persuade 70 → 60): sınır koyduktan sonra bütün dalları yeniden koştur.
- Metin "elinde form" diyorsa kâğıt kadrajda olsun; "takip ediyordu" diyorsa hayvan yanında olsun (keçi 55 m ötedeydi).
- Bir el aynı anda iki şey tutmaz: kâğıt, form ya da mektup ele geldiğinde (show_prop, hold_model) eldeki telefon ya
  da kumanda cebe iner, kâğıt gidince geri çıkar (player._stow). Bölüm 11'de bileğe bağlanan form telefonun yanında
  aynı elde görünüyordu; kareye bakarken "elde kaç şey var" diye say.
- Yanındaki konuşan karakter (Hikmet, Nihat) oyuncunun arkasında kalıyorsa ona kısa bir dönüşle bakılır; denetim
  (VISAUDIT) kadrajı denetlemez, kareye bakan göz denetler.
- Eşya uzaktaki birine havada uçarak gitmez: arada mesafe varsa biri taşır. Huzurda (Bölüm 12) Sultan'a kimse
  yaklaşmaz; iç oğlanı eşyayı Tolga'dan alır, tahtın önünde eğilerek sunar, Fatih'in verdiğini geri getirir.
- Uçan eşya artık denetleniyor: Handover.audit_distance (Person.receive_item, Handover.pass_to/take_from ve bölüm
  içi kopyaları) arada 2,2 m'den uzun mesafe varsa WARN_FLY_ITEM basar ve test düşer. İlk taramada dört yer çıktı:
  Bölüm 3 şapka (Tolga tezgâha bir adım atar), 10A form (iç oğlanı sunar), Edirne şişleri (Vlad ve Şehzade mangala
  gelir), Bölüm 12 bütün huzur alışverişi (iç oğlanı). Yeni bir eşya alışverişi yazarken veren ile alanı yaklaştır.
- Denetimin "kim" yazdığı yetmezse (adı @Node3D olan kişi) üst düğümün betiğini ve konuşmacı etiketini yazdır:
  Bölüm 17 testinde yakalanan uçuş aslında Edirne ara bölümündeydi.
- Oyuncu kimi oynuyorsa onun eli görünsün: Bölüm 13'ün garaj, depo ve W4 sürümlerinde oyuncu Hikmet'ti ama el hiç
  açılmıyordu; iki ajan da "Hikmet kadrajda yok, boş odaya konuşuyor" diye yazdı. Pijama kolu görünmeyince oyuncu da
  kim olduğunu anlamaz. Ajan bulgusunu düzeltmeden önce "oyuncu kim" diye kodu kontrol et (sahte bulgu olabilir),
  ama bulgunun arkasındaki gerçek sorunu (görünmeyen el) da düzelt.
- Basılı tutma çubuğunun etiketi işi söylesin ("KOL", "FİTİL"); her şeye "KIRMIZI DÜĞME" yazıyordu. Kol yazıları
  tr_pad ile ([R] ve E kolda B ve X).
- Metinde "işte orada" denen nesne sahnede olsun (Büro deposundaki makine yoktu).
- Hızlı pakette bir kez çıkan VISAUDIT'i "yük" diye geçme: aynı yükte değişikliksiz kodla karşılaştır. Bölüm 36b'de
  geri dönen savunucular farklı yerlerden çıkıp aynı hızla aynı şeritten iniyor, köprünün dibinde iç içe giriyordu;
  Giustiniani'nin şeridi de savunucuların dönüş yolunu kesiyordu. Şeridi hedefin tarafından seç, aynı şeritte
  öndekine yetişen yavaşlasın. Leon izden yürürken yüksekliği izden alıyordu (rampadan köşe kesince havada).
  8 paralel koşuda çıkan "below=none" (zemin yok) uyarıları ise değişikliksiz kodda da 8/8 çıkıyor: yük ürünü.
- Uzun ekran yazısı (hud.typewriter) satır sarmalı: Bölüm 14'ün öneri raporu tek satırda ekrandan taşıyordu.
- Sahnedeki işlevsiz dekor bir işe yarasın: Büro'daki pnömatik boru "sarı direk" diye iki turda bulgu oldu; artık
  Müfide'nin dosyası onun içinden masaya düşüyor (kapıdan 5 m uzatılıyordu).
- Sahnedeki yazılar (Props.label) İngilizcede LABEL_EN'den çevrilir; yeni etiket yazınca oraya da ekle.
- Süre kısaltması "GameState.autotest" ile yazılırsa gerçek hızlı çekimde (PACE) de kısalır: elde gösterilen not ve
  kart 0,05 sn'de silinip karede hiç görünmüyordu. Görsel süreler için `autotest and not pace` kullan.
- Bekleme döngüsünde `pgrep -f AD` kendi komut satırını da bulur ve döngü bitmez: PID ya da işaret dosyası bekle.
- Para, gazete, çay gibi küçük alışverişler de el değiştirsin: Bölüm 15'te banknot 3 sn sonra Tolga'nın elinden
  siliniyor, gazete hiç ele gelmeden ekranda beliriyor, "Nihat Bey, çayınız" denen bardak hiç yoktu. Satan alır
  (Handover.pass_to), veren uzatır (take_from), konuşmada "buyurun" denen şey birinin elinden diğerine geçer.
- Garajdaki Hikmet bir Person değil: el işleri `hikmet.rig.hold_item` ile (Person'ın kısayolu yok). Ortak yardımcı
  yazınca her iki türle de bir varyant koştur.
- Gizli bölüm bitince ana yolun sahnesi atlanmasın: Bölüm 16 kazanılınca 13.1'in garaj dönüşü hiç oynanmıyor,
  kart sonrası doğrudan 14'e geçiliyordu. Yan yoldan ana yola dönerken "ana yolda bu noktada ne görülüyordu" diye bak.
- Oyuncu insan değilse (tavuk) adım sesi, göz yüksekliği, "eli" de ona göre: gaga kadrajın altında, adım tıpırtı.
  Kamera kahraman gidince de onun gözünde kalmasın.
- Kameraya bağlı yeni bir model (gaga) bölüm sonunda gizlenmezse HELDAUDIT testi düşürür.
- Ortak yardımcı "olağan" değere dönüyorsa (player.duck göz hizasını 1,62'ye döndürüyordu) olağan dışı oyuncu (tavuk)
  sahne notunda eğilince insan boyuna fırlar. Dönüş değerini sabitten değil oyuncunun kendi dinlenme değerinden al
  (eye_rest). Gerçek hızlı çekimde karenin birden yükseldiğini görürsen kamera yüksekliğini yazdırıp bak.
- Devriye yönünü sinüsün işaretinden alma: dönüş anında iki kişi yer değiştirip 180° sıçrar. Yönü hızdan al ve
  lerp_angle ile döndür.
  Aynı sabit oyuncu serbest kalınca da (_on_released) uygulanıyordu: tavuk ilk kontrol anında 1,62 m'ye çıkıyordu.
  Bir oyuncu özelliğini değiştiren bölüm, o özelliği "olağana döndüren" bütün yolları da aramalı (grep EYE).
- Bölüm 17 Büro'sunda fotoğraf makinesi Nihat'ın masasından Tolga'nın eline 2,3 m uçuyordu: Nihat makineyi elinde
  tutarak Tolga'nın önüne yürür. camera_hold da artık uçuş mesafesini denetler (WARN_FLY_ITEM).
- Sonuca göre değişen olayı (kadırga söndü/yandı) anlatan sabit replik ve sonraki bölümün özeti iki sonuca göre de
  okunmalı: 17O.1'de "kadırgamız yandı" deniyordu.
- Birinci şahısta "elde" olan her şeyi tutan bir el olsun: kürek kendi kendine çekiliyor, fotoğraf makinesi ve kova
  kameraya asılı duruyordu. Sol el artık bir noktayı tutabilir (player.free_hold: kürek sapı), makineyi gövdesinden
  tutar; kovanın kulpu elde. Yeni bir "elde taşınan" nesne eklerken eli de ekle.
- Kişi suya düşünce, çıkınca ve birini çekerken hareket olsun (çırpınma, karartmalı çekiliş, uzanan el); "Tuttum!"
  denirken el kapalıysa jest hiç oynamaz.
- Bir nesneyi her karede konumlayan _process, aynı nesneye başlatılan tween'i (batış) ezer: tween sürerken yazmayı kes.
  Kürekte el ararken "sap" noktasının hangi yönde olduğunu yazdırarak doğrula: ilk denemede palanın ucunu sap
  sanmıştım; Tolga ters oturduğu için (Trevisano "neden ters oturuyorsun?" der) kürek kamerasının arkasında kalıyordu.
- Ortak top ekibi (CannonCrew) eşyaları kameraya asıyordu: el olmadan; bu, top bulunan bütün kuşatma bölümlerini
  etkiliyordu. Ortak bir yardımcıda bulunan eksik bir bölümde değil, yardımcıda düzeltilir (player.free_hold).
- Aynı sahnede iki kişiyi yan yana koyarken korkuluğun/rayların içine girmesin: VISAUDIT "sunk" ve "overlap" yanlış
  yer seçimini hemen gösterir; önce bölümün varyantlarını koştur.
- Bir bölümde bulunan çözüm, aynı yapıdaki öbür bölüme taşınmalı: kürekte el (Bölüm 17) 19O'da unutulmuştu. Çözümü
  ortak yardımcıya al (player.oar_hold) ve aynı yapıyı kuran bütün bölümleri ara (grep OarGrip.phantom).
- Hareketi düzelttiğinde (kayık artık gerçekten yanaşıyor) kadraj yeniden kontrol edilmeli: yanaşan kayıkta öndeki
  kürekçi kaptanı örtmeye başladı (VISAUDIT personhidden); Tolga ayakta küpeşteye geçer.
- Kol tuş yazısı tüm istem ve hedef metinlerinde: "Space", "E", "sağ tık", "R" yazan her anahtarın _PAD sürümü olsun.
- Metin bir sonucu anlatıyorsa (düello kaybı: "gedik yine açıldı") oyun durumu da o sonucu yaşasın: barikat
  gerçekten sökülmeli. Yoksa tam barikat ekrandayken "yarım kaldı" sonucu çelişir.
- Erken bitirilen iş, sonraki zorunlu olayı (hücum) atlatmasın: koşul "iş bitti" ise bile hücum gelir.
- set_chase sayaç çubuğu kovalama müziğini başlatır: gece saati ya da soğutma gibi sayaçlarda music=false geç.
- "Al şunu/Tut şunu" diyen her sahnede eşya gerçekten el değiştirmeli: tüfek 19O, 20 ve 20O'da elde
  kendiliğinden beliriyordu. Ortak yardımcı Handover.hand_rifle: veren uzaksa önce yanına gelir, sonra uzatır.
- Kol tuş yazıları ortak talimlerde de (düello UI_DRILL_*, elde eşya UI_HELD): bir bölümde düzelince ortak
  yazıların hepsini tara (grep "sağ tık\|sol tık").
- Bölüm başı şablonu kopyalanınca hata da kopyalanır: kuşatma bölümlerinin hepsi `show_remote(false)` ile açılıyordu,
  Tolga'nın sağ eli bölüm boyunca kapalı kaldı ve hand_gesture sessizce boşa düştü (kap koyma, el kaldırma). Yeni
  bölümde elin açık olduğunu ilk karede gör; kapatan ortak kod (düello, tabanca) bitince eli geri açmalı.
- Kameraya bağlanan her eşya (mum, kazma, fıçı) bir ele bağlanmalı: free_hold ile sol el tutar, sağ elde çanta eşyası
  kalır. Kameraya yapışık eşya havada asılı görünür.
- Rig pozu yavaş oturur (lerp): poz ardından hemen kilit (rig.lock) gelirse kişi yarım pozda donar. Kilitten önce
  pozu doğrudan kur (Kasım ayakta bağlı kalıyordu).
- Uzaktaki kişiye eşya verilecekse önce o yürür (ya da Tolga): kartvizit ve yortu izni 4–5 m'den el değiştirmez.
- Veda repliği gerçekten gidişin hemen önünde olmalı: "Allah'a emanet olun" deyip iki sahne daha yerinde kalan elçi.
- Yerine oynanan bölüm (12B, 12'nin yerine) aynı outcome numarasını yazar: "12'yi oynadı" sınaması 12B'yi de kapsar,
  tanışıklık replikleri yanlış kişiye gider. Önek de sınanmalı (begins_with("12B")).
- Sırayla çalması gereken replikler (meclis) sabit süreli bir sayaca bölünmesin: zamanlamayı kliplerin süresinden kur.
  26 sn'ye sığdırılan 40 sn'lik meclis birbirini kesiyordu.
- Kâse, bardak, tepsi gibi eşyayı veren Tolga ise önce yanına yürür; seçim kutusu açıkken ve konuşma sürerken
  oyun sayacı (ay, fırtına) akmasın (Hud.is_choosing).
- Başlangıç değeri ile artış hızı birlikte hesaplanmalı: -4'ten 1/9 hızla dolan esinti 40 sn'lik fırtınada hiç
  dolmadı, "ikisi uçtu" satırı ulaşılamazdı.
- Lore sayfaları da tarih içerir: bölümdeki tarih değişince Lore metinlerini de tara.
- "Elde hep bir şey" varsayılanı bağlama uymalı: çantanın ilk eşyası telefon olduğu için her karede elde telefon vardı.
  Varsayılan leblebi; telefon yalnız kullanıldığı an (player.hold_now) çıkar, iş bitince cebe döner (hold_default).
  Sahnenin zorla verdiği eşya oyuncunun seçimi sayılıp bölümler arasında hatırlanmamalı (select_item take=false).
- Kimin eşyası olduğu modelde de görünsün: Tolga'nın kartviziti diye Nihat'ın Büro kartı (show_prop "card") gösterildi.
  Eşyanın üstündeki yazıyı repliğe göre oku ("Tolga, sigorta").
- Eşya için yaklaşan kişi 1,5 m'de dursun: 1,1 m'de uzun şapkalı biri kadrajı kaplar.
- Sonraki günün nesnesi bugünün sahnesinde durmasın: 6 Nisan açılışında 11 Nisan'da gelecek Şahi kızağıyla duruyordu.
  _ready'de kurulan her büyük nesnenin hangi evrede görünür olduğuna bak.
- Atılan eşya (kanca) elden çıkıp hedefe uçmalı; hedefte anında belirmesi "uzaktan ışınlanan eşya" ile aynı hata.
- Sayı veren replik ("sıfır kayıp", "son kırk metre") koşula ve ekrana bağlı: kayıplı dalda ya da 12 m'lik çekişte
  aynı sayı söylenmez.
- Tweenle yürütülen karakter (rampadan inen, merdivenden çıkan) zemini izlemez: denetimden muaf tut (no_ground, Person
  çocuğuna da) ya da yolu zemine oturt. Yalnız bazı koşularda oluşan durum CI'ı rastgele düşürür.
- Hedef yazısındaki tuş, kodun dinlediği tuşla aynı olsun ("W basılı" yazıp E dinleyen manto); kol için _PAD sürümü
  ve set_objective/set_prompt'ta GameState.tr_pad kullan.
- Bir sahnede iki eşya aynı ele binmesin: şişe heybeye girmeden mühür kâğıdı ele gelmez.
- Test botu rastgele bir rakibe (randf ile çeviren ustabaşı) karşı oynuyorsa sonuç zara bağlıdır; ilgisiz bir
  değişiklik (el açılınca başka randf çağrıları) testi düşürebilir. Bot karşısındaki rastgeleliği kendi tohumlu
  RandomNumberGenerator'ına al; "kötü" varyantın beklediği olayı (kayma) bot kendisi üretsin.
- Göndermeden önce run_tests.sh'nin baştaki statik denetimlerinin hepsini çalıştır, yalnız check_* betiklerini değil:
  tools/journey_data.py --check (final yolculuğu verisi) metin değişince eskir; v0.99.59 ve .60'ın CI'ı bundan düştü.
- Tanımsız müzik "sessizlik" değil "önceki parça sürüyor" demek: CHAPTER_MUSIC'te olmayan bölüm, bir önceki bölümün
  gece parçasını öğlene dek çalar. Yeni bölüm eklerken müzik ve ortam sesini birlikte yaz; gün içinde saat değişirse
  (gece baskını → şafak) sahneden Audio.ambience/music çağır.
- Replik bir olayı anlatıyorsa olay ekranda olsun: "Kürek kırıldı!" diyen bark ile kürek gizlenip hız düşmeli; "Boru
  çaldı!" denince boru sesi çalmalı; "Adam suya düştü!" adam suya düştükten sonra söylenmeli.
- Kalabalık sahnede kişiler sahne arasında kaybolup başka bir yerde yeniden doğmasın: karaya çıkan tayfa öğlen
  aynı sıralara döner (koltuk yerini set_meta ile sakla), kurtarılan adam teknedeki aynı tayfadır (aynı kılık ve ses).
- Kurtarma ve çekme: çekilen adam havaya yükselmez, suda kalıp kenara yanaşır; el (reach_grab) bileğini tutar.
- Kumanda gibi bölüme özgü bir model elde gösterilecekse player.hold_model kullan (sol el kenarından tutar, sağ eldeki
  eşya cebe girer); kameraya çocuk eklemek elsiz havada asılı model demektir. El değiştirirken Handover.pass_to.
- Gerçek bir aletin kullanımı öğretiliyorsa (dron kumandası: sol çubuk yükselir) oyunun tuş eşlemesiyle karıştırma;
  oyun içi gerçek alet doğruyu belirler.
- Kural tek bölümde bulunduğunda bütün oyuna tara (betikle): duraklatma (create_timer(x, false), döngüde paused
  denetimi), kol ipuçları, el açık mı, kameraya asılı model, müzik/ortam. 4. turda ~100 zamanlayıcı ve ~40 döngü,
  önceki turlarda düzeltilmiş bölümlerin dışında kalmıştı. UI betikleri (menü, fotoğraf modu) duraklatmada da işler:
  onlara dokunma.
- Kol ipucu için her anahtara _PAD yazmak yerine Hud.set_objective/set_prompt/set_qte kolda GameState.pad_text ile
  tuş adlarını çevirir (E → X, Space → A, A/D → L◀▶, W → L▲, sağ tık → LT). Aynı tuşun iki anlamı varsa (F: düelloda
  tekme B, 34O'da "kick" RT) _PAD sürümünü elle yaz; tek başına "A"/"D" çevrilmez (İngilizce "A fork!").
- Kürek kuralı: kürek çekerken iki el kürekte (sağ eldeki eşya cepte), ayağa kalkınca el açılır (17, 19O, 29O, 38O).
  Yelkenlide ayakta duran (19) için el açık.
- Kalabalık çakışma denetimi yük altında yan yana geçen yürüyenleri yakalayıp CI'ı rastgele düşürüyordu: çift üç
  ardışık denetimde (1 sn) iç içeyse sayılır.
- 1. bölümde çantaya alınan beş eşyanın hiçbiri zorunlu değil, telefon da. Telefonu "her zaman var" sayan sahne
  (deprem ölçeri, Urban'ın hesabı, "telefona bakar") çantaya bakmalı; hold_now çantada olmayan eşyayı göstermez.
  Kuşatmada telefonsuz Tolga'ya Büro zimmet telefonu verir (17), 27'de geri alır.
- Yazılmış ama hiç çağrılmayan replikler (yetim anahtar) çoğu zaman eksik bir dalın izidir: D17_N_PHONE_ISSUE tam
  da telefonsuz oyuncu için yazılmıştı. Yetim anahtarı silmeden önce neden yazıldığına bak.
- Bir bölümün iki nüshası varsa (25: Bizans surdan, Osmanlı ordugâhtan) sonraki bölüm hangi nüshanın oynandığını
  bayrakla bilmeli (ch25_byz); sonuç numarası (25.1) iki nüshada farklı şeyi anlatır.
- Çanta kimliği ile Türkçe ad karışmasın: `"leblebi" in bag` hiç doğru olmaz, kimlik "chickpeas" (16'nın ödülü hiç
  oynamıyordu). Eşya kontrolünde Items.IDS kimliklerini kullan.
- Seçenek kutusu üstteki çubukların (merak, kovalama) altında kalmalı; bildirim kutusu boyu ölçülmeden görünmemeli
  (ilk karede kenarda kesik görünüyordu).
- Test eşiği kare süresinden bağımsız sabit bir mesafe olmasın: "üç karede bir güncellenen" bir şeyin gecikmesi kare
  süresiyle büyür; yavaş CI'da (v0.99.63) 0,81 m kopukluk yanlış alarm oldu. Eşiği delta ile ölçekle.
- Konuşma hızı iki katmanlı: dosyalar kayıttan 1,1 kat hızlı saklanır (tools/voice_tempo.py, atempo; perde
  bozulmaz, voice_gen yeni dosyayı da geçirir), oyundaki ayar bunun üstüne çarpan (oynatıcı pitch_scale + Voice
  yolunda AudioEffectPitchShift). Oyunda 1,25 denemesi fazla hızlı bulundu. Ayar 1,0 değilse sesin süresine bakan
  her yer `GameState.voice_len(vs)` kullanmalı (`vs.get_length()` dosya süresidir), çalma konumu
  `get_playback_position() / voice_speed()`; aynı yoldaki sentez mırıltısı da perdesini hız kadar yükseltmeli.
  Bütün dosyaları yeniden kodlamak depoya bir kez ~800 MB ekledi: temel hızı sık değiştirme.
- Bir karakterin adı değişince yalnız altyazı değil seslendirme de değişir: adı söyleyen replikleri (Türkçe ve
  İngilizce metinde ayrı ayrı ara: "Mrs Müfide" gibi) INLINE.json ve VOICE_MAP ile birlikte güncelleyip yeniden üret.
- "Testler sessiz" sanılıyordu: başsız sürücü (Dummy) sesi gerçekten karıştırır, AudioEffect/peak ölçümü çalışır.
  tests/audio_run.sh (AudioAudit) her bölümü PACE ile oynatıp kulakla bulunacak hataları yazar: yarıda kesilen,
  duyulmayan, üst üste binen replik; kırpılan yol; konuşmayı örten müzik; müzik boşluğu. İlk koşu 82 bulgu verdi.
- İki bekleme döngüsü bir kapı değildir: bark önce "ses bitsin", sonra "replik bitsin" diye iki ayrı döngüde
  bekliyordu; sırada bekleyen sözler ikinci döngüden aynı karede çıkıp birbirini ilk saniyede kesiyordu (33O'da on
  söz). Bütün koşullar tek döngüde, beklemeden sonra await olmadan sesi başlat.
- Geçiş (tween) yeniden başlarken eskisini öldür: müzik geçişi art arda iki kez çağrılınca ilk geçişin "eskiyi
  durdur" geri çağrısı yeni parçayı durduruyordu; bölüm sonu akış şeması 58 sn sessiz kalıyordu.
- Üretilen ses dosyasının başına bak: ElevenLabs bazı okumalara 1,7 sn sessizlikle başlıyor, ney parçası 4 sn
  sessizlikle başlıyordu. tools/voice_trim.py yeni dosyaları da kırpar.
- Ses düzeltmesi (gain) tepeyi hesaba katmalı: +3,8 dB yükseltilen kayıt 0 dBFS'i aşıyordu (tools/voice_gain.py
  tepe sınırı +1 dBFS; çıkış sınırlayıcısı küçük taşmayı duyulmadan alır).
- Başsız testte kurulmayan süs, PACE'te kurulunca takılabilir: başlık ekranının arkasındaki canlı kuşatma ekransız
  modda bölüm 1'i 30 dk dondurdu. Test bayrağı _fast() değil autotest olmalı.
- Oyuncunun gözüyle görülen her şeyin bir de "hata bildir" kaydı olmalı: F8 ekran görüntüsü, bölüm, konum, çanta,
  son replikler ve günlüğü user://reports/'a yazar.
- Bekleyen replik, sıradaki ayak üstü sözlere öncelik almalı: hızlı oyuncu (ve test botu) parçaları art arda alınca
  "aldın" sözleri sıraya girip replikleri 8 sn bekletiyordu. Bark, bekleyen replik varken yol verir; 6 sn'den uzun
  bekleyen bark bayattır, atılır. Replik de açık bir replik bitene dek sırada bekler (await'siz çağrılan replik
  sonrakinin altında kalıyordu: 20, 39O).
- Yerleşim kuralı tek yerde olmalı: kovalama çubuğunu hedef kutusunun altına iten hesap yalnız set_chase'teydi,
  _relayout onu her seferinde 112 px'e geri koyuyordu (24O). _place_chase hem yerleşimde hem hedef değişince çağrılır.
- Görsel ajanların bulgularını kendin aç: "iki eşya" bulgusu sol el yük + sağ el eşya çıktı (kurala uygun), "kapkara
  kare" Nihat'ın kameraya koyduğu el çıktı (kasıtlı). Doğrulanan gerçek hatalar: düello ipucu altyazının altında,
  sayaç hedefin içinde, tercüman göstergesi "Elde" satırında, Tarih Defteri kartı seçeneklerin üstünde.
- Rastgele durum testi imkânsız durum üretmemeli: Bizans bölümünü "Osmanlı tarafı" bayrağıyla başlatmak sahte bulgu
  verir; taraf bölüm adından gelir. Botun bilmediği yol (boş çantayla 6) oyun hatası değil, bot eksiğidir.
- Eldeki eşya hissi (v0.99.70): eşyayı ele "yaklaşık konuma koymak" tutuş değildir. Her eşyanın bir tutma noktası
  (grip, model uzayında) ve elin bir tutuş pozu olmalı: silindir tutuşu (çakmak, termos, kolonya; eşya ekseni avucun
  enine), düz tutuş (telefon, kitap; ekran bakana döner), sap tutuşu (selfie, kese ağzı). scripts/player/hand_rig.gd,
  tests/hand_gallery.tscn üç açıdan (göz, yan, ön) çeker; ayar galeride yapılır, oyuna bağlanmadan.
- Galeri sahnesi -s (SceneTree) ile değil sahne olarak koşulmalı; Look.apply_env'in parlaması ve SSIL galeride her şeyi
  soldurur. Galeri, oyunda olduğu gibi eşyanın kontur kabuğunu da soymalı (yoksa sahte "siyah diken" bulgusu).
- Görsel ajan "eşya disk gibi" der ama asıl sorun çoğu kez gözden görünmemesidir: kese elin altında kolun arkasında
  kalıyordu; kese ağzından tutulup elin yanına sarkınca okunur.
- İki el aynı model olmalı: sağ el eklemli olunca sol el (top avuç, çubuk parmak) yük taşırken göze batıyordu. Sol el
  HandRig'in aynası (scale.x = -1), tutunma kıvrılması curl() ile.
- Tutuşu oyuncunun gözünden değerlendir (v0.99.71): yan ve ön kamerada iyi duran telefon/kitap tutuşu, göz
  kamerasında kolun yeniyle örtülüyordu (avuç eşyanın ortasında, kol kameraya doğru uzanıyor). Düz tutulan eşya
  avucun üstünde durmalı (eşya parmaklara doğru kayık, parmaklar arkada düz, başparmak ön yüzde). "Ekranın ortasından
  geçen çubuk" başparmak değil parmak uçlarıydı: parçaları tek tek gizleyerek (G_NOTHUMB/G_NOFING) bul.
- Galeri ayarı yeniden derlemeden: tests/hand_gallery.gd G_ROOT/G_AT/G_ROT/G_S ortam değişkenleri. Python ile
  satır değiştirirken girinti sayısını doğrula (sekme sayısı tutmayınca değişiklik sessizce uygulanmıyordu).
- Kapsayıcısız Label autowrap'ta satır kaydırmaz, metin boyuna uzar (size ayarı tutmaz): sabit genişlikli bir
  VBoxContainer içine koy. Telefon ekranı (PhoneScreen) SubViewport + UPDATE_ONCE: yalnız içerik değişince çizilir.
- Küçük efekt kadrajda kalmalı: leblebi taneleri gerçek yerçekimiyle yarım saniyede kadrajdan çıkıyor, ağız noktası
  kameraya 9 cm yakın olunca ekranın altına düşüyordu. Efekti hand_fx sahnesinde kare kare çek (zamanlayıcısız).
- Diyalogda kamera yakınlaşır (FOV daralır): o karelerde el büyük görünür, tutuş boyu normal görünümde ölçülür.
- CI'da bir kez görülen VISAUDIT "flake" değildir (v0.99.72, 18): top kıyıdan iskele başına düz çizgide kayıyor,
  arkasındaki işçiler topa bağlı olduğu için rampanın 13 cm üstünde kalıyordu. Testte hareket 0,05 sn sürdüğünden
  yalnız bazen yakalanıyordu; oyunda 2,4 sn boyunca görünüyordu. Rampalı yolda taşınan şey önce rampanın dibine,
  sonra rampadan çıkar; bağlı yürüyenlerin yüksekliği her karede altlarındaki zeminden alınır.
- Düşük kare hızı testi (v0.99.73): bütün takım --max-fps 8–10 ile koşulur. Gerçek oyun hatası çıktı: gülle isabeti
  alt adımın ucunda ölçülüyordu, 8 FPS'te gülle (132 m/sn) hedefin içinden geçip ötesine düşüyordu (34O isabetli
  atış ıska). Hızlı mermide isabet, adım boyunca en yakın noktadan ölçülür (Geometry3D.get_closest_point_to_segment).
- Zaman penceresi kare süresinden kısa olabilir: kusursuz karşılama "kalkan kalkalı ≤ 0,28 sn" darbenin işlendiği
  karede ölçülüyordu; kare 0,3 sn olunca hiç olmuyordu. Darbe karenin ne kadar gerisinde indiyse (strike_late) düşülür.
- Bot eşikleri bir kare payı taşımalı: "çarpmaya 0,17 sn kala kalkan" iki kare arasında kalıp atlanıyordu. Bot
  bayrağı (blocking) her kare düellonun tuş okumasıyla sıfırlanıyor; bot ya her kare yeniden kurmalı ya tuşa basmalı.
- Düşük FPS'te farklı sonuç her zaman hata değildir: 30O kaçışında bot merdivene yarım saniye geç tutunuyor, itme de
  o kadar gecikiyor, oyuncu güvenli yüksekliğin altına iniyor (iki son da tasarımda var; kural kare hızından bağımsız).
- Uzun oturum (tests/soak.tscn): ilk tur kaynak önbelleğini doldurur (~800 MB'a çıkıp durur); sızıntı ancak ısınmış
  turlar karşılaştırılınca görülür. Kalan: sahne başına ~20 nesne, ~0,2 MB.
- Akıcılık (v0.99.74): oyuncu fizik adımında (60 Hz) yürüyor, 144 Hz ekranda kamera karelerin yarısından çoğunda yerinde
  sayıyordu (tests/smooth_check: 346 karenin 201'i, değişim katsayısı 1,23). Kamera her karede son iki fizik adımı
  arasına konur (Engine.get_physics_interpolation_fraction); ışınlanmada ve kamerayı başkası oynatırken dokunulmaz.
  Ölçüm _process'lerden sonra alınmalı (process_frame sinyali öncedir; görüntüsüz modda frame_pre_draw gelmez).
- Takılma ölçüsü kare arası gerçek süredir (Performance monitörleri saniyede bir güncellenir). Test botu ve denetimler
  (VISAUDIT) oyunun kendisinden ağır: takılma botsuz koşuda ölçülür. Ekran karanlık ya da kart açıkken sayılmaz.
- Kalabalık havuzu her karede bir kişi kuruyordu (kişi ~17 ms bu makinede): ekran karanlıkken çok, oyunda dört karede bir.
  Karakter kurulumunda aynı ölçülü ilkel mesh'ler paylaşılır (Props.share_meshes; sahne kodunda kapalı: mesh sonradan
  değiştiriliyor). En pahalı adım CharKit.bake'in indeks döngüsü; ileride iş parçacığına alınabilir.
- Donuk karakter (tests: --stillaudit): kamerada görünen, 40 m içindeki karakterin 3 sn'de hiç oynamaması. Nefes 6 mm,
  ağırlık 0,02 rad iken normal uzaklıkta kıpırtısız görünüyordu; yük taşıyanın hiç nefesi yoktu.
- Eğlence testle ölçülmez (v0.99.75): botlar ve denetimler oyunun çalıştığını ölçer, eğlenceli olduğunu değil. Oyun
  testi kiti (Ayarlar → Oyun testi, varsayılan kapalı): bölüm sonu 1-5 puan ve iki serbest cevap, bölüm başına süre,
  sayaç farkları, atlanan replik, duraklatma, yarıda bırakılan hedef. Yalnız user://playtest'e yazılır, ağa gitmez.
  tools/playtest_report.py tabloyu çıkarır; docs/EGLENCE.md sahibinin niyetiyle karşılaştırır.
- Bölüm kaydı sahne yoluna değil sahne örneğine bağlanır: "bölümün başına dön" aynı yolu yeniden yükler, yeni deneme
  ayrı kayıt olmalı.
- Sıra ile yürütmek (v0.99.75, 36b köprü): aynı hedefe farklı uzaklıktan aynı aralıkla çıkanlar yolda birbirine
  yetişir. Yavaşlatmak (0,12 hız) yetmiyor, arkadaki yine sürünerek içine giriyor. Çıkış sırası hedefe yakınlığa göre
  olmalı; böylece aralık hiç kapanmaz. Varış yerine giden düz yol önceden varıp duranların içinden geçebilir. Yürüyenler
  değil, duranlar engel sayılır ve onların yanından dolanılır; yürüyen ilk engelde durunca duran atlanıyordu.
- Bir kişinin başlangıç yeri yürüyeceği yolla birlikte denetlenir. Leon korkuluğun hendek tarafında duruyordu,
  köprüye giden tek yol da korkuluğun üstündendi. Görüntü-yükseklik işlevi (Assault.ground_y) korkuluğu tümsek
  sayıp onu havada yürüttü.
- Uzak zemin geç kurulur: dünyanın çarpışması (WorldWalk) karelere yayılıyor. Sahne açılışındaki havada duran
  denetimi WorldWalk.done olana kadar bekler; yoksa yükte uzaktaki figür "below=none" düşer.
- Belgeler çeliştiğinde önce oyunun kendisine bakılır (v0.99.76, EVREN.md). Final sayısı, kuşatma takvimi ve iki
  Hasan sorusunun üçü de kodda ve strings.csv'de çözülmüştü (FINALS_TOTAL 27, D17_N_BACK, D22O_H_01_KNOWN). Eskimiş
  olan tasarım belgeleriydi.
- Ekran kartsız fragman kaydı (Xvfb + llvmpipe, --write-movie): sabit kare hızında görüntü akıcıdır, yalnız süre
  uzar. 4x MSAA yerine FXAA (CAPTURE_AA=fxaa) görüntüyü bozmadan ~%30 hızlandırır. Kara ekranda 3B kapatılır
  (montage disable_3d), atlanan kısımlar ucuzlar. Kuşatma dünyası kare başına birkaç saniye sürer, sahneli fragman
  saatler alır: önce hafif sahneyle (only=garage) kurgu denenir.
- Kayıtta yazı çizilmez ("-- clean"). Satırlar kare numarasıyla günlüğe yazılır, kurgu (cut.py) yazıları kendisi
  basar. Böylece aynı kayıttan hem 16:9 fragman hem dikey kısa çıkar; oyunun 16:9'a göre dizilmiş altyazısı kare
  kesitte kırpılmaz.
- Tempo modunda (GameState.pace) replik beklemesi zaman ölçeğini yok sayar: hızlı sarma konuşmaları hızlandırmaz.
  Çizimsiz denemede --fixed-fps 30 verilir; yoksa pencere süresi kare sayısıyla ölçüldüğü için yanlış çıkar ve
  bekleme gerçek zamanda geçer.
- Kısa video sınırı süreyle değil replikle konur (v0.99.76, kısalar). Konuşma kesiti 30-41 sn tutuyordu; sondan
  kırpmak espriyi (son replik) atıyordu. Seçilen replik grupları art arda eklenir (cut.py keep). Grup bir sonraki
  repliğin başlangıcında biter, yoksa sonrakinin ilk hecesi duyulur. Fragman bölümü de replik ortasında bitebilir
  (garaj, Hikmet'in cümlesi kızakta biter): kısa, bölümü değil cümleyi kapsamalı.
- Uzun kayıtlar 2 saatlik arka plan sınırına göre bölünür: sahneli fragman ve tek parça montaj sınırda durdu.
  Kalan bölümler ayrı çekilip eklenir (trailer only=boom,end + cut.py --append). Kurgu aracı yarıda kalan kesiti
  günlükteki son olayda kapatır, kaydedilen kısım boşa gitmez.
- Statik yardımcının coroutine'i sahneyle ölmez (v0.99.76, WaveRunner/GunRange/StoryDuel). Üye fonksiyonun bekleyişi
  nesne silinince düşer; sahneyi parametre alan statik fonksiyon ise bir sonraki karede silinmiş sahneye dokunur
  (montajın kesit geçişinde, oyunda dövüşün ortasında menüye dönüşte SCRIPT ERROR). Her bekleyişten sonra
  WaveRunner.gone(scene) bakılır. Denetimin parametresi tipsiz olmalı: tipli (Node) parametre silinmiş nesneyi
  çağrı anında reddeder, denetime hiç girilmez.
- xargs -L satır sonundaki boşluğu "satır devam ediyor" sayar: test listesi tek koşuya birleşti ve "ok=1" verdi.
  Liste sed 's/[[:space:]]*$//' ile temizlenip verilir; sonuç sayısı liste uzunluğuyla karşılaştırılır.
- Veri toplamada her adım kayıptır (v0.99.78, oyun testi). "Klasörü aç, dosyayı bul, gönder" diyen kitten veri
  gelmez. Oyuncu çıkarken sorulur, tek tuşla panoya kopyalanır, oyuncu alıştığı yere (WhatsApp, Discord) yapıştırır.
  Metin okunur kalır (oyuncu ne gönderdiğini görür), her oturumun kimliği vardır; iki kez gönderilen oturum bir sayılır.
  Kart açıkken oyun kapanmaz: Linux'ta pano, uygulama kapanınca boşalabilir. Oyun testi kapalıyken pencere kapatma
  hiç bekletilmez (auto_accept_quit yalnız ayar açıkken kapalı).
- Donmuş dünyada fizik yoktur (v0.99.78, Bölüm 0). process_mode DISABLED olan düğümün çarpışma gövdeleri fizik
  uzayından çıkar (disable_mode REMOVE). Havada duran denetimi yük altında donan kareye denk gelince yerdekiler dahil
  60 kişiyi "below=none" saydı. Günlükte VISAUDIT satırlarının AUTOTEST PASS'tan sonra gelmesi zamanlamayı ele verdi.
  İşlenmeyen (can_process false) kişi ölçülmez.
- Kalabalıkta bekleme yeri de paylaşılır (v0.99.78, CityLife): kavşakta 1-8 sn duran iki sivil aynı noktada
  saniyelerce iç içe kalıyordu (42b, dört koşuda bir). Biri duruyorsa yeni gelen beklemeden geçer.
- "Önde" gerçek yürüme yönüne göre ölçülür (v0.99.78, 36b). Yavaşlatma kuralı önü köprü yönüne (+z) göre ölçüyordu.
  Rampanın dibine geri ya da yana inen Leon, önündeki savunucuyu arkasında sayıp içine yürüdü (CI'da bir koşuda
  VISAUDIT overlap). Duranın yanından dolanma noktası oyuncudan uzak yanda seçilir. Yakın yanda seçilince yürüyen,
  konuşan Giustiniani ile kamera arasına girdi (personhidden). Bir düzeltme yalnız kendi yerelinde denenmez: 10/10
  geçen 36b düzeltmesi CI'da başka bir yükte ortaya çıktı. Bu yüzden 12 tekrar ve iki tür denetim (overlap,
  personhidden) birlikte bakılır.
- Varsayılan, oyunun yüzü olur (v0.99.79, leblebi). "Seçmediyse leblebi" kuralı ve bölümden bölüme taşınan seçim
  yüzünden fragmanın ve kısaların her karesinde elde aynı sarı top vardı; kırmızı etiket eğri yüzün önünde havada
  duran düz bir kutuydu. Elde duran eşya bölümün kodunun kullandığı eşyalardan seçilir (Items.CHAPTER_HOLD). Oyuncunun
  seçimi yalnız o bölümde geçer. Uyan eşya yoksa Büro kumandası tutulur. Tanıtım çekiminden önce elde ne olduğuna
  bakılır.
- Paketli oyun, proje klasöründen açılan oyun değildir (v0.99.81). Gri pencere, müzik var: sürücü sandık ve
  v0.99.80'de Windows'u ANGLE'a geçirdik. Oyuncunun godot.log'u gerçeği gösterdi: game_state.gd tests/'teki
  HeldCycle sınıfını adıyla kullanıyordu. tests/ dışa aktarılmadığı için ana betik derlenmiyordu (v0.99.70'ten beri
  bütün paketli sürümler). Bütün testlerimiz projeyi klasörden çalıştırdığı için hiçbiri bunu göremedi. Tahmin
  etmeden önce oyuncunun günlüğü istenir. tests/check_export_refs.py, oyun kodunun tests/, tools/ ya da docs/'taki
  bir sınıfa adıyla bağlanmasını yakalar. Oradaki dosya gerekiyorsa çalışırken yolla yüklenir.
- Release, yayımlamadan önce paketli Linux oyununu açar ve 1. bölümü oynatır (v0.99.81). Bozuk 0.99.79 paketinde
  114 hata satırı yakalandı, sağlam 0.99.69 paketi geçti.
- Yakalanma ve eşya sahnesi yüz yüze olur (v0.99.83, Bölüm 4). İkizler Tolga'yı 8 m'den görüp kapıdan konuşuyordu;
  bant seçilince kendi kendine sırt sırta dönüp yerinde bağlanıyorlardı. Artık yakalayınca Tolga'nın önüne yürürler
  (_close_in). Tolga bant elinde, onları olduğu yerde sırt sırta durdurur, etraflarında 1,5 m'den bir tur atar; her
  üçte birde bant bir kat kalınlaşır. Bir eylemi kim yapıyorsa o hareket etmeli; nesne kendi kendine olmamalı.
- Bir karakter bir şey yapıyorsa nedeni o anda, o yolda söylenir (v0.99.84, Bölüm 5). Nihat makineye dokunmadan
  gitse de Hikmet makineyi söküp bodruma saklıyordu. Sebebi, yani minibüsün Büro kuralıyla gelmesi, ancak oyuncu
  Nihat'ı telefonla ararsa ortaya çıkıyordu. Oyuncu "Nihat karışmadı, neden söktü?" diye sordu. Dallanan bir bölümde
  her dalın başına, oyuncunun o dalda bildiği şeyle tutarlı bir gerekçe repliği konur (D5_H_WHY_FREE / _SEALED).
  Gerekçeyi sonradan açıklayan replik (telefon) bir ödül olabilir, ama tek açıklama olamaz.
- Genel animasyon denetimi (v0.99.85). Bölüm 4 şikâyetinden sonra 10 Haiku ajanı bütün bölüm betiklerini aynı soruyla
  taradı: bir eylem oluyor ama kimse kıpırdamıyor mu? (bağlama, yakalama, verme, alma; birinin yanına ışınlanması;
  göz önünde belirip kaybolma). Yaklaşık 150 aday çıktı. Her biri kodda doğrulandı, oyuncunun hemen fark edeceği
  ~35'i düzeltildi. Ortak yardımcı scripts/level/stage.gd:
  - Stage.approach: yakalayan, veren, gelen önce yürür;
  - Stage.reach: Person, Soldier ve Hikmet'in kolu bir noktaya uzanır;
  - Stage.walk_player: Tolga bir şeyi 5 m öteden yapmaz, oraya fizikle yürür.
  Kurallar:
  - Bir replik "uzatır, bağlar, yakalar, sarar" diyorsa, kod o anda kimin hangi hareketi yaptığını göstermeli.
  - Sahne ortasında `position =` ya da `visible =` atanıyorsa, ya kararmanın arkasında olmalı ya da tween.
  - Otomatik test bu yardımcılarda ışınlanır (Stage.fast). Hareketin kendisi PACE ve görüntü kaydıyla denetlenir.
  - Ders: grep çıktısı borudan geçince Parse Error görünmeyebilir (Bölüm 19'da aynı adlı iki `tw` vardı).
    Tek koşuları her zaman prun_one.sh ile ya da dosyaya yazarak çalıştır.
- Animasyon, denetim muafiyetinden önce bitmeli (v0.99.86). 31O'da çocuk ipten Kadri'nin yanına tween'le iniyordu.
  "no_audit" muafiyeti tween başlarken kaldırıldığı için CI'da VISAUDIT float verdi: yerelde geçti, CI'da kare
  zamanlaması farklıydı. Havada geçen bir hareketin muafiyeti tween_callback'te kalkar. Otomatik testte
  (Stage.fast) böyle hareketler 0.05 sn tween yerine doğrudan yerleştirilir.
- Konuşma boşlukta çalmamalı (v0.99.87, oyuncu: "arka plan sesi kesiliyor, monolog dinliyor gibi"). İç mekânda
  ortam sesi kapatılıyordu: 5. bölüm itirafı, 15. bölüm garaj, Ayasofya. Müzik de sustuğunda replik çıplak kalıyordu.
  31O'daki kilise sahnesi ise olmayan bir dosyayı (amb_church) istiyordu. Çözüm:
  - Audio.ambience("") artık sessizlik değil, kısık oda tonu (amb_room, -30 dB). Gerçek sessizlik "none" ile
    istenir (yalnız akış şeması).
  - Ayasofya'da amb_church çalar.
  - AudioAudit iki yeni tür yazar:
    - bare: replik süresinin %70'inde müzik ve ortam sesi -50 dB altında;
    - drop: replikten hemen önce arka plan vardı, replikte kayboldu.
- Sahne notu tablosu (Hud.STAGE_ACTIONS), sahne notlarını kod yazmadan oynatır; tabloda olmayan not hiç oynamaz.
  Yeni bir not kalıbı yazılınca tabloya da eklenir ("yutkunur", "kulağını duvara dayar", "parmağını dudağına
  götürür", "döker"...).
- Konuşma sahnelemesi raporu (SAYDIST/SAYFACE, testi düşürmez):
  - SAYDIST: konuşan 4.5-20 m uzakta ve bağırmıyor;
  - SAYFACE: 8 m içinde sırtı oyuncuya dönük.
  Askerler "persons" grubunda değil, bu yüzden konuşan Hud._portrait_speaker ile bulunur. find_speaker askerleri
  görmüyordu.
- Mantık denetimi 2. tur (Sonnet ajanları, ~100 bulgu). Bir replik, ulaşılabildiği her yolda doğru olmalı.
  Tipik hatalar:
  - Kural yolunda "Antalya" demek (yalan kurutma makinesiydi).
  - Tutuklu Tolga'ya "1453'te kaldı" demek.
  - Kaçış oyu verilmişken "biz yine döndük" demek.
  - Kaş şakasını kaşlar yanmamışken yapmak.
  - Osmanlı yanındaki Tolga'nın Ayasofya ayinini anması.
  - Sürgün Tolga'nın cebinde İmparator mektubu olması.
  Düzeltme yolları:
  - Değişken ekli anahtar: _NOFEZ, _HUFEZ ve _ARREST, GameState.line_variant ile kendiliğinden seçilir.
  - Kodda bayrak koşulu.
- Hızlı testte hareket yardımcıları tween kurmaz, doğrudan yerleştirir (v0.99.88). Stage.approach otomatik testte
  0.05 sn'lik tween'le yürütüyordu. Zemin eğimli kıyıda (Bölüm 2) asker ara karede ayağının altındaki zeminden
  yüksekte kaldı; CI VISAUDIT float verdi, yerelde geçiyordu (31O'daki çocukla aynı ders). Yeni seslendirilen
  replikler için voice_consistency.py ve voice_gain.py çalıştırılır, yoksa VOICEGAIN uyarısı çıkar.
- Konuşma sahnelemesi 3. tur (v0.99.89): SAYDIST/SAYFACE raporunun ~300 satırı dört ajanla ayıklandı.
  - Sırtı dönük konuşmanın çoğu tek kuralla çözüldü (Hud._turn_speaker). Konuşan 4.5 m içindeyse ve sırtı
    oyuncuya dönükse gövdesiyle döner. Dönmeyenler:
    - başka birine bakanlar (look_target: padişaha, baltacıya);
    - iş yapanlar (activity), oturanlar ve çömelenler (pose);
    - "no_turn" ya da "afar" işaretliler.
    Gözü oyuncudaysa oyunda zaten döner; otomatik testte kararma anı kısa olduğundan hemen döndürülür. Bilerek
    sırtı dönük söylenen söz no_turn ile işaretlenir (21: madenci yalanı kendi lağımına bağırır).
  - Uzaktan konuşmanın (SAYDIST) üç düzeltme yolu var:
    - Konuşan yürüyerek yaklaşır: Stage.approach. Eğimde ya da molozda zemin callable'ı verilir, yoksa gömülür.
    - Oyuncu yürür: Stage.walk_player. Fizikle yürür, duvardan geçmez. Oyuncu başka kattaysa (kule, sur tepesi)
      yürünmez.
    - Kararma sırasında yerleştirilir.
    Konuşurken yürüyen kişi için approach beklenmeden başlatılır. Asıl söz Stage.settle ile varışı bekler;
    aynı kişiye iki yürüyüş üst üste binmez.
  - Uzaktan seslenme yerindeyse (surdan, kayıktan, tahttan) konuşan "afar" ile işaretlenir ya da sahne notu
    "(Güverteden)" gibi -dan/-den ekiyle yazılır. Rapor bunları saymaz.
  - Talim hocası (Drill.teacher_near) her dersten önce oyuncunun yanına gelir, ders arasında perde kapanınca
    yerine döner.
- Bölüm açılışında "yanıt vermiyor" (v0.99.90). Sahne dosyası iş parçacığında yüklenir, ama seviye kurucuları
  (LandWalls, ByzCity, CampDay...) _ready içinde ana iş parçacığında 3-6 sn çalışır; Windows 5 sn cevapsız pencereye
  "yanıt vermiyor" der. Ölçüm: tests/load_time.tscn.
  - Çözüm: yükleme perdesi açıkken Props her parçada LoadingScreen.pump() çağırır. 150 ms'de bir pencere iletileri
    işlenir, perde ve çark ilerler, kare çizilir. Pompa sırasında 3B çizim kapalıdır (disable_3d): yarım kurulmuş sahneyi
    çizmek yazılımla çizimde kare başına 50 sn sürüyordu. En uzun boşluk 1,2 sn, ek maliyet %4.
  - 52 bölüm geçişi perdesiz, doğrudan change_scene_to_file ile yapılıyordu (bölüm sonu "sonraki"). Oyuncunun gördüğü
    her geçiş GameState.change_scene'den geçer. Perdesiz (test) yolda changing bayrağı iki kare sonra iner.
- Oynanış hissiyatı denetimi (3 Sonnet ajanı, ~85 bulgu): elde ne var, o an mantıklı mı?
  - Dövüş bitince Duel.stop kılıcı siliyor, el varsayılan eşyaya (kumanda, bant, kitap) dönüyordu. Blakherna: "arada
    elimizden kılıç gidip telefon geliyor". Kılıç artık indirilip elde kalır (Player.keep_drawn_blade), sonraki dövüş
    devralır. El başka işe gerekince kınına girer: fotoğraf, kâğıt, eşya seçimi, yük, bölüm sonu.
  - Merdiven, yüzme, denge, yük ya da kürek sapı (free_hold) sırasında sağ eldeki eşya cebe girer.
  - Düşman tüfekçisi "Bu tüfek dolu!" deyip ateş etmeden tüfeği yere atıyordu. Artık önce ateşler (Gunner.point_blank,
    yana atlayan kurtulur), boş tüfeği sonra atar. Dibine gelinince de nişandaysa önce ateşler.
  - Sonuçsuz tehlike sıkıcıdır: 30O merdiven taşımada oklar yalnız toz ve sesti. Artık düşeceği yer kızarır, isabet
    sendeletir ve ekibi yavaşlatır.
- Taşıma hissi (v0.99.91, Player/Carry). Eskiden yük kameraya çivi gibi asılıydı: yukarı bakınca kova yüze kalkıyor,
  dönünce kameraya yapışık dönüyor, yürürken hiç sallanmıyordu. Carry.attach yükü bir pivota alır:
  - dönüşte ağırlığıyla gecikir; adımda iner, kalkar;
  - bakışın yalnız %45'ini izler;
  - sol el (free_hold) yükle birlikte gider.
  Sıvı ve tepside denge vardır:
  - koşu (yük altındaki yürüme hızına göre), sert dönüş, ani duruş ve havada olmak çalkalar;
  - yavaş yürümek durultur;
  - gösterge uca varırsa taşar (fill azalır).
  Sonuç bölüme bağlıdır: 29'da iki kez taşan kova yangına yetmez, 17O'da söndürme kovadaki suyla orantılıdır.
  Otomatik testte denge birikmez (bot yürüyüşü ışınlanmadır); tests/_tmp/carry_test ile ölçüldü:
  - yürürken 0 taşma;
  - düz koşuda ~3-4 sn'de bir taşma.
- Tehlikesiz görev sıkıcıdır, sonuçsuz tehlike de öyle. 30O'da merdiven ve yaralı taşırken ok yağar: kızaran yere
  düşer, isabet sendeletir, yavaşlatır.
- Anlatılan iş elde görünür:
  - 29'da ip bıçakla kesilir;
  - 10B'de barut torbası ve meşale görünür;
  - 28O'da kazık tokmakla üç vuruşta çakılır;
  - 30O'da yağı döken savunucu kılıcını çekip ilk rakip olur.
- Bir dize değiştirme betiğinde yeni metin satır sonuyla bitmezse sonraki satır yorumun içine kayar. 22'de
  "_chute_barrel = Node3D.new()" yorumun içinde kaldı; tek bölüm koşusu SCRIPT ERROR verdi. Değişiklikten sonra o
  bölüm mutlaka bir kez koşturulur.
- Anlatılan alet elde görünmeli, verilen eşya karşıya gitmeli (v0.99.92):
  - 0'da ok demetleri teslimde elden siliniyordu; artık gedikteki savunucunun göğsüne uzanır, sonra kaybolur;
  - 30'da merdiven itmek çatallı sırıkla, 21'de kâse elden yere, 5'te bant elde, 18'de tahta tokmakla
    (Stage.hammer_swings);
  - 21O'da "destek koy" tek tuştu; artık direk yığından taşınır (Carry), kazı yüzüne dikilir.
- Bir sahnenin bir dalını düzeltmek, aynı sahnenin öteki dallarını kurtarmaz. 0.99.89'da Urban'ı Tolga'nın yanına
  getirdik ama fitil dallarında Tolga topun yanına yürüyor, Urban eski yerde kalıyordu; CI'da (çakmak dalı)
  kamp eşyasının ardından konuştu (VISAUDIT meshhidden). Yerelde yalnız varsayılan koşu geçmişti; ulighter dalında
  da aynı sorun vardı. Konuşan biri yürüyen oyuncudan geri kalıyorsa repliğin önüne
  Stage.approach + Stage.settle konur; bir bölüme dokunduktan sonra o bölümün bütün varyantları koşturulur
  (tests/run_tests.sh'taki satırlar, quick.txt'teki tek satır değil).
- Gösterilen eşya el hareketini yutar (v0.99.93). show_prop eldeki eşyayı cebe indirir; hand_gesture ise görünür bir
  el ister. 8'de önce kart gösterilip sonra "ear" çağrılıyordu: el gizli olduğu için hareket hiç oynamadı, arama elde
  hiçbir şey yokken sürdü. Artık tezgâhtaki ahize kalkar ("handset" prop'u kulakta, ekranın sağ kenarında), arama
  bitince drop_prop ile yerine iner. Bir eylemin "görünür" kanıtı el hareketine değil, elde görülen nesneye bağlanmalı.
- Eylem anı gösterilmeli, sonuç değil: 36B'de E'ye basınca kalkan kendiliğinden yanıyordu (meşale artık uzanır),
  29'da kova ateşe varınca kayboluyordu (artık öne eğilip boşalır), 39O'da sancak demetten eksilip kapıda beliriyordu
  (artık demetten çekilip halkaya uzanır), 24'te sendeleme yalnız ekran sarsıntısıydı (Tolga yalpalar, ikona sallanır).
- Hızlı takım (CI) her bölümün yalnız ana koşusunu oynatır; dokunulan bölümlerin öteki varyantları yerelde ayrıca
  koşturulmalı (v0.99.93'te 89 ek koşu). Bulunanlar:
  - 20 "hit": hücum başlarken Giustiniani gedikte sendeleyen Tolga'nın arkasından bağırıyordu, tüfeği de arkadan
    uzatıyordu. Artık Tolga komutana döner; tüfeği veren önce yanına gelir.
  - 20O "hot_tape": 0.99.90'da bant için namluya yürütülen Tolga, namlunun öbür yanındaki Urban'ı göremiyordu. Bant
    sarılınca Tolga namlunun kuyruğuna çekilir. Oyuncuyu bir yere yürütmek, oradan kimin görüneceğini de değiştirir.
  - 26O (CI, 0.99.92): Kadri 6 m öteden konuşurken dalganın askerleri aradan geçti (VISAUDIT personhidden). Konuşmadan
    önce tek seferlik Unclip.clear_line yetmez: yürüyen kalabalık bir kare sonra çizgiye girer. Konuşan yanına gelir.
- Fragman önizlemesi bir denetimdir (v0.99.94). Hissiyat fragmanının (tools/trailer/montage.gd set=feel) karelerinde,
  bütün testlerden geçmiş üç hata göründü:
  - 30: ilk merdivende sırıkla iterken kumanda sağ elde kalıyordu. Sırık düğümü yeni oluşturulunca görünür doğar;
    "if not _pole.visible:" ile kurulan ilk-gösterim dalı (eli boşalt, sol el sırıkta) ilk itişte hiç çalışmadı.
    Görünürlükle "ilk kez mi" anlamak için yeni düğüm gizli kurulur.
  - 30O: yaralıyı taşırken sol el ekranın ortasında havada duruyordu. Kaldırırken çağrılan reach_grab hiç
    bırakılmamıştı; _grab, free_hold'dan önce geldiği için el yükü değil uzanılan noktayı tuttu. Artık yeni bir
    free_hold süren uzanmayı bırakır; 1 (kumanda), 8 (çifte) ve 35O'da (ip) da bırakma eksikti. Bölüm sonu denetimi
    (Hud._held_audit) bırakılmayan uzanmayı "HELDAUDIT … free_hand_grab" diye yakalar.
  - 30O kulesi: tüfekçi nişan alırken kamera yere bakıyordu; Tolga artık önce namluya döner.
  Testler oyunun kurallarını denetler; "ekranda ne görünüyor" sorusunu en iyi gerçek kareler yanıtlar.
- Melee._arm_audit yerde yatan oyuncuyu (donmuş ve göz hizası düşük: 30O kayıp dalında surdan düşüp bacağı kırılan
  Tolga) saymaz; 30O "lose" ve 26 "hold_lose"daki seyrek ARMAUDIT buydu.
- Seyir sahnesine iş (v0.99.95). Hissiyat denetiminin "büyük önerileri":
  - 26: Giustiniani'yi iki savunucu taşırken Tolga bakıyordu. Artık ayak ucundan Tolga tutar (Chapter26._carry_giust):
    oyuncu yürür, gövde önünde gecikmeyle döner; koşmak ya da sert dönmek yarayı sarsar (gösterge, inleme, sendeleme).
  - 19: zincirden kaçış seyirdi. Tolga yelken halatını tutar (A/D, rüzgâr döner); çırpınan yelken gemiyi yavaşlatır,
    devriyeden önce iki çırpınma devriyenin şüphesini artırır (_suspicion).
  - 12B: sonda meşaleleri görünmez bir nöbetçi yakıyordu; çakmağı olan Tolga sur yolunda yürüyüp kendisi yakar.
    Yerçekimi kapalı bölümde oyuncu serbest bırakılınca sur yolunun dikdörtgeninde tutulur (iç kenar boşluk).
  - 14: rapor kendiliğinden diziliyordu; artık oyuncu tuşlara basarak yazar (Hud.typewriter_keys), mührü E ile basar.
    Dokunulmazsa kendisi yavaşça devam eder: etkileşim hiçbir zaman ilerlemeyi kilitlememeli.
- Melee._arm_audit iki eli yükteyken (Player._hands_busy) saymaz: 26 kayıp dalında yaralıyı taşıyan Tolga'nın
  yanından geçen asker "silahsız" hatası veriyordu.
- Zaman Bürosu baştan (v0.99.96). "Nihat'ın Büro anları en sıkıcı bölümlerden; insanlar gezmek istemeli, pencere
  manzarası kötü." Büro beş ajana bölündü (ofis, koridor canlılığı, iki oda grubu, pencere gölgelendiricisi); hepsine
  aynı kısıt listesi verildi: bölümlerin dokunduğu sabitler, kimlikler, boş kalması gereken duvar parçaları
  (13'ün 1492 kapısı, 17'nin pano yeri, 26'nın koridoru, 14'ün bekleme alanı). Kısıt listesi olmadan paralel inşa,
  bölümleri sessizce bozar.
  - Sabit 15 bakış açısından kare (tests/_tmp/bureau_shot) her turda çekildi, Haiku inceledi. Gerçek bulgular:
    kirişin arkasında kalan depo tabelası, düz beyaz kutu gibi duran kâğıt kuleleri, boş siyah çerçeveler, koridordan
    görünen karanlık atrium. İnceleyicinin bulgusu kendi gözle doğrulanmadan uygulanmaz (yarısı abartı ya da yanlıştı).
  - Bölüm 3, Büro nesnesiyle etkileşimden sonra kendi _on_focus'unu çağırıp istemi siliyordu (bilmediği kimlik).
    Bölümden bağımsız nesneler, işlenen etkileşimden sonra istemi kendisi yeniden kurar (Bureau._on_interacted).
  - Görsel değişince ona dair replik de değişir: pencere repliği "hiçlik" diyordu, pencerede artık çağlar akıyor.
  - Gezmeye davet olmadan kimse gezmez: Müfide brifingden sonra beş kayıp saniyeyi söyler (D3_M_SECONDS); saniyeler
    koridordaki panoda sayılır, beşincisi müdür kapısının altındaki ışığı kalıcı yakar.
  - Maliyet: ağ örgüsü 458 → 1365, ışık 7 → 21. Uyumluluk çiziciminde her ışık değdiği her nesneye ek geçiştir.
    Küçük parçalara görünürlük menzili (Bureau._lod_pass: 0,35 m altı 14 m, 1,2 m altı 30 m, küçük yazı 16 m), kısa
    menzilli ışıklara uzaklıkla sönme; masa lambaları gerçek ışık yerine parıltı dörtgeni. Oda bakışlarında FPS ~2 kat.
    Ağları birleştirmek daha çok kazandırırdı ama tween'le oynayan parçaları (düşen kâğıt, kayan çekmece) dondurur.
  - voice_map, Büro'nun _say(anahtar, sn, konuşan) çağrısını tanımıyordu: [konuşan, anahtar] çiftlerinden sabit bir
    tablo (_BUR_VOICE) eklendi. Yeni bir söyleme yardımcısı yazılınca seslendirme haritasının onu görüp görmediğine bak.
- Bekleme salonunda tarihî figürler ve "İstanbul" (v0.99.97). Kullanıcı: "1453'te İstanbul kelimesi yok; Tolga
  söyleyince 'o ne' desinler." Araştırma bunu yarı doğru çıkardı: ad 10. yüzyıldan beri Arapça ve Ermenice
  kaynaklarda geçer (Rumca "is tin Polin", "Şehre"); Bizanslı için bir ad değil, "Şehre" demektir, şehre yalnızca
  "Şehir" (hē Polis) derler. Türkler sözden ad yapmıştır; Osmanlı resmî dili Kostantiniyye'dir; tek resmî ad 1930
  (posta kanunu). Kullanıcının fikri doğru tarihle daha komik oldu: Niko "İs-tin-polin? 'Şehre' mi?" der (4B).
  Aynı taramada 34O'da Fatih'in ve Macar Urban'ın "İstanbul" demesi düzeltildi (Kostantiniyye, Konstantinopolis);
  Edirneli kadın halk ağzıyla İstanbul der. İstek bir varsayım taşıyorsa önce varsayımı doğrula.
  - Figür şakaları doğrulanabilir gerçeklere dayanır (Kleopatra Ay'a inişe piramitten yakın; Napolyon ~1,69 m;
    Shakespeare'in altı ayrı imzası; Einstein'ın Bern patent ofisi; Sezar'ın Yunanca son sözü). Hitler yalnız alay
    konusudur; hiçbir simge (kol bandı, gamalı haç) yok.
  - Person yüzü +z'ye bakar; render'da arkadan görünen figür yanlış dönmüş demek değildir, önce kamerayı kontrol et.
  - queue_free kare sonunda siler: 15'te Büro silinip aynı karede Pazartesi sahnesi kurulunca, bekleme salonundaki
    Hitler bir karelik Pazartesi duvarının içinde kaldı (VISAUDIT insolid). Bir sahneyi söküp yerine başkasını aynı
    karede kuran yerde önce ağaçtan çıkar (remove_child), sonra queue_free (3: garaj, 13, 15).
- CI 0.99.96 kırmızı: PORTRAITCHECK, yeni Büro memurlarının (Cemal, Zeki, Necmi, Sabri, Hatice, Nuran) konuşma
  portresi için görünüşü tanımsız (PortraitLooks.LOOKS). Yerelde yalnız bölüm koşularını çalıştırmıştım; run_tests.sh
  bölüm dışında yirmi denetim sahnesi daha koşar (portre, kamera, UI sığma, rota, harita...). Yeni konuşmacı ekleyen
  her sürümde tests/portrait_check.tscn ve diğer denetim sahneleri de yerelde koşulur (v0.99.98).
  - Figür başlıkları (iki köşeli şapka, defne, bere, Moğol başlığı, taç bandı) Person'a şapka türü olarak taşındı;
    Büro'da ve konuşma kartının portresinde aynı görünürler. Bant türü şapkalar (laurel, uraeus) saçı da çizer.
- Figürler odalara (v0.99.99). Kullanıcı: "dar bir alanda sıraya dizilmişler, pek olmamış; yeni odalara koysaydın."
  Tek sıra hem göze sıkıcı hem de yeni odaları boş bıraktı. Her figür bir odaya ve oraya uyan bir işe: Napolyon
  sandalyenin üstünde (boy şakasıyla), Hitler köşede yüzü duvara, Sezar ile Shakespeare çay ocağında, Kolomb Kayıp
  Zaman Bürosu'nda, Kleopatra şikâyet masasında, Einstein sarkacın, Leonardo dişlilerin başında, Kanuni Yönetmelik
  duvarında. Yer değişince replik de değişir (yedi replik yeniden yazıldı).
  - "O hayalet gibi duranlar ne?" Açıklama isteyen şey okunmuyor demektir: yarı saydam çağ hayaletleri yer tutucu
    gibi duruyordu; gerçek, oturan insanlar oldular (senatör, lejyoner, yeniçeri, 1920'ler, Bizanslı, astronot).
  - Oturan kişinin dizleri ~0,5 m öne uzanır: köşeye bakan oturan figür duvarın içine giriyordu; baktığı yönde
    duvardan en az 0,9 m.
  - Üçüncü konuşmaya saklanan atışmayı kimse görmedi ("hani Napolyon'la konuşacaktı"): atışma ikinci konuşmada ve iki
    taraftan da başlar; konuşanlar birbirine döner (Bureau._fg_seq dördüncü öğe).
  - "var g := f[2] + Vector3(...)" (tipsiz dizi öğesi) bütün betik zincirini düşürdü; xvfb'li kare koşusu çıktısız
    asılı kaldı. Kare koşusunun çıktısında da SCRIPT ERROR / Parse Error aranır.
  - "Hep aynı replikleri söylemeyecekler, değil mi? Büro'ya 2-3 kez gidiyoruz." Büro'ya üç ayrı zamanda gelinir
    (Bölüm 3; 13-14; 15 ve sonrası). Her figüre sonraki iki ziyaret için ikişer replik (52 replik): önce o ziyaretin
    yenileri, sonra eskiler (Bureau._fg_tier, _fg_lines). Replikler birbirine ve hikâyeye bağlanır (robot Hitler'e
    beklemeyi öğretir, Cengiz Han Kanuni'yle sırayı tartışır, rehberin "Pazartesi Toplantıları" turu).
- Titreyen kenarlar (v0.99.100). Kullanıcı: "duvar köşeleri, kenarları yanıp sönüyor; açı değiştikçe farklı
  görüyorum" ve "her yerde var bu ışıkların oynaması". Aynı düzlemde, aynı yöne bakan iki farklı renkli yüz derinlik
  tamponunda yarışır (z-fighting); açı değişince kazanan değişir. 1250 parçalık bir sahnede kod okuyarak bulunmaz:
  tests/_tmp/zfight.gd eksene hizalı her kutu çiftini tarar (ortak düzlem, iki eksende >1 cm örtüşme, yüzün 1 cm
  önü başka bir katının içinde değilse görünür). İlk tarama 156 görünür çift: oda duvarlarının uçları koridor
  duvarının yüzünde, kapı kasaları, koridor tavanı ile atrium lentosu, Yönetmelik panosu ile lambri.
  - Tek tek elle düzeltmek yerine Bureau._defight kurulumdan sonra aynı taramayı yapıp düzeltir: uç (yüz normali
    kutunun en uzun ekseninde) 8 mm kısalır; iki geniş yüzde küçük olan 8 mm öne uzar, büyük yapı yerinde kalır;
    QuadMesh baktığı yöne kayar. Yalnız o yüz oynar: bütün kutuyu kaydırmak karşı yüzü başka bir yüzle çakıştırdı
    (230 → 121 → 53). Bir düzeltme yenisini doğurabilir; oynayanlar ve komşuları yeniden taranır (en çok 5 tur).
    Sonuç 0 çift, kurulum +~0,1 sn (koridor z'de 84 m: x'e göre süpürme her şeyi komşu sayıyordu; z'ye göre süpürme
    ve 1 m'lik z kovaları).
  - Denetim ile düzeltici aynı tanımı kullanmalı: düzeltici yalnız material_override'a bakıp yüzey malzemeli
    duvarları "aynı renk" sayarak atladı, denetim saydı.
  - Görünmezlik tek noktayla yoklanmaz: ortadaki eşya (1969 nişinin ay tozu) ışık lekesinin ortasını örter, kenarlar
    yine titrer. Ortası ve dört yanı yoklanır.
- Cam ve pencere (v0.99.100). "Dibine giriyoruz, dışarı atlayabiliyoruz." Görsel cam çarpışma değildir: atrium
  camına görünmez bir çarpışma kutusu, cama da parlama lekeleri (yaklaşınca camın orada olduğu görünür); koridor
  sonundaki pencerenin önüne pirinç korkuluk ve çarpışma.
- Aralık kapının arkası düz duvarsa kapı sahte görünür ("kapılar açık gibi ama arkasında duvar var"). Her kapı
  0,8 m derinliğinde bir niş: zemin, tavan, yan duvarlar, arka yüzde o çağın zaman penceresi ve çağa uygun eşyalar.
  Nihat her yıl için 3-4 ayrı replik söyler, sırayla (49 replik); tek replik ikinci kapıda eskir.
- Yerleşim: Başdenetçi koridorun ortasındaydı, kendi odasına geçti; Cemal duvara bakıp oturuyordu, koridora bakan
  bir kayıt masası aldı. İsim kartları gövdeye giriyordu: kart göğüs yüzeyinin önünde (z 0,27; pelerinli figürde
  0,3). Bekleme salonunun sıraları girişe arkasını dönüyordu, oturanların yalnız sırtı görünüyordu: sıralar girişe
  döndü, LED ekran karşı duvara geçti. Hayaletlerin yerine yedi ünlü oturuyor (Marco Polo, Galileo, Marie Curie,
  Mozart, Mimar Sinan, Nasreddin Hoca, Gagarin); hepsinin PortraitLooks görünüşü var (portrait_check).
  - İki Haiku ajanı son kareleri inceledi; doğrulanan bulgular: oturan figürün isim kartı çenesindeydi (kart kişiye
    takılıydı, oturunca gövde 0,22 m çöker; kart artık gövdeye takılı), Sabri'nin gazetesi yakından boş bir kutuydu
    (başlık, manşet, sütunlar), ofis tavanında kirişlerin gölgesi testere dişi gibi tırtıklıydı (lamba kirişlerin
    altında; kirişler gölge atmaz), koridor sonu penceresinin köşelerindeki basamaklı duvar parçaları manzaraya yama
    gibi biniyordu (düz pirinç kasa, köşelerde kavis). Ajan bulgusu önce kareye bakılarak doğrulanır: "ışık
    şeridi", "uçan halka" gibi bulguların bir kısmı kasıtlı (sarkaç, zaman penceresi gölgelendiricisi).
- "İsim kartından isimler taşmış." Kart 0,15 m, yazı sabit boyda: "Marco Polo", "Leonardo da Vinci" kartın dışına
  çıkıyordu. Kartın yazısı kart genişliğine sığdırılır (Props.label max_width). Kartı ya da tabelayı çizen her yerde
  yazının en uzun ismiyle sığdığı kontrol edilir; render'da kısa isimler ("Curie") sorunu göstermez.
- Odaya taşınan konuşmacı, onu eski yerinde varsayan sahneleri bozar: Müfide masasıyla doğudaki odaya geçince
  3'ün testi oyuncuyu eski hesapla (Müfide'nin 1,6 m "önü") duvarın içine koydu, 26'nın alarmında Müfide duvarın
  ardından bağırdı (VISAUDIT). Yer değiştiren her karakter için grep: konumunu kullanan bütün bölümler (Bureau.
  VISITOR_POS; 26'da alarmda koridora çıkar).
- "Nihat'ın şapkasını astığı tahta şey çok kötü, şapka ceket havada duruyor." Palto direkten 5 cm açıkta düz bir
  kutuydu, şapka direğin tepesinde. Asılı bir şey asıldığı yere değmeli: palto yakasından kancaya asılı, eteği
  direğe yaslanır (yassı koni: yakada dar, etekte geniş); fötrün tepeliği kancanın ucuna geçer; şemsiye direğe yaslı.
  Yakın plan karesi (tests/_tmp/bureau_shot.gd 36-38) olmadan "havada" olduğu görülmüyordu.
- 27: Galata'da yürüyen kalabalık (Person._clear_way) tezgâh başındaki balıkçıyı itip tezgâhın köşesine soktu
  (insolid). Yerinde durması gereken konuşmacılar "no_yield".

## v0.99.101 — Büro'nun dünya tarihi, kendi aralarında konuşan figürler, uzaktaki parçaları çizmemek

- Betikle dosya yeniden yazarken bitiş işaretini benzersiz seçin: `_BUR_VOICE` tablosunu yeniden üreten betik tablonun
  sonunu `s.index("\n]\n")` ile aradı; eski tablo `...]]` ile aynı satırda bittiği için bir sonraki dizinin (_FG) sonunu
  buldu ve bureau.gd'nin ~3.200 satırını sildi. Son commit'teki sürümden yeniden kuruldu. Kural: yazmadan önce satır
  sayısı farkını kontrol et (beklenmedik büyük fark = dur), değiştirilecek bölgenin başını VE sonunu birlikte doğrula.
- Duvara asılan levha duvarın iç yüzüne konmalı, ortasına değil: "Ceza köşesi" levhası x -8,66'daydı, duvar -8,7..-8,5;
  levha duvarın içinde kalıp hiç görünmüyordu. Duvarın kalınlığını hesaba kat (iç yüz = merkez ± kalınlık/2).
- Konuşuyor gibi duran ama sesi olmayan figür boş vaattir: Büro'da gruplar oyuncu ~6,5 m yaklaşınca kendi aralarında
  atışır (3B ses, baş üstünde balon, konuşan karşısındakine döner); konuşma kutusu açılınca, figürle konuşulunca ya da
  uzaklaşınca keser. Test botunda kapalı (bot konuşma beklemesin).
- Kare yükü ölçümü: `RINFO=1 ... --hitchaudit` iki saniyede bir çizim çağrısı, kameradaki nesne ve üçgen sayısını basar
  (Xvfb'de yazılım çizimiyle kare süresi anlamsız ama sayılar doğru). `RINFO=noshadow` güneş gölgesini kapatıp farkı
  gösterir. Bölüm 2 (gemiler karadan): kare başına ~10.900 çizim, 8,4 milyon üçgen; gölge payı yalnız ~%20, asıl yük
  görünme mesafesi olmayan binlerce parça.
- Props.cull_small (her bölümde sahne kurulunca, Hud): küçük parça gölge düşürmez ve 40 m, orta boy 90/200/400 m ötede
  çizilmez (kalite ayarıyla ölçeklenir); karakterlerin gölgesine dokunulmaz, yalnız göz/düğme 25 m, gövde 160 m ötede
  çizilmez. Props.bake_static: durağan dekoru malzeme ayarına göre gruplayıp tek ağ örgüsünde birleştirir (renk köşe
  rengine yazılır, dış hat korunur); dönen (ırgat), gizlenip açılan, çarpışması mesh'in altında olan ve karakterler
  birleşmez. Bölüm 2: 10.900 → 7.200 çizim (başlangıç), 28O: 4.800 → 3.600.
- Seslendirme kotası bitmeden önce ölç: yeni 119 replik TR+EN ~17.900 karakter, kalan kota ~5.300. Öncelik oyuncunun
  duyacağı yeni sistemde (atışmalar) ve metni değişmiş repliklerde: eski ses yeni metni okumaz, eski EN sesleri silindi
  (yanlış ses, sessizlikten kötü).
- Elde tutulan eşya tutana bağlanmalı: Sabri'nin gazetesi dünyaya ayrı konmuştu; Person._ambient_chat onu yandaki
  Kolomb'a döndürünce gazete başının arkasında havada kaldı (oyuncu fotoğrafı). Gazete artık Sabri'nin çocuğu, eller
  "hold_paper" duruşunda. Yerinde sahne kuran figüre "no_chat".
- Sessiz ortam sohbeti (_ambient_chat) yakından bakınca "konuşuyorlar ama ses yok" demek: Büro figürlerinde kapalı,
  konuşma yalnız sesli atışmada. Primitiflerden kukla (uyuyan memur) karakterlerin yanında kötü durur: Person + "doze".
- Birleştirmeden (bake_static) sonra o sahnenin bütün varyantları koşulmalı: Bölüm 2'nin deniz dibini birleştirmek
  yüzerek kıyıya çıkma botunu (--autotest=swimshore) zaman aşımına soktu; görünümde fark yoktu. İkiye bölerek bulundu
  (yalnız birleştirme kapalı: geçti), deniz dibi birleştirilmiyor.
- Kendi karene "olmuş" deme (v0.99.102): uyuyan memurun ilk düzeltmesi karede de kötüydü (tabure arkada kalmış,
  dizler masanın içinde, masa koyu bir sandık); kullanıcı aynı kareyi gösterip sordu. Gövde ayaktaki noktadan döndüğü
  için öne yatınca tabureden kayıyordu: yatma kalça (0,69 m) çevresinde (gövdeyi geri ve yukarı kaydırarak). Masa
  ayaklı, diz boşluğu açık; çarpışma görünmez kutu. Kareyi bakarak değerlendir: oturan tabureye değiyor mu, masa
  masaya benziyor mu, yanında başka biri dibinde mi duruyor.
- v0.99.103: yerleşim denetiminin kalan bulguları tek tek açıldı. Gerçek olanlar: Bölüm 22'de kalas köprünün
  iskelesindeki çaprazlar sabit 3 m'ydi, iki kuşak ve dikme arası ~3,5 m: iki ucu havadaydı (uzunluk artık aradaki
  mesafeden hesaplanıyor); nalbur raf tabelaları rafın 10 cm üstünde havadaydı (iki dikme); "1453 µF" etiketi
  kondansatörün çapından genişti (iki satır). Yanlış alarmlar: uçuştaki oklar (26O, 30, 30O; anlık karede havada),
  tekerlekli kalkanın kalasları (tekerlek yere değer), 6 cm'lik kamp ateşi farkı. Denetimin hareketli süzgecine
  "fırlatılan" (ok, taş) da eklenmeli.
- İngilizce seslendirme kadrosunda (cast_en.json) yeni konuşmacılar eksik kalabilir: Necmi ve Sabri Türkçede vardı,
  İngilizcede yoktu (same_as ile benzer karaktere bağlandı). Ses üretmeden önce iki kadroyu da yeni konuşmacılar için
  karşılaştır.
- v0.99.104: oturan/yatan insan figürü (uyuyan memur) iki denemede de iyi görünmedi; sahibi "silip başka bir şey
  koyalım" dedi. Eşya, insan figüründen çok daha kolay temiz görünür: yerine taşan itiraz kutusu (dilekçeler
  yarıktan taşar, yere dökülür) ve Nihat'ın okuduğu dört dilekçe. Salonun neden ilerlemediğini de anlatır.
- v0.99.105: sohbet sürekli olunca nadir pozlar sık görünür. Oturan figürün konuşma jestlerinden biri kolu dümdüz
  sarkıtıyordu: eli koltuğa, yandaki koltuğa ya da yanındakine giriyordu (kullanıcı: "bankların içinden el kol
  geçiyor"). Oturanlarda jest artık dizlerin üstünde ve gövdeye yakın (Rig.SEATED). Duruş tutan etkinlikler
  (eller arkada, sandalyeye ters) konuşurken _activity'den false dönünce genel jest kolları ele geçiriyordu: Hitler
  konuşunca kolları yine duvara gidiyordu. Konuşurken de yalnız baş oynar (_hold_head). Ders: konuşan figürü
  konuşurken çek (talking=true, birkaç farklı anda üç kare); boştaki kare jesti göstermez.
- Yeni figür yerleştirirken odanın geometrisine bak: Diyojen çekmece duvarının arkasına, Sokrates kayan merdivenin
  rayına konmuştu (merdiven z -16 → -22 gidip geliyor). Hareketli eşyaların yolunu da engel say. Bekleme salonunun
  sırtlığı sıra boyunca tek parçaydı: ters oturan Nasreddin'in bacakları içinden geçiyordu (artık ayrı, dar sırtlık
  ve "sit_astride").
- Seslendirme listesinde sesi olmayan konuşmacı ('?' gibi) tek replikte bütün işi KeyError ile durdurur: listeyi
  üretirken her konuşmacıyı resolve() ile çöz, voice_id yoksa listeye alma.
- v0.99.106: CI'da Bölüm 3 WARN_FLY_ITEM (şapka 2,3 m): testte oyuncu tezgâha ışınlanıp hemen bir adım atıyor,
  denetim şapkanın hedefini kameradan ölçüyordu. Kamera ara değerlemesi (1,5 m'den kısa adımda) son iki fizik
  adımı arasında kaldığından yavaş makinede kamera gövdenin ~1 m gerisindeydi; yerelde ölçüm 1,26 m, yeniden
  üretilemedi. Elden ele/başa geçen eşyanın hedefi gövdeden (göz yüksekliği) hesaplanır, kameradan değil.
- v0.99.107 açılış sahnesi (Bölüm 0) "acayip kasıyor": karede 16.900 çizim, 17 milyon üçgen. Tahmin değil ölçüm:
  - Sahne ağacından tahmin (görüş konisi + mesafe) ~2.100 çizim diyordu, çizici 16.900 sayıyordu. Kalabalığa gölge
    kopyası, yakın mesafeyi 150 → 55 m indirmek: ikisi de ölçümü değiştirmedi (geri alındı). ArrayMesh.shadow_mesh
    Compatibility çizicide çöküyor.
  - Doğru yöntem: görüntülü koşuda büyük düğümleri tek tek gizleyip Viewport.get_render_info farkına bakmak
    (tests/_tmp/bisect_probe). Sonuç: surun dışındaki ordu (SiegeField) 4,7 M üçgen, saldırı kalabalığı 4.450 çizim,
    gölge geçişi ~6 M üçgen.
  - Çözüm: sur gövdeleri örtücü (Props.occluder, BoxOccluder3D, kenarlardan 35 cm içeride; occlusion culling açık),
    gece ay gölgesi 60 → 35 m. Karede 10.300 çizim, 12 M üçgen (%37 az). Kalan: saldırı kalabalığı.
- Yeni oyuncu ilk sahnede ne yapacağını anlamıyordu: kontrol satırı Bölüm 1'deydi, ilk sahnede (0) hiç yoktu; ilk söz
  görevi değil gözcünün "Davul sesi!"ydi, talimat 3,4 sn sonra geliyordu. İlk sahne oyunun öğreticisidir: kontroller
  ilk adıma kadar ortada, ilk söz görev, oyuncu takılırsa talimat yinelenir.
- v0.99.108 ilk 15 dakika incelemesi (1 Opus eleştirmen + 3 Sonnet bölüm denetçisi; yazan ile denetleyen ayrı model).
  Araç: `--flowtrace` (tests/flow_trace.gd, PACE ile): her replik, hedef, istem ve oyuncunun donuk/serbest süreleri zaman
  damgasıyla. Bulgu: ilk 3 dakikada oyuncunun elinde ~25 sn kontrol vardı; oyun tuşları gösterip geri alıyordu
  (Bölüm 1 yatak odası 40 sn, garaja varış 85 sn, Bölüm 2 girişi 33 sn, Bölüm 3 dosyadan sonra 31 sn girdisiz).
  - Replik kesmeden çözüm: konuşma oyuncu serbestken akar (hud.say_chain); "dinle" de bir hedeftir (serbest oyuncu
    hedefsiz kalmaz: WARN_FREE_NO_OBJECTIVE).
  - Söylenen ile yapılabilen çelişmesin: Hikmet "hele bir yaklaş" derken oyuncu donuktu; artık yürünür.
  - Boş hedef öğretir ki hedefler önemsiz: "Zamanatör'e yaklaş" tek adımda bitiyor, ardından 28 sn donuk konuşma geliyordu.
  - Hedef neyi denetliyorsa onu söylesin: "paneline yılı gir" → "1453 yılını gir". Tuşu söylemeyen replik ("düğmeyi
    basılı tut") ekranda tuşuyla ve sonucuyla desteklenir.
  - Geri dönüşsüz adım onay ister: çanta beşinci eşyada bir sonraki karede kilitleniyordu ("5/5" hiç görünmüyordu);
    artık "Hazırım" denene kadar değiştirilebilir. Sorgu istemi geride kalacak ipucu sayısını söyler.
  - İşaretçi küçük odada işe yaramaz: 4 m'lik gizleme mesafesi 8×6 m garajda bütün hedefleri saklıyordu
    (hud.marker.hide_near). Replik açıkken de gizleniyordu: oyuncu serbestse artık görünür.
  - Zamanlayıcı oyuncu donukken işlemez (Bölüm 3 asansör sayacı: sürenin %40'ı geçilemeyen repliklerde gidiyordu).
  - İlk engel kontrolden hemen sonra gelmez: Bölüm 2'nin ilk halatı 0,8 sn sonraydı. Taşırken ölçüldü: kızağın s≈23,5
    ek yeri oyuncuyu 0,2 sn havalandırıyor ve bu "halatı aştı" sayılıyordu (artık en az 0,3 sn havada olmak gerek).
  - Ajan önerisi koda karşı sınanır: "kayık dalma uyarısı daha erken çıksın" önerisi uygulanmadı; uyarı geçerli dalış
    penceresine bağlı, erken çıkarsa dalış kayık gelmeden biter.
- Çizim bütçesi: tests/perf_run.sh + tools/perf_report.py → docs/PERF.md (sahne başına çizim, üçgen, gölge payı).
- v0.99.109 (sahibinin onayıyla): Bölüm 3'te Nihat kendini tanıtır (D3_N_03/04 yeniden yazıldı ve seslendirildi; karakter
  değişimi yalnız bölüm kartındaydı), eksik iz de kanıt sayılır (2/3 ve koli bandı: sorgudaki kanıt tekme hologramına
  dayanıyor, o yüzden koli bandı şart), "beş kayıp saniye" daveti Saniye'yle ikinci konuşmada, "deneyelim" daveti
  kaldırıldı. Ders: ödülü gevşetirken ödülün dayandığı sahneye bak (hangi ipucu hangi repliği besliyor).
  Seslendirilmiş replik uzarsa donuk süre de uzar: yeni D3_N_04 oyuncu serbestken çalar.
- docs/EGLENCE.md niyet sütunu artık "(taslak)" önerilerle dolu (Opus, kod ve senaryo başlıklarından); sahibi onaylar.
- v0.99.110, akış incelemesinin bütün oyuna yayılması (Bölüm 4-14; 10 grup denetçi, grup başına bir rapor):
  - Açılan yolun işareti o yolda kalır: Bölüm 6'da "A: Kadri ✓" bitti sanılıyordu, işaret başka kapıya kayıyordu; oysa
    fesi değiştirip aynı kişiyle bir kez daha konuşmak gerekiyordu. "✓" yerine ne eksikse o yazılır.
  - Şartı tutmayan konuşma menü açmaz, repliğini bir kez söyler (fes repliği iki kez, arada boş bir eşya menüsü).
  - Sinematik HUD'da serbest iş varsa `hud.marker_in_cinematic = true` (12b meşaleleri: bölümün tek işi işaretsizdi).
  - Sıcak-soğuk gösterge başlangıç uzaklığını kapsamalı (Bölüm 11: 47 m'den başlayıp 45 m menzille 0 gösteriyordu);
    yön vermeyen gösterge bir süre sonra işaretle desteklenir.
  - Süre sayacı `_busy` iken işlemez (10g çanı, 8 çay molası): Bölüm 3 asansöründeki dersin aynısı, üç bölümde daha vardı.
  - Söz ile gösterge aynı anı göstermeli (10b: "kalıp dolunca dur" denirken kalıp kırmızının sonunda doluyordu).
  - Süreli çubukta ilk yarım saniye tuş sayılmaz: replik geçme tuşu ile durdurma tuşu aynı (10z).
  - Yapılamayan iş listede "✗" ve işaretsiz (10h: çantada bant yokken gedik işaretliydi).
  - Uygulanmayanlar: oyuncuyu sahne ortasında serbest bırakan öneriler, düşme sınırı ya da sahnelenmiş yürüyüş varsa
    (4b tutulma, 10a Nihat, 10b Fatih); denge değişiklikleri (13 kırmızı düğme penceresi, 10z çubuk hızı) sahibine.
- Yayın denetimi (Opus): ayar ve meta dosyaları kayıtlar gibi yedekli yazılır (`_save_cfg`/`_load_cfg`); eski kayıt olmayan
  sahneyi gösteriyorsa bölümün sahnesine düşülür; paketli oyunda durum kuran test bayrakları kayıt ve başarım yazdırmaz.
  Kalanlar docs/LAUNCH_CHECKLIST.md "0.99.110 denetimi" başlığında. Release bekçisi: GitHub tarafında iş başlamadan düşen
  koşuyu yeniden başlatır, testte düşeni başlatmaz (.github/workflows/release-watchdog.yml).
- Büro yazı denetimi (Sonnet): olgu ve çeviri düzeltmeleri seslendirmeyle birlikte yapılır; tekrar eden espriler ve zayıf
  atışmalar sahibine listelenir, kendiliğinden yeniden yazılmaz.
- v0.99.111, akış incelemesinin ikinci yarısı (Bölüm 15-43o):
  - Donuk oyuncunun E'si etkileşime gitmez (`Player._unhandled_input` donukken döner). Oyuncuyu dondurup "E ile sabitle"
    diyen adım gerçek oyuncuda çalışmaz: 31o'da hasır hiç sabitlenemiyordu. Test botu işlevi doğrudan çağırdığı için
    testler geçiyordu. Donukken beklenen tuş döngüde `Input.is_action_just_pressed` ile okunur. Kural: botun doğrudan
    çağırdığı her adım için "gerçek tuş bu işleve ulaşıyor mu" diye bakılır.
  - Sonsuz bekleyen adım olmaz: 17o'da karanlıktaki gemiyi göremeyen oyuncu için işaret, hatırlatma ya da süre yoktu
    (25 sn'de işaret, 60 sn'de kendiliğinden). 19o'da 12 sn'de işaret.
  - Elde yük varken sıra değişebilir (20: top bir sırayı yıkar, Niko bir sıra getirir): yanlış yük ne teslim
    edilebiliyor ne bırakılabiliyordu. Yanlış yığın baştan geri çevrilir, yanlış teslimde yük yere bırakılır.
  - Hedef, o an yapılabilecek işi gösterir: 26o'da kova boşken "Hasan'a su ver" (önce fıçı), 29'da hep ateş (boşken
    fıçı), 28o'da sıradaki numaralı çukur (en yakın boş çukur), 31o'da "iple indir" (önce kucağa al), 37o'da "bataryaya
    git" (iş zili almak).
  - Uyarı sözü tek başına yetmez: "sipere gir" denirken siper işaretlenir (20, 22o, 26o), uyarı öteki sözleri keser
    (`hud.bark(..., true)`), bir gösterge ötekinin üstüne her karede yazmaz (32o Rum ateşi sayacı ok uyarısını siliyordu).
  - İstem, kuralın tersini söylemez: 25'te "kıpırdama" denirken duran oyuncu yakalanıyordu; 37o'da "kalkanı kaldır,
    ritmi bırakma" denirken kalkan altındaki her vuruş kötü sayılıyordu; 31o'da "E basılı" denirken tuş Boşluk'tu.
  - Oyuncunun elinden bir şey gelmezken ceza yok: 35o'da ip aktarılırken fren tutulamıyor ama ibre kırmızıya girip günü
    kaybettiriyordu; 31o'da kiriş kaldırırken (donuk) köz düşüyordu; 21o'da kaçış, çıkışa sırtı dönük ve duman iki
    saniye uzaktayken başlıyordu.
  - Bekleyen eşzamanlı iş bitmeden kapanış başlamaz (28o: son tokmak, kapanış repliklerinin ortasında oyuncuyu yeniden
    serbest bırakıyordu).
  - Düşülebilen yerde çıkış ya da kurtarma olur (36b korkuluksuz köprü: geri alma; 37o: tırmanma kalastan önce açık).
  - Okunacak kâğıt süreyle değil tuşla geçer (15: on satırlık kâğıt 9 sn sabitti).
  - Uygulanmayanlar (sahibine): açılışları serbest bırakmanın kalanı (19, 20, 20o, 21, 22, 22o, 23, 24o, 25, 26, 27,
    29, 29o, 33o-39o, 41o, 42b: her biri 30-70 sn), 17'nin Büro önsözü, gizli süre ve sayaçlar (39o 180 sn, 43o bahane
    sayacı, 20 gece saati), 33o vinç ve gümrük ipuçları, 34o kızak çocukları.
- v0.99.112, çizim bütçesi (Opus tasarımı: docs/denetim/2026-11/performans_tasarimi.md):
  - Dış çizgi (ters gövde, `next_pass`) her nesneyi ikinci kez çizdiriyordu, gölge ve derinlik geçişlerinde de.
    `depth_draw_mode = DEPTH_DRAW_DISABLED` ile dış çizgi yalnız renk geçişinde kalır: Bölüm 0'da 13.000 → 9.950,
    Bölüm 20'de 10.400 → 8.250 çizim (%17-25 az). Üçgen sayısı değişmedi. Üç bölümde önce/sonra kareler yan yana
    bakıldı (ordugâh gündüz, Büro iç mekân, gece surları): çizgiler yerinde, fark yalnız animasyon zamanlaması.
  - Tahmin ölçümle sınanır: "gizli koşan örneklerini çizme" (her poz ağında yalnız o pozdakiler) tasarımda 1,6-2,3 M
    üçgen kazandıracak diye yazıyordu; uygulandı, RINFO'da fark çıkmadı, geri alındı. Önce `bisect_probe` ile koşanların
    karedeki payı ölçülmeli.
  - Görüntü karşılaştırması için iki koşunun kareleri piksel piksel aynı çıkmaz (sallanan püskül, toz, hologram):
    fark sayısı değil, yan yana bakış karar verir.
- v0.99.113 (iş ajanlara dağıtıldı: 3 Sonnet açılışlar, 1 Opus yayın öncesi kod; yönetmen yalnız birleştirir ve test eder):
  - Açılışlar serbestken: 17 (Büro önsözünün ilk bloğu, ~40 sn), 19, 20, 21, 22, 22o, 23, 24o, 25, 27, 28o, 29o, 33o,
    34o, 37o, 38o, 39o (bölüm başına 12-45 sn). Ortak hedef metni `UI_OBJ_LISTEN_TO` ("Dinle: %s").
  - Atlananlar ve neden: 20o (her atışta oyuncu ışınlanıyor), 26 (komutan oyuncuya yürüyor, replikler sahnelemeyle
    iç içe), 26o (replikten hemen sonra dalga başlıyor), 29 (güvertede düşme riski ve kanca sayacı), 35o (taşkın suyu),
    36b (korkuluksuz köprü), 41o ve 42b (talim oyuncuyu ışınlıyor; `drill.gd` iki bölümü birden etkiler).
  - Serbest bırakınca yan etkiye bak: sözler sürerken tehlike ve sayaç beklemeye alınır (22o yaylım uyarısı, 28o surdan
    düşen gülle `hud.chain_busy()` iken çalışmaz); test botu konuşana dönük tutulur (yoksa VISAUDIT offview).
  - Plan modu alt ajanlara da geçer: plan modundayken başlatılan ajanlar yalnız okur, düzenleyemez.
  - Yayın öncesi: menüde sürüm etiketi, künye sayfası (Godot MIT metni, yazı tipleri, Quaternius, ElevenLabs), odak
    kaybında duraklatma (testte ve başlık akışında kapalı), ana ses kaydırıcısı, tanıtım kartında bir oyundaki bölüm
    sayısı koddan (39: uzun taraf).
  - Açık kalan: ana menü ve duraklatma menüsünün kök sayfaları 720p'de taşıyor (839 ve 909 px); `ui_fit_check` kök
    sayfaları denetlemiyor.
- v0.99.114 (menü, el eşyaları; Sonnet ajanları, performans ölçümü Opus):
  - Menü kök sayfaları 720p'de sığıyor: düğme yazısı 24→20, boşluklar kısıldı, liste odakla kayan `ScrollContainer`
    içinde (ana 839→562, duraklatma 889→605 px). `ui_fit_check` artık kök sayfaları da ölçüyor (`_check_roots`).
  - El eşyaları: `show_prop` türleri "ladle" (10b), "screwdriver" (5), "plank" (10h, çekiçle); 37o kanca atışında
    "throw", kızak çekerken `free_hold` ile ip elde ve ipin ucu ele bağlı; 20'de gülle devirince yük düşüyor
    (`_drop(true)` → `_fall_load`, `transient`).
  - Ajan raporunu dosyayla karşılaştır: ajan "10b'ye kepçe eklendi" dedi, `git diff` içinde 10b yoktu (düzenleme
    yazılmamış). Rapor değil fark okunur.
  - Otomatik test 20'de `knocks=0` veriyor: düşen yük yolu testte çalışmaz, elle bakılmalı.
  - 0.99.113 CI'da düştü (yayınlanmadı): 38o'da iki şehirli zeminin 0,4-0,5 m üstünde (`VISAUDIT float`), yerelde
    çıkmıyordu. Neden: `CityLife._side` (oyuncuya yol verme) kişiyi yolun 1 m yanına kaydırıyor, yüksekliği yoldan
    alıyordu; 1:2 eğimli yamaçta havada kalıyordu. Düzeltme: yürüyenin yüksekliği bastığı noktadan (`_place`),
    `_spot_open` toleransı 0,6 → 0,3 (denetimin 0,35 eşiğinin altında). Denetimden gevşek tolerans = ara sıra düşen test.
  - CI günlüğünü bağlama dökme: `get_job_logs return_content=false` adres verir, `curl` ile indirip `grep` yeter.
- v0.99.115 (iş ajanlara dağıtıldı: Opus İstanbul, Opus performans, Opus sokak etkileşimi, Opus × 3 Bölüm 2,
  Sonnet denetçiler ve rötuşlar; yönetmen birleştirir, test eder, gönderir):
  - Bağımsız denetçi şart: Bölüm 2'de ilk ajan 13 maddeye "düzeldi" dedi; denetçi oynanış karelerinde 2'sini reddetti,
    3'ünü kanıtsız buldu (yakalanma yalnız sondanın kurduğu karede çalışıyordu). Kural: kanıt, sondayla yerleştirilmiş
    yakın plan değil, oynanış sırasında alınmış karedir; ekranlı koşu bitmeden kanıt sayılmaz.
  - Dar bütçe = görünmeyen iş: İstanbul siluetinin ilk turu "≤8 bin üçgen, uzak siluet" tarifiyle ufukta birkaç koyu
    piksel çıkardı. Ölçüt "önce/sonra bir bakışta ayırt edilmeli" olunca iş göründü; bütçe sonradan ölçüldü (24 bin).
  - RINFO çoklu ağ örneklerini saymıyor: kalabalıkların gerçek üçgeni sayacın iki katı (Bölüm 20: 10 M → 20 M).
    `tests/perf_run.sh` artık `RTRI … real=` satırı da basıyor.
  - Karakter ayrıntı katmanı (CharKit LOD) yalnız ekranlı koşuda çalışır; başsız takım ve CI onu sınamaz. Sürümden
    önce birkaç bölüm `xvfb` ile koşulur (1, 3, 6, 24 geçti; 20 ve 26 bu makinede 25 dakikada bitmiyor).
  - Görünüşü değiştiren "düzeltme": üst üste binme ajanı kesişmeyi gidermek için sakalları öne alıp şapka kenarlarını
    küçülttü; ağız ve bıyık kayboldu. Kural: karakter düzeltmesinden sonra önce/sonra yüz paftası; ayırt ediliyorsa
    ya geri al ya da sahibine göster.
  - Tek konuşmacıyla `voice_consistency.py --speaker` tablonun tamamının üstüne yazar; sonra tam koşu gerekir.
  - `get_meta("x", null)` motor hatası basar (varsayılan null = yok sayılır); `has_meta` ile oku.
  - Makine yeniden başlayabilir: kaydedilmemiş iş tek yeniden başlatmada gidebilir. Her ajan turundan sonra
    `wip/…` dalına yedek; uzun iş ilerleme dosyası tutar (`$S/b2/tur3_liste.md` gibi).
- v0.99.116 (acil düzeltme; sahibi okul bilgisayarında "yarat"tan bölüm seçti, siyah ekranda kaldı):
  - Kök neden: odak kaybında duraklatma (`Hud._notification`, `NOTIFICATION_APPLICATION_FOCUS_OUT`) menüyü bildirimin
    yayılması SIRASINDA ekliyordu. Motor yayılma boyunca düğümü ve atalarını çocuk eklemeye kapatır
    (`propagate_notification` → `data.blocked`): `add_child` "Parent node is busy setting up children" ile düşüyor,
    oyun duraklamış, menüsüz ve çıkışsız kalıyordu. Bölüm açılışındaki kararmada bu "siyah ekran" demek. Özellik
    eklendiğinden beri her Alt+Tab'da böyleydi; testler yakalamadı çünkü odak duraklatması testte kapalı.
  - Kural: `_notification` içinde (yayılan bildirimler: odak, kapatma isteği, dil değişimi) ağaca düğüm ekleme;
    işi `call_deferred` ile yayılma bitince yap. Aynı kusur pencere kapatılırken oyun testi gönderim kartında da vardı
    (`GameState._notification` → `quit_game`).
  - "Testte kapalı" olan her özellik ayrı bir denetim sahnesi ister: `tests/focus_check.tscn` bildirimi motorun
    yaptığı gibi kökten yayar, menünün ağaca girdiğine ve "devam"ın oyunu sürdürdüğüne bakar.
  - Oyuncunun `godot.log` dosyasındaki ilk hata satırı çoğu zaman kök nedendir; sondaki "leaked" satırları sonuçtur.
- v0.99.117 (ikinci acil düzeltme; sahibi aynı okul bilgisayarında soğuk açılışın top atışında da dondu):
  - Aynı oturumda iki kez, Alt+Tab yapılmayan anlarda (bölüm açılışı, ara sahne) odak kaybı: o bilgisayarda odak
    kendiliğinden gidip geliyor olabilir (bildirim, sınıf yönetim yazılımı). Odak duraklatması artık 0,4 sn bekler;
    pencere yeniden odaklıysa duraklatmaz. Gerçek Alt+Tab'da pencere odaksız kalır ve menü açılır.
  - Duraklatınca günlüğe `ODAK: pencere odağı kaybedildi` satırı yazılır: bir sonraki `godot.log` nedeni kesin gösterir.
  - Belirti okuma: "dünya dondu ama fesin püskülü sallanıyor ve fare imleci göründü" = ağaç duraklı (HUD her zaman
    işler); motor donması ya da çökme değil.
- v0.99.118 (yayma dalgası 1: Opus × 3 paket [ordugâh, Haliç, top çekme], Opus ara bölüm, Opus süreklilik, Sonnet × 4
  araştırma, Sonnet × 5 denetim, Sonnet Büro; yönetmen birleştirir, karelere bakar, test eder, gönderir):
  - Vitrin paftası hüküm vermeye yetmez: yönetmen üç pakette de ajanın seçtiği karelere bakıp "iyi" dedi; denetçi kendi
    oynanış koşusunda aynı pakete "gönderilemez" dedi (tokmak kazığa inmiyor, ip gri şerit, elde leblebi). Kural:
    kabul, denetçinin KENDİ koşusundan sonra verilir; ajanın paftası yalnız "bir şey değişmiş mi" sorusunu cevaplar.
  - "Önce|sonra" çifti aynı koşudan, aynı replik anından olmalı: farklı yerden ya da sondadan alınan çift kanıt değildir.
    Önce karesi için dosya geçici özgün hâline döndürülür (bitince `cmp` ile geri konduğu doğrulanır).
  - "Karede seçilmiyor" bir sonuç değildir: ya seçilir kılınır, ya (maliyeti varsa) kaldırılır, ya "duruyor, kanıtsız"
    yazılır. Görünmeyen efekt (43o yol ağı, 24o yağmur halkası, 17o tayfa aletleri, 18b sıçraması) kaldırıldı.
  - Kanıt için oyun koduna konan kare kancaları (`_p1_shot`) kodda kaldı; sürümden önce `grep` ile arandı ve söküldü.
    Ölçüm etiketi, kanca, sonda: iş bitince scratch'te kalır, depoda kalmaz.
  - Ortak yardımcının görünüşü herkese yayılır: `Nature.ground_detail("camp_mud")` sert kenarlı "yağ lekesi" çıkardı,
    üç pakete birden bulaştı. Ortak parça önce tek bölümde denetçiden geçer, sonra dağıtılır.
  - Yakın plan ip: kameranın yakın düzlemi borunun içini keser; üçgen yönü ters ya da yüz ayıklama kapalıysa iç yüz
    "gri şerit" olarak görünür. Elden çıkan parça kameradan ≥25 cm önde başlar, üçgenler dışa bakar, ayıklama açık.
  - `Vfx.water_entry`/`splash` oyuncunun KENDİ düşüşünde köpük kürelerini kameranın içine düşürür (17'de "buz kütlesi").
    17 ve 18 yerel sıçramayla çözdü; ortak işlev sonraki dalgada düzeltilecek (Bölüm 2 ve 4 de kullanıyor).
  - Bakışı değiştirmek bütçeyi değiştirir: 28o'da oyuncu kazığa yürüyüp sura bakınca üçgen +%42 oldu; bakış kazığın
    dibine inince −%38. RINFO evre evre ve aynı ana hizalı ölçülür; ortalama tek başına yanıltır.
  - Uzak kalabalık için ayrı düşük ayrıntılı ağ: 56 öküz tam ağla hem pahalı hem "siyah benek"ti; öküz başına 96
    üçgenlik çift ağıyla hem ucuz hem okunur oldu.
  - Süreklilik ("bir anda belirme"): dört salt-okuma ajanı 61 geçişi taradı (1 delik, 26 fark edilir, 34 doğal kesme);
    düzelten ajan her bulguyu önce kodda doğruladı. Çoğu tek replikle kapandı; yeni bölüm yalnız birinde gerekti (8y).
  - Türlü döngü değişkeni silinmiş nesneyle patlar: `for p: CPUParticles3D in parts` bölüm değişince "Trying to assign
    invalid previously freed instance" verir. Gecikmeli lambda içinde türsüz döngü + `is_instance_valid`.
  - Rig'de bel eklemi yok: `look_target` bütün gövdeyi çevirir, oturan figürün bacakları bankın içinden döner.
    Büro'da `SeatTwist` (gövde sınırlı döner, bacaklar ters karşılanır, baş kalanı tamamlar); kalıcı çözüm Rig'e bel.
  - Yedek commit'i çalışan ajanların yarım dosyalarını da alır; bir ajanın sözdizimi hatası (camp_day, bureau) o
    dakikalarda öteki ajanların koşularını düşürdü. Ajan kuralı: düzenleme bitmeden dosyayı ayrıştırılamaz bırakma;
    başkasının hatasında bekle ve yeniden koş (ajanlar öyle yaptı).
  - Çalışan ajanlar varken ana dala acil düzeltme: çalışma ağacına dokunmadan `git read-tree` + `commit-tree` ile
    main'in üstüne kayıt; sonra `git merge main` ile çalışma dalına alındı.
- v0.99.119 (yeni bölüm Yerebatan [Opus kurdu, 3 bağımsız Sonnet denetimi, 4 düzeltme turu]; çeviri kokusu taraması
  [14 yazar + ikinci okuma]; yeni sesler [Nihat, Giustiniani, Niko, askerler]; tırmanma animasyonu; bakış düzeltmeleri):
  - Tam test 10 makineye bölündü (`SHARD=k SHARDS=10 tests/run_tests.sh`, 412 koşu, parça başı ~35 dk). Test çıktısında
    yalnız `AUTOTEST PASS`e bakmak yetmez: `VISAUDIT` satırı PASS'in yanında çıkar ve paketi düşürür. Yönetmen kendi
    koşusunda yalnız PASS'i süzdü; 44b `=kid`'deki iç içe duran çocuk ancak tam pakette yakalandı. Kural: elle koşuda da
    betiğin süzgeci (`AUTOTEST|SCRIPT ERROR|WARN_|VISAUDIT|WALKTHRU|HELDAUDIT|ARMAUDIT`) kullanılır.
  - Bir yerleşimi değiştiren tur (avluda Yakovos kuyuya alındı) o sahnenin BÜTÜN çeşitlerini koşar: çocuklu çeşitte
    çocuk tam o noktaya konuyordu.
  - Titreşen yüzey denetimi (ZFIGHT) yalnız tam pakette koşuyor; hızlı pakette olmadığı için yedi sahne yayına
    çakışan yüzlerle çıkmıştı (0.99.118). Tam paket sürümden önce gerçekten sonuna kadar koşulur.
  - Seyrek hata için az örnekle hüküm verilmez: 26 `hold_box` iç içe geçmesi 3 yeniden koşuda çıkmadı ("tek seferlik"
    dendi), 28 koşuda 5 kez çıktı. Şüpheliler (tırmanma, bakış) ikiye bölmeyle aklandı; neden eski koddaydı
    (`melee.gd`: düelloya giren bölük üyesi yerinde gizlenir, komşusu boş sanıp yerine adım atar). Düzeltme sonraki sürümde.
  - Denetçinin kanon iddiası kaynakla doğrulanır: "Nihat 1977'den, 1985'i bilemez" bulgusu yanlıştı (EVREN.md: Büro
    zaman dışıdır). Yönetmen repliği değiştirmeden önce belgeye baktı.
  - `hud.think` sessizdir (iç ses altyazısı): seslendirilmiş dört replik oyunda hiç çalmıyordu. Yeni bölümde ses
    dosyası üretilen her anahtarın oyunda gerçekten çalındığı günlükten doğrulanır (`PACE say len=` ses süresiyle eşleşir).
  - Seslerde ölçüm kulak değildir: perde/tını/seviye tablosu aykırıyı bulur, ama "doğal mı" sorusunu sahibi dinleyerek
    cevaplar. Dinleme sayfası (aday sesler, aynı replik, iyi/kötü işareti) seçimi bir turda bitirdi.
  - Uzaktaki konuşan bağırır: replik başına "kim kime kaç metreden" tablosu (MESAFE.csv) çıkarıldı; ünlemli uzak replik
    bağırır, ünlemsiz seslenir; yakındaki emir bağırmaz.
  - Yeni İstanbul (bu sürümde YOK) için dersler: iş dosyaya göre paylaştırılınca herkes kendi dosyasını düzeltir, kare
    bütün olarak kötü kalır ("sur zeminle uyuşmuyor", "sur ile çadır başka oyundan"). İş KAREYE göre sahiplendirilir
    (adlı kameralar, tek sahip, her dosyaya dokunma yetkisi) ve ortak görsel kural (palet, doku yoğunluğu, yayındaki
    bölümle sayısal karşılaştırma) ilk gün yazılır. Canlı ve yuvarlak nesne kutudan yapılmaz; teslimde paftaya değil tam
    boy kareye bakılır.
- v0.99.120 (küçük güncelleme: Bölüm 1'de iki süreklilik hatası [Sonnet × 2], Bölüm 26 iç içe geçme [Opus, ikiye bölme])
  - Kıyafet de sürekliliktir: replik "yataktan kalktım" derken ayna takım gösteriyordu. Oyuncu modeli (ayna, kol,
    kendine bakış, fotoğraf) her bölümün başında "şu an üstünde ne var" sorusuyla denetlenir; kostüm değişimi hangi
    anda oluyorsa model o anda değişir.
  - Hata bildirimini senaryoya karşı oku: ilk görev "yatak odasında giyinsin" diye yazıldı, oysa kostümü Hikmet garajda
    veriyor. Sahibi düzeltti; görev yazmadan önce ilgili replik zinciri okunur.
  - Tek açıdan bakılsın diye kurulan dekor, oyuncu yürüyebiliyorsa yarım görünür. Ulaşılabilir her duruş ve bakış
    taranır; arka plan macentaya boyanıp piksel sayılır (Bölüm 1 garaj kapısı: 407/810 bakışta boşluk → 0).
  - Sahne gizlenip zamanlayıcılar sürüyorsa kişi yürüten döngüler kendi `visible` bayrağına değil
    `is_visible_in_tree()`'ye bakar: boş yer denetimi görünmeyeni saymaz, adım komşunun içinde biter.
  - Nadir kusurda suçu son birleşmeye yıkma: ikiye bölme, kusurun yayındaki sürümde de olduğunu gösterdi.
- v0.99.121 (küçük güncelleme: Bölüm 26'nın iki kararsız denetimi [Sonnet, günlükle kök neden])
  - Kararsız denetim satırı "flake" değildir: günlükle tek tek kare izlenir. Konuşanın önüne çekilen asker: kişi görüş
    çizgisinin TAM üstündeyken "yana çek" yönü sabit (1, 0) seçiliyordu; çizgi x boyunca uzanınca yana değil çizgi
    BOYUNCA kayıyordu. Dejenere durumda yön her zaman çizgiye dik hesaplanır.
  - Bir karelik durum kayması: yenilgide kılıç kına girdiği kare ile oyuncunun yere serilmesi arasında bir kare vardı
    (ayakta, silahsız, yanında saldırgan). Birbirine bağlı iki durum değişikliği aynı karede yapılır.
  - Tam pakette çıkan her satır eski sürümle aynı sayıda karşılaştırılır (26 =council_bad Duelist moloz/sur: 0.99.120'de
    de 1/12, 0.99.121'de 1/12 → bu sürümün getirdiği değil, ayrı iş).
- v0.99.122 (büyük İstanbul, 1. parça: yeni kara surları + 11 bölümün taşınması + genel fizik [Opus yardımcılar, yönetici birleştirir; Fable danışman])
  - Ölçüyü dondur, sonra taşı: sur sözleşmesi (13 kalem, 8 kesim) ve oynanış arayüzü (`SurOyun`: yol, çıkış, dayama,
    mazgal, gedik, hendek, poterna) donduktan sonra bölümler tek tek, `--eskisur` geri dönüşüyle taşındı. Her kayıtta
    üç sabit satır (sözleşme, havada/gömük nokta 0, bot yürüyüşü 7/7) değişmemeli.
  - Yakın kamera ölçütü: sur uzaktan iyi, oyuncu gözünden (0,5–3 m) "oyuncak gibi" görünüyordu (dev tuğla, düz kutu
    dişler). Görünüş turlarına oyuncu gözü yüksekliğinde adlı kameralar eklendi; uzak pafta yetmez.
  - Taşımada denge de taşınır: yeni gedik barikatı Bölüm 20'nin ikinci dalgasını 23 sn'den 8 sn'ye indirmişti. Her
    taşımada dalga/düello süresi ESKİ | YENİ tablosuyla verilir; sahibinin süresi korunur.
  - Fizik eklentisi eski kodla çift denetleyici olabilir: ayak IK gövdeyi, bölümün "ayağı yere koy"u kökü aynı anda
    sürünce eski sette askerler kayıp gömüldü. Yeni sistem eklenirken aynı serbestliği süren eski kod aranır; dışarıdan
    sürülen kişi kapsam dışına alınır.
  - Danışman ikinci göz: en büyük taşımanın görev yazısı açılmadan okutuldu; "hazır" sanılan kapı arayüzünün o dilimde
    boş döndüğü, poternanın ters tarafta olduğu ve 26o'nun 26'dan türediği görev yazılmadan önce yakalandı.
  - Disk payı: kare ve video kanıtları büyür; yarıda kalan git sıkıştırması 2,5 GB artık bıraktı. Eski çalışma kopyaları
    ve kanıt yığınları iş bitince silinir; kanıt klasörleri (`docs/_*`) ana dala girmez.
- v0.99.123 (büyük İstanbul, 2. parça: 26/26o ve Blakherna yeni surda, eşya fiziği, Tolga'nın hareket hissi [Opus yardımcılar, yönetici birleştirir; Fable danışman])
  - Sürüm notu taşınmayanı da sayar: 0.99.122'nin notu yalnız yeni surda olan bölümleri sayıyordu; sahibi Blakherna'yı
    oynayıp eski suru gördü ("eski surlardı hâlâ?"). Her sürüm notunda "hâlâ eski sette olanlar" listesi açıkça yazılır.
  - Kanıt dalda yoksa iş yok sayılır: bir görünüş oturumu kodu bitirip testleri ve kareleri kaydetmeden boşta kaldı;
    kareleri yönetici çekti. Görev yazılarına "kareler dala kaydedilir, her adımda gönder, durum.md" şartı eklendi.
  - Yük altında zaman aşımı gerçek bir kilit olabilir: 26o tek başına 80 sn'de geçiyor, 4 süreç aynı anda koşunca 5'te 2
    bitmiyordu. Kök neden bot değil merdivenin tepe çıkışıydı (oyuncu sur yolu yerine mazgal eşiğine konuyor, 40 sn
    yedeği her karede aynı eşiğe ışınlıyordu). Her çeşit 4 süreç aynı anda koşarken de bitmeli; "flake" denmez.
  - Yeni fizik eski koordinatla çarpışır: eşya fiziği 26o'yu yeni sette hiç sınamamıştı; eski setin patlama
    koordinatları yeni surun gövdesinin içine düşüyor, korkuluğun ardındaki fıçılar yolun ortasına savruluyordu.
    Patlamaya siper kuralı eklendi; ortak sistem değişince o sistemi kullanan her bölüm yeni sette yeniden koşulur.
  - Ayırıcı boş yer bulamayabilir: iç içe kalan iki yedek askeri ayıran bekçi, sık nizamdaki bölükte (1,1 × 1,2 m) boş
    yer bulamıyor, bekçi satırı yazıp hiçbir şey yapmıyordu. Ayırma işlevinin dönüş değeri okunur; sık dizide asker
    kendi yerine geri konur.
  - Yeni ayar varsayılanlarda olmalı: hareket kamerası ayarı yalnız ilk kullanımda oluşturuluyordu; ayarlar menüsü
    oyundan önce açılınca anahtar yoktu. Her yeni ayar GameState.settings varsayılanlarına yazılır.
  - Gerçek biçimli model eski kutudan büyüktür: Bölüm 10'da devenin yeni uzun boynu ve başı, Ağa'dan dönen oyuncu ile
    deveci arasına giriyordu (tam pakette iki kez, tek başına koşuda yok). Kutudan gerçek biçime geçen her hayvan ve
    eşyanın yanında konuşan biri varsa oyuncunun duracağı yer o modele göre yeniden seçilir.
- v0.99.124 (büyük İstanbul, 3. parça: kapı/hub ve Haliç/deniz bölümleri yeni surda [Opus yardımcılar, yönetici birleştirir; Fable danışman])
  - Taşınan bölüm hazır ama tek denetim satırı kalıyorsa sürüm onu beklemez, bölüm de denetimi susturarak gelmez:
    8y yeni sette her koşuda bir "havada asker" satırı yazıyordu; bölüm geçici bir anahtarla eski sette bırakıldı,
    yeni hâli `--yenisur=8y` ile denenebilir, kök neden ayrı işte. Sürüm notunda açıkça "hâlâ eski" listesinde.
  - İki zemin tanımı çakışınca denetim doğru söyler: kişileri oturtan katı zemin (görünmez yükseklik haritası dahil)
    ile denetimin saydığı görünür zemin ayrıysa, ikisinin arasındaki fark "havada" diye görünür. Çözüm tek zemindir;
    zemin işaretini kaldırmak susturmaktır.
  - Danışmanın kod okuması görev yazısındaki yanlış varsayımları açmadan yakaladı (13/23/24 için yalnız liste eklemek
    yetmez, 41o sağlam değil gedikli, aynı dosyada iki görevin çakışması); görev yazıları açılmadan önce okutulur.
- v0.99.125 (büyük İstanbul, son parça: surun göründüğü bütün bölümler yeni surda + yakın görünüş turu [Opus yardımcılar, yönetici birleştirir; Fable danışman])
  - Kök neden tahmini görev yazısında "kanıtlanmamış" diye işaretlenince doğrusu bulundu: 8y'de askeri havaya kaldıran iki
    zemin ızgarası değil, çömelme pozunda kökü kaldıran "ayağı yere koy" döngüsüydü (iki sette de vardı; eski sette görünür
    zemin olmadığı için denetim yakalamıyordu). Görev yazısına yazılan kök neden bir varsayımsa öyle işaretlenir.
  - Makine sıfırlanabilir: görev yazıları, betikler ve plan çalışma deposundaki bir devir klasöründe tutuldu; mola sonrası
    sıfırlanan makinede iş kayıpsız sürdü.
  - Toon malzeme köşe rengini okumuyorsa tahta, taş, deri tek ton görünür: kapı kanadı ve pavezde "tek renk levha" hissinin
    kökü buydu; damar ve ton farkı malzeme düzeyinde verilir.
  - Taşıma bir sistemi sessizce düşürebilir: 31o'da eski setin kurduğu "yaşayan şehir" (WorldWalk + CityLife) yeni sette
    yoktu; bölüm testleri geçti, yalnız tam paketteki CITYCHECK yakaladı. Taşıma görevlerinde eski setin kurduğu yan
    sistemlerin (kalabalık, yürünür şehir, harita) listesi çıkarılıp yeni sette karşılığı aranır; karşılığı yoksa bölüm
    varsayılan eski sette kalır (`SurSet.ESKI_VARSAYILAN`, `--yenisur=<bölüm>`) ve sürüm notunda taşınmayanlara yazılır.
  - Testin aradığı sınıf değişince test düşer, kalabalık değil: 24'ün şehri v2'de, kalabalığı IstHayatYakin ("CityLife"
    adlı). CITYCHECK/STREETCHECK aynı ölçütlerle v2 yolunu da tanır; ölçüt gevşetilmedi.
  - Rastgele görünen hata çoğu zaman sıralama hatasıdır: 10'da nöbetçilerin "kapıdaki yeri" kavramadan sonra okunuyordu;
    ikinci denemede oyuncu aynı yere gelince asker gözünün dibinde kalıyordu (VISAUDIT personhidden, yalnız bazı koşularda).
  - Tek hedefe "kaçınarak" yürütülen kişi, aradaki engelleri kendi bulmaya kalkarsa duvara yapışır ve köşe keser: 17'nin
    Edirne ara sahnesinde Müfide masasından asansöre tek hedefle koşuyordu; hızlı adımda açıklığın köşesindeki duvar
    parçasını ara sıra kesiyor (WALKTHRU, tam pakette bir kez), her koşuda saksının içinden geçiyordu. Oda içinden çıkan
    yürüyüşe ara noktalar verilir (masanın ucu, açıklığın ortası); yol izi kare kare yazdırılarak doğrulanır.

- v0.99.126 (İstanbul uyarlaması tamam: 31o yeni sette v2 şehriyle, 17o uzak ve Galata surları yeni kalemle [Opus yardımcılar, yönetici birleştirir; Fable danışman])
  - Görev yazısı açılmadan danışmana okutulur: 31o için ilk yazılan yol (yeni set + v2 şehri ayrı ayrı) çift sur ve çift
    arazi doğuracaktı; 17o yazısında "yeni sur hiç yok" ve Galata surlarının unutulması yanlıştı. Doğru kalıp hazırdı
    (8y: SurHub kesimi + IstBaglama bölgesi); yeni yol icat etmeden önce aynı işi yapan bölüm aranır.
  - "Öteki bölümler bit bit aynı" iddiası ölçümle kanıtlanır: paylaşılan dosyadaki seçmeli yol için DENIZSET satırları ve
    sahnedeki her çizilen nesnenin karması (yol, dönüşüm, köşeler, renkler) önce/sonra karşılaştırıldı; tek seferlik sapma
    tekrar koşularak ayırt edildi.
  - Ağır kurulum yükleme perdesinin altında yapılır: 31o'nun v2 şehri (30–50 sn) başlık kartından sonra kararmış ekranda,
    perdesiz kuruluyordu; pencere o sürede ileti işlemiyordu (Windows "yanıt vermiyor"). Kurulum `_ready`'ye alındı (24/8y
    gibi). Otomatik test perdeyi hiç açmadığı için bunu yakalamaz; kurulum süresi satırı (`T13_31O kurulum ms=`) ile birlikte
    "bu kurulum nerede, perde açık mı" sorusu sorulur.
  - Kalan bilinen işler (sonraki görsel tur): v2 kurulumu yükleme perdesini canlı tutmuyor (`LoadingScreen.pump` v2
    kurucularında çağrılmıyor; bütün hub bölümlerinde var), 31o'da tepeden bakınca caddenin çevresinde ~57 m seyrek kuşak
    (`sehir.gd` oyun alanı tek daire), v2 ziyareti başına menüye dönüşte 680 sahipsiz düğüm, 17o'da uzak surlar gece çok koyu.
  - Sahibinin oynayışı (8y, 0.99.125) dört açık buldu, hiçbir denetim yakalamamıştı: (1) kapı rampasının yalnız çarpışması
    vardı: `pis()` tek ağı kendi içine pişirip siliyordu (görünmez zemin denetimi yoktu); (2) keçiler 3,5 m havadaydı
    (VISAUDIT yalnız kişileri denetliyor); (3) oyuncu pazarda ~15 sn donuk bekledi (otomatik test hızlı kipte, bekleme
    ölçülmüyor); (4) aşçının kepçesi kazanın dışında (yeniden üretilemedi). Ders: yardımcı karelerinde yolun GERİSİNE de bakılır
    (dönüp kapıya), hayvanlar ve eşya da "havada" denetimine girer, gerçek hızda bir yürüyüş çeşidi bölüm sonuna kadar koşar.
    Denetim genişletmesi ayrı iş (G17).
  - Ölçmeden "gerileme" denmez: uçuş kontrolü 300 sn bekçisine takıldı; önceki sürümün koduyla da 306 sn sürdüğü ölçülünce
    yalnız bekçi 600 sn'ye çıktı (PASS şartı aynı).

- **CI'da düşen bir koşuyu yerelde CI'ın koşullarıyla dene (0.99.126).** CI #340 ve #341'de 20 `--difficulty=2`
  VISAUDIT personhidden (önce D20_G_REPELLED, sonra D20_G_DONE: aynı kök, dövüşten sonra nefeslenen dost düellocu
  komutanın önünde). Yönetici yerelde sekiz kez `--max-fps`'siz denedi, 0/8 çıktı ve "seyrek" sandı; CI'da 2/2'ydi.
  `run_tests.sh` CI'ın yavaş makinesini `MAXFPS=20` ile taklit eder; tekrar da öyle koşulur. Bir replik için yapılan
  düzeltme aynı kökün öteki repliklerini de kapsamalı (ilk düzeltme yalnız REPELLED'i kapattı, DONE ikinci CI'da düştü).
  Etiket gönderimi proxy'de 403: VERSION değişmeyen bir yayın commit'i `.github/release-mirrors.txt`'e `#` satırıyla tetiklenir.
- **Göz kontrolü, otomatik denetimin göremediğini gördü (0.99.127).** Yeni sura bağlı 34 bölümde oyuncunun yolundan dört
  yöne kare (`tests/_ist/bakis_kare.gd`; hızlı kipte dünya her çekimde durur, başlangıcın 30 m çevresi de çekilir) hub kapı
  geçidindeki toprak tümseği buldu. Aynı tümsek 8y'de sahibinin yürüdüğü kapıdaydı; hiçbir denetim yakalamamıştı (çarpışma
  ve görüntü tutarlıydı, yalnız yanlıştı). Tam gerçek hız (PACE) bu iş için yavaş: konuşmalar da gerçek sürede akıyor.
- **Teşhisi ölçmeden kabul etme.** Yardımcı geçitteki toprağın "kapı kesiği boş" diye eteğin kendisi olduğunu yazdı;
  geçici bir `print` kesiğin dolu olduğunu, üçgen sondası (`tests/_ist/etek_sonda.gd`) eteğin kapıyı tutan kulelerin
  geçide bakan yan kenarından geldiğini gösterdi (z boyunca 3 m arayla dizilen köşeler). Danışman da ilk kök açıklamasını
  ("set aşağıda") kodla düzeltti ("arazi yukarıda"). İki kez: ölçen haklı çıktı.
- **Tam paketin yük altındaki tek seferlikleri kayda geçer, yok sayılmaz.** 26 `=nophoto` Squad overlap iki tam pakette
  (0.99.126 ilk, 0.99.127) çıktı, tek başına 4/4 temiz; ESYATEST gomuk=1 dört parça aynı anda koşarken. Açık iş olarak
  yazıldı (kök: yedek bölük sık nizam, `chapter26.gd` BEKCI26 katmanları).
- **Pencerenin canlılığını ölç, çizildiğini sanma (0.99.128).** Eski `LoadingScreen.pump()` 150 ms'de bir pencere
  iletilerini işleyip perdeyi çiziyordu, ama yalnız `Props._place` çağırıyordu; İstanbul v2 kurucuları (şehir, sokak,
  mahalle dokusu, ordugâh, kalabalık) 29–37 sn hiç çağırmadı ve Windows "Yanıt vermiyor" dedi. Perde çizildiği yerde
  de çark ve çubuk donuktu: Control'lerin yeniden çizimi (`queue_redraw`, `ColorRect` boyutu) ertelenmiş kuyrukta bekler,
  kurulum ortasında işlenmez; `force_draw` hep aynı kareyi çizer. Çark ve çubuk artık doğrudan RenderingServer tuval
  öğesine çiziliyor. `YUKLEMEAUDIT` iki canlılık noktası (nabız ya da kare) arasındaki en uzun boşluğu her sahne
  değişiminde ve bölüm ortası kurulumda basar; kesin hata Windows eşiğinde (5000 ms), CI'ın yavaş makinesinde 1–2,5 sn
  normal.
- **Ölçüm aracını da doğrula.** `tests/load_time.gd` bölümü kendi `_ready`'si içinde köke ekliyordu; Godot reddediyordu
  ("Parent node is busy setting up children") ve araç yıllardır `ready=2 ms` basıyordu. Ertelenmiş çağrıyla düzeldi.
- **Önbellek temizliği önbelleği öldürüyordu.** `sokak.gd` yazarken aynı adın öteki imzalarını siliyordu (bölge değişimi
  her seferinde soğuk yükleme; `sokak_` öneki `sokak_esya_` dosyalarını da siliyordu), `evler.gd` oturum başında v2 ev
  ağlarını her açılışta siliyordu. Artık her ad için son 4 imza saklanıyor (`dizin.cfg`). İmzadaki "oyun sürümü" ayarı
  `project.godot`'ta hiç yoktu: paketli oyunda betik md5'i okunamayınca güncelleme önbelleği geçersiz kılmıyordu (gizli
  risk); şimdi md5 yoksa `res://VERSION` imzaya girer.
- **Görüntüyü bozan hızlandırmayı karmayla yakala.** Hub şehrini kurmadan atlamak 8y'de çarpışmayı değiştirmedi ama
  üçgen sayısını değiştirdi (ByzCity kurucuları genel rastgele sayı üretecini tüketiyor); atlama geri alındı.
- **Test botunda yazı tura, varsayılanı "geçti" olan bayrakla birleşince seyrek düşüş üretir.** 37o `=lose` botu her
  çekişi %50 kaçırıyordu; fıçıyı devirmek art arda üç iyi çekiş istediğinden koşuların ~%6'sında ikinci fıçı 180 sn'de
  devrilmedi, düello hiç başlamadı ve `_duel_won` varsayılan `true` kaldı (dört tam pakette geçip beşincide düştü). Yük
  sanıldı; dört aynı anda koşuda tam günlükle `WAVERUNNER` satırının hiç basılmadığı görüldü. Bot artık her dört çekişin
  ilkini kaçırıyor (belirli).
- **Seyrek denetim satırını sondayla zorla üret (0.99.128, CI #344).** 38o'da iki devriye eri aynı yükseklikte, 0,8 m
  havada: `CityLife._form` tek karelerde yüksekliği izden alıyor, doğuşta izin ilk noktası reisin yüksekliğindeydi; erler
  reis beklerken yerinden oynamayınca `_place` yüksekliği hiç düzeltmedi. Dört kopya koşu yakalamadı; sonda
  (`tests/_ci344/devriye_yamac.gd`) devriyeyi tek karede 112 kez doğurdu: eski kod 112/112 havada (en çok 1,10 m), yeni 0.
- **Her CI düşüşü ayrı bir seyrek kusurdur; sondasız "tekrar dene" yok (0.99.128, CI #345).** (1) ESYATEST gomuk=1:
  patlama 22 eşyayı uyandırınca uyanık sınırında (12) en eskisi zorla donuyor; kalas sallanırken (3 rad/sn, 7,7° yatık)
  alt köşesi 4,8 cm zeminin içinde dondu, gömük sayıldı. 42 koşuda 3; `ESYA_IZ=1` izi ve hatalı pozu doğrudan kuran sonda
  (`tests/_ci344/esya_gomuk_sonda.gd`: eski gomuk=1, yeni 0, gövde 5 mm üstte) olmadan 36 temiz koşu düzeltmenin
  kanıtı sayılmazdı (yol hiç çalışmamıştı). (2) 36b: Giustiniani'nin dönüş yeri savunucuların köprü çıkışından
  doğuya giden yolundaydı (8 koşunun 6'sında 0,07–0,5 m); yeni yer bütün izlere 2,1 m. Aynı sonda ikinci kusuru gösterdi:
  otomatik testte (zaman ölçeği 3) geri çekilme çıkış yürüyüşü bitmeden başlıyor, iki yürüyüş aynı adamı çekiştiriyor,
  iki savunucu aynı noktadan aynı anda yola çıkıp köprü boyunca tam üst üste yürüyordu. Yeni yürüyüş eskisini durdurur;
  tam üst üste olanlardan listede sonra gelen bekler.
- **Bir bölgeyi seyreltirken rastgele sayı sırasını kaydırma; son süzgeç kullan (0.99.129, G21 Lykos şeridi).**
  - Eski dünyada evsiz bandı (`WallRear.in_band`) ya da derinliğini (`depth`) değiştirmek, `CityPlan._place_houses`'ın ve `WallRear._fill`'in tek rng'sini kaydırırdı. Bütün sur boyunca bütün evler yer değiştirirdi.
  - Şerit bunun yerine `_place_houses`'tan SONRA bir son süzgeçle (`CityPlan._serit_suz`) ve AYRI rng'li ek bir geçişle (`WallRear._serit_fill`) kuruldu.
  - v2'de tek sıralı `IstSokak` rng'si kaçınılmaz olarak kaydı. Şehrin kalanında ev 9156 → 8442 oldu: bunun ~540'ı şeritten, kalanı kaymadan.
- **Aynı bakışın iki kurulum yolu olabilir.**
  - 43o eski dünyada kuruluyor. Ama aynı süreçte önce bir v2 bölümü oynanmışsa `IstSehir.enabled/v2` statik bayrakları true kalıyor; v2 şehir parçaları da kuruluyor.
  - Sahibin karesi büyük olasılıkla ikinci yoldan.
  - Kanıt kareleri iki yoldan da alınır (`tests/_ist/lykos21_kare`).
- **Pişmiş harita da dünyanın bir parçası.**
  - `assets/ui/map1453.png` TUR-10'dan beri pişirilmemişti; şehrin ev düzeni ondan sonra değişmişti.
  - MAPCHECK yalnız suyu karşılaştırıyor; evleri görmüyor.
  - Dünya değişince `res://tools/map_bake.tscn` ile yeniden pişirilir; fark `compare -metric AE` ile görülür.
- **Görüş çizgisini temizleyen yardımcının kör noktası (`Unclip.clear_line`).**
  - Bakana 0,6 m'den yakın olanı hiç çekmiyordu. 31o `=late`'te derviş oyuncunun 0,28 m önünde kalınca azabın başı kapandı (VISAUDIT personhidden D31O_AZ_03; önceki tam paketlerde de seyrek görülmüştü).
  - Kimin olduğunu bulmak için `--autotest=late` öncesine geçici bir sonda kondu: derviş, 0,43–1,15 m.
  - Artık çizgi boyunca önde olan (ileri bileşen > 0, çizgiye < 0,5 m) da çekiliyor.
- **Özet sayımı da yanılabilir.** Tam paket özetinin denetim sayısı `^VISAUDIT` deseniyle `VISAUDIT_ADAY` satırlarını da sayıyordu (tam128'de "DENETIM=18", hepsi aday). Desen `^VISAUDIT ` (boşluklu) oldu.
- **Kap yeniden başlayınca setsid ile koşan paket de ölür.** Uyanınca önce `uptime` ve parça günlüklerine bak. Biten parçaların sonuçları yine de okunur; düşen satır kayda geçer, paket baştan koşulur.
- **Şerit uçları rastgele kaydırılıyorsa kaçınılacak alanın payına o kayma da eklenir (22o).** Hendek kalabalığı şeridinin ucu kule dolgusunun şevinden 0,6 m dışarıdaydı. `BattleExtras.populate` ise koşanın iki ucunu şerit boyunca ±2 m kaydırıyor; koşan şevin üstüne çıkıp `zemin_y`'de, dolgunun 0,58 m üstünde havada kalıyordu (tam paket VISAUDIT float). 8 tekrarda bir kez bile çıkmadı. Kök kod okumasıyla bulundu: uç 2 m daha dışarı alındı.
- **Olaya bağlı bekçi aradakini kaçırır (26).** İç içe ve katı içi düzeltmeleri hep bir olaya bağlıydı: kamera oyuncuya dönünce, gizlenen geri gelince, gedik aşaması yükselince. Toplu dövüşte dost düellocu bunların dışında da yedek bölüğün sık nizamına ya da gedik setinin içine girebiliyordu (Squad|Duelist overlap; 6 tekrarın birinde Asama insolid). Sonuç: 0,4 sn'de bir sürekli bekçi.
  - İki ardışık bakışta iç içe kalan çift ayrılır; denetim 1 sn ister, bekçi ondan önce davranır.
  - Görünen bir katının içindeki düellocu en yakın boş yere alınır.
  - `Unclip.spread`'in 1,4 m'si sık nizamda boş yer bulamadığı için düellocuya 2,5 m'lik geniş arama eklendi.
- **Bir şeyi taşıyınca geride kalan yerin ne olduğuna da bakılır (G22).** Saray ve kançılarya içeri taşındı; taşınanların kareleri iyiydi. Ama v2'de eski meydanın yeri koca bir boş çayır kaldı. Neden: uzak hub öğesi (`hub_sehir`, r 50) şehrin ızgarasına 54 m'lik "dolu" damgası basmaya devam ediyordu; ev ve doku oraya girmiyordu. Oyuncunun bölüme başladığı ilk bakış karesi (6/04, 23/01) bunu hemen gösterirdi.
  - Düzeltme (G22b): damga küçültülmedi; küçültmek tek rng'yi kaydırıp bütün şehri değiştirirdi.
  - Yerine damgalı hücrelere AYRI rng'li bir son geçiş yazıyor. Kayıtlar listelerin sonuna ekleniyor.
  - Önek karması sondası (streets/houses/doku/oge/avlu/meydan) şehrin geri kalanının bit bit aynı kaldığını kanıtladı.
- **Akış bitmeden çekilen kare yanıltır (G22b).** Bölgenin ilk saniyelerinde sur yolu merdivenleri surun kendisinden önce akıyor; karede merdivenler havada asılı görünüyordu. Bir sondayla aynı bakış 30 sn boyunca tekrar çekildi: sur ve ağaçlar gelince havada bir şey kalmadı. Kare değerlendirmeden önce akışın bitmesi beklenir. Akış sırası ise ayrı bir iş olarak not edildi (oyuncu da birkaç saniye görebilir).
- **Uzun bir yapıyı yeni kaleme geçirirken ayrıntıyı uzaklığa göre böl (0.99.130, G23).** Eski dünyanın kara suru ~1280 m. Hepsi tam ayrıntı (lod 0) kurulsaydı yükleme ~4–5 sn uzardı.
  - Tam ayrıntı yalnız oynanış alanına 120 m içindeki dilimlerde (43o'da drone'un alçaldığı dilim dahil).
  - Ötekiler pişmiş lod 1 (kutu değil). Yüklemeden sonra kare başına bir dilim akışla kuruluyor.
  - Çarpışma kalemin kendi gövdelerinde; WorldWalk'a bağlı değil (WorldWalk akışla gelen dilimi görmez).
  - Sonuç: yükleme en çok +%7,6 (43o), açılış karelerinde çizim çağrısı ≈ aynı.
- **Kutu kaldırılırken rng çekimleri "kuru" yapılır.** `_wall_extension` alanın tek rng'sinden kule boyu, sancak, yara, savunan ve ateş çekiyordu. Arkasından ordugâh, siper ve bölükler aynı akıştan çekiyor. Döngü kurmadan aynı sırayla dönüyor; `rng.state` ve ordugâh konum karması dört bölgede önce = sonra (`tests/_ist/sur23_rng.tscn`).
- **ÖNCE karesi de kusurlu olabilir.** Kuzey uçta kara surları TAŞIMA-9'dan beri boşluğa bitiyordu. Nedeni: Blakherna'nın uzak kabuğu, yeni sette gizli olan katı parçaları pişiriciye almıyordu. İki ucu da ayrıca çekmek bunu ortaya çıkardı.
- **"Bit bit aynı" için kare değil ağ karması.** Parçacık ve akış yüzünden kare farkı 0 çıkmaz. Yeni set ve v2 bölümlerinin sur ağı karması (yol, köşe, konum) 9 bölümde önce = sonra (`tests/_ist/sur23_karma.tscn`).
- **Yardımcının "önceden de vardı" demesi kanıt değildir (0.99.130).**
  - G23 raporu 27'deki havada yürüyeni (VISAUDIT float) "ÖNCE'de de aynı" diye geçti.
  - 0.99.129'un tam paketinde aynı yedi çeşit temizdi; G23 sonrası paketin yedisinde de çıktı.
  - Kök eski bir kusurdu: Galata'nın 0,5 m'lik bahçe duvarının tepesi `Dressing` yürüyüş noktası sayılıyordu. G23'ün akışı yükleme zamanlamasını değiştirince her koşuda görünür oldu.
  - Ayırt etmek için aynı koşu yeni kalemle ve `--eski-kalem` bayrağıyla yan yana yapıldı. Ardından düğüm taramasına geçici bir sonda kondu.
  - Düzeltme: yürüyüş noktası dört yanında 0,6 m aynı düzde zemin ister.
- **Aralıklı döşemenin altı da görünmeli (0.99.130, 37o).**
  - Kalas köprünün çarpışma kutusu kesintisiz, enine tahtaların arası 3,5 cm boştu ve altında görünen bir şey yoktu.
  - Kalas yalpalamayı bırakıp iki ölçümde aynı açıda durunca, aralığa denk gelen ayak "görünmez zemin" sayıldı (GORUNMEZZEMIN; 37o `=trespass`, yalnız bir tam pakette).
  - Düzeltme: kirişlerin arasına, tahtaların 1 cm altına kesintisiz alt tahta. Çarpışma aynı; sözleşme altılısı aynı.
- **Açık (explicit) yay tümlemesi büyük adımda patlar (0.99.131, HareketHis).**
  - Kameranın iniş yayı tek adımla tümleniyordu: `v += (k·(hedef−x) − c·v)·Δ`.
  - Δ, k ve c'ye göre büyükse (fragman kaydında 4× zaman, 20 FPS) çözüm her karede büyür; birkaç karede NaN olur.
  - NaN kameranın dönüşüne, oradan bütün dönüşümlere yayıldı (bir kayıtta 200 bin hata).
  - Düzeltme: 1/120 sn'lik alt adımlar ve `is_finite` bekçisi (bozulursa sıfıra döner).
  - Ders: her yay ya da sönüm hesabı ya alt adımlı ya da kapalı biçim (`exp(−c·Δ)`) olmalı. Oyunda 60 FPS'de görünmeyen kusur düşük kare hızında ya da hızlandırılmış zamanda çıkar.
- **Hata önce yanlış yere bağlanabilir; kök için bir değişkeni kapatıp yeniden üret (0.99.131).**
  - 26 fragman kaydındaki NaN önce düelloda yana atılmaya bağlandı; atılma düelloda kapatıldı, NaN sürdü.
  - Kök, kare kare `is_finite` sondasıyla iniş yayında bulundu.
  - Düelloda atılmanın kapanması yine doğru: Duelist oyuncuyu rakibine çekiyor, atılma bununla çekişiyordu.
- **Elde eşya kuralı sahneye göre, istisna bayrakla (0.99.131).**
  - Çanta eşyası (koli bandı vb.) savaş anlarında elde saçma duruyordu: merdiven iterken, top doldururken, düelloda.
  - `Items.EMPTY_HAND` listesindeki bölümlerde el boş başlar; bölüm kendisi bir eşya verdiyse (`held_item_scene` o bölümse) dokunulmaz.
  - Top başında eşya cebe girer, iş bitince çıkar (`CannonCrew._stow_hands`; `_exit_tree`'de de bırakır).
  - Elde anlamı olan eşya kalır: 2'de kumanda ("kırmızı düğmeye bas" repliği).
- **`await` döngüsünden sonra ağaçta mı diye bak (0.99.131).**
  - `HUD.bark` ve `Duel._wait` `await get_tree().process_frame` ile bekliyordu. Bekleme sırasında sahne değişince düğüm ağaçtan çıkıyor, sonraki `get_tree()` null dönüyordu (SCRIPT ERROR).
  - Kural: her `await`'ten sonra `if not is_inside_tree(): return`.
- **Fragman penceresinin koşulu eylemle aynı karede açılırsa eylem kaçar (0.99.131).**
  - Tüfekçi çekimi nişanla açılıyordu; bot da nişanın ilk karesinde atılıyordu. Kayıtta atılış bitmiş, tüfekçi kadraj dışıydı.
  - Düzeltme yalnız fragmanda: bot önce namluya döner, tepki süresi (≤0,6 sn) sonra atılır. Testteki davranış aynı.
  - Ders: her çekimin %15/%50/%85 karesine ek olarak eylemin kendisi 0,1–0,2 sn aralıklarla incelenir.

- **Köşe rengi olmayan levhada zemin gölgelendiricisi beyaz çıkar (0.99.132, kum ölçüm sahnesi).** `zemin.gdshader` köşe rengini yöre paletine ipucu olarak kullanır; `PlaneMesh`'in köşe rengi yoktur (beyaz), zemin kum/çakıl tonuna kaçıp bembeyaz görünür. Düz levha her zaman `Zemin.kutu_zemin(düğüm, ipucu, yöre)` ile kurulur.
- **Ölçüm aracı ölçtüğü şeyi bozmasın (0.99.132).**
  - Canlı gösterge yarım saniyede bir örnek başına üçgen sayıyordu (2000 dönüşüm okuması). O karenin işlem süresine kendi yükü ekleniyordu: donmuş kipte "110 ms işlem" çıktı.
  - Ölçüm sırasında üçgen yalnız hücre sonunda bir kez sayılır; işlem süresi her karenin ortalamasıdır.
  - Kurulumdan sonra en az 1,5 sn oturma gerekir: ayrıntı katmanı tablosu kurulumda üretilir ve sıçraması bir süre `Performance.TIME_PROCESS`'te kalır.
- **Genel adlı sınıf tek taraflı olabilir (0.99.132).** `PoseCrew` yalnız Bizans ve sivil modeli kuruyordu. Osmanlı tarafı verilince Bizans miğferiyle çıktı ve hiçbir test fark etmedi. Kalabalık/figür katmanında her taraf göz hizasında, tam boy karede görülür.
- **Üçgen sayısı ayrıntı katmanıyla sayılır (0.99.132).**
  - Pişmiş asker en ayrıntılı katmanda ≈ 20 bin üçgen; en ayrıntılı katmanla sayınca 1000 askerde 40 milyon "üçgen" çıkıyordu.
  - Godot uzakta kaba katmana iner. Örnek başına uzaklıkla seçilen katman sayılınca 3–6 milyon.
  - Bütçe tartışmaları bu gerçek sayıyla yapılır.
- **Uyumluluk çizicisinde binlerce tam karakter gölgelendirici örnek değişkeni sınırını aşar (0.99.132).** Kumaş (`Kumas`) kişi başına örnek değişkeni yazar; 1000 tam karakterde "Too many instances using shader instance variables" hatası çıkar. Kum havuzunda tam karakter yalnız kameraya en yakın N askerdir.
- **Kurucuları toplu çağırırken imzaya güvenme (0.99.132, varlık envanteri).** v2 kataloğunda kurucular üç ya da dört argüman alıyor. Yanlış sayıda argümanla çağrı `SCRIPT ERROR` verir ve bütün `_ready`'yi keser. Toplu çağrıda yalnız zorunlu argüman verilir (`callv("build_x", [host])`), gerisi kurucunun varsayılanı.

- **Yol çizgisi ev hücresinden geçebilir (0.99.133, CITYCHECK 24 "evde=1").** v2 yakın kalabalığı sokak çizgilerini 5 m'de bir sıklaştırıyor; 24'ün ağında 19 690 noktanın 17'si, 32 parça ev/yapı hücresinden geçiyordu. `_off_step` yolun kendisi geçersizse yürüyeni 2 sn'ye kadar yolda tuttuğu için seyrek bir anda biri evin içinde sayıldı. Düzeltme: kapalı parça sokak sonu sayılır. İlk yazımda bütün parçalar kurulumda ölçülüyordu ve yükleme 0,3 sn'den 1,6 sn'ye çıktı; parça ilk sorulduğunda ölçülür. Ders: kalabalık/yol düzeltmesinde `ISTKISI kur_ms` önce/sonra karşılaştırılır.
- **Onarım ekibi gedik çitinin içinde (0.99.133, Bölüm 20 `=idle` WALKTHRU).** Aşama 4'te `GedikCit` çarpışması kuruluyor ama `WallFight` taşıyıcılarının a→b şeridi çitin içinden geçiyordu; ekip, çit kurulmadan önce seçilmiş şerit noktasında kaldı. İlk düzeltme (şeritte geri çekme) yürüyüşü ışın denetimine takıldı. Kalıcı düzeltme: `katidan_cikar` her kişinin şeridini çitin 0,35 m önünde keser (`kmax`); içerideki kişi depo tarafında boş bir şerit noktasına ışınlanır (>1,6 m, denetim ışınlamayı yürüyüş saymaz). Ders: aşama değişimiyle gelen çarpışma, o anda sahnede duran kişileri de denetler; yeni katı kurulduğunda yakındaki herkes için `Unclip.in_solid` sorulur.
- **Konuşan ile oyuncu arasına giren taşıyıcı (Bölüm 20 `=hit` VISAUDIT personhidden).** Görüş hattı yalnız replik başında ölçülüyordu; taşıyıcının itme kayması replik sürerken hatta giriyordu. Düzeltme: `_canli_gap` canlı kamera→konuşan çizgisini de sayar, itme kayması yalnız boşluğu küçültmüyorsa kabul edilir. Ders: görüş hattı denetimi replik boyunca geçerlidir; hatta giren her hareket canlı hatla sınanır.
- **Niko duvardan (Bölüm 24).** `_place_niko` yeni yeri seçerken eski yerden geçiş çizgisini sormuyordu. Düzeltme: `Unclip.crosses(önce, sonra)` ise ara nokta, o da olmazsa eski yer. Ders: kişiyi 1,5 m'den az kaydıran her yerleştirme yürüyüş sayılır ve geçiş sınanır.
- **Seyrek anonim gizleyici (Bölüm 20 `=hit`, ~25 koşuda 1).** Adsız bir StaticBody (4,8; 1,5; 11,4) konuşanı gizledi; kaynağı bulunamadı. `VISAUDIT hidden` satırına `src=` eklendi; yinelenirse kaynak adıyla görülecek.
- **36b geri çekilmesi, üçüncü kez (0.99.133 CI #351 VISAUDIT overlap (−17,7; 49,8)).** Sonda `--sonda36`, `$S/t36c.sh`/`t36e.sh` (20 ve 40 koşu, 20 FPS, 4 ve 6 kopya aynı anda); her sürüm aynı ölçütle karşılaştırıldı.
  - **(1) Kökü:** otomatik testte (zaman ölçeği 3) çıkış yürüyüşü bitmeden geri çekilme başlıyor. Köprünün üstündeki adama uzaklık sırasında ovadaki sıranın en arkası düşüyor, sıraya inenlerin akışına karşı aynı şeritte yürüyordu. Karşı karşıya gelen ikisi de `_yol_ver` ile öbürüne yol verdi ve 0,10 m'de süründü (CI'da 1 sn'yi geçti). Düzeltme: emir anında yalnız köprüdekilerin çıkış yürüyüşü durur (`_yurume_dur`). Köprüdekiler sırasız ve önce, bulundukları yerden eve gider (`_walk_bridge` geçilen noktaları atlar). İlk denemede herkes durduruluyordu; ovada yürürken durdurulan Giustiniani'nin 0,3 m yanında dondu.
  - **(2) Arkadaki adam:** öndeki başkasına yol verirken 0,12 hızla sürünüp 0,29 m'ye yaklaşıyordu. Adımdan sonra durmak yetmedi: yükte bir kare 0,4–1 m sürüyor. Düzeltme: yürüyen biri gidilecek yerin 0,75 m önündeyse adım hiç atılmaz (`_takipte_dur`, adımdan önce). Karşıdan gelen sayılmaz (`_yol_ver`'e kalır); kesişen yollarda ve üst üste durumda listede önce gelen geçer. Yalnız aynı yöne gidenler sayılınca dolanma bacağında yana yürüyen öndeki atlanmıştı. Kalan tek karelik dokunuşlar (köprü başında bacak sonunda) 0,05 sn sürüyor. Bunları da kapatmak için "0,45 m içindekine yaklaştıran adım atılmaz" kuralı denendi; varış yerlerinde yeni yakınlaşmalar doğurup eşik altı süreyi 0,25 sn'ye çıkardı, geri alındı. Ders: her ek kural zamanlamayı kaydırır; ölçütle (40 koşu) kötüleşen değişiklik geri alınır.
  - **(3) Yakma repliği:** zamanlama değişince yakma repliği (D36_G_BURN) çıkış yürüyüşü sürerken başlayıp personhidden verdi. Giustiniani artık herkes yerine varınca konuşur; normal oyunda bekleme yok.
  - **Ders:** "yol ver" ve "yavaşla" iki tarafta aynı anda tetiklenince kilitlenme sürünmeye döner; karşılıklı durum ayrıca denenir. Sondanın ölçütü denetim satırı değil, 0,35 m altında kalınan en uzun süre ve en kısa mesafedir: 20 koşuda denetim 0 iken yakınlık 39, en kısa 0,10 m'ydi. Yürüyüşü değiştiren düzeltme bütün aşamalarda (yalnız düzeltilen anda değil) denetimle yeniden koşulur; zamanlama kayınca başka bir replikte kadraj açığı çıkabiliyor.
- **İzlenmeyen `.uid` dosyaları birleştirmeyi durdurur (0.99.134, G25).** Godot 4.4 içe aktarmada her betik için izlenmeyen `.gd.uid` üretir. Yardımcı aynı yolları kendi kimlikleriyle kaydedince `git merge` "untracked working tree files would be overwritten" deyip durdu (yedi dosya). Çözüm: yalnız çakışan yerel `.uid`'leri sil, yardımcınınkini al (kimlik değişse de sahneler yol yedeğiyle bulur), içe aktar, parse. Ders: birleştirmeden önce `git status` izlenmeyen `.uid` listesine bakılır; yeni betik ekleyen yardımcı `.uid` dosyasını da kaydeder.
- **Tripo görevleri anahtara bağlı (1 Aralık).** Anahtar değişince eski görev kimlikleri ("Task not found") kullanılamaz; yeniden iskelet ya da animasyon için model dosyası (GLB) yüklenir. Üretim betikleri her adımın çıktı dosyasını yerelde saklar; görev kimliğine yalnız aynı koşudaki adımlar arasında güvenilir.
- **GitHub sürüm dosyası 2 GB'ı geçemez (0.99.134, CI #353).** Testler geçti, Windows/Linux/kurulum yüklendi, macOS zip'i (iki işlemcili ikili + paket) yüklenirken GitHub HTML hata sayfası döndü; açık depoya aktarma ve `guncelleme.json` adımları koşmadı. Paket 1,72 GB'tı: seslendirme 990 MB, G-model dokuları 425 MB (kayıpsız içe aktarım), müzik 112 MB. Çözüm: `assets/models/g` dokuları kayıplı WebP 0,9 (425 → 88 MB; önce/sonra PSNR 43–51 dB, ortalama fark 0,2–1,3/255, `tests/_model/doku_kiyas.tscn`). İş akışına aynı düzeltmeyi yapan adım eklendi; sonradan gelen modeller de küçülür. Ders: her sürümde dosya boyları (`ls -la dist`) 1,9 GB eşiğine karşı izlenir; büyüyen tek kalem bulunur, sınır aşılmadan önlenir.
- **Stüdyo parıltısı yanılgısı (1 Aralık, mekân paketi).** `tests/_model/esya_kare` stüdyosunda `GameState._on_node_added` → `Look.apply_env` her WorldEnvironment'a parıltı, renk düzeltmesi ve SSIL ekliyor. Açık zeminde ince parçalar (direk ucu, dal) beyaza boğuluyordu. Direkleri bozuk sanıp yeniden ürettirdim (~150 kredi boşa). Çözüm: stüdyo bir kare bekleyip Look'un eklediklerini kapatır. Ders: üretilmiş bir modeli "bozuk" saymadan önce doku rengini yükseklik boyunca örnekle; stüdyo ışığı oyunun görünüş katmanından bağımsız olmalı.
- **Eşya bebeğin yerinde kalınca gerçek boy model gövdeyi keser (0.99.135, G27 denetimi).** GDeri'de el eşyaya gider, eşya bebeğin ön koluna bağlı kalır. Bebekte kısa kılıç ucu yukarı-içe omza yaslanır; modelin gerçek boy namlusu kaftanı ve yüzü kesti, meşale yüze girdi, mızrak öne yattı ve dibi 47 cm havada kaldı. Çözüm (`g_deri.gd` `_dinlen`):
  - Ön kol sarkarken eşya gövdeye göre sabit yönde durur, tutuş noktası çevresinde döner.
  - Kolun erimine çekilir; kol gerilmez, el 1,4 cm.
  - Kol kalkınca ve dövüşte bebeğin yönüne yumuşakça döner.
  - Ders: bebek için ayarlanmış eşya yönü modele olduğu gibi aktarılmaz; yandan kare ve "eşya alt noktası / başa uzaklık" ölçüsüyle denetlenir.
- **Test sahnesinde "koşan" kişi koşmuyordu.** `kavrama_kare` kişiyi kare başına 1/30 sn hızıyla kaydırıyordu. Rig hızı gerçek kare süresinden hesaplıyor; yavaş xvfb'de hız eşiğin altında kaldı, bacak oynamadı. G27'nin yürü/koş kareleri aslında duran kişiydi. Çözüm: kare çekimlerinde `--fixed-fps 30`. Ders: hareket kanıtı karesinde bacak duruşuna bak.
- **`get_meta(ad, null)` her karede motor hatası basar.** Godot 4'te varsayılan null verilince eksik anahtar hata sayılıyor; 20 bölüm koşusunda 12 bin satır çıktı. `has_meta` ile oku. Ders: koşu günlüklerinde `^ERROR` satırları da sayılır, yalnız SCRIPT ERROR değil.
- **Elden çıkan eşyanın kavrama noktası denetime kaldı.** Bölüm 3'te Hikmet çay bardağını verince iki kare boyunca KAVRAMAAUDIT "avuç 38 cm" çıktı (seyrek). Eşya elden çıkınca kavrama noktası silinir.
- **Bulut yardımcısı "Faz 0 TAMAM" yazmadan durabilir.** G27 testlerini arka planda bırakıp iki saat boşta kaldı, sonra kendiliğinden sürdü (kucak/çimdik tutuşu). Beklerken kusurlar ana oturumda ayrı dalda düzeltilir; yardımcının sonraki kayıtları o dala birleştirilir (aynı dosyada çakışma olabilir). Yardımcıya bulut oturumundan mesaj gitmez.
- **CITYCHECK 31o "açık nokta yok (2)" (tam135, seyrek).** Ek ölçüm noktaları yalnız ilk noktada, o anda 40–85 m ötede yürüyen kişilerden seçiliyordu; erimde tek yürüyen varsa ölçüm iki noktada kalıyordu. Tek başına 3/3 temiz. Ölçüt aynı (3 nokta), eksik kalırsa arama sonraki noktada sürer; 3/3 temiz. Ders: denetimin kendi örneklemesi tesadüfe bağlıysa sağlamlaştırılır, ölçüt gevşetilmez.

- **İstemdeki metre ölçüsü modele geçmez (2 Aralık, şehir evleri).** Tripo ev kitinin 32 modelinde istem "cephe 4 m, derinlik 8 m" diyordu. Ölçünce dar sıra evler kareye yakın çıktı, boyları %30–130 fazlaydı. Eksen başına sıkıştırma kapıyı insana göre küçültür. Çözüm (ev3): oyunun kendi prosedürel evi stüdyoda çekilir, Tripo "aynı biçim, gerçekçi" diye dönüştürür, 3B'ye çevrilir, Blender'da prosedürel AABB'ye oturtulur. Kapı, pencere, çıkma, sundurma ve çatı oyunla üst üste gelir; düzeltme %1–15. Ders: çarpışmaya oturacak her yapı oyunun kendi biçiminden türetilir; serbest istemle üretilen model "ölçülü" sayılmaz, önce ölçülür.
- **Stüdyo kipi oyunun kipiyle aynı olmalı.** Ev stüdyosunda `IstSehir.v2` kapalıydı. Tek katlı evlerin çatısında saksılı pencere asılı göründü, oyunda hata sanıldı. Oyunda v2 kipi saçak üstüne pencere kurmaz. Ders: stüdyo ve sonda sahneleri bayrakları oyunun o sahnedeki değerleriyle kurar; "oyunda da var mı" kontrolü bayraklarla yapılır.
- **T-poz resmi tam boy denetlenir.** `s1977_erkek` T-poz resminde dört kol vardı (aşağı sarkan eski kollar kalmıştı). 3B karesinde "ellerde siyah nesne" diye göründü. Ders: karakterde T-poz resmi de sayfaya girer; kol ve el sayısı sayılır.
- **Dokulandırma eski üst üste binmeyi açığa çıkarır (21o).** Kuyu tabanı ilk tünel diliminin tabanıyla 1 m üst üste biniyordu. İkisi aynı renk ve malzemeyken ZFIGHT denetimi yakalamıyordu. G26b dilim tabanına moloz dokusu verince yakaladı. Çözüm: kuyu tabanı dilimin başladığı yerde biter, aynı dokuyu alır. Ders: bir yüzey dokulandırılınca çevresi ZFIGHT'la yeniden taranır.
- **Yarım yüklenmiş kaynak (tam136).** Yoğun yükte bölüm kapanırken `surface_get_arrays` boş dizi döndü; `GModel` tepe, yüzey ve çoklu pişirmede korumasız okuyordu (Nil → PackedVector3Array, 6 c ve 16 leb; tek başına çıkmıyordu). Koruma eklendi; 8 eşzamanlı koşuda temiz.
- **Arka plan bekçisi süre sınırı.** Süre verilmeden arka plana atılan bekçi 30 dakikada durur ve beklenen olay kaçar. Bekçiler en uzun süreyle kurulur.
- **Basit eşyada görsel üretici sapabilir.** "Düz krem kartvizit" telefon olarak üretildi. Kutu kadar basit eşyaya model gerekmez; prosedürel kalır.

- **Paket kataloğu eski kopyadan kurulursa başka işin kayıtları düşer (2 Aralık).** ev3 paketleme betiği kataloğu yerel `origin/wip/gmekan-paket` başvurusundan okuyordu; arada kol modelleri pakete girmişti ama başvuru güncellenmemişti. 110 ev dalgası kataloğu kolsuz yazdı. Çözüm: betik okumadan önce dalı çeker; kayıtlar geri kondu. Ders: ortak katalog yazan her betik dalın SON hâlinden okur, yazdıktan sonra kategori sayılarını denetler.
- **Altı parmaklı el (Tripo).** Yandan çizilmiş el resminde üst üste binen parmaklardan model altıncı parmak çıkardı (`kol_tolga_kaftan`); G28b'nin ölçümü buldu. Çözüm: el sırtı yukarı, beş parmak ayrık istemiyle yeniden üretim. Ders: el/ayak modellerinde parmak sayısı ölçülür; çizim istemi parmakları ayrık gösterir.
- **Çalıştırma izni olmayan betik `nohup` ile sessizce düşer.** `nohup ./yap.sh` "Permission denied" ile hemen çıktı, bekçi bitmeyen satırı bekledi. Arka plan işleri `bash betik.sh` ile başlatılır ve ilk dakikada günlüğü kontrol edilir.
- **Kayıtlı `.translation` CSV'den geri kaldı (2 Aralık).** Yaratıcı Menüsü dizesi `strings.csv`'ye eklendi, ama içe aktarmanın ürettiği `strings.*.translation` kaydedilmedi; tam paket betiği de bunları her koşuda kayıtlı hâline geri alıyordu (`git checkout`). Sonuç: düğme anahtar adıyla görünecekti. Ders: dize eklenince yeniden üretilen `.translation` dosyaları aynı kayıtta gider; ikili dosyada yeni metin `grep` ile doğrulanır.
- **"Ya hep ya hiç" kuralında tek eşlemesiz kişi bütün sahneyi bebeğe çevirir.** 6'nın pazar tüccarı (SPK_MERCHANT) ve 6 → 7 geçişindeki fessiz Tolga hologramı, 15'in pijamalı Tolga'sı modelsizdi; bölüm başına tek koşu bunları göstermedi (çeşit ve geçiş: `=next`, `=pyjama`). Ders: kapsam taraması bütün çeşitlerle ve bölüm geçişleriyle koşulur; Tolga yüzlü kişi kılığa göre (fesli/fessiz/kaftan/pijama) eşlenir.
- **Otomatik testin anlık kipinde el pozları donar.** Bölüm birkaç gerçek kareyle geçtiği için zamanlayıcıyla bırakılan `reach_grab` sonraki işe kadar sürüyor, sol el göz hizasında "yumruk" gibi kalıyordu (yalnız test karelerinde; oyunda 0,5 sn'de bırakılır). Başsız koşuda el canlandırması hiç çalışmadığı için iz yalnız xvfb'de alınır; en hızlı yol görünen ağları yollarıyla dökmek. Ders: kare kanıtında garip el → önce `free_hand`/`_grab` durumunu dök.
- **Model tüfekte ağız ve kabza prosedürel ölçülerle aynı yerde değil.** Model, prosedürel kutuya sığdırılınca namlunun ağzı 3,8 cm aşağıda, kundak kesiti farklı yerde kaldı; eller ve boynuz yanlış noktaya gidiyordu. Ders: model değiştirilen eşyada tutuş ve ağız noktaları modelin kesitinden ölçülür (`MUZ_MODEL`, `TUT_*`).
- **Yardımcıya sonradan dosyayla düzeltme ulaşmaz.** G31'e paket dalına konan düzeltme notu, G31 o dalı bir daha birleştirmeden bitirdiği için hiç okunmadı. Ders: düzeltme ancak yeni görev yazısıyla (yeni yardımcı ya da görev yazısında okunacağı yazılı dosya) iletilir; sahibine giden kareler her zaman danışman gözüyle tam boy denetlenir.
- **Tam paket koşarken çalışma ağacında düzenleme yapılmaz.** Paketin her testi yeni bir Godot süreci açıp betikleri çalışma ağacından okur. Paket sürerken `blades.gd`'ye yazılan, henüz denenmemiş kod (türü çıkarılamayan döngü değişkeni) iki teste (32o, 32o=cracked) "Parse Error" olarak girdi. Düzenleme hemen geri alındı, kopyada tamamlandı; iki test paketten sonra son kodla yeniden koşuldu. Ders: paket sürerken yalnız kopyada çalışılır (`/root/is/...`), ağaca paket bitince konur.
- **Yükleme denetimi, paketin yanında ağır iş koşarken yanlış alarm verir.** 17o açılışında 7,7 sn'lik boşluk (`w1453_lod>props`) çıktı; o sırada aynı makinede Blender ile 184 ev modeli yeniden boyutlanıyor ve kıyas sayfası çiziliyordu. Önceki paketlerde 17o'nun en uzun boşluğu 1,0–1,3 sn idi. Ders: paket koşarken makineye başka ağır iş verilmez; böyle bir satır çıkarsa bölüm tek başına ve 4'lü yükte yeniden ölçülür, sonuca göre karar verilir.
- **Yarım yüklenmiş kaynak yeniden (tam139).** 0.99.136'da yalnız `GModel` korunmuştu; tam139'da 10b `=next` açılışında aynı hata başka bir okumada çıktı ("Nil → PackedVector3Array"). 21 yeniden koşuda (tek, 4'lü, 8'li yük) çıkmadı, yığın izi alınamadı. Çözüm: `surface_get_arrays` sonucunu döngü içinde türlü değişkene okuyan 21 yerin hepsine aynı koruma (dizi boş ya da köşe dizisi yoksa yüzey atlanır; geçerli veride davranış aynı). Ders: bir koruma eklendiğinde aynı kalıbın bütün kopyaları aranır (`grep "PackedVector3Array = .*\[Mesh.ARRAY_VERTEX\]"`), tek yer düzeltilip geçilmez.
- **Ok demeti inceldi, avuç havada kaldı.** Yeni demetin yarıçapı 9 cm'den 5 cm'ye indi; Bölüm 26'da sol elin hedefi eski demetin yüzeyine göre ayarlıydı, 4 cm yukarıda kaldı. Hedef taşıma düğümünün yerel ekseninden yeniden hesaplandı. Ders: elde tutulan bir eşyanın ölçüsü değişince ona bağlı el hedefleri (`free_hold`, `hold_both`) aynı kayıtta yeniden ölçülür.
- **Paket boyutu sürümden önce ölçülür (0.99.137).** Yeni karakter, kol ve (bayrağı kapalı) ev modelleriyle Windows exe'si 1.657 MB'tan 2 GB'ın üstüne çıktı; testler geçti, NSIS "failed creating mmap" ile paketlemede düştü (CI 46967421689). En büyük kalem seslendirmeydi (11.600 dosya, 128 kbps mono, 1,01 GB). Çözüm: CI'da paketlemeden önce 64 kbps mono (~0,5 GB kazanç; depodaki dosyalar aynı). Ders: her sürümden önce içe aktarılmış boyut klasör başına toplanır (`.import` dest_files), 0.99.136'nın exe boyutuyla karşılaştırılır; 1,9 GB'ı geçen aday yayınlanmaz.
- **Talim bitiricisinde arkadaş kayıyordu (42b, CI).** Leon her yere serilişte ~1,5 m geri kayıyor, bitirici adımları arasında yerine dönmüyordu; üç adım sonra kulenin önündeki merdiven balyalarına varıp yerde yatarken söylediği replik balyanın ardında kaldı (VISAUDIT meshhidden; yerelde 4 koşuda 1). İlk denenen halka sınırı yanlıştı: dersler halka kenarında yapılıyor, ışınlama 41o/42b blok dersinin dizilişini bozdu (kukla hocayı kapattı). Doğrusu: her adımın başında kararmayla yerine dizmek. Ders: düzeltme "neden"i ölçülmeden kurulmaz (iz satırıyla gerçek konumlar ölçüldü), yan etkisi aynı yükte değişikliksiz/değişiklikli koşuyla karşılaştırılır.
- **Bebek hareketi modele aynen aktarılınca "A-pozu" (0.99.138, sahibinin ekran görüntüsü).** Konuşma jestleri iri, yuvarlak bebek gövdesi için yazılmıştı (kollar 0,6 rad yana açılır). GDeri dönüşleri aynen aktarınca ince model kollarını yana kaldırıyordu; sahibi bunu "animasyonsuz, A-pozunda" diye gördü. Tek tek karelerde değil, konuşma anlarında görülür. Ders: bebek pozlarından modele geçen her hareket grubu (jest, iş, duruş) modelin konuşma anında ayrı kare dizisiyle denetlenir; modelli rig'e ayrı jest tablosu (eller önde, dirsek bükük).
- **Eşya bağlama yolları modelden habersizdi.** GDeri yalnız dirsek pivotunun çocuğunu "elde" sayıyordu; koltuk altı (üst kol pivotu), bağdaşta kucaktaki kitap (gövde) görülmüyor, eşya gizli bebeğin yerinde havada kalıyordu. Çocuk modelde ek olarak bebek yetişkin boyunda, model 0,8: eşyalar ve avuç noktaları yetişkin yerinde. Ders: her bağlama yolunun (equip, hold_item, tuck, carry, set_activity araçları, emote eşyaları) modelde karşılığı olmalı; genel denetim (`GDERIAUDIT_ADAY tur=esya_havada`: görünür eşya kutusuna avuçtan/üst koldan uzaklık) tam pakette tarar; çocuk modelde bebeğin gövdesi de küçülür.
- **Model kol adları bebeğe ayna olabilir.** `_hazirla` bebeğin sol kolunu modelin R_ zincirine bağlayabiliyor (omuz işaretine göre). Kemik adından yan hesaplayan ilk koltuk kodu kitabı öbür kolun altına koydu. Ders: yan her zaman eşlenmiş zincirden (z["s"], z["yan"]), kemik adından değil.
- **Kare testinde GDeri seyreltmesi.** Kamera kişiye yaklaştıktan hemen sonra çekilen karede eller boştaydı: GDeri kameraya uzaklığı yarım saniyede bir ölçer, uzaktaki kişide (seyrek > 2) kol yazmaz. Ders: kare testleri kamerayı taşıdıktan sonra ≥ 0,6 sn bekler.
- **Kapatılan özellikte eski yol da denetlenir.** G30 hayvanlarından yalnız atlar açıldı; öküzler prosedürele döndü. G30'un yeni iç içe denetimi eski öküzde 0.99.137'den beri olan bir çakışmayı buldu (2: kızak yolu kenarındaki kütük yığını öküz takımına giriyordu, 1 m pay 2,4 m'lik yığına yetmiyordu). Ders: bir türü kapatınca o türün eski yolu hedefli koşulur (bölüm × çeşit), yeni denetimler eski yolda da çalışır.
- **Kontur iç kıvrımda "çatlak".** Ters kabuk kontur sarığın ortasındaki kıvrımda ön yüze taşıyordu (Fatih'in sarığında alnına inen kara çizgi). Bakış ışını boyunca 3 cm geri itme silüeti bırakıp iç çizgileri örttü. Ders: kontur kalınlığı ve maskesi değişince sarıklı/miğferli yakın plan karesi zorunlu.
- **Uyarılı tehlike, sahnenin genel döngüsüyle aynı nesneyi paylaşıyordu (26o =lose, tam140).** Kızgın yağ uyarısı (OilHazard) merdivenin yanındaki kazanı devirir; bölümün dalga döngüsü (`Chapter26._pour_loop`) de kazanları sırayla deviriyordu. Uyarı, kazan o anda doluyken gelirse `WallFight.pour` 0 döndü: uyarı çıktı, yağ inmedi (dört koşuda bir). Oyuncu için de kusur: uyarılır, kaçar, hiçbir şey olmaz. Ders: oyuncuya ayrılmış tehlikenin nesnesi (kazan, top, merdiven) genel döngülerin dışına alınır (`ayrik`); tehlike "döktüm" diyemezse sessizce geçmez, iz satırıyla bakılır.
- **Başsız testte iş parçacığıyla yükleme çökmesi (15 =sealed, tam140).** Önden yükleme (`GModel/EsyaModel/HandRig.on_yukle`, `load_threaded_request`) ana iş parçacığı bölümü kurarken ağ ayırıyordu; sahte çizicinin ağ kaydı iş parçacığına dayanıklı olmadığından "Attempting to initialize the wrong RID" ile sessiz çöküş (koşunun hiçbir satırı yok; tam paket "fail=1" diyor ama FAIL satırı yok). Altı koşuda bir. Ders: parça "fail=1" verip FAIL satırı yoksa her koşunun PASS satırı listeyle eşlenir (eksik = sessiz çöküş); başsız kipte iş parçacığıyla kaynak yükleme kapalı.
- **Denetim sınırı değişince testin ölçtüğü şey de değişir (YUZTEST, tam140).** Konuşmada ağız açıklığı sınırı (0,8; Tolga/Giustiniani 0,5) eklenince yüz testi 27 modelde "çene inişi az" dedi: test verinin tam açıklığını oyun kodundan ölçüyordu. Doğrusu iki ayrı ölçü: verinin tam açıklığı (sınırsız) ve oyundaki sınırın gerçekten uygulandığı (oran; çene ucu yay çizdiği için yarım açıda ~%55). Ders: oyun koduna konan her sınır testin ölçtüğü yoldan geçiyorsa test aynı kayıtta güncellenir; tam paketten önce o testin kendisi koşulur.
- **Tam paketteki sayım satırı listeyi göstermez (ESYAEL).** `run_tests.sh` GDERIAUDIT_ADAY satırlarını yalnız `GDERILISTE=1` ile basar; tam140'ın "ESYAEL=0" sayımı bu yüzden anlamsızdı. Ayrı tarama (69 koşu, varsayılan çeşitler + 17e) iki aday buldu: oturan Galileo'nun dürbünü avuçtan 23 cm (3, 17), 21'de madencinin kandili 9–10 cm (karede tabanından tutuyor: kabul). Galileo'nun kökü: Büro konuğunun dirsek eşyası modelin eline taşınacakken bebek eşya yüzünden zaten "tutuyor" sayılıyor, taşıma atlanıyordu. Taşımayı herkese açmak ayaktakileri bozdu (Kolomb'un haritası, Shakespeare'in tüyü elden kaydı; önce/sonra karesiyle görüldü): yalnız oturanlara. Ders: genel bir yolu açmadan önce aynı vitrinde önce/sonra karesi; denetim sayımı satırlarla doğrulanır.
- **Nokta sorgusu ince katıyı kaçırır (0.99.138 CI, 10b/43o tavuk).** Kümes tavuğu hedefini kümesin tam dikdörtgeninden seçiyordu; hedef çitin üstüne düşünce gövde ortasındaki nokta sorgusu 12 cm'lik çit katısını kaçırdı, baş ya da kuyruk çite girdi (`VISAUDIT icice`). Yerel tam pakette çıkmadı, CI'da iki bölümde birden çıktı. Ders: gezinen bir canlının alanı engelin kalınlığı + gövde yarıçapı kadar içeride olmalı; "önü dolu mu" sorusu nokta değil gövde biçimiyle (küre/kapsül) sorulur. Rastgele hedefli davranış yerelde birkaç koşuda temiz çıkabilir: düzeltmeden sonra aynı bölümü en az 6 kez koş.
- **Karedeki "beyaz kare" karakterde değil, ekranın ortasındaydı (0.99.139, 17e).** Üç ayrı karede üç ayrı karakterin göğsünde aynı boyda beyaz kare: önce kitabın sayfa kutusu, sonra talaş sanıldı. Ölçüye bakınca hepsi 1600×900 karenin tam (800, 450) noktasındaydı: nişangâh. Ders: bir kusur her karede aynı ekran boyunda ve yerindeyse önce kullanıcı arayüzüne bak (nişangâh, işaretçi, rozet); sahnede aramadan önce ekran koordinatını ölç. Nişangâh artık yuvarlak, konuşmada ve çekimde saydam.
- **"Hâlâ hata var" diyen sahibine kareyi göstermeden önce bütün öğelere tek tek bakılır (0.99.139).** Yalnız düzeltilen öğeye (kitap, kollar) bakmıştım; sahibi kalanları gördü. İkinci göz (Fable) aynı kareler üzerinde 15 kusur daha buldu: beyaz el, havada bıçak, köpük topları, selfie çubuğu ile defter üst üste, QTE yazısı konuşanın yüzünde, kutu terlik, görünmez taburede oturan hoca, kucak boşluğuna uzanan eller. Ders: her kare tam boy, öğe öğe (çevre, eşya, el, ayak, parçacık, arayüz) ve her seferinde ikinci göz; "düzelttiğim şey iyi görünüyor" yetmez.
- **Kavrama tablosunda olmayan eşyayı model eli tutmaz (0.99.139, Vlad).** Elle kurulmuş çakı ve sopa (Person "whittle") Kavrama tablosunda yoktu: model eli bebeğin avucuna gidiyor ama kapanmıyor, eşya elin yanında havada kalıyordu. İş aleti `Items.attach_tool` ile verilir (tablo türü "arac"), özel eşya tabloya tür olarak girer ("sopa"). Ayakta okunan kitap ve koltuktaki kitap da avuç/kenar tutuşuna bağlandı (`_kavra_son`): yalnız el konumu yetmez, elin yönü ve parmak pozu da.
- **Oranlar omuz boyuyla (0.99.139, okuma).** Okunan kitap omuzların 0,3 m altına sabit konuyordu; çocukta bu bel hizasıydı, eller aşağı uzanıp dirsekler yana açılıyordu. Kişiye göre değişen her ölçü (iniş, öne uzaklık) modelin kendi boyundan türetilir.
- **Bebeğin "yerde bağdaş"ı aslında çömelmeydi (0.99.139).** Uyluk öne yatay, baldır dik geri: model kalçası topuklarının üstünde, minderden havada. Gerçek bağdaş: uyluk dışa-öne, baldır karşı uyluğun altında yatay; açılar yönlerden çözülüp kuaterniyonla yazılır. Bacağın Y açısı büyük olduğu için ayağa kalkışta Euler bileşenleri tek tek sıfırlanmaz (garip ara pozlar), kuaterniyonla döner (`_set_xz`).
- **Çizgi film parıltısı ve kenar ışığı ince parçaları beyaza boğar (0.99.139).** Güneşe dönük avuç ve ince parmaklar toon parıltı (0,5) ve kenar ışığıyla (0,22) yüzden belirgin beyaz görünüyordu; doku rengi tendi (ölçüldü). Parıltı 0,2, kenar ışığı 0,12.
- **Ardışık `show_prop` birbirinin üstüne biner (0.99.139).** Bekleme süresi dolmadan gösterilen ikinci eşya ilkinin önünde/arkasında kalıyordu (selfie çubuğu + defter; defter + tarih kitabı). Yeni eşyadan önce `drop_prop()`.
- **Kameraya yakın parçacık ekranı kaplar (0.99.139, havuza düşüş).** Düşen oyuncunun önünde metre boyunda köşeli beyaz küreler. Parçacık küçük, yeterli dilimli, saydam ve `distance_fade` ile kameraya 1,5 m'den yakınken solar.
- **STREETCHECK kare süresi ölçümü dört paralel parçada yükten düşebilir (0.99.139).** tam141 parça 3'te "CityLife kare süresi StreetEye açıkken %24 arttı" (tam140'ta %20). Makine boşken iki kez: +%1,9 ve +%4,5, PASS. Ders: süre ölçen denetim tek başına yeniden ölçülmeden "kusur" ya da "geçti" denmez; parça çıkış kodu özetteki FAIL sayımına ek olarak okunur (özet FAIL=0 iken parça 3 çıkış 1 idi).

- **Beyaz el doku değil ışıktı (0.99.140, 17e).** Hocanın, Vlad'ın, şehzadenin elleri karede bembeyaz ("eldiven"). Doku ölçümü el L* ≈ 58 (yüz ≈ 45), beyaz piksel yok; deneme sahnesi (`tests/_karakter/el_beyaz`) güneşli ve güneşsiz aynı eli çekti: güneşsizde ten, güneşte beyaz (toon ışığı açık teni doyuruyor). Önce dokuyu boyamak denendi: kemik ağırlığıyla seçilen üçgenler UV'de yama yama leke yaptı (bırakıldı). Çözüm köşe renginde: el/parmak kemiklerine ağırlıklı köşeler ağırlıkla yumuşak EL_TON'a çekilir (bilekte dikiş yok). Ders: "doku mu ışık mı" sorusunu önce aynı modeli iki ışıkta çekerek ayır; dokuyu üçgen seçimiyle boyama dikiş ve leke yapar.
- **Çatı altı ışığı tek başına yetmedi (0.99.140).** Karakter malzemesi gölge almadığı için köşk içinde de tam güneş görüyordu; çatılı iç mekân kaydı (`GDeri.cati_ekle`) kişiyi güneşin aydınlatmadığı katmana geçirir (iz: `GDERICATI ... ic=true`). Ama beyaz elin asıl kökü bu değildi (bkz. üstteki madde): bir düzeltmeden sonra kare değişmiyorsa kök başka yerdedir, iz satırıyla doğrula.
- **Bayat bayrak (0.99.140, Vlad'ın açık kolu).** Boşta kol düzeltmesi "bu karede IK var mı" bayrağına (`ik_bu`) bakıyordu; bayrak yalnız katman 2'de yazılıyor, katman 1'e (kendi animasyonu) dönen kişide son değer kalıyor ve düzeltme hiç çalışmıyordu. Katman başına geçerli olan durumu o katmanda yeniden hesapla.
- **Bağdaş bebekte doğru, modelde çömelme (0.99.140, 17e ders).** Şehzade, hoca ve öbür uzun giysililer yere oturunca model çömelip elleri yerde duruyordu; yazma defteri "sol dize" konunca kitap gövdenin arkasına gitti. Kök: bebeğin bileği modelin kalçasının dibine düşüyor, modelin baldırı uyluğundan uzun; iki kemikli çözüm dizi kalçanın arkasına ve havaya atıyordu. Çözüm: bağdaşta ayak hedefi bebeğin uyluk/baldır yönleri modelin kendi kemik boylarıyla izlenerek kurulur, diz o yöne. Ders: eşyayı kemiğe göre konumlamadan önce o kemiğin dünyada nerede olduğunu yazdır (dört yandan ve üstten tanı karesi: `tests/_karakter/yaz_tani`); "sol diz" sanılan nokta kalçanın arkasındaydı.
- **Uzun giysi listesi eski adlarla kalmıştı (0.99.140).** Etek ağırlığı (`ETEK`) G25b adlarıyla yazılmıştı; yeniden üretilen `sehzade2` ve sonradan gelen `gurani` listede yoktu, kaftan bacaklarla açılıp çadır gibi geriliyordu. Ad listesi tutan her yerde yenilenmiş adı da ara (eski adın kökü, `YENISI` eşlemesi); yeni model eklenince bu listeler de denetlenir.
- **Tripo iç yüzü kara boyar (0.99.140).** Eteğin altı ve bacaklar arası kıvrım dokuda kara; oturunca kucakta kara çanak. Köşe başına UV değiştirmek karışık üçgende UV'yi dokunun öbür ucuna süpürdü (cüppe eteğinde desen lekeleri). Çözüm üçgen başına: köşelerinin çoğu koyu olan üçgen astar olur, paylaşılan köşe çoğaltılır, astar rengi eteğin baskın renginden. İz koşusunda renklendirilmiş ağ disk önbelleğine yazıldı ve sonraki "temiz" koşu kırmızıyı okudu: iz değişkeniyle koşulan ağı ayrı önbellekle (ya da `GDERI_AG0`) koş.
- **Yanlış kök: "uzak yazı" aslında yakındı (0.99.140, Büro).** Atışma yazısı için 8 m görünürlük sınırı konuldu, karede yazı yine göründü; "görünürlük mesafesi işlemiyor" sanıldı. Ölçünce konuşan 4,5 m'deydi: sorun uzaklık değil, yazının o mesafede 8 piksel kalmasıydı. Çözüm ekranda sabit boy (`fixed_size`) + 7 m sınırı. Ders: karedeki nesnenin uzaklığını boyundan hesapla (boy / ekran oranı / 2·tan(fov/2)), varsayma.
- **Sabit bekleme kareyi yarıda çeker (0.99.140, değnek).** Uzanma önce hedefe dönüşle başlıyor; 0,75 sn'lik sabit bekleme eli yolun ortasında yakaladı. Hareketin bittiği koşul beklenir; uzaklık da günlüğe yazılır (`UZANMA el_mesafe`): ilk ölçüm 0,46 m çıktı, duruş yeri değneğe uzaktı.
- **Etek ağırlıklarında sıçrama = yırtık kumaş (0.99.140).** Etek köşelerinin bir kısmı bacağa, komşusu leğene bağlıydı; bağdaşta uyluk yatay dönünce üçgenler gerilip kucakta sivri parçalar, ayakta etek ucunda çentikler yaptı. Ağırlıkları ağ komşularıyla birkaç tur ortalamak (dikiş kopyaları tek düğüm sayılarak, yoksa dikişte yarık açılır) ikisini de giderdi. Ayrı "oturuş ağı" denendi (etek leğene bağlı): bacaklar kumaştan dışarı çıktı, geri alındı.
- **Gövde tepkisi kolları kilitlemesin (0.99.140, Halil).** Eğilme yalnız gövdeyi döndürür, ama tepki süresince `Rig.lock` arttığı için boşta kol düzeltmesi atlanıyor, kollar yana açılıyordu. Kilidin hangi tepkiden geldiği sayılır (`emote_govde`); yalnız gövde/baş oynatan tepkide kol düzeltmesi sürer.
- **Bebeğin elindeki eşyaya dönüşüm yazmak çizimi değiştirmedi (0.99.140, Vlad'ın sopası).** Sopa düğümüne her kare doğru dönüşüm yazıldı, iz satırları ve çizimden hemen önceki denetim (`RenderingServer.frame_pre_draw`) doğruyu gösterdi; kare ise sopayı başka yönde çizdi. Aynı dönüşümle kurulan taze kopya doğru yerde çıktı (kırmızı/yeşil karşılaştırma). Kök bulunamadı; çözüm ağları kopyalamak, bebeğinkini gizlemek. Ders: iz satırı "doğru" diyorsa ve kare yanlışsa, aynı dönüşümle bir işaret/kopya çizip karşılaştır; sayılara değil kareye güven.
- **Pabuç ayağa takılamıyorsa kabuk (0.99.140).** Pabuç modeli tek parça çift; köşe rengiyle boyamak sarı mestin üstünde turuncu burun yaptı (çarpma rengi değiştiremez). Ayak/parmak kemiğine ağırlıklı üçgenlerden normal yönünde 6 mm kabarık, aynı deriye bağlı bir kabuk kurulur; malzeme dokunun parlaklığını pabuç rengiyle boyar (deri dokusu kalır).
- **Minder kutusu kişiyi yutar (0.99.140).** Kişi döşemede, minder kutusu 5 cm üstünde: bağdaşta bacaklar minderin içinde, bel altı görünmüyordu. Oturanı minderin üstüne kaldır (`_minderde_otur`); minder modeli gelince yüksekliği (`MINDER_UST`) modelden.
- **Çekim 4 kare bekler, yazılımla çizimde 4 kare saniyenin yarısı (0.99.140, 17e).** Değnek savurma, el sallama, uzanış karelerde hep "bitmiş" çıkıyordu; zamanlama ne kadar ayarlansa tutmadı. Kök: kare alımı 4 kare + çizim sonrası bekliyor, kapta (xvfb, yazılımla çizim) kare başı 0,1–0,2 sn, yani oyun zamanı 0,4–0,8 sn ilerliyor. Çekim süresince `Engine.time_scale = 0` (oyun durur, çizim sürer). Ders: kısa hareketin karesini çekmeden önce hareketin kendi koşulunu bekle ve çekim anında zamanı dondur.
- **Uzun saplı tutuş eli hep kalçada tutuyordu (0.99.140, hoca).** Değnek/mızrak "ideal" tutuşu (el kalça ile göğüs arasında) bebeğin eli kalktığında da sürüyordu: değnek hiç kalkmadı. Bebeğin eli ideal noktadan yukarıdaysa model eli ona doğru karışır.
- **Disk payı doldu (0.99.140).** Çekim klasörleri (31 kare × 30 MB) ve eski git çalışma kopyaları (her biri 2,5–3,4 GB) birikti; yazmalar sessizce düştü. Çekimlerden yalnız önce/sonra ve ikinci göz turu saklanır; işi biten çalışma kopyası `git worktree remove` ile kaldırılır.
- **Tripo ağaç sınırı (0.99.140, Edirne).** Çizim gerçekçi yapraklı olsa da 3B üretim tacı yuvarlak öbeklerden kuruyor; "akıllı düşük poligon" kapalı, 40.000 yüzde de aynı. Nar ağacı aynı çizimden üç kez "internal error" verdi. Ağaçta yeniden üretim yerine en iyi sürüm kullanılır, sınır rapora yazılır.
- **Bağdaşta kaftan kucakta duvar gibi kalkıyordu (0.99.140, 17e ders).** Önceki "etek ağırlığı" ve "yumuşatma" düzeltmelerinden sonra da şehzadenin kucağında koyu, sivri levhalar kaldı (Fable c21, c24). İşlemcide deri dönüşümüyle köşeleri ölçen tanı (`tests/_karakter/oturan_dizi.gd` `DIZI_KANAT`, `DIZI_KEMIK`) kökü gösterdi: kaftanın baldırın ÖNÜNDE sarkan kısmı baldır bükülme kemiklerine bağlı; bağdaşta baldır yatay dönünce kumaşın "önü" yukarı döner, kumaş kucakta dikilir ve iç yüzü görünür. Uyluğa daha çok ağırlık, kumaşı bacak eksenine toplayan ayrı oturuş ağı, diz çökme pozu denendi; hepsi başka bozukluk yaptı (geniş tepsi, kara delik, dizin önünde raf). Çözüm kemik pozunda: bağdaşta baldır bükülme kemikleri ve uyluğun diz ucundaki bükülme kemiği ayaktaki (dik) duruşlarında kalır (`_baldir_sarkit`), kumaş dizden aşağı sarkar; leğen ucundaki uyluk kemiği kucağı taşır. Baldırdan aktarılan etek ağırlığı da ana uyluk yerine o sarkan kemiğe gider (ana uyluğa giden etek ucu oturunca öne fırlayıp havada kopuk parça oluyordu). Uyluğun iki bükülme kemiğini birden sarkıtmak kişiyi bele kadar gömülmüş gösterdi. Ders: kumaşın neden kalktığını görmek için köşeleri o pozdaki gerçek yerlerinde ölç (hangi kemik, kucağın ne kadar üstünde); denemeleri beş farklı uzun giysiliyle önce/sonra yan yana çek, birinde düzelen öbüründe bozabilir.
- **Bıyık altı ağız (0.99.140, yeni Nihat).** Yüz aracının otomatik nirengisi ağzı bıyığın üstüne koydu; ağız kemiği orada açılsa bıyık yarılırdı. Önden çizimde gerçek ağız çizgisi büyütülüp ölçüldü, `olcu.json` "elle" alanına yazıldı; konuşma karesinde ağız bıyığın altında açılıp kapanıyor.

### Önbellek doğrulaması, yapılan değişiklikle çelişmesin (tam142, YUKLEMEAUDIT_KESIN)
- Etek astarı (üçgen başına astar) ağa kopya köşe ekliyor. GDeri ağ önbelleğinin "köşe sayısı kaynakla aynı mı" denetimi
  bu yüzden uzun giysili her modelde düştü: önbellek hiç okunmadı, etek (6 tur yumuşatma + doku açma) her yüklemede yeniden
  kuruldu. Bölümlerin ilk karesi 1,9 → 4,8 sn (Büro, 14, 15, 17, 10h, 12b, 23); testler geçtiği için ancak yükleme denetimi
  yakaladı. Çözüm: kayıtlı ağa kaynağın köşe sayıları üst veri olarak yazılır, denetim onunla yapılır.
- Ders: bir önbelleğe yazılan şeyin biçimini değiştiren her yamadan sonra "ikinci yükleme önbellekten mi geliyor"u ölç
  (aynı bölüm iki kez, ilk_kare_ms). Önbelleğe her koşuda yeniden yazılan dosya sayısı da işarettir (tam142: 117).

### Kaybetme testinde dövüşe kalkmayan seyirci, dövüşün yolunda durmasın (tam142, 37o =lose overlap)
- Test "lose"ta WaveRunner dost kaldırmıyor (ally_cap 0). Oyuncunun ardında duran bölük azapları yerinde kaldı; oyuncuyu geri
  iten Cenevizli ortadakinin içinde 1 sn'den uzun durdu. Gerçek oyunda kalkıp dövüştükleri için görünmüyordu.
- Çözüm: kaybetme testinde azaplar düellonun yolundan iki yana çekilir (sıra korunur, ip çekenlerin arka yerlerinden ≥ 1,5 m).

### "Zaten içindeyse serbest" kuralı duvara değeni duvarın içinden geçirir (tam143, 26 council_bad insolid)
- Düellocu adımı `Duelist._walk`: varılacak yer bir katının içindeyse adım atılmaz, ama "şimdi de katıdaysa" serbestti
  (sıkışanı kurtarmak için). Süpürme sorgusu (`cast_motion`) da başta değdiği katıyı saymıyor (Godot: başta içinde olunan
  gövde yok sayılır). Sonuç: duvara 0,2 m'den yakın duran (Unclip.spread 0,16'ya, geri çekilme 0,18'e koyabiliyor) düellocu
  adım adım duvarın içine yürüyor. Tanı sahnesinde yüzden 0,17 m'de başlayan düellocu 2,6 m'lik sur diliminin öbür yanına
  çıktı; 0,21 m'de başlayan durdu.
- Çözüm: `Unclip.solid_depth` (görünen katıya en derin giriş, `collide_shape` çiftlerinden). Değen düellocu yalnız girişi
  artırmayan adımı atar: dışarı çıkar, duvar boyunca kayar, içeri giremez. Aynı tanıda içeriden başlayan dışarı çıktı.
- Ders: "sıkışan kurtulsun" diye konan muafiyet, sıkışmayı derinleştiren hareketi de serbest bırakmamalı; ölçüt "katıda mı"
  değil "katıya daha mı derin".

### Çekilen kişinin yolu engelin üstünden geçsin (tam143, 17 two insolid)
- Sudan kayığa çekilen denizci tek yayla oturağına gidiyordu: yayın tepesi su ile güvertenin ortası (güverte altı), ayakları
  küpeşte hizasında; bacakları küpeştenin içinden geçiyordu. Denetim yalnız gövdeye baktığı için ancak tepe anı küpeşteye
  denk gelince yakaladı (seyrek).
- Çözüm: yol kayığın kendi ekseninde üç parça: bordanın dışında küpeşte üstüne kalkar, küpeştenin üstünden aşar, sırasına
  iner (kayık sallanırken bayat dünya noktasına da inmez).

### Eşya modelinin yönü yordamsal eşyanın sözleşmesiyle ölçülür (sahibi 7 Ara: "herkes oku ters tutuyor")
- Yay modeli `Kavrama.MODEL["bow"]` "yan" ipucuyla düğüme bağlanıyordu; ipucu ters işaretliydi: kolları hedefe doğru kıvrık,
  kabza okçu yanında. Kiriş de modelde yoktu (yordamsal kiriş model takılınca gizleniyordu). Okçuların hepsi (kalabalık
  pişirme dahil) yayı ters tutuyordu; kavrama denetimi yalnız eli ölçtüğü için geçiyordu.
- Ölçü: modelin köşeleri "Bow" düğümü uzayında boy dilimleriyle (kabza z −0,07, uçlar +0,11; yordamsal yayda uçlar −Z).
- Ders: bir eşya modeli yordamsal eşyanın yerine takılırken yalnız tutuş noktası değil, eşyanın yönü (sırt/karın, ağız, uç)
  de yordamsal eşyanın sözleşmesine göre ölçülür; eksik parça (kiriş) modelde yoksa eklenir.

### Karakter oranları ölçülür, gözle "iyi" denmez (sahibi 7 Ara: "el ve vücut orantısız, özellikle Nihat")
- 157 modelin dinlenme ölçüsü: kol (omuz–bilek) medyan %27,4 (insan ~%32), el %12,9 (~%10,8), baş ~%16 (~%13). Tripo
  modelleri çizgi film oranlı; tek KOL_UZUN herkese aynı katı veriyordu, el ve baş hiç düzeltilmemişti.
- Çözüm model başına: kol KOL_HEDEF'e uzar (konumla), el ve yetişkin başı küçülür. Küçültme dinlenme düzenlemesidir:
  alt ağacın kemikleri köke doğru, köşeler ağda (önbellekli), deri bağları (bağ' = G'⁻¹·G·bağ). Kavrama ölçüleri dinlenmeden
  okunduğu için kendiliğinden uydu; avuç/parmak kalınlığı aynı katla.
- Ders: yeni bir model ailesi gelince boy/en gibi kol, el, baş, bacak oranları da tabloyla ölçülür; aykırılar listelenir.

- **Eşyanın yerini kollardan sonra değiştiren kod, ilk karede eli boşluğa uzatır** (tam144, 10a): okunan form göğsün önüne
  kolların IK'sından sonra yerleşiyordu; eline aldığı ilk karede form hâlâ bebeğin elindeydi, Nihat'ın kolu erimin sonuna dek
  uzandı ve kavrama denetimi düştü. Yerleştirme, onu kullanan kol hesabından önce aynı karede yapılır.
- **Kavrama geometrisi eşyanın biçiminden çıkar, tek eşyaya göre yazılmaz**: okuma tutuşu yatık kitaba göre yazılmıştı
  (kalınlık y'de); dik tutulan kâğıtta kabza ekseni sayfaya dik ve 3 cm yarıçaplı çıkıyordu. Kalınlık en ince eksenden alınır.
- **Denetim yalnız uygulanan tutuşu ölçer**: erim dışı kalan kabza yine de kayda geçiyor, el başka yerdeyken "avuç 4 cm" diye
  ölçülüyordu. Uygulanmayan tutuşta parmaklar rahatlar, kayıt silinir; kolun uzaması GDERIAUDIT'te ayrıca görünür.
- **İnce yaprak çimdikle tutulur; biçim eğik çocuk düğümün kendi uzayında ölçülür** (tam144): okunan form "yaprak mı" diye
  dış düğümün uzayında ölçülünce, okumaya 55° eğik duran kâğıdın kutusu kalın çıktı ve yaprak sayılmadı; iki el kâğıdı yumruk
  gibi sıkıyordu. Ölçüm eğik düğümde yapılınca başparmak okunan yüzde, işaret parmağı arkada kenarı tutar.

### CI kare sınırsız koşar; yerel paket 20 karede (0.99.140 CI düşüşü, 17e havada yürüyüş)

- **Yerel tam paket kareyi 20'de sınırlar, CI sınırlamaz (0.99.140 CI düşüşü).** `run_tests.sh` CI'da `MAXFPS` olmadan koşar;
  yerel paketler `MAXFPS=20`. Her karede örnekleyen denetimler (havada yürüme, itilme) sınırsız karede kısa anları yakalar:
  0.99.140 yerelde iki tam pakette temizken CI'da 17e'de üç kez düştü. Yayından önceki son kapı: `QUICK=1`, `MAXFPS` yok
  (CI'ın aynısı).
- **Hız, kareler arası değil son yer değişiminden bu yana ölçülür (0.99.140).** `Person._clear_way` önündekini yürüyenin hızıyla
  yana iter. Walker fizik adımında (60 Hz) yürütür; sınırsız karede çoğu karede kımıldamaz, kımıldadığı karede bir fizik adımı
  gider: adım tek karenin süresine bölününce hız 10–40 kat çıkıyor, itilen bir iki karede 0,3 m fırlıyordu. Sevinçle sıçrayan
  (havada) Radu, Vlad kalkarken havada yana kaydı. Süre birikir; havadaki (`airborne`) itilmez.
- **Görünen zeminin görünmez çarpışma kutusu "ground" işaretlenir (0.99.140).** G32 avlusunda çim ayrı bir düzlem, katı kutunun
  ağı gizli: `Unclip.standable` kutuyu "görünmez" sayıyor, yerde yürüyen (`Walker.ground`) basacak zemin bulamayıp yüksekliği
  yavaşça hedefe çekiyordu. Havuz kenarından inen şehzade 0,3 m'den süzüldü. Kutunun üstü çimle aynı yükseklikte:
  `set_meta("ground", true)`.
- **Taşınan kişi "airborne" olur (0.99.140).** Küpeşteden aşırılan denizci ayağı hiçbir yere basmadan çekilir; Hud'ın havada
  duran denetimi onu küpeşte üstünde duran sayıyordu (sevinç sıçrayışıyla aynı işaret).

### Taşınan kişi yürümüyor; görünmez güverte katısı zemindir (0.99.140 yeniden yayın öncesi, 19 havada tayfa)
- **Belirti:** CI'ın aynısı paket (QUICK=1, kare sınırı yok) 19 varsayılanda `VISAUDIT float ... act=arms_folded below=1.15`:
  gemide kollarını kavuşturmuş tayfa güvertenin 0,55 m üstünde (küpeşte yüksekliğinde).
- **Kök 1:** `Person._clear_way` hızı dünya konumundan ölçüyordu. Gemi ilerlerken güvertede duran tayfa 7 m/sn "yürüyor"
  sayılıp önündeki tayfayı yana itiyordu (iz: tek koşuda 142 itiş). Gövde yönü kodu zaten yerel konumu kullanıyordu
  ("taşıyıcı hareketi yürüme sayılmaz"); itiş kodu kullanmıyordu. Artık yer değişimi taşıyıcıya göre (yerel konum, ebeveynin
  dünya tabanıyla çevrilir); atlı için dünya konumu (at biniciyi taşır, atlı yine yol açar). Düzeltmeden sonra itiş 0.
- **Kök 2:** güvertenin katısı gizli (`deck.get_child(0).visible = false`; görünen tahta ayrı kutu, aynı yükseklik).
  `Unclip.floor_y` gizli katıyı zemin saymaz: itilen tayfanın yüksekliği küpeşte üstüne konuyor, sonra oradan güverteye
  itildiğinde zemin bulunamayıp havada kalıyordu. 17 ve 19 güvertelerine `set_meta("ground", true)` (saray çimi dersiyle aynı).
- **Ders:** aynı yükseklikte görünen bir yüzeyin çarpışması olan gizli katı her zaman "ground" işaretlenir. Hız ve yön ölçen
  her kod taşıyıcı (gemi, kayık, at) sorusunu ayrı cevaplamalı; bir kodun yerel konum kullanması öbürünün de kullandığını
  göstermez.
- **Açık (0.99.141):** 19 oylama sahnesinde kararmada yerine konan (0,5–1 m ışınlanan) tayfa yanındakini 0,42 m itiyor
  (önceden de vardı, denetime takılmıyor). Işınlanma eşiği otomatik testteki hızlı Stage taşımalarını etkileyebilir: tam paketle.

### 0.99.141: tutuşlar, buhurdan, okçu, duman, kamp atı, Halil2

- **Gösterilen kâğıt elin ortasında değil, elin ötesinde durur (0.99.141).** `Rig.hold_item` (okumadan) eşyayı bebeğin elinin
  ortasına koyuyordu; kâğıdın yarısı ön kolun üstüne yatıyor, yenin içinden geçiyor, model eli 50 cm ötede kalıyordu (kavrama
  karesi: işçi formu, kadın mektup). İnce yaprak bir kez kayar: dirseğe bakan kenarı avuçta, gövdesi bilekten öteye.
- **Test kurulumu oyundaki yolu izlemeli (0.99.141).** Kavrama karesindeki mızraklı-kalkanlı asker `Soldier`'dı; `Soldier.equip`
  "spear_shield" bilmiyordu, asker eli boş göründü. Oyundaki iki çağıran `Person` kullanıyordu. Aynı donanım adı iki sınıfta da
  aynı şeyi kurar.
- **Düz büyütmeli kontur Tripo ağında diken bırakır (0.99.141).** Eşya modellerinin `grow` konturu dikiş yerlerinde (kırık
  normaller) kenardan fırlayan kara dikenler yapıyordu (kalkan). Eşya modelleri konturuzsuz; karakterlerin konturu maskeli
  gölgelendiricide kalır.
- **Duman köşeli küreyle yapılmaz (0.99.141).** Buhurdan dumanı altı kenarlı küreydi; yakın planda köşeli gri toplar. Yumuşak
  yuvarlak billboard (`Vfx._soft_mat`), yükseldikçe büyüyüp söner. İnce zincirin konturu kara şerit gibi görünüyordu: kaldırıldı.
- **Kavrama yarıçapı modelin gerçek kabzasından alınır (0.99.141).** Tablo yordamsal silahın ölçüsünde kalmıştı (kılıç 2,1,
  spathion 2,0, meşale 2,6, balta 2,5 cm); Tripo modellerinin kabzası tutuş bölgesinde 2,9 / 3,0 / 3,1 / 3,4 cm. Parmaklar
  kabzanın içine giriyor, sargı parmak arasından taşıyor görünüyordu. Ölçüm: tutuş bölgesindeki köşelerin eksene uzaklığının
  ortancası (`/root/is/t148/sap_olc.gd`).
- **Nişanda kiriş çekiş eline gerilir; kemik önekleri kişinin sağına göre seçilmez (0.99.141).** Kiriş iki kol ucu arasında
  düz kalıyordu (okçu gerdirmiyor gibi). Nişanda iki yarım kiriş kol uçlarından sağ elin işaret ve orta parmak boğumuna V çizer.
  İlk denemede V yay elinde birleşti: modelin "R_" kemikleri kişinin sol elindeydi. Önek, sağ kol zincirinin kendi el kemiğinden
  alınır.
- **Duman siyah küme olmaz (0.99.141).** Ateş dumanının renk rampası koyu griden başlayıp alfası 0,8'e çıkıyordu; gece
  karesinde üst üste binen tanecikler simsiyah bir yumak gibi göründü. Rampa açık gri (0,38–0,55), alfa en çok 0,5; tanecik
  yumuşak yuvarlak billboard (`Vfx._soft_mat`).
- **Canlı modelin donu parlaklıkla sınırlanır (0.99.141).** Kamp atı canlı `HayvanModel`'e geçince açık donlar (V > 0,8) güneşte
  baş, boyun ve bacaklarda düz beyaz parladı. Don rengi `v ≤ 0,78`.
- **Eğimde duran hayvan zemine oturtulur (0.99.141).** Canlı at kökünden yere konuyordu; yamaçta arka ayakları 28 cm havada
  kaldı. İki fizik karesi sonra gövde boyunca üç noktada zemin örneklenir, yükseklik en alçağa, gövde eğime yatırılır. Eski
  pişmiş atın çarpışma kutusu da kalktı (Dressing aynı yere ikinci kutu koyuyordu: iç içe).
- **Kadroya giren her model yüz aracından geçer (0.99.141).** Halil2 yüz kemikleriyle geldi, ölçüsü `tools/yuz/olcu.json`'a
  yazıldı ama oyunun okuduğu `g_deri_yuz_veri.gd` yeniden üretilmedi: YUZTEST düştü. Özetin FAIL sayımı yalnız `AUTOTEST FAIL`
  arıyordu, parçanın çıkış kodu yakaladı. Özet artık her `… FAIL` satırını ve sıfır olmayan parça çıkışını sayar.

### 0.99.142: gösterilen eşya dik, yassı tutuş, duman ışık alır

- **Gösterilen eşya gövdeye göre dik tutulur, ön kolun açısını izlemez (0.99.142).** `Rig.hold_item` (okumadan) eşyayı bebeğin
  ön kol düğümüne sıfır dönmeyle bağlıyordu: eşyanın "yukarısı" ön kolun yönündeydi. Kol -1,15'ten -0,9'a inince (0.99.141,
  kâğıt yüzü kapatmasın diye) kâğıt göğüs önünde tepsi gibi yattı, karşıdaki yalnız kenarını gördü; termos, çay bardağı, tepsi,
  katlı kaftan da öteden beri yan yatıktı. Eşyaların hepsi dünyaya göre dik tasarlanmış (bardak y'de, tepsi xz'de, kâğıt z'ye
  bakar): eşya düğümü her karede gövdenin yönüne çevrilir. Ön kola göre tasarlanmış iki eşya (17e kazık ve şiş demeti) dik
  kuruldu. Ders: kolun pozunu değiştiren her düzeltmeden sonra o koldaki eşyanın karesi yeniden çekilir (değişiklikten önceki
  kare kanıt değildir: 0.99.141'in kâğıt karesi kol inmeden önce çekilmişti).
- **Yassı eşya düz avuçta (0.99.142).** "Düz" tutuş (avuç altta) parmak yönünü bebeğin ön kolundan alıyordu; ön kol öne-yukarı
  kalkınca parmaklar dikiliyor, ince sap çapında kıvrılıp tepsiyi delip bardakların arasından çıkıyordu. Yassı eşyada (yükseklik
  < en dar yanın %45'i) parmak yönü yatay, parmaklar düz (`Kavrama` "yassi" pozu, başparmak geriye açık), avuç eşyanın gerçek
  altında.
- **Işıksız duman gece parlar (0.99.142).** Ateş dumanı yumuşak billboard'a geçince (0.99.141) malzeme ışıksızdı: açık gri
  yapılınca gece gökyüzünde parlayacaktı. Duman ışık alır: gündüz gökten açık gri, gece yalnız ateşin ışığıyla soluk.
### 0.99.143: okçu nişanı, kare süresi denetimleri

- **Takılı ok çekişe göre ölçülür:** ok ağı (0,93 m) yetişkin boyunda; çocuk okçuda temren yayın yarım metre önüne taşıyordu.
  Boy = gezden kabzaya uzaklık + 16 cm; ok kabzayı tutan yumruğun üstünden (kabza + 4 cm) geçer. Kiriş uçlarının ortası
  kabzanın gerisindedir (yayın kavsi): ona bakan ok yumruğun altından geçip kabzada bitiyordu.
- **Yay çene hizasına kalkar:** bebeğin "aim" pozunda yay göğüs hizasında, çeken el çenede: ok ~30° aşağı yatıyordu.
  Bebek pozu (Rig "aim") başka nişancılarda da kullanıldığı için değiştirilmedi; GDeri yay düğümünü kaldırır (ebeveyn
  uzayında ek, her kare geri alınıp yeniden yazılır; birikmez), kol erimi aşılmaz, el yayı izler.
- **Dirsek kutbu IK eksenine izdüşürülür:** kutbun eksen boyunca kalan payı düşer. Çeken el omzun önünde-içinde olduğu için
  "dışa+geriye" kutbun büyük kısmı eksende kalıyor, geriye "yukarı" kalıyordu: dirsek başın üstüne kalkıp ön kol yüzü
  örtüyordu. Kutup ok doğrultusunda geriye ve hafif aşağı.
- **Kare süresi denetimleri makineye bağlı:** quick142'de StreetEye 193–309 µs (> 150) ve şehir kalabalığı 1634 µs
  (> 1500) düştü. Yalnız başına koşu da 183 µs verdi; 0.99.141 koduyla A/B aynı (156–236 µs): kod değil, makine o an
  yavaştı (CI 0.99.141'de aynı denetimleri geçti). Süre denetimi düşerse önce eski kodla A/B, sonra karar.
- **Bir karede görülen tuhaf poz yeniden üretilmeden düzeltilmez:** esya_dik'te bir Nihat'ın boştaki kolu açık avuçla öne
  uzanmıştı; kıpırdanma tablosu zorlanarak, yürüyüş dizisiyle ve sahne tekrarıyla üç kez denendi, çıkmadı (geçici an).
  İzlemede.
- **Gösterilen yaprak kolun tarafındaki kenardan tutulur:** çimdik bebeğin eline en yakın kenarı seçiyordu; o kenar kâğıdın
  gövde ortasına bakan kenarıydı. Kâğıt kolun önüne düşüp ön kolu örtüyor, el bileksiz kopuk görünüyordu (Fable). Gösterilen
  (okunmayan) yaprakta dış kenar seçilir; kâğıt göğsün önünde ortada kalır. Başparmak öne alınınca el avuç yukarı ve çarpık
  durdu (denendi, geri alındı): işaret önde kalır.
- **Gösterilen eşya dik, kullanılan alet ön kolda:** 0.99.142'de hold_item ile tutulan her eşya gövdeye göre dik
  hizalandı; Kadri'nin uzun tahta kaşığı (sap n düğümünün 13 cm altında, kâse 32 cm altında) dik sarkıp elden 17 cm
  uzaklaştı (10z, 2/4 koşu). Alet modeli "on_kol" metası taşır (ön kolun uzantısı); kolu kullanan tepki (yeme, işaret:
  hold_item'ın kendi kilidinin üstünde bir kilit) sürerken gösterilen eşya da yumuşakça ön kola döner. Dikkat: hold_item
  `lock`u kendisi artırır; "lock == 0" koşulu hizalamayı tümden kapatırdı.
- **Mühürlü mektup yaprak sayılır:** yaprak kalınlık sınırı 1,2 → 1,6 cm (6 mm kâğıt + mühür).

## v0.99.144 — İndirilen oyunda açılmayan beş bölüm

- **Kusur:** 21, 28o, 32o, 36b ve 37o, 0.99.122'den beri indirilen oyunda açılmıyordu. Bölüm betikleri çekim sondasını
  `preload("res://tests/...")` ile alıyordu; `tests/` pakete girmez, `preload` derlemede çözülür, satır hiç çalışmasa da
  betiğin tamamı yüklenmez. Testler projeyi klasörden koştuğu için geçiyordu.
- **Kural:** `scripts/` ve `scenes/` içinde `tests/`, `tools/`, `docs/`, `installer/` altına `preload` ya da `extends` yok;
  sonda gerekiyorsa `if ResourceLoader.exists(yol): load(yol)...`. `tests/check_export_refs.py` artık bunu yakalar.
- **Paket denemesi:** yayın işi, paketlenmiş oyunda bu beş bölümü de sonuna dek oynatır (yalnız 1. bölüm yetmiyordu).

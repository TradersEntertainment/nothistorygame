# G25 raporu: kadro modelleri oyunun insanlarına (GDeri "deri" katmanı)

Dal: `wip/karakter25` (taban `wip/ist2-birlesik` 5aba7aac + `origin/wip/gkadro-paket` 63dc37f8 birleştirildi; 34 model).
Kod: `scripts/npc/g_deri.gd` (katman), `scripts/npc/g_deri_esleme.gd` (eşleme). Kancalar: `person.gd` +6 satır
(`gderi_p` görünüş sözlüğü, `_make_rig()` sonrası tek çağrı, preload), `soldier.gd` +1, `hikmet.gd` +1 (`Rig.new`
sonrası). `rig.gd`, `crowd.gd`, `pose_crew.gd`, `night_army.gd` DEĞİŞMEDİ (gerekmedi: Rig'in `_holding`, `_durus`,
`kumas` alanları okunuyor/kapatılıyor). `asker_olcum.gd`: ölçüm satırına model/kemik/aktarım süresi. `run_tests.sh`:
iki yeni test. Bayrak: `GDERI=0` ortam değişkeni ya da `--gderi=0` → bugünkü bebekler.

## Nasıl çalışıyor (kısa)
- Kanca `_ready` içinde yalnız gizlenecek ağların listesini alır ve kişiye `GDeri` çocuğu ekler. Model çözümü ve kurulum
  kişinin İLK `_process`'ine ertelenir (spk metası `add_child`'dan sonra konuyor). Bu yüzden `Crowd._bake`,
  `PoseCrew`, `NightArmy` gibi kişiyi kurup aynı karede ağlarını toplayan yollar modeli HİÇ görmez (T-pozlu beyaz ağ
  riski yok; madde 17) ve PortraitStudio ikizi `portrait_double` metasıyla atlanır (madde 19).
- Model `rig.body` pivotunun çocuğu (madde 8), −90° Y (madde 5), ölçek `rig.head` hizası − 0,15 m'nin modelin `Head`
  kemiğine oranı (madde 7; AABB değil). `rig.head` pivotu modelin başına çekilir. Bebeğin pivotları, `Wrist`/`Ankle`
  düğümleri kalır; kanca anındaki BÜTÜN ağlar gizlenir (Baked, ağız, fes düğümü, terlik, kravat…; madde 2); sonradan
  takılan eşya görünür kalır. Baş pivotuna sonradan eklenen ağ (DeadEyes, şapka çıkarınca takke) gizlenir: baş modelin.
- Malzeme: model başına önbellek (madde 21): toon, gölge almaz, kenar ışığı, `Props` konturu ölçeğe bölünmüş kalınlıkla
  (`next_pass` iskeletli ağda çalışıyor: karelerde kontur var). `birlik_yok` metası, kök adı `GDeriModel` (madde 20).
- **Katman 1** (yalnız yürüyen/koşan/duran, eli boş, işsiz, kilitsiz, konuşmayan, dik kişi; madde 10–11): modelin kendi
  `idle/standing_relax/look_around` (tohumlu geçiş), `walk/run` animasyonu; hız `Rig.speed`'den, modelin doğal hızı
  başta ölçülür (basan ayağın geriye kayma hızının ortancası). Hip'in animasyona göre sabit yatay farkı (ortalaması)
  çıkarılır, adım içi salınım kalır (madde 6). **Basan ayak kilidi**: ayak animasyonun en alçak noktasına indiğinde
  dünyada kilitlenir, bacak iki kemikli IK ile oraya uzanır, yetmezse topuk kalkar (kayan ayak testi bununla geçti).
- **Katman 2** (geri kalan her şey): Rig pivot dönüşleri kemiklere aktarılır (T-poz → "kollar aşağı" başvuru pozu başta
  bir kez; omurga dinlenmede, eğilme gövde pivotundan gelir). Kol: eşya tutan ya da iş yapan elde iki kemikli IK, el
  bebeğin avuç noktasına (eşya pivotta kalır; madde 12); uzun eşyada (mızrak, haç, kürek sapı) el sapın kol erimine
  düşen yerini tutar; asılı eşyada (kova, buhurdan) kol en çok %25 uzar. Bacak: IK ile bebeğin bileğine; oturan/çömelen
  kişide model kökü kalça farkı kadar iner.
- Aktarım karenin EN SONUNDA: `RenderingServer.frame_pre_draw` (başsızda sonraki karenin `process_frame`'i); iskelet
  aynı karede `NOTIFICATION_UPDATE_SKELETON` ile güncellenir (madde 9). Dış yazar algısı: kişinin `_process`'inden hemen
  sonra (GDeri kişinin çocuğu, ondan sonra işler) pivotlar kaydedilir; kare sonunda farklıysa 0,3 sn katman 2.
  Katmanlar arası 0,2 sn karışım; animasyonlar arası 0,2 sn.
- Oturma/çömelme (`Rig.SEATED`, crouch, sit_ground, kneel, doze): model kalçası bebeğinkinden yüksek; kök fark kadar
  iner, bacak IK'sı ayağı bebeğin tabanına götürür. Ayak'ın eğimde kalçayı birkaç cm oynatması çöküş sayılmaz; o zaman
  da bacaklar IK ile bebeğin tabanına basar. Katman 1'de animasyonun ayak tabanı dinlenme tabanından farklıysa model o
  kadar kalkar/iner.
- Seyreltme (madde 23): animasyon elle adımlanır; kameraya 12 m'ye dek her kare, 22'ye dek 2, 45'e dek 3, 90'a dek 6,
  ötesi 10 karede bir; 45 m ötesinde IK yok; görünmeyen kişide durur; katman 2'de pivotlar kıpırdamadıysa hesap yok.
- `GDERIAUDIT_ADAY` (madde 15, yalnız otomatik testte, testi düşürmez): ayak–zemin (havada > 8 / gömük > 6 cm), katman
  1'de Hip–kök yatay (> 15 cm), eşyalı el–IK hedefi (> 6 cm), model başı–`rig.head` (> 25 cm).

## 1. Hedef maddeleri

| Madde | Durum | Not |
|---|---|---|
| GDeri katmanı + kanca (Person/Soldier/Hikmet) | TAMAM | Kanca `_make_rig`/`Rig.new` sonrası tek çağrı; kurulum ilk `_process`'te |
| Eşleme (`spk` > `face` > başlık) | KISMEN | Adlı 18 kişi + 7 genel tip bağlı; belirsiz sivil/sarıklı figüran bilerek eski bebekte (aşağıda) |
| Ölçek kemikten, `rig.head` modele, +X düzeltmesi | TAMAM | |
| Gizleme (kanca anındaki bütün ağlar; sonradan eklenen eşya görünür) | TAMAM | Baş pivotuna sonradan eklenen ağ da gizli (DeadEyes, takke) |
| Malzeme: toon, kontur ölçek düzeltmeli, gölge almaz, önbellek | TAMAM | |
| Katman 1 (kendi animasyonu, hız eşleme, tohumlu boşta geçiş) | TAMAM | + basan ayak kilidi |
| Katman 2 (Rig aktarımı, kare sonunda, dış yazar algısı, 0,2 sn karışım) | TAMAM | tween'li `emote` karesi: `kare/vitrin/jest_goz_*` |
| Rolün kendi iş animasyonları (`dig`, `chop`, `sit`…) | YOK | Kanıt yok: aletin elde durduğu kare çıkarılmadı; Rig aktarımı + IK kaldı |
| Eller: eşya pivotta, kol IK ile avuca | TAMAM | `el_esya`: 136 ölçüm, 0 hata |
| Yüz/ağız | TAMAM (karar: ağız yok) | Modellerin boyalı ağzı var; şerit yapıştırma gibi duruyor (`kare/agiz/`) |
| `GDERI=0` / `--gderi=0`, eksik modelde eski bebek + uyarı | TAMAM | |
| Ölü/yatan/oturan | KISMEN | Yatırma kökten, aktarım sürüyor; oturan modelde pelerin/kaftan bacağa bağlı gerildi (kötü, §5) |
| Şapka çıkarma, renk parametreleri | — | Uygulanmaz; Hüseyin'in fesi: Hüseyin modelsiz (eski bebek), görünür sonuç yok |
| Kalabalık (Faz C) | YOK | Kalabalıklar eski ağla. Kanca ertelendiği için pişirme modeli hiç görmez (bozulma yok) |
| Başarım 250 tam kişi ≤ +%30 | TAMAM | Başsız kare, iki çift koşu: 18,4/19,4 → 23,2/23,7 ms (+%24); 1000'de +%34–48 (hedef dışı, bilgi) |
| Yükleme ≤ +%15 | TAMAM (gürültülü) | §4 |
| Portre | — | Faz A gereği eski portre (ikiz atlanır) |
| GDERIAUDIT | KISMEN | Aday; son koşuda (26, 22o, 8y) ayak 0; kalan adaylar §5 |

## 2. Eşleme tablosu

Adlı (konuşan metası; modeli gelmemiş adlı kişi genel tipe DÜŞMEZ, eski bebekte kalır):

| Anahtar | Model | Koşul | Bölümler (kanıt) | Karar |
|---|---|---|---|---|
| SPK_EMPEROR, face `emperor` | imparator | başlık kamelaukion/stemma | 12b, 25, 26, 30 (`kare/bolum_12b`, `sahip_2`) | kabul |
| SPK_GIUST, face `giustiniani` | giustiniani | — | 26, 22o (`vitrin_dizi/yakin_01`) | kabul |
| SPK_URBAN, face `urban` | urban | — | 12, 10 (`vitrin/is_04_cekic`) | kabul |
| SPK_LUTFI, face `lutfi` | lutfi | — | 10, 12 | kabul |
| SPK_HALIL/SPK_PASHA, face `candarli` | halil | başlık vizier/turban | 9, edirne | kabul |
| SPK_CANDARLI (kukuletalı adam) | — | kılıkla çelişir | — | çıkarıldı |
| SPK_ISIDORE, face `cardinal` | isidoros | başlık galero | 26 | kabul |
| SPK_NIHAT, face `nihat` | nihat | başlık fedora (Büro) | 3, 14, 15, 17, 27 | kabul |
| SPK_MUFIDE (Saniye) | saniye | — | Büro | kabul |
| SPK_TOLGA, face `tolga` | tolga | YALNIZ fes + koyu redingot (1453 kılığı); pijama/kaftan/başlıksız → eski | 7, 10b, 13, 14, 16 | kabul |
| SPK_NOTARAS | notaras | — | 26 meclis, byz_city | kabul |
| SPK_THEODOROS | theodoros | — | 6, 12b | kabul |
| SPK_ZAGANOS | zaganos | — | 27, 34o | kabul |
| SPK_LEON | leon | — | 22o, 26 | kabul |
| SPK_COWORKER_B (Ece) | ece | — | 2026 | kabul |
| SPK_BAILO (Minotto) | minotto | — | 26 | kabul |
| SPK_BALTA | baltaoglu | — | sea_battle | kabul |
| SPK_AKSEMSEDDIN | aksemseddin | — | 34o | kabul |
| SPK_SARUCA | topcubasi | — | ordugâh | kabul |
| SPK_FATIH/face fatih, SPK_NIKO/niko, SPK_KADRI/kadri, SPK_HASAN, SPK_HUSEYIN, Hikmet | — | model yeniden çiziliyor (Faz B) | — | eski bebek |
| Büro konukları (Napolyon, Einstein…), 2026 sivilleri | — | model yok (ikinci dalga) | — | eski bebek |

Genel tipler (yalnız 1453 askerî/din başlıkları; aynı tipte birden çok model konumdan tohumla):

| Kişi | Başlık | Model |
|---|---|---|
| Soldier | bork | asker_yeniceri |
| Soldier | azap, turban (beyaz sarıklı Osmanlı askeri) | azap |
| Soldier | helmet | sipahi |
| Soldier | helm (Bizans tüfekçisi) | biz_mizrakci |
| Person | bork / azap / helmet, cicak | asker_yeniceri / azap / sipahi |
| Person | helm | biz_mizrakci ×2, biz_muhafiz ×1 (tohum) |
| Person | priest; kamelaukion + kara cüppe | biz_papaz |

Bilerek eşlenmeyenler (eski bebek; yanlış taraf/dönem riski): başlıksız ya da başörtülü sivil (1453 Bizans mı, 1977/2026
mı kişiden okunamıyor), sarıklı Person figüran (ordugâh işçisi mi, ulema mı, paşa mı), vizier başlıklı otağ vezirleri
(kim oldukları kodda yok), kalpak (Macar elçi), hood, berretta/condottiero figüranları (Ceneviz/Venedik ayrımı yok),
Sfrancis (skiadion; modeli yok). Bu yüzden şu modeller bugün HİÇ kullanılmıyor: biz_okcu, biz_erkek, biz_kadin,
ceneviz_asker, venedik_denizci, dervis, deveci, osmanli_isci, balikci, edirneli_kadin. Bunlar için bölüm betiklerinin
kişiye `spk` ya da bir "tip" metası vermesi gerekir (izin listesi dışında; Faz B kararı sahibinin).

## 3. Testler

| Test | Sonuç |
|---|---|
| parse_check | `PARSECHECK PASS scripts=382` |
| `tests/_karakter/el_esya.tscn` (yeni) | `ELESYA SONUC olcum=136 hata=0 esik=0.06` (10 alet, 9 Person + 7 Soldier eşyası, 2 yük, hold_item; 4 an) |
| `tests/_karakter/ayak_kayma.tscn` (yeni, `--fixed-fps 60`, kamera 5 m) | `AYAKKAYMA SONUC hata=0 esik=0.06` (art arda iki koşu; 5 model × 0,9/1,4/2,6 m/sn). Kamerasız (uzak, seyreltilmiş) koşuda 1,4 m/sn'de 2 kişi 7 cm: seyreltilen kişide kemik 2–3 karede bir güncellenir (tasarım gereği; uzaktan görünmez) |
| `scenes/kum/asker_olcum.tscn --autotest` | `AUTOTEST PASS` (açık ve kapalı) |
| Bölüm koşuları (`--max-fps 20`, model açık) | 34 koşu, hepsi `AUTOTEST PASS`, SCRIPT ERROR 0, denetim satırı 0: 6, 6=byz, 8y, 9, 9=lagim, 10, 10a, 10b, 10z, 11, 12, 12b, 13, 22o, 22o=late, 24, 24=niko, 25, 26, 26=hold, 27, 28o, 30, 31o, 32o, 34o, 43o (1453); 3, 14, 15, 17 (Büro); 1, 5, 16 (2026). Bölüm başına giyilen modeller: 12b/24/6=byz: imparator, giustiniani, isidoros, minotto, notaras, theodoros, nihat, biz_mizrakci, biz_muhafiz, biz_papaz; 22o/26: asker_yeniceri, azap, sipahi, biz_mizrakci, biz_muhafiz (+26: giustiniani, imparator, isidoros); 9/10/13/43o: urban, lutfi, topcubasi, asker_yeniceri; 17/27: halil, zaganos, nihat, saniye; 31o: aksemseddin; 10b/11/16/30: tolga; 15: ece, saniye |
| Menüye dönüş (MR_AFTER=60) | 24: `MENURETURN PASS` (nodes=8887, orphans 376/752 — model kapalıyken de aynı 376/752); 31o: `MENURETURN PASS` (orphans 53/106) |
| VISAUDIT/HELDAUDIT/ARMAUDIT/ALETAUDIT/DONUKAUDIT/HAREKETAUDIT/ESYAAUDIT | bütün koşularda 0 satır |
| `tests/_model/*` | koşulmadı (model önizleme araçları; GDeri'ye dokunmuyor) |
| CITYCHECK 24/31o, WALKTHRU 7/7 (`tests/_ist/sur_oyun_yuru.gd`) | koşulmadı (süre) |
| QUICK=1 tam paket | koşulmadı (süre); yukarıdaki bölüm listesi QUICK'in kişi yoğun kısmını kapsar |

Uyarı: mevcut denetimler modeli ölçmez (pivot/kök ölçer). "0" kanıt değil; kanıt kareler ve iki yeni test.

## 4. Başarım ve yükleme (önce `--gderi=0` | sonra)

`asker_olcum` kip tam (Osmanlı Soldier + Bizans Person, hepsi silahlı → hepsi katman 2):

| | 250 önce | 250 sonra | 1000 önce | 1000 sonra |
|---|---|---|---|---|
| Başsız kare ortalaması (ms) | 18,4 / 19,4 | 23,2 / 23,7 (+%24) | 80,4 | 108–120 (+%34–48) |
| Aktarım (kare sonu, ms) | — | 2,8 | — | 11,3 |
| Kurulum (ms) | 2785 | 2739 | 11925 | 11375 |
| Düğüm | 10453 | 12203 | 45053 | 52053 |
| Model / kemik | 0 | 250 / 10250 | 0 | 1000 / 41000 |
| Pencereli (xvfb, opengl3) çizim çağrısı | 13106 | 2536 | 59116 | 15052 |
| Pencereli üçgen | 10,16 M | 4,73 M | 36,5 M | 16,8 M |

Pencereli kare süresi llvmpipe (yazılım GL) sınırında, iki durumda da ≈125–135 ms: anlamlı değil. İlk sürümde aktarım
250 kişide 13 ms'ydi; düzeltmeler: değişmeyen pozda hesap yok, eşya ekseni önbelleği, ayakta duranda bacak IK'sı yok,
uzaklık kademeleri (12/22/45/90 m: 1/2/3/6/10 karede bir), başsızda çift iskelet güncellemesi yok.

`tests/load_time.gd` (ms, iki koşu):

| Bölüm | önce r1 / r2 | sonra r1 / r2 |
|---|---|---|
| 24 | 40793 / 43951 | 42574 / 43795 |
| 13 | 411 / 438 | 414 / 464 |
| 31o | 42393 / 40261 | 43183 / 48109 |
| 26 | 8135 / 9241 | 8424 / 8771 |

Fark gürültü içinde (makine paylaşımlı); modeller ilk karede kurulduğu için `ready` süresine girmez. 31o'nun 2. koşusu
+%19 tek ölçüm; 1. koşu +%2.

## 5. Hâlâ kötü olanlar (dürüst)

- **Oturan uzun giysili model** (imparator, halil, isidoros…): pelerin/kaftan bacak kemiklerine bağlı; oturunca etek
  bacaklarla gerilip yere yayılıyor (`kare/vitrin/is_03_oturan_sonra`). Eski bebek de kötüydü ama bu daha dağınık.
- **Kol boyu**: modellerin kolu bebeğinkinden kısa; asılı eşyada kol %25'e dek uzatılıyor (biraz kalın görünür).
- **Karışık görsel dil**: modeli gelmemiş adlılar (Fatih, Niko, Kadri, Hasan, Hüseyin, Hikmet) ve eşlenmeyen figüranlar
  eski bebek: aynı karede iki üslup (`kare/bolum_12b`: Sfrancis eski, imparator yeni). Kalabalık (pişmiş) eski.
- **Şehirde pişmiş ikiz**: uzak eski ağ yakına gelince modele sıçrar (Faz C'ye dek).
- **Kayan ayak**: yakında 6 cm altı; 12 m ötesinde seyreltme yüzünden adım başına 7 cm'ye dek kayabilir (uzakta).
- **Bölüm kareleri sınırlı**: diyalog kareleri (640×360) çoğu zaman manzarayı gösteriyor; 26'nın kare koşusu yazılım GL'de
  25 dk'yı aştı (önce ve sonra ikisi de). Asıl kanıt vitrin kareleri.
- Rolün kendi iş animasyonları (dig/chop/sit/slash…) kullanılmıyor (kanıt yok).
- GDERIAUDIT adayları (son koşu 26/22o/8y): `bas` (çömelen/yere oturan/düşen kişide modelin başı `rig.head`'den 25–40 cm:
  model kalçası bebeğinkinden yüksek olduğu için kök fazladan iner; `rig.head` buna uymuyor → portre/kamera nişanı
  birkaç karış yukarıda kalır), `kalca` (katman 1'de standing_relax/look_around kilo aktarımı 15–20 cm), `el` 3 kez (asılı
  eşyada %25 uzatma yetmedi). Ayak adayları ilk koşularda vardı (Ayak'ın eğimde kalçayı indirmesi çöküş sanılıyordu):
  düzeltildi, son koşuda 0.

## 6. Model tarafında düzeltilmesi gerekenler

- imparator: pelerin yürürken bacağın içinden geçiyor, otururken bacakla geriliyor (`kare/yuru/yuru_3_sonra`,
  `kare/vitrin/is_03_oturan_sonra`). Pelerin gövdeye (Spine) bağlanmalı.
- Uzun etekli modellerin hepsi (halil, isidoros, lutfi, notaras, theodoros, minotto, aksemseddin): aynı risk; oturma
  pozunda etek ağırlıkları kalçaya/omurgaya.
- Kol uzunluğu (hepsi): omuz–bilek ≈ 0,8 boy birimi kısa; eşyalı oyun pozları için %10–15 uzun kol işe yarar.
- Animasyonlar döngüsüz (`loop_mode=0`) geliyor; kodda idle/walk/run/standing_relax/look_around döngüye alınıyor.

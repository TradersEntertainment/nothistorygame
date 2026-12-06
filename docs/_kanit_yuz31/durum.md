# G31 durum: BİTTİ

Taban `wip/b137` 18036cdd9; dal `wip/yuz31`.

## Faz 0: TAMAM
- **Yöntem kararı (KARARLARIM 1): kemik.** Head'in çocuğu 7 kemik: `Jaw` (çene menteşesi: kulak önü, burun–ağız
  arası yükseklik), `Agiz_R/L` (dudak köşeleri), `Kas_R/L` (kaş ortası), `Kapak_R/L` (göz kapağı, göz ortasının
  0,55 ipd gerisinde döner). İfade adları (`agiz_ac`, `agiz_o`, `agiz_e`, `gulumse`, `uzgun`, `kas_kalk`, `kas_cat`,
  `goz_kirp`, `alay`) bu kemiklerin POZLARI (`scripts/npc/g_deri_yuz.gd` POZ = `tools/yuz/sayfa.py` POZ). Morph yok:
  blend shape olmadığından GDeri ağ yolunda kayıp yok, ek çizim geçişi yok, iki ağ düzenine gerek yok (DÜZELTME 2/4).
- **Araç `tools/yuz/`** (numpy/scipy/PIL, GLB yerinde; kaynak HER ZAMAN tabandaki temiz git kopyası → tekrar koşulabilir):
  - `bul.py`: önden dokulu z-tampon çizimi (512²) + geometri. Burun ucu = baş bandında en öne çıkan, ten renginde,
    yana yayılmayan (siper değil) çıkıntı; göz = koyuluk × çukurluk × ak; kaş = gözün üstünde en koyu satır; ağız =
    diş bandı / dudak kırmızılığı / koyu çukur satırı (öngörü burun + 0,29 u). Ağız genişliği dudak bandının uzanımı.
  - `yuz.py`: nirengi → kemikler, ağırlıklar (Head ağırlığından pay; Head < 0,5 köşeye yüz ağırlığı verilmez; 4 etki,
    en küçüğü atılıp normalleşir), **dudak yarığı** (köşeden köşeye kaynaşık köşe grafında en kısa yol; bedel
    uzunluk × doku koyuluğu × hedef eğriden sapma; yoldaki her iç köşenin yelpazesi yol kenarlarıyla ikiye bölünür, alt
    parça köşe kopyası kullanır → yırtık yok), **koyu kırmızı ağız içi perdesi** (dinlenmede çökük; üst sıra Head, alt sıra
    alt dudakla aynı mercek ağırlığı), **göz kapağı yaması** (göz başına 4 parça, dinlenmede çökük, göz–kaş arası ten
    rengi). Çene ağırlığı dudak hizasında mercek biçiminde köşelere söner (köşe kıpırdamaz), çenede yanlara çene
    genişliğinde söner. Model başına **+20..+36 üçgen** (ölçüt ≤ +60), köşe +40..+60.
  - `kapak_denetim.py` (KARAR 2): kapak kapalıyken göz kutusunun ≥ %70'i kapakla örtülü (önde görünür) mü.
  - `sayfa.py`: Python ifade sayfası (doğrusal deri; oyundaki POZ tablosuyla aynı).
  - `veri.py` → `scripts/npc/g_deri_yuz_veri.gd`; `duygu_pisir.py` → `scripts/npc/yuz_duygu.gd`.
  - Ölçüler ve elle nirengi: `tools/yuz/olcu.json` (`elle`: 512'lik önden karede piksel).
- **5 pilot** (fatih, giustiniani, tolga, hikmet, asker_yeniceri): nirengi kareleri `kare/nirengi/`, ifade sayfası
  `kare/ifade/pilot5_python.png` (önden + 3/4, nötr + 9 ifade). Pilotların hepsinde dudak yarığı, koyu ağız içi ve
  kapak çalışıyor; dikiş/yırtık yok.
- **Boyalı ifade taraması**: bütün kadro gözle (önden kare) tarandı; `model_iste.md` (30 model: 20 sırıtma/gülümseme,
  8 çatık/kalkık kaş, 2 kısık/kapalı göz). Oyunda: boyalı sırıtmada `gulumse` 0, `alay` ≤ 0,3, `uzgun` ≤ 0,4,
  `kas_cat` ≤ 0,5; boyalı kaşta `kas_cat` ≤ 0,5, `kas_kalk` ≤ 0,6.
- Ölçülen: Python önizlemede pilotlarda `agiz_ac` tam açık çene inişi boyun ≈ %2'si (Godot denetimi Faz A'da).

## Faz A: TAMAM
- Bütün kadro (148): **146 yüzlü, 2 yüz yok** (`robot_stajyer`: ekran yüz; `aksemseddin`: ağız bölgesi boyun
  ağırlıklı, Head < 0,5). Elle doğrulanan/düzeltilen 37 model (önemli 20 dahil); 120 modelde kapak denetimi geçti
  (kırpma açık), 26'da kırpma yok (KARAR 2: kötü kırpma hiç olmamasından kötü). Önemli 20'nin hepsinde kırpma var.
- Çene açısı model başına (`cene`): tam açık ağızda çene ucu boyun %2'si iner (ortanca 0,40 rad).
- Kapak rengi: gözün altındaki yanak teninin rengine en yakın göz-üstü noktası (kaş/kirpik/gözlük elenir).
- **Godot denetimi** `tests/_yuz31/yuz_denetim.tscn` (pakete eklendi, `run_tests.sh` parça 2): her modelde
  `YUZAUDIT model=… yontem=kemik sekil=9 jaw=1 kemik=7 cene=…% dikis=0 head05=0 kapanis=0.000`. Sonuç
  **YUZTEST PASS hata=0 model=148 yuzlu=146** (`test/yuzaudit.txt`). Ölçütler: çene inişi %1,5–3 (otomatikte ≥ %1),
  doku dikişi açılması 0 (kasıtlı dudak yarığı ayrı sayılır), Head < 0,5 köşede fark 0, 0,15 sn'de ağırlık < 0,02.
- GDeri kancaları (`g_deri.gd`): yüz kemikleri dinlenmeye çekilmez (`zk`); `_process` başında yüz güncellemesi
  (seyreltme ve "pivot kıpırdamadı" dönüşünden önce; yalnız kameraya ≤ 22 m'deki seyreltme kademelerinde çağrılır,
  yüzün kendi kapısı 15 m + ekranda); ağ önbelleği anahtarında GLB imzası + yüklemede köşe sayısı (DÜZELTME 3).
  Blend shape olmadığından morph taşıma gerekmedi (DÜZELTME 2 konusuz).
- `hud.gd` tek ek: `simdiki` (konuşan kişi, anahtar, süre, sesli mi) + `satir_konum()` (DÜZELTME 6).
- Ağız: sesin şiddeti (`LipSync.level`) × metnin hece ritmi (ünlü dizisi satır süresine yayılır; o/ö/u/ü → `agiz_o`,
  e/i/ı → `agiz_e`); ses yoksa yalnız hece ritmi; en yakın-kişi yedeğinde (konuşan sahnede yok) ritmik, duygusuz;
  sohbet eden figüran hafif. Satır bitince 0,15 sn'de kapanır (ölçülen 0,000).
- Göz: Rig'in kırpması (`rig.eyes` ölçeği, 2,2–5,5 sn) → kapak; konuşurken 1,6–3,5 sn'de ek kırpma; ölü/uyuyan kapalı;
  mutlu/kızgın kısık göz (≤ %30 kapak).
- Portre kartı (DÜZELTME 9): ikiz GDeri giyiyor, yüz ikizin SubViewport kamerasına göre kapılanır; ikiz satırın
  sahibi sayılır (ağız + duygu: `Rig.mood_of` + tablo); park dönüşünde (> 0,5 sn ara) ağırlıklar sıfırlanır.
- Oyun içi konuşma dizileri (xvfb, gerçek ses, `tests/_yuz31/konusma.tscn`): `kare/konusma/` 1 Hikmet, 3 Nihat,
  9 Fatih + Halil, 26 Giustiniani + İmparator, 31o Tolga — 6 kare 0,17 sn arayla; ağız ağırlıkları satırda
  (ör. Hikmet [0.74,0.46,0.69,0.65,0.52,0.31]); kapanış 0,000.
- Motor içi ifade sayfaları (`tests/_yuz31/ifade_sayfa.tscn`): `kare/ifade/onemli20/` (20 karakter tek tek +
  montaj), `kare/ifade/hepsi/` (146 model montajı).

## Faz B: TAMAM
- Duygu (yeni kural yok, DÜZELTME 7): `rig.mood` (hud'un `Rig.mood_of`: sahne notu, noktalama, sert karakter) →
  ifade ağırlıkları (`g_deri_yuz.gd` DUYGU). Elle tablo `scripts/npc/yuz_duygu.gd` (pişmiş): 524 satır = önemli
  sahneler (elle kalıp 79: Konstantin 25–26, Giustiniani 26, Fatih 12, Nihat 11/14, Hikmet 1/13, Tolga 31o) +
  VOICE_MAP ton_elle 140 + INLINE.json etiketleri 314; satır anahtarıyla `rig.mood`'un üstüne yazar.
- Sahne kipi (4c): bölüm → kip (rahat/gergin/savaş/yas/korku/zafer), görünür Assault ya da `_alarm_on` → savaş;
  konuşma yokken herkesin (figüran dahil) varsayılan yüzü; rahat sahnede ara ara gülümseme.
- Dinleyici: konuşana bakan kişi satır başında 1/3 olasılıkla hafif tepki (gülümseme ya da kaş kalkar).
- Jest uyumu (DÜZELTME 8): `rig.mood` üzerinden (laugh/angry animasyonları oyunda yok).
- Bölümler GDERI=1 ×1 (0, 1, 3, 5, 9, 12, 13, 14, 17, 21, 24, 26, 31o, 44b): **hepsi AUTOTEST PASS**, SCRIPT
  ERROR 0 (3. bölüm ilk koşuda motor çökmesi sinyal 11, yeniden koşuda PASS; raporda). GDERI=0 (1, 3, 9, 13, 26):
  hepsi PASS.
- Kanıt: `kare/konusma/konusma_duygu_{kizgin,mutlu,uzgun,saskin}_*.jpg` (satır tablosu / Rig.mood ile ifade, 6 kare),
  `kare/konusma/kirpma_fatih.jpg` (Rig kırpması: 5,5 sn'de 2 kırpma, ≈ 2,7 sn aralık; açık | kapalı).
- Sahibe 10 kare: `kare/sahip_01..10_*.jpg`.

## Faz C: TAMAM
- Son modeller (badem biçimli kapak, ten rengi kapak, model başına çene açısı) Godot'ya aktarıldı; **YUZTEST PASS
  hata=0 model=148 yuzlu=146** (`test/yuzaudit.txt`), PARSECHECK PASS (393 betik).
- Bölümler GDERI=1 ×1 (0, 1, 3, 5, 9, 12, 13, 14, 17, 21, 24, 26, 31o, 44b) hepsi PASS; GDERI=0 (1, 3, 9, 13, 26)
  hepsi PASS (`test/bolumler_gderi.txt`).
- Hızlı paket: 70/70 bölüm koşusu PASS; bölüm dışı bütün denetimler PASS (YUZTEST dahil). Ayrıntı ve notlar
  (iki YUKLEMEAUDIT_KESIN paralel yükten; 10 byz'de bir kez tekrar etmeyen SCRIPT ERROR; paralel yükte iki motor
  çökmesi) `rapor.md` Testler.
- Başarım (YUZ_OLC): 26'da yüz güncellemesi 0,37 ms/kare (≈ 65 µs/yüz, 5,6 yüz), çizim çağrısı değişmez.
- Rapor: `rapor.md` (hedef tablosu, model → yüz, testler, başarım, hâlâ kötü olanlar, model iste).

# G31 rapor — karakter yüzleri (ağız, ifade, göz kırpma)

Dal `wip/yuz31` (taban `wip/b137` 18036cdd9). Ayrıntılı ilerleme: `durum.md`. Model isteği: `model_iste.md`.

## Hedef tablosu

| Hedef | Durum | Nerede / kanıt |
|---|---|---|
| 1. Yüz iskeleti (araç `tools/yuz/`) | **TAMAM** — kemik yöntemi (KARAR 1): Jaw, Agiz_R/L, Kas_R/L, Kapak_R/L (Head'in çocuğu); 9 ifade = kemik pozu (`agiz_ac/o/e`, `gulumse`, `uzgun`, `kas_kalk`, `kas_cat`, `goz_kirp`, `alay`). 146/148 model yüzlü | `tools/yuz/yuz.py`, `olcu.json`; `kare/nirengi/`, `kare/ifade/` |
| Yüz bulma ölçümle | **TAMAM** — önden dokulu çizim + geometri (burun çıkıntısı, göz çukuru + ak, kaş koyu satırı, dudak kırmızılığı/diş bandı) + 37 modelde elle nirengi | `tools/yuz/bul.py`; `kare/nirengi/<ad>.png` |
| Sakal/bıyık/miğfer | **TAMAM** — sakal çeneyle iner (Head ağırlıklı); Head < 0,5 köşe (miğfer yanağı, boyun) kıpırdamaz (denetim `head05=0`) | `test/yuzaudit.txt` |
| Topoloji eki (DÜZELTME 11) | **TAMAM** — dudak yarığı (köşe ikileme, topolojik yelpaze bölmesi, yırtık yok) + koyu kırmızı ağız içi perdesi + göz başına 4 parçalı kapak yaması; +20..+36 üçgen (≤ +60) | `kare/ifade/*` `agiz_ac` sütunu |
| GLB yazımı (DÜZELTME 12) | **TAMAM** — yerinde (animasyonlar, kemikler, ağırlıklar korunur), 4 etki, IBM, `skins.joints` sonuna; tekrar koşulabilir (kaynak tabandaki git kopyası); kullanılmayan veri sıkıştırılır (dosyalar büyümez) | `tools/yuz/yuz.py yaz_glb` |
| 2. GDeri ağ yolu | **TAMAM** — morph yok → taşınacak blend shape yok; ağ önbelleği anahtarında GLB imzası + köşe sayısı karşılaştırması (DÜZELTME 3); yüz kemikleri dinlenmeye çekilmez (DÜZELTME 5) | `g_deri.gd` kancaları |
| 3. Konuşma | **TAMAM** — `agiz_ac` = ses şiddeti × hece ritmi; ünlü dizisi → `agiz_o`/`agiz_e`; ses yoksa metne göre ritmik; sohbet eden figüran hafif; satır bitince 0,15 sn'de kapanır | `kare/konusma/` (1, 3, 9, 26, 31o) |
| 4. İfadeler | **TAMAM** — göz kırpma (Rig'in kırpması + konuşurken ek), `rig.mood` → poz, elle tablo (524 satır, pişmiş), dinleyici tepkisi; jest uyumu `rig.mood` üzerinden (DÜZELTME 8) | `scripts/npc/yuz_duygu.gd`; `kare/konusma/konusma_duygu_*`, `kirpma_fatih` |
| 4b. Boyalı ifade | **TAMAM** — 30 model listelendi (`model_iste.md`, yakın kareler); oyunda sınırlar (sırıtmada `gulumse` 0 …) | `model_iste.md`, `kare/boyali/` |
| 4c. Ortama göre ifade | **TAMAM** — bölüm → sahne kipi (rahat, gergin, savaş, yas, korku, zafer); görünür Assault / `_alarm_on` → savaş; figüranlar da uyar | `yuz_duygu.gd` KIP/BOLUM |
| 5. Görünüş | **TAMAM (sınırlı)** — abartısız genlik (otomatik modellerde %70), koyu ağız içi, yırtık/dikiş yok; bkz. "hâlâ kötü olanlar" | `kare/ifade/` |
| 6. Başarım | **TAMAM** — yüz yalnız ≤ 15 m + ekranda hesaplanır, değişmeyen ağırlık kemiğe yazılmaz, uzaktakine (> 22 m) hiç çağrı yok; çizim çağrısı değişmez (kemik, ek geçiş yok) | aşağıda |
| Portre kartı (DÜZELTME 9) | **TAMAM** — ikiz GDeri'de yüz, SubViewport kamerasına göre kapı, ikiz satırın sahibi (ağız + duygu), park dönüşünde sıfırlama | `kare/konusma/*` (sol alttaki kart) |

## Yöntem kısaca
- **Kemik (KARAR 1).** 7 yüz kemiği Head'in çocuğu; yönelimleri Head'inkiyle aynı, pozlar model uzayında tanımlı
  (`g_deri_yuz.gd` POZ, birim: göz arası `ipd`). Morph kullanılmadı: kemikle çıkmayan şekil gerekmedi. Böylece
  gl_compatibility'de blend shape ek geçişi yok, iki ağ düzeni (DÜZELTME 4) gereksiz, GDeri ağ yeniden kurulumunda
  morph taşıma (DÜZELTME 2) konusuz.
- **Topoloji eki.** Dudak çizgisi kaynaşık köşe grafında köşeden köşeye en kısa yol (bedel: uzunluk × doku koyuluğu ×
  hedef eğriden sapma). Yoldaki iç köşelerin yelpazesi yol kenarlarıyla ikiye bölünür, alt parça kopya köşe kullanır:
  çene inince arada koyu kırmızı iç perde (dinlenmede çökük) görünür. Çene ağırlığı dudak hizasında köşelere doğru
  mercek biçiminde söner. Göz kapağı: göz başına 4 parçalı, dinlenmede çökük yama; kemik göz ortasının gerisinde döner
  (kapak göz yüzeyinin önünden iner), renk yanak tenine en yakın göz-üstü noktası.
- **Çalışma kodu** `scripts/npc/g_deri_yuz.gd` (DÜZELTME 14), `g_deri.gd`'de yalnız kancalar; `hud.gd`'de tek ek
  (`simdiki` + `satir_konum()`).

## Model → yüz (146 yüzlü / 2 yüz yok)
Sütunlar: nirengi (elle = gözle doğrulanıp gerekirse elle düzeltildi; oto = otomatik, düşük genlik %70), kırpma
(kapak denetimi), üçgen eki, tam açık çene açısı (rad), boyalı ifade. Her yüzlü modelde morph değil 9 kemik pozu:
`agiz_ac, agiz_o, agiz_e, gulumse, uzgun, kas_kalk, kas_cat, goz_kirp, alay`.

| Model | Yüz | Nirengi | Kırpma | Üçgen | Çene | Boyalı |
|---|---|---|---|---|---|---|
| ajan | evet | oto | var | +26 | 0.38 |  |
| aksemseddin | **yüz yok** (ağız Head ağırlıklı değil) | – | – | – | – |  |
| arkeolog_3024 | evet | oto | yok | +20 | 0.48 |  |
| asir | evet | oto | var | +26 | 0.36 |  |
| asker_yeniceri | evet | elle | var | +20 | 0.34 |  |
| asker_yeniceri_mavi | evet | oto | var | +26 | 0.40 |  |
| asker_yeniceri_yesil | evet | oto | var | +20 | 0.37 |  |
| astronot | evet | elle | var | +20 | 0.36 |  |
| azap | evet | oto | var | +24 | 0.50 | gülümseme |
| azap2 | evet | oto | var | +24 | 0.33 |  |
| balikci | evet | elle | var | +24 | 0.37 |  |
| baltaoglu | evet | oto | yok | +26 | 0.35 |  |
| biz_cocuk | evet | oto | var | +22 | 0.25 |  |
| biz_erkek | evet | oto | yok | +24 | 0.46 |  |
| biz_erkek2 | evet | oto | var | +24 | 0.28 |  |
| biz_erkek3 | evet | oto | var | +26 | 0.39 |  |
| biz_erkek4 | evet | oto | var | +24 | 0.36 |  |
| biz_kadin | evet | elle | var | +26 | 0.38 |  |
| biz_kadin2 | evet | oto | yok | +24 | 0.48 |  |
| biz_kadin3 | evet | oto | var | +20 | 0.35 |  |
| biz_kesis | evet | oto | yok | +22 | 0.27 |  |
| biz_mizrakci | evet | oto | yok | +20 | 0.45 |  |
| biz_muhafiz | evet | oto | yok | +26 | 0.38 |  |
| biz_okcu | evet | oto | var | +22 | 0.44 |  |
| biz_papaz | evet | elle | var | +24 | 0.27 |  |
| biz_saray_1 | evet | oto | var | +22 | 0.38 |  |
| biz_saray_2 | evet | oto | var | +26 | 0.34 |  |
| bizans_pecheli | evet | oto | var | +24 | 0.50 |  |
| buro_cemal | evet | oto | var | +20 | 0.37 |  |
| buro_hatice | evet | oto | var | +24 | 0.39 | kızgın kaş |
| buro_memur | evet | oto | var | +20 | 0.38 |  |
| buro_memure | evet | oto | var | +22 | 0.40 |  |
| buro_nuran | evet | oto | var | +20 | 0.47 | gülümseme |
| buro_riza | evet | oto | yok | +24 | 0.29 |  |
| buro_sabri | evet | oto | yok | +24 | 0.31 |  |
| cavus | evet | elle | var | +20 | 0.50 |  |
| cayci | evet | oto | var | +20 | 0.45 | gülümseme |
| cemil | evet | oto | var | +24 | 0.19 |  |
| ceneviz_asker | evet | oto | yok | +22 | 0.44 |  |
| ceneviz_tuccar | evet | oto | yok | +20 | 0.49 | gülümseme |
| cengiz | evet | oto | yok | +22 | 0.42 | kısık göz |
| curie | evet | elle | var | +24 | 0.35 |  |
| deniz | evet | oto | var | +28 | 0.47 | gülümseme |
| dervis | evet | oto | yok | +24 | 0.32 | kaş |
| deveci | evet | oto | var | +22 | 0.45 |  |
| diyojen | evet | oto | var | +22 | 0.44 |  |
| dragan | evet | oto | var | +22 | 0.34 |  |
| ece | evet | elle | yok | +34 | 0.37 | sırıtma |
| edirneli_kadin | evet | oto | var | +20 | 0.50 | gülümseme |
| edison | evet | elle | var | +22 | 0.45 |  |
| einstein | evet | oto | var | +24 | 0.36 |  |
| evliya | evet | oto | yok | +24 | 0.50 |  |
| fatih | evet | elle | var | +24 | 0.33 |  |
| fesli_efendi | evet | oto | var | +22 | 0.38 |  |
| firuz | evet | elle | var | +20 | 0.47 |  |
| fotrlu_1920 | evet | oto | var | +26 | 0.33 |  |
| gagarin | evet | oto | var | +22 | 0.43 | sırıtma |
| galata_balikci | evet | oto | var | +20 | 0.37 |  |
| galata_ikiz | evet | oto | var | +28 | 0.48 |  |
| galata_noter | evet | elle | var | +26 | 0.42 |  |
| galata_sarapci | evet | oto | var | +20 | 0.29 |  |
| galileo | evet | elle | var | +20 | 0.37 |  |
| giustiniani | evet | elle | var | +24 | 0.50 | sırıtma |
| grant | evet | elle | var | +24 | 0.42 |  |
| gurani | evet | oto | var | +26 | 0.44 |  |
| hacli_sovalye | evet | oto | yok | +20 | 0.45 |  |
| halil | evet | elle | var | +24 | 0.36 |  |
| hamal | evet | oto | var | +22 | 0.38 | kaş |
| hasan | evet | elle | var | +20 | 0.42 |  |
| hikmet | evet | elle | var | +24 | 0.28 |  |
| hikmet_genc | evet | oto | var | +30 | 0.35 |  |
| huseyin | evet | elle | var | +22 | 0.48 |  |
| imparator | evet | elle | var | +22 | 0.50 |  |
| isidoros | evet | oto | var | +28 | 0.25 |  |
| ismail_hamza | evet | oto | var | +30 | 0.41 |  |
| kadri | evet | elle | var | +22 | 0.37 |  |
| kanuni | evet | elle | var | +26 | 0.50 |  |
| karaca_bey | evet | elle | var | +24 | 0.43 | kızgın kaş |
| kasim | evet | oto | var | +20 | 0.46 |  |
| kleopatra | evet | oto | var | +24 | 0.34 |  |
| kolomb | evet | oto | yok | +20 | 0.42 |  |
| kukuletali | evet | elle | yok | +26 | 0.41 |  |
| kurye | evet | oto | var | +22 | 0.48 |  |
| latin_halk_1 | evet | oto | var | +26 | 0.38 |  |
| latin_halk_2 | evet | oto | var | +26 | 0.34 |  |
| latin_kaptan_c | evet | oto | var | +24 | 0.47 |  |
| latin_kaptan_v | evet | oto | var | +20 | 0.42 |  |
| leon | evet | oto | var | +28 | 0.50 |  |
| leonardo | evet | elle | var | +22 | 0.50 | kızgın kaş |
| lutfi | evet | oto | var | +22 | 0.46 | gülümseme |
| macar_elci | evet | oto | var | +22 | 0.39 |  |
| marcopolo | evet | oto | var | +24 | 0.33 |  |
| mimarsinan | evet | oto | var | +20 | 0.45 |  |
| minotto | evet | oto | yok | +20 | 0.42 |  |
| mozart | evet | oto | var | +24 | 0.41 |  |
| mudur | evet | oto | var | +26 | 0.28 | gülümseme, göz |
| napolyon | evet | elle | var | +20 | 0.45 |  |
| nasreddin | evet | oto | var | +22 | 0.41 |  |
| newton | evet | oto | var | +24 | 0.42 | kızgın kaş |
| nihat | evet | elle | var | +20 | 0.37 |  |
| niko | evet | elle | var | +26 | 0.40 | gülümseme |
| notaras | evet | elle | var | +24 | 0.40 |  |
| novo_madenci | evet | oto | var | +20 | 0.44 |  |
| ordu_pazarci | evet | oto | var | +22 | 0.43 |  |
| osm_cocuk | evet | oto | var | +24 | 0.38 |  |
| osm_esir | evet | oto | var | +24 | 0.37 |  |
| osm_kalpak | evet | oto | var | +22 | 0.34 |  |
| osm_sarikli_er | evet | oto | var | +20 | 0.48 |  |
| osm_sarikli_sivil | evet | oto | var | +30 | 0.38 |  |
| osm_ulema | evet | oto | var | +24 | 0.36 |  |
| osmanli_isci | evet | oto | var | +24 | 0.33 |  |
| radu | evet | elle | var | +22 | 0.44 |  |
| rehber_2187 | evet | oto | var | +32 | 0.44 | sırıtma |
| rehber_2187b | evet | oto | yok | +26 | 0.36 | sırıtma |
| robot_stajyer | **yüz yok** (göz arası 0.008) | – | – | – | – |  |
| roma_lejyoner | evet | oto | yok | +24 | 0.42 |  |
| roma_senator | evet | oto | var | +20 | 0.45 |  |
| s1977_cocuk | evet | oto | var | +22 | 0.47 | gülümseme |
| s1977_erkek | evet | oto | var | +24 | 0.36 |  |
| s1977_kadin | evet | oto | yok | +28 | 0.45 |  |
| s2026_erkek | evet | oto | var | +22 | 0.42 |  |
| s2026_kadin | evet | oto | var | +24 | 0.42 |  |
| saniye | evet | oto | yok | +24 | 0.35 | kızgın kaş |
| sehzade | evet | oto | var | +26 | 0.37 |  |
| sehzade2 | evet | oto | var | +22 | 0.34 |  |
| servis_soforu | evet | elle | var | +22 | 0.39 |  |
| sezar | evet | oto | var | +20 | 0.45 |  |
| sfrancis | evet | oto | var | +36 | 0.38 |  |
| shakespeare | evet | oto | var | +26 | 0.47 |  |
| sipahi | evet | oto | yok | +28 | 0.47 |  |
| sokrates | evet | oto | var | +24 | 0.29 |  |
| tellal | evet | elle | var | +20 | 0.50 |  |
| tesla | evet | oto | var | +22 | 0.39 |  |
| theodoros | evet | elle | var | +26 | 0.43 |  |
| tolga | evet | elle | var | +28 | 0.41 | sırıtma, kaş |
| tolga_fessiz | evet | oto | var | +28 | 0.44 | gülümseme |
| tolga_kaftan | evet | oto | var | +24 | 0.31 | gülümseme |
| tolga_pijama | evet | oto | var | +32 | 0.33 | sırıtma, kaş |
| topcubasi | evet | oto | var | +26 | 0.32 |  |
| tuccar | evet | oto | yok | +24 | 0.46 | kapalı göz |
| urban | evet | oto | yok | +22 | 0.36 |  |
| venedik_denizci | evet | oto | yok | +26 | 0.26 | gülümseme |
| vezir | evet | oto | var | +28 | 0.50 |  |
| vezir2 | evet | oto | var | +26 | 0.37 |  |
| vlad | evet | oto | var | +24 | 0.35 |  |
| vlad_cocuk | evet | elle | var | +22 | 0.50 |  |
| yakovos | evet | elle | var | +20 | 0.37 |  |
| zaganos | evet | elle | var | +24 | 0.36 | kızgın kaş |

## Testler
- **Parse**: PARSECHECK PASS (393 betik).
- **Yeni test** `tests/_yuz31/yuz_denetim.tscn` (pakette, `run_tests.sh` parça 2): her kadro modeli için
  `YUZAUDIT model=… yontem=kemik sekil=9 jaw=1 kemik=7 cene=…% dikis=… head05=… kapanis=…` ya da `yuz_yok`;
  son satır `YUZTEST PASS hata=0 model=148 yuzlu=146` (`test/yuzaudit.txt`). Sayısal ölçütler (DÜZELTME 13):
  GDeri'nin yüklediği iskelette yüz kemiği sayısı = kaynak (7); doku dikişi açılması 0; tam açık `agiz_ac`'ta çene
  inişi boyun %1,5–3'ü (elle doğrulanmışta; otomatikte ≥ %1; model başına açı kalibrasyonuyla hepsi ≈ %2); Head
  ağırlığı < 0,5 köşede fark 0; satır bitince 0,15 sn'de ağırlık < 0,02 (ölçülen 0,000).
- **Sesli satır** (autotest kapalı, pencereli xvfb, gerçek ses: `tests/_yuz31/konusma.tscn`): LipSync gerçek
  değer veriyor (0,3–0,9); ağız ağırlıkları 6 karede değişiyor (ör. Hikmet 0,74 → 0,31; Fatih 0,74 → 0,38 → 0,86);
  satır bitince 0,15 sn'de 0,000.
- **Bölümler GDERI=1 ×1**: 0, 1, 3, 5, 9, 12, 13, 14, 17, 21, 24, 26, 31o, 44b — **hepsi AUTOTEST PASS**, SCRIPT
  ERROR 0. Not: 3. bölüm ilk koşuda (makinede üç ağır koşu birlikteyken) motor içinde sinyal 11 ile çöktü; tek başına
  yeniden koşuda PASS. Yığın izinde betik satırı yok (motor). "GDERI yok" satırları tabandakiyle aynı türden (Hitler
  bilerek, Coco "iste", `hat=` boş figüran).
- **GDERI=0 ×1** (eski bebek): 1, 3, 9, 13, 26 — **hepsi PASS**.
- **Paket `tests/run_tests.sh` (QUICK=1)**: bu kapta tam paketin dört parçası (~440 koşu, bölüm başına 3–5 dk) gün
  sürerdi; hızlı paket koşuldu. 70 bölüm koşusu (`--autotest`, `=byz`, `=osm`, `12/12b --autotest=next`):
  **70/70 AUTOTEST PASS**, SCRIPT ERROR 1 (10 byz, bir kez; tek başına yeniden koşuda yok), YUKLEMEAUDIT_KESIN 2
  (3 ve 14, makinede 2–3 ağır koşu birlikteyken; tek başına 3: 2,6 sn, 14: 2,6 sn ve `GDERI_YUZ0=1` ile 2,3 / 2,7 sn →
  yüzden değil, paralel yükten). Bölüm dışı bütün denetimler PASS: PARSECHECK, ESYATEST, anahtar/ses/çıkış denetimleri,
  JOURNEY, arena/merdiven, asker ölçümü, ELESYA hata=0, AYAKKAYMA hata=0, **YUZTEST PASS**, KUM (katalog, belge,
  editör), FX, CAM, PORTRAIT (140 konuşan), PLAYTEST, SMOOTH, UIFIT, GUNCELLEME, PLAY35O, ACH, ROUTE, SNAP, WORLD,
  FLIGHT, WALK, MAP, QUIP, CREATOR, CITY, STREET, FOCUS, traversal, MENURETURN. Paket sonu `rc=1` yalnız sarmalayıcının
  bilerek atladığı (ayrıca koşulan) bölüm koşularından. PACE 8y (yalnız QUICK dışı) koşulmadı. Kayıtlar `test/`.

Not: bölüm koşularında motor içi çökme (sinyal 11) iki kez görüldü (3 kesin, 14 olası), ikisi de makinede birden çok
ağır koşu varken; 3 ve 14 tek başına toplam 6 yeniden koşuda çökmedi. Yığın izinde betik satırı yok. Önlem olarak yüz
güncellemesi iskelet/kişi geçerliliğini denetliyor (model geri alınınca yüz durur).

## Başarım
Ölçüm `YUZ_OLC=1` (beş saniyede bir `YUZPERF`), başsız autotest, önce = `GDERI_YUZ0=1` (yüz yok, yalnız sayaç):

| Bölüm | Yüz güncellemesi (µs/kare) önce → sonra | Güncellenen yüz/kare | İşlem süresi (ms/kare) önce → sonra |
|---|---|---|---|
| 13 | 0 → 9 | 0 | 19,6 → 23,6 (tek örnek, gürültü) |
| 26 | 13 → 374 | 5,6 | 183 → 177 (gürültü içinde) |

- Yüz başına ≈ 65 µs (yalnız ≤ 15 m + ekranda); uzaktaki kişiye (> 22 m seyreltme kademesi) hiç çağrı yok;
  ağırlık değişmediyse kemiğe yazılmaz (iskelet kirlenmez).
- Çizim çağrısı ve malzeme sayısı değişmez (kemik yöntemi; blend shape yok → gl_compatibility'de ek geçiş yok).
  Üçgen: model başına +20..+36 dejenere üçgen (dinlenmede alanı 0; ağız içi perdesi ve kapak).
- Başsız koşu yazılım çizimli olduğundan işlem süresi farkı ölçüm gürültüsünün altında; asıl maliyet yüz
  güncellemesinin kendisi (26'da kare başına 0,37 ms).

## Hâlâ kötü olanlar / bilinen sınırlar
- **Boyalı ifade (30 model)**: dokudaki sırıtma/çatık kaş kemikle silinemez; `model_iste.md`'deki nötr yüzlü
  yeniden üretim gelene dek sınırlı genlik. Tolga ve Giustiniani en belirgin olanlar (dişli sırıtma).
- **Kapak yaması düz renkli**: kapanınca göz üstündeki tek bir ten renginden badem biçimli yama; yakın planda
  (portre kartı, 1 m) yama olduğu seçilebiliyor, oyun uzaklığında kırpma olarak okunuyor. 27 modelde kapak denetimi
  geçmedi → kırpma yok (KARAR 2).
- **Otomatik nirengili 109 model** düşük genlikli (%70); birkaçında (ör. `cemil`, `ceneviz_tuccar`, `cengiz`) ağız
  çizgisi bıyığın hemen altında, açılış biraz yüksek. Elle düzeltme `tools/yuz/olcu.json` "elle" alanına yazılıp araç
  yeniden koşulunca düzelir (yöntem `tools/yuz/yuz.py` başında).
- **Seyrek ağlı sakallarda** (yakovos, isidoros) ağız açıklığı üçgen biçimli: sakal ağı kaba, dudak yolu kısa.
- **Yüz yok (2)**: `robot_stajyer` (ekran yüz, bilerek), `aksemseddin` (ağız bölgesi boyun ağırlıklı; Head < 0,5
  kuralı çene kemiğine izin vermiyor). İkisinde eski hâl (gövde animasyonu, yüz sabit).
- **Pişmiş kalabalık** (`GDeriPisir`, `Crowd`): yüzsüz (uzak; DÜZELTME kapsamı dışında).
- **Ortam (bu kap)**: Godot'nun tam içe aktarması 15 GB bellekte GLB aşamasında öldürüldü; kadro içe aktarımı ses ve
  belge klasörleri geçici `.gdignore` ile dışarıda bırakılarak yapıldı (dosyalar silindi, kayda girmedi). Bu yüzden
  yerel uid önbelleğinde bazı başka varlıklar için "invalid UID … using text path" uyarıları çıkıyor (yalnız bu
  kapta; depoya etkisi yok). `run_tests.sh`'ın başındaki `--import` çağrısı bir sarmalayıcıyla atlandı.
- 10. bölüm (byz) hızlı pakette bir kez `SCRIPT ERROR: Trying to assign value of type 'Nil' to … PackedVector3Array`
  verdi; tek başına yeniden koşuda yok (PASS). Yüz kodunda PackedVector3Array kullanımı yok; adaylar
  `duelist.gd:410/593`, `walker.gd:327` (dokunulmadı).

## Model iste
`model_iste.md`: 30 model (boyalı sırıtma/gülümseme 20, çatık/kalkık kaş 8, kısık/kapalı göz 2), yakın kareleri
`kare/boyali/`. İstek: aynı modeller nötr yüzle (ağız kapalı, düz dudak, rahat kaş, açık göz). Gelince
`python3 tools/yuz/yuz.py <ad>` + `kapak_denetim.py` + `veri.py`; olcu.json'daki `boyali` alanı silinir.

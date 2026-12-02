# G28 durum: BİTTİ

Dal `wip/tolga28`, taban `wip/ist2-birlesik` e6ef7dd9f (0.99.135 + G27 + G26b; paket dalı `wip/gkadro-paket` d56a2754 zaten tabanın atası).
Godot 4.4.1 (başsız içe aktarım; kareler Xvfb + opengl3, llvmpipe).

## Başlangıç denetimi (DÜZELTME 1, 3)

### İşlev adları (tabanda, `grep`)
| İşlev | Yer |
|---|---|
| `Player._hand_base` | `player.gd:62` |
| `Player._vm_sync` | `player.gd:209` |
| `Player._animate_hands` / `_animate_free_hand` | `player.gd:1102` / `:1180` |
| `FREE_SHOULDER` | `player.gd:1172` |
| `Player.set_pyjama` / `_sleeve_color` | `player.gd:1582` / `:1601` |
| `Player._build_free_hand` (`free_rig = HandRig.new`) | `player.gd:1631` (`:1642`) |
| `Player._build_hand` (`rig = HandRig.new`) | `player.gd:1803` (`:1815`) |
| `Player._build_scanner` | `player.gd:1839` |
| `Player.press_red` | `player.gd:1891` |
| `Player._me_person` | `player.gd:2038` |
| `Player.show_badge` / `show_prop` | `player.gd:2058` / `:2095` |
| `Player.camera_hold` | `player.gd:2363` |
| `Player.select_item` (`Items.build`) | `player.gd:2596` (`:2620`) |
| `Player.hold_both` | `player.gd:3161` |
| `Items.build` / `open_book` / `bureau_camera` / `camera_print` | `items.gd:88` / `:193` / `:230` / `:257` |
| `CannonCrew._item_mesh` / `_rammer_mesh` / `_spawn_supply` / `_crew_tool` | `cannon_crew.gd:970` / `:986` / `:993` / `:1106` |
| `GDeri.acik()` (preload ile; `class_name` yok) | `scripts/npc/g_deri.gd:143` (ayar `gderi`, ortam `GDERI`, `--gderi=`) |
| `gderi_model` metası | `g_deri_esleme.gd:168` (`_coz` başı; `var_mi` katalog + dosya ister) |

### Paket karşılaştırması (KARAR 2 ve 4'teki adlar)
Hepsi depoda: `tolga_fessiz`, `tolga_pijama`, `tolga_kaftan`, `hikmet`, `nihat` (kadro, 83 kemik, parmaklı);
`esya_cakmak_kirmizi`, `esya_termos_kirmizi`, `esya_tarih_kitabi`, `esya_leblebi_kesesi`, `esya_misafir_izni`,
`esya_tezkire_acik`, `esya_selfie_kamerali`, `esya_telsiz_kumanda2`, `esya_fotograf_makinesi`, `esya_ok`,
`esya_nisan_hedefi`, `esya_kazan`, `esya_mangala`, `esya_mangala_tasi`, `esya_kayik_kuregi`, `esya_yuzuk`, `esya_ahize`,
`esya_tornavida`, `esya_terlik`, `esya_sehzade_defteri`, `esya_bombard_namlu`, `esya_bombard_kizak`,
`esya_top_namlu_kucuk`, `esya_top_kundak_kucuk`; seri: `sahi_top`, `barut_fici`, `fici`, `gulle_yigini`, `kazan`.

Model iste (pakette yok): Nihat'ın Paradoks Tarayıcısı, Nihat'ın kimlik kartı, tapa sepeti (saman tapa yığını).

## KARAR 3 karesi (Faz A'nın ilk işi)
`kare/karar3_telefon_bugun_72.png`, `kare/karar3_telefon_tolga_kolu_72.png`, `kare/karar3_yan_yana_kirpik.png`
(`tests/_tolga28/kol_kare.tscn`: Tolga'nın modelinden yalnız sağ kol, 957/9519 üçgen; iki kemikli IK, 72°, 1920×1080).
- Ölçüm (`el_doku.py`, model 1,75 m boya ölçekli): sağ el 445–730 üçgen; elin dokusu 3,4–5,2 doku pikseli/cm
  (tolga 3,63; fessiz 3,45; pijama 4,29; kaftan 3,76; hikmet 3,78; nihat 5,17). Oyuncunun bakışında el 0,4 m ötede,
  72°/1080p'de ~18,6 ekran pikseli/cm: bir doku pikseli ~5×5 ekran pikseline yayılır. El ekranda ~450 px boyunda.
  Modelin eli 0,22 m (bugünkü elden ~%30 iri).
- Karede parmaklar köşeli (eklem başına 1–2 halka), doku lekeli ve bulanık; bugünkü el keskin.
- **Karar: (c).** Bugünkü el (HandRig) kalır; yalnız eşyalar modele geçer. Rapora "model iste: birinci şahıs kol".
  Bu yüzden tırmanma elleri, kol salınımı, kıyafete göre kol modeli işleri bu turda yok (G28b, yüksek ayrıntılı kol gelince).

## Faz A: TAMAM
- `scripts/player/esya_model.gd` (yeni, `EsyaModel`): model eski prosedürel eşyanın kutusuna oturur (köken, eksen,
  boy aynı; DÜZELTME 19), dokulu toon kontursuz malzeme (DÜZELTME 20), köke `esya_tur` metası (KARAR 5).
- `Items.build`: anahtar açıkken model, kapalıyken `Items.prosedurel` (bugünkü gövde, bit bit aynı).
  Çanta: telefon, kırmızı çakmak, tarih kitabı, leblebi kesesi (+ yazı levhası), powerbank, koli bandı, kırmızı termos,
  kameralı selfie çubuğu, kolonya; cep: yedek fes, misafir izni (+3 satır levhası), açık tezkire (+tuğra ve satırlar).
  Rubik küpü prosedürel, siyah gövde + yuvarlatılmış çıkartmalar (KARAR 2).
- Telsiz-Kumanda: `esya_telsiz_kumanda2`, kırmızı ışık modelin düğmesinde (`press_red` aynı).
- Büro makinesi: `esya_fotograf_makinesi`; `BureauCamera`, `Flash`, yazılar korunur, yüzeye kaydırılır.
- Açık kitap prosedürel; kapak rengi kitap modelinin dokusundan (`5584b8`).
- Kareler: `kare/esya/*_once_sonra.png` (oyuncu bakışı 1920×1080'den sağ yarı kırpık, dinlenme + kullanma),
  `kare/esya/studyo_eski_yeni_13_esya.png`.

## Faz B: TAMAM
- `cannon_crew.gd`: oyuncunun taşıdığı barut torbası (`esya_barut_torbasi`), tapa (`esya_tapa`), gülle (`esya_gulle`),
  harbi (`esya_harbi`, ana ekseni Y, tokmak başı +Y); uçan gülle, makara güllesi, tayfanın `CrewBall`'u modelle.
  Malzeme yığınları: gülle → `mekan2/gulle_yigini2` (G26b'nin taş gülle yığını; `seri/gulle_yigini` çizgi film turuncusu
  olduğu için kullanılmadı), barut → ağzı bağlı barut torbaları, tapa → hasır sepet (`esya_sepet`) içinde tapalar.
  Tokmak sehpası prosedürel (iki direk, kiriş: silindir).
- Gülle ve harbi iki elde (`Player.hold_both`, DÜZELTME 25); vuruşta eldeki harbi kamera uzayında 0,4 m ileri
  sürülüp çekilir (0,15 + 0,25 sn, bugünkü süreler; dünyadaki kopya yok). Son vuruşta eskisi gibi hemen biter.
  Yalnız anahtar açıkken; kapalıyken sol el + kopya tokmak (bugünkü yol).
- Toplar: 17O'daki üç bombard `esya_bombard_kizak` + `esya_bombard_namlu`; 18B'deki Bizans topu ve arena topu
  `esya_top_kundak_kucuk` + `esya_top_namlu_kucuk` (`Pivot`, `Muzzle`, katı kutular aynı; namlu ağzı modelin ağzında).
  17O'nun altı yerdeki güllesi ve 18B'nin üç güllesi `esya_gulle`.
- Kanıt kareleri: `kare/top/18b_adimlar_once_sonra.png` (barut, tapa, gülle, tokmak, nişan, ateş; iki kip),
  `kare/top/17o_*` (`--flag=trailer:true --flag=topsnap:DİZİN`).
- Testler: 17o ve 18b PASS (iki kip), arena `=cannon`, `=osm_cannon` PASS (iki kip; cannon_hits=3).
- Tekme bacağı: kol kararı (c) olduğu için prosedürel kaldı (KARAR 9; model kolu gelince birlikte).
- Fitilli tüfek, düello eli ve kılıcı: KARAR 10'a göre G28b (kalan listesinde).

## Faz C: TAMAM
- KARAR 7: mini oyunlar (okçuluk, kazan, mangala, pazarlık) bu görevde kapsam dışı; kürek G27'nin. Faz C: `show_prop`
  eşlemesi ve taşıma yükleri.
- `show_prop` (`EsyaModel.goster`, ağlar bir alt düğümdeyse orada değişir; ışıyan parçalar ve ışık kalır):
  letter → `esya_mektup`, knife → `esya_bicak` (ucu yukarı), torch → `esya_mesale` (alev ve ışık aynı),
  hammer → `esya_tokmak` (28O'nun ahşap kazık tokmağı; `esya_cekic` demir çekiç olduğu için değil), plank → `esya_kalas`,
  tea → `esya_cay_bardagi`, fez → `esya_yedek_fes`, ring → `esya_yuzuk`, handset → `esya_ahize`,
  screwdriver → `esya_tornavida`, slipper → `esya_terlik`, powder → `esya_barut_torbasi`; çanta/cep türleri `Items.build`.
  Prosedürel kalan (model iste ya da uymuyor): card / tolga_card (`esya_kartvizit` bükük, yazı oturmaz), ladle
  (`esya_kepce` çorba kepçesi; döküm kepçesi değil), newspaper, policy, form, towel, apron, kaftan, pole, towel_pole,
  book (kırmızı kapaklı açık kitap), sehzade_notebook (sayfaları çizimli; `esya_sehzade_defteri` kapalı defter), cube.
- Taşıma yükleri (yalnız oyuncunun yükünü kuran satırlar): 22O sepet → `esya_sepet`, kova → `esya_kova`; 29 kova →
  `esya_kova`; 20 toprak küfesi → `esya_sepet`, kalas → `esya_kalas`; 20O yağ testisi → `esya_toprak_comlek`.
  Prosedürel kalan: 20'nin fıçısı ve ok sandığı, 22O'nun dürülmüş derisi (model iste).
- Kare: `kare/esya/goster_once_sonra.jpg` (gerçek Player, `tests/_tolga28/goster_kare.tscn`, iki kip).

## Faz D: TAMAM
- Ayna/fotoğraf kipi: `_me_person` → `gderi_model` (altı kılık) TAMAM; `kare/ayna_alti_kilik_once_sonra.jpg`.
- Tam paket (412 koşu) GDERI=1 dört parçada başladı; bu makinede (4 çekirdek, llvmpipe yok, başsız ~6 dk/koşu)
  bir kip ~10 saat. 37 koşu (bölüm 0–6, garaj) PASS, hata 0; sonra durduruldu. Yerine değişen kodu kapsayan hedefli
  liste (garaj, 17o, 18b, 20, 20o, 22o, 28o, 29, 32o, 33o, 34o bütün çeşitleriyle = 53 koşu) iki kipte koşuyor.
- Hedefli liste (53 koşu) iki kipte PASS; GDERI=1'deki harbi VISAUDIT'i düzeltildi, 20o/28o yeniden 14/14 PASS.
  Parse, ESYATEST, python denetimleri, merdiven, arena top çeşitleri PASS. Tam paketin tamamı koşulamadı (rapor §3).
- Rapor: `rapor.md`. Sahibine kareler: `kare/sahip_*.jpg` (10).

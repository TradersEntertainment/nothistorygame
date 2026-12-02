# G28 durum: SÜRÜYOR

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

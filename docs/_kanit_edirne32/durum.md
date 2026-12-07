# G32 durum: BİTTİ

Dal `wip/edirne32` (taban `wip/edirne32-taban` 29ddff3b). Godot 4.4.1 (resmî ikili, scratchpad), xvfb 1600×900 opengl3.

## Faz 0: TAMAM
- Plan: `plan.md` (alan × model × konum).
- Araçlar: `tests/_edirne32/` — `olcu.gd` (ölçü tablosu + y kesitleri), `studyo.gd` (model yönü kareleri, `kare/studyo/`),
  `kare.sh` (17e canlı çekim), `yakin.gd` (göz hizası ve yakın sonda kareleri, kurulum süresi, çizim/üçgen), `zfight.gd`
  (DÜZELTME 21).
- Önce kareleri (taban kod): `kare/once/` 31 canlı kare (`edirne_legend`); `kare/sonda_once/` 36 sonda karesi (göz hizası
  1,6 m ve 0,5–3 m yakın: havuz kenarı, çınar altı, şimşir, köşk içleri, kütüphane masası, raf, Vlad'ın köşesi…).
- Önce ölçümleri: saray kurulumu 289 ms (yakin.gd); genel bakış karesi 418 çizim / 826 bin üçgen (genel_kuzey);
  ZFIGHT32 46 hata (eski kutuların üst üste binen yüzleri); `--chapter=17 --autotest=edirne_legend` PASS, YUKLEMEAUDIT
  ilk kare 5001 ms (KESIN; o sırada ekranlı çekim de koşuyordu: Faz D'de tek başına yeniden ölçülür).
- Not: depoda `.godot/` yok; ilk içe aktarma iki kez bellek sınırında (14 GB) öldü. Çare: `docs/` köküne yerel, KAYDEDİLMEYEN
  bir `.gdignore` (5780 kanıt resmi içe aktarılmıyor; öbür kanıt dizinlerindeki gibi). Kendi kanıt dizinime kalıcı
  `.gdignore` kondu (öbür `_kanit_*` dizinleri gibi).

### Model ölçü tablosu (katalog `gercek` ↔ model kutusu gerçek ölçekte ↔ oyunda)
| model | katalog | gerçek ölçekte kutu (x × y × z m) | oyunda | not |
|---|---|---|---|---|
| edirne_cinar | boy 13 | 11,8 × 13,0 × 12,3 | ×0,92–1,05 | taç geniş: köşk saçaklarına yakınlık karede denetlendi |
| edirne_servi | boy 9 | 1,7 × 9,0 × 1,7 | ×0,85–1,10 | |
| edirne_elma_agaci | boy 3,8 | 3,0 × 3,8 × 3,5 | ×0,80–1,08 | |
| edirne_simsir_bordur | uzun 2 | 2,0 × 0,46 × 0,39 | 2 m parça | |
| edirne_lale_tarhi | uzun 2,6 | 1,6 × 0,62 × 2,6 | ×0,85–1,15 | uzun ekseni z |
| edirne_gul_tarhi | uzun 3 | 1,0 × 0,63 × 3,0 | 3 m | uzun ekseni z |
| edirne_asma_cardagi | boy 2,7 | 3,5 × 2,7 × 3,9 | aynı | |
| edirne_tas_seki | uzun 2 | 0,64 × 0,56 × 2,0 | aynı | uzun ekseni z |
| edirne_fiskiye | boy 0,9 | 1,7 × 0,9 × 1,7 | en 3,0 (×1,76; boy 1,6) | DÜZELTME 17 |
| edirne_bakir_sini | uzun 0,8 | 0,80 × 0,70 × 0,80 | aynı | katlanır ayaklı, ibrik ve tasları modelde |
| edirne_avlu_duvari | uzun 4 (boy 4,6) | 0,55 × 2,72 × 4,0 | boy 4,6'ya tekdüze (×1,69) → parça ≈ 6,8 m, kalınlık 0,8'e | katalogdaki 4,6 boy modelde yok (4 m'de 2,72) |
| edirne_rehine_odalari | uzun 8 | 5,4 × 3,6 × 8,0 | aynı; sırtı avlu duvarının ardına gömülü | sundurma + saçakla 5,4 m derin |
| edirne_kitaplik | boy 2,3 (uzun 1,8) | 0,58 × 2,30 × 2,29 | ×0,95 → 2,18 × 2,19 × 0,55 | önü +x; raf üstleri boyun %12/27/42/60'ında |
| edirne_yazi_masasi | uzun 1,6 (boy 0,72) | 0,75 × 0,65 × 1,6 | tabla 0,72'ye (y ×1,11) | |
| edirne_gok_kuresi | boy 1,2 | 0,68 × 1,2 × 0,68 | aynı | |
| edirne_usturlap_askisi | boy 1,5 | 0,80 × 1,5 × 0,48 | ×1,39 (levha ortası 1,25 m) | levhanın yüzü +x |
| edirne_kandillik | uzun 0,9 | 0,78 × 1,02 × 0,90 | aynı | |
| edirne_harita_levhasi | uzun 1,2 | 0,05 × 0,87 × 1,2 | aynı | yüzü +x |
| edirne_kursu_mushaf | boy 1,3 | 0,52 × 1,3 × 0,53 | aynı | mushaf +x'e açık |
| edirne_divit_hokka | uzun 0,3 | 0,20 × 0,09 × 0,30 | aynı | |
| edirne_minder | uzun 0,7 | 0,70 × 0,19 × 0,69 | oturma: 0,05–0,07 kalınlığa basık | DÜZELTME 32 |
| edirne_sedir_yastikli | uzun 2,2 | 0,88 × 0,88 × 2,2 | aynı | önü +x |
| edirne_hat_levhasi | uzun 0,9 | 0,04 × 0,45 × 0,90 | ×2 (1,8 m) | yüzü +x |
| edirne_kutuk_tabure | boy 0,45 | 0,48 × 0,45 × 0,47 | Vlad 0,34; takoz 0,27 | |
| edirne_yontma_kutugu | uzun 1,0 | 0,48 × 0,41 × 1,0 | derinlik 0,49 | üstü takozlarla 0,66 |
| edirne_sopa_demeti | uzun 1,2 | 0,89 × 3,02 × 1,2 | boy 1,2 (uyum boy) | katalog ref "uzun" ama model dik: boyla |
| edirne_ok_sadagi | uzun 0,75 | 0,28 × 0,79 × 0,75 | aynı | eğik duruşlu |
| esya_nisan_hedefi | boy 1,3 | 0,64 × 1,3 × 0,69 | ×1,14 (göbek 1,0 m) | yüzü +x |
| edirne_eski_cami | uzun 40 | 39 × 49 × 40 | aynı, uzak katman | |
| edirne_uc_serefeli_insaat | uzun 60 | 60 × 64 × 49 | aynı, uzak katman | |
| edirne_saray_kapisi | — | 0,52 × 1,0 × 0,92 (birim) | boy 6,2 → 5,7 × 6,2 × 3,2 | kiremit örtülü kapı yapısı; yüzü +x; çatısı karlı → Faz D'de bırakıldı |
| edirne_saray_kapisi2 | — | 0,85 × 2,0 × 2,5 (stüdyo) | boy 6,2 → 2,6 × 6,2 × 7,75 | yaz, karsız; iki kubbeli kule; yüzü +x |
| edirne_edirne_evi | — | 0,90 × 1,0 × 0,82 (birim) | boy 7 | çatısı açık renk (uzakta) |
| otag_ici_rahle | — | 0,59 × 0,71 × 0,98 (birim) | boy 0,35 | X ayaklı, açık mushaf modelde |
| otag_ici_buyuk_hali | — | 1,0 × 0,29 × 0,94 (birim) | ayak izine; 2 cm'ye basık | |
| otag_ici_hali2 | uzun 6 | 6,0 × 0,20 × 3,8 | 1,8 m; 2 cm'ye basık | |
| otag_ici_sedir | — | 0,44 × 0,41 × 1,0 (birim) | derinlik 0,55, boy 2,3 | önü +x |
| otag_ici_mangal | — | 0,87 × 0,62 × 1,0 (birim) | boy 0,56 (ağız) | iç tabanı boyun %60'ında |
| esya_kitap / esya_sehzade_defteri / esya_acik_kitap_kirmizi | (EsyaModel) | uzun ekseni x / x / z | eşya kutusuna | DÜZELTME 15 |

## Faz A: TAMAM
Bahçe + havuz + duvarlar + zemin (`scripts/level/edirne_palace.gd` `_zemin`, `_duvarlar`, `_havuz`, `_bahce`).
- Zemin: `zemin.gd` trakya kopyası (bahçe çimi, kuru dış ova) + aşınma maskesi (yollar, yürüme çizgileri, ağaç dipleri,
  yapı dipleri, duvar dipleri, rehine avlusu çiğnenmiş toprak, mangal isi). Taş yollar Props flagstone kontursuz + kir
  katmanı; havuz çevresi dört şerit (havuzun içini örtmez).
- Duvarlar `edirne_avlu_duvari` (boy 4,6'ya tekdüze; kenar başına eşit parçalar, uçlar 6'şar cm bindirir, tek sıradakiler
  1,6 cm kalın / 3 mm yüksek: birleşimde aralık çizgisi ve eş düzlem yüz yok); gölgeyi çarpışma kutusu atar (yalnız gölge).
  Kapı `edirne_saray_kapisi` (boy 6,2; duvar uçları gövdenin içinde).
- Havuz: mermer kenar, üretilen dip dokusu, lale ağızlı mermer fıskiye başı + parçacık damlalar (`_jet` kalktı).
- Bahçe: 4 çınar (kuzeydekiler ×0,8, köşk saçaklarından uzak), servi (aralık 2,4–3,2, boy ve dönüş tohumlu), 7 elma,
  10 gül + 5 lale tarhı, şimşir parçaları, çardak + yastıklı sedir + bakır sini (ibrik modelde), taş sekiler, süs havuzu
  (`edirne_fiskiye`, en 3 m, (−8,8, 11,4)), okuma halısı (hali2, 2 cm) ve minder.
- Kareler: `kare/sonda_sonra/` (havuz_kenari, havuz_yakin, cinar_alti, cinar_yakin, simsir, okuma_halisi, gul_tarhlari,
  lale_tarhi, cardak, sus_havuzu, kapi, kapi_ust, duvar_kose, servi_dizisi, genel_*).

## Faz B: TAMAM
Dershane + kütüphane (`_dershane_yeni`, `_kutuphane`).
- Kabuklar: ahşap döşeme (Props wood + MekanDoku ahsap_doseme tahtaları), sıva duvar, ahşap dikmeler, saçak, kiremit çatı
  (Props tiles), hepsi kontursuz; boyalı tavan tek düzlem (üretilen kalem işi dokusu), kütüphanede madalyon düzlemi;
  İznik çini kuşağı ve bordürü (üretilen doku, düzlem); kafesli pencereler (cam + alfa kafes düzlemi, ahşap çerçeve);
  9 + 1 revzen (alfa, ışıyan düzlem). Köşe duvarları bindirmesiz.
- Dershane: halı (buyuk_hali, doygunluk 0,72), minderler ve post (edirne_minder basık), 3 rahle (otag_ici_rahle 0,35;
  açık mushaf modelde), köşe kitaplığı, kandillik, hat levhası (etiket kalktı), değnek iki ahşap çivide.
- Kütüphane: 6 kitaplık birimi, İskendernâme (`shelf_book`, esya_sehzade_defteri) güney dolabının rafında (0,93 m),
  masa (K-G, tabla 0,72), Şehnâme (esya_kitap ×2), açık kitap, divit-hokka, defter (`notebook`, esya_sehzade_defteri),
  usturlap askısı (`astro` Rete/Rule ayrı pivot, levhanın önünde), gök küresi, harita levhası (eski harita dokusu ve
  `_process` güncellemesi yeni kalemde yok), kürsüde mushaf, sedir (derinlik 0,55), kandillik, halı.
- Kareler: `kare/sonda_sonra/` dershane_*, kutuphane_*, usturlap, harita_kursu.

## Faz C: TAMAM
Rehine avlusu + ufuk (`_avlu`, `_ufuk`); yarasa dokunulmadı, yalnız `_bat_shadow` içindeki `wall_x` ve `bat.position`
satırları rehine odaları modelinin ön duvarına (x −19,61; düz yüz z −6,7, y 1,45) alındı (DÜZELTME 19 izni).
- Rehine odaları (sundurma kenarı −18,4; sırtı avlu duvarının ardına gömülü), Vlad'ın taburesi 0,34, yontma kütüğü iki
  takoz üstünde (üstü 0,66, derinlik 0,49), sopa demeti kütüğe yaslı, mangal (ağız 0,56; köz: üretilen ışıyan doku diski),
  nişan hedefi (göbek 1,0, yüzü kuzeye), ok sadağı çite yaslı; talaş kutuları kalktı.
- Ufuk: Üç Şerefeli ve Eski Cami modelleri (uzak katman), Muradiye dokulu uzak siluet, tepeler ortak zemin malzemeli,
  damlar `edirne_edirne_evi` ve serviler MultiMesh.
- Kareler: `kare/sonda_sonra/` vlad_kosesi, vlad_yakin, mangal, nisan, rehine_odalari, rehine_on, avlu_ust, ufuk_*.
- Testler (ara): ZFIGHT32 43 → 0; 17 edirne_policy / edirne_none / edirne_legend PASS (VISAUDIT, WALKTHRU, HELDAUDIT
  satırı yok); GMODEL=0 ile eski kalem PASS.

## Faz D: TAMAM
Tam doğrulama ve rapor (`rapor.md`).
- Tam paket 4 parça: düşen üç test (11 helpwall, STREETCHECK, CITYCHECK) tek başına PASS; parça 0 arka plan süre
  sınırına takıldı, kalan paket ZFIGHT döngüsü ayrı koşuldu (62 sahne, 0). Ayrıntı: rapor §3.
- 17 üç çeşit ×3 önce|sonra: hepsi PASS, sonuçlar aynı; VISAUDIT / WALKTHRU 0; ZFIGHT32 0; YUKLEMEAUDIT KESIN 0
  (ilk kare 2358 | 2374 ms); AYAKAUDIT 10 → 1–4 (şehzadenin yürüyüş animasyonu, zemin farkı 0); esya_havada:
  şehzade defteri tabanda da aynı (karakter satırı).
- Kapı `edirne_saray_kapisi2`ye alındı (eskisinin çatısı karlı); ZFIGHT32 ve 17 ×9 yeniden koşuldu.
- Kareler: `kare/sonra/` (31, son kod), `kare/sonda_sonra/` (39, son kod), `kare/sahip_01..10_*.png`.

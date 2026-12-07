# G32 rapor: Edirne Eski Sarayı gerçek modellerle (Bölüm 17e "Arıza")

Dal `wip/edirne32` (taban `wip/edirne32-taban` 29ddff3b). Kod: `scripts/level/edirne_palace.gd` (yeni kalem `_zemin`,
`_duvarlar`, `_havuz`, `_bahce`, `_dershane_yeni`, `_kutuphane`, `_avlu`, `_ufuk`; eski kalem eski adlarıyla yedek,
`GMODEL=0` ya da model yokken o koşar), `scripts/level/edirne_doku.gd` (yeni: dokulu kontursuz kabuk, düzlem ve üretilen
dokular), `scripts/interlude_edirne.gd` (yalnız üç satır: sarayı kurmadan önce `GModel.on_yukle(EdirnePalace.modeller())`,
yarasa gölgesinin `wall_x` ve `bat.position` satırları). Araçlar `tests/_edirne32/`.
Kareler `docs/_kanit_edirne32/kare/` (tam boy 1600×900):
- `once/` ↔ `sonra/`: 31 canlı kare (`edirne_legend`, aynı anlar, aynı kamera), günlükleri `once.log`, `sonra.log`.
- `sonda_once/` (36) ↔ `sonda_sonra/` (39): göz hizası 1,6 m ve 0,5–3 m yakın sonda kareleri, aynı kamera (`yakin.gd`).
- `studyo/`: her modelin önü/yanı (yön ve ölçek kararları).
- `sahip_01..10_*.png`: sahibe gösterilecek seçme kareler.

## 1. Alan → yapılan → kare

| alan | yapılan | kare (önce → sonra) |
|---|---|---|
| Zemin | `zemin.gd` trakya kopyası (bahçe çimi, kuru dış ova); aşınma maskesi: yollar, yürüme çizgileri, ağaç/yapı/duvar dipleri, rehine avlusunun çiğnenmiş toprağı, mangal isi. Taş yollar flagstone kontursuz + kir katmanı. | `sonda_*/sonda_genel_kuzey`, `sonda_genel_bati` |
| Avlu duvarları | `edirne_avlu_duvari` (boy 4,6'ya tekdüze, parça ≈ 6,8 m), kenar başına eşit parça; uçlar 6 cm bindirir, tek sıradakiler 1,6 cm kalın / 3 mm yüksek (birleşimde aralık çizgisi ve eş düzlem yok). Gölgeyi yalnız-gölge çarpışma kutusu atar. | `sonda_duvar_kose`, `once|sonra/…_02_splash` |
| Kapı | `edirne_saray_kapisi2` (yaz için üretilmiş, karsız; sivri kemer, iki kubbeli kule) boy 6,2 (en ≈ 7,75), duvar uçları kulelerin içinde; çarpışma kapı + iki yan ayak. Faz D'de değişti: ilk seçilen `edirne_saray_kapisi`nin çatısı karlıydı (eski hali 9b896576'daki `sonda_sonra/sonda_kapi.png`). | `sonda_kapi`, `sonda_kapi_ust` |
| Havuz | mermer kenar kontursuz, üretilen `havuz_dibi` dokulu dip, mermer fıskiye başı (6 yaprak) + parçacık damlalar (eski `_jet` kutuları yok); dört şerit havuz çevresi. | `sonda_havuz_kenari`, `sonda_havuz_yakin`, `…_03_mehmed_walk` |
| Bahçe | 4 çınar (kuzeydekiler ×0,8, köşk saçaklarından uzak), servi dizileri (aralık 2,4–3,2, tohumlu boy/dönüş), 7 elma ağacı (nar yerine), 10 gül + 5 lale tarhı, şimşir parçaları, asma çardağı + yastıklı sedir + bakır sini, iki taş seki, süs havuzu (`edirne_fiskiye`, (−8,8, 11,4)), okuma halısı (hali2, 2 cm) + minder. | `sonda_cinar_alti`, `sonda_cinar_yakin`, `sonda_simsir`, `sonda_gul_tarhlari`, `sonda_lale_tarhi`, `sonda_cardak`, `sonda_sus_havuzu`, `sonda_okuma_halisi`, `sonda_servi_dizisi` |
| Dershane | dokulu kontursuz kabuk (ahşap döşeme tahtaları, sıva, dikme, saçak, kiremit), boyalı tavan tek düzlem (117 yıldız kutusu yerine), İznik çini kuşağı + bordür düzlemi, kafesli pencereler (cam + alfa kafes), halı (buyuk_hali, doygunluk 0,72, 2 cm), minderler/post (basık minder), 3 rahle (mushaf modelde), köşe kitaplığı, kandillik, hat levhası (etiket kalktı), değnek iki ahşap çivide. | `sonda_dershane_dis`, `_ic`, `_pencere`, `_rahle`, `_tavan`; `…_05_walk_ders`, `_06_seated`, `_07_rod_reach`, `_08_write`, `_09_swing`, `_10_*` |
| Kütüphane | aynı kabuk dili + madalyonlu tavan, 9 + 1 revzen, kafesli doğu penceresi; 6 kitaplık, İskendernâme (`shelf_book`) güney dolabının rafında, yazı masası K-G, Şehnâme ×2, açık kitap, divit-hokka, defter (`notebook`), usturlap askısı + `astro` (Rete/Rule ayrı pivot, levhanın önünde), gök küresi, harita levhası, kürsüde mushaf, sedir, kandillik, halı. | `sonda_kutuphane_dis`, `_masasi`, `_masa_yakin`, `_raf`, `_pencere`, `_tavan`, `sonda_usturlap`, `sonda_harita_kursu`; `…_11_shelf` … `_17_cube_solved` |
| Rehine avlusu | `edirne_rehine_odalari` (sundurma kenarı x −18,4; sırtı avlu duvarının ardına gömülü), Vlad'ın taburesi 0,34, yontma kütüğü iki takozda (üstü 0,66), sopa demeti kütüğe yaslı, mangal (ağız 0,56; üretilen köz diski), nişan hedefi (göbek 1,0), ok sadağı çite yaslı; talaş kutuları kalktı. Yarasa gölgesi odaların ön duvarına alındı. | `sonda_rehine_odalari`, `_rehine_on`, `_vlad_kosesi`, `_vlad_yakin`, `_mangal`, `_nisan`, `_avlu_ust`; `…_20_archery`, `_21_vlad_whittle`, `_28_bat`, `_29_radu_hide` |
| Ufuk | Üç Şerefeli inşaatı ve Eski Cami modelleri (uzak katman), Muradiye dokulu uzak siluet (model yok), ortak zemin malzemeli tepeler, `edirne_edirne_evi` damları ve serviler MultiMesh. | `sonda_ufuk_cami`, `_ufuk_eski_cami`, `_ufuk_muradiye` |

Sahne noktaları, replikler, akış ve denge değişmedi: bütün sabit noktalar (`TOLGA_DERS`, `READ_SPOT`, `GATE`, `SHELF_STAND`,
`BUTT`, `PATH_*` …) ve çarpışma sınırları aynı; üç autotest çeşidi tabanla aynı sonuçları veriyor (§3).

## 2. Modeller

**Kullanıldı (30 edirne kümesi modeli + mekan2'den edirne_saray_kapisi2 + 5 otag_ici + eşya):** edirne_asma_cardagi, avlu_duvari, bakir_sini, cinar, divit_hokka,
edirne_evi, elma_agaci, eski_cami, fiskiye, gok_kuresi, gul_tarhi, harita_levhasi, hat_levhasi, kandillik, kitaplik,
kursu_mushaf, kutuk_tabure, lale_tarhi, minder, ok_sadagi, rehine_odalari, saray_kapisi2, sedir_yastikli, servi,
simsir_bordur, sopa_demeti, tas_seki, uc_serefeli_insaat, usturlap_askisi, yazi_masasi, yontma_kutugu; otag_ici_rahle,
otag_ici_buyuk_hali, otag_ici_hali2, otag_ici_sedir, otag_ici_mangal; esya_nisan_hedefi; eşya modelleri esya_kitap,
esya_sehzade_defteri, esya_acik_kitap_kirmizi. Ölçü tablosu `durum.md` Faz 0'da.

**Kullanılmadı ve neden:**
| model | neden |
|---|---|
| edirne_karli_agac, edirne_karli_avlu_duvari, edirne_kis_cadiri, edirne_top_kizak_kar | kış/kar sahnesine ait; 17e yaz sonu |
| edirne_dokum_cukuru, dokum_ocagi, kil_kalip, komur_yigini, korukler, ors_tezgahi, pota, tunc_kulce, vinc, okuz_boyunduruk | Urban'ın top dökümhanesi takımı; sarayda yeri yok |
| edirne_saray_kapisi | çatısı karlı (kış modeli); yaz sahnesinde kar gibi görünüyordu. Yerine katalogda "summer, NO snow" diye üretilmiş `edirne_saray_kapisi2` (stüdyo: `studyo/studyo_edirne_saray_kapisi2_*`) |
| (nar ağacı) | modeli yok; elma ağacı kondu, `model_iste.md` |

## 3. Testler

| test | sonuç |
|---|---|
| Parse | PASS (paket; SCRIPT ERROR / Parse Error satırı yok) |
| 17 `edirne_policy` ×3, `edirne_none` ×3, `edirne_legend` ×3 (`MAXFPS=20 GDERI=1 --bag=phone,book,selfie,cube`) | kapı değişikliğinden önce ve sonra ikişer tur: 18/18 PASS; sonuçlar tabanla aynı (policy: vlad=policy who=greek answer=flat caesar=salad future=told; none: vlad=none who=time answer=dunno caesar=veni future=silent; legend: vlad=legend who=hizir answer=flat caesar=brutus future=book; hepsi side=B) |
| VISAUDIT / WALKTHRU (17) | 0 / 0 (dokuz koşuda ve paketin 17 koşularında satır yok) |
| ZFIGHT32 (`tests/_edirne32/zfight.gd`, EdirnePalace.new() eş düzlem) | önce 43 → sonra 0 (kapı değişikliğinden sonra yeniden: 0) |
| Paket ZFIGHT (`zfight_check.gd`, 62 bölüm sahnesi) | 0 |
| GDERIAUDIT esya_havada | 17'de tek aday `sehzade2/esya_sehzade_defteri` (0,16–0,17): **tabanda da 9/9 koşuda aynı** (0,165–0,172). Bu, şehzadenin koltuk altında taşıdığı defterin el/kol denetimidir (`_closed_book`, karakter/eşya satırı; dokunulmaz); saray değişikliğinden değil. Paketteki öbür adaylar başka sahnelerden (shakespeare, novo_madenci). |
| AYAKAUDIT (17, dokuz koşu) | önce 10 satır (5 koşuda; bahçe yolunda yürüyen iki kişi, +0,12..+0,20) → sonra 1. tur 1 satır, 2. tur (yeni kapıyla) 4 satır; hepsi aynı yer: şehzadenin kütüphane döşemesindeki yürüyüşü (yerel ≈ (17,5, 0,4, 0,9), +0,12..+0,15). Sıfırlanamadı. Satırlarda `zemin-0.00`: döşeme yüksekliği doğru, fark yürüme animasyonunun ayak kaldırması (karakter/IK tarafı, dokunulmaz). |
| YUKLEMEAUDIT (17 açılışı, dokuz koşu) | önce: 9 ADAY, 0 KESIN, ilk kare ort. 2358 ms (2114–2497); sonra: 9 ADAY, 0 KESIN, ilk kare ort. 2374 ms (2086–2668); yeni kapıyla 2. tur: 0 KESIN, ort. 2376 ms. Bölüm açılışı sarayla değişmedi (saray bölüm ortasında kurulur, bkz. §4). Faz 0'daki 5001 ms KESIN o sırada eşzamanlı çekim koşarken alınmıştı; tek başına ölçümde yok. |
| Tam paket `SHARDS=4 SHARD=0..3 GDERI=1 MAXFPS=20` | parça 1: `11 helpwall` FAIL → tek başına ×3 PASS. Parça 2: STREETCHECK FAIL (kare süresi %17) → tek başına PASS. Parça 3: CITYCHECK FAIL (1511 µs > 1500) → tek başına PASS (766 µs). Üçü de dört parça aynı anda koşarken çıkan yük/zamanlama düşüşleri; Edirne'ye dokunmayan testler. Parça 0: iki kez 2 saatlik arka plan sınırına takıldı (bir kez de konteyner yeniden başladı); sınıra kadar bütün koşular ve MENURETURN PASS, kalan tek bölüm olan paket ZFIGHT döngüsü aynı komutla ayrı koşuldu: 0. Toplam 572 AUTOTEST PASS satırı; 17'nin bütün çeşitleri (boş, chain, fall, ship_ok, ship_bad, edirne_*, osm) PASS. |
| Pakette başka bölüm satırları (bilgi) | ch7 keçi VISAUDIT icice (1), YUKLEMEAUDIT_KESIN ch2/3/6/10g (yük altında); Edirne dışı, parçayı düşürmedi. |

## 4. Yükleme ve çizim (önce | sonra)

| ölçü | önce (taban) | sonra |
|---|---|---|
| saray kurulumu (`yakin.gd`, başsız, önden yükleme yok) | 289 ms | 2904 ms (son ölçüm; 2730–3141 arası koşular) |
| oyunda kurulum | — | modeller ara bölümün başında `GModel.on_yukle` ile önden yüklenir (başsızda yükleme yapılmaz, ölçüm bu yüzden üst sınır); saray asansör geçişinde (`_enter_palace`) kurulur. Bu an YUKLEMEAUDIT kapsamında değil ve oyunda ayrıca ölçülmedi: geçişte takılma olabilir. Ara `LoadingScreen.nabiz` çağrıları yalnız açık bir yükleme penceresi varsa işler |
| 17 açılışı ilk kare (YUKLEMEAUDIT, ×9 ort.) | 2358 ms | 2374 ms |
| genel_kuzey karesi çizim / üçgen | 418 / 826 bin | 516 / 1,67 M |
| genel_bati karesi çizim / üçgen | 329 / 753 bin | 360 / 1,20 M |

Üçgen artışı çınar (≈ 12 m taç) ve uzak cami modellerinden; uzak katman (lod > 0) dış hatsız ve gölgesiz, damlar ve
serviler MultiMesh.

## 5. Hâlâ kötü olanlar

- Çınar taçları yuvarlak yaprak öbeklerinden; yakında (`sonda_cinar_yakin`, `sonda_genel_kuzey`) öbekler iri ve sert.
  Model böyle; ölçek indirmek görsel indirim olurdu.
- Kapının (`edirne_saray_kapisi2`) kemer üstünde modelin kendi iki beyaz kabartma parçası var; biçimsiz duruyor (`sonda_kapi`).
  Kapı kuleli ve mazgallı: Osmanlı'dan çok masal kalesine yakın; ama karsız ve tek dilde.
- Köşk kabukları (dershane, kütüphane) dokulu prosedürel: kontursuz ve tek dilde, ama model değil (`model_iste.md`).
- Muradiye uzak silueti dokulu prosedürel (modeli yok).
- Usturlap halkası (`astro`, Rete/Rule) modelin levhasıyla iki katman gibi duruyor; yakından ayrık görünüyor.
- Kütüphane halısının kenarında ince koyu çizgiler (halı modelinin saçak/dış hat kalıntısı; `sonda_kutuphane_masasi`).
- Rehine odaları modelinde ince açık çizgiler (doku dikişi).
- Radu'nun kapı noktası kuzey kapıdan ≈ 1,2 m uzakta duruyor (sahne noktası değişmesin diye bırakıldı).
- Nar ağaçları yerine elma ağacı; çardaktaki sininin ibrik/tasları modelin kendi parçaları.
- Saray kurulumu 0,29 s → 2,8 s (başsız ölçüm, önden yüklemesiz); oyunda asansör geçişinde kurulur ve bu an ölçülmedi.
- Üçgen sayısı yaklaşık iki katı (§4).
- Süreç: bir kez görev yasağına aykırı bir `while … sleep` izleyicisi başlatıldı ve hemen durduruldu (hiçbir şey
  değiştirmedi). Paket parça 0, arka plan süre sınırı yüzünden tek parça halinde bitirilemedi; kalan ZFIGHT bölümü ayrı
  koşuldu (§3).
- Yerel ve kaydedilmeyen: içe aktarma için `docs/.gdignore`; içe aktarmanın ürettiği `.import`/`.uid`/doku dosyaları.

## 6. Model iste

`model_iste.md`: nar ağacı, tomar sandığı, kitap sehpası, kamış kalem + rıhdan, dershane ve kütüphane köşk kabukları,
Muradiye, post.

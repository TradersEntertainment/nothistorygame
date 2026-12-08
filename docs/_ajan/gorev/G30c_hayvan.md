**BU GÖREV ONAYLIDIR. Onay ya da soru beklemeden HEMEN başla, sonuna kadar kendi başına çalış, bitince rapor ver. Kimseye soru sorma; takılırsan bulduğunu rapora yaz ve en iyi kararla devam et. Dal oluşturmak, her adımda kaydetmek ve yalnız kendi dalına (`wip/hayvan30c`) göndermek önceden onaylıdır.**

# G30c (Opus): hayvanlar üçüncü tur (G30b denetiminde çıkan kusurlar)

Depo `TradersEntertainment/nothistorygame`. Taban: `wip/hayvan30c-taban` (= G30b'nin teslimi `wip/hayvan30b` 233ea50f + bu yazı). Dal: `wip/hayvan30c`. G30b'nin raporu, durumu ve kareleri tabanda: `docs/_kanit_hayvan30b/` (rapor.md §5 "Hâlâ kötü", kare/). Önce onları oku.

## Neden
G30b ayaktaki öküzü (doku, kontur, zemin teması) ve Şahi topunu çok iyileştirdi; ama ikinci göz denetimi (36 madde) birleştirmeyi durdurdu: önceye göre GERİLEME ve aynı karede iki üslup var. Bu tur yalnız bu kusurlar; yeni özellik yok.

## Yapılacaklar (her biri önce/sonra tam boy kareyle, aynı açılar: `docs/_kanit_hayvan30c/kare/`)
1. **Yatan deve (GERİLEME, AĞIR):** `sonra_yat_deve_34`'te tek ön bacağı üstünde ayakta, öbür bacaklar havada katlı. G30'daki (önce) çöküş doğru oturuyordu: o yolu geri getir ya da düzelt; karın ve katlı dört bacak yerde. Yandan deve ağı buruşuk (sivri köşegen, patlamış yük, kara üçgen delikler): kökü (ağırlık, pişirme, yük parçası) bul, düzelt; düzelmiyorsa yatan deve yerine G30'un çöküş ağı.
2. **Yatan öküz (AĞIR):** ön bacaklar kıvrık, arka bacaklar dik, sağrı havada, karın yere değmiyor, kuyruk direk gibi dik. Gerçek yatış: karın ve göğüs yerde, dört bacak katlı (arka bacaklar yana kıvrık), kuyruk sarkık, baş dik ya da yerde. Göğüs altındaki kırık köşeli çokgenler ve sivri deri kanadı (ağırlık) giderilir. Yatan öküz ayaktakiyle aynı ölçekte.
3. **Zincirler:** öküzler arası ve takımlar arası zincir halkalı, ağırlıkla SARKAN (zincir eğrisi), boyunduruğun ortasındaki halkadan; arkadaki öküzün burnunun ya da yüzünün üstünden geçmez; dümdüz çubuk değil. Kalınlık uzaktan okunur (en az 1,5 cm halka teli). Kızak zinciri öküzün bacak arasından değil boyunduruktan.
4. **Kağnı oku boyunduruğa ulaşır** (sağrıda bitmez, yerde ayakta durmaz; kuyruğa zincirle bağlı görünmez).
5. **Boyunduruk kolları:** kol boynun iki yanından iner, alt çıta boynun ALTINDAN dolanır (gerdanın içinden geçmez), yüzü resim çerçevesi gibi çevrelemez, yanak hizasında "L" kanca olarak asılı kalmaz; kol çerçevesi boyundan çok geniş değil. Renk: doygun düz turuncu değil, yıpranmış koyu ahşap (kağnı ahşabıyla aynı aile).
6. **Renk:** açık donlu öküz (`c8a878`) ve koyun sırtı beyaza PATLAMAZ (güneşte de bej kalır: dokunun açıklığı sınırlanır); beyaz öküzdeki mor-yeşil renk gürültüsü kalkar; `8a5a36` somon-pembe değil kahve, `4a3a2a` gri değil koyu kahve; pembe "derisi yüzülmüş" ton kalmaz. Ölçüm: güneşte en parlak %5 piksel L ≤ 88, doygunluk farkı.
7. **İki üslup (AĞIR):** aynı karede eski çizgi film hayvan KALMAZ:
   - 28o arka plandaki takımlar (krem çizgi film öküz) ve sağdaki düz renkli low-poly öküzler eski boyunduruklarıyla;
   - 2. bölüm kızağın arkasındaki at sırası (Dressing'in hazır atı) → G30'un at modeli;
   - 2. bölüm kızak kütükleri dokusuz düz → dokulu (G30b izin vermediği için kalmıştı: bu turda `dressing.gd` at satırları ve `slipway.gd` izinli);
   - 28o arka plandaki "kutu hayvan" (beyaz kutu gövde, dört çubuk bacak, ~45 m; G30b kaynağını bulamadı): bul (MultiMesh, pişmiş kalabalık, `CanliKit` uzak katmanı, gölgelendirici) ve modelle değiştir.
8. **Top ve kağnı:** topun kuyruk ucu ilk kağnının korkuluğuna girmez; işçi topun içinde durmaz.
9. **Stüdyo ve oyun tutarlı:** stüdyodaki pürüzsüz sarı plastik öküz ile bölümdeki tüylü doku aynı malzeme yolundan; boynuz uçları beyaza patlamaz.
10. **Bölüm 24:** hayvanlı karesi yoksa kanıt karesi (hayvanın göründüğü an).

## Testler
- Parse PASS (`godot --headless --path . res://tests/parse_check.tscn`).
- G30b'nin testleri aynen: sözleşme altılısı birebir; hayvanlı bölümler ×2 ve HAYVAN=0; ZFIGHT 0; VISAUDIT 0.
- Tam paket: `SHARDS=4 SHARD=0..3 GDERI=1 MAXFPS=20 GODOT=<godot> bash tests/run_tests.sh` (dört parça); parça çıkış kodu ve FAIL satırları.
- Paket sürerken çalışma ağacında düzenleme YOK.

## Kurallar
- GÖRSEL İNDİRİM YASAK; KUTU YASAĞI; havada duran hiçbir şey olmaz; tek görsel dil.
- **Düzenlenebilir:** G30b'nin düzenlediği hayvan dosyaları, `scripts/level/dressing.gd` (yalnız at ve hayvan satırları), `scripts/level/slipway.gd`, 28o arka plan takım/hayvan kurulumu, `tests/_hayvan30c/`, kanıt dosyaları.
- **Dokunulmaz:** `scripts/level/edirne_*.gd`, `scripts/interlude_edirne.gd`, `scripts/npc/g_deri*.gd`, `scripts/npc/person.gd`, `scripts/player/*`, `scripts/ui/*`, `assets/models/g/katalog.json` (yalnız okunur).
- Yasaklar: oturum/zamanlayıcı/bildirim/ajan araçları; Tripo ya da model üretim isteği (model gerekirse `docs/_kanit_hayvan30c/model_iste.md`); ses üretimi; PR; `main`'e ya da başka dala gönderim; `pkill`/`killall`; `.git/`/`.gitignore` yazma, `git config`, `git clean`; `sudo` (apt-get dışında); `rm/mv/cp -r` hedefinde kabuk değişkeni; `bash -c`; `until`/`while`-`sleep` döngüleri; izin istemi doğuran komutlar; denetim susturma, ölçüt gevşetme. Godot üretimi içe aktarma dosyalarını kaydetme.

## Fazlar (`docs/_kanit_hayvan30c/durum.md`, `## Faz X: TAMAM`, her fazda kaydet ve gönder)
- **0:** önce kareleri (G30b sonra kareleriyle aynı açılar) + kusur → kök tablosu.
- **A:** yatışlar (1, 2) + zincir ve ok (3, 4) + boyunduruk kolu (5).
- **B:** renk (6) + iki üslup (7) + top (8) + stüdyo (9) + 24 (10).
- **C:** testler + rapor (`rapor.md`: madde → yapılan → kare; hâlâ kötü; model iste). Bitince durum.md İLK satırı `# G30c durum: BİTTİ`.

## DÜZELTMELER (danışman incelemesi; BAĞLAYICIDIR, üsttekiyle çelişirse bu geçerli)
**İzinli dosyalar (tam liste):** `scripts/npc/hayvan_model.gd`, `scripts/npc/hayvan_pisir.gd`, `scripts/npc/ox.gd`, `assets/shaders/hayvan_boya.gdshader`, `assets/shaders/ist_hayvan.gdshader`, `scripts/chapter28o.gd`, `scripts/level/thrace_road.gd` (`d` ve `x` değerleri DEĞİŞMEZ; yalnız topun z'si/boyu ve ok ucu), `scripts/level/slipway.gd`, `scripts/level/dressing.gd` (at ve hayvan satırları: 185-186, 697, 816-821, 1025), `scripts/level/kit.gd` (yalnız `Kit.horse`), `scripts/world/ist/{canli_kit,ayrinti,ayrinti_b,hayat,ordugah_oba}.gd` (ordugah_oba yalnız deve çöküşü çağrısı), `scripts/level/siege_field.gd` (YALNIZ 1255-1271 `_gunners_camp` öküzü: çarpışma ekleme; düğüm sırası ve `rng` çağrı sayısı aynı), `scripts/level/stage.gd` (YALNIZ zincire isteğe bağlı yeni parametre; varsayılan çıktı bit bit aynı: `edirne_yard.gd` de kullanıyor), `tests/_hayvan30c/`, `tests/_hayvan30b/` araçları (genişletme). `chapter35o.gd`, `chapter24.gd`, `edirne_*` DOKUNULMAZ.
1. Taban dalı `wip/hayvan30c-taban` (gönderildi); bu yazı orada `docs/_ajan/gorev/G30c_hayvan.md`.
2. **Yatan öküz:** tür tablosu `hayvan_model.gd:1766` (`YAT`), poz `_yat_poz` (:1774; kuyruk :1804-1809, gövde inişi :1811); oyunda `ox.gd` `lie`. Ölçüt (`olcu.gd` `yatis` genişlet): karın köşelerinin en alçağı zeminin 0…+3 cm üstü, dört toynak zeminden ≤ 5 cm, sağrı yüksekliği ≤ cidagonun %60'ı, kuyruk ucu yerden ≤ 10 cm, zemin altı köşe 0, kırık/ters üçgen 0. 35o gece konağında yatan KOŞUMLU öküz karesi (`chapter35o` `o.lie(true)`; boyunduruk ve zincir havada ya da öküzün içinde kalmaz) kabul ölçütüdür.
3. **Yatan deve:** pişmiş ağ çöküşü `hayvan_pisir.gd:173-200` (`COKER`, `COK_BACAK`, `_cok`; karın altını %14'e ezme buruşukluğun büyük olası kökü). G30'un eski yolu (en alçak köşe −73,9 cm) GERİ GETİRİLMEZ; ezmeyi düzelt. Ölçüt madde 2'dekiyle aynı + yozlaşmış/ters üçgen 0. Oyunda `ordugah_oba.gd:755`.
4. **Zincir:** halka ağı `stage.gd:885-904`. Ölçüt: halka boyu ≤ 8 cm, tel ≥ 1,2 cm (uzaktan okunur); her açıklıkta sarkma ≥ açıklığın %8'i; zincirin hiçbir noktası öküz kutusunun içinde değil (`olcu.gd` `zincir`). Çağrılar: 35o `thrace_road.gd:658, 749-764`; 28o `chapter28o.gd:1095-1096`. Bölüm 2'deki bağ İP (`Stage.rope`) kalır, yalnız sarkık ve gövdeden geçmez. Kızak zinciri: boyunduruk halkasından kızak halkasına; öküzlerin gövdesinin/bacaklarının içinden geçmez.
5. **Kağnı oku:** yalnız en arkadaki çiftin boyunduruğuna kadar uzanır (ek ok parçası dokulu ahşap, `thrace_road.gd:689` `ok_ucu`). Ordugâhtaki ucu yerde ok (`dressing.gd:430-436`) bilerek öyle: kapsam dışı.
6. **Boyunduruk:** `hayvan_model.gd:316, 347, 380, 403, 443, 464, 469`. Ölçüt: kayışın gerdana girmesi ≤ 1 cm dururken, ≤ 3 cm yürürken; kol çerçevesi genişliği ≤ boyun kesiti × 1,3; alt çıta boynun altından. Renk `GModel.kur` çıktısında malzeme çarpanıyla: kağnı ahşabının ortalama rengine ΔE ≤ 15.
7. **Don rengi:** `hayvan_model.gd:1504-1528`, `hayvan_boya.gdshader`; çağrı renkleri `thrace_road.gd:540` (`c8a878`), `chapter28o.gd:1060` ve `slipway.gd:2528` (`b89868`). Ölçüt (CIELAB, `olcu.gd` `doku_maske` ile hayvan pikselleri, güneşli bölüm karesi): en parlak %5 piksel L* ≤ 88; kahve donlar ton 20–35°, HSV S ≥ 0,25; mor-yeşil gürültü: a*/b* yerel sapması (5×5) G30'un ayakta öküz değerinin 1,2 katını geçmez. G30b'nin S ≤ 0,55 kuralı sürer.
8. **28o krem takımlar** (`chapter28o.gd:1105-1151`, 28 çift, pişmiş köşe renkli ağ `canli_kit.gd:779-798`): dokulu pişmiş ağ ve gerçek don tonları (derili model DEĞİL). Başarım tavanı G30b tablosuna göre çizim +%20, üçgen +%10.
9. **Kutu öküz:** en güçlü aday `siege_field.gd:1255-1271` (`_gunners_camp`, tek ağa pişmiş, x −20/24/48, z ≈ 138-140); 28o'ya `sur_set_sahne.gd:285` üzerinden giriyor. Doğrula, pişmiş model öküzle değiştir (çarpışma yok, rng sayısı aynı). Etkilenen bölümler: 16, 24, 26, 26o, 29, 32o, 34o, 36b koşulur.
10. **At:** `slipway.gd:931` → `dressing.gd:816-821, 185-186` → `kit.gd:193` (`Kit.horse`). G30 at modeli PİŞMİŞ (derili değil); kazık ve çarpışma kutusu (`dressing.gd:820-821`) aynı. `Dressing.horse` ortak (`camp.gd:263`, `chapter17o.gd:284,294`, ordugâhlar): 17o ve camp'li bölümler test listesine.
11. **Kızak kütükleri:** `slipway.gd:2735-2746` (`_sled_model`, `C_LOG`) ve `chapter28o.gd:1088-1092`: dokulu ahşap (oyunun mevcut ahşap/kütük modeli ya da dokusu; adını raporda yaz).
12. **Madde 10 (bölüm 24) değişti:** "24'te kutu öküz ve eski hayvan kalmadı" karesi.
13. **Madde 9 (stüdyo):** stüdyo oyunla aynı işlevi kullanıyor (`studyo30b.gd:207`); fark büyük olasılıkla ışık ya da kıl deseni uzaklık sönümü. Ölçüt: aynı uzaklıkta stüdyo ve bölüm karesinde doku sapması farkı ≤ %20.
14. **Tek üslup ölçütü:** 28o, 2, 35o, 24 oyuncu karelerinde prosedürel/kutu hayvan 0 (kare aracının düğüm ve piksel dökümüyle). "Önce" kareleri `HAYVAN_TUM` OLMADAN (G30b karıştırmıştı).
15. **Testler:** `tests/_hayvan30b/testler.sh tam` sarmalayıcısını kullan; ilk içe aktarma tek süreç (dört parça aynı anda içe aktarınca bellek bitti); ZFIGHT taramasına süre sınırı. HAYVAN=0 koşusunda kabul edilen VISAUDIT tabanı: G30b raporundaki 16 satır prosedürel at + bölüm 7 tavuk kararsızlığı (yeni satır 0). `.uid` ve `.import` kaydetme.

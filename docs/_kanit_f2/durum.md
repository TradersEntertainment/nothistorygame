# F2 durum: SÜRÜYOR (ikinci hesap · 23 Aralık 20:25 UTC)
Ekip: Bizans sarayı (wip/f2-bizans44). Saatler UTC, 23 Aralık. Dalda `DEVAM.md` görünmeden yeni iş başlamaz; başlayınca önce `git pull`.

## 23 Aralık 20:25 UTC · kapalı taht salonu oyunda (ARA HÂL)
Salonun bütün ağları pişti (`salon_*.res`, 11 dosya), `byz_city.gd` + `bizans_ic_kit.gd` onu kuruyor, bölüm 23'te açıldı; betik hatası yok. Kareler: `kare/tur4/ara_hal_1.jpg` (sahibinin karesiyle yan yana), `ara_hal_2_donus.jpg` (360°). Sahibine ara hâl olarak gönderildi.
İlk karelerde görülüp düzeltilenler: cephenin arka yüzü iç duvarla aynı düzlemdeydi (yamalı sıva, tavan altında üçgenler); kemer karnında harç taşların önüne geçiyordu; apsis sütuncesi, duvar ayağı ve kapı çerçevesi yanında gök sızıyordu; dış saçakların altı boştu; yarım kubbenin yıldızları ve haçı kararıyordu.
Kalan: güneş lekesi kafessiz ve sert dikdörtgen · sokak yüzü karesi (`s_sokak`) bölümde karşı evin içine düşüyor, kamera değişecek · salon içinden 3,0–3,6 M üçgen çiziliyor (duvarın ardındaki şehir), ölçüt 1,2 M · 10h gecesi, bölüm kümesi, kapıdan giriş çıkış, iki kör eleştirmen.
**Aşağıdaki devir bölümünde "YARIM / oyunda hayır" yazan salon satırı artık geçersizdir.**

## 24 Aralık · kapalı taht salonu, 3. ve 4. kör tur (ARA HÂL, eşik 8)

Her tur iki yeni eleştirmen, 6 kare + 5 çapa karışık. İki turda da çapa sırası doğru (c1–c3 > c4 > c5), kayma ≤ 0,5: sayılır. B = bütün, Y = yakın iş.

| kare | 3. tur E | 3. tur F | 4. tur G | 4. tur H |
|---|---|---|---|---|
| sahip (sahibinin bakışı) | 7,5 / 7,5 | 7,5 / 7 | **8** / 7,5 | **8** / 7 |
| s_kapidan (kapıdan tahta) | 7,5 / 6 | 7 / 6 | 7,5 / 7 | 7,5 / 7 |
| s_tahttan (tahttan kapıya) | 7,5 / 7 | 7 / 6,5 | **8** / 7,5 | 7,5 / 7 |
| s_yan (yan sahın) | 7 / 7 | 7,5 / 7 | 7,5 / 7 | 7 / 6,5 |
| s_gece (10h gece) | 7,5 / 7 | 7,5 / 7 | **8** / 7,5 | **8** / 7 |
| s_sokak9 (sokak yüzü) | 6 / 6 | 6 / 5,5 | 6,5 / 6 | 6,5 / 6 |

4. turdan sonra düzeltilen (5. tur bekler): bembeyaz kemer taşı, levha arası kara çizgi, çıplak gri levha, halının kesik kenarlı koyu lekesi ve dalgalı kenarı, kapı içinin bembeyaz patlaması, yan sahınların orta kadar aydınlık oluşu, kişinin yere düşen gölgesinin gündüz hiç olmaması, cephenin üst duvarındaki fazla zıtlık, kapı önü döşemesi.
**"Mızrak havada, el boş" bulgusu oyunun değil çekim aracınındı:** araç kamerayı koyduktan 3 kare sonra çekiyordu; aynı açı 3, 12 ve 45 kare sonra yeniden çekildi, el mızrakta. `bizans_kare.gd` artık 45 kare bekler (`--otur=`).

Denetim (0a3d39c1): 23, 23=osm, 10h, 10h=save, 10h=open, 6=byz, 6=byzfail, 6=byzclimb, 7=byzcell, 7=byzniko, 12b, 13=city, 24, 25, 44b, 43o PASS (16/16). 43o'da tek uyarı YUKLEMEAUDIT_KESIN (yanında çekim koşuyordu; tek başına yeniden bakılacak).

**S1'E İSTEK (salonun kareye giren komşusu; `world/ist/` dışı, F2 dokunmadı):** sarayın karşısındaki pembe cumbalı ev (kapı önünde x ≈ −8…0, z ≈ −17) kapıdan bakınca düz pembe duvar okunuyor · kırmızı tenteli tezgâh düz şerit · kapının solundaki tuğla ev köşesi iri ve bulanık · sokağın döşemesi kabartmasız.
**B44'E İSTEK (kişi modelleri):** `biz_muhafiz`'ın ensesinde, miğferin altında kara top; mavi cübbeli saray görevlisinin omzunda beyaz akıntı; yeşil kaftanlı elçinin üst kolu balon gibi.

## DEVİR: bu işi hiç görmemiş biri buradan sürdürür
**Okuma sırası:** `KARAR_12_SARAY.md` ve `GOZ_F2_3.md` (kapalı taht salonu: İLK İŞ, önceki avlu kararlarını bu noktada geçersiz kılar) · `ANA_KARAR.md` · `docs/_ajan/gorev/F2_bizans_ic.md` · `docs/_ajan/gorev/F_ORTAK.md` · `girdi/KARAR_10.md` (puanlama).

### Nerede kaldık
| Parça | Hâl | Oyunda |
|---|---|---|
| Huzur avlusu (cephe, revak, taht, sancak, halı, masa) | üç tur kör eleştiri gördü, 8'e ulaşmadı; KARAR 12 ile salona dönüşecek | evet (`avlu_*`, `huzur_*`) |
| **Kapalı taht salonu** | **YARIM.** Betik yazıldı (`docs/_ajan/blender/bizans/salon.py`). Yalnız `ic` ve `golge` adımları koştu; `sus`, `esya`, `hali`, `dis` hiç koşmadı, büyük olasılıkla hata verecek yeri var. Hiçbir karesi çekilmedi, kimse bakmadı. | **hayır**, kod kancası yok |
| Yürüyenler (YAYA-1) | bitti, ölçüldü; alanlar salona göre genişleyecek | evet |
| 10a arşivi | modeller oyunda; iki kare ölçüldü, kör eleştiri yok | evet (`arsiv_*`) |
| Kançılarya, zindan, konsey masası, heyet bayrağı | YARIM; kör eleştiri yok, `v5` kareleri çekildi ama bakılmadı | evet (`kanc_*`, `zindan_*`, `konsey_*`, `heyet_bayrak`); GOZ_F2_3'e göre salon bitene kadar bekler |

Model `.res` silinirse kit eski hâli kurar (`BizansIc.var_mi`); beğenilmeyen parça böyle kapatılır.

### Sıradaki üç adım
1. **Salonun kaba hacmini oyuna koy ve 360° dönüşü gönder** (sahibi kapalı olduğunu erken görsün). `salon.py` kalan adımları koştur, `.res`'e çevir; kitte `salon()` yaz (görünmez `Props.solid` duvar, sütun, kapı kanadı, çatı gövdeleri + ağlar + kişiler için OmniLight); `byz_city.gd _build_palace` içinde `BizansIc.var_mi("salon_ic")` ise salon, yoksa bugünkü avlu. `_RESERVED`, `HUZUR_AVLU`, `zemin_kes(…AVLU)` salon ayak izine (hub x −34…−12,5 · z −23…−5) göre genişler.
2. **Süsleme ve oyun bağları:** 10h'de D10H_L_04 kapının önünde; `chapter23.gd` ~100 `BizansIc.hali` salon varsa çağrılmaz; `UI_OBJ6B_EMPEROR` metni (KARAR 12'nin açıkça istediği tek satır); uzak görünüş (`far_hub`, `sehir.gd` 2455 ve 2506); `tests/_cevre/bizans_kare.gd`'ye KARAR 12'nin kareleri.
3. **Tam denetim** (aşağıdaki küme + 43o ×2 + kapıdan içeri/dışarı yürüyüş) ve iki yeni kör eleştirmen (KARAR 10). Sonra 10h gecesi, kançılarya, zindan, konsey, 10a, `rapor.md`.

### Salonun kararlaştırılmış ölçüleri (kök EMPEROR_POS = c)
İç hacim x −4,5…10,5 · |z| 7,95; duvar 0,6, doğu duvarı 1,0 (dış yüz x 11,5) · kapı z ±1,2, h 3,6, kanatlar içeri açık · sütunlar x −0,5 / 3,1 / 6,7, z ±4,35 (23'ün muhafızları aralarda kalır) · kemer üzengisi 3,62, yarıçap 1,41 · orta sahın tavanı 8,95, yan 5,35 · üst pencereler gözde bir, denizlik 6,85 · apsis R 1,75, üzengi 4,05, yarım kubbe · kürsü iki basamak · yan pencereler güneyde dört, kuzeyde iki (doğu yarısı zindana dayalı).

### Salonun bilinen engelleri (ölçüldü: `ara/salon_olc_23.txt`)
- Güney duvarı (dış yüz z −5,45) hub x −18…−11'deki evin kuzey yüzüne (z −5,76, çatısı −5,81) yaklaşık 0,3 m giriyor: duvar ya da ev çekilecek.
- İki servi gövdesi duvar hattında: (−20,0; −22,0) ve (−21,0; −6,0); kaldırılacak ya da taşınacak.
- 23'te erkândan biri (−25,8; −20,4) ile konsey masasındaki Isidoros (−25,6; −20,4) aynı yerde görünüyor. Konsey kişileri 23'te gizli mi, bakılmadı.
- `salon.py hali` için `huzur_hali2.i3d` YOK: `esya_huzur.py hali()` boyu 9,0 → yaklaşık 11,5 m yapılıp bu adla üretilecek (batı ucu basamakta x −2,88; `yeniden(…, tasi=(2.885, …))` buna göre).
- `salon.py esya`, `ara/` altındaki `huzur_sus/ipek/sancak.i3d`'yi okur; ışığı salonda yeniden pişirir.
- `salon_ic` 79 bin üçgen; pişmiş kandil ortancası 0,116, gün ortancası 0,048. Karede ayarlanmadı.

### Tam komutlar
```
# ortam: Godot 4.4.1, Python 3.13, pip: bpy 5.3.1, scipy, embreex, numpy, pillow
# P15 kiti: TradersEntertainment/mstrbought, dal wip/ist3d-p15, commit da5bf65 (yalnız okunur; oraya yazılmaz)
export P15=<p15 kopyası>/devir/ist3d/p15 CIKTI=<çalışma klasörü>/f2
mkdir -p $CIKTI && cp -r docs/_ajan/blender/bizans/ara/* $CIKTI/         # salonun okuduğu ara ağlar
cd docs/_ajan/blender/bizans && python3 salon.py ic golge                 # koştu (13 sn)
python3 salon.py sus ; python3 salon.py esya ; python3 salon.py dis       # HİÇ koşmadı
cd - && godot --headless --path . -s docs/_ajan/blender/bizans/cevir_f2.gd -- ara=$CIKTI sec=salon_
# kare (hızlı vitrin: bolum=v; gerçek bölüm: bolum=23). Eski hâl: --bizans-eski
xvfb-run -a -s "-screen 0 1920x1200x24" godot --rendering-driver opengl3 --audio-driver Dummy --resolution 1600x900 --fixed-fps 30 --path . res://tests/_cevre/bizans_kare.tscn -- --out=<klasör> --bolum=v --sec=taht
#   serbest kamera: --kam="göz x,y,z;hedef x,y,z;fov" --ad=<ad>
godot --headless --path . res://tests/_cevre/salon_olc.tscn -- --bolum=23  # salon hacmine giren gövde, ağ, kişi (6'da yanlış sahneyi, ordugâhı ölçer)
godot --headless --fixed-fps 40 --path . res://tests/_cevre/yaya_kontrol.tscn -- bolum=23 alan=avlu
godot --headless --path . res://tests/parse_check.tscn | grep PARSECHECK
docs/_ajan/blender/bizans/arac/denet.sh 10a 6=byz 6=byzfail 6=byzclimb 7=byzcell 7=byzniko 9=cell 10h 10h=save 10h=open 12b 13=city 23 23=osm 24 25 44b
```
`arac/` betiklerinde yollar eski kabın `/home/user/is` klasörüne yazılı; yeni kapta düzelt. Öteki modellerin üretimi: `avlu_diz.py [yapi|zemin]`, `esya_huzur.py [sus|ipek|hali|alev|sancak]`, `kancilarya.py [dis|ic]`, `zindan.py`, `konsey.py [konsey|bayrak]`, `arsiv.py [oda|raf|sus|dosya]`; ardından `azalt.py huzur_sus .45 huzur_ipek .28 huzur_sancak .30 huzur_hali .20 arsiv_ipek .5`.

### Kör puanlar (sahibin karesi, AVLU hâli; B = bütün, Y = yakın iş)
| Tur | Eleştirmen | Yeni kare | Karşı kare | Çapalar | Sonuç |
|---|---|---|---|---|---|
| 1 | A | t4: B 6,5 / Y 7,5 | önce: 3,5 / 3 | | ilerledi |
| 1 | B | t4: B 6,5 / Y 7,5 | önce: 3,5 / 2,5 | | ilerledi |
| 2 | C | t5: B 6 / Y 7 | t4: 6,5 / 7,5 | | **geriledi** |
| 2 | D | t5: B 6 / Y 6,5 | t4: 6 / 7 | | **geriledi** |
| 3 | E | t6: B 6 / Y 7 | t4: 6 / 6,5 | c1 8,5 · c2 8 · c3 8 · c4 7 · c5 3,5 | sayılır |
| 3 | F | t6: B 6,5 / Y 7,5 | t4: 6,5 / 7 | c1 8,5 · c2 8 · c3 8,5 · c4 7 · c5 4 | sayılır |

**Eşik 8; hiçbir turda geçilmedi.** t5'in gerilemesi taş tonlarının fazla alacalı olmasındandı, t6'da `kemer_ustu` ve `sakin` ile düzeldi. t6'nın t4'e göre kazancı yarım puan ve yalnız Y'de; B'de ilerleme yok. Tabloda boş çapa hücresi: puanlar bu nota aktarılmadı. Kareler: `kare/tur1` (t3), `kare/tur2` (t5), `kare/tur3` (t6).

### Bilinen kusurlar
- Avlu: soldaki evler yer tutucu (**S1'E İSTEK**; iki eleştirmenin de ilk yazdığı) · taş derzleri sığ, aşınma az · taht nişi sığ · saçak altı kiremit uçları kopuk yarım daire gibi okunuyor · figür kolları (B44'ün).
- Üçgen: sahibin karesi 4,55 M (önce 4,20 M), çizim 1343 (önce 1383): **üçgen hâlâ bütçe üstünde.**
- Kançılarya karesi 285 bin üçgen (sınır 250 bin); iki oda karesi F_ORTAK hedefinden parlak (ortalama 0,154 ve 0,118).
- Zindan ve konsey `v4` karelerinde ışık ayarlanmadı.
- 10a girişi biraz aydınlık (ortalama 0,172).

### Denetim (gönderilen hâl için)
- PARSECHECK PASS 416. PASS, hata 0: 10a · 6=byz · 6=byzfail · 6=byzclimb · 7=byzcell · 7=byzniko · 9=cell · 10h · 10h=save.
- **Bu hâlde koşmadı:** 10h=open ve 12b (DUR gelince yarıda durduruldu; kalma değil) · 13=city · 23 · 23=osm · 24 · 25 · 44b. Bir önceki gönderimde (51e4c229) on yedisi de PASS'ti. **Birleştirmeden önce bunlar koşmalı.**
- Yürüyenler (`yaya_kontrol`, alana giren sayısı, önce → sonra): 23 avlu 49 → 0 · 10h avlu, kapı, Giustiniani 34 → 0 · 6 avlu 100 → 0 · 7 avlu 10 → 0 · 24 alay yolu 2 → 0 · 12b sur yolu önceden de 0 · konuşma sırasında yabancı ipucu PASS. 13 için ayrı yaya ölçümü yok; `street_check` yarıda durdu.
- Ortak dosya notu: YAYA-1 `dressing.gd`, `walker.gd`, `player.gd`, `side_events.gd`, `hud.gd` dosyalarına dokundu (hepsi bu dalda, `yaya_yok` boşken eski davranış; `hud.gd`/`player.gd` ipucu susması her bölümde geçerli).

## Günlük
- 17:55 · Belgeler ve GOZ_F2_1 okundu. P15'in saray güncellemesi (1f4c3b7) alındı. Ortak ışık ve malzeme S1 ile aynı dosyalardan: `scripts/world/ist/ist3d*.gdshader`, `ist3d_gun.gd`, `assets/models/g/halic/gok/` (bayt bayt `wip/semt-omurga`; birleşmede çakışmaz). Sırada: "önce" kareleri, cephe ve sütunlar yerinde.
- 18:33 · **Avlunun ilk hâli gönderildi** (yarım; kör puanı yok, henüz eleştirmen görmedi). `byz_city.gd _build_palace` yerinde: P15'in Tekfur cephesi yedi modül ve altı sütunlu revak (da5bf65), avlunun döşemesi (4 × 10 levha dizimi, derz otu, aşınma), taht ve kubbeli sayeban, ipek perdeler, iki sancak (kumaş benzetimi), dokuma halı, iki şamdan, mangala masası ve tabure; ışık KARAR 7 güneşi ve Haliç göğü. Çarpışma, kişiler, etkileşimler eski kutularda. Kare: `kare/tur1/sahip.jpg` (göz −22,35; 1,613; −14,4 → −28,99; 1,434; −9,9, dikey 73°: sahibin kadrajı). Ölçü: çizim 1370 (önce 1383), üçgen 4,81 M (önce 4,20 M: **bütçenin 0,6 M üstünde, düşürülecek**), %5 0,034 · ortanca 0,203 · %75 0,442 · %99 0,798.
- 18:33 · Denetim (bu hâlin anlık kopyası): PARSECHECK PASS 416; PASS ve hata 0: 23, 23=osm, 6=byz, 6=byzfail, 6=byzclimb, 7=byzcell, 7=byzniko, 9=cell, 10a. Süs eşyasından önceki hâlde PASS: 10h, 12b, 13=city, 24, 25, 44b. **Bu hâlde henüz koşmadı, koşuyor:** 10h, 10h=save, 10h=open, 12b, 13=city, 24, 25, 44b.
- 18:33 · Kadrajdaki komşu: soldaki evler S1'in. Yürüyen "Kadın" ve konuşma ipucu ayrı ajanda, bitmek üzere. Kançılarya, zindan, konsey masası ve heyet bayrağının betikleri yazıldı, kareleri bekleniyor (modelleri henüz gönderilmedi, oyunda eski hâl kurulur).
- 19:20 · **DUR** (`DUR.md`): süren denetim ve yaya ajanı durduruldu, bütün iş YARIM olarak gönderildi. Salon betiği, ara ağlar (`docs/_ajan/blender/bizans/ara/`), araçlar (`arac/`) ve kareler dahil.

## Saray salonu, 7. kör tur (24 Aralık, kayıt 7c1c6756, kareler saray31) - ARA HÂL, KABUL DEĞİL
Puanlar B/Y (göz A · göz B). Kabul ölçütü iki gözden de en az 8; ayrıntı puanı (Y) hiçbir karede 8 değil.
| Kare | A | B |
|---|---|---|
| s_kapidan | 8 / 7,5 | 8,5 / 7 |
| s_tahttan | 8 / 7 | 8 / 7 |
| s_gece | 7,5 / 7 | 8 / 7 |
| sahip | 7,5 / 7 | 7,5 / 7 |
| s_yan | 7,5 / 6,5 | 7,5 / 6,5 |
| s_sokak10 | 6,5 / 6,5 | 7 / 6,5 |

6. tura göre yükselme yok; bazı kareler 0,5 düştü. İki gözün de yazdığı kusurlar:
1. s_yan: gri sütunun gövdesinde dikey sert ışık eki; soldaki muhafızın kalkan yanındaki eli parmaksız düz blok
2. s_tahttan: mavi-yeşil elçinin eteği dizden kırılıyor, dengesiz duruyor; kapıdan görünen düz pembe duvar
3. sahip: sarı muhafızın elleri boş, kumaşı lekeli; imparator tahtın önünde küçük ve donuk; sol sütunun ardında yarım görünen saraylı
4. s_gece: salon tek düze kahverengi; imparator yandan, perdeye karışıyor; kırmızı cüppe fazla parlak ve kıvrımsız
5. s_sokak10: sağdaki beyaz kutu ev ve kenarda kesilen yoldan geçen
6. s_kapidan: iki muhafız modeli aynı duruş ve mızrak açısıyla yineleniyor

## Saray salonu, 8. kör tur (24 Aralık, kayıt 71dbefb5, kareler saray35) - ARA HÂL, KABUL DEĞİL
Çapa sırası iki gözde de doğru (c5 en altta, c4 onun üstünde). B/Y:
| Kare | A | B | 7. tura göre |
|---|---|---|---|
| sahip | 8,5 / 7,5 | 8 / 7,5 | genel ve ayrıntı +0,5–1 |
| s_kapidan | 8 / 7,5 | 8 / 7,5 | A aynı; B genel -0,5, ayrıntı +0,5 |
| s_tahttan | 7,5 / 7 | 8 / 7 | aynı ya da -0,5 |
| s_gece | 7,5 / 7 | 7,5 / 7 | aynı ya da -0,5 |
| s_yan | 7 / 7 | 7,5 / 7 | ayrıntı +0,5, genel aynı ya da -0,5 |
| s_sokak10 | 7 / 7 | 7 / 6,5 | aynı ya da +0,5 |

Ayrıntı puanı (Y) hiçbir karede 8 değil: **salon bitmiş sayılmaz.** 7. turda düzelen: sütun damarının eki, kalkanın eldeki yeri, taht nöbetçilerinin boş eli, gecenin nöbetçisiz oluşu, konuşurken yatan mızrak.
İki gözün de yazdığı kalanlar:
1. s_tahttan: elçi (`ismail_hamza`) dönerken eteğinin önü tahta gibi dışarı çıkıyor. Denendi, olmadı: kumaş katmanını kapatmak (`GDERI_KUMAS0`) ve ETEK listesine almak (arkada yeni bozulma çıkardı, geri alındı). Kök bulunmadı; dururken düzgün.
2. s_gece: tek düze kahverengi ışık; imparator yandan ve karanlık. Işık havuzları ve serin gölge gerekir.
3. s_kapidan: aynı birkaç asker modeli ve duruşu yineleniyor (üç model var); kalkanda kayış ve kol görünmüyor.
4. s_sokak10: sağdaki beyaz kutu ev (`byz_city.gd` `_house`, bütün şehir evleri aynı) ve kenarda kesilen yoldan geçen.
5. s_yan: iri sütun kadrajı kapatıyor; saraylılar işsiz duruyor, kapıdan görünen pembe duvar düz.

Bot (f2r, hepsi PASS, hata=0): 23, 10h, 10h=save, 6=byz, 26o, 36b (f047576d) · 23, 21, 8y, 44b, 32o, 39o, 30o (71dbefb5) · 10h=open, 7=byzcell, 7=byzniko, 13=city, 6=byzfail, 23=osm (7c1c6756). Kalan son denetim: 12b, 24, 43o×2, 25, 3, 41o, 42b, 22o, 26, kapı yürüyüşü, üçgen ve kare süresi.

### Bütün oyunu ilgilendiren iki bulgu
- **Konuşan silahlı kişi mızrağını savuruyordu:** jest planı kuşanılmış silahı dolu el saymıyordu. Düzeldi (`rig.gd`, `GDERI_JESTDOLU0=1` eskisi). Ayaküstü sohbet bot koşusunda kapalı olduğu için botlar bunu hiç göremez.
- **Eteği ele bağlı modeller** (`C:\oyun\arac\ele_yapisan.py`, 164 model tarandı): biz_erkek 111 köşe, biz_erkek2 21, bizans_pecheli 15, kolomb 14, biz_erkek3 5, giustiniani2 4. Düzeltilmedi.

## 24 Aralık · salonun son denetimi (ARA HÂL; tek eksik kör göz eşiği)
- **Bütün bölümler geçti, hata 0:** 12b, 24, 43o ×2, 25, 3, 41o, 42b, 22o, 26 (2e0b6a6a) · 23, 23=osm, 10h, 10h=open, 10h=save, 6=byz, 7=byzcell, 13=city, 24, 12b, 21 (perdeyle). 43o'da eski uyarı sürüyor: açılışta 6,6 sn'lik `solidify` boşluğu, salonla ilgisi yok (tek başına koşuda da var).
- **Kapıdan giriş çıkış:** `tests/_cevre/saray_yuru.tscn -- --bolum=23` gerçek girişle sokak → kapı → taht önü → güney ve kuzey sahın → kapı → sokak yürür. 23, 10h, 12b PASS.
- **Üçgen bütçesi tuttu (≤1,2 M):** `salon_perde.gd`. Salonun içindeyken ve kapı kadrajda değilken duvarın ardındaki uzak dünya çizilmez (kilometrelik tek parça duman, ordugâh, ağaç ağlarını örtücüler eleyemiyordu). `GDERI_PERDE0=1` kapatır.

| kare | görünen üçgen önce | sonra |
|---|---|---|
| sahip | 1,39 M | **0,49 M** |
| s_kapidan | 1,64 M | **0,66 M** |
| s_yan | 1,54 M | **0,64 M** |
| dönüşün kapısız beş yönü | 1,37–1,71 M | **0,55–0,71 M** |
| s_tahttan ve kapıya bakan üç yön | 2,1–2,3 M | aynı: kapıdan şehir görünüyor |

  Görüntü denetimi: on iki karede duvar, pencere ve zeminde fark yok; ayrılan pikseller yalnız kıpırdayan kişilerde.
- **Kare süresi, 23. bölüm** (yayın çalıştırıcısı, 1080p en yüksek, 40 sn, orta kare): salonsuz ağaç (h44) 54,6 ms · salon 58,7 · salon + perde 59,6 ms. Fark koşular arası oynama kadar; GPU 12,7 → 11,1 ms. Bu bölümde yük kişi betiklerinde (süreç 57–63 ms), çizimde değil.
- **Hız ekibine:** aynı perde kapalı öteki iç mekânlarda da işler (arşiv, kançılarya, zindan, evler): dışarıyı göstermeyen her odada 0,9 M üçgen boşa çiziliyor.

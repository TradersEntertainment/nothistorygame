**BU GÖREV ONAYLIDIR. Onay ya da soru beklemeden HEMEN başla, sonuna kadar kendi başına çalış, bitince rapor ver. Kimseye soru sorma; takılırsan bulduğunu rapora yaz ve en iyi kararla devam et. Dal oluşturmak, her adımda kaydetmek ve yalnız kendi dalına (`wip/mekan26`) göndermek önceden onaylıdır.**

# G26 (Opus): Surlar ve mekânlar yeni modellerle — sur kiti, ordugâh, otağ içi, Büro, Edirne, arşiv, lağım, 2026, zemin örtüsü

Depo: `TradersEntertainment/nothistorygame` (yerelde klonla). Taban: `wip/ist2-birlesik` = bu yazının bulunduğu commit (altı **161ed4232** = 0.99.134). Kendi dalın: `wip/mekan26` (tabandan aç, yalnız buraya gönder). Godot 4.4.1'i kendin kur (başsız; `--import`, sonra `res://tests/parse_check.tscn`).

## Neden
- Sahibinin isteği (1 Aralık): karakterler artık gerçek 3B modeller (Tripo; `assets/models/g/kadro/`). "Surları ve yerleri de onlara göre ayarla… oyun içinde sırıtmasınlar… tam bir AA çalışma bekliyorum."
- G24 İstanbul v2 anıtlarını modelle değiştirdi (`scripts/world/gmodel.gd` GModel katmanı, `gmodel_esleme.gd`; rapor `docs/_kanit_gmodel24/rapor.md`). Paketteki öteki modeller bugün oyunda kullanılmıyor. Liste: `assets/models/g/katalog.json` (`kategori`, `durum`, `ayak`, `boy`, `ucgen`).
  - sur 14: `sur_ahsap_perde`, `sur_altin_kapi`, `sur_dis_kule`, `sur_dis_sur_dilim`, `sur_gedik_molozu`, `sur_hendek_duvari`, `sur_ic_kule_kare`, `sur_ic_kule_sekiz`, `sur_ic_sur_dilim`, `sur_mazgal_sirasi`, `sur_romanos_kapisi`, `sur_stockade`, `sur_sur_merdiveni`, `sur_yikik_kule`.
  - ordugah 20 (+ `ordugah_ornek` 2): çadırlar (azap, büyük, ayrıca barut çadırı), ahır sundurması, at kazığı, kalas/odun/saman yığını, kazık siper, sepet siper, kilim yatak, mehter davulu, ok hedefi, saha mutfağı, seyyar fırın, su arabası, taş gülle atölyesi, top kızağı, tuğ; `ordugah_deve` zayıf.
  - otag_ici 12, buro 16 (`buro_zaman_kapisi` zayıf), edirne 16, arsiv 11, lagim 11, istanbul2026 17.
  - ortu 16 (zemin örtüsü: çalı, ot tutamı, taş öbeği, kütük, papatya, gelincik, sazlık…; `ortu_bogurtlen`, `ortu_yabani_gul` zayıf).
  - seri 106: çoğu G24'te; kalanlar ev tipleri, ağaçlar, fıçı, sandık, tezgâh, kazan, merdiven, sancak, kuşatma kulesi, mancınık, kadırga, karaka, kayık…
- Paket her yerde değil: bugünkü kutu ve silindir parçalarla modeller aynı karede iki üslup oluşturuyor. İş: bu bölgelerin her birinde eski parçanın yerini model alsın, tek görsel dil olsun.

## Hedef
1. **Sur kiti (en önemli, en riskli).**
   - Yeni sur seti (`SurSet`/`SurSetSahne`/`SurOyun`, eski dünya `EskiSur`, deniz surları `DenizSet`) bugün prosedürel ağ kuruyor.
   - Modeller YALNIZ GÖRSEL KABUK olur: çarpışma, yürünen yüzeyler, mazgal ve merdiven noktaları, gedik aşamaları bugünkü kutularda kalır. Sur oyununun bütün noktaları kutulara göre ölçülür.
   - Model dilimleri sur boyunca döşenir: kule aralığı, yükseklik, kalınlık ölçeklenir. Kapılar (Romanos, Altın Kapı), yıkık kule, gedik molozu ve ahşap perde (stockade) aşamalara bağlanır.
   - G24 önerisi: sur kiti sözleşme altılısına bağlı, birebir aynı kalmalı (SURSOZLESME 13/8, SUROYUN, WALKTHRU 7/7, ESYATEST, HALICSONDA 661, MARMARASONDA 1837).
2. **Ordugâh** (`CampDay`, ordugâh kurucuları, `ordugah_kisi`): çadır, ahır, mutfak, fırın, siper, yığın, tuğ ve mehter davulu modelle. Uzak hücreler MultiMesh (G24'ün "evlerde MultiMesh şart" notu).
3. **İç mekânlar:** otağ içi (`otag_hall`), Büro (`bureau`), Edirne döküm atölyesi ve saray kapısı, arşiv, lağım tüneli, İstanbul 2026 sokağı ve hırdavatçı. Eşya ve mobilya modelle; duvar, zemin ve tavan oyunun malzemesiyle uyumlu.
4. **Zemin örtüsü** (`ortu_*`): ovada, ordugâhta ve sur önünde çalı, ot, taş ve kütük serpmesi. MultiMesh, yoğunluk bütçesi, oyuncu yolunu kapatmaz, çarpışmasız (taş öbeği hariç).
5. **Tek görsel dil:** G24'ün GorselDil kuralı (modeller şehrin karşıtlık ve doygunluğuna çekilir, gece ay ışığı tabanı) bütün kategorilere uygulanır. Karakter modelleri (`--gderi=1`) ile aynı karede kanıtlanır: model karakter prosedürel duvarın önünde "yapıştırılmış" durmasın, ışık, gölge, kontur ve ölçek tutarlı olsun.
6. **Kötü çıkan model** (kare kanıtıyla eski hâlinden kötüyse) eşlenmez. Rapora "yeniden üret" satırı yazılır (ad, sorun, kare); modelleri ben üretirim.

## Kanıt (tam boy kareler, `docs/_kanit_mekan26/kare/`)
- Her bölge için önce/sonra: göz hizası (0,5–3 m), oyuncunun gerçek bakışı ve tepeden.
- Sur: 8y kapı önü; gedik aşamaları 20 ve 26 (Mesoteikhion); 26 gece; sur üstü 22 ya da 26o (`WallFight`); 43o drone.
- Ordugâh: 9 ve 43o (ayrıca 10, 11, 25; gece ordugâhı 4). Otağ içi: 10a/12/13. Büro: 3/14. Edirne döküm yeri: 34o; Edirne sarayı: 17'nin ara bölümü. Arşiv: 10a. Lağım: 21o (karşı lağım 21). 2026: sokak 5, hırdavatçı 8, garaj 1.
- Karakter modelleriyle (`--gderi=1`) aynı karede en az 6 kare.
- `sahip_*`: sahibine gösterilecek 8 kare.

## Testler (hepsi rapora, çıktılarıyla)
- Parse PASS; bütün bölümler ×2 (`tests/run_tests.sh`, `MAXFPS=20`, dört parça), fail 0, denetim 0.
- Sözleşme altılısı birebir (`tests/_ist/gmodel24_testler.sh denetim`). ZFIGHT, WALKCHECK/FLIGHTCHECK/MAPCHECK, CITYCHECK 24/31o, ISTBOS, menüye dönüş.
- Yükleme süresi (`tests/load_time.gd`) ve başarım (çizim çağrısı, üçgen; xvfb) önce|sonra; YUKLEMEAUDIT_KESIN 0.

## Kurallar
- **GÖRSEL İNDİRİM YASAK.** KUTU YASAĞI, HAVADA DURAN HİÇBİR ŞEY OLMAZ, TEK GÖRSEL DİL.
- Replik, ses, denge ve bölüm akışı değişmez; oyuncu yolları ve senaryo noktaları açık kalır.
- Modeller `assets/models/g/` altında değiştirilmez ve üretilmez; benden gelir.
- **Yasaklar:**
  - oturum, zamanlayıcı, bildirim ve ajan açma araçları; `pkill`/`killall` (yalnız `kill <pid>`); ses üretimi; PR;
  - `main`'e ya da başka dala gönderim;
  - `scripts/npc/` altına dokunma (karakter katmanı G25b'nin);
  - izin istemi doğuran komutlar; `.git/` ya da `.gitignore` yazma; `git config`; `git clean`; `sudo` (apt-get dışında); `rm/mv/cp -r` hedefinde kabuk değişkeni;
  - denetim susturma.

## Fazlar (her biri `docs/_kanit_mekan26/durum.md`'de `## Faz X: TAMAM`, kaydet ve gönder)
- 0: ölçüm turu (DÜZELTME 1): kullanacağın her modelin gerçek boyu, ön yüzü ve oranı `tests/_model/gmodel24_olc.tscn` kalıbıyla ölçülür, tabloya yazılır.
- B: ordugâh + zemin örtüsü.
- C: iç mekânlar (otağ, Büro, Edirne, arşiv, lağım, 2026).
- A: sur kiti (yeni set + eski dünya; deniz surları kapsam dışı, KARAR 5) + sözleşme. Sırası bilerek sonda: oranı bozuk parçaları yeniden üretiyorum (KARAR 2).
- D: tam doğrulama + rapor. Rapor bitince durum.md'nin İLK satırı `# G26 durum: BİTTİ`.

## Rapor (`docs/_kanit_mekan26/rapor.md`)
1. Hedef tablosu.
2. Eşleme tablosu (model → yer, kare, karar).
3. Testler.
4. Başarım ve yükleme.
5. Hâlâ kötü olanlar.
6. "Yeniden üret" listesi.

## Süre
2–3 gün.

## DÜZELTMELER (danışman incelemesi, kod okuması; yukarıdakilerle çelişirse bunlar geçerli)

**1. Katalog alanları yanlış yazılmış; metre ölçüsü ve yön bilgisi yok.**
- Doğrusu: alanlar `dosya, kategori, ucgen, kutu_min, kutu_max, bayt, istem, durum`, 4 kayıtta `not`. `ayak` ve `boy` yok.
- Kutular birim küpe indirgenmiş (en uzun kenar ≈ 0,998): gerçek boy ve ön yüz katalogdan çıkmaz. G24 bunları `tests/_model/gmodel24_olc.tscn` ile ölçüp elle yazdı; her kategori için aynı ölçüm turu gerekir.
- Kanıt: `assets/models/g/katalog.json` (262 kayıt); `scripts/world/gmodel_esleme.gd:6-17`; `docs/_kanit_gmodel24/rapor.md:36-40,181-182`.

**2. Envanter eksik.**
- `hayvan` 13 ve `silah` 8 kategorisi yazıda yok; G25b'de de sahibi yok.
- "seri 106: çoğu G24'te" yanlış: 47'si denendi, 59'u kullanılmıyor.
- Kalanların içinde ordugâh ve sur işine yarayanlar var: `cadir_can, cadir_koni, otag, sahi_top, siper, sundurma, silah_sehpa, barut_fici, gulle_yigini, okuz_arabasi, el_arabasi, kusatma_kulesi, mancinik, merdiven, sancak, kazan, fici, sandik, tezgah`.
- Kanıt: `katalog.json`; `gmodel_esleme.gd:22-77`.

**3. Kanıt listesindeki bölüm kimlikleri.**

| Yazıdaki | Durum | Doğrusu | Kanıt |
|---|---|---|---|
| 8y kapı önü | doğru | — | `scripts/chapter8y.gd:2-8` |
| 10h gedik | kısmen | Gedik yalnız `=save` yolunda, hub'da. Aşamalı Mesoteikhion gediği 20, 26, 0'da. | `chapter10h.gd:11,15`; `chapter20.gd` `SurSetSahne.new` |
| 26 gece | doğru | — | `chapter26.gd:2-4` |
| 23 sur üstü | yanlış | 23 Blakherna salonu, sur üstü geçmiyor. Sur yolu `WallFight` kuran 20, 22, 26, 26o, 0'da. | `chapter23.gd:2,15` |
| 43o drone | doğru | — | `chapter43o.gd:2,12` |
| Ordugâh 9 | doğru | — | `chapter9.gd` `CampDay.new` |
| Ordugâh 27 | yanlış | 27 Galata + Büro. Ordugâh için 43o, 10, 11, 25 ya da gece 4 (`Camp`). | `chapter27.gd:2-4` |
| Otağ içi 34o | yanlış | `OtagHall` 10a, 12, 13'te. | `scripts/level/otag_hall.gd:3` |
| Büro 3/14 | doğru | — | `chapter3.gd`, `chapter14.gd` |
| Edirne 5 | yanlış | Döküm yeri 34o (`EdirneYard`). Saray, Bölüm 17 içindeki ara bölüm. | `level/edirne_yard.gd:3`; `chapter17.gd:466` |
| Lağım 21o | doğru | 21'de karşı lağım da var. | `chapter21o.gd:66,128` |
| 2026: 1/2 | yanlış | 1 = yatak odası + garaj, 2 = 1453 kızakları. Sokak 5, hırdavatçı 8. | `chapter5.gd` `Street2026.build`; `level/hardware_store.gd:3` |
| Arşiv | listede yok | 10a | `chapter10a.gd:120` |

**4. Sur: "SurSet/SurSetSahne/SurOyun kuruyor" yanıltıcı; tek kalem var.**
- Bütün kara suru setleri `IstSurlar._run` / `_run_ic` çağırır (`scripts/world/ist/surlar.gd:418,457`).
- Çağıranlar: oyun kesimi `sur_oyun.gd:564,586,600`; eski dünya `eski_sur.gd:232`; şehir `sehir.gd:2025,3250`. Hub suru da aynı kurucu (`sur_set_hub.gd:5-6`).
- Parçalar: kule `sur_kule.gd:379` ve `:729`, dişler `:946`, kapı `surlar_kapi.gd:248`, gedik `surlar.gd:1126`, yıkık kule `:877`, hendek `:962`, merdiven `:229`.
- Karar gerekli: kanca `_run_ic`'e konursa şehrin bütün kara suru da değişir. Yalnız kesimde (`_kesimde`, `surlar.gd:448-454`) değişirse hub'da oynanan Romanos dilimi model, komşu şehir dilimleri prosedürel kalır (`sur_set_hub.gd:11-12`): aynı karede iki üslup.

**5. Ağ ile çarpışma perde duvarda aynı kutudan çıkıyor.**
- İç ve dış perde `_s` → `Props.solid`: tek kutu hem görünür hem katı (`surlar.gd:167-195,530,558`; `scripts/level/props.gd:721-732`).
- Pişirmeden sonra görünen yüzler tek "Baked" ağına karışır, parça parça gizlenemez (`props.gd:612-673`; `surlar.gd:690-691`).
- Doğru yol: kaynakta yalnız çarpışma kutusu kurmak. Mekanizma hazır: `IstSurlar.carp_only` (`surlar.gd:39,172-186`).
- Kulelerde ağ ve çarpışma zaten ayrı (`sur_kule.gd:856-916`).
- Aynı kalması gerekenler:
  - kesim altındaki bütün `StaticBody3D`/`CollisionShape3D`;
  - `Dis` düğümü (y = dy, `surlar.gd:504-507`);
  - kök adı `SurOyun_<kesim>` (`sur_oyun.gd:527`; `gorsel_dil.gd:107`);
  - `OyunDilimi`, `OyunParcalari`;
  - `ic_poterna_oyuk` metası (`surlar.gd:533`);
  - `dims`, `_layout` ve içindeki rng sırası (`surlar.gd:53-162`).

**6. Sözleşme altılısı neyi ölçüyor.**
- SURSOZLESME: yalnız sayılar, ağa bakmaz (`tests/_ist/sur_sozlesme.gd:2-7`; `sur_sozlesme.gd:5-11`).
- SUROYUN: her noktada gerçek fizik ışını, ayrıca 0,25 m küre "katıda mı" (`tests/_ist/sur_oyun_denetim.gd:5-10`). Yeni her çarpışma gövdesi `katida` üretir.
- WALKTHRU: yürüyen bot (`tests/_ist/sur_oyun_yuru.tscn`).
- HALICSONDA / MARMARASONDA: lod 0, 1, 2'de kurucunun altındaki her `CollisionShape3D`'nin türü, boyu ve yeri; sayı + karma (`tests/_ist/tasima11_halic_sonda.gd:11-42`). Tek ek gövde 661 / 1837'yi bozar.

**7. `GModel.kur` bugün kabuk kuramaz.**
- lod 0 her zaman `GModelCarp` gövdesi ekler (`scripts/world/gmodel.gd:300-309`).
- lod > 0 çarpışmasızdır ama dış hattı ve gölgeyi de atar (`:292-294,322-323`). Karakterle aynı karede kontur tutarlılığı isteniyor.
- Gereken: yeni seçenek (çarpışmasız + dış hatlı + gölgeli + `no_walk`). Bu, `gmodel.gd`'yi düzenlemek demek; yazı bunu açıkça izinli saymalı.
- Eski dünyada `WorldWalk` görünen ağı katılaştırır (`scripts/world/world_walk.gd:8-10,158`); `no_walk` olmadan kabuk ikinci bir çarpışma olur.
- `World1453.bake` içinde `gmodel` istisnası yok (`world1453.gd:449`). İstisna yalnız `sehir.gd:674-681` ve `props.gd:621`'de.

**8. Dilim ölçekleme: GModel yalnız tekdüze ölçekler.**
- `donusum` tek `s` üretir, dış hat ve önbellek anahtarı ona bağlı (`gmodel.gd:243-268,285,326`).
- "Kule aralığı, yükseklik, kalınlık ölçeklenir" eksen başına ölçek ister: doku esner, kontur bozulur.
- Yazıya kural gerekli: dilim sayısı yuvarlanır, yalnız boy ekseninde ±%15 esneme; ötesi "yeniden üret".
- Gerçek ölçüler (K = 1; `surlar.gd:53-77`, `sur_sozlesme.gd:22`):
  - iç sur: T 5, HW 12; iç kule: TW 9, TP 6, HT 19;
  - peribolos 15; dış sur: OT 2,6, OH 8,5; dış kule: OTW 4,5, OTP 4, OTH 13;
  - teras 10; hendek 20 × 6; kule aralığı S 55 (gerçek adım L/n ± %8); korkuluk 1,2 × 0,45.

**9. Sur modellerinin oranları bu ölçülerle çelişiyor** (kutu en : boy : uzunluk).

| Model | Kutu | Sorun |
|---|---|---|
| `sur_dis_sur_dilim` | 0,31 : 0,47 : 1 | 8,5 m boyda kalınlık ≈ 5,6 m; duvar 2,6 m. Peribolosa ve terasa taşar. |
| `sur_ic_kule_kare` | 1 : 0,82 : 1 | 19 m boyda ayak 23 × 23 m; kule 9 × 11. |
| `sur_dis_kule` | 0,73 : 1 : 0,74 | 13 m boyda ayak 9,5 m; kule 4,5 × 6,6. |
| `sur_mazgal_sirasi` | 0,67 : 0,48 : 1 | Boyundan kalın; korkuluk 0,45 m. |
| `sur_sur_merdiveni` | 0,91 : 0,69 : 1 | 12 m boyda en ≈ 16 m; merdiven eni 1,8 m (`surlar.gd:627`). |
| `sur_ic_sur_dilim` | 0,33 : 0,66 : 1 | Uyumlu: 12 m boyda 18 m uzun, 6 m kalın. |
| `sur_ic_kule_sekiz` | 0,62 : 1 : 0,65 | Uyumlu: 19 m boyda ≈ 12 m ayak. |

Yardımcı önce tek kesimde (mesoteikhion) pilot kare almalı; oranı tutmayan parça eşlenmez.

**10. Gedik molozu yürünen yüzeydir.**
- Rampa çarpışmalı tümsek, tepesi 1,30 m (`sur_oyun_ag.gd:17-37`; `sur_oyun_parca.gd:707`).
- `sur_gedik_molozu` (0,83 : 0,67 : 1) 8 m ende ≈ 5,4 m yüksek çıkar: yolu ve dövüşçüleri gömer.
- Görsel yığın çarpışma profilini aşamaz; model ancak yanlara ve eteğe konur.
- Aşama kancası: `GedikOnarim.asama` (`sur_oyun_parca.gd:733`, katman `_katman`). 10'luk sayaç → 4 aşama: `sur_set_sahne.gd:328`.
- Şehirdeki süs gediği ayrı: `surlar.gd:1126-1215`.

**11. Kapılar tek parça modelle değişemez.**
- Kanat ve köprü oynanış parçası: `KapiKanat` `sur_oyun_parca.gd:585`, `KapiKopru` `:477`, poterna `:132`.
- Geçit boşluğu sözleşmede: Romanos gw 5,0 / gh 4,6, Altın Kapı 6,4 / 5,2 ve kapalı (`surlar.gd:1336-1347`).
- Model yalnız çerçeve/cephe olabilir; kemer açıklığı gw × gh ile çakışmalı.
- Altın Kapı hiçbir oynanış kesiminde kurulmuyor (`sur_set_hub.gd:17-19`), yalnız şehirde.

**12. Deniz surları: pakette modeli yok.**
- 14 `sur_*` modelinin hepsi Theodosius kara suru (katalog `istem` alanları).
- `DenizSet` zaten çarpışmasız görünüş kalemi (`deniz_set.gd:2-5`): gövde `:53`, korkuluk `:164`, kule `:275`, rıhtım `:389`, kapı `:423`.
- Çağıranlar: `level/sea_walls.gd`, `halic_sur.gd:110`, `marmara_sur.gd:145`, `horn.gd:87`, `chapter18b.gd:256`, `chapter38o.gd:144`.
- Kara suru dilimini deniz suruna koymak yanlış olur: ya kapsamdan çıkar ya "model iste" satırı.
- Yazı Blakherna (`blak_set.gd:38`) ve Galata surunu (`galata_sur.gd:9`) hiç saymıyor.

**13. Eski dünya suru.**
- Kanca: `eski_sur.gd:129` (`kur`), `:219-232`.
- Oynanış alanına 120 m'den uzak dilimler lod 1 kurulur ve akışla gelir (`:32,117-126,156-163`).
- Ortak statikler `_izole` ile saklanıp geri konur (`:179-211`); yeni statik eklenirse buraya da eklenmeli.

**14. GorselDil yalnız v2 dünyasında çalışır.**
- Kurulduğu yer: `scripts/world/ist/dunya.gd:94-95`; ayrıca yalnız `level/blachernae.gd:177`.
- Kendi kökünün alt ağacını gezer (`gorsel_dil.gd:103-141`).
- OtagHall, Bureau, EdirneYard, arşiv, lağım, garaj, hırdavatçı ve v2'siz sahnelerde hiçbir kural uygulanmaz.
- Buralarda `uyumla(düğüm)` elle çağrılır (`:344`). `gece_mod` statik, yalnız `kur` yazar (`:110,641`).
- Gece tabanı tablosu `:642-647`. `GModel.gece` yalnız `sehir.gd:1480`'de yazılır; öz ışık yolu birlik kapalıyken çalışır (`gmodel.gd:328`).
- Sur taşının kendi gece payı var (`sur_doku.gd:31,567,597`); modelde karşılığı yok. 26 gece karesinde fark çıkar.

**15. GorselDil kategorisi düğüm adından çıkıyor; yeni adlar yanlış sınıfa düşer.**
- Sıra: efekt → kişi → kumaş → metal → ahşap → bitki → zemin → taş (`gorsel_dil.gd:420-430,509-538`). Düğüm adı `GModel_<ad>` (`gmodel.gd:280`).
- Yanlış düşenler:
  - `otag_ici_*` hepsi → kumaş ("_otag"); gece sızma ışığı da alır (`:648`);
  - `*_kapi*` (Altın Kapı, Romanos, saray, garaj) → metal ("_kap");
  - `sur_ahsap_perde` → kumaş ("_perde");
  - `ordugah_at_kazigi` → kişi ("_at_");
  - `edirne_kil_kalip` → kumaş ("_kil");
  - `ordugah_top_kizagi`, `ordugah_tas_gulle_atolyesi` → metal;
  - `sur_hendek_duvari` → zemin;
  - `sur_stockade` → taş.
- Doğrusu: eşleme tablosuna `kat` alanı, GorselDil'de `gmodel` metasından okuma.

**16. Kontur.**
- Dış hat `Props.model`'de eklenir (`props.gd:89-101,829-830`); GModel kalınlığı ölçeğe böler (`gmodel.gd:322-327`); GorselDil `next_pass`'i taşır (`gorsel_dil.gd:699`).
- MultiMesh'te örnek ölçeği kalınlığı değiştirir: ağ birim ölçekte pişirilmeli (`rapor.md:195-196`).
- Çok yüzeyli MultiMesh'te GorselDil ağın kopyasını üretir (`gorsel_dil.gd:389-402`).

**17. Başarım: var olan altyapı ve "uzak hücreler MultiMesh" yanlışı.**
- v2 ordugâhında uzak katman MultiMesh değil: hücre (320 m) başına köşe renkli pişmiş tek ağ (`ordugah_yonetici.gd:22-28,102-131`). Renk malzemenin tek renginden gelir (`:142`), model dokusu kaybolur.
- Eşikler: lod 0 120 m, lod 1 450 m (`:14-15`).
- Karar gerekli: uzak katman bugünkü siluette kalsın, model lod 0/1'de.
- Hazır MultiMesh yolları:
  - `Scenery.scatter` (`level/scenery.gd:40-70`; `xforms` metası zorunlu, `:53`);
  - `Scenery.camp` (`:234`; kuşatma ovasında 450–1100 çadır, `level/siege_field.gd:1202-1210`);
  - `ordugah_kit.gd:309`.
- GModel'de MultiMesh yolu yok; şablon `gmodel.gd:90-135`'ten alınır.
- `WorldWalk` çoklu ağ örneklerini kutu yapar (`world_walk.gd:10,14-15`): çadır ağı değişirse eski dünyada çarpışma da değişir.

**18. Ordugâh kancaları.**
- `CampDay._ready` `level/camp_day.gd:61-84`: mutfak `:491`, topçu `:595`, sofra `:761`, ok talimi `:783`, pazar `:827`, otağ dışı `:901`, çadırlar `:1205`.
- Çadır `Night.tent` (`level/night.gd:163`); dağınık eşya `Dressing.auto` "camp" (`camp_day.gd:80-83`; `level/dressing.gd:906,911`).
- Gece ordugâhı `level/camp.gd:202`. v2 ordugâhı `scripts/world/ist/ordugah*.gd`.
- `Night.tent`, `Dressing`, `Scenery` ortak: değişiklik onları kullanan her bölüme yayılır. Rastgele sayı sırası bozulursa yerleşim kayar.
- Yazıdaki `ordugah_kisi` çıkarılmalı: G25b'nin izinli dosyası.

**19. Zemin örtüsü.**
- Sistem var: `Zemin.ortu_ekle` `level/zemin.gd:593`, `Ortu` sınıfı `:604-841`.
  - 8 m hücre, 48 m yarıçap, tür başına bir MultiMesh; ağlar `_ag` `:448`.
  - Yoğunluk bütçesi `:726`; yol maskesi `asinma_oku` `:787`; dolu yer ışını `:749`.
- Çağıranlar: `level/lowpoly.gd:75` (her bölümün arazisi), `dunya.gd:432`.
- Ot rüzgâr gölgelendiricisi ve örnek rengiyle çiziliyor (`:630-653,799`); dokulu model bunları almaz.
- Sistem tamamen çarpışmasız. "Taş öbeği hariç" akan hücrelere gövde eklemek demek, "oyuncu yolunu kapatmaz"la çelişir. Öneri: hepsi çarpışmasız.
- Sur önü ayrı: `sur_gorunus.gd:286-309`, `sur_oturtma_ag.gd:464`, `sur_zemin.gd:6-8`; v2 bitkisi `bitki_yama.gd:280-292`.

**20. İç mekân kancaları.**
- Otağ: `level/otag_hall.gd` çadır `:72`, zemin `:160`, taht `:179`.
- Büro: `level/bureau.gd` (4363 satır, ~500 ilkel) ofis `:858`, koridor `:1456`, depo `:1609`, masa `:1706`, asansör `:1762`, çay `:2475`, bekleme `:2569`, sıra makinesi `:2689`, arşiv odası `:2968`.
- Edirne: `level/edirne_yard.gd` çukur `:260`, namlu `:360`, ocak `:462`, vinç `:566`, kasaba `:582`, ağaç `:636`.
- 2026: `level/street2026.gd:12,141`; `level/hardware_store.gd` raf `:204`, tezgâh `:245`, minibüs `:125`; `level/garage.gd` mobilya `:209`, makine `:256`, dışarı `:524`.
- Yazıda yok: bunların çoğu oynanışa bağlı, durağan model yerine geçemez.
  - Kil gömlek kırılıyor (`edirne_yard.gd:410,433`), zincirler güncelleniyor (`:344`).
  - Zamanatör canlandırılıyor (`garage.gd:105,623`).
  - Hırdavat rafları görüş ve yol dikdörtgenleri (`hardware_store.gd:327-372`), parçalar alınıyor (`:311`).
  - Büro'da etkileşimli çekmece ve zil (`bureau.gd:3064,2837`).
- Kural gerekli: etkileşimli, kırılan, hareketli parça prosedürel kalır ya da model yalnız gövde olur.

**21. Arşiv, lağım ve Edirne sarayı.**
- Arşiv Bizans arşivi, bölüm betiğinin içinde: `chapter10a.gd:120` (`_build_archive`). Büro'nun arşiv odası ayrı: `bureau.gd:2968` (`buro_arsiv_rafi` oraya).
- Lağım: `chapter21o.gd:66` ve `_segment` `:128` (tünel dilimi 2,6 × 2,4 m kutulardan); karşı lağım `chapter21.gd`.
- Saray kapısı: `level/edirne_palace.gd:10,167`; sahne 1444 yazı (`interlude_edirne.gd:3`). `edirne_*` modelleri "Ocak 1453, karlı" istemli: karlı ağaç ve avlu duvarı saraya konmaz.
- `edirne_saray_kapisi` karlı mı: doğrulanamadı (istem "cizimden").

**22. Bayrak ve önce/sonra.**
- `GModel.kur` bayrağa bakmaz (`gmodel.gd:272-311`); `acik()` denetimini yalnız `sehir.gd:2222,2365` yapıyor.
- Yeni her kanca `GModel.acik()` ve `var_mi()` sormalı; yoksa `--gmodel=0` "önce" karesi alınamaz.
- `var_mi` "zayif" modeli reddeder (`:82-86`).
- `--gderi=1` karelerinde G25b bitmeden figüranların çoğu eski bebek olur: "aynı karede" kanıtı adlı kişilerle alınmalı.

**23. Test komutları.**
- `tests/_ist/gmodel24_testler.sh denetim` çalışır, ama çıktıyı sabit olarak `docs/_kanit_gmodel24/testler/denetim_<etiket>`'e yazar (`:12`). Etiket verilmeli (ör. `denetim mekan26`), sonra kopyalanmalı.
- Betiğin `bolum` grubu yalnız hub/şehir bölümlerini koşar (`:26-38`); mekân bölümleri (3, 5, 8, 9, 10a, 12, 14, 20, 21o, 34o) yok.
- Dört parça: `MAXFPS=20 SHARD=k SHARDS=4 tests/run_tests.sh`; varsayılan 8 parça (`tests/run_tests.sh:60-62`).
- ZFIGHT yalnız `SHARD=0` ve QUICK dışında (`:367-379`); yalnız kutu yüzlerine bakar (`tests/zfight_check.gd:3`), modele kör.
- ISTBOS başsız koşmaz: `tests/_ist/gezi.tscn … bos=1`, pencereli (`gezi.gd:22,319`). G24 süreye sığdıramadı (`rapor.md:119`); "ölçülemezse yaz" denmeli.
- Yükleme: `res://tests/load_time.tscn -- --only=chapter26` (`tests/load_time.gd:7`).
- CITYCHECK: `CITYCHECK_CH=24` (`tests/city_check.gd:27-30`).
- `tests/perf_run.sh` `docs/PERF.md`'yi yeniden yazar (`rapor.md:163`): geri alınmalı.

**24. Yükleme bütçesi.**
- Model başına ilk yükleme 45–90 ms, ana iş parçacığında (`gmodel.gd:97-100`; `rapor.md:144`).
- Yeni ~150 model var; bir bölüm 20–40 tanesini yüklerse +1–3 sn. Yazıda eşik yok; G24 ölçütü %15'ti.
- Kopuk parça temizliği ağı yeniden kurar, LOD kaybolur (`gmodel.gd:151-222`; `rapor.md:15`).

**25. G25b ile çakışma: `scripts/npc/` yasağı yetmez.**
- G25b'nin izinli olup G26'nın da dokunacağı dosyalar: `ordugah_kisi.gd`, `level/siege_field.gd`, `assault.gd`, `night_army.gd`, `pose_crew.gd`, `siege_chaos.gd`, `hayat_yakin*.gd`, `fig_costume.gd`, `tests/run_tests.sh`.
- G25b ayrıca bölüm betiklerine ve dünya kurucularına `gderi_tip` satırı ekler: `bureau.gd` (`:3874-3935`), `camp_day.gd`, `otag_hall.gd` (`:198`), `hardware_store.gd`, `interlude_edirne.gd` (kaynak: `prompt_G25b_karakter.txt:53-58,85,150-153`).
- Yazıya eklenecek kural:
  - Person/Soldier kuran satırlara ve kişi tablolarına dokunma;
  - `Dressing.auto`'nun `people`/`walkers` ayarını değiştirme;
  - ilk beş dosyaya (`ordugah_kisi` … `pose_crew`) hiç dokunma;
  - `siege_field.gd`'de yalnız sur ve çadır yolu;
  - `run_tests.sh`'e yalnız ekleme.
- Yazı ayrıca hangi dosyaların izinli olduğunu hiç saymıyor: `gmodel.gd`, `gmodel_esleme.gd`, `gorsel_dil.gd`, `surlar.gd` ve yeni testler açıkça yazılmalı.

## KARARLARIM (DÜZELTMELER'deki "karar gerekli" maddeleri; bunlar en son sözdür)

1. **Sur kancası şehir çapında tek kalem.** Görünüş `_run`/`_run_ic`'te modelle kurulur; çarpışma kaynakta yalnız kutu olarak `IstSurlar.carp_only` ile kalır (DÜZELTME 5). Oyun kesimi, hub komşu dilimleri, şehir ve eski dünya aynı kalemi kullanır: aynı karede iki üslup olmaz. Önce yalnız Mesoteikhion kesiminde pilot: tam boy kareler (göz hizası, sur üstü, tepeden, gece) kabul edilmeden şehre yayılmaz. DÜZELTME 5'teki "aynı kalması gerekenler" listesi birebir korunur; sözleşme altılısı birebir.
2. **Oranı bozuk sur parçaları eşlenmez; yeniden üretiyorum.** DÜZELTME 9 tablosundaki `sur_dis_sur_dilim`, `sur_ic_kule_kare`, `sur_dis_kule`, `sur_mazgal_sirasi`, `sur_sur_merdiveni` ve DÜZELTME 10'daki `sur_gedik_molozu` yerine doğru oranlı yenileri (`sur_dis_sur_dilim2`, `sur_ic_kule_kare2`, `sur_dis_kule2`, `sur_mazgal_sirasi2`, `sur_sur_merdiveni2`, `sur_gedik_etek`) `wip/gsur-paket` dalına gelecek (modeller `assets/models/g/sur/`, kayıtlar `katalog.json`). Faz A'ya başlarken `git fetch origin wip/gsur-paket`; dal varsa birleştir (izlenmeyen `.uid` çakışırsa yalnız çakışan yerel `.uid`'leri sil). Dal yoksa ya da yeni parça da tutmuyorsa o parça prosedürel kalır, rapora "yeniden üret" satırı (ad, ölçülen oran, kare). Esneme kuralı: dilim sayısı yuvarlanır, yalnız boy ekseninde ±%15; ötesi yeniden üret.
3. **G24'ün çıkardığı anıtlar** (`bukoleon2`, `tekfur2`, `kopru2` = Lykos köprüsü, `polyeuktos2`, `aya_irini2` = bazilika) aynı pakette gelir. Kareyle (G24'ün `yakin_*` ve tepe kareleri kalıbı) bugünkünden iyiyse `gmodel_esleme.gd`'ye eşle, değilse rapora yaz.
4. **Kapılar** yalnız çerçeve/cephe; kemer açıklığı gw × gh ile çakışır (DÜZELTME 11). Kanat, köprü ve poterna prosedürel kalır. Altın Kapı yalnız şehirde.
5. **Deniz surları, Blakherna ve Galata surları kapsam dışı.** Pakette deniz suru modeli yok; `DenizSet` olduğu gibi kalır. Rapora "model iste" satırı (hangi parça, kaç tane, ölçü).
6. **Gedik molozu** yalnız yanlara ve eteğe; çarpışma profilini (1,30 m tepe) hiçbir yerde aşmaz, yolu ve dövüşçüleri gömmez. Aşama kancası `GedikOnarim.asama`.
7. **GModel kabuk seçeneği** eklenir: çarpışmasız + dış hatlı + gölgeli + `no_walk` (DÜZELTME 7). `gmodel.gd` düzenlemek izinli; `World1453.bake`'e `gmodel` istisnası eklenir. Her yeni kanca `GModel.acik()` ve `var_mi()` sorar; `--gmodel=0` ile "önce" karesi alınabilmeli.
8. **GorselDil:** eşleme tablosuna `kat` alanı; GorselDil kategoriyi `gmodel` metasındaki `kat`'tan okur (ad sezgisi yalnız yedek). v2 dışı sahnelerde (otağ, Büro, Edirne, arşiv, lağım, 2026) `uyumla(düğüm)` elle çağrılır. Sur taşının gece payının (`sur_doku.gd`) modeldeki karşılığı 26 gece karesiyle eşlenir.
9. **Ordugâh:** uzak katman bugünkü siluet (köşe renkli pişmiş ağ) kalır; modeller lod 0/1'de. `Night.tent`, `Dressing`, `Scenery` değişirse rastgele sayı sırası korunur (yerleşim kaymaz); `WorldWalk` çarpışması değişmez.
10. **Zemin örtüsü tamamen çarpışmasız** (taş öbeği dahil); `Ortu` sisteminin hücre, yoğunluk ve yol maskesi kuralları kullanılır.
11. **Etkileşimli, kırılan ya da hareketli parça** prosedürel kalır ya da model yalnız sabit gövdesi olur (kil gömlek, zincir, zamanatör, hırdavat rafları, çekmece, zil).
12. **Edirne:** `edirne_*` modelleri "Ocak 1453, karlı" istemli; 1444 saray sahnesine karlı ağaç ya da avlu duvarı konmaz.
13. **Dosyalar.** İzinli: `scripts/world/gmodel.gd`, `gmodel_esleme.gd`, `scripts/world/ist/gorsel_dil.gd`, sur kurucuları (`surlar.gd`, `sur_kule.gd`, `surlar_kapi.gd`, `eski_sur.gd`, `sur_oyun*.gd` yalnız görünüş kancası), `world1453.gd` (yalnız bake istisnası), ordugâh görünüşü (`level/camp_day.gd`, `level/camp.gd`, `level/night.gd` çadır, `level/dressing.gd` camp, `level/scenery.gd` camp, `scripts/world/ist/ordugah_yonetici.gd`, `ordugah_kit.gd`), `level/zemin.gd` (Ortu), iç mekân kurucuları (`level/otag_hall.gd`, `level/bureau.gd`, `level/edirne_yard.gd`, `level/edirne_palace.gd`, `chapter10a.gd` arşiv kurucusu, `chapter21o.gd`/`chapter21.gd` tünel görünüşü, `level/street2026.gd`, `level/hardware_store.gd`, `level/garage.gd`), yeni testler `tests/_mekan26/`.
    Yasak (G25b ve sonraki karakter işiyle çakışma; DÜZELTME 25): `scripts/npc/` tamamı, `ordugah_kisi.gd`, `assault.gd`, `night_army.gd`, `pose_crew.gd`, `siege_chaos.gd`, `hayat_yakin*.gd`, `fig_costume.gd`; Person/Soldier kuran satırlar, kişi tabloları ve `gderi_tip` satırları; `Dressing.auto`'nun `people`/`walkers` ayarı; `siege_field.gd`'de yalnız sur ve çadır yolu; `tests/run_tests.sh`'e yalnız ekleme. Oyuncu, eşya (`Items`) ve mini oyun dosyaları da bu görevin dışında.
14. **Yükleme bütçesi:** bölüm başına soğuk ve ılık yükleme ≤ +%15 (`tests/load_time.tscn -- --only=chapterX`, önce|sonra). Aşılırsa model sayısı ya da kopuk parça temizliği önbelleğe alınır; bütçe kanıtla rapora.
15. **Testler** DÜZELTME 23'teki komutlarla: denetim etiketi `denetim mekan26` (çıktıyı `docs/_kanit_mekan26/testler/`'e kopyala); mekân bölümleri (3, 4, 5, 8, 9, 10, 10a, 11, 12, 13, 14, 17, 20, 21, 21o, 22, 25, 26, 26o, 34o, 43o) ayrıca ×2; ZFIGHT modele kör olduğu için model yüzleri için ayrıca göz kontrolü karesi; ISTBOS başsız ölçülemezse rapora yaz; `perf_run.sh`'in yeniden yazdığı `docs/PERF.md` geri alınır.
16. **"Karakterle aynı karede" kanıtı** adlı kişilerle alınır (`--gderi=1`); figüranların çoğu bu tabanda henüz eski bebek.
17. **Kullanılmayan seri modeller** (DÜZELTME 2: `cadir_can, cadir_koni, otag, sahi_top, siper, sundurma, silah_sehpa, barut_fici, gulle_yigini, okuz_arabasi, el_arabasi, kusatma_kulesi, mancinik, merdiven, sancak, kazan, fici, sandik, tezgah`) ordugâh ve sur önünde kareyle uygunsa kullanılır. `hayvan` ve `silah` kategorileri bu görevin dışında (karakter ve kavrama işi ayrı yardımcıda).

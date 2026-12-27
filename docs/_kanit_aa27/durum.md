# G27 durum: SÜRÜYOR

## İş bölümü (aynı dalda iki oturum çalışıyor; çakışmasın diye)
- Oturum `…RAjzxN45…` (bu satırı yazan): Faz 0'ın ilk iki işi (boy/en, silahların parmakla kavranması) ve eşya–el
  maddeleri: kalkanın içinden geçen kol (4), T-poz okçu (6), eşyaların ele bağlanması (kalkan, yay, kılıç, mızrak, meşale,
  balta; sırtında kalkanı olan sipahi), Büro eşyaları (bayrak, elma, kitap, tüy kalem, kürek), Bölüm 17 havadaki kare.
- Oturum `…RAjzxK6P…`: sahne başına ya hep ya hiç (a8c6d7d2). Öbür maddeleri (gece dolgu ışığı, oturma/diz çökme gömülmesi,
  pelerin/etek, yatma pozu, çekiç kolu, baş göçmesi, renk/yüz çeşidi, kontur, Büro dinlenme pozu) üstlenen oturum burada
  adını yazsın; yazılmamışsa bu oturum sırayla devam eder.

## Faz 0
1. Boy ve en — YAPILDI (`g_deri.gd` `model_olcu`, `_kur`, `_en_uygula`, `_omuz_genislet`):
   - Boy: şapkasız kafa tepesi (92 model ölçüldü: Tripo modelleri en üst nokta 1 birim; şapkasızlarda tepe/Head 1,19–1,23,
     şapkalıda börk 1,39, kavuk 1,37, fes 1,25; şapkalıda tepe = Head × 1,215, çocuk 1,28) = bebeğin kafa tepesi
     (baş pivotu + 0,212). Çocuk ve kısa adlıda bebeğin kendi baş pivotu (aynı kural).
   - En: Hip'ten yukarı gövde ve kollar ağda yatayda (etekle aynı tek geçiş ve önbellek `_etek_ag`); omuz eklemi gövdeyle
     dışa (poz konumu; IK omuz noktası güncel). Baş ve bacak değişmez. Çarpan: yetişkin erkek 1,15, kadın/çocuk 1,08.
   - Kareler: `kare/faz0/olcek_*` (önce: `GDERI_OLCEK0=1`).
2. Silahların kavranması — YAPILDI, kareler alınıyor (`scripts/npc/kavrama.gd`, `g_deri.gd` `_kavrama`):
   - Parmak kemikleri `_yazilan` dışında; rahat el `_kur`'da bir kez; güç tutuşu açıları kabza yarıçapından (parmak
     silindire eklem eklem sarılır), başparmak karşıt; tutuş değişince bir kez yazılır.
   - El kabzaya gider (KARAR 1): avuç ortası (L_|R_Avuc) kabza yüzeyinde, boğum hattı kabza ekseninde, parmak yönü ön
     kolun izdüşümü. Uzun sapta (mızrak, haç, değnek) dirsek bükük rahat tutuş noktası, dirsek geride.
   - Kalibrasyon tablosu `Kavrama.TABLO` (eşyanın kendi uzayında; oyun boyu ve gerçek boy ayrı sütun).
   - Yay, balta, meşale bebekte ön kola koşut: modelde dinlenmede üst ucu öne yatar (görsel; eşya pivotta).
   - Sipahi (sırtında kendi kalkanı): eldeki bebek kalkanı gizlenir.
   - Kareler: `kare/faz0/kavrama/*` (8 asker türü × dur/yürü/koş/dövüş; her sayfada üst sıra önce (G25b, parmaksız),
     alt sıra sonra; tam boy + el dört açı: üst, dış, ön, arka). Avuç–kabza: 8/8 türde 1,4 cm (avuç yarı kalınlığı).
3. Öbür G25b maddeleri (bu oturum):
   - Gerilmiş kol (1): uzama kemik ölçeğiyle değil konumla (kalınlaşmaz), en çok %18.
   - Baş göçmesi (2): modelde baş eğilmesi 0,55 rad ile sınırlı (bakış dönüşü serbest).
   - Kürek sapı (2): iki elli aletler (kürek, süpürge, tokmak, kepçe, manivela) iki elde kavranır.
   - Yere gömülme (3): çökme işlerinde yazım sonrası diz/ayak/kalça zemin denetimi; gömülen model kalkar.
   - Kalkanın içinden geçen kol (4): el tutamakta, kalkanın arkasında (2,5 cm parmak boşluğu).
   - T-poz okçu (6): "dead" pozunun dik pişirilmesi (test sahnesi kusuru); kalabalık karesi ölüyü oyundaki gibi yatırır.
   - Kimlik/dönem (5, 9, 12, 14): rehber, 12 yaşındaki Mehmed, azap için yeni modeller (rehber_2187b, sehzade2, azap2)
     pakette yok: bu kişiler eski bebekte ("model bekleniyor"); 31o çocuğu osm_cocuk tipi (gelene dek eski).
   - Bölüm 17 Edirne (9): sahnede modelsiz adlı (Mehmed: sehzade2 bekleniyor) → ya hep ya hiç ile sahne eski bebekte.
   - Gece (11): gece sahnesinde (güneş enerjisi × aşağı bakış < 0,35 ve ortam < 0,9) model dokusu hafif ışır.
   - Büro: konukların A-pozu (bebeğin kol dinlenme açıklığı aktarımda geri alınır); simge eşyalar avuç içinde,
     parmaklar kapalı; sipahinin elindeki ikinci kalkan kaldırıldı.
   - Testler (ara): el_esya olcum=136 hata=0; ayak_kayma hata=0.
   - Çömelme/eğilme (test koşusunda KAVRAMAAUDIT is=crouch, bölüm 20/26): `_zemin_tut` modeli kol IK'sından sonra
     kaldırınca el 11–18 cm kabzanın üstünde kalıyordu; kalkıştan sonra eşya tutan kol yeniden çözülür (`_kol_yeniden`).
     Ölçüm: el–hedef 0,000 m, avuç 0, uç ≤ 0,4 cm. Kareler `kare/faz0/kavrama/kavrama_*_{crouch,lean_down}_sonra.jpg`.

4. Paket (wip/gkadro-paket d56a2754, Faz 0 sırasında geldi) eşlendi:
   - Yeniden çizilenler kendiliğinden (YENISI): rehber_2187b, sehzade2, azap2; osm_cocuk (31o, 34o).
   - Adlılar: Galata (balıkçı, şarapçı Spinola, noter, toptancı → galata_*; kaptan Morosini → latin_kaptan_c, brigantin
     kaptanı ve Trevisano → latin_kaptan_v), Büro memurları (Rıza/Asır, Cemal, Sabri, Hatice, Nuran → buro_*), Bizans
     memuru → biz_saray_1, Hikmet → hikmet (Hikmet sınıfı ve SPK_HIKMET).
   - Tipler: osm_ulema, biz_saray (1, 2), latin_kaptan (c, v), latin_halk (1, 2), osm_vezir (vezir, vezir2).
   - Boy: alçak başlıklı yeni modeller `SAPKALI_MODEL` (oranla seçilemeyen); çocuk modelleri yetişkin hedefinin 0,8'i
     (`COCUK_BOY`; bebeğin çocuğu yetişkin boyunda, yalnız başı iri: sehzade2 ve osm_cocuk 1,47 m, yetişkin 1,79 m).
   - Sonuç: 27 Galata ve 3/13/17 Büro artık tek üslupta modelli (ya hep ya hiç geri almıyor; yalnız "bilerek" Hitler
     ve 17'de çocuk Vlad eski). 1, 3, 10g, 13, 17, 27, 31o, 34o PASS (GDERI=1).
   - Kareler `kare/faz0/paket/paket_*` (bebek ve kapı yanında, göz hizası ve çapraz).

## Faz A (sürüyor; kod tamam, test koşusu bekleniyor)
- Parmaklar: rahat el (`_kur`'da bir kez), kavrama pozu tutuş değişince bir kez; parmak/avuç kemikleri `_yazilan` dışında.
- Sarma: 2B ön kestirim + 3B ileri kinematikle uydurma (parmak ucu silindir yüzeyinde); başparmak karşıt.
- KAVRAMAAUDIT (avuç ≤ 1,5 cm, uç ≤ 1 cm; yalnız tam aktarılan, yakın, görünür, erim içindeki el) + `run_tests.sh` süzgeci.
- Kalibrasyon: `Kavrama.TABLO` (eşya uzayı) ve `Kavrama.MODEL` (PCA ile model ekseni, uç/yan ipucu ya da kendiliğinden
  baş yanı); profil aracı `tests/_model/silah_profil`.
- Eksen doğrulaması: zırhlı (muhafız, sipahi), etekli (yeniçeri, papaz), çocuk, kadın, işçi (sol el) — `kare/faza/`.
- Başarım: yakın 30 kişi aktarım +%15, kurulum (sıcak önbellek) ≈ aynı; KUMOLCUM 250: 3,89 → 3,85 ms.

## Faz B (sürüyor)
- Düellocu: `duelist.gd` iki meta satırı (esya_tur, esya_kok) + taraf tipi satırı (KARAR 8). Model kılıç/spathion/kalkan,
  düşen silah modeliyle düşer, el bırakır (parmaklar açılır). Arena (Osmanlı tarafı) kareleri `kare/fazb/arena_osm_*`;
  arena autotest PASS, KAVRAMAAUDIT 0.
- Pişmiş kalabalık: model silahlar doku renginde pişer; sırtta kalkanlıda el kalkanı pişmez; kareler `kare/fazb/kalabalik_*`.

- Dövüş kareleri: bölüm 20 (oyuncunun gerçek bakışı + en yakın modelli silahlı kişinin yakın planı) `kare/fazb/ch20_*`;
  arena ile 9 kare. `tests/_karakter/dovus_kare` artık bölüm sahnesinde de çeker (sahne=, ad=).
- Eklem kalitesi: çömelme, bağdaş, oturma kareleri `kare/fazb/eklem_*`; dirsek ve dizde çökme, incelme yok.

## Faz C (sürüyor)
- İş aletleri (çekiç, tokmak, balta, satır, bıçak, kazma, fırça): tek el güç tutuşu ve gerçek model; iki elli aletler.
- Kanca (kandil, buhurdan, kova), el feneri, düz (Rig.hold_item belgeleri). el_esya 136/0.
- Kucak (Person.carry: çuval, sepet, sandık, fıçı, toprak sepeti): model eli yükün yanında, avuç içe, boğum hattı dikey;
  yükün yanı dikey silindir (yuvarlakta yükün yarıçapı, düz yanlıda 0,5 m: parmak yüzeye girmez). Omuz yükü (kalas) ve
  sini bebeğin avucunda. Ölçüm: avuç 0, uç ≤ 0,2 cm. Kareler `kare/fazc/kucak_*` (5 yük, dur + yürü).
- Çimdik (Rig.hold_item ince yaprak: form, mektup, tezkire; en ince yanı < 1,2 cm): başparmak ile işaretin uçları
  yaprağın iki yüzünde, bebeğin avucuna en yakın kenarda; öbür parmaklar avuca kıvrık; poz model başına bir kez ileri
  kinematikle. Ölçüm: çimdik noktası ≤ 1,05 cm, uçlar yüzde ≤ 0,5 cm. Kareler `kare/fazc/cimdik_*` (okurken, gösterirken,
  mühürlü mektup).
- KAVRAMAAUDIT düzeltmesi: yalnız son aktarımda yazılmış kabza, o aktarımın iskelet dönüşümüyle ölçülür (iki kare eski
  kabza ışınlanan kişide metrelerce sahte fark veriyordu: 3, 7 byz, 17, 19 ship_ok).

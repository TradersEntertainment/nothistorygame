**BU GÖREV ONAYLIDIR. Onay ya da soru beklemeden HEMEN başla, sonuna kadar kendi başına çalış, bitince rapor ver. Kimseye soru sorma; takılırsan bulduğunu rapora yaz ve en iyi kararla devam et. Dal oluşturmak, her adımda kaydetmek ve yalnız kendi dalına (`wip/yuz31c`) göndermek önceden onaylıdır.**

# G31c (Opus): Yüz düzeltmesi ikinci tur — göz kapağı, dişler, İmparator'un ağzı, Tolga'nın çizgileri, ifadeler

Depo: `TradersEntertainment/nothistorygame`. Taban: **`wip/yuz31c-taban`** (= G31b'nin bitmiş dalı `wip/yuz31b` cce1976a3 + bu yazı `docs/_ajan/gorev/G31c_yuz.md`). Dal: `wip/yuz31c`.
Önce G31b'nin raporunu ve durumunu oku: `docs/_kanit_yuz31b/rapor.md`, `durum.md`, `test/`. Araçlar `tools/yuz/` (yuz.py, tasma_denetim.py, kapak_denetim.py, cene_ayar.py, sarim.py, sayfa.py, veri.py), oyun tarafı `scripts/npc/g_deri_yuz.gd`, `g_deri_yuz_veri.gd`, test `tests/_karakter/yuz_denetim.gd`, `ifade_sayfa.gd`, `sahip.gd`. G31b'nin yöntemi korunur; yalnız aşağıdaki kusurlar düzelir.

## Neden
Sahibi: "konuşurlarken ağızları oynamıyor", "yüz ifadeleri de yok", "bu adam hep sırıtıyor, herkesin ortama göre surat ifadesi olmalı". G31b ağız içini ve nötr yüzleri getirdi ama danışmanın (Fable) tam boy incelemesi ve benim incelemem: **sahibine gösterilemez, birleştirilemez.**

## Düzeltilecekler (öncelik sırasıyla; her biri ölçüt + kare)
1. **Göz kırpma kapağı "oyulmuş göz" gibi.** giustiniani2'de kapalı kapak koyu kahve-bordo, keskin kenarlı düz oval (`kare/sahip_08_goz_kirpma.jpg` 3. ve 6., `sahip_10` goz_kirp, `once_sonra/giustiniani2_kirp.jpg`); tolga2'de gri-bej yama, alt kenarı koyu çizgili, 3/4'te göz çukurunda asılı plaka (`sahip_09`, `tolga2_kirp.jpg`). Fatih ve niko2'de kırpma yok (örtü ölçütü).
   - Kapak rengi/UV'si göz çukurundan değil, kaş altı–üst kapak derisinden ve elmacık teninden örneklenir (dokuya boyalı gölgeyi almaz); gerekirse köşe rengiyle (COLOR_0) tene düzeltilir.
   - Ölçüt: kapalı kapak ortalaması ile kapağın 1 cm üstündeki ve yanağın teni arasında ΔE ≤ 6, L farkı ≤ 8; kapak kenarında 2 köşe sırası çevre deriye karışır (kenar kontrastı ≤ %10); kirpik çizgisi ince (oyun içi 1600×900'de ≤ 1–2 px), koyu.
   - 3/4'te şakak ucu kısa kalmasın; kapak gözün içine girmesin, önünde asılı durmasın (YUZTASMA kapak pozları 0).
   - Fatih ve niko2 (önemli 20): kırpma açılır (silüet düzeltmesi kapağı geri itmesin: uzak gözün dış köşesinde silüet payı ayrı ele alınır). Tutmayan modelde kırpma KAPALI kalır ve rapora yazılır (yarım kapak asla).
2. **İmparator'un ağzı yanlış yerde** (`sahip_07_uzgun_imparator.jpg`, `once_sonra/imparator_agiz.jpg`): açıklık burnun hemen altında, bıyığın üstünde, minik; iki yanında bıyığa uzanan siyah "kedi bıyığı" çizgileri. Nirengi dokudaki dudak çizgisine iner (≈ 0,10–0,15 ipd aşağı; bıyık altı elle nirengi), açıklık genişliği dudak genişliğinin ≥ %70'i; ek üçgenler konturda siyah çizgi üretmez (madde 4). Önemli 20'nin hepsinde aynı kontrol (bıyıklı/sakallı: gözle, kare).
3. **Diş bandı saf beyaz düz çubuk** (`sahip_02`, `sahip_03`, `sahip_05`, `sahip_06`, `sahip_07`): renk en çok #cfc4b0 (kirli beyaz), uçlara doğru %40 koyulaşır, üstte dudak gölgesi; alt kenar kavisli (≥ 5 parça), genişlik açıklığın ≤ %60'ı, köşeleri yuvarlak. KUTU YASAĞI.
4. **Yüzde siyah çizgiler:**
   - tolga2 (`sahip_04_konusma_tolga.jpg`): burun kanadından dudağa zikzak siyah çizgi, şakakta ikinci çizgi; 4. ve 6. karede ağız içinde siyah üçgen.
   - Hikmet (`sahip_01`): bıyık kenarında kalın siyah kontur, gözlük parçalı siyah bloklar.
   - İmparator: ağız yanında çizgiler.
   - Neden: oyunun dış konturu (`g_deri.gd` ~1202: `Props.outlines` açıkken `next_pass` CULL_FRONT + grow `OUTLINE_WIDTH/ölçek`) yüzün iç girintilerinde (burun kanadı, bıyık altı, ağız cebi) ön yüze taşıyor. Çözüm yüz bölgesinde: kafa kemiği (Head/Jaw/Agiz/Kapak/Kas) ağırlıklı köşelerde kontur genişliği 0 (köşe renginin alfa sınıfı ya da ayrı yüzey/maske ile; kontur malzemesi `g_deri.gd`'de tek yerde kurulur: değişiklik yalnız orada, gövde/silüet konturu aynı kalır). Ağız cebinin köşe sırası içe çekilir (cep konturda görünmez).
   - Ölçüt: oyun içi gündüz karesinde (kontur AÇIK, kalite yüksek) yüzde siyah çizgi/leke yok; silüet konturu yerinde.
5. **Konuşma açıklığı tutarsız** (rapor: %0,3–0,88, hedef %0,8–1,2): dar ağızlı modellerde (giustiniani2, imparator) konuşma genliği model başına ölçeklenir (`g_deri_yuz_veri.gd`'de model başına konuşma çarpanı ya da dudak sınırı 0,45 → 0,6; kapalı ağız pozlarında YUZTASMA 0 kalmak şartıyla). Hedef: önemli 20'nin hepsinde konuşma ortalaması %0,8–1,2.
6. **İfadeler okunmuyor** (`sahip_09`, `sahip_10`): gülümse/üzgün/alay nötrden ayırt edilemiyor; gülümse/alay yanakta ince koyu çizik üretiyor; kas_kalk'ta sol kaşta koyu çentik; `sahip_05` kızgın ile `sahip_06` mutlu ayrışmıyor.
   - Ölçüt: dudak köşesi kayması ≥ 0,06 ipd (gülümse yukarı + yana, üzgün aşağı), kaş iç ucu ≥ 0,05 ipd (üzgün yukarı-içe, kızgın aşağı-içe); yanak/kaşta koyu çizik/çentik yok (deri ağırlıkları yumuşatılır).
   - Kanıt: aynı repliğin kızgın / mutlu / üzgün hâli yan yana, sahibin "ortama göre surat ifadesi" isteği: 3 kişi × 3 duygu, oyun içi 1600×900.
7. **Gece:** diş bandı karanlıkta kendinden ışıklı beyaz çizgi (`sahip_gece/gece_07_uzgun_imparator.jpg`): yüz eki köşelerinde gece emisyonu 0 (gece dolgusu `g_deri.gd` ~1196: dokuya EMISSION_OP_MULTIPLY; ek köşeler dokunun beyaz noktasını örnekliyorsa o yüzden; düzelt), ağız içi tamamen siyah değil koyu kırmızı-kahve kalır.
8. **YUZTASMA:** büyük kalan 6 model (arkeolog_3024 176, s1977_kadin 92, ece 88, rehber_2187b 35, tuccar 28, fesli_efendi 25) → 0 (elle nirengi ya da `YUZ_DUZ_IT`); küçük 40 model (1–6 px) → 0 hedef, en çok 2 px.

## Kanıt (`docs/_kanit_yuz31c/kare/`, tam boy)
- `sahip_01..10` G31b ile AYNI açı ve replikle yeniden (önce = G31b kareleri yan yana), gündüz kontur açık + gece.
- Kırpma: önemli 20'nin her biri, kapalı kapak önden ve 3/4 (sayfa).
- İfade sayfaları: önemli 20, 10 poz × 2 açı.
- Duygu karşılaştırması: 3 kişi × kızgın/mutlu/üzgün aynı replik.

## Testler
- YUZTEST PASS hata=0; YUZTASMA (bütün modeller, bütün pozlar); kapak ölçütleri (ΔE, L, kenar) otomatik + `test/kapak.txt`.
- Parse PASS; yüzlü bölümler GDERI=1 ×1: 3, 12, 13, 20, 26, 26o, 30o, 31o, 9, 6 (bütün çeşitler değil, varsayılan + `=next`); denetim 0.
- Başarım: konuşmalı bir bölümde kare süresi önce|sonra.

## Kurallar
- GÖRSEL İNDİRİM YASAK; KUTU YASAĞI; HAVADA/TAŞAN geometri yok; TEK GÖRSEL DİL.
- **Yasaklar:** oturum, zamanlayıcı, bildirim ve ajan açma araçları; Tripo ya da başka model üretim isteği; ses üretimi; PR; `pkill`/`killall` (yalnız `kill <pid>`); `main`'e ya da başka dala gönderim; görev dışı dosya düzenleme; izin istemi doğuran komutlar; `.git/` ya da `.gitignore` yazma; `git config`; `git clean`; `sudo` (apt-get dışında); `rm/mv/cp -r` hedefinde kabuk değişkeni; `bash -c` ve `until`/`while`-`sleep` döngüleri; denetim susturma, ölçüt gevşetme.
- Dokunulabilir: `tools/yuz/*`, `assets/models/g/**` içindeki yüzlü GLB'ler (araç çıktısı), `scripts/npc/g_deri_yuz.gd`, `g_deri_yuz_veri.gd`, `g_deri.gd` (YALNIZ kontur ve gece emisyonu malzeme satırları), `tests/_karakter/*yuz*`, `ifade_sayfa.gd`, `sahip.gd`, `docs/_kanit_yuz31c/`. Konuşma/ifade seçim kodu (`rig.mood`, replik etiketleri) değişmez.
- Uzun koşuları arka planda başlatıp turunu bitirme; çalışma ağacında tam paket/koşu sürerken düzenleme yapma (QA dersi).

## Fazlar (`docs/_kanit_yuz31c/durum.md`'de `## Faz X: TAMAM`, kaydet ve gönder)
- A: madde 1 (kapak) + 7 (gece) — önemli 20 + bütün kadro; ölçütler.
- B: madde 2, 3, 4 (İmparator, dişler, kontur çizgileri).
- C: madde 5, 6, 8 (konuşma genliği, ifadeler, YUZTASMA).
- D: kanıt, testler, rapor (`docs/_kanit_yuz31c/rapor.md`: hedef tablosu, model tablosu, hâlâ kötü olanlar). Bitince durum.md İLK satırı `# G31c durum: BİTTİ`.

## Süre
1 gün.

## DÜZELTMELER (danışman incelemesi, kod okuması; yukarıdakilerle çelişirse bunlar geçerli)

1. **Kontur yolu:** kontur `scripts/npc/g_deri.gd:1202-1211`'de `StandardMaterial3D` (`CULL_FRONT`, `grow_amount = OUTLINE_WIDTH/sc`); `grow` tek değer, köşe başına 0 yapılamaz. Kontur geçişi `ShaderMaterial`'a çevrilir: `VERTEX += NORMAL * buyume * maske` (örnek: `assets/shaders/giysi_kumas_hat.gdshader:4-11`, `kumas.gd:76-80`). Yeni `.gdshader` dosyası izinli (`assets/shaders/g_deri_kontur.gdshader`). Ayrı yüzey ya da ayrı MeshInstance YOK (çizim çağrısı artar, sınırda kontur kesilir).
2. **Maske silüeti bozmasın:** Head ağırlığı saç, şapka, kulak ve çene silüetini de kapsar. Maske araçta nirengiyle sınırlı ön yüz bölgesi (kaş–çene, elmacık içi) ve kenarda 2–3 köşe sırasında yumuşak geçiş.
3. **Maske kanalı:** G31b'de COLOR_0 alfası sınıf etiketi (250–254 ek, 255 deri). Sürekli maske için alfada ayrı aralık (örn. 0–200 = kontur genişlik oranı, 250–254 = 0, 255 = tam). Alfayı okuyan araç ve denetimler (`kapak_denetim.py`, `tasma_denetim.py`, `yuz_denetim.gd`) bundan etkilenmediği sınanır.
4. **Gecede kontur zaten yok** (`g_deri.gd:1202`: `not mm.emission_enabled`): kontur ölçütü yalnız gündüz karesinde.
5. **Gece emisyonu köşe rengini görmez** (`g_deri.gd:1196-1201`: emisyon = albedo dokusu × 0,32; COLOR_0 yalnız albedoyu çarpar). Yol: araç TEXCOORD_1 (UV2) yazar (deri ve kapak = UV, diş/cep/kirpik = dokunun en koyu noktası), `g_deri.gd`'de `emission_on_uv2 = true`; içe aktarmada UV2'nin korunduğu sınanır. Kapak tenle aynı emisyonu alır (kırpmada karanlık leke olmaz); diş bandı gecede ışımaz.
6. **Konuşma çarpanı:** ağız değeri `lip_sync.gd:50-54` → `person.gd:873` (ikisi dokunulmaz). Çarpan `g_deri_yuz.gd` `_uygula`'da toplam çene sınırından önce, 1'e kırpılarak; değerler `g_deri_yuz_veri.gd`'de. Hem dudak sınırı (araçta `yuz.py`, `cene_ayar.py` ve YUZTEST aralıkları: 0,45 → 0,6) hem çarpan (≈ 1,5) birlikte; YUZTASMA açık pozlarda da 0. Tutmayan modelde sınır 0,45'te kalır, raporda.
7. **Konuşma ölçütü:** yalnız sesli karelerin (lipsync > 0,05) ortalaması; autotest'te `LipSync` −1 (`lip_sync.gd:21`), ölçüm `sahip.gd` ile gerçek sesle.
8. **Kapak ΔE ölçüsü kusuru yakalamıyor:** kötü görünen giustiniani2 3,1/2,9, tolga2 1,2/2,8 (`test/kapak.txt:63,138`) şimdiden ≤ 6. Yeni ΔE ÇİZİLMİŞ karede (motor içi, gündüz ve gece), elmacık ve kapak üstü başvuru noktalarına göre; "1 cm" ipd cinsinden. COLOR_0 yalnız koyultur: doku noktası hedeften açık seçilir.
9. **Fatih ve niko2 ayrı:** fatih örtü 0,67/0,90 (eşik 0,70; `kapak.txt:52`), tek göz silüet düzeltmesi; niko2 örtü 0,44/0,50, kavis −0,002 (`kapak.txt:102`), dinlenme konumu sorunu.
10. **İmparator:** `perde_kayma=0.076` (sınır 0,08; `yuzaudit.txt:74`); nirengi inince araç yeniden koşar, kayma sınırı gevşetilmez.
11. **Eksik testler:** yüz maskesinde koyu piksel sayımı (kontur açık/kapalı) ve silüet kontur pikselinin korunması (otomatik); gece kapalı kapak ve konuşma karesi; çizim çağrısı önce/sonra; `GDERI=0` koşuları (1, 3, 9, 13, 26); diş bandı olmayan 34 modelde (niko2, yakovos, cavus, grant, karaca_bey, notaras dahil) madde 3 uygulanmaz, ama ağız içi rengi ve gece kuralı uygulanır.

## KARARLARIM (en son söz bunlardır)
1. Kontur: gölgelendirici + alfa maskesi (DÜZELTME 1–3).
2. Gece: UV2 + `emission_on_uv2` (DÜZELTME 5).
3. Konuşma: dudak sınırı 0,6 + model başına çarpan; ölçü sesli karelerden (DÜZELTME 6–7).

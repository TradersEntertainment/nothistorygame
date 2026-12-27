**BU GÖREV ONAYLIDIR. Onay ya da soru beklemeden HEMEN başla, sonuna kadar kendi başına çalış, bitince rapor ver. Kimseye soru sorma; takılırsan bulduğunu rapora yaz ve en iyi kararla devam et. Dal oluşturmak, her adımda kaydetmek ve yalnız kendi dalına (`wip/yuz31b`) göndermek önceden onaylıdır.**

# G31b (Opus): Karakter yüzleri — görünüş düzeltmesi (ağız içi, açıklık, göz kapağı) + nötr yüzlü yeni modeller

Depo: `TradersEntertainment/nothistorygame` (yerelde klonla). Taban: **`wip/yuz31b-taban` = d2ea92756**. Bu dal şunların birleşimi:
- G31'in bitmiş işi (`wip/yuz31` ffece3fc7: `tools/yuz/`, `scripts/npc/g_deri_yuz*.gd`, `yuz_duygu.gd`, `tests/_yuz31/`, `docs/_kanit_yuz31/`);
- 0.99.137 adayı (`wip/aa27fix` 4aa8684a1):
  - tüfek, top eli;
  - kadro9 (5 yeni adlı: rizzo, sorucu_aga, ulak, usta_mahmud, venedik_terzi);
  - nötr yüzlü `giustiniani2`, `niko2`, `tolga2` (`g_deri_esleme.gd` `YENISI`);
  - Tolga kılık eşlemesi (`_tolga_ad`).

Kendi dalın: `wip/yuz31b` (tabandan aç, yalnız buraya gönder). Godot 4.4.1'i kendin kur (başsız; `--import`, sonra `res://tests/parse_check.tscn`). Python + numpy + scipy + PIL kur (pip). İçe aktarmada bellek: G31 raporundaki yol (ses ve belge klasörleri geçici `.gdignore`; kayda girmez).

## Neden
Sahibi (2 Aralık): "konuşurlarken ağızları oynamıyor", "yüz ifadeleri de yok", "bu adam hep sırıtıyor, herkesin ortama göre surat ifadesi olmalı".

G31 kemik yöntemini kurdu, çalışıyor: Jaw, Agiz_R/L, Kas_R/L, Kapak_R/L; ağız ses × hece ritmi; duygu tablosu; YUZTEST PASS. Ama `docs/_kanit_yuz31/kare/sahip_*` sahibine gösterilemedi. Danışman tam boy inceledi:

1. **Ağız içi zifiri siyah, köşeli bir delik.**
   - Görülen yerler: sahip_01 Hikmet 1–6, sahip_03 Giustiniani 1–2, sahip_10 2. kare. Kesik bir delik gibi okunuyor, ağız gibi değil.
   - 3/4 bakışta perde yüz silüetinin DIŞINA taşıyor (sahip_10 2. satır 2–3: yanaktan siyah üçgen çıkıyor).
2. **Açıklık fazla.** Konuşmada 1. karede ağız yüzün üçte biri (kauçuk yüz).
3. **Göz kırpma kapağı düz, ten renkli yama.**
   - sahip_10 9. kare.
   - sahip_01 6. karede gözlük camının içinde iki düz kare.
   - Badem biçimi düzeltmesi yetmedi: yakın planda yama olduğu seçiliyor.
4. **Boyalı sırıtma.** Nötr yüzlü yeniler (`giustiniani2`, `niko2`, `tolga2`) G31'den sonra geldi; yüz kemikleri yok. Oyunda eşleme hazır (`YENISI`); kemikler senden.

## Hedef
1. **Ağız içi** (`tools/yuz/yuz.py` perde + doku/köşe rengi):
   - Düz siyah yok. İç renk koyu kırmızı-kahve (≈ #3a1410); dudağa doğru yumuşak geçiş; derinlikte koyulaşır.
   - Açılınca üst dudağın hemen altında ince kırık beyaz üst diş bandı (≈ #d8cfc0, açıklığın ~1/4'ü). Yalnız tam açıkta ve önden belirgin; yan bakışta görünmez.
   - Perdenin bütün köşeleri dudak yarığının İÇİNDE kalır. Önden, 3/4 ve profilde yüz silüeti dışına taşma 0.
   - **Yeni denetim:** `tests/_yuz31/` ifade sayfası 3 açıda maske ölçer. `YUZTASMA model=… piksel=0`; bütün modellerde 0.
2. **Açıklık:** konuşmada çene inişi ortalama boyun %0,8–1,2'si, en çok %1,5 (bugün %2). Ağız yüksekliği dudak genişliğinin en çok ~%45'i. Duygu etkileri (gulumse, uzgun, alay) ölçülü kalır.
3. **Göz kapağı:**
   - Kapak, göz küresinin eğrisine oturan kavisli şerit: en az 4×2 köşe, ortası öne bombeli.
   - Rengi tek düz ton DEĞİL. Göz üstü derinin dokusunu taşır: kapak köşelerine göz üstü bölgenin UV'leri verilir, doku aynen görünür.
   - Kapalıyken alt kenarda ince koyu kirpik çizgisi; göz bir yarık gibi görünür.
   - Gözlüklü modellerde kapak camın ARKASINDA, çerçevenin içinde kalır; camın önünde kare olmaz.
   - `kapak_denetim.py` ölçütü aynı kalır (kapalıyken göz kutusunun ≥ %70'i örtülü). Kapakları daha önce reddedilen 27 model yeniden denenir.
4. **Yeni modeller:**
   - `giustiniani2`, `niko2`, `tolga2`'yi araçtan geçir; önemli kişi oldukları için elle nirengi `olcu.json` "elle". YUZTEST'e girerler.
   - Boyalı sınırı (`g_deri_yuz.gd` `boyali`) bu üçüne UYGULANMAZ: tam ifade.
   - Eşleme değişmez (`YENISI` hazır).
   - Paket dalında (`wip/gkadro-paket`) her fazın başında yeni `<ad>2` gelirse onları da al (sahibi kredi verirse kalan 27 gelecek).
5. **Bıyık altı ağız çizgisi:** G31 raporunda adı geçen otomatik nirengililer (`cemil`, `ceneviz_tuccar`, `cengiz`, `yakovos`, `isidoros`) ve önemli 20'nin hepsi yeniden gözle denetlenir; gerekirse elle nirengi.

## Dışında
- Gövde iskeleti, animasyonlar, kavrama, el/kol modelleri, eşyalar, mekânlar, evler: dokunma.
- `g_deri_esleme.gd`, `g_deri.gd` `EN_*`/`BOY_*`/`ASKER_MODEL` sabitleri, `player.gd`, `handgun.gd`, `cannon_crew.gd`: dokunma.
- Seslendirme dosyaları değişmez; yeni ses yok. Replik metni ve denge değişmez. Hitler eski bebek (bilerek).
- Tripo ya da başka model üretimi YASAK (gerekirse `docs/_kanit_yuz31b/model_iste.md`).

## Kanıt (tam boy kareler, `docs/_kanit_yuz31b/kare/`)
- **Önce | sonra, yakın** (yüz ekranın yarısı; önden + 3/4 + profil):
  - ağız tam açık;
  - konuşma 6 karelik dizi;
  - kırpma (açık | yarı | kapalı);
  - gözlüklü bir model (hikmet) kapalı göz.
  - Modeller: giustiniani2, tolga2, niko2, hikmet, fatih, imparator, nihat, ve boyalı sırıtması olan bir eski model (sınırlı genlikte nasıl göründüğü).
- Motor içi ifade sayfaları (önemli 20 + hepsi montaj), yeni kapak ve ağızla.
- **`sahip_01..10`: G31'in 10 karesinin aynısı, yeni hâliyle.**
  - Giustiniani, Tolga ve Niko → `giustiniani2`, `tolga2`, `niko2`.
  - Oyun içi xvfb, gerçek ses, 1600×900 tam boy.
  - Her kare danışman gözüyle: düz siyah delik yok, silüet dışına taşma yok, kapak yama gibi değil.

## Testler
- Parse PASS. YUZTEST PASS (bütün modeller) + yeni YUZTASMA 0.
- GDERI=1 ×1 bölümler: 0, 1, 3, 5, 9, 12, 13, 14, 17, 20, 21, 24, 26, 31o, 44b. GDERI=0 ile 1, 3, 9, 13, 26.
- Tam paket `tests/run_tests.sh` dört parça (GDERI=1): fail 0, denetim 0. Paralel yükte motor çökmesi olursa o parça tek başına yeniden.
- Başarım: 26 ve 13'te yüz güncellemesi ms/kare (G31: 0,37 ms) aşılmaz; çizim çağrısı değişmez.

## Kurallar
- GÖRSEL İNDİRİM YASAK; TEK GÖRSEL DİL; yüz gerçekçi kalır.
- **Yasaklar:**
  - oturum, zamanlayıcı, bildirim ve ajan açma araçları; Tripo ya da başka model üretimi; ses üretimi; PR;
  - `pkill`/`killall` (yalnız `kill <pid>`);
  - `main`'e ya da başka dala gönderim; görev dışı dosya düzenleme;
  - izin istemi doğuran komutlar; `.git/` ya da `.gitignore` yazma; `git config`; `git clean`; `sudo` (apt-get dışında); `rm/mv/cp -r` hedefinde kabuk değişkeni; `bash -c` ve `until`/`while`-`sleep` döngüleri;
  - denetim susturma, ölçüt gevşetme.
- Uzun koşuları arka planda başlatıp turunu bitirme: sonucu alana dek aynı turda kal ya da her fazın sonunda durum.md'ye yaz ve gönder.

## Fazlar (her biri `docs/_kanit_yuz31b/durum.md`'de `## Faz X: TAMAM`, kaydet ve gönder)
- **A:** ağız içi + açıklık + YUZTASMA denetimi; 7 modelde önce | sonra.
- **B:** göz kapağı (dokulu kavisli şerit, kirpik çizgisi, gözlük); reddedilen 27 yeniden; önce | sonra.
- **C:** üç yeni model + bıyık altı ve önemli 20 elle denetim; bütün kadro aracı; ifade sayfaları.
- **D:** `sahip_01..10` yeniden, testler, rapor. Bitince durum.md'nin İLK satırı `# G31b durum: BİTTİ`.

## Rapor (`docs/_kanit_yuz31b/rapor.md`)
Hedef tablosu; değişen araç adımları; model → yüz; testler; başarım; hâlâ kötü olanlar.

## Süre
1–1,5 gün (DÜZELTME 20).

## DÜZELTMELER (danışman incelemesi, kod okuması `origin/wip/yuz31`; yukarıdakilerle çelişirse bunlar geçerli)
1. **Taşmanın kökü:**
   - Perde köşeleri yalnız Head/Jaw ağırlıklı (`yuz.py:343-344`); `yaz_glb` onları pay dağıtımından dışlıyor (`yuz.py:484`). Dudak köşeleri ise `Agiz_R/L` ile ±0,18 ipd kayıyor (`g_deri_yuz.gd:26`).
   - sahip_10 2. satır 3. kare (`agiz_o`) yanağın üstüne taşıyor ama silüet içinde.
   - Düzeltme: perdenin üst sırası üst dudak yol köşesinin, alt sırası alt dudak kopyasının J/W'sini AYNEN kopyalar (Agiz dahil), sonra içe çekilir.
2. **YUZTASMA** Python'da: yeni `tools/yuz/tasma_denetim.py`, `ortak.cizdoku` üçgen kimliği tamponuyla (z-tamponlu).
   - Pozlar: `agiz_ac`, `agiz_o`, `agiz_e`, `agiz_ac` + `gulumse` / `uzgun` / `alay`, konuşma bileşimi (0,7 `agiz_ac` + 0,8 `agiz_o`).
   - Açılar: 0°, ±45°, ±90°.
   - Ölçüt (a): görünür perde/diş pikseli, izdüşürülmüş dudak açıklığı çokgeninin (+1 px) dışında = 0 (0°, ±45°).
   - Ölçüt (b): arka plana komşu perde/diş/kapak pikseli = 0 (bütün açılar).
   - Satır `YUZTASMA model=… piksel=N`; `test/yuztasma.txt`.
   - `yuz_denetim.gd`'ye ucuz eş denetim: her perde köşesi, 9 pozda kaynak dudak köşesinden ≤ 0,08 ipd.
3. **Ağız içi rengi:**
   - Bugün tek UV noktası (`koyu_uv`, `yuz.py:161-173`). Eşik `V > 30` ve en küçük V seçiliyor; `olcu.json`'da neredeyse hepsi `koyu = 30` (≈ #1e0000) → toon ışıkta siyah.
   - Yöntem: bütün ağa COLOR_0 (normalize ubyte; eski köşeler beyaz); gradyan, diş, kirpik köşe rengiyle. Doku dosyasına ve malzeme sayısına dokunma (ikinci malzeme = ek çizim çağrısı; atlasa boyamak JPEG'i bozar).
4. **COLOR_0 tuzakları:**
   - Godot glTF içe aktarıcısının COLOR_0 ile `vertex_color_use_as_albedo`'yu açıp açmadığını İLK SAATTE tek modelle sına. Açılmıyorsa `g_deri.gd:1203` ve `ifade_sayfa.gd` malzeme kopyasında aç.
   - Köşe rengi doğrusal uzayda: #3a1410 sRGB'den çevrilir.
   - Sonuç = doku × renk:
     - ağız içi UV'si koyu kırmızı doku noktasında kalsın (hedef V 45–70);
     - diş için açık nötr doku noktası (9×9 düzgün, V ≥ 200, düşük doygunluk); yoksa o modelde diş bandı yok, rapora yaz.
   - Gece dolgusu (`g_deri.gd:1218-1223`, `GECE_DOLGU` 0,32): gece bölümünde bir kare kanıt.
5. **Geometri ve bütçe:**
   - Perde en az 3 sıra (derinlikte koyulaşır). Diş bandı ayrı şerit, üst sırayla aynı ağırlıkta.
   - Yeni üçgen bütçesi ≤ +160/model (bilinçli değişiklik). YUZAUDIT `ucgen_ek` basar ve denetler.
6. **"Köşeli delik":** dudak yolu 3–7 köşe (`dudak_yol`), açıklık yamuk. Yol kenarlarını böl (iki komşu üçgen ikiye) → en az 6 parça + mercek ağırlığı (bütçeye dahil).
7. **Açıklık, bilinçli ölçüt değişikliği:**
   - Tam açık = min(boyun %1,5'i, 0,45 × dudak genişliği). YUZTEST aralığı %1,2–1,6 (dar ağızda alt sınır %0,6; otomatikte ≥ %0,8).
   - `yuz.py:428` 0,02 → 0,015; `g_deri_yuz_veri.gd` `cene` ve `veri.py` açıklaması birlikte.
   - `yuz.py:425` 0,5 rad tavanına takılan modeller sessizce kırpılmaz, raporlanır.
   - Oran `olcu.json`'a yazılır.
8. **Jaw dönmeleri toplanıyor:** `agiz_ac` + `agiz_o` + `agiz_e` üst üste biner (`g_deri_yuz.gd:404`). `_uygula`'da toplam Jaw açısını `cene` ile sınırla.
9. **Konuşma ortalaması ölçüsü:** `konusma.tscn`'in bastığı 6 karelik `agiz_ac` ağırlıkları ortalaması × tam açık yüzdesi (Hikmet ≈ 0,56 × %1,5 ≈ %0,84). Konuşma kodu (`g_deri_yuz.gd:262-273`) değişmez.
10. **Gözlüklüler (hikmet vb.):** camın arkasında göz geometrisi yok (göz cama boyalı, tek opak malzeme).
    - `olcu.json` `"kapak_yok_elle"` ile kırpma KAPALI.
    - Kanıtta "hikmet kapalı göz" yerine "hikmet: camda kare yok".
11. **Kapak:**
    - 5 sütun × en az 3 sıra + kirpik sırası; orta sıra göz yüzeyinden ≥ 0,03 ipd önde. `kapak_denetim.py`'ye kavis ölçüsü.
    - Ortalama renk komşu göz üstü deriden ΔE ≤ 10.
    - UV'ler göz–kaş arası dar banttan önden izdüşümle (G31 denedi ve vazgeçti: `yuz.py:365-367`, 401). Bütün kapak köşeleri aynı UV adasında değilse ya da bant kaş/kirpik/çerçeveye değiyorsa tek tona düş, köşe rengiyle hafif gölge ver.
    - Kirpik doku değil: alt kenarda ince ek sıra, köşe rengi koyu.
    - Reddedilen 27 model için önce neden dökümü (yüzeyde değil / örtü düşük / miğfer), sonra düzeltme; geçmeyen kırpmasız kalır.
12. **Araç tabanı:**
    - `TABAN = "18036cdd9"` (`yuz.py:24`); tabanda olmayan model diskten okunur, ikinci koşuda "kaynak zaten yüzlü" (`yuz.py:48`).
    - `git_oku` kaynağı "dosyayı ekleyen kayıt"tan alsın (`git log --diff-filter=A -1 -- <yol>`).
13. **kadro9'un 5 modeli de yüzsüz:** `rizzo`, `sorucu_aga`, `ulak`, `usta_mahmud`, `venedik_terzi`. Faz C'ye ekle. YUZTEST verisi olmayanı hata saymıyor (`yuz_denetim.gd:54`): artık sayar. Beklenen satır `model=156 yuzlu=154` (gelen yeni `<ad>2`'lerle artar).
14. **Tolga'nın kılıkları:** `_tolga_ad` (`g_deri_esleme.gd`) dört model seçer; `YENISI` yalnız fesli `tolga`'yı çevirir. `tolga_fessiz`, `tolga_kaftan`, `tolga_pijama` boyalı kalır.
    - sahip_04/09 karesine hangi Tolga modeli olduğunu yazdır.
    - `model_iste.md`'nin başına bu üçü.
    - Raporda "hâlâ sırıtan Tolga sahneleri".
15. **Boyalı sınırı** `Veri.M[ad]["boyali"]`'den gelir (`g_deri_yuz.gd:129, 326`; kaynak `olcu.json`).
    - Üç yeni modelin kaydında `boyali` olmasın, `dogrulandi: true` (genlik 1,0).
    - `g_deri_yuz.gd`'ye ad istisnası yazma.
16. **Kanıt kökü:** `yuz.py:640` ve `kanit.sh` varsayılanı `docs/_kanit_yuz31`; parametre yap. İlk iş `docs/_kanit_yuz31b/.gdignore`.
17. **Açılar ve boyut:** `ifade_sayfa.gd`'ye `--aci=0,45,90 --kare=512`. `kanit.sh` ONEMLI listesinde giustiniani/niko/tolga → `<ad>2`. "Önce" kareleri GLB'ler değişmeden çekilsin (ya da `wip/yuz31` çıktısı).
18. **POZ tablosu iki yerde** (`g_deri_yuz.gd:24-34` ve `sayfa.py`): ikisi birlikte değişir; `yuz_denetim.gd` eşitliği denetler.
19. **Kare numaraları:** açıklık kusuru sahip_03 1. kare, sahip_01 5. kare (yaklaşık yüzün beşte biri).
20. **Süre ve test yedeği:** 1–1,5 gün. Tam paket bu kapta koşulamazsa `QUICK=1` + sayılan bölümler; paralel yükte çöken parça tek başına yeniden.

## KARARLARIM
1. Ağız içi, diş, kirpik COLOR_0 ile; doku dosyası ve malzeme sayısı aynı.
2. YUZTASMA Python'da (üçgen kimliği tamponu), iki ölçüt; perde köşeleri dudak köşelerinin ağırlıklarını kopyalar.
3. Tam açık = min(%1,5 boy, 0,45 × dudak genişliği); toplam Jaw açısı sınırlı; YUZTEST aralığı %1,2–1,6.
4. Gözlüklülerde kapak yok, kırpma kapalı.

# G31b durum: BİTTİ

Taban `wip/yuz31b-taban` 546d86a5a; dal `wip/yuz31b`. Görev: `docs/_ajan/gorev/G31b_yuz.md`.

## Kurulum
- Godot 4.4.1 (başsız + xvfb), Python numpy/scipy/PIL. İçe aktarma G31 yolu: ilk koşu ses ve belge klasörleri geçici
  `.gdignore` ile (GLB aşaması belleği), sonra ses klasörü açılıp ikinci koşu (gerçek ses için). Geçici dosyalar kayda girmez.
- `docs/_kanit_yuz31b/.gdignore` (DÜZELTME 16).

## Araç değişiklikleri (tools/yuz)
- **Kaynak** (`yuz.py git_oku`, DÜZELTME 12): dosyanın git geçmişindeki EN SON YÜZSÜZ sürümü (disk → `git log -- <yol>`
  sırayla; yüz kemiği olmayan ilk sürüm). "Dosyayı ekleyen kayıt" yerine bu: model sonradan değiştirildiyse eski ekleme
  kaydı yanlış (eski) modeli verirdi; sığ klonda da çalışır. Kullanılan kayıt `olcu.json` `kaynak`. `TABAN` sabiti kalktı.
- **Kanıt kökü** parametre (`--kanit=`; varsayılan `docs/_kanit_yuz31b`; `kanit.sh` ilk argüman; DÜZELTME 16).
- **Paralel koşu**: `yuz.py --parca=<dosya>` + `birlestir.py` (olcu.json yarışı yok).
- **Öz denetim**: yazılan her GLB yeniden okunur, doku çözülür, köşe/üçgen/renk sayıları tutmalı.

## Faz A: TAMAM
Ağız içi + açıklık + YUZTASMA. (A ve B aynı araç koşusunda; kadro 156 model araçtan geçti, 154 yüzlü.)
- **Ağız içi cebi** (`yuz.py kur`; DÜZELTME 1, 3, 5, 6): dudak yolu en az 6 parçaya bölünür (`bol_yol`: en uzun yol kenarı
  ortadan, iki yanındaki üçgenler ikiye; dudak yolu ilk 3–7 köşe → 7+). Alt dudak çene payı elips mercek
  (`mercek`: (1−u²)^0,6; yamuk değil). Perde 4 sıra: kenar sıraları üst dudak yol köşesinin / alt dudak kopyasının
  SON J/W'sini AYNEN kopyalar (Agiz dahil; `yaz_glb` "kopya"), dudağın içine (üstte yukarı, altta aşağı) ve deri yüzeyinin
  arkasına çekilir; derin sıralar ağız köşelerinin düzleminin gerisinde, ortaya daralmış, tavan/taban düz. Dinlenmede
  cep çöküktür (alan 0).
- **Renk** (DÜZELTME 3, 4; KARAR 1): bütün ağa COLOR_0 (normalize ubyte; eski köşeler beyaz → doku aynen). Ağız içi UV'si
  9×9 düzgün koyu kırmızı doku noktası (V 45–70; yoksa yedek: düzgün, her kanalda hedeften açık nokta — yalnız `cayci`);
  köşe rengi = hedef / doku (doğrusal uzay): kenar #4a1a14, derin #2c0d0a (ortalama ≈ #3a1410), derinde koyulaşır.
  Godot içe aktarıcısı COLOR_0 ile `vertex_color_use_as_albedo`'yu KENDİSİ açıyor (sınandı: `vertex_color_is_srgb=false`,
  doğrusal çarpım) → `g_deri.gd`'ye ek gerekmedi; doku dosyası ve malzeme sayısı aynı.
- **Diş bandı**: ayrı şerit, üst sırayla aynı ağırlık (en yakın yol köşesi), cebin arka duvarının hemen önünde (köşe
  düzleminin gerisi: profilde yanak örter), ortada ±0,6 dudak yarı genişliği, yüksekliği tam açıklığın 1/4'ü, #d8cfc0 →
  #c4baa8. Açık nötr doku noktası (9×9 düzgün, V ≥ 200, doygunluk < 0,18) olmayan 34 modelde diş bandı yok (`olcu.json`
  `dis_bandi=false`; rapor).
- **Sarım**: ek üçgenler görünür hâllerinde (kapak kapalı, cep açık) bakana dönük (`yaz_glb`; yazılmış GLB'ler için
  `sarim.py`). Godot arka yüzde normali çevirdiğinden kapak ve ağız içi kapkara görünüyordu (motor içi karede bulundu).
- **Açıklık** (DÜZELTME 7, bilinçli ölçüt değişikliği): tam açık = min(çene ucu boyun %1,5'i, dudak açıklığı 0,45 × dudak
  genişliği); `yuz.py` 0,02 → 0,015; ayrıca `cene_ayar.py` açıyı YAZILMIŞ GLB'nin gerçek derisiyle ayarlar (araç içi kestirim
  YUZTEST'in ölçtüğünden ~%10 sapıyordu; hedef %1,45). 87 modelde dudak sınırı bağlayıcı (`dar`), 1 modelde (`roma_lejyoner`)
  %0,6 alt sınırı için dudak sınırı biraz aşıldı (`dar_alt`), 1 modelde 0,5 rad tavanı (`edirneli_kadin`, %1,24 — raporlanır,
  sessiz kırpma yok). Oran `olcu.json` (`acik_cene_yuzde`, `acik_oran`, `dar`). `g_deri_yuz_veri.gd` açıklaması ve `veri.py`.
- **Toplam çene açısı sınırı** (DÜZELTME 8): `g_deri_yuz.gd _uygula` ve `sayfa.py poz_karisim`: agiz_ac+o+e toplamı ≤ `cene`.
- **YUZTASMA** (DÜZELTME 2): `tools/yuz/tasma_denetim.py` (z-tamponlu üçgen kimliği; pozlar agiz_ac/o/e, ac+gulumse/uzgun/alay,
  konuşma 0,7+0,8, goz_kirp; açılar 0, ±45, ±90; ölçüt a ve b). Araç her modelde yazdığı GLB'yi bu denetimle çizer ve taşan
  perde üçgenlerinin köşelerini içe/dudağa çeker (en çok 12 yineleme × 4 perde biçimi). Sonuç `test/yuztasma.txt`:
  **149/154 modelde piksel=0**; 5 modelde kalan: `ece` 87, `s1977_kadin` 92, `tuccar` 28, `novo_madenci` 14 (profilde,
  modelin kendi ağız yarığı yanağın gerisine dek açık: cebin tavan çizgisi yarıktan görünüyor), `arkeolog_3024` 4 (a,
  dudak çevresi ağ çatlağı). YUZTASMA_TOPLAM **FAIL** (5 model; rapor "hâlâ kötü").
- **YUZTEST** (`yuz_denetim.gd`): yeni ölçütler — çene %1,2–1,6 (otomatik ≥ %0,8, dar ≥ %0,6), üçgen eki ≤ 160, COLOR_0 var,
  perde kenar köşesi kaynak dudak köşesine göre 9 pozda ≤ 0,08 ipd kayar (dinlenmedeki içe çekme payı düzeltmeyle değiştiği
  için kayma ölçülür), verisi olmayan model hata (`Veri.YUZ_YOK` hariç), POZ tablosu = `sayfa.py` POZ (`Veri.POZ_PY`).
  **YUZTEST PASS hata=0 model=156 yuzlu=154** (`test/yuzaudit.txt`). Üçgen eki 40–132.
- Önce | sonra (motor içi, 0°/45°/90°, nötr | agiz_ac | agiz_o | agiz_e | goz_kirp): `kare/once_sonra/<ad>_agiz.jpg`
  (hikmet, fatih, imparator, nihat, tolga_pijama [boyalı sırıtma], tolga2/giustiniani2/niko2 [önce: G31'in boyalı eski modeli]).

## Faz B: TAMAM
- **Kapak** (DÜZELTME 11): göz başına 7 sütun × 3 sıra + kirpik sırası (üst kenar Head/deri; alt sıralar Kapak). Kapalı
  hâldeki HEDEF göz yüzeyinin (önden izdüşüm) önü: orta sıra 0,045 ipd (köşelere doğru azalır), alt sıra ve kirpik
  0,02; dinlenme konumu menteşe dönmesinden geri çözülür ve derinin arkasında tutulur (dinlenmede kapak görünmez). Şakak
  yanı 0,82 gw. Araç içinde iki düzeltme döngüsü: (1) ±45°/±90°'de arka plana değen kapak üçgeni köşeleri geri, (2) önden
  göz kutusu örtüsü < 0,76 ise örtmeyen köşeler öne.
- **Doku**: kapak köşelerine göz–kaş arası dar bandın (kırışık gölgesinin üstü) UV'leri önden izdüşümle; aynı UV adası
  değilse ya da bant kaş/kirpik/çerçeveye değiyorsa (Lab sapma > 18) tek ton (bant ortancasına en yakın nokta), köşe
  rengiyle hafif gölge. Kirpik: alt kenarda ek sıra, köşe rengi koyu (#2a1c18).
- **Gözlüklüler** (DÜZELTME 10): 12 model `kapak_yok_elle` (ajan, buro_hatice, buro_memure, buro_riza, buro_sabri, deniz,
  galata_noter, hikmet, hikmet_genc, nihat, saniye, venedik_terzi): kapak geometrisi yok, kırpma kapalı → camda kare yok.
- **`kapak_denetim.py`**: örtü ≥ %70 (G31 ölçütü; kapak üçgenleri artık dosyada işaretli), kavis (orta sıra göz yüzeyinden
  ≥ 0,03 ipd önde), renk ΔE ≤ 10, taşma 0. `test/kapak.txt`.
- Sonuç (Faz B sonu): **113 model kırpma açık** (Faz D sonu: 112) (G31: 120, daha gevşek ölçütle), 23 ret (örtü/kavis: miğfer/derin göz çukuru/boyalı
  gölgede dinlenme konumu derinin önüne düşüyor), 6 modelde taşma nedeniyle kapak yok (diyojen, ece, s1977_kadin, tuccar,
  novo_madenci, arkeolog_3024), 12 gözlüklü. G31'de reddedilen 27'nin dökümü `rapor.md`.
- Önce | sonra kırpma (açık | yarı | kapalı; 0°, 45°): `kare/once_sonra/<ad>_kirp.jpg`; hikmet: camda kare yok.

## Faz C: TAMAM
- **Paket dalı** (`wip/gkadro-paket`, 2808991d): yeni `<ad>2` yok (156 model, bizdekiyle aynı ad kümesi).
- **Üç yeni model** `giustiniani2`, `niko2`, `tolga2`: elle nirengi (`olcu.json` "elle": göz, kaş, burun, ağız; gözle
  doğrulandı, `kare/nirengi/`), `dogrulandi: true`, `boyali` YOK (tam ifade, genlik 1,0). Eşleme değişmedi (`YENISI`).
  YUZTEST'te: tolga2 %1,45, giustiniani2/niko2 dar ağız (%1,18–1,2). Kırpma: tolga2 ve giustiniani2 açık; **niko2 ret**
  (örtü %48–57: dinlenme konumu kaş altı derisinin önüne düşüyor, geri itilince kapak göz yüzeyinin arkasında kalıyor).
- **kadro9** (`rizzo`, `sorucu_aga`, `ulak`, `usta_mahmud`, `venedik_terzi`): araçtan geçti, yüzlü; venedik_terzi gözlüklü
  (kapak yok), sorucu_aga kapak ret.
- **Bıyık altı / önemli 20 gözle denetim** (`kare/nirengi/`): `cemil`, `ceneviz_tuccar`, `cengiz` (G31 raporundakiler) ve
  `isidoros` ağız çizgisi bıyığın üstündeydi → elle ağız nirengisi; `yakovos` ve önemli 20'nin hepsi doğru (bıyık/sakal
  altında). `isidoros` yeniden: taşma 0, kapak geçti.
- **Bütün kadro aracı**: 156 model → 154 yüzlü (aksemseddin, robot_stajyer bilerek yüzsüz; `Veri.YUZ_YOK`).
  `cene_ayar.py` hepsine. YUZTEST **PASS hata=0 model=156 yuzlu=154**.
- **İfade sayfaları** (motor içi, yeni ağız ve kapak; `kanit.sh` ONEMLI listesi `<ad>2`): `kare/ifade/onemli20/` (20 tek tek +
  montaj), `kare/ifade/hepsi/hepsi_00..12.jpg` (154 model). Konuşma dizileri `kare/konusma/` (gerçek ses; kapanış 0,000).
- `model_iste.md`: başta Tolga'nın üç kılığı (fessiz, kaftan, pijama — `YENISI` yalnız fesli tolga'yı çevirir), sonra G31
  listesinin kalan 24'ü.

## Faz D: TAMAM
- **Motor içi karede bulunan iki kusur düzeltildi**:
  1. Ağız KAPALI ifadede (`uzgun` özellikle) köşeler oynarken cep/diş deriden sızıyordu → YUZTASMA'ya kapalı ağızlı
     `gulumse`/`uzgun`/`alay` pozları eklendi; sızan 77 model araçtan yeniden geçti (karaca_bey 111 → 1, urban 71 → 1,
     imparator 55 → 0). Perde kenar köşesinin kaynağından uzaklaşmasına 0,06 ipd sınırı (YUZTEST perde kayması).
  2. Gündüz (kontur açık) gizli kapak/cebin arka yüzleri konturla derinin önüne siyah leke olarak taşıyordu → ek üçgenler
     görünür hâlde arka yüz + içe normal (`sarim.py`, `yaz_glb`): Godot arka yüzde normali çevirir (ışık doğru), kontur içe şişer.
- **sahip_01..10** (`kare/`): G31'in 10 karesinin aynısı, oyun içi xvfb, gerçek replik sesi, 1600×900 tam boy (konuşma
  kareleri 6 tam kare 3×2; model adı karede): 01 hikmet, 02 fatih, 03 **giustiniani2**, 04 **tolga2**, 05 kızgın giustiniani2,
  06 mutlu fatih, 07 üzgün imparator, 08 göz kırpma (**giustiniani2**: fatih'in kapağı Faz D'de örtü ölçütünü geçmiyor,
  kırpması kapalı), 09 tolga2 ifadeler, 10 giustiniani2 ifadeler (motor içi, önden + 3/4). Gece: `kare/sahip_gece/`
  (GECE_DOLGU açık). Danışman gözüyle: düz siyah delik yok (ağız içi koyu kırmızı, dişli), silüet dışına taşma yok, kapak
  dokulu ve kirpik çizgili (yama değil; derin göz çukurlu modelde koyu — rapor).
- **Testler**: PARSECHECK PASS; **YUZTEST PASS hata=0 model=156 yuzlu=154**; bölümler GDERI=1 (0, 1, 3, 5, 9, 12, 13, 14,
  17, 20, 21, 24, 26, 31o, 44b) ve GDERI=0 (1, 3, 9, 13, 26) **hepsi PASS**; hızlı paket (QUICK=1, 4 parça) 118 koşu PASS,
  tek hata STREETCHECK paralel yükte, tek başına PASS. **YUZTASMA_TOPLAM FAIL** (108 model 0, 40 model 1–6 px, 6 büyük) —
  ölçüt tutmadı, rapor "hâlâ kötü".
- **Başarım**: 26'da yüz güncellemesi 0,32 ms/kare (G31 0,37), çizim çağrısı değişmez.
- Rapor: `rapor.md`.

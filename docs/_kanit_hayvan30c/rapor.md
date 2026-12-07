# G30c — Hayvanlar üçüncü tur: rapor

Dal `wip/hayvan30c` (taban `wip/hayvan30c-taban` = 23af155a). Godot 4.4.1, xvfb + `--rendering-driver opengl3`, 1600×900.
Önce kareleri taban kodunda (`git checkout 23af155a -- scripts assets/shaders`, aynı içe aktarım), `HAYVAN_TUM` YOK.
Araçlar `tests/_hayvan30c/`: `studyo30c` (yat, kosum, takim, renk, stud, deveolc), `bolum_kare30c` (G30b açıları + bölüme
özel kareler + HAYVANDOKUM/KUTUOKUZ tek üslup dökümü + MASKEDOKU), `olcu30c` (yatis2, yatis_ag, zincir2, kol, renk_lab),
`yat_dene` (başsız yatış ölçüsü ve açı araması), `suru_dene`, `ucgen_say`, `godot_iceaktarmasiz.sh`.
Ölçü dökümleri `testler/`; kusur → kök tablosu `durum.md` Faz 0.

## 1. Madde → yapılan → kare

| # | Madde | Yapılan | Ölçü (önce → sonra) | Kare |
|---|---|---|---|---|
| 1 | Yatan deve | `HayvanPisir._cok` yeniden: bacaklar (yalnız alçak dilimdeki dört sütunun 14 cm yakınındaki köşeler) dizden katlanır, yük/semer saçağı bacak sayılmaz ve yere oturur; LOD basamağı ayaktaki köşelerden; ters sarımlı üçgenler çevrilir (`sarim_duzelt`). G30'un eski yolu geri getirilmedi. | karın 13,9 → 0,3 cm; toynak 0,1 → 1,1 cm; zemin altı 0 → 0; ters üçgen 61/36/12 → 0/0/0 (katman 0/1/2); yozlaşmış 0 | `studyo/{once,sonra}_yat_deve_{yan,34,on}` |
| 2 | Yatan öküz | Kuyruk birikme hatası (adsız kuyruk kemiği her karede tabana dönmüyordu) düzeltildi; YAT tablosu ölçütlerle arandı (`yat_dene ara=`), sağ/sol ayrı açılar, kuyruk sarkık ve yana; yatarken kuyruk sallanmaz. Ölçek ayaktakiyle aynı (aynı H). | karın −1,4 → 1,3 cm; toynak en büyüğü 7,0 (ön −8,2) → 4,4 cm; sağrı/cidago 0,56 → 0,59; kuyruk ucu 115 → 8,2 cm; zemin altı köşe 58 → 0 | `studyo/{once,sonra}_yat_okuz_*`, `sonra_yat_okuz_ayakta` |
| 2b | Koşumlu yatış (35o gece) | aynı yatış; boyunduruk yatınca 4 cm kalkar, kayışlar kendi öküzünün boynunu izler | karın 1,3; toynak ≤ 4,4; boyunduruk alt çıtası yerden 3,1 cm (önce zemine gömülü/havada); kayış girmesi 0 | `studyo/{once,sonra}_kosum_yat_*` |
| 3 | Zincirler | `Stage.chain(…, tel)` isteğe bağlı (varsayılan çıktı bit bit aynı); koşum zinciri tel 0,25; sarkma açıklığın %14'ü (`ThraceRoad.zincir_sarkma`); zincir boyunduruğun ortasındaki halkadan boyunduruğa; 28o kızak zinciri aynı. Bölüm 2 kızak bağı ip (değişmedi: sarkık, takımın ortasından). | halka 7,8 cm boy; tel 1,0 → 1,25 cm; en az sarkma %7,1 → %14; öküz kutusunda örnek 0 | `bolum/35o_*_kagni_zincir`, `studyo/*_takim_*` |
| 4 | Kağnı oku | `ThraceRoad.ok_uzat`/`ok_yonelt`: ilk kağnının oku en arkadaki çiftin boyunduruk halkasına uzanır (kağnının ahşap dokusu, nesne uzayında üç düzlemli eşleme), her karede yönelir | ok ucu–boyunduruk 2,9 m → 0,0-0,1 m | `bolum/35o_*_kagni_zincir`, `studyo/*_takim_ok` |
| 5 | Boyunduruk kolları | yer ön bacak–ense aralığının %30-60'ında (omza yakın boyun; önce %35-85: yanak); kesit boynun kendi ortasına göre (Tripo boynu eksenin yanında); alt çıta sarkık gerdanın altından (+5 cm); her kayış kendi öküzünün boynunu izler (yükseklik ve yana salınım); doku doygunluğu 0,45, ton kağnıya | kayış girmesi dur 4,0 (G30b ölçüsü) / 18 (kol ölçüsü) → 0,2 cm; yürü 7,4-8,4 → ≤ 2,6 cm; çerçeve/boyun 1,26 (≤ 1,3); alt çıta gerdanın 17 cm üstü → 4,6 cm altı; ΔE kağnıya 20,0 → 1,1 | `bolum/35o_*_boyunduruk_*`, `studyo/*_takim_{kol_on,yakin,34}` |
| 6 | Renk | `hayvan_boya` `tavan` (albedo parlaklığına yumuşak dirsekli tavan; pişmiş köşe renginde aynı eğri `don_tavan`), keskinleştirme yalnız parlaklıkta; `don_carpan` koyultma payı %45, koyu donda kırmızı +, açık sığır donunda hafif sarı; S katsayısı 0,66 | en parlak %5 L*: c8a878 99,0 → 81,5; koyun 99,0 → 84,9; deve → 85,5; ton: 8a5a36 26,8 → 25,9°, 6a4a2a 35,2 → 29,5°, 4a3a2a 37,8 → 29,7°; S 0,30-0,54 (≤ 0,55); a*/b* gürültüsü c8a878 3,92 → 1,97 | `studyo/{once,sonra}_renk_*` |
| 7a | 28o krem takımlar | uzak sürü dokulu pişmiş model (`HayvanPisir.ag` katman 0; UV'yi taşıyan LOD), örnek rengi don çarpanı (gerçek don tonları), model boyunduruk ikinci çoklu ağ, `birlik_yok` | tek üslup dökümü (aşağıda) | `bolum/28o_{once,sonra}_suru*` |
| 7b | 28o kutu hayvan | **kaynak:** `siege_field._gunners_camp` gülle arabalarının öküzleri (Dressing kutu + çubuk); modelden pişmiş öküz çifti + model boyunduruk + boyunduruğa uzanan ok, aynı Dressing ağına (düğüm sırası, rng aynı, çarpışma yok) | KUTUOKUZ taraması 28o: 8 → 0 | `bolum/28o_{once,sonra}_topcu_araba*`, `_suru` |
| 7c | Bölüm 2 at sırası | `Kit.horse`: at modeldeyken G30 at modelinin pişmiş dokulu ağı (`AtPismis`), kazık ve çarpışma kutusu aynı (Dressing 185-186, 816-821) | HAYVANDOKUM prosedürel 1 → 0 | `bolum/2_{once,sonra}_at_sirasi`, `_kizak_*` |
| 7d | Kızak kütükleri | `Slipway.kutuk`: oyunun kağnı modelinin (`kagni2`) el boyaması ahşap dokusu, üç düzlemli eşleme, 12 dilimli kapaklı kütük (bölüm 2 `_sled_model`, 28o kızağı) | — | `bolum/2_sonra_kizak_*`, `28o_sonra_hayvan*` |
| 8 | Top ve kağnı | Şahi ve yatakları konvoyda 0,7 m geri (`TOP_Z`; `d`/`x` değişmedi) | ağız ilk kağnının korkuluğunda değil; işçiler topun dışında | `bolum/35o_{once,sonra}_kagni_top` |
| 9 | Stüdyo ↔ oyun | aynı işlev, aynı malzeme; fark ışık (stüdyo güneşi bir yanı gölgede bırakır, toon gölgelendirme gölgeli yüzü düzleştirir) | ≈5 m maskeli doku sapması: 8a5a36 stüdyo (güneşli yan) 0,0274 / bölüm 2 0,0333 (%18); 6a4a2a 0,0192 / 28o 0,0324 (mutlak %41, parlaklığa oranlı %2) | `studyo/sonra_stud_*` |
| 10 | Bölüm 24 | karede prosedürel/kutu hayvan 0 (önce ve sonra); taban 24'te kutu öküz yok | — | `bolum/24_{once,sonra}_*` |

**Tek üslup (DÜZELTME 14), `testler/{once,sonra}_dokum.txt`:** sonra 28o, 2, 35o, 24 bütün karelerinde
`HAYVANDOKUM prosedurel=0 kutu=0`. Önce: 28o karelerde 2-8 kutu öküz; 2'de Quaternius atı (prosedürel=1).

## 2. Başarım (aynı bakış, önce → sonra; `testler/basarim.txt`)
Sınır (DÜZELTME 8): çizim +%20, üçgen +%10. 1600×900, yazılımsal GL, `HAYVANBOLUMKARE`.

| Bakış | çizim | üçgen |
|---|---|---|
| 28o oyuncu | 623 → 623 | 726 k → 726 k |
| 28o öküz 3/4 | 3587 → 3607 (+%0,6) | 6,18 M → 6,22 M (+%0,7) |
| 28o sürü (yüksek) | 3611 → 3623 | 6,17 M → 6,21 M (+%0,6) |
| 28o 70 m | 798 → 813 (+%1,9) | 1,53 M → 1,58 M (+%3,2) |
| 28o 300 m | 2568 → 2568 | 5,13 M → 5,14 M (+%0,3) |
| 28o topçu arabası 2 | 4113 → 4127 | 7,30 M → 7,35 M (+%0,6) |
| 35o oyuncu | 392 → 392 | 599 k → 599 k |
| 35o öküz 3/4 | 223 → 228 (+%2,2) | 938 k → 980 k (+%4,4) |
| 35o boyunduruk yan | 150 → 160 (+%6,7) | 863 k → 874 k (+%1,3) |
| 35o kağnı/zincir | 140 → 143 | 839 k → 850 k (+%1,3) |
| 35o kağnı/top | 129 → 129 | 714 k → 714 k |

Not: ilk sonra koşusunda 28o +%11 üçgen çıktı: UV'yi taşıyan LOD at ve devede sadeleştiremiyor (4 427-5 704 üçgen her
katmanda), ordugâhtaki bütün pişmiş at/deve büyüyordu. UV'li LOD yalnız dokulu ağda ve tavanı tutunca; köşe renkli
katmanlar yeniden 1500/400/120 tavanında (`tests/_hayvan30c/ucgen_say`: at 1274/320/80, deve 1149/291/74).

## 3. Testler
TESTLER

## 4. Hâlâ kötü olanlar
- **Yatan öküzde ters üçgen 37** (dinlenmede 0): diz ve dirsek kıvrımının içi (derinin kendi üstüne katlandığı yerler; dışarıdan
  görünmüyor). Ölçüt 0'dı; iskelet derilemesiyle tam katlı bacakta sıfırlanamadı.
- **Koşumlu yatan öküz bölüm karesi:** 35o otomatik oyunu kare aracının 240 sn'lik beklemesinde gece konağına varmadı;
  kabul karesi stüdyoda (`studyo/sonra_kosum_yat_*`, aynı kod yolu: `Ox.lie` + `HayvanModel.boyunduruk`).
- **Yatışta boyunduruk** çerçevesi önden bakınca yüzün çevresinde görünüyor (yatan öküz başını öne uzatıyor; kollar boynu
  sarıyor, girme 0).
- **Stüdyo ↔ bölüm doku sapması** koyu donda (6a4a2a) mutlak %41 (ölçüt %20); fark sahne parlaklığı (28o çok aydınlık),
  parlaklığa oranlanınca %2.
- **G30'un ayakta öküz renk gürültüsü** tabanı ölçülemedi (G30 kodunda öküz modeli kurulmuyor); G30b'ye göre yarıya indi.
- **Pişmiş deve yakından** köşeli (katman 0 = 1149 üçgen, köşe renkli: uzak katman tasarımı).
- **Açık sığır donları** (c8a878, b89868, f2e6d0) aynı görünüyor: üçü de don çarpanının açma sınırında (+%20); G30b'de de böyle.
- **KUTUOKUZ taraması** sonra 24'te `IstOrdugah/OrduUzak_*` uzak ağında 3 yanlış aday (pişmiş hayvanların doku renkleri
  tesadüfen kutu öküz renklerine denk; karede değil).
- **İçe aktarma:** `--import` süreci bu makinede bellek sızdırıp öldürülüyor; `istanbul2026_eski_otomobil.glb`,
  `istanbul2026_elektrik_direkleri.glb` içe aktarılamadı (2026 sahneleri).

## 5. Model iste
Yeni model gerekmedi (`model_iste.md` yok).

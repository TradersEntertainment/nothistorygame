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
Çıktılar `testler/<grup>_<etiket>/` (her koşunun tam metni ve `ozet.txt`). Kuyruk `tests/_hayvan30b/testler.sh` (G30c:
`OUT_KOK` çıktı kökü; bölüm listesine 24 ×5, 17o ×4, 4 ×9 eklendi; ZFIGHT listesine 4, 17o), tam paket içe aktarmayı atlayan
sarmalayıcıyla (`tests/_hayvan30c/godot_iceaktarmasiz.sh`; ilk içe aktarma tek süreçte yapıldı).
- **Ayrıştırma:** `PARSECHECK PASS scripts=395`.
- **Sözleşme altılısı (birebir, G30b ile aynı):** `SURSOZLESME PASS kalem=13 kesim=8` · `SUROYUN nokta=519 havada=0 gomuk=0
  katida=0` · `WALKTHRU OZET yol=7 tamam=7 takilma=0 dusme=0` · `ESYATEST PASS` · `HALICSONDA OZET carp=661
  karma=3854034809` · `MARMARASONDA OZET carp=1837 karma=2250736444`.
- **Hayvanlı bölümler (84 koşu: G30b'nin 66'sı + 24, 17o, 4), --max-fps 20, PAR 3:**
  - 1. tur `PASS=83 KOSU=84 FAIL=1 TIMEOUT=0 SCRIPT_ERROR=0 VISAUDIT=1`: FAIL `26o=lose` (`gunner=0/1`; aşağıda), VISAUDIT
    `8y=sinerji` prosedürel tavuk kapı rampasında 26 cm (bu turun dokunmadığı kod; tavuk kararsızlığı).
  - 2. tur `PASS=84 KOSU=84 FAIL=0 TIMEOUT=0 SCRIPT_ERROR=0 VISAUDIT=0 VISAUDIT_ADAY=0`.
  - `HAYVAN=0` `PASS=83 KOSU=84 FAIL=1 VISAUDIT=15`: 15 satırın hepsi prosedürel at (`Horse/Canli_at`) 26/26o gedik moloz
    rampasında (DÜZELTME 15'te kabul edilen G30b tabanı; yeni satır 0); FAIL yine `26o=lose`.
  - **26o=lose:** test botu ~5 sn'de düşüyor, topçunun ilk atışı 3,5 sn'de (chapter26o.gd'nin kendi yorumu); yarış. Tek
    başına koşu: güncel kod 2/2 FAIL, **taban kodu (23af155a) 2/2 FAIL** aynı satırla — bu turun gerilemesi değil.
  - İlk koşuda bulunan ve düzeltilen: 26'nın ilk (soğuk önbellek, üç paralel süreç) koşusunda `props.gd:642 bake_static`
    betik hatası ve ardından 30 VISAUDIT (birleştirme yarıda kesildiği için surdaki kişiler havada): diskten yarım okunan
    pişmiş at ağı (`Kit.horse`). Pişmiş at `no_bake` ve ağ doğrulaması (yarım okunduysa yeniden pişirilir); sonraki bütün
    koşularda 0.
- **ZFIGHT (hayvanlı bölümler: 2, 4, 10, 16, 17o, 24, 26, 28o, 35o):** hepsi 0.
- **Tam paket (dört parça, MAXFPS=20):**
  - parça0 `rc=1 PASS=113 FAIL=0 TIMEOUT=0 SCRIPT_ERROR=1 VISAUDIT=0 ZFIGHT=0`; MENURETURN 26 ve 20o PASS; paketin kendi bütün
    bölüm ZFIGHT taraması (64 sahne) 0.
  - parça1 `rc=1 PASS=115 FAIL=0 TIMEOUT=0 SCRIPT_ERROR=1 VISAUDIT=0 ZFIGHT=0`
  - parça2 `rc=1 PASS=115 FAIL=0 TIMEOUT=0 SCRIPT_ERROR=2 VISAUDIT=0 ZFIGHT=0`; ayrıca `YUZTEST FAIL hata=27` (karakter yüz
    denetimi; G30b'nin tam paketinde de FAIL, hata=32: bu turun dokunmadığı `g_deri` yolu) ve `STREETCHECK FAIL` (StreetEye
    kare süresi 165 µs > 150, dört parça paralelken; aynı denetim parça 3'te PASS).
  - parça3 `rc=1 PASS=115 FAIL=0 TIMEOUT=0 SCRIPT_ERROR=3 VISAUDIT=1 ZFIGHT=0`: VISAUDIT `chapter43o` prosedürel tavuk
    (`CampDay` içinde, G30b'nin bölüm 7 tavuk kararsızlığıyla aynı tür; bu turun dokunmadığı kod).
  - **Bütün SCRIPT_ERROR satırları (7) bölüm 5'te** `Cannot call method 'instantiate' on a null value`: `street2026.gd`'nin
    `istanbul2026_eski_otomobil.glb` modeli bu makinede içe aktarılamadı (içe aktarma süreci bellek yüzünden öldürüldü;
    §4). Kod değil ortam; hayvan kodu bölüm 5'te yok.
  - Toplam 458 PASS / 0 FAIL / 0 TIMEOUT.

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

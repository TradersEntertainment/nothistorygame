# G30b — Hayvanlar ikinci tur: rapor

Dal `wip/hayvan30b` (taban `wip/hayvan30b-taban`). Godot 4.4.1, xvfb + `--rendering-driver opengl3`, 1600×900.
Önce kareleri taban ağacının kopyasında (`git archive`, aynı içe aktarım) `HAYVAN_TUM=1` ile; sonra kareleri bu dalda
(stüdyo ve bölüm kareleri `HAYVAN_TUM=1`, `GIT_138` güncellendikten sonra testler `HAYVAN_TUM`'suz).
Araçlar: `tests/_hayvan30b/studyo30b.tscn` (mod=boya|takim|yat), `bolum_kare30b.tscn` (G30 aracı + ek kareler, DOKU
satırı), `olcu.gd` (ölçütler), `yoke_probe`, `iskelet_probe`, `testler.sh`. Ölçüm dökümü: `olcum_boya.txt`.

## 1. Bulgu → sonuç → kare

| # | Bulgu | Yapılan | Sonuç (ölçü) | Kare |
|---|---|---|---|---|
| 1 | Öküz donu düz plastik | **Don kuralı** (`HayvanModel.don_carpan`, tek kural: yakın `hayvan_boya`, pişmiş `CanliKit._model_birikim`, İstanbul `ist_hayvan`/`hayat.gd`): doku × çarpan; çarpan = hedef / türün esas donu (`CanliKit.tanim(tür).coat`, dokunun taşıdığı don), kanal başına −%35…+%20; hedef ve esas S ×0,7, ≤ 0,55 (çağrı renkleri değişmez). Sığır/deve dokusu yumuşak boyalı: dokunun kendi ince deseni keskinleştirilir (`keskin`) ve yakında kısa kıl/deri lekesi (`kil`, nesne uzayı, uzakta söner). Atlar G30 kuralında (denetimden geçti; koyu doru doku ±%35'le kır/ak donlara varamaz). | Gövde doygunluğu 0,718 → 0,543 (8a5a36), 0,670 → 0,485 (6a4a2a): S ≤ 0,55 ✓. Doku sapması (maskeli gövde, aynı karedeki ata oran) 8a5a36 0,12 → **0,50**, 6a4a2a 0,10 → 0,29, c8a878 0,03 → **0,60**, 4a3a2a 0,09 → 0,23. Hedef %60: açık don geçti, orta/koyu don geçmedi (§5). | `sahip_01_boya_okuz`, `sahip_02_boya_turler`, `studyo/{once,sonra}_boya_*` |
| 2 | 28o kutu boyunduruk | 28o'da model yolu çalışıyor (yedek düşmüyor); yedek dallarda kutu kiriş + çubuk dikme yerine canli_kit boru boyunduruğu (`HayvanModel.boyunduruk_yedek`, KARARLARIM 1): 28o, 35o, kızak. 28o uzak sürü çiftlerinde boyunduruk da model (köşe renkli, `boyunduruk_acc`). | Yassı tahta/direk boyunduruk varsayılan yolda 0. | `sahip_07_28o_takim`, `sahip_08_28o_uzak70` |
| 3 | Bölüm 2: başlar göğe, kiriş başların içinden, kara zincir | (a) G30 sabitleri modelin kutusundan: kirişin alt yüzü 0,19 değil **0,13**, kayış dibi −0,31 değil **−0,146** (`yoke_probe`). (b) Kiriş ve kayış ayrı: kiriş boyda aralığa, kesitte 20 cm; kayışların kolları kendi kalınlığında, U boyun kesitine göre açılır ve gırtlağa iner (bükme ağaç). (c) GLB zinciri ağdan atılır. (d) Boyunduruk yeri boynun en ince yeri, ön bacaklarla ense arasında (hörgüç/omuz değil). (e) Kök iki öküzün boyun kemiğini izler (`BoyundurukKok`). (f) Yürüyüş klibinin kaldırdığı baş dinlenme pozunda; boyunduruklu öküzde ek ±15°. | Baş açısı (gövdeye göre, dinlenmeden fark) dur −1,2°, yürü +0,9…+4,3°. Kiriş oturması (öküz başına, kiriş altı − deri üstü): dur −1,2 cm (girme yok), yürü −1,8…−4,2 cm. Kayış kolları: dur 4,0 cm, yürü 1,8–8,4 cm (§5). | `sahip_06_2_kizak`, `sahip_10_takim_studyo`, `studyo/sonra_takim_*` |
| 4 | 35o boyunduruk hörgüçte, zincir yatay havada | Aynı boyunduruk; zincir halkası 12 → 5 cm en (7,8 cm boy), kirişin altındaki halkadan, zincir eğrisiyle sarkık (0,42 m); 28o zinciri de 5 cm ve sarkık. Kızakta ip (aynı bağlantı noktasından). | Halka 7,8 cm boy ≤ 8 ✓, sarkma 36–37 cm (stüdyo). | `sahip_03_35o_konvoy`, `sahip_04_35o_boyunduruk`, `bolum/35o_sonra_kagni_zincir` |
| 5 | Kağnıdaki top düz silindir | Şahi `esya_bombard_namlu` (7,2 m, ekseni kökün 0,8 m üstünde, ağzı +z: foto hedefi aynı) iki `esya_bombard_kizak` yatağında; kutu kızak ve silindir yalnız GMODEL=0. | Dokulu tunç namlu. | `sahip_05_35o_kagni_top` |
| 6 | Kutu hayvanlar | Ayrıntı kitaplığında öküz/koyun/at modelde değilken canli_kit gövdesi (`ayrinti.gd`), `ayrinti_b` kurucuları da canli_kit; Dressing'deki yerde yatan kutu boyunduruk yuvarlak. 28o arka plandaki kutu hayvanın kaynağı bulunamadı (§5). | | |
| 7 | Koyun yünsüz | Don kuralı (esas e4dccb) ve gölgelendiricide yün (nesne uzayında kıvırcık desen + türev kabartma, uzakta söner). | Doku sapması ata oran 0,42 → **0,60**. Sağrı silueti dokuda (model) — yandan düzgün. | `studyo/sonra_boya_koyun_*`, `sahip_11` |
| 8 | Yatan öküz bacaksız yumak | Yatış tür tablosuyla (`YAT`): ön bacak kol öne, ön diz katlı; arka uyluk öne, incik geriye, bir arka bacak yana açık; gövde **karın çizgisine** iner (bacak dışı köşelerin %8 dilimi; sarkık gerdan/kese sayılmaz) ve 2,5 br yukarıda; kuyruk yere uzanır (adsız kuyruk kemikleri bulunur). İnce kabuk (kulak, boynuz) dış hattı %30 (köşe rengi ağırlıklı dış hat). | Önce: en alçak köşe −49,7 cm, bacak köşelerinin %23'ü zeminde. Sonra: en alçak −8,6 cm, bacakların %98'i zeminin üstünde. | `sahip_09_yatan_okuz` |
| 9 | Deve düz sarı | Don kuralı + doku doygunluğu ×0,75. Çökme (ordugâh pişmiş "yat"): iskeletin bacak zincirleri karışık; ağ dinlenme pozundan çöktürülür (`HayvanPisir._cok`: karın çizgisinin altı %14'e ezilir, gövde iner). | S 0,554 → 0,525. Pişmiş çöken deve en alçak köşe −73,9 → +0,1 cm. | `studyo/sonra_boya_deve_c8a060`, `sahip_11` |
| 10 | (zaman kalırsa) at yüzü, Fatih üzengi | Yapılmadı. | | |

## 2. Tür → git/kal

| Tür | Karar | Neden |
|---|---|---|
| at, at_sultan | GİT (değişmedi) | G30 kuralı ve ölçüleri aynı |
| öküz | **GİT** (`GIT_138`) | don dokulu, boyunduruk/zincir/top model, yatış düzgün; 2, 28o, 35o bütün çeşitler PASS |
| deve | **GİT** | don, doygunluk; yalnız durağan (10) ve pişmiş çökme (ordugâh) |
| koyun | **GİT** | yün deseni; İstanbul katmanında küçükbaş `m_koyun` (hayat_veri) |
| manda, katır | eklenmedi | KARARLARIM 3 (oyunda kullanılmıyor) |
| eşek, keçi, köpek, kedi, tavuk | prosedürel (G30 gibi) | |

Ordugâh pişmiş öküzleri (`ordugah_yapi._okuz`, `takim: boyunduruk`): model yolunda koşumsuz (KARARLARIM 2: araba önünde çift
olarak duran öküz yok); prosedürel yolda boru boyunduruk aynı.

## 3. Testler
Çıktılar `testler/` altında (her koşunun tam metni ve `ozet.txt`).
- **Ayrıştırma:** `PARSECHECK PASS scripts=395`.
- **Sözleşme altılısı (birebir):** `SURSOZLESME PASS kalem=13 kesim=8` · `SUROYUN nokta=519 havada=0 gomuk=0 katida=0` ·
  `WALKTHRU OZET yol=7 tamam=7 takilma=0 dusme=0` · `ESYATEST PASS` · `HALICSONDA OZET carp=661 karma=3854034809` ·
  `MARMARASONDA OZET carp=1837 karma=2250736444` (`testler/sozlesme_kosu1`).
- **Hayvanlı bölümler, bütün çeşitler, --max-fps 20** (2 ×8, 10 ×8, 16 ×4, 8y ×8, 26 ×14, 26o ×5, 36b ×2, 28o ×4, 29 ×2,
  32o ×7, 34o ×2, 35o ×2; `testler.sh bolum`):
  - 1. tur `PASS=66 KOSU=66 FAIL=0 TIMEOUT=0 SCRIPT_ERROR=0 VISAUDIT=0 VISAUDIT_ADAY=0`
  - 2. tur `PASS=66 KOSU=66 FAIL=0 TIMEOUT=0 SCRIPT_ERROR=0 VISAUDIT=0 VISAUDIT_ADAY=0`
  - `HAYVAN=0` `PASS=66 KOSU=66 FAIL=0 TIMEOUT=0 SCRIPT_ERROR=0 VISAUDIT=16`: 16 satırın hepsi **prosedürel at**
    (`Horse/Canli_at float`) 26/26o gedik moloz rampasında ve 35o=slip'te. Tabanda da aynı (26 HAYVAN=0 tabanda:
    `VISAUDIT float … Horse/Canli_at … gap=0.50`): bu turun değiştirmediği yol, G30'dan kalma (§5).
- **Hayvan denetimi** (`denetim17`, `KESIN["hayvan"] = true`, eşikler aynı): yukarıdaki koşularda varsayılan yolda 0.
- **ZFIGHT:** hayvanlı bölümler (2, 10, 16, 24, 26, 28o, 35o) 0; tam paketteki bütün bölüm taraması (62 sahne) 0
  (`testler/tam_kosu1/zfight_hepsi.txt`; paketin kendi taraması 7100 sn'lik koşu sınırımda kesildi, ayrıca koşuldu).
- **Tam paket** `tests/run_tests.sh` dört parça (MAXFPS=20; dört parçanın aynı anda `--import` yapması bu makinede belleği
  bitirdiği için içe aktarmayı atlayan sarmalayıcıyla, oyun koşuları aynı):
  - parça0 `PASS=114 FAIL=0 TIMEOUT=0 SCRIPT_ERROR=0 VISAUDIT=0`, MENURETURN 26 ve 20o PASS
  - parça1 `rc=0 PASS=115 FAIL=0 VISAUDIT=0`
  - parça2 `rc=1 PASS=115 FAIL=0 VISAUDIT=1`: `VISAUDIT icice … chapter7 who=Chicken/Canli_tavuk in=katı by=CampDay`
    (prosedürel tavuk; bu turun dokunmadığı kod). Dalda 3, tabanda 2 tekrarda çıkmadı: rastgele dolaşan tavuğun
    tek seferlik çarpması (§5).
  - parça3 `rc=0 PASS=115 FAIL=0 VISAUDIT=0`

## 4. Başarım (aynı bakış, önce → sonra; `HAYVANBOLUMKARE`, 1600×900, yazılımsal GL)

| Bakış | çizim | üçgen |
|---|---|---|
| 35o oyuncu | 252 → 247 | 483 k → 496 k |
| 35o öküz 3/4 | 208 → 224 (+%8) | 897 k → 959 k |
| 35o kağnı/top | 148 → 127 | 631 k → 697 k |
| 35o boyunduruk yakın | 148 → 146 | 773 k → 839 k |
| 28o oyuncu | 710 → 623 | 819 k → 726 k |
| 28o öküz 3/4 | 3669 → 3586 | 6,25 M → 6,17 M |
| 28o 70 m | 1238 → 796 | 1,74 M → 1,53 M |
| 28o 300 m | 2566 → 2566 | 5,11 M → 5,12 M |

Çizim en çok +%8 (35o yakın: boyunduruk üç parça + zincir; sınır +%20). Bölüm 10: kare aracı bu bölümde çekim anına
varmadan otomatik oyun bitiyor (`bak` verilse de); deve tek düğüm, çizim sayısı değişmedi (aynı ağ, aynı malzeme sayısı).

## 5. Hâlâ kötü olanlar
- **Öküz doku sapması** at oranı orta/koyu donda %60'ın altında (8a5a36 0,50; 6a4a2a 0,29; 4a3a2a 0,23; göreli —
  sapma/parlaklık — 0,31–0,40). Öküz dokusu yumuşak boyalı (ince deseni az), karşılaştırılan atın gövdesi G30 kuralıyla
  koyu lekeli (sapması yüksek). Keskinleştirme ve kıl deseni daha da artırılırsa dokunun ada dikişleri leke yapıyor.
- **Açık donlu öküz** (c8a878) güneşte beyaza yakın; açma %20 ile sınırlı ama dokunun kendisi açık.
- **Kayış (U) yürürken** boynun yanına 2–8 cm giriyor (boyun yanlara salınıyor, kök yalnız yükseklik ve ileri-geriyi izler);
  dururken 4 cm. Kirişin kendisi hiçbir durumda girmiyor (yürürken boynun 2–4 cm üstünde).
- **Kayışın dibi** sarkık gerdanın içinden geçiyor (gırtlakta biter; gerdan modelde aşağı sarkık).
- **28o arka plandaki kutu hayvan** (beyaz kutu gövde, dört çubuk bacak, çadırların önünde ~45 m): ışın/kutu taramasında
  hiçbir MeshInstance3D/MultiMeshInstance3D/CSG düğümüne düşmedi (`bolum_kare30b secim=`); köşesini gölgelendiricide
  taşıyan bir katman olabilir. Kaynağı bulunamadı, düzeltilmedi.
- **Kızak (2) arka planında at sırası** Dressing'in hazır (Quaternius) atı: bu turun düzenleyemediği dosya (`slipway.gd`
  yalnız öküz satırları, `dressing.gd` yalnız 430-436).
- **Prosedürel at** (HAYVAN=0) 26/26o gedik rampasında 0,5–0,9 m havada: tabanda da var (G30 rapor §5, model yolunda
  toynak temasıyla düzelmişti).
- **Pişmiş (uzak) deve ve koyun** köşe renkli 1500 üçgenlik ağ: yakından düz renk (uzak katman tasarımı, G30 ile aynı).
- **Deve iskeleti** bozuk: canlı deve yatamaz (oyunda yatan canlı deve yok; ordugâh çöküşü ağ üstünde).
- **At** yüz parlaklığı ve Fatih'in üzengisi (madde 8, isteğe bağlı) yapılmadı.
- Bölüm 2 önce kareleri tabanda kişiler eski bebekle göründü (taban kopyasında G25 kadro modeli yüklenmedi); hayvanlar
  aynı, karşılaştırma hayvan içindir.

## 6. Model iste
`model_iste.md`.

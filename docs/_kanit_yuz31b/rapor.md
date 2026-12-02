# G31b rapor — karakter yüzleri: görünüş düzeltmesi (ağız içi, açıklık, göz kapağı) + nötr yüzlü yeni modeller

Dal `wip/yuz31b` (taban `wip/yuz31b-taban` 546d86a5a). Ayrıntılı ilerleme: `durum.md`. Model isteği: `model_iste.md`.

## Hedef tablosu

| Hedef | Durum | Nerede / kanıt |
|---|---|---|
| 1. Ağız içi: düz siyah yok, koyu kırmızı-kahve, derinde koyulaşır | **TAMAM** — 4 sıralı cep, COLOR_0 köşe rengi (kenar #4a1a14, derin #2c0d0a; doku noktası V 45–70), doku dosyası ve malzeme sayısı aynı | `kare/once_sonra/*_agiz.jpg`, `kare/sahip_*` |
| 1. Diş bandı (üst, kırık beyaz, açıklığın 1/4'ü, yan bakışta yok) | **TAMAM (120/154)** — açık nötr doku noktası olmayan 34 modelde yok (aşağıda) | aynı |
| 1. Perde köşeleri dudak yarığının içinde; taşma 0 | **KISMEN** — kopya ağırlık (Agiz dahil) + araç içi taşma düzeltmesi; YUZTASMA 108/154 modelde 0, 40 modelde 1–6 px, 6 modelde büyük (aşağıda) | `test/yuztasma.txt` |
| 1. Yeni denetim YUZTASMA | **TAMAM** — `tools/yuz/tasma_denetim.py` (ölçüt a, b; 0°, ±45°, ±90°; 11 poz), `yuz_denetim.gd`'de ucuz eşi (perde kayması ≤ 0,08 ipd) | `test/yuztasma.txt`, `test/yuzaudit.txt` |
| 2. Açıklık (tam açık = min(%1,5 boy, 0,45 × dudak genişliği); toplam Jaw sınırı; YUZTEST %1,2–1,6) | **TAMAM** — gerçek deriyle ayar (`cene_ayar.py`, hedef %1,45); 87 modelde dudak sınırı bağlayıcı (dar); 1 tavan (raporlu) | `test/cene_ayar.txt`, `test/yuzaudit.txt` |
| 2. Konuşma ortalaması %0,8–1,2 | **TUTMADI** — ölçülen %0,3–0,8 (aşağıda; konuşma kodu değişmedi) | `kare/sahip_01..07` satırları, `test/sahip.txt` |
| 3. Kapak: kavisli şerit (≥ 4×2), ortası bombeli, dokulu, kirpik çizgisi | **TAMAM** — 7 sütun × 3 sıra + kirpik sırası; orta sıra göz yüzeyinden 0,045 ipd önde; göz–kaş bandı UV'si (olmazsa tek ton + gölge) | `kare/once_sonra/*_kirp.jpg`, `kare/sahip_08` |
| 3. Gözlüklülerde camın önünde kare yok | **TAMAM** — 12 gözlüklüde kapak yok, kırpma kapalı (DÜZELTME 10) | `kare/once_sonra/hikmet_kirp.jpg`, `nihat_kirp.jpg` |
| 3. `kapak_denetim` (örtü ≥ %70) + kavis + ΔE ≤ 10; reddedilen 27 yeniden | **TAMAM** — 112 modelde kırpma açık; G31'in 27 reddinden 10'u şimdi geçiyor | `test/kapak.txt`, aşağıda döküm |
| 4. giustiniani2, niko2, tolga2: elle nirengi, tam ifade, YUZTEST | **TAMAM** (niko2'de kırpma yok — örtü ölçütü) | `kare/nirengi/`, `kare/ifade/onemli20/` |
| 4. Paket dalından yeni `<ad>2` | yok (2808991d'de yeni model yok) | `durum.md` Faz C |
| 4b. kadro9 (5 model) | **TAMAM** — hepsi yüzlü; YUZTEST veri yoksa hata sayıyor (`model=156 yuzlu=154`) | `test/yuzaudit.txt` |
| 5. Bıyık altı ağız çizgisi; önemli 20 gözle | **TAMAM** — cemil, ceneviz_tuccar, cengiz, isidoros elle düzeltildi; yakovos ve önemli 20 doğru | `kare/nirengi/` |
| Kanıt: önce/sonra (7 model + boyalı), ifade sayfaları, sahip_01..10 | **TAMAM** | `kare/` |

## Değişen araç adımları (`tools/yuz/`)
- `yuz.py`:
  - **kaynak**: git geçmişindeki en son yüzsüz sürüm (DÜZELTME 12; `kaynak` alanı); `TABAN` sabiti kalktı.
  - **dudak yolu bölme** (`bol_yol`, en az 6 parça) + elips **mercek** (yamuk açıklık yok).
  - **ağız içi cebi** (4 sıra; kenar sıraları kaynak dudak köşesinin SON J/W'sini kopyalar; derin sıralar köşe
    düzleminin gerisinde, düz tavan/taban), **diş bandı**, **COLOR_0** (alfa = sınıf etiketi: 254 perde kenar, 253 perde
    derin, 252 diş, 251 kapak, 250 kirpik), **sarım** düzeltmesi (görünür hâlde bakana dönük).
  - **kapak**: 7×3 + kirpik; kapalı hedef → dinlenme konumu geri çözümü; silüet ve örtü düzeltme döngüleri; UV bandı /
    tek ton; ΔE ölçümü.
  - **araç içi YUZTASMA döngüsü**: yazılan GLB çizilir, taşan perde köşeleri içe/dudağa çekilir, diş bandı bütün olarak
    kısalır/daralır; 4 perde biçimi; kapak hâlâ taşıyorsa kapaksız.
  - `--kanit=`, `--parca=`; yazılan GLB'nin öz denetimi; extras `g31b` (üçgen aralıkları, dudak köşeleri, kapak orta köşesi).
- Yeni: `tasma_denetim.py` (YUZTASMA), `cene_ayar.py` (gerçek deriyle çene açısı), `sarim.py` (yazılmış GLB'de sarım),
  `birlestir.py` (paralel parça sonuçları).
- `kapak_denetim.py`: kapak üçgenleri dosyadan; kavis, renk, taşma ölçütleri.
- `sayfa.py`: `poz_karisim` (oyundaki `_uygula` gibi bileşim + çene sınırı), köşe rengi; `ortak.py`: COLOR_0 okuma, köşe
  rengiyle çizim, derinlik tamponu, pencere dışı üçgen eleme.
- `veri.py`: `acik`, `dar`, `ucgen_ek`, `YUZ_YOK`, `POZ_PY`.
- Oyun: `g_deri_yuz.gd` yalnız toplam çene açısı sınırı (DÜZELTME 8); `g_deri.gd` değişmedi (Godot içe aktarıcısı COLOR_0
  ile `vertex_color_use_as_albedo`'yu kendisi açıyor; sınandı).
- Test: `yuz_denetim.gd` (yeni ölçütler), `ifade_sayfa.gd` (`--aci`, `--kare`, `--ifade` ağırlık/bileşim), `kanit.sh`
  (kök parametre, `<ad>2`), yeni `sahip.gd/.tscn` (1600×900 oyun içi, gerçek ses).

## Model → yüz (156 model: 154 yüzlü)
Sütunlar: nirengi (elle = gözle doğrulanmış), kırpma (kapak), üçgen eki, tam açık çene ucu inişi (boyun %'si; "dar" =
dudak sınırı bağlayıcı), diş bandı, YUZTASMA pikseli, kaynak (yüzsüz sürümün kaydı), boyalı ifade (oyunda sınırlı genlik).

| Model | Nirengi | Kırpma | Üçgen | Çene (tam açık) | Diş | YUZTASMA | Kaynak | Boyalı |
|---|---|---|---|---|---|---|---|---|
| ajan | oto | yok (gözlük) | +50 | 1.45% | var | 0 | 78f99aa5a |  |
| aksemseddin | **yüz yok** (ağız Head ağırlıklı değil) | – | – | – | – | – | – |  |
| arkeolog_3024 | oto | yok (taşma) | +56 | 1.02% dar | var | 176 | 78f99aa5a |  |
| asir | oto | var | +122 | 0.87% dar | var | 0 | 78f99aa5a |  |
| asker_yeniceri | elle | yok (örtü,kavis) | +128 | 0.97% dar | var | 1 | 78f99aa5a |  |
| asker_yeniceri_mavi | oto | yok (örtü) | +122 | 1.45% | var | 1 | a1b2ef877 |  |
| asker_yeniceri_yesil | oto | var | +128 | 1.01% dar | var | 2 | a1b2ef877 |  |
| astronot | elle | var | +128 | 1.45% | var | 0 | a1b2ef877 |  |
| azap | oto | var | +124 | 1.45% | var | 0 | 78f99aa5a | gülümseme |
| azap2 | oto | var | +124 | 1.45% | var | 1 | d56a2754f |  |
| balikci | elle | var | +124 | 1.45% | var | 0 | 78f99aa5a |  |
| baltaoglu | oto | yok (örtü,kavis) | +122 | 1.24% dar | var | 0 | 78f99aa5a |  |
| biz_cocuk | oto | yok (kavis) | +126 | 1.45% | var | 1 | 78f99aa5a |  |
| biz_erkek | oto | yok (örtü,kavis) | +112 | 1.45% | **yok** | 0 | 78f99aa5a |  |
| biz_erkek2 | oto | var | +124 | 1.45% | var | 0 | ea5662073 |  |
| biz_erkek3 | oto | yok (örtü) | +122 | 1.45% | var | 2 | ea5662073 |  |
| biz_erkek4 | oto | var | +124 | 0.89% dar | var | 0 | ea5662073 |  |
| biz_kadin | elle | var | +122 | 1.28% dar | var | 0 | 78f99aa5a |  |
| biz_kadin2 | oto | var | +124 | 1.45% | var | 1 | ea5662073 |  |
| biz_kadin3 | oto | var | +128 | 0.70% dar | var | 0 | ea5662073 |  |
| biz_kesis | oto | yok (örtü,kavis) | +114 | 1.31% dar | **yok** | 0 | 78f99aa5a |  |
| biz_mizrakci | oto | var | +128 | 0.77% dar | var | 0 | 78f99aa5a |  |
| biz_muhafiz | oto | var | +122 | 1.45% | var | 2 | 78f99aa5a |  |
| biz_okcu | oto | var | +114 | 1.45% | **yok** | 0 | 78f99aa5a |  |
| biz_papaz | elle | var | +112 | 1.45% | **yok** | 0 | 78f99aa5a |  |
| biz_saray_1 | oto | var | +126 | 1.32% dar | var | 0 | d56a2754f |  |
| biz_saray_2 | oto | var | +122 | 1.45% | var | 1 | d56a2754f |  |
| bizans_pecheli | oto | yok (kavis) | +124 | 1.45% | var | 0 | a1b2ef877 |  |
| buro_cemal | oto | var | +128 | 0.93% dar | var | 0 | d56a2754f |  |
| buro_hatice | oto | yok (gözlük) | +40 | 1.17% dar | **yok** | 1 | d56a2754f | kızgın kaş |
| buro_memur | oto | var | +128 | 1.45% | var | 0 | a1b2ef877 |  |
| buro_memure | oto | yok (gözlük) | +54 | 1.35% dar | var | 1 | a1b2ef877 |  |
| buro_nuran | oto | var | +116 | 1.39% dar | **yok** | 0 | d56a2754f | gülümseme |
| buro_riza | oto | yok (gözlük) | +52 | 1.17% dar | var | 1 | d56a2754f |  |
| buro_sabri | oto | yok (gözlük) | +52 | 1.24% dar | var | 1 | d56a2754f |  |
| cavus | elle | var | +116 | 0.83% dar | **yok** | 0 | 78f99aa5a |  |
| cayci | oto | var | +128 | 1.23% dar | var | 0 | 78f99aa5a | gülümseme |
| cemil | elle | var | +124 | 1.45% | var | 0 | 78f99aa5a |  |
| ceneviz_asker | oto | var | +126 | 1.45% | var | 0 | 78f99aa5a |  |
| ceneviz_tuccar | elle | var | +124 | 1.45% | var | 0 | 78f99aa5a | gülümseme |
| cengiz | elle | yok (örtü,kavis) | +126 | 1.42% dar | var | 0 | 78f99aa5a | kısık göz |
| curie | elle | var | +124 | 0.99% dar | var | 0 | 78f99aa5a |  |
| deniz | oto | yok (gözlük) | +48 | 1.24% dar | var | 0 | 78f99aa5a | gülümseme |
| dervis | oto | yok (örtü,kavis) | +112 | 1.45% | **yok** | 0 | 78f99aa5a | kaş |
| deveci | oto | var | +126 | 1.45% | var | 0 | 78f99aa5a |  |
| diyojen | oto | yok (taşma) | +42 | 1.08% dar | **yok** | 4 | 78f99aa5a |  |
| dragan | oto | yok (kavis) | +114 | 1.45% | **yok** | 0 | ea5662073 |  |
| ece | elle | yok (taşma) | +66 | 1.45% | var | 88 | 78f99aa5a | sırıtma |
| edirneli_kadin | oto | var | +128 | 1.24% | var | 0 | 78f99aa5a | gülümseme |
| edison | elle | var | +126 | 1.16% dar | var | 1 | 78f99aa5a |  |
| einstein | oto | var | +124 | 1.45% | var | 0 | 78f99aa5a |  |
| evliya | oto | var | +124 | 1.45% | var | 0 | 78f99aa5a |  |
| fatih | elle | yok (örtü) | +124 | 1.45% | var | 0 | 78f99aa5a |  |
| fesli_efendi | oto | var | +114 | 1.42% dar | **yok** | 25 | a1b2ef877 |  |
| firuz | elle | yok (örtü,kavis) | +128 | 1.10% dar | var | 0 | 78f99aa5a |  |
| fotrlu_1920 | oto | var | +122 | 1.07% dar | var | 0 | a1b2ef877 |  |
| gagarin | oto | var | +114 | 0.81% dar | **yok** | 0 | 78f99aa5a | sırıtma |
| galata_balikci | oto | var | +128 | 1.45% | var | 3 | d56a2754f |  |
| galata_ikiz | oto | var | +120 | 1.45% | var | 0 | d56a2754f |  |
| galata_noter | elle | yok (gözlük) | +50 | 0.94% dar | var | 1 | d56a2754f |  |
| galata_sarapci | oto | var | +128 | 1.38% dar | var | 0 | d56a2754f |  |
| galileo | elle | yok (örtü,kavis) | +128 | 0.96% dar | var | 0 | 78f99aa5a |  |
| giustiniani | elle | var | +124 | 1.45% | var | 0 | 78f99aa5a | sırıtma |
| giustiniani2 | elle | var | +128 | 1.05% dar | var | 0 | 5ed3bffc2 |  |
| grant | elle | var | +112 | 1.25% dar | **yok** | 0 | a1b2ef877 |  |
| gurani | oto | var | +122 | 0.93% dar | var | 0 | 78f99aa5a |  |
| hacli_sovalye | oto | yok (örtü,kavis) | +128 | 0.65% dar | var | 0 | a1b2ef877 |  |
| halil | elle | var | +124 | 1.05% dar | var | 0 | 78f99aa5a |  |
| hamal | oto | var | +114 | 1.45% | **yok** | 1 | 78f99aa5a | kaş |
| hasan | elle | var | +128 | 1.12% dar | var | 0 | 78f99aa5a |  |
| hikmet | elle | yok (gözlük) | +52 | 1.45% | var | 0 | 78f99aa5a |  |
| hikmet_genc | oto | yok (gözlük) | +42 | 1.23% dar | **yok** | 0 | a1b2ef877 |  |
| huseyin | elle | var | +126 | 1.43% dar | var | 0 | 78f99aa5a |  |
| imparator | elle | var | +126 | 0.88% dar | var | 0 | 78f99aa5a |  |
| isidoros | elle | var | +128 | 0.93% dar | var | 1 | 78f99aa5a |  |
| ismail_hamza | oto | var | +126 | 1.45% | var | 0 | a1b2ef877 |  |
| kadri | elle | var | +126 | 1.06% dar | var | 0 | 78f99aa5a |  |
| kanuni | elle | var | +122 | 1.16% dar | var | 0 | 78f99aa5a |  |
| karaca_bey | elle | var | +112 | 1.45% | **yok** | 1 | a1b2ef877 | kızgın kaş |
| kasim | oto | var | +128 | 1.45% | var | 0 | a1b2ef877 |  |
| kleopatra | oto | var | +124 | 0.93% dar | var | 0 | 78f99aa5a |  |
| kolomb | oto | var | +128 | 0.76% dar | var | 0 | 78f99aa5a |  |
| kukuletali | elle | yok (örtü,kavis) | +110 | 1.10% dar | **yok** | 0 | 9697ba51d |  |
| kurye | oto | var | +126 | 1.13% dar | var | 0 | 78f99aa5a |  |
| latin_halk_1 | oto | var | +110 | 0.90% dar | **yok** | 0 | d56a2754f |  |
| latin_halk_2 | oto | yok (örtü,kavis) | +110 | 1.45% | **yok** | 0 | d56a2754f |  |
| latin_kaptan_c | oto | var | +112 | 1.34% dar | **yok** | 0 | d56a2754f |  |
| latin_kaptan_v | oto | var | +116 | 1.01% dar | **yok** | 0 | d56a2754f |  |
| leon | oto | var | +108 | 1.18% dar | **yok** | 1 | 78f99aa5a |  |
| leonardo | elle | var | +126 | 1.45% | var | 0 | 78f99aa5a | kızgın kaş |
| lutfi | oto | var | +126 | 1.37% dar | var | 0 | 78f99aa5a | gülümseme |
| macar_elci | oto | var | +126 | 1.06% dar | var | 0 | 9697ba51d |  |
| marcopolo | oto | var | +124 | 1.34% dar | var | 0 | 78f99aa5a |  |
| mimarsinan | oto | var | +128 | 0.99% dar | var | 0 | 78f99aa5a |  |
| minotto | oto | var | +116 | 1.21% dar | **yok** | 0 | 78f99aa5a |  |
| mozart | oto | var | +124 | 1.27% dar | var | 0 | 78f99aa5a |  |
| mudur | oto | var | +122 | 1.45% | var | 0 | 78f99aa5a | gülümseme, göz |
| napolyon | elle | var | +128 | 1.08% dar | var | 0 | 78f99aa5a |  |
| nasreddin | oto | var | +126 | 1.45% | var | 0 | 78f99aa5a |  |
| newton | oto | var | +124 | 1.45% | var | 0 | 78f99aa5a | kızgın kaş |
| nihat | elle | yok (gözlük) | +56 | 0.87% dar | var | 0 | 78f99aa5a |  |
| niko | elle | var | +110 | 1.45% | **yok** | 1 | 78f99aa5a | gülümseme |
| niko2 | elle | yok (örtü,kavis) | +114 | 1.18% dar | **yok** | 0 | 5ed3bffc2 |  |
| notaras | elle | var | +112 | 1.34% dar | **yok** | 1 | 78f99aa5a |  |
| novo_madenci | oto | yok (taşma) | +44 | 1.27% dar | **yok** | 5 | ea5662073 |  |
| ordu_pazarci | oto | var | +126 | 1.45% | var | 0 | 78f99aa5a |  |
| osm_cocuk | oto | yok (örtü) | +124 | 1.45% | var | 0 | d56a2754f |  |
| osm_esir | oto | var | +124 | 1.45% | var | 0 | a1b2ef877 |  |
| osm_kalpak | oto | var | +114 | 0.75% dar | **yok** | 0 | a1b2ef877 |  |
| osm_sarikli_er | oto | var | +128 | 0.84% dar | var | 0 | 9697ba51d |  |
| osm_sarikli_sivil | oto | var | +126 | 1.45% | var | 2 | 9697ba51d |  |
| osm_ulema | oto | var | +124 | 1.45% | var | 0 | d56a2754f |  |
| osmanli_isci | oto | var | +124 | 1.45% | var | 0 | 78f99aa5a |  |
| radu | elle | var | +126 | 0.85% dar | var | 0 | 78f99aa5a |  |
| rehber_2187 | oto | var | +132 | 1.45% | var | 2 | 78f99aa5a | sırıtma |
| rehber_2187b | oto | yok (örtü,kavis) | +122 | 1.34% dar | var | 35 | d56a2754f | sırıtma |
| rizzo | oto | var | +110 | 0.87% dar | **yok** | 0 | 0d1019c86 |  |
| robot_stajyer | **yüz yok** (göz arası 0.008) | – | – | – | – | – | – |  |
| roma_lejyoner | oto | yok (kavis) | +124 | 0.62% dar | var | 0 | a1b2ef877 |  |
| roma_senator | oto | var | +128 | 1.08% dar | var | 1 | a1b2ef877 |  |
| s1977_cocuk | oto | var | +126 | 1.45% | var | 0 | a1b2ef877 | gülümseme |
| s1977_erkek | oto | var | +124 | 0.95% dar | var | 0 | a1b2ef877 |  |
| s1977_kadin | oto | yok (taşma) | +48 | 1.45% | var | 92 | a1b2ef877 |  |
| s2026_erkek | oto | var | +126 | 1.35% dar | var | 0 | a1b2ef877 |  |
| s2026_kadin | oto | var | +124 | 1.45% | var | 0 | a1b2ef877 |  |
| saniye | oto | yok (gözlük) | +52 | 1.35% dar | var | 1 | 78f99aa5a | kızgın kaş |
| sehzade | oto | var | +122 | 1.24% dar | var | 1 | 78f99aa5a |  |
| sehzade2 | oto | var | +126 | 1.33% dar | var | 0 | d56a2754f |  |
| servis_soforu | elle | var | +126 | 1.17% dar | var | 0 | 78f99aa5a |  |
| sezar | oto | var | +128 | 1.01% dar | var | 0 | 78f99aa5a |  |
| sfrancis | oto | var | +132 | 1.45% | **yok** | 0 | 9697ba51d |  |
| shakespeare | oto | var | +122 | 1.45% | var | 3 | 78f99aa5a |  |
| sipahi | oto | yok (örtü) | +120 | 1.14% dar | var | 1 | 78f99aa5a |  |
| sokrates | oto | var | +124 | 1.03% dar | var | 4 | 78f99aa5a |  |
| sorucu_aga | oto | yok (örtü,kavis) | +120 | 1.45% | var | 0 | 0d1019c86 |  |
| tellal | elle | var | +128 | 1.02% dar | var | 0 | 78f99aa5a |  |
| tesla | oto | var | +126 | 1.08% dar | var | 1 | 78f99aa5a |  |
| theodoros | elle | var | +122 | 1.34% dar | var | 0 | 78f99aa5a |  |
| tolga | elle | var | +120 | 1.45% | var | 0 | 78f99aa5a | sırıtma, kaş |
| tolga2 | elle | var | +124 | 1.45% | var | 0 | 5ed3bffc2 |  |
| tolga_fessiz | oto | var | +120 | 1.45% | var | 0 | fe6c1257d | gülümseme |
| tolga_kaftan | oto | var | +124 | 1.01% dar | var | 1 | fe6c1257d | gülümseme |
| tolga_pijama | oto | var | +132 | 1.45% | var | 0 | fe6c1257d | sırıtma, kaş |
| topcubasi | oto | var | +122 | 1.45% | var | 0 | 78f99aa5a |  |
| tuccar | oto | yok (taşma) | +40 | 1.45% | **yok** | 28 | 78f99aa5a | kapalı göz |
| ulak | oto | var | +126 | 1.43% dar | var | 1 | 0d1019c86 |  |
| urban | oto | var | +126 | 1.45% | var | 1 | 78f99aa5a |  |
| usta_mahmud | oto | var | +124 | 1.45% | var | 6 | 0d1019c86 |  |
| venedik_denizci | oto | var | +122 | 1.45% | var | 0 | 78f99aa5a | gülümseme |
| venedik_terzi | oto | yok (gözlük) | +54 | 1.45% | var | 2 | 0d1019c86 |  |
| vezir | oto | var | +120 | 1.45% | var | 1 | 9697ba51d |  |
| vezir2 | oto | var | +122 | 1.45% | var | 1 | d56a2754f |  |
| vlad | oto | yok (örtü,kavis) | +112 | 1.00% dar | **yok** | 0 | 78f99aa5a |  |
| vlad_cocuk | elle | var | +114 | 0.87% dar | **yok** | 0 | a1b2ef877 |  |
| yakovos | elle | var | +116 | 0.80% dar | **yok** | 0 | a1b2ef877 |  |
| zaganos | elle | var | +124 | 1.20% dar | var | 0 | 78f99aa5a | kızgın kaş |

### G31'de kapağı reddedilen 27: neden ve şimdi
Geçiyor (10): biz_kadin2, biz_mizrakci, biz_muhafiz, ceneviz_asker, ceneviz_tuccar, evliya, kolomb, minotto, urban,
venedik_denizci. Gözlük (3, bilerek kapaksız): buro_riza, buro_sabri, saniye. Taşma (4, kapak kaldırıldı): arkeolog_3024,
ece, s1977_kadin, tuccar. Hâlâ ret (10): baltaoglu, biz_erkek, biz_kesis, cengiz, dervis, kukuletali, rehber_2187b
(örtü ≈ 0: miğfer/kukuleta/derin göz çukuru — kapalı hedefin dinlenme konumu derinin önüne düşüyor, geri itilince kapak
göz yüzeyinin arkasında kalıyor), hacli_sovalye, roma_lejyoner (kavis), sipahi (örtü %64).

## Testler
- **Parse**: PARSECHECK PASS (393 betik).
- **YUZTEST** (`yuz_denetim.tscn`): **PASS hata=0 model=156 yuzlu=154** (`test/yuzaudit.txt`).
- **YUZTASMA** (Python, `tasma_denetim.py`): `YUZTASMA_TOPLAM FAIL model=154 piksel=509 sifir=108 kucuk_1_6=40 buyuk=6` — **ölçüt (bütün modellerde 0) TUTMADI**: 108 model 0; 40 modelde 1–6 piksel (256 piksellik yakın çizimde, çoğu ağız kapalı `gulumse`/`alay`/`uzgun` pozunda köşede tek piksel); 6 modelde büyük (aşağıda) (`test/yuztasma.txt`).
- **Kapak denetimi**: 112 kırpma açık (`test/kapak.txt`).
- **Bölümler GDERI=1 ×1**: 0, 1, 3, 5, 9, 12, 13, 14, 17, 20, 21, 24, 26, 31o, 44b — **hepsi AUTOTEST PASS**, SCRIPT ERROR 0.
  **GDERI=0 ×1**: 1, 3, 9, 13, 26 — hepsi PASS (`test/bolumler_gderi.txt`). "GDERI yok" satırları tabandakiyle aynı türden.
- **Paket** `tests/run_tests.sh` GDERI=1, `QUICK=1` (DÜZELTME 20: tam paket bu kapta günler sürer), dört parça
  (`SHARD=0..3 SHARDS=4`) paralel: **118 AUTOTEST koşusu PASS, SCRIPT ERROR 0**; bölüm dışı denetimlerin hepsi PASS
  (PARSECHECK, ESYATEST, YUZTEST, PORTRAITCHECK, ... `test/hizli_paket_parca*.txt`) — tek hata parça 0'da STREETCHECK
  "CityLife kare süresi StreetEye açıkken %20 arttı" (dört Godot + Python birlikteyken başarım ölçümü); **tek başına yeniden:
  STREETCHECK PASS** (fark −%13,9). Parça sonu `rc=1` yalnız bundan. Son sarım/normal değişikliğinden sonra YUZTEST ve
  1, 13, 26, 31o (GDERI=1) yeniden: hepsi PASS.
- **Sesli konuşma** (`sahip.tscn`, `konusma.tscn`): LipSync gerçek değer (0,1–0,9), satır bitince 0,15 sn'de 0,000.

## Başarım
`YUZ_OLC=1`, başsız autotest, önce = `GDERI_YUZ0=1` (`test/basarim_yuzperf_*.txt`):

| Bölüm | Yüz güncellemesi µs/kare önce → sonra | Güncellenen yüz/kare | Yüz başına |
|---|---|---|---|
| 13 | 1 → 8 | 0 | – |
| 26 | 9 → **320** (G31: 374) | 5,6 | 57 µs |

- 26'da 0,32 ms/kare: G31'in 0,37 ms'si aşılmadı (paralel yükte ölçülen ilk koşu 0,42 ms/kare, 5,7 yüz — dört Godot birlikteydi).
- Çizim çağrısı değişmez: malzeme ve yüzey sayısı aynı (tek yüzey; diş/perde/kapak/kirpik köşe rengiyle; ek geçiş yok).
- Üçgen: model başına +40..+132 (ölçüt ≤ +160); dinlenmede cep ve kapak alansız/derinin arkasında.

## Hâlâ kötü olanlar
- **Kontur (oyunun siyah dış çizgisi) ile ek geometri**: Faz D'de gündüz karesinde bulundu — gizli kapak/cebin arka yüzleri
  konturun şişirmesiyle (~0,3–0,5 ipd) derinin önüne siyah leke olarak taşıyordu (gece karesinde kontur kapalı olduğu için
  görünmüyordu). Düzeltildi: ek üçgenler görünür hâlde arka yüz + içe normal (`sarim.py`); kontur içe şişer, ışık doğru.
  tolga2'de burun/yanak çevresindeki kısa siyah çizgiler yüzsüz hâlde de var (`GDERI_YUZ0=1` ile sınandı): modelin kendi
  kontur görünümü.
- **YUZTASMA ≠ 0 (46 model; ölçüt bütün modellerde 0 — tutmadı)**. Büyük: arkeolog_3024 176 (ağız kapalı `uzgun`, 3/4:
  dudak çevresi ağ çatlağından cep görünüyor), s1977_kadin 92, ece 88, tuccar 28 (profilde; modelin kendi ağız yarığı yanağın
  gerisine dek açık, cebin tavan çizgisi yarıktan 1 piksellik çizgi), rehber_2187b 35 (perde kayma sınırıyla düzeltme
  durdu), fesli_efendi 25 (`uzgun`). Bu altısının dördünde kapak da kaldırıldı. Küçük (40 model, 1–6 px): çoğu ağız kapalı
  `gulumse`/`alay` pozunda köşede tek piksel (çizimin kenar örneklemesi). Ağız kapalı ifade pozları denetime G31b'nin son
  aşamasında (motor içi karede, Faz D) eklendi ve 77 model yeniden düzeltildi (karaca_bey 111 → 1, urban 71 → 1,
  imparator 55 → 0, topcubasi 67 → 0); kalanlar için düzeltme döngüsünün yineleme sayısı (`YUZ_DUZ_IT`) artırılabilir ya da
  elle nirengi. Oyun uzaklığında görünmez; yakın planda tek piksel.
- **Konuşma ortalaması** (DÜZELTME 9 ölçüsü; `test/sahip.txt` `konusma_ort`): 6 karelik `agiz_ac` ortalaması 0,26–0,60 ×
  tam açık %0,88–1,45 → %0,29–0,88; hedef %0,8–1,2 yalnız fatih'te (%0,88) tuttu, hikmet %0,65, tolga2 %0,56. Dar ağızlı modellerde (giustiniani2 %1,05, imparator %0,88) tam açıklık
  dudak sınırıyla düşük; konuşma kodu değişmez kuralı gereği ağırlıklar aynı. Ölçüt çelişkisi: %1,5 tavanı ile 0,56 ortalama
  ağırlık en çok %0,84 verir; dar ağızda daha az.
- **Kırpma kapalı 42 model**: 24 ölçüt reddi (yukarıdaki 10 + asker_yeniceri, asker_yeniceri_mavi, biz_cocuk, biz_erkek3, bizans_pecheli,
  dragan, **fatih** (sağ göz örtü %64–67: 3/4 bakışta uzak gözün dış köşesi silüette, silüet düzeltmesi kapağı geri itiyor),
  firuz, galileo, latin_halk_2, **niko2** (örtü %48–57), osm_cocuk, sorucu_aga, vlad), 6 taşma (diyojen, ece, s1977_kadin,
  tuccar, novo_madenci, arkeolog_3024), 12 gözlük. Önemli 20'den fatih ve niko2 kırpmasız (G31'de fatih'te vardı; G31'in kapağı
  daha gevşek ölçütle geçiyordu ve yama gibi düzdü). sahip_08 bu yüzden giustiniani2 ile.
- **Kapak rengi**: derin göz çukurlu, gölgesi dokuya boyalı modellerde (giustiniani2, fatih) kapalı kapak dokunun kendisi
  gibi koyu (ΔE ≤ 10 tutuyor ama yakın planda koyu görünüyor); 3/4 bakışta kapağın şakak ucu biraz kısa.
- **Diş bandı yok (34)**: dokuda 9×9 düzgün açık nötr nokta yok: biz_erkek, biz_kesis, biz_okcu, biz_papaz, buro_hatice,
  buro_nuran, cavus, dervis, diyojen, dragan, fesli_efendi, gagarin, grant, hamal, hikmet_genc, karaca_bey, kukuletali,
  latin_halk_1, latin_halk_2, latin_kaptan_c, latin_kaptan_v, leon, minotto, niko, niko2, notaras, novo_madenci, osm_kalpak,
  rizzo, sfrancis, tuccar, vlad, vlad_cocuk, yakovos. Ağız içi yine koyu kırmızı (siyah değil).
- **Gece dolgusu** (`GECE_DOLGU` 0,32): emisyon dokudan, köşe rengini taşımaz → gecede ağız içi ve kirpik biraz açılır
  (kanıt `kare/sahip_gece/gece_07_uzgun_imparator.jpg`; göze batmıyor).
- **Hâlâ sırıtan Tolga sahneleri** (DÜZELTME 14): `_tolga_ad` fessiz takım (`tolga_fessiz`), kaftan (`tolga_kaftan`),
  pijama (`tolga_pijama`, 15'in pijamalı kurtarışı) kılıklarında Tolga boyalı gülümseme/sırıtmalı eski modelle görünür;
  yalnız fesli takım `tolga2`. `model_iste.md` başında.
- **Yüz yok (2)**: robot_stajyer (ekran yüz), aksemseddin (ağız boyun ağırlıklı) — G31 gibi.
- Ortam: Godot içe aktarması GLB aşamasında bellek nedeniyle ses ve belge klasörleri geçici `.gdignore` ile iki adımda yapıldı
  (kayda girmedi). `run_tests.sh` başındaki `--import` bir sarmalayıcıyla atlandı.

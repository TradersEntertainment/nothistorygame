# G27 raporu: AA karakter — boy/en, parmaklar, kavrama, eşyaların gerçek modeli, dövüş

Dal `wip/aa27` (taban `wip/ist2-birlesik` f08281d9f; `wip/gkadro-paket` d56a2754 birleştirildi). Kareler `kare/` altında, tam boy.
GDeri varsayılanı açılmadı (Ayarlar anahtarı kapalı). Replik, ses, denge ve bölüm akışına dokunulmadı.

## 1. Hedef tablosu

| Hedef | Durum | Nerede / kanıt |
|---|---|---|
| Boy: şapkasız kafa tepesi = bebeğin kafa tepesi | YAPILDI | `g_deri.gd` `model_olcu`, `_kur`; 92 model ölçüldü (`tests/_karakter/olcek_olc`); `kare/faz0/olcek_*` |
| En: gövde ve kol yatayda (erkek 1,15, kadın/çocuk 1,08), omuz eklemi dışa | YAPILDI | `_en_uygula`, `_omuz_genislet`; baş ve bacak değişmez |
| Silahlar parmakla kavranır (kılıç, mızrak, kalkan, yay, balta, meşale) | YAPILDI | `scripts/npc/kavrama.gd`; `kare/faz0/kavrama/*` (8 tür × 4 kip, önce/sonra) |
| Rahat el (`_kur`'da bir kez), parmaklar `_yazilan` dışında | YAPILDI | `_el_hazirla`, `_rahat`; Halil (katalog `parmak` kapalı) dokunulmaz |
| Kalibrasyon aracı ve tablosu | YAPILDI (silah + iş aletleri), eşyaların bir kısmı kalan | `Kavrama.TABLO`, `Kavrama.MODEL`, `ARAC`; `tests/_model/silah_profil` |
| Güç ve iki el tutuşu | YAPILDI | güç: tablo; iki el: Items "two" aletleri (`_iki_el`) |
| KAVRAMAAUDIT (avuç ≤ 1,5 cm, parmak ucu ≤ 1 cm) + paket süzgeci | YAPILDI | `_kavrama_denetle`, `tests/run_tests.sh` |
| Eşyaların gerçek modeli (silah, iş aleti) | YAPILDI | kılıç→`silah_kilic`, spathion→`silah_spathion`, yay→`silah_yay`, balta/meşale→`esya_balta/mesale`, kalkan→`silah_kalkan`/`silah_bizans_kalkan`, çekiç/tokmak/satır/bıçak/kazma/fırça |
| Pişmiş kalabalıkta model silah (doku rengi köşe rengine) | YAPILDI | `Kavrama._renk_ornek`; tuz: kavrama + eşya kataloğu |
| Dövüş: düellocular model silahla, düşen silah modeliyle düşer | YAPILDI (arena) | `duelist.gd` meta satırları; `kare/fazb/arena_osm_*` |
| Kanca, çimdik, düz, kucak tutuşları | YAPILDI | kanca: kandil, buhurdan, kova; düz: kitap, tepsi, küp (`Rig.hold_item`); çimdik: form, mektup (`_cimdik`, `Kavrama.cimdik_poz`); kucak: çuval, sepet, sandık, fıçı, toprak (`_kucak`); `kare/fazc/*` |
| Eklem kalitesi (büyük açıda deri çökmesi) | KAREYLE BAKILDI: çökme yok, düzeltme gerekmedi | çömelme, bağdaş, oturma; dirsek ~110°, diz ~150°: kol ve bacak incelmiyor; `kare/fazb/eklem_*` |
| Dövüş sahnesi kareleri (oyuncunun bakışı + yakın) | YAPILDI (9) | arena 5 + bölüm 20 4 (`kare/fazb/ch20_*`); 26'da yakın planı oyuncunun birinci şahıs kılıcı örtüyor (kullanılmadı) |
| Çömelen/eğilen kişide el kabzada (model zeminden kalkınca kol yeniden çözülür) | YAPILDI | `_kol_yeniden`; `kare/faz0/kavrama/*_{crouch,lean_down}_sonra.jpg` |
| Paketin gelen modelleri eşlendi (rehber_2187b, sehzade2, azap2, osm_cocuk, ilk dalga 17, Hikmet) | YAPILDI | `g_deri_esleme.gd`; `kare/faz0/paket/*` |
| Çocuk modeli çocuk boyunda (yetişkinin 0,8'i) | YAPILDI | `COCUK_BOY`; `kare/faz0/paket/paket_yeni_*` |

G25b görsel denetimi (Faz 0) maddeleri: `durum.md` → "Faz 0".

## 2. Kalibrasyon tablosu (eşya → tutuş, kare)

Eşyanın kendi uzayında (m). Oyun boyu hedeflenir (KARAR 5); gerçek boy ayrı sütun.

| Eşya (esya_tur) | Tutuş | Eksen | Kabza aralığı | r | Seçim | Model | Oyun boyu / gerçek | Kare |
|---|---|---|---|---|---|---|---|---|
| sword (kilij) | güç | +Y | −0,065..−0,045 | 0,021 | yakın | silah_kilic (uç −Z, eğri +Y) | 0,95 / 0,9 | faza/model_kilic_kabza |
| spathion (düello) | güç | +Y | −0,035..−0,01 | 0,02 | yakın | silah_spathion (uç +Z) | 1,0 / 0,9 | fazb/arena_osm_* |
| spear | güç | +Y | −0,3..1,1 | 0,024 | ideal (dirsek bükük) | — model iste | 2,7 / 2,5 | faz0/kavrama/mizrakci_* |
| shield | kalkan (avuç kalkana) | yerel X | nokta (0, −0,1, −0,06) | 0,014 | — | silah_kalkan (Osmanlı), silah_bizans_kalkan (Bizans/Latin) | 0,52–0,62 / 0,6 | fazb/kalkan_bizans_el_arkada |
| bow | güç | +Y | 0 | 0,018 | yakın, eğim 1,0 rad | silah_yay | 0,95 / 1,0 | faz0/kavrama/okcu_* |
| axe | güç | +Y | −0,08..0,12 | 0,025 | yakın, eğim 0,9 | esya_balta | 0,95 / 0,8 | faz0/kavrama/azap_* |
| torch | güç | +Y | −0,06..0,25 | 0,026 | yakın, eğim 0,8 | esya_mesale | 1,02 / 0,7 | faz0/kavrama/sarikli_* |
| pick (Person) | güç | +Y | −0,12..0,12 | 0,02 | yakın, eğim 0,6 | — | 0,78 / 0,8 | faza/eksen_* |
| rod, cross, fanari | güç | +Y | aralık | 0,016–0,022 | ideal | — | — | faza/eksen_* |
| arac (hammer, mallet, axe, cleaver, knife, pickaxe, brush) | güç | +Z (Items) | kök | 0,017 | yakın | esya_cekic/tokmak/balta/satir/bicak/kazma/firca (tutuş dipten 0,15–0,25) | len | fazc/is_cekic_model |
| kucak (Person.carry) | kucak | dikey | yükün yanı, bebeğin avucu yüksekliğinde | 0,2–0,5 | — | — | — | fazc/kucak_* |
| çimdik (ince yaprak) | çimdik | yaprak normali | en yakın kenardan 1,2 cm içeride | yarı kalınlık | yakın | — | — | fazc/cimdik_* |
| iki el (shovel, broom, rammer, powder_ladle, handspike) | iki el | +Z | üst el kök, alt el grip2 | 0,02 | — | — | — | faz0/poz/is_kurek_* |

## 3. Testler
(koşu bitince doldurulur)

## 4. Başarım ve yükleme (başsız, aynı makinede 3 test işi koşarken; önce = `GDERI_OLCEK0=1 GDERI_KAVRAMA0=1`)

| Ölçüm | Önce | Sonra |
|---|---|---|
| Yakın 30 kişi aktarım (ms/kare, `GDeri.son_ort_ms`) | 2,21–2,58 | 2,82–2,95 (+%15) |
| Yakın 30 kişi kurulum (ms/kişi, önbellek sıcak) | 12,2–14,8 | 12,7–14,8 |
| Yakın 30 kişi kurulum (ilk koşu, önbellek soğuk) | — | 21,7 (en ağı + LOD üretimi; `user://gderi_ag`'a yazılır) |
| KUMOLCUM tam 250 gderi_ort_ms | 3,89 | 3,85 |
| KUMOLCUM tam 1000 gderi_ort_ms | 13,15 | 14,21 |
GPU deri maliyeti: başsızda ölçülemedi.

## 5. Hâlâ kötü olanlar
- Mızrak modeli kullanılamıyor (kısa, kalın, kendi uzayında çapraz): mızrak yordamsal kalır, parmaklar sarar.
- Kepçe ve testere modelleri kopuk parçalı: yordamsal kalır.
- Yeniçeri kaftan tonu: kodla yalnız bütün dokuya çarpan verilebiliyor (yüz de değişir); 2–3 doku çeşidi gerekir.
- Oturan imparatorun pelerininde iç kısım koyu (G25b 7) — kısmen.
- Eşyaların tam kalibrasyonu: tabloda olmayan küçük eşyalar (kalem, termos, küp) düz tutuşta (avuç üstünde).
- 17'de çocuk Vlad (kalpaklı; `vlad` yetişkin modeli çocuğa giymez): Edirne sahnesi ya hep ya hiç ile eski bebekte.
- `kneel` işi bebekte de modelde de dik duruyor (poz_kare; bebeğin Rig pozu, bu görevin dışında).
- 31o'da azap2 için GDERIAUDIT adayları (kalça/baş; kiriş altında yatan, oturan, düşen azaplar): bilgi satırı, kalan.

## 6. "Model iste" ve "animasyon iste"
Model iste:
- `silah_mizrak`: 2,5–2,7 m, ince (sap çapı ~3 cm), düz, uzun ekseni bir koordinat ekseninde.
- `esya_kepce`, `esya_testere`: tek parça (sap ve çerçeve kopuk).
- Yeniçeri kaftanı için 2–3 renk/doku çeşidi (aynı model).
- Tipi olup modeli olmayanlar (bugün eski bebek): `osm_kalpak`, `s1977_erkek/kadin/cocuk`, `s2026_erkek/kadin`,
  `buro_memur/memure` (adsız memur figüranı), `osm_esir`, `hikmet_genc`, `cag_hayaleti`; çocuk Vlad (çocuk oranlı).
- Gelenler eşlendi (d56a2754): `rehber_2187b`, `sehzade2`, `azap2`, `osm_cocuk`, ilk dalga 17 kişi, Hikmet. Tolga'nın
  kıyafetleri (`tolga_fessiz/pijama/kaftan`) G28'in; eşleme kancası değişmedi.
Animasyon iste: yok (dövüş Rig/LimbAnim aktarımında; KARAR 6).

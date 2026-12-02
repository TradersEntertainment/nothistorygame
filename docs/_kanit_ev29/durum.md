# G29 durum: BİTTİ

Dal `wip/ev29` (taban `wip/ist2-birlesik` 17301c64 = f5bbf0f7 + görev yazısı). Araç: Godot 4.4.1 başsız (`--import`, `tests/parse_check.tscn`).

## Faz 0: TAMAM

- Paket birleştirildi: `wip/gmekan-paket` f50af6c2 (ev2: 32 model + mekan2 sur parçaları). **`ev3` kiti pakette YOK** (2 Aralık 04:37 itibarıyla; `git ls-tree` ev3 = 0 dosya; `docs/_ajan/ev3/` kıyas sayfaları ve `tests/_model/ev_kare.gd` da yok).
- Parse: `PARSECHECK PASS scripts=388`.
- Harita: `docs/_kanit_ev29/harita.md` (eski dünya + özel yerler tablosu; Bölüm 24 v2: 8324 ev, 299 (v, tip) → 144 sınıf; kitin 363 → 171'i bütün bölümlerin birleşimi).
- Ölçü tablosu: `docs/_kanit_ev29/olcum.md` (ev2 32 model oyundaki ölçüsüyle: boy farkı istemden +%40..+%134; ev3 yok).
- ev2 → eski dünya (±%12, ya hep ya hiç): hiçbir yer tutmuyor (CityHouses 2/7, ByzCity 0/4, fallen_city 4/6, galata 3/10, petrion 1/2) → Faz C'de hepsi prosedürel kalır (rapor).
- Eşleme tablosu (varyant → model): ev3 olmadığından boş; kod hazır (`scripts/world/ist/ev_model.gd`: `uyeler` → aynı sınıf → en yakın sınıf ±%8 → prosedürel + `EV29 model_iste`).
- Pilot planı: ev3 dalgası gelince Bölüm 24 Ayasofya yolu (sokak göz hizası, 70 m tepe, 300 m, gece) + `tests/_ev29` sonda (dam/teras/sundurma üst yüzeyi ≤ 8 cm, cephe ≤ 15 cm) + başarım (önce|sonra). ev3 yokken v2 bayrağı kural gereği kapalı (KARARLARIM 5): `EV29 v2 etkin=false … eksik_anahtar=299`.

## Faz A: TAMAM (boru hattı; görsel pilot ev3 gelince)

ev3 olmadığından pilot GERÇEK modelle yapılamadı. Boru hattı, yalnız teste özel **vekil kip** (`G29EV_VEKIL=1`: her sınıfa adına göre bir ev2 modeli, prosedürel evin AABB'sine eksen başına gerili; sınıf başına tek model = ev3 ile aynı çizim yapısı) ile sınandı. Vekil kareler görsel sonuç DEĞİLDİR (ev2 oranı/cephe yönü tutmuyor).

Yer: Bölüm 24 dünyası (IstDunya), Ayasofya yolu; seçilen ev v=58 dükkân (sınıf `6.0|5.8|7.0|dukkan|0.7|kiremit|-`). Araç `tests/_ev29/ev_kare.tscn` (xvfb + opengl3, 1600×900), ayar koşucusu `tests/_ev29/ayar_kosu.sh`. Kareler `docs/_kanit_ev29/kare/{pilot,ayar,gece}/`, sayılar `docs/_kanit_ev29/basarim/*.txt`.

Başarım (çizim / üçgen / video MB; önce = aynı kod `EVMODEL=0`):

| bakış | önce | a: gölgesiz+hatsız, orta lod1 | b: 128 m hücre | c: orta lod2, gölgesiz | d: varsayılan (64 m, yakın 0–70 gölge+hat, orta 70–200 sade, 200 m ötesi lod2) |
|---|---|---|---|---|---|
| sokak göz 1,6 m | 748 / 2,79 M / 761 | 945 / 3,48 M | 1110 / 5,69 M | 840 / 3,43 M | 842 / 3,83 M / 877 |
| cephe 0,5 m | 820 / 3,06 M / 771 | 1091 | 1115 | 874 | 898 / 3,94 M / 885 |
| köşe | 751 / 3,04 M / 779 | 962 | 1096 | 838 | 857 / 4,08 M / 893 |
| 70 m tepe | 468 / 0,79 M / 783 | 543 | 763 | 551 | 519 / 1,29 M / 900 |
| 200 m geçiş | 829 / 2,96 M / 782 | 1033 | 957 | 849 | 826 / 3,08 M / 900 |
| 300 m uzak | 744 / 2,73 M / 778 | 966 | 926 | 782 | 787 / 2,95 M / 897 |

Varsayılan (d): çizim +78…+94 (bütçe +250), üçgen ×1,04…×1,64 (bütçe ×3), video belleği +100…+120 MB (bütçe +300). Dokulu orta ağ (lod1) 64 m hücrede malzeme başına yüzey çizdiği için +200…+270'e çıkıyordu (a); 200 m ötesi bu yüzden tek yüzeyli lod2 ağı (görünen renk kuralı aynı) — `G29EV_ORTA_LOD=1` eski seçenek.

- Gece (`kare/gece/`): pencere levhaları model evde modelin cephe yüzüne ışınla çekiliyor (`IstEvModel.isik_duzelt`); hayat_veri pencere/kandil/baca da modele (rr çekim sırası korunur). Önce 705–856 çizim, vekil 469–870.
- Renk kuralı: model evlerin uzak (lod2) ve 200–430 m ağları modelin ölçülen ortalama çatı/duvar rengine boyanır (`IstEvModel.uzak_ag`; vekilde boyamadan önceki fark en çok 0,274 = %27).
- Sonda (`ev_kare --sonda`, `sonda_olc`): vekilde beklendiği gibi tutmuyor (cephe +1,17 m, saçak +2,81 m); ölçüt kodda hazır, ev3 gelince sınıf başına koşulacak.
- Hedef 4: ardışık aynı model (vekil, sınıf başına tek model) 818/8420; sınıfta birden çok model gelirse `_sira_sec` önler. Ayna yapılmadı (rapor).
- Yükleme: model katmanı kurulumu 1,0–3,0 sn (8420 örnek, 444 hücre); `_cell_up` en uzun dilim önce 13,7, vekil 10,9–15,4 ms (önce de 6 ms üstü: mevcut durum).

## Faz B: TAMAM (kod bütün v2 şehrinde; varsayılan kapalı: ev3 yok)

- Kapsam: `IstSehir` v2 ev hücrelerinin hepsi (`_layers2` → `IstEvModel.hazirla/katmanlar`; `_cell_up`, `_mergeable`, ısınma, uzak katman `_mesh_for` → `uzak_ag`). Çarpışma `_cell_col`/`IstEvler.shapes` değişmedi. Çatı rotası parçaları (c_*) kapsam dışı (DÜZELTME 8).
- Mahalle dokusu: `mahalle_doku.gd` çiftlik (7×6×3,4 teras/kulübe) ve bağ kulübesi (4×4×2,2) YENI dışı; ya hep ya hiç kuralına katıldı (`DOKU_EVLERI`: ölçüsünde ev3 modeli yoksa v2 bayrağı kapalı + `EV29 model_iste yer=mahalle_doku`).
- Bağlama bölgeleri: hub (`byz_walls`: ByzCity evleri) ve 31o (`fallen31o`: fallen_city evleri) prosedürel kaldığı için o bölümlerde v2 evleri de modelsiz (`PROSEDUREL_BOLGE`; DÜZELTME 11).
- Gece ışıkları: `sehir.gd` pencere levhaları + `hayat_veri.gd` pencere/kandil/ikinci baca/fırın/demirci bacası model yüzeyine (ışın), `rr` sırası korunur; ölçülemeyen noktada ışık/baca kurulmaz. `hayat_uzak_isik.gd` uzak nokta ışıkları bugünkü gibi (KARARLARIM 4). Disk önbellek imzaları (`evler.gd _ob_yol`, `hayat_veri.gd`) eşleme dosyası + katalog + bayrakla.
- Bölüm 24 (ev3 yokken): `EV29 v2 etkin=false … eksik_anahtar=299` — davranış öncekiyle aynı (kanıt: Faz D testleri).

## Faz C: TAMAM (eski dünya ve özel yerler prosedürel kalır)

Ölçüm (`olcum.md`, ±%12 eksen başına, ya hep ya hiç): CityHouses 2/7, ByzCity 0/4, fallen_city 4/6, galata 3/10, petrion 1/2 ölçü tutar → hiçbir yer "hep" değil. Ayrıca petrion yanan evi ve 31o yanık evi oyun odalı setler (iç oda, pencere/delik ölçüleri oyuna bağlı): model konamaz. Karar: `CityHouses`/`CityPlan` (uzak şehir, Haliç, Galata görünüşü, Khalkedon), `ByzCity._house`, `galata.gd`, `fallen_city.gd`, `chapter31o` yanık ev, `petrion.gd`, `horn_world.gd` **prosedürel / bugünkü Kit evleri**; kod değişmedi. Gereken modeller rapor "model iste" listesinde.

## ev3 dalgaları (Faz A/B'ye ek; gerçek modelle)

- `wip/gmekan-paket` eaf4f88c birleştirildi: ev3 ilk iki dalga, 27 oturtulmuş model (hepsi sıra evi sınıfları; v 0–63; kit v'si oyunun v'siyle aynı, sınıf anahtarı `IstEvModel.sinif` ile tutuyor).
- Sonda (`tests/_ev29/sonda.tscn` → `scripts/world/ist/ev29_sonda.json`, `sonda.md`): 60 (model, v, tip) örneğinin 16'sı geçti; geçmeyen eşlenmez (prosedürel). Kalibrasyon: prosedürel kiremit saçağı çarpışmanın +0,19…+0,27 üstünde → kiremit saçağı görünen prosedürel saçağa göre ±0,15.
- Pilot (gerçek ev3, `EVMODEL=1`, Bölüm 24 dünyası, `kare/ev3/`): `modelli=340` ev; renk geçişi gündüz ΔRGB 0,018, gece 0,014 (TUTAR). Pilot kareleri sonda tablosunun ek kontrolünden önceki sürümüyle alındı (seçilen ev ev3_067 v=55 o sürümde geçiyordu; son tabloda sundurma yüzünden prosedürel).
- Ayar değişkenleri `G29EV_*` (check_keys `EV…_…` dizgelerini metin anahtarı sayıyordu).

## Faz D: TAMAM

- ev3 üçüncü dalga birleşti (`wip/gmekan-paket` 684999db + 24a40d09: 61 model, ayrıca kol modelleri). Sonda: 140 örnek / 20 geçen / 4 model tam (`sonda.md`).
- Testler (rapor §3): parse PASS; sözleşme altılısı birebir (13/8, 519/0/0/0, 7/7, ESYATEST PASS, 661, 1837); CITYCHECK 24/31o, STREET/WALK/FLIGHT/MAPCHECK PASS; ev bölümleri ×2 16/16 + 16/16; GMODEL=0 16/16; ZFIGHT 0 (ev bölümleri); tam paket 459 PASS, FAIL/TIMEOUT/VISAUDIT/YÜKLEME_KESİN 0 (rc=1'ler önceden var: 21o ZFIGHT, Bölüm 15 yük altı SCRIPT ERROR; ikisi de G26b koşularında aynı). ISTBOS şehir içi %0,9 (önceki durum).
- Başarım ve yükleme: rapor §4 (bütçe tutuyor; yükleme ılık +%2…+%10).
- Ayna eklendi (simetrik sınıflar), ardışık aynı model ev3'te 0.
- Rapor: `docs/_kanit_ev29/rapor.md`. Varsayılan: v2 model katmanı kural gereği KAPALI (ev3 kapsaması eksik), eski dünya prosedürel.

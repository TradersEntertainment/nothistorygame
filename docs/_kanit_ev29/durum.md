# G29 durum: SÜRÜYOR

Dal `wip/ev29` (taban `wip/ist2-birlesik` 17301c64 = f5bbf0f7 + görev yazısı). Araç: Godot 4.4.1 başsız (`--import`, `tests/parse_check.tscn`).

## Faz 0: TAMAM

- Paket birleştirildi: `wip/gmekan-paket` f50af6c2 (ev2: 32 model + mekan2 sur parçaları). **`ev3` kiti pakette YOK** (2 Aralık 04:37 itibarıyla; `git ls-tree` ev3 = 0 dosya; `docs/_ajan/ev3/` kıyas sayfaları ve `tests/_model/ev_kare.gd` da yok).
- Parse: `PARSECHECK PASS scripts=388`.
- Harita: `docs/_kanit_ev29/harita.md` (eski dünya + özel yerler tablosu; Bölüm 24 v2: 8324 ev, 299 (v, tip) → 144 sınıf; kitin 363 → 171'i bütün bölümlerin birleşimi).
- Ölçü tablosu: `docs/_kanit_ev29/olcum.md` (ev2 32 model oyundaki ölçüsüyle: boy farkı istemden +%40..+%134; ev3 yok).
- ev2 → eski dünya (±%12, ya hep ya hiç): hiçbir yer tutmuyor (CityHouses 2/7, ByzCity 0/4, fallen_city 4/6, galata 3/10, petrion 1/2) → Faz C'de hepsi prosedürel kalır (rapor).
- Eşleme tablosu (varyant → model): ev3 olmadığından boş; kod hazır (`scripts/world/ist/ev_model.gd`: `uyeler` → aynı sınıf → en yakın sınıf ±%8 → prosedürel + `EV29 model_iste`).
- Pilot planı: ev3 dalgası gelince Bölüm 24 Ayasofya yolu (sokak göz hizası, 70 m tepe, 300 m, gece) + `tests/_ev29` sonda (dam/teras/sundurma üst yüzeyi ≤ 8 cm, cephe ≤ 15 cm) + başarım (önce|sonra). ev3 yokken v2 bayrağı kural gereği kapalı (KARARLARIM 5): `EV29 v2 etkin=false … eksik_anahtar=299`.

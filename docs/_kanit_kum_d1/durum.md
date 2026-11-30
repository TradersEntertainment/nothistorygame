# KUM D1 durum: SÜRÜYOR (3–5. adım: editör + --autotest PASS; sırada kareler, kapak, kart, rapor)

Taban: `wip/ist2-birlesik` 45c9bfa6 (D0 + görev yazısı). Dal: `wip/kum_d1`.

## Doğrulananlar (kod okuması)
- Gizli menü: `creator_menu.gd:152` "kum" bölümü, ölçüm kartı; kapak `kum_olcum.png`.
- Ova: `asker_olcum.gd:110 _dunya()` (gök, güneş, 900 m levha "Ova", `Zemin.yore("ordugah", self)`, `kutu_zemin`, `WorldBoundaryShape3D`).
- Çadır: `ordugah_cadir.gd:641 ekle(host, kind, xf, renk, lod, ad)`; ölçüler `_tur` `sx/sz` (büyük 8×5,5, paşa 12×8); taban y 0,1.
- Ev: pişmiş yol `IstEvler.mesh(v, tip, lod)` + `shapes(v, tip)`; örnek `v` `IstEvler.ornekler(kat, …)` listesinden (şehirle aynı).
- Ağaç: `BitkiKit.dugum(tur, lod, olcek, kati)`; kök tabanı bilerek 0,25 m gömük (yamaç kuralı).
- Eşya: `Kit.prop_parts("Ad#renk")` (Dressing'in yolu) + `Props.solid_model`.
- At: `Horse.new(coat, cloth)` (canli_kit gövdesi).
- Merdiven: `Ladder.new(height, tilt, color)`.
- Asker: `Crowd.ottoman/byzantine` → `ArrayMesh`, `Crowd.material()`.
- Top: `arena.gd:349-362` görsel kopyalanacak.

## Bitenler
- Çekirdek: `katalog.gd` (KumKatalog, 15 kayıt), `belge.gd` (KumBelge, .kum v1), `yukleyici.gd` (KumSahne), `nokta.gd`, `tetik.gd`, `ova.gd` (KumOva; ölçüm sahnesi de kullanıyor), `kamera.gd` (KumKamera).
- `KUMKATALOG PASS kayit=15`, `KUMBELGE PASS`, ölçüm `AUTOTEST PASS`, ayrıştırma PASS, sözleşme üçlüsü aynı.

## Sıradaki
Editör sahnesi (`scenes/kum/editor.tscn`): palet, hayalet, seç/taşı/döndür/sil, geri al, nokta, tetik, F5/F9, --autotest.

## Editör (kayıt 3)
- `scenes/kum/editor.tscn` + `scripts/kum/editor.gd`: palet (15), hayalet, seç/sürükle-taşı, R/Shift+R, Del, Ctrl+Z/Y (200 adım), adlı nokta (4 tür), tetik (iki tık/sürükle), F5/F9, Farklı kaydet/Aç listesi, kirli uyarısı.
- `--autotest`: `KUMEDITOR PASS` + `AUTOTEST PASS chapter=kum_editor` (başsız). Dizeler `UI_KUM_ED_*` (47 satır, TR+EN) eklendi.

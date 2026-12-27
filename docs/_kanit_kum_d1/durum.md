# KUM D1 durum: BİTTİ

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


## Editör (kayıt 3)
- `scenes/kum/editor.tscn` + `scripts/kum/editor.gd`: palet (15), hayalet, seç/sürükle-taşı, R/Shift+R, Del, Ctrl+Z/Y (200 adım), adlı nokta (4 tür), tetik (iki tık/sürükle), F5/F9, Farklı kaydet/Aç listesi, kirli uyarısı.
- `--autotest`: `KUMEDITOR PASS` + `AUTOTEST PASS chapter=kum_editor` (başsız). Dizeler `UI_KUM_ED_*` (47 satır, TR+EN) eklendi.

## Son durum
- Kart + kapak (`kum_editor.png`, 1920×1080): `CREATORCHECK PASS cards=71`.
- `KUMKATALOG PASS kayit=15` (gövde tabanı ölçütü eklendi; kule ev bilinçli gömme 1,6 m), `KUMBELGE PASS`, editör `--autotest` ×2 PASS (+ pencereli kare koşusu PASS), ölçüm `AUTOTEST PASS`, `PARSECHECK PASS`.
- Sözleşme üçlüsü aynı: `SURSOZLESME PASS kalem=13 kesim=8`, `SUROYUN nokta=519 havada=0 gomuk=0 katida=0`, `ESYATEST PASS`.
- `QUICK=1` paketi KISMEN: 10 dakikalık iş sınırına sığmadı; koşulan parçalarda 0 FAIL (rapor §4).
- Kareler `kare/` (41 tam boy), sahibine üç kare `kare/sahip_*.jpg`. Ayrıntı: `rapor.md`.

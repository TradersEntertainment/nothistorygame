#!/bin/bash
# S1'in dalını al: yerel kit listesi (surum.json, skip-worktree) ve üretilmiş yer dosyaları geçici olarak kayıttaki hâline döner, birleşince geri kurulur.
#   S=<çalışma klasörü> IZGARA=… PARCA=… PYTHONPATH=… arac/birlestir.sh        (yalnız S1'in değiştirdiği dosyalar yazılır; başka değişikliklere dokunmaz)
set -e
cd "$(dirname "$0")/../../../.."; Y=assets/ist3d/ortak/surum.json
git fetch -q origin wip/semt-omurga
cp "$Y" "${S:?}/surum_yerel.json"
git update-index --no-skip-worktree "$Y"; git checkout -- "$Y" scripts/world/ist/semt/yer_s2a.gd scripts/world/ist/semt/yer_s2b.gd
git merge --no-edit FETCH_HEAD 2>&1 | tail -3 || true
python3 docs/_kanit_semt/s2/arac/kit_birlestir.py "$S/surum_yerel.json"
[ -d "$S/ortak_ara/p17" ] && python3 docs/_kanit_semt/s2/arac/p17_olcu.py "$S/ortak_ara"
git update-index --skip-worktree "$Y"
python3 docs/_kanit_semt/s2/arac/yer_yaz.py | tail -2
git log --oneline -2
# birleşen betikler ayrışıyor mu (S1'in yarım kaydı çekim sunucusunu düşürmesin)
"${GODOT:-godot}" --headless --path . res://tests/parse_check.tscn 2>&1 | grep -E "PARSECHECK|Parse Error" | grep -v "Could not resolve\|depended" | head -5
# yeni gelen doku içe aktarılmamışsa çizim dokusuz (zemin bembeyaz) kalır: eksik varsa bir kez içe aktar; çekim sunucusunun açık dünyası eskisini taşır, yeniden aç
ONCE="$(git rev-parse -q --verify ORIG_HEAD || git rev-parse HEAD)"
if ! python3 docs/_kanit_semt/s2/arac/ithal.py || [ -n "$(git diff --name-only "$ONCE" HEAD -- assets art | grep -iE '\.(png|jpg|webp)$' | head -1)" ]; then
	"${GODOT:-godot}" --headless --path . --import > "$S/import.log" 2>&1; python3 docs/_kanit_semt/s2/arac/ithal.py
fi

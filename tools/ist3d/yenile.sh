#!/usr/bin/env bash
# IST3D: ekiplerin son teslimini oyuna yeniden takar (birleştir → çevir → doku → gölgelendirici → gün → içe aktar).
#   tools/ist3d/yenile.sh <teslim kökü> <ara klasör> <katman klasörü (adı kat)> [ara evler klasörü]
#     teslim kökü: içinde pN/devir/ist3d/pN olan klasör (wip/ist3d-pN dallarının kopyası)
#     ara evler: P4 `cikti` vermeden, onun üretecinden çıkan evler (liste.json'da yer_tutucu; oyun kurmaz)
#   KATMAN=1: katmanları P1'in katman.py'siyle yeniden üretir (2 dk). EV=1: ara evleri P4'ün yanik.py'siyle yeniden üretir (15 sn)
set -e
cd "$(dirname "$0")/../.."
T="$1"; A="$2"; K="$3"; E="$4"
P1="$T/p1/devir/ist3d/p1"; P4="$T/p4/devir/ist3d/p4"
if [ -n "$E" ] && [ "$EV" = 1 ]; then
  mkdir -p "$E"
  (cd "$P4"; CIKTI="$E" python3 arac/yanik.py 1 3 9 sancak & CIKTI="$E" python3 arac/yanik.py 2 10 & CIKTI="$E" python3 arac/yanik.py 11 12 & wait) | grep "^ev31\|^sancak\|Err" | cut -c1-160
fi
KB="$(dirname "$K")/katbc"                     # P1 otur.py: katmanları motorun S3TC bloklarına önden oturtur (yoksa yakında bez dokusu çıkar)
if [ "$KATMAN" = 1 ]; then
  (cd "$P1/arac"; KAT="$K" python3 katman.py > "$K/kosu.log" 2>&1; tail -1 "$K/kosu.log")
  [ -f "$P1/arac/otur.py" ] && (cd "$P1/arac"; P1_IS="$(dirname "$K")" python3 otur.py | tail -c 8)
fi
[ -f "$KB/00_renk.png" ] && K="$KB"
python3 tools/ist3d/golgelendirici.py "$P1/cikti" scripts/world/ist
python3 tools/ist3d/gun_yaz.py "$T/p5/devir/ist3d/p5/cikti/gun.json"
python3 tools/ist3d/bolge.py "$T" "$A" ${E:+--yertutucu="$E"}
python3 tools/ist3d/doku.py "$T" "$K"
python3 -c "import sys; sys.path.insert(0,'tools/ist3d'); import tas_dil; tas_dil.palet_ek('assets/ist3d/doku/ist_palet.png')"
godot --headless --path . -s tools/ist3d/cevir.gd -- ara="$A" 2>&1 | grep "IST3D\|ERROR" || true
godot --headless --import --path . > "$A/import.log" 2>&1; echo "içe aktarma $?"

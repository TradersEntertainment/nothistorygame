#!/usr/bin/env bash
# G29b eğme tablosu: 4 paralel parça + birleştirme. GODOT=… tests/_ev29b/egme_kos.sh [ara_klasör]
set -u
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
ARA="${1:-/tmp/ev29b_egme}"
mkdir -p "$ARA"
for k in 0 1 2 3; do
  timeout 5400 "$GODOT" --headless --path . res://tests/_ev29b/egme.tscn -- --parca=$k/4 "--cikti=$ARA/p$k.json" > "$ARA/p$k.log" 2>&1 &
done
wait
python3 tests/_ev29b/egme_birlestir.py scripts/world/ist/ev29b_egme.json docs/_kanit_ev29b/egme_sinif.json "$ARA"/p0.json "$ARA"/p1.json "$ARA"/p2.json "$ARA"/p3.json
cat "$ARA"/p*.log | grep -E '^EGME' > docs/_kanit_ev29b/egme_satirlar.txt
grep -h EGME_OZET "$ARA"/p*.log

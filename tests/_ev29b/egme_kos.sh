#!/usr/bin/env bash
# G29b eğme tablosu: 4 paralel parça + birleştirme. GODOT=… tests/_ev29b/egme_kos.sh [ara_klasör]
set -u
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
ARA="${1:-/tmp/ev29b_egme}"
mkdir -p "$ARA"
N="${PAR:-3}"
for k in $(seq 0 $((N - 1))); do
  timeout 5400 "$GODOT" --headless --path . res://tests/_ev29b/egme.tscn -- --parca=$k/$N "--cikti=$ARA/p$k.json" > "$ARA/p$k.log" 2>&1 &
done
wait
python3 tests/_ev29b/egme_birlestir.py scripts/world/ist/ev29b_egme.json docs/_kanit_ev29b/egme_sinif.json $(for k in $(seq 0 $((N - 1))); do echo "$ARA/p$k.json"; done)
cat "$ARA"/p*.log | grep -E '^EGME' > docs/_kanit_ev29b/egme_satirlar.txt
grep -h EGME_OZET "$ARA"/p*.log

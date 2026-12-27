#!/usr/bin/env bash
# G34c HIZ: düz yolda kararlı yürüyüşte temas başına kayma, 5 model × hız (m/sn). Ekransız, --fixed-fps 30.
# Kullanım: GODOT=... tests/_ayak34c/hiz.sh <çıktı dizini> [kişi ...]   (varsayılan nihat fatih asker theodoros kadin)
set -u
GODOT="${GODOT:-godot}"
OUT="$1"; shift
K="$(cd "$(dirname "$0")/../.." && pwd)"
mkdir -p "$OUT"
KL="${*:-nihat fatih asker theodoros kadin}"
for k in $KL; do
  for v in 0.50 0.75 1.00 1.25 1.50 1.75 2.00 2.25 2.50 2.75 3.00 3.25 3.50 3.75 4.00 4.25 4.50; do
    OLCU34C=1 timeout 200 "$GODOT" --headless --fixed-fps 30 --path "$K" res://tests/_ayak34/sahne.tscn -- --g34=hiz:$k --g34-hiz=$v > "$OUT/${k}_$v.log" 2>&1 &
    while [ "$(jobs -r | wc -l)" -ge "${PAR:-3}" ]; do wait -n; done
  done
done
wait
python3 "$K/tests/_ayak34c/hiz_tablo.py" "$OUT"

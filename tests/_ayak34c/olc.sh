#!/usr/bin/env bash
# G34c: deney sahnesinde merdiven/dönüş ölçüsü (ekransız, --fixed-fps 30, OLCU34C=1) ve özet.
# Kullanım: GODOT=... tests/_ayak34c/olc.sh <çıktı dizini> <etiket> [durum:kisi ...]
#   (varsayılan: merdiven, inis, donus, yurudon, egim × nihat, fatih, asker)
# Proje kökü PROJE ile değiştirilebilir (taban kopyası).
set -u
GODOT="${GODOT:-godot}"
OUT="$1"; ET="$2"; shift 2
K="$(cd "$(dirname "$0")/../.." && pwd)"
P="${PROJE:-$K}"
mkdir -p "$OUT"
if [ $# -gt 0 ]; then L="$*"; else
  L=""; for d in merdiven inis donus yurudon egim; do for k in nihat fatih asker; do L="$L $d:$k"; done; done
fi
for dk in $L; do
  ad="${dk/:/_}"
  OLCU34C=1 timeout 300 "$GODOT" --headless --fixed-fps ${FPS:-30} --path "$P" res://tests/_ayak34/sahne.tscn -- --g34="$dk" ${EKARG:-} > "$OUT/${ET}_$ad.log" 2>&1 &
  while [ "$(jobs -r | wc -l)" -ge "${PAR:-3}" ]; do wait -n; done
done
wait
python3 "$K/tests/_ayak34c/olcu_ozet.py" $(for dk in $L; do echo "$OUT/${ET}_${dk/:/_}.log"; done)

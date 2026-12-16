#!/usr/bin/env bash
# G34d: deney sahnesinde ağ tabanından temas kayması (TABAN34D=1) + G34c ölçüsü (OLCU34C=1), ekransız --fixed-fps 30.
# Kullanım: GODOT=... tests/_ayak34d/olc.sh <çıktı dizini> <etiket> durum:kisi[:hiz] ...
#   (hiz durumunda üçüncü alan m/sn). PROJE ile başka proje kökü (taban kopyası). PAR paralel (varsayılan 3).
set -u
GODOT="${GODOT:-godot}"
OUT="$1"; ET="$2"; shift 2
K="$(cd "$(dirname "$0")/../.." && pwd)"
P="${PROJE:-$K}"
mkdir -p "$OUT"
for dk in "$@"; do
  IFS=: read -r d k h <<< "$dk"
  ad="${d}_${k}${h:+_$h}"
  ek=""
  [ -n "$h" ] && ek="--g34-hiz=$h"
  TABAN34D=1 OLCU34C=1 timeout 300 "$GODOT" --headless --fixed-fps ${FPS:-30} --path "$P" res://tests/_ayak34/sahne.tscn -- --g34="$d:$k" $ek ${EKARG:-} > "$OUT/${ET}_$ad.log" 2>&1 &
  while [ "$(jobs -r | wc -l)" -ge "${PAR:-3}" ]; do wait -n; done
done
wait
python3 "$K/tests/_ayak34d/taban_ozet.py" "$OUT"/${ET}_*.log

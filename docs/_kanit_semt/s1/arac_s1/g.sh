#!/bin/bash
# g.sh <proje: taban|dal> <günlük adı> <veri klasörü> <godot argümanları...>  (başsız; aynı anda en çok 2: bellek 16 GB, her biri 2–3 GB)
S=/tmp/claude-0/s/977169568003/scratchpad
P=$S/$1; [ "$1" = dal ] && P=/home/user/nothistorygame
L=$S/log/$2.txt; export XDG_DATA_HOME=$S/veri_$3; mkdir -p $XDG_DATA_HOME; shift 3
: > $L
while true; do
  exec 8>$S/bas1.kilit; flock -n 8 && break
  exec 8>$S/bas2.kilit; flock -n 8 && break
  sleep 2
done
T0=$(date +%s); timeout ${SURE:-1500} $S/godot/Godot_v4.4.1-stable_linux.x86_64 --headless --path $P "$@" > $L 2>&1 8>&-; echo "CIKIS $? sure=$(( $(date +%s)-T0 ))" >> $L

#!/bin/bash
# oyn.sh AGAC CIKTI BOLUM KARE : oyuncu yolu (autotest yok)
G=/tmp/claude-0/s/759067349743/scratchpad/godot/godot
K=/tmp/claude-0/s/759067349743/scratchpad/kur
u1=$(cut -d' ' -f1 /proc/loadavg)
XDG_DATA_HOME=$K/xdg_a timeout 400 $G --headless --fixed-fps 60 --path $K/$1 res://tests/_hiz44/takilma.tscn -- --chapter=$3 --tk=$K/$2.csv --tkkare=$4 > $K/$2.log 2>&1
echo "$2 cikis=$? yuk $u1 -> $(cut -d' ' -f1 /proc/loadavg) betikhata=$(grep -c 'SCRIPT ERROR' $K/$2.log)"

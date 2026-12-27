#!/bin/bash
# poz.sh <proj> <ad> [ENV=1 ...] : kumaş poz dökümü (yürüyüşler)
p=$1; a=$2; shift 2; cd /root/is/$p; t0=$(date +%s)
env "$@" timeout 3000 /root/godot/Godot_v4.4.1-stable_linux.x86_64 --headless --fixed-fps 30 --path . res://tests/_kumas43/poz_dok.tscn -- --gderi=1 cikti=/root/is/poz/$a hareketler=dur,kalkis,yuru,yuru_hizli > /root/is/log/poz_$a.txt 2>&1
echo "$a rc=$? sn=$(( $(date +%s)-t0 )) $(ls /root/is/poz/$a/*.json | wc -l) $(du -sh /root/is/poz/$a | cut -f1) $(grep -c 'SCRIPT ERROR' /root/is/log/poz_$a.txt)"

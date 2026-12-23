#!/bin/bash
# kare.sh <çıktı> <bölüm:kareler>...   (tek ekranlı Godot, sırayla)
cd /home/user/nothistorygame; O=$1; shift; mkdir -p "$O"
for q in "$@"; do b=${q%%:*}; y=${q#*:}; [ "$y" = "$q" ] && y=""
 BOLUM=$b YALNIZ=$y timeout 600 xvfb-run -a godot --path . res://tests/_cevre/ordugah_kare.tscn --resolution ${COZ:-1600x900} -- out="$O" > "$O/_$b.log" 2>&1
 grep -a "^KUR\|^KARE\|^BAK\|^DOKUM\|^TUR\|^  \[\|SCRIPT ERROR\|SHADER ERROR\|Parse Error" "$O/_$b.log"
done
echo KARE_BITTI

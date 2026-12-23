#!/bin/bash
# kare.sh <çıktı klasörü> <argümanlar…>   (KOK: anlık kopya)
O=$1; shift; cd ${KOK:-/home/user/nothistorygame}
xvfb-run -a -s "-screen 0 1920x1200x24" godot --rendering-driver opengl3 --audio-driver Dummy --resolution 1600x900 --fixed-fps 30 --path . res://tests/_cevre/bizans_kare.tscn -- --out=$O "$@" > $O.log 2>&1
grep -E "BIZKARE|SCRIPT ERROR|Parse Error|SHADER ERROR" $O.log | head -40

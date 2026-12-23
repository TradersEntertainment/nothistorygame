#!/bin/bash
# kare_g.sh <çıkış> <kameralar> : GARAJ2'nin garajıyla deneme projesinde kareler (1600x900, yazılımsal GL)
export CEVRE3D=1 DISARI=1 YALNIZ=$2 ISIN=${ISIN:-6} BEKLE=${BEKLE:-2}
cd /root/is/kucuk_dal && timeout ${SURE:-600} xvfb-run -a -s "-screen 0 1600x900x24" /root/is/gd/godot --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --resolution ${COZ:-1600x900} ${SAHNE:-res://tests/_cevre/garaj_kare.tscn} -- out=$1 2>&1 | grep -E "KARE|SCRIPT ERROR|Parse Error|SHADER|rror:.*(sokak|shader|line)|  *at: " | grep -v "at: .*core/"

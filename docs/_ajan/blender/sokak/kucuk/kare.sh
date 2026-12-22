#!/bin/bash
# kare.sh <çıkış> <kameralar> : küçük projede kareler (1600x900, yazılımsal GL)
export CEVRE3D=1 DISARI=1 YALNIZ=$2 ISIN=${ISIN:-6} BEKLE=${BEKLE:-2}; out=$1
cd /root/is/kucuk && timeout ${SURE:-900} xvfb-run -a -s "-screen 0 1600x900x24" /root/is/gd/godot --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --resolution 1600x900 -- out=$out 2>&1 | grep -E "KARE|SCRIPT ERROR|Parse Error|SHADER|rror:.*(sokak|shader|line)|  *at: " | grep -v "at: .*core/"

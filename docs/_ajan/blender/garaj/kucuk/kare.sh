#!/bin/bash
# kare.sh <çıkış dizini> [kamera,kamera] [DISARI] : küçük projede kareler (1600x900, yazılımsal GL)
export CEVRE3D=1 YALNIZ=${2:-oyuncu,hikmet,sol,sag,panel,kapi}; [ -n "$3" ] && export DISARI=$3
cd /root/is/kucukg && timeout ${SURE:-280} xvfb-run -a -s "-screen 0 1600x900x24" /root/is/gd2/godot --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --resolution 1600x900 -- out=$1 2>&1 | grep -E "^KARE|SCRIPT ERROR|Parse Error|SHADER ERROR|yok:"

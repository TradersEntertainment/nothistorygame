#!/bin/bash
# kare.sh <çıkış> [YALNIZ] : küçük projede kareler (1600x900, yazılımsal GL)
export CEVRE3D=1; out=$1; export YALNIZ=${2:-1,2,3,4,5,6,7}
cd /root/is/kucuk && timeout ${SURE:-900} xvfb-run -a -s "-screen 0 1600x900x24" /root/is/gd/godot --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --resolution 1600x900 ${SAHNE:-} -- out=$out 2>&1 | grep -E "KARE|SCRIPT ERROR|Parse Error|KURULUM|ERROR|YER" | sort | uniq -c | sort -rn | head -${SAT:-40}

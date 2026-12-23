#!/bin/bash
# kare.sh <çıkış> [ek argümanlar] : küçük projede kareler (1600x900, yazılımsal GL)
export CEVRE3D=1; out=$1; shift
cd ${KUCUK:-/root/is/kucuk} && timeout ${SURE:-600} xvfb-run -a -s "-screen 0 1600x900x24" /root/is/gd/godot --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --resolution 1600x900 --fixed-fps 30 -- out=$out "$@" 2>&1 | grep -E "KARE|SHADER ERROR|SCRIPT ERROR|Parse Error|KURULUM" 

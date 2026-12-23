#!/bin/bash
# ser.sh <proj> <etiket> <kip> <modeller> [ek argümanlar]
P=/root/is/w43/$1; O=/root/is/w43/ser/$2; K=$3; M=$4; shift 4
mkdir -p $O; cd $P
FPS=15; for a in "$@"; do case $a in fps=*) FPS=${a#fps=};; esac; done
timeout 280 xvfb-run -a -s "-screen 0 640x480x24" /root/is/godot/godot --rendering-driver opengl3 --fixed-fps 60 --path . res://tests/_g37/serit43.tscn -- kare=$O kip=$K modeller=$M "$@" > $O/log_$K.txt 2>&1
grep -h "KAY43\|SCRIPT ERROR\|Parse Error" $O/log_$K.txt | head -20
/root/is/venv/bin/python3 -I tools/hareket37/serit43.py $O $K $FPS

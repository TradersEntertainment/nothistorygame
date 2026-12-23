#!/bin/bash
# yan37.sh <proj> <surum> <modeller> <kip> [ENV..] : profil sırası
p=$1; s=$2; m=$3; k=$4; shift 4; mkdir -p /root/is/kare/$s; cd /root/is/$p
env "$@" xvfb-run -a -s "-screen 0 1600x560x24" timeout 300 /root/godot/Godot_v4.4.1-stable_linux.x86_64 --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 30 --path . res://tests/_g37/kare37.tscn -- --gderi=1 kare=/root/is/kare/$s kip=$k modeller=$m bas=2.4 adet=1 ara=0.5 > /root/is/log/yan_$s.txt 2>&1
echo "$s rc=$? $(ls /root/is/kare/$s | tail -3 | tr '\n' ' ')"

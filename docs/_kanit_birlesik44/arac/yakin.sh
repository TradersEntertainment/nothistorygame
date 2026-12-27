#!/bin/bash
# yakin.sh <proj> <surum> <model> <kip> <aci> <fov> <cy> [ENV..]
p=$1; s=$2; m=$3; k=$4; a=$5; f=$6; cy=$7; shift 7; mkdir -p /root/is/kare/$s; rm -f /root/is/kare/$s/*; cd /root/is/$p
env "$@" xvfb-run -a -s "-screen 0 1600x700x24" timeout 300 /root/godot/Godot_v4.4.1-stable_linux.x86_64 --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 30 --path . res://tests/_g37/sirt.tscn -- --gderi=1 kare=/root/is/kare/$s kip=$k aci=$a modeller=$m fov=$f cy=$cy bas=2.4 adet=1 ara=0.5 > /root/is/log/yakin_$s.txt 2>&1
echo "$s rc=$? $(grep -c 'SCRIPT ERROR' /root/is/log/yakin_$s.txt)"

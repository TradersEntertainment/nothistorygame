#!/bin/bash
p=$1; s=$2; a=$3; shift 3; cd /root/is/$p
env "$@" xvfb-run -a -s "-screen 0 2000x460x24" timeout 580 /root/godot/Godot_v4.4.1-stable_linux.x86_64 --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 30 --path . res://tests/_g37/hepsi.tscn -- --gderi=1 kare=/root/is/kare/$s aci=$a > /root/is/log/hepsi_$s.txt 2>&1
echo "$s rc=$? $(ls /root/is/kare/$s | wc -l) $(grep -c 'SCRIPT ERROR' /root/is/log/hepsi_$s.txt)"

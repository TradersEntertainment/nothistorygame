#!/bin/bash
# kos.sh <bolum> <out> [YALNIZ] : kare çek (llvmpipe, xvfb)
cd /home/user/nothistorygame; mkdir -p "$2"
B=$1; O=$2; Y=$3; N=$((90+RANDOM%800))
BOLUM=$B YALNIZ=$Y timeout 900 xvfb-run -a -n $N -s "-screen 0 1600x900x24" /root/araclar/Godot_v4.4.1-stable_linux.x86_64 --path . --rendering-driver opengl3 --resolution 1600x900 --audio-driver Dummy res://tests/_cevre/batarya_kare.tscn -- out=$O > $O/log_$B.txt 2>&1
grep -E "KARE|SCRIPT ERROR|ERROR" $O/log_$B.txt | sort | uniq -c | sort -rn | head -20

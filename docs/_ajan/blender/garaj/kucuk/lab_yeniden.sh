#!/bin/bash
# deneme penceresini kapatıp yeni betiklerle açar (yalnız kendi başlattığım süreç: pid dosyasından)
cp /home/user/nothistorygame/scripts/level/{garaj_model,mirror}.gd /root/is/kucukg/scripts/level/; export DISARI=${1:-0}
[ -f /root/is/lab/pid ] && for p in $(cat /root/is/lab/pid); do kill $p 2>/dev/null; done; sleep 1.5; : > /root/is/lab/lab.log
cd /root/is/kucukg; rm -f /root/is/lab/komut.json; export CEVRE3D=1
nohup xvfb-run -a -s "-screen 0 1600x900x24" /root/is/gd2/godot --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --resolution 960x540 res://tests/_cevre/lab.tscn > /root/is/lab/lab.log 2>&1 &
sleep 2; pgrep -f "lab.tscn" > /root/is/lab/pid
for i in $(seq 90); do grep -q "LAB HAZIR" /root/is/lab/lab.log && break; sleep 0.5; done; grep -aE "SCRIPT ERROR|Parse|SHADER ERROR|garaj_model|LAB HAZIR" /root/is/lab/lab.log | head; grep -a -B2 -A12 "SHADER ERROR" /root/is/lab/lab.log | cut -c1-200 | head -30

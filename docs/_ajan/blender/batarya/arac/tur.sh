#!/bin/bash
# tur.sh <out> [YALNIZ20] : içe aktar, parse, iki koşu
cd /home/user/nothistorygame; G=/root/araclar/Godot_v4.4.1-stable_linux.x86_64; mkdir -p $1
timeout 600 $G --headless --import --path . > /root/is/import.txt 2>&1
timeout 500 $G --headless --path . res://tests/parse_check.tscn 2>&1 | grep -E "PARSECHECK|SCRIPT ERROR|Parse|SHADER" | head -40 > $1/parse.txt
/root/is/kos.sh 20o $1 $2 > $1/o.txt 2>&1 &
/root/is/kos.sh 32o $1 > $1/o2.txt 2>&1 &
wait; echo BITTI > $1/bitti

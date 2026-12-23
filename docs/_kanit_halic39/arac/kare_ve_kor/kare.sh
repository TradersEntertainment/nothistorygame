#!/bin/bash
# kare.sh <MUTLAK çıktı dizini> "<ad1,ad2>" : deneme karesi (oyuncu yan boydan namlu kayik disdan sehir kopru). Dört kare yaklaşık 2,3 dk; aynı anda en çok iki oyun koşusu.
# Yalnız adlar verilince HIZLI=1 bekleme çizimini kapatır. Sonuç: <dizin>/<ad>.jpg, günlük <dizin>.log
cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"; mkdir -p "$1"; rm -f "$1"/*.jpg
HIZLI=1 YALNIZ=$2 timeout 280 xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 1600x900 res://tests/_cevre/sur_kare.tscn -- out=$1 > $1.log 2>&1
grep -E "KARE|SCRIPT ERROR|SHADER ERROR|pisti|Parse" $1.log | sort | uniq -c | head -20

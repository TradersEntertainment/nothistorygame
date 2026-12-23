#!/bin/bash
# cek.sh <ad> <kare argümanları…>: sıraya girer (aynı anda tek ekranlı Godot), çevirir, anlık kopya alır, çeker
A=$1; shift; exec 9>/home/user/is/cek.kilit
cd /home/user/nothistorygame; [ -n "$IMP" ] && godot --headless --import --path . > /home/user/is/import3.log 2>&1
godot --headless --path . -s docs/_ajan/blender/bizans/cevir_f2.gd -- ara=/home/user/is/f2 ${SEC:+sec=$SEC} 2>&1 | grep -E "hata=[1-9]|ERROR"
flock 9; /home/user/is/anlik.sh kare_$A > /dev/null; rm -rf /home/user/is/k/$A; KOK=/home/user/is/kare_$A /home/user/is/kare.sh /home/user/is/k/$A "$@"; rm -rf /home/user/is/kare_$A

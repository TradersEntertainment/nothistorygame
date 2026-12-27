#!/usr/bin/env bash
# kadro_tara.sh <etiket> --kim=a,b|hepsi [--out=<klasör>] [--haric=fatih,tolga,nihat] [--boy=480]: kadro taraması (tests/_cevre/kadro_tara.gd), kişi başına 8 görünüş → <out>/<ad>.jpg
source C:/oyun/arac/sira.sh
e=$1; shift; export MSYS_NO_PATHCONV=1 APPDATA='D:\oyun_gecici\appdata\kadrot_'$e; mkdir -p D:/oyun_gecici/appdata/kadrot_$e D:/oyun_gecici/KADRO; cd C:/oyun/otr
kos ${SURE:-1500} C:/oyun/log/kadrot_$e.txt C:/oyun/godot/Godot_v4.4.1-stable_win64_console.exe --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 1080x1080 --position -6000,-1430 res://tests/_cevre/kadro_tara.tscn -- "$@"
echo "$e rc=$? kisi=$(grep -ac '^KADROTARA ' C:/oyun/log/kadrot_$e.txt) yok=$(grep -ac '^KADROTARA .* YOK' C:/oyun/log/kadrot_$e.txt) hata=$(grep -ac 'SCRIPT ERROR' C:/oyun/log/kadrot_$e.txt) $(grep -a 'KADROTARA BITTI' C:/oyun/log/kadrot_$e.txt)"

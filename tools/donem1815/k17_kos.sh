#!/usr/bin/env bash
# k17_kos.sh kare|film <ad> <sahne.tscn> [arguman…] : 1815 uğrağının görüntülü koşusu (oyun kuyruğundan). kare: hızlı, sessiz, kareler sahnenin
#   kendi yerine; film: 1920x1080, 30 kare/sn sesli ham kayıt → C:/oyun/fragman/kayit/<ad>.avi + .log
is=$1; ad=$2; sahne=$3; shift 3; [ $is = film ] && ONE_AL=1; source C:/oyun/arac/sira.sh; K=C:/oyun/fragman/kayit
export MSYS_NO_PATHCONV=1 APPDATA='D:\oyun_gecici\appdata\k17_'$ad; mkdir -p D:/oyun_gecici/appdata/k17_$ad $K; cd C:/oyun/otr; t=$EPOCHSECONDS; L=$K/$ad.log
G="C:/oyun/godot/Godot_v4.4.1-stable_win64_console.exe --path . --rendering-driver opengl3 --resolution ${COZ:-1920x1080} --position -6000,-1430"
if [ $is = film ]; then kos ${SURE:-2700} $L $G --write-movie $K/$ad.avi --fixed-fps 30 res://tests/_cevre/$sahne -- "$@"
else L=C:/oyun/log/k17_$ad.txt; kos ${SURE:-700} $L $G --audio-driver Dummy res://tests/_cevre/$sahne -- "$@"; fi
echo "$ad rc=$? $((EPOCHSECONDS-t)) sn hata=$(grep -ac 'SCRIPT ERROR' $L)"; grep -a "^K1[567]\|SCRIPT ERROR\|   at: " $L | grep -v TARA | cut -c1-170 | tail -${N:-90}

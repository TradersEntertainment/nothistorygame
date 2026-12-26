#!/usr/bin/env bash
# k15_film.sh <ad> [ek…] : 1815 kapisinin sesli filmi (1920x1080, 30 kare/sn) → C:/oyun/fragman/kayit/<ad>.avi + .log ; ek: --an=islak gibi (o andan baslar)
ad=$1; shift; ONE_AL=1; source C:/oyun/arac/sira.sh; K=C:/oyun/fragman/kayit
export MSYS_NO_PATHCONV=1 APPDATA='D:\oyun_gecici\appdata\fragman_'$ad; mkdir -p D:/oyun_gecici/appdata/fragman_$ad $K; cd C:/oyun/otr; t=$EPOCHSECONDS
kos ${SURE:-2700} $K/$ad.log C:/oyun/godot/Godot_v4.4.1-stable_win64_console.exe --path . --rendering-driver opengl3 --resolution ${COZ:-1920x1080} --position -6000,-1430 --write-movie $K/$ad.avi --fixed-fps 30 res://tests/_cevre/kapak_aday.tscn -- --bolum=3 --out=C:/oyun/kare/kapak --adet=0 --bekle=${BEKLE:-20} --kodbekle=900 '--kod=var t = load("res://tests/_cevre/k15_film.gd").new()|t.ch = ch|ch.get_tree().root.add_child.call_deferred(t)' "$@"
echo "$ad rc=$? $((EPOCHSECONDS-t)) sn $(du -m $K/$ad.avi | cut -f1) MB hata=$(grep -ac 'SCRIPT ERROR' $K/$ad.log)"; grep -a "^K15" $K/$ad.log | cut -c1-150

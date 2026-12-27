#!/bin/bash
# kare.sh <proj> <surum> <kip> args... : serit43 kareleri /root/is/kare/<surum>/
P=$1; S=$2; K=$3; shift 3; mkdir -p /root/is/kare/$S; cd $P
xvfb-run -a -s "-screen 0 640x360x24" timeout 560 /root/godot/Godot_v4.4.1-stable_linux.x86_64 --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --path . res://tests/_g37/serit43.tscn -- kare=/root/is/kare/$S kip=$K on34=1 modeller=H:hikmet,nihat2,fatih,asker_yeniceri,biz_kadin2 "$@" > /root/is/log/kare_${S}_$K.txt 2>&1
echo "$S $K rc=$? err=$(grep -c 'SCRIPT ERROR' /root/is/log/kare_${S}_$K.txt)"

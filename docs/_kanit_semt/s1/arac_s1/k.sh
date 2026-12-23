#!/bin/bash
# k.sh <taban|dal> <günlük> <GxY> <kare argümanları...>: ekranlı kare koşusu (aynı anda tek)
S=/tmp/claude-0/s/977169568003/scratchpad; P=$S/$1; [ "$1" = dal ] && P=/home/user/nothistorygame
L=$S/log/$2.txt; B=$3; shift 3; export XDG_DATA_HOME=$S/veri_k; mkdir -p $XDG_DATA_HOME
T0=$(date +%s); flock $S/ekran.kilit timeout ${SURE:-1700} xvfb-run -a -s "-screen 0 ${B}x24" $S/godot/Godot_v4.4.1-stable_linux.x86_64 --path $P --rendering-driver opengl3 --audio-driver Dummy --resolution $B ${SAHNE:-res://tests/_ist/semt_kare.tscn} -- "$@" > $L 2>&1; echo "CIKIS $? sure=$(( $(date +%s)-T0 ))" >> $L

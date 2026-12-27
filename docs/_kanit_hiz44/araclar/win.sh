#!/bin/bash
# win.sh çıktı kit|0 godot-args... : resmî Windows Godot'u wine altında koşar
S=/tmp/claude-0/s/759067349743/scratchpad; cd ${KOKU:-/home/user/hiz_c}; unset TMPDIR; export LC_ALL=C.UTF-8; export WINEPREFIX=$S/wineprefix WINEDEBUG=-all
o=$1; export GDERI_HIZ_KIT="Z:$(echo $2 | tr / '\\')"; shift 2
timeout ${SN:-110} /usr/lib/wine/wine64 $S/godot_win/Godot_v4.4.1-stable_win64.exe --headless --fixed-fps 60 --path . "$@" > $o 2>&1; echo "çıkış $?" >> $o

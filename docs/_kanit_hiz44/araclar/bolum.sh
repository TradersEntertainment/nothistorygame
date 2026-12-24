#!/bin/bash
# bolum.sh etiket bolum varyant kip(yerel|gd) [kok]
S=/tmp/claude-0/s/759067349743/scratchpad; cd ${5:-/home/user/nothistorygame}; mkdir -p $S/bol; b=$(date +%s); L=$S/bol/$1_$4.txt
[ $4 = yerel ] && export GDERI_HIZ_KIT=${KIT:-$S/kit_a.so}
timeout ${SN:-1700} $S/godot/godot --headless --fixed-fps 60 --path . -- --chapter=$2 --autotest${3:+=$3} > $L 2>&1; echo "$1 $4 çıkış=$? $(( $(date +%s)-b ))s SCRIPT_ERROR=$(grep -c 'SCRIPT ERROR' $L) $(grep AUTOTEST $L | tail -1 | cut -c1-150)" >> $S/bol/sonuc.txt

#!/bin/bash
# eski ve yerel yol aynı anda, sonra kıyas: cift.sh ad args...
S=/tmp/claude-0/s/759067349743/scratchpad; cd ${KOKU:-/home/user/nothistorygame}; G=$S/godot/godot; ad=$1; shift
export GDERI_HIZ_KIT=${KIT:-$S/derleme/libhiz.so}
timeout ${SN:-110} $G --headless --fixed-fps 60 --path . res://tests/_hiz44/hiz.tscn -- "$@" mod=dok dosya=$S/y_$ad.bin > $S/y_$ad.txt 2>&1 & 
P=$!
GDERI_HIZ0=1 timeout ${SN:-110} $G --headless --fixed-fps 60 --path . res://tests/_hiz44/hiz.tscn -- "$@" mod=dok dosya=$S/e_$ad.bin > $S/e_$ad.txt 2>&1
wait $P
grep -E "HIZ yerel|SCRIPT ERROR|Parse|signal 11|crash" $S/y_$ad.txt | sort | uniq -c | sort -rn | head -${N:-12} | cut -c1-220
grep -q 'HIZ yerel yol açık' $S/y_$ad.txt || { echo 'KIYAS GEÇERSİZ: yerel yol açılmadı'; exit 1; }
python3 tests/_hiz44/kiyas.py $S/e_$ad.bin $S/y_$ad.bin | head -8

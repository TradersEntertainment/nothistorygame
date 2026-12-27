#!/bin/bash
# dok.sh etiket ORTAM -- arg...
S=/tmp/claude-0/s/759067349743/scratchpad; cd /home/user/hiz_a; e=$1; o=$2; shift 2
env $o timeout 170 $S/godot/godot --headless --fixed-fps 60 --path . $S/a/uz.tscn -- mod=dok isin=0 dosya=$S/uzak/$e.bin "$@" > $S/uzak/$e.txt 2>&1
echo "$e SE=$(grep -c 'SCRIPT ERROR' $S/uzak/$e.txt)"

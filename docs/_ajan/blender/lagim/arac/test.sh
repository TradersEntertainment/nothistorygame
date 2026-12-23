#!/bin/bash
# test.sh <çıktı> : lağım ekibinin zorunlu koşuları
cd "$(dirname "$0")/../../../../.."; o=$1; shift; mkdir -p $o; export G=${GODOT:-godot} o
bir() { c=${1%%:*}; v=${1#*:}; ad=${c}_${v#=}; timeout ${TS:-420} $G --headless --max-fps 20 --path . -- --chapter=$c --autotest$v > $o/$ad.txt 2>&1; r=$?; echo "$ad rc=$r $(grep -c 'AUTOTEST PASS' $o/$ad.txt) PASS · SCRIPT ERROR $(grep -c 'SCRIPT ERROR' $o/$ad.txt) · AUDIT $(grep -cE '^(VISAUDIT|KAVRAMAAUDIT|HELDAUDIT|ARMAUDIT|WALKTHRU) ' $o/$ad.txt) · ESYA $(grep -E 'ESYAAUDIT' $o/$ad.txt | tail -1)"; }
export -f bir
L=("$@"); [ ${#L[@]} -eq 0 ] && L=("10l:" "10l:=collapse" "10l:=retreat" "10l:=leb" "21o:" "21o:=ear" "21:" "21:=fight" "21:=captive" "9:=lagim")
timeout 120 $G --headless --path . res://tests/parse_check.tscn 2>&1 | grep -E "PARSECHECK|Parse Error|Compile Error"
printf '%s\n' "${L[@]}" | xargs -P 4 -I{} bash -c 'bir {}'

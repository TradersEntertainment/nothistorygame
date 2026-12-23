#!/bin/bash
# test.sh <çıktı dizini> : PARSECHECK + yedi bölüm, aynı anda iki koşu
cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"; O=$1; mkdir -p $O; rm -f $O/*
kos() { b=$1; t0=$(date +%s); timeout 900 godot --headless --max-fps 20 --path . -- --chapter=$b --autotest > $O/c$b.txt 2>&1; k=$?
 echo "$b kod=$k sn=$(( $(date +%s)-t0 )) PASS=$(grep -c 'PASS' $O/c$b.txt) FAIL=$(grep -cE 'FAIL|TIMEOUT' $O/c$b.txt) SCRIPT=$(grep -c 'SCRIPT ERROR' $O/c$b.txt) $(grep -hoE '(VISAUDIT|KAVRAMAAUDIT|ESYAAUDIT)[^\n]*' $O/c$b.txt | cut -c1-90 | sort | uniq -c | tr '\n' ';')" >> $O/ozet.txt; }
export -f kos; export O
timeout 200 godot --headless --path . res://tests/parse_check.tscn > $O/parse.txt 2>&1; grep -hE "PARSECHECK|Parse Error" $O/parse.txt >> $O/ozet.txt
printf '%s\n' 18b 18 38o 17o 4b 19 29 | xargs -P 2 -I{} bash -c 'kos {}'
echo BITTI >> $O/ozet.txt

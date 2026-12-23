#!/bin/bash
# den.sh <proj>: PARSECHECK, el_esya, ayak_kayma, klip_dongu
S=/tmp/claude-0/s/752809200498/scratchpad; cd /root/is/p/$1; mkdir -p $S/den
for t in ${2:-parse_check _karakter/el_esya _karakter/ayak_kayma _karakter/klip_dongu}; do bash $S/arac/yer.sh 900; ad=$(basename $t); t0=$(date +%s)
timeout 600 /root/is/godot/godot --headless --path . res://tests/$t.tscn > $S/den/$ad.log 2>&1; echo "$ad rc=$? sn=$(($(date +%s)-t0)) err=$(grep -c 'SCRIPT ERROR' $S/den/$ad.log) :: $(grep -iE 'PASS|FAIL|toplam|hata|sonuc' $S/den/$ad.log | tail -2 | cut -c1-220 | tr '\n' '|')"; done

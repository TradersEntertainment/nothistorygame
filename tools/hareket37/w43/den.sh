#!/bin/bash
# den.sh <proj> <etiket>: temel denetimler, ikişer ikişer
P=/root/is/w43/$1; O=/root/is/w43/den/$2; mkdir -p $O; cd $P; G=/root/is/godot/godot
k(){ timeout 600 $G --headless --fixed-fps 60 --path . $2 > $O/$1.txt 2>&1; echo "$1 kod=$? script_err=$(grep -c 'SCRIPT ERROR' $O/$1.txt)"; }
( k parse res://tests/parse_check.tscn; k kayma1 res://tests/_karakter/ayak_kayma.tscn; k klip res://tests/_karakter/klip_dongu.tscn ) &
( k elesya res://tests/_karakter/el_esya.tscn; k kayma2 res://tests/_karakter/ayak_kayma.tscn ) & wait
for f in parse elesya kayma1 kayma2 klip; do echo "== $f"; grep -v "^ALSA\|^$\|Godot Engine\|GDERI giydi" $O/$f.txt | tail -4 | cut -c1-300; done

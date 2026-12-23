#!/bin/bash
# kalan taban sinamalari: ikiserli (bellek), her biri kendi veri klasorunde
S=/tmp/claude-0/s/883452612122/scratchpad; G=$S/godot/godot; O=${1:-$S/taban}; cd /home/user/nothistorygame
t() { local ad=$1 sure=$2; shift 2; local a=$(date +%s); XDG_DATA_HOME=$S/veri_t_$ad timeout $sure "$G" --headless --path . "$@" > $O/$ad.txt 2>&1; echo "== $ad rc=$? sn=$(( $(date +%s)-a )) script_error=$(grep -c 'SCRIPT ERROR' $O/$ad.txt)" >> $O/ozet.txt; }
( t city_check 1200 res://tests/city_check.tscn; t tur15_8 900 res://tests/_ist/tur15_karma.tscn -- bolum=8; t walk_check 1200 res://tests/walk_check.tscn ) &
( t flight_check 1200 res://tests/flight_check.tscn; t sur23_20 900 res://tests/_ist/sur23_karma.tscn -- bolum=20; t cati_sehir 2400 res://tests/_ist/cati_sehir.tscn -- --is=bot ) &
wait; echo BITTI2 >> $O/ozet.txt

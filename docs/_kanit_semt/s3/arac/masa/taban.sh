#!/bin/bash
# taban olcu satirlari: basssiz, 3'erli
S=/tmp/claude-0/s/883452612122/scratchpad
G=$S/godot/godot
O=${1:-$S/taban}
mkdir -p $O
cd /home/user/nothistorygame
export XDG_DATA_HOME=$S/veri_taban
t() { local ad=$1 sure=$2; shift 2; local a=$(date +%s); timeout $sure "$G" --headless --path . "$@" > $O/$ad.txt 2>&1; echo "== $ad rc=$? sn=$(( $(date +%s)-a )) script_error=$(grep -c 'SCRIPT ERROR' $O/$ad.txt)" >> $O/ozet.txt; }
: > $O/ozet.txt
t parse 900 res://tests/parse_check.tscn &
t sursozlesme 1500 res://tests/_ist/sur_sozlesme.tscn &
t suroyun 1500 res://tests/_ist/sur_oyun_denetim.tscn &
wait
t walkthru 1500 res://tests/_ist/sur_oyun_yuru.tscn &
t esyatest 1500 res://tests/_ist/esya_fizik.tscn &
t halicsonda 1500 res://tests/_ist/tasima11_halic_sonda.tscn &
wait
t marmarasonda 1500 res://tests/_ist/tur14_marmara_sonda.tscn &
t cati_hareket 1500 res://tests/_ist/cati_hareket.tscn &
t sur23_rng 900 res://tests/_ist/sur23_rng.tscn &
wait
t cati_sehir 2400 res://tests/_ist/cati_sehir.tscn -- --is=bot &
t city_check 1200 res://tests/city_check.tscn &
t flight_check 1200 res://tests/flight_check.tscn &
wait
t walk_check 1200 res://tests/walk_check.tscn &
t tur15_8 900 res://tests/_ist/tur15_karma.tscn -- bolum=8 &
t sur23_20 900 res://tests/_ist/sur23_karma.tscn -- bolum=20 &
wait
echo BITTI >> $O/ozet.txt

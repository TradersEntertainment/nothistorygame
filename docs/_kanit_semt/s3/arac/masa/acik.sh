#!/bin/bash
# acik.sh : temiz kopyada (anlik) bayraklar AÇIK denetim takımı; üç şerit, başsız, her koşu kendi veri klasöründe
S=/tmp/claude-0/s/883452612122/scratchpad; G=$S/godot/godot; O=$S/acik; mkdir -p $O; : > $O/ozet.txt; cd $S/anlik || exit 1
B="--semt=hepsi --semt-arsa=1"
t() { local ad=$1 sure=$2; shift 2; local a=$(date +%s); XDG_DATA_HOME=$S/veri_a_$ad timeout $sure "$G" --headless --path . "$@" > $O/$ad.txt 2>&1; echo "== $ad rc=$? sn=$(( $(date +%s)-a )) script_error=$(grep -c 'SCRIPT ERROR' $O/$ad.txt)" >> $O/ozet.txt; }
( t flight_check 1200 res://tests/flight_check.tscn -- $B; t walk_check 1200 res://tests/walk_check.tscn -- $B; t sursozlesme 1500 res://tests/_ist/sur_sozlesme.tscn -- $B; t esyatest 900 res://tests/_ist/esya_fizik.tscn -- $B ) &
( t city_check 1200 res://tests/city_check.tscn -- $B; t suroyun 1500 res://tests/_ist/sur_oyun_denetim.tscn -- $B; t halicsonda 900 res://tests/_ist/tasima11_halic_sonda.tscn -- $B; t sur23_20 900 res://tests/_ist/sur23_karma.tscn -- bolum=20 $B ) &
( t marmarasonda 900 res://tests/_ist/tur14_marmara_sonda.tscn -- $B; t walkthru 1500 res://tests/_ist/sur_oyun_yuru.tscn -- $B; t cati_sehir 2400 res://tests/_ist/cati_sehir.tscn -- --is=bot $B ) &
wait; echo BITTI >> $O/ozet.txt; cat $O/ozet.txt
grep -hE "^(SURSOZLESME|SUROYUN nokta|WALKTHRU OZET|HALICSONDA OZET|MARMARASONDA OZET|ESYATEST|CITYCHECK|WALKCHECK|FLIGHTCHECK|SUR23KARMA|CATIBOT OZET|SEMTKUR|SEMT EKSIK)" $O/*.txt | sort | uniq -c | cut -c1-200

#!/bin/bash
# kalan taban satırları (tek şerit, başsız)
S=/tmp/claude-0/s/977169568003/scratchpad; P=${1:-taban}; ON=${2:-once}
$S/g.sh $P ${ON}_flight a res://tests/flight_check.tscn
$S/g.sh $P ${ON}_esya a res://tests/_ist/esya_fizik.tscn
$S/g.sh $P ${ON}_cati_hareket a res://tests/_ist/cati_hareket.tscn
$S/g.sh $P ${ON}_havada a res://tests/_ist/havada_denetim.tscn
$S/g.sh $P ${ON}_walk a res://tests/walk_check.tscn
$S/g.sh $P ${ON}_city a res://tests/city_check.tscn
$S/g.sh $P ${ON}_catibot a res://tests/_ist/cati_sehir.tscn -- --is=bot
$S/g.sh $P ${ON}_sur23rng a res://tests/_ist/sur23_rng.tscn
$S/g.sh $P ${ON}_sur23k20 a res://tests/_ist/sur23_karma.tscn -- bolum=20
$S/g.sh $P ${ON}_tur15k8 a res://tests/_ist/tur15_karma.tscn -- bolum=8
echo BITTI

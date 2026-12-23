#!/bin/bash
# is_a_tur.sh <tur klasörü> <sec> [ek arg]: aynı kameralar, sonra ve önce
S=/tmp/claude-0/s/977169568003/scratchpad; T=$1; SEC=$2; shift 2
SAHNE=res://tests/_ist/semt_hub_kare.tscn $S/k.sh is_a is_a_$T ${BOY:-960x540} mod=hafif sec=$SEC out=$S/kare/is_a/$T "$@" --semt=hepsi --semt-arsa=1
tail -1 $S/log/is_a_$T.txt; grep "HUBKARE\|SCRIPT" $S/log/is_a_$T.txt

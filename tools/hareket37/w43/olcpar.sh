#!/bin/bash
# olcpar.sh <proj> <kip> "<ek>" model... : modelleri 2 koşuya böler
P=$1; K=$2; X=$3; shift 3; A=(); B=(); i=0
for m in "$@"; do if ((i%2)); then B+=($m); else A+=($m); fi; ((i++)); done
j(){ local IFS=,; echo "$*"; }
/root/is/w43/olc.sh $P $K $(j "${A[@]}") $X & [ ${#B[@]} -gt 0 ] && /root/is/w43/olc.sh $P $K $(j "${B[@]}") $X & wait

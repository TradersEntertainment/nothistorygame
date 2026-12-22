#!/bin/bash
# tam.sh <doku boyu> <ao boyu> : bütün grupların dokuları (iki iki); günlükler pis_<grup>.log
cd /root/is/blender/yatak; PY=../v/bin/python; $PY disa.py > disa.log 2>&1 &
is() { for g in "$@"; do $PY bake.py $g $B $A > pis_$g.log 2>&1; done; }
B=$1; A=$2; (is ${G1:-ortu zemin}) & (is ${G2:-esya}) & (is ${G3:-oda mob}) & wait
grep -hE "^(NORMAL|UV|BITTI)|Error" pis_*.log

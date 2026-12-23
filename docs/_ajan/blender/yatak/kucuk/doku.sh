#!/bin/bash
# doku.sh : bütün doku atlasları, iki kolda
cd /root/is/blender/yatak; PY="nice -n 5 ../v/bin/python"; rm -f /root/is/doku.son
$PY disa.py > disa.log 2>&1
( for g in ${G1:-ortu zemin}; do $PY bake.py $g 4096 2048 > pis_$g.log 2>&1; done; [[ "${G1:-ortu}" = *ortu* ]] && $PY dl2.py ortu > dl2.log 2>&1 ) &
( for g in ${G2:-esya oda mob}; do $PY bake.py $g 4096 2048 > pis_$g.log 2>&1; done; [ -f out/telefon.glb ] || $PY bake.py telefon 256 64 > pis_telefon.log 2>&1; [ -f out/terlik.glb ] || $PY bake.py terlik 512 64 > pis_terlik.log 2>&1 ) &
wait; date -u +%T > /root/is/doku.son

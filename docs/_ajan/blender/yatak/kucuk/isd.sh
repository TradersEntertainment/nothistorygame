#!/bin/bash
# isd.sh <çıkış adı> <küme ağırlıkları> : yalnız ışık dengesi denemesi (harman + şerit + paket + 7 kare), panorama aynı kalır
cd /root/is/blender; PY=v/bin/python
$PY harman.py yatak zemin,oda,mob,ortu,esya $2 > yatak/harman.log 2>&1; $PY serit.py yatak zemin,oda,mob,ortu,esya 2048 > yatak/serit.log 2>&1
cd /root/is; ./oyna.sh /root/is/$1 > oyna_$1.log 2>&1; echo "$1 $(date -u +%T)" >> isd.son

#!/bin/bash
# zincir.sh <ışık boyu> <spp> [pano spp] : pişmiş dokulardan ışık → panorama → paket (HED)
cd /root/is/blender; PY=v/bin/python; S=zemin,oda,mob,ortu,esya
$PY isikla.py yatak ${GRP:-$S} $1 $2 $S,isikli > yatak/isikla.log 2>&1 || exit 1
[ -n "$3" ] && $PY pano.py yatak -0.35,1.4,-0.2 $S,isikli $3 > yatak/pano.log 2>&1
grep -E "ISIKLA|Error" yatak/isikla.log; grep PANO yatak/pano.log

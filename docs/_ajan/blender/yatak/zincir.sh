#!/bin/bash
# zincir.sh <ışık boyu> <spp> [pano spp] : pişmiş dokulardan ışık → panorama → paket (HED)
cd /root/is/blender; PY=v/bin/python; S=zemin,oda,mob,ortu,esya
$PY isikla.py yatak ${GRP:-$S} $1 $2 $S,isikli > yatak/isikla.log 2>&1 || exit 1
[ -n "$3" ] && PANO=1 $PY pano.py yatak 0.2,1.3,0.1 $S,isikli $3 ${4:-2048} > yatak/pano.log 2>&1
grep -E "ISIKLA|Error" yatak/isikla.log; grep PANO yatak/pano.log

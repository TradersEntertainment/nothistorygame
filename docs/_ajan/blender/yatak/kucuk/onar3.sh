#!/bin/bash
# hamdan yeniden: OIDN + serit + pano + kareler
cd /root/is/blender; PY=v/bin/python; rm -f /root/is/onar.son
$PY /root/is/on/yeniden.py zemin,oda,mob,ortu,esya > /root/is/yeniden.log 2>&1; $PY serit.py yatak zemin,oda,mob,ortu,esya 2048 > yatak/serit.log 2>&1
PANO=1 $PY pano.py yatak 0.2,1.3,0.1 zemin,oda,mob,ortu,esya 24 1024 > yatak/pano.log 2>&1
cd /root/is; ./oyna.sh /root/is/k4 > oyna.log 2>&1; date -u +%T > onar.son

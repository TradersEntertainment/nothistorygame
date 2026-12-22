#!/bin/bash
# devam.sh : mob bitince eski zinciri kes (yalnız kendi başlattığım süreç), kalan grupları yeni ağla pişir
cd /root/is/blender; PY=v/bin/python; S=zemin,oda,mob,ortu,esya,isikli
until grep -q "ISIKLA yatak mob 2" yatak/isikla.log; do sleep 2; done; sleep 1
kill 12291 12292
$PY isikla.py yatak ortu 2048 16 $S > yatak/isikla_b.log 2>&1
$PY isikla.py yatak esya 2048 16 $S >> yatak/isikla_b.log 2>&1
$PY isikla.py yatak oda 2048 40 $S >> yatak/isikla_b.log 2>&1
cp yatak/out/*_is?.exr /tmp/claude-0/s/798419598014/scratchpad/ham/
$PY serit.py yatak zemin,oda,mob,ortu,esya 2048 > yatak/serit.log 2>&1
PANO=1 $PY pano.py yatak 0.2,1.3,0.1 $S 24 2048 > yatak/pano.log 2>&1
cd /root/is; ./oyna.sh /root/is/k5 > oyna.log 2>&1; ./yakin.sh /root/is/y5 a,b,c,d,e,f,g,h,i,j,k > yakin.log 2>&1; echo DEVAM_BITTI > devam.son

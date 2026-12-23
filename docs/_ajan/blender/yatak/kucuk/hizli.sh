#!/bin/bash
# hizli.sh <çıkış no> <kareler> : yarım boy, düşük örnekli ışık + küçük projede kare (ışık ayarı denemesi)
cd /root/is/blender; PY=v/bin/python; S=zemin,oda,mob,ortu,esya,isikli; rm -f /root/is/hizli.son; : > yatak/isikla.log
[ -z "$ISIKSIZ" ] && { $PY isikla.py yatak zemin,oda,mob,ortu,esya ${BOY:-1024} ${ORN:-6} $S >> yatak/isikla.log 2>&1; $PY serit.py yatak zemin,oda,mob,ortu,esya ${BOY:-1024} > yatak/serit.log 2>&1; PANO=1 $PY pano.py yatak 0.2,1.3,0.1 zemin,oda,mob,ortu,esya 12 1024 > yatak/pano.log 2>&1; }
cd /root/is; ./oyna.sh /root/is/h$1 $2 > oyna.log 2>&1; date -u +%T > hizli.son

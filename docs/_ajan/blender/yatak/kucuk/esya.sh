#!/bin/bash
# esya dokusu + tam boy ışık (tur 3)
cd /root/is/blender/yatak; rm -f /root/is/doku.son /root/is/tur.son
while [ "$(tail -qn1 pis_mob.log pis_ortu.log | grep -c BITTI)" -lt 1 ]; do sleep 2; done
nice -n 5 ../v/bin/python bake.py esya 4096 2048 > pis_esya.log 2>&1
while [ "$(tail -qn1 pis_mob.log pis_ortu.log | grep -c BITTI)" -lt 2 ]; do sleep 2; done
../v/bin/python dl2.py ortu > dl2.log 2>&1; date -u +%T > /root/is/doku.son
cd /root/is; exec ./tur.sh 3 -

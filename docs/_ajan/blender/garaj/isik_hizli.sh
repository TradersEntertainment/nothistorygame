#!/bin/bash
# isik_hizli.sh : küçük boy ışık (512/256, az örnek), oyunda bakış için ~15 dk. Son iş: isik_tam.sh
cd /root/is/blender; B=${B:-10}
( v/bin/python garaj/isikla3.py zemin,esya_sol,makine,panel,kepenk 512 $B > /root/is/k0/isT1.log 2>&1; v/bin/python garaj/isikla3.py afis,altcita,ic 256 $B > /root/is/k0/isT3.log 2>&1 ) &
( v/bin/python garaj/isikla3.py esya_sag,duvar,duvar_on,tavan 512 $B > /root/is/k0/isT2.log 2>&1; v/bin/python garaj/isikla3.py duvar_sag,ayna,levha 256 $B > /root/is/k0/isT4.log 2>&1 ) &
wait; grep -hE "ISIKLA|Error" /root/is/k0/isT?.log; echo ISIKTAMAM

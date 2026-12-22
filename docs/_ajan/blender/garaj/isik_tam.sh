#!/bin/bash
# isik_tam.sh : tam boy ışık (2 işçi). Büyük ağlar 1024, küçükler 512. Günlük /root/is/k0/isT*.log
cd /root/is/blender; B=${B:-20}; K=${K:-28}
( v/bin/python garaj/isikla3.py zemin,esya_sol,makine 1024 $B > /root/is/k0/isT1.log 2>&1; v/bin/python garaj/isikla3.py panel,afis,kepenk,altcita 512 $K > /root/is/k0/isT3.log 2>&1 ) &
( v/bin/python garaj/isikla3.py esya_sag,duvar,duvar_on 1024 $B > /root/is/k0/isT2.log 2>&1; v/bin/python garaj/isikla3.py tavan,duvar_sag,ayna,ic,levha 512 $K > /root/is/k0/isT4.log 2>&1 ) &
wait; grep -hE "ISIKLA|Error" /root/is/k0/isT?.log; echo ISIKTAMAM

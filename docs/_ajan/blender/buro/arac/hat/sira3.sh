#!/bin/bash
cd /root/is/blender; G=oda,zemin,duvar,mob,esya,yer; S=$G,cekmece,kure,kurucu,takvim
v/bin/python golge_pis.py buro ${GG:-zemin,mob,esya,duvar,yer} 2048 14 $S >> /root/is/golge.log 2>&1; v/bin/python golge_son.py buro $G >> /root/is/golge.log 2>&1
v/bin/python temas_pis.py buro zemin:0.16,mob:0.050,esya:0.045,yer:0.06,duvar:0.07 2048 24 $S > /root/is/temas.log 2>&1
echo SIRA3_BITTI >> /root/is/temas.log

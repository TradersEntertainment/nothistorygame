#!/bin/bash
# on4.sh : dikiş + gölge + temas (ışıktan önce)
cd /root/is/blender; T=$(date +%s); G=oda,zemin,duvar,mob,esya,yer; S=$G,cekmece,kure,kurucu,takvim; z(){ echo "== $1 $(( $(date +%s)-T ))"; }
while pgrep -f "pisir3.py buro ofis" >/dev/null; do sleep 2; done; z DOKU
#v/bin/python dikis.py buro $G 2>&1 | grep -E "rror"; z DIKIS
v/bin/python golge_pis.py buro $G 2048 24 $S 2>&1 | grep -E "rror"; v/bin/python golge_son.py buro $G 2>&1 | grep -E "rror"; z GOLGE
v/bin/python temas_pis.py buro zemin:0.20,mob:0.09,esya:0.07,yer:0.08,duvar:0.08 2048 64 $S 2>&1 | grep -E "rror"; z TEMAS; echo ON4_BITTI

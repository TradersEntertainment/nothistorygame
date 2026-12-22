#!/bin/bash
# tur3.sh : baştan sona (doku + dikiş + gölge + temas + tam boy ışık + panorama + paket)
cd /root/is/blender; T=$(date +%s); G=oda,zemin,duvar,mob,esya,yer; S=$G,cekmece,kure,kurucu,takvim
z(){ echo "== $1 $(( $(date +%s)-T ))"; }
if [ -z "$DOKUSUZ" ]; then ./../pis.sh ${DOKU:-oda:4096 mob:4096 esya:4096 zemin:4096 yer:2048 kurucu:1024}; z DOKU; fi
v/bin/python dikis.py buro $G 2>&1 | grep -E "rror"; z DIKIS
v/bin/python golge_pis.py buro $G 2048 ${GSPP:-48} $S 2>&1 | grep -E "rror"; v/bin/python golge_son.py buro $G 2>&1 | grep -E "rror"; z GOLGE
v/bin/python temas_pis.py buro zemin:0.20,mob:0.09,esya:0.07,yer:0.08,duvar:0.08 2048 64 $S 2>&1 | grep -E "TEMAS|rror"; z TEMAS
P=2 ./buro/isik_takim2.sh ${1:-1} | grep -E "BITTI|rror"; z ISIK
TEPE=6 v/bin/python pano.py buro 0,1.5,2.2 $G 32 2>&1 | grep -E "PANO|rror"; z PANO
/root/is/tam_paket.sh; z PAKET; echo TUR3_BITTI

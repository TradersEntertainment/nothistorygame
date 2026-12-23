#!/bin/bash
# tur 6: masa aynalığı (mob), lambri+tavan (oda), kapsül arkası+kâğıt yoğunluğu (esya: yeni UV), evrak cebi (duvar: yeni UV), halı (zemin)
cd /root/is/blender; L=buro/log; H=renk,orm,normal,yayin
p(){ TUR=$2 v/bin/python pisir3.py buro ofis $1 4096 > $L/p18_$1.log 2>&1; grep -HE "BITTI|Error|GEOM|AYIK|UV" $L/p18_$1.log | tail -5; }
(p oda renk,orm,normal; p duvar $H) & (p mob renk,orm,normal; p zemin renk) & p esya $H & wait
GG=esya,duvar,oda,mob /root/is/sira3.sh; date -u; echo DOKU16_BITTI

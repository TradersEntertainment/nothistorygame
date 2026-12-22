#!/bin/bash
# tur.sh <kare dizini> <ışık böleni> : gölge + ışık + panorama + deneme paketi + kareler
cd /root/is/blender; T=$(date +%s)
S=oda,zemin,duvar,mob,esya,yer,cekmece,kure,kurucu,takvim
v/bin/python golge_pis.py buro oda,zemin,duvar,mob,esya,yer 2048 ${GSPP:-48} $S 2>&1 | grep -E "ABAJUR|GOLGE_PIS|Error"
v/bin/python golge_son.py buro oda,zemin,duvar,mob,esya,yer 2>&1 | grep -E "GOLGE_SON|Error"
P=2 ./buro/isik_takim2.sh $2 | grep -E "BITTI|Error"; echo "ISIK $(( $(date +%s)-T ))"
TEPE=6 v/bin/python pano.py buro 0,1.5,2.2 oda,zemin,duvar,mob,esya,yer 32 2>&1 | grep -E "PANO|Error"
/root/is/dene_paket.sh | tail -4; cd /root/is; ./kare.sh $1 yalniz=oyuncu,masa,geri,giris,pencere,dolap,y_kiris,y_minder,y_sepet,y_lamba,y_portmanto,y_wiki,y_boru,y_koltuk; echo "TUR_BITTI $(( $(date +%s)-T ))"

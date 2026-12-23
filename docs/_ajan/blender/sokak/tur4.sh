#!/bin/bash
# tur4.sh : dördüncü tur: sekiz bina, ağaçlar, yapraklar, araba, skuter (doku), bütün yerler (ışık), zemin, yansıma. günlük: doku.log, isik.log, tam.log
cd /root/is/blender/sokak; echo > doku.log; echo > isik.log; echo "DOKU $(date -u +%H:%M)" > tam.log
(IPLIK=2 bash toplu_doku.sh 2048 cephe bina1 bina2 bina1b araba; IPLIK=2 bash toplu_doku.sh 1024 agac skuter cop) & (IPLIK=2 bash toplu_doku.sh 2048 bina5 bina3 bina2b bina4 esik; IPLIK=2 bash toplu_doku.sh 1024 agac_b; IPLIK=2 bash toplu_doku.sh 512 izgara birikinti) & wait
echo "ISIK $(date -u +%H:%M)" >> tam.log; bash toplu_isik.sh 12 1 '^(?!zemin)'; echo "YERLER $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python pisir_isik.py zemin 48 1 2>&1 | grep "^ISIK\|rror" >> isik.log; echo "ZEMIN $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yansi2.py 3072 16 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo "TUR4 BITTI $(date -u +%H:%M)" >> tam.log

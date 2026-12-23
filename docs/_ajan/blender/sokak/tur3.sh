#!/bin/bash
# tur3.sh : üçüncü tur: sekiz bina + değişen küçükler (doku), bütün yerler (ışık), zemin, yansıma. günlük: doku.log, isik.log, tam.log
cd /root/is/blender/sokak; echo > doku.log; rm -f isik.log; echo "DOKU $(date -u +%H:%M)" > tam.log
(IPLIK=2 bash toplu_doku.sh 2048 cephe bina1 bina2 bina1b) & (IPLIK=2 bash toplu_doku.sh 2048 bina5 bina3 bina2b bina4) & wait
(IPLIK=2 bash toplu_doku.sh 1024 rogar) & (IPLIK=2 bash toplu_doku.sh 512 izgara; IPLIK=2 bash toplu_doku.sh 256 kablolar) & wait
echo "ISIK $(date -u +%H:%M)" >> tam.log; bash toplu_isik.sh 12 1 '^(?!zemin)'; echo "YERLER $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python pisir_isik.py zemin 48 1 2>&1 | grep "^ISIK\|rror" >> isik.log; echo "ZEMIN $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yansi2.py 3072 16 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo "TUR3 BITTI $(date -u +%H:%M)" >> tam.log

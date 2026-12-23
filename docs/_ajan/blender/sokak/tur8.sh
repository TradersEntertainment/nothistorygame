#!/bin/bash
# tur8.sh : kahveci, bakkal, dar ağaç, yapraklar, yeni birikinti ve rögar yeri; ışık, zemin, yansıma
cd /root/is/blender/sokak; echo "T8 $(date -u +%H:%M)" >> tam.log
(IPLIK=2 bash toplu_doku.sh 2048 bina1) & (IPLIK=2 bash toplu_doku.sh 2048 bina5 agac_b; IPLIK=2 bash toplu_doku.sh 1024 birikinti) & wait
echo "T8 DOKU $(date -u +%H:%M)" >> tam.log
isl() { /root/is/v/bin/python - "$@" <<'P'
import json,sys
ad=sys.argv[1].split(","); print(','.join(y['isik'] for y in json.load(open('/root/is/blender/sokak/out/yerlesim2.json'))['yer'] if y['ad'] in ad and y['isik']))
P
}
(IPLIK=2 /root/is/v/bin/python pisir_isik.py $(isl bina1,agac_b),bina4_1,bina1b_2 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log) & (IPLIK=2 /root/is/v/bin/python pisir_isik.py $(isl bina5,rogar,birikinti),bina1b_5 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log) & wait
echo "T8 YER $(date -u +%H:%M)" >> tam.log; /root/is/v/bin/python pisir_isik.py zemin 48 1 2>&1 | grep "^ISIK\|rror" >> isik.log; echo "T8 ZEMIN $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yansi3.py 4096 20 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo "T8 DUKKAN $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yansi2.py 3072 16 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo "T8 BITTI $(date -u +%H:%M)" >> tam.log

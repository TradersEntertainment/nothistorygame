#!/bin/bash
# tur7.sh : siluet, çamaşır, kepenk pası, ray, moped, yeni ağaç/rögar/birikinti yerleri; ışık, zemin, yansıma
cd /root/is/blender/sokak; echo "T7 $(date -u +%H:%M)" >> tam.log
(IPLIK=2 bash toplu_doku.sh 2048 bina1 esik) & (IPLIK=2 bash toplu_doku.sh 2048 bina2b; IPLIK=2 bash toplu_doku.sh 1024 moped kepenk) & wait
echo "T7 DOKU $(date -u +%H:%M)" >> tam.log
isl() { /root/is/v/bin/python - "$@" <<'P'
import json,sys
ad=sys.argv[1].split(","); print(','.join(y['isik'] for y in json.load(open('/root/is/blender/sokak/out/yerlesim2.json'))['yer'] if y['ad'] in ad and y['isik']))
P
}
(IPLIK=2 /root/is/v/bin/python pisir_isik.py $(isl bina1,cop,esik,kepenk,skuter,bisiklet,agac_b) 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log) & (IPLIK=2 /root/is/v/bin/python pisir_isik.py $(isl bina2b,moped,rogar,birikinti) 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log) & wait
echo "T7 YER $(date -u +%H:%M)" >> tam.log; /root/is/v/bin/python pisir_isik.py zemin 48 1 2>&1 | grep "^ISIK\|rror" >> isik.log; echo "T7 ZEMIN $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yansi3.py 4096 20 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo "T7 DUKKAN $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yansi2.py 3072 16 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo "T7 BITTI $(date -u +%H:%M)" >> tam.log

#!/bin/bash
# tur5c.sh : bina4'ün sprey yazısı (doku + ışık)
cd /root/is/blender/sokak; echo "T5C $(date -u +%H:%M)" >> tam.log
IPLIK=2 bash toplu_doku.sh 2048 bina4; IPLIK=2 /root/is/v/bin/python pisir_isik.py bina4_1,bina4_2,bina4_3,bina4_4,bina4_5 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log; echo "T5C BITTI $(date -u +%H:%M)" >> tam.log

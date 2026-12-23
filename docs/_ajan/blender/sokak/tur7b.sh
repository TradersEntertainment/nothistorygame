#!/bin/bash
# tur7b.sh : kepenk ve moped sık kesitle yeniden
cd /root/is/blender/sokak; while ! grep -q "T7 YER" tam.log; do sleep 1; done
IPLIK=2 bash toplu_doku.sh 1024 moped kepenk
/root/is/v/bin/python pisir_isik.py moped_1,moped_2,kepenk_1 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log; echo "T7B BITTI $(date -u +%H:%M)" >> tam.log

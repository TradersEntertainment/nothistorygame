#!/bin/bash
# tur6c.sh : tur6b dokularının ışığı, zemin, yansıma
cd /root/is/blender/sokak; while pgrep -f tur6b.sh > /dev/null; do sleep 2; done
(IPLIK=2 /root/is/v/bin/python pisir_isik.py bina5_1,bina5_2,bina5_3,bina1_1 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log) & (IPLIK=2 /root/is/v/bin/python pisir_isik.py bina3_1,bina3_2,bina3_3,bina3_4,bina3_5 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log) & wait
echo "T6C YER $(date -u +%H:%M)" >> tam.log; /root/is/v/bin/python pisir_isik.py zemin 48 1 2>&1 | grep "^ISIK\|rror" >> isik.log; echo "T6C ZEMIN $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yansi3.py 4096 24 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo "T6C DUKKAN $(date -u +%H:%M)" >> tam.log
/root/is/v/bin/python yansi2.py 3072 16 2>&1 | grep "^YANSI\|rror\|line" >> isik.log; echo "T6C BITTI $(date -u +%H:%M)" >> tam.log

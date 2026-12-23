#!/bin/bash
cd /root/is/blender/sokak; until grep -q "T10 YER" tam.log; do sleep 5; done
IPLIK=1 /root/is/v/bin/python pisir_isik.py bina2b_4,bina2b_5 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log; echo "EK10 BITTI" >> tam.log

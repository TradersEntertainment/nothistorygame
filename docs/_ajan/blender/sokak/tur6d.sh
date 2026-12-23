#!/bin/bash
# tur6d.sh : köşe normali sınırı aşan rögar, ızgara, kedi yeniden; ışıkları
cd /root/is/blender/sokak; echo "T6D $(date -u +%H:%M)" >> tam.log
(IPLIK=2 bash toplu_doku.sh 1024 rogar) & (IPLIK=2 bash toplu_doku.sh 512 kedi_a izgara) & wait
YL=$(/root/is/v/bin/python -c "
import json;print(','.join(y['isik'] for y in json.load(open('out/yerlesim2.json'))['yer'] if y['ad'] in ('rogar','kedi_a','izgara') and y['isik']))")
/root/is/v/bin/python pisir_isik.py $YL 12 1 2>&1 | grep "^ISIK\|rror\|HATA" >> isik.log; echo "T6D BITTI $(date -u +%H:%M)" >> tam.log

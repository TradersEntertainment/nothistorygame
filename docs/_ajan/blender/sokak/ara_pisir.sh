#!/bin/bash
# ara_pisir.sh : bina1 dokusu, arabanın ışığı (kedi kalktı), yansıma; sonra paket ve dört kare
cd /root/is/blender/sokak; exec > ara_pisir.log 2>&1
/root/is/v/bin/python doku.py bina1 2048 2>&1 | grep "BITTI\|rror\|NORMAL"
/root/is/v/bin/python pisir_isik.py araba_1 12 2>&1 | grep "^ISIK\|rror"
/root/is/v/bin/python yansi2.py 3072 16 2>&1 | grep "^YANSI\|rror"; echo "PISIR $(date -u +%H:%M)"
rm -f /root/is/pk/*kedi_b* /root/is/kucuk_g/assets/models/g/mekan_b1/sokak/*kedi_b*
bash /root/is/arac/ara_paket.sh bina1,isik,zemin_doku,yansi /root/is/w/r3d sokak,ac_a,ac_b,cadde,karsi

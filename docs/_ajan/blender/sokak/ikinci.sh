#!/bin/bash
# birinci kuyruk (hepsi.sh) bitince: kepenk, yansıma görüntüleri, garajın kapı açıklıklı ön duvarı
tail --pid=$1 -f /dev/null
cd /root/is/blender/sokak
nice -n 3 ../v/bin/python pisir_sokak.py kepenk 512 256 32 2>&1 | grep -E "^(UV|PIS|ISIK|BITTI)|rror|line" --line-buffered >> pisir.log
nice -n 3 ../v/bin/python yansi.py 2>&1 | grep -E "YANSI|EKSIK|rror|line" --line-buffered >> pisir.log
cd /root/is/blender/garaj
nice -n 3 ../v/bin/python pisir.py duvar_on_acik 2048 1024 2>&1 | grep -E "^(UV|PIS|BITTI)|rror|line" --line-buffered >> ../sokak/pisir.log
nice -n 3 ../v/bin/python gi_temiz.py duvar_on_acik >> ../sokak/pisir.log 2>&1
echo IKINCI_BITTI >> ../sokak/pisir.log

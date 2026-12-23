#!/bin/bash
# ışık bittikten sonra: bak → yansıma → paket → küçük proje → (elle bakıştan sonra) depo
cd /root/is/blender; L=/root/is/k0/paketle6.log; : > $L
v/bin/python garaj/bak.py >> $L 2>&1; v/bin/python garaj/yansima3.py >> $L 2>&1
v/bin/python garaj/paket3.py /root/is/k0/paket >> $L 2>&1
bash /home/user/nothistorygame/docs/_ajan/blender/garaj/kucuk/esle.sh /root/is/k0/paket >> $L 2>&1
grep -E "TOPLAM|ESLENDI|Error|Traceback" $L; echo PAKET6 BITTI >> $L

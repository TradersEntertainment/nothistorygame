#!/bin/bash
# cek.sh : ceket → kollar → yaka → kravat zinciri + bakış kareleri
cd /root/is/blender/yatak; PY=../v/bin/python; $PY kumas.py ${1:-ceket} 2>&1 | grep -E "COZ|KOL|Error|line" ; $PY kumas.py yaka 2>&1 | grep -E "Error|line"; $PY kravat_ust.py taze 2>&1 | grep -E "ense|disari|itme|Error|line"; $PY onsim.py ceket,ceketon 2>&1 | grep Error

#!/bin/bash
S=${IST3D_S:?çalışma klasörü}; cd "$(git -C "$(dirname "$(readlink -f "$0")")" rev-parse --show-toplevel)"; rm -f $S/kur10.bitti
timeout 900 python3 tools/ist3d/bolge.py $S/teslim10 $S/ara10 > $S/bolge10.log 2>&1 && godot --headless --path . -s tools/ist3d/cevir.gd -- ara=$S/ara10 > $S/cevir10.log 2>&1
grep "Error\|UYARI\|BOLGE\|Trace\|File" $S/bolge10.log | cut -c1-200; tail -1 $S/cevir10.log; touch $S/kur10.bitti

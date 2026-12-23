#!/bin/bash
# doku2.sh : ortu bir kolda; esya bitince oda öbür kolda
cd /root/is/blender/yatak; PY="nice -n 5 ../v/bin/python"; rm -f /root/is/doku2.son
( $PY bake.py ortu 4096 2048 > pis_ortu.log 2>&1; $PY dl2.py ortu > dl2.log 2>&1 ) &
( until [ -f /root/is/doku.son ]; do sleep 2; done; $PY bake.py oda 4096 2048 > pis_oda.log 2>&1 ) &
wait; date -u +%T > /root/is/doku2.son

#!/bin/bash
# takim.sh [grup boy]... : büro gruplarının atlasları (sıra: argümanlar)
cd /root/is/blender
while [ $# -gt 1 ]; do
  nice -n 2 v/bin/python pisir2.py buro ofis $1 $2 2>&1 | grep -E "^(UV|PIS|BITTI|YAYIN)|Error:|line [0-9]" --line-buffered >> buro/takim.log
  shift 2
done
echo TAKIM_BITTI >> buro/takim.log

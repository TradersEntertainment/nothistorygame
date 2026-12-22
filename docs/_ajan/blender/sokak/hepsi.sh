#!/bin/bash
cd /root/is/blender/sokak
for q in "cephe 2048 1024 48" "bina1 2048 1024 40" "bina2 2048 1024 40" "bina3 2048 1024 40" "lamba 512 256 32" "araba 2048 512 32" "araba2 1024 512 32" "agac 1024 256 24" "cop 512 256 24" "kablolar 256 64 8" "kaldirim 2048 512 32" "yol 4096 512 24"; do
  set -- $q; [ -s out/$1.glb ] && continue
  nice -n 3 ../v/bin/python pisir_sokak.py $q 2>&1 | grep -E "^(UV|PIS|ISIK|BITTI)|Error|error|line" --line-buffered >> pisir.log
done
/root/is/blender/v/bin/python yansi.py 2>&1 | grep -E "YANSI|EKSIK|rror|line" --line-buffered >> pisir.log
echo HEPSI_BITTI >> pisir.log
